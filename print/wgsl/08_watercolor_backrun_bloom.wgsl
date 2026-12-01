// Watercolor backrun bloom
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-print-lib-08-watercolor-backrun-bloom
// Ported from print/lib/08_watercolor_backrun_bloom.glsl.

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

fn hashCell(p: vec2i) -> f32 {
    var h = u32(p.x) * 2246822519u + u32(p.y) * 3266489917u + 1597334677u;
    h = h ^ (h >> 16u);
    h = h * 2246822519u;
    return f32(h ^ (h >> 13u)) / 4294967295.0;
}

fn noise2(p: vec2f) -> f32 {
    let i = vec2i(floor(p));
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hashCell(i), hashCell(i + vec2i(1, 0)), f.x),
               mix(hashCell(i + vec2i(0, 1)), hashCell(i + vec2i(1)), f.x), f.y);
}

fn cloud(p_in: vec2f) -> f32 {
    var p = p_in;
    var n = 0.0;
    var weight = 0.53;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        n = n + weight * noise2(p);
        p = mat2x2f(1.67, 1.21, -1.21, 1.67) * p + vec2f(5.1, 7.6);
        weight = weight * 0.48;
    }
    return n;
}

fn rotate(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}

fn coord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (fc - 0.5 * u.res) / min(u.res.x, u.res.y);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn pulpHeight(p: vec2f) -> f32 {
    let warp = vec2f(noise2(p * 45.0), noise2(p * 43.0 + 4.0)) * 0.007;
    let q = rotate(0.51) * (p + warp);
    let pits = noise2(q * vec2f(148.0, 213.0));
    let hills = cloud((p + warp) * 63.0);
    return 0.49 * hills + 0.31 * pits + 0.20 * noise2(q * vec2f(326.0, 558.0));
}

fn strands(p: vec2f) -> f32 {
    let q = p * 112.0;
    let cell = vec2i(floor(q));
    var fiber = 0.0;
    for (var y: i32 = -1; y <= 1; y = y + 1) {
        for (var x: i32 = -1; x <= 1; x = x + 1) {
            let id = cell + vec2i(x, y);
            let v = q - vec2f(id) - vec2f(hashCell(id), hashCell(id + vec2i(19)));
            let angle = 6.28 * hashCell(id + vec2i(53));
            var local = rotate(angle) * v;
            local = vec2f(local.x, local.y + 0.16 * local.x * local.x);
            let d = length(vec2f(max(abs(local.x) - 0.46, 0.0), local.y));
            fiber = max(fiber, (1.0 - smoothstep(0.018, 0.083, d))
                      * (0.2 + 0.8 * hashCell(id + vec2i(73))));
        }
    }
    return fiber;
}

fn stock(p: vec2f, base: vec3f, roughness: f32) -> vec3f {
    let h = pulpHeight(p);
    let f = strands(p);
    let relief = h + 0.048 * f;
    let slope = vec2f(dpdx(relief), -dpdy(relief)) * min(u.res.x, u.res.y) * 0.0031;
    let n = normalize(vec3f(-slope * roughness, 1.0));
    let light = dot(n, normalize(vec3f(-0.72, 0.55, 0.83)));
    return base * (0.64 + 0.50 * light) + 0.075 * (h - 0.46) + 0.021 * f;
}

fn finger(q: vec2f, a: vec2f, b: vec2f, root: f32, tip: f32) -> f32 {
    let dir = b - a;
    let uu = clamp(dot(q - a, dir) / dot(dir, dir), 0.0, 1.0);
    return length(q - a - uu * dir) - mix(root, tip, uu);
}

fn boundary(q: vec2f) -> f32 {
    var field = 10.0;
    for (var j: i32 = 0; j < 7; j = j + 1) {
        let v = f32(j);
        let c = vec2f(-0.37 + 0.104 * v, -0.15 + 0.14 * sin(0.81 * v - 0.72));
        let z = q - c;
        let e = vec2f(0.122 + 0.051 * hashCell(vec2i(j, 4)),
                      0.14 + 0.084 * hashCell(vec2i(j, 8)));
        field = min(field, (length(z / e) - 1.0) * min(e.x, e.y));
        for (var k: i32 = 0; k < 10; k = k + 1) {
            let a = f32(k) * 0.6283 + 0.19 * v;
            let n = vec2f(cos(a), sin(a));
            let t = vec2f(-n.y, n.x);
            let rl = hashCell(vec2i(j, k));
            let base = c + n * e * 0.95;
            let fork = base + n * (0.032 + 0.025 * rl) + 0.024 * t * (rl - 0.5);
            field = min(field, finger(q, base, fork, 0.036, 0.014));
            field = min(field, finger(q, fork, fork + n * 0.026 + t * 0.018, 0.014, 0.002));
            field = min(field, finger(q, fork, fork + n * 0.038 - t * 0.012, 0.014, 0.003));
        }
    }
    return field;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = coord(frag_coord);
    let q = rotate(-0.33) * (p - vec2f(-0.025, 0.012));
    let tooth = pulpHeight(p);
    let m = cloud(q * 6.0);
    let warped = q + 0.13 * vec2f(cloud(q * 9.0 + 4.0) - 0.5, cloud(q * 11.0 + 8.0) - 0.5);
    let d = boundary(warped) + 0.012 * (cloud(p * 89.0) - 0.5) + 0.004 * (tooth - 0.50);
    let flood = 1.0 - smoothstep(-0.038, 0.004, d);
    let bank = exp(-abs(d + 0.001) / (0.003 + 0.007 * m));
    let stopping = exp(-abs(d + 0.023 + 0.012 * (cloud(p * 36.0) - 0.5)) / 0.006);
    let capillary = exp(-abs(d + 0.010) / 0.019) * strands(p);
    let soft = cloud(q * 11.0 + 11.0);
    let dark = mix(vec3f(0.88, 1.71, 1.12), vec3f(0.49, 1.37, 1.55), smoothstep(0.25, 0.69, m));
    let density = (0.68 + 0.88 * m + 0.21 * (1.0 - tooth)) * (1.0 - 0.87 * flood)
                + (0.58 + 0.83 * m) * bank + 0.28 * stopping + 0.24 * capillary + 0.38 * flood * soft;
    var c = stock(p, vec3f(0.96, 0.905, 0.82), 1.0) * exp(-dark * density);
    c = c * exp(-vec3f(0.47, 0.32, 0.10) * smoothstep(0.46, 0.68, soft) * (0.24 + 0.65 * (1.0 - flood)));
    return finish(c);
}
