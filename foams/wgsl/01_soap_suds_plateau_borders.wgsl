// Soap suds with Plateau borders
// Ported from foams/lib/01_soap_suds_plateau_borders.glsl.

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

fn hash33(p0: vec3f) -> vec3f {
    var p = p0;
    p = vec3f(
        dot(p, vec3f(127.1, 311.7, 74.7)),
        dot(p, vec3f(269.5, 183.3, 246.1)),
        dot(p, vec3f(113.5, 271.9, 124.6)),
    );
    return fract(sin(p) * 43758.5453123);
}

fn hash31(p0: vec3f) -> f32 {
    var p = fract(p0 * 0.1031);
    p = p + vec3f(dot(p, p.yzx + 33.33));
    return fract((p.x + p.y) * p.z);
}

fn hash21(p0: vec2f) -> f32 {
    var p = fract(p0 * vec2f(123.34, 456.21));
    p = p + vec2f(dot(p, p + 45.32));
    return fract(p.x * p.y);
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let e = f * f * (3.0 - 2.0 * f);
    let a = hash21(i + vec2f(0.0, 0.0));
    let b = hash21(i + vec2f(1.0, 0.0));
    let c = hash21(i + vec2f(0.0, 1.0));
    let d = hash21(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, e.x), mix(c, d, e.x), e.y);
}

fn noise3(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let e = f * f * (3.0 - 2.0 * f);

    let n000 = hash31(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash31(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash31(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash31(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash31(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash31(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash31(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash31(i + vec3f(1.0, 1.0, 1.0));

    let nx00 = mix(n000, n100, e.x);
    let nx10 = mix(n010, n110, e.x);
    let nx01 = mix(n001, n101, e.x);
    let nx11 = mix(n011, n111, e.x);

    let nxy0 = mix(nx00, nx10, e.y);
    let nxy1 = mix(nx01, nx11, e.y);
    return mix(nxy0, nxy1, e.z);
}

fn fbm2(p0: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    var p = p0;
    let rot = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise2(p);
        p = rot * p * 2.03 + vec2f(17.1, 31.7);
        a = a * 0.5;
    }
    return v;
}

fn fbm3(p0: vec3f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    var p = p0;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise3(p);
        p = p * 2.02 + vec3f(13.7, 29.3, 7.9);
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

fn moundEnvelope(p: vec3f) -> f32 {
    let q1 = (p - vec3f(-0.02, 0.10, 0.02)) / vec3f(0.86, 0.68, 0.82);
    let d1 = (length(q1) - 1.0) * 0.68;

    let q2 = (p - vec3f(0.42, 0.04, 0.24)) / vec3f(0.56, 0.42, 0.52);
    let d2 = (length(q2) - 1.0) * 0.42;

    let q3 = (p - vec3f(-0.44, 0.06, -0.20)) / vec3f(0.54, 0.44, 0.50);
    let d3 = (length(q3) - 1.0) * 0.44;

    let q4 = (p - vec3f(0.05, 0.42, -0.04)) / vec3f(0.44, 0.38, 0.42);
    let d4 = (length(q4) - 1.0) * 0.38;

    var d = smin(d1, d2, 0.28);
    d = smin(d, d3, 0.28);
    d = smin(d, d4, 0.24);
    return d;
}

struct FoamData {
    dist: f32,
    d1: f32,
    d2: f32,
    d3: f32,
    cellCenter: vec3f,
    cellRadius: f32,
    cellId: f32,
};

fn evalBubbleLayer(
    p: vec3f,
    cellSize: f32,
    minRadFrac: f32,
    maxRadFrac: f32,
    envMin: f32,
    envMax: f32,
    minY: f32,
    maxY: f32,
    plateauK: f32,
    layerSeed: f32,
    dUnion: ptr<function, f32>,
    info: ptr<function, FoamData>,
    collectInfo: bool,
) {
    let sp = p / cellSize;
    let ip = floor(sp);

    var du = *dUnion;
    var inf = *info;

    for (var z: i32 = -1; z <= 1; z = z + 1) {
        for (var y: i32 = -1; y <= 1; y = y + 1) {
            for (var x: i32 = -1; x <= 1; x = x + 1) {
                let cell = ip + vec3f(f32(x), f32(y), f32(z));
                let rnd = hash33(cell + vec3f(layerSeed * 19.37, layerSeed * 7.13, layerSeed * 31.11));

                let center = (cell + 0.20 + 0.60 * rnd) * cellSize;

                if (center.y < minY || center.y > maxY) { continue; }

                let env = moundEnvelope(center);
                if (env < envMin || env > envMax) { continue; }

                let radFrac = mix(minRadFrac, maxRadFrac, fract(rnd.x * 3.71 + rnd.y * 2.13));
                let r = cellSize * radFrac;

                let dSphere = length(p - center) - r;

                du = smin(du, dSphere, plateauK);

                if (collectInfo) {
                    if (dSphere < inf.d1) {
                        inf.d3 = inf.d2;
                        inf.d2 = inf.d1;
                        inf.d1 = dSphere;
                        inf.cellCenter = center;
                        inf.cellRadius = r;
                        inf.cellId = hash31(cell + vec3f(layerSeed * 11.7));
                    } else if (dSphere < inf.d2) {
                        inf.d3 = inf.d2;
                        inf.d2 = dSphere;
                    } else if (dSphere < inf.d3) {
                        inf.d3 = dSphere;
                    }
                }
            }
        }
    }

    *dUnion = du;
    *info = inf;
}

fn mapHero(p: vec3f) -> f32 {
    let dBound = length(p - vec3f(0.0, 0.36, 0.0)) - 1.55;
    if (dBound > 0.30) { return dBound; }

    let openVal = clamp(u.open, 0.0, 1.0);

    let s1 = mix(0.32, 0.42, openVal);
    let s2 = mix(0.18, 0.23, openVal);

    var d = 1e5;
    var dummy: FoamData;

    evalBubbleLayer(
        p, s1, 0.62, 0.80, -10.0, 0.02,
        s1 * 0.22, 1.15,
        0.020, 1.0,
        &d, &dummy, false,
    );

    evalBubbleLayer(
        p, s2, 0.58, 0.76, -0.22, 0.12,
        s2 * 0.24, 0.92,
        0.013, 2.0,
        &d, &dummy, false,
    );

    let s3 = 0.105;
    evalBubbleLayer(
        p, s3, 0.56, 0.74, -0.05, 0.19,
        0.035, 0.24,
        0.008, 3.0,
        &d, &dummy, false,
    );

    d = smax(d, -p.y - 0.008, 0.018);
    return d;
}

fn map(p: vec3f) -> f32 {
    let dHero = mapHero(p);
    return min(dHero, p.y);
}

fn queryFoam(p: vec3f) -> FoamData {
    var info: FoamData;
    info.dist = 1e5;
    info.d1 = 1e5;
    info.d2 = 1e5;
    info.d3 = 1e5;
    info.cellCenter = p;
    info.cellRadius = 0.2;
    info.cellId = 0.5;

    let openVal = clamp(u.open, 0.0, 1.0);
    let s1 = mix(0.32, 0.42, openVal);
    let s2 = mix(0.18, 0.23, openVal);

    var d = 1e5;
    evalBubbleLayer(
        p, s1, 0.62, 0.80, -10.0, 0.02,
        s1 * 0.22, 1.15,
        0.020, 1.0,
        &d, &info, true,
    );
    evalBubbleLayer(
        p, s2, 0.58, 0.76, -0.22, 0.12,
        s2 * 0.24, 0.92,
        0.013, 2.0,
        &d, &info, true,
    );
    let s3 = 0.105;
    evalBubbleLayer(
        p, s3, 0.56, 0.74, -0.05, 0.19,
        0.035, 0.24,
        0.008, 3.0,
        &d, &info, true,
    );
    info.dist = smax(d, -p.y - 0.008, 0.018);
    return info;
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0010;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * map(p + k.xyy * e) +
        k.yyx * map(p + k.yyx * e) +
        k.yxy * map(p + k.yxy * e) +
        k.xxx * map(p + k.xxx * e),
    );
}

fn calcSoftShadow(p: vec3f, N: vec3f, L: vec3f, k: f32) -> f32 {
    let ro = p + N * 0.014;
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + L * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t = t + max(h, 0.015);
        if (t > 6.0) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, N: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.022 + 0.068 * f32(i);
        let d = map(p + N * h);
        occ = occ + (h - d) * sca;
        sca = sca * 0.72;
    }
    return clamp(1.0 - 2.1 * occ, 0.10, 1.0);
}

fn fresnelSchlick(cosTheta: f32, f0: f32) -> f32 {
    return f0 + (1.0 - f0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

fn airyReflectance(dNm: f32, cosThetaT: f32, R0: f32, lambdaNm: f32) -> f32 {
    let delta = (4.0 * PI * 1.333 * dNm * cosThetaT) / lambdaNm;
    let s = sin(0.5 * delta);
    let s2 = s * s;
    let oneMinusR = 1.0 - R0;
    return (4.0 * R0 * s2) / (oneMinusR * oneMinusR + 4.0 * R0 * s2);
}

fn soapFilmIridescence(dNm: f32, cosThetaI: f32) -> vec3f {
    let nFilm = 1.333;
    let sin2I = max(0.0, 1.0 - cosThetaI * cosThetaI);
    let cosThetaT = sqrt(max(0.05, 1.0 - sin2I / (nFilm * nFilm)));

    let R0 = fresnelSchlick(cosThetaI, 0.025);

    let r640 = airyReflectance(dNm, cosThetaT, R0, 640.0);
    let o585 = airyReflectance(dNm, cosThetaT, R0, 585.0);
    let g530 = airyReflectance(dNm, cosThetaT, R0, 530.0);
    let c485 = airyReflectance(dNm, cosThetaT, R0, 485.0);
    let b445 = airyReflectance(dNm, cosThetaT, R0, 445.0);

    let col = vec3f(
        0.65 * r640 + 0.35 * o585 + 0.05 * b445,
        0.20 * o585 + 0.58 * g530 + 0.22 * c485,
        0.25 * c485 + 0.75 * b445,
    );
    return clamp(col, vec3f(0.0), vec3f(1.0));
}

fn sampleStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let y = rd.y;

    var zenithCol = vec3f(0.048, 0.055, 0.068);
    var horizonCol = vec3f(0.028, 0.032, 0.040);
    var floorCol = vec3f(0.015, 0.017, 0.021);

    if (lightMode == 1) {
        zenithCol = vec3f(0.058);
        horizonCol = vec3f(0.034);
        floorCol = vec3f(0.018);
    } else if (lightMode == 2) {
        zenithCol = vec3f(0.032, 0.036, 0.044);
        horizonCol = vec3f(0.022, 0.024, 0.030);
        floorCol = vec3f(0.012, 0.014, 0.018);
    } else if (lightMode == 3) {
        zenithCol = vec3f(0.032, 0.036, 0.045);
        horizonCol = vec3f(0.042, 0.046, 0.054);
        floorCol = vec3f(0.014, 0.016, 0.020);
    }

    var env = mix(horizonCol, zenithCol, smoothstep(0.0, 0.75, y));
    env = mix(floorCol, env, smoothstep(-0.25, 0.05, y));

    let flagL = smoothstep(0.55, 0.80, dot(rd, normalize(vec3f(-0.92, 0.14, 0.35))))
              * smoothstep(-0.15, 0.08, y) * smoothstep(0.60, 0.32, y);
    let flagR = smoothstep(0.55, 0.82, dot(rd, normalize(vec3f(0.94, 0.10, 0.24))))
              * smoothstep(-0.15, 0.08, y) * smoothstep(0.58, 0.28, y);
    env = env * (1.0 - 0.76 * max(flagL, flagR));

    var sb1Dir = vec3f(0.0);
    var sb2Dir = vec3f(0.0);
    var sb1Col = vec3f(0.0);
    var sb2Col = vec3f(0.0);
    var sb1Size = 0.0;
    var sb2Size = 0.0;

    if (lightMode == 2) {
        sb1Dir = normalize(vec3f(-0.88, 0.26, 0.39));
        sb2Dir = normalize(vec3f(0.64, 0.70, -0.32));
        sb1Col = vec3f(3.4, 3.22, 2.98);
        sb2Col = vec3f(0.95, 1.05, 1.22);
        sb1Size = 0.21;
        sb2Size = 0.19;
    } else if (lightMode == 3) {
        sb1Dir = normalize(vec3f(0.06, 0.32, -0.94));
        sb2Dir = normalize(vec3f(-0.56, 0.76, 0.33));
        sb1Col = vec3f(2.8, 2.68, 2.52);
        sb2Col = vec3f(1.15, 1.24, 1.38);
        sb1Size = 0.28;
        sb2Size = 0.18;
    } else {
        sb1Dir = normalize(vec3f(-0.56, 0.72, 0.41));
        sb2Dir = normalize(vec3f(0.68, 0.56, -0.47));
        sb1Col = select(vec3f(3.25, 3.14, 3.00), vec3f(3.15), lightMode == 1);
        sb2Col = select(vec3f(1.75, 1.92, 2.18), vec3f(1.85), lightMode == 1);
        sb1Size = 0.22;
        sb2Size = 0.20;
    }

    let u1 = normalize(cross(vec3f(0.0, 1.0, 0.0), sb1Dir));
    let v1 = cross(sb1Dir, u1);
    let d1 = dot(rd, sb1Dir);
    if (d1 > 0.2) {
        let uv1 = vec2f(dot(rd, u1), dot(rd, v1)) / d1;
        let box1 = abs(uv1) / vec2f(sb1Size * 1.32, sb1Size * 0.82);
        let mask1 = smoothstep(1.04, 0.88, max(box1.x, box1.y));
        let vig1 = 1.0 - 0.16 * dot(box1, box1);
        env = env + sb1Col * mask1 * clamp(vig1, 0.75, 1.0);
    }

    let u2 = normalize(cross(vec3f(0.0, 1.0, 0.0), sb2Dir));
    let v2 = cross(sb2Dir, u2);
    let d2 = dot(rd, sb2Dir);
    if (d2 > 0.2) {
        let uv2 = vec2f(dot(rd, u2), dot(rd, v2)) / d2;
        let box2 = abs(uv2) / vec2f(sb2Size * 1.08, sb2Size * 0.86);
        let mask2 = smoothstep(1.04, 0.86, max(box2.x, box2.y));
        let vig2 = 1.0 - 0.14 * dot(box2, box2);
        env = env + sb2Col * mask2 * clamp(vig2, 0.76, 1.0);
    }

    return env;
}

struct Lights {
    L1: vec3f,
    C1: vec3f,
    L2: vec3f,
    C2: vec3f,
};

fn getLights(lightMode: i32) -> Lights {
    var r: Lights;
    if (lightMode == 1) {
        r.L1 = normalize(vec3f(-0.56, 0.72, 0.41));
        r.C1 = vec3f(1.50);
        r.L2 = normalize(vec3f(0.68, 0.56, -0.47));
        r.C2 = vec3f(0.72);
    } else if (lightMode == 2) {
        r.L1 = normalize(vec3f(-0.88, 0.26, 0.39));
        r.C1 = vec3f(1.85, 1.75, 1.62);
        r.L2 = normalize(vec3f(0.64, 0.70, -0.32));
        r.C2 = vec3f(0.42, 0.48, 0.56);
    } else if (lightMode == 3) {
        r.L1 = normalize(vec3f(0.06, 0.34, -0.94));
        r.C1 = vec3f(1.75, 1.66, 1.54);
        r.L2 = normalize(vec3f(-0.56, 0.76, 0.33));
        r.C2 = vec3f(0.40, 0.45, 0.52);
    } else {
        r.L1 = normalize(vec3f(-0.56, 0.72, 0.41));
        r.C1 = vec3f(1.55, 1.49, 1.43);
        r.L2 = normalize(vec3f(0.68, 0.56, -0.47));
        r.C2 = vec3f(0.66, 0.74, 0.86);
    }
    return r;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn V_SmithGGX(NoV: f32, NoL: f32, a: f32) -> f32 {
    let a2 = a * a;
    let gv = NoL * sqrt(NoV * NoV * (1.0 - a2) + a2);
    let gl = NoV * sqrt(NoL * NoL * (1.0 - a2) + a2);
    return 0.5 / max(gv + gl, 1e-5);
}

fn evalGGX(N: vec3f, V: vec3f, L: vec3f, rough: f32, F0: vec3f) -> vec3f {
    let H = normalize(V + L);
    let NoV = max(dot(N, V), 0.001);
    let NoL = max(dot(N, L), 0.0);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);
    let a = max(rough * rough, 0.0018);
    let D = D_GGX(NoH, a);
    let Vis = V_SmithGGX(NoV, NoL, a);
    let F = F0 + (1.0 - F0) * pow(1.0 - VoH, 5.0);
    return D * Vis * F * NoL;
}

fn shadeSoapSuds(p: vec3f, N: vec3f, V: vec3f, lightMode: i32) -> vec3f {
    let foam = queryFoam(p);

    let edgeGap = max(foam.d2 - foam.d1, 0.0);
    let vertGap = max(foam.d3 - foam.d1, 0.0);
    let plateauMask = exp(-edgeGap * 36.0);
    let vertexMask = exp(-vertGap * 20.0);
    let wetChannel = clamp(plateauMask * 0.90 + vertexMask * 0.35, 0.0, 1.0);
    let capMask = 1.0 - wetChannel;

    let localN = normalize(p - foam.cellCenter + vec3f(1e-5));
    let NoV = clamp(dot(N, V), 0.001, 1.0);

    let openVal = clamp(u.open, 0.0, 1.0);
    let tFlow = u.time * 0.14;
    let swirlCoord = localN * 2.7 + vec3f(foam.cellId * 11.3, -tFlow * 0.45, foam.cellId * 5.7);
    let swirl1 = fbm3(swirlCoord);
    let swirl2 = fbm3(swirlCoord * 1.9 + vec3f(swirl1 * 1.65, tFlow * 0.35, -swirl1 * 1.2));

    let gravDrain = clamp(0.56 - 0.50 * localN.y, 0.0, 1.0);
    let cellPhase = fract(foam.cellId * 1.6180339);

    let baseNm = mix(240.0, 440.0, openVal) + cellPhase * mix(150.0, 260.0, openVal);
    let spanNm = mix(330.0, 720.0, openVal);
    let swirlAmp = mix(185.0, 320.0, openVal);

    var filmNm = baseNm + gravDrain * spanNm + (swirl2 - 0.5) * swirlAmp;
    filmNm = filmNm + wetChannel * 460.0;

    let irid = soapFilmIridescence(filmNm, NoV);
    let iridLuma = dot(irid, vec3f(0.2126, 0.7152, 0.0722));
    let satBoost = mix(1.52, 1.82, openVal) * capMask;
    var iridVivid = max(mix(vec3f(iridLuma), irid, satBoost), vec3f(0.0));
    if (lightMode == 1) {
        iridVivid = vec3f(iridLuma);
    }

    let lights = getLights(lightMode);
    let L1 = lights.L1;
    let C1 = lights.C1;
    let L2 = lights.L2;
    let C2 = lights.C2;

    let sh1 = calcSoftShadow(p, N, L1, 10.0);
    let sh2 = calcSoftShadow(p, N, L2, 8.0);
    let ao = calcAO(p, N);

    let F_grazing = pow(1.0 - NoV, 2.2);
    let F_fresnel = fresnelSchlick(NoV, 0.025);

    let capInterior = select(vec3f(0.14, 0.16, 0.19), vec3f(0.16), lightMode == 1);
    let plateauBody = select(vec3f(0.72, 0.76, 0.80), vec3f(0.68), lightMode == 1);
    let bodyAlbedo = mix(capInterior, plateauBody, wetChannel * 0.85);

    let wrap1 = clamp((dot(N, L1) + 0.35) / 1.35, 0.0, 1.0);
    let wrap2 = clamp((dot(N, L2) + 0.35) / 1.35, 0.0, 1.0);

    let sss1 = pow(clamp(dot(V, -L1 + N * 0.38), 0.0, 1.0), 3.0);
    let sss2 = pow(clamp(dot(V, -L2 + N * 0.38), 0.0, 1.0), 3.0);
    let thick1 = clamp(1.0 + mapHero(p + L1 * 0.24) * 2.5, 0.10, 1.0);
    let sssGain = select(0.26, 0.72, lightMode == 3);

    var diff = bodyAlbedo * (
        C1 * (wrap1 * mix(0.18, 1.0, sh1) + sss1 * sssGain * thick1) +
        C2 * (wrap2 * mix(0.22, 1.0, sh2) + sss2 * sssGain * 0.5)
    ) * (0.32 + 0.68 * ao);

    let eta = 1.0 / 1.15;
    let I = -V;
    let cosi = dot(N, I);
    let kRefr = 1.0 - eta * eta * (1.0 - cosi * cosi);
    var refrDir = vec3f(0.0);
    if (kRefr >= 0.0) {
        refrDir = eta * I - (eta * cosi + sqrt(kRefr)) * N;
    }
    let innerWall = exp(-abs(mapHero(p + refrDir * 0.08)) * 22.0);
    let wallTint = select(vec3f(0.34, 0.38, 0.44), vec3f(0.32), lightMode == 1);
    diff = diff + wallTint * innerWall * capMask * 0.12 * ao;

    let R = reflect(-V, N);
    let envRefl = sampleStudioEnv(R, lightMode);
    let envAmb = sampleStudioEnv(N, lightMode);
    diff = diff + bodyAlbedo * envAmb * 0.45 * ao;

    let capRough = mix(0.020, 0.065, wetChannel);
    let filmGate = mix(
        iridVivid * (0.95 + 1.45 * F_grazing) + vec3f(F_fresnel * 0.35),
        vec3f(0.12 + 0.85 * F_fresnel),
        wetChannel * 0.85,
    );
    let envSpec = envRefl * filmGate;

    var iridSheen = iridVivid * capMask * (0.14 + 0.78 * F_grazing)
                  * (0.35 + 0.65 * (sh1 * 0.7 + sh2 * 0.3)) * (0.45 + 0.55 * ao);
    if (lightMode == 1) {
        iridSheen = vec3f(dot(iridSheen, vec3f(0.2126, 0.7152, 0.0722)));
    }

    let F0_cap = mix(max(iridVivid * 0.35, vec3f(0.045)), vec3f(0.04), wetChannel);
    let spec1 = evalGGX(N, V, L1, capRough, F0_cap) * C1 * mix(0.20, 1.0, sh1);
    let spec2 = evalGGX(N, V, L2, capRough * 1.2, F0_cap) * C2 * mix(0.20, 1.0, sh2);

    let plateauRim = select(vec3f(0.84, 0.90, 0.96), vec3f(0.82), lightMode == 1)
                   * wetChannel * (0.16 + 0.42 * F_grazing)
                   * (0.35 + 0.65 * (sh1 * 0.65 + sh2 * 0.35)) * ao;

    var col = diff + envSpec + iridSheen + (spec1 + spec2) * 0.78 + plateauRim;

    if (lightMode == 3) {
        let rim = pow(1.0 - NoV, 2.8);
        let rimCol = mix(vec3f(0.95, 0.92, 0.86), iridVivid * 1.6 + vec3f(0.35), 0.55);
        col = col + rimCol * rim * (0.42 * capMask + 0.25 * wetChannel) * (0.4 + 0.6 * thick1);
    }

    return col;
}

fn shadeSlateBench(p: vec3f, V: vec3f, lightMode: i32) -> vec3f {
    let uv = p.xz;
    let grain1 = fbm2(uv * vec2f(2.6, 4.0) + vec2f(4.2, -1.7));
    let grain2 = fbm2(uv * 12.5 + vec2f(grain1 * 2.1));
    let micro = noise2(uv * 40.0);

    let eps = 0.008;
    let h0 = grain1 * 0.6 + grain2 * 0.3 + micro * 0.1;
    let hx = fbm2((uv + vec2f(eps, 0.0)) * vec2f(2.6, 4.0) + vec2f(4.2, -1.7)) * 0.6
           + fbm2((uv + vec2f(eps, 0.0)) * 12.5 + vec2f(grain1 * 2.1)) * 0.3;
    let hz = fbm2((uv + vec2f(0.0, eps)) * vec2f(2.6, 4.0) + vec2f(4.2, -1.7)) * 0.6
           + fbm2((uv + vec2f(0.0, eps)) * 12.5 + vec2f(grain1 * 2.1)) * 0.3;

    let dMound = mapHero(p + vec3f(0.0, 0.03, 0.0));
    let damp = clamp(smoothstep(0.62, 0.02, dMound + (grain1 - 0.5) * 0.16), 0.0, 1.0);

    let N = normalize(vec3f(
        (h0 - hx) * 0.26 * (1.0 - 0.68 * damp),
        1.0,
        (h0 - hz) * 0.26 * (1.0 - 0.68 * damp),
    ));

    let slateDry = select(
        vec3f(0.028, 0.031, 0.038) + vec3f(0.010, 0.012, 0.015) * grain1 + vec3f(0.005, 0.006, 0.008) * grain2,
        vec3f(0.034 + 0.012 * grain1 + 0.006 * grain2),
        lightMode == 1,
    );
    let albedo = slateDry * mix(1.0, 0.62, damp);

    let rough = mix(0.40 + 0.12 * grain2, 0.075 + 0.035 * micro, damp);

    let lights = getLights(lightMode);
    let L1 = lights.L1;
    let C1 = lights.C1;
    let L2 = lights.L2;
    let C2 = lights.C2;

    let sh1 = calcSoftShadow(p, N, L1, 9.0);
    let sh2 = calcSoftShadow(p, N, L2, 7.0);
    let ao = calcAO(p, N);

    let NoL1 = max(dot(N, L1), 0.0);
    let NoL2 = max(dot(N, L2), 0.0);
    let NoV = max(dot(N, V), 0.001);

    let envAmb = sampleStudioEnv(N, lightMode);
    let diff = albedo * (
        C1 * NoL1 * sh1 +
        C2 * NoL2 * sh2 +
        envAmb * 0.60 + vec3f(0.014)
    ) * ao;

    let R = reflect(-V, N);
    let envRefl = sampleStudioEnv(R, lightMode);
    let F = fresnelSchlick(NoV, mix(0.032, 0.048, damp));

    let specDirect = (
        evalGGX(N, V, L1, rough, vec3f(0.04)) * C1 * sh1 +
        evalGGX(N, V, L2, rough, vec3f(0.04)) * C2 * sh2
    );

    let foamBounce = select(vec3f(0.20, 0.19, 0.24), vec3f(0.18), lightMode == 1)
                   * damp * smoothstep(0.65, 0.0, dMound) * (0.25 + 0.75 * (sh1 * 0.6 + sh2 * 0.4));

    var col = diff
            + envRefl * F * mix(0.22, 0.72, damp) * ao
            + specDirect * mix(0.40, 0.92, damp)
            + foamBounce * 0.16;

    let distFade = smoothstep(4.2, 12.5, length(p.xz));
    let bgHorizon = sampleStudioEnv(normalize(vec3f(p.x, 0.02, p.z)), lightMode);
    col = mix(col, bgHorizon, distFade * 0.88);

    return col;
}

fn acesFilm(x0: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x0 * (a * x0 + b)) / (x0 * (c * x0 + d) + e), vec3f(0.0), vec3f(1.0));
}

fn linearToSRGB(c: vec3f) -> vec3f {
    return pow(clamp(c, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / u.res.y;

    var ro: vec3f;
    var ta: vec3f;
    var fl: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.24, 1.08, 1.92);
        ta = vec3f(0.02, 0.46, 0.06);
        fl = 2.45;
    } else {
        ro = vec3f(0.14, 2.28, 4.95);
        ta = vec3f(0.00, 0.36, 0.00);
        fl = 1.95;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fl * cw);

    var t = 0.0;
    let tMax = 20.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.0007) {
            hit = true;
            break;
        }
        t = t + d * 0.88;
        if (t > tMax) { break; }
    }

    var col: vec3f;
    if (hit) {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        if (isBench) {
            col = shadeSlateBench(p, -rd, u.light_mode);
        } else {
            let N = calcNormal(p);
            col = shadeSoapSuds(p, N, -rd, u.light_mode);
        }
    } else {
        col = sampleStudioEnv(rd, u.light_mode);
    }

    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(g);
    }

    let exposure = select(1.05, 0.92, u.light_mode == 3);
    col = acesFilm(col * exposure);

    col = mix(vec3f(0.0020), vec3f(0.910), col);
    col = linearToSRGB(col);

    let q = frag_coord.xy / u.res - 0.5;
    col = col * (1.0 - 0.09 * dot(q, q));

    return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
