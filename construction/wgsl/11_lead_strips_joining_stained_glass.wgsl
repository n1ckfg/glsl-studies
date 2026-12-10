// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-construction-lib-11-lead-strips-joining-stained-glass
// Iris window | cut opalescent glass held by raised lead flanges and soldered nodes.
// Ported from construction/lib/11_lead_strips_joining_stained_glass.glsl.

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
fn grade(col: vec3f, uv: vec2f, fc: vec2f) -> vec3f {
    return clamp(col * (1.0 - 0.12 * smoothstep(0.16, 0.9, length(uv))) + 0.009 * (rnd(fc) - 0.5), vec3f(0.0), vec3f(1.0));
}

struct Pane { tint: vec3f, seam: f32, key: f32 };
// A pointed petal cut from two circular arcs. Later cuts replace the glass behind them.
fn lens(pane: ptr<function, Pane>, xy: vec2f, a: vec2f, b: vec2f, width: f32, tint: vec3f, key: f32) {
    let d = b - a;
    let len = length(d);
    let uu = d / len;
    let mid = xy - 0.5 * (a + b);
    let q = vec2f(dot(mid, uu), dot(mid, vec2f(-uu.y, uu.x)));
    let rad = (sq(0.5 * len) + sq(width)) / (2.0 * width);
    let edge = length(vec2f(q.x, abs(q.y) + rad - width)) - rad;
    if (edge < 0.0) {
        *pane = Pane(tint, -edge, key);
    } else {
        (*pane).seam = min((*pane).seam, edge);
    }
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU fragment y is top-down; GLSL gl_FragCoord is bottom-up.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let zoom = select(1.0, 0.4, u.cam_mode == 1);
    let v = (fc - 0.5 * u.res) / max(1.0, min(u.res.x, u.res.y)) * zoom;
    let p = v * 1.85;
    let aa = max(0.0004, fwidth(p.y) * 0.75);
    let border = abs(p.x);
    let line1 = p.y + 0.24 * p.x + 0.20 * sin(p.x * 4.0);
    let line2 = p.y - 0.44 + 0.13 * cos(3.8 * p.x);
    let base = mix(vec3f(0.49, 0.72, 0.68), vec3f(0.79, 0.86, 0.69), smoothstep(-0.4, 0.8, p.y));
    var g = Pane(base, min(abs(line1), abs(line2)), floor(line1) * 17.0 + floor(line2) * 4.0);
    let paneX = floor((p.x + 0.2) / 0.47);
    g.seam = min(g.seam, 0.47 * min(fract((p.x + 0.2) / 0.47), 1.0 - fract((p.x + 0.2) / 0.47)));
    g.key = g.key + paneX * 5.0;
    // Blades and slender stems cross the field in front of the distant water.
    lens(&g, p, vec2f(-0.34, -1.5), vec2f(0.01, 0.22), 0.062, vec3f(0.28, 0.52, 0.28), 8.0);
    lens(&g, p, vec2f(-0.31, -1.26), vec2f(-0.78, -0.14), 0.09, vec3f(0.24, 0.49, 0.34), 2.0);
    lens(&g, p, vec2f(-0.27, -1.3), vec2f(0.64, -0.04), 0.135, vec3f(0.28, 0.56, 0.35), 13.0);
    lens(&g, p, vec2f(-0.31, -1.26), vec2f(0.39, -0.27), 0.07, vec3f(0.46, 0.65, 0.34), 12.0);
    let root = vec2f(0.018, 0.20);
    lens(&g, p, root, vec2f(-0.52, 0.62), 0.125, vec3f(0.45, 0.38, 0.70), 22.0);
    lens(&g, p, root, vec2f(-0.16, 0.84), 0.132, vec3f(0.54, 0.47, 0.77), 35.0);
    lens(&g, p, root, vec2f(0.25, 0.78), 0.146, vec3f(0.39, 0.34, 0.67), 41.0);
    lens(&g, p, root, vec2f(0.62, 0.49), 0.142, vec3f(0.48, 0.41, 0.73), 55.0);
    lens(&g, p, root, vec2f(-0.46, -0.13), 0.152, vec3f(0.30, 0.28, 0.60), 71.0);
    lens(&g, p, root, vec2f(0.37, -0.24), 0.174, vec3f(0.33, 0.30, 0.67), 84.0);
    lens(&g, p, root, vec2f(0.25, -0.02), 0.038, vec3f(0.99, 0.66, 0.19), 97.0);
    lens(&g, p, root, vec2f(-0.25, 0.02), 0.029, vec3f(0.98, 0.72, 0.30), 99.0);
    if (border > 0.87) {
        g.tint = select(vec3f(0.28, 0.46, 0.47), vec3f(0.87, 0.61, 0.27), border < 0.925);
        g.key = 9.0 + floor(p.y / 0.31);
        g.seam = min(min(abs(border - 0.87), abs(border - 0.925)), 0.31 * min(fract(p.y / 0.31), 1.0 - fract(p.y / 0.31)));
    } else {
        g.seam = min(g.seam, 0.87 - border);
    }
    let wave = rot(0.6 * sin(g.key)) * p;
    let roll = fb(wave * vec2f(6.0, 19.0) + g.key);
    let streak = fb(vec2f(wave.x * 25.0 + 4.0 * roll, wave.y * 2.0) + g.key);
    var transmitted = 0.84 + 0.19 * fb(3.0 * p + 3.0 * roll) + 0.19 * (roll - 0.45);
    let sunSpot = exp(-dot(p - vec2f(-0.49, 0.49), p - vec2f(-0.49, 0.49)) * 2.6);
    let caustic = pow(sat(1.0 - abs(roll - 0.54) * 9.0), 5.0);
    transmitted = transmitted + 0.13 * sunSpot + 0.037 * caustic * sunSpot;
    var glass = mix(g.tint, vec3f(0.93, 0.90, 0.74), 0.27 * smoothstep(0.45, 0.80, streak)) * transmitted;
    // Fired grisaille feathering follows the direction of the iris falls.
    if (g.key == 71.0 || g.key == 84.0) {
        let leaf = p - root;
        let signX = sign(leaf.x);
        let veins = sin(41.0 * atan2(leaf.y, abs(leaf.x) + 0.001) + signX * 2.5 * length(leaf));
        glass = glass * (1.0 - 0.145 * smoothstep(0.56, 0.99, veins) * smoothstep(0.08, 0.31, length(leaf)));
    }
    glass = glass * (1.0 - 0.22 * exp(-g.seam * 52.0));
    let bub = fract(p * 41.0) - 0.5;
    let bubble = length(bub * vec2f(1.0, 2.3));
    glass = glass + 0.09 * step(0.91, rnd(floor(p * 41.0))) * exp(-sq((bubble - 0.17) / 0.055));
    // A narrow high side and a dark return give the came its rolled face.
    let seam = g.seam + 0.0011 * (noiseAt(p * 115.0) - 0.5);
    let slope = vec2f(dpdx(seam), -dpdy(seam)) / max(aa, 0.0003);
    var solder = exp(-sq(length(p - root) / 0.045));
    solder = solder + exp(-sq(length(p - vec2f(-0.52, 0.62)) / 0.021)) + exp(-sq(length(p - vec2f(0.62, 0.49)) / 0.023));
    solder = solder + exp(-sq(length(p - vec2f(-0.46, -0.13)) / 0.022)) + exp(-sq(length(p - vec2f(0.37, -0.24)) / 0.022));
    var metal = vec3f(0.115, 0.128, 0.132) + 0.058 * noiseAt(p * 103.0) + 0.10 * solder;
    metal = metal + 0.19 * exp(-sq((seam - 0.006) / 0.0035)) * sat(0.5 + 0.4 * dot(slope, vec2f(-0.7, 0.7)));
    let bead = length((p - root) * vec2f(0.86, 1.0));
    let solderMetal = vec3f(0.19, 0.207, 0.212) + 0.065 * noiseAt(p * 172.0)
                    + 0.26 * exp(-sq(length(p - root - vec2f(-0.007, 0.009)) / 0.008));
    var col = mix(metal, glass, smoothstep(0.0115 - aa, 0.0115 + aa, seam));
    col = mix(col, solderMetal, 1.0 - smoothstep(0.019 - aa, 0.019 + aa, bead));
    return finishColor(grade(col, v, fc));
}
