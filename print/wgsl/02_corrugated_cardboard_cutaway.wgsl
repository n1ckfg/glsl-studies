// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-print-lib-02-corrugated-cardboard-cutaway
// Corrugated cardboard cutaway
// Ported from print/lib/02_corrugated_cardboard_cutaway.glsl.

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

fn sceneCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / min(u.res.y, u.res.x * 0.9);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn hash2(cell: vec2f) -> f32 {
    let v = vec2u(vec2i(floor(cell)));
    var n = (v.x * 1597334677u) ^ (v.y * 3812015801u);
    n = (n ^ (n >> 16u)) * 2246822519u;
    return f32(n ^ (n >> 13u)) / 4294967296.0;
}

fn noise2(p: vec2f) -> f32 {
    let cell = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(cell), hash2(cell + vec2f(1.0, 0.0)), f.x),
               mix(hash2(cell + vec2f(0.0, 1.0)), hash2(cell + 1.0), f.x), f.y);
}

fn cloud(p: vec2f) -> f32 {
    return 0.52 * noise2(p) + 0.27 * noise2(p * 2.13 + 5.0)
         + 0.14 * noise2(p * 4.37 - 9.0) + 0.07 * noise2(p * 9.17);
}

fn rot(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}

fn pulpMat(uv: vec2f) -> vec2f {
    var height = 0.0;
    var occlusion = 0.0;
    for (var sheet: i32 = 0; sheet < 3; sheet = sheet + 1) {
        let q = rot(0.29 + 1.08 * f32(sheet)) * uv * vec2f(54.0, 116.0)
              + vec2f(f32(sheet) * 15.37);
        let cell = floor(q);
        let f = fract(q) - 0.5;
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            let id = cell + vec2f(f32(j), 0.0);
            let seed = hash2(id + vec2f(19.0, 37.0));
            let offset = vec2f(0.37 * (seed - 0.5), 0.70 * (hash2(id + 81.0) - 0.5));
            let t = f - vec2f(f32(j), 0.0) - offset;
            let s = clamp(t.x / (0.33 + 0.53 * seed), -1.0, 1.0);
            let dy = t.y - s * (hash2(id + 9.0) - 0.5) * 0.45
                   - 0.075 * sin(3.0 * s + seed * 5.0);
            let radius = (0.08 + 0.11 * seed) * sqrt(max(0.0, 1.0 - s * s));
            let ribbon = clamp(1.0 - abs(dy) / max(0.005, radius), 0.0, 1.0);
            height = height + ribbon * (0.15 + 0.20 * seed);
            occlusion = occlusion + exp(-pow(abs((dy + 0.13) / 0.085), 2.0))
                      * (1.0 - s * s) * 0.14;
        }
    }
    return vec2f(height, occlusion);
}

fn rupture(x: f32) -> f32 {
    return 0.26 + 0.72 * x + 0.13 * sin(2.4 * x + 0.4) + 0.043 * sin(10.0 * x)
         + 0.032 * (noise2(vec2f(28.0 * x, 3.0)) - 0.5);
}

fn flute(p: vec2f) -> f32 {
    let drift = 0.29 * sin(2.4 * p.x + 1.1 * p.y) + 0.12 * sin(5.8 * p.x - 0.9 * p.y)
              + 0.039 * sin(11.0 * p.y + 2.0 * p.x);
    let angle = 15.4 * p.x + drift;
    let crush = 1.0 - 0.32 * exp(-pow(abs((p.x - 0.67 + 0.090 * p.y) / 0.19), 2.0));
    return 0.181 * crush * (1.11 * cos(angle) - 0.11 * (cos(angle) * cos(angle) * cos(angle)))
         - 0.18 * (1.0 - crush);
}

struct FieldOut { d: f32, part: i32 };

fn field(p: vec3f) -> FieldOut {
    let bound = max(abs(p.x) - 1.22, abs(p.z) - 0.77);
    let y = flute(p.xz);
    let deriv = (flute(p.xz + vec2f(0.0008, 0.0)) - y) / 0.0008;
    let core = (abs(p.y - y) - 0.0092 * sqrt(1.0 + deriv * deriv)) / 3.55;
    let bottom = abs(p.y + 0.196) - 0.013;
    let tear = rupture(p.x);
    let delta = tear - p.z;
    let lift = 0.12 * exp(-max(0.0, delta) * 7.2)
             * (0.40 + 0.56 * smoothstep(-0.70, 0.45, p.x));
    let crush = 0.115 * exp(-pow(abs((p.x - 0.67 + 0.09 * p.z) / 0.19), 2.0));
    let faceY = 0.198 + lift - crush + 0.003 * cos(p.x * 15.4);
    let id = floor(p.x * 165.0);
    let strand = 1.0 - abs(fract(p.x * 165.0) - 0.5) * 2.0;
    let fray = 0.050 * strand * strand * hash2(vec2f(id, 12.0))
             + 0.009 * (noise2(p.xz * 155.0) - 0.5);
    let thickness = 0.0147 * (0.26 + 0.74 * smoothstep(-0.019, 0.035, delta));
    let upper = max((abs(p.y - faceY) - thickness) * 0.79, -delta - fray);
    let closest = min(upper, min(core, bottom));
    var part = select(3, 2, closest == core);
    part = select(part, 1, closest == upper);
    return FieldOut(max(bound, closest), part);
}

struct MarchOut { t: f32, part: i32 };

fn march(o: vec3f, d: vec3f, cap: f32) -> MarchOut {
    var t = 0.0;
    var part = 0;
    for (var i: i32 = 0; i < 190; i = i + 1) {
        let p = o + d * t;
        let f = field(p);
        part = f.part;
        let dist = max(f.d, max(p.y - 0.355, -0.215 - p.y));
        if (dist < 0.00048 || t > cap) { break; }
        t = t + max(0.0004, dist * 0.83);
    }
    return MarchOut(t, part);
}

fn photo(uv: vec2f, fc: vec2f) -> vec3f {
    let v = normalize(vec3f(0.68, 1.05, 1.73));
    let r = normalize(cross(vec3f(0.0, 1.0, 0.0), v));
    let up = cross(v, r);
    let o = 4.8 * v + vec3f(-0.02, 0.012, 0.0);
    let d = normalize(-4.8 * v + uv.x * r + uv.y * up);
    let ground = (-0.212 - o.y) / d.y;
    let m = march(o, d, ground);
    let t = m.t;
    let part = m.part;
    let p = o + min(t, ground) * d;
    var n = vec3f(0.0, 1.0, 0.0);
    let light = normalize(vec3f(-0.84, 1.06, 0.37));
    if (t >= ground) {
        let mm = max(abs(p.xz - vec2f(0.035, -0.015)) - vec2f(1.22, 0.77), vec2f(0.0));
        return vec3f(0.106, 0.135, 0.142) * (0.87 + 0.18 * cloud(p.xz * 3.0))
             * (0.45 + 0.55 * smoothstep(0.0, 0.18, length(mm)));
    }
    let e = 0.0011;
    n = normalize(vec3f(
        field(p + vec3f(e, 0.0, 0.0)).d - field(p - vec3f(e, 0.0, 0.0)).d,
        field(p + vec3f(0.0, e, 0.0)).d - field(p - vec3f(0.0, e, 0.0)).d,
        field(p + vec3f(0.0, 0.0, e)).d - field(p - vec3f(0.0, 0.0, e)).d));
    let coord = vec2f(p.x + 0.48 * p.y, p.z + 0.31 * p.y);
    let pulp = pulpMat(coord);
    let grade = 0.32 + 0.27 * cloud(coord * 8.0) + 0.40 * (pulp.x - pulp.y);
    var base = mix(vec3f(0.34, 0.205, 0.106), vec3f(0.66, 0.44, 0.25),
                   clamp(grade, 0.0, 1.0));
    if (part == 2) { base = base * vec3f(0.87, 0.82, 0.78); }
    let machine = noise2(vec2f(coord.x * 48.0, coord.y * 290.0));
    let stockTooth = 0.84 + 0.16 * noise2(coord * 174.0) + 0.095 * machine + 0.075 * pulp.x;
    base = base * stockTooth;
    let cut = max(smoothstep(0.759, 0.769, p.z), smoothstep(1.208, 1.218, abs(p.x)));
    if (cut > 0.0) {
        let inner = select(-0.198, 0.196, part == 3);
        let walls = select(abs(p.y + inner), abs(p.y - flute(p.xz)), part == 2);
        let fibres = noise2(vec2f(p.x * 215.0 + p.y * 61.0, p.y * 350.0));
        base = mix(base, vec3f(0.79, 0.58, 0.34) * (0.68 + 0.36 * fibres - 0.09 * exp(-walls * 270.0)), cut);
    }
    let torn = smoothstep(-0.04, 0.025, p.z - rupture(p.x)) * select(0.0, 1.0, part == 1);
    base = mix(base, vec3f(0.79, 0.61, 0.40) * (0.88 + 0.21 * pulp.x), torn * 0.81);
    var glue = 0.0;
    if (part == 2) {
        glue = exp(-abs(abs(p.y) - 0.174) * 105.0) * (0.43 + 0.54 * noise2(p.xz * 37.0));
    }
    base = mix(base, vec3f(0.44, 0.265, 0.128), 0.38 * glue);
    var vis = 0.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let a = f32(i) * 2.40 + 6.28 * hash2(fc);
        let l = normalize(light + 0.16 * vec3f(cos(a), 0.0, sin(a)));
        vis = vis + select(0.0, 0.2, march(p + n * 0.0035, l, 0.94).t >= 0.94);
    }
    let under = 1.0 - smoothstep(-0.04, 0.37, p.z - rupture(p.x));
    let cavity = 1.0 - 0.34 * under * select(0.0, 1.0, part != 1);
    let trough = 1.0 - 0.14 * exp(-abs(p.y + 0.182) * 29.0) * select(0.0, 1.0, part == 2);
    var color = base * (0.22 * cavity + (0.090 + 0.72 * vis) * max(0.0, dot(n, light))) * trough;
    color = color + 0.025 * glue * pow(max(0.0, dot(n, normalize(light + v))), 14.0);
    return color;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = sceneCoord(frag_coord) * 1.17;
    let j = vec2f(0.46, 0.27) / u.res.y;
    let col = 0.5 * (photo(uv + j, fc) + photo(uv - j, fc));
    let cc = max(col, vec3f(0.0));
    return finish(pow(cc / (0.93 + 0.28 * cc), vec3f(0.4545)));
}
