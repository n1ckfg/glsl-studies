// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-construction-lib-13-clay-roof-tiles
// Mission clay roof | tapered cover shells over concave pans, seen at the open eave.
// Ported from construction/lib/13_clay_roof_tiles.glsl.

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
fn sat(a: f32) -> f32 { return clamp(a, 0.0, 1.0); }
fn sq(a: f32) -> f32 { return a * a; }
fn mask(d: f32, aa: f32) -> f32 { return 1.0 - smoothstep(-aa, aa, d); }
fn grade(col: vec3f, uv: vec2f, fc: vec2f) -> vec3f {
    return clamp(col * (1.0 - 0.12 * smoothstep(0.16, 0.9, length(uv))) + 0.009 * (rnd(fc) - 0.5), vec3f(0.0), vec3f(1.0));
}

fn fired(p: vec2f, seed: f32, light: f32) -> vec3f {
    let k = p + seed * 27.0;
    let kiln = fb(k * 2.9);
    let sand = noiseAt(k * 145.0);
    let ash = fb(k * vec2f(6.0, 2.1)) + 0.23 * fb(k * 36.0);
    var clay = mix(vec3f(0.52, 0.225, 0.115), vec3f(0.87, 0.475, 0.255), 0.52 * seed + 0.48 * kiln);
    clay = mix(clay, vec3f(0.52, 0.343, 0.25), 0.72 * smoothstep(0.64, 0.87, ash));
    clay = clay + 0.10 * (sand - 0.5) + 0.085 * (fb(k * 31.0) - 0.5);
    return clay * light;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU fragment y is top-down; GLSL gl_FragCoord is bottom-up.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let zoom = select(1.0, 0.4, u.cam_mode == 1);
    let v = (fc - 0.5 * u.res) / max(1.0, min(u.res.x, u.res.y)) * zoom;
    var p = rot(-0.16) * v * 3.5;
    p = vec2f(p.x, p.y * 1.37);
    p = p / max(0.71, 1.0 - 0.095 * p.y);
    let bottom = -1.58;
    let aa = max(length(fwidth(p)) * 0.58, 0.0005);
    // Eave board and limewashed wall are visible below open barrel mouths.
    var col = vec3f(0.71, 0.636, 0.51) * (0.83 + 0.19 * fb(p * 5.0));
    col = col * (0.68 + 0.32 * smoothstep(0.10, 0.53, bottom - p.y));
    if (p.y > bottom - 0.19) { col = vec3f(0.245, 0.181, 0.127) * (0.71 + 0.44 * fb(p * vec2f(4.0, 57.0))); }
    let x = fract(p.x + 0.5) - 0.5;
    let column = floor(p.x + 0.5);
    let row = floor((p.y - bottom) / 0.85);
    let panX = fract(p.x) - 0.5;
    let panLap = p.y - bottom - 0.13 - 0.12 * panX * panX + 0.030 * (rnd(vec2f(floor(p.x), 11.0)) - 0.5);
    let py = panLap - 0.85 * floor(panLap / 0.85);
    let panSeed = rnd(vec2f(floor(p.x), floor(panLap / 0.85)));
    let panDepth = sq(min(abs(x) - 0.50, 0.0) * 2.0);
    let panFront = bottom - 0.075 + 0.15 * panDepth;
    let panLight = 0.74 + 0.34 * sin((abs(x) - 0.5) * 4.0) + 0.22 * (0.5 - x) - 0.18 * panDepth;
    var pan = fired(p, panSeed, panLight) * (0.72 + 0.28 * smoothstep(0.0, 0.09, py));
    pan = pan + vec3f(0.047, 0.026, 0.014) * exp(-sq((py - 0.018) / 0.012));
    col = mix(col, pan, mask(panFront - p.y, aa));
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        let course = max(-1.0, row) + f32(j);
        if (course < 0.0) { continue; }
        let seed = rnd(vec2f(column, course));
        let start = bottom + course * 0.85 + 0.043 * (seed - 0.5);
        let y = p.y - start;
        // Offset the front by the projected height of the outer and inner half-ellipses.
        let width = mix(0.344, 0.276, sat(y / 0.99));
        let t = x / width;
        let z = sqrt(max(0.0, 1.0 - t * t));
        let profile = 0.28 * z;
        let edgeY = y - profile;
        let shell = max(abs(x) - width, -edgeY);
        let light = 0.60 + 0.61 * max(0.0, -0.72 * t + 0.58 * z);
        let innerW = max(0.01, width - 0.044);
        let ti = x / innerW;
        let inner = 0.226 * sqrt(max(0.0, 1.0 - ti * ti));
        let voidEdge = max(abs(x) - innerW, max(-y, y - inner));
        if (y < 1.23) {
            let front = max(abs(x) - width, max(-y, y - profile));
            let cut = fired(p, seed, 0.76) + vec3f(0.048, 0.008, -0.003);
            if (course < 0.5) {
                col = mix(col, cut, mask(front, aa));
                let inShade = fired(p, seed, 0.24 + 0.24 * sq(sat((x / innerW + 1.0) * 0.5)));
                col = mix(col, inShade, mask(voidEdge, aa));
            } else {
                let annulus = mask(front, aa) * (1.0 - mask(voidEdge, aa));
                col = col * (1.0 - 0.29 * exp(-sq((y - inner + 0.015) / 0.055)) * mask(abs(x) - innerW, aa));
                col = mix(col, cut, annulus);
            }
            var cap = fired(p, seed, light);
            cap = cap + vec3f(0.084, 0.057, 0.033) * exp(-abs(edgeY - 0.017) * 65.0);
            cap = cap * (0.83 + 0.17 * smoothstep(0.01, 0.08, abs(abs(t) - 1.0)));
            col = mix(col, cap, mask(shell, aa));
        }
    }
    return finishColor(grade(col, v, fc));
}
