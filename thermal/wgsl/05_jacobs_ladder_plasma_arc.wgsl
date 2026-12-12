// Jacob's Ladder plasma arc. Ported from thermal/lib/05_jacobs_ladder_plasma_arc.glsl.
// The GLSL study declares only the five core uniforms, so the standard 32-byte
// Uniforms block covers it (no study extras need baking).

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

const MAT_BENCH: i32 = 0;
const MAT_BASEPLATE: i32 = 1;
const MAT_CERAMIC: i32 = 2;
const MAT_BRASS: i32 = 3;
const MAT_COPPER: i32 = 4;

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = fract(p3_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn noise2D(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uv = f * f * (3.0 - 2.0 * f);
    let a = hash12(i + vec2f(0.0, 0.0));
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uv.x), mix(c, d, uv.x), uv.y);
}

fn noise3D(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uv = f * f * (3.0 - 2.0 * f);
    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));
    let nx00 = mix(n000, n100, uv.x);
    let nx10 = mix(n010, n110, uv.x);
    let nx01 = mix(n001, n101, uv.x);
    let nx11 = mix(n011, n111, uv.x);
    let nxy0 = mix(nx00, nx10, uv.y);
    let nxy1 = mix(nx01, nx11, uv.y);
    return mix(nxy0, nxy1, uv.z);
}

fn fbm2(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, 0.60, -0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise2D(p);
        p = m * p * 2.03 + vec2f(17.1, 31.7);
        a = a * 0.5;
    }
    return v;
}

fn sdRoundBox(p: vec3f, b: vec3f, r: f32) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

fn sdCylinder(p: vec3f, r: f32, h: f32) -> f32 {
    let d = abs(vec2f(length(p.xz), p.y)) - vec2f(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdCappedCone(p: vec3f, h: f32, r1: f32, r2: f32) -> f32 {
    let q = vec2f(length(p.xz), p.y);
    let k1 = vec2f(r2, h);
    let k2 = vec2f(r2 - r1, 2.0 * h);
    let ca = vec2f(q.x - min(q.x, select(r2, r1, q.y < 0.0)), abs(q.y) - h);
    let cb = q - k1 + k2 * clamp(dot(k1 - q, k2) / dot(k2, k2), 0.0, 1.0);
    let s = select(1.0, -1.0, cb.x < 0.0 && ca.y < 0.0);
    return s * sqrt(min(dot(ca, ca), dot(cb, cb)));
}

fn sdHexPrism(p_in: vec3f, h: vec2f) -> f32 {
    let k = vec3f(-0.8660254, 0.5, 0.57735027);
    var p = abs(p_in);
    let m = 2.0 * min(dot(k.xy, p.xz), 0.0);
    p = vec3f(p.x - m * k.x, p.y, p.z - m * k.y);
    let d = vec2f(
        length(p.xz - vec2f(clamp(p.x, -k.z * h.x, k.z * h.x), h.x)) * sign(p.z - h.x),
        p.y - h.y
    );
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdCapsule(p: vec3f, a: vec3f, b: vec3f, r: f32) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn electrodeX(y: f32) -> f32 {
    if (y <= 0.88) {
        let t = clamp((y - 0.64) / 0.24, 0.0, 1.0);
        let s = t * t * (3.0 - 2.0 * t);
        return mix(0.19, 0.058, s);
    } else {
        let t = clamp((y - 0.88) / 1.40, 0.0, 1.0);
        return 0.058 + 0.26 * pow(t, 1.28) + 0.14 * t * t * t;
    }
}

fn getArcPhase() -> f32 {
    if (u.open > 0.0001) {
        return clamp(u.open, 0.0, 1.0);
    }
    return fract(0.46 + u.time * 0.14);
}

fn getArcY(phase: f32) -> f32 {
    return mix(0.91, 2.19, phase);
}

fn evalArcPoint(uu: f32, arcY: f32, phase: f32, tAnim: f32) -> vec3f {
    let halfSpan = electrodeX(arcY) - 0.021;
    let env = max(0.0, 1.0 - uu * uu);
    let bowHeight = (0.08 + 0.30 * pow(phase, 1.2)) * env;

    let w1 = sin(uu * 4.5 - tAnim * 6.5) * 0.018;
    let w2 = sin(uu * 11.3 + tAnim * 13.7 + phase * 9.0) * 0.008;
    let w3 = sin(uu * 23.0 - tAnim * 21.0) * 0.003;
    let dy = bowHeight + env * (w1 + w2 + w3) * (0.55 + 0.85 * phase);

    let z1 = sin(uu * 3.8 + tAnim * 5.2) * 0.024;
    let z2 = cos(uu * 9.7 - tAnim * 11.4 + phase * 6.0) * 0.010;
    let dz = env * (z1 + z2) * (0.45 + 0.85 * phase);

    return vec3f(uu * halfSpan, arcY + dy, dz);
}

fn evalArcSecondary(uu: f32, arcY: f32, phase: f32, tAnim: f32) -> vec3f {
    var p = evalArcPoint(uu, arcY, phase, tAnim);
    let env = max(0.0, 1.0 - uu * uu);
    p.y = p.y + env * (0.014 + 0.016 * sin(uu * 7.5 + tAnim * 14.0));
    p.z = p.z + env * (0.014 * cos(uu * 8.2 - tAnim * 12.5));
    return p;
}

struct ArcDist {
    d: f32,
    u: f32,
};

fn distToArc(p: vec3f, arcY: f32, phase: f32, tAnim: f32) -> ArcDist {
    let halfSpan = max(electrodeX(arcY) - 0.021, 0.02);
    var uu = clamp(p.x / halfSpan, -1.0, 1.0);
    for (var i: i32 = 0; i < 2; i = i + 1) {
        let c = evalArcPoint(uu, arcY, phase, tAnim);
        let c2 = evalArcPoint(clamp(uu + 0.02, -1.0, 1.0), arcY, phase, tAnim);
        let tang = c2 - c;
        let denom = dot(tang, tang) + 1e-6;
        let du = dot(p - c, tang) / denom * 0.02;
        uu = clamp(uu + du, -1.0, 1.0);
    }
    return ArcDist(length(p - evalArcPoint(uu, arcY, phase, tAnim)), uu);
}

fn sdInsulatorColumn(p: vec3f) -> f32 {
    let core = sdCylinder(p - vec3f(0.0, 0.335, 0.0), 0.072, 0.245);

    var sheds = 1e5;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let fi = f32(i);
        let cy = 0.165 + fi * 0.088;
        let rOuter = 0.132 - fi * 0.004;
        let rTop = 0.076;
        let topCone = sdCappedCone(p - vec3f(0.0, cy + 0.012, 0.0), 0.024, rOuter, rTop) - 0.008;
        let dripLip = sdCappedCone(p - vec3f(0.0, cy - 0.012, 0.0), 0.010, rOuter * 0.84, rOuter) - 0.006;
        let shed = smin(topCone, dripLip, 0.010);
        sheds = min(sheds, shed);
    }

    let skirt = sdCappedCone(p - vec3f(0.0, 0.115, 0.0), 0.028, 0.118, 0.092) - 0.007;

    var d = smin(core, sheds, 0.012);
    d = smin(d, skirt, 0.010);
    return d;
}

fn sdCopperElectrodes(p: vec3f) -> f32 {
    let q = vec3f(abs(p.x), p.y, p.z);
    var d = 1e5;

    let yStart = 0.62;
    let yEnd = 2.28;
    let dy = (yEnd - yStart) / 10.0;
    let rodR = 0.0235;

    var prevP = vec3f(electrodeX(yStart), yStart, 0.0);
    for (var i: i32 = 1; i <= 10; i = i + 1) {
        let yn = yStart + f32(i) * dy;
        let nextP = vec3f(electrodeX(yn), yn, 0.0);
        d = min(d, sdCapsule(q, prevP, nextP, rodR));
        prevP = nextP;
    }

    let tipP = vec3f(electrodeX(yEnd), yEnd, 0.0);
    d = smin(d, length(q - tipP) - 0.0255, 0.008);
    return d;
}

struct HeroMat {
    d: f32,
    mat: i32,
};

fn mapHeroMat(p: vec3f) -> HeroMat {
    var mat_id = MAT_BASEPLATE;
    var d = 1e5;

    let baseMain = sdRoundBox(p - vec3f(0.0, 0.044, 0.0), vec3f(0.50, 0.032, 0.25), 0.012);
    let baseStep = sdRoundBox(p - vec3f(0.0, 0.080, 0.0), vec3f(0.45, 0.016, 0.205), 0.009);
    let dBase = smin(baseMain, baseStep, 0.008);
    if (dBase < d) { d = dBase; mat_id = MAT_BASEPLATE; }

    let pSym = vec3f(abs(p.x), p.y, p.z);
    let dTowers = sdInsulatorColumn(pSym - vec3f(0.19, 0.0, 0.0));
    let dSaddle = sdRoundBox(p - vec3f(0.0, 0.145, 0.0), vec3f(0.16, 0.042, 0.085), 0.018);
    let dCeramic = smin(dTowers, dSaddle, 0.018);
    if (dCeramic < d) { d = dCeramic; mat_id = MAT_CERAMIC; }

    var dBrass = 1e5;
    let pCol = pSym - vec3f(0.19, 0.615, 0.0);
    let capCyl = sdCylinder(pCol + vec3f(0.0, 0.018, 0.0), 0.064, 0.022) - 0.004;
    let hexNut = sdHexPrism(pCol - vec3f(0.0, 0.024, 0.0), vec2f(0.046, 0.024)) - 0.003;
    let clampCol = sdCylinder(pCol - vec3f(0.0, 0.052, 0.0), 0.036, 0.016) - 0.003;
    let pScrew = pSym - vec3f(0.245, 0.635, 0.0);
    let screw = sdCylinder(pScrew.yxz, 0.015, 0.024) - 0.002;
    dBrass = min(dBrass, min(min(capCyl, hexNut), min(clampCol, screw)));

    let pBolt = vec3f(abs(p.x) - 0.425, p.y - 0.094, abs(p.z) - 0.175);
    let bolt = sdHexPrism(pBolt, vec2f(0.022, 0.014)) - 0.002;
    let washer = sdCylinder(pBolt + vec3f(0.0, 0.010, 0.0), 0.030, 0.004);
    dBrass = min(dBrass, min(bolt, washer));

    let plaque = sdRoundBox(p - vec3f(0.0, 0.048, 0.258), vec3f(0.12, 0.022, 0.005), 0.002);
    dBrass = min(dBrass, plaque);

    if (dBrass < d) { d = dBrass; mat_id = MAT_BRASS; }

    let dCopper = sdCopperElectrodes(p);
    if (dCopper < d) { d = dCopper; mat_id = MAT_COPPER; }

    return HeroMat(d, mat_id);
}

fn mapHero(p: vec3f) -> f32 {
    return mapHeroMat(p).d;
}

fn calcHeroNormal(p: vec3f) -> vec3f {
    let e = 0.0008;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * e) +
        k.yyx * mapHero(p + k.yyx * e) +
        k.yxy * mapHero(p + k.yxy * e) +
        k.xxx * mapHero(p + k.xxx * e)
    );
}

fn calcSoftShadow(p: vec3f, N: vec3f, L: vec3f, tMax: f32, k: f32) -> f32 {
    let ro = p + N * 0.014;
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + L * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t = t + max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, N: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 5; i = i + 1) {
        let h = 0.022 * f32(i);
        let d = min(p.y + N.y * h, mapHero(p + N * h));
        occ = occ + (h - d) * sca;
        sca = sca * 0.72;
    }
    return clamp(1.0 - 2.6 * occ, 0.15, 1.0);
}

fn evalStudioEnv(rd: vec3f, light_mode: i32) -> vec3f {
    let up = clamp(rd.y, -1.0, 1.0);

    var botCol = vec3f(0.008, 0.009, 0.013);
    var horCol = vec3f(0.022, 0.025, 0.034);
    var topCol = vec3f(0.011, 0.013, 0.020);

    if (light_mode == 1) {
        botCol = vec3f(0.09);
        horCol = vec3f(0.18);
        topCol = vec3f(0.14);
    } else if (light_mode == 2) {
        botCol = vec3f(0.007, 0.008, 0.011);
        horCol = vec3f(0.018, 0.020, 0.028);
        topCol = vec3f(0.010, 0.012, 0.017);
    } else if (light_mode == 3) {
        botCol = vec3f(0.009, 0.010, 0.014);
        horCol = vec3f(0.024, 0.027, 0.036);
        topCol = vec3f(0.013, 0.015, 0.022);
    }

    var col = mix(horCol, topCol, smoothstep(0.0, 0.75, up));
    col = mix(col, botCol, smoothstep(0.0, -0.45, up));

    let topBox = smoothstep(0.62, 0.86, rd.y) * smoothstep(0.55, 0.25, abs(rd.x)) * smoothstep(0.65, 0.30, abs(rd.z));
    let topBoxCol = select(vec3f(0.75, 0.80, 0.90), vec3f(0.95), light_mode == 1);
    let topGainInner = select(0.30, 0.85, light_mode == 1);
    let topGain = select(topGainInner, 0.55, light_mode == 0);
    col = col + topBox * topBoxCol * topGain;

    let keyDir = normalize(vec3f(-0.68, 0.52, 0.52));
    let keySpot = smoothstep(0.76, 0.94, dot(rd, keyDir));
    let keyCol = select(vec3f(1.10, 1.03, 0.95), vec3f(1.15), light_mode == 1);
    let keyGainInner = select(0.25, 0.20, light_mode == 2);
    let keyGainInner2 = select(keyGainInner, 0.95, light_mode == 1);
    let keyGain = select(keyGainInner2, 0.85, light_mode == 0);
    col = col + keySpot * keyCol * keyGain;

    let rimDir = select(normalize(vec3f(0.74, 0.38, -0.55)), normalize(vec3f(0.94, 0.18, 0.28)), light_mode == 2);
    let rimSpot = smoothstep(0.78, 0.96, dot(rd, rimDir));
    let rimCol = select(vec3f(0.78, 0.88, 1.08), vec3f(0.85), light_mode == 1);
    let rimGain = select(select(0.55, 0.75, light_mode == 0), 1.65, light_mode == 2);
    col = col + rimSpot * rimCol * rimGain;

    let backDir = normalize(vec3f(-0.12, 0.34, -0.93));
    let backSpot = smoothstep(0.70, 0.94, dot(rd, backDir));
    let backCol = select(vec3f(0.92, 0.95, 1.06), vec3f(0.70), light_mode == 1);
    col = col + backSpot * backCol * select(0.18, 2.10, light_mode == 3);

    let flagR = smoothstep(0.68, 0.88, rd.x) * smoothstep(0.45, 0.10, abs(rd.y - 0.08)) * smoothstep(0.55, 0.15, abs(rd.z - 0.12));
    let flagL = smoothstep(0.74, 0.92, -rd.x) * smoothstep(0.42, 0.10, abs(rd.y - 0.05)) * smoothstep(0.55, 0.15, abs(rd.z + 0.18));
    let flagMask = select(max(flagR, flagL * 0.65), flagL, light_mode == 2);
    col = col * (1.0 - 0.68 * flagMask);

    return col;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / (PI * d * d + 1e-6);
}

fn G_SchlickGGX(NoV: f32, NoL: f32, rough: f32) -> f32 {
    var k = (rough + 1.0);
    k = (k * k) * 0.125;
    let gv = NoV / (NoV * (1.0 - k) + k + 1e-6);
    let gl = NoL / (NoL * (1.0 - k) + k + 1e-6);
    return gv * gl;
}

fn F_Schlick(VoH: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - VoH, 0.0, 1.0), 5.0);
}

fn evalPBR(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, metallic: f32) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) { return vec3f(0.0); }
    let NoV = max(dot(N, V), 0.001);
    let H = normalize(V + L);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let F0 = mix(vec3f(0.04), albedo, metallic);
    let a = max(rough * rough, 0.008);
    let D = D_GGX(NoH, a);
    let G = G_SchlickGGX(NoV, NoL, rough);
    let F = F_Schlick(VoH, F0);

    let spec = (D * G * F) / (4.0 * NoV * NoL + 1e-5);
    let kd = (vec3f(1.0) - F) * (1.0 - metallic);
    return (kd * albedo / PI + spec) * lightCol * NoL;
}

struct Material {
    albedo: vec3f,
    rough: f32,
    metallic: f32,
    clearcoat: f32,
    emissive: vec3f,
    nmod: vec3f,
};

fn getMaterial(p: vec3f, N: vec3f, mat_id: i32, arc_y: f32, phase: f32) -> Material {
    var albedo = vec3f(0.0);
    var rough = 0.0;
    var metallic = 0.0;
    var clearcoat = 0.0;
    var emissive = vec3f(0.0);
    var nmod = N;

    if (mat_id == MAT_BENCH) {
        let g1 = fbm2(p.xz * 3.5);
        let g2 = noise2D(p.xz * 26.0);
        let micro = noise2D(p.xz * 95.0);
        albedo = mix(vec3f(0.055, 0.060, 0.068), vec3f(0.085, 0.092, 0.104), g1 * 0.7 + g2 * 0.3);
        rough = clamp(0.32 + 0.14 * g1 + 0.06 * micro, 0.24, 0.55);
        metallic = 0.0;
        let eps = vec2f(0.015, 0.0);
        let h0 = fbm2(p.xz * 14.0);
        let hx = fbm2((p.xz + eps.xy) * 14.0);
        let hz = fbm2((p.xz + eps.yx) * 14.0);
        nmod = normalize(N + vec3f(h0 - hx, 0.0, h0 - hz) * 0.28);
    } else if (mat_id == MAT_BASEPLATE) {
        let crinkle = noise3D(p * 65.0) * 0.6 + noise3D(p * 140.0) * 0.4;
        albedo = mix(vec3f(0.07, 0.075, 0.085), vec3f(0.115, 0.122, 0.135), crinkle);
        rough = 0.42 + 0.14 * crinkle;
        metallic = 0.62;
    } else if (mat_id == MAT_CERAMIC) {
        let glazeVar = noise3D(p * 18.0);
        let ribBand = smoothstep(0.10, 0.56, p.y);
        let deepBrown = vec3f(0.17, 0.058, 0.028);
        let warmChestnut = vec3f(0.34, 0.125, 0.055);
        let shedTone = clamp(N.y * 0.5 + 0.5, 0.0, 1.0);
        albedo = mix(deepBrown, warmChestnut, 0.35 + 0.45 * shedTone + 0.20 * glazeVar);
        albedo = albedo * mix(0.88, 1.05, ribBand);
        rough = 0.14 + 0.06 * glazeVar;
        metallic = 0.0;
        clearcoat = 0.92;
    } else if (mat_id == MAT_BRASS) {
        let brush = noise3D(vec3f(p.x * 12.0, p.y * 160.0, p.z * 12.0));
        albedo = mix(vec3f(0.76, 0.58, 0.25), vec3f(0.88, 0.71, 0.36), brush);
        rough = 0.24 + 0.10 * brush;
        metallic = 0.94;
    } else {
        let q = vec3f(abs(p.x), p.y, p.z);
        let cx = electrodeX(p.y);
        let ang = atan2(q.z, q.x - cx);
        let brushFine = noise2D(vec2f(ang * 14.0, p.y * 110.0));
        let brushLong = noise2D(vec2f(ang * 48.0, p.y * 12.0));
        let grain = 0.65 * brushFine + 0.35 * brushLong;

        let pureCopper = mix(vec3f(0.88, 0.48, 0.32), vec3f(0.97, 0.60, 0.42), grain);

        let heatZone = smoothstep(1.55, 2.26, p.y);
        let strawGold = vec3f(0.74, 0.50, 0.26);
        let temperViolet = vec3f(0.36, 0.22, 0.34);
        let gunmetalTip = vec3f(0.20, 0.22, 0.28);

        var tarnished = mix(pureCopper, strawGold, smoothstep(0.0, 0.35, heatZone));
        tarnished = mix(tarnished, temperViolet, smoothstep(0.30, 0.70, heatZone));
        tarnished = mix(tarnished, gunmetalTip, smoothstep(0.68, 1.0, heatZone));

        let innerFace = smoothstep(0.015, -0.015, q.x - cx);
        let arcTrack = innerFace * smoothstep(0.84, 1.05, p.y) * (0.45 + 0.55 * noise2D(vec2f(p.y * 28.0, q.z * 35.0)));
        albedo = mix(tarnished, tarnished * vec3f(0.55, 0.50, 0.58), arcTrack * 0.42);

        rough = clamp(0.18 + 0.11 * grain + 0.18 * heatZone + 0.08 * arcTrack, 0.14, 0.54);
        metallic = mix(0.96, 0.76, heatZone * 0.65);

        if (u.light_mode != 1) {
            let contactPt = vec3f(electrodeX(arc_y) - 0.022, arc_y, 0.0);
            let dContact = length(q - contactPt);
            let spotCore = exp(-dContact * dContact / (0.014 * 0.014));
            let spotGlow = exp(-dContact * dContact / (0.042 * 0.042));
            emissive = emissive + vec3f(1.0, 0.88, 1.0) * spotCore * 3.2;
            emissive = emissive + vec3f(0.95, 0.42, 0.16) * spotGlow * 0.9;
        }
    }

    if (u.light_mode == 1) {
        let lum = dot(albedo, vec3f(0.299, 0.587, 0.114));
        if (mat_id == MAT_BENCH) {
            albedo = vec3f(0.14);
        } else if (mat_id == MAT_BASEPLATE) {
            albedo = vec3f(0.20);
        } else if (mat_id == MAT_CERAMIC) {
            albedo = vec3f(mix(0.28, 0.42, clamp(N.y * 0.5 + 0.5, 0.0, 1.0)));
            clearcoat = 0.55;
        } else if (mat_id == MAT_BRASS) {
            albedo = vec3f(0.58);
            metallic = 0.65;
        } else {
            albedo = vec3f(mix(0.68, 0.46, smoothstep(1.65, 2.26, p.y)));
            metallic = 0.75;
        }
        albedo = mix(vec3f(lum), albedo, 0.65);
        emissive = vec3f(0.0);
    }

    return Material(albedo, rough, metallic, clearcoat, emissive, nmod);
}

struct Plasma {
    light: vec3f,
    alpha: f32,
};

fn marchPlasmaArc(ro: vec3f, rd: vec3f, tHit: f32, arcY: f32, phase: f32, tAnim: f32, fc: vec2f) -> Plasma {
    var plasma_light = vec3f(0.0);
    var plasma_alpha = 0.0;

    let arcCenter = vec3f(0.0, arcY + 0.14 * phase + 0.06, 0.0);
    let arcBoundR = electrodeX(arcY) + 0.36;

    let oc = ro - arcCenter;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - arcBoundR * arcBoundR;
    let disc = b * b - c;
    if (disc < 0.0) { return Plasma(plasma_light, plasma_alpha); }

    let sq = sqrt(disc);
    let t0 = max(0.05, -b - sq);
    let t1 = min(tHit, -b + sq);
    if (t1 <= t0) { return Plasma(plasma_light, plasma_alpha); }

    let dt = (t1 - t0) / 44.0;
    let jitter = fract(sin(dot(fc, vec2f(12.9898, 78.233))) * 43758.5453);
    var t = t0 + dt * jitter;

    let flicker = 0.92 + 0.08 * sin(tAnim * 37.0) * cos(tAnim * 19.0);
    let releaseEnv = 1.0 - smoothstep(0.93, 1.0, phase) * 0.45;
    let intensity = flicker * releaseEnv;

    for (var i: i32 = 0; i < 44; i = i + 1) {
        let p = ro + rd * t;
        let ad = distToArc(p, arcY, phase, tAnim);
        let pu = ad.u;
        let d1 = ad.d;

        let pSec = evalArcSecondary(pu, arcY, phase, tAnim);
        let d2 = length(p - pSec);

        let rCore = 0.0085 + 0.003 * (1.0 - pu * pu);
        let rInner = 0.026;
        let rOuter = 0.095;

        let core = exp(-d1 * d1 / (rCore * rCore));
        let secCore = exp(-d2 * d2 / (0.0065 * 0.0065)) * 0.38;
        let sheath = 1.0 / (1.0 + (d1 * d1) / (rInner * rInner));
        let corona = exp(-d1 / rOuter) / (1.0 + d1 * 6.5);

        let cPt = evalArcPoint(pu, arcY, phase, tAnim);
        let above = max(0.0, p.y - cPt.y);
        let plumeDist = length(vec2f(p.x - cPt.x, p.z - cPt.z));
        let plume = exp(-plumeDist * 14.0) * exp(-above * 6.5) * smoothstep(0.0, 0.03, above) * 0.16;

        if (u.light_mode == 1) {
            let neut = (core * 1.15 + secCore * 0.45 + sheath * 0.18);
            plasma_light = plasma_light + vec3f(0.76) * neut * dt * 11.0;
            plasma_alpha = plasma_alpha + (core * 0.85 + sheath * 0.12) * dt * 12.0;
        } else {
            let coreCol = vec3f(1.00, 0.96, 1.00);
            let sheathCol = vec3f(0.64, 0.36, 1.00);
            let coronaCol = vec3f(0.22, 0.42, 1.00);
            let plumeCol = vec3f(0.36, 0.26, 0.88);

            let stepEm =
                coreCol * (core * 44.0 + secCore * 22.0) +
                sheathCol * (sheath * 6.2) +
                coronaCol * (corona * 2.15) +
                plumeCol * (plume * 2.2);

            plasma_light = plasma_light + stepEm * intensity * dt;
            plasma_alpha = plasma_alpha + (core * 0.9 + sheath * 0.15) * dt * 8.0;
        }
        t = t + dt;
    }
    plasma_alpha = clamp(plasma_alpha, 0.0, 0.92);
    return Plasma(plasma_light, plasma_alpha);
}

struct Camera {
    ro: vec3f,
    rd: vec3f,
};

fn getCamera(uv: vec2f, arcY: f32) -> Camera {
    var ta = vec3f(0.0);
    var ro = vec3f(0.0);
    var fl = 0.0;

    if (u.cam_mode == 1) {
        let focusY = clamp(arcY + 0.08, 1.02, 2.08);
        ta = vec3f(0.0, focusY, 0.0);
        ro = vec3f(0.24, focusY + 0.08, 1.38);
        fl = 2.65;
    } else {
        ta = vec3f(0.0, 1.12, 0.0);
        ro = vec3f(0.75, 1.38, 4.95);
        fl = 1.85;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fl * cw);
    return Camera(ro, rd);
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    var mapped = (x * (a * x + b)) / (x * (c * x + d) + e);
    mapped = mapped / (vec3f(1.0) + 0.12 * mapped);
    return clamp(mapped, vec3f(0.0), vec3f(0.92));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / min(u.res.x, u.res.y);

    let phase = getArcPhase();
    let arcY = getArcY(phase);
    let tAnim = u.time + u.open * 4.5;

    let cam = getCamera(uv, arcY);
    let ro = cam.ro;
    let rd = cam.rd;

    var t = 0.0;
    let tMax = 14.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let d = min(p.y, dHero);
        if (d < 0.0007) {
            hit = true;
            break;
        }
        t = t + d;
        if (t > tMax) { break; }
    }

    var col = vec3f(0.0);
    let tHit = select(tMax, t, hit);

    if (!hit) {
        col = evalStudioEnv(rd, u.light_mode);
        if (u.light_mode != 1) {
            let arcCenter = vec3f(0.0, arcY + 0.12 * phase + 0.05, 0.0);
            let tClosest = max(0.0, dot(arcCenter - ro, rd));
            let dRay = length(ro + rd * tClosest - arcCenter);
            col = col + vec3f(0.14, 0.18, 0.45) * exp(-dRay * 2.4) * 0.24;
        }
    } else {
        let p = ro + rd * t;
        let dHero = mapHero(p);

        let isBench = (p.y <= dHero + 0.001);

        var matId = MAT_BENCH;
        var N = vec3f(0.0, 1.0, 0.0);
        if (isBench) {
            matId = MAT_BENCH;
            N = vec3f(0.0, 1.0, 0.0);
        } else {
            let hm = mapHeroMat(p);
            matId = hm.mat;
            N = calcHeroNormal(p);
        }

        let V = -rd;
        let mat = getMaterial(p, N, matId, arcY, phase);
        let albedo = mat.albedo;
        let rough = mat.rough;
        let metallic = mat.metallic;
        let clearcoat = mat.clearcoat;
        let emissive = mat.emissive;
        let Nmod = mat.nmod;

        let ao = calcAO(p, N);

        var keyDir = vec3f(0.0);
        var keyCol = vec3f(0.0);
        var rimDir = vec3f(0.0);
        var rimCol = vec3f(0.0);
        var fillDir = vec3f(0.0);
        var fillCol = vec3f(0.0);

        if (u.light_mode == 1) {
            keyDir = normalize(vec3f(-0.62, 0.72, 0.56));
            keyCol = vec3f(2.35);
            rimDir = normalize(vec3f(0.75, 0.45, -0.52));
            rimCol = vec3f(1.45);
            fillDir = normalize(vec3f(0.45, 0.35, 0.82));
            fillCol = vec3f(0.65);
        } else if (u.light_mode == 2) {
            keyDir = normalize(vec3f(0.92, 0.20, 0.33));
            keyCol = vec3f(2.85, 2.72, 2.55);
            rimDir = normalize(vec3f(-0.84, 0.26, -0.48));
            rimCol = vec3f(0.95, 1.12, 1.38);
            fillDir = normalize(vec3f(-0.25, 0.55, 0.80));
            fillCol = vec3f(0.28, 0.32, 0.40);
        } else if (u.light_mode == 3) {
            keyDir = normalize(vec3f(-0.14, 0.42, -0.90));
            keyCol = vec3f(3.40, 3.45, 3.70);
            rimDir = normalize(vec3f(0.78, 0.48, -0.40));
            rimCol = vec3f(1.60, 1.72, 1.95);
            fillDir = normalize(vec3f(-0.35, 0.55, 0.76));
            fillCol = vec3f(0.52, 0.54, 0.60);
        } else {
            keyDir = normalize(vec3f(-0.60, 0.74, 0.55));
            keyCol = vec3f(2.15, 2.02, 1.88);
            rimDir = normalize(vec3f(0.76, 0.44, -0.50));
            rimCol = vec3f(1.25, 1.38, 1.62);
            fillDir = normalize(vec3f(0.38, 0.40, 0.84));
            fillCol = vec3f(0.36, 0.40, 0.48);
        }

        let shKey = calcSoftShadow(p, N, keyDir, 5.0, 14.0);
        let shRim = calcSoftShadow(p, N, rimDir, 5.0, 10.0);

        col = vec3f(0.0);
        col = col + evalPBR(Nmod, V, keyDir, keyCol * shKey, albedo, rough, metallic);
        col = col + evalPBR(Nmod, V, rimDir, rimCol * shRim, albedo, rough, metallic);
        col = col + evalPBR(Nmod, V, fillDir, fillCol * ao, albedo, rough, metallic);

        if (clearcoat > 0.01) {
            col = col + evalPBR(N, V, keyDir, keyCol * shKey, vec3f(0.04), 0.08, 0.0) * clearcoat;
            col = col + evalPBR(N, V, rimDir, rimCol * shRim, vec3f(0.04), 0.08, 0.0) * clearcoat;
        }

        let R = reflect(-V, Nmod);
        let envRefl = evalStudioEnv(R, u.light_mode);
        let envDiff = evalStudioEnv(Nmod, u.light_mode);
        let F0 = mix(vec3f(0.04), albedo, metallic);
        let F_env = F_Schlick(max(dot(Nmod, V), 0.0), F0);

        let specOcc = clamp(ao * 0.8 + 0.2, 0.0, 1.0);
        let iblDiff = (vec3f(1.0) - F_env) * (1.0 - metallic) * albedo * envDiff * ao * 0.95;
        let iblSpec = F_env * envRefl * mix(1.0, 0.35, rough) * specOcc * 1.15;
        col = col + iblDiff + iblSpec;

        if (clearcoat > 0.01) {
            let Rcc = reflect(-V, N);
            let Fcc = 0.04 + 0.96 * pow(1.0 - max(dot(N, V), 0.0), 5.0);
            col = col + evalStudioEnv(Rcc, u.light_mode) * Fcc * clearcoat * specOcc * 1.1;
        }

        if (u.light_mode != 1) {
            let plasmaGainInner = select(0.85, 0.78, u.light_mode == 2);
            let plasmaGain = select(plasmaGainInner, 1.0, u.light_mode == 0);

            var arcPts: array<vec3f, 3>;
            arcPts[0] = evalArcPoint(-0.72, arcY, phase, tAnim);
            arcPts[1] = evalArcPoint(0.00, arcY, phase, tAnim);
            arcPts[2] = evalArcPoint(0.72, arcY, phase, tAnim);

            var arcCols: array<vec3f, 3>;
            arcCols[0] = vec3f(0.60, 0.44, 1.00) * 2.15 * plasmaGain;
            arcCols[1] = vec3f(0.46, 0.56, 1.00) * 3.25 * plasmaGain;
            arcCols[2] = vec3f(0.60, 0.44, 1.00) * 2.15 * plasmaGain;

            for (var li: i32 = 0; li < 3; li = li + 1) {
                let toL = arcPts[li] - p;
                let dist = length(toL);
                let L = toL / (dist + 1e-5);
                let atten = 1.0 / (0.14 + dist * dist * 1.35);

                var shArc = 1.0;
                if (isBench || matId == MAT_BASEPLATE) {
                    shArc = calcSoftShadow(p, N, L, max(dist - 0.06, 0.05), 8.0);
                }

                let arcRough = select(rough, max(rough * 0.82, 0.14), matId == MAT_COPPER);
                col = col + evalPBR(Nmod, V, L, arcCols[li] * atten * shArc, albedo, arcRough, metallic);

                if (clearcoat > 0.01) {
                    col = col + evalPBR(N, V, L, arcCols[li] * atten * shArc, vec3f(0.05), 0.10, 0.0) * clearcoat * 1.35;
                }
            }
        }

        col = col + emissive;

        if (isBench) {
            let rBench = length(p.xz);
            let fade = smoothstep(2.2, 7.5, rBench);
            col = mix(col, evalStudioEnv(rd, u.light_mode), fade);
        }
    }

    let plasma = marchPlasmaArc(ro, rd, tHit, arcY, phase, tAnim, fc);

    if (u.light_mode == 1) {
        col = mix(col, vec3f(0.55), plasma.alpha * 0.65) + plasma.light * 0.35;
    } else {
        col = col * (1.0 - plasma.alpha * 0.35) + plasma.light;
    }

    col = max(col, vec3f(0.0036));

    col = acesToneMap(col);
    col = pow(col, vec3f(1.0 / 2.2));

    let vig = 1.0 - 0.14 * dot(uv, uv);
    col = col * clamp(vig, 0.80, 1.0);

    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }

    return vec4f(col, 1.0);
}
