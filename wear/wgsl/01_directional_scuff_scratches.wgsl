// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-01-directional-scuff-scratches
// Scoured satin steel, with raised plough lips and late cross-cuts on a pressed tray.
// Ported from wear/lib/01_directional_scuff_scratches.glsl. The GLSL study only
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

fn rotate(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }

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

fn study(p: vec2f) -> vec3f {
    let q = rotate(-0.32) * p;
    let formed = length((p - vec2f(-1.35, 0.79)) * vec2f(0.78, 1.0));
    let lip = 0.064 * gauss((formed - 2.04) / 0.072);
    let fiber = noise(q * vec2f(7.0, 220.0));
    var relief = lip + 0.0007 * fiber;
    var bare = 0.0;
    var burr = 0.0;
    var groove = 0.0;
    for (var pass_: i32 = 0; pass_ < 4; pass_ = pass_ + 1) {
        let k = f32(pass_);
        var s = rotate(select(0.055 * k, 0.73, pass_ == 3)) * q;
        let y = s.y + 0.058 * sq(s.x + 0.18) + 0.044 * k * s.x;
        var axis = -0.04 + 0.155 * (k - 1.0);
        if (pass_ == 3) { axis = 0.39; }
        let band = gauss((y - axis) / select(0.17, 0.078, pass_ == 3));
        let row = floor((y - axis) * 70.0);
        for (var n: i32 = -1; n <= 1; n = n + 1) {
            let id = vec2f(row + f32(n), k * 29.0);
            let seed = hash(id + 3.0);
            let x0 = -0.68 + 1.08 * hash(id + 13.0);
            let end = x0 + 0.16 + 1.32 * seed;
            let extent = smoothstep(x0 - 0.14, x0 + 0.04, s.x) * (1.0 - smoothstep(end - 0.045, end + 0.085, s.x));
            var d = y - axis - (id.x + 0.86 * hash(id + 9.0)) / 70.0;
            d = d + 0.002 * (noise(vec2f(s.x * 15.0, id.x + 90.0 * k)) - 0.5);
            let w = 0.0009 + 0.0038 * seed;
            let footprint = max(w, pixel() * 0.57);
            let trench = gauss(d / footprint) * w / footprint;
            let lipEdge = gauss((d - w * 1.45) / footprint);
            let interrupted = 0.65 + 0.35 * smoothstep(0.21, 0.68, noise(vec2f(s.x * 9.0, id.x + 13.0 * k)));
            let trayFace = 1.0 - smoothstep(1.94, 2.07, formed);
            let contact = band * extent * (0.3 + 0.7 * seed) * interrupted * trayFace;
            relief = relief + contact * w * (-1.2 * trench + 0.67 * lipEdge);
            groove = max(groove, trench * contact);
            burr = max(burr, lipEdge * contact);
            bare = max(bare, contact);
        }
    }
    var n = heightNormal(relief);
    n = normalize(n + vec3f(0.13 * p.x + 0.11 * p.y, 0.16 * p.y, 0.0));
    let beam = gauss((q.x + 0.36 * q.y + 0.34) / 0.53);
    var steel = vec3f(0.31, 0.373, 0.415) * (0.38 + 0.52 * studio(n, 0.40) + 0.39 * beam);
    steel = steel + 0.044 * (fiber - 0.5) + 0.014 * (noise(p * 310.0) - 0.5);
    steel = steel * (1.0 - 0.46 * groove);
    steel = steel + vec3f(0.49, 0.48, 0.42) * burr * (0.69 + 0.28 * beam) + 0.065 * bare;
    return steel;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let position = sceneCoord(frag_coord);
    return finish(clamp(study(position), vec3f(0.0), vec3f(1.0)));
}
