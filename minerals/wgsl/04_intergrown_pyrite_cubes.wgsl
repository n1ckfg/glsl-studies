// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-04-intergrown-pyrite-cubes
// Intergrown pyrite cubes
// Ported from minerals/lib/04_intergrown_pyrite_cubes.glsl. The GLSL study used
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

fn crystalBasis(spin: f32, tilt: f32, roll: f32) -> mat3x3f {
    let x = vec3f(cos(spin), sin(spin), 0.0);
    let y = vec3f(-sin(spin), cos(spin), 0.0) * cos(tilt) + vec3f(0.0, 0.0, sin(tilt));
    let z = cross(x, y);
    return mat3x3f(x * cos(roll) + z * sin(roll), y, z * cos(roll) - x * sin(roll));
}
struct Cube {
    center: vec2f,
    h: f32,
    basis: mat3x3f,
    baseZ: f32,
};
fn cube(i: i32) -> Cube {
    let k = f32(i);
    let seed = randCell(vec2f(k, 33.0));
    let t = randCell(vec2f(k, 17.0));
    var center = vec2f(0.0);
    var h = 0.0;
    if (i == 0) {
        center = vec2f(-0.34, 0.18);
        h = 0.30;
    } else if (i == 1) {
        center = vec2f(0.245, -0.016);
        h = 0.246;
    } else if (i == 2) {
        center = vec2f(0.005, 0.32);
        h = 0.19;
    } else if (i == 3) {
        center = vec2f(-0.20, -0.18);
        h = 0.197;
    } else {
        let a = k * 2.39996;
        center = vec2f(0.82 * cos(a), 0.425 * sin(a)) * (0.37 + 0.69 * t);
        h = 0.047 + 0.118 * pow(seed, 1.8);
    }
    let basis = crystalBasis(0.32 + 1.3 * seed, 0.33 + 0.50 * t, 0.32 + 0.47 * seed);
    let baseZ = 0.015 + 0.083 * t + 0.19 * f32(i < 4);
    return Cube(center, h, basis, baseZ);
}

fn cubeShadow(samplePoint: vec3f, visible: i32) -> f32 {
    var occlusion = 0.0;
    let lamp = normalize(vec3f(-0.64, 0.77, 0.86));
    for (var i: i32 = 0; i < 39; i = i + 1) {
        if (i == visible) { continue; }
        let cb = cube(i);
        let origin = transpose(cb.basis) * (samplePoint - vec3f(cb.center, cb.baseZ));
        let ray = transpose(cb.basis) * lamp;
        let t1 = (-vec3f(cb.h) - origin) / (ray + vec3f(0.000001));
        let t2 = (vec3f(cb.h) - origin) / (ray + vec3f(0.000001));
        let near = min(t1, t2);
        let far = max(t1, t2);
        let enter = max(0.0, max(near.x, max(near.y, near.z)));
        let leave = min(far.x, min(far.y, far.z));
        occlusion = max(occlusion, smoothstep(-0.018, 0.055, leave - enter) * exp(-enter * 1.6));
    }
    return occlusion;
}

fn study(p: vec2f) -> vec3f {
    var color = mix(vec3f(0.095, 0.112, 0.122), vec3f(0.23, 0.25, 0.25), 0.59 * stone(p * 3.0) + 0.3 * (1.0 - p.y));
    var closest = -8.0;
    var shadow = 0.0;
    var chosen = vec3f(0.0);
    var local = vec3f(0.0);
    var edge = 0.0;
    var visible = -1;
    for (var i: i32 = 0; i < 39; i = i + 1) {
        let cb = cube(i);
        let xy = p - cb.center;
        shadow = max(shadow, 0.60 * exp(-dot((xy - vec2f(0.06, -0.11)) / cb.h, (xy - vec2f(0.06, -0.11)) / cb.h) * 0.42));
        if (length(xy) > 1.74 * cb.h) { continue; }
        var c = Clip(20.0, -20.0, vec3f(0.0));
        for (var j: i32 = 0; j < 3; j = j + 1) {
            c = clipPlane(xy, cb.basis[j], cb.h, c);
            c = clipPlane(xy, -cb.basis[j], cb.h, c);
        }
        for (var a: i32 = 0; a < 3; a = a + 1) {
            for (var b: i32 = 0; b < 4; b = b + 1) {
                let bevel = cb.basis[a] * select(-1.0, 1.0, b < 2) + cb.basis[(a + 1) % 3] * select(-1.0, 1.0, b % 2 == 0);
                c = clipPlane(xy, bevel, 1.977 * cb.h, c);
            }
        }
        if (c.top < c.bottom || c.top + cb.baseZ < closest) { continue; }
        closest = c.top + cb.baseZ;
        chosen = normalize(c.face);
        local = transpose(cb.basis) * vec3f(xy, c.top);
        visible = i;
        let gap = cb.h - abs(local);
        edge = max(min(gap.x, gap.y), max(min(gap.y, gap.z), min(gap.z, gap.x)));
        if (abs(dot(c.face, cb.basis[0])) > 0.9) {
            local = local.yzx;
        } else if (abs(dot(c.face, cb.basis[1])) > 0.9) {
            local = local.zxy;
        }
    }
    let bed = rot(-0.09) * (p - vec2f(-0.028, -0.19)) / vec2f(0.97, 0.47);
    let coarse = stone(p * 8.0);
    let grit = stone(p * 87.0);
    let outline = length(bed) + 0.25 * (coarse - 0.5) + 0.088 * (grit - 0.5) +
        0.048 * sin(atan2(bed.y, bed.x) * 7.0);
    let matrixZ = -0.32 + 0.54 * sqrt(max(0.0, 1.0 - outline * outline)) +
        0.27 * (coarse - 0.5) + 0.15 * (grit - 0.5) - 0.17 * bed.y;
    color = color * (1.0 - max(shadow, 0.4 * exp(-pow(max(0.0, outline - 0.94) * 8.0, 2.0))));
    if (outline < 1.0 && matrixZ > closest) {
        let fracture = stone(p * vec2f(17.0, 29.0)) + 0.33 * abs(2.0 * field(rot(-0.25) * p * 66.0) - 1.0);
        let cleavage = field(rot(0.36) * p * vec2f(26.0, 91.0));
        var matrix = mix(vec3f(0.275, 0.259, 0.223), vec3f(0.68, 0.647, 0.554), 0.39 * grit + 0.56 * fracture);
        let stepSize = 0.004;
        let reliefX = stone((p + vec2f(stepSize, 0.0)) * 87.0) - grit;
        let reliefY = stone((p + vec2f(0.0, stepSize)) * 87.0) - grit;
        let normalM = normalize(vec3f(-reliefX * 0.048, -reliefY * 0.048, stepSize));
        let diffuse = 0.65 + 0.35 * max(0.0, dot(normalM, normalize(vec3f(-0.43, 0.68, 0.66))));
        matrix = matrix * diffuse * (0.66 + 0.31 * sqrt(max(0.0, 1.0 - outline * outline)));
        matrix = matrix + vec3f(0.22, 0.191, 0.093) * smoothstep(0.64, 0.78, cleavage) * smoothstep(0.44, 0.66, grit);
        return matrix * (1.0 - 0.56 * cubeShadow(vec3f(p, matrixZ + 0.003), -1));
    }
    if (closest < -7.0) { return color; }
    let n = chosen;
    let reflection = reflect(vec3f(0.0, 0.0, -1.0), n);
    let lampX = reflection.x + 0.4 * reflection.y + 0.29 * sin(u.time) + 0.20 * p.y;
    let studio = 0.14 + 0.20 * smoothstep(-0.71, -0.36, reflection.y) +
        0.69 * exp(-pow(abs(lampX + 0.23) / 0.37, 4.0)) + 0.29 * exp(-pow(abs((lampX - 0.66) / 0.15), 2.0));
    let striation = field(vec2f(local.x * 340.0 + 0.72 * floor(field(local.xy * 11.0) * 3.0), local.y * 9.0));
    let terrace = max(abs(local.x + 0.025), abs(local.y - 0.061));
    let ledge = fract(terrace * 39.0 + 0.54 * field(local.xy * 19.0));
    let tarnish = smoothstep(0.57, 0.78, stone(local.xy * 44.0 + f32(visible)));
    var brass = vec3f(0.987, 0.895, 0.681) * studio;
    brass = mix(brass, vec3f(0.283, 0.232, 0.155), 0.34 * tarnish);
    brass = brass * (0.87 + 0.23 * striation + 0.025 * (ledge - 0.5));
    brass = brass + vec3f(0.104, 0.095, 0.067) * exp(-pow(abs((ledge - 0.83) * 8.0), 2.0)) * tarnish;
    brass = brass + vec3f(0.115, 0.108, 0.08) * exp(-edge * 170.0);
    let contact = select(1.0, smoothstep(0.0, 0.082, closest - matrixZ), outline < 1.0);
    brass = brass * (0.75 + 0.25 * contact);
    let occlusion = cubeShadow(vec3f(p, closest) + chosen * 0.002, visible);
    return brass * (1.0 - 0.44 * occlusion) * (0.81 + 0.22 * smoothstep(-0.2, 0.38, closest));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let offset = vec2f(0.28, -0.19) * pixel();
    let rgb = (study(p - offset) + study(p + offset)) * 0.5;
    return finish(clamp(rgb, vec3f(0.0), vec3f(1.0)));
}
