// Filmic curve by Krzysztof Narkowicz. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-mechanical-lib-09-telescoping-tube-with-collar
// Telescoping tube with collar | knurled locking sleeve
// Ported from mechanical/lib/09_telescoping_tube_with_collar.glsl.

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
fn box2(p: vec2f, b: vec2f) -> f32 {
    let v = abs(p) - b;
    return length(max(v, vec2f(0.0))) + min(max(v.x, v.y), 0.0);
}
fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(b, a, a.x < b.x);
}
fn foldSector(p: vec2f, count: f32) -> vec2f {
    let a0 = azimuth(p) + PI / count;
    let a = a0 - (TAU / count) * floor(a0 / (TAU / count)) - PI / count;
    return length(p) * vec2f(cos(a), sin(a));
}

const ROLL: f32 = 0.570;
const CAMERA: vec3f = vec3f(1.88, -3.02, 1.91);
const TARGET: vec3f = vec3f(0.02, 0.0, 0.54);
const BOUNDS_MIN: vec3f = vec3f(-2.24, -0.64, 0.0);
const BOUNDS_MAX: vec3f = vec3f(2.22, 0.64, 1.25);
const FRAME: vec2f = vec2f(4.33, 2.59);
const FLOOR_TINT: vec3f = vec3f(0.158, 0.152, 0.168);

fn tube(r: f32, x: f32, a: f32, b: f32, outer: f32, inner: f32, bevel: f32) -> f32 {
    let q = vec2f(r - (inner + outer) * 0.5, x - (a + b) * 0.5);
    return box2(q, vec2f(0.5 * (outer - inner), 0.5 * (b - a)) - bevel) - bevel;
}
fn scene(p_in: vec3f) -> vec2f {
    let p = vec3f(p_in.x, p_in.y, p_in.z - 0.562);
    let r = length(p.yz);
    let x = p.x;
    let ang = azimuth(p.yz);
    let section = min(min(p.z + 0.03, -p.y), x + 0.46);
    let barrel = tube(r, x, -2.13, -0.04, 0.442, 0.347, 0.011);
    var part = vec2f(max(barrel, section), select(OXIDE, ALLOY, section > barrel - 0.002));
    let middle = tube(r, x, -0.74, 1.31, 0.295, 0.227, 0.009);
    // Etched graduations on the sliding tube follow its cylindrical surface.
    let index = floor((x - 0.32) / 0.078 + 0.5);
    let tickRaw = x - 0.32 + 0.039;
    let tick = abs((tickRaw - 0.078 * floor(tickRaw / 0.078)) - 0.039);
    let indexMod = index - 5.0 * floor(index / 5.0);
    let tickArc = select(0.25, 0.48, indexMod < 0.1);
    let etched = x > 0.29 && x < 1.18 && tick < 0.0045 && abs(ang - 2.28) < tickArc;
    part = unite(part, vec2f(middle, select(STEEL, OXIDE, etched)));
    part = unite(part, vec2f(tube(r, x, 0.92, 2.14, 0.210, 0.158, 0.009), ALLOY));
    let lip = tube(r, x, 1.17, 1.33, 0.312, 0.211, 0.010);
    part = unite(part, vec2f(lip, OXIDE));
    let ferrule = tube(r, x, -0.45, -0.09, 0.478, 0.345, 0.013);
    part = unite(part, vec2f(max(ferrule, section), ALLOY));
    // Slotted collet compresses against the inner tube under the tapered nut.
    let colletOuter = 0.371 + 0.037 * clamp((0.15 - x) / 0.30, 0.0, 1.0);
    var collet = tube(r, x, -0.27, 0.21, colletOuter, 0.301, 0.008);
    let slot = foldSector(p.yz, 6.0);
    collet = max(collet, -max(abs(slot.y) - 0.015, -0.16 - x));
    part = unite(part, vec2f(collet, BRASS));
    // Geometric crossed knurl with flattened crests and relieved border lands.
    let diamond = min(abs(sin(36.0 * x + 13.0 * ang)), abs(sin(36.0 * x - 13.0 * ang)));
    let knurl = 0.019 * smoothstep(0.04, 0.69, diamond);
    let gripBand = smoothstep(-0.285, -0.247, x) * (1.0 - smoothstep(0.116, 0.152, x));
    let outer = 0.539 + gripBand * knurl - 0.073 * smoothstep(0.149, 0.262, x);
    var lock = tube(r, x, -0.319, 0.271, outer, colletOuter + 0.010, 0.012);
    let window = min(-p.y - 0.105, p.z - 0.115);
    lock = max(lock, window);
    part = unite(part, vec2f(lock, select(OXIDE, ALLOY, window > -0.001)));
    let seal = tube(r, x, 0.207, 0.275, 0.391, 0.296, 0.010);
    return unite(part, vec2f(seal, RUBBER));
}
fn toolPhase(p: vec3f, m: f32) -> f32 {
    return select(p.x * 225.0, azimuth(p.yz - vec2f(0.0, 0.562)) * 89.0, m == STEEL);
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
