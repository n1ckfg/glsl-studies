// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-01-bark-lenticels
// Cherry periderm | raised cork margins rupture the satin bark of a young limb.
// Ported from plants/lib/01_bark_lenticels.glsl.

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
fn pixel() -> f32 { return 2.0/min(u.res.x, u.res.y); }
fn cover(d: f32) -> f32 { return 1.0 - smoothstep(-pixel()*.65, pixel()*.65, d); }

// All primitives are intersected along the camera's z axis. Shading uses the
// foremost intersection, including across separate whorls and branch junctions.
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

fn periderm(uv: vec2f) -> vec4f {
    let stripes = fbm(uv*vec2f(8.0,45.0));
    let fibers = fbm(uv*vec2f(35.0,112.0));
    let axial = fbm(uv*vec2f(14.0,2.7));
    var skin = mix(vec3f(.27,.135,.10), vec3f(.56,.337,.245), .60*stripes + .40*axial);
    skin = skin + vec3f(.11,.086,.068)*smoothstep(.47,.71,fibers);
    var height = .0017*stripes + .0007*fibers;
    let field = uv*vec2f(2.6,5.7);
    let cell = floor(field);
    for (var y: i32 = -1; y <= 1; y = y + 1) {
        for (var x: i32 = -1; x <= 1; x = x + 1) {
            let id = cell + vec2f(f32(x),f32(y));
            let seed = hash(id + 9.3);
            var q = field - id - .20 - .60*vec2f(hash(id + 3.0), hash(id + 8.0));
            let width = .11 + .62*pow(seed,1.7);
            q.y = q.y + .047*sin(6.0*q.x + seed*15.0) + .039*q.x + .025*(noise2(uv*97.0) - .5);
            let s = q.x/width;
            let taper = pow(max(0.0, 1.0 - s*s), .72);
            let aperture = (.029 + .086*seed)*taper;
            let exposed = (abs(q.y) - aperture)/5.7;
            let ends = max(abs(s) - 1.0, 0.0)*.10;
            let boundary = max(exposed, ends - .028);
            let mouth = cover(max(exposed, abs(q.x) - width));
            let lip = gauss((abs(q.y) - aperture - .033)/.035)*smoothstep(0.0,.30,taper);
            let lower = 1.0 - smoothstep(-.013,.011,q.y);
            let debris = fbm(vec2f(q.x*96.0, q.y*38.0) + seed);
            let cork = mix(vec3f(.31,.211,.156), vec3f(.76,.57,.40), smoothstep(.25,.75,debris));
            skin = mix(skin, cork, mouth);
            skin = mix(skin, vec3f(.77,.57,.40), lip*(.39 + .31*lower));
            height = height + .0025*lip - .0019*mouth + .001*(debris - .5)*mouth;
            skin = skin*(1.0 - .11*gauss((boundary - .013)/.006)*taper);
        }
    }
    return vec4f(skin, height);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = mat2x2f(.946,-.324,.324,.946)*sceneCoord(frag_coord);
    let radius = .74 - .050*p.y;
    let axis = .082*sin(1.5*p.y) - .10;
    let sx = clamp((p.x - axis)/radius, -.99999, .99999);
    let z = sqrt(1.0 - sx*sx);
    let angle = asin(sx);
    let uv = vec2f(angle*.84, p.y + .035*sin(3.0*angle));
    let bark = periderm(uv);
    let slope = vec2f(dpdx(bark.a), -dpdy(bark.a))/pixel();
    let normal = normalize(vec3f(sx - slope.x, z*.21 - slope.y, z));
    var skin = lit(bark.rgb, normal, .11, 23.0);
    skin = skin + .072*gauss((sx + .40)/.20)*fbm(uv*vec2f(8.0,74.0));
    let sky = backdrop(p, vec3f(.135,.19,.19), vec3f(.63,.68,.59), 13.0);
    let coverage = cover(abs(p.x - axis) - radius);
    return finish(mix(sky, skin, coverage));
}
