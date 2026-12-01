// Combed marbling bands
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-print-lib-11-combed-marbling-bands
// Ported from print/lib/11_combed_marbling_bands.glsl.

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

fn inside(d: f32) -> f32 {
    let w = max(0.0001, 0.65 * fwidth(d));
    return 1.0 - smoothstep(-w, w, d);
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

fn square(x: f32) -> f32 { return x * x; }

fn flowColor(s: f32) -> vec3f {
    let v = fract(s);
    let ink = vec3f(0.043, 0.15, 0.20);
    let jade = vec3f(0.147, 0.448, 0.40);
    let ivory = vec3f(0.905, 0.79, 0.57);
    let red = vec3f(0.58, 0.174, 0.109);
    var c = mix(ink, jade, smoothstep(0.075, 0.091, v));
    c = mix(c, ivory, smoothstep(0.28, 0.289, v));
    c = mix(c, red, smoothstep(0.354, 0.364, v));
    c = mix(c, ivory, smoothstep(0.513, 0.525, v));
    c = mix(c, ink, smoothstep(0.567, 0.572, v));
    c = mix(c, jade, smoothstep(0.723, 0.734, v));
    c = mix(c, ivory, smoothstep(0.819, 0.83, v));
    return mix(c, ink, smoothstep(0.940, 0.953, v));
}

fn cover(p: vec2f, sz: vec2f, radius: f32) -> f32 {
    let d = abs(p) - sz + radius;
    return length(max(d, vec2f(0.0))) + min(max(d.x, d.y), 0.0) - radius;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let w = coord(frag_coord);
    var p = rotate(-0.236) * (w - vec2f(0.038, 0.007));
    p = 1.044 * vec2f(p.x + 0.135 * p.y, p.y / 0.91);
    let sz = vec2f(0.407, 0.439);
    let shadow = cover(p + vec2f(-0.026, 0.072), sz, 0.025);
    var c = vec3f(0.209, 0.226, 0.219) * (0.58 + 0.41 * smoothstep(-0.033, 0.046, shadow))
          + 0.028 * (cloud(w * 38.0) - 0.5);
    let back = cover(p + vec2f(-0.007, 0.059), sz, 0.017);
    c = mix(c, vec3f(0.167, 0.104, 0.084), inside(back));
    let page = cover(p + vec2f(0.003, 0.041), sz - 0.009, 0.011);
    let sheets = (p.y + 0.47 + 0.0014 * noise2(vec2f(p.x * 35.0, p.y * 290.0))) * 550.0;
    let edge = 0.5 + 0.5 * cos(6.28 * sheets);
    c = mix(c, vec3f(0.70, 0.64, 0.49) * (0.75 + 0.19 * edge
              + 0.10 * noise2(p * vec2f(31.0, 420.0))), inside(page));
    let face = cover(p, sz, 0.012);
    var q = p;
    q = vec2f(q.x + 0.027 * sin(q.y * 7.0 + q.x * 3.0) + 0.028 * (cloud(q * 8.0) - 0.5), q.y);
    let t = q.x * 6.7 + 0.12 * sin(q.y * 2.8);
    let rake = exp(-5.0 * abs(fract(t + 0.5) - 0.5));
    let dy = q.y - (0.39 - 0.31 * clamp(u.open, -1.0, 1.0)) * rake;
    let s = dy * 5.6 + 0.48 * cloud(vec2f(q.x * 4.0, dy * 7.0)) + 0.41 * sin(6.7 * dy + q.x * 9.0);
    let aa = min(0.15, 0.34 * fwidth(s));
    var dyes = (flowColor(s - aa) + 2.0 * flowColor(s) + flowColor(s + aa)) * 0.25;
    let surface = stock(p, vec3f(0.95, 0.915, 0.843), 0.63);
    let lamina = exp(-abs(fract(s * 2.03 + 0.11 * cloud(q * 11.0)) - 0.504) * 69.0);
    dyes = mix(dyes, vec3f(0.683, 0.527, 0.315), 0.66 * lamina);
    dyes = dyes * surface;
    dyes = dyes + 0.05 * (pulpHeight(p) - 0.5);
    let spine = p.x + sz.x;
    let grain = noise2(p * vec2f(178.0, 338.0));
    var cloth = vec3f(0.162, 0.188, 0.167) * (0.76 + 0.23 * cos(p.x * 2710.0) * 0.5 + 0.22 * grain);
    cloth = cloth * (0.84 + 0.18 * sin(clamp(spine / 0.14, 0.0, 1.0) * 3.14));
    let hinge = exp(-square((spine - 0.079) / 0.008));
    cloth = cloth * (1.0 - 0.42 * hinge);
    var coverColor = mix(cloth, dyes, smoothstep(0.119, 0.121, spine + 0.0009 * grain));
    coverColor = coverColor + 0.059 * exp(-abs(face + 0.002) * 400.0);
    c = mix(c, coverColor, inside(face));
    return finish(c);
}
