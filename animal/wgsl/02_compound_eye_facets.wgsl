// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-02-compound-eye-facets
// Compound eye facets.
// Ported from animal/lib/02_compound_eye_facets.glsl. The GLSL study only used
// uResolution; the standard Uniforms block adds the grayscale/macro modes.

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

fn pixel() -> f32 { return 2.0 / min(u.res.x, u.res.y); }
fn screenCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (fc - 0.5 * u.res) * pixel();
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}
fn sat(x: f32) -> f32 { return clamp(x, 0.0, 1.0); }
fn gmod(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }
fn gmod2(x: vec2f, y: vec2f) -> vec2f { return x - y * floor(x / y); }

fn hash(p: vec2f) -> f32 {
    var q: vec3f = fract(vec3f(p.xyx) * vec3f(.1031,.1030,.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2f(1.0,0.0)), f.x),
               mix(hash(i + vec2f(0.0,1.0)), hash(i + 1.0), f.x), f.y);
}
fn fbm(p: vec2f) -> f32 {
    return .56 * noise2(p) + .28 * noise2(p * 2.07 + 11.0) + .16 * noise2(p * 4.13 - 5.0);
}
fn cover(d: f32) -> f32 {
    let aa = max(.00001, min(fwidth(d), .2)) * .65;
    return 1.0 - smoothstep(-aa, aa, d);
}
fn turn(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, s, -s, c);
}
fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let v = b - a;
    return length(p - a - v * clamp(dot(p - a, v) / dot(v, v), 0.0, 1.0));
}

const root3: f32 = 1.73205081;

fn bristle(col_in: vec3f, p: vec2f, base: vec2f, tip: vec2f, width: f32) -> vec3f {
    let ray = tip - base;
    let t = sat(dot(p - base, ray) / dot(ray, ray));
    let bend = base + t * ray + .012 * sin(3.1416 * t) * normalize(vec2f(-ray.y, ray.x));
    return mix(col_in, vec3f(.115,.084,.060), cover(length(p - bend) - width * (1.0 - .90 * t)));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = screenCoord(frag_coord);
    let bg = mix(vec3f(.20,.227,.187), vec3f(.47,.46,.345), .38 + .46 * fbm(p * 2.2));
    // The eye sits in a narrow orbital rim embedded in the fly head capsule.
    var cheek = p - vec2f(.19, -.08);
    cheek = vec2f(cheek.x + .11 * cheek.y * cheek.y, cheek.y);
    let head = turn(-.20) * cheek / vec2f(.855, .91);
    let hr = dot(head, head);
    let hz = sqrt(max(.0001, 1.0 - hr));
    let hn = normalize(vec3f(head, hz));
    let fuzz = fbm(p * vec2f(113.0, 51.0));
    var chitin = mix(vec3f(.18,.185,.126), vec3f(.48,.47,.32), fuzz);
    chitin = chitin * (.49 + .58 * max(dot(hn, normalize(vec3f(-.43,.65,.62))), 0.0));
    let scute = abs(head.x - .79 + .21 * head.y + .10 * sin(4.0 * head.y));
    chitin = chitin * (1.0 - .32 * exp(-43.0 * scute));
    var col = mix(bg, chitin, cover(hr - 1.0));
    // The first flagellomere and its arista define the frontal side of the head.
    let antenna = turn(-.46) * (p - vec2f(.762, .38)) / vec2f(.097, .161);
    let ar = dot(antenna, antenna);
    let an = normalize(vec3f(antenna, sqrt(max(.001, 1.0 - ar))));
    var auburn = vec3f(.49,.32,.176) * (.48 + .52 * max(dot(an, normalize(vec3f(-.52,.62,.58))), 0.0));
    auburn = auburn * (.88 + .20 * fbm(p * 120.0));
    col = mix(col, auburn, cover(ar - 1.0));
    let root = vec2f(.790, .443);
    let apex = vec2f(.95, .74);
    col = bristle(col, p, root, apex, .006);
    for (var j: i32 = 1; j < 8; j = j + 1) {
        let v = f32(j) / 8.0;
        let base = mix(root, apex, v);
        let len = .085 * (1.0 - v) + .017;
        col = bristle(col, p, base, base + vec2f(len, .69 * len), .0024);
        col = bristle(col, p, base, base + vec2f(-.32 * len, len), .0021);
    }
    let eye = turn(.20) * (p - vec2f(-.085, .07)) / vec2f(.70, .825);
    let r = length(eye);
    let z = sqrt(max(.00001, 1.0 - r * r));
    let band = abs(r - 1.016);
    let rim = mix(vec3f(.115,.092,.069), vec3f(.49,.417,.252), sat(.42 + .45 * eye.y + .23 * fuzz));
    col = mix(col, rim, cover(band - .033));
    // Project a locally hexagonal sheet onto the dome. The inverse projection
    // yields each optical axis and a tangent basis for that lens's convex cap.
    let density = 24.0;
    let chart = eye / (1.0 + z) * density;
    let cell = vec2f(1.0, root3);
    let av = gmod2(chart + .5 * cell, cell) - .5 * cell;
    let bv = gmod2(chart, cell) - .5 * cell;
    let local = select(bv, av, dot(av, av) < dot(bv, bv));
    let center = (chart - local) / density;
    let id = round((chart - local) * vec2f(2.0, 2.0 / root3));
    let k = dot(center, center);
    let axis = vec3f(2.0 * center, 1.0 - k) / (1.0 + k);
    let tx = normalize(vec3f(1.0 - 2.0 * center.x * center.x / (1.0 + k),
                             -2.0 * center.x * center.y / (1.0 + k),
                             -axis.x));
    let ty = cross(axis, tx);
    let cap = .69 * (local.x * tx + local.y * ty);
    let s = abs(local);
    let edge = .5 - max(s.x, dot(s, vec2f(.5, .5 * root3)));
    let footprint = max(length(dpdx(chart)), length(dpdy(chart)));
    let resolve = 1.0 - smoothstep(.20, .78, footprint);
    let globe = normalize(vec3f(eye, z));
    let lens = normalize(mix(globe, axis + cap, resolve));
    let seam = smoothstep(.007, .075 + .3 * min(.3, footprint), edge);
    let variation = mix(.5, hash(id + 7.0), resolve);
    let pigment = fbm(center * 8.0 + 11.0);
    let L = normalize(vec3f(-.47,.56,.69));
    let H = normalize(L + vec3f(0.0, 0.0, 1.0));
    var shell = mix(vec3f(.285,.061,.047), vec3f(.73,.225,.120), .40 * variation + .6 * pigment);
    let absorption = exp(-18.0 * dot(axis.xy - vec2f(.13,-.12), axis.xy - vec2f(.13,-.12)));
    shell = shell * (1.0 - .51 * absorption);
    shell = shell * (.52 + .60 * max(dot(lens, L), 0.0));
    // A broad softbox establishes globe curvature; its narrow reflection
    // breaks up across the individual hard corneal lens surfaces.
    shell = shell + vec3f(.32,.29,.217) * pow(max(dot(lens, H), 0.0), 12.0);
    shell = shell + vec3f(.73,.71,.56) * pow(max(dot(lens, H), 0.0), 125.0);
    shell = shell * mix(.60, 1.0, mix(.81, seam, resolve));
    let socket = length(local - vec2f(.0, .47));
    shell = shell * (1.0 - .41 * exp(-80.0 * socket * socket) * smoothstep(.60, .75, variation) * resolve);
    let hair = local - vec2f(.015, .43);
    let tactile = segment(hair, vec2f(0.0), vec2f(.12, -.22));
    shell = mix(shell, vec3f(.22,.106,.055), .64 * resolve * (1.0 - smoothstep(.012, .04 + min(.08, footprint * .27), tactile)) * smoothstep(.51, .70, variation));
    col = mix(col, shell, cover(r - 1.0));
    // Mechanosensory setae rise from cuticle at the orbital rim.
    for (var j: i32 = 0; j < 26; j = j + 1) {
        let i = f32(j);
        let ang = -2.42 + 3.65 * i / 25.0;
        let h = hash(vec2f(i, 5.0));
        let normal = vec2f(cos(ang), sin(ang));
        let base = turn(-.20) * (normal * vec2f(.736, .864)) + vec2f(-.085, .07);
        let tip = base + turn(.40 + .35 * h) * normal * (.061 + .070 * h);
        col = bristle(col, p, base, tip, .003 + .002 * h);
    }
    return finish(col);
}
