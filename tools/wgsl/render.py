#!/usr/bin/env python3
"""Render a standalone WGSL fragment module to PNG and report statistics.

The study only supplies the fragment module (Uniforms struct + fs_main); the
full-screen-triangle vertex shader lives here.

Usage:
    python3 tools/wgsl/render.py <file.wgsl> --out-dir <dir> \
        [--modes hero,macro] [--width W --height H] [--json results.json]

Default modes: hero, macro, grazing, backlit, grayscale, anim
Outputs: <out-dir>/<stem>_<mode>.png
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import time

import numpy as np
import wgpu
from PIL import Image

from validate import get_device, validate_source

# mode name -> (time, light_mode, cam_mode)
MODES = {
    "hero": (1.2, 0, 0),
    "macro": (1.2, 0, 1),
    "grazing": (1.2, 2, 0),
    "backlit": (1.2, 3, 0),
    "grayscale": (1.2, 1, 0),
    "anim": (2.2, 0, 0),
}

VERTEX_WGSL = """
struct VertexOut {
    @builtin(position) pos: vec4f,
};

@vertex
fn vs_main(@builtin(vertex_index) index: u32) -> VertexOut {
    var positions = array<vec2f, 3>(
        vec2f(-1.0, -1.0),
        vec2f( 3.0, -1.0),
        vec2f(-1.0,  3.0),
    );
    var out: VertexOut;
    out.pos = vec4f(positions[index], 0.0, 1.0);
    return out;
}
"""

BLACK_LEVEL = 4
CLIP_LEVEL = 255


def pack_uniforms(width, height, t, light_mode, cam_mode):
    """32-byte std140-ish block: res(0), time(8), open(12), light(16), cam(20), pad(24,28)."""
    buf = np.zeros(8, dtype=np.float32)
    buf[0] = float(width)
    buf[1] = float(height)
    buf[2] = float(t)
    buf[3] = 0.0
    buf[4:8] = np.array(
        [light_mode, cam_mode, 0, 0], dtype=np.int32
    ).view(np.float32)
    return buf.tobytes()


def _stats(arr, mode):
    rgb = arr[:, :, :3].astype(np.int32)
    total = arr.shape[0] * arr.shape[1]
    black = int(np.count_nonzero(np.all(rgb < BLACK_LEVEL, axis=-1)))
    clip = int(np.count_nonzero(np.any(rgb >= CLIP_LEVEL, axis=-1)))
    lum = (
        0.2126 * arr[:, :, 0].astype(np.float64)
        + 0.7152 * arr[:, :, 1].astype(np.float64)
        + 0.0722 * arr[:, :, 2].astype(np.float64)
    ) / 255.0
    rec = {
        "black_pct": round(100.0 * black / max(1, total), 4),
        "clip_pct": round(100.0 * clip / max(1, total), 4),
        "nan": "n/a",
        "mean_luma": round(float(lum.mean()), 6),
        "min_luma": round(float(lum.min()), 6),
        "max_luma": round(float(lum.max()), 6),
    }
    if mode == "grayscale":
        bad = int(
            np.count_nonzero(
                (arr[:, :, 0] != arr[:, :, 1]) | (arr[:, :, 1] != arr[:, :, 2])
            )
        )
        rec["gray_mismatch"] = bad
    return rec


def aligned_width(width):
    """V3D needs a render-target row stride aligned to 256 bytes (64 px)."""
    return max(64, ((width + 63) // 64) * 64)


def _read_texture(device, texture, tex_width, height, crop_width):
    padded = ((tex_width * 4 + 255) // 256) * 256
    out = device.queue.read_texture(
        {"texture": texture, "mip_level": 0, "origin": (0, 0, 0)},
        {"offset": 0, "bytes_per_row": padded, "rows_per_image": height},
        (tex_width, height, 1),
    )
    raw = np.frombuffer(out, dtype=np.uint8).reshape(height, padded)
    raw = raw[:, : tex_width * 4].reshape(height, tex_width, 4)
    return raw[:, :crop_width, :].copy()


def render_wgsl(
    wgsl,
    stem,
    out_dir,
    modes=None,
    width=800,
    height=600,
    device=None,
    write_png=True,
    max_seconds=None,
):
    """Render one WGSL source in the requested modes.

    Returns a list of per-mode records. Never raises for shader/pipeline errors:
    those become status="fail" records carrying the naga message. If
    max_seconds is exceeded the remaining modes are recorded as "skipped".
    """
    device = device or get_device()
    modes = list(modes or MODES.keys())
    os.makedirs(out_dir, exist_ok=True)

    ok, msg = validate_source(wgsl, device=device)
    records = []

    if not ok:
        for mode in modes:
            records.append(
                {
                    "mode": mode,
                    "status": "fail",
                    "stage": "validate",
                    "error": msg,
                    "png": None,
                }
            )
        return records

    try:
        vertex_module = device.create_shader_module(code=VERTEX_WGSL)
        fragment_module = device.create_shader_module(code=wgsl)
        bgl = device.create_bind_group_layout(
            entries=[
                {
                    "binding": 0,
                    "visibility": wgpu.ShaderStage.FRAGMENT,
                    "buffer": {"type": wgpu.BufferBindingType.uniform},
                }
            ]
        )
        layout = device.create_pipeline_layout(bind_group_layouts=[bgl])
        pipeline = device.create_render_pipeline(
            layout=layout,
            vertex={
                "module": vertex_module,
                "entry_point": "vs_main",
                "buffers": [],
            },
            fragment={
                "module": fragment_module,
                "entry_point": "fs_main",
                "targets": [{"format": wgpu.TextureFormat.rgba8unorm}],
            },
            primitive={"topology": wgpu.PrimitiveTopology.triangle_list},
        )
        uniform_buffer = device.create_buffer(
            size=32,
            usage=wgpu.BufferUsage.UNIFORM | wgpu.BufferUsage.COPY_DST,
        )
        bind_group = device.create_bind_group(
            layout=bgl,
            entries=[
                {
                    "binding": 0,
                    "resource": {
                        "buffer": uniform_buffer,
                        "offset": 0,
                        "size": 32,
                    },
                }
            ],
        )
        tex_width = aligned_width(width)
        target = device.create_texture(
            size=(tex_width, height, 1),
            format=wgpu.TextureFormat.rgba8unorm,
            usage=wgpu.TextureUsage.RENDER_ATTACHMENT
            | wgpu.TextureUsage.COPY_SRC,
        )
        target_view = target.create_view()
    except Exception as exc:
        for mode in modes:
            records.append(
                {
                    "mode": mode,
                    "status": "fail",
                    "stage": "pipeline",
                    "error": str(exc),
                    "png": None,
                }
            )
        return records

    study_start = time.perf_counter()
    for index, mode in enumerate(modes):
        if max_seconds and (time.perf_counter() - study_start) > max_seconds:
            for rest in modes[index:]:
                records.append(
                    {
                        "mode": rest,
                        "status": "skipped",
                        "reason": f"exceeded {max_seconds:g}s budget",
                        "png": None,
                    }
                )
            break
        t, light_mode, cam_mode = MODES[mode]
        png_path = os.path.join(out_dir, f"{stem}_{mode}.png")
        t0 = time.perf_counter()
        try:
            device.queue.write_buffer(
                uniform_buffer,
                0,
                pack_uniforms(width, height, t, light_mode, cam_mode),
            )
            encoder = device.create_command_encoder()
            rp = encoder.begin_render_pass(
                color_attachments=[
                    {
                        "view": target_view,
                        "clear_value": (0.0, 0.0, 0.0, 1.0),
                        "load_op": wgpu.LoadOp.clear,
                        "store_op": wgpu.StoreOp.store,
                    }
                ]
            )
            # The V3D/wgpu default viewport is not the full attachment on this
            # machine; set it explicitly. The target is allocated with a
            # 256-byte-aligned row stride (64-px width), which V3D requires.
            rp.set_viewport(0, 0, float(width), float(height), 0.0, 1.0)
            rp.set_pipeline(pipeline)
            rp.set_bind_group(0, bind_group)
            rp.draw(3, 1, 0, 0)
            rp.end()
            device.queue.submit([encoder.finish()])
            arr = _read_texture(device, target, tex_width, height, width)
            if write_png:
                Image.fromarray(arr[:, :, :3], mode="RGB").save(
                    png_path, quality=92
                )
            elapsed_ms = round((time.perf_counter() - t0) * 1000.0, 2)
            records.append(
                {
                    "mode": mode,
                    "status": "pass",
                    "png": png_path if write_png else None,
                    "render_ms": elapsed_ms,
                    "stats": _stats(arr, mode),
                }
            )
        except Exception as exc:
            elapsed_ms = round((time.perf_counter() - t0) * 1000.0, 2)
            records.append(
                {
                    "mode": mode,
                    "status": "fail",
                    "stage": "render",
                    "error": str(exc),
                    "png": None,
                    "render_ms": elapsed_ms,
                }
            )

    target.destroy()
    return records


def _summarise(stem, records):
    for rec in records:
        if rec["status"] == "pass":
            s = rec["stats"]
            extra = ""
            if "gray_mismatch" in s:
                extra = f" gray_mismatch={s['gray_mismatch']}"
            print(
                f"{stem} {rec['mode']}: PASS black={s['black_pct']}% "
                f"clip={s['clip_pct']}% nan={s['nan']} "
                f"mean_luma={s['mean_luma']}{extra} "
                f"({rec.get('render_ms', '?')} ms)"
            )
        elif rec["status"] == "skipped":
            print(f"{stem} {rec['mode']}: SKIP {rec.get('reason', '')}")
        else:
            print(f"{stem} {rec['mode']}: FAIL ({rec.get('stage')})")
            err = str(rec.get("error", "")).strip()
            if err:
                for line in err.splitlines():
                    print("  " + line)


def append_json(path, records):
    data = []
    if path and os.path.exists(path):
        try:
            with open(path, "r", encoding="utf-8") as fh:
                data = json.load(fh)
            if not isinstance(data, list):
                data = []
        except Exception:
            data = []
    data.extend(records)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(data, fh, indent=2, sort_keys=True)
        fh.write("\n")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("wgsl", help="fragment module to render")
    ap.add_argument("--out-dir", required=True)
    ap.add_argument(
        "--modes",
        default=",".join(MODES.keys()),
        help="comma separated subset of: " + ",".join(MODES.keys()),
    )
    ap.add_argument("--width", type=int, default=800)
    ap.add_argument("--height", type=int, default=600)
    ap.add_argument("--json", default=None)
    ap.add_argument(
        "--max-seconds",
        type=float,
        default=0.0,
        help="per-study time budget (0 = unlimited); remaining modes are skipped",
    )
    args = ap.parse_args(argv)

    width = max(1, min(4096, args.width))
    height = max(1, min(4096, args.height))
    modes = [m.strip() for m in args.modes.split(",") if m.strip()]
    unknown = [m for m in modes if m not in MODES]
    if unknown:
        ap.error(f"unknown mode(s): {', '.join(unknown)}")

    with open(args.wgsl, "r", encoding="utf-8") as fh:
        wgsl = fh.read()
    stem = os.path.splitext(os.path.basename(args.wgsl))[0]
    records = render_wgsl(
        wgsl,
        stem,
        args.out_dir,
        modes=modes,
        width=width,
        height=height,
        max_seconds=(args.max_seconds or None),
    )
    for rec in records:
        rec["file"] = os.path.abspath(args.wgsl)
        rec["stem"] = stem
    _summarise(stem, records)
    if args.json:
        append_json(args.json, records)
    return 0 if all(r["status"] == "pass" for r in records) else 1


if __name__ == "__main__":
    sys.exit(main())
