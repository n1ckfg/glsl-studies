// Ported from terrain/lib/23_redwood_ravine.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-23-redwood-ravine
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
  return .52 * n(p) + .26 * n(R * p * 2.03 + 17.1) + .14 * n(p * 4.17 - 8.3) +
         .08 * n(R * p * 8.41 + 3.7);
}
fn fb3(p: vec2f) -> f32 {
  return .58 * n(p) + .28 * n(R * p * 2.07 + 11.4) + .14 * n(p * 4.21 - 5.2);
}
fn ridge(p: vec2f) -> f32 { return 1. - abs(2. * fb(p) - 1.); }

fn boulder(p: vec2f, scale: f32) -> f32 {
var g = R * p / scale;
var id = floor(g); var f = fract(g);
var d1 = 8.; var d2 = 8.; var h = 0.;
  for (var j: i32 = 0; j <= 1; j = j + 1) {
    for (var i: i32 = 0; i <= 1; i = i + 1) {
var o = vec2f(f32(i), f32(j)) - step(f, vec2f(.5));
var r = o + .18 + .64 * hash2(id + o) - f;
var d = dot(r, r);
      if (d < d1) {
        d2 = d1;
        d1 = d;
        h = hash(id + o + 7.3);
      } else if (d < d2) {
        d2 = d;
      }
    }
  }
var edge = sqrt(d2) - sqrt(d1);
var dome = max(0., 1. - d1 * 2.2);
var crag = .74 + .26 * ridge(p * (2.4 / scale) + h * 9.);
  return band(.03, .40, edge) * pow(dome, .62) * crag * (.45 + .55 * h);
}

const UNIT = 4.0; const FAR = 320.0; const SLOPE = 3.5; const HAZE = 155.0;
const EYE = vec3f(-3.8, 2.35, -17.2);
const LOOK = vec3f(1.4, 5.2, 22.0);
const CLOSE = vec3f(-3.9, 1.15, -11.5);
const CLOOK = vec3f(0.6, 2.0, 12.0);
const REVERSE = vec3f(8.5, 8.8, 36.0);
const RLOOK = vec3f(-1.2, 2.4, -9.0);

const SUN = vec3f(-0.62, 0.52, 0.58);

fn axis(p: vec2f) -> f32 { return 2.6 * sin(.135 * p.y) + 1.6 * sin(.068 * p.y + .55); }
fn channel(p: vec2f) -> f32 { return abs(p.x - axis(p)); }
fn thalweg(p: vec2f) -> f32 {
  
  return 1.75 * tanh(clamp(p.y * .055, -10., 10.)) + 2.65 * band(4.2, 6.8, p.y) +
         1.15 * band(-11.8, -9.0, p.y);
}

fn bedrock(p: vec2f) -> f32 {
var d = channel(p);
var side = band(.75, 19., d);
var shelf = .38 * sin(thalweg(p) * 2.2 + fb3(p * .14) * 3.5) * band(1.8, 9., d);
var bankMask = band(.45, 3.6, d) * (1. - band(7.5, 16., d));
var rockLarge = 0.; var rockMed = 0.;
  if (d < 15.5 && p.y > -26. && p.y < 52.) {
    rockLarge = boulder(p, 2.35) * (.18 + .74 * bankMask * band(.20, .68, n(p * .15)));
    rockMed = boulder(p + vec2f(3.1, -1.7), .85) * (.10 + .22 * bankMask);
  }
var ridgeBack = 24. * band(48., 112., p.y) * (.55 + .45 * fb(p * .022));
  return thalweg(p) - .34 + side * (6.2 + 7.8 * fb(p * .10)) + 7.2 * band(18., 54., d) +
         shelf + .32 * fb(p * .58) + rockLarge + rockMed + ridgeBack;
}
fn stage(p: vec2f) -> f32 {
var drop1 = band(4.0, 7.0, p.y);
var drop2 = band(-12.0, -8.8, p.y);
var ripple = .032 * sin(p.y * 2.1 + .6 * sin(p.x * 3.4));
  return thalweg(p) - .03 + ripple * (1. - .6 * (drop1 * (1. - drop1) + drop2 * (1. - drop2)));
}
fn height(p: vec2f) -> f32 { return max(bedrock(p), stage(p)); }

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var d = channel(q);
var rockH =select(0., boulder(q, 2.35), (d < 15.5 && q.y > -26. && q.y < 52.));
var fine = fb(q * 2.4);
var micro = n(R * q * 9.5);
var wetStone = mix(vec3f(.042, .048, .050), vec3f(.125, .122, .108), fine);
var dryStone = mix(vec3f(.095, .092, .084), vec3f(.195, .178, .148), fine);
var aboveWater = p.y - stage(q);
var damp = 1. - band(0., .75, aboveWater);
var stone = mix(dryStone, wetStone * .68, damp);

  
var humus = vec3f(.048, .030, .017);
var needleLit = vec3f(.145, .072, .031);
var duffCol = mix(humus, needleLit, .35 + .55 * fb(R * q * vec2f(4.2, 2.3)) + .18 * (micro - .5));

  
var mossMask = band(.26, .64, fb(q * .78 + 3.1)) * band(.52, .86, N.y) *
                   (band(.12, .55, aboveWater) * .75 + .25);
var mossCol = mix(vec3f(.045, .095, .022), vec3f(.115, .195, .038), fb(q * 3.2));

var duffMask = band(1.15, 4.2, d) * (1. - band(.22, .52, rockH)) * band(.42, .78, N.y);
var base = mix(stone, duffCol, duffMask);
  base = mix(base, mossCol, sat(mossMask * (.55 + .45 * band(.15, .45, rockH))));
  base *= mix(1., .52, damp * band(.0, 2.2, d));
  return base;
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
var zenith = vec3f(.10, .24, .44);
var horizon = vec3f(.66, .76, .80);
var c = mix(horizon, zenith, pow(sat(y), .52));
  c += vec3f(.42, .30, .16) * pow(s, 6.) * (1. - .55 * sat(y));
var q = v.xz / (y + .065);
  q = R * q * vec2f(.68, 1.35) + vec2f(42., 7.);
var cloud = .64 * fb(q * 1.15) + .24 * fb(q * 2.9 + 5.) + .12 * n(q * 9.5);
var vapor = band(.38, .68, cloud) * band(.01, .18, y);
var cloudDark = mix(vec3f(.48, .56, .64), vec3f(.72, .70, .66), pow(s, 3.));
var cloudLit = vec3f(1.18, 1.08, .92);
var cloudCol = mix(cloudDark, cloudLit, band(.42, .68, cloud) * (.55 + .45 * pow(s, 2.)));
  c = mix(c, cloudCol, vapor * .88);
  c += vec3f(.55, .38, .18) * pow(s, 28.) + vec3f(2.8, 2.3, 1.65) * band(.99965, .99995, s);
  return c;
}

fn part(o: vec3f, v: vec3f, center: vec3f, radii: vec3f, lean: vec2f, albedo: vec3f, seed: f32, t: ptr<function, f32>, norm: ptr<function, vec3f>, pigment: ptr<function, vec3f>, matId: ptr<function, i32>, occl: ptr<function, f32>) {
var p = o - center; var dir = v;
  let _sw0 = lean * p.y; p = vec3f(p.x - _sw0.x, p.y, p.z - _sw0.y);
  let _sw1 = lean * dir.y; dir = vec3f(dir.x - _sw1.x, dir.y, dir.z - _sw1.y);
var a = dir / radii; var b = p / radii;
var aa = dot(a, a); var bb = dot(a, b);
var d = bb * bb - aa * (dot(b, b) - 1.);
  if (d <= 0.)
    {return;}
var mid = -bb / aa; var halfSpan = sqrt(d) / aa;
var nearT = max(.015, mid - halfSpan); var farT = min((*t), mid + halfSpan);
  if (farT <= nearT)
    {return;}

var at = nearT;
var radial = b + at * a; var pos = o + at * v;
var leaves = 0.;
var found = false;
var stride = max(.022, (mid + halfSpan - nearT) / 13.);
  for (var j: i32 = 0; j < 14; j = j + 1) {
    if (at >= farT)
      {break;}
    radial = b + at * a;
    pos = o + v * at;
var field = pos.xz * 1.45 + pos.y * vec2f(.35, -.42);
var clump = .56 * n(field * 1.9 + seed * 13.7) + .44 * n((pos.xy + pos.z * .55) * 5.6 + seed * 5.);
var needle = (1. - band(32., 115., at)) * (n(field * 14.5 + pos.y * 4.2) - .5);
var rHoriz = length(radial.xz);
var az = atan2(radial.z, radial.x);
var fan = .5 + .5 * cos(az * 7. + seed * 9.3 + 2.4 * radial.y + 1.8 * rHoriz);
var droop = radial.y + .30 * rHoriz * rHoriz - .12;
var fill = 1. - rHoriz * rHoriz - 2.35 * droop * droop;
    fill -= .52 * (1. - fan) * rHoriz;
var thresh = .40 + (clump - .46) * 1.38 + needle * .58;
    if (fill > thresh) {
      found = true;
      leaves = clump + .55 * needle;
      break;
    }
    at += stride;
  }
  if (!found)
    {return;}

var g = radial / radii;
  g.y -= dot(lean, g.xz);
var f = pos.xz + pos.y * vec2f(.41, -.63);
  (*norm) = normalize(normalize(g) + vec3f(0., .25, 0.) +
                   1.95 * vec3f(n(f * 5.2 + 8.) - .5, n(pos.xy * 4.5) - .5, n(f * 4.8 + 19.) - .5));
var outer = sat(length(radial) * .85 + .15 * radial.y);
var tipCol = albedo * vec3f(1.22, 1.35, .88);
  (*pigment) = mix(albedo * .58, tipCol, outer) * (.55 + .85 * sat(leaves));
  (*occl) = sat(.25 + .75 * outer);
  (*matId) = 2;
  (*t) = at;
}

fn limb(o: vec3f, v: vec3f, foot: vec3f, tip: vec3f, r0: f32, r1: f32, bark: vec3f, baseY: f32, t: ptr<function, f32>, norm: ptr<function, vec3f>, pigment: ptr<function, vec3f>, matId: ptr<function, i32>, occl: ptr<function, f32>) {
var axis = tip - foot;
var L = length(axis);
  axis /= L;
var q = o - foot;
var oy = dot(q, axis); var dy = dot(v, axis);
var ox = q - oy * axis; var dx = v - dy * axis;
var k = (r1 - r0) / L; var r = r0 + k * oy;
var a = dot(dx, dx) - k * k * dy * dy; var b = dot(ox, dx) - k * dy * r; var c = dot(ox, ox) - r * r;
var disc = b * b - a * c;
  if (disc <= 0. || abs(a) < .000001)
    {return;}
var at = (-b - sqrt(disc)) / a;
var y = oy + dy * at;
  if (at <= .015 || at >= (*t) || y < 0. || y > L)
    {return;}

var az = normalize(ox + dx * at);
var pos = o + v * at;
var angle = atan2(az.z, az.x);
  
var rings = vec2f(angle * 22. + 1.8 * n(pos.xz * .55 + pos.y * .14), pos.y * .55);
var split = .58 * n(rings) + .42 * n(rings * vec2f(2.6, 1.9) + .55 * sin(pos.y * .68));
var ridgeVal = band(.34, .66, split);
var tang = normalize(cross(axis, az));
var dSplit = n(rings + vec2f(.07, 0)) - n(rings - vec2f(.07, 0));
  (*norm) = normalize(az - k * axis + tang * dSplit * 5.2);

var fissure = bark * .26;
var fibrous = bark * vec3f(1.18, .98, .86);
  (*pigment) = mix(fissure, fibrous, ridgeVal) * (.84 + .28 * n(pos.xy * 4.5 + pos.z));
var aboveBase = pos.y - baseY;
var baseMoss = (1. - band(.2, 2.2, aboveBase)) * band(.36, .70, n(pos.xz * 1.9 + pos.y * .8));
  (*pigment) = mix((*pigment), vec3f(.052, .105, .026), baseMoss * .65);
  (*occl) = .45 + .55 * ridgeVal;
  (*matId) = 1;
  (*t) = at;
}

fn ferns(o: vec3f, v: vec3f, limit: f32, t: ptr<function, f32>, norm: ptr<function, vec3f>, pigment: ptr<function, vec3f>) -> bool {
  (*t) = min(limit, 36.);
var cap = (*t);
var sg = sign(v.xz + vec2f(1e-9)); var inv = sg / max(abs(v.xz), vec2f(.00001));
let cell = 1.15;
var id = floor(o.xz / cell); var next = ((id + step(vec2f(0), sg)) * cell - o.xz) * inv;
var entry = 0.;
  for (var i: i32 = 0; i < 48; i = i + 1) {
    if (entry >= (*t))
      {break;}
var seed = hash(id + 19.);
var root = (id + .34 + .32 * vec2f(seed, hash(id + 14.))) * cell;
var g = height(root); var end = min((*t), min(next.x, next.y));
var lo = o.y + v.y * entry; var hi = o.y + v.y * end;
    if (seed > .14 + .28 * n(root * .21) && channel(root) > 1.15 && min(lo, hi) < g + 1.35 &&
        max(lo, hi) > g - .35) {
var p = o - vec3f(root.x, g - .06, root.y);
      for (var j: i32 = 0; j < 9; j = j + 1) {
var z = f32(j);
var angle = z * 2.399 + 6.28 * seed + .48 * hash(id + z + 4.);
var d = vec2f(cos(angle), sin(angle)); var side = vec2f(-d.y, d.x);
var len = .55 + .34 * hash(id + z);
var h = (.48 + .56 * seed) * (.72 + .46 * hash(id - z));
var r = dot(p.xz, d) / len; var dr = dot(v.xz, d) / len;
var A = 1.38 * h * dr * dr; var B = v.y - h * dr * (1.98 - 2.76 * r); var C = p.y - h * r * (1.98 - 1.38 * r);
var ds = B * B - 4. * A * C;
        if (ds < 0.)
          {continue;}
        for (var k: i32 = 0; k < 2; k = k + 1) {
var at =select((-B + (select(1., -1., k == 0)) * sqrt(ds)) / (2. * A), -C / (select(.00001, B, abs(B) > .00001)), A < .000001);
var u = r + dr * at;
          if (at <= .012 || at >= (*t) || u < 0. || u > 1.)
            {continue;}
var lateral = dot(p.xz + v.xz * at, side);
var pinna = abs(fract(u * 18. - abs(lateral) * 7.5 + .5) - .5);
var width = .15 * pow(sin(3.14159 * u), .82) * (.88 + .24 * seed);
          if (abs(lateral) > max(.005, width * (1. - band(.15, .45, pinna))))
            {continue;}
          (*t) = at;
          (*norm) = normalize(
              vec3f(-d.x * h * (1.98 - 2.76 * u) / len, 1., -d.y * h * (1.98 - 2.76 * u) / len) +
              vec3f(side.x, .0, side.y) * sign(lateral) * .42);
          (*pigment) = mix(vec3f(.018, .062, .016), vec3f(.14, .28, .042), .22 + .62 * u + .16 * seed);
        }
      }
    }
    if (next.x < next.y) {
      entry = next.x;
      next.x += cell * abs(inv.x);
      id.x += sg.x;
    } else {
      entry = next.y;
      next.y += cell * abs(inv.y);
      id.y += sg.y;
    }
  }
  return (*t) < cap;
}

fn contact(q: vec2f, y: f32) -> f32 {
var id = floor(q / 11.5);
var rand = hash2(id + 13.);
var seed = hash(id + 31.);
var root = (id + .16 + .68 * rand) * 11.5;
var h = 12. + 40. * seed * seed;
var prob = band(1.9, 5.2, channel(root)) * (.48 + .52 * band(.18, .66, n(root * .065)));
  if (hash(id + 57.) >= prob)
    {return 0.;}
var reach = min(5.2, h * .34);
var d = length(q - root);
  return (1. - band(.10 * reach, reach, d)) * (.78 + .22 * n(q * 1.4));
}

fn visitStand(o: vec3f, v: vec3f, id: vec2f, t: ptr<function, f32>, norm: ptr<function, vec3f>, pigment: ptr<function, vec3f>, matId: ptr<function, i32>, occl: ptr<function, f32>) {
var rand = hash2(id + 13.);
var seed = hash(id + 31.);
var root = (id + .16 + .68 * rand) * 11.5;
var rel = root - o.xz;
var vv = dot(v.xz, v.xz); var proj = dot(rel, v.xz) / max(vv, .0000001);
var boundR = 11.5 * .88;
var ds = boundR * boundR - dot(rel - proj * v.xz, rel - proj * v.xz);
  if (ds < 0.)
    {return;}
var reach = sqrt(ds / max(vv, .0000001));
var start = max(0., proj - reach); var end = min((*t), proj + reach);
  if (start > end || start > 185.0)
    {return;}
var stand = n(root * .035 + 8.);
var h = 12. + 40. * seed * seed;
var prob = band(1.9, 5.2, channel(root)) * (.48 + .52 * band(.18, .66, n(root * .065)));
  if (hash(id + 57.) >= prob)
    {return;}

var base = height(root);
var low = o.y + v.y * start; var high = o.y + v.y * end;
  if (min(low, high) < base + h * 1.12 && max(low, high) > base - .55) {
var origin = vec3f(root.x, base, root.y);
var age = seed * seed;
var lean = (rand - .5) * .055;
var trunk = vec3f(lean.x, 1., lean.y);
var radius = h * (.017 + .015 * age);
var bark = mix(vec3f(.135, .062, .032), vec3f(.265, .112, .048), hash(id + 3.));
var leaf = mix(vec3f(.022, .072, .026), vec3f(.062, .135, .042), stand);

    limb(o, v, origin - trunk * (1.2 + radius), origin + trunk * h * .15, radius * 1.46, radius * .88, bark, base, t, norm, pigment, matId, occl);
    limb(o, v, origin + trunk * h * .148, origin + trunk * h, radius * .88, .055, bark, base, t, norm, pigment, matId, occl);

    if (start < 48.) {
      for (var j: i32 = 0; j < 5; j = j + 1) {
var a = seed * 9. + f32(j) * 1.256 + .25 * hash(id + f32(j));
var shift = vec2f(cos(a), sin(a)) * radius * 1.55;
var endRoot = root + shift;
        limb(o, v, vec3f(endRoot.x, height(endRoot) - .35, endRoot.y), origin + trunk * (2.6 * radius), radius * .44, .09, bark * .78, base, t, norm, pigment, matId, occl);
      }
    }
    if (start < 52.) {
      for (var j: i32 = 0; j < 3; j = j + 1) {
var f = f32(j);
var a = f * 2.35 + seed * 17.;
var joint = origin + trunk * h * (.14 + .10 * f + .06 * seed);
var kicked = joint + vec3f(cos(a) * 1.35, .15 - .25 * f, sin(a) * 1.35);
        limb(o, v, joint, kicked, .13, .038, bark * .70, base - 9., t, norm, pigment, matId, occl);
      }
    }

var lower = .18 + .32 * age;
var count =select(9, 16, start < 72.);
    for (var j: i32 = 0; j < 16; j = j + 1) {
      if (j >= count)
        {break;}
var u = (f32(j) + .25) / f32(count);
var a = seed * 6.28 + 2.399 * f32(j);
var side = vec2f(cos(a), sin(a));
var whorl = h * (lower + (.995 - lower) * u);
var len = (2.6 + 3.4 * age) * (1. - .72 * u) * (.68 + .38 * hash(id + f32(j)));
var joint = origin + trunk * whorl;
var droopY = mix(-.18, .28, u);
var elbow = joint + vec3f(side.x * len * .54, len * droopY * .55, side.y * len * .54);
var endP = joint + vec3f(side.x * len, len * (droopY + .18 * u), side.y * len);
      if (start < 78.) {
        limb(o, v, joint, elbow, .075 + .14 * (1. - u), .07, bark, base - 9., t, norm, pigment, matId, occl);
        limb(o, v, elbow, endP, .075, .018, bark, base - 9., t, norm, pigment, matId, occl);
      }
var perp = vec2f(-side.y, side.x);
var sprays =select(2, 4, start < 68.);
      for (var k: i32 = 0; k < 4; k = k + 1) {
        if (k >= sprays)
          {break;}
var f = (f32(k) + .45) / f32(sprays);
var sprig = mix(elbow, endP, f);
var off = perp * len * (.34 * sin(4.7 * f32(k) + seed * 3.));
        let _sw2 = off; sprig = vec3f(sprig.x + _sw2.x, sprig.y, sprig.z + _sw2.y);
        sprig.y += .18 * (f32(k % 2) - .4);
var rr = vec3f(len * .56 + .38, len * .17 + .20, len * .56 + .38);
        part(o, v, sprig, rr, perp * .18, leaf, seed + f * 1.7 + u, t, norm, pigment, matId, occl);
      }
    }
  }
}

fn trees(o: vec3f, v: vec3f, limit: f32, t: ptr<function, f32>, norm: ptr<function, vec3f>, pigment: ptr<function, vec3f>, matId: ptr<function, i32>, occl: ptr<function, f32>) -> bool {
  (*t) = limit;
  (*norm) = vec3f(0, 1, 0);
  (*pigment) = vec3f(0);
  (*matId) = 1;
  (*occl) = 1.;
let cell = 11.5;
var dir = vec2f(select(1., -1., v.x < 0.),select(1., -1., v.z < 0.)) * max(abs(v.xz), vec2f(.00001));
var id = floor(o.xz / cell); var sg = sign(dir); var next = ((id + step(vec2f(0), sg)) * cell - o.xz) / dir; var delta = cell / abs(dir);
  for (var j: i32 = -1; j <= 1; j = j + 1)
    {for (var k: i32 = -1; k <= 1; k = k + 1)
      {visitStand(o, v, id + vec2f(f32(k), f32(j)), t, norm, pigment, matId, occl);}}
  for (var j: i32 = 0; j < 72; j = j + 1) {
var entry = min(next.x, next.y);
    if (entry >= min((*t), 185.0))
      {break;}
    if (next.x < next.y) {
      id.x += sg.x;
      next.x += delta.x;
      for (var k: i32 = -1; k <= 1; k = k + 1)
        {visitStand(o, v, id + vec2f(sg.x, f32(k)), t, norm, pigment, matId, occl);}
    } else {
      id.y += sg.y;
      next.y += delta.y;
      for (var k: i32 = -1; k <= 1; k = k + 1)
        {visitStand(o, v, id + vec2f(f32(k), sg.y), t, norm, pigment, matId, occl);}
    }
  }
  return (*t) < limit;
}

fn canopySun(p: vec3f, sun: vec3f) -> f32 {
var dCh = channel(p.xz);
var hApprox = thalweg(p.xz) + band(.75, 19., dCh) * 10.5;
var hCanopy = max(2., hApprox + 22. - p.y);
var cp = p.xz + sun.xz * (hCanopy / max(.22, sun.y));
var shafts = band(.34, .68, fb3(cp * .085 + vec2f(1.7, -2.3)));
  return mix(.14, 1., shafts);
}

fn ravineMist(eye: vec3f, v: vec3f, maxT: f32, sun: vec3f) -> vec3f {
var startT = 10.0;
var endT = min(maxT, 145.);
  if (endT <= startT)
    {return vec3f(0);}
var cosT = dot(v, sun);
var g = .66;
var hg = (1. - g * g) / (4. * 3.14159 * pow(max(.05, 1. + g * g - 2. * g * cosT), 1.5));
var sunWarm = vec3f(1.28, .90, .50);
var mistAmb = vec3f(.16, .27, .34);

var accum = vec3f(0);
var trans = 1.;
let STEPS = 6;
var dt = (endT - startT) / f32(STEPS);
  for (var i: i32 = 0; i < STEPS; i = i + 1) {
var s = startT + (f32(i) + .5) * dt;
var p = eye + v * s;
var dCh = channel(p.xz);
var gndApprox = thalweg(p.xz) + band(.75, 19., dCh) * 9.5;
var above = max(0., p.y - gndApprox);
var distRamp = band(10., 38., s);
var dens = distRamp * (.0018 + .0038 * exp(-dCh * .12)) * exp(-above * .048);
    dens += .009 * exp(-sq((p.z - 5.2) / 3.8) - sq(dCh / 4.2)) * exp(-above * .22);
var lit = canopySun(p, sun);
var scatter = mistAmb + sunWarm * lit * (.28 + 1.35 * hg);
var ext = exp(-dens * dt);
    accum += trans * scatter * (1. - ext);
    trans *= ext;
  }
  return accum;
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
var sun = normalize(select(select(SUN, vec3f(.82, .19, .45), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.0; var ceiling = 122.0;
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

var sunCol =select(vec3f(2.25, 1.64, 1.05), vec3f(1.55, 1.50, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.22, .34, .44);
var bounceCol = vec3f(.14, .11, .06);

var color = sky(v, sun);
var primaryT = FAR;

  if (hit) {
    for (var i: i32 = 0; i < 7; i = i + 1) {
var m = (t + lo) * .5;
var p = eye + m * v;
      if (p.y > height(p.xz))
        {lo = m;}
      else
        {t = m;}
    }
    primaryT = t;
var p = eye + t * v;
var q = p.xz;
var ground = height(q);
var footprint = max(.0001, t / u.res.y);
var e = max(UNIT * .0012, footprint * .72);
var dx = vec2f(e, 0.);
var hx = height(q + dx) - height(q - dx); var hz = height(q + dx.yx) - height(q - dx.yx);
var normal = normalize(vec3f(-hx, 2. * e, -hz));
var albedo = material(vec3f(q.x, ground, q.y), normal, footprint);

var grain = fb(q / (UNIT * .025));
var bumpScale = UNIT * .024;
var b = q / bumpScale + vec2f(p.y / bumpScale * .65, 0.);
var fade = 1. - band(.12, .8, footprint / bumpScale);
    normal = normalize(
        normal +
        fade * .26 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .86 + .22 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

var vis = 1.;
var reach = UNIT * .015;
var pa = vec2f(-4.1, 1.6); var pb = vec2f(6.4, 4.3);
var aLog = vec3f(pa.x, height(pa) - .10, pa.y); var bLog = vec3f(pb.x, height(pb) - .12, pb.y);
var shadeLog = 18.;
var ln: vec3f; var lc: vec3f;
var lm = 1;
var locc = 1.;
    limb(p + normal * .055, sun, aLog, bLog, .36, .24, vec3f(.1), -99., &shadeLog, &ln, &lc, &lm, &locc);
    if (shadeLog < 18.)
      {vis = .20;}
    for (var i: i32 = 0; i < 64; i = i + 1) {
var a = p + sun * reach;
var g = a.y - height(a.xz);
      vis = min(vis, sat(.5 + g / (UNIT * .003 + reach * .055)));
      if (vis < .001)
        {break;}
      reach += clamp(g * .57, reach * .095 + UNIT * .004, reach * .25 + UNIT * .032);
    }
var treeDist: f32; var ft: f32; var tocc: f32;
var treeN: vec3f; var treeC: vec3f; var fnorm: vec3f; var fc: vec3f;
var tmat: i32;
    if (ferns(p + normal * .026, sun, 2.6, &ft, &fnorm, &fc))
      {vis *= .42;}
    if (vis > .01 && trees(p + normal * max(.08, e * .65), sun, 48., &treeDist, &treeN, &treeC, &tmat, &tocc))
      {vis *= .16;}

var nd = max(dot(normal, sun), 0.);
var shelter = contact(q, ground);
var illum = skyAmb * (.42 + .58 * normal.y) * (1. - .68 * shelter) +
                 bounceCol * (.5 - .5 * normal.y) + sunCol * nd * vis;
    color = albedo * illum;

var damp = 1. - band(0., .85, ground - stage(q));
var halfV = normalize(sun - v);
var spec = pow(max(dot(normal, halfV), 0.), 36.) * damp * vis * .45;
    color += sunCol * spec;

var depth = max(0., stage(q) - bedrock(q));
    if (depth > 0.) {
var riffle = fb3(q * vec2f(2.6, 5.4));
var riffle2 = n(q * vec2f(5.2, 8.8));
var wn = normalize(normal + vec3f(.085 * (riffle - .5), 0., .06 * (riffle2 - .5)));
var fres = .03 + .85 * pow(1. - sat(dot(-v, wn)), 5.);
var reflDir = reflect(v, wn);
var reflEnv = mix(vec3f(.028, .055, .035), sky(reflDir, sun) * .85, band(.18, .75, reflDir.y));
var glint = pow(max(dot(reflDir, sun), 0.), 160.) * vis * 2.2;
var path = depth / max(.62, -refract(v, wn, .75).y);
var water = mix(color * exp(-path * vec3f(2.4, 1.45, 1.35)), reflEnv, fres) + sunCol * glint * .35;
var slopeFroth = band(.07, .28, 1. - normal.y) * band(.22, .64, fb(q * vec2f(6.5, 1.6)));
var plunge1 = exp(-sq((q.y - 3.9) / 1.4)) * band(.50, .82, riffle);
var plunge2 = exp(-sq((q.y + 12.1) / 1.4)) * band(.50, .82, riffle);
var froth = sat(slopeFroth * 1.15 + plunge1 + plunge2);
var foamCol = vec3f(.78, .84, .86) * (skyAmb * 1.3 + sunCol * (.28 + .72 * vis) * .55);
      color = mix(color, mix(water, foamCol, froth), band(0., .055, depth));
    }

var haze = 1. - exp(-max(0., t - 12.) / HAZE);
var fogCol = mix(vec3f(.30, .40, .44), sky(vec3f(v.x, .04, v.z), sun) * .78, .62);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

var treeDist: f32; var fernT: f32; var treeOccl = 1.;
var treeN: vec3f; var treeC: vec3f; var fernN: vec3f; var fernC: vec3f;
var treeMat = 1;
var limit =select(FAR, t, hit);
var woody = trees(eye, v, limit, &treeDist, &treeN, &treeC, &treeMat, &treeOccl);

var pa = vec2f(-4.1, 1.6); var pb = vec2f(6.4, 4.3);
var A = vec3f(pa.x, height(pa) - .10, pa.y); var B = vec3f(pb.x, height(pb) - .12, pb.y);
var old = treeDist;
  limb(eye, v, A, B, .36, .24, vec3f(.145, .072, .036), -99., &treeDist, &treeN, &treeC, &treeMat, &treeOccl);
  if (treeDist < old) {
    woody = true;
var logPos = eye + treeDist * v;
var mossCap = band(.26, .76, treeN.y) * band(.22, .62, fb(logPos.xz * 2.4));
    treeC = mix(treeC, vec3f(.068, .148, .028), mossCap * .92);
    treeMat =select(1, 2, mossCap > .5);
  }

var fern = ferns(eye, v, select(limit, treeDist, woody), &fernT, &fernN, &fernC);
  if (fern || woody) {
    if (fern) {
      treeDist = fernT;
      treeN = fernN;
      treeC = fernC;
      treeMat = 2;
      treeOccl = .85;
    }
    primaryT = treeDist;
var pos = eye + v * treeDist;
var diffuse = max(0., dot(treeN, sun));
var wrapDiff = sat((dot(treeN, sun) + .35) / 1.35);
var shadow = 1.;
    for (var j: i32 = 1; j <= 6; j = j + 1) {
var reach = f32(j * j) * .88;
var a = pos + sun * reach;
      if (a.y < height(a.xz)) {
        shadow = .14;
        break;
      }
    }
var shadowT: f32; var socc: f32;
var sn: vec3f; var sc: vec3f;
var smat: i32;
    if (trees(pos + sun * .12 + treeN * .05, sun, 44., &shadowT, &sn, &sc, &smat, &socc))
      {shadow *= .26;}

var backLit = pow(sat(dot(v, sun)), 3.2) * (select(0., 1., treeMat == 2));
var sss = treeC * vec3f(1.55, 1.95, .65) * backLit * (.35 + .65 * shadow) * 1.15;
var rim = pow(1. - sat(dot(-v, treeN)), 3.5) * pow(sat(dot(v, sun)), 2.0) * (select(.25, .45, treeMat == 1));
var amb = skyAmb * (.55 + .45 * treeN.y) * treeOccl + bounceCol * (.5 - .5 * treeN.y) * .7;
var dTerm =select(diffuse, wrapDiff, treeMat == 2);
    color = treeC * (amb + shadow * sunCol * (.08 + .92 * dTerm) * treeOccl) + sss +
            sunCol * rim * shadow * .35;

var haze = 1. - exp(-max(0., treeDist - 12.) / HAZE);
var fogCol = mix(vec3f(.30, .40, .44), sky(vec3f(v.x, .04, v.z), sun) * .78, .62);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = treeN * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(0., .5, treeDist / FAR);}
  }

  if (u.debug_mode == 0) {
    color += ravineMist(eye, v, primaryT, sun);
    color = aces(color * 1.22);
  }
  return present(color);
}
