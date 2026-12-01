// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-ice-lib-08-penitente-spikes
// High-altitude penitente field, looking obliquely across eroded ice blades.
// Ported from ice/lib/08_penitente_spikes.glsl.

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
fn rotate2(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}

const sunlight: vec3f = vec3f(-.75, -.24, .616);
struct Hit { t: f32, normal: vec3f, local: vec3f, seed: f32 };
fn clipFace(ro: vec3f, rd: vec3f, norm: vec3f, limit: f32,
            nearT: ptr<function, f32>, farT: ptr<function, f32>,
            face: ptr<function, vec3f>) {
    let denom = dot(rd, norm);
    let dist = limit - dot(ro, norm);
    if (abs(denom) < .00001) {
        if (dist < 0.0) { *farT = -100.0; }
        return;
    }
    let t = dist/denom;
    if (denom < 0.0 && t > *nearT) { *nearT = t; *face = norm; }
    if (denom > 0.0) { *farT = min(*farT, t); }
}
// Inside the convex envelope, carve an irregular, concave-sided spire.
fn carved(local: vec3f, axes: vec2f, height: f32, seed: f32) -> f32 {
    let t = clamp(local.z/height, 0.0, 1.25);
    var q = local.xy/axes;
    q.x = q.x + .17*sin(4.3*t + 5.0*seed)*t;
    let breadth = max(.04, 1.0 - .90*t);
    let twisted = q.x + .12*sin(q.y*6.8 + 3.1*t + seed);
    let profile = sqrt(twisted*twisted + .74*q.y*q.y);
    let flute = .068*sin(q.y*12.0 + 3.1*t + seed) + .037*sin(15.0*q.x - 2.9*t);
    return profile + pow(t,.75) - 1.0 + flute*breadth;
}
fn blade(hit: Hit, ro: vec3f, rd: vec3f, id: vec2f) -> Hit {
    var h = hit;
    let seed = hash(id + 8.3);
    var center = id + .5 + .81*(vec2f(hash(id+1.9),hash(id+3.8))-.5);
    center.x = center.x + .29*sin(id.y*1.17 + id.x*.43);
    let spin = -.32 + .82*(seed-.5);
    let rotation = rotate2(spin);
    var org = vec3f(rotation*(ro.xy-center), ro.z);
    var ray = vec3f(rotation*rd.xy, rd.z);
    let height = .35 + 1.68*seed + .35*sin(id.x*.84 + id.y*.49);
    let wide = .23 + .25*hash(id+.91);
    let longSide = .47 + .23*hash(id+4.2);
    // The sun-facing lean shears every clipping plane consistently.
    let lean = vec2f(.17 + .34*seed, -.04 - .10*seed);
    org = vec3f(org.xy - lean*org.z, org.z);
    ray = vec3f(ray.xy - lean*ray.z, ray.z);
    var nearT = .0001;
    var farT = h.t;
    var face = vec3f(0.0,0.0,1.0);
    for (var i: i32 = 0; i < 7; i = i + 1) {
        let a = 6.283185*(f32(i) + .12*seed)/7.0;
        let direction = vec2f(cos(a)/wide, sin(a)/longSide);
        let plane = vec3f(direction, (.82 + .25*hash(id + f32(i)*2.6))/height);
        clipFace(org, ray, plane, 1.0, &nearT, &farT, &face);
    }
    clipFace(org, ray, vec3f(.45,-.28,1.0), height*(.85 + .14*seed), &nearT, &farT, &face);
    // A secondary scalloped facet truncates one side of the ridge.
    clipFace(org, ray, vec3f(-1.28,-.45,.65), height*.60, &nearT, &farT, &face);
    if (nearT >= farT || nearT >= h.t) { return h; }
    let axes = vec2f(wide, longSide);
    var t = nearT;
    var local = org + t*ray;
    var distanceToSurface = carved(local, axes, height, seed);
    for (var j: i32 = 0; j < 16; j = j + 1) {
        if (distanceToSurface < .006 || t >= farT) { break; }
        t = t + max(.002, distanceToSurface*wide*.65);
        local = org + t*ray;
        distanceToSurface = carved(local, axes, height, seed);
    }
    if (t >= farT || distanceToSurface > .02 || local.z < -.02) { return h; }
    nearT = t;
    if (t > .0011 && distanceToSurface > -.035) {
        let e = .003;
        face = vec3f(
            carved(local+vec3f(e,0.0,0.0),axes,height,seed) - carved(local-vec3f(e,0.0,0.0),axes,height,seed),
            carved(local+vec3f(0.0,e,0.0),axes,height,seed) - carved(local-vec3f(0.0,e,0.0),axes,height,seed),
            carved(local+vec3f(0.0,0.0,e),axes,height,seed) - carved(local-vec3f(0.0,0.0,e),axes,height,seed));
    }
    face.z = face.z - dot(face.xy, lean);
    h = Hit(nearT, normalize(vec3f(transpose(rotation)*face.xy, face.z)), local, seed);
    return h;
}
fn traceField(ro: vec3f, rd: vec3f, maximum: f32, steps: i32) -> Hit {
    var hit = Hit(maximum, vec3f(0.0,0.0,1.0), vec3f(0.0), -1.0);
    // Intersect bounded convex solids in consecutive depth bands.
    let row = floor(ro.y);
    for (var j: i32 = 0; j < 42; j = j + 1) {
        if (j >= steps) { break; }
        let idY = row + f32(j);
        let t = (idY + .5 - ro.y)/rd.y;
        if (t > hit.t + 2.5 || ro.z + t*rd.z > 4.1) { break; }
        let x = floor(ro.x + rd.x*t);
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            hit = blade(hit, ro, rd, vec2f(x + f32(i), idY));
        }
    }
    return hit;
}
fn horizon(rd: vec3f) -> vec3f {
    let uv = vec2f(rd.x/rd.y, rd.z/rd.y);
    let profile = .087 + .075*sin(6.2*uv.x + .6) + .073*fbm(vec2f(uv.x*14.0,2.0));
    let above = uv.y - profile;
    let sky = mix(vec3f(.67,.78,.83), vec3f(.16,.37,.59), smoothstep(.04,.53,uv.y));
    let rock = fbm(vec2f(uv.x*23.0 + uv.y*9.0, uv.y*44.0));
    let ravine = sin(33.0*uv.x + 11.0*uv.y + 3.6*noise2(uv*12.0));
    var mountain = mix(vec3f(.37,.41,.45), vec3f(.62,.56,.49), rock*.58 + .28 + .14*ravine);
    mountain = mix(mountain, vec3f(.80,.83,.83),
                   smoothstep(.64,.80, rock + .1*ravine + above*.66));
    return mix(mountain, sky, smoothstep(-.0015,.0015,above));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = sceneCoord(frag_coord);
    let ro = vec3f(.41, -2.53, 1.97);
    let rd = normalize(vec3f(uv.x*.67, 1.0, -.215 + .49*uv.y));
    let ground = select(90.0, -ro.z/rd.z, rd.z < -.001);
    var h = traceField(ro, rd, min(ground,45.0), 42);
    if (h.seed < 0.0 && ground > 44.0) { return finish(horizon(rd)); }
    let p = ro + h.t*rd;
    var n = h.normal;
    let grains = fbm(p.xy*17.0 + p.z*3.8);
    let channels = fbm(vec2f((p.x + .27*p.y - .21*p.z)*19.0, p.z*2.9));
    n = normalize(n + vec3f(.16*(channels-.5), .15*(grains-.5), 0.0));
    let sun = max(dot(n,sunlight), 0.0);
    // Nearby blades occlude direct light in the channels between them.
    var blocker = Hit(4.5, vec3f(0.0), vec3f(0.0), -1.0);
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -3; i <= 0; i = i + 1) {
            blocker = blade(blocker, p + .019*n, sunlight,
                            floor(p.xy) + vec2f(f32(i), f32(j)));
        }
    }
    let lit = select(.16, 1.0, blocker.seed < 0.0);
    let cavity = .71 + .29*smoothstep(.0,.90,p.z);
    var c = vec3f(.48,.61,.69)*cavity + vec3f(.49,.39,.27)*sun*lit;
    if (h.seed < 0.0) { c = mix(c, vec3f(.53,.54,.51), .36*fbm(p.xy*2.5)); }
    c = c + (.092*channels + .046*grains - .066)*cavity;
    c = mix(c, vec3f(.72,.77,.78), smoothstep(8.0,46.0,h.t)*.56);
    return finish(c);
}
