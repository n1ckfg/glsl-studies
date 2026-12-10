// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-09-packed-pomegranate-arils
// Broken pomegranate section, projected cut face and rind.
// Ported from plants/lib/09_packed_pomegranate_arils.glsl.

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
fn sat(x: f32) -> f32 { return clamp(x,0.0,1.0); }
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
fn cover(d: f32) -> f32 {
    let aa = max(.00001, min(fwidth(d), .2))*.65;
    return 1.0 - smoothstep(-aa, aa, d);
}
fn turn(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }

const chambers: array<vec2f,6> = array<vec2f,6>(
    vec2f(-.49,.33), vec2f(.12,.57), vec2f(.47,.14),
    vec2f(.37,-.41), vec2f(-.32,-.45), vec2f(-.12,.02));
fn boundary(q: vec2f) -> f32 {
    let a = atan2(q.y, q.x + .00001);
    return length(q) - (.853 + .024*cos(5.0*a + .5) + .013*sin(3.0*a));
}
// Smooth max preserves the rounded shoulders where two compressed sacs meet.
fn smoothMax(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0)/k;
    return max(a,b) + .25*k*h*h;
}
fn looseSeed(table_in: vec3f, p: vec2f, center: vec2f, angle: f32, size: f32, seed: f32) -> vec3f {
    var table = table_in;
    let q = turn(angle)*(p - center)/size;
    let e = vec2f(q.x/(.79 + .16*clamp(q.y,-1.0,1.0)), q.y);
    let d = .55*dot(e,e) + .45*dot(e*e, e*e);
    let sh = q - vec2f(.24,-.44);
    table = table*(1.0 - .47*exp(-1.5*dot(sh,sh)));
    let z = sqrt(max(.001, 1.0 - d));
    let n = normalize(vec3f(turn(-angle)*e, z));
    let l = normalize(vec3f(-.53,.60,.60));
    var flesh = mix(vec3f(.40,.012,.055), vec3f(.82,.062,.125), .33 + .49*fbm(e*4.0 + seed));
    flesh = flesh*(.42 + .61*max(dot(n,l),0.0));
    flesh = flesh + vec3f(.30,.059,.073)*pow(1.0 - z, 1.5) + vec3f(.17,.065,.042)*exp(-6.0*dot(e - .14, e - .14));
    flesh = flesh + vec3f(.77,.66,.61)*pow(max(dot(n, normalize(l + vec3f(0.0,0.0,1.0))),0.0), 65.0);
    return mix(table, flesh, cover(d - 1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    var q = turn(-.19)*(p - vec2f(-.025,.105));
    q = vec2f(q.x, q.y/.81);
    var table = mix(vec3f(.112,.086,.091), vec3f(.27,.203,.197), .58 + .28*fbm(p*4.0) - .13*dot(p,p));
    let shadow = (p - vec2f(.08,-.20))*vec2f(1.1,1.65);
    table = table*(1.0 - .51*exp(-2.8*dot(shadow,shadow)));
    let side = boundary(q + vec2f(.014,.20));
    let face = boundary(q);
    let mottled = fbm(q*19.0);
    var rind = mix(vec3f(.31,.034,.043), vec3f(.80,.16,.107), mottled);
    rind = rind*(.42 + .55*sat(1.0 - 5.0*abs(face)) + .13*(1.0 - sat(q.x + .45)));
    rind = rind + vec3f(.09,.045,.031)*pow(sat(1.0 - abs(face - .052)*11.0), 4.0);
    var col = mix(table, rind, cover(min(side,face)));
    let warp = q + vec2f(.10*sin(4.0*q.y) + .04*sin(9.0*q.x + 2.0*q.y), .10*cos(4.0*q.x - 3.0*q.y));
    var first = 3.0;
    var second = 3.0;
    for (var k: i32 = 0; k < 6; k = k + 1) {
        let ds = length(warp - chambers[k]) + .035*sin(f32(k)*3.0);
        second = min(second, max(ds, first));
        first = min(first, ds);
    }
    let tissue = .5*(second - first) - .010 + .018*(fbm(q*20.0) - .5);
    let inner = -face - .055 - .031*noise2(q*8.0);
    let cavity = min(tissue, inner);
    let sponge = fbm(q*78.0);
    var pith = mix(vec3f(.78,.55,.36), vec3f(.98,.88,.68), sponge);
    pith = pith*(1.0 - .25*exp(-200.0*abs(cavity + .007)));
    col = mix(col, pith, cover(face + .013));
    // Overlapping irregular, rounded polyhedral sacs. Their shoulders wrap
    // around neighbouring seeds and the pith occludes those below its lip.
    let g = q*9.1 + vec2f(.25*sin(q.y*8.0), .20*cos(q.x*7.0));
    let base = floor(g);
    var best = -8.0;
    var behind = -8.0;
    var jewel = vec3f(.25,.01,.033);
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = base + vec2f(f32(i),f32(j));
            let a = hash(id);
            let b = hash(id + 27.0);
            let v = g - id - .5 - (vec2f(a,b) - .5)*.60;
            let e = turn(5.0*b)*v/vec2f(.51 + .15*a, .49 + .20*b);
            var radius = smoothMax(abs(e.x)*.91, abs(e.y)*.90, .30);
            radius = smoothMax(radius, .78*abs(e.x) + .57*abs(e.y), .24);
            let z = .53*sqrt(max(0.0, 1.0 - radius*radius)) + .12*a;
            let height = z - 3.0*max(radius - .97, 0.0);
            behind = max(behind, min(best, height));
            if (height > best) {
                best = height;
                let slopes = turn(-5.0*b)*(e*(.42 + .58*pow(abs(e), vec2f(2.0))));
                let n = normalize(vec3f(slopes, z + .08));
                let l = normalize(vec3f(-.45,.66,.70));
                let wet = pow(max(0.0, dot(n, normalize(l + vec3f(0.0,0.0,1.0)))), 82.0);
                let rimLight = pow(1.0 - max(n.z,0.0), 2.0);
                let pulp = fbm(e*vec2f(4.0,8.0) + id);
                let innerSeed = exp(-8.0*dot(e - vec2f(.14,-.22), e - vec2f(.14,-.22)));
                var juice = mix(vec3f(.43,.012,.055), vec3f(.86,.064,.14), a);
                juice = juice*(.47 + .58*max(0.0, dot(n,l)));
                juice = juice*(.82 + .25*pulp);
                juice = juice + vec3f(.36,.134,.095)*innerSeed*(.24 + b);
                juice = juice + vec3f(.24,.055,.052)*rimLight;
                juice = juice + vec3f(.26,.026,.041)*pow(sat(radius),3.0)*(.6 - .32*n.y);
                jewel = juice + vec3f(.83,.72,.67)*wet;
            }
        }
    }
    // Darken the narrow contact where neighbouring curved shoulders meet.
    jewel = jewel*(.78 + .22*smoothstep(0.0,.115,best - behind));
    let lip = clamp(cavity*65.0, -1.0, 1.0);
    jewel = jewel*(.77 + .23*smoothstep(0.0,.052,cavity));
    col = mix(col, mix(vec3f(.25,.027,.046), jewel, smoothstep(.01,.21,best)),
              smoothstep(-.17,.17,lip));
    col = looseSeed(col, p, vec2f(.47,-.785), -.56, .065, 7.0);
    col = looseSeed(col, p, vec2f(.63,-.736), .46, .078, 11.0);
    col = looseSeed(col, p, vec2f(-.72,-.594), 1.1, .051, 3.0);
    return finish(col);
}
