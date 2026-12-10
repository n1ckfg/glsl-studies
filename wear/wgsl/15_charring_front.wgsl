// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-15-charring-front
// A split billet on a hearth: fissured charcoal, a narrow pyrolysis zone and exposed oak.
// Ported from wear/lib/15_charring_front.glsl. u.time advances the charring front.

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

fn stone(p: vec2f) -> vec3f {
    let fleck = fbm(p * 42.0);
    let strata = fbm(p * vec2f(3.3, 15.0));
    let vein = abs(sin(3.2 * p.y + 1.8 * p.x + 3.8 * fbm(p * 2.1) + 0.8 * strata));
    var c = mix(vec3f(0.185, 0.215, 0.223), vec3f(0.39, 0.404, 0.393), strata);
    c = c * (0.73 + 0.45 * fleck);
    c = c + vec3f(0.18, 0.157, 0.128) * exp(-vein * 40.0);
    return c;
}

fn charCells(p: vec2f) -> vec3f {
    let k = floor(p);
    var first = 9.0;
    var second = 9.0;
    var seed = 0.0;
    for (var y: i32 = -1; y <= 1; y = y + 1) {
        for (var x: i32 = -1; x <= 1; x = x + 1) {
            let id = k + vec2f(f32(x), f32(y));
            let v = id + 0.16 + 0.68 * hash2(id) - p;
            let d = dot(v, v);
            if (d < first) {
                second = first;
                first = d;
                seed = hash(id + 3.9);
            } else {
                second = min(second, d);
            }
        }
    }
    return vec3f(sqrt(second) - sqrt(first), sqrt(first), seed);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = screenCoord(frag_coord);
    let q = rot(-0.23) * (p - vec2f(0.01, -0.017));
    let fibers = fbm(q * vec2f(3.2, 36.0));
    let grit = fbm(q * 73.0);
    let top = 0.48 + 0.078 * sin(q.x * 2.8) + 0.045 * (fbm(vec2f(q.x * 8.0, 3.0)) - 0.5);
    let edge = -0.36 + 0.043 * sin(q.x * 4.0) + 0.059 * (fbm(vec2f(q.x * 6.0, 7.0)) - 0.5);
    let base = edge - 0.185 - 0.028 * noise2(vec2f(q.x * 21.0, 3.7));
    var col = stone(p * 1.8) * vec3f(0.66, 0.60, 0.54);
    col = col * (1.0 - 0.46 * gauss((q.y - base + 0.029) / 0.057));
    let face = inside(q.y - top) * inside(edge - q.y);
    let side = inside(q.y - edge) * inside(base - q.y);
    let knot = length((q - vec2f(0.56, 0.035)) * vec2f(0.86, 2.8));
    let grainCoord = q.y + 0.061 * sin(q.x * 2.8 + q.y) + 0.098 * exp(-knot * 3.5) + 0.019 * (fibers - 0.5);
    let annual = 119.0 * grainCoord + 0.91 * sin(34.0 * grainCoord) + 2.5 * exp(-knot * 2.9) * sin(knot * 15.0);
    let grain = smoothstep(-0.40, 0.94, sin(annual));
    var oak = mix(vec3f(0.50, 0.267, 0.136), vec3f(0.80, 0.559, 0.32), 0.39 + 0.37 * fibers + 0.22 * grain);
    let vessels = fbm(q * vec2f(19.0, 225.0));
    oak = oak * (0.87 + 0.19 * vessels + 0.09 * grit);
    oak = oak - vec3f(0.12, 0.093, 0.060) * smoothstep(0.56, 0.79, vessels) * (0.32 + 0.68 * grain);
    oak = oak * (1.0 - 0.33 * gauss((knot - 0.142) / 0.022) - 0.46 * gauss(knot / 0.073));
    let f = q.x + 0.31 * q.y + 0.15 * sin(5.1 * q.y) + 0.29 * (fbm(q * 5.1) - 0.5) - 0.19 * (1.0 - exp(-0.20 * max(u.time, 0.0)));
    oak = oak * (0.48 + 0.52 * smoothstep(-0.02, 0.25, f));
    let cells = charCells(q * vec2f(6.5, 12.0) + 0.54 * vec2f(fibers, fbm(q * 9.0)));
    let gap = cells.x;
    let crack = exp(-gap * 17.0);
    let edgeLift = smoothstep(0.012, 0.22, gap);
    let h = 0.021 * edgeLift + 0.010 * grit + 0.004 * grain;
    let ash = fbm(q * 7.2);
    var coal = mix(vec3f(0.093, 0.087, 0.083), vec3f(0.32, 0.304, 0.273), smoothstep(0.32, 0.74, ash + 0.14 * (cells.z - 0.5)));
    coal = coal * (0.54 + 0.56 * bump(h) + 0.14 * grain);
    coal = coal * (1.0 - 0.83 * crack);
    let ember = exp(-abs(f + 0.10) * 6.8) * (0.24 + 0.76 * smoothstep(0.23, 0.73, ash));
    coal = coal + vec3f(1.03, 0.257, 0.038) * pow(crack, 0.89) * ember;
    coal = coal + vec3f(0.64, 0.107, 0.011) * exp(-gap * 5.0) * ember * 0.33;
    var surface = mix(oak, coal, inside(f));
    surface = surface + vec3f(0.61, 0.167, 0.034) * exp(-abs(f) * 104.0) * (0.20 + 0.80 * grit);
    let sidewall = surface * (0.54 + 0.10 * fbm(q * vec2f(4.0, 95.0)));
    col = mix(col, sidewall, side);
    col = mix(col, surface, face);
    col = col + vec3f(0.11, 0.094, 0.068) * gauss((q.y - edge) / 0.006) * (0.37 + 0.63 * fibers);
    return finishVec(clamp(col, vec3f(0.0), vec3f(1.0)));
}
