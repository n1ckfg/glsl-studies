// Soft contact flattening
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-deformation-lib-03-soft-contact-flattening
// Ported from deformation/lib/03_soft_contact_flattening.glsl.
// The standard Uniforms block supplies grayscale and macro modes.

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

const PI: f32 = 3.14159265;
const FAR: f32 = 24.0;

fn sq(x: f32) -> f32 { return x * x; }

fn box3(p: vec3f, halfSize: vec3f, fillet: f32) -> f32 {
    let q = abs(p) - halfSize + fillet;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - fillet;
}

fn extrude(profile: f32, cap: f32, bevel: f32) -> f32 {
    let q = vec2f(profile, cap) + bevel;
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - bevel;
}

fn disk(p: vec3f, r: f32, h: f32, b: f32) -> f32 {
    return extrude(length(p.xz) - r, abs(p.y) - h, b);
}

fn nearer(a: vec2f, b: vec2f) -> vec2f { return select(b, a, a.x < b.x); }

fn line(x: f32, width: f32) -> f32 {
    return 1.0 - smoothstep(width, width + 0.003, abs(x));
}

fn gridLine(x: f32, period: f32) -> f32 {
    return abs(fract(x / period + 0.5) - 0.5) * period;
}

fn refract(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let k = 1.0 - eta * eta * (1.0 - dot(n, i) * dot(n, i));
    if (k < 0.0) { return vec3f(0.0); }
    return eta * i - (eta * dot(n, i) + sqrt(k)) * n;
}

struct Finish { base: vec3f, metal: f32, rough: f32 };
struct View { eye: vec3f, at: vec3f, focal: f32 };

const INDEX: f32 = 1.43;
const EXTINCTION: vec3f = vec3f(0.115, 1.16, 2.81);
const baseY: f32 = 0.267;

fn load() -> f32 { return 0.65 + 0.27 * sin(u.time); }
fn height() -> f32 { return 0.764 - 0.279 * load(); }
fn radius() -> f32 { return 0.71 + 0.163 * load(); }
fn fraction() -> f32 { return 0.93 - 0.32 * load(); }
fn top() -> f32 { return baseY + (1.0 + fraction()) * height() - 0.18; }

fn view() -> View {
    return View(vec3f(1.45, 1.96, 3.82), vec3f(-0.10, 0.73, -0.10), 3.31);
}

fn volume(p: vec3f) -> f32 {
    let h = height();
    let r = radius();
    let y = p.y - baseY;
    let ellipsoid = (length(vec3f(p.x / r, (y - h + 0.18) / h, p.z / r)) - 1.0) * min(h, r);
    let cut = max(-y, p.y - top());
    let blend = max(0.07 - abs(cut - ellipsoid), 0.0) / 0.07;
    return max(cut, ellipsoid) + 0.0175 * blend * blend;
}

fn scene(p: vec3f) -> vec2f {
    var m = vec2f(volume(p), 1.0);
    let base = disk(p - vec3f(0.0, 0.222, 0.0), 1.037, 0.045, 0.015);
    let bedPoint = p - vec3f(-0.075, 0.095, -0.12);
    let bed = box3(bedPoint, vec3f(1.057, 0.093, 1.12), 0.066);
    m = nearer(m, vec2f(bed, 4.0));
    let post = p - vec3f(-0.65, 0.77, -0.74);
    m = nearer(m, vec2f(box3(post, vec3f(0.117, 0.645, 0.114), 0.024), 5.0));
    m = nearer(m, vec2f(base, 2.0));
    let face = radius() * sqrt(1.0 - sq(fraction())) + 0.045;
    let pad = disk(p - vec3f(0.0, top() + 0.071, 0.0), face, 0.07, 0.017);
    m = nearer(m, vec2f(pad, 3.0));
    let shank = disk(p - vec3f(0.0, top() + 0.25, 0.0), 0.228, 0.16, 0.027);
    m = nearer(m, vec2f(shank, 3.0));
    let press = disk(p - vec3f(0.0, top() + 1.42, 0.0), 0.156, 1.04, 0.012);
    return nearer(m, vec2f(press, 3.0));
}

fn floorColor(p: vec3f) -> vec3f { return vec3f(0.131, 0.115, 0.102); }

fn material(p: vec3f, id: f32) -> Finish {
    let r = length(p.xz);
    if (id == 4.0) { return Finish(vec3f(0.062, 0.108, 0.119), 0.64, 0.26); }
    if (id == 5.0) {
        let mark = line(gridLine(p.y, 0.082), 0.0035) * smoothstep(-0.74, -0.69, p.z);
        return Finish(mix(vec3f(0.27, 0.316, 0.326), vec3f(0.033, 0.048, 0.051), mark), 0.78, 0.22);
    }
    if (id == 3.0) { return Finish(vec3f(0.49, 0.526, 0.54) * (0.981 + 0.019 * cos(p.y * 880.0)), 0.88, 0.155); }
    var white = vec3f(0.80, 0.76, 0.66);
    let ring = line(r - 0.958, 0.008) + line(r - 0.985, 0.004);
    let groundMark = (line(gridLine(p.x, 0.205), 0.0035) + line(gridLine(p.z, 0.205), 0.0035)) * 0.30;
    white = mix(white, vec3f(0.091, 0.112, 0.110), clamp(ring + groundMark, 0.0, 1.0));
    let foot = radius() * sqrt(1.0 - sq(1.0 - 0.18 / height()));
    white *= 1.0 - 0.58 * exp(-sq((r - foot) / 0.13));
    white += vec3f(0.17, 0.054, 0.0) * exp(-sq((r - foot - 0.10) / 0.13));
    return Finish(white, 0.11, 0.23);
}

fn sky(d: vec3f, p: vec3f, rough: f32) -> vec3f {
    var c = mix(vec3f(0.045, 0.052, 0.066), vec3f(0.30, 0.36, 0.42), smoothstep(-0.20, 0.8, d.y));
    let a = normalize(d + vec3f(0.07 * p.x, 0.025 * p.y, 0.08 * p.z));
    let uv = a.xz / max(0.15, a.y);
    let blur = 0.085 + rough * 0.89;
    let panel = 1.0 - smoothstep(-blur, blur, max(abs(uv.x + 0.55) - 0.63, abs(uv.y + 0.33) - 0.83));
    let strip = 1.0 - smoothstep(-blur, blur, max(abs(uv.x - 1.32) - 0.17, abs(uv.y - 0.27) - 1.55));
    let flag = 1.0 - smoothstep(-blur, blur, max(abs(uv.y - 1.7) - 0.23, abs(uv.x) - 1.75));
    let above = smoothstep(0.05, 0.25, a.y);
    let azimuth = atan2(a.z, a.x);
    let vertical = exp(-sq((azimuth + 0.95) / (0.095 + rough * 0.54))) *
                   smoothstep(-0.65, -0.15, a.y) * (1.0 - smoothstep(0.39, 0.78, a.y));
    let window = exp(-sq((azimuth - 2.45) / (0.20 + rough * 0.6))) *
                 smoothstep(-0.26, -0.03, a.y) * (1.0 - smoothstep(0.48, 0.8, a.y));
    c += vec3f(1.95, 2.08, 2.19) * vertical + vec3f(1.36, 1.14, 0.90) * window;
    return c * (1.0 - 0.79 * flag * above) + above * (vec3f(1.85, 1.78, 1.67) * panel + vec3f(1.47, 1.77, 2.16) * strip);
}

fn surfaceNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0012, 0.0);
    return normalize(vec3f(
        scene(p + e.xyy).x - scene(p - e.xyy).x,
        scene(p + e.yxy).x - scene(p - e.yxy).x,
        scene(p + e.yyx).x - scene(p - e.yyx).x));
}

fn trace(o: vec3f, d: vec3f, limit: f32) -> vec2f {
    var t = 0.002;
    for (var j: i32 = 0; j < 190; j = j + 1) {
        let m = scene(o + t * d);
        if (m.x < 0.00066) { return vec2f(t, m.y); }
        t += max(0.00045, m.x * 0.85);
        if (t > limit) { break; }
    }
    return vec2f(limit, -1.0);
}

fn shadow(p: vec3f, l: vec3f) -> f32 {
    var t = 0.018;
    var visibility = 1.0;
    for (var j: i32 = 0; j < 33; j = j + 1) {
        let m = scene(p + l * t);
        if (m.y == 1.0) {
            visibility = min(visibility, 0.69 + 0.31 * clamp(m.x * 4.4 / t, 0.0, 1.0));
            t += clamp(abs(m.x) * 0.79, 0.045, 0.25);
        } else {
            visibility = min(visibility, clamp(4.1 * m.x / t, 0.055, 1.0));
            if (visibility < 0.065) { break; }
            t += clamp(m.x * 0.85, 0.013, 0.23);
        }
        if (t > 2.35) { break; }
    }
    return visibility;
}

fn microfacet(n: vec3f, eye: vec3f, light: vec3f, roughness: f32) -> f32 {
    let halfVector = normalize(eye + light);
    let ndl = max(dot(n, light), 0.0);
    let ndv = max(dot(n, eye), 0.01);
    let nh = max(dot(n, halfVector), 0.0);
    let width = max(0.015, pow(roughness, 4.0));
    let distribution = width / (PI * sq(nh * nh * (width - 1.0) + 1.0));
    return min(3.0, distribution * ndl / (4.0 * (ndl + 0.16) * (ndv + 0.16)));
}

fn opaque(p: vec3f, n: vec3f, rd: vec3f, id: f32) -> vec3f {
    let m = material(p, id);
    let l = normalize(vec3f(-2.6, 4.6, 2.2) - p * 0.24);
    let shade = shadow(p + 0.003 * n, l);
    var ao = 1.0;
    for (var j: i32 = 1; j <= 3; j = j + 1) {
        let s = 0.038 * f32(j * j);
        ao -= max(0.0, s - scene(p + n * s).x) / s * (0.15 / f32(j));
    }
    let reflection = reflect(rd, n);
    var env = sky(reflection, p, m.rough);
    if (m.metal > 0.35) {
        for (var j: i32 = 1; j < 4; j = j + 1) {
            let s = 0.08 * f32(j * j);
            env *= mix(0.72, 1.0, smoothstep(0.003, 0.5, scene(p + n * 0.007 + s * reflection).x / s));
        }
    }
    let cosI = clamp(-dot(rd, n), 0.0, 1.0);
    let F = mix(mix(vec3f(0.032), m.base, m.metal), vec3f(0.95), pow(1.0 - cosI, 5.0));
    let diffuse = m.base * (1.0 - 0.87 * m.metal) * (0.28 + 0.17 * max(n.y, 0.0) + 0.86 * max(dot(n, l), 0.0) * shade);
    var softbox = vec3f(0.63, 0.59, 0.54) * microfacet(n, -rd, l, m.rough) * shade;
    let side = normalize(vec3f(2.7, 1.9, -0.6) - 0.20 * p);
    softbox += vec3f(0.24, 0.31, 0.38) * microfacet(n, -rd, side, m.rough);
    return max(vec3f(0.0), ao * (diffuse + F * (env * (0.65 + 0.35 * shade) + softbox)));
}

fn boundaryNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0011, 0.0);
    return normalize(vec3f(
        volume(p + e.xyy) - volume(p - e.xyy),
        volume(p + e.yxy) - volume(p - e.yxy),
        volume(p + e.yyx) - volume(p - e.yyx)));
}

fn traverse(o: vec3f, d: vec3f) -> f32 {
    var t = 0.003;
    for (var i: i32 = 0; i < 105; i = i + 1) {
        let s = -volume(o + d * t);
        if (s < 0.00045) { break; }
        t += clamp(s * 0.91, 0.0006, 0.45);
        if (t > 4.0) { break; }
    }
    return t;
}

fn lens(p: vec3f, n: vec3f, rd: vec3f) -> vec3f {
    let v = refract(rd, n, 1.0 / INDEX);
    let o = p - 0.002 * n;
    let path = traverse(o, v);
    let end = o + v * path;
    let en = boundaryNormal(end);
    let outgoing = refract(v, -en, INDEX);
    let escape = 1.0 - INDEX * INDEX * (1.0 - sq(clamp(dot(en, v), 0.0, 1.0)));
    var background = vec3f(0.19, 0.18, 0.16);
    if (escape > 0.0) {
        if (outgoing.y < -0.015) {
            let gap = (baseY - end.y) / outgoing.y;
            let basePoint = end + max(gap, 0.0) * outgoing;
            if (length(basePoint.xz) < 1.037) {
                background = material(basePoint, 2.0).base * 0.76;
            } else {
                background = floorColor(basePoint);
            }
        } else {
            background = sky(outgoing, end, 0.36) * 0.57;
        }
    }
    let key = normalize(vec3f(-1.4, 1.7, -0.75));
    var glow = vec3f(0.0);
    for (var j: i32 = 0; j < 6; j = j + 1) {
        let distance = path * (f32(j) + 0.5) / 6.0;
        let lightingPath = traverse(o + v * distance, key);
        glow += exp(-(distance + lightingPath) * vec3f(0.58, 1.45, 3.1));
    }
    let pigment = vec3f(0.86, 0.265, 0.041);
    var color = background * exp(-path * (EXTINCTION + vec3f(0.87))) * smoothstep(0.005, 0.24, escape);
    color += pigment * (0.09 + 0.71 * glow * path / 6.0) + vec3f(0.14, 0.020, 0.003) * (1.0 - exp(-path * 1.8));
    let lightWrap = 0.38 + 0.62 * max(dot(n, normalize(vec3f(-0.7, 0.8, 0.4))), 0.0);
    color += vec3f(0.14, 0.036, 0.007) * lightWrap;
    let axial = (p.y - baseY + 0.18) / height() - 1.0;
    let mark = line(gridLine(atan2(p.z, p.x), PI / 8.0), 0.008) * line(axial, 0.07);
    color = mix(color, vec3f(0.79, 0.56, 0.27), 0.40 * mark);
    let fresnel = 0.029 + 0.971 * pow(1.0 - clamp(-dot(rd, n), 0.0, 1.0), 5.0);
    return mix(color, sky(reflect(rd, n), p, 0.16), fresnel);
}

fn render(fc_in: vec2f, offset: vec2f) -> vec3f {
    let camera = view();
    let forward = normalize(camera.at - camera.eye);
    let right = normalize(cross(forward, vec3f(0.0, 1.0, 0.0)));
    let up = cross(right, forward);
    let fc = vec2f(fc_in.x, u.res.y - fc_in.y);
    var uv = (2.0 * (fc + offset) - u.res) / max(1.0, min(u.res.y, u.res.x * 0.75));
    if (u.cam_mode == 1) { uv = uv * 0.4; }
    let rd = normalize(camera.focal * forward + uv.x * right + uv.y * up);
    let groundT = select(FAR, min(FAR, -camera.eye.y / rd.y), rd.y < -0.002);
    let h = trace(camera.eye, rd, groundT);
    let p = camera.eye + rd * h.x;
    if (h.y < 0.0) {
        if (groundT >= FAR) { return floorColor(vec3f(0.0, 0.0, -12.0)) * 0.58; }
        let light = normalize(vec3f(-2.6, 4.6, 2.2) - 0.24 * p);
        let sh = shadow(p + vec3f(0.0, 0.003, 0.0), light);
        let illumination = 0.58 + 0.49 * exp(-0.086 * dot(p.xz - vec2f(-0.7, 1.4), p.xz - vec2f(-0.7, 1.4)));
        return floorColor(p) * (0.32 + 0.68 * sh) * illumination;
    }
    let n = surfaceNormal(p);
    if (h.y == 1.0) { return lens(p, n, rd); }
    return opaque(p, n, rd, h.y);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let a = render(frag_coord.xy, vec2f(-0.24, 0.18));
    let b = render(frag_coord.xy, vec2f(0.24, -0.18));
    let linear = max(vec3f(0.0), 0.5 * (a + b));
    let c = pow(linear / (0.90 + 0.36 * linear), vec3f(0.45455));
    return finish(clamp(c, vec3f(0.0), vec3f(1.0)));
}
