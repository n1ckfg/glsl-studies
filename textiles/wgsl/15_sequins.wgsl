// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-15-sequins
// Fish-scale sequin embroidery on folded garnet silk, with pierced cups and anchoring thread.
// Ported from textiles/lib/15_sequins.glsl.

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

fn hash(p: vec2f) -> f32 {
    let cell = vec2u(vec2i(floor(p)));
    var h: u32 = (cell.x+731u)*15485863u ^ (cell.y+1871u)*32452843u;
    h = (h ^ (h >> 13u))*49979687u;
    h = (h ^ (h >> 16u))*67867967u;
    return f32((h ^ (h >> 11u)) >> 8u)/16777216.0;
}
fn noise(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2f(1.0,0.0)),f.x),
               mix(hash(i+vec2f(0.0,1.0)),hash(i+1.0),f.x),f.y);
}
fn rotate(a: f32) -> mat2x2f { return mat2x2f(cos(a),sin(a),-sin(a),cos(a)); }
fn fbm(p: vec2f) -> f32 {
    let m = mat2x2f(1.73,1.12,-1.12,1.73);
    let a = m*p+11.0;
    let b = m*a+7.0;
    return 0.53*noise(p)+0.265*noise(a)+0.135*noise(b)+0.07*noise(m*b);
}
fn pixel() -> f32 { return 2.0/max(1.0,min(u.res.x,u.res.y)); }
fn sq(x: f32) -> f32 { return x*x; }
fn gauss(x: f32) -> f32 { return exp(-sq(x)); }
fn md(x: f32, y: f32) -> f32 { return x - y*floor(x/y); }
fn capsule(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let v = b-a;
    return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.0,1.0));
}
fn viewport(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0*fc-u.res)/max(1.0,min(u.res.x,u.res.y));
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}
fn studio(n: vec3f, rough: f32) -> vec3f {
    let r = reflect(vec3f(0.0,0.0,-1.0),n);
    let strip = gauss((r.x+0.48*r.y+0.32)/(0.08+0.42*rough));
    let window = smoothstep(-0.18-rough,0.05+rough,r.y+0.43*r.x);
    let warm = gauss((r.y+0.2*r.x+0.40)/(0.12+0.26*rough));
    return vec3f(0.14,0.17,0.21)+window*vec3f(0.52,0.58,0.64)+strip*vec3f(0.85,0.91,0.97)+warm*vec3f(0.57,0.37,0.19);
}
fn finish(c: vec3f) -> vec4f {
    var col = clamp(c, vec3f(0.0), vec3f(1.0));
    if (u.light_mode == 1) { col = vec3f(dot(col, vec3f(0.299,0.587,0.114))); }
    return vec4f(col,1.0);
}

fn study(p: vec2f) -> vec3f {
    let t = rotate(-0.32)*p;
    let fold = sin(3.9*t.y+0.52*sin(2.6*t.x));
    let g = vec2f(t.x+0.11*sin(2.5*t.y), t.y+0.105*sin(2.7*t.x))*vec2f(4.05,5.15);
    let weave = 0.5+0.5*sin(285.0*t.x+2.0*sin(235.0*t.y));
    let silk = vec3f(0.13,0.035,0.057)*(0.65+0.30*fold+0.42*weave)+vec3f(0.014*fbm(t*120.0));
    var col = silk;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        let row = floor(g.y)+f32(j);
        let offset = 0.5*md(row,2.0);
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = vec2f(floor(g.x-offset)+f32(i),row);
            let seed = hash(id);
            let lean = hash(id+11.0);
            if (id.y > 3.5+0.65*sin(id.x*0.69) || id.y < -4.6+0.54*cos(id.x*0.7)) { continue; }
            let center = id+vec2f(0.5+offset,0.48)+0.09*(vec2f(seed,lean)-0.5);
            let d = rotate(0.20*(lean-0.5))*(g-center);
            let q = d/vec2f(0.602,0.78);
            let r = length(q);
            let angle = atan2(q.y, q.x+0.00001);
            let shadow = 1.0-smoothstep(0.87,1.14,length((d-vec2f(0.043,-0.14))/vec2f(0.61,0.78)));
            col = col*(1.0-0.49*shadow);
            let facet = floor((angle+3.14159)*1.27324);
            let direction = (facet+0.5)*0.785398-3.14159;
            var slope = 0.42*vec2f(cos(direction),sin(direction))*smoothstep(0.46,0.69,r);
            slope = slope + 0.29*q+vec2f(0.54*(lean-0.5)+0.24*cos(2.5*t.y),0.22+0.32*fold+0.49*(seed-0.5));
            let reflection = studio(normalize(vec3f(slope,1.0)),0.035);
            let champagne = smoothstep(-0.56,-0.31,sin(id.x*0.42+id.y*0.59)+0.07*seed);
            let foil = mix(vec3f(0.70,0.33,0.25),vec3f(0.88,0.71,0.47),champagne);
            let burnish = 0.5+0.5*cos(54.0*r+0.12*angle);
            var metal = foil*(reflection*0.84+0.09+0.028*burnish)+vec3f(0.014*noise(q*120.0));
            metal = metal*(0.96+0.07*cos(angle-0.9)*r);
            metal = metal + vec3f(0.24*gauss((r-0.958)/0.026)*(0.5+0.5*cos(angle-2.0)));
            let hole = length(q-vec2f(0.0,0.04));
            let w = pixel()*4.4;
            metal = mix(metal, silk*0.46, 1.0-smoothstep(0.098-w,0.098+w,hole));
            let end = vec2f(0.09*(lean-0.45),0.99);
            let thread = capsule(q,vec2f(0.0,0.06),end);
            let yarn = 1.0-smoothstep(0.019-w,0.019+w,thread);
            metal = mix(metal, vec3f(0.36,0.19,0.128)+vec3f(0.19*gauss(thread/0.014)*(0.65+0.35*cos(83.0*q.y+10.0*q.x))), yarn);
            col = mix(col,metal,1.0-smoothstep(1.0-w,1.0+w,r));
        }
    }
    return col*(0.94-0.065*min(dot(p,p),2.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let position = viewport(frag_coord);
    return finish(study(position));
}
