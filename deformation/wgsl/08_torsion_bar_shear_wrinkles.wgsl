// Torsion bar shear wrinkles
// Ported from deformation/lib/08_torsion_bar_shear_wrinkles.glsl.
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
const TAU: f32 = 6.28318530718;

const AXIS_Y: f32 = 0.72;
const SPAN_HALF: f32 = 1.28;
const TUBE_R0: f32 = 0.34;
const TUBE_WALL: f32 = 0.032;

const MAT_TUBE: i32 = 1;
const MAT_CHUCK: i32 = 2;
const MAT_PEDESTAL: i32 = 3;
const MAT_STEEL: i32 = 4;

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn hash21(p0: vec2f) -> f32 {
    var p = fract(p0 * vec2f(123.34, 456.21));
    p = p + vec2f(dot(p, p + 45.32));
    return fract(p.x * p.y);
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    let a = hash21(i);
    let b = hash21(i + vec2f(1.0, 0.0));
    let c = hash21(i + vec2f(0.0, 1.0));
    let d = hash21(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn sdBox(p: vec3f, b: vec3f) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn sdRoundBox(p: vec3f, b: vec3f, r: f32) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

fn sdCylinderX(p: vec3f, r: f32, h: f32) -> f32 {
    let d = abs(vec2f(length(p.yz), p.x)) - vec2f(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdCappedTorusX(p: vec3f, rMajor: f32, rMinor: f32) -> f32 {
    let q = vec2f(length(p.yz) - rMajor, p.x);
    return length(q) - rMinor;
}

fn getOpen() -> f32 {
    return clamp(u.open, 0.0, 1.0);
}

fn getTwistAngle() -> f32 {
    let o = getOpen();
    return mix(0.28, 1.65, o) + 0.025 * sin(u.time * 0.7);
}

fn getBuckleAmp() -> f32 {
    let o = getOpen();
    let t = smoothstep(0.0, 1.0, o);
    return mix(0.014, 0.072, pow(t, 0.85));
}

fn buckleEnvelope(x: f32) -> f32 {
    let uu = clamp(x / SPAN_HALF, -1.0, 1.0);
    let c = 0.5 + 0.5 * cos(PI * uu);
    return c * c;
}

fn sdBuckledTube(p: vec3f) -> f32 {
    let q = p - vec3f(0.0, AXIS_Y, 0.0);
    let r = length(q.yz);
    let ax = abs(q.x);

    let bound = max(r - (TUBE_R0 + 0.16), ax - (SPAN_HALF + 0.22));
    if (bound > 0.18) { return bound; }

    let theta = atan2(q.z, q.y);
    let env = buckleEnvelope(q.x);
    let amp = getBuckleAmp();
    let twist = getTwistAngle();

    let N_LOBES = 6.0;
    let kx = N_LOBES / TUBE_R0;

    let phase = N_LOBES * theta + kx * q.x - 0.55 * twist * (q.x / SPAN_HALF);

    let wave = cos(phase) + 0.24 * cos(2.0 * phase) - 0.05 * cos(3.0 * phase);

    let secondary = 0.08 * cos(2.0 * N_LOBES * theta + 2.0 * kx * q.x + 0.6);

    let rMean = TUBE_R0 - 0.22 * amp * env;
    let rSurf = rMean + amp * env * (wave + secondary);

    let dShell = abs(r - rSurf) - 0.5 * TUBE_WALL;

    let dCap = ax - (SPAN_HALF + 0.16);
    let d = max(dShell, dCap);

    return d * 0.46;
}

fn sdChuckAssembly(p: vec3f, side: f32) -> f32 {
    var q = p - vec3f(side * (SPAN_HALF + 0.28), AXIS_Y, 0.0);
    q = vec3f(q.x * side, q.y, q.z);

    let rot = select(0.0, getTwistAngle(), side > 0.0);
    var qr = q;
    let yz = rot2(rot) * qr.yz;
    qr = vec3f(qr.x, yz.x, yz.y);

    var dNose = sdCylinderX(qr - vec3f(-0.20, 0.0, 0.0), TUBE_R0 + 0.068, 0.12) - 0.014;
    let rCyl = length(qr.yz);
    let dTaper = (rCyl - (TUBE_R0 + 0.078) - (qr.x + 0.20) * 0.35) * 0.94;
    dNose = max(dNose, dTaper);

    var dBody = sdCylinderX(qr - vec3f(0.08, 0.0, 0.0), 0.50, 0.18) - 0.016;

    let ang = atan2(qr.z, qr.y);
    let sector = (ang + PI / 6.0) - (TAU / 6.0) * floor((ang + PI / 6.0) / (TAU / 6.0)) - PI / 6.0;
    let qFlute = vec3f(qr.x - 0.08, rCyl * cos(sector), rCyl * sin(sector));
    let dFlute = sdCylinderX(qFlute - vec3f(0.0, 0.515, 0.0), 0.055, 0.14);
    dBody = max(dBody, -dFlute);

    let groove1 = abs(qr.x - 0.02) - 0.012;
    let groove2 = abs(qr.x - 0.14) - 0.012;
    let dGroove = max(min(groove1, groove2), -(rCyl - 0.488));
    dBody = max(dBody, -dGroove);

    var dSpindle = sdCylinderX(qr - vec3f(0.32, 0.0, 0.0), 0.36, 0.11) - 0.012;

    let dBore = sdCylinderX(qr - vec3f(0.36, 0.0, 0.0), 0.21, 0.18);
    dSpindle = max(dSpindle, -dBore);

    let jawSec = (ang + PI / 3.0) - (TAU / 3.0) * floor((ang + PI / 3.0) / (TAU / 3.0)) - PI / 3.0;
    let qJaw = vec3f(qr.x + 0.16, rCyl * cos(jawSec) - (TUBE_R0 + 0.085), rCyl * sin(jawSec));
    let dJaws = sdRoundBox(qJaw, vec3f(0.085, 0.045, 0.062), 0.010);

    var d = min(dNose, dBody);
    d = min(d, dSpindle);
    d = smin(d, dJaws, 0.012);
    return d;
}

fn sdSteelHardware(p: vec3f) -> f32 {
    var d = 1e5;

    for (var s: i32 = 0; s < 2; s = s + 1) {
        let side = select(1.0, -1.0, s == 0);
        var q = p - vec3f(side * (SPAN_HALF + 0.28), AXIS_Y, 0.0);
        q = vec3f(q.x * side, q.y, q.z);
        let rot = select(0.0, getTwistAngle(), side > 0.0);
        var qr = q;
        let yz = rot2(rot) * qr.yz;
        qr = vec3f(qr.x, yz.x, yz.y);

        let dRing = sdCappedTorusX(qr - vec3f(-0.095, 0.0, 0.0), 0.495, 0.018);
        d = min(d, dRing);

        let ang = atan2(qr.z, qr.y);
        let rCyl = length(qr.yz);
        let bSec = (ang + PI / 6.0) - (TAU / 6.0) * floor((ang + PI / 6.0) / (TAU / 6.0)) - PI / 6.0;
        let qBolt = vec3f(qr.x - 0.265, rCyl * cos(bSec) - 0.425, rCyl * sin(bSec));
        let dBolt = sdCylinderX(qBolt, 0.026, 0.016) - 0.004;
        d = min(d, dBolt);

        var qp = p - vec3f(side * (SPAN_HALF + 0.52), 0.105, 0.0);
        qp = vec3f(qp.x, qp.y, abs(qp.z) - 0.47);
        let fb = abs(vec2f(length(qp.xz), qp.y)) - vec2f(0.032, 0.018);
        let dFootBolt = min(max(fb.x, fb.y), 0.0) + length(max(fb, vec2f(0.0))) - 0.004;
        d = min(d, dFootBolt);
    }

    return d;
}

fn sdPedestalsAndRail(p: vec3f) -> f32 {
    let q = vec3f(abs(p.x) - (SPAN_HALF + 0.56), p.y, p.z);

    let dFoot = sdRoundBox(q - vec3f(0.0, 0.055, 0.0), vec3f(0.24, 0.045, 0.56), 0.010);

    let dPillar = sdRoundBox(q - vec3f(0.06, 0.40, 0.0), vec3f(0.16, 0.34, 0.34), 0.016);

    let dCap = sdCylinderX(q - vec3f(0.06, AXIS_Y, 0.0), 0.385, 0.165) - 0.014;
    let dClear = sdCylinderX(q - vec3f(0.06, AXIS_Y, 0.0), 0.355, 0.22);
    let dHousing = max(smin(dPillar, dCap, 0.025), -dClear);

    let dStanchion = smin(dFoot, dHousing, 0.02);

    var dRail = sdRoundBox(p - vec3f(0.0, 0.045, 0.0), vec3f(SPAN_HALF + 0.52, 0.035, 0.30), 0.010);
    let dSlot = sdBox(vec3f(p.x, p.y - 0.082, abs(p.z) - 0.14), vec3f(SPAN_HALF + 0.22, 0.018, 0.028));
    dRail = max(dRail, -dSlot);

    return min(dStanchion, dRail);
}

fn mapHero(p: vec3f) -> f32 {
    var d = sdBuckledTube(p);
    d = min(d, sdChuckAssembly(p, -1.0));
    d = min(d, sdChuckAssembly(p, 1.0));
    d = min(d, sdPedestalsAndRail(p));
    d = min(d, sdSteelHardware(p));
    return d;
}

fn mapScene(p: vec3f) -> f32 {
    return min(mapHero(p), p.y);
}

fn getHeroMaterial(p: vec3f) -> i32 {
    let dTube = sdBuckledTube(p);
    let dChuck = min(sdChuckAssembly(p, -1.0), sdChuckAssembly(p, 1.0));
    let dPed = sdPedestalsAndRail(p);
    let dSteel = sdSteelHardware(p);

    var dMin = dTube;
    var mat = MAT_TUBE;
    if (dChuck < dMin) { dMin = dChuck; mat = MAT_CHUCK; }
    if (dPed < dMin) { dMin = dPed; mat = MAT_PEDESTAL; }
    if (dSteel < dMin) { dMin = dSteel; mat = MAT_STEEL; }
    return mat;
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.00075;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapScene(p + k.xyy * e) +
        k.yyx * mapScene(p + k.yyx * e) +
        k.yxy * mapScene(p + k.yxy * e) +
        k.xxx * mapScene(p + k.xxx * e));
}

fn softShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + rd * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.018 + 0.075 * f32(i);
        let d = mapScene(p + h * n);
        occ += (h - d) * sca;
        sca *= 0.68;
    }
    return clamp(1.0 - 2.4 * occ, 0.12, 1.0);
}

fn evalStudioEnv(rd: vec3f, mode: i32) -> vec3f {
    let up = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    let baseCol = mix(vec3f(0.055, 0.058, 0.064), vec3f(0.115, 0.122, 0.135), smoothstep(0.3, 0.9, up));

    let topMask = smoothstep(0.42, 0.68, rd.y) * smoothstep(0.62, 0.18, abs(rd.z)) * smoothstep(0.92, 0.35, abs(rd.x));
    let topSoftbox = vec3f(1.05, 0.98, 0.90) * 3.1 * topMask;

    let keyDir = normalize(vec3f(-0.55, 0.58, 0.60));
    let keyDot = max(dot(rd, keyDir), 0.0);
    let keyBox = smoothstep(0.76, 0.92, keyDot);
    let keySoftbox = vec3f(1.06, 0.97, 0.86) * 2.8 * keyBox;

    let fillDir = normalize(vec3f(0.78, 0.34, 0.48));
    let fillBox = smoothstep(0.80, 0.94, max(dot(rd, fillDir), 0.0));
    let fillSoftbox = vec3f(0.84, 0.92, 1.05) * 1.75 * fillBox;

    let rimDir = normalize(vec3f(0.15, 0.45, -0.88));
    let rimBox = smoothstep(0.74, 0.91, max(dot(rd, rimDir), 0.0));
    let rimSoftbox = vec3f(0.94, 0.97, 1.04) * 2.2 * rimBox;

    var env = baseCol;

    if (mode == 0) {
        env += topSoftbox + keySoftbox + fillSoftbox + rimSoftbox * 0.75;
    } else if (mode == 1) {
        let lum = dot(baseCol + topSoftbox + keySoftbox + fillSoftbox + rimSoftbox * 0.75, vec3f(0.2126, 0.7152, 0.0722));
        env = vec3f(lum);
    } else if (mode == 2) {
        let grazeDir = normalize(vec3f(-0.92, 0.24, 0.30));
        let gBox = smoothstep(0.80, 0.95, max(dot(rd, grazeDir), 0.0));
        let grazeSoftbox = vec3f(1.08, 0.96, 0.82) * 3.6 * gBox;
        env += grazeSoftbox + topSoftbox * 0.45 + fillSoftbox * 0.35 + rimSoftbox * 0.55;
    } else {
        let backDir = normalize(vec3f(0.0, 0.36, -0.93));
        let bBox = smoothstep(0.62, 0.88, max(dot(rd, backDir), 0.0));
        let backSoftbox = vec3f(1.04, 0.98, 0.92) * 4.0 * bBox;
        env += backSoftbox + topSoftbox * 0.65 + fillSoftbox * 0.30;
    }

    let negFlag1 = smoothstep(0.86, 0.95, max(dot(rd, normalize(vec3f(0.22, 0.16, 0.96))), 0.0));
    let negFlag2 = smoothstep(0.85, 0.95, max(dot(rd, normalize(vec3f(-0.78, 0.08, 0.62))), 0.0));
    let negFlag3 = smoothstep(0.88, 0.96, max(dot(rd, normalize(vec3f(0.0, 0.82, 0.57))), 0.0));
    let flagAtten = 1.0 - 0.82 * clamp(negFlag1 + negFlag2 + negFlag3, 0.0, 1.0);
    env *= mix(1.0, flagAtten, smoothstep(-0.05, 0.15, rd.y));

    if (rd.y < 0.0) {
        let floorFade = smoothstep(0.0, -0.65, rd.y);
        let bounce = select(vec3f(0.075, 0.072, 0.068), vec3f(0.07), mode == 1);
        env = mix(env, bounce, floorFade * 0.85);
    }

    return env;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_Smith(NoV: f32, NoL: f32, r: f32) -> f32 {
    var k = (r + 1.0);
    k = (k * k) * 0.125;
    let gV = NoV / (NoV * (1.0 - k) + k);
    let gL = NoL / (NoL * (1.0 - k) + k);
    return gV * gL;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

fn evalDirectLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, metallic: f32, rough: f32, shadow: f32) -> vec3f {
    let H = normalize(V + L);
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0001) { return vec3f(0.0); }

    let NoV = max(dot(N, V), 0.001);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let F0 = mix(vec3f(0.04), albedo, metallic);
    let a = max(rough * rough, 0.008);

    let D = D_GGX(NoH, a);
    let G = G_Smith(NoV, NoL, rough);
    let F = F_Schlick(VoH, F0);

    let kD = (vec3f(1.0) - F) * (1.0 - metallic);
    let diff = kD * albedo / PI;
    let spec = (D * G * F) / max(4.0 * NoV * NoL, 0.001);

    return (diff + spec) * lightCol * NoL * shadow;
}

struct MatOut {
    albedo: vec3f,
    metallic: f32,
    rough: f32,
};

fn getMaterial(p: vec3f, N: ptr<function, vec3f>, isBench: bool, mode: i32) -> MatOut {
    var albedo: vec3f = vec3f(0.0);
    var metallic: f32 = 0.0;
    var rough: f32 = 0.0;

    if (isBench) {
        let grain = noise2(p.xz * 26.0) * 0.5 + noise2(p.xz * 95.0) * 0.5;
        let fineLines = sin(p.x * 180.0) * 0.5 + 0.5;
        albedo = vec3f(0.115, 0.120, 0.128) * (0.92 + 0.14 * grain);
        let ruleLine = smoothstep(0.006, 0.001, abs(abs(p.z) - 0.72));
        albedo = mix(albedo, vec3f(0.22, 0.225, 0.235), ruleLine * 0.35);
        metallic = 0.08;
        rough = clamp(0.54 + 0.14 * grain - 0.04 * fineLines, 0.35, 0.78);
    } else {
        let mat = getHeroMaterial(p);

        if (mat == MAT_TUBE) {
            let q = p - vec3f(0.0, AXIS_Y, 0.0);
            let theta = atan2(q.z, q.y);
            let twist = getTwistAngle();
            let thetaTwisted = theta - twist * (q.x / SPAN_HALF) * 0.5;
            let brush1 = noise2(vec2f(q.x * 165.0, thetaTwisted * 14.0));
            let brush2 = noise2(vec2f(q.x * 380.0, thetaTwisted * 28.0));
            let brush = brush1 * 0.65 + brush2 * 0.35;

            let env = buckleEnvelope(q.x);
            let brassCol = vec3f(0.87, 0.73, 0.48);
            let alumTint = vec3f(0.84, 0.85, 0.87);
            albedo = mix(brassCol, alumTint, 0.16 + 0.08 * brush);
            albedo *= (0.94 + 0.10 * brush);

            metallic = 0.94;
            rough = clamp(0.19 + 0.11 * brush - 0.03 * env, 0.13, 0.34);

            let Nv = *N;
            let tangX = normalize(vec3f(1.0, 0.0, 0.0) - Nv * Nv.x);
            *N = normalize(Nv + tangX * ((brush - 0.5) * 0.045));
        } else if (mat == MAT_CHUCK) {
            let q = p - vec3f(0.0, AXIS_Y, 0.0);
            let lathe = noise2(vec2f(q.x * 220.0, atan2(q.z, q.y) * 18.0));
            albedo = vec3f(0.32, 0.34, 0.37) * (0.90 + 0.18 * lathe);
            metallic = 0.88;
            rough = clamp(0.28 + 0.12 * lathe, 0.20, 0.46);
        } else if (mat == MAT_PEDESTAL) {
            let micro = noise2(p.xz * 85.0 + p.y * 40.0);
            albedo = vec3f(0.16, 0.17, 0.19) * (0.92 + 0.16 * micro);
            metallic = 0.55;
            rough = clamp(0.40 + 0.12 * micro, 0.30, 0.58);
        } else {
            let q = p - vec3f(0.0, AXIS_Y, 0.0);
            let theta = atan2(q.z, q.y);
            let ticks = smoothstep(0.86, 0.97, abs(cos(theta * 18.0)));
            albedo = mix(vec3f(0.82, 0.84, 0.87), vec3f(0.26, 0.28, 0.30), ticks * 0.55);
            metallic = 0.95;
            rough = mix(0.18, 0.42, ticks * 0.5);
        }
    }

    if (mode == 1) {
        let lum = dot(albedo, vec3f(0.2126, 0.7152, 0.0722));
        albedo = vec3f(lum);
    }

    var out: MatOut;
    out.albedo = albedo;
    out.metallic = metallic;
    out.rough = rough;
    return out;
}

fn raymarch(ro: vec3f, rd: vec3f, dHeroAtHit: ptr<function, f32>) -> f32 {
    var t = 0.0;
    *dHeroAtHit = 1e5;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let dH = mapHero(p);
        let dS = min(dH, p.y);
        if (dS < 0.0005) {
            *dHeroAtHit = dH;
            return t;
        }
        t += dS;
        if (t > 24.0) { break; }
    }
    return -1.0;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

struct Camera {
    ro: vec3f,
    ta: vec3f,
    focal: f32,
};

fn getCamera() -> Camera {
    var cam: Camera;
    if (u.cam_mode == 1) {
        cam.ro = vec3f(0.32, 1.16, 1.48);
        cam.ta = vec3f(-0.04, 0.72, 0.0);
        cam.focal = 2.65;
    } else {
        cam.ro = vec3f(1.58, 2.08, 4.85);
        cam.ta = vec3f(0.0, 0.62, 0.0);
        cam.focal = 1.85;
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
    let focal = cam.focal;

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + focal * ww);

    let mode = u.light_mode;
    var dHero = 1e5;
    let t = raymarch(ro, rd, &dHero);

    var col: vec3f;

    if (t > 0.0) {
        let p = ro + rd * t;
        var N = calcNormal(p);
        let V = -rd;

        let isBench = (p.y <= dHero + 0.001);

        let mat = getMaterial(p, &N, isBench, mode);
        let albedo = mat.albedo;
        let metallic = mat.metallic;
        let rough = mat.rough;

        let ao = calcAO(p, N);

        var L1: vec3f;
        var C1: vec3f;
        var L2: vec3f;
        var C2: vec3f;
        var L3: vec3f;
        var C3: vec3f;
        if (mode == 2) {
            L1 = normalize(vec3f(-0.90, 0.26, 0.34));
            C1 = vec3f(1.06, 0.96, 0.84) * 3.1;
            L2 = normalize(vec3f(0.65, 0.55, 0.52));
            C2 = vec3f(0.80, 0.88, 1.00) * 0.75;
            L3 = normalize(vec3f(0.15, 0.52, -0.84));
            C3 = vec3f(0.95, 0.98, 1.04) * 1.15;
        } else if (mode == 3) {
            L1 = normalize(vec3f(0.06, 0.42, -0.90));
            C1 = vec3f(1.04, 0.98, 0.92) * 3.3;
            L2 = normalize(vec3f(-0.62, 0.58, 0.52));
            C2 = vec3f(0.86, 0.91, 1.00) * 0.85;
            L3 = normalize(vec3f(0.75, 0.36, 0.55));
            C3 = vec3f(0.96, 0.90, 0.82) * 0.70;
        } else {
            L1 = normalize(vec3f(-0.48, 0.74, 0.47));
            C1 = vec3f(1.04, 0.97, 0.88) * 2.45;
            L2 = normalize(vec3f(0.76, 0.42, 0.49));
            C2 = vec3f(0.84, 0.92, 1.04) * 1.10;
            L3 = normalize(vec3f(0.10, 0.48, -0.87));
            C3 = vec3f(0.94, 0.97, 1.02) * 1.25;
        }

        if (mode == 1) {
            C1 = vec3f(dot(C1, vec3f(0.2126, 0.7152, 0.0722)));
            C2 = vec3f(dot(C2, vec3f(0.2126, 0.7152, 0.0722)));
            C3 = vec3f(dot(C3, vec3f(0.2126, 0.7152, 0.0722)));
        }

        let shadowOrig = p + N * 0.014;
        let sh1 = softShadow(shadowOrig, L1, 8.0, 14.0);
        let sh2 = softShadow(shadowOrig, L2, 8.0, 10.0);

        col = evalDirectLight(N, V, L1, C1, albedo, metallic, rough, sh1);
        col += evalDirectLight(N, V, L2, C2, albedo, metallic, rough, sh2);
        col += evalDirectLight(N, V, L3, C3, albedo, metallic, rough, 1.0);

        let R = reflect(-V, N);
        let NoV = max(dot(N, V), 0.001);
        let F0 = mix(vec3f(0.04), albedo, metallic);
        let F_env = F0 + (max(vec3f(1.0 - rough), F0) - F0) * pow(1.0 - NoV, 5.0);

        let envSharp = evalStudioEnv(R, mode);
        let envBroad = evalStudioEnv(normalize(mix(R, N, 0.45)), mode);
        let envSpec = mix(envSharp, envBroad, clamp(rough * 1.15, 0.0, 1.0));

        let envDiff = evalStudioEnv(N, mode);
        let kD_env = (vec3f(1.0) - F_env) * (1.0 - metallic);

        let specOcc = clamp(pow(NoV + ao, exp2(-16.0 * rough - 1.0)) - 1.0 + ao, 0.0, 1.0);
        col += kD_env * albedo * envDiff * 0.42 * ao;
        col += F_env * envSpec * (0.78 * specOcc);

        if (isBench) {
            let fog = 1.0 - exp(-0.011 * t * t);
            let bgFog = evalStudioEnv(normalize(vec3f(rd.x, max(rd.y, 0.02), rd.z)), mode) * 0.55;
            col = mix(col, bgFog, clamp(fog, 0.0, 1.0));
        }
    } else {
        let bg = evalStudioEnv(rd, mode) * 0.52;
        let vig = smoothstep(1.35, 0.20, length(uv));
        col = bg * (0.78 + 0.22 * vig);
    }

    col *= 0.88;
    col = acesToneMap(col);

    col = mix(vec3f(0.0015), vec3f(0.92), col);

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    col += vec3f((hash21(fc) - 0.5) / 255.0);

    return finish(clamp(col, vec3f(0.0), vec3f(1.0)));
}
