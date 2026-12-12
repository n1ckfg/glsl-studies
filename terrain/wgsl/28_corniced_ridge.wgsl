// Ported from terrain/lib/28_corniced_ridge.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-28-corniced-ridge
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
  return .52 * n(p) + .26 * n(R * p * 2.03 + 17.1) + .14 * n(p * 4.19 - 8.3) +
         .08 * n(R * p * 8.37 + 3.1);
}
fn fb3(p: vec2f) -> f32 {
  return .58 * n(p) + .28 * n(R * p * 2.05 + 11.2) + .14 * n(p * 4.13 - 4.7);
}
fn ridge(p: vec2f) -> f32 { return 1. - abs(2. * fb(p) - 1.); }

const UNIT = 9.0; const FAR = 1400.0; const SLOPE = 5.4; const HAZE = 1850.0;
const EYE = vec3f(42.0, 34.0, -82.0);
const LOOK = vec3f(1.0, 3.0, 7.0);
const CLOSE = vec3f(16.0, 20.0, -28.0);
const CLOOK = vec3f(2.0, 1.0, 15.0);
const REVERSE = vec3f(-63.0, 27.0, 83.0);
const RLOOK = vec3f(0.0, 2.0, 8.0);

const SUN = vec3f(-0.78, 0.34, -0.52);

fn spine(z: f32) -> f32 { return 8.2 * sin(z * .029) + 3.6 * sin(.073 * z); }
fn crest(z: f32) -> f32 { return 63. + 16. * sin(.021 * z) + 12. * n(vec2f(z * .048, 9.)); }

fn rock(p: vec2f) -> f32 {
var d = p.x - spine(p.y);
var flank = exp(-abs(d) / (select(26., 46., d < 0.)));
  
var ridgelet = band(58., 200., abs(d)) * (56. + 92. * sq(fb(p * .0058))) *
                   exp(-sq((abs(d) - 235. - 56. * sin(.013 * p.y)) / 82.));
  
var ribs = (2.6 + 2.6 * band(-28., -3., d)) * ridge(p * vec2f(.115, .072));
var leeFlutes = 1.65 * band(5., 32., d) * ridge(p * vec2f(.06, .16));
  return crest(p.y) * flank + ridgelet + ribs + leeFlutes + 18. * fb(p * .014);
}

fn pack(p: vec2f) -> f32 {
var d = p.x - spine(p.y);
  
var wind = fb3(p * vec2f(.28, .055));
var sastrugi = .46 * sq(band(.34, .72, wind)) * band(-30., -4., d) * (1. - band(3., 14., d));
var leeSlab = 2.4 * band(5., 28., d) * (fb3(p * .11) + .22 * ridge(p * vec2f(.18, .08)));
  return sastrugi + .28 + 3.2 * exp(-sq((d - 4.) / 6.)) + leeSlab;
}
fn height(p: vec2f) -> f32 { return rock(p) + pack(p); }

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var d = q.x - spine(q.y);
  
var cragMask = band(.20, .58, 1. - N.y) *
                   ((1. - band(-2., 8., d)) + .48 * band(12., 34., d) * band(.42, .72, ridge(q * .16))) *
                   band(.30, .64, ridge(q * vec2f(.22, .12)));
var granite = mix(vec3f(.055, .062, .076), vec3f(.22, .21, .20), fb(q * .48));
var snowCol = mix(vec3f(.84, .90, .96), vec3f(.95, .97, .99), fb3(q * .18));
  return mix(snowCol, granite, sat(cragMask));
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.028, .115, .36);
var horizon = vec3f(.68, .78, .88);
var c = mix(horizon, zenith, pow(sat(y), .46));
  c += vec3f(.48, .30, .14) * pow(s, 7.) * (1. - .55 * sat(y));

  
var q = v.xz / (y + .060);
  q = R * q * vec2f(.70, 1.55) + vec2f(56., 2.);
var cloud = .66 * fb(q * .80) + .22 * fb(q * 2.8) + .12 * n(q * 11.);
var vapor = band(.50, .68, cloud) * band(.01, .16, y);
var cloudCol = mix(vec3f(.52, .62, .74), vec3f(1.24, 1.16, 1.04), band(.48, .68, cloud));
  c = mix(c, cloudCol, vapor * .82);
  c += vec3f(.52, .34, .16) * pow(s, 28.) + vec3f(3.0, 2.5, 1.9) * band(.99965, .99995, s);
  return c;
}

fn clearance(p: vec3f) -> f32 {
var d = p.x - spine(p.z);
var ground = p.y - height(p.xz);
  if (d < -.8 || d > 8.8)
    {return ground;}
var top = height(vec2f(spine(p.z), p.z));
var scallop = .82 + .34 * n(vec2f(p.z * .09, 2.7)) + .16 * sin(p.z * .28);
var reach = 4.2 * scallop;
var a = vec2f((d - reach * .76) / reach, (p.y - top + .44 + .10 * d) / (1.28 * (.85 + .22 * scallop)));
  return min(ground, (length(a) - 1.) * 1.24);
}

fn spindrift(eye: vec3f, v: vec3f, maxT: f32, sun: vec3f) -> vec3f {
var endT = min(maxT, 220.);
  if (endT < 8.)
    {return vec3f(0);}
var cosT = dot(v, sun);
var forward = .35 + 1.45 * pow(sat(cosT), 4.0);
var acc = vec3f(0);
let STEPS = 6;
var dt = (endT - 8.) / f32(STEPS);
  for (var i: i32 = 0; i < STEPS; i = i + 1) {
var s = 8. + (f32(i) + .5) * dt;
var p = eye + v * s;
var d = p.x - spine(p.z);
    if (d > -2. && d < 28.) {
var top = height(vec2f(spine(p.z), p.z));
var dy = p.y - (top + 1.4 + .14 * d);
var plume = exp(-sq(dy / (2.6 + .18 * d))) * band(-1.5, 4.5, d) * (1. - band(9., 28., d));
var wisps = band(.34, .76, fb3(vec2f(p.z * .075, p.x * .16 - p.y * .12)));
      acc += vec3f(1.05, 1.02, .98) * forward * plume * wisps * .009 * dt;
    }
  }
  return acc;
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
var sun = normalize(select(select(SUN, vec3f(.82, .17, .42), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.0; var ceiling = 225.0;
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
    gap = clearance(p);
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

var sunCol =select(vec3f(1.85, 1.56, 1.24), vec3f(1.45, 1.44, 1.40), u.light_mode == 1);
var skyAmb = vec3f(.16, .30, .56); 
var bounceCol = vec3f(.22, .28, .38);

var color = sky(v, sun);
var primaryT = FAR;
  if (hit) {
    for (var i: i32 = 0; i < 7; i = i + 1) {
var m = (t + lo) * .5;
var p = eye + m * v;
      if (clearance(p) > 0.)
        {lo = m;}
      else
        {t = m;}
    }
    primaryT = t;
var p = eye + t * v;
var q = p.xz;
var ground = height(q);
var footprint = max(.0001, t / u.res.y);
var e = max(UNIT * .0012, footprint * .72);
var dx = vec2f(e, 0.);
var hx = height(q + dx) - height(q - dx); var hz = height(q + dx.yx) - height(q - dx.yx);
var normal = normalize(vec3f(-hx, 2. * e, -hz));
var onLip = p.y > ground + .025;
    if (onLip) {
var d = vec2f(max(.03, e), 0.);
      normal = normalize(vec3f(clearance(p + d.xyy) - clearance(p - d.xyy), clearance(p + d.yxy) - clearance(p - d.yxy), clearance(p + d.yyx) - clearance(p - d.yyx)));
    }
var albedo =select(material(vec3f(q.x, ground, q.y), normal, footprint), vec3f(.88, .93, .98), onLip);
var isSnow = band(.45, .75, albedo.b);

var grain = fb(q / (UNIT * .027));
var bumpScale = UNIT * .025;
var b = q / bumpScale + vec2f(p.y / bumpScale * .65, 0.);
var fade = 1. - band(.12, .8, footprint / bumpScale);
    normal = normalize(
        normal +
        fade * .22 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .90 + .16 * grain + .08 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

var vis = 1.;
var reach = UNIT * .015;
    for (var i: i32 = 0; i < 64; i = i + 1) {
var a = p + sun * reach;
var g = clearance(a);
      vis = min(vis, sat(.5 + g / (UNIT * .003 + reach * .055)));
      if (vis < .001)
        {break;}
      reach += clamp(g * .57, reach * .095 + UNIT * .004, reach * .25 + UNIT * .032);
    }

var nd = max(dot(normal, sun), 0.);
var illum = skyAmb * (.42 + .58 * normal.y) + bounceCol * (.5 - .5 * normal.y) + sunCol * nd * vis;
    
var sssLip =select(0., band(.1, 1.0, sat(dot(v, sun) * .6 + .4)) * (1. - .5 * vis) * .42, onLip);
    color = albedo * illum + vec3f(.14, .42, .68) * sssLip * isSnow;

    
var halfV = normalize(sun - v);
var spec = pow(max(dot(normal, halfV), 0.), 42.) * isSnow * vis * .35;
    color += sunCol * spec;

var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.56, .68, .82), sky(vec3f(v.x, .03, v.z), sun) * .90, .65);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0) {
    color += spindrift(eye, v, primaryT, sun);
    color = aces(color * 1.02);
  }
  return present(color);
}
