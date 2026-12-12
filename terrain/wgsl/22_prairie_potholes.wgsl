// Ported from terrain/lib/22_prairie_potholes.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-22-prairie-potholes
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

const UNIT = 6.0; const FAR = 1100.0; const SLOPE = 2.1; const HAZE = 1420.0;
const EYE = vec3f(-18.0, 11.5, -30.0);
const LOOK = vec3f(14.0, 0.2, 26.0);
const CLOSE = vec3f(-6.0, 4.6, -14.0);
const CLOOK = vec3f(18.0, -0.4, 22.0);
const REVERSE = vec3f(51.0, 14.5, 72.0);
const RLOOK = vec3f(-7.0, 0.0, 0.0);

const SUN = vec3f(-0.66, 0.44, -0.61);

fn flecks(p: vec2f, pitch: f32, px: f32) -> f32 {
var u = p / pitch;
var id = floor(u);
var k = hash(id);
var d = fract(u) - (.22 + .56 * vec2f(f32(k), hash(id + 15.)));
var spot = (1. - band(.08, .19, length(d))) * band(.52, .72, k);
  return mix(spot, .020, band(.14, 1., px / pitch));
}

fn basin(p_in: vec2f) -> f32 {
var p = p_in;

  p += 16. * vec2f(fb3(p * .036) - .5, fb3(p * .032 + 5.3) - .5);
var c = floor(p / 48.);
var d = 5.;
  for (var j: i32 = -1; j <= 1; j = j + 1) {
    for (var i: i32 = -1; i <= 1; i = i + 1) {
var id = c + vec2f(f32(i), f32(j));
var mid = (id + .22 + .56 * hash2(id + 11.)) * 48.;
var ang = hash(id + 7.) * 3.14159;
var rot = mat2x2f(cos(ang), sin(ang), -sin(ang), cos(ang));
var v = rot * (p - mid) / vec2f(12. + 11. * hash(id), 8. + 7. * hash(id + 3.));
var lobe = (v - vec2f(.58, -.38) * (hash(id + 2.) - .15)) * vec2f(.85, 1.35);
      d = min(d, min(length(v), length(lobe) + .10));
    }
  }
  return d;
}

fn bed(p: vec2f) -> f32 {
var d = basin(p);
var swale = fb3(R * p * .022);
  return -1.75 + 4.55 * band(.46, 1.85, d) + 3.4 * swale + 1.25 * fb(p * .10) + .35 * ridge(p * .36);
}
fn height(p: vec2f) -> f32 { return max(2.4, bed(p)); }

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var h = bed(q) - 2.4;
  
var wetMud = 1. - band(-.05, .28, h);
var sedge = band(.02, .35, h) * (1. - band(.8, 2.2, h));
var dryCrest = band(1.4, 3.6, h);

var mudCol = vec3f(.055, .048, .036);
var sedgeCol = mix(vec3f(.075, .185, .032), vec3f(.165, .285, .048), fb(q * .65));
var prairie = mix(vec3f(.125, .195, .042), vec3f(.34, .36, .085), fb(q * .26));
var strawKnoll = mix(vec3f(.28, .26, .085), vec3f(.44, .37, .125), fb(q * .45));

var a = mix(prairie, strawKnoll, dryCrest * .68);
  a = mix(a, sedgeCol, sedge * .90);
  a = mix(a, mudCol, wetMud * .82);
  
var reedHeads = sedge * flecks(q, .16, px) * band(.30, .65, n(q * .62));
  return mix(a, vec3f(.78, .66, .34), reedHeads * .85);
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.055, .205, .48);
var horizon = vec3f(.66, .78, .86);
var c = mix(horizon, zenith, pow(sat(y), .48));
  c += vec3f(.44, .30, .14) * pow(s, 6.) * (1. - .52 * sat(y));

  
var q = v.xz / (y + .055);
  q = R * q * vec2f(.70, 1.38) + vec2f(44., 2.);
var cloud = .64 * fb(q * .52) + .24 * fb(q * 2.1 + 3.) + .12 * n(q * 8.5);
var cLit = .64 * fb((q + sun.xz * .13) * .52) + .24 * fb((q + sun.xz * .13) * 2.1 + 3.);
var vapor = band(.48, .68, cloud) * band(.008, .15, y);
var lit = sat(.44 + 2.1 * (cloud - cLit) + .40 * pow(s, 2.));
var cDark = vec3f(.46, .54, .65);
var cSun = vec3f(1.26, 1.20, 1.08);
  c = mix(c, mix(cDark, cSun, lit), vapor * .94);
  c += vec3f(.48, .34, .16) * pow(s, 24.) + vec3f(2.8, 2.4, 1.8) * band(.99965, .99995, s);
  return c;
}

fn herbs(eye: vec3f, ray: vec3f, sun: vec3f, sunCol: vec3f, skyAmb: vec3f, p: vec3f, normal: vec3f, dist: f32, visibility: f32, color: ptr<function, vec3f>) {
  if (dist > 30. || normal.y < .52)
    {return;}
let pitch = .34;
var span = min(6.0, .82 / max(.12, -dot(ray, normal)));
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
var bH = bed(root);
var aboveW = bH - 2.4;
    
    if (aboveW > -.18) {
var base = max(2.22, bH);
var shoreBoost = 1. - band(.0, 1.35, abs(aboveW));
      for (var k: i32 = 0; k < 4; k = k + 1) {
var f = f32(k);
var a = seed * 6.283 + f * 1.571 + .58 * hash(id + f * 7.);
var side = vec2f(-sin(a), cos(a));
var denom = dot(ray.xz, side);
        if (abs(denom) < .00001)
          {continue;}
var stem = root + vec2f(cos(a), sin(a)) * (.025 + .075 * hash(id + f * 3.));
var at = dot(stem - from_.xz, side) / denom;
        if (at <= .005 || at >= first)
          {continue;}
var hitP = from_ + ray * at;
var tall = (.22 + .34 * hash(id + f * 11.) + .52 * shoreBoost) * (.75 + .38 * n(root * .25));
var u = (hitP.y - base) / tall;
        if (u < -.05 || u > 1.)
          {continue;}
var lean = .18 * u * u * (.65 + .6 * seed);
var across = dot(hitP.xz - stem, vec2f(cos(a), sin(a))) - lean;
var width = (.017 + .009 * shoreBoost) * (1. - .80 * u);
        
var cattail = shoreBoost > .45 && k == 0 && seed > .52 && u > .68 && u < .90 && abs(across) < .024;
        if (abs(across) > width && !cattail)
          {continue;}
var dryCol = vec3f(.36, .31, .10);
var freshCol = vec3f(.10, .24, .036);
var leaf = mix(freshCol, dryCol, sat(.28 + .42 * u - .35 * shoreBoost + .25 * seed));
        if (cattail)
          {leaf = vec3f(.14, .07, .03);}
var bladeN = normalize(vec3f(side.x, .24 + .68 * u, side.y));
var lit = .26 + .74 * abs(dot(bladeN, sun));
var sss = leaf * vec3f(1.3, 1.5, .5) * backLit * visibility * (select(.65, .1, cattail));
        best = leaf * (skyAmb * (.55 + .45 * u) + sunCol * visibility * lit) * (.62 + .38 * u) + sss;
        first = at;
      }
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
  (*color) = mix((*color), best, 1. - band(3.5, 30., dist));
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
var grade = 0.0; var ceiling = 90.0;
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

var sunCol =select(vec3f(1.92, 1.54, 1.08), vec3f(1.55, 1.50, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.23, .34, .50);
var bounceCol = vec3f(.14, .16, .06);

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
var nd = max(dot(normal, sun), 0.);
var illum = skyAmb * (.45 + .55 * normal.y) + bounceCol * (.5 - .5 * normal.y) + sunCol * nd * vis;
    color = albedo * illum;

    
var depth = 2.4 - bed(q);
    if (depth > 0.) {
var windFade = band(.04, .45, depth) * (1. - band(60., 350., t));
var r1 = vec2f(fb3(q * vec2f(.85, 1.55)) - .5, fb3(q * vec2f(1.45, .75) + 12.3) - .5);
var wn = normalize(vec3f(.036 * windFade * r1.x, 1., .030 * windFade * r1.y));
var reflDir = reflect(v, wn);
var env = sky(reflDir, sun);
var glint = pow(max(dot(reflDir, sun), 0.), 240.) * vis * 2.5;
var path = depth / max(.62, -refract(v, wn, .75).y);
var trans = exp(-path * vec3f(2.2, 1.5, 1.35));
var bedCol = mix(vec3f(.022, .052, .056), vec3f(.14, .115, .055), trans);
var fres = .024 + .90 * pow(1. - sat(dot(-v, wn)), 5.);
var waterCol = mix(bedCol * (skyAmb + sunCol * .45 * vis), env, fres) + sunCol * glint * .35;
      color = mix(color, waterCol, band(0., .10, depth));
    }

    if (u.debug_mode == 0)
      {herbs(eye, v, sun, sunCol, skyAmb, p, normal, t, vis, &color);}

var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.56, .68, .78), sky(vec3f(v.x, .03, v.z), sun) * .88, .62);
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
