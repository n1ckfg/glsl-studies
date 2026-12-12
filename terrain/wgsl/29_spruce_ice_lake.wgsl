// Ported from terrain/lib/29_spruce_ice_lake.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-29-spruce-ice-lake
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
fn ridge(p: vec2f) -> f32 { return 1. - abs(2. * fb(p) - 1.); }

const UNIT = 5.0; const FAR = 760.0; const SLOPE = 2.7; const HAZE = 640.0;
const EYE = vec3f(-33.0, 5.8, -39.0);
const LOOK = vec3f(7.0, 2.2, 18.0);
const CLOSE = vec3f(-29.0, 2.1, -26.0);
const CLOOK = vec3f(4.0, 2.2, 12.0);
const REVERSE = vec3f(35.0, 9.0, 49.0);
const RLOOK = vec3f(-6.0, 3.0, -8.0);

const SUN = vec3f(-0.74, 0.29, -0.60);

fn shore(p: vec2f) -> f32 {
var a = (p - vec2f(4., 3.)) * vec2f(.76, 1.);
  return length(a) - 29. + 3.4 * sin(p.x * .125) + 2.4 * n(p * .19);
}
fn substrate(p: vec2f) -> f32 {
var s = shore(p);
var base = -.48 + band(-2.2, 6.2, s) * (1.45 + 2.2 * fb(p * .15)) +
               band(4.5, 64., s) * (11. + 19. * fb(p * .034));
  
var peaks = band(56., 185., s) * (88. * sq(fb(p * .0075)) + 34. * ridge(p * vec2f(.016, .009)));
  return base + peaks;
}
fn height(p: vec2f) -> f32 { return max(.16, substrate(p)); }

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var y = p.y;
var s = shore(q);
var land = band(.04, .34, y - .16);
var drift = fb(q * vec2f(.24, .095));
var rim = band(-13., -1., s);

  
var deepIce = mix(vec3f(.028, .078, .115), vec3f(.14, .28, .35), rim * .85 + .22 * drift);
var crack1 = exp(-abs(q.y + .42 * q.x + 2.2 * sin(q.x * .13) - 3.) * 14.);
var crack2 = exp(-abs(q.x - .55 * q.y + 3. * sin(q.y * .16) - 6.) * 16.) * .75;
var cracks = sat(crack1 + crack2) * (1. - band(-4., 3., s));
var ice = mix(deepIce, vec3f(.62, .78, .86), cracks * .82);
var dust = band(.50, .72, drift + .24 * rim);
  ice = mix(ice, vec3f(.78, .85, .90), dust * .88);

  
var snow = mix(vec3f(.72, .80, .88), vec3f(.94, .96, .98), drift);
var rockFace = (1. - band(.48, .78, N.y)) * band(18., 46., y);
var granite = mix(vec3f(.11, .125, .145), vec3f(.24, .25, .265), fb(q * .18));
var landCol = mix(snow, granite, rockFace * .90);
  return mix(ice, landCol, land);
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.048, .135, .34);
var horizon = vec3f(.74, .68, .70);
var c = mix(horizon, zenith, pow(sat(y), .46));
  c += vec3f(.72, .38, .18) * pow(s, 4.5) * (1. - .55 * sat(y));

var q = v.xz / (y + .065);
  q = R * q * vec2f(.72, 1.40) + vec2f(58., 1.);
var cloud = .64 * fb(q * .68) + .24 * fb(q * 2.4 + 3.) + .12 * n(q * 8.5);
var cLit = .64 * fb((q + sun.xz * .12) * .68) + .24 * fb((q + sun.xz * .12) * 2.4 + 3.);
var vapor = band(.54, .70, cloud) * band(.01, .16, y);
var lit = sat(.45 + 1.8 * (cloud - cLit) + .45 * pow(s, 2.));
var cShadow = vec3f(.36, .44, .58);
var cSun = vec3f(1.32, .98, .76);
  c = mix(c, mix(cShadow, cSun, lit), vapor * .86);
  c += vec3f(.65, .38, .18) * pow(s, 24.) + vec3f(2.8, 2.1, 1.45) * band(.9996, .99995, s);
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
var stride = max(.025, (mid + halfSpan - nearT) / 11.);
  for (var j: i32 = 0; j < 12; j = j + 1) {
    if (at >= farT)
      {break;}
    radial = b + at * a;
    pos = o + v * at;
var field = pos.xz * 1.35 + pos.y * vec2f(.45, -.68);
var clump = .60 * n(field * 1.8 + seed * 13.) + .40 * n((pos.xy + pos.z * .4) * 5.0 + seed);
var micro = (1. - band(38., 110., at)) * (n(field * 12.2) - .5);
var rH = length(radial.xz);
var az = atan2(radial.z, radial.x);
var fan = .5 + .5 * cos(az * 7. + seed * 7. + 1.8 * radial.y);
var droop = radial.y + .28 * rH * rH - .10;
var fill = 1. - rH * rH - 1.9 * droop * droop - .44 * (1. - fan) * rH;
    if (fill > .32 + (clump - .44) * 1.45 + micro * .54) {
      found = true;
      leaves = clump + .52 * micro;
      break;
    }
    at += stride;
  }
  if (!found)
    {return;}

var g = radial / radii;
  g.y -= dot(lean, g.xz);
var gN = normalize(g);
var f = pos.xz + pos.y * vec2f(.47, -.73);
  (*norm) = normalize(gN + 2.1 * vec3f(n(f * 5.1 + 8.) - .5, n(pos.xy * 5.2) - .45, n(f * 4.7 + 19.) - .5));
var outer = sat(.55 * length(radial) + .45 * (radial.y * .5 + .5));
var needleCol = albedo * (.50 + .82 * sat(leaves) + .24 * n(pos.xy * 11.5 + pos.z * 2.1));
  
var snowCap = band(.10, .58, .72 * gN.y + .28 * (*norm).y + .28 * (leaves - .46)) * band(.25, .75, outer);
var snowCol = vec3f(.86, .90, .95) * (.82 + .20 * leaves);
  (*pigment) = mix(needleCol, snowCol, snowCap);
  (*occl) = sat(.26 + .74 * outer);
  (*matId) =select(2, 3, snowCap > .5);
  (*t) = at;
}

fn limb(o: vec3f, v: vec3f, foot: vec3f, tip: vec3f, r0: f32, r1: f32, bark: vec3f, t: ptr<function, f32>, norm: ptr<function, vec3f>, pigment: ptr<function, vec3f>, matId: ptr<function, i32>, occl: ptr<function, f32>) {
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
var rings = vec2f(angle * 18., pos.y * .45);
var furrow = band(.38, .65, .62 * n(rings) + .38 * n(rings * 2.8));
var tang = normalize(cross(axis, az));
  (*norm) = normalize(az - k * axis + tang * (n(rings + vec2f(.08, 0)) - n(rings - vec2f(.08, 0))) * 4.0);
  (*pigment) = bark * (.34 + .78 * furrow + .22 * n(pos.xy * 4. + pos.z));
  (*occl) = .52 + .48 * furrow;
  (*matId) = 1;
  (*t) = at;
}

fn contact(q: vec2f, y: f32) -> f32 {
var id = floor(q / 7.8);
var rand = hash2(id + 13.);
var seed = hash(id + 31.);
var root = (id + .16 + .68 * rand) * 7.8;
var stand = n(root * .037 + 8.);
var h = 3.5 + 12.8 * seed * seed;
var glade = band(7., 14., length(root - EYE.xz));
var prob = band(1.4, 5.4, shore(root)) * (.50 + .48 * band(.25, .66, stand)) * glade;
  if (hash(id + 57.) >= prob)
    {return 0.;}
var reach = min(3.4, h * .30);
var d = length(q - root);
  return (1. - band(.12 * reach, reach, d)) * (.77 + .23 * n(q * 1.5));
}

fn visitStand(o: vec3f, v: vec3f, id: vec2f, t: ptr<function, f32>, norm: ptr<function, vec3f>, pigment: ptr<function, vec3f>, matId: ptr<function, i32>, occl: ptr<function, f32>) {
var rand = hash2(id + 13.);
var seed = hash(id + 31.);
var root = (id + .16 + .68 * rand) * 7.8;
var rel = root - o.xz;
var vv = dot(v.xz, v.xz); var proj = dot(rel, v.xz) / max(vv, .0000001);
var boundR = 7.8 * .82;
var ds = boundR * boundR - dot(rel - proj * v.xz, rel - proj * v.xz);
  if (ds < 0.)
    {return;}
var reach = sqrt(ds / max(vv, .0000001));
var start = max(0., proj - reach); var end = min((*t), proj + reach);
  if (start > end || start > 225.0)
    {return;}

var stand = n(root * .037 + 8.);
var h = 3.5 + 12.8 * seed * seed;
var glade = band(7., 14., length(root - EYE.xz));
var prob = band(1.4, 5.4, shore(root)) * (.50 + .48 * band(.25, .66, stand)) * glade;
  if (hash(id + 57.) >= prob)
    {return;}

var base = height(root);
var low = o.y + v.y * start; var high = o.y + v.y * end;
  if (min(low, high) < base + h * 1.13 && max(low, high) > base - .48) {
var origin = vec3f(root.x, base, root.y);
var w = 7.8 * .28 * (.65 + .45 * seed);
var bark = vec3f(.10, .068, .048);
var leaf = mix(vec3f(.022, .064, .048), vec3f(.048, .105, .068), stand);
var tip = origin + vec3f((seed - .5) * .32, h, (rand.y - .5) * .55);
    limb(o, v, origin - vec3f(0, .45, 0), tip, .08 + .17 * seed, .016, bark, t, norm, pigment, matId, occl);

var count =select(14, 24, start < 72.);
    for (var j: i32 = 0; j < 24; j = j + 1) {
      if (j >= count)
        {break;}
var u = (f32(j) + .30) / f32(count);
var ang = f32(j) * 2.399 + seed * 6.28;
var side = vec2f(cos(ang), sin(ang));
var perp = vec2f(-side.y, side.x);
var len = w * (1. - .86 * u) * (.74 + .34 * hash(id + f32(j)));
var by = .10 + .87 * u;
var joint = mix(origin, tip, by);
var endP = joint + vec3f(side.x * len, -len * (.26 + .20 * seed), side.y * len);
      if (start < 52.)
        {limb(o, v, joint, endP, .045 + .038 * (1. - u), .012, bark, t, norm, pigment, matId, occl);}
var sprays =select(2, 3, start < 75.);
      for (var k: i32 = 0; k < 3; k = k + 1) {
        if (k >= sprays)
          {break;}
var f = .32 + .30 * f32(k);
var spray = mix(joint, endP, f);
        let _sw2 = perp * .18 * len * sin(f32(k) * 4.2 + ang); spray = vec3f(spray.x + _sw2.x, spray.y, spray.z + _sw2.y);
        part(o, v, spray, vec3f(.44 * len + .14, .19 * len + .11, .40 * len + .12), side * .22, leaf, seed + u + f32(k) * .3, t, norm, pigment, matId, occl);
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
let cell = 7.8;
var dir = vec2f(select(1., -1., v.x < 0.),select(1., -1., v.z < 0.)) * max(abs(v.xz), vec2f(.00001));
var id = floor(o.xz / cell); var sg = sign(dir); var next = ((id + step(vec2f(0), sg)) * cell - o.xz) / dir; var delta = cell / abs(dir);
  for (var j: i32 = -1; j <= 1; j = j + 1)
    {for (var k: i32 = -1; k <= 1; k = k + 1)
      {visitStand(o, v, id + vec2f(f32(k), f32(j)), t, norm, pigment, matId, occl);}}
  for (var j: i32 = 0; j < 72; j = j + 1) {
var entry = min(next.x, next.y);
    if (entry >= min((*t), 225.0))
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
var grade = 0.0; var ceiling = 110.0;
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

var sunCol =select(vec3f(2.25, 1.52, 1.05), vec3f(1.5, 1.48, 1.44), u.light_mode == 1);
var skyAmb = vec3f(.22, .34, .56);
var bounceCol = vec3f(.14, .18, .26);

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
var well = contact(q, ground);
    albedo = mix(albedo, vec3f(.10, .12, .11), band(.72, .96, well) * .72);

var grain = fb(q / (UNIT * .026));
var bumpScale = UNIT * .024;
var b = q / bumpScale + vec2f(p.y / bumpScale * .65, 0.);
var fade = 1. - band(.12, .8, footprint / bumpScale);
    normal = normalize(
        normal +
        fade * .22 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .88 + .18 * grain;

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
var treeDist: f32; var tocc: f32;
var treeN: vec3f; var treeC: vec3f;
var tmat: i32;
    if (vis > .01 && trees(p + normal * max(.08, e * .65), sun, 44., &treeDist, &treeN, &treeC, &tmat, &tocc))
      {vis *= .18;}

var nd = max(dot(normal, sun), 0.);
var illum = skyAmb * (.48 + .52 * normal.y) * (1. - .64 * well) +
                 bounceCol * (.5 - .5 * normal.y) + sunCol * nd * vis;
    color = albedo * illum;

    
var snowMask = band(.05, .35, substrate(q) - .16);
var halfV = normalize(sun - v);
var glint = pow(max(dot(normal, halfV), 0.), 48.) * band(.84, .98, n(q * 18. + v.xz * 6.)) *
                  vis * snowMask * .65;
    color += sunCol * glint;

    
var ice = 1. - band(.01, .30, substrate(q) - .16);
    if (ice > .001) {
var dust = band(.50, .72, fb(q * vec2f(.24, .095)) + .24 * band(-13., -1., shore(q)));
var wn = normalize(vec3f(.018 * (n(q * .69) - .5), 1., .015 * (n(q * .81 + 4.) - .5)));
var rv = reflect(v, wn);
var env = sky(rv, sun);
var rt: f32; var rocc: f32;
var rn: vec3f; var rc: vec3f;
var rmat: i32;
      if (trees(p + vec3f(0, .08, 0), rv, 110., &rt, &rn, &rc, &rmat, &rocc))
        {env = rc * (skyAmb * .9 + sunCol * .48 * max(0., dot(rn, sun)));}
var fres = .04 + .76 * pow(1. - abs(dot(v, wn)), 4.);
      color = mix(color, env, (1. - .86 * dust) * ice * fres);
    }

var haze = 1. - exp(-t / HAZE);
var lakeMist = (1. - exp(-t / 140.)) * exp(-max(0., ground - .5) * .18) * .22;
var fogCol = mix(vec3f(.50, .56, .68), sky(vec3f(v.x, .04, v.z), sun) * .84, .60);
    color = mix(color, fogCol, sat(haze + lakeMist));

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

var treeDist: f32; var treeOccl = 1.;
var treeN: vec3f; var treeC: vec3f;
var treeMat = 1;
  if (trees(eye, v, select(FAR, t, hit), &treeDist, &treeN, &treeC, &treeMat, &treeOccl)) {
var pos = eye + v * treeDist;
var diffuse = max(0., dot(treeN, sun));
var wrapDiff = sat((dot(treeN, sun) + .30) / 1.30);
var shadow = 1.;
    for (var j: i32 = 1; j <= 6; j = j + 1) {
var reach = f32(j * j) * .88;
var a = pos + sun * reach;
      if (a.y < height(a.xz)) {
        shadow = .16;
        break;
      }
    }
var shadeT: f32; var socc: f32;
var shadeN: vec3f; var shadeC: vec3f;
var smat: i32;
    if (trees(pos + treeN * .06 + sun * .1, sun, 26., &shadeT, &shadeN, &shadeC, &smat, &socc))
      {shadow *= .34;}

var amb = skyAmb * (.56 + .44 * treeN.y) * treeOccl + bounceCol * (.5 - .5 * treeN.y) * .7;
var dTerm =select(diffuse, wrapDiff, treeMat == 2);
    color = treeC * (amb + shadow * sunCol * (.10 + .90 * dTerm) * treeOccl);

var haze = 1. - exp(-treeDist / HAZE);
var fogCol = mix(vec3f(.50, .56, .68), sky(vec3f(v.x, .04, v.z), sun) * .84, .60);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = treeN * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(0., .5, treeDist / FAR);}
  }

  if (u.debug_mode == 0)
    {color = aces(color * 1.12);}
  return present(color);
}
