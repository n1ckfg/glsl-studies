// Thermal schlieren mirage plume. Ported from thermal/lib/07_thermal_schlieren_mirage_plume.glsl.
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

fn noise3(p: vec3f) -> f32 {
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

fn fbm3(p_in: vec3f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let rot = mat3x3f(
        0.00, 0.80, 0.60,
        -0.80, 0.36, -0.48,
        -0.60, -0.48, 0.64
    );
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise3(p);
        p = rot * p * 2.03 + vec3f(17.1, 31.7, 11.3);
        a = a * 0.5;
    }
    return v;
}

fn sdCylinder(p: vec3f, r: f32, h: f32) -> f32 {
    let d = abs(vec2f(length(p.xz), p.y)) - vec2f(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdRoundCylinder(p: vec3f, r: f32, rad: f32, h: f32) -> f32 {
    let d = vec2f(length(p.xz) - r + rad, abs(p.y) - h + rad);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))) - rad;
}

fn sdBox(p: vec3f, b: vec3f) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn sdTorus(p: vec3f, t: vec2f) -> f32 {
    let q = vec2f(length(p.xz) - t.x, p.y);
    return length(q) - t.y;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn thermalTemp(p: vec3f) -> f32 {
    let h = p.y - 0.53;
    if (h < -0.06 || h > 2.20) { return 0.0; }

    let r = length(p.xz);
    let plumeRad = 0.42 + 0.24 * smoothstep(0.0, 1.65, h);
    let radialEnv = exp(-1.85 * (r * r) / (plumeRad * plumeRad));
    let vertEnv = smoothstep(-0.04, 0.09, h) * exp(-0.48 * max(h, 0.0));

    let env = radialEnv * vertEnv;
    if (env < 0.002) { return 0.0; }

    let speed = mix(0.65, 1.15, u.open);
    let tt = u.time * speed;

    let swayX = 0.065 * sin(h * 2.6 - tt * 1.45) * smoothstep(0.05, 0.9, h);
    let swayZ = 0.055 * cos(h * 2.3 - tt * 1.25 + 1.1) * smoothstep(0.05, 0.9, h);
    let q = p - vec3f(swayX, 0.0, swayZ);

    let adv1 = vec3f(q.x * 2.35, q.y * 1.65 - tt * 1.35, q.z * 2.35);
    let n1 = fbm3(adv1);

    let warp = vec3f(
        noise3(adv1 * 1.4 + vec3f(3.1, -tt * 0.6, 5.7)) - 0.5,
        noise3(adv1 * 1.4 + vec3f(9.2, -tt * 0.8, 1.3)) - 0.5,
        noise3(adv1 * 1.4 + vec3f(4.8, -tt * 0.5, 8.4)) - 0.5
    );
    let adv2 = vec3f(q.x * 4.4, q.y * 3.1 - tt * 2.25, q.z * 4.4) + warp * 1.35;
    let n2 = fbm3(adv2);

    let wave = 0.5 + 0.5 * sin(q.y * 9.5 - tt * 5.2 + n1 * 5.4 + r * 3.2);
    let turb = mix(n1, n2, 0.52) * 0.78 + wave * 0.22;

    let filament = smoothstep(0.18, 0.88, turb);
    return env * (0.28 + 1.05 * filament);
}

fn thermalGradN(p: vec3f) -> vec3f {
    let e = 0.032;
    let k = vec2f(1.0, -1.0);
    let gT = (
        k.xyy * thermalTemp(p + k.xyy * e) +
        k.yyx * thermalTemp(p + k.yyx * e) +
        k.yxy * thermalTemp(p + k.yxy * e) +
        k.xxx * thermalTemp(p + k.xxx * e)
    ) / (4.0 * e);
    return -gT;
}

fn opU(a: vec2f, b: vec2f) -> vec2f {
    return select(b, a, a.x < b.x);
}

fn mapHeroMat(p: vec3f) -> vec2f {
    var res = vec2f(1e5, 0.0);

    {
        let ang = atan2(p.z, p.x);
        let sec = floor(ang / (TAU / 3.0) + 0.5) * (TAU / 3.0);
        let cs = cos(sec);
        let sn = sin(sec);
        let fp = mat2x2f(cs, sn, -sn, cs) * p.xz;
        let qf = vec3f(fp.x - 0.44, p.y - 0.022, fp.y);
        let dFoot = sdRoundCylinder(qf, 0.068, 0.008, 0.022);
        res = opU(res, vec2f(dFoot, 2.0));
    }

    {
        let dBaseRaw = sdRoundCylinder(p - vec3f(0.0, 0.100, 0.0), 0.54, 0.018, 0.078);
        let pd = p - vec3f(0.0, 0.10, 0.535);
        let dDial = sdRoundCylinder(pd.xzy, 0.036, 0.006, 0.022);
        let dBase = min(dBaseRaw, dDial);
        res = opU(res, vec2f(dBase, 1.0));
    }

    {
        let dCollar = sdRoundCylinder(p - vec3f(0.0, 0.195, 0.0), 0.495, 0.008, 0.022);
        res = opU(res, vec2f(dCollar, 2.0));
    }

    {
        var dIron = sdRoundCylinder(p - vec3f(0.0, 0.382, 0.0), 0.455, 0.016, 0.173);

        let slotOuter = sdCylinder(p - vec3f(0.0, 0.340, 0.0), 0.475, 0.036);
        let slotInner = sdCylinder(p - vec3f(0.0, 0.340, 0.0), 0.365, 0.042);
        let slotCut = max(slotOuter, -slotInner);
        let ang = atan2(p.z, p.x);
        let postMask = abs(sin(1.5 * ang - 0.55));
        var bridgeCut = slotCut;
        if (postMask < 0.14) {
            bridgeCut = max(slotCut, 0.030 - postMask * 0.22);
        }
        dIron = max(dIron, -bridgeCut);

        let rTop = length(p.xz);
        if (p.y > 0.52 && rTop < 0.42) {
            let g1 = abs(rTop - 0.16);
            let g2 = abs(rTop - 0.29);
            let groove = min(g1, g2);
            let gDepth = 0.007 * smoothstep(0.014, 0.003, groove) * smoothstep(0.535, 0.555, p.y);
            dIron = dIron + gDepth;
        }

        if (dIron < 0.03) {
            let pebble = noise3(p * 42.0) * 0.0014;
            dIron = dIron - pebble;
        }

        res = opU(res, vec2f(dIron, 3.0));
    }

    {
        let dCore = sdCylinder(p - vec3f(0.0, 0.340, 0.0), 0.368, 0.035);
        res = opU(res, vec2f(dCore, 6.0));
    }

    {
        let ang = atan2(p.z, p.x);
        let rCoil = 0.408;
        let helixY = 0.006 * sin(ang * 28.0);
        let dCoil1 = sdTorus(p - vec3f(0.0, 0.326 + helixY, 0.0), vec2f(rCoil, 0.0105));
        let dCoil2 = sdTorus(p - vec3f(0.0, 0.354 - helixY, 0.0), vec2f(rCoil, 0.0105));
        let dCoil = min(dCoil1, dCoil2);
        res = opU(res, vec2f(dCoil, 4.0));
    }

    {
        let pb = p - vec3f(0.0, 1.12, -1.62);
        let dFrameOuter = sdBox(pb, vec3f(1.62, 1.00, 0.042)) - 0.008;
        let dFrameInner = sdBox(pb - vec3f(0.0, 0.0, 0.025), vec3f(1.52, 0.90, 0.040));
        var dFrame = max(dFrameOuter, -dFrameInner);

        let pp = vec3f(abs(p.x) - 1.48, p.y, p.z + 1.62);
        let dPost = sdRoundCylinder(pp - vec3f(0.0, 0.12, 0.0), 0.032, 0.005, 0.12);
        let dFootRail = sdBox(pp - vec3f(0.0, 0.016, 0.0), vec3f(0.065, 0.016, 0.14)) - 0.004;
        dFrame = min(dFrame, min(dPost, dFootRail));
        res = opU(res, vec2f(dFrame, 1.0));

        let dPanel = sdBox(pb - vec3f(0.0, 0.0, -0.004), vec3f(1.53, 0.91, 0.024));
        res = opU(res, vec2f(dPanel, 5.0));
    }

    return res;
}

fn mapHero(p: vec3f) -> f32 {
    return mapHeroMat(p).x;
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcNormalHero(p: vec3f) -> vec3f {
    let e = 0.0012;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * e) +
        k.yyx * mapHero(p + k.yyx * e) +
        k.yxy * mapHero(p + k.yxy * e) +
        k.xxx * mapHero(p + k.xxx * e)
    );
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + rd * t);
        if (h < 0.001) { return 0.0; }
        res = min(res, k * h / t);
        t = t + max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 5; i = i + 1) {
        let h = 0.025 * f32(i);
        let d = mapScene(p + n * h);
        occ = occ + (h - d) * sca;
        sca = sca * 0.65;
    }
    return clamp(1.0 - 2.6 * occ, 0.15, 1.0);
}

fn studioEnv(rd: vec3f) -> vec3f {
    let y = clamp(rd.y, -1.0, 1.0);
    var base = mix(vec3f(0.06, 0.065, 0.072), vec3f(0.14, 0.15, 0.165), smoothstep(-0.2, 0.85, y));

    if (u.light_mode == 2) {
        base = base * 0.65;
    } else if (u.light_mode == 3) {
        base = base * 0.50;
    }

    let topDir = normalize(vec3f(0.0, 1.0, 0.12));
    let topBox = smoothstep(0.62, 0.88, dot(rd, topDir));

    var keyDir = normalize(vec3f(-0.62, 0.56, 0.55));
    var keyCol = vec3f(1.00, 0.97, 0.93) * 1.45;
    if (u.light_mode == 1) {
        keyCol = vec3f(1.35);
    } else if (u.light_mode == 2) {
        keyDir = normalize(vec3f(0.92, 0.24, 0.30));
        keyCol = vec3f(1.00, 0.94, 0.86) * 1.95;
    } else if (u.light_mode == 3) {
        keyDir = normalize(vec3f(0.0, 0.42, -0.90));
        keyCol = vec3f(0.94, 0.97, 1.00) * 2.15;
    }
    let keyBox = smoothstep(0.76, 0.94, dot(rd, keyDir));

    let fillDir = normalize(vec3f(0.78, 0.36, 0.50));
    let fillCol = select(vec3f(0.62, 0.72, 0.86) * 0.78, vec3f(0.65), u.light_mode == 1);
    var fillBox = smoothstep(0.72, 0.92, dot(rd, fillDir));
    if (u.light_mode == 2) { fillBox = fillBox * 0.25; }

    let negFlagL = smoothstep(0.65, 0.92, dot(rd, normalize(vec3f(-0.95, 0.08, -0.25))));
    let negFlagR = smoothstep(0.65, 0.92, dot(rd, normalize(vec3f(0.95, 0.08, -0.25))));
    let negMask = 1.0 - 0.62 * max(negFlagL, negFlagR);

    var col = base * negMask;
    col = col + vec3f(0.95, 0.97, 1.0) * topBox * select(0.72, 0.95, u.light_mode == 3);
    col = col + keyCol * keyBox;
    col = col + fillCol * fillBox;

    return col;
}

fn evalOpticalBoard(xy: vec2f, dist: f32) -> vec3f {
    let uv = xy - vec2f(0.0, 1.12);

    let bAbs = abs(uv);
    let inBorder = (bAbs.x > 1.41 || bAbs.y > 0.81);
    if (inBorder) {
        let tickX = smoothstep(0.010, 0.003, abs(fract(uv.x * 5.0 + 0.5) - 0.5) / 5.0);
        let tickY = smoothstep(0.010, 0.003, abs(fract(uv.y * 5.0 + 0.5) - 0.5) / 5.0);
        let ticks = max(tickX * step(0.81, bAbs.y), tickY * step(1.41, bAbs.x));
        return mix(vec3f(0.76), vec3f(0.06), ticks * 0.85);
    }

    let aa = max(0.0035 * dist, 0.0025);

    let cellFreq = 7.5;
    let cf = fract(uv * cellFreq) - vec2f(0.5);
    let cx = smoothstep(-aa * cellFreq, aa * cellFreq, cf.x);
    let cy = smoothstep(-aa * cellFreq, aa * cellFreq, cf.y);
    let checker = mix(cx, 1.0 - cx, cy);

    let ronchiFreq = 22.5;
    let rf = sin(uv.x * ronchiFreq * PI);
    let ronchi = smoothstep(-aa * ronchiFreq * 2.2, aa * ronchiFreq * 2.2, rf);

    let horizFreq = 18.0;
    let hf = sin((uv.y + 0.12) * horizFreq * PI);
    let horizRonchi = smoothstep(-aa * horizFreq * 2.2, aa * horizFreq * 2.2, hf);

    let centerBlend = smoothstep(0.76, 0.68, abs(uv.x));
    let pattern = mix(mix(checker, ronchi, 0.55), mix(checker, horizRonchi, 0.45), centerBlend);

    return mix(vec3f(0.038), vec3f(0.84), pattern);
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / (PI * d * d + 1e-5);
}

fn G_SchlickGGX(NoV: f32, NoL: f32, r: f32) -> f32 {
    var k = (r + 1.0);
    k = (k * k) / 8.0;
    let gv = NoV / (NoV * (1.0 - k) + k + 1e-5);
    let gl = NoL / (NoL * (1.0 - k) + k + 1e-5);
    return gv * gl;
}

fn F_Schlick(cosT: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosT, 0.0, 1.0), 5.0);
}

fn shadeDirectLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, metal: f32, shadow: f32) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0 || shadow <= 0.001) { return vec3f(0.0); }

    let H = normalize(V + L);
    let NoV = max(dot(N, V), 0.001);
    let NoH = max(dot(N, H), 0.0);
    let HoV = max(dot(H, V), 0.0);

    let F0 = mix(vec3f(0.04), albedo, metal);
    let a = max(rough * rough, 0.004);
    let D = D_GGX(NoH, a);
    let G = G_SchlickGGX(NoV, NoL, rough);
    let F = F_Schlick(HoV, F0);

    let spec = (D * G * F) / (4.0 * NoV * NoL + 1e-4);
    let kD = (vec3f(1.0) - F) * (1.0 - metal);
    let diff = kD * albedo / PI;

    return (diff + spec) * lightCol * NoL * shadow;
}

struct TraceResult {
    hit: bool,
    pos: vec3f,
    rd: vec3f,
    dist: f32,
    schlierenX: f32,
    schlierenMag: f32,
    plumeHeat: f32,
};

fn intersectPlumeBounds(ro: vec3f, rd: vec3f) -> vec2f {
    let R = 0.98;
    let a = dot(rd.xz, rd.xz);
    let b = 2.0 * dot(ro.xz, rd.xz);
    let c = dot(ro.xz, ro.xz) - R * R;
    let disc = b * b - 4.0 * a * c;
    if (disc < 0.0 || a < 1e-6) { return vec2f(1.0, -1.0); }
    let s = sqrt(disc);
    var t0 = (-b - s) / (2.0 * a);
    var t1 = (-b + s) / (2.0 * a);

    if (abs(rd.y) > 1e-5) {
        let ty0 = (0.48 - ro.y) / rd.y;
        let ty1 = (2.55 - ro.y) / rd.y;
        t0 = max(t0, min(ty0, ty1));
        t1 = min(t1, max(ty0, ty1));
    } else if (ro.y < 0.48 || ro.y > 2.55) {
        return vec2f(1.0, -1.0);
    }
    return vec2f(max(t0, 0.0), t1);
}

fn traceScene(ro: vec3f, rd_in: vec3f) -> TraceResult {
    var tr: TraceResult;
    tr.hit = false;
    tr.pos = ro;
    tr.rd = rd_in;
    tr.dist = 0.0;
    tr.schlierenX = 0.0;
    tr.schlierenMag = 0.0;
    tr.plumeHeat = 0.0;

    let pSpan = intersectPlumeBounds(ro, rd_in);
    let hasPlume = (pSpan.y > pSpan.x);
    var didPlume = false;

    var p = ro;
    var tTotal = 0.0;
    let tMax = 14.0;

    let bendStrength = mix(0.032, 0.145, u.open);

    var rd = rd_in;

    for (var i: i32 = 0; i < 128; i = i + 1) {
        if (hasPlume && !didPlume && tTotal >= pSpan.x - 0.02) {
            didPlume = true;
            let spanLen = min(pSpan.y - max(tTotal, pSpan.x), 2.15);
            let ds = spanLen / 28.0;

            for (var j: i32 = 0; j < 28; j = j + 1) {
                let dSolid = mapScene(p);
                if (dSolid < 0.0015) {
                    tr.hit = true;
                    tr.pos = p;
                    tr.rd = rd;
                    tr.dist = tTotal;
                    return tr;
                }

                let pm = p + rd * (0.5 * ds);
                let gN = thermalGradN(pm);
                let gPerp = gN - rd * dot(gN, rd);

                rd = normalize(rd + gPerp * bendStrength * ds);
                p = p + rd * ds;
                tTotal = tTotal + ds;

                tr.schlierenX = tr.schlierenX + gN.x * ds;
                tr.schlierenMag = tr.schlierenMag + length(gPerp) * ds;
                tr.plumeHeat = tr.plumeHeat + thermalTemp(pm) * ds;
            }
            continue;
        }

        let d = mapScene(p);
        if (d < 0.0012) {
            tr.hit = true;
            tr.pos = p;
            tr.rd = rd;
            tr.dist = tTotal;
            return tr;
        }

        var stepLen = d;
        if (hasPlume && !didPlume && tTotal + stepLen > pSpan.x) {
            stepLen = max(pSpan.x - tTotal, 0.005);
        }

        p = p + rd * stepLen;
        tTotal = tTotal + stepLen;
        if (tTotal > tMax) { break; }
    }

    tr.pos = p;
    tr.rd = rd;
    tr.dist = tTotal;
    return tr;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / u.res.y;

    var ro = vec3f(0.0);
    var ta = vec3f(0.0);
    var focal = 0.0;
    if (u.cam_mode == 1) {
        ro = vec3f(0.46, 0.70, 1.24);
        ta = vec3f(-0.02, 0.58, -0.08);
        focal = 1.62;
    } else {
        ro = vec3f(0.0, 1.00, 2.65);
        ta = vec3f(0.0, 0.90, -0.15);
        focal = 1.18;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd0 = normalize(uv.x * cu + uv.y * cv + focal * cw);

    let tr = traceScene(ro, rd0);

    var col = studioEnv(tr.rd);

    var Lkey = normalize(vec3f(-0.62, 0.56, 0.55));
    var Ckey = vec3f(1.00, 0.97, 0.93) * 2.35;
    let Lfill = normalize(vec3f(0.78, 0.42, 0.48));
    var Cfill = vec3f(0.74, 0.82, 0.95) * 0.85;
    var shadowK = 10.0;

    if (u.light_mode == 1) {
        Ckey = vec3f(2.25);
        Cfill = vec3f(0.82);
    } else if (u.light_mode == 2) {
        Lkey = normalize(vec3f(0.92, 0.24, 0.30));
        Ckey = vec3f(1.00, 0.93, 0.84) * 3.10;
        Cfill = vec3f(0.55, 0.62, 0.72) * 0.42;
        shadowK = 14.0;
    } else if (u.light_mode == 3) {
        Lkey = normalize(vec3f(0.0, 0.42, -0.90));
        Ckey = vec3f(0.94, 0.97, 1.00) * 2.75;
        Cfill = vec3f(0.50, 0.56, 0.66) * 0.48;
        shadowK = 12.0;
    }

    let heatLevel = mix(0.82, 1.32, u.open);
    let coilCoreCol = vec3f(1.00, 0.16, 0.03) * 3.2 * heatLevel;
    let coilHotCol = vec3f(1.00, 0.46, 0.10) * 4.4 * heatLevel;

    if (tr.hit) {
        let p = tr.pos;
        let V = -tr.rd;

        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        var N = vec3f(0.0);
        var albedo = vec3f(0.18);
        var rough = 0.45;
        var metal = 0.0;
        var emissive = vec3f(0.0);

        if (isBench) {
            N = vec3f(0.0, 1.0, 0.0);
            let grain = fbm3(vec3f(p.x * 10.0, 0.0, p.z * 10.0));
            let micro = noise3(vec3f(p.x * 48.0, 0.0, p.z * 48.0));
            albedo = mix(vec3f(0.085, 0.090, 0.098), vec3f(0.125, 0.130, 0.140), grain);
            rough = mix(0.32, 0.48, micro);
            metal = 0.05;
        } else {
            N = calcNormalHero(p);
            let matId = mapHeroMat(p).y;

            if (matId < 1.5) {
                let brush = noise3(vec3f(p.x * 35.0, p.y * 85.0, p.z * 35.0));
                albedo = vec3f(0.075, 0.080, 0.088) + vec3f(0.015) * brush;
                rough = 0.34 + 0.08 * brush;
                metal = 0.78;
            } else if (matId < 2.5) {
                let brush = noise3(vec3f(atan2(p.z, p.x) * 24.0, p.y * 90.0, 1.0));
                albedo = vec3f(0.66, 0.68, 0.71);
                rough = 0.22 + 0.09 * brush;
                metal = 0.94;
            } else if (matId < 3.5) {
                let pebble = fbm3(p * 34.0);
                let patina = fbm3(p * 8.5 + vec3f(2.1));
                albedo = mix(vec3f(0.055, 0.057, 0.062), vec3f(0.105, 0.102, 0.100), patina);
                let topHeat = smoothstep(0.42, 0.56, p.y);
                albedo = mix(albedo, vec3f(0.085, 0.068, 0.064), topHeat * 0.45);
                rough = mix(0.36, 0.58, pebble);
                metal = 0.72;

                let slotProx = exp(-abs(p.y - 0.340) * 26.0) * smoothstep(0.46, 0.37, length(p.xz));
                emissive = emissive + vec3f(0.95, 0.10, 0.02) * slotProx * 0.95 * heatLevel;

                let rTop = length(p.xz);
                var grooveGlow = smoothstep(0.012, 0.002, min(abs(rTop - 0.16), abs(rTop - 0.29)));
                grooveGlow = grooveGlow * smoothstep(0.535, 0.556, p.y);
                emissive = emissive + vec3f(0.85, 0.08, 0.015) * grooveGlow * 0.55 * heatLevel;
            } else if (matId < 4.5) {
                albedo = vec3f(0.08, 0.03, 0.02);
                rough = 0.35;
                metal = 0.4;
                let viewCore = pow(max(dot(N, V), 0.0), 1.4);
                let pulse = 0.94 + 0.06 * sin(u.time * 2.2 + atan2(p.z, p.x) * 6.0);
                emissive = mix(coilCoreCol, coilHotCol, viewCore * 0.72) * pulse;
            } else if (matId < 5.5) {
                albedo = evalOpticalBoard(p.xy, tr.dist);
                rough = 0.78;
                metal = 0.0;
            } else {
                albedo = vec3f(0.24, 0.20, 0.18);
                rough = 0.85;
                metal = 0.0;
                emissive = vec3f(0.92, 0.11, 0.02) * 1.15 * heatLevel;
            }
        }

        let shKey = calcSoftShadow(p + N * 0.014, Lkey, 6.0, shadowK);
        let ao = calcAO(p, N);

        var direct = shadeDirectLight(N, V, Lkey, Ckey, albedo, rough, metal, shKey);
        direct = direct + shadeDirectLight(N, V, Lfill, Cfill, albedo, rough, metal, 1.0);

        {
            var coilAnchor = vec3f(normalize(p.xz + vec2f(1e-4)) * 0.41, 0.0).xzy;
            coilAnchor.y = 0.340;
            let toCoil = coilAnchor - p;
            let dCoil = length(toCoil);
            let Lcoil = toCoil / max(dCoil, 1e-4);
            let atten = 1.0 / (1.0 + 10.5 * dCoil * dCoil);
            let nDotC = max(dot(N, Lcoil), 0.0);
            let slotVis = smoothstep(0.18, 0.35, p.y) * smoothstep(0.55, 0.35, p.y);
            let benchGlow = select(0.0, smoothstep(0.95, 0.42, length(p.xz)) * 0.22, isBench);
            direct = direct + albedo * vec3f(1.0, 0.14, 0.025) * (nDotC * (0.85 * slotVis + benchGlow) * atten) * 1.35 * heatLevel;
        }

        let R = reflect(-V, N);
        let envSpec = studioEnv(R);
        let envDiff = studioEnv(N);
        let F0 = mix(vec3f(0.04), albedo, metal);
        let F = F_Schlick(max(dot(N, V), 0.0), F0);
        let kD = (vec3f(1.0) - F) * (1.0 - metal);

        let specFade = mix(1.0, 0.18, rough * rough);
        let ambient = (kD * albedo * envDiff * 0.52 + F * envSpec * specFade * 0.82) * ao;

        col = ambient + direct + emissive;

        let fog = 1.0 - exp(-0.012 * tr.dist * tr.dist);
        col = mix(col, studioEnv(tr.rd) * 0.85, fog * 0.35);
    }

    if (tr.schlierenMag > 0.001) {
        let schlierenGain = mix(0.14, 0.48, u.open);
        let knifeEdge = clamp(tr.schlierenX * 0.38, -0.45, 0.45);
        col = col * (1.0 + knifeEdge * schlierenGain);

        let shearGlint = smoothstep(0.35, 1.85, tr.schlierenMag) * mix(0.025, 0.095, u.open);
        let glintTint = select(vec3f(1.00, 0.94, 0.88), vec3f(1.0), u.light_mode == 1);
        col = col + glintTint * shearGlint * select(0.85, 1.55, u.light_mode == 3);
    }

    if (u.light_mode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    let vig = 1.0 - 0.18 * dot(uv, uv);
    col = col * clamp(vig, 0.72, 1.0);

    col = acesToneMap(col * 1.08);
    col = pow(col, vec3f(1.0 / 2.2));
    col = mix(vec3f(0.045), vec3f(0.965), col);

    return vec4f(col, 1.0);
}
