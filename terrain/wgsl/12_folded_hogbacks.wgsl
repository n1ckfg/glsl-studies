// Ported from terrain/lib/12_folded_hogbacks.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-12-folded-hogbacks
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
  return mix(mix(hash(i), hash(i + vec2f(1, 0)), f.x),
             mix(hash(i + vec2f(0, 1)), hash(i + 1.), f.x), f.y);
}
const R = mat2x2f(.8, .6, -.6, .8);
fn fb(p: vec2f) -> f32 {
  return .54 * n(p) + .27 * n(R * p * 2.03 + 17.) + .13 * n(p * 4.19 - 8.) +
         .06 * n(R * p * 8.37);
}
fn ridge(p: vec2f) -> f32 { return 1. - abs(2. * fb(p) - 1.); }

const UNIT = 22.0; const FAR = 1900.0; const SLOPE = 3.8; const HAZE = 2400.0;
const EYE = vec3f(-112.0, 84.1651230, -155.0);
const LOOK = vec3f(6.0, 24.1359348, 27.0);
const CLOSE = vec3f(-53.0, 19.6286488, -65.0);
const CLOOK = vec3f(-21.0, 24.2156773, 6.0);
const REVERSE = vec3f(86.0, 79.9917450, 124.0);
const RLOOK = vec3f(-38.0, 18.4922180, 0.0);

const SUN = vec3f(-0.74, 0.34, -0.58);

fn strike(p: vec2f) -> f32 {
  return p.x - .29 * p.y + 26. * sin(.011 * p.y + .5) + .0016 * sq(clamp(p.y, -145., 145.)) +
         5. * sin(.024 * p.y);
}

fn rib(s: f32, crest: f32, w: f32, h: f32) -> f32 {
var d = s - crest;
  return h * (select(1. - band(0., w * .24, d), pow(sat(1. + d / w), 1.18), d < 0.));
}
fn relief(p: vec2f) -> f32 {
var s = strike(p);
var r = max(max(rib(s, -107., 45., 28.), rib(s, -57., 38., 23.)),
                max(rib(s, -11., 41., 35.), rib(s, 49., 52., 43.)));
  return max(r, max(rib(s, 112., 49., 29.), rib(s, 154., 30., 16.)));
}

fn height(p: vec2f) -> f32 {
var r = relief(p);
var s = strike(p);
var notch = abs(p.y - 54. - .54 * p.x - 7. * sin(.052 * p.x));
var cut = abs(p.y - .31 * p.x - 17. * sin(.031 * p.x) + 39.);
var strength = (.66 + .34 * band(2., 12., cut)) * (.64 + .62 * n(p * .012)) *
                   (.40 + .60 * band(2., 19., notch));
var joint = abs(fract((p.y + .28 * p.x) / 7.8 + .26 * n(p * .14)) - .5);
  
var rill = ridge(vec2f(s * .04, p.y * .16 + 1.5 * n(p * .04))) * band(2., 16., r);
  
var ledge = .85 * sin((r * strength - .38 * s) * .55) * band(6., 22., r);

var farR = band(200., 475., length(p)) * (112. * sq(fb(p * .005)) + 16. * ridge(p * .022));
var tile = vec2f(s * .62 + .14 * p.y, p.y * .48) + .23 * sin(p.yx * .27);
var id = floor(tile);
var chip = hash(id);
var uv = abs(fract(tile) - (.46 + .08 * vec2f(chip, hash(id + 8.))));
var plate = max(0., min(.65 + .3 * uv.x, 1. - max(uv.x * 2.6, uv.y * 2.25)));
var talus = band(.4, 5., r) * (1. - band(12., 24., r)) * band(.34, .72, n(p * .088));

  return .85 * talus * plate * band(.42, .83, chip) + r * strength + 3.8 * fb(p * .046) + ledge +
         band(2., 18., r) * (2.2 * ridge(p * .17) + 1.1 * rill - 1.55 * exp(-joint * 14.)) + farR;
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var s = strike(p.xz);
var bedding = (p.y - .54 * s) * .42 + 1.4 * fb(p.xz * .04);
var cap = band(8., 22., relief(p.xz));
var joint = fb(vec2f(s * .16, p.z * .085));
var bedVar = n(vec2f(bedding, 1.3));
var bedFine = n(vec2f(bedding * 3.4, p.z * .02));

  
var redSand = vec3f(.36, .155, .088);
var buffSand = vec3f(.55, .41, .24);
var creamBed = vec3f(.64, .54, .38);
var stone = mix(redSand, buffSand, band(.25, .75, bedVar));
  stone = mix(stone, creamBed, band(.68, .88, bedFine) * .55);
  stone *= .78 + .38 * joint;

  
var vegNoise = fb(p.xz * .38);
var juniper = band(.56, .78, fb(p.xz * .65 + 7.)) * band(.76, .94, N.y);
var sage = mix(vec3f(.13, .145, .078), vec3f(.28, .25, .135), vegNoise);
var pine = vec3f(.048, .082, .036);
var scrub = mix(sage, pine, juniper * .72);

  
var steep = band(.06, .30, 1. - N.y);
  return mix(scrub, stone, sat(cap * .78 + steep));
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
var zenith = vec3f(.07, .22, .50);
var horizon = vec3f(.70, .74, .76);
var c = mix(horizon, zenith, pow(sat(y), .48));
  c += vec3f(.48, .28, .12) * pow(s, 7.) * (1. - .55 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.72, 1.42) + vec2f(36., 12.);
var cloud = .65 * fb(q * .78) + .25 * fb(q * 3.0) + .10 * n(q * 11.);
var vapor = band(.46, .70, cloud) * band(.01, .16, y);
var cDark = mix(vec3f(.52, .58, .68), vec3f(.76, .64, .52), pow(s, 2.5));
var cLit = vec3f(1.18, 1.06, .88);
  c = mix(c, mix(cDark, cLit, band(.46, .68, cloud) * (.55 + .45 * s)), vapor * .90);
  c += vec3f(.62, .40, .18) * pow(s, 28.) + vec3f(3.0, 2.4, 1.6) * band(.9997, .99996, s);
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
  }
var f = normalize(look - eye); var right = normalize(cross(select(vec3f(0, 1, 0), vec3f(0, 0, 1), abs(f.y) > .999), f)); var up = cross(f, right);
  eye += u.slide * right;
  let uv = sceneCoord(frag_coord);
var v = normalize(f + .50 * (uv.x * right + uv.y * up));
var sun = normalize(select(select(SUN, vec3f(.82, .18, .42), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.0; var ceiling = 178.0;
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

var sunCol =select(vec3f(2.30, 1.58, .98), vec3f(1.62, 1.56, 1.44), u.light_mode == 1);
var skyAmb = vec3f(.22, .35, .54);
var bounceCol = vec3f(.28, .17, .09);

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

var grain = fb(q / (UNIT * .026));
var bumpScale = UNIT * .024;
var b = q / bumpScale + vec2f(p.y / bumpScale * .65, 0.);
var fade = 1. - band(.12, .8, footprint / bumpScale);
    normal = normalize(
        normal +
        fade * .26 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .86 + .24 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

var vis = 1.;
var reach = UNIT * .015;
    for (var i: i32 = 0; i < 64; i = i + 1) {
var a = p + sun * reach;
var g = a.y - height(a.xz);
      vis = min(vis, sat(.5 + g / (UNIT * .003 + reach * .055)));
      if (vis < .001)
        {break;}
      reach += clamp(g * .57, reach * .095 + UNIT * .004, reach * .25 + UNIT * .032);
    }
var nd = max(dot(normal, sun), 0.);
var illum = skyAmb * (.44 + .56 * normal.y) + bounceCol * (.45 + .55 * (1. - normal.y)) * .65 +
                 sunCol * nd * vis;
    color = albedo * illum;

var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.56, .60, .66), sky(vec3f(v.x, .03, v.z), sun) * .86, .65);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.16);}
  return present(color);
}
