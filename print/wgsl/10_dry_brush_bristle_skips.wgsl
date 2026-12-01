// Dry-brush bristle skips
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-print-lib-10-dry-brush-bristle-skips
// Ported from print/lib/10_dry_brush_bristle_skips.glsl.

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

fn drag(p: vec2f, seed: f32, h: f32) -> f32 {
    let t = clamp((p.x + 0.60) / 1.12, 0.0, 1.0);
    let arc = 0.126 * sin(3.92 * t - 0.7) + 0.083 * t;
    let width = 0.106 * (0.78 + 0.39 * sin(3.3 * t)) * (1.0 - 0.74 * smoothstep(0.60, 1.0, t));
    let v = (p.y - arc) / width;
    let fan = v * 75.0 + 2.0 * sin(4.0 * t + 2.1 * v) + noise2(vec2f(8.0 * t, 15.0 * v));
    let hair = noise2(vec2f(t * 9.0 + seed, fan));
    let clump = noise2(vec2f(3.0 * t, 16.0 * v + seed));
    let cutoff = 0.53 - 0.107 * v * v + 0.082 * (clump - 0.5)
               + 0.076 * (noise2(vec2f(v * 56.0, seed)) - 0.5);
    let d = max(max(-0.60 + 0.041 * v * v + 0.048 * (clump - 0.5) - p.x, p.x - cutoff),
                (abs(v) - 1.0) * width + 0.008 * (clump - 0.5));
    let wet = 0.6 * hair + 0.43 * clump + 0.47 * h + 0.25 * (1.0 - t) - 0.13 * abs(v);
    return inside(d) * smoothstep(0.41 + 0.22 * t, 0.64 + 0.21 * t, wet)
         * smoothstep(0.13 + 0.10 * t, 0.46 + 0.13 * t, h + 0.17 * clump);
}

fn brush(p: vec2f, c: vec3f) -> vec3f {
    let q = rotate(-0.38) * (p - vec2f(-0.358, -0.037));
    let x = q.x;
    let width = 0.057 + 0.027 * smoothstep(-0.10, 0.11, x);
    let y = q.y / width;
    let hairs = noise2(vec2f(x * 18.0, y * 89.0 + 2.3 * sin(x * 11.0 + y * 1.93)));
    let clump = noise2(vec2f(x * 6.0, y * 19.0));
    let tip = 0.146 - 0.050 * y * y + 0.028 * (clump - 0.5) + 0.012 * (hairs - 0.5);
    let d = max(abs(q.y) - width + 0.004 * (1.0 - hairs), x - tip);
    let sh = max(abs(q.y + 0.019) - width, x - tip - 0.003);
    var col = c * (0.52 + 0.48 * smoothstep(-0.012, 0.033, sh));
    let crossSection = sqrt(max(0.0, 1.0 - min(1.0, y * y)));
    var bristle = mix(vec3f(0.221, 0.157, 0.093), vec3f(0.68, 0.49, 0.295),
                      0.29 + 0.65 * hairs) * (0.58 + 0.53 * crossSection);
    let dipped = smoothstep(0.043, 0.112, x + 0.030 * clump);
    bristle = mix(bristle, vec3f(0.092, 0.135, 0.148) + hairs * 0.12, dipped);
    let metalBand = exp(-square((y - 0.38) / 0.24)) + 0.7 * exp(-square((y + 0.76) / 0.09));
    let crease = exp(-abs(x + 0.138) * 440.0) + exp(-abs(x + 0.151) * 440.0);
    let ferrule = vec3f(0.22, 0.232, 0.226) + vec3f(0.58, 0.60, 0.57) * metalBand
                - 0.15 * crease + 0.028 * hairs;
    let few = inside(d - 0.002 * (hairs - 0.5));
    let fin = mix(bristle, ferrule, step(x, -0.096));
    return mix(col, fin, few);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let w = coord(frag_coord);
    let p = rotate(-0.26) * w;
    let h = pulpHeight(w);
    var c = stock(w, vec3f(0.934, 0.885, 0.777), 1.22);
    let under = rotate(0.21) * (w - vec2f(0.03, -0.117)) / vec2f(1.15, 0.84);
    let ochre = drag(under, 9.0, h);
    c = c * exp(-vec3f(0.14, 0.87, 1.54) * ochre * (0.96 + 0.23 * h));
    let mark = drag(p, 5.0, h);
    let blue = vec3f(0.080, 0.16, 0.194) + 0.067 * h + 0.035 * cloud(p * 18.0);
    c = mix(c, blue, mark);
    return finish(brush(w, c));
}
