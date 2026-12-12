// Open-cell polyurethane sponge
// Ported from foams/lib/03_open_cell_polyurethane_sponge.glsl.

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

fn hash33(p0: vec3f) -> vec3f {
    var p = fract(p0 * vec3f(0.1031, 0.1030, 0.0973));
    p = p + vec3f(dot(p, p.yxz + 33.33));
    return fract((p.xxy + p.yxx) * p.zyx);
}

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.xyx) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn noise3(x: vec3f) -> f32 {
    let i = floor(x);
    var f = fract(x);
    f = f * f * (3.0 - 2.0 * f);
    let n000 = hash33(i + vec3f(0.0, 0.0, 0.0)).x;
    let n100 = hash33(i + vec3f(1.0, 0.0, 0.0)).x;
    let n010 = hash33(i + vec3f(0.0, 1.0, 0.0)).x;
    let n110 = hash33(i + vec3f(1.0, 1.0, 0.0)).x;
    let n001 = hash33(i + vec3f(0.0, 0.0, 1.0)).x;
    let n101 = hash33(i + vec3f(1.0, 0.0, 1.0)).x;
    let n011 = hash33(i + vec3f(0.0, 1.0, 1.0)).x;
    let n111 = hash33(i + vec3f(1.0, 1.0, 1.0)).x;
    return mix(
        mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
        mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
        f.z,
    );
}

const BOX_HALF: vec3f = vec3f(1.12, 0.56, 0.76);
const BOX_CENTER: vec3f = vec3f(0.0, 0.56, 0.0);

fn sdRoundBox(p: vec3f, b: vec3f, r: f32) -> f32 {
    let q = abs(p) - b + r;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

fn sdSpongeEnvelope(p: vec3f) -> f32 {
    var q = p - BOX_CENTER;
    let cutWave = (sin(q.x * 5.2 + q.z * 3.1) * 0.0035 +
                   sin(q.z * 7.8 - q.y * 4.3) * 0.0025);
    let bottomMask = smoothstep(0.0, 0.12, p.y);
    q = vec3f(q.x + cutWave * bottomMask, q.y, q.z + cutWave * bottomMask);
    return sdRoundBox(q, BOX_HALF, 0.022);
}

fn voronoiStrutField(x: vec3f, rBase: f32) -> vec3f {
    let n = floor(x);
    let f = fract(x);

    var mr = vec3f(0.0);
    var md = 8.0;
    var cellId = 0.0;

    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let h = hash33(n + g);
                let o = 0.12 + 0.76 * h;
                let r = g + o - f;
                let d = dot(r, r);
                if (d < md) {
                    md = d;
                    mr = r;
                    cellId = h.x;
                }
            }
        }
    }

    var f1 = 8.0;
    var f2 = 8.0;
    var f3 = 8.0;

    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let h = hash33(n + g);
                let o = 0.12 + 0.76 * h;
                let r = g + o - f;
                let diff = r - mr;
                let dd = dot(diff, diff);
                if (dd > 1e-5) {
                    let dPlane = dot(0.5 * (mr + r), diff) * inverseSqrt(dd);
                    if (dPlane < f1) {
                        f3 = f2;
                        f2 = f1;
                        f1 = dPlane;
                    } else if (dPlane < f2) {
                        f3 = f2;
                        f2 = dPlane;
                    } else if (dPlane < f3) {
                        f3 = dPlane;
                    }
                }
            }
        }
    }

    let dEdge = length(vec2f(f1, f2));

    let nodeFactor = exp(-f3 * 3.8);
    let rLocal = rBase * (1.0 + 0.55 * nodeFactor);

    let cusp = exp(-f1 * (9.5 / max(rBase, 0.05))) * smoothstep(rLocal * 2.3, 0.0, f2);
    var dConcave = dEdge - rLocal - rLocal * 0.28 * cusp;

    dConcave = dConcave + 0.008 * (1.0 - nodeFactor);

    return vec3f(dConcave, nodeFactor, cellId);
}

fn mapHeroDetailed(p: vec3f) -> vec4f {
    let dBox = sdSpongeEnvelope(p);
    if (dBox > 0.075) {
        return vec4f(dBox, 0.0, 0.0, dBox);
    }

    let openAmt = clamp(u.open, 0.0, 1.0);
    let cellScale = mix(6.8, 3.0, openAmt);
    let rBase = mix(0.142, 0.088, openAmt);

    let edgeBand = smoothstep(0.055, 0.0, abs(dBox));
    var q = p;
    q = vec3f(q.x + edgeBand * 0.018 * sin(p.z * 9.0 + p.y * 6.0), q.y,
              q.z + edgeBand * 0.014 * cos(p.x * 8.0 - p.y * 5.0));

    let baseSquish = smoothstep(0.08, 0.0, p.y);
    q = vec3f(q.x, q.y * (1.0 + 0.08 * baseSquish), q.z);

    let v = voronoiStrutField(q * cellScale + vec3f(1.7, 0.4, 2.3), rBase);
    var dStruts = v.x / cellScale;

    dStruts = dStruts - 0.0022 * edgeBand * smoothstep(0.018, 0.0, abs(dStruts));

    let dHero = max(dBox, dStruts);
    return vec4f(dHero, v.y, v.z, dBox);
}

fn mapHero(p: vec3f) -> f32 {
    return mapHeroDetailed(p).x;
}

fn mapScene(p: vec3f) -> f32 {
    return min(mapHero(p), p.y);
}

fn calcHeroNormal(p: vec3f, eps: f32) -> vec3f {
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * eps) +
        k.yyx * mapHero(p + k.yyx * eps) +
        k.yxy * mapHero(p + k.yxy * eps) +
        k.xxx * mapHero(p + k.xxx * eps),
    );
}

fn softShadowHero(p: vec3f, N: vec3f, L: vec3f, maxDist: f32, k: f32) -> f32 {
    let ro = p + N * 0.014;
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        if (t > maxDist) { break; }
        let h = mapHero(ro + L * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t = t + max(h, 0.015);
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, N: vec3f, isBench: bool) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let hr = 0.012 + 0.032 * f32(i) * f32(i) * 0.42;
        let sp = p + N * hr;
        let d = select(mapScene(sp), mapHero(sp), isBench);
        occ = occ + max(0.0, hr - d) * sca;
        sca = sca * 0.72;
    }
    return clamp(1.0 - 3.2 * occ, 0.0, 1.0);
}

fn calcTransmission(p: vec3f, L: vec3f) -> f32 {
    let t1 = mapHero(p + L * 0.038);
    let t2 = mapHero(p + L * 0.105);
    let t3 = mapHero(p + L * 0.210);
    let openPath = smoothstep(-0.006, 0.028, t1) * 0.45 +
                   smoothstep(-0.008, 0.036, t2) * 0.35 +
                   smoothstep(-0.010, 0.045, t3) * 0.20;
    return clamp(openPath, 0.0, 1.0);
}

fn sampleStudioEnv(dir: vec3f, lightMode: i32) -> vec3f {
    let d = normalize(dir);
    let neutral = (lightMode == 1);

    let up = clamp(d.y * 0.5 + 0.5, 0.0, 1.0);
    let lowCol = select(vec3f(0.085, 0.082, 0.078), vec3f(0.09), neutral);
    let midCol = select(vec3f(0.21, 0.205, 0.20), vec3f(0.20), neutral);
    let topCol = select(vec3f(0.30, 0.31, 0.33), vec3f(0.32), neutral);
    var env = mix(lowCol, midCol, smoothstep(0.28, 0.58, up));
    env = mix(env, topCol, smoothstep(0.55, 0.95, up));

    let overhead = smoothstep(0.65, 0.92, d.y) * smoothstep(0.75, 0.25, abs(d.x)) * smoothstep(0.75, 0.25, abs(d.z));
    let ohCol = select(vec3f(1.18, 1.16, 1.12), vec3f(1.15), neutral);
    env = env + ohCol * overhead * select(0.95, 0.45, lightMode == 3);

    var keyDir = vec3f(0.0);
    var keySize = 0.0;
    var keyCol = vec3f(0.0);
    if (lightMode == 2) {
        keyDir = normalize(vec3f(-0.92, 0.24, 0.30));
        keySize = 0.88;
        keyCol = vec3f(1.85, 1.78, 1.66);
    } else if (lightMode == 3) {
        keyDir = normalize(vec3f(0.08, 0.32, -0.94));
        keySize = 0.78;
        keyCol = vec3f(2.20, 2.05, 1.82);
    } else {
        keyDir = normalize(vec3f(-0.62, 0.64, 0.46));
        keySize = 0.82;
        keyCol = select(vec3f(1.75, 1.68, 1.56), vec3f(1.65), neutral);
    }
    let keySoftbox = smoothstep(keySize - 0.14, keySize + 0.08, dot(d, keyDir));
    env = env + keyCol * keySoftbox;

    let rimDir = normalize(vec3f(0.76, 0.42, -0.49));
    let rimBox = smoothstep(0.78, 0.94, dot(d, rimDir));
    let rimCol = select(vec3f(0.92, 0.96, 1.05), vec3f(0.95), neutral);
    env = env + rimCol * rimBox * select(0.85, 0.55, lightMode == 3);

    let negFlagR = smoothstep(0.55, 0.88, dot(d, normalize(vec3f(0.92, 0.06, 0.38)))) * smoothstep(0.45, 0.05, abs(d.y));
    let negFlagL = smoothstep(0.62, 0.92, dot(d, normalize(vec3f(-0.85, 0.02, -0.52)))) * smoothstep(0.40, 0.05, abs(d.y));
    env = env * (1.0 - 0.58 * negFlagR) * (1.0 - 0.48 * negFlagL);

    return env;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / (3.14159265 * d * d + 1e-6);
}

fn G_Smith(NoV: f32, NoL: f32, r: f32) -> f32 {
    var k = (r + 1.0);
    k = (k * k) / 8.0;
    let gv = NoV / (NoV * (1.0 - k) + k);
    let gl = NoL / (NoL * (1.0 - k) + k);
    return gv * gl;
}

fn F_Schlick(VoH: f32, F0: vec3f) -> vec3f {
    return F0 + (1.0 - F0) * pow(clamp(1.0 - VoH, 0.0, 1.0), 5.0);
}

fn evalDirectLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, F0: vec3f) -> vec3f {
    let H = normalize(V + L);
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 0.001);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let a = rough * rough;
    let D = D_GGX(NoH, a);
    let G = G_Smith(NoV, NoL, rough);
    let F = F_Schlick(VoH, F0);

    let spec = (D * G * F) / (4.0 * NoV * NoL + 1e-4);
    let kD = (1.0 - F);
    let diff = kD * albedo / 3.14159265;
    return (diff + spec) * lightCol * NoL;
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

    let drift = sin(u.time * 0.25) * 0.08;
    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(-1.38 + drift * 0.25, 1.42, 1.48);
        ta = vec3f(-0.46, 0.78, 0.34);
        fov = 2.65;
    } else {
        ro = vec3f(-2.35 + drift * 0.65, 1.85, 2.75);
        ta = vec3f(0.0, 0.48, 0.0);
        fov = 1.62;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + fov * ww);

    var t = 0.0;
    let tMax = 18.0;
    let hitEps = select(0.0008, 0.00045, u.cam_mode == 1);
    var hit = false;

    for (var i: i32 = 0; i < 168; i = i + 1) {
        let p = ro + rd * t;
        let dBox = sdSpongeEnvelope(p);
        var dScene: f32;
        var stepScale: f32;
        if (dBox > 0.075) {
            dScene = min(dBox, p.y);
            stepScale = 0.92;
        } else {
            dScene = mapScene(p);
            stepScale = 0.52;
        }

        if (dScene < hitEps) {
            hit = true;
            break;
        }
        t = t + max(dScene * stepScale, hitEps * 0.65);
        if (t > tMax) { break; }
    }

    var col: vec3f;
    let neutral = (u.light_mode == 1);

    if (!hit) {
        col = sampleStudioEnv(rd, u.light_mode);
        let horiz = exp(-abs(rd.y) * 5.0);
        let bgTint = select(vec3f(0.17, 0.165, 0.155), vec3f(0.16), neutral);
        col = mix(col, bgTint, 0.35 * horiz);
    } else {
        let p = ro + rd * t;
        let V = -rd;

        let heroInfo = mapHeroDetailed(p);
        let dHero = heroInfo.x;
        let isBench = (p.y <= dHero + 0.001);

        var keyDir = vec3f(0.0);
        var keyCol = vec3f(0.0);
        var fillDir = vec3f(0.0);
        var fillCol = vec3f(0.0);
        var rimDir = vec3f(0.0);
        var rimCol = vec3f(0.0);
        var shadowK = 8.0;

        if (u.light_mode == 1) {
            keyDir = normalize(vec3f(-0.62, 0.64, 0.46));
            keyCol = vec3f(2.45);
            fillDir = normalize(vec3f(0.72, 0.45, 0.52));
            fillCol = vec3f(0.75);
            rimDir = normalize(vec3f(0.45, 0.52, -0.72));
            rimCol = vec3f(1.10);
            shadowK = 7.5;
        } else if (u.light_mode == 2) {
            keyDir = normalize(vec3f(-0.92, 0.24, 0.30));
            keyCol = vec3f(3.10, 2.92, 2.65);
            fillDir = normalize(vec3f(0.75, 0.55, 0.35));
            fillCol = vec3f(0.42, 0.46, 0.54);
            rimDir = normalize(vec3f(0.55, 0.38, -0.74));
            rimCol = vec3f(0.85, 0.88, 0.96);
            shadowK = 10.5;
        } else if (u.light_mode == 3) {
            keyDir = normalize(vec3f(0.08, 0.32, -0.94));
            keyCol = vec3f(3.55, 3.22, 2.72);
            fillDir = normalize(vec3f(-0.55, 0.58, 0.60));
            fillCol = vec3f(0.62, 0.65, 0.72);
            rimDir = normalize(vec3f(0.72, 0.48, -0.50));
            rimCol = vec3f(1.45, 1.32, 1.10);
            shadowK = 6.5;
        } else {
            keyDir = normalize(vec3f(-0.62, 0.64, 0.46));
            keyCol = vec3f(2.65, 2.50, 2.28);
            fillDir = normalize(vec3f(0.74, 0.46, 0.48));
            fillCol = vec3f(0.68, 0.74, 0.84);
            rimDir = normalize(vec3f(0.48, 0.50, -0.72));
            rimCol = vec3f(1.30, 1.24, 1.15);
            shadowK = 7.5;
        }

        if (isBench) {
            let N = vec3f(0.0, 1.0, 0.0);
            let grain = noise3(vec3f(p.xz * 22.0, 1.0)) * 0.035 +
                        noise3(vec3f(p.xz * 65.0, 3.7)) * 0.018;
            let benchBase = select(vec3f(0.33, 0.325, 0.315), vec3f(0.32), neutral);
            let albedo = benchBase + (grain - 0.026);
            let rough = clamp(0.46 + (grain - 0.026) * 2.2, 0.32, 0.65);
            let F0 = vec3f(0.04);

            let shKey = softShadowHero(p, N, keyDir, 5.0, shadowK);
            let shRim = softShadowHero(p, N, rimDir, 4.5, 6.0);
            let ao = calcAO(p, N, true);

            let distToBlock = max(sdSpongeEnvelope(p), 0.0);
            let bounceMask = exp(-distToBlock * 3.8) * (0.35 + 0.65 * shKey);
            let spongeBounce = select(vec3f(0.24, 0.14, 0.03), vec3f(0.08), neutral);

            let direct = evalDirectLight(N, V, keyDir, keyCol, albedo, rough, F0) * shKey
                       + evalDirectLight(N, V, fillDir, fillCol, albedo, rough, F0) * (0.45 + 0.55 * ao)
                       + evalDirectLight(N, V, rimDir, rimCol, albedo, rough, F0) * shRim;

            let R = reflect(-V, N);
            let envSpec = sampleStudioEnv(R, u.light_mode);
            let envDiff = sampleStudioEnv(N, u.light_mode);
            let F = F_Schlick(max(dot(N, V), 0.0), F0);

            let ambient = envDiff * albedo * (1.0 - F) * (0.30 + 0.70 * ao)
                        + envSpec * F * (1.0 - rough * 0.65) * (0.25 + 0.75 * ao)
                        + spongeBounce * albedo * bounceMask;

            col = direct + ambient;

            let fog = 1.0 - exp(-0.011 * t * t);
            let bgCol = sampleStudioEnv(rd, u.light_mode);
            col = mix(col, bgCol, clamp(fog, 0.0, 1.0));
        } else {
            let nEps = select(0.00135, 0.00075, u.cam_mode == 1);
            let N = calcHeroNormal(p, nEps);

            let nodeFactor = heroInfo.y;
            let cellId = heroInfo.z;
            let dBox = heroInfo.w;

            let depthInBlock = clamp(-dBox, 0.0, 0.55);
            let cutSurfaceMask = smoothstep(0.012, 0.0, abs(dBox));

            let microTex = noise3(p * 42.0);
            let warmOchre = vec3f(0.84, 0.58, 0.16);
            let paleYellow = vec3f(0.92, 0.73, 0.30);
            let deepAmber = vec3f(0.68, 0.41, 0.09);

            var spongeAlbedo = mix(paleYellow, warmOchre, 0.55 + 0.30 * nodeFactor);
            spongeAlbedo = mix(spongeAlbedo, deepAmber, 0.22 * (1.0 - cellId));
            spongeAlbedo = mix(spongeAlbedo, paleYellow * 1.04, 0.28 * cutSurfaceMask);
            spongeAlbedo = spongeAlbedo * (0.94 + 0.12 * microTex);

            if (neutral) {
                let lum = dot(spongeAlbedo, vec3f(0.2126, 0.7152, 0.0722));
                spongeAlbedo = vec3f(lum * 0.92);
            }

            let rough = clamp(0.42 - 0.08 * cutSurfaceMask + 0.08 * (microTex - 0.5), 0.26, 0.58);
            let F0 = vec3f(0.042);

            let shKey = softShadowHero(p, N, keyDir, 3.2, shadowK);
            let shRim = softShadowHero(p, N, rimDir, 2.8, 6.0);
            let localAO = calcAO(p, N, false);

            let cavityDepthAO = exp(-depthInBlock * 4.8);
            let combinedAO = clamp(localAO * (0.28 + 0.72 * cavityDepthAO), 0.04, 1.0);

            let multiBounceTint = select(
                mix(vec3f(0.42, 0.18, 0.025), vec3f(1.0), pow(combinedAO, 0.72)),
                vec3f(combinedAO),
                neutral,
            );

            let direct = evalDirectLight(N, V, keyDir, keyCol, spongeAlbedo, rough, F0) * shKey
                       + evalDirectLight(N, V, fillDir, fillCol, spongeAlbedo, rough, F0) * (0.25 + 0.75 * combinedAO)
                       + evalDirectLight(N, V, rimDir, rimCol, spongeAlbedo, rough, F0) * shRim;

            let transKey = calcTransmission(p, keyDir);
            let transRim = calcTransmission(p, rimDir);
            let edgeThin = exp(-depthInBlock * 3.4);
            let strutThin = 1.0 - 0.45 * nodeFactor;

            let backScatterKey = pow(clamp(dot(V, -keyDir + N * 0.38), 0.0, 1.0), 2.6);
            let backScatterRim = pow(clamp(dot(V, -rimDir + N * 0.35), 0.0, 1.0), 2.4);
            let wrapKey = clamp((dot(N, keyDir) + 0.55) / 1.55, 0.0, 1.0);

            let sssTint = select(vec3f(1.0, 0.50, 0.09), vec3f(0.72), neutral);
            let sssBoost = select(0.78, 1.55, u.light_mode == 3);
            var sss = sssTint * keyCol * (backScatterKey * transKey * 0.85 + wrapKey * 0.22 * (0.35 + 0.65 * shKey))
                    * (0.35 + 0.65 * edgeThin) * strutThin * sssBoost;
            sss = sss + sssTint * rimCol * (backScatterRim * transRim * 0.65) * (0.4 + 0.6 * edgeThin) * strutThin;

            let R = reflect(-V, N);
            let envSpec = sampleStudioEnv(R, u.light_mode);
            let envDiff = sampleStudioEnv(N, u.light_mode);
            let F = F_Schlick(max(dot(N, V), 0.0), F0);

            let fresnelRim = pow(1.0 - max(dot(N, V), 0.0), 3.2);
            let ambient = envDiff * spongeAlbedo * (1.0 - F) * multiBounceTint * 0.78
                        + envSpec * F * (1.0 - rough * 0.55) * (0.22 + 0.78 * combinedAO) * 1.15
                        + envSpec * spongeAlbedo * fresnelRim * 0.16 * combinedAO;

            col = direct + sss + ambient;
        }
    }

    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(g);
    }

    let exposure = select(0.90, 0.84, u.light_mode == 3);
    col = acesToneMap(col * exposure);

    let q = frag_coord.xy / u.res;
    let vig = 0.88 + 0.12 * pow(16.0 * q.x * q.y * (1.0 - q.x) * (1.0 - q.y), 0.18);
    col = col * vig;

    col = col * 0.915 + vec3f(0.0018);

    col = pow(col, vec3f(1.0 / 2.2));
    return vec4f(col, 1.0);
}
