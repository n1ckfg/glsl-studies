// Tooth enamel perikymata and dentin
// Ported from skin/lib/06_tooth_enamel_perikymata_and_dentin.glsl.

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

const PI: f32 = 3.14159265;
const FAR: f32 = 18.0;
const MAT_ENAMEL: f32 = 1.0;
const MAT_ROOT: f32 = 2.0;
const MAT_CUT_ENAMEL: f32 = 3.0;
const MAT_CUT_DENTIN: f32 = 4.0;
const MAT_PULP: f32 = 5.0;
const MAT_STAND_BASE: f32 = 6.0;
const MAT_STAND_RING: f32 = 7.0;

fn sq(x: f32) -> f32 { return x * x; }
fn sat(x: f32) -> f32 { return clamp(x, 0.0, 1.0); }
fn safePow(x: f32, e: f32) -> f32 { return pow(max(x, 0.0), e); }
fn safeNorm(v: vec3f) -> vec3f { return v * inverseSqrt(max(dot(v, v), 1e-12)); }
fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, s, -s, c);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / max(k, 1e-6);
    return min(a, b) - h * h * k * 0.25;
}
fn smax(a: f32, b: f32, k: f32) -> f32 { return -smin(-a, -b, k); }

fn hash21(p: vec2f) -> f32 {
    var q = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}

fn hash31(p: vec3f) -> f32 {
    let kx = u32(i32(floor(p.x)));
    let ky = u32(i32(floor(p.y)));
    let kz = u32(i32(floor(p.z)));
    var v = (kx * 2246822519u) ^ (ky * 3266489917u) ^ (kz * 668265263u);
    v = (v ^ (v >> 13u)) * 2246822519u;
    return f32(v >> 8u) / 16777216.0;
}

fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = p - i;
    let e = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i), hash21(i + vec2f(1.0, 0.0)), e.x),
        mix(hash21(i + vec2f(0.0, 1.0)), hash21(i + vec2f(1.0, 1.0)), e.x),
        e.y,
    );
}

fn fbm2(p0: vec2f) -> f32 {
    var s = 0.0;
    var a = 0.54;
    var p = p0;
    let m = mat2x2f(0.80, 0.60, -0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s = s + a * vnoise2(p);
        p = m * p * 2.04 + vec2f(11.3, -7.8);
        a = a * 0.48;
    }
    return s;
}

fn toToothSpace(p: vec3f) -> vec3f {
    var q = p - vec3f(0.0, 0.62, 0.0);
    let yz = rot2(0.06) * q.yz;
    q = vec3f(q.x, yz.x, yz.y);
    let xz = rot2(-0.14) * q.xz;
    q = vec3f(xz.x, q.y, xz.y);
    return q;
}

fn cejHeight(q: vec3f) -> f32 {
    let ang = atan2(q.z, q.x + 1e-7);
    return 0.015 + 0.068 * cos(2.0 * ang) + 0.010 * sin(ang);
}

fn toothOuterSDF(q: vec3f) -> f32 {
    let t = sat((q.y + 0.04) / 0.96);

    let wRoot = mix(0.165, 0.245, smoothstep(-0.28, 0.02, q.y));
    let wCrown = mix(0.245, 0.365, smoothstep(0.0, 0.62, t))
               * (1.0 - 0.06 * smoothstep(0.72, 1.0, t));
    let halfW = select(wCrown, wRoot, q.y < 0.0);

    let xBias = 0.014 * smoothstep(0.35, 1.0, t);
    let qx = q.x + xBias;

    let dRoot = mix(0.155, 0.235, smoothstep(-0.28, 0.02, q.y));
    let dCrown = mix(0.245, 0.056, safePow(t, 1.28))
               + 0.036 * exp(-sq((t - 0.16) / 0.17));
    let halfD = select(dCrown, dRoot, q.y < 0.0);

    let zCenter = 0.032 * sin(t * PI) - 0.022 * t * t;
    let qz = q.z - zCenter;

    let lingualTaper = mix(1.0, 0.84, smoothstep(0.0, -halfD, qz) * smoothstep(-0.02, 0.55, t));
    let uv = vec2f(qx / max(halfW * lingualTaper, 0.04), qz / max(halfD, 0.035));

    let sqPow = mix(2.05, 2.75, smoothstep(0.15, 0.85, t));
    let rNorm = safePow(safePow(abs(uv.x), sqPow) + safePow(abs(uv.y), sqPow), 1.0 / sqPow);
    var dRad = (rNorm - 1.0) * min(halfW * lingualTaper, halfD) * 0.86;

    let fossaMask = smoothstep(0.0, -0.04, qz)
                  * smoothstep(0.24, 0.42, t) * (1.0 - smoothstep(0.84, 0.96, t))
                  * exp(-sq(qx / max(halfW * 0.58, 0.05)));
    dRad = dRad + 0.042 * fossaMask;

    let labialMask = smoothstep(0.02, 0.09, qz) * smoothstep(0.08, 0.28, t) * (1.0 - smoothstep(0.90, 1.0, t));
    let lobes = 0.0068 * cos(qx * 16.5) * exp(-sq(qx / 0.30));
    dRad = dRad - lobes * labialMask;

    let cejY = cejHeight(q);
    let enamelStep = 0.0075 * smoothstep(cejY - 0.025, cejY + 0.028, q.y);
    dRad = dRad - enamelStep;

    let incisalArc = 0.915 - 0.032 * sq(qx / 0.34) - 0.018 * smoothstep(0.05, 0.34, qx);
    let dTop = q.y - incisalArc;
    let dBot = -0.26 - q.y;

    var dShell = smax(dRad, max(dTop, dBot), 0.042);

    let aboveCEJ = q.y - cejY;
    let periMask = smoothstep(0.025, 0.11, aboveCEJ)
                 * (1.0 - smoothstep(0.68, 0.86, aboveCEJ))
                 * smoothstep(-0.02, 0.08, qz);
    if (periMask > 0.001) {
        let periY = max(q.y - 0.020 * sq(q.x / 0.34), 0.0);
        let phase = periY * 72.0 + 7.5 * safePow(periY, 0.65);
        let ridge = sin(phase);
        let modW = 0.80 + 0.20 * sin(periY * 17.0 + 1.1);
        dShell = dShell - 0.00038 * ridge * modW * periMask;
    }

    return dShell;
}

fn dentinCoreSDF(q: vec3f) -> f32 {
    let cejY = cejHeight(q);
    let aboveCEJ = max(q.y - cejY, 0.0);
    let t = sat(aboveCEJ / 0.90);
    let enamelThick = mix(0.004, 0.064, smoothstep(0.0, 0.35, t))
                    + 0.042 * smoothstep(0.55, 1.0, t);

    let mamWave = 0.022 * (0.5 + 0.5 * cos(q.x * 23.0)) * exp(-sq(q.x / 0.28));
    let dOuter = toothOuterSDF(q);
    let dIncisalCut = q.y - (0.785 - 0.028 * sq(q.x / 0.32) + mamWave);

    let inset = select(enamelThick, 0.008, q.y < cejY);
    return smax(dOuter + inset, dIncisalCut, 0.030);
}

fn pulpChamberSDF(q: vec3f) -> f32 {
    let hornSep = 0.095;
    let hornBoost = 0.055 * exp(-sq((abs(q.x) - hornSep) / 0.048));
    let topY = 0.42 + hornBoost;

    let uu = sat((q.y + 0.22) / 0.68);
    let rx = mix(0.030, 0.132, smoothstep(0.18, 0.78, uu)) * (1.0 - 0.18 * smoothstep(0.82, 1.0, uu));
    let rz = mix(0.030, 0.072, smoothstep(0.18, 0.72, uu)) * (1.0 - 0.35 * smoothstep(0.75, 1.0, uu));

    let zOff = 0.012 * sin(uu * PI);
    let r = vec2f(q.x / max(rx, 0.02), (q.z - zOff) / max(rz, 0.02));
    let dRad = (length(r) - 1.0) * min(rx, rz);
    let dCap = max(q.y - topY, -0.24 - q.y);
    return smax(dRad, dCap, 0.022);
}

fn cutawayPlaneX() -> f32 {
    let op = sat(u.open);
    return mix(0.55, -0.012, smoothstep(0.0, 1.0, op));
}

fn standSDF(p: vec3f) -> vec2f {
    let r = length(p.xz);
    var dBase = max(r - 0.50, max(p.y - 0.072, -p.y));
    dBase = smax(dBase, (r + p.y * 1.4) - 0.585, 0.008);

    let stemR = mix(0.205, 0.148, sat((p.y - 0.07) / 0.27));
    let dStem = max(r - stemR, max(p.y - 0.345, 0.055 - p.y));
    let dBody = smin(dBase, dStem, 0.016);

    var dCollar = max(r - 0.172, max(p.y - 0.410, 0.338 - p.y));
    dCollar = smax(dCollar, abs(p.y - 0.374) + (r - 0.164) * 0.65 - 0.044, 0.005);

    if (dCollar < dBody) { return vec2f(dCollar, MAT_STAND_RING); }
    return vec2f(dBody, MAT_STAND_BASE);
}

fn mapDist(p: vec3f) -> f32 {
    let bp = abs(p - vec3f(0.0, 0.80, 0.0)) - vec3f(0.66, 0.86, 0.66);
    let boxLB = length(max(bp, vec3f(0.0))) + min(max(bp.x, max(bp.y, bp.z)), 0.0);
    if (boxLB > 0.25) { return boxLB; }

    let st = standSDF(p);

    let q = toToothSpace(p);
    var dTooth = toothOuterSDF(q);

    if (u.open > 0.01) {
        let cutX = cutawayPlaneX();
        let dCutPlane = q.x - cutX;
        dTooth = smax(dTooth, dCutPlane, 0.004);
        let dPulp = pulpChamberSDF(q);
        dTooth = smax(dTooth, -dPulp, 0.006);
    }

    return min(st.x, dTooth * 0.82);
}

fn classifyMat(p: vec3f) -> f32 {
    let st = standSDF(p);
    let q = toToothSpace(p);
    let dOuter = toothOuterSDF(q);
    var dTooth = dOuter;
    var dCutPlane = -10.0;
    var dPulp = 10.0;

    if (u.open > 0.01) {
        let cutX = cutawayPlaneX();
        dCutPlane = q.x - cutX;
        dTooth = smax(dOuter, dCutPlane, 0.004);
        dPulp = pulpChamberSDF(q);
        dTooth = smax(dTooth, -dPulp, 0.006);
    }

    if (st.x < dTooth * 0.82 + 0.001) { return st.y; }

    if (u.open > 0.01) {
        if (-dPulp > max(dOuter, dCutPlane) - 0.004) { return MAT_PULP; }
        if (dCutPlane > dOuter - 0.004) {
            let dDent = dentinCoreSDF(q);
            let cejY = cejHeight(q);
            return select(MAT_CUT_DENTIN, MAT_CUT_ENAMEL, dDent > 0.0 && q.y > cejY);
        }
    }

    let cejY = cejHeight(q);
    return select(MAT_ROOT, MAT_ENAMEL, q.y >= cejY);
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0011;
    let k = vec2f(1.0, -1.0);
    return safeNorm(
        k.xyy * mapDist(p + k.xyy * e) +
        k.yyx * mapDist(p + k.yyx * e) +
        k.yxy * mapDist(p + k.yxy * e) +
        k.xxx * mapDist(p + k.xxx * e),
    );
}

fn traceScene(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var t = 0.004;
    for (var i: i32 = 0; i < 168; i = i + 1) {
        let d = mapDist(ro + rd * t);
        if (d < 0.00048) { return t; }
        t = t + max(0.00045, d * 0.88);
        if (t > tMax) { break; }
    }
    return -1.0;
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var res = 1.0;
    var t = 0.014;
    for (var i: i32 = 0; i < 36; i = i + 1) {
        let h = mapDist(ro + rd * t);
        res = min(res, clamp(6.0 * h / max(t, 0.01), 0.04, 1.0));
        if (res < 0.045) { break; }
        t = t + clamp(h * 0.85, 0.010, 0.16);
        if (t > tMax) { break; }
    }
    return res;
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 4; i = i + 1) {
        let h = 0.016 * f32(i * i);
        let d = mapDist(p + n * h);
        occ = occ + max(0.0, h - d) * sca;
        sca = sca * 0.65;
    }
    return clamp(1.0 - 2.7 * occ, 0.16, 1.0);
}

fn benchContactShadow(p: vec3f, lDir: vec3f) -> f32 {
    let r = length(p.xz);
    let baseContact = smoothstep(0.46, 0.64, r);
    let raySh = calcSoftShadow(p + vec3f(0.0, 0.008, 0.0), lDir, 3.2);
    return mix(0.20, 1.0, (0.35 * baseContact + 0.65) * (0.28 + 0.72 * raySh));
}

fn studioEnv(d: vec3f, p: vec3f, rough: f32) -> vec3f {
    let bg = mix(vec3f(0.036, 0.040, 0.048), vec3f(0.20, 0.23, 0.27), smoothstep(-0.22, 0.78, d.y));
    let a = safeNorm(d + vec3f(0.06 * p.x, 0.03 * p.y, 0.06 * p.z));
    let uv = a.xz / max(0.14, a.y);
    let blur = 0.055 + rough * 0.82;

    let keyBox = 1.0 - smoothstep(-blur, blur, max(abs(uv.x + 0.56) - 0.52, abs(uv.y + 0.22) - 0.72));
    let rimStrip = 1.0 - smoothstep(-blur, blur, max(abs(uv.x - 1.18) - 0.16, abs(uv.y - 0.12) - 1.42));
    let negFlag = 1.0 - smoothstep(-blur, blur, max(abs(uv.y - 1.38) - 0.30, abs(uv.x - 0.15) - 1.55));
    let above = smoothstep(0.04, 0.22, a.y);

    let az = atan2(a.z, a.x + 1e-7);
    let leftStrip = exp(-sq((az + 1.15) / (0.11 + rough * 0.48)))
                  * smoothstep(-0.35, 0.02, a.y) * (1.0 - smoothstep(0.45, 0.82, a.y));
    let rightStrip = exp(-sq((az - 0.65) / (0.14 + rough * 0.52)))
                   * smoothstep(-0.28, 0.06, a.y) * (1.0 - smoothstep(0.48, 0.84, a.y));
    let backPanel = exp(-sq((az - 2.65) / (0.26 + rough * 0.56)))
                  * smoothstep(-0.18, 0.12, a.y) * (1.0 - smoothstep(0.55, 0.86, a.y));

    if (u.light_mode == 1) {
        var col = bg * (1.0 - 0.82 * negFlag * above);
        col = col + above * (vec3f(1.22) * keyBox + vec3f(0.88) * rimStrip);
        col = col + vec3f(0.85) * leftStrip + vec3f(0.58) * rightStrip;
        return vec3f(dot(col, vec3f(0.299, 0.587, 0.114)));
    }
    if (u.light_mode == 2) {
        var col = bg * 0.55 * (1.0 - 0.84 * negFlag * above);
        col = col + vec3f(2.65, 2.38, 2.05) * leftStrip + vec3f(0.65, 0.78, 0.96) * rightStrip;
        col = col + above * vec3f(0.42, 0.45, 0.50) * keyBox;
        return col;
    }
    if (u.light_mode == 3) {
        var col = bg * 0.42 * (1.0 - 0.76 * negFlag * above);
        col = col + vec3f(3.10, 2.65, 2.15) * backPanel + vec3f(0.70, 0.84, 1.06) * rightStrip;
        col = col + above * (vec3f(0.35, 0.40, 0.46) * keyBox + vec3f(1.90, 1.72, 1.50) * rimStrip);
        return col;
    }

    var col = bg * (1.0 - 0.86 * negFlag * above);
    col = col + above * (vec3f(1.42, 1.38, 1.32) * keyBox + vec3f(0.98, 1.15, 1.42) * rimStrip);
    col = col + vec3f(1.12, 1.09, 1.04) * leftStrip + vec3f(0.72, 0.82, 0.96) * rightStrip;
    col = col + vec3f(0.82, 0.75, 0.66) * backPanel;
    return col;
}

fn ggxSpec(n: vec3f, v: vec3f, l: vec3f, rough: f32) -> f32 {
    let h = safeNorm(v + l);
    let ndl = max(dot(n, l), 0.0);
    let ndv = max(dot(n, v), 0.01);
    let ndh = max(dot(n, h), 0.0);
    let a2 = max(0.0012, sq(sq(rough)));
    let denom = PI * sq(ndh * ndh * (a2 - 1.0) + 1.0);
    return min(6.0, (a2 / max(denom, 1e-5)) * ndl / (4.0 * (ndl + 0.12) * (ndv + 0.12)));
}

fn enamelMicroHeight(q: vec3f, fw: f32) -> f32 {
    let cejY = cejHeight(q);
    let aboveCEJ = max(q.y - cejY, 0.0);
    let mask = smoothstep(0.01, 0.07, aboveCEJ) * (1.0 - smoothstep(0.76, 0.90, aboveCEJ));
    if (mask <= 0.001) { return 0.0; }

    let periY = max(q.y - 0.020 * sq(q.x / 0.34), 0.0);
    let ph1 = periY * 148.0 + 14.0 * safePow(periY, 0.62) + 0.40 * vnoise2(vec2f(q.x * 10.0, periY * 14.0));
    let f1 = 1.0 - smoothstep(0.18, 0.95, fw * 140.0);
    var h = sin(ph1) * 0.55 * f1;

    let f2 = 1.0 - smoothstep(0.12, 0.75, fw * 240.0);
    h = h + (vnoise2(vec2f(q.x * 95.0, periY * 24.0)) - 0.5) * 0.25 * f2;
    return h * mask;
}

fn perturbEnamelNormal(p: vec3f, q: vec3f, n: vec3f, rayT: f32, focal: f32) -> vec3f {
    let fwRaw = min(length(fwidth(q.xy)), 0.06);
    let fw = max(fwRaw, rayT / max(focal * min(u.res.x, u.res.y), 1.0));
    let eps = max(0.0012, fw * 0.65);

    let h0 = enamelMicroHeight(q, fw);
    let hx = enamelMicroHeight(q + vec3f(eps, 0.0, 0.0), fw);
    let hy = enamelMicroHeight(q + vec3f(0.0, eps, 0.0), fw);

    var grad = vec3f((hx - h0) / eps, (hy - h0) / eps, 0.0) * 0.00032;
    grad = grad - n * dot(grad, n);
    return safeNorm(n - grad);
}

struct Lights {
    lKey: vec3f,
    keyCol: vec3f,
    lFill: vec3f,
    fillCol: vec3f,
    lRim: vec3f,
    rimCol: vec3f,
};

fn getLights(p: vec3f) -> Lights {
    var r: Lights;
    if (u.light_mode == 1) {
        r.lKey = safeNorm(vec3f(-2.1, 3.8, 2.4) - 0.16 * p);
        r.keyCol = vec3f(0.86);
        r.lFill = safeNorm(vec3f(2.8, 1.8, 1.4));
        r.fillCol = vec3f(0.24);
        r.lRim = safeNorm(vec3f(0.6, 2.0, -3.2));
        r.rimCol = vec3f(0.28);
    } else if (u.light_mode == 2) {
        r.lKey = safeNorm(vec3f(-3.8, 1.15, 0.95) - 0.12 * p);
        r.keyCol = vec3f(1.72, 1.56, 1.38);
        r.lFill = safeNorm(vec3f(2.5, 1.5, 1.9));
        r.fillCol = vec3f(0.22, 0.26, 0.32);
        r.lRim = safeNorm(vec3f(1.3, 1.2, -2.6));
        r.rimCol = vec3f(0.42, 0.48, 0.58);
    } else if (u.light_mode == 3) {
        r.lKey = safeNorm(vec3f(0.15, 1.45, -3.6) - 0.14 * p);
        r.keyCol = vec3f(1.98, 1.70, 1.38);
        r.lFill = safeNorm(vec3f(-2.0, 2.2, 2.7));
        r.fillCol = vec3f(0.30, 0.37, 0.48);
        r.lRim = safeNorm(vec3f(2.4, 1.6, -1.9));
        r.rimCol = vec3f(0.78, 0.72, 0.64);
    } else {
        r.lKey = safeNorm(vec3f(-2.3, 3.5, 2.4) - 0.18 * p);
        r.keyCol = vec3f(0.95, 0.91, 0.86);
        r.lFill = safeNorm(vec3f(2.7, 1.9, 1.1) - 0.14 * p);
        r.fillCol = vec3f(0.24, 0.29, 0.36);
        r.lRim = safeNorm(vec3f(0.75, 1.85, -3.1));
        r.rimCol = vec3f(0.42, 0.46, 0.54);
    }
    return r;
}

fn shadeObject(p: vec3f, n: vec3f, rd: vec3f, matId: f32, rayT: f32, focal: f32) -> vec3f {
    let q = toToothSpace(p);
    let v = -rd;
    let rig = getLights(p);
    let lKey = rig.lKey;
    let keyCol = rig.keyCol;
    let lFill = rig.lFill;
    let fillCol = rig.fillCol;
    let lRim = rig.lRim;
    let rimCol = rig.rimCol;

    let shKey = calcSoftShadow(p + n * 0.004, lKey, 2.8);
    let ao = calcAO(p, n);

    var albedo = vec3f(0.55);
    var roughBase = 0.24;
    var roughCoat = 0.055;
    var coatWeight = 0.0;
    var metal = 0.0;
    var f0 = 0.04;
    var sssAmt = 0.0;
    var sssTint = vec3f(1.0, 0.76, 0.42);
    var Ns = n;

    if (matId == MAT_ENAMEL) {
        Ns = perturbEnamelNormal(p, q, n, rayT, focal);

        let cejY = cejHeight(q);
        let aboveCEJ = max(q.y - cejY, 0.0);
        let tCrown = sat(aboveCEJ / 0.88);

        let dDent = max(dentinCoreSDF(q), 0.0);
        let incisalZone = smoothstep(0.64, 0.88, tCrown) * smoothstep(0.025, 0.092, dDent);
        let incisalHalo = exp(-sq((tCrown - 0.962) / 0.045)) * smoothstep(0.025, 0.085, dDent);

        let dentinCoreCol = mix(vec3f(0.65, 0.45, 0.20), vec3f(0.74, 0.60, 0.36), smoothstep(0.0, 0.55, tCrown));
        let enamelScatter = vec3f(0.68, 0.67, 0.64);
        let T_enamel = exp(-dDent * vec3f(8.5, 12.5, 18.0));
        var crownCol = mix(enamelScatter, dentinCoreCol, T_enamel * 0.94);

        let opalBlue = vec3f(0.32, 0.43, 0.56);
        crownCol = mix(crownCol, opalBlue, 0.72 * incisalZone);

        let amberHalo = vec3f(0.88, 0.56, 0.22);
        crownCol = mix(crownCol, amberHalo, 0.62 * incisalHalo);

        let minVar = fbm2(vec2f(q.x * 9.0, q.y * 7.5));
        crownCol = crownCol * mix(0.95, 1.04, minVar);

        albedo = crownCol;
        roughBase = 0.20;
        roughCoat = 0.044;
        coatWeight = 0.82;
        f0 = 0.056;
        sssAmt = mix(0.42, 0.76, incisalZone);
        sssTint = mix(vec3f(1.0, 0.74, 0.36), vec3f(0.96, 0.64, 0.28), incisalZone);
    } else if (matId == MAT_ROOT) {
        let grain = fbm2(vec2f(atan2(q.z, q.x + 1e-7) * 5.0, q.y * 22.0));
        albedo = mix(vec3f(0.68, 0.55, 0.36), vec3f(0.77, 0.65, 0.45), grain);
        roughBase = 0.52;
        roughCoat = 0.24;
        coatWeight = 0.12;
        f0 = 0.032;
        sssAmt = 0.30;
        sssTint = vec3f(0.96, 0.68, 0.34);
    } else if (matId == MAT_CUT_ENAMEL) {
        let cejY = cejHeight(q);
        let dDent = max(dentinCoreSDF(q), 0.0);
        let retzius = 0.5 + 0.5 * sin((q.y - cejY) * 52.0 - dDent * 95.0);
        albedo = mix(vec3f(0.74, 0.79, 0.84), vec3f(0.89, 0.89, 0.87), 0.55 + 0.45 * retzius);
        let dejLine = exp(-sq(dDent / 0.008));
        albedo = mix(albedo, vec3f(0.95, 0.88, 0.72), 0.35 * dejLine);
        roughBase = 0.16;
        roughCoat = 0.05;
        coatWeight = 0.65;
        f0 = 0.055;
        sssAmt = 0.55;
        sssTint = vec3f(0.86, 0.88, 0.94);
    } else if (matId == MAT_CUT_DENTIN) {
        let ang = atan2(q.y - 0.18, q.z + 1e-7);
        let tubules = 0.5 + 0.5 * sin(ang * 44.0 + 3.0 * vnoise2(q.yz * 18.0));
        let distPulp = max(pulpChamberSDF(q), 0.0);
        let innerDent = vec3f(0.78, 0.54, 0.24);
        let outerDent = vec3f(0.89, 0.73, 0.42);
        albedo = mix(innerDent, outerDent, smoothstep(0.0, 0.14, distPulp));
        albedo = albedo * mix(0.92, 1.05, tubules);
        roughBase = 0.34;
        roughCoat = 0.14;
        coatWeight = 0.28;
        f0 = 0.04;
        sssAmt = 0.48;
        sssTint = vec3f(1.0, 0.68, 0.26);
    } else if (matId == MAT_PULP) {
        let vasc = fbm2(q.yz * 28.0 + vec2f(4.2, -2.1));
        albedo = mix(vec3f(0.38, 0.075, 0.085), vec3f(0.64, 0.18, 0.19), vasc);
        roughBase = 0.22;
        roughCoat = 0.07;
        coatWeight = 0.55;
        f0 = 0.042;
        sssAmt = 0.36;
        sssTint = vec3f(0.95, 0.18, 0.16);
    } else if (matId == MAT_STAND_RING) {
        let brush = hash31(vec3f(p.x * 40.0, p.y * 360.0, p.z * 40.0)) - 0.5;
        albedo = vec3f(0.56, 0.54, 0.51) * (1.0 + 0.04 * brush);
        roughBase = 0.26;
        metal = 0.85;
        f0 = 0.55;
    } else {
        let grain = hash31(p * 260.0) - 0.5;
        albedo = vec3f(0.11, 0.12, 0.135) * (1.0 + 0.04 * grain);
        roughBase = 0.42;
        metal = 0.28;
        f0 = 0.05;
    }

    if (u.light_mode == 1) {
        let lum = dot(albedo, vec3f(0.299, 0.587, 0.114));
        if (matId >= MAT_STAND_BASE) {
            albedo = vec3f(mix(0.16, 0.34, sat(lum)));
        } else {
            albedo = vec3f(mix(0.32, 0.48, sat(lum * 1.25)));
        }
        sssTint = vec3f(0.88);
        sssAmt = sssAmt * 0.20;
        metal = metal * 0.35;
    }

    let ndlKey = dot(Ns, lKey);
    let ndlFill = max(dot(Ns, lFill), 0.0);
    let ndlRim = max(dot(Ns, lRim), 0.0);
    let diffKey = max(ndlKey, 0.0);

    let wrapKey = sat((ndlKey + 0.45) / 1.45);
    let sssTerm = sssAmt * sssTint * keyCol * (0.20 * sq(wrapKey) * (0.35 + 0.65 * shKey));

    let backDot = sat(dot(-lKey, v));
    let fresnelRim = safePow(1.0 - sat(dot(Ns, v)), 2.8);
    let backBoost = select(0.28, 1.65, u.light_mode == 3);
    let probeD = mapDist(p - lKey * 0.18);
    let thinness = sat(1.0 + probeD * 5.2);
    let backSSS = sssAmt * sssTint * keyCol * backBoost
                * (0.28 + 0.72 * backDot) * (0.35 + 0.65 * fresnelRim) * (0.35 + 0.65 * thinness);

    let diff = albedo * (1.0 - 0.85 * metal) * (
        keyCol * (diffKey * shKey) +
        fillCol * (0.45 + 0.55 * ndlFill) +
        rimCol * (0.42 * ndlRim) +
        vec3f(0.08, 0.088, 0.10) * (0.55 + 0.45 * Ns.y)
    );

    let cosI = sat(dot(Ns, v));
    let F0vec = mix(vec3f(f0), albedo, metal);
    let F = F0vec + (vec3f(1.0) - F0vec) * safePow(1.0 - cosI, 5.0);
    let Fcoat = 0.048 + 0.952 * safePow(1.0 - cosI, 5.0);

    let refl = reflect(rd, Ns);
    let envBase = studioEnv(refl, p, roughBase);
    let envCoat = studioEnv(refl, p, roughCoat);

    let specBaseKey = ggxSpec(Ns, v, lKey, roughBase);
    let specCoatKey = ggxSpec(Ns, v, lKey, roughCoat);
    let specCoatRim = ggxSpec(Ns, v, lRim, roughCoat);

    let specDirect = F * keyCol * specBaseKey * shKey
                   + coatWeight * (0.28 + 0.72 * Fcoat) * (keyCol * specCoatKey * shKey + rimCol * specCoatRim * 0.75);
    let specEnv = (F * envBase + coatWeight * Fcoat * envCoat * 0.85) * (0.58 + 0.42 * shKey);

    var col = ao * (diff + sssTerm + backSSS) + specDirect + specEnv * ao;

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.299, 0.587, 0.114)));
    }
    return max(col, vec3f(0.0));
}

fn shadeBench(p: vec3f, rd: vec3f) -> vec3f {
    let rig = getLights(p);
    let lKey = rig.lKey;
    let keyCol = rig.keyCol;
    let fillCol = rig.fillCol;

    let grain = hash31(p * 220.0) - 0.5;
    var base = select(vec3f(0.17, 0.185, 0.205), vec3f(0.23), u.light_mode == 1);
    base = base * (1.0 + 0.024 * grain);

    let sh = benchContactShadow(p, lKey);
    let pool = 0.40 + 0.68 * exp(-0.18 * dot(p.xz - vec2f(-0.20, 0.15), p.xz - vec2f(-0.20, 0.15)));
    let ndl = max(lKey.y, 0.08);
    let diff = base * (keyCol * ndl * (0.26 + 0.74 * sh) + fillCol * 0.34 + vec3f(0.11)) * pool;

    let refl = reflect(rd, vec3f(0.0, 1.0, 0.0));
    let F = 0.024 + 0.976 * safePow(1.0 - sat(-rd.y), 5.0);
    let env = studioEnv(refl, p, 0.64) * F * 0.34 * sh;

    var col = diff + env;
    let fog = smoothstep(3.0, 11.0, length(p.xz));
    let bg = select(vec3f(0.072, 0.080, 0.094), vec3f(0.105), u.light_mode == 1);
    col = mix(col, bg, fog);

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.299, 0.587, 0.114)));
    }
    return max(col, vec3f(0.0));
}

struct Camera {
    eye: vec3f,
    tgt: vec3f,
    focal: f32,
};

fn getCamera() -> Camera {
    let drift = select(0.0, 0.045 * sin(u.time * 0.45), u.time > 0.0);
    var c: Camera;
    if (u.cam_mode == 1) {
        c.eye = vec3f(0.26 + drift * 0.35, 1.24, 1.28);
        c.tgt = vec3f(0.01, 1.15, 0.06);
        c.focal = 4.65;
    } else {
        c.eye = vec3f(0.72 + drift, 1.44, 2.52);
        c.tgt = vec3f(0.0, 0.80, 0.0);
        c.focal = 3.15;
    }
    return c;
}

fn acesToneMap(x0: vec3f) -> vec3f {
    let x = max(x0, vec3f(0.0));
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + e, vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

fn renderSample(offset: vec2f, fc: vec2f) -> vec3f {
    let cam = getCamera();
    let eye = cam.eye;
    let look = cam.tgt;
    let focal = cam.focal;

    let fwd = safeNorm(look - eye);
    let right = safeNorm(cross(fwd, vec3f(0.0, 1.0, 0.0)));
    let up = cross(right, fwd);

    let res = max(u.res, vec2f(1.0));
    let uv = (2.0 * (fc + offset) - res) / max(1.0, min(res.y, res.x * 0.75));
    let rd = safeNorm(focal * fwd + uv.x * right + uv.y * up);

    var benchT = FAR;
    if (rd.y < -0.001) { benchT = min(FAR, -eye.y / rd.y); }
    let hitT = traceScene(eye, rd, benchT);

    if (hitT > 0.0) {
        let p = eye + rd * hitT;
        let n = calcNormal(p);
        let matId = classifyMat(p);
        return shadeObject(p, n, rd, matId, hitT, focal);
    }

    if (benchT < FAR) {
        let p = eye + rd * benchT;
        return shadeBench(p, rd);
    }

    let bgLow = select(vec3f(0.072, 0.080, 0.094), vec3f(0.105), u.light_mode == 1);
    let bgHigh = select(vec3f(0.036, 0.042, 0.052), vec3f(0.055), u.light_mode == 1);
    return mix(bgLow, bgHigh, smoothstep(0.0, 0.45, rd.y));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let c0 = renderSample(vec2f(-0.24, 0.18), fc);
    let c1 = renderSample(vec2f(0.24, -0.18), fc);
    var lin = 0.5 * (c0 + c1);

    let q = frag_coord.xy / max(u.res, vec2f(1.0)) - 0.5;
    lin = lin * (1.0 - 0.16 * dot(q, q));

    let mapped = acesToneMap(lin * 0.88);
    var srgb = pow(max(mapped, vec3f(0.0)), vec3f(1.0 / 2.2));
    srgb = clamp(srgb, vec3f(0.0), vec3f(1.0));
    if (u.light_mode == 1) {
        srgb = vec3f(dot(srgb, vec3f(0.2126, 0.7152, 0.0722)));
    }
    return vec4f(srgb, 1.0);
}
