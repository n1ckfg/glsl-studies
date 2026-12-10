// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-05-buttress-root-flare
// Rainforest buttress | a continuous bole flaring into broad, load-bearing plank roots.
// Ported from plants/lib/05_buttress_root_flare.glsl.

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

const pitch: f32 = .22;
fn soilHeight(p: vec2f) -> f32 { return -.045 + .085*fbm(p*4.6); }
fn softUnion(a: f32, b: f32, k: f32) -> f32 {
    let t = max(k - abs(a - b), 0.0)/k;
    return min(a,b) - .25*k*t*t;
}
fn tree(p: vec3f) -> f32 {
    // Sections perpendicular to the trunk reveal tapering, radial plank roots.
    // Their lower ends continue beneath the independently intersected soil.
    let y = max(p.y, 0.0);
    let q = p.xz - vec2f(.074*y - .15, .032*sin(y*2.0));
    let radius = .309 + .027*sin(2.4*y) + .14*exp(-y*2.0);
    var d = length(q) - radius;
    for (var i: i32 = 0; i < 6; i = i + 1) {
        let j = f32(i);
        let a = .56 + j*1.047 + .17*sin(j*8.31);
        let dir = vec2f(cos(a), sin(a));
        let perp = vec2f(-dir.y, dir.x);
        let run = dot(q, dir);
        let lateral = dot(q, perp);
        let height = 1.08 + .61*hash(vec2f(j,9.0));
        let longRoot = .81 + .65*hash(vec2f(j,12.0));
        let reach = radius + longRoot*pow(max(0.0, 1.0 - y/height), 2.2);
        let bend = .10*sin(2.9*run + j)*run*run;
        let thickness = .139*exp(-1.14*max(0.0, run)) + .014;
        let side = abs(lateral - bend) - thickness;
        // A rounded crest joins the lateral faces; no sheet boundary at the trunk.
        let plank = length(max(vec2f(side, run - reach), vec2f(0.0)))
                  + min(max(side, run - reach), 0.0) - .037;
        d = softUnion(d, max(plank, .08 - run), .19);
    }
    return d;
}
fn unproject(p: vec2f, z: f32) -> vec3f {
    let c = cos(pitch);
    let s = sin(pitch);
    return vec3f(p.x, (p.y + .50)*c + z*s, -(p.y + .50)*s + z*c);
}
fn floorColor(p: vec2f, depth: f32) -> vec3f {
    let grain = fbm(p*16.0);
    var ground = mix(vec3f(.175,.132,.090), vec3f(.38,.299,.178), grain);
    let grid = p*8.0;
    let id = floor(grid);
    var q = fract(grid) - .5;
    let seed = hash(id);
    q = q - .29*(vec2f(hash(id + 7.0), hash(id + 11.0)) - .5);
    let a = TAU*hash(id + 3.0);
    q = mat2x2f(cos(a),-sin(a),sin(a),cos(a))*q;
    q.y = q.y + .075*sin(5.0*q.x + seed*4.0);
    let leaf = (length(q/vec2f(.19 + .20*seed, .094 + .056*seed)) - 1.0);
    let litter = (1.0 - smoothstep(-.08,.09,leaf))*smoothstep(.20,.51,seed);
    var blade = mix(vec3f(.29,.165,.080), vec3f(.62,.45,.215), seed*.62 + .35*grain);
    blade = blade*(.78 + .22*smoothstep(-.012,.018,q.y));
    ground = mix(ground, blade, litter);
    let contact = 1.0 - smoothstep(0.0,.46, tree(vec3f(p.x, .035, p.y)));
    var lightAccess = 1.0;
    let surf = vec3f(p.x, soilHeight(p) + .014, p.y);
    for (var j: i32 = 1; j <= 14; j = j + 1) {
        let run = .055*f32(j);
        lightAccess = min(lightAccess, smoothstep(-.055,.13, tree(surf + run*normalize(vec3f(-.72,.71,.54)))));
    }
    ground = ground*((.90 - .33*contact)*(.66 + .34*lightAccess));
    let dapple = fbm(p*2.7 + vec2f(10.0,6.0));
    ground = ground*(.77 + .44*smoothstep(.31,.65,dapple));
    return mix(ground, vec3f(.33,.39,.285), smoothstep(3.0,13.0,depth)*.8);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = sceneCoord(frag_coord)*1.32;
    var c = backdrop(uv, vec3f(.091,.144,.123), vec3f(.445,.51,.317), 31.0);
    let distanceColor = c;
    // Diffuse receding verticals place the supporting trunk on a forest floor.
    for (var i: i32 = 0; i < 8; i = i + 1) {
        let j = f32(i);
        let x = -2.3 + .62*j + .10*sin(j*6.3);
        let d = abs(uv.x - x - .036*uv.y) - (.027 + .068*hash(vec2f(j,5.0)));
        c = mix(c, vec3f(.25,.275,.188), .57*(1.0 - smoothstep(-.025,.034,d)));
    }
    var z = max(3.4, 1.0 - (uv.y + .50)/tan(pitch));
    var last = z;
    var landed = false;
    var wood = false;
    for (var i: i32 = 0; i < 155; i = i + 1) {
        let p = unproject(uv, z);
        let bark = tree(p);
        let soil = p.y - soilHeight(p.xz);
        if (min(bark, soil) < .0015) {
            landed = true;
            wood = bark < soil;
            break;
        }
        last = z;
        z = z - clamp(min(bark*.47, soil*1.9), .006, .23);
        if (z < -4.1) { break; }
    }
    if (landed) {
        for (var i: i32 = 0; i < 5; i = i + 1) {
            let mid = (last + z)*.5;
            let v = unproject(uv, mid);
            if (min(tree(v), v.y - soilHeight(v.xz)) > 0.0) { last = mid; } else { z = mid; }
        }
        let p = unproject(uv, z);
        if (wood) {
            let e = .0028;
            let n = normalize(vec3f(tree(p + vec3f(e,0.0,0.0)) - tree(p - vec3f(e,0.0,0.0)),
                                    tree(p + vec3f(0.0,e,0.0)) - tree(p - vec3f(0.0,e,0.0)),
                                    tree(p + vec3f(0.0,0.0,e)) - tree(p - vec3f(0.0,0.0,e))));
            let angle = atan2(p.z, p.x + .13);
            let grain = fbm(vec2f(angle*22.0 + .9*sin(2.7*p.y), p.y*6.0));
            let fleck = fbm(vec2f(angle*100.0, p.y*46.0));
            let algae = fbm(vec2f(angle*5.0, p.y*4.0)) + .27*exp(-p.y*3.0);
            var timber = mix(vec3f(.29,.255,.213), vec3f(.57,.51,.402), grain*.68 + fleck*.32);
            timber = mix(timber, vec3f(.29,.327,.177), .56*smoothstep(.56,.80,algae));
            let ao = .63 + .37*smoothstep(-.04,.31,p.y);
            let sun = max(dot(n, normalize(vec3f(-.72,.71,.54))), 0.0);
            var visibility = 1.0;
            for (var j: i32 = 1; j <= 8; j = j + 1) {
                let run = .075*f32(j);
                visibility = min(visibility, smoothstep(-.025,.055, tree(p + n*.02 + normalize(vec3f(-.72,.71,.54))*run)));
            }
            c = timber*(.64 + .64*sun*(.20 + .80*visibility))*ao;
            c = c + .024*fleck*sun;
        } else {
            c = floorColor(p.xz, -z);
            c = mix(c, distanceColor, smoothstep(1.7,4.15,-z)*.82);
        }
    }
    return finish(c);
}
