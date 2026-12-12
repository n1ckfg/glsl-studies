// Hose kink with a collapsing bore
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-deformation-lib-01-hose-kink-with-a-collapsing-bore
// Ported from deformation/lib/01_hose_kink_with_a_collapsing_bore.glsl.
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

fn spin(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}

fn phaseNoise(p: vec3f) -> f32 {
    let k = vec3u(floor(p));
    var v: u32 = (k.x * 2246822519u) ^ (k.y * 3266489917u) ^ (k.z * 668265263u);
    v = (v ^ (v >> 13u)) * 2246822519u;
    return f32(v >> 8u) / 16777216.0 - 0.5;
}

fn line(x: f32, width: f32) -> f32 {
    return 1.0 - smoothstep(width, width + 0.003, abs(x));
}

struct Finish { base: vec3f, metal: f32, rough: f32 };
struct View { eye: vec3f, at: vec3f, focal: f32 };

fn view() -> View {
    return View(vec3f(0.37, 3.74, 2.95), vec3f(-0.10, 0.23, 0.27), 3.78);
}

fn bendR() -> f32 { return 0.324 - 0.071 * sin(u.time); }
fn sweep() -> f32 { return 2.05 + 0.23 * sin(u.time); }

fn section(p: vec3f) -> vec3f {
    let R = bendR();
    let a = sweep();
    let v = spin(0.18) * (p.xz - vec2f(0.49, -0.34));
    let radial = vec2f(sin(a), -cos(a));
    let finalTangent = vec2f(cos(a), sin(a));
    let center = vec2f(0.0, R);
    let phi = clamp(atan2(v.x, R - v.y), 0.0, a);
    let s = phi * R;
    let n = vec2f(sin(phi), -cos(phi));
    let path = center + R * n;
    let join = center + R * radial;
    let after = max(dot(v - join, finalTangent), 0.0);
    var first = vec2f(min(v.x, 0.0), 0.0);
    var last = join + after * finalTangent;
    var pathV = path;
    var sV = s;
    var nV = n;
    var nearest = dot(v - pathV, v - pathV);
    if (dot(v - first, v - first) < nearest) {
        pathV = first;
        sV = first.x;
        nV = vec2f(0.0, -1.0);
        nearest = dot(v - pathV, v - pathV);
    }
    if (dot(v - last, v - last) < nearest) {
        pathV = last;
        sV = a * R + after;
        nV = radial;
    }
    let lift = 0.173 * exp(-sq((sV - 0.5 * a * R) / 0.49));
    return vec3f(sV, length(v - pathV) * sign(dot(v - pathV, nV)), p.y - 0.224 - lift);
}

fn tube(p: vec3f) -> vec2f {
    let q = section(p);
    let centered = q.x - 0.50 * bendR() * sweep();
    let pinch = (0.70 + 0.18 * sin(u.time)) * exp(-sq(centered / 0.26));
    let fold = 0.022 * cos(centered * 72.0) * exp(-sq(centered / 0.28)) * smoothstep(0.02, 0.19, -q.y);
    let radii = vec2f(0.222 * (1.0 - pinch), 0.219 * (1.0 + 0.29 * pinch));
    let inner = max(radii - vec2f(0.043, 0.044), vec2f(0.005));
    let outside = (length(q.yz / radii) - 1.0) * min(radii.x, radii.y) + fold;
    let lumen = (length(q.yz / inner) - 1.0) * min(inner.x, inner.y) + fold * 0.5;
    let endcap = max(-1.86 - q.x, q.x - (sweep() * bendR() + 0.86));
    let window = min(q.z - 0.025 + 0.16 * q.y, 0.54 - abs(centered));
    let bound = max(max(outside, -lumen), max(window, endcap));
    let mat = select(select(4.0, 3.0, -lumen >= bound - 0.001), 2.0, outside >= bound - 0.001);
    return vec2f(bound * 0.68, mat);
}

fn scene(p: vec3f) -> vec2f { return tube(p); }

fn groundShadow(p: vec3f) -> f32 {
    var q = section(p - vec3f(0.12, 0.0, -0.094));
    let c = q.x - 0.50 * bendR() * sweep();
    let height = 0.173 * exp(-sq(c / 0.49));
    q = section(p - vec3f(0.12 + 0.53 * height, 0.0, -0.094 - 0.43 * height));
    let end = max(-1.86 - q.x, q.x - (sweep() * bendR() + 0.86));
    let width = 0.197 * (1.0 - 0.52 * exp(-sq(c / 0.26)));
    let distanceToHose = max(abs(q.y) - width, end);
    let penumbra = 0.065 + 0.45 * height;
    return 0.25 + 0.75 * smoothstep(-penumbra, penumbra, distanceToHose);
}

fn floorColor(p: vec3f) -> vec3f {
    return vec3f(0.29, 0.31, 0.31) * (0.99 + 0.016 * phaseNoise(p * 240.0));
}

fn material(p: vec3f, id: f32) -> Finish {
    let q = section(p);
    let a = atan2(q.z, q.y);
    if (id == 3.0) { return Finish(vec3f(0.026, 0.035, 0.035), 0.035, 0.43); }
    if (id == 4.0) {
        let cen = q.x - 0.50 * bendR() * sweep();
        let pin = (0.70 + 0.18 * sin(u.time)) * exp(-sq(cen / 0.26));
        let r = vec2f(0.222 * (1.0 - pin), 0.219 * (1.0 + 0.29 * pin));
        let radius = length(q.yz / max(r - 0.021, vec2f(0.006)));
        let wall = mix(vec3f(0.066, 0.069, 0.061), vec3f(0.295, 0.09, 0.042), smoothstep(0.98, 1.02, radius));
        let cord = exp(-sq((radius - 1.0) * 23.0)) * (0.58 + 0.42 * cos(q.x * 285.0 + a * 54.0));
        return Finish(mix(wall, vec3f(0.79, 0.60, 0.35), cord), 0.0, 0.55);
    }
    var rubber = vec3f(0.287, 0.051, 0.026);
    let tracer = line(abs(a - 1.08) - 0.095, 0.038);
    rubber = mix(rubber, vec3f(0.65, 0.47, 0.20), tracer);
    let fabric = cos(q.x * 150.0 + a * 18.0) * cos(q.x * 150.0 - a * 18.0);
    return Finish(rubber * (0.97 + 0.048 * fabric), 0.085, 0.31);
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
        let sh = groundShadow(p);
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
