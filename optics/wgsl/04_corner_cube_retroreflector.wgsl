// Corner-cube retroreflector
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-optics-lib-04-corner-cube-retroreflector
// Ported from optics/lib/04_corner_cube_retroreflector.glsl.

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
fn coord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (fc-0.5*u.res)/min(u.res.x,u.res.y);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}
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
fn metal(pos: vec3f, n: vec3f, ray: vec3f, base: vec3f) -> vec3f {
    let L = normalize(vec3f(-0.56,-0.20,0.83));
    let reflected = reflect(ray,n);
    return base*(0.42+0.52*max(0.0,dot(n,L))) + 0.54*studio(reflected)
        + vec3f(0.023*(noise2(pos.xy*431.0+pos.z*91.0)-0.5));
}
fn square(x: f32) -> f32 { return x*x; }
fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) { col = vec3f(dot(col, vec3f(0.299,0.587,0.114))); }
    return vec4f(col,1.0);
}

const axis: vec3f = vec3f(0.577350269);
const ex: vec3f = vec3f(0.707106781,-0.707106781,0.0);
const ey: vec3f = vec3f(0.408248290,0.408248290,-0.816496581);
const depth: f32 = 0.333;
fn cubeCoords(p: vec3f) -> vec3f { return ex*p.x+ey*p.y+axis*p.z; }
fn localDir(p: vec3f) -> vec3f { return vec3f(dot(p,ex),dot(p,ey),dot(p,axis)); }
fn lipDistance(p: vec2f) -> f32 {
    let v = cubeCoords(vec3f(p,depth));
    return min(v.x,min(v.y,v.z));
}
fn opticsRoom(d: vec3f) -> vec3f {
    let c = studio(d)*vec3f(0.80,0.91,1.0);
    let mullion = abs(fract((d.x*0.85+d.z*0.26)*7.0)-0.5);
    let window = smoothstep(-0.55,-0.32,d.y)*(1.0-smoothstep(0.55,0.77,d.y));
    return c*(1.0-0.39*window*(1.0-smoothstep(0.019,0.056,mullion)));
}
fn reflector(uv: vec2f, rd: vec3f) -> vec3f {
    var pos = cubeCoords(vec3f(uv,depth));
    var dir = cubeCoords(rd);
    var throughput = vec3f(1.0);
    var edge = 0.0;
    var hits = 0.0;
    for (var j: i32 = 0; j < 3; j = j + 1) {
        var t = vec3f(100.0);
        if (dir.x < -0.00001) { t.x = -pos.x/dir.x; }
        if (dir.y < -0.00001) { t.y = -pos.y/dir.y; }
        if (dir.z < -0.00001) { t.z = -pos.z/dir.z; }
        let first = min(t.x,min(t.y,t.z));
        if (dot(dir,axis) > 0.0 && dot(pos+first*dir,axis) > depth) { break; }
        pos = pos + dir*first;
        var n = vec3f(0.0);
        var side = vec2f(0.0);
        if (t.x <= min(t.y,t.z)) { n = vec3f(1.0,0.0,0.0); side = pos.yz; }
        else if (t.y <= t.z) { n = vec3f(0.0,1.0,0.0); side = pos.zx; }
        else { n = vec3f(0.0,0.0,1.0); side = pos.xy; }
        let joint = min(side.x,side.y);
        edge = max(edge,1.0-smoothstep(0.0010,0.0049,joint));
        let backBevel = exp(-abs(joint-0.008)*480.0);
        let buff = 0.96+0.024*noise2(side*vec2f(112.0,210.0));
        throughput = throughput*vec3f(0.947,0.970,0.982)*buff*(1.0-0.39*backBevel);
        dir = reflect(dir,n);
        hits = hits+1.0;
    }
    let outgoing = localDir(dir);
    pos = pos + dir*((depth-dot(pos,axis))/max(0.0001,dot(dir,axis)));
    let exitUV = localDir(pos).xy;
    var env = opticsRoom(outgoing);
    let room = exitUV+outgoing.xy*(0.77/max(0.24,abs(outgoing.z)));
    let frame = abs(fract(room*vec2f(2.2,1.6))-0.5);
    let crossbar = 1.0-smoothstep(0.008,0.020,min(frame.x,frame.y));
    let haze = exp(-square((room.y+0.42*room.x-0.28)/0.26));
    env = mix(env,vec3f(0.71,0.76,0.75),0.40*haze);
    env = env*(1.0-0.32*crossbar);
    if (hits > 2.5) {
        let footprint = exitUV+(outgoing.xy+rd.xy)*1.08-vec2f(0.23*u.open,0.035*u.open);
        let rad = length(footprint);
        let theta = atan2(footprint.y,footprint.x+1e-7);
        let cut = 0.41+0.59*smoothstep(0.05,0.16,abs(sin(3.0*theta+0.67)));
        let ring = exp(-square((rad-0.122)/0.015))*cut;
        let band = exp(-square((rad-0.122)/0.044));
        env = vec3f(0.19,0.272,0.301)+vec3f(0.99,0.68,0.32)*(0.91*ring+0.21*band);
        env = env+vec3f(0.17,0.22,0.23)*exp(-abs(rad-0.047)*275.0);
    }
    return mix(env*throughput,vec3f(0.082,0.105,0.117),edge*0.84);
}
fn cubeView(p: vec2f) -> vec3f {
    let eye = vec3f(0.41+0.21*u.open,-1.25,1.28);
    let rd = cameraRay(p,eye,vec3f(0.0,0.0,0.268),1.48);
    let ground = (eye-rd*eye.z/rd.z).xy;
    var c = vec3f(0.235,0.254,0.255)+vec3f(0.043*(cloud(ground*14.0)-0.5));
    let sh = length((ground-vec2f(0.081,0.083))/vec2f(0.43,0.27));
    c = c*(0.55+0.45*smoothstep(0.70,1.23,sh));
    var right = normalize(vec3f(0.9986,-0.053,0.0));
    let front = normalize(vec3f(-0.030,-0.565,0.824));
    var up = normalize(cross(front,right));
    right = -right;
    up = -up;
    let center = vec3f(0.0,0.0,0.235);
    let rel = eye-center;
    let o = vec3f(dot(rel,right),dot(rel,up),dot(rel,front));
    let d = vec3f(dot(rd,right),dot(rd,up),dot(rd,front));
    let planeOrigin = cubeCoords(vec3f(o.xy,depth));
    let planeDir = cubeCoords(vec3f(d.xy,0.0));
    let nearT = (-0.164-o.z)/d.z;
    let farT = -o.z/d.z;
    var lo = min(nearT,farT);
    var hi = max(nearT,farT);
    var shellN = vec3f(0.0,0.0,1.0);
    for (var k: i32 = 0; k < 3; k = k + 1) {
        let t = (-0.031-planeOrigin[k])/planeDir[k];
        if (planeDir[k] > 0.0) {
            if (t > lo) {
                lo = t;
                shellN = normalize(vec3f(-ex[k],-ey[k],0.0));
            }
        } else {
            hi = min(hi,t);
        }
    }
    if (lo <= hi) {
        let hit = o+lo*d;
        let edge = lipDistance(hit.xy);
        let cut = 0.5+0.5*cos(hit.z*1110.0);
        c = metal(hit,shellN,d,vec3f(0.125,0.143,0.15))*(0.73+0.07*cut);
        if (shellN.z > 0.5) {
            c = c+vec3f(0.20*exp(-abs(edge+0.027)*550.0))+vec3f(0.17*exp(-abs(edge+0.005)*500.0));
            if (edge > 0.0) { c = reflector(hit.xy,d); }
        }
    }
    return c;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = coord(frag_coord);
    let px = 1.0/vec2f(min(u.res.x,u.res.y));
    var c = vec3f(0.0);
    for (var j: i32 = 0; j < 2; j = j + 1) {
        for (var i: i32 = 0; i < 2; i = i + 1) {
            c = c + cubeView(p+(vec2f(f32(i),f32(j))-0.5)*px*0.5);
        }
    }
    return finish(c*0.25);
}
