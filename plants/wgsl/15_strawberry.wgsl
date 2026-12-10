// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-15-strawberry
// Ripe strawberry. Receptacle and individual achene sockets have separate normals.
// Ported from plants/lib/15_strawberry.glsl.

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

fn pixel() -> f32 { return 2.0 / min(u.res.x, u.res.y); }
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
    return .56*noise2(p) + .28*noise2(p*2.07 + 11.0) + .16*noise2(p*4.13 - 5.0);
}
fn cover(d: f32) -> f32 {
    let aa = max(.00001, min(fwidth(d), .2))*.65;
    return 1.0 - smoothstep(-aa, aa, d);
}
fn turn(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }
fn bump(height: f32) -> vec3f {
    return normalize(vec3f(-dpdx(height)/pixel(), dpdy(height)/pixel(), 1.0));
}
fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let v = b - a;
    return length(p - a - v*clamp(dot(p - a, v)/dot(v,v), 0.0, 1.0));
}
fn modF(x: f32, y: f32) -> f32 { return x - y*floor(x/y); }

fn calyx(col_in: vec3f, p: vec2f, front: f32) -> vec3f {
    var col = col_in;
    for (var j: i32 = 0; j < 8; j = j + 1) {
        let i = f32(j);
        let a = i*2.39996 + .18*sin(i);
        let ray = vec2f(.39*cos(a), .17*sin(a) - .048);
        if ((ray.y < -.055) != (front > .5)) { continue; }
        let q = p - vec2f(-.006,.55);
        let t = sat(dot(q,ray)/dot(ray,ray));
        let s = (q.x*ray.y - q.y*ray.x)/length(ray) + (.045 + .016*sin(i))*sin(3.14*t);
        let w = (.057 + .015*cos(i))*pow(max(0.0, sin(3.14159*t)), .82);
        let d = max(abs(s) - w, max(-dot(q,ray), dot(q - ray, ray)));
        let fold = s/max(w,.002);
        let venation = exp(-170.0*abs(s)) + .25*pow(.5 + .5*cos(62.0*t + 9.0*abs(fold)), 7.0);
        let leaf = mix(vec3f(.14,.235,.059), vec3f(.37,.455,.12), .47 + .25*sin(a) + .18*fold);
        col = mix(col, leaf + vec3f(.10,.091,.027)*venation, cover(d));
    }
    return col;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    var q = turn(-.24)*(p - vec2f(0.0,-.025));
    let y = (q.y + .045)/.75;
    let t = sat(.5 + .5*y);
    // Broad twin shoulders taper to a blunt asymmetric apex.
    let width = .42 + .26*t + .075*sin(3.14159*t) + .031*y;
    let x = (q.x - .032*(1.0 - t)*(1.0 - t))/width;
    let topIndent = .055*exp(-11.0*x*x)*smoothstep(.58,.96,y);
    let e = vec2f(x, y + topIndent);
    let r2 = dot(e,e);
    let z = sqrt(max(.0001, 1.0 - r2));
    var bg = mix(vec3f(.19,.145,.140), vec3f(.39,.305,.25), .54 + .2*fbm(p*5.0) - .09*dot(p,p));
    let shadow = (q - vec2f(.09,-.25))*vec2f(1.58,1.15);
    bg = bg*(1.0 - .5*exp(-2.7*dot(shadow,shadow)));
    var col = bg;
    let lat = asin(clamp(e.y,-1.0,1.0));
    let lon = atan2(e.x, z);
    // Tangent-space depressions narrow around the flanks. Search adjacent
    // bands so each tilted pit can cross the nominal latitude boundary.
    let row = round(lat*5.25);
    var best = 99.0;
    var chosen = 0.0;
    var cell = vec2f(0.0);
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        let band = row + f32(j);
        let count = max(5.0, round(26.0*cos(band/5.25)*(.92 + .13*sin(band/5.25))));
        let phase = lon*count/6.2831853 + .5*modF(band,2.0) + .13*sin(1.8*band);
        let id = round(phase);
        let seed = hash(vec2f(id, band));
        var v = vec2f(phase - id + .13*(seed - .5), lat*5.25 - band + .18*(hash(vec2f(id, band + 20.0)) - .5));
        v = turn(.23*(seed - .5))*v/vec2f(.25,.34);
        let d = dot(v,v);
        if (d < best) {
            best = d;
            cell = v;
            chosen = seed;
        }
    }
    let radius = sqrt(best);
    let pore = .00085*fbm(q*180.0);
    let pocket = -.012*exp(-1.9*best) + .005*exp(-15.0*pow(abs(radius - .85), 2.0));
    let height = .54*z + pocket + pore;
    let n = bump(height);
    let L = normalize(vec3f(-.52,.61,.60));
    let H = normalize(L + vec3f(0.0,0.0,1.0));
    let lit = max(dot(n,L), 0.0);
    let gloss = pow(max(dot(n,H), 0.0), 24.0);
    let speckle = fbm(q*29.0);
    var skin = mix(vec3f(.60,.019,.028), vec3f(.93,.13,.074), .26 + .45*speckle + .20*t);
    skin = skin*(.45 + .66*lit);
    skin = skin + vec3f(.28,.18,.13)*gloss;
    let reflected = reflect(vec3f(0.0,0.0,-1.0), n);
    let panel = (reflected.xy - vec2f(-.53,.58))*vec2f(1.8,3.3);
    let softbox = exp(-13.0*dot(panel,panel));
    skin = skin + vec3f(.31,.24,.19)*softbox*(.50 + .50*speckle);
    skin = skin + vec3f(.14,.025,.015)*pow(1.0 - z, 2.0)*sat(.57 + .38*e.y);
    // Each achene sits below the rim yet has its own waxy raised surface.
    let pit = (cell - vec2f(.015,-.06))/vec2f(.38,.54);
    let rr = dot(pit,pit);
    let kernelDome = sqrt(max(.001, 1.0 - rr));
    let sn = normalize(.70*n + vec3f(.55*turn(.24)*pit, .42*kernelDome));
    var kernel = mix(vec3f(.64,.37,.095), vec3f(.97,.74,.35), chosen);
    kernel = kernel*(.55 + .45*max(0.0, dot(sn,L)));
    kernel = kernel + vec3f(.21,.16,.08)*pow(max(dot(sn,H), 0.0), 19.0);
    skin = mix(skin, kernel, cover(rr - 1.0));
    col = mix(col, skin, cover(r2 - 1.0));
    col = calyx(col, q, 0.0);
    col = calyx(col, q, 1.0);
    var stem = segment(q, vec2f(-.008,.551), vec2f(.088,.79));
    stem = stem + .005*smoothstep(.54,.80,q.y);
    col = mix(col, vec3f(.29,.34,.11)*(.85 + .23*noise2(q*82.0)), cover(stem - .020));
    return finish(col);
}
