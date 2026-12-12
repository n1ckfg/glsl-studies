// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fungi_marine/lib/01_morel_mushroom_honeycomb_cap.glsl to WGSL for tools/wgsl.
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



fn hash13(p3_in: vec3f) -> f32 {
    var p3 = p3_in;
    p3 = fract(p3 * 0.1031);
    p3 += dot(p3, p3.zyx + 31.32);
    return fract((p3.x + p3.y) * p3.z);
}

fn hash33(p3_in: vec3f) -> vec3f {
    var p3 = p3_in;
    p3 = fract(p3 * vec3f(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

fn noise3D(p: vec3f) -> f32 {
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
    for (var i: i32 = 0; i < 3; i = i + 1) {
        v += a * noise3D(p);
        p = p * 2.03 + vec3f(17.1, 31.7, 11.3);
        a *= 0.5;
    }
    return v;
}

fn fbm4(p_in: vec3f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise3D(p);
        p = p * 2.07 + vec3f(13.7, 29.3, 19.1);
        a *= 0.5;
    }
    return v;
}





fn voronoi3D(x: vec3f) -> vec3f {
    var n: vec3f = floor(x);
    var f: vec3f = fract(x);

    var d1: f32 = 8.0;
    var d2: f32 = 8.0;
    var mr1: vec3f = vec3f(0.0);
    var mr2: vec3f = vec3f(0.0);
    var id: f32 = 0.0;

    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                var g: vec3f = vec3f(f32(i), f32(j), f32(k));
                var o: vec3f = hash33(n + g);
                
                o = 0.14 + 0.72 * o;
                var r: vec3f = g + o - f;
                var d: f32 = dot(r, r);
                if (d < d1) {
                    d2 = d1;
                    mr2 = mr1;
                    d1 = d;
                    mr1 = r;
                    id = o.x;
                } else if (d < d2) {
                    d2 = d;
                    mr2 = r;
                }
            }
        }
    }

    var diff: vec3f = mr2 - mr1;
    var diffLen: f32 = length(diff);
    var edge: f32 = select(0.0, dot(0.5 * (mr1 + mr2), diff / diffLen), (diffLen > 1e-5));
    return vec3f(max(edge, 0.0), sqrt(d1), id);
}



fn smin(a: f32, b: f32, k: f32) -> f32 {
    var h: f32 = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}



fn toSpecimenLocal(p: vec3f) -> vec3f {
    var h: f32 = clamp(p.y / 2.42, 0.0, 1.0);
    var swayX: f32 = 0.042 * sin(h * 3.1 - 0.35) * smoothstep(0.0, 0.85, h);
    var swayZ: f32 = 0.024 * sin(h * 2.4 + 0.6) * smoothstep(0.0, 0.9, h);
    return vec3f(p.x - swayX, p.y, p.z - swayZ);
}


fn evalCutPlane(p: vec3f) -> f32 {
    var cutN: vec2f = normalize(vec2f(0.16, 0.987));
    var cutOffset: f32 = mix(0.86, -0.015, smoothstep(0.0, 1.0, clamp(u.open, 0.0, 1.0)));
    return dot(p.xz, cutN) - cutOffset;
}


fn honeycombWarp(q: vec3f) -> vec3f {
    return vec3f(
        sin(q.y * 3.4 + q.z * 2.8) * 0.13 + cos(q.x * 2.3 - q.y * 2.1) * 0.07,
        cos(q.x * 3.1 - q.z * 2.9) * 0.11 + sin(q.z * 2.4 + q.y * 1.9) * 0.06,
        sin(q.y * 3.1 - q.x * 2.6) * 0.13 + cos(q.z * 2.2 + q.x * 2.5) * 0.07
    );
}



fn evalHoneycombSDF(q: vec3f) -> vec2f {
    var warp: vec3f = honeycombWarp(q);
    var vp: vec3f = (q + warp) * vec3f(4.55, 2.65, 4.55);
    var v1: vec3f = voronoi3D(vp);
    var primaryPit: f32 = smoothstep(0.065, 0.34, v1.x);
    return vec2f(primaryPit, v1.x);
}



fn evalHoneycombShade(q: vec3f) -> vec3f {
    var warp: vec3f = honeycombWarp(q);
    var vp: vec3f = (q + warp) * vec3f(4.55, 2.65, 4.55);
    var v1: vec3f = voronoi3D(vp);

    
    var vp2: vec3f = (q + warp * 0.65) * vec3f(8.6, 6.2, 8.6) + vec3f(5.2, 1.7, 8.4);
    var v2: vec3f = voronoi3D(vp2);

    var primaryPit: f32 = smoothstep(0.065, 0.34, v1.x);
    var subRib: f32 = (1.0 - smoothstep(0.0, 0.14, v2.x)) * smoothstep(0.18, 0.45, v1.x);

    return vec3f(primaryPit, subRib, v1.z);
}


fn mapCapBase(q: vec3f) -> f32 {
    var cp: vec3f = vec3f(q.x, q.y - 1.56, q.z);
    var hy: f32 = mix(0.69, 0.86, smoothstep(-0.22, 0.24, cp.y));
    var coneTaper: f32 = mix(1.08, 0.60, smoothstep(-0.52, 0.84, cp.y));
    
    var ang: f32 = atan2(q.z, q.x);
    var asym: f32 = 1.0 + 0.045 * sin(ang * 2.0 + 0.7) + 0.025 * cos(ang * 3.0 - q.y * 2.1);
    var rx: f32 = 0.575 * coneTaper * asym;

    var ep: vec3f = vec3f(cp.x / rx, cp.y / hy, cp.z / rx);
    var d: f32 = (length(ep) - 1.0) * min(rx, hy);
    return d;
}


fn mapStipeOuter(q: vec3f) -> f32 {
    var r: f32 = length(q.xz);
    var ang: f32 = atan2(q.z, q.x);

    
    var t: f32 = clamp(q.y / 0.98, 0.0, 1.0);
    var baseBulb: f32 = 0.115 * exp(-pow((q.y - 0.14) / 0.20, 2.0));
    var waist: f32 = -0.022 * exp(-pow((q.y - 0.62) / 0.22, 2.0));
    var rad: f32 = 0.268 + baseBulb + waist;

    
    var fluteAmp: f32 = mix(0.036, 0.012, smoothstep(0.05, 0.85, t));
    var flutes: f32 = fluteAmp * (
        0.55 * sin(ang * 6.0 + 0.4 + q.y * 1.1) +
        0.30 * sin(ang * 9.0 - 1.2 - q.y * 1.6) +
        0.15 * cos(ang * 13.0 + 0.8)
    );
    
    flutes += 0.015 * sin(ang * 2.0 - 0.5);

    
    var granules: f32 = 0.0;
    if (abs(r - rad) < 0.08 && q.y < 1.10 && q.y > -0.05) {
        granules = (noise3D(q * 21.0) - 0.5) * 0.013;
    }

    var dCyl: f32 = r - (rad + flutes + granules);

    
    var dTop: f32 = q.y - 1.06;
    var dBot: f32 = -q.y;

    
    var dBase: f32 = length(max(vec2f(dCyl, dBot + 0.025), vec2f(0.0))) + min(max(dCyl, dBot + 0.025), 0.0) - 0.025;
    return max(dBase, dTop);
}


fn mapHollowCavity(q: vec3f) -> f32 {
    var r: f32 = length(q.xz);
    var ang: f32 = atan2(q.z, q.x);

    
    var stipeCavR: f32 = 0.145 + 0.045 * exp(-pow((q.y - 0.18) / 0.22, 2.0))
                      + 0.010 * sin(ang * 5.0 + q.y * 1.3);
    var dStipeCav: f32 = max(r - stipeCavR, max(0.075 - q.y, q.y - 1.05));

    
    var cp: vec3f = vec3f(q.x, q.y - 1.54, q.z);
    var hy: f32 = mix(0.56, 0.67, smoothstep(-0.20, 0.25, cp.y));
    var coneTaper: f32 = mix(1.06, 0.58, smoothstep(-0.48, 0.72, cp.y));
    var rx: f32 = 0.365 * coneTaper;
    var ep: vec3f = vec3f(cp.x / rx, cp.y / hy, cp.z / rx);
    var dCapCav: f32 = (length(ep) - 1.0) * min(rx, hy);

    var dCav: f32 = smin(dStipeCav, dCapCav, 0.14);

    
    if (abs(dCav) < 0.05) {
        dCav += (noise3D(q * 16.0 + vec3f(3.1, 7.4, 2.2)) - 0.5) * 0.012;
    }
    return dCav;
}


fn mapHeroBase(p: vec3f) -> f32 {
    var bc: vec3f = p - vec3f(0.0, 1.22, 0.0);
    var dBound: f32 = length(bc) - 1.44;
    if (dBound > 0.18) {
        return dBound;
    }

    var q: vec3f = toSpecimenLocal(p);
    var dCap: f32 = mapCapBase(q);
    var dStipe: f32 = mapStipeOuter(q);
    var dSolid: f32 = smin(dCap, dStipe, 0.055);

    if (u.open > 0.001) {
        var dCav: f32 = mapHollowCavity(q);
        dSolid = max(dSolid, -dCav);
        var dCut: f32 = evalCutPlane(p);
        dSolid = max(dSolid, dCut);
    }

    return max(dSolid, -p.y);
}


fn mapHero(p: vec3f) -> f32 {
    
    var bc: vec3f = p - vec3f(0.0, 1.22, 0.0);
    var dBound: f32 = length(bc) - 1.44;
    if (dBound > 0.18) {
        return dBound;
    }

    var q: vec3f = toSpecimenLocal(p);

    
    var dCap: f32 = mapCapBase(q);
    if (dCap < 0.125) {
        var hc: vec2f = evalHoneycombSDF(q);
        
        var collarMask: f32 = smoothstep(0.86, 1.02, q.y);
        var pitCarve: f32 = pow(hc.x, 0.88) * 0.112 * collarMask;
        var ridgeCrest: f32 = (1.0 - smoothstep(0.0, 0.14, hc.x)) * 0.016 * collarMask;

        dCap = (dCap + pitCarve - ridgeCrest) * 0.58;
    }

    var dStipe: f32 = mapStipeOuter(q);
    
    var dSolid: f32 = smin(dCap, dStipe, 0.055);

    
    if (u.open > 0.001) {
        var dCav: f32 = mapHollowCavity(q);
        dSolid = max(dSolid, -dCav);
        var dCut: f32 = evalCutPlane(p);
        dSolid = max(dSolid, dCut);
    }

    
    return max(dSolid, -p.y);
}


fn map(p: vec3f) -> f32 {
    return min(mapHero(p), p.y);
}


fn calcNormal(p: vec3f) -> vec3f {
    const e: f32 = 0.0018;
    const k: vec2f = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * map(p + k.xyy * e) +
        k.yyx * map(p + k.yyx * e) +
        k.yxy * map(p + k.yxy * e) +
        k.xxx * map(p + k.xxx * e)
    );
}



fn calcSoftShadow(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32, k: f32, detailNear: bool) -> f32 {
    var res: f32 = 1.0;
    var t: f32 = tMin;
    for (var i: i32 = 0; i < 30; i = i + 1) {
        var sp: vec3f = ro + rd * t;
        var h: f32 = select(mapHeroBase(sp), mapHero(sp), (detailNear && t < 0.09));
        if (h < 0.0008) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.02);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}


fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        var h: f32 = 0.020 + 0.062 * f32(i) * f32(i) * 0.42;
        var d: f32 = map(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.35 * occ, 0.14, 1.0);
}


fn calcSSS(p: vec3f, lDir: vec3f) -> f32 {
    var d1: f32 = mapHeroBase(p + lDir * 0.075);
    var d2: f32 = mapHeroBase(p + lDir * 0.18);
    return clamp((d1 + d2 * 0.5) * 3.8 + 0.35, 0.0, 1.0);
}


fn studioEnv(rd: vec3f) -> vec3f {
    
    var up: f32 = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    var bgBot: vec3f = vec3f(0.16, 0.155, 0.15);
    var bgMid: vec3f = vec3f(0.27, 0.265, 0.258);
    var bgTop: vec3f = vec3f(0.36, 0.355, 0.35);

    if (u.light_mode == 1) {
        bgBot = vec3f(0.16);
        bgMid = vec3f(0.27);
        bgTop = vec3f(0.36);
    } else if (u.light_mode == 2) {
        bgBot = vec3f(0.11, 0.11, 0.115);
        bgMid = vec3f(0.19, 0.19, 0.195);
        bgTop = vec3f(0.26, 0.26, 0.27);
    } else if (u.light_mode == 3) {
        bgBot = vec3f(0.13, 0.125, 0.12);
        bgMid = vec3f(0.22, 0.21, 0.20);
        bgTop = vec3f(0.30, 0.29, 0.28);
    }

    var col: vec3f = mix(bgBot, bgMid, smoothstep(0.32, 0.55, up));
    col = mix(col, bgTop, smoothstep(0.55, 0.95, up));

    
    var keyBoxDir: vec3f = normalize(vec3f(-0.55, 0.72, 0.42));
    if (u.light_mode == 2) { keyBoxDir = normalize(vec3f(-0.90, 0.26, 0.34)); }
    if (u.light_mode == 3) { keyBoxDir = normalize(vec3f(0.18, 0.45, -0.87)); }
    var keyBox: f32 = smoothstep(0.74, 0.96, dot(rd, keyBoxDir));

    
    var fillBoxDir: vec3f = normalize(vec3f(0.78, 0.38, 0.48));
    var fillBox: f32 = smoothstep(0.76, 0.96, dot(rd, fillBoxDir));

    
    var topStrip: f32 = smoothstep(0.84, 0.98, rd.y);

    
    var negFlagL: f32 = smoothstep(0.72, 0.92, dot(rd, normalize(vec3f(-0.92, 0.05, -0.38))));
    var negFlagR: f32 = smoothstep(0.74, 0.93, dot(rd, normalize(vec3f(0.88, -0.05, -0.46))));

    var keyTint: vec3f = select(vec3f(1.03, 0.99, 0.94), vec3f(1.0), (u.light_mode == 1));
    var fillTint: vec3f = select(vec3f(0.92, 0.96, 1.03), vec3f(1.0), (u.light_mode == 1));

    col += keyBox * 0.95 * keyTint;
    col += fillBox * 0.34 * fillTint;
    col += topStrip * 0.28 * vec3f(1.0);
    col *= (1.0 - 0.55 * negFlagL) * (1.0 - 0.48 * negFlagR);

    return col;
}


fn acesToneMap(x: vec3f) -> vec3f {
    const a: f32 = 2.51;
    const b: f32 = 0.03;
    const c: f32 = 2.43;
    const d: f32 = 0.59;
    const e: f32 = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}


fn ggxD(ndh: f32, rough: f32) -> f32 {
    var a: f32 = rough * rough;
    var a2: f32 = a * a;
    var denom: f32 = ndh * ndh * (a2 - 1.0) + 1.0;
    return a2 / (PI * denom * denom + 1e-5);
}

fn schlickG(ndv: f32, ndl: f32, rough: f32) -> f32 {
    var k: f32 = (rough + 1.0);
    k = (k * k) * 0.125;
    var gv: f32 = ndv / (ndv * (1.0 - k) + k);
    var gl: f32 = ndl / (ndl * (1.0 - k) + k);
    return gv * gl;
}

fn evalLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, f0: f32, shadow: f32) -> vec3f {
    var H: vec3f = normalize(L + V);
    var ndl: f32 = max(dot(N, L), 0.0);
    var ndv: f32 = max(dot(N, V), 0.001);
    var ndh: f32 = max(dot(N, H), 0.0);
    var vdh: f32 = max(dot(V, H), 0.0);

    var D: f32 = ggxD(ndh, rough);
    var G: f32 = schlickG(ndv, ndl, rough);
    var F: f32 = f0 + (1.0 - f0) * pow(1.0 - vdh, 5.0);

    var spec: vec3f = vec3f(D * G * F / (4.0 * ndv * ndl + 0.001));
    var diff: vec3f = (1.0 - F) * albedo / PI;
    return (diff + spec) * lightCol * ndl * shadow;
}


@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let frag_xy = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv: vec2f = (frag_xy - 0.5 * u.res.xy) / u.res.y;

    
    var orbit: f32 = sin(u.time * 0.25) * 0.22;
    var camTarget: vec3f = vec3f(0.0, 1.18, 0.0);
    var camDist: f32 = 6.15;
    var camElev: f32 = 1.62;
    var focal: f32 = 2.05;

    if (u.cam_mode == 1) {
        
        camTarget = vec3f(0.03, 1.48, 0.06);
        camDist = 2.48;
        camElev = 1.66;
        focal = 2.15;
    }

    var baseAz: f32 = 0.24 + orbit;
    var ro: vec3f = vec3f(
        camTarget.x + sin(baseAz) * camDist,
        camElev,
        camTarget.z + cos(baseAz) * camDist
    );

    var ww: vec3f = normalize(camTarget - ro);
    var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    var vv: vec3f = cross(uu, ww);
    var rd: vec3f = normalize(uv.x * uu + uv.y * vv + focal * ww);

    
    var t: f32 = 0.0;
    var tMax: f32 = 26.0;
    var hit: bool = false;
    for (var i: i32 = 0; i < 92; i = i + 1) {
        var p: vec3f = ro + rd * t;
        var d: f32 = map(p);
        if (d < 0.0009) {
            hit = true;
            break;
        }
        t += d;
        if (t > tMax) { break; }
    }

    var col: vec3f = studioEnv(rd);

    if (hit) {
        var p: vec3f = ro + rd * t;
        var N: vec3f = calcNormal(p);
        var V: vec3f = -rd;

        
        var dHero: f32 = mapHero(p);
        var isBench: bool = (p.y <= dHero + 0.001);

        var albedo: vec3f = vec3f(0.55);
        var rough: f32 = 0.65;
        var f0: f32 = 0.035;
        var sssStrength: f32 = 0.0;
        var sssTint: vec3f = vec3f(0.95, 0.68, 0.42);
        var velvetStrength: f32 = 0.0;

        if (isBench) {
            
            var grain: f32 = fbm3(vec3f(p.xz * 2.8, 1.4));
            var radial: f32 = exp(-dot(p.xz, p.xz) * 0.045);
            albedo = mix(vec3f(0.36, 0.355, 0.345), vec3f(0.54, 0.525, 0.505), radial);
            albedo *= (0.95 + 0.10 * grain);
            rough = 0.76;
            f0 = 0.028;

            if (u.light_mode == 1) {
                var g: f32 = dot(albedo, vec3f(0.299, 0.587, 0.114));
                albedo = vec3f(g);
            }
        } else {
            
            var q: vec3f = toSpecimenLocal(p);
            var dCapRaw: f32 = mapCapBase(q);
            var dStipeRaw: f32 = mapStipeOuter(q);
            var dCut: f32 = select(-10.0, evalCutPlane(p), (u.open > 0.001));
            var dCav: f32 = select(10.0, mapHollowCavity(q), (u.open > 0.001));

            var isCutFace: bool = (u.open > 0.001) && (abs(dCut) < 0.0055);
            var isInnerWall: bool = (u.open > 0.001) && (!isCutFace) && (abs(dCav) < 0.012);

            var fineNoise: f32 = fbm4(q * 18.0);
            var medNoise: f32 = fbm3(q * 5.5);

            if (isCutFace) {
                
                var capZone: f32 = smoothstep(0.84, 1.04, q.y);
                var stipeFlesh: vec3f = vec3f(0.84, 0.79, 0.70);
                var capFlesh: vec3f = vec3f(0.79, 0.72, 0.60);
                albedo = mix(stipeFlesh, capFlesh, capZone);
                
                var outerProximity: f32 = smoothstep(-0.045, 0.0, dCapRaw);
                albedo = mix(albedo, vec3f(0.56, 0.43, 0.28), outerProximity * capZone * 0.45);
                albedo *= (0.94 + 0.12 * fineNoise);
                rough = 0.46;
                f0 = 0.042;
                sssStrength = 0.38;
            } else if (isInnerWall) {
                
                var capZone: f32 = smoothstep(0.82, 1.10, q.y);
                var innerBase: vec3f = mix(vec3f(0.80, 0.75, 0.65), vec3f(0.73, 0.66, 0.54), capZone);
                var granules: f32 = smoothstep(0.35, 0.78, fineNoise);
                albedo = innerBase * (0.90 + 0.16 * granules);
                rough = mix(0.62, 0.46, granules);
                f0 = 0.038;
                sssStrength = 0.32;
            } else {
                
                var capBlend: f32 = smoothstep(0.85, 1.02, q.y);
                
                capBlend *= smoothstep(-0.04, 0.04, dStipeRaw - dCapRaw + 0.05);

                
                var ang: f32 = atan2(q.z, q.x);
                var fluteGroove: f32 = 0.5 + 0.5 * sin(ang * 6.0 + 0.4 + q.y * 1.1);
                var stipeCream: vec3f = vec3f(0.85, 0.80, 0.70);
                var stipeGroove: vec3f = vec3f(0.71, 0.64, 0.53);
                var stipeCol: vec3f = mix(stipeGroove, stipeCream, smoothstep(0.15, 0.85, fluteGroove));
                
                var baseTint: f32 = exp(-q.y * 5.5);
                stipeCol = mix(stipeCol, vec3f(0.58, 0.46, 0.33), baseTint * 0.45);
                
                var scurf: f32 = smoothstep(0.45, 0.82, fbm4(q * 28.0));
                stipeCol = mix(stipeCol, vec3f(0.91, 0.86, 0.77), scurf * 0.35);
                var stipeRough: f32 = mix(0.74, 0.64, scurf);

                
                var capCol: vec3f = stipeCol;
                var capRough: f32 = stipeRough;
                var pitMask: f32 = 0.0;
                if (capBlend > 0.01) {
                    var hc: vec3f = evalHoneycombShade(q);
                    pitMask = hc.x;
                    var subRib: f32 = hc.y;
                    var cellVar: f32 = hc.z;

                    
                    var hGrad: f32 = clamp((q.y - 0.88) / 1.54, 0.0, 1.0);
                    var crestPale: vec3f = mix(vec3f(0.79, 0.69, 0.52), vec3f(0.73, 0.59, 0.40), hGrad);
                    var wallMid: vec3f = mix(vec3f(0.42, 0.28, 0.16), vec3f(0.34, 0.21, 0.11), hGrad);
                    var pitDeep: vec3f = vec3f(0.155, 0.095, 0.058) * (0.85 + 0.30 * cellVar);

                    capCol = mix(crestPale, wallMid, smoothstep(0.05, 0.46, pitMask));
                    capCol = mix(capCol, pitDeep, smoothstep(0.40, 0.92, pitMask));
                    
                    capCol = mix(capCol, wallMid * 1.18, subRib * 0.55);
                    
                    capCol *= (0.88 + 0.24 * medNoise) * (0.94 + 0.12 * fineNoise);

                    capRough = mix(0.66, 0.86, pitMask);
                }

                albedo = mix(stipeCol, capCol, capBlend);
                rough = mix(stipeRough, capRough, capBlend);
                f0 = mix(0.036, 0.028, capBlend);
                sssStrength = mix(0.42, 0.22 * (1.0 - pitMask * 0.7), capBlend);
                velvetStrength = capBlend * (0.18 + 0.55 * pitMask);
            }

            
            if (u.light_mode == 1) {
                albedo = vec3f(0.50);
                sssStrength = 0.0;
                velvetStrength = 0.0;
                rough = 0.58;
            }
        }

        
        var keyDir: vec3f; var fillDir: vec3f; var rimDir: vec3f;
        var keyCol: vec3f; var fillCol: vec3f; var rimCol: vec3f;
        var envGain: f32 = 1.0;

        if (u.light_mode == 1) {
            
            keyDir = normalize(vec3f(-0.62, 0.72, 0.56));
            fillDir = normalize(vec3f(0.76, 0.36, 0.48));
            rimDir = normalize(vec3f(0.42, 0.64, -0.78));
            keyCol = vec3f(2.55);
            fillCol = vec3f(0.72);
            rimCol = vec3f(0.95);
            envGain = 0.82;
        } else if (u.light_mode == 2) {
            
            keyDir = normalize(vec3f(-0.92, 0.24, 0.30));
            fillDir = normalize(vec3f(0.80, 0.42, 0.42));
            rimDir = normalize(vec3f(0.55, 0.50, -0.68));
            keyCol = vec3f(3.10, 2.88, 2.55);
            fillCol = vec3f(0.45, 0.50, 0.58);
            rimCol = vec3f(0.95, 0.90, 0.82);
            envGain = 0.68;
        } else if (u.light_mode == 3) {
            
            keyDir = normalize(vec3f(0.18, 0.46, -0.87));
            fillDir = normalize(vec3f(-0.55, 0.52, 0.65));
            rimDir = normalize(vec3f(-0.78, 0.45, -0.44));
            keyCol = vec3f(3.25, 2.92, 2.40);
            fillCol = vec3f(0.88, 0.92, 1.00);
            rimCol = vec3f(1.45, 1.28, 1.02);
            envGain = 0.78;
        } else {
            
            keyDir = normalize(vec3f(-0.60, 0.72, 0.58));
            fillDir = normalize(vec3f(0.76, 0.36, 0.46));
            rimDir = normalize(vec3f(0.44, 0.62, -0.78));
            keyCol = vec3f(2.65, 2.54, 2.38);
            fillCol = vec3f(0.68, 0.74, 0.84);
            rimCol = vec3f(1.18, 1.12, 1.02);
            envGain = 0.88;
        }

        
        var shKey: f32 = calcSoftShadow(p + N * 0.014, keyDir, 0.025, 8.0, 14.0, !isBench);
        var shRim: f32 = calcSoftShadow(p + N * 0.014, rimDir, 0.025, 7.0, 10.0, false);
        var ao: f32 = calcAO(p, N);

        
        var Lo: vec3f = vec3f(0.0);
        Lo += evalLight(N, V, keyDir, keyCol, albedo, rough, f0, shKey);
        Lo += evalLight(N, V, fillDir, fillCol, albedo, rough, f0, 0.65 + 0.35 * ao);
        Lo += evalLight(N, V, rimDir, rimCol, albedo, rough, f0, shRim);

        
        var R: vec3f = reflect(-V, N);
        var envDiff: vec3f = studioEnv(N) * 0.62 + studioEnv(normalize(N + vec3f(0.0, 0.7, 0.0))) * 0.38;
        var envSpec: vec3f = studioEnv(R);
        var fres: f32 = f0 + (1.0 - f0) * pow(1.0 - max(dot(N, V), 0.0), 5.0);
        var specOcc: f32 = mix(ao, 1.0, 0.35);

        Lo += albedo * envDiff * ao * envGain * 0.78;
        Lo += envSpec * fres * (1.0 - rough * 0.78) * specOcc * envGain * 0.55;

        
        if (!isBench) {
            var downMask: f32 = clamp(-N.y * 0.5 + 0.5, 0.0, 1.0);
            var benchProx: f32 = exp(-p.y * 1.15);
            var bounceTint: vec3f = select(vec3f(0.26, 0.24, 0.21), vec3f(0.24), (u.light_mode == 1));
            Lo += albedo * bounceTint * downMask * (0.35 + 0.65 * benchProx) * ao;
        }

        
        if (!isBench && sssStrength > 0.001) {
            var backScatter: f32 = pow(clamp(dot(V, -keyDir + N * 0.35), 0.0, 1.0), 3.0);
            var wrap: f32 = max(0.0, (dot(N, keyDir) + 0.45) / 1.45);
            var thickness: f32 = calcSSS(p, keyDir);
            var sssBoost: f32 = select(0.72, 1.85, (u.light_mode == 3));
            Lo += albedo * sssTint * keyCol * (backScatter * 0.55 + wrap * 0.16) * thickness * sssStrength * sssBoost * 0.38;
        }

        
        if (!isBench && velvetStrength > 0.001) {
            var grazing: f32 = pow(1.0 - max(dot(N, V), 0.0), 2.8);
            var velvetCol: vec3f = vec3f(0.32, 0.22, 0.14);
            Lo += velvetCol * grazing * velvetStrength * ao * 0.42;
        }

        
        if (isBench) {
            var benchFade: f32 = smoothstep(5.5, 19.5, length(p.xz));
            Lo = mix(Lo, studioEnv(rd), benchFade);
        }

        col = Lo;
    }

    
    var vig: f32 = 1.0 - 0.14 * dot(uv, uv);
    col *= vig;

    
    col = acesToneMap(col * 1.08);
    col = pow(col, vec3f(1.0 / 2.2));

    
    if (u.light_mode == 1) {
        var luma: f32 = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(luma);
    }

    return vec4f(col, 1.0);
}
