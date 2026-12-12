// Ported from vfx_stylized/lib/07_sakura_pink_healing_blossom.glsl by tools/wgsl mechanical translation + manual review.
// Original GLSL math, loop counts, constants and march caps are preserved.

struct Uniforms {
    res: vec2f,
    time: f32,
    open: f32,
    light_mode: i32,
    cam_mode: i32,
    _pad0: i32,
    _pad1: i32,
};
@group(0) @binding(0) var<uniform> u: Uniforms;

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;
const COL_FLOOR_BASE: vec3f = vec3f(0.08,  0.09,  0.12);
const COL_INK: vec3f = vec3f(0.004,  0.003,  0.006);
const COL_ROSE_INK: vec3f = vec3f(0.048,  0.006,  0.020);
const COL_SAKURA_DEEP: vec3f = vec3f(0.66,  0.07,  0.25);
const COL_SAKURA_MID: vec3f = vec3f(0.95,  0.26,  0.46);
const COL_SAKURA_LIGHT: vec3f = vec3f(1.00,  0.60,  0.74);
const COL_PEARL_SHADOW: vec3f = vec3f(0.54,  0.38,  0.48);
const COL_PEARL_WHITE: vec3f = vec3f(0.98,  0.94,  0.88);
const COL_CREAM_GOLD: vec3f = vec3f(1.00,  0.88,  0.56);
const COL_WARM_GOLD: vec3f = vec3f(0.96,  0.64,  0.18);
const MAT_FLOOR: f32 = 1.0;
const MAT_ROSE: f32 = 2.0;
const MAT_RIBBON: f32 = 3.0;
const MAT_BLOSSOM: f32 = 4.0;
const MAT_PETAL: f32 = 5.0;
fn loopPhase() -> f32 {
return fract(u.time / 3.0);}
fn rot2(_arg_a: f32) -> mat2x2f {
    var a = _arg_a;

var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, -s, s, c);}
fn safeNormalize(_arg_v: vec3f) -> vec3f {
    var v = _arg_v;

return v / max(length(v), 1e-5);}
fn hash21(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var p3: vec3f = fract(vec3f(p.xyx) * 0.1031);
p3 += dot(p3, p3.yzx + 33.33);
return fract((p3.x + p3.y) * p3.z);}
fn vnoise2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u: vec2f = f * f * (3.0 - 2.0 * f);
var a: f32 = hash21(i);
var b: f32 = hash21(i + vec2f(1.0, 0.0));
var c: f32 = hash21(i + vec2f(0.0, 1.0));
var d: f32 = hash21(i + vec2f(1.0, 1.0));
return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);}
fn fbm2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
for(var i: i32 = 0; i < 3; i = i + 1) {
v += a * vnoise2(p);
p =  p * 2.03 + vec2f(17.1, 31.7);
a *= 0.5;
}
return v;}
fn smin(_arg_a: f32,  _arg_b: f32,  _arg_k: f32) -> f32 {
    var a = _arg_a;
    var b = _arg_b;
    var k = _arg_k;

var h: f32 = max(k - abs(a - b), 0.0) / max(k, 1e-5);
return min(a, b) - h * h * k * 0.25;}
fn cel3(_arg_ndl: f32) -> f32 {
    var ndl = _arg_ndl;

var b1: f32 = smoothstep(0.06, 0.12, ndl);
var b2: f32 = smoothstep(0.48, 0.54, ndl);
return 0.28 + 0.38 * b1 + 0.34 * b2;}
struct RoseEval {
    d: f32,
    tier: f32,
    crease: f32,
    radial: f32,
}
fn evalPetalRing(_arg_p: vec3f,  _arg_nPetals: f32,  _arg_angleOffset: f32,  _arg_baseR: f32,  _arg_petalLen: f32,  _arg_petalWidth: f32,  _arg_tiltAngle: f32,  _arg_cupDepth: f32,  _arg_thickness: f32) -> vec3f {
    var p = _arg_p;
    var nPetals = _arg_nPetals;
    var angleOffset = _arg_angleOffset;
    var baseR = _arg_baseR;
    var petalLen = _arg_petalLen;
    var petalWidth = _arg_petalWidth;
    var tiltAngle = _arg_tiltAngle;
    var cupDepth = _arg_cupDepth;
    var thickness = _arg_thickness;

var ang: f32 = atan2(p.z, p.x) + angleOffset;
var sector: f32 = TAU / nPetals;
var localAng: f32 = (ang + 0.5 * sector - (sector)*floor((ang + 0.5 * sector)/(sector))) - 0.5 * sector;
var r: f32 = length(p.xz);
var q: vec2f = vec2f(r * cos(localAng) - baseR, r * sin(localAng));
var t: f32 = clamp(q.x / max(petalLen, 1e-4), 0.0, 1.0);
var widthProfile: f32 = sin(pow(t, 0.72) * PI);
var rimNotch: f32 = 1.0 - 0.14 * exp(-pow(q.y / max(petalWidth * 0.22, 1e-4), 2.0)) * smoothstep(0.65, 1.0, t);
var halfW: f32 = petalWidth * widthProfile * rimNotch;
var yCurve: f32 = sin(t * PI * 0.62) * petalLen * sin(tiltAngle)
                 + cupDepth * (q.y * q.y) / max(petalWidth * petalWidth, 1e-4);
var dy: f32 = p.y - yCurve;
var dx: f32 = max(q.x - petalLen * rimNotch, -q.x);
var dz: f32 = abs(q.y) - halfW;
var dPlanar: f32 = length(max(vec2f(dx, dz), vec2f(0.0))) + min(max(dx, dz), 0.0);
var d: f32 = length(max(vec2f(dPlanar, abs(dy) - thickness), vec2f(0.0)))
            + min(max(dPlanar, abs(dy) - thickness), 0.0);
var edgeMask: f32 = smoothstep(0.055, 0.008, abs(dPlanar));
return vec3f(d * 0.78, edgeMask, t);}
fn evalRoseBloom(_arg_pWorld: vec3f,  _arg_openAmt: f32,  _arg_phase: f32) -> RoseEval {
    var pWorld = _arg_pWorld;
    var openAmt = _arg_openAmt;
    var phase = _arg_phase;

var res: RoseEval;
res.d =  1e5;
res.tier =  0.0;
res.crease =  0.0;
res.radial =  0.0;
var bob: f32 = 0.035 * sin(phase * TAU);
var p: vec3f = pWorld - vec3f(0.0, 0.58 + bob, 0.0);
var gentleTwist: f32 = 0.10 * sin(phase * TAU);
let _tmp0: vec2f = rot2(gentleTwist) * p.xz;
p = vec3f(_tmp0.x, p.y, _tmp0.y);
var scale: f32 = mix(0.78, 1.08, openAmt);
var dBound: f32 = length(p) - 1.35 * scale;
if(dBound > 0.35) {
res.d =  dBound;
return res;
}
p /= scale;
var bloomSpread: f32 = mix(0.68, 1.05, openAmt);
var r0: vec3f = evalPetalRing(p - vec3f(0.0, -0.06, 0.0), 7.0, 0.18, 0.34, 0.62 * bloomSpread, 0.30, 0.24, 0.08, 0.042);
res.d =  r0.x;
res.tier =  0.0;
res.crease =  r0.y;
res.radial =  r0.z;
var r1: vec3f = evalPetalRing(p - vec3f(0.0, 0.02, 0.0), 7.0, 0.18 + PI / 7.0, 0.22, 0.50 * bloomSpread, 0.25, 0.48, 0.10, 0.038);
if(r1.x < res.d) {
res.d =  r1.x;
res.tier =  1.0;
res.crease =  r1.y;
res.radial =  r1.z;
}
 else if(abs(r1.x - res.d) < 0.028) {
res.crease =  max(res.crease, 0.85);
}
var r2: vec3f = evalPetalRing(p - vec3f(0.0, 0.09, 0.0), 6.0, 0.55, 0.13, 0.34 * bloomSpread, 0.19, 0.74, 0.11, 0.034);
if(r2.x < res.d) {
res.d =  r2.x;
res.tier =  2.0;
res.crease =  r2.y;
res.radial =  r2.z;
}
 else if(abs(r2.x - res.d) < 0.026) {
res.crease =  max(res.crease, 0.85);
}
var ph: vec3f = p - vec3f(0.0, 0.17, 0.0);
var rh: f32 = length(ph.xz);
var ah: f32 = atan2(ph.z, ph.x);
var spiralArg: f32 = ah + 5.8 * log(max(rh + 0.045, 0.045)) - 0.35 * sin(phase * TAU);
var spiralWave: f32 = 0.5 + 0.5 * sin(spiralArg * 2.0);
var heartR: f32 = 0.25 * mix(0.85, 1.05, openAmt);
var qh: vec3f = ph / vec3f(heartR, heartR * 0.78, heartR);
var dHeart: f32 = (length(qh) - 1.0) * heartR * 0.75 - 0.018 * spiralWave * smoothstep(0.28, 0.04, rh);
var spiralInk: f32 = smoothstep(0.16, 0.03, abs(fract(spiralArg / PI) - 0.5))
                    * smoothstep(0.26, 0.05, rh)
                    * smoothstep(0.015, 0.05, rh);
if(dHeart < res.d) {
res.d =  dHeart;
res.tier =  3.0;
res.crease =  max(spiralInk, smoothstep(0.04, 0.0, abs(dHeart - r2.x)));
res.radial =  clamp(rh / max(heartR, 1e-4), 0.0, 1.0);
}
 else if(abs(dHeart - res.d) < 0.022) {
res.crease =  max(res.crease, 0.85);
}
res.d *= scale;
return res;}
struct RibbonEval {
    d: f32,
    u: f32,
    v: f32,
    id: f32,
}
fn evalRibbons(_arg_pWorld: vec3f,  _arg_openAmt: f32,  _arg_phase: f32) -> RibbonEval {
    var pWorld = _arg_pWorld;
    var openAmt = _arg_openAmt;
    var phase = _arg_phase;

var res: RibbonEval;
res.d =  1e5;
res.u =  0.0;
res.v =  0.0;
res.id =  0.0;
var rXZ: f32 = length(pWorld.xz);
var yRel: f32 = pWorld.y - 0.65;
if(rXZ > 4.6 || abs(yRel) > 1.35) {
res.d =  max(rXZ - 4.3, abs(yRel) - 1.15);
return res;
}
var rMin: f32 = mix(0.62, 0.72, openAmt);
var rMax: f32 = mix(2.75, 3.65, openAmt);
var rClamped: f32 = clamp(rXZ, rMin, rMax);
var u: f32 = (rClamped - rMin) / max(rMax - rMin, 1e-4);
var ang: f32 = atan2(pWorld.z, pWorld.x);
var spin: f32 = phase * TAU / 3.0;
var sCurve: f32 = 1.65 * u + 0.68 * sin(u * PI * 1.45 - 0.35) - 0.25 * u * u;
var baseAng: f32 = ang - spin - sCurve;
var sector: f32 = TAU / 3.0;
var sectorIdx: f32 = floor((baseAng + 0.5 * sector) / sector);
var localAng: f32 = (baseAng + 0.5 * sector - (sector)*floor((baseAng + 0.5 * sector)/(sector))) - 0.5 * sector;
var arcDist: f32 = localAng * max(rXZ, 0.35);
var yCenter: f32 = 0.44 + 0.38 * u + 0.22 * sin(u * PI * 1.8 - phase * TAU + sectorIdx * 2.094);
var dy: f32 = pWorld.y - yCenter;
var twist: f32 = 0.42 * sin(u * PI * 1.35 + 0.4) + 0.22;
var crossP: vec2f = rot2(twist) * vec2f(arcDist, dy);
var widthEnv: f32 = smoothstep(0.0, 0.18, u) * smoothstep(1.0, 0.78, u);
var halfW: f32 = (0.14 + 0.16 * smoothstep(0.15, 0.75, u)) * mix(0.75, 1.08, openAmt) * widthEnv;
var thick: f32 = 0.022 * mix(0.6, 1.0, widthEnv);
var dRadEnd: f32 = max(rMin - rXZ, rXZ - rMax);
var dWidth: f32 = abs(crossP.x) - halfW;
var dThick: f32 = abs(crossP.y) - thick;
var dBox: vec3f = vec3f(dWidth, dThick, dRadEnd);
var dMain: f32 = length(max(dBox, vec3f(0.0))) + min(max(dBox.x, max(dBox.y, dBox.z)), 0.0);
var arcWisp: f32 = (localAng - 0.24 * (0.4 + 0.6 * u)) * max(rXZ, 0.35);
var yWisp: f32 = yCenter + 0.06 * sin(u * PI * 2.5);
var wispEnv: f32 = smoothstep(0.08, 0.30, u) * smoothstep(0.95, 0.65, u);
var dWisp: f32 = length(vec2f(arcWisp, pWorld.y - yWisp)) - 0.024 * wispEnv * mix(0.7, 1.0, openAmt);
dWisp =  max(dWisp, max(rMin + 0.15 - rXZ, rXZ - (rMax - 0.15)));
var dFinal: f32 = min(dMain, dWisp) * 0.55;
res.d =  dFinal;
res.u =  u;
res.v =  clamp(crossP.x / max(halfW, 1e-4), -1.0, 1.0);
res.id =  (sectorIdx - (3.0)*floor((sectorIdx)/(3.0)));
return res;}
struct BlossomEval {
    d: f32,
    centerMask: f32,
    crease: f32,
    radial: f32,
}
fn evalSingleSakura(_arg_lp: vec3f,  _arg_rad: f32) -> vec4f {
    var lp = _arg_lp;
    var rad = _arg_rad;

var r: f32 = length(lp.xz);
var a: f32 = atan2(lp.z, lp.x);
var sector: f32 = TAU / 5.0;
var la: f32 = (a + 0.5 * sector - (sector)*floor((a + 0.5 * sector)/(sector))) - 0.5 * sector;
var absLa: f32 = abs(la);
var lobe: f32 = cos(la * 2.35);
var notch: f32 = 0.20 * exp(-pow(la / 0.13, 2.0));
var rProfile: f32 = rad * (0.34 + 0.66 * max(lobe, 0.0) - notch);
var cupY: f32 = 0.12 * rad * (r / max(rad, 1e-4)) * (r / max(rad, 1e-4));
var dPlanar: f32 = r - rProfile;
var thick: f32 = 0.024 * (rad / 0.28);
var d: f32 = length(max(vec2f(dPlanar, abs(lp.y - cupY) - thick), vec2f(0.0)))
            + min(max(dPlanar, abs(lp.y - cupY) - thick), 0.0);
var centerM: f32 = smoothstep(rad * 0.28, rad * 0.12, r);
var seam: f32 = smoothstep(0.08, 0.015, abs(absLa - 0.5 * sector)) * smoothstep(rad * 0.14, rad * 0.35, r);
var notchCrease: f32 = smoothstep(0.06, 0.01, absLa) * smoothstep(rad * 0.68, rad * 0.84, r);
var crease: f32 = max(seam, notchCrease * 0.8);
return vec4f(d * 0.72, centerM, crease, clamp(r / max(rad, 1e-4), 0.0, 1.0));}
fn evalBlossoms(_arg_pWorld: vec3f,  _arg_openAmt: f32,  _arg_phase: f32) -> BlossomEval {
    var pWorld = _arg_pWorld;
    var openAmt = _arg_openAmt;
    var phase = _arg_phase;

var res: BlossomEval;
res.d =  1e5;
res.centerMask =  0.0;
res.crease =  0.0;
res.radial =  0.0;
var rXZ: f32 = length(pWorld.xz);
if(rXZ < 0.55 || rXZ > 2.85 || pWorld.y < 0.12 || pWorld.y > 1.65) {
res.d =  max(max(0.65 - rXZ, rXZ - 2.65), max(0.2 - pWorld.y, pWorld.y - 1.5));
return res;
}
var orbitScale: f32 = mix(0.82, 1.08, openAmt);
var spin: f32 = phase * TAU / 3.0;
for(var i: i32 = 0; i < 6; i = i + 1) {
var fi: f32 = f32(i);
var baseTheta: f32 = fi * (TAU / 6.0) + 0.38 + spin;
var orbitR: f32 = (1.18 + 0.36 * (fi - (2.0)*floor((fi)/(2.0))) + 0.14 * sin(fi * 2.1)) * orbitScale;
var yPos: f32 = 0.66 + 0.14 * sin(fi * 1.9 + phase * TAU) + 0.08 * (fi - (2.0)*floor((fi)/(2.0)));
var center: vec3f = vec3f(cos(baseTheta) * orbitR, yPos, sin(baseTheta) * orbitR);
var rad: f32 = (0.24 + 0.06 * sin(fi * 2.7)) * mix(0.84, 1.06, openAmt);
var lp: vec3f = pWorld - center;
var dSphere: f32 = length(lp) - (rad + 0.10);
if(dSphere > res.d) { continue; }
let _tmp1: vec2f = rot2(-baseTheta + 0.45 * sin(phase * TAU + fi)) * lp.xz;
lp = vec3f(_tmp1.x, lp.y, _tmp1.y);
let _tmp2: vec2f = rot2(0.28 * sin(fi * 1.7 + 0.5)) * lp.xy;
lp = vec3f(_tmp2.x, _tmp2.y, lp.z);
let _tmp3: vec2f = rot2(0.24 * cos(fi * 1.3)) * lp.yz;
lp = vec3f(lp.x, _tmp3.x, _tmp3.y);
var s: vec4f = evalSingleSakura(lp, rad);
if(s.x < res.d) {
res.d =  s.x;
res.centerMask =  s.y;
res.crease =  s.z;
res.radial =  s.w;
}
}
return res;}
fn evalLoosePetals(_arg_pWorld: vec3f,  _arg_openAmt: f32,  _arg_phase: f32) -> f32 {
    var pWorld = _arg_pWorld;
    var openAmt = _arg_openAmt;
    var phase = _arg_phase;

var rXZ: f32 = length(pWorld.xz);
if(rXZ < 0.65 || rXZ > 2.6 || pWorld.y < 0.18 || pWorld.y > 1.55) {
return max(max(0.75 - rXZ, rXZ - 2.45), max(0.22 - pWorld.y, pWorld.y - 1.45));
}
var dMin: f32 = 1e5;
var spread: f32 = mix(0.85, 1.12, openAmt);
var spin: f32 = phase * TAU / 3.0;
for(var i: i32 = 0; i < 8; i = i + 1) {
var fi: f32 = f32(i);
var a: f32 = fi * (TAU / 8.0) + 0.72 + spin * 1.5;
var rad: f32 = (1.02 + 0.62 * fract(fi * 0.618)) * spread;
var y: f32 = 0.48 + 0.42 * fract(fi * 0.37) + 0.10 * sin(phase * TAU + fi * 1.7);
var c: vec3f = vec3f(cos(a) * rad, y, sin(a) * rad);
var lp: vec3f = pWorld - c;
if(length(lp) - 0.14 > dMin) { continue; }
let _tmp4: vec2f = rot2(-a + phase * TAU * 0.5 + fi) * lp.xz;
lp = vec3f(_tmp4.x, lp.y, _tmp4.y);
let _tmp5: vec2f = rot2(0.55 * sin(phase * TAU + fi * 2.3)) * lp.xy;
lp = vec3f(_tmp5.x, _tmp5.y, lp.z);
var q: vec3f = lp / vec3f(0.095, 0.014, 0.055);
var d: f32 = (length(q) - 1.0) * 0.032;
dMin =  min(dMin, d);
}
return dMin;}
fn mapScene(_arg_p: vec3f) -> vec2f {
    var p = _arg_p;

var openAmt: f32 = clamp(u.open, 0.0, 1.0);
var phase: f32 = loopPhase();
var res: vec2f = vec2f(p.y, MAT_FLOOR);
var rose: RoseEval = evalRoseBloom(p, openAmt, phase);
if(rose.d < res.x) {
res =  vec2f(rose.d, MAT_ROSE);
}
var rib: RibbonEval = evalRibbons(p, openAmt, phase);
if(rib.d < res.x) {
res =  vec2f(rib.d, MAT_RIBBON);
}
var blos: BlossomEval = evalBlossoms(p, openAmt, phase);
if(blos.d < res.x) {
res =  vec2f(blos.d, MAT_BLOSSOM);
}
var dPetals: f32 = evalLoosePetals(p, openAmt, phase);
if(dPetals < res.x) {
res =  vec2f(dPetals, MAT_PETAL);
}
return res;}
fn calcNormal(_arg_p: vec3f,  _arg_t: f32) -> vec3f {
    var p = _arg_p;
    var t = _arg_t;

var e: f32 = clamp(0.0018 * t, 0.0015, 0.007);
var k: vec2f = vec2f(1.0, -1.0);
var n: vec3f = k.xyy * mapScene(p + k.xyy * e).x
           + k.yyx * mapScene(p + k.yyx * e).x
           + k.yxy * mapScene(p + k.yxy * e).x
           + k.xxx * mapScene(p + k.xxx * e).x;
return safeNormalize(n);}
fn raymarch(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_tMax: f32) -> vec2f {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var tMax = _arg_tMax;

var t: f32 = 0.05;
var matId: f32 = -1.0;
for(var i: i32 = 0; i < 96; i = i + 1) {
var p: vec3f = ro + rd * t;
var h: vec2f = mapScene(p);
if(h.x < 0.0015 * max(t, 1.0)) {
matId =  h.y;
return vec2f(t, matId);
}
t += h.x;
if(t > tMax) { break; }
}
return vec2f(-1.0, -1.0);}
fn shadeFloor(_arg_p: vec3f,  _arg_rd: vec3f,  _arg_tHit: f32,  _arg_openAmt: f32,  _arg_phase: f32,  _arg_neutral: bool) -> vec3f {
    var p = _arg_p;
    var rd = _arg_rd;
    var tHit = _arg_tHit;
    var openAmt = _arg_openAmt;
    var phase = _arg_phase;
    var neutral = _arg_neutral;

var gp: vec2f = rot2(0.24) * p.xz * 0.72;
var tileId: vec2f = floor(gp);
var tileUv: vec2f = fract(gp);
var fw: f32 = clamp(0.008 * tHit, 0.006, 0.035);
var edgeDist: vec2f = min(tileUv, 1.0 - tileUv);
var minEdge: f32 = min(edgeDist.x, edgeDist.y);
var groutMask: f32 = 1.0 - smoothstep(0.018, 0.018 + fw, minEdge);
var bevelMask: f32 = smoothstep(0.018, 0.032, minEdge) * (1.0 - smoothstep(0.032, 0.065, minEdge));
var tileTone: f32 = hash21(tileId);
var grain: f32 = fbm2(gp * 3.8 + tileTone * 11.0);
var scuff: f32 = smoothstep(0.68, 0.82, fbm2(gp * 9.5 + 3.1));
var baseCol: vec3f = select((COL_FLOOR_BASE * 0.24), vec3f(0.024), neutral);
var col: vec3f = baseCol * (0.84 + 0.28 * tileTone + 0.16 * (grain - 0.5));
col += (select(vec3f(0.009, 0.010, 0.015), vec3f(0.008), neutral)) * bevelMask;
col *= 1.0 - 0.22 * scuff;
var rArena: f32 = length(p.xz);
var rimStripe: f32 = smoothstep(0.11, 0.02, abs(rArena - 5.2));
var rimInk: f32 = smoothstep(0.16, 0.04, abs(rArena - 5.2)) * (1.0 - rimStripe);
var trimCol: vec3f = select(vec3f(0.14, 0.022, 0.045), vec3f(0.06), neutral);
col =  mix(col, trimCol, rimStripe * 0.90);
col =  mix(col, select(COL_INK, vec3f(0.004), neutral), rimInk * 0.90);
col =  mix(col, select(COL_INK, vec3f(0.004), neutral), groutMask * 0.92);
var rCenter: f32 = length(p.xz);
var bloomShadow: f32 = 1.0 - 0.58 * smoothstep(1.25, 0.55, rCenter);
col *= bloomShadow;
var spillRaw: f32 = exp(-rCenter * rCenter * (0.72 - 0.14 * openAmt)) * smoothstep(2.6, 0.8, rCenter);
var spillCel: f32 = 0.55 * smoothstep(0.08, 0.16, spillRaw) + 0.45 * smoothstep(0.32, 0.42, spillRaw);
var pulse: f32 = 0.92 + 0.08 * sin(phase * TAU);
var glowTint: vec3f = select(mix(COL_SAKURA_DEEP, COL_SAKURA_MID, 0.55), vec3f(0.09), neutral);
col += glowTint * spillCel * (0.055 + 0.045 * openAmt) * pulse;
var ribFloor: RibbonEval = evalRibbons(vec3f(p.x, 0.58, p.z), openAmt, phase);
var ribGlow: f32 = smoothstep(0.28, 0.04, max(ribFloor.d, 0.0)) * smoothstep(3.6, 0.9, rCenter);
col += (select(COL_SAKURA_MID, vec3f(0.045), neutral)) * ribGlow * (0.045 + 0.03 * openAmt);
var fog: f32 = 1.0 - exp(-tHit * tHit * 0.0075);
var fogCol: vec3f = select(vec3f(0.012, 0.014, 0.020), vec3f(0.018), neutral);
col =  mix(col, fogCol, clamp(fog, 0.0, 0.72));
return col;}
fn shadeHit(_arg_p: vec3f,  _arg_rd: vec3f,  _arg_matId: f32,  _arg_tHit: f32) -> vec3f {
    var p = _arg_p;
    var rd = _arg_rd;
    var matId = _arg_matId;
    var tHit = _arg_tHit;

var openAmt: f32 = clamp(u.open, 0.0, 1.0);
var phase: f32 = loopPhase();
var neutral: bool = (u.light_mode == 1);
if(matId == MAT_FLOOR) {
return shadeFloor(p, rd, tHit, openAmt, phase, neutral);
}
var n: vec3f = calcNormal(p, tHit);
var v: vec3f = -rd;
var lDir: vec3f = safeNormalize(vec3f(0.45, 0.84, 0.32));
var ndl: f32 = dot(n, lDir);
var ndv: f32 = clamp(dot(n, v), 0.0, 1.0);
var cel: f32 = cel3(ndl);
var inkFresnel: f32 = smoothstep(0.44, 0.20, ndv);
var inkCol: vec3f = select(COL_INK, vec3f(0.005), neutral);
var col: vec3f = vec3f(0.5);
if(matId == MAT_ROSE) {
var rose: RoseEval = evalRoseBloom(p, openAmt, phase);
var baseLight: vec3f;
var baseMid: vec3f;
var baseShadow: vec3f;
if(rose.tier < 0.5) {
baseLight =  mix(COL_PEARL_WHITE, COL_CREAM_GOLD, 0.18);
baseMid =  mix(COL_PEARL_WHITE, COL_SAKURA_LIGHT, 0.34 * (1.0 - rose.radial));
baseShadow =  mix(COL_PEARL_SHADOW, COL_SAKURA_DEEP, 0.42 * (1.0 - rose.radial));
}
 else if(rose.tier < 2.5) {
var tipBlend: f32 = smoothstep(0.58, 0.94, rose.radial);
baseLight =  mix(COL_SAKURA_LIGHT, COL_PEARL_WHITE, 0.68 * tipBlend);
baseMid =  mix(COL_SAKURA_MID, COL_SAKURA_LIGHT, 0.30 * tipBlend);
baseShadow =  COL_SAKURA_DEEP;
}
 else {
baseLight =  mix(COL_PEARL_WHITE, COL_SAKURA_LIGHT, 0.35);
baseMid =  COL_SAKURA_MID;
baseShadow =  COL_SAKURA_DEEP;
}
var c1: vec3f = mix(baseShadow, baseMid, smoothstep(0.34, 0.52, cel));
col =  mix(c1, baseLight, smoothstep(0.70, 0.86, cel));
var heartGlow: f32 = exp(-length(p.xz) * 2.4) * (0.10 + 0.12 * openAmt);
col += mix(COL_SAKURA_LIGHT, COL_CREAM_GOLD, 0.35) * heartGlow;
var creaseInk: vec3f = select(COL_ROSE_INK, vec3f(0.012), neutral);
col =  mix(col, creaseInk, smoothstep(0.15, 0.65, rose.crease) * 0.90);
col =  mix(col, inkCol, inkFresnel * 0.96);
}
 else if(matId == MAT_RIBBON) {
var rib: RibbonEval = evalRibbons(p, openAmt, phase);
var bandMid: f32 = smoothstep(-0.16, -0.06, rib.v);
var bandEdge: f32 = smoothstep(0.32, 0.42, rib.v);
var ribBase: vec3f = mix(mix(COL_PEARL_WHITE, COL_CREAM_GOLD, 0.55), COL_SAKURA_LIGHT, bandMid);
ribBase =  mix(ribBase, COL_SAKURA_MID, bandEdge);
var streak: f32 = 0.5 + 0.5 * sin(rib.v * 22.0 + sin(rib.u * 10.0 - phase * TAU * 2.0) * 1.6);
var streakMask: f32 = smoothstep(0.76, 0.90, streak) * smoothstep(0.08, 0.25, rib.u);
ribBase =  mix(ribBase, COL_PEARL_WHITE, streakMask * 0.35);
var ribShadow: vec3f = mix(COL_SAKURA_DEEP, ribBase * 0.55, 0.35);
col =  mix(ribShadow, ribBase, smoothstep(0.32, 0.58, cel));
col =  mix(col, COL_PEARL_WHITE, smoothstep(0.84, 0.96, cel) * 0.22);
var edgeInk: f32 = smoothstep(0.70, 0.84, abs(rib.v));
var innerInk: f32 = smoothstep(0.065, 0.015, abs(rib.v + 0.11)) * 0.55;
col =  mix(col, COL_ROSE_INK, innerInk);
col =  mix(col, inkCol, max(edgeInk * 0.96, inkFresnel * 0.92));
}
 else if(matId == MAT_BLOSSOM) {
var blos: BlossomEval = evalBlossoms(p, openAmt, phase);
var baseCol: vec3f = mix(COL_SAKURA_MID, COL_SAKURA_LIGHT, smoothstep(0.28, 0.88, blos.radial));
var shadCol: vec3f = COL_SAKURA_DEEP;
col =  mix(shadCol, baseCol, smoothstep(0.32, 0.62, cel));
col =  mix(col, COL_PEARL_WHITE, smoothstep(0.80, 0.94, cel) * 0.40);
col =  mix(col, COL_WARM_GOLD, blos.centerMask * 0.94);
col =  mix(col, COL_ROSE_INK, smoothstep(0.15, 0.65, blos.crease) * 0.88);
col =  mix(col, inkCol, inkFresnel * 0.95);
}
 else if(matId == MAT_PETAL) {
col =  mix(COL_SAKURA_DEEP, COL_SAKURA_MID, smoothstep(0.30, 0.55, cel));
col =  mix(col, COL_SAKURA_LIGHT, smoothstep(0.72, 0.90, cel));
col =  mix(col, inkCol, inkFresnel * 0.94);
}
if(neutral) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col =  vec3f(lum);
}
return col;}
fn evalSparklesAndGlow(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_tMax: f32,  _arg_openAmt: f32,  _arg_phase: f32,  _arg_neutral: bool) -> vec3f {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var tMax = _arg_tMax;
    var openAmt = _arg_openAmt;
    var phase = _arg_phase;
    var neutral = _arg_neutral;

var acc: vec3f = vec3f(0.0);
var bloomPos: vec3f = vec3f(0.0, 0.62, 0.0);
var tAura: f32 = dot(bloomPos - ro, rd);
if(tAura > 0.0 && tAura < tMax + 0.4) {
var closest: vec3f = ro + rd * tAura;
var dist: f32 = length(closest - bloomPos);
var aura: f32 = exp(-dist * dist * 1.95) * (0.08 + 0.09 * openAmt);
var auraCol: vec3f = select(mix(COL_SAKURA_MID, COL_CREAM_GOLD, 0.35), vec3f(0.14), neutral);
acc += auraCol * aura * smoothstep(tAura - 0.25, tAura + 0.35, tMax);
}
var camRight: vec3f = safeNormalize(cross(rd, vec3f(0.0, 1.0, 0.0)));
var camUp: vec3f = safeNormalize(cross(camRight, rd));
var starPos: array<vec3f, 6>;
starPos[0] =  vec3f(-0.08, 1.28, -1.35);
starPos[1] =  vec3f(0.78, 1.12, -0.92);
starPos[2] =  vec3f(1.62, 1.02, -0.32);
starPos[3] =  vec3f(-1.42, 0.88, 0.62);
starPos[4] =  vec3f(-0.62, 0.74, 1.05);
starPos[5] =  vec3f(0.06, 0.82, 1.45);
var starSize: array<f32, 6>;
starSize[0] =  0.28;
starSize[1] =  0.16;
starSize[2] =  0.23;
starSize[3] =  0.24;
starSize[4] =  0.15;
starSize[5] =  0.25;
var spread: f32 = mix(0.84, 1.06, openAmt);
var scaleBoost: f32 = mix(0.72, 1.12, openAmt);
for(var i: i32 = 0; i < 6; i = i + 1) {
var fi: f32 = f32(i);
var sp: vec3f = starPos[i] * vec3f(spread, 1.0, spread);
sp.y += 0.045 * sin(phase * TAU + fi * 1.15);
var tS: f32 = dot(sp - ro, rd);
if(tS <= 0.1 || tS > tMax) { continue; }
var diff: vec3f = (ro + rd * tS) - sp;
var p2: vec2f = vec2f(dot(diff, camRight), dot(diff, camUp));
var twinkle: f32 = 0.82 + 0.18 * sin(phase * TAU * 2.0 + fi * 1.4);
var sz: f32 = starSize[i] * scaleBoost * twinkle;
var q: vec2f = abs(p2) / max(sz, 1e-4);
q.x *= 1.18;
var astroid: f32 = sqrt(q.x + 1e-5) + sqrt(q.y + 1e-5);
var starCore: f32 = 1.0 - smoothstep(0.86, 0.98, astroid);
var starHalo: f32 = exp(-dot(p2, p2) / max(sz * sz * 0.20, 1e-4)) * 0.36;
var coreCol: vec3f = select(COL_CREAM_GOLD, vec3f(0.92), neutral);
var haloCol: vec3f = select(COL_WARM_GOLD, vec3f(0.45), neutral);
acc += coreCol * starCore * 0.96 + haloCol * starHalo;
}
return acc;}
fn evalBackdrop(_arg_rd: vec3f,  _arg_neutral: bool) -> vec3f {
    var rd = _arg_rd;
    var neutral = _arg_neutral;

var g: f32 = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
var low: vec3f = select(vec3f(0.012, 0.014, 0.020), vec3f(0.016), neutral);
var high: vec3f = select(vec3f(0.020, 0.022, 0.032), vec3f(0.028), neutral);
return mix(low, high, g);}
fn acesToneMap(_arg_x: vec3f) -> vec3f {
    var x = _arg_x;

x =  max(x, vec3f(0.0));
const a: f32 = 2.51;
const b: f32 = 0.03;
const c: f32 = 2.43;
const d: f32 = 0.59;
const e: f32 = 0.14;
return clamp((x * (a * x + b)) / max(x * (c * x + d) + e, vec3f(1e-5)), vec3f(0.0), vec3f(1.0));}
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
var uv: vec2f = (vec2f(frag_coord.x, u.res.y - frag_coord.y) - 0.5 * u.res.xy) / max(u.res.y, 1.0);
var openAmt: f32 = clamp(u.open, 0.0, 1.0);
var phase: f32 = loopPhase();
var neutral: bool = (u.light_mode == 1);
var ro: vec3f;
var ta: vec3f;
var fov: f32;
if(u.cam_mode == 1) {
ro =  vec3f(0.22, 1.82, 1.55);
ta =  vec3f(0.00, 0.62, 0.00);
fov =  1.65;
}
 else {
ro =  vec3f(0.08, 3.65, 2.72);
ta =  vec3f(0.00, 0.52, -0.04);
fov =  1.42;
}
var cw: vec3f = safeNormalize(ta - ro);
var cu: vec3f = safeNormalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = safeNormalize(uv.x * cu + uv.y * cv + fov * cw);
var tMax: f32 = 16.0;
var hit: vec2f = raymarch(ro, rd, tMax);
var col: vec3f;
var volMaxT: f32 = tMax;
if(hit.x > 0.0) {
var p: vec3f = ro + rd * hit.x;
col =  shadeHit(p, rd, hit.y, hit.x);
volMaxT =  hit.x;
}
 else {
col =  evalBackdrop(rd, neutral);
}
col += evalSparklesAndGlow(ro, rd, volMaxT, openAmt, phase, neutral);
col *= select(1.06, 1.04, neutral);
var vig: f32 = 1.0 - 0.14 * dot(uv, uv);
col *= clamp(vig, 0.80, 1.0);
col =  acesToneMap(col);
if(neutral) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col =  vec3f(lum);
}
col =  pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
return vec4f(col, 1.0);}
