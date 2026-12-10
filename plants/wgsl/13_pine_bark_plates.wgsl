// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-13-pine-bark-plates
// Mature ponderosa pine bark with fissured, exfoliating plates.
// Ported from plants/lib/13_pine_bark_plates.glsl.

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

fn pixel() -> f32 { return 2.0 / min(u.res.x, u.res.y); }
fn hash(p: vec2f) -> f32 {
    var q: vec3f = fract(p.xyx * vec3f(.1031,.1030,.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2f(1.0,0.0)), f.x),
               mix(hash(i + vec2f(0.0,1.0)), hash(i + 1.0), f.x), f.y);
}
fn fbm(p: vec2f) -> f32 {
    return .56*noise2(p) + .28*noise2(p*2.07 + 11.0) + .16*noise2(p*4.13 - 5.0);
}
fn bump(height: f32) -> vec3f {
    return normalize(vec3f(-dpdx(height)/pixel(), dpdy(height)/pixel(), 1.0));
}

struct Plate { gap: f32, local: vec2f, id: vec2f };
fn fracture(g: vec2f) -> Plate {
    var a = 9.0;
    var b = 9.0;
    var chosen = vec2f(0.0);
    var loc = vec2f(0.0);
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = floor(g) + vec2f(f32(i),f32(j));
            let v = g - id - .5 - .71*(vec2f(hash(id), hash(id + 7.0)) - .5);
            let d = dot(v,v);
            if (d < a) {
                b = a;
                a = d;
                chosen = id;
                loc = v;
            } else {
                b = min(b, d);
            }
        }
    }
    return Plate((b - a)/max(.35, sqrt(b) + sqrt(a)), loc, chosen);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    var g = p*vec2f(3.15,1.63);
    g = g + vec2f(.35*sin(3.3*p.y) + .78*(fbm(p*vec2f(5.0,3.0)) - .5),
                  .60*(fbm(p*6.0 + 4.0) - .5));
    let block = fracture(g);
    let wood = vec2f(p.x + .07*sin(5.0*p.y + block.id.x), p.y);
    let fibre = fbm(wood*vec2f(33.0,7.0));
    let grain = fbm(p*115.0);
    // Nested shear fractures terminate inside the older, larger plate.
    let flake = fracture(g*vec2f(2.4,2.9) + .30*fibre + block.id*.3);
    let edge = block.gap - .039 - .051*(fibre - .5);
    let depth = smoothstep(-.028,.15,edge);
    let stepHeight = smoothstep(.002,.12, flake.gap + .025*(fibre - .5));
    var crown = .036*depth + .011*depth*stepHeight + .007*depth*fibre;
    crown = crown + .0025*depth*fbm(wood*vec2f(53.0,9.0));
    crown = crown + .012*depth*clamp(-block.local.x + .4*block.local.y, -1.0, 1.0);
    let n = bump(crown);
    let illumination = max(0.0, dot(n, normalize(vec3f(-.59,.56,.58))));
    let age = hash(block.id + 22.0);
    let scaleAge = hash(flake.id + 2.0);
    let old = mix(vec3f(.40,.235,.155), vec3f(.70,.434,.246), age);
    let exposed = mix(vec3f(.64,.285,.135), vec3f(.81,.51,.28), scaleAge);
    var face = mix(old, exposed, (.24 + .46*scaleAge)*stepHeight);
    let stria = fbm(wood*vec2f(112.0,17.0) + block.id);
    let fibreSplit = smoothstep(.61,.77,stria)*smoothstep(.12,.32,edge);
    face = face*(.62 + .29*fibre + .27*grain + .18*stria - .23*fibreSplit);
    // Cracks contain warm, rough fibre and a darker occluded core.
    let crevice = mix(vec3f(.079,.057,.050), vec3f(.30,.168,.103), fibre*grain*1.6);
    face = mix(crevice, face, smoothstep(-.013,.075,edge));
    let slough = fbm(g*vec2f(6.0,3.0) + fibre);
    face = mix(face, vec3f(.57,.401,.275)*(.70 + .36*stria), .26*smoothstep(.38,.76,slough)*depth);
    face = face*(.48 + .69*illumination + .07*depth);
    face = face + vec3f(.097,.067,.037)*exp(-34.0*abs(flake.gap - .09))*depth*stepHeight;
    return finish(face*(.98 - .045*dot(p,p)));
}
