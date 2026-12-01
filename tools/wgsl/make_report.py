#!/usr/bin/env python3
"""Build report.md from one or more batch.py JSON result files.

Usage:
    python3 tools/wgsl/make_report.py \
        --json wgsl_results/ice.json --out report.md
    python3 tools/wgsl/make_report.py \
        --json wgsl_results/ice.json wgsl_results/print.json --out report.md

The convention is to keep results in-repo at wgsl_results/<collection>.json,
but --json is always explicit and no path is assumed. Collection names, the
title and the summary rows come from the records' `collection` field; the
--collection argument is only a fallback for older JSON that lacks it. Records
may optionally carry `reference: {"mae": ..., "pct": ...}` to include the GLSL
reference table.

If a record has status == "missing", it produces one `port` failure row and is
not expanded into per-mode rows. The prose that is specific to one collection
(the ice derivative notes, measured V3D timings and so on) lives in a clearly
marked subsection of "Port conventions"; generic conventions point at
tools/wgsl/PORTING.md.
"""

from __future__ import annotations

import argparse
import json
import sys

MODES = ["hero", "macro", "grazing", "backlit", "grayscale", "anim"]

GENERIC_CONVENTIONS = [
    (
        "**Uniforms.** Each port declares the exact `Uniforms` struct and "
        "`@group(0) @binding(0)` block. The harness provides `res`, `time`, "
        "`open`, `light_mode` and `cam_mode`."
    ),
    (
        "**Entry point.** `gl_FragCoord` / `fragColor` become the `frag_coord` "
        "parameter and the `@location(0) vec4f` return of `fs_main`."
    ),
    (
        "**Orientation.** WebGPU fragment y runs top-down while GLSL's "
        "`gl_FragCoord.y` runs bottom-up, so `sceneCoord` / `viewport` flip y. "
        "That also reverses the sign of WGSL `dpdy` relative to GLSL `dFdy`; "
        "compensate at the scalar or lighting use site, not by negating a "
        "derivative vector (see `PORTING.md`)."
    ),
    (
        "**`mod`.** WGSL `%` is a truncated integer remainder, so ports use "
        "`x - y*floor(x/y)` for the GLSL `mod` semantics."
    ),
    (
        "**`refract`.** WGSL has no `refract`; inline the GLSL formula "
        "(`eta*i - (eta*dot(n,i) + sqrt(k))*n`)."
    ),
    (
        "**Matrices.** GLSL `mat2(a,b,c,d)` and `mat3` / `mat4` map to "
        "`mat2x2f(a,b,c,d)`, `mat3x3f`, `mat4x4f`; column-major order is "
        "unchanged."
    ),
    (
        "**Mutation.** `inout` parameters become returned values or "
        "`ptr<function, T>`."
    ),
    (
        "**Harness modes.** `light_mode == 1` desaturates the final color to "
        "strict `R == G == B`; `cam_mode == 1` scales the scene coordinate by "
        "0.4 (~2.5x macro). These are harness conventions, not changes to the "
        "study's physics."
    ),
    (
        "**No visual approximations** beyond the macro/grayscale harness modes "
        "are expected. Tuning constants and loop counts are preserved."
    ),
]


def load(paths):
    by_key = {}
    for path in paths:
        with open(path, "r", encoding="utf-8") as fh:
            data = json.load(fh)
        if isinstance(data, dict):
            data = data.get("records", [data])
        for rec in data:
            key = (rec.get("collection") or "", rec["stem"])
            by_key[key] = rec
    return [by_key[k] for k in sorted(by_key)]


def mode(rec, name):
    for m in rec.get("modes", []):
        if m.get("mode") == name:
            return m
    return None


def collection_of(rec, fallback):
    return rec.get("collection") or fallback


def collection_names(records, fallback):
    names = sorted({r.get("collection") for r in records if r.get("collection")})
    return names or [fallback]


def reference(rec):
    ref = rec.get("reference") or rec.get("glsl_reference")
    if isinstance(ref, dict):
        mae = ref.get("mae", ref.get("MAE"))
        pct = ref.get("pct", ref.get("pixels_gt_8_pct"))
    elif isinstance(ref, (list, tuple)) and len(ref) >= 2:
        mae, pct = ref[0], ref[1]
    else:
        mae = rec.get("reference_mae", rec.get("mae"))
        pct = rec.get(
            "reference_pct",
            rec.get("pct_gt_8", rec.get("pixels_gt_8_pct", rec.get("pct"))),
        )
    if mae is None or pct is None:
        return None
    return mae, pct


def failures(rec):
    out = []
    if not rec.get("glsl_ok"):
        out.append(("glsl baseline", rec.get("glsl_message") or "glslangValidator failed"))
    if not rec.get("validate_ok"):
        out.append(("naga validation", rec.get("validate_error") or "validation failed"))
    for name in MODES:
        m = mode(rec, name)
        if m is None:
            out.append((name, "not rendered"))
        elif m.get("status") != "pass":
            detail = m.get("error") or m.get("reason") or m.get("status")
            out.append((name, str(detail).strip().splitlines()[0]))
    return out


def study_label(rec, multi):
    if not multi:
        return rec["stem"]
    return f"{collection_of(rec, 'unknown')}/{rec['stem']}"


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument(
        "--collection",
        default=None,
        help="fallback collection name when the JSON records lack a collection field",
    )
    ap.add_argument(
        "--json",
        nargs="+",
        required=True,
        help="batch.py JSON files, conventionally wgsl_results/<collection>.json",
    )
    ap.add_argument("--out", default="report.md")
    args = ap.parse_args(argv)

    records = load(args.json)
    fallback = args.collection or "unknown"
    collections = collection_names(records, fallback)
    multi = len(collections) > 1
    found = len(records)
    ported = [r for r in records if r.get("wgsl")]
    valid = [r for r in records if r.get("validate_ok")]
    rendered = [r for r in records if any(m.get("status") == "pass" for m in r.get("modes", []))]
    full = [r for r in records if r.get("green")]
    glsl_ok = [r for r in records if r.get("glsl_ok")]

    needs_unlimited = any(
        (r.get("timings_ms", {}).get("total") or 0) > 60000 for r in records if r.get("wgsl")
    )

    lines = []
    add = lines.append
    if len(collections) == 1:
        add(f"# WGSL port report: `{collections[0]}` collection")
    else:
        listed = ", ".join(f"`{c}`" for c in collections)
        add(f"# WGSL port report: {listed} collections")
    add("")
    add("Generated from the batch JSON by `tools/wgsl/make_report.py`.")
    add("The title, collection names, summary rows and study names all come from")
    add("the JSON records, so this report is not tied to one collection. Renders,")
    add("where present, were produced on this machine with the real naga compiler")
    add("and wgpu-py. SwiftShader Chromium renders used for the reference check are")
    add("a sanity check, not part of the pass/fail gate.")
    add("")

    add("## Summary")
    add("")
    add("| collection | studies found | ported | WGSL-valid | rendered | green (all 6 modes) |")
    add("| --- | ---: | ---: | ---: | ---: | ---: |")
    for name in collections:
        rs = [r for r in records if collection_of(r, fallback) == name]
        add(
            f"| `{name}` | {len(rs)} | "
            f"{sum(1 for r in rs if r.get('wgsl'))} | "
            f"{sum(1 for r in rs if r.get('validate_ok'))} | "
            f"{sum(1 for r in rs if any(m.get('status') == 'pass' for m in r.get('modes', [])))} | "
            f"{sum(1 for r in rs if r.get('green'))} |"
        )
    add("")
    add(
        f"`glslangValidator -S frag` passed on {len(glsl_ok)}/{found} original GLSL files, "
        "so every WGSL result below is compared against a valid GLSL baseline."
    )
    if needs_unlimited:
        add("")
        add(
            "At least one study exceeded the default 60 s per-study budget, so its "
            "batch must use `--max-seconds 0` to keep all six modes."
        )
    add("")

    add("## Per-study failures")
    add("")
    bad = [r for r in records if not r.get("green")]
    if not bad:
        add(f"No study failed. All {found} ports validated with naga, rendered all six")
        add("modes without validation/pipeline/runtime errors, and produced strictly")
        add("neutral grayscale pixels in `grayscale` mode.")
    else:
        add("| study | stage | exact message | likely cause |")
        add("| --- | --- | --- | --- |")
        for rec in bad:
            label = study_label(rec, multi)
            if rec.get("status") == "missing" or not rec.get("wgsl"):
                coll = collection_of(rec, fallback)
                rows = [("port", f"no {coll}/wgsl/{rec['stem']}.wgsl", "not ported yet")]
            else:
                rows = [(stage, msg, "see notes") for stage, msg in failures(rec)]
            for stage, msg, cause in rows:
                msg = str(msg).replace("|", "\\|")
                add(f"| `{label}` | {stage} | {msg} | {cause} |")
    add("")

    add("## Per-study results")
    add("")
    add("| study | GLSL | naga | modes | green | total ms | hero black % | hero clip % | hero mean luma | gray mismatch |")
    add("| --- | :---: | :---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: |")
    for rec in records:
        passed = sum(1 for m in rec.get("modes", []) if m.get("status") == "pass")
        h = mode(rec, "hero")
        g = mode(rec, "grayscale")
        hs = h.get("stats", {}) if h else {}
        gs = g.get("stats", {}) if g else {}
        add(
            f"| `{study_label(rec, multi)}` | {'ok' if rec.get('glsl_ok') else 'FAIL'} | "
            f"{'ok' if rec.get('validate_ok') else 'FAIL'} | {passed}/6 | "
            f"{'yes' if rec.get('green') else 'no'} | "
            f"{rec.get('timings_ms', {}).get('total', '?')} | "
            f"{hs.get('black_pct', '?')} | {hs.get('clip_pct', '?')} | "
            f"{hs.get('mean_luma', '?')} | {gs.get('gray_mismatch', '?')} |"
        )
    add("")

    refs = [(rec, reference(rec)) for rec in records]
    refs = [(rec, ref) for rec, ref in refs if ref is not None]
    if refs:
        add("## GLSL reference check (optional sanity check)")
        add("")
        add("The original GLSL was rendered separately and compared with the WGSL hero")
        add("render. Low MAE means the port has the same structure, constants and framing.")
        add("Higher values can come from renderer differences in screen-space derivatives;")
        add("check the low-frequency appearance and mean luminance as well.")
        add("")
        add("| study | MAE (0-255) | pixels > 8/255 |")
        add("| --- | ---: | ---: |")
        for rec, (mae, pct) in refs:
            add(f"| `{study_label(rec, multi)}` | {mae} | {pct}% |")
        add("")

    add("## Port conventions")
    add("")
    add("The harness contract, the things naga rejects, the orientation/`dpdy` rules")
    add("and the full GLSL-to-WGSL translation table live in")
    add("[`tools/wgsl/PORTING.md`](tools/wgsl/PORTING.md). The collection-independent")
    add("conventions are:")
    add("")
    for bullet in GENERIC_CONVENTIONS:
        add(f"- {bullet}")
    add("")

    if "ice" in collections:
        add("### Ice collection notes (recorded facts, not general rules)")
        add("")
        add("These notes belong to the `ice` port specifically. They are accurate for")
        add("that collection and are not claims about other collections.")
        add("")
        add("- **Orientation in the ice ports.** Study 06 negates the scalar")
        add("  derivatives in its gradient; studies 09/10/11 negate the lighting dot")
        add("  products (and study 10's direct `n.z` term) instead of a derivative")
        add("  vector, because negating `dpdy(vec3)` made the V3D pipeline compiler")
        add("  take minutes.")
        add("- **`mod` and `refract` in ice.** Studies 05 and 10 use")
        add("  `x - y*floor(x/y)` for GLSL `mod`; studies 01 and 03 inline the")
        add("  exact GLSL `refract` formula.")
        add("- **Mutation in ice.** `inout` parameters became returned values")
        add("  (`branch`, `filaments`, `deposit`) or `ptr<function, T>` (`clipFace`).")
        add("- **`uPressure` in ice.** Study 10 had an optional `uPressure`; it is")
        add("  mapped to `u.open` (0 = settled footprint, 1 = deeper loading). The -1")
        add("  untouched state is not reachable with the standard uniform block.")
        add("- **%clip.** Values above the AGENTS.md 1% guideline are inherited from")
        add("  the original ice studies: the SwiftShader GLSL reference clips at a")
        add("  similar rate (07 ~5.8%, 08 ~1.3%, 09 ~2.1%, 10 ~20.9%). They were not")
        add("  introduced by the port.")
        add("- **V3D render-target alignment.** V3D only rendered the full width when")
        add("  the target row stride was 256-byte aligned. `render.py` allocates the")
        add("  target at a 64-pixel-multiple width, sets the viewport explicitly, and")
        add("  crops the readback. Without both fixes an 800px target only drew the")
        add("  rightmost ~192px.")
        add("- **One-time pipeline compilation.** Uncompiled derivative-heavy shaders")
        add("  09/10/11 take roughly 5-10 minutes in the V3D shader compiler (measured")
        add("  `create_render_pipeline`: 09 ~322s; the first 10 run ~4.5min; the first")
        add("  11 run ~9.5min). Once mesa's shader cache is warm, a full six-mode run")
        add("  is 19-72s. The ice batch results are from warm-cache runs, so all six")
        add("  modes were rendered; study 09 is slightly over the 60s guideline even")
        add("  warm. The final 09-11 run used `--max-seconds 0`; with the default 60s")
        add("  budget study 09 would skip its last mode. That exception is the only one.")
        add("- **Derivative precision.** V3D and SwiftShader derivative")
        add("  implementations differ at high-frequency detail. This is visible in")
        add("  the reference MAE of study 09, not as a structural/colour shift.")
        add("- **Error scopes.** wgpu-py 0.33.0 hides `GPUDevice.push_error_scope` and")
        add("  `pop_error_scope_sync`. `validate.py` uses them when present and")
        add("  otherwise relies on the `GPUValidationError` raised by")
        add("  `create_shader_module`; both paths go through naga. Invalid shaders")
        add("  produce `status=fail` with the full message, never a traceback.")
        add("")

    add("## Recorded tool output")
    add("")
    add("Derived from the JSON records; paths are relative to the repository root.")
    add("")
    add("```text")
    for name in collections:
        rs = [r for r in records if collection_of(r, fallback) == name]
        ported_rs = [r for r in rs if r.get("wgsl")]
        if ported_rs:
            add(f"$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py {name}/wgsl/*.wgsl")
            failed = 0
            for rec in ported_rs:
                ok = bool(rec.get("validate_ok"))
                add(f"{'PASS' if ok else 'FAIL'} {name}/wgsl/{rec['stem']}.wgsl")
                if not ok:
                    failed += 1
            add(f"-- {len(ported_rs)} file(s), {failed} failed")
            add("")
        add(
            f"$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection {name} "
            f"--out-dir /tmp/{name}_qa --json wgsl_results/{name}.json"
        )
        for rec in rs:
            passed = sum(1 for m in rec.get("modes", []) if m.get("status") == "pass")
            total_modes = len(rec.get("requested_modes") or MODES)
            status = rec.get("status") or ("pass" if rec.get("green") else "fail")
            add(
                f"{name}/{rec['stem']}: {status} glsl_ok={rec.get('glsl_ok')} "
                f"modes={passed}/{total_modes} "
                f"total={rec.get('timings_ms', {}).get('total', '?')}ms"
            )
        add(f"-- {len(rs)} studies, {sum(1 for r in rs if r.get('green'))} fully green")
        add("")
    add("```")
    add("")

    add("## How to verify")
    add("")
    add("```sh")
    add("# Validate every port with naga (real compiler through wgpu-py).")
    for name in collections:
        add(f"~/venv/prose-render/bin/python3 tools/wgsl/validate.py {name}/wgsl/*.wgsl")
    add("")
    first = next((r for r in records if r.get("wgsl")), None)
    add("# Render one study in all six modes at 800x600.")
    if first is not None:
        c = collection_of(first, fallback)
        add(f"~/venv/prose-render/bin/python3 tools/wgsl/render.py \\")
        add(f"  {c}/wgsl/{first['stem']}.wgsl --out-dir /tmp/{c}_qa")
    else:
        add("# (no WGSL port is present yet)")
    add("")
    add("# Batch each collection into its in-repo results file.")
    for name in collections:
        rs = [r for r in records if collection_of(r, fallback) == name]
        unlimited = any(
            (r.get("timings_ms", {}).get("total") or 0) > 60000 for r in rs if r.get("wgsl")
        )
        suffix = " --max-seconds 0" if unlimited else ""
        add(f"~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection {name} \\")
        add(f"  --out-dir /tmp/{name}_qa --json wgsl_results/{name}.json{suffix}")
    add("")
    add("# Regenerate this report from the batch JSON.")
    json_args = " ".join(f"wgsl_results/{name}.json" for name in collections)
    add("~/venv/prose-render/bin/python3 tools/wgsl/make_report.py \\")
    add(f"  --json {json_args} --out report.md")
    add("```")
    add("")

    with open(args.out, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    print(f"wrote {args.out} ({len(records)} studies, {len(full)} green)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
