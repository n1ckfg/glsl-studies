// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-14-labradorite
// Labradorite
// Ported from minerals/lib/14_labradorite.glsl. The GLSL study used uTime; the
// standard Uniforms block adds grayscale/macro modes.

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
fn rot(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }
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

fn rim(p: vec2f) -> f32 {
    var d = -9.0;
    for (var i: i32 = 0; i < 11; i = i + 1) {
        let k = f32(i);
        let a = k * 0.57119866 + 0.12 * sin(k * 13.0);
        let n = vec2f(cos(a), sin(a));
        d = max(d, (dot(p / vec2f(1.02, 0.77), n) - (0.86 + 0.18 * hash2(vec2f(33.0, k)))) * 0.78);
    }
    return d;
}
fn cut(p: vec3f) -> f32 {
    let y = 0.24 + 0.12 * p.x - 0.055 * p.z;
    let jag = cloud(p.xz * 9.0 + p.y * 3.0) - 0.5;
    let edge = rim(p.xz) + 0.085 * jag + 0.012 * (noise2(p.xz * 58.0) - 0.5);
    let upper = p.y - y;
    var seam = max(edge, upper);
    seam = max(seam, (edge + 0.64 * upper + 0.045) * 0.78);
    let base = max(-0.174 - p.y, (edge - 0.49 * (p.y - 0.06)) * 0.86);
    return max(seam, base);
}
fn intersectStone(o: vec3f, d: vec3f, maxT: f32) -> f32 {
    var t = 0.0;
    for (var i: i32 = 0; i < 78; i = i + 1) {
        let dist = cut(o + t * d);
        if (dist < 0.0004 || t > maxT) { break; }
        t = t + max(0.0003, 0.86 * dist);
    }
    return t;
}
fn spectral(nm: f32) -> vec3f {
    let delta = (nm - vec3f(607.0, 532.0, 457.0)) / vec3f(43.0, 35.0, 33.0);
    return vec3f(0.026) + exp(-0.5 * delta * delta);
}
fn domain(uv: vec2f, halfV: vec3f, depth: f32) -> vec3f {
    let st = rot(0.81) * uv;
    let fault = st.x + 0.14 * st.y + 0.041 * (cloud(st * 10.0) - 0.5);
    let j = floor((fault + 0.24) * 4.1);
    let twin = hash2(vec2f(j, 13.0));
    let layer = st.y + 0.12 * st.x + 0.095 * twin + 0.024 * cloud(st * 11.0);
    let fine = floor(layer * 47.0);
    let zoning = cloud(vec2f(st.x * 1.4, st.y * 4.2));
    let unit = st * vec2f(2.1, 7.6);
    let cell = floor(unit);
    let fraction = fract(unit);
    var best = 20.0;
    var nextBest = 20.0;
    var packet = 0.0;
    for (var y: i32 = -1; y <= 1; y = y + 1) {
        for (var x: i32 = -1; x <= 1; x = x + 1) {
            let off = vec2f(f32(x), f32(y));
            let key = cell + off;
            let site = off + 0.16 + 0.68 * vec2f(hash2(key + 10.0), hash2(key + 31.0));
            let dist = dot(site - fraction, site - fraction);
            if (dist < best) {
                nextBest = best;
                best = dist;
                packet = hash2(key + 73.0);
            } else {
                nextBest = min(nextBest, dist);
            }
        }
    }
    let spacing = 142.0 + 50.0 * smoothstep(-0.57, 0.53, layer) + 7.0 * twin + 5.0 * zoning + 13.0 * (packet - 0.48);
    let tmp = vec3f(0.12 * (twin - 0.5) + 0.16 * st.x + 0.10, -0.05 + 0.16 * st.y, 1.0);
    let g = normalize(tmp.xzy);
    var delta = halfV.x - g.x + 0.48 * st.x + 0.09 * sin(st.y * 6.0) + 0.16 * twin - 0.02;
    delta = delta + 0.14 * (packet - 0.5);
    let flash = exp(-delta * delta / 0.045) * (0.39 + 0.54 * zoning + 0.19 * hash2(vec2f(fine, j)));
    let wavelength = 2.0 * 1.55 * spacing * clamp(dot(g, halfV), 0.70, 1.0);
    let spectralRGB = spectral(wavelength);
    let seam = abs(fract((fault + 0.24) * 4.1) - 0.5);
    let split = 0.5 - abs(fract(layer * 47.0) - 0.5);
    let lines = 0.81 + 0.19 * smoothstep(0.008, 0.08, split);
    let window_ = 0.58 + 0.42 * smoothstep(0.07, 0.43, packet);
    let boundary = smoothstep(0.005, 0.113, nextBest - best);
    let feldspar = 0.63 + 0.49 * smoothstep(0.27, 0.73, noise2(vec2f(layer * 289.0, st.x * 15.0) + packet));
    return spectralRGB * flash * lines * window_ * (0.60 + 0.4 * boundary) * feldspar * (0.73 + 0.27 * smoothstep(0.012, 0.04, seam)) *
           (1.0 - 0.28 * depth);
}
fn sampleRock(film: vec2f) -> vec3f {
    let tchange = sin(u.time * 0.94);
    let v = normalize(vec3f(0.29 + 0.50 * tchange, 1.64, 1.13));
    let right = normalize(cross(vec3f(0.0, 1.0, 0.0), v));
    let up = cross(v, right);
    let o = v * 4.65;
    let d = normalize(-v * 4.65 + film.x * right + film.y * up);
    let ground = (-0.178 - o.y) / d.y;
    let t = intersectStone(o, d, ground);
    let p = o + d * min(t, ground);
    let light = normalize(vec3f(-0.70 + 0.42 * tchange, 1.0, -0.45));
    if (t >= ground) {
        let cavity = exp(-max(0.0, rim(p.xz)) * 9.0);
        return vec3f(0.089, 0.081, 0.073) * (0.89 + 0.18 * cloud(p.xz * 5.0)) * (1.0 - 0.54 * cavity);
    }
    let e = 0.0015;
    let n = normalize(vec3f(cut(p + vec3f(e, 0.0, 0.0)) - cut(p - vec3f(e, 0.0, 0.0)),
                           cut(p + vec3f(0.0, e, 0.0)) - cut(p - vec3f(0.0, e, 0.0)),
                           cut(p + vec3f(0.0, 0.0, e)) - cut(p - vec3f(0.0, 0.0, e))));
    let grit = cloud(p.xz * 9.0 + p.y * 12.0);
    if (n.y < 0.86) {
        let side = vec2f((p.x + 0.45 * p.z) * 25.0, p.y * 115.0 + 5.0 * cloud(p.xz * 13.0));
        let cleave = noise2(side);
        let grain = noise2((p.xz + p.y) * 170.0);
        var rough = mix(vec3f(0.039, 0.043, 0.042), vec3f(0.18, 0.185, 0.165), grit * 0.53 + cleave * 0.36);
        rough = rough * (0.48 + 0.59 * max(0.0, dot(n, light)));
        return rough + 0.03 * pow(grain, 7.0) * (0.3 + max(0.0, dot(n, v)));
    }
    let ray = refract_(d, n, 1.0 / 1.55);
    let insideL = -refract_(-light, n, 1.0 / 1.55);
    let hv = normalize(insideL - ray);
    var body = vec3f(0.012, 0.023, 0.027) * (0.61 + 0.8 * grit);
    var fire = vec3f(0.0);
    for (var k: i32 = 0; k < 4; k = k + 1) {
        let depth = 0.011 + 0.030 * f32(k);
        fire = fire + domain(p.xz + ray.xz * depth / max(0.18, -ray.y), hv, f32(k) / 4.0) * (0.35 - 0.068 * f32(k));
    }
    let fissure = p.x + 0.52 * p.z - 0.085 + 0.038 * cloud(p.xz * 16.0);
    let secondary = 0.73 * p.x - 0.81 * p.z + 0.27 + 0.023 * cloud(p.xz * 19.0);
    let fracture = (0.35 + 0.65 * smoothstep(0.002, 0.012, abs(fissure))) * (0.62 + 0.38 * smoothstep(0.001, 0.006, abs(secondary)));
    let r = reflect(d, n);
    let polish = exp(-pow(abs((r.x + 0.25) / 0.50), 4.0) - pow(abs((r.z + 0.54) / 0.16), 4.0));
    let solid = cloud(p.xz * 19.0 + p.y * 4.0);
    let inclusions = pow(noise2(rot(0.68) * p.xz * vec2f(223.0, 43.0)), 9.0);
    var c = (body * (0.68 + 0.64 * solid) + fire * vec3f(0.79, 0.94, 1.07)) * (1.0 - 0.81 * inclusions) * fracture;
    c = c + vec3f(0.20, 0.20, 0.18) * exp(-abs(fissure - 0.009) * 430.0) * (0.32 + 0.68 * grit);
    let groove = noise2(rot(0.72) * p.xz * vec2f(36.0, 390.0));
    let sky = 0.010 * polish + 0.012 * exp(-pow(abs((r.x + 0.34) / 0.18), 4.0) - pow(abs((r.z + 0.20) / 0.56), 4.0));
    return c * (0.93 + 0.11 * groove) + vec3f(0.003) + sky;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = frame(frag_coord) * 0.98;
    let jitter = vec2f(0.42, 0.30) / u.res.y;
    let c = 0.5 * (sampleRock(p + jitter) + sampleRock(p - jitter));
    let mapped = pow(max(c / (vec3f(0.95) + 0.33 * c), vec3f(0.0)), vec3f(0.4545));
    return finish(mapped);
}
