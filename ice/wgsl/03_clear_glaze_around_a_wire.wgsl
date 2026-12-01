// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-ice-lib-03-clear-glaze-around-a-wire
// Freezing rain on galvanized strand. The jacket lenses the wire and woodland.
// Ported from ice/lib/03_clear_glaze_around_a_wire.glsl.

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
fn rotate2(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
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

fn lowerEdge(x: f32) -> f32 {
    var thickness = .115 + .051*noise2(vec2f(4.1*x,7.6));
    thickness = thickness + .27*exp(-sq((x+.46)/.115)) + .105*exp(-sq((x-.24)/.092));
    thickness = thickness + .20*exp(-sq((x-.78)/.12));
    return -thickness;
}
fn upperEdge(x: f32) -> f32 { return .128 + .025*noise2(vec2f(x*6.0,2.0)); }
fn iceDepth(p: vec2f) -> f32 {
    let low = lowerEdge(p.x);
    let top = upperEdge(p.x);
    let v = (2.0*p.y - top - low)/(top - low);
    return (.134 + .020*sin(p.x*7.0))*sqrt(max(0.0, 1.0 - v*v));
}
fn galvanized(hit: vec3f, incident: vec3f) -> vec3f {
    let angle = atan2(hit.z, hit.y);
    let helix = angle + 15.3*hit.x;
    let ridge = cos(3.0*helix);
    let n = normalize(vec3f(.18*sin(3.0*helix),
                            hit.y/.037 + .28*sin(3.0*helix),
                            hit.z/.037));
    let flakes = fbm(hit.xy*141.0 + hit.z*30.0);
    let c = mix(vec3f(.105,.125,.129), vec3f(.52,.53,.49), .47 + .41*ridge + .1*flakes);
    return c*(.52 + .6*n.z)
         + .28*pow(max(dot(reflect(incident,n), normalize(vec3f(-.3,.55,.77))),0.0),19.0);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    var local = rotate2(-.24)*p;
    local.y = local.y - .025*local.x*local.x;
    let aa = fwidth(p.x);
    let low = lowerEdge(local.x);
    let top = upperEdge(local.x);
    let d = max(local.y-top, low-local.y);
    let bg = woods(p*.93 + vec2f(.3,-.24));
    var c: vec3f;
    if (d > aa) {
        c = bg;
    } else {
        let z = iceDepth(local);
        let e = .001;
        let n = normalize(vec3f(
            iceDepth(local-vec2f(e,0.0)) - iceDepth(local+vec2f(e,0.0)),
            iceDepth(local-vec2f(0.0,e)) - iceDepth(local+vec2f(0.0,e)),
            2.0*e));
        let incident = vec3f(0.0,0.0,-1.0);
        let refracted = refract_(incident, n, 1.0/1.31);
        let entry = vec3f(local, z);
        let exitPoint = entry + refracted*(1.70*z/max(.1, -refracted.z));
        let rearN = normalize(vec3f(
            iceDepth(exitPoint.xy-vec2f(e,0.0)) - iceDepth(exitPoint.xy+vec2f(e,0.0)),
            iceDepth(exitPoint.xy-vec2f(0.0,e)) - iceDepth(exitPoint.xy+vec2f(0.0,e)),
            -2.0*e));
        var outgoing = refract_(refracted, -rearN, 1.31);
        if (dot(outgoing,outgoing) < .001) { outgoing = reflect(refracted, rearN); }
        let offset = rotate2(.24)*(outgoing.xy + refracted.xy)*1.48;
        var through = woods(p*.93 + vec2f(.3,-.24) + offset)*vec3f(.96,1.015,1.025);
        // Intersect the metal core after refraction at the near ice wall.
        let oc = entry.yz;
        let rr = refracted.yz;
        let a = dot(rr,rr);
        let b = dot(oc,rr);
        let disc = b*b - a*(dot(oc,oc) - .034*.034);
        if (disc > 0.0) {
            let t = (-b - sqrt(disc))/a;
            if (t >= 0.0) { through = galvanized(entry + t*refracted, refracted); }
        }
        let grain = vec2f(local.x*83.0, local.y*109.0) + 6.6;
        let id = floor(grain);
        let off = fract(grain) - .5 - .47*(vec2f(hash(id),hash(id+3.0))-.5);
        let bubble = length(off)*1.2;
        let trapped = step(.93,hash(id+7.0))*smoothstep(.022,.11,-local.y);
        through = through + trapped*(.36*exp(-sq((bubble-.19)/.065))
                                     - .19*exp(-17.0*bubble*bubble));
        let fresnel = .024 + .84*pow(1.0-n.z,3.0);
        let reflectDir = reflect(incident, n);
        let reflection = woods(reflectDir.xy*2.6 + vec2f(-.2,.58));
        var ice = mix(through, reflection, fresnel);
        ice = ice + .31*exp(-sq((reflectDir.y-.81)/.13))
                        *(.35 + .65*noise2(vec2f(local.x*3.0,2.0)));
        ice = ice + .36*pow(max(dot(reflectDir, normalize(vec3f(-.27,.78,.56))),0.0),63.0);
        c = mix(bg, ice, edgeMask(d,aa));
    }
    return finish(c);
}
