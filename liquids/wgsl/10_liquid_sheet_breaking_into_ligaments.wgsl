// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-10-liquid-sheet-breaking-into-ligaments
// Two colliding jets spread into a backlit sheet, retracting rims and spray.
// Ported from liquids/lib/10_liquid_sheet_breaking_into_ligaments.glsl.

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

const PI: f32 = 3.14159265;
fn hash(p: vec2f) -> f32 {
    var q: vec3f = fract(p.xyx*vec3f(.1031,.1030,.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y)*q.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f*f*(3.0 - 2.0*f);
    return mix(mix(hash(i), hash(i + vec2f(1.0,0.0)), f.x),
               mix(hash(i + vec2f(0.0,1.0)), hash(i + 1.0), f.x), f.y);
}
fn terrain(p: vec2f) -> f32 {
    let m = mat2x2f(1.62,1.19,-1.19,1.62);
    return .54*noise2(p) + .27*noise2(m*p + 7.1) + .13*noise2(m*m*p + 19.0)
         + .06*noise2(m*m*m*p - 8.3);
}

fn studio(d: vec3f) -> vec3f {
    let c = mix(vec3f(.055,.093,.102), vec3f(.48,.61,.62), smoothstep(-.76,.87,d.y));
    let panel = smoothstep(-.8,-.76,d.x)*(1.0 - smoothstep(-.33,-.28,d.x))
              * smoothstep(-.1,-.04,d.y)*(1.0 - smoothstep(.88,.93,d.y));
    let strip = exp(-20.0*abs(d.x - .68 - .13*d.y))*smoothstep(-.55,.20,d.y);
    return c + vec3f(1.0,.94,.79)*panel + vec3f(.65,.81,.91)*strip;
}

fn backdrop(p: vec2f) -> vec3f {
    let light = exp(-.83*dot(p - vec2f(-.48,.20), p - vec2f(-.48,.20)));
    let shadow = .12*exp(-5.4*abs(p.x - .72 + .20*p.y));
    return mix(vec3f(.42,.52,.55), vec3f(.94,.92,.81), .26 + .68*light - shadow);
}
fn edgeRadius(a: f32, t: f32) -> f32 {
    return .89 + .14*a + .21*cos(a*1.35) + .055*sin(3.5*a + .7*t)
         + .029*sin(12.0*a - 1.3*t + .6*sin(3.0*a));
}
fn curtain(p: vec2f, t: f32) -> f32 {
    let r = length(p);
    let a = atan2(p.x, -p.y + .00001);
    let rim = edgeRadius(a,t) + .029*(terrain(13.0*p + .32*t) - .5);
    let spread = 1.00 + .095*sin(3.6*r + .46*t) - .09*smoothstep(.68,1.18,r);
    let side = (abs(a) - spread)*r;
    let corner = max(.11 - abs(r - rim - side), 0.0)/.11;
    let shape = max(r - rim, side) + .0275*corner*corner;
    // Expanding perforations are convected outward. Stretch the local cells
    // along material trajectories before measuring their rounded apertures.
    var uv = vec2f(a*4.7 + .42*sin(7.0*r + 2.3*a - t),
                   (r - .18*t)*5.7 + .40*sin(3.2*a + .72*t));
    uv = uv + .37*vec2f(terrain(11.0*p - .22*t), terrain(8.0*p + .16*t));
    var holes = 10.0;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = floor(uv) + vec2f(f32(i),f32(j));
            let c = id + .23 + .54*vec2f(hash(id + 8.0), hash(id + 18.0));
            let radius = smoothstep(.49,.99,r)*(.085 + .42*hash(id + 4.0));
            let q = (uv - c)*vec2f(1.15,.78) + .13*vec2f(uv.y - c.y, 0.0);
            holes = min(holes, (length(q) - radius)*.155);
        }
    }
    return max(shape, -holes);
}
fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let ab = b - a;
    return length(p - a - ab*clamp(dot(p - a, ab)/dot(ab,ab), 0.0, 1.0));
}
fn sheetColor(p: vec2f, d: f32, t: f32) -> vec3f {
    let r = length(p);
    let angle = atan2(p.x, -p.y + .00001);
    let wave = 29.0*r - 6.0*t + 1.55*sin(4.0*angle + 1.6*r) + .9*terrain(9.0*p);
    let outward = p/max(r,.002);
    let across = vec2f(-outward.y, outward.x);
    let corrugation = .16*sin(wave) + .065*sin(1.74*wave + 2.5*angle);
    let slope = outward*corrugation + across*(.38*sin(3.0*angle) + .07*cos(13.0*angle - 1.6*t));
    let n = normalize(vec3f(-slope, 1.0));
    let ray = reflect(vec3f(0.0,0.0,-1.0), n);
    let bg = backdrop(p + vec2f(0.0,.66) + n.xy*.50);
    let rim = exp(-abs(d)/.0095);
    let strip = exp(-4.5*abs(ray.x + .54*ray.y - .11));
    let secondary = exp(-13.0*abs(ray.x - .31*ray.y + .45));
    var liquid = bg*vec3f(.93,.98,.99)*(.83 + .17*strip);
    liquid = liquid - vec3f(.27,.25,.23)*secondary;
    liquid = mix(liquid, vec3f(.15,.23,.25), .72*rim);
    liquid = liquid + vec3f(.18,.21,.19)*exp(-abs(d + .015)/.006)*(.3 + .7*strip);
    return liquid;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = sceneCoord(frag_coord);
    let t = u.time + 5.27;
    let p = uv - vec2f(-.025,.66);
    let aa = 2.0/min(u.res.x, u.res.y);
    let d = curtain(p,t);
    var strand = 10.0;
    var beads = 10.0;
    // Adjacent channels in the rim draw out to independent capillary threads.
    for (var j: i32 = -7; j <= 7; j = j + 1) {
        let id = f32(j);
        let theta = .117*id + .024*sin(id*5.2 + .8*t);
        let rim = edgeRadius(theta,t);
        let end = rim + .073 + .21*hash(vec2f(id,4.0));
        let dir = vec2f(sin(theta), -cos(theta));
        let tangent = vec2f(-dir.y, dir.x);
        let along = dot(p, dir);
        let arc = max(0.0, along - rim);
        let bend = .028*sin(10.0*along + id + .8*t) + arc*arc*.95*sin(.7*id + t);
        let x = dot(p, tangent) - bend;
        let s = clamp((along - rim)/(end - rim), 0.0, 1.0);
        let width = mix(.026, .007, pow(s,.43)) + .003*sin(39.0*along - 5.0*t + id);
        let axial = along - clamp(along, rim - .15, end);
        var root = length(vec2f(x, axial)) - width;
        root = min(root, length(vec2f(x, along - end)) - .012);
        strand = min(strand, root);
        for (var k: i32 = 0; k < 3; k = k + 1) {
            let life = fract(.93*t + hash(vec2f(id,f32(k))) + .35*f32(k));
            let birth = t - life/.93;
            let th = .117*id + .024*sin(id*5.2 + .8*birth);
            let v = vec2f(sin(th), -cos(th));
            let start = edgeRadius(th, birth) + .073 + .21*hash(vec2f(id,4.0));
            let tangentAtBirth = vec2f(-v.y, v.x);
            let reach = .073 + .21*hash(vec2f(id,4.0));
            let offset = .028*sin(10.0*start + id + .8*birth) + reach*reach*.95*sin(.7*id + birth);
            let pos = v*(start + .016 + .35*life) + tangentAtBirth*offset + vec2f(0.0, -.16*life*life);
            let beadRadius = (.006 + .009*hash(vec2f(id,f32(k) + 2.0)))*(1.0 - .51*life);
            beads = min(beads, length((p - pos)*vec2f(1.0,.88)) - beadRadius);
        }
    }
    let streams = min(segment(p, vec2f(-1.07,1.61), vec2f(0.0)), segment(p, vec2f(1.12,1.61), vec2f(0.0))) - .030;
    let threads = min(strand, min(streams, beads));
    let blend = max(.028 - abs(threads - d), 0.0)/.028;
    let allWater = min(d, threads) - .007*blend*blend;
    var col = sheetColor(p, d, t);
    let cordSlope = vec2f(dpdx(threads), -dpdy(threads))/aa;
    if (threads < d + .024) {
        let tubeScale = select(.015, .030, streams < min(strand, beads));
        let dist = clamp(1.0 + threads/tubeScale, 0.0, 1.0);
        let grad = cordSlope;
        let normal = normalize(vec3f(grad*dist, sqrt(max(.0001, 1.0 - dist*dist))));
        let refl = reflect(vec3f(0.0,0.0,-1.0), normal);
        let darkEdge = smoothstep(.49,1.0,dist);
        var cord = mix(backdrop(uv + normal.xy*.25)*.93, vec3f(.20,.28,.29), darkEdge*.84);
        cord = cord + vec3f(.43,.47,.40)*exp(-12.0*abs(refl.x + .37*refl.y + .39));
        col = mix(col, cord, smoothstep(-.012,.028, d - threads)*smoothstep(-.11,-.015,d));
    }
    return finish(mix(backdrop(uv), col, 1.0 - smoothstep(-aa, aa, allWater)));
}
