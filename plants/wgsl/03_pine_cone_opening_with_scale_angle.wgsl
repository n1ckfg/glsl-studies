// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-03-pine-cone-opening-with-scale-angle
// Pine seed cone | helically inserted, hinged woody scales with exposed apophyses.
// Ported from plants/lib/03_pine_cone_opening_with_scale_angle.glsl.
// GLSL optional uOpen is mapped to the standard uniform block's u.open.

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
const TAU: f32 = 6.28318531;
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
    let turn = mat2x2f(.8,.6,-.6,.8);
    return .55*noise2(p) + .27*noise2(turn*p*2.13 + 5.0)
         + .13*noise2(p*4.57 - 9.0) + .05*noise2(turn*p*9.12);
}
fn gauss(x: f32) -> f32 { return exp(-x*x); }
fn cross2(a: vec2f, b: vec2f) -> f32 { return a.x*b.y - a.y*b.x; }
fn pixel() -> f32 { return 2.0/min(u.res.x, u.res.y); }

struct Hit { z: f32, normal: vec3f, uv: vec2f, id: f32, seed: f32 };
fn blank() -> Hit { return Hit(-100.0, vec3f(0.0,0.0,1.0), vec2f(0.0), 0.0, 0.0); }
fn project(p: vec3f, pitch: f32) -> vec3f {
    let c = cos(pitch);
    let s = sin(pitch);
    return vec3f(p.x, p.y*c - p.z*s, p.y*s + p.z*c);
}
fn tube(h: ptr<function, Hit>, p: vec2f, a: vec3f, b: vec3f, ra: f32, rb: f32, id: f32, seed: f32) {
    let ba = b - a;
    let length3 = max(length(ba), 1e-7);
    let along = ba/length3;
    let w = vec3f(p - a.xy, 0.0);
    let fromA = dot(w, along);
    let taper = (rb - ra)/length3;
    let r = ra + taper*fromA;
    let transverse = w - along*fromA;
    let ray = vec3f(0.0,0.0,1.0) - along*along.z;
    let slope = taper*along.z;
    let A = dot(ray,ray) - slope*slope;
    let B = dot(transverse,ray) - r*slope;
    let C = dot(transverse,transverse) - r*r;
    let disc = B*B - A*C;
    if (disc >= 0.0 && A > .00001) {
        let dz = (-B + sqrt(disc))/A;
        let s = fromA + dz*along.z;
        if (s >= 0.0 && s <= length3 && a.z + dz > (*h).z) {
            let local = w + vec3f(0.0,0.0,dz) - along*s;
            let n = normalize(local - along*(ra + taper*s)*taper);
            *h = Hit(a.z + dz, n, vec2f(s/length3, atan2(n.x,n.z)), id, seed);
        }
    }
    for (var i: i32 = 0; i < 2; i = i + 1) {
        let center = select(b, a, i == 0);
        let radius = select(rb, ra, i == 0);
        let off = p - center.xy;
        let cap = radius*radius - dot(off,off);
        if (cap <= 0.0) { continue; }
        let dz = sqrt(cap);
        let normal = vec3f(off, dz)/max(radius, 1e-8);
        let axial = dot(normal, along);
        if ((i == 0 && axial > 0.0) || (i == 1 && axial < 0.0)) { continue; }
        if (center.z + dz > (*h).z) {
            *h = Hit(center.z + dz, normal, vec2f(f32(i), atan2(normal.x,normal.z)), id, seed);
        }
    }
}
struct Vertex { pos: vec3f, uv: vec2f };
fn triangle(h: ptr<function, Hit>, p: vec2f, a: Vertex, b: Vertex, c: Vertex, id: f32, seed: f32) {
    let ab = b.pos.xy - a.pos.xy;
    let ac = c.pos.xy - a.pos.xy;
    let det = cross2(ab,ac);
    if (abs(det) < 1e-8) { return; }
    let ap = p - a.pos.xy;
    let u_ = cross2(ap,ac)/det;
    let v = cross2(ab,ap)/det;
    let w = 1.0 - u_ - v;
    if (min(w, min(u_,v)) < 0.0) { return; }
    let z = w*a.pos.z + u_*b.pos.z + v*c.pos.z;
    if (z <= (*h).z) { return; }
    let n = normalize(cross(b.pos - a.pos, c.pos - a.pos))*sign(det);
    *h = Hit(z, n, w*a.uv + u_*b.uv + v*c.uv, id, seed);
}
fn backdrop(p: vec2f, dark: vec3f, light: vec3f, seed: f32) -> vec3f {
    // Defocused canopy gaps and out-of-focus branches at two depth planes.
    let q = mat2x2f(.8,.6,-.6,.8)*p + seed;
    let shade = .48*noise2(q*1.25) + .34*noise2(p*2.7 - seed) + .18*noise2(q*5.3 + 6.0);
    var c = mix(dark, light, smoothstep(.25,.77,shade));
    for (var i: i32 = 0; i < 8; i = i + 1) {
        let k = f32(i);
        let r = hash(vec2f(k,seed));
        let x = -1.9 + .48*k + .37*r + (.18 - r*.59)*p.y + .026*sin(4.0*p.y + k);
        c = mix(c, dark, .22*gauss((p.x - x)/(.027 + .073*r)));
    }
    let grid = q*3.1;
    let cell = floor(grid);
    let d = fract(grid) - .24 - .50*vec2f(hash(cell), hash(cell + 13.0));
    let bokeh = 1.0 - smoothstep(.085,.215,length(d));
    c = c + vec3f(.078,.075,.049)*bokeh*smoothstep(.52,.90,hash(cell + 9.0))*(.35 + .65*shade);
    return c;
}
fn lit(albedo: vec3f, n: vec3f, gloss: f32, power: f32) -> vec3f {
    let key = normalize(vec3f(-.57,.68,.62));
    let diffuse = max(dot(n,key), 0.0);
    let sky = .45 + .16*n.y;
    let spec = pow(max(dot(n, normalize(key + vec3f(0.0,0.0,1.0))), 0.0), power);
    return albedo*(sky + vec3f(.66,.59,.49)*diffuse + .10*max(-n.x,0.0))
          + vec3f(1.0,.91,.73)*gloss*spec;
}

fn scalePoint(t: f32, section: f32, az: f32, y: f32, len: f32, angle: f32, form: f32) -> Vertex {
    let u_ = sin(section);
    let radial = vec3f(sin(az), 0.0, cos(az));
    let side = vec3f(cos(az), 0.0, -sin(az));
    // Bend is gradual from the hinge. The thick distal shield faces outward
    // even when the long lamina is pressed close to the cone axis.
    let bend = angle + .17*t;
    let dir = radial*sin(bend) + vec3f(0.0,cos(bend),0.0);
    let outward = radial*cos(bend) - vec3f(0.0,sin(bend),0.0);
    let wing = (.21 + .79*smoothstep(0.0,.58,t))*(1.0 - .74*smoothstep(.77,1.0,t));
    let width = (.093 + .073*form)*wing*(.95 + .065*sin(az*7.0 + y*4.0));
    let shield = .043*gauss((t - .79)/.17)*(1.0 - .82*abs(u_));
    let cup = .018*t*(1.0 - u_*u_);
    let hinge = mix(.070, .004, clamp((y + .59)/1.15, 0.0, 1.0));
    var p = radial*hinge + vec3f(0.0,y,0.0) + dir*(len*t);
    // Close the lamina with an elliptical cross-section. The shield is
    // thickest at the distal end and the woody base joins the central axis.
    let thickness = (.006 + .022*gauss((t - .78)/.23))*(1.0 - .91*smoothstep(.88,1.0,t));
    p = p + side*(width*u_) + outward*(shield + cup + thickness*cos(section));
    return Vertex(project(p, .12), vec2f(section,t));
}
fn specimen(p: vec2f) -> Hit {
    var h = blank();
    tube(&h, p, vec3f(-1.7,-1.35,-.32), vec3f(-.25,-.78,-.19), .069, .047, 1.0, .3);
    tube(&h, p, vec3f(-.25,-.78,-.19), vec3f(-.105,-.665,-.12), .047, .050, 1.0, .1);
    tube(&h, p, vec3f(-.105,-.665,-.12), vec3f(.005,-.46,-.015), .050, .061, 1.0, .1);
    tube(&h, p, project(vec3f(0.0,-.59,0.0), .12), project(vec3f(0.0,.56,0.0), .12), .087, .008, 1.0, .6);
    if (abs(p.x) > .66 || abs(p.y) > .83) { return h; }
    let open = pow(smoothstep(-1.0,1.0,u.open), 1.32);
    for (var i: i32 = 0; i < 71; i = i + 1) {
        let j = f32(i);
        let s = (j + .5)/71.0;
        let y = mix(-.59,.56,s);
        let form = pow(max(.01, sin(PI*s)), .66)*(1.17 - .34*s);
        let az = j*2.399963 + .34;
        let len = .142 + .312*form;
        let angle = mix(.38 + .12*(1.0 - s), 1.03 + .30*(1.0 - s), open);
        let lo = y - .13;
        let hi = y + .11 + len*cos(angle);
        if (p.y < lo || p.y > hi) { continue; }
        let extent = .14 + len*sin(angle + .17) + .08;
        if (abs(p.x) > extent) { continue; }
        // The width peaks before the tip to produce the polygonal scale boss.
        for (var row: i32 = 0; row < 8; row = row + 1) {
            let a = f32(row)/8.0;
            let b = f32(row + 1)/8.0;
            for (var k: i32 = 0; k < 10; k = k + 1) {
                let l = -PI + TAU*f32(k)/10.0;
                let r = l + TAU/10.0;
                let v0 = scalePoint(a, l, az, y, len, angle, form);
                let v1 = scalePoint(a, r, az, y, len, angle, form);
                let v2 = scalePoint(b, r, az, y, len, angle, form);
                let v3 = scalePoint(b, l, az, y, len, angle, form);
                triangle(&h, p, v0, v1, v2, 2.0, s);
                triangle(&h, p, v0, v2, v3, 2.0, s);
            }
        }
    }
    return h;
}
fn coneColor(p: vec2f) -> vec3f {
    let h = specimen(p);
    if (h.id == 0.0) { return backdrop(p, vec3f(.105,.148,.146), vec3f(.53,.535,.389), 19.0); }
    if (h.id == 1.0) {
        let grain = fbm(p*vec2f(23.0,83.0));
        return lit(mix(vec3f(.19,.139,.101), vec3f(.40,.30,.19), grain), h.normal, .035, 14.0);
    }
    let t = h.uv.y;
    let section = h.uv.x;
    let u_ = sin(section);
    let fiber = fbm(vec2f(u_*34.0 + 1.7*t, t*8.0) + h.seed*231.0);
    let shield = smoothstep(.64,.81,t + .062*abs(u_));
    let umbo = gauss((t - .80)/.058)*gauss(u_/.35);
    let lamina = mix(vec3f(.26,.151,.086), vec3f(.55,.333,.179), .43*t + .50*fiber);
    let face = mix(vec3f(.48,.306,.197), vec3f(.72,.53,.357), fiber);
    var wood = mix(lamina, face, shield);
    let pith = fbm(p*94.0 + h.seed*83.0);
    wood = mix(wood, vec3f(.56,.42,.30)*(.79 + .42*pith), shield*.53);
    wood = wood*(1.0 - .29*umbo);
    wood = wood + .062*(pith - .5);
    // A weathered transverse keel and central umbo break up the woody shield.
    let keel = gauss((t - .81 + .075*abs(u_) + .012*(pith - .5))/.026);
    wood = wood + vec3f(.13,.088,.048)*keel*shield;
    wood = wood*(1.0 - .23*gauss((t - .805)/.031)*gauss(u_/.18));
    wood = wood*(.92 + .13*hash(vec2f(h.seed*71.0, 3.0)));
    var recess = .56 + .44*smoothstep(.05,.82,t);
    let underside = smoothstep(.08,.82, -cos(section));
    recess = recess*(1.0 - .18*underside*(1.0 - .60*t));
    let s = h.seed;
    let j = s*71.0 - .5;
    let form = pow(max(.01, sin(PI*s)), .66)*(1.17 - .34*s);
    let az = j*2.399963 + .34;
    let y = mix(-.59,.56,s);
    let opening = pow(smoothstep(-1.0,1.0,u.open), 1.32);
    let angle = mix(.38 + .12*(1.0 - s), 1.03 + .30*(1.0 - s), opening);
    let len = .142 + .312*form;
    let du = scalePoint(t, section + .003, az, y, len, angle, form).pos
           - scalePoint(t, section - .003, az, y, len, angle, form).pos;
    let dt = scalePoint(min(t + .003, 1.0), section, az, y, len, angle, form).pos
           - scalePoint(max(t - .003, 0.0), section, az, y, len, angle, form).pos;
    var n = normalize(cross(du,dt));
    n = n*sign(n.z);
    var c = lit(wood, n, .07, 23.0)*recess;
    c = c + .028*shield*gauss((abs(u_) - .86)/.115);
    return c;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = mat2x2f(.99,.141,-.141,.99)*sceneCoord(frag_coord)*.91;
    let c = .5*(coneColor(p + pixel()*vec2f(-.20,.21)) + coneColor(p - pixel()*vec2f(-.20,.21)));
    return finish(c);
}
