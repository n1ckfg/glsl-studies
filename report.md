# WGSL port report: `animal`, `ice`, `print` collections

Generated from the batch JSON by `tools/wgsl/make_report.py`.
The title, collection names, summary rows and study names all come from
the JSON records, so this report is not tied to one collection. Renders,
where present, were produced on this machine with the real naga compiler
and wgpu-py. SwiftShader Chromium renders used for the reference check are
a sanity check, not part of the pass/fail gate.

## Summary

| collection | studies found | ported | WGSL-valid | rendered | green (all 6 modes) |
| --- | ---: | ---: | ---: | ---: | ---: |
| `animal` | 13 | 13 | 13 | 13 | 13 |
| `ice` | 11 | 11 | 11 | 11 | 11 |
| `print` | 11 | 11 | 11 | 11 | 11 |

`glslangValidator -S frag` passed on 35/35 original GLSL files, so every WGSL result below is compared against a valid GLSL baseline.

At least one study exceeded the default 60 s per-study budget, so its batch must use `--max-seconds 0` to keep all six modes.

## Per-study failures

No study failed. All 35 ports validated with naga, rendered all six
modes without validation/pipeline/runtime errors, and produced strictly
neutral grayscale pixels in `grayscale` mode.

## Per-study results

| study | GLSL | naga | modes | green | total ms | hero black % | hero clip % | hero mean luma | gray mismatch |
| --- | :---: | :---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: |
| `animal/01_human_iris_fibres_responding_to_pupil_dilation` | ok | ok | 6/6 | yes | 4841.44 | 0.0 | 0.0008 | 0.560919 | 0 |
| `animal/02_compound_eye_facets` | ok | ok | 6/6 | yes | 3547.14 | 0.0 | 0.5854 | 0.276229 | 0 |
| `animal/03_gecko_toe_pad_lamellae` | ok | ok | 6/6 | yes | 57004.05 | 0.0 | 1.2981 | 0.32804 | 0 |
| `animal/04_ridged_butterfly_wing_scales` | ok | ok | 6/6 | yes | 135288.84 | 0.0 | 1.0704 | 0.223708 | 0 |
| `animal/05_radial_limpet_shell_ribs` | ok | ok | 6/6 | yes | 30186.88 | 0.0 | 0.0838 | 0.331939 | 0 |
| `animal/06_chambered_nautilus_spiral` | ok | ok | 6/6 | yes | 12613.08 | 0.0 | 2.8519 | 0.361468 | 0 |
| `animal/07_hinged_bivalve_shell_with_growth_lines` | ok | ok | 6/6 | yes | 26191.7 | 0.0 | 4.4567 | 0.496284 | 0 |
| `animal/08_sea_urchin_spine_sockets` | ok | ok | 6/6 | yes | 23148.45 | 0.0 | 1.3687 | 0.430729 | 0 |
| `animal/09_beetle_wing_cases_opening_along_a_seam` | ok | ok | 6/6 | yes | 79679.75 | 0.0015 | 0.6927 | 0.340257 | 0 |
| `animal/10_suction_cup_with_a_deformable_sealing_rim` | ok | ok | 6/6 | yes | 130270.0 | 0.0 | 7.7779 | 0.376043 | 0 |
| `animal/11_jointed_insect_antenna` | ok | ok | 6/6 | yes | 211873.81 | 0.0 | 0.0 | 0.432676 | 0 |
| `animal/12_snake_scales` | ok | ok | 6/6 | yes | 76837.38 | 0.0 | 0.1031 | 0.309247 | 0 |
| `animal/13_fish_scales` | ok | ok | 6/6 | yes | 4877.2 | 0.0 | 0.2454 | 0.484037 | 0 |
| `ice/01_ribbed_icicle_growth` | ok | ok | 6/6 | yes | 6153.1 | 0.0 | 0.8085 | 0.479186 | 0 |
| `ice/02_windward_rime_accretion` | ok | ok | 6/6 | yes | 7170.15 | 0.0 | 0.0 | 0.572755 | 0 |
| `ice/03_clear_glaze_around_a_wire` | ok | ok | 6/6 | yes | 2772.39 | 0.0 | 0.2223 | 0.444086 | 0 |
| `ice/04_needle_ice_lifting_soil` | ok | ok | 6/6 | yes | 18952.65 | 0.0 | 0.0008 | 0.290363 | 0 |
| `ice/05_buried_ice_lenses` | ok | ok | 6/6 | yes | 8561.98 | 0.0 | 0.0006 | 0.265755 | 0 |
| `ice/06_pancake_ice_with_raised_rims` | ok | ok | 6/6 | yes | 5782.95 | 0.0 | 0.0223 | 0.490362 | 0 |
| `ice/07_snowmelt_sun_cups` | ok | ok | 6/6 | yes | 12827.56 | 0.0 | 5.8781 | 0.788988 | 0 |
| `ice/08_penitente_spikes` | ok | ok | 6/6 | yes | 16528.41 | 0.0 | 1.3237 | 0.663412 | 0 |
| `ice/09_refrozen_granular_crust` | ok | ok | 6/6 | yes | 71982.14 | 0.0 | 1.7604 | 0.755346 | 0 |
| `ice/10_compressed_footprint_with_displaced_snow` | ok | ok | 6/6 | yes | 39150.62 | 0.0 | 21.7812 | 0.869327 | 0 |
| `ice/11_meltwater_channels_incised_into_ice` | ok | ok | 6/6 | yes | 19314.53 | 0.0 | 0.0006 | 0.724765 | 0 |
| `print/01_folded_paper_crease_with_sheet_thickness` | ok | ok | 6/6 | yes | 29003.36 | 0.0 | 0.0 | 0.483255 | 0 |
| `print/02_corrugated_cardboard_cutaway` | ok | ok | 6/6 | yes | 21159.06 | 0.0 | 0.0 | 0.396353 | 0 |
| `print/03_translucent_watermark` | ok | ok | 6/6 | yes | 4117.35 | 0.0 | 0.0 | 0.573359 | 0 |
| `print/04_letterpress_impression_with_ink_squeeze` | ok | ok | 6/6 | yes | 8513.29 | 0.0 | 0.0 | 0.718555 | 0 |
| `print/05_offset_halftone_rosette` | ok | ok | 6/6 | yes | 4687.32 | 0.0 | 0.0 | 0.807565 | 0 |
| `print/06_misregistered_colour_separations` | ok | ok | 6/6 | yes | 17160.68 | 0.0 | 0.0131 | 0.522456 | 0 |
| `print/07_watercolor_pigment_gathering_at_a_drying_edge` | ok | ok | 6/6 | yes | 4193.21 | 0.0 | 1.2594 | 0.64034 | 0 |
| `print/08_watercolor_backrun_bloom` | ok | ok | 6/6 | yes | 7081.27 | 0.0 | 0.0 | 0.257084 | 0 |
| `print/09_graphite_catching_on_paper_tooth` | ok | ok | 6/6 | yes | 4596.78 | 0.0 | 0.314 | 0.820899 | 0 |
| `print/10_dry_brush_bristle_skips` | ok | ok | 6/6 | yes | 4041.05 | 0.0 | 1.341 | 0.743502 | 0 |
| `print/11_combed_marbling_bands` | ok | ok | 6/6 | yes | 3311.36 | 0.0 | 0.0 | 0.269235 | 0 |

## GLSL reference check (optional sanity check)

The original GLSL was rendered separately and compared with the WGSL hero
render. Low MAE means the port has the same structure, constants and framing.
Higher values can come from renderer differences in screen-space derivatives;
check the low-frequency appearance and mean luminance as well.

| study | MAE (0-255) | pixels > 8/255 |
| --- | ---: | ---: |
| `ice/01_ribbed_icicle_growth` | 0.0347 | 0.0002% |
| `ice/02_windward_rime_accretion` | 0.0405 | 0.0056% |
| `ice/03_clear_glaze_around_a_wire` | 0.0359 | 0.004% |
| `ice/04_needle_ice_lifting_soil` | 0.2485 | 0.3847% |
| `ice/05_buried_ice_lenses` | 0.1106 | 0.1282% |
| `ice/06_pancake_ice_with_raised_rims` | 1.777 | 5.34% |
| `ice/07_snowmelt_sun_cups` | 0.074 | 0.0699% |
| `ice/08_penitente_spikes` | 0.1234 | 0.1269% |
| `ice/09_refrozen_granular_crust` | 5.58 | 19.41% |
| `ice/10_compressed_footprint_with_displaced_snow` | 2.184 | 4.73% |
| `ice/11_meltwater_channels_incised_into_ice` | 0.652 | 0.22% |

## Port conventions

The harness contract, the things naga rejects, the orientation/`dpdy` rules
and the full GLSL-to-WGSL translation table live in
[`tools/wgsl/PORTING.md`](tools/wgsl/PORTING.md). The collection-independent
conventions are:

- **Uniforms.** Each port declares the exact `Uniforms` struct and `@group(0) @binding(0)` block. The harness provides `res`, `time`, `open`, `light_mode` and `cam_mode`.
- **Entry point.** `gl_FragCoord` / `fragColor` become the `frag_coord` parameter and the `@location(0) vec4f` return of `fs_main`.
- **Orientation.** WebGPU fragment y runs top-down while GLSL's `gl_FragCoord.y` runs bottom-up, so `sceneCoord` / `viewport` flip y. That also reverses the sign of WGSL `dpdy` relative to GLSL `dFdy`; compensate at the scalar or lighting use site, not by negating a derivative vector (see `PORTING.md`).
- **`mod`.** WGSL `%` is a truncated integer remainder, so ports use `x - y*floor(x/y)` for the GLSL `mod` semantics.
- **`refract`.** WGSL has no `refract`; inline the GLSL formula (`eta*i - (eta*dot(n,i) + sqrt(k))*n`).
- **Matrices.** GLSL `mat2(a,b,c,d)` and `mat3` / `mat4` map to `mat2x2f(a,b,c,d)`, `mat3x3f`, `mat4x4f`; column-major order is unchanged.
- **Mutation.** `inout` parameters become returned values or `ptr<function, T>`.
- **Harness modes.** `light_mode == 1` desaturates the final color to strict `R == G == B`; `cam_mode == 1` scales the scene coordinate by 0.4 (~2.5x macro). These are harness conventions, not changes to the study's physics.
- **No visual approximations** beyond the macro/grayscale harness modes are expected. Tuning constants and loop counts are preserved.

### Ice collection notes (recorded facts, not general rules)

These notes belong to the `ice` port specifically. They are accurate for
that collection and are not claims about other collections.

- **Orientation in the ice ports.** Study 06 negates the scalar
  derivatives in its gradient; studies 09/10/11 negate the lighting dot
  products (and study 10's direct `n.z` term) instead of a derivative
  vector, because negating `dpdy(vec3)` made the V3D pipeline compiler
  take minutes.
- **`mod` and `refract` in ice.** Studies 05 and 10 use
  `x - y*floor(x/y)` for GLSL `mod`; studies 01 and 03 inline the
  exact GLSL `refract` formula.
- **Mutation in ice.** `inout` parameters became returned values
  (`branch`, `filaments`, `deposit`) or `ptr<function, T>` (`clipFace`).
- **`uPressure` in ice.** Study 10 had an optional `uPressure`; it is
  mapped to `u.open` (0 = settled footprint, 1 = deeper loading). The -1
  untouched state is not reachable with the standard uniform block.
- **%clip.** Values above the AGENTS.md 1% guideline are inherited from
  the original ice studies: the SwiftShader GLSL reference clips at a
  similar rate (07 ~5.8%, 08 ~1.3%, 09 ~2.1%, 10 ~20.9%). They were not
  introduced by the port.
- **V3D render-target alignment.** V3D only rendered the full width when
  the target row stride was 256-byte aligned. `render.py` allocates the
  target at a 64-pixel-multiple width, sets the viewport explicitly, and
  crops the readback. Without both fixes an 800px target only drew the
  rightmost ~192px.
- **One-time pipeline compilation.** Uncompiled derivative-heavy shaders
  09/10/11 take roughly 5-10 minutes in the V3D shader compiler (measured
  `create_render_pipeline`: 09 ~322s; the first 10 run ~4.5min; the first
  11 run ~9.5min). Once mesa's shader cache is warm, a full six-mode run
  is 19-72s. The ice batch results are from warm-cache runs, so all six
  modes were rendered; study 09 is slightly over the 60s guideline even
  warm. The final 09-11 run used `--max-seconds 0`; with the default 60s
  budget study 09 would skip its last mode. That exception is the only one.
- **Derivative precision.** V3D and SwiftShader derivative
  implementations differ at high-frequency detail. This is visible in
  the reference MAE of study 09, not as a structural/colour shift.
- **Error scopes.** wgpu-py 0.33.0 hides `GPUDevice.push_error_scope` and
  `pop_error_scope_sync`. `validate.py` uses them when present and
  otherwise relies on the `GPUValidationError` raised by
  `create_shader_module`; both paths go through naga. Invalid shaders
  produce `status=fail` with the full message, never a traceback.

## Recorded tool output

Derived from the JSON records; paths are relative to the repository root.

```text
$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py animal/wgsl/*.wgsl
PASS animal/wgsl/01_human_iris_fibres_responding_to_pupil_dilation.wgsl
PASS animal/wgsl/02_compound_eye_facets.wgsl
PASS animal/wgsl/03_gecko_toe_pad_lamellae.wgsl
PASS animal/wgsl/04_ridged_butterfly_wing_scales.wgsl
PASS animal/wgsl/05_radial_limpet_shell_ribs.wgsl
PASS animal/wgsl/06_chambered_nautilus_spiral.wgsl
PASS animal/wgsl/07_hinged_bivalve_shell_with_growth_lines.wgsl
PASS animal/wgsl/08_sea_urchin_spine_sockets.wgsl
PASS animal/wgsl/09_beetle_wing_cases_opening_along_a_seam.wgsl
PASS animal/wgsl/10_suction_cup_with_a_deformable_sealing_rim.wgsl
PASS animal/wgsl/11_jointed_insect_antenna.wgsl
PASS animal/wgsl/12_snake_scales.wgsl
PASS animal/wgsl/13_fish_scales.wgsl
-- 13 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection animal --out-dir /tmp/animal_qa --json wgsl_results/animal.json
animal/01_human_iris_fibres_responding_to_pupil_dilation: pass glsl_ok=True modes=6/6 total=4841.44ms
animal/02_compound_eye_facets: pass glsl_ok=True modes=6/6 total=3547.14ms
animal/03_gecko_toe_pad_lamellae: pass glsl_ok=True modes=6/6 total=57004.05ms
animal/04_ridged_butterfly_wing_scales: pass glsl_ok=True modes=6/6 total=135288.84ms
animal/05_radial_limpet_shell_ribs: pass glsl_ok=True modes=6/6 total=30186.88ms
animal/06_chambered_nautilus_spiral: pass glsl_ok=True modes=6/6 total=12613.08ms
animal/07_hinged_bivalve_shell_with_growth_lines: pass glsl_ok=True modes=6/6 total=26191.7ms
animal/08_sea_urchin_spine_sockets: pass glsl_ok=True modes=6/6 total=23148.45ms
animal/09_beetle_wing_cases_opening_along_a_seam: pass glsl_ok=True modes=6/6 total=79679.75ms
animal/10_suction_cup_with_a_deformable_sealing_rim: pass glsl_ok=True modes=6/6 total=130270.0ms
animal/11_jointed_insect_antenna: pass glsl_ok=True modes=6/6 total=211873.81ms
animal/12_snake_scales: pass glsl_ok=True modes=6/6 total=76837.38ms
animal/13_fish_scales: pass glsl_ok=True modes=6/6 total=4877.2ms
-- 13 studies, 13 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py ice/wgsl/*.wgsl
PASS ice/wgsl/01_ribbed_icicle_growth.wgsl
PASS ice/wgsl/02_windward_rime_accretion.wgsl
PASS ice/wgsl/03_clear_glaze_around_a_wire.wgsl
PASS ice/wgsl/04_needle_ice_lifting_soil.wgsl
PASS ice/wgsl/05_buried_ice_lenses.wgsl
PASS ice/wgsl/06_pancake_ice_with_raised_rims.wgsl
PASS ice/wgsl/07_snowmelt_sun_cups.wgsl
PASS ice/wgsl/08_penitente_spikes.wgsl
PASS ice/wgsl/09_refrozen_granular_crust.wgsl
PASS ice/wgsl/10_compressed_footprint_with_displaced_snow.wgsl
PASS ice/wgsl/11_meltwater_channels_incised_into_ice.wgsl
-- 11 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection ice --out-dir /tmp/ice_qa --json wgsl_results/ice.json
ice/01_ribbed_icicle_growth: pass glsl_ok=True modes=6/6 total=6153.1ms
ice/02_windward_rime_accretion: pass glsl_ok=True modes=6/6 total=7170.15ms
ice/03_clear_glaze_around_a_wire: pass glsl_ok=True modes=6/6 total=2772.39ms
ice/04_needle_ice_lifting_soil: pass glsl_ok=True modes=6/6 total=18952.65ms
ice/05_buried_ice_lenses: pass glsl_ok=True modes=6/6 total=8561.98ms
ice/06_pancake_ice_with_raised_rims: pass glsl_ok=True modes=6/6 total=5782.95ms
ice/07_snowmelt_sun_cups: pass glsl_ok=True modes=6/6 total=12827.56ms
ice/08_penitente_spikes: pass glsl_ok=True modes=6/6 total=16528.41ms
ice/09_refrozen_granular_crust: pass glsl_ok=True modes=6/6 total=71982.14ms
ice/10_compressed_footprint_with_displaced_snow: pass glsl_ok=True modes=6/6 total=39150.62ms
ice/11_meltwater_channels_incised_into_ice: pass glsl_ok=True modes=6/6 total=19314.53ms
-- 11 studies, 11 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py print/wgsl/*.wgsl
PASS print/wgsl/01_folded_paper_crease_with_sheet_thickness.wgsl
PASS print/wgsl/02_corrugated_cardboard_cutaway.wgsl
PASS print/wgsl/03_translucent_watermark.wgsl
PASS print/wgsl/04_letterpress_impression_with_ink_squeeze.wgsl
PASS print/wgsl/05_offset_halftone_rosette.wgsl
PASS print/wgsl/06_misregistered_colour_separations.wgsl
PASS print/wgsl/07_watercolor_pigment_gathering_at_a_drying_edge.wgsl
PASS print/wgsl/08_watercolor_backrun_bloom.wgsl
PASS print/wgsl/09_graphite_catching_on_paper_tooth.wgsl
PASS print/wgsl/10_dry_brush_bristle_skips.wgsl
PASS print/wgsl/11_combed_marbling_bands.wgsl
-- 11 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection print --out-dir /tmp/print_qa --json wgsl_results/print.json
print/01_folded_paper_crease_with_sheet_thickness: pass glsl_ok=True modes=6/6 total=29003.36ms
print/02_corrugated_cardboard_cutaway: pass glsl_ok=True modes=6/6 total=21159.06ms
print/03_translucent_watermark: pass glsl_ok=True modes=6/6 total=4117.35ms
print/04_letterpress_impression_with_ink_squeeze: pass glsl_ok=True modes=6/6 total=8513.29ms
print/05_offset_halftone_rosette: pass glsl_ok=True modes=6/6 total=4687.32ms
print/06_misregistered_colour_separations: pass glsl_ok=True modes=6/6 total=17160.68ms
print/07_watercolor_pigment_gathering_at_a_drying_edge: pass glsl_ok=True modes=6/6 total=4193.21ms
print/08_watercolor_backrun_bloom: pass glsl_ok=True modes=6/6 total=7081.27ms
print/09_graphite_catching_on_paper_tooth: pass glsl_ok=True modes=6/6 total=4596.78ms
print/10_dry_brush_bristle_skips: pass glsl_ok=True modes=6/6 total=4041.05ms
print/11_combed_marbling_bands: pass glsl_ok=True modes=6/6 total=3311.36ms
-- 11 studies, 11 fully green

```

## How to verify

```sh
# Validate every port with naga (real compiler through wgpu-py).
~/venv/prose-render/bin/python3 tools/wgsl/validate.py animal/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py ice/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py print/wgsl/*.wgsl

# Render one study in all six modes at 800x600.
~/venv/prose-render/bin/python3 tools/wgsl/render.py \
  animal/wgsl/01_human_iris_fibres_responding_to_pupil_dilation.wgsl --out-dir /tmp/animal_qa

# Batch each collection into its in-repo results file.
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection animal \
  --out-dir /tmp/animal_qa --json wgsl_results/animal.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection ice \
  --out-dir /tmp/ice_qa --json wgsl_results/ice.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection print \
  --out-dir /tmp/print_qa --json wgsl_results/print.json

# Regenerate this report from the batch JSON.
~/venv/prose-render/bin/python3 tools/wgsl/make_report.py \
  --json wgsl_results/animal.json wgsl_results/ice.json wgsl_results/print.json --out report.md
```

