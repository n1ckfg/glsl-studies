// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-construction-lib-08-flemish-brick-bond
// Flemish bond | stepped solid wall with raked lime mortar.
// Ported from construction/lib/08_flemish_brick_bond.glsl.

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
fn box3(p: vec3f, c: vec3f, h: vec3f, r: f32) -> f32 {
    let q = abs(p - c) - h + r;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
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
// Full headers pass through the thickness of the wall. Two stretchers occupy
// the same depth on the intervening units. The cut-back end reveals the bond above.
const COURSE: f32 = 0.337;
const MODULE: f32 = 1.26;
fn rightEnd(row: i32) -> f32 {
    if (row < 2) { return 2.29; }
    if (row < 4) { return 1.88; }
    if (row < 6) { return 1.25; }
    return 0.62;
}
fn course(p: vec3f, row: i32) -> Hit {
    let y = (f32(row) + 0.5) * COURSE;
    let right = rightEnd(row);
    let left = -2.20;
    let off = left + 0.63 * f32(row % 2);
    let sampleX = clamp(p.x, left + 0.001, right - 0.001);
    let cell = floor((sampleX - off) / MODULE);
    let start = off + cell * MODULE;
    let phase = sampleX - start;
    let header = phase >= 0.84;
    let x0 = max(left, start + select(0.0, 0.84, header));
    let x1 = min(right, start + select(0.84, 1.26, header));
    let which = select(-1.0, 1.0, p.z > 0.0);
    let z = select(0.214 * which, 0.0, header);
    let halfZ = select(0.198, 0.411, header);
    let seed = hash(vec2f(cell * 3.0 + select(which * 0.17, 1.0, header), f32(row)));
    let c = vec3f(0.5 * (x0 + x1), y, z);
    let h = vec3f(max(0.008, 0.5 * (x1 - x0) - 0.016), COURSE * 0.5 - 0.017, halfZ + 0.008 * seed);
    var brickPoint = p - c;
    // Hand-moulded arrises wander slightly and acquire individual corner chips.
    brickPoint = vec3f(brickPoint.x,
        brickPoint.y + 0.0048 * sin(brickPoint.x * 17.0 + seed * 37.0) +
                       0.0035 * sin(brickPoint.z * 24.0 + seed * 18.0),
        brickPoint.z);
    brickPoint = vec3f(brickPoint.x, brickPoint.y,
        brickPoint.z + 0.005 * sin(brickPoint.x * 18.0 + seed * 14.0) * cos(brickPoint.y * 12.0));
    var d = box3(brickPoint, vec3f(0.0), h, 0.018 + 0.011 * seed);
    let nick = vec3f(select(-1.0, 1.0, seed > 0.48), 1.0, 1.0);
    let chip = (dot(brickPoint, nick) - dot(h, vec3f(1.0)) + 0.061 * seed) * 0.57735;
    d = max(d, chip);
    // Recessed mortar has its own face, bed and vertical joints.
    var mortar = box3(p, vec3f(0.5 * (left + right), y - 0.025, 0.0),
                      vec3f(0.5 * (right - left) - 0.032, COURSE * 0.5 - 0.029, 0.390), 0.009);
    let bed = box3(p, vec3f(0.5 * (left + right), y - COURSE * 0.5 + 0.001, 0.0),
                   vec3f(0.5 * (right - left) - 0.032, 0.019, 0.390), 0.006);
    mortar = min(mortar, bed);
    return nearer(Hit(d, select(1, 101, header) + i32(seed * 90.0)), Hit(mortar, 200));
}
fn model(p: vec3f) -> Hit {
    let r = clamp(i32(floor(p.y / COURSE)), 0, 6);
    var h = course(p, r);
    if (r > 0) { h = nearer(h, course(p, r - 1)); }
    if (r < 6) { h = nearer(h, course(p, r + 1)); }
    // The stair end is open above the shorter courses. Include the bounding
    // distance to their nearest lower step to avoid overstepping its nose.
    if (r >= 3 && p.x > rightEnd(r)) { h = nearer(h, course(p, 1)); }
    if (r >= 5 && p.x > rightEnd(r)) { h = nearer(h, course(p, 3)); }
    return h;
}
fn sampleFinish(p: vec3f, n: vec3f, id: i32) -> Finish {
    let uv = select(select(p.xy, p.zy, abs(n.x) > 0.65), p.xz, abs(n.y) > 0.65);
    let sand = noise(uv * 142.0);
    let coarse = grainNoise(uv * 23.0);
    if (id == 200) {
        let shell = smoothstep(0.74, 0.89, sand);
        return mkFinish(vec3f(0.72, 0.665, 0.535) * (0.80 + 0.20 * coarse) + 0.09 * shell, 0.91, 0.0, 0.55 * sand + 0.32 * coarse);
    }
    let seed = f32(id % 100) / 90.0;
    let fire = grainNoise(uv * 4.3 + seed * 21.0);
    let drag = noise(vec2f(uv.x * 13.0, uv.y * 79.0 + 3.4 * noise(uv * 4.0)));
    var clay = mix(vec3f(0.59, 0.236, 0.132), vec3f(0.80, 0.465, 0.273), 0.52 * seed + 0.48 * fire);
    if (id > 100) { clay = mix(clay, vec3f(0.30, 0.252, 0.236), 0.24 + 0.51 * fire); }
    let inclusions = smoothstep(0.76, 0.89, sand) * smoothstep(0.37, 0.66, coarse);
    let pits = smoothstep(0.70, 0.87, coarse + 0.12 * sand);
    clay = clay * (0.78 + 0.19 * fire + 0.11 * drag + 0.08 * sand - 0.17 * pits);
    return mkFinish(clay + 0.14 * inclusions, 0.77 + 0.13 * coarse, 0.0, 0.30 * sand + 0.31 * coarse + 0.24 * drag);
}
// Bounds limit intersection work and preserve silhouette detail against the floor.
fn interval(ro: vec3f, rd: vec3f, margin: f32, enter: ptr<function, f32>, leave: ptr<function, f32>) -> bool {
    let safeDir = select(vec3f(0.000001), rd, abs(rd) > vec3f(0.000001));
    let a = (vec3f(-2.35, -0.10, -0.58) - margin - ro) / safeDir;
    let b = (vec3f(2.45, 2.5, 0.58) + margin - ro) / safeDir;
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
    let eye = normalize(vec3f(3.25, 3.35, 8.7));
    let right = normalize(cross(vec3f(0.0, 1.0, 0.0), eye));
    let up = cross(eye, right);
    let film = clamp(u.res.y / max(1.0, u.res.x), 0.85, 1.0) * 2.20 * (screen.x * right + screen.y * up);
    let ro = vec3f(-0.02, 1.06, 0.0) + eye * 9.0 + film;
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
            t = t + max(0.0006, hit.d * 0.79);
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
        let c = vec3f(0.495, 0.466, 0.405) * (0.80 + 0.024 * grit + 0.21 * exp(-0.095 * dot(p.xz + vec2f(0.9, -1.3), p.xz + vec2f(0.9, -1.3))));
        f = mkFinish(c, 0.91, 0.0, 0.0);
        ao = 1.0 - 0.16 * exp(-2.7 * max(0.0, model(p).d));
    }
    let l = normalize(vec3f(-4.0, 5.4, 2.2));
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
    pixelSize = 2.0 * 2.20 / shorter;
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
