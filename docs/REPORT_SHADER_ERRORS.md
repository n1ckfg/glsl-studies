# Shader errors

Seven of the 415 studies that have an HTML page fail to render in Chrome on Apple Silicon. The shader sources in `lib/` have not been changed.

## Crashing shaders

| Shader | HTML page |
| --- | --- |
| [ceramics/lib/06_hand_blown_glass_seeds_and_striae.glsl](../ceramics/lib/06_hand_blown_glass_seeds_and_striae.glsl) | [page](../ceramics/06_hand_blown_glass_seeds_and_striae.html) |
| [foams/lib/05_natural_cork_lenticels_and_cells.glsl](../foams/lib/05_natural_cork_lenticels_and_cells.glsl) | [page](../foams/05_natural_cork_lenticels_and_cells.html) |
| [fungi_marine/lib/08_bath_sponge_oscula_canals.glsl](../fungi_marine/lib/08_bath_sponge_oscula_canals.glsl) | [page](../fungi_marine/08_bath_sponge_oscula_canals.html) |
| [fungi_marine/lib/09_iridescent_wet_algal_biofilm.glsl](../fungi_marine/lib/09_iridescent_wet_algal_biofilm.glsl) | [page](../fungi_marine/09_iridescent_wet_algal_biofilm.html) |
| [metals/lib/03_metallic_flake_clearcoat_car_paint.glsl](../metals/lib/03_metallic_flake_clearcoat_car_paint.glsl) | [page](../metals/03_metallic_flake_clearcoat_car_paint.html) |
| [metals/lib/08_electroplated_chrome_blistering.glsl](../metals/lib/08_electroplated_chrome_blistering.glsl) | [page](../metals/08_electroplated_chrome_blistering.html) |
| [thermal/lib/03_lichtenberg_electrical_breakdown.glsl](../thermal/lib/03_lichtenberg_electrical_breakdown.glsl) | [page](../thermal/03_lichtenberg_electrical_breakdown.html) |

## Error

All seven log the same error:

```
GL_INVALID_OPERATION: Error: 0x00000502, in ../../third_party/angle/src/libANGLE/renderer/metal/mtl_pipeline_cache.mm, CreateRenderPipelineState:123. Internal error. Metal error: Compiler encountered an internal error
```

The GLSL compiles and links without error. The failure comes at the first draw, when Metal builds the render pipeline. The page stays blank, and in most runs the WebGL context is then lost. In one test session, after `ceramics/06` failed, Chrome gave no WebGL context to any page opened afterwards until it was relaunched, so one crashing shader can make other pages look broken.

## What was tested

| Test | Result |
| --- | --- |
| HTML page, Chrome on ANGLE Metal | All 7 fail |
| Raw `lib/` shader in a minimal WebGL2 host, 160 x 120, ANGLE Metal | All 7 link, then draw nothing |
| The same minimal host on ANGLE SwiftShader (software) | All 7 render |

The HTML wrapper is therefore not the cause. Each shader in the minimal-host tests ran in a fresh browser.

Environment: headless Chrome 158.0.8127.88, macOS 15.7.4, Apple M2 Max. Tested 2026-12-01.

## Not established

- Which construct in each shader triggers the compiler error.
- Whether other GPUs, drivers, browsers or macOS versions are affected. Only this machine was tested.
