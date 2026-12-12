// 09_crystallized_rock_candy_stick.wgsl
// Crystallized rock-candy stick with sucrose prisms, syrup meniscus and caustics.
// Faithful port of food/lib/09_crystallized_rock_candy_stick.glsl.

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
const IOR_SUCROSE: f32 = 1.54;
const IOR_SYRUP: f32 = 1.48;

const MAT_BENCH: i32 = 1;
const MAT_WOOD: i32 = 2;
const MAT_CRYSTAL: i32 = 3;
const MAT_SYRUP: i32 = 4;

struct StickEnds {
    a: vec3f,
    b: vec3f,
};
struct StickLocal {
    lp: vec3f,
    len: f32,
};
struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    saturation: f32,
    envGain: f32,
};
struct Camera {
    ro: vec3f,
    ta: vec3f,
    fov: f32,
};

fn safeNormalize(v: vec3f) -> vec3f {
    let l = length(v);
    if (l > 1e-6) {
        return v / l;
    }
    return vec3f(0.0, 1.0, 0.0);
}

fn safeNormalize2(v: vec2f) -> vec2f {
    let l = length(v);
    if (l > 1e-6) {
        return v / l;
    }
    return vec2f(1.0, 0.0);
}

fn safeAtan(y: f32, x: f32) -> f32 {
    if (abs(x) < 1e-6 && abs(y) < 1e-6) {
        return 0.0;
    }
    return atan2(y, x);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / max(k, 1e-5);
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn rot2xz(q: vec3f, a: f32) -> vec3f {
    let c = cos(a);
    let s = sin(a);
    return vec3f(c * q.x + s * q.z, q.y, -s * q.x + c * q.z);
}

fn rot2xy(q: vec3f, a: f32) -> vec3f {
    let c = cos(a);
    let s = sin(a);
    return vec3f(c * q.x + s * q.y, -s * q.x + c * q.y, q.z);
}

fn rot2yz(q: vec3f, a: f32) -> vec3f {
    let c = cos(a);
    let s = sin(a);
    return vec3f(q.x, c * q.y + s * q.z, -s * q.y + c * q.z);
}

fn refractGL(I: vec3f, N: vec3f, eta: f32) -> vec3f {
    let cosi = dot(N, I);
    let k = 1.0 - eta * eta * (1.0 - cosi * cosi);
    if (k < 0.0) {
        return vec3f(0.0);
    }
    return eta * I - (eta * cosi + sqrt(k)) * N;
}

fn hash11(p0: f32) -> f32 {
    var p = fract(p0 * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

fn hash21(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 += vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash31(p3in: vec3f) -> f32 {
    var p3 = fract(p3in * 0.1031);
    p3 += vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i + vec2f(0.0, 0.0)), hash21(i + vec2f(1.0, 0.0)), uu.x),
        mix(hash21(i + vec2f(0.0, 1.0)), hash21(i + vec2f(1.0, 1.0)), uu.x),
        uu.y
    );
}

fn noise3(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let n000 = hash31(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash31(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash31(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash31(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash31(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash31(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash31(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash31(i + vec3f(1.0, 1.0, 1.0));
    let nx00 = mix(n000, n100, uu.x);
    let nx10 = mix(n010, n110, uu.x);
    let nx01 = mix(n001, n101, uu.x);
    let nx11 = mix(n011, n111, uu.x);
    let nxy0 = mix(nx00, nx10, uu.y);
    let nxy1 = mix(nx01, nx11, uu.y);
    return mix(nxy0, nxy1, uu.z);
}

fn fbm2(p0: vec2f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.8, 0.6, -0.6, 0.8);
    for (var i: i32 = 0; i < 4; i++) {
        v += a * noise2(p);
        p = m * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn getGrow() -> f32 {
    let o = clamp(u.open, 0.0, 1.0);
    return mix(0.32, 1.0, smoothstep(0.0, 1.0, o));
}

fn getStickEndpoints(grow: f32) -> StickEnds {
    return StickEnds(
        vec3f(-1.38, 0.052, 0.24),
        vec3f(1.02, 0.14 + 0.35 * grow, -0.18)
    );
}

fn toStickLocal(p: vec3f, stickA: vec3f, stickB: vec3f) -> StickLocal {
    let ab = stickB - stickA;
    let stickLen = length(ab);
    let tx = ab / max(stickLen, 1e-5);
    let upRef = vec3f(0.0, 1.0, 0.0);
    let tz = safeNormalize(cross(tx, upRef));
    let ty = safeNormalize(cross(tz, tx));
    let d = p - stickA;
    return StickLocal(vec3f(dot(d, tx), dot(d, ty), dot(d, tz)), stickLen);
}

fn sdCapsule(p: vec3f, a: vec3f, b: vec3f, r: f32) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h) - r;
}

fn sdMonoclinicCrystal(qin: vec3f, sz: vec3f) -> f32 {
    var q = qin;
    q.x += 0.22 * q.y;

    let d1 = abs(q.x) - sz.x;
    let d2 = abs(q.x * 0.54 + q.z * 0.841) - sz.z;
    let d3 = abs(-q.x * 0.46 + q.z * 0.888) - sz.z * 1.04;

    let d4 = abs(q.y) - sz.y;
    let d5 = (q.y * 0.80 + q.x * 0.45 + q.z * 0.39) - sz.y * 0.92;
    let d6 = (-q.y * 0.82 + q.x * 0.36 - q.z * 0.44) - sz.y * 0.90;

    let k = 0.0035;
    let dSide = smax(d1, smax(d2, d3, k), k);
    let dCap = smax(d4, smax(d5, d6, k), k);
    return smax(dSide, dCap, k);
}

fn sdWoodenStick(p: vec3f, stickA: vec3f, stickB: vec3f) -> f32 {
    let pa = p - stickA;
    let ba = stickB - stickA;
    let ba2 = max(dot(ba, ba), 1e-6);
    let h = clamp(dot(pa, ba) / ba2, 0.0, 1.0);
    let r = mix(0.050, 0.054, h);
    let proj = pa - ba * h;
    let dRadial = length(proj) - r;
    let len = sqrt(ba2);
    let along = dot(pa, ba / len);
    let dEnd = max(-along, along - len);
    let w = vec2f(dRadial, dEnd);
    return min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - 0.008;
}

fn sdCrystalCluster(p: vec3f, stickA: vec3f, stickB: vec3f, grow: f32) -> f32 {
    let cA = mix(stickA, stickB, vec3f(0.32));
    let cB = mix(stickA, stickB, vec3f(0.98));
    let boundR = 0.22 + 0.34 * grow;
    let dBound = sdCapsule(p, cA, cB, boundR);
    if (dBound > 0.14) {
        return dBound;
    }

    let sl = toStickLocal(p, stickA, stickB);
    let lp = sl.lp;
    let stickLen = sl.len;

    var d = 1e5;

    let NUM_CRYSTALS: i32 = 24;
    for (var i: i32 = 0; i < NUM_CRYSTALS; i++) {
        let fi = f32(i);
        let frac = fi / f32(NUM_CRYSTALS - 1);

        let tier = hash11(fi * 7.31 + 1.7);
        let localGrow = clamp((grow - 0.18 * tier) / (1.0 - 0.18 * tier), 0.18, 1.0);
        let sizeScale = mix(0.42, 1.0, localGrow);

        let tAlong = mix(0.36, 0.96, frac) + (hash11(fi * 13.7 + 2.1) - 0.5) * 0.04;
        let xPos = tAlong * stickLen;

        var env = sin(clamp((tAlong - 0.30) / 0.72, 0.0, 1.0) * PI);
        env = 0.48 + 0.52 * pow(max(env, 0.0), 0.65);

        let ang = fi * 2.3999632 + 0.45;
        let radOffset = (0.048 + 0.115 * grow * env) * (0.72 + 0.52 * hash11(fi * 5.13 + 3.9));
        let center = vec3f(xPos, sin(ang) * radOffset, cos(ang) * radOffset);

        var q = lp - center;

        let tilt1 = ang + (hash11(fi * 19.1 + 0.3) - 0.5) * 0.65;
        let tilt2 = (hash11(fi * 23.3 + 4.2) - 0.5) * 1.15;
        let tilt3 = (hash11(fi * 29.7 + 8.1) - 0.5) * 1.10;

        q = rot2yz(q, -tilt1);
        q = rot2xy(q, tilt2);
        q = rot2xz(q, tilt3);

        let baseR = (0.068 + 0.072 * hash11(fi * 11.3 + 5.5)) * sizeScale * env;
        let aspectY = 1.15 + 0.85 * hash11(fi * 17.9 + 9.1);
        let aspectZ = 0.78 + 0.42 * hash11(fi * 31.1 + 2.7);
        var sz = vec3f(baseR, baseR * aspectY, baseR * aspectZ);

        if (i == 6 || i == 11 || i == 15 || i == 19) {
            sz *= vec3f(1.24, 1.28, 1.18);
        }

        let dc = sdMonoclinicCrystal(q, sz);
        d = min(d, dc);
    }

    for (var j: i32 = 0; j < 3; j++) {
        let fj = f32(j);
        let ang = fj * 2.09439 + 0.8;
        let center = vec3f(stickLen * 0.99, sin(ang) * 0.045 * grow, cos(ang) * 0.045 * grow);
        var q = lp - center;
        q = rot2yz(q, -ang);
        q = rot2xy(q, 0.55 + 0.25 * fj);
        let sz = vec3f(0.085, 0.135, 0.078) * mix(0.45, 1.0, grow);
        d = min(d, sdMonoclinicCrystal(q, sz));
    }

    return d;
}

fn sdSyrupMeniscus(p: vec3f, stickA: vec3f, stickB: vec3f, grow: f32, dCrystal: f32) -> f32 {
    let poolCenter = mix(stickA, stickB, vec3f(0.66));
    let dp = vec2f(p.x, p.z) - vec2f(poolCenter.x, poolCenter.z);

    let stickDir = safeNormalize2(vec2f(stickB.x - stickA.x, stickB.z - stickA.z));
    let stickPerp = vec2f(-stickDir.y, stickDir.x);
    let ep = vec2f(dot(dp, stickDir), dot(dp, stickPerp));

    let angP = safeAtan(ep.y, ep.x);
    let wobble = 0.05 * sin(angP * 3.0 + 0.8)
        + 0.03 * cos(angP * 5.0 - 0.5);
    let rx = 0.52 + 0.26 * grow + wobble;
    let rz = 0.26 + 0.16 * grow + wobble * 0.6;
    let ellip = length(ep / vec2f(rx, rz)) - 1.0;
    let dPuddle2D = ellip * min(rx, rz);

    let meniscusLift = 0.032 * exp(-max(dCrystal, 0.0) * 14.0);
    let puddleHeight = (0.011 + meniscusLift) * smoothstep(0.08, -0.06, dPuddle2D);
    var dBenchSyrup = max(p.y - puddleHeight, dPuddle2D * 0.85);

    let dFillet = smin(dCrystal + 0.018, p.y - 0.008, 0.045);
    dBenchSyrup = min(dBenchSyrup, max(dFillet, dPuddle2D - 0.06));

    let collarA = mix(stickA, stickB, vec3f(0.27));
    let collarB = mix(stickA, stickB, vec3f(0.37));
    let dCollar = sdCapsule(p, collarA, collarB, 0.059 + 0.008 * grow);

    return min(dBenchSyrup, dCollar);
}

fn map(p: vec3f) -> f32 {
    let grow = getGrow();
    let se = getStickEndpoints(grow);
    let stickA = se.a;
    let stickB = se.b;

    let dBench = p.y;
    let dStick = sdWoodenStick(p, stickA, stickB);
    var dCrystal = sdCrystalCluster(p, stickA, stickB, grow);
    dCrystal = max(dCrystal, -p.y - 0.002);
    let dSyrup = sdSyrupMeniscus(p, stickA, stickB, grow, dCrystal);

    return min(min(dBench, dStick), min(dCrystal, dSyrup));
}

fn classifyMaterial(p: vec3f) -> i32 {
    let grow = getGrow();
    let se = getStickEndpoints(grow);
    let stickA = se.a;
    let stickB = se.b;

    let dBench = p.y;
    let dStick = sdWoodenStick(p, stickA, stickB);
    let dCrystal = max(sdCrystalCluster(p, stickA, stickB, grow), -p.y - 0.002);
    let dSyrup = sdSyrupMeniscus(p, stickA, stickB, grow, dCrystal);

    var dMin = dBench;
    var mat = MAT_BENCH;
    if (dStick < dMin) {
        dMin = dStick;
        mat = MAT_WOOD;
    }
    if (dSyrup < dMin) {
        dMin = dSyrup;
        mat = MAT_SYRUP;
    }
    if (dCrystal <= dMin + 0.0015) {
        mat = MAT_CRYSTAL;
    }
    return mat;
}

fn mapCrystalOnly(p: vec3f) -> f32 {
    let grow = getGrow();
    let se = getStickEndpoints(grow);
    return max(sdCrystalCluster(p, se.a, se.b, grow), -p.y - 0.002);
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0006;
    let k = vec2f(1.0, -1.0);
    return safeNormalize(
        vec3f(k.x, k.y, k.y) * map(p + vec3f(k.x, k.y, k.y) * e) +
        vec3f(k.y, k.y, k.x) * map(p + vec3f(k.y, k.y, k.x) * e) +
        vec3f(k.y, k.x, k.y) * map(p + vec3f(k.y, k.x, k.y) * e) +
        vec3f(k.x, k.x, k.x) * map(p + vec3f(k.x, k.x, k.x) * e)
    );
}

fn calcCrystalNormal(p: vec3f) -> vec3f {
    let e = 0.0006;
    let k = vec2f(1.0, -1.0);
    return safeNormalize(
        vec3f(k.x, k.y, k.y) * mapCrystalOnly(p + vec3f(k.x, k.y, k.y) * e) +
        vec3f(k.y, k.y, k.x) * mapCrystalOnly(p + vec3f(k.y, k.y, k.x) * e) +
        vec3f(k.y, k.x, k.y) * mapCrystalOnly(p + vec3f(k.y, k.x, k.y) * e) +
        vec3f(k.x, k.x, k.x) * mapCrystalOnly(p + vec3f(k.x, k.x, k.x) * e)
    );
}

fn getLightRig() -> LightRig {
    var r: LightRig;
    if (u.light_mode == 1) {
        r.keyDir = safeNormalize(vec3f(0.55, 0.72, 0.42));
        r.keyCol = vec3f(1.0) * 2.55;
        r.fillDir = safeNormalize(vec3f(-0.72, 0.48, 0.50));
        r.fillCol = vec3f(0.96) * 0.85;
        r.rimDir = safeNormalize(vec3f(-0.35, 0.52, -0.78));
        r.rimCol = vec3f(1.0) * 1.45;
        r.saturation = 0.0;
        r.envGain = 0.95;
    } else if (u.light_mode == 2) {
        r.keyDir = safeNormalize(vec3f(0.88, 0.24, 0.41));
        r.keyCol = vec3f(1.0, 0.90, 0.76) * 3.25;
        r.fillDir = safeNormalize(vec3f(-0.65, 0.55, 0.52));
        r.fillCol = vec3f(0.70, 0.80, 0.95) * 0.52;
        r.rimDir = safeNormalize(vec3f(-0.78, 0.28, -0.56));
        r.rimCol = vec3f(1.0, 0.84, 0.62) * 1.85;
        r.saturation = 1.0;
        r.envGain = 0.78;
    } else if (u.light_mode == 3) {
        r.keyDir = safeNormalize(vec3f(0.18, 0.42, -0.89));
        r.keyCol = vec3f(1.0, 0.88, 0.70) * 3.50;
        r.fillDir = safeNormalize(vec3f(0.65, 0.55, 0.52));
        r.fillCol = vec3f(0.80, 0.87, 0.98) * 0.68;
        r.rimDir = safeNormalize(vec3f(-0.55, 0.62, -0.56));
        r.rimCol = vec3f(1.0, 0.92, 0.78) * 2.20;
        r.saturation = 1.0;
        r.envGain = 0.85;
    } else {
        r.keyDir = safeNormalize(vec3f(0.54, 0.70, 0.46));
        r.keyCol = vec3f(1.0, 0.95, 0.88) * 2.75;
        r.fillDir = safeNormalize(vec3f(-0.76, 0.44, 0.48));
        r.fillCol = vec3f(0.78, 0.86, 0.98) * 0.82;
        r.rimDir = safeNormalize(vec3f(-0.28, 0.48, -0.83));
        r.rimCol = vec3f(1.0, 0.89, 0.72) * 1.95;
        r.saturation = 1.0;
        r.envGain = 1.0;
    }
    return r;
}

fn applyDesat(c: vec3f, sat: f32) -> vec3f {
    let l = dot(c, vec3f(0.2126, 0.7152, 0.0722));
    return mix(vec3f(l), c, sat);
}

fn sampleStudioEnv(rd: vec3f, rig: LightRig) -> vec3f {
    let y = clamp(rd.y, -1.0, 1.0);

    let lowCol = vec3f(0.16, 0.15, 0.145);
    let midCol = vec3f(0.32, 0.31, 0.30);
    let topCol = vec3f(0.20, 0.21, 0.23);
    var env: vec3f;
    if (y > 0.0) {
        env = mix(midCol, topCol, pow(max(y, 0.0), 0.65));
    } else {
        env = mix(midCol, lowCol, pow(max(-y, 0.0), 0.55));
    }

    let sb1Dir = rig.keyDir;
    let sb1U = safeNormalize(cross(sb1Dir, vec3f(0.0, 1.0, 0.0)));
    let sb1V = safeNormalize(cross(sb1U, sb1Dir));
    let d1 = dot(rd, sb1Dir);
    if (d1 > 0.2) {
        let uv1 = vec2f(dot(rd, sb1U), dot(rd, sb1V)) / max(d1, 0.2);
        let box1 = smoothstep(vec2f(0.46, 0.32), vec2f(0.32, 0.20), abs(uv1));
        let softbox1 = box1.x * box1.y;
        env += rig.keyCol * softbox1 * 1.45;
    }

    let sb2Dir = rig.fillDir;
    let sb2U = safeNormalize(cross(sb2Dir, vec3f(0.0, 1.0, 0.0)));
    let sb2V = safeNormalize(cross(sb2U, sb2Dir));
    let d2 = dot(rd, sb2Dir);
    if (d2 > 0.2) {
        let uv2 = vec2f(dot(rd, sb2U), dot(rd, sb2V)) / max(d2, 0.2);
        let box2 = smoothstep(vec2f(0.28, 0.52), vec2f(0.16, 0.36), abs(uv2));
        let softbox2 = box2.x * box2.y;
        env += rig.fillCol * softbox2 * 1.25;
    }

    let sb3Dir = rig.rimDir;
    let sb3U = safeNormalize(cross(sb3Dir, vec3f(0.0, 1.0, 0.0)));
    let sb3V = safeNormalize(cross(sb3U, sb3Dir));
    let d3 = dot(rd, sb3Dir);
    if (d3 > 0.2) {
        let uv3 = vec2f(dot(rd, sb3U), dot(rd, sb3V)) / max(d3, 0.2);
        let box3 = smoothstep(vec2f(0.55, 0.22), vec2f(0.36, 0.12), abs(uv3));
        let softbox3 = box3.x * box3.y;
        env += rig.rimCol * softbox3 * 1.65;
    }

    let negFlagL = smoothstep(0.68, 0.90, dot(rd, safeNormalize(vec3f(-0.92, 0.10, -0.35))));
    let negFlagR = smoothstep(0.72, 0.92, dot(rd, safeNormalize(vec3f(0.92, 0.08, -0.38))));
    env *= (1.0 - 0.72 * max(negFlagL, negFlagR));

    env *= rig.envGain;
    return applyDesat(env, rig.saturation);
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, mint: f32, maxt: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = mint;
    var ph = 1e10;
    for (var i: i32 = 0; i < 42; i++) {
        let h = map(ro + rd * t);
        if (h < 0.0005) {
            return 0.0;
        }
        let y = (h * h) / max(2.0 * ph, 1e-6);
        let d = sqrt(max(h * h - y * y, 0.0));
        res = min(res, k * d / max(0.0001, t - y));
        ph = h;
        t += clamp(h, 0.015, 0.22);
        if (t > maxt || res < 0.005) {
            break;
        }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcOpaqueShadow(ro: vec3f, rd: vec3f, mint: f32, maxt: f32, k: f32) -> f32 {
    let grow = getGrow();
    let se = getStickEndpoints(grow);
    let stickA = se.a;
    let stickB = se.b;

    var res = 1.0;
    var t = mint;
    for (var i: i32 = 0; i < 24; i++) {
        let h = sdWoodenStick(ro + rd * t, stickA, stickB);
        if (h < 0.0005) {
            return 0.0;
        }
        res = min(res, k * h / max(t, 0.001));
        t += clamp(h, 0.02, 0.25);
        if (t > maxt) {
            break;
        }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i++) {
        let h = 0.018 + 0.075 * f32(i);
        let d = map(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.4 * occ, 0.08, 1.0);
}

fn calcBenchCaustics(p: vec3f, L: vec3f, lightCol: vec3f, grow: f32) -> vec3f {
    let se = getStickEndpoints(grow);
    let stickA = se.a;
    let stickB = se.b;

    let cA = mix(stickA, stickB, vec3f(0.30));
    let cB = mix(stickA, stickB, vec3f(1.00));

    let tMin = 0.04;
    let tMax = 1.85;
    var t = tMin;
    var insidePath = 0.0;
    var minD = 1e5;
    var bestPos = p;
    var hitCrystal = false;

    for (var i: i32 = 0; i < 26; i++) {
        let q = p + L * t;
        let dCap = sdCapsule(q, cA, cB, 0.24 + 0.35 * grow);
        if (dCap > 0.35 && t > 0.6) {
            break;
        }
        let dc = mapCrystalOnly(q);
        if (dc < minD) {
            minD = dc;
            bestPos = q;
        }
        if (dc < 0.0) {
            hitCrystal = true;
            insidePath += 0.065;
            t += 0.065;
        } else {
            t += clamp(dc, 0.025, 0.16);
        }
        if (t > tMax) {
            break;
        }
    }

    if (!hitCrystal && minD > 0.06) {
        return vec3f(0.0);
    }

    let nC = calcCrystalNormal(bestPos);
    let refr = refractGL(-L, nC, 1.0 / IOR_SUCROSE);
    let focus = pow(max(dot(safeNormalize(refr), vec3f(0.0, -1.0, 0.0)), 0.0), 3.0);

    let projUV = vec2f(bestPos.x, bestPos.z) * 7.5 + vec2f(nC.x, nC.z) * 2.6;
    let n1 = noise2(projUV);
    let n2 = noise2(projUV * 1.85 + vec2f(nC.x * 3.1, -nC.z * 3.1));
    let ridge1 = 1.0 - abs(n1 * 2.0 - 1.0);
    let ridge2 = 1.0 - abs(n2 * 2.0 - 1.0);
    let filament = pow(max(ridge1 * ridge2, 0.0), 2.4) * 2.4;

    let edgeMask = smoothstep(0.06, -0.02, minD);
    let thick = clamp(insidePath, 0.05, 0.65);

    let beer = exp(-vec3f(0.22, 0.58, 1.48) * thick * 2.1);

    let disp = 0.14 * filament;
    let causticTint = beer * vec3f(1.0 + disp, 1.0, max(1.0 - disp * 0.8, 0.2));

    let stickVis = calcOpaqueShadow(p + vec3f(0.0, 0.004, 0.0), L, 0.03, 1.8, 14.0);

    let intensity = edgeMask * (0.32 + 1.15 * focus + 0.95 * filament) * stickVis;
    return lightCol * causticTint * intensity * 0.58;
}

fn D_GGX(NoH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-6);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) * 0.125;
    let gv = NoV / max(NoV * (1.0 - k) + k, 1e-5);
    let gl = NoL / max(NoL * (1.0 - k) + k, 1e-5);
    return gv * gl;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    let x = clamp(1.0 - cosTheta, 0.0, 1.0);
    let x2 = x * x;
    return F0 + (vec3f(1.0) - F0) * (x2 * x2 * x);
}

fn evalDirectLight(N: vec3f, V: vec3f, L: vec3f, Lcol: vec3f, albedo: vec3f, rough: f32, F0: vec3f) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) {
        return vec3f(0.0);
    }
    let NoV = max(dot(N, V), 1e-4);
    let H = safeNormalize(L + V);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let D = D_GGX(NoH, rough);
    let G = G_Smith(NoV, NoL, rough);
    let F = F_Schlick(VoH, F0);

    let spec = (D * G * F) / max(4.0 * NoV * NoL, 1e-4);
    let kD = (vec3f(1.0) - F);
    let diff = kD * albedo / PI;
    return (diff + spec) * Lcol * NoL;
}

fn shadeWood(p: vec3f, N: vec3f, V: vec3f, rig: LightRig, grow: f32, submerged: bool) -> vec3f {
    let se = getStickEndpoints(grow);
    let stickA = se.a;
    let stickB = se.b;
    let sl = toStickLocal(p, stickA, stickB);
    let lp = sl.lp;
    let stickLen = sl.len;
    let tAlong = clamp(lp.x / max(stickLen, 1e-5), 0.0, 1.0);

    let ang = safeAtan(lp.z, lp.y);
    let ring = sin(length(vec2f(lp.y, lp.z)) * 185.0 + noise2(vec2f(lp.x * 6.5, ang * 2.0)) * 5.0);
    let fiber = fbm2(vec2f(lp.x * 24.0, ang * 6.0));
    let grain = mix(ring * 0.5 + 0.5, fiber, 0.65);

    let paleWood = mix(vec3f(0.76, 0.64, 0.48), vec3f(0.60, 0.46, 0.31), grain * 0.65);

    let wetMask = select(smoothstep(0.21, 0.35, tAlong), 1.0, submerged);
    var albedo = mix(paleWood, paleWood * vec3f(0.62, 0.54, 0.44), wetMask * 0.78);
    albedo = applyDesat(albedo, rig.saturation);

    let rough = mix(0.56, 0.14, wetMask);
    let F0 = mix(vec3f(0.035), vec3f(0.045), wetMask);

    let shKey = select(calcSoftShadow(p + N * 0.003, rig.keyDir, 0.015, 2.2, 10.0), 0.65, submerged);
    let ao = select(calcAO(p, N), 0.55, submerged);

    var col = vec3f(0.0);
    col += evalDirectLight(N, V, rig.keyDir, rig.keyCol, albedo, rough, F0) * shKey;
    col += evalDirectLight(N, V, rig.fillDir, rig.fillCol, albedo, rough, F0) * (0.4 + 0.6 * ao);
    col += evalDirectLight(N, V, rig.rimDir, rig.rimCol, albedo, rough, F0) * (0.5 + 0.5 * ao);

    let envDiff = sampleStudioEnv(N, rig) * 0.42;
    let envSpec = sampleStudioEnv(reflect(-V, N), rig);
    let Fenv = F_Schlick(max(dot(N, V), 0.0), F0);
    col += (albedo * envDiff + envSpec * Fenv * mix(0.25, 0.95, wetMask)) * ao;

    return col;
}

fn shadeBench(p: vec3f, N: vec3f, V: vec3f, rig: LightRig, grow: f32) -> vec3f {
    let micro = fbm2(vec2f(p.x, p.z) * 6.5);
    let fine = noise2(vec2f(p.x, p.z) * 38.0);
    var baseCol = mix(vec3f(0.58, 0.56, 0.53), vec3f(0.65, 0.63, 0.60), micro * 0.6 + fine * 0.4);

    let rDist = length(vec2f(p.x, p.z));
    baseCol *= mix(1.0, 0.64, smoothstep(1.2, 5.5, rDist));
    baseCol = applyDesat(baseCol, rig.saturation);

    let shKey = calcSoftShadow(p + N * 0.003, rig.keyDir, 0.015, 3.2, 7.5);
    let shOpaque = calcOpaqueShadow(p + N * 0.003, rig.keyDir, 0.02, 3.0, 10.0);
    let softShadow = mix(shKey, shOpaque, 0.34);

    var ao = calcAO(p, N);

    let se = getStickEndpoints(grow);
    let dStickProj = sdCapsule(vec3f(p.x, 0.06, p.z), se.a, se.b, 0.05);
    let contactAO = smoothstep(0.0, 0.22, dStickProj);
    ao *= mix(0.52, 1.0, contactAO);

    let rough = 0.68 - 0.10 * fine;
    let F0 = vec3f(0.032);

    var col = vec3f(0.0);
    col += evalDirectLight(N, V, rig.keyDir, rig.keyCol, baseCol, rough, F0) * softShadow;
    col += evalDirectLight(N, V, rig.fillDir, rig.fillCol, baseCol, rough, F0) * (0.45 + 0.55 * ao);
    col += evalDirectLight(N, V, rig.rimDir, rig.rimCol, baseCol, rough, F0) * (0.35 + 0.65 * ao);

    var caustics = calcBenchCaustics(p, rig.keyDir, rig.keyCol, grow);
    if (u.light_mode == 3) {
        caustics += calcBenchCaustics(p, rig.rimDir, rig.rimCol, grow) * 0.55;
    }
    col += applyDesat(caustics, rig.saturation) * baseCol * 1.45;

    let envDiff = sampleStudioEnv(N, rig) * 0.36;
    let envSpec = sampleStudioEnv(reflect(-V, N), rig) * 0.16;
    col += (baseCol * envDiff + envSpec * F_Schlick(max(dot(N, V), 0.0), F0)) * ao;

    return col;
}

fn shadeSyrup(p: vec3f, N: vec3f, V: vec3f, rig: LightRig, grow: f32) -> vec3f {
    let F0_s = 0.0375;
    let F0 = vec3f(F0_s);
    let NoV = max(dot(N, V), 0.0);
    let F = F_Schlick(NoV, F0);

    let se = getStickEndpoints(grow);
    let dStick = sdWoodenStick(p, se.a, se.b);

    var underCol: vec3f;
    var syrupThick: f32;
    if (dStick < 0.035 && p.y > 0.04) {
        underCol = shadeWood(p, N, V, rig, grow, true);
        syrupThick = 0.12;
    } else {
        underCol = shadeBench(vec3f(p.x, 0.0, p.z), vec3f(0.0, 1.0, 0.0), V, rig, grow);
        syrupThick = 0.18 + p.y * 5.0;
        underCol *= 0.72;
    }

    var beer = exp(-vec3f(0.28, 0.68, 1.62) * syrupThick);
    beer = applyDesat(beer, rig.saturation);

    let R = reflect(-V, N);
    let envRefl = sampleStudioEnv(R, rig);

    var spec = vec3f(0.0);
    spec += evalDirectLight(N, V, rig.keyDir, rig.keyCol, vec3f(0.0), 0.045, F0);
    spec += evalDirectLight(N, V, rig.fillDir, rig.fillCol, vec3f(0.0), 0.065, F0);
    spec += evalDirectLight(N, V, rig.rimDir, rig.rimCol, vec3f(0.0), 0.045, F0);

    return underCol * beer * (vec3f(1.0) - F) + envRefl * F * 1.15 + spec * 1.25;
}

fn shadeCrystal(p: vec3f, N: vec3f, V: vec3f, rig: LightRig, grow: f32) -> vec3f {
    let se = getStickEndpoints(grow);
    let stickA = se.a;
    let stickB = se.b;

    let sl = toStickLocal(p, stickA, stickB);
    let lp = sl.lp;
    let stria = sin(dot(lp, vec3f(52.0, 38.0, 44.0)) + noise3(lp * 18.0) * 1.6) * 0.012;
    let Ns = safeNormalize(N + vec3f(stria, -stria * 0.5, stria * 0.7));

    let NoV = max(dot(Ns, V), 0.0);
    let F0_c = 0.0452;
    let F0 = vec3f(F0_c);
    let F = F_Schlick(NoV, F0);

    let R_ext = reflect(-V, Ns);
    var envRefl = sampleStudioEnv(R_ext, rig);

    if (R_ext.y < 0.0) {
        let tBench = -p.y / min(R_ext.y, -0.02);
        if (tBench > 0.0 && tBench < 4.0) {
            let bp = p + R_ext * tBench;
            let bCol = mix(vec3f(0.42, 0.40, 0.38), vec3f(0.24, 0.23, 0.22), smoothstep(0.2, 3.0, length(vec2f(bp.x, bp.z))));
            envRefl = mix(envRefl, applyDesat(bCol, rig.saturation), 0.55);
        }
    }

    var specDirect = vec3f(0.0);
    specDirect += evalDirectLight(Ns, V, rig.keyDir, rig.keyCol, vec3f(0.0), 0.032, F0) * 1.35;
    specDirect += evalDirectLight(Ns, V, rig.fillDir, rig.fillCol, vec3f(0.0), 0.048, F0) * 1.15;
    specDirect += evalDirectLight(Ns, V, rig.rimDir, rig.rimCol, vec3f(0.0), 0.028, F0) * 1.45;

    var rdIn = refractGL(-V, Ns, 1.0 / IOR_SUCROSE);
    if (length(rdIn) < 0.01) {
        rdIn = reflect(-V, Ns);
    } else {
        rdIn = safeNormalize(rdIn);
    }

    var pos = p - Ns * 0.008;
    var opticalDist = 0.0;
    var hitStickInside = false;
    var exited = false;
    var exitPos = pos;
    var exitN = -Ns;

    for (var i: i32 = 0; i < 20; i++) {
        let dStick = sdWoodenStick(pos, stickA, stickB);
        if (dStick < 0.003) {
            hitStickInside = true;
            break;
        }
        let dC = mapCrystalOnly(pos);
        if (dC > 0.002 && i > 1) {
            exited = true;
            exitPos = pos;
            exitN = calcCrystalNormal(pos);
            break;
        }
        let stepLen = clamp(min(abs(dC), dStick), 0.014, 0.085);
        pos += rdIn * stepLen;
        opticalDist += stepLen;
        if (opticalDist > 0.85) {
            break;
        }
    }

    let sigmaA = vec3f(0.22, 0.62, 1.58) * 1.85;
    var transmittance = exp(-sigmaA * max(opticalDist, 0.03));
    transmittance = applyDesat(transmittance, rig.saturation);

    var internalCol = vec3f(0.0);

    if (hitStickInside) {
        let hh = clamp(dot(pos - stickA, stickB - stickA) / max(dot(stickB - stickA, stickB - stickA), 1e-5), 0.0, 1.0);
        let stickN = safeNormalize(pos - mix(stickA, stickB, vec3f(hh)));
        internalCol = shadeWood(pos, stickN, -rdIn, rig, grow, true) * 1.15;
    } else {
        let nOut = select(-exitN, exitN, dot(rdIn, exitN) > 0.0);
        let refrOutRaw = refractGL(rdIn, -nOut, IOR_SUCROSE);
        let cosExit = clamp(dot(-rdIn, -nOut), 0.0, 1.0);
        let F_exit = F_Schlick(cosExit, F0);

        if (length(refrOutRaw) < 0.01) {
            let tirDir = reflect(rdIn, -nOut);
            let tirEnv = sampleStudioEnv(tirDir, rig);
            let tirBeer = exp(-sigmaA * 0.22);
            internalCol = tirEnv * applyDesat(tirBeer, rig.saturation) * 1.55;
        } else {
            let refrOut = safeNormalize(refrOutRaw);
            let rDir = safeNormalize(refrOut + nOut * 0.016);
            let bDir = safeNormalize(refrOut - nOut * 0.016);

            let envR = sampleStudioEnv(rDir, rig);
            let envG = sampleStudioEnv(refrOut, rig);
            let envB = sampleStudioEnv(bDir, rig);
            var refrEnv = vec3f(envR.r, envG.g, envB.b);

            if (refrOut.y < -0.02 && exitPos.y > 0.005) {
                let tB = -exitPos.y / refrOut.y;
                if (tB > 0.0 && tB < 3.5) {
                    let bp = exitPos + refrOut * tB;
                    let benchRefr = shadeBench(bp, vec3f(0.0, 1.0, 0.0), -refrOut, rig, grow);
                    refrEnv = mix(refrEnv, benchRefr, 0.85);
                }
            }

            refrEnv = applyDesat(refrEnv, rig.saturation);

            let tirDir = reflect(rdIn, -nOut);
            let innerRefl = sampleStudioEnv(tirDir, rig) * 1.25;
            internalCol = mix(refrEnv, innerRefl, clamp(F_exit.r * 1.35, 0.0, 0.88));
        }

        let backKey = pow(max(dot(-V, -rig.keyDir), 0.0), 3.0);
        let backRim = pow(max(dot(-V, -rig.rimDir), 0.0), 2.5);
        let sssTint = applyDesat(vec3f(1.0, 0.78, 0.42), rig.saturation);
        let sssBoost = select(0.24, 0.58, u.light_mode == 3);
        internalCol += (rig.keyCol * backKey + rig.rimCol * backRim) * sssTint * sssBoost * exp(-opticalDist * 1.1);
    }

    let distToStick = sdWoodenStick(p, stickA, stickB);
    let veil = exp(-max(distToStick, 0.0) * 11.0) * (0.28 + 0.22 * noise3(p * 28.0));
    let veilCol = applyDesat(vec3f(0.95, 0.88, 0.76), rig.saturation) * (0.35 + 0.65 * max(dot(Ns, rig.keyDir), 0.0));
    internalCol = mix(internalCol, veilCol, clamp(veil * 0.45, 0.0, 0.45));

    var col = internalCol * transmittance * (vec3f(1.0) - F) + envRefl * F * 1.15 + specDirect;

    let ridge = length(Ns - calcCrystalNormal(p + Ns * 0.004));
    let edgeGlint = smoothstep(0.08, 0.42, ridge) * (0.35 + 0.65 * max(dot(Ns, rig.keyDir), 0.0));
    col += applyDesat(rig.keyCol + rig.rimCol * 0.6, rig.saturation) * edgeGlint * 0.14;

    return col;
}

fn acesFilm(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + vec3f(e), vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

fn getCamera() -> Camera {
    let grow = getGrow();
    let idleOrbit = sin(u.time * 0.22) * 0.04;

    if (u.cam_mode == 1) {
        let ta = vec3f(0.22, 0.14 + 0.16 * grow, -0.02);
        var offset = vec3f(0.18, 0.42, 1.08);
        offset = rot2xz(offset, idleOrbit * 0.7);
        return Camera(ta + offset, ta, 1.85);
    } else {
        let ta = vec3f(-0.06, 0.15 + 0.10 * grow, 0.02);
        var offset = vec3f(0.32, 0.96, 2.48);
        offset = rot2xz(offset, idleOrbit);
        return Camera(ta + offset, ta, 1.65);
    }
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);

    let cam = getCamera();
    let ro = cam.ro;
    let ta = cam.ta;
    let fov = cam.fov;

    let cw = safeNormalize(ta - ro);
    let cu = safeNormalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = safeNormalize(cross(cu, cw));
    let rd = safeNormalize(uv.x * cu + uv.y * cv + fov * cw);

    let rig = getLightRig();
    let grow = getGrow();

    var t = 0.0;
    let tMax = 14.0;
    var hit = false;
    for (var i: i32 = 0; i < 110; i++) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.00055 * (1.0 + t * 0.35)) {
            hit = true;
            break;
        }
        t += d * 0.92;
        if (t > tMax) {
            break;
        }
    }

    var col: vec3f;
    if (hit) {
        let p = ro + rd * t;
        let N = calcNormal(p);
        let V = -rd;
        let mat = classifyMaterial(p);

        if (mat == MAT_BENCH) {
            col = shadeBench(p, N, V, rig, grow);
        } else if (mat == MAT_WOOD) {
            col = shadeWood(p, N, V, rig, grow, false);
        } else if (mat == MAT_SYRUP) {
            col = shadeSyrup(p, N, V, rig, grow);
        } else {
            col = shadeCrystal(p, N, V, rig, grow);
        }

        let fog = 1.0 - exp(-0.012 * t * t);
        let bgCol = sampleStudioEnv(rd, rig);
        col = mix(col, bgCol, clamp(fog, 0.0, 0.85));
    } else {
        col = sampleStudioEnv(rd, rig);
    }

    let vig = 1.0 - 0.14 * dot(uv, uv);
    col *= clamp(vig, 0.80, 1.0);

    col *= 0.92;
    col = acesFilm(max(col, vec3f(0.0)));
    col = mix(vec3f(0.018), vec3f(0.965), col);

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
