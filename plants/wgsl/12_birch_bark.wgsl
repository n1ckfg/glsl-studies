// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-plants-lib-12-birch-bark
// Paper birch with lifting periderm and transverse lenticels.
// Ported from plants/lib/12_birch_bark.glsl.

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

fn pores(p: vec2f) -> f32 {
    var marks = 0.0;
    // Sparse, irregular groups; each cork rupture has tapered torn ends.
    for (var band: i32 = 0; band < 2; band = band + 1) {
        let b = f32(band);
        var g = p*vec2f(2.8 + 2.0*b, 14.0 + 17.0*b);
        g = vec2f(g.x + hash(vec2f(floor(g.y), b))*12.0,
                  g.y + .27*sin(2.1*p.x + 1.8*p.y) + .10*noise2(p*4.0));
        let id = floor(g);
        let v = fract(g) - .5;
        let k = hash(id + 13.0);
        let len = .04 + .39*k*k;
        let h = (.018 + .106*k)*(1.0 - pow(sat(abs(v.x)/len), 1.5));
        let d = max(abs(v.x) - len, abs(v.y + .18*(hash(id + 7.0) - .5) + .023*sin(v.x*18.0)) - h);
        marks = max(marks, cover(d)*smoothstep(.24,.72,k));
    }
    return marks;
}
fn sheet(col_in: vec3f, uv: vec2f, center: vec2f, span: f32, orient: f32) -> vec3f {
    var col = col_in;
    let q = (uv - center)*vec2f(orient, 1.0);
    let u_ = sat(q.x/span + .5);
    let taper = pow(max(0.0, sin(3.14159*u_)), .47);
    let edge = .07*sin(4.0*u_) + .08*(u_ - .5) + .014*fbm(q*22.0);
    let lip = .026*taper*(.30 + .97*u_);
    let panel = .11*taper*(.49 + .51*noise2(vec2f(5.0*u_, 7.0)));
    let tear = .009*noise2(q*77.0) + .004*noise2(q*145.0);
    let region = max(abs(q.x) - span*.5, max(q.y - edge - panel + tear, edge - lip - q.y));
    let v = sat((q.y - edge + lip)/max(.001, lip));
    // Cast shadow on exposed cinnamon underbark; the rolled free edge
    // shows a bright crest and a much darker curled-under face.
    let shade = exp(-max(q.y - edge + lip + .02, 0.0)*27.0)*smoothstep(-.06,0.0,q.y - edge + lip + .03);
    col = col*(1.0 - .32*shade*taper*(1.0 - smoothstep(.9,1.0,abs(q.x)*2.0/span)));
    let flap = .17*taper*(.4 + .60*noise2(vec2f(u_*6.0, 2.0)));
    let gap = max(abs(q.x) - span*.5, abs(q.y - edge + flap*.48) - flap*.52);
    var under = mix(vec3f(.54,.34,.22), vec3f(.81,.60,.42), fbm(uv*vec2f(12.0,55.0)));
    let inner = exp(-15.0*abs(q.y - edge + lip));
    under = mix(under, vec3f(.72,.61,.49), .35*pores(uv + vec2f(.30,.12)));
    under = under*(.88 + .11*noise2(uv*vec2f(9.0,124.0)) - .22*inner);
    col = mix(col, under, cover(gap));
    var scroll = mix(vec3f(.47,.35,.26), vec3f(.88,.855,.775), smoothstep(.05,.75,v));
    scroll = scroll*(1.0 - .45*pores(uv + vec2f(.08,.04))*smoothstep(.55,1.0,v));
    scroll = scroll + vec3f(.12,.10,.07)*exp(-14.0*pow(abs(v - .67), 2.0));
    scroll = scroll*(.94 + .085*noise2(q*vec2f(19.0,130.0)));
    return mix(col, scroll, cover(region));
}
// A partly detached sheet crosses the trunk silhouette. Its upturned end
// exposes the fibrous, ochre reverse while the attached face retains pores.
fn looseFlap(col_in: vec3f, p: vec2f) -> vec3f {
    let q = p - vec2f(.70,.22);
    let t = sat((q.x + .21)/.44);
    let top = .060*sin(4.2*t) + .090*t*t + .006*noise2(q*68.0);
    let width = .125*(.53 + .55*sin(3.1*t))*(1.0 - .41*t);
    let end = .228 + .025*sin(q.y*24.0);
    let edge = max(max(-.21 - q.x, q.x - end), max(q.y - top, top - width - q.y));
    let v = sat((top - q.y)/width);
    let blend = smoothstep(.42,.88,t);
    var paper = mix(vec3f(.89,.87,.77), vec3f(.73,.52,.345), blend);
    paper = paper*(.79 + .24*sin(3.14*(.17 + .72*t)) + .055*fbm(q*vec2f(21.0,96.0)));
    paper = paper*(1.0 - .29*pores(q*vec2f(1.23,1.1) + 1.0)*(1.0 - .7*blend));
    paper = paper + vec3f(.12,.095,.061)*exp(-31.0*v);
    let curl = smoothstep(.53,.98,t);
    let underside = smoothstep(.76 - .32*curl, .84 - .32*curl, v)*curl;
    paper = mix(paper, vec3f(.54,.39,.25)*(.88 + .18*fbm(q*vec2f(20.0,88.0))), underside);
    paper = paper + vec3f(.073,.062,.044)*exp(-32.0*abs(v - .73 + .32*curl))*curl;
    paper = paper*(1.0 - .18*exp(-22.0*(1.0 - v)));
    return mix(col_in, paper, cover(edge)*smoothstep(-.21,-.11,q.x));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = sceneCoord(frag_coord);
    let x = (p.x - .055*p.y + .026*sin(3.1*p.y))/.85;
    let z = sqrt(max(.001, 1.0 - x*x));
    let uv = vec2f(asin(clamp(x,-1.0,1.0)), p.y);
    let bg = mix(vec3f(.15,.19,.16), vec3f(.38,.39,.27), fbm(p*2.0 + 2.0));
    let cloud = fbm(uv*vec2f(3.7,5.7));
    let fibre = fbm(uv*vec2f(17.0,105.0));
    var bark = mix(vec3f(.71,.66,.55), vec3f(.95,.94,.88), sat(.32 + cloud*.70));
    bark = bark*(.92 + .1*fibre);
    let marks = pores(uv)*(.35 + .65*smoothstep(.21,.69, fbm(uv*vec2f(31.0,13.0))));
    bark = mix(bark, vec3f(.19,.165,.134)*(.70 + .7*fibre), marks*(.73 + .25*fibre));
    // A healed branch scar interrupts the parallel lenticels.
    let scar = turn(.19)*(uv - vec2f(-.52,.27))/vec2f(.23,.11);
    let ring = length(scar) + .13*fbm(uv*31.0);
    let split = abs(scar.y + .20*sin(scar.x*2.0));
    let wound = exp(-1.6*ring*ring);
    bark = mix(bark, vec3f(.33,.25,.19), wound*(.66 + .25*cos(18.0*ring + 2.9*fbm(uv*22.0))));
    bark = bark*(1.0 - .46*exp(-6.0*split)*exp(-1.8*scar.x*scar.x));
    bark = sheet(bark, uv, vec2f(.24,-.47), 1.45, 1.0);
    bark = sheet(bark, uv, vec2f(-.81,.72), .94, -1.0);
    bark = bark*(.65 + .36*max(0.0, dot(normalize(vec2f(-.48,.88)), vec2f(x,z))));
    let shadow = (p - vec2f(.71,.13))*vec2f(4.0,13.0);
    bark = bark*(1.0 - .32*exp(-dot(shadow,shadow)));
    return finish(looseFlap(mix(bg, bark, cover(abs(x) - 1.0)), p));
}
