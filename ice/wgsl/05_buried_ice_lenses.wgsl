// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-ice-lib-05-buried-ice-lenses
// Frozen silt core beside a graduated rule. The split face exposes segregated ice.
// Ported from ice/lib/05_buried_ice_lenses.glsl.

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

fn mod_(x: f32, y: f32) -> f32 { return x - y*floor(x/y); }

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
fn edgeMask(d: f32, pixel: f32) -> f32 {
    return 1.0 - smoothstep(-pixel, pixel, d);
}
// A broken soil face exposes angular sand grains and occasional light pebbles.
fn soil(p: vec2f) -> vec3f {
    let clay = fbm(p*8.0);
    var c = mix(vec3f(.102,.073,.052), vec3f(.45,.311,.205), clay);
    for (var level: i32 = 0; level < 2; level = level + 1) {
        let scale = select(79.0, 19.0, level == 0);
        let cell = p*scale + f32(level)*2.6;
        let id = floor(cell);
        let s = hash(id);
        var d = rotate2(s*5.1)*(fract(cell) - .5 - .2*(vec2f(s,hash(id+7.1))-.5));
        d.y = d.y*(1.2 + .55*s);
        let r = max(abs(d.x)*.76 + .47*abs(d.y), length(d)*.82);
        let rad = .075 + .28*s;
        let cover = edgeMask(r-rad,.035)*smoothstep(.32,.64,hash(id+2.7));
        let mineral = hash(id+13.2);
        let grain = mix(vec3f(.157,.119,.084), vec3f(.62,.51,.38), mineral*mineral);
        let face = clamp(.69 + .86*(d.y-d.x)/rad, .38, 1.36);
        c = mix(c, grain*face, cover);
    }
    let aggregate = fbm(p*20.0);
    let fissure = abs(noise2(p*10.0 + 2.0*aggregate) - .51);
    c = c*(.76 + .47*aggregate - .24*exp(-sq(fissure/.035))*smoothstep(.40,.65,clay));
    return c*(.91 + .17*noise2(p*131.0)) + .027*(noise2(p*276.0)-.5);
}

fn perimeter(y: f32) -> f32 {
    return .75 + .019*sin(y*9.2) + .036*(fbm(vec2f(y*13.0,3.3))-.5);
}
fn bedding(p: vec2f) -> f32 {
    return p.y + .046*sin(p.x*3.7 + .27*sin(8.0*p.y)) + .020*sin(p.x*9.1 + p.y*4.0)
             + .035*(fbm(p*8.1)-.5);
}
fn core(p: vec2f) -> vec3f {
    let y = bedding(p);
    let aa = fwidth(p.y);
    let bend = asin(clamp(p.x/.79, -.997, .997));
    let uv = vec2f(bend*.78, p.y);
    let band = fbm(vec2f(uv.x*4.0, y*35.0));
    var c = soil(uv)*mix(.72,1.28,band);
    for (var i: i32 = 0; i < 10; i = i + 1) {
        let k = f32(i);
        let s = hash(vec2f(k,1.9));
        let center = -.99 + k*.221 + .069*sin(k*5.19);
        var width = .007 + .045*s + .046*exp(-sq((center-.28)/.28));
        var reach = clamp(.32 + 1.13*cos(2.8*uv.x + 4.9*k) + .37*noise2(uv*5.0), 0.0, 1.0);
        if (i == 5 || i == 7) { reach = .78 + .28*sin(3.8*uv.x + k); }
        width = width*reach;
        let h = y - center - .018*sin(7.0*uv.x + k);
        let d = abs(h) - width;
        let depth = clamp(h/max(width,.001), -1.0, 1.0);
        // Transverse crystal faces and trapped grit interrupt the optical path.
        let q = vec2f(uv.x*22.0 + depth*.24, y*43.0);
        let cleavage = abs(fract(q.x + .68*noise2(q*.51)) - .5);
        let frost = fbm(vec2f(q.x*.85, q.y*1.8) + depth*.51);
        let inclusion = smoothstep(.68,.86,fbm(uv*55.0));
        var ice = mix(vec3f(.25,.35,.36), vec3f(.70,.77,.74),
                      .48 + .25*depth + .20*noise2(vec2f(q.x, q.y*.22)));
        ice = ice + .087*exp(-sq(cleavage/.068))*smoothstep(.25,.72,frost)
                  + .062*exp(-sq((depth-.81)*8.0));
        ice = ice + .18*(frost-.51) + .055*sin(12.0*depth + 4.0*frost);
        ice = mix(ice, soil(uv)*.65, inclusion*.74);
        c = c*(1.0 - .40*exp(-sq((d-.004)/.009))*reach);
        c = mix(c, ice, edgeMask(d,aa)*smoothstep(.0,.007,width));
    }
    let side = sqrt(max(0.0, 1.0 - sq(p.x/perimeter(p.y))));
    return c*(.67 + .37*side - .13*p.x);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    var p = sceneCoord(frag_coord);
    let aa = fwidth(p.x);
    p.x = p.x + .09;
    let background = mix(vec3f(.11,.13,.13), vec3f(.30,.32,.29), fbm(p*2.3));
    let edge = abs(p.x) - perimeter(p.y);
    var c = mix(background, core(p), edgeMask(edge,aa));
    // Millimetre divisions on a narrow steel rule held next to the core.
    let x = p.x - .80 + .025*p.y;
    let plate = max(-x, x-.152);
    let metal0 = mix(vec3f(.41,.44,.43), vec3f(.74,.74,.69), smoothstep(0.0,.15,x));
    let v = (p.y+1.73)/.029;
    let line = abs(fract(v+.5)-.5)*.029;
    let index = floor(v+.5);
    var tick = .048;
    if (mod_(index,10.0) < .5) {
        tick = .107;
    } else if (mod_(index,5.0) < .5) {
        tick = .080;
    }
    var metal = metal0*(1.0 - .69*edgeMask(max(line-.0018, x-tick),aa));
    c = mix(c, metal, edgeMask(plate,aa));
    return finish(c);
}
