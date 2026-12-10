// Lenticular view-selector sheet
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-optics-lib-02-lenticular-view-selector-sheet
// Ported from optics/lib/02_lenticular_view_selector_sheet.glsl.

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

fn hashCell(p: vec2i) -> f32 {
    var h: u32 = u32(p.x)*2246822519u + u32(p.y)*3266489917u + 1597334677u;
    h = h ^ (h >> 16u);
    h = h * 2246822519u;
    return f32(h ^ (h >> 13u)) / 4294967295.0;
}
fn noise2(p: vec2f) -> f32 {
    let i = vec2i(floor(p));
    var f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hashCell(i),hashCell(i+vec2i(1,0)),f.x),
               mix(hashCell(i+vec2i(0,1)),hashCell(i+vec2i(1)),f.x),f.y);
}
fn cloud(p_in: vec2f) -> f32 {
    var p = p_in;
    var n = 0.0;
    var weight = 0.53;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        n = n + weight*noise2(p);
        p = mat2x2f(1.67,1.21,-1.21,1.67)*p+vec2f(5.1,7.6);
        weight = weight*0.48;
    }
    return n;
}
fn inside(d: f32) -> f32 {
    let w = max(0.0001,0.65*fwidth(d));
    return 1.0-smoothstep(-w,w,d);
}
fn coord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (fc-0.5*u.res)/min(u.res.x,u.res.y);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}
fn rotate(a: f32) -> mat2x2f { return mat2x2f(cos(a),sin(a),-sin(a),cos(a)); }
fn cameraRay(p: vec2f, eye: vec3f, aim: vec3f, focal: f32) -> vec3f {
    let forward = normalize(aim-eye);
    let right = normalize(cross(forward,vec3f(0.0,0.0,1.0)));
    return normalize(forward*focal+right*p.x+cross(right,forward)*p.y);
}
fn studio(dir: vec3f) -> vec3f {
    let sky = smoothstep(-0.32,0.80,dir.z);
    var c = mix(vec3f(0.097,0.107,0.105),vec3f(0.50,0.57,0.61),sky);
    let strip = dot(dir,normalize(vec3f(-0.58,-0.21,0.74)));
    let bar = smoothstep(0.83,0.88,strip)*(1.0-smoothstep(0.13,0.20,abs(dir.y+0.24)));
    let panel = smoothstep(0.915,0.971,dot(dir,normalize(vec3f(0.69,0.20,0.66))));
    c = c + vec3f(0.93,0.92,0.85)*bar + vec3f(0.75,0.83,0.86)*panel;
    c = c*(0.63+0.37*smoothstep(0.09,0.25,abs(dir.x+0.25*dir.z)));
    return c;
}
fn rectangle(p: vec2f, halfSize: vec2f, bevel: f32) -> f32 {
    let q = abs(p)-halfSize+bevel;
    return min(max(q.x,q.y),0.0)+length(max(q,vec2f(0.0)))-bevel;
}
fn square(x: f32) -> f32 { return x*x; }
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

fn lunarPrint(uv: vec2f, eclipse: f32) -> vec3f {
    let q = uv-vec2f(-0.026,0.004);
    let r = length(q)/0.199;
    let z = sqrt(max(0.0,1.0-r*r));
    let n = vec3f(q/0.199,z);
    let terrain = q*4.7/(0.56+0.44*z);
    let maria = cloud(terrain*4.0+7.0);
    var stone = 0.53+0.23*cloud(terrain*26.0)-0.29*smoothstep(0.45,0.64,maria);
    for (var j: i32 = 0; j < 44; j = j + 1) {
        let center = vec2f(hashCell(vec2i(j,9)),hashCell(vec2i(j,5)))*1.84-0.92;
        let size = 0.018+0.13*square(hashCell(vec2i(j,6)));
        let v = terrain-center;
        let d = length(v)-size;
        let relief = exp(-abs(d)/(size*0.18))*(0.38+0.58*dot(normalize(v+vec2f(0.0001)),vec2f(-0.8,0.6)));
        stone = stone + 0.22*relief-0.14*(1.0-smoothstep(-size*0.30,0.0,d));
    }
    var sky = vec3f(0.070,0.101,0.141);
    let star = hashCell(vec2i(floor(uv*107.0)));
    sky = sky + vec3f(step(0.983,star)*(1.0-smoothstep(0.05,0.15,length(fract(uv*107.0)-0.5)))*0.44);
    let angle = atan2(q.y,q.x+1e-6);
    let corona = exp(-abs(r-1.0)*14.0)+(0.12+0.07*sin(angle*13.0)+0.045*cos(angle*21.0))*exp(-abs(r-1.0)*4.0);
    let outside = mix(sky,sky*0.54+vec3f(0.93,0.59,0.24)*corona,eclipse);
    let illum = max(0.0,dot(n,normalize(vec3f(-0.50,0.26,0.72))));
    var lunar = vec3f(0.93,0.89,0.78)*stone*(0.16+1.40*illum);
    lunar = mix(lunar,vec3f(0.068,0.072,0.081)+vec3f(0.043*stone),eclipse);
    return mix(outside,lunar,inside(r-1.0));
}
fn cardView(p: vec2f) -> vec3f {
    let eye = vec3f(0.205+0.37*u.open,-0.94,1.38);
    let rd = cameraRay(p,eye,vec3f(0.0,0.0,0.035),1.59);
    let floorPos = (eye-rd*eye.z/rd.z).xy;
    let floorLocal = rotate(0.19)*floorPos;
    let sz = vec2f(0.481,0.302);
    let sh = rectangle(floorLocal-vec2f(0.013,0.011),sz,0.027);
    var c = vec3f(0.407,0.367,0.294)*(0.62+0.38*smoothstep(-0.006,0.016,sh));
    c = c + vec3f(0.05*(cloud(floorPos*25.0)-0.5));
    let back = rotate(0.19)*(eye+rd*((0.013-eye.z)/rd.z)).xy;
    let backMask = inside(rectangle(back,sz,0.023));
    c = mix(c,vec3f(0.464,0.549,0.534),backMask);
    let q = rotate(0.19)*(eye+rd*((0.048-eye.z)/rd.z)).xy;
    let d = rectangle(q,sz,0.025);
    let pitch = 0.0114;
    let lane = fract(q.x/pitch)-0.5;
    let slope = vec2f(lane*1.03,0.0);
    let n = normalize(vec3f(rotate(-0.19)*slope, sqrt(1.0-dot(slope,slope))));
    let under = refract_(rd,n,1.0/1.57);
    let landing = q+rotate(0.19)*under.xy*(-0.034/under.z);
    let phase = landing.x/pitch+0.28-1.28*q.x;
    let strip = sin(6.2831853*phase);
    let choose = 1.0-smoothstep(-0.16,0.16,strip);
    let ink = lunarPrint(landing,choose);
    let seam = smoothstep(0.421,0.493,abs(lane));
    let reflection = 0.077+0.29*pow(1.0-max(0.0,dot(-rd,n)),3.0);
    var face = mix(ink,studio(reflect(rd,n)),reflection);
    face = face + vec3f(0.105*exp(-square((lane+0.29)/0.10)))+vec3f(0.015*seam);
    let margin = smoothstep(0.437,0.446,abs(q.x));
    let clearBase = vec3f(0.45,0.407,0.335)+vec3f(0.045*cloud(landing*29.0));
    face = mix(face,mix(clearBase,studio(reflect(rd,n)),0.23)+vec3f(0.091*seam),margin);
    let trimmed = inside(-d-0.004);
    face = mix(face,vec3f(0.43,0.53,0.55)+vec3f(0.20*studio(reflect(rd,n))),trimmed*0.78);
    return mix(c,face,inside(d));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = coord(frag_coord);
    let px = 1.0/vec2f(min(u.res.x,u.res.y));
    var c = vec3f(0.0);
    for (var j: i32 = 0; j < 2; j = j + 1) {
        for (var i: i32 = 0; i < 2; i = i + 1) {
            c = c + cardView(p+(vec2f(f32(i),f32(j))-0.5)*px*0.5);
        }
    }
    return finish(c*0.25);
}
