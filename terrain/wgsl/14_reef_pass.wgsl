// Ported from terrain/lib/14_reef_pass.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-14-reef-pass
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

const UNIT = 29.0; const FAR = 2400.0; const SLOPE = 1.9; const HAZE = 5800.0;
const EYE = vec3f(363.0, 279.0000000, -385.0);
const LOOK = vec3f(0.0, 0.0000000, -3.0);
const CLOSE = vec3f(91.0, 5.2650390, -200.0);
const CLOOK = vec3f(27.0, 0.0000000, -96.0);
const REVERSE = vec3f(-355.0, 178.0000000, 370.0);
const RLOOK = vec3f(30.0, 0.0000000, 0.0);
const SUN = vec3f(-0.46, 0.80, -0.36);

fn reefRadius(p: vec2f) -> f32 {
var a = p * vec2f(.79, 1.);
var d = a / max(.01, length(a));
  return length(a) - 228. - 23. * sin(3.4 * d.x + 2. * d.y) - 21. * n(d * 5.8) - 4. * n(d * 15.);
}
fn pass_(p: vec2f) -> f32 {
  return min(length((p - vec2f(-291, 20)) / vec2f(67, 42)),
             length((p - vec2f(80, 232)) / vec2f(49, 78)));
}
fn cay(p: vec2f) -> f32 {
var r = reefRadius(p);
var arc = length((p - vec2f(118, -218)) / vec2f(90, 44));
  return exp(-sq((r + 5.) / 15.)) * exp(-arc * arc);
}

fn height(p: vec2f) -> f32 {
var r = reefRadius(p); var passes = 1. - band(.35, 1.17, pass_(p));
var f = fb(p * .022);
  
var bommie = band(.58, .82, fb(p * .055)) * band(-160., -45., r) * (1. - band(-35., 0., r));
var lagoon = -3.2 - 12.5 * (1. - band(-165., -30., r)) - 5.5 * f + 6.5 * band(.44, .68, f) +
                 3.8 * bommie;
var shelf = mix(lagoon, -.62, band(-68., -12., r + 18. * (f - .5)));
  
var dir = p / max(1., length(p));
var spur = .65 * sin(atan2(dir.y, dir.x) * 68. + 2. * n(p * .04)) * band(2., 28., r) *
               (1. - band(32., 58., r));
  shelf -= 28. * band(10., 62., r) - spur;

var coral = band(-80., -13., r) * (1. - band(6., 38., r));
var head = band(.46, .71, fb(p * .25)) * (.38 + .62 * band(.30, .68, f));
var scours = exp(-sq((p.y - 20. - .13 * (p.x + 291.) - 8. * sin(.032 * p.x)) / 12.)) *
                 band(-60., -8., -p.x);
  shelf -= coral * 2.8 * band(.44, .68, n(p * .024));
  
var cayH = cay(p);
var cayCrown = 4.2 * cayH + 1.1 * band(.48, .85, cayH) * (.45 + .55 * fb(p * .35));
  return shelf + coral * (.64 * head + .24 * ridge(p * .69)) + cayCrown -
         passes * (8.8 + 2.4 * f) - 3.0 * scours * (1. - band(28., 65., r));
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var r = reefRadius(p.xz);
var cayH = cay(p.xz);
var growth = band(-78., -40., r) * (1. - band(16., 36., r)) * (1. - band(.08, .44, cayH));
var head = band(.42, .65, fb(p.xz * .26));
var ripple = sin(p.x * .91 + p.z * 1.7 + 3. * n(p.xz * .15)) * (1. - band(.1, .85, px));
  
var sand = vec3f(.86, .80, .64) * (.88 + .14 * fb(p.xz * .8) + .04 * ripple);
  
var reef = mix(vec3f(.14, .16, .085), vec3f(.44, .31, .16), fb(p.xz * .65));
var base = mix(sand, reef,
                  growth * band(.35, 1.1, pass_(p.xz)) *
                      mix(.18 + .50 * head, .82 + .18 * head, band(.36, .62, n(p.xz * .026))));
  
var veg = band(1.45, 2.55, p.y) * band(.34, .66, fb(p.xz * .28 + 3.));
var foliage = mix(vec3f(.042, .145, .034), vec3f(.14, .26, .052), fb(p.xz * .9));
  return mix(base, foliage, veg);
}

fn water(p: vec2f) -> f32 { return 0.; }

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.055, .24, .60);
var horizon = vec3f(.68, .82, .88);
var c = mix(horizon, zenith, pow(sat(y), .50));
  c += vec3f(.38, .28, .14) * pow(s, 8.) * (1. - .5 * sat(y));
var q = v.xz / (y + .06);
  q = R * q * vec2f(.75, 1.32) + vec2f(42., 14.);
var cloud = .64 * fb(q * .78) + .26 * fb(q * 2.9) + .10 * n(q * 11.);
var vapor = band(.48, .70, cloud) * band(.01, .18, y);
var cDark = vec3f(.58, .66, .74);
var cLit = vec3f(1.18, 1.14, 1.06);
  c = mix(c, mix(cDark, cLit, band(.48, .68, cloud) * (.55 + .45 * s)), vapor * .92);
  c += vec3f(.55, .42, .22) * pow(s, 32.) + vec3f(3.0, 2.6, 2.0) * band(.9997, .99996, s);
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
var sun = normalize(select(select(SUN, vec3f(.80, .20, .42), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.0; var ceiling = 14.0;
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

var sunCol =select(vec3f(2.10, 1.92, 1.58), vec3f(1.65, 1.60, 1.48), u.light_mode == 1);
var skyAmb = vec3f(.28, .44, .62);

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
        fade * .22 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .88 + .18 * grain + .10 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

var vis = 1.;
var reach = UNIT * .015;
    for (var i: i32 = 0; i < 48; i = i + 1) {
var a = p + sun * reach;
var g = a.y - height(a.xz);
      vis = min(vis, sat(.5 + g / (UNIT * .003 + reach * .055)));
      if (vis < .001)
        {break;}
      reach += clamp(g * .57, reach * .095 + UNIT * .004, reach * .25 + UNIT * .032);
    }
var nd = max(dot(normal, sun), 0.);
var illum = skyAmb * (.50 + .50 * normal.y) + sunCol * nd * vis;
    color = albedo * illum;

    if (depth > 0.) {
var amp = 1. - band(.35, 2.4, footprint);
var r = reefRadius(q);
var exposure = band(-32., 22., r) * band(.50, 1.18, pass_(q));
var fetch = band(.18, 4.5, depth);
var adv = q - vec2f(.85, .31) * u.time;
var w = R * adv;
var pack = n(w * .094);
var phase = w.x * .60 + 2.4 * n(w * .12) + .6 * sin(w.y * .29);
var cap = vec2f(n(adv * vec2f(.72, .37) + 13.) - n(adv * vec2f(.72, .37)), n(w * .66 + 7.) - n(w * .66));
var tilt = (.014 + .040 * fetch + .046 * exposure) * cap +
                  .048 * exposure * pack * cos(phase) * vec2f(.8, .35);
var wn = normalize(vec3f(amp * tilt.x, 1., amp * tilt.y));
var under = refract(v, wn, 1. / 1.333);
var path = depth / max(.45, -under.y);
var bottom = q + under.xz * path;
var seabed = height(bottom);
      path = max(0., -seabed) / max(.45, -under.y);

      
var tr = exp(-path * vec3f(.42, .085, .052));
var bottomColor = material(vec3f(bottom.x, seabed, bottom.y), vec3f(0, 1, 0), footprint) *
                         (skyAmb * .85 + sunCol * max(.15, sun.y));
var volShallow = vec3f(.018, .36, .40);
var volDeep = vec3f(.006, .062, .185);
var vol = mix(volShallow, volDeep, band(2.5, 20., path));
var lens = sq(ridge(bottom * .76 + u.time * .06));
      bottomColor *= .85 + .32 * lens * exp(-.18 * path);

var fres = .022 + .92 * pow(1. - sat(dot(-v, wn)), 5.);
var ref_ = reflect(v, wn);
      color = mix(bottomColor * tr + vol * (1. - tr), sky(ref_, sun), fres);
      color += sunCol * pow(max(0., dot(ref_, sun)), 640.) * .9;

      
var crest = band(-2., 7., r) * (1. - band(10., 26., r)) * (1. - band(.20, 1.8, depth));
var lace = band(.44, .68, fb(q * .68) + .18 * cos(phase));
var surfMask = sat(crest * lace * (.16 + .84 * exposure * band(.24, .64, n(q * .05))));
var foam = vec3f(.95, .97, .98) * (skyAmb * .65 + sunCol * .48);
      color = mix(color, foam, surfMask);
    }

var haze = 1. - exp(-t / HAZE);
    color = mix(color, sky(vec3f(v.x, .03, v.z), sun) * .88, haze);
    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), sat(depth), t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (!hit && v.y < 0. && u.debug_mode == 0) {
var openT = -eye.y / v.y;
var fres = .022 + .92 * pow(1. - sat(-v.y), 5.);
var deep = mix(vec3f(.006, .062, .185), sky(reflect(v, vec3f(0, 1, 0)), sun), fres);
    color = mix(deep, sky(vec3f(v.x, .03, v.z), sun) * .88, 1. - exp(-openT / HAZE));
  }

  if (u.debug_mode == 0)
    {color = aces(color * 1.12);}
  return present(color);
}
