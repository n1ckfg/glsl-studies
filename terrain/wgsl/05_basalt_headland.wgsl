// Ported from terrain/lib/05_basalt_headland.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-05-basalt-headland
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
fn ridge(p: vec2f) -> f32 { return 1. - abs(2. * fb(p) - 1.); }

fn basaltCols(p: vec2f) -> vec3f {
  
var b = floor(p);
var a = 8.; var c = 9.; var k = 0.;
  for (var j: i32 = -1; j <= 1; j = j + 1)
    {for (var i: i32 = -1; i <= 1; i = i + 1) {
var id = b + vec2f(f32(i), f32(j));
var h = hash(id);
var hexOff = vec2f(mod1(id.y, 2.) * .45 - .22, 0.);
var v = id + .30 + .40 * vec2f(h, hash(id + 37.)) + hexOff - p;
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

const UNIT = 9.; const FAR = 540.; const SLOPE = 5.0; const HAZE = 760.; const WAVE = 0.85; const WDEPTH = 1.05;
const WATERC = vec3f(.014, .068, .082);
const EYE = vec3f(-22, 6, -22);
const LOOK = vec3f(4, 2.2, 25);
const CLOSE = vec3f(-5, 2, -5);
const CLOOK = vec3f(4, 3, 14);
const REVERSE = vec3f(14, 5, 71);
const RLOOK = vec3f(-4, 1, -6);
const SUN = vec3f(-.82, .38, -.42);

fn coast(p: vec2f) -> f32 {
var head = p.x + 9. * sin(p.y * .026 + .73) + 6. * sin(.15 * p.y) + 8. * sin(.058 * p.y + .8) +
               7.5 * fb(p * .12) - 3.;
var stack = 4.2 - length((p - vec2f(-12, 13)) * vec2f(.85, 1.15));
var reef = 1.6 - length((p - vec2f(-16, 20)) * vec2f(.65, 1.2));
  return max(head, max(stack, reef));
}

fn height(p: vec2f) -> f32 {
var d = coast(p);
var col = basaltCols(p / 1.18);
  
var rawH = -2.3 + band(-7., -2., d) * 1.8 + band(-2., 1.8, d) * 2.2 + band(2., 8., d) * 6.6 +
               band(10., 21., d) * 3.6;
  
var stepH = floor(rawH * 1.35 + col.z * 1.6) / 1.35;
var colH = mix(rawH, stepH, band(-1.5, 10., d) * .48);
var joints = band(.0, .09, col.y);
  
var tc = cells(p / 1.45);
var talusMask = band(-3.5, -.8, d) * (1. - band(.8, 3.8, d));
var talus = talusMask * .42 * band(.04, .22, tc.y) * (.45 + .55 * tc.z);
var turf = 2.2 * band(5.5, 16., d) * fb(p * .12);
  return colH + col.z * .65 - .28 * (1. - joints) + talus + .22 * ridge(p * 1.4) + turf;
}

fn water(p: vec2f) -> f32 {
var swell = .055 * sin(.78 * p.x + .36 * p.y - u.time * 1.2) +
                .028 * sin(1.45 * p.x - .62 * p.y - u.time * 1.8);
  return swell;
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var damp = band(.15, 2.8, p.y + .65 * fb(p.xz));
var fleck = fb(p.xz * 3.2 + p.y * .9);
  
var basalt = mix(vec3f(.028, .034, .042), vec3f(.14, .135, .128), fleck);
var seam = basaltCols(p.xz / 1.18).y;
  basalt *= .68 + .32 * band(.01, .11, seam + px * .25);
  
var lichen = band(2.8, 6.5, p.y) * (1. - band(8.5, 11.5, p.y)) * band(.52, .80, fb(p.xz * .75));
  basalt = mix(basalt, vec3f(.24, .19, .08), lichen * .42 * band(.45, .85, N.y));
var turf = mix(vec3f(.055, .115, .032), vec3f(.145, .195, .052), fleck);
  basalt = mix(basalt, turf, band(7.5, 10.8, p.y) * band(.76, .95, N.y));
  return basalt * mix(.42, 1., damp);
}

fn shore(c: vec3f, q: vec2f, d: f32, phase: f32, vis: f32) -> vec3f {
var wash = (1. - band(.08, 2.4, d)) * (.55 + .45 * sin(phase + 3.2 * fb(q * .8)));
var lace = band(.38, .66, fb(q * 2.4) + wash * .28);
var foam = vec3f(.84, .89, .92) * (.45 + .55 * vis);
  return mix(c, foam, sat(wash * lace * 1.15));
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
  
var zenith = vec3f(.08, .20, .42);
var horizon = mix(vec3f(.64, .74, .80), vec3f(.86, .80, .72), pow(s, 3.));
var c = mix(horizon, zenith, pow(sat(y), .48));
  c += vec3f(.42, .30, .16) * pow(s, 7.) * (1. - .55 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.70, 1.40) + vec2f(20., 9.);
var cloud = .66 * fb(q * .78) + .24 * fb(q * 2.9) + .10 * n(q * 10.);
var vapor = band(.42, .68, cloud) * band(.01, .16, y);
var cDark = mix(vec3f(.38, .46, .54), vec3f(.62, .62, .64), pow(s, 3.));
var cLit = vec3f(1.18, 1.10, .96);
  c = mix(c, mix(cDark, cLit, band(.45, .68, cloud) * (.55 + .45 * pow(s, 2.))), vapor * .90);
  c += vec3f(.58, .42, .20) * pow(s, 28.) + vec3f(2.8, 2.3, 1.7) * band(.99965, .99995, s);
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
    eye.y += max(height(eye.xz), water(eye.xz));
    look.y += max(height(look.xz), water(look.xz));
  }
var f = normalize(look - eye); var right = normalize(cross(select(vec3f(0, 1, 0), vec3f(0, 0, 1), abs(f.y) > .999), f)); var up = cross(f, right);
  eye += u.slide * right;
  let uv = sceneCoord(frag_coord);
var v = normalize(f + .50 * (uv.x * right + uv.y * up));
var sun = normalize(select(select(SUN, vec3f(.84, .17, .38), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));
var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.; var ceiling = 22.;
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
    gap = p.y - max(height(p.xz), water(p.xz));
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
      if (p.y > max(height(p.xz), water(p.xz)))
        {lo = m;}
      else
        {t = m;}
    }
var p = eye + t * v;
var q = p.xz;
var ground = height(q); var level = water(q); var depth = max(0., level - ground);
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
    albedo *= .87 + .20 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));
    albedo *= 1. + .75 * (1. - band(1., 3.7, p.y)) * clasts(q, .28, footprint);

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
var sunCol =select(vec3f(2.25, 1.72, 1.18), vec3f(1.55, 1.50, 1.42), u.light_mode == 1);
var skyAmb = vec3f(.22, .34, .48);
var illum = skyAmb * (.45 + .55 * normal.y) + sunCol * nd * vis;
    color = albedo * illum;

    
var wetBand = 1. - band(.1, 2.9, ground + .6 * fb(q));
var halfV = normalize(sun - v);
    color += sunCol * pow(max(dot(normal, halfV), 0.), 42.) * wetBand * vis * .55;

    if (depth > 0.) {
var w = q / WAVE;
var phase = 1.7 * w.x + .47 * w.y + 2.7 * n(w * .16) + .42 * sin(w.y * .35) - u.time;
var amp = 1. - band(.10, .75, footprint / WAVE);
var wn = normalize(vec3f((.045 * cos(phase) + .042 * (fb(w * 1.9) - .5)) * amp, 1., (.036 * cos(phase) + .035 * (fb(w * 2.4 + 5.) - .5)) * amp));
var refl = reflect(v, wn);
var reflected = sky(refl, sun);
var fres = .03 + .92 * pow(1. - sat(dot(-v, wn)), 5.);
      
var sssWater = vec3f(.04, .22, .20) * pow(sat(dot(v, sun)), 3.) * (.4 + .6 * vis);
var body = mix(albedo * illum * .45, WATERC + sssWater, 1. - exp(-depth / WDEPTH));
      color = mix(body, reflected * (.65 + .35 * vis), fres) +
              sunCol * pow(max(dot(refl, sun), 0.), 320.) * vis * 1.4;
      color = shore(color, q, depth, phase, vis);
      color = mix(albedo * illum * .68, color, band(0., WDEPTH * .10, depth));
    }

    
var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.56, .66, .74), sky(vec3f(v.x, .035, v.z), sun) * .88, .55);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(900., 2200., (u.reference != 0))), sat(depth / WDEPTH), t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.14);}
  return present(color);
}
