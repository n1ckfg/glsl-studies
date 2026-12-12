// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-vfx_palette-lib-03-arcane-blink-teleport-burst
// Arcane blink teleport burst: sweeping cobalt warp ribbons, a rising cyan
// volumetric column, etched golden runic arrival rings and a swirling floor
// portal over a wet tiled obsidian arena.
// Ported from vfx_palette/lib/03_arcane_blink_teleport_burst.glsl. The GLSL
// study only used uResolution/uTime/uOpen/uLightMode/uCamMode; the standard
// Uniforms block maps them to u.res/u.time/u.open/u.light_mode/u.cam_mode.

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

// Locked unified arcane palette.
const COL_FLOOR: vec3f = vec3f(0.03, 0.05, 0.12);
const COL_COBALT: vec3f = vec3f(0.08, 0.32, 0.98);
const COL_CYAN: vec3f = vec3f(0.10, 0.85, 1.00);
const COL_GOLD: vec3f = vec3f(1.00, 0.68, 0.18);
const COL_CORE: vec3f = vec3f(1.00, 0.96, 0.86);

const PI: f32 = 3.14159265;
const TAU: f32 = 6.28318530;

const NUM_SPARKS: i32 = 24;
const NUM_RUNES: i32 = 10;
const OUT_RUNES: i32 = 6;

// -----------------------------------------------------------------------------
// Math & noise helpers
// -----------------------------------------------------------------------------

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
    var p3 = fract(vec3f(p.xyx) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = fract(p3_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

// Smooth Interleaved Gradient Noise (eliminates harsh stipple).
fn ign(fragCoord: vec2f) -> f32 {
    return fract(52.9829189 * fract(dot(fragCoord, vec2f(0.06711056, 0.00583715))));
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fn noise3(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));
    let nx00 = mix(n000, n100, u.x);
    let nx10 = mix(n010, n110, u.x);
    let nx01 = mix(n001, n101, u.x);
    let nx11 = mix(n011, n111, u.x);
    let nxy0 = mix(nx00, nx10, u.y);
    let nxy1 = mix(nx01, nx11, u.y);
    return mix(nxy0, nxy1, u.z);
}

fn fbm2(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise2(p);
        p = m * p * 2.03 + vec2f(17.1, 31.7);
        a = a * 0.5;
    }
    return v;
}

fn fbm3(p_in: vec3f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    var p = p_in;
    for (var i: i32 = 0; i < 3; i = i + 1) {
        v = v + a * noise3(p);
        p = p * 2.04 + vec3f(13.7, 29.3, 47.1);
        a = a * 0.5;
    }
    return v;
}

// -----------------------------------------------------------------------------
// Arcane rune SDF (2D) - concave diamond star, hourglass sigil, arcane circle
// -----------------------------------------------------------------------------

fn sdSeg2(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
    return length(pa - ba * h);
}

fn sdRune(p: vec2f, kind: f32) -> f32 {
    let k = i32(floor(kind) - 4.0 * floor(floor(kind) / 4.0));
    if (k == 0) {
        // 4-point concave arcane star / diamond.
        let q = abs(p);
        let d1 = sdSeg2(q, vec2f(0.0, 0.38), vec2f(0.11, 0.11));
        let d2 = sdSeg2(q, vec2f(0.11, 0.11), vec2f(0.38, 0.0));
        let d3 = abs(length(p) - 0.08);
        return min(min(d1, d2), d3);
    } else if (k == 1) {
        // Hourglass / Gemini arcane sigil.
        let q = abs(p);
        let topBar = sdSeg2(q, vec2f(0.0, 0.34 - 0.12 * q.x), vec2f(0.28, 0.30));
        let waist = sdSeg2(q, vec2f(0.17, 0.31), vec2f(0.09, 0.0));
        let crossBar = sdSeg2(q, vec2f(0.0, 0.0), vec2f(0.12, 0.0));
        return min(min(topBar, waist), crossBar);
    } else if (k == 2) {
        // Runic diamond with inner dot.
        let q = abs(p);
        let dDia = abs((q.x + q.y) - 0.34) * 0.7071;
        let dDot = abs(length(p) - 0.07);
        return min(dDia, dDot);
    } else {
        // Arcane ring with cross-ticks.
        let dRing = abs(length(p) - 0.25);
        let q = abs(p);
        let dTick = min(
            sdSeg2(q, vec2f(0.18, 0.0), vec2f(0.36, 0.0)),
            sdSeg2(q, vec2f(0.0, 0.18), vec2f(0.0, 0.36))
        );
        return min(dRing, dTick);
    }
}

// -----------------------------------------------------------------------------
// Wet tiled obsidian arena floor SDF & unit-weight normals
// -----------------------------------------------------------------------------

struct FloorTile {
    height: f32,
    groutMask: f32,
    puddleMask: f32,
    tileId: f32,
};

fn floorTileHeight(xz: vec2f) -> FloorTile {
    let p = rot2(0.46) * xz;
    let tileSize = 1.32;
    let g = p / tileSize;
    let id = floor(g);
    let f = fract(g) - 0.5;
    let tileId = hash12(id);

    // Distance to tile border.
    let edge = vec2f(0.5) - abs(f);
    let minEdge = min(edge.x, edge.y);

    // Bevel & recessed grout groove.
    let bevel = smoothstep(0.012, 0.045, minEdge);
    let groutMask = 1.0 - smoothstep(0.008, 0.022, minEdge);

    // Subtle per-tile tilt and height offset.
    let tileOffset = (tileId - 0.5) * 0.008;

    // Puddle mask (smooth wet pools across obsidian).
    let nLarge = fbm2(xz * 0.55 + vec2f(3.2, -1.7));
    let puddleMask = smoothstep(0.46, 0.65, nLarge);

    // Stone micro-roughness relief (damped inside puddles).
    let stoneGrain = fbm2(p * 4.8 + id * 7.3) - 0.5;
    let microPit = noise2(p * 19.0) - 0.5;
    let stoneH = (stoneGrain * 0.014 + microPit * 0.004) * (1.0 - 0.85 * puddleMask);

    // Subtle concentric portal ripple inside wet puddles.
    let r = length(xz);
    let loopPh = u.time * (TAU / 3.0);
    let ripple = sin(r * 18.0 - loopPh * 2.0) * exp(-r * 0.65) * 0.0032 * puddleMask;

    return FloorTile(tileOffset + bevel * 0.022 + stoneH + ripple, groutMask, puddleMask, tileId);
}

fn mapFloorSDF(p: vec3f) -> f32 {
    let h = floorTileHeight(p.xz).height;
    return p.y - h;
}

fn calcFloorNormal(p: vec3f) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let e = 0.0035;
    return normalize(
        k.xyy * mapFloorSDF(p + k.xyy * e) +
        k.yyx * mapFloorSDF(p + k.yyx * e) +
        k.yxy * mapFloorSDF(p + k.yxy * e) +
        k.xxx * mapFloorSDF(p + k.xxx * e)
    );
}

// -----------------------------------------------------------------------------
// Sweeping 3D cobalt warp ribbon parametric curves (analytic smooth rendering)
// -----------------------------------------------------------------------------

fn warpCurvePrimary(s: f32, ph: f32) -> vec3f {
    let breath = 0.035 * sin(ph);
    let a = mix(0.95, 5.05, s);
    let rad = mix(1.48, 0.36, smoothstep(0.0, 0.85, s)) + 0.35 * sin(s * PI);
    var x = cos(a) * rad - 0.42 * (1.0 - s);
    var z = sin(a) * rad * 0.68 - 0.32 * (1.0 - s);
    var y = 2.65 * pow(max(1.0 - s * 1.06, 0.0), 1.48) + 0.14 + breath * (1.0 - s);
    let tail = smoothstep(0.76, 1.0, s);
    x = x + tail * 1.12;
    z = z + tail * 0.28;
    y = y + tail * tail * 0.26;
    return vec3f(x, y, z);
}

fn warpCurveSecondary(s: f32, ph: f32) -> vec3f {
    let a = mix(-0.4, 3.6, s) + 0.25 * sin(ph);
    let rad = mix(1.35, 0.12, smoothstep(0.0, 1.0, s));
    let x = cos(a) * rad * 0.85 + 0.22 * (1.0 - s);
    let z = sin(a) * rad * 0.75;
    let y = 2.15 * pow(max(1.0 - s, 0.0), 1.35) + 0.12;
    return vec3f(x, y, z);
}

// Exact ray-to-3D-segment closest distance, returns vec3(dist, segParam, rayT).
fn raySegClosest(ro: vec3f, rd: vec3f, maxT: f32, a: vec3f, b: vec3f) -> vec3f {
    let ba = b - a;
    let w0 = ro - a;
    let d_bb = max(dot(ba, ba), 1e-6);
    let d_rb = dot(rd, ba);
    let d_rw = dot(rd, w0);
    let d_bw = dot(ba, w0);
    let denom = d_bb - d_rb * d_rb;
    var u = select(0.0, clamp((d_bw - d_rb * d_rw) / denom, 0.0, 1.0), denom > 1e-5);
    let t = clamp(d_rb * u - d_rw, 0.0, maxT);
    u = clamp(dot(ro + rd * t - a, ba) / d_bb, 0.0, 1.0);
    let d = length((ro + rd * t) - (a + ba * u));
    return vec3f(d, u, t);
}

// Smooth, zero-grain analytic evaluation of the sweeping cobalt warp ribbons & electric spine.
fn evalAnalyticRibbons(ro: vec3f, rd: vec3f, maxT: f32, loopPh: f32, openAmt: f32, isReflection: bool) -> vec4f {
    var col = vec3f(0.0);
    var alpha = 0.0;

    // 1. Primary sweeping cobalt warp ribbon (20 smooth segments).
    let segs = select(20, 12, isReflection);
    var minD = 1e5;
    var bestS = 0.0;
    var bestT = maxT;
    var bestP = vec3f(0.0);

    var prev = warpCurvePrimary(0.0, loopPh);
    for (var i: i32 = 1; i <= 20; i = i + 1) {
        if (i > segs) { break; }
        let s0 = f32(i - 1) / f32(segs);
        let s1 = f32(i) / f32(segs);
        let curr = warpCurvePrimary(s1, loopPh);
        let res = raySegClosest(ro, rd, maxT, prev, curr);
        if (res.x < minD && res.z > 0.05) {
            minD = res.x;
            bestS = mix(s0, s1, res.y);
            bestT = res.z;
            bestP = ro + rd * res.z;
        }
        prev = curr;
    }

    let ribWidth = mix(0.068, 0.145, smoothstep(0.0, 0.85, bestS));
    if (minD < ribWidth * 5.2 && bestT < maxT) {
        let s = bestS;
        let coreD = minD / max(ribWidth, 0.01);
        let tipFade = smoothstep(0.0, 0.08, s) * smoothstep(1.0, 0.94, s);

        // Smooth flowing plasma texture along ribbon.
        let flow = fbm3(bestP * 2.4 - vec3f(0.0, u.time * 1.1, s * 3.0));
        let wispFlow = fbm3(bestP * 4.2 + vec3f(s * 5.0 - u.time * 1.8, 0.0, 2.3));

        // Silky deep cobalt plasma body + outer soft aura.
        let body = exp(-coreD * coreD * 2.2) * (0.78 + 0.42 * flow);
        let softAura = exp(-coreD * 1.15) * (0.28 + 0.52 * wispFlow);

        // Smooth crackling electric blue-white lightning spine along the arc.
        let crackle = (sin(s * 34.0 - loopPh * 2.0) * 0.45 +
                       sin(s * 67.0 + loopPh * 3.0) * 0.30 +
                       (wispFlow - 0.5) * 0.9) * 0.036;
        let bolt = exp(-pow((minD - abs(crackle)) / 0.018, 2.0)) * (0.7 + 0.3 * sin(s * 24.0 - loopPh * 2.0));

        // Cyan-turquoise inner energy peeling off into the portal.
        let cyanTrail = exp(-coreD * 1.35) * smoothstep(0.28, 0.88, s) * (0.45 + 0.55 * wispFlow);
        // Incandescent white-gold implosion slash near the portal entry.
        let slashFlash = smoothstep(0.68, 0.95, s);

        var ribCol = COL_COBALT * (body * 1.35 + softAura * 0.55);
        ribCol = ribCol + mix(COL_COBALT, COL_CORE, 0.80) * bolt * 1.75;
        ribCol = ribCol + COL_CYAN * cyanTrail * 0.85;
        ribCol = ribCol + mix(COL_CYAN, COL_CORE, 0.80) * body * slashFlash * (1.45 + 0.95 * openAmt);

        col = col + ribCol * tipFade;
        alpha = max(alpha, clamp((body + bolt * 0.7) * tipFade, 0.0, 1.0));
    }

    // 2. Secondary inward-spiraling cobalt/cyan counter-ribbon.
    if (!isReflection) {
        var minD2 = 1e5;
        var bestS2 = 0.0;
        var bestT2 = maxT;
        var prev2 = warpCurveSecondary(0.0, loopPh);
        let SEGS2: i32 = 14;
        for (var i: i32 = 1; i <= SEGS2; i = i + 1) {
            let s0 = f32(i - 1) / f32(SEGS2);
            let s1 = f32(i) / f32(SEGS2);
            let curr2 = warpCurveSecondary(s1, loopPh);
            let res2 = raySegClosest(ro, rd, maxT, prev2, curr2);
            if (res2.x < minD2 && res2.z > 0.05) {
                minD2 = res2.x;
                bestS2 = mix(s0, s1, res2.y);
                bestT2 = res2.z;
            }
            prev2 = curr2;
        }
        if (minD2 < 0.28 && bestT2 < maxT) {
            let w2 = mix(0.036, 0.068, bestS2);
            let body2 = exp(-pow(minD2 / w2, 2.0));
            let aura2 = exp(-minD2 / (w2 * 2.4)) * 0.3;
            let fade2 = smoothstep(0.0, 0.14, bestS2) * smoothstep(1.0, 0.86, bestS2);
            let c2 = mix(COL_COBALT, COL_CYAN, bestS2 * 0.85);
            col = col + c2 * (body2 * 0.95 + aura2) * fade2;
            alpha = max(alpha, body2 * fade2 * 0.5);
        }
    }

    return vec4f(col, alpha);
}

// -----------------------------------------------------------------------------
// Etched golden-white runic arrival rings & swirling cyan floor portal
// -----------------------------------------------------------------------------

fn evalFloorPortal(xz: vec2f, loopT: f32, loopPh: f32, openAmt: f32, emissiveScale: f32) -> vec3f {
    let r = length(xz);
    let ang = atan2(xz.y, xz.x);
    var col = vec3f(0.0);

    let pulse = 1.0 + 0.03 * sin(loopPh) + 0.05 * openAmt;
    let rs = r / pulse;

    // 1. Concentric glowing golden-white arrival rings.
    let ringInner = exp(-pow((rs - 0.86) / 0.028, 2.0));
    let ringMain = exp(-pow((rs - 1.04) / 0.038, 2.0));
    let ringOuter = exp(-pow((rs - 1.21) / 0.014, 2.0));
    let ringHalo = exp(-pow((rs - 0.96) / 0.14, 2.0)) * 0.30;

    // Expanding 3s shockwave ring.
    let waveR = 0.35 + loopT * 1.45;
    let waveFade = sin(loopT * PI);
    let ringWave = exp(-pow((r - waveR) / 0.030, 2.0)) * waveFade * (0.38 + 0.45 * openAmt);

    let shimmer = 0.84 + 0.16 * sin(ang * 6.0 - loopPh * 2.0) * sin(ang * 3.0 + loopPh);
    var ringCol = mix(COL_GOLD, COL_CORE, 0.48) * (ringMain * 1.40 + ringInner * 1.05 + ringOuter * 0.48) * shimmer;
    ringCol = ringCol + COL_GOLD * ringHalo * (0.65 + 0.35 * openAmt);
    ringCol = ringCol + mix(COL_CYAN, COL_CORE, 0.45) * ringWave * 0.72;
    col = col + ringCol;

    // 2. Swirling turquoise-cyan spatial vortex inside the rings.
    let innerMask = smoothstep(1.00, 0.72, rs);
    if (innerMask > 0.001) {
        let swirlAng = ang + 3.4 * exp(-rs * 1.5) - loopPh;
        let spiral1 = 0.5 + 0.5 * sin(swirlAng * 3.0 + rs * 16.0 - loopPh * 2.0);
        let spiral2 = 0.5 + 0.5 * sin(swirlAng * 5.0 - rs * 22.0 + loopPh);
        let vortexNoise = fbm2(vec2f(cos(swirlAng), sin(swirlAng)) * (2.2 + rs * 2.5) + vec2f(loopT * 1.5));
        let vortex = pow(spiral1 * 0.65 + spiral2 * 0.35, 1.65) * (0.50 + 0.65 * vortexNoise);

        var portalCol = mix(COL_COBALT, COL_CYAN, smoothstep(0.86, 0.18, rs));
        portalCol = mix(portalCol, COL_CORE, exp(-rs * rs * 10.0) * (0.50 + 0.35 * openAmt));
        col = col + portalCol * (0.16 + 0.82 * vortex) * innerMask * (0.85 + 0.35 * openAmt);

        // Fine golden stardust motes swirling inside the portal.
        let dustUV = rot2(-loopPh * 0.35) * xz * 14.0;
        let did = floor(dustUV);
        let df = fract(dustUV) - 0.5;
        let dh = hash12(did);
        if (dh > 0.78) {
            let off = (vec2f(hash12(did + 11.3), hash12(did + 27.9)) - 0.5) * 0.55;
            let sparkle = exp(-dot(df - off, df - off) * 95.0);
            let tw = 0.5 + 0.5 * sin(loopPh * 2.0 + dh * TAU * 3.0);
            col = col + mix(COL_GOLD, COL_CORE, 0.45) * sparkle * tw * innerMask * 1.15;
        }
    }

    // 3. Etched arcane runes arranged around the ring perimeter & outside tiles.
    if (r > 0.65 && r < 2.25) {
        let nRunes = 16.0;
        let aRot = ang + loopPh * 0.125;
        let sector = floor((aRot + PI) / TAU * nRunes);
        let segAng = (sector + 0.5) / nRunes * TAU - PI;
        let rPos = vec2f(cos(segAng), sin(segAng)) * (1.13 * pulse);
        let local = rot2(-segAng) * (xz - rPos) * 11.5;
        let dRune = sdRune(local, sector);
        let runeGlow = exp(-dRune * 24.0) * 0.90 + exp(-dRune * 7.5) * 0.20;
        col = col + mix(COL_GOLD, COL_CORE, 0.42) * runeGlow * 0.88;

        for (var i: i32 = 0; i < OUT_RUNES; i = i + 1) {
            let fi = f32(i);
            let oa = fi * 1.08 + 0.45;
            let orad = 1.42 + 0.26 * hash11(fi * 3.7 + 1.2);
            let op = vec2f(cos(oa), sin(oa)) * orad;
            let oloc = rot2(-oa + 0.3) * (xz - op) * 6.5;
            if (length(oloc) < 0.7) {
                let dOut = sdRune(oloc, fi + 1.0);
                let gOut = exp(-dOut * 22.0) * 0.80 + exp(-dOut * 6.5) * 0.18;
                col = col + mix(COL_GOLD, COL_CORE, 0.35) * gOut * 0.72;
            }
        }
    }

    // 4. Controlled spatial implosion focal flash at center.
    let coreFlash = exp(-r * r * 16.0) * (0.55 + 1.15 * openAmt);
    col = col + mix(COL_CYAN, COL_CORE, 0.68) * coreFlash;

    return col * emissiveScale;
}

// -----------------------------------------------------------------------------
// Tight-bounded 3D volumetric rising cyan column & implosion core
// -----------------------------------------------------------------------------

fn intersectSphere(ro: vec3f, rd: vec3f, center: vec3f, radius: f32) -> vec2f {
    let oc = ro - center;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - radius * radius;
    var h = b * b - c;
    if (h < 0.0) { return vec2f(1.0, -1.0); }
    h = sqrt(h);
    return vec2f(-b - h, -b + h);
}

fn evalVolumetricColumn(ro: vec3f, rd: vec3f, maxT: f32, loopPh: f32, openAmt: f32, isReflection: bool, fc: vec2f) -> vec4f {
    // Tight bounding sphere around the rising column & portal core.
    let hit = intersectSphere(ro, rd, vec3f(0.0, 1.55, 0.0), 2.15);
    if (hit.y < 0.0) { return vec4f(0.0); }

    let tStart = max(0.05, hit.x);
    let tEnd = min(maxT, hit.y);
    if (tEnd <= tStart) { return vec4f(0.0); }

    let steps = select(48, 18, isReflection);
    let dt = (tEnd - tStart) / f32(steps);
    // Smooth IGN dithering (no harsh random grain).
    let jitter = ign(fc) * 0.5;
    var t = tStart + dt * jitter;

    var accum = vec3f(0.0);
    var alpha = 0.0;

    for (var i: i32 = 0; i < 48; i = i + 1) {
        if (i >= steps) { break; }
        let p = ro + rd * t;

        if (p.y > 0.0 && p.y < 3.65) {
            let rXZ = length(p.xz);

            // Towering rising column of shimmering turquoise-cyan spatial wisps.
            let colRadius = mix(0.62, 0.30, smoothstep(0.0, 3.2, p.y));
            let colRadial = exp(-pow(rXZ / max(colRadius, 0.05), 2.0));
            let colVert = smoothstep(0.0, 0.14, p.y) * smoothstep(3.6, 0.55, p.y);
            if (colRadial * colVert > 0.015) {
                let twist = p.y * 2.1 - loopPh;
                let wp = vec3f(rot2(twist * 0.45) * p.xz * 2.5, p.y * 1.7 - u.time * 1.15);
                let n1 = fbm3(wp);
                let n2 = fbm3(wp * 1.9 + vec3f(0.0, -u.time * 1.8, 4.2));
                let wisp = smoothstep(0.36, 0.80, n1 * 0.65 + n2 * 0.35);

                let baseBurst = exp(-p.y * 2.6) * exp(-rXZ * rXZ * 4.5);
                let colDens = (wisp * colRadial * colVert * 0.72 + baseBurst * 0.62) * (0.82 + 0.45 * openAmt);

                var wispCol = mix(COL_COBALT, COL_CYAN, smoothstep(0.18, 0.72, n1 + baseBurst * 0.45));
                wispCol = mix(wispCol, COL_CORE, clamp(baseBurst * (0.42 + 0.38 * openAmt), 0.0, 0.78));

                accum = accum + wispCol * colDens * dt * 1.25;
                alpha = alpha + colDens * dt * 0.30;
            }

            // Central spatial implosion flash core.
            let corePos = vec3f(0.0, 0.18, 0.0);
            let dCore = length(p - corePos);
            if (dCore < 0.72) {
                let glow = exp(-dCore * dCore * 13.0) * (0.55 + 1.25 * openAmt);
                let cCore = mix(COL_CYAN, COL_CORE, exp(-dCore * 5.0));
                accum = accum + cCore * glow * dt * 1.45;
                alpha = alpha + glow * dt * 0.25;
            }
        }
        t = t + dt;
    }

    return vec4f(accum, clamp(alpha, 0.0, 1.0));
}

// -----------------------------------------------------------------------------
// Analytical floating bokeh light orbs, golden rune sparks & floating runes
// -----------------------------------------------------------------------------

fn evalParticlesAndBokeh(ro: vec3f, rd: vec3f, maxT: f32, loopT: f32, loopPh: f32, openAmt: f32, isReflection: bool) -> vec3f {
    var col = vec3f(0.0);

    // 1. Ascending cyan-turquoise & golden bokeh light orbs in the vertical column.
    let numOrbs = select(28, 10, isReflection);
    for (var i: i32 = 0; i < 28; i = i + 1) {
        if (i >= numOrbs) { break; }
        let fi = f32(i);
        let h1 = hash11(fi * 1.73 + 0.17);
        let h2 = hash11(fi * 3.19 + 2.41);
        let h3 = hash11(fi * 5.47 + 4.83);

        let life = fract(h1 + loopT);
        let fade = smoothstep(0.0, 0.12, life) * smoothstep(1.0, 0.82, life);

        let y = 0.16 + life * 3.45;
        let ang = h2 * TAU + life * (2.2 + h3 * 1.5) + loopPh * 0.25;
        let rad = (0.08 + 0.42 * h3) * mix(0.75, 1.18, life);
        let pos = vec3f(cos(ang) * rad, y, sin(ang) * rad);

        let toP = pos - ro;
        let proj = dot(toP, rd);
        if (proj > 0.1 && proj < maxT) {
            let d = length(toP - rd * proj);
            let orbR = mix(0.022, 0.066, pow(h2, 1.8));
            let disc = smoothstep(orbR * 1.15, orbR * 0.65, d);
            let halo = exp(-d * d / max(orbR * orbR * 7.0, 1e-5)) * 0.45;
            let orbCol = select(mix(COL_GOLD, COL_CORE, 0.40 * disc), mix(COL_CYAN, COL_CORE, 0.22 * disc), h3 > 0.30);
            let intensity = (1.10 + 0.45 * openAmt) * fade * (0.75 + 0.25 * sin(loopPh * 2.0 + fi * 2.1));
            col = col + orbCol * (disc * 1.35 + halo) * intensity;
        }
    }

    if (isReflection) { return col; }

    // 2. Golden stardust sparks trailing along the sweeping cobalt warp ribbon.
    for (var i: i32 = 0; i < NUM_SPARKS; i = i + 1) {
        let fi = f32(i);
        let h1 = hash11(fi * 2.31 + 7.1);
        let h2 = hash11(fi * 4.13 + 1.9);
        let h3 = hash11(fi * 6.71 + 3.3);

        let s = fract(h1 + loopT * 0.5);
        let fade = smoothstep(0.0, 0.1, s) * smoothstep(1.0, 0.88, s);
        let basePos = warpCurvePrimary(s, loopPh);
        let jitterPos = (vec3f(h2, h3, hash11(fi * 8.1 + 0.5)) - 0.5) * 0.44;
        let pos = basePos + jitterPos;

        let toP = pos - ro;
        let proj = dot(toP, rd);
        if (proj > 0.1 && proj < maxT) {
            let d = length(toP - rd * proj);
            let sp = exp(-d * d / 0.00050) * 1.35 + exp(-d * d / 0.0040) * 0.30;
            let tw = 0.55 + 0.45 * sin(loopPh * 3.0 + fi * 4.0);
            col = col + mix(COL_GOLD, COL_CORE, 0.42) * sp * tw * fade;
        }
    }

    // 3. Crisp floating golden arcane rune billboards along the ribbon & rising column.
    let camRight = normalize(cross(vec3f(0.0, 1.0, 0.0), rd));
    let camUp = cross(rd, camRight);
    for (var i: i32 = 0; i < NUM_RUNES; i = i + 1) {
        let fi = f32(i);
        var pos = vec3f(0.0);
        var scale = 0.0;
        var fade = 1.0;
        if (i < 7) {
            let s = (fi + 0.45) / 7.2;
            let cPos = warpCurvePrimary(s, loopPh);
            let outOff = 0.24 + 0.12 * sin(fi * 2.7 + loopPh);
            pos = cPos + vec3f(-outOff, 0.12 * cos(fi * 3.1 + loopPh), 0.1 * sin(fi * 1.9));
            scale = 0.13 + 0.04 * hash11(fi * 3.3);
        } else {
            let life = fract(hash11(fi * 2.9) + loopT);
            fade = smoothstep(0.0, 0.15, life) * smoothstep(1.0, 0.8, life);
            let ang = fi * 2.2 + loopPh * 0.4;
            pos = vec3f(cos(ang) * 0.38, 0.8 + life * 2.7, sin(ang) * 0.38);
            scale = 0.15;
        }

        let toP = pos - ro;
        let proj = dot(toP, rd);
        if (proj > 0.2 && proj < maxT) {
            let hitDelta = (ro + rd * proj) - pos;
            var uv = vec2f(dot(hitDelta, camRight), dot(hitDelta, camUp)) / scale;
            if (dot(uv, uv) < 0.64) {
                uv = rot2(0.18 * sin(loopPh + fi)) * uv;
                let dR = sdRune(uv, fi);
                let glyph = exp(-dR * 26.0) * 1.25 + exp(-dR * 7.5) * 0.24;
                col = col + mix(COL_GOLD, COL_CORE, 0.40) * glyph * fade;
            }
        }
    }

    return col;
}

// -----------------------------------------------------------------------------
// Environment sky / arena softbox reflections (deep obsidian contrast)
// -----------------------------------------------------------------------------

fn evalArenaEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let up = clamp(rd.y, 0.0, 1.0);
    // Deep obsidian arena ambient (#0B0E12 range after tone map + gamma).
    var sky = mix(COL_FLOOR * 0.12, vec3f(0.008, 0.014, 0.032), pow(up, 0.7));

    // Selective cool studio specular softboxes for crisp wet-tile highlights (without washing out).
    let keyDir = select(
        select(
            normalize(vec3f(0.58, 0.40, -0.70)),
            normalize(vec3f(-0.12, 0.24, -0.96)),
            lightMode == 3
        ),
        normalize(vec3f(0.86, 0.14, -0.46)),
        lightMode == 2
    );
    let specPanel = pow(max(dot(rd, keyDir), 0.0), select(18.0, 22.0, lightMode == 2));
    let sidePanel = pow(max(dot(rd, normalize(vec3f(-0.74, 0.22, -0.63))), 0.0), 20.0);

    let panelTint = select(
        select(
            vec3f(0.42, 0.58, 0.85),
            mix(COL_CYAN, vec3f(0.70, 0.85, 1.0), 0.55),
            lightMode == 3
        ),
        vec3f(0.55),
        lightMode == 1
    );
    let panelGain = select(0.26, 0.38, lightMode == 3);
    sky = sky + panelTint * (specPanel * panelGain + sidePanel * 0.14);

    if (lightMode == 1) {
        let l = dot(sky, vec3f(0.299, 0.587, 0.114));
        return vec3f(max(l, 0.045));
    }
    return sky;
}

// -----------------------------------------------------------------------------
// ACES filmic tone mapping
// -----------------------------------------------------------------------------

fn acesToneMap(x_in: vec3f) -> vec3f {
    let x = max(x_in, vec3f(0.0));
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + e, vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

// -----------------------------------------------------------------------------
// Main
// -----------------------------------------------------------------------------

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = max(u.res, vec2f(1.0));
    let uv = (fc - 0.5 * res) / res.y;

    let loopT = fract(u.time / 3.0);
    let loopPh = loopT * TAU;
    let openAmt = clamp(u.open, 0.0, 1.0);
    let emissiveScale = select(1.0, 0.12, u.light_mode == 1);

    // Camera setup (Hero 3/4 view vs ~2.5x Macro close-up).
    let ro = select(vec3f(0.32, 3.05, 4.95), vec3f(0.24, 1.28, 2.02), u.cam_mode == 1);
    let ta = select(vec3f(-0.14, 0.86, 0.02), vec3f(-0.04, 0.20, 0.05), u.cam_mode == 1);
    let fl = select(2.02, 2.25, u.cam_mode == 1);

    let fwd = normalize(ta - ro);
    let right = normalize(cross(vec3f(0.0, 1.0, 0.0), fwd));
    let up = cross(fwd, right);
    let rd = normalize(fwd * fl + right * uv.x + up * uv.y);

    // Background obsidian arena environment.
    var col = evalArenaEnv(rd, u.light_mode);
    var hitT = 16.0;

    // Intersect dark wet tiled obsidian arena floor (y = 0).
    if (rd.y < -0.001) {
        let tFloor = -ro.y / rd.y;
        if (tFloor > 0.0 && tFloor < hitT) {
            hitT = tFloor;
            let p = ro + rd * tFloor;

            let ft = floorTileHeight(p.xz);
            let groutMask = ft.groutMask;
            let puddleMask = ft.puddleMask;
            let tileId = ft.tileId;
            let N = calcFloorNormal(p);
            let V = -rd;
            let NoV = max(dot(N, V), 0.001);

            // Deep dark wet obsidian tile material.
            var baseAlbedo = COL_FLOOR * 0.22 * mix(0.76, 1.24, tileId) * (1.0 - 0.62 * groutMask);
            if (u.light_mode == 1) {
                baseAlbedo = vec3f(mix(0.11, 0.20, tileId) * (1.0 - 0.55 * groutMask));
            }
            var roughness = mix(0.26, 0.042, puddleMask);
            roughness = mix(roughness, 0.72, groutMask);
            let F0 = mix(0.04, 0.13, puddleMask);
            let fresnel = F0 + (1.0 - F0) * pow(1.0 - NoV, 4.8);

            // Key / Grazing / Backlit directional light.
            let lightDir = select(
                select(
                    normalize(vec3f(0.55, 0.48, -0.68)),
                    normalize(vec3f(-0.12, 0.24, -0.96)),
                    u.light_mode == 3
                ),
                normalize(vec3f(0.88, 0.16, -0.44)),
                u.light_mode == 2
            );
            let lightCol = select(
                select(
                    select(
                        vec3f(0.45, 0.62, 0.95) * 0.55,
                        mix(COL_CYAN, vec3f(0.80, 0.92, 1.0), 0.5) * 0.85,
                        u.light_mode == 3
                    ),
                    vec3f(0.85, 0.98, 1.25) * 1.15,
                    u.light_mode == 2
                ),
                vec3f(0.95),
                u.light_mode == 1
            );

            let H = normalize(lightDir + V);
            let NoL = max(dot(N, lightDir), 0.0);
            let NoH = max(dot(N, H), 0.0);
            let a2 = max(roughness * roughness, 0.002);
            let denom = NoH * NoH * (a2 - 1.0) + 1.0;
            let D = a2 / max(PI * denom * denom, 1e-4);
            let spec = D * fresnel * 0.18;

            var floorCol = baseAlbedo * (0.24 + 0.65 * NoL * lightCol) + lightCol * spec * NoL;

            // Environment specular reflection across wet tiles.
            let R = reflect(rd, N);
            let envRefl = evalArenaEnv(R, u.light_mode);
            floorCol = floorCol + envRefl * fresnel * mix(0.32, 0.95, puddleMask) * (1.0 - 0.78 * groutMask);

            // Analytical local illumination on wet floor from the arcane burst & rings.
            let rCenter = length(p.xz);
            let portalFalloff = 1.0 / (1.0 + rCenter * rCenter * 1.15);
            let localLight = mix(COL_CYAN, COL_GOLD, smoothstep(0.45, 1.15, rCenter)) * portalFalloff * (0.36 + 0.28 * openAmt);
            let toCore = normalize(vec3f(0.0, 0.45, 0.0) - p);
            let Hc = normalize(toCore + V);
            let specCore = pow(max(dot(N, Hc), 0.0), mix(24.0, 110.0, puddleMask));
            floorCol = floorCol + (baseAlbedo * 1.8 + vec3f(0.14) * specCore * fresnel) * localLight * emissiveScale;

            // Etched golden-white runic arrival rings & swirling cyan portal on floor.
            let portalEmit = evalFloorPortal(p.xz, loopT, loopPh, openAmt, emissiveScale);
            floorCol = floorCol + portalEmit * (1.0 - 0.35 * groutMask);

            // True wet-tile reflection of the 3D teleport column, smooth cobalt ribbon & bokeh orbs.
            if (rCenter < 4.5 && groutMask < 0.85) {
                let reflOri = p + N * 0.015;
                let reflRib = evalAnalyticRibbons(reflOri, R, 7.5, loopPh, openAmt, true);
                let reflCol = evalVolumetricColumn(reflOri, R, 7.5, loopPh, openAmt, true, fc);
                let reflOrbs = evalParticlesAndBokeh(reflOri, R, 7.5, loopT, loopPh, openAmt, true);
                let reflStrength = mix(0.24, 0.88, puddleMask) * (0.32 + 0.68 * fresnel) * (1.0 - groutMask);
                floorCol = floorCol + (reflRib.rgb * 0.80 + reflCol.rgb * 0.75 + reflOrbs * 0.72) * reflStrength * emissiveScale;
            }

            // Subtle dark horizon blend.
            let fog = 1.0 - exp(-tFloor * tFloor * 0.006);
            col = mix(floorCol, evalArenaEnv(vec3f(rd.x, 0.02, rd.z), u.light_mode), fog);
        }
    }

    // Direct 3D analytic smooth cobalt warp ribbons + volumetric cyan column + bokeh/sparks.
    let ribbons = evalAnalyticRibbons(ro, rd, hitT, loopPh, openAmt, false);
    let column = evalVolumetricColumn(ro, rd, hitT, loopPh, openAmt, false, fc);
    let particles = evalParticlesAndBokeh(ro, rd, hitT, loopT, loopPh, openAmt, false);

    if (u.light_mode == 1) {
        // Pure neutral grayscale with emission muted.
        let vAlpha = clamp(max(ribbons.a * 0.45, column.a * 0.32), 0.0, 0.48);
        let vLuma = dot(ribbons.rgb + column.rgb + particles * 0.3, vec3f(0.299, 0.587, 0.114));
        col = mix(col, vec3f(0.36), vAlpha) + vec3f(vLuma * 0.10);
        let finalLuma = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(finalLuma);
    } else {
        col = col + (ribbons.rgb + column.rgb + particles) * emissiveScale;
    }

    // Gentle cinematic vignette.
    let vig = 1.0 - 0.20 * dot(uv, uv);
    col = col * clamp(vig, 0.74, 1.0);

    // ACES filmic tone mapping + gamma correction.
    col = acesToneMap(col * 0.92);
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
    // Deep obsidian floor lift (~lum 8-12/255, guarantees <2% pure black).
    col = max(col, select(vec3f(0.024, 0.030, 0.044), vec3f(0.032), u.light_mode == 1));

    return vec4f(col, 1.0);
}
