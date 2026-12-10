// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-04-bobbin-lace-junctions
// Torchon bobbin lace | paired twists feeding four-end cloth stitches on a pricked pillow.
// Ported from textiles/lib/04_bobbin_lace_junctions.glsl.
// GLSL module globals become a State struct threaded through capsule/tube.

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
const TAU: f32 = 6.28318531;
const spacing: f32 = 1.42;
const pitch: f32 = 0.81;

fn fieldCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (fc - 0.5*u.res) / max(1.0, min(u.res.x, u.res.y));
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}
fn rnd(id: vec2f) -> f32 {
    let p = vec2u(vec2i(floor(id)));
    var v: u32 = p.x*1597334677u ^ p.y*3812015801u ^ 1013904223u;
    v = (v ^ (v >> 16u)) * 2246822519u;
    return f32(v ^ (v >> 13u)) * (1.0/4294967296.0);
}
fn noiseAt(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(rnd(i), rnd(i+vec2f(1.0,0.0)), f.x),
               mix(rnd(i+vec2f(0.0,1.0)), rnd(i+1.0), f.x), f.y);
}
fn fb(p: vec2f) -> f32 {
    let m = mat2x2f(1.74,1.01,-1.01,1.74);
    return 0.55*noiseAt(p) + 0.27*noiseAt(m*p+11.0) + 0.13*noiseAt(m*m*p-7.0) + 0.05*noiseAt(m*m*m*p+29.0);
}
fn rot(a: f32) -> mat2x2f { return mat2x2f(cos(a),sin(a),-sin(a),cos(a)); }
fn sat(a: f32) -> f32 { return clamp(a,0.0,1.0); }
fn sq(a: f32) -> f32 { return a*a; }
fn mask(d: f32, aa: f32) -> f32 { return 1.0 - smoothstep(-aa,aa,d); }
fn md(x: f32, y: f32) -> f32 { return x - y*floor(x/y); }
fn finish(colIn: vec3f, uv: vec2f, frag_coord: vec4f) -> vec4f {
    var col = clamp(colIn*(1.0-0.12*smoothstep(0.16,0.9,length(uv))) + 0.009*(rnd(frag_coord.xy)-0.5), vec3f(0.0), vec3f(1.0));
    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.299,0.587,0.114)));
    }
    return vec4f(col,1.0);
}

struct Sample { z: f32, normal: vec3f, arc: f32, side: f32, radius: f32, dye: vec3f, kind: f32, alpha: f32 };
struct State { hit: Sample, shadowZ: f32, silhouette: f32, pixel: vec2f, pixelWidth: f32 };
fn blankSample() -> Sample { return Sample(-8.0, vec3f(0.0,0.0,1.0), 0.0, 0.0, 1.0, vec3f(0.0), 0.0, 1.0); }
fn setup(st: ptr<function, State>, p: vec2f, aa: f32) {
    (*st).pixel = p;
    (*st).pixelWidth = max(0.0001, aa);
    (*st).shadowZ = -8.0;
    (*st).silhouette = 0.0;
    (*st).hit = blankSample();
}
fn capsule(st: ptr<function, State>, a: vec3f, b: vec3f, r: f32, arc: f32, dye: vec3f, kind: f32) {
    let v = b.xy - a.xy;
    let len = max(0.0001, length(v));
    let dir = v/len;
    let across = vec2f(-dir.y, dir.x);
    let local = (*st).pixel - a.xy;
    let shadowLocal = local + vec2f(-0.67,0.85)*r;
    var uu = dot(shadowLocal, dir);
    let sst = clamp(uu/len, 0.0, 1.0);
    let sd = length(shadowLocal - sst*v);
    (*st).shadowZ = max((*st).shadowZ, mix(a.z,b.z,sst) + r*0.95 - max(0.0, sd - r*0.48)*2.4);
    uu = dot(local, dir);
    let side = dot(local, across);
    let nearest = local - clamp(uu/len, 0.0, 1.0)*v;
    if (dot(nearest,nearest) > sq(r + (*st).pixelWidth)) { return; }
    let dz = b.z - a.z;
    let lateral = sqrt(max(0.0, r*r - side*side));
    let t = clamp((uu + dz*lateral/sqrt(len*len + dz*dz))/len, 0.0, 1.0);
    let center = mix(a,b,t);
    let xy = (*st).pixel - center.xy;
    let dzHit = sqrt(max(0.0, r*r - dot(xy,xy)));
    let z = center.z + dzHit;
    let alpha = mask(length(nearest) - r, (*st).pixelWidth);
    (*st).silhouette = max((*st).silhouette, alpha);
    if (z <= (*st).hit.z || alpha < 0.18) { return; }
    let n = normalize(vec3f(xy, max(0.0001, dzHit)));
    (*st).hit = Sample(z, n, arc + t*length(b-a), clamp(side/r,-1.0,1.0), r, dye, kind, mask(length(nearest)-r, (*st).pixelWidth));
}
fn tube(st: ptr<function, State>, a: vec3f, b: vec3f, r: f32, arc: f32, dye: vec3f, kind: f32) {
    if (kind > 0.5) { capsule(st,a,b,r,arc,dye,kind); return; }
    let delta = b - a;
    let len = length(delta);
    if (len < 0.00001) { return; }
    let axis = delta/len;
    let crosswise = normalize(vec3f(-axis.y, axis.x, 0.00001));
    let front = normalize(cross(axis, crosswise));
    let projected = max(0.00001, dot(delta.xy, delta.xy));
    let t = clamp(dot((*st).pixel - a.xy, delta.xy)/projected, 0.0, 1.0);
    if (distance((*st).pixel, mix(a.xy,b.xy,t)) > r*3.0 + (*st).pixelWidth) { return; }
    let turns = 1.26/r;
    let spans = max(1, i32(ceil(len*turns*1.50)));
    let center = i32(floor(t*f32(spans)));
    for (var j: i32 = -3; j <= 3; j = j + 1) {
        let idx = center + j;
        if (idx < 0 || idx >= spans) { continue; }
        let ta = f32(idx)/f32(spans);
        let tb = f32(idx+1)/f32(spans);
        for (var ply: i32 = 0; ply < 3; ply = ply + 1) {
            let phase = f32(ply)*TAU/3.0;
            let fa = (arc + ta*len)*turns + phase;
            let fb2 = (arc + tb*len)*turns + phase;
            let pa = mix(a,b,ta) + 0.32*r*(crosswise*cos(fa) + front*sin(fa));
            let pb = mix(a,b,tb) + 0.32*r*(crosswise*cos(fb2) + front*sin(fb2));
            capsule(st, pa, pb, 0.70*r, arc+ta*len, dye*(0.94+0.034*f32(ply)), 0.0);
        }
        let ha = (arc+ta*len)/r;
        let hb = (arc+tb*len)/r;
        let lift = 0.88 + 0.20*sin(ha*0.57) + 0.11*sin(ha*1.23);
        let hairA = mix(a,b,ta) + r*lift*(crosswise*cos(ha*1.11+0.7) + front*sin(ha*1.11+0.7));
        let hairB = mix(a,b,tb) + r*lift*(crosswise*cos(hb*1.11+0.7) + front*sin(hb*1.11+0.7));
        if (lift > 0.94 && (*st).pixelWidth < r*0.15) {
            capsule(st, hairA, hairB, max(0.019*r, 0.31*(*st).pixelWidth), arc+ta*len, dye*1.24, -1.0);
        }
    }
}
fn yarnColor(st: State, background: vec3f, baseZ: f32) -> vec3f {
    let groundShadow = smoothstep(-0.03,0.40,st.shadowZ-baseZ);
    let back = background*(1.0-0.28*groundShadow);
    if (st.hit.z < -7.0) { return back; }
    let n = st.hit.normal;
    let r = st.hit.radius;
    let angle = asin(clamp(st.hit.side,-0.999,0.999));
    let turn = st.hit.arc/r*2.55 + angle*3.0;
    let ply = 0.5+0.5*cos(turn);
    let groove = smoothstep(0.60,0.99,1.0-ply);
    let fibril = st.hit.arc/r*3.1 + angle*22.0 + 1.44*sin(turn*0.31) + 1.3*noiseAt(vec2f(st.hit.arc/r*1.5, angle*3.0));
    let filterWeight = 1.0 - smoothstep(0.042,0.17,st.pixelWidth/r);
    let furrow = 0.5+0.5*cos(fibril);
    let grain = noiseAt(vec2f(st.hit.arc/r*13.0, angle*22.0));
    let light = normalize(vec3f(-0.58,0.65,0.56));
    let lam = max(0.0, dot(n,light));
    let shadow = sat((st.shadowZ-st.hit.z-0.012)*9.0);
    var c = st.hit.dye*(0.49+0.58*lam+0.11*n.z)*(1.0-0.085*groove);
    c = c*(1.0 + filterWeight*(0.105*(furrow-0.5)+0.14*(grain-0.5)));
    c = c + vec3f(0.10,0.087,0.070)*(0.30+0.70*ply)*pow(max(0.0,dot(n,normalize(light+vec3f(0.0,0.0,1.0)))),6.0);
    c = c + 0.08*filterWeight*smoothstep(0.84,0.98,furrow)*(0.6+0.4*grain);
    if (st.hit.kind < -0.5) { c = st.hit.dye*(0.88+0.17*lam); }
    if (st.hit.kind > 0.5) {
        let wood = fb(vec2f(st.hit.arc*1.1, st.hit.side*28.0));
        c = st.hit.dye*(0.47+0.65*lam+0.18*wood) + 0.19*pow(max(0.0,dot(n,normalize(light+vec3f(0.0,0.0,1.0)))),20.0);
    }
    if (st.hit.kind > 1.5) {
        let stripe = 0.5+0.5*cos(4.4*angle+0.3);
        c = st.hit.dye*(0.38+0.63*stripe+0.18*lam) + 0.36*exp(-sq((angle+0.5)/0.13));
    }
    if (st.hit.kind > 2.5) {
        c = st.hit.dye*(0.40+0.67*lam) + 0.52*pow(max(0.0,dot(n,normalize(light+vec3f(0.0,0.0,1.0)))),19.0);
    }
    return mix(back, c*(1.0-0.29*shadow), st.silhouette);
}
fn cloth(p: vec2f, color: vec3f, rate: f32, pixelWidth: f32) -> vec3f {
    let f = p*rate;
    let w = pixelWidth*rate;
    let weft = sin(TAU*f.y + 0.37*sin(TAU*f.x*0.5));
    let warp = cos(TAU*f.x + 0.29*sin(f.y*PI));
    let structure = (0.045*weft + 0.045*warp + 0.035*weft*warp)*(1.0-smoothstep(0.13,0.56,w));
    return color*(0.92+0.12*fb(p*1.7)+structure);
}
fn laneMix(t: f32, a: f32, b: f32) -> f32 { return mix(a,b,smoothstep(0.0,1.0,t)); }
fn bobbin(y: f32, end: i32) -> vec3f {
    let k = f32(end);
    let a = k - 1.5;
    var b = a;
    if (end == 1) { b = 0.5; } else if (end == 2) { b = -0.5; }
    var cc = 0.5;
    if (b < -1.0) { cc = -0.5; } else if (b < 0.0) { cc = -1.5; } else if (b < 1.0) { cc = 1.5; }
    var d = cc;
    if (abs(cc) < 1.0) { d = -cc; }
    var x = 0.0;
    var z = 0.0;
    if (y < -0.16 || y > 0.16) {
        let before = y < 0.0;
        let station = select(d, a, before);
        let signPair = sign(station);
        let within = station - signPair;
        let t = sat((abs(y)-0.16)/(pitch*0.5-0.16));
        let phase = t*TAU;
        x = signPair*mix(0.086, spacing*0.25, t) + within*0.086*cos(phase);
        z = 0.046*sin(phase)*sign(within);
    } else {
        let t = (y+0.16)/0.32*3.0;
        var l = a;
        var r = b;
        if (t < 1.0) { l = a; r = b; } else if (t < 2.0) { l = b; r = cc; } else { l = cc; r = d; }
        var f = clamp(t - floor(t), 0.0, 1.0);
        if (t >= 3.0) { l = d; r = d; f = 0.0; }
        x = laneMix(f,l,r)*0.086;
        z = 0.052*sign(r-l)*sin(PI*f);
    }
    return vec3f(x,y,z);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = fieldCoord(frag_coord);
    var p = rot(-0.20)*uv*4.6;
    p.y = p.y - 0.97;
    var st: State;
    setup(&st, p, 4.6/max(1.0,min(u.res.x,u.res.y)));
    let base = cloth(p, vec3f(0.184,0.303,0.335), 39.0, st.pixelWidth);
    let flax = vec3f(0.89,0.806,0.648);
    let j = floor(p.y/pitch+0.5);
    for (var jj: i32 = -1; jj <= 1; jj = jj + 1) {
        let row = j + f32(jj);
        if (row > 0.0) { continue; }
        let shift = 0.5*md(row,2.0);
        let cc = floor(p.x/spacing-shift+0.5);
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let origin = vec2f((cc+f32(i)+shift)*spacing, row*pitch);
            if (abs(p.x-origin.x) > 0.80 || abs(p.y-origin.y) > 0.50) { continue; }
            for (var k: i32 = 0; k < 4; k = k + 1) {
                var prev = bobbin(-pitch*0.5, k) + vec3f(origin, 0.0);
                var run = row*1.1 + f32(k)*0.23;
                for (var m: i32 = 1; m <= 32; m = m + 1) {
                    let yy = pitch*(f32(m)/32.0 - 0.5);
                    let now = bobbin(yy, k) + vec3f(origin, 0.0);
                    tube(&st, prev, now, 0.034, run, flax*(0.93+0.025*f32(k)), 0.0);
                    run = run + length(now-prev);
                    prev = now;
                }
            }
        }
    }
    let col = floor(p.x/spacing+0.5);
    for (var i: i32 = -1; i <= 1; i = i + 1) {
        for (var k: i32 = 0; k < 4; k = k + 1) {
            let a = bobbin(pitch*0.5, k) + vec3f((col+f32(i))*spacing, 0.0, 0.0);
            let s = sign(a.x-(col+f32(i))*spacing);
            let b2 = a + vec3f(s*0.38+(f32(k)-1.5)*0.16, 3.0, -0.045);
            let tangent = normalize(a - (bobbin(pitch*0.5-0.014, k) + vec3f((col+f32(i))*spacing, 0.0, 0.0)));
            let bend = a + 0.16*tangent;
            let endBend = mix(a,b2,0.10);
            var prev = a;
            var run = 0.0;
            for (var m: i32 = 1; m <= 8; m = m + 1) {
                let t = f32(m)/8.0;
                let now = mix(mix(a,bend,t), mix(bend,endBend,t), t);
                tube(&st, prev, now, 0.032, run, flax, 0.0);
                run = run + length(now-prev);
                prev = now;
            }
            tube(&st, endBend, b2, 0.032, run, flax, 0.0);
        }
    }
    let pin = vec2f(col*spacing, 0.18);
    let tail = pin + vec2f(0.083,0.15);
    if (length(p-pin) < 0.28) {
        tube(&st, vec3f(pin,-0.07), vec3f(tail,0.17), 0.014, 0.0, vec3f(0.70,0.67,0.53), 2.0);
        tube(&st, vec3f(tail,0.17), vec3f(tail+vec2f(0.001,0.0),0.171), 0.050, 0.0, vec3f(0.89,0.62,0.23), 3.0);
    }
    return finish(yarnColor(st, base, -0.12), uv, frag_coord);
}
