// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-13-lichen-growth
// Map lichen on fractured rock. Yellow-green areoles grow over a black prothallus.
// Ported from wear/lib/13_lichen_growth.glsl. u.time expands the colony edge.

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

fn bump(h: f32) -> f32 {
    let g = vec2f(dpdx(h), -dpdy(h)) / pixel();
    return dot(normalize(vec3f(-g, 1.0)), normalize(vec3f(-0.52, 0.69, 0.74)));
}

fn mosaic(p: vec2f) -> vec3f {
    let cell = floor(p);
    var first = 8.0;
    var second = 8.0;
    var seed = 0.0;
    for (var y: i32 = -1; y <= 1; y = y + 1) {
        for (var x: i32 = -1; x <= 1; x = x + 1) {
            let id = cell + vec2f(f32(x), f32(y));
            let v = id + 0.12 + 0.76 * hash2(id) - p;
            let d = dot(v, v);
            if (d < first) {
                second = first;
                first = d;
                seed = hash(id + 6.7);
            } else {
                second = min(second, d);
            }
        }
    }
    return vec3f(sqrt(second) - sqrt(first), sqrt(first), seed);
}
fn colonyEdge(p: vec2f) -> f32 {
    let a = length((p - vec2f(-0.19, 0.15)) * vec2f(1.15, 0.93)) - 0.51;
    let b = length((p - vec2f(0.44, -0.20)) * vec2f(1.16, 1.73)) - 0.42;
    let c = length((p - vec2f(-0.51, -0.38)) * vec2f(1.27, 1.61)) - 0.29;
    let d = length((p - vec2f(0.67, 0.39)) * vec2f(1.5, 1.03)) - 0.18;
    return min(min(a, b), min(c, d)) + 0.36 * (fbm(p * 4.5) - 0.51) + 0.051 * (fbm(p * 24.0) - 0.5);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = screenCoord(frag_coord);
    let rough = fbm(p * 40.0);
    let quartz = fbm(rot(0.61) * p * vec2f(14.0, 49.0));
    let strat = fbm(p * vec2f(7.0, 17.0));
    let seam = abs(0.60 * p.x - p.y - 0.44 + 0.18 * (fbm(p * 4.0) - 0.5));
    var granite = mix(vec3f(0.223, 0.242, 0.231), vec3f(0.45, 0.415, 0.36), strat);
    granite = granite + vec3f(0.18, 0.17, 0.15) * smoothstep(0.55, 0.77, quartz);
    granite = granite * (0.57 + 0.49 * bump(0.020 * strat + 0.009 * rough + 0.004 * quartz));
    granite = granite * (1.0 - 0.61 * exp(-seam * 111.0));
    granite = granite + vec3f(0.085, 0.083, 0.070) * gauss((seam - 0.019) / 0.012);
    let d = colonyEdge(p) - 0.037 * (1.0 - exp(-max(0.0, u.time) * 0.15));
    let substrate = p + 0.042 * vec2f(fbm(p * 14.0), fbm(p * 14.0 + 5.0));
    let q = substrate * 23.0 + 1.34 * vec2f(fbm(p * 4.0 + 2.0), fbm(p * 3.7 - 4.0));
    let cell = mosaic(q);
    let taper = smoothstep(-0.12, 0.025, d);
    let cut = 0.034 + 0.095 * taper + 0.072 * cell.z + 0.074 * (rough - 0.50);
    let gap = cell.x - cut;
    let margin = d + 0.014 * cell.z + 0.012 * taper * (1.0 - cell.x);
    let thallus = inside(margin) * smoothstep(-0.018, 0.038, gap);
    let fruit = smoothstep(0.71, 0.80, cell.z) * smoothstep(0.13, 0.30, cell.x) * smoothstep(0.032, 0.16, -d);
    let dome = (0.002 + 0.010 * smoothstep(-0.03, 0.38, gap)) * (1.0 - 0.55 * cell.y) + 0.0024 * rough;
    var plate = mix(vec3f(0.54, 0.576, 0.299), vec3f(0.80, 0.795, 0.414), 0.22 + 0.37 * fbm(p * 4.8) + 0.26 * cell.z);
    plate = plate * (0.73 + 0.36 * bump(dome) + 0.08 * rough);
    plate = mix(plate, vec3f(0.113, 0.116, 0.092) * (0.65 + 0.42 * bump(dome)), fruit);
    let basal = mix(vec3f(0.093, 0.096, 0.081), vec3f(0.222, 0.233, 0.176), rough);
    let perimeter = inside(d - 0.005 - 0.008 * quartz + 0.008 * (rough - 0.5));
    var col = mix(granite, basal, perimeter * (0.76 + 0.24 * smoothstep(0.0, 0.026, -d)));
    col = mix(col, plate, thallus);
    col = col * (0.99 - 0.09 * min(1.0, length(p - vec2f(-0.33, 0.26)) * 0.65));
    return finishVec(clamp(col, vec3f(0.0), vec3f(1.0)));
}
