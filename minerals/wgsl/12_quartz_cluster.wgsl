// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-12-quartz-cluster
// Quartz cluster
// Ported from minerals/lib/12_quartz_cluster.glsl. The GLSL study only used
// uResolution; the standard Uniforms block adds grayscale/macro modes.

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

fn hash2(cell: vec2f) -> f32 {
    let v = vec2u(vec2i(floor(cell)));
    var n: u32 = (v.x * 1597334677u) ^ (v.y * 3812015801u);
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
    return 0.52 * noise2(p) + 0.27 * noise2(p * 2.13 + 5.0) + 0.14 * noise2(p * 4.37 - 9.0) + 0.07 * noise2(p * 9.17);
}
fn frame(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res.xy) / min(u.res.y, u.res.x * 0.9);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}
fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let d = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - d * d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * i - (eta * d + sqrt(k)) * n;
}

struct Crystal {
    axes: mat3x3f,
    base: vec3f,
    width: f32,
    height: f32,
    twist: f32,
};
struct Span {
    enter: f32,
    leave: f32,
    front: vec3f,
    back: vec3f,
};
fn shape(index: i32) -> Crystal {
    let id = f32(index);
    let phi = 2.39996 * id;
    let r = sqrt((id + 0.35) / 25.0);
    let ran = hash2(vec2f(id, 61.0));
    let a = phi + 0.38 * ran;
    var root = vec2f(cos(a) * 0.94, sin(a) * 0.48) * r;
    var tall = 0.35 + 1.02 * (1.0 - r) + 0.44 * ran;
    var width = 0.092 + 0.113 * ran + 0.04 * (1.0 - r);
    var tilt = 0.87 * root + vec2f(0.16 * sin(3.0 * id), 0.13 * cos(6.0 * id));
    if (index == 0) {
        root = vec2f(-0.18, -0.12);
        tall = 1.60;
        width = 0.205;
        tilt = vec2f(0.32, -0.08);
    }
    if (index == 1) {
        root = vec2f(0.15, -0.23);
        tall = 1.34;
        width = 0.19;
        tilt = vec2f(0.52, -0.29);
    }
    if (index == 3) {
        root = vec2f(-0.45, 0.12);
        tall = 1.19;
        width = 0.16;
        tilt = vec2f(-0.52, 0.14);
    }
    if (index >= 25) {
        root = vec2f(0.87 * cos(a), 0.46 * sin(a));
        tall = 0.16 + 0.22 * ran;
        width = 0.048 + 0.043 * ran;
        tilt = vec2f(0.57 * root.x + 0.22 * sin(id), 0.75 * root.y);
    }
    let y = normalize(vec3f(tilt.x, 1.0, tilt.y));
    let x = normalize(cross(y, vec3f(0.0, 0.0, 1.0)));
    return Crystal(mat3x3f(x, y, cross(x, y)), vec3f(root.x, -0.65 + 0.05 * ran, root.y), width, tall, phi);
}
fn plane(o: vec3f, d: vec3f, n: vec3f, c: f32, s_in: Span) -> Span {
    var s = s_in;
    let den = dot(n, d);
    let rem = c - dot(n, o);
    if (abs(den) < 0.00001) {
        if (rem < 0.0) { s.leave = -99.0; }
        return s;
    }
    let t = rem / den;
    if (den < 0.0 && t > s.enter) {
        s.enter = t;
        s.front = normalize(n);
    }
    if (den > 0.0 && t < s.leave) {
        s.leave = t;
        s.back = normalize(n);
    }
    return s;
}
fn clipPrism(c: Crystal, o: vec3f, d: vec3f) -> Span {
    let basis = transpose(c.axes);
    let p = basis * (o - c.base);
    let v = basis * d;
    var s = Span(-99.0, 99.0, vec3f(0.0), vec3f(0.0));
    s = plane(p, v, vec3f(0.0, -1.0, 0.0), 0.08, s);
    for (var i: i32 = 0; i < 6; i = i + 1) {
        let a = c.twist + f32(i) * 1.04719755;
        var n = vec3f(cos(a), 0.0, sin(a));
        s = plane(p, v, n, c.width, s);
        n = vec3f(n.x, 0.79 + 0.19 * (f32(i) - 2.0 * floor(f32(i) / 2.0)), n.z);
        s = plane(p, v, n, c.height * n.y + 0.020 * (f32(i) - 2.0 * floor(f32(i) / 2.0)), s);
    }
    s.front = c.axes * s.front;
    s.back = c.axes * s.back;
    return s;
}
fn studio(d: vec3f) -> vec3f {
    let window_ = smoothstep(-0.13, 0.22, d.y) * smoothstep(-0.49, -0.30, d.x) * (1.0 - smoothstep(0.27, 0.44, d.x));
    let edge = exp(-pow(abs((d.z + 0.27) / 0.19), 4.0)) * smoothstep(-0.21, 0.3, -d.x);
    return mix(vec3f(0.009, 0.026, 0.042), vec3f(0.20, 0.37, 0.47), smoothstep(-0.28, 0.92, d.y))
        + vec3f(0.90, 1.0, 1.01) * window_ + vec3f(1.33, 1.13, 0.88) * edge;
}
struct Bed {
    t: f32,
    n: vec3f,
};
fn bed(ro: vec3f, rd: vec3f) -> Bed {
    let scale = vec3f(1.02, 0.238, 0.59);
    let o = (ro - vec3f(-0.035, -0.615, 0.0)) / scale;
    let d = rd / scale;
    var nearT = -40.0;
    var farT = 40.0;
    var n = vec3f(0.0);
    for (var i: i32 = 0; i < 26; i = i + 1) {
        let k = f32(i);
        let y = 1.0 - 2.0 * (k + 0.5) / 26.0;
        let a = 2.39996 * k;
        let face = vec3f(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y));
        let den = dot(face, d);
        let t = (0.93 + 0.09 * hash2(vec2f(k, 31.0)) - dot(face, o)) / (sign(den) * max(0.000001, abs(den)));
        if (den < 0.0 && t > nearT) {
            nearT = t;
            n = normalize(face / scale);
        }
        if (den > 0.0) { farT = min(t, farT); }
    }
    return Bed(select(80.0, nearT, nearT > 0.0 && farT >= nearT), n);
}
fn matrixColor(p: vec3f, n: vec3f) -> vec3f {
    let band = cloud(p.xz * 9.0 + p.y * 19.0);
    let grain = noise2((p.xz + p.y * 0.65) * 95.0);
    let silica = smoothstep(0.39, 0.68, band);
    let c = mix(vec3f(0.18, 0.13, 0.082), vec3f(0.56, 0.52, 0.41), silica);
    let flake = hash2(floor((p.xz + p.y * 0.7) * 73.0));
    return c * (0.41 + 0.59 * max(0.0, dot(n, normalize(vec3f(-0.57, 0.83, 0.40))))) * (0.71 + 0.37 * grain + 0.24 * flake);
}
fn scene(o: vec3f, d: vec3f) -> vec3f {
    let bd0 = bed(o, d);
    let n = bd0.n;
    let mt = bd0.t;
    let floorT = (-0.849 - o.y) / d.y;
    let gp = o + floorT * d;
    let contact = exp(-dot(gp.xz / vec2f(0.95, 0.46), gp.xz / vec2f(0.95, 0.46)));
    var result = vec3f(0.055, 0.073, 0.077) * (0.81 + 0.28 * cloud(gp.xz * 4.0)) * (1.0 - 0.64 * contact);
    let softShade = exp(-pow(abs((gp.x - 0.18) / 0.98), 2.0) - pow(abs((gp.z + 0.19) / 0.59), 2.0));
    result = result * (1.0 - 0.49 * softShade);
    var nearest = min(floorT, mt);
    if (mt < floorT) { result = matrixColor(o + d * mt, n); }
    var which = -1;
    var first = Span(0.0, 0.0, vec3f(0.0), vec3f(0.0));
    for (var i: i32 = 0; i < 36; i = i + 1) {
        let s = clipPrism(shape(i), o, d);
        if (s.enter < nearest && s.enter < s.leave && s.enter > 0.0) {
            nearest = s.enter;
            which = i;
            first = s;
        }
    }
    if (which < 0) { return result; }
    let c = shape(which);
    let entry = o + first.enter * d;
    let surf = transpose(c.axes) * (entry - c.base);
    let roughness = 0.008 + 0.015 * cloud(surf.xy * 16.0 + surf.z * 27.0);
    let bump = vec3f(noise2(surf.xy * 24.0) - 0.5, noise2(surf.zy * 38.0) - 0.5, noise2(surf.xz * 29.0) - 0.5);
    first.front = normalize(first.front + roughness * bump);
    var travel = refract_(d, first.front, 1.0 / 1.544);
    var p = entry + 0.00025 * travel;
    var lightPath = vec3f(1.0);
    var internal = vec3f(0.0);
    var lengthInside = 0.0;
    for (var bounce: i32 = 0; bounce < 3; bounce = bounce + 1) {
        let inner = clipPrism(c, p, travel);
        var path = max(0.0001, inner.leave);
        let bd2 = bed(p, travel);
        let blocked = bd2.t < path;
        path = min(path, bd2.t);
        let localP = transpose(c.axes) * (p + 0.50 * path * travel - c.base);
        let cloudy = 0.022 + 0.18 * hash2(vec2f(f32(which), 9.0)) + 0.78 * exp(-3.1 * max(0.0, localP.y) / c.height);
        let veil = abs(localP.y - 0.43 * c.height - 0.51 * localP.x + 0.11 * (cloud(localP.xz * 9.0 + f32(which)) - 0.5));
        let fracture = exp(-veil * 75.0) * smoothstep(0.29, 0.72, cloud(localP.xz * 22.0));
        let extinction = path * (0.37 + cloudy * 2.1) + 0.40 * fracture;
        let atten = exp(-extinction * vec3f(1.18, 1.06, 1.03));
        internal = internal + lightPath * (1.0 - atten) * vec3f(0.42, 0.51, 0.53);
        lightPath = lightPath * atten;
        lengthInside = lengthInside + path;
        let start = transpose(c.axes) * (p - c.base);
        let dir = transpose(c.axes) * travel;
        for (var k: i32 = 0; k < 3; k = k + 1) {
            let j = f32(k);
            let sgn = (j - 2.0 * floor(j / 2.0)) * 2.0 - 1.0;
            let planeN = normalize(vec3f(0.75 * sgn, 1.0, 0.57 - j * 0.43));
            let den = dot(dir, planeN);
            let ft = (c.height * (0.21 + 0.19 * j) - dot(start, planeN)) / select(den, 0.0001, abs(den) < 0.0001);
            if (ft > 0.0 && ft < path) {
                let at = start + dir * ft;
                let st = at.xz / c.width;
                let spread = 1.0 - smoothstep(0.20, 1.06, length(st - vec2f(0.40 * sgn, -0.15)));
                let feather = cloud(at.xz * vec2f(61.0, 123.0) + j * 8.0);
                let trace = exp(-abs(0.58 - length(st + 0.10 * feather)) * 17.0);
                let film = spread * (0.035 + 0.29 * trace + 0.19 * smoothstep(0.52, 0.78, feather));
                internal = internal + lightPath * film * vec3f(0.85, 0.88, 0.86);
                lightPath = lightPath * (1.0 - film * 0.82);
            }
        }
        if (blocked) {
            internal = internal + lightPath * matrixColor(p + bd2.t * travel, bd2.n);
            lightPath = vec3f(0.0);
            break;
        }
        p = p + path * travel;
        let escaped = refract_(travel, -inner.back, 1.544);
        if (dot(escaped, escaped) > 0.1) {
            travel = escaped;
            p = p + 0.001 * travel;
            break;
        }
        travel = reflect(travel, inner.back);
        p = p + 0.0005 * travel;
    }
    var beyond = studio(travel);
    let bd3 = bed(p, travel);
    var best = bd3.t;
    if (best < 60.0) { beyond = matrixColor(p + best * travel, bd3.n); }
    for (var j: i32 = 0; j < 36; j = j + 1) {
        if (j == which) { continue; }
        let sp = clipPrism(shape(j), p, travel);
        let thisInside = sp.enter < 0.0 && sp.leave > 0.002;
        let dist = select(sp.enter, sp.leave, thisInside);
        if (sp.enter < sp.leave && dist > 0.002 && dist < best) {
            best = dist;
            let normal = select(sp.front, -sp.back, thisInside);
            let hitOther = p + dist * travel;
            let clouding = cloud(hitOther.xy * 7.0 + hitOther.z * 12.0);
            beyond = vec3f(0.028) + studio(reflect(travel, normal)) * (0.57 + 0.41 * clouding);
        }
    }
    let grazing = 1.0 - abs(dot(d, first.front));
    let f = 0.046 + 0.954 * pow(grazing, 5.0);
    let reflected = studio(reflect(d, first.front));
    let localEntry = transpose(c.axes) * (entry - c.base);
    let face = abs(dot(first.front, c.axes[1]));
    let striation = pow(0.5 + 0.5 * cos(localEntry.y * 235.0 + 2.0 * cloud(localEntry.xz * 11.0)), 12.0);
    let weight = (1.0 - smoothstep(0.05, 0.4, face)) * 0.044 * striation;
    return mix(internal + lightPath * beyond, reflected, min(0.98, f + weight)) + 0.010 * min(2.0, lengthInside);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = frame(frag_coord) * 1.17 + vec2f(0.0, 0.006);
    let v = normalize(vec3f(0.34, 0.37, 1.0));
    let rt = normalize(cross(vec3f(0.0, 1.0, 0.0), v));
    let up = cross(v, rt);
    var c = vec3f(0.0);
    const offsets = array<vec2f, 4>(vec2f(-0.375, -0.125), vec2f(0.125, -0.375), vec2f(0.375, 0.125), vec2f(-0.125, 0.375));
    for (var j: i32 = 0; j < 4; j = j + 1) {
        let uv = p + offsets[j] * 2.34 / u.res.y;
        c = c + 0.25 * scene(v * 4.8, normalize(-4.8 * v + rt * uv.x + up * uv.y));
    }
    let mapped = pow(max(c / (vec3f(0.86) + 0.43 * c), vec3f(0.0)), vec3f(0.4545));
    return finish(mapped);
}
