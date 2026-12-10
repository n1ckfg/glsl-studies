// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-06-capillary-bridge-between-solids
// A pendular water bridge between two glazed ceramic beads.
// Ported from liquids/lib/06_capillary_bridge_between_solids.glsl.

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

fn hash(p: vec2f) -> f32 {
    var q: vec3f = fract(p.xyx*vec3f(.1031,.1030,.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y)*q.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f*f*(3.0 - 2.0*f);
    return mix(mix(hash(i), hash(i + vec2f(1.0,0.0)), f.x),
               mix(hash(i + vec2f(0.0,1.0)), hash(i + 1.0), f.x), f.y);
}
fn terrain(p: vec2f) -> f32 {
    let m = mat2x2f(1.62,1.19,-1.19,1.62);
    return .54*noise2(p) + .27*noise2(m*p + 7.1) + .13*noise2(m*m*p + 19.0)
         + .06*noise2(m*m*m*p - 8.3);
}
fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let dd = dot(n, i);
    let k = 1.0 - eta*eta*(1.0 - dd*dd);
    if (k < 0.0) { return vec3f(0.0); }
    return eta*i - (eta*dd + sqrt(k))*n;
}

fn studio(d: vec3f) -> vec3f {
    let c = mix(vec3f(.055,.093,.102), vec3f(.48,.61,.62), smoothstep(-.76,.87,d.y));
    let panel = smoothstep(-.8,-.76,d.x)*(1.0 - smoothstep(-.33,-.28,d.x))
              * smoothstep(-.1,-.04,d.y)*(1.0 - smoothstep(.88,.93,d.y));
    let strip = exp(-20.0*abs(d.x - .68 - .13*d.y))*smoothstep(-.55,.20,d.y);
    return c + vec3f(1.0,.94,.79)*panel + vec3f(.65,.81,.91)*strip;
}

const ballRadius: f32 = .70;
fn background(p: vec2f) -> vec3f {
    let glow = exp(-1.8*dot(p - vec2f(-.43,.15), p - vec2f(-.43,.15)));
    let bands = .17*exp(-5.0*abs(p.x - .40*p.y - .37)) + .13*exp(-7.0*abs(p.x + .60));
    return mix(vec3f(.16,.13,.12), vec3f(.59,.47,.31), .22 + .55*glow + bands);
}
fn porcelain(n: vec3f, view: vec3f, seed: f32, wet: f32) -> vec3f {
    let grain = .54 + .37*(terrain(n.xy*20.0 + seed) - .5);
    var base = mix(vec3f(.70,.67,.56), vec3f(.91,.87,.72), grain);
    let dust = smoothstep(.77,.92, noise2(n.xy*161.0 + seed));
    base = base*(1.0 - .14*dust);
    let light = normalize(vec3f(-.48,.64,.60));
    let diffuse = .48 + .53*max(dot(n,light),0.0) + .08*n.y;
    let refl = reflect(-view,n);
    return base*diffuse*(1.0 - .15*wet) + studio(refl)*(.055 + .15*wet)
         + vec3f(.55,.52,.41)*pow(max(dot(refl,light),0.0), 52.0);
}
fn ballHit(ro: vec3f, rd: vec3f, center: vec3f) -> f32 {
    let q = ro - center;
    let b = dot(rd,q);
    let h = b*b - dot(q,q) + ballRadius*ballRadius;
    if (h <= 0.0) { return 100.0; }
    let root = sqrt(h);
    if (-b - root > .0001) { return -b - root; }
    return select(100.0, -b + root, -b + root > .0001);
}
fn neckRadius(y: f32, gap: f32) -> f32 {
    // An even meridian with a finite waist; the wetted contact radius broadens
    // until the interface enters the two sphere surfaces.
    let waist = .146 + .26*(.18 - gap);
    let s = abs(y)/(.17 + gap);
    return waist + .20*s*s + .027*s*s*s*s;
}
fn render(p: vec2f) -> vec3f {
    let t = u.time + 2.41;
    let gap = .12 + .048*sin(.90*t);
    let top = vec3f(0.0, ballRadius + gap, 0.0);
    let bottom = -top;
    let ro = vec3f(p, 2.4);
    let rd = vec3f(0.0,0.0,-1.0);
    let a = ballHit(ro, rd, top);
    let b = ballHit(ro, rd, bottom);
    let solid = min(a,b);
    var col = background(p);
    if (solid < 10.0) {
        let n = normalize(ro + solid*rd - select(bottom, top, a < b));
        let wet = 1.0 - smoothstep(.24,.45,abs(p.y));
        col = porcelain(n, -rd, select(5.0, 12.0, a < b), wet);
        col = col*(.94 + .06*smoothstep(.01,.4,abs(p.y) - gap));
    }
    let r = neckRadius(p.y, gap);
    let z = sqrt(max(0.0, r*r - p.x*p.x));
    if (abs(p.y) < gap + .125 && abs(p.x) < r && ro.z - z < solid) {
        let slope = (neckRadius(p.y + .001, gap) - neckRadius(p.y - .001, gap))/.002;
        let n = normalize(vec3f(p.x, -r*slope, z));
        let point = vec3f(p, z);
        let ray = refract_(rd, n, 1.0/1.333);
        let t1 = ballHit(point + .001*ray, ray, top);
        let t2 = ballHit(point + .001*ray, ray, bottom);
        let travel = min(t1,t2);
        var through = background(p + ray.xy*1.55);
        if (travel < 2.0) {
            let hit = point + ray*(travel + .001);
            let ballNormal = normalize(hit - select(bottom, top, t1 < t2));
            let grazing = smoothstep(0.0,.63,abs(dot(ballNormal,ray)));
            through = mix(through, porcelain(ballNormal, -ray, 2.0, 1.0), grazing);
        }
        let thick = 2.0*z;
        through = through*exp(-vec3f(3.4,.67,.46)*thick);
        let reflection = studio(reflect(rd,n));
        let fres = .036 + .86*pow(1.0 - max(0.0, n.z), 4.0);
        let strip = exp(-13.0*abs(reflect(rd,n).x - .62));
        col = mix(through, reflection, fres) + .09*reflection + vec3f(.30,.40,.37)*strip;
    }
    return col;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = mat2x2f(.985,.174,-.174,.985)*sceneCoord(frag_coord)*.76;
    let dx = vec2f(.64/min(u.res.x, u.res.y), 0.0);
    let col = (render(p - dx - dx.yx) + render(p + dx - dx.yx) + render(p - dx + dx.yx) + render(p + dx + dx.yx))*.25;
    return finish(col);
}
