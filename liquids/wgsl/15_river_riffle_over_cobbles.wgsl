// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-15-river-riffle-over-cobbles
// Shallow riffle across a mixed gravel bar with three water-breaking cobbles.
// Ported from liquids/lib/15_river_riffle_over_cobbles.glsl.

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
    var q: vec3f = fract(p.xyx*vec3f(.1031,.11369,.13787));
    q = q + vec3f(dot(q, q.yzx + 19.19));
    return fract((q.x + q.y)*q.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f*f*(3.0 - 2.0*f);
    return mix(mix(hash(i), hash(i + vec2f(1.0,0.0)), f.x),
               mix(hash(i + vec2f(0.0,1.0)), hash(i + 1.0), f.x), f.y);
}
fn fbm(p_in: vec2f) -> f32 {
    let twist = mat2x2f(1.68,1.20,-1.20,1.68);
    var p = p_in;
    var sum = 0.0;
    var amplitude = .53;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        sum = sum + amplitude*noise2(p);
        p = twist*p + vec2f(3.2,7.1);
        amplitude = amplitude*.5;
    }
    return sum;
}
fn sq(x: f32) -> f32 { return x*x; }
fn rotate2(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }
fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let dd = dot(n, i);
    let k = 1.0 - eta*eta*(1.0 - dd*dd);
    if (k < 0.0) { return vec3f(0.0); }
    return eta*i - (eta*dd + sqrt(k))*n;
}

const sun: vec3f = vec3f(-.53,.42,.737);
struct Hit { t: f32, n: vec3f, local: vec3f, seed: f32 };
fn stone(hit: ptr<function, Hit>, ro: vec3f, rd: vec3f, center: vec3f, axes: vec3f, spin: f32, seed: f32) {
    let turn = rotate2(spin);
    var oc = ro - center;
    oc = vec3f(turn*oc.xy, oc.z);
    let ray = vec3f(turn*rd.xy, rd.z)/axes;
    oc = oc/axes;
    let a = dot(ray,ray);
    let b = dot(oc,ray);
    let disc = b*b - a*(dot(oc,oc) - 1.0);
    if (disc <= 0.0) { return; }
    let t = (-b - sqrt(disc))/a;
    if (t <= 0.0 || t >= (*hit).t) { return; }
    (*hit).t = t;
    (*hit).local = oc + ray*t;
    let normal = (*hit).local/axes;
    (*hit).n = normalize(vec3f(transpose(turn)*normal.xy, normal.z));
    (*hit).seed = seed;
}
fn hero(i: i32) -> vec3f {
    if (i == 0) { return vec3f(-.37,.28,-.145); }
    if (i == 1) { return vec3f(.69,.76,-.17); }
    return vec3f(-.89,-.64,-.18);
}
fn outcrops(hit: ptr<function, Hit>, ro: vec3f, rd: vec3f) {
    for (var i: i32 = 0; i < 3; i = i + 1) {
        let k = f32(i);
        stone(hit, ro, rd, hero(i), vec3f(.33 + .035*k, .25, .217), .63 + .74*k, .21 + .28*k);
    }
}
fn mineral(h: Hit) -> vec3f {
    let uv = h.local.xy + .49*h.local.z;
    let fleck = fbm(uv*16.0 + h.seed*27.0);
    let fissure = abs(sin(6.7*uv.x + 2.0*uv.y + 4.2*fbm(uv*3.0 + h.seed)));
    var c = mix(vec3f(.24,.235,.207), vec3f(.56,.42,.28), h.seed);
    c = c*(.61 + .76*fleck);
    c = c + vec3f(.19,.17,.13)*exp(-sq(fissure/.13))*smoothstep(.20,.62,fleck);
    return c*(.53 + .61*max(dot(sun,h.n),0.0));
}
fn waveHeight(p: vec2f) -> f32 {
    let flow = p.y + u.time*.55;
    var h = .008*sin(flow*19.0 + 3.2*noise2(p*vec2f(3.0,2.0)))
          + .0045*sin(flow*32.0 + p.x*10.0 + 1.3*sin(7.0*p.x));
    for (var i: i32 = 0; i < 3; i = i + 1) {
        let d = p - hero(i).xy;
        let flank = sqrt(d.x*d.x + .008);
        let bow = d.y + .66*flank - .24;
        h = h + .029*exp(-sq(bow/.095) - sq(flank/.46));
        let wake = .5*flank + d.y;
        h = h + .014*sin(43.0*wake + .6*sin(2.1*u.time))*exp(-sq(wake/.38) - sq(flank/.49));
    }
    return h;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = sceneCoord(frag_coord);
    let ro = vec3f(0.0,-1.46,1.67);
    let rd = normalize(vec3f(.66*uv.x, .90 + .59*uv.y, -1.0 + .24*uv.y));
    var surface = ro - rd*ro.z/rd.z;
    surface = surface + rd*(waveHeight(surface.xy)/rd.z);
    let e = .0028;
    let p = surface.xy;
    let n = normalize(vec3f(waveHeight(p - vec2f(e,0.0)) - waveHeight(p + vec2f(e,0.0)),
                            waveHeight(p - vec2f(0.0,e)) - waveHeight(p + vec2f(0.0,e)),
                            2.0*e));
    let bend = refract_(rd, n, 1.0/1.333);
    let floorPoint = p - bend.xy*(.34 + surface.z)/bend.z;
    var h = Hit(10.0, vec3f(0.0,0.0,1.0), vec3f(0.0), .5);
    for (var level: i32 = 0; level < 2; level = level + 1) {
        let size = select(.111, .34, level == 0);
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let id = floor(floorPoint/size) + vec2f(f32(i),f32(j));
                let s = hash(id + 4.7);
                let c = size*(id + .5 + .73*(vec2f(hash(id + 2.3), hash(id + .6)) - .5));
                let axis = size*vec3f(.31 + .31*s, .24 + .26*hash(id + 3.3), .26 + .3*s);
                stone(&h, surface, bend, vec3f(c, -.36 + .025*s), axis, 6.28*s, s);
            }
        }
    }
    outcrops(&h, surface, bend);
    var gravel = select(vec3f(.18,.17,.12)*(.55 + fbm(floorPoint*94.0)), mineral(h), h.t < 9.0);
    let focus = sin(19.0*p.y + 22.0*n.y + 5.0*p.x);
    gravel = gravel*(.93 + .15*exp(-sq(focus/.2)));
    let reflection = reflect(rd,n);
    let bank = smoothstep(.25,.64, fbm(reflection.xy*5.0) + .56*reflection.z - .23);
    let sky = mix(vec3f(.11,.21,.17), vec3f(.75,.85,.91), bank);
    let fresnel = .036 + .96*pow(1.0 - max(0.0, dot(-rd,n)), 4.2);
    // Shorter paths near the exposed stones retain the warm mineral color.
    let transmission = exp(-min(h.t,.8)*vec3f(.52,.21,.14));
    let submerged = mix(vec3f(.12,.24,.23), gravel, transmission);
    var water = mix(submerged, sky, clamp(.073 + fresnel*1.65, 0.0,.93));
    water = water + vec3f(1.0,.95,.81)*pow(max(dot(reflection,sun),0.0), 110.0);
    var air = Hit(length(surface - ro), vec3f(0.0), vec3f(0.0), 0.0);
    outcrops(&air, ro, rd);
    if (air.t < length(surface - ro)) {
        let rock0 = mineral(air);
        let hitPoint = ro + rd*air.t;
        let z = hitPoint.z - waveHeight(hitPoint.xy);
        var rock = rock0*(.84 + .19*smoothstep(.004,.047,z));
        rock = rock + .045*fbm(hitPoint.xy*115.0);
        rock = rock + .29*pow(max(dot(reflect(rd,air.n),sun),0.0), 39.0);
        water = mix(water, rock, smoothstep(-.008,.003,z));
    }
    return finish(water);
}
