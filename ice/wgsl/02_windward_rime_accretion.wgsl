// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-ice-lib-02-windward-rime-accretion
// Wind-built rime flags on a forked mountain shrub.
// Ported from ice/lib/02_windward_rime_accretion.glsl.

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

fn branch(color_in: vec3f, p: vec2f, a: vec2f, b: vec2f, radius: f32, seed: f32, softness: f32) -> vec3f {
    var color = color_in;
    let axis = normalize(b-a);
    let side = vec2f(-axis.y, axis.x);
    let st = vec2f(dot(p-a,axis), dot(p-a,side));
    let len = distance(a,b);
    let t = clamp(st.x/len, 0.0, 1.0);
    let width = radius*mix(1.0,.24,t);
    let barkD = distance(p, mix(a,b,t)) - width;
    let barkN = .5 + .45*clamp(st.y/width, -1.0, 1.0);
    let bark = mix(vec3f(.117,.087,.066), vec3f(.48,.345,.23),
                   barkN*fbm(vec2f(st.x*16.0, st.y*101.0)));
    color = mix(color, bark, edgeMask(barkD, softness));
    // Packed lobes have a cellular, granular fracture along the windward face.
    // All three branches intercept droplets from the same compass direction.
    let wind = normalize(vec2f(-.70,.72));
    let crosswind = vec2f(wind.y, -wind.x);
    let projected = dot(p-a, crosswind)/max(.11, dot(axis, crosswind));
    let pitch = radius*1.19;
    for (var j: i32 = -4; j <= 4; j = j + 1) {
        let id = floor(projected/pitch) + f32(j);
        let s = hash(vec2f(id, seed));
        let root = (id + .85*s)*pitch;
        if (root < 0.0 || root > len) { continue; }
        let base = a + axis*root;
        let strength = .36 + .75*noise2(vec2f(root*3.8, seed));
        let growth = radius*(1.1 + 8.8*s)*strength;
        let off = p - base;
        let h = dot(off, wind)/growth;
        let k = clamp(h, 0.0, 1.0);
        let v = dot(off, crosswind) - radius*(s-.38)*k*k*2.6;
        let grain = fbm(p*65.0 + id);
        let scale = radius*(.52 + .69*s)*(1.12 + .32*sin(4.2*k) - .61*k);
        // Stacked lobes sometimes terminate in two blunt, offset feathers.
        let cleft = exp(-pow(abs(v/scale - .16)*4.0, 2.0));
        let cap = (h-1.0)*growth + .90*abs(v) - .43*v
                  + radius*cleft*(.45 + .72*s)*smoothstep(.51,.82,s);
        var d = max(max(abs(v)-scale, cap), -h*growth - radius*.52);
        d = d + radius*(.46*(grain-.48) + .19*(noise2(p*153.0)-.5));
        let facet = clamp(v/max(.001, scale), -1.0, 1.0);
        let folded = abs(fract(3.4*facet + 1.6*k + grain*.8) - .5);
        let light = clamp(.41 - .42*facet + .35*k + .47*(grain-.5) + .24*folded, 0.0, 1.0);
        var frost = mix(vec3f(.30,.42,.45), vec3f(.96,.97,.91), light);
        frost = frost*(.86 + .14*smoothstep(-.12,.23,h));
        color = mix(color, frost, edgeMask(d, softness));
    }
    return color;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let aa = fwidth(p.x)*1.15;
    var c = mix(woods(p*.87 + vec2f(.5,-.52)), vec3f(.53,.61,.63), .25);
    c = branch(c,p,vec2f(-1.44,-1.31),vec2f(.14,1.20),.032,24.3,.009);
    c = branch(c,p,vec2f(-.06,-.15),vec2f(1.28,.48),.037,13.4,aa);
    c = branch(c,p,vec2f(-.43,-.66),vec2f(-.44,.47),.032,8.2,aa);
    c = branch(c,p,vec2f(-.85,-1.35),vec2f(.92,1.34),.073,5.8,aa);
    return finish(c);
}
