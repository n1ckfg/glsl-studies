// Ruled diffraction grating
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-optics-lib-03-ruled-diffraction-grating
// Ported from optics/lib/03_ruled_diffraction_grating.glsl.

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
fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) { col = vec3f(dot(col, vec3f(0.299,0.587,0.114))); }
    return vec4f(col,1.0);
}

struct Slab { span: vec2f, normal: vec3f };
fn slab(o: vec3f, d: vec3f, halfSize: vec3f) -> Slab {
    let inv = 1.0/(d+vec3f(1e-8));
    let a = (-halfSize-o)*inv;
    let b = (halfSize-o)*inv;
    let near = min(a,b);
    let far = max(a,b);
    let t = max(near.x,max(near.y,near.z));
    var normal = vec3f(0.0,0.0,-sign(d.z));
    if (near.x >= near.y && near.x >= near.z) {
        normal = vec3f(-sign(d.x),0.0,0.0);
    } else if (near.y >= near.z) {
        normal = vec3f(0.0,-sign(d.y),0.0);
    }
    return Slab(vec2f(t,min(far.x,min(far.y,far.z))), normal);
}
fn sensitivity(nm: f32) -> vec3f {
    let v = (nm-vec3f(610.0,546.0,454.0))/vec3f(42.0,36.0,24.0);
    return exp(-0.5*v*v)+vec3f(0.14,0.0,0.0)*exp(-square((nm-423.0)/20.0));
}
fn gratingFace(hit: vec3f, rd: vec3f) -> vec3f {
    let along = (hit.y+0.033)*0.91+0.052*rd.y;
    let slit = 1.0-smoothstep(0.146,0.156,abs(along));
    let iris = 1.0-0.63*exp(-square((along-0.074)/0.009));
    let angle = -rd.x+0.18+0.101*u.open;
    var spectral = vec3f(0.0);
    for (var m: i32 = 1; m <= 2; m = m + 1) {
        let wavelength = abs(angle)*4240.0/f32(m);
        let continuum = sensitivity(wavelength)*smoothstep(388.0,416.0,wavelength)*(1.0-smoothstep(688.0,717.0,wavelength));
        let lines = vec3f(exp(-square((wavelength-618.0)/8.0)),
                          exp(-square((wavelength-548.0)/6.0)),
                          exp(-square((wavelength-448.0)/6.0)));
        spectral = spectral+(0.65*continuum+0.79*lines)*(0.88+0.12*sign(angle))/f32(m*m);
    }
    let zero = exp(-square(angle/0.0054));
    var silver = vec3f(0.145,0.153,0.166)+0.31*studio(reflect(rd,vec3f(0.0,0.0,1.0)));
    let reflectedSlit = hit.xy+vec2f(rd.x*0.48,rd.y*0.10);
    silver = silver+vec3f(0.14,0.165,0.187)*exp(-square((reflectedSlit.y+0.16*reflectedSlit.x-0.181)/0.041));
    let ruled = 0.87+0.13*cos(hit.x*1380.0)*(1.0-smoothstep(1.4,4.0,fwidth(hit.x)*1380.0));
    return ruled*(silver+(spectral+vec3f(1.26,1.18,0.97)*zero)*slit*iris);
}
fn sampleGrating(p: vec2f) -> vec3f {
    let eye = vec3f(0.16,-1.21,1.49);
    let rd = cameraRay(p,eye,vec3f(0.0,0.0,0.08),1.67);
    let ground = (eye-rd*eye.z/rd.z).xy;
    var c = vec3f(0.17,0.191,0.202)+vec3f(0.042*(noise2(ground*vec2f(657.0,6.0))-0.5));
    let baseCoord = rotate(-0.43)*ground;
    let dark = rectangle(baseCoord-vec2f(0.036,0.042),vec2f(0.468,0.362),0.013);
    c = c*(0.49+0.51*smoothstep(-0.007,0.039,dark));
    let o = vec3f(rotate(-0.43)*eye.xy, eye.z);
    let d = vec3f(rotate(-0.43)*rd.xy, rd.z);
    var span = slab(o-vec3f(0.0,0.0,0.044),d,vec3f(0.463,0.349,0.043));
    if (span.span.x < span.span.y) {
        let hit = o+span.span.x*d;
        let machining = cos(hit.y*1280.0)*0.013;
        c = metal(hit,span.normal,d,vec3f(0.045,0.048,0.053))*0.61+machining;
        let lip = rectangle(hit.xy,vec2f(0.442,0.328),0.009);
        if (span.normal.z > 0.5) { c = c+vec3f(0.11*exp(-abs(lip)*440.0)); }
    }
    span = slab(o-vec3f(0.0,0.0,0.125),d,vec3f(0.412,0.293,0.038));
    if (span.span.x < span.span.y) {
        let hit = o+span.span.x*d;
        c = vec3f(0.156,0.254,0.244)+vec3f(0.23*studio(reflect(d,span.normal)));
        c = c+vec3f(0.09*exp(-abs(hit.z-0.155)*590.0));
        if (span.normal.z > 0.5) {
            let face = rectangle(hit.xy,vec2f(0.407,0.287),0.002);
            c = mix(metal(hit,span.normal,d,vec3f(0.56)),gratingFace(hit,d),inside(face));
        }
    }
    for (var j: i32 = 0; j < 2; j = j + 1) {
        let side = select(1.0,-1.0,j==0);
        let center = vec3f(side*0.423,side*0.151,0.133);
        span = slab(o-center,d,vec3f(0.024,0.051,0.036));
        if (span.span.x < span.span.y) {
            let hit = o+span.span.x*d;
            c = metal(hit,span.normal,d,vec3f(0.155,0.163,0.17))*0.83;
            if (span.normal.z > 0.5) {
                let fastener = hit.xy-center.xy;
                let h = length(fastener);
                c = c+vec3f(0.13*exp(-abs(abs(fastener.x)-0.022)*700.0));
                c = mix(c,vec3f(0.46,0.48,0.49),inside(h-0.013));
                c = mix(c,vec3f(0.079,0.087,0.091),inside(max(abs(fastener.x+0.48*fastener.y)-0.0018,h-0.009)));
            }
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
            c = c + sampleGrating(p+(vec2f(f32(i),f32(j))-0.5)*px*0.5);
        }
    }
    return finish(c*0.25);
}
