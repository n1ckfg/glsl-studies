// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-03-splitting-mica-sheets
// Splitting mica sheets
// Ported from minerals/lib/03_splitting_mica_sheets.glsl. u.time animates the sheets
// and u.open is the alternate opening state.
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

fn footprint(s: vec2f, seed: f32) -> f32 {
    var d = max(abs(s.x) - (0.91 + 0.034 * seed), abs(s.y) - 0.57);
    d = max(d, abs(s.x + 0.63 * s.y) - 1.03);
    d = max(d, abs(s.x - 0.72 * s.y) - 1.015);
    let cleavage = 0.016 * (field(s * 25.0 + seed) - 0.5) + 0.022 * (stone(s * 9.0 + seed) - 0.5);
    return d + cleavage;
}
fn heightOf(x: f32, fraction: f32, openAmount: f32) -> f32 {
    let t = clamp((x + 0.82) / 1.70, 0.0, 1.07);
    return fraction * (0.07 + 0.99 * openAmount * t * t - 0.036 * sin(t * TAU));
}
fn study(p: vec2f) -> vec3f {
    let q = rot(0.18) * (p + vec2f(0.025, 0.17));
    let openAmount = 1.24 + 0.19 * sin(u.time) + 0.35 * clamp(u.open, -1.0, 1.0);
    let cosPitch = 0.49;
    let sinPitch = 0.872;
    let onTable = vec2f(q.x, q.y / cosPitch);
    let shadow = footprint(onTable + vec2f(0.04, 0.10), 0.2);
    var color = vec3f(0.196, 0.205, 0.195) * (0.92 + 0.13 * stone(p * 20.0));
    color = color * (1.0 - 0.59 * exp(-max(0.0, shadow) * 11.0));
    for (var i: i32 = 0; i < 22; i = i + 1) {
        let k = f32(i);
        let seed = randCell(vec2f(k, 7.0));
        let fraction = select(pow(max((k - 18.0) / 3.0, 0.0), 1.72), 0.0, i < 19);
        let h = 0.0075 * k + heightOf(q.x, fraction, openAmount);
        let twist = 0.39 * fraction * smoothstep(-0.72, 0.82, q.x);
        let projection = cosPitch - twist * sinPitch;
        var t = vec2f(q.x, (q.y - h * sinPitch) / projection);
        let shear = 0.10 * max(0.0, t.x + 0.50) * fraction;
        t = vec2f(t.x + 0.093 * fraction * max(0.0, t.x + 0.61) + 0.028 * (seed - 0.5), t.y + shear + 0.035 * (seed - 0.5));
        var d = footprint(t, seed * 0.68);
        if (i >= 18) { d = max(d, t.x - 0.87 + 0.13 * fraction + 0.18 * max(0.0, t.y) + 0.045 * seed); }
        let thickness = select(0.0025, 0.006, i < 18);
        let bottom = t + vec2f(0.0, thickness * sinPitch / projection);
        var lower = footprint(bottom, seed * 0.68);
        if (i >= 18) { lower = max(lower, bottom.x - 0.87 + 0.13 * fraction + 0.18 * max(0.0, bottom.y) + 0.045 * seed); }
        if (d > pixel() * 3.0 && lower > pixel() * 3.0) { continue; }
        let edge = inside(lower, pixel()) * (1.0 - inside(d, pixel()));
        color = mix(color, vec3f(0.29, 0.245, 0.171) * (0.67 + 0.42 * seed), edge);
        let slope = (heightOf(q.x + 0.006, fraction, openAmount) - heightOf(q.x - 0.006, fraction, openAmount)) / 0.012;
        let terrace = stone(rot(-0.21) * t * vec2f(5.0, 15.0) + seed * 0.28);
        let n = normalize(vec3f(-slope - 0.018 * (terrace - 0.5), twist + 0.017 * (terrace - 0.5), 1.0));
        let ray = normalize(vec3f(0.07, -0.87, 0.49));
        let refl = reflect(-ray, n);
        let window_ = 0.5 + 0.5 * tanh((refl.x + 0.72 + 0.36 * refl.y + 0.28 * sin(u.time) + 0.06 * terrace) * 12.0);
        let crossbar = exp(-pow(abs((t.x - 0.58 * t.y + 0.15) * 4.0), 2.0));
        let fresnel = 0.042 + 0.958 * pow(1.0 - max(0.0, dot(n, ray)), 5.0);
        let path = select(0.12, 0.27, i < 18) / max(0.23, dot(n, ray));
        let transmit = exp(-path * vec3f(0.42, 0.54, 0.90));
        let beneath = color * transmit;
        var sky = mix(vec3f(0.17, 0.156, 0.115), vec3f(0.83, 0.85, 0.73), window_);
        sky = sky * (0.62 + 0.38 * exp(-pow(abs(t.x + 0.54 * t.y - 0.32 + refl.x) * 1.65, 4.0)));
        var face = mix(beneath, sky, clamp(fresnel + 0.15 + 0.14 * crossbar + 0.042 * (terrace - 0.5), 0.0, 0.89));
        let lamination = abs(field(t * vec2f(15.0, 27.0) + vec2f(3.0, 0.0)) - 0.51);
        let hair = exp(-lamination * 93.0) * smoothstep(0.44, 0.68, terrace);
        face = face + 0.074 * hair + 0.008 * (stone(t * 123.0) - 0.5);
        let stair = field(rot(0.34) * t * vec2f(9.0, 22.0) + seed * 0.2);
        face = face + 0.064 * floor(stair * 4.0) / 4.0 + vec3f(0.11, 0.095, 0.065) * exp(-abs(stair - 0.48) * 63.0) * terrace;
        let flaw = abs(t.y - 0.145 - 0.138 * t.x + 0.027 * field(t * 13.0));
        let wedge = exp(-flaw * 23.0) * smoothstep(-0.08, 0.67, t.x);
        face = face + wedge * 0.064 * cos(vec3f(0.0, 2.1, 4.2) + flaw * 170.0 + terrace * 2.0);
        face = face + vec3f(0.27, 0.25, 0.18) * exp(-abs(d) * 235.0) * (0.55 + 0.45 * seed);
        color = mix(color, face, inside(d, pixel()));
    }
    return color;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let offset = vec2f(0.28, -0.19) * pixel();
    let rgb = (study(p - offset) + study(p + offset)) * 0.5;
    return finish(clamp(rgb, vec3f(0.0), vec3f(1.0)));
}
