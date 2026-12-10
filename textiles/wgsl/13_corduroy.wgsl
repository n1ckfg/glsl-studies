// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-13-corduroy
// Wide-wale corduroy | cut filling tufts on a worn trouser-pocket edge.
// Ported from textiles/lib/13_corduroy.glsl.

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
fn md(x: f32, y: f32) -> f32 { return x - y*floor(x/y); }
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
fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let v = b-a;
    return length(p-a-v*sat(dot(p-a,v)/max(dot(v,v),1e-8)));
}
fn weave(uv: vec2f, fp: f32) -> f32 {
    let g = uv + 0.105*vec2f(noise(vec2f(uv.y*0.17,1.0)), noise(vec2f(uv.x*0.17,6.0)));
    let cell = floor(g+0.5);
    let f = fract(g+0.5)-0.5;
    let parity = 1.0 - 2.0*md(cell.x+cell.y,2.0);
    let roundness = sqrt(max(vec2f(0.0), 1.0-(f*f)/(0.515*0.515)));
    let z = roundness*0.56 + parity*vec2f(cos(PI*f.y), -cos(PI*f.x))*0.21;
    let warp = smoothstep(-0.075,0.075,z.x-z.y);
    let arc = mix(roundness.y,roundness.x,warp);
    let face = mix(f.y,-f.x,warp);
    let thread = mix(g.x+f.y*0.87, g.y-f.x*0.87, warp);
    let twist = band(thread*15.0, fp*15.0);
    let contact = 1.0 - 0.26*exp(-abs(z.x-z.y)*9.0);
    let value = (0.62+0.36*arc+0.24*face+0.063*twist)*contact;
    return mix(value,0.88,smoothstep(0.30,1.15,fp));
}
fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) { col = vec3f(dot(col, vec3f(0.299,0.587,0.114))); }
    return vec4f(col,1.0);
}

fn wales(p: vec2f, fp: f32) -> vec3f {
    var uv = p;
    uv.x = uv.x + 0.045*sin(2.6*p.y-0.6*p.x)+0.025*sin(4.8*p.y+0.4*p.x);
    let uu = uv.x*6.75;
    let id = floor(uu+0.5);
    var q = fract(uu+0.5)-0.5;
    let seed = hash(vec2f(id,4.0));
    let ridges = noise(vec2f(id,p.y*61.0));
    q = q + 0.014*(ridges-0.5)+0.009*band(159.0*p.y+6.0*seed,fp*159.0);
    let width = 0.412+0.027*seed+0.015*(noise(vec2f(id,p.y*16.0))-0.5);
    let side = clamp(q/width,-1.0,1.0);
    let crown = sqrt(max(0.0,1.0-side*side));
    let n = normalize(vec3f(side,0.09*sin(p.y*5.0),0.29+0.76*crown));
    let light = max(0.0,dot(n,normalize(vec3f(-0.65,0.42,0.64))));
    let ground = vec3f(0.29,0.235,0.151)*weave(p*83.0,fp*83.0);
    let tuft = vec2f((q*7.2), p.y*100.0+2.0*abs(q)+0.2*noise(p*39.0));
    let cluster = noise(tuft*1.8);
    let pile = 0.5+0.5*band(TAU*(tuft.y+1.8*tuft.x+1.3*cluster),fp*720.0);
    let ripple = 0.5+0.5*band(TAU*(tuft.y*0.43-0.9*tuft.x+0.55*noise(tuft)),fp*320.0);
    let fringe = 0.026*(cluster-0.4)+0.015*(noise(p*172.0)-0.5);
    let dye = mix(vec3f(0.55,0.39,0.226), vec3f(0.735,0.56,0.345), seed*0.34+0.38*cluster);
    let grid = p*111.0;
    let cell = floor(grid);
    var lint = 0.0;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let cellID = cell+vec2f(f32(i),f32(j));
            let rand = hash(cellID);
            let root = cellID+vec2f(rand,hash(cellID+5.0));
            let tangent = normalize(vec2f(1.2*side+0.61*(rand-0.5),0.70+0.37*rand));
            let delta = grid-root;
            let t = sat(dot(delta,tangent));
            let dist = length(delta-t*tangent);
            lint = lint + aa(dist-0.10,fp*111.0)*mix(-0.15,0.53,t);
        }
    }
    var rib = dye*(0.51+0.55*light+0.11*pile+0.09*ripple+lint*(1.0-smoothstep(0.7,1.6,fp*111.0)));
    rib = rib + vec3f(0.103,0.083,0.052)*crown*(0.3+0.7*cluster);
    let surface = abs(q)-width-fringe;
    return mix(ground*(0.77+0.20*crown),rib,aa(surface,fp*6.75));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = turn(0.24)*fieldCoord(frag_coord);
    let fp = pixel();
    let lip = p.y+0.50-0.16*p.x+0.087*sin(2.3*p.x);
    var c = wales(p,fp)*(1.0-0.50*exp(-max(lip,0.0)*20.0));
    let pocket = turn(-0.58)*vec2f(p.x,lip+0.05);
    var front = wales(pocket,fp);
    front = front*(0.82+0.20*exp(-sq((lip+0.056)*14.0)));
    c = mix(c,front,aa(lip,fp));
    for (var i: i32 = 0; i < 2; i = i + 1) {
        let q = vec2f(md(p.x+0.035*f32(i),0.112)-0.056, lip+0.043+0.070*f32(i));
        let d = segment(q, vec2f(-0.035,0.0), vec2f(0.035,-0.002));
        c = c*(1.0-0.47*exp(-sq(d/0.014)));
        let thread = vec3f(0.87,0.69,0.43)*(0.77+0.13*band(420.0*q.x+280.0*q.y,fp*470.0));
        c = mix(c,thread,aa(d-0.006,fp));
    }
    c = c*(0.93+0.10*noise(p*1.9));
    return finish(c);
}
