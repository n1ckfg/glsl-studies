// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-06-satin-stitch-embroidery-following-a-contour
// Turned satin stitch | silk leaves worked on flax.
// Ported from textiles/lib/06_satin_stitch_embroidery_following_a_contour.glsl.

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

fn leaf(c_in: vec3f, point: vec2f, base: vec2f, angle: f32, size: f32, silk: vec3f) -> vec3f {
    var c = c_in;
    let q = turn(angle)*(point-base)/size;
    let fp = pixel()/size;
    let t = clamp(q.y,0.0,1.0);
    let mid = 0.11*sin(PI*t)-0.065*t;
    let width = 0.25*pow(max(0.0,sin(PI*t)),0.83)*(0.82+0.30*t);
    let x = q.x-mid;
    let along = q.y-(0.49-0.36*t+0.19*sin(PI*t))*x;
    let index = floor(along*33.0+0.5);
    let r = hash(vec2f(index,angle));
    let off = fract(along*33.0+0.5)-0.5;
    let endD = max(abs(x)-width-(r-0.5)*0.006, max(-q.y,q.y-1.0));
    let arc = sqrt(max(0.0,1.0-sq(clamp(off/0.509,-1.0,1.0))));
    let span = clamp(x/max(0.001,width),-1.0,1.0);
    let top = sqrt(max(0.0,1.0-span*span));
    let floss = TAU*(3.0*off+2.1*x+0.16*sin(7.0*q.y)+r*0.38);
    let twist = band(floss,TAU*99.0*fp);
    let filament = 0.5+0.5*band(floss*1.8+0.7*sin(16.0*x),TAU*175.0*fp);
    let reflection = exp(-sq((span+0.30+0.13*sin(8.0*q.y)+0.16*(r-0.5))*2.8));
    let light = 0.50+0.34*arc+0.18*top-0.16*span;
    var color = silk*light*(0.87+0.13*r+0.11*twist)
        + vec3f(0.32,0.26,0.17)*reflection*(0.18+0.55*arc+0.32*filament);
    let rim = 1.0-smoothstep(0.0,0.019,-endD);
    let eye = exp(-sq((endD+0.002)*121.0))*exp(-sq(off*2.7));
    color = color*(1.0-0.29*rim-0.17*eye);
    let needleHole = exp(-sq((endD-0.003)*96.0)-sq(off*2.8));
    c = c*(1.0-0.21*needleHole-0.28*exp(-max(endD,0.0)*53.0)*(0.55+0.45*span));
    c = mix(c,color,aa(endD,fp));
    return c;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = turn(-0.28)*fieldCoord(frag_coord);
    let cloth = weave((p+0.005*sin(13.0*p.yx))*68.0, pixel()*68.0);
    var c = vec3f(0.57,0.58,0.48)*cloth*(0.87+0.13*noise(p*5.0));
    let stemX = 0.07+0.22*p.y-0.18*p.y*p.y;
    let stem = max(abs(p.x-stemX)-0.011, max(-0.98-p.y,p.y-0.74));
    c = mix(c, vec3f(0.39,0.46,0.28)*(0.78+0.17*band(p.y*260.0+(p.x-stemX)*170.0,pixel()*305.0)), aa(stem,pixel()));
    c = leaf(c, p, vec2f(-0.035,-0.48), -0.89, 0.88, vec3f(0.64,0.24,0.15));
    c = leaf(c, p, vec2f(0.058,-0.055), 0.94, 1.01, vec3f(0.78,0.42,0.21));
    c = leaf(c, p, vec2f(0.112,0.29), -0.53, 0.74, vec3f(0.62,0.31,0.17));
    return finish(c);
}
