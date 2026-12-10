// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-02-expanding-capillary-wave-packet
// Dispersing capillary packet in a shallow sunlit pool above sand and submerged pebbles.
// Ported from liquids/lib/02_expanding_capillary_wave_packet.glsl.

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
fn hash2(p: vec2f) -> vec2f {
    return vec2f(hash(p), hash(p + vec2f(52.4,17.8)));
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
fn rot(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }
fn pixel() -> f32 { return 2.0/min(u.res.x,u.res.y); }
fn inside(d: f32) -> f32 { return 1.0 - smoothstep(-.65*pixel(), .65*pixel(), d); }
fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let dd = dot(n, i);
    let k = 1.0 - eta*eta*(1.0 - dd*dd);
    if (k < 0.0) { return vec3f(0.0); }
    return eta*i - (eta*dd + sqrt(k))*n;
}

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

fn bed(p: vec2f) -> vec3f {
    let grid = p*2.65;
    let id = floor(grid);
    let d = fract(grid) - (.24 + .52*hash2(id));
    let seed = hash(id + 4.3);
    let v = rot(seed*5.5)*d*vec2f(1.0, 1.34 + .82*seed);
    let r = length(v);
    let radius = .070 + .10*hash(id + 1.3);
    let grit = fbm(p*35.0);
    let mineral = fbm(p*4.1);
    var sand = mix(vec3f(.40,.371,.257), vec3f(.66,.61,.433), .57*grit + .43*mineral);
    sand = sand*(1.0 - .23*exp(-max(0.0, r - radius)*29.0)*smoothstep(.45,.68,seed));
    var pebble = mix(vec3f(.36,.356,.30), vec3f(.58,.528,.439), hash(id - 3.1));
    pebble = pebble*(.80 + .26*grit + .18*clamp((-v.x + v.y)/radius, -1.0, 1.0));
    return mix(sand, pebble, inside((r - radius)/2.65)*smoothstep(.45,.68,seed));
}
// Each Fourier component travels with its gravity-capillary frequency.
// Different group velocities spread the radial impulse into a finite packet.
fn waves(radius: f32, time: f32) -> vec2f {
    var sum = vec2f(0.0);
    for (var i: i32 = 0; i < 15; i = i + 1) {
        let k = 31.0 + 2.7*f32(i);
        let omega = sqrt(1.8*k + .0014*k*k*k);
        let phase = k*radius - omega*time;
        let weight = gauss((k - 50.0)/13.4);
        sum = sum + weight*vec2f(cos(phase), -k*sin(phase));
    }
    return sum*(.0027/sqrt(max(radius,.12)))*smoothstep(.015,.14,radius);
}
fn sampleWater(uv: vec2f, time: f32, amplitude: f32) -> vec3f {
    let eye = vec3f(.58,2.28,2.94);
    let ray = cameraRay(uv, eye, vec3f(0.0,0.0,0.0), .309);
    var t = -eye.y/min(ray.y, -.01);
    let center = vec2f(-.075,.038);
    let projected = (eye + t*ray).xz - center;
    // Only the leading impulse is kept. The spectral sum is periodic in radius.
    let envelopeCenter = .36*time;
    let spread = .18 + .09*time;
    let envelope = gauss((length(projected) - envelopeCenter)/spread);
    var wave = waves(length(projected), time)*amplitude*envelope;
    t = (wave.x - eye.y)/ray.y;
    let at = eye + t*ray;
    let q = at.xz - center;
    wave = waves(length(q), time)*amplitude*envelope;
    let ripple = wave.y*q/max(.001, length(q));
    let breeze = .018*vec2f(sin(3.0*at.z + 2.0*at.x), cos(4.2*at.x - at.z));
    let n = normalize(vec3f(-ripple.x - breeze.x, 1.0, -ripple.y - breeze.y));
    let rr = refract_(ray, n, .7502);
    let bottom = at.xz + rr.xz*(.30/max(.1, -rr.y));
    var transmission = bed(bottom)*vec3f(.46,.82,.90);
    let light = .5 + .5*cos(length(q)*39.0 - 9.0*time + .8);
    transmission = transmission + vec3f(.105,.12,.076)*light*envelope*min(1.0, abs(wave.y))*amplitude;
    let f = .070 + .89*pow(1.0 - max(dot(n,-ray),0.0), 4.0);
    var reflected = studio(reflect(ray,n));
    let reflecting = reflect(ray,n);
    let skyBand = gauss((reflecting.x + .41*reflecting.z + .18)/.17);
    reflected = reflected + vec3f(.44,.61,.67)*skyBand;
    var water = mix(transmission, reflected, f + .088);
    water = water + vec3f(.08,.16,.17)*max(0.0, -wave.y)*envelope;
    return water;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let cycle = fract(.31 + max(u.time,0.0)*.067);
    let time = .17 + 6.9*cycle;
    let amplitude = smoothstep(.015,.1,cycle)*(1.0 - smoothstep(.79,1.0,cycle));
    let p = sceneCoord(frag_coord);
    var c = vec3f(0.0);
    for (var j: i32 = 0; j < 4; j = j + 1) {
        let offset = vec2f(f32(j % 2), f32(j / 2)) - .5;
        c = c + .25*sampleWater(p + offset*pixel()*.52, time, amplitude);
    }
    return finish(clamp(c, vec3f(0.0), vec3f(1.0)));
}
