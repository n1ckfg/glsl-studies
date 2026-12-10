// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-01-agate-slice-with-bands-growing-inward-from-a-cavity
// Agate slice with bands growing inward from a cavity
// Ported from minerals/lib/01_agate_slice_with_bands_growing_inward_from_a_cavity.glsl.
// The GLSL study used uTime; the standard Uniforms block adds grayscale/macro modes.
// randCell uses the two multiply/xorshift rounds of Austin Appleby's public-domain
// fmix32 from MurmurHash3: https://github.com/aappleby/smhasher/blob/master/src/MurmurHash3.cpp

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

const TAU: f32 = 6.28318530718;
fn rot(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }

fn randCell(id: vec2f) -> f32 {
    let k = vec2u(vec2i(floor(id)));
    var b: u32 = (k.x * 1664525u + 1013904223u) ^ (k.y * 747796405u);
    b = (b ^ (b >> 16u)) * 2246822519u;
    b = (b ^ (b >> 13u)) * 3266489917u;
    return f32(b >> 8u) / 16777216.0;
}
fn field(p: vec2f) -> f32 {
    let k = floor(p);
    var s = fract(p);
    s = s * s * (3.0 - 2.0 * s);
    return mix(mix(randCell(k), randCell(k + vec2f(1.0, 0.0)), s.x),
               mix(randCell(k + vec2f(0.0, 1.0)), randCell(k + 1.0), s.x), s.y);
}
fn stone(p_in: vec2f) -> f32 {
    let octave = mat2x2f(1.82, 1.07, -1.07, 1.82);
    var p = p_in;
    var v = 0.55 * field(p);
    p = octave * p + 8.3;
    v = v + 0.26 * field(p);
    p = octave * p + 5.7;
    v = v + 0.13 * field(p);
    return v + 0.06 * field(octave * p);
}
fn pixel() -> f32 { return 2.0 / min(u.res.x, u.res.y); }
fn inside(d: f32, w: f32) -> f32 { return 1.0 - smoothstep(-w, w, d); }

fn sceneCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / min(u.res.x, u.res.y);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn boundaries(q: vec2f) -> vec2f {
    let a = atan2(q.y, q.x);
    let rind = length(q) - (0.96 + 0.096 * cos(3.0 * a - 0.52) + 0.054 * cos(5.0 * a) + 0.046 * sin(2.0 * a));
    let e = (q + vec2f(0.18, -0.13)) * vec2f(1.0, 1.20);
    let b = atan2(e.y, e.x);
    let cavity = length(e) - (0.207 + 0.079 * cos(3.0 * b - 0.2) + 0.037 * sin(5.0 * b) + 0.020 * cos(7.0 * b));
    return vec2f(rind + 0.047 * (stone(q * 14.0) - 0.5), cavity);
}
fn banded(q: vec2f, radial: f32) -> vec3f {
    let a = atan2(q.y, q.x);
    let f = radial + 0.016 * sin(19.0 * radial + 2.0 * a) + 0.013 * stone(q * 11.0);
    let cloud = stone(q * vec2f(12.0, 7.0));
    let iron = smoothstep(0.30, 0.75, field(vec2f(12.5 * f + 0.3, 2.1)));
    var mineral = mix(vec3f(0.315, 0.312, 0.365), vec3f(0.59, 0.237, 0.075), iron);
    mineral = mix(mineral, vec3f(0.91, 0.713, 0.394), 0.41 * field(vec2f(f * 34.0, 19.0)));
    let phase = f * 200.0 + 1.8 * sin(61.0 * f);
    let band = pow(0.5 + 0.5 * cos(phase), 5.0) * (0.27 + 0.64 * iron);
    let filtered = exp(-pow(abs(pixel() * 174.0), 2.0));
    mineral = mix(mineral, vec3f(0.98, 0.88, 0.73), band * filtered * 0.74);
    mineral = mineral + 0.095 * (cloud - 0.5) + 0.078 * field(vec2f(60.0 * f, 2.0));
    return mineral;
}
fn study(p: vec2f) -> vec3f {
    let s = rot(-0.27) * (p - vec2f(0.00, 0.045)) / vec2f(1.14, 0.735);
    let delta = vec2f(-0.061, 0.154);
    let b = boundaries(s);
    let growth = 0.093 * (1.0 - cos(u.time));
    let grit = stone(s * 90.0);
    let outer = b.x + 0.010 * (grit - 0.5);
    let inner = b.y + growth + 0.015 * (grit - 0.5);
    var ground = vec3f(0.274, 0.246, 0.214) * (0.86 + 0.15 * stone(p * 9.0));
    let contact = boundaries(s + delta * 1.25 + vec2f(-0.04, 0.055)).x;
    ground = ground * (1.0 - 0.50 * exp(-max(0.0, contact) * 9.0));
    var optical = inner / max(0.12, inner - outer);
    var knobs = min(length(s - vec2f(-0.66, 0.61)) - 0.185, length((s - vec2f(0.55, 0.58)) * vec2f(1.05, 0.91)) - 0.175);
    knobs = min(knobs, length(s - vec2f(0.39, -0.76)) - 0.13);
    let depth = min(-outer, knobs);
    optical = mix(optical, 1.0 - 1.18 * depth, smoothstep(0.08, 0.65, optical));
    var stoneFace = banded(s, optical);
    let below = s + vec2f(0.018, -0.011);
    let bb = boundaries(below);
    let local = (bb.y + growth) / max(0.12, bb.y + growth - bb.x);
    let transparent = 0.18 * (1.0 - smoothstep(0.43, 0.80, field(vec2f(optical * 12.0, 2.1))));
    stoneFace = mix(stoneFace, banded(below, local) * vec3f(0.84, 0.77, 0.69), transparent);
    let sheen = exp(-pow(abs((p.y + 0.37 * p.x - 0.28) * 3.2), 2.0));
    stoneFace = stoneFace + vec3f(0.11, 0.12, 0.13) * sheen;
    stoneFace = stoneFace + vec3f(0.055, 0.040, 0.014) * exp(-23.0 * abs(knobs)) * grit;
    let rind = smoothstep(0.94, 1.01, optical + 0.063 * (grit - 0.5));
    let bark = mix(vec3f(0.19, 0.124, 0.094), vec3f(0.58, 0.39, 0.25), stone(s * 37.0));
    stoneFace = mix(stoneFace, bark * (0.60 + 0.65 * grit), rind);
    if (max(outer, -inner) <= 0.0) {
        let nearEdge = max(outer, -inner);
        let border = mix(bark, vec3f(0.78, 0.69, 0.57), step(outer, -inner));
        stoneFace = mix(stoneFace, border, 0.74 * smoothstep(-0.019, 0.0, nearEdge));
        return stoneFace + 0.18 * vec3f(0.90, 0.83, 0.71) * exp(-pow(abs(inner - 0.013) * 91.0, 2.0)) * grit;
    }
    var last = 0.0;
    for (var i: i32 = 1; i <= 16; i = i + 1) {
        let h = f32(i) / 16.0;
        let b2 = boundaries(s + delta * h);
        if (max(b2.x, -b2.y - growth) > 0.0) { last = h; continue; }
        var back = h;
        for (var j: i32 = 0; j < 6; j = j + 1) {
            let mid = 0.5 * (last + back);
            let b3 = boundaries(s + delta * mid);
            if (max(b3.x, -b3.y - growth) > 0.0) { last = mid; } else { back = mid; }
        }
        let wall = s + delta * back;
        let wallCoord = vec2f(atan2(wall.y, wall.x) * 1.7, back * 0.25);
        let chip = stone(wallCoord * 57.0);
        let vug = -b2.y - growth > b2.x;
        var side = select(mix(vec3f(0.167, 0.106, 0.081), vec3f(0.47, 0.316, 0.236), chip),
                          mix(vec3f(0.27, 0.206, 0.178), vec3f(0.86, 0.80, 0.72), chip), vug);
        let bounce = select(1.0, 1.0 - 0.38 * smoothstep(0.12, 1.0, back), vug);
        return side * bounce * (0.63 + 0.21 * (1.0 - back) + 0.12 * wall.y);
    }
    return ground;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let offset = vec2f(0.28, -0.19) * pixel();
    let rgb = (study(p - offset) + study(p + offset)) * 0.5;
    return finish(clamp(rgb, vec3f(0.0), vec3f(1.0)));
}
