// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-04-pitting-corrosion
// Macro section of pitted steel beside a chipped sea-green enamel coating.
// Ported from wear/lib/04_pitting_corrosion.glsl. The GLSL study only used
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

fn study(p: vec2f) -> vec3f {
    let q = rotate(0.22) * p;
    let enamelEdge = q.y - 0.46 - 0.27 * sin(2.5 * q.x) - 0.62 * (fbm(q * 5.0) - 0.5) - 0.12 * (fbm(q * 36.0) - 0.5);
    let enamel = smoothstep(-0.004, 0.008, enamelEdge);
    let grain = noise(q * 310.0);
    let tarnish = fbm(q * 5.0);
    var depth = 0.0;
    var rim = 0.0;
    var rust = 0.0;
    var throat = 0.0;
    for (var scale: i32 = 0; scale < 3; scale = scale + 1) {
        let k = f32(scale);
        let spacing = 0.74 * exp2(-1.46 * k);
        let g = rotate(k * 0.83) * q / spacing + vec2f(3.2, 9.1) * k;
        let cell = floor(g);
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let id = cell + vec2f(f32(i), f32(j));
                let seed = hash(id + 41.0);
                let center = id + 0.10 + 0.80 * vec2f(hash(id + 1.0), hash(id + 8.0));
                var d = g - center;
                d = rotate(seed * 6.0) * d * vec2f(0.82 + seed * 0.47, 1.0);
                let cluster = 0.66 + 0.48 * fbm(center * spacing * 3.0);
                let radius = (0.04 + 0.31 * sq(hash(id + 4.0))) * cluster;
                let perimeter = length(d) / radius + 0.59 * (fbm(g * 13.0) - 0.5);
                let bowl = clamp(1.0 - perimeter, 0.0, 1.0);
                let wall = smoothstep(0.0, 0.27, bowl);
                let floorLevel = 0.70 + 0.30 * sqrt(bowl);
                depth = max(depth, spacing * radius * wall * floorLevel * (0.59 + 0.55 * seed));
                throat = max(throat, wall * (0.51 + 0.37 * seed) * (1.0 - 0.32 * smoothstep(0.39, 0.88, bowl)));
                rim = max(rim, gauss((perimeter - 0.99) / 0.14) * (0.43 + 0.55 * seed));
                rust = max(rust, gauss(max(0.0, perimeter - 0.78) / 0.54) * (0.42 + 0.42 * seed));
            }
        }
    }
    let flake = gauss(enamelEdge / 0.024);
    let height = mix(-depth + 0.005 * rim, 0.019 + 0.003 * tarnish, enamel);
    let n = heightNormal(height);
    let light = max(0.0, dot(n, normalize(vec3f(-0.63, 0.56, 0.75))));
    var bare = mix(vec3f(0.33, 0.32, 0.295), vec3f(0.62, 0.61, 0.56), tarnish);
    bare = mix(bare, vec3f(0.32, 0.175, 0.097) * (0.67 + 0.7 * tarnish), rust * 0.78);
    bare = bare * (0.50 + 0.55 * light + 0.115 * grain);
    let sanding = noise(vec2f(q.x * 8.0, q.y * 345.0));
    bare = bare + 0.052 * (sanding - 0.5) * (1.0 - rust);
    bare = bare * (1.0 - 0.60 * throat);
    bare = bare + vec3f(0.25, 0.218, 0.164) * rim * light;
    var paint = mix(vec3f(0.075, 0.225, 0.214), vec3f(0.23, 0.40, 0.35), tarnish);
    paint = paint * (0.89 + 0.14 * grain);
    var col = mix(bare, paint, enamel);
    col = col + vec3f(0.36, 0.24, 0.126) * flake * (0.36 + 0.44 * light);
    return col;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let position = sceneCoord(frag_coord);
    return finish(clamp(study(position), vec3f(0.0), vec3f(1.0)));
}
