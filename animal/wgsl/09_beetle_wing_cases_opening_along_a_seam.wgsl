// Beetle wing cases opening along a seam
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-09-beetle-wing-cases-opening-along-a-seam
// Beetle wing cases opening along a seam.
// Ported from animal/lib/09_beetle_wing_cases_opening_along_a_seam.glsl.
// uOpen / uTime animate the elytra. The standard Uniforms block adds grayscale/macro modes.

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

var<private> skipMembrane: bool = false;
const KEY: vec3f = vec3f(-.68, -.35, .86);

fn openAmount() -> f32 { return clamp(.57 + .43 * u.open + .37 * sin(1.1 * u.time), 0.0, 1.0); }
fn elytron(p_in: vec3f, g: f32) -> vec3f {
    var p = p_in;
    p = vec3f(abs(p.x), p.y, p.z);
    p = p - vec3f(.115, .32, .30);
    p = vec3f(spin(-.95 * g) * p.xy, p.z);
    let xz = spin(-.53 * g) * p.xz;
    p = vec3f(xz.x, p.y, xz.y);
    p = vec3f(p.x, spin(.27 * g) * p.yz);
    return p + vec3f(.115, .32, .30);
}
fn wingFrame(p_in: vec3f, g: f32) -> vec3f {
    var p = p_in;
    p = vec3f(abs(p.x), p.y, p.z);
    p = p - vec3f(.16, .25, .23);
    p = vec3f(spin(-1.45 * g) * p.xy, p.z);
    p = vec3f(p.x, spin(.36 * g) * p.yz);
    return p;
}
fn leaf(p: vec2f) -> f32 { return -.12 + .068 * cos(p.x * 1.8) + .028 * p.y + .015 * cos(2.0 * p.y + .5 * p.x); }
fn field(p: vec3f) -> vec2f {
    let g = openAmount();
    var q = p;
    q = vec3f(abs(q.x), q.y, q.z);
    var hit = vec2f((p.z - leaf(p.xy)) * .84, 0.0);
    let abdomen = oval(p - vec3f(0.0, -.125, .223), vec3f(.36, .65, .208));
    if (abdomen < hit.x) { hit = vec2f(abdomen, 1.0); }
    var e = elytron(p, g) - vec3f(0.0, -.157, .258);
    e = vec3f(e.x * (1.0 + .20 * max(0.0, -e.y)), e.y, e.z);
    let shellRad = vec3f(.473, .697, .36);
    let outer = oval(e, shellRad);
    let inner = oval(e - vec3f(0.0, 0.0, -.013), shellRad - vec3f(.024, .025, .019));
    let cover = max(max(outer, -inner), max(.001 - e.x, -.025 - e.z));
    if (cover < hit.x) { hit = vec2f(cover, 2.0); }
    let w = wingFrame(p, g);
    let t = sat(-w.y / 1.08);
    let span = (.206 + .046 * g) * pow(max(0.0, sin(PI * t)), .64) * (.66 + .58 * t) + .008;
    let fold = (1.0 - g) * .065 * abs(sin(PI * t * 2.3)) + .035 * t * sin(8.0 * w.x + 4.0 * t);
    let membrane = max(max(abs(w.x - .084 * t) - span, max(w.y, -w.y - 1.08)), abs(w.z - fold) - .007) * .68;
    if (!skipMembrane && membrane < hit.x) { hit = vec2f(membrane, 3.0); }
    var collar = p - vec3f(0.0, .375, .341);
    collar = vec3f(collar.x / (1.0 - .43 * clamp(collar.y, -.22, .22)), collar.y, collar.z);
    let thorax = max(oval(collar, vec3f(.358, .252, .206)), -collar.y - .17);
    if (thorax < hit.x) { hit = vec2f(thorax, 4.0); }
    let head = oval(p - vec3f(0.0, .632, .241), vec3f(.218, .185, .149));
    if (head < hit.x) { hit = vec2f(head, 5.0); }
    let eye = oval(q - vec3f(.175, .649, .265), vec3f(.071, .094, .079));
    if (eye < hit.x) { hit = vec2f(eye, 6.0); }
    for (var i: i32 = 0; i < 3; i = i + 1) {
        let j = f32(i);
        let fore = 1.0 - j;
        let root = vec3f(.24, .29 - .264 * j, .205);
        let knee = root + vec3f(.208 + .045 * j, .12 * fore, .007);
        var ankle = knee + vec3f(.122, .17 * fore - .045, -.163);
        ankle = vec3f(ankle.x, ankle.y, leaf(vec2f(ankle.x, ankle.y)) + .054);
        var toe = ankle + vec3f(.076, .060 * fore - .019, 0.0);
        toe = vec3f(toe.x, toe.y, leaf(toe.xy) + .031);
        var sole = toe + vec3f(.073, .050 * fore - .01, 0.0);
        sole = vec3f(sole.x, sole.y, leaf(sole.xy) + .010);
        var claw = sole + vec3f(.033, .017 * fore, 0.0);
        claw = vec3f(claw.x, claw.y, leaf(claw.xy) + .002);
        var leg = min(capsule(q, root, knee, .045, .038), capsule(q, knee, ankle, .035, .021));
        leg = min(leg, capsule(q, ankle, toe, .024, .014));
        leg = min(leg, capsule(q, toe, sole, .018, .012));
        leg = min(leg, capsule(q, sole, claw, .012, .0025));
        if (leg < hit.x) { hit = vec2f(leg, 7.0); }
    }
    let a = vec3f(.122, .755, .268);
    let b = a + vec3f(.076, .143, .063);
    let c = b + vec3f(.087, .071, .011);
    var feeler = min(capsule(q, a, b, .014, .009), capsule(q, b, c, .009, .014));
    feeler = min(feeler, oval(q - c, vec3f(.032, .019, .020)));
    let palp = vec3f(.112, .765, .191);
    feeler = min(feeler, capsule(q, palp, palp + vec3f(.037, .060, -.023), .025, .011));
    if (feeler < hit.x) { hit = vec2f(feeler, 7.0); }
    return hit;
}
fn spot(p: vec2f, c: vec2f, r: vec2f) -> f32 { return length((p - c) / r); }
fn backdrop(uv: vec2f) -> vec3f { return vec3f(.25, .33, .156); }
fn colorHit(p: vec3f, n: vec3f, v: vec3f, l: vec3f, sh: f32, id: f32) -> vec3f {
    if (id < .5) {
        let f = spin(-.30) * p.xy;
        let branch = abs(fract((f.y - .54 * abs(f.x)) / .55 + .5) - .5);
        let ribs = gauss(f.x / .019) + .54 * gauss(branch / .023);
        let fibers = noise2(vec2f(f.x * 90.0, (f.y - .56 * abs(f.x)) * 150.0));
        let leafColor = mix(vec3f(.175,.273,.114), vec3f(.36,.432,.195), grain(f * 4.0));
        return softLight(leafColor * (.96 + .09 * fibers) + vec3f(.061,.052,.024) * ribs, n, v, l, .036, 28.0, sh);
    }
    let speck = grain(p.xy * 102.0);
    var c = vec3f(0.0);
    var gloss = .16;
    if (id < 1.5) {
        let ring = fract((p.y + .9) * 9.0 + .17 * sq(p.x / .37));
        c = mix(vec3f(.102,.071,.046), vec3f(.26,.148,.071), .34 + .24 * speck + .26 * smoothstep(.04, .26, ring));
        c = c * (.69 + .31 * smoothstep(.02, .16, ring));
    } else if (id < 2.5) {
        let e = elytron(p, openAmount());
        let s = e.xy;
        var marks = min(spot(s, vec2f(.245, .006), vec2f(.093, .11)), spot(s, vec2f(.23, -.49), vec2f(.092, .10)));
        marks = min(marks, min(spot(s, vec2f(.42, -.232), vec2f(.073, .097)), spot(s, vec2f(0.0, .252), vec2f(.068, .08))));
        marks = marks + .034 * sin(44.0 * s.y + 53.0 * s.x) + .018 * sin(81.0 * s.x);
        c = mix(vec3f(.73,.214,.068), vec3f(.047,.043,.037), 1.0 - smoothstep(.95, 1.04, marks));
        let finePits = pow(noise2(s * 164.0), 6.0);
        c = c * (1.0 - .20 * finePits);
        c = c * (.85 + .19 * speck + .07 * smoothstep(-.65, .10, s.y));
        gloss = .40;
        let reflected = pow(max(0.0, dot(reflect(-v, n), normalize(vec3f(-.47, .20, .87)))), 15.0);
        c = c + vec3f(.14,.12,.105) * reflected;
    } else if (id < 3.5) {
        let w = wingFrame(p, openAmount());
        let t = -w.y;
        let fan = atan2(w.x + .045, max(.025, t));
        let vein = pow(.5 + .5 * cos(39.0 * fan + 5.0 * t * t), 28.0);
        let crossbar = gauss((t - .63 - .28 * w.x) / .009) + gauss((t - .84 + .47 * w.x) / .007);
        c = mix(vec3f(.50,.484,.309), vec3f(.22,.183,.105), sat(.82 * vein + .60 * crossbar));
        c = c + .07 * vec3f(.6,.8,1.0) * (.5 + .5 * cos(6.0 * t + 20.0 * w.x));
        gloss = .22;
    } else if (id < 4.5) {
        let side = abs(p.x);
        let ivory = smoothstep(.194, .245, side + .25 * (p.y - .39) + .013 * sin(p.y * 24.0)) * smoothstep(.315, .42, p.y);
        c = mix(vec3f(.068,.067,.054), vec3f(.85,.81,.64), ivory);
        c = c * (.90 + .13 * speck);
        gloss = .23;
    } else if (id < 5.5) {
        let frons = spot(vec2f(abs(p.x), p.y), vec2f(.102, .738), vec2f(.030, .035));
        c = mix(vec3f(.081,.078,.060), vec3f(.70,.65,.49), .74 * (1.0 - smoothstep(.79, 1.08, frons))) * (.83 + .32 * speck);
    } else if (id < 6.5) {
        var uv = vec2f(atan2(n.y, n.x), n.z) * 33.0;
        uv = vec2f(uv.x + .5 * gmod(floor(uv.y), 2.0), uv.y);
        c = vec3f(.075,.064,.053) * (.75 + .4 * cos(TAU * uv.x) * cos(TAU * uv.y));
        gloss = .24;
    } else {
        c = vec3f(.19,.138,.077) * (.84 + .29 * speck);
    }
    return softLight(c, n, v, l, gloss, select(40.0, 72.0, id == 2.0), sh);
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
    let front = colorHit(p, normal, view, key, shadow, hit.y);
    if (hit.y != 3.0) { return front; }
    skipMembrane = true;
    let through = p - view * .022;
    var dist = 0.0;
    var behind = vec2f(0.0, 0.0);
    for (var k: i32 = 0; k < 96; k = k + 1) {
        behind = field(through - view * dist);
        if (behind.x < .001 || dist > 3.0) { break; }
        dist = dist + clamp(.71 * behind.x, .001, .22);
    }
    let base = through - view * dist;
    let bn = surfaceNormal(base, .002);
    let transmitted = colorHit(base, bn, view, key, visibility(base + bn * .004, key, .016), behind.y);
    let w = wingFrame(p, openAmount());
    let fan = atan2(w.x + .045, max(.025, -w.y));
    let vein = pow(.5 + .5 * cos(39.0 * fan + 5.0 * w.y * w.y), 25.0);
    skipMembrane = false;
    return mix(transmitted * vec3f(.94,.89,.76), front, .26 + .53 * vein);
}

fn sampleFrame(uvScreen: vec2f) -> vec3f {
    return traceScene(spin(-.34) * uvScreen, vec3f(1.35, 1.37, 2.48), vec3f(0.0, -.08, .23), 1.01 + .14 * openAmount());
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
