// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-08-winged-samara-seed
// Paired Amur maple fruit under transmitted light.
// Ported from plants/lib/08_winged_samara_seed.glsl.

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
fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let v = b - a;
    return length(p - a - v*clamp(dot(p - a, v)/dot(v,v), 0.0, 1.0));
}

// Project each wing into its own tilted local frame. The rounded tip and
// thin neck share a continuous outline, independent of the vein pattern.
fn mericarp(back: vec3f, p: vec2f, lengthWing: f32, tilt: f32, width: f32, seed: f32) -> vec3f {
    let q = turn(-tilt)*p;
    let t = clamp(q.x/lengthWing, 0.0, 1.0);
    let curve = .07*sin(3.14159*t) - .032*t*t;
    let chord = width*(.97 + .037*sin(17.0*t + seed) + .016*sin(41.0*t))*(.10 + .90*smoothstep(.03,.64,t))*sqrt(max(0.0, 1.0 - pow(t,4.4)));
    let y = q.y - curve + .020*t*t*sin(8.0*t + seed);
    let d = max(abs(y + .68*chord) - chord, max(-q.x, q.x - lengthWing));
    let crossWing = clamp((.32*chord - y)/max(.0005, 2.0*chord), 0.0, 1.0);
    // Long, oblique veins branch out of the spar and run into the free margin.
    let v = t - .56*crossWing*(.25 + .75*t) + .072*crossWing*crossWing;
    let capillary = fbm(vec2f(v*103.0, crossWing*8.7) + seed);
    let mainVein = abs(fract(v*13.0 + .16*sin(21.0*v) + .5) - .5);
    let vein = exp(-10.0*mainVein);
    let fork = exp(-17.0*abs(fract(v*13.0 + .47*smoothstep(.22,.85,crossWing) + .5) - .5));
    let mesh = fbm(vec2f(v*180.0, crossWing*30.0) + seed);
    let pigment = sat(.19 + .50*(1.0 - crossWing) - .18*sin(t*4.0) + .22*mesh + .13*capillary);
    var membrane = mix(vec3f(.94,.73,.34), vec3f(.71,.255,.115), pigment);
    membrane = mix(membrane, vec3f(.93,.79,.43), .5*smoothstep(.65,.99,t));
    let secondary = exp(-12.0*abs(fract(v*26.0 + .37*sin(crossWing*3.0 + 14.0*t) + .5) - .5));
    let camber = sin(3.14159*crossWing + .75*t);
    membrane = membrane*(.77 + .26*mesh + .12*capillary + .085*camber - .09*vein - .050*secondary - .055*fork*smoothstep(.2,.65,crossWing));
    let radial = 8.7*crossWing*(.7 + .25*t) + 1.30*t + 1.6*t*t + .14*sin(4.0*crossWing + 8.0*t);
    let strand = exp(-16.0*abs(fract(radial + .5) - .5));
    membrane = membrane*(1.0 - .21*strand*(.35 + .65*capillary));
    let spar = exp(-abs(y - .30*chord)/(.004 + .008*(1.0 - t)));
    membrane = mix(membrane, vec3f(.49,.29,.105), spar*.78);
    let col = mix(back, membrane, cover(d)*(.83 + .15*vein));
    let e = turn(.28)*(q - vec2f(.055,-.027))/vec2f(.163,.098);
    let r = dot(e,e);
    let z = sqrt(max(.0001, 1.0 - r));
    let grooves = fbm(vec2f(e.x*4.0, e.y*14.0 + 1.1*sin(3.0*e.x)) + seed);
    let n = normalize(vec3f(turn(tilt)*e, z));
    var nut = mix(vec3f(.31,.28,.11), vec3f(.68,.59,.27), grooves);
    nut = nut*(.50 + .58*max(0.0, dot(n, normalize(vec3f(-.48,.66,.63)))));
    let dimple = length((e - vec2f(-.18,.21))*vec2f(1.4,2.2));
    nut = nut*(1.0 - .25*exp(-4.0*dimple*dimple));
    nut = nut + vec3f(.12,.09,.037)*pow(max(n.z,0.0), 5.0);
    return mix(col, nut, cover(r - 1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let joint = vec2f(-.08,-.21);
    let grain = fbm(p*8.0);
    var paper = mix(vec3f(.78,.735,.615), vec3f(.94,.91,.80), .51 + .28*grain - .10*dot(p,p));
    let q = p - joint;
    paper = paper*(1.0 - .20*exp(-dot((q - vec2f(.07,-.135))*vec2f(2.6,6.0),
                                      (q - vec2f(.07,-.135))*vec2f(2.6,6.0))));
    let stalk = segment(q, vec2f(-.024,-.014), vec2f(-.108,.28));
    paper = mix(paper, vec3f(.39,.33,.16), cover(stalk - .011));
    var col = mericarp(paper, q, .89, 2.64, .133, 9.0);
    col = mericarp(col, q, 1.08, .57, .199, 1.0);
    return finish(col);
}
