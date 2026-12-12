// Ported from terrain/lib/04_clay_badlands.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-04-clay-badlands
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
fn sq(a: f32) -> f32 { return a * a; }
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

fn cells(p: vec2f) -> vec3f {
var b = floor(p);
var a = 8.; var c = 9.; var k = 0.;
  for (var j: i32 = -1; j <= 1; j = j + 1)
    {for (var i: i32 = -1; i <= 1; i = i + 1) {
var id = b + vec2f(f32(i), f32(j));
var h = hash(id);
var v = id + .12 + .76 * vec2f(h, hash(id + 37.)) - p;
var d = dot(v, v);
      if (d < a) {
        c = a;
        a = d;
        k = h;
      } else
        {c = min(c, d);}
    }}
  return vec3f(sqrt(a), sqrt(c) - sqrt(a), k);
}

const UNIT = 18.; const FAR = 850.; const SLOPE = 3.8; const HAZE = 1250.;
const EYE = vec3f(-22, 7.2, -23);
const LOOK = vec3f(7, 3.2, 49);
const CLOSE = vec3f(-6, 1.7, 5);
const CLOOK = vec3f(9, 1, 30);
const REVERSE = vec3f(40, 8, 110);
const RLOOK = vec3f(-13, 0, 4);
const SUN = vec3f(-.88, .31, -.36);

fn network(p_in: vec2f) -> f32 {
var p = p_in;

  p.x += 3.4 * (fb(p * .078) - .5);
  p.y += 2.6 * (fb(p * .086 + 9.) - .5);
var trunk = 4.2 * sin(p.y * .078) + 2.1 * sin(.165 * p.y);
var x = p.x - trunk;
var side = sign(x); var a = abs(x);
var v = p.y - .62 * a - 2.1 * sin(a * .32 + side) + side * 4.2;
var d = a;
var k = floor(v / 18. + .5);
  for (var j: i32 = -1; j <= 1; j = j + 1) {
var id = k + f32(j);
var off = (hash(vec2f(id, side)) - .5) * 7.8;
var g = v - id * 18. - off;
var branch = (sqrt(g * g + .16) - .4) * .75 + .18 * a;
var fingers = abs(fract((a - .85 * abs(g) + .9 * sin(g * .45)) / 6.3 + .5) - .5) * 3.1 +
                    .44 * abs(g) + .18 * a;
    d = min(d, min(branch, fingers));
  }
  return d;
}

fn height(p: vec2f) -> f32 {
var d = network(p);
var divide = 10.5 + 14. * fb(p * .034);
  return band(8., 38., d) * (8.5 + 18. * fb(p * .033)) + .074 * p.y +
         divide * (1. - exp(-d / divide)) + .22 * fb(p * .82) +
         band(.4, 5., d) * 1.25 * ridge(p * .19);
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
  
var z = p.y - .062 * p.z + .045 * p.x + .45 * fb(p.xz * .045);
var s = fb(vec2f(z * .52, p.x * .028));
var paleBuff = vec3f(.68, .57, .43);
var warmOchre = vec3f(.58, .35, .19);
var rustClay = vec3f(.42, .165, .095);
var ashGrey = vec3f(.46, .43, .45);

var clay = mix(warmOchre, paleBuff, band(.25, .75, s));
  
var redBand = exp(-sq((fract(z / 9.2) - .26) / .085)) +
                  .7 * exp(-sq((fract(z / 9.2) - .74) / .06));
var ashBand = exp(-sq((fract(z / 9.2) - .50) / .075));
  clay = mix(clay, rustClay, sat(.72 * redBand));
  clay = mix(clay, ashGrey, sat(.65 * ashBand));

  
var d = network(p.xz);
var washFloor = exp(-d * 1.15);
var silt = mix(vec3f(.45, .38, .31), vec3f(.22, .17, .13), exp(-d * 2.5));
  clay = mix(clay, silt, washFloor * .72);
  return clay * (.84 + .28 * fb(p.xz * 1.4));
}

fn clasts(q: vec2f, diameter: f32, px: f32) -> f32 {
var c = cells(q / diameter);
var support = 1. - band(.16, .43, c.x);
  return (support * (.4 + c.z) * (.48 + .52 * n(q / diameter * 4.)) - .17) *
         (1. - band(.12, .9, px / diameter));
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
var zenith = vec3f(.075, .21, .48);
var horizon = mix(vec3f(.74, .70, .66), vec3f(.94, .74, .54), pow(s, 2.5));
var c = mix(horizon, zenith, pow(sat(y), .48));
  c += vec3f(.48, .29, .12) * pow(s, 7.) * (1. - .55 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.72, 1.42) + vec2f(16., 9.);
var cloud = .68 * fb(q * .76) + .22 * fb(q * 2.8) + .10 * n(q * 9.5);
var vapor = band(.48, .70, cloud) * band(.01, .16, y);
var cCol = mix(vec3f(.64, .62, .66), vec3f(1.18, 1.02, .84), band(.48, .70, cloud) * (.5 + .5 * pow(s, 2.)));
  c = mix(c, cCol, vapor * .80);
  c += vec3f(.60, .40, .18) * pow(s, 28.) + vec3f(3.0, 2.4, 1.6) * band(.99965, .99995, s);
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
var sun = normalize(select(select(SUN, vec3f(.84, .16, .38), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));
var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = .074; var ceiling = 62.;
var rise = v.y - grade * v.z;
var above = eye.y - grade * eye.z - ceiling;
  if (above > 0.)
    {t =select(FAR + 1., above / -rise, rise < 0.);}
  for (var i: i32 = 0; i < 2400; i = i + 1) {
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
                 max(UNIT * .0015, t * (select(.0075, .0015, i < (select(460, 920, (u.reference != 0)))))),
             min(gap / (.18 + max(0., -v.y) + (select(SLOPE, SLOPE * 1.85, (u.reference != 0))) * length(v.xz)),
                 FAR * .012));
    if (!(u.reference != 0) && i == 1799)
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
var grain = fb(q / (UNIT * .027));
var bumpScale = UNIT * .022;
var b = q / bumpScale + vec2f(p.y / bumpScale * .65, 0.);
var fade = 1. - band(.12, .8, footprint / bumpScale);
    normal = normalize(
        normal +
        fade * .28 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .87 + .20 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));
    albedo *= 1. + .16 * clasts(q, .09, footprint);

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
var sunCol =select(vec3f(2.35, 1.65, 1.02), vec3f(1.55, 1.48, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.20, .30, .48);
var bounce = vec3f(.32, .18, .10) * (.55 - .45 * normal.y);
var illum = skyAmb * (.42 + .58 * normal.y) + bounce + sunCol * nd * vis;
    color = albedo * illum;

var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.68, .60, .54), sky(vec3f(v.x, .035, v.z), sun) * .88, .50);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(900., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.12);}
  return present(color);
}
