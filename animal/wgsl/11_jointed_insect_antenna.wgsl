// Jointed insect antenna
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-11-jointed-insect-antenna
// Jointed insect antenna.
// Ported from animal/lib/11_jointed_insect_antenna.glsl. uTime sways the
// flagellomeres. The standard Uniforms block adds grayscale/macro modes.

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

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

fn sat(x: f32) -> f32 { return clamp(x, 0.0, 1.0); }
fn gauss(x: f32) -> f32 { return exp(-x * x); }
fn gmod(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }
fn spin(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, s, -s, c);
}
fn rand(cell: vec2f) -> f32 {
    let k = vec2u(vec2i(cell));
    var h: u32 = k.x * 1597334677u + k.y * 3812015801u + 1136930381u;
    h = (h ^ (h >> 16u)) * 2246822519u;
    return f32(h ^ (h >> 13u)) / 4294967295.0;
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(rand(i), rand(i + vec2f(1.0,0.0)), f.x),
               mix(rand(i + vec2f(0.0,1.0)), rand(i + 1.0), f.x), f.y);
}
fn grain(p: vec2f) -> f32 {
    return .52 * noise2(p) + .30 * noise2(3.7 * p) + .18 * noise2(12.6 * p);
}
fn screenCoord(frag_coord: vec4f) -> vec2f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / min(u.res.y, .95 * u.res.x);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}
fn pixel() -> f32 { return 2.0 / min(u.res.y, .95 * u.res.x); }
fn capsule(p: vec3f, a: vec3f, b: vec3f, ra: f32, rb: f32) -> f32 {
    let d = b - a;
    let t = sat(dot(p - a, d) / dot(d, d));
    return length(p - a - t * d) - mix(ra, rb, t);
}
fn oval(p: vec3f, r: vec3f) -> f32 {
    let k = length(p / r);
    return (k - 1.0) * min(r.x, min(r.y, r.z));
}
fn softLight(paint: vec3f, n: vec3f, view: vec3f, key: vec3f, spec: f32, polish: f32, shadow: f32) -> vec3f {
    let lit = max(0.0, dot(n, key));
    let halfVector = normalize(key + view);
    let ambient = mix(vec3f(.22,.22,.24), vec3f(.56,.59,.60), .5 + .5 * n.z);
    let light = ambient + vec3f(.79,.72,.61) * lit * shadow;
    let glint = pow(max(0.0, dot(n, halfVector)), polish) * spec * shadow;
    return paint * light + glint * vec3f(1.0, .93, .80);
}

const KEY: vec3f = vec3f(-.53, -.40, .87);
fn anchor() -> vec3f { return vec3f(-.70, -.21, .21); }
fn joint(j: f32) -> vec3f {
    let t = max(0.0, (j - 2.0) / 25.0);
    let base = anchor() + vec3f(.34, .19, .37);
    if (j < .5) { return anchor(); }
    if (j < 1.5) { return anchor() + vec3f(.24, .12, .31); }
    return base + vec3f(1.53 * t,
                        .12 * sin(2.8 * t) + .21 * t * t,
                        .36 * sin(PI * t) - .19 * t * t + .34 * sin(u.time * 1.06 + .23 * t) * t * t);
}
fn field(p: vec3f) -> vec2f {
    let head = p - vec3f(-1.08, .09, -.26);
    let h = oval(head, vec3f(.70, .68, .64));
    var hit = vec2f(h, 0.0);
    var e = p - vec3f(-1.14, -.33, -.06);
    let xz = spin(-.28) * e.xz;
    e = vec3f(xz.x, e.y, xz.y);
    let eye = oval(e, vec3f(.39, .25, .28));
    if (eye < hit.x) { hit = vec2f(eye, 1.0); }
    let offset = p - anchor();
    let socketAxis = normalize(vec3f(.62, -.52, .71));
    let socketX = normalize(cross(vec3f(0.0, 0.0, 1.0), socketAxis));
    let v = vec3f(dot(offset, socketX), dot(offset, cross(socketAxis, socketX)), dot(offset, socketAxis));
    let socket = length(vec2f(length(v.xy / vec2f(1.14, .93)) - .094, v.z + .002)) - .017;
    if (socket < hit.x) { hit = vec2f(socket, 2.0); }
    // The monotone x component bounds the candidate flagellomeres per ray sample.
    let center = i32(clamp((p.x - joint(2.0).x) / 1.53 * 25.0 + 2.0, 2.0, 26.0));
    for (var k: i32 = 0; k < 7; k = k + 1) {
        let i = select(clamp(center + k - 4, 2, 26), k, k < 2);
        let j = f32(i);
        let t = j / 27.0;
        let a = joint(j);
        let b = joint(j + 1.0);
        let axis = b - a;
        let uu = sat(dot(p - a, axis) / dot(axis, axis));
        let radius = select(select(mix(.045, .012, t), .071, i == 1), .069, i == 0);
        let sheath = radius * (.65 + .28 * uu + .18 * gauss((uu - .76) / .17));
        let d = length(p - mix(a, b, uu)) - sheath;
        if (d < hit.x) { hit = vec2f(d, 3.0 + j); }
        if (i > 1) {
            let side = normalize(cross(axis, vec3f(0.0, 1.0, 0.0)));
            for (var f: i32 = 0; f < 5; f = f + 1) {
                let s = f32(f);
                let az = TAU * (s * .20 + .28 * rand(vec2f(j, s)));
                let hairAxis = cos(az) * side + sin(az) * normalize(cross(axis, side));
                let root = mix(a, b, .27 + .61 * rand(vec2f(j + 11.0, s))) + hairAxis * radius * .81;
                let end = root + normalize(axis) * (.021 + .034 * rand(vec2f(j, s))) + hairAxis * (.014 + .90 * radius);
                let hair = capsule(p, root, end, .0032, .0008);
                if (hair < hit.x) { hit = vec2f(hair, 32.0); }
            }
        }
    }
    return hit;
}
fn backdrop(uv: vec2f) -> vec3f {
    let fold = .5 + .5 * sin(.7 * uv.x + 1.2 * uv.y + 2.0 * noise2(uv));
    return mix(vec3f(.19,.184,.113), vec3f(.58,.57,.415), .22 + .68 * fold);
}
fn headSuture(p: vec3f) -> f32 { return p.z + .006 - .18 * sin(3.2 * p.x) - .19 * p.y; }
fn colorHit(p: vec3f, n: vec3f, v: vec3f, l: vec3f, sh: f32, id: f32) -> vec3f {
    let gr = grain(p.xy * 100.0 + p.z * 35.0);
    if (id < .5) {
        let cuticle = grain(vec2f(p.x * 61.0, (p.y + p.z * .31) * 120.0));
        var paint = mix(vec3f(.27,.142,.073), vec3f(.55,.332,.137), .55 * gr + .45 * cuticle);
        let suture = abs(headSuture(p));
        paint = paint * (1.0 - .32 * gauss(suture / .012));
        return softLight(paint, n, v, l, .20, 46.0, sh);
    }
    if (id < 1.5) {
        var g = vec2f(atan2(n.x, n.y), n.z) * 23.0;
        g = vec2f(g.x + .5 * gmod(floor(g.y), 2.0), g.y);
        let cell = smoothstep(.04, .28, .55 - length(fract(g) - .5));
        return softLight(mix(vec3f(.095,.075,.057), vec3f(.252,.176,.106), cell * .66), normalize(n + vec3f((fract(g) - .5) * .16, 0.0)), v, l, .20, 55.0, sh);
    }
    if (id < 2.5) { return softLight(vec3f(.40,.249,.129), n, v, l, .12, 39.0, sh); }
    if (id > 31.0) { return softLight(vec3f(.36,.251,.132), n, v, l, .07, 45.0, sh); }
    let j = id - 3.0;
    let a = joint(j);
    let axis = joint(j + 1.0) - a;
    let uu = sat(dot(p - a, axis) / dot(axis, axis));
    let fiber = noise2(vec2f(atan2(n.y, n.z) * 81.0, uu * 3.0 + j));
    var paint = mix(vec3f(.15,.083,.053), vec3f(.55,.325,.137), .16 + .32 * fiber + .26 * gr + .16 * uu);
    paint = mix(paint, vec3f(.72,.52,.29), .76 * gauss((uu - .82) / .093));
    paint = paint * (.70 + .30 * smoothstep(.01, .19, uu));
    return softLight(paint, n, v, l, .16, 48.0, sh);
}
// visibility uses the clearance / travel penumbra estimate described by Inigo Quilez in his softshadow() article (archived at https://vodacek.zvb.cz/archiv/102.html).
// Orthographic macro camera with a depth-tested surface and a finite contact shadow.
fn surfaceNormal(p: vec3f, e: f32) -> vec3f {
    let a = vec3f(e, 0.0, 0.0);
    return normalize(vec3f(field(p + a).x - field(p - a).x,
                           field(p + a.yxy).x - field(p - a.yxy).x,
                           field(p + a.yyx).x - field(p - a.yyx).x));
}
fn visibility(p: vec3f, light: vec3f, bias: f32) -> f32 {
    var travel = bias;
    var illumination = 1.0;
    for (var j: i32 = 0; j < 28; j = j + 1) {
        let clearance = field(p + light * travel).x;
        illumination = min(illumination, 13.0 * max(0.0, clearance) / travel);
        travel = travel + clamp(clearance * .83, .008, .20);
        if (travel > 1.65 || illumination < .02) { break; }
    }
    return mix(.38, 1.0, sat(illumination));
}
fn traceScene(uv: vec2f, eye: vec3f, aim: vec3f, zoom: f32) -> vec3f {
    var view = normalize(eye - aim);
    let right = normalize(cross(vec3f(0.0,0.0,1.0), view));
    let up = cross(view, right);
    let origin = aim + view * 2.85;
    view = normalize(origin - aim - zoom * (uv.x * right + uv.y * up));
    var travel = 0.0;
    var hit = vec2f(1.0, 0.0);
    for (var i: i32 = 0; i < 210; i = i + 1) {
        hit = field(origin - view * travel);
        if (hit.x < .0008 || travel > 13.0) { break; }
        travel = travel + clamp(hit.x * .74, .0006, .40);
    }
    let p = origin - view * travel;
    if (travel > 13.0) { return backdrop(uv); }
    let normal = surfaceNormal(p, .0018);
    let key = normalize(KEY);
    let shadow = visibility(p + normal * .004, key, .013);
    return colorHit(p, normal, view, key, shadow, hit.y);
}

fn sampleFrame(uvScreen: vec2f) -> vec3f {
    return traceScene(spin(-.21) * uvScreen, vec3f(-1.32, -2.57, 1.29), vec3f(-.015, -.02, .37), .85);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = screenCoord(frag_coord);
    // The four taps are unrolled: on V3D the equivalent 4-iteration loop with
    // this heavy raymarcher miscompiles, blacking out large parts of the frame.
    let px = pixel();
    let a = sampleFrame(uv + px * vec2f(-.36, -.13));
    let b = sampleFrame(uv + px * vec2f(.13, -.36));
    let c = sampleFrame(uv + px * vec2f(.36, .13));
    let d = sampleFrame(uv + px * vec2f(-.13, .36));
    return finish(.25 * (a + b + c + d));
}
