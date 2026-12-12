// Ported from granular/lib/06_glowing_ash_and_charcoal_bed.glsl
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
const MAX_DIST: f32 = 18.0;

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.z, p3.x) + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p_in: vec3f) -> f32 {
    var p3 = fract(p_in * 0.1031);
    p3 += vec3f(dot(p3, vec3f(p3.z, p3.y, p3.x) + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash33(p_in: vec3f) -> vec3f {
    var p3 = fract(p_in * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.x, p3.z) + 33.33));
    return fract(vec3f((p3.x + p3.y) * p3.z, (p3.x + p3.x) * p3.y, (p3.y + p3.x) * p3.x));
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash12(i + vec2f(0.0, 0.0));
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn noise3(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));
    let nx00 = mix(n000, n100, uu.x);
    let nx10 = mix(n010, n110, uu.x);
    let nx01 = mix(n001, n101, uu.x);
    let nx11 = mix(n011, n111, uu.x);
    let nxy0 = mix(nx00, nx10, uu.y);
    let nxy1 = mix(nx01, nx11, uu.y);
    return mix(nxy0, nxy1, uu.z);
}

fn fbm2(p_in: vec2f) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise2(p);
        p = m * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn fbm3(p_in: vec3f) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    for (var i: i32 = 0; i < 3; i = i + 1) {
        v += a * noise3(p);
        p = p * 2.04 + vec3f(13.7, 29.3, 7.1);
        a *= 0.5;
    }
    return v;
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn sdRoundBox(p: vec3f, b: vec3f, r: f32) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

fn sdCharcoalChunk(p: vec3f, center: vec3f, halfSize: vec3f, angles: vec3f, seed: f32) -> vec2f {
    var q = p - center;
    let boundR = length(halfSize) + 0.09;
    let distBound = length(q) - boundR;
    if (distBound > 0.22) {
        return vec2f(distBound, 0.0);
    }

    let q1 = rot2(angles.y) * q.xz;
    q = vec3f(q1.x, q.y, q1.y);
    let q2 = rot2(angles.z) * q.xy;
    q = vec3f(q2.x, q2.y, q.z);
    let q3 = rot2(angles.x) * q.yz;
    q = vec3f(q.x, q3.x, q3.y);

    let along = clamp(q.x / max(halfSize.x, 0.05), -1.0, 1.0);
    q = vec3f(q.x, q.y + 0.018 * sin(along * 2.6 + seed * 6.28), q.z);
    let scale = 1.0 - 0.14 * along * along + 0.08 * sin(along * 3.1 + seed * 4.0);
    let hs = vec3f(halfSize.x, halfSize.y * scale, halfSize.z * scale);

    var d = sdRoundBox(q, hs, 0.014);

    let chip = (noise3(q * 6.5 + vec3f(seed * 19.3, seed * 7.1, seed * 11.7)) - 0.5) * 0.036;
    let cleave = dot(q, normalize(vec3f(0.75, 0.45, -0.48))) - (hs.x * 0.92 + 0.02);
    d = max(d, cleave - 0.035);
    d += chip;

    let warp = vec3f(
        noise3(q * 11.0 + vec3f(seed * 5.0)) - 0.5,
        noise3(q * 11.0 + vec3f(seed * 5.0) + vec3f(17.3)) - 0.5,
        noise3(q * 11.0 + vec3f(seed * 5.0) + vec3f(41.7)) - 0.5
    ) * 0.022;
    let cq = q + warp;

    let cellFreq = vec3f(19.0, 23.0, 23.0);
    let g = abs(fract(cq * cellFreq + vec3f(seed * 3.1, seed * 5.7, seed * 2.3)) - vec3f(0.5));

    let tx = 1.0 - smoothstep(0.0, 0.11, g.x);
    let ty = 1.0 - smoothstep(0.0, 0.095, g.y);
    let tz = 1.0 - smoothstep(0.0, 0.095, g.z);

    let crack = max(tx, max(ty, tz) * 0.88);
    let g2 = abs(fract(cq * cellFreq * 2.1 + vec3f(0.37)) - vec3f(0.5));
    let fineCrack = 1.0 - smoothstep(0.0, 0.075, min(g2.x, min(g2.y, g2.z)));

    let grain = (noise3(vec3f(q.x * 9.0, q.y * 42.0, q.z * 42.0) + vec3f(seed * 13.0)) - 0.5) * 0.0045;

    let crackDepth = crack * 0.0145 + fineCrack * 0.0042;
    d += crackDepth + grain;

    return vec2f(d, clamp(crack + fineCrack * 0.45, 0.0, 1.0));
}

fn mapAshMound(p: vec3f) -> f32 {
    let xz = p.xz;
    let q = vec2f(xz.x * 0.94, xz.y * 1.05);
    let r = length(q);

    let ang = atan2(q.y, q.x);
    let rimWarp = 0.12 * sin(ang * 2.0 + 0.6)
                + 0.07 * cos(ang * 3.0 - 1.1)
                + 0.05 * sin(ang * 5.0 + 2.3);
    let rEff = max(0.0, r + rimWarp * smoothstep(0.18, 1.15, r));

    var mound = 0.34 * exp(-rEff * rEff * 1.12);
    let crater = 0.085 * exp(-rEff * rEff * 4.4);
    mound -= crater;

    let drift = (fbm2(xz * 1.85 + vec2f(2.4, -1.7)) - 0.46) * 0.115 * exp(-rEff * rEff * 0.82);
    let powder = (fbm2(xz * 8.5 + vec2f(-5.2, 3.8)) - 0.5) * 0.022 * smoothstep(1.65, 0.25, rEff);
    let crumb = (noise3(p * 26.0) - 0.5) * 0.0065 * smoothstep(1.55, 0.35, rEff);

    let footprint = smoothstep(1.58, 0.52, rEff);
    var h = max(0.0, (mound + drift + powder + crumb) * footprint);

    let skirt = smoothstep(1.75, 1.08, rEff) * smoothstep(0.85, 1.32, rEff);
    h += skirt * max(0.0, fbm2(xz * 4.2 + vec2f(9.1)) - 0.42) * 0.032;

    return (p.y - h) * 0.82;
}

fn mapCharcoalBed(p: vec3f) -> vec3f {
    var d = 1e5;
    var crack = 0.0;
    var id = 0.0;

    let hearthBound = length(p - vec3f(0.0, 0.18, 0.0)) - 1.72;
    if (hearthBound > 0.35) {
        return vec3f(hearthBound, 0.0, 0.0);
    }

    var c: vec2f;

    c = sdCharcoalChunk(p, vec3f(-0.08, 0.28, 0.04), vec3f(0.30, 0.095, 0.105), vec3f(0.18, 0.42, -0.14), 1.13);
    if (c.x < d) { d = c.x; crack = c.y; id = 1.0; }

    c = sdCharcoalChunk(p, vec3f(0.24, 0.25, -0.12), vec3f(0.26, 0.09, 0.10), vec3f(-0.22, -0.78, 0.26), 2.37);
    if (c.x < d) { d = c.x; crack = c.y; id = 2.0; }

    c = sdCharcoalChunk(p, vec3f(-0.34, 0.21, 0.28), vec3f(0.22, 0.095, 0.115), vec3f(0.28, 1.12, 0.16), 3.71);
    if (c.x < d) { d = c.x; crack = c.y; id = 3.0; }

    c = sdCharcoalChunk(p, vec3f(-0.02, 0.27, -0.34), vec3f(0.29, 0.088, 0.098), vec3f(-0.15, 0.16, -0.22), 4.59);
    if (c.x < d) { d = c.x; crack = c.y; id = 4.0; }

    c = sdCharcoalChunk(p, vec3f(0.32, 0.19, 0.27), vec3f(0.21, 0.082, 0.096), vec3f(0.34, -0.45, -0.19), 5.23);
    if (c.x < d) { d = c.x; crack = c.y; id = 5.0; }

    c = sdCharcoalChunk(p, vec3f(0.08, 0.17, 0.14), vec3f(0.16, 0.075, 0.088), vec3f(-0.31, 0.92, 0.11), 6.41);
    if (c.x < d) { d = c.x; crack = c.y; id = 6.0; }

    c = sdCharcoalChunk(p, vec3f(-0.62, 0.14, -0.06), vec3f(0.19, 0.078, 0.095), vec3f(0.14, -1.05, 0.24), 7.83);
    if (c.x < d) { d = c.x; crack = c.y; id = 7.0; }

    c = sdCharcoalChunk(p, vec3f(-0.42, 0.19, -0.42), vec3f(0.18, 0.082, 0.090), vec3f(-0.26, 0.68, -0.18), 8.19);
    if (c.x < d) { d = c.x; crack = c.y; id = 8.0; }

    c = sdCharcoalChunk(p, vec3f(0.64, 0.13, 0.02), vec3f(0.18, 0.074, 0.088), vec3f(0.21, 0.52, -0.25), 9.47);
    if (c.x < d) { d = c.x; crack = c.y; id = 9.0; }

    c = sdCharcoalChunk(p, vec3f(-0.02, 0.13, 0.54), vec3f(0.16, 0.066, 0.078), vec3f(0.19, -0.24, 0.12), 10.63);
    if (c.x < d) { d = c.x; crack = c.y; id = 10.0; }

    c = sdCharcoalChunk(p, vec3f(0.46, 0.16, -0.45), vec3f(0.19, 0.075, 0.085), vec3f(-0.18, -1.22, 0.15), 11.29);
    if (c.x < d) { d = c.x; crack = c.y; id = 11.0; }

    c = sdCharcoalChunk(p, vec3f(-0.78, 0.055, 0.56), vec3f(0.088, 0.048, 0.056), vec3f(0.22, 0.85, -0.14), 12.77);
    if (c.x < d) { d = c.x; crack = c.y; id = 12.0; }

    c = sdCharcoalChunk(p, vec3f(0.84, 0.046, 0.48), vec3f(0.074, 0.042, 0.052), vec3f(-0.16, -0.62, 0.21), 13.51);
    if (c.x < d) { d = c.x; crack = c.y; id = 13.0; }

    let rXZ = length(p.xz);
    if (rXZ < 1.05 && p.y < 0.42) {
        let cell = floor(p.xz * 4.2);
        let f = fract(p.xz * 4.2) - vec2f(0.5);
        let hCell = hash12(cell + vec2f(31.7));
        if (hCell > 0.28) {
            let jitter = (vec2f(hash12(cell + vec2f(1.3)), hash12(cell + vec2f(7.9))) - vec2f(0.5)) * 0.42;
            var localP = vec3f((f.x - jitter.x) / 4.2, p.y - (0.14 + 0.08 * hCell) * exp(-rXZ * rXZ * 1.4), (f.y - jitter.y) / 4.2);
            let lp1 = rot2(hCell * 6.283) * localP.xz;
            localP = vec3f(lp1.x, localP.y, lp1.y);
            let lp2 = rot2((hCell - 0.5) * 0.7) * localP.xy;
            localP = vec3f(lp2.x, lp2.y, localP.z);
            let hs = vec3f(0.052, 0.036, 0.044) * (0.78 + 0.42 * hash12(cell + vec2f(19.1)));
            var dn = sdRoundBox(localP, hs, 0.008);
            let cg = abs(fract(localP * 32.0 + vec3f(hCell * 5.0)) - vec3f(0.5));
            let nCrack = 1.0 - smoothstep(0.0, 0.12, min(cg.x, min(cg.y, cg.z)));
            dn += nCrack * 0.0045;
            if (dn < d) {
                d = dn;
                crack = nCrack;
                id = 20.0 + hCell;
            }
        }
    }

    return vec3f(d, crack, id);
}

fn mapHero(p: vec3f) -> f32 {
    let dAsh = mapAshMound(p);
    let ch = mapCharcoalBed(p);
    return smin(dAsh, ch.x, 0.016);
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcHeroNormal(p: vec3f) -> vec3f {
    let h = 0.0012;
    let k = vec2f(1.0, -1.0);
    let kxyy = vec3f(k.x, k.y, k.y);
    let kyyx = vec3f(k.y, k.y, k.x);
    let kyxy = vec3f(k.y, k.x, k.y);
    let kxxx = vec3f(k.x, k.x, k.x);
    return normalize(
        kxyy * mapHero(p + kxyy * h) +
        kyyx * mapHero(p + kyyx * h) +
        kyxy * mapHero(p + kyxy * h) +
        kxxx * mapHero(p + kxxx * h)
    );
}

fn calcSoftShadow(p: vec3f, N: vec3f, L: vec3f) -> f32 {
    let ro = p + N * 0.014;
    var res = 1.0;
    var t = 0.025;
    let k = 14.0;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + L * t);
        if (h < 0.0008) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > 4.5) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, N: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.018 + 0.055 * f32(i) * f32(i) * 0.45;
        let d = mapScene(p + N * h);
        occ += max(0.0, h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.35 * occ, 0.06, 1.0);
}

fn blackbodyColor(temp: f32) -> vec3f {
    let t = clamp(temp, 0.0, 1.45);
    let c0 = vec3f(0.0);
    let c1 = vec3f(0.42, 0.015, 0.002);
    let c2 = vec3f(1.15, 0.11, 0.008);
    let c3 = vec3f(1.85, 0.52, 0.045);
    let c4 = vec3f(2.45, 1.38, 0.24);
    let c5 = vec3f(2.90, 2.35, 1.15);

    var col = mix(c0, c1, smoothstep(0.02, 0.22, t));
    col = mix(col, c2, smoothstep(0.20, 0.46, t));
    col = mix(col, c3, smoothstep(0.42, 0.74, t));
    col = mix(col, c4, smoothstep(0.70, 1.06, t));
    col = mix(col, c5, smoothstep(1.02, 1.42, t));
    return col;
}

fn evalEmberHeat(p: vec3f, N: vec3f, ao: f32, dAsh: f32, dChar: f32, crackMask: f32, isCharcoal: f32) -> f32 {
    let fan = clamp(u.open, 0.0, 1.0);
    let r = length(p.xz * vec2f(0.95, 1.05));

    let coreRadius = mix(0.68, 0.92, fan);
    let coreZone = smoothstep(coreRadius + 0.24, 0.14, r);

    let breath1 = 0.5 + 0.5 * sin(u.time * 0.95 + p.x * 2.8 - p.z * 2.1 + fbm2(p.xz * 2.3) * 3.5);
    let breath2 = 0.5 + 0.5 * sin(u.time * 1.65 - p.x * 3.6 + p.z * 3.1 + 1.4);
    let breath = mix(0.78, 1.14, 0.65 * breath1 + 0.35 * breath2);

    let shelter = smoothstep(0.86, 0.22, ao);
    let underside = smoothstep(0.55, -0.35, N.y);
    let seam = exp(-abs(dAsh - dChar) * 26.0);

    let crackGlow = crackMask * isCharcoal * (0.52 + 0.48 * shelter);

    let ashCore = (1.0 - isCharcoal) * seam * shelter * smoothstep(0.45, 0.05, p.y);
    let charCore = isCharcoal * (shelter * 0.72 + underside * 0.46 + seam * 0.42 + crackGlow * 0.85);

    let micro = 0.72 + 0.52 * fbm3(p * 11.5 + vec3f(0.0, u.time * 0.08, 0.0));

    let rawHeat = coreZone * (charCore + ashCore * 0.85) * micro * breath;

    let heat = rawHeat * mix(0.92, 1.52, fan) + coreZone * shelter * seam * fan * 0.26;
    return clamp(heat, 0.0, 1.45);
}

fn evalStudioEnv(dir: vec3f, mode: i32) -> vec3f {
    let d = normalize(dir);
    let up = clamp(d.y * 0.5 + 0.5, 0.0, 1.0);

    let baseLow = vec3f(0.055, 0.056, 0.060);
    let baseHigh = vec3f(0.165, 0.172, 0.185);
    var env = mix(baseLow, baseHigh, smoothstep(0.32, 0.95, up));

    let sbTop = normalize(vec3f(-0.35, 0.88, 0.32));
    let topBox = smoothstep(0.72, 0.96, dot(d, sbTop));

    let sbFill = normalize(vec3f(0.82, 0.36, 0.44));
    let fillBox = smoothstep(0.76, 0.96, dot(d, sbFill));

    let sbRim = normalize(vec3f(-0.12, 0.42, -0.90));
    let rimBox = smoothstep(0.80, 0.97, dot(d, sbRim));

    let flagL = normalize(vec3f(-0.92, 0.16, -0.35));
    let flagR = normalize(vec3f(0.88, 0.10, -0.46));
    let negFlag = max(smoothstep(0.76, 0.95, dot(d, flagL)),
                      smoothstep(0.78, 0.95, dot(d, flagR)));

    if (mode == 1) {
        var g = mix(0.09, 0.22, smoothstep(0.3, 0.95, up));
        g += topBox * 0.72 + fillBox * 0.38 + rimBox * 0.25;
        g *= (1.0 - 0.65 * negFlag);
        return vec3f(g);
    } else if (mode == 2) {
        let sbGraze = normalize(vec3f(-0.94, 0.20, 0.26));
        let grazeBox = smoothstep(0.82, 0.97, dot(d, sbGraze));
        env *= 0.65;
        env += grazeBox * vec3f(1.15, 1.08, 0.98);
        env += fillBox * vec3f(0.18, 0.21, 0.25);
        env *= (1.0 - 0.72 * negFlag);
        return env;
    } else if (mode == 3) {
        env *= 0.68;
        env += rimBox * vec3f(1.35, 1.32, 1.28);
        env += topBox * vec3f(0.24, 0.25, 0.28);
        env *= (1.0 - 0.60 * negFlag);
        return env;
    }

    env += topBox * vec3f(0.78, 0.75, 0.72);
    env += fillBox * vec3f(0.32, 0.37, 0.45);
    env += rimBox * vec3f(0.36, 0.39, 0.44);
    env *= (1.0 - 0.68 * negFlag);
    return env;
}

fn acesFilm(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

fn D_GGX(NoH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let denom = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * denom * denom, 0.0001);
}

fn G_SchlickGGX(NoV: f32, rough: f32) -> f32 {
    var k = (rough + 1.0);
    k = (k * k) * 0.125;
    return NoV / max(NoV * (1.0 - k) + k, 0.0001);
}

fn evalBRDF(N: vec3f, V: vec3f, L: vec3f, albedo: vec3f, rough: f32, F0: vec3f, wrap: f32) -> vec3f {
    let H = normalize(V + L);
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 0.001);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let diffWrap = max(0.0, (dot(N, L) + wrap) / ((1.0 + wrap) * (1.0 + wrap)));
    let F = F0 + (vec3f(1.0) - F0) * pow(1.0 - VoH, 5.0);
    let D = D_GGX(NoH, rough);
    let G = G_SchlickGGX(NoV, rough) * G_SchlickGGX(max(NoL, 0.001), rough);
    let spec = (D * G * F) / max(4.0 * NoV * max(NoL, 0.001), 0.001);

    let kD = vec3f(1.0) - F;
    return kD * albedo * (diffWrap / PI) + spec * NoL;
}

fn marchScene(ro: vec3f, rd: vec3f) -> f32 {
    var t = 0.02;
    for (var i: i32 = 0; i < 120; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.0006) { return t; }
        t += d * 0.76;
        if (t > MAX_DIST) { break; }
    }
    return -1.0;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / u.res.y;

    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.42, 0.84, 1.08);
        ta = vec3f(0.04, 0.21, 0.04);
        fov = 1.85;
    } else {
        ro = vec3f(0.78, 1.56, 2.52);
        ta = vec3f(0.0, 0.16, 0.02);
        fov = 1.48;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + fov * ww);

    var bg = evalStudioEnv(rd, u.light_mode);
    if (u.light_mode == 1) {
        bg = vec3f(mix(0.14, 0.24, smoothstep(-0.25, 0.55, uv.y)));
    } else {
        bg = mix(bg, vec3f(0.065, 0.068, 0.074), 0.35);
    }

    let t = marchScene(ro, rd);
    var col = bg;

    if (t > 0.0) {
        let p = ro + rd * t;
        let dHero = mapHero(p);

        let isBench = (p.y <= dHero + 0.001);

        var N: vec3f;
        var albedo: vec3f;
        var rough: f32;
        var F0: vec3f;
        var wrap = 0.08;
        var emission = vec3f(0.0);
        var emberBounce = vec3f(0.0);

        let aoN = select(calcHeroNormal(p), vec3f(0.0, 1.0, 0.0), isBench);
        let ao = calcAO(p, aoN);

        if (isBench) {
            let g1 = fbm2(p.xz * 7.5);
            let g2 = noise2(p.xz * 34.0);
            let bGrad = vec2f(
                noise2((p.xz + vec2f(0.01, 0.0)) * 24.0) - noise2((p.xz - vec2f(0.01, 0.0)) * 24.0),
                noise2((p.xz + vec2f(0.0, 0.01)) * 24.0) - noise2((p.xz - vec2f(0.0, 0.01)) * 24.0)
            );
            N = normalize(vec3f(-bGrad.x * 0.08, 1.0, -bGrad.y * 0.08));

            let r = length(p.xz);
            let fallout = smoothstep(2.05, 1.18, r) * smoothstep(0.32, 0.78, fbm2(p.xz * 5.2 + vec2f(4.1)));
            let slateCol = mix(vec3f(0.095, 0.096, 0.102), vec3f(0.135, 0.134, 0.138), g1 * 0.7 + g2 * 0.3);
            let dustCol = vec3f(0.46, 0.45, 0.44);
            albedo = mix(slateCol, dustCol, fallout * 0.38);
            rough = mix(0.62, 0.92, fallout * 0.38);
            F0 = vec3f(0.032);
            wrap = 0.05;

            if (u.light_mode == 1) {
                let lum = dot(albedo, vec3f(0.299, 0.587, 0.114));
                albedo = vec3f(mix(0.22, 0.42, clamp(lum * 1.8, 0.0, 1.0)));
            } else {
                let fan = clamp(u.open, 0.0, 1.0);
                let spill = exp(-max(0.0, r - 0.95) * 2.2) * (0.12 + 0.18 * fan);
                emberBounce = vec3f(1.0, 0.28, 0.04) * spill * (0.35 + 0.65 * ao);
            }
        } else {
            N = calcHeroNormal(p);

            let dAsh = mapAshMound(p);
            let ch = mapCharcoalBed(p);
            let dChar = ch.x;
            let crackMask = ch.y;
            let chunkId = ch.z;

            let isCharcoal = smoothstep(0.012, -0.008, dChar - dAsh);

            let ashNoise = fbm3(p * 14.0 + vec3f(3.1, 1.7, -2.4));
            let dustOnChar = isCharcoal
                * smoothstep(0.42, 0.88, N.y)
                * smoothstep(0.44, 0.74, ashNoise)
                * (1.0 - crackMask * 0.88)
                * smoothstep(0.18, 0.85, length(p.xz));

            let microGrain = noise3(p * 48.0 + vec3f(chunkId * 3.7));
            let sparkle = smoothstep(0.72, 0.96, noise3(p * 85.0 + N * 2.0));
            var charAlbedo = mix(vec3f(0.032, 0.031, 0.033), vec3f(0.068, 0.066, 0.069), microGrain);
            let silverChar = smoothstep(0.55, 0.92, N.y) * smoothstep(0.35, 0.85, fbm3(p * 9.0));
            charAlbedo = mix(charAlbedo, vec3f(0.145, 0.142, 0.140), silverChar * 0.45);
            let charRough = mix(0.56, 0.34, sparkle * 0.65) + crackMask * 0.28;
            let charF0 = vec3f(mix(0.042, 0.078, sparkle));

            let ashMottle = fbm3(p * 9.5 + vec3f(7.2, -3.4, 2.1));
            let ashFine = noise3(p * 52.0);
            let carbonFleck = smoothstep(0.79, 0.90, noise3(p * 36.0 + vec3f(11.3, 5.7, 19.1)));
            let ashLight = vec3f(0.72, 0.70, 0.67);
            let ashMid = vec3f(0.46, 0.45, 0.44);
            var ashAlbedo = mix(ashMid, ashLight, smoothstep(0.24, 0.78, ashMottle * 0.75 + ashFine * 0.25));
            ashAlbedo = mix(ashAlbedo, vec3f(0.09, 0.088, 0.09), carbonFleck * 0.75);
            ashAlbedo *= mix(0.76, 1.0, smoothstep(0.15, 0.95, length(p.xz)));

            let effectiveAsh = clamp((1.0 - isCharcoal) + dustOnChar * 0.78, 0.0, 1.0);
            albedo = mix(charAlbedo, ashAlbedo, effectiveAsh);
            rough = mix(charRough, 0.94, effectiveAsh);
            F0 = mix(charF0, vec3f(0.022), effectiveAsh);
            wrap = mix(0.06, 0.34, effectiveAsh);

            if (u.light_mode == 1) {
                let charGray = mix(0.16, 0.26, microGrain) * (1.0 - 0.35 * crackMask);
                let ashGray = mix(0.54, 0.74, smoothstep(0.22, 0.78, ashMottle * 0.75 + ashFine * 0.25));
                albedo = vec3f(mix(charGray, ashGray, effectiveAsh));
                rough = mix(0.52, 0.88, effectiveAsh);
                F0 = vec3f(0.035);
                emission = vec3f(0.0);
                emberBounce = vec3f(0.0);
            } else {
                let heat = evalEmberHeat(p, N, ao, dAsh, dChar, crackMask, isCharcoal);

                let emitStrength = mix(1.05, 1.85, clamp(u.open, 0.0, 1.0));
                emission = blackbodyColor(heat) * emitStrength;

                let pIn = p - N * 0.035 + vec3f(0.0, -0.04, 0.0);
                let dAshIn = mapAshMound(pIn);
                let dCharIn = mapCharcoalBed(pIn).x;
                let rCore = length(p.xz * vec2f(0.95, 1.05));
                let fan = clamp(u.open, 0.0, 1.0);

                let nearBed = smoothstep(mix(0.95, 1.22, fan), 0.12, rCore);
                let creviceNear = exp(-min(abs(dAshIn), abs(dCharIn)) * 14.0);
                let facingEmber = clamp(0.65 - 0.55 * N.y, 0.12, 1.0);
                let breathBounce = 0.88 + 0.12 * sin(u.time * 0.95 + p.x * 2.4 - p.z * 1.9);

                let bounceIntensity = nearBed * creviceNear * facingEmber
                    * (0.35 + 0.65 * (1.0 - ao * 0.65))
                    * mix(0.52, 1.35, fan) * breathBounce;

                let bounceTint = mix(vec3f(1.0, 0.22, 0.025), vec3f(1.0, 0.44, 0.08), fan);
                emberBounce = bounceTint * bounceIntensity * albedo * (1.15 + 0.75 * effectiveAsh);
            }
        }

        let V = -rd;
        var keyDir: vec3f;
        var fillDir: vec3f;
        var rimDir: vec3f;
        var keyCol: vec3f;
        var fillCol: vec3f;
        var rimCol: vec3f;

        if (u.light_mode == 1) {
            keyDir = normalize(vec3f(-0.55, 0.74, 0.38));
            fillDir = normalize(vec3f(0.72, 0.45, 0.52));
            rimDir = normalize(vec3f(0.15, 0.52, -0.84));
            keyCol = vec3f(2.35);
            fillCol = vec3f(0.78);
            rimCol = vec3f(0.62);
        } else if (u.light_mode == 2) {
            keyDir = normalize(vec3f(-0.95, 0.21, 0.23));
            fillDir = normalize(vec3f(0.70, 0.55, 0.45));
            rimDir = normalize(vec3f(0.25, 0.35, -0.90));
            keyCol = vec3f(2.85, 2.72, 2.52);
            fillCol = vec3f(0.36, 0.40, 0.48);
            rimCol = vec3f(0.45, 0.47, 0.52);
        } else if (u.light_mode == 3) {
            keyDir = normalize(vec3f(-0.18, 0.42, -0.89));
            fillDir = normalize(vec3f(0.45, 0.52, 0.72));
            rimDir = normalize(vec3f(0.78, 0.38, -0.50));
            keyCol = vec3f(3.10, 3.02, 2.95);
            fillCol = vec3f(0.48, 0.52, 0.58);
            rimCol = vec3f(1.15, 1.12, 1.10);
        } else {
            keyDir = normalize(vec3f(-0.52, 0.76, 0.39));
            fillDir = normalize(vec3f(0.76, 0.42, 0.49));
            rimDir = normalize(vec3f(0.12, 0.48, -0.87));
            keyCol = vec3f(1.95, 1.90, 1.84);
            fillCol = vec3f(0.54, 0.62, 0.76);
            rimCol = vec3f(0.68, 0.72, 0.80);
        }

        let shKey = calcSoftShadow(p, N, keyDir);

        var Lo = vec3f(0.0);
        Lo += evalBRDF(N, V, keyDir, albedo, rough, F0, wrap) * keyCol * shKey;
        Lo += evalBRDF(N, V, fillDir, albedo, rough, F0, wrap) * fillCol * (0.45 + 0.55 * ao);
        Lo += evalBRDF(N, V, rimDir, albedo, rough, F0, wrap) * rimCol * (0.35 + 0.65 * ao);

        let R = reflect(-V, N);
        let NoV = max(dot(N, V), 0.0);
        let Fenv = F0 + (max(vec3f(1.0 - rough), F0) - F0) * pow(1.0 - NoV, 5.0);
        let envDiff = evalStudioEnv(N, u.light_mode);
        let envSpec = evalStudioEnv(R, u.light_mode);

        var ambient = (vec3f(1.0) - Fenv) * albedo * envDiff * (0.42 + 0.58 * ao)
                    + Fenv * envSpec * mix(0.85, 0.16, rough) * (0.35 + 0.65 * ao);

        if (!isBench) {
            let rimScatter = pow(1.0 - NoV, 3.2) * wrap * 0.45;
            ambient += albedo * envDiff * rimScatter * ao;
        }

        col = Lo + ambient + emberBounce + emission;

        if (isBench) {
            let fog = smoothstep(3.6, 10.5, t);
            col = mix(col, bg, fog);
        }
    }

    col *= select(1.02, 1.05, u.light_mode == 1);
    col = acesFilm(col);

    let qv = fc / u.res;
    let vig = 0.86 + 0.14 * pow(16.0 * qv.x * qv.y * (1.0 - qv.x) * (1.0 - qv.y), 0.22);
    col *= vig;

    col = mix(vec3f(0.012), vec3f(0.965), col);

    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
