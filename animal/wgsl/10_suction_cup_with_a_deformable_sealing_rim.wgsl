// Suction cup with a deformable sealing rim
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-10-suction-cup-with-a-deformable-sealing-rim
// Suction cup with a deformable sealing rim.
// Ported from animal/lib/10_suction_cup_with_a_deformable_sealing_rim.glsl.
// uOpen / uTime drive the pressure. The standard Uniforms block adds grayscale/macro modes.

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

const KEY: vec3f = vec3f(-.58, -.47, .86);
fn pressure() -> f32 { return clamp(.36 + .64 * u.open + .38 * sin(1.3 * u.time), 0.0, 1.0); }
fn axisAt(x: f32) -> vec2f { return vec2f(.08 + .23 * sin(1.33 * x), -.15 + .10 * cos(x * 1.1)); }
fn armWidth(x: f32) -> f32 { return .48 - .13 * tanh(.9 * x); }
fn cupFrame(p: vec3f, i: i32) -> vec4f {
    let ix = f32(i / 2) - 2.0;
    let side = gmod(f32(i), 2.0) * 2.0 - 1.0;
    let x = .80 * ix + .18 * side;
    let r = armWidth(x);
    let angle = .65 * side + .20 * sin(x * 1.4) - .12;
    let axis = axisAt(x);
    let base = vec3f(x, axis) + vec3f(0.0, r * .90 * sin(angle), r * .79 * cos(angle));
    var q = p - base;
    q = vec3f(q.x, spin(angle) * q.yz);
    let xz = spin(.11 * sin(x) + .08 * side) * q.xz;
    q = vec3f(xz.x, q.y, xz.y);
    return vec4f(q, r * (.70 + .06 * cos(ix + side)));
}
fn cupForm(local: vec4f) -> vec4f {
    let press = pressure();
    var q = local.xyz / local.w;
    q = vec3f(q.x, q.y / (1.0 - .18 * press), q.z);
    q = vec3f(q.x + .13 * press * q.y, q.y, q.z);
    let a = atan2(q.y, q.x);
    let r = length(q.xy);
    let load = pow(.5 + .5 * cos(a + .53), 7.0);
    let edge = 1.0 + .031 * sin(5.0 * a + .6) + .015 * sin(9.0 * a) - .29 * press * load + .11 * press * cos(2.0 * a - .55);
    let t = r / edge;
    let collar = gauss((t - (.83 - .17 * press * load)) / (.112 + .13 * press * load));
    let groove = smoothstep(.19, .34, t) * (1.0 - smoothstep(.67, .84, t));
    let rays = cos(40.0 * a + 1.5 * sin(5.0 * a) + 3.7 * t);
    let hole = smoothstep(.096 + .038 * (1.0 - press), .245, t + .008 * sin(3.0 * a));
    let top = .14 + .14 * sqrt(t * t + .016) + .22 * collar * (1.0 - .82 * press * load) - .17 * (1.0 - hole) + .014 * groove * rays;
    let sideWall = t - (.78 + .23 * smoothstep(-.21, .30, q.z));
    let vertical = q.z - top;
    var d = length(max(vec2f(sideWall, vertical) + .068, vec2f(0.0))) + min(max(sideWall, vertical) + .068, 0.0) - .068;
    d = max(d, -.28 - q.z);
    return vec4f(d * local.w * .55, t, collar, hole);
}
fn field(p: vec3f) -> vec2f {
    let axis = axisAt(p.x);
    let radius = armWidth(p.x);
    var arm = (length((p.yz - axis) / vec2f(radius, .77 * radius)) - 1.0) * .71 * radius;
    var hit = vec2f(8.0, 0.0);
    for (var i: i32 = 0; i < 10; i = i + 1) {
        let q = cupFrame(p, i);
        if (abs(q.x) > q.w * 1.48 + .15) { continue; }
        let form = cupForm(q);
        let cavity = max(form.y - .898, -.16 - q.z / q.w) * q.w;
        arm = max(arm, -cavity);
        let d = form.x;
        if (d < hit.x) { hit = vec2f(d, 1.0 + f32(i)); }
    }
    return select(hit, vec2f(arm, 0.0), arm < hit.x);
}
fn backdrop(uv: vec2f) -> vec3f {
    return mix(vec3f(.033,.112,.135), vec3f(.14,.27,.257), .46 + .27 * noise2(uv * 1.5) + .18 * uv.y);
}
fn colorHit(p: vec3f, n: vec3f, v: vec3f, l: vec3f, sh: f32, id: f32) -> vec3f {
    if (id < .5) {
        let local = vec2f(p.x, atan2(p.y - axisAt(p.x).x, p.z - axisAt(p.x).y) * armWidth(p.x));
        let grid = local * 70.0;
        let cell = floor(grid);
        let spot = gauss(length(fract(grid) - (.30 + .40 * vec2f(rand(cell), rand(cell + 3.0)))) / (.07 + .26 * rand(cell + 8.0)));
        let mott = grain(local * 9.0);
        var flesh = mix(vec3f(.51,.193,.147), vec3f(.83,.51,.371), mott);
        flesh = mix(flesh, vec3f(.36,.104,.080), .70 * spot);
        return softLight(flesh, n, v, l, .19, 43.0, sh);
    }
    let q = cupFrame(p, i32(id - .5));
    let form = cupForm(q);
    let t = form.y;
    let lip = form.z;
    var lining = mix(vec3f(.39,.16,.147), vec3f(.83,.57,.46), form.w);
    lining = mix(lining, vec3f(.88,.765,.656), .77 * lip);
    let side = smoothstep(.08, .25, q.z / q.w);
    lining = mix(lining, vec3f(.66,.37,.30), (1.0 - side) * smoothstep(.78, .95, t));
    lining = lining * (.96 + .07 * grain(p.xy * 84.0));
    let result = softLight(lining, n, v, l, .18 + .22 * lip, 57.0, sh);
    return result + vec3f(.08,.039,.017) * pow(1.0 - max(0.0, dot(v, n)), 3.0);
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
    return traceScene(spin(.31) * uvScreen, vec3f(.69, -2.3, 2.55), vec3f(.04, .05, .07), .70);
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
