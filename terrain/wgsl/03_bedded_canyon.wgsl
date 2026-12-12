// Ported from terrain/lib/03_bedded_canyon.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-03-bedded-canyon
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

const UNIT = 70.; const FAR = 2800.; const SLOPE = 5.0; const HAZE = 3800.;
const EYE = vec3f(-117, 81.78, -168);
const LOOK = vec3f(32, 33.62, 220);
const CLOSE = vec3f(-42, 40.44, -105);
const CLOOK = vec3f(-85, 112.83, -10);
const REVERSE = vec3f(118, 146.96, 367);
const RLOOK = vec3f(-63, 105.39, 35);
const SUN = vec3f(-.80, .44, -.40);

fn trunk(z: f32) -> f32 { return 54. * sin(z * .012) + 23. * sin(z * .025 + .8); }
fn incision(p: vec2f) -> f32 {
var mainD = abs(p.x - trunk(p.y));
var g = abs(p.y - 125. - p.x * .62 - 14. * sin(.075 * p.x));
var side = g * .94 + 18. + .31 * abs(p.x - trunk(p.y));
  return min(mainD, side);
}
fn bed(p: vec2f) -> f32 { return .045 * p.x + 3. * sin(.016 * p.y); }

fn spall(q: vec2f, z: f32) -> f32 {
var a = dot(q, vec2f(.072, .111)) + z * .016;
var b = dot(q, vec2f(-.123, .047)) - z * .022;
var da = abs(fract(a + .13 * sin(.34 * b)) - .5) * 7.5;
var db = abs(fract(b + .09 * sin(.58 * a)) - .5) * 6.9;
var joint = min(da, db);
var broken = band(.32, .64, n(vec2f(a * .35, z * .095)));
  return broken * (1. - band(.04, 1.25, joint));
}

fn height(p: vec2f) -> f32 {
var d = max(0., incision(p) - 13. + 9. * fb(p * .07));
var h = 120. * (1. - exp(-d / 75.));
var z = h - bed(p);
var runnel = n(vec2f(.065 * p.y + .034 * p.x, .017 * z));
var cut = band(.47, .80, runnel);
var horizon = z - 2.4 * cut;
var scarps = 6. * band(14., 18., horizon) + 14. * band(29., 36., horizon) +
                 4. * band(48., 50., horizon) + 10. * band(55., 60., horizon) +
                 18. * band(76., 85., horizon) + 9. * band(98., 102., horizon);
var exposure = band(8., 35., d);
var surface = bed(p) + .53 * z + scarps + .47 * min(z, 4.);
var exposed = exposure * band(1., 6., scarps);
  return surface + .013 * p.y + 1.8 * fb(p * .21) + exposure * (2.8 * ridge(p * .12) - 3.4 * cut) -
         .89 * exposed * spall(p, surface - bed(p));
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var z = p.y - bed(q) - .013 * p.z;
  
var bedWave = fb(vec2f(z * .26, q.x * .018)) + .16 * sin(z * 1.15) + .09 * sin(z * 3.1);
var redRock = vec3f(.28, .078, .036);
var sienna = vec3f(.58, .22, .095);
var ochre = vec3f(.72, .44, .22);
var face = mix(redRock, sienna, band(.15, .65, bedWave));
  face = mix(face, ochre, band(.58, .92, bedWave));

  
var silt = band(33., 35.5, z) * (1. - band(37.5, 41., z)) +
               band(66., 70., z) * (1. - band(74.5, 76.5, z)) +
               band(96., 104., z) * .85;
  face = mix(face, vec3f(.68, .52, .35), sat(.68 * silt));

  
var steep = 1. - band(.55, .85, N.y);
var seep = band(.46, .76, n(vec2f(.065 * q.y + .034 * q.x, .014 * z)));
var varnish = band(.40, .68, fb(vec2f(q.x * .22 + q.y * .15, z * .022)));
  face = mix(face, vec3f(.06, .048, .052), steep * (.16 + .48 * seep) * varnish);

  
var benchSand = mix(vec3f(.52, .33, .19), vec3f(.64, .46, .29), fb(q * .16));
var scrub = band(.56, .78, fb(q * .14 + 3.1)) * band(.76, .95, N.y);
var sage = mix(vec3f(.11, .16, .07), vec3f(.19, .22, .10), fb(q * .8));
var topCol = mix(benchSand, sage, scrub * .68);
  return mix(face, topCol, band(.74, .93, N.y));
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
var zenith = vec3f(.07, .20, .48);
var horizon = mix(vec3f(.72, .74, .78), vec3f(.92, .76, .58), pow(s, 2.5));
var c = mix(horizon, zenith, pow(sat(y), .48));
  c += vec3f(.45, .28, .12) * pow(s, 7.) * (1. - .55 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.68, 1.42) + vec2f(12., 9.);
var cloud = .68 * fb(q * .74) + .22 * fb(q * 2.8) + .10 * n(q * 9.5);
var vapor = band(.50, .72, cloud) * band(.01, .16, y);
var cCol = mix(vec3f(.68, .66, .68), vec3f(1.16, 1.04, .88), band(.50, .70, cloud) * (.55 + .45 * pow(s, 2.)));
  c = mix(c, cCol, vapor * .78);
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
  }
var f = normalize(look - eye); var right = normalize(cross(select(vec3f(0, 1, 0), vec3f(0, 0, 1), abs(f.y) > .999), f)); var up = cross(f, right);
  eye += u.slide * right;
  let uv = sceneCoord(frag_coord);
var v = normalize(f + .50 * (uv.x * right + uv.y * up));
var sun = normalize(select(select(SUN, vec3f(.84, .17, .38), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));
var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = .013; var ceiling = 165.;
var rise = v.y - grade * v.z;
var above = eye.y - grade * eye.z - ceiling;
  if (above > 0.)
    {t =select(FAR + 1., above / -rise, rise < 0.);}
  for (var i: i32 = 0; i < 3200; i = i + 1) {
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

var bevel = (1. - band(.68, .92, normal.y)) * (1. - band(.35, 1.2, footprint));
    if (bevel > .001) {
var z = ground - bed(q) - .013 * q.y;
var cut = spall(q, z); var ce = max(.12, footprint);
var grad = (vec3f(spall(q + vec2f(ce, 0), z), spall(q, z + ce), spall(q + vec2f(0, ce), z)) - cut) / ce;
      normal = normalize(normal + .36 * bevel * (grad - dot(grad, normal) * normal));
      albedo *= 1. - .18 * cut * bevel;
    }
var grain = fb(q / (UNIT * .027));
var bumpScale = UNIT * .025;
var b = q / bumpScale + vec2f(p.y / bumpScale * .65, 0.);
var fade = 1. - band(.12, .8, footprint / bumpScale);
    normal = normalize(
        normal +
        fade * .24 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .87 + .20 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));
    albedo *= 1. + .65 * band(.78, .98, normal.y) * clasts(q, .24, footprint);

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
var sunCol =select(vec3f(2.35, 1.68, 1.06), vec3f(1.55, 1.48, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.18, .28, .48);
    
var canyonDepth = 1. - band(0., 95., ground);
var bounce = vec3f(.42, .16, .065) * (.35 + .65 * canyonDepth) * (.55 - .45 * normal.y);
var illum = skyAmb * (.38 + .62 * normal.y) + bounce + sunCol * nd * vis;
    color = albedo * illum;

    
var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.66, .58, .54), sky(vec3f(v.x, .03, v.z), sun) * .88, .52);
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
