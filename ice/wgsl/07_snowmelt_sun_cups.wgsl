// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-ice-lib-07-snowmelt-sun-cups
// Ablation hollows in granular spring snow on a rolling alpine slope.
// Ported from ice/lib/07_snowmelt_sun_cups.glsl.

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

fn terrain(p: vec2f) -> f32 {
    var q = p*2.8;
    q = q + .46*vec2f(noise2(q*.64), noise2(q*.64 + 5.1));
    var basin = 4.0;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = floor(q) + vec2f(f32(i), f32(j));
            let center = id + .5 + .76*(vec2f(hash(id+1.3),hash(id+3.8))-.5);
            var d = q - center;
            d.x = d.x + .19*d.y;
            let curve = dot(d,d)*(.83 + .35*hash(id+4.6));
            let blend = max(.0, .11 - abs(basin-curve))/.11;
            basin = min(basin, curve) - .0275*blend*blend;
        }
    }
    let rolling = .126*sin(1.26*p.x + .49*p.y) + .074*sin(2.3*p.y - .67*p.x);
    return rolling + .183*(1.0 - exp(-3.6*basin)) + .0065*noise2(p*26.0);
}
fn trace(ro: vec3f, rd: vec3f) -> f32 {
    var t = (.53 - ro.z)/rd.z;
    for (var i: i32 = 0; i < 43; i = i + 1) {
        let p = ro + t*rd;
        let gap = p.z - terrain(p.xy);
        if (gap < .0018) { break; }
        t = t + max(.001, gap/(.85 - rd.z));
    }
    return t;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = sceneCoord(frag_coord);
    let ro = vec3f(.16, -1.8, 1.12);
    let rd = normalize(vec3f(.60*uv.x, 1.1, -.80 + .32*uv.y));
    var c: vec3f;
    if (rd.z > -.04) {
        c = vec3f(.76,.84,.88);
    } else {
        let t = trace(ro,rd);
        let p = ro + t*rd;
        let e = max(.002, min(.015, .0009*t));
        let h = terrain(p.xy);
        let n = normalize(vec3f(
            terrain(p.xy-vec2f(e,0.0)) - terrain(p.xy+vec2f(e,0.0)),
            terrain(p.xy-vec2f(0.0,e)) - terrain(p.xy+vec2f(0.0,e)),
            2.0*e));
        let sun = normalize(vec3f(-.68,.42,.49));
        var visibility = 1.0;
        for (var i: i32 = 1; i <= 7; i = i + 1) {
            let stepLength = .030*f32(i)*f32(i)*.52;
            let clearance = h + .008 + sun.z*stepLength
                          - terrain(p.xy + sun.xy*stepLength);
            visibility = min(visibility, smoothstep(-.018,.023,clearance));
        }
        let localDepth = h - .126*sin(1.26*p.x+.49*p.y) - .074*sin(2.3*p.y-.67*p.x);
        let snowGrain = fbm(p.xy*118.0);
        let light = max(dot(sun,n),0.0)*visibility;
        let shade = mix(vec3f(.47,.61,.73), vec3f(.61,.72,.79),
                        smoothstep(.0,.14,localDepth));
        var snow = shade + vec3f(.39,.30,.19)*light + .048*light;
        let dirt = smoothstep(.64,.83, snowGrain + .13*noise2(p.xy*23.0))
                 * smoothstep(.22,.67, noise2(p.xy*2.2))
                 * (1.0 - smoothstep(.022,.082, localDepth));
        snow = snow*(1.0 - .33*dirt);
        snow = snow + .051*(snowGrain-.5) + .075*light*pow(noise2(p.xy*213.0),7.0);
        c = snow;
    }
    return finish(c);
}
