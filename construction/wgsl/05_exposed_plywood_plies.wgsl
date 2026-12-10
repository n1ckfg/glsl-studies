// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-construction-lib-05-exposed-plywood-plies
// Bent birch plywood | thirteen continuous cross-banded veneers.
// Ported from construction/lib/05_exposed_plywood_plies.glsl.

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

var<private> pixelSize: f32;

const PI: f32 = 3.14159265359;
const GROUND: f32 = -0.005;

struct Hit { d: f32, id: i32 };
struct Finish { pigment: vec3f, roughness: f32, metallic: f32, relief: f32 };

fn finishColor(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

fn nearer(a: Hit, b: Hit) -> Hit {
    if (a.d < b.d) { return a; }
    return b;
}
fn hash(p: vec2f) -> f32 {
    var q = fract(vec3f(p.xyx) * vec3f(0.1031, 0.11369, 0.13787));
    q = q + vec3f(dot(q, q.yzx + 19.19));
    return fract((q.x + q.y) * q.z);
}
fn noise(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2f(1.0, 0.0)), f.x),
               mix(hash(i + vec2f(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}
fn grainNoise(p: vec2f) -> f32 {
    return 0.58 * noise(p) + 0.29 * noise(p * 2.13 + 7.0) + 0.13 * noise(p * 4.43 - 3.0);
}
fn slab(d: f32, v: f32, h: f32) -> f32 {
    let q = vec2f(d, abs(v) - h);
    return min(max(q.x, q.y), 0.0) + length(max(q, vec2f(0.0)));
}
fn rot(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, s, -s, c);
}
fn mkFinish(pigment: vec3f, rough: f32, metal: f32, relief: f32) -> Finish {
    return Finish(clamp(pigment, vec3f(0.006), vec3f(1.0)), rough, metal, relief);
}
// g.x follows the fibres. A single distorted log volume is sampled on all cuts.
fn wood(g_in: vec3f, n: vec3f, lightWood: vec3f, lateWood: vec3f, seed: f32) -> Finish {
    var g = g_in + vec3f(0.71 * seed, 0.23 * seed, 0.09 * seed);
    // Swept fibres converge around a branch axis, then straighten along the board.
    let branch = vec2f((g.x - 0.95 - seed * 0.15) * 0.70, (g.y - 0.18) * 1.9);
    let knot = exp(-2.5 * dot(branch, branch));
    let sweep = 0.11 * sin(g.x * 0.87 + seed) + 0.049 * g.x + 0.084 * knot * sin(g.y * 4.1);
    g = vec3f(g.x, g.y, g.z + 0.26 * knot + 0.049 * g.x + 0.035 * sin(g.x * 2.3 + g.y));
    let section = vec2f(g.y + sweep, g.z + 0.86 + 0.065 * sin(g.x * 0.85)) * vec2f(1.0, 0.85);
    let radius = length(section);
    let variation = grainNoise(vec2f(g.x * 0.48, radius * 2.6) + seed);
    let cycle = radius * 15.3 + 0.59 * sin(radius * 9.0) + 0.67 * variation + 0.17 * noise(vec2f(radius * 32.0, g.x * 0.9));
    let growth = fract(cycle);
    let late = smoothstep(0.58, 0.91, growth) * (1.0 - smoothstep(0.91, 1.0, growth));
    let resolve = 1.0 - smoothstep(0.018, 0.065, pixelSize);
    let ray = atan2(section.y, section.x + 0.000001);
    let figure = grainNoise(vec2f(g.x * 0.81, radius * 21.7));
    let capillary = noise(vec2f(g.x * 12.0 + 0.7 * sin(radius * 27.0), radius * 152.0 + variation * 2.0));
    let fineFibre = grainNoise(vec2f(g.x * 4.2 + seed, radius * 121.0 + variation * 4.0));
    let curling = noise(vec2f(g.x * 1.7, radius * 37.0)) + noise(vec2f(g.x * 2.9, radius * 71.0));
    let vessel = smoothstep(0.68, 0.91, capillary) * (0.42 + 0.58 * smoothstep(0.52, 0.9, growth));
    var c = mix(lightWood, lateWood, 0.115 + 0.31 * figure + (0.12 + 0.10 * abs(n.x)) * late * resolve);
    c = c * (0.81 + 0.17 * variation + 0.10 * figure + 0.11 * fineFibre + 0.045 * (curling - 1.0));
    c = c * (1.0 - 0.13 * knot * smoothstep(0.40, 0.85, noise(vec2f(g.x * 12.0, radius * 24.0))));
    let end = abs(n.x);
    // Vessel mouths are short elliptical pores on the transverse cut.
    let poreCell = section * vec2f(113.0, 82.0);
    let cell = floor(poreCell);
    let center = 0.25 + 0.50 * vec2f(hash(cell + seed), hash(cell + seed + 18.0));
    let poreRadius = length((fract(poreCell) - center) * vec2f(0.86, 1.26));
    let pores = 1.0 - smoothstep(0.09, 0.27 + min(0.16, 10.0 * pixelSize), poreRadius);
    c = c * (1.0 - resolve * (0.105 * vessel + 0.21 * end * pores * (0.35 + 0.65 * late)));
    c = c * (1.0 - end * (0.065 + 0.08 * late));
    let medullary = smoothstep(0.80, 0.92, noise(vec2f(ray * 38.0, radius * 4.0 + 0.4 * g.x)));
    c = c + lightWood * 0.073 * medullary * (0.35 + 0.65 * end);
    return mkFinish(c, 0.39 + 0.13 * end + 0.08 * vessel, 0.0, 0.055 * late + 0.075 * vessel + 0.08 * fineFibre);
}
// A hinge leaf in its local, unrotated mounting plane.
fn leafPoint(p_in: vec3f, hand: f32) -> vec3f {
    var p = p_in;
    p = vec3f(p.x, p.y - 0.68, p.z);
    if (hand > 0.0) { p = vec3f(rot(-0.30) * p.xy, p.z); }
    p = vec3f(p.x * hand, p.y, p.z);
    return p;
}
// Section of a bent plywood shell. Its neutral line is two legs, two quadrants
// and a crown. Distance to that line indexes the veneers through both bends.
fn laminate(p: vec2f) -> f32 {
    var q = vec2f(abs(p.x), p.y);
    q = q - vec2f(0.84, 0.80);
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - 0.58;
}
fn fibreLength(p: vec2f) -> f32 {
    let q = vec2f(abs(p.x), p.y);
    var u: f32 = 0.0;
    if (q.x < 0.84 && q.y > 0.8) {
        u = q.x;
    } else if (q.y < 0.80) {
        u = 0.84 + 0.58 * PI * 0.5 + 0.80 - q.y;
    } else {
        u = 0.84 + 0.58 * atan2(q.x - 0.84, q.y - 0.80);
    }
    return sign(p.x) * u;
}
fn model(p: vec3f) -> Hit {
    let l = laminate(p.xy);
    var d = max(abs(l) - 0.182, -p.y);
    d = slab(d, p.z, 0.93) - 0.005;
    // The front is scarf-sanded locally into a succession of exposed veneers.
    let scallop = 0.19 * exp(-1.3 * (p.x - 0.25) * (p.x - 0.25));
    let bevel = p.z + scallop * (l / 0.182) - 0.93;
    d = max(d, bevel * 0.70);
    return Hit(d, 1);
}
fn sampleFinish(p: vec3f, n: vec3f, id: i32) -> Finish {
    let l = laminate(p.xy);
    let u = fibreLength(p.xy);
    let band = clamp((l + 0.183) / 0.366, 0.0, 0.99999) * 13.0;
    let sheet = floor(band);
    let parity = sheet - 2.0 * floor(sheet / 2.0);
    let less = parity < 0.5;
    let along = select(p.z, u, less);
    let across = select(u, p.z, less);
    let pores = noise(vec2f(along * 8.0 + sheet, across * 83.0));
    let ribbon = grainNoise(vec2f(along * 0.73, across * 12.0 + 0.54 * sin(along * 1.72)) + sheet);
    let exposed = 1.0 - smoothstep(0.170, 0.182, abs(l));
    let pale = vec3f(0.88, 0.73, 0.50);
    let russet = vec3f(0.62, 0.389, 0.205);
    let cutOrientation = abs(n.z) * parity;
    var c = mix(pale, russet, exposed * (0.13 + 0.64 * cutOrientation + 0.12 * hash(vec2f(sheet, 3.0))));
    let glue = 1.0 - smoothstep(0.023, 0.117 + min(0.15, pixelSize * 9.0), min(fract(band), 1.0 - fract(band)));
    c = c * (0.78 + 0.24 * ribbon + 0.09 * pores);
    c = mix(c, vec3f(0.32, 0.225, 0.14), glue * exposed * 0.62);
    return mkFinish(c, mix(0.32, 0.58, exposed), 0.0, 0.12 * ribbon + 0.12 * pores + 0.11 * glue);
}
// Bounds limit intersection work and preserve silhouette detail against the floor.
fn interval(ro: vec3f, rd: vec3f, margin: f32, enter: ptr<function, f32>, leave: ptr<function, f32>) -> bool {
    let safeDir = select(vec3f(0.000001), rd, abs(rd) > vec3f(0.000001));
    let a = (vec3f(-1.7, -0.12, -1.05) - margin - ro) / safeDir;
    let b = (vec3f(1.7, 1.68, 1.05) + margin - ro) / safeDir;
    let lo = min(a, b);
    let hi = max(a, b);
    *enter = max(0.0, max(lo.x, max(lo.y, lo.z)));
    *leave = min(hi.x, min(hi.y, hi.z));
    return *leave >= *enter;
}
fn surfaceNormal(p: vec3f) -> vec3f {
    let e = max(0.0007, pixelSize * 0.12);
    let k = vec2f(1.0, -1.0) * e;
    return normalize(k.xyy * model(p + k.xyy).d + k.yyx * model(p + k.yyx).d +
                     k.yxy * model(p + k.yxy).d + k.xxx * model(p + k.xxx).d);
}
fn shadow(p: vec3f, l: vec3f) -> f32 {
    var start: f32 = 0.0;
    var end: f32 = 0.0;
    if (!interval(p, l, 0.95, &start, &end)) { return 1.0; }
    var t = max(0.018, start);
    var visible = 1.0;
    for (var i: i32 = 0; i < 76; i = i + 1) {
        if (t > end) { break; }
        let d = model(p + l * t).d;
        if (d < 0.001) { return 0.0; }
        visible = min(visible, 4.0 * d / max(0.025, t));
        t = t + clamp(d * 0.9, 0.009, 0.48);
    }
    return smoothstep(0.0, 1.0, visible);
}
fn occlusion(p: vec3f, n: vec3f) -> f32 {
    var blocked = 0.0;
    var w = 1.0;
    for (var i: i32 = 1; i <= 4; i = i + 1) {
        let d = 0.038 * f32(i * i);
        blocked = blocked + w * max(0.0, (d - model(p + n * d).d) / d);
        w = w * 0.54;
    }
    return clamp(1.0 - 0.43 * blocked, 0.28, 1.0);
}
// Large light cards and a dark studio horizon make metal curvature legible.
fn studio(r: vec3f, rough: f32) -> vec3f {
    let sky = smoothstep(-0.25, 0.91, r.y);
    var env = mix(vec3f(0.10, 0.095, 0.099), vec3f(0.63, 0.72, 0.84), sky);
    let card = dot(r, normalize(vec3f(-0.75, 0.75, 0.50)));
    let edge = 0.085 + 0.45 * rough;
    env = env + vec3f(2.6, 2.25, 1.78) * smoothstep(0.52 - edge, 0.52 + edge, card) *
          (1.0 - smoothstep(0.65 - edge, 0.65 + edge, abs(r.x + 0.38 * r.z)));
    env = env + vec3f(1.55, 1.75, 2.1) * smoothstep(0.70 - edge, 0.70 + edge, dot(r, normalize(vec3f(0.8, 0.42, -0.56))));
    return env;
}
fn renderSample(screen: vec2f) -> vec3f {
    let eye = normalize(vec3f(2.3, 3.0, 7.8));
    let right = normalize(cross(vec3f(0.0, 1.0, 0.0), eye));
    let up = cross(eye, right);
    let film = clamp(u.res.y / max(1.0, u.res.x), 0.85, 1.0) * 1.82 * (screen.x * right + screen.y * up);
    let ro = vec3f(0.0, 0.77, 0.0) + eye * 9.0 + film;
    let rd = normalize(-eye + film * 0.019);
    let floorT = (GROUND - ro.y) / rd.y;
    var nearT: f32 = 0.0;
    var farT: f32 = 0.0;
    var t: f32 = 0.0;
    var found = false;
    var hit = Hit(1.0, 0);
    if (interval(ro, rd, 0.0, &nearT, &farT)) {
        t = nearT;
        for (var i: i32 = 0; i < 156; i = i + 1) {
            if (t > min(floorT, farT)) { break; }
            hit = model(ro + t * rd);
            if (hit.d < max(0.00075, pixelSize * 0.10)) { found = true; break; }
            t = t + max(0.0006, hit.d * 0.76);
        }
    }
    let p = ro + rd * select(floorT, t, found);
    var n = vec3f(0.0, 1.0, 0.0);
    var f = mkFinish(vec3f(0.0), 0.0, 0.0, 0.0);
    var ao = 1.0;
    if (found) {
        n = surfaceNormal(p);
        f = sampleFinish(p, n, hit.id);
        ao = occlusion(p, n);
        // Object-space finite differences keep detail continuous at silhouettes.
        let tangent = normalize(cross(n, select(vec3f(1.0, 0.0, 0.0), vec3f(0.0, 1.0, 0.0), abs(n.y) < 0.8)));
        let bitangent = cross(n, tangent);
        let delta = clamp(pixelSize * 0.62, 0.002, 0.016);
        let du = sampleFinish(p + delta * tangent, n, hit.id).relief - f.relief;
        let dv = sampleFinish(p + delta * bitangent, n, hit.id).relief - f.relief;
        n = normalize(n - 0.0027 * (du * tangent + dv * bitangent) / delta);
    } else {
        let grit = grainNoise(p.xz * 4.3);
        let c = vec3f(0.35, 0.39, 0.39) * (0.80 + 0.024 * grit + 0.21 * exp(-0.095 * dot(p.xz + vec2f(0.9, -1.3), p.xz + vec2f(0.9, -1.3))));
        f = mkFinish(c, 0.91, 0.0, 0.0);
        ao = 1.0 - 0.16 * exp(-2.7 * max(0.0, model(p).d));
    }
    let l = normalize(vec3f(-3.0, 5.0, 4.0));
    let v = -rd;
    let h = normalize(l + v);
    let nl = max(0.0, dot(n, l));
    let nv = clamp(dot(n, v), 0.01, 1.0);
    var vis = 1.0;
    if (nl > 0.0) {
        let origin = p + n * 0.006;
        vis = 0.52 * shadow(origin, normalize(l + vec3f(-0.065, 0.0, 0.055))) +
              0.48 * shadow(origin, normalize(l + vec3f(0.075, 0.02, -0.045)));
    }
    let bounce = 0.21 + 0.29 * max(n.y, 0.0) + 0.14 * max(dot(n, normalize(vec3f(0.8, 0.1, -0.6))), 0.0);
    let base = pow(f.pigment, vec3f(2.2));
    let diffuse = base * (1.0 - f.metallic) * (bounce * vec3f(0.88, 0.95, 1.08) * ao +
                  nl * vis * vec3f(1.12, 1.02, 0.88) * 1.10);
    let fres = 0.034 + 0.966 * pow(1.0 - nv, 5.0);
    let F = mix(vec3f(fres), mix(base, vec3f(1.0), 0.35 * pow(1.0 - nv, 4.0)), f.metallic);
    let nh = max(dot(n, h), 0.0);
    let rough = f.roughness;
    let reflected = studio(reflect(rd, n), rough);
    let spec = F * (reflected * mix(0.26, 1.0, f.metallic) * mix(0.48, 1.0, ao)
                 + vis * nl * (1.4 - rough) * pow(nh, mix(130.0, 9.0, rough)));
    return diffuse + spec;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let shorter = max(1.0, min(u.res.x, u.res.y));
    pixelSize = 2.0 * 1.82 / shorter;
    // WebGPU fragment y is top-down; GLSL gl_FragCoord is bottom-up.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let zoom = select(1.0, 0.4, u.cam_mode == 1);
    let uv = (2.0 * fc - u.res) / shorter * zoom;
    let jitter = vec2f(0.47, 0.27) / shorter;
    var c = 0.5 * (renderSample(uv - jitter) + renderSample(uv + jitter));
    // Gentle shoulder retains the pale grain and polished highlights.
    c = c / (1.0 + 0.27 * c);
    return finishColor(pow(max(c, vec3f(0.0)), vec3f(1.0 / 2.2)));
}
