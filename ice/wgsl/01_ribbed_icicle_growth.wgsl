// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-ice-lib-01-ribbed-icicle-growth
// Ribbed icicles beneath a snow-covered rock overhang.
// Ported from ice/lib/01_ribbed_icicle_growth.glsl. The GLSL study only used
// uResolution; the standard Uniforms block adds the grayscale/macro harness modes.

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
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / max(1.0, min(u.res.x, u.res.y));
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let d = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - d * d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * i - (eta * d + sqrt(k)) * n;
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
fn edgeMask(d: f32, pixel: f32) -> f32 {
    return 1.0 - smoothstep(-pixel, pixel, d);
}
// Defocused winter woodland behind the focal plane. The same scene is
// sampled through the curved ice, so refraction moves recognizable features.
fn woods(p: vec2f) -> vec3f {
    let sky = mix(vec3f(.78,.83,.79), vec3f(.51,.65,.72), smoothstep(-.3,1.35,p.y));
    let thicket = fbm(p*2.5 + 4.1) - .17*p.y;
    var c = mix(sky, vec3f(.215,.262,.209), smoothstep(.32,.68,thicket));
    for (var i: i32 = 0; i < 6; i = i + 1) {
        let k = f32(i);
        let axis = (k-2.6)*.61 + .25*sin(5.3*k) + (.15*sin(8.1*k)+.09)*p.y;
        let width = .024 + .05*hash(vec2f(k,6.0));
        let d = abs(p.x-axis) - width;
        c = mix(c, vec3f(.20,.205,.175) + .04*k/6.0, .66*edgeMask(d,.068));
    }
    let sun = exp(-dot(p-vec2f(-.58,.72), p-vec2f(-.58,.72))*2.7);
    return c + vec3f(.22,.13,.055)*sun;
}

fn profile(y: f32, top: f32, len: f32, radius: f32, phase: f32) -> f32 {
    let t = clamp((top-y)/len, 0.0, 1.0);
    let wave = y*53.0 + phase + .85*sin(7.3*y+phase);
    let ribs = .045*cos(wave) + .010*cos(2.0*wave+.8);
    return radius*(pow(1.0-t,.76) + .30*exp(-12.0*t))*(1.0+ribs*smoothstep(.03,.25,t));
}
fn icicle(bg: vec3f, p: vec2f, x: f32, top: f32, len: f32, radius: f32, phase: f32, blur: f32) -> vec3f {
    let t = clamp((top-p.y)/len, 0.0, 1.0);
    let axis = x + .047*t*sin(t*3.3+phase);
    let nominal = max(.003, profile(p.y,top,len,radius,phase));
    let crossSection = clamp((p.x-axis)/nominal, -1.0, 1.0);
    let frontY = p.y + .078*nominal*sqrt(max(0.0,1.0-crossSection*crossSection))
                     + .014*crossSection*sin(phase+5.0*p.y);
    let width = profile(frontY,top,len,radius,phase);
    let dist = max(abs(p.x-axis)-width, max(p.y-top, top-len-p.y));
    let coverage = edgeMask(dist,blur);
    if (coverage < .001) { return bg; }
    let uu = clamp((p.x-axis)/max(.001,width), -.999, .999);
    let z = sqrt(1.0-uu*uu);
    let dr = (profile(frontY+.002,top,len,radius,phase)-profile(frontY-.002,top,len,radius,phase))/.004;
    let flute = sin(14.0*asin(uu)+1.4*sin(7.0*t+phase));
    let n = normalize(vec3f(uu+.052*flute, -dr+.039*flute, z));
    let bend = refract_(vec3f(0.0,0.0,-1.0), n, .763);
    let reflected = reflect(vec3f(0.0,0.0,-1.0), n);
    let behind = woods(p + 2.0*bend.xy + vec2f(.18*sin(phase),0.0));
    var ice = behind*vec3f(.82,.95,1.0) + vec3f(.016,.047,.054)*z;
    // Air inclusions follow the interior growth axis in discontinuous trains.
    let grains = vec2f(uu*19.0, t*141.0) + phase;
    let cell = floor(grains);
    let q = fract(grains) - .22 - .55*vec2f(hash(cell),hash(cell+2.4));
    let bubble = exp(-13.0*dot(q,q))*step(.86,hash(cell+5.7));
    ice = ice + bubble*.14*z + .035*(fbm(vec2f(uu*12.0,t*4.0))-.5);
    let rim = .025 + .78*pow(1.0-z,3.0);
    let sky = woods(reflected.xy*1.9 + vec2f(0.0,.71)) + .14;
    ice = mix(ice, sky, rim);
    let strip = exp(-sq((reflected.x+.64)/.16))*smoothstep(-.33,.72,reflected.y+.54);
    ice = ice + vec3f(.48,.55,.56)*strip
              + .18*pow(max(dot(reflected,normalize(vec3f(-.5,.64,.58))),0.0),29.0);
    return mix(bg, ice, coverage);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let aa = fwidth(p.x);
    var c = woods(p);
    c = icicle(c,p,-.90,1.08,1.10,.12,1.4,.010);
    c = icicle(c,p,.74,1.13,1.30,.13,5.0,.011);
    c = icicle(c,p,-.34,.86,1.72,.24,2.6,aa);
    c = icicle(c,p,-.009,.92,.96,.13,5.6,aa);
    c = icicle(c,p,.46,.99,1.49,.15,4.9,aa);
    c = icicle(c,p,-1.15,.91,.99,.12,6.4,aa);
    c = icicle(c,p,1.17,1.03,1.56,.18,3.5,aa);
    let underside = .78+.085*sin(2.7*p.x)+.17*(fbm(vec2f(p.x*8.0,2.3))-.5);
    let snowline = underside+.074+.05*noise2(vec2f(p.x*12.0,3.0));
    let rock = mix(vec3f(.20,.22,.19),vec3f(.46,.44,.34),fbm(p*37.0));
    c = mix(c, rock, 1.0-edgeMask(p.y-underside,aa));
    let snow = mix(vec3f(.46,.59,.60),vec3f(.90,.92,.87),smoothstep(-.006,.075,p.y-snowline));
    c = mix(c, snow+.035*(noise2(p*118.0)-.5), 1.0-edgeMask(p.y-snowline,aa));
    return finish(c);
}
