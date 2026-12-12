// Ported from terrain/lib/08_tidal_marsh.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-08-tidal-marsh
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

const UNIT = 23.; const FAR = 1300.; const SLOPE = 3.6; const HAZE = 1650.; const WAVE = 0.85; const WDEPTH = 0.43;
const WATERC = vec3f(.048, .098, .092);
const EYE = vec3f(-15, 12, -22);
const LOOK = vec3f(1, 0, 35);
const CLOSE = vec3f(3, 1.4, -5);
const CLOOK = vec3f(-2, 0, 19);
const REVERSE = vec3f(15, 5, 94);
const RLOOK = vec3f(-3, 0, -30);
const SUN = vec3f(-.82, .26, .51);

fn creek(p_in: vec2f) -> f32 {
var p = p_in;

  p.x += 2.2 * (fb(p * .042) - .5);
  p.y += 2.8 * (fb(p * .037 + 8.) - .5);
var axis = 6. * sin(.09 * p.y) + 3.4 * sin(.17 * p.y);
var x = p.x - axis; var a = abs(x);
var trunk = a / (3.4 + 2.4 * band(-80., 90., p.y));
var v = p.y + .72 * a + 2.5 * sin(.29 * a) + sign(x) * 8.;
var k = floor(v / 24. + .5);
var d = trunk;
  for (var j: i32 = -1; j <= 1; j = j + 1) {
var id = k + f32(j); var g = v - 24. * id - 5. * (hash(vec2f(id, sign(x))) - .5);
var taper = 1. + .035 * a;
var branch = abs(g) * taper / 2.8 + a * .012;
var twig = abs(fract((a + .84 * g + 1.1 * sin(.54 * g)) / 9. + .5) - .5) * 9.;
    d = min(d, min(branch, twig * .85 + .18 * abs(g) + a * .018));
  }
  return d;
}
fn height(p: vec2f) -> f32 {
var d = creek(p);
  return -.86 + 1.65 * band(0., 1.85, d) + .22 * band(1., 3., d) * fb(p * .87) +
         .13 * fb(p * .19) + band(1.1, 2.2, d) * .17 * ridge(p * vec2f(3.4, 1.9));
}
fn water(p: vec2f) -> f32 { return .08 + .64 * clamp(u.tide, -1., 1.); }

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var f = fb(p.xz * 1.9);
var grass = band(.50, .86, p.y + .20 * (f - .5));
var wrack = fb(p.xz * .15);
  
var cordgrass = mix(vec3f(.085, .135, .036), vec3f(.36, .27, .078), wrack + .32 * (f - .5));
var glasswort = vec3f(.24, .105, .052);
var sward = mix(cordgrass, glasswort, band(.58, .82, fb(p.xz * .09 + 4.)) * .45);
var mud = mix(vec3f(.078, .064, .048), vec3f(.19, .155, .105), f) *
             (.52 + .48 * band(.04, .55, p.y - water(p.xz)));
  return mix(mud, sward, grass);
}

fn blades(q: vec2f, px: f32) -> f32 {
var clump = fb(q * 2.3);
var blade = vec2f(q.x + .43 * q.y, q.y) * vec2f(41., 9.);
  return (n(blade + 3. * clump) - .5) * (.4 + clump) * (1. - band(.007, .085, px));
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.09, .22, .44);
var horizon = mix(vec3f(.68, .76, .82), vec3f(1.02, .80, .56), pow(s, 2.4));
var c = mix(horizon, zenith, pow(sat(y), .46));
  c += vec3f(.58, .36, .16) * pow(s, 6.) * (1. - .55 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.72, 1.40) + vec2f(32., 9.);
var cloud = .68 * fb(q * .74) + .22 * fb(q * 3.1) + .10 * n(q * 11.);
var vapor = band(.46, .69, cloud) * band(.01, .16, y);
var cDark = mix(vec3f(.42, .48, .58), vec3f(.74, .64, .56), pow(s, 2.5));
var cLit = vec3f(1.30, 1.08, .82);
  c = mix(c, mix(cDark, cLit, band(.45, .68, cloud) * (.55 + .45 * pow(s, 2.))), vapor * .90);
  c += vec3f(.70, .48, .22) * pow(s, 24.) + vec3f(3.2, 2.5, 1.7) * band(.99965, .99995, s);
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
var grade = 0.; var ceiling = 1.65;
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
    if (!(u.reference != 0) && i == 899)
      {break;}
  }

var sunCol =select(vec3f(2.35, 1.58, .92), vec3f(1.55, 1.50, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.22, .32, .46);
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
    albedo *= 1. + .8 * blades(q, footprint) * band(.55, .82, p.y);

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
    
var wetMud = (1. - band(.50, .82, ground)) * (1. - band(.04, .65, ground - level));
var hv = normalize(sun - v);
    color += sunCol * pow(max(dot(normal, hv), 0.), 48.) * wetMud * vis * .55;
var swardBack = band(.55, .85, ground) * pow(sat(dot(v, sun)), 3.2) * vis;
    color += albedo * vec3f(1.5, 1.3, .5) * swardBack * .55;

    if (depth > 0.) {
var w = q / WAVE;
var phase = w.x + 1.7 * w.y + 4. * n(w * .12) - u.time;
var amp = .22 * (1. - band(.12, .75, footprint / WAVE));
var wn = normalize(vec3f(.028 * cos(phase) + .030 * (n(w * 2.) - .5), 1., .040 * cos(phase) + .022 * sin(w.y * 3.1 + u.time)) *
                          vec3f(amp, 1., amp));
var refl = reflect(v, wn);
var reflected = sky(refl, sun);
var fres = .04 + .92 * pow(1. - sat(dot(-v, wn)), 5.);
      color = mix(mix(color * .50, WATERC * (skyAmb + sunCol * .35), 1. - exp(-depth / WDEPTH)),
                  reflected * (.72 + .28 * vis), fres) +
              sunCol * pow(max(dot(refl, sun), 0.), 650.) * vis * 1.4;
      color = mix(albedo * illum * .68, color, band(0., WDEPTH * .10, depth));
    }
var haze = 1. - exp(-t / HAZE);
    color = mix(color, sky(vec3f(v.x, .035, v.z), sun) * .90, haze);
    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(900., 2200., (u.reference != 0))), sat(depth / WDEPTH), t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}
  if (u.debug_mode == 0)
    {color = aces(color * 1.05);}
  return present(color);
}
