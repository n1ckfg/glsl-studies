// Ported from terrain/lib/11_impact_crater.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-11-impact-crater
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

fn cells(p: vec2f) -> vec3f {
var b = floor(p); var f = fract(p);
var a = 8.; var c = 9.; var k = 0.;
  for (var j: i32 = 0; j <= 1; j = j + 1)
    {for (var i: i32 = 0; i <= 1; i = i + 1) {
var o = vec2f(f32(i), f32(j)) - step(f, vec2f(.5));
var id = b + o;
var h = hash(id);
var v = o + .14 + .72 * vec2f(h, hash(id + 37.)) - f;
var d = dot(v, v);
      if (d < a) {
        c = a;
        a = d;
        k = h;
      } else
        {c = min(c, d);}
    }}
  return vec3f(sqrt(a), sqrt(c) - sqrt(a), k);
}

const UNIT = 52.0; const FAR = 4200.0; const SLOPE = 3.6; const HAZE = 4800.0;
const EYE = vec3f(-323.0, 213.3399353, -325.0);
const LOOK = vec3f(7.0, -66.1420975, 32.0);
const CLOSE = vec3f(-126.0, -26.3698769, -102.0);
const CLOOK = vec3f(30.0, -22.8316059, 136.0);
const REVERSE = vec3f(315.0, 117.6431732, 260.0);
const RLOOK = vec3f(-80.0, -69.0541000, -30.0);
const SUN = vec3f(-0.88, 0.34, -0.32);

fn rim(p: vec2f) -> vec2f {
var a = p * vec2f(1., 1.14);
var dir = a / max(length(a), .01);
var r = length(a) / (255. + 21. * (n(dir * 3.6 + 6.) - .5) + 12. * dir.y +
                         7. * (n(dir * 9.2 - 3.) - .5));
  return vec2f(r, dir.x);
}
fn rays(p: vec2f) -> f32 {
var dir = p / max(.1, length(p));
  return .12 + .88 * sq(n(dir * 10.4 + 4.));
}

fn height(p: vec2f) -> f32 {
var k = rim(p);
var r = k.x;
var dir = p / max(.01, length(p));
var blocks = n(p * .023);
var edge = 40. + 13. * k.y + 11. * blocks;
var slump = (.11 * n(dir * 4.9) + .04 * n(dir * 16.) - .066);
var collapse = band(-.35, .55, dir.x - .64 * dir.y);
var u = r + slump + collapse * .075 * sin(5. * dir.y + 9. * r);
  
var bowl = -72. + 11. * band(.34, .56, u) + 31. * band(.54, .74, u) +
               22. * band(.76, .89, u) + edge * band(.86, .99, r);
  
var innerWall = band(.62, .86, r) * (1. - band(.97, 1.04, r));
  bowl += innerWall * (2.6 * sin(bowl * .32 + 1.4 * n(p * .03)) + 3.2 * ridge(p * .065));

var ray = rays(p); var outside = max(r - 1., 0.);
var fall = exp(-outside * (3.5 - 1.05 * k.y));
var apron = (edge - 8.) * fall + (20. + 11. * k.y) * ray * outside * exp(-1.65 * outside);
var wall = band(.44, .88, r) * (1. - band(.99, 1.46, r));
var h = mix(bowl, apron, band(.968, 1.037, r));

  
var rubble = 0.;
  if (r > .72 && r < 2.6) {
var c = cells(p / 6.2);
var facet = band(.04, .34, c.y) * (1. - band(.08, .44, c.x));
    rubble = facet * (.6 + 2.8 * c.z) * ray * fall * band(.72, .99, r);
  }
  
var drain = abs(p.y - .22 * p.x - 39. * sin(p.x * .005) - 54.);
var scour = exp(-sq(drain / (4.5 + 2.2 * outside))) * band(1., 1.34, r) * exp(-outside * .75);

  
var farMesa = band(2.6, 5.2, r) * (82. * sq(fb(p * .0038)) + 16. * ridge(p * .014));
var stepMesa = floor(farMesa / 18.) * 18. + smoothstep(0., 18., mod1(farMesa, 18.)) * 18.;
  farMesa = mix(farMesa, stepMesa, .35);

  return h + 5.5 * ray * fall * band(1., 1.21, r) - 5.2 * scour + rubble +
         11. * fb(p * .005) * band(1.4, 2.4, r) + wall * (4.6 * ridge(p * .085) + 3.6 * blocks) +
         1.4 * fb(p * .34) + farMesa;
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var r = rim(p.xz).x;
var sand = fb(p.xz * .065);
var strataY = p.y * .24 + 2.2 * fb(p.xz * .012);
var band1 = n(vec2f(strataY, p.z * .008));
var band2 = n(vec2f(strataY * 2.8 + 4., p.x * .012));

  
var pavement = mix(vec3f(.26, .135, .078), vec3f(.52, .31, .165), sand);
  
var playa = (1. - band(.24, .44, r)) * band(.86, .97, N.y);
var playaCol = mix(vec3f(.44, .34, .23), vec3f(.56, .45, .31), fb(p.xz * .08));

  
var eject = band(.90, 1.08, r) * exp(-max(0., r - 1.) * 1.45) * rays(p.xz);
var ejectCol = mix(vec3f(.46, .39, .29), vec3f(.66, .58, .44), band2);

  
var scarp = band(.48, .76, r) * (1. - band(1.02, 1.28, r)) * band(.05, .32, 1. - N.y);
var redBed = vec3f(.34, .145, .082);
var buffBed = vec3f(.56, .44, .29);
var darkVarnish = vec3f(.14, .095, .072);
var bed = mix(redBed, buffBed, band(.32, .68, band1));
  bed = mix(bed, darkVarnish, band(.62, .85, band2) * .45);

  
var wash = band(1.15, 2.2, r) * band(.88, .98, N.y) * band(.58, .82, fb(p.xz * .18));
var base = mix(pavement, playaCol, playa);
  base = mix(base, ejectCol, sat(eject * .92));
  base = mix(base, bed, scarp);
  base = mix(base, vec3f(.15, .16, .09), wash * .32);
  return base * (.85 + .30 * n(p.xz * .75));
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.065, .21, .52);
var horizon = vec3f(.72, .75, .74);
var c = mix(horizon, zenith, pow(sat(y), .46));
  c += vec3f(.52, .30, .14) * pow(s, 7.) * (1. - .6 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.72, 1.45) + vec2f(33., 11.);
var cloud = .66 * fb(q * .74) + .24 * fb(q * 2.9) + .10 * n(q * 10.);
var vapor = band(.50, .72, cloud) * band(.01, .16, y);
var cDark = mix(vec3f(.56, .62, .70), vec3f(.78, .66, .54), pow(s, 2.5));
var cLit = vec3f(1.18, 1.05, .88);
  c = mix(c, mix(cDark, cLit, band(.48, .70, cloud) * (.55 + .45 * s)), vapor * .86);
  c += vec3f(.65, .42, .20) * pow(s, 32.) + vec3f(3.2, 2.5, 1.7) * band(.9997, .99996, s);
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
var sun = normalize(select(select(SUN, vec3f(.84, .18, .42), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));

var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = 0.0; var ceiling = 175.0;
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

var sunCol =select(vec3f(2.35, 1.62, 1.02), vec3f(1.65, 1.58, 1.45), u.light_mode == 1);
var skyAmb = vec3f(.22, .34, .54);
var bounceCol = vec3f(.30, .18, .10);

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
        fade * .26 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .86 + .24 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));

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
    
var cavity = 1. - band(.65, 1.05, rim(q).x);
var illum = skyAmb * (.42 + .58 * normal.y) * (1. - .22 * cavity) +
                 bounceCol * (.45 + .55 * (1. - normal.y)) * (.55 + .45 * cavity) +
                 sunCol * nd * vis;
    color = albedo * illum;

    
var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.64, .56, .48), sky(vec3f(v.x, .03, v.z), sun) * .85, .65);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.15);}
  return present(color);
}
