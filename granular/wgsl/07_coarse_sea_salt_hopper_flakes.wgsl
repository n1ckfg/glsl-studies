// Ported from granular/lib/07_coarse_sea_salt_hopper_flakes.glsl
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

fn hash11(p_in: f32) -> f32 {
    var p = fract(p_in * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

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

fn noise2D(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn noise3D(p: vec3f) -> f32 {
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
        v += a * noise2D(p);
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
        v += a * noise3D(p);
        p = p * 2.07 + vec3f(13.7, 29.3, 7.1);
        a *= 0.5;
    }
    return v;
}

fn rot2(a: f32) -> mat2x2f {
    let s = sin(a);
    let c = cos(a);
    return mat2x2f(c, -s, s, c);
}

fn rotEuler(p_in: vec3f, r: vec3f) -> vec3f {
    var p = p_in;
    let p1 = rot2(r.y) * p.xz;
    p = vec3f(p1.x, p.y, p1.y);
    let p2 = rot2(r.x) * p.yz;
    p = vec3f(p.x, p2.x, p2.y);
    let p3 = rot2(r.z) * p.xy;
    p = vec3f(p3.x, p3.y, p.z);
    return p;
}

fn sdOpenStep(r: f32, y: f32, ro: f32, topY: f32) -> f32 {
    let d = vec2f(r - ro, y - topY);
    return length(max(d, vec2f(0.0))) + min(max(d.x, d.y), 0.0);
}

fn sdHopperCrystal(p: vec3f, w: f32, h: f32, wall: f32, aspect: f32) -> f32 {
    let r = max(abs(p.x), abs(p.z) * aspect);

    let d0 = sdOpenStep(r, p.y, w * 1.00, h * 0.27);
    let d1 = sdOpenStep(r, p.y, w * 0.76, h * 0.52);
    let d2 = sdOpenStep(r, p.y, w * 0.52, h * 0.77);
    let d3 = sdOpenStep(r, p.y, w * 0.27, h * 1.00);
    let dSteps = min(min(d0, d1), min(d2, d3));

    let bev = 0.0028 * w;
    let dShell = abs(dSteps) - (wall - bev);
    let q = vec2f(dShell, -p.y + bev);
    let d = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - bev;
    return d;
}

fn sdMiniHopper(p: vec3f, w: f32, h: f32, wall: f32) -> f32 {
    let r = max(abs(p.x), abs(p.z));
    let d0 = sdOpenStep(r, p.y, w * 1.00, h * 0.36);
    let d1 = sdOpenStep(r, p.y, w * 0.64, h * 0.70);
    let d2 = sdOpenStep(r, p.y, w * 0.32, h * 1.00);
    let dSteps = min(d0, min(d1, d2));
    let bev = 0.003 * w;
    let q = vec2f(abs(dSteps) - (wall - bev), -p.y + bev);
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - bev;
}

fn evalFlake(p: vec3f, pos: vec3f, ang: vec3f, w: f32, h: f32, wall: f32, aspect: f32, curD: f32) -> f32 {
    let boundR = length(vec2f(w * 1.45, h)) + wall + 0.02;
    var q = p - pos;
    let lb = length(q) - boundR;
    if (lb >= curD) { return curD; }
    q = rotEuler(q, ang);
    q = vec3f(q.x, q.y + h * 0.38, q.z);
    return min(curD, sdHopperCrystal(q, w, h, wall, aspect));
}

fn evalMiniFlake(p: vec3f, pos: vec3f, ang: vec3f, w: f32, h: f32, wall: f32, curD: f32) -> f32 {
    let boundR = length(vec2f(w * 1.45, h)) + wall + 0.015;
    var q = p - pos;
    let lb = length(q) - boundR;
    if (lb >= curD) { return curD; }
    q = rotEuler(q, ang);
    q = vec3f(q.x, q.y + h * 0.38, q.z);
    return min(curD, sdMiniHopper(q, w, h, wall));
}

fn sdMoundCore(p: vec3f, openT: f32) -> f32 {
    let rad = mix(0.86, 0.74, openT);
    let hgt = mix(0.46, 0.28, openT);

    let r = length(p.xz);
    let lb = length(p - vec3f(0.0, hgt * 0.35, 0.0)) - (rad + 0.18);
    if (lb > 0.25) { return lb; }

    let profile = hgt * exp(-1.65 * (r * r) / (rad * rad)) - 0.04;

    let fp = p * 7.5;
    let fp1 = rotEuler(fp, vec3f(0.35, 0.65, 0.22));
    let fp2 = rotEuler(fp * 1.45 + vec3f(2.3, 1.1, 4.7), vec3f(-0.42, 1.15, -0.30));
    let c1 = max(abs(fract(fp1.x) - 0.5), max(abs(fract(fp1.y) - 0.5), abs(fract(fp1.z) - 0.5)));
    let c2 = max(abs(fract(fp2.x) - 0.5), max(abs(fract(fp2.y) - 0.5), abs(fract(fp2.z) - 0.5)));
    let facet = (0.5 - min(c1, c2 * 0.92)) * 0.085;

    let dCone = (p.y - (profile + facet)) * 0.72;
    let dClip = max(dCone, r - (rad + 0.06));
    return max(dClip, -p.y);
}

fn mapHero(p: vec3f) -> f32 {
    let openT = clamp(u.open, 0.0, 1.0);
    let easeOpen = openT * openT * (3.0 - 2.0 * openT);

    let globalBound = length(p - vec3f(0.0, 0.32, 0.0)) - 2.45;
    if (globalBound > 0.35) { return globalBound; }

    var d = 1e5;

    d = min(d, sdMoundCore(p, easeOpen));

    let heroScale = mix(1.0, 1.42, easeOpen);
    let fanOut = mix(1.0, 1.85, easeOpen);
    let crownDrop = mix(0.0, -0.10, easeOpen);

    d = evalFlake(p,
        vec3f(0.04, 0.45 + crownDrop, 0.24) * vec3f(fanOut, 1.0, fanOut),
        vec3f(mix(2.35, 2.18, easeOpen), 0.38, 0.14),
        0.185 * heroScale, 0.135 * heroScale, 0.015 * heroScale, 0.96, d);

    d = evalFlake(p,
        vec3f(-0.08, 0.52 + crownDrop * 0.8, -0.04) * vec3f(fanOut * 0.75, 1.0, fanOut * 0.75),
        vec3f(0.24, 0.82, -0.18),
        0.195 * heroScale, 0.150 * heroScale, 0.015 * heroScale, 1.04, d);

    d = evalFlake(p,
        vec3f(-0.34, 0.36 + crownDrop * 0.6, 0.16) * vec3f(fanOut, 1.0, fanOut),
        vec3f(2.45, -0.75, 0.42),
        0.175 * heroScale, 0.128 * heroScale, 0.014 * heroScale, 0.94, d);

    d = evalFlake(p,
        vec3f(0.36, 0.34 + crownDrop * 0.6, 0.12) * vec3f(fanOut, 1.0, fanOut),
        vec3f(0.55, 0.48, -0.52),
        0.180 * heroScale, 0.132 * heroScale, 0.014 * heroScale, 1.05, d);

    d = evalFlake(p,
        vec3f(-0.26, 0.25 + crownDrop * 0.3, 0.44) * vec3f(fanOut * 0.92, 1.0, fanOut * 0.92),
        vec3f(2.10, 0.52, -0.35),
        0.170 * heroScale, 0.122 * heroScale, 0.014 * heroScale, 0.98, d);

    d = evalFlake(p,
        vec3f(0.28, 0.24 + crownDrop * 0.3, 0.42) * vec3f(fanOut * 0.92, 1.0, fanOut * 0.92),
        vec3f(0.68, -0.45, 0.32),
        0.168 * heroScale, 0.124 * heroScale, 0.014 * heroScale, 1.03, d);

    d = evalFlake(p,
        vec3f(-0.28, 0.35 + crownDrop * 0.5, -0.30) * vec3f(fanOut * 0.95, 1.0, fanOut * 0.95),
        vec3f(-0.52, 1.15, 0.38),
        0.182 * heroScale, 0.138 * heroScale, 0.014 * heroScale, 0.97, d);

    d = evalFlake(p,
        vec3f(0.30, 0.32 + crownDrop * 0.5, -0.28) * vec3f(fanOut * 0.95, 1.0, fanOut * 0.95),
        vec3f(2.58, -1.05, -0.28),
        0.176 * heroScale, 0.130 * heroScale, 0.014 * heroScale, 1.02, d);

    if (length(p - vec3f(0.0, 0.18, 0.0)) - 1.55 < d) {
        for (var i: i32 = 0; i < 12; i = i + 1) {
            let fi = f32(i);
            let angY = fi * 2.399963 + 0.42;
            var ringR = mix(0.48, 0.84, fract(fi * 0.37 + 0.15));
            ringR *= mix(1.0, 1.32, easeOpen);

            var hPos = mix(0.22, 0.075, clamp((ringR - 0.42) / 0.55, 0.0, 1.0));
            hPos = max(hPos, 0.065);
            let cPos = vec3f(cos(angY) * ringR, hPos, sin(angY) * ringR);

            let sz = mix(0.115, 0.155, hash11(fi * 11.7 + 3.1)) * mix(1.0, 1.16, easeOpen);
            let sh = sz * mix(0.68, 0.80, hash11(fi * 7.3 + 1.9));
            let m = fi - 2.0 * floor(fi / 2.0);
            let invertFlip = select(3.14159, 0.0, m < 0.5);
            let cAng = vec3f(
                invertFlip + (hash11(fi * 5.1) - 0.5) * 1.15,
                angY + hash11(fi * 9.3) * 3.14,
                (hash11(fi * 13.7) - 0.5) * 0.95
            );
            d = evalMiniFlake(p, cPos, cAng, sz, sh, sz * 0.095, d);
        }
    }

    if (p.y < 0.42) {
        let rimScale = mix(1.0, 1.28, easeOpen);

        d = evalFlake(p,
            vec3f(-0.88, 0.072 * rimScale, 0.82),
            vec3f(3.14159 - 0.06, 0.62, 0.04),
            0.145 * rimScale, 0.105 * rimScale, 0.012 * rimScale, 0.98, d);

        d = evalFlake(p,
            vec3f(0.76, 0.044 * rimScale, 0.88),
            vec3f(0.03, -0.45, -0.02),
            0.135 * rimScale, 0.102 * rimScale, 0.011 * rimScale, 1.04, d);

        d = evalFlake(p,
            vec3f(0.22, 0.056 * rimScale, 1.06),
            vec3f(2.22, 0.35, 0.25),
            0.128 * rimScale, 0.095 * rimScale, 0.011 * rimScale, 0.95, d);

        for (var i: i32 = 0; i < 7; i = i + 1) {
            let fi = f32(i);
            let a = fi * 0.92 + 0.18;
            var rr = mix(1.06, 1.56, hash11(fi * 17.3 + 2.1));
            rr += easeOpen * 0.16;
            let sz = mix(0.068, 0.115, hash11(fi * 23.1 + 5.7)) * mix(1.0, 1.15, easeOpen);
            let sh = sz * 0.74;
            let flipped = hash11(fi * 31.7) > 0.45;
            let yRest = select(sh * 0.38, sh * 0.62, flipped);
            let pos = vec3f(cos(a) * rr, yRest, sin(a) * rr);
            let ang = vec3f(
                select(0.05, 3.14159 - 0.08, flipped),
                a * 1.7 + 0.5,
                (hash11(fi * 41.3) - 0.5) * 0.18
            );
            d = evalMiniFlake(p, pos, ang, sz, sh, sz * 0.10, d);
        }
    }

    return d;
}

fn map(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0012;
    let k = vec2f(1.0, -1.0);
    let kxyy = vec3f(k.x, k.y, k.y);
    let kyyx = vec3f(k.y, k.y, k.x);
    let kyxy = vec3f(k.y, k.x, k.y);
    let kxxx = vec3f(k.x, k.x, k.x);
    return normalize(
        kxyy * map(p + kxyy * e) +
        kyyx * map(p + kyyx * e) +
        kyxy * map(p + kyxy * e) +
        kxxx * map(p + kxxx * e)
    );
}

fn calcSoftShadow(p: vec3f, N: vec3f, L: vec3f, tMax: f32, k: f32) -> f32 {
    let ro = p + N * 0.014;
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + L * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, N: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.012 + 0.042 * f32(i);
        let d = map(p + N * h);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.35 * occ, 0.08, 1.0);
}

fn calcThicknessSSS(p: vec3f, L: vec3f) -> f32 {
    let s1 = clamp(mapHero(p + L * 0.030) / 0.030, -1.0, 1.0);
    let s2 = clamp(mapHero(p + L * 0.085) / 0.085, -1.0, 1.0);
    let s3 = clamp(mapHero(p + L * 0.180) / 0.180, -1.0, 1.0);
    let trans = (s1 * 0.45 + s2 * 0.35 + s3 * 0.20) * 0.5 + 0.5;
    return clamp(trans, 0.0, 1.0);
}

fn sampleStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let y = clamp(rd.y, -1.0, 1.0);

    var baseCol = mix(vec3f(0.032, 0.034, 0.038), vec3f(0.11, 0.118, 0.132), smoothstep(-0.1, 0.75, y));
    if (lightMode == 1) {
        baseCol = vec3f(dot(baseCol, vec3f(0.299, 0.587, 0.114)));
    }

    let sbTop = smoothstep(0.55, 0.88, rd.y) * smoothstep(0.65, 0.15, abs(rd.x)) * smoothstep(0.65, 0.15, abs(rd.z));
    let keyBoxDir = select(
        select(normalize(vec3f(-0.62, 0.68, 0.39)), normalize(vec3f(0.18, 0.44, -0.88)), lightMode == 3),
        normalize(vec3f(-0.88, 0.24, 0.41)), lightMode == 2);
    let sbKey = smoothstep(0.78, 0.96, dot(rd, keyBoxDir));

    let rimBoxDir = select(normalize(vec3f(0.72, 0.42, -0.55)), normalize(vec3f(-0.35, 0.55, -0.76)), lightMode == 3);
    let sbRim = smoothstep(0.82, 0.97, dot(rd, rimBoxDir));

    let negFlagR = smoothstep(0.60, 0.85, dot(rd, normalize(vec3f(0.88, 0.12, 0.46))));
    let negFlagL = smoothstep(0.68, 0.90, dot(rd, normalize(vec3f(-0.82, 0.06, -0.56))));
    let negMask = 1.0 - 0.78 * max(negFlagR, negFlagL);

    var keyTint = vec3f(1.04, 1.00, 0.95);
    var rimTint = vec3f(0.92, 0.97, 1.06);
    var topTint = vec3f(0.98, 0.99, 1.02);

    if (lightMode == 1) {
        keyTint = vec3f(1.0);
        rimTint = vec3f(1.0);
        topTint = vec3f(1.0);
    } else if (lightMode == 2) {
        keyTint = vec3f(1.08, 0.98, 0.86);
        rimTint = vec3f(0.85, 0.92, 1.05);
    } else if (lightMode == 3) {
        keyTint = vec3f(1.10, 1.03, 0.94);
        rimTint = vec3f(0.96, 1.00, 1.06);
    }

    var col = baseCol * negMask;
    col += topTint * sbTop * select(0.85, 0.42, lightMode == 2);
    col += keyTint * sbKey * select(1.95, 2.40, lightMode == 3);
    col += rimTint * sbRim * 1.35;
    return col;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * a2 - NoH) * NoH + 1.0;
    return a2 / (3.14159265 * d * d + 1e-6);
}

fn G_Smith(NoV: f32, NoL: f32, a: f32) -> f32 {
    var k = (a + 1.0);
    k = (k * k) * 0.125;
    let gV = NoV / (NoV * (1.0 - k) + k + 1e-6);
    let gL = NoL / (NoL * (1.0 - k) + k + 1e-6);
    return gV * gL;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

fn shadeSlateBench(p: vec3f, V: vec3f, Lkey: vec3f, keyCol: vec3f, Lrim: vec3f, rimCol: vec3f, lightMode: i32) -> vec3f {
    let uv = p.xz;
    let strata = fbm2(uv * vec2f(2.6, 5.2) + vec2f(0.0, fbm2(uv * 1.4) * 1.1));
    let cleave = smoothstep(0.35, 0.72, strata);
    let grain = noise2D(uv * 42.0) * 0.5 + noise2D(uv * 115.0) * 0.5;

    let eps = 0.004;
    let h0 = strata * 0.65 + grain * 0.18;
    let hx = fbm2((uv + vec2f(eps, 0.0)) * vec2f(2.6, 5.2) + vec2f(0.0, fbm2((uv + vec2f(eps, 0.0)) * 1.4) * 1.1)) * 0.65
           + (noise2D((uv + vec2f(eps, 0.0)) * 42.0) * 0.5 + noise2D((uv + vec2f(eps, 0.0)) * 115.0) * 0.5) * 0.18;
    let hz = fbm2((uv + vec2f(0.0, eps)) * vec2f(2.6, 5.2) + vec2f(0.0, fbm2((uv + vec2f(0.0, eps)) * 1.4) * 1.1)) * 0.65
           + (noise2D((uv + vec2f(0.0, eps)) * 42.0) * 0.5 + noise2D((uv + vec2f(0.0, eps)) * 115.0) * 0.5) * 0.18;
    let N = normalize(vec3f((h0 - hx) * 1.85, 1.0, (h0 - hz) * 1.85));

    let slateDark = select(vec3f(0.036, 0.040, 0.048), vec3f(0.042), lightMode == 1);
    let slateMid = select(vec3f(0.064, 0.070, 0.082), vec3f(0.072), lightMode == 1);
    var albedo = mix(slateDark, slateMid, cleave * 0.75 + grain * 0.25);

    let rBase = length(p.xz);
    let dustZone = smoothstep(1.75, 0.65, rBase);
    let dustSpeck = smoothstep(0.84, 0.96, noise2D(uv * 58.0)) * dustZone * 0.35;
    albedo = mix(albedo, vec3f(0.42), dustSpeck);

    var rough = mix(0.56, 0.34, cleave) + (grain - 0.5) * 0.08;
    rough = clamp(rough, 0.28, 0.72);
    let F0 = vec3f(0.038);

    let shKey = calcSoftShadow(p, vec3f(0.0, 1.0, 0.0), Lkey, 4.0, select(10.0, 14.0, lightMode == 2));
    let ao = calcAO(p, vec3f(0.0, 1.0, 0.0));

    let NoV = max(dot(N, V), 0.001);

    let NoL = max(dot(N, Lkey), 0.0);
    let H = normalize(V + Lkey);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);
    let F = F_Schlick(VoH, F0);
    let D = D_GGX(NoH, rough * rough);
    let G = G_Smith(NoV, NoL, rough * rough);
    let specKey = (D * G * F) / (4.0 * NoV * NoL + 1e-4);
    let diffKey = (vec3f(1.0) - F) * albedo / 3.14159265;
    var col = (diffKey + specKey) * keyCol * NoL * shKey;

    let NoLr = max(dot(N, Lrim), 0.0);
    let Hr = normalize(V + Lrim);
    let Fr = F_Schlick(max(dot(V, Hr), 0.0), F0);
    let Dr = D_GGX(max(dot(N, Hr), 0.0), rough * rough);
    let Gr = G_Smith(NoV, NoLr, rough * rough);
    let specRim = (Dr * Gr * Fr) / (4.0 * NoV * NoLr + 1e-4);
    col += ((vec3f(1.0) - Fr) * albedo / 3.14159265 + specRim) * rimCol * NoLr * mix(0.35, 1.0, ao);

    let R = reflect(-V, N);
    let envSpec = sampleStudioEnv(R, lightMode);
    let envDiff = sampleStudioEnv(N, lightMode);
    let Fenv = F_Schlick(NoV, F0);
    col += albedo * envDiff * 0.48 * ao;
    col += envSpec * Fenv * (1.0 - rough * 0.65) * ao * 0.85;

    let vig = smoothstep(4.8, 1.2, rBase);
    col *= mix(0.45, 1.0, vig);

    return col;
}

fn shadeSaltCrystal(p: vec3f, Ngeom: vec3f, V: vec3f, Lkey: vec3f, keyCol: vec3f, Lrim: vec3f, rimCol: vec3f, lightMode: i32) -> vec3f {
    let micro1 = fbm3(p * 34.0);
    let micro2 = noise3D(p * 120.0);
    let gN = vec3f(
        fbm3(p * 34.0 + vec3f(0.08, 0.0, 0.0)) - micro1,
        fbm3(p * 34.0 + vec3f(0.0, 0.08, 0.0)) - micro1,
        fbm3(p * 34.0 + vec3f(0.0, 0.0, 0.08)) - micro1
    );
    let N = normalize(Ngeom + gN * 0.14);

    let dCenter = mapHero(p);
    let dLap = (
        mapHero(p + vec3f(0.008, 0.0, 0.0)) + mapHero(p - vec3f(0.008, 0.0, 0.0)) +
        mapHero(p + vec3f(0.0, 0.008, 0.0)) + mapHero(p - vec3f(0.0, 0.008, 0.0)) +
        mapHero(p + vec3f(0.0, 0.0, 0.008)) + mapHero(p - vec3f(0.0, 0.0, 0.008))
    ) / 6.0 - dCenter;
    let edgeHighlight = clamp(dLap * 48.0, 0.0, 1.0);

    let baseWhite = select(vec3f(0.86, 0.87, 0.89), vec3f(0.84), lightMode == 1);
    let frostTint = select(vec3f(0.78, 0.81, 0.84), vec3f(0.76), lightMode == 1);
    var albedo = mix(frostTint, baseWhite, 0.55 + 0.35 * micro1 + 0.10 * micro2);
    albedo = mix(albedo, vec3f(0.95), edgeHighlight * 0.28);

    let F0 = vec3f(0.046);
    let roughSharp = mix(0.16, 0.09, edgeHighlight);
    let roughFrost = mix(0.46, 0.34, micro1);

    let ao = calcAO(p, Ngeom);
    let shKey = calcSoftShadow(p, Ngeom, Lkey, 2.8, 12.0);
    let sssKey = calcThicknessSSS(p, Lkey);
    let sssRim = calcThicknessSSS(p, Lrim);

    let NoV = max(dot(N, V), 0.001);
    let NoL = max(dot(N, Lkey), 0.0);

    let wrapDiff = clamp((dot(N, Lkey) + 0.42) / 1.42, 0.0, 1.0);
    let sssTint = select(vec3f(0.98, 0.96, 0.92), vec3f(0.92), lightMode == 1);

    let Hback = normalize(Lkey + N * 0.35);
    let backScatter = pow(clamp(dot(V, -Hback), 0.0, 1.0), 3.0);
    let sssBoost = select(0.72, 1.55, lightMode == 3);
    var sssTerm = sssTint * keyCol * (backScatter * 0.65 + sssKey * 0.45) * sssBoost * mix(0.45, 1.0, shKey * 0.5 + 0.5);

    let HbackRim = normalize(Lrim + N * 0.35);
    let backRim = pow(clamp(dot(V, -HbackRim), 0.0, 1.0), 2.5);
    sssTerm += sssTint * rimCol * (backRim * 0.45 + sssRim * 0.30) * 0.48;

    let H = normalize(V + Lkey);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);
    let F = F_Schlick(VoH, F0);
    let specSharp = (D_GGX(NoH, roughSharp * roughSharp) * G_Smith(NoV, NoL, roughSharp * roughSharp)) / (4.0 * NoV * NoL + 1e-4);
    let specBroad = (D_GGX(NoH, roughFrost * roughFrost) * G_Smith(NoV, NoL, roughFrost * roughFrost)) / (4.0 * NoV * NoL + 1e-4);
    let specKey = F * (specSharp * (0.62 + 0.55 * edgeHighlight) + specBroad * 0.38);

    let NoLr = max(dot(N, Lrim), 0.0);
    let Hr = normalize(V + Lrim);
    let NoHr = max(dot(N, Hr), 0.0);
    let Fr = F_Schlick(max(dot(V, Hr), 0.0), F0);
    let specRimSharp = (D_GGX(NoHr, roughSharp * roughSharp) * G_Smith(NoV, NoLr, roughSharp * roughSharp)) / (4.0 * NoV * NoLr + 1e-4);
    let specRim = Fr * specRimSharp * (0.55 + 0.45 * edgeHighlight);

    var col = vec3f(0.0);
    col += (albedo / 3.14159265) * keyCol * wrapDiff * mix(0.28, 1.0, shKey) * 0.92;
    col += specKey * keyCol * NoL * mix(0.18, 1.0, shKey);
    col += (albedo / 3.14159265) * rimCol * max(dot(N, Lrim) * 0.7 + 0.3, 0.0) * 0.36 * ao;
    col += specRim * rimCol * NoLr;
    col += sssTerm * albedo * 0.46;

    let R = reflect(-V, N);
    let envSpec = sampleStudioEnv(R, lightMode);
    let envDiff = sampleStudioEnv(N, lightMode);
    let Fenv = F_Schlick(NoV, F0);

    col += albedo * envDiff * 0.42 * ao;
    col += envSpec * Fenv * (0.75 + 0.65 * edgeHighlight) * mix(0.45, 1.0, ao);

    let glint = pow(max(dot(R, Lkey), 0.0), 48.0) * edgeHighlight * shKey;
    col += keyCol * glint * 0.24;

    return col;
}

fn acesFilm(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / u.res.y;

    var ro: vec3f;
    var ta: vec3f;
    var fl: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.26, 0.78, 1.12);
        ta = vec3f(0.03, 0.28, 0.16);
        fl = 3.05;
    } else {
        ro = vec3f(0.0, 2.18, 3.88);
        ta = vec3f(0.0, 0.16, 0.04);
        fl = 1.95;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fl * cw);

    var Lkey: vec3f;
    var keyCol: vec3f;
    var Lrim: vec3f;
    var rimCol: vec3f;
    if (u.light_mode == 1) {
        Lkey = normalize(vec3f(-0.62, 0.68, 0.39));
        keyCol = vec3f(1.55);
        Lrim = normalize(vec3f(0.70, 0.45, -0.55));
        rimCol = vec3f(0.72);
    } else if (u.light_mode == 2) {
        Lkey = normalize(vec3f(-0.88, 0.24, 0.41));
        keyCol = vec3f(1.95, 1.82, 1.66);
        Lrim = normalize(vec3f(0.76, 0.36, -0.53));
        rimCol = vec3f(0.58, 0.65, 0.76);
    } else if (u.light_mode == 3) {
        Lkey = normalize(vec3f(0.18, 0.44, -0.88));
        keyCol = vec3f(2.05, 1.96, 1.84);
        Lrim = normalize(vec3f(-0.62, 0.56, 0.55));
        rimCol = vec3f(0.62, 0.66, 0.72);
    } else {
        Lkey = normalize(vec3f(-0.62, 0.68, 0.39));
        keyCol = vec3f(1.62, 1.58, 1.52);
        Lrim = normalize(vec3f(0.70, 0.45, -0.55));
        rimCol = vec3f(0.68, 0.74, 0.84);
    }

    var t = 0.0;
    let tMax = 14.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.00045 * (1.0 + t * 0.25)) {
            hit = true;
            break;
        }
        t += d * 0.92;
        if (t > tMax) { break; }
    }

    var col: vec3f;
    if (hit) {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);
        let V = -rd;

        if (isBench) {
            col = shadeSlateBench(p, V, Lkey, keyCol, Lrim, rimCol, u.light_mode);
        } else {
            let N = calcNormal(p);
            col = shadeSaltCrystal(p, N, V, Lkey, keyCol, Lrim, rimCol, u.light_mode);
        }

        let bg = sampleStudioEnv(rd, u.light_mode) * 0.42;
        let fog = 1.0 - exp(-0.012 * t * t);
        col = mix(col, bg, clamp(fog, 0.0, 0.85));
    } else {
        col = sampleStudioEnv(rd, u.light_mode) * 0.42;
    }

    col *= 0.80;
    col = acesFilm(col);

    if (u.light_mode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));
    col = clamp(col * 0.90 + 0.02, vec3f(0.0), vec3f(0.92));

    return vec4f(col, 1.0);
}
