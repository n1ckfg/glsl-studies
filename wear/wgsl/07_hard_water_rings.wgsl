// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-07-hard-water-rings
// Hard tap-water residues on midnight-blue glaze, from a pinned rim to inner crystal rafts.
// Ported from wear/lib/07_hard_water_rings.glsl. The GLSL study only used
// uResolution; the standard Uniforms block adds grayscale/macro modes.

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

fn rotate(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }

fn fbm(p: vec2f) -> f32 {
    let m = mat2x2f(1.73, 1.12, -1.12, 1.73);
    let a = m * p + 11.0;
    let b = m * a + 7.0;
    return 0.53 * noise(p) + 0.265 * noise(a) + 0.135 * noise(b) + 0.07 * noise(m * b);
}

fn pixel() -> f32 { return 2.0 / max(1.0, min(u.res.x, u.res.y)); }

fn sq(x: f32) -> f32 { return x * x; }

fn gauss(x: f32) -> f32 { return exp(-sq(x)); }

fn heightNormal(height: f32) -> vec3f {
    return normalize(vec3f(-dpdx(height), dpdy(height), pixel()));
}

fn studio(n: vec3f, rough: f32) -> vec3f {
    let r = reflect(vec3f(0.0, 0.0, -1.0), n);
    let strip = gauss((r.x + 0.48 * r.y + 0.32) / (0.08 + 0.42 * rough));
    let window_ = smoothstep(-0.18 - rough, 0.05 + rough, r.y + 0.43 * r.x);
    let warm = gauss((r.y + 0.2 * r.x + 0.40) / (0.12 + 0.26 * rough));
    return vec3f(0.14, 0.17, 0.21) + window_ * vec3f(0.52, 0.58, 0.64) + strip * vec3f(0.85, 0.91, 0.97) + warm * vec3f(0.57, 0.37, 0.19);
}

fn stain(q: vec2f, key: f32) -> f32 {
    let r = length(q);
    let aa = max(length(fwidth(q)), 0.001);
    if (r > 1.19) { return 0.0; }
    let a = atan2(q.y, q.x + 0.00001);
    let coarse = fbm(q * 4.0 + key);
    let fine = noise(q * 143.0 + key);
    let d = r - 1.0 + 0.12 * (coarse - 0.5) + 0.019 * cos(3.0 * a + key);
    let settled = 0.5 + 0.5 * cos(a - 2.17 + key);
    let width = 0.019 + 0.058 * settled;
    let border = gauss(d / (width + aa * 0.4)) * (0.40 + 0.53 * settled);
    var terrace = 0.0;
    for (var i: i32 = 1; i <= 4; i = i + 1) {
        let k = f32(i);
        let distance = d + k * (0.046 + 0.012 * sin(a * 2.0 + key)) + 0.019 * (coarse - 0.5) * k;
        let patchiness = smoothstep(0.34 + 0.033 * k, 0.64, coarse + 0.12 * sin(a + 2.0 * k));
        terrace = terrace + gauss(distance / (0.006 + 0.39 * aa)) * patchiness * 0.35;
    }
    let inner = 1.0 - smoothstep(-0.04, 0.0, d);
    var crystals = smoothstep(0.56, 0.85, noise(rotate(0.58) * q * 87.0 + key) + 0.18 * (coarse - 0.5));
    crystals = crystals * smoothstep(0.21, 0.71, fine) * (0.34 + 0.66 * coarse);
    let rafts = crystals * inner * (0.14 + 0.41 * gauss((r - 0.83) / 0.22)) * (0.5 + 0.5 * fine);
    return clamp((border + terrace) * (0.65 + 0.36 * fine) + rafts + 0.056 * inner, 0.0, 1.0);
}

fn study(p: vec2f) -> vec3f {
    let q = rotate(0.18) * p;
    let curve = length((q - vec2f(-1.51, 1.23)) * vec2f(0.78, 1.0));
    let glaze = 0.079 * gauss((curve - 2.29) / 0.12);
    let n = heightNormal(glaze + 0.0015 * fbm(q * 26.0));
    let reflection = gauss((q.x + 0.36 * q.y + 0.57) / 0.42);
    var col = vec3f(0.043, 0.115, 0.165) + vec3f(0.069, 0.104, 0.127) * reflection + 0.055 * studio(n, 0.28);
    col = col + 0.014 * (noise(q * 280.0) - 0.5);
    var film = 0.0;
    film = max(film, stain((rotate(-0.13) * (q - vec2f(-0.33, 0.07))) / vec2f(0.58, 0.53), 2.0));
    film = max(film, 0.86 * stain((q - vec2f(0.63, -0.27)) / vec2f(0.32, 0.30), 7.0));
    film = max(film, 0.75 * stain((q - vec2f(-0.95, 0.68)) / vec2f(0.31, 0.28), 4.0));
    for (var i: i32 = 0; i < 15; i = i + 1) {
        let id = vec2f(f32(i), 6.0);
        let lane = hash(id);
        let size = 0.028 + 0.139 * sq(hash(id + 8.0));
        let center = vec2f(-1.43 + lane * 2.95, 0.64 - 0.59 * lane + 0.46 * (hash(id + 4.0) - 0.5));
        film = max(film, stain((q - center) / vec2f(size, size * 0.89), f32(i) + 11.0) * 0.80);
    }
    let deposit = mix(vec3f(0.70, 0.71, 0.668), vec3f(0.95, 0.92, 0.79), fbm(q * 82.0));
    return mix(col, deposit, film);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let position = sceneCoord(frag_coord);
    return finish(clamp(study(position), vec3f(0.0), vec3f(1.0)));
}
