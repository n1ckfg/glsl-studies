// Graphite catching on paper tooth
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-print-lib-09-graphite-catching-on-paper-tooth
// Ported from print/lib/09_graphite_catching_on_paper_tooth.glsl.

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

fn glslMod(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }

fn pencilPass(q: vec2f, tilt: f32, spacing: f32, pressure: f32, seed: f32) -> f32 {
    let v = rotate(tilt) * q;
    let row = floor(v.y / spacing);
    let wobble = 0.24 * sin(v.x * (9.0 + glslMod(row, 13.0)) + 0.54 * row)
               + 0.21 * noise2(vec2f(v.x * 22.0, row + seed));
    let lane = abs(fract(v.y / spacing + wobble) - 0.5);
    let load = noise2(vec2f(v.x * 9.0, row + seed));
    return (1.0 - smoothstep(0.08, 0.45, lane)) * (0.28 + 0.72 * load) * pressure;
}

fn pencil(p: vec2f, c: vec3f) -> vec3f {
    let q = rotate(0.52) * (p - vec2f(0.10, -0.23));
    let t = q.x;
    let width = 0.033 * clamp(t / 0.136, 0.0, 1.0);
    let d = max(abs(q.y) - width, -t);
    let shadow = max(abs(q.y + 0.014) - width, -t + 0.008);
    var col = c * (0.57 + 0.43 * smoothstep(-0.004, 0.021, shadow));
    let angle = asin(clamp(q.y / max(width, 0.0001), -0.998, 0.998));
    let facet = floor((angle + 0.27) / 1.0472) * 1.0472 + 0.25;
    let wood = cloud(q * vec2f(20.0, 495.0));
    let lead = step(t, 0.031 + 0.003 * sin(angle * 5.0));
    let tip = mix(vec3f(0.64, 0.43, 0.264) + 0.19 * wood,
                  vec3f(0.155, 0.162, 0.17) + 0.07 * cos(angle - 0.55), lead);
    var paint = vec3f(0.12, 0.235, 0.235) * (0.83 + 0.37 * cos(facet - 0.63)) + 0.026 * wood;
    let gloss = exp(-square((angle - 0.49) / 0.089));
    paint = paint + 0.13 * gloss;
    let shaved = 0.132 + 0.010 * cos(3.0 * angle + 0.7);
    let mat = mix(tip * (0.77 + 0.24 * cos(angle - 0.63)), paint, step(shaved, t));
    return mix(col, mat, inside(d));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let w = coord(frag_coord);
    let q = rotate(-0.20) * (w - vec2f(-0.135, 0.035));
    let height = q.y;
    let width = 0.237 - 0.098 * smoothstep(-0.095, 0.164, height);
    let form = vec2f((q.x - 0.018 * sin(13.0 * height)) / width, (height + 0.012) / 0.302);
    let d = length(form) - 1.0;
    let tooth = pulpHeight(w);
    let z = sqrt(max(0.0, 1.0 - dot(form, form)));
    let normal = normalize(vec3f(form, z)
                 + vec3f(0.043 * sin(q.y * 36.0), 0.035 * cos(q.x * 24.0), 0.024));
    let illumination = dot(normal, normalize(vec3f(-0.75, 0.59, 0.61)));
    let tone = clamp(0.64 - 0.64 * illumination + 0.075 * cloud(q * 25.0), 0.04, 1.0);
    let warped = q + vec2f(0.017 * sin(q.y * 13.0) + 0.007 * cloud(q * 19.0),
                           0.051 * form.x * form.x + 0.012 * sin(q.x * 13.0));
    let marks = pencilPass(warped, -0.69, 0.008, tone, 7.0)
              + pencilPass(warped, 0.92, 0.007, smoothstep(0.35, 0.85, tone) * 0.93, 19.0)
              + pencilPass(warped, -0.22, 0.004, smoothstep(0.56, 1.0, tone), 71.0);
    let pickup = smoothstep(0.26 - 0.16 * tone, 0.67 - 0.13 * tone, tooth + 0.095 * marks);
    let graphite = 1.0 - exp(-(tone * 0.74 + marks * 2.6) * pickup);
    let outline = exp(-abs(d + 0.002 * noise2(q * 212.0)) * (47.0 + 47.0 * tooth))
                * (0.40 + 0.45 * tooth);
    let stalkX = q.x - 0.006 - 0.48 * (height - 0.278) - 1.5 * square(height - 0.278);
    let stalk = max(abs(stalkX) - (0.006 + 0.004 * noise2(q * 93.0)), abs(height - 0.309) - 0.049);
    let shade = exp(-square((q.y + 0.31 + 0.070 * q.x) / 0.029) - square((q.x - 0.13) / 0.245));
    var deposit = max(inside(d) * graphite,
                      max(outline, inside(stalk) * (0.28 + 0.48 * tooth
                      + 0.23 * smoothstep(-0.006, 0.004, stalkX))));
    deposit = max(deposit, shade * (0.19 + 0.66 * pencilPass(q, 0.19, 0.005, 1.0, 43.0)) * tooth);
    var c = stock(w, vec3f(0.935, 0.91, 0.847), 0.86);
    c = mix(c, vec3f(0.123, 0.128, 0.129) + 0.063 * tooth, deposit);
    return finish(pencil(w, c));
}
