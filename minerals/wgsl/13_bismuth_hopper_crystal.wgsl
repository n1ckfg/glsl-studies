// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-13-bismuth-hopper-crystal
// Bismuth hopper crystal
// Ported from minerals/lib/13_bismuth_hopper_crystal.glsl. The GLSL study used
// uTime; the standard Uniforms block adds grayscale/macro modes.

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

fn hash2(cell: vec2f) -> f32 {
    let v = vec2u(vec2i(floor(cell)));
    var n: u32 = (v.x * 1597334677u) ^ (v.y * 3812015801u);
    n = (n ^ (n >> 16u)) * 2246822519u;
    return f32(n ^ (n >> 13u)) / 4294967296.0;
}
fn noise2(p: vec2f) -> f32 {
    let cell = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(cell), hash2(cell + vec2f(1.0, 0.0)), f.x),
               mix(hash2(cell + vec2f(0.0, 1.0)), hash2(cell + 1.0), f.x), f.y);
}
fn cloud(p: vec2f) -> f32 {
    return 0.52 * noise2(p) + 0.27 * noise2(p * 2.13 + 5.0) + 0.14 * noise2(p * 4.37 - 9.0) + 0.07 * noise2(p * 9.17);
}
fn frame(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res.xy) / min(u.res.y, u.res.x * 0.9);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

struct Block {
    a: f32,
    b: f32,
    n: vec3f,
    farN: vec3f,
};
struct Hit {
    t: f32,
    n: vec3f,
    p: vec3f,
    level: f32,
    id: f32,
    exposed: f32,
};
fn intersectBox(o: vec3f, d: vec3f, center: vec3f, radii: vec3f) -> Block {
    let inv = sign(d + vec3f(1e-10)) / max(abs(d), vec3f(1e-6));
    let a = (center - radii - o) * inv;
    let b = (center + radii - o) * inv;
    let m = min(a, b);
    let M = max(a, b);
    let nearT = max(m.x, max(m.y, m.z));
    let farT = min(M.x, min(M.y, M.z));
    let nearN = select(select(vec3f(0.0, 0.0, -sign(d.z)), vec3f(0.0, -sign(d.y), 0.0), nearT == m.y),
                       vec3f(-sign(d.x), 0.0, 0.0), nearT == m.x);
    let farN = select(select(vec3f(0.0, 0.0, sign(d.z)), vec3f(0.0, sign(d.y), 0.0), farT == M.y),
                      vec3f(sign(d.x), 0.0, 0.0), farT == M.x);
    return Block(nearT, farT, nearN, farN);
}
fn hopper(o: vec3f, d: vec3f, center: vec3f, width: f32, axis: vec3f, twist: f32, aspect: f32, id: f32, h_in: Hit) -> Hit {
    var h = h_in;
    let y = normalize(axis);
    let x = normalize(cross(y, vec3f(0.0, 0.0, 1.0)));
    let z = cross(x, y);
    let basis = mat3x3f(x * cos(twist) + z * sin(twist), y, z * cos(twist) - x * sin(twist));
    let ray = transpose(basis) * d;
    let ro = transpose(basis) * (o - center);
    let rise = width * 0.113;
    for (var i: i32 = 0; i < 9; i = i + 1) {
        let k = f32(i);
        let inner = width * (0.87 - 0.115 * k);
        let rim = width * (1.0 - 0.051 * k) - width * 0.039 * floor(k * 0.41);
        let stepY = width * 0.42 - k * rise;
        let mid = vec3f(k * 0.036 * width, stepY, -k * 0.042 * width);
        let ext = vec3f(rim * aspect, rise * 0.503, rim);
        let shell = intersectBox(ro, ray, mid, ext);
        if (shell.a >= shell.b || shell.b < 0.0003 || shell.a >= h.t) { continue; }
        var t = shell.a;
        var n = shell.n;
        var faceCenter = mid;
        var faceSize = ext;
        let chip = mid + vec3f(ext.x + 0.018 * k, 0.0, ext.z + 0.041 * k);
        let bite = vec3f(width * 0.43, width * 2.0, width * 0.56);
        let clipped = intersectBox(ro, ray, chip, bite);
        if (clipped.a < t + 0.00003 && clipped.b > t) {
            t = clipped.b;
            n = -clipped.farN;
            faceCenter = chip;
            faceSize = bite;
        }
        if (inner > 0.0) {
            let descent = mid + vec3f(0.042 * width * k, 0.0, -0.017 * k * width);
            let aperture = vec3f(inner * aspect, 3.0 * width, inner);
            let well = intersectBox(ro, ray, descent, aperture);
            if (well.a < t + 0.00003 && well.b > t) {
                t = well.b;
                n = -well.farN;
                faceCenter = descent;
                faceSize = aperture;
            }
        }
        if (t < 0.0003 || t >= h.t || t >= shell.b || (clipped.a < t && t < clipped.b - 0.00001)) { continue; }
        let at = ro + t * ray;
        var gap = abs(abs(at - faceCenter) - faceSize) + abs(n) * 10.0;
        var lip = min(gap.x, min(gap.y, gap.z));
        if (abs(n.y) > 0.90 && inner > 0.0) {
            let inside = abs(at.xz - (mid.xz + vec2f(0.042, -0.017) * width * k)) - inner * vec2f(aspect, 1.0);
            lip = min(lip, length(max(inside, vec2f(0.0))));
        }
        let side = select(select(vec3f(0.0, 0.0, sign(at.z - faceCenter.z)),
                                 vec3f(0.0, sign(at.y - faceCenter.y), 0.0), gap.y < gap.z),
                          vec3f(sign(at.x - faceCenter.x), 0.0, 0.0), gap.x < min(gap.y, gap.z));
        let bevel = 1.0 - smoothstep(0.0005, 0.007 * width + 0.001, lip);
        let normal = normalize(n + 0.67 * bevel * side);
        h = Hit(t, basis * normal, at, k, id, bevel);
    }
    return h;
}
fn object(o: vec3f, d: vec3f) -> Hit {
    var h = Hit(60.0, vec3f(0.0), vec3f(0.0), 0.0, 0.0, 0.0);
    h = hopper(o, d, vec3f(-0.07, 0.15, -0.04), 0.62, vec3f(0.08, 1.0, 0.02), 0.28, 1.13, 1.0, h);
    h = hopper(o, d, vec3f(-0.54, -0.29, 0.34), 0.38, vec3f(-0.53, 0.81, 0.14), 0.26, 0.80, 2.0, h);
    h = hopper(o, d, vec3f(0.52, -0.22, 0.08), 0.44, vec3f(0.69, 0.79, -0.08), 0.43, 0.76, 3.0, h);
    h = hopper(o, d, vec3f(-0.13, -0.36, 0.40), 0.34, vec3f(-0.10, 0.94, 0.26), 0.31, 1.19, 4.0, h);
    h = hopper(o, d, vec3f(-0.37, -0.35, -0.36), 0.38, vec3f(-0.33, 0.85, -0.27), 0.54, 1.03, 5.0, h);
    h = hopper(o, d, vec3f(0.42, -0.02, 0.29), 0.22, vec3f(0.17, 0.94, 0.29), 0.31, 1.42, 6.0, h);
    h = hopper(o, d, vec3f(-0.39, -0.13, 0.49), 0.19, vec3f(-0.51, 0.82, 0.22), 0.29, 1.20, 7.0, h);
    return h;
}
fn room(d: vec3f) -> vec3f {
    let ceiling = smoothstep(0.02, 0.88, d.y);
    let softbox = smoothstep(-0.16, 0.21, d.y) * exp(-pow(abs((d.x + 0.38) / 0.47), 6.0));
    let kicker = exp(-pow(abs((d.z + 0.27) / 0.16), 4.0)) * smoothstep(-0.11, 0.51, d.x);
    return vec3f(0.22, 0.23, 0.25) + vec3f(0.32, 0.38, 0.46) * ceiling + vec3f(1.1, 1.03, 0.91) * softbox + vec3f(0.83, 0.9, 0.99) * kicker;
}
fn shade(uv: vec2f) -> vec3f {
    let motion = sin(u.time * 0.83);
    let v = normalize(vec3f(1.15 + 0.43 * motion, 1.47, 1.88));
    let right = normalize(cross(vec3f(0.0, 1.0, 0.0), v));
    let up = cross(v, right);
    let o = 4.7 * v + vec3f(0.0, -0.04, 0.0);
    let d = normalize(uv.x * right + uv.y * up - 4.7 * v);
    let h = object(o, d);
    let light = normalize(vec3f(-0.62, 1.0, 0.52));
    if (h.t > 59.0) {
        let t = (-0.65 - o.y) / d.y;
        let gp = o + t * d;
        var shadow = 0.0;
        for (var j: i32 = 0; j < 12; j = j + 1) {
            let a = f32(j) * 2.4 + 6.28318 * hash2(uv);
            let l = normalize(light + vec3f(0.23 * cos(a), 0.0, 0.23 * sin(a)) * sqrt((f32(j) + 0.5) / 12.0));
            if (object(gp + 0.003 * l, l).t < 59.0) { shadow = shadow + 1.0 / 12.0; }
        }
        return vec3f(0.067, 0.062, 0.066) * (0.85 + 0.22 * cloud(gp.xz * 2.0)) * (1.0 - 0.41 * shadow);
    }
    let world = o + h.t * d;
    let n = h.n;
    let visible = select(1.0, 0.55, object(world + 0.0025 * n, light).t < 59.0);
    let refl = reflect(d, n);
    let broad = cloud(h.p.xz * 3.7 + h.p.y * 4.0 + h.id);
    let stria = noise2(vec2f((h.p.y + 0.5 * max(abs(h.p.x), abs(h.p.z))) * 180.0, h.p.z * 8.0));
    let oxide = 144.0 + 9.0 * h.level + 54.0 * h.p.y + 46.0 * h.p.x - 63.0 * h.p.z + 59.0 * (broad - 0.5) + 19.0 * h.id;
    let cosT = sqrt(1.0 - (1.0 - pow(clamp(dot(-d, n), 0.0, 1.0), 2.0)) / (2.32 * 2.32));
    var film = vec3f(0.0);
    var norm = vec3f(0.0);
    for (var k: i32 = 0; k < 14; k = k + 1) {
        let nm = 403.0 + 23.0 * f32(k);
        let off = (nm - vec3f(612.0, 538.0, 457.0)) / vec3f(40.0, 31.0, 24.0);
        let sensitivity = exp(-0.5 * off * off);
        let phase = 12.56637 * 2.32 * oxide * cosT / nm;
        let reflectance = 0.037 + 0.59 * pow(max(0.0, 0.5 + 0.5 * cos(phase + 0.37)), 1.36);
        film = film + sensitivity * reflectance;
        norm = norm + sensitivity;
    }
    film = film / norm;
    let alloy = 0.06 + smoothstep(0.46, 0.69, broad) * 0.39 + 0.70 * h.exposed;
    let tint = mix(film, vec3f(0.69, 0.64, 0.55), clamp(alloy, 0.0, 0.92));
    let cavity = clamp(1.0 - 0.067 * h.level, 0.40, 1.0);
    let growthLine = select(h.p.y, max(abs(h.p.x), abs(h.p.z)), h.n.y > 0.67);
    let line = noise2(vec2f(growthLine * 224.0, h.p.z * 23.0 + h.id));
    let streak = noise2(vec2f(growthLine * 80.0, h.p.x * 8.0));
    let facet = normalize(n + (0.035 * (line - 0.5) + 0.043 * (streak - 0.5)) * vec3f(0.7, 0.3, 1.0));
    var env = room(reflect(d, facet));
    let wallShade = 0.71 + 0.29 * smoothstep(-0.20, 0.75, facet.y);
    env = env * wallShade;
    let lustre = 0.63 + 0.23 * line + 0.32 * streak;
    env = env * lustre;
    var col = tint * env * (0.53 + 0.47 * visible) * cavity;
    col = col + tint * (0.08 + 0.15 * max(0.0, dot(n, light))) * visible;
    return col * (0.88 + 0.19 * stria) + h.exposed * vec3f(0.12, 0.11, 0.09);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = frame(frag_coord) * 1.10;
    let jitter = vec2f(0.48, 0.27) / u.res.y;
    let c = 0.5 * (shade(p - jitter) + shade(p + jitter));
    let mapped = pow(max(c / (vec3f(0.96) + 0.41 * c), vec3f(0.0)), vec3f(0.4545));
    return finish(mapped);
}
