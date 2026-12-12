// Ported from terrain/lib/06_tower_karst.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-06-tower-karst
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
fn sq(a: f32) -> f32 { return a * a; }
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
  return vec3f(sqrt(a), sqrt(c) - sqrt(a), f32(k));
}

const UNIT = 60.; const FAR = 2600.; const SLOPE = 10.0; const HAZE = 1550.;

const EYE = vec3f(-57, 96.26, 252); const LOOK = vec3f(32, 24.55, 5);
const CLOSE = vec3f(-48, 8.71, 169); const CLOOK = vec3f(-11, 13.62, 88);
const REVERSE = vec3f(32, 61.04, -130); const RLOOK = vec3f(-24, 11.52, 70);
const SUN = vec3f(-.76, .34, -.55);

fn height(p: vec2f) -> f32 {
var a = p / 143.;
var warp = .105 * vec2f(sin(p.y * .033) + .42 * sin(p.x * .071), sin(p.x * .039) + .4 * sin(p.y * .087));
var siteSpace = a + warp;
var tile = floor(siteSpace);
var tower = 0.;
  for (var j: i32 = -1; j <= 1; j = j + 1)
    {for (var i: i32 = -1; i <= 1; i = i + 1) {
var k = tile + vec2f(f32(i), f32(j));
var seed = hash(k);
var d = siteSpace - (k + .11 + .78 * vec2f(seed, hash(k + 37.)));
      d = R * d;
var r = length(d * vec2f(.86 + .70 * hash(k + 8.), .83 + .44 * seed)) / (.23 + .17 * seed);
var shape = (1. - band(.41, 1.17, r)) * .61 + .39 * exp(-sq(r * 1.41));
      tower = max(tower, (40. + 92. * seed) * shape);
    }}
var crest = band(7., 52., tower);
var ribs =select(0., ridge(p * vec2f(.11, .064)), crest > 0.);
var litter =select(0., (1. - band(3., 5., tower)) * .32 * ridge(p * .91) * band(.29, .64, n(p * .032)), tower < 5.);
  return tower + crest * (8.4 * ribs + 4.4 * fb(p * .059)) + litter + 2.3 * fb(p * .041) -
         2.1 * band(.47, .67, n(p * .019));
}

fn twig(ro: vec3f, rd: vec3f, a: vec3f, b: vec3f, radius: f32, best: ptr<function, f32>, norm: ptr<function, vec3f>) {
var e = b - a; var o = ro - a;
var c = dot(rd, e); var ee = dot(e, e);
var u = clamp((dot(e, o) - c * dot(rd, o)) / max(.00001, ee - c * c), 0., 1.);
var d = o - u * e;
var t = -dot(rd, d); var disc = radius * radius - dot(d + t * rd, d + t * rd);
  if (disc > 0.) {
    t -= sqrt(disc);
    if (t > .001 && t < (*best)) {
      (*best) = t;
      (*norm) = normalize(d + t * rd);
    }
  }
}

fn spray(ro: vec3f, rd: vec3f, c: vec3f, radii: vec3f, seed: f32, best: ptr<function, f32>, norm: ptr<function, vec3f>) {
var o = (ro - c) / radii; var r = rd / radii;
var a = dot(r, r); var b = dot(o, r); var disc = b * b - a * (dot(o, o) - 1.);
  if (disc <= 0.)
    {return;}
var nearT = max(.005, (-b - sqrt(disc)) / a);
var farT = min((*best), (-b + sqrt(disc)) / a);
  if (farT <= nearT)
    {return;}
var stride = max(.04, (farT - nearT) / 6.);
var at = nearT;
  for (var i: i32 = 0; i < 7; i = i + 1) {
    if (at >= farT)
      {break;}
var p = ro + at * rd;
var rel = (p - c) / radii;
var leaves = fb(p.xz * 4.2 + p.y * vec2f(1.9, -2.4) + seed * 7.);
var fill = 1. - dot(rel, rel);
    if (fill > .34 + (leaves - .46) * 1.25) {
      (*best) = at;
      (*norm) = normalize(rel / radii + .9 * vec3f(n(p.xz * 6.) - .5, .3, n(p.xy * 6.) - .5));
      return;
    }
    at += stride;
  }
}

fn trees(ro: vec3f, rd: vec3f, best: ptr<function, f32>, norm: ptr<function, vec3f>, wood: ptr<function, f32>) -> bool {
  (*norm) = vec3f(0, 1, 0);
  (*wood) = 0.;
var start = 0.; var stop = min((*best), 520.);
  if (abs(rd.y) > .00001) {
var slab = (vec2f(-3., 10.) - ro.y) / rd.y;
    start = max(start, min(slab.x, slab.y));
    stop = min(stop, max(slab.x, slab.y));
  } else if (ro.y < -3. || ro.y > 10.)
    {return false;}
  if (start >= stop)
    {return false;}
var cell = floor((ro.xz + (start + .0001) * rd.xz) / 8.);
var signRay = sign(rd.xz); var delta = 8. / max(abs(rd.xz), vec2f(.000001));
var edge = (cell + step(vec2f(0.), rd.xz)) * 8.;
var crossing = vec2f(select(1e9, (edge.x - ro.x) / rd.x, abs(rd.x) > .000001),select(1e9, (edge.y - ro.z) / rd.z, abs(rd.z) > .000001));
  for (var j: i32 = 0; j < 96; j = j + 1) {
var seed = hash(cell); var grove = n(cell * .24);
    if (seed < .12 + .88 * band(.18, .72, grove)) {
var root = (cell + .34 + .32 * vec2f(hash(cell + 21.), hash(cell - 7.))) * 8.;
var ray = ro.xz + rd.xz * clamp(dot(root - ro.xz, rd.xz) / max(.000001, dot(rd.xz, rd.xz)),
                                       start, stop);
      if (dot(ray - root, ray - root) < 7.84) {
var y = height(root);
        if (y < 4.2) {
var size = .55 + .62 * hash(cell + 4.);
var base = vec3f(root.x, y - .17, root.y);
var local = (ro - base) / size; var fork = vec3f(.27 * cos(seed * 17.), 1.4 + 1.2 * seed, .21 * sin(seed * 11.));
var limit = (*best) / size; var h = limit; var bark: f32;
          (*wood) = 1.;
          twig(local, rd, vec3f(0), fork, .10, &h, norm);
          for (var k: i32 = 0; k < 5; k = k + 1) {
var a = 6.28318 * seed + 2.39996 * f32(k); var lift = .31 * f32(k);
var end = fork + vec3f(cos(a) * (1.42 - .10 * lift), .58 + lift, sin(a) * (1.42 - .10 * lift));
var joint = fork * (.57 + .083 * f32(k)); var side = mix(joint, end, .65) + vec3f(.13, .39, -.12);
            bark = h;
            twig(local, rd, joint, end, .055, &h, norm);
            twig(local, rd, mix(joint, end, .46), side, .032, &h, norm);
            if (h < bark)
              {(*wood) = 1.;}
            bark = h;
            spray(local, rd, end, vec3f(.86, .34, .74), seed + f32(k), &h, norm);
            spray(local, rd, side, vec3f(.72, .34, .66), seed + f32(k) + .5, &h, norm);
            if (h < bark)
              {(*wood) = 0.;}
          }
          if (h < limit) {
            (*best) = h * size;
            return true;
          }
        }
      }
    }
    if (min(crossing.x, crossing.y) > stop)
      {break;}
    if (crossing.x < crossing.y) {
      cell.x += signRay.x;
      crossing.x += delta.x;
    } else {
      cell.y += signRay.y;
      crossing.y += delta.y;
    }
  }
  return false;
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var cl = fb(q * .58 + p.y * .18);
var drip = fb(vec2f((q.x + q.y) * .28, p.y * .042));
var strata = .5 + .5 * sin(p.y * .42 + 2.1 * fb(q * .06));
var cover = band(.18, .66, N.y + .42 * (cl - .5) + .18 * N.z);
var grove = band(.28, .68, n(q * .028));
var plainFloor = 1. - band(4., 12., p.y);
  
var foliage = mix(vec3f(.018, .058, .020), vec3f(.135, .215, .062), cl * cl + .22 * fb(q * .07));
  foliage = mix(foliage, vec3f(.155, .205, .072), plainFloor * (.68 - .58 * grove));
  
var paleLime = vec3f(.52, .49, .42);
var darkDrip = vec3f(.12, .135, .13);
var stone = mix(darkDrip, paleLime, band(.22, .78, drip) * (.78 + .22 * strata));
  return mix(stone, foliage, max(cover, plainFloor));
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
  
var zenith = vec3f(.12, .28, .50);
var horizon = mix(vec3f(.74, .82, .84), vec3f(.98, .85, .66), pow(s, 2.5));
var c = mix(horizon, zenith, pow(sat(y), .48));
  c += vec3f(.50, .34, .16) * pow(s, 6.) * (1. - .55 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.70, 1.40) + vec2f(24., 9.);
var cloud = .68 * fb(q * .74) + .22 * fb(q * 3.1) + .10 * n(q * 11.);
var vapor = band(.46, .70, cloud) * band(.01, .16, y);
var cDark = mix(vec3f(.50, .58, .66), vec3f(.78, .72, .64), pow(s, 2.5));
var cLit = vec3f(1.25, 1.14, .95);
  c = mix(c, mix(cDark, cLit, band(.46, .68, cloud) * (.55 + .45 * pow(s, 2.))), vapor * .90);
  c += vec3f(.62, .44, .22) * pow(s, 26.) + vec3f(3.0, 2.4, 1.7) * band(.99965, .99995, s);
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
var sun = normalize(select(select(SUN, vec3f(.8, .17, .4), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.; var ceiling = 158.;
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

var sunCol =select(vec3f(2.25, 1.68, 1.12), vec3f(1.55, 1.50, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.24, .34, .48);
var bounceCol = vec3f(.14, .16, .09);
var hazeBase = mix(vec3f(.56, .66, .74), sky(vec3f(v.x, .04, v.z), sun) * .88, .55);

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
    albedo *=
        .88 + .20 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));
    albedo *= 1. + .38 * band(.42, .89, normal.y) * clasts(q, .34, footprint);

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
    if (p.y < 9.) {
var distanceToSun = 32.; var bark: f32;
var leafNormal: vec3f;
      if (trees(p + .06 * sun, sun, &distanceToSun, &leafNormal, &bark))
        {vis *= mix(.36, 1., band(390., 510., t));}
    }
var nd = max(dot(normal, sun), 0.);
var illum = skyAmb * (.45 + .55 * normal.y) + bounceCol * (.5 - .5 * normal.y) +
                 sunCol * nd * vis;
    color = albedo * illum;

    
var valleyMist = band(130., 460., t) * (1. - exp(-max(0., t - 110.) * .0022)) *
                       exp(-max(0., ground - 6.) * .032) * .62;
var distHaze = 1. - exp(-max(0., t - 90.) / HAZE);
var mistCol = mix(vec3f(.68, .74, .78), vec3f(.92, .84, .70), pow(max(dot(v, sun), 0.), 3.));
    color = mix(color, mistCol, sat(valleyMist));
    color = mix(color, hazeBase, distHaze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

var leafNormal: vec3f;
var wood: f32; var treeT =select(FAR, t, hit);
  if (trees(eye, v, &treeT, &leafNormal, &wood)) {
var leaf = eye + treeT * v;
var fleck = fb(leaf.xz * 3.7 + leaf.y * .91);
var pigment = mix(vec3f(.025, .072, .022), vec3f(.165, .235, .062), fleck);
    pigment = mix(pigment, vec3f(.105, .075, .045), wood);
var wrap = sat((dot(leafNormal, sun) + .35) / 1.35);
var light = max(0., dot(leafNormal, sun));
var shelter = 1.;
    for (var i: i32 = 0; i < 8; i = i + 1) {
var reach = 1.2 * exp2(f32(i));
var a = leaf + reach * sun;
      shelter = min(shelter, band(-.5, .5, a.y - height(a.xz)));
    }
var sss = pow(sat(dot(v, sun)), 3.) * (1. - wood) * (.3 + .7 * shelter);
var lit = pigment * (skyAmb * (.55 + .45 * leafNormal.y) +
                          shelter * sunCol * (.14 + .86 * mix(wrap, light, wood))) +
               pigment * vec3f(1.4, 1.8, .55) * sss * .85;
var valleyMist = band(130., 460., treeT) * (1. - exp(-max(0., treeT - 110.) * .0022)) *
                       exp(-max(0., leaf.y - 6.) * .032) * .62;
var mistCol = mix(vec3f(.68, .74, .78), vec3f(.92, .84, .70), pow(max(dot(v, sun), 0.), 3.));
    lit = mix(lit, mistCol, sat(valleyMist));
    lit = mix(lit, hazeBase, 1. - exp(-max(0., treeT - 90.) / HAZE));
var reveal = 1. - band(390., 510., treeT);
    if (u.debug_mode == 0)
      {color = mix(color, lit, reveal);}
    if (u.debug_mode == 1)
      {color = leafNormal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(0., .85, treeT / FAR);}
  }
  if (u.debug_mode == 0)
    {color = aces(color * 1.05);}
  return present(color);
}
