// Ported from terrain/lib/15_evaporite_salar.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-15-evaporite-salar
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

fn cells(p: vec2f) -> vec3f {
var b = floor(p); var f = fract(p);
var a = 8.; var c = 9.; var k = 0.;
  for (var j: i32 = 0; j <= 1; j = j + 1)
    {for (var i: i32 = 0; i <= 1; i = i + 1) {
var o = vec2f(f32(i), f32(j)) - step(f, vec2f(.5));
var id = b + o;
var h = hash(id);
var v = o + .14 + .72 * vec2f(h, hash(id + 37.)) - f;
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

const UNIT = 7.0; const FAR = 3700.0; const SLOPE = 2.8; const HAZE = 4400.0;
const EYE = vec3f(12.0, 2.9248579, 27.0);
const LOOK = vec3f(-8.0, 0.0180000, -17.0);
const CLOSE = vec3f(-6.0, 1.1180000, -8.0);
const CLOOK = vec3f(0.0, 0.0180000, -2.0);
const REVERSE = vec3f(-9.0, 3.2179999, -17.0);
const RLOOK = vec3f(6.0, 0.1485127, 29.0);

const SUN = vec3f(-0.74, 0.28, -0.61);

fn margin(p: vec2f) -> f32 { return band(260., 740., length(p * vec2f(.75, 1.))); }
fn seam(p: vec2f) -> f32 {
var k = R * (p + vec2f(2.6 * sin(.15 * p.x), 2.1 * sin(.13 * p.y))) / 2.7 +
           .14 * vec2f(n(p * .87), n(p * .72 + 7.));
  return cells(k).y;
}
fn pan(p: vec2f) -> f32 { return .21 * n(p * .038) + .12 * fb(p * .106) - .133; }
fn mountains(p: vec2f) -> f32 {
  return 14. + 175. * sq(fb(p * .0048)) + 28. * ridge(p * .016) + 9. * ridge(p * .042);
}

fn height(p: vec2f) -> f32 {
var m = margin(p); var base = pan(p);
  if (m > .999)
    {return base + mountains(p);}
var seamDist = seam(p);
var saltRidge = (.055 + .078 * band(-.01, .085, base)) * exp(-seamDist * 13.5) * (.25 + .85 * n(p * .45));
  return base + saltRidge + .018 * fb(p * 4.2) + m * mountains(p);
}

fn mountainColor(p: vec3f, N: vec3f) -> vec3f {
var dust = fb(p.xz * .018);
var rock = mix(vec3f(.24, .145, .115), vec3f(.46, .31, .21), dust);
var snow = band(82., 138., p.y + 18. * (fb(p.xz * .015) - .5)) * band(.55, .82, N.y);
  return mix(rock, vec3f(.90, .92, .96), snow);
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var m = margin(p.xz);
  if (m > .55)
    {return mountainColor(p, N);}
var join = exp(-seam(p.xz) * 12.);
var dry = band(.006, .090, p.y);
var dust = fb(p.xz * .42);
  
var wetCrust = vec3f(.44, .35, .28);
var drySalt = vec3f(.88, .86, .80);
var salt = mix(wetCrust, drySalt, .28 + .68 * dry);
  salt = mix(salt, vec3f(.98, .96, .91), join * .78);
var rim = mountainColor(p, N);
  return mix(salt * (.92 + .12 * dust), rim, band(.03, .42, m));
}

fn water(p: vec2f) -> f32 { return .018; }

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.045, .17, .48);
var horizon = vec3f(.78, .74, .70);
var c = mix(horizon, zenith, pow(sat(y), .44));
  c += vec3f(.65, .36, .16) * pow(s, 7.) * (1. - .55 * sat(y));
var q = v.xz / (y + .06);
  q = R * q * vec2f(.72, 1.38) + vec2f(45., 15.);
var cloud = .64 * fb(q * .74) + .26 * fb(q * 2.8) + .10 * n(q * 11.);
var vapor = band(.46, .70, cloud) * band(.01, .18, y);
var cDark = mix(vec3f(.48, .54, .66), vec3f(.84, .62, .48), pow(s, 2.2));
var cLit = vec3f(1.24, 1.04, .84);
  c = mix(c, mix(cDark, cLit, band(.45, .68, cloud) * (.52 + .48 * s)), vapor * .90);
  c += vec3f(.72, .44, .20) * pow(s, 28.) + vec3f(3.4, 2.6, 1.8) * band(.9997, .99996, s);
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
var sun = normalize(select(select(SUN, vec3f(.84, .18, .42), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.0; var ceiling = 210.0;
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
    gap = p.y - max(height(p.xz), water(p.xz));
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

var sunCol =select(vec3f(2.35, 1.58, .98), vec3f(1.62, 1.56, 1.44), u.light_mode == 1);
var skyAmb = vec3f(.22, .34, .56);
var bounceCol = vec3f(.32, .27, .21);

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

var grain = fb(q / (UNIT * .026));
var bumpScale = UNIT * .024;
var b = q / bumpScale + vec2f(p.y / bumpScale * .65, 0.);
var fade = 1. - band(.12, .8, footprint / bumpScale);
    normal = normalize(
        normal +
        fade * .24 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .88 + .18 * grain + .10 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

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
var illum = skyAmb * (.46 + .54 * normal.y) + bounceCol * (.45 + .55 * (1. - normal.y)) * .45 +
                 sunCol * nd * vis;
    color = albedo * illum;

    
var dryMask = band(.03, .08, ground) * (1. - band(.02, .25, margin(q)));
var halfV = normalize(sun - v);
var crystal = pow(max(dot(normal, halfV), 0.), 42.) * vis * dryMask * .25;
    color += sunCol * crystal;

    
var projected = footprint / max(.055, abs(v.y));
var cov = band(.25, 3., projected) * (1. - band(.10, .24, ground));
var meanBed = mix(ground, pan(q) + .018, cov);
var wet = 1. - band(.018 - .028 * cov, .082 + .032 * cov, meanBed);
    if (wet > 0.) {
var rough = mix(.09, .005, wet);
var wn = normalize(mix(normal, vec3f(0, 1, 0), max(cov, band(0., .026, depth))) +
                          (1. - cov) * vec3f(rough * (n(q * 2.2) - .5), 0, rough * (n(q * 1.6 + 4.) - .5)));
var ref_ = reflect(v, wn);
var env = sky(ref_, sun);
var rt = 4.;
      for (var i: i32 = 0; i < 40; i = i + 1) {
var a = p + ref_ * rt;
var mh = margin(a.xz) * mountains(a.xz);
        if (rt > 20. && a.y < mh) {
var me = 4.5;
var mhx = margin(a.xz + vec2f(me, 0)) * mountains(a.xz + vec2f(me, 0)) -
                      margin(a.xz - vec2f(me, 0)) * mountains(a.xz - vec2f(me, 0));
var mhz = margin(a.xz + vec2f(0, me)) * mountains(a.xz + vec2f(0, me)) -
                      margin(a.xz - vec2f(0, me)) * mountains(a.xz - vec2f(0, me));
var mN = normalize(vec3f(-mhx, 2. * me, -mhz));
var mAlb = mountainColor(vec3f(a.x, mh, a.z), mN);
var mCol = mAlb * (skyAmb * (.5 + .5 * mN.y) + sunCol * max(dot(mN, sun), 0.));
          env = mix(mCol, sky(vec3f(ref_.x, .03, ref_.z), sun) * .88, 1. - exp(-rt / HAZE));
          break;
        }
        rt = rt * 1.18 + .8;
        if (rt > FAR)
          {break;}
      }
var fres = .04 + .90 * pow(1. - sat(dot(-v, wn)), 4.);
var brineBed = albedo * .52 * (skyAmb * .6 + sunCol * max(.1, sun.y) * .55);
      color = mix(color,
                  mix(brineBed, env, fres) +
                      sunCol * pow(max(0., dot(ref_, sun)), mix(80., 760., wet)) * .65,
                  wet);
    }

var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.64, .62, .64), sky(vec3f(v.x, .03, v.z), sun) * .88, .72);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), sat(depth), t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.12);}
  return present(color);
}
