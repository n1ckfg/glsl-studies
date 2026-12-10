// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-09-quilted-batting-between-stitches
// Wholecloth quilt | a cut edge exposes the cotton batting under the stitched channels.
// Ported from textiles/lib/09_quilted_batting_between_stitches.glsl.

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

fn quilting(p: vec2f) -> vec2f {
    return vec2f(p.x+0.76*p.y+0.10*sin(2.8*p.y), p.x-0.76*p.y+0.06*sin(4.0*p.y))*1.53;
}
fn loft(p: vec2f) -> f32 {
    let g = quilting(p);
    let f = abs(sin(PI*g));
    let fill = pow(max(0.00001,f.x*f.y),0.52);
    let edge = abs(fract(g+0.5)-0.5);
    let seam = min(edge.x,edge.y);
    let along = select(g.x,g.y,edge.x<edge.y);
    let gathers = sin(35.0*along+16.0*seam+1.2*sin(13.0*along));
    return 0.165*fill+0.012*gathers*exp(-seam*10.0)*smoothstep(0.0,0.065,seam);
}
fn topCloth(p: vec2f, fp: f32) -> vec3f {
    let e = 0.0025;
    let slope = vec2f(loft(p+vec2f(e,0.0))-loft(p-vec2f(e,0.0)),
                      loft(p+vec2f(0.0,e))-loft(p-vec2f(0.0,e)))/(2.0*e);
    let n = normalize(vec3f(-slope,1.0));
    let light = 0.54+0.48*max(dot(n,normalize(vec3f(-0.55,0.6,0.66))),0.0);
    let g = quilting(p);
    let f = fract(g+0.5)-0.5;
    let first = abs(f.x)<abs(f.y);
    let across = select(f.y,f.x,first);
    let along = select(g.x,g.y,first);
    let course = along*9.0;
    let id = floor(course+0.5);
    let stitch = segment(vec2f(across,fract(course+0.5)-0.5)*vec2f(1.0,1.0/9.0), vec2f(0.0,-0.025), vec2f(0.001,0.025));
    var cloth = vec3f(0.26,0.49,0.48)*weave((p+slope*0.009)*76.0,fp*76.0)*light;
    cloth = cloth*(0.93+0.08*noise(p*4.0));
    cloth = cloth*(1.0-0.30*exp(-abs(across)*73.0));
    let stitchCast = segment(vec2f(across+0.0028,fract(course+0.5)-0.5)*vec2f(1.0,1.0/9.0), vec2f(0.0,-0.025), vec2f(0.001,0.025));
    cloth = cloth*(1.0-0.30*exp(-sq(stitchCast/0.0085)));
    let eye = max(abs(across)-0.004, abs(abs(fract(course+0.5)-0.5)-0.24)*0.11-0.006);
    cloth = cloth*(1.0-0.41*aa(eye,fp));
    let cotton = vec3f(0.84,0.77,0.58)*(0.78+0.17*band(course*21.0+id,fp*260.0));
    return mix(cloth,cotton,aa(stitch-0.0048,fp*1.65));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = turn(-0.18)*fieldCoord(frag_coord);
    let fp = pixel();
    let edge = -0.38+0.074*sin(2.7*p.x+0.7);
    let height = loft(vec2f(p.x,edge));
    let top = edge+0.78*height;
    let bottom = edge-0.073-0.71*height;
    let nap = 0.024*(noise(vec2f(p.x*178.0,3.0))-0.5)+0.006*sin(166.0*p.x);
    var c = backdrop(p, vec3f(0.46,0.382,0.30));
    c = c*(1.0-0.46*exp(-max(bottom-0.028-p.y,0.0)*14.0));
    let filling = aa(bottom-p.y+nap,fp);
    let t = sat((p.y-bottom)/max(0.01,top-bottom));
    let fleecy = noise(vec2f(p.x*53.0,p.y*82.0))+0.5*noise(p*176.0);
    let lanes = p.y*159.0+2.4*sin(18.0*p.x)+1.2*noise(p*36.0);
    let filaments = band(TAU*lanes,fp*770.0);
    let fibre = 0.5+0.5*filaments;
    let slubs = noise(vec2f(p.x*71.0,p.y*163.0));
    var wadding = vec3f(0.88,0.85,0.72)*(0.57+0.19*fleecy+0.10*fibre+0.11*t+0.12*slubs);
    wadding = wadding*(0.84+0.16*sin(PI*t));
    c = mix(c,wadding,filling);
    let backing = abs(p.y-bottom+0.012)-0.019-nap*0.32;
    c = mix(c, vec3f(0.33,0.42,0.35)*weave(p*111.0,fp*111.0), aa(backing,fp));
    let clothUV = vec2f(p.x, p.y-0.78*height*exp(-max(p.y-top,0.0)*9.0));
    c = mix(c, topCloth(clothUV,fp), aa(top-p.y+nap*0.21,fp));
    let lip = abs(p.y-top+0.004*(noise(p*147.0)-0.5))-0.0045;
    c = mix(c, vec3f(0.44,0.60,0.54)*(0.91+0.09*band(p.x*493.0,fp*493.0)), aa(lip,fp));
    return finish(c);
}
