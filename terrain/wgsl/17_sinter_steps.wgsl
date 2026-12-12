// Ported from terrain/lib/17_sinter_steps.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-17-sinter-steps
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

const UNIT = 4.0; const FAR = 185.0; const SLOPE = 3.8; const HAZE = 320.0;
const EYE = vec3f(-7.0, 2.9720001, -12.0);
const LOOK = vec3f(1.0, 0.8620000, 3.0);
const CLOSE = vec3f(-2.6, 0.1220000, -3.4);
const CLOOK = vec3f(1.0, 0.7620000, 2.4);
const REVERSE = vec3f(8.0, 5.6219997, 18.0);
const RLOOK = vec3f(0.0, -1.3484486, -10.0);

const SUN = vec3f(-0.70, 0.48, -0.53);

fn station(p: vec2f) -> f32 {
  return p.y / 5.2 + .29 * sin(p.y * .25) + .13 * sin(.41 * p.y) +
         .49 * sin(.33 * p.x + .19 * p.y) + .26 * sin(.71 * p.x - .15 * p.y) +
         .44 * (fb(p * .24) - .5);
}
fn corridor(p: vec2f) -> f32 { return abs(p.x - 2.8 * sin(.13 * p.y)) - (7.9 + 2.7 * sin(.17 * p.y)); }
fn spill(p: vec2f, id: f32) -> f32 {
var outlet = 2.8 * sin(.13 * p.y) + 4.8 * sin(1.78 * id + .8);
  return exp(-sq((p.x - outlet) / 1.15));
}
fn stage(k: f32) -> f32 { return .53 * k + .19 * sin(1.91 * k) + .085 * sin(.72 * k); }

fn height(p: vec2f) -> f32 {
var s = station(p); var k = floor(s); var f = fract(s);
var foot = stage(k) - .24 + (stage(k + 1.) - stage(k)) * band(.74, .995, f);
var notch = spill(p, floor(s + .5));
var lip = (.31 + .12 * n(p * .57) - .18 * notch) *
              exp(-sq(min(f, 1. - f) / (.074 + .044 * n(p * .37))));
  
var scallop = .052 * ridge(p * vec2f(3.4, 1.25));
var bank = band(-1., 3.9, corridor(p));
var pool = foot + lip + scallop + .042 * fb(p * 1.1);
var nativeHill = p.y * .102 + 2.4 + 2. * fb(p * .23) + band(14., 57., corridor(p)) * 5. * fb(p * .081);
var outside = max(bank, band(47., 68., abs(p.y)));
  return mix(pool, nativeHill, outside);
}
fn water(p: vec2f) -> f32 {
var s = station(p); var k = floor(s); var f = fract(s);
var gate = spill(p, k + 1.); var u = band(.76, 1., f);
  return mix(stage(k), stage(k + 1.), u) + .032 - .26 * (1. - gate) * sin(3.14159 * u);
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var s = station(p.xz); var edge = abs(fract(s + .5) - .5);
var wet = band(.12, .34, edge);
var runoff = spill(p.xz, floor(s + .5));
var fluting = ridge(p.xz * vec2f(3.4, 1.25));
  
var ivory = mix(vec3f(.64, .58, .48), vec3f(.90, .87, .79), fluting);
  
var matMask = wet * band(.28, .66, fb(p.xz * .78)) + runoff * (.28 + .52 * fluting);
var thermoRust = mix(vec3f(.42, .16, .042), vec3f(.72, .38, .10), fluting);
var thermoGold = mix(vec3f(.58, .40, .14), vec3f(.78, .62, .24), fb(p.xz * 2.1));
var bioMat = mix(thermoGold, thermoRust, band(.35, .75, runoff + .35 * fb(p.xz * 1.4)));
var mineral = mix(ivory, bioMat, sat(matMask * .92));
  
var hillRock = vec3f(.20, .16, .12) * (.65 + .65 * fb(p.xz * .65));
var hillScrub = vec3f(.16, .18, .09) * (.75 + .5 * fb(p.xz * 1.4));
var hill = mix(hillRock, hillScrub, band(.38, .72, fb(p.xz * .45 + 3.)) * band(.55, .90, N.y));
  return mix(mineral * .90, hill, band(.4, 3.8, corridor(p.xz)));
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
var zenith = vec3f(.09, .26, .56);
var horizon = vec3f(.74, .82, .88);
var c = mix(horizon, zenith, pow(sat(y), .50));
  c += vec3f(.40, .28, .14) * pow(s, 7.) * (1. - .5 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.70, 1.38) + vec2f(51., 17.);
var cloud = .68 * fb(q * .78) + .22 * fb(q * 3.1) + .10 * n(q * 11.);
var vapor = band(.46, .70, cloud) * band(.01, .16, y);
var cCol = mix(vec3f(.64, .70, .78), vec3f(1.12, 1.06, .96), band(.46, .68, cloud));
  c = mix(c, cCol, vapor * .86);
  return c + vec3f(.48, .34, .16) * pow(s, 26.) + vec3f(2.8, 2.3, 1.65) * band(.9996, .99995, s);
}

fn geothermalSteam(eye: vec3f, v: vec3f, maxT: f32, sun: vec3f) -> vec3f {
var endT = min(maxT, 48.);
  if (endT < 2.5)
    {return vec3f(0);}
var hg = .35 + 1.25 * pow(max(dot(v, sun), 0.), 4.);
var steamCol = vec3f(.78, .84, .88) * .35 + vec3f(1.15, 1.02, .85) * .32 * hg;
var acc = vec3f(0);
var trans = 1.;
let N = 7;
var dt = (endT - 2.0) / f32(N);
  for (var i: i32 = 0; i < N; i = i + 1) {
var s = 2.0 + (f32(i) + .5) * dt;
var p = eye + v * s;
var inCorr = 1. - band(-1., 4., corridor(p.xz));
    if (inCorr > .01) {
var gApprox = p.z * .102;
var above = p.y - gApprox;
      if (above > -.6 && above < 5.5) {
var wisp = fb(p.xz * .36 + vec2f(.15 * u.time, -p.y * .45));
var dens = inCorr * band(.48, .80, wisp) * exp(-max(0., above) * .65) *
                     band(3., 12., s) * .042;
var ext = exp(-dens * dt);
        acc += trans * steamCol * (1. - ext);
        trans *= ext;
      }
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
  }
var f = normalize(look - eye); var right = normalize(cross(select(vec3f(0, 1, 0), vec3f(0, 0, 1), abs(f.y) > .999), f)); var up = cross(f, right);
  eye += u.slide * right;
  let uv = sceneCoord(frag_coord);
var v = normalize(f + .50 * (uv.x * right + uv.y * up));
var sun = normalize(select(select(SUN, vec3f(.82, .18, .42), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.10192307692307692; var ceiling = 32.0;
var rise = v.y - grade * v.z;
var above = eye.y - grade * eye.z - ceiling;
  if (above > 0.)
    {t =select(FAR + 1., above / -rise, rise < 0.);}
  for (var i: i32 = 0; i < 3800; i = i + 1) {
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

var sunCol =select(vec3f(2.10, 1.72, 1.24), vec3f(1.50, 1.46, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.26, .38, .54);
var bounceCol = vec3f(.36, .30, .20);

var color = sky(v, sun);
var hitT = FAR;
  if (hit) {
    for (var i: i32 = 0; i < 7; i = i + 1) {
var m = (t + lo) * .5;
var p = eye + m * v;
      if (p.y > max(height(p.xz), water(p.xz)))
        {lo = m;}
      else
        {t = m;}
    }
    hitT = t;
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
    albedo *= .88 + .19 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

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
var illum = skyAmb * (.48 + .52 * normal.y) + bounceCol * (.5 - .5 * normal.y) + sunCol * nd * vis;
    color = albedo * illum;

    
var s = station(q);
var run = spill(q, floor(s + .5));
var wetRim = band(-.06, .02, level - ground) * (1. - band(.4, 3.5, corridor(q)));
var halfV = normalize(sun - v);
    color += sunCol * pow(max(dot(normal, halfV), 0.), 48.) * sat(wetRim + run * .6) * vis * .42;

    if (depth > 0.) {
var detail = 1. - band(.05, .4, footprint);
var wn = normalize(
          vec3f(.012 * sin(q.x * 4.2 + q.y * 3.1 - u.time), 1., .018 * run * sin(q.y * 6.5 - u.time)) *
          vec3f(detail, 1, detail));
var path = depth / max(.65, -refract(v, wn, 1. / 1.333).y);
      
var trans = exp(-path * vec3f(1.85, .62, .48));
var milkyScatter = vec3f(.075, .44, .46) * (skyAmb * 1.1 + sunCol * (.32 + .68 * vis) * .45);
      
var caust = (.75 + .45 * ridge(q * 3.2 + vec2f(.15 * u.time, -.1 * u.time))) * vis;
var pool = albedo * illum * mix(1., caust, .32 * detail) * trans + milkyScatter * (1. - trans);
var reflDir = reflect(v, wn);
var fres = .028 + .88 * pow(1. - sat(dot(-v, wn)), 5.);
var glint = pow(max(dot(reflDir, sun), 0.), 180.) * vis * 1.8;
      color = mix(pool, sky(reflDir, sun), fres) + sunCol * glint * .32;
      color = mix(albedo * illum * .80, color, band(0., .045, depth));
    }

var haze = 1. - exp(-t / HAZE);
    color = mix(color, sky(vec3f(v.x, .03, v.z), sun) * .88, haze);
    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 3800., (u.reference != 0))), sat(depth), t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0) {
    color += geothermalSteam(eye, v, hitT, sun);
    color = aces(color * 1.04);
  }
  return present(color);
}
