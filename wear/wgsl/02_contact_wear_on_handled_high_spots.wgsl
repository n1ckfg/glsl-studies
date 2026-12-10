// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-02-contact-wear-on-handled-high-spots
// Polished crown and worn ribs on a patinated brass drawer pull, mounted on oak.
// Ported from wear/lib/02_contact_wear_on_handled_high_spots.glsl. The GLSL study
// only used uResolution; the standard Uniforms block adds grayscale/macro modes.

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

fn inside(d: f32) -> f32 {
    let w = max(fwidth(d) * 0.65, 0.00001);
    return 1.0 - smoothstep(-w, w, d);
}

fn sq(x: f32) -> f32 { return x * x; }

fn gauss(x: f32) -> f32 { return exp(-sq(x)); }

fn studio(n: vec3f, rough: f32) -> vec3f {
    let r = reflect(vec3f(0.0, 0.0, -1.0), n);
    let strip = gauss((r.x + 0.48 * r.y + 0.32) / (0.08 + 0.42 * rough));
    let window_ = smoothstep(-0.18 - rough, 0.05 + rough, r.y + 0.43 * r.x);
    let warm = gauss((r.y + 0.2 * r.x + 0.40) / (0.12 + 0.26 * rough));
    return vec3f(0.14, 0.17, 0.21) + window_ * vec3f(0.52, 0.58, 0.64) + strip * vec3f(0.85, 0.91, 0.97) + warm * vec3f(0.57, 0.37, 0.19);
}

fn pull(p: vec3f) -> f32 {
    let x = abs(p.x);
    let t = smoothstep(0.49, 0.84, x);
    let crossSection = vec2f(p.y, p.z - (0.37 - 0.32 * t));
    let rib = 0.010 * cos(72.0 * p.x) * smoothstep(0.32, 0.50, x) * (1.0 - smoothstep(0.69, 0.79, x));
    let radius = 0.108 + 0.031 * gauss(p.x / 0.42) + rib;
    let dx = max(x - 0.82, 0.0);
    return length(vec3f(dx, crossSection)) - radius;
}
fn plate(p: vec3f) -> f32 {
    let q = abs(p.xy) - vec2f(0.78, 0.125);
    let body = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - 0.112;
    return max(body, abs(p.z - 0.018) - 0.032);
}
fn scene(p: vec3f) -> f32 { return min(p.z + 0.033, min(pull(p), plate(p))); }
fn normalAt(p: vec3f) -> vec3f {
    let e = 0.001;
    return normalize(vec3f(scene(p + vec3f(e, 0.0, 0.0)) - scene(p - vec3f(e, 0.0, 0.0)),
                           scene(p + vec3f(0.0, e, 0.0)) - scene(p - vec3f(0.0, e, 0.0)),
                           scene(p + vec3f(0.0, 0.0, e)) - scene(p - vec3f(0.0, 0.0, e))));
}
fn study(p: vec2f) -> vec3f {
    let uv = rotate(0.31) * (p - vec2f(0.015, 0.015));
    let view = normalize(vec3f(0.12, -0.69, 1.0));
    let right = normalize(cross(vec3f(0.0, 1.0, 0.0), view));
    let up = cross(view, right);
    let ro = view * 2.7 + right * uv.x * 0.94 + up * uv.y * 0.94;
    var travel = 0.0;
    for (var i: i32 = 0; i < 78; i = i + 1) {
        let d = scene(ro - travel * view);
        if (d < 0.00055) { break; }
        travel = travel + max(0.0004, d * 0.66);
    }
    let hit = ro - view * travel;
    let n = normalAt(hit);
    let light = normalize(vec3f(-0.65, 0.72, 1.0));
    var shadow = 1.0;
    var walk = 0.009;
    for (var i: i32 = 0; i < 28; i = i + 1) {
        let d = scene(hit + n * 0.003 + light * walk);
        shadow = min(shadow, 8.0 * d / walk);
        walk = walk + clamp(d, 0.006, 0.16);
        if (walk > 1.05 || d < 0.0004) { break; }
    }
    shadow = 0.39 + 0.61 * clamp(shadow, 0.0, 1.0);
    let xy = hit.xy;
    if (hit.z < -0.024) {
        let streak = fbm(vec2f(xy.x * 2.0, xy.y * 17.0));
        let annual = sin(57.0 * xy.y + 15.0 * streak + 2.0 * sin(2.0 * xy.x));
        var wood = mix(vec3f(0.13, 0.064, 0.039), vec3f(0.35, 0.175, 0.089), streak + 0.12 * annual);
        let rays = noise(vec2f(xy.x * 33.0 + 3.0 * streak, xy.y * 185.0));
        wood = wood + vec3f(0.075, 0.035, 0.010) * smoothstep(0.64, 0.83, rays);
        return wood * shadow * (0.88 + 0.19 * noise(xy * vec2f(9.0, 240.0)));
    }
    let isPull = step(pull(hit), plate(hit));
    let angle = atan2(hit.y, hit.z - 0.37 + 0.00001);
    let metalUV = xy + vec2f(0.0, 0.26 * angle) * isPull;
    let ox = fbm(metalUV * 23.0);
    let shoulders = smoothstep(0.42, 0.61, abs(hit.x)) * (1.0 - smoothstep(0.68, 0.80, abs(hit.x)));
    let crest = 0.5 + 0.5 * cos(72.0 * hit.x);
    let handling = (1.0 - smoothstep(0.39, 0.84, abs(hit.x))) * (0.58 + 0.42 * n.z) + shoulders * crest * 0.74;
    var polish = smoothstep(0.37, 0.91, handling + 0.53 * (ox - 0.48)) * isPull;
    let rub = noise(vec2f(7.0 * metalUV.x, 245.0 * metalUV.y));
    polish = polish * (0.90 + 0.10 * rub);
    let edgeBand = gauss((abs(hit.y) - 0.218) / 0.009);
    let patina = fbm(metalUV * 8.0);
    let aged = mix(vec3f(0.16, 0.094, 0.045), vec3f(0.25, 0.28, 0.18), smoothstep(0.43, 0.67, patina));
    let brass = mix(aged, vec3f(0.89, 0.62, 0.31), polish);
    let reflected = reflect(-view, n);
    let clockNormal = normalize(vec3f(reflected.xy, 1.0 + reflected.z + 0.001));
    var col = brass * (0.32 + 0.72 * studio(clockNormal, mix(0.56, 0.085, polish)));
    col = col + vec3f(0.14, 0.10, 0.056) * polish * gauss((reflected.x - 0.21) / 0.48);
    col = col * (0.92 + 0.14 * ox + 0.046 * (rub - 0.5));
    col = col + vec3f(0.19, 0.14, 0.072) * edgeBand * (1.0 - isPull);
    let pore = noise(metalUV * 300.0);
    col = col * (0.94 + 0.1 * pore * (1.0 - polish));
    let sr = length(vec2f(abs(hit.x) - 0.814, hit.y - 0.156));
    if (isPull < 0.5) {
        col = mix(col, vec3f(0.44, 0.32, 0.16) * (0.7 + 0.3 * ox), inside(sr - 0.037));
        col = col * (1.0 - 0.79 * inside(sr - 0.029) * inside(abs(hit.y - 0.156 + 0.4 * (abs(hit.x) - 0.814)) - 0.005));
    }
    return col * shadow;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let position = sceneCoord(frag_coord);
    return finish(clamp(study(position), vec3f(0.0), vec3f(1.0)));
}
