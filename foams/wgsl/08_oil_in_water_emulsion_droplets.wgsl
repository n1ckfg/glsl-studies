// Oil-in-water emulsion droplets
// Ported from foams/lib/08_oil_in_water_emulsion_droplets.glsl.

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
const R_OUT: f32 = 0.62;
const WALL_T: f32 = 0.042;
const R_IN: f32 = R_OUT - WALL_T;
const BASE_H: f32 = 0.088;
const H_BEAKER: f32 = 1.66;
const Y_LIQ_TOP: f32 = 1.38;
const IOR_GLASS: f32 = 1.474;
const IOR_WATER: f32 = 1.333;
const IOR_OIL: f32 = 1.470;
const NUM_DROPLETS: i32 = 44;

fn hash11(p0: f32) -> f32 {
    var p = fract(p0 * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash31(p: f32) -> vec3f {
    var p3 = fract(vec3f(p) * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.xxy + p3.yzz) * p3.zyx);
}

fn hash21(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.xyx) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn vnoise(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let e = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i + vec2f(0.0, 0.0)), hash21(i + vec2f(1.0, 0.0)), e.x),
        mix(hash21(i + vec2f(0.0, 1.0)), hash21(i + vec2f(1.0, 1.0)), e.x),
        e.y,
    );
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn fresnelSchlick(cosTheta: f32, f0: f32) -> f32 {
    let m = clamp(1.0 - cosTheta, 0.0, 1.0);
    let m2 = m * m;
    return f0 + (1.0 - f0) * (m2 * m2 * m);
}

fn refractDir(I: vec3f, N: vec3f, eta: f32) -> vec3f {
    let cosi = dot(N, I);
    let k = 1.0 - eta * eta * (1.0 - cosi * cosi);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * I - (eta * cosi + sqrt(k)) * N;
}

fn getKeyDir() -> vec3f {
    if (u.light_mode == 2) { return normalize(vec3f(-0.91, 0.21, 0.36)); }
    if (u.light_mode == 3) { return normalize(vec3f(-0.22, 0.42, -0.88)); }
    if (u.light_mode == 1) { return normalize(vec3f(-0.68, 0.62, 0.39)); }
    return normalize(vec3f(-0.72, 0.56, 0.41));
}

fn getKeyColor() -> vec3f {
    if (u.light_mode == 1) { return vec3f(1.00, 1.00, 1.00); }
    if (u.light_mode == 2) { return vec3f(1.06, 0.98, 0.89); }
    if (u.light_mode == 3) { return vec3f(1.04, 1.01, 0.96); }
    return vec3f(1.04, 0.99, 0.93);
}

fn getStudioEnv(rd: vec3f) -> vec3f {
    let y = rd.y;
    var col: vec3f;

    if (u.light_mode == 1) {
        col = mix(vec3f(0.10), vec3f(0.56), smoothstep(-0.15, 0.85, y));
    } else if (u.light_mode == 2) {
        col = mix(vec3f(0.05, 0.055, 0.065), vec3f(0.30, 0.32, 0.36), smoothstep(-0.2, 0.85, y));
    } else if (u.light_mode == 3) {
        col = mix(vec3f(0.06, 0.065, 0.075), vec3f(0.34, 0.37, 0.41), smoothstep(-0.2, 0.85, y));
    } else {
        col = mix(vec3f(0.08, 0.085, 0.095), vec3f(0.50, 0.53, 0.58), smoothstep(-0.18, 0.85, y));
    }

    let topScrim = smoothstep(0.62, 0.92, y) * smoothstep(0.88, 0.25, length(rd.xz));
    let scrimTint = select(vec3f(0.97, 0.98, 1.02), vec3f(1.0), u.light_mode == 1);
    col = col + scrimTint * topScrim * select(0.95, 0.55, u.light_mode == 2);

    let keyDir = getKeyDir();
    let keyBox = smoothstep(0.76, 0.96, dot(rd, keyDir));
    var keyStrength = 2.1;
    if (u.light_mode == 2) { keyStrength = 2.8; } else if (u.light_mode == 3) { keyStrength = 1.4; }
    col = col + getKeyColor() * keyBox * keyStrength;

    let rightStrip = smoothstep(0.86, 0.97, dot(normalize(vec3f(rd.x, 0.0, rd.z)), normalize(vec3f(0.92, 0.0, -0.39))))
                   * smoothstep(-0.08, 0.18, y) * smoothstep(0.82, 0.52, y);
    let rimTint = select(vec3f(0.94, 0.97, 1.03), vec3f(1.0), u.light_mode == 1);
    col = col + rimTint * rightStrip * select(1.95, 1.55, u.light_mode == 2);

    let leftStrip = smoothstep(0.88, 0.98, dot(normalize(vec3f(rd.x, 0.0, rd.z)), normalize(vec3f(-0.88, 0.0, 0.47))))
                  * smoothstep(-0.05, 0.22, y) * smoothstep(0.78, 0.45, y);
    col = col + getKeyColor() * leftStrip * select(1.15, 2.2, u.light_mode == 2);

    if (u.light_mode == 3) {
        let backPanel = smoothstep(0.58, 0.92, dot(rd, normalize(vec3f(0.0, 0.16, -1.0))));
        let backCore = smoothstep(0.82, 0.98, dot(rd, normalize(vec3f(0.0, 0.14, -1.0))));
        col = col + vec3f(1.05, 1.02, 0.96) * (backPanel * 1.85 + backCore * 1.15);
    }

    let negFlagL = smoothstep(0.88, 0.96, dot(normalize(vec3f(rd.x, 0.0, rd.z)), normalize(vec3f(-0.98, 0.0, -0.18))))
                 * smoothstep(-0.25, 0.05, y) * smoothstep(0.68, 0.38, y);
    let negFlagR = smoothstep(0.88, 0.96, dot(normalize(vec3f(rd.x, 0.0, rd.z)), normalize(vec3f(0.97, 0.0, 0.24))))
                 * smoothstep(-0.25, 0.05, y) * smoothstep(0.68, 0.38, y);
    let negMask = clamp(negFlagL + negFlagR, 0.0, 1.0);
    col = mix(col, col * 0.05 + vec3f(0.008), negMask * 0.92);

    if (y < 0.0) {
        let floorCol = select(vec3f(0.09, 0.095, 0.105), vec3f(0.10), u.light_mode == 1);
        col = mix(col, floorCol, smoothstep(0.0, -0.25, y));
    }

    return col;
}

fn sdCappedCylinder(p: vec3f, r: f32, h: f32) -> f32 {
    let d = abs(vec2f(length(p.xz), p.y)) - vec2f(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn mapHero(p: vec3f) -> f32 {
    let halfH = H_BEAKER * 0.5;
    let bevel = 0.022;
    let q = p - vec3f(0.0, halfH, 0.0);
    let dOuter = sdCappedCylinder(q, R_OUT - bevel, halfH - bevel) - bevel;

    let rXZ = length(p.xz);
    let rimP = vec2f(rXZ - (R_OUT + 0.012), p.y - (H_BEAKER - 0.014));
    let dRim = length(rimP) - 0.026;

    let dBody = smin(dOuter, dRim, 0.018);

    let cavityTopY = Y_LIQ_TOP;
    let cavityHalfH = (H_BEAKER - cavityTopY + 0.18) * 0.5;
    let cq = p - vec3f(0.0, cavityTopY + cavityHalfH, 0.0);
    let dCavity = sdCappedCylinder(cq, R_IN, cavityHalfH);

    let meniscusLift = 0.024 * pow(clamp(rXZ / R_IN, 0.0, 1.0), 4.0);
    let dOpenTop = max(dCavity, -(p.y - (Y_LIQ_TOP + meniscusLift)));

    return max(dBody, -dOpenTop);
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0008;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * e) +
        k.yyx * mapHero(p + k.yyx * e) +
        k.yxy * mapHero(p + k.yxy * e) +
        k.xxx * mapHero(p + k.xxx * e),
    );
}

fn calcSoftShadow(ro: vec3f, rd: vec3f) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + rd * t);
        res = min(res, 10.0 * h / t);
        t = t + max(h, 0.015);
        if (res < 0.002 || t > 4.6) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn getOilLayerThickness() -> f32 {
    return mix(0.036, 0.255, smoothstep(0.0, 1.0, clamp(u.open, 0.0, 1.0)));
}

fn getMeniscusHeight(r: f32) -> f32 {
    let rn = clamp(r / R_IN, 0.0, 1.0);
    return Y_LIQ_TOP + 0.024 * rn * rn * rn * rn;
}

fn getOilInterfaceY(xz: vec2f) -> f32 {
    let oilThick = getOilLayerThickness();
    let baseInt = Y_LIQ_TOP - oilThick;
    let r = length(xz);
    let ripple = (sin(xz.x * 9.5 + u.time * 0.7) * cos(xz.y * 9.0 - u.time * 0.6) * 0.007
                + sin(r * 16.0 - u.time * 0.9) * 0.004) * mix(0.6, 1.35, clamp(u.open, 0.0, 1.0));
    let edgeCurve = 0.012 * pow(clamp(r / R_IN, 0.0, 1.0), 3.0);
    return baseInt + ripple + edgeCurve;
}

fn getDroplet(idx: i32) -> vec4f {
    let fi = f32(idx);
    let h = hash31(fi * 17.31 + 3.7);
    let h2 = hash31(fi * 43.17 + 11.9);

    let rPow = pow(h.x, 1.85);
    let rad = mix(0.022, 0.094, rPow);

    let openVal = clamp(u.open, 0.0, 1.0);
    let oilThick = getOilLayerThickness();
    let yMin = BASE_H + rad + 0.025;
    let yInt = Y_LIQ_TOP - oilThick;

    let speed = 0.022 + 2.8 * rad * rad;
    let phase = fract(h.y + u.time * speed * 0.35);

    let creamedPhase = mix(phase, 1.0 - pow(1.0 - phase, 2.5), openVal * 0.85);
    let y = mix(yMin, yInt + rad * 0.45, creamedPhase);

    let maxR = max(0.04, R_IN - rad - 0.028);
    let radialFrac = sqrt(clamp(0.06 + 0.90 * h.z, 0.0, 0.98));
    let angle = fi * 2.3999632 + h2.x * 0.85 + sin(u.time * 0.32 + fi) * 0.04;
    let driftX = sin(u.time * (0.45 + h2.y * 0.4) + fi * 1.7) * 0.014;
    let driftZ = cos(u.time * (0.38 + h2.z * 0.4) + fi * 2.3) * 0.014;

    var posXZ = vec2f(cos(angle), sin(angle)) * (radialFrac * maxR) + vec2f(driftX, driftZ);
    let rNow = length(posXZ);
    if (rNow > maxR) { posXZ = posXZ * (maxR / rNow); }

    let bottomFade = smoothstep(yMin - 0.01, yMin + 0.09, y);
    let topMerge = 1.0 - smoothstep(yInt - rad * 0.45, yInt + rad * 0.42, y);
    let fineCoalesce = mix(1.0, smoothstep(0.028, 0.068, rad), openVal * 0.78);
    let grow = 1.0 + openVal * 0.18 * smoothstep(0.045, 0.085, rad);

    let finalRad = rad * grow * bottomFade * topMerge * fineCoalesce;
    return vec4f(posXZ.x, y, posXZ.y, finalRad);
}

fn intersectSphere(ro: vec3f, rd: vec3f, center: vec3f, radius: f32) -> f32 {
    let oc = ro - center;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - radius * radius;
    let disc = b * b - c;
    if (disc < 0.0) { return -1.0; }
    let s = sqrt(disc);
    let t0 = -b - s;
    if (t0 > 0.001) { return t0; }
    return -1.0;
}

fn intersectInnerCylinderExit(ro: vec3f, rd: vec3f) -> f32 {
    var tExit = 10.0;

    let a = dot(rd.xz, rd.xz);
    if (a > 1e-6) {
        let b = dot(ro.xz, rd.xz);
        let c = dot(ro.xz, ro.xz) - R_IN * R_IN;
        let disc = b * b - a * c;
        if (disc > 0.0) {
            let tSide = (-b + sqrt(disc)) / a;
            if (tSide > 0.001) { tExit = min(tExit, tSide); }
        }
    }

    if (rd.y < -1e-5) {
        let tBot = (BASE_H - ro.y) / rd.y;
        if (tBot > 0.001) { tExit = min(tExit, tBot); }
    }

    if (rd.y > 1e-5) {
        let tTop = (Y_LIQ_TOP + 0.026 - ro.y) / rd.y;
        if (tTop > 0.001) { tExit = min(tExit, tTop); }
    }

    return max(tExit, 0.001);
}

fn oilTransmittance(dist: f32) -> vec3f {
    let sigma = select(vec3f(1.15, 3.35, 13.20), vec3f(1.45, 3.10, 9.80), u.light_mode == 1);
    return exp(-sigma * dist);
}

fn waterTransmittance(dist: f32) -> vec3f {
    let sigma = select(vec3f(0.11, 0.045, 0.032), vec3f(0.05, 0.05, 0.05), u.light_mode == 1);
    return exp(-sigma * dist);
}

fn traceEmulsionVolume(ro: vec3f, rd: vec3f) -> vec3f {
    var accum = vec3f(0.0);
    var throughput = vec3f(1.0);
    let keyDir = getKeyDir();
    let keyCol = getKeyColor();

    var curRo = ro;
    var curRd = rd;

    for (var bounce: i32 = 0; bounce < 3; bounce = bounce + 1) {
        let tExit = intersectInnerCylinderExit(curRo, curRd);

        var tBest = tExit;
        var hitIdx: i32 = -1;
        var hitDrop = vec4f(0.0);

        for (var i: i32 = 0; i < NUM_DROPLETS; i = i + 1) {
            let d = getDroplet(i);
            if (d.w < 0.006) { continue; }
            let tHit = intersectSphere(curRo, curRd, d.xyz, d.w);
            if (tHit > 0.001 && tHit < tBest) {
                tBest = tHit;
                hitIdx = i;
                hitDrop = d;
            }
        }

        let segStart = curRo;
        let segEnd = curRo + curRd * tBest;
        let segLen = tBest;

        let yIntMid = getOilInterfaceY(0.5 * (segStart.xz + segEnd.xz));
        let yTopMid = getMeniscusHeight(length(0.5 * (segStart.xz + segEnd.xz)));
        let yLo = min(segStart.y, segEnd.y);
        let yHi = max(segStart.y, segEnd.y);
        var oilFrac = 0.0;
        if (yHi > yIntMid && yLo < yTopMid) {
            let overlap = min(yHi, yTopMid) - max(yLo, yIntMid);
            oilFrac = clamp(overlap / max(yHi - yLo, 0.001), 0.0, 1.0);
            if (abs(yHi - yLo) < 0.002 && segStart.y > yIntMid && segStart.y < yTopMid) {
                oilFrac = 1.0;
            }
        }

        let oilDist = segLen * oilFrac;
        let waterDist = segLen * (1.0 - oilFrac);

        if (oilDist > 0.002) {
            let oilTrans = oilTransmittance(oilDist * 2.2);
            let oilScatter = select(vec3f(1.05, 0.72, 0.14), vec3f(0.85, 0.68, 0.25), u.light_mode == 1)
                           * (1.0 - oilTrans) * (0.18 + 0.22 * max(0.0, dot(curRd, -keyDir)));
            accum = accum + throughput * oilScatter;
            throughput = throughput * oilTrans;

            if ((segStart.y - yIntMid) * (segEnd.y - yIntMid) < 0.0) {
                let tInt = clamp((yIntMid - segStart.y) / (segEnd.y - segStart.y), 0.0, 1.0);
                let pInt = mix(segStart, segEnd, tInt);
                let nInt = normalize(vec3f(
                    -cos(pInt.x * 9.5 + u.time * 0.7) * 0.06,
                    sign(segStart.y - yIntMid),
                    sin(pInt.z * 9.0 - u.time * 0.6) * 0.06,
                ));
                let fInt = fresnelSchlick(abs(dot(curRd, nInt)), 0.015);
                let rInt = reflect(curRd, nInt);
                accum = accum + throughput * getStudioEnv(rInt) * fInt * vec3f(1.05, 0.92, 0.62) * 0.85;
            }
        }

        throughput = throughput * waterTransmittance(waterDist);

        if (hitIdx < 0) {
            let pOut = segEnd;
            var nOut: vec3f;
            if (pOut.y >= Y_LIQ_TOP + 0.022) {
                nOut = vec3f(0.0, 1.0, 0.0);
            } else if (pOut.y <= BASE_H + 0.004) {
                nOut = vec3f(0.0, -1.0, 0.0);
            } else {
                nOut = normalize(vec3f(pOut.x, 0.0, pOut.z));
            }

            let menDist = abs(pOut.y - getMeniscusHeight(length(pOut.xz)));
            let menRing = exp(-menDist * 55.0) * smoothstep(R_IN * 0.72, R_IN, length(pOut.xz));
            let menCol = mix(vec3f(0.95, 0.97, 1.0), vec3f(1.12, 0.86, 0.36), 0.72);
            accum = accum + throughput * menCol * menRing * 0.55;

            let rdExit = refractDir(curRd, -nOut, IOR_WATER / 1.0);
            let fBack = fresnelSchlick(abs(dot(curRd, nOut)), 0.035);
            if (length(rdExit) < 0.001) {
                let rTIR = reflect(curRd, -nOut);
                accum = accum + throughput * getStudioEnv(rTIR) * 0.85;
            } else {
                var envBack = getStudioEnv(rdExit);
                if (rdExit.y < -0.05) {
                    let benchBounce = select(vec3f(0.44, 0.39, 0.31), vec3f(0.42), u.light_mode == 1);
                    envBack = mix(envBack, benchBounce, smoothstep(-0.05, -0.45, rdExit.y));
                }
                let rBack = reflect(curRd, -nOut);
                accum = accum + throughput * mix(envBack, getStudioEnv(rBack), fBack * 0.55);
            }
            break;
        }

        let pHit = curRo + curRd * tBest;
        let center = hitDrop.xyz;
        let rad = hitDrop.w;
        let nFront = normalize(pHit - center);

        let cosIn = clamp(dot(-curRd, nFront), 0.0, 1.0);
        let fExt = fresnelSchlick(cosIn, 0.012);
        let rimRing = pow(1.0 - cosIn, 3.4);

        let rExt = reflect(curRd, nFront);
        let envRefl = getStudioEnv(rExt);
        let hKey = normalize(keyDir - curRd);
        let specKey = pow(max(dot(nFront, hKey), 0.0), 110.0) * 1.65;
        let rimDir = normalize(vec3f(0.85, 0.35, -0.35));
        let hRim = normalize(rimDir - curRd);
        let specRim = pow(max(dot(nFront, hRim), 0.0), 85.0) * 1.1;

        let rimGold = select(vec3f(1.15, 0.95, 0.56), vec3f(1.00, 0.92, 0.72), u.light_mode == 1);
        accum = accum + throughput * (envRefl * (fExt * 0.95 + rimRing * 0.42) + keyCol * specKey + rimGold * specRim * 0.65);

        var rdIn = refractDir(curRd, nFront, IOR_WATER / IOR_OIL);
        if (length(rdIn) < 0.001) { rdIn = curRd; }
        rdIn = normalize(rdIn);

        let chord = 2.0 * rad * max(0.0, dot(-rdIn, nFront));
        let pBack = pHit + rdIn * chord;
        let nBack = normalize(pBack - center);

        let dropTrans = oilTransmittance(chord * 4.6 + 0.035);

        let cosBack = clamp(dot(rdIn, nBack), 0.0, 1.0);
        let fBackInt = fresnelSchlick(cosBack, 0.018);
        let rdInternalTIR = reflect(rdIn, -nBack);
        let internalGlow = getStudioEnv(rdInternalTIR) * dropTrans * (0.28 + 0.95 * rimRing) * (0.35 + fBackInt);

        let backLitBoost = select(1.0, 1.45, u.light_mode == 3);
        let goldenCaustic = vec3f(1.12, 0.76, 0.16) * dropTrans * (0.22 + 0.55 * pow(1.0 - cosIn, 2.0)) * backLitBoost;
        accum = accum + throughput * (internalGlow * 0.65 + goldenCaustic * 0.35);

        let rdOut = refractDir(rdIn, -nBack, IOR_OIL / IOR_WATER);
        if (length(rdOut) < 0.001) {
            accum = accum + throughput * getStudioEnv(rdInternalTIR) * dropTrans * 1.15;
            break;
        }

        throughput = throughput * dropTrans * (1.0 - fExt * 0.65) * 0.96;
        curRo = pBack + normalize(rdOut) * 0.002;
        curRd = normalize(rdOut);

        if (max(throughput.r, max(throughput.g, throughput.b)) < 0.02) { break; }
    }

    return accum;
}

fn evalBenchCaustics(p: vec3f, keyDir: vec3f) -> vec3f {
    let hMid = 0.62;
    let focusCenter = -keyDir.xz * (hMid / max(keyDir.y, 0.18));
    let d = p.xz - focusCenter;
    let dist = length(d);

    let outerArc = exp(-pow((dist - R_OUT * 0.88) / 0.17, 2.0));
    let innerCore = exp(-pow(dist / (R_OUT * 0.68), 2.0));

    let l2 = normalize(-keyDir.xz + vec2f(1e-5));
    let along = dot(d, l2);
    let across = length(d - l2 * along);
    let crescent = exp(-pow((along - 0.12) / 0.52, 2.0)) * exp(-pow(across / 0.44, 2.0));

    let caustPattern = 0.55
        + 0.45 * sin(d.x * 13.0 + sin(d.y * 9.0 + u.time * 0.8)) * cos(d.y * 12.0 - u.time * 0.65);
    let ripple = 0.72 + 0.28 * vnoise(d * 6.5 - vec2f(0.0, u.time * 0.45));

    let openVal = clamp(u.open, 0.0, 1.0);
    let goldTint = select(
        mix(vec3f(1.12, 0.86, 0.40), vec3f(1.18, 0.78, 0.24), openVal * 0.65),
        vec3f(0.95, 0.90, 0.76),
        u.light_mode == 1,
    );

    let intensity = (outerArc * 0.58 + innerCore * 0.68 + crescent * 0.52) * caustPattern * ripple;
    let underBase = smoothstep(R_OUT + 0.05, R_OUT - 0.15, length(p.xz));
    var modeBoost = 1.0;
    if (u.light_mode == 2) { modeBoost = 1.35; } else if (u.light_mode == 3) { modeBoost = 1.25; }

    return goldTint * (intensity * 0.72 + underBase * 0.28 * ripple) * modeBoost;
}

fn shadeBench(p: vec3f, rd: vec3f) -> vec3f {
    let N = vec3f(0.0, 1.0, 0.0);
    let keyDir = getKeyDir();
    let keyCol = getKeyColor();

    let grain = (vnoise(p.xz * 22.0) - 0.5) * 0.014 + (vnoise(p.xz * 65.0) - 0.5) * 0.006;
    var albedo: vec3f;
    if (u.light_mode == 1) {
        albedo = vec3f(0.18 + grain);
    } else if (u.light_mode == 2) {
        albedo = vec3f(0.12, 0.125, 0.135) + grain;
    } else if (u.light_mode == 3) {
        albedo = vec3f(0.13, 0.135, 0.145) + grain;
    } else {
        albedo = vec3f(0.16, 0.165, 0.175) + grain;
    }

    let shadow = calcSoftShadow(p + N * 0.014, keyDir);

    let glassShadow = mix(0.24, 1.0, shadow);

    let rBase = length(p.xz);
    let baseContact = smoothstep(0.0, 0.16, abs(rBase - R_OUT));
    let ao = mix(0.26, 1.0, baseContact) * mix(0.55, 1.0, smoothstep(0.0, 0.38, rBase - R_OUT));

    let ndl = max(dot(N, keyDir), 0.0);
    let direct = keyCol * ndl * glassShadow * 0.95;
    let ambient = getStudioEnv(vec3f(0.0, 0.8, 0.2)) * 0.34 * ao;

    let caustics = evalBenchCaustics(p, keyDir) * (0.42 + 0.58 * (1.0 - shadow * 0.65));

    let rBench = reflect(rd, N);
    let fBench = fresnelSchlick(max(dot(-rd, N), 0.0), 0.035);
    let benchSpec = getStudioEnv(rBench) * fBench * 0.32 * ao;

    let col = albedo * (direct + ambient) + caustics * 0.58 + benchSpec;

    let distFog = smoothstep(3.2, 11.5, length(p.xz));
    let horizon = getStudioEnv(normalize(vec3f(rd.x, max(rd.y, 0.04), rd.z)));
    return mix(col, horizon, distFog);
}

fn shadeBeaker(p: vec3f, rd: vec3f, N: vec3f) -> vec3f {
    let keyDir = getKeyDir();
    let keyCol = getKeyColor();

    let cosV = clamp(dot(-rd, N), 0.0, 1.0);
    let fresnel = fresnelSchlick(cosV, 0.042);

    let rOut = reflect(rd, N);
    let envRefl = getStudioEnv(rOut);

    let hKey = normalize(keyDir - rd);
    let specKey = pow(max(dot(N, hKey), 0.0), 220.0) * 2.2;
    let rimDir = normalize(vec3f(0.88, 0.32, -0.35));
    let hRim = normalize(rimDir - rd);
    let specRim = pow(max(dot(N, hRim), 0.0), 160.0) * 1.4;

    let rXZ = length(p.xz);
    let ang = atan2(p.x, p.z);
    var etched = 0.0;
    if (rXZ > R_OUT - 0.015 && p.y > BASE_H + 0.14 && p.y < H_BEAKER - 0.16 && abs(ang) < 0.34) {
        let tickSpacing = 0.15;
        let tickPhase = abs(fract((p.y - BASE_H) / tickSpacing + 0.5) - 0.5) * tickSpacing;
        let isMajor = step(0.5, fract((p.y - BASE_H) / (tickSpacing * 2.0) + 0.25));
        let tickWidth = mix(0.08, 0.17, isMajor);
        let hLine = smoothstep(0.0055, 0.0015, tickPhase) * smoothstep(tickWidth + 0.01, tickWidth - 0.01, abs(ang - 0.04));
        let vLine = smoothstep(0.007, 0.002, abs(ang + 0.14)) * smoothstep(BASE_H + 0.15, BASE_H + 0.18, p.y)
                  * smoothstep(H_BEAKER - 0.18, H_BEAKER - 0.22, p.y);
        etched = clamp(hLine + vLine * 0.65, 0.0, 1.0) * 0.42;
    }

    var rdRefr = refractDir(rd, N, 1.0 / IOR_GLASS);
    if (length(rdRefr) < 0.001) { rdRefr = rd; }
    rdRefr = normalize(rdRefr);

    var transmitted = vec3f(0.0);

    let pEnter = p + rdRefr * WALL_T * 1.05;
    let rEnter = length(pEnter.xz);

    let inLiquidBand = (p.y > BASE_H - 0.02 && p.y < Y_LIQ_TOP + 0.05 && rEnter < R_IN + 0.03);
    if (inLiquidBand) {
        var pIn = pEnter;
        let rr = length(pIn.xz);
        if (rr > R_IN - 0.003) {
            let s = (R_IN - 0.003) / rr;
            pIn = vec3f(pIn.x * s, pIn.y, pIn.z * s);
        }
        pIn = vec3f(pIn.x, clamp(pIn.y, BASE_H + 0.003, Y_LIQ_TOP + 0.022), pIn.z);

        var rdWater = refractDir(rdRefr, N, IOR_GLASS / IOR_WATER);
        if (length(rdWater) < 0.001) { rdWater = rdRefr; }
        rdWater = normalize(rdWater);

        transmitted = traceEmulsionVolume(pIn, rdWater);

        let wallPath = WALL_T / max(cosV, 0.22);
        let glassTint = select(
            exp(-vec3f(0.14, 0.05, 0.07) * wallPath),
            exp(-vec3f(0.08) * wallPath),
            u.light_mode == 1,
        );
        transmitted = transmitted * glassTint;
    } else if (p.y <= BASE_H + 0.02) {
        let envBase = getStudioEnv(rdRefr);
        let baseGlow = evalBenchCaustics(vec3f(p.x, 0.0, p.z), keyDir) * 0.62;
        let baseTint = select(vec3f(0.80, 0.88, 0.86), vec3f(0.84), u.light_mode == 1);
        transmitted = mix(envBase, baseGlow + vec3f(0.18, 0.16, 0.13), 0.55) * baseTint;
    } else {
        let envUpper = getStudioEnv(rdRefr);
        let wallPath = WALL_T / max(cosV, 0.20);
        let glassTint = select(
            exp(-vec3f(0.15, 0.06, 0.08) * wallPath),
            exp(-vec3f(0.09) * wallPath),
            u.light_mode == 1,
        );
        transmitted = envUpper * glassTint * 0.96;
    }

    var col = mix(transmitted, envRefl, clamp(fresnel * 0.92 + 0.04, 0.0, 0.94));
    col = col + keyCol * specKey + vec3f(0.96, 0.98, 1.02) * specRim * 0.55;

    let etchCol = select(vec3f(0.92, 0.93, 0.95), vec3f(0.88), u.light_mode == 1);
    col = mix(col, etchCol * (0.65 + 0.45 * max(dot(N, keyDir), 0.0)), etched);

    return col;
}

fn acesToneMap(x0: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x0 * (a * x0 + b)) / (x0 * (c * x0 + d) + e), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / min(u.res.x, u.res.y);

    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.08, 1.06, 1.46);
        ta = vec3f(0.00, 0.98, 0.00);
        fov = 2.65;
    } else {
        ro = vec3f(0.28, 1.56, 4.45);
        ta = vec3f(0.00, 0.76, 0.00);
        fov = 2.05;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + fov * ww);

    var t = 0.0;
    let tMax = 14.0;
    var hit = false;
    var p = ro;
    var dHero = 1e5;

    for (var i: i32 = 0; i < 110; i = i + 1) {
        p = ro + rd * t;
        dHero = mapHero(p);
        let dBench = p.y;
        let d = min(dHero, dBench);
        if (d < 0.0008) {
            hit = true;
            break;
        }
        t = t + d * 0.92;
        if (t > tMax) { break; }
    }

    var col: vec3f;
    if (hit) {
        let isBench = (p.y <= dHero + 0.001);
        if (isBench) {
            col = shadeBench(p, rd);
        } else {
            let N = calcNormal(p);
            col = shadeBeaker(p, rd, N);
        }
    } else {
        col = getStudioEnv(rd);
    }

    var exposure = 1.02;
    if (u.light_mode == 3) { exposure = 0.92; } else if (u.light_mode == 2) { exposure = 1.08; }
    col = acesToneMap(col * exposure);

    let vig = 1.0 - 0.14 * dot(uv, uv);
    col = col * vig;

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
    col = clamp(col, vec3f(0.052), vec3f(0.955));

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
    }

    return vec4f(col, 1.0);
}
