// Ported from terrain/lib/18_sulfide_vents.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-18-sulfide-vents
// Uniform mapping: uEye->u.cam_pos, uTarget->u.cam_target, uView->u.cam_mode,
// uLight->u.light_mode, uDebug->u.debug_mode, uSlide->u.slide,
// uReference->u.reference (i32, nonzero = finer traversal),
// uTide->u.tide, uWindStrength->u.wind_strength, uWindHeading->u.wind_dir.xz.
// GLSL uView/uLight are 0/1/2 presets here; the harness owns cam_mode/light_mode,
// and light_mode==1 is desaturated by present() for the QA grayscale gate.

struct Uniforms {
    res: vec2f,
    time: f32,
    open: f32,
    light_mode: i32,
    cam_mode: i32,
    _pad0: i32,
    _pad1: i32,
    cam_pos: vec3f,
    cam_target: vec3f,
    light_dir: vec3f,
    cam_fov: f32,
    internal_light: f32,
    exposure: f32,
    light_preset: i32,
    light_mask: i32,
    seed: f32,
    debug_mode: i32,
    density: f32,
    length: f32,
    mode_param: f32,
    bg_color: vec3f,
    pressure: f32,
    dilation: f32,
    dew: f32,
    wind_strength: f32,
    wind_dir: vec3f,
    slide: f32,
    reference: i32,
    tide: f32,
};
@group(0) @binding(0) var<uniform> u: Uniforms;

fn sceneCoord(frag_coord: vec4f) -> vec2f {
    // WebGPU fragment y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    return (2.0 * fc - u.res) / u.res.y;
}

fn mod1(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }

fn present(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2)), 1.0);
}

fn sat(x: f32) -> f32 { return clamp(x, 0., 1.); }
fn sq(x: f32) -> f32 { return x * x; }
fn band(a: f32, b: f32, x: f32) -> f32 { return smoothstep(a, b, x); }
fn hash(p: vec2f) -> f32 {
var a = fract(vec3f(p.xyx) * vec3f(.1031, .1030, .0973));
  a += dot(a, a.yzx + 33.33);
  return fract((a.x + a.y) * a.z);
}
fn n(p: vec2f) -> f32 {
var i = floor(p); var f = fract(p);
  f = f * f * (3. - 2. * f);
  return mix(mix(hash(i), hash(i + vec2f(1, 0)), f.x), mix(hash(i + vec2f(0, 1)), hash(i + 1.), f.x),
             f.y);
}
const R = mat2x2f(.8, .6, -.6, .8);
fn fb(p: vec2f) -> f32 {
  return .54 * n(p) + .27 * n(R * p * 2.03 + 17.) + .13 * n(p * 4.19 - 8.) + .06 * n(R * p * 8.37);
}
fn ridge(p: vec2f) -> f32 { return 1. - abs(2. * fb(p) - 1.); }

const UNIT = 2.0; const FAR = 66.0; const SLOPE = 7.0; const HAZE = 24.0;
const EYE = vec3f(-4.8, 4.8659048, -6.4);
const LOOK = vec3f(0.2, 3.2017798, 1.2);
const CLOSE = vec3f(-2.9, 3.5605185, -4.1);
const CLOOK = vec3f(0.0, 2.7545671, 0.0);
const REVERSE = vec3f(6.0, 5.4255805, 9.6);
const RLOOK = vec3f(-0.2, 5.8901906, 0.6);
const SUN = vec3f(-0.62, 0.62, -0.49);

fn basement(p: vec2f) -> f32 {
var pillow = ridge(R * p * vec2f(.58, .84));
  return .90 * pillow + .76 * fb(p * .16) + .24 * fb(p * 2.1);
}
fn pipe(p: vec2f, center: vec2f, radius: f32, h: f32) -> f32 {
var d = (p - center) / radius;
var r = length(d); var az = atan2(d.y, d.x + .00001);
var outline = 1. + .10 * sin(3. * az) + .065 * cos(5. * az + radius);
  r /= outline;
var apron = .22 * h * exp(-sq(r * .72));
var shell = (1. - band(.45, .97, r)) * .46 + .54 * exp(-sq(r * 1.54));
var bore = .40 * exp(-sq(r / .225));
  return apron + h * (shell - bore);
}
fn sulfide(p: vec2f) -> f32 {
var a = p - vec2f(.18 * sin(.9 * p.y), 0);
var main = pipe(a, vec2f(0), 1.14, 3.65);
  main = max(main, pipe(a, vec2f(-1.13, .41), .48, 2.46));
  main = max(main, pipe(a, vec2f(.89, .72), .47, 2.03));
  main = max(main, pipe(a, vec2f(-.62, -.77), .38, 1.48));
var other = pipe(p, vec2f(3.7, 6.4), 1.15, 3.05);
  other = max(other, pipe(p, vec2f(4.7, 6.7), .62, 1.8));
var back = pipe(p, vec2f(-3.4, 11.1), 1.15, 2.86);
  return max(main, max(other, back));
}
fn height(p: vec2f) -> f32 {
var sulf = sulfide(p);
var crust = 0.;
  if (sulf > .06) {
var mask = band(.06, .65, sulf);
var collar = fract(sulf * 1.8 + .79 * n(p * 2.9));
var ledge = band(.09, .33, collar) * (1. - band(.40, .96, collar));
var broken = n(p * 5.8);
    crust = mask * (.14 + .17 * ledge * band(.23, .61, broken) + .22 * broken);
  }
  return basement(p) + sulf + crust;
}
fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var mineral = band(.13, .8, sulfide(p.xz));
var bands = fb(vec2f(p.y * 4.5 + p.x * .54, p.z * .83));
var wall = vec2f(p.x + 1.45 * p.z, p.y);
var pores = n(wall * 12. + n(wall * 3.));
var broken = band(.28, .60, pores);
  
var basaltDark = vec3f(.042, .052, .056);
var sediment = vec3f(.22, .20, .155);
var sedMask = band(.68, .92, N.y) * band(.34, .68, fb(p.xz * 1.3));
var basalt = mix(basaltDark, sediment, sedMask * .72);

  
var pyrite = vec3f(.036, .038, .040);
var ochreRust = vec3f(.42, .22, .08);
var chalco = vec3f(.46, .37, .17);
var chimney = mix(pyrite, mix(ochreRust, chalco, band(.40, .72, pores)), (.18 + .72 * bands) * (.38 + .62 * broken));
var sulfate = band(.46, .68, bands) * broken * band(.48, .86, N.y);
  chimney = mix(chimney, vec3f(.68, .64, .52), sulfate * .85);
  return mix(basalt, chimney, mineral);
}

fn plumeAt(p: vec3f, src: vec2f, baseH: f32, scale: f32) -> f32 {
var y = p.y - baseH;
  if (y < -.1 || y > 11.5 * scale)
    {return 0.;}
var axis = src + vec2f(.14 * y + .030 * y * y, .18 * y);
var width = (.20 + .15 * y) * scale;
var puff = .58 * fb(p.xz * 1.65 + p.y * vec2f(.88, -.64)) +
               .42 * ridge(p.xz * 2.8 - p.y * vec2f(.45, .72));
  return exp(-dot(p.xz - axis, p.xz - axis) / sq(width)) * (.38 + .85 * puff) * band(-.05, .42, y) *
         (1. - band(5.5 * scale, 11.2 * scale, y));
}

fn plume(p: vec3f, h0: f32, h1: f32) -> f32 {
  return plumeAt(p, vec2f(0.), h0, 1.0) + .65 * plumeAt(p, vec2f(3.7, 6.4), h1, .85);
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
  
  return mix(vec3f(.003, .016, .026), vec3f(.008, .034, .048), sat(v.y * .5 + .5));
}

fn aces(x: vec3f) -> vec3f {
let m1 = mat3x3f(.59719, .07600, .02840, .35458, .90834, .13383, .04823, .01566, .83777);
let m2 = mat3x3f(1.60475, -.10208, -.00327, -.53108, 1.10813, -.07276, -.07367, -.00605, 1.07602);
var v = m1 * x;
var a = v * (v + .0245786) - .000090537;
var b = v * (.983729 * v + .4329510) + .238081;
  return clamp(m2 * (a / b), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
var eye = EYE; var look = LOOK;
  if (u.cam_mode == 1) {
    eye = CLOSE;
    look = CLOOK;
  }
  if (u.cam_mode == 2) {
    eye = REVERSE;
    look = RLOOK;
  }
  if (length(u.cam_pos - u.cam_target) > .001) {
    eye = u.cam_pos;
    look = u.cam_target;
  }
var f = normalize(look - eye); var right = normalize(cross(select(vec3f(0, 1, 0), vec3f(0, 0, 1), abs(f.y) > .999), f)); var up = cross(f, right);
  eye += u.slide * right;
  let uv = sceneCoord(frag_coord);
var v = normalize(f + .50 * (uv.x * right + uv.y * up));
var sun = normalize(select(select(SUN, vec3f(.8, .17, .4), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.0; var ceiling = 14.0;
var rise = v.y - grade * v.z;
var above = eye.y - grade * eye.z - ceiling;
  if (above > 0.)
    {t =select(FAR + 1., above / -rise, rise < 0.);}
  for (var i: i32 = 0; i < 2200; i = i + 1) {
    steps = i;
    if (t > FAR)
      {break;}
var p = eye + t * v;
    if (p.y - grade * p.z > ceiling + .01 && rise >= 0.) {
      t = FAR + 1.;
      break;
    }
    gap = p.y - height(p.xz);
    if (gap <= 0.) {
      hit = true;
      break;
    }
    lo = t;
    t += max((select(1., .45, (u.reference != 0))) *
                 max(UNIT * .0015, t * (select(.005, .0015, i < (select(460, 920, (u.reference != 0)))))),
             min(gap / (.18 + max(0., -v.y) + (select(SLOPE, SLOPE * 1.85, (u.reference != 0))) * length(v.xz)),
                 FAR * .012));
    if (!(u.reference != 0) && i == 1499)
      {break;}
  }

var lamp = eye + 3.2 * sun + vec3f(0, .55, 0);
var color = sky(v, sun);
  if (hit) {
    for (var i: i32 = 0; i < 7; i = i + 1) {
var m = (t + lo) * .5;
var p = eye + m * v;
      if (p.y > height(p.xz))
        {lo = m;}
      else
        {t = m;}
    }
var p = eye + t * v;
var q = p.xz;
var ground = height(q);
var footprint = max(.0001, t / u.res.y);
var e = max(UNIT * .0012, footprint * .72);
var dx = vec2f(e, 0.);
var hx = height(q + dx) - height(q - dx); var hz = height(q + dx.yx) - height(q - dx.yx);
var normal = normalize(vec3f(-hx, 2. * e, -hz));
var albedo = material(vec3f(q.x, ground, q.y), normal, footprint);

var grain = fb(q / (UNIT * .027));
var bumpScale = UNIT * .025;
var b = q / bumpScale + vec2f(p.y / bumpScale * .65, 0.);
var fade = 1. - band(.12, .8, footprint / bumpScale);
    normal = normalize(
        normal +
        fade * .26 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .86 + .22 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

var toLamp = lamp - p;
var ldist = length(toLamp);
var lightDir = toLamp / max(ldist, .001);
var vis = 1.;
var reach = UNIT * .015;
    for (var i: i32 = 0; i < 64; i = i + 1) {
      if (reach >= ldist)
        {break;}
var a = p + normal * max(.008, .45 * e) + lightDir * reach;
var g = a.y - height(a.xz);
      vis = min(vis, sat(.5 + g / (UNIT * .003 + reach * .055)));
      if (vis < .001)
        {break;}
      reach += clamp(g * .57, reach * .095 + UNIT * .004, reach * .25 + UNIT * .032);
    }

var lit = max(0., dot(normal, lightDir));
var beam = band(.56, .95, dot(normalize(p - lamp), f));
var atten = 1. / (1. + .005 * ldist * ldist);
var lampCol = vec3f(1.85, 1.65, 1.28) * exp(-ldist * vec3f(.065, .028, .022));
var irradiance = vec3f(.042, .085, .105) * (.55 + .45 * normal.y) +
                      lampCol * lit * (.30 + 1.05 * beam) * vis * atten;
    
var halfV = normalize(lightDir - v);
var spec = pow(max(dot(normal, halfV), 0.), 42.) * (.22 + .55 * band(.2, .9, sulfide(q))) *
                 vis * (.3 + .9 * beam) * atten;
var surf = albedo * irradiance + lampCol * spec * .45;
    
var waterAbs = exp(-t * vec3f(.095, .042, .034));
    color = mix(sky(v, sun), surf, waterAbs);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0) {
var stop = min(select(FAR, t, hit), 24.);
var h0 = height(vec2f(0.)); var h1 = height(vec2f(3.7, 6.4));
var volAccum = vec3f(0);
var trans = 1.;
var dt = stop / 28.;
    for (var k: i32 = 0; k < 28; k = k + 1) {
var s = (f32(k) + .5) * dt;
var a = eye + v * s;
var dSmoke = plume(a, h0, h1);
      
var toL = lamp - a;
var ld = length(toL);
var cone = band(.62, .96, dot(normalize(a - lamp), f)) / (1. + .012 * ld * ld);
var lCol = vec3f(.85, .92, .88) * exp(-ld * vec3f(.08, .035, .028));
      
var dens = .008 + 1.55 * dSmoke;
var scCol = mix(vec3f(.028, .085, .105) * (.18 + 1.2 * cone),
                       vec3f(.016, .022, .024) + lCol * .055 * cone,
                       band(.02, .25, dSmoke));
var ext = exp(-dens * dt);
      volAccum += trans * scCol * (1. - ext);
      trans *= ext;
    }
    color = color * trans + volAccum;

    
var vz =select(v.x, v.z, abs(v.z) > abs(v.x));
var origin =select(eye.x, eye.z, abs(v.z) > abs(v.x));
    for (var i: i32 = 0; i < 16; i = i + 1) {
var plane = floor(origin / .65) + (select(-f32(i), f32(i + 1), vz > 0.));
var pt = (plane * .65 - origin) / (select(.01, vz, abs(vz) > .01));
      if (pt < .4 || pt > stop)
        {break;}
var a = eye + v * pt;
var puv = vec2f(select(a.z, a.x, abs(v.z) > abs(v.x)), a.y) * 2.6;
var cell = floor(puv) + plane;
var seed = hash(cell);
      if (seed < .84)
        {continue;}
var center = .15 + .7 * vec2f(seed, hash(cell + 52.));
var d = length(fract(puv) - center);
var rad = .007 + .012 * seed;
var aa = max(.006, 2.6 * pt / u.res.y);
var cone = .25 + .75 * band(.55, .95, dot(normalize(a - lamp), f));
      color += vec3f(.26, .34, .32) * cone * max(0., 1. - d / (rad + aa)) * rad / (rad + aa) *
               exp(-pt * .20);
    }
    color = aces(color * 1.25);
  }
  return present(color);
}
