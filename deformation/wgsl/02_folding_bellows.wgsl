// Folding bellows
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-deformation-lib-02-folding-bellows
// Ported from deformation/lib/02_folding_bellows.glsl.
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

fn extrude(profile: f32, cap: f32, bevel: f32) -> f32 {
    let q = vec2f(profile, cap) + bevel;
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - bevel;
}

fn nearer(a: vec2f, b: vec2f) -> vec2f { return select(b, a, a.x < b.x); }

struct Finish { base: vec3f, metal: f32, rough: f32 };
struct View { eye: vec3f, at: vec3f, focal: f32 };

fn span() -> f32 { return 0.753 - 0.247 * sin(u.time); }

fn view() -> View {
    return View(vec3f(2.36, 1.98, 3.48), vec3f(0.0, 0.45, 0.0), 4.01);
}

fn scene(p: vec3f) -> vec2f {
    let h = span();
    let axis = p.x;
    let r = length(vec2f(p.y - 0.52, p.z));
    let period = 2.0 * h / 12.0;
    let local = abs(fract((axis + h) / period + 0.5) - 0.5) * period;
    let sheet = vec2f(0.5 * period, 0.152);
    let q = vec2f(local, r - 0.282);
    let fraction = clamp(dot(q, sheet) / dot(sheet, sheet), 0.0, 1.0);
    var skin = length(q - fraction * sheet) - 0.0105;
    skin = max(skin, abs(axis) - h);
    var m = vec2f(skin, 2.0);
    let xx = abs(axis) - h;
    let collar = extrude(max(r - 0.315, 0.247 - r), abs(xx - 0.061) - 0.076, 0.009);
    m = nearer(m, vec2f(collar, 3.0));
    var flange = extrude(max(r - 0.52, 0.25 - r), abs(xx - 0.189) - 0.081, 0.016);
    let angle = atan2(p.z, p.y - 0.52);
    let holeAngle = (angle + PI / 6.0) - (PI / 3.0) * floor((angle + PI / 6.0) / (PI / 3.0)) - PI / 6.0;
    let hole = length(vec2f(r * cos(holeAngle) - 0.412, r * sin(holeAngle))) - 0.047;
    let entrance = 0.012 * smoothstep(0.244, 0.269, xx);
    flange = max(flange, -hole + entrance);
    let recess = extrude(max(r - 0.350, 0.277 - r), 0.257 - xx, 0.004);
    flange = max(flange, -recess);
    return nearer(m, vec2f(flange, 3.0));
}

fn floorColor(p: vec3f) -> vec3f { return vec3f(0.049, 0.069, 0.087); }

fn material(p: vec3f, id: f32) -> Finish {
    let r = length(vec2f(p.y - 0.52, p.z));
    if (id == 3.0) {
        let turning = cos(r * 790.0);
        return Finish(vec3f(0.62, 0.651, 0.671) * (0.972 + 0.028 * turning), 0.89, 0.20);
    }
    let crest = smoothstep(0.412, 0.44, r);
    let oxide = mix(vec3f(0.38, 0.397, 0.434), vec3f(0.56, 0.442, 0.292), smoothstep(0.38, 0.43, r));
    return Finish(mix(oxide, vec3f(0.72, 0.70, 0.625), crest), 0.90, 0.19);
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
