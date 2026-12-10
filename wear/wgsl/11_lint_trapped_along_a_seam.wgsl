// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-11-lint-trapped-along-a-seam
// Macro view of staple fibres caught in a folded, topstitched denim seam.
// Ported from wear/lib/11_lint_trapped_along_a_seam.glsl. The GLSL study only used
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

fn finishVec(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

fn hash(v: vec2f) -> f32 {
    var p = fract(v.xyx * vec3f(0.1031, 0.1030, 0.0973));
    p = p + vec3f(dot(p, p.yzx + 33.33));
    return fract((p.x + p.y) * p.z);
}

fn hash2(p: vec2f) -> vec2f { return vec2f(hash(p), hash(p + vec2f(52.4, 17.8))); }

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2f(1.0, 0.0)), f.x),
               mix(hash(i + vec2f(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

fn fbm(p_in: vec2f) -> f32 {
    let octave = mat2x2f(1.73, 1.12, -1.12, 1.73);
    var p = p_in;
    var value = 0.0;
    var weight = 0.53;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        value = value + weight * noise2(p);
        p = octave * p + vec2f(9.4, 17.1);
        weight = weight * 0.50;
    }
    return value;
}

fn sq(v: f32) -> f32 { return v * v; }

fn gauss(v: f32) -> f32 { return exp(-v * v); }

fn rot(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }

fn pixel() -> f32 { return 2.0 / min(u.res.x, u.res.y); }

fn screenCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (fc - 0.5 * u.res) * pixel();
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn inside(d: f32) -> f32 { return 1.0 - smoothstep(-0.65 * pixel(), 0.65 * pixel(), d); }

fn seg(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let v = b - a;
    return length(p - a - v * clamp(dot(p - a, v) / max(dot(v, v), 0.000001), 0.0, 1.0));
}

fn bump(h: f32) -> f32 {
    let g = vec2f(dpdx(h), -dpdy(h)) / pixel();
    return dot(normalize(vec3f(-g, 1.0)), normalize(vec3f(-0.52, 0.69, 0.74)));
}

fn yarn(t: f32) -> f32 {
    let x = 2.0 * fract(t) - 1.0;
    return sqrt(max(0.0, 1.0 - x * x));
}
fn twill(p: vec2f, shade: f32) -> vec3f {
    var loom = rot(-0.24) * p * vec2f(65.0, 57.0);
    loom = loom + 0.12 * vec2f(sin(0.32 * loom.y), sin(0.44 * loom.x));
    let id = floor(loom);
    let weavePhase = (loom.y - loom.x) * 2.0944;
    let warp = smoothstep(-0.50, -0.16, cos(weavePhase));
    let weft = yarn(loom.y);
    let longitudinal = yarn(loom.x);
    let raised = mix(weft, longitudinal, warp);
    let h = 0.0032 * raised;
    var twist = 0.5 + 0.5 * sin((loom.x * 0.78 + loom.y * 1.6) * 6.283);
    let filterWidth = length(fwidth(loom));
    twist = mix(twist, 0.5, smoothstep(0.30, 1.0, filterWidth));
    let c = mix(vec3f(0.228, 0.307, 0.329), vec3f(0.094, 0.197, 0.265), warp);
    let slub = noise2(vec2f(id.x * 0.7, loom.y * 0.11));
    let cloth = c * (0.62 + 0.26 * raised + 0.17 * bump(h) + 0.15 * twist) * (0.89 + 0.20 * slub);
    let distant = smoothstep(0.36, 0.95, filterWidth);
    return mix(cloth, vec3f(0.149, 0.231, 0.267) * (0.90 + 0.15 * slub), distant * 0.93) * shade;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = screenCoord(frag_coord);
    var q = rot(-0.32) * (p + vec2f(0.02, 0.035));
    q = vec2f(q.x, q.y - 0.056 * sin(2.46 * q.x + 0.45));
    let fold = q.y - 0.006 * sin(23.0 * q.x);
    let ridge = gauss((fold - 0.072) / 0.080);
    let bent = q + vec2f(0.003 * sin(31.0 * q.y), 0.027 * ridge + 0.016 * smoothstep(0.0, 0.03, fold));
    var col = twill(bent, 0.80 + 0.23 * ridge + 0.18 * smoothstep(-0.02, 0.02, fold));
    col = col * (1.0 - 0.68 * gauss((fold + 0.012) / 0.033));
    var s = vec2f((q.x + 0.13) - 0.258 * floor((q.x + 0.13) / 0.258) - 0.129, q.y - 0.13 - 0.004 * sin(6.0 * q.x));
    let hole = length(vec2f(abs(s.x) - 0.098, s.y) * vec2f(0.82, 1.0));
    col = col * (1.0 - 0.77 * gauss(hole / 0.024));
    col = col + vec3f(0.038, 0.054, 0.056) * gauss((fold - 0.061) / 0.068);
    let arch = sqrt(max(0.0, 1.0 - sq(clamp(s.x / 0.098, -1.0, 1.0))));
    s = vec2f(s.x, s.y - 0.007 * arch);
    let stitch = seg(s, vec2f(-0.096, 0.0), vec2f(0.096, 0.0)) - 0.004 - 0.010 * arch;
    let ply = 0.5 + 0.5 * cos(320.0 * s.x + 146.0 * s.y);
    col = mix(col, vec3f(0.79, 0.54, 0.264) * (0.62 + 0.20 * ply + 0.17 * arch + 0.10 * clamp(s.y / 0.014, -1.0, 1.0)), inside(stitch));
    let cell = floor(q.x / 0.28);
    for (var k: i32 = -1; k <= 1; k = k + 1) {
        let id = cell + f32(k);
        let bulk = 0.035 + 0.067 * hash(vec2f(id, 6.0));
        let anchor = vec2f((id + 0.23 + 0.51 * hash(vec2f(id, 8.0))) * 0.28, -0.020 + 0.028 * hash(vec2f(id, 5.0)));
        let d = q - anchor;
        let knot = length(d / vec2f(1.23, 0.67));
        col = col * (1.0 - 0.47 * gauss(knot / (0.83 * bulk)));
        let tangle = gauss(knot / (0.58 * bulk)) * (0.22 + 0.29 * fbm(d * 178.0));
        col = mix(col, vec3f(0.56, 0.565, 0.526), tangle);
        for (var j: i32 = 0; j < 27; j = j + 1) {
            let seed = vec2f(id, f32(j));
            let h = hash(seed + 1.7);
            let offset = (hash2(seed + 11.1) - 0.5) * bulk * vec2f(1.24, 0.78);
            let local = rot(6.283 * hash(seed + 4.3)) * (d - offset);
            let len = bulk * (0.42 + 1.34 * h);
            let u = clamp(local.x / len, -1.0, 1.0);
            let curl = 0.25 * len * sin((u + 0.57) * 3.9 + 5.6 * h) + 0.16 * len * u * u;
            let dist = length(vec2f(max(abs(local.x) - len, 0.0), local.y - curl));
            let radius = (0.0015 + 0.0025 * h) * (1.0 - 0.46 * abs(u));
            let fibre = inside(dist - radius);
            let lint = mix(vec3f(0.30, 0.383, 0.392), vec3f(0.86, 0.822, 0.70), hash(seed + 3.6));
            col = mix(col, lint * (0.77 + 0.22 * h), fibre * 0.93);
        }
    }
    col = col * (0.96 - 0.10 * min(1.0, length(p - vec2f(-0.35, 0.2)) * 0.58));
    return finishVec(clamp(col, vec3f(0.0), vec3f(1.0)));
}
