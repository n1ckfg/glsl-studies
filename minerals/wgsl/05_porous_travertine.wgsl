// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-05-porous-travertine
// Porous travertine
// Ported from minerals/lib/05_porous_travertine.glsl. The GLSL study only used
// uResolution; the standard Uniforms block adds grayscale/macro modes.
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

fn noiseVolume(p: vec3f) -> f32 {
    let cell = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    var k = cell.xy + cell.z * vec2f(71.0, 113.0);
    let a = mix(mix(randCell(k), randCell(k + vec2f(1.0, 0.0)), f.x), mix(randCell(k + vec2f(0.0, 1.0)), randCell(k + 1.0), f.x), f.y);
    k = k + vec2f(71.0, 113.0);
    let b = mix(mix(randCell(k), randCell(k + vec2f(1.0, 0.0)), f.x), mix(randCell(k + vec2f(0.0, 1.0)), randCell(k + 1.0), f.x), f.y);
    return mix(a, b, f.z);
}
fn bed(p: vec3f) -> f32 { return p.z + 0.051 * sin(3.0 * p.x + 0.86 * p.y) + 0.024 * sin(7.2 * p.x - 0.9 * p.y) + 0.24 * p.y; }
fn pores(p: vec3f) -> f32 {
    let q = vec3f(p.x, p.y, bed(p));
    return 0.53 * noiseVolume(q * vec3f(4.6, 8.0, 15.0)) + 0.29 * noiseVolume(q * vec3f(11.0, 15.0, 26.0) + 4.0) +
        0.12 * noiseVolume(q * 42.0 + 9.0) + 0.06 * noiseVolume(q * 95.0) +
        0.040 * sin(q.z * 46.0) - 0.622;
}
fn hull(p: vec3f) -> f32 {
    let d = abs(p) - vec3f(0.99, 0.66, 0.218);
    let chamfer = max(d.x + d.z + 0.023, max(d.y + d.z + 0.023, d.x + d.y + 0.038)) * 0.707;
    return max(chamfer, max(d.x, max(d.y, d.z)));
}
fn surface(p: vec3f) -> f32 { return max(hull(p), pores(p) * 0.12); }
fn study(uv: vec2f) -> vec3f {
    let eye = normalize(vec3f(0.43, -0.81, 0.75));
    let right = normalize(cross(vec3f(0.0, 0.0, 1.0), eye));
    let up = cross(eye, right);
    let origin = right * uv.x + up * (uv.y - 0.015) + eye * 3.0;
    let ray = -eye;
    let lamp = normalize(vec3f(-0.51, -0.38, 0.79));
    let floorPos = origin + ray * ((-0.221 - origin.z) / ray.z);
    let sh = floorPos.xy + vec2f(-0.033, 0.036);
    let sid = abs(sh) - vec2f(1.0, 0.67);
    let shadow = exp(-length(max(sid, vec2f(0.0))) * 11.0);
    let ground = vec3f(0.38, 0.350, 0.300) * (0.94 + 0.065 * field(floorPos.xy * 90.0)) * (1.0 - 0.48 * shadow);
    let v1 = (-vec3f(1.0, 0.67, 0.224) - origin) / ray;
    let v2 = (vec3f(1.0, 0.67, 0.224) - origin) / ray;
    let enter = min(v1, v2);
    let leave = max(v1, v2);
    let tEnter = max(enter.x, max(enter.y, enter.z));
    let end = min(leave.x, min(leave.y, leave.z));
    if (tEnter > end) { return ground; }
    let start = tEnter;
    var t = tEnter;
    var hit = origin + t * ray;
    for (var i: i32 = 0; i < 97; i = i + 1) {
        hit = origin + t * ray;
        let d = surface(hit);
        if (d < 0.00055 || t > end) { break; }
        t = t + max(0.00125, min(0.020, 0.61 * d));
    }
    if (t > end || surface(hit) > 0.003) { return ground; }
    let e = 0.0015;
    let gradient = vec3f(surface(hit + vec3f(e, 0.0, 0.0)) - surface(hit - vec3f(e, 0.0, 0.0)),
        surface(hit + vec3f(0.0, e, 0.0)) - surface(hit - vec3f(0.0, e, 0.0)),
        surface(hit + vec3f(0.0, 0.0, e)) - surface(hit - vec3f(0.0, 0.0, e)));
    let n = normalize(gradient + vec3f(1e-7));
    var lumen = 1.0;
    for (var j: i32 = 1; j <= 6; j = j + 1) {
        let stepL = f32(j) * 0.012;
        lumen = min(lumen, smoothstep(-0.002, 0.006, surface(hit + n * 0.003 + lamp * stepL)));
    }
    let strata = bed(hit);
    let lime = noiseVolume(hit * 71.0);
    let ribbon = field(vec2f(hit.x * 2.5 + hit.y, strata * 52.0));
    var calcite = mix(vec3f(0.621, 0.486, 0.331), vec3f(0.918, 0.835, 0.695), 0.26 + 0.63 * ribbon);
    let fineBed = field(vec2f(hit.x * 2.3 + hit.y * 1.7, strata * 125.0));
    calcite = calcite + 0.068 * (lime - 0.5) + 0.063 * (fineBed - 0.5) + 0.018 * sin(strata * 205.0 + 2.0 * ribbon);
    let depth = t - start;
    calcite = calcite * (0.47 + 0.51 * max(0.0, dot(n, lamp)) * (0.39 + 0.61 * lumen) + 0.075 * max(0.0, n.z));
    calcite = calcite * (0.38 + 0.62 * exp(-23.0 * depth));
    return calcite;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let offset = vec2f(0.28, -0.19) * pixel();
    let rgb = (study(p - offset) + study(p + offset)) * 0.5;
    return finish(clamp(rgb, vec3f(0.0), vec3f(1.0)));
}
