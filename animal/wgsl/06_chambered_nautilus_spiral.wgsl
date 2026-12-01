// Chambered nautilus spiral
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-06-chambered-nautilus-spiral
// Chambered nautilus spiral.
// Ported from animal/lib/06_chambered_nautilus_spiral.glsl. The GLSL study only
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

const KEY: vec3f = vec3f(-.65, -.46, .78);

fn chart(p: vec3f) -> vec3f {
    var q = spin(.10) * (p.xy - vec2f(-.12, .08));
    q = vec2f(q.x, q.y / .93);
    let a = gmod(atan2(q.y, q.x) + TAU, TAU);
    let r = max(.002, length(q));
    let mouth = 1.27 * exp(.168 * (a - TAU));
    return vec3f(r, a, log(r / mouth) / (.168 * TAU));
}
fn shellSection(p: vec3f) -> vec4f {
    let q = chart(p);
    let r = q.x;
    let a = q.y;
    let turns = q.z;
    let w = fract(turns);
    let mouth = 1.27 * exp(.168 * (a - TAU));
    let progress = a / TAU + floor(turns) + 1.0;
    let h = sqrt(max(0.0, sin(PI * w)));
    let septum = progress * 18.9 + .47 * sin(w * PI) + .08 * w;
    let aperture = smoothstep(11.42, 11.57, septum);
    let chamber = pow(max(0.0, sin(PI * fract(septum))), .43);
    let cavity = h * mix(chamber, 1.0, aperture);
    let top = .17 + .011 * sin(1.8 * p.x + .9 * p.y);
    let floorZ = top - .46 * r * cavity;
    let sheet = max(p.z - floorZ, (-.031 - .39 * r * h) - p.z);
    // A solid outer wall provides a continuous band beneath the polished section.
    let exterior = max(max((r - mouth) - .009, p.z - top), (-.033 - .42 * r * h) - p.z);
    let d = max(sheet, (r - mouth) - .003);
    let cutLip = min(w, 1.0 - w) * r;
    let sept = abs(fract(septum + .5) - .5) * r;
    let solid = max(exterior, max(min(cutLip - (.0017 + .010 * r), (sept - (.0018 + .014 * r)) * (1.0 - aperture) + aperture), -.04 - p.z));
    return vec4f(min(d, solid) * .42, top, w, aperture);
}
fn field(p: vec3f) -> vec2f {
    let s = shellSection(p);
    let floorD = p.z + .32;
    return select(vec2f(floorD, 0.0), vec2f(s.x, 1.0), s.x < floorD);
}
fn backdrop(uv: vec2f) -> vec3f { return vec3f(.18, .19, .185); }
fn colorHit(p: vec3f, n: vec3f, v: vec3f, l: vec3f, sh: f32, id: f32) -> vec3f {
    if (id < .5) {
        return softLight(vec3f(.23,.245,.23) * (.92 + .09 * grain(p.xy * 18.0)), n, v, l, .02, 16.0, sh);
    }
    let q = chart(p);
    let s = shellSection(p);
    let top = s.y;
    let depth = top - p.z;
    let r = q.x;
    let w = s.z;
    let edge = 1.0 - smoothstep(.003, .022, abs(depth));
    let nacre = .5 + .5 * sin(3.2 * q.y + 11.0 * w + 6.0 * p.z + noise2(p.xy * 12.0));
    let lightBand = .5 + .5 * sin(25.0 * w + 2.0 * sin(4.0 * q.y) - 4.0 * p.z);
    var inside = mix(vec3f(.47,.413,.350), vec3f(.89,.843,.734), .46 + .35 * nacre);
    inside = inside + vec3f(-.070,.040,.095) * lightBand * nacre;
    let stripes = pow(.5 + .5 * cos(18.0 * q.y + 3.4 * p.z + 1.5 * sin(4.0 * q.y)), 1.65);
    let rind = mix(vec3f(.88,.80,.65), vec3f(.52,.236,.125), stripes * .87);
    var paint = mix(inside, rind, smoothstep(-.11, -.018, q.z) * smoothstep(.02, .12, depth));
    paint = mix(paint, vec3f(.96,.887,.718), edge * .94);
    paint = paint + vec3f(.048,.057,.067) * s.w * pow(max(0.0, dot(n, normalize(l + v))), 9.0);
    paint = paint * (.95 + .065 * grain(p.xy * 39.0));
    return softLight(paint, n, v, l, .145, 40.0, sh);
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
    return traceScene(spin(.18) * uvScreen, vec3f(1.25, -1.82, 3.65), vec3f(-.05, -.02, -.02), .96);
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
