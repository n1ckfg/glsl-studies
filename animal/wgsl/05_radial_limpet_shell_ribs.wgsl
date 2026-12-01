// Radial limpet-shell ribs
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-05-radial-limpet-shell-ribs
// Radial limpet-shell ribs.
// Ported from animal/lib/05_radial_limpet_shell_ribs.glsl. The GLSL study only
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

const KEY: vec3f = vec3f(-.65, -.38, .72);

fn shellCoords(p_in: vec3f) -> vec3f {
    var p = p_in;
    p = vec3f(spin(-.21) * p.xy, p.z);
    let foot = p.xy / vec2f(1.16, .84);
    let apex = vec2f(-.31, .19);
    let q = foot - apex;
    let a = atan2(q.y, q.x);
    let dir = vec2f(cos(a), sin(a));
    let proj = dot(apex, dir);
    return vec3f(length(q) / (sqrt(1.0 - dot(apex, apex) + proj * proj) - proj), a, p.z);
}
fn ribPhase(a: f32, r: f32) -> f32 {
    return 29.0 * a + 1.35 * sin(6.0 * a) + .50 * sin(11.0 * a + .70 * r) + .46 * sin(3.0 * a + r * 3.0);
}
fn shellHeight(q: vec3f) -> f32 {
    let r = q.x;
    let a = q.y;
    let ph = ribPhase(a, r);
    let rib = pow(.5 + .5 * cos(ph), 2.4);
    let secondary = pow(.5 + .5 * cos(2.0 * ph + .41 * sin(a * 5.0)), 3.0);
    let worn = smoothstep(.07, .28, r);
    let rim = 1.0 + .023 * cos(7.0 * a);
    let rounded = sqrt(r * r + .011) - .105;
    let cone = .075 + .60 * (1.0 - min(rounded / (rim - .10), 1.2));
    return cone + (.062 * rib + .019 * secondary) * r * worn + .0043 * sin(132.0 * r + 1.3 * sin(5.0 * a)) * worn;
}
fn limitRad(q: vec3f) -> f32 {
    return 1.0 + .021 * cos(7.0 * q.y) + .015 * cos(3.0 * q.y) + .032 * pow(.5 + .5 * cos(ribPhase(q.y, q.x)), 2.0);
}
fn bedding(p: vec2f) -> f32 {
    return p.y - .29 * p.x + .057 * sin(7.0 * p.x) + .035 * noise2(p * 9.0);
}
fn groundZ(p: vec2f) -> f32 {
    return -.025 + .040 * noise2(p * 3.1) + .014 * noise2(p * 13.0) - .015 * gauss((bedding(p) - .62) / .023);
}
fn field(p: vec3f) -> vec2f {
    let q = shellCoords(p);
    let h = shellHeight(q);
    let shell = max((q.x - limitRad(q)) * .59, max((p.z - h) * .56, .035 - p.z));
    let rock = (p.z - groundZ(p.xy)) * .84;
    return select(vec2f(rock, 0.0), vec2f(shell, 1.0), shell < rock);
}
fn backdrop(uv: vec2f) -> vec3f { return vec3f(.13, .145, .13); }
fn colorHit(p: vec3f, n: vec3f, v: vec3f, l: vec3f, sh: f32, id: f32) -> vec3f {
    if (id < .5) {
        let mott = grain(p.xy * 12.0);
        let mica = pow(noise2(p.xy * 180.0), 8.0);
        var slate = mix(vec3f(.145,.165,.154), vec3f(.315,.32,.27), mott) + .15 * mica;
        let seam = bedding(p.xy) - .62;
        slate = slate * (1.0 - .32 * gauss(seam / .012));
        slate = slate + vec3f(.041,.030,.025) * gauss((seam - .020) / .009);
        return softLight(slate, n, v, l, .11, 45.0, sh);
    }
    let q = shellCoords(p);
    let r = q.x;
    let a = q.y;
    let bleaching = smoothstep(.38, .8, grain(p.xy * 11.0) + .38 * gauss(r / .20));
    let ray = .5 + .5 * cos(13.0 * a + 1.3 * sin(4.0 * a) + .55 * sin(11.0 * r));
    let layers = .5 + .5 * sin(98.0 * r + 1.3 * sin(a * 4.0) + 3.0 * noise2(p.xy * 7.0));
    var mineral = mix(vec3f(.286,.229,.15), vec3f(.72,.65,.48), .57 * ray + .26 * layers + .17 * grain(p.xy * 110.0));
    mineral = mix(mineral, vec3f(.85,.81,.67), .78 * bleaching);
    mineral = mix(vec3f(.29,.303,.235), mineral, smoothstep(.045, .141, p.z));
    return softLight(mineral, n, v, l, .055, 22.0, sh);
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
    return traceScene(spin(-.085) * uvScreen, vec3f(1.1, -3.0, 1.74), vec3f(0.0, 0.0, .25), 1.04);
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
