// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-construction-lib-14-cobblestones
// Rain on porphyry | radiating setts, soldier courses and water pooled in the joints.
// Ported from construction/lib/14_cobblestones.glsl.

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

const PI: f32 = 3.14159265;
const TAU: f32 = 6.28318531;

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
fn sat(a: f32) -> f32 { return clamp(a, 0.0, 1.0); }
fn mask(d: f32, aa: f32) -> f32 { return 1.0 - smoothstep(-aa, aa, d); }
fn box(p: vec2f, b: vec2f, r: f32) -> f32 {
    let q = abs(p) - b + r;
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - r;
}
fn grade(col: vec3f, uv: vec2f, fc: vec2f) -> vec3f {
    return clamp(col * (1.0 - 0.12 * smoothstep(0.16, 0.9, length(uv))) + 0.009 * (rnd(fc) - 0.5), vec3f(0.0), vec3f(1.0));
}

struct Sett { d: f32, seed: f32, uv: vec2f };
fn paving(p: vec2f) -> Sett {
    var lane: f32;
    var mid: f32;
    var count: f32;
    var along: f32;
    var q: vec2f;
    var h: f32;
    let ray = p - vec2f(-0.89, -3.9);
    let rad = length(ray);
    let second = select(ray.x, 1.0, abs(ray.x) + abs(ray.y) < 1e-7);
    let a = atan2(ray.y, second);
    lane = max(0.0, floor(rad / 0.54));
    mid = (lane + 0.5) * 0.54;
    count = max(1.0, floor(TAU * mid / 0.69 + 0.5));
    along = (a / TAU + 0.5) * count + 0.49 * (lane - 2.0 * floor(lane / 2.0));
    let id = floor(along);
    q = vec2f((fract(along) - 0.5) * TAU * mid / count, rad - mid);
    h = rnd(vec2f(id - count * floor(id / count), lane));
    let chip = 0.026 * (fb(p * 18.0) - 0.5);
    var d = -box(rot((h - 0.5) * 0.073) * q, vec2f(TAU * mid / count * 0.5 - 0.021, 0.255), 0.075 + 0.048 * h);
    // A soldier course follows the arc. Its radial joints end at full stones.
    if (lane == 9.0 || lane == 10.0) {
        count = floor(TAU * mid / 0.36 + 0.5);
        along = (a / TAU + 0.5) * count + 0.5 * (lane - 2.0 * floor(lane / 2.0));
        q = vec2f((fract(along) - 0.5) * TAU * mid / count, rad - mid);
        h = 0.70 + 0.17 * rnd(vec2f(floor(along) - count * floor(floor(along) / count), lane));
        d = -box(q, vec2f(TAU * mid / count * 0.5 - 0.012, 0.255), 0.043);
    }
    return Sett(d + chip, h, q);
}
// A single fallen beech leaf gives a physical scale to the wet setts.
fn leafEdge(q: vec2f) -> f32 {
    let t = clamp(q.x / 0.59, 0.0, 1.0);
    var belly = 0.128 * pow(max(0.0, sin(PI * t)), 0.77) * (0.78 + 0.37 * t);
    belly = belly + 0.006 * sin(148.0 * q.x) * sin(PI * t);
    return max(abs(q.y - 0.029 * sin(PI * t)) - belly, max(-q.x, q.x - 0.59));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU fragment y is top-down; GLSL gl_FragCoord is bottom-up.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let zoom = select(1.0, 0.4, u.cam_mode == 1);
    let v = (fc - 0.5 * u.res) / max(1.0, min(u.res.x, u.res.y)) * zoom;
    var p = rot(0.20) * v * 3.55;
    p = vec2f(p.x, p.y * 1.39);
    p = p / max(0.65, 1.0 - 0.16 * p.y);
    let s = paving(p);
    let broad = fb(p * 4.7 + s.seed * 16.0);
    let fine = noiseAt(p * 165.0);
    let e = max(0.0, s.d);
    let height = 0.111 * (1.0 - exp(-e * 15.0)) + 0.028 * broad + 0.006 * noiseAt(p * 34.0);
    let grad = vec2f(dpdx(height), -dpdy(height)) / max(length(fwidth(p)) * 0.69, 0.0001);
    let n = normalize(vec3f(-grad, 1.0));
    let sky = vec3f(0.42, 0.56, 0.62);
    let sun = normalize(vec3f(-0.63, 0.70, 0.34));
    var stone = mix(vec3f(0.28, 0.234, 0.242), vec3f(0.57, 0.465, 0.412), s.seed);
    stone = mix(stone, vec3f(0.40, 0.45, 0.47), 0.78 * smoothstep(0.51, 0.79, s.seed));
    stone = stone + 0.13 * (broad - 0.5) + 0.10 * (fine - 0.5);
    let crystals = noiseAt(p * 77.0) + 0.26 * noiseAt(p * 153.0);
    stone = stone + vec3f(0.17, 0.154, 0.143) * smoothstep(0.82, 1.04, crystals);
    var col = stone * (0.57 + 0.65 * max(0.0, dot(n, sun)));
    // A grazing sky reflection breaks across worn crowns and drops out in rough patches.
    let damp = 0.20 + 0.77 * smoothstep(0.37, 0.72, fb(p * 1.9) + 0.13 * broad);
    let refl = pow(max(0.0, dot(n, normalize(vec3f(-0.41, 0.43, 0.81)))), 10.0);
    col = mix(col, col * 0.77 + sky * (0.09 + 0.53 * refl), damp);
    var bed = vec3f(0.125, 0.115, 0.11) + 0.09 * noiseAt(p * 100.0);
    let pool = fb(p * 1.22) + 0.17 * fb(p * 8.0);
    bed = mix(bed, sky * (0.38 + 0.23 * fb(p * vec2f(2.0, 13.0))), smoothstep(0.40, 0.64, pool));
    let aa = max(0.0003, length(fwidth(p)) * 0.58);
    col = mix(bed, col, smoothstep(-aa, aa, s.d));
    col = col + vec3f(0.19, 0.20, 0.18) * exp(-abs(s.d + 0.005) * 280.0) * smoothstep(0.56, 0.71, pool);
    let leaf = rot(-0.54) * (p - vec2f(0.48, -0.27));
    let ld = leafEdge(leaf);
    col = col * (1.0 - 0.32 * (1.0 - smoothstep(-0.010, 0.030, leafEdge(leaf - vec2f(0.023, -0.027)))));
    let t = sat(leaf.x / 0.59);
    let midrib = leaf.y - 0.029 * sin(PI * t);
    let vein = abs(fract(leaf.x * 15.5 - abs(midrib) * 10.0 + 0.18 * sin(leaf.x * 21.0)) - 0.5);
    var copper = mix(vec3f(0.58, 0.285, 0.106), vec3f(0.84, 0.55, 0.235), smoothstep(-0.13, 0.07, midrib));
    copper = copper * (0.84 + 0.21 * fb(leaf * 24.0) + 0.13 * exp(-vein * 15.0) + 0.18 * exp(-abs(midrib) * 160.0));
    col = mix(col, copper, mask(ld, aa));
    let stem = length(leaf - vec2f(clamp(leaf.x, -0.105, 0.017), 0.0)) - 0.007;
    col = mix(col, vec3f(0.44, 0.30, 0.14), mask(stem, aa));
    return finishColor(grade(col, v, fc));
}
