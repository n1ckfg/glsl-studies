// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-05-terry-cloth-loop-pile
// Woven terry towelling | raised cotton loops above a woven ground.
// Ported from textiles/lib/05_terry_cloth_loop_pile.glsl.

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
fn md(x: f32, y: f32) -> f32 { return x - y*floor(x/y); }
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
fn loopPoint(t: f32, root: vec2f, seed: f32, lean: f32) -> vec3f {
    let a = PI*t;
    let lift = sin(a);
    let sway = sin(TAU*t);
    let x = -0.37*cos(a)-0.070*sway+0.04*sin(3.0*a)+lean*lift;
    let y = (0.55+0.37*seed)*lift + 0.14*sway + 0.08*sin(3.0*a)*seed;
    return vec3f(root+vec2f(x,y), lift*(0.44+0.18*seed)-0.25*root.y);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    var p = turn(-0.25)*fieldCoord(frag_coord);
    p.x = p.x + 0.10*sin(1.9*p.y);
    let g = p*7.1;
    let fp = pixel()*7.1;
    let ground = vec3f(0.44,0.53,0.48)*weave(g*3.5, fp*3.5);
    var hit = emptyYarn();
    var shade = 1.0;
    for (var j: i32 = -2; j <= 1; j = j + 1) {
        let row = floor(g.y/0.64)+f32(j);
        let y = row*0.64;
        if (y > -3.65 && y < -2.15) { continue; }
        let offset = 0.42*md(row,2.0);
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let col = floor(g.x-offset+0.5)+f32(i);
            let id = vec2f(col,row);
            let seed = hash(id);
            let foot = vec2f(col+offset+0.25*(hash(id+6.0)-0.5), y+0.22*(seed-0.5));
            var lean = 0.28*sin(0.36*col+0.73*row)+0.51*(hash(id+19.0)-0.5);
            var dye = mix(vec3f(0.49,0.67,0.60), vec3f(0.82,0.86,0.72), 0.29+0.42*seed);
            if (md(row+6.0,27.0) < 2.0) { dye = vec3f(0.27,0.43,0.42); }
            lean = lean + 0.21*sin(col*0.81+seed*3.4)+0.26*sin(row*0.32);
            var a = loopPoint(0.0,foot,seed,lean);
            var uu = seed;
            for (var k: i32 = 1; k <= 14; k = k + 1) {
                let b = loopPoint(f32(k)/14.0,foot,seed,lean);
                let radius = 0.132+0.032*seed;
                let contact = segment(g+vec2f(0.10,0.11),a.xy,b.xy);
                shade = min(shade, 0.50+0.50*smoothstep(radius,radius+0.23,contact));
                strand(&hit, g, a, b, radius, uu, 34.0, fp, dye);
                uu = uu + length(b-a);
                a = b;
            }
        }
    }
    var c = ground*shade;
    if (hit.coverage > 0.0) {
        var loops = yarnColor(hit,fp,34.0,0.67);
        let wool = noise(g*37.0+vec2f(2.0*hit.phase));
        loops = loops*(0.90+0.18*wool);
        loops = loops + vec3f(0.039,0.042,0.030)*pow(1.0-hit.crown,2.0)*wool;
        c = mix(c, loops*(0.93+0.12*hit.crown), hit.coverage);
    }
    c = c*(0.95+0.09*noise(p*1.7));
    return finish(c);
}
