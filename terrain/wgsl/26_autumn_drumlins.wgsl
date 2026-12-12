// Ported from terrain/lib/26_autumn_drumlins.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-26-autumn-drumlins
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

const UNIT = 12.0; const FAR = 1400.0; const SLOPE = 2.1; const HAZE = 780.0;
const EYE = vec3f(-68.0, 26.0, -86.0);
const LOOK = vec3f(-4.0, 5.5, 28.0);
const CLOSE = vec3f(-48.0, 21.0, -70.0);
const CLOOK = vec3f(-6.0, 9.0, -14.0);
const REVERSE = vec3f(85.0, 32.0, 101.0);
const RLOOK = vec3f(-12.0, 3.5, 0.0);

const SUN = vec3f(-0.78, 0.36, -0.51);

fn drum(p: vec2f) -> f32 {
var a = R * p + vec2f(8. * sin(.011 * p.y) + 6. * n(p * .016), 12. * sin(.015 * p.x));
var k = floor(a.x / 56.);
var best = 0.;
  for (var j: i32 = -1; j <= 1; j = j + 1) {
var row = k + f32(j);
var along = a.y + hash(vec2f(row, 2)) * 134.;
var l = floor(along / 134.);
    for (var i: i32 = -1; i <= 1; i = i + 1) {
var id = vec2f(row, l + f32(i));
var d = vec2f(a.x - (row + .33 + .28 * hash(id)) * 56., along - (id.y + .5) * 134.);
      d.x -= .084 * d.y;
var sc = vec2f(24. + 7. * hash(id + 28.), 61. + 29. * hash(id + 17.));
var r = dot(d / sc, d / sc);
      best = max(best, (10. + 18. * hash(id + 4.)) * sq(max(0., 1. - r)));
    }
  }
  return best;
}

fn height(p: vec2f) -> f32 {
  return 2. + 12. * fb(p * .014) + band(135., 360., length(p)) * 68. * sq(fb(p * .007)) +
         drum(p) + 6. * fb(p * .023);
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var stand = fb(q * .028);
var patchCol = fb(q * .016 + 4.2);
var litter = band(.26, .68, n(q * .078)) * (.45 + .55 * stand);
var leaf = R * q * vec2f(8.3, 14.7);
var flakes = band(.40, .76, n(leaf)) * (1. - band(.04, .20, px));

var humus = vec3f(.075, .045, .022);
var goldLeaf = vec3f(.38, .195, .038);
var crimsonLeaf = vec3f(.28, .052, .024);
var duff = mix(humus, mix(goldLeaf, crimsonLeaf, band(.38, .72, patchCol)), .35 + .65 * flakes);

  
var meadowGreen = vec3f(.072, .125, .034);
var meadowGold = vec3f(.245, .178, .058);
var meadow = mix(meadowGreen, meadowGold, fb(q * .68));
  return mix(meadow, duff, litter);
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.068, .20, .46);
var horizon = vec3f(.72, .74, .76);
var c = mix(horizon, zenith, pow(sat(y), .50));
  c += vec3f(.58, .34, .12) * pow(s, 5.) * (1. - .55 * sat(y));
var q = v.xz / (y + .065);
  q = R * q * vec2f(.68, 1.38) + vec2f(52., 5.);
var cloud = .64 * fb(q * .74) + .24 * fb(q * 2.5 + 3.1) + .12 * n(q * 8.2);
var cLit = .64 * fb((q + sun.xz * .12) * .74) + .24 * fb((q + sun.xz * .12) * 2.5 + 3.1);
var vapor = band(.50, .70, cloud) * band(.01, .16, y);
var lit = sat(.45 + 1.9 * (cloud - cLit) + .4 * pow(s, 2.));
var cShadow = vec3f(.40, .48, .60);
var cSun = vec3f(1.26, 1.08, .84);
  c = mix(c, mix(cShadow, cSun, lit), vapor * .90);
  c += vec3f(.62, .38, .15) * pow(s, 26.) + vec3f(2.8, 2.2, 1.45) * band(.9996, .99995, s);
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
    if (at >= lo && at < min(hi, (*t)) && abs(axial) < .86 * r.y && dot(delta, delta) < .014 * .014) {
      (*t) = at;
      (*normal) = normalize(delta + vec3f(.0001));
      (*albedo) = leaf * .22;
      hit = true;
    }
  }
  for (var j: i32 = 0; j < 18; j = j + 1) {
var z = f32(j);
var a = z * 2.399 + seed * 11.;
var dir = normalize(vec3f(cos(a), .35 * sin(z + seed), sin(a)));
var side = normalize(cross(leader, dir));
var up = normalize(cross(side, dir));
var lc = c + dir * (.26 + .62 * hash(vec2f(seed, z))) * r + up * (.32 * (hash(vec2f(z, seed)) - .5)) * r.y;
var denom = dot(v, up);
    if (abs(denom) < .01)
      {continue;}
var at = dot(lc - o, up) / denom;
    if (at < lo || at >= min(hi, (*t)))
      {continue;}
var rel = o + v * at - lc;
var x = dot(rel, dir) / (.17 + .09 * hash(vec2f(z, seed + 3.)));
var y = dot(rel, side) / (.12 + .06 * hash(vec2f(seed + 7., z)));
    if (x * x + y * y < 1.) {
      (*t) = at;
      (*normal) =select(-up, up, denom < 0.);
      (*albedo) = leaf * (.78 + .44 * hash(vec2f(z, seed + 13.)));
      hit = true;
    }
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

  if (nearT < 24. &&
      lamina(o, v, center, radii, lean, seed, nearT, farT, albedo, t, norm, pigment)) {
    (*matId) = 2;
    (*occl) = .85;
    return;
  }

var at = nearT;
var radial = b + at * a; var pos = o + at * v;
var leaves = 0.;
var found = false;
var stride = max(.028, (mid + halfSpan - nearT) / 11.);
  for (var j: i32 = 0; j < 12; j = j + 1) {
    if (at >= farT)
      {break;}
    radial = b + at * a;
    pos = o + v * at;
var field = pos.xz * 1.15 + pos.y * vec2f(.42, -.64);
var clump = .58 * n(field * 1.6 + seed * 13.) + .42 * n((pos.xy + pos.z * .44) * 4.4 + seed);
var micro = (1. - band(38., 110., at)) * (n(field * 11.5) - .5);
var rH = length(radial.xz);
var az = atan2(radial.z, radial.x);
var lobe = .5 + .5 * cos(az * 5. + seed * 8. + 1.8 * radial.y);
var fill = 1. - dot(radial, radial) - .34 * (1. - lobe) * rH;
    if (fill > .24 + (clump - .44) * 1.32 + micro * .45) {
      found = true;
      leaves = clump + .50 * micro;
      break;
    }
    at += stride;
  }
  if (!found)
    {return;}

var g = radial / radii;
  g.y -= dot(lean, g.xz);
var f = pos.xz + pos.y * vec2f(.47, -.73);
  (*norm) = normalize(normalize(g) + vec3f(0., .24, 0.) +
                   1.75 * vec3f(n(f * 4.2 + 8.) - .5, n(pos.xy * 3.6) - .5, n(f * 3.9 + 19.) - .5));
var outer = sat(.55 * length(radial) + .45 * (radial.y * .5 + .5));
  (*pigment) = mix(albedo * .48, albedo * vec3f(1.22, 1.15, .92), outer) * (.56 + .86 * sat(leaves));
  (*occl) = sat(.25 + .75 * outer);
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
var rings = vec2f(angle * 16. + 1.3 * n(pos.xz * .65 + pos.y * .15), pos.y * .65);
var furrow = band(.38, .66, .6 * n(rings) + .4 * n(rings * 2.6));
var tang = normalize(cross(axis, az));
  (*norm) = normalize(az - k * axis + tang * (n(rings + vec2f(.08, 0)) - n(rings - vec2f(.08, 0))) * 3.6);
  (*pigment) = bark * (.34 + .76 * furrow);
  (*occl) = .52 + .48 * furrow;
  (*matId) = 1;
  (*t) = at;
}

fn contact(q: vec2f, y: f32) -> f32 {
var id = floor(q / 8.2);
var rand = hash2(id + 13.);
var seed = hash(id + 31.);
var root = (id + .16 + .68 * rand) * 8.2;
var h = 8. + 15. * seed;
var glade = band(15., 26., length(root - vec2f(-68., -86.)));
var prob = (.62 + .38 * band(.22, .72, n(root * .038))) * band(4., 16., height(root)) * glade;
  if (hash(id + 57.) >= prob)
    {return 0.;}
var reach = min(6.2, h * .44);
var d = length(q - root);
  return (1. - band(.10 * reach, reach, d)) * (.78 + .22 * n(q * 1.4));
}

fn autumnColor(root: vec2f, seed: f32) -> vec3f {
var site = fb(root * .018 + vec2f(3.1, -1.7));
var pick = fract(seed * 2.13 + site * .85);
var crimson = vec3f(.48, .055, .025);
var scarlet = vec3f(.58, .135, .022);
var amber = vec3f(.62, .295, .030);
var gold = vec3f(.64, .44, .042);
var russet = vec3f(.36, .135, .035);
var conifer = vec3f(.032, .088, .032);
  if (pick < .20)
    {return mix(crimson, scarlet, pick / .20);}
  if (pick < .46)
    {return mix(scarlet, amber, (pick - .20) / .26);}
  if (pick < .74)
    {return mix(amber, gold, (pick - .46) / .28);}
  if (pick < .88)
    {return mix(russet, amber * .82, (pick - .74) / .14);}
  return mix(conifer, vec3f(.065, .135, .038), (pick - .88) / .12);
}

fn visitStand(o: vec3f, v: vec3f, id: vec2f, t: ptr<function, f32>, norm: ptr<function, vec3f>, pigment: ptr<function, vec3f>, matId: ptr<function, i32>, occl: ptr<function, f32>) {
var rand = hash2(id + 13.);
var seed = hash(id + 31.);
var root = (id + .16 + .68 * rand) * 8.2;
var rel = root - o.xz;
var vv = dot(v.xz, v.xz); var proj = dot(rel, v.xz) / max(vv, .0000001);
var boundR = 8.2 * .98;
var ds = boundR * boundR - dot(rel - proj * v.xz, rel - proj * v.xz);
  if (ds < 0.)
    {return;}
var reach = sqrt(ds / max(vv, .0000001));
var start = max(0., proj - reach); var end = min((*t), proj + reach);
  if (start > end || start > 290.0)
    {return;}

var base = height(root);
var glade = band(15., 26., length(root - vec2f(-68., -86.)));
var prob = (.66 + .34 * band(.18, .68, n(root * .038))) * band(3.5, 14., base) * glade;
  if (hash(id + 57.) >= prob)
    {return;}

var h = 8.5 + 15.5 * seed * (.68 + .32 * n(root * .042));
var low = o.y + v.y * start; var high = o.y + v.y * end;
  if (min(low, high) < base + h * 1.18 && max(low, high) > base - .55) {
var origin = vec3f(root.x, base, root.y);
var w = 4.6 * (.52 + .64 * sqrt(seed));
var bark = mix(vec3f(.095, .076, .062), vec3f(.16, .135, .112), hash(id + 3.));
var leaf = autumnColor(root, seed);

var bend = (rand - .5) * .14;
var r = h * .034;
var baseP = origin - vec3f(0., .65, 0.);
var join = origin + vec3f(bend.x * h, h * .28, bend.y * h);
var leader = join + vec3f(bend.x * h * .30, h * .44, bend.y * h * .30);
    if (start < 125.) {
      limb(o, v, baseP, join, r * 1.28, r * .64, bark, t, norm, pigment, matId, occl);
      limb(o, v, join, leader, r * .70, r * .13, bark, t, norm, pigment, matId, occl);
    }

var arms =select(5, 8, start < 90.);
    for (var j: i32 = 0; j < 8; j = j + 1) {
      if (j >= arms)
        {break;}
var z = f32(j); var u = (z + .38) / f32(arms);
var az = z * 2.399 + seed * 5.1 + .62 * hash(id + z);
var side = vec2f(cos(az), sin(az)); var perp = vec2f(-side.y, side.x);
var f = hash(id - z + 9.);
var cy = h * (.50 + .42 * u + .10 * f);
var arm = w * (.58 + .38 * f) * (1. - .34 * u) * (.70 + .30 * seed);
var joint = mix(join, leader, u);
var elbow = joint + vec3f(side.x * arm * .58, (cy - joint.y + base) * .44, side.y * arm * .58);
var tip = origin + vec3f(side.x * arm, cy, side.y * arm);
      if (start < 85.) {
        limb(o, v, joint, elbow, r * .46, r * .21, bark * .92, t, norm, pigment, matId, occl);
        limb(o, v, elbow, tip, r * .22, .018, bark, t, norm, pigment, matId, occl);
      }
var sprays =select(2, 3, start < 110.);
      for (var k: i32 = 0; k < 3; k = k + 1) {
        if (k >= sprays)
          {break;}
var K = f32(k);
var endP = mix(elbow, tip, .60 + .18 * K);
        let _sw2 = perp * (K - 1.0) * arm * .28; endP = vec3f(endP.x + _sw2.x, endP.y, endP.z + _sw2.y);
        endP.y += h * .05 * (hash(id - z - K) - .5);
var radii = vec3f(w * (.36 + .12 * f), h * .18 * (.74 + .38 * f), w * (.34 + .10 * seed));
        part(o, v, endP, radii, side * .24, leaf * (.70 + .55 * hash(id + z * .7 + K)), seed + K, t, norm, pigment, matId, occl);
      }
    }
    
    if (seed > .32 && start < 115.) {
var off = (rand - .5) * 8.2 * .60 + vec2f(-1.1, .65);
var q = root + off;
var y = height(q);
var foot = vec3f(q.x, y - .18, q.y);
var ht = 2.0 + 3.8 * rand.y;
var top = foot + vec3f(off.x * .22, ht, off.y * .18);
      limb(o, v, foot, top, .035 + ht * .020, .014, bark, t, norm, pigment, matId, occl);
var sapCol = autumnColor(q, fract(seed + .37));
      for (var k: i32 = 0; k < 4; k = k + 1) {
var z = f32(k);
var side = vec2f(cos(z * 2.4 + seed), sin(z * 2.4 + seed));
var joint = mix(foot, top, .35 + .14 * z);
var endP = joint + vec3f(side.x * (.65 + .14 * z), ht * .32, side.y * (.65 + .14 * z));
        part(o, v, endP, vec3f(.75 + .18 * rand.x, ht * .24, .72), side * .35, sapCol * (.68 + .35 * rand.y), seed + z, t, norm, pigment, matId, occl);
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
let cell = 8.2;
var dir = vec2f(select(1., -1., v.x < 0.),select(1., -1., v.z < 0.)) * max(abs(v.xz), vec2f(.00001));
var id = floor(o.xz / cell); var sg = sign(dir); var next = ((id + step(vec2f(0), sg)) * cell - o.xz) / dir; var delta = cell / abs(dir);
  for (var j: i32 = -1; j <= 1; j = j + 1)
    {for (var k: i32 = -1; k <= 1; k = k + 1)
      {visitStand(o, v, id + vec2f(f32(k), f32(j)), t, norm, pigment, matId, occl);}}
  for (var j: i32 = 0; j < 78; j = j + 1) {
var entry = min(next.x, next.y);
    if (entry >= min((*t), 290.0))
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
  if (dist > 26. || normal.y < .55)
    {return;}
let pitch = .36;
var span = min(5.5, .40 / max(.12, -dot(ray, normal)));
var start = max(.01, dist - span);
var from_ = eye + ray * start;
var grid = R * from_.xz; var travel = R * ray.xz;
var id = floor(grid / pitch);
var dir = vec2f(select(1., -1., travel.x < 0.),select(1., -1., travel.y < 0.)) * max(vec2f(.00001), abs(travel));
var stepT = pitch / abs(dir);
var next = ((id + step(vec2f(0), dir)) * pitch - grid) / dir;
var first = dist - start;
var best = (*color);
  for (var j: i32 = 0; j < 22; j = j + 1) {
var seed = hash(id + 13.);
var root = transpose(R) * ((id + .035 + .93 * vec2f(seed, hash(id + 6.))) * pitch);
var rh = height(root); var wet = (.33 + .67 * n(root * .33));
var tall = .42 * (.22 + .78 * seed) * (.60 + .40 * n(root * 1.4)) * wet;
var rel = from_.xz - root;
    if (tall > .045) {
var g = from_.y - rh;
      for (var k: i32 = 0; k < 9; k = k + 1) {
var K = f32(k);
var phi = 6.28 * seed + 2.399 * K + .36 * hash(id - K);
var d = vec2f(cos(phi), sin(phi)); var side = vec2f(-d.y, d.x);
var denom = dot(ray.xz, side);
        if (abs(denom) < .002)
          {continue;}
var at = -(dot(rel, side) - .016 * sin(phi)) / denom;
        if (at <= .002 || at >= first)
          {continue;}
var y = g + ray.y * at;
        if (y < -.015 || y > tall)
          {continue;}
var u = sat(y / tall);
var along = dot(rel + ray.xz * at, d);
var bend = .22 * tall * u * u;
        if (abs(along - bend) < (.017 + .009 * seed) * (1. - .82 * u)) {
          first = at;
var baseC = mix(vec3f(.08, .10, .028), vec3f(.32, .22, .052), .25 + .75 * u);
var back = pow(sat(dot(ray, sun)), 3.0);
          best = baseC * (skyAmb * (.5 + .5 * u) + sunCol * visibility * (.35 + .65 * u)) +
                 baseC * vec3f(1.4, 1.1, .4) * back * visibility * .6;
        }
      }
    }
    if (next.x < next.y) {
      if (next.x >= first)
        {break;}
      next.x += stepT.x;
      id.x += sign(dir.x);
    } else {
      if (next.y >= first)
        {break;}
      next.y += stepT.y;
      id.y += sign(dir.y);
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
var sun = normalize(select(select(SUN, vec3f(.82, .18, .42), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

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

var sunCol =select(vec3f(2.35, 1.58, .92), vec3f(1.55, 1.50, 1.40), u.light_mode == 1);
var skyAmb = vec3f(.22, .33, .48);
var bounceCol = vec3f(.19, .11, .045);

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

var drip = contact(q, ground);
var litter = fb(q * vec2f(5., 9.));
    albedo = mix(albedo, mix(vec3f(.11, .052, .018), vec3f(.46, .20, .042), litter), drip * .84);
    
var farForest = band(210., 340., t) * band(6., 18., ground);
var tapCol = mix(vec3f(.36, .14, .035), vec3f(.48, .28, .048), fb(q * .022));
    tapCol = mix(tapCol, vec3f(.34, .055, .028), band(.52, .78, fb(q * .031 + 5.)));
    tapCol = mix(tapCol, vec3f(.045, .095, .035), band(.62, .85, n(q * .045)));
    albedo = mix(albedo, tapCol, farForest * .88);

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
    if (vis > .01 && trees(p + normal * max(.08, e * .65), sun, 40., &treeDist, &treeN, &treeC, &tmat, &tocc))
      {vis *= .18;}

var nd = max(dot(normal, sun), 0.);
var shelter = contact(q, ground);
var illum = skyAmb * (.45 + .55 * normal.y) * (1. - .64 * shelter) +
                 bounceCol * (.5 - .5 * normal.y) + sunCol * nd * vis;
    color = albedo * illum;

    if (u.debug_mode == 0)
      {herbs(eye, v, sun, sunCol, skyAmb, p, normal, t, vis, &color);}

    
var haze = 1. - exp(-t / HAZE);
var s = max(dot(v, sun), 0.);
var fogCol = mix(vec3f(.36, .46, .62), vec3f(.86, .68, .48), pow(s, 3.) * .65);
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
var wrapDiff = sat((dot(treeN, sun) + .38) / 1.38);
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
    if (trees(pos + treeN * .055 + sun * .12, sun, 24., &shadeT, &shadeN, &shadeC, &smat, &socc))
      {shadow *= .36;}

    
var backLit = pow(sat(dot(v, sun)), 2.8) * (select(0., 1., treeMat == 2));
var sss = treeC * vec3f(1.85, 1.45, .55) * backLit * (.35 + .65 * shadow) * 1.15;
var amb = skyAmb * (.52 + .48 * treeN.y) * treeOccl + bounceCol * (.5 - .5 * treeN.y) * .65;
var dTerm =select(diffuse, wrapDiff, treeMat == 2);
    color = treeC * (amb + shadow * sunCol * (.08 + .92 * dTerm) * treeOccl) + sss;

var haze = 1. - exp(-treeDist / HAZE);
var s = max(dot(v, sun), 0.);
var fogCol = mix(vec3f(.36, .46, .62), vec3f(.86, .68, .48), pow(s, 3.) * .65);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = treeN * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(0., .5, treeDist / FAR);}
  }

  if (u.debug_mode == 0)
    {color = aces(color * 1.14);}
  return present(color);
}
