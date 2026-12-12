// Ported from terrain/lib/16_yardang_corridor.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-16-yardang-corridor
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

const UNIT = 14.0; const FAR = 1100.0; const SLOPE = 4.8; const HAZE = 1050.0;
const EYE = vec3f(43.0, 13.4878054, 57.0);
const LOOK = vec3f(-8.0, 1.2001320, 1.0);
const CLOSE = vec3f(19.0, 3.6028333, 27.0);
const CLOOK = vec3f(-4.0, 1.4553230, 5.0);
const REVERSE = vec3f(-26.0, 15.6944380, 30.0);
const RLOOK = vec3f(12.0, 1.6810089, 5.0);

const SUN = vec3f(-0.74, 0.34, -0.58);

fn fin(p: vec2f) -> f32 {
var a = R * p;
  a.x += 3.9 * sin(.072 * a.x) + 1.7 * sin(a.y * .053) + 2.8 * sin(a.y * .019) +
         2.7 * (n(a * .034) - .5);
var row = floor(a.x / 14.);
var period = 39. + 29. * hash(vec2f(row, 19));
var along = a.y + hash(vec2f(row, 6)) * 67.;
var id = vec2f(row, floor(along / period));
var seed = hash(id);
var t = sat((fract(along / period) - .05 - .11 * seed) / (.64 + .18 * hash(id - 59.)));
  
var nose = band(0., .08 + .14 * seed, t);
var taper = (1. - band(.46 + .34 * seed, 1., t)) * mix(1., 1. - .55 * t, seed);
var halfW = (2.7 + 2.5 * seed) * (.15 + .85 * taper) * (.84 + .16 * sin(7. * t + seed * 4.));
var lateral = abs(mod1(a.x, 14.) - (5.8 + 2.6 * hash(id + 41.)) - .83 * sin(t * 4.));
var crosscut = 1. - band(.06, 1., lateral / halfW);
var eroded = band(.26, .78, hash(id + 14.) * .55 + .45 * n(p * .028));
  return (2.8 + 10.2 * seed) * nose * taper * crosscut * eroded;
}

fn height(p: vec2f) -> f32 {
var h = fin(p);
var a = R * p;
var flute = ridge(a * vec2f(.95, .095));
  
var ledge = .28 * sin(h * 1.45 + .5 * fb(p * .08)) * band(.8, 4.5, h);
  
var drift = .22 * n(a * vec2f(.18, .055)) * (1. - band(.2, 2.5, h));
var farR = band(170., 440., length(p)) * 28. * fb(p * .014);
  return h + ledge + band(.4, 3.2, h) * (1.15 * flute + .30 * ridge(a * .83)) + drift + farR +
         1.1 * fb(p * .071);
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var a = R * p.xz;
var h = fin(p.xz);
  
var strata = p.y * .78 + 1.15 * fb(p.xz * .038);
var s1 = .5 + .5 * sin(strata * 3.1 + .6 * sin(strata * 7.3));
var s2 = fb(vec2f(strata * 1.4, a.y * .045));
var grooves = ridge(a * vec2f(.95, .095));
var paleClay = vec3f(.68, .54, .37);
var ochre = vec3f(.52, .33, .19);
var umber = vec3f(.22, .14, .095);
var rock = mix(umber, ochre, .35 + .65 * s2);
  rock = mix(rock, paleClay, band(.45, .82, s1) * (.45 + .55 * grooves));
  
var capMask = band(3.5, 8.5, h) * band(.72, .94, N.y);
  rock = mix(rock, vec3f(.28, .20, .14), capMask * .42);

  
var rip = .5 + .5 * sin(a.y * 2.8 + 1.4 * fb(a * .35));
var ripFade = 1. - band(.08, .55, px);
var sand = mix(vec3f(.50, .36, .22), vec3f(.62, .47, .30), .5 + .35 * (rip - .5) * ripFade);
var lag = mix(vec3f(.19, .15, .12), vec3f(.34, .26, .19), fb(a * .85));
var floorCol = mix(sand, lag, band(.35, .72, fb(a * vec2f(.16, .06) + 4.)));
  return mix(floorCol, rock, band(.18, 1.9, h));
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
var zenith = vec3f(.10, .24, .50);
var horizon = vec3f(.84, .74, .60);
var c = mix(horizon, zenith, pow(sat(y), .48));
  c += vec3f(.55, .34, .15) * pow(s, 6.) * (1. - .55 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.70, 1.40) + vec2f(48., 16.);
var cloud = .66 * fb(q * .78) + .24 * fb(q * 3.1) + .10 * n(q * 11.);
var vapor = band(.50, .72, cloud) * band(.01, .16, y);
var cCol = mix(vec3f(.68, .66, .64), vec3f(1.15, 1.02, .84), band(.48, .70, cloud));
  c = mix(c, cCol, vapor * .82);
  return c + vec3f(.55, .36, .16) * pow(s, 28.) + vec3f(3.2, 2.5, 1.7) * band(.9996, .99995, s);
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
var grade = 0.0; var ceiling = 72.0;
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

var sunCol =select(vec3f(2.25, 1.62, 1.04), vec3f(1.55, 1.50, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.24, .34, .52);
var bounceCol = vec3f(.38, .25, .14);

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
        fade * .24 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .88 + .20 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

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
    
var ao = .68 + .32 * band(0., 5., fin(q));
var illum = skyAmb * (.45 + .55 * normal.y) * ao +
                 bounceCol * (.55 - .45 * normal.y) * (.55 + .45 * vis) + sunCol * nd * vis;
    color = albedo * illum;

    
var haze = 1. - exp(-t / HAZE);
var dustCol = mix(vec3f(.78, .65, .50), sky(vec3f(v.x, .03, v.z), sun) * .92, .45);
    color = mix(color, dustCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.10);}
  return present(color);
}
