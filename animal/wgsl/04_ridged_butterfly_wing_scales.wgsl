// Ridged butterfly wing scales
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-04-ridged-butterfly-wing-scales
// Ridged butterfly wing scales.
// Ported from animal/lib/04_ridged_butterfly_wing_scales.glsl. uTime drives the
// iridescent flash. The standard Uniforms block adds grayscale/macro modes.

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
fn softLight(paint: vec3f, n: vec3f, view: vec3f, key: vec3f, spec: f32, polish: f32, shadow: f32) -> vec3f {
    let lit = max(0.0, dot(n, key));
    let halfVector = normalize(key + view);
    let ambient = mix(vec3f(.22,.22,.24), vec3f(.56,.59,.60), .5 + .5 * n.z);
    let light = ambient + vec3f(.79,.72,.61) * lit * shadow;
    let glint = pow(max(0.0, dot(n, halfVector)), polish) * spec * shadow;
    return paint * light + glint * vec3f(1.0, .93, .80);
}

const KEY: vec3f = vec3f(-.51, -.34, .88);

// Cover scales are staggered, pitched chitin blades anchored on a bowed wing membrane.
fn wingZ(p: vec2f) -> f32 { return -.054 * p.x * p.x + .028 * p.x * p.y + .044 * sin(p.y * 1.7); }
fn localScale(p: vec2f, id: vec2f) -> vec3f {
    let k = rand(id);
    let row = id.y;
    let ctr = vec2f((id.x + .47 * gmod(row, 2.0)) * .345, row * .325);
    let s = spin((k - .5) * .23 + .15 * sin(ctr.x * 1.6)) * (p - ctr);
    return vec3f(s.x / .18, s.y / .58, k);
}
fn scaleShape(q: vec3f) -> vec3f {
    let x = q.x;
    let t = q.y + .44;
    let k = q.z;
    let w = .78 + .17 * sin(PI * sat(t)) - .41 * smoothstep(.70, 1.20, t);
    let scallop = .054 * cos(x * (12.0 + k) + 5.0 * k) + .021 * cos(22.0 * x + .8);
    let end = -.155 + .16 * x * x + scallop - .035 * k;
    let edge = max((abs(x) - w) * .18, max((end - t) * .58, (t - 1.03) * .58));
    var h = .031 + .148 * (1.0 - t) * (.68 + .67 * k) + .031 * (1.0 - x * x) + .023 * x * (k - .5);
    let ridgePhase = x * (9.0 + 1.18 * k) + .26 * sin(2.6 * t + k * 3.0) + .19 * x * t;
    h = h + .00132 * cos(TAU * ridgePhase);
    return vec3f(edge, h, ridgePhase);
}
fn field(p: vec3f) -> vec2f {
    let substrate = wingZ(p.xy);
    var hit = vec2f((p.z - substrate) * .80, 0.0);
    let row = floor(p.y / .325 + .5);
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        let y = row + f32(j);
        let col = floor(p.x / .345 - .47 * gmod(y, 2.0) + .5);
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = vec2f(col + f32(i), y);
            let q = localScale(p.xy, id);
            let s = scaleShape(q);
            let d = max(s.x, abs(p.z - substrate - s.y) - .0045) * .72;
            if (d < hit.x) { hit = vec2f(d, 1.0 + f32(i + 1) + 3.0 * f32(j + 1)); }
        }
    }
    return hit;
}
fn backdrop(uv: vec2f) -> vec3f { return vec3f(.033, .037, .043); }
fn colorHit(p: vec3f, n: vec3f, v: vec3f, l: vec3f, sh: f32, id: f32) -> vec3f {
    if (id < .5) {
        let filament = .5 + .5 * cos(484.0 * p.x + 1.4 * sin(18.0 * p.y));
        return softLight(mix(vec3f(.057,.039,.030), vec3f(.17,.119,.080), filament * .45 + .36 * grain(p.xy * 30.0)), n, v, l, .10, 35.0, sh);
    }
    let index = id - 1.0;
    let row = floor(p.y / .325 + .5) + floor(index / 3.0) - 1.0;
    let col = floor(p.x / .345 - .47 * gmod(row, 2.0) + .5) + gmod(index, 3.0) - 1.0;
    let q = localScale(p.xy, vec2f(col, row));
    let s = scaleShape(q);
    let t = q.y + .44;
    let ridge = .5 + .5 * cos(TAU * s.z);
    let optical = .5 + .5 * cos(1.3 * n.x + 1.85 * q.z + .77 * p.x + 1.25 * sin(u.time * .85) - .78);
    let blue = mix(vec3f(.16,.105,.46), vec3f(.09,.57,.78), pow(optical, 2.6));
    let flash = .16 + .84 * gauss((.90 * p.x - .44 * p.y + .64 * (q.z - .5) + .40 * sin(u.time)) / 1.02);
    var pigment = blue * (.31 + .84 * flash) * (.58 + .54 * ridge);
    let links = .5 + .5 * cos(t * 186.0 + 3.0 * q.x + .8 * sin(TAU * s.z));
    pigment = pigment + vec3f(.025,.030,.036) * links * (1.0 - ridge);
    pigment = mix(pigment, vec3f(.33,.29,.26), .34 * smoothstep(.72, .98, t));
    pigment = mix(pigment, vec3f(.225,.171,.131) * (.61 + .42 * ridge), .70 * smoothstep(.85, .97, q.z));
    pigment = pigment + vec3f(.055,.071,.082) * gauss((s.x + .003) / .004);
    return softLight(pigment, n, v, l, .105, 44.0, sh);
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
    return traceScene(spin(.36) * uvScreen,
                      vec3f(.62 + .61 * sin(u.time * .83), -2.2, 1.67 + .12 * sin(u.time)),
                      vec3f(0.0, 0.0, .04), .61);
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
