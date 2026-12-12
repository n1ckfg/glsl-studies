// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fungi_marine/lib/05_acorn_barnacle_cluster.glsl to WGSL for tools/wgsl.
// The five standard uniforms are supplied by the harness; the study's uniforms
// are all core (uResolution, uTime, uOpen, uLightMode, uCamMode).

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

fn glslRefract(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let d = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - d * d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * i - (eta * d + sqrt(k)) * n;
}

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

const MAT_BENCH: f32 = 0.0;
const MAT_BASALT: f32 = 1.0;
const MAT_SHELL: f32 = 2.0;
const MAT_OPERCULUM: f32 = 3.0;
const MAT_CIRRI: f32 = 4.0;




fn hash13(p3_in: vec3f) -> f32 {
    var p3 = p3_in;
    p3 = fract(p3 * 0.1031);
    p3 += dot(p3, p3.zyx + 31.32);
    return fract((p3.x + p3.y) * p3.z);
}

fn noise3(p: vec3f) -> f32 {
    var i: vec3f = floor(p);
    var f: vec3f = fract(p);
    f = f * f * (3.0 - 2.0 * f);

    var n000: f32 = hash13(i + vec3f(0.0, 0.0, 0.0));
    var n100: f32 = hash13(i + vec3f(1.0, 0.0, 0.0));
    var n010: f32 = hash13(i + vec3f(0.0, 1.0, 0.0));
    var n110: f32 = hash13(i + vec3f(1.0, 1.0, 0.0));
    var n001: f32 = hash13(i + vec3f(0.0, 0.0, 1.0));
    var n101: f32 = hash13(i + vec3f(1.0, 0.0, 1.0));
    var n011: f32 = hash13(i + vec3f(0.0, 1.0, 1.0));
    var n111: f32 = hash13(i + vec3f(1.0, 1.0, 1.0));

    var nx00: f32 = mix(n000, n100, f.x);
    var nx10: f32 = mix(n010, n110, f.x);
    var nx01: f32 = mix(n001, n101, f.x);
    var nx11: f32 = mix(n011, n111, f.x);

    var nxy0: f32 = mix(nx00, nx10, f.y);
    var nxy1: f32 = mix(nx01, nx11, f.y);

    return mix(nxy0, nxy1, f.z);
}

fn fbm3(p_in: vec3f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var rot: mat3x3f = mat3x3f(
         0.00,  0.80,  0.60,
        -0.80,  0.36, -0.48,
        -0.60, -0.48,  0.64
    );
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise3(p);
        p = rot * p * 2.03 + vec3f(17.1, 31.7, 11.3);
        a *= 0.5;
    }
    return v;
}

fn fbm2(p_in: vec3f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    for (var i: i32 = 0; i < 2; i = i + 1) {
        v += a * noise3(p);
        p = p * 2.07 + vec3f(7.3, 13.1, 5.7);
        a *= 0.5;
    }
    return v;
}


fn ridgedBasalt(p_in: vec3f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.55;
    for (var i: i32 = 0; i < 3; i = i + 1) {
        var n: f32 = 1.0 - abs(noise3(p) * 2.0 - 1.0);
        v += a * n * n;
        p = p * 2.15 + vec3f(11.4, 5.9, 19.2);
        a *= 0.48;
    }
    return v;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    var h: f32 = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn rot2(a: f32) -> mat2x2f {
    var c: f32 = cos(a);
    var s: f32 = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn basisFromUp(up: vec3f, yaw: f32) -> mat3x3f {
    var w: vec3f = normalize(up);
    var refUp: vec3f = select(vec3f(0.0, 0.0, 1.0), vec3f(0.0, 1.0, 0.0), (abs(w.y) < 0.99));
    var uu: vec3f = normalize(cross(refUp, w));
    var v: vec3f = cross(w, uu);
    var c: f32 = cos(yaw);
    var s: f32 = sin(yaw);
    var u2: vec3f = uu * c + v * s;
    var v2: vec3f = -uu * s + v * c;
    return mat3x3f(u2, w, v2);
}

fn sdSegmentT(p: vec3f, a: vec3f, b: vec3f) -> vec2f {
    var pa: vec3f = p - a;
    var ba: vec3f = b - a;
    var h: f32 = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return vec2f(length(pa - ba * h), h);
}




const ROCK_CENTER: vec3f = vec3f(0.0, 0.04, 0.02);
const ROCK_RAD: vec3f = vec3f(1.12, 0.56, 0.88);
const ROCK_ROT: f32 = 0.14;


fn rockBaseHeight(xz: vec2f) -> f32 {
    var q: vec2f = rot2(ROCK_ROT) * (xz - ROCK_CENTER.xz);
    var r: vec2f = q / ROCK_RAD.xz;
    var d2: f32 = dot(r, r);
    if (d2 >= 0.98) { return 0.04; }
    return ROCK_CENTER.y + ROCK_RAD.y * sqrt(max(1.0 - d2, 0.0));
}


fn rockBaseNormal(xz: vec2f) -> vec3f {
    var q: vec2f = rot2(ROCK_ROT) * (xz - ROCK_CENTER.xz);
    var y: f32 = rockBaseHeight(xz) - ROCK_CENTER.y;
    var nLocal: vec3f = vec3f(
        q.x / (ROCK_RAD.x * ROCK_RAD.x),
        max(y, 0.05) / (ROCK_RAD.y * ROCK_RAD.y),
        q.y / (ROCK_RAD.z * ROCK_RAD.z)
    );
    nLocal = vec3f((rot2(-ROCK_ROT) * nLocal.xz).x, nLocal.y, (rot2(-ROCK_ROT) * nLocal.xz).y);
    return normalize(nLocal);
}


fn rockFractureDisp(p: vec3f) -> f32 {
    var ridge: f32 = ridgedBasalt(p * 2.4 + vec3f(2.3, 0.8, 4.1));
    var ledge: f32 = (fbm2(p * 4.8 + vec3f(7.1, 3.4, 1.7)) - 0.5);
    var micro: f32 = (noise3(p * 12.5 + vec3f(1.2, 6.4, 2.8)) - 0.5);
    
    var flankWeight: f32 = mix(0.62, 1.15, smoothstep(0.55, 0.15, p.y));
    return ((ridge - 0.52) * 0.055 + ledge * 0.028 + micro * 0.008) * flankWeight;
}


fn rockAnchor(xz: vec2f) -> vec3f {
    var y0: f32 = rockBaseHeight(xz);
    var p0: vec3f = vec3f(xz.x, y0, xz.y);
    var disp: f32 = rockFractureDisp(p0);
    
    return vec3f(xz.x, max(y0 - disp - 0.018, 0.06), xz.y);
}

fn sdBasaltRock(p: vec3f) -> f32 {
    var b: f32 = length(p - vec3f(0.0, 0.28, 0.02)) - 1.48;
    if (b > 0.35) { return b; }

    var q: vec3f = p - ROCK_CENTER;
    q = vec3f((rot2(ROCK_ROT) * q.xz).x, q.y, (rot2(ROCK_ROT) * q.xz).y);

    
    var k0: f32 = length(q / ROCK_RAD);
    var k1: f32 = length(q / (ROCK_RAD * ROCK_RAD));
    var d: f32 = k0 * (k0 - 1.0) / max(k1, 1e-4);

    
    var f1: f32 = dot(q, normalize(vec3f( 0.86,  0.34,  0.38))) - 0.96;
    var f2: f32 = dot(q, normalize(vec3f(-0.88,  0.32,  0.35))) - 0.96;
    var f3: f32 = dot(q, normalize(vec3f( 0.14,  0.36, -0.92))) - 0.78;
    var f4: f32 = dot(q, normalize(vec3f(-0.28,  0.34,  0.90))) - 0.82;

    d = smax(d, f1, 0.12);
    d = smax(d, f2, 0.12);
    d = smax(d, f3, 0.12);
    d = smax(d, f4, 0.14);

    
    d += rockFractureDisp(p);

    
    var baseCut: f32 = -p.y + 0.002;
    d = smax(d, baseCut, 0.030);

    return d * 0.82;
}





fn sdBarnacle(pWorld: vec3f, xzPos: vec2f, yaw: f32, R: f32, H: f32, seed: f32, hasCirri: bool) -> vec3f {
    var center: vec3f = rockAnchor(xzPos);
    var upDir: vec3f = rockBaseNormal(xzPos);

    var openAmt: f32 = clamp(u.open, 0.0, 1.0);
    var maxReach: f32 = max(R * 1.28, H * (1.25 + 0.75 * openAmt));
    var bDist: f32 = length(pWorld - (center + upDir * (H * 0.48))) - maxReach;
    if (bDist > 0.10) {
        return vec3f(bDist, MAT_SHELL, 0.0);
    }

    var M: mat3x3f = basisFromUp(upDir, yaw);
    var q: vec3f = transpose(M) * (pWorld - center);

    
    var qs: vec3f = vec3f(q.x * 1.05, q.y, q.z * 0.95);
    var r: f32 = length(qs.xz);
    var ang: f32 = atan2(qs.z, qs.x);
    var yNorm: f32 = clamp(q.y / max(H, 1e-4), -0.35, 1.25);

    
    
    
    var plateAng: f32 = ang + 0.07 * sin(ang * 2.0 + seed * 5.0);
    var platePhase: f32 = fract(plateAng / (TAU / 6.0) + 0.5);
    var seamDist: f32 = min(platePhase, 1.0 - platePhase);
    var sutureGroove: f32 = smoothstep(0.09, 0.0, seamDist);
    var plateStep: f32 = (platePhase - 0.5) * 0.032;

    
    var flute: f32 = sin(plateAng * 18.0 + sin(plateAng * 6.0) * 0.65 + seed * 3.1) * 0.5
                + sin(plateAng * 30.0 - seed * 4.7) * 0.25;
    var fluteEnv: f32 = mix(1.0, 0.48, clamp(yNorm, 0.0, 1.0));

    
    var striae: f32 = sin(yNorm * 28.0 + sin(ang * 6.0) * 1.1 + seed * 9.0) * 0.5 + 0.5;
    var striaeDisp: f32 = (striae - 0.5) * 0.013 * R;

    
    var baseFlare: f32 = exp(-max(yNorm, 0.0) * 4.2) * 0.16 * R;
    var rOuter: f32 = mix(R * 1.00, R * 0.49, smoothstep(-0.08, 1.0, yNorm))
                 + sin(clamp(yNorm, 0.0, 1.0) * PI) * 0.05 * R
                 + baseFlare
                 + R * (flute * 0.048 * fluteEnv + plateStep - sutureGroove * 0.052)
                 + striaeDisp;

    
    var diamondMod: f32 = 0.075 * cos(2.0 * ang) - 0.03 * cos(4.0 * ang);
    var rInner: f32 = mix(R * 0.26, R * 0.37, smoothstep(0.25, 1.0, yNorm)) * (1.0 + diamondMod);

    var rimHeight: f32 = H * (1.0 + 0.055 * cos(2.0 * ang + seed) + 0.028 * sin(6.0 * ang) - 0.035 * sutureGroove);

    var dOuter: f32 = r - rOuter;
    var dTop: f32 = q.y - rimHeight;
    var dBot: f32 = -q.y - H * 0.26;

    var dWall: f32 = smax(dOuter, dTop, 0.032 * R);
    dWall = max(dWall, dBot);

    var cavityFloor: f32 = H * 0.30 - q.y;
    var dCavity: f32 = smax(rInner - r, cavityFloor, 0.032 * R);
    var dShell: f32 = smax(dWall, dCavity, 0.020 * R);

    var microRough: f32 = (noise3(q * (26.0 / max(R, 0.08)) + seed * 13.0) - 0.5) * 0.007 * R;
    dShell += microRough;

    var dBest: f32 = dShell;
    var matBest: f32 = MAT_SHELL;
    var auxBest: f32 = clamp(sutureGroove * 0.65 + (1.0 - striae) * 0.25, 0.0, 1.0);

    
    
    
    if (r < R * 0.62 && q.y > H * 0.25 && q.y < H * 1.45) {
        var qo: vec3f = q;
        qo = vec3f(abs(qo.x), qo.y, qo.z);

        var hingeX: f32 = R * 0.32;
        var hingeY: f32 = H * 0.72;

        var qh: vec3f = qo - vec3f(hingeX, hingeY, 0.0);
        var openAngle: f32 = openAmt * 1.02; 
        qh = vec3f((rot2(-openAngle) * qh.xy).x, (rot2(-openAngle) * qh.xy).y, qh.z);
        var qv: vec3f = qh + vec3f(hingeX, hingeY, 0.0);

        var valveLenZ: f32 = R * 0.37;
        var valveHalfW: f32 = R * 0.33;
        var slitGap: f32 = mix(0.006 * R, 0.016 * R, openAmt);

        var zFrac: f32 = abs(qv.z) / max(valveLenZ, 1e-4);
        var maxW: f32 = valveHalfW * max(1.0 - zFrac * 0.94, 0.02);

        var archY: f32 = hingeY + 0.065 * H * (1.0 - clamp(qv.x / max(valveHalfW, 1e-4), 0.0, 1.0))
                             * (1.0 - 0.55 * zFrac * zFrac);
        var transSuture: f32 = exp(-pow((qv.z + 0.06 * R) / (0.028 * R), 2.0));
        var growthRidge: f32 = sin(qv.x * (55.0 / max(R, 0.08)) + abs(qv.z) * (25.0 / max(R, 0.08))) * 0.004 * R;

        var dx: f32 = max(slitGap - qv.x, qv.x - maxW);
        var dz: f32 = abs(qv.z) - valveLenZ;
        var dy: f32 = abs(qv.y - (archY - 0.014 * R * transSuture + growthRidge)) - (0.042 * H);

        var dValve: f32 = smax(max(dx, dz), dy, 0.015 * R);
        dValve = max(dValve, r - (rInner + 0.045 * R));

        if (dValve < dBest) {
            dBest = dValve;
            matBest = MAT_OPERCULUM;
            auxBest = clamp(transSuture * 0.7 + (1.0 - clamp((qv.x - slitGap) / (0.07 * R), 0.0, 1.0)) * 0.5, 0.0, 1.0);
        }
    }

    
    
    
    if (hasCirri && openAmt > 0.02 && r < R * 1.25 && q.y > H * 0.52 && q.y < H * (1.10 + 1.05 * openAmt)) {
        var sweepPhase: f32 = u.time * 1.8 + seed * 6.283;
        var sweep: f32 = sin(sweepPhase) * 0.12 * openAmt;
        var extend: f32 = smoothstep(0.02, 1.0, openAmt);

        var dCirri: f32 = 1e5;
        var cirriAux: f32 = 0.0;

        
        for (var i: i32 = 0; i < 5; i = i + 1) {
            var fi: f32 = f32(i) - 2.0; 
            var fanAng: f32 = fi * 0.34;
            var lenScale: f32 = (1.0 - 0.06 * abs(fi)) * extend;

            
            
            var archH: f32 = H * (0.28 + 0.72 * lenScale);
            var outRad: f32 = R * (0.38 + 0.54 * lenScale + sweep * 0.35);

            
            var dirXZ: vec2f = vec2f(sin(fanAng), cos(fanAng));

            
            var p0: vec3f = vec3f(fi * R * 0.032, H * 0.62, -R * 0.04);
            var p1: vec3f = vec3f(dirXZ.x * outRad * 0.24, H * 0.62 + archH * 0.56, dirXZ.y * outRad * 0.22);
            var p2: vec3f = vec3f(dirXZ.x * outRad * 0.60, H * 0.62 + archH * 0.96, dirXZ.y * outRad * 0.58);
            var p3: vec3f = vec3f(dirXZ.x * outRad * 0.92, H * 0.62 + archH * 0.90, dirXZ.y * outRad * 0.90);
            var p4: vec3f = vec3f(dirXZ.x * outRad * 1.12, H * 0.62 + archH * 0.64 - sweep * 0.10 * H, dirXZ.y * outRad * 1.12);

            var s0: vec2f = sdSegmentT(q, p0, p1);
            var s1: vec2f = sdSegmentT(q, p1, p2);
            var s2: vec2f = sdSegmentT(q, p2, p3);
            var s3: vec2f = sdSegmentT(q, p3, p4);

            var t0: f32 = s0.y * 0.25;
            var t1: f32 = 0.25 + s1.y * 0.25;
            var t2: f32 = 0.50 + s2.y * 0.25;
            var t3: f32 = 0.75 + s3.y * 0.25;

            
            var r0: f32 = mix(0.032, 0.024, s0.y) * R;
            var r1: f32 = mix(0.024, 0.018, s1.y) * R;
            var r2: f32 = mix(0.018, 0.012, s2.y) * R;
            var r3: f32 = mix(0.012, 0.005, s3.y) * R;

            var dc0: f32 = s0.x - r0;
            var dc1: f32 = s1.x - r1;
            var dc2: f32 = s2.x - r2;
            var dc3: f32 = s3.x - r3;

            
            var kJoin: f32 = 0.010 * R;
            var dc: f32 = smin(smin(dc0, dc1, kJoin), smin(dc2, dc3, kJoin), kJoin);

            
            var tHit: f32 = t0;
            var dMinRaw: f32 = dc0;
            if (dc1 < dMinRaw) { dMinRaw = dc1; tHit = t1; }
            if (dc2 < dMinRaw) { dMinRaw = dc2; tHit = t2; }
            if (dc3 < dMinRaw) { dMinRaw = dc3; tHit = t3; }

            
            var setaeWave: f32 = abs(sin(tHit * 64.0));
            var dFeathered: f32 = dc - 0.0065 * R * setaeWave * smoothstep(0.18, 0.85, tHit);

            if (dFeathered < dCirri) {
                dCirri = dFeathered;
                cirriAux = tHit;
            }
        }

        if (dCirri < dBest) {
            dBest = dCirri;
            matBest = MAT_CIRRI;
            auxBest = cirriAux;
        }
    }

    return vec3f(dBest * 0.85, matBest, auxBest);
}





fn mapHeroFull(p: vec3f) -> vec3f {
    var dRock: f32 = sdBasaltRock(p);
    var res: vec3f = vec3f(dRock, MAT_BASALT, 0.0);

    
    if (length(p - vec3f(0.0, 0.52, 0.06)) > 1.48) {
        return res;
    }

    var dColony: f32 = 1e5;
    var matColony: f32 = MAT_SHELL;
    var auxColony: f32 = 0.0;

    
    
    var b: vec3f;

    
    
    b = sdBarnacle(p, vec2f(-0.04,  0.08),  0.15, 0.245, 0.230, 1.13, true);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f( 0.27, -0.02), -0.58, 0.220, 0.210, 2.41, true);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f(-0.34,  0.02),  0.76, 0.215, 0.200, 3.77, true);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f( 0.22,  0.30), -0.22, 0.195, 0.185, 4.92, true);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f(-0.24,  0.32),  0.48, 0.185, 0.175, 5.63, true);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f(-0.02, -0.24),  1.35, 0.205, 0.195, 6.29, true);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f( 0.00,  0.48), -0.08, 0.175, 0.165, 7.18, true);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    
    b = sdBarnacle(p, vec2f( 0.14,  0.16),  0.74, 0.112, 0.108, 12.6, false);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f(-0.20,  0.17), -0.95, 0.108, 0.102, 13.8, false);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f(-0.02,  0.30),  0.38, 0.115, 0.110, 16.4, false);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    
    b = sdBarnacle(p, vec2f( 0.52,  0.12), -0.95, 0.190, 0.175, 8.44, true);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f(-0.56,  0.14),  1.05, 0.185, 0.170, 9.31, true);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f(-0.34, -0.26),  1.95, 0.175, 0.165, 10.5, false);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f( 0.32, -0.28), -1.70, 0.170, 0.160, 11.2, false);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f( 0.42,  0.36),  0.32, 0.150, 0.140, 14.9, false);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f(-0.44,  0.38), -0.42, 0.145, 0.135, 15.7, false);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f( 0.68, -0.08), -1.30, 0.145, 0.135, 17.3, false);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    b = sdBarnacle(p, vec2f(-0.72, -0.06),  1.45, 0.140, 0.130, 18.9, false);
    if (b.x < dColony) { dColony = b.x; matColony = b.y; auxColony = b.z; }

    
    var dUnion: f32 = smin(dRock, dColony, 0.011);
    var creviceProx: f32 = clamp(1.0 - abs(dRock - dColony) * 14.0, 0.0, 1.0);

    if (dColony < dRock + 0.002) {
        res = vec3f(dUnion, matColony, select(auxColony, mix(auxColony, 1.0, creviceProx * 0.62), (matColony == MAT_SHELL)));
    } else {
        res = vec3f(dUnion, MAT_BASALT, creviceProx);
    }

    return res;
}

fn mapHero(p: vec3f) -> f32 {
    return mapHeroFull(p).x;
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}




fn calcNormal(p: vec3f) -> vec3f {
    const h: f32 = 0.0008;
    const k: vec2f = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * h) +
        k.yyx * mapHero(p + k.yyx * h) +
        k.yxy * mapHero(p + k.yxy * h) +
        k.xxx * mapHero(p + k.xxx * h)
    );
}




fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res: f32 = 1.0;
    var t: f32 = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        var h: f32 = mapHero(ro + rd * t);
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (res < 0.005 || t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}




fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
    for (var i: i32 = 1; i <= 5; i = i + 1) {
        var h: f32 = 0.014 + 0.045 * f32(i * i) / 25.0;
        var d: f32 = mapScene(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.35 * occ, 0.16, 1.0);
}




fn evalStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    var y: f32 = clamp(rd.y, -1.0, 1.0);

    var lowCol: vec3f = vec3f(0.09, 0.10, 0.115);
    var midCol: vec3f = vec3f(0.19, 0.21, 0.235);
    var highCol: vec3f = vec3f(0.32, 0.34, 0.37);

    if (lightMode == 1) {
        lowCol  = vec3f(0.10);
        midCol  = vec3f(0.21);
        highCol = vec3f(0.34);
    } else if (lightMode == 2) {
        lowCol  = vec3f(0.07, 0.08, 0.095);
        midCol  = vec3f(0.14, 0.155, 0.175);
        highCol = vec3f(0.22, 0.24, 0.27);
    } else if (lightMode == 3) {
        lowCol  = vec3f(0.06, 0.075, 0.09);
        midCol  = vec3f(0.14, 0.16, 0.19);
        highCol = vec3f(0.24, 0.27, 0.31);
    }

    var env: vec3f = mix(lowCol, midCol, smoothstep(-0.25, 0.18, y));
    env = mix(env, highCol, smoothstep(0.15, 0.85, y));

    var overheadDir: vec3f = normalize(vec3f(-0.15, 0.94, 0.28));
    var overheadBox: f32 = smoothstep(0.76, 0.94, dot(rd, overheadDir));

    var keyDir: vec3f = select(select(normalize(vec3f(-0.58, 0.66,  0.48)), normalize(vec3f( 0.18, 0.42, -0.88)), (lightMode == 3)), normalize(vec3f(-0.92, 0.24, 0.30)), (lightMode == 2));
    var keyBox: f32 = smoothstep(0.84, 0.97, dot(rd, keyDir));

    var fillDir: vec3f = normalize(vec3f(0.78, 0.42, 0.46));
    var fillBox: f32 = smoothstep(0.80, 0.96, dot(rd, fillDir));

    var rimDir: vec3f = normalize(vec3f(-0.35, 0.45, -0.82));
    var rimBox: f32 = smoothstep(0.86, 0.97, dot(rd, rimDir));

    var keyTint: vec3f = select(vec3f(1.04, 0.99, 0.93), vec3f(1.0), (lightMode == 1));
    var fillTint: vec3f = select(vec3f(0.82, 0.92, 1.05), vec3f(0.85), (lightMode == 1));
    var rimTint: vec3f = select(vec3f(0.95, 0.98, 1.04), vec3f(0.95), (lightMode == 1));

    env += overheadBox * 0.48 * mix(vec3f(1.0), vec3f(0.98, 0.99, 1.02), f32(lightMode != 1));
    env += keyBox  * (select(1.15, 1.45, (lightMode == 3))) * keyTint;
    env += fillBox * 0.42 * fillTint;
    env += rimBox  * (select(0.65, 1.10, (lightMode == 3))) * rimTint;

    
    var negFlagL: vec3f = normalize(vec3f(-0.92, 0.12, -0.36));
    var negFlagR: vec3f = normalize(vec3f( 0.88, 0.08, -0.46));
    var flagMask: f32 = smoothstep(0.74, 0.92, dot(rd, negFlagL))
                   + smoothstep(0.76, 0.93, dot(rd, negFlagR));
    env *= (1.0 - 0.58 * clamp(flagMask, 0.0, 1.0));

    return env;
}




fn D_GGX(NoH: f32, rough: f32) -> f32 {
    var a: f32 = rough * rough;
    var a2: f32 = a * a;
    var d: f32 = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_SchlickGGX(NoV: f32, NoL: f32, rough: f32) -> f32 {
    var r: f32 = rough + 1.0;
    var k: f32 = (r * r) * 0.125;
    var gv: f32 = NoV / (NoV * (1.0 - k) + k);
    var gl: f32 = NoL / (NoL * (1.0 - k) + k);
    return gv * gl;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (1.0 - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

fn shadeDirectLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, F0: vec3f, sssAmt: f32, sssTint: vec3f, clearcoat: f32, ccRough: f32) -> vec3f {
    var H: vec3f = normalize(V + L);
    var NoL: f32 = max(dot(N, L), 0.0);
    var NoV: f32 = max(dot(N, V), 1e-4);
    var NoH: f32 = max(dot(N, H), 0.0);
    var VoH: f32 = max(dot(V, H), 0.0);

    var D: f32 = D_GGX(NoH, rough);
    var G: f32 = G_SchlickGGX(NoV, NoL, rough);
    var F: vec3f = F_Schlick(VoH, F0);

    var spec: vec3f = (D * G * F) / max(4.0 * NoV * NoL, 1e-4);
    var kD: vec3f = (1.0 - F);
    var diff: vec3f = kD * albedo / PI;

    var outCol: vec3f = (diff + spec) * NoL * lightCol;

    if (clearcoat > 0.001) {
        var Dc: f32 = D_GGX(NoH, ccRough);
        var Gc: f32 = G_SchlickGGX(NoV, NoL, ccRough);
        var Fc: f32 = 0.04 + 0.96 * pow(clamp(1.0 - VoH, 0.0, 1.0), 5.0);
        var ccSpec: f32 = (Dc * Gc * Fc) / max(4.0 * NoV * NoL, 1e-4);
        outCol += vec3f(ccSpec) * clearcoat * NoL * lightCol;
    }

    if (sssAmt > 0.001) {
        var wrap: f32 = clamp((dot(N, L) + 0.55) / 1.55, 0.0, 1.0);
        var back: f32 = pow(clamp(dot(V, -L) * 0.5 + 0.5, 0.0, 1.0), 2.5);
        outCol += sssTint * sssAmt * (wrap * 0.45 + back * 0.75) * lightCol;
    }

    return outCol;
}




fn acesToneMap(x: vec3f) -> vec3f {
    const a: f32 = 2.51;
    const b: f32 = 0.03;
    const c: f32 = 2.43;
    const d: f32 = 0.59;
    const e: f32 = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}




@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let frag_xy = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv: vec2f = (frag_xy - 0.5 * u.res) / min(u.res.x, u.res.y);

    
    
    
    var ro: vec3f; var ta: vec3f;
    var focal: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(-0.08, 1.24, 1.08);
        ta = vec3f(-0.02, 0.72, 0.10);
        focal = 2.55;
    } else {
        ro = vec3f(0.32, 1.66, 3.32);
        ta = vec3f(0.00, 0.34, 0.02);
        focal = 1.85;
    }

    var cw: vec3f = normalize(ta - ro);
    var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    var cv: vec3f = cross(cu, cw);
    var rd: vec3f = normalize(cu * uv.x + cv * uv.y + cw * focal);

    
    var t: f32 = 0.0;
    var tMax: f32 = 16.0;
    var hit: bool = false;

    for (var i: i32 = 0; i < 140; i = i + 1) {
        var p: vec3f = ro + rd * t;
        var d: f32 = mapScene(p);
        if (d < 0.00055 * (1.0 + t * 0.25)) {
            hit = true;
            break;
        }
        t += d;
        if (t > tMax) { break; }
    }

    var col: vec3f = evalStudioEnv(rd, u.light_mode) * 0.72;

    if (hit) {
        var p: vec3f = ro + rd * t;
        var heroInfo: vec3f = mapHeroFull(p);
        var dHero: f32 = heroInfo.x;

        
        var isBench: bool = (p.y <= dHero + 0.001);

        var N: vec3f = select(calcNormal(p), vec3f(0.0, 1.0, 0.0), isBench);
        var V: vec3f = -rd;
        var matId: f32 = select(heroInfo.y, MAT_BENCH, isBench);
        var aux: f32 = select(heroInfo.z, 0.0, isBench);

        var albedo: vec3f = vec3f(0.5);
        var rough: f32 = 0.55;
        var F0: vec3f = vec3f(0.04);
        var clearcoat: f32 = 0.0;
        var ccRough: f32 = 0.12;
        var sssAmt: f32 = 0.0;
        var sssTint: vec3f = vec3f(0.0);

        if (matId == MAT_BENCH) {
            
            var grain: f32 = fbm2(p * 14.0);
            var radFade: f32 = smoothstep(5.0, 0.6, length(p.xz));
            var benchBase: vec3f = mix(vec3f(0.17, 0.18, 0.195), vec3f(0.26, 0.27, 0.285), radFade);
            albedo = benchBase * (0.94 + 0.12 * grain);
            rough = 0.60 + 0.08 * grain;
            F0 = vec3f(0.032);
        } else if (matId == MAT_BASALT) {
            
            var f1: f32 = fbm3(p * 5.2);
            var f2: f32 = noise3(p * 28.0);
            var mineral: f32 = smoothstep(0.72, 0.90, f2);

            var basaltDry: vec3f = vec3f(0.052, 0.058, 0.068);
            var basaltWet: vec3f = vec3f(0.020, 0.024, 0.030);
            var algaeDark: vec3f = vec3f(0.030, 0.052, 0.026); 

            var wetness: f32 = clamp(0.62 + 0.30 * f1 - 0.25 * p.y + 0.25 * aux, 0.35, 0.98);
            var baseRock: vec3f = mix(basaltDry, basaltWet, wetness);
            baseRock += vec3f(0.035, 0.038, 0.042) * mineral;

            var algaeMask: f32 = clamp(aux * 0.85 + smoothstep(0.26, 0.04, p.y) * f1 * 0.42, 0.0, 0.85);
            albedo = mix(baseRock, algaeDark, algaeMask);

            rough = mix(0.48, 0.22, wetness) + 0.06 * (1.0 - f2);
            F0 = vec3f(0.048);
            clearcoat = wetness * 0.85;
            ccRough = mix(0.18, 0.07, wetness);
        } else if (matId == MAT_SHELL) {
            
            var grain: f32 = fbm3(p * 18.0);
            var micro: f32 = noise3(p * 48.0);

            var ivoryChalk: vec3f = vec3f(0.76, 0.74, 0.69);
            var grayChalk: vec3f = vec3f(0.54, 0.53, 0.50);
            var sutureCol: vec3f = vec3f(0.26, 0.27, 0.25);
            var baseAlgae: vec3f = vec3f(0.13, 0.18, 0.10);

            albedo = mix(grayChalk, ivoryChalk, clamp(0.45 + 0.45 * grain + 0.15 * N.y, 0.0, 1.0));
            albedo = mix(albedo, sutureCol, clamp(aux * 0.64, 0.0, 0.72));
            var algaeStain: f32 = smoothstep(0.66, 0.98, aux) * (0.45 + 0.55 * grain);
            albedo = mix(albedo, baseAlgae, algaeStain * 0.68);

            rough = 0.76 + 0.14 * micro - 0.08 * clamp(N.y, 0.0, 1.0);
            F0 = vec3f(0.035);
            clearcoat = 0.16 * smoothstep(0.35, 0.85, grain);
            ccRough = 0.24;
            sssAmt = 0.08;
            sssTint = vec3f(0.78, 0.74, 0.64);
        } else if (matId == MAT_OPERCULUM) {
            
            var grain: f32 = fbm2(p * 32.0);
            var valveCol: vec3f = mix(vec3f(0.56, 0.53, 0.47), vec3f(0.70, 0.67, 0.60), grain);
            var seamCol: vec3f = vec3f(0.16, 0.15, 0.13);
            albedo = mix(valveCol, seamCol, clamp(aux * 0.75, 0.0, 0.85));
            rough = 0.62 + 0.12 * grain;
            F0 = vec3f(0.04);
            clearcoat = 0.28;
            ccRough = 0.18;
            sssAmt = 0.10;
            sssTint = vec3f(0.72, 0.66, 0.55);
        } else {
            
            var segBand: f32 = smoothstep(0.25, 0.85, sin(aux * 44.0) * 0.5 + 0.5);
            var chitinLight: vec3f = vec3f(0.84, 0.74, 0.58);
            var chitinSepia: vec3f = vec3f(0.32, 0.22, 0.14);
            albedo = mix(chitinSepia, chitinLight, 0.35 + 0.65 * segBand);
            albedo = mix(albedo, vec3f(0.90, 0.84, 0.72), smoothstep(0.65, 1.0, aux) * 0.55);
            rough = 0.42;
            F0 = vec3f(0.045);
            clearcoat = 0.38;
            ccRough = 0.14;
            sssAmt = 0.72;
            sssTint = vec3f(0.95, 0.78, 0.52);
        }

        
        var keyDir: vec3f; var fillDir: vec3f; var rimDir: vec3f;
        var keyCol: vec3f; var fillCol: vec3f; var rimCol: vec3f;
        var shadowK: f32 = 10.0;

        if (u.light_mode == 1) {
            keyDir  = normalize(vec3f(-0.56, 0.68,  0.48));
            fillDir = normalize(vec3f( 0.76, 0.44,  0.48));
            rimDir  = normalize(vec3f(-0.28, 0.50, -0.82));
            keyCol  = vec3f(2.45);
            fillCol = vec3f(0.88);
            rimCol  = vec3f(1.15);
            shadowK = 10.0;
        } else if (u.light_mode == 2) {
            keyDir  = normalize(vec3f(-0.92, 0.25,  0.30));
            fillDir = normalize(vec3f( 0.68, 0.58,  0.45));
            rimDir  = normalize(vec3f( 0.30, 0.38, -0.87));
            keyCol  = vec3f(2.85, 2.66, 2.38);
            fillCol = vec3f(0.62, 0.70, 0.82);
            rimCol  = vec3f(0.95, 1.02, 1.12);
            shadowK = 14.0;
        } else if (u.light_mode == 3) {
            keyDir  = normalize(vec3f( 0.16, 0.44, -0.88));
            fillDir = normalize(vec3f(-0.42, 0.58,  0.70));
            rimDir  = normalize(vec3f(-0.68, 0.42, -0.60));
            keyCol  = vec3f(3.15, 3.05, 2.88);
            fillCol = vec3f(0.92, 0.98, 1.08);
            rimCol  = vec3f(1.65, 1.72, 1.85);
            shadowK = 11.0;
        } else {
            keyDir  = normalize(vec3f(-0.56, 0.68,  0.48));
            fillDir = normalize(vec3f( 0.76, 0.44,  0.48));
            rimDir  = normalize(vec3f(-0.28, 0.50, -0.82));
            keyCol  = vec3f(2.55, 2.45, 2.30);
            fillCol = vec3f(0.76, 0.86, 1.00);
            rimCol  = vec3f(1.18, 1.24, 1.32);
            shadowK = 10.0;
        }

        
        var shOrigin: vec3f = p + N * 0.014;
        var shKey: f32 = calcSoftShadow(shOrigin, keyDir, 5.5, shadowK);
        var shRim: f32 = calcSoftShadow(shOrigin, rimDir, 4.5, 8.0);
        var ao: f32 = calcAO(p, N);

        var direct: vec3f = vec3f(0.0);
        direct += shadeDirectLight(N, V, keyDir,  keyCol  * shKey, albedo, rough, F0, sssAmt, sssTint, clearcoat, ccRough);
        direct += shadeDirectLight(N, V, fillDir, fillCol * (0.45 + 0.55 * ao), albedo, rough, F0, sssAmt * 0.5, sssTint, clearcoat, ccRough);
        direct += shadeDirectLight(N, V, rimDir,  rimCol  * (0.25 + 0.75 * shRim), albedo, rough, F0, sssAmt, sssTint, clearcoat, ccRough);

        var R: vec3f = reflect(-V, N);
        var NoV: f32 = max(dot(N, V), 1e-4);
        var Fenv: vec3f = F_Schlick(NoV, F0);

        var envDiff: vec3f = evalStudioEnv(N, u.light_mode);
        var envSpec: vec3f = evalStudioEnv(mix(R, N, rough * rough * 0.75), u.light_mode);
        var envCC: vec3f = evalStudioEnv(mix(R, N, ccRough * ccRough * 0.5), u.light_mode);

        var iblDiff: vec3f = (1.0 - Fenv) * albedo * envDiff * 0.95;
        var iblSpec: vec3f = Fenv * envSpec * (1.0 - rough * 0.65) * 0.88;
        var iblCC: vec3f = vec3f(0.04 + 0.96 * pow(1.0 - NoV, 5.0)) * envCC * clearcoat * 0.82;

        var bounceCol: vec3f = select(vec3f(0.16, 0.17, 0.185), vec3f(0.18), (u.light_mode == 1));
        var bounceMask: f32 = clamp(-N.y * 0.5 + 0.5, 0.0, 1.0) * smoothstep(0.85, 0.0, p.y);
        var bounce: vec3f = albedo * bounceCol * bounceMask * 0.60;

        col = direct + (iblDiff + iblSpec + iblCC + bounce) * ao;

        if (isBench) {
            var fog: f32 = smoothstep(3.8, 12.5, t);
            var bgCol: vec3f = evalStudioEnv(rd, u.light_mode) * 0.72;
            col = mix(col, bgCol, fog);
        }
    }

    var vig: f32 = 1.0 - 0.14 * dot(uv, uv);
    col *= clamp(vig, 0.82, 1.0);

    col *= 1.05;
    col = acesToneMap(col);

    if (u.light_mode == 1) {
        var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
