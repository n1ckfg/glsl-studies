// Ported from terrain/lib/21_chalk_coombes.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-21-chalk-coombes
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

const UNIT = 7.0; const FAR = 1550.0; const SLOPE = 2.4; const HAZE = 1480.0;
const EYE = vec3f(-22.0, 7.2, -45.0);
const LOOK = vec3f(12.0, 2.5, 42.0);
const CLOSE = vec3f(-7.0, 1.05, -10.0);
const CLOOK = vec3f(-2.0, 0.5, 9.0);
const REVERSE = vec3f(-64.0, 13.0, 84.0);
const RLOOK = vec3f(0.0, 3.0, 0.0);

const SUN = vec3f(-0.74, 0.44, -0.50);

fn flecks(p: vec2f, pitch: f32, px: f32) -> f32 {
var u = p / pitch;
var id = floor(u);
var k = hash(id);
var d = fract(u) - (.22 + .56 * vec2f(f32(k), hash(id + 15.)));
var spot = (1. - band(.07, .19, length(d))) * band(.50, .72, k);
  return mix(spot, .022, band(.14, 1., px / pitch));
}

fn hollow(p: vec2f) -> f32 {
var main = abs(p.x - 17. * sin(.021 * p.y) - 4. * sin(.053 * p.y));
var side = abs(p.x + .62 * p.y - 9. + 8. * sin(p.y * .031));
var trib = abs(p.x - .55 * p.y + 34. + 6. * sin(p.y * .028));
  return min(min(main, side + max(0., -p.y) * .42), trib + max(0., p.y - 45.) * .35);
}

fn height(p: vec2f) -> f32 {
var h = hollow(p);
var wall = 1. - exp(-sq(h / 38.));
  
var base = 8. + (19. + 13. * fb3(p * .013)) * wall + 9. * fb(p * .015) + 9. * n(p * .010) +
               10. * sin(.011 * p.y);
  
var slopeMask = band(12., 34., h) * (1. - band(44., 70., h));
var lynchet = .28 * sin(base * 2.1 + fb3(p * .06) * 2.2) * slopeMask;
  
var farDowns = band(180., 520., length(p)) * (26. * fb3(p * .0045 + 3.1));
  return base + lynchet + farDowns + .95 * fb(p * .24) + .18 * ridge(p * .62);
}

fn cloudShadow(q: vec2f, sun: vec3f) -> f32 {
var cp = q * .0038 + sun.xz * .22 + vec2f(1.4, -0.8);
var c = .65 * fb3(cp) + .35 * n(cp * 2.4 + 4.1);
  return mix(1.0, .44, band(.50, .74, c) * band(28., 140., length(q - EYE.xz)));
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var h = hollow(q);
var meadow = fb(q * .12);
var patchN = fb3(q * .032 + 5.7);
var shelter = 1. - band(6., 38., h);

  
var deepTurf = vec3f(.042, .112, .022);
var lushTurf = vec3f(.135, .245, .042);
var warmCrest = vec3f(.245, .285, .062);
var grass = mix(deepTurf, lushTurf, sat(.35 + .65 * meadow));
  grass = mix(grass, warmCrest, band(.45, .82, patchN) * (1. - .6 * shelter));
  grass *= .82 + .26 * n(q * .085) + .16 * n(R * q * vec2f(.85, 3.2));

  
var steep = band(.12, .32, 1. - N.y);
var chalkNoise = fb(q * .22 + vec2f(0., p.y * .15));
var scar = steep * band(.34, .64, chalkNoise);
var scree = steep * band(.55, .82, ridge(q * .68)) * .45;
var chalk = mix(vec3f(.58, .55, .44), vec3f(.84, .81, .70), fb(q * 1.4));
var chalkSoil = mix(vec3f(.32, .29, .20), chalk, band(.25, .65, chalkNoise));
  grass = mix(grass, chalkSoil, sat(scar + scree));

  
var fMask = (.25 + .75 * shelter) * (1. - scar) * band(.24, .62, meadow);
var f1 = flecks(q, .20, px);
var f2 = flecks(R * q + 7.3, .28, px);
var yellowFl = vec3f(.96, .76, .14);
var violetFl = vec3f(.58, .34, .72);
var whiteFl = vec3f(.94, .92, .84);
var petal = mix(yellowFl, mix(violetFl, whiteFl, band(.45, .75, n(q * .35 + 3.))), n(q * .19));
  return mix(grass, petal, sat((f1 + .7 * f2) * fMask * .92));
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.075, .235, .52);
var horizon = vec3f(.70, .80, .88);
var c = mix(horizon, zenith, pow(sat(y), .50));
  c += vec3f(.40, .28, .14) * pow(s, 7.) * (1. - .5 * sat(y));

  
var q = v.xz / (y + .058);
  q = R * q * vec2f(.72, 1.38) + vec2f(42., 3.);
var cloud = .64 * fb(q * .72) + .24 * fb(q * 2.6 + 2.) + .12 * n(q * 10.);
var cLit = .64 * fb((q + sun.xz * .12) * .72) + .24 * fb((q + sun.xz * .12) * 2.6 + 2.);
var vapor = band(.46, .68, cloud) * band(.008, .15, y);
var lit = sat(.45 + 2.0 * (cloud - cLit) + .35 * pow(s, 2.));
var cBase = vec3f(.48, .55, .66);
var cTop = vec3f(1.22, 1.18, 1.08);
  c = mix(c, mix(cBase, cTop, lit), vapor * .92);
  c += vec3f(.45, .32, .16) * pow(s, 24.) + vec3f(2.8, 2.4, 1.8) * band(.99965, .99995, s);
  return c;
}

fn herbs(eye: vec3f, ray: vec3f, sun: vec3f, sunCol: vec3f, skyAmb: vec3f, p: vec3f, normal: vec3f, dist: f32, visibility: f32, color: ptr<function, vec3f>) {
  if (dist > 26. || normal.y < .52)
    {return;}
let pitch = .27;
var span = min(5.5, .52 / max(.12, -dot(ray, normal)));
var start = max(.01, dist - span);
var from_ = eye + ray * start;
var grid = R * from_.xz; var travel = R * ray.xz;
var id = floor(grid / pitch);
var dir = vec2f(select(1., -1., travel.x < 0.),select(1., -1., travel.y < 0.)) * max(vec2f(.00001), abs(travel));
var stepT = pitch / abs(dir);
var next = ((id + step(vec2f(0), dir)) * pitch - grid) / dir;
var first = dist - start;
var best = (*color);
var backLit = pow(sat(dot(ray, sun)), 3.0);

  for (var j: i32 = 0; j < 24; j = j + 1) {
var seed = hash(id + 13.);
var root = transpose(R) * ((id + .06 + .88 * hash2(id + 4.)) * pitch);
var base = height(root);
    for (var k: i32 = 0; k < 4; k = k + 1) {
var f = f32(k);
var a = seed * 6.283 + f * 1.571 + .62 * hash(id + f * 7.);
var side = vec2f(-sin(a), cos(a));
var denom = dot(ray.xz, side);
      if (abs(denom) < .00001)
        {continue;}
var stem = root + vec2f(cos(a), sin(a)) * (.025 + .07 * hash(id + f * 3.));
var at = dot(stem - from_.xz, side) / denom;
      if (at <= .005 || at >= first)
        {continue;}
var hitP = from_ + ray * at;
var tall = (.18 + .30 * hash(id + f * 11.)) * (.72 + .42 * n(root * .28));
var u = (hitP.y - base) / tall;
      if (u < -.06 || u > 1.)
        {continue;}
var lean = .16 * u * u * (.65 + .6 * seed);
var across = dot(hitP.xz - stem, vec2f(cos(a), sin(a))) - lean;
var width = .018 * (1. - .82 * u) * (.8 + .4 * seed);
var bloom = k == 0 && seed > .58 && u > .76 && abs(across) < .036;
      if (abs(across) > width && !bloom)
        {continue;}
var leaf = mix(vec3f(.048, .125, .022), vec3f(.22, .34, .055), sat(.20 + .68 * u + .15 * seed));
      if (bloom) {
var flType = hash(id + 29.);
        leaf =select(select(vec3f(.62, .36, .78), vec3f(.96, .95, .88), flType > .32), vec3f(.98, .80, .16), flType > .62);
      }
var bladeN = normalize(vec3f(side.x, .28 + .65 * u, side.y));
var lit = .25 + .75 * abs(dot(bladeN, sun));
var sss = leaf * vec3f(1.3, 1.5, .5) * backLit * visibility * .65;
      best = leaf * (skyAmb * (.55 + .45 * u) + sunCol * visibility * lit) * (.62 + .38 * u) + sss;
      first = at;
    }
    if (min(next.x, next.y) >= first)
      {break;}
    if (next.x < next.y) {
      id.x += sign(dir.x);
      next.x += stepT.x;
    } else {
      id.y += sign(dir.y);
      next.y += stepT.y;
    }
  }
  (*color) = mix((*color), best, 1. - band(3.0, 26., dist));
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
var sun = normalize(select(select(SUN, vec3f(.82, .17, .42), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.0; var ceiling = 165.0;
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

var sunCol =select(vec3f(1.88, 1.54, 1.12), vec3f(1.55, 1.50, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.24, .34, .50);
var bounceCol = vec3f(.14, .17, .07);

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
    albedo *= .87 + .20 * grain + .11 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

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
var cShad =select(cloudShadow(q, sun), 1., u.light_mode == 1);
var nd = max(dot(normal, sun), 0.);
var illum = skyAmb * (.45 + .55 * normal.y) + bounceCol * (.5 - .5 * normal.y) +
                 sunCol * nd * vis * cShad;
    color = albedo * illum;

    if (u.debug_mode == 0)
      {herbs(eye, v, sun, sunCol, skyAmb, p, normal, t, vis * cShad, &color);}

    
var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.56, .67, .78), sky(vec3f(v.x, .035, v.z), sun) * .88, .60);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.06);}
  return present(color);
}
