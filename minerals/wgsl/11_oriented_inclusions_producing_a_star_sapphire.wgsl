// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-minerals-lib-11-oriented-inclusions-producing-a-star-sapphire
// Oriented inclusions producing a star sapphire
// Ported from minerals/lib/11_oriented_inclusions_producing_a_star_sapphire.glsl. The
// GLSL study used uTime; the standard Uniforms block adds grayscale/macro modes.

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

fn radiance(d: vec3f, lamp: vec3f) -> vec3f {
    let skylight = smoothstep(0.08, 0.92, d.y);
    let bounce = exp(-pow(abs((d.y - 0.08) / 0.13), 2.0)) * (0.3 + 0.7 * smoothstep(-0.2, 0.7, -d.x));
    let strip = exp(-pow(abs((d.z + 0.43) / 0.15), 4.0) - pow(abs((d.x + 0.54) / 0.46), 4.0)) * skylight;
    let hot = dot(d, lamp);
    return mix(vec3f(0.016, 0.019, 0.027), vec3f(0.22, 0.29, 0.40), skylight) + bounce * vec3f(0.16, 0.13, 0.11)
         + strip * vec3f(1.6, 1.7, 1.9) + vec3f(7.5, 7.2, 6.8) * (0.83 * exp(-980.0 * (1.0 - hot)) + 0.17 * exp(-145.0 * (1.0 - hot)));
}
struct Crown {
    front: f32,
    far: f32,
};
fn crown(origin: vec3f, ray: vec3f, radii: vec3f) -> Crown {
    let o = origin / radii;
    let r = ray / radii;
    let a = dot(r, r);
    let b = dot(r, o);
    let c = dot(o, o) - 1.0;
    let d = b * b - a * c;
    let farT = (-b + sqrt(max(0.0, d))) / a;
    let frontT = select(100.0, (-b - sqrt(max(0.0, d))) / a, d > 0.0);
    return Crown(frontT, farT);
}
fn groundColor(p: vec3f) -> vec3f {
    let broad = cloud(p.xz * 2.2);
    let grain = noise2(p.xz * 160.0);
    return vec3f(0.064, 0.066, 0.074) * (0.67 + 0.52 * broad + 0.14 * grain);
}
fn sampleGem(screen: vec2f) -> vec3f {
    let v = normalize(vec3f(0.79, 0.99, 1.57));
    let right = normalize(cross(vec3f(0.0, 1.0, 0.0), v));
    let up = cross(v, right);
    let focus = vec3f(0.0, 0.25, 0.0);
    let o = focus + 4.8 * v;
    let rd = normalize(-4.8 * v + 1.0 * (screen.x * right + screen.y * up));
    let radii = vec3f(1.09, 0.64, 0.80);
    let origin = o - vec3f(0.0, 0.078, 0.0);
    let cr = crown(origin, rd, radii);
    let front = cr.front;
    let floorT = -o.y / rd.y;
    let gp = o + floorT * rd;
    let lamp = normalize(vec3f(-0.75 + 0.98 * sin(u.time * 0.91), 1.36, -0.50 + 0.26 * sin(u.time * 0.91)));
    let floorCol0 = groundColor(gp);
    var penumbra = 0.0;
    for (var k: i32 = 0; k < 8; k = k + 1) {
        let a = 2.39996 * f32(k) + 6.28 * hash2(screen);
        let key = normalize(lamp + 0.18 * sqrt((f32(k) + 0.5) / 8.0) * vec3f(cos(a), 0.0, sin(a)));
        let cr2 = crown(gp - vec3f(0.0, 0.13, 0.0) + key * 0.001, key, radii);
        if (cr2.far > 0.0 && cr2.front < 50.0) { penumbra = penumbra + 1.0 / 8.0; }
    }
    var floorCol = floorCol0 * (1.0 - 0.47 * penumbra);
    let prox = length((gp.xz - vec2f(0.02, 0.03)) / radii.xz);
    floorCol = floorCol * (0.44 + 0.56 * smoothstep(0.77, 1.35, prox));
    var c = floorCol;
    let ox = origin.xz / radii.xz;
    let rx = rd.xz / radii.xz;
    let a = dot(rx, rx);
    let b = dot(ox, rx);
    let dis = b * b - a * (dot(ox, ox) - 1.0);
    let cylinder = (-b - sqrt(max(0.0, dis))) / a;
    let wall = origin + cylinder * rd;
    if (dis > 0.0 && wall.y < 0.0 && wall.y > -0.078) {
        var n = normalize(vec3f(wall.x / (radii.x * radii.x), 0.0, wall.z / (radii.z * radii.z)));
        let bevel = exp(-pow(abs((wall.y + 0.061) / 0.011), 2.0));
        n = normalize(n + vec3f(0.0, bevel * 0.35, 0.0));
        c = vec3f(0.011, 0.017, 0.04) + 0.13 * radiance(reflect(rd, n), lamp) + vec3f(0.012, 0.017, 0.027) * bevel;
    }
    let hit = origin + front * rd;
    if (front < floorT && hit.y >= 0.0) {
        let n = normalize(hit / (radii * radii));
        let insideRay = refract_(rd, n, 1.0 / 1.766);
        let inLight = -refract_(-lamp, n, 1.0 / 1.766);
        let halfI = normalize(inLight - insideRay);
        var path = max(0.005, hit.y / -min(-0.001, insideRay.y));
        let cr3 = crown(hit + 0.001 * insideRay, insideRay, radii);
        path = min(path, max(0.001, cr3.far));
        let absorb = vec3f(3.5, 2.1, 0.73);
        let trans = exp(-path * absorb);
        let zon = cloud(hit.xz * 3.0 + insideRay.xz * 0.3);
        var cBody = vec3f(0.002, 0.008, 0.052) + trans * vec3f(0.018, 0.036, 0.12);
        let zpos = hit + 0.23 * path * insideRay;
        let growth = cloud(zpos.xz * 3.8 + zpos.y * 7.0);
        let hexSector = max(abs(zpos.x), max(abs(0.5 * zpos.x + 0.866 * zpos.z), abs(0.5 * zpos.x - 0.866 * zpos.z)));
        let band = smoothstep(0.32, 0.65, noise2(vec2f(hexSector * 16.0, 0.61)));
        cBody = cBody * (0.42 + 0.65 * growth + 0.44 * band);
        cBody = cBody + vec3f(0.009, 0.024, 0.086) * (1.0 - trans) * (0.42 + 0.7 * zon);
        var beams = 0.0;
        var needles = 0.0;
        for (var layer: i32 = 0; layer < 4; layer = layer + 1) {
            let vol = hit + insideRay * path * (0.075 + 0.17 * f32(layer));
            for (var k: i32 = 0; k < 3; k = k + 1) {
                let phi = 0.26 + f32(k) * 1.04719755;
                let along = vec2f(cos(phi), sin(phi));
                let perpendicular = vec2f(-along.y, along.x);
                let tex = vec2f(dot(vol.xz, along), dot(vol.xz, perpendicular));
                let bundle = cloud(tex * vec2f(8.0, 14.0) + f32(k + layer) * 5.0);
                let strand = noise2(tex * vec2f(18.0, 346.0) + f32(layer) * 13.0);
                let cAxis = normalize(vec3f(0.055, 1.0, 0.52));
                let crystalX = normalize(cross(cAxis, vec3f(0.0, 0.0, 1.0)));
                let crystalZ = cross(crystalX, cAxis);
                let angular = dot(halfI, along.x * crystalX + along.y * crystalZ) + 0.008 * (bundle - 0.5);
                let width = 0.009 + 0.008 * f32(layer);
                beams = beams + (exp(-angular * angular / (width * width)) + 0.15 * exp(-angular * angular / 0.004)) * (0.38 + 0.76 * bundle) * (0.37 - 0.055 * f32(layer));
                needles = needles + pow(strand, 6.0) * bundle * 0.035;
            }
        }
        let nv = max(0.0, dot(n, -rd));
        let fresnel = 0.077 + 0.923 * pow(1.0 - nv, 5.0);
        let scattered = vec3f(0.57, 0.64, 0.78) * beams * (0.41 + 0.56 * max(0.0, dot(n, lamp))) * (1.0 - exp(-13.0 * path));
        c = (cBody + scattered + needles * vec3f(0.31, 0.40, 0.54)) * (1.0 - fresnel) + fresnel * radiance(reflect(rd, n), lamp);
    }
    return c;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p0 = frame(frag_coord) * 1.01;
    let dx = vec2f(0.52, 0.29) / u.res.y;
    let c = 0.5 * (sampleGem(p0 - dx) + sampleGem(p0 + dx));
    let mapped = pow(max(c / (vec3f(0.87) + 0.36 * c), vec3f(0.0)), vec3f(0.4545));
    return finish(mapped);
}
