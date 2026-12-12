// Ported from terrain/lib/20_avalanche_runout.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-20-avalanche-runout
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

const UNIT = 30.0; const FAR = 1500.0; const SLOPE = 4.9; const HAZE = 1550.0;
const EYE = vec3f(-162.0, 135.9224243, -223.0);
const LOOK = vec3f(0.0, 39.2449646, 24.0);
const CLOSE = vec3f(20.0, 19.4010239, -119.0);
const CLOOK = vec3f(0.0, 26.6856632, -68.0);
const REVERSE = vec3f(42.0, 137.9784393, 137.0);
const RLOOK = vec3f(-14.0, 22.3183231, -100.0);

const SUN = vec3f(0.74, 0.48, -0.47);

fn axis(z: f32) -> f32 { return 12. * sin(.017 * z) + .095 * z; }
fn mass(p: vec2f) -> f32 {
var z = p.y; var x = p.x - axis(z);
var w = mix(43., 20., band(-105., 70., z)) * (.93 + .16 * sin(.036 * z));
var offset = x + 4. * sin(z * .065);
var banks = 1. + .24 * sin(z * .051 + sign(offset) * 1.7) + .13 * cos(z * .093 + .033 * x);
var spread = 1. - band(.38, 1.25, abs(offset) / (w * banks));
var toe = -173. + .014 * sq(x) + 16. * (n(p * .034) - .5);
  return spread * band(toe, toe + 27., z) * (1. - band(71., 110., z));
}
fn scar(p: vec2f) -> f32 {
var a = (p - vec2f(axis(109.), 116.)) / vec2f(53., 69.);
var failure = length(a) + .15 * (fb(p * .052) - .5) + .07 * sin(.14 * p.x + .065 * p.y);
  return (1. - band(.62, 1.07, failure)) * band(29., 86., p.y);
}
fn substrate(p: vec2f) -> f32 {
var steep = band(15., 181., p.y);
var bed = (133. + 34. * fb(p * .012)) * steep + 26. * band(43., 116., abs(p.x - axis(p.y)));
var wall = scar(p);
var ledges = steep * (5. * ridge(p * .070) + 2.8 * fb(vec2f(.16 * p.x, .04 * p.y)));
  return 4. + bed + ledges + 11. * fb(p * .024) - 38. * wall;
}
fn clast(q: vec2f) -> f32 {
var i = floor(q);
var seed = hash(i);
var d = fract(q) - (.39 + .22 * vec2f(seed, hash(i + 9.)));
var v = (select(d.yx, R * d, seed > .50));
var roof = min(.71 - .44 * v.x + .23 * v.y, 1. - max(abs(v.x) * 3.7, abs(v.y) * 3.1));
var edge = min(fract(q), 1. - fract(q));
  return band(0., .045, min(edge.x, edge.y)) * max(0., min(roof, 1.1 - abs(v.x + v.y) * 3.7)) *
         (seed * .76 + .24);
}
fn height(p: vec2f) -> f32 {
var m = mass(p);
var h = substrate(p);
  if (m > .0) {
var travel = band(-153., 67., p.y);
var flow = vec2f(p.x - axis(p.y), p.y);
var hummock = fb(flow * vec2f(.073, .039));
var quarry = n(flow * .044);
var coarse = clast(R * p / 8.1);
var slabs = (1.2 + 4.8 * travel) * coarse * band(.22, .67, quarry) +
                  (.74 + 1.3 * travel) * clast(p / 3.65) +
                  (.66 - .34 * travel) * clast(R * p / 1.3);
    h += m * (3. + 12.8 * sq(hummock) + slabs * (.62 + 1.40 * travel) + 1.3 * fb(p * .18));
  }
  return h + 1.35 * ridge(p * .15);
}
fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var m = mass(q); var fresh = scar(q);
var slab = clast(R * q / 8.1) * band(.22, .67, n(vec2f(q.x - axis(q.y), q.y) * .044));
  
var rockBed = fb(vec2f(p.y * .14 + p.x * .038, p.z * .062));
var weatheredRock = mix(vec3f(.14, .145, .155), vec3f(.34, .33, .31), rockBed);
var freshRock = mix(vec3f(.38, .35, .30), vec3f(.62, .57, .48), rockBed);
var parent = mix(weatheredRock, freshRock, sat(fresh * 1.15));

  
var matrix = mix(vec3f(.24, .21, .17), vec3f(.44, .39, .32), fb(q * .55));
var debris = mix(matrix, freshRock * .92, band(.05, .26, slab));

  
var krumm = band(.48, .78, fb(q * .12 + 4.2)) * band(.55, .88, N.y) * (1. - band(95., 145., p.y));
var meadow = mix(vec3f(.075, .135, .048), vec3f(.22, .25, .095), fb(q * .18));
var pine = vec3f(.028, .062, .028);
var slope = mix(meadow, pine, krumm * .75);

var col = mix(mix(slope, parent, sat(.95 * fresh + band(.12, .38, 1. - N.y))), debris, m);
  
var snow = band(118., 158., p.y) * band(.52, .82, N.y) * band(.32, .65, fb(q * .06 + 2.));
  col = mix(col, vec3f(.86, .90, .95), snow * (1. - .8 * m));
  return col;
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
var zenith = vec3f(.08, .23, .52);
var horizon = vec3f(.72, .80, .86);
var c = mix(horizon, zenith, pow(sat(y), .50));
  c += vec3f(.42, .29, .14) * pow(s, 7.) * (1. - .55 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.72, 1.40) + vec2f(60., 20.);
var cloud = .68 * fb(q * .76) + .22 * fb(q * 3.1) + .10 * n(q * 11.);
var vapor = band(.46, .70, cloud) * band(.01, .16, y);
var cCol = mix(vec3f(.64, .70, .78), vec3f(1.12, 1.06, .96), band(.46, .68, cloud));
  c = mix(c, cCol, vapor * .86);
  return c + vec3f(.48, .33, .16) * pow(s, 28.) + vec3f(2.9, 2.3, 1.65) * band(.9996, .99995, s);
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

var sunCol =select(vec3f(2.15, 1.72, 1.24), vec3f(1.52, 1.48, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.24, .36, .56);
var bounceCol = vec3f(.28, .24, .18);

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
var illum = skyAmb * (.45 + .55 * normal.y) +
                 bounceCol * (.55 - .45 * normal.y) * (.55 + .45 * vis) + sunCol * nd * vis;
    color = albedo * illum;

var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.62, .70, .80), sky(vec3f(v.x, .03, v.z), sun) * .90, .55);
    color = mix(color, fogCol, haze);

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
