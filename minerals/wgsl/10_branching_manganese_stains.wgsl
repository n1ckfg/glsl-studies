// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-10-branching-manganese-stains
// Branching manganese stains
// Ported from minerals/lib/10_branching_manganese_stains.glsl. The GLSL study only
// used uResolution; the standard Uniforms block adds grayscale/macro modes.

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

fn hash2(cell: vec2f) -> f32 {
    let v = vec2u(vec2i(floor(cell)));
    var n: u32 = (v.x * 1597334677u) ^ (v.y * 3812015801u);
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
    return 0.52 * noise2(p) + 0.27 * noise2(p * 2.13 + 5.0) + 0.14 * noise2(p * 4.37 - 9.0) + 0.07 * noise2(p * 9.17);
}
fn rot(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }

fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let ab = b - a;
    return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}
fn cover(distanceToEdge: f32) -> f32 {
    let aa = max(fwidth(distanceToEdge) * 0.65, 0.0001);
    return 1.0 - smoothstep(-aa, aa, distanceToEdge);
}
fn frame(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res.xy) / min(u.res.y, u.res.x * 0.9);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

struct Front {
    pos: vec2f,
    axis: vec2f,
    len: f32,
    width: f32,
    seed: f32,
    depth: i32,
};
fn deposit(p: vec2f, base: vec2f, angle: f32, scale: f32, seed: f32) -> f32 {
    var stack: array<Front, 20>;
    var count: i32 = 1;
    stack[0] = Front(base, vec2f(cos(angle), sin(angle)), 0.23 * scale, 0.014 * scale, seed, 0);
    var best = 3.0;
    for (var it: i32 = 0; it < 760; it = it + 1) {
        if (count <= 0) { break; }
        count = count - 1;
        let f = stack[count];
        if (distance(p, f.pos) > f.len * 4.90 + 0.012) { continue; }
        let perp = vec2f(-f.axis.y, f.axis.x);
        let n = hash2(vec2f(f.seed, 12.0));
        let r = hash2(vec2f(f.seed, 27.0));
        let z = hash2(vec2f(f.seed, 8.0));
        let elbow = f.pos + f.len * (f.axis * (0.36 + 0.18 * z) + perp * (n - 0.5) * 0.32);
        let tip = f.pos + f.len * (f.axis + perp * (r - 0.5) * 0.55);
        let d = min(segment(p, f.pos, elbow) - f.width, segment(p, elbow, tip) - f.width * 0.79);
        best = min(best, d);
        if (f.depth >= 10 || f.len < 0.0045) { continue; }
        let side = select(-1.0, 1.0, r > 0.5);
        stack[count] = Front(elbow, rot(side * (0.53 + 0.64 * n)) * f.axis, f.len * (0.54 + 0.16 * r), f.width * 0.61, f.seed * 2.0 + 3.0, f.depth + 1);
        count = count + 1;
        stack[count] = Front(tip, rot((z - 0.49) * 1.10) * f.axis, f.len * (0.67 + 0.10 * r), f.width * 0.77, f.seed * 2.0 + 4.0, f.depth + 1);
        count = count + 1;
        if (f.depth < 4 && n > 0.31) {
            stack[count] = Front(mix(elbow, tip, 0.62), rot(-side * (0.53 + 0.41 * z)) * f.axis, f.len * (0.42 + 0.18 * r), f.width * 0.57, f.seed * 3.0 + 6.0, f.depth + 1);
            count = count + 1;
        }
    }
    return best;
}
fn outline(q: vec2f) -> f32 {
    let d = max(abs(q.y) - 0.82, max(abs(q.x) - 1.26,
          max(dot(q, normalize(vec2f(0.68, 1.0))) - 1.03, dot(q, normalize(vec2f(-0.78, -1.0))) - 1.13)));
    return d + 0.045 * (cloud(q * 8.0) - 0.5) + 0.015 * (noise2(q * 62.0) - 0.5);
}
fn fracture(q: vec2f) -> f32 {
    return q.y + 0.12 + 0.19 * q.x + 0.108 * sin(q.x * 3.2) + 0.027 * (cloud(q * 18.0) - 0.5);
}
fn relief(q: vec2f) -> f32 {
    let grain = cloud(q * 29.0);
    return 0.012 * grain + 0.012 * cloud(q * vec2f(4.0, 31.0)) -
        0.006 * exp(-abs(fracture(q)) * 210.0) - 0.004 * smoothstep(0.78, 0.92, noise2(q * 111.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = frame(frag_coord);
    var q = rot(-0.27) * (p - vec2f(-0.07, 0.035));
    q = vec2f(q.x, q.y / 0.88);
    let top = outline(q);
    let thick = 0.145 + 0.025 * sin(q.x * 7.0);
    let lower = q + vec2f(0.020, thick);
    let bottom = outline(lower);
    let shadow = outline(q + vec2f(0.036, thick + 0.077));
    var bg = vec3f(0.158, 0.157, 0.143) * (0.94 + 0.10 * cloud(p * 8.0));
    bg = bg * (0.55 + 0.45 * smoothstep(-0.09, 0.09, shadow));
    let fraction = clamp(top / (abs(top) + abs(bottom) + 0.001), 0.0, 1.0);
    let bed = cloud(vec2f(q.x * 5.3, fraction * 15.0 + 0.65 * sin(q.x * 11.0)));
    var side = mix(vec3f(0.39, 0.32, 0.22), vec3f(0.67, 0.58, 0.43), bed);
    side = side * (0.82 + 0.15 * noise2(q * 190.0));
    var color = mix(bg, side, cover(bottom));
    if (top < 0.006) {
        let w = q + 0.018 * vec2f(cloud(q * 35.0) - 0.5, cloud(q * 24.0 + 81.0) - 0.5);
        var oxide = 4.0;
        for (var i: i32 = 0; i < 12; i = i + 1) {
            let k = f32(i);
            let x = -1.23 + 0.216 * k + 0.06 * sin(5.2 * k);
            let y = -0.12 - 0.19 * x - 0.108 * sin(3.2 * x);
            let spread = select(0.34 + 0.55 * hash2(vec2f(11.0, k)), 1.13, i == 6);
            let direct = select(1.0, -1.0, (i % 4 == 0) || (i == 7)) * (0.49 + 1.77 * hash2(vec2f(k, 52.0)));
            oxide = min(oxide, deposit(w, vec2f(x, y), direct, spread, 11.0 + 33.0 * k));
        }
        let f = fracture(q);
        let joint = abs(f + 0.006 * (noise2(q * 68.0) - 0.5)) - 0.0023 - 0.003 * cloud(q * 28.0);
        oxide = min(oxide, joint + 0.008 * smoothstep(0.43, 0.66, cloud(q * 5.0)));
        let ix = floor((q.x + 1.6) * 10.0);
        let bx = ix * 0.1 - 1.55;
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            let xx = bx + f32(j) * 0.10;
            let by = -0.12 - 0.19 * xx - 0.108 * sin(3.2 * xx);
            let key = ix + f32(j) + 42.0;
            oxide = min(oxide, deposit(w, vec2f(xx, by), 0.70 + 4.75 * hash2(vec2f(key, 6.0)), 0.15 + 0.17 * hash2(vec2f(9.0, key)), key + 115.0));
        }
        let sand = cloud(q * 4.0 + 0.81 * cloud(q * 11.0));
        let ochre = exp(-3.6 * abs(f + 0.10)) * cloud(q * 9.0);
        var rock = mix(vec3f(0.74, 0.675, 0.55), vec3f(0.92, 0.88, 0.76), sand);
        rock = mix(rock, vec3f(0.69, 0.48, 0.26), 0.32 * ochre);
        let eps = 0.002;
        let base = relief(q);
        let slope = vec2f(relief(q + vec2f(eps, 0.0)) - base, relief(q + vec2f(0.0, eps)) - base) / eps;
        rock = rock * (0.97 + 0.12 * dot(normalize(vec3f(-slope, 1.0)), normalize(vec3f(-0.8, 0.67, 0.39))));
        rock = rock - vec3f(0.19, 0.15, 0.095) * exp(-abs(f) * 162.0);
        let grains = noise2(q * 230.0);
        oxide = oxide + (grains - 0.48) * 0.006 + 0.005 * (cloud(q * 69.0) - 0.5);
        let stain = mix(vec3f(0.098, 0.087, 0.072), vec3f(0.29, 0.204, 0.13), smoothstep(0.38, 0.80, sand) * 0.55);
        rock = mix(rock, vec3f(0.45, 0.30, 0.16), 0.29 * exp(-abs(oxide) * 100.0));
        rock = mix(rock, stain, cover(oxide) * (0.85 + 0.14 * grains));
        color = mix(color, rock, cover(top));
    }
    return finish(color);
}
