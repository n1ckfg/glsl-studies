// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-08-greasy-fingerprint-ridges
// Sebaceous loop print on smoked glass, with broken ridge endings, pores and pressure drag.
// Ported from wear/lib/08_greasy_fingerprint_ridges.glsl. The GLSL study only used
// uResolution; the standard Uniforms block adds grayscale/macro modes.

struct Uniforms {
    res: vec2f,
    time: f32,
    open: f32,
    light_mode: i32,
    cam_mode: i32,
    _pad0: i32,
    _pad1: i32,
};
@group(0) @binding(0) var<uniform> u: Uniforms;

fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

fn sceneCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / max(1.0, min(u.res.x, u.res.y));
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn hash(p: vec2f) -> f32 {
    let cell = vec2u(vec2i(floor(p)));
    var h: u32 = ((cell.x + 731u) * 15485863u) ^ ((cell.y + 1871u) * 32452843u);
    h = (h ^ (h >> 13u)) * 49979687u;
    h = (h ^ (h >> 16u)) * 67867967u;
    return f32((h ^ (h >> 11u)) >> 8u) / 16777216.0;
}

fn noise(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2f(1.0, 0.0)), f.x),
               mix(hash(i + vec2f(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

fn rotate(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }

fn fbm(p: vec2f) -> f32 {
    let m = mat2x2f(1.73, 1.12, -1.12, 1.73);
    let a = m * p + 11.0;
    let b = m * a + 7.0;
    return 0.53 * noise(p) + 0.265 * noise(a) + 0.135 * noise(b) + 0.07 * noise(m * b);
}

fn sq(x: f32) -> f32 { return x * x; }

fn gauss(x: f32) -> f32 { return exp(-sq(x)); }

fn glass(p: vec2f) -> vec3f {
    let q = rotate(-0.34) * p;
    let softbox = gauss((q.x + 0.40) / 0.38) + 0.38 * gauss((q.x - 0.68) / 0.12);
    return vec3f(0.039, 0.071, 0.099) + vec3f(0.072, 0.094, 0.116) * softbox +
           0.012 * (noise(p * 310.0) - 0.5);
}
fn dislocation(q: vec2f, start: vec2f, stop: vec2f) -> f32 {
    let a = q - start;
    let b = q - stop;
    return atan2(a.y * b.x - a.x * b.y, dot(a, b) + 0.000001);
}
fn printOn(col_in: vec3f, q: vec2f, exposure: f32) -> vec3f {
    var col = col_in;
    var pad = q;
    pad = vec2f(pad.x * (1.0 + 0.11 * q.y), pad.y);
    let boundary = length(pad * vec2f(1.02, 0.84));
    let pressure = 1.0 - smoothstep(0.66, 1.04, boundary + 0.105 * (fbm(q * 9.0) - 0.5));
    var v = q - vec2f(-0.14, 0.16);
    v = vec2f(v.x + 0.12 * v.y - 0.70 * sq(min(v.y, 0.0)) + 0.128 * sin(2.8 * v.y), v.y);
    let loopRadius = length(vec2f(v.x, max(v.y, 0.0) + 0.13 * min(v.y, 0.0)));
    let field = loopRadius + 0.07 * sq(min(v.y, 0.0)) + 0.046 * sin(3.2 * v.y) * v.x;
    var phase = field * 117.0 + 0.66 * sin(7.0 * v.y) + 0.75 * fbm(q * 19.0) + 0.42 * sin(11.0 * q.x + 6.0 * q.y);
    phase = phase + dislocation(q, vec2f(-0.43, 0.14), vec2f(-0.48, 0.32));
    phase = phase + dislocation(q, vec2f(0.34, -0.18), vec2f(0.41, -0.33));
    phase = phase + dislocation(q, vec2f(-0.02, 0.51), vec2f(0.16, 0.57));
    let aa = clamp(117.0 * fwidth(field), 0.0, 3.2);
    let ridge = mix(smoothstep(-0.24 - 0.15 * aa, 0.52 + 0.10 * aa, cos(phase)), 0.45, smoothstep(1.9, 3.2, aa));
    let pores = noise(vec2f(q.x * 125.0 + 2.4 * sin(17.0 * q.y), q.y * 139.0));
    let breaks = smoothstep(0.68, 0.83, pores);
    let transfer = smoothstep(0.12, 0.65, fbm(q * 13.0) + 0.12 * noise(q * 83.0));
    let oil = pressure * transfer * ridge * (1.0 - 0.82 * breaks);
    let drag = pressure * 0.080 * smoothstep(0.31, 0.67, noise(vec2f(q.x * 47.0, q.y * 4.0)));
    let lamp = gauss((q.x - 0.42 * q.y + 0.20) / 0.54);
    let reflectance = mix(vec3f(0.35, 0.43, 0.46), vec3f(0.80, 0.73, 0.55), lamp);
    return mix(col, reflectance, exposure * (oil * (0.72 + 0.20 * lamp) + drag));
}
fn study(p: vec2f) -> vec3f {
    var col = glass(p);
    col = printOn(col, rotate(0.38) * (p - vec2f(1.02, 0.80)) * 1.86, 0.43);
    return printOn(col, rotate(-0.34) * (p - vec2f(-0.16, 0.03)) * 1.23, 1.0);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let position = sceneCoord(frag_coord);
    return finish(clamp(study(position), vec3f(0.0), vec3f(1.0)));
}
