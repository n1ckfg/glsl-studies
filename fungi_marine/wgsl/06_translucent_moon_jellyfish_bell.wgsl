// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fungi_marine/lib/06_translucent_moon_jellyfish_bell.glsl to WGSL for tools/wgsl.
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





fn rot2(a: f32) -> mat2x2f {
    var c: f32 = cos(a);
    var s: f32 = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn hash12(p: vec2f) -> f32 {
    var p3: vec3f = fract(vec3f(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = p3_in;
    p3 = fract(p3 * 0.1031);
    p3 += dot(p3, p3.zyx + 31.32);
    return fract((p3.x + p3.y) * p3.z);
}

fn noise3(x: vec3f) -> f32 {
    var i: vec3f = floor(x);
    var f: vec3f = fract(x);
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

fn smin(a: f32, b: f32, k: f32) -> f32 {
    var h: f32 = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}






fn pulseStroke(phase: f32) -> f32 {
    return 0.5 + 0.5 * sin(phase - 0.38 * sin(phase));
}

fn bellContract(h: f32) -> f32 {
    var p: f32 = u.time * 1.48 - h * 0.85;
    var s: f32 = pulseStroke(p);
    return clamp(0.12 + 0.28 * s + 0.48 * clamp(u.open, 0.0, 1.0), 0.0, 1.0);
}


fn toJelly(p: vec3f) -> vec3f {
    var bob: f32 = 0.055 * sin(u.time * 1.48 - 0.55);
    var sway: f32 = 0.035 * sin(u.time * 0.62);
    var q: vec3f = p - vec3f(sway, 0.24 + bob, 0.0);
    
    q = vec3f((rot2(0.22 + 0.035 * sin(u.time * 0.45)) * q.xy).x, (rot2(0.22 + 0.035 * sin(u.time * 0.45)) * q.xy).y, q.z);
    q = vec3f(q.x, (rot2(-0.46 + 0.025 * cos(u.time * 0.52)) * q.yz).x, (rot2(-0.46 + 0.025 * cos(u.time * 0.52)) * q.yz).y);
    q = vec3f((rot2(0.18 + 0.05 * sin(u.time * 0.28)) * q.xz).x, q.y, (rot2(0.18 + 0.05 * sin(u.time * 0.28)) * q.xz).y);
    return q;
}






fn sdBellShell(q: vec3f) -> f32 {
    var cApex: f32 = bellContract(0.0);
    var cMarg: f32 = bellContract(1.0);
    var yApex: f32 = mix(0.55, 0.67, cApex);
    var yMargin: f32 = mix(-0.07, -0.14, cMarg);
    var h: f32 = clamp((yApex - q.y) / max(yApex - yMargin, 0.2), 0.0, 1.0);
    var cH: f32 = bellContract(h);

    var r: f32 = length(q.xz);
    var ang: f32 = atan2(q.z, q.x);

    
    var margMask: f32 = smoothstep(0.32, 1.0, h);
    var scallopR: f32 = (0.024 * cos(ang * 8.0) + 0.009 * cos(ang * 16.0)) * margMask;
    var scallopY: f32 = (0.020 * cos(ang * 8.0) + 0.007 * cos(ang * 16.0));
    var marginY: f32 = yMargin + scallopY;

    
    var rib: f32 = 0.0032 * cos(ang * 16.0) * smoothstep(0.14, 0.78, h) * smoothstep(1.0, 0.82, h);

    
    var curl: f32 = smoothstep(0.20, 0.0, q.y - marginY) * (0.035 + 0.115 * cMarg);
    var p2: vec2f = vec2f(r + curl, q.y - marginY);

    var rx: f32 = mix(1.02, 0.78, cH) + scallopR + rib;
    var ry: f32 = max(yApex - marginY, 0.35);

    
    var invR: vec2f = 1.0 / vec2f(max(rx, 0.2), max(ry, 0.2));
    var k0: f32 = length(p2 * invR);
    var k1: f32 = length(p2 * invR * invR);
    var dEllip: f32 = k0 * (k0 - 1.0) / max(k1, 1e-4);

    
    var wallTh: f32 = mix(0.036, 0.014, smoothstep(0.0, 1.0, h));
    var dShell: f32 = abs(dEllip) - wallTh;

    
    var dBell: f32 = smax(dShell, -p2.y, 0.024);
    return dBell;
}


fn sdGonads(q: vec3f) -> f32 {
    var cMid: f32 = bellContract(0.35);
    var yApex: f32 = mix(0.55, 0.67, bellContract(0.0));
    var yG: f32 = yApex - mix(0.24, 0.28, cMid);
    var rG: f32 = mix(0.31, 0.255, cMid);

    
    var p: vec2f = abs(q.xz);
    var gp: vec2f = vec2f(p.x + p.y, p.y - p.x) * 0.70710678;

    var g: vec3f = vec3f(gp.x - rG, q.y - yG, gp.y);
    
    g = vec3f((rot2(0.30) * g.xy).x, (rot2(0.30) * g.xy).y, g.z);

    
    var rRing: f32 = mix(0.145, 0.125, cMid);
    var hp: vec2f = vec2f(abs(g.z), g.x);
    
    const sc: vec2f = vec2f(0.71147, -0.70271);
    var k: f32 = select(length(hp), dot(hp, sc), (sc.y * hp.x > sc.x * hp.y));
    var dArc: f32 = sqrt(max(dot(hp, hp) + rRing * rRing - 2.0 * rRing * k, 0.0));

    var ga: f32 = atan2(g.z, g.x);
    
    var bead: f32 = 0.0055 * sin(ga * 13.0) + 0.0028 * sin(ga * 27.0 + g.y * 38.0);
    var tubeR: f32 = 0.032 + 0.006 * cos(ga * 2.0) + bead;

    var d: f32 = length(vec2f(dArc, g.y * 1.18)) - tubeR;
    return d;
}


fn sdOralArms(q: vec3f) -> f32 {
    var cMarg: f32 = bellContract(1.0);
    var yMargin: f32 = mix(-0.07, -0.14, cMarg);
    var yTop: f32 = yMargin + 0.22;
    var armLen: f32 = 1.48;
    var s: f32 = clamp((yTop - q.y) / armLen, 0.0, 1.0);

    
    var driftPhase: f32 = u.time * 1.48 - s * 3.8;
    var w: vec3f = q;
    w = vec3f(w.x - (0.08 * sin(driftPhase) + 0.04 * sin(u.time * 0.75 - s * 2.1)) * s * s, w.y, w.z);
    w = vec3f(w.x, w.y, w.z - (0.06 * cos(driftPhase * 0.85) + 0.03 * cos(u.time * 0.62 - s * 1.9)) * s * s);

    
    var manY: f32 = clamp(w.y - (yMargin + 0.05), -0.18, 0.22);
    var manR: f32 = mix(0.055, 0.13, smoothstep(-0.14, 0.16, manY)) * mix(1.0, 0.85, cMarg);
    var dMan: f32 = length(vec2f(length(w.xz) - manR * 0.22, w.y - (yMargin + 0.12))) - manR;

    
    var pxz: vec2f = w.xz;
    if (abs(pxz.y) > abs(pxz.x)) {
        pxz = pxz.yx;
    }
    pxz = vec2f(abs(pxz.x), pxz.y);

    
    var pulseSway: f32 = 0.045 * sin(u.time * 1.48 - s * 5.2) * smoothstep(0.0, 0.35, s);
    var spineR: f32 = 0.045 + 0.19 * sin(pow(s, 0.78) * 2.55) * (1.0 - 0.38 * s) + pulseSway;
    spineR *= mix(1.0, 0.86, cMarg * (1.0 - s * 0.6));

    
    var ribbonW: f32 = (0.032 + 0.135 * sin(pow(s, 0.62) * PI)) * (1.0 - 0.18 * s);
    var uu: f32 = clamp((pxz.x - spineR) / max(ribbonW, 0.015), -1.0, 1.0);
    var edgeMask: f32 = 0.22 + 0.78 * uu * uu;

    
    var ruf1: f32 = 0.044 * sin(s * 30.0 - u.time * 1.85 + pxz.x * 7.0);
    var ruf2: f32 = 0.018 * sin(s * 62.0 - u.time * 2.35 - pxz.x * 13.0);
    var ruffle: f32 = (ruf1 + ruf2) * edgeMask * smoothstep(0.0, 0.12, s) * smoothstep(1.0, 0.88, s);

    var dx: f32 = max(abs(pxz.x - spineR) - ribbonW, 0.0);
    var dz: f32 = abs(pxz.y - ruffle);
    var thick: f32 = mix(0.014, 0.0055, abs(uu)) * (1.0 - 0.45 * s);
    var dArm: f32 = length(vec2f(dx, dz)) - thick;

    
    var dCap: f32 = max(w.y - yTop, (yTop - armLen) - w.y);
    dArm = max(dArm, dCap);

    return smin(dArm, dMan, 0.06);
}





fn calcBellNormal(p: vec3f) -> vec3f {
    const h: f32 = 0.0016;
    const k: vec2f = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * sdBellShell(toJelly(p + k.xyy * h)) +
        k.yyx * sdBellShell(toJelly(p + k.yyx * h)) +
        k.yxy * sdBellShell(toJelly(p + k.yxy * h)) +
        k.xxx * sdBellShell(toJelly(p + k.xxx * h))
    );
}

fn calcGonadNormal(p: vec3f) -> vec3f {
    const h: f32 = 0.0014;
    const k: vec2f = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * sdGonads(toJelly(p + k.xyy * h)) +
        k.yyx * sdGonads(toJelly(p + k.yyx * h)) +
        k.yxy * sdGonads(toJelly(p + k.yxy * h)) +
        k.xxx * sdGonads(toJelly(p + k.xxx * h))
    );
}

fn calcArmNormal(p: vec3f) -> vec3f {
    const h: f32 = 0.0018;
    const k: vec2f = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * sdOralArms(toJelly(p + k.xyy * h)) +
        k.yyx * sdOralArms(toJelly(p + k.yyx * h)) +
        k.yxy * sdOralArms(toJelly(p + k.yxy * h)) +
        k.xxx * sdOralArms(toJelly(p + k.xxx * h))
    );
}





fn radialCanalPattern(q: vec3f) -> f32 {
    var cApex: f32 = bellContract(0.0);
    var cMarg: f32 = bellContract(1.0);
    var yApex: f32 = mix(0.55, 0.67, cApex);
    var yMargin: f32 = mix(-0.07, -0.14, cMarg);
    var h: f32 = clamp((yApex - q.y) / max(yApex - yMargin, 0.2), 0.0, 1.0);

    var r: f32 = length(q.xz);
    var ang: f32 = atan2(q.z, q.x);

    
    var c1: f32 = pow(abs(cos(ang * 8.0)), 26.0) * smoothstep(0.12, 0.28, r);
    
    var c2: f32 = pow(abs(cos(ang * 16.0 + 0.22 * sin(r * 13.0))), 32.0) * smoothstep(0.36, 0.56, r);
    
    var c3: f32 = pow(abs(cos(ang * 32.0 + 0.14 * sin(r * 21.0))), 38.0) * smoothstep(0.60, 0.80, r);
    
    var ring: f32 = exp(-pow((h - 0.93) / 0.036, 2.0));
    
    var striae: f32 = 0.16 * pow(0.5 + 0.5 * sin(h * 46.0), 4.0) * smoothstep(0.2, 0.9, h);

    return clamp(c1 * 0.72 + c2 * 0.52 + c3 * 0.38 + ring * 0.82 + striae, 0.0, 1.0);
}





fn intersectSphere(ro: vec3f, rd: vec3f, center: vec3f, rad: f32) -> vec2f {
    var oc: vec3f = ro - center;
    var b: f32 = dot(oc, rd);
    var c: f32 = dot(oc, oc) - rad * rad;
    var disc: f32 = b * b - c;
    if (disc < 0.0) { return vec2f(-1.0); }
    var s: f32 = sqrt(disc);
    return vec2f(-b - s, -b + s);
}

fn marchBellFront(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32) -> f32 {
    var t: f32 = tMin;
    for (var i: i32 = 0; i < 68; i = i + 1) {
        var d: f32 = sdBellShell(toJelly(ro + rd * t));
        if (d < 0.0012) { return t; }
        t += d * 0.82;
        if (t > tMax) { break; }
    }
    return -1.0;
}


fn marchBellBack(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32) -> f32 {
    var t: f32 = tMax;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        var d: f32 = sdBellShell(toJelly(ro + rd * t));
        if (d < 0.0014) { return t; }
        t -= d * 0.82;
        if (t < tMin) { break; }
    }
    return -1.0;
}

fn marchGonads(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32) -> f32 {
    var t: f32 = tMin;
    for (var i: i32 = 0; i < 58; i = i + 1) {
        var d: f32 = sdGonads(toJelly(ro + rd * t));
        if (d < 0.0012) { return t; }
        t += d * 0.85;
        if (t > tMax) { break; }
    }
    return -1.0;
}

fn marchOralArms(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32) -> f32 {
    var t: f32 = tMin;
    for (var i: i32 = 0; i < 76; i = i + 1) {
        var d: f32 = sdOralArms(toJelly(ro + rd * t));
        if (d < 0.0015) { return t; }
        t += d * 0.56;
        if (t > tMax) { break; }
    }
    return -1.0;
}





struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    bioScale: f32,
    monoMode: f32,
};

fn getLightRig() -> LightRig {
    var L: LightRig;
    L.monoMode = 0.0;
    L.bioScale = 1.0;

    if (u.light_mode == 1) {
        
        L.keyDir = normalize(vec3f(0.45, 0.78, 0.44));
        L.keyCol = vec3f(1.18);
        L.fillDir = normalize(vec3f(-0.68, 0.25, 0.68));
        L.fillCol = vec3f(0.46);
        L.rimDir = normalize(vec3f(-0.22, 0.52, -0.82));
        L.rimCol = vec3f(0.74);
        L.bioScale = 0.0;
        L.monoMode = 1.0;
    } else if (u.light_mode == 2) {
        
        L.keyDir = normalize(vec3f(0.94, 0.18, 0.28));
        L.keyCol = vec3f(1.38, 1.48, 1.62);
        L.fillDir = normalize(vec3f(-0.75, -0.15, 0.64));
        L.fillCol = vec3f(0.16, 0.26, 0.42);
        L.rimDir = normalize(vec3f(-0.55, 0.48, -0.68));
        L.rimCol = vec3f(0.55, 0.85, 1.15);
        L.bioScale = 0.85;
    } else if (u.light_mode == 3) {
        
        L.keyDir = normalize(vec3f(-0.18, 0.48, -0.86));
        L.keyCol = vec3f(1.55, 1.88, 2.15);
        L.fillDir = normalize(vec3f(0.35, 0.65, 0.67));
        L.fillCol = vec3f(0.24, 0.36, 0.52);
        L.rimDir = normalize(vec3f(0.12, 0.32, -0.94));
        L.rimCol = vec3f(0.95, 1.35, 1.65);
        L.bioScale = 1.15;
    } else {
        
        L.keyDir = normalize(vec3f(0.36, 0.82, 0.44));
        L.keyCol = vec3f(0.88, 1.16, 1.38);
        L.fillDir = normalize(vec3f(-0.68, 0.18, 0.71));
        L.fillCol = vec3f(0.26, 0.42, 0.64);
        L.rimDir = normalize(vec3f(-0.28, 0.55, -0.79));
        L.rimCol = vec3f(0.62, 0.94, 1.24);
        L.bioScale = 1.0;
    }
    return L;
}

fn toMono(c: vec3f) -> vec3f {
    return vec3f(dot(c, vec3f(0.2126, 0.7152, 0.0722)));
}





fn shadeBell(p: vec3f, rd: vec3f, n: vec3f, isBack: bool, L: LightRig) -> vec4f {
    var q: vec3f = toJelly(p);
    var V: vec3f = -rd;
    var N: vec3f = select(n, -n, dot(n, V) < 0.0);

    var ndv: f32 = clamp(dot(N, V), 0.0, 1.0);
    var fres: f32 = pow(1.0 - ndv, 2.75);
    var fresSharp: f32 = pow(1.0 - ndv, 5.2);

    var cApex: f32 = bellContract(0.0);
    var cMarg: f32 = bellContract(1.0);
    var yApex: f32 = mix(0.55, 0.67, cApex);
    var yMargin: f32 = mix(-0.07, -0.14, cMarg);
    var h: f32 = clamp((yApex - q.y) / max(yApex - yMargin, 0.2), 0.0, 1.0);

    var canals: f32 = radialCanalPattern(q);
    var marginBand: f32 = smoothstep(0.76, 0.98, h);

    
    var diffKey: f32 = max(dot(N, L.keyDir), 0.0);
    var wrapKey: f32 = max(dot(N, L.keyDir) * 0.55 + 0.45, 0.0);
    var diffFill: f32 = max(dot(N, L.fillDir) * 0.5 + 0.5, 0.0);
    var backTrans: f32 = pow(clamp(dot(-L.keyDir, V), 0.0, 1.0), 3.0) * (0.35 + 0.65 * fres);

    var H: vec3f = normalize(L.keyDir + V);
    var spec: f32 = pow(max(dot(N, H), 0.0), select(64.0, 28.0, isBack));
    var H2: vec3f = normalize(L.rimDir + V);
    var specRim: f32 = pow(max(dot(N, H2), 0.0), 36.0);

    
    var bodyCol: vec3f = mix(vec3f(0.34, 0.62, 0.86), vec3f(0.64, 0.56, 0.92), marginBand * 0.68);
    var canalCol: vec3f = vec3f(0.66, 0.86, 1.0);
    var rimGlowCol: vec3f = mix(vec3f(0.42, 0.82, 1.0), vec3f(0.76, 0.58, 0.98), 0.42);

    
    var openBoost: f32 = clamp(u.open, 0.0, 1.0);
    var bioMask: f32 = (fres * 0.72 + marginBand * 0.55 + canals * 0.32) * L.bioScale;
    var bioCol: vec3f = vec3f(0.16, 0.88, 1.0) * (0.28 + 0.95 * openBoost) * bioMask;

    
    var col: vec3f = bodyCol * (L.keyCol * wrapKey * 0.34 + L.fillCol * diffFill * 0.28);
    col += canalCol * canals * (0.18 + 0.34 * diffKey + 0.22 * openBoost * L.bioScale);
    col += rimGlowCol * fres * (L.rimCol * 0.55 + 0.34);
    col += L.keyCol * spec * (select(0.78, 0.22, isBack));
    col += L.rimCol * specRim * 0.36;
    col += vec3f(0.55, 0.84, 1.0) * backTrans * (select(0.16, 0.85, u.light_mode == 3));
    col += bioCol;

    
    var alpha: f32 = mix(0.11, 0.86, fres) + canals * 0.14 + marginBand * 0.12 + fresSharp * 0.18;
    if (isBack) {
        alpha *= 0.68;
        col *= 0.78;
    }

    if (L.monoMode > 0.5) {
        
        var gBase: f32 = 0.22 + 0.52 * wrapKey + 0.22 * diffFill;
        var gLum: f32 = gBase * (0.36 + 0.42 * fres) + canals * (0.24 + 0.25 * diffKey) + spec * (select(0.65, 0.18, isBack)) + fres * 0.35;
        col = vec3f(gLum);
        alpha = clamp(mix(0.24, 0.88, fres) + canals * 0.18 + marginBand * 0.12, 0.0, 0.92);
        if (isBack) {
            alpha *= 0.62;
            col *= 0.75;
        }
    }

    return vec4f(col, clamp(alpha, 0.0, 0.94));
}

fn shadeGonads(p: vec3f, rd: vec3f, n: vec3f, L: LightRig) -> vec4f {
    var V: vec3f = -rd;
    var N: vec3f = select(n, -n, dot(n, V) < 0.0);

    var ndv: f32 = clamp(dot(N, V), 0.0, 1.0);
    var fres: f32 = pow(1.0 - ndv, 2.2);
    var diffKey: f32 = max(dot(N, L.keyDir), 0.0);
    var wrap: f32 = max(dot(N, L.keyDir) * 0.5 + 0.5, 0.0);
    var diffFill: f32 = max(dot(N, L.fillDir) * 0.5 + 0.5, 0.0);
    var H: vec3f = normalize(L.keyDir + V);
    var spec: f32 = pow(max(dot(N, H), 0.0), 34.0);

    
    var coreRose: vec3f = vec3f(0.98, 0.34, 0.58);
    var outerViolet: vec3f = vec3f(0.72, 0.34, 0.92);
    var albedo: vec3f = mix(coreRose, outerViolet, fres * 0.72);

    var openGlow: f32 = 0.62 + 0.32 * clamp(u.open, 0.0, 1.0);
    var col: vec3f = albedo * (L.keyCol * wrap * 0.55 + L.fillCol * diffFill * 0.35);
    col += mix(coreRose, vec3f(1.0, 0.58, 0.84), 0.35) * openGlow * L.bioScale * (0.45 + 0.55 * (1.0 - fres * 0.35));
    col += vec3f(0.95, 0.76, 1.0) * spec * 0.36;
    if (u.light_mode == 3) {
        col += vec3f(1.0, 0.48, 0.74) * (0.45 + 0.45 * fres);
    }

    var alpha: f32 = clamp(mix(0.78, 0.96, fres), 0.0, 0.96);

    if (L.monoMode > 0.5) {
        var gLum: f32 = 0.24 + 0.66 * diffKey + 0.26 * diffFill + 0.24 * fres + 0.32 * spec;
        col = vec3f(gLum);
        alpha = 0.92;
    }

    return vec4f(col, alpha);
}

fn shadeOralArms(p: vec3f, rd: vec3f, n: vec3f, L: LightRig) -> vec4f {
    var q: vec3f = toJelly(p);
    var V: vec3f = -rd;
    var N: vec3f = select(n, -n, dot(n, V) < 0.0);

    var cMarg: f32 = bellContract(1.0);
    var yTop: f32 = mix(-0.07, -0.14, cMarg) + 0.22;
    var s: f32 = clamp((yTop - q.y) / 1.48, 0.0, 1.0);

    var ndv: f32 = clamp(dot(N, V), 0.0, 1.0);
    var fres: f32 = pow(1.0 - ndv, 2.4);
    var diffKey: f32 = max(dot(N, L.keyDir), 0.0);
    var wrap: f32 = max(dot(N, L.keyDir) * 0.55 + 0.45, 0.0);
    var diffFill: f32 = max(dot(N, L.fillDir) * 0.5 + 0.5, 0.0);
    var H: vec3f = normalize(L.keyDir + V);
    var spec: f32 = pow(max(dot(N, H), 0.0), 40.0);

    
    var spineCol: vec3f = mix(vec3f(0.86, 0.56, 0.78), vec3f(0.62, 0.72, 0.94), s * 0.72);
    var edgeCol: vec3f = mix(vec3f(0.64, 0.84, 1.0), vec3f(0.45, 0.92, 1.0), clamp(u.open, 0.0, 1.0) * 0.65);

    var col: vec3f = spineCol * (L.keyCol * wrap * 0.48 + L.fillCol * diffFill * 0.36);
    col += edgeCol * fres * (0.42 + 0.42 * L.bioScale * (0.35 + 0.65 * clamp(u.open, 0.0, 1.0)));
    col += L.keyCol * spec * 0.34;
    if (u.light_mode == 3) {
        col += mix(spineCol, edgeCol, 0.5) * (0.48 + 0.52 * fres);
    }

    var tipFade: f32 = smoothstep(1.0, 0.78, s);
    var alpha: f32 = clamp((mix(0.28, 0.84, fres) + 0.14 * (1.0 - s)) * tipFade, 0.0, 0.90);

    if (L.monoMode > 0.5) {
        var gLum: f32 = 0.22 + 0.58 * diffKey + 0.24 * diffFill + 0.30 * fres + 0.28 * spec;
        col = vec3f(gLum);
        alpha = clamp(mix(0.42, 0.88, fres) * tipFade, 0.0, 0.90);
    }

    return vec4f(col, alpha);
}





fn traceVolumetricGossamer(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32, dither: f32, L: LightRig) -> vec4f {
    const STEPS: i32 = 36;
    var dt: f32 = (tMax - tMin) / f32(STEPS);
    var accum: vec3f = vec3f(0.0);
    var alphaAcc: f32 = 0.0;

    var cApex: f32 = bellContract(0.0);
    var cMarg: f32 = bellContract(1.0);
    var yApex: f32 = mix(0.55, 0.67, cApex);
    var yMargin: f32 = mix(-0.07, -0.14, cMarg);
    var margRBase: f32 = mix(1.02, 0.78, cMarg) - (0.035 + 0.115 * cMarg);
    var yG: f32 = yApex - mix(0.24, 0.28, bellContract(0.35));
    var rG: f32 = mix(0.31, 0.255, bellContract(0.35));
    var openBoost: f32 = clamp(u.open, 0.0, 1.0);

    for (var i: i32 = 0; i < STEPS; i = i + 1) {
        var t: f32 = tMin + (f32(i) + dither) * dt;
        var p: vec3f = ro + rd * t;
        var q: vec3f = toJelly(p);

        var r: f32 = length(q.xz);
        var ang: f32 = atan2(q.z, q.x);

        
        var scallopY: f32 = 0.020 * cos(ang * 8.0) + 0.007 * cos(ang * 16.0);
        var scallopR: f32 = 0.024 * cos(ang * 8.0) + 0.009 * cos(ang * 16.0);
        var localMargY: f32 = yMargin + scallopY;
        var depth: f32 = localMargY - q.y;

        if (depth > -0.02 && depth < 0.44) {
            var tentLen: f32 = 0.26 + 0.14 * (0.5 + 0.5 * sin(ang * 19.0 + sin(ang * 7.0) * 2.0));
            var lenFade: f32 = smoothstep(-0.015, 0.035, depth) * smoothstep(tentLen, tentLen * 0.22, depth);
            
            var tentR: f32 = margRBase + scallopR - 0.05 * depth + 0.038 * sin(u.time * 1.48 - depth * 7.5 - 0.9) * depth;
            var shellEnv: f32 = exp(-pow((r - tentR) / 0.026, 2.0));

            
            var f1: f32 = pow(0.5 + 0.5 * sin(ang * 56.0 + depth * 7.0 + sin(ang * 11.0) * 1.6), 4.5);
            var f2: f32 = pow(0.5 + 0.5 * sin(ang * 88.0 - depth * 10.5 + 1.4), 5.5);
            var fil: f32 = (f1 * 0.65 + f2 * 0.55) * shellEnv * lenFade;

            var tentCol: vec3f = mix(vec3f(0.58, 0.80, 1.0), vec3f(0.76, 0.62, 0.98), 0.35);
            tentCol += vec3f(0.18, 0.88, 1.0) * openBoost * 0.45 * L.bioScale;
            if (L.monoMode > 0.5) {
                tentCol = vec3f(0.72);
            } else if (u.light_mode == 3) {
                tentCol *= 1.35;
            }
            var dA: f32 = fil * dt * 2.45;
            accum += tentCol * dA * (1.0 - alphaAcc);
            alphaAcc = min(alphaAcc + dA * 0.62, 0.92);
        }

        
        if (L.monoMode < 0.5 && q.y > yMargin - 0.05 && q.y < yApex && r < 0.72) {
            var fp: vec2f = abs(q.xz);
            var gp: vec2f = vec2f(fp.x + fp.y, fp.y - fp.x) * 0.70710678;
            var dg: f32 = length(vec3f(gp.x - rG, (q.y - yG) * 1.35, gp.y));
            var halo: f32 = exp(-dg * dg * 26.0) * 0.42 * L.bioScale;
            var haloCol: vec3f = mix(vec3f(0.95, 0.32, 0.60), vec3f(0.64, 0.34, 0.92), clamp(dg * 2.5, 0.0, 1.0));
            accum += haloCol * halo * dt * (0.75 + 0.35 * openBoost) * (1.0 - alphaAcc);
        }

        
        if (q.y > yMargin && q.y < yApex && r < margRBase * 1.05) {
            var domeH: f32 = (q.y - yMargin) / max(yApex - yMargin, 0.2);
            var inDome: f32 = smoothstep(1.05, 0.65, r / max(margRBase, 0.2)) * sin(clamp(domeH, 0.0, 1.0) * PI);
            var hazeCol: vec3f = select(mix(vec3f(0.12, 0.34, 0.56), vec3f(0.22, 0.78, 0.96), openBoost * 0.55 * L.bioScale), vec3f(0.28), (L.monoMode > 0.5));
            var hazeDens: f32 = inDome * (select((0.12 + 0.14 * openBoost * L.bioScale), 0.08, L.monoMode > 0.5));
            accum += hazeCol * hazeDens * dt * (1.0 - alphaAcc);
        }
    }

    return vec4f(accum, alphaAcc);
}





fn studioWaterBackdrop(uv: vec2f, rd: vec3f, L: LightRig) -> vec3f {
    var v: f32 = clamp(uv.y * 0.5 + 0.5, 0.0, 1.0);
    var rad: f32 = length(uv);

    if (L.monoMode > 0.5) {
        
        var bg: vec3f = mix(vec3f(0.036), vec3f(0.095), smoothstep(0.0, 1.0, v));
        bg *= 1.0 - 0.14 * rad * rad;
        return bg;
    }

    
    var deepBot: vec3f = vec3f(0.0048, 0.0118, 0.0255);
    var midOcean: vec3f = vec3f(0.0078, 0.0250, 0.0490);
    var topWater: vec3f = vec3f(0.0140, 0.0480, 0.0850);
    var bg: vec3f = mix(deepBot, midOcean, smoothstep(0.0, 0.58, v));
    bg = mix(bg, topWater, smoothstep(0.45, 1.0, v));

    
    var shaftCoord: f32 = uv.x * 2.6 - uv.y * 0.75;
    var shaft1: f32 = pow(0.5 + 0.5 * sin(shaftCoord * 2.4 + u.time * 0.18), 3.0);
    var shaft2: f32 = pow(0.5 + 0.5 * sin(shaftCoord * 4.1 - u.time * 0.12 + 1.5), 4.0);
    var shafts: f32 = (shaft1 * 0.6 + shaft2 * 0.4) * smoothstep(0.15, 1.0, v) * exp(-abs(uv.x) * 0.85);
    bg += vec3f(0.016, 0.056, 0.086) * shafts * (select(0.78, 1.45, u.light_mode == 3));

    
    if (u.light_mode == 3) {
        var backHalo: f32 = exp(-rad * rad * 1.45);
        bg += vec3f(0.055, 0.165, 0.245) * backHalo;
    } else if (u.light_mode == 2) {
        bg *= 0.82;
        bg += vec3f(0.020, 0.042, 0.068) * smoothstep(-0.3, 1.2, uv.x);
    }

    
    for (var layer: i32 = 0; layer < 2; layer = layer + 1) {
        var scale: f32 = select(13.0, 7.5, (layer == 0));
        var p: vec2f = uv * scale + vec2f(f32(layer) * 19.3, -u.time * (0.045 + 0.02 * f32(layer)));
        var id: vec2f = floor(p);
        var f: vec2f = fract(p) - 0.5;
        var h: f32 = hash12(id + f32(layer) * 71.0);
        if (h > 0.76) {
            var off: vec2f = (vec2f(hash12(id + 13.1), hash12(id + 29.7)) - 0.5) * 0.62;
            var d: f32 = length(f - off);
            var sz: f32 = mix(0.035, 0.09, fract(h * 17.3));
            var mote: f32 = smoothstep(sz, 0.0, d) * (0.25 + 0.75 * smoothstep(0.76, 1.0, h));
            var twinkle: f32 = 0.75 + 0.25 * sin(u.time * 1.4 + h * 40.0);
            bg += vec3f(0.18, 0.34, 0.48) * mote * twinkle * (select(0.14, 0.22, layer == 0));
        }
    }

    
    bg *= mix(1.0, 0.78, smoothstep(0.45, 1.45, rad));
    return bg;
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
    var uv: vec2f = (frag_xy - 0.5 * u.res.xy) / u.res.y;

    
    var ro: vec3f; var ta: vec3f;
    var fl: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.10, 0.52, 1.56);
        ta = vec3f(0.0, 0.24, 0.0);
        fl = 1.92;
    } else {
        ro = vec3f(0.0, 0.14, 4.62);
        ta = vec3f(0.0, -0.02, 0.0);
        fl = 1.88;
    }

    var fw: vec3f = normalize(ta - ro);
    var rt: vec3f = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
    var up: vec3f = cross(rt, fw);
    var rd: vec3f = normalize(uv.x * rt + uv.y * up + fl * fw);

    var L: LightRig = getLightRig();
    var col: vec3f = studioWaterBackdrop(uv, rd, L);

    
    var bounds: vec2f = intersectSphere(ro, rd, vec3f(0.0, -0.15, 0.0), 2.15);
    if (bounds.y > 0.0) {
        var tMin: f32 = max(bounds.x, 0.05);
        var tMax: f32 = bounds.y;

        
        var tBellF: f32 = marchBellFront(ro, rd, tMin, tMax);
        var tBellB: f32 = -1.0;
        if (tBellF > 0.0) {
            tBellB = marchBellBack(ro, rd, tBellF + 0.05, tMax);
        }
        var tGonad: f32 = marchGonads(ro, rd, tMin, tMax);
        var tArm: f32 = marchOralArms(ro, rd, tMin, tMax);

        
        var sBellF: vec4f = vec4f(0.0);
        var sBellB: vec4f = vec4f(0.0);
        var sGonad: vec4f = vec4f(0.0);
        var sArm: vec4f = vec4f(0.0);

        if (tBellF > 0.0) {
            var p: vec3f = ro + rd * tBellF;
            sBellF = shadeBell(p, rd, calcBellNormal(p), false, L);
        }
        if (tBellB > 0.0) {
            var p: vec3f = ro + rd * tBellB;
            sBellB = shadeBell(p, rd, calcBellNormal(p), true, L);
        }
        if (tGonad > 0.0) {
            var p: vec3f = ro + rd * tGonad;
            sGonad = shadeGonads(p, rd, calcGonadNormal(p), L);
        }
        if (tArm > 0.0) {
            var p: vec3f = ro + rd * tArm;
            sArm = shadeOralArms(p, rd, calcArmNormal(p), L);
        }

        
        var dither: f32 = hash12(frag_xy + fract(u.time) * 37.0);
        var vol: vec4f = traceVolumetricGossamer(ro, rd, tMin, tMax, dither, L);

        
        var depths: array<f32, 4>;
        var layers: array<vec4f, 4>;
        depths[0] = select(-1.0, tBellF, (tBellF > 0.0)); layers[0] = sBellF;
        depths[1] = select(-1.0, tBellB, (tBellB > 0.0)); layers[1] = sBellB;
        depths[2] = select(-1.0, tGonad, (tGonad > 0.0)); layers[2] = sGonad;
        depths[3] = select(-1.0, tArm, (tArm   > 0.0)); layers[3] = sArm;

        
        for (var i: i32 = 0; i < 3; i = i + 1) {
            for (var j: i32 = i + 1; j < 4; j = j + 1) {
                if (depths[j] > depths[i]) {
                    var td: f32 = depths[i]; depths[i] = depths[j]; depths[j] = td;
                    var tl: vec4f = layers[i]; layers[i] = layers[j]; layers[j] = tl;
                }
            }
        }

        
        for (var i: i32 = 0; i < 4; i = i + 1) {
            if (depths[i] > 0.0) {
                var lay: vec4f = layers[i];
                col = col * (1.0 - lay.a * 0.72) + lay.rgb * lay.a;
            }
        }

        
        col = col * (1.0 - vol.a * 0.45) + vol.rgb;
    }

    if (L.monoMode > 0.5) {
        col = toMono(col);
    }

    
    col *= 1.06;
    col = acesToneMap(col);

    
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
    
    col = clamp(col, vec3f(0.042), vec3f(0.962));

    return vec4f(col, 1.0);
}
