// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-11-draining-vortex-funnel
// Side view through a draining tank. An air core narrows into the outlet.
// Ported from liquids/lib/11_draining_vortex_funnel.glsl.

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

fn studio(d: vec3f) -> vec3f {
    let c = mix(vec3f(.055,.093,.102), vec3f(.48,.61,.62), smoothstep(-.76,.87,d.y));
    let panel = smoothstep(-.8,-.76,d.x)*(1.0 - smoothstep(-.33,-.28,d.x))
              * smoothstep(-.1,-.04,d.y)*(1.0 - smoothstep(.88,.93,d.y));
    let strip = exp(-20.0*abs(d.x - .68 - .13*d.y))*smoothstep(-.55,.20,d.y);
    return c + vec3f(1.0,.94,.79)*panel + vec3f(.65,.81,.91)*strip;
}

const waterline: f32 = .47;
fn center(y: f32, t: f32) -> f32 {
    return .026*sin(3.4*y + .86*t) + .034*sin(1.72*t + 2.8*y)*smoothstep(0.0,1.0, waterline - y);
}
fn surface(p: vec2f, t: f32) -> f32 {
    let r = length(p);
    let depression = pow(.123/(r + .098), 2.0);
    let a = atan2(p.y, p.x + .00001);
    return waterline - depression + .010*sin(3.0*a + 13.0*r - 1.8*t)*exp(-1.9*r)
         + .003*sin(16.0*p.x - 10.0*p.y - t);
}
fn field(p: vec3f, t: f32) -> f32 {
    return p.y - surface(vec2f(p.x - center(p.y,t), p.z), t);
}
fn back(p: vec2f) -> vec3f {
    let window = exp(-3.8*abs(p.x + .40 - .11*p.y));
    let second = exp(-5.4*abs(p.x - .88 + .20*p.y));
    let frameLight = exp(-16.0*abs(p.x + .68 + .08*p.y));
    return mix(vec3f(.22,.30,.31), vec3f(.87,.82,.65), .40 + .34*window + .16*second + .07*p.y)
         + vec3f(.15,.16,.14)*frameLight;
}
fn tank(p: vec2f, t: f32) -> vec3f {
    let depth = waterline - p.y;
    let q = p + vec2f(.018*sin(5.0*p.y + t), .012*sin(4.0*p.x - .6*t));
    var water = back(q)*exp(-vec3f(.39,.15,.075)*clamp(depth + .36, 0.0, 2.0));
    water = water + vec3f(.012,.057,.060);
    // An etched column of graduations on the far wall supplies scale through the core.
    let ruled = abs(fract((q.y + .038)*12.0) - .5);
    let tick = (1.0 - smoothstep(.013,.033,ruled))*smoothstep(-.94,-.93,q.x)
             * (1.0 - smoothstep(-.88,-.87,q.x));
    water = water*(1.0 - .48*tick);
    let floorY = -.75 + .033*p.x;
    let bottom = (1.0 - smoothstep(floorY - .025, floorY + .025, p.y));
    let metal = .50 + .13*noise2(vec2f(14.0*p.x, 165.0*p.y)) + .15*exp(-8.0*abs(p.x + .33));
    let hole = length(vec2f((p.x - center(-.74,t))/.14, (p.y - floorY)/.027));
    let floorCol = mix(vec3f(.70,.76,.70)*metal, vec3f(.066,.096,.09), 1.0 - smoothstep(.68,1.0,hole));
    water = mix(water, floorCol, bottom);
    water = mix(water, vec3f(.20,.29,.27), .5*(1.0 - smoothstep(.002,.015,abs(p.y - floorY))));
    return water;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let t = u.time + 6.48;
    let worldY = p.y;
    let viewSlope = .20;
    // Ray from the rear of the lens into the tank, sampled along the viewing axis.
    // For each sample the rotational free surface partitions air from water.
    var entry = 10.0;
    var exitPoint = 10.0;
    var previous = false;
    for (var i: i32 = 0; i <= 98; i = i + 1) {
        let z = 1.22 - .025*f32(i);
        let pos = vec3f(p.x, worldY + viewSlope*z, z);
        let air = field(pos,t) > 0.0;
        if (i > 0 && air != previous) {
            var left = z;
            var right = z + .025;
            for (var j: i32 = 0; j < 6; j = j + 1) {
                let m = .5*(left + right);
                let mid = field(vec3f(p.x, worldY + viewSlope*m, m), t) > 0.0;
                if (mid == air) { left = m; } else { right = m; }
            }
            let crossing = .5*(left + right);
            if (entry > 5.0) { entry = crossing; } else { exitPoint = crossing; }
            // For a ray descending from above, the first crossing can be the
            // nearly flat surface in front of the funnel. Prefer its curved wall.
            if (exitPoint < 5.0 && abs(crossing) < .68) { break; }
        }
        previous = air;
    }
    let frontLine = waterline - .21 + .007*sin(5.0*p.x + .58*t);
    let backLine = waterline + .22 + .005*sin(7.0*p.x - .64*t);
    var col = mix(tank(p,t), back(p), smoothstep(backLine - .004, backLine + .004, p.y));
    if (p.y > frontLine && p.y < backLine) {
        let zz = clamp((waterline - p.y)/viewSlope, -1.2, 1.2);
        let rr = length(vec2f(p.x, zz));
        let ripple = sin(26.0*rr + 1.5*sin(2.2*p.x) - 1.6*t);
        col = mix(col, vec3f(.65,.74,.70), .18 + .095*ripple*exp(-.9*rr));
    }
    if (entry < 5.0 && p.y > -.76) {
        var z = entry;
        if (exitPoint < 5.0 && abs(entry) > .49) { z = exitPoint; }
        let point = vec3f(p.x, worldY + viewSlope*z, z);
        let ray = normalize(vec3f(0.0,-.20,-1.0));
        let e = vec2f(.002, 0.0);
        var n = normalize(vec3f(field(point + e.xyy, t) - field(point - e.xyy, t),
                                field(point + e.yxy, t) - field(point - e.yxy, t),
                                field(point + e.yyx, t) - field(point - e.yyx, t)));
        if (dot(n,ray) > 0.0) { n = -n; }
        let refl = reflect(ray,n);
        let fres = .04 + .85*pow(1.0 - abs(dot(n,-ray)), 3.0);
        let xz = vec2f(point.x - center(point.y,t), z);
        let depth = clamp(waterline - point.y, 0.0, 1.25);
        let lens = tank(p + .32*n.xy, t);
        var core = mix(lens*vec3f(.81,.92,.95), studio(refl), .18 + .64*fres);
        let strip = exp(-10.0*abs(refl.x - .52*refl.y + .37));
        core = core + vec3f(.34,.38,.34)*strip;
        let angle = atan2(xz.y, xz.x + .00001);
        let dyePhase = angle + 5.0*log(depth + .046) - 1.06*t;
        let ribbon = .5 + .5*cos(dyePhase);
        let dye = smoothstep(.962,.989,ribbon)*smoothstep(.02,.15,depth);
        core = mix(core, vec3f(.56,.17,.075), .65*dye);
        let surfaceWeight = .32 + .68*smoothstep(.009,.065,depth);
        col = mix(col, core, surfaceWeight*smoothstep(-.76,-.73,point.y));
    }
    col = col + vec3f(.16,.20,.16)*exp(-abs(p.y - frontLine)/.006);
    return finish(col);
}
