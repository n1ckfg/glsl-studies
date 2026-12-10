// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-04-rivulet-splitting-around-an-obstacle
// Runoff splitting at a river pebble on a sloping granite slab.
// Ported from liquids/lib/04_rivulet_splitting_around_an_obstacle.glsl.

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

// Signed banks of two unequal flow paths, measured in the plane of the slab.
fn banks(p: vec2f) -> f32 {
    let bend = .12*sin(3.3*p.y + .7) + .085*p.y;
    let split = exp(-pow(abs(p.y + .01)/.51, 2.6));
    let axis = mix(bend, -.12*p.y, split);
    let left = abs(p.x - axis + .396*split) - (.158 + .027*sin(5.0*p.y + 1.0));
    let right = abs(p.x - axis - .367*split) - (.094 + .027*cos(4.0*p.y));
    let pool = length((p - vec2f(.01,.01))/vec2f(.365,.447)) - 1.0;
    return min(min(left,right), .25*pool) + .021*(terrain(vec2f(14.0,8.0)*p) - .5);
}
fn flowHeight(p: vec2f, t: f32) -> f32 {
    let d = banks(p);
    let full = 1.0 - smoothstep(-.065,.007,d);
    let phase = 35.0*p.y + 11.0*p.x*p.x + 4.0*sin(6.0*p.x + 2.0*p.y) + 5.2*t;
    let ripples = (sin(phase) + .38*sin(1.83*phase + 2.4*p.x))*.006;
    let meniscus = .023*exp(-abs(d + .016)/.018);
    return full*(.031 + ripples) + meniscus;
}
fn granite(p: vec2f) -> vec3f {
    let fold = .13*terrain(4.0*p) + .045*noise2(18.0*p);
    let bedding = terrain(vec2f(3.0,13.0)*vec2f(p.x, p.y + .41*p.x + fold));
    let pits = noise2(132.0*p);
    let mica = smoothstep(.69,.91,pits)*noise2(55.0*p);
    let crack = abs(sin(7.0*(p.y + .28*p.x + fold) + 1.5*terrain(2.0*p)));
    var col = mix(vec3f(.32,.265,.19), vec3f(.72,.63,.47), bedding);
    col = col*(.79 + .27*noise2(47.0*p) + .14*pits);
    col = col*(.89 + .11*smoothstep(.006,.037,crack)*(.55 + .45*noise2(8.0*p)));
    return col + vec3f(.18,.15,.10)*mica;
}
fn pebble(p: vec2f, center: vec2f, axes: vec2f, angle: f32, seed: f32, under_in: vec3f) -> vec3f {
    var under = under_in;
    let rot = mat2x2f(cos(angle), sin(angle), -sin(angle), cos(angle));
    let q = rot*(p - center)/axes;
    let radial = length(q) + .056*(terrain(3.4*q + seed) - .5);
    let aa = max(.001, fwidth(radial));
    let shadow = length(rot*(p - center - vec2f(.035,-.048)*axes.x/.32)/(axes*1.07));
    under = under*(.52 + .48*smoothstep(.74,1.18,shadow));
    let cap = sqrt(max(0.0, 1.0 - radial*radial));
    let xy = transpose(rot)*(q*vec2f(.85,1.08));
    let n = normalize(vec3f(xy, 1.22*cap + .01));
    let tex = q + vec2f(.44,-.34)*cap;
    let grain = terrain(tex*7.0 + seed);
    let quartz = abs(sin(4.0*tex.y + 2.7*tex.x + 2.0*terrain(3.0*tex + seed)));
    let seam = (1.0 - smoothstep(.018,.068,quartz))*(.45 + .55*noise2(38.0*tex));
    var mineral = mix(vec3f(.155,.168,.162), vec3f(.46,.41,.32), grain);
    mineral = mineral + vec3f(.32,.29,.21)*seam + .095*(noise2(76.0*tex) - .5);
    let light = max(0.0, dot(n, normalize(vec3f(-.48,.59,.66))));
    var rock = mineral*(.55 + .86*light)*mix(.66, 1.0, smoothstep(.02,.47,cap));
    rock = rock + vec3f(.21,.23,.21)*pow(max(dot(n, normalize(vec3f(-.23,.35,.91))),0.0), 19.0);
    return mix(under, rock, 1.0 - smoothstep(1.0 - aa, 1.0 + aa, radial));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    var p = sceneCoord(frag_coord);
    p = mat2x2f(.955,-.296,.296,.955)*p;
    p = vec2f(p.x, p.y*1.16 + .035);
    let t = u.time + 1.7;
    let d = banks(p);
    let aa = max(fwidth(d), .0015);
    let e = vec2f(.0025, 0.0);
    let slope = vec2f(flowHeight(p + e, t) - flowHeight(p - e, t),
                      flowHeight(p + e.yx, t) - flowHeight(p - e.yx, t))/.005;
    let n = normalize(vec3f(-slope, 1.0));
    let ray = reflect(normalize(vec3f(.07,.39,-.92)), n);
    let bed = granite(p)*mix(.52, 1.0, smoothstep(0.0,.09,d));
    var water = granite(p - .055*n.xy)*vec3f(.66,.77,.74);
    let trees = smoothstep(.30,.67, terrain(ray.xy*vec2f(5.0,7.0) + 3.0));
    let reflected = mix(vec3f(.18,.27,.22), vec3f(.72,.84,.85), trees);
    water = mix(water, reflected, .16 + .45*pow(1.0 - abs(dot(n, normalize(vec3f(-.07,-.39,.92)))), 2.0));
    water = water + vec3f(.65,.65,.54)*pow(max(dot(ray, normalize(vec3f(-.37,.58,.72))),0.0), 48.0);
    let trace = pow(.5 + .5*sin(61.0*p.x + 4.0*sin(5.0*p.y) + 5.0*terrain(p*9.0 + vec2f(0.0,.9*t))), 8.0);
    water = water + .055*trace*(1.0 - smoothstep(-.10,0.0,d));
    // Small bubbles follow each bypass rather than crossing the obstacle.
    var foam = 0.0;
    for (var i: i32 = 0; i < 16; i = i + 1) {
        let id = f32(i);
        let side = select(-1.0, 1.0, i < 7);
        let y = 1.68 - 3.36*fract(.15*t + hash(vec2f(id,18.0)));
        let fork = exp(-pow(abs(y + .01)/.51, 2.6));
        var x = mix(.12*sin(3.3*y + .7) + .085*y, -.12*y, fork);
        x = x + fork*select(-.396, .367, side > 0.0) + .108*(hash(vec2f(id,5.0)) - .5);
        let rr = .004 + .006*hash(vec2f(id,17.0));
        let local = p - vec2f(x,y);
        let bubble = abs(length(local) - rr);
        foam = max(foam, (1.0 - smoothstep(rr*.19, rr*.38 + aa, bubble))*(.25 + .48*fork));
    }
    water = mix(water, vec3f(.84,.87,.77), foam);
    var col = mix(bed, water, 1.0 - smoothstep(-aa, aa, d));
    col = pebble(p, vec2f(.024,.01), vec2f(.32,.395), -.38, 1.4, col);
    col = pebble(p, vec2f(-.65,.55), vec2f(.097,.064), .58, 8.0, col);
    col = pebble(p, vec2f(.61,-.56), vec2f(.053,.084), .8, 14.0, col);
    col = pebble(p, vec2f(.52,-.64), vec2f(.032,.037), -.3, 20.0, col);
    return finish(col);
}
