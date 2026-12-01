// Gecko toe-pad lamellae
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-03-gecko-toe-pad-lamellae
// Gecko toe-pad lamellae.
// Ported from animal/lib/03_gecko_toe_pad_lamellae.glsl. The GLSL study only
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
// softUnion uses the polynomial smooth minimum described by Inigo Quilez, https://archive.ph/9Z4dZ.
fn softUnion(a: f32, b: f32, width: f32) -> f32 {
    let h = max(0.0, width - abs(a - b));
    return min(a, b) - h * h / (4.0 * width);
}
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

const KEY: vec3f = vec3f(-.55, -.46, .79);

// The three visible toes leave a common metatarsal pad. Local x runs from root to claw.
fn toeFrame(p_in: vec3f, i: i32) -> vec3f {
    let j = f32(i);
    var p = p_in - vec3f(-.97 + .03 * j, -.29 + .32 * j, .12 + .035 * j);
    p = vec3f(spin(.51 - .50 * j) * p.xy, p.z);
    let t = clamp(p.x / 1.94, 0.0, 1.0);
    p = vec3f(p.x, p.y - (.08 + .054 * j) * sin(t * TAU - .64 * j) * sin(PI * t), p.z);
    p = vec3f(p.x, p.y, p.z - (.105 * sin(PI * t) - .056 * sin(2.0 * PI * t) + (.11 + .13 * j) * smoothstep(.64, .99, t) + .095 * cos(j * 2.0) * sin(PI * t)));
    let shrink = select(select(.88, 1.0, i == 1), .78, i == 0);
    p = vec3f(p.x / shrink, p.y, p.z);
    return p;
}
fn padRadius(t: f32) -> f32 {
    return .116 - .046 * gauss((t - .27) / .13) + .095 * gauss((t - .63) / .24) - .082 * smoothstep(.88, 1.0, t);
}
fn padData(q: vec3f) -> vec3f {
    let t = sat(q.x / 1.94);
    let w = padRadius(t);
    let side = q.y / w;
    let phase = (26.8 + .48 * sin(3.1 * q.y)) * t + .47 * sqrt(side * side + .018) + .13 * side + .14 * sin(t * 8.0);
    let coverage = smoothstep(.26, .45, t) * (1.0 - smoothstep(.90, .982, t)) * smoothstep(-.25, .18, q.z / .10);
    return vec3f(phase, coverage, w);
}
fn toeSolid(q: vec3f) -> f32 {
    let t = sat(q.x / 1.94);
    let data = padData(q);
    let blade = smoothstep(.02, .18, fract(data.x)) * (1.0 - smoothstep(.69, .99, fract(data.x)));
    let h = .081 + .051 * gauss((t - .58) / .30) - .045 * smoothstep(.88, 1.0, t);
    let section = vec3f((q.x - 1.94 * t) / .068, q.y / data.z, q.z / h);
    var d = (length(section) - 1.0) * min(h, .065) - .0104 * blade * data.y;
    let nail = q - vec3f(1.93, 0.0, .006);
    d = min(d, capsule(nail, vec3f(0.0), vec3f(.089, .002, .061), .035, .018));
    return min(d, capsule(nail, vec3f(.089, .002, .061), vec3f(.148, .009, .067), .018, .002));
}
fn field(p: vec3f) -> vec2f {
    var wrist = p - vec3f(-1.22, .10, .075);
    wrist = vec3f(spin(-.08) * wrist.xy, wrist.z);
    var d = softUnion(oval(wrist, vec3f(.72, .54, .20)), oval(p - vec3f(-1.79, -.09, .01), vec3f(.90, .32, .19)), .10);
    var id = 0.0;
    for (var i: i32 = 0; i < 3; i = i + 1) {
        let digit = toeSolid(toeFrame(p, i));
        if (digit < d) { id = 1.0 + f32(i); }
        d = softUnion(d, digit, .047);
    }
    return vec2f(d, id);
}
fn backdrop(uv: vec2f) -> vec3f {
    let bands = .5 + .5 * sin(2.0 * uv.x + uv.y + 2.1 * noise2(uv * 1.5));
    return mix(vec3f(.067,.099,.095), vec3f(.26,.32,.257), bands * .64 + .30 * noise2(uv * 2.0));
}
fn skinCell(p: vec2f) -> vec2f {
    let g = p * 30.0;
    var first = 9.0;
    var second = 9.0;
    for (var i: i32 = -1; i <= 1; i = i + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            let id = floor(g) + vec2f(f32(i), f32(j));
            let b = id + .22 + .55 * vec2f(rand(id), rand(id + 19.0)) - g;
            let r = dot(b, b);
            second = min(second, max(first, r));
            first = min(first, r);
        }
    }
    return vec2f(smoothstep(.02, .22, second - first), first);
}
fn colorHit(p: vec3f, n_in: vec3f, v: vec3f, l: vec3f, sh: f32, id: f32) -> vec3f {
    let q = select(toeFrame(p, i32(id - .5)), p, id < .5);
    let pad = padData(q);
    let adhesive = select(pad.y, 0.0, id < .5);
    let cells = skinCell(vec2f(q.x, q.y * .83 + q.z * .64));
    let honey = smoothstep(.53, .74, grain(p.xy * 8.0) + .15 * noise2(p.xy * 24.0));
    var tissue = mix(vec3f(.70,.687,.587), vec3f(.80,.58,.23), honey);
    let uv = vec2f(q.x, q.y * .83 + q.z * .64);
    let stepUV = vec2f(.0015, 0.0);
    let emboss = vec2f(skinCell(uv + stepUV).x - skinCell(uv - stepUV).x,
                       skinCell(uv + stepUV.yx).x - skinCell(uv - stepUV.yx).x);
    var n = normalize(n_in - vec3f(emboss * .17, 0.0) * (1.0 - adhesive));
    tissue = tissue * (.86 + .14 * cells.x);
    let lip = fract(pad.x);
    var blade = mix(vec3f(.37,.305,.265), vec3f(.84,.822,.738), .24 + .67 * smoothstep(.035, .29, lip));
    blade = blade * (.92 + .08 * grain(vec2f(q.x * 170.0, q.y * 340.0)));
    tissue = mix(tissue, blade, adhesive);
    if (id > .5 && q.x > 1.962) {
        tissue = mix(vec3f(.45,.36,.22), vec3f(.84,.74,.54), sat((q.x - 1.96) * 8.0));
    }
    return softLight(tissue, n, v, l, .065, 26.0, sh) + vec3f(.07,.026,.006) * pow(1.0 - max(dot(v, n), 0.0), 3.0);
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
    return traceScene(spin(-.17) * uvScreen, vec3f(.58, -2.8, 2.25), vec3f(-.02, .22, .235), .96);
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
