// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-12-deep-water-swell
// Long-period open-ocean swell passing a small moored spar buoy.
// Ported from liquids/lib/12_deep_water_swell.glsl.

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

const sun: vec3f = vec3f(-.446,.225,.866);
fn elevation(p: vec2f, t: f32) -> f32 {
    let a = .72*p.y + .28*p.x - .91*t + .32*sin(.19*p.y - .23*p.x);
    let b = .46*p.y - .34*p.x - .72*t;
    let group = .84 + .17*cos(.12*p.y + .11*p.x - .20*t);
    return group*(.58*sin(a) - .091*cos(2.0*a)) + .24*sin(b)
         + .11*sin(1.23*p.y + .39*p.x - 1.16*t + 1.1*sin(b))
         + .047*sin(1.67*p.x - .54*p.y - 1.39*t);
}
fn smallWaves(p: vec2f, t: f32) -> f32 {
    // Progressively shorter capillaries ride on the turning faces of the swell.
    let wind = vec2f(.67,1.0);
    let q = p + vec2f(.13*sin(.91*p.y + .52*t), .11*sin(1.23*p.x));
    let primary = terrain(q*vec2f(3.3,6.8) - wind*.66*t);
    let fine = noise2(q*vec2f(12.4,17.2) + vec2f(.85*t,-1.9*t));
    return .045*primary + .009*fine;
}
fn sky(d: vec3f, t: f32) -> vec3f {
    let up = max(d.y, 0.0);
    var air = mix(vec3f(.81,.83,.79), vec3f(.31,.51,.67), smoothstep(0.0,.68,up));
    let cloud = d.xz/max(.073, up + .068);
    let deck = terrain(cloud*vec2f(.59,1.6) + vec2f(.016*t,4.0));
    let feather = terrain(cloud*vec2f(1.9,3.1) - 3.0);
    let cover = smoothstep(.36,.64, .83*deck + .17*feather)*smoothstep(.005,.15,up);
    let sunlight = pow(max(0.0, dot(d,sun)), 12.0);
    let cloudColor = mix(vec3f(.62,.68,.69), vec3f(.96,.91,.76), .36 + .57*sunlight);
    air = mix(air, cloudColor, .84*cover);
    let solar = length(d - sun);
    return air + vec3f(.39,.27,.13)*exp(-4.6*solar)
         + vec3f(.91,.80,.54)*(1.0 - smoothstep(.016,.024,solar))*(1.0 - .74*cover);
}
fn ball(ro: vec3f, rd: vec3f, center: vec3f, scale: vec3f) -> f32 {
    let q = (ro - center)/scale;
    let r = rd/scale;
    let a = dot(r,r);
    let b = dot(q,r);
    let c = dot(q,q) - 1.0;
    let h = b*b - a*c;
    return select(200.0, (-b - sqrt(h))/a, h > 0.0);
}
fn shadeBuoy(pos: vec3f, center: vec3f, size: vec3f, paint: vec3f) -> vec3f {
    let n = normalize((pos - center)/(size*size));
    return paint*(.52 + .49*max(0.0, dot(n,sun)))
         + vec3f(.88,.83,.70)*.15*pow(max(n.z*-.8 + n.y*.25, 0.0), 15.0);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let t = u.time + 7.38;
    let uv = sceneCoord(frag_coord);
    let ro = vec3f(0.0, 1.71 + .075*sin(.7*t), -1.3);
    let rd = normalize(vec3f(uv.x, uv.y - .31, 1.78));
    var dist = .05;
    var prev = 0.0;
    var hit = false;
    for (var i: i32 = 0; i < 145; i = i + 1) {
        let q = ro + rd*dist;
        let gap = q.y - elevation(q.xz, t);
        if (gap < .002) { hit = true; break; }
        if (dist > 115.0 || (q.y > 1.13 && rd.y >= 0.0)) { break; }
        prev = dist;
        dist = dist + max(.008, gap/max(.09, .68*length(rd.xz) - rd.y));
    }
    let air = sky(rd, t);
    var col = air;
    if (hit) {
        for (var j: i32 = 0; j < 6; j = j + 1) {
            let m = .5*(prev + dist);
            let q = ro + m*rd;
            if (q.y > elevation(q.xz, t)) { prev = m; } else { dist = m; }
        }
        let pos = ro + rd*dist;
        let p = pos.xz;
        let px = max(.008, dist/min(u.res.x, u.res.y));
        let e = vec2f(px, 0.0);
        let slope = vec2f(elevation(p + e, t) - elevation(p - e, t),
                          elevation(p + e.yx, t) - elevation(p - e.yx, t))/(2.0*px);
        let rough = vec2f(smallWaves(p + e, t) - smallWaves(p - e, t),
                          smallWaves(p + e.yx, t) - smallWaves(p - e.yx, t))/(2.0*px);
        let n = normalize(vec3f(-slope.x, 1.0, -slope.y)
                        + vec3f(-rough.x, 0.0, -rough.y)*exp(-.023*dist));
        let refl = reflect(rd, n);
        let fres = .033 + .87*pow(1.0 - clamp(dot(n,-rd),0.0,1.0), 4.0);
        let crest = smoothstep(-.65,.75, pos.y);
        let body = mix(vec3f(.027,.124,.17), vec3f(.066,.30,.32), crest);
        col = mix(body, sky(normalize(vec3f(refl.x, abs(refl.y), refl.z)), t), fres);
        col = col + vec3f(1.0,.87,.60)*pow(max(dot(refl,sun),0.0), 180.0)*exp(-.035*dist);
        col = mix(col, air, .75*smoothstep(32.0,108.0,dist));
    } else {
        dist = 200.0;
    }
    let mooring = vec2f(-2.33 + .16*cos(.9*t), 10.95 + .18*sin(.8*t));
    let heave = elevation(mooring, t);
    let center = vec3f(mooring.x, heave + .025, mooring.y);
    let baseSize = vec3f(.42,.34,.42);
    let hull = ball(ro, rd, center, baseSize);
    if (hull < dist) {
        let pos = ro + rd*hull;
        let paint = mix(vec3f(.40,.13,.055), vec3f(.88,.29,.075), smoothstep(.02,.12, pos.y - heave));
        col = shadeBuoy(pos, center, baseSize, paint);
        dist = hull;
    }
    let spar = center + vec3f(.04*sin(t), .55, 0.0);
    let sparSize = vec3f(.075,.59,.075);
    let mast = ball(ro, rd, spar, sparSize);
    if (mast < dist) {
        dist = mast;
        let pos = ro + rd*mast;
        let band = smoothstep(.62,.64, pos.y - heave)*(1.0 - smoothstep(.79,.81, pos.y - heave));
        col = shadeBuoy(pos, spar, sparSize, mix(vec3f(.93,.34,.065), vec3f(.98,.92,.72), band));
    }
    let lantern = spar + vec3f(0.0,.59,0.0);
    let capSize = vec3f(.105,.105,.105);
    let cap = ball(ro, rd, lantern, capSize);
    if (cap < dist) {
        let pos = ro + rd*cap;
        let paint = select(vec3f(.85,.72,.42), vec3f(.41,.15,.066), pos.y > lantern.y + .034);
        col = shadeBuoy(pos, lantern, capSize, paint);
    }
    return finish(col);
}
