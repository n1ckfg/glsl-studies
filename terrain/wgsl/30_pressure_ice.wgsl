// Ported from terrain/lib/30_pressure_ice.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-30-pressure-ice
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
fn hash2(p: vec2f) -> vec2f {
var a = fract(vec3f(p.xyx) * vec3f(.1031, .1030, .0973));
  a += dot(a, a.yzx + 33.33);
  return fract((a.xx + a.yz) * a.zy);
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

const UNIT = 3.0; const FAR = 850.0; const SLOPE = 4.9; const HAZE = 960.0;
const EYE = vec3f(17.5, 2.35, -14.5);
const LOOK = vec3f(1.0, 1.0, 12.0);
const CLOSE = vec3f(10.4, 1.3, -5.0);
const CLOOK = vec3f(2.0, 0.8, 7.0);
const REVERSE = vec3f(22.0, 4.0, 37.0);
const RLOOK = vec3f(-2.0, 0.8, -2.0);

const SUN = vec3f(-0.74, 0.22, -0.63);

fn line(z: f32) -> f32 { return .23 * z + 3.7 * sin(.14 * z) + 6. * sin(.042 * z); }
fn lead(p: vec2f) -> f32 {
var jagged = .42 * (fb3(p * .34) - .5);
  return abs(p.x - line(p.y) - 10.2 - 1.1 * sin(.38 * p.y)) -
         (1.15 + 1.85 * n(vec2f(p.y * .082, 3.))) + jagged;
}

fn rubble(p: vec2f) -> f32 {
var a = R * p / 2.4;
var id = floor(a);
var k = hash(id);
var uv = fract(a); var d = uv - (.39 + .22 * vec2f(k, hash(id + 7.)));
var az = k * 6.283;
var axis = vec2f(cos(az), sin(az)); var v = vec2f(dot(axis, d), dot(vec2f(-axis.y, axis.x), d));
var edge = max(abs(v.x) - (.21 + .15 * k),
                   max(abs(v.y) - (.14 + .10 * hash(id + 5.)), v.x * .63 + v.y - .24));
var top = .36 + .54 * k + v.x * (k - .26) * 2.5;
var skirt = 1. - band(-.042, .034, edge);
  return max(0., top) * skirt * band(0., .065, min(min(uv.x, uv.y), 1. - max(uv.x, uv.y)));
}

fn snow(p: vec2f) -> f32 { return fb(p * vec2f(.24, .062)); }

fn height(p: vec2f) -> f32 {
var dx = p.x - line(p.y);
var ridgeMask = exp(-sq(dx / (2.4 + 5.2 * n(p * .092))));
var floe = band(-.26, .18, lead(p));
  ridgeMask *= .44 + .56 * band(.18, .70, n(p * .077));
  
var sastrugi = .36 * snow(p) + .14 * sq(band(.38, .75, n(p * vec2f(.38, .12))));
  return floe * (.30 + sastrugi +
                 ridgeMask *
                     (.32 + 1.18 * rubble(p) + .72 * rubble(R * p * 1.73 + 3.) + 1.15 * n(p * .28)));
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var aperture = lead(q);
var ridgeMask = exp(-sq((q.x - line(q.y)) / 5.5));
  
var bare = band(.11, .50, 1. - N.y) * ridgeMask + .52 * (1. - band(.08, 1.15, aperture));
var deepIce = vec3f(.08, .32, .44);
var paleIce = vec3f(.42, .72, .80);
var block = mix(deepIce, paleIce, fb3(q * 1.1));
var snowCol = mix(vec3f(.82, .88, .94), vec3f(.94, .96, .99), snow(q));
  return mix(snowCol, block, sat(bare));
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.08, .16, .30);
var horizon = mix(vec3f(.68, .74, .80), vec3f(.96, .74, .58), pow(s, 2.2));
var c = mix(horizon, zenith, pow(sat(y), .45));
  c += vec3f(.58, .30, .14) * pow(s, 7.) * (1. - .55 * sat(y));

  
var q = v.xz / (y + .055);
  q = R * q * vec2f(.72, 1.48) + vec2f(60., 2.);
var cloud = .64 * fb(q * .64) + .24 * fb(q * 2.6 + 2.) + .12 * n(q * 9.5);
var vapor = band(.38, .62, cloud) * band(.008, .16, y);
var cDark = vec3f(.34, .42, .52);
var cWarm = mix(vec3f(.82, .84, .88), vec3f(1.22, .88, .64), pow(s, 1.5));
  c = mix(c, mix(cDark, cWarm, band(.42, .64, cloud)), vapor * .88);
  c += vec3f(.65, .36, .16) * pow(s, 26.) + vec3f(3.0, 2.2, 1.4) * band(.9996, .99995, s);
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
var sun = normalize(select(select(SUN, vec3f(.82, .16, .42), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.0; var ceiling = 46.0;
var rise = v.y - grade * v.z;
var above = eye.y - grade * eye.z - ceiling;
  if (above > 0.)
    {t =select(FAR + 1., above / -rise, rise < 0.);}
  for (var i: i32 = 0; i < 4400; i = i + 1) {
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

var sunCol =select(vec3f(1.98, 1.38, .92), vec3f(1.45, 1.44, 1.40), u.light_mode == 1);
var skyAmb = vec3f(.18, .28, .44);
var bounceCol = vec3f(.14, .22, .30);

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
        fade * .22 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .89 + .18 * grain + .09 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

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
var illum = skyAmb * (.44 + .56 * normal.y) + bounceCol * (.5 - .5 * normal.y) + sunCol * nd * vis;
    color = albedo * illum;

    
var iceMask = band(.20, .55, albedo.b - albedo.r);
var backLit = pow(sat(dot(v, sun) * .6 + .4), 2.2);
    color += vec3f(.06, .34, .46) * iceMask * (.25 + .75 * backLit) * (.35 + .65 * vis);
var halfV = normalize(sun - v);
var spec = pow(max(dot(normal, halfV), 0.), mix(28., 90., iceMask)) * vis * (.22 + .55 * iceMask);
    color += sunCol * spec;

    
var lDist = lead(q);
var sea = 1. - band(-.28, -.16, lDist);
    if (sea > 0.) {
var rip = vec2f(fb3(q * vec2f(1.4, 2.2)) - .5, fb3(q * vec2f(2.1, 1.3) + 7.) - .5);
var wn = normalize(vec3f(.028 * rip.x, 1., .028 * rip.y));
var refl = sky(reflect(v, wn), sun);
var fres = .04 + .72 * pow(1. - sat(dot(-v, wn)), 4.5);
var brash = band(-.42, -.18, lDist) * band(.42, .72, fb(q * 2.8));
var water = mix(vec3f(.009, .024, .038), refl, fres);
      water = mix(water, vec3f(.48, .58, .66) * (skyAmb + sunCol * .45 * vis), brash * .72);
      color = mix(color, water, sea);
    }

    
var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.58, .66, .74), sky(vec3f(v.x, .025, v.z), sun) * .90, .65);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 4400., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.04);}
  return present(color);
}
