// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-11-unraveling-knit-with-a-dropped-stitch
// Dropped stockinette stitch | a single course snakes through adjacent loops.
// Ported from textiles/lib/11_unraveling_knit_with_a_dropped_stitch.glsl.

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
fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let v = b-a;
    return length(p-a-v*sat(dot(p-a,v)/max(dot(v,v),1e-8)));
}
fn backdrop(p: vec2f, tint: vec3f) -> vec3f {
    return tint*(0.86+0.20*noise(p*3.0)+0.07*noise(p*32.0)+0.045*noise(p*130.0));
}
fn spline(a: vec3f, b: vec3f, c: vec3f, d: vec3f, t: f32) -> vec3f {
    return 0.5*((2.0*b)+(-a+c)*t+(2.0*a-5.0*b+4.0*c-d)*t*t+(-a+3.0*b-3.0*c+d)*t*t*t);
}
fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) { col = vec3f(dot(col, vec3f(0.299,0.587,0.114))); }
    return vec4f(col,1.0);
}

struct Yarn { z: f32, coverage: f32, side: f32, crown: f32, phase: f32, normal: vec3f, dye: vec3f };
fn emptyYarn() -> Yarn { return Yarn(-1000.0,0.0,0.0,0.0,0.0,vec3f(0.0,0.0,1.0),vec3f(0.0)); }
fn strand(hit: ptr<function, Yarn>, p: vec2f, a: vec3f, b: vec3f, radius_in: f32, uu: f32, pitch: f32,
          fp: f32, dye: vec3f) {
    let v = b-a;
    var radius = radius_in*(0.971+0.063*noise(p*51.0)+0.019*noise(p*133.0));
    let len = max(length(v),0.00001);
    let axis = v/len;
    let projected = max(dot(v.xy,v.xy),0.0000001);
    let along = dot(p-a.xy,v.xy)/projected;
    let across = vec2f(-v.y,v.x)/sqrt(projected);
    let signedDistance = dot(p-a.xy,across);
    let dist = length(p-a.xy-sat(along)*v.xy);
    if (dist > radius+0.61*fp) {
        if (dist > radius*1.75 || fp > radius*0.42) { return; }
        let random = fract(uu*41.327+radius*83.0);
        let hand = select(1.0,-1.0,random<0.5);
        let base = mix(a.xy,b.xy,random) + across*hand*radius*0.78;
        let end = base + across*hand*radius*(0.29+0.52*random) + v.xy*0.51;
        let tHair = sat(dot(p-base,end-base)/max(1e-7,dot(end-base,end-base)));
        let distanceHair = length(p-mix(base,end,tHair));
        let alpha = 0.52*aa(distanceHair-radius*0.021*(1.0-0.62*tHair),fp);
        let zHair = mix(a.z,b.z,random)-radius*0.21;
        if (alpha > 0.01 && zHair > (*hit).z && (*hit).coverage < 0.35) {
            (*hit) = Yarn(zHair,alpha,0.5,0.56,uu*pitch,vec3f(-0.4,0.5,0.76),dye);
        }
        return;
    }
    let height = sqrt(max(0.0, radius*radius - signedDistance*signedDistance))*len/sqrt(projected);
    var t = along + height*v.z/(len*len);
    var z = a.z + along*v.z + height;
    if (t < 0.0 || t > 1.0) {
        t = sat(t);
        let end = a+t*v;
        let radial = p-end.xy;
        z = end.z + sqrt(max(0.0, radius*radius-dot(radial,radial)));
    }
    let coverage = aa(dist-radius,fp);
    if (coverage < 0.002) { return; }
    let depth = z - (1.0-coverage)*radius;
    if (depth <= (*hit).z) { return; }
    var n = normalize(vec3f(p,z)-(a+t*v)+vec3f(0.0,0.0,0.000001));
    let side = clamp(dot(n.xy,across),-1.0,1.0);
    let helix = (uu+t*len)*pitch + 3.0*asin(side);
    n = normalize(n + vec3f(across,0.0)*0.19*sin(helix)*exp(-0.10*sq(min(pitch*fp,10.0))));
    (*hit) = Yarn(depth,coverage,side,max(0.0,n.z),helix,n,dye);
}
fn yarnColor(hit: Yarn, fp: f32, pitch: f32, softness: f32) -> vec3f {
    let broad = band(hit.phase, pitch*fp);
    let hair = band(3.2*hit.phase+11.0*hit.side, 3.2*pitch*fp);
    let filaments = band(60.0*hit.side+1.3*hit.phase+1.6*sin(hit.phase*0.83),92.0*fp);
    let key = normalize(vec3f(-0.52,0.65,0.58));
    let lambert = max(0.0,dot(hit.normal,key));
    let satin = pow(max(0.0,dot(hit.normal,normalize(key+vec3f(0.0,0.0,1.0)))),9.0);
    return hit.dye*(0.44+0.61*lambert+0.085*broad+0.04*hair+0.047*filaments)
          + vec3f(0.12,0.10,0.075)*satin*softness;
}

const knotV: array<vec3f,11> = array<vec3f,11>(
    vec3f(-0.50,0.055,-0.20), vec3f(-0.29,0.08,-0.14),
    vec3f(-0.075,0.29,0.17), vec3f(-0.278,0.804,0.25), vec3f(-0.286,1.10,-0.10),
    vec3f(0.0,1.26,-0.24), vec3f(0.286,1.10,-0.10), vec3f(0.278,0.804,0.25),
    vec3f(0.075,0.29,0.17), vec3f(0.29,0.08,-0.14), vec3f(0.50,0.055,-0.20));
fn knot(k: i32, id: vec2f) -> vec3f {
    let kk = clamp(k,0,10);
    var q = knotV[kk];
    let uu = f32(kk)*0.1;
    if (id.x == 0.0 && id.y >= 0.0) {
        q.x = uu-0.5;
        q.y = 0.055-(0.12+0.16*hash(id))*sin(PI*uu)+0.032*sin(TAU*uu);
        q.z = -0.2+0.18*sin(PI*uu);
    } else if (id.x == 0.0 && id.y == -1.0) {
        q.x = q.x*(1.0+0.34*sin(PI*uu));
        q.y = q.y+0.33*sin(PI*uu);
        q.z = q.z+0.28*sin(PI*uu);
    }
    q.x = q.x + 0.051*sin(PI*uu)*sin(id.x+id.y*2.0);
    var world = id + q.xy;
    world.x = world.x + 0.205*tanh(world.x*1.53)*smoothstep(-1.0,1.0,world.y);
    return vec3f(world, q.z);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = turn(0.17)*fieldCoord(frag_coord);
    var g = p*vec2f(3.78,4.55);
    g.x = g.x + 0.21*sin(0.58*g.y);
    let fp = pixel()*4.3;
    var hit = emptyYarn();
    var c = backdrop(p, vec3f(0.165,0.145,0.145));
    var shade = 1.0;
    let cell = floor(g+vec2f(0.5,0.0));
    for (var j: i32 = -2; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = cell+vec2f(f32(i),f32(j));
            if (abs(g.x-id.x) > 0.99) { continue; }
            let dye = mix(vec3f(0.65,0.38,0.245), vec3f(0.87,0.65,0.44), 0.20+0.47*hash(id));
            var uu = hash(id);
            for (var k: i32 = 0; k < 10; k = k + 1) {
                let a = knot(k-1,id);
                let b = knot(k,id);
                let cc = knot(k+1,id);
                let d = knot(k+2,id);
                var prev = b;
                for (var t: i32 = 1; t <= 3; t = t + 1) {
                    let next = spline(a,b,cc,d,f32(t)/3.0);
                    let r = select(0.174,0.109, id.x == 0.0 && id.y >= 0.0);
                    let ds = segment(g+vec2f(0.087,0.108),prev.xy,next.xy);
                    shade = min(shade, 0.42+0.58*smoothstep(r,r+0.19,ds));
                    strand(&hit, g, prev, next, r, uu, 35.0, fp, dye);
                    uu = uu + length(next-prev);
                    prev = next;
                }
            }
        }
    }
    c = c*shade;
    if (hit.coverage > 0.0) {
        var wool = yarnColor(hit,fp,35.0,0.85);
        let heather = noise(g*43.0+4.0*noise(g*9.0));
        wool = wool*(0.89+0.20*heather);
        wool = wool*(0.80+0.20*smoothstep(-0.15,0.25,hit.z));
        c = mix(c,wool,hit.coverage);
    }
    return finish(c);
}
