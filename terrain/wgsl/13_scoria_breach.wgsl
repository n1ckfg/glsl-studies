// Ported from terrain/lib/13_scoria_breach.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-13-scoria-breach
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

const UNIT = 30.0; const FAR = 2300.0; const SLOPE = 4.1; const HAZE = 3200.0;
const EYE = vec3f(-155.0, 79.0399933, -275.0);
const LOOK = vec3f(9.0, 32.1023941, -26.0);
const CLOSE = vec3f(36.0, 14.1584702, -131.0);
const CLOOK = vec3f(13.0, 64.0889893, -7.0);
const REVERSE = vec3f(190.0, 117.2795105, 148.0);
const RLOOK = vec3f(30.0, 20.8087711, -110.0);
const SUN = vec3f(-0.80, 0.34, -0.49);

fn cone(p: vec2f) -> vec2f {
var a = p * vec2f(.95, 1.);
var r = length(a);
var dir = a / max(r, .01);
var breach = band(.56, .98, dot(dir, normalize(vec2f(.26, -1.))));
  return vec2f(r + 5. * sin(dir.x * 5.) + 6. * dir.x + 7. * (n(dir * 6.5 + 3.) - .5), breach);
}
fn tongue(p: vec2f, c: vec2f, radii: vec2f) -> f32 {
var d = (p - c) / radii;
  return 1. - band(.84, 1.02, length(d));
}
fn lava(p_in: vec2f) -> f32 {
var p = p_in;

  p.x -= .21 * (-p.y) + 12. * sin(.037 * p.y) + 3. * sin(.12 * p.y);
  p += 11. * (vec2f(n(p * .078), n(p * .068 + 23.)) - .5);
var feeder = tongue(p, vec2f(0, -107), vec2f(18, 102));
var mid = tongue(p, vec2f(15, -159), vec2f(26, 78));
var toes = max(tongue(p, vec2f(-14, -179), vec2f(21, 52)),
                   tongue(p, vec2f(36, -217), vec2f(29, 57)));
  return max(feeder, max(mid, toes));
}

fn height(p: vec2f) -> f32 {
var c = cone(p);
var r = c.x;
var dir = p / max(length(p), .1);
var chute = band(.42, .74, n(dir * 26. + .14 * sin(r * .062)));
var apron = (10. + 18. * n(dir * 8.)) * exp(-abs(r - 164.) / 34.);
var flank = max(0., (176. + 12. * n(dir * 7.) - r) * .56) + .34 * apron -
                1.75 * chute * band(44., 106., r) * (1. - band(152., 190., r));
var crater = 34. + .86 * max(0., r - 9.);
var pile = min(flank, crater) * (1. - .66 * c.y);

var cover = lava(p); var crust = 0.;
  if (cover > .001) {
var block = cells(R * p * vec2f(.52, .38));
var plate = min(1., block.y * 5.2);
    
var pressureRidge = .85 * sin(p.y * .22 + 3.5 * fb(p * .045)) * cover;
    crust = 1.35 * plate + .85 * plate * (n(p * .85) - .5) + 2.4 * fb(p * .081) +
            .52 * abs(sin(p.x * .81 + p.y * .43)) * plate + pressureRidge;
  }
var mantle = band(3., 42., pile);
var gutter = n(p / max(.1, length(p)) * 16.);
  
var levee = cover * (1. - cover) * 3.8;
  return pile + cover * (2.6 + crust) + levee + 2.4 * fb(p * .062) +
         mantle * (4.0 * gutter + 1.8 * ridge(p * .095)) + .017 * p.y +
         band(300., 680., length(p)) * 68. * fb(p * .0075);
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var c = cone(p.xz);
  
var oxide = band(80., 145., 165. - c.x + 22. * fb(p.xz * .065));
var fine = fb(p.xz * .22);
var charcoal = vec3f(.052, .048, .046);
var rustScoria = vec3f(.38, .115, .052);
var ochreDust = vec3f(.34, .21, .11);
var scoria = mix(charcoal, rustScoria, oxide * (.45 + .55 * fine));
  
var dustMask = (1. - band(6., 38., p.y)) * band(.80, .96, N.y) * band(.32, .72, fb(p.xz * .04));
  scoria = mix(scoria, ochreDust, dustMask * .55);

  
var crust = fb(p.xz * .85);
var basalt = mix(vec3f(.024, .025, .027), vec3f(.115, .102, .088), crust);
var l = lava(p.xz);
  return mix(scoria, basalt, l) * (.82 + .34 * n(p.xz * 3.2));
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
var zenith = vec3f(.065, .20, .48);
var horizon = vec3f(.66, .71, .74);
var c = mix(horizon, zenith, pow(sat(y), .48));
  c += vec3f(.50, .29, .13) * pow(s, 7.) * (1. - .55 * sat(y));
var q = v.xz / (y + .055);
  q = R * q * vec2f(.72, 1.42) + vec2f(39., 13.);
var cloud = .64 * fb(q * .78) + .26 * fb(q * 3.0) + .10 * n(q * 11.);
var vapor = band(.48, .72, cloud) * band(.01, .16, y);
var cDark = mix(vec3f(.48, .54, .64), vec3f(.72, .60, .48), pow(s, 2.5));
var cLit = vec3f(1.16, 1.04, .88);
  c = mix(c, mix(cDark, cLit, band(.46, .68, cloud) * (.55 + .45 * s)), vapor * .88);
  c += vec3f(.62, .38, .18) * pow(s, 28.) + vec3f(3.0, 2.4, 1.6) * band(.9997, .99996, s);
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
var grade = 0.017; var ceiling = 190.0;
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

var sunCol =select(vec3f(2.35, 1.62, 1.02), vec3f(1.62, 1.56, 1.44), u.light_mode == 1);
var skyAmb = vec3f(.22, .34, .52);
var bounceCol = vec3f(.24, .12, .07);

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
        fade * .28 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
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
var illum = skyAmb * (.45 + .55 * normal.y) + bounceCol * (.45 + .55 * (1. - normal.y)) * .6 +
                 sunCol * nd * vis;
    color = albedo * illum;

    
var isLava = lava(q);
var halfV = normalize(sun - v);
var spec = pow(max(dot(normal, halfV), 0.), 28.) * vis * isLava * .28;
    color += sunCol * spec;

var haze = 1. - exp(-t / HAZE);
var fogCol = mix(vec3f(.50, .54, .60), sky(vec3f(v.x, .03, v.z), sun) * .85, .65);
    color = mix(color, fogCol, haze);

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(1500., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.18);}
  return present(color);
}
