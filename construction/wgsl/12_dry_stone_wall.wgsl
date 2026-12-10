// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-construction-lib-12-dry-stone-wall
// Field wall | irregular limestone flags, tight bearing beds and tilted coping stones.
// Ported from construction/lib/12_dry_stone_wall.glsl.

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

fn finishColor(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

fn rnd(id: vec2f) -> f32 {
    let p = vec2u(vec2i(floor(id)));
    var v: u32 = (p.x * 1597334677u) ^ (p.y * 3812015801u) ^ 1013904223u;
    v = (v ^ (v >> 16u)) * 2246822519u;
    return f32(v ^ (v >> 13u)) * (1.0 / 4294967296.0);
}
fn noiseAt(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(rnd(i), rnd(i + vec2f(1.0, 0.0)), f.x),
               mix(rnd(i + vec2f(0.0, 1.0)), rnd(i + 1.0), f.x), f.y);
}
fn fb(p: vec2f) -> f32 {
    let m = mat2x2f(1.74, 1.01, -1.01, 1.74);
    return 0.55 * noiseAt(p) + 0.27 * noiseAt(m * p + 11.0) + 0.13 * noiseAt(m * m * p - 7.0)
         + 0.05 * noiseAt(m * m * m * p + 29.0);
}
fn rot(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}
fn mask(d: f32, aa: f32) -> f32 { return 1.0 - smoothstep(-aa, aa, d); }
fn box(p: vec2f, b: vec2f, r: f32) -> f32 {
    let q = abs(p) - b + r;
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - r;
}
fn grade(col: vec3f, uv: vec2f, fc: vec2f) -> vec3f {
    return clamp(col * (1.0 - 0.12 * smoothstep(0.16, 0.9, length(uv))) + 0.009 * (rnd(fc) - 0.5), vec3f(0.0), vec3f(1.0));
}

fn bed(x: f32, row: f32) -> f32 {
    return row * 0.49 + 0.073 * (noiseAt(vec2f(x * 1.8, row * 5.0)) - 0.5) + 0.066 * sin(x * 1.86 + row * 0.71);
}
fn joint(col: f32, row: f32) -> f32 {
    return col - 0.5 * (row - 2.0 * floor(row / 2.0)) + 0.39 * (rnd(vec2f(col, row)) - 0.5);
}
struct Stone { q: vec2f, size: vec2f, h: f32 };
fn edge(s: Stone, delta: vec2f) -> f32 {
    let q = s.q + delta;
    // Four chipped corners create an irregular polygon with long flat bearing faces.
    let r = 0.024 + 0.048 * s.h;
    var d = -box(q, s.size, r);
    let corner = sign(q);
    let chip = 0.04 + 0.13 * fract(s.h * 7.0 + dot(corner, vec2f(0.23, 0.31)));
    d = min(d, (s.size.x - abs(q.x)) * 0.65 + (s.size.y - abs(q.y)) - 0.63 * chip);
    return d + 0.013 * (noiseAt(q * 17.0 + s.h * 19.0) - 0.5);
}
fn surface(p: vec2f, s: Stone) -> f32 {
    let k = p + s.h * 26.0;
    let relief = fb(k * vec2f(3.0, 4.6));
    let cleavage = abs(noiseAt(k * vec2f(3.5, 7.0)) - 0.5);
    return 0.046 * relief + 0.029 * cleavage + 0.018 * fb(k * vec2f(11.0, 26.0)) + 0.007 * noiseAt(k * 65.0);
}
fn heightAt(p: vec2f, s: Stone, stepDir: vec2f) -> f32 {
    return 0.074 * smoothstep(-0.009, 0.111 + 0.023 * s.h, edge(s, stepDir))
         + surface(p + stepDir, s) + 0.025 * abs(dot(s.q + stepDir, vec2f(0.54, 0.71)) + 0.41 * s.h);
}
fn limestone(p: vec2f, s: Stone, d: f32) -> vec3f {
    let eps = 0.0075;
    let n = normalize(vec3f(heightAt(p, s, vec2f(-eps, 0.0)) - heightAt(p, s, vec2f(eps, 0.0)),
                             heightAt(p, s, vec2f(0.0, -eps)) - heightAt(p, s, vec2f(0.0, eps)), 2.0 * eps));
    let k = p + s.h * 24.0;
    let grain = fb(k * 14.0);
    let fine = noiseAt(k * 131.0);
    var rock = mix(vec3f(0.405, 0.374, 0.302), vec3f(0.686, 0.644, 0.530),
                   0.42 * s.h + 0.35 * fb(k * 2.3) + 0.18 * grain);
    rock = rock + 0.15 * (grain - 0.5) + 0.094 * (fine - 0.5) + 0.076 * smoothstep(0.73, 0.87, noiseAt(k * 65.0));
    let seam = abs(noiseAt(k * vec2f(3.2, 14.0) + fb(k * 4.0)) - 0.43);
    rock = rock * (1.0 - 0.12 * exp(-seam * 65.0) * smoothstep(0.38, 0.63, grain));
    let colony = fb(k * 4.8) + 0.25 * fb(k * 28.0) + 0.095 * fine;
    rock = mix(rock, vec3f(0.65, 0.668, 0.496) * (0.84 + 0.26 * grain), 0.67 * smoothstep(0.78, 0.89, colony));
    rock = rock * (0.58 + 0.52 * max(0.0, dot(n, normalize(vec3f(-0.51, 0.71, 0.51)))));
    return rock * (0.74 + 0.26 * smoothstep(0.0, 0.054, d));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU fragment y is top-down; GLSL gl_FragCoord is bottom-up.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let zoom = select(1.0, 0.4, u.cam_mode == 1);
    let uv = (fc - 0.5 * u.res) / max(1.0, min(u.res.x, u.res.y)) * zoom;
    var p = rot(-0.047) * uv * 3.55;
    p = vec2f(p.x, p.y + 0.56);
    let aa = max(0.0004, length(fwidth(p)) * 0.51);
    let cope = bed(p.x, 3.0);
    let sky = mix(vec3f(0.53, 0.60, 0.44), vec3f(0.81, 0.832, 0.76), smoothstep(1.43, 2.13, p.y + 0.21 * sin(p.x * 1.12)));
    var col = sky + 0.11 * (fb(p * 2.0) - 0.5);
    if (p.y < cope + 0.04) {
        // Small recessed hearting and pins are visible through the widest interstices.
        var packingCell = p * vec2f(4.3, 12.2);
        packingCell = vec2f(packingCell.x + 0.43 * floor(packingCell.y), packingCell.y);
        let packing = fb(p * vec2f(8.0, 19.0));
        col = mix(vec3f(0.074, 0.076, 0.062), vec3f(0.315, 0.293, 0.221), smoothstep(0.28, 0.67, packing));
        let pin = fract(packingCell) - 0.5;
        let chip = -box(pin, vec2f(0.44, 0.37), 0.20);
        col = col + vec3f(0.097, 0.086, 0.056) * smoothstep(-0.035, 0.09, chip) * (0.58 + 0.45 * packing);
    }
    let approx = floor(p.y / 0.49);
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        let row = approx + f32(j);
        if (row >= 3.0) { continue; }
        let lo = bed(p.x, row);
        let hi = bed(p.x, row + 1.0);
        if (p.y < lo - 0.025 || p.y > hi + 0.025) { continue; }
        let c0 = floor(p.x + 0.5 * (row - 2.0 * floor(row / 2.0)));
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let c = c0 + f32(i);
            var l = joint(c, row);
            var r = joint(c + 1.0, row);
            var seed = rnd(vec2f(c, row) + 32.0);
            var y0 = lo;
            var y1 = hi;
            if (seed > 0.72) {
                let split = mix(lo, hi, 0.43) + 0.019 * sin(p.x * 5.0 + seed);
                if (p.y > split) { y0 = split; seed = fract(seed + 0.43); } else { y1 = split; }
            }
            let relative = (p.y - lo) / (hi - lo) - 0.5;
            // Adjacent blocks share each tilted joint.
            l = l + relative * 0.14 * (rnd(vec2f(c, row) + 71.0) - 0.5);
            r = r + relative * 0.14 * (rnd(vec2f(c + 1.0, row) + 71.0) - 0.5);
            let s = Stone(p - vec2f(0.5 * (r + l), 0.5 * (y0 + y1)),
                          vec2f(0.5 * (r - l) - 0.004, 0.5 * (y1 - y0) - 0.002), seed);
            let d = edge(s, vec2f(0.0));
            if (d > -aa) { col = mix(col, limestone(p, s, d), mask(-d, aa)); }
        }
    }
    let skew = p.x + 0.24 * p.y;
    let idx = floor(skew / 0.40);
    let h = rnd(vec2f(idx, 49.0));
    let top = 0.36 + 0.245 * h + 0.070 * sin(9.0 * p.x + h);
    let q = vec2f((skew - 0.40 * floor(skew / 0.40)) - 0.20, p.y - cope - 0.5 * top + 0.035);
    let s = Stone(q, vec2f(0.196, 0.5 * top + 0.035), h);
    let d = edge(s, vec2f(0.0));
    if (d > -aa) { col = mix(col, limestone(p, s, d) * 1.07, mask(-d, aa)); }
    return finishColor(grade(col, uv, fc));
}
