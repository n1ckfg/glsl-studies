// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-12-velvet
// Cut velvet | light grazes a folded and brushed garnet pile.
// Ported from textiles/lib/12_velvet.glsl.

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

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

fn sat(x: f32) -> f32 { return clamp(x,0.0,1.0); }
fn sq(x: f32) -> f32 { return x*x; }
fn hash(p: vec2f) -> f32 {
    var v = fract(p.xyx*vec3f(0.1031,0.11369,0.13787));
    v = v + vec3f(dot(v, v.yzx + 19.19));
    return fract((v.x+v.y)*v.z);
}
fn noise(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2f(1.0,0.0)),f.x),
               mix(hash(i+vec2f(0.0,1.0)),hash(i+1.0),f.x),f.y);
}
fn pixel() -> f32 { return 2.0/max(1.0,min(u.res.x,u.res.y)); }
fn fieldCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (fc - 0.5*u.res)*pixel();
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}
fn turn(a: f32) -> mat2x2f { return mat2x2f(cos(a),sin(a),-sin(a),cos(a)); }
fn aa(d: f32, footprint: f32) -> f32 { return 1.0 - smoothstep(-footprint*0.55,footprint*0.55,d); }
fn band(phase: f32, footprint: f32) -> f32 { return cos(phase)*exp(-0.11*sq(min(footprint,12.0))); }
fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) { col = vec3f(dot(col, vec3f(0.299,0.587,0.114))); }
    return vec4f(col,1.0);
}

fn drape(p: vec2f) -> f32 {
    let tuck = 2.4*p.x+0.95*p.y+0.38*sin(2.2*p.y);
    return 0.17*sin(tuck)-0.115*exp(-sq((tuck-0.18)*1.9))
           +0.075*sin(4.9*p.y-1.9*p.x+0.62*sin(2.0*p.x));
}
fn pile(p: vec2f, face: f32, fp: f32) -> vec3f {
    let e = 0.003;
    let deriv = vec2f(drape(p+vec2f(e,0.0))-drape(p-vec2f(e,0.0)),
                      drape(p+vec2f(0.0,e))-drape(p-vec2f(0.0,e)))/(2.0*e);
    let n = normalize(vec3f(-deriv,1.0));
    let trail = p.y+0.36*sin(2.1*p.x)-0.17*p.x;
    let brush = exp(-sq((trail-0.09)*3.9))*(0.79+0.21*noise(p*4.0));
    let lay = 1.03+face*1.82+2.05*brush+0.58*deriv.x+0.32*(noise(p*6.0)-0.5);
    let axis = vec2f(cos(lay),sin(lay));
    let nap = dot(axis,normalize(vec2f(-0.75,0.53)));
    let light = normalize(vec3f(-0.77,0.48,0.39));
    let rake = sat(0.45+0.80*dot(n,light));
    let sheen = pow(rake,1.9)*(0.49+0.49*nap);
    var c = vec3f(0.255,0.051,0.108)*(0.63+0.53*rake)+vec3f(0.57,0.188,0.263)*sheen;
    let g = p*117.0;
    let cell = floor(g);
    let footprint = fp*117.0;
    var radiance = 0.0;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = cell+vec2f(f32(i),f32(j));
            let seed = hash(id);
            let start = id+vec2f(hash(id+7.0),seed);
            let direction = turn((seed-0.5)*0.88)*axis;
            let len = 0.62+0.70*hash(id+13.0);
            let rel = g-start;
            let t = sat(dot(rel,direction)/len);
            let dist = length(rel-direction*len*t);
            let fibre = aa(dist-(0.067+0.044*(1.0-t)),max(0.025,footprint));
            radiance = radiance + fibre*mix(-0.21,0.64,t)*(0.55+0.45*seed);
        }
    }
    let perp = vec2f(-axis.y,axis.x);
    let fluff = 0.56*noise(p*80.0)+0.44*noise(p*36.0+axis*0.7);
    let fibrePhase = dot(fract(g)-0.5,perp)*TAU+TAU*hash(cell);
    let fly = 0.5+0.5*band(fibrePhase,fp*735.0);
    c = c*(0.79+0.26*fluff+0.065*fly+radiance*(1.0-smoothstep(0.64,1.7,footprint)));
    return c;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = turn(-0.18)*fieldCoord(frag_coord);
    let fp = pixel();
    let crest = p.y+0.61+0.22*p.x-0.12*sin(2.1*p.x);
    var c = pile(p,0.0,fp)*(1.0-0.64*exp(-max(crest,0.0)*13.0));
    let nap = 0.009*noise(vec2f(p.x*278.0,3.0))+0.006*noise(vec2f(p.x*88.0,6.0));
    let folded = vec2f(p.x+0.18,crest*0.82-0.32);
    var face = pile(folded,1.0,fp);
    face = face + vec3f(0.18,0.076,0.11)*exp(-sq((crest+0.055)*11.0));
    face = face*(0.86+0.14*smoothstep(-0.12,0.0,crest));
    c = mix(c,face,aa(crest-nap,fp));
    let tips = exp(-sq((crest-nap)*170.0));
    c = c + vec3f(0.077,0.035,0.044)*tips*(0.4+0.6*noise(vec2f(p.x*172.0,1.0)));
    return finish(c);
}
