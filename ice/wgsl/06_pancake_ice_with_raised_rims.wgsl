// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-ice-lib-06-pancake-ice-with-raised-rims
// Pancake ice under a low polar sun. Rafted floes ride above a grease-ice matrix.
// Ported from ice/lib/06_pancake_ice_with_raised_rims.glsl.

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
    var q: vec3f = fract(p.xyx * vec3f(.1031,.11369,.13787));
    q = q + vec3f(dot(q, q.yzx + 19.19));
    return fract((q.x + q.y) * q.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2f(1.0,0.0)), f.x),
               mix(hash(i + vec2f(0.0,1.0)), hash(i + 1.0), f.x), f.y);
}
fn fbm(p_in: vec2f) -> f32 {
    let twist = mat2x2f(1.68,1.20,-1.20,1.68);
    var p = p_in;
    var sum = 0.0;
    var amplitude = .53;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        sum = sum + amplitude * noise2(p);
        p = twist * p + vec2f(3.2,7.1);
        amplitude = amplitude * .5;
    }
    return sum;
}
fn sq(x: f32) -> f32 { return x*x; }
fn rotate2(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}

struct Floe { h: f32, salt: f32, rim: f32, surface: f32, shadow: f32 };
fn deposit(hit: Floe, radius: f32, d: vec2f, seed: f32, jag: f32, slush: f32) -> Floe {
    var out = hit;
    let shape = length(d) + .06*radius*sin(3.0*atan2(d.y,d.x) + seed*8.0)
              + (.15*jag - .072)*radius;
    let margin = radius - shape;
    let ridgeWidth = radius*(.061 + .075*seed)*(.83 + .41*slush);
    var ridge = exp(-sq((margin - .86*ridgeWidth)/ridgeWidth));
    ridge = ridge*(.56 + .44*smoothstep(.28,.65, slush + .16*sin(7.4*d.x + seed*13.0)));
    let lift = .034 + .065*seed;
    let fractured = smoothstep(.06,.84, slush + .24*sin(15.0*d.x + seed));
    let top = lift + (.057 + .065*fractured)*ridge + .016*slush + .011*d.x;
    // An inclined perimeter exposes the darker saturated edge at the waterline.
    let wall = smoothstep(-.014,.017,margin);
    let h = top*wall;
    let contact = exp(-sq((margin + .034)/.047));
    out.shadow = max(out.shadow, contact);
    if (h > .001 && (out.h < .001 || seed > out.salt)) {
        out = Floe(h, seed, ridge, smoothstep(.005,.031,margin), out.shadow);
    }
    return out;
}
fn field(p: vec2f) -> Floe {
    var h = Floe(0.0, 0.0, 0.0, 0.0, 0.0);
    let jag = fbm(p*11.0);
    let slush = fbm(p*14.0);
    for (var level: i32 = 0; level < 2; level = level + 1) {
        let spacing = select(.40, 1.12, level == 0);
        let grid = p/spacing + f32(level)*3.4;
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let id = floor(grid) + vec2f(f32(i), f32(j));
                let s = hash(id + 5.2);
                if (level == 1 && s < .58) { continue; }
                let center = id + .5 + .76*(vec2f(hash(id+2.8),hash(id+4.1))-.5);
                var d = (grid-center)*spacing;
                d = rotate2(s*6.28)*d;
                d.y = d.y*(.90 + .27*hash(id+7.3));
                let r = spacing*(.28 + .40*s);
                h = deposit(h, r, d, select(.24*s, s, level == 0), jag, slush);
            }
        }
    }
    return h;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = sceneCoord(frag_coord);
    let rd = normalize(vec3f(uv.x*.77, 1.0, -.73 + uv.y*.38));
    let ro = vec3f(.31, -2.05, 1.32);
    var p = (ro - rd*ro.z/rd.z).xy;
    let base = field(p);
    // The exposed near sidewall connects the top surface to its waterline.
    p = p + rd.xy/rd.z*.012;
    let f = field(p);
    let dx = dpdx(p);
    // WGSL dpdy is framebuffer-down; GLSL dFdy is window-up (our y is flipped).
    let dy = -dpdy(p);
    let det = dx.x*dy.y - dx.y*dy.x;
    let grad = (dpdx(f.h)*vec2f(dy.y,-dy.x) + (-dpdy(f.h))*vec2f(-dx.y,dx.x))
             / max(.000001, det);
    let n = normalize(vec3f(-clamp(grad, vec2f(-4.0), vec2f(4.0))*.66, 1.0));
    let light = normalize(vec3f(-.75,.43,.55));
    let direct = max(dot(n,light), 0.0);
    let snow = fbm(p*11.0 + f.salt);
    let grit = noise2(p*123.0);
    let centerIce = mix(vec3f(.40,.49,.50), vec3f(.77,.80,.77), .26 + .53*snow + .21*f.salt);
    let ridgeIce = mix(vec3f(.63,.70,.69), vec3f(.96,.95,.86), .35 + .6*snow);
    var ice = mix(centerIce, ridgeIce, f.rim)*(.68 + .48*direct);
    ice = ice*(.93 + .095*grit);
    ice = mix(vec3f(.23,.34,.37), ice, f.surface);
    let w = vec2f(7.0*p.x + 3.0*p.y, 24.0*p.y);
    let chop = fbm(w);
    let frazil = smoothstep(.49,.68, fbm(p*vec2f(3.5,8.5)) + .07*chop);
    var water = mix(vec3f(.092,.169,.204), vec3f(.46,.55,.56), .57*chop + .31*frazil);
    water = water + vec3f(.20,.18,.13)*smoothstep(.63,.80,chop)*smoothstep(.0,2.7,p.y);
    water = water*(1.0 - .23*base.shadow);
    water = mix(water, vec3f(.37,.48,.49)*(.83 + .18*snow), smoothstep(.003,.04,base.h));
    let c = mix(water, ice, smoothstep(.003,.032,f.h));
    return finish(c);
}
