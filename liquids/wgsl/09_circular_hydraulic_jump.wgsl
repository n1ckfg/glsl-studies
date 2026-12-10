// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-09-circular-hydraulic-jump
// An impinging jet spreads across a cobalt-decorated porcelain basin.
// Ported from liquids/lib/09_circular_hydraulic_jump.glsl.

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
fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let dd = dot(n, i);
    let k = 1.0 - eta*eta*(1.0 - dd*dd);
    if (k < 0.0) { return vec3f(0.0); }
    return eta*i - (eta*dd + sqrt(k))*n;
}

fn studio(d: vec3f) -> vec3f {
    let c = mix(vec3f(.055,.093,.102), vec3f(.48,.61,.62), smoothstep(-.76,.87,d.y));
    let panel = smoothstep(-.8,-.76,d.x)*(1.0 - smoothstep(-.33,-.28,d.x))
              * smoothstep(-.1,-.04,d.y)*(1.0 - smoothstep(.88,.93,d.y));
    let strip = exp(-20.0*abs(d.x - .68 - .13*d.y))*smoothstep(-.55,.20,d.y);
    return c + vec3f(1.0,.94,.79)*panel + vec3f(.65,.81,.91)*strip;
}

fn jumpEdge(p: vec2f, t: f32) -> f32 {
    let v = p/max(length(p), .001);
    return .69 + .018*sin(4.1*t)*.6 + .030*(terrain(6.0*v + vec2f(.3*t,0.0)) - .5);
}
fn level(p: vec2f, t: f32) -> f32 {
    let r = length(p);
    let edge = r - jumpEdge(p,t);
    let a = atan2(p.y, p.x + .00001);
    let lip = .074*smoothstep(-.013,.027,edge);
    let eddy = (terrain(25.0*p + vec2f(.55*t,-.32*t)) - .45)*.074;
    let roll = exp(-pow(abs(edge - .039)/.060, 2.0));
    let outer = .023*terrain(7.0*p - .34*t) + .004*sin(29.0*edge + 3.0*sin(3.0*a) - 2.3*t);
    let inner = .0015*sin(46.0*r - 7.0*t + 1.1*sin(4.0*a))*exp(-4.0*r);
    return .012 + lip + roll*(.032 + eddy) + mix(inner, outer, smoothstep(-.012,.09,edge))
         + .042*exp(-r/.062);
}
fn paintedLine(d: f32, w: f32) -> f32 {
    let aa = max(.0014, min(.009, fwidth(d))*.65);
    return 1.0 - smoothstep(w - aa, w + aa, abs(d));
}
fn glaze(p: vec2f) -> vec3f {
    // Underglaze petals and brush rings are fixed to the ceramic under the film.
    let q = p - vec2f(.19,.12);
    let r = length(q);
    let a = atan2(q.y, q.x + .00001);
    let pigment = .72 + .24*terrain(33.0*p);
    let brush = .0018*(noise2(p*92.0) - .5);
    let rings = paintedLine(r - 1.14 + brush, .010) + paintedLine(r - 1.107 + brush, .0035);
    let petal = abs(sin(4.0*a + .20));
    let flower = .13 + .24*petal;
    var motif = paintedLine(r - flower + brush, .007) + .55*paintedLine(r - .84*flower, .003);
    motif = motif + .65*paintedLine(r - .070, .006);
    let dots = length(vec2f((r - .42)*20.0, sin(8.0*a)*2.2));
    motif = motif + 1.0 - smoothstep(.14,.23,dots);
    let ivory = mix(vec3f(.75,.74,.65), vec3f(.93,.91,.78), .45 + .28*terrain(5.0*p));
    return mix(ivory, vec3f(.11,.25,.36), clamp(motif + rings,0.0,1.0)*pigment);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = sceneCoord(frag_coord);
    let t = u.time + 4.77;
    let screen = uv + vec2f(.10,.13);
    var p = screen/vec2f(1.0,.65);
    // Find the frontmost contact along the oblique sight line. A steep roller
    // can overlap the thin film behind it in projection.
    var upper = .21;
    var lower = 0.0;
    for (var stepIndex: i32 = 1; stepIndex <= 18; stepIndex = stepIndex + 1) {
        let z = .21*(1.0 - f32(stepIndex)/18.0);
        let candidate = vec2f(screen.x, (screen.y - .76*z)/.65);
        if (z <= level(candidate, t)) { lower = z; break; }
        upper = z;
    }
    for (var stepIndex: i32 = 0; stepIndex < 5; stepIndex = stepIndex + 1) {
        let z = .5*(lower + upper);
        let candidate = vec2f(screen.x, (screen.y - .76*z)/.65);
        if (z <= level(candidate, t)) { lower = z; } else { upper = z; }
    }
    p = vec2f(p.x, (screen.y - .76*.5*(lower + upper))/.65);
    let h = level(p, t);
    let r = length(p);
    let d = r - jumpEdge(p, t);
    let e = vec2f(.0028, 0.0);
    let g = vec2f(level(p + e, t) - level(p - e, t), level(p + e.yx, t) - level(p - e.yx, t))/.0056;
    let n = normalize(vec3f(-g, 1.0));
    let view = normalize(vec3f(0.0,-.77,.64));
    let ray = refract_(-view, n, 1.0/1.333);
    let footprint = p + ray.xy*h/max(.17, -ray.z);
    let shear = sin(39.0*atan2(p.y, p.x + .00001) + 2.0*sin(13.0*r - 4.0*t) + 2.1*terrain(9.0*p));
    let glancing = .020*shear*smoothstep(.08,.27,r)*(1.0 - smoothstep(-.13,0.0,d));
    var col = glaze(footprint + glancing*.026)*mix(vec3f(.96,.98,.95), vec3f(.70,.83,.83), smoothstep(.02,.11,h));
    let refl = reflect(-view, n);
    let fres = .035 + .65*pow(1.0 - clamp(dot(n,view),0.0,1.0), 4.0);
    col = mix(col, studio(vec3f(refl.x, refl.z, refl.y)), fres);
    col = col + vec3f(.8,.9,.83)*glancing;
    let roller = exp(-pow(abs(d - .034)/.054, 2.0));
    let turbulence = terrain(60.0*p + vec2f(.8*t,-.61*t));
    let bubbles = roller*smoothstep(.39,.70,turbulence)*.85;
    col = mix(col, vec3f(.95,.96,.89), bubbles);
    // A rolled ceramic rim casts a soft contact shadow onto the slate worktop.
    let bowlPos = screen/vec2f(1.0,.65) - vec2f(.16,.08);
    let bowlRadius = length(bowlPos);
    let rim = length(p - vec2f(.19,.12));
    col = col*(.78 + .22*(1.0 - smoothstep(.98,1.55,rim)));
    let bevel = smoothstep(1.12,1.32,bowlRadius);
    col = mix(col, vec3f(.80,.80,.71)*(.84 + .14*cos(atan2(bowlPos.y, bowlPos.x) + 1.0)), .72*bevel);
    col = col + vec3f(.16,.16,.12)*exp(-abs(bowlRadius - 1.30)/.012);
    var slate = mix(vec3f(.19,.19,.18), vec3f(.35,.33,.28), terrain(14.0*screen));
    slate = slate*(.63 + .37*smoothstep(1.32,1.47, length(bowlPos - vec2f(.025,-.054))));
    col = mix(col, slate, smoothstep(1.326,1.334,bowlRadius));
    // Vertical jet. Fresnel, axial corrugations and the expanded root meet the film.
    let j = screen - vec2f(0.0,.032);
    let radius = .038 + .019*clamp(j.y,0.0,1.0) + .060*exp(-max(0.0, j.y)/.036);
    let axis = .004*sin(16.0*j.y - 7.0*t)*(.4 + .6*smoothstep(.02,.56,j.y));
    let across = (j.x - axis)/radius;
    let front = sqrt(max(0.0, 1.0 - across*across));
    let jet = max(abs(j.x - axis) - radius, -j.y - .022*front);
    let jetN = normalize(vec3f(across, .09*cos(19.0*j.y - 7.0*t), front));
    let jr = reflect(vec3f(0.0,0.0,-1.0), jetN);
    let distorted = mix(glaze(vec2f(-.22*across, p.y + .24*front)), studio(jr), smoothstep(.02,.87,j.y));
    var jetCol = mix(distorted, studio(jr), .27 + .55*pow(1.0 - front, 2.0));
    jetCol = jetCol*vec3f(.84,.92,.92)*(.83 + .17*front);
    jetCol = jetCol + vec3f(.46,.57,.52)*exp(-20.0*abs(across + .42 + .09*sin(17.0*j.y - 7.0*t)));
    let aa = max(fwidth(jet), .0015);
    return finish(mix(col, jetCol, 1.0 - smoothstep(-aa, aa, jet)));
}
