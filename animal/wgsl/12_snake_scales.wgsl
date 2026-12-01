// Snake scales
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-12-snake-scales
// Snake scales.
// Ported from animal/lib/12_snake_scales.glsl. The GLSL study only used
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

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

fn sat(x: f32) -> f32 { return clamp(x, 0.0, 1.0); }
fn sq(x: f32) -> f32 { return x * x; }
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

const KEY: vec3f = vec3f(-.50, -.58, .83);
fn bodyFrame(p: vec3f) -> vec3f {
    let width = .47 + .063 * sin(.84 * p.x + .6);
    let center = .20 * sin(1.8 * p.x + .31);
    return vec3f((p.y - center) / width, (p.z + .03) / (.77 * width), width);
}
fn oneScale(uv: vec2f, id: vec2f) -> vec4f {
    let q = uv - id - vec2f(.5 * gmod(id.y, 2.0), 0.0);
    let seed = rand(id);
    let t = (q.x + .67) / 1.34;
    let mid = q.y - .047 * sin(PI * t + .8 * seed);
    let halfWidth = .60 * pow(max(0.0, sin(PI * sat(t))), .83) * (1.12 - .26 * t);
    let edge = max(abs(mid) - halfWidth, max(-t, t - 1.0));
    let arch = sqrt(max(0.0, 1.0 - sq(mid / max(.002, halfWidth))));
    let keel = gauss(mid / .067) * sin(PI * sat(t)) * (.81 + .19 * seed);
    let rise = (.001 + .0055 * arch + .005 * t + .0055 * keel) * smoothstep(-.012, .05, -edge);
    return vec4f(rise, edge, keel, t);
}
fn scaleAtlas(uv: vec2f) -> vec4f {
    var result = vec4f(0.0);
    let row = floor(uv.y + .5);
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        let line = row + f32(j);
        let col = floor(uv.x - .5 * gmod(line, 2.0) + .5);
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let sc = oneScale(uv, vec2f(col + f32(i), line));
            if (sc.x > result.x) {
                result = vec4f(sc.x, col + f32(i), sc.z, line);
            }
        }
    }
    return result;
}
fn atlasPoint(p: vec3f, f: vec3f) -> vec2f { return vec2f(p.x * 5.1, atan2(f.x, f.y) * 6.2); }
fn floorZ(p: vec2f) -> f32 { return -.44 + .044 * noise2(p * 3.2) + .010 * noise2(p * 14.0); }
fn field(p: vec3f) -> vec2f {
    let f = bodyFrame(p);
    let tube = (length(f.xy) - 1.0) * f.z * .74;
    var shell = tube;
    if (abs(tube) < .12) { shell = shell - scaleAtlas(atlasPoint(p, f)).x; }
    let floorD = (p.z - floorZ(p.xy)) * .73;
    return select(vec2f(floorD, 0.0), vec2f(shell * .72, 1.0), shell < floorD);
}
fn backdrop(uv: vec2f) -> vec3f { return vec3f(.30, .274, .189); }
fn colorHit(p: vec3f, n: vec3f, v: vec3f, l: vec3f, sh: f32, id: f32) -> vec3f {
    if (id < .5) {
        let q = spin(.51) * p.xy;
        let grainDir = grain(vec2f(q.x * 8.0, q.y * 23.0));
        return softLight(mix(vec3f(.252,.221,.15), vec3f(.48,.423,.291), grainDir), n, v, l, .03, 25.0, sh);
    }
    let f = bodyFrame(p);
    let uv = atlasPoint(p, f);
    let sc = scaleAtlas(uv);
    let angle = abs(atan2(f.x, f.y));
    let lateral = angle + .06 * sin(1.9 * p.x) + .05 * sin(p.x * 5.0);
    let buff = gauss((lateral - .81) / .179);
    let lower = gauss((lateral - 1.65) / .095);
    let bars = .5 + .5 * cos(7.0 * p.x + 1.65 * sin(1.5 * p.x) + 2.9 * angle);
    let mott = grain(vec2f(uv.x * .58, uv.y * .55));
    let olive = mix(vec3f(.155,.172,.11), vec3f(.52,.46,.28), .31 + .32 * mott + .23 * bars);
    let row = sc.yw;
    let plateNoise = mix(noise2(uv * vec2f(.58, .55)), noise2(row * vec2f(.58, .55)), smoothstep(.0008, .0038, sc.x));
    let melanism = smoothstep(.36, .65, .48 * plateNoise + .50 * noise2(uv * 1.54) + .14 * cos(uv.x * 1.12 - angle));
    let dark = mix(vec3f(.064,.073,.085), vec3f(.163,.177,.143), mott);
    var tone = mix(mix(olive, dark, .89 * melanism), vec3f(.80,.69,.47), .90 * buff + .33 * lower);
    tone = tone * (1.0 - .39 * smoothstep(.52, .89, bars) * smoothstep(1.0, 1.31, angle) * (1.0 - smoothstep(1.85, 2.1, angle)));
    tone = mix(tone, vec3f(.79,.708,.535), smoothstep(1.81, 2.60, angle));
    tone = tone * (.82 + .17 * grain(vec2f(uv.x * 18.0, uv.y * 36.0)) + .045 * sc.z);
    tone = tone * (.87 + .13 * smoothstep(.001, .006, sc.x));
    return softLight(tone, n, v, l, .22, 67.0, sh);
}
// visibility uses the clearance / travel penumbra estimate described by Inigo Quilez in his softshadow() article (archived at https://vodacek.zvb.cz/archiv/102.html).
// Orthographic macro camera with a depth-tested surface and a finite contact shadow.
fn surfaceNormal(p: vec3f, e: f32) -> vec3f {
    let a = vec3f(e, 0.0, 0.0);
    let gradient = vec3f(field(p + a).x - field(p - a).x,
                         field(p + a.yxy).x - field(p - a.yxy).x,
                         field(p + a.yyx).x - field(p - a.yyx).x);
    return select(vec3f(0.0, 0.0, 1.0), normalize(gradient), dot(gradient, gradient) > 1e-15);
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
    return traceScene(spin(-.29) * uvScreen, vec3f(.76, -2.4, 1.68), vec3f(.02, .02, .02), .60);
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
