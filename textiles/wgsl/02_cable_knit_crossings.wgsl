// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-02-cable-knit-crossings
// Aran cable | two two-wale stockinette panels cross above a purl ground.
// Ported from textiles/lib/02_cable_knit_crossings.glsl.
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
    return mix(back, c*(1.0-0.29*shadow), st.silhouette);
}
fn cubic(a: vec3f, b: vec3f, c: vec3f, d: vec3f, t: f32) -> vec3f {
    return b + 0.5*t*((c-a) + t*((2.0*a-5.0*b+4.0*c-d) + t*(3.0*b-a-3.0*c+d)));
}

const stitchKnots: array<vec3f,8> = array<vec3f,8>(
    vec3f(-0.02,-0.34,0.08), vec3f(-0.24,0.13,0.20), vec3f(-0.28,0.47,-0.06), vec3f(0.00,0.56,-0.18),
    vec3f(0.28,0.47,-0.06), vec3f(0.24,0.13,0.20), vec3f(0.045,-0.34,0.08), vec3f(0.42,-0.43,-0.16));
fn stitchKnot(k: i32, id: vec2f) -> vec3f {
    var a = stitchKnots[(k+16)%8];
    a.x = a.x + 0.82*floor(f32(k)/8.0);
    a = vec3f(a.xy + id*vec2f(0.82,0.63), a.z);
    return a;
}
fn displacement(y: f32, lane: f32) -> f32 { return lane*1.16*tanh(2.2*sin(0.62*y)); }
fn place(a: vec3f, lane: f32) -> vec3f {
    let w = sin(0.62*a.y);
    let crossing = exp(-sq(w*2.7));
    let px = a.x + displacement(a.y, lane);
    var p = a;
    p.x = px;
    p.z = p.z + 0.37 + 0.48*lane*cos(0.62*a.y)*crossing + 0.055*cos(px*2.0);
    return p;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = fieldCoord(frag_coord);
    var p = rot(0.085)*uv*7.4;
    p = p + vec2f(0.08,0.44);
    var st: State;
    setup(&st, p, 7.4/max(1.0,min(u.res.x,u.res.y)));
    let base = vec3f(0.24,0.211,0.167);
    let gauge = vec2f(0.69,0.43);
    let cell = floor(p/gauge+0.5);
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = cell + vec2f(f32(i), f32(j));
            var run = id.x*1.83;
            for (var k: i32 = 0; k < 8; k = k + 1) {
                let a = stitchKnot(k, vec2f(0.0));
                let b = stitchKnot(k+1, vec2f(0.0));
                var prev = a;
                for (var m: i32 = 1; m <= 2; m = m + 1) {
                    let now = cubic(stitchKnot(k-1,vec2f(0.0)), a, b, stitchKnot(k+2,vec2f(0.0)), f32(m)*0.5);
                    let scale = vec3f(gauge/vec2f(0.82,0.63), -0.73);
                    let basePos = vec3f(id*gauge, -0.15);
                    tube(&st, basePos+prev*scale, basePos+now*scale, 0.115, run, vec3f(0.635,0.56,0.438), 0.0);
                    run = run + length((now-prev)*scale);
                    prev = now;
                }
            }
        }
    }
    for (var group: i32 = 0; group < 2; group = group + 1) {
        let lane = f32(group)*2.0 - 1.0;
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = 0; i < 2; i = i + 1) {
                let id = vec2f(f32(i)-0.5, floor(p.y/0.63+0.5)+f32(j));
                if (abs(p.x - displacement(id.y*0.63,lane) - id.x*0.82) > 1.55) { continue; }
                let seed = rnd(id + lane*11.0);
                var wool = mix(vec3f(0.74,0.642,0.485), vec3f(0.88,0.774,0.602), seed*0.51);
                let under = smoothstep(0.0,0.74,-lane*cos(0.62*p.y));
                let reach = abs(p.x - displacement(p.y,-lane));
                wool = wool*(1.0 - 0.24*under*exp(-sq(sin(0.62*p.y)*2.2))*(1.0-smoothstep(0.59,1.19,reach)));
                var run = id.x*2.63 + 0.18*id.y;
                for (var k: i32 = 0; k < 8; k = k + 1) {
                    let a = stitchKnot(k,id);
                    let b = stitchKnot(k+1,id);
                    var prev = place(a,lane);
                    if (i == 1) { prev.z = prev.z - 0.82*smoothstep(0.29,0.62,a.x-id.x*0.82); }
                    for (var m: i32 = 1; m <= 3; m = m + 1) {
                        let local = cubic(stitchKnot(k-1,id), a, b, stitchKnot(k+2,id), f32(m)/3.0);
                        var now = place(local,lane);
                        if (i == 1) { now.z = now.z - 0.82*smoothstep(0.29,0.62,local.x-id.x*0.82); }
                        tube(&st, prev, now, 0.154, run, wool, 0.0);
                        run = run + length(now-prev);
                        prev = now;
                    }
                }
            }
        }
    }
    return finish(yarnColor(st, base, -0.40), uv, frag_coord);
}
