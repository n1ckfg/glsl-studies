// Ported from terrain/lib/01_glacial_trough.glsl to WGSL (GLSL ES 3.00 -> WGSL).
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-terrain-lib-01-glacial-trough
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
fn fb3(p: vec2f) -> f32 {
  return .58 * n(p) + .28 * n(R * p * 2.05 + 13.) + .14 * n(p * 4.13 - 7.);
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
  return vec3f(sqrt(a), sqrt(c) - sqrt(a), k);
}

const UNIT = 125.; const FAR = 6500.; const SLOPE = 4.8; const HAZE = 7800.;
const EYE = vec3f(-165, 65.54, -430);
const LOOK = vec3f(80, 83.06, 990);
const CLOSE = vec3f(-115., 38., -240.);
const CLOOK = vec3f(-15., 18., 80.);
const REVERSE = vec3f(280, 242.64, 1230);
const RLOOK = vec3f(-60, 6.17, -250);
const SUN = vec3f(.78, .44, -.44);

fn axis(p: vec2f) -> f32 { return 140. * sin(p.y * .0018) + 62. * sin(.004 * p.y + .5); }
fn distanceWall(p: vec2f) -> f32 { return abs(p.x - axis(p)); }

fn alluvium(p: vec2f, lateral: f32) -> vec3f {
var bend = sin(.018 * p.y);
var x = lateral - 20. * bend - 7. * sin(.039 * p.y + .7);
var spread = band(.13, .82, sin(.011 * p.y - .55)) * (17. + 4. * bend);
var width = 5.2 + 2.8 * sin(.024 * p.y + .4);
var channel = min(abs(x + .27 * spread) / width, abs(x - spread) / (width * .62));
var bar = band(1., 9., spread) * exp(-sq((x - .33 * spread) / (2. + .47 * spread)));
  return vec3f(channel, bar, 1. - band(1., 3.2, channel));
}

fn riffleFill(p: vec2f) -> f32 {
  return band(.31, .68, n(vec2f(.024 * p.y + .010 * p.x, 5.9)) + .12 * sin(.082 * p.y));
}

fn forest(p: vec2f, x: f32, wash: vec3f) -> f32 {
  return (1. - max(wash.z, wash.y)) * (1. - band(88., 195., x)) * band(.34, .60, fb(p * .016));
}

fn height(p: vec2f) -> f32 {
var lateral = p.x - axis(p); var x = abs(lateral);
var u = smoothstep(65., 700., x);
var spur = fb(p * .0026) * .88 + .44;
var arret = ridge(p * .0022) + .35 * ridge(R * p * .0058 + 5.1);
var flank = u * (410. + 370. * arret) * spur;
  
var hanging = 195. + .15 * max(0., p.x) + .0029 * sq(p.y - 670. - .36 * p.x);
  if (p.x > 0.)
    {flank = min(flank, hanging);}
var end = band(1650., 3400., p.y) * (250. + 540. * (ridge(p * .003) + .25 * ridge(p * .0075)));
  
var ribs = u * 16. * (ridge(vec2f(p.x * .014, p.y * .0055)) - .5);
var apron = band(86., 178., x) * (1. - band(275., 425., x));
var talus = 0.;
  if (apron > 0.) {
var block = cells(p / 3.4);
    talus = apron * (1. - band(.03, .44, block.x)) * (.55 + 1.45 * block.z);
  }
var wash = alluvium(p, lateral);
var trees =select(0., forest(p, x, wash), x < 200.);
var crown = 0.;
  if (trees > .001) {
var tree = cells(p / 5.8);
var spire = pow(max(0., 1. - tree.x * 1.45), 1.3);
var branches = .65 + .35 * ridge(p * .85) + .22 * n(p * 3.1);
    crown = trees * (2.6 + 5.2 * tree.z) * spire * branches;
  }
var fill =select(0., riffleFill(p), wash.z > 0.);
var bedLift = exp(-sq(wash.x)) * (1.70 * fill - 1.05);
var floorRelief = mix(4.6 * fb(p * .024), 1.1 + bedLift, wash.z);
  return crown + 1.7 * wash.y + talus + flank + ribs + end + .025 * p.y + floorRelief;
}

fn clasts(q: vec2f, diameter: f32, px: f32) -> f32 {
var c = cells(q / diameter);
var support = 1. - band(.16, .43, c.x);
  return (support * (.4 + c.z) * (.48 + .52 * n(q / diameter * 4.)) - .17) *
         (1. - band(.12, .9, px / diameter));
}

fn material(p: vec3f, N: vec3f, px: f32) -> vec3f {
var q = p.xz;
var lateral = q.x - axis(q); var x = abs(lateral);
var wash = alluvium(q, lateral);
var fill =select(0., riffleFill(q), wash.z > 0.);

  
var rockTex = fb(q * .022 + p.y * .018);
var strata = ridge(vec2f(q.x * .035, p.y * .045 + 1.2 * fb3(q * .008)));
var rock = mix(vec3f(.14, .155, .175), vec3f(.34, .33, .31), rockTex * .7 + .3 * strata);
  rock = mix(rock, vec3f(.22, .19, .15), band(.55, .82, fb(q * .09)) * .35);

  
var apron = band(86., 190., x) * (1. - band(290., 460., x));
var scree = mix(vec3f(.24, .235, .225), vec3f(.38, .37, .35), fb(q * .18));
var col = mix(rock, scree, apron * band(.48, .82, N.y) * .82);

  
var meadowMask = (1. - band(85., 260., x)) * band(.55, .86, N.y) * (1. - band(210., 310., p.y));
var grass = mix(vec3f(.075, .135, .045), vec3f(.175, .215, .068), fb(q * .055));
  grass = mix(grass, vec3f(.22, .185, .085), band(.52, .80, fb(q * .019 + 4.)) * .45);
  col = mix(col, grass, meadowMask);

  
var trees =select(0., forest(q, x, wash), x < 200.);
var conifer = mix(vec3f(.024, .058, .028), vec3f(.058, .102, .042), fb(q * .45));
  col = mix(col, conifer, band(.18, .55, trees) * (1. - band(.4, .85, wash.z)));

  
var gravel = mix(vec3f(.28, .275, .26), vec3f(.46, .45, .42), fb(q * .25));
var wetBed = exp(-sq(wash.x * 1.15)) * (1. - .72 * fill);
  col = mix(col, gravel, sat(wash.z * .85 + wash.y * .9));
  col = mix(col, vec3f(.075, .115, .125), wetBed * .78);

  
var windShelter = band(.25, .75, N.y + .22 * (fb(q * .009) - .5) - .14 * N.x);
var snowLine = 265. + 85. * fb(q * .0042) - 90. * band(.3, .7, N.z);
var snowMask = band(snowLine - 45., snowLine + 65., p.y) * band(.42, .74, windShelter);
  
var hangSnow = band(185., 250., p.y) * band(.62, .86, N.y) * band(80., 300., q.x);
  snowMask = sat(max(snowMask, hangSnow * .85));
var snowCol = mix(vec3f(.78, .85, .93), vec3f(.96, .97, .99), band(.5, .85, N.y));
  col = mix(col, snowCol, snowMask);
  return col;
}

fn sky(v: vec3f, sun: vec3f) -> vec3f {
var y = max(.001, v.y);
var s = max(dot(v, sun), 0.);
  
var zenith = vec3f(.065, .185, .44);
var horizon = vec3f(.66, .78, .88);
var c = mix(horizon, zenith, pow(sat(y), .50));
  c += vec3f(.38, .28, .15) * pow(s, 7.) * (1. - .5 * sat(y));
  
var q = v.xz / (y + .06);
  q = R * q * vec2f(.65, 1.35) + vec2f(4., 9.);
var cloud = .66 * fb(q * .78) + .24 * fb(q * 2.6 + 3.) + .10 * n(q * 8.5);
var vapor = band(.46, .70, cloud) * band(.01, .16, y);
var cDark = mix(vec3f(.48, .56, .68), vec3f(.72, .72, .72), pow(s, 3.));
var cLit = vec3f(1.18, 1.10, .98);
  c = mix(c, mix(cDark, cLit, band(.48, .70, cloud) * (.55 + .45 * pow(s, 2.))), vapor * .90);
  c += vec3f(.55, .40, .20) * pow(s, 28.) + vec3f(2.8, 2.4, 1.8) * band(.9997, .99996, s);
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
  } else {
    eye.y = max(eye.y, height(eye.xz) + 8.);
  }
var f = normalize(look - eye); var right = normalize(cross(select(vec3f(0, 1, 0), vec3f(0, 0, 1), abs(f.y) > .999), f)); var up = cross(f, right);
  eye += u.slide * right;
  let uv = sceneCoord(frag_coord);
var v = normalize(f + .50 * (uv.x * right + uv.y * up));
var sun = normalize(select(select(SUN, vec3f(.86, .16, .35), u.light_mode == 2), vec3f(.32, .94, -.34), u.light_mode == 1));
var t = 0.; var lo = 0.; var gap = 0.;
var hit = false;
var steps = 0;
var grade = .025; var ceiling = 1920.;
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
    if (!(u.reference != 0) && i == 899)
      {break;}
  }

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
        fade * .25 * vec3f(n(b + .1) - n(b - .1), 0., n(b + vec2f(.1, -.1)) - n(b - vec2f(.1, -.1))));
    albedo *= .87 + .20 * grain + .12 * (n(b * 6.) - .5) * (1. - band(.03, .18, footprint / bumpScale));
var apron = band(90., 260., distanceWall(q)) * (1. - band(330., 550., distanceWall(q)));
    albedo *= 1. + 1.25 * apron * clasts(q, 1.45, footprint);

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
var sunCol =select(vec3f(2.25, 1.72, 1.18), vec3f(1.55, 1.50, 1.42), u.light_mode == 1);
var skyAmb = vec3f(.22, .34, .54);
var bounce = vec3f(.18, .16, .13) * (.5 - .5 * normal.y);
var illum = skyAmb * (.45 + .55 * normal.y) + bounce + sunCol * nd * vis;
    color = albedo * illum;

    
var lateral = q.x - axis(q);
var wash = alluvium(q, lateral);
var fill =select(0., riffleFill(q), wash.z > 0.);
var wetStream = exp(-sq(wash.x * 1.35)) * (1. - .82 * fill);
    if (wetStream > .04) {
var wn = normalize(vec3f(.04 * (n(q * .8) - .5), 1., .04 * (n(q * .8 + 7.) - .5)));
var refl = reflect(v, wn);
var fres = .04 + .72 * pow(1. - sat(dot(-v, wn)), 4.);
var waterCol = mix(vec3f(.12, .24, .26) * (skyAmb + sunCol * .45 * vis),
                          sky(refl, sun) * .85, fres);
      color = mix(color, waterCol, wetStream * .85);
    }

    
var haze = 1. - exp(-t / HAZE);
var valleyMist = (1. - exp(-t / 2400.)) * exp(-max(0., p.y - 40.) / 190.) * .42;
var fogCol = mix(vec3f(.52, .64, .78), sky(vec3f(v.x, .04, v.z), sun) * .85, .55);
    color = mix(color, fogCol, sat(haze + valleyMist));

    if (u.debug_mode == 1)
      {color = normal * .5 + .5;}
    if (u.debug_mode == 2)
      {color = vec3f(f32(steps) / (select(900., 2200., (u.reference != 0))), 0., t / FAR);}
  } else if (u.debug_mode == 2)
    {color =select(vec3f(0), vec3f(1, 0, 1), t < FAR);}

  if (u.debug_mode == 0)
    {color = aces(color * 1.12);}
  return present(color);
}
