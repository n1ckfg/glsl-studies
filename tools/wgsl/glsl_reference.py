#!/usr/bin/env python3
"""Render a standalone GLSL ES 3.00 study with headless Chromium/WebGL2.

This is an optional reference oracle used to check that a WGSL port still draws
the same image. It is not part of the normal port pipeline.

Usage:
    python3 tools/wgsl/glsl_reference.py ice/lib/01_ribbed_icicle_growth.glsl \
        --out reference.png [--width 800 --height 600] \
        [--compare ice_port.png] [--timeout 300]

Chromium is run with SwiftShader so it works without a display.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image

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
gl.viewport(0,0,%d,%d);gl.drawArrays(gl.TRIANGLES,0,3);
</script></body></html>"""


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
    args = ap.parse_args(argv)

    with open(args.glsl, "r", encoding="utf-8") as fh:
        src = fh.read()

    out_abs = os.path.abspath(args.out)
    os.makedirs(os.path.dirname(out_abs) or ".", exist_ok=True)
    page = out_abs + ".html"
    with open(page, "w", encoding="utf-8") as fh:
        fh.write(
            HTML
            % (
                args.width,
                args.height,
                json.dumps(src),
                args.width,
                args.height,
                args.width,
                args.height,
            )
        )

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
