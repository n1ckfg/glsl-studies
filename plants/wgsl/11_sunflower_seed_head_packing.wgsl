// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-11-sunflower-seed-head-packing
// Maturing sunflower capitulum, with retained florets and striped achenes.
// Ported from plants/lib/11_sunflower_seed_head_packing.glsl.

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

fn sceneCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / max(1.0, min(u.res.x, u.res.y));
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn pixel() -> f32 { return 2.0 / min(u.res.x, u.res.y); }
fn sat(x: f32) -> f32 { return clamp(x,0.0,1.0); }
fn hash(p: vec2f) -> f32 {
    var q: vec3f = fract(p.xyx * vec3f(.1031,.1030,.0973));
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
    return .56*noise2(p) + .28*noise2(p*2.07 + 11.0) + .16*noise2(p*4.13 - 5.0);
}
fn cover(d: f32) -> f32 {
    let aa = max(.00001, min(fwidth(d), .2))*.65;
    return 1.0 - smoothstep(-aa, aa, d);
}
fn turn(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }
fn modF(x: f32, y: f32) -> f32 { return x - y*floor(x/y); }

const tau: f32 = 6.2831853;
fn ligules(col_in: vec3f, p: vec2f, ring: f32) -> vec3f {
    var col = col_in;
    let count = mix(26.0, 33.0, ring);
    let a = atan2(p.y, p.x + .00001);
    let index = round(a*count/tau + .39*ring);
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        let id = modF(index + f32(j), count);
        let seed = hash(vec2f(id,ring));
        let phi = (id - .39*ring + .22*(seed - .5))*tau/count;
        let q = turn(-phi)*p;
        let t = sat((q.x - .59)/(.25 + .15*seed));
        let bend = (seed - .48)*.14*t*t + .025*sin(5.0*t + id)*t;
        let width = (.047 + .025*hash(vec2f(id + 3.0, ring)))*pow(max(0.0, sin(3.14159*t)), .61);
        let v = (q.y - bend)/max(.001, width);
        let d = max(abs(q.y - bend) - width, max(.59 - q.x, q.x - (.84 + .15*seed)));
        let curl = .47 + .36*cos(2.9*v + .8*seed) + .15*sin(6.0*t + id);
        var pigment = mix(vec3f(.71,.35,.049), vec3f(.99,.78,.22), sat(.32 + .5*t + .23*curl));
        pigment = pigment*(.80 + .18*curl + .032*cos(21.0*v + t*2.0) + .025*seed);
        pigment = pigment*(.67 + .33*smoothstep(.63,.86,q.x) + .06*curl);
        pigment = pigment + vec3f(.060,.044,.014)*exp(-29.0*abs(abs(v) - .89));
        col = mix(col, pigment, 1.0 - smoothstep(-pixel(), pixel(), d));
    }
    return col;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    var q = turn(.15)*(p - vec2f(.015,.02));
    q = vec2f(q.x, q.y/.82);
    let r = length(q);
    let a = atan2(q.y, q.x + .00001);
    var bg = mix(vec3f(.075,.12,.102), vec3f(.23,.29,.16), .63*fbm(p*3.0) + .14);
    let stem = abs(p.x - .17 + .23*p.y) - .042;
    bg = mix(bg, vec3f(.23,.32,.12)*(.79 + .20*cos(76.0*p.x)), cover(max(stem, p.y + .33)));
    var col = ligules(bg, q, 0.0);
    col = ligules(col, q, 1.0);
    let rim = .707 + .009*sin(29.0*a + .8*sin(4.0*a));
    let husk = fbm(q*vec2f(64.0,90.0));
    col = mix(col, mix(vec3f(.29,.21,.072), vec3f(.55,.39,.11), husk), cover(r - rim));
    // Locate neighbouring sites by inverting the square-root spiral.
    let g = q + vec2f(.012*sin(5.0*q.y), .010*sin(6.0*q.x));
    let expected = dot(g,g)*1090.0/(.69*.69);
    var closest = 40.0;
    var best = 0.0;
    var local = vec2f(0.0);
    var axisv = vec2f(1.0,0.0);
    for (var j: i32 = -76; j <= 76; j = j + 1) {
        let i = floor(expected) + f32(j);
        if (i < 0.0 || i >= 1090.0) { continue; }
        let theta = i*2.39996323;
        let ray = vec2f(cos(theta), sin(theta));
        let perp = vec2f(-ray.y, ray.x);
        let v = g - .69*sqrt((i + .5)/1090.0)*ray;
        var e = vec2f(dot(v,ray), dot(v,perp))/vec2f(.0225,.0182);
        e = vec2f(e.x, e.y*(1.0 + .13*clamp(e.x,-1.0,1.0)));
        let d = dot(e,e);
        if (d < closest) {
            closest = d;
            local = e;
            best = i;
            axisv = ray;
        }
    }
    let seed = hash(vec2f(best,1.0));
    let maturity = smoothstep(.18,.43, r + .04*sin(4.0*a));
    let shell = sqrt(max(0.0, 1.0 - min(closest,1.0)));
    let slope = local.x*axisv + local.y*vec2f(-axisv.y, axisv.x);
    let n = normalize(vec3f(slope*.57 + q*.45, shell + .16));
    let light = max(0.0, dot(n, normalize(vec3f(-.49,.62,.64))));
    let stripe = exp(-65.0*pow(abs(abs(local.y) - .37 - .07*sin(3.0*local.x + seed)), 2.0));
    var achene = mix(vec3f(.145,.118,.085), vec3f(.32,.265,.174), seed);
    achene = achene + vec3f(.36,.31,.22)*stripe*(.31 + .61*seed);
    achene = achene*(.62 + .63*light);
    let throat = length(local);
    var floret = mix(vec3f(.36,.21,.074), vec3f(.89,.56,.15),
        exp(-8.0*abs(throat - .64 - .13*cos(5.0*atan2(local.y, local.x + .001) + best)))*(.58 + .30*seed) + .20*shell);
    floret = floret + vec3f(.27,.19,.045)*exp(-19.0*dot(local - .12, local - .12));
    col = mix(col, mix(floret, achene, maturity), (1.0 - smoothstep(.97,1.10,closest))*cover(r - .695));
    return finish(col);
}
