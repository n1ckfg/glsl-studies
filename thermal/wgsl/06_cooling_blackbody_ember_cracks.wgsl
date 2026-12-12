// Cooling blackbody ember cracks. Ported from thermal/lib/06_cooling_blackbody_ember_cracks.glsl.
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

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn hash11(p_in: f32) -> f32 {
    var p = fract(p_in * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = fract(p3_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uv = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash12(i + vec2f(0.0, 0.0)), hash12(i + vec2f(1.0, 0.0)), uv.x),
        mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), uv.x),
        uv.y
    );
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
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise3(p);
        p = p * 2.03 + vec3f(17.1, 31.7, 11.3);
        a = a * 0.5;
    }
    return v;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn alligatorVoronoi(p: vec2f, periodY: f32) -> vec3f {
    let n = floor(p);
    let f = fract(p);

    var mg = vec2f(0.0);
    var mr = vec2f(0.0);
    var md = 8.0;
    var cellId = 0.0;

    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let g = vec2f(f32(i), f32(j));
            var cell = n + g;
            cell = vec2f(cell.x, cell.y - periodY * floor(cell.y / periodY));
            let o = vec2f(0.16) + 0.68 * hash22(cell);
            let r = g + o - f;
            let d = dot(r, r);
            if (d < md) {
                md = d;
                mr = r;
                mg = g;
                cellId = hash12(cell + vec2f(19.37));
            }
        }
    }

    var edgeDist = 8.0;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let g = mg + vec2f(f32(i), f32(j));
            var cell = n + g;
            cell = vec2f(cell.x, cell.y - periodY * floor(cell.y / periodY));
            let o = vec2f(0.16) + 0.68 * hash22(cell);
            let r = g + o - f;
            let diff = r - mr;
            if (dot(diff, diff) > 0.00001) {
                let d = dot(0.5 * (mr + r), normalize(diff));
                edgeDist = min(edgeDist, d);
            }
        }
    }

    let tilt = (hash11(cellId * 71.3 + 5.1) - 0.5) * 2.0;
    return vec3f(edgeDist, cellId, tilt);
}

fn planckBlackbody(tempK: f32) -> vec3f {
    let t = clamp(tempK, 650.0, 2400.0);
    let lambdaUm = vec3f(0.645, 0.538, 0.460);
    let c2 = vec3f(14387.77);
    let l5 = lambdaUm * lambdaUm * lambdaUm * lambdaUm * lambdaUm;

    let denom = exp(c2 / (lambdaUm * t)) - vec3f(1.0);
    let rad = (vec3f(1.0) / l5) / max(denom, vec3f(1e-6));

    let denomRef = exp(c2 / (lambdaUm * 1750.0)) - vec3f(1.0);
    let radRef = (vec3f(1.0) / l5) / denomRef;
    let refScale = max(radRef.r, 1e-6);

    let col = rad / refScale;

    let draper = smoothstep(720.0, 860.0, tempK);
    let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
    let compress = 1.0 / (1.0 + 0.14 * lum);
    return col * draper * 6.8 * compress;
}

struct CharData {
    fissureDepth: f32,
    crackMask: f32,
    endMask: f32,
    cellId: f32,
    ashMask: f32,
    grain: f32,
    deepSplit: f32,
    localP: vec3f,
};

fn toLogSpace(p: vec3f) -> vec3f {
    var q = p - vec3f(0.0, 0.395, 0.02);
    let xz = rot2(-0.24) * q.xz;
    q = vec3f(xz.x, q.y, xz.y);
    return q;
}

struct EvalRes {
    d: f32,
    cd: CharData,
};

fn evalCharredLog(p: vec3f) -> EvalRes {
    let q0 = toLogSpace(p);
    var cd: CharData;
    cd.localP = q0;

    var q = q0;

    let bow = 0.028 * sin(q.x * 1.9 + 0.4);
    q.y = q.y - bow;
    q.z = q.z + 0.022 * cos(q.x * 1.5 - 0.3);

    let halfLen = 0.90;
    let endWarp = 0.032 * sin(atan2(q.z, q.y) * 3.0 + sign(q.x) * 1.2)
                + 0.018 * noise3(q * 3.5);
    let axDist = abs(q.x) - (halfLen + endWarp);

    let ang = atan2(q.z, q.y);
    let rad = length(q.yz);

    let taper = 1.0 + 0.045 * q.x;
    let lobes = 0.026 * cos(ang * 3.0 + q.x * 0.9)
              + 0.018 * sin(ang * 5.0 - q.x * 1.4)
              + 0.012 * cos(ang * 7.0 + 0.8);
    let baseRadius = (0.435 + lobes) * taper;
    let ovalRad = length(vec2f(q.y * 1.04, q.z * 0.96));
    let dCyl = ovalRad - baseRadius;

    let w = vec2f(dCyl, axDist);
    var dBase = min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - 0.035;

    let flatBottom = -(p.y + 0.002);
    dBase = smax(dBase, flatBottom, 0.035);

    let splitAngRaw = ang - (0.72 + 0.14 * sin(q.x * 2.1 + 0.5));
    let splitAng = atan2(sin(splitAngRaw), cos(splitAngRaw));
    let splitProfile = abs(splitAng) - (0.095 + 0.035 * sin(q.x * 3.7));
    let splitMaskX = smoothstep(0.92, 0.55, abs(q.x));
    let splitCanyon = max(splitProfile * 0.42, -(rad - 0.27));
    let deepSplitCarve = (1.0 - smoothstep(0.0, 0.075, abs(splitAng))) * splitMaskX;

    if (dBase > 0.22) {
        cd.fissureDepth = 0.0;
        cd.crackMask = 0.0;
        cd.endMask = 0.0;
        cd.cellId = 0.5;
        cd.ashMask = 0.0;
        cd.grain = 0.5;
        cd.deepSplit = 0.0;
        return EvalRes(dBase, cd);
    }

    let endMask = smoothstep(-0.08, 0.02, axDist - dCyl);

    let warpA = (noise3(q * 3.8 + vec3f(2.1, 0.0, 4.3)) - 0.5) * 0.36;
    let warpX = (noise3(q * 3.4 + vec3f(9.4, 5.2, 1.7)) - 0.5) * 0.24;

    let circPeriod = 16.0;
    let uvPrimary = vec2f(q.x * 5.8 + warpX, (ang / TAU + 0.5) * circPeriod + warpA);
    let v1 = alligatorVoronoi(uvPrimary, circPeriod);

    let circPeriod2 = 32.0;
    let uvSec = vec2f(q.x * 12.2 + warpX * 1.4, (ang / TAU + 0.5) * circPeriod2 + warpA * 1.3);
    let v2 = alligatorVoronoi(uvSec, circPeriod2);

    let crack1 = 1.0 - smoothstep(0.025, 0.145, v1.x);
    let crack1Sharp = 1.0 - smoothstep(0.012, 0.068, v1.x);
    let crack2 = (1.0 - smoothstep(0.018, 0.085, v2.x)) * 0.55;

    let ringWarp = noise3(q * 6.0) * 0.035;
    let rings = sin((rad + ringWarp) * 68.0) * 0.5 + 0.5;
    let ringCrack = smoothstep(0.78, 0.98, rings) * smoothstep(0.06, 0.35, rad);
    let radAngle = ang + 0.25 * noise3(q * 4.5);
    let radialSpokes = pow(abs(sin(radAngle * 7.0 + 0.4 * sin(rad * 12.0))), 18.0);
    let radialCheck = smoothstep(0.35, 0.92, radialSpokes) * smoothstep(0.04, 0.38, rad);
    let endCrack = clamp(radialCheck * 0.85 + ringCrack * 0.40, 0.0, 1.0);

    let combinedCrack = mix(max(crack1, crack2), endCrack, endMask);
    let deepCrack = mix(crack1Sharp, radialCheck, endMask);

    let blockHeight = (v1.z * 0.011) * (1.0 - crack1) * (1.0 - endMask);

    let grain = noise3(vec3f(q.x * 14.0, ang * 26.0, rad * 18.0));
    let microChar = (noise3(q * 34.0) - 0.5) * 0.0055
                  + (grain - 0.5) * 0.0045;

    let fissureCarve = combinedCrack * 0.048 + deepCrack * 0.026;
    let splitDepth = deepSplitCarve * 0.088;

    var d = dBase + fissureCarve + splitDepth - blockHeight + microChar;
    d = smax(d, -splitCanyon - 0.06, 0.025);

    d = smax(d, -(p.y + 0.001), 0.012);

    cd.fissureDepth = clamp(combinedCrack * 0.65 + deepCrack * 0.45 + deepSplitCarve * 0.95, 0.0, 1.0);
    cd.crackMask = clamp(combinedCrack + deepSplitCarve, 0.0, 1.0);
    cd.endMask = endMask;
    cd.cellId = v1.y;
    cd.grain = grain;
    cd.deepSplit = deepSplitCarve;

    let outerEdge = smoothstep(0.08, 0.24, v1.x) * (1.0 - smoothstep(0.24, 0.42, v1.x));
    let topBias = smoothstep(0.22, 0.72, q.y / max(baseRadius, 0.1));
    let ashNoise = fbm3(q * 11.5 + vec3f(3.1, 7.4, 2.2));
    let flake = smoothstep(0.54, 0.80, ashNoise + outerEdge * 0.28 + topBias * 0.22);
    cd.ashMask = flake * (1.0 - smoothstep(0.05, 0.22, cd.fissureDepth)) * smoothstep(0.05, 0.22, p.y);

    return EvalRes(d, cd);
}

fn mapHero(p: vec3f) -> f32 {
    return evalCharredLog(p).d;
}

fn mapScene(p: vec3f) -> f32 {
    return min(mapHero(p), p.y);
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0016;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapScene(p + k.xyy * e) +
        k.yyx * mapScene(p + k.yyx * e) +
        k.yxy * mapScene(p + k.yxy * e) +
        k.xxx * mapScene(p + k.xxx * e)
    );
}

fn softShadowHero(p: vec3f, N: vec3f, rd: vec3f, k: f32) -> f32 {
    let ro = p + N * 0.014;
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 44; i = i + 1) {
        let h = mapHero(ro + rd * t);
        if (h < 0.0008) { return 0.0; }
        res = min(res, k * h / t);
        t = t + max(h, 0.015);
        if (t > 4.5) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, N: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 5; i = i + 1) {
        let h = 0.018 + 0.042 * f32(i);
        let d = mapScene(p + N * h);
        occ = occ + (h - d) * sca;
        sca = sca * 0.68;
    }
    return clamp(1.0 - 2.3 * occ, 0.06, 1.0);
}

fn studioEnv(rd: vec3f, light_mode: i32) -> vec3f {
    let y = rd.y;
    var baseCol = vec3f(0.0);

    if (light_mode == 1) {
        baseCol = mix(vec3f(0.06), vec3f(0.16), smoothstep(-0.2, 0.85, y));
    } else if (light_mode == 2) {
        baseCol = mix(vec3f(0.025, 0.027, 0.032), vec3f(0.065, 0.070, 0.082), smoothstep(-0.2, 0.85, y));
    } else if (light_mode == 3) {
        baseCol = mix(vec3f(0.022, 0.026, 0.034), vec3f(0.075, 0.085, 0.105), smoothstep(-0.2, 0.85, y));
    } else {
        baseCol = mix(vec3f(0.028, 0.030, 0.035), vec3f(0.078, 0.082, 0.094), smoothstep(-0.2, 0.85, y));
    }

    let keyDir = select(
        select(normalize(vec3f(0.55, 0.72, 0.42)), normalize(vec3f(-0.18, 0.45, -0.87)), light_mode == 3),
        normalize(vec3f(0.88, 0.24, 0.38)),
        light_mode == 2
    );
    let keyBox = smoothstep(0.82, 0.96, dot(rd, keyDir));

    let fillDir = normalize(vec3f(-0.78, 0.42, 0.46));
    let fillBox = smoothstep(0.76, 0.94, dot(rd, fillDir));

    let rimDir = normalize(vec3f(-0.12, 0.56, -0.82));
    let rimBox = smoothstep(0.84, 0.97, dot(rd, rimDir));

    let negFlagL = smoothstep(0.70, 0.90, dot(rd, normalize(vec3f(-0.92, 0.05, -0.35))));
    let negFlagR = smoothstep(0.72, 0.92, dot(rd, normalize(vec3f(0.92, 0.04, -0.38))));

    let keyTint = select(vec3f(1.00, 0.96, 0.91), vec3f(1.0), light_mode == 1);
    let fillTint = select(vec3f(0.76, 0.84, 0.96), vec3f(0.85), light_mode == 1);
    let rimTint = select(vec3f(0.88, 0.93, 1.00), vec3f(0.95), light_mode == 1);

    let keyGain = select(select(1.35, 2.40, light_mode == 3), 1.55, light_mode == 1);
    let fillGain = select(0.48, 0.75, light_mode == 1);
    let rimGain = select(0.85, 2.60, light_mode == 3);

    var env = baseCol;
    env = env + keyTint * keyBox * keyGain;
    env = env + fillTint * fillBox * fillGain;
    env = env + rimTint * rimBox * rimGain;

    env = env * (1.0 - 0.65 * negFlagL) * (1.0 - 0.60 * negFlagR);
    return env;
}

fn D_GGX(NoH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / (PI * d * d + 1e-6);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    var k = (rough + 1.0);
    k = (k * k) * 0.125;
    let gv = NoV / (NoV * (1.0 - k) + k);
    let gl = NoL / (NoL * (1.0 - k) + k);
    return gv * gl;
}

fn F_Schlick(cosT: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosT, 0.0, 1.0), 5.0);
}

fn shadeLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, F0: vec3f) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) { return vec3f(0.0); }
    let NoV = max(dot(N, V), 0.001);
    let H = normalize(V + L);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let D = D_GGX(NoH, rough);
    let G = G_Smith(NoV, NoL, rough);
    let F = F_Schlick(VoH, F0);

    let spec = (D * G * F) / max(4.0 * NoV * NoL, 0.001);
    let diff = (vec3f(1.0) - F) * albedo / PI;
    return (diff + spec) * lightCol * NoL;
}

fn evalLogTemperature(p: vec3f, cd: CharData, openVal: f32) -> f32 {
    let q = cd.localP;

    let draft1 = sin(q.x * 2.6 - u.time * 1.15 + q.z * 2.2) * 0.5 + 0.5;
    let draft2 = noise3(q * 2.8 - vec3f(u.time * 0.35, u.time * 0.22, 0.0));
    let breath = 0.5 + 0.5 * sin(u.time * 0.85 + q.x * 1.4);
    let draftBoost = (draft1 * 0.55 + draft2 * 0.45) * 140.0 + breath * 55.0;

    let axialProfile = 1.0 - 0.28 * smoothstep(0.42, 0.95, abs(q.x));

    let pocket = noise3(q * 3.1 + vec3f(4.2, 1.8, 6.5));

    let fanShift = mix(-270.0, 290.0, clamp(openVal, 0.0, 1.0));

    let depthCurve = pow(clamp(cd.fissureDepth, 0.0, 1.0), 0.78);
    var tempK = 540.0 + depthCurve * 1180.0 * axialProfile
              + cd.deepSplit * 210.0
              + (pocket - 0.5) * 240.0 * smoothstep(0.08, 0.55, cd.fissureDepth)
              + draftBoost * smoothstep(0.12, 0.65, cd.fissureDepth)
              + fanShift * smoothstep(0.06, 0.45, cd.fissureDepth);

    tempK = tempK - cd.ashMask * 240.0;
    return clamp(tempK, 450.0, 2250.0);
}

fn benchEmberFirelight(p: vec3f, N: vec3f, V: vec3f, albedo: vec3f, rough: f32, F0: vec3f, openVal: f32) -> vec3f {
    var total = vec3f(0.0);
    let fanPower = mix(0.32, 1.75, clamp(openVal, 0.0, 1.0));
    let baseTemp = mix(1050.0, 1580.0, clamp(openVal, 0.0, 1.0));

    for (var i: i32 = 0; i < 5; i = i + 1) {
        let fi = (f32(i) / 4.0) * 2.0 - 1.0;
        let localEmit = vec3f(fi * 0.72, 0.20, 0.30);
        var worldEmit = localEmit;
        let xz = rot2(0.24) * worldEmit.xz;
        worldEmit = vec3f(xz.x, worldEmit.y, xz.y);
        worldEmit = worldEmit + vec3f(0.0, 0.0, 0.02);

        let toL = worldEmit - p;
        let dist2 = dot(toL, toL) + 0.10;
        let dist = sqrt(dist2);
        let L = toL / dist;

        let pulse = 0.88 + 0.12 * sin(u.time * 1.4 + fi * 3.1);
        let zoneTemp = baseTemp + 130.0 * sin(fi * 2.2 + 0.7) + 60.0 * sin(u.time * 1.1 + fi * 4.0);
        let emitCol = planckBlackbody(zoneTemp) * 0.24 * fanPower * pulse;

        let atten = 1.0 / (dist2 * (1.0 + 0.55 * dist));
        let sh = clamp(mapHero(p + L * 0.14) * 5.5 + 0.32, 0.18, 1.0);
        total = total + shadeLight(N, V, L, emitCol * atten * sh, albedo, rough, F0);
    }
    return total;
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
    let uv = (fc - 0.5 * u.res) / min(u.res.x, u.res.y);

    var ro = vec3f(0.0);
    var ta = vec3f(0.0);
    var fl = 0.0;
    if (u.cam_mode == 1) {
        ro = vec3f(0.06, 0.72, 1.16);
        ta = vec3f(-0.02, 0.44, 0.14);
        fl = 2.65;
    } else {
        ro = vec3f(0.48, 1.16, 3.18);
        ta = vec3f(0.0, 0.34, 0.0);
        fl = 2.0;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fl * cw);

    var t = 0.0;
    var hit = false;
    let maxT = 14.0;
    for (var i: i32 = 0; i < 160; i = i + 1) {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let dScene = min(dHero, p.y);
        if (dScene < 0.00075) {
            hit = true;
            break;
        }
        let stepScale = select(0.92, 0.42, dHero < 0.25);
        t = t + dScene * stepScale;
        if (t > maxT) { break; }
    }

    var col = studioEnv(rd, u.light_mode);

    if (hit) {
        let p = ro + rd * t;
        let er = evalCharredLog(p);
        let cd = er.cd;
        let dHero = er.d;
        let isBench = (p.y <= dHero + 0.001);

        var N = vec3f(0.0, 1.0, 0.0);
        if (isBench) {
            N = vec3f(0.0, 1.0, 0.0);
        } else {
            N = calcNormal(p);
        }
        let V = -rd;
        let ao = calcAO(p, N);

        var keyDir = vec3f(0.0);
        var fillDir = vec3f(0.0);
        var rimDir = vec3f(0.0);
        var keyCol = vec3f(0.0);
        var fillCol = vec3f(0.0);
        var rimCol = vec3f(0.0);
        let emitScale = select(1.0, 0.0, u.light_mode == 1);

        if (u.light_mode == 1) {
            keyDir = normalize(vec3f(0.55, 0.72, 0.45));
            fillDir = normalize(vec3f(-0.75, 0.45, 0.50));
            rimDir = normalize(vec3f(-0.15, 0.55, -0.82));
            keyCol = vec3f(2.55);
            fillCol = vec3f(1.10);
            rimCol = vec3f(1.45);
        } else if (u.light_mode == 2) {
            keyDir = normalize(vec3f(0.90, 0.22, 0.36));
            fillDir = normalize(vec3f(-0.70, 0.35, 0.62));
            rimDir = normalize(vec3f(-0.20, 0.48, -0.85));
            keyCol = vec3f(2.85, 2.68, 2.45);
            fillCol = vec3f(0.42, 0.48, 0.58);
            rimCol = vec3f(0.95, 1.00, 1.12);
        } else if (u.light_mode == 3) {
            keyDir = normalize(vec3f(-0.15, 0.42, -0.89));
            fillDir = normalize(vec3f(0.70, 0.45, 0.55));
            rimDir = normalize(vec3f(0.45, 0.52, -0.72));
            keyCol = vec3f(3.20, 3.35, 3.65);
            fillCol = vec3f(0.46, 0.50, 0.58);
            rimCol = vec3f(1.90, 2.00, 2.20);
        } else {
            keyDir = normalize(vec3f(0.56, 0.74, 0.40));
            fillDir = normalize(vec3f(-0.76, 0.42, 0.48));
            rimDir = normalize(vec3f(-0.14, 0.56, -0.82));
            keyCol = vec3f(2.15, 2.06, 1.96);
            fillCol = vec3f(0.58, 0.66, 0.78);
            rimCol = vec3f(1.35, 1.42, 1.56);
        }

        let shKey = softShadowHero(p, N, keyDir, 10.0);
        let shRim = softShadowHero(p, N, rimDir, 8.0);

        if (isBench) {
            let benchGrain = fbm3(vec3f(p.x * 6.0, 0.0, p.z * 6.0));
            let microSpeck = noise2(p.xz * 42.0);
            let benchAlbNon = vec3f(0.052, 0.054, 0.060) * (0.85 + 0.30 * benchGrain);
            let benchAlbGray = vec3f(0.11 + 0.025 * benchGrain);
            var benchAlbedo = select(benchAlbNon, benchAlbGray, u.light_mode == 1);
            var benchRough = clamp(0.36 + 0.14 * benchGrain + 0.04 * microSpeck, 0.25, 0.62);
            let benchF0 = vec3f(0.042);

            let qBench = toLogSpace(p);
            let distToLog = length(vec2f(max(abs(qBench.x) - 0.86, 0.0), max(abs(qBench.z) - 0.36, 0.0)));
            let ashDust = smoothstep(0.45, 0.02, distToLog) * smoothstep(0.48, 0.78, fbm3(vec3f(p.x * 12.0, p.z * 12.0, 1.7)));
            let ashCol = select(vec3f(0.28, 0.27, 0.26), vec3f(0.34), u.light_mode == 1);
            benchAlbedo = mix(benchAlbedo, ashCol, ashDust * 0.48);
            benchRough = mix(benchRough, 0.86, ashDust * 0.55);

            var lit = vec3f(0.0);
            lit = lit + shadeLight(N, V, keyDir, keyCol * shKey, benchAlbedo, benchRough, benchF0);
            lit = lit + shadeLight(N, V, fillDir, fillCol * (0.45 + 0.55 * ao), benchAlbedo, benchRough, benchF0);
            lit = lit + shadeLight(N, V, rimDir, rimCol * shRim, benchAlbedo, benchRough, benchF0);

            let R = reflect(-V, N);
            let envSpec = studioEnv(R, u.light_mode);
            let envDiff = studioEnv(N, u.light_mode);
            let Fv = F_Schlick(max(dot(N, V), 0.0), benchF0);
            lit = lit + benchAlbedo * envDiff * 0.55 * ao;
            lit = lit + envSpec * Fv * (1.0 - benchRough * 0.72) * (0.35 + 0.65 * shKey) * ao;

            if (emitScale > 0.0) {
                lit = lit + benchEmberFirelight(p, N, V, benchAlbedo, benchRough, benchF0, u.open) * emitScale;
            }

            let fog = smoothstep(3.2, 10.5, length(p.xz));
            col = mix(lit, studioEnv(rd, u.light_mode), fog);
        } else {
            let blockVar = cd.cellId;

            let charAlbNon = vec3f(0.036, 0.035, 0.037) * (0.82 + 0.38 * blockVar) + vec3f(0.008) * cd.grain;
            let charAlbGray = vec3f(0.18 + 0.06 * blockVar + 0.04 * cd.grain);
            let charAlbedo = select(charAlbNon, charAlbGray, u.light_mode == 1);

            let ashAlbNon = vec3f(0.44, 0.42, 0.39) * (0.86 + 0.28 * cd.grain);
            let ashAlbGray = vec3f(0.56 + 0.08 * cd.grain);
            let ashAlbedo = select(ashAlbNon, ashAlbGray, u.light_mode == 1);

            let sootAlbNon = vec3f(0.018, 0.016, 0.016);
            let sootAlbGray = vec3f(0.09);
            let sootAlbedo = select(sootAlbNon, sootAlbGray, u.light_mode == 1);

            var albedo = mix(charAlbedo, sootAlbedo, smoothstep(0.15, 0.70, cd.fissureDepth));
            albedo = mix(albedo, ashAlbedo, cd.ashMask * 0.85);

            var rough = mix(0.72 + 0.14 * blockVar - 0.04 * cd.grain, 0.92, smoothstep(0.25, 0.80, cd.fissureDepth));
            rough = mix(rough, 0.95, cd.ashMask);
            rough = clamp(rough, 0.68, 0.96);

            let F0 = mix(vec3f(0.032), vec3f(0.018), cd.ashMask);

            var lit = vec3f(0.0);
            lit = lit + shadeLight(N, V, keyDir, keyCol * shKey, albedo, rough, F0);
            lit = lit + shadeLight(N, V, fillDir, fillCol * (0.35 + 0.65 * ao), albedo, rough, F0);
            lit = lit + shadeLight(N, V, rimDir, rimCol * shRim, albedo, rough, F0);

            let R = reflect(-V, N);
            let envSpec = studioEnv(R, u.light_mode);
            let envDiff = studioEnv(N, u.light_mode);
            let Fv = F_Schlick(max(dot(N, V), 0.0), F0);
            lit = lit + albedo * envDiff * select(0.62, 0.72, u.light_mode == 1) * ao;
            lit = lit + envSpec * Fv * pow(1.0 - rough, 2.2) * 0.35 * ao;

            if (emitScale > 0.0) {
                let tempK = evalLogTemperature(p, cd, u.open);
                let emberRad = planckBlackbody(tempK);

                let shoulderBounce = smoothstep(0.02, 0.42, cd.fissureDepth) * (1.0 - smoothstep(0.42, 0.85, cd.fissureDepth));
                let bounceGlow = planckBlackbody(mix(920.0, 1280.0, clamp(u.open, 0.0, 1.0))) * 0.065 * shoulderBounce;

                lit = lit + (emberRad + bounceGlow) * emitScale;
            }

            col = lit;
        }
    }

    let vig = 1.0 - 0.16 * dot(uv, uv);
    col = col * clamp(vig, 0.78, 1.0);

    col = acesToneMap(col * 1.05);

    col = pow(col, vec3f(1.0 / 2.2));

    col = mix(vec3f(0.044), vec3f(0.968), col);

    let dither = (hash12(fc + vec2f(fract(u.time) * 37.0)) - 0.5) / 255.0;
    col = clamp(col + vec3f(dither), vec3f(0.0), vec3f(1.0));

    return vec4f(col, 1.0);
}
