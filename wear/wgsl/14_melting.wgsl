// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-wear-lib-14-melting
// A thawing piece of ice on veined slate, with trapped air and a shallow melt pool.
// Ported from wear/lib/14_melting.glsl. u.time drives the melt.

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

fn finishVec(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

fn hash(v: vec2f) -> f32 {
    var p = fract(v.xyx * vec3f(0.1031, 0.1030, 0.0973));
    p = p + vec3f(dot(p, p.yzx + 33.33));
    return fract((p.x + p.y) * p.z);
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2f(1.0, 0.0)), f.x),
               mix(hash(i + vec2f(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

fn fbm(p_in: vec2f) -> f32 {
    let octave = mat2x2f(1.73, 1.12, -1.12, 1.73);
    var p = p_in;
    var value = 0.0;
    var weight = 0.53;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        value = value + weight * noise2(p);
        p = octave * p + vec2f(9.4, 17.1);
        weight = weight * 0.50;
    }
    return value;
}

fn gauss(v: f32) -> f32 { return exp(-v * v); }

fn pixel() -> f32 { return 2.0 / min(u.res.x, u.res.y); }

fn screenCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (fc - 0.5 * u.res) * pixel();
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn inside(d: f32) -> f32 { return 1.0 - smoothstep(-0.65 * pixel(), 0.65 * pixel(), d); }

fn box(p: vec2f, halfSize: vec2f, radius: f32) -> f32 {
    let d = abs(p) - halfSize + radius;
    return length(max(d, vec2f(0.0))) + min(max(d.x, d.y), 0.0) - radius;
}

fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let d = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - d * d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * i - (eta * d + sqrt(k)) * n;
}

fn stone(p: vec2f) -> vec3f {
    let fleck = fbm(p * 42.0);
    let strata = fbm(p * vec2f(3.3, 15.0));
    let vein = abs(sin(3.2 * p.y + 1.8 * p.x + 3.8 * fbm(p * 2.1) + 0.8 * strata));
    var c = mix(vec3f(0.185, 0.215, 0.223), vec3f(0.39, 0.404, 0.393), strata);
    c = c * (0.73 + 0.45 * fleck);
    c = c + vec3f(0.18, 0.157, 0.128) * exp(-vein * 40.0);
    return c;
}

fn studio(r: vec3f) -> vec3f {
    var c = mix(vec3f(0.067, 0.083, 0.096), vec3f(0.44, 0.57, 0.67), smoothstep(-0.5, 0.85, r.y));
    let left = dot(r, normalize(vec3f(-0.64, 0.72, 0.23)));
    let back = dot(r, normalize(vec3f(0.41, 0.43, -0.80)));
    c = c + vec3f(0.94, 1.02, 1.06) * smoothstep(0.82, 0.90, left);
    c = c + vec3f(1.01, 0.79, 0.51) * smoothstep(0.92, 0.975, back);
    c = c * (1.0 - 0.66 * smoothstep(0.89, 0.97, dot(r, normalize(vec3f(0.89, 0.24, 0.30)))));
    return c;
}

fn cameraRay(uv: vec2f, eye: vec3f, focus: vec3f, scale: f32) -> vec3f {
    let f = normalize(focus - eye);
    let right = normalize(cross(f, vec3f(0.0, 1.0, 0.0)));
    return normalize(f + scale * (right * uv.x + cross(right, f) * uv.y));
}

fn ice(p_in: vec3f, melt: f32) -> f32 {
    var p = p_in;
    let height = 0.86 - 0.22 * melt;
    p = vec3f(p.x + 0.033 * p.y + 0.024 * sin(5.1 * p.z + 2.1 * p.y), p.y, p.z);
    p = vec3f(p.x, p.y - 0.5 * height - 0.010, p.z);
    let bevel = 0.108 + 0.073 * melt + 0.012 * sin(5.0 * p.x - 3.0 * p.z);
    let d = abs(p) - vec3f(0.48, height * 0.5, 0.413) + bevel;
    return length(max(d, vec3f(0.0))) + min(max(d.x, max(d.y, d.z)), 0.0) - bevel;
}
fn iceNormal(p: vec3f, melt: f32) -> vec3f {
    let e = vec2f(0.0008, 0.0);
    return normalize(vec3f(ice(p + e.xyy, melt) - ice(p - e.xyy, melt),
                          ice(p + e.yxy, melt) - ice(p - e.yxy, melt),
                          ice(p + e.yyx, melt) - ice(p - e.yyx, melt)));
}
fn puddle(p_in: vec2f, melt: f32) -> f32 {
    let p = p_in - vec2f(0.15, -0.09);
    let a = atan2(p.y, p.x);
    let bound = 0.77 + 0.16 * melt + 0.078 * sin(3.0 * a + 0.7) + 0.061 * cos(5.0 * a - 1.4) + 0.036 * sin(7.0 * a);
    return length(p * vec2f(0.87, 1.09)) - bound;
}
fn ground(p: vec2f, ray: vec3f, melt: f32) -> vec3f {
    var dry = stone(p * 1.12) * vec3f(1.18, 1.04, 0.96);
    dry = mix(dry, vec3f(0.39, 0.433, 0.448), 0.32);
    let d = puddle(p, melt);
    let e = vec2f(0.002, 0.0);
    let grad = vec2f(puddle(p + e, melt) - puddle(p - e, melt), puddle(p + e.yx, melt) - puddle(p - e.yx, melt)) / 0.004;
    let n = normalize(vec3f(0.36 * grad.x * gauss(d / 0.020), 1.0, 0.36 * grad.y * gauss(d / 0.020)));
    let transmit = stone(p + refract_(ray, n, 0.75).xz * 0.017);
    var liquid = mix(0.7 * dry + 0.3 * transmit, studio(reflect(ray, n)), 0.086 + 0.53 * pow(1.0 - abs(dot(ray, n)), 3.0));
    liquid = liquid * vec3f(0.82, 0.91, 0.94);
    liquid = liquid + vec3f(0.30, 0.34, 0.31) * gauss(d / 0.008) * (0.19 + 0.81 * max(n.x - n.z, 0.0));
    var col = mix(dry, liquid, inside(d));
    let foot = box(p, vec2f(0.46, 0.388), 0.13);
    let shade = box(p - vec2f(0.13, -0.085), vec2f(0.50, 0.42), 0.13);
    col = col * (1.0 - 0.24 * exp(-max(shade, 0.0) * 4.6) - 0.35 * exp(-max(foot, 0.0) * 25.0));
    let meniscus = gauss((foot - 0.021) / 0.011) * smoothstep(-0.04, 0.55, p.x + p.y);
    col = col + vec3f(0.095, 0.123, 0.125) * meniscus;
    return mix(col, vec3f(0.31, 0.351, 0.365), smoothstep(3.0, 13.0, length(p)) * 0.89);
}
fn beyond(p: vec3f, ray: vec3f, melt: f32) -> vec3f {
    if (ray.y < -0.0001) {
        let floorColor = ground((p + ray * (-p.y / ray.y)).xz, ray, melt);
        return mix(vec3f(0.31, 0.351, 0.365), floorColor, smoothstep(0.0, 0.085, -ray.y));
    }
    return mix(vec3f(0.31, 0.351, 0.365), studio(ray) * 0.77, 0.56 * smoothstep(0.0, 0.22, ray.y));
}
fn sampleScene(uv: vec2f, melt: f32) -> vec3f {
    let eye = vec3f(2.13, 1.37, 3.13);
    let ray = cameraRay(uv, eye, vec3f(0.025, 0.29, 0.0), 0.253);
    let floorT = -eye.y / min(ray.y, -0.001);
    var t = max(0.0, length(eye) - 1.20);
    for (var i: i32 = 0; i < 66; i = i + 1) {
        let d = ice(eye + ray * t, melt);
        if (d < 0.0006 || t >= floorT || t > 6.0) { break; }
        t = t + d * 0.91;
    }
    let hit = eye + ray * t;
    if (t >= floorT || t > 6.0 || ice(hit, melt) > 0.0015) { return beyond(eye, ray, melt); }
    let normal = iceNormal(hit, melt);
    let insideRay = refract_(ray, normal, 1.0 / 1.309);
    var travel = 0.005;
    for (var i: i32 = 0; i < 78; i = i + 1) {
        let depth = -ice(hit + travel * insideRay, melt);
        if (depth < 0.0004) { break; }
        travel = travel + max(depth * 0.85, 0.0015);
    }
    var exitAt = hit + insideRay * travel;
    let exitN = iceNormal(exitAt, melt);
    var outRay = refract_(insideRay, -exitN, 1.309);
    if (dot(outRay, outRay) < 0.01) {
        let bounce = reflect(insideRay, -exitN);
        var span = 0.005;
        for (var i: i32 = 0; i < 40; i = i + 1) {
            let depth = -ice(exitAt + bounce * span, melt);
            if (depth < 0.0007) { break; }
            span = span + max(0.0015, 0.88 * depth);
        }
        exitAt = exitAt + span * bounce;
        let n2 = iceNormal(exitAt, melt);
        outRay = refract_(bounce, -n2, 1.309);
        if (dot(outRay, outRay) < 0.01) { outRay = bounce; }
    }
    var trans = beyond(exitAt + 0.003 * outRay, outRay, melt) * exp(-travel * vec3f(0.38, 0.13, 0.055));
    let mid = hit + insideRay * 0.54 * travel;
    let md = mid - vec3f(0.01, 0.32, 0.02);
    let cloud = exp(-dot(md * vec3f(4.1, 3.7, 4.2), md * vec3f(4.1, 3.7, 4.2)));
    let fog = fbm(mid.xz * 17.0 + mid.y * vec2f(3.0, -5.0));
    trans = mix(trans, vec3f(0.69, 0.798, 0.804), cloud * (0.21 + 0.57 * fog) * min(1.0, travel * 2.1));
    var bubbles = 0.0;
    for (var i: i32 = 0; i < 49; i = i + 1) {
        let id = vec2f(f32(i), 7.0);
        let center = vec3f((hash(id) - 0.5) * 0.53, 0.14 + 0.47 * hash(id + 7.8), (hash(id + 2.0) - 0.5) * 0.37);
        let along = clamp(dot(center - hit, insideRay), 0.0, travel);
        let offset = center - hit - along * insideRay;
        let radius = 0.005 + 0.019 * pow(hash(id + 5.6), 2.0);
        let rim = abs(length(offset) - radius);
        bubbles = bubbles + exp(-rim / max(0.0017, pixel() * 0.68)) * (0.22 + 0.32 * smoothstep(-0.01, 0.01, offset.y));
    }
    let f = 0.021 + 0.84 * pow(1.0 - max(dot(-ray, normal), 0.0), 4.5);
    let reflectDir = reflect(ray, normal);
    var col = mix(trans, studio(reflectDir), 0.072 + 0.83 * f);
    let ribbon = gauss((reflectDir.x + 0.34 * reflectDir.z + 0.34) / 0.14) * smoothstep(0.18, 0.59, reflectDir.y);
    col = col + vec3f(0.21, 0.23, 0.23) * ribbon;
    col = col + vec3f(0.48, 0.57, 0.57) * min(1.0, bubbles);
    col = col + vec3f(0.073, 0.10, 0.11) * min(travel, 1.0);
    return col;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let melt = 0.30 + 0.67 * (1.0 - exp(-0.18 * max(u.time, 0.0)));
    let p = screenCoord(frag_coord);
    let col = (sampleScene(p + pixel() * vec2f(-0.26, 0.17), melt) + sampleScene(p + pixel() * vec2f(0.26, -0.17), melt)) * 0.50;
    return finishVec(clamp(col, vec3f(0.0), vec3f(1.0)));
}
