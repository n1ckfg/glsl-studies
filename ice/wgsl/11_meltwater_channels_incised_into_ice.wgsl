// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-ice-lib-11-meltwater-channels-incised-into-ice
// Supraglacial stream | near-vertical ice banks enclosing a lower water surface.
// Ported from ice/lib/11_meltwater_channels_incised_into_ice.glsl.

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

fn pixel() -> f32 { return 2.0/min(u.res.x, u.res.y); }
fn viewport(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0*fc - u.res)*(.5*pixel());
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

const PI: f32 = 3.14159265;
const TAU: f32 = 6.28318531;
fn hash(p: vec2f) -> f32 {
    var q: vec3f = fract(vec3f(p.xyx)*vec3f(.1031,.1030,.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y)*q.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f*f*(3.0 - 2.0*f);
    return mix(mix(hash(i), hash(i+vec2f(1.0,0.0)), f.x),
               mix(hash(i+vec2f(0.0,1.0)), hash(i+1.0), f.x), f.y);
}
fn fbm(p: vec2f) -> f32 {
    let turn = mat2x2f(.8,.6,-.6,.8);
    return .55*noise2(p) + .27*noise2(turn*p*2.13 + 5.0)
         + .13*noise2(p*4.57 - 9.0) + .05*noise2(turn*p*9.12);
}
fn gauss(x: f32) -> f32 { return exp(-x*x); }

fn center(y: f32) -> f32 {
    return .29*sin(2.8*y + .46) + .11*sin(5.4*y - .35) - .12*y;
}
fn channel(p: vec2f) -> f32 {
    let x = p.x - center(p.y);
    let width = .249 + .068*sin(2.1*p.y + .3) + .048*gauss(2.0*(p.y+.3));
    let mainCut = abs(x) - width;
    let tributary = abs(p.y - .35 - .80*x - .071*sin(6.0*x)) - .113;
    return min(mainCut, max(tributary, -x)) + .014*(noise2(p*16.0)-.5);
}
fn top(p: vec2f) -> f32 { return .142 + .060*fbm(p*3.2) + .007*noise2(p*23.0); }
fn solid(p: vec2f) -> f32 {
    let d = channel(p);
    let erosion = smoothstep(-.061,.050,d);
    return mix(-.28 + .037*noise2(p*11.0), top(p), erosion);
}
fn shade(screen: vec2f) -> vec3f {
    let uv = screen*1.04;
    // Camera looks across and down the stream. One bank occludes parts of
    // the water and the steep opposite face remains visible above its waterline.
    let drift = vec2f(.47,.62);
    let waterLevel = -.063;
    var hi = .36;
    var lo = hi;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        lo = hi - .016;
        if (lo <= max(waterLevel, solid(uv - lo*drift))) { break; }
        hi = lo;
    }
    for (var i: i32 = 0; i < 6; i = i + 1) {
        let m = (hi+lo)*.5;
        if (m > max(waterLevel, solid(uv - m*drift))) { hi = m; } else { lo = m; }
    }
    let h = (lo+hi)*.5;
    let p = uv - h*drift;
    let d = channel(p);
    let crest = top(p);
    let bank = 1.0 - smoothstep(.012,.086, h - crest + .087);
    let water = 1.0 - smoothstep(.0004,.0025, h - waterLevel);
    let q = vec2f(p.x + .074*sin(p.y*3.0) + .04*noise2(p*7.0), p.y);
    let bubbles = fbm(q*vec2f(21.0,55.0));
    let flow = vec2f(p.x - center(p.y), p.y);
    let wave = fbm(flow*vec2f(22.0,55.0) + 1.1*noise2(flow*12.0));
    let ripple = sin(93.0*p.y + 11.0*sin(12.0*p.x + 4.0*p.y) + 7.0*noise2(p*16.0));
    let pos = vec3f(p, h + .0021*bubbles + .0015*ripple*water);
    let n = normalize(cross(dpdx(pos), dpdy(pos)));
    // The WGSL normal is the negative of GLSL's (see study 09); negate the dot.
    let sun = normalize(vec3f(-.66,.43,.71));
    let diffuse = max(-dot(n,sun),0.0);
    let seam = gauss((h - .075 - .034*sin(p.y*3.1) - .022*noise2(p*7.0))/.011);
    let chip = noise2(p*136.0);
    let layers = fbm(q*vec2f(36.0,4.0) + .53*fbm(p*8.0));
    let hairline = gauss((p.x + .54 + .16*p.y + .071*sin(5.0*p.y)
                        + .014*noise2(p*26.0))/.006);
    var ice = mix(vec3f(.51,.72,.80), vec3f(.94,.97,.97), .58*bubbles + .42*layers);
    ice = ice*(1.0 - .17*hairline);
    let wallGrain = fbm(vec2f(p.y*19.0 + p.x*9.0, h*21.0));
    let inclusions = smoothstep(.56,.71, fbm(vec2f(p.y*130.0, h*145.0)));
    let wall = mix(vec3f(.25,.55,.65), vec3f(.63,.83,.85), wallGrain)
             + .09*seam + .09*inclusions;
    let c0 = mix(ice, wall, bank)*(.78 + .32*diffuse) + .019*(chip-.5);
    let depth = waterLevel - solid(p + vec2f(.018,.012));
    var liquid = mix(vec3f(.28,.67,.66), vec3f(.025,.36,.47),
                     smoothstep(0.0,.22,depth));
    let shoreShadow = exp(-abs(d+.064)*7.0)*(.5 + .5*sin(p.y*4.0));
    liquid = liquid*(.92 - .32*shoreShadow);
    let sky = wave*.64 + .36*noise2(flow*vec2f(8.0,17.0));
    liquid = liquid + vec3f(.15,.21,.20)*smoothstep(.31,.72,sky);
    liquid = liquid + vec3f(.13,.18,.16)*smoothstep(.54,.74,wave)*smoothstep(.25,.97,ripple);
    let c = mix(c0, liquid, water);
    return c;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = viewport(frag_coord);
    let offset = pixel()*vec2f(.24,.17);
    return finish(.5*(shade(p-offset) + shade(p+offset)));
}
