# Porting the next collection to WGSL

This is the one entry point for the GLSL-to-WGSL harness. Use
`~/venv/prose-render/bin/python3` for every command below. Do not `pip install`
into the system Python, and do not edit the original `.glsl` files or
`previews/` while porting.

`tools/wgsl/PORTING.md` is the translation reference. This page is the order of
operations and the platform rules that cost the previous session real time.

## Order of work

1. **Record the GLSL baseline before writing ports.** Run the batch once with no
   `<collection>/wgsl/` ports present. It is cheap, it records the
   `glslangValidator` result for every study, and it leaves one `status ==
   "missing"` record per study so you know exactly what to port.
   ```sh
   ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection <name> \
     --out-dir /tmp/<name>_qa --json wgsl_results/<name>.json
   ```
2. **Port one study at a time.** Copy each `<name>/lib/NN_x.glsl` to
   `<name>/wgsl/NN_x.wgsl` following `tools/wgsl/PORTING.md`, keeping the same
   stem. Validate that single file until it PASSes:
   ```sh
   ~/venv/prose-render/bin/python3 tools/wgsl/validate.py \
     <name>/wgsl/NN_x.wgsl
   ```
3. **Render one study in all six modes and look at the PNGs** before batching
   the whole collection. Check hero, macro, grazing, backlit, grayscale and
   anim; reject banding, clipping, black frames and non-neutral grayscale.
   ```sh
   ~/venv/prose-render/bin/python3 tools/wgsl/render.py \
     <name>/wgsl/NN_x.wgsl --out-dir /tmp/<name>_qa
   ```
4. **Batch the whole collection into its in-repo results file.**
   ```sh
   ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection <name> \
     --out-dir /tmp/<name>_qa --json wgsl_results/<name>.json
   ```
5. **Regenerate `report.md`.** If this is a later collection, pass all the
   earlier `wgsl_results/*.json` files too, so their results survive.
   ```sh
   ~/venv/prose-render/bin/python3 tools/wgsl/make_report.py \
     --json wgsl_results/ice.json wgsl_results/<name>.json --out report.md
   ```

Results live in `wgsl_results/<collection>.json`. That is a convention, not a
requirement: `--json` is always explicit, and `make_report.py` reads whatever
files you give it. Keep the directory in the repo so a later agent can rebuild
the report without this session's scratch files.

## Platform rules that cost time

- **Mesa caches V3D pipelines.** The first compile of a derivative-heavy shader
  can take ~4-5 minutes; measured 316 s for study 09 and 260 s for study 10. A
  slow first run is not a hang. Subsequent warm-cache runs are much faster.
- **Run one wgpu/`batch.py` process at a time on V3DV.** Two concurrent
  processes contend and look like pipeline-creation hangs.
- **Use `--max-seconds 0` when warm six-mode total exceeds the 60 s default
  per-study budget.** State that exception in the report. Without it, the budget
  skips the remaining modes of any study that runs long.
- **QA output is disposable.** Put render and comparison directories outside
  the repo (for example under `/tmp`). Do not commit QA PNGs, contact sheets or
  temporary JSON beyond `wgsl_results/<collection>.json`.

## What is checked

- `validate.py` uses the real naga compiler through wgpu-py and prints one
  `PASS` or `FAIL` line per file. A missing path prints
  `FAIL <path>: no such file` and exits 1, never a traceback.
- `batch.py` records one sorted array of per-study records and never aborts on
  one bad study. Missing ports are `status == "missing"`.
- `make_report.py` derives the title, collection names and summary rows from
  those records. A missing study produces one `port` failure row, not six
  per-mode rows. Collection-specific prose is kept under "Port conventions",
  with the general rules pointing at `PORTING.md`.
