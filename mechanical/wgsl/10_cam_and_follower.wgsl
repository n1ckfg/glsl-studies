// Filmic curve by Krzysztof Narkowicz. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-mechanical-lib-10-cam-and-follower
// Cam and follower | roller tappet on a pear-shaped cam
// Ported from mechanical/lib/10_cam_and_follower.glsl.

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
const TAU: f32 = 6.28318531;
const STEEL: f32 = 1.0;
const BRASS: f32 = 2.0;
const OXIDE: f32 = 3.0;
const ALLOY: f32 = 4.0;
const RUBBER: f32 = 5.0;
const ENAMEL: f32 = 6.0;
const GROUND: f32 = 7.0;
const POLISHED: f32 = 8.0;

fn turn(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}
fn azimuth(p: vec2f) -> f32 {
    return atan2(p.y, p.x + 1.0e-8);
}
fn squared(v: f32) -> f32 { return v * v; }
fn extrude(shape: f32, ends: f32) -> f32 {
    let d = vec2f(shape, ends);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}
fn box2(p: vec2f, b: vec2f) -> f32 {
    let v = abs(p) - b;
    return length(max(v, vec2f(0.0))) + min(max(v.x, v.y), 0.0);
}
fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let axis = b - a;
    return length(p - a - axis * clamp(dot(p - a, axis) / dot(axis, axis), 0.0, 1.0));
}
fn hexagon(p: vec2f, apothem: f32) -> f32 {
    return max(abs(p.x), dot(abs(p), vec2f(0.5, 0.8660254))) - apothem;
}
fn roundDisk(p: vec3f, radius: f32, halfWidth: f32, bevel: f32) -> f32 {
    return extrude(length(p.xy) - (radius - bevel), abs(p.z) - (halfWidth - bevel)) - bevel;
}
fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(b, a, a.x < b.x);
}
// Revolved profile of a socket-head fastener, including the recessed hex keyway.
fn socketScrew(p: vec3f, r: f32, h: f32) -> f32 {
    let head = roundDisk(p, r, h, 0.12 * r);
    let socket = extrude(hexagon(p.xy, 0.45 * r), 0.10 * h - p.z);
    return max(head, -socket);
}
fn foldSector(p: vec2f, count: f32) -> vec2f {
    let a0 = azimuth(p) + PI / count;
    let a = a0 - (TAU / count) * floor(a0 / (TAU / count)) - PI / count;
    return length(p) * vec2f(cos(a), sin(a));
}

const ROLL: f32 = -0.050;
const CAMERA: vec3f = vec3f(1.32, -1.99, 3.75);
const TARGET: vec3f = vec3f(-0.12, 0.18, 0.26);
const BOUNDS_MIN: vec3f = vec3f(-1.48, -1.46, 0.0);
const BOUNDS_MAX: vec3f = vec3f(1.02, 1.95, 0.90);
const FRAME: vec2f = vec2f(3.15, 3.05);
const FLOOR_TINT: vec3f = vec3f(0.094, 0.130, 0.128);
const centre: vec2f = vec2f(-0.39, -0.53);
const tip: vec2f = vec2f(0.15, 0.155);
const roller: vec2f = vec2f(0.15, 0.704);

fn camOutline(p: vec2f) -> f32 {
    let baseRadius: f32 = 0.808;
    let noseRadius: f32 = 0.324;
    let e0 = tip - centre;
    let distanceBetween = length(e0);
    let e = e0 / distanceBetween;
    let q = p - centre;
    let x = dot(q, e);
    let y = abs(dot(q, vec2f(-e.y, e.x)));
    let k = (baseRadius - noseRadius) / distanceBetween;
    let s = sqrt(1.0 - k * k);
    let u = s * x - k * y;
    if (u < 0.0) { return length(q) - baseRadius; }
    if (u > s * distanceBetween) { return length(p - tip) - noseRadius; }
    return k * x + s * y - baseRadius;
}
fn scene(p: vec3f) -> vec2f {
    let q = p.xy - centre;
    let at = p.xy - roller;
    let profile = camOutline(p.xy);
    var cam = extrude(profile + 0.015, abs(p.z - 0.406) - 0.128) - 0.015;
    let sector = foldSector(turn(0.21) * q, 3.0);
    let holes = length(sector - vec2f(0.482, 0.0)) - 0.112;
    cam = max(cam, -holes);
    let track = max(abs(p.z - 0.406) - 0.121, abs(profile + 0.020) - 0.022);
    // A shallow turned recess leaves an uninterrupted hardened contact rim.
    let relief = max(profile + 0.103, 0.511 - p.z);
    cam = max(cam, -relief);
    var part = vec2f(cam, select(STEEL, POLISHED, track < 0.001));
    // One casting carries the cam bearing and both sides of the follower guide.
    var plate = segment(p.xy, centre, vec2f(0.20, 1.40)) - 0.289;
    plate = min(plate, box2(p.xy - vec2f(0.15, 1.40), vec2f(0.49, 0.18)));
    part = unite(part, vec2f(extrude(plate + 0.032, abs(p.z - 0.086) - 0.052) - 0.032, ENAMEL));
    part = unite(part, vec2f(roundDisk(vec3f(q, p.z - 0.350), 0.248, 0.224, 0.022), OXIDE));
    part = unite(part, vec2f(socketScrew(vec3f(q, p.z - 0.575), 0.141, 0.053), STEEL));
    part = unite(part, vec2f(roundDisk(vec3f(at, p.z - 0.408), 0.225, 0.118, 0.014), POLISHED));
    // Twin cheeks retain the roller between the tines of the translating tappet.
    let cheek = segment(at, vec2f(0.0), vec2f(0.0, 0.226)) - 0.083;
    part = unite(part, vec2f(extrude(cheek + 0.012, abs(abs(p.z - 0.409) - 0.152) - 0.018) - 0.012, OXIDE));
    part = unite(part, vec2f(socketScrew(vec3f(at, p.z - 0.589), 0.073, 0.032), STEEL));
    let lateral = vec2f(at.x, p.z - 0.409);
    let stem = roundDisk(vec3f(lateral, p.y - 1.386), 0.066, 0.478, 0.009);
    part = unite(part, vec2f(stem, POLISHED));
    let collar = roundDisk(vec3f(lateral, p.y - 0.953), 0.148, 0.036, 0.009);
    part = unite(part, vec2f(collar, OXIDE));
    let angle = azimuth(lateral);
    let pitch: f32 = 0.068;
    let hRaw = p.y - 0.980 - angle * pitch / TAU + 0.5 * pitch;
    let hMod = hRaw - pitch * floor(hRaw / pitch);
    let helix = length(vec2f(length(lateral) - 0.102, hMod - 0.5 * pitch)) - 0.014;
    part = unite(part, vec2f(max(helix, abs(p.y - 1.12) - 0.150), STEEL));
    var guide = roundDisk(vec3f(lateral, p.y - 1.41), 0.20, 0.147, 0.019);
    guide = min(guide, extrude(box2(vec2f(at.x, p.z - 0.212), vec2f(0.236, 0.077)), abs(p.y - 1.41) - 0.147) - 0.018);
    part = unite(part, vec2f(max(guide, 0.089 - length(lateral)), ENAMEL));
    let bush = roundDisk(vec3f(lateral, p.y - 1.41), 0.119, 0.167, 0.010);
    part = unite(part, vec2f(max(bush, 0.069 - length(lateral)), BRASS));
    let feet = vec2f(abs(at.x) - 0.365, p.y - 1.41);
    return unite(part, vec2f(socketScrew(vec3f(feet, p.z - 0.181), 0.072, 0.029), OXIDE));
}
fn toolPhase(p: vec3f, m: f32) -> f32 {
    return select(dot(p, vec3f(55.0, 188.0, 91.0)), length(p.xy - centre) * 217.0, m == STEEL);
}
// The studio is evaluated in reflection space. Large rectangular cards give
// polished curved surfaces continuous bands and distinguish adjacent facets.
fn card(r: vec3f, direction: vec3f, halfSize: vec2f, blur: f32) -> f32 {
    let w = normalize(direction);
    let uu = normalize(cross(vec3f(0.0, 0.0, 1.0), w));
    let v = cross(w, uu);
    let forward = dot(r, w);
    let q = vec2f(dot(r, uu), dot(r, v)) / max(forward, 0.01);
    return (1.0 - smoothstep(-blur, blur, box2(q, halfSize))) * smoothstep(0.05, 0.25, forward);
}
fn studio(r: vec3f, rough: f32) -> vec3f {
    let b = 0.065 + rough * 0.65;
    var c = mix(vec3f(0.055, 0.070, 0.090), vec3f(0.44, 0.51, 0.61), smoothstep(-0.16, 1.0, r.z));
    c = c * (1.0 - 0.60 * card(r, vec3f(0.7, -0.85, 0.29), vec2f(1.22, 0.44), b));
    c = c + vec3f(3.3, 2.98, 2.65) * card(r, vec3f(-0.68, -0.54, 1.05), vec2f(0.91, 0.34), b);
    c = c + vec3f(1.38, 1.76, 2.1) * card(r, vec3f(0.65, 0.76, 0.68), vec2f(0.34, 1.04), b);
    c = c + vec3f(1.25, 1.19, 1.0) * card(r, vec3f(0.45, -1.0, 0.15), vec2f(0.66, 0.055), b);
    return c;
}
fn normalAt(p: vec3f) -> vec3f {
    let e = vec2f(0.0011, 0.0);
    return normalize(vec3f(
        scene(p + e.xyy).x - scene(p - e.xyy).x,
        scene(p + e.yxy).x - scene(p - e.yxy).x,
        scene(p + e.yyx).x - scene(p - e.yyx).x));
}
fn visibility(p: vec3f) -> f32 {
    let light = normalize(vec3f(-0.64, -0.51, 1.2));
    var shadow = 1.0;
    var t = 0.024;
    for (var j: i32 = 0; j < 38; j = j + 1) {
        let d = scene(p + light * t).x;
        shadow = min(shadow, 5.0 * d / t);
        if (d < 0.0008 || t > 4.0) { break; }
        t = t + clamp(d, 0.012, 0.32);
    }
    return clamp(shadow, 0.0, 1.0);
}
fn nearbyReflection(p: vec3f, ray: vec3f, environment: vec3f) -> vec3f {
    var t = 0.015;
    for (var k: i32 = 0; k < 32; k = k + 1) {
        let q = p + ray * t;
        let h = scene(q);
        if (h.x < 0.0013) {
            let n = normalAt(q);
            var albedo = vec3f(0.50, 0.57, 0.64);
            if (h.y == BRASS || h.y == GROUND) { albedo = vec3f(0.68, 0.35, 0.11); }
            if (h.y == OXIDE || h.y == RUBBER) { albedo = vec3f(0.079, 0.097, 0.105); }
            if (h.y == ENAMEL) { albedo = vec3f(0.046, 0.15, 0.14); }
            let key = max(dot(n, normalize(vec3f(-0.64, -0.51, 1.2))), 0.0);
            let bounce = albedo * (0.16 + 0.35 * key + 0.45 * studio(reflect(ray, n), 0.38));
            return mix(environment, bounce, 0.78 * (1.0 - smoothstep(0.35, 1.35, t)));
        }
        t = t + max(0.004, h.x * 0.87);
        if (t > 1.35) { break; }
    }
    return environment;
}
fn exposure(c: vec3f) -> vec3f {
    let x = clamp(c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14), vec3f(0.0), vec3f(1.0));
    return pow(x, vec3f(0.454545));
}
fn render(samplePos: vec2f, pixel: f32) -> vec3f {
    let eye = normalize(CAMERA);
    let right = normalize(cross(vec3f(0.0, 0.0, 1.0), eye));
    let up = cross(eye, right);
    let zoom = select(1.0, 0.4, u.cam_mode == 1);
    let uv = turn(-ROLL) * (samplePos - u.res * 0.5) * pixel * zoom;
    let origin = TARGET + eye * 6.5 + right * uv.x + up * uv.y;
    let ray = -eye;
    let floorT = -origin.z / ray.z;
    // Slab intersection bounds both the primary march and the empty background.
    let a = (BOUNDS_MIN - origin) / ray;
    let b = (BOUNDS_MAX - origin) / ray;
    let enter = min(a, b);
    let leave = max(a, b);
    var t = max(0.0, max(enter.x, max(enter.y, enter.z)));
    let stop = min(floorT, min(leave.x, min(leave.y, leave.z)));
    var hit = vec2f(1.0, 0.0);
    for (var k: i32 = 0; k < 140; k = k + 1) {
        if (t > stop) { break; }
        hit = scene(origin + ray * t);
        if (hit.x < 0.00065) { break; }
        t = t + max(hit.x * 0.85, 0.0003);
    }
    let object = t <= stop && hit.x < 0.00065;
    let p = origin + ray * select(floorT, t, object);
    let n = select(vec3f(0.0, 0.0, 1.0), normalAt(p), object);
    let shadow = visibility(p + n * 0.004);
    var ao = 1.0;
    for (var j: i32 = 1; j <= 3; j = j + 1) {
        let s = 0.055 * f32(j * j);
        ao = ao - max(0.0, s - scene(p + n * s).x) / s * (0.22 / f32(j));
    }
    ao = clamp(ao, 0.32, 1.0);
    let key = max(0.0, dot(n, normalize(vec3f(-0.64, -0.51, 1.2))));
    if (!object) {
        let pool = p.xy - vec2f(-1.50, -0.60);
        let falloff = exp(-0.071 * dot(pool, pool));
        let tooth = fract(52.9829189 * fract(dot(samplePos, vec2f(0.06711056, 0.00583715))));
        return exposure(FLOOR_TINT * (0.44 + 0.61 * falloff) * (0.29 + 0.71 * shadow) * ao * (0.985 + 0.030 * tooth));
    }
    var tint = vec3f(0.56, 0.61, 0.65);
    var rough: f32 = 0.20;
    var metal: f32 = 0.94;
    if (hit.y == BRASS) { tint = vec3f(0.76, 0.365, 0.116); rough = 0.24; }
    if (hit.y == OXIDE) { tint = vec3f(0.090, 0.119, 0.139); rough = 0.32; }
    if (hit.y == ALLOY) { tint = vec3f(0.72, 0.75, 0.76); rough = 0.29; }
    if (hit.y == RUBBER) { tint = vec3f(0.034, 0.038, 0.041); rough = 0.64; metal = 0.03; }
    if (hit.y == ENAMEL) { tint = vec3f(0.044, 0.146, 0.14); rough = 0.40; metal = 0.2; }
    if (hit.y == GROUND) { tint = vec3f(0.82, 0.65, 0.40); rough = 0.40; }
    if (hit.y == POLISHED) { tint = vec3f(0.69, 0.73, 0.76); rough = 0.065; }
    // Machining lay is attached to the part; suppress it below screen resolution.
    let lay = toolPhase(p, hit.y);
    let filtering = 1.0 - smoothstep(0.7, 2.8, pixel * 215.0);
    let grain = sin(lay) * filtering;
    rough = rough + 0.014 * grain;
    let facing = max(dot(n, eye), 0.0);
    let fresnel = pow(1.0 - min(facing, 1.0), 5.0);
    let reflection = reflect(ray, n);
    // Finite studio distance produces gradients across even perfectly flat faces.
    let lookup = normalize(reflection + vec3f(0.24 * p.xy, 0.14 * (p.z - 0.4)));
    var reflected = studio(lookup, rough);
    let de = vec3f(0.001, 0.0, 0.0);
    let grad = vec3f(
        toolPhase(p + de.xyy, hit.y) - lay,
        toolPhase(p + de.yxy, hit.y) - lay,
        toolPhase(p + de.yyx, hit.y) - lay);
    var tangent = cross(n, grad);
    let axisWeight = smoothstep(0.002, 0.045, length(tangent));
    tangent = tangent / max(length(tangent), 0.0001);
    let halfVector = normalize(eye + normalize(vec3f(-1.5, -1.7, 2.1) - 0.22 * p));
    let brushed = exp(-squared(dot(tangent, halfVector) / 0.23)) * axisWeight;
    let turned = select(0.0, 1.0, hit.y == STEEL || hit.y == ALLOY || hit.y == BRASS);
    reflected = reflected + turned * brushed * vec3f(0.42, 0.37, 0.30) * (0.22 + 0.78 * key);
    // A nearby wall blocks the studio reflection inside bores, pockets and races.
    var blocked = 1.0;
    for (var j: i32 = 1; j <= 3; j = j + 1) {
        let distanceAlong = 0.064 * f32(j * j);
        let clearance = scene(p + n * 0.005 + reflection * distanceAlong).x;
        blocked = min(blocked, smoothstep(-0.04, 0.32, clearance / distanceAlong));
    }
    reflected = reflected * (0.38 + 0.62 * blocked);
    if (hit.y == POLISHED || hit.y == STEEL) {
        let clarity = select(0.36, 0.78, hit.y == POLISHED);
        reflected = mix(reflected, nearbyReflection(p + n * 0.008, reflection, reflected), clarity);
    }
    let f0 = mix(vec3f(0.042), tint, metal);
    let spec = reflected * mix(f0, vec3f(0.91), fresnel);
    let diffuse = tint * (1.0 - 0.80 * metal) * (0.28 + 0.84 * key * (0.19 + 0.81 * shadow));
    let c = (diffuse + spec * (0.49 + 0.51 * shadow)) * ao * (1.0 + 0.009 * grain);
    return exposure(c * 0.89);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let resolution = max(u.res, vec2f(1.0));
    let pixel = max(FRAME.x / resolution.x, FRAME.y / resolution.y);
    // WebGPU fragment y is top-down; GLSL gl_FragCoord is bottom-up.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let a = render(fc + vec2f(-0.24, 0.19), pixel);
    let b = render(fc + vec2f(0.24, -0.19), pixel);
    return finish((a + b) * 0.5);
}
