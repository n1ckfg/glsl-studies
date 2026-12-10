// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-07-kelvin-ship-wake-behind-a-moving-point
// An aerial tracking view of a pilot launch and its deep-water Kelvin wake.
// Ported from liquids/lib/07_kelvin_ship_wake_behind_a_moving_point.glsl.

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

fn sea(q: vec2f, t: f32) -> f32 {
    let world = q + vec2f(0.0,.42*t);
    var windCoord = world*vec2f(6.0,15.0) + vec2f(-.48*t,.66*t);
    windCoord = windCoord + 1.8*vec2f(terrain(world*3.0), terrain(world*3.0 + 9.0));
    let wind = .009*terrain(windCoord) + .0035*noise2(windCoord*2.13 + 13.0);
    let aft = max(-q.y, .01);
    let ratio = abs(q.x)/aft;
    let root = sqrt(max(0.0, 1.0 - 8.0*ratio*ratio));
    let k1 = 2.0*ratio/(1.0 + root);
    let k2 = min(4.0, (1.0 + root)/max(.006, 4.0*ratio));
    let pa = 33.0*sqrt(1.0 + k1*k1)*(aft - abs(q.x)*k1);
    let modulation = terrain(7.0*world + vec2f(.12*t,0.0));
    let pb = 33.0*sqrt(1.0 + k2*k2)*(aft - abs(q.x)*k2) + .48*(modulation - .5);
    let px = 2.0/min(u.res.x, u.res.y);
    let filterB = exp(-.12*pow(33.0*px*(1.0 + k2*k2), 2.0));
    let fan = smoothstep(.04,.24,aft)*(1.0 - smoothstep(.32,.38,ratio))/(1.0 + .40*aft);
    return wind + fan*(.012*sin(pa) + .008*sin(pb)*(.61 + .66*modulation)*smoothstep(.08,.31,ratio)*filterB);
}
fn rectangle(p: vec2f, halfSize: vec2f, corner: f32) -> f32 {
    let d = abs(p) - halfSize + corner;
    return length(max(d, vec2f(0.0))) + min(max(d.x,d.y), 0.0) - corner;
}
fn vessel(q: vec2f, ocean: vec3f, aa: f32) -> vec3f {
    let p = q/vec2f(.078,.222);
    let beam = mix(.78, 1.0, smoothstep(-1.0,-.48,p.y))
             * sqrt(max(0.0, 1.0 - pow(clamp((p.y + .06)/1.06,0.0,1.0), 1.5)));
    let hull = max(abs(p.x) - beam, max(-p.y - .88, p.y - 1.0));
    let edge = aa/.078;
    var deck = mix(vec3f(.85,.80,.64), vec3f(.49,.37,.22), .15 + .15*noise2(q*170.0));
    deck = mix(deck, vec3f(.083,.18,.19), 1.0 - smoothstep(.035,.09, -hull));
    deck = mix(deck, vec3f(.92,.91,.80), 1.0 - smoothstep(.015,.055, abs(hull + .13)));
    let cabin = rectangle(p - vec2f(0.0,-.03), vec2f(.65,.40), .09);
    deck = mix(deck, vec3f(.14,.23,.26), 1.0 - smoothstep(-edge*.4, edge*.4, cabin));
    let roof = rectangle(p - vec2f(0.0,-.11), vec2f(.53,.25), .06);
    deck = mix(deck, vec3f(.86,.45,.19), 1.0 - smoothstep(-edge*.4, edge*.4, roof));
    let stripe = abs(p.x + .15) - .06;
    deck = mix(deck, vec3f(.94,.81,.51), .55*(1.0 - smoothstep(-edge,edge,stripe))*(1.0 - smoothstep(-edge,edge,roof)));
    let hatch = length((p - vec2f(0.0,.53))/vec2f(.25,.093));
    deck = mix(deck, vec3f(.21,.29,.28), 1.0 - smoothstep(.8,1.0,hatch));
    let engine = rectangle(p - vec2f(0.0,-.84), vec2f(.22,.12), .08);
    deck = mix(deck, vec3f(.13,.17,.18), 1.0 - smoothstep(-edge,edge,engine));
    return mix(ocean, deck, 1.0 - smoothstep(-edge,edge,hull));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = sceneCoord(frag_coord);
    let t = u.time + 3.18;
    let q = mat2x2f(.88,.475,-.475,.88)*(uv - vec2f(.27, .56 + .055*sin(.71*t)));
    let aa = 2.0/min(u.res.x, u.res.y);
    let e = vec2f(max(.002, aa*.63), 0.0);
    let g = vec2f(sea(q + e, t) - sea(q - e, t), sea(q + e.yx, t) - sea(q - e.yx, t))/(2.0*e.x);
    let n = normalize(vec3f(-g, 1.0));
    let refl = reflect(normalize(vec3f(-.08,.20,-.98)), n);
    let moving = q + vec2f(0.0,.42*t);
    let shoal = terrain(moving*vec2f(1.8,2.6));
    var col = mix(vec3f(.046,.19,.21), vec3f(.17,.42,.39), shoal);
    let sky = smoothstep(-.72,.83, refl.y + .48*refl.x);
    col = col + vec3f(.11,.18,.20)*sky;
    col = col + vec3f(.43,.46,.40)*pow(max(dot(refl, normalize(vec3f(-.49,.53,.69))),0.0), 26.0);
    let aft = max(0.0, -q.y - .15);
    let churnWidth = .025 + .078*sqrt(aft);
    let swirl = q.x + .034*sqrt(aft)*sin(12.0*aft - 2.8*t);
    let stirred = exp(-swirl*swirl/(churnWidth*churnWidth))*exp(-1.3*aft)*smoothstep(0.0,.065,aft);
    let f = vec2f(q.x*48.0, aft*24.0 - 4.0*t);
    let turbulent = terrain(f + 2.2*vec2f(noise2(f*.28), noise2(f*.24 + 3.0)));
    let bow = exp(-abs(abs(q.x) - (.055 + .26*max(0.0, .10 - q.y)))/(.008 + .006*aft))
            * smoothstep(-.70,-.13,q.y)*(1.0 - smoothstep(.04,.15,q.y));
    let foam = stirred*smoothstep(.25,.66,turbulent) + bow*(.30 + .62*turbulent);
    col = mix(col, vec3f(.83,.91,.84), clamp(foam*1.30, 0.0,.97));
    return finish(vessel(q, col, aa));
}
