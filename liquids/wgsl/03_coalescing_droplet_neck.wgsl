// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-03-coalescing-droplet-neck
// Coalescing sessile droplets on a brushed, ruled copper-alloy surface.
// Ported from liquids/lib/03_coalescing_droplet_neck.glsl.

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

fn hash(v: vec2f) -> f32 {
    var p: vec3f = fract(v.xyx*vec3f(.1031,.1030,.0973));
    p = p + vec3f(dot(p, p.yzx + 33.33));
    return fract((p.x + p.y)*p.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f*f*(3.0 - 2.0*f);
    return mix(mix(hash(i), hash(i + vec2f(1.0,0.0)), f.x),
               mix(hash(i + vec2f(0.0,1.0)), hash(i + 1.0), f.x), f.y);
}
fn fbm(p_in: vec2f) -> f32 {
    let octave = mat2x2f(1.73,1.12,-1.12,1.73);
    var p = p_in;
    var value = 0.0;
    var weight = .53;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        value = value + weight*noise2(p);
        p = octave*p + vec2f(9.4,17.1);
        weight = weight*.50;
    }
    return value;
}
fn gauss(v: f32) -> f32 { return exp(-v*v); }
fn pixel() -> f32 { return 2.0/min(u.res.x,u.res.y); }
fn inside(d: f32) -> f32 { return 1.0 - smoothstep(-.65*pixel(), .65*pixel(), d); }
fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let dd = dot(n, i);
    let k = 1.0 - eta*eta*(1.0 - dd*dd);
    if (k < 0.0) { return vec3f(0.0); }
    return eta*i - (eta*dd + sqrt(k))*n;
}
fn modF(x: f32, y: f32) -> f32 { return x - y*floor(x/y); }

fn studio(r: vec3f) -> vec3f {
    // Softboxes, a dark flag and a warm bounce card seen in specular reflection.
    var c = mix(vec3f(.067,.083,.096), vec3f(.44,.57,.67), smoothstep(-.5,.85,r.y));
    let left = dot(r, normalize(vec3f(-.64,.72,.23)));
    let back = dot(r, normalize(vec3f(.41,.43,-.80)));
    c = c + vec3f(.94,1.02,1.06)*smoothstep(.82,.90,left);
    c = c + vec3f(1.01,.79,.51)*smoothstep(.92,.975,back);
    c = c*(1.0 - .66*smoothstep(.89,.97,dot(r, normalize(vec3f(.89,.24,.30)))));
    return c;
}
fn cameraRay(uv: vec2f, eye: vec3f, tgt: vec3f, scale: f32) -> vec3f {
    let f = normalize(tgt - eye);
    let right = normalize(cross(f, vec3f(0.0,1.0,0.0)));
    return normalize(f + scale*(right*uv.x + cross(right,f)*uv.y));
}

fn liquid(p: vec3f, stage: f32) -> f32 {
    // Two unequal spherical caps approach. The growing bridge first widens at
    // the contact line and then rises between their upper surfaces.
    let a = vec3f(-.378 + .23*stage, -.098 + .095*stage, .027);
    let b = vec3f(.373 - .26*stage, -.083 + .084*stage, -.022);
    let dA = length(p - a) - (.429 - .007*stage);
    let dB = length(p - b) - (.347 + .015*stage);
    let blend = .047 + .275*stage;
    let t = clamp(.5 + .5*(dB - dA)/blend, 0.0, 1.0);
    return mix(dB, dA, t) - blend*t*(1.0 - t);
}
fn waterNormal(p: vec3f, stage: f32) -> vec3f {
    let e = vec2f(.00065, 0.0);
    return normalize(vec3f(liquid(p + e.xyy, stage) - liquid(p - e.xyy, stage),
                           liquid(p + e.yxy, stage) - liquid(p - e.yxy, stage),
                           liquid(p + e.yyx, stage) - liquid(p - e.yyx, stage)));
}
fn plate(p: vec2f, stage: f32) -> vec3f {
    let milling = fbm(p*vec2f(4.1,103.0));
    let patina = fbm(p*4.2);
    var col = mix(vec3f(.385,.262,.191), vec3f(.685,.508,.364), .18 + .45*milling + .35*patina);
    // Etched major/minor divisions supply scale and a feature to refract.
    let mark = floor(p.x/.148 + .50);
    let tick = abs(p.x - .148*mark);
    let height = select(.112, .228, modF(mark,5.0) < .1);
    let line = max(tick - .0027, abs(p.y + .042 - height*.5) - height*.5);
    let rule = abs(p.y + .042) - .0026;
    let engraving = min(line, rule);
    col = col*(1.0 - .57*inside(engraving));
    col = col + vec3f(.065,.053,.037)*exp(-abs(engraving - .004)*290.0);
    let footprint = liquid(vec3f(p.x, 0.0, p.y), stage);
    let shadow = liquid(vec3f(p.x - .042, 0.0, p.y + .028), stage);
    col = col*(1.0 - .16*exp(-abs(shadow)*12.0) - .36*exp(-abs(footprint)*63.0));
    let contactLight = gauss((footprint - .018)/.010)*smoothstep(-.20,.48,p.x + .69*p.y);
    col = col + vec3f(.18,.146,.092)*contactLight;
    return col;
}
fn renderDrop(uv: vec2f, stage: f32) -> vec3f {
    let eye = vec3f(.32,1.30,3.22);
    let ray = cameraRay(uv, eye, vec3f(-.035,.16,0.0), .274);
    let floorT = -eye.y/min(ray.y, -.01);
    let floorP = eye + ray*floorT;
    var t = max(0.0, length(eye) - 1.04);
    for (var i: i32 = 0; i < 68; i = i + 1) {
        let d = liquid(eye + ray*t, stage);
        if (d < .0005 || t >= floorT) { break; }
        t = t + max(d*.90, .0004);
    }
    let at = eye + t*ray;
    if (t >= floorT || liquid(at, stage) > .0010) { return plate(floorP.xz, stage); }
    let n = waterNormal(at, stage);
    let rr = refract_(ray, n, 1.0/1.333);
    let substrate = at + rr*(-at.y/min(rr.y, -.001));
    let path = length(substrate - at);
    var seen = plate(substrate.xz, stage)*exp(-vec3f(.33,.16,.09)*path);
    // At the far contact edge the refracted ray can leave the second interface.
    if (liquid(substrate, stage) > 0.0) {
        var tr = .004;
        for (var j: i32 = 0; j < 48; j = j + 1) {
            let depth = -liquid(at + tr*rr, stage);
            if (depth < .0005 || tr >= path) { break; }
            tr = tr + max(.001, depth*.90);
        }
        let exitP = at + tr*rr;
        let outN = waterNormal(exitP, stage);
        var away = refract_(rr, -outN, 1.333);
        if (dot(away,away) < .01) { away = reflect(rr, -outN); }
        if (away.y < -.018) {
            seen = plate((exitP + away*(-exitP.y/away.y)).xz, stage)*.91;
        } else {
            seen = studio(away)*.85;
        }
    }
    let f = .023 + .95*pow(1.0 - max(dot(-ray,n),0.0), 4.8);
    let reflection = studio(reflect(ray,n));
    let reflectDir = reflect(ray,n);
    let strip = gauss((reflectDir.x + .33*reflectDir.z + .29)/.125)*smoothstep(.41,.64,reflectDir.y);
    let warm = gauss((reflectDir.x - .52*reflectDir.z - .63)/.17)*smoothstep(.03,.48,reflectDir.y);
    var body = mix(seen, reflection, f);
    body = body + vec3f(.50,.56,.56)*strip + vec3f(.27,.191,.114)*warm;
    body = body + vec3f(.034,.046,.049)*path;
    return body;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let stage = .13 + .87*(1.0 - exp(-.42*max(0.0, u.time)));
    let p = sceneCoord(frag_coord);
    let c = .5*(renderDrop(p + vec2f(.24,-.20)*pixel(), stage) + renderDrop(p - vec2f(.24,-.20)*pixel(), stage));
    return finish(clamp(c, vec3f(0.0), vec3f(1.0)));
}
