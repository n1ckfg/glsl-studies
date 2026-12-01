// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-print-lib-04-letterpress-impression-with-ink-squeeze
// Letterpress impression with ink squeeze
// Ported from print/lib/04_letterpress_impression_with_ink_squeeze.glsl.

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

fn cover(distanceToEdge: f32) -> f32 {
    let aa = max(fwidth(distanceToEdge) * 0.65, 0.0001);
    return 1.0 - smoothstep(-aa, aa, distanceToEdge);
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

fn bezier(a: vec2f, b: vec2f, c: vec2f, d: vec2f, t: f32) -> vec2f {
    let e = mix(a, b, t);
    let f = mix(b, c, t);
    let g = mix(c, d, t);
    return mix(mix(e, f, t), mix(f, g, t), t);
}

fn stroke(p: vec2f, a: vec2f, b: vec2f, c: vec2f, d: vec2f, wa: f32, wb: f32) -> f32 {
    var best = 6.0;
    var start = a;
    let twist = rot(-0.39);
    let scale = vec2f(1.0, 2.54);
    for (var j: i32 = 1; j <= 10; j = j + 1) {
        let t = f32(j) * 0.1;
        let bend = bezier(a, b, c, d, t);
        let v = (twist * (bend - start)) * scale;
        let q = (twist * (p - start)) * scale;
        let uu = clamp(dot(v, q) / max(0.000001, dot(v, v)), 0.0, 1.0);
        let w = mix(wa, wb, t - 0.1 + 0.1 * uu);
        best = min(best, (length(q - uu * v) - w) * 0.72);
        start = bend;
    }
    return best;
}

fn mark(p: vec2f) -> f32 {
    var d = stroke(p, vec2f(0.69, -0.411), vec2f(0.58, -0.63), vec2f(0.412, -0.649), vec2f(0.268, -0.418), 0.034, 0.102);
    d = min(d, stroke(p, vec2f(0.268, -0.418), vec2f(0.114, -0.17), vec2f(-0.23, 0.128), vec2f(-0.239, 0.385), 0.102, 0.116));
    d = min(d, stroke(p, vec2f(-0.239, 0.385), vec2f(-0.254, 0.657), vec2f(0.077, 0.749), vec2f(0.160, 0.552), 0.116, 0.069));
    d = min(d, stroke(p, vec2f(0.160, 0.552), vec2f(0.259, 0.336), vec2f(-0.022, 0.247), vec2f(-0.225, 0.104), 0.069, 0.040));
    d = min(d, stroke(p, vec2f(-0.225, 0.104), vec2f(-0.548, -0.096), vec2f(-0.558, -0.426), vec2f(-0.319, -0.546), 0.040, 0.118));
    d = min(d, stroke(p, vec2f(-0.319, -0.546), vec2f(-0.089, -0.670), vec2f(0.190, -0.464), vec2f(0.348, -0.207), 0.118, 0.041));
    d = min(d, stroke(p, vec2f(0.348, -0.207), vec2f(0.525, 0.087), vec2f(0.509, 0.193), vec2f(0.678, 0.163), 0.041, 0.058));
    return d;
}

fn mount(d: f32) -> f32 {
    return -0.014 * (1.0 - smoothstep(-0.007, 0.019, d))
         + 0.0017 * exp(-pow(abs((d - 0.021) / 0.011), 2.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let film = sceneCoord(frag_coord);
    var uv = rot(-0.14) * (film * vec2f(0.84, 0.94) + vec2f(0.070, 0.014));
    uv = vec2f(uv.x - 0.10 * uv.y, uv.y);
    let viewTilt = vec2f(0.23, -0.65);
    var p = uv;
    var d = 0.0;
    for (var k: i32 = 0; k < 3; k = k + 1) {
        d = mark(p);
        p = uv + viewTilt * mount(d);
    }
    d = mark(p);
    let fiber = pulpMat(p * 1.06);
    let tooth = cloud(p * 83.0);
    let speck = noise2(p * 336.0);
    let edge = d + 0.0035 * (speck - 0.5) + 0.0047 * (tooth - 0.5);
    let inked = cover(edge);
    let pressure = 1.0 - smoothstep(-0.015, 0.028, d);
    let meniscus = exp(-pow(abs((edge + 0.004) / (0.0078 + 0.003 * tooth)), 2.0));
    let dry = exp(-pow(abs((edge + 0.018) / 0.0075), 2.0));
    let deposit = 0.57 + 0.27 * tooth + 0.26 * meniscus - 0.14 * dry;
    let miss = smoothstep(0.59, 0.93, fiber.x + 0.29 * tooth) * smoothstep(-0.004, 0.033, -edge);
    let coat = inked * (1.0 - 0.91 * miss);
    let relief = mount(d) + 0.00094 * tooth + 0.00115 * fiber.x * (1.0 - 0.76 * pressure)
               + inked * (0.0015 * deposit + 0.0018 * meniscus);
    let dx = dpdx(p);
    let dy = -dpdy(p);
    let rdx = dpdx(relief);
    let rdy = -dpdy(relief);
    let det = dx.x * dy.y - dx.y * dy.x;
    let grad = vec2f(rdx * dy.y - rdy * dx.y, dx.x * rdy - dy.x * rdx)
             / max(0.00000001, det);
    let n = normalize(vec3f(-grad, 1.0));
    let light = normalize(vec3f(-0.79, 0.40, 0.49));
    var linen = mix(vec3f(0.698, 0.602, 0.453), vec3f(0.91, 0.829, 0.675),
                    0.54 + 0.34 * cloud(p * 7.0));
    linen = linen * (0.96 + 0.054 * fiber.x - 0.07 * fiber.y);
    var pigment = exp(-deposit * vec3f(1.8, 5.1, 4.8));
    pigment = mix(pigment, vec3f(0.078, 0.011, 0.013), meniscus * 0.81);
    pigment = pigment + 0.074 * dry * vec3f(0.82, 0.23, 0.10);
    let albedo = mix(linen, pigment, coat);
    let cavity = 1.0 - 0.20 * pressure * (1.0 - smoothstep(-0.027, 0.012, d));
    var c = albedo * (0.40 * cavity + 0.86 * max(0.0, dot(n, light)));
    let halfV = normalize(light + normalize(vec3f(viewTilt, 1.0)));
    c = c + coat * 0.031 * pow(max(0.0, dot(n, halfV)), 21.0) * (0.52 + meniscus);
    let cc = max(c, vec3f(0.0));
    return finish(pow(cc / (0.89 + 0.20 * cc), vec3f(0.4545)));
}
