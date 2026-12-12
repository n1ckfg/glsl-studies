// Ported from terrain/lib/07_braided_outwash.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-07-braided-outwash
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

const UNIT = 32.; const FAR = 1350.; const SLOPE = 2.8; const HAZE = 1800.; const WAVE = 1.15; const WDEPTH = 0.48;

const WATERC = vec3f(.14, .34, .37);
const EYE = vec3f(-37, 12, -28);
const LOOK = vec3f(7, 0, 118);
const CLOSE = vec3f(-9, 2, -9);
const CLOOK = vec3f(1, 0, 29);
const REVERSE = vec3f(38, 9, 140);
const RLOOK = vec3f(-5, 0, -29);
const SUN = vec3f(-.76, .34, -.55);

fn braid(p: vec2f) -> f32 {
var z = p.y;
var mid = 9. * sin(z * .042) + 4. * sin(.096 * z);
var d = 1e3;
  for (var i: i32 = -2; i <= 2; i = i + 1) {
var k = f32(i);
var axis = mid + 10. * k + (8. + 2. * k) * sin(.070 * z + k * 2.) + 5. * sin(z * .121 - k * 1.5);
    d = min(d, abs(p.x - axis) / (2.7 + .85 * cos(k + z * .087)));
  }
  return d;
}
fn grade(p: vec2f) -> f32 { return -.012 * p.y; }
fn height(p: vec2f) -> f32 {
var d = braid(p); var bank = abs(p.x - 9. * sin(.042 * p.y));
var bars = .86 * (1. - exp(-d * .85)) + .37 * band(.8, 2.9, d) * fb(p * .55);
var floodplain = fb(p * .024);
  bank += 5. * (floodplain - .5);
var terraces = 1.65 * band(30., 35., bank) + 2.3 * band(45., 49., bank) +
                   band(51., 93., bank) * (12. + 28. * ridge(p * .018));
  return grade(p) - .53 + bars + terraces + .12 * fb(p * 1.2);
}
fn water(p: vec2f) -> f32 { return grade(p); }

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var lift = p.y - grade(p.xz);
var grain = fb(p.xz * 2.8);
  
var darkShingle = vec3f(.085, .090, .096);
var dryGravel = vec3f(.38, .36, .31);
var gravel = mix(darkShingle, dryGravel, grain);
var wet = 1. - band(.02, .48, lift + .10 * (grain - .5));
  
var scrub = band(1.3, 2.9, lift) * band(.34, .62, fb(p.xz * .22));
var scrubCol = mix(vec3f(.09, .125, .048), vec3f(.28, .22, .085), fb(p.xz * .09));
  return mix(gravel * (1. - .62 * wet), scrubCol, scrub);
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
var zenith = vec3f(.08, .21, .46);
var horizon = mix(vec3f(.68, .77, .84), vec3f(.96, .82, .64), pow(s, 2.8));
var c = mix(horizon, zenith, pow(sat(y), .48));
  c += vec3f(.48, .33, .16) * pow(s, 7.) * (1. - .55 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.72, 1.40) + vec2f(28., 9.);
var cloud = .68 * fb(q * .76) + .22 * fb(q * 3.1) + .10 * n(q * 11.);
var vapor = band(.46, .69, cloud) * band(.01, .15, y);
var cDark = mix(vec3f(.44, .52, .60), vec3f(.72, .68, .64), pow(s, 3.));
var cLit = vec3f(1.22, 1.12, .94);
  c = mix(c, mix(cDark, cLit, band(.46, .68, cloud) * (.55 + .45 * pow(s, 2.))), vapor * .90);
  c += vec3f(.60, .42, .20) * pow(s, 28.) + vec3f(3.0, 2.4, 1.7) * band(.99965, .99995, s);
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
var sun = normalize(select(select(SUN, vec3f(.8, .17, .4), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var gradeV = -.012; var ceiling = 46.;
var rise = v.y - gradeV * v.z;
var above = eye.y - gradeV * eye.z - ceiling;
  if (above > 0.)
    {t =select(FAR + 1., above / -rise, rise < 0.);}
  for (var i: i32 = 0; i < 2400; i = i + 1) {
    steps = i;
    if (t > FAR)
      {break;}
var p = eye + t * v;
    if (p.y - gradeV * p.z > ceiling + .01 && rise >= 0.) {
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

var sunCol =select(vec3f(2.25, 1.65, 1.08), vec3f(1.55, 1.50, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.22, .34, .48);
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
    albedo *=
        .88 + .19 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));
    albedo *= 1. + .56 * clasts(q, .18, footprint);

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
var illum = skyAmb * (.45 + .55 * normal.y) + sunCol * nd * vis;
    color = albedo * illum;
    
var wet = 1. - band(.02, .48, ground - level);
var hv = normalize(sun - v);
    color += sunCol * pow(max(dot(normal, hv), 0.), 42.) * wet * vis * .35;

    if (depth > 0.) {
var w = q / WAVE;
var phase = w.x * .6 + 2.1 * w.y + 3.5 * n(w * .14) - u.time * 1.4;
var amp = .24 * (1. - band(.12, .75, footprint / WAVE));
var wn = normalize(vec3f(.036 * cos(phase) + .035 * (n(w * 2.2) - .5), 1., .048 * cos(phase) + .026 * sin(w.y * 3.1 + u.time)) *
                          vec3f(amp, 1., amp));
var refl = reflect(v, wn);
var reflected = sky(refl, sun);
var fres = .035 + .90 * pow(1. - sat(dot(-v, wn)), 5.);
var glacialBody = WATERC * (skyAmb * 1.15 + sunCol * (.35 + .65 * vis) * .65);
      color = mix(mix(color * .62, glacialBody, 1. - exp(-depth / WDEPTH)),
                  reflected * (.65 + .35 * vis), fres) +
              sunCol * pow(max(dot(refl, sun), 0.), 550.) * vis * 1.1;
      color = mix(albedo * illum * .70, color, band(0., WDEPTH * .10, depth));
    }
var haze = 1. - exp(-t / HAZE);
    color = mix(color, sky(vec3f(v.x, .035, v.z), sun) * .88, haze);
    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(900., 2200., (u.reference != 0))), sat(depth / WDEPTH), t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}
  if (u.debug_mode == 0)
    {color = aces(color * 1.06);}
  return present(color);
}
