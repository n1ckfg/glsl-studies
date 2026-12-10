// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-05-pinned-drop-slipping-down-a-surface
// Rain held on a waxy leaf; the rear contact releases as the advancing belly slides.
// Ported from liquids/lib/05_pinned_drop_slipping_down_a_surface.glsl.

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
fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let dd = dot(n, i);
    let k = 1.0 - eta*eta*(1.0 - dd*dd);
    if (k < 0.0) { return vec3f(0.0); }
    return eta*i - (eta*dd + sqrt(k))*n;
}

// Leaf coordinates put the midrib and its arching lateral veins in one surface.
fn leaf(p: vec2f) -> vec3f {
    let q = mat2x2f(.88,-.475,.475,.88)*p;
    let axis = q.x + .09*sin(2.0*q.y) - .15;
    let side = sign(axis);
    let x = abs(axis);
    let lateral = q.y - .58*x - .21*x*x + .018*sin(8.0*q.y + 4.0*x);
    let row = fract(3.85*lateral + .16*sin(1.6*lateral)) - .5;
    let vein = exp(-abs(row)/(.026 + .023*exp(-4.0*x)))*exp(-.65*x);
    let rib = exp(-abs(axis)/.023);
    let sub = abs(fract(15.0*lateral + 1.5*x + .32*terrain(14.0*q)) - .5);
    let cells = .7*terrain(q*17.0) + .3*noise2(q*138.0);
    let ridge = sin(6.283*(row + .5))*.055*exp(-1.8*x);
    var blade = mix(vec3f(.066,.184,.106), vec3f(.29,.43,.17),
                    .22 + .52*cells + .12*sin(2.0*lateral) + .09*side);
    blade = blade + ridge + vec3f(.06,.09,.025)*exp(-sub/.10);
    blade = mix(blade, vec3f(.50,.52,.21), .48*vein + .66*rib);
    return blade*(.83 + .18*exp(-1.8*length(p + vec2f(.39,.47))));
}
// The body advances during the pinned interval. After release its rear follows.
fn dropState(t: f32) -> vec3f {
    let age = fract(t/7.0);
    let belly = .20 - .32*smoothstep(.08,.62,age) - 1.95*smoothstep(.61,.96,age);
    let pin = .54 - 1.98*smoothstep(.65,.94,age);
    let grow = smoothstep(0.0,.15,age);
    return vec3f(belly, mix(belly + .02, pin, grow), grow);
}
fn dropForm(p: vec2f, state: vec3f) -> f32 {
    let center = vec2f(-.09 + .035*(.18 - state.x), state.x);
    let q = p - center;
    let extension = max(.12, state.y - center.y);
    let h = q.y/extension;
    let r = .25*max(.03, state.z);
    if (q.y < 0.0) { return length(q/vec2f(r, r*1.09)) - 1.0; }
    let width = r*sqrt(max(0.0, 1.0 - clamp(h,0.0,1.0)*clamp(h,0.0,1.0)))
              * mix(1.0, .31, smoothstep(.02,1.0,h));
    return max((abs(q.x + .037*sin(PI*clamp(h,0.0,1.0))) - width)/r, (q.y - extension)/r);
}
fn smallDrops(p: vec2f, radius: ptr<function, f32>) -> f32 {
    let cell = floor(p*2.8);
    let q = fract(p*2.8) - .5;
    let c = .62*(vec2f(hash(cell + 9.0), hash(cell + 23.0)) - .5);
    *radius = .012 + .049*pow(hash(cell + 2.0), 2.0);
    return length((q - c)/2.8)/(*radius) - 1.0;
}
fn capHeight(p: vec2f, state: vec3f) -> f32 {
    var r = 0.0;
    let small = smallDrops(p, &r);
    let center = vec2f(-.09 + .035*(.18 - state.x), state.x);
    let q = p - center;
    let bodyRadius = .25*max(.03, state.z);
    var height = 0.0;
    if (q.y > 0.0) {
        let h = clamp(q.y/max(.12, state.y - state.x), 0.0, 1.0);
        let taper = mix(1.0, .31, smoothstep(.02,1.0,h));
        let x = (q.x + .037*sin(PI*h))/(bodyRadius*taper);
        height = (1.0 - h*h - x*x)*taper*taper;
    } else {
        let ell = q/(bodyRadius*vec2f(1.0,1.09));
        height = 1.0 - dot(ell,ell);
    }
    let a = .22*state.z*sqrt(max(0.0, height));
    let b = r*.83*sqrt(max(0.0, 1.0 - pow(clamp(1.0 + small,0.0,1.0), 2.0)));
    return max(a, b*smoothstep(-.13,.04, dropForm(p, state)));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let t = u.time + 3.65;
    let state = dropState(t);
    var radius = 0.0;
    let d = min(dropForm(p, state), smallDrops(p, &radius));
    let e = vec2f(.002, 0.0);
    let h = capHeight(p, state);
    let g = vec2f(capHeight(p + e, state) - capHeight(p - e, state),
                  capHeight(p + e.yx, state) - capHeight(p - e.yx, state))/.004;
    let n = normalize(vec3f(-g, 1.0));
    let ray = refract_(vec3f(0.0,0.0,-1.0), n, 1.0/1.333);
    let refl = reflect(vec3f(0.0,0.0,-1.0), n);
    var substrate = leaf(p);
    let ds = min(dropForm(p - vec2f(.025,-.043), state), smallDrops(p - vec2f(.005,-.008), &radius));
    substrate = substrate*(.69 + .31*smoothstep(-.13,.34,ds));
    let trail = exp(-abs(p.x + .085)/.048)*smoothstep(state.x + .12, state.x + .37, p.y)
              * (1.0 - smoothstep(.53,.72,p.y));
    substrate = mix(substrate, substrate*vec3f(.74,.83,.77), .55*trail);
    var lens = leaf(p + ray.xy*h/max(.22, -ray.z))*vec3f(.89,.98,.93);
    let fres = .04 + .82*pow(1.0 - n.z, 3.0);
    let trees = mix(vec3f(.053,.105,.075), vec3f(.72,.87,.85), smoothstep(.36,.64, terrain(refl.xy*3.8 + 7.0)));
    lens = mix(lens, trees, .09 + fres);
    lens = lens + vec3f(.98,.99,.84)*pow(max(dot(refl, normalize(vec3f(-.42,.57,.71))),0.0), 82.0);
    lens = lens + vec3f(.31,.41,.23)*exp(-abs(d + .16)/.085)*smoothstep(.2,.85, n.x - n.y);
    let aa = max(fwidth(d), .004);
    return finish(mix(substrate, lens, 1.0 - smoothstep(-aa, aa, d)));
}
