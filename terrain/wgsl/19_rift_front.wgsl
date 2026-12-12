// Ported from terrain/lib/19_rift_front.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-19-rift-front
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

const UNIT = 42.0; const FAR = 2600.0; const SLOPE = 4.8; const HAZE = 2400.0;
const EYE = vec3f(-119.0, 58.6800575, -106.0);
const LOOK = vec3f(14.0, 17.7045784, 36.0);
const CLOSE = vec3f(-34.0, 8.8246708, -21.0);
const CLOOK = vec3f(19.0, 23.5076942, 10.0);
const REVERSE = vec3f(-115.0, 72.0, 148.0);
const RLOOK = vec3f(18.0, 22.0, -24.0);

const SUN = vec3f(-0.78, 0.36, -0.51);

fn front(z: f32) -> f32 {
  return 11. * sin(z * .013) + .045 * z + 8. * band(11., 48., z) - 6. * band(122., 151., z);
}

fn blocks(p: vec2f) -> vec3f {
var x = p.x - front(p.y); var k = floor(p.y / 79.);
var gully = 2000.; var fan = 0.; var sed = 0.;
  for (var i: i32 = -2; i <= 2; i = i + 1) {
var id = k + f32(i); var seed = hash(vec2f(id, 8));
var mouth = (id + .13 + .69 * seed) * 79.;
var dx = max(0., -x); var axis = mouth + dx * (seed - .5) * .54;
var dy = p.y - axis; var transverse = abs(dy);
var radius = length(vec2f(dx, dy * 1.13)); var limit = 91. + 62. * seed;
var lobes = 1. - band(2. + .32 * dx, 17. + .89 * dx, transverse);
var fill = sq(max(0., 1. - radius / limit)) * lobes;
var thread = exp(-sq((dy + .17 * dx * sin(seed * 12. + dx * .051)) / (1.4 + .027 * dx)));
var split = abs(abs(dy + .14 * dx * sin(seed * 6. + dx * .046)) - (.10 + .16 * seed) * dx);
var wash = exp(-sq(split / (1.1 + .032 * dx))) * band(3., 24., dx);
    fan = max(fan, (7. + 9. * seed) * fill * (1. - .26 * thread - .26 * wash));
    sed = max(sed, lobes * (1. - band(.67, 1., radius / limit)));
var crease = abs(p.y - mouth - (.27 * sin(seed * 5. + x * .019) + .11) * max(0., x));
    gully = min(gully, crease);
  }
var ramp = band(-7., 118., x) * (116. + 50. * fb(p * .014));
var facet = min(ramp, (.70 + .32 * sin(.038 * p.y)) * max(0., x) + 1.32 * gully);
var notch = exp(-sq(gully / (4. + .20 * max(0., x)))) * band(-3., 75., x) * 48.;
  return vec3f(max(0., facet - notch) + fan * (1. - band(0., 18., x)), sed * (1. - band(-1., 16., x)), gully);
}
fn height(p: vec2f) -> f32 {
var b = blocks(p);
var x = p.x - front(p.y);
var joint = abs(fract(.089 * p.y + .034 * p.x + .012 * b.x + .15 * n(p * .061)) - .5);
var outcrop = band(3., 46., x);
var offset = 7. * band(31., 47., p.y) - 5. * band(123., 145., p.y);
var scree = band(0., 11., x) * (1. - band(23., 53., x)) * band(2., 16., b.z);
  return b.x + scree * (3.1 * n(p * .41) + 1.1) + 1.4 * fb(p * .23) +
         outcrop * (offset + 7.5 * ridge(p * .062) - 2.6 * exp(-13. * joint)) +
         band(220., 540., abs(x)) * 52. * fb(p * .008);
}
fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var b = blocks(p.xz);
var runoff = fb(p.xz * vec2f(.045, .29));
  
var fanGravel = mix(vec3f(.26, .18, .11), vec3f(.52, .37, .22), runoff);
var washSand = vec3f(.62, .48, .33);
var fan = mix(fanGravel, washSand, band(.58, .85, runoff) * .55);

  
var strata = fb(vec2f(p.y * .11 + p.x * .038, p.z * .035));
var rockLight = vec3f(.44, .34, .24);
var rockDark = vec3f(.14, .115, .098);
var bed = mix(rockDark, rockLight, strata);
  
  bed = mix(bed, vec3f(.42, .22, .12), band(.42, .72, fb(vec2f(p.y * .06, p.z * .018))) * .42);

  
var scrub = band(.42, .74, fb(p.xz * .38));
var steppeSoil = mix(vec3f(.28, .22, .14), vec3f(.38, .31, .21), fb(p.xz * .18));
var sage = mix(vec3f(.075, .105, .058), vec3f(.14, .165, .085), fb(p.xz * .95));
var steppe = mix(steppeSoil, sage, scrub * band(.68, .94, N.y));

var mountain = mix(steppe, bed, band(.06, .34, 1. - N.y));
  return mix(mountain, fan, b.y * (.72 + .24 * runoff));
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
var zenith = vec3f(.09, .24, .52);
var horizon = vec3f(.78, .78, .74);
var c = mix(horizon, zenith, pow(sat(y), .50));
  c += vec3f(.48, .31, .14) * pow(s, 6.) * (1. - .55 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.72, 1.40) + vec2f(57., 19.);
var cloud = .68 * fb(q * .76) + .22 * fb(q * 3.1) + .10 * n(q * 11.);
var vapor = band(.48, .72, cloud) * band(.01, .16, y);
var cCol = mix(vec3f(.66, .70, .76), vec3f(1.14, 1.05, .90), band(.46, .68, cloud));
  c = mix(c, cCol, vapor * .84);
  return c + vec3f(.52, .35, .16) * pow(s, 28.) + vec3f(3.0, 2.4, 1.7) * band(.9996, .99995, s);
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
var grade = 0.0; var ceiling = 265.0;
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

var sunCol =select(vec3f(2.20, 1.66, 1.12), vec3f(1.52, 1.48, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.24, .35, .54);
var bounceCol = vec3f(.34, .24, .14);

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
var fogCol = mix(vec3f(.68, .72, .76), sky(vec3f(v.x, .03, v.z), sun) * .90, .55);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.12);}
  return present(color);
}
