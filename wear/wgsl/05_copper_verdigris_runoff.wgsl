// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-05-copper-verdigris-runoff
// Copper scupper with a rolled lip and a layered verdigris wash down its splash plate.
// Ported from wear/lib/05_copper_verdigris_runoff.glsl. The GLSL study only used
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

fn inside(d: f32) -> f32 {
    let w = max(fwidth(d) * 0.65, 0.00001);
    return 1.0 - smoothstep(-w, w, d);
}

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

fn copper(n: vec3f, oxide: f32, grain: f32) -> vec3f {
    var metal = vec3f(0.68, 0.355, 0.228) * (0.32 + 0.62 * studio(n, 0.36));
    metal = metal * (0.85 + 0.20 * grain);
    let crust = mix(vec3f(0.09, 0.31, 0.25), vec3f(0.52, 0.73, 0.58), grain);
    return mix(metal, crust, clamp(oxide, 0.0, 1.0));
}
fn study(p: vec2f) -> vec3f {
    let q = rotate(-0.055) * p;
    let weather = fbm(q * 5.0);
    let grains = fbm(q * 70.0);
    let run = 0.36 - q.y;
    let fan = 0.16 + 0.30 * smoothstep(0.0, 1.35, run);
    let wander = 0.072 * sin(3.0 * run) + 0.028 * sin(8.0 * run);
    let x = q.x + 0.32 - wander;
    let flow = fbm(vec2f((x + 0.02 * sin(8.0 * q.y)) * 16.0, q.y * 2.6));
    let trickle = fbm(vec2f(x * 51.0 + 1.6 * sin(3.1 * q.y), q.y * 3.3));
    let shelf = smoothstep(-0.17, 0.05, run);
    let wet = shelf * (1.0 - smoothstep(fan * 0.49, fan * 1.39, abs(x) + 0.12 * (flow - 0.5)));
    let edgeFlow = gauss((abs(x + 0.024) - fan * 0.64) / (0.023 + 0.025 * smoothstep(0.0, 1.0, run)));
    let trace = wet * (0.16 + 0.48 * flow + 0.45 * trickle + 0.12 * weather + 0.22 * edgeFlow);
    let streak = smoothstep(0.38, 0.83, trace + 0.19 * (grains - 0.5));
    let margin = gauss((abs(x) - fan * 0.84) / 0.083) * shelf;
    let lap = q.x - 0.81 - 0.045 * q.y;
    let standing = 0.09 * gauss(lap / 0.050) + 0.025 * gauss((lap - 0.070) / 0.028);
    let dents = 0.0034 * fbm(q * 13.0) + 0.0003 * grains;
    let n = heightNormal(standing + dents + 0.005 * streak);
    let general = smoothstep(0.68, 0.85, weather + 0.15 * grains + 0.21 * gauss(lap / 0.14));
    var col = copper(n, max(streak, general * 0.70), 0.51 * flow + 0.49 * grains);
    col = col * (0.65 + 0.20 * weather + 0.17 * gauss((q.x + 0.2 * q.y + 0.5) / 0.74) + 0.15 * streak);
    col = col + vec3f(0.06, 0.14, 0.12) * streak * trickle;
    let ledge = gauss((length((q - vec2f(-0.29, 0.31)) / vec2f(0.32, 0.12)) - 0.69) / 0.63);
    col = col * (1.0 - 0.40 * ledge);
    col = mix(col, vec3f(0.12, 0.20, 0.15), 0.32 * margin * (1.0 - streak));
    col = col * (1.0 - 0.32 * gauss((lap - 0.053) / 0.019));
    let pipe = rotate(-0.28) * (q - vec2f(-0.36, 0.38));
    let width = 0.265;
    let side = abs(pipe.x) - width;
    let cut = length(vec2f(pipe.x / width, pipe.y / 0.107));
    let barrel = inside(side) * smoothstep(-0.012, 0.012, pipe.y);
    let shadow = exp(-max(0.0, pipe.x - width - 0.047) / 0.073) * smoothstep(0.0, 0.16, pipe.y) * smoothstep(0.24, 0.29, pipe.x);
    col = col * (1.0 - 0.36 * shadow);
    let nx = clamp(pipe.x / width, -1.0, 1.0);
    let tubeN = normalize(vec3f(nx, 0.15, sqrt(max(0.001, 1.0 - nx * nx))));
    let tubeWeather = fbm(pipe * vec2f(14.0, 4.0));
    let tarnish = smoothstep(0.48, 0.79, tubeWeather + 0.10 * grains + 0.12 * abs(nx));
    var tube = copper(tubeN, tarnish, 0.45 * tubeWeather + 0.55 * grains);
    tube = tube * (0.76 + 0.24 * sqrt(max(0.0, 1.0 - nx * nx)) + 0.13 * gauss((nx + 0.52) / 0.23));
    let bead = gauss((pipe.y - 0.14) / 0.035);
    tube = tube + bead * vec3f(0.16, 0.116, 0.064) - 0.11 * gauss((pipe.y - 0.10) / 0.015);
    col = mix(col, tube, barrel);
    let lip = copper(normalize(vec3f(nx, -0.53, 1.0)), 0.58 * tarnish, grains) + 0.13 * gauss((cut - 0.99) / 0.048);
    col = mix(col, lip, inside(cut - 1.08));
    let bore = mix(vec3f(0.037, 0.040, 0.03), vec3f(0.27, 0.155, 0.083), smoothstep(-0.074, 0.082, pipe.y) * (0.58 + 0.39 * tubeWeather));
    return mix(col, bore, inside(cut - 0.86));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let position = sceneCoord(frag_coord);
    return finish(clamp(study(position), vec3f(0.0), vec3f(1.0)));
}
