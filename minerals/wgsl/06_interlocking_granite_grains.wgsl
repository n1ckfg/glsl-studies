// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-06-interlocking-granite-grains
// Interlocking granite grains
// Ported from minerals/lib/06_interlocking_granite_grains.glsl. The GLSL study only
// used uResolution; the standard Uniforms block adds grayscale/macro modes.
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

struct Clip {
    top: f32,
    bottom: f32,
    face: vec3f,
};
fn clipPlane(xy: vec2f, n: vec3f, offset: f32, c_in: Clip) -> Clip {
    var c = c_in;
    let room = offset - dot(xy, n.xy);
    if (abs(n.z) < 0.00001) {
        if (room < 0.0) { c.bottom = 10000.0; }
    } else if (n.z > 0.0) {
        let z = room / n.z;
        if (z < c.top) {
            c.top = z;
            c.face = n;
        }
    } else {
        c.bottom = max(c.bottom, room / n.z);
    }
    return c;
}

struct Grain {
    v: vec3f,
    kind: f32,
    seed: f32,
    seam: f32,
};
fn grains(p: vec3f) -> Grain {
    var q = p * 18.6;
    q = q + 0.19 * vec3f(field(q.xy * 2.0 + vec2f(q.z)), field(q.yz * 2.0 + vec2f(q.x + 5.0)), field(q.xz * 2.0 - vec2f(q.y)));
    let cell = floor(q);
    var first = 20.0;
    var second = 20.0;
    var v = vec3f(0.0);
    var kind = 0.0;
    var seed = 0.0;
    for (var z: i32 = -1; z <= 1; z = z + 1) {
        for (var y: i32 = -1; y <= 1; y = y + 1) {
            for (var x: i32 = -1; x <= 1; x = x + 1) {
                let c = cell + vec3f(f32(x), f32(y), f32(z));
                let id = c.xy + vec2f(43.0, 97.0) * c.z;
                let r = randCell(id + 24.0);
                let m = randCell(id + 63.0);
                var s = q - c - 0.12 - 0.75 * vec3f(randCell(id), randCell(id + 11.0), randCell(id - 16.0));
                let xy = rot(r * TAU) * s.xy;
                s = vec3f(xy.x, xy.y, s.z);
                let xz = rot(m * 2.8) * s.xz;
                s = vec3f(xz.x, s.y, xz.y);
                let g = abs(s);
                let d = select(length(s * vec3f(0.91, 1.08, 1.12)),
                               max(g.x * 0.78, max(g.y * 1.19, g.z * 1.31)) + 0.15 * length(g), m < 0.43) - 0.42 * r;
                if (d < first) {
                    second = first;
                    first = d;
                    v = s;
                    kind = m;
                    seed = r;
                } else {
                    second = min(second, d);
                }
            }
        }
    }
    return Grain(v, kind, seed, second - first);
}

fn study(p: vec2f) -> vec3f {
    let s = rot(-0.12) * (p - vec2f(-0.018, 0.02));
    let x = normalize(vec3f(0.94, -0.17, 0.31));
    let y = normalize(cross(vec3f(-0.11, 0.62, 0.78), x));
    let z = cross(x, y);
    let basis = mat3x3f(x, y, z);
    var c = Clip(9.0, -9.0, z);
    let sz = vec3f(1.015, 0.69, 0.205);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        c = clipPlane(s, basis[i], sz[i], c);
        c = clipPlane(s, -basis[i], sz[i], c);
    }
    c = clipPlane(s, x - y * 0.57, 1.17, c);
    c = clipPlane(s, -x + y * 0.76, 1.265, c);
    c = clipPlane(s, -y + z * 0.53, 0.716, c);
    c = clipPlane(s, x + z * 0.69, 1.135, c);
    var ground = vec3f(0.243, 0.239, 0.224) * (0.91 + 0.11 * stone(p * 13.0));
    let floorZ = (-sz.z - dot(z.xy, s)) / z.z;
    let floorPoint = (transpose(basis) * vec3f(s, floorZ)).xy;
    var shade = 0.0;
    for (var i: i32 = 0; i <= 24; i = i + 1) {
        let h = 0.018 * f32(i);
        let q = floorPoint + h * vec2f(-0.34, 0.56);
        let edge = abs(q) - sz.xy;
        let d = max(max(edge.x, edge.y), max(q.x - 0.57 * q.y - 1.17, -q.x + 0.76 * q.y - 1.265));
        shade = max(shade, exp(-max(0.0, d) / (0.019 + 0.24 * h)) * (0.63 - 0.69 * h));
    }
    ground = ground * (1.0 - shade);
    if (c.top < c.bottom) { return ground; }
    let point = transpose(basis) * vec3f(s, c.top);
    let n = normalize(c.face);
    var g = grains(point);
    let coarseRim = max(abs(g.v.x) * 0.75, max(abs(g.v.y) * 1.13, abs(g.v.z) * 1.24));
    if (g.kind > 0.34 || coarseRim > 0.43 + 0.17 * g.seed) {
        g = grains(point * 2.28 + vec3f(2.0, 0.37, -0.91));
        g.kind = 0.25 + 0.75 * g.kind;
    }
    let polish = pow(max(0.0, dot(n, z)), 12.0);
    let plane = field(g.v.xy * vec2f(5.0, 11.0) + g.v.z);
    let interior = stone(g.v.xz * 4.0 + g.v.y + g.seed * 11.0);
    let dust = field(point.xy * 340.0 + point.z * 135.0);
    var albedo = vec3f(0.0);
    if (g.kind < 0.43) {
        albedo = mix(vec3f(0.50, 0.34, 0.296), vec3f(0.82, 0.64, 0.548), 0.41 * g.seed + 0.59 * interior);
        let twin = step(0.52, fract(g.v.x * 2.6 + g.seed));
        albedo = albedo + 0.047 * twin + 0.036 * plane;
    } else if (g.kind < 0.63) {
        albedo = mix(vec3f(0.63, 0.62, 0.59), vec3f(0.90, 0.86, 0.78), 0.55 * interior + 0.45 * g.seed);
        albedo = albedo + 0.033 * cos(g.v.x * 48.0) * smoothstep(0.34, 0.62, plane);
    } else if (g.kind < 0.87) {
        let smoke = stone(g.v.xy * 4.0 + g.v.z * 1.4 + vec2f(0.17, 0.29));
        albedo = mix(vec3f(0.32, 0.33, 0.336), vec3f(0.71, 0.70, 0.67), smoke * 0.76 + 0.24 * g.seed);
        let fissure = abs(g.v.y - 0.43 * g.v.x + 0.065 * interior - 0.1);
        albedo = albedo + 0.13 * exp(-fissure * 50.0) * plane;
    } else {
        albedo = mix(vec3f(0.061, 0.065, 0.060), vec3f(0.233, 0.221, 0.193), 0.51 * g.seed + 0.49 * plane);
    }
    let cleave = normalize(n + 0.32 * (1.0 - polish) * vec3f(cos(g.seed * TAU), sin(g.seed * TAU), 0.2)
        + 0.043 * (1.0 - polish) * (plane - 0.5));
    let lamp = normalize(vec3f(-0.54, 0.66, 0.78));
    let light = 0.44 + 0.57 * max(0.0, dot(cleave, lamp));
    let bevel = exp(-g.seam * 23.0);
    albedo = albedo * light * (1.0 - (0.026 + 0.14 * (1.0 - polish)) * bevel);
    let refl = exp(-pow(abs(s.y + 0.42 * s.x - 0.21) * 3.6, 4.0));
    let sheen = select(select(0.055, 0.093, g.kind > 0.63), 0.036 + 0.13 * g.seed, g.kind > 0.87);
    albedo = albedo + polish * refl * (sheen + 0.071);
    let grit = stone(point.xy * 145.0 + point.z * 74.0);
    let defect = smoothstep(0.62, 0.79, grit) * smoothstep(0.38, 0.68, interior);
    albedo = albedo * (1.0 - 0.35 * defect);
    albedo = albedo + 0.10 * (grit - 0.5) * (1.0 - 0.53 * polish);
    albedo = albedo + 0.052 * (dust - 0.5) + 0.042 * (plane - 0.5);
    return albedo;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let offset = vec2f(0.28, -0.19) * pixel();
    let rgb = (study(p - offset) + study(p + offset)) * 0.5;
    return finish(clamp(rgb, vec3f(0.0), vec3f(1.0)));
}
