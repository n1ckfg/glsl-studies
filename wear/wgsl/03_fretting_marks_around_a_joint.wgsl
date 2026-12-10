// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-03-fretting-marks-around-a-joint
// Displaced washer exposes oxidized fretting crescents on a machined joint face.
// Ported from wear/lib/03_fretting_marks_around_a_joint.glsl. The GLSL study only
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

fn study(p: vec2f) -> vec3f {
    let plate_ = rotate(-0.19) * p;
    let q = (plate_ - vec2f(-0.28, 0.02)) / vec2f(1.0, 0.81);
    let r = length(q);
    let a = atan2(q.y, q.x + 0.00001);
    let tool = noise(plate_ * vec2f(4.0, 290.0));
    let rough = fbm(q * 17.0);
    let grit = noise(q * 195.0);
    let seam = abs(plate_.y + 0.62);
    var base = vec3f(0.43, 0.47, 0.48) * (0.66 + 0.23 * tool + 0.14 * fbm(p * 5.0));
    base = base + 0.12 * gauss((p.x - 0.36 * p.y + 0.24) / 0.69);
    base = base * (0.36 + 0.64 * smoothstep(0.002, 0.013, seam));
    let band = smoothstep(0.274, 0.31, r) * (1.0 - smoothstep(0.56, 0.588, r));
    let pressure = 0.45 + 0.33 * cos(2.0 * a - 0.73) + 0.20 * cos(3.0 * a) + 0.12 * cos(a + 0.35);
    let scar = smoothstep(0.28, 0.68, pressure + 0.74 * (rough - 0.44)) * band;
    let slip = length((q + vec2f(0.045, -0.018)) * vec2f(1.0, 1.02));
    let fibers = noise(vec2f(188.0 * slip, 5.0 * a + 19.0));
    let oxide = scar * smoothstep(0.19, 0.73, 0.56 * rough + 0.40 * fibers + 0.19 * grit);
    let compacted = scar * (0.37 + 0.48 * fibers);
    base = mix(base, vec3f(0.18, 0.144, 0.121), compacted);
    base = mix(base, mix(vec3f(0.26, 0.105, 0.053), vec3f(0.64, 0.279, 0.106), rough), oxide);
    let abrasion = scar * pow(max(0.0, cos(241.0 * slip + 20.0 * noise(vec2f(22.0 * slip, 1.3 * a)) + 3.0 * rough)), 6.0) * smoothstep(0.37, 0.58, rough);
    base = base + vec3f(0.23, 0.19, 0.15) * abrasion;
    let powder = gauss((r - 0.591) / 0.046) * smoothstep(0.51, 0.76, rough + 0.21 * (grit - 0.4)) * pressure;
    base = mix(base, vec3f(0.40, 0.184, 0.093), clamp(powder, 0.0, 0.9));
    let rim = inside(r - 0.263);
    let hole = inside(r - 0.226);
    let bevel = 0.5 + 0.5 * cos(a + 1.0);
    base = mix(base, vec3f(0.26, 0.30, 0.31) * (0.38 + 1.62 * bevel), rim);
    let thread = gauss((fract((q.y + 0.065 * q.x) * 46.0) - 0.45) / 0.16);
    base = mix(base, vec3f(0.052, 0.063, 0.068) + 0.16 * thread * smoothstep(-0.12, 0.22, q.y), hole);
    let w = (plate_ - vec2f(0.85, 0.33)) / vec2f(1.0, 0.80);
    let wr = length(w);
    let wa = atan2(w.y, w.x + 0.00001);
    let outsideRing = max(wr - 0.58, 0.274 - wr);
    let shadowR = length(w - vec2f(0.042, -0.073));
    base = base * (1.0 - 0.51 * (1.0 - smoothstep(0.56, 0.67, shadowR)) * smoothstep(0.20, 0.29, shadowR));
    let lowerR = length(w + vec2f(-0.013, 0.044));
    let lower = max(lowerR - 0.58, 0.274 - lowerR);
    base = mix(base, vec3f(0.17, 0.19, 0.19) * (0.81 + 0.30 * sin(wa) + 0.11 * grit), inside(lower));
    let z = 0.055 * smoothstep(0.26, 0.31, wr) * (1.0 - smoothstep(0.54, 0.59, wr));
    let n = heightNormal(z);
    var washer = vec3f(0.48, 0.51, 0.52) * (0.41 + 0.65 * studio(n, 0.21));
    washer = washer + 0.093 * cos(wa - 2.0) + 0.061 * (noise(vec2f(185.0 * wr, 2.0)) - 0.5);
    washer = washer * (0.85 + 0.19 * fbm(w * 16.0));
    washer = washer + 0.22 * gauss((wr - 0.568) / 0.008) * (0.5 + 0.5 * sin(wa));
    return mix(base, washer, inside(outsideRing));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let position = sceneCoord(frag_coord);
    return finish(clamp(study(position), vec3f(0.0), vec3f(1.0)));
}
