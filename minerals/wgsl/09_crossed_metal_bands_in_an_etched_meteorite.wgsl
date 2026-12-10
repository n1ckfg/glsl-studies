// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-09-crossed-metal-bands-in-an-etched-meteorite
// Crossed metal bands in an etched meteorite
// Ported from minerals/lib/09_crossed_metal_bands_in_an_etched_meteorite.glsl. The GLSL
// study used uTime; the standard Uniforms block adds grayscale/macro modes.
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

fn perimeter(p: vec2f) -> f32 {
    let a = atan2(p.y, p.x);
    return length(p) - (0.94 + 0.073 * sin(3.0 * a + 0.73) + 0.046 * cos(5.0 * a - 0.9) + 0.035 * cos(7.0 * a))
        + 0.032 * (stone(p * 15.0) - 0.5);
}
struct Plate {
    first: f32,
    next: f32,
    mat: vec3f,
};
fn plate(p: vec2f, angle: f32, pitch: f32, family: f32, r_in: Plate) -> Plate {
    var r = r_in;
    let st = rot(angle) * p;
    let k = floor(st.y / pitch);
    for (var i: i32 = -1; i <= 1; i = i + 1) {
        let j = k + f32(i);
        let id = vec2f(j, family);
        let seed = randCell(id);
        let y = (j + 0.17 + 0.63 * randCell(id + 13.0)) * pitch;
        let period = 1.47 + 1.8 * randCell(id + 17.0);
        let X = st.x / period + seed;
        let cap = abs(fract(X) - 0.5) * 2.0;
        let end = 0.67 + 0.31 * randCell(vec2f(j + family * 29.0, floor(X)));
        let w = pitch * (0.055 + 0.19 * seed) * (1.0 - 0.89 * smoothstep(end * 0.47, end, cap));
        let d = max(abs(st.y - y) - w, (cap - end) * period * 0.35);
        if (d < r.first) {
            r.next = r.first;
            r.first = d;
            r.mat = vec3f(angle, seed, st.y - y);
        } else {
            r.next = min(r.next, d);
        }
    }
    return r;
}
fn etched(p: vec2f, screen: vec2f, polish: f32) -> vec3f {
    var r = Plate(9.0, 9.0, vec3f(0.0));
    r = plate(p, 0.22, 0.091, 2.0, r);
    r = plate(p, 1.29, 0.079, 7.0, r);
    r = plate(p, 2.24, 0.104, 11.0, r);
    r = plate(p, 2.77, 0.236, 19.0, r);
    let d = r.first;
    let next = r.next;
    let mat = r.mat;
    let view = sin(0.88 * u.time);
    let st = rot(mat.x) * p;
    let angular = cos(2.0 * mat.x + 0.36 + 1.3 * view);
    let brush = field(st * vec2f(18.0, 384.0) + mat.y);
    let etch = 0.083 * angular + 0.059 * (mat.y - 0.5) + 0.043 * (brush - 0.5);
    let mixture = field(rot(mat.x + 1.04) * p * vec2f(34.0, 210.0));
    let micro = 0.081 * (mixture - 0.5) - 0.049;
    let coating = mix(etch, micro, smoothstep(-0.001, 0.0035, d));
    let border = exp(-abs(d + 0.0004) * 640.0) + 0.38 * exp(-abs(d - next) * 545.0) * inside(d, 0.001);
    let uu = screen.y + 0.53 * screen.x - 0.028 + 0.34 * view;
    let env = 0.34 + 0.34 * exp(-pow(abs(uu) / 0.52, 4.0)) + 0.15 * exp(-pow(abs(uu + 0.66) * 6.0, 2.0));
    let fine = field(rot(-0.47) * p * vec2f(2.6, 362.0));
    var color = vec3f(0.976, 0.985, 1.0) * (env + coating + 0.071 * border + 0.035 * (fine - 0.5));
    let troilite = length(rot(-0.32) * (p - vec2f(0.52, -0.17)) / vec2f(0.102, 0.050)) - 1.0 + 0.19 * (stone(p * 59.0) - 0.5);
    color = mix(color, vec3f(0.195, 0.167, 0.121) * (0.70 + 0.55 * stone(p * 86.0)) + 0.18 * env, inside(troilite, 0.025));
    color = color + polish * vec3f(0.19, 0.182, 0.171);
    return color;
}
fn study(uv: vec2f) -> vec3f {
    let p = rot(-0.27) * (uv - vec2f(0.015, 0.148)) / vec2f(1.18, 0.69);
    let offset = vec2f(-0.12, 0.40);
    let boundary = perimeter(p);
    let floorCol = vec3f(0.313, 0.323, 0.322) * (0.97 + 0.05 * field(uv * 28.0));
    let shadow = perimeter((p + offset * 0.98 + vec2f(-0.075, 0.078)) / 0.91);
    let color = floorCol * (1.0 - 0.55 * exp(-max(0.0, shadow) * 11.0));
    let grain = stone(p * 84.0);
    if (boundary <= 0.0) {
        let polishedEdge = exp(-pow(abs(boundary + 0.017) * 176.0, 2.0)) * max(0.0, 0.59 + 0.41 * p.y);
        let face = etched(p, uv, polishedEdge);
        return mix(face, vec3f(0.203, 0.176, 0.148) * (0.75 + 0.56 * grain),
                   smoothstep(-0.010, 0.001, boundary + 0.009 * (grain - 0.5)));
    }
    var last = 0.0;
    for (var i: i32 = 1; i <= 16; i = i + 1) {
        var hi = f32(i) / 16.0;
        let localUnit = (p + offset * hi) / (1.0 - 0.19 * hi * hi);
        if (perimeter(localUnit) > 0.0) { last = hi; continue; }
        for (var j: i32 = 0; j < 6; j = j + 1) {
            let mid = 0.5 * (last + hi);
            if (perimeter((p + offset * mid) / (1.0 - 0.19 * mid * mid)) > 0.0) { last = mid; } else { hi = mid; }
        }
        let local = (p + offset * hi) / (1.0 - 0.19 * hi * hi);
        let a = atan2(local.y, local.x);
        let side = vec2f(2.0 * a, hi * 0.41);
        let weather = stone(side * 9.0);
        let fine = stone(side * 59.0);
        let high = smoothstep(0.34, 0.66, weather + 0.18 * (fine - 0.5));
        let oxide = mix(vec3f(0.118, 0.114, 0.108), vec3f(0.32, 0.213, 0.139), high);
        let lap = smoothstep(0.58, 0.82, stone(side * 19.0)) * smoothstep(0.43, 0.62, fine);
        var rind = mix(oxide, vec3f(0.432, 0.417, 0.374), lap);
        rind = rind * (0.62 + 0.34 * max(0.0, dot(normalize(local), normalize(vec2f(-0.46, 0.67)))) + 0.24 * fine);
        return rind;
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
