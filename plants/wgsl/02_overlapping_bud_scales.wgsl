// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-02-overlapping-bud-scales
// Horse-chestnut twig | imbricate resinous scales over a stout terminal bud.
// Ported from plants/lib/02_overlapping_bud_scales.glsl.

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
    let u = cross2(ap,ac)/det;
    let v = cross2(ab,ap)/det;
    let w = 1.0 - u - v;
    if (min(w, min(u,v)) < 0.0) { return; }
    let z = w*a.pos.z + u*b.pos.z + v*c.pos.z;
    if (z <= (*h).z) { return; }
    let n = normalize(cross(b.pos - a.pos, c.pos - a.pos))*sign(det);
    *h = Hit(z, n, w*a.uv + u*b.uv + v*c.uv, id, seed);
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

fn envelope(y: f32) -> f32 {
    let t = sat((y + .22)/1.065);
    return .322*pow(max(.0001, sin(PI*t)), .67)*(1.27 - .60*t);
}
fn bract(u_: f32, t: f32, angle: f32, base: f32, tip: f32, width: f32, rank: f32) -> Vertex {
    let y = mix(base, tip, t);
    let a = angle + u_*width*(.18 + .82*pow(max(.0001, sin(PI*t)), .60));
    let margin = pow(abs(u_), 3.0);
    let irregular = .004*sin(angle*2.0 + 4.0*t)*sin(PI*t) + .003*sin(7.0*u_ + angle)*t;
    var r = irregular + envelope(y) + .015 + .023*rank + .017*t*t;
    r = r + .010*(1.0 - abs(u_)) + .006*margin;
    return Vertex(vec3f(.08*y + r*sin(a), y, r*cos(a)), vec2f(u_,t));
}
fn intersectBud(p: vec2f) -> Hit {
    var h = blank();
    if (p.y < -.19 || p.y > .86 || abs(p.x) > .41) { return h; }
    // A central folded bud fills the openings between the outer cups.
    let r = envelope(p.y);
    let x = p.x - .08*p.y;
    if (abs(x) < r) {
        let z = sqrt(max(0.0, r*r - x*x));
        h = Hit(z, normalize(vec3f(x,.06,z)), vec2f(x/r, p.y), 2.0, .6);
    }
    for (var i: i32 = 0; i < 11; i = i + 1) {
        let rank = f32(i)/10.0;
        let base = mix(.30, -.225, rank);
        let tip = mix(.844, .14, rank) + .035*sin(f32(i)*2.42);
        if (p.y < base || p.y > tip) { continue; }
        let az = f32(i)*2.40 + .32;
        let t = (p.y - base)/(tip - base);
        let width = mix(.85, 1.26, rank);
        // Each row intersects only one strip of the scale's surface mesh.
        let lo = floor(t*13.0)/13.0;
        let hi = min(1.0, lo + 1.0/13.0);
        for (var j: i32 = 0; j < 12; j = j + 1) {
            let u_ = -1.0 + f32(j)/6.0;
            let v = u_ + 1.0/6.0;
            let a = bract(u_, lo, az, base, tip, width, rank);
            let b = bract(v, lo, az, base, tip, width, rank);
            let c = bract(v, hi, az, base, tip, width, rank);
            let d = bract(u_, hi, az, base, tip, width, rank);
            triangle(&h, p, a, b, c, 3.0, rank);
            triangle(&h, p, a, c, d, 3.0, rank);
        }
    }
    return h;
}
fn renderBud(uv: vec2f) -> vec3f {
    let p = mat2x2f(.984,-.178,.178,.984)*uv;
    let bg = backdrop(uv, vec3f(.14,.135,.15), vec3f(.68,.62,.50), 5.0);
    var h = blank();
    tube(&h, p, vec3f(-.103,-1.65,-.025), vec3f(-.008,-.12,0.0), .159, .132, 1.0, 0.0);
    tube(&h, p, vec3f(-.027,-.40,-.06), vec3f(-.18,-.285,-.12), .070, .031, 1.0, .5);
    tube(&h, p, vec3f(-.177,-.285,-.12), vec3f(-.214,-.20,-.11), .036, .002, 2.0, .4);
    let scales = intersectBud(p);
    if (scales.z > h.z) { h = scales; }
    if (h.id == 0.0) { return bg; }
    if (h.id < 1.5) {
        let fibers = fbm(vec2f(p.x*74.0, p.y*9.0));
        var wood = mix(vec3f(.27,.211,.16), vec3f(.55,.45,.31), fibers);
        // Leaf scar and seven vascular bundle scars are inset into the twig.
        let scar = (p - vec2f(-.035,-.39))/vec2f(.098,.077);
        let d = length(vec2f(scar.x*(1.0 - .27*scar.y), scar.y + .22*scar.x*scar.x)) - 1.0 + .053*(fbm(p*66.0) - .5);
        let scarMask = (1.0 - smoothstep(-.04,.04,d))*step(0.0, h.z);
        let cork = fbm(scar*vec2f(18.0,13.0));
        wood = mix(wood, vec3f(.61,.47,.34)*(.62 + .68*cork), scarMask);
        wood = wood*(1.0 - .17*gauss((d + .02)/.06));
        let collar = gauss((p.y + .235 + .036*cos(10.0*p.x))/.010);
        wood = wood*(1.0 - .23*collar);
        for (var j: i32 = 0; j < 7; j = j + 1) {
            let a = -1.23 + .41*f32(j);
            let mark = length((scar - vec2f(.68*sin(a), -.52*cos(a) + .043*sin(14.0*a)))*vec2f(1.0,1.38));
            wood = wood*(1.0 - .45*(1.0 - smoothstep(.045,.10,mark))*scarMask);
        }
        return lit(wood, h.normal, .045, 17.0);
    }
    let u_ = h.uv.x;
    let t = h.uv.y;
    let edge = smoothstep(.79,1.0,abs(u_));
    let line = fbm(vec2f(u_*24.0 + .8*t, t*3.0) + h.seed*37.0);
    let striation = fbm(vec2f(u_*64.0 + 1.25*sin(4.0*t + h.seed), t*7.0) + h.seed*91.0);
    let skinGrain = fbm(p*85.0);
    var shell = mix(vec3f(.235,.071,.037), vec3f(.59,.254,.108), .30 + .43*t + .24*line);
    shell = shell*(.68 + .32*smoothstep(0.0,.62,t));
    shell = mix(shell, vec3f(.57,.31,.158), .72*edge);
    shell = shell + .029*sin(17.0*u_ + .8*t)*smoothstep(.2,.7,t);
    shell = shell + vec3f(.058,.038,.025)*(striation - .5) + .030*(skinGrain - .5);
    shell = shell*(1.0 - .20*gauss((abs(u_) - .94)/.043));
    shell = shell + vec3f(.105,.067,.041)*smoothstep(.962,.998,abs(u_));
    var n = h.normal;
    if (h.id > 2.5) {
        let rank = h.seed;
        let i = rank*10.0;
        let base = mix(.30, -.225, rank);
        let tip = mix(.844, .14, rank) + .035*sin(i*2.42);
        let az = i*2.4 + .32;
        let width = mix(.85, 1.26, rank);
        let du = bract(u_ + .002, t, az, base, tip, width, rank).pos
               - bract(u_ - .002, t, az, base, tip, width, rank).pos;
        let dt = bract(u_, min(t + .002, 1.0), az, base, tip, width, rank).pos
               - bract(u_, max(0.0, t - .002), az, base, tip, width, rank).pos;
        n = normalize(cross(du,dt));
        n = n*sign(n.z);
    }
    n = normalize(n + vec3f(.069*(striation - .5), .044*(skinGrain - .5), 0.0));
    return lit(shell, n, .20 + .23*striation, 41.0)
         + .22*pow(max(dot(n, normalize(vec3f(-.55,.63,1.49))), 0.0), 110.0);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord)*.97;
    let c = .5*(renderBud(p + pixel()*vec2f(-.24,.18)) + renderBud(p + pixel()*vec2f(.24,-.18)));
    return finish(c);
}
