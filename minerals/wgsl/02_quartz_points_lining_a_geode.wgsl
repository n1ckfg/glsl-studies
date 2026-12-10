// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-02-quartz-points-lining-a-geode
// Quartz points lining a geode
// Ported from minerals/lib/02_quartz_points_lining_a_geode.glsl. The GLSL study used
// uTime; the standard Uniforms block adds grayscale/macro modes.
// randCell uses the two multiply/xorshift rounds of Austin Appleby's public-domain
// fmix32 from MurmurHash3: https://github.com/aappleby/smhasher/blob/master/src/MurmurHash3.cpp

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

const TAU: f32 = 6.28318530718;
fn rot(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }

fn randCell(id: vec2f) -> f32 {
    let k = vec2u(vec2i(floor(id)));
    var b: u32 = (k.x * 1664525u + 1013904223u) ^ (k.y * 747796405u);
    b = (b ^ (b >> 16u)) * 2246822519u;
    b = (b ^ (b >> 13u)) * 3266489917u;
    return f32(b >> 8u) / 16777216.0;
}
fn field(p: vec2f) -> f32 {
    let k = floor(p);
    var s = fract(p);
    s = s * s * (3.0 - 2.0 * s);
    return mix(mix(randCell(k), randCell(k + vec2f(1.0, 0.0)), s.x),
               mix(randCell(k + vec2f(0.0, 1.0)), randCell(k + 1.0), s.x), s.y);
}
fn stone(p_in: vec2f) -> f32 {
    let octave = mat2x2f(1.82, 1.07, -1.07, 1.82);
    var p = p_in;
    var v = 0.55 * field(p);
    p = octave * p + 8.3;
    v = v + 0.26 * field(p);
    p = octave * p + 5.7;
    v = v + 0.13 * field(p);
    return v + 0.06 * field(octave * p);
}
fn pixel() -> f32 { return 2.0 / min(u.res.x, u.res.y); }
fn inside(d: f32, w: f32) -> f32 { return 1.0 - smoothstep(-w, w, d); }

fn sceneCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / min(u.res.x, u.res.y);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let d = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - d * d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * i - (eta * d + sqrt(k)) * n;
}

struct Clip {
    top: f32,
    bottom: f32,
    face: vec3f,
};
fn clipPlane(xy: vec2f, n: vec3f, offset: f32, c_in: Clip) -> Clip {
    var c = c_in;
    let room = offset - dot(xy, n.xy);
    if (abs(n.z) < 0.00001) {
        if (room < 0.0) { c.bottom = 10000.0; }
    } else if (n.z > 0.0) {
        let z = room / n.z;
        if (z < c.top) {
            c.top = z;
            c.face = n;
        }
    } else {
        c.bottom = max(c.bottom, room / n.z);
    }
    return c;
}

fn rim(q: vec2f) -> f32 {
    let a = atan2(q.y, q.x);
    return length(q) - (0.87 + 0.082 * cos(3.0 * a - 0.5) + 0.051 * sin(4.0 * a) + 0.027 * cos(7.0 * a));
}
struct Prism {
    root: vec3f,
    axis: vec3f,
    w: f32,
    len: f32,
};
fn prism(id: vec2f) -> Prism {
    let a = randCell(id + 3.0);
    let b = randCell(id + 19.0);
    let xy = (id + 0.18 + 0.64 * vec2f(a, b)) / 8.0;
    let edge = rim(xy);
    let basin = sqrt(max(0.035, 1.0 - pow(clamp(1.0 + edge / 0.87, 0.0, 1.0), 2.0)));
    let root = vec3f(xy, -0.48 * basin + 0.04 * a);
    let axis = normalize(vec3f(-xy * (0.95 + 0.43 * b) + 0.68 * vec2f(randCell(id - 9.0) - 0.5, a - 0.5), basin + 0.14 + 0.41 * a));
    let w = (0.043 + 0.043 * pow(a, 1.4)) * (0.83 + 0.24 * smoothstep(-0.66, -0.22, edge));
    let len = w * (1.28 + 2.03 * b);
    return Prism(root, axis, w, len);
}

fn study(p: vec2f) -> vec3f {
    let q = rot(-0.22) * (p - vec2f(0.01, 0.095)) / vec2f(1.18, 0.825);
    let edge = rim(q);
    let grain = stone(q * 72.0);
    let front = edge + 0.017 * (grain - 0.5);
    let rear = rim(q + vec2f(0.072, 0.22));
    var table = vec3f(0.27, 0.253, 0.239) * (0.95 + 0.05 * field(p * 67.0));
    table = table * (1.0 - 0.48 * exp(-max(0.0, rim(q + vec2f(0.105, 0.255))) * 13.0));
    let crust = mix(vec3f(0.145, 0.134, 0.143), vec3f(0.488, 0.41, 0.334), stone(q * 19.0) * 0.56 + grain * 0.44);
    var color = mix(table, crust * (0.69 + 0.23 * q.y + 0.34 * grain), inside(rear - 0.043, pixel()));
    let rind = inside(front - 0.057, pixel());
    color = mix(color, crust + vec3f(0.14, 0.105, 0.082), rind);
    let rindQuartz = mix(vec3f(0.52, 0.50, 0.51), vec3f(0.79, 0.74, 0.66), grain);
    color = mix(color, rindQuartz, inside(front + 0.012, 0.007));
    var bed = mix(vec3f(0.19, 0.143, 0.212), vec3f(0.40, 0.306, 0.43), stone(q * 42.0));
    let granular = q * 46.0;
    var nearest = 9.0;
    var flare = 0.0;
    for (var y: i32 = -1; y <= 1; y = y + 1) {
        for (var x: i32 = -1; x <= 1; x = x + 1) {
            let id = floor(granular) + vec2f(f32(x), f32(y));
            let d = granular - id - vec2f(randCell(id), randCell(id + 6.0));
            let dist = dot(d, d);
            if (dist < nearest) {
                nearest = dist;
                let facet = floor(atan2(d.y, d.x) * 0.96 + 5.0);
                flare = randCell(id + facet * vec2f(31.0, 7.0));
            }
        }
    }
    bed = mix(bed, vec3f(0.38, 0.28, 0.44), 0.25) * (0.62 + 0.67 * flare);
    bed = bed + 0.12 * pow(flare, 7.0);
    color = mix(color, bed, inside(front + 0.055, 0.012));
    if (front > 0.010) { return color; }
    let home = floor(q * 8.0);
    var hit = vec3f(q, -5.0);
    var normal = vec3f(0.0, 0.0, 1.0);
    var thickness = 0.0;
    var seed = 0.0;
    var elevation = 0.0;
    var owner = vec2f(-99.0);
    for (var j: i32 = -3; j <= 3; j = j + 1) {
        for (var i: i32 = -3; i <= 3; i = i + 1) {
            let id = home + vec2f(f32(i), f32(j));
            let pr = prism(id);
            let xy = q - pr.root.xy;
            if (rim(pr.root.xy) > -0.038 || length(xy) > pr.len + 2.5 * pr.w) { continue; }
            let tangent = normalize(cross(pr.axis, vec3f(0.0, 1.0, 0.0)));
            let bitangent = cross(pr.axis, tangent);
            var c = Clip(9.0, -9.0, pr.axis);
            c = clipPlane(xy, -pr.axis, 0.0, c);
            let roll = randCell(id + 20.0) * TAU;
            for (var n: i32 = 0; n < 6; n = n + 1) {
                let phi = f32(n) * TAU / 6.0 + roll;
                let side = tangent * cos(phi) + bitangent * sin(phi);
                c = clipPlane(xy, side, pr.w, c);
                let slope = 1.05 + 0.21 * f32(n % 2);
                c = clipPlane(xy, side + pr.axis * slope, pr.w + pr.len * slope, c);
            }
            if (c.top < c.bottom || pr.root.z + c.top < hit.z) { continue; }
            hit = vec3f(hit.xy, pr.root.z + c.top);
            normal = normalize(c.face);
            seed = randCell(id + 17.0);
            elevation = dot(vec3f(xy, c.top), pr.axis) / pr.len;
            thickness = c.top - c.bottom;
            owner = id;
        }
    }
    if (hit.z < -4.0) { return color; }
    let light = normalize(vec3f(-0.48, 0.72, 0.68));
    var visibility = 1.0;
    for (var j: i32 = -2; j <= 2; j = j + 1) {
        for (var i: i32 = -2; i <= 2; i = i + 1) {
            let id = home + vec2f(f32(i), f32(j));
            if (all(id == owner)) { continue; }
            let pr = prism(id);
            if (rim(pr.root.xy) > -0.038) { continue; }
            let middle = pr.root + pr.axis * (0.56 * pr.len) - hit;
            let path = dot(middle, light);
            if (path <= 0.0) { continue; }
            let miss = length(middle - path * light);
            visibility = visibility * mix(0.37, 1.0, smoothstep(pr.w * 0.55, pr.w * 1.55, miss));
        }
    }
    let refr = refract_(vec3f(0.0, 0.0, -1.0), normal, 1.0 / 1.545);
    let path = thickness / max(0.39, -refr.z);
    let cloud = stone((q + refr.xy * path) * 39.0 + seed);
    let absorb = exp(-vec3f(4.3, 8.1, 2.3) * path * (0.7 + 0.9 * seed));
    let transmitted = mix(vec3f(0.37, 0.311, 0.412), vec3f(0.92, 0.88, 0.90), cloud) * absorb;
    let diffuse = 0.35 + 0.54 * max(0.0, dot(normal, light));
    var crystal = transmitted * (diffuse * visibility + 0.19);
    let reflection = reflect(vec3f(0.0, 0.0, -1.0), normal);
    let window_ = exp(-pow(abs((reflection.x + 0.39 * reflection.y + 0.23 * sin(u.time) + 0.21) * 2.7), 4.0)) *
        smoothstep(-0.43, 0.17, reflection.y);
    crystal = crystal + vec3f(0.47, 0.45, 0.50) * window_ * (0.22 + 0.78 * pow(abs(1.0 - normal.z), 2.0)) * (0.62 + 0.38 * visibility);
    crystal = crystal + vec3f(0.16, 0.148, 0.17) * pow(max(0.0, dot(normal, normalize(light + vec3f(0.18 * sin(u.time), 0.0, 1.0)))), 31.0);
    crystal = crystal * (0.71 + 0.27 * smoothstep(-0.64, -0.09, edge) + 0.057 * cloud);
    crystal = crystal * (0.97 + 0.046 * cos(elevation * 29.0 + 3.0 * cloud) * smoothstep(0.34, 0.94, elevation));
    return mix(color, crystal, inside(front + 0.044, 0.013));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let offset = vec2f(0.28, -0.19) * pixel();
    let rgb = (study(p - offset) + study(p + offset)) * 0.5;
    return finish(clamp(rgb, vec3f(0.0), vec3f(1.0)));
}
