// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-print-lib-05-offset-halftone-rosette
// Offset halftone rosette
// Ported from print/lib/05_offset_halftone_rosette.glsl.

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

const CUT = array<f32, 9>(2.0, 1.627, 1.289, 0.994, 0.733, 0.505, 0.305, 0.133, 0.0);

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

fn widthAt(t: f32) -> f32 {
    return sqrt(max(0.0, 1.0 - t * t))
         * (0.52 - 0.24 * t - 0.15 * exp(-pow(abs((t - 0.48) / 0.30), 2.0)));
}

fn separation(p: vec2f) -> vec4f {
    let q = rot(0.28) * (p - vec2f(-0.055, -0.095));
    let t = (q.y + 0.06) / 0.80;
    let w = widthAt(t);
    let silhouette = max(abs(q.x) - w, abs(t) - 1.0);
    let fruit = 1.0 - smoothstep(-0.006, 0.006, silhouette);
    let z = sqrt(max(0.0, w * w - q.x * q.x));
    let slope = (widthAt(clamp(t + 0.003, -0.998, 0.998))
               - widthAt(clamp(t - 0.003, -0.998, 0.998))) / 0.0048;
    let n = normalize(vec3f(q.x, -slope * w, z) + vec3f(0.0, 0.0, 0.00001));
    let lambert = clamp(dot(n, normalize(vec3f(-0.64, 0.50, 0.65))), 0.0, 1.0);
    let shadow = clamp(0.96 - 0.82 * lambert - 0.11 * n.z, 0.0, 1.0);
    let speck = smoothstep(0.71, 0.88, noise2(q * 143.0));
    let flush = smoothstep(-0.24, 0.41, q.x + 0.20 * t + 0.065 * cloud(q * 13.0));
    var skin = mix(vec4f(0.10, 0.065, 0.61, 0.013), vec4f(0.64, 0.42, 0.88, 0.30), shadow);
    skin = skin + flush * vec4f(-0.02, 0.35, -0.07, 0.025)
             + speck * vec4f(0.03, 0.06, 0.02, 0.05);
    let glint = exp(-dot((q - vec2f(-0.28, 0.12)) * vec2f(6.0, 4.0),
                         (q - vec2f(-0.28, 0.12)) * vec2f(6.0, 4.0)));
    skin = skin * (1.0 - 0.59 * glint);
    let shade = p - vec2f(0.26, -0.84);
    let castTone = 0.39 * exp(-pow(abs(shade.x / 0.65), 2.0)
                            - pow(abs((shade.y - 0.085 * shade.x) / 0.080), 2.0));
    var ink = mix(vec4f(0.0, 0.0, 0.0, 0.0), vec4f(0.48, 0.39, 0.37, 0.30), castTone);
    ink = mix(ink, skin, fruit);
    let s = clamp((q.y - 0.706) / 0.285, 0.0, 1.0);
    let root = vec2f(0.009 + 0.078 * s + 0.050 * s * s, 0.706 + 0.285 * s);
    let branch = length(q - root) - (0.021 - 0.008 * s);
    ink = mix(ink, vec4f(0.48, 0.62, 0.78, 0.51), 1.0 - smoothstep(-0.001, 0.003, branch));
    let leaf = rot(-0.35) * (q - vec2f(0.352, 0.828));
    let uu = leaf.x / 0.36;
    let mid = 0.036 * (1.0 - uu * uu);
    let blade = max(0.0, 1.0 - pow(abs(uu), 1.7));
    let leafEdge = max(abs(leaf.y - mid) - 0.119 * blade, abs(leaf.x) - 0.36);
    let nerve = exp(-abs(leaf.y - mid) * 420.0);
    let veins = exp(-abs(fract((leaf.x - 0.61 * abs(leaf.y - mid)) * 22.0) - 0.5) * 29.0);
    var chlorophyll = mix(vec4f(0.77, 0.30, 0.71, 0.37), vec4f(0.47, 0.16, 0.54, 0.11),
                          smoothstep(-0.08, 0.10, leaf.y));
    chlorophyll = chlorophyll * (1.0 - 0.32 * nerve - 0.13 * veins);
    return clamp(mix(ink, chlorophyll, 1.0 - smoothstep(-0.002, 0.003, leafEdge)), vec4f(0.0), vec4f(1.0));
}

fn plate(p: vec2f, angle: f32, freq: f32, channel: i32, registerOffset: vec2f, paper: vec2f) -> vec2f {
    let axes = rot(angle);
    let st = (axes * p) * freq + registerOffset;
    let cell = floor(st + 0.5);
    let center = transpose(axes) * (cell - registerOffset) / freq;
    let cov = mix(separation(center)[channel], separation(p)[channel], 0.32);
    let delta = st - cell;
    let v = cos(6.2831853 * delta.x) + cos(6.2831853 * delta.y);
    let area = clamp(min(cov, 1.0 - cov) * 16.0, 0.0, 7.9999);
    let i = i32(area);
    let limit = mix(CUT[i], CUT[i + 1], fract(area)) * sign(0.5 - cov);
    let tooth = paper.x - 0.16;
    let edge = v - limit + 0.085 * tooth + 0.037 * (noise2(p * 340.0 + f32(channel) * 21.0) - 0.5);
    let aa = clamp(0.54 * fwidth(v), 0.024, 0.62);
    let weight = smoothstep(-aa, aa, edge) * smoothstep(0.00025, 0.012, cov);
    let ridge = weight * exp(-edge * edge / 0.060);
    return vec2f(weight, ridge);
}

fn spot(p: vec2f) -> vec3f {
    let relief = pulpMat(p * 0.94);
    let c = plate(p, 0.261799, 34.0, 0, vec2f(0.04, 0.15), relief);
    let m = plate(p, 1.308997, 34.0, 1, vec2f(0.13, -0.06), relief);
    let y = plate(p, 0.0, 34.0, 2, vec2f(0.23, 0.13), relief);
    let k = plate(p, 0.785398, 34.0, 3, vec2f(-0.03, 0.09), relief);
    let fibers = 0.00084 * relief.x + 0.00051 * cloud(p * 82.0);
    let h = fibers + 0.00066 * c.x + 0.00071 * m.x + 0.00052 * y.x + 0.00084 * k.x
          + 0.00075 * (c.y + m.y + y.y + k.y);
    let dx = dpdx(p);
    let dy = -dpdy(p);
    let hx = dpdx(h);
    let hy = -dpdy(h);
    let det = dx.x * dy.y - dx.y * dy.x;
    let grad = vec2f(hx * dy.y - hy * dx.y, dx.x * hy - dy.x * hx) / max(0.0000001, det);
    let n = normalize(vec3f(-grad, 1.0));
    let pores = 0.90 + 0.22 * noise2(p * 280.0) - 0.06 * relief.y;
    let density = c.x * vec3f(2.20, 0.47, 0.25) + m.x * vec3f(0.14, 2.14, 1.01)
                + y.x * vec3f(0.016, 0.14, 2.46) + k.x * vec3f(1.85, 1.82, 1.71);
    let paperColor = vec3f(0.91, 0.838, 0.690) * (0.96 + 0.043 * cloud(p * 11.0));
    let body = paperColor * exp(-density * pores);
    let stacked = c.x + m.x + y.x + k.x;
    let spec = 0.012 * stacked * pow(max(0.0, dot(n, normalize(vec3f(-0.26, 0.16, 1.0)))), 32.0);
    let light = normalize(vec3f(-0.73, 0.46, 0.73));
    return body * (0.49 + 0.78 * max(0.0, dot(n, light))) + spec;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let screen = sceneCoord(frag_coord);
    var uv = rot(0.10) * (screen * 1.08 + vec2f(0.023, -0.008));
    let zoom = 1.0 + 2.6 * max(0.0, u.open);
    uv = uv / zoom + vec2f(0.012, -0.30) * (1.0 - 1.0 / zoom);
    let color = spot(uv);
    let cc = max(color, vec3f(0.0));
    return finish(pow(cc / (0.94 + 0.18 * cc), vec3f(0.4545)));
}
