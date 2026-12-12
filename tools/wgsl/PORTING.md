# Porting a GLSL ES 3.00 study to WGSL

This is the working convention for the `tools/wgsl` harness and the
`<collection>/wgsl/NN_name.wgsl` ports. Study names and IDs must stay identical
to `<collection>/lib/NN_name.glsl`.

## Harness contract

Every port is a standalone fragment module that declares exactly:

```wgsl
struct Uniforms {
    res: vec2f,        // offset 0  - drawing buffer size in px
    time: f32,         // offset 8  - elapsed seconds
    open: f32,         // offset 12 - 0.0 / 1.0 alternate state
    light_mode: i32,   // offset 16 - 0 Hero, 1 Neutral Grayscale, 2 Grazing, 3 Backlit
    cam_mode: i32,     // offset 20 - 0 Hero framing, 1 Macro close-up
    _pad0: i32, _pad1: i32,
};
@group(0) @binding(0) var<uniform> u: Uniforms;

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f { ... }
```

`tools/wgsl/render.py` supplies the full-screen-triangle vertex shader and the
uniform buffer. The first 32 bytes are the original core block above and stay
byte-identical; a port that only needs those may keep declaring just the
32-byte `Uniforms` struct, which binds the same 192-byte buffer. A port that
needs study values (camera, exposure, family extras, terrain) declares the
additional trailing members it uses, in this order:

```wgsl
    // 32  cam_pos        vec3f      172  slide          f32
    // 48  cam_target     vec3f      176  reference      i32 (bool as 0/1)
    // 64  light_dir      vec3f      180  tide           f32
    // 76  cam_fov        f32        184..191 implicit pad (vec3f gives align 16)
    // 80  internal_light f32        192  total size
    // ... see tools/wgsl/render.py for the complete offset table
```

Because `vec3f` has size 12 (alignment 16), `slide` naturally follows
`wind_dir` at 172, in bytes that were tail padding in the old 176-byte struct.

`tools/wgsl/study_uniforms.py` maps a study's own HTML uniform names onto those
fields (`uEye` -> `cam_pos`, `uSlide` -> `slide`, `uWindHeading` -> `wind_dir`
x/z, ...). The harness's mode arguments still own the five core names, so an
HTML alias never overrides `res`/`time`/`open`/`light_mode`/`cam_mode`. A port
must not declare the vertex stage or a bind group layout.

`light_mode == 1` must end in strict `R == G == B`. The ice ports use a shared
`finish(vec3f)` helper that desaturates there. `cam_mode == 1` scales the scene
coordinate by 0.4 (~2.5x macro).

## Things naga rejects (and how to avoid them)

- **No swizzle assignment.** `org.xy = ...` is an error. Rebuild the vector:
  `org = vec3f(org.xy - lean*org.z, org.z);`.
- **`refract` does not exist.** Inline the GLSL formula:
  `k = 1 - eta*eta*(1 - dot(n,i)^2); eta*i - (eta*dot(n,i)+sqrt(k))*n`.
- **No `mod` semantics for floats.** `%` is integer-only and truncated. Use
  `x - y*floor(x/y)` for GLSL `mod`.
- **`select(false_value, true_value, condition)`.** Argument order is the
  opposite of GLSL `mix` / ternary.
- **`atan(y, x)` is `atan2(y, x)`**, not `atan`.
- **No `dFdx` / `dFdy` names.** Use `dpdx` / `dpdy`; `fwidth` keeps its name.
- **Matrix names** are `mat2x2f`, `mat3x3f`, `mat4x4f` (or `mat3f`). Same
  column-major order as GLSL.
- **`inout` parameters** become returned values (`fn branch(color: vec3f, ...) ->
  vec3f`) or `ptr<function, T>` when there are several (`clipFace`).
- **Locals are immutable by default.** Use `let` for values, `var` when
  reassigned. `for (int i = 0; ...)` becomes
  `for (var i: i32 = 0; ...; i = i + 1)`.
- **`gl_FragCoord` and `fragColor` are not globals.** Use the `frag_coord`
  entry-point parameter and the return value. Pass `frag_coord` to
  `sceneCoord` / `viewport`.
- **`pow` with a negative base is invalid.** Keep the GLSL guards:
  `pow(max(x, 0.0), ...)`, `pow(abs(x), ...)`, `pow(1.0 - t, ...)` with
  `t` clamped.
- **Loops must be statically bounded.** `while (true)` is not portable; keep
  the original fixed iteration counts.

### Orientation and `dpdy`

WebGPU's fragment y is top-down; GLSL's `gl_FragCoord.y` is bottom-up. The ports
flip y in `sceneCoord` / `viewport`, which makes the image match the GLSL study.
That flip also means **WGSL `dpdy(p)` is the negative of GLSL `dFdy(p)`**.
Compensate where the derivative is used:

- Study 06 negates the scalar derivatives in its gradient (`dy = -dpdy(p)`,
  `-dpdy(f.h)`).
- Studies 09/10/11 build a normal with `cross(dpdx(pos), dpdy(pos))`, which is
  the negative of the GLSL normal, and negate the **dot product** at the
  shading site (`max(-dot(n, sun), 0.0)`; study 10 also flips its direct `n.z`
  term).

Do **not** write `-dpdy(vec3)` or `cross(dpdx, -dpdy)` for these heavy shaders:
on the Pi 4 V3D compiler it turns a sub-second pipeline compile into a 5-10
minute one. Compensate at the scalar/lighting use site instead.

## Translation table

| GLSL ES 3.00 | WGSL |
| --- | --- |
| `#version`, `precision`, `#define` | drop; expand macros by hand |
| `vec2/3/4`, `ivec*`, `bvec*` | `vec2f/3f/4f`, `vec2i/3i/4i`, `vec2<bool>`... |
| `mat2/3/4` | `mat2x2f/3x3f/4x4f` (or `mat3f`) |
| `1`, `2.0` int/float mixing | write floats (`1.0`); `f32(i)`, `vec3f(f32(i))` |
| `uniform vec2 uResolution` | members of `Uniforms` (`u.res`) |
| `gl_FragCoord.xy` | `frag_coord.xy` (flip y at the scene-coordinate helper) |
| `fragColor` | `return vec4f(...)` from `fs_main` |
| `discard;` | `discard;` (unchanged) |
| `mod(x, y)` | `x - y*floor(x/y)` |
| `mix(a, b, t)` | `mix(a, b, t)` |
| `mix(a, b, bvec)` / ternary | `select(a, b, cond)` (false value first) |
| `atan(y, x)` | `atan2(y, x)` |
| `inversesqrt` | `inverseSqrt` |
| `refract(I, N, eta)` | inline the formula (no builtin) |
| `dFdx` / `dFdy` | `dpdx` / `dpdy` (negate for the y flip) |
| `fwidth` | `fwidth` |
| `floatBitsToInt` / `intBitsToFloat` | `bitcast<i32>()` / `bitcast<f32>()` |
| `m * v`, `v * m` | unchanged (both column-major) |
| `mat3(m4)` | `mat3x3f(m4)` |
| `out` / `inout` | returned struct/value or `ptr<function, T>` |
| struct constructor | positional, same order |
| `float(i)` | `f32(i)` |
| `const` array | `const name: array<T, N> = array<T, N>(...)` |

Same names in WGSL: `abs, acos, asin, ceil, clamp, cos, cross, distance, dot,
exp, exp2, faceForward, floor, fract, length, log, log2, max, min, normalize,
pow, reflect, round, sign, sin, smoothstep, sqrt, step, tan, transpose`.

## Tools

```sh
# naga validation (real compiler)
~/venv/prose-render/bin/python3 tools/wgsl/validate.py ice/wgsl/*.wgsl

# one study, six modes -> PNG + stats
~/venv/prose-render/bin/python3 tools/wgsl/render.py \
  ice/wgsl/01_ribbed_icicle_growth.wgsl --out-dir /tmp/ice_qa

# whole collection -> sorted JSON + PNGs
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection ice \
  --out-dir /tmp/ice_qa --json /tmp/ice_results.json

# optional GLSL oracle (headless Chromium/SwiftShader)
~/venv/prose-render/bin/python3 tools/wgsl/glsl_reference.py \
  ice/lib/01_ribbed_icicle_growth.glsl --out /tmp/ref01.png \
  --compare /tmp/ice_qa/01_ribbed_icicle_growth_hero.png

# rebuild report.md
~/venv/prose-render/bin/python3 tools/wgsl/make_report.py --collection ice \
  --json /tmp/ice_results.json --out report.md
```

The GLSL oracle binds every scalar/vector uniform a study declares, not just
`uResolution`. Defaults match the WGSL harness hero mode (`uTime=1.2`,
`uOpen=0`, `uBgColor=-1`, `uLightMode=0`, `uCamMode=0`, `uColorMode=0`); override
them with `--time`, `--open`, `--bg`, `--light-mode` and `--color-mode`. The
effective pins are printed to stderr as `PINS [...]`.

## Platform notes (Pi 4 V3D)

- **256-byte row stride.** V3D only rasterizes the full width when the render
  target row stride is 256-byte aligned. `render.py` allocates the texture at a
  64-pixel-multiple width, calls `set_viewport` explicitly, and crops the
  readback. Without both, an 800px target only draws its rightmost ~192px.
- **Shader cache.** Mesa caches compiled V3D pipelines. The first uncached
  pipeline for the derivative-heavy studies 09/10/11 takes several minutes;
  subsequent runs are seconds. Budget time for the first run of a new port.
- **Error scopes.** wgpu-py 0.33.0 hides `push_error_scope` /
  `pop_error_scope_sync`; `validate.py` falls back to catching the
  `GPUValidationError` from `create_shader_module`, which still comes from naga.
