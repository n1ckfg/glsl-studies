// Ported from terrain/lib/25_lateritic_savanna.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-25-lateritic-savanna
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

const UNIT = 6.0; const FAR = 760.0; const SLOPE = 2.1; const HAZE = 780.0;
const EYE = vec3f(28.0, 5.2, 56.0);
const LOOK = vec3f(-4.0, 2.2, 0.0);
const CLOSE = vec3f(32.0, 2.1, 44.0);
const CLOOK = vec3f(14.0, 3.0, 18.0);
const REVERSE = vec3f(-20.0, 5.5, -35.0);
const RLOOK = vec3f(12.0, 2.2, 26.0);

const SUN = vec3f(-0.78, 0.34, -0.52);

fn wash(p: vec2f) -> f32 {
var w1 = abs(p.x - 7. * sin(p.y * .059) - p.y * .125);
var w2 = abs(p.x + .60 * p.y + 6. * sin(p.y * .044)) + max(0., -p.y) * .32;
  return min(w1, w2);
}
fn mound(p: vec2f) -> f32 {
var id = floor(p / 14.5);
var k = hash(id + 9.);
var a = fract(p / 14.5) - .29 - .40 * hash2(id);
var u = length(a * vec2f(5.8, 8.1));
var foot = sq(max(0., 1. - u));
var chimney = sq(max(0., 1. - length((a - vec2f(.024, -.014)) * vec2f(12.5, 11.5))));
var rib = abs(sin(atan2(a.y, a.x + .0001) * 4. + k * 6.));
  return (foot * (.48 + .65 * ridge(p * 1.9)) + .50 * chimney * mix(.55, 1., rib)) *
         (.65 + 1.15 * k) * band(.60, .78, hash(id + 17.));
}
fn height(p: vec2f) -> f32 {
  
var kopje = band(95., 260., length(p)) * (36. * sq(fb(p * .0085)) + 14. * ridge(p * .013));
  return kopje + 11.5 * fb(p * .016) + .92 * band(.45, 3.2, wash(p)) + mound(p) + .32 * n(p * .33);
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var w = wash(q);
var m = mound(q);
var grass = band(.62, 3.3, w) * (1. - band(.05, .36, m)) * band(.14, .54, fb(q * .082));

  
var laterite = mix(vec3f(.24, .068, .024), vec3f(.48, .175, .052), fb(q * .62));
var washSand = mix(vec3f(.36, .165, .062), vec3f(.54, .29, .125), fb(q * 1.4));
var dirt = mix(washSand, laterite, band(.2, 1.8, w));

  
var tuft = fb(q * vec2f(2.4, 1.05));
var dryGold = vec3f(.44, .31, .085);
var greenFlush = vec3f(.145, .195, .042);
var stalk = mix(greenFlush, dryGold, sat(.48 + .42 * tuft + .28 * (n(q * .09) - .4)));
  return mix(dirt, stalk * (.76 + .38 * tuft), grass);
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.062, .195, .44);
var horizon = vec3f(.80, .74, .58);
var c = mix(horizon, zenith, pow(sat(y), .48));
  c += vec3f(.65, .38, .13) * pow(s, 5.) * (1. - .55 * sat(y));

  
var q = v.xz / (y + .065);
  q = R * q * vec2f(.65, 1.32) + vec2f(48., 4.);
var cloud = .64 * fb(q * .55) + .24 * fb(q * 1.9 + 2.) + .12 * n(q * 7.5);
var cLit = .64 * fb((q + sun.xz * .14) * .55) + .24 * fb((q + sun.xz * .14) * 1.9 + 2.);
var vapor = band(.48, .68, cloud) * band(.01, .16, y);
var lit = sat(.42 + 2.1 * (cloud - cLit) + .45 * pow(s, 2.));
var cShadow = vec3f(.44, .48, .58);
var cSun = vec3f(1.30, 1.12, .86);
  c = mix(c, mix(cShadow, cSun, lit), vapor * .92);
  c += vec3f(.65, .40, .15) * pow(s, 26.) + vec3f(3.0, 2.3, 1.5) * band(.9996, .99995, s);
  return c;
}

fn lamina(o: vec3f, v: vec3f, c: vec3f, r: vec3f, lean: vec2f, seed: f32, lo: f32, hi: f32, leaf: vec3f, t: ptr<function, f32>, normal: ptr<function, vec3f>, albedo: ptr<function, vec3f>) -> bool {
var q = o - c;
var leader = normalize(vec3f(lean.x * .8 + .13 * cos(seed), 1., lean.y * .8 + .10 * sin(seed)));
var crossRay = cross(v, leader);
var rr = dot(crossRay, crossRay);
var hit = false;
  if (rr > .0001) {
var at = dot(cross(leader, q), crossRay) / rr;
var near = q + v * at;
var axial = dot(near, leader);
var delta = near - leader * axial;
    if (at >= lo && at < min(hi, (*t)) && abs(axial) < .86 * r.y && dot(delta, delta) < .012 * .012) {
      (*t) = at;
      (*normal) = normalize(delta + vec3f(.0001));
      (*albedo) = leaf * .22;
      hit = true;
    }
  }
  for (var j: i32 = 0; j < 18; j = j + 1) {
var J = f32(j); var k = hash(vec2f(seed * 19., J));
var phi = seed * 13.1 + 2.399 * J + .88 * k;
var heading = normalize(vec3f(cos(phi), (-.10 + .55 * k) * r.y / max(.12, r.x), sin(phi)));
var side = normalize(cross(heading, vec3f(.01, 1., 0.)));
var roll = 1.2 * (hash(vec2f(J, seed * 23.)) - .5);
    side = normalize(side + roll * cross(heading, side));
var plane = cross(side, heading);
var span = length(r * heading) * (.82 + .38 * k);
var root = leader * r.y * (-.75 + .088 * J);
var ro = q - root;
var den = dot(v, plane);
    if (abs(den) < .02)
      {continue;}
var at = -dot(ro, plane) / den;
    if (at < lo || at > hi || at >= (*t))
      {continue;}
var point = ro + at * v;
var u = dot(point, heading) / span;
    if (u < -.14 || u > 1.)
      {continue;}
var lateral = dot(point, side);
var wood = abs(lateral);
var fan = clamp(1. - sq(1.44 * u - .51), .04, 1.);
var blade = .10 * (.50 + .70 * k) * fan;
var along = (u + .10) * span / (.10 * .76) - abs(lateral) / (blade + .001) * .72 +
                  .48 * step(0., lateral) + .15 * sin(phi + u * 4.1);
var ellipse = sq((fract(along) - .5) * 2.12) + sq((wood / blade - .49) * 2.04);
var stem = wood < .009 * (1. - .77 * max(0., u));
    if (!stem && (ellipse > 1. || u < 0.))
      {continue;}
    (*t) = at;
    hit = true;
var tint = hash(vec2f(floor(along) + J, seed * 17.));
    (*normal) = normalize(plane + side * (.55 * sign(lateral) + .60 * (tint - .5)));
    if (dot((*normal), v) > 0.)
      {(*normal) = -(*normal);}
    (*albedo) =select(leaf * (.58 + .52 * tint + .16 * fan), leaf * .26, stem);
  }
  return hit;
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
  if (nearT < 18. + 10. * fract(seed * 7.17)) {
    if (lamina(o, v, center, radii, lean, seed, nearT, farT, albedo, t, norm, pigment)) {
      (*matId) = 2;
      (*occl) = .85;
    }
    return;
  }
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
var field = pos.xz * 1.35 + pos.y * vec2f(.45, -.65);
var clump = .60 * n(field * 1.8 + seed * 13.) + .40 * n((pos.xy + pos.z * .4) * 5.2 + seed);
var micro = (1. - band(38., 115., at)) * (n(field * 13.0) - .5);
var fill = 1. - dot(radial, radial);
    if (clump + .28 * micro < (.60 + .14 * (1. - fill)) &&
        fill > .24 + (clump - .43) * 1.55 + micro * .60) {
      found = true;
      leaves = clump + .54 * micro;
      break;
    }
    at += stride;
  }
  if (!found)
    {return;}

var g = radial / radii;
  g.y -= dot(lean, g.xz);
var f = pos.xz + pos.y * vec2f(.47, -.73);
  (*norm) = normalize(normalize(g) + vec3f(0., .28, 0.) +
                   2.2 * vec3f(n(f * 5.1 + 8.) - .5, n(pos.xy * 5.4) - .45, n(f * 4.7 + 19.) - .5));
var outer = sat(.45 * length(radial) + .55 * (radial.y * .5 + .5));
  (*pigment) = mix(albedo * .48, albedo * vec3f(1.25, 1.28, .85), outer) *
            (.56 + .78 * sat(leaves) + .24 * n(pos.xy * 11.8 + pos.z * 2.1));
  (*occl) = sat(.28 + .72 * outer);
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
var id = floor(q / 21.0);
var rand = hash2(id + 13.);
var seed = hash(id + 31.);
var root = (id + .18 + .64 * rand) * 21.0;
var stand = .75 * n(root * .031 + 8.) + .25 * hash(id + 76.);
var h = 3.8 + 6.8 * seed;
var prob = (.20 + .48 * band(.30, .65, stand)) * band(1.6, 5., wash(root));
  if (hash(id + 57.) >= prob)
    {return 0.;}
var reach = min(8.2, h * .55);
var d = length(q - root);
  return (1. - band(.12 * reach, reach, d)) * (.77 + .23 * n(q * 1.5));
}

fn visitStand(o: vec3f, v: vec3f, id: vec2f, t: ptr<function, f32>, norm: ptr<function, vec3f>, pigment: ptr<function, vec3f>, matId: ptr<function, i32>, occl: ptr<function, f32>) {
var rand = hash2(id + 13.);
var seed = hash(id + 31.);
var root = (id + .18 + .64 * rand) * 21.0;
var rel = root - o.xz;
var vv = dot(v.xz, v.xz); var proj = dot(rel, v.xz) / max(vv, .0000001);
var boundR = 21.0 * .82;
var ds = boundR * boundR - dot(rel - proj * v.xz, rel - proj * v.xz);
  if (ds < 0.)
    {return;}
var reach = sqrt(ds / max(vv, .0000001));
var start = max(0., proj - reach); var end = min((*t), proj + reach);
  if (start > end || start > 295.0)
    {return;}

var stand = .75 * n(root * .031 + 8.) + .25 * hash(id + 76.);
var h = 3.8 + 6.8 * seed;
var prob = (.20 + .48 * band(.30, .65, stand)) * band(1.6, 5., wash(root));
  if (hash(id + 57.) >= prob)
    {return;}

var base = height(root);
var low = o.y + v.y * start; var high = o.y + v.y * end;
  if (min(low, high) < base + h * 1.15 && max(low, high) > base - .50) {
var origin = vec3f(root.x, base, root.y);
    
var w = 21.0 * .32 * (.42 + .65 * sqrt(seed));
var bark = vec3f(.105, .072, .042);
var leaf = mix(vec3f(.078, .148, .028), vec3f(.195, .245, .052), stand);

var bend = (rand - .5) * .16;
var r = h * .038;
var baseP = origin - vec3f(0., .55, 0.);
var join = origin + vec3f(bend.x * h, h * .28, bend.y * h);
    limb(o, v, baseP, join, r * 1.28, r * .66, bark, t, norm, pigment, matId, occl);
var leader = join + vec3f(bend.x * h * .30, h * .34, bend.y * h * .30);
    limb(o, v, join, leader, r * .70, r * .14, bark, t, norm, pigment, matId, occl);

var arms =select(7, 10, start < 90.);
    for (var j: i32 = 0; j < 10; j = j + 1) {
      if (j >= arms)
        {break;}
var z = f32(j); var u = (z + .4) / f32(arms);
var az = z * 2.399 + seed * 5.1 + .65 * hash(id + z);
var side = vec2f(cos(az), sin(az)); var perp = vec2f(-side.y, side.x);
var f = hash(id - z + 9.);
      
var cy = h * (.76 + .12 * u + .07 * f);
var arm = w * (.62 + .36 * f) * (1. - .32 * u) * (.70 + .30 * seed);
var joint = mix(join, leader, u);
var elbow = joint + vec3f(side.x * arm * .58, (cy - joint.y + base) * .48, side.y * arm * .58);
var tip = origin + vec3f(side.x * arm, cy, side.y * arm);
      if (start < 105.) {
        limb(o, v, joint, elbow, r * .48, r * .22, bark * .91, t, norm, pigment, matId, occl);
        limb(o, v, elbow, tip, r * .23, .018, bark, t, norm, pigment, matId, occl);
      }
var sprays =select(2, 4, start < 80.);
      for (var k: i32 = 0; k < 4; k = k + 1) {
        if (k >= sprays)
          {break;}
var K = f32(k);
var endP = mix(elbow, tip, .62 + .13 * K);
        let _sw2 = perp * (K - 1.5) * arm * .24; endP = vec3f(endP.x + _sw2.x, endP.y, endP.z + _sw2.y);
        endP.y += h * .035 * (hash(id - z - K) - .5);
        if (start < 42.)
          {limb(o, v, elbow, endP, r * .14, .012, bark, t, norm, pigment, matId, occl);}
        
var radii = vec3f(w * (.30 + .10 * f), h * .068 * (.75 + .38 * f), w * (.28 + .08 * seed));
        part(o, v, endP, radii, side * .22, leaf * (.66 + .60 * hash(id + z * .7 + K)), seed + K, t, norm, pigment, matId, occl);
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
let cell = 21.0;
var dir = vec2f(select(1., -1., v.x < 0.),select(1., -1., v.z < 0.)) * max(abs(v.xz), vec2f(.00001));
var id = floor(o.xz / cell); var sg = sign(dir); var next = ((id + step(vec2f(0), sg)) * cell - o.xz) / dir; var delta = cell / abs(dir);
  for (var j: i32 = -1; j <= 1; j = j + 1)
    {for (var k: i32 = -1; k <= 1; k = k + 1)
      {visitStand(o, v, id + vec2f(f32(k), f32(j)), t, norm, pigment, matId, occl);}}
  for (var j: i32 = 0; j < 68; j = j + 1) {
var entry = min(next.x, next.y);
    if (entry >= min((*t), 295.0))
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

fn herbs(eye: vec3f, ray: vec3f, sun: vec3f, sunCol: vec3f, skyAmb: vec3f, p: vec3f, normal: vec3f, dist: f32, visibility: f32, color: ptr<function, vec3f>) {
  if (dist > 26. || normal.y < .52 || wash(p.xz) < 1.05 || mound(p.xz) > .14)
    {return;}
let pitch = .34;
var span = min(5.8, .90 / max(.12, -dot(ray, normal)));
var start = max(.01, dist - span);
var from_ = eye + ray * start;
var grid = R * from_.xz; var travel = R * ray.xz;
var id = floor(grid / pitch);
var dir = vec2f(select(1., -1., travel.x < 0.),select(1., -1., travel.y < 0.)) * max(vec2f(.00001), abs(travel));
var stepT = pitch / abs(dir);
var next = ((id + step(vec2f(0), dir)) * pitch - grid) / dir;
var first = dist - start;
var best = (*color);
  for (var stepIdx: i32 = 0; stepIdx < 24; stepIdx = stepIdx + 1) {
var seed = hash(id + 23.);
var cellCenter = transpose(R) * ((id + .25 + .50 * hash2(id)) * pitch);
    if (wash(cellCenter) > 1.15 && mound(cellCenter) < .12 && seed > .16) {
var g = height(cellCenter);
      for (var b: i32 = 0; b < 3; b = b + 1) {
var B = f32(b);
var ang = seed * 6.28 + B * 2.1 + hash(id + B * 7.);
var d = vec2f(cos(ang), sin(ang)); var side = vec2f(-d.y, d.x);
var bh = (.38 + .52 * seed) * (.70 + .40 * hash(id - B));
var denom = dot(ray.xz, side);
        if (abs(denom) < .04)
          {continue;}
var off = cellCenter - from_.xz + d * .06 * (B - 1.);
var at = dot(off, side) / denom;
        if (at <= 0. || at >= first)
          {continue;}
var hitP = from_ + ray * at;
var u = (hitP.y - g) / bh;
        if (u < 0. || u > 1.)
          {continue;}
var along = dot(hitP.xz - (cellCenter + d * .06 * (B - 1.)), d) - .22 * bh * u * u;
var w = .028 * (1. - .82 * u);
        if (abs(along) > w)
          {continue;}
        first = at;
var bn = normalize(vec3f(side.x, .32, side.y) * (select(-1., 1., denom < 0.)));
var bladeCol = mix(vec3f(.18, .155, .042), vec3f(.58, .42, .11), u * .75 + .25 * seed);
var back = pow(sat(dot(ray, sun)), 3.) * .9;
        best = bladeCol * (skyAmb * (.50 + .50 * bn.y) +
                           sunCol * visibility * (max(0., dot(bn, sun)) * .85 + .15 + back));
      }
    }
    if (next.x < next.y) {
      id.x += sign(dir.x);
      next.x += stepT.x;
    } else {
      id.y += sign(dir.y);
      next.y += stepT.y;
    }
  }
  (*color) = best;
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
var grade = 0.0; var ceiling = 84.0;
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

var sunCol =select(vec3f(2.35, 1.62, .96), vec3f(1.5, 1.46, 1.38), u.light_mode == 1);
var skyAmb = vec3f(.24, .34, .46);
var bounceCol = vec3f(.22, .12, .05);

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

var grain = fb(q / (UNIT * .026));
var bumpScale = UNIT * .024;
var b = q / bumpScale + vec2f(p.y / bumpScale * .65, 0.);
var fade = 1. - band(.12, .8, footprint / bumpScale);
    normal = normalize(
        normal +
        fade * .25 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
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
    if (vis > .01 && trees(p + normal * max(.08, e * .65), sun, 55., &treeDist, &treeN, &treeC, &tmat, &tocc))
      {vis *= .20;}

var nd = max(dot(normal, sun), 0.);
var shelter = contact(q, ground);
var illum = skyAmb * (.45 + .55 * normal.y) * (1. - .64 * shelter) +
                 bounceCol * (.5 - .5 * normal.y) + sunCol * nd * vis;
    color = albedo * illum;
    herbs(eye, v, sun, sunCol, skyAmb, p, normal, t, vis, &color);

var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.58, .50, .42), sky(vec3f(v.x, .04, v.z), sun) * .84, .58);
    color = mix(color, fogCol, haze);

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
var wrapDiff = sat((dot(treeN, sun) + .36) / 1.36);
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
    if (trees(pos + treeN * .06 + sun * .1, sun, 30., &shadeT, &shadeN, &shadeC, &smat, &socc))
      {shadow *= .32;}

var backLit = pow(sat(dot(v, sun)), 3.0) * (select(0., 1., treeMat == 2));
var sss = treeC * vec3f(1.55, 1.50, .55) * backLit * (.35 + .65 * shadow) * 1.05;
var amb = skyAmb * (.55 + .45 * treeN.y) * treeOccl + bounceCol * (.5 - .5 * treeN.y) * .8;
var dTerm =select(diffuse, wrapDiff, treeMat == 2);
    color = treeC * (amb + shadow * sunCol * (.10 + .90 * dTerm) * treeOccl) + sss;

var haze = 1. - exp(-treeDist / HAZE);
var fogCol = mix(vec3f(.58, .50, .42), sky(vec3f(v.x, .04, v.z), sun) * .84, .58);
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
