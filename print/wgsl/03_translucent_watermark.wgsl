// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-print-lib-03-translucent-watermark
// Translucent watermark
// Ported from print/lib/03_translucent_watermark.glsl.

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

fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let ab = b - a;
    return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

fn cover(distanceToEdge: f32) -> f32 {
    let aa = max(fwidth(distanceToEdge) * 0.65, 0.0001);
    return 1.0 - smoothstep(-aa, aa, distanceToEdge);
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

fn device(p: vec2f) -> f32 {
    let eye = abs(length(p - vec2f(0.0, 0.419)) - 0.073);
    let qx = abs(p.x);
    let tapered = 0.018 + 0.013 * smoothstep(0.03, 0.45, 0.19 - p.y);
    let trunk = max(abs(qx - tapered), max(p.y - 0.349, -0.402 - p.y));
    let crossbar = segment(p, vec2f(-0.255, 0.246), vec2f(0.254, 0.260));
    let arm = vec2f(qx, p.y);
    var curve = abs(length(arm - vec2f(0.0, 0.012)) - 0.414);
    curve = max(curve, arm.y + 0.118);
    let crest = segment(arm, vec2f(0.295, -0.207), vec2f(0.409, -0.104));
    let barbed = segment(arm, vec2f(0.409, -0.104), vec2f(0.401, -0.246));
    let inside = segment(arm, vec2f(0.401, -0.246), vec2f(0.373, -0.215));
    let metal = min(min(eye, crossbar), min(trunk, min(curve, min(crest, min(barbed, inside))))) - 0.009;
    var cord = 2.0;
    for (var i: i32 = 0; i < 24; i = i + 1) {
        let t = f32(i) / 24.0;
        let uu = f32(i + 1) / 24.0;
        let a = vec2f(-0.115 + 0.151 * sin(8.4 * t + 0.6), 0.32 - 0.81 * t);
        let b = vec2f(-0.115 + 0.151 * sin(8.4 * uu + 0.6), 0.32 - 0.81 * uu);
        cord = min(cord, segment(p, a, b));
    }
    let ring = abs(length(p * vec2f(1.09, 0.93)) - 0.617) - 0.0068;
    return min(ring, min(metal, cord - 0.0064));
}

fn elevation(p: vec2f) -> f32 {
    return 0.055 + 0.041 * sin(1.8 * p.x - 0.33 * p.y) + 0.026 * p.y * p.y
         + 0.062 * exp(-pow(abs((p.x + 0.79 + 0.29 * p.y) / 0.32), 2.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let screen = sceneCoord(frag_coord);
    let eye = normalize(vec3f(0.14, 0.99, 0.47));
    let rt = normalize(cross(vec3f(0.0, 1.0, 0.0), eye));
    let up = cross(eye, rt);
    let o = eye * 4.5;
    let ray = normalize(-eye * 4.5 + screen.x * rt + screen.y * up);
    var t = -o.y / ray.y;
    var world = o + t * ray;
    for (var j: i32 = 0; j < 3; j = j + 1) {
        t = (elevation(world.xz) - o.y) / ray.y;
        world = o + t * ray;
    }
    let uv = rot(0.23) * vec2f(world.x, -world.z);
    let end = abs(uv.y - 0.03) - 1.04;
    let side = abs(uv.x + 0.03) - 1.35;
    let deckle = cloud(uv * 90.0) + 0.5 * noise2(uv * 380.0);
    let edge = max(end, side) + 0.018 * (deckle - 0.72) + 0.019 * (cloud(uv * 7.0) - 0.5);
    let window = 0.5 + 0.5 * tanh((1.0 - length((world.xz
                 - vec2f(-0.24 + 1.42 * sin(0.83 * u.time), 0.07)) * vec2f(0.87, 1.09))) * 4.1);
    let transmitted = 0.045 + 1.03 * window;
    let table = mix(vec3f(0.065, 0.067, 0.068), vec3f(0.90, 0.827, 0.635), window);
    let pulp = pulpMat(uv);
    let distortion = 0.011 * (cloud(uv * 13.0) - 0.5) + 0.002 * (noise2(uv * 113.0) - 0.5);
    let registerPos = uv + vec2f(distortion, distortion * 0.7);
    let wire = device(registerPos - vec2f(-0.12, 0.045));
    let laidCoord = (uv.y + 0.012 * uv.x + distortion * 0.51) * 38.0;
    let laid = exp(-pow(abs((fract(laidCoord + 0.5) - 0.5) / 0.115), 2.0));
    let chainCoord = (uv.x + 0.013 * sin(4.0 * uv.y) + 0.030) * 2.45;
    let chain = exp(-pow(abs((fract(chainCoord + 0.5) - 0.5) / 0.024), 2.0));
    let knot = chain * pow(0.5 + 0.5 * cos(laidCoord * 3.14159), 6.0);
    let drained = 1.0 - smoothstep(-0.005, 0.011, wire + 0.0022 * pulp.x);
    var mass = 1.26 + 0.47 * (cloud(uv * 9.0 + 0.4 * cloud(uv * 16.0)) - 0.5)
             + 0.16 * (pulp.x - 0.20) - 0.135 * laid - 0.235 * chain + 0.089 * knot - 0.545 * drained;
    mass = mass * (0.90 + 0.10 * smoothstep(-0.009, 0.035, -edge));
    let slope = vec2f(elevation(world.xz + vec2f(0.002, 0.0)) - world.y,
                      elevation(world.xz + vec2f(0.0, 0.002)) - world.y) / 0.002;
    let normal = normalize(vec3f(-slope.x, 1.0, -slope.y));
    let grazing = dot(normal, normalize(vec3f(-0.83, 0.53, -0.40)));
    let reflected = vec3f(0.239, 0.196, 0.143) * (1.0 + 0.24 * grazing + 0.043 * pulp.x - 0.050 * pulp.y);
    let transfer = exp(-mass * vec3f(0.89, 1.20, 1.64) / max(0.45, dot(normal, -ray)));
    let col = reflected + transmitted * transfer;
    let foldN = normalize(vec2f(0.78, -0.62));
    let fold = dot(uv, foldN) - 0.87;
    let originalCorner = uv - foldN * fold * 2.54;
    let originalEdge = max(abs(originalCorner.y - 0.03) - 1.04, abs(originalCorner.x + 0.03) - 1.35);
    let flapEdge = originalEdge + 0.025 * (deckle - 0.7);
    let flap = cover(max(fold, flapEdge));
    let secondLaid = pow(0.5 + 0.5 * cos((originalCorner.y + 0.012 * originalCorner.x) * 238.76), 6.0);
    let secondMass = 1.13 - 0.14 * secondLaid + 0.14 * cloud(originalCorner * 23.0);
    let folded = reflected * (0.91 + 0.08 * smoothstep(-0.25, 0.0, fold))
               + transmitted * transfer * exp(-secondMass * vec3f(0.89, 1.20, 1.64));
    var color = mix(table, col, cover(max(edge, fold)));
    color = color * (1.0 - 0.20 * exp(-abs(flapEdge - 0.009) * 87.0) * select(0.0, 1.0, fold < -0.02));
    color = mix(color, folded, flap);
    color = color + 0.030 * flap * exp(-abs(fold) * 98.0);
    let cc = max(color, vec3f(0.0));
    return finish(pow(cc / (0.93 + 0.16 * cc), vec3f(0.4545)));
}
