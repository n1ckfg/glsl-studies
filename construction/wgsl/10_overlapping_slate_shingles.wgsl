// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-construction-lib-10-overlapping-slate-shingles
// Blue slate | double-lapped courses and a clipped-corner ornamental band.
// Ported from construction/lib/10_overlapping_slate_shingles.glsl.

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

fn finishColor(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

fn rnd(id: vec2f) -> f32 {
    let p = vec2u(vec2i(floor(id)));
    var v: u32 = (p.x * 1597334677u) ^ (p.y * 3812015801u) ^ 1013904223u;
    v = (v ^ (v >> 16u)) * 2246822519u;
    return f32(v ^ (v >> 13u)) * (1.0 / 4294967296.0);
}
fn noiseAt(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(rnd(i), rnd(i + vec2f(1.0, 0.0)), f.x),
               mix(rnd(i + vec2f(0.0, 1.0)), rnd(i + 1.0), f.x), f.y);
}
fn fb(p: vec2f) -> f32 {
    let m = mat2x2f(1.74, 1.01, -1.01, 1.74);
    return 0.55 * noiseAt(p) + 0.27 * noiseAt(m * p + 11.0) + 0.13 * noiseAt(m * m * p - 7.0)
         + 0.05 * noiseAt(m * m * m * p + 29.0);
}
fn rot(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}
fn sq(a: f32) -> f32 { return a * a; }
fn mask(d: f32, aa: f32) -> f32 { return 1.0 - smoothstep(-aa, aa, d); }
fn grade(col: vec3f, uv: vec2f, fc: vec2f) -> vec3f {
    return clamp(col * (1.0 - 0.12 * smoothstep(0.16, 0.9, length(uv))) + 0.009 * (rnd(fc) - 0.5), vec3f(0.0), vec3f(1.0));
}
fn cleavage(q: vec2f, seed: f32) -> f32 {
    let f = rot(seed * 0.6 - 0.18) * q;
    return fb(f * vec2f(2.3, 8.0) + seed * 31.0) + 0.19 * noiseAt(f * vec2f(9.0, 42.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU fragment y is top-down; GLSL gl_FragCoord is bottom-up.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let zoom = select(1.0, 0.4, u.cam_mode == 1);
    let v = (fc - 0.5 * u.res) / max(1.0, min(u.res.x, u.res.y)) * zoom;
    var p = rot(-0.185) * v * 3.1;
    p = vec2f(p.x, p.y * 1.42);
    p = p / max(0.68, 1.0 - 0.12 * p.y);
    var col = vec3f(0.069, 0.080, 0.086);
    let aa = max(length(fwidth(p)) * 0.42, 0.0003);
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        let row = floor(p.y / 0.55) + f32(j);
        let shift = 0.5 * (row - 2.0 * floor(row / 2.0)) + 0.055 * sin(row * 7.0);
        let cx = floor(p.x + shift);
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = vec2f(cx + f32(i), row);
            let seed = rnd(id);
            var q = p - vec2f(id.x + 0.5 - shift, row * 0.55);
            q = rot(0.028 * (seed - 0.5)) * q;
            q = vec2f(q.x, q.y + 0.040 * (rnd(id + 31.0) - 0.5));
            var tooth = 0.026 * (fb(vec2f(q.x * 17.0 + id.x, row * 14.0)) - 0.5)
                      + 0.010 * (noiseAt(vec2f(q.x * 73.0, seed * 25.0)) - 0.5);
            let cut = select(0.021, 0.20, abs(row) <= 0.1 || abs(row - 1.0) <= 0.1);
            var outline = max(max(abs(q.x) - 0.492, abs(q.y - 0.43) - 0.43), abs(q.x) - 0.492 + cut - q.y);
            outline = outline + tooth;
            // Back, fractured laminae and top face are displaced along the view direction.
            let bottom = max(max(abs(q.x - 0.008) - 0.492, -q.y - 0.027), abs(q.x - 0.008) - 0.492 + cut - q.y - 0.027) + tooth;
            let castEdge = max(max(abs(q.x - 0.022) - 0.505, -q.y - 0.061), abs(q.x - 0.022) - 0.51 + cut - q.y - 0.061) + tooth * 0.6;
            col = col * (1.0 - 0.44 * (1.0 - smoothstep(-0.018, 0.065, castEdge)) * step(q.y, 0.86));
            let side = max(bottom, q.y - 0.85);
            let lamina = mix(vec3f(0.105, 0.132, 0.148), vec3f(0.32, 0.356, 0.36),
                             0.41 + 0.18 * sin((q.y + tooth) * 395.0 + 6.0 * fb(q * 24.0 + id)) + 0.16 * (noiseAt(q * 93.0 + id) - 0.5));
            col = mix(col, lamina, mask(side, aa));
            let cleft = cleavage(q, seed);
            let terrace = fract(cleft * 4.8);
            let lip = exp(-sq((terrace - 0.07) / 0.073));
            let frost = fb(q * 4.0 + id * 8.0);
            var rock = mix(vec3f(0.198, 0.249, 0.286), vec3f(0.39, 0.425, 0.428), 0.72 * seed + 0.23 * frost);
            rock = rock + 0.22 * (cleft - 0.53) + 0.042 * lip + 0.035 * (noiseAt(q * 105.0 + id) - 0.5);
            rock = rock + vec3f(0.085, 0.067, 0.038) * smoothstep(0.58, 0.79, frost);
            rock = rock + 0.064 * exp(-abs(outline + 0.008) * 159.0);
            col = mix(col, rock, mask(outline, aa));
        }
    }
    return finishColor(grade(col, v, fc));
}
