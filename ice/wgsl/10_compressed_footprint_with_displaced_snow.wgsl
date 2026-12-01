// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-ice-lib-10-compressed-footprint-with-displaced-snow
// Boot track | imprinted lug cavities, a collapsed welt and displaced powder.
// Ported from ice/lib/10_compressed_footprint_with_displaced_snow.glsl.
// The GLSL optional uPressure uniform maps to u.open here: open=0 is the
// settled footprint, open=1 is deeper loading (the untouched -1 is not used).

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

fn mod_(x: f32, y: f32) -> f32 { return x - y*floor(x/y); }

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

fn ellipse(p: vec2f, r: vec2f) -> f32 {
    return (length(p/r) - 1.0)*min(r.x, r.y);
}
fn box_(p: vec2f, r: vec2f, roundness: f32) -> f32 {
    let d = abs(p) - r + roundness;
    return length(max(d, vec2f(0.0))) + min(max(d.x,d.y), 0.0) - roundness;
}
// A left boot narrows asymmetrically under the arch, then widens at the heel.
fn outline(p: vec2f) -> f32 {
    let toe = ellipse(p - vec2f(-.015,.31), vec2f(.318,.465));
    let waist = ellipse(p - vec2f(.051,-.085), vec2f(.208,.353));
    let heel = box_(p - vec2f(.047,-.425), vec2f(.205,.227), .116);
    return min(toe, min(waist, heel));
}
fn lugs(p: vec2f) -> f32 {
    var nearest = 1.0;
    for (var j: i32 = 0; j < 4; j = j + 1) {
        let y = .074 + .149*f32(j);
        for (var i: i32 = 0; i < 2; i = i + 1) {
            let side = 2.0*f32(i) - 1.0;
            var q = p - vec2f(.151*side - .014, y + .017*side);
            q.x = q.x*side;
            q = mat2x2f(.91,-.415,.415,.91)*q;
            nearest = min(nearest, box_(q, vec2f(.105,.042), .014));
        }
    }
    for (var i: i32 = 0; i < 3; i = i + 1) {
        let heel = p - vec2f(.047, -.342 - .102*f32(i));
        nearest = min(nearest, box_(heel, vec2f(.157,.030), .016));
    }
    return max(nearest, outline(p) + .033);
}
fn chunks(p: vec2f) -> f32 {
    let g = p*17.0;
    let id = floor(g);
    var q = fract(g) - .5;
    q = q + .26*(vec2f(hash(id),hash(id+4.0))-.5);
    let r = .19 + .22*hash(id+8.0);
    return sqrt(max(0.0, r*r - dot(q,q)))*smoothstep(.25,.69,hash(id+21.0));
}
fn boot(world: vec2f) -> vec2f {
    // The trail continues off-frame with alternate left and right steps.
    let stepIndex = floor((world.y + 1.14)/2.28);
    var p = world - vec2f(.49*mod_(stepIndex,2.0), 2.28*stepIndex);
    p.x = p.x*(1.0 - 2.0*mod_(stepIndex,2.0));
    return mat2x2f(.936,-.352,.352,.936)*p;
}
fn terrain(world: vec2f) -> f32 {
    let p = boot(world);
    let undisturbed = .067*fbm(world*3.0) + .010*noise2(world*34.0);
    let d = outline(p) + .030*(noise2(p*20.0)-.5) + .012*(noise2(p*53.0)-.5);
    let cut = 1.0 - smoothstep(-.060,.023,d);
    let uPressure = u.open;
    let weight = 1.0 + min(0.0, uPressure) + .30*max(0.0, uPressure);
    // Powder piles migrate away from the footprint as loading increases.
    let outward = normalize(vec2f(p.x - .024, .38*p.y) + vec2f(.0001));
    let source = p - outward*.054*weight*gauss((d-.035)/.12);
    let pressure = .137 + .045*gauss((p.y+.45)*4.0) + .023*gauss((p.y-.39)*3.0);
    let tread = 1.0 - smoothstep(-.009,.008, lugs(p) + .009*(noise2(p*45.0)-.5));
    var floorZ = -pressure - .038*tread + .007*fbm(p*43.0);
    // Heel strike and toe roll eject asymmetric fans. Low sections of
    // the berm crumble back onto the compacted shoulder.
    let toe = gauss((p.y-.72)/.24)*gauss((p.x+.085)/.25);
    let heel = gauss((p.y+.57)/.19)*smoothstep(-.09,.20,p.x);
    let push = .18 + .67*smoothstep(.25,.70, noise2(p*8.0) + .17*p.x) + .70*toe + .52*heel;
    var bank = .093*push*gauss((d - .051 - .029*noise2(p*19.0))/.060);
    bank = bank + .15*chunks(source)*gauss((d - .09 - .048*toe)/(.105 + .048*toe))*push;
    floorZ = floorZ + .081*chunks(source + 2.3)*gauss((d+.048)/.045)
                     *(1.0 - smoothstep(.32,.78,push));
    return mix(undisturbed, mix(undisturbed + bank, floorZ, cut), clamp(weight,0.0,1.3));
}
fn shade(screen: vec2f) -> vec3f {
    let uv = screen*1.06 - vec2f(0.0,.02);
    let drift = vec2f(.12,.39);
    var high = .31;
    var low = high;
    for (var i: i32 = 0; i < 42; i = i + 1) {
        low = high - .018;
        if (low <= terrain(uv - low*drift)) { break; }
        high = low;
    }
    for (var i: i32 = 0; i < 6; i = i + 1) {
        let m = (low+high)*.5;
        if (m > terrain(uv - m*drift)) { high = m; } else { low = m; }
    }
    let h = (low+high)*.5;
    let p = uv - h*drift;
    let compact = 1.0 - smoothstep(-.17,-.03,h);
    let grit = noise2(p*107.0) + .45*noise2(p*177.0);
    let pos = vec3f(p, h + .0032*grit*(1.0 - .7*compact));
    let n = normalize(cross(dpdx(pos), dpdy(pos)));
    // The WGSL normal is the negative of GLSL's (see study 09): negate both the
    // dot product and the direct n.z term below.
    let sun = normalize(vec3f(-.65,.43,.81));
    let diffuse = max(-dot(n,sun),0.0);
    var shadow = 0.0;
    // Soft cast shadows from the broken lip and lug shoulders into the track.
    for (var i: i32 = 1; i <= 7; i = i + 1) {
        let run = .022*f32(i)*f32(i)*.55;
        shadow = max(shadow, sat((terrain(p + sun.xy*run) - h - sun.z*run - .009)
                                 /(.018 + .13*run)));
    }
    let base = mix(vec3f(.91,.94,.96), vec3f(.77,.84,.89), compact);
    var c = base*(vec3f(.61,.69,.77)*(.96 - .08*shadow - .08*n.z + .03*grit)
             + vec3f(.39,.34,.28)*diffuse*(1.0 - .75*shadow));
    c = c + .065*smoothstep(.99,1.29,grit)*diffuse*(1.0 - shadow);
    return c;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = viewport(frag_coord);
    let offset = pixel()*vec2f(.24,.17);
    return finish(.5*(shade(p-offset) + shade(p+offset)));
}
