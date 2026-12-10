// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-14-rain-rings-on-a-pond
// Woodland pond during light rain. Refracted leaf litter, reflected alder canopy.
// Ported from liquids/lib/14_rain_rings_on_a_pond.glsl.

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
fn edgeMask(d: f32, px: f32) -> f32 { return 1.0 - smoothstep(-px, px, d); }
fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let dd = dot(n, i);
    let k = 1.0 - eta*eta*(1.0 - dd*dd);
    if (k < 0.0) { return vec3f(0.0); }
    return eta*i - (eta*dd + sqrt(k))*n;
}

fn litter(p: vec2f, seed: f32) -> vec3f {
    var mud = mix(vec3f(.105,.105,.064), vec3f(.34,.27,.15), fbm(p*5.0));
    mud = mud*(.88 + .22*noise2(p*98.0));
    let g = p*1.8 + seed;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = floor(g) + vec2f(f32(i),f32(j));
            let s = hash(id + seed);
            if (s < .31) { continue; }
            var leaf = rotate2(6.28*s)*(g - id - vec2f(hash(id + 2.1), hash(id + 8.9)));
            leaf = leaf/(.64 + .67*hash(id + 1.7));
            let y = leaf.y + .105*leaf.x*leaf.x;
            let t = leaf.x/.40;
            var width = (.099 + .10*s)*pow(max(0.0, 1.0 - t*t), .77);
            width = width*(.96 + .04*cos(leaf.x*150.0));
            let edge = max(abs(y) - width, (abs(t) - 1.0)*.40);
            let vein = abs(fract((leaf.x - .85*abs(y))*16.0) - .5);
            let ochre = mix(vec3f(.275,.146,.055), vec3f(.65,.32,.093), s);
            var tissue = ochre*(.59 + .52*fbm(leaf*39.0) + .09*smoothstep(.002,.018,abs(y)));
            tissue = tissue + vec3f(.10,.075,.031)*(exp(-sq(y/.004)) + .45*exp(-sq(vein/.066)));
            mud = mud*(1.0 - .17*edgeMask(edge - .012, .011));
            mud = mix(mud, tissue, edgeMask(edge, .004));
            let stem = max(abs(y) - .004, max(-leaf.x - .56, leaf.x + .39));
            mud = mix(mud, ochre*.85, edgeMask(stem, .004));
        }
    }
    return mud;
}
fn canopy(reflected: vec3f) -> vec3f {
    let p = reflected.xy/max(.16, reflected.z);
    let leaves = fbm(p*2.8 + 2.3) + .12*noise2(p*24.0);
    let sky = smoothstep(.39,.69, leaves + .15*p.x);
    let c = mix(vec3f(.085,.14,.092), vec3f(.69,.80,.88), sky);
    return c + vec3f(.37,.27,.15)*exp(-dot(p - vec2f(.20,.86), p - vec2f(.20,.86))*5.0);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = sceneCoord(frag_coord);
    let ray = normalize(vec3f(.72*uv.x, .73 + .55*uv.y, -1.0 + .32*uv.y));
    let p = (vec3f(0.0,-1.05,1.55) - 1.55/ray.z*ray).xy;
    var slope = vec2f(.014*sin(7.0*p.y + .27*u.time), .011*sin(p.x*9.0 + 2.0*p.y));
    let footprint = max(length(dpdx(p)), length(dpdy(p)));
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = floor(p) + vec2f(f32(i),f32(j));
            let tick = .39*u.time + hash(id + 9.7);
            let event = id + floor(tick)*13.37;
            let t = fract(tick);
            let delta = p - id - .13 - .74*vec2f(hash(event + 1.1), hash(event + 7.8));
            let r = length(delta);
            let wave = r - 1.26*t;
            let packet = exp(-sq((wave + .086)/(.08 + .07*t)));
            let phase = (59.0 + 12.0*hash(event))*wave + 24.0*wave*wave;
            let life = smoothstep(0.0,.09,t)*(1.0 - smoothstep(.51,.97,t));
            slope = slope + delta/max(r,.001)*(.15*life*packet*cos(phase)
                  + .33*exp(-sq((r - .062*t/.13)/.035))*exp(-21.0*t))
                  * exp(-sq(footprint*36.0));
        }
    }
    let n = normalize(vec3f(-slope, 1.0));
    let under = refract_(ray, n, 1.0/1.333);
    let depth = .24 + .29*noise2(p*1.7);
    let floorHit = p - under.xy*depth/under.z;
    var bottom = litter(floorHit, 3.17);
    let trans = exp(-depth*vec3f(1.35,.75,.93)/abs(under.z));
    bottom = mix(vec3f(.12,.23,.19), bottom, trans);
    let fresnel = .034 + .89*pow(1.0 - clamp(dot(-ray,n),0.0,1.0), 4.4);
    let reflection = canopy(reflect(ray,n));
    bottom = bottom*(.95 + .08*noise2(floorHit*18.0));
    let water = mix(bottom, reflection, clamp(fresnel*2.7 + .14, 0.0,.94));
    return finish(water);
}
