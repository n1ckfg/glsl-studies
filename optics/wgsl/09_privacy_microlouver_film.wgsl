// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-optics-lib-09-privacy-microlouver-film
// Privacy microlouver film
// Ported from optics/lib/09_privacy_microlouver_film.glsl.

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
fn box3(p: vec3f, halfSize: vec3f, fillet: f32) -> f32 {
    let q = abs(p)-halfSize+fillet;
    return length(max(q,vec3f(0.0)))+min(max(q.x,max(q.y,q.z)),0.0)-fillet;
}
fn nearer(a: vec2f, b: vec2f) -> vec2f { return select(b,a,a.x<b.x); }
fn line(x: f32, width: f32) -> f32 { return 1.0-smoothstep(width,width+0.003,abs(x)); }
fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let d = dot(n,i);
    let k = 1.0-eta*eta*(1.0-d*d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta*i-(eta*d+sqrt(k))*n;
}
fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) { col = vec3f(dot(col, vec3f(0.299,0.587,0.114))); }
    return vec4f(col,1.0);
}

struct Finish { base: vec3f, metal: f32, rough: f32 };
struct View { eye: vec3f, at: vec3f, focal: f32 };
const INDEX: f32 = 1.48;
const EXTINCTION: vec3f = vec3f(0.82,0.43,0.35);
fn view() -> View {
    let yaw = 0.38+0.45*sin(u.time);
    return View(vec3f(3.18*sin(yaw),2.88,3.18*cos(yaw)),vec3f(0.0,0.15,0.0),3.48);
}
fn rise(x: f32) -> f32 { return 0.154+0.57*sq(max(x+0.22,0.0)); }
fn volume(p: vec3f) -> f32 {
    let q = p-vec3f(0.13,rise(p.x),-0.03);
    return box3(q,vec3f(0.75,0.013,0.78),0.009)*0.54;
}
fn scene(p: vec3f) -> vec2f {
    var m = vec2f(volume(p),1.0);
    let body = box3(p-vec3f(0.0,0.055,0.0),vec3f(1.20,0.052,0.746),0.046);
    m = nearer(m,vec2f(body,2.0));
    let panel = box3(p-vec3f(0.0,0.110,0.0),vec3f(1.146,0.006,0.690),0.005);
    return nearer(m,vec2f(panel,3.0));
}
fn display(p: vec2f) -> vec3f {
    let q = p-vec2f(-0.18,0.05);
    let r = length(q);
    let a = atan2(q.y,q.x);
    var c = mix(vec3f(0.019,0.073,0.12),vec3f(0.056,0.163,0.188),clamp(0.5+0.32*p.x,0.0,1.0));
    for (var j: i32 = 0; j < 5; j = j + 1) {
        let k = f32(j);
        let hue = mix(vec3f(1.10,0.266,0.046),vec3f(0.034,0.74,0.66),smoothstep(1.0,3.0,k));
        let ring = line(r-0.15-0.14*k,0.049);
        c = mix(c,hue,ring*(0.32+0.68*smoothstep(-0.63,-0.58,cos(a+0.37*k))));
    }
    return c;
}
fn floorColor(p: vec3f) -> vec3f { return vec3f(0.31,0.315,0.298); }
fn material(p: vec3f, id: f32) -> Finish {
    if (id == 2.0) { return Finish(vec3f(0.084,0.109,0.115),0.66,0.25); }
    return Finish(display(p.xz),0.04,0.16);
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
fn boardHit(o: vec3f, d: vec3f) -> vec3f {
    if (d.y >= -0.006) { let light = sky(d,o,0.16); return light/(1.0+0.80*light); }
    let p = o-d*(o.y/d.y);
    return floorColor(p)*(0.59+0.46*exp(-0.086*dot(p.xz-vec2f(-0.7,1.4),p.xz-vec2f(-0.7,1.4))));
}
fn behind(o: vec3f, d: vec3f) -> vec3f {
    let floorT = select(FAR,clamp(-o.y/d.y,0.0,FAR),d.y < -0.006);
    let h = trace(o,d,floorT);
    if (h.y > 1.0) { let p = o+d*h.x; return opaque(p,surfaceNormal(p),d,h.y); }
    return boardHit(o,d);
}
fn boundaryNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0011,0.0);
    return normalize(vec3f(volume(p+e.xyy)-volume(p-e.xyy),
                           volume(p+e.yxy)-volume(p-e.yxy),
                           volume(p+e.yyx)-volume(p-e.yyx)));
}
fn traverse(o: vec3f, d: vec3f) -> f32 {
    var t = 0.003;
    for (var i: i32 = 0; i < 105; i = i + 1) {
        let s = -volume(o+d*t);
        if (s < 0.00045) { break; }
        t = t+clamp(s*0.91,0.0006,0.45);
        if (t > 4.0) { break; }
    }
    return t;
}
fn lens(p: vec3f, n: vec3f, rd: vec3f) -> vec3f {
    let ior = INDEX;
    let incidence = clamp(dot(-rd,n),0.0,1.0);
    var v = refract_(rd,n,1.0/ior);
    var o = p-n*0.002;
    var depth = traverse(o,v);
    var end = o+v*depth;
    var en = boundaryNormal(end);
    var outDir = refract_(v,-en,ior);
    for (var bounce: i32 = 0; bounce < 3; bounce = bounce + 1) {
        if (dot(outDir,outDir) > 0.1) { break; }
        v = reflect(v,en);
        o = end-en*0.002;
        let back = traverse(o,v);
        depth = depth+back;
        end = o+v*back;
        en = boundaryNormal(end);
        outDir = refract_(v,-en,ior);
    }
    let hitGlass = dot(outDir,outDir) < 0.1;
    let ray = select(outDir,reflect(v,-en),hitGlass);
    var trans = select(behind(end+en*0.006,ray),sky(ray,end,0.24)*0.37,hitGlass);
    let slope = 1.14*max(p.x+0.22,0.0);
    let tangent = normalize(vec3f(1.0,slope,0.0));
    let dx = dot(end-p,tangent);
    let pitch = 0.013;
    let duty = clamp(0.13+abs(dx)/pitch,0.13,1.0);
    let phase = (p.x+0.29*slope*slope)/pitch+0.5*dx/pitch;
    let width = clamp(fwidth(phase),0.02,1.0);
    let a = phase-width*0.5;
    let b = phase+width*0.5;
    let blocked = ((floor(b)-floor(a))*duty+min(fract(b),duty)-min(fract(a),duty))/width;
    trans = mix(trans,vec3f(0.009,0.015,0.020),clamp(blocked,0.0,1.0));
    let atten = exp(-EXTINCTION*depth);
    let base = sq((ior-1.0)/(ior+1.0));
    let f = base+(1.0-base)*pow(1.0-incidence,5.0);
    var reflected = sky(reflect(rd,n),p,0.07);
    if (reflect(rd,n).y < -0.01) { reflected = boardHit(p,reflect(rd,n)); }
    return mix(trans*atten,reflected,clamp(f,0.025,0.98));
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
    if (h.y == 1.0) { return lens(p,n,rd); }
    return opaque(p,n,rd,h.y);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let a = render(vec2f(-0.24,0.18),frag_coord);
    let b = render(vec2f(0.24,-0.18),frag_coord);
    let linear = max(vec3f(0.0),0.5*(a+b));
    let c = pow(linear/(0.90+0.36*linear),vec3f(0.45455));
    return finish(clamp(c,vec3f(0.0),vec3f(1.0)));
}
