// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-16-water-staining
// An old supply-pipe penetration leaks into lime plaster; retreating water leaves ochre rims.
// Ported from wear/lib/16_water_staining.glsl. u.time drives the leak footprint.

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

fn footprint(p: vec2f, extent: f32) -> f32 {
    var q = p - vec2f(-0.19, 0.28);
    q = vec2f(q.x - 0.073 * sin(4.0 * q.y) - 0.092 * q.y, q.y);
    let noise = fbm(p * 6.8) - 0.48;
    let basin = length((q - vec2f(0.06, -0.26)) * vec2f(1.02, 1.18)) - 0.46 * extent;
    let channel = length((q - vec2f(-0.10, -0.45)) * vec2f(2.8, 1.04)) - 0.44 * extent;
    let side = length((q - vec2f(0.28, -0.23)) * vec2f(1.52, 1.24)) - 0.30 * extent;
    return min(basin, min(channel, side)) + 0.134 * noise + 0.012 * (fbm(p * 47.0) - 0.5);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = screenCoord(frag_coord);
    let c = p - vec2f(-0.18, 0.385);
    let stoneGrain = fbm(p * 56.0);
    let mottling = fbm(p * 8.0);
    let edge = footprint(p, 1.0 + 0.049 * (1.0 - exp(-0.13 * max(u.time, 0.0))));
    let inner = edge + 0.112 + 0.042 * sin(5.0 * p.x + 2.8 * p.y);
    let recent = edge + 0.228 + 0.09 * p.x + 0.077 * sin(6.0 * p.y);
    let salt = exp(-abs(edge + 0.011) * 45.0) * smoothstep(0.31, 0.70, stoneGrain);
    let roughness = 0.012 * fbm(p * 11.0) + 0.0037 * stoneGrain + 0.003 * salt;
    let plaster = mix(vec3f(0.755, 0.715, 0.596), vec3f(0.884, 0.846, 0.734), mottling);
    var col = plaster * (0.79 + 0.23 * bump(roughness) + 0.06 * stoneGrain);
    col = mix(col, vec3f(0.65, 0.503, 0.305) * (0.89 + 0.18 * mottling), (1.0 - smoothstep(-0.030, 0.036, edge)) * (0.23 + 0.21 * mottling));
    col = col * (1.0 - (0.15 + 0.18 * stoneGrain) * exp(-abs(edge) * 115.0));
    col = col + vec3f(0.19, 0.18, 0.14) * salt;
    col = col * (1.0 - 0.26 * exp(-abs(inner) * 72.0) * (0.49 + 0.73 * mottling) - 0.045 * inside(inner));
    col = col + vec3f(0.081, 0.071, 0.052) * gauss((inner + 0.020) / 0.015) * stoneGrain;
    col = mix(col, vec3f(0.465, 0.417, 0.329) * (0.77 + 0.37 * mottling), 0.40 * (1.0 - smoothstep(-0.055, 0.04, recent)));
    let wick = gauss((c.x - 0.024 * sin(c.y * 12.0)) / 0.030) * smoothstep(0.05, 0.31, -c.y) * (1.0 - smoothstep(0.60, 0.78, -c.y));
    col = col * (1.0 - 0.14 * wick);
    let e = c * vec2f(1.0, 1.15);
    let r = length(e);
    let az = atan2(e.y, e.x);
    col = col * (1.0 - 0.56 * gauss(max(0.0, length((c - vec2f(0.021, -0.032)) * vec2f(1.0, 1.15)) - 0.24) / 0.036));
    let patina = fbm(c * 23.0);
    let brass = mix(vec3f(0.40, 0.292, 0.174), vec3f(0.38, 0.44, 0.349), smoothstep(0.34, 0.62, patina));
    var flange = brass * (0.73 + 0.22 * cos(az - 2.37) + 0.19 * stoneGrain);
    flange = flange + vec3f(0.31, 0.274, 0.171) * gauss((r - 0.221) / 0.007) * (0.65 + 0.34 * cos(az - 2.35));
    flange = flange * (1.0 - 0.62 * gauss((r - 0.151) / 0.010));
    col = mix(col, flange, inside(r - 0.24));
    let screw = vec2f(abs(e.x) - 0.186, e.y);
    col = mix(col, vec3f(0.23, 0.206, 0.153), inside(length(screw) - 0.020));
    col = col * (1.0 - 0.72 * inside(box(rot(0.38) * screw, vec2f(0.014, 0.0035), 0.003)));
    let bend = clamp(c.y / 0.16, 0.0, 1.0);
    let dist = length(vec2f(c.x - 0.034 * bend, min(c.y, 0.0))) - 0.102;
    col = col * (1.0 - 0.37 * gauss(max(0.0, dist - 0.019) / 0.03));
    let nx = clamp((c.x - 0.034 * bend) / 0.102, -1.0, 1.0);
    let barrel = sqrt(max(0.0, 1.0 - nx * nx));
    var pipe = mix(vec3f(0.293, 0.162, 0.095), vec3f(0.562, 0.343, 0.191), 0.34 + 0.42 * patina);
    pipe = pipe * (0.44 + 0.54 * barrel - 0.25 * nx);
    pipe = pipe + vec3f(0.27, 0.191, 0.105) * gauss((nx + 0.48) / 0.20) * (0.69 + 0.31 * patina);
    let collar = gauss((c.y - 0.158) / 0.016);
    pipe = mix(pipe, brass * (0.55 + 0.52 * barrel), collar);
    col = mix(col, pipe, inside(dist));
    return finishVec(clamp(col, vec3f(0.0), vec3f(1.0)));
}
