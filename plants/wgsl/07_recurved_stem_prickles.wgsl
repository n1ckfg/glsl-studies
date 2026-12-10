// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-07-recurved-stem-prickles
// Rose cane | laterally flattened, recurved prickles inserted into the outer stem.
// Ported from plants/lib/07_recurved_stem_prickles.glsl.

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

fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

fn sceneCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / max(1.0, min(u.res.x, u.res.y));
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

const PI: f32 = 3.14159265;
const TAU: f32 = 6.28318531;
fn sat(x: f32) -> f32 { return clamp(x,0.0,1.0); }
fn hash(p: vec2f) -> f32 {
    var q: vec3f = fract(p.xyx * vec3f(.1031,.1030,.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2f(1.0,0.0)), f.x),
               mix(hash(i + vec2f(0.0,1.0)), hash(i + 1.0), f.x), f.y);
}
fn fbm(p: vec2f) -> f32 {
    let turn = mat2x2f(.8,.6,-.6,.8);
    return .55*noise2(p) + .27*noise2(turn*p*2.13 + 5.0)
         + .13*noise2(p*4.57 - 9.0) + .05*noise2(turn*p*9.12);
}
fn gauss(x: f32) -> f32 { return exp(-x*x); }
fn cross2(a: vec2f, b: vec2f) -> f32 { return a.x*b.y - a.y*b.x; }
fn pixel() -> f32 { return 2.0/min(u.res.x, u.res.y); }
fn cover(d: f32) -> f32 { return 1.0 - smoothstep(-pixel()*.65, pixel()*.65, d); }

struct Hit { z: f32, normal: vec3f, uv: vec2f, id: f32, seed: f32 };
fn blank() -> Hit { return Hit(-100.0, vec3f(0.0,0.0,1.0), vec2f(0.0), 0.0, 0.0); }
fn tube(h: ptr<function, Hit>, p: vec2f, a: vec3f, b: vec3f, ra: f32, rb: f32, id: f32, seed: f32) {
    let ba = b - a;
    let length3 = max(length(ba), 1e-7);
    let along = ba/length3;
    let w = vec3f(p - a.xy, 0.0);
    let fromA = dot(w, along);
    let taper = (rb - ra)/length3;
    let r = ra + taper*fromA;
    let transverse = w - along*fromA;
    let ray = vec3f(0.0,0.0,1.0) - along*along.z;
    let slope = taper*along.z;
    let A = dot(ray,ray) - slope*slope;
    let B = dot(transverse,ray) - r*slope;
    let C = dot(transverse,transverse) - r*r;
    let disc = B*B - A*C;
    if (disc >= 0.0 && A > .00001) {
        let dz = (-B + sqrt(disc))/A;
        let s = fromA + dz*along.z;
        if (s >= 0.0 && s <= length3 && a.z + dz > (*h).z) {
            let local = w + vec3f(0.0,0.0,dz) - along*s;
            let n = normalize(local - along*(ra + taper*s)*taper);
            *h = Hit(a.z + dz, n, vec2f(s/length3, atan2(n.x,n.z)), id, seed);
        }
    }
    for (var i: i32 = 0; i < 2; i = i + 1) {
        let center = select(b, a, i == 0);
        let radius = select(rb, ra, i == 0);
        let off = p - center.xy;
        let cap = radius*radius - dot(off,off);
        if (cap <= 0.0) { continue; }
        let dz = sqrt(cap);
        let normal = vec3f(off, dz)/max(radius, 1e-8);
        let axial = dot(normal, along);
        if ((i == 0 && axial > 0.0) || (i == 1 && axial < 0.0)) { continue; }
        if (center.z + dz > (*h).z) {
            *h = Hit(center.z + dz, normal, vec2f(f32(i), atan2(normal.x,normal.z)), id, seed);
        }
    }
}
struct Vertex { pos: vec3f, uv: vec2f };
fn triangle(h: ptr<function, Hit>, p: vec2f, a: Vertex, b: Vertex, c: Vertex, id: f32, seed: f32) {
    let ab = b.pos.xy - a.pos.xy;
    let ac = c.pos.xy - a.pos.xy;
    let det = cross2(ab,ac);
    if (abs(det) < 1e-8) { return; }
    let ap = p - a.pos.xy;
    let uu = cross2(ap,ac)/det;
    let v = cross2(ab,ap)/det;
    let w = 1.0 - uu - v;
    if (min(w, min(uu,v)) < 0.0) { return; }
    let z = w*a.pos.z + uu*b.pos.z + v*c.pos.z;
    if (z <= (*h).z) { return; }
    let n = normalize(cross(b.pos - a.pos, c.pos - a.pos))*sign(det);
    *h = Hit(z, n, w*a.uv + uu*b.uv + v*c.uv, id, seed);
}
fn backdrop(p: vec2f, dark: vec3f, light: vec3f, seed: f32) -> vec3f {
    // Defocused canopy gaps and out-of-focus branches at two depth planes.
    let q = mat2x2f(.8,.6,-.6,.8)*p + seed;
    let shade = .48*noise2(q*1.25) + .34*noise2(p*2.7 - seed) + .18*noise2(q*5.3 + 6.0);
    var c = mix(dark, light, smoothstep(.25,.77,shade));
    for (var i: i32 = 0; i < 8; i = i + 1) {
        let k = f32(i);
        let r = hash(vec2f(k,seed));
        let x = -1.9 + .48*k + .37*r + (.18 - r*.59)*p.y + .026*sin(4.0*p.y + k);
        c = mix(c, dark, .22*gauss((p.x - x)/(.027 + .073*r)));
    }
    let grid = q*3.1;
    let cell = floor(grid);
    let d = fract(grid) - .24 - .50*vec2f(hash(cell), hash(cell + 13.0));
    let bokeh = 1.0 - smoothstep(.085,.215,length(d));
    c = c + vec3f(.078,.075,.049)*bokeh*smoothstep(.52,.90,hash(cell + 9.0))*(.35 + .65*shade);
    return c;
}
fn lit(albedo: vec3f, n: vec3f, gloss: f32, power: f32) -> vec3f {
    let key = normalize(vec3f(-.57,.68,.62));
    let diffuse = max(dot(n,key), 0.0);
    let sky = .45 + .16*n.y;
    let spec = pow(max(dot(n, normalize(key + vec3f(0.0,0.0,1.0))), 0.0), power);
    return albedo*(sky + vec3f(.66,.59,.49)*diffuse + .10*max(-n.x,0.0))
          + vec3f(1.0,.91,.73)*gloss*spec;
}

fn axis(y: f32) -> vec3f { return vec3f(-.09 + .22*y + .054*sin(2.8*y), y, .032*cos(y*3.0)); }
fn radius(y: f32) -> f32 { return .161 - .019*y + .013*gauss((y - .54)/.09); }
fn horn(base: vec3f, az: f32, t: f32, a: f32, size: f32) -> Vertex {
    let radial = vec3f(sin(az), 0.0, cos(az));
    let lateral = vec3f(cos(az), 0.0, -sin(az));
    let reach = .43*t - .123*t*t*t;
    let y = .069*sin(PI*t)*sin(PI*t) - .176*t*t;
    let down = .069*PI*sin(2.0*PI*t) - .352*t;
    let outSlope = .43 - .369*t*t;
    let across = normalize(vec3f(0.0,outSlope,0.0) - down*radial);
    let taper = pow(1.0 - t, 1.26);
    // Broad insertion hugs the cylindrical epidermis at both tangential edges.
    let breadth = .105*taper*(1.0 - .44*t);
    let point = base + size*(radial*(reach - .036*pow(sin(a),2.0)*taper) + vec3f(0.0,y,0.0)
                          + across*(.146*taper*cos(a)) + lateral*(breadth*sin(a)));
    return Vertex(point, vec2f(t,a));
}
fn rose(p: vec2f) -> Hit {
    var h = blank();
    for (var i: i32 = 0; i < 16; i = i + 1) {
        let y = -1.8 + .23*f32(i);
        let v = y + .23;
        tube(&h, p, axis(y), axis(v), radius(y), radius(v), 1.0, 0.0);
    }
    let node = axis(.56);
    tube(&h, p, node, vec3f(.36,.72,-.11), .060, .030, 1.0, .6);
    tube(&h, p, vec3f(.36,.72,-.11), vec3f(.60,.81,-.14), .030, .012, 1.0, .7);
    for (var i: i32 = 0; i < 8; i = i + 1) {
        let j = f32(i);
        let y = -1.04 + .294*j + .075*sin(4.7*j);
        let a = 1.38 + 2.40*j;
        let size = .72 + .53*hash(vec2f(j,17.0));
        let base = axis(y) + vec3f(sin(a), 0.0, cos(a))*(radius(y) - .044);
        if (abs(p.y - y) > .25*size || abs(p.x - base.x) > .42*size) { continue; }
        for (var k: i32 = 0; k < 12; k = k + 1) {
            let t = f32(k)/12.0;
            let v = f32(k + 1)/12.0;
            for (var m: i32 = 0; m < 10; m = m + 1) {
                let l = f32(m)*TAU/10.0;
                let r = f32(m + 1)*TAU/10.0;
                let q = horn(base, a, t, l, size);
                let b = horn(base, a, v, l, size);
                let c = horn(base, a, v, r, size);
                let d = horn(base, a, t, r, size);
                triangle(&h, p, q, b, c, 2.0, j);
                triangle(&h, p, q, c, d, 2.0, j);
            }
        }
    }
    return h;
}
fn leaflet(bg: vec3f, p: vec2f, base: vec2f, az: f32, size: f32) -> vec3f {
    let q = mat2x2f(cos(az),-sin(az),sin(az),cos(az))*(p - base)/size;
    let t = sat(q.y);
    let teeth = .023*(fract(t*13.0) - .5);
    let w = .235*pow(max(.0001, sin(PI*t)), .81)*(1.21 - .54*t) + teeth;
    let d = max(abs(q.x) - w, max(-q.y, q.y - 1.0));
    let veins = gauss(q.x/.009) + .32*gauss((fract((q.y - .66*abs(q.x))*8.0 + .5) - .5)/.063);
    let green = mix(vec3f(.132,.246,.139), vec3f(.37,.45,.224), .45 + .22*sign(q.x) + .26*fbm(q*11.0));
    return mix(bg, green + .065*veins, cover(d*size));
}
fn roseColor(p: vec2f) -> vec3f {
    var bg = backdrop(p, vec3f(.142,.166,.119), vec3f(.65,.618,.441), 28.0);
    bg = leaflet(bg, p, vec2f(.40,.74), -.03, .36);
    bg = leaflet(bg, p, vec2f(.43,.75), 1.99, .34);
    bg = leaflet(bg, p, vec2f(.55,.80), 1.22, .44);
    let h = rose(p);
    if (h.id == 0.0) { return bg; }
    if (h.id == 1.0) {
        let fiber = fbm(vec2f(h.uv.y*21.0, p.y*9.0));
        let blush = fbm(p*6.0) + .19*h.normal.x;
        var green = mix(vec3f(.30,.379,.159), vec3f(.58,.585,.274), fiber);
        green = mix(green, vec3f(.55,.263,.179), smoothstep(.49,.78,blush)*.72);
        return lit(green, h.normal, .14, 33.0);
    }
    let t = h.uv.x;
    let a = h.uv.y;
    let fiber = fbm(vec2f(a*9.0 + .44*sin(t*9.0), t*11.0) + h.seed*21.0);
    var base = mix(vec3f(.39,.178,.126), vec3f(.63,.337,.218), fiber);
    base = mix(base, vec3f(.37,.238,.153), smoothstep(.70,.99,t));
    base = mix(vec3f(.39,.349,.163), base, smoothstep(0.0,.19,t)*.78 + .22);
    let j = h.seed;
    let y = -1.04 + .294*j + .075*sin(4.7*j);
    let az = 1.38 + 2.40*j;
    let size = .72 + .53*hash(vec2f(j,17.0));
    let origin = axis(y) + vec3f(sin(az), 0.0, cos(az))*(radius(y) - .044);
    let da = horn(origin, az, t, a + .003, size).pos - horn(origin, az, t, a - .003, size).pos;
    let dt = horn(origin, az, min(.9999, t + .003), a, size).pos - horn(origin, az, max(0.0, t - .003), a, size).pos;
    var n = normalize(cross(da,dt));
    n = n*sign(n.z);
    let ax = axis(p.y);
    let barkNormal = normalize(vec3f(p.x - ax.x, 0.0, max(.001, h.z - ax.z)));
    n = normalize(mix(barkNormal, n, smoothstep(.06,.25,t)));
    n = normalize(n + vec3f(.023*(fiber - .5), 0.0, 0.0));
    return lit(base, n, .13, 38.0);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord)*.89;
    let c = .5*(roseColor(p + pixel()*vec2f(-.22,.19)) + roseColor(p - pixel()*vec2f(-.22,.19)));
    return finish(c);
}
