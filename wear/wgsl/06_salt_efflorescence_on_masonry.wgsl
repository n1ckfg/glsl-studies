// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-06-salt-efflorescence-on-masonry
// Wicking salt on fired brick, with recessed lime joints and granular crystal colonies.
// Ported from wear/lib/06_salt_efflorescence_on_masonry.glsl. The GLSL study only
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
    let q = rotate(0.075) * p;
    let grit = noise(q * 290.0);
    let medium = fbm(q * 19.0);
    let broad = fbm(q * 3.0);
    let masonry = q + vec2f(0.012, 0.014) * (medium - 0.5);
    let row = floor(masonry.y / 0.485);
    let shift = 0.53 * (row - 2.0 * floor(row / 2.0)) + 0.12 * (hash(vec2f(row, 9.0)) - 0.5);
    let g = vec2f(masonry.x / 1.02 + shift, masonry.y / 0.485);
    let id = floor(g);
    let tile = (fract(g) - 0.5) * vec2f(1.02, 0.485);
    let corner = abs(tile) - vec2f(0.473, 0.204);
    var brickEdge = length(max(corner, vec2f(0.0))) + min(max(corner.x, corner.y), 0.0) - 0.022;
    brickEdge = brickEdge + 0.023 * (medium - 0.5) + 0.010 * (grit - 0.5);
    let brick = 1.0 - smoothstep(-0.003, 0.003, brickEdge);
    let pore = smoothstep(0.58, 0.8, noise(q * vec2f(177.0, 245.0)));
    let flutes = noise(vec2f(q.x * 6.0, q.y * 111.0));
    let relief = 0.026 * (1.0 - smoothstep(-0.019, 0.016, brickEdge)) +
        brick * (0.012 * medium + 0.0038 * flutes - 0.0028 * pore);
    let n = heightNormal(relief);
    let light = 0.61 + 0.46 * max(0.0, dot(n, normalize(vec3f(-0.56, 0.68, 0.72))));
    var clay = mix(vec3f(0.38, 0.16, 0.087), vec3f(0.66, 0.337, 0.19), 0.45 * hash(id) + 0.55 * broad);
    clay = clay * (0.79 + 0.25 * medium + 0.11 * flutes - 0.12 * pore);
    let mortar = vec3f(0.43, 0.39, 0.31) * (0.74 + 0.36 * grit);
    var col = mix(mortar, clay, brick) * light;
    let joint = exp(-max(0.0, -brickEdge) / 0.095);
    let tide = 0.08 - 0.34 * q.x + 0.24 * sin(2.1 * q.x) + 0.71 * (broad - 0.5);
    let wet = tide - q.y;
    col = col * (1.0 - 0.22 * smoothstep(-0.07, 0.28, wet));
    let front = gauss((wet - 0.03) / 0.23);
    let saltField = 0.53 * front + 0.29 * joint + 0.73 * medium + 0.12 * grit + 0.11 * smoothstep(0.1, 0.6, wet);
    let veil = smoothstep(0.62, 0.94, saltField) * (0.55 + 0.45 * front);
    let crystals = q * 131.0 + 0.42 * vec2f(noise(q * 67.0), noise(q * 74.0 + 5.0));
    let cell = floor(crystals);
    var local = fract(crystals) - 0.5;
    local = rotate(3.0 * hash(cell)) * (local - 0.25 * (vec2f(hash(cell + 3.0), hash(cell + 8.0)) - 0.5));
    let facet = abs(local.x) * 1.25 + abs(local.y) * 0.78;
    var flower = (1.0 - smoothstep(0.15, 0.58, facet)) * (0.34 + 0.63 * hash(cell + 2.0));
    flower = mix(flower, 0.26, smoothstep(0.38, 0.92, pixel() * 131.0));
    let colony = fbm(q * 39.0 + vec2f(1.0, 3.0));
    let crust = smoothstep(0.88, 1.12, saltField + 0.12 * flower + 0.23 * (colony - 0.5));
    let powder = mix(vec3f(0.62, 0.588, 0.49), vec3f(0.90, 0.87, 0.76), 0.54 * medium + 0.46 * grit);
    col = mix(col, powder, veil * 0.69);
    var facets = powder * (0.78 + 0.14 * flower + 0.05 * sign(local.x) * flower + 0.30 * colony);
    facets = facets + 0.036 * joint * crust;
    return mix(col, facets, crust);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let position = sceneCoord(frag_coord);
    return finish(clamp(study(position), vec3f(0.0), vec3f(1.0)));
}
