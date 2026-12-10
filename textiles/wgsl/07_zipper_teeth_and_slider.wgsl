// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-textiles-lib-07-zipper-teeth-and-slider
// Brass zip on indigo twill | crimped teeth, slider flanges, bridge and pierced pull.
// Ported from textiles/lib/07_zipper_teeth_and_slider.glsl.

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
fn box(p: vec2f, extent: vec2f, r: f32) -> f32 {
    let q = abs(p)-extent+r;
    return length(max(q,vec2f(0.0))) + min(max(q.x,q.y),0.0) - r;
}
fn segment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let v = b-a;
    return length(p-a-v*sat(dot(p-a,v)/max(dot(v,v),1e-8)));
}
fn backdrop(p: vec2f, tint: vec3f) -> vec3f {
    return tint*(0.86+0.20*noise(p*3.0)+0.07*noise(p*32.0)+0.045*noise(p*130.0));
}
fn weave(uv: vec2f, fp: f32) -> f32 {
    let g = uv + 0.105*vec2f(noise(vec2f(uv.y*0.17,1.0)), noise(vec2f(uv.x*0.17,6.0)));
    let cell = floor(g+0.5);
    let f = fract(g+0.5)-0.5;
    let parity = 1.0 - 2.0*md(cell.x+cell.y,2.0);
    let roundness = sqrt(max(vec2f(0.0), 1.0-(f*f)/(0.515*0.515)));
    let z = roundness*0.56 + parity*vec2f(cos(PI*f.y), -cos(PI*f.x))*0.21;
    let warp = smoothstep(-0.075,0.075,z.x-z.y);
    let arc = mix(roundness.y,roundness.x,warp);
    let face = mix(f.y,-f.x,warp);
    let thread = mix(g.x+f.y*0.87, g.y-f.x*0.87, warp);
    let twist = band(thread*15.0, fp*15.0);
    let contact = 1.0 - 0.26*exp(-abs(z.x-z.y)*9.0);
    let value = (0.62+0.36*arc+0.24*face+0.063*twist)*contact;
    return mix(value,0.88,smoothstep(0.30,1.15,fp));
}
fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) { col = vec3f(dot(col, vec3f(0.299,0.587,0.114))); }
    return vec4f(col,1.0);
}

fn spread(y: f32) -> f32 { return 0.018+0.55*pow(max(y+0.01,0.0),1.38); }
fn hardware(p: vec2f, part: i32) -> f32 {
    let s = spread(p.y);
    if (part == 0) {
        var closest = 100.0;
        for (var i: i32 = 0; i < 2; i = i + 1) {
            let side = f32(i)*2.0-1.0;
            let q = vec2f(side*p.x-s, md(p.y+0.061*f32(i),0.122)-0.061);
            let jaw = box(q-vec2f(0.097,0.0), vec2f(0.054,0.046), 0.013);
            let shank = box(q-vec2f(0.052,0.003), vec2f(0.062,0.031), 0.016);
            let head = box(q-vec2f(-0.005,0.018), vec2f(0.035,0.034), 0.017);
            let notch = box(q-vec2f(0.134,0.0), vec2f(0.021,0.009), 0.005);
            closest = min(closest, max(min(jaw,min(head,shank)), -notch));
        }
        return closest;
    }
    let q = p-vec2f(0.002,0.085);
    if (part == 1) {
        let waist = mix(0.144,0.229,smoothstep(-0.20,0.19,q.y));
        return box(vec2f(q.x,q.y), vec2f(waist,0.255), 0.073);
    }
    if (part == 2) {
        return box(q-vec2f(0.0,0.056), vec2f(0.087,0.091), 0.052);
    }
    let tab = turn(-0.36)*(q-vec2f(0.067,-0.129));
    let width = 0.077+0.023*(1.0-smoothstep(-0.05,0.11,tab.y));
    let outline = box(tab, vec2f(width,0.281), 0.053);
    let opening = box(tab-vec2f(0.0,-0.104), vec2f(0.052,0.098), 0.034);
    let eye = box(tab-vec2f(0.0,0.190), vec2f(0.038,0.046), 0.025);
    return max(outline, -min(opening,eye));
}
fn metal(p: vec2f, part: i32, d: f32) -> vec3f {
    let e = 0.0014;
    let grad = vec2f(hardware(p+vec2f(e,0.0),part)-hardware(p-vec2f(e,0.0),part),
                     hardware(p+vec2f(0.0,e),part)-hardware(p-vec2f(0.0,e),part))/(2.0*e);
    var bevel = 1.0 - smoothstep(0.0, select(0.025,0.010,part==0), max(-d,0.0));
    if (part == 2) { bevel = bevel*0.72; }
    let curvature = select(vec2f(p.x*0.95,0.19+p.y*0.14), vec2f(-0.08,0.17), part==0);
    let n = normalize(vec3f(grad*bevel*3.1+curvature,1.0));
    let r = reflect(vec3f(0.0,0.0,-1.0),n);
    var panel = 0.75*exp(-sq((r.x+0.28*r.y+0.32)*2.6)) + 0.52*exp(-sq((r.y-0.71)*5.7));
    if (part == 1) { panel = panel + 0.13*exp(-sq((p.x+0.085)*9.0)); }
    let burnish = noise(p*36.0);
    var bronze = vec3f(0.40,0.308,0.197)*(0.63+0.38*max(0.0,n.y)+0.19*burnish);
    bronze = bronze + vec3f(0.57,0.50,0.37)*panel;
    bronze = bronze*(0.96+0.035*band(p.y*653.0+7.0*noise(p*39.0), pixel()*653.0));
    let patina = noise(p*90.0)*0.55+noise(p*28.0)*0.45;
    bronze = bronze*(0.88+0.18*patina+0.05*bevel);
    return bronze;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    var p = turn(-0.31)*fieldCoord(frag_coord)*0.84;
    let fp = pixel()*0.84;
    let side = abs(p.x)-spread(p.y);
    let twill = weave(p*95.0, fp*95.0);
    let bias = band(365.0*(p.x+0.59*p.y)+3.0*noise(p*27.0), fp*365.0);
    var denim = vec3f(0.19,0.29,0.36)*(0.69+0.36*twill+0.12*bias);
    denim = denim + vec3f(0.08,0.079,0.06)*pow(noise(p*104.0),4.0);
    var c = backdrop(p, vec3f(0.122,0.105,0.093));
    let tape = aa(0.096-side,fp);
    let webbing = vec3f(0.27,0.32,0.32)*weave(vec2f(side*120.0,p.y*65.0), fp*103.0);
    c = mix(c,webbing,tape);
    let bead = abs(side-0.123);
    c = mix(c, vec3f(0.42,0.39,0.295)*(0.62+0.32*sqrt(max(0.0,1.0-sq(bead/0.032)))), aa(bead-0.032,fp));
    let lip = side-0.255-0.009*sin(5.0*p.y);
    c = c*(1.0-0.41*exp(-abs(lip)*47.0));
    c = mix(c, denim*(0.81+0.17*smoothstep(0.0,0.055,lip)), aa(-lip,fp));
    for (var i: i32 = 0; i < 2; i = i + 1) {
        let q = lip-0.043-0.073*f32(i);
        let phase = md(p.y+0.038*f32(i),0.113)-0.0565;
        let stitch = segment(vec2f(q,phase), vec2f(0.0,-0.038), vec2f(0.003,0.038));
        c = c*(1.0-0.32*exp(-sq(stitch/0.012)));
        c = mix(c, vec3f(0.78,0.57,0.32)*(0.81+0.13*band(phase*450.0+q*170.0,fp*460.0)), aa(stitch-0.0061,fp));
    }
    for (var layer: i32 = 0; layer < 4; layer = layer + 1) {
        var part = layer;
        if (layer == 2) { part = 3; } else if (layer == 3) { part = 2; }
        let d = hardware(p,part);
        let shadow = hardware(p+vec2f(0.012,0.022)*(1.0+f32(part)*0.35),part);
        c = c*(1.0-0.48*exp(-max(shadow,0.0)*49.0));
        let wall = hardware(p-vec2f(0.003,-0.008)*select(1.65,1.0,part==0),part);
        c = mix(c, vec3f(0.32,0.24,0.15), aa(wall,fp));
        if (d < fp) { c = mix(c, metal(p,part,d), aa(d,fp)); }
    }
    return finish(c);
}
