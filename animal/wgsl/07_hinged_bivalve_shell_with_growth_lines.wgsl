// Hinged bivalve shell with growth lines
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-07-hinged-bivalve-shell-with-growth-lines
// Hinged bivalve shell with growth lines.
// Ported from animal/lib/07_hinged_bivalve_shell_with_growth_lines.glsl.
// uOpen / uTime animate the gape. The standard Uniforms block adds grayscale/macro modes.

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

const KEY: vec3f = vec3f(-.67, -.36, .81);

fn gape() -> f32 { return clamp(.50 + .50 * u.open + .19 * sin(u.time), 0.0, 1.0); }
fn valveFrame(p_in: vec3f, id: i32) -> vec3f {
    var p = p_in;
    p = vec3f(spin(-.22) * p.xy, p.z);
    let a = select(mix(.39, 3.41, sq(1.0 - gape())), -2.80, id == 1);
    p = vec3f(p.x, spin(-a) * p.yz);
    return p;
}
fn valve(p: vec3f, id: i32) -> vec4f {
    let q = valveFrame(p, id);
    let a = atan2(q.x, q.y + .075);
    let ribs = pow(.5 + .5 * cos(20.0 * a + .38 * sin(4.0 * a + 3.0 * q.y)), 1.35);
    let outline = (q.xy - vec2f(.034 * q.y, .515)) / vec2f(.64 + .115 * clamp(q.y, 0.0, 1.0), .535);
    let radius = length(outline);
    var d = (radius - 1.0) * .52 - .025 * ribs * smoothstep(.12, .50, q.y);
    let ear = max(abs(q.x) - (.255 - .39 * abs(q.y)), max(-q.y - .02, q.y - .14));
    d = min(d, ear);
    let t = clamp((.61 * q.x * q.x + q.y * q.y) / max(.081, 1.04 * q.y + .030), 0.0, 1.12);
    let bulge = .20 * max(0.0, 1.0 - dot(outline, outline));
    let phase = t * 104.0 + .95 * sin(t * 18.0) + .60 * sin(7.0 * a + 9.0 * t);
    let wear = smoothstep(.09, .38, t);
    let height = -bulge - select(.007, .046, id == 1) * t * ribs - select(.00018, .0024, id == 1) * sin(phase) * wear;
    let thick = .017 + .013 * (1.0 - min(t, 1.0));
    let vertical = abs(q.z - height) - thick;
    return vec4f(max(d, vertical) * .50, t, a, q.z - height);
}
fn field(p: vec3f) -> vec2f {
    let front = valve(p, 1);
    let rear = valve(p, 2);
    let floorD = p.z + .39;
    var hit = select(vec2f(rear.x, 2.0), vec2f(front.x, 1.0), front.x < rear.x);
    let hinge = oval(p - vec3f(0.0, 0.0, -.014), vec3f(.208, .064, .066));
    if (hinge < hit.x) { hit = vec2f(hinge, 3.0); }
    return select(vec2f(floorD, 0.0), hit, hit.x < floorD);
}
fn backdrop(uv: vec2f) -> vec3f { return vec3f(.3); }
fn colorHit(p: vec3f, n: vec3f, v: vec3f, l: vec3f, sh: f32, id: f32) -> vec3f {
    if (id < .5) {
        return softLight(mix(vec3f(.32,.333,.315), vec3f(.43,.443,.407), grain(p.xy * 7.0)), n, v, l, .015, 18.0, sh);
    }
    if (id > 2.5) {
        return softLight(vec3f(.29,.224,.143) * (.62 + .36 * grain(vec2f(p.x * 110.0, p.y * 12.0))), n, v, l, .16, 30.0, sh);
    }
    let s = valve(p, i32(id));
    let q = valveFrame(p, i32(id));
    let t = s.y;
    let a = s.z;
    let layers = .5 + .5 * sin(t * 47.0 + .5 * sin(6.0 * a) + 1.2 * sin(t * 12.0));
    let stripe = .5 + .5 * cos(a * 19.0 + 1.4 * sin(a * 3.0) + .48 * t);
    var outer = mix(vec3f(.44,.216,.146), vec3f(.88,.687,.494), .22 + .26 * stripe + .21 * layers + .22 * grain(q.xy * 23.0));
    outer = mix(outer, vec3f(.88,.83,.71), .55 * smoothstep(.65, .86, grain(q.xy * 7.0) + .16 * cos(a * 6.0)));
    var inner = mix(vec3f(.77,.665,.59), vec3f(.94,.89,.79), .30 + .42 * t);
    inner = inner + vec3f(-.05,.016,.061) * sin(5.0 * a + 8.0 * t);
    let scar = (q.xy - vec2f(.09, .55)) / vec2f(.157, .095);
    inner = inner * (1.0 - .10 * exp(-abs(dot(scar, scar) - 1.0) * 4.0));
    inner = mix(inner, outer, .60 * smoothstep(.88, 1.0, t));
    var paint = select(inner, outer * (.92 + .11 * grain(q.xy * 85.0)), id == 1);
    paint = mix(paint, vec3f(.88,.81,.67), .58 * smoothstep(.975, 1.01, t));
    return softLight(paint, n, v, l, select(.13, .055, id == 1), select(48.0, 30.0, id == 1), sh);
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
    return traceScene(spin(-.19) * uvScreen, vec3f(.55, -2.35, 1.96), vec3f(0.0, -.11, .20), 1.06);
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
