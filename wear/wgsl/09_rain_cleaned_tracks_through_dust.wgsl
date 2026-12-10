// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-09-rain-cleaned-tracks-through-dust
// Rain on a dusty window, with merged drainage paths, dragged silt and refracting drops.
// Ported from wear/lib/09_rain_cleaned_tracks_through_dust.glsl. The GLSL study only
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

fn sceneCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / max(1.0, min(u.res.x, u.res.y));
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn hash(p: vec2f) -> f32 {
    let cell = vec2u(vec2i(floor(p)));
    var h: u32 = ((cell.x + 731u) * 15485863u) ^ ((cell.y + 1871u) * 32452843u);
    h = (h ^ (h >> 13u)) * 49979687u;
    h = (h ^ (h >> 16u)) * 67867967u;
    return f32((h ^ (h >> 11u)) >> 8u) / 16777216.0;
}

fn noise(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2f(1.0, 0.0)), f.x),
               mix(hash(i + vec2f(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

fn fbm(p: vec2f) -> f32 {
    let m = mat2x2f(1.73, 1.12, -1.12, 1.73);
    let a = m * p + 11.0;
    let b = m * a + 7.0;
    return 0.53 * noise(p) + 0.265 * noise(a) + 0.135 * noise(b) + 0.07 * noise(m * b);
}

fn inside(d: f32) -> f32 {
    let w = max(fwidth(d) * 0.65, 0.00001);
    return 1.0 - smoothstep(-w, w, d);
}

fn sq(x: f32) -> f32 { return x * x; }

fn gauss(x: f32) -> f32 { return exp(-sq(x)); }

fn courtyard(p: vec2f) -> vec3f {
    let horizon = smoothstep(-0.4, 0.76, p.y + 0.18 * p.x);
    var backdrop = mix(vec3f(0.08, 0.135, 0.16), vec3f(0.39, 0.53, 0.55), horizon);
    let block = 1.0 - smoothstep(-0.08, 0.09, p.y - 0.30 + 0.18 * p.x);
    backdrop = mix(backdrop, vec3f(0.15, 0.225, 0.235), block * 0.79);
    let mullion = gauss((p.x + 0.77 + 0.18 * p.y) / 0.05) + gauss((p.x - 0.87 + 0.18 * p.y) / 0.074);
    backdrop = backdrop * (1.0 - 0.34 * min(1.0, mullion));
    for (var i: i32 = 0; i < 7; i = i + 1) {
        let id = vec2f(f32(i), 27.0);
        let c = vec2f(-1.7 + f32(i) * 0.57, 0.07 + 0.41 * (hash(id) - 0.5));
        let light = 1.0 - smoothstep(0.035, 0.13, length((p - c) * vec2f(0.82, 1.0)));
        backdrop = backdrop + vec3f(0.65, 0.35, 0.11) * light * (0.33 + 0.51 * hash(id + 4.0));
    }
    return backdrop;
}
fn channel(y: f32, center: f32, seed: f32) -> f32 {
    return center + 0.055 * sin(3.3 * y + seed) + 0.025 * sin(7.7 * y + 0.4 * seed) + 0.018 * sin(12.2 * y + seed);
}
fn study(p: vec2f) -> vec3f {
    let coarse = fbm(p * 8.0);
    let grit = noise(p * 330.0);
    let haze = fbm(p * vec2f(3.3, 1.4));
    let clumps = smoothstep(0.56, 0.79, noise(p * 118.0)) * (0.22 + 0.78 * coarse);
    var dust = mix(vec3f(0.38, 0.32, 0.24), vec3f(0.74, 0.66, 0.51), 0.42 * coarse + 0.36 * haze + 0.22 * grit);
    dust = dust + 0.067 * (clumps - 0.19);
    let behind = courtyard(p);
    dust = mix(dust, behind, 0.14 + 0.14 * (1.0 - haze));
    var clear = 0.0;
    var sediment = 0.0;
    var wetEdge = 0.0;
    var closestDrop = 10.0;
    var dropVec = vec2f(4.0);
    for (var i: i32 = -2; i <= 2; i = i + 1) {
        let irow = floor(p.x / 0.42 + 0.5) + f32(i);
        let id = vec2f(irow, 41.0);
        let seed = 6.28 * hash(id);
        let center = irow * 0.42 + 0.19 * (hash(id + 3.0) - 0.5);
        let bottom = -1.74 + 2.37 * hash(id + 6.0);
        let junction = 0.10 + 0.70 * (hash(id + 11.0) - 0.5);
        let y = max(p.y, bottom);
        let line = channel(y, center, seed);
        let branch = (0.11 + 0.22 * hash(id + 31.0)) * select(-1.0, 1.0, hash(id + 2.0) > 0.48);
        let fork = line + branch * smoothstep(junction - 0.02, junction + 0.72, y);
        let tributary = step(0.30, hash(id + 26.0));
        let trunk = 0.022 + 0.030 * hash(id + 18.0) +
            0.021 * tributary * (1.0 - smoothstep(junction - 0.1, junction + 0.1, y));
        let width = trunk * (0.88 + 0.19 * noise(vec2f(y * 9.0, seed)));
        let branchWidth = width * (0.19 + 0.40 * hash(id + 33.0));
        var d = abs(p.x - line) - width;
        if (tributary > 0.5) { d = min(d, abs(p.x - fork) - branchWidth); }
        let cap = smoothstep(bottom - 0.015, bottom + 0.046, p.y);
        d = d + 0.005 * (coarse - 0.5) + 0.003 * (grit - 0.5);
        clear = max(clear, cap * (1.0 - smoothstep(-0.005, 0.005, d)));
        sediment = max(sediment, cap * gauss((d - 0.009) / 0.008) * (0.23 + 0.67 * coarse));
        wetEdge = max(wetEdge, cap * gauss((d + 0.008) / 0.005) * 0.67);
        var dv = (p - vec2f(channel(bottom, center, seed), bottom)) / vec2f(width * 1.26, width * 1.80);
        dv = vec2f(dv.x * (1.0 - 0.20 * clamp(-dv.y, -1.0, 1.0)), dv.y);
        if (length(dv) < closestDrop) {
            closestDrop = length(dv);
            dropVec = dv;
        }
    }
    var col = mix(dust, behind + 0.025 * (grit - 0.5), clear * 0.96);
    col = mix(col, dust * (0.55 + 0.43 * clumps), sediment * 0.91 * (1.0 - clear));
    let cell = floor(p * 12.0);
    var f = fract(p * 12.0) - 0.5;
    f = f - 0.55 * (vec2f(hash(cell + 3.0), hash(cell + 9.0)) - 0.5);
    let bead = length(f) / (0.024 + 0.16 * sq(hash(cell + 20.0)));
    let pinned = (1.0 - smoothstep(0.76, 1.08, bead)) * smoothstep(0.64, 0.85, hash(cell + 11.0)) * (1.0 - clear);
    col = mix(col, behind * 0.88 + vec3f(0.26) * gauss(length(f - vec2f(-0.026, 0.037)) / 0.041), pinned * 0.79);
    col = col + wetEdge * vec3f(0.055, 0.067, 0.062);
    let r = closestDrop;
    var lens = courtyard(p - dropVec * 0.20) * (0.60 + 0.32 * max(0.0, -dropVec.y));
    lens = lens + vec3f(0.70, 0.81, 0.83) * gauss(length((dropVec - vec2f(-0.30, 0.36)) * vec2f(0.75, 1.25)) / 0.20);
    lens = lens + vec3f(0.22, 0.32, 0.35) * gauss((r - 0.86) / 0.08) * (0.5 + 0.5 * clamp(-dropVec.y, -1.0, 1.0));
    return mix(col, lens, inside(r - 1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let position = sceneCoord(frag_coord);
    return finish(clamp(study(position), vec3f(0.0), vec3f(1.0)));
}
