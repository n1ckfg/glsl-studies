// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-optics-lib-11-overlapping-blades-of-a-variable-iris
// Overlapping blades of a variable iris
// Ported from optics/lib/11_overlapping_blades_of_a_variable_iris.glsl.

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

const PI: f32 = 3.14159265;
const FAR: f32 = 24.0;
fn sq(x: f32) -> f32 { return x*x; }
fn spin(a: f32) -> mat2x2f { return mat2x2f(cos(a),sin(a),-sin(a),cos(a)); }
fn box3(p: vec3f, halfSize: vec3f, fillet: f32) -> f32 {
    let q = abs(p)-halfSize+fillet;
    return length(max(q,vec3f(0.0)))+min(max(q.x,max(q.y,q.z)),0.0)-fillet;
}
fn extrude(profile: f32, cap: f32, bevel: f32) -> f32 {
    let q = vec2f(profile,cap)+bevel;
    return length(max(q,vec2f(0.0)))+min(max(q.x,q.y),0.0)-bevel;
}
fn disk(p: vec3f, r: f32, h: f32, b: f32) -> f32 { return extrude(length(p.xz)-r,abs(p.y)-h,b); }
fn nearer(a: vec2f, b: vec2f) -> vec2f { return select(b,a,a.x<b.x); }
fn md(x: f32, y: f32) -> f32 { return x - y*floor(x/y); }
fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) { col = vec3f(dot(col, vec3f(0.299,0.587,0.114))); }
    return vec4f(col,1.0);
}

struct Finish { base: vec3f, metal: f32, rough: f32 };
struct View { eye: vec3f, at: vec3f, focal: f32 };
fn view() -> View { return View(vec3f(1.78,3.40,2.58),vec3f(0.0,0.22,0.0),3.75); }
fn aperture() -> f32 { return clamp(0.34+0.19*sin(u.time)+0.23*u.open,0.12,0.65); }
fn ringBody(p: vec3f, outer: f32, inner: f32, h: f32, bevel: f32) -> f32 {
    return extrude(max(length(p.xz)-outer,inner-length(p.xz)),abs(p.y)-h,bevel);
}
fn leafCoords(p: vec3f) -> vec3f {
    let r = length(p.xz);
    let a = atan2(p.z,p.x);
    let open = aperture();
    let sector = 2.0*PI/9.0;
    let circum = open/cos(0.5*sector);
    let turn = acos(clamp(open/max(r,circum),0.0,1.0))-0.5*sector;
    let pivot = 0.27+0.74*open;
    let sweep = (a-pivot-turn-0.13*max(r-circum,0.0))/sector;
    return vec3f(fract(sweep),floor(sweep),r*cos(md(a-pivot,sector)-sector*0.5)-open);
}
fn scene(p: vec3f) -> vec2f {
    let r = length(p.xz);
    var m = vec2f(ringBody(p-vec3f(0.0,0.118,0.0),1.116,0.825,0.115,0.028),2.0);
    var lid = ringBody(p-vec3f(0.0,0.287,0.0),1.101,0.810,0.057,0.016);
    lid = max(lid,min(p.x+0.27*p.z,p.z-0.37*p.x));
    let phi = atan2(p.z,p.x);
    let sector = md(phi+0.53,2.0944)-1.0472;
    let topFastener = vec2f(r*cos(sector)-0.972,r*sin(sector));
    let screwHole = length(topFastener)-0.040;
    lid = max(lid,-screwHole);
    m = nearer(m,vec2f(lid,2.0));
    if (min(p.x+0.27*p.z,p.z-0.37*p.x) < -0.04) {
        let head = vec3f(topFastener.x,p.y-0.327,topFastener.y);
        var screw = disk(head,0.033,0.008,0.003);
        screw = max(screw,-box3(head-vec3f(0.0,0.008,0.0),vec3f(0.019,0.004,0.004),0.001));
        m = nearer(m,vec2f(screw,3.0));
    }
    m = nearer(m,vec2f(ringBody(p-vec3f(0.0,0.219,0.0),1.122,1.071,0.027,0.009),3.0));
    let leaf = leafCoords(p);
    let level = 0.240+0.018*(1.0-leaf.x)+0.012*smoothstep(0.46,0.85,r);
    let blade = max(max(-leaf.z,r-0.992),abs(p.y-level)-0.011);
    m = nearer(m,vec2f(blade,4.0));
    let angle = atan2(p.z,p.x);
    let folded = md(angle+0.3491,0.698132)-0.3491;
    let pin = vec3f(r*cos(folded)-0.938,p.y-0.263,r*sin(folded));
    m = nearer(m,vec2f(disk(pin,0.033,0.031,0.006),5.0));
    let pegAngle = -0.57+0.9*aperture();
    let at = spin(-pegAngle)*p.xz-vec2f(1.105,0.0);
    let lever = box3(vec3f(at.x-0.10,p.y-0.216,at.y),vec3f(0.144,0.033,0.046),0.018);
    return nearer(m,vec2f(lever,5.0));
}
fn floorColor(p: vec3f) -> vec3f {
    let r = length(p.xz);
    let card = vec3f(0.74,0.626,0.398);
    var reticle = min(abs(r-0.115)-0.005,abs(r-0.40)-0.006);
    reticle = min(reticle,max(min(abs(p.x),abs(p.z))-0.003,abs(r-0.18)-0.075));
    return mix(mix(card,vec3f(0.065,0.086,0.084),1.0-smoothstep(0.0,0.004,reticle)),vec3f(0.124,0.146,0.158),smoothstep(0.701,0.704,r));
}
fn material(p: vec3f, id: f32) -> Finish {
    let r = length(p.xz);
    let a = atan2(p.z,p.x);
    if (id == 2.0) { return Finish(vec3f(0.108,0.129,0.146)*(0.975+0.025*cos(r*864.0)),0.825,0.18); }
    if (id == 3.0) { return Finish(vec3f(0.09,0.105,0.114)*(0.82+0.18*cos(a*140.0)),0.72,0.22); }
    if (id == 5.0) { return Finish(vec3f(0.58,0.365,0.133),0.91,0.175); }
    let leaf = leafCoords(p);
    let sheen = 0.5+0.5*cos(leaf.y*0.698+0.62);
    let lip = smoothstep(0.002,0.047,leaf.x);
    return Finish(mix(vec3f(0.034,0.050,0.062),vec3f(0.158,0.180,0.192),sheen)*(0.76+0.24*lip),0.83,0.235);
}
fn sky(d: vec3f, p: vec3f, rough: f32) -> vec3f {
    var c = mix(vec3f(0.045,0.052,0.066),vec3f(0.30,0.36,0.42),smoothstep(-0.20,0.8,d.y));
    let a = normalize(d+vec3f(0.07*p.x,0.025*p.y,0.08*p.z));
    let uv = a.xz/max(0.15,a.y);
    let blur = 0.085+rough*0.89;
    let panel = 1.0-smoothstep(-blur,blur,max(abs(uv.x+0.55)-0.63,abs(uv.y+0.33)-0.83));
    let strip = 1.0-smoothstep(-blur,blur,max(abs(uv.x-1.32)-0.17,abs(uv.y-0.27)-1.55));
    let flag = 1.0-smoothstep(-blur,blur,max(abs(uv.y-1.7)-0.23,abs(uv.x)-1.75));
    let above = smoothstep(0.05,0.25,a.y);
    let azimuth = atan2(a.z,a.x);
    let vertical = exp(-sq((azimuth+0.95)/(0.095+rough*0.54)))*
                   smoothstep(-0.65,-0.15,a.y)*(1.0-smoothstep(0.39,0.78,a.y));
    let window = exp(-sq((azimuth-2.45)/(0.20+rough*0.6)))*
                 smoothstep(-0.26,-0.03,a.y)*(1.0-smoothstep(0.48,0.8,a.y));
    c = c+vec3f(1.95,2.08,2.19)*vertical+vec3f(1.36,1.14,0.90)*window;
    return c*(1.0-0.79*flag*above)+above*(vec3f(1.85,1.78,1.67)*panel+vec3f(1.47,1.77,2.16)*strip);
}
fn surfaceNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0012,0.0);
    return normalize(vec3f(scene(p+e.xyy).x-scene(p-e.xyy).x,
                           scene(p+e.yxy).x-scene(p-e.yxy).x,
                           scene(p+e.yyx).x-scene(p-e.yyx).x));
}
fn trace(o: vec3f, d: vec3f, limit: f32) -> vec2f {
    var t = 0.002;
    for (var j: i32 = 0; j < 190; j = j + 1) {
        let m = scene(o+t*d);
        if (m.x < 0.00066) { return vec2f(t,m.y); }
        t = t+max(0.00045,m.x*0.85);
        if (t > limit) { break; }
    }
    return vec2f(limit,-1.0);
}
fn shadow(p: vec3f, l: vec3f) -> f32 {
    var t = 0.018;
    var visibility = 1.0;
    for (var j: i32 = 0; j < 33; j = j + 1) {
        let m = scene(p+l*t);
        if (m.y == 1.0) {
            visibility = min(visibility,0.69+0.31*clamp(m.x*4.4/t,0.0,1.0));
            t = t+clamp(abs(m.x)*0.79,0.045,0.25);
        } else {
            visibility = min(visibility,clamp(4.1*m.x/t,0.055,1.0));
            if (visibility < 0.065) { break; }
            t = t+clamp(m.x*0.85,0.013,0.23);
        }
        if (t > 2.35) { break; }
    }
    return visibility;
}
fn microfacet(n: vec3f, eye: vec3f, light: vec3f, roughness: f32) -> f32 {
    let halfVector = normalize(eye+light);
    let ndl = max(dot(n,light),0.0);
    let ndv = max(dot(n,eye),0.01);
    let nh = max(dot(n,halfVector),0.0);
    let width = max(0.015,pow(roughness,4.0));
    let distribution = width/(PI*sq(nh*nh*(width-1.0)+1.0));
    return min(3.0,distribution*ndl/(4.0*(ndl+0.16)*(ndv+0.16)));
}
fn opaque(p: vec3f, n: vec3f, rd: vec3f, id: f32) -> vec3f {
    let m = material(p,id);
    let l = normalize(vec3f(-2.6,4.6,2.2)-p*0.24);
    let shade = shadow(p+0.003*n,l);
    var ao = 1.0;
    for (var j: i32 = 1; j <= 3; j = j + 1) {
        let s = 0.038*f32(j*j);
        ao = ao-max(0.0,s-scene(p+n*s).x)/s*(0.15/f32(j));
    }
    let reflection = reflect(rd,n);
    var env = sky(reflection,p,m.rough);
    if (m.metal > 0.35) {
        for (var j: i32 = 1; j < 4; j = j + 1) {
            let s = 0.08*f32(j*j);
            env = env*mix(0.72,1.0,smoothstep(0.003,0.5,scene(p+n*0.007+s*reflection).x/s));
        }
    }
    let cosI = clamp(-dot(rd,n),0.0,1.0);
    let F = mix(mix(vec3f(0.032),m.base,m.metal),vec3f(0.95),pow(1.0-cosI,5.0));
    let diffuse = m.base*(1.0-0.87*m.metal)*(0.28+0.17*max(n.y,0.0)+0.86*max(dot(n,l),0.0)*shade);
    var softbox = vec3f(0.63,0.59,0.54)*microfacet(n,-rd,l,m.rough)*shade;
    let side = normalize(vec3f(2.7,1.9,-0.6)-0.20*p);
    softbox = softbox+vec3f(0.24,0.31,0.38)*microfacet(n,-rd,side,m.rough);
    return max(vec3f(0.0),ao*(diffuse+F*(env*(0.65+0.35*shade)+softbox)));
}
fn render(offset: vec2f, frag_coord: vec4f) -> vec3f {
    let camera = view();
    let forward = normalize(camera.at-camera.eye);
    let right = normalize(cross(forward,vec3f(0.0,1.0,0.0)));
    let up = cross(right,forward);
    let fc = vec2f(frag_coord.x, u.res.y-frag_coord.y);
    var uv = (2.0*(fc+offset)-u.res)/max(1.0,min(u.res.y,u.res.x*0.75));
    if (u.cam_mode == 1) { uv = uv*0.4; }
    let rd = normalize(camera.focal*forward+uv.x*right+uv.y*up);
    let groundT = select(FAR,min(FAR,-camera.eye.y/rd.y),rd.y < -0.002);
    let h = trace(camera.eye,rd,groundT);
    let p = camera.eye+rd*h.x;
    if (h.y < 0.0) {
        if (groundT >= FAR) { return floorColor(vec3f(0.0,0.0,-12.0))*0.58; }
        let light = normalize(vec3f(-2.6,4.6,2.2)-0.24*p);
        let sh = shadow(p+vec3f(0.0,0.003,0.0),light);
        let illumination = 0.58+0.49*exp(-0.086*dot(p.xz-vec2f(-0.7,1.4),p.xz-vec2f(-0.7,1.4)));
        return floorColor(p)*(0.32+0.68*sh)*illumination;
    }
    let n = surfaceNormal(p);
    return opaque(p,n,rd,h.y);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let a = render(vec2f(-0.375,0.125),frag_coord)+render(vec2f(0.125,0.375),frag_coord);
    let b = render(vec2f(0.375,-0.125),frag_coord)+render(vec2f(-0.125,-0.375),frag_coord);
    let linear = max(vec3f(0.0),0.25*(a+b));
    let c = pow(linear/(0.90+0.36*linear),vec3f(0.45455));
    return finish(clamp(c,vec3f(0.0),vec3f(1.0)));
}
