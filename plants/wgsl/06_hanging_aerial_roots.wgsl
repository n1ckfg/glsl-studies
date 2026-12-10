// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-06-hanging-aerial-roots
// Banyan | descending adventitious roots, branching rootlets and pale growing tips.
// Ported from plants/lib/06_hanging_aerial_roots.glsl.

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

fn branch(x: f32) -> vec3f {
    return vec3f(x, .58 + .19*x + .12*sin(x*2.7) + .03*cos(6.0*x), .11*sin(2.1*x));
}
fn diameter(x: f32) -> f32 { return .132 - .043*x + .016*cos(4.0*x); }
fn hanging(base: vec3f, t: f32, len: f32, seed: f32) -> vec3f {
    let a = seed*TAU;
    let flex = .021*sin(6.0*t + a) + .012*sin(13.0*t + a);
    // Strongest curvature is at the insertion. The growing end hangs freely.
    return base + vec3f(.056*(1.0 - exp(-8.0*t))*sin(a) + t*(.102*cos(a) + flex),
                        -len*t, .044*sin(3.4*t + a)*t);
}
fn fig(p: vec2f) -> Hit {
    var h = blank();
    for (var i: i32 = 0; i < 22; i = i + 1) {
        let x = -1.9 + .18*f32(i);
        let v = x + .18;
        tube(&h, p, branch(x), branch(v), diameter(x), diameter(v), 1.0, 0.0);
    }
    let fork = branch(-.46);
    tube(&h, p, fork, vec3f(-.17,1.0,-.18), .096, .049, 1.0, .5);
    tube(&h, p, vec3f(-.17,1.0,-.18), vec3f(.07,1.36,-.22), .049, .023, 1.0, .6);
    for (var cluster: i32 = 0; cluster < 8; cluster = cluster + 1) {
        let j = f32(cluster);
        let x = -1.09 + .316*j + .147*sin(j*4.7);
        let large = hash(vec2f(j,17.0));
        for (var k: i32 = 0; k < 5; k = k + 1) {
            let seed = hash(vec2f(j,f32(k)) + 14.0);
            if (k > 1 && seed < .22) { continue; }
            let bx = x + .175*(seed - .5);
            if (abs(p.x - bx) > .28) { continue; }
            let base = branch(bx);
            let offset = .82*(hash(vec2f(j,f32(k)) + 5.0) - .5);
            let base2 = vec3f(base.x, base.y - diameter(bx)*sqrt(1.0 - offset*offset)*.91, base.z + diameter(bx)*offset);
            var len = .24 + (.43 + .90*large)*(.35 + .71*seed);
            if (k == 0) { len = len + .25; }
            if (p.y > base2.y + .06 || p.y < base2.y - len - .04) { continue; }
            let r = select(.004, .011 + .017*large, k == 0) + .007*seed;
            // Each ray tests only the segments near its own vertical position.
            let at = sat((base2.y - p.y)/len);
            let index = i32(min(18.0, floor(at*19.0)));
            for (var s: i32 = -1; s <= 1; s = s + 1) {
                let t = clamp(f32(index + s)/19.0, 0.0, 1.0);
                let uu = min(1.0, t + 1.0/19.0);
                let a = hanging(base2, t, len, seed);
                let b = hanging(base2, uu, len, seed);
                let ra = r*(1.0 - .85*t) + .011*exp(-t*23.0);
                let rb = r*(1.0 - .85*uu) + .011*exp(-uu*23.0);
                tube(&h, p, a, b, ra, rb, 2.0, t + seed*.015);
            }
            if (k > 1) { continue; }
            for (var s: i32 = 0; s < 6; s = s + 1) {
                let t = .15 + .12*f32(s) + .10*hash(vec2f(f32(s),j) + seed);
                let a = hanging(base2, t, len, seed);
                let tsk = f32(s + k);
                let side = (tsk - 2.0*floor(tsk/2.0))*2.0 - 1.0;
                let b = a + vec3f(side*(.018 + .032*seed), -.049, .014);
                let end = b + vec3f(.012*side, -.058 - .064*seed, .009);
                let mid = mix(a, b, .5) + vec3f(.005*side,.006,0.0);
                tube(&h, p, a, mid, .0048, .0039, 3.0, t);
                tube(&h, p, mid, b, .0039, .003, 3.0, t);
                let elbow = mix(b, end, .46) + vec3f(side*.004,.004,0.0);
                tube(&h, p, b, elbow, .003, .0022, 3.0, t);
                tube(&h, p, elbow, end, .0022, .0009, 3.0, .98);
            }
        }
    }
    return h;
}
fn foliage(c: vec3f, p: vec2f, base: vec2f, angle: f32, size: f32) -> vec3f {
    let q = mat2x2f(cos(angle),-sin(angle),sin(angle),cos(angle))*(p - base)/size;
    let t = sat(q.y);
    let width = .29*pow(max(.0001, sin(PI*t)), .74)*(1.25 - .49*t);
    let d = max(abs(q.x) - width, max(-q.y, q.y - 1.0));
    let line = gauss(q.x/.011);
    let ribs = gauss((fract((q.y - .58*abs(q.x))/.115 + .5) - .5)/.065);
    var blade = mix(vec3f(.137,.242,.128), vec3f(.33,.438,.228), fbm(q*8.0) + .14*sign(q.x));
    blade = blade + vec3f(.09,.10,.05)*(line + .36*ribs);
    return mix(c, blade, cover(d*size));
}
fn banyan(p: vec2f) -> vec3f {
    var bg = backdrop(p, vec3f(.165,.216,.165), vec3f(.72,.735,.565), 7.0);
    bg = foliage(bg, p, vec2f(.68,.84), 1.99, .59);
    bg = foliage(bg, p, vec2f(.82,.91), -1.32, .54);
    bg = foliage(bg, p, vec2f(-.89,.63), 2.48, .43);
    let h = fig(p);
    if (h.id == 0.0) { return bg; }
    if (h.id == 1.0) {
        let grain = fbm(vec2f(p.x*6.5, 19.0*(p.y - branch(p.x).y) + .31*noise2(p*18.0)));
        let moss = fbm(p*18.0) + .38*h.normal.y;
        var wood = mix(vec3f(.249,.208,.163), vec3f(.48,.397,.284), grain);
        wood = mix(wood, vec3f(.36,.405,.215), .83*smoothstep(.57,.89,moss));
        return lit(wood, h.normal, .045, 24.0);
    }
    let t = h.seed;
    let fibers = fbm(vec2f(h.uv.y*7.0, p.y*27.0));
    var root = mix(vec3f(.26,.144,.090), vec3f(.61,.37,.198), fibers);
    root = mix(root, vec3f(.79,.58,.352), smoothstep(.77,.97,t)*.87);
    let diffuse = .68 + .32*smoothstep(0.0,.19,t);
    return lit(root, h.normal, .095, 24.0)*diffuse;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord)*1.01;
    let c = .5*(banyan(p + pixel()*vec2f(.25,-.17)) + banyan(p - pixel()*vec2f(.25,-.17)));
    return finish(c);
}
