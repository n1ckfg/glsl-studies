// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-12-rust-spread
// Water has lifted the enamel around the barrel and fasteners of a steel hinge.
// Ported from wear/lib/12_rust_spread.glsl. u.time drives the corrosion spread.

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

fn box(p: vec2f, halfSize: vec2f, radius: f32) -> f32 {
    let d = abs(p) - halfSize + radius;
    return length(max(d, vec2f(0.0))) + min(max(d.x, d.y), 0.0) - radius;
}

fn bump(h: f32) -> f32 {
    let g = vec2f(dpdx(h), -dpdy(h)) / pixel();
    return dot(normalize(vec3f(-g, 1.0)), normalize(vec3f(-0.52, 0.69, 0.74)));
}

fn screw(base_in: vec3f, p: vec2f, radius: f32, seed: f32) -> vec3f {
    var base = base_in;
    let r = length(p) / radius;
    let n = p / radius;
    let patina = fbm(p * 65.0 + seed);
    let light = 0.61 + 0.34 * clamp(-n.x + n.y, -1.0, 1.0);
    let metal = mix(vec3f(0.39, 0.348, 0.26), vec3f(0.50, 0.262, 0.116), smoothstep(0.34, 0.67, patina));
    base = base * (1.0 - 0.68 * inside((r - 1.13) * radius));
    base = mix(base, metal * (light + 0.20 * sqrt(max(1.0 - r * r, 0.0))), inside((r - 1.0) * radius));
    let cut = rot(seed) * p;
    let slot = box(cut, vec2f(radius * 0.83, 0.012), 0.007);
    base = base + vec3f(0.21, 0.165, 0.09) * inside(abs(slot - 0.004) - 0.0025) * inside((r - 0.98) * radius);
    return mix(base, vec3f(0.117, 0.081, 0.052), inside(slot));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = screenCoord(frag_coord);
    let q = rot(-0.13) * (p - vec2f(-0.12, 0.09));
    let grit = fbm(q * 75.0);
    let weather = fbm(q * 8.0);
    let joint = abs(q.x);
    let spread = 0.05 * (1.0 - exp(-0.22 * max(u.time, 0.0)));
    let leaves = vec2f(abs(q.x) - 0.365, q.y);
    let leaf = box(leaves, vec2f(0.348, 0.455 - 0.16 * smoothstep(0.23, 0.72, abs(q.x))), 0.095);
    let barrel = box(q, vec2f(0.103, 0.527), 0.026);
    let contour = min(leaf, barrel);
    let screwPos = vec2f(abs(q.x) - 0.49, abs(q.y) - 0.175);
    let roughEdge = 0.38 * (fbm(q * 4.3) - 0.49) + 0.085 * (fbm(q * 27.0) - 0.50) + 0.016 * (grit - 0.50);
    var origin = min(abs(leaf) * 0.84, length(screwPos) - 0.08);
    origin = min(origin, joint - 0.045 + 0.43 * smoothstep(0.46, 0.83, abs(q.y)));
    let field = origin - 0.049 - spread + roughEdge;
    let substrate = fbm(p * vec2f(13.0, 4.0));
    var col = mix(vec3f(0.184, 0.283, 0.282), vec3f(0.317, 0.416, 0.383), substrate) * (0.93 + 0.14 * grit);
    col = col * (1.0 - 0.52 * gauss(joint / 0.019));
    let trail = exp(-sq((abs(q.x) - 0.48 - 0.017 * sin(q.y * 6.0)) / 0.085)) * smoothstep(0.22, 0.70, -q.y);
    col = mix(col, vec3f(0.38, 0.218, 0.126), 0.40 * trail);
    col = col * (1.0 - 0.47 * exp(-max(contour, 0.0) * 40.0));
    let shadowPos = vec2f(abs(q.x - 0.021) - 0.365, q.y + 0.030);
    let castEdge = box(shadowPos, vec2f(0.348, 0.455 - 0.16 * smoothstep(0.23, 0.72, abs(q.x))), 0.095);
    col = col * (1.0 - 0.23 * exp(-max(castEdge, 0.0) * 56.0));
    let enamelBase = mix(vec3f(0.39, 0.496, 0.443), vec3f(0.49, 0.567, 0.491), weather);
    let edgeLip = exp(-abs(leaf + 0.013) * 135.0);
    var enamel = enamelBase + vec3f(0.15, 0.154, 0.12) * edgeLip;
    let scratch = abs(q.y + 0.24 * q.x - 0.045 + 0.003 * sin(q.x * 28.0));
    enamel = enamel + vec3f(0.13, 0.12, 0.086) * gauss(scratch / 0.0027) * gauss((q.x + 0.39) / 0.19);
    col = mix(col, enamel, inside(leaf));
    let rust = inside(field) * mix(0.9, 1.0, inside(leaf));
    let fissure = abs(sin(13.0 * q.x + 7.0 * q.y + 9.0 * fbm(q * 6.7)));
    let pit = pow(clamp((0.47 - grit) * 4.7, 0.0, 1.0), 2.0);
    let relief = 0.008 * weather + 0.006 * grit - 0.011 * pit + 0.003 * exp(-abs(field - 0.008) * 170.0);
    let lambert = bump(relief);
    var oxide = mix(vec3f(0.170, 0.094, 0.072), vec3f(0.614, 0.315, 0.153), smoothstep(0.27, 0.68, weather + 0.28 * (grit - 0.5)));
    oxide = oxide * (0.65 + 0.40 * lambert + 0.1 * grit - 0.18 * pit);
    oxide = oxide * (1.0 - 0.44 * exp(-fissure * 22.0) * smoothstep(0.02, 0.13, -field));
    let leafFace = inside(leaf);
    let rolledEdge = exp(-abs(leaf + 0.008) * 128.0);
    oxide = oxide * (0.81 + 0.19 * leafFace);
    oxide = oxide + vec3f(0.12, 0.081, 0.044) * rolledEdge;
    let blister = smoothstep(0.58, 0.75, grit) * gauss((field - 0.027) / 0.030);
    col = mix(col, oxide, max(rust, 0.69 * blister));
    col = col * (1.0 - 0.27 * gauss((leaf - 0.013) / 0.015));
    col = col * (1.0 - 0.34 * exp(-abs(field) * 135.0));
    col = col + vec3f(0.21, 0.189, 0.133) * gauss((field - 0.010) / 0.005) * (0.52 + 0.48 * weather);
    var knuckle = mix(vec3f(0.23, 0.249, 0.225), oxide, 0.45 + 0.45 * smoothstep(0.34, 0.67, weather));
    let cylinder = sqrt(max(0.0, 1.0 - sq(clamp(q.x / 0.106, -1.0, 1.0))));
    knuckle = knuckle * (0.40 + 0.52 * cylinder - 0.24 * clamp(q.x / 0.106, -1.0, 1.0));
    knuckle = knuckle + vec3f(0.18, 0.14, 0.09) * gauss((q.x + 0.044) / 0.016) * (0.50 + 0.5 * grit);
    let knuckleGap = abs(abs(q.y) - 0.189);
    knuckle = knuckle * (1.0 - 0.80 * gauss(knuckleGap / 0.012));
    col = mix(col, knuckle, inside(barrel));
    col = screw(col, screwPos, 0.075, abs(q.x) + sign(q.x) * 0.47 + sign(q.y) * 0.63);
    col = col * (0.99 - 0.08 * min(length(p) * 0.66, 1.0));
    return finishVec(clamp(col, vec3f(0.0), vec3f(1.0)));
}
