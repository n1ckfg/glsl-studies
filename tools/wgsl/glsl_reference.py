#!/usr/bin/env python3
"""Render a standalone GLSL ES 3.00 study with headless Chromium/WebGL2.

This is an optional reference oracle used to check that a WGSL port still draws
the same image. It is not part of the normal port pipeline.

Usage:
    python3 tools/wgsl/glsl_reference.py ice/lib/01_ribbed_icicle_growth.glsl \
        --out reference.png [--width 800 --height 600] \
        [--compare ice_port.png] [--timeout 300] \
        [--time 1.2 --open 0 --bg -1 --light-mode 0 --color-mode 0] \
        [--set uCamPos=0.25,0.32,2.45 --set uExposure=1.0 ...]

Chromium is run with SwiftShader so it works without a display.

Uniform pinning: the reference must supply the same values as the WGSL harness,
or a correctly ported study is compared at the wrong time/backdrop/mode. This
tool binds every scalar/vector uniform the fragment shader declares. The known
harness uniforms default to the port-side hero values:

    uTime       1.2   (render.py MODES["hero"][0])
    uOpen       0.0   (render.py pack_uniforms hero value)
    uBgColor    -1.0  (negative means "use the default studio backdrop")
    uLightMode  0     (render.py MODES["hero"][1])
    uCamMode    0     (render.py MODES["hero"][2])
    uColorMode  0     (WGSL prelude u_uColorMode = 0)

Every other declared uniform (uCamPos, uInternalLight, uExposure, uSeed, ...)
takes its default from the study's own `<collection>/<stem>.html` preview page,
the same source render.py uses. Names the page does not set still bind to zero.
`uResolution` keeps its existing width/height binding. Override any pinned value
with the CLI flags above, or any declared uniform by name with repeatable
`--set NAME=V1[,V2,V3]`; the effective pins are printed to stderr for
self-describing runs.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys

import numpy as np
from PIL import Image

from study_uniforms import load_for_source

# Defaults taken from tools/wgsl/render.py MODES["hero"] and the WGSL port
# prelude, not from a scratch prototype.
HERO_TIME = 1.2
HERO_OPEN = 0.0
HERO_LIGHT_MODE = 0
HERO_CAM_MODE = 0
HERO_COLOR_MODE = 0
BG_SENTINEL = -1.0

HTML = """<!doctype html><html><head><meta charset="utf-8">
<style>html,body{margin:0;background:#000}canvas{display:block}</style></head>
<body><canvas id="c" width="%d" height="%d"></canvas>
<script>
const FS=%s;
const gl=document.getElementById('c').getContext('webgl2',{antialias:false,preserveDrawingBuffer:true});
const vs=`#version 300 es
in vec2 a; void main(){gl_Position=vec4(a,0.0,1.0);}`;
function sh(t,s){const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);
if(!gl.getShaderParameter(o,gl.COMPILE_STATUS))document.title='ERR '+gl.getShaderInfoLog(o);return o;}
const p=gl.createProgram();gl.attachShader(p,sh(gl.VERTEX_SHADER,vs));
gl.attachShader(p,sh(gl.FRAGMENT_SHADER,FS));gl.linkProgram(p);
if(!gl.getProgramParameter(p,gl.LINK_STATUS))document.title='LINK '+gl.getProgramInfoLog(p);
gl.useProgram(p);
const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);
gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),gl.STATIC_DRAW);
const loc=gl.getAttribLocation(p,'a');gl.enableVertexAttribArray(loc);
gl.vertexAttribPointer(loc,2,gl.FLOAT,false,0,0);
const u=gl.getUniformLocation(p,'uResolution'); if(u) gl.uniform2f(u,%d,%d);
const UPINS=__UVALS__;
for(const it of UPINS){const l=gl.getUniformLocation(p,it[0]); if(!l) continue;
 const v=it[2];
 if(it[1]==='vec2') gl.uniform2f(l,v[0],v[1]);
 else if(it[1]==='vec3') gl.uniform3f(l,v[0],v[1],v[2]);
 else if(it[1]==='vec4') gl.uniform4f(l,v[0],v[1],v[2],v[3]);
 else if(it[1]==='int') gl.uniform1i(l,v);
 else gl.uniform1f(l,v);}
gl.viewport(0,0,%d,%d);gl.drawArrays(gl.TRIANGLES,0,3);
</script></body></html>"""

ZERO = {
    "vec2": [0.0, 0.0],
    "vec3": [0.0, 0.0, 0.0],
    "vec4": [0.0, 0.0, 0.0, 0.0],
    "int": 0,
    "bool": 0,
    "float": 0.0,
}


def parse_overrides(items):
    """Parse repeated NAME=V1[,V2,...] flags into {name: [floats]}."""
    overrides = {}
    for item in items:
        name, sep, raw = item.partition("=")
        if not sep or not name.strip():
            raise ValueError(f"--set expects NAME=V1[,V2,...]: {item!r}")
        try:
            overrides[name.strip()] = [float(v) for v in raw.split(",") if v != ""]
        except ValueError as exc:
            raise ValueError(f"--set {item!r}: {exc}") from exc
    return overrides


def override_value(name, bind_type, values):
    """Coerce an override list to the declared uniform type."""
    if bind_type in ("int", "bool"):
        if len(values) != 1:
            raise ValueError(f"--set {name} needs one integer value")
        return int(values[0])
    if bind_type == "float":
        if len(values) != 1:
            raise ValueError(f"--set {name} needs one float value")
        return float(values[0])
    count = int(bind_type[-1])
    if len(values) == 1:
        values = values * count
    if len(values) != count:
        raise ValueError(f"--set {name} needs 1 or {count} values for {bind_type}")
    return [float(v) for v in values]


def _extra_value(name, bind_type, value):
    """Coerce a study-HTML uniform value to the shader's declared type."""
    if bind_type in ("int", "bool"):
        scalar = value[0] if isinstance(value, (list, tuple)) else value
        return int(round(float(scalar)))
    if bind_type == "float":
        scalar = value[0] if isinstance(value, (list, tuple)) else value
        return float(scalar)
    count = int(bind_type[-1])
    values = list(value) if isinstance(value, (list, tuple)) else [float(value)]
    if len(values) == 1:
        values = values * count
    if len(values) != count:
        return None
    return [float(v) for v in values]


def uniform_pins(
    src,
    time,
    open_v,
    bg,
    light_mode,
    color_mode,
    overrides=None,
    extras=None,
):
    """Return [name, type, value] pins for every bindable uniform in src."""
    overrides = overrides or {}
    extras = extras or {}
    known = {
        "uTime": ("float", float(time)),
        "uOpen": ("float", float(open_v)),
        "uBgColor": ("vec3", [float(bg), float(bg), float(bg)]),
        "uLightMode": ("int", int(light_mode)),
        "uCamMode": ("int", int(HERO_CAM_MODE)),
        "uColorMode": ("int", int(color_mode)),
    }
    pins = []
    for match in re.finditer(r"^\s*uniform\s+(\w+)\s+(\w+)\s*;", src, re.M):
        decl_type, name = match.group(1), match.group(2)
        if name == "uResolution":
            continue
        if decl_type in ("bool",):
            bind_type = "int"
        elif decl_type in ("int", "float", "vec2", "vec3", "vec4"):
            bind_type = decl_type
        else:
            continue
        if name in overrides:
            pins.append([name, bind_type, override_value(name, bind_type, overrides[name])])
        elif name in known and not (
            name == "uBgColor"
            and name in extras
            and float(bg) == BG_SENTINEL
        ):
            pin_type, value = known[name]
            if bind_type == "int":
                value = int(value)
            pins.append([name, bind_type, value])
        elif name in extras:
            value = _extra_value(name, bind_type, extras[name])
            if value is None:
                value = ZERO[bind_type]
            pins.append([name, bind_type, value])
        else:
            pins.append([name, bind_type, ZERO[bind_type]])
    declared = {
        m.group(2) for m in re.finditer(r"^\s*uniform\s+(\w+)\s+(\w+)\s*;", src, re.M)
    }
    unknown = sorted(set(overrides) - declared)
    if unknown:
        raise ValueError("--set names not declared by shader: " + ", ".join(unknown))
    return pins


def stats(arr):
    rgb = arr.astype(np.int32)
    lum = (
        0.2126 * arr[:, :, 0] + 0.7152 * arr[:, :, 1] + 0.0722 * arr[:, :, 2]
    ) / 255.0
    return {
        "black_pct": round(float(100.0 * np.all(rgb < 4, axis=-1).mean()), 4),
        "clip_pct": round(float(100.0 * np.any(rgb >= 255, axis=-1).mean()), 4),
        "mean_luma": round(float(lum.mean()), 6),
    }


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("glsl")
    ap.add_argument("--out", required=True)
    ap.add_argument("--width", type=int, default=800)
    ap.add_argument("--height", type=int, default=600)
    ap.add_argument("--compare", default=None)
    ap.add_argument("--timeout", type=float, default=300.0)
    ap.add_argument("--time", type=float, default=HERO_TIME, help="uTime")
    ap.add_argument("--open", type=float, default=HERO_OPEN, help="uOpen")
    ap.add_argument(
        "--bg",
        type=float,
        default=BG_SENTINEL,
        help="uBgColor; negative = default studio backdrop",
    )
    ap.add_argument(
        "--light-mode", type=int, default=HERO_LIGHT_MODE, help="uLightMode"
    )
    ap.add_argument(
        "--color-mode", type=int, default=HERO_COLOR_MODE, help="uColorMode"
    )
    ap.add_argument(
        "--set",
        action="append",
        default=[],
        metavar="NAME=V1[,V2,V3]",
        help="override any declared uniform (repeatable)",
    )
    args = ap.parse_args(argv)
    try:
        overrides = parse_overrides(args.set)
    except ValueError as exc:
        ap.error(str(exc))

    with open(args.glsl, "r", encoding="utf-8") as fh:
        src = fh.read()

    extras = load_for_source(args.glsl)
    try:
        pins = uniform_pins(
            src,
            args.time,
            args.open,
            args.bg,
            args.light_mode,
            args.color_mode,
            overrides,
            extras,
        )
    except ValueError as exc:
        ap.error(str(exc))
    print("PINS " + json.dumps(pins), file=sys.stderr)

    out_abs = os.path.abspath(args.out)
    os.makedirs(os.path.dirname(out_abs) or ".", exist_ok=True)
    page = out_abs + ".html"
    page_html = HTML % (
                args.width,
                args.height,
                json.dumps(src),
                args.width,
                args.height,
                args.width,
                args.height,
    )
    page_html = page_html.replace("__UVALS__", json.dumps(pins))
    with open(page, "w", encoding="utf-8") as fh:
        fh.write(page_html)

    cmd = [
        "chromium",
        "--headless=new",
        "--no-sandbox",
        "--disable-gpu-sandbox",
        "--use-gl=angle",
        "--use-angle=swiftshader",
        "--enable-unsafe-swiftshader",
        "--hide-scrollbars",
        f"--screenshot={out_abs}",
        f"--window-size={args.width},{args.height}",
        "--virtual-time-budget=10000",
        "file://" + page,
    ]
    try:
        proc = subprocess.run(
            cmd, capture_output=True, text=True, timeout=args.timeout
        )
    except Exception as exc:
        print(f"chromium failed: {exc}", file=sys.stderr)
        return 1
    if not os.path.exists(out_abs):
        print(proc.stderr[-2000:], file=sys.stderr)
        return 1

    ref = np.asarray(Image.open(out_abs).convert("RGB"))
    print(f"{os.path.basename(args.glsl)}: {stats(ref)} -> {out_abs}")
    if args.compare:
        got = np.asarray(Image.open(args.compare).convert("RGB"))
        if got.shape != ref.shape:
            print(f"size mismatch: {got.shape} vs {ref.shape}", file=sys.stderr)
            return 1
        diff = np.abs(ref.astype(np.int16) - got.astype(np.int16))
        print(
            "compare: MAE=%.4f pct>8=%.3f%% max=%d"
            % (diff.mean(), 100.0 * (diff > 8).mean(), int(diff.max()))
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
