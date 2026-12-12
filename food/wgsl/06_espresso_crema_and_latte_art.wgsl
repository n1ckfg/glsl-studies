// 06_espresso_crema_and_latte_art.wgsl
// Espresso crema with rosetta/tulip latte art in a porcelain cup. Faithful port of
// food/lib/06_espresso_crema_and_latte_art.glsl.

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
const CUP_H: f32 = 0.90;
const CUP_WALL: f32 = 0.086;
const LIQ_Y: f32 = 0.818;

const MAT_BENCH: i32 = 0;
const MAT_PORCELAIN: i32 = 1;
const MAT_COFFEE: i32 = 2;

struct CoffeeSample {
    albedo: vec3f,
    milkMask: f32,
    foamRelief: f32,
    oilGloss: f32,
    bubbleBump: f32,
    bubbleGrad: vec2f,
};
struct StudioRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    envTint: vec3f,
    keyShadowK: f32,
};
struct Camera {
    ro: vec3f,
    ta: vec3f,
    fov: f32,
};

fn safeSqrt(x: f32) -> f32 { return sqrt(max(x, 0.0)); }

fn safeNormalize(v: vec3f) -> vec3f {
    let l = dot(v, v);
    if (l > 1e-12) {
        return v * inverseSqrt(l);
    }
    return vec3f(0.0, 1.0, 0.0);
}

fn safeNormalize2(v: vec2f) -> vec2f {
    let l = dot(v, v);
    if (l > 1e-12) {
        return v * inverseSqrt(l);
    }
    return vec2f(1.0, 0.0);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-5), 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 += vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn vnoise(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn fbm4(p0: vec2f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, 0.60, -0.60, 0.80);
    for (var i: i32 = 0; i < 4; i++) {
        v += a * vnoise(p);
        p = m * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn fbm2(p0: vec2f) -> f32 {
    var p = p0;
    var v = 0.5 * vnoise(p);
    p = mat2x2f(0.80, 0.60, -0.60, 0.80) * p * 2.04 + vec2f(11.3, 23.7);
    v += 0.25 * vnoise(p);
    return v * 1.3333;
}

fn voronoiBubbles(x: vec2f) -> vec3f {
    let n = floor(x);
    let f = fract(x);
    var md = 8.0;
    var md2 = 8.0;
    var id = 0.0;

    for (var j: i32 = -1; j <= 1; j++) {
        for (var i: i32 = -1; i <= 1; i++) {
            let g = vec2f(f32(i), f32(j));
            let o = hash22(n + g);
            let r = g + (0.15 + 0.70 * o) - f;
            let d = dot(r, r);
            if (d < md) {
                md2 = md;
                md = d;
                id = o.x;
            } else if (d < md2) {
                md2 = d;
            }
        }
    }
    let d1 = safeSqrt(md);
    let d2 = safeSqrt(md2);
    return vec3f(d1, d2 - d1, id);
}

fn cupOuterR(y: f32) -> f32 {
    let t = clamp(y / CUP_H, 0.0, 1.0);
    let uu = 1.0 - t;
    let body = 0.56 + 0.46 * (1.0 - uu * uu * (0.62 + 0.38 * uu));
    let fy = (y - 0.032) / 0.022;
    let foot = 0.012 * exp(-(fy * fy));
    return body + foot;
}

fn cupInnerR(y: f32) -> f32 {
    return cupOuterR(y) - CUP_WALL;
}

fn liqInnerR() -> f32 {
    return cupInnerR(LIQ_Y);
}

fn evalRosettaShape(p0: vec2f, openVal: f32) -> vec2f {
    if (openVal <= 0.001) {
        return vec2f(0.0);
    }

    let stemActive = smoothstep(0.40, 1.0, openVal);
    let centerPull = exp(-p0.x * p0.x / 0.016) * smoothstep(-0.72, 0.62, p0.y);
    var q = p0;
    q.y -= 0.14 * centerPull * stemActive;

    let baseReveal = smoothstep(0.06, 0.55, openVal);
    var bp = q - vec2f(0.0, -0.44);
    bp.y -= 0.52 * bp.x * bp.x;
    let baseWidth = 0.62;
    let bX = abs(bp.x) / baseWidth;
    let bThick = 0.105 * (1.0 - 0.65 * bX * bX) * smoothstep(1.06, 0.72, bX);
    let baseWrap = (1.0 - smoothstep(bThick * 0.45, max(bThick, 0.008), abs(bp.y)))
        * smoothstep(1.05, 0.85, bX) * baseReveal;

    let leafReveal = smoothstep(0.14, 0.85, openVal);
    var leaves = 0.0;
    var leafRidge = 0.0;
    for (var i: i32 = 0; i < 5; i++) {
        let fi = f32(i) / 4.0;
        let cy = mix(-0.26, 0.25, fi);
        let spanX = mix(0.68, 0.34, fi);
        let curl = mix(0.72, 0.48, fi);

        let ax = abs(q.x);
        let xn = ax / spanX;
        if (xn < 1.15) {
            let spineY = cy - curl * q.x * q.x + 0.055 * sin(xn * PI);
            let dy = q.y - spineY;

            let taper = sin(clamp(xn, 0.0, 1.0) * PI);
            let halfH = mix(0.062, 0.048, fi) * (0.28 + 0.88 * pow(max(taper, 0.0), 0.72));

            let petal = (1.0 - smoothstep(halfH * 0.42, max(halfH, 0.008), abs(dy)))
                * smoothstep(1.04, 0.82, xn)
                * smoothstep(0.015, 0.085, ax);

            let tierStage = smoothstep(fi * 0.42, fi * 0.42 + 0.42, leafReveal);
            let pVal = petal * tierStage;
            leaves = max(leaves, pVal);
            leafRidge = max(leafRidge, pVal * (1.0 - abs(dy) / max(halfH, 0.01)));
        }
    }

    let heartReveal = smoothstep(0.38, 0.96, openVal);
    var hp = p0 - vec2f(0.0, 0.42);
    hp.x *= 1.05;
    let heartCleft = 0.26 * safeSqrt(abs(hp.x) + 0.004);
    let hc = vec2f(hp.x, hp.y - heartCleft + 0.07);
    let hDist = length(hc * vec2f(0.95, 1.12));
    let heartOuter = 1.0 - smoothstep(0.20, 0.265, hDist);
    let innerCrescent = smoothstep(0.095, 0.125, hDist) * (1.0 - smoothstep(0.135, 0.165, hDist))
        * smoothstep(-0.04, 0.10, hp.y);
    let heart = clamp(heartOuter - innerCrescent * 0.36, 0.0, 1.0) * heartReveal;

    let stemW = mix(0.028, 0.016, smoothstep(-0.48, 0.36, p0.y));
    let sx = p0.x / stemW;
    let stemLine = exp(-(sx * sx))
        * smoothstep(-0.56, -0.36, p0.y)
        * (1.0 - smoothstep(0.26, 0.44, p0.y))
        * stemActive * 0.88;

    let art = max(max(leaves, heart), max(baseWrap, stemLine));
    let ridge = max(leafRidge, max(heart * 0.95, baseWrap * 0.8));

    let r = length(p0);
    let radialReveal = 1.0 - smoothstep(0.22 + 0.68 * openVal, 0.42 + 0.68 * openVal, r);
    let master = smoothstep(0.0, 0.15, openVal) * radialReveal;

    return vec2f(clamp(art * master, 0.0, 1.0), clamp(ridge * master, 0.0, 1.0));
}

fn evalFoamReliefFast(xz: vec2f, openVal: f32) -> f32 {
    let rIn = liqInnerR();
    let uv = xz / rIn;
    if (dot(uv, uv) > 1.02 || openVal <= 0.001) {
        return 0.0;
    }

    let p = rot2(0.24) * uv;
    let ros = evalRosettaShape(p, openVal);
    return ros.x * 0.65 + ros.y * 0.35;
}

fn evalCoffeeSurface(xz: vec2f, openVal: f32, viewDist: f32) -> CoffeeSample {
    var cs: CoffeeSample;
    let rIn = liqInnerR();
    let uv = xz / rIn;
    let rad = length(uv);

    let p = rot2(0.24) * uv;

    let tDrift = u.time * 0.02;

    let warp1 = vec2f(
        fbm4(p * 2.6 + vec2f(1.7, 3.2) + tDrift * 0.2),
        fbm4(p * 2.6 + vec2f(6.4, 2.1) - tDrift * 0.15)
    ) - 0.5;
    let warp2 = vec2f(
        fbm2(p * 5.2 + warp1 * 1.2 + vec2f(9.2, 4.7)),
        fbm2(p * 5.2 + warp1 * 1.2 + vec2f(2.3, 8.5))
    ) - 0.5;

    let ang = atan2(p.y, p.x + 1e-6);
    let swirlAng = ang + 1.25 * (1.0 - rad) + 0.55 * warp1.x;
    let cremaCoord = vec2f(cos(swirlAng), sin(swirlAng)) * rad;

    let f1 = fbm4(cremaCoord * 3.4 + warp1 * 1.25);
    let f2 = fbm4(cremaCoord * 6.8 + warp2 * 0.70 + vec2f(f1 * 2.1, -f1 * 1.6));
    let tigerBand = sin(f1 * 11.5 + f2 * 6.2 + rad * 4.5);
    let tigerStripe = smoothstep(-0.40, 0.52, tigerBand);
    let softMottle = fbm2(p * 9.0 + warp2 * 0.5);

    let colDarkEspresso = vec3f(0.075, 0.026, 0.009);
    let colMahogany = vec3f(0.25, 0.095, 0.028);
    let colHazelnut = vec3f(0.56, 0.285, 0.095);
    let colGoldCrema = vec3f(0.75, 0.46, 0.185);

    var cremaCol = mix(colMahogany, colHazelnut, tigerStripe);
    cremaCol = mix(cremaCol, colDarkEspresso, smoothstep(0.60, 0.85, f2) * 0.65);
    cremaCol = mix(cremaCol, colGoldCrema, smoothstep(0.52, 0.84, softMottle) * 0.36 * (1.0 - 0.45 * rad));

    let rimDark = smoothstep(0.68, 0.99, rad);
    cremaCol = mix(cremaCol, colDarkEspresso * 1.35, rimDark * 0.48);

    let pourHalo = smoothstep(0.45, 0.82, rad) * (1.0 - smoothstep(0.88, 0.99, rad));
    cremaCol = mix(cremaCol, colMahogany * 0.78, pourHalo * openVal * 0.42);

    let pf = p + warp1 * 0.048 + warp2 * 0.015;
    let ros = evalRosettaShape(pf, openVal);
    let milkMask = smoothstep(0.06, 0.86, ros.x);

    let underSwirl = smoothstep(0.28, 0.78, fbm4(pf * 3.8 + warp1 * 1.1))
        * (1.0 - smoothstep(0.32, 0.82, rad))
        * smoothstep(0.02, 0.45, openVal);

    let colMilkPure = vec3f(0.94, 0.90, 0.83);
    let colMilkWarm = vec3f(0.83, 0.70, 0.53);
    let colCafeCreme = vec3f(0.66, 0.44, 0.24);

    var col = mix(cremaCol, colCafeCreme, underSwirl * 0.30);
    let milkCol = mix(colMilkWarm, colMilkPure, smoothstep(0.20, 0.82, milkMask));
    col = mix(col, milkCol, milkMask);

    let macroDetail = clamp(1.0 - smoothstep(1.35, 3.10, viewDist), 0.18, 1.0);

    let bUV1 = xz * 42.0 + warp1 * 1.2;
    let bUV2 = xz * 84.0 + warp2 * 1.5;
    let vb1 = voronoiBubbles(bUV1);
    let vb2 = voronoiBubbles(bUV2);

    let meniscusZone = smoothstep(0.76, 0.99, rad);
    let boundaryZone = milkMask * (1.0 - milkMask) * 4.0;
    let bubbleVisibility = (mix(0.22, 0.48, 1.0 - milkMask) + 0.32 * meniscusZone + 0.18 * boundaryZone) * macroDetail;

    let dome1 = pow(max(1.0 - vb1.x / 0.46, 0.0), 1.6) * smoothstep(0.45, 0.62, vb1.z);
    let dome2 = pow(max(1.0 - vb2.x / 0.48, 0.0), 1.6) * smoothstep(0.25, 0.45, vb2.z) * macroDetail;

    let bubbleRing1 = smoothstep(0.32, 0.42, vb1.x) * (1.0 - smoothstep(0.42, 0.50, vb1.x)) * smoothstep(0.45, 0.62, vb1.z);
    col *= 1.0 - 0.10 * bubbleRing1 * bubbleVisibility;
    col += vec3f(0.032, 0.025, 0.018) * dome1 * bubbleVisibility * (1.0 - 0.5 * milkMask);

    let eps = 0.0038;
    let vb1x = voronoiBubbles((xz + vec2f(eps, 0.0)) * 42.0 + warp1 * 1.2);
    let vb1z = voronoiBubbles((xz + vec2f(0.0, eps)) * 42.0 + warp1 * 1.2);
    let vb2x = voronoiBubbles((xz + vec2f(eps, 0.0)) * 84.0 + warp2 * 1.5);
    let vb2z = voronoiBubbles((xz + vec2f(0.0, eps)) * 84.0 + warp2 * 1.5);

    let h0 = (dome1 * 0.65 + dome2 * 0.35) * bubbleVisibility;
    let hx = (pow(max(1.0 - vb1x.x / 0.46, 0.0), 1.6) * smoothstep(0.45, 0.62, vb1x.z) * 0.65
        + pow(max(1.0 - vb2x.x / 0.48, 0.0), 1.6) * smoothstep(0.25, 0.45, vb2x.z) * macroDetail * 0.35) * bubbleVisibility;
    let hz = (pow(max(1.0 - vb1z.x / 0.46, 0.0), 1.6) * smoothstep(0.45, 0.62, vb1z.z) * 0.65
        + pow(max(1.0 - vb2z.x / 0.48, 0.0), 1.6) * smoothstep(0.25, 0.45, vb2z.z) * macroDetail * 0.35) * bubbleVisibility;

    cs.albedo = col;
    cs.milkMask = milkMask;
    cs.foamRelief = ros.x * 0.6 + ros.y * 0.4;
    cs.oilGloss = mix(0.82, 0.24, milkMask) + 0.16 * meniscusZone;
    cs.bubbleBump = h0;
    cs.bubbleGrad = vec2f(hx - h0, hz - h0) / eps;
    return cs;
}

fn sdSegment2D(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h);
}

fn sdPorcelainCup(p: vec3f) -> f32 {
    let r = length(vec2f(p.x, p.z));
    let y = p.y;

    let bc = p - vec3f(0.15, 0.45, 0.0);
    let bd = length(bc) - 1.55;
    if (bd > 0.35) {
        return bd;
    }

    let rOut = cupOuterR(y);
    let rIn = rOut - CUP_WALL;

    let dOuterWall = (r - rOut) * 0.72;
    let dBottom = -y;
    let dTop = y - CUP_H;

    let rimR = CUP_WALL * 0.5;
    let rimCenterR = cupOuterR(CUP_H - rimR) - rimR;
    let qRim = vec2f(r - rimCenterR, y - (CUP_H - rimR));
    let dRim = length(qRim) - rimR;

    let dSolid = smax(dOuterWall, max(dBottom, dTop), 0.032);

    let dInnerWall = (r - rIn) * 0.72;
    let dInnerFloor = 0.12 - y;
    let dCavity = smax(dInnerWall, dInnerFloor, 0.06);

    var dCup = smax(dSolid, -dCavity, 0.012);
    dCup = smin(dCup, dRim, 0.015);

    let dFootRecess = max(r - 0.42, y - 0.018);
    dCup = max(dCup, -dFootRecess);

    var hp = p;
    let rr = rot2(-0.22) * vec2f(hp.x, hp.z);
    hp = vec3f(rr.x, hp.y, rr.y);
    let hCenter = vec2f(1.01, 0.54);
    var hRel = vec2f(hp.x, hp.y) - hCenter;
    hRel.x -= 0.08 * hRel.y;
    let hRadii = vec2f(0.32, 0.25);
    let eNorm = hRel / hRadii;
    let eLen = length(eNorm);
    let dEllipse = abs(eLen - 1.0) * min(hRadii.x, hRadii.y);

    let dArcClip = -(hRel.x + 0.08);
    let dHandlePath = smax(dEllipse, dArcClip, 0.04);

    let handleThick = mix(0.056, 0.046, smoothstep(0.0, 0.32, hRel.x));
    var dHandle = length(vec2f(dHandlePath, hp.z * 0.82)) - handleThick;
    dHandle = max(dHandle, rIn + 0.02 - r);

    let d = smin(dCup, dHandle, 0.038);

    return d;
}

fn sdCoffeeVolume(p: vec3f) -> f32 {
    let r = length(vec2f(p.x, p.z));
    let rInTop = liqInnerR();
    let rInLocal = cupInnerR(clamp(p.y, 0.0, LIQ_Y));

    let dCyl = r - (rInLocal + 0.004);
    let dBot = (LIQ_Y - 0.08) - p.y;
    if (dCyl > 0.25 || p.y > CUP_H + 0.15 || dBot > 0.25) {
        return max(max(dCyl, dBot), p.y - (LIQ_Y + 0.04));
    }

    let wallDist = max(0.0, rInTop - r);
    let meniscus = 0.024 * exp(-wallDist * 23.0);

    let dome = 0.013 * (1.0 - smoothstep(0.0, 0.92, r / rInTop));

    let foam = evalFoamReliefFast(vec2f(p.x, p.z), u.open);
    let relief = 0.009 * foam * (1.0 - smoothstep(0.84, 0.99, r / rInTop));

    let surfY = LIQ_Y + meniscus + dome + relief;

    let dTop = (p.y - surfY) * 0.85;
    return max(max(dTop, dBot), dCyl);
}

fn map(p: vec3f) -> f32 {
    let dBench = p.y;
    let dCup = sdPorcelainCup(p);
    let dCoffee = sdCoffeeVolume(p);
    return min(dBench, min(dCup, dCoffee));
}

fn getMaterial(p: vec3f) -> i32 {
    let dBench = p.y;
    let dCup = sdPorcelainCup(p);
    let dCoffee = sdCoffeeVolume(p);
    if (dCoffee <= dCup && dCoffee <= dBench) {
        return MAT_COFFEE;
    }
    if (dCup <= dBench) {
        return MAT_PORCELAIN;
    }
    return MAT_BENCH;
}

fn calcNormal(p: vec3f, e: f32) -> vec3f {
    let k = vec2f(1.0, -1.0);
    return safeNormalize(
        vec3f(k.x, k.y, k.y) * map(p + vec3f(k.x, k.y, k.y) * e) +
        vec3f(k.y, k.y, k.x) * map(p + vec3f(k.y, k.y, k.x) * e) +
        vec3f(k.y, k.x, k.y) * map(p + vec3f(k.y, k.x, k.y) * e) +
        vec3f(k.x, k.x, k.x) * map(p + vec3f(k.x, k.x, k.x) * e)
    );
}

fn raymarch(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var t = 0.0;
    for (var i: i32 = 0; i < 120; i++) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.00055 * (1.0 + 0.35 * t)) {
            return t;
        }
        t += d;
        if (t > tMax) {
            break;
        }
    }
    return -1.0;
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = tMin;
    for (var i: i32 = 0; i < 40; i++) {
        let h = map(ro + rd * t);
        if (h < 0.0004) {
            return 0.0;
        }
        res = min(res, k * h / max(t, 1e-4));
        t += clamp(h, 0.015, 0.22);
        if (t > tMax) {
            break;
        }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 5; i++) {
        let h = 0.018 + 0.065 * f32(i);
        let d = map(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.1 * occ, 0.12, 1.0);
}

fn getStudioRig(mode: i32) -> StudioRig {
    var r: StudioRig;
    if (mode == 1) {
        r.keyDir = safeNormalize(vec3f(-0.62, 0.72, 0.52));
        r.keyCol = vec3f(2.45);
        r.fillDir = safeNormalize(vec3f(0.75, 0.45, 0.42));
        r.fillCol = vec3f(0.88);
        r.rimDir = safeNormalize(vec3f(0.18, 0.52, -0.84));
        r.rimCol = vec3f(1.15);
        r.envTint = vec3f(1.0);
        r.keyShadowK = 6.5;
    } else if (mode == 2) {
        r.keyDir = safeNormalize(vec3f(-0.92, 0.27, 0.28));
        r.keyCol = vec3f(3.20, 2.75, 2.25);
        r.fillDir = safeNormalize(vec3f(0.72, 0.58, 0.35));
        r.fillCol = vec3f(0.45, 0.50, 0.58);
        r.rimDir = safeNormalize(vec3f(0.32, 0.36, -0.88));
        r.rimCol = vec3f(1.45, 1.25, 1.02);
        r.envTint = vec3f(0.95, 0.92, 0.88);
        r.keyShadowK = 8.0;
    } else if (mode == 3) {
        r.keyDir = safeNormalize(vec3f(-0.18, 0.46, -0.87));
        r.keyCol = vec3f(3.10, 2.72, 2.28);
        r.fillDir = safeNormalize(vec3f(0.68, 0.56, 0.58));
        r.fillCol = vec3f(0.76, 0.80, 0.86);
        r.rimDir = safeNormalize(vec3f(0.55, 0.38, -0.74));
        r.rimCol = vec3f(1.85, 1.58, 1.28);
        r.envTint = vec3f(0.96, 0.95, 0.93);
        r.keyShadowK = 5.5;
    } else {
        r.keyDir = safeNormalize(vec3f(-0.60, 0.74, 0.48));
        r.keyCol = vec3f(2.65, 2.42, 2.12);
        r.fillDir = safeNormalize(vec3f(0.78, 0.44, 0.38));
        r.fillCol = vec3f(0.76, 0.82, 0.92);
        r.rimDir = safeNormalize(vec3f(0.24, 0.48, -0.84));
        r.rimCol = vec3f(1.55, 1.38, 1.18);
        r.envTint = vec3f(1.0, 0.97, 0.93);
        r.keyShadowK = 6.0;
    }
    return r;
}

fn softboxMask(d: vec3f, centerDir: vec3f, upRef: vec3f, halfSize: vec2f, edgeSoft: f32) -> f32 {
    let w = safeNormalize(centerDir);
    let uu = safeNormalize(cross(upRef, w));
    let vv = cross(w, uu);
    let dz = dot(d, w);
    if (dz <= 0.0) {
        return 0.0;
    }
    let proj = vec2f(dot(d, uu), dot(d, vv)) / max(dz, 0.15);
    let q = abs(proj) - halfSize;
    let dist = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0);
    return 1.0 - smoothstep(-edgeSoft, edgeSoft, dist);
}

fn sampleStudioEnv(d: vec3f, rig: StudioRig, roughness: f32) -> vec3f {
    let y = clamp(d.y, -1.0, 1.0);
    let floorBounce = vec3f(0.14, 0.125, 0.115) * rig.envTint;
    let horizonCol = vec3f(0.26, 0.245, 0.235) * rig.envTint;
    let zenithCol = vec3f(0.18, 0.185, 0.20) * rig.envTint;

    var env: vec3f;
    if (y < 0.0) {
        env = mix(horizonCol, floorBounce, smoothstep(0.0, -0.55, y));
    } else {
        env = mix(horizonCol, zenithCol, smoothstep(0.0, 0.85, y));
    }

    let soft = 0.08 + roughness * 0.65;

    let sbKey = softboxMask(d, rig.keyDir, vec3f(0.0, 1.0, 0.0), vec2f(0.42, 0.28), soft);
    env += rig.keyCol * sbKey * (1.25 / (1.0 + roughness * 2.2));

    let sbFill = softboxMask(d, rig.fillDir, vec3f(0.0, 1.0, 0.0), vec2f(0.24, 0.45), soft * 1.2);
    env += rig.fillCol * sbFill * (1.05 / (1.0 + roughness * 1.8));

    let sbRim = softboxMask(d, rig.rimDir, vec3f(0.0, 1.0, 0.0), vec2f(0.55, 0.20), soft);
    env += rig.rimCol * sbRim * (1.15 / (1.0 + roughness * 2.0));

    let negFlag1 = softboxMask(d, safeNormalize(vec3f(-0.88, 0.14, -0.44)), vec3f(0.0, 1.0, 0.0), vec2f(0.22, 0.48), 0.10 + roughness * 0.4);
    let negFlag2 = softboxMask(d, safeNormalize(vec3f(0.86, 0.12, -0.48)), vec3f(0.0, 1.0, 0.0), vec2f(0.18, 0.44), 0.10 + roughness * 0.4);
    env *= 1.0 - 0.68 * max(negFlag1, negFlag2);

    return env;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-6);
}

fn V_SmithGGX(NoV: f32, NoL: f32, a: f32) -> f32 {
    let a2 = a * a;
    let gv = NoL * safeSqrt(NoV * NoV * (1.0 - a2) + a2);
    let gl = NoV * safeSqrt(NoL * NoL * (1.0 - a2) + a2);
    return 0.5 / max(gv + gl, 1e-5);
}

fn F_Schlick(VoH: f32, F0: vec3f) -> vec3f {
    let f = pow(max(1.0 - VoH, 0.0), 5.0);
    return F0 + (vec3f(1.0) - F0) * f;
}

fn evalDirectLight(N: vec3f, V: vec3f, L: vec3f, Lcol: vec3f, albedo: vec3f, rough: f32, F0: vec3f, sssAmt: f32, sssCol: vec3f) -> vec3f {
    let H = safeNormalize(V + L);
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 0.001);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let a = max(rough * rough, 0.0025);
    let D = D_GGX(NoH, a);
    let Vis = V_SmithGGX(NoV, NoL, a);
    let F = F_Schlick(VoH, F0);

    let spec = D * Vis * F * NoL;
    let kD = (vec3f(1.0) - F);
    let diff = kD * albedo * (NoL / PI);

    let wrapL = max((dot(N, L) + 0.45) / 1.45, 0.0);
    let backScatter = pow(max(dot(V, -L + N * 0.45), 0.0), 3.0);
    let sss = sssCol * sssAmt * (0.28 * wrapL + 0.35 * backScatter) / PI;

    return (diff + spec + sss) * Lcol;
}

fn shadeBench(p: vec3f, N: vec3f, V: vec3f, rig: StudioRig) -> vec3f {
    let g1 = fbm4(vec2f(p.x, p.z) * 2.2);
    let g2 = fbm2(vec2f(p.x, p.z) * 14.0);
    let micro = vnoise(vec2f(p.x, p.z) * 65.0);

    var baseCol = select(vec3f(0.22, 0.20, 0.185), vec3f(0.24, 0.24, 0.24), u.light_mode == 1);

    baseCol *= (0.90 + 0.14 * g1 + 0.05 * g2 - 0.03 * micro);

    let rad = length(vec2f(p.x, p.z));
    baseCol *= mix(1.04, 0.72, smoothstep(1.2, 5.8, rad));

    let rough = clamp(0.62 + 0.16 * g1 - 0.06 * g2, 0.35, 0.88);
    let F0 = vec3f(0.035);

    let cupFootDist = max(0.0, length(vec2f(p.x, p.z)) - 0.56);
    let contactAO = 1.0 - 0.78 * exp(-cupFootDist * 4.8);
    let hShadowPos = rot2(-0.22) * vec2f(p.x, p.z) - vec2f(1.16, 0.0);
    let handleAO = 1.0 - 0.22 * exp(-dot(hShadowPos, hShadowPos) * 5.5);

    let ao = min(calcAO(p, N), contactAO * handleAO);

    let shKey = calcSoftShadow(p + N * 0.004, rig.keyDir, 0.03, 5.5, rig.keyShadowK);
    let shRim = calcSoftShadow(p + N * 0.004, rig.rimDir, 0.03, 5.5, 4.0);

    var col = vec3f(0.0);
    col += evalDirectLight(N, V, rig.keyDir, rig.keyCol, baseCol, rough, F0, 0.0, vec3f(0.0)) * shKey;
    col += evalDirectLight(N, V, rig.fillDir, rig.fillCol, baseCol, rough, F0, 0.0, vec3f(0.0)) * (0.45 + 0.55 * ao);
    col += evalDirectLight(N, V, rig.rimDir, rig.rimCol, baseCol, rough, F0, 0.0, vec3f(0.0)) * shRim * 0.55;

    let R = reflect(-V, N);
    let envDiff = sampleStudioEnv(N, rig, 0.92);
    let envSpec = sampleStudioEnv(R, rig, rough);
    let F = F_Schlick(max(dot(N, V), 0.0), F0);

    col += baseCol * envDiff * 0.42 * ao;
    col += envSpec * F * 0.35 * ao;
    return col;
}

fn shadePorcelain(p: vec3f, N: vec3f, V: vec3f, rig: StudioRig) -> vec3f {
    var albedo = select(vec3f(0.92, 0.895, 0.855), vec3f(0.86, 0.86, 0.86), u.light_mode == 1);

    let glazeVar = fbm2(vec2f(p.x, p.z) * 8.0 + p.y * 6.0);
    albedo *= 0.985 + 0.025 * glazeVar;

    let r = length(vec2f(p.x, p.z));
    let rIn = cupInnerR(p.y);
    let isInner = smoothstep(0.025, -0.008, r - rIn);
    let creepBand = smoothstep(LIQ_Y + 0.045, LIQ_Y + 0.002, p.y) * smoothstep(LIQ_Y - 0.02, LIQ_Y + 0.008, p.y);
    let creepNoise = 0.65 + 0.35 * fbm2(vec2f(atan2(p.z, p.x + 1e-6) * 5.0, p.y * 28.0));
    let stain = isInner * creepBand * creepNoise * 0.52;
    albedo = mix(albedo, vec3f(0.42, 0.21, 0.075), stain);

    let rough = mix(0.075, 0.14, stain);
    let F0 = vec3f(0.046);

    let rimThin = smoothstep(0.68, CUP_H, p.y);
    let sssAmt = 0.12 + 0.16 * rimThin;
    let sssCol = select(vec3f(0.96, 0.86, 0.72), vec3f(0.85), u.light_mode == 1);

    let ao = calcAO(p, N);
    let shKey = calcSoftShadow(p + N * 0.003, rig.keyDir, 0.02, 4.0, rig.keyShadowK);
    let shRim = calcSoftShadow(p + N * 0.003, rig.rimDir, 0.02, 4.0, 4.5);

    var col = vec3f(0.0);
    col += evalDirectLight(N, V, rig.keyDir, rig.keyCol, albedo, rough, F0, sssAmt, sssCol) * (0.20 + 0.80 * shKey);
    col += evalDirectLight(N, V, rig.fillDir, rig.fillCol, albedo, rough, F0, sssAmt * 0.5, sssCol) * (0.55 + 0.45 * ao);
    col += evalDirectLight(N, V, rig.rimDir, rig.rimCol, albedo, rough, F0, sssAmt * 1.2, sssCol) * (0.25 + 0.75 * shRim);

    let R = reflect(-V, N);
    let envDiff = sampleStudioEnv(N, rig, 0.90);
    let envSpec = sampleStudioEnv(R, rig, rough);
    let F = F_Schlick(max(dot(N, V), 0.0), F0);

    let innerBounce = isInner * smoothstep(CUP_H + 0.02, LIQ_Y, p.y) * max(-N.y * 0.5 + 0.5, 0.0);
    let coffeeBounceCol = mix(vec3f(0.45, 0.22, 0.07), vec3f(0.75, 0.62, 0.48), u.open * 0.55);

    col += albedo * envDiff * 0.36 * ao;
    col += albedo * coffeeBounceCol * innerBounce * 0.24;
    col += envSpec * F * (0.85 * ao + 0.15);

    return col;
}

fn shadeCoffee(p: vec3f, Ngeom: vec3f, V: vec3f, rig: StudioRig, viewDist: f32) -> vec3f {
    let cs = evalCoffeeSurface(vec2f(p.x, p.z), u.open, viewDist);

    let bumpStrength = mix(0.011, 0.008, cs.milkMask);
    let N = safeNormalize(Ngeom - vec3f(cs.bubbleGrad.x, 0.0, cs.bubbleGrad.y) * bumpStrength);

    let Noil = safeNormalize(mix(Ngeom, N, 0.22));

    let albedo = cs.albedo;
    let baseRough = mix(0.34, 0.26, cs.milkMask);
    let oilRough = mix(0.105, 0.17, cs.milkMask);

    let F0Base = vec3f(0.028);
    let F0Oil = vec3f(0.036);

    let sssAmt = mix(0.28, 0.48, cs.milkMask);
    let sssCol = mix(vec3f(0.72, 0.34, 0.10), vec3f(0.98, 0.90, 0.78), cs.milkMask);

    var ao = calcAO(p, Ngeom);
    let rNorm = length(vec2f(p.x, p.z)) / liqInnerR();
    let wallAO = 1.0 - 0.24 * smoothstep(0.84, 1.0, rNorm);
    ao *= wallAO;

    let shKey = calcSoftShadow(p + Ngeom * 0.004, rig.keyDir, 0.015, 2.5, rig.keyShadowK);
    let shRim = calcSoftShadow(p + Ngeom * 0.004, rig.rimDir, 0.015, 2.5, 5.0);

    var col = vec3f(0.0);
    col += evalDirectLight(N, V, rig.keyDir, rig.keyCol, albedo, baseRough, F0Base, sssAmt, sssCol) * (0.22 + 0.78 * shKey);
    col += evalDirectLight(N, V, rig.fillDir, rig.fillCol, albedo, baseRough, F0Base, sssAmt * 0.5, sssCol) * (0.55 + 0.45 * ao);
    col += evalDirectLight(N, V, rig.rimDir, rig.rimCol, albedo, baseRough, F0Base, sssAmt * 1.15, sssCol) * (0.25 + 0.75 * shRim);

    let Hkey = safeNormalize(V + rig.keyDir);
    let Hrim = safeNormalize(V + rig.rimDir);
    let aOil = max(oilRough * oilRough, 0.002);
    let NoV = max(dot(Noil, V), 0.001);

    let NoLKey = max(dot(Noil, rig.keyDir), 0.0);
    let specOilKey = D_GGX(max(dot(Noil, Hkey), 0.0), aOil)
        * V_SmithGGX(NoV, NoLKey, aOil) * NoLKey;
    let FoilKey = F_Schlick(max(dot(V, Hkey), 0.0), F0Oil);

    let NoLRim = max(dot(Noil, rig.rimDir), 0.0);
    let specOilRim = D_GGX(max(dot(Noil, Hrim), 0.0), aOil)
        * V_SmithGGX(NoV, NoLRim, aOil) * NoLRim;
    let FoilRim = F_Schlick(max(dot(V, Hrim), 0.0), F0Oil);

    col += (specOilKey * FoilKey * rig.keyCol * (0.25 + 0.75 * shKey)
        + specOilRim * FoilRim * rig.rimCol * (0.30 + 0.70 * shRim)) * cs.oilGloss * 0.85;

    let R = reflect(-V, Noil);
    let envDiff = sampleStudioEnv(N, rig, 0.92);
    let envSpec = sampleStudioEnv(R, rig, oilRough);
    let Fenv = F_Schlick(NoV, F0Oil);

    col += albedo * envDiff * 0.36 * ao;
    col += envSpec * Fenv * (0.55 + 0.45 * cs.oilGloss) * (0.65 + 0.35 * ao);

    return col;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + vec3f(e), vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

fn getCamera(camMode: i32) -> Camera {
    if (camMode == 1) {
        return Camera(vec3f(-0.36, 1.72, 1.18), vec3f(0.08, 0.83, 0.04), 0.56);
    } else {
        return Camera(vec3f(-0.55, 2.28, 2.95), vec3f(0.08, 0.48, 0.0), 0.72);
    }
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);

    let cam = getCamera(u.cam_mode);
    let ro = cam.ro;
    let ta = cam.ta;
    let fov = cam.fov;

    let fw = safeNormalize(ta - ro);
    let rt = safeNormalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
    let up = cross(rt, fw);
    let rd = safeNormalize(fw + (uv.x * rt + uv.y * up) * fov);

    let rig = getStudioRig(u.light_mode);

    let tMax = 14.0;
    let t = raymarch(ro, rd, tMax);

    var col: vec3f;
    if (t > 0.0) {
        let p = ro + rd * t;
        let mat = getMaterial(p);
        let normEps = select(0.0018, 0.0012, mat == MAT_COFFEE);
        let N = select(calcNormal(p, normEps), vec3f(0.0, 1.0, 0.0), mat == MAT_BENCH);
        let V = -rd;

        if (mat == MAT_COFFEE) {
            col = shadeCoffee(p, N, V, rig, t);
        } else if (mat == MAT_PORCELAIN) {
            col = shadePorcelain(p, N, V, rig);
        } else {
            col = shadeBench(p, N, V, rig);
        }

        if (mat == MAT_BENCH) {
            let fog = 1.0 - exp(-0.022 * t * t);
            let bgCol = sampleStudioEnv(vec3f(rd.x, max(rd.y, 0.02), rd.z), rig, 0.75);
            col = mix(col, bgCol, clamp(fog, 0.0, 0.85));
        }
    } else {
        col = sampleStudioEnv(rd, rig, 0.65);
    }

    if (u.light_mode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    col *= 1.08;
    col = acesToneMap(col);

    let q = vec2f(frag_coord.x, frag_coord.y) / max(u.res, vec2f(1.0));
    let vig = 0.90 + 0.10 * pow(max(16.0 * q.x * q.y * (1.0 - q.x) * (1.0 - q.y), 0.0), 0.25);
    col *= vig;

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
