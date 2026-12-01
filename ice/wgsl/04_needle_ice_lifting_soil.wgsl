// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-ice-lib-04-needle-ice-lifting-soil
// Needle ice beneath a torn lip of moist, stony soil.
// Ported from ice/lib/04_needle_ice_lifting_soil.glsl.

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

fn toe(x: f32) -> f32 { return -.66 + .10*sin(2.7*x) + .08*noise2(vec2f(x*4.8,3.0)); }
fn cap(x: f32) -> f32 {
    return .23 + .21*sin(2.8*x+.6) + .13*noise2(vec2f(x*4.2,7.1)) + .039*noise2(vec2f(x*24.0,3.0));
}
fn filaments(color_in: vec3f, p: vec2f, layer: f32, aa: f32) -> vec3f {
    var color = color_in;
    let scale = .198 + .058*layer;
    for (var j: i32 = -2; j <= 2; j = j + 1) {
        let id = floor(p.x/scale) + f32(j);
        let s = hash(vec2f(id, layer+3.4));
        let anchor = (id + .12 + .72*s)*scale;
        let bottom = toe(anchor) - .16 - .045*s;
        let top = cap(anchor) + .041 + .06*layer;
        let t = clamp((p.y-bottom)/(top-bottom), 0.0, 1.0);
        let bend = (.035 + .125*s)*sin(t*2.95 + s*1.7) + (.14*s - .07)*layer*t;
        let origin = anchor + bend;
        for (var k: i32 = 0; k < 13; k = k + 1) {
            let needle = f32(k);
            let g = hash(vec2f(id + 17.9*layer, needle + .81));
            let spread = (g-.5)*(.12 + .12*s)*(.76 + .64*t);
            let axis = origin + spread + .024*sin(t*6.0 + 9.0*g)*t;
            let hi = top - .14*pow(hash(vec2f(needle, id+3.9)),5.0);
            let radius = (.0024 + .0078*g)*(.91 + .16*sin(t*16.0 + needle));
            let offset = (p.x-axis)/radius;
            let d = max(abs(p.x-axis)-radius, max(bottom-p.y, p.y-hi));
            let facet = .49 + .28*clamp(offset,-1.0,1.0) + .19*cos(offset*3.5+g);
            let cloudy = noise2(vec2f(t*25.0 + needle, 1.0))*.11;
            let segment = fbm(vec2f(t*10.0, 10.0*g));
            var ice = mix(vec3f(.20,.27,.26), vec3f(.94,.96,.89),
                          facet*(.60 + .50*segment) + cloudy);
            ice = ice*(.61 + .39*layer);
            let seam = exp(-sq((t - .43 - .12*s - .034*g)/.012));
            ice = ice + .16*exp(-sq((offset+.63)*5.5))*layer + .089*seam
                      - .070*exp(-sq((t - .413 - .12*s - .034*g)/.013));
            color = mix(color, ice, edgeMask(d, aa*(1.55 - .48*layer)));
        }
    }
    return color;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let aa = fwidth(p.x);
    // The rear mud wall is visible between ribbons bent in different directions.
    let floorY = toe(p.x) + .046*(fbm(p*25.0)-.5);
    var c = soil(p*.72 + 3.9)*.56;
    c = filaments(c,p,0.0,aa);
    c = filaments(c,p,1.0,aa);
    let lower = cap(p.x) + .15*(fbm(vec2f(p.x*16.0,7.1))-.5);
    let upper = lower + .16 + .12*noise2(vec2f(p.x*5.0,1.0))
              + .10*fbm(vec2f(p.x*8.0,3.1));
    var bank = soil(p);
    bank = bank*(.43 + .70*smoothstep(lower-.026, upper, p.y));
    let crack = abs(p.x - .56 + .07*(p.y-.3) + .038*fbm(p*21.0));
    bank = bank*(.70 + .30*smoothstep(.002,.025,crack));
    let mask = edgeMask(max(lower-p.y, p.y-upper), aa);
    c = mix(c, bank, mask);
    // Beyond the torn cap: defocused moss and leaf mould on the bank.
    let moss = fbm(p*10.0);
    let rear = mix(vec3f(.22,.23,.15), vec3f(.47,.42,.26), moss);
    c = mix(c, rear, smoothstep(upper+.001, upper+.018, p.y));
    var crust = soil(p*1.23 + 2.3);
    crust = crust*(.83 + .23*smoothstep(floorY-.25, floorY, p.y));
    c = mix(c, crust, edgeMask(p.y-floorY, aa));
    return finish(c);
}
