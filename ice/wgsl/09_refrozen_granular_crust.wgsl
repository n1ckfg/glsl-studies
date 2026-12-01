// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-ice-lib-09-refrozen-granular-crust
// Melt-freeze crust | fractured edge of a thin glaze on a granular snow bank.
// Ported from ice/lib/09_refrozen_granular_crust.glsl.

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
fn sat(x: f32) -> f32 { return clamp(x, 0.0, 1.0); }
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

// The exposed edge is the intersection of an irregular footprint and a sloped
// ice slab. Lowering the ray past it reveals the separate powder surface.
fn lip(p: vec2f) -> f32 {
    var line = -.20 + .28*p.x + .12*sin(3.8*p.x) + .073*sin(8.0*p.x + 1.0);
    line = line + .15*(fbm(p*6.1)-.5) + .09*(noise2(p*22.0)-.5);
    return p.y - line;
}
fn beads(p: vec2f) -> vec3f {
    // Random radii and two packings let smaller grains nest between large ones.
    let cell = floor(p);
    let local = fract(p);
    var h = 0.0;
    var grain = 0.0;
    var rbest = 0.0;
    for (var y: i32 = -1; y <= 1; y = y + 1) {
        for (var x: i32 = -1; x <= 1; x = x + 1) {
            let k = vec2f(f32(x), f32(y));
            let id = k + cell;
            let r = .31 + .43*hash(id + 4.0);
            let off = k + .13 + .74*vec2f(hash(id+13.0),hash(id+31.0)) - local;
            let cap = sqrt(max(0.0, r*r - dot(off,off)));
            if (cap > h) { h = cap; grain = hash(id+57.0); rbest = r; }
        }
    }
    return vec3f(h, grain, rbest);
}
fn topHeight(q: vec2f) -> f32 { return .10 + .064*fbm(q*2.4) + .015*noise2(q*14.0); }
fn powder(q: vec2f) -> f32 { return -.027 + .088*fbm(q*2.3) + .016*noise2(q*19.0); }
fn profile(p: vec2f) -> f32 {
    let e = lip(p);
    let snow = powder(p);
    let face = topHeight(p) - .46*sat(-e/.071);
    // Loose powder climbs partway up the broken edge, leaving a blue seam.
    return max(snow + .029*exp(-abs(e+.08)*7.0)*noise2(p*9.0), face);
}
fn shade(screen: vec2f) -> vec3f {
    let uv = screen*1.10;
    let drift = vec2f(.16,1.37);
    var high = .42;
    var low = high;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        low = high - .017;
        if (low <= profile(uv - low*drift)) { break; }
        high = low;
    }
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let mid = (high+low)*.5;
        if (mid > profile(uv - mid*drift)) { high = mid; } else { low = mid; }
    }
    let h = (high+low)*.5;
    let p = uv - h*drift;
    let edge = lip(p);
    let top = topHeight(p);
    let rough = fbm(mat2x2f(.83,.56,-.56,.83)*p*11.0);
    let grainUV = p*13.5 + .26*vec2f(noise2(p*31.0), noise2(p*32.0+3.0));
    let grain = beads(grainUV);
    let small = beads(grainUV*1.93 + 13.0);
    let dome = max(.93*grain.x, .62*small.x);
    let glass = smoothstep(.29,.68, rough + .13*grain.y);
    let cap = smoothstep(top-.034, top-.004, h);
    let side = smoothstep(-.085,-.055, edge)*(1.0 - cap);
    let dust = beads(p*66.0 + grain.y*.09).x;
    let relief = (.015 + .020*glass)*dome*cap + .0011*dust*(1.0 - side);
    // Actual world tangent vectors include the parallax at the ledge.
    let pos = vec3f(p, h + relief);
    let n = normalize(cross(dpdx(pos), dpdy(pos)));
    // WGSL dpdy is framebuffer-down while GLSL dFdy is window-up (our y is
    // flipped), so this normal is the negative of the GLSL one. Negate the
    // scalar dot products instead of the derivative: negating the derivative
    // vector makes the V3D pipeline compiler pathologically slow.
    let sun = normalize(vec3f(-.65,-.30,.57));
    let diffuse = max(-dot(n,sun), 0.0);
    let snow = mix(vec3f(.75,.85,.91), vec3f(.96,.97,.94), rough);
    let rind = mix(vec3f(.54,.71,.76), vec3f(.94,.97,.97),
                   .27*rough + .49*dome + .24*grain.y);
    var band = mix(vec3f(.22,.46,.55), vec3f(.54,.73,.77), rough + .19*dust);
    let fracture = vec2f(p.x + .15*p.y, h*1.45);
    let trapped = fbm(fract(fracture*69.0));
    band = mix(band, vec3f(.72,.85,.89), .50*trapped);
    band = band + .14*smoothstep(.55,.74,trapped)
                + .08*gauss((h - top + .048 + .008*noise2(p*34.0))/.009);
    var c = mix(snow, rind, cap);
    c = mix(c, band, side);
    let pocket = exp(-abs(edge+.091)*17.0)*(1.0 - cap);
    c = c*(.66 + .45*diffuse - .23*pocket);
    let eye = normalize(vec3f(-drift, 1.0));
    c = c + (.14 + .53*glass)*cap*pow(max(-dot(n,normalize(sun+eye)),0.0),25.0);
    c = c + .09*smoothstep(.64,.76,dust)*diffuse;
    return c;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = viewport(frag_coord);
    let offset = pixel()*vec2f(.24,.17);
    return finish(.5*(shade(p-offset) + shade(p+offset)));
}
