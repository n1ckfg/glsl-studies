// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-10-woven-selvedge
// Shuttle-woven selvedge | doubled-back ecru picks enclose a vermilion tracer.
// Ported from textiles/lib/10_woven_selvedge.glsl.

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
fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) { col = vec3f(dot(col, vec3f(0.299,0.587,0.114))); }
    return vec4f(col,1.0);
}

fn spun(dye: vec3f, side_in: f32, phase: f32, fp: f32) -> vec3f {
    let side = clamp(side_in,-1.0,1.0);
    let crown = sqrt(max(0.0,1.0-side*side));
    let helix = phase+2.5*asin(side);
    let plies = band(helix,fp*10.0);
    let lint = band(3.0*helix+side,fp*30.0);
    return dye*(0.56+0.39*crown-0.19*side+0.073*plies+0.037*lint);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = turn(0.27)*fieldCoord(frag_coord);
    let edge = 0.38+0.098*sin(2.3*p.y)+0.021*sin(7.0*p.y);
    let g = vec2f((p.x-edge)*17.0, p.y*20.0);
    let fp = pixel()*20.0;
    var c = backdrop(p, vec3f(0.45,0.375,0.30));
    c = c*(1.0-0.45*exp(-max(g.x-0.95,0.0)*0.98));
    let ix = floor(g.x+0.5);
    let iy = floor(g.y+0.5);
    let wobble = 0.055*sin(2.1*g.y+ix)+0.032*sin(0.72*g.y+ix*3.0);
    let x = g.x-ix-wobble;
    let drift = 0.044*sin(1.5*g.x+iy*2.0)*(1.0-smoothstep(-4.0,-0.5,g.x));
    let y = g.y-iy-drift;
    let parity = 1.0-2.0*md(ix+iy,2.0);
    let zw = 0.29*parity*cos(PI*y);
    var zf = -0.29*parity*cos(PI*x);
    let width = mix(0.43,0.38,hash(vec2f(ix,5.0)));
    let warpMask = aa(abs(x)-width,fp)*step(ix,0.1);
    var weftMask = aa(abs(y)-0.389,fp);
    let indigo = mix(vec3f(0.138,0.228,0.283), vec3f(0.29,0.40,0.43), hash(vec2f(ix,3.0))*0.75);
    var dye = select(vec3f(0.83,0.79,0.64), indigo, ix < -6.5);
    if (ix == -3.0 || ix == -4.0) { dye = vec3f(0.66,0.204,0.154); }
    var warp = spun(dye, x/width, g.y*9.0+ix, fp);
    let pick = mix(vec3f(0.40,0.48,0.48), vec3f(0.76,0.73,0.61), smoothstep(-7.0,-5.5,g.x));
    var weft = spun(pick, y/0.389, g.x*9.0+iy, fp);
    if (g.x > 0.0) {
        let v = md(g.y+0.5,2.0)-1.0;
        let e = vec2f(g.x/0.65, v/0.5);
        let radius = length(e);
        let signedDist = (radius-1.0)*0.55;
        let theta = atan2(e.y, max(e.x,0.0001));
        weftMask = aa(abs(signedDist)-0.36,fp);
        weft = spun(vec3f(0.78,0.75,0.63), signedDist/0.36, theta*5.0+floor(g.y*0.5)*2.0, fp);
        zf = 0.29*sin(theta);
    }
    if (g.x < 0.0) { c = vec3f(0.095,0.105,0.097); }
    warp = warp*(0.72+0.28*smoothstep(-0.22,0.22,zw));
    weft = weft*(0.73+0.27*smoothstep(-0.22,0.22,zf));
    let warpFront = smoothstep(-0.09,0.09,zw-zf);
    warp = warp*(1.0-0.21*(1.0-warpFront)*exp(-sq((abs(y-0.055)-0.38)/0.135)));
    weft = weft*(1.0-0.23*warpFront*exp(-sq((abs(x-0.06)-width)/0.15)));
    c = mix(c,warp,warpMask);
    c = mix(c,weft,weftMask);
    c = mix(c,warp,warpFront*warpMask);
    return finish(c*(0.96+0.065*noise(p*2.0)));
}
