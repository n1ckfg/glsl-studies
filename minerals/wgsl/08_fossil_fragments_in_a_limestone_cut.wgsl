// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-08-fossil-fragments-in-a-limestone-cut
// Fossil fragments in a limestone cut
// Ported from minerals/lib/08_fossil_fragments_in_a_limestone_cut.glsl. The GLSL study
// only used uResolution; the standard Uniforms block adds grayscale/macro modes.
// randCell uses the two multiply/xorshift rounds of Austin Appleby's public-domain
// fmix32 from MurmurHash3: https://github.com/aappleby/smhasher/blob/master/src/MurmurHash3.cpp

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

const TAU: f32 = 6.28318530718;
fn rot(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }

fn randCell(id: vec2f) -> f32 {
    let k = vec2u(vec2i(floor(id)));
    var b: u32 = (k.x * 1664525u + 1013904223u) ^ (k.y * 747796405u);
    b = (b ^ (b >> 16u)) * 2246822519u;
    b = (b ^ (b >> 13u)) * 3266489917u;
    return f32(b >> 8u) / 16777216.0;
}
fn field(p: vec2f) -> f32 {
    let k = floor(p);
    var s = fract(p);
    s = s * s * (3.0 - 2.0 * s);
    return mix(mix(randCell(k), randCell(k + vec2f(1.0, 0.0)), s.x),
               mix(randCell(k + vec2f(0.0, 1.0)), randCell(k + 1.0), s.x), s.y);
}
fn stone(p_in: vec2f) -> f32 {
    let octave = mat2x2f(1.82, 1.07, -1.07, 1.82);
    var p = p_in;
    var v = 0.55 * field(p);
    p = octave * p + 8.3;
    v = v + 0.26 * field(p);
    p = octave * p + 5.7;
    v = v + 0.13 * field(p);
    return v + 0.06 * field(octave * p);
}
fn pixel() -> f32 { return 2.0 / min(u.res.x, u.res.y); }
fn inside(d: f32, w: f32) -> f32 { return 1.0 - smoothstep(-w, w, d); }

fn sceneCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / min(u.res.x, u.res.y);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn bioclasts(p: vec2f, scale: f32, mud_in: vec3f, contrast: f32) -> vec3f {
    let q = p * scale;
    let rough = stone(p * 117.0);
    var mud = mud_in;
    for (var iy: i32 = -1; iy <= 1; iy = iy + 1) {
        for (var ix: i32 = -1; ix <= 1; ix = ix + 1) {
            let id = floor(q) + vec2f(f32(ix), f32(iy));
            let seed = randCell(id + 23.0);
            let kind = randCell(id + 7.0);
            let radius = 0.071 + 0.385 * pow(randCell(id + 98.0), 1.7);
            let v = rot(TAU * seed) * (q - id - vec2f(randCell(id + 5.0), randCell(id + 71.0))) / radius;
            if (dot(v, v) > 2.9) { continue; }
            var d = 0.0;
            var textureValue = 0.0;
            let scaleNoise = stone(v * 5.0 + 23.0 * seed);
            if (kind < 0.23) {
                let s = v * vec2f(1.0, 1.10 + 1.05 * seed);
                let angle = atan2(s.y, s.x);
                let r = length(s);
                let exterior = 1.0 + 0.055 * cos(5.0 * angle + 0.1) + 0.044 * (scaleNoise - 0.5);
                let lumen = 0.17 + 0.06 * seed + 0.031 * cos(5.0 * angle);
                d = max(r - exterior, lumen - r);
                textureValue = 0.057 * cos(angle * 31.0 + r * 2.0) * smoothstep(0.65, 0.98, r)
                    - 0.21 * exp(-abs(r - lumen) * 11.0);
            } else if (kind < 0.61) {
                var s = v;
                s = vec2f(s.x + 0.24 * s.y, s.y);
                let height = 0.34 + 0.31 * seed;
                d = max(abs(s.x) - 0.92 + 0.12 * abs(s.y), abs(s.y) - height + 0.083 * s.x * s.x);
                d = max(d, dot(s, vec2f(0.61, 0.79)) - 0.76);
                let tunnel = abs(s.y + 0.16 * s.x + 0.045 * seed);
                if (kind > 0.38) { d = max(d, 0.033 + 0.033 * s.x * s.x - tunnel); }
                textureValue = 0.051 * cos(s.x * 36.0 + scaleNoise * 1.8) * smoothstep(0.1, 0.57, abs(s.y));
            } else if (kind < 0.82) {
                let oval = length((v - vec2f(0.0, 0.69)) * vec2f(0.80, 1.0));
                d = max(abs(oval - 0.93) - (0.055 + 0.055 * seed), abs(v.x) - (0.62 + 0.37 * seed));
                textureValue = 0.045 * cos(oval * 121.0);
            } else {
                let a = atan2(v.y, v.x);
                d = length(v) - (0.45 + 0.22 * sin(3.0 * a + seed) + 0.081 * cos(4.0 * a));
            }
            if (seed < 0.56) { d = max(d, v.x + 0.34 * v.y - 0.14 - 0.81 * seed); }
            d = d + 0.088 * (scaleNoise - 0.5);
            let aa = clamp(pixel() * scale / radius, 0.014, 0.27);
            var calcite = mix(vec3f(0.53, 0.462, 0.332), vec3f(0.88, 0.834, 0.711), 0.27 + 0.48 * scaleNoise + 0.18 * seed);
            calcite = calcite + textureValue + 0.065 * (rough - 0.5);
            calcite = calcite * (0.76 + 0.24 * smoothstep(-0.011, -0.003, -d) + 0.08 * stone(v * 3.5));
            let weather = exp(-max(0.0, -d) * 9.0);
            calcite = mix(calcite, vec3f(0.421, 0.34, 0.229), 0.47 * weather);
            mud = mix(mud, calcite, inside(d, aa) * contrast);
        }
    }
    return mud;
}
fn outline(p: vec2f) -> f32 {
    return max(max(abs(p.x) - 1.07, abs(p.y) - 0.736), max(p.x + 0.76 * p.y - 1.20, -p.x - 0.53 * p.y - 1.23))
        + 0.088 * (stone(p * 11.0) - 0.5) + 0.022 * (stone(p * 51.0) - 0.5);
}
fn study(uv: vec2f) -> vec3f {
    let p = rot(-0.25) * (uv - vec2f(-0.028, 0.085)) / vec2f(1.075, 0.775);
    let edge = outline(p);
    let grit = stone(p * 121.0);
    var bg = vec3f(0.29, 0.282, 0.264) * (0.96 + 0.055 * field(uv * 43.0));
    bg = bg * (1.0 - 0.52 * exp(-max(0.0, outline(p + vec2f(-0.02, 0.23))) * 11.0));
    let base = outline(p + vec2f(0.036, 0.166));
    let fracture = stone(p * vec2f(37.0, 22.0));
    let rough = mix(vec3f(0.225, 0.225, 0.209), vec3f(0.637, 0.600, 0.524), 0.62 * fracture + 0.38 * grit);
    var result = mix(bg, rough * (0.55 + 0.29 * grit), inside(base, pixel()));
    if (edge > 0.005) { return result; }
    let carbonate = stone(p * 8.0);
    var matrix = mix(vec3f(0.132, 0.138, 0.138), vec3f(0.30, 0.291, 0.268), carbonate);
    matrix = matrix + 0.080 * (grit - 0.5);
    matrix = bioclasts(p + 4.0, 28.0, matrix, 0.41);
    matrix = bioclasts(p + 3.0, 11.0, matrix, 0.69);
    let bed = rot(0.15) * p;
    let pack = 0.53 + 0.40 * smoothstep(0.19, 0.72, stone(bed * vec2f(1.9, 4.7)));
    matrix = bioclasts(p + vec2f(0.36, 0.17), 4.8, matrix, pack);
    let seam = abs(p.y + 0.37 * p.x + 0.46 + 0.061 * stone(p * 7.0));
    matrix = matrix + vec3f(0.13, 0.122, 0.106) * exp(-seam * 310.0);
    matrix = matrix + vec3f(0.062, 0.064, 0.065) * exp(-pow(abs(uv.y - 0.48 * uv.x + 0.081) * 3.4, 4.0));
    let broken = max(smoothstep(-0.032, 0.0, edge + 0.022 * (grit - 0.5)),
                     smoothstep(0.95, 1.07, -p.x + 0.12 * p.y + 0.13 * (carbonate - 0.5)));
    matrix = mix(matrix, rough * (0.80 + 0.40 * grit), broken);
    return mix(result, matrix, inside(edge, pixel()));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let offset = vec2f(0.28, -0.19) * pixel();
    let rgb = (study(p - offset) + study(p + offset)) * 0.5;
    return finish(clamp(rgb, vec3f(0.0), vec3f(1.0)));
}
