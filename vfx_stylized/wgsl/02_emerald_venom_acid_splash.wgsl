// Ported from vfx_stylized/lib/02_emerald_venom_acid_splash.glsl by tools/wgsl mechanical translation + manual review.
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
const MAT_FLOOR: f32 = 1.0;
const MAT_ACID: f32 = 2.0;
const MAT_DROPLET: f32 = 3.0;
const MAT_SMOKE: f32 = 4.0;
fn hash12(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var p3: vec3f = fract(vec3f(p.xyx) * 0.1031);
p3 += dot(p3, p3.yzx + 33.33);
return fract((p3.x + p3.y) * p3.z);}
fn noise2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
f =  f * f * (3.0 - 2.0 * f);
var a: f32 = hash12(i);
var b: f32 = hash12(i + vec2f(1.0, 0.0));
var c: f32 = hash12(i + vec2f(0.0, 1.0));
var d: f32 = hash12(i + vec2f(1.0, 1.0));
return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);}
fn fbm2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
var rot: mat2x2f = mat2x2f(0.8, 0.6, -0.6, 0.8);
for(var i: i32 = 0; i < 4; i = i + 1) {
v += a * noise2(p);
p =  rot * p * 2.03 + vec2f(11.3, 7.1);
a *= 0.5;
}
return v;}
fn rot2(_arg_a: f32) -> mat2x2f {
    var a = _arg_a;

var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, -s, s, c);}
fn smin(_arg_a: f32,  _arg_b: f32,  _arg_k: f32) -> f32 {
    var a = _arg_a;
    var b = _arg_b;
    var k = _arg_k;

var h: f32 = max(k - abs(a - b), 0.0) / max(k, 1e-5);
return min(a, b) - h * h * k * 0.25;}
fn smax(_arg_a: f32,  _arg_b: f32,  _arg_k: f32) -> f32 {
    var a = _arg_a;
    var b = _arg_b;
    var k = _arg_k;

return -smin(-a, -b, k);}
fn sdSphere(_arg_p: vec3f,  _arg_r: f32) -> f32 {
    var p = _arg_p;
    var r = _arg_r;

return length(p) - r;}
fn sdCapsule(_arg_p: vec3f,  _arg_a: vec3f,  _arg_b: vec3f,  _arg_r1: f32,  _arg_r2: f32) -> f32 {
    var p = _arg_p;
    var a = _arg_a;
    var b = _arg_b;
    var r1 = _arg_r1;
    var r2 = _arg_r2;

var pa: vec3f = p - a;
var ba: vec3f = b - a;
var h: f32 = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
return length(pa - ba * h) - mix(r1, r2, h);}
fn getPhase() -> f32 {
return fract(u.time / 3.0) * TAU;}
fn getOpen() -> f32 {
return clamp(u.open, 0.0, 1.0);}
fn sdAcidCrown(_arg_p: vec3f,  _arg_ph: f32,  _arg_openAmt: f32) -> f32 {
    var p = _arg_p;
    var ph = _arg_ph;
    var openAmt = _arg_openAmt;

var d: f32 = 1e5;
var pulse: f32 = sin(ph) * 0.045 + sin(ph * 2.0 + 0.7) * 0.02;
var crownH: f32 = mix(1.22, 1.68, openAmt) + pulse;
if(p.y < 0.65 && length(p.xz) < 1.55) {
var ang: f32 = atan2(p.z, p.x);
var rXZ: f32 = length(p.xz);
var lobe: f32 = 0.80
                   + 0.11 * sin(ang * 5.0 + 0.4)
                   + 0.08 * cos(ang * 3.0 - 1.1)
                   + 0.05 * sin(ang * 8.0 + 2.0)
                   + 0.02 * sin(ang * 4.0 + ph);
lobe *= mix(0.95, 1.06, openAmt);
var edgeH: f32 = 0.075 + 0.025 * smoothstep(lobe, lobe * 0.35, rXZ);
var q: vec2f = vec2f(rXZ - lobe, p.y - edgeH * 0.5);
var dPuddle: f32 = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - 0.045;
dPuddle =  max(dPuddle, -p.y - 0.01);
var collarR: f32 = 0.28 + 0.03 * sin(ang * 6.0 - ph);
var dCollar: f32 = length(vec2f(rXZ - collarR, p.y - 0.11)) - 0.11;
dPuddle =  smin(dPuddle, dCollar, 0.10);
for(var i: i32 = 0; i < 10; i = i + 1) {
var fi: f32 = f32(i);
var bAng: f32 = fi * 0.6283185 + 0.35 * sin(fi * 2.1);
var bDist: f32 = mix(0.26, 0.68, fract(fi * 0.37 + 0.15));
var bWave: f32 = 0.5 + 0.5 * sin(ph + fi * 1.37);
var bRad: f32 = mix(0.065, 0.145, fract(fi * 0.61)) * (0.78 + 0.30 * bWave);
var bPos: vec3f = vec3f(cos(bAng) * bDist, bRad * 0.58 + 0.02, sin(bAng) * bDist);
var dBub: f32 = sdSphere(p - bPos, bRad);
dPuddle =  smin(dPuddle, dBub, 0.055);
}
var sat1: vec3f = vec3f(-0.98, 0.018, 0.34);
var sat2: vec3f = vec3f(-0.82, 0.016, 0.72);
var sat3: vec3f = vec3f(0.88, 0.016, 0.25);
var dSat: f32 = min(length((p - sat1) * vec3f(1.0, 3.6, 1.35)) - 0.075, min(length((p - sat2) * vec3f(1.0, 3.8, 1.25)) - 0.068, length((p - sat3) * vec3f(1.1, 3.8, 1.45)) - 0.065));
dPuddle =  min(dPuddle, max(dSat, -p.y));
d =  min(d, dPuddle);
}
if(p.y > -0.05 && p.y < crownH + 0.75 && length(p.xz) < 1.55) {
var q: vec3f = p;
q.x -= 0.03 * sin(q.y * 2.2 - ph) * smoothstep(0.0, 1.2, q.y);
q.z -= 0.025 * cos(q.y * 1.9 - ph) * smoothstep(0.0, 1.2, q.y);
var t: f32 = clamp(q.y / max(crownH, 0.1), 0.0, 1.0);
var ang: f32 = atan2(q.z, q.x);
var rXZ: f32 = length(q.xz);
var flare: f32 = 0.145 + 0.08 * t + 0.44 * pow(t, 2.35) * mix(0.88, 1.12, openAmt);
var flute: f32 = (0.016 * sin(ang * 7.0 + t * 1.4) + 0.010 * cos(ang * 11.0 - t * 2.1))
                    * smoothstep(0.05, 0.55, t);
var targetR: f32 = flare + flute;
var crownWave: f32 = 0.14 * pow(0.5 + 0.5 * sin(ang * 8.0 + 0.25), 1.6)
                        + 0.06 * sin(ang * 5.0 - 0.9 + ph * 0.0);
var localTop: f32 = crownH + crownWave * mix(0.85, 1.25, openAmt);
var wallThick: f32 = mix(0.11, 0.036, smoothstep(0.08, 0.45, t));
var radialDist: f32 = abs(rXZ - targetR) - wallThick;
var coreFill: f32 = rXZ - targetR;
var stemShell: f32 = mix(coreFill, radialDist, smoothstep(0.10, 0.36, t));
var topCut: f32 = q.y - localTop;
var botCut: f32 = -q.y - 0.02;
var dCup: f32 = smax(stemShell, topCut, 0.045);
dCup =  max(dCup, botCut);
var rimDist: f32 = length(vec2f(rXZ - targetR, q.y - localTop)) - (0.042 + 0.012 * sin(ang * 8.0));
dCup =  smin(dCup, rimDist, 0.04);
var dSpikes: f32 = 1e5;
for(var i: i32 = 0; i < 9; i = i + 1) {
var fi: f32 = f32(i);
var sAng: f32 = fi * (TAU / 9.0) + 0.18 + 0.06 * sin(fi * 3.1);
var sOpen: f32 = mix(0.85, 1.18, openAmt);
var sBob: f32 = 0.035 * sin(ph + fi * 1.65);
var baseR: f32 = (0.145 + 0.08 + 0.44 * mix(0.88, 1.12, openAmt)) * 0.98;
var baseY: f32 = crownH + 0.04;
var pA: vec3f = vec3f(cos(sAng) * baseR, baseY, sin(sAng) * baseR);
var heightVar: f32 = mix(0.28, 0.56, fract(fi * 0.43 + 0.25)) * sOpen + sBob;
var outVar: f32 = mix(0.24, 0.48, fract(fi * 0.67 + 0.10)) * sOpen;
var pB: vec3f = vec3f(cos(sAng) * (baseR + outVar), baseY + heightVar, sin(sAng) * (baseR + outVar));
var dTendril: f32 = sdCapsule(q, pA, pB, 0.048, 0.017);
var tipR: f32 = mix(0.036, 0.056, fract(fi * 0.53 + 0.1));
var dTip: f32 = sdSphere(q - pB, tipR);
var dOne: f32 = smin(dTendril, dTip, 0.032);
dSpikes =  min(dSpikes, dOne);
}
dCup =  smin(dCup, dSpikes, 0.055);
d =  smin(d, dCup, 0.09);
}
return d;}
fn sdDroplets(_arg_p: vec3f,  _arg_ph: f32,  _arg_openAmt: f32) -> f32 {
    var p = _arg_p;
    var ph = _arg_ph;
    var openAmt = _arg_openAmt;

var d: f32 = 1e5;
var spread: f32 = mix(0.92, 1.16, openAmt);
var lift: f32 = mix(-0.08, 0.22, openAmt);
var drops: array<vec4f, 13> = array<vec4f, 13>(
        vec4(-1.02, 1.98, 0.18, 0.105), 
        vec4(0.42, 2.18, -0.25, 0.092), 
        vec4(1.24, 0.86, 0.32, 0.112), 
        vec4(-0.92, 0.72, 0.42, 0.095), 
        vec4(0.74, 0.62, 0.48, 0.072), 
        vec4(-1.08, 1.54, -0.08, 0.068), 
        vec4(1.08, 1.58, -0.10, 0.074), 
        vec4(-0.34, 2.02, -0.35, 0.052), 
        vec4(1.22, 1.96, -0.30, 0.042), 
        vec4(-0.56, 0.88, 0.22, 0.038), 
        vec4(0.82, 1.28, 0.20, 0.036), 
        vec4(0.05, 1.92, 0.34, 0.045), 
        vec4(-0.48, 0.56, 0.52, 0.034)  
    );
for(var i: i32 = 0; i < 13; i = i + 1) {
var fi: f32 = f32(i);
var pos: vec3f = drops[i].xyz;
let _tmp0: vec2f = pos.xz * (spread);
pos = vec3f(_tmp0.x, pos.y, _tmp0.y);
pos.y += lift;
pos.y += 0.065 * sin(ph + fi * 1.19);
pos.x += 0.025 * cos(ph + fi * 1.73);
var r: f32 = drops[i].w * (0.94 + 0.08 * sin(ph * 2.0 + fi));
d =  min(d, sdSphere(p - pos, r));
}
return d;}
fn sdSmoke(_arg_p: vec3f,  _arg_ph: f32,  _arg_openAmt: f32) -> f32 {
    var p = _arg_p;
    var ph = _arg_ph;
    var openAmt = _arg_openAmt;

var d: f32 = 1e5;
var drift: f32 = 0.08 * sin(ph);
var drift2: f32 = 0.06 * cos(ph);
var pL: vec3f = p - vec3f(-1.55 - 0.10 * openAmt + drift, 1.18 + drift2, 0.15);
if(length(pL) < 1.15) {
var cL: f32 = sdSphere(pL - vec3f(-0.22, 0.14, 0.00), 0.38);
cL =  smin(cL, sdSphere(pL - vec3f(0.14, -0.02, 0.04), 0.27), 0.12);
cL =  smin(cL, sdSphere(pL - vec3f(-0.48, -0.06, -0.08), 0.30), 0.14);
var tailL: f32 = sdCapsule(pL, vec3f(0.24, -0.05, 0.04), vec3f(0.64, -0.24 + 0.04 * sin(ph + 1.0), 0.10), 0.14, 0.022);
cL =  smin(cL, tailL, 0.09);
d =  min(d, cL);
}
var pR: vec3f = p - vec3f(1.52 + 0.08 * openAmt - drift, 2.26 - drift2, -0.25);
if(length(pR) < 1.20) {
var cR: f32 = sdSphere(pR - vec3f(0.18, 0.16, 0.00), 0.42);
cR =  smin(cR, sdSphere(pR - vec3f(-0.18, 0.02, 0.06), 0.30), 0.14);
cR =  smin(cR, sdSphere(pR - vec3f(0.48, -0.02, -0.05), 0.32), 0.15);
var tailR: f32 = sdCapsule(pR, vec3f(-0.26, -0.04, 0.05), vec3f(-0.72, -0.34 + 0.04 * cos(ph), 0.08), 0.15, 0.020);
cR =  smin(cR, tailR, 0.09);
d =  min(d, cR);
}
return d;}
fn mapForeground(_arg_p: vec3f,  _arg_ph: f32,  _arg_openAmt: f32) -> vec2f {
    var p = _arg_p;
    var ph = _arg_ph;
    var openAmt = _arg_openAmt;

var dAcid: f32 = sdAcidCrown(p, ph, openAmt);
var dDrop: f32 = sdDroplets(p, ph, openAmt);
var dSmoke: f32 = sdSmoke(p, ph, openAmt);
var res: vec2f = vec2f(dAcid, MAT_ACID);
if(dDrop < res.x) { res =  vec2f(dDrop, MAT_DROPLET); }
if(dSmoke < res.x) { res =  vec2f(dSmoke, MAT_SMOKE); }
return res;}
fn mapScene(_arg_p: vec3f,  _arg_ph: f32,  _arg_openAmt: f32) -> vec2f {
    var p = _arg_p;
    var ph = _arg_ph;
    var openAmt = _arg_openAmt;

var res: vec2f = vec2f(p.y, MAT_FLOOR);
var fg: vec2f = mapForeground(p, ph, openAmt);
if(fg.x < res.x) { res =  fg; }
return res;}
fn calcNormal(_arg_p: vec3f,  _arg_ph: f32,  _arg_openAmt: f32,  _arg_matId: f32) -> vec3f {
    var p = _arg_p;
    var ph = _arg_ph;
    var openAmt = _arg_openAmt;
    var matId = _arg_matId;

const h: f32 = 0.0022;
const k: vec2f = vec2f(1.0, -1.0);
var n: vec3f;
if(matId == MAT_FLOOR) {
return vec3f(0.0, 1.0, 0.0);
}
 else if(matId == MAT_DROPLET) {
n =  k.xyy * sdDroplets(p + k.xyy * h, ph, openAmt) +
            k.yyx * sdDroplets(p + k.yyx * h, ph, openAmt) +
            k.yxy * sdDroplets(p + k.yxy * h, ph, openAmt) +
            k.xxx * sdDroplets(p + k.xxx * h, ph, openAmt);
}
 else if(matId == MAT_SMOKE) {
n =  k.xyy * sdSmoke(p + k.xyy * h, ph, openAmt) +
            k.yyx * sdSmoke(p + k.yyx * h, ph, openAmt) +
            k.yxy * sdSmoke(p + k.yxy * h, ph, openAmt) +
            k.xxx * sdSmoke(p + k.xxx * h, ph, openAmt);
}
 else {
n =  k.xyy * sdAcidCrown(p + k.xyy * h, ph, openAmt) +
            k.yyx * sdAcidCrown(p + k.yyx * h, ph, openAmt) +
            k.yxy * sdAcidCrown(p + k.yxy * h, ph, openAmt) +
            k.xxx * sdAcidCrown(p + k.xxx * h, ph, openAmt);
}
var lenN: f32 = length(n);
return select(vec3f(0.0, 1.0, 0.0), (n / lenN), (lenN > 1e-6));}
fn calcHardShadow(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_ph: f32,  _arg_openAmt: f32) -> f32 {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var ph = _arg_ph;
    var openAmt = _arg_openAmt;

var t: f32 = 0.05;
var minD: f32 = 1.0;
for(var i: i32 = 0; i < 36; i = i + 1) {
var h: f32 = mapForeground(ro + rd * t, ph, openAmt).x;
minD =  min(minD, 14.0 * h / max(t, 0.05));
if(h < 0.002) { return 0.0; }
t += clamp(h, 0.025, 0.28);
if(t > 6.0) { break; }
}
return smoothstep(0.18, 0.32, minD);}
fn calcAO(_arg_p: vec3f,  _arg_n: vec3f,  _arg_ph: f32,  _arg_openAmt: f32) -> f32 {
    var p = _arg_p;
    var n = _arg_n;
    var ph = _arg_ph;
    var openAmt = _arg_openAmt;

var occ: f32 = 0.0;
var w: f32 = 1.0;
for(var i: i32 = 1; i <= 4; i = i + 1) {
var h: f32 = 0.035 * f32(i);
var d: f32 = mapScene(p + n * h, ph, openAmt).x;
occ += (h - d) * w;
w *= 0.55;
}
return clamp(1.0 - 3.2 * occ, 0.0, 1.0);}
fn shadeFloor(_arg_p: vec3f,  _arg_rd: vec3f,  _arg_lightDir: vec3f,  _arg_ph: f32,  _arg_openAmt: f32) -> vec3f {
    var p = _arg_p;
    var rd = _arg_rd;
    var lightDir = _arg_lightDir;
    var ph = _arg_ph;
    var openAmt = _arg_openAmt;

var baseTile: vec3f = vec3f(0.08, 0.09, 0.12);
var inkCol: vec3f = vec3f(0.024, 0.022, 0.034);
var gPos: vec2f = rot2(0.18) * p.xz;
var tileScale: vec2f = vec2f(1.15, 1.15);
var cellId: vec2f = floor(gPos / tileScale);
var cellUV: vec2f = fract(gPos / tileScale);
var hTile: f32 = hash12(cellId);
var grit: f32 = fbm2(gPos * 9.5) * 0.5 + noise2(gPos * 28.0) * 0.5;
var col: vec3f = baseTile * (0.86 + 0.28 * hTile);
col += vec3f(0.015, 0.014, 0.022) * (grit - 0.5);
var distScale: f32 = 1.0 + 0.09 * length(p.xz);
var groutW: f32 = 0.028 * distScale;
var gx: f32 = min(cellUV.x, 1.0 - cellUV.x);
var gy: f32 = min(cellUV.y, 1.0 - cellUV.y);
var grout: f32 = smoothstep(groutW * 0.65, groutW * 1.15, min(gx, gy));
var bevel: f32 = smoothstep(groutW * 1.1, groutW * 2.2, min(gx, gy))
                - smoothstep(groutW * 2.2, groutW * 3.8, min(gx, gy));
col += vec3f(0.022, 0.024, 0.034) * bevel;
col =  mix(inkCol, col, grout);
var rArena: f32 = length(p.xz);
if(rArena > 4.6) {
var rimBand: f32 = smoothstep(4.75, 4.82, rArena) * (1.0 - smoothstep(5.32, 5.40, rArena));
var rimSeg: f32 = step(0.05, fract(atan2(p.z, p.x) * 4.0 / PI));
var crimsonTrim: vec3f = vec3f(0.28, 0.08, 0.14) * (0.75 + 0.25 * rimSeg);
col =  mix(col, crimsonTrim, rimBand * 0.85);
var rimEdge: f32 = smoothstep(0.06, 0.01, abs(rArena - 4.78))
                      + smoothstep(0.06, 0.01, abs(rArena - 5.36));
col =  mix(col, inkCol, clamp(rimEdge, 0.0, 1.0));
var outerVoid: f32 = smoothstep(5.35, 6.2, rArena);
col =  mix(col, vec3f(0.042, 0.038, 0.055), outerVoid);
}
var emissiveScale: f32 = select(1.0, 0.0, (u.light_mode == 1));
var acidGlow: f32 = exp(-max(rArena - 0.72, 0.0) * 1.65);
col += vec3f(0.11, 0.26, 0.06) * acidGlow * (0.85 + 0.15 * sin(ph)) * emissiveScale;
var violetCenter: vec2f = vec2f(1.55, 1.35);
var violetGlow: f32 = exp(-length(p.xz - violetCenter) * 0.72);
col += vec3f(0.22, 0.06, 0.34) * violetGlow * 0.85 * emissiveScale;
var sh: f32 = calcHardShadow(p + vec3f(0.0, 0.015, 0.0), lightDir, ph, openAmt);
col =  mix(inkCol * 1.05, col, mix(0.20, 1.0, sh));
var fog: f32 = smoothstep(4.5, 13.5, length(p.xz));
col =  mix(col, vec3f(0.045, 0.042, 0.060), fog * 0.85);
return col;}
fn shadeAcid(_arg_p: vec3f,  _arg_n: vec3f,  _arg_v: vec3f,  _arg_lightDir: vec3f,  _arg_ph: f32,  _arg_ao: f32) -> vec3f {
    var p = _arg_p;
    var n = _arg_n;
    var v = _arg_v;
    var lightDir = _arg_lightDir;
    var ph = _arg_ph;
    var ao = _arg_ao;

var inkCol: vec3f = vec3f(0.022, 0.020, 0.032);
var ndl: f32 = dot(n, lightDir);
var ndv: f32 = max(dot(n, v), 0.0);
var bandMid: f32 = smoothstep(-0.08, -0.02, ndl);
var bandHigh: f32 = smoothstep(0.42, 0.48, ndl);
var colShadow: vec3f = vec3f(0.11, 0.36, 0.14);
var colMid: vec3f = vec3f(0.38, 0.84, 0.22);
var colHigh: vec3f = vec3f(0.76, 0.96, 0.34);
var col: vec3f = mix(colShadow, colMid, bandMid);
col =  mix(col, colHigh, bandHigh);
var innerCup: f32 = smoothstep(0.55, 1.35, p.y) * smoothstep(0.0, 0.45, -dot(n.xz, normalize(p.xz + 1e-4)));
col =  mix(col, vec3f(0.22, 0.68, 0.24), innerCup * 0.62);
var rimDir: vec3f = normalize(vec3f(0.85, -0.25, -0.35));
var violetRim: f32 = smoothstep(0.32, 0.44, dot(n, rimDir)) * (1.0 - bandHigh) * smoothstep(0.15, 0.45, p.y);
col =  mix(col, vec3f(0.46, 0.14, 0.82), violetRim * 0.88);
var hVec: vec3f = normalize(lightDir + v);
var spec: f32 = pow(max(dot(n, hVec), 0.0), 36.0);
var specBand: f32 = smoothstep(0.48, 0.56, spec);
col =  mix(col, vec3f(0.95, 0.99, 0.84), specBand * 0.92);
var crease: f32 = smoothstep(0.48, 0.30, ao);
col =  mix(col, inkCol, crease * 0.85);
var inkFresnel: f32 = 1.0 - smoothstep(0.20, 0.30, ndv);
col =  mix(col, inkCol, inkFresnel);
return col;}
fn shadeDroplet(_arg_p: vec3f,  _arg_n: vec3f,  _arg_v: vec3f,  _arg_lightDir: vec3f) -> vec3f {
    var p = _arg_p;
    var n = _arg_n;
    var v = _arg_v;
    var lightDir = _arg_lightDir;

var inkCol: vec3f = vec3f(0.022, 0.020, 0.032);
var ndl: f32 = dot(n, lightDir);
var ndv: f32 = max(dot(n, v), 0.0);
var b1: f32 = smoothstep(-0.18, -0.10, ndl);
var b2: f32 = smoothstep(0.28, 0.36, ndl);
var col: vec3f = mix(vec3f(0.12, 0.34, 0.14), vec3f(0.48, 0.89, 0.22), b1);
col =  mix(col, vec3f(0.80, 0.97, 0.36), b2);
var bounceDir: vec3f = normalize(vec3f(0.75, -0.65, -0.15));
var vCrescent: f32 = smoothstep(0.42, 0.54, dot(n, bounceDir)) * (1.0 - b2);
col =  mix(col, vec3f(0.50, 0.16, 0.86), vCrescent * 0.92);
var hVec: vec3f = normalize(lightDir + v);
var specDot: f32 = smoothstep(0.915, 0.935, dot(n, hVec));
col =  mix(col, vec3f(0.96, 0.99, 0.90), specDot);
var inkRing: f32 = 1.0 - smoothstep(0.26, 0.36, ndv);
col =  mix(col, inkCol, inkRing);
return col;}
fn shadeSmoke(_arg_p: vec3f,  _arg_n: vec3f,  _arg_v: vec3f,  _arg_lightDir: vec3f,  _arg_ao: f32) -> vec3f {
    var p = _arg_p;
    var n = _arg_n;
    var v = _arg_v;
    var lightDir = _arg_lightDir;
    var ao = _arg_ao;

var inkCol: vec3f = vec3f(0.022, 0.020, 0.032);
var ndl: f32 = dot(n, lightDir);
var ndv: f32 = max(dot(n, v), 0.0);
var litBand: f32 = smoothstep(-0.06, 0.04, ndl * 0.72 + n.y * 0.45);
var violetShadow: vec3f = vec3f(0.48, 0.16, 0.86);
var pastelLime: vec3f = vec3f(0.72, 0.96, 0.62);
var col: vec3f = mix(violetShadow, pastelLime, litBand);
var topRim: f32 = smoothstep(0.52, 0.62, n.y);
col =  mix(col, vec3f(0.82, 0.98, 0.72), topRim * 0.45);
var crease: f32 = smoothstep(0.56, 0.40, ao);
col =  mix(col, inkCol, crease * 0.75);
var inkEdge: f32 = 1.0 - smoothstep(0.22, 0.33, ndv);
col =  mix(col, inkCol, inkEdge);
return col;}
fn getLightDir() -> vec3f {
if(u.light_mode == 1) {
return normalize(vec3f(0.55, 0.72, -0.45));
}
 else if(u.light_mode == 2) {
return normalize(vec3f(-0.15, 0.96, 0.25));
}
return normalize(vec3f(-0.62, 0.76, 0.38));}
fn setupCamera(_arg_uv: vec2f, ro: ptr<function, vec3f>, rd: ptr<function, vec3f>) {
    var uv = _arg_uv;

var ta: vec3f = vec3f(0.0, 0.92, 0.0);
var fov: f32 = 1.55;
if(u.cam_mode == 1) {
*ro =  vec3f(-0.35, 1.05, 2.85);
ta =  vec3f(0.0, 1.08, 0.0);
fov =  1.45;
}
 else if(u.cam_mode == 2) {
*ro =  vec3f(0.0, 3.85, 2.15);
ta =  vec3f(0.0, 0.45, 0.0);
fov =  1.50;
}
 else {
*ro =  vec3f(0.0, 2.18, 3.62);
ta =  vec3f(0.0, 0.95, 0.0);
fov =  1.62;
}
var cw: vec3f = normalize(ta - *ro);
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
*rd =  normalize(uv.x * cu + uv.y * cv + fov * cw);}
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
var res: vec2f = max(vec2f(u.res), vec2f(1.0));
var uv: vec2f = (vec2f(frag_coord.x, u.res.y - frag_coord.y) - 0.5 * res) / min(res.x, res.y);
var ph: f32 = getPhase();
var openAmt: f32 = getOpen();
var lightDir: vec3f = getLightDir();
var ro: vec3f;
var rd: vec3f;
setupCamera(uv, &ro, &rd);
var t: f32 = 0.0;
var tMax: f32 = 16.0;
var matId: f32 = 0.0;
var minFgDist: f32 = 1e5;
var minFgT: f32 = 1e5;
for(var i: i32 = 0; i < 96; i = i + 1) {
var p: vec3f = ro + rd * t;
var fg: vec2f = mapForeground(p, ph, openAmt);
if(fg.x < minFgDist) {
minFgDist =  fg.x;
minFgT =  t;
}
var sc: vec2f = vec2f(p.y, MAT_FLOOR);
if(fg.x < sc.x) { sc =  fg; }
if(sc.x < 0.0018) {
matId =  sc.y;
break;
}
t += sc.x * 0.85;
if(t > tMax) { break; }
}
var inkCol: vec3f = vec3f(0.022, 0.020, 0.032);
var bgCol: vec3f = mix(vec3f(0.048, 0.044, 0.064), vec3f(0.032, 0.030, 0.046), clamp(uv.y * 1.4 + 0.3, 0.0, 1.0));
var col: vec3f = bgCol;
if(matId > 0.5) {
var p: vec3f = ro + rd * t;
var n: vec3f = calcNormal(p, ph, openAmt, matId);
var v: vec3f = -rd;
if(matId == MAT_FLOOR) {
col =  shadeFloor(p, rd, lightDir, ph, openAmt);
}
 else if(matId == MAT_ACID) {
var ao: f32 = calcAO(p, n, ph, openAmt);
col =  shadeAcid(p, n, v, lightDir, ph, ao);
}
 else if(matId == MAT_DROPLET) {
col =  shadeDroplet(p, n, v, lightDir);
}
 else if(matId == MAT_SMOKE) {
var ao: f32 = calcAO(p, n, ph, openAmt);
col =  shadeSmoke(p, n, v, lightDir, ao);
}
}
if(matId == 0.0 || matId == MAT_FLOOR) {
var haloWidth: f32 = 0.0095 * max(minFgT, 1.0);
var inkHalo: f32 = 1.0 - smoothstep(haloWidth * 0.65, haloWidth * 1.15, minFgDist);
col =  mix(col, inkCol, inkHalo);
}
var vig: f32 = 1.0 - 0.16 * dot(uv, uv);
col *= clamp(vig, 0.72, 1.0);
col =  col / (1.0 + 0.06 * max(col - 0.85, vec3f(0.0)));
col =  clamp(col, vec3f(0.018), vec3f(0.985));
if(u.light_mode == 1) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col =  vec3f(lum);
}
return vec4f(col, 1.0);}
