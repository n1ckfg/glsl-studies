#!/usr/bin/env python3
"""Port/QA driver for a standalone GLSL collection and its WGSL ports.

Usage:
    python3 tools/wgsl/batch.py --collection ice [--limit N] \
        --out-dir <dir> --json <results.json> [--width 800 --height 600] \
        [--max-seconds 60]

For each <collection>/lib/*.glsl it looks for <collection>/wgsl/<stem>.wgsl.
Missing ports are recorded as status="missing". Present ports are validated with
naga, rendered in all six standard modes, and timed. glslangValidator is run once
per study to record the GLSL baseline. The JSON output is a sorted array and one
bad study never aborts the run.

Keep the result file in-repo at wgsl_results/<collection>.json so later sessions
can regenerate report.md. The path is always explicit via --json; it is not
assumed or required to live there.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import time

from render import MODES, render_wgsl
from validate import request_device, validate_source

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def check_glsl(path):
    """Run glslangValidator as the baseline oracle. Returns (ok, output)."""
    try:
        proc = subprocess.run(
            ["glslangValidator", "-S", "frag", path],
            capture_output=True,
            text=True,
            timeout=120,
        )
        text = (proc.stdout or "") + (proc.stderr or "")
        return proc.returncode == 0, text.strip()
    except Exception as exc:  # missing binary, timeout, ...
        return False, f"glslangValidator failed to run: {exc}"


def is_green(modes):
    if not modes:
        return False
    for rec in modes:
        if rec.get("status") != "pass":
            return False
        if rec.get("mode") == "grayscale":
            if rec.get("stats", {}).get("gray_mismatch", 0) != 0:
                return False
    return True


def study_record(collection, glsl_path, wgsl_path, out_dir, device, args):
    stem = os.path.splitext(os.path.basename(glsl_path))[0]
    t_start = time.perf_counter()
    glsl_ok, glsl_msg = check_glsl(glsl_path)

    rec = {
        "collection": collection,
        "stem": stem,
        "glsl": glsl_path,
        "glsl_ok": glsl_ok,
        "glsl_message": glsl_msg if not glsl_ok else "",
        "wgsl": wgsl_path,
        "status": "missing",
        "validate_ok": False,
        "validate_error": "",
        "modes": [],
        "green": False,
        "timings_ms": {},
    }

    if wgsl_path is None or not os.path.exists(wgsl_path):
        rec["timings_ms"]["total"] = round(
            (time.perf_counter() - t_start) * 1000.0, 2
        )
        return rec

    with open(wgsl_path, "r", encoding="utf-8") as fh:
        wgsl = fh.read()

    t0 = time.perf_counter()
    ok, msg = validate_source(wgsl, device=device)
    rec["validate_ok"] = ok
    rec["validate_error"] = msg
    rec["timings_ms"]["validate"] = round((time.perf_counter() - t0) * 1000.0, 2)

    if not ok:
        rec["status"] = "fail"
        rec["timings_ms"]["total"] = round(
            (time.perf_counter() - t_start) * 1000.0, 2
        )
        return rec

    t0 = time.perf_counter()
    modes = render_wgsl(
        wgsl,
        stem,
        out_dir,
        modes=args.modes,
        width=args.width,
        height=args.height,
        device=device,
        max_seconds=(args.max_seconds or None),
    )
    rec["timings_ms"]["render"] = round((time.perf_counter() - t0) * 1000.0, 2)

    for m in modes:
        m["file"] = wgsl_path
        m["stem"] = stem
        m["collection"] = collection

    rec["modes"] = modes
    rec["requested_modes"] = list(args.modes)
    rec["subset_green"] = is_green(modes)
    rec["green"] = rec["subset_green"] and set(args.modes) == set(MODES)
    rec["status"] = "pass" if rec["subset_green"] else "fail"
    rec["timings_ms"]["total"] = round(
        (time.perf_counter() - t_start) * 1000.0, 2
    )
    if rec["timings_ms"]["total"] > (args.max_seconds or 60.0) * 1000.0:
        rec["slow"] = True
    return rec


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--collection", required=True)
    ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--out-dir", required=True)
    ap.add_argument(
        "--json",
        required=True,
        help="output results JSON; convention: wgsl_results/<collection>.json",
    )
    ap.add_argument("--width", type=int, default=800)
    ap.add_argument("--height", type=int, default=600)
    ap.add_argument("--max-seconds", type=float, default=60.0)
    ap.add_argument(
        "--modes",
        default=",".join(MODES.keys()),
        help="comma separated subset of: " + ",".join(MODES.keys()),
    )
    ap.add_argument(
        "--only",
        default="",
        help="comma separated filename stems to include",
    )
    args = ap.parse_args(argv)
    args.modes = [m.strip() for m in args.modes.split(",") if m.strip()]
    unknown = [m for m in args.modes if m not in MODES]
    if unknown:
        ap.error(f"unknown mode(s): {', '.join(unknown)}")
    only = {x.strip() for x in args.only.split(",") if x.strip()}

    width = max(1, min(4096, args.width))
    height = max(1, min(4096, args.height))
    args.width, args.height = width, height

    collection = args.collection.rstrip("/")
    lib_dir = os.path.join(REPO, collection, "lib")
    port_dir = os.path.join(REPO, collection, "wgsl")
    if not os.path.isdir(lib_dir):
        print(f"no such collection lib dir: {lib_dir}", file=sys.stderr)
        return 2

    glsl_files = sorted(
        os.path.join(lib_dir, name)
        for name in os.listdir(lib_dir)
        if name.endswith(".glsl")
    )
    if only:
        glsl_files = [
            f for f in glsl_files
            if os.path.splitext(os.path.basename(f))[0] in only
        ]
    if args.limit > 0:
        glsl_files = glsl_files[: args.limit]

    os.makedirs(args.out_dir, exist_ok=True)

    records = []
    for glsl_path in glsl_files:
        stem = os.path.splitext(os.path.basename(glsl_path))[0]
        wgsl_path = os.path.join(port_dir, stem + ".wgsl")
        if not os.path.exists(wgsl_path):
            wgsl_path = None
        # One fresh device per study. Reusing a single device across studies
        # leaked GPU state on V3D and produced wrong per-mode verdicts (every
        # mode reported the same luma and grayscale was non-neutral). Missing
        # ports never touch the GPU, so they skip device creation entirely.
        device = request_device() if wgsl_path is not None else None
        try:
            rec = study_record(
                collection, glsl_path, wgsl_path, args.out_dir, device, args
            )
        except Exception as exc:  # one bad study must not abort the batch
            rec = {
                "collection": collection,
                "stem": stem,
                "glsl": glsl_path,
                "glsl_ok": False,
                "glsl_message": "",
                "wgsl": wgsl_path,
                "status": "fail",
                "validate_ok": False,
                "validate_error": f"harness exception: {exc}",
                "modes": [],
                "green": False,
                "timings_ms": {},
            }
        finally:
            if device is not None:
                try:
                    device.destroy()
                except Exception:
                    pass
        records.append(rec)
        records.sort(key=lambda r: r["stem"])
        with open(args.json, "w", encoding="utf-8") as fh:
            json.dump(records, fh, indent=2, sort_keys=True)
            fh.write("\n")
        label = rec["status"]
        passed = sum(1 for m in rec["modes"] if m.get("status") == "pass")
        print(
            f"{collection}/{stem}: {label} glsl_ok={rec['glsl_ok']} "
            f"modes={passed}/{len(args.modes)} "
            f"total={rec['timings_ms'].get('total', '?')}ms"
        )

    records.sort(key=lambda r: r["stem"])
    with open(args.json, "w", encoding="utf-8") as fh:
        json.dump(records, fh, indent=2, sort_keys=True)
        fh.write("\n")

    green = sum(1 for r in records if r.get("green"))
    print(f"-- {len(records)} studies, {green} fully green, json={args.json}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
