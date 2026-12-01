// Sea-urchin spine sockets
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-08-sea-urchin-spine-sockets
// Sea-urchin spine sockets.
// Ported from animal/lib/08_sea_urchin_spine_sockets.glsl. The GLSL study only
// used uResolution; the standard Uniforms block adds grayscale/macro modes.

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
fn softLight(paint: vec3f, n: vec3f, view: vec3f, key: vec3f, spec: f32, polish: f32, shadow: f32) -> vec3f {
    let lit = max(0.0, dot(n, key));
    let halfVector = normalize(key + view);
    let ambient = mix(vec3f(.22,.22,.24), vec3f(.56,.59,.60), .5 + .5 * n.z);
    let light = ambient + vec3f(.79,.72,.61) * lit * shadow;
    let glint = pow(max(0.0, dot(n, halfVector)), polish) * spec * shadow;
    return paint * light + glint * vec3f(1.0, .93, .80);
}

const KEY: vec3f = vec3f(-.70, -.31, .77);

// A cidaroid-style interambulacral plate bears one primary articulation and a ring of granules.
fn testSpace(p: vec3f) -> vec3f {
    var q = (p - vec3f(.03, 0.0, .01)) / vec3f(1.15, 1.09, .77);
    q = vec3f(q.x, spin(-.28) * q.yz);
    return q;
}
fn plates(dir: vec3f) -> vec4f {
    let a = atan2(dir.y, dir.x);
    let lat = acos(clamp(dir.z, -1.0, 1.0));
    let unit = a * 5.0 / TAU + .029 * sin(lat * 3.0);
    let u = fract(unit + .5) - .5;
    let side = sign(u);
    let f = lat * 4.25 + .36 * step(0.0, u);
    let v = vec2f((abs(u) - .215) * 1.255 * sin(lat), (fract(f) - .5) / 4.25);
    let r = length(v) * 7.7;
    let secondary = vec2f(atan2(v.y, v.x) * 12.0 / TAU, r);
    let beads = gauss((r - .91) / .093) * pow(.5 + .5 * cos(TAU * secondary.x), 2.0);
    let collar = gauss((r - .325) / .081);
    let cone = gauss(r / .44);
    let head = gauss(r / .203);
    let pit = gauss(r / .060);
    let pore = length(vec2f((abs(abs(u) - .439) - .023) * sin(lat) * 1.255, (fract(lat * 12.4 + .19 * side) - .5) / 12.4));
    let holes = gauss(pore / .0145);
    let suture = gauss((abs(fract(f) - .5) - .497) / .023) * smoothstep(.03, .13, abs(u));
    let areole = gauss(r / .68);
    let height = .033 * cone + .026 * head + .006 * collar + .007 * beads - .014 * pit - .010 * holes - .004 * suture;
    let cap = smoothstep(.17, .32, lat);
    let apicalPores = gauss((lat - .132) / .022) * pow(.5 + .5 * cos(5.0 * a), 13.0);
    let apicalRim = gauss((lat - .060) / .020);
    let disc = -.024 * gauss(lat / .051) + .009 * apicalRim - .012 * apicalPores;
    return vec4f(mix(disc, height, cap), areole * cap, mix(apicalPores, holes + .72 * pit, cap), beads * cap);
}
fn field(p: vec3f) -> vec2f {
    let q = testSpace(p);
    let radius = length(q);
    let s = plates(q / max(radius, .001));
    let shell = (radius - 1.0) * .72 - s.x;
    let sand = p.z + .71;
    return select(vec2f(sand, 0.0), vec2f(shell * .77, 1.0), shell < sand);
}
fn backdrop(uv: vec2f) -> vec3f { return vec3f(.235, .227, .212); }
fn colorHit(p: vec3f, n: vec3f, v: vec3f, l: vec3f, sh: f32, id: f32) -> vec3f {
    if (id < .5) {
        return softLight(vec3f(.34,.325,.287) * (.81 + .28 * grain(p.xy * 25.0)), n, v, l, .03, 20.0, sh);
    }
    let q = normalize(testSpace(p));
    let s = plates(q);
    let a = atan2(q.y, q.x);
    let grit = grain(q.xy * 88.0 + q.z * 14.0);
    let cortex = mix(vec3f(.46,.335,.305), vec3f(.74,.62,.51), .30 + .28 * cos(5.0 * a) + .37 * grit);
    let calcite = mix(vec3f(.74,.633,.49), vec3f(.95,.85,.66), grit);
    var color = mix(cortex, calcite, sat(s.y * .96 + s.w * .73));
    color = color * (1.0 - .37 * sat(s.z));
    let lat = acos(clamp(q.z, -1.0, 1.0));
    color = mix(vec3f(.29,.212,.188), color, smoothstep(.044, .062, lat));
    return softLight(color, n, v, l, .10, 27.0, sh);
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
    let view = normalize(eye - aim);
    let right = normalize(cross(vec3f(0.0,0.0,1.0), view));
    let up = cross(view, right);
    let origin = aim + view * 3.7 + zoom * (uv.x * right + uv.y * up);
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
    return traceScene(spin(-.12) * uvScreen, vec3f(.68, -2.8, 2.1), vec3f(-.04, -.14, .27), .94);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = screenCoord(frag_coord);
    const taps: array<vec2f, 4> = array<vec2f, 4>(vec2f(-.36,-.13), vec2f(.13,-.36), vec2f(.36,.13), vec2f(-.13,.36));
    var sum = vec3f(0.0);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        sum = sum + sampleFrame(uv + pixel() * taps[i]);
    }
    return finish(.25 * sum);
}
