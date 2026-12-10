// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-10-soot-spreading-above-a-vent
// Cast-iron furnace register. Particulates plate onto a painted masonry wall.
// Ported from wear/lib/10_soot_spreading_above_a_vent.glsl. u.time drives the deposit age.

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

fn plume(p: vec2f) -> f32 {
    let h = max(p.y + 0.31, 0.0);
    let drift = (0.07 * h + 0.084 * h * h) + 0.059 * h * sin(4.0 * h);
    let air = vec2f(p.x - drift, h);
    let eddy = fbm(air * vec2f(4.6, 3.0)) - 0.5;
    var soot = 0.0;
    for (var i: i32 = 0; i < 9; i = i + 1) {
        let k = f32(i) - 4.0;
        let source = k * 0.121 - 0.07;
        let dx = air.x - source * (1.0 - 0.17 * h) + eddy * (0.03 + 0.27 * h);
        let width = 0.034 + 0.103 * h + 0.014 * hash(vec2f(k, 7.0));
        soot = soot + gauss(dx / width) * (0.58 + 0.68 * hash(vec2f(k, 3.0))) * exp(-h * (1.2 + 0.45 * hash(vec2f(k, 4.0))));
    }
    let rough = fbm(air * vec2f(18.0, 7.0));
    return smoothstep(-0.44, -0.27, p.y) * (1.0 - exp(-2.65 * soot)) * (0.73 + 0.44 * rough) * exp(-0.94 * h * h);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = screenCoord(frag_coord);
    let q = rot(0.025) * (p - vec2f(-0.07, -0.48));
    let age = 1.0 + 0.17 * (1.0 - exp(-0.16 * max(u.time, 0.0)));
    let pebble = fbm(p * 61.0);
    let paint = fbm(p * 8.0);
    let row = floor((p.y + 0.17) / 0.50);
    let brick = vec2f(fract((p.x + 0.54 * row) / 1.13), fract((p.y + 0.17) / 0.50));
    let seam = min(brick, 1.0 - brick) * vec2f(1.13, 0.50);
    let joint = exp(-sq((min(seam.x, seam.y) + 0.006 * (paint - 0.5)) / 0.012));
    let wallHeight = 0.0034 * pebble + 0.003 * paint - 0.004 * joint;
    var col = mix(vec3f(0.74, 0.706, 0.61), vec3f(0.88, 0.85, 0.74), paint) * (0.89 + 0.13 * bump(wallHeight) - 0.068 * joint);
    let deposit = clamp(age * plume(p), 0.0, 1.0);
    let powder = vec3f(0.102, 0.096, 0.083) * (0.77 + 0.47 * pebble);
    col = mix(col, powder, deposit * (0.86 + 0.13 * paint + 0.055 * pebble));
    col = col * (1.0 - 0.055 * joint * deposit);
    col = col * (0.99 - 0.07 * length(p - vec2f(-0.45, 0.42)));
    let plate = box(q, vec2f(0.69, 0.225), 0.048);
    let shadow = box(q - vec2f(0.017, -0.035), vec2f(0.69, 0.225), 0.048);
    col = col * (1.0 - 0.52 * exp(-28.0 * max(shadow, 0.0)));
    let rolled = smoothstep(0.0, 0.020, -plate) * (1.0 - smoothstep(0.024, 0.042, -plate));
    var iron = mix(vec3f(0.15, 0.163, 0.155), vec3f(0.33, 0.339, 0.308), 0.20 + 0.41 * paint + 0.12 * pebble);
    iron = iron + vec3f(0.26, 0.245, 0.20) * rolled * (0.67 + 0.33 * q.y / 0.225);
    col = mix(col, iron, inside(plate));
    let well = box(q, vec2f(0.586, 0.154), 0.024);
    col = mix(col, vec3f(0.042, 0.048, 0.046) + 0.021 * gauss((abs(q.y) - 0.10) / 0.014), inside(well));
    for (var i: i32 = 0; i < 9; i = i + 1) {
        var b = q - vec2f((f32(i) - 4.0) * 0.121, 0.0);
        b = vec2f(b.x + 0.082 * b.y, b.y);
        let blade = box(b, vec2f(0.033, 0.144), 0.020);
        let arc = sqrt(max(0.0, 1.0 - sq(clamp(b.x / 0.036, -1.0, 1.0))));
        let light = clamp(0.31 + 0.53 * arc - 0.30 * b.x / 0.036, 0.0, 1.1);
        var enamel = vec3f(0.32, 0.343, 0.326) * light * (0.83 + 0.17 * pebble);
        enamel = enamel + vec3f(0.16, 0.154, 0.132) * gauss((b.x + 0.014) / 0.006);
        col = mix(col, enamel, inside(blade));
    }
    let bolt = vec2f(abs(q.x) - 0.635, q.y);
    let radius = length(bolt);
    col = col * (1.0 - 0.70 * inside(radius - 0.030));
    col = mix(col, vec3f(0.43, 0.417, 0.35) * (0.73 - 0.23 * bolt.x / 0.025 + 0.27 * bolt.y / 0.025), inside(radius - 0.024));
    col = mix(col, vec3f(0.068, 0.066, 0.056), inside(box(rot(0.63) * bolt, vec2f(0.020, 0.0035), 0.003)));
    return finishVec(clamp(col, vec3f(0.0), vec3f(1.0)));
}
