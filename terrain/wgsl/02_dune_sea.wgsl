// Ported from terrain/lib/02_dune_sea.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-02-dune-sea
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
fn band(a: f32, b: f32, x: f32) -> f32 { return smoothstep(a, b, x); }

fn hash(p: vec2f) -> f32 {
var a = fract(vec3f(p.xyx) * vec3f(.1031, .1030, .0973));
  a += dot(a, a.yzx + 33.33);
  return fract((a.x + a.y) * a.z);
}
fn n(p: vec2f) -> f32 {
var i = floor(p); var f = fract(p);
  f = f * f * (3. - 2. * f);
  return mix(mix(hash(i), hash(i + vec2f(1, 0)), f.x),
             mix(hash(i + vec2f(0, 1)), hash(i + 1.), f.x), f.y);
}
const R = mat2x2f(.8, .6, -.6, .8);
fn fb(p: vec2f) -> f32 {
  return .54 * n(p) + .27 * n(R * p * 2.03 + 17.) + .13 * n(p * 4.19 - 8.) +
         .06 * n(R * p * 8.37);
}

const UNIT = 22.; const FAR = 2400.; const SLOPE = 2.4; const HAZE = 3400.;
const EYE = vec3f(65, 25, 145);
const LOOK = vec3f(-9, 1, 29);
const CLOSE = vec3f(64, 2.2, 139);
const CLOOK = vec3f(28, 0.5, 103);
const REVERSE = vec3f(75, 7, 150);
const RLOOK = vec3f(20, 0, 10);

const SUN = vec3f(-.88, .28, .38);

fn phase(p: vec2f) -> f32 {
  return (p.y + .34 * p.x) / 62. + .48 * sin(p.x * .031 + p.y * .009) +
         .20 * sin(p.x * .061 - p.y * .012) + 1.42 * fb(p * .0078);
}

fn dune(t: f32) -> f32 {
var s = fract(t);
var stoss = pow(s / .76, 1.38);
var lee = (1. - s) / .24;
  lee = lee * lee * (1.85 - .85 * lee);
  
var k = band(.735, .775, s);
  return mix(stoss, lee, k);
}

fn height(p: vec2f) -> f32 {
var t = phase(p);
var horns = band(.28, .68, n(p * .011 + 7.));
var primary = (5.2 + 8.4 * fb(p * .0095)) * dune(t);
var secondary = horns * 3.1 * dune(.56 * t + .52 * sin(p.x * .023));
var megadune = 14.5 * dune(phase(p * .26) + .42) + 2.4 * fb(p * .016);
  return primary + secondary + megadune;
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var ph = fract(phase(q));
var lee = band(.745, .775, ph);
  
var rPhase = 24. * (q.y + .34 * q.x) + 2.8 * sin(q.x * 1.9 + q.y * .4) + 3.2 * n(q * 2.2);
var ripple = sin(rPhase) * (1. - lee) * (1. - band(.025, .14, px));
  
var crest = band(.55, .76, ph) * (1. - lee);
var deepOchre = vec3f(.48, .22, .085);
var warmGold = vec3f(.84, .54, .26);
var paleCrest = vec3f(.93, .69, .38);
var sand = mix(deepOchre, warmGold, .42 + .42 * fb(q * .12) + .16 * (1. - lee));
  sand = mix(sand, paleCrest, crest * .45);
  sand *= 1. + .065 * ripple;
  return sand;
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.075, .22, .52);
var horizon = mix(vec3f(.78, .72, .64), vec3f(.96, .74, .48), pow(s, 2.5));
var c = mix(horizon, zenith, pow(sat(y), .46));
  c += vec3f(.52, .30, .12) * pow(s, 6.) * (1. - .55 * sat(y));
  
var q = v.xz / (y + .06);
  q = R * q * vec2f(.45, 1.85) + vec2f(8., 9.);
var cloud = .65 * fb(q * .72) + .25 * fb(q * 2.4) + .10 * n(q * 8.);
var vapor = band(.52, .74, cloud) * band(.02, .18, y);
var cCol = mix(vec3f(.78, .70, .64), vec3f(1.18, .96, .74), band(.52, .74, cloud) * (.5 + .5 * pow(s, 2.)));
  c = mix(c, cCol, vapor * .58);
  c += vec3f(.65, .42, .18) * pow(s, 28.) + vec3f(3.2, 2.4, 1.5) * band(.9996, .99995, s);
  return c;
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
  } else {
    eye.y += height(eye.xz);
    look.y += height(look.xz);
  }
var f = normalize(look - eye); var right = normalize(cross(select(vec3f(0, 1, 0), vec3f(0, 0, 1), abs(f.y) > .999), f)); var up = cross(f, right);
  eye += u.slide * right;
  let uv = sceneCoord(frag_coord);
var v = normalize(f + .50 * (uv.x * right + uv.y * up));
var sun = normalize(select(select(SUN, vec3f(.84, .16, .42), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));
var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.; var ceiling = 36.;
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
    if (!(u.reference != 0) && i == 899)
      {break;}
  }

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

    
var ph = fract(phase(q));
var lee = band(.745, .775, ph);
var ripFade = (1. - lee) * (1. - band(.022, .14, footprint));
    if (ripFade > .005) {
var rPhase = 24. * (q.y + .34 * q.x) + 2.8 * sin(q.x * 1.9 + q.y * .4) + 3.2 * n(q * 2.2);
var ripSlope = cos(rPhase) * .18 * ripFade;
      normal = normalize(normal + vec3f(.34 * ripSlope, 0., ripSlope));
    }

var vis = 1.;
var reach = UNIT * .015;
    for (var i: i32 = 0; i < 64; i = i + 1) {
var a = p + sun * reach;
var g = a.y - height(a.xz);
      vis = min(vis, sat(.5 + g / (UNIT * .003 + reach * .045)));
      if (vis < .001)
        {break;}
      reach += clamp(g * .55, reach * .09 + UNIT * .004, reach * .24 + UNIT * .030);
    }

var nd = max(dot(normal, sun), 0.);
var sunCol =select(vec3f(2.45, 1.62, .94), vec3f(1.55, 1.48, 1.38), u.light_mode == 1);
    
var skyAmb = vec3f(.16, .28, .52);
var sandBounce = vec3f(.36, .18, .07) * (1. - nd * vis) * (.45 + .55 * sat(-dot(normal.xz, sun.xz)));
var illum = skyAmb * (.42 + .58 * normal.y) + sandBounce + sunCol * nd * vis;
    color = albedo * illum;

    
var halfV = normalize(sun - v);
var spec = pow(max(dot(normal, halfV), 0.), 26.) * vis * .22;
var crestRim = pow(1. - sat(dot(-v, normal)), 3.) * pow(sat(dot(v, sun)), 2.) * vis * .25;
    color += sunCol * (spec + crestRim * vec3f(1., .78, .48));

    
var haze = 1. - exp(-t / HAZE);
var dustCol = mix(vec3f(.78, .63, .47), sky(vec3f(v.x, .035, v.z), sun) * .92, .45);
    color = mix(color, dustCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(900., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.08);}
  return present(color);
}
