// Tearing membrane crack tip
// Ported from deformation/lib/07_tearing_membrane_crack_tip.glsl.
// The standard Uniforms block supplies grayscale and macro modes; this study
// already uses uOpen/uLightMode/uCamMode semantics internally.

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

fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

const PI: f32 = 3.14159265359;
const Y_SHEET: f32 = 0.72;
const X_HALF: f32 = 1.42;
const Z_HALF: f32 = 0.88;

const MAT_BENCH: f32 = 0.0;
const MAT_MEMBRANE: f32 = 1.0;
const MAT_DARK_ANODIZED: f32 = 2.0;
const MAT_BRUSHED_ALUM: f32 = 3.0;

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.xyx) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn noise2D(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash12(i + vec2f(0.0, 0.0)), hash12(i + vec2f(1.0, 0.0)), uu.x),
        mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), uu.x),
        uu.y);
}

fn fbm2(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, 0.60, -0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise2D(p);
        p = m * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn sdRoundBox(p: vec3f, b: vec3f, r: f32) -> f32 {
    let q = abs(p) - b + r;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

fn sdCylinderY(p: vec3f, r: f32, h: f32) -> f32 {
    let d = abs(vec2f(length(p.xz), p.y)) - vec2f(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdCylinderX(p: vec3f, r: f32, h: f32) -> f32 {
    let d = abs(vec2f(length(p.yz), p.x)) - vec2f(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdCappedConeY(p: vec3f, h: f32, r1: f32, r2: f32) -> f32 {
    let q = vec2f(length(p.xz), p.y);
    let k1 = vec2f(r2, h);
    let k2 = vec2f(r2 - r1, 2.0 * h);
    let ca = vec2f(q.x - min(q.x, select(r2, r1, q.y < 0.0)), abs(q.y) - h);
    let cb = q - k1 + k2 * clamp(dot(k1 - q, k2) / dot(k2, k2), 0.0, 1.0);
    let s = select(1.0, -1.0, cb.x < 0.0 && ca.y < 0.0);
    return s * sqrt(min(dot(ca, ca), dot(cb, cb)));
}

fn sdArcLip(p: vec2f, R: f32, thetaMax: f32, dir: f32) -> f32 {
    if (R < 1e-4 || thetaMax < 1e-3) {
        return length(p);
    }
    let c = vec2f(0.0, dir * R);
    let v = p - c;
    let a = atan2(-v.x, -dir * v.y);
    if (a >= 0.0 && a <= thetaMax) {
        return abs(length(v) - R);
    }
    let p0 = vec2f(0.0, 0.0);
    let p1 = vec2f(-R * sin(thetaMax), dir * R * (1.0 - cos(thetaMax)));
    return min(length(p - p0), length(p - p1));
}

fn getOpen() -> f32 {
    let base = clamp(u.open, 0.0, 1.0);
    let tremor = 0.008 * sin(u.time * 1.45) * (0.4 + 0.6 * base);
    return clamp(base + tremor, 0.0, 1.0);
}

fn getCrackTipZ(openVal: f32) -> f32 {
    return mix(0.42, -0.56, openVal);
}

fn getCrackCenterX(z: f32, zTip: f32) -> f32 {
    let s = max(z - zTip, 0.0);
    return 0.016 * sin(z * 3.1 + 0.5) * smoothstep(0.0, 0.45, s);
}

fn getCrackGap(sp: f32, openVal: f32) -> f32 {
    let wOpen = mix(0.24, 0.56, openVal);
    return wOpen * sp * (0.34 + 0.66 * smoothstep(0.0, 0.65, sp)) / (0.65 + 0.45 * sp);
}

fn getCurlRadius(sp: f32, openVal: f32, scale: f32) -> f32 {
    let rMax = mix(0.072, 0.132, openVal) * scale;
    return rMax * smoothstep(0.0, 0.68, sp) * pow(clamp(sp * 1.25, 0.0, 1.0), 0.35);
}

fn getStressField(p: vec3f, openVal: f32) -> f32 {
    let q = p - vec3f(0.0, Y_SHEET, 0.0);
    let zTip = getCrackTipZ(openVal);
    let xc = getCrackCenterX(q.z, zTip);
    let dx = q.x - xc;
    let s = q.z - zTip;

    let rAhead = length(vec2f(dx * 0.92, (s + 0.075) * 1.15));
    let ang = atan2(abs(dx), max(-s, 0.001));
    let lobe = 1.0 + 0.28 * sin(ang * 2.0);
    let tipHalo = exp(-rAhead * rAhead * (9.5 / (lobe * lobe))) * smoothstep(0.18, -0.02, s);

    let rCore = length(vec2f(dx * 1.15, s * 1.35));
    let tipCore = exp(-rCore * rCore * 38.0);

    let sp = max(s, 0.0);
    let gap = getCrackGap(sp, openVal);
    let edgeDist = abs(abs(dx) - gap);
    let lipStrain = exp(-edgeDist * edgeDist * 65.0) * smoothstep(0.0, 0.12, sp) * 0.42;

    return clamp(tipHalo * 0.85 + tipCore * 0.95 + lipStrain, 0.0, 1.0);
}

fn mapMembraneHalf(q: vec3f, side: f32, openVal: f32, zTip: f32) -> f32 {
    let zClamped = clamp(q.z, -Z_HALF, Z_HALF);
    let dz = abs(q.z) - Z_HALF;

    let xc = getCrackCenterX(zClamped, zTip);
    let s = zClamped - zTip;
    let sp = max(s, 0.0);

    let dir = side;
    let curlScale = select(0.86, 1.0, side > 0.0);

    let gap = getCrackGap(sp, openVal);
    let R = getCurlRadius(sp, openVal, curlScale);
    let thetaMax = mix(0.68, 0.91, openVal) * PI * smoothstep(0.0, 0.62, sp);

    let xStart = gap + R;
    let uu = side * (q.x - xc) - xStart;
    let uMax = (X_HALF + 0.04 - side * xc) - xStart;

    let distFromTear = clamp(side * (q.x - xc) / X_HALF, 0.0, 1.0);
    let clampDecay = pow(1.0 - distFromTear, 1.85);
    let mode3Y = side * mix(0.032, 0.072, openVal) * smoothstep(0.0, 0.55, sp) * clampDecay;

    let rTip = length(vec2f(q.x - xc, s));
    let tensionWave = 0.0055 * sin(zClamped * 12.0 - side * q.x * 5.0)
                      * exp(-rTip * 2.4) * smoothstep(-0.35, 0.25, s) * clampDecay;
    let catenary = -0.014 * (1.0 - pow(clamp(q.x / X_HALF, -1.0, 1.0), 2.0));

    let yl = q.y - mode3Y - tensionWave - catenary;

    let uClamped = clamp(uu, 0.0, max(uMax, 0.0));
    let dFlat = length(vec2f(uu - uClamped, yl));

    let dArc = sdArcLip(vec2f(uu, yl), R, thetaMax, dir);
    let dCross = select(dFlat, min(dFlat, dArc), sp > 1e-4);

    let d3 = length(vec2f(dCross, max(dz, 0.0)));

    let rHalo = length(vec2f((q.x - xc) * 0.95, s + 0.05));
    let thinFactor = exp(-rHalo * rHalo * 12.0) * smoothstep(0.22, -0.05, s);
    var halfT = 0.022 * (1.0 - 0.50 * thinFactor);

    if (sp > 0.01) {
        let pEnd = vec2f(-R * sin(thetaMax), dir * R * (1.0 - cos(thetaMax)));
        let dTipLip = length(vec2f(uu, yl) - pEnd);
        halfT += 0.0035 * exp(-dTipLip * dTipLip * 160.0);
    }

    return d3 - halfT;
}

fn mapMembrane(p: vec3f) -> f32 {
    let q = p - vec3f(0.0, Y_SHEET, 0.0);
    let dBox = sdRoundBox(q, vec3f(X_HALF + 0.14, 0.42, Z_HALF + 0.14), 0.02);
    if (dBox > 0.25) { return dBox; }

    let openVal = getOpen();
    let zTip = getCrackTipZ(openVal);

    let dRight = mapMembraneHalf(q, 1.0, openVal, zTip);
    let dLeft = mapMembraneHalf(q, -1.0, openVal, zTip);
    return min(dRight, dLeft) * 0.72;
}

fn mapHardware(p: vec3f) -> vec2f {
    let s = vec3f(abs(p.x), p.y, p.z);

    let dJawTop = sdRoundBox(s - vec3f(1.56, Y_SHEET + 0.068, 0.0), vec3f(0.18, 0.048, 0.94), 0.012);
    let dJawBot = sdRoundBox(s - vec3f(1.56, Y_SHEET - 0.068, 0.0), vec3f(0.18, 0.048, 0.94), 0.012);
    let dJawBack = sdRoundBox(s - vec3f(1.66, Y_SHEET, 0.0), vec3f(0.08, 0.065, 0.92), 0.010);
    let dBase = sdRoundBox(s - vec3f(1.88, 0.036, 0.0), vec3f(0.32, 0.036, 0.52), 0.010);
    let dGusset = sdRoundBox(s - vec3f(1.88, 0.16, 0.0), vec3f(0.20, 0.12, 0.06), 0.012);

    let dDark = min(min(dJawTop, dJawBot), min(dJawBack, min(dBase, dGusset)));

    let dClevis = sdRoundBox(s - vec3f(1.86, Y_SHEET, 0.0), vec3f(0.14, 0.105, 0.34), 0.018);
    let dRod = sdCylinderX(s - vec3f(2.14, Y_SHEET, 0.0), 0.046, 0.22);
    let dCollar = sdCylinderX(s - vec3f(2.04, Y_SHEET, 0.0), 0.068, 0.04);
    let dPost = sdCylinderY(s - vec3f(1.88, Y_SHEET * 0.5, 0.0), 0.072, Y_SHEET * 0.5 - 0.02);
    let dFlange = sdCappedConeY(s - vec3f(1.88, 0.10, 0.0), 0.045, 0.13, 0.085);

    let bz = clamp(round((s.z + 0.225) / 0.45) * 0.45 - 0.225, -0.675, 0.675);
    let dBolts = sdCylinderY(vec3f(s.x - 1.56, s.y - (Y_SHEET + 0.124), s.z - bz), 0.034, 0.018);

    let bmz = select(-0.36, 0.36, s.z >= 0.0);
    let dBaseBolts = sdCylinderY(vec3f(s.x - 1.88, s.y - 0.082, s.z - bmz), 0.032, 0.014);

    let dAlum = min(min(dClevis, min(dRod, dCollar)), min(min(dPost, dFlange), min(dBolts, dBaseBolts)));

    if (dDark < dAlum) {
        return vec2f(dDark, MAT_DARK_ANODIZED);
    }
    return vec2f(dAlum, MAT_BRUSHED_ALUM);
}

fn mapHero(p: vec3f) -> vec2f {
    let dMem = mapMembrane(p);
    let hw = mapHardware(p);
    if (dMem < hw.x) {
        return vec2f(dMem, MAT_MEMBRANE);
    }
    return hw;
}

fn mapScene(p: vec3f) -> vec2f {
    let hero = mapHero(p);
    if (p.y < hero.x) {
        return vec2f(p.y, MAT_BENCH);
    }
    return hero;
}

fn calcNormalHero(p: vec3f) -> vec3f {
    let e = 0.0012;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * e).x +
        k.yyx * mapHero(p + k.yyx * e).x +
        k.yxy * mapHero(p + k.yxy * e).x +
        k.xxx * mapHero(p + k.xxx * e).x);
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        let h = mapHero(ro + rd * t).x;
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > 9.0) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcMembraneShadow(ro: vec3f, rd: vec3f) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 40; i = i + 1) {
        let h = mapMembrane(ro + rd * t);
        if (h < 0.001) { return 0.0; }
        res = min(res, 8.0 * h / t);
        t += max(h, 0.02);
        if (t > 5.0) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(pos: vec3f, nor: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.025 + 0.085 * f32(i);
        let d = mapScene(pos + h * nor).x;
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.4 * occ, 0.12, 1.0);
}

fn sampleThickness(p: vec3f, dir: vec3f) -> f32 {
    var accum = 0.0;
    let d1 = mapMembrane(p + dir * 0.028);
    let d2 = mapMembrane(p + dir * 0.068);
    let d3 = mapMembrane(p + dir * 0.135);
    accum += max(-d1, 0.0) * 1.4 + max(-d2, 0.0) * 1.1 + max(-d3, 0.0) * 0.8;
    let openAir = clamp((d1 + d2) * 5.0, 0.0, 1.0);
    return clamp(0.18 + accum * 9.0 - openAir * 0.12, 0.04, 1.4);
}

fn sampleStudioEnv(rd: vec3f) -> vec3f {
    let up = clamp(rd.y, -1.0, 1.0);
    var col = mix(vec3f(0.08, 0.085, 0.095), vec3f(0.20, 0.21, 0.23), smoothstep(-0.2, 0.85, up));

    var keyBoxDir = normalize(vec3f(-0.52, 0.76, 0.38));
    var rimBoxDir = normalize(vec3f(0.68, 0.56, -0.48));
    var backBoxDir = normalize(vec3f(0.0, 0.28, -0.96));

    if (u.light_mode == 2) {
        keyBoxDir = normalize(vec3f(-0.88, 0.26, 0.39));
        rimBoxDir = normalize(vec3f(0.85, 0.34, -0.40));
    } else if (u.light_mode == 3) {
        keyBoxDir = normalize(vec3f(-0.35, 0.60, 0.72));
        backBoxDir = normalize(vec3f(0.08, 0.32, -0.94));
    }

    let kDot = dot(rd, keyBoxDir);
    let keyBox = smoothstep(0.84, 0.93, kDot);
    let rDot = dot(rd, rimBoxDir);
    let rimBox = smoothstep(0.86, 0.94, rDot);
    let bDot = dot(rd, backBoxDir);
    let backBox = smoothstep(0.76, 0.89, bDot);

    let negFlagL = smoothstep(0.68, 0.86, dot(rd, normalize(vec3f(-0.92, 0.12, -0.35))));
    let negFlagR = smoothstep(0.72, 0.88, dot(rd, normalize(vec3f(0.90, 0.08, 0.42))));
    col *= (1.0 - 0.58 * max(negFlagL, negFlagR));

    let keyTint = select(vec3f(1.02, 0.98, 0.93), vec3f(1.0), u.light_mode == 1);
    let rimTint = select(vec3f(0.90, 0.95, 1.04), vec3f(1.0), u.light_mode == 1);
    let backTint = select(vec3f(1.05, 0.94, 0.82), vec3f(1.0), u.light_mode == 1);

    let keyPower = select(2.35, 1.1, u.light_mode == 3);
    let rimPower = select(1.55, 2.1, u.light_mode == 2);
    let backPower = select(0.75, 3.8, u.light_mode == 3);

    col += keyTint * keyBox * keyPower;
    col += rimTint * rimBox * rimPower;
    col += backTint * backBox * backPower;

    let strip = smoothstep(0.90, 0.97, rd.y) * smoothstep(0.65, 0.15, abs(rd.x));
    col += vec3f(0.95) * strip * 1.1;

    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return col;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * a2 - NoH) * NoH + 1.0;
    return a2 / (PI * d * d + 1e-6);
}

fn V_SmithGGX(NoV: f32, NoL: f32, a: f32) -> f32 {
    let a2 = a * a;
    let ggxV = NoL * sqrt(NoV * NoV * (1.0 - a2) + a2);
    let ggxL = NoV * sqrt(NoL * NoL * (1.0 - a2) + a2);
    return 0.5 / (ggxV + ggxL + 1e-5);
}

fn F_Schlick(uu: f32, f0: vec3f) -> vec3f {
    return f0 + (vec3f(1.0) - f0) * pow(clamp(1.0 - uu, 0.0, 1.0), 5.0);
}

fn evalDirectPBR(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, metal: f32, f0: vec3f) -> vec3f {
    let H = normalize(V + L);
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 0.001);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let a = max(rough * rough, 0.012);
    let D = D_GGX(NoH, a);
    let Vis = V_SmithGGX(NoV, NoL, a);
    let F = F_Schlick(VoH, f0);

    let spec = D * Vis * F;
    let kD = (vec3f(1.0) - F) * (1.0 - metal);
    let diff = kD * albedo / PI;
    return (diff + spec) * lightCol * NoL;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    backDir: vec3f,
    backCol: vec3f,
};

fn getLightRig() -> LightRig {
    var r: LightRig;
    if (u.light_mode == 1) {
        r.keyDir = normalize(vec3f(-0.50, 0.78, 0.38));
        r.keyCol = vec3f(2.85);
        r.fillDir = normalize(vec3f(0.68, 0.52, 0.52));
        r.fillCol = vec3f(0.85);
        r.backDir = normalize(vec3f(0.12, 0.42, -0.90));
        r.backCol = vec3f(1.55);
    } else if (u.light_mode == 2) {
        r.keyDir = normalize(vec3f(-0.88, 0.28, 0.38));
        r.keyCol = vec3f(3.40, 3.15, 2.85);
        r.fillDir = normalize(vec3f(0.78, 0.44, 0.44));
        r.fillCol = vec3f(0.65, 0.72, 0.85);
        r.backDir = normalize(vec3f(0.35, 0.32, -0.88));
        r.backCol = vec3f(1.90, 1.65, 1.35);
    } else if (u.light_mode == 3) {
        r.keyDir = normalize(vec3f(-0.35, 0.64, 0.68));
        r.keyCol = vec3f(1.35, 1.32, 1.28);
        r.fillDir = normalize(vec3f(0.65, 0.48, 0.58));
        r.fillCol = vec3f(0.55, 0.62, 0.75);
        r.backDir = normalize(vec3f(0.05, 0.36, -0.93));
        r.backCol = vec3f(4.80, 3.90, 2.90);
    } else {
        r.keyDir = normalize(vec3f(-0.50, 0.78, 0.38));
        r.keyCol = vec3f(2.95, 2.84, 2.68);
        r.fillDir = normalize(vec3f(0.68, 0.52, 0.52));
        r.fillCol = vec3f(0.76, 0.84, 0.96);
        r.backDir = normalize(vec3f(0.12, 0.42, -0.90));
        r.backCol = vec3f(2.10, 1.80, 1.48);
    }
    return r;
}

fn shade(p: vec3f, ro: vec3f, rd: vec3f, dHero: f32, matID: f32) -> vec3f {
    let isBench = (p.y <= dHero + 0.001);
    var N = select(calcNormalHero(p), vec3f(0.0, 1.0, 0.0), isBench);
    let V = -rd;

    let rig = getLightRig();
    let keyDir = rig.keyDir;
    let keyCol = rig.keyCol;
    let fillDir = rig.fillDir;
    let fillCol = rig.fillCol;
    let backDir = rig.backDir;
    let backCol = rig.backCol;

    let shKey = calcSoftShadow(p + N * 0.014, keyDir, 10.0);
    let shBack = calcSoftShadow(p + N * 0.014, backDir, 8.0);
    let ao = calcAO(p, N);

    var col = vec3f(0.0);

    if (isBench) {
        let grain = fbm2(p.xz * 4.5);
        let fine = noise2D(p.xz * 28.0);
        let gridUV = abs(fract(p.xz * 2.0 + 0.5) - 0.5);
        let gridLine = 1.0 - smoothstep(0.004, 0.014, min(gridUV.x, gridUV.y));
        let gridFade = exp(-dot(p.xz, p.xz) * 0.14);

        var benchAlbedo = mix(vec3f(0.25, 0.255, 0.265), vec3f(0.31, 0.315, 0.325), grain);
        benchAlbedo *= (0.97 + 0.06 * fine);
        benchAlbedo = mix(benchAlbedo, benchAlbedo * 0.88, gridLine * gridFade * 0.45);
        if (u.light_mode == 1) {
            let g = dot(benchAlbedo, vec3f(0.299, 0.587, 0.114));
            benchAlbedo = vec3f(g);
        }

        let rough = mix(0.46, 0.62, grain);
        let f0 = vec3f(0.04);

        let shMemKey = calcMembraneShadow(p + N * 0.014, keyDir);
        var shadowTintKey = vec3f(shKey);
        if (u.light_mode != 1) {
            let memMask = (1.0 - shMemKey) * smoothstep(1.52, 1.28, abs(p.x));
            let amberTransmit = vec3f(0.56, 0.14, 0.05) * select(0.42, 0.55, u.light_mode == 3);
            shadowTintKey = mix(vec3f(shKey), max(vec3f(shKey), amberTransmit), memMask);
        } else {
            let memMask = (1.0 - shMemKey) * smoothstep(1.52, 1.28, abs(p.x));
            shadowTintKey = mix(vec3f(shKey), max(vec3f(shKey), vec3f(0.24)), memMask);
        }

        col += evalDirectPBR(N, V, keyDir, keyCol, benchAlbedo, rough, 0.0, f0) * shadowTintKey;
        col += evalDirectPBR(N, V, fillDir, fillCol, benchAlbedo, rough, 0.0, f0) * (0.45 + 0.55 * ao);
        col += evalDirectPBR(N, V, backDir, backCol, benchAlbedo, rough, 0.0, f0) * (0.35 + 0.65 * shBack);

        let R = reflect(-V, N);
        let envRefl = sampleStudioEnv(R);
        let envDiff = sampleStudioEnv(N);
        let F = F_Schlick(max(dot(N, V), 0.0), f0);
        col += benchAlbedo * envDiff * 0.36 * ao;
        col += envRefl * F * mix(0.32, 0.12, rough) * ao;

        let distFade = exp(-dot(p.xz, p.xz) * 0.032);
        let bgCol = sampleStudioEnv(rd);
        col = mix(bgCol, col, clamp(distFade, 0.0, 1.0));
    } else if (matID < 1.5) {
        let openVal = getOpen();
        let stress = getStressField(p, openVal);

        let g1 = noise2D(p.xz * 42.0 + p.y * 15.0);
        let g2 = noise2D(p.xz * 85.0 - p.y * 22.0);
        let microN = normalize(vec3f(g1 - 0.5, 0.0, g2 - 0.5));
        N = normalize(N + microN * mix(0.016, 0.038, stress));

        let deepAmberRed = vec3f(0.46, 0.055, 0.022);
        let warmAmber = vec3f(0.84, 0.24, 0.055);
        let paleHalo = vec3f(0.96, 0.68, 0.50);

        let thickness = sampleThickness(p, -keyDir);
        let thickBack = sampleThickness(p, -backDir);

        var albedo = mix(deepAmberRed, warmAmber, clamp(0.45 - thickness * 0.35, 0.0, 1.0));
        albedo = mix(albedo, paleHalo, smoothstep(0.12, 0.92, stress) * 0.86);

        if (u.light_mode == 1) {
            let luma = mix(0.24, 0.78, smoothstep(0.12, 0.92, stress));
            albedo = vec3f(luma);
        }

        let roughPrimary = mix(0.14, 0.27, stress);
        let roughSheen = 0.42;
        let f0 = vec3f(0.044);

        col += evalDirectPBR(N, V, keyDir, keyCol, albedo, roughPrimary, 0.0, f0) * (0.28 + 0.72 * shKey);
        col += evalDirectPBR(N, V, fillDir, fillCol, albedo, roughPrimary, 0.0, f0) * ao;
        col += evalDirectPBR(N, V, backDir, backCol, albedo, roughPrimary, 0.0, f0) * (0.35 + 0.65 * shBack);

        let Hk = normalize(V + keyDir);
        let specSheen = D_GGX(max(dot(N, Hk), 0.0), roughSheen * roughSheen) * 0.06 * max(dot(N, keyDir), 0.0);
        col += keyCol * specSheen * (0.35 + 0.65 * shKey);

        let sigmaT = select(vec3f(1.15, 4.10, 8.20), vec3f(2.4), u.light_mode == 1);
        let effThickKey = thickness * mix(1.0, 0.34, stress);
        let effThickBack = thickBack * mix(1.0, 0.30, stress);

        let transKey = exp(-effThickKey * sigmaT);
        let transBack = exp(-effThickBack * sigmaT);

        let fwdBack = pow(clamp(dot(V, normalize(-backDir + N * 0.42)), 0.0, 1.0), 3.0);
        let fwdKey = pow(clamp(dot(V, normalize(-keyDir + N * 0.42)), 0.0, 1.0), 3.0);
        let wrapBack = clamp((dot(-N, backDir) + 0.55) / 1.55, 0.0, 1.0);
        let wrapKey = clamp((dot(N, keyDir) + 0.45) / 1.45, 0.0, 1.0);

        let sssBoost = select(0.85, 1.55, u.light_mode == 3);
        let sssTint = select(mix(vec3f(1.0, 0.36, 0.09), vec3f(1.0, 0.72, 0.48), stress), vec3f(0.68), u.light_mode == 1);

        var sss = vec3f(0.0);
        sss += backCol * transBack * (0.28 * wrapBack + 0.85 * fwdBack) * sssTint * sssBoost;
        sss += keyCol * transKey * (0.16 * wrapKey + 0.42 * fwdKey) * sssTint * 0.65;
        sss += vec3f(0.28, 0.14, 0.07) * select(vec3f(1.0), vec3f(0.22) / vec3f(0.28, 0.14, 0.07), u.light_mode == 1)
             * transKey * clamp(-N.y * 0.5 + 0.5, 0.0, 1.0) * 0.45;
        col += sss * (0.45 + 0.55 * ao);

        let R = reflect(-V, N);
        let envRefl = sampleStudioEnv(R);
        let envDiff = sampleStudioEnv(N);
        let NoV = max(dot(N, V), 0.0);
        let F = F_Schlick(NoV, f0);

        col += albedo * envDiff * 0.22 * ao;
        col += envRefl * F * mix(1.05, 0.65, roughPrimary) * (0.5 + 0.5 * ao);
    } else if (matID < 2.5) {
        let micro = fbm2(p.xz * 26.0 + p.y * 18.0);
        var albedo = mix(vec3f(0.09, 0.095, 0.105), vec3f(0.12, 0.125, 0.135), micro);
        if (u.light_mode == 1) {
            albedo = vec3f(dot(albedo, vec3f(0.299, 0.587, 0.114)));
        }
        let rough = mix(0.28, 0.38, micro);
        let metal = 0.78;
        let f0 = mix(vec3f(0.04), albedo, metal);

        col += evalDirectPBR(N, V, keyDir, keyCol, albedo, rough, metal, f0) * shKey;
        col += evalDirectPBR(N, V, fillDir, fillCol, albedo, rough, metal, f0) * ao;
        col += evalDirectPBR(N, V, backDir, backCol, albedo, rough, metal, f0) * (0.3 + 0.7 * shBack);

        let R = reflect(-V, N);
        let F = F_Schlick(max(dot(N, V), 0.0), f0);
        col += sampleStudioEnv(R) * F * 0.65 * ao;
        col += albedo * sampleStudioEnv(N) * 0.25 * ao;
    } else {
        let brush = noise2D(vec2f(p.z * 95.0, p.x * 12.0 + p.y * 12.0));
        var albedo = mix(vec3f(0.68, 0.70, 0.73), vec3f(0.78, 0.80, 0.83), brush);
        if (u.light_mode == 1) {
            albedo = vec3f(dot(albedo, vec3f(0.299, 0.587, 0.114)));
        }
        let rough = mix(0.20, 0.30, brush);
        let metal = 0.92;
        let f0 = mix(vec3f(0.04), albedo, metal);

        col += evalDirectPBR(N, V, keyDir, keyCol, albedo, rough, metal, f0) * shKey;
        col += evalDirectPBR(N, V, fillDir, fillCol, albedo, rough, metal, f0) * ao;
        col += evalDirectPBR(N, V, backDir, backCol, albedo, rough, metal, f0) * (0.35 + 0.65 * shBack);

        let R = reflect(-V, N);
        let F = F_Schlick(max(dot(N, V), 0.0), f0);
        col += sampleStudioEnv(R) * F * 0.78 * ao;
        col += albedo * sampleStudioEnv(N) * 0.12 * ao;
    }

    return col;
}

struct Camera {
    ro: vec3f,
    ta: vec3f,
    fov: f32,
};

fn getCamera() -> Camera {
    let openVal = getOpen();
    let zTip = getCrackTipZ(openVal);
    var cam: Camera;
    if (u.cam_mode == 1) {
        cam.ta = vec3f(0.02, Y_SHEET + 0.02, zTip + 0.14);
        cam.ro = cam.ta + vec3f(0.58, 0.78, 1.02);
        cam.fov = 1.85;
    } else {
        cam.ta = vec3f(0.0, 0.58, 0.04);
        cam.ro = vec3f(1.18, 2.02, 2.86);
        cam.fov = 1.65;
    }
    return cam;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / u.res.y;

    let cam = getCamera();
    let ro = cam.ro;
    let ta = cam.ta;
    let fov = cam.fov;

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fov * cw);

    var t = 0.0;
    let tMax = 14.0;
    var matID = -1.0;
    var hit = false;

    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let res = mapScene(p);
        if (res.x < 0.0006) {
            matID = res.y;
            hit = true;
            break;
        }
        t += res.x;
        if (t > tMax) { break; }
    }

    var col: vec3f;
    if (hit) {
        let p = ro + rd * t;
        let dHero = mapHero(p).x;
        col = shade(p, ro, rd, dHero, matID);
    } else {
        col = sampleStudioEnv(rd);
    }

    let qv = fc / u.res.xy;
    let vig = 0.88 + 0.12 * pow(16.0 * qv.x * qv.y * (1.0 - qv.x) * (1.0 - qv.y), 0.18);
    col *= vig;

    col = acesToneMap(col * 0.92);
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    let dither = (hash12(fc) - 0.5) / 255.0;
    col = clamp(col + dither, vec3f(0.0), vec3f(1.0));

    return finish(col);
}
