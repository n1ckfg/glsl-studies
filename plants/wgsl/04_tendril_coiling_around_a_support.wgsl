// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-04-tendril-coiling-around-a-support
// Cucurbit tendril | contracting free coil and a fixed contact helix on a twig.
// Ported from plants/lib/04_tendril_coiling_around_a_support.glsl.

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

fn reed(y: f32) -> vec3f { return vec3f(.285 + .15*y + .020*sin(3.0*y), y, -.024 + .028*y); }
fn vine(y: f32) -> vec3f { return vec3f(-.66 + .14*y + .082*sin(2.9*y), y, .10 - .10*y); }
fn grip(t: f32) -> vec3f {
    let y = -.28 + .97*t;
    let a = -1.68 + TAU*(2.75*t + .45*t*t);
    let r = .106 - .019*y + .016 - .007*t;
    var p = reed(y) + vec3f(r*sin(a), -.019*cos(a), r*cos(a));
    p = vec3f(p.x - .098*smoothstep(.91,1.0,t), p.y + .045*smoothstep(.89,1.0,t), p.z);
    return p;
}
fn bridge(t: f32) -> vec3f {
    let a = vine(-.38) + vec3f(.032,0.0,.035);
    let b = grip(0.0);
    var p = mix(a, b, t);
    // The free length coils into a small spring before the contact turns.
    let loopA = TAU*(3.2*t + .16);
    let radius = .078*pow(max(0.0, sin(PI*t)), 1.2);
    p = vec3f(p.x + radius*.89*cos(loopA),
              p.y + .11*sin(PI*t) + radius*sin(loopA),
              p.z + radius*cos(loopA)*(1.0 - 2.0*smoothstep(.43,.57,t)));
    return p;
}
fn leaf(bg: vec3f, p: vec2f, base: vec2f, tilt: f32, size: f32) -> vec3f {
    var q = (p - base)/size;
    q = mat2x2f(cos(tilt),-sin(tilt),sin(tilt),cos(tilt))*q;
    let t = q.y;
    var width = (.41 + .12*cos(t*3.0))*pow(max(0.0, sin(PI*sat(t + .10))), .82);
    width = width + .11*gauss((t - .26)/.086) + .072*gauss((t - .57)/.089);
    width = width*(1.0 - .34*smoothstep(.48,.91,t));
    width = width + .010*sin(t*145.0);
    let d = max(abs(q.x) - width, max(-t - .042, t - .90));
    let v = abs(q.x);
    var veins = gauss(q.x/.010);
    for (var j: i32 = 0; j < 5; j = j + 1) {
        let rib = .027 + .15*f32(j) + .50*v + .51*v*v;
        veins = veins + .65*gauss((t - rib)/.009)*smoothstep(.05,.13,v);
    }
    let cells = fbm(q*48.0);
    var green = mix(vec3f(.128,.245,.105), vec3f(.37,.51,.186), cells*.52 + .38*(q.x + .5));
    green = green + vec3f(.13,.13,.064)*min(1.0, veins);
    return mix(bg, green, cover(d*size));
}
fn plant(p: vec2f) -> Hit {
    var h = blank();
    for (var i: i32 = 0; i < 19; i = i + 1) {
        let y = -1.8 + .2*f32(i);
        let v = y + .2;
        tube(&h, p, reed(y), reed(v), .106 - .019*y, .106 - .019*v, 1.0, 0.0);
        tube(&h, p, vine(y), vine(v), .056 - .010*y, .056 - .010*v, 2.0, 0.0);
    }
    let node = vine(-.38);
    // A swollen node carries the petiole and gradually narrows into the tendril.
    tube(&h, p, vine(-.435), node, .057, .071, 2.0, 0.0);
    tube(&h, p, node, vine(-.320), .071, .057, 2.0, 0.0);
    tube(&h, p, node + vec3f(.019,0.0,.037), bridge(.055), .031, .024, 3.0, 0.0);
    tube(&h, p, node, node + vec3f(-.33,.38,.03), .041, .018, 2.0, 0.0);
    tube(&h, p, vine(.40), vine(.40) + vec3f(.20,.23,-.17), .031, .012, 2.0, 0.0);
    for (var i: i32 = 0; i < 92; i = i + 1) {
        let t = f32(i)/92.0;
        let v = f32(i + 1)/92.0;
        tube(&h, p, grip(t), grip(v), .019 - .009*t, .019 - .009*v, 3.0, t);
        tube(&h, p, bridge(t), bridge(v), .025 - .006*t, .025 - .006*v, 3.0, t);
    }
    return h;
}
fn scene(p: vec2f) -> vec3f {
    var bg = backdrop(p, vec3f(.086,.155,.114), vec3f(.60,.67,.371), 12.0);
    bg = leaf(bg, p, vine(-.38).xy + vec2f(-.33,.38), .63, .71);
    bg = leaf(bg, p, vine(.40).xy + vec2f(.20,.23), -.77, .52);
    let h = plant(p);
    if (h.id == 0.0) { return bg; }
    let arc = h.uv.y;
    if (h.id == 1.0) {
        let fiber = fbm(vec2f(15.0*arc + 1.3*sin(p.y*3.0) + .29*noise2(p*21.0), p.y*6.3));
        let wood = mix(vec3f(.30,.205,.126), vec3f(.67,.49,.285), fiber);
        // Trace the winding tendril's shadow on the support below each turn.
        var shadow = 0.0;
        for (var i: i32 = 0; i < 40; i = i + 1) {
            let q = grip(f32(i)/39.0);
            shadow = max(shadow, gauss(length((p - q.xy - vec2f(.011,-.016))*vec2f(1.0,1.25))/.034)*smoothstep(-.01,.09,q.z - h.z + .06));
        }
        return lit(wood, h.normal, .045, 21.0)*(1.0 - .38*shadow);
    }
    let groove = fbm(vec2f(arc*16.0, p.y*8.0));
    let green = select(mix(vec3f(.43,.55,.152), vec3f(.66,.73,.30), groove),
                       mix(vec3f(.195,.34,.115), vec3f(.40,.51,.195), groove),
                       h.id == 2.0);
    return lit(green, h.normal, .13, 29.0) + .048*pow(1.0 - abs(h.normal.z), 2.0);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord)*.91;
    let c = .5*(scene(p + pixel()*.21) + scene(p - pixel()*.21));
    return finish(c);
}
