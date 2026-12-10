// Filmic curve by Krzysztof Narkowicz. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-mechanical-lib-08-universal-joint
// Universal joint | orthogonal trunnions and articulated yokes
// Ported from mechanical/lib/08_universal_joint.glsl.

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
fn foldSector(p: vec2f, count: f32) -> vec2f {
    let a0 = azimuth(p) + PI / count;
    let a = a0 - (TAU / count) * floor(a0 / (TAU / count)) - PI / count;
    return length(p) * vec2f(cos(a), sin(a));
}

const ROLL: f32 = 0.530;
const CAMERA: vec3f = vec3f(1.38, -3.25, 2.15);
const TARGET: vec3f = vec3f(0.03, 0.0, 0.79);
const BOUNDS_MIN: vec3f = vec3f(-2.03, -0.79, 0.0);
const BOUNDS_MAX: vec3f = vec3f(1.94, 1.37, 1.55);
const FRAME: vec2f = vec2f(4.24, 2.65);
const FLOOR_TINT: vec3f = vec3f(0.185, 0.155, 0.136);

fn blend(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}
fn yoke(q: vec3f, outputSide: bool) -> vec2f {
    // x points along the shaft. The two ears straddle the cross along local y.
    let x = q.x;
    let across = abs(q.y);
    let r = length(q.yz);
    let taper = smoothstep(0.08, 0.82, x);
    let earCentre = mix(0.449, 0.313, taper);
    let outline = segment(q.xz, vec2f(0.0), vec2f(0.73, 0.0)) - 0.250 - 0.038 * taper;
    let ear = extrude(outline + 0.034, abs(across - earCentre) - (0.079 + 0.061 * taper)) - 0.034;
    let socket = roundDisk(vec3f(q.yz, x - 0.917), 0.396, 0.214, 0.062);
    var forging = blend(ear, socket, 0.165);
    let cupSeat = length(q.xz) - 0.163;
    forging = max(forging, -cupSeat);
    let face = min(across - 0.527, 0.211 - length(q.xz));
    forging = max(forging, face);
    var piece = vec2f(forging, select(OXIDE, ALLOY, face > forging - 0.002));
    var shaft = roundDisk(vec3f(q.yz, x - 1.48), select(0.317, 0.266, outputSide), 0.49, 0.023);
    if (outputSide) {
        // Longitudinal slip splines terminate at a turned shoulder.
        let spline = foldSector(q.yz, 14.0);
        let notch = segment(spline, vec2f(0.251, 0.0), vec2f(0.32, 0.0)) - 0.024;
        shaft = max(shaft, -max(notch, 1.38 - x));
    } else {
        shaft = max(shaft, 0.232 - r);
    }
    piece = unite(piece, vec2f(shaft, select(OXIDE, STEEL, outputSide)));
    // Cap, circlip with opening, and the two drilled plier lugs.
    let cap = vec3f(q.xz, across - 0.474);
    piece = unite(piece, vec2f(roundDisk(cap, 0.159, 0.080, 0.011), STEEL));
    let uv = q.xz;
    var clip = max(abs(length(uv) - 0.143) - 0.014, min(uv.x + 0.08, 0.027 - abs(uv.y)));
    let lug = vec2f(uv.x + 0.119, abs(uv.y) - 0.050);
    clip = min(clip, length(lug) - 0.027);
    clip = max(clip, 0.010 - length(lug));
    clip = extrude(clip, abs(across - 0.554) - 0.007);
    return unite(piece, vec2f(clip, OXIDE));
}
fn scene(p_in: vec3f) -> vec2f {
    let p = vec3f(p_in.x, p_in.y, p_in.z - 0.557);
    let left = yoke(vec3f(-p.x, p.y, p.z), false);
    let axis = turn(-0.54) * p.xy;
    let right = yoke(vec3f(axis.x, p.z, axis.y), true);
    // One trunnion pair lies on y, the other on z, irrespective of shaft angle.
    let yPin = roundDisk(vec3f(p.xz, p.y), 0.139, 0.460, 0.025);
    let zPin = roundDisk(p, 0.139, 0.460, 0.025);
    let spider = blend(min(yPin, zPin), length(p) - 0.229, 0.078);
    var crossPiece = vec2f(spider, ALLOY);
    let seal = min(roundDisk(vec3f(p.xz, abs(p.y) - 0.322), 0.177, 0.023, 0.012),
                   roundDisk(vec3f(p.xy, abs(p.z) - 0.322), 0.177, 0.023, 0.012));
    crossPiece = unite(crossPiece, vec2f(seal, RUBBER));
    // Grease fitting on the cross feeds the four cup bearings.
    let greaseAxis = normalize(vec3f(0.78, -0.54, 0.34));
    let side = normalize(cross(greaseAxis, vec3f(0.0, 0.0, 1.0)));
    let nozzle = vec3f(dot(p, side), dot(p, cross(greaseAxis, side)), dot(p, greaseAxis));
    let base = extrude(hexagon(nozzle.xy, 0.048), abs(nozzle.z - 0.237) - 0.032);
    let head = min(roundDisk(vec3f(nozzle.xy, nozzle.z - 0.282), 0.031, 0.029, 0.008),
                   length(nozzle - vec3f(0.0, 0.0, 0.312)) - 0.042);
    crossPiece = unite(crossPiece, vec2f(min(base, head), BRASS));
    return unite(unite(left, right), crossPiece);
}
fn toolPhase(p: vec3f, m: f32) -> f32 {
    return select(dot(p, vec3f(59.0, 93.0, 121.0)), p.x * 209.0 + p.y * 29.0, m == STEEL);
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
