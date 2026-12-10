// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-14-rose-petals
// Oblique garden rose. Overlapping thin petal cups with turned margins.
// Ported from plants/lib/14_rose_petals.glsl.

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
fn turn(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }

struct Surface { d: f32, height: f32, tip: f32, width: f32, uv: vec2f };
fn surface(p: vec2f, i: f32) -> Surface {
    let seed = hash(vec2f(i,5.0));
    let a = i*2.40 + .32*sin(1.65*i);
    let size = .85*exp(-.077*i)*(1.0 + .11*sin(1.84*i));
    let lift = .18*(1.0 - size/.85);
    var q = turn(-a)*vec2f(p.x + .30*lift, (p.y - lift)/.88)/size;
    // Broad petals narrow into a claw at the base. A variable curl folds
    // the free margin back and produces a visible underside on the lip.
    let x = q.y + .12*q.x*q.x*(.4 + seed);
    let y = q.x + .10*sin(3.8*x + i) + .11*x*x;
    let breadth = .68 + .17*clamp(y,-.4,1.0) + .06*cos(3.0*i);
    let e = vec2f(x/breadth, (y - .40)/(.57 + .035*sin(2.0*i)));
    let angle = atan2(e.y, e.x + .00001);
    let cusp = .055*exp(-4.0*abs(e.x - .28*sin(i)))*smoothstep(.36,.9,e.y);
    let contour = length(e) - 1.0 - cusp + .059*cos(3.0*angle + i) + .025*sin(5.0*angle + 1.7*i);
    let tip = smoothstep(-.12,.84,e.y);
    let width = .06 + .13*smoothstep(-.57,.91, sin(angle + .75*i));
    let v = -contour/width;
    let roll = exp(-2.2*(v - .65)*(v - .65))*tip;
    let z = size*(.13*y + .19*x*x - .095*cos(3.0*x + i)*y + .040*roll);
    return Surface(contour, z, tip, width, e);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord) - vec2f(.01,-.045);
    var col = mix(vec3f(.083,.125,.107), vec3f(.254,.265,.174), .66*fbm(p*2.0) + .12);
    for (var j: i32 = 0; j < 34; j = j + 1) {
        let i = f32(j);
        let seed = hash(vec2f(i,5.0));
        let s = surface(p, i);
        // Symmetric samples avoid the paired-pixel steps of quad derivatives
        // along the tightly recurved edges of the inner petals.
        let dx = max(pixel()*.62, .0008);
        let offset = vec2f(dx,0.0);
        let gradient = vec2f(surface(p + offset, i).height - surface(p - offset, i).height,
                             surface(p + offset.yx, i).height - surface(p - offset.yx, i).height);
        let n = normalize(vec3f(-gradient, 2.0*dx));
        let aa = clamp(.70*fwidth(s.d), .0001, .14);
        let illuminated = max(dot(n, normalize(vec3f(-.60,.66,.44))), 0.0);
        let under = exp(-11.0*abs(s.d + s.width*1.48))*s.tip;
        let lobe = .45 + .46*sat(.62*s.uv.y + .43);
        let velvet = .48 + .51*illuminated;
        let branching = s.uv.x/(.92 + .22*clamp(s.uv.y,-1.0,1.0));
        let veins = fbm(vec2f(39.0*branching, 5.0*s.uv.y) + i);
        let pigment = mix(vec3f(.43,.030,.084), vec3f(.98,.42,.44),
                     sat(.13 + .43*lobe + .21*seed + .17*veins + .13*illuminated));
        var flesh = pigment*velvet*(.76 + .26*lobe - .28*under);
        let rolled = exp(-13.0*abs(s.d + s.width*.61))*s.tip;
        flesh = flesh + vec3f(.19,.12,.095)*rolled*(.45 + .55*illuminated);
        flesh = flesh + vec3f(.085,.055,.052)*pow(1.0 - max(n.z,0.0), 2.0);
        // A narrow contact shadow follows the next petal's silhouette.
        let foot = s.d + .019 - .027*s.uv.x + .015*s.uv.y;
        let shadow = exp(-max(0.0, foot)*15.0)*(.37 + .22*seed);
        col = col*(1.0 - shadow*(1.0 - smoothstep(0.0,.24,s.d)));
        col = mix(col, flesh, 1.0 - smoothstep(-aa, aa, s.d));
    }
    return finish(col);
}
