// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-14-chainmail
// Four-in-one mail | riveted and solid iron links on a suede backing.
// Ported from textiles/lib/14_chainmail.glsl.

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

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

fn sat(x: f32) -> f32 { return clamp(x,0.0,1.0); }
fn sq(x: f32) -> f32 { return x*x; }
fn md(x: f32, y: f32) -> f32 { return x - y*floor(x/y); }
fn hash(p: vec2f) -> f32 {
    var v = fract(p.xyx*vec3f(0.1031,0.11369,0.13787));
    v = v + vec3f(dot(v, v.yzx + 19.19));
    return fract((v.x+v.y)*v.z);
}
fn noise(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2f(1.0,0.0)),f.x),
               mix(hash(i+vec2f(0.0,1.0)),hash(i+1.0),f.x),f.y);
}
fn pixel() -> f32 { return 2.0/max(1.0,min(u.res.x,u.res.y)); }
fn fieldCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (fc - 0.5*u.res)*pixel();
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}
fn turn(a: f32) -> mat2x2f { return mat2x2f(cos(a),sin(a),-sin(a),cos(a)); }
fn aa(d: f32, footprint: f32) -> f32 { return 1.0 - smoothstep(-footprint*0.55,footprint*0.55,d); }
fn band(phase: f32, footprint: f32) -> f32 { return cos(phase)*exp(-0.11*sq(min(footprint,12.0))); }
fn backdrop(p: vec2f, tint: vec3f) -> vec3f {
    return tint*(0.86+0.20*noise(p*3.0)+0.07*noise(p*32.0)+0.045*noise(p*130.0));
}
fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) { col = vec3f(dot(col, vec3f(0.299,0.587,0.114))); }
    return vec4f(col,1.0);
}

struct Link { z: f32, alpha: f32, angle: f32, side: f32, rivet: f32, seed: f32, normal: vec3f };
fn testLink(best: ptr<function, Link>, p: vec2f, id: vec2f, fp: f32) {
    let parity = md(id.y,2.0);
    let hand = 1.0-2.0*parity;
    let seed = hash(id);
    var center = vec2f((id.x+0.5*parity)*1.95, id.y*0.65);
    center = center + 0.037*vec2f(hash(id+7.0)-0.5, seed-0.5);
    let roll = 0.095*sin(0.75*id.x+0.36*id.y)+0.073*(seed-0.5);
    let rr = turn(roll);
    let q = rr*(p-center);
    let axes = vec2f(0.86+0.028*seed, 0.496+0.022*parity);
    var an = atan2(q.y/axes.y, q.x/axes.x+0.000001);
    for (var k: i32 = 0; k < 3; k = k + 1) {
        let dir = vec2f(cos(an),sin(an));
        let s = axes*dir-q;
        let ds = axes*vec2f(-dir.y, dir.x);
        let deriv = dot(ds,ds)-dot(s, axes*dir);
        an = an - clamp(dot(s,ds)/max(0.12,deriv),-0.39,0.39);
    }
    let dir = vec2f(cos(an),sin(an));
    let centerline = axes*dir;
    let delta = q-centerline;
    let joinAngle = -PI+TAU*seed;
    let joint = atan2(sin(an-joinAngle), cos(an-joinAngle));
    let scarf = exp(-sq(joint*4.9))*parity;
    let gauge = 0.115+0.047*scarf+0.005*noise(vec2f(an*15.0+19.0,seed));
    let dist = length(delta);
    if (dist > gauge+fp) { return; }
    let side = clamp(dot(delta,normalize(dir/axes))/gauge,-1.0,1.0);
    let crown = sqrt(max(0.0,1.0-sq(sat(dist/gauge))));
    let tangent = normalize(vec3f(axes*vec2f(-dir.y,dir.x), hand*0.68*dir.x));
    let lateral = normalize(vec2f(tangent.y,-tangent.x));
    let up = normalize(vec3f(-tangent.xy*tangent.z, dot(tangent.xy,tangent.xy)));
    var n = normalize(vec3f(lateral*side,0.0)+up*max(0.01,crown));
    n = vec3f(transpose(rr)*n.xy, n.z);
    let pinUV = vec2f(joint*0.81, side*gauge);
    let pinRadius = length(pinUV/vec2f(1.0,0.85));
    let pin = parity*aa(pinRadius-0.048,fp);
    let dome = sqrt(max(0.0,1.0-sq(pinRadius/0.050)));
    n = normalize(n+vec3f(transpose(rr)*pinUV*pin*15.0, 0.32*pin*dome));
    let z = hand*0.68*dir.y+0.105*crown+0.029*pin;
    if (z <= (*best).z) { return; }
    (*best) = Link(z-(1.0-aa(dist-gauge,fp))*0.09, aa(dist-gauge,fp), an, side, pin, seed, n);
}
fn surface(p: vec2f, fp: f32) -> Link {
    var h = Link(-5.0,0.0,0.0,0.0,0.0,0.0,vec3f(0.0,0.0,1.0));
    let row = floor(p.y/0.65+0.5);
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        let r = row+f32(j);
        if (r < -3.0) { continue; }
        let col = floor(p.x/1.95-0.5*md(r,2.0)+0.5);
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            testLink(&h, p, vec2f(col+f32(i),r), fp);
        }
    }
    return h;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = turn(-0.21)*fieldCoord(frag_coord);
    var g = p*3.12;
    g.y = g.y + 0.34*sin(0.84*g.x)+0.046*g.x*g.x;
    let fp = 3.12*pixel();
    let h = surface(g,fp);
    let occluder = surface(g+vec2f(-0.085,0.125),fp);
    var c = backdrop(p, vec3f(0.34,0.249,0.188));
    c = c*(1.0-0.32*occluder.alpha);
    if (h.alpha > 0.0) {
        let r = reflect(vec3f(0.0,0.0,-1.0),h.normal);
        let strip = exp(-sq((r.x+0.45*r.y+0.42)*2.5));
        let warm = exp(-sq((r.y-0.66+0.16*r.x)*4.4));
        let scratch = band(154.0*h.angle+6.0*h.side+7.0*h.seed,fp*154.0);
        let scale = noise(g*35.0);
        var steel = vec3f(0.29,0.305,0.297)*(0.63+0.45*max(h.normal.y,0.0)+0.16*scale)
                  + vec3f(0.54,0.58,0.59)*strip+vec3f(0.37,0.27,0.16)*warm;
        let pitting = noise(g*78.0+h.seed);
        steel = steel*(0.82+0.028*scratch+0.10*noise(g*6.0+h.seed)+0.10*pitting);
        steel = mix(steel, vec3f(0.59,0.43,0.25)*(0.70+0.53*strip), h.rivet*0.92);
        let contact = smoothstep(0.03,0.24,occluder.z-h.z);
        steel = steel*(1.0-0.48*occluder.alpha*contact);
        c = mix(c,steel,h.alpha);
    }
    return finish(c);
}
