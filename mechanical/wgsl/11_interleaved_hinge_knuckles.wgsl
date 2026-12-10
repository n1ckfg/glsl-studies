// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-mechanical-lib-11-interleaved-hinge-knuckles
// Five-knuckle butt hinge | unseated wood screw and drawn steel pin.
// Ported from mechanical/lib/11_interleaved_hinge_knuckles.glsl.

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
fn box3(p: vec3f, c: vec3f, h: vec3f, r: f32) -> f32 {
    let q = abs(p - c) - h + r;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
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
fn model(p: vec3f) -> Hit {
    var hit = Hit(10.0, 0);
    for (var side: i32 = 0; side < 2; side = side + 1) {
        let hand = select(1.0, -1.0, side == 0);
        let q = leafPoint(p, hand);
        var timber = box3(q, vec3f(0.85, -0.42, 0.0), vec3f(0.66, 0.255, 1.50), 0.032);
        var leaf = box3(q, vec3f(0.828, -0.125, 0.0), vec3f(0.59, 0.050, 1.36), 0.047);
        // All three pilot holes continue into the backing. One screw is partly withdrawn.
        let index = clamp(round(q.z / 0.93), -1.0, 1.0);
        let s = q - vec3f(select(0.60, 0.97, abs(index) > 0.1), 0.0, index * 0.93);
        let r = length(s.xz);
        leaf = max(leaf, -(r - (0.052 + 0.075 * clamp((s.y + 0.164) / 0.095, 0.0, 1.0))));
        timber = max(timber, -(r - 0.048));
        hit = nearer(hit, Hit(timber, side + 1));
        // Round to the nearest knuckle owned by this leaf, including from outside its end.
        let lane = clamp(round(((q.z + 1.055) / 0.525 - f32(side)) * 0.5), 0.0, select(1.0, 2.0, side == 0));
        let center = -1.055 + (2.0 * lane + f32(side)) * 0.525;
        {
            let b = q - vec3f(0.0, 0.0, center);
            let outer = slab(length(b.xy) - 0.212, b.z, 0.239) - 0.006;
            let bore = length(b.xy) - 0.104;
            let socket = max(outer, -bore);
            let strap = box3(b, vec3f(0.151, -0.125, 0.0), vec3f(0.165, 0.049, 0.236), 0.010);
            leaf = min(leaf, min(socket, strap));
        }
        hit = nearer(hit, Hit(leaf, 3 + side));
        let lift = select(0.0, 0.32, side == 1 && index == 1.0);
        let sy = s.y - lift;
        let neck = slab(r - 0.043, sy + 0.255, 0.132);
        let threadPhase = sy / 0.036 + atan2(s.z, s.x + 0.000001) / (2.0 * PI);
        let thread = slab(r - (0.046 + 0.010 * (1.0 - abs(2.0 * fract(threadPhase) - 1.0))), sy + 0.25, 0.12);
        let taper = clamp((sy + 0.174) / 0.095, 0.0, 1.0);
        let headTop = -0.074 + 0.009 * (1.0 - clamp(r * r / 0.0137, 0.0, 1.0));
        let head = max(r - (0.052 + 0.065 * taper), max(-0.175 - sy, sy - headTop));
        let slot = box3(vec3f(rot(0.41 + index * 0.63) * s.xz, sy), vec3f(0.0, 0.0, -0.064), vec3f(0.105, 0.018, 0.035), 0.002);
        hit = nearer(hit, Hit(min(min(neck, thread), max(head, -slot)), 5));
    }
    let b = p - vec3f(0.0, 0.68, 0.16);
    let pin = slab(length(b.xy) - 0.100, b.z, 1.48);
    let crown = slab(length(b.xy) - 0.147, b.z - 1.48, 0.022) - 0.009;
    return nearer(hit, Hit(min(pin, crown), 6));
}
fn sampleFinish(p: vec3f, n: vec3f, id: i32) -> Finish {
    if (id <= 2) {
        let q = leafPoint(p, select(1.0, -1.0, id == 1));
        return wood(q.zyx, n.zyx, vec3f(0.59, 0.337, 0.156), vec3f(0.24, 0.108, 0.052), f32(id));
    }
    let q = leafPoint(p, select(1.0, -1.0, id == 3));
    let lines = noise(vec2f(q.z * 6.0, (q.x + q.y * 0.45) * 235.0));
    let tarnish = 0.72 * grainNoise(p.xz * 5.3 + p.y * 0.3) + 0.28 * grainNoise(p.xz * 19.0);
    var brass = mix(vec3f(0.56, 0.36, 0.135), vec3f(0.92, 0.73, 0.405), 0.36 + 0.52 * tarnish);
    let dirt = smoothstep(0.57, 0.82, tarnish);
    brass = mix(brass, vec3f(0.27, 0.29, 0.18), dirt * 0.23);
    let agedBronze = mix(vec3f(0.34, 0.255, 0.155), vec3f(0.61, 0.54, 0.36), 0.30 + 0.55 * tarnish);
    let c = select(select(vec3f(0.63, 0.655, 0.64), agedBronze, id == 4), brass, id == 3);
    return mkFinish(c * (0.935 + 0.11 * lines), select(0.26 + 0.15 * tarnish, 0.19, id == 6), 0.93, 0.09 * lines);
}
// Bounds limit intersection work and preserve silhouette detail against the floor.
fn interval(ro: vec3f, rd: vec3f, margin: f32, enter: ptr<function, f32>, leave: ptr<function, f32>) -> bool {
    let safeDir = select(vec3f(0.000001), rd, abs(rd) > vec3f(0.000001));
    let a = (vec3f(-1.7, -0.10, -1.7) - margin - ro) / safeDir;
    let b = (vec3f(1.8, 1.65, 1.87) + margin - ro) / safeDir;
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
    let eye = normalize(vec3f(2.3, 5.6, 6.9));
    let right = normalize(cross(vec3f(0.0, 1.0, 0.0), eye));
    let up = cross(eye, right);
    let film = clamp(u.res.y / max(1.0, u.res.x), 0.85, 1.0) * 1.80 * (screen.x * right + screen.y * up);
    let ro = vec3f(0.0, 0.48, 0.06) + eye * 9.0 + film;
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
            t = t + max(0.0006, hit.d * 0.90);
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
        let c = vec3f(0.23, 0.267, 0.277) * (0.80 + 0.024 * grit + 0.21 * exp(-0.095 * dot(p.xz + vec2f(0.9, -1.3), p.xz + vec2f(0.9, -1.3))));
        f = mkFinish(c, 0.91, 0.0, 0.0);
        ao = 1.0 - 0.16 * exp(-2.7 * max(0.0, model(p).d));
    }
    let l = normalize(vec3f(-4.0, 6.0, 3.0));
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
    pixelSize = 2.0 * 1.80 / shorter;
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
