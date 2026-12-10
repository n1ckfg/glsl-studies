// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-08-shoreline-swash-and-retreat
// Swash over shell sand, from the high-water stain to the next incoming bore.
// Ported from liquids/lib/08_shoreline_swash_and_retreat.glsl.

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

fn coast(x: f32) -> f32 {
    return -.22*x + .13*sin(2.9*x + .7) + .055*sin(7.2*x - 1.3);
}
fn excursion(phase: f32) -> f32 {
    return -.34*cos(phase) - .085*cos(2.0*phase + .35);
}
fn grains(p: vec2f) -> f32 {
    let grainAxes = mat2x2f(.84,.54,-.54,.84);
    return .45*noise2(118.0*grainAxes*p) + .35*noise2(201.0*transpose(grainAxes)*p) + .20*terrain(12.0*p);
}
fn beach(p: vec2f) -> vec3f {
    let mineral = grains(p);
    let pockets = smoothstep(.71,.90, noise2(130.0*mat2x2f(.77,.64,-.64,.77)*p));
    var sand = mix(vec3f(.61,.47,.32), vec3f(.93,.79,.58), mineral);
    sand = sand - vec3f(.16,.14,.10)*pockets;
    let cell = floor(11.0*p);
    let local = fract(11.0*p) - .5;
    let center = .57*(vec2f(hash(cell + 7.0), hash(cell + 11.0)) - .5);
    var q = local - center;
    q = vec2f(q.x + .45*q.y, q.y);
    let peb = length(q/vec2f(.14,.085))/(.25 + hash(cell + 5.0));
    sand = sand*(.86 + .14*smoothstep(.8,1.5,peb));
    sand = mix(sand, mix(vec3f(.42,.36,.27), vec3f(.91,.86,.71), hash(cell)),
               (1.0 - smoothstep(.72,1.0,peb))*smoothstep(.67,.85, hash(cell + 18.0)));
    return sand;
}
fn shell(p: vec2f, sand_in: vec3f) -> vec3f {
    var sand = sand_in;
    let q = mat2x2f(.76,.65,-.65,.76)*(p - vec2f(.51,-.49));
    let rib = atan2(q.x, q.y + .060);
    let radial = length(q/vec2f(.072,.062)) + .045*cos(15.0*rib);
    let shadow = length((q - vec2f(.007,-.006))/vec2f(.076,.066));
    sand = sand*(.68 + .32*smoothstep(.76,1.18,shadow));
    let light = .84 + .11*cos(15.0*rib) + .08*q.y/.07;
    let nacre = mix(vec3f(.67,.45,.33), vec3f(.94,.81,.65), .52 + .33*sin(12.0*rib + 1.0));
    return mix(sand, nacre*light, 1.0 - smoothstep(.95,1.04,radial));
}
fn bubbleWalls(p: vec2f) -> f32 {
    let cell = floor(p);
    let f = fract(p);
    var d1 = 5.0;
    var d2 = 5.0;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = vec2f(f32(i),f32(j));
            let q = id + .13 + .74*vec2f(hash(cell + id), hash(cell + id + 19.0)) - f;
            let d = dot(q,q);
            if (d < d1) { d2 = d1; d1 = d; } else { d2 = min(d2,d); }
        }
    }
    return sqrt(d2) - sqrt(d1);
}
fn freeSurface(p: vec2f, shoreY: f32, t: f32) -> f32 {
    let waves = p*vec2f(2.3,5.2) + vec2f(.16*t, -.62*t);
    return .027*sin(11.0*shoreY - 1.8*t + 1.7*terrain(3.0*p))
         + .031*terrain(waves) + .008*noise2(4.0*waves);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let t = u.time + 4.25;
    let phase = .84*t + .13*sin(2.6*p.x);
    let y = p.y - coast(p.x);
    let d = y - excursion(phase) + .058*(terrain(vec2f(11.0*p.x, 4.0*p.y)) - .5);
    let wet = smoothstep(-.55,-.40, y + .052*terrain(12.0*p));
    let dry = shell(p, beach(p));
    var sand = dry*mix(vec3f(1.0), vec3f(.70,.75,.76), wet);
    let local = freeSurface(p, y, t);
    let e = vec2f(.005, 0.0);
    let slope = (vec2f(freeSurface(p + e, y + .002, t), freeSurface(p + e.yx, y + .005, t)) - local)/.005;
    let depth = smoothstep(-.02,1.38,d);
    let refracted = p - .08*slope*depth;
    let floorColor = shell(refracted, beach(refracted));
    var water = mix(floorColor*vec3f(.66,.83,.79), vec3f(.04,.39,.42), .23 + .74*depth);
    let n = normalize(vec3f(-slope, 1.0));
    water = water + vec3f(.16,.20,.19)*smoothstep(.04,.65, n.y + .3*n.x)*depth;
    let caustic = exp(-17.0*abs(sin(15.0*y + 4.0*terrain(8.0*refracted) - 2.0*t)));
    water = water + vec3f(.09,.11,.075)*caustic*depth*(1.0 - depth);
    var flow = vec2f(p.x, d);
    flow = flow + .076*vec2f(terrain(12.0*p + .27*t), terrain(8.0*p - .22*t));
    let cluster = terrain(vec2f(7.0,19.0)*flow + vec2f(.07*t,0.0));
    let cells = bubbleWalls(flow*vec2f(20.0,31.0) + 1.8*terrain(18.0*flow));
    let fine = bubbleWalls(flow*69.0 + .7*t);
    let lip = exp(-abs(d - .024)/.055);
    let foamArea = exp(-4.0*abs(d - .15))*smoothstep(.34,.67,cluster);
    let thickness = .039 + .24*foamArea + .39*lip;
    var foam = (1.0 - smoothstep(thickness, thickness + .12, cells))*(.90*lip + .82*foamArea);
    foam = foam + .41*foamArea*(1.0 - smoothstep(.07,.19,fine));
    foam = foam + .40*lip*smoothstep(.33,.66, terrain(87.0*p - .4*t));
    water = water*(1.0 - .11*smoothstep(.13,.49,foam)*(1.0 - smoothstep(.56,.91,foam)));
    // Small islands of stranded froth persist on the draining film.
    let retreat = smoothstep(-.13,.36, sin(phase));
    let residual = exp(-abs(d + .050)/.064)*retreat
                 * smoothstep(.52,.70,cluster)*(1.0 - smoothstep(.045,.16,cells));
    sand = mix(sand, vec3f(.82,.84,.74), .55*residual);
    foam = foam*(1.0 - .13*retreat*(1.0 - foamArea));
    let foamCol = mix(vec3f(.69,.80,.76), vec3f(.98,.97,.89), .33 + .6*terrain(70.0*p));
    water = mix(water, foamCol, clamp(foam,0.0,1.0));
    let aa = max(.002, fwidth(d));
    sand = sand*(.87 + .13*smoothstep(0.0,.018,abs(d + .006)));
    return finish(mix(sand, water, smoothstep(-aa, aa, d)));
}
