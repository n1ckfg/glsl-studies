// Ported from terrain/lib/24_tepui_cloud_forest.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-24-tepui-cloud-forest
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

const UNIT = 9.0; const FAR = 1200.0; const SLOPE = 9.0; const HAZE = 540.0;
const EYE = vec3f(-83.0, 33.0, -180.0);
const LOOK = vec3f(2.0, 27.0, -14.0);
const CLOSE = vec3f(-28.0, 24.5, -92.0);
const CLOOK = vec3f(6.0, 34.0, -14.0);
const REVERSE = vec3f(97.0, 24.0, -82.0);
const RLOOK = vec3f(6.0, 29.0, -12.0);

const SUN = vec3f(-0.74, 0.45, -0.50);

fn edge(p: vec2f) -> f32 {
var a = abs((p - vec2f(6., 40.)) / vec2f(118., 56.));
  return (pow(pow(a.x, 4.) + pow(a.y, 4.), .25) - 1.) * 48. + 3.6 * sin(.11 * p.x) +
         2.4 * n(p * .18);
}
fn chute(p: vec2f) -> f32 { return abs(p.x - 5. - 1.4 * sin(p.y * .091)); }

fn height(p: vec2f) -> f32 {
var d = edge(p);
var talus = exp(-sq((d - 12.) / 29.));
  
var joint1 = abs(fract(p.x * .088 + p.y * .025 + .16 * n(p * .13)) - .5);
var joint2 = abs(fract(p.x * .041 - p.y * .052 + .14 * n(p * .09)) - .5);
var fault = 3.4 * exp(-joint1 * 12.) + 2.2 * exp(-joint2 * 10.) + 3.2 * fb(p * .26);
var wall = 1. - band(-3.5, 6.4, d + fault);
  
var strata = .55 * sin(wall * 18. + fb3(p * .07) * 2.2) * wall * (1. - wall) * 4.0;
var fan = talus * (15. + 10. * fb(p * .092));
  
var base = 5.5 * fb(p * .042) + fan + 16. * fb(p * .024) * band(14., 56., d);
  
var rockTop = base + wall * (56. + 4.5 * fb(p * .075)) + strata +
                  2.4 * ridge(p * vec2f(.30, .20)) * band(.1, .6, wall) -
                  2.1 * exp(-sq(chute(p) / 2.9));
var course = (1. - band(.70, 2.4, chute(p))) * band(-11., -7.5, p.y) * (1. - band(15., 25., p.y));
  return mix(rockTop, min(rockTop, 65.5 + .039 * (p.y + 7.)), course);
}

fn fallingSheet(o: vec3f, v: vec3f, limit: f32, t: ptr<function, f32>, alpha: ptr<function, f32>) -> bool {
var lipZ = -6.4;
var lipX = 5. + 1.4 * sin(lipZ * .091);
var top = height(vec2f(lipX, lipZ)) + .16;
var dz = o.z - lipZ;
var A = .22 * v.z * v.z; var B = v.y + .44 * dz * v.z; var C = o.y - top + .22 * dz * dz;
var disc = B * B - 4. * A * C;
  (*t) = limit;
  (*alpha) = 0.;
  if (disc < 0. || A < .00001)
    {return false;}
  for (var k: i32 = 0; k < 2; k = k + 1) {
var at = (-B + (select(1., -1., k == 0)) * sqrt(disc)) / (2. * A);
    if (at <= .01 || at >= (*t))
      {continue;}
var p = o + v * at;
var drop = top - p.y;
    if (p.z > lipZ || p.y < 11. || drop < 0.)
      {continue;}
var spread = 1.05 + .022 * drop;
var lateral = abs(p.x - lipX - .015 * drop);
var strand = .62 * fb(vec2f(p.x * 3.1 + .05 * p.y, p.y * .22)) +
                   .38 * n(vec2f(p.x * 7.5, p.y * .45));
var cover = 1. - band(spread * (.42 + .32 * strand), spread * (.92 + .52 * strand), lateral);
    if (cover < .02)
      {continue;}
    (*t) = at;
    (*alpha) = sat(cover * (.68 + .38 * strand));
  }
  return (*t) < limit;
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var y = p.y;
var d = edge(q);
  
var bed = fb(vec2f(y * .48 + q.x * .03, q.y * .10));
var fineBed = n(vec2f(y * 2.2, q.x * .08 + q.y * .08));
var pinkQuartz = vec3f(.34, .215, .155);
var warmOchre = vec3f(.28, .20, .135);
var darkSlate = vec3f(.075, .062, .054);
var rock = mix(darkSlate, mix(warmOchre, pinkQuartz, fineBed), .25 + .75 * bed);
  
var streak = band(.48, .82, fb(vec2f(q.x * .24 + q.y * .24, y * .022)));
var cliffMask = 1. - band(.35, .78, N.y);
  rock *= mix(1., .36, streak * cliffMask * .82);
  
var cover = band(.56, .88, N.y) * band(.14, .56, fb(q * .14));
var jungleFloor = mix(vec3f(.024, .078, .028), vec3f(.082, .148, .036), fb(q * .42));
  
var summitMoss = mix(vec3f(.048, .112, .032), vec3f(.145, .178, .045), fb(q * .35));
var veg = mix(jungleFloor, summitMoss, band(48., 68., y));
  return mix(rock, veg, cover);
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.075, .21, .48);
var horizon = vec3f(.66, .78, .82);
var c = mix(horizon, zenith, pow(sat(y), .50));
  c += vec3f(.48, .32, .14) * pow(s, 5.5) * (1. - .55 * sat(y));
  
var q = v.xz / (y + .065);
  q = R * q * vec2f(.65, 1.32) + vec2f(44., 6.);
var cBase = .60 * fb(q * .82) + .28 * fb(q * 2.4 + 4.1) + .12 * n(q * 7.8);
var cLit = .60 * fb((q + sun.xz * .14) * .82) + .28 * fb((q + sun.xz * .14) * 2.4 + 4.1);
var vapor = band(.40, .68, cBase) * band(.01, .16, y);
var rimLit = sat(.45 + 1.8 * (cBase - cLit) + .45 * pow(s, 2.));
var cloudShadow = vec3f(.36, .46, .58);
var cloudSun = vec3f(1.24, 1.12, .95);
  c = mix(c, mix(cloudShadow, cloudSun, rimLit), vapor * .90);
  c += vec3f(.55, .36, .16) * pow(s, 28.) + vec3f(2.8, 2.3, 1.65) * band(.9996, .99995, s);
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
var stride = max(.035, (mid + halfSpan - nearT) / 11.);
  for (var j: i32 = 0; j < 12; j = j + 1) {
    if (at >= farT)
      {break;}
    radial = b + at * a;
    pos = o + v * at;
var field = pos.xz * .95 + pos.y * vec2f(.35, -.52);
var clump = .58 * n(field * 1.4 + seed * 11.) + .42 * n((pos.xy + pos.z * .42) * 3.8 + seed);
var micro = (1. - band(55., 165., at)) * (n(field * 9.5) - .5);
var rH = length(radial.xz);
var az = atan2(radial.z, radial.x);
var lobe = .5 + .5 * cos(az * 5. + seed * 7. + 1.5 * radial.y);
var fill = 1. - dot(radial, radial) - .32 * (1. - lobe) * rH;
    if (fill > .24 + (clump - .45) * 1.25 + micro * .42) {
      found = true;
      leaves = clump + .48 * micro;
      break;
    }
    at += stride;
  }
  if (!found)
    {return;}

var g = radial / radii;
  g.y -= dot(lean, g.xz);
var f = pos.xz + pos.y * vec2f(.47, -.73);
  (*norm) = normalize(normalize(g) + vec3f(0., .32, 0.) +
                   1.65 * vec3f(n(f * 3.8 + 8.) - .5, n(pos.xy * 3.2) - .5, n(f * 3.5 + 19.) - .5));
var outer = sat(.55 * length(radial) + .45 * (radial.y * .5 + .5));
var tipCol = albedo * vec3f(1.30, 1.38, .84);
  (*pigment) = mix(albedo * .48, tipCol, outer) * (.55 + .85 * sat(leaves));
  (*occl) = sat(.26 + .74 * outer);
  (*matId) = 2;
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
var rings = vec2f(angle * 14. + 1.2 * n(pos.xz * .6), pos.y * .7);
var furrow = band(.38, .66, .6 * n(rings) + .4 * n(rings * 2.5));
var tang = normalize(cross(axis, az));
  (*norm) = normalize(az - k * axis + tang * (n(rings + vec2f(.08, 0)) - n(rings - vec2f(.08, 0))) * 3.2);
  (*pigment) = bark * (.36 + .75 * furrow);
  (*occl) = .55 + .45 * furrow;
  (*matId) = 1;
  (*t) = at;
}

fn contact(q: vec2f, y: f32) -> f32 {
var id = floor(q / 9.5);
var rand = hash2(id + 13.);
var seed = hash(id + 31.);
var root = (id + .16 + .68 * rand) * 9.5;
var h = 10. + 15. * seed;
var prob = band(1.5, 8.5, edge(root)) * (.88 + .12 * n(root * .055));
  if (hash(id + 57.) >= prob)
    {return 0.;}
var reach = 7.2;
var d = length(q - root);
  return (1. - band(.12 * reach, reach, d)) * (.78 + .22 * n(q * 1.4));
}

fn visitStand(o: vec3f, v: vec3f, id: vec2f, t: ptr<function, f32>, norm: ptr<function, vec3f>, pigment: ptr<function, vec3f>, matId: ptr<function, i32>, occl: ptr<function, f32>) {
var rand = hash2(id + 13.);
var seed = hash(id + 31.);
var root = (id + .16 + .68 * rand) * 9.5;
var rel = root - o.xz;
var vv = dot(v.xz, v.xz); var proj = dot(rel, v.xz) / max(vv, .0000001);
var boundR = 9.5 * .96;
var ds = boundR * boundR - dot(rel - proj * v.xz, rel - proj * v.xz);
  if (ds < 0.)
    {return;}
var reach = sqrt(ds / max(vv, .0000001));
var start = max(0., proj - reach); var end = min((*t), proj + reach);
  if (start > end || start > 300.0)
    {return;}
var stand = n(root * .032 + 8.);
var h = 10. + 16. * seed * (.65 + .35 * n(root * .045));
var prob = band(1.5, 8.5, edge(root)) * (.90 + .10 * n(root * .055));
  if (hash(id + 57.) >= prob)
    {return;}

var base = height(root);
var low = o.y + v.y * start; var high = o.y + v.y * end;
  if (min(low, high) < base + h * 1.18 && max(low, high) > base - .55) {
var origin = vec3f(root.x, base, root.y);
    
var w = 5.4 * (.55 + .62 * sqrt(seed));
var bark = mix(vec3f(.12, .088, .052), vec3f(.18, .145, .095), hash(id + 7.));
    
var leafA = vec3f(.024, .095, .034);
var leafB = vec3f(.085, .172, .042);
var leafC = vec3f(.145, .185, .048);
var leaf = mix(mix(leafA, leafB, stand), leafC, band(.55, .95, hash(id + 41.)));

var bend = (rand - .5) * .12;
var r = h * .034;
var baseP = origin - vec3f(0., .7, 0.);
var join = origin + vec3f(bend.x * h, h * .34, bend.y * h);
    if (start < 130.) {
      limb(o, v, baseP, join, r * 1.28, r * .62, bark, t, norm, pigment, matId, occl);
    }
var leader = join + vec3f(bend.x * h * .28, h * .42, bend.y * h * .28);
    if (start < 130.) {
      limb(o, v, join, leader, r * .68, r * .14, bark, t, norm, pigment, matId, occl);
    }

var arms =select(5, 8, start < 95.);
    for (var j: i32 = 0; j < 8; j = j + 1) {
      if (j >= arms)
        {break;}
var z = f32(j); var u = (z + .35) / f32(arms);
var az = z * 2.399 + seed * 5.1 + .55 * hash(id + z);
var side = vec2f(cos(az), sin(az)); var perp = vec2f(-side.y, side.x);
var f = hash(id - z + 9.);
var cy = h * (.54 + .38 * u + .10 * f);
var arm = w * (.62 + .36 * f) * (1. - .32 * u);
var joint = mix(join, leader, u);
var elbow = joint + vec3f(side.x * arm * .58, (cy - joint.y + base) * .45, side.y * arm * .58);
var tip = origin + vec3f(side.x * arm, cy, side.y * arm);
      if (start < 85.) {
        limb(o, v, joint, elbow, r * .44, r * .20, bark * .92, t, norm, pigment, matId, occl);
        limb(o, v, elbow, tip, r * .21, .020, bark, t, norm, pigment, matId, occl);
      }
var sprays =select(2, 3, start < 115.);
      for (var k: i32 = 0; k < 3; k = k + 1) {
        if (k >= sprays)
          {break;}
var K = f32(k);
var endP = mix(elbow, tip, .58 + .20 * K);
        let _sw2 = perp * (K - 1.0) * arm * .30; endP = vec3f(endP.x + _sw2.x, endP.y, endP.z + _sw2.y);
        endP.y += h * .045 * (hash(id - z - K) - .5);
        
var radii = vec3f(w * (.38 + .12 * f), h * .155 * (.75 + .35 * f), w * (.36 + .10 * seed));
        part(o, v, endP, radii, side * .22, leaf * (.68 + .55 * hash(id + z * .7 + K)), seed + K, t, norm, pigment, matId, occl);
      }
    }
    
    if (start < 155.) {
var underC = origin + vec3f(bend.x * 2.5, h * .24, bend.y * 2.5);
      part(o, v, underC, vec3f(w * .72, h * .22, w * .72), vec2f(0.), leaf * .76, seed + 4.3, t, norm, pigment, matId, occl);
    }
  }
}

fn trees(o: vec3f, v: vec3f, limit: f32, t: ptr<function, f32>, norm: ptr<function, vec3f>, pigment: ptr<function, vec3f>, matId: ptr<function, i32>, occl: ptr<function, f32>) -> bool {
  (*t) = limit;
  (*norm) = vec3f(0, 1, 0);
  (*pigment) = vec3f(0);
  (*matId) = 1;
  (*occl) = 1.;
let cell = 9.5;
var dir = vec2f(select(1., -1., v.x < 0.),select(1., -1., v.z < 0.)) * max(abs(v.xz), vec2f(.00001));
var id = floor(o.xz / cell); var sg = sign(dir); var next = ((id + step(vec2f(0), sg)) * cell - o.xz) / dir; var delta = cell / abs(dir);
  for (var j: i32 = -1; j <= 1; j = j + 1)
    {for (var k: i32 = -1; k <= 1; k = k + 1)
      {visitStand(o, v, id + vec2f(f32(k), f32(j)), t, norm, pigment, matId, occl);}}
  for (var j: i32 = 0; j < 78; j = j + 1) {
var entry = min(next.x, next.y);
    if (entry >= min((*t), 300.0))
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

fn cloudBelt(eye: vec3f, v: vec3f, maxT: f32, sun: vec3f) -> vec3f {
var startT = 28.;
var endT = min(maxT, 340.);
  if (endT <= startT)
    {return vec3f(0);}
var cosT = dot(v, sun);
var g = .62;
var hg = (1. - g * g) / (4. * 3.14159 * pow(max(.06, 1. + g * g - 2. * g * cosT), 1.5));
var sunWarm = vec3f(1.38, 1.06, .72);
var mistAmb = vec3f(.34, .48, .58);

var accum = vec3f(0);
var trans = 1.;
let STEPS = 7;
var dt = (endT - startT) / f32(STEPS);
  for (var i: i32 = 0; i < STEPS; i = i + 1) {
var s = startT + (f32(i) + .5) * dt;
var p = eye + v * s;
var dEdge = edge(p.xz);
    
var waist = exp(-sq((p.y - 34.) / 9.5)) * exp(-sq((dEdge - 8.) / 32.));
var wisps = band(.34, .72, fb3(p.xz * .022 + vec2f(p.y * .04, -3.)));
var dens = waist * wisps * .0095;
    
var plume = exp(-sq((p.x - 5.5) / 14.) - sq((p.z + 18.) / 14.) - sq((p.y - 19.) / 11.));
    dens += plume * (.016 + .018 * wisps);
    
var valley = exp(-sq((p.y - 14.) / 10.)) * band(110., 260., s) * .0024 * wisps;
    dens += valley;

var scatter = mistAmb + sunWarm * (.32 + 1.15 * hg);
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

var sunCol =select(vec3f(2.20, 1.66, 1.12), vec3f(1.55, 1.50, 1.40), u.light_mode == 1);
var skyAmb = vec3f(.24, .36, .48);
var bounceCol = vec3f(.14, .13, .08);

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

var grain = fb(q / (UNIT * .027));
var bumpScale = UNIT * .025;
var b = q / bumpScale + vec2f(p.y / bumpScale * .65, 0.);
var fade = 1. - band(.12, .8, footprint / bumpScale);
    normal = normalize(
        normal +
        fade * .24 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .86 + .22 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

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
    if (vis > .01 && trees(p + normal * max(.08, e * .65), sun, 38., &treeDist, &treeN, &treeC, &tmat, &tocc))
      {vis *= .20;}

var nd = max(dot(normal, sun), 0.);
var shelter = contact(q, ground);
var illum = skyAmb * (.45 + .55 * normal.y) * (1. - .62 * shelter) +
                 bounceCol * (.5 - .5 * normal.y) + sunCol * nd * vis;
    color = albedo * illum;

var bedWet = (1. - band(.46, 2.8, chute(q))) * band(-56., -38., q.y) * (1. - band(1., 7., q.y));
    color = mix(color, vec3f(.038, .112, .118) * (.60 + .55 * vis), bedWet * (.38 + .42 * normal.y));

    
var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.38, .54, .64), sky(vec3f(v.x, .035, v.z), sun) * .84, .58);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

var waterT: f32; var waterAlpha: f32;
  if (fallingSheet(eye, v, select(FAR, t, hit), &waterT, &waterAlpha)) {
var pos = eye + waterT * v;
var strand = fb(pos.xy * vec2f(2.8, .24));
var white = mix(vec3f(.62, .76, .82), vec3f(1.38, 1.32, 1.18), strand);
    if (u.debug_mode == 0)
      {color = mix(color, white, waterAlpha);}
    if (u.debug_mode == 2)
      {color = vec3f(0., 1., waterT / FAR);}
    t = waterT;
    primaryT = waterT;
    hit = true;
  }

var treeDist: f32; var treeOccl = 1.;
var treeN: vec3f; var treeC: vec3f;
var treeMat = 1;
  if (trees(eye, v, select(FAR, t, hit), &treeDist, &treeN, &treeC, &treeMat, &treeOccl)) {
    primaryT = treeDist;
var pos = eye + v * treeDist;
var diffuse = max(0., dot(treeN, sun));
var wrapDiff = sat((dot(treeN, sun) + .35) / 1.35);
var shadow = 1.;
    for (var j: i32 = 1; j <= 6; j = j + 1) {
var reach = f32(j * j) * .95;
var a = pos + sun * reach;
      if (a.y < height(a.xz)) {
        shadow = .15;
        break;
      }
    }
var shadeT: f32; var socc: f32;
var shadeN: vec3f; var shadeC: vec3f;
var smat: i32;
    if (trees(pos + treeN * .06 + sun * .14, sun, 22., &shadeT, &shadeN, &shadeC, &smat, &socc))
      {shadow *= .36;}

var backLit = pow(sat(dot(v, sun)), 3.0) * (select(0., 1., treeMat == 2));
var sss = treeC * vec3f(1.5, 1.85, .55) * backLit * (.35 + .65 * shadow) * .95;
var amb = skyAmb * (.52 + .48 * treeN.y) * treeOccl + bounceCol * (.5 - .5 * treeN.y) * .6;
var dTerm =select(diffuse, wrapDiff, treeMat == 2);
    color = treeC * (amb + shadow * sunCol * (.08 + .92 * dTerm) * treeOccl) + sss;

var haze = 1. - exp(-treeDist / HAZE);
var fogCol = mix(vec3f(.38, .54, .64), sky(vec3f(v.x, .035, v.z), sun) * .84, .58);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = treeN * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(0., .5, treeDist / FAR);}
  }

  if (u.debug_mode == 0) {
    color += cloudBelt(eye, v, primaryT, sun);
    color = aces(color * 1.15);
  }
  return present(color);
}
