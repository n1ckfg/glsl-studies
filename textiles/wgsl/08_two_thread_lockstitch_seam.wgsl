// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-08-two-thread-lockstitch-seam
// Balanced 301 lockstitch | oblique section through two cloth plies.
// Ported from textiles/lib/08_two_thread_lockstitch_seam.glsl.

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
fn backdrop(p: vec2f, tint: vec3f) -> vec3f {
    return tint*(0.86+0.20*noise(p*3.0)+0.07*noise(p*32.0)+0.045*noise(p*130.0));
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
fn spline(a: vec3f, b: vec3f, c: vec3f, d: vec3f, t: f32) -> vec3f {
    return 0.5*((2.0*b)+(-a+c)*t+(2.0*a-5.0*b+4.0*c-d)*t*t+(-a+3.0*b-3.0*c+d)*t*t*t);
}

struct Yarn { z: f32, coverage: f32, side: f32, crown: f32, phase: f32, normal: vec3f, dye: vec3f };
fn emptyYarn() -> Yarn { return Yarn(-1000.0,0.0,0.0,0.0,0.0,vec3f(0.0,0.0,1.0),vec3f(0.0)); }
fn strand(hit: ptr<function, Yarn>, p: vec2f, a: vec3f, b: vec3f, radius: f32, uu: f32, pitch: f32,
          fp: f32, dye: vec3f) {
    let v = b-a;
    let len = max(length(v),0.00001);
    let axis = v/len;
    let projected = max(dot(v.xy,v.xy),0.0000001);
    let along = dot(p-a.xy,v.xy)/projected;
    let across = vec2f(-v.y,v.x)/sqrt(projected);
    let signedDistance = dot(p-a.xy,across);
    let dist = length(p-a.xy-sat(along)*v.xy);
    if (dist > radius+0.6*fp) { return; }
    let height = sqrt(max(0.0, radius*radius-signedDistance*signedDistance))*len/sqrt(projected);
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
    let broad = band(hit.phase,pitch*fp);
    let hair = band(4.0*hit.phase+1.7*hit.side,4.0*pitch*fp);
    let key = normalize(vec3f(-0.52,0.65,0.58));
    let lambert = max(0.0,dot(hit.normal,key));
    let satin = pow(max(0.0,dot(hit.normal,normalize(key+vec3f(0.0,0.0,1.0)))),9.0);
    return hit.dye*(0.44+0.61*lambert+0.09*broad+0.042*hair)
          + vec3f(0.12,0.10,0.075)*satin*softness;
}

const needleKnots: array<vec3f,10> = array<vec3f,10>(
    vec3f(-0.50,0.327,0.05), vec3f(-0.18,0.325,0.06), vec3f(-0.072,0.287,0.045),
    vec3f(-0.052,0.070,-0.047), vec3f(-0.052,-0.035,-0.056), vec3f(0.010,-0.086,0.029),
    vec3f(0.063,-0.014,0.082), vec3f(0.047,0.235,0.080), vec3f(0.124,0.325,0.073), vec3f(0.50,0.327,0.05));
const bobbinKnots: array<vec3f,10> = array<vec3f,10>(
    vec3f(-0.50,-0.325,0.054), vec3f(-0.19,-0.326,0.047), vec3f(-0.091,-0.29,0.061),
    vec3f(-0.077,-0.087,0.049), vec3f(-0.045,-0.004,0.035), vec3f(0.012,0.043,0.01),
    vec3f(0.053,-0.018,-0.060), vec3f(0.087,-0.25,-0.027), vec3f(0.158,-0.322,0.05), vec3f(0.50,-0.325,0.054));
fn stitchPoint(k: i32, needle: bool) -> vec3f {
    let kk = clamp(k,0,9);
    if (needle) { return needleKnots[kk]; }
    return bobbinKnots[kk];
}
fn threadPath(hit: ptr<function, Yarn>, p: vec2f, needle: bool, fp: f32, dye: vec3f) {
    var uu = 0.0;
    for (var i: i32 = 0; i < 9; i = i + 1) {
        let a = stitchPoint(i-1,needle);
        let b = stitchPoint(i,needle);
        let c = stitchPoint(i+1,needle);
        let d = stitchPoint(i+2,needle);
        var prev = b;
        for (var j: i32 = 1; j <= 6; j = j + 1) {
            let next = spline(a,b,c,d,f32(j)/6.0);
            strand(hit,p,prev,next,select(0.023,0.022,needle),uu,207.0,fp,dye);
            uu = uu + length(next-prev);
            prev = next;
        }
    }
}
fn section(p: vec2f, fp: f32, side: f32) -> vec3f {
    let g0 = vec2f(p.x*14.0, p.y*17.0);
    let row = floor(g0.y+0.5);
    let gx = g0.x + 0.5*md(row,2.0);
    let gy = g0.y;
    let id = floor(vec2f(gx,gy)+0.5);
    let q0 = fract(vec2f(gx,gy)+0.5)-0.5;
    let seed = hash(id);
    var q = q0;
    q.y = q.y + 0.10*sin(1.8*gx+row)+0.056*(seed-0.5);
    q.x = q.x + 0.041*sin(2.8*gy+seed);
    var d = length(q/vec2f(0.49+0.07*seed, 0.37+0.07*hash(id+14.0)));
    d = d + 0.07*(noise(q*12.0+id)-0.5);
    let phase = atan2(q.y, q.x+0.00001) + seed*TAU;
    let cut = q + vec2f(0.06*cos(phase*2.0),0.06*sin(phase*2.0));
    let fibres = noise(cut*16.0+id)*1.7-0.65+0.35*band(phase*4.0+d*12.0,fp*220.0);
    var crossYarn = mix(vec3f(0.48,0.48,0.405), vec3f(0.71,0.70,0.57), seed);
    if (side < 0.0) { crossYarn = mix(crossYarn, vec3f(0.36,0.47,0.45), 0.54); }
    let lengthYarn = mix(vec3f(0.19,0.29,0.29), vec3f(0.36,0.40,0.34), 0.5+0.5*band(g0.y*TAU+0.9*sin(gx),fp*90.0));
    return mix(lengthYarn, crossYarn*(0.68+0.28*sqrt(max(0.0,1.0-d*d))+0.075*fibres), aa(d-1.0,fp*22.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    var p = turn(-0.14)*fieldCoord(frag_coord)*0.92;
    let fp = pixel()*0.92;
    p.y = p.y - 0.067*sin(1.7*p.x);
    let x = fract(p.x+0.5)-0.5;
    let dent = 0.035*exp(-sq(x/0.104));
    let halfHeight = 0.30-dent;
    let depth = p.y-halfHeight;
    var c = backdrop(p, vec3f(0.30,0.266,0.224));
    let shadow = abs(p.y+0.065)-0.35;
    c = c*(1.0-0.50*exp(-max(shadow,0.0)*10.0));
    let top = max(-depth,depth-0.29);
    let topcloth = vec3f(0.42,0.49,0.43)*weave(vec2f(p.x*66.0,p.y*118.0),fp*88.0);
    c = mix(c, topcloth*(0.78+0.21*smoothstep(0.0,0.2,depth)), aa(top,fp));
    let rough = 0.0075*(noise(p*142.0)-0.5);
    let wall = abs(p.y)-halfHeight+rough;
    var cut = section(p,fp,sign(p.y))*(1.0-0.45*exp(-abs(p.y)*102.0));
    cut = cut*(1.0-0.55*exp(-sq(x/0.082))*(0.67+0.33*cos(9.0*p.y)));
    c = mix(c,cut,aa(wall,fp));
    var hit = emptyYarn();
    let samplePoint = vec2f(x, p.y+sign(p.y)*dent);
    var threadShadow = emptyYarn();
    let shadowPoint = samplePoint+vec2f(-0.008,0.013);
    threadPath(&threadShadow,shadowPoint,false,fp*3.0,vec3f(0.0));
    threadPath(&threadShadow,shadowPoint,true,fp*3.0,vec3f(0.0));
    c = c*(1.0-0.33*threadShadow.coverage);
    threadPath(&hit,samplePoint,false,fp,vec3f(0.92,0.81,0.57));
    threadPath(&hit,samplePoint,true,fp,vec3f(0.76,0.225,0.116));
    if (hit.coverage > 0.0) { c = mix(c, yarnColor(hit,fp,207.0,1.1), hit.coverage); }
    return finish(c);
}
