// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Steel heat-tempering thin-film iron-oxide band. Ported from
// thermal/lib/02_steel_heat_tempering_oxide_band.glsl. The GLSL study declares
// only the five core uniforms, so the standard 32-byte Uniforms block covers it.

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
const INV_PI: f32 = 0.31830988618;
const BAR_ANGLE: f32 = -0.22;
const BRICK_H: f32 = 0.14;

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

fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uv = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash12(i + vec2f(0.0, 0.0)), hash12(i + vec2f(1.0, 0.0)), uv.x),
        mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), uv.x),
        uv.y
    );
}

fn fbm2(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * vnoise2(p);
        p = m * p * 2.03 + vec2f(13.7, 7.3);
        a = a * 0.5;
    }
    return v;
}

fn voronoiPit(p: vec2f) -> f32 {
    let n = floor(p);
    let f = fract(p);
    var dMin = 8.0;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let g = vec2f(f32(i), f32(j));
            let o = hash22(n + g);
            let r = g + o - f;
            let d = dot(r, r);
            dMin = min(dMin, d);
        }
    }
    return sqrt(dMin);
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn toBarLocal(p: vec3f) -> vec3f {
    var q = p - vec3f(0.0, BRICK_H + 0.125, 0.0);
    let xz = rot2(-BAR_ANGLE) * q.xz;
    q = vec3f(xz.x, q.y, xz.y);
    return q;
}

fn toBrickLocal(p: vec3f) -> vec3f {
    var q = p - vec3f(0.0, BRICK_H * 0.5, 0.0);
    let xz = rot2(-BAR_ANGLE * 0.55) * q.xz;
    q = vec3f(xz.x, q.y, xz.y);
    return q;
}

fn sdBox(p: vec3f, b: vec3f) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn sdChamferBox(p: vec3f, b: vec3f, ch: f32, r: f32) -> f32 {
    let q = abs(p) - b;
    let dBox = length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
    let cXY = (q.x + q.y + ch) * 0.70710678;
    let cYZ = (q.y + q.z + ch) * 0.70710678;
    let cXZ = (q.x + q.z + ch) * 0.70710678;
    let dOct = max(cXY, max(cYZ, cXZ));
    let d = max(dBox, dOct);
    return d - r;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn mapSteelBar(p: vec3f) -> f32 {
    let q = toBarLocal(p);
    var d = sdChamferBox(q, vec3f(1.18, 0.120, 0.295), 0.036, 0.0045);

    let boreP = q.xz - vec2f(0.95, 0.0);
    let dBore = length(boreP) - 0.068;
    let dCountersink = length(boreP) - (0.068 + max(0.0, q.y - 0.088) * 0.95);
    let dHole = min(dBore, dCountersink);
    d = smax(d, -dHole, 0.004);

    let gx = q.x - 0.56;
    if (abs(gx) < 0.18 && q.y > 0.08 && abs(q.z) < 0.255) {
        let rep = gx + 0.04 - 0.08 * floor((gx + 0.04) / 0.08) - 0.04;
        let groove = max(abs(rep) - 0.0032, -(q.y - 0.119));
        d = max(d, -groove * 0.45);
    }

    let tipMask = smoothstep(-0.76, -1.06, q.x);
    if (tipMask > 0.001) {
        let pit = voronoiPit(q.xz * 26.0 + vec2f(q.y * 18.0, 3.1));
        let micro = fbm2(q.xz * 19.0 + q.y * 9.0);
        let pitDepth = smoothstep(0.36, 0.08, pit) * 0.0032 + (micro - 0.5) * 0.0014;
        d = d + pitDepth * tipMask;
    }

    return d;
}

fn mapFirebrick(p: vec3f) -> f32 {
    let q = toBrickLocal(p);
    var d = sdChamferBox(q, vec3f(1.42, BRICK_H * 0.5 - 0.004, 0.52), 0.018, 0.004);
    let kiln = (fbm2(q.xz * 6.5 + vec2f(2.1, -1.4)) - 0.5) * 0.0022;
    d = d + kiln;
    return d;
}

fn mapHero(p: vec3f) -> f32 {
    return min(mapSteelBar(p), mapFirebrick(p));
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcNormal(p: vec3f) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let h = 0.0007;
    return normalize(
        k.xyy * mapScene(p + k.xyy * h) +
        k.yyx * mapScene(p + k.yyx * h) +
        k.yxy * mapScene(p + k.yxy * h) +
        k.xxx * mapScene(p + k.xxx * h)
    );
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + rd * t);
        if (h < 0.0006) { return 0.0; }
        res = min(res, k * h / t);
        t = t + max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.014 + 0.036 * f32(i);
        let d = mapScene(p + n * h);
        occ = occ + (h - d) * sca;
        sca = sca * 0.72;
    }
    return clamp(1.0 - 2.3 * occ, 0.18, 1.0);
}

fn oxideSpectrum(heatCoord: f32, NdotV: f32) -> vec3f {
    let sin2i = max(0.0, 1.0 - NdotV * NdotV);
    let cosT = sqrt(max(0.15, 1.0 - sin2i / (2.40 * 2.40)));

    let s = clamp(heatCoord * (0.86 + 0.16 * cosT), 0.0, 1.0);

    let cSilver = vec3f(0.76, 0.78, 0.81);
    let cStraw = vec3f(0.84, 0.74, 0.44);
    let cBronze = vec3f(0.68, 0.37, 0.12);
    let cCrimson = vec3f(0.46, 0.11, 0.28);
    let cPeacock = vec3f(0.11, 0.24, 0.62);
    let cSlate = vec3f(0.28, 0.33, 0.39);
    let cScale = vec3f(0.16, 0.17, 0.19);

    var col = cSilver;
    col = mix(col, cStraw, smoothstep(0.10, 0.25, s));
    col = mix(col, cBronze, smoothstep(0.26, 0.42, s));
    col = mix(col, cCrimson, smoothstep(0.42, 0.56, s));
    col = mix(col, cPeacock, smoothstep(0.56, 0.71, s));
    col = mix(col, cSlate, smoothstep(0.71, 0.85, s));
    col = mix(col, cScale, smoothstep(0.85, 0.97, s));

    let opd = s * 520.0 * cosT;
    let airy = 0.5 + 0.5 * cos(2.0 * PI * opd / vec3f(635.0, 540.0, 455.0) + vec3f(0.0, 0.4, 0.9));
    let bandStrength = smoothstep(0.08, 0.22, s) * (1.0 - smoothstep(0.76, 0.94, s));
    col = col * mix(vec3f(1.0), 0.84 + 0.32 * airy, bandStrength * 0.42);

    return col;
}

fn computeThermalCoord(qBar: vec3f) -> f32 {
    let uCoord = clamp((1.18 - qBar.x) / 2.36, 0.0, 1.0);

    let edgeLead = 0.042 * (qBar.z * qBar.z / (0.295 * 0.295)) + 0.015 * max(0.0, qBar.y / 0.12);
    let waviness = (fbm2(vec2f(qBar.x * 3.8, qBar.z * 5.2) + vec2f(1.7, -0.9)) - 0.5) * 0.048;

    let uEff = uCoord + edgeLead + waviness;

    let openShift = mix(-0.18, 0.22, clamp(u.open, 0.0, 1.0));
    let front = smoothstep(0.14 - openShift, 0.96 - openShift * 0.45, uEff);
    return clamp(front, 0.0, 1.0);
}

fn sampleStudioEnv(dir: vec3f, lightMode: i32) -> vec3f {
    let d = normalize(dir);
    let y = d.y;

    let skyLow = vec3f(0.055, 0.058, 0.064);
    let skyMid = vec3f(0.125, 0.132, 0.145);
    let skyHigh = vec3f(0.185, 0.195, 0.215);
    var env = mix(skyLow, skyMid, smoothstep(-0.25, 0.18, y));
    env = mix(env, skyHigh, smoothstep(0.18, 0.85, y));

    if (lightMode == 1) {
        let lum = dot(env, vec3f(0.2126, 0.7152, 0.0722));
        env = vec3f(lum);
    }

    var sb1Dir = normalize(vec3f(0.15, 0.90, 0.38));
    if (lightMode == 2) { sb1Dir = normalize(vec3f(-0.78, 0.22, 0.58)); }
    if (lightMode == 3) { sb1Dir = normalize(vec3f(-0.12, 0.48, -0.87)); }

    let up = vec3f(0.0, 1.0, 0.0);
    let s1R = normalize(cross(up, sb1Dir));
    let s1U = cross(sb1Dir, s1R);
    let u1 = dot(d, s1R);
    let v1 = dot(d, s1U);
    let f1 = dot(d, sb1Dir);
    let box1 = smoothstep(0.52, 0.36, abs(u1)) * smoothstep(0.26, 0.14, abs(v1)) * smoothstep(0.2, 0.45, f1);
    var c1 = vec3f(2.65, 2.55, 2.40);
    if (lightMode == 1) {
        c1 = vec3f(2.4);
    } else if (lightMode == 2) {
        c1 = vec3f(2.9, 2.75, 2.55);
    } else if (lightMode == 3) {
        c1 = vec3f(3.1, 3.05, 2.95);
    }
    env = env + c1 * box1;

    var sb2Dir = normalize(vec3f(-0.72, 0.52, 0.46));
    if (lightMode == 2) { sb2Dir = normalize(vec3f(0.82, 0.35, -0.45)); }
    if (lightMode == 3) { sb2Dir = normalize(vec3f(0.65, 0.40, -0.64)); }
    let fillMask = pow(max(0.0, dot(d, sb2Dir)), 7.0);
    var c2 = vec3f(1.10, 1.24, 1.48);
    if (lightMode == 1) { c2 = vec3f(1.15); }
    env = env + c2 * fillMask;

    let sb3Dir = normalize(vec3f(0.68, 0.24, 0.69));
    let warmCard = pow(max(0.0, dot(d, sb3Dir)), 10.0);
    var c3 = vec3f(1.15, 0.96, 0.74);
    if (lightMode == 1) { c3 = vec3f(0.75); }
    let warmScale = select(0.85, 0.35, lightMode == 3);
    env = env + c3 * warmCard * warmScale;

    let nf1Dir = normalize(vec3f(-0.35, 0.42, 0.84));
    let nf2Dir = normalize(vec3f(0.84, 0.32, -0.44));
    let flag1 = smoothstep(0.74, 0.92, dot(d, nf1Dir));
    let flag2 = smoothstep(0.78, 0.94, dot(d, nf2Dir));
    env = env * (1.0 - 0.72 * flag1) * (1.0 - 0.68 * flag2);

    let groundBounce = smoothstep(0.05, -0.35, y);
    var gCol = vec3f(0.082, 0.074, 0.068);
    if (lightMode == 1) { gCol = vec3f(0.075); }
    env = mix(env, gCol, groundBounce * 0.75);

    return env;
}

fn D_GGX_Aniso(NdotH: f32, TdotH: f32, BdotH: f32, ax: f32, ay: f32) -> f32 {
    let a2 = ax * ay;
    let v = vec3f(ay * TdotH, ax * BdotH, a2 * NdotH);
    let v2 = dot(v, v);
    let w2 = a2 / max(v2, 1e-6);
    return a2 * w2 * w2 * INV_PI;
}

fn V_SmithGGX_Aniso(NdotV: f32, NdotL: f32, TdotV: f32, BdotV: f32, TdotL: f32, BdotL: f32, ax: f32, ay: f32) -> f32 {
    let lambdaV = NdotL * length(vec3f(ax * TdotV, ay * BdotV, NdotV));
    let lambdaL = NdotV * length(vec3f(ax * TdotL, ay * BdotL, NdotL));
    return 0.5 / max(lambdaV + lambdaL, 1e-5);
}

fn F_Schlick(VdotH: f32, F0: vec3f) -> vec3f {
    let f = pow(clamp(1.0 - VdotH, 0.0, 1.0), 5.0);
    return F0 + (vec3f(1.0) - F0) * f;
}

fn evalAnisoPBR(N: vec3f, V: vec3f, L: vec3f, T: vec3f, B: vec3f,
    albedo: vec3f, F0: vec3f, metallic: f32, ax: f32, ay: f32, lightCol: vec3f) -> vec3f {
    let NdotL = max(dot(N, L), 0.0);
    let NdotV = max(dot(N, V), 1e-4);
    if (NdotL <= 0.0) { return vec3f(0.0); }

    let H = normalize(V + L);
    let NdotH = max(dot(N, H), 0.0);
    let VdotH = max(dot(V, H), 0.0);

    let TdotH = dot(T, H);
    let BdotH = dot(B, H);
    let TdotV = dot(T, V);
    let BdotV = dot(B, V);
    let TdotL = dot(T, L);
    let BdotL = dot(B, L);

    let D = D_GGX_Aniso(NdotH, TdotH, BdotH, ax, ay);
    let Vis = V_SmithGGX_Aniso(NdotV, NdotL, TdotV, BdotV, TdotL, BdotL, ax, ay);
    let F = F_Schlick(VdotH, F0);

    let spec = D * Vis * F;
    let kD = (vec3f(1.0) - F) * (1.0 - metallic);
    let diff = kD * albedo * INV_PI;

    return (diff + spec) * lightCol * NdotL;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

struct Lights {
    L1: vec3f,
    C1: vec3f,
    L2: vec3f,
    C2: vec3f,
    L3: vec3f,
    C3: vec3f,
};

fn getLights(lightMode: i32) -> Lights {
    var r: Lights;
    if (lightMode == 1) {
        r.L1 = normalize(vec3f(0.45, 0.82, 0.55));
        r.C1 = vec3f(2.85);
        r.L2 = normalize(vec3f(-0.72, 0.48, 0.50));
        r.C2 = vec3f(1.15);
        r.L3 = normalize(vec3f(-0.18, 0.52, -0.83));
        r.C3 = vec3f(0.95);
    } else if (lightMode == 2) {
        r.L1 = normalize(vec3f(-0.88, 0.21, 0.42));
        r.C1 = vec3f(3.60, 3.35, 3.05);
        r.L2 = normalize(vec3f(0.75, 0.34, 0.56));
        r.C2 = vec3f(0.85, 0.96, 1.15);
        r.L3 = normalize(vec3f(0.10, 0.45, -0.88));
        r.C3 = vec3f(0.75, 0.80, 0.90);
    } else if (lightMode == 3) {
        r.L1 = normalize(vec3f(-0.22, 0.50, -0.84));
        r.C1 = vec3f(4.10, 3.95, 3.75);
        r.L2 = normalize(vec3f(0.72, 0.36, -0.59));
        r.C2 = vec3f(1.55, 1.65, 1.85);
        r.L3 = normalize(vec3f(0.28, 0.42, 0.86));
        r.C3 = vec3f(0.55, 0.58, 0.65);
    } else {
        r.L1 = normalize(vec3f(0.42, 0.80, 0.43));
        r.C1 = vec3f(3.05, 2.92, 2.75);
        r.L2 = normalize(vec3f(-0.76, 0.48, 0.44));
        r.C2 = vec3f(1.05, 1.20, 1.42);
        r.L3 = normalize(vec3f(-0.15, 0.54, -0.83));
        r.C3 = vec3f(1.15, 1.12, 1.08);
    }
    return r;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / u.res.y;

    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
    if (u.cam_mode == 1) {
        let macroShift = mix(-0.28, 0.14, clamp(u.open, 0.0, 1.0));
        let targetXZ = rot2(BAR_ANGLE) * vec2f(macroShift, 0.0);
        ta = vec3f(targetXZ.x, BRICK_H + 0.16, targetXZ.y);
        ro = ta + vec3f(0.28, 0.68, 1.18);
        fov = 1.95;
    } else {
        ta = vec3f(0.02, BRICK_H + 0.11, 0.0);
        ro = vec3f(0.32, 1.38, 2.68);
        fov = 1.62;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fov * cw);

    var t = 0.0;
    let tMax = 16.0;
    var hit = false;
    for (var i: i32 = 0; i < 120; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.00055) {
            hit = true;
            break;
        }
        t = t + d;
        if (t > tMax) { break; }
    }

    let bg = sampleStudioEnv(rd, u.light_mode) * 0.58;
    let vig = 1.0 - 0.18 * dot(uv, uv);
    var col = bg * vig;

    if (hit) {
        let p = ro + rd * t;
        var N = calcNormal(p);
        let V = -rd;

        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        let dBar = mapSteelBar(p);
        let dBrick = mapFirebrick(p);
        let isSteel = (!isBench) && (dBar <= dBrick + 0.001);

        var T: vec3f;
        var B: vec3f;
        if (isSteel) {
            let axXZ = rot2(BAR_ANGLE) * vec2f(1.0, 0.0);
            let barAxis = vec3f(axXZ.x, 0.0, axXZ.y);
            T = normalize(barAxis - N * dot(barAxis, N));
            if (length(barAxis - N * dot(barAxis, N)) < 0.05) {
                let sideXZ = rot2(BAR_ANGLE) * vec2f(0.0, 1.0);
                T = normalize(vec3f(sideXZ.x, 0.0, sideXZ.y));
            }
            B = normalize(cross(N, T));
        } else {
            let upRef = select(vec3f(1.0, 0.0, 0.0), vec3f(0.0, 1.0, 0.0), abs(N.y) < 0.99);
            T = normalize(cross(upRef, N));
            B = cross(N, T);
        }

        var albedo = vec3f(0.18);
        var F0 = vec3f(0.04);
        var metallic = 0.0;
        var ax = 0.45;
        var ay = 0.45;
        var Nshade = N;

        if (isSteel) {
            let qBar = toBarLocal(p);
            let heatCoord = computeThermalCoord(qBar);

            let brush1 = vnoise2(vec2f(qBar.x * 16.0, qBar.z * 260.0 + qBar.y * 220.0));
            let brush2 = vnoise2(vec2f(qBar.x * 42.0, qBar.z * 520.0 + qBar.y * 440.0));
            let brush = (brush1 * 0.65 + brush2 * 0.35) - 0.5;

            let isEnd = smoothstep(0.75, 0.95, abs(dot(N, vec3f((rot2(BAR_ANGLE) * vec2f(1.0, 0.0)).x, 0.0, (rot2(BAR_ANGLE) * vec2f(1.0, 0.0)).y))));
            let endMill = (vnoise2(vec2f(qBar.z * 140.0, qBar.y * 140.0)) - 0.5) * isEnd;

            let scaleZone = smoothstep(0.78, 0.97, heatCoord);
            let pitCell = voronoiPit(qBar.xz * 34.0 + vec2f(qBar.y * 24.0, 1.9));
            let pitMask = smoothstep(0.32, 0.10, pitCell) * scaleZone;
            let flake = fbm2(qBar.xz * 28.0 + qBar.y * 14.0);

            let grooveAmp = mix(0.055, 0.025, scaleZone);
            Nshade = normalize(
                N +
                B * (brush * grooveAmp + endMill * 0.04) +
                T * ((flake - 0.5) * 0.11 * scaleZone) +
                B * ((pitCell - 0.45) * 0.14 * pitMask)
            );
            T = normalize(T - Nshade * dot(T, Nshade));
            B = normalize(cross(Nshade, T));

            let NdotV = max(dot(Nshade, V), 0.001);

            var oxCol = oxideSpectrum(heatCoord, NdotV);
            oxCol = oxCol * (0.94 + 0.12 * brush1);
            oxCol = mix(oxCol, vec3f(0.09, 0.095, 0.105), pitMask * 0.72);

            if (u.light_mode == 1) {
                oxCol = vec3f(0.68) * (0.94 + 0.12 * brush1);
                oxCol = mix(oxCol, vec3f(0.24), pitMask * 0.65);
            }

            metallic = mix(0.96, 0.52, scaleZone * (0.45 + 0.55 * pitMask));
            albedo = mix(oxCol * 0.18, oxCol * 0.45, scaleZone);
            F0 = mix(vec3f(0.06), oxCol, metallic);

            let baseAx = mix(0.11, 0.48, scaleZone) + pitMask * 0.22;
            let baseAy = mix(0.34, 0.58, scaleZone) + pitMask * 0.18;
            ax = clamp(baseAx + brush * 0.03, 0.07, 0.75);
            ay = clamp(baseAy + brush * 0.05, 0.14, 0.85);
        } else if (!isBench) {
            let qBrick = toBrickLocal(p);
            let grain = fbm2(qBrick.xz * 22.0 + qBrick.y * 14.0);
            let pores = voronoiPit(qBrick.xz * 58.0 + qBrick.y * 32.0);
            let poreMask = smoothstep(0.24, 0.08, pores);

            let qBar = toBarLocal(p);
            let hotDist = length((qBar.xz - vec2f(-0.88, 0.0)) * vec2f(0.85, 1.35));
            let scorch = smoothstep(0.68, 0.12, hotDist) * smoothstep(-0.02, 0.05, qBrick.y);

            var brickCol = mix(vec3f(0.38, 0.34, 0.29), vec3f(0.49, 0.44, 0.37), grain);
            brickCol = brickCol * (1.0 - 0.26 * poreMask);
            brickCol = mix(brickCol, vec3f(0.16, 0.14, 0.13), scorch * 0.58);

            if (u.light_mode == 1) {
                let lum = dot(brickCol, vec3f(0.2126, 0.7152, 0.0722));
                brickCol = vec3f(lum);
            }

            let gOff = vec2f(0.015, 0.0);
            let gx = fbm2((qBrick.xz + gOff.xy) * 32.0) - fbm2((qBrick.xz - gOff.xy) * 32.0);
            let gz = fbm2((qBrick.xz + gOff.yx) * 32.0) - fbm2((qBrick.xz - gOff.yx) * 32.0);
            Nshade = normalize(N + vec3f(gx, 0.0, gz) * 0.22);
            T = normalize(T - Nshade * dot(T, Nshade));
            B = normalize(cross(Nshade, T));

            albedo = brickCol;
            F0 = vec3f(0.035);
            metallic = 0.0;
            ax = 0.78 + poreMask * 0.14;
            ay = ax;
        } else {
            let benchTex = fbm2(p.xz * 2.8);
            let fineTex = vnoise2(p.xz * 28.0);
            var benchCol = mix(vec3f(0.068, 0.072, 0.078), vec3f(0.098, 0.102, 0.108), benchTex);
            benchCol = benchCol * (0.95 + 0.10 * fineTex);
            let rFade = smoothstep(5.5, 1.2, length(p.xz));
            benchCol = benchCol * (0.72 + 0.28 * rFade);

            if (u.light_mode == 1) {
                let lum = dot(benchCol, vec3f(0.2126, 0.7152, 0.0722));
                benchCol = vec3f(lum);
            }

            albedo = benchCol;
            F0 = vec3f(0.032);
            metallic = 0.0;
            ax = 0.56 + 0.14 * benchTex;
            ay = ax;
        }

        let lights = getLights(u.light_mode);
        let L1 = lights.L1;
        let C1 = lights.C1;
        let L2 = lights.L2;
        let C2 = lights.C2;
        let L3 = lights.L3;
        let C3 = lights.C3;

        let ao = calcAO(p, N);
        let sh1 = calcSoftShadow(p + N * 0.014, L1, 6.0, 14.0);
        let sh2 = calcSoftShadow(p + N * 0.014, L2, 6.0, 9.0);

        var Lo = vec3f(0.0);
        Lo = Lo + evalAnisoPBR(Nshade, V, L1, T, B, albedo, F0, metallic, ax, ay, C1) * sh1;
        Lo = Lo + evalAnisoPBR(Nshade, V, L2, T, B, albedo, F0, metallic, ax, ay, C2) * (0.35 + 0.65 * sh2);
        Lo = Lo + evalAnisoPBR(Nshade, V, L3, T, B, albedo, F0, metallic, ax, ay, C3);

        let aniso = clamp((ay - ax) / max(ay, 0.001), 0.0, 0.85);
        let anisoT = cross(B, V);
        let anisoN = cross(anisoT, B);
        let anisoLen = length(anisoN);
        let bentN = select(Nshade, normalize(mix(Nshade, anisoN / anisoLen, aniso * 0.45)), anisoLen > 1e-4);
        let R = reflect(-V, bentN);

        let NdotV = max(dot(Nshade, V), 0.001);
        let Fenv = F_Schlick(NdotV, F0);
        let roughMean = 0.5 * (ax + ay);

        let envSharp = sampleStudioEnv(R, u.light_mode);
        let envBlur = sampleStudioEnv(normalize(mix(R, Nshade, clamp(roughMean * 0.72, 0.0, 0.9))), u.light_mode);
        let envSpec = mix(envSharp, envBlur, clamp(roughMean * 1.15, 0.0, 1.0));
        let envDiff = sampleStudioEnv(Nshade, u.light_mode);

        let specAO = clamp(pow(NdotV + ao, exp2(-16.0 * roughMean - 1.0)) - 1.0 + ao, 0.15, 1.0);
        let iblSpec = envSpec * Fenv * (1.0 - roughMean * 0.42) * specAO;
        let iblDiff = envDiff * albedo * (1.0 - metallic) * (vec3f(1.0) - Fenv) * ao * 0.85;

        col = Lo + iblSpec + iblDiff;

        if (isBench) {
            let fog = 1.0 - exp(-0.018 * t * t);
            col = mix(col, bg * vig, clamp(fog, 0.0, 0.92));
        }
    }

    let exposure = select(0.98, 0.92, u.light_mode == 3);
    col = acesToneMap(col * exposure);

    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(g);
    }

    col = pow(clamp(col * 0.935 + 0.0025, vec3f(0.0), vec3f(0.938)), vec3f(1.0 / 2.2));
    return vec4f(col, 1.0);
}
