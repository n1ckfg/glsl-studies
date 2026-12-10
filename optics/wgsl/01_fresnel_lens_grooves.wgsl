// Fresnel lens grooves
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-optics-lib-01-fresnel-lens-grooves
// Ported from optics/lib/01_fresnel_lens_grooves.glsl.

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
fn metal(pos: vec3f, n: vec3f, ray: vec3f, base: vec3f) -> vec3f {
    let L = normalize(vec3f(-0.56,-0.20,0.83));
    let reflected = reflect(ray,n);
    return base*(0.42+0.52*max(0.0,dot(n,L))) + 0.54*studio(reflected)
        + vec3f(0.023*(noise2(pos.xy*431.0+pos.z*91.0)-0.5));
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

fn chart(p_in: vec2f) -> vec3f {
    let p = rotate(0.12)*p_in-vec2f(0.11,-0.045);
    let card = rectangle(p,vec2f(0.86,0.51),0.012);
    var substrate = mix(vec3f(0.153,0.19,0.194),vec3f(0.83,0.81,0.715),inside(card));
    let q = p-vec2f(-0.165,0.045);
    let r = length(q);
    let a = atan2(q.y,q.x+1e-7);
    let star = smoothstep(-0.2,0.2,sin(21.0*a));
    let contrast = inside(r-0.183)*smoothstep(0.004,0.012,r);
    substrate = mix(substrate,vec3f(0.078,0.105,0.11),star*contrast);
    let rings = inside(abs(r-0.190)-0.002)+inside(abs(r-0.207)-0.0011);
    substrate = mix(substrate,vec3f(0.21,0.245,0.233),clamp(rings,0.0,1.0));
    let bars = inside(abs(q.y+0.027)-0.069)*inside(abs(q.x-0.380)-0.136);
    let cycle = sin(245.0*q.x);
    substrate = mix(substrate,vec3f(0.185,0.205,0.202),bars*smoothstep(-0.25,0.25,cycle));
    substrate = mix(substrate,vec3f(0.80,0.35,0.16),inside(abs(p.y+0.285)-0.016)*inside(card));
    let ruler = inside(abs(p.y+0.354)-(0.009+0.009*step(0.85,fract(p.x*8.0+0.05))))*inside(abs(fract(p.x*40.0+0.5)-0.5)-0.032);
    return mix(substrate,vec3f(0.27),ruler*inside(card))+vec3f(0.016*(noise2(p*430.0)-0.5));
}
fn renderLens(pixel: vec2f) -> vec3f {
    let eye = vec3f(0.67+0.57*u.open,-1.02+0.29*u.open,1.49);
    let rd = cameraRay(pixel,eye,vec3f(0.0,0.0,0.08),1.43);
    let ground = (eye-rd*eye.z/rd.z).xy;
    var c = chart(ground);
    let softShadow = length((ground-vec2f(0.057,0.04))/vec2f(1.05,1.0));
    c = c*(0.67+0.33*smoothstep(0.42,0.58,softShadow));
    let zTop = 0.115;
    let zBase = 0.071;
    let R = 0.471;
    let ro = eye.xy;
    let A = dot(rd.xy,rd.xy);
    let B = dot(ro,rd.xy);
    let C = dot(ro,ro)-R*R;
    let delta = B*B-A*C;
    let sideT = (-B-sqrt(max(0.0,delta)))/A;
    let side = eye+rd*sideT;
    if (delta > 0.0 && side.z > 0.003 && side.z < zTop) {
        let normal = normalize(vec3f(side.xy,0.0));
        let rings = 0.5+0.5*cos((side.z-zBase)*2060.0);
        c = 0.38*studio(reflect(rd,normal))+vec3f(0.073,0.159,0.161)*(0.71+0.29*rings);
        c = c + vec3f(0.30*exp(-abs(side.z-zTop+0.002)*550.0));
        if (side.z < zBase) {
            c = metal(side,normal,rd,vec3f(0.06,0.068,0.071))*(0.65+0.12*rings);
            c = c + vec3f(0.13*exp(-abs(side.z-0.009)*520.0));
        }
    }
    let t = (zTop-eye.z)/rd.z;
    let top = eye+t*rd;
    let rr = length(top.xy);
    if (rr < R) {
        let pitch = 0.0125;
        var xy = top.xy;
        var hitT = t+0.08;
        var n = vec3f(0.0,0.0,1.0);
        var riser = 0.0;
        for (var j: i32 = -2; j <= 2; j = j + 1) {
            let ri = (floor(rr/pitch)+f32(j))*pitch;
            if (ri < 0.0) { continue; }
            let slope = 0.045+(ri+0.5*pitch)*1.64;
            let radial = top.xy/max(rr,0.0001);
            var faceT = t-(rr-ri)*slope/(rd.z+slope*dot(radial,rd.xy));
            var trial = (eye+rd*faceT).xy;
            var radius = length(trial);
            faceT = faceT-(eye.z+rd.z*faceT-zTop+(radius-ri)*slope)/(rd.z+slope*dot(trial/max(radius,0.0001),rd.xy));
            trial = (eye+rd*faceT).xy;
            radius = length(trial);
            if (radius >= ri && radius < ri+pitch && faceT < hitT) {
                hitT = faceT;
                xy = trial;
                n = normalize(vec3f(trial/max(radius,0.0001)*slope,1.0));
                riser = 0.0;
            }
            let det = B*B-A*(dot(ro,ro)-ri*ri);
            if (det >= 0.0) {
                for (var sideIndex: i32 = 0; sideIndex < 2; sideIndex = sideIndex + 1) {
                    let wallT = (-B+select(1.0,-1.0,sideIndex==0)*sqrt(det))/A;
                    let wall = eye+wallT*rd;
                    if (wallT >= t-0.00001 && wallT < hitT && wall.z > zTop-pitch*slope) {
                        hitT = wallT;
                        xy = wall.xy;
                        n = normalize(vec3f(-wall.xy,0.0007));
                        riser = 1.0;
                    }
                }
            }
        }
        if (rr > 0.458) { n = normalize(vec3f(top.xy/max(rr,0.0001)*(rr-0.458)*58.0,1.0)); }
        let inner = refract_(rd,n,1.0/1.49);
        let entryZ = eye.z+hitT*rd.z;
        let base = xy+inner.xy*(zBase-entryZ)/min(-0.012,inner.z);
        let outRay = refract_(inner,vec3f(0.0,0.0,1.0),1.49);
        let samplePos = base+outRay.xy*(-zBase)/min(-0.016,outRay.z);
        let trans = chart(samplePos)*vec3f(0.91,0.985,0.98);
        var fresnel = 0.047+0.68*pow(1.0-clamp(dot(-rd,n),0.0,1.0),4.0);
        if (dot(outRay,outRay) < 0.2) { fresnel = 0.89; }
        c = mix(trans,studio(reflect(rd,n)),fresnel);
        let flute = fract(length(xy)/pitch);
        let crest = exp(-square((flute-0.069)/0.063));
        let lamp = 0.30+0.70*max(0.0,dot(normalize(xy+vec2f(0.0001)),vec2f(-0.87,0.49)));
        c = c+vec3f(0.15,0.20,0.21)*riser+vec3f(0.16,0.19,0.18)*crest*lamp;
        c = c*(1.0-0.095*exp(-abs(flute-0.98)*21.0));
        c = mix(c,vec3f(0.52,0.68,0.65),0.45*exp(-abs(rr-0.466)*470.0));
    }
    return c;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = coord(frag_coord);
    let px = 1.0/vec2f(min(u.res.x,u.res.y));
    var c = vec3f(0.0);
    for (var j: i32 = 0; j < 3; j = j + 1) {
        for (var i: i32 = 0; i < 3; i = i + 1) {
            c = c + renderLens(p+(vec2f(f32(i),f32(j))-1.0)*px/3.0);
        }
    }
    return finish(c/9.0);
}
