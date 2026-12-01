// Misregistered colour separations
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-print-lib-06-misregistered-colour-separations
// Ported from print/lib/06_misregistered_colour_separations.glsl.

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

fn board(p: vec2f) -> vec3f {
    let g = rotate(-0.07) * p;
    let grain = cloud(g * vec2f(3.5, 45.0));
    let annual = 0.5 + 0.5 * sin(g.y * 215.0 + 12.0 * grain);
    return mix(vec3f(0.234, 0.179, 0.135), vec3f(0.374, 0.287, 0.212),
               0.66 * grain + 0.34 * annual)
         + 0.03 * (noise2(g * vec2f(30.0, 640.0)) - 0.5);
}

fn square(x: f32) -> f32 { return x * x; }

fn dotScreen(p: vec2f, angle: f32, coverage: f32) -> f32 {
    let grid = rotate(angle) * p * 114.0;
    let radius = length(fract(grid) - 0.5);
    return 1.0 - smoothstep(-0.056, 0.056, radius - sqrt(max(coverage, 0.001)) * 0.643);
}

fn impression(p: vec2f, plate: i32) -> f32 {
    let q = rotate(0.18) * (p - vec2f(-0.105, 0.012)) / vec2f(1.02, 0.96);
    var r = length(q);
    let a = atan2(q.y, q.x + 1e-7);
    let irregular = 0.008 * sin(3.0 * a) + 0.004 * sin(7.0 * a)
                  + 0.0023 * (noise2(q * 192.0) - 0.5);
    r = r + irregular;
    let outer = inside(r - 0.307);
    let flesh = inside(r - 0.276);
    let spoke = a * 1.752 + 0.091 * sin(3.0 * a) + 0.035 * sin(r * 18.0 + 4.0 * a)
              + 0.03 * noise2(q * 136.0);
    let segment = abs(fract(spoke + 0.5) - 0.5) * r;
    let membrane = smoothstep(0.0013, 0.0087, segment) * smoothstep(0.016, 0.028, r);
    let polar = vec2f(r * 159.0, a * max(r, 0.035) * 194.0);
    let cells = noise2(vec2f(r * 126.0, sin(a) * 155.0 + cos(a) * 79.0));
    var juice = 0.43 * cells + 0.33 * noise2(polar * vec2f(0.53, 1.5)) + 0.24 * cloud(q * 34.0);
    var pulp = vec2f(r * 93.0, a * max(0.04, r) * 177.0);
    pulp = vec2f(pulp.x, pulp.y + 2.4 * noise2(q * 41.0));
    let sac = length((fract(pulp) - 0.5) * vec2f(0.78, 1.24));
    let shine = exp(-square((sac - 0.34) / 0.086));
    juice = clamp(juice - 0.38 * shine + 0.09 * cos(13.0 * a), 0.0, 1.0);
    let rind = outer * (1.0 - inside(r - 0.291));
    var density = 0.0;
    if (plate == 0) {
        density = 0.96 * outer * (0.25 + 0.75 * max(rind, membrane * flesh));
    } else if (plate == 1) {
        density = rind * 0.61 + flesh * membrane * (0.12 + 0.98 * juice + 0.19 * cos(4.0 * a + 8.0 * r));
    } else {
        density = 0.28 * rind + 0.29 * flesh * membrane * smoothstep(0.36, 0.78, juice)
                * (0.5 + 0.5 * cos(2.0 * a));
    }
    for (var j: i32 = 0; j < 2; j = j + 1) {
        let off = select(vec2f(0.282, -0.035), vec2f(0.224, 0.194), j == 0);
        let l = rotate(select(0.17, -0.67, j == 0)) * (p - off);
        let t = l.x / select(0.284, 0.354, j == 0) + 0.5;
        let width = sin(3.14159 * clamp(t, 0.0, 1.0)) * select(0.061, 0.078, j == 0);
        let mid = 0.023 * sin(3.14 * t);
        let d = max(abs(l.y - mid) - width, max(-t, t - 1.0) * 0.3);
        let vein = abs(fract(t * 12.0 - abs(l.y - mid) * 13.1) - 0.5);
        let relief = smoothstep(0.018, 0.15, vein) * smoothstep(0.0009, 0.0038, abs(l.y - mid));
        let leaf = select(select(0.14, 0.83, plate == 0), 0.80, plate == 2)
                 * (0.33 + 0.66 * relief) * (0.85 + 0.16 * select(0.0, 1.0, l.y > mid));
        density = max(density, inside(d) * leaf);
    }
    let tgt = length(abs(p) - vec2f(0.487, 0.329));
    let k = abs(abs(p) - vec2f(0.487, 0.329));
    let marks = inside(min(abs(tgt - 0.011) - 0.0009,
                      min(max(k.x - 0.00085, k.y - 0.018), max(k.y - 0.00085, k.x - 0.018))));
    let transfer = 0.84 + 0.15 * noise2(p * 269.0) - 0.17 * smoothstep(0.53, 0.77, pulpHeight(p));
    return max(marks, mix(clamp(density, 0.0, 1.0),
               dotScreen(p, f32(plate) * 0.54 + 0.12, density), 0.66)
               * step(0.002, density)) * transfer;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let w = coord(frag_coord);
    let p = rotate(0.083) * (w + vec2f(0.012, 0.01));
    let edge = max(abs(p.x) - 0.562, abs(p.y) - 0.383) + 0.002 * (noise2(p * 207.0) - 0.5);
    let base = board(w) * (0.52 + 0.48 * smoothstep(-0.002, 0.024, edge));
    var c = stock(p, vec3f(0.94, 0.91, 0.80), 0.48);
    let shift = 1.0 - clamp(u.open, -1.0, 1.0);
    c = c * exp(-impression(p - shift * vec2f(-0.009, 0.003), 0) * vec3f(0.065, 0.32, 2.30));
    c = c * exp(-impression(p - shift * vec2f(0.008, -0.004), 1) * vec3f(0.13, 2.5, 1.49));
    c = c * exp(-impression(p - shift * vec2f(0.003, 0.005), 2) * vec3f(2.74, 0.77, 0.67));
    return finish(mix(base, c, inside(edge)));
}
