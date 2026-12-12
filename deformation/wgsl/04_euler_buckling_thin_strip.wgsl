// Euler buckling thin strip
// Ported from deformation/lib/04_euler_buckling_thin_strip.glsl.
// The standard Uniforms block supplies grayscale and macro modes; this study
// already uses uOpen/uLightMode/uCamMode semantics internally.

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

fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

const PI: f32 = 3.14159265359;
const HALF_PI: f32 = 1.57079632679;

const STRIP_LEN: f32 = 2.10;
const STRIP_HALF_W: f32 = 0.165;
const STRIP_HALF_T: f32 = 0.010;
const STRIP_BEVEL: f32 = 0.0025;
const CLAMP_Y: f32 = 0.30;

var<private> gAlpha: f32 = 0.0;
var<private> gJ0: f32 = 0.0;
var<private> gJ1: f32 = 0.0;
var<private> gJ2: f32 = 0.0;
var<private> gJ3: f32 = 0.0;
var<private> gJ4: f32 = 0.0;
var<private> gJ5: f32 = 0.0;
var<private> gJawX: f32 = 0.0;
var<private> gApexY: f32 = 0.0;

fn besselJ(n: i32, x: f32) -> f32 {
    let t = 0.5 * x;
    let t2 = t * t;
    var term = 1.0;
    for (var i: i32 = 1; i <= n; i = i + 1) {
        term *= t / f32(i);
    }
    var sum = term;
    for (var k: i32 = 1; k <= 5; k = k + 1) {
        term *= -t2 / (f32(k) * f32(n + k));
        sum += term;
    }
    return sum;
}

fn initElastica(openVal: f32) {
    let o = clamp(openVal, 0.0, 1.0);
    gAlpha = mix(0.68, 1.54, o);
    gJ0 = besselJ(0, gAlpha);
    gJ1 = besselJ(1, gAlpha);
    gJ2 = besselJ(2, gAlpha);
    gJ3 = besselJ(3, gAlpha);
    gJ4 = besselJ(4, gAlpha);
    gJ5 = besselJ(5, gAlpha);
    gJawX = 0.5 * STRIP_LEN * gJ0;
    gApexY = CLAMP_Y + (STRIP_LEN / PI) * (2.0 * gJ1 + (2.0 / 3.0) * gJ3 + (2.0 / 5.0) * gJ5);
}

fn elasticaPos(phi: f32) -> vec2f {
    let k = STRIP_LEN / PI;
    let x = k * (gJ0 * phi + gJ2 * sin(2.0 * phi) + 0.5 * gJ4 * sin(4.0 * phi));
    let y = k * (2.0 * gJ1 * cos(phi) + (2.0 / 3.0) * gJ3 * cos(3.0 * phi) + (2.0 / 5.0) * gJ5 * cos(5.0 * phi));
    return vec2f(x, y);
}

fn elasticaDeriv(phi: f32) -> vec2f {
    let k = STRIP_LEN / PI;
    let dx = k * (gJ0 + 2.0 * gJ2 * cos(2.0 * phi) + 2.0 * gJ4 * cos(4.0 * phi));
    let dy = k * (-2.0 * gJ1 * sin(phi) - 2.0 * gJ3 * sin(3.0 * phi) - 2.0 * gJ5 * sin(5.0 * phi));
    return vec2f(dx, dy);
}

fn elasticaDeriv2(phi: f32) -> vec2f {
    let k = STRIP_LEN / PI;
    let ddx = k * (-4.0 * gJ2 * sin(2.0 * phi) - 8.0 * gJ4 * sin(4.0 * phi));
    let ddy = k * (-2.0 * gJ1 * cos(phi) - 6.0 * gJ3 * cos(3.0 * phi) - 10.0 * gJ5 * cos(5.0 * phi));
    return vec2f(ddx, ddy);
}

fn elasticaClosest(pt: vec2f) -> vec2f {
    var bestPhi = 0.0;
    var bestD2 = 1e9;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        let phi = HALF_PI * (f32(i) / 3.0);
        let diff = elasticaPos(phi) - pt;
        let d2 = dot(diff, diff);
        if (d2 < bestD2) {
            bestD2 = d2;
            bestPhi = phi;
        }
    }
    var phi = bestPhi;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        let c = elasticaPos(phi);
        let dc = elasticaDeriv(phi);
        let ddc = elasticaDeriv2(phi);
        let diff = c - pt;
        let f = dot(diff, dc);
        let df = dot(dc, dc) + dot(diff, ddc);
        let stepPhi = select(f / max(dot(dc, dc), 1e-4), f / df, df > 1e-4);
        phi = clamp(phi - clamp(stepPhi, -0.35, 0.35), 0.0, HALF_PI + 0.04);
    }
    let dist = length(elasticaPos(phi) - pt);
    return vec2f(dist, phi);
}

fn sdBox(p: vec3f, b: vec3f) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn sdRoundBox(p: vec3f, b: vec3f, r: f32) -> f32 {
    let q = abs(p) - b + r;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

fn sdCylinderY(p: vec3f, r: f32, h: f32) -> f32 {
    let d = abs(vec2f(length(p.xz), p.y)) - vec2f(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdCylinderX(p: vec3f, r: f32, h: f32) -> f32 {
    let d = abs(vec2f(length(p.yz), p.x)) - vec2f(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdCylinderZ(p: vec3f, r: f32, h: f32) -> f32 {
    let d = abs(vec2f(length(p.xy), p.z)) - vec2f(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdHexPrismY(p: vec3f, h: vec2f) -> f32 {
    let k = vec3f(-0.8660254, 0.5, 0.57735027);
    let ap = abs(p);
    let m = min(dot(k.xy, ap.xz), 0.0);
    let qx = ap.x - 2.0 * m * k.x;
    let qz = ap.z - 2.0 * m * k.y;
    let qy = ap.y;
    let d = vec2f(
        length(vec2f(qx, qz) - vec2f(clamp(qx, -k.z * h.x, k.z * h.x), h.x)) * sign(qz - h.x),
        qy - h.y);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdRibbonStrip(p: vec3f, outPhi: ptr<function, f32>) -> f32 {
    let pt = vec2f(abs(p.x), p.y - CLAMP_Y);
    let cp = elasticaClosest(pt);
    *outPhi = cp.y;
    let dThick = cp.x - STRIP_HALF_T;
    let dz = abs(p.z) - STRIP_HALF_W;
    let q = vec2f(dThick, dz);
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - STRIP_BEVEL;
}

fn mapClampingJaw(p: vec3f) -> vec2f {
    let q = vec3f(abs(p.x) - gJawX, p.y, p.z);

    var dCarriage = sdRoundBox(q - vec3f(0.11, 0.165, 0.0), vec3f(0.135, 0.082, 0.285), 0.012);
    let dRelief = sdBox(q - vec3f(0.11, 0.165, 0.0), vec3f(0.085, 0.028, 0.30));
    dCarriage = max(dCarriage, -dRelief);

    let dViseLower = sdRoundBox(q - vec3f(0.115, 0.268, 0.0), vec3f(0.120, 0.042, 0.220), 0.008);
    let dViseCap = sdRoundBox(q - vec3f(0.115, 0.348, 0.0), vec3f(0.112, 0.032, 0.212), 0.007);
    let dNose = sdRoundBox(q - vec3f(0.025, 0.295, 0.0), vec3f(0.032, 0.046, 0.205), 0.006);

    var dGunmetal = min(min(dCarriage, dViseLower), min(dViseCap, dNose));

    var bp = q - vec3f(0.115, 0.380, 0.0);
    let bpz = abs(bp.z) - 0.115;
    bp = vec3f(bp.x, bp.y, bpz);
    let dCounterbore = sdCylinderY(bp - vec3f(0.0, -0.004, 0.0), 0.034, 0.012);
    dGunmetal = max(dGunmetal, -dCounterbore);

    let dPin = sdCylinderZ(q - vec3f(0.0, CLAMP_Y, 0.0), 0.024, 0.218) - 0.002;

    let dBoltHead = sdCylinderY(bp - vec3f(0.0, 0.014, 0.0), 0.028, 0.022) - 0.003;
    let dHexRecess = sdHexPrismY(bp - vec3f(0.0, 0.029, 0.0), vec2f(0.0155, 0.018));
    var dBolt = max(dBoltHead, -dHexRecess);

    let sp = q - vec3f(0.11, 0.215, 0.0);
    let spz = abs(sp.z) - 0.285;
    let dSideBolt = sdCylinderZ(vec3f(sp.x, sp.y, spz), 0.014, 0.012) - 0.002;
    dBolt = min(dBolt, dSideBolt);

    var res = vec2f(dGunmetal, 2.0);
    if (dPin < res.x) { res = vec2f(dPin, 3.0); }
    if (dBolt < res.x) { res = vec2f(dBolt, 4.0); }
    return res;
}

fn mapHeroFull(p: vec3f, outPhi: ptr<function, f32>) -> vec2f {
    let dStrip = sdRibbonStrip(p, outPhi);
    var res = vec2f(dStrip, 1.0);

    let jaw = mapClampingJaw(p);
    if (jaw.x < res.x) { res = jaw; }

    let dBaseMain = sdRoundBox(p - vec3f(0.0, 0.036, 0.0), vec3f(1.42, 0.036, 0.34), 0.008);
    let dChannel = sdBox(p - vec3f(0.0, 0.068, 0.0), vec3f(1.24, 0.016, 0.145));
    let dBase = max(dBaseMain, -dChannel);

    let ep = vec3f(abs(p.x) - 1.34, p.y, p.z);
    let dEndBlock = sdRoundBox(ep - vec3f(0.0, 0.135, 0.0), vec3f(0.072, 0.105, 0.305), 0.010);
    let dGunmetalBase = min(dBase, dEndBlock);
    if (dGunmetalBase < res.x) { res = vec2f(dGunmetalBase, 2.0); }

    var ebp = ep - vec3f(0.0, 0.240, 0.0);
    let ebpz = abs(ebp.z) - 0.18;
    ebp = vec3f(ebp.x, ebp.y, ebpz);
    let dEndBolt = max(
        sdCylinderY(ebp - vec3f(0.0, 0.010, 0.0), 0.022, 0.016) - 0.002,
        -sdHexPrismY(ebp - vec3f(0.0, 0.022, 0.0), vec2f(0.012, 0.014)));
    if (dEndBolt < res.x) { res = vec2f(dEndBolt, 4.0); }

    let rp = vec3f(p.x, p.y - 0.145, abs(p.z) - 0.225);
    let dRods = sdCylinderX(rp, 0.024, 1.32);

    let threadGroove = 0.0025 * sin(p.x * 155.0);
    let dScrew = sdCylinderX(p - vec3f(0.0, 0.125, 0.0), 0.023 + threadGroove, 1.44);
    let dChrome = min(dRods, dScrew);
    if (dChrome < res.x) { res = vec2f(dChrome, 3.0); }

    let hp = p - vec3f(1.485, 0.125, 0.0);
    let ang = atan2(hp.z, hp.y);
    let knurl = 0.0024 * sin(ang * 36.0);
    let dWheel = sdCylinderX(hp, 0.074 + knurl, 0.036) - 0.004;
    let dCollar = sdCylinderX(p - vec3f(1.432, 0.125, 0.0), 0.044, 0.022) - 0.002;
    let dBrass = min(dWheel, dCollar);
    if (dBrass < res.x) { res = vec2f(dBrass, 5.0); }

    return res;
}

fn mapHero(p: vec3f) -> f32 {
    var dummyPhi = 0.0;
    return mapHeroFull(p, &dummyPhi).x;
}

fn map(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0008;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * map(p + k.xyy * e) +
        k.yyx * map(p + k.yyx * e) +
        k.yxy * map(p + k.yxy * e) +
        k.xxx * map(p + k.xxx * e));
}

fn calcShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        let h = mapHero(ro + rd * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.015 + 0.045 * f32(i);
        let d = map(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.4 * occ, 0.15, 1.0);
}

fn hash21(p0: vec2f) -> f32 {
    var p = fract(p0 * vec2f(123.34, 456.21));
    p = p + vec2f(dot(p, p + 45.32));
    return fract(p.x * p.y);
}

fn vnoise(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    let a = hash21(i);
    let b = hash21(i + vec2f(1.0, 0.0));
    let c = hash21(i + vec2f(0.0, 1.0));
    let d = hash21(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

fn sampleStudioEnv(dir: vec3f, lightMode: i32) -> vec3f {
    let d = normalize(dir);
    let neutral = (lightMode == 1);

    let up = clamp(d.y * 0.5 + 0.5, 0.0, 1.0);
    let skyLow = select(vec3f(0.075, 0.080, 0.092), vec3f(0.08), neutral);
    let skyHigh = select(vec3f(0.21, 0.23, 0.27), vec3f(0.24), neutral);
    var env = mix(skyLow, skyHigh, smoothstep(0.35, 0.95, up));

    let topStrip = smoothstep(0.76, 0.94, d.y) * smoothstep(0.68, 0.22, abs(d.z));
    let topTint = select(vec3f(1.00, 0.98, 0.95), vec3f(1.0), neutral);

    var keyDir = normalize(vec3f(-0.62, 0.64, 0.45));
    if (lightMode == 2) { keyDir = normalize(vec3f(-0.92, 0.26, 0.28)); }
    if (lightMode == 3) { keyDir = normalize(vec3f(0.05, 0.42, -0.90)); }
    let keyBox = smoothstep(0.82, 0.96, dot(d, keyDir));
    let keyTint = select(vec3f(1.02, 0.97, 0.91), vec3f(1.0), neutral);

    var rimDir = normalize(vec3f(0.72, 0.48, -0.50));
    if (lightMode == 3) { rimDir = normalize(vec3f(-0.35, 0.55, -0.76)); }
    let rimBox = smoothstep(0.84, 0.97, dot(d, rimDir));
    let rimTint = select(vec3f(0.86, 0.94, 1.05), vec3f(1.0), neutral);

    if (lightMode == 0 || lightMode == 1) {
        env += topTint * topStrip * 2.6;
        env += keyTint * keyBox * 3.1;
        env += rimTint * rimBox * 2.2;
    } else if (lightMode == 2) {
        env *= 0.65;
        env += topTint * topStrip * 0.9;
        env += keyTint * keyBox * 4.2;
        env += rimTint * rimBox * 1.1;
    } else {
        env *= 0.55;
        env += topTint * topStrip * 1.1;
        env += keyTint * keyBox * 4.6;
        env += rimTint * rimBox * 2.8;
    }

    let negLeft = smoothstep(0.55, 0.85, dot(d, normalize(vec3f(-0.88, 0.08, -0.45))));
    let negFront = smoothstep(0.62, 0.88, dot(d, normalize(vec3f(0.35, 0.12, 0.92))));
    env *= (1.0 - 0.72 * negLeft);
    env *= (1.0 - 0.55 * negFront);

    if (d.y < 0.0) {
        let bounce = select(vec3f(0.085, 0.088, 0.095), vec3f(0.09), neutral);
        env = mix(env, bounce, smoothstep(0.0, -0.25, d.y));
    }

    return env;
}

fn D_GGX(NdotH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let d = NdotH * NdotH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_SchlickGGX(NdotV: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) * 0.125;
    return NdotV / max(NdotV * (1.0 - k) + k, 1e-5);
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

fn evalDirectLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, metallic: f32, rough: f32, F0: vec3f) -> vec3f {
    let NdotL = max(dot(N, L), 0.0);
    if (NdotL <= 0.0) { return vec3f(0.0); }
    let H = normalize(V + L);
    let NdotV = max(dot(N, V), 0.001);
    let NdotH = max(dot(N, H), 0.0);
    let HdotV = max(dot(H, V), 0.0);

    let D = D_GGX(NdotH, rough);
    let G = G_SchlickGGX(NdotV, rough) * G_SchlickGGX(NdotL, rough);
    let F = F_Schlick(HdotV, F0);

    let spec = (D * G * F) / max(4.0 * NdotV * NdotL, 1e-4);
    let kD = (vec3f(1.0) - F) * (1.0 - metallic);
    let diff = kD * albedo / PI;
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

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    initElastica(u.open);

    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / u.res.y;

    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;
    if (u.cam_mode == 1) {
        let focusX = mix(0.24, 0.18, clamp(u.open, 0.0, 1.0));
        let focusY = mix(gApexY * 0.84, gApexY * 0.88, clamp(u.open, 0.0, 1.0));
        ta = vec3f(focusX, focusY, 0.0);
        ro = ta + vec3f(0.46, 0.34, 1.02);
        focal = 2.55;
    } else {
        ta = vec3f(0.02, 0.52, 0.0);
        ro = vec3f(1.25, 1.48, 3.95);
        focal = 1.95;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * focal);

    var t = 0.0;
    let tMax = 16.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.0006) { hit = true; break; }
        t += d;
        if (t > tMax) { break; }
    }

    let neutral = (u.light_mode == 1);

    let bgGrad = clamp(0.5 + 0.5 * uv.y, 0.0, 1.0);
    var bgBot = select(vec3f(0.105, 0.110, 0.122), vec3f(0.11), neutral);
    var bgTop = select(vec3f(0.195, 0.210, 0.235), vec3f(0.21), neutral);
    if (u.light_mode == 3) {
        bgBot = vec3f(0.09, 0.095, 0.105);
        bgTop = vec3f(0.32, 0.34, 0.37);
    }
    var col = mix(bgBot, bgTop, smoothstep(0.0, 1.0, bgGrad));

    if (hit) {
        let p = ro + rd * t;
        var stripPhi = 0.0;
        let heroInfo = mapHeroFull(p, &stripPhi);
        let dHero = heroInfo.x;
        let matId = heroInfo.y;

        let isBench = (p.y <= dHero + 0.001);

        var N = select(calcNormal(p), vec3f(0.0, 1.0, 0.0), isBench);
        let V = -rd;

        var albedo = vec3f(0.22);
        var metallic = 0.0;
        var rough = 0.5;
        var F0 = vec3f(0.04);

        if (isBench) {
            let g = vnoise(p.xz * 26.0) * 0.025 + vnoise(p.xz * 90.0) * 0.012;
            let pool = exp(-0.18 * dot(p.xz, p.xz));
            let benchBase = select(vec3f(0.195, 0.200, 0.212), vec3f(0.22), neutral);
            albedo = benchBase * (0.72 + 0.32 * pool) + g - 0.015;
            metallic = 0.0;
            rough = clamp(0.76 + g * 1.5, 0.65, 0.88);
            F0 = vec3f(0.035);
        } else if (matId < 1.5) {
            let brushFine = vnoise(vec2f(stripPhi * 18.0, p.z * 260.0));
            let brushBroad = vnoise(vec2f(stripPhi * 4.5, p.z * 55.0));
            let grain = (brushFine - 0.5) * 0.07 + (brushBroad - 0.5) * 0.04;

            let curvWeight = cos(clamp(stripPhi, 0.0, HALF_PI));
            let stress = curvWeight * curvWeight * smoothstep(0.25, 1.45, gAlpha);

            let edgeGlint = smoothstep(STRIP_HALF_W - 0.016, STRIP_HALF_W, abs(p.z));

            if (neutral) {
                albedo = vec3f(0.46 + 0.08 * stress + 0.12 * edgeGlint + grain * 0.4);
            } else {
                let temperedBlue = vec3f(0.23, 0.32, 0.47);
                let stressSheen = vec3f(0.40, 0.46, 0.66);
                let rawEdge = vec3f(0.68, 0.71, 0.76);
                albedo = mix(temperedBlue, stressSheen, 0.55 * stress);
                albedo = mix(albedo, rawEdge, 0.55 * edgeGlint);
                albedo *= (1.0 + grain * 0.55);
            }

            metallic = 0.94;
            rough = clamp(0.185 - 0.045 * stress + grain * 0.65, 0.11, 0.30);
            F0 = mix(vec3f(0.04), albedo, metallic);

            let brushPerturb = vec3f(0.0, 0.0, (brushFine - 0.5) * 0.045);
            N = normalize(N + brushPerturb);
        } else if (matId < 2.5) {
            let mill = vnoise(vec2f(p.x * 85.0, p.z * 14.0 + p.y * 14.0));
            let fine = vnoise(p.xz * 140.0 + p.y * 140.0);
            let micro = (mill - 0.5) * 0.06 + (fine - 0.5) * 0.04;

            albedo = select(vec3f(0.145, 0.155, 0.172) * (1.0 + micro * 0.7), vec3f(0.23 + micro * 0.4), neutral);
            metallic = 0.84;
            rough = clamp(0.32 + micro * 0.8, 0.24, 0.44);
            F0 = mix(vec3f(0.04), albedo, metallic);
        } else if (matId < 3.5) {
            let turn = sin(p.x * 240.0) * 0.015;
            albedo = select(vec3f(0.74, 0.77, 0.82), vec3f(0.66), neutral);
            metallic = 0.96;
            rough = clamp(0.15 + turn, 0.11, 0.22);
            F0 = mix(vec3f(0.04), albedo, metallic);
        } else if (matId < 4.5) {
            let grain = (vnoise(p.xz * 160.0) - 0.5) * 0.04;
            albedo = select(vec3f(0.095, 0.100, 0.112), vec3f(0.15), neutral);
            metallic = 0.80;
            rough = clamp(0.34 + grain, 0.26, 0.44);
            F0 = mix(vec3f(0.04), albedo, metallic);
        } else {
            let brush = (vnoise(vec2f(p.x * 110.0, atan2(p.z, p.y - 0.125) * 18.0)) - 0.5) * 0.06;
            albedo = select(vec3f(0.74, 0.57, 0.29) * (1.0 + brush * 0.4), vec3f(0.50), neutral);
            metallic = 0.92;
            rough = clamp(0.25 + brush * 0.6, 0.18, 0.34);
            F0 = mix(vec3f(0.04), albedo, metallic);
        }

        var keyDir: vec3f;
        var rimDir: vec3f;
        var fillDir: vec3f;
        var keyCol: vec3f;
        var rimCol: vec3f;
        var fillCol: vec3f;
        var shadowK = 14.0;

        if (u.light_mode == 1) {
            keyDir = normalize(vec3f(-0.58, 0.72, 0.42));
            rimDir = normalize(vec3f(0.70, 0.50, -0.52));
            fillDir = normalize(vec3f(0.25, 0.92, 0.30));
            keyCol = vec3f(2.35);
            rimCol = vec3f(1.15);
            fillCol = vec3f(0.55);
        } else if (u.light_mode == 2) {
            keyDir = normalize(vec3f(-0.92, 0.28, 0.26));
            rimDir = normalize(vec3f(0.76, 0.35, -0.54));
            fillDir = normalize(vec3f(0.10, 0.95, 0.30));
            keyCol = vec3f(2.85, 2.70, 2.48);
            rimCol = vec3f(0.85, 0.95, 1.10);
            fillCol = vec3f(0.32, 0.34, 0.38);
            shadowK = 18.0;
        } else if (u.light_mode == 3) {
            keyDir = normalize(vec3f(0.06, 0.45, -0.89));
            rimDir = normalize(vec3f(-0.62, 0.58, -0.52));
            fillDir = normalize(vec3f(0.18, 0.82, 0.55));
            keyCol = vec3f(3.10, 3.00, 2.90);
            rimCol = vec3f(1.45, 1.55, 1.75);
            fillCol = vec3f(0.45, 0.47, 0.52);
            shadowK = 12.0;
        } else {
            keyDir = normalize(vec3f(-0.58, 0.72, 0.42));
            rimDir = normalize(vec3f(0.70, 0.50, -0.52));
            fillDir = normalize(vec3f(0.22, 0.92, 0.32));
            keyCol = vec3f(2.45, 2.36, 2.24);
            rimCol = vec3f(1.10, 1.24, 1.42);
            fillCol = vec3f(0.50, 0.53, 0.58);
        }

        let shadowOrigin = p + N * 0.014;
        let shKey = calcShadow(shadowOrigin, keyDir, 6.0, shadowK);
        let shRim = calcShadow(shadowOrigin, rimDir, 5.0, 10.0);
        let ao = calcAO(p, N);

        var Lo = vec3f(0.0);
        Lo += evalDirectLight(N, V, keyDir, keyCol, albedo, metallic, rough, F0) * shKey;
        Lo += evalDirectLight(N, V, rimDir, rimCol, albedo, metallic, rough, F0) * (0.35 + 0.65 * shRim);
        Lo += evalDirectLight(N, V, fillDir, fillCol, albedo, metallic, rough, F0) * ao;

        let R = reflect(-V, N);
        let NdotV = max(dot(N, V), 0.001);
        let Fenv = F0 + (max(vec3f(1.0 - rough), F0) - F0) * pow(clamp(1.0 - NdotV, 0.0, 1.0), 5.0);

        var envSpec = sampleStudioEnv(R, u.light_mode);
        if (rough > 0.25) {
            let envBlur = sampleStudioEnv(normalize(mix(R, N, rough * 0.7)), u.light_mode);
            envSpec = mix(envSpec, envBlur, smoothstep(0.25, 0.75, rough));
        }
        let envDiff = sampleStudioEnv(N, u.light_mode);

        let kD_env = (vec3f(1.0) - Fenv) * (1.0 - metallic);
        let ambient = (kD_env * albedo * envDiff * 0.55 + Fenv * envSpec * (1.0 - 0.45 * rough)) * ao;

        col = Lo + ambient;

        if (isBench) {
            let distFade = smoothstep(3.2, 10.5, length(p.xz));
            col = mix(col, bgBot, distFade);
        }
    }

    col = acesToneMap(col * 0.92);
    col = pow(col, vec3f(1.0 / 2.2));

    let vig = 1.0 - 0.14 * dot(uv, uv);
    col *= clamp(vig, 0.82, 1.0);

    if (neutral) {
        let l = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(l);
    }

    return finish(col);
}
