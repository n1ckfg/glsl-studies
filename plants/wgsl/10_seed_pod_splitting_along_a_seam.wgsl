// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-10-seed-pod-splitting-along-a-seam
// Splitting speckled bean pod, with an attached row of seeds.
// Ported from plants/lib/10_seed_pod_splitting_along_a_seam.glsl.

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

const key: vec3f = vec3f(-.44,.68,.58);
fn bow(t: f32) -> f32 { return .13*sin(3.14159*t) - .12*t + .04*sin(6.0*t); }
fn valve(col_in: vec3f, q: vec2f, front: f32) -> vec3f {
    let t = sat((q.x + .94)/1.85);
    let tip = sin(3.14159*t);
    let gape = pow(max(tip,0.0), 1.3)*(.13 + .10*t);
    let twist = sin(4.6*t + .40);
    let center = bow(t) + mix(gape, -gape*.81, front);
    let halfWidth = pow(max(tip,0.0), .65)*mix(.10 + .052*twist, .095 - .047*twist, front);
    let v = (q.y - center)/max(.002, halfWidth);
    let d = max(abs(q.y - center) - halfWidth, max(-.94 - q.x, q.x - .91));
    let pulp = .57 + .25*fbm(vec2f(t*7.0, v*4.0)) + .18*noise2(vec2f(t*97.0, v*9.0));
    let rib = fbm(vec2f(t*9.0, v*11.0 + .9*sin(6.0*t)));
    let filaments = fbm(vec2f(t*17.0, v*47.0 + 3.0*t));
    let h = halfWidth*(.39*v*v - .17*v) + .0009*rib;
    let n = bump(h);
    let outer = smoothstep(-.28,.46, front*(.50 - twist) + .38*v);
    var hull = mix(vec3f(.91,.78,.51), vec3f(.52,.35,.155), outer);
    hull = hull*pulp*(.70 + .40*max(dot(n,key),0.0) + .14*filaments);
    hull = hull + vec3f(.22,.16,.085)*exp(-35.0*abs(abs(v) - .88));
    hull = hull*(1.0 - .27*exp(-18.0*abs(abs(v) - .69)));
    return mix(col_in, hull, cover(d));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    var q = turn(-.46)*p;
    q = vec2f(q.x*.94, q.y);
    var col = mix(vec3f(.125,.155,.143), vec3f(.36,.37,.28), .47 + .34*fbm(p*2.5) - .17*dot(p,p));
    let t = sat((q.x + .94)/1.85);
    let footprint = vec2f((q.x - .03)/1.02, (q.y - bow(t) + .105)/.23);
    let shadow = dot(footprint, footprint);
    col = col*(1.0 - .49*exp(-1.3*shadow));
    // The back valve recedes behind the exposed funicles; the near valve
    // passes in front of the beans and narrows as the shell turns edge-on.
    col = valve(col, q, 0.0);
    for (var j: i32 = 0; j < 6; j = j + 1) {
        let id = f32(j);
        let x = -.64 + .243*id;
        let u_ = (x + .94)/1.85;
        let center = vec2f(x, bow(u_) + .012*cos(id*2.1));
        let tether = segment(q, center + vec2f(-.011,-.036),
            vec2f(x + .036, bow(u_) - .10*pow(max(sin(3.14159*u_),0.0), 1.3)));
        col = mix(col, vec3f(.62,.48,.28), cover(tether - .005));
        var e = turn(.32 - .13*sin(id*2.0))*(q - center)/vec2f(.130,.094);
        e = vec2f(e.x, e.y + .33*exp(-4.6*e.x*e.x));
        let r = dot(e,e);
        let z = sqrt(max(.0001, 1.0 - r));
        let n = normalize(vec3f(turn(.46)*e, z));
        let fleck = fbm(vec2f(e.x*4.0, e.y*8.0) + id*5.0);
        var coat = mix(vec3f(.85,.65,.43), vec3f(.38,.105,.105), smoothstep(.55,.72,fleck));
        coat = coat*(.43 + .65*max(dot(n,key),0.0));
        coat = coat*(.80 + .20*smoothstep(-.79,.25,e.y));
        coat = coat + vec3f(.065,.040,.025)*pow(max(n.z,0.0), 3.0);
        let scar = length((e - vec2f(-.10,-.55))*vec2f(1.7,6.0));
        coat = mix(coat, vec3f(.86,.69,.46), .86*(1.0 - smoothstep(.72,1.05,scar)));
        coat = coat + .25*pow(max(dot(n, normalize(key + vec3f(0.0,0.0,1.0))),0.0), 21.0);
        let frontEdge = bow(u_) - .81*pow(max(sin(3.14159*u_),0.0), 1.3)*(.13 + .10*u_);
        let lipHeight = pow(max(sin(3.14159*u_),0.0), .65)*(.095 - .047*sin(4.6*u_ + .40));
        coat = coat*(1.0 - .29*exp(-44.0*abs(q.y - frontEdge - lipHeight)));
        col = mix(col, coat, cover(r - 1.0));
    }
    col = valve(col, q, 1.0);
    return finish(col);
}
