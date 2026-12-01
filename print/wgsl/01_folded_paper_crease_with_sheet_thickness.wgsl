// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-print-lib-01-folded-paper-crease-with-sheet-thickness
// Folded paper crease with sheet thickness
// Ported from print/lib/01_folded_paper_crease_with_sheet_thickness.glsl.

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

fn sceneCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / min(u.res.y, u.res.x * 0.9);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn hash2(cell: vec2f) -> f32 {
    let v = vec2u(vec2i(floor(cell)));
    var n = (v.x * 1597334677u) ^ (v.y * 3812015801u);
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
    return 0.52 * noise2(p) + 0.27 * noise2(p * 2.13 + 5.0)
         + 0.14 * noise2(p * 4.37 - 9.0) + 0.07 * noise2(p * 9.17);
}

fn rot(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}

fn pulpMat(uv: vec2f) -> vec2f {
    var height = 0.0;
    var occlusion = 0.0;
    for (var sheet: i32 = 0; sheet < 3; sheet = sheet + 1) {
        let q = rot(0.29 + 1.08 * f32(sheet)) * uv * vec2f(54.0, 116.0)
              + vec2f(f32(sheet) * 15.37);
        let cell = floor(q);
        let f = fract(q) - 0.5;
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            let id = cell + vec2f(f32(j), 0.0);
            let seed = hash2(id + vec2f(19.0, 37.0));
            let offset = vec2f(0.37 * (seed - 0.5), 0.70 * (hash2(id + 81.0) - 0.5));
            let t = f - vec2f(f32(j), 0.0) - offset;
            let s = clamp(t.x / (0.33 + 0.53 * seed), -1.0, 1.0);
            let dy = t.y - s * (hash2(id + 9.0) - 0.5) * 0.45
                   - 0.075 * sin(3.0 * s + seed * 5.0);
            let radius = (0.08 + 0.11 * seed) * sqrt(max(0.0, 1.0 - s * s));
            let ribbon = clamp(1.0 - abs(dy) / max(0.005, radius), 0.0, 1.0);
            height = height + ribbon * (0.15 + 0.20 * seed);
            occlusion = occlusion + exp(-pow(abs((dy + 0.13) / 0.085), 2.0))
                      * (1.0 - s * s) * 0.14;
        }
    }
    return vec2f(height, occlusion);
}

fn bumpAngle() -> f32 {
    return 0.36 + 0.25 * sin(u.time * 0.86) + 0.29 * u.open;
}

fn section(p: vec3f) -> vec3f {
    let a = bumpAngle();
    let radius = 0.093 + 0.012 * sin(2.8 * p.z);
    let center = vec2f(-0.75, radius + 0.008);
    let q = p.xy - center;
    let start = vec2f(-sin(a), cos(a)) * radius;
    let tangent = vec2f(cos(a), sin(a));
    var s = clamp(dot(q - start, tangent), 0.0, 1.60 + 0.035 * p.z);
    var curvature = 0.0;
    for (var i: i32 = 0; i < 3; i = i + 1) {
        curvature = 0.045 * sin(s * 2.8 + p.z * 1.7) * smoothstep(0.05, 0.55, s)
                  + 0.048 * (0.43 + p.z) * pow(s / 1.60, 3.0);
        let err = q - start - s * tangent - vec2f(0.0, curvature);
        let velocity = tangent + vec2f(0.0, 0.126 * cos(s * 2.8 + p.z * 1.7) * smoothstep(0.05, 0.55, s)
                      + 0.090 * (0.43 + p.z) * pow(s / 1.60, 2.0));
        s = clamp(s + dot(err, velocity) / dot(velocity, velocity), 0.0, 1.60 + 0.035 * p.z);
    }
    let delta = q - start - s * tangent - vec2f(0.0, curvature);
    let upper = length(delta);
    let lo = clamp(q.x, 0.0, 1.87);
    let lower = length(q - vec2f(lo, -radius));
    var ang = atan2(q.y, q.x);
    if (ang < 0.0) { ang = ang + 6.2831853; }
    let ar = clamp(ang, 1.5707963 + a, 4.712389);
    let arc = length(q - radius * vec2f(cos(ar), sin(ar)));
    if (arc < min(lower, upper)) {
        return vec3f(arc, (4.712389 - ar) * radius, 0.0);
    }
    return select(vec3f(lower, -lo, 2.0),
                  vec3f(upper, (3.14159 - a) * radius + s, 1.0), upper < lower);
}

fn sheet(p: vec3f) -> f32 {
    let hit = section(p);
    let side = 0.68 + 0.014 * sin(p.x * 7.0)
             + 0.0027 * (noise2(vec2f(p.x * 190.0, 3.0)) - 0.5);
    let thickness = 0.0105 + 0.0037 * exp(-pow(abs((hit.y - 0.17) / 0.16), 2.0));
    return max(hit.x - thickness, abs(p.z) - side);
}

fn traceStock(o: vec3f, d: vec3f, limit: f32) -> f32 {
    var t = 0.0;
    for (var j: i32 = 0; j < 140; j = j + 1) {
        let dist = sheet(o + t * d);
        if (dist < 0.00042 || t > limit) { break; }
        t = t + max(0.00038, 0.86 * dist);
    }
    return t;
}

fn renderPaper(screen: vec2f, fc: vec2f) -> vec3f {
    let v = normalize(vec3f(-0.60, 0.68, 1.98));
    let r = normalize(cross(vec3f(0.0, 1.0, 0.0), v));
    let up = cross(v, r);
    let o = 4.5 * v + vec3f(0.04, 0.28, 0.0);
    let d = normalize(-4.5 * v + screen.x * r + screen.y * up);
    let floorT = (-0.008 - o.y) / d.y;
    let t = traceStock(o, d, floorT);
    let p = o + min(t, floorT) * d;
    let light = normalize(vec3f(-0.83, 1.35, -0.30));
    let isPaper = t < floorT;
    var n = vec3f(0.0, 1.0, 0.0);
    var base = vec3f(0.205, 0.184, 0.157);
    if (isPaper) {
        let e = 0.0009;
        n = normalize(vec3f(
            sheet(p + vec3f(e, 0.0, 0.0)) - sheet(p - vec3f(e, 0.0, 0.0)),
            sheet(p + vec3f(0.0, e, 0.0)) - sheet(p - vec3f(0.0, e, 0.0)),
            sheet(p + vec3f(0.0, 0.0, e)) - sheet(p - vec3f(0.0, 0.0, e))));
        let sec = section(p);
        let uv = vec2f(sec.y, p.z);
        let pulp = pulpMat(uv);
        let stress = exp(-pow(abs((sec.y - 0.17) / 0.15), 2.0));
        let flake = noise2(uv * vec2f(110.0, 240.0));
        let angle = bumpAngle();
        let rad = 0.093 + 0.012 * sin(2.8 * p.z);
        let radial = normalize(p.xy - vec2f(-0.75, rad + 0.008));
        let exterior = select(
            select(-n.y, dot(n.xy, vec2f(-sin(angle), cos(angle))), sec.z == 1.0),
            dot(n.xy, radial), sec.z == 0.0);
        let coating = smoothstep(0.40, 0.78, exterior);
        let indigo = vec3f(0.069, 0.15, 0.245) * (0.80 + 0.21 * cloud(uv * 8.0));
        base = mix(vec3f(0.81, 0.735, 0.578), indigo, coating)
             * (0.96 + 0.055 * cloud(uv * 10.0) + 0.040 * pulp.x - 0.035 * pulp.y);
        if (abs(n.z) > 0.72) {
            let fiber = pulpMat(vec2f(sec.y, p.y * 1.4)).x;
            let middle = exp(-pow(sec.x / 0.0047, 2.0));
            base = mix(vec3f(0.81, 0.73, 0.55), vec3f(0.46, 0.385, 0.275),
                       0.45 * middle + 0.25 * fiber);
        } else {
            let tangent = normalize(cross(vec3f(0.0, 0.0, 1.0), n));
            let h = pulp.x;
            let grad = vec2f(pulpMat(uv + vec2f(0.002, 0.0)).x - h,
                             pulpMat(uv + vec2f(0.0, 0.002)).x - h);
            n = normalize(n - 0.14 * (grad.x * tangent + grad.y * vec3f(0.0, 0.0, 1.0))
                          * (1.0 - 0.50 * stress));
            let craze = noise2(vec2f(sec.y * 270.0, p.z * 15.0)) * 0.68 + 0.32 * flake;
            let broken = stress * smoothstep(0.57, 0.82, craze);
            base = mix(base, vec3f(0.75, 0.68, 0.52), broken * coating * 0.42);
            base = base * (0.94 + 0.16 * pulp.x - 0.095 * pulp.y);
        }
    }
    var vis = 0.0;
    for (var j: i32 = 0; j < 9; j = j + 1) {
        let a = 2.4 * f32(j) + 6.28 * hash2(fc);
        let l = normalize(light + vec3f(cos(a), 0.0, sin(a)) * 0.21
                * sqrt((f32(j) + 0.5) / 9.0));
        vis = vis + select(0.0, 1.0 / 9.0, traceStock(p + n * 0.0028, l, 1.6) >= 1.6);
    }
    var localAO = 1.0;
    for (var j: i32 = 1; j <= 3; j = j + 1) {
        let reach = 0.035 * f32(j * j);
        localAO = localAO - max(0.0, 1.0 - max(0.0, sheet(p + n * reach)) / reach)
                * (0.16 / f32(j));
    }
    return base * (localAO * (0.32 + 0.17 * max(0.0, n.y))
                 + 0.66 * vis * max(dot(n, light), 0.0))
         + select(vec3f(0.0), vec3f(0.018, 0.014, 0.009) * max(0.0, -n.y), isPaper);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = sceneCoord(frag_coord) * 0.99;
    let j = vec2f(0.47, 0.25) / u.res.y;
    let c = 0.5 * (renderPaper(uv - j, fc) + renderPaper(uv + j, fc));
    let cc = max(c, vec3f(0.0));
    return finish(pow(cc / (0.95 + 0.22 * cc), vec3f(0.4545)));
}
