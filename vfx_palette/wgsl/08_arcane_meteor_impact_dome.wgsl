// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md
// 08 arcane meteor impact dome: a craggy dark obsidian arcane meteor embedded at
// the center of a dark wet tiled obsidian arena floor, enclosed in a translucent
// hemispherical refractive cyan-cobalt shockwave dome with Fresnel rim highlight,
// concentric glowing white-cyan and cobalt ground plasma shock rings, and rising
// golden ember sparks.
// Ported from vfx_palette/lib/08_arcane_meteor_impact_dome.glsl.
//
// Hash adapted from David Hoskins, Hash without Sine. ACES filmic tonemapping
// adapted from Krzysztof Narkowicz / Stephen Hill. See THIRD_PARTY_NOTICES.md.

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
const TAU: f32 = 6.28318530718;

// Locked Unified Arcane Palette
const PAL_OBSIDIAN: vec3f = vec3f(0.03, 0.05, 0.12);
const PAL_COBALT: vec3f = vec3f(0.08, 0.32, 0.98);
const PAL_CYAN: vec3f = vec3f(0.10, 0.85, 1.00);
const PAL_GOLD: vec3f = vec3f(1.00, 0.68, 0.18);
const PAL_WHITE_GOLD: vec3f = vec3f(1.00, 0.96, 0.86);

// ============================================================================
// Hashing & Procedural Noise
// ============================================================================
fn hash11(p_in: f32) -> f32 {
    var p = fract(p_in * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + vec3f(33.33)));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yzx + vec3f(33.33)));
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn hash33(p3_in: vec3f) -> vec3f {
    var p3 = fract(p3_in * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yxz + vec3f(33.33)));
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

fn noise2D(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (vec2f(3.0) - 2.0 * f);
    let a = hash12(i + vec2f(0.0, 0.0));
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn noise3D(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (vec3f(3.0) - 2.0 * f);

    let n000 = hash12(i.xy + vec2f(0.0, 0.0) + vec2f(i.z * 17.13));
    let n100 = hash12(i.xy + vec2f(1.0, 0.0) + vec2f(i.z * 17.13));
    let n010 = hash12(i.xy + vec2f(0.0, 1.0) + vec2f(i.z * 17.13));
    let n110 = hash12(i.xy + vec2f(1.0, 1.0) + vec2f(i.z * 17.13));

    let n001 = hash12(i.xy + vec2f(0.0, 0.0) + vec2f((i.z + 1.0) * 17.13));
    let n101 = hash12(i.xy + vec2f(1.0, 0.0) + vec2f((i.z + 1.0) * 17.13));
    let n011 = hash12(i.xy + vec2f(0.0, 1.0) + vec2f((i.z + 1.0) * 17.13));
    let n111 = hash12(i.xy + vec2f(1.0, 1.0) + vec2f((i.z + 1.0) * 17.13));

    let nx00 = mix(n000, n100, uu.x);
    let nx10 = mix(n010, n110, uu.x);
    let nx01 = mix(n001, n101, uu.x);
    let nx11 = mix(n011, n111, uu.x);

    return mix(mix(nx00, nx10, uu.y), mix(nx01, nx11, uu.y), uu.z);
}

fn fbm2(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let rot = mat2x2f(0.80, 0.60, -0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise2D(p);
        p = rot * p * 2.03 + vec2f(11.7, 5.3);
        a = a * 0.5;
    }
    return v;
}

fn fbm3(p_in: vec3f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise3D(p);
        p = p * 2.04 + vec3f(7.3, 13.1, 5.7);
        a = a * 0.5;
    }
    return v;
}

// 3D Voronoi returning (F1, F2 - F1) for meteor craters and arcane cracks
fn voronoi3D(x: vec3f) -> vec2f {
    let n = floor(x);
    let f = fract(x);
    var f1 = 8.0;
    var f2 = 8.0;
    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let o = hash33(n + g);
                let r = g + o - f;
                let d = dot(r, r);
                if (d < f1) {
                    f2 = f1;
                    f1 = d;
                } else if (d < f2) {
                    f2 = d;
                }
            }
        }
    }
    let s1 = sqrt(max(0.0, f1));
    let s2 = sqrt(max(0.0, f2));
    return vec2f(s1, s2 - s1);
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let d = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - d * d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * i - (eta * d + sqrt(k)) * n;
}

// ============================================================================
// Scene Parameters (3s Seamless Loop + uOpen 0..1)
// ============================================================================
fn getLoopPhase() -> f32 {
    return fract(u.time / 3.0);
}

fn getOpenAmount() -> f32 {
    return clamp(u.open, 0.0, 1.0);
}

fn getDomeRadius(openAmt: f32, phase: f32) -> f32 {
    let pulse = 0.025 * sin(phase * TAU);
    return mix(1.08, 1.34, openAmt) + pulse;
}

fn getMeteorCenter(phase: f32) -> vec3f {
    return vec3f(0.0, 0.44 + 0.015 * sin(phase * TAU), 0.0);
}

// ============================================================================
// Meteor & Orbiting Obsidian Debris SDF
// ============================================================================
struct DispResult {
    d: f32,
    crackMask: f32,
};

fn meteorDisp(dir: vec3f) -> DispResult {
    // Macro craggy asteroid facets
    let macroN = fbm3(dir * 2.6 + vec3f(1.2, 3.4, 2.1));
    // Crater field via 3D Voronoi
    let vor1 = voronoi3D(dir * 3.8 + vec3f(0.7, 1.3, 2.5));
    let vor2 = voronoi3D(dir * 7.5 + vec3f(4.1, 2.2, 0.9));

    // Bowl-shaped craters with subtle raised rims
    let dc1 = (vor1.x - 0.36) * 8.0;
    let crater1 = smoothstep(0.05, 0.42, vor1.x) - 0.18 * exp(-(dc1 * dc1));
    let crater2 = smoothstep(0.04, 0.36, vor2.x);

    // Craggy obsidian micro-detail
    let crag = fbm3(dir * 8.2 + vec3f(2.0));

    // Sharp glowing arcane crack network along Voronoi edges
    var crackMask = smoothstep(0.095, 0.015, vor1.y) * smoothstep(0.35, 0.72, macroN);
    crackMask = crackMask + 0.55 * smoothstep(0.07, 0.01, vor2.y) * smoothstep(0.45, 0.80, crag);
    crackMask = clamp(crackMask, 0.0, 1.0);

    var d = 0.0;
    d = d + (macroN - 0.5) * 0.085;
    d = d + (crater1 - 0.65) * 0.055;
    d = d + (crater2 - 0.65) * 0.024;
    d = d + (crag - 0.5) * 0.022;
    return DispResult(d, crackMask);
}

struct MapResult {
    d: f32,
    matID: f32,
    crackMask: f32,
};

fn mapScene(p: vec3f, phase: f32) -> MapResult {
    let mc = getMeteorCenter(phase);
    let q0 = p - mc;
    // Slight static heroic orientation
    let qxz = rot2(0.35) * q0.xz;
    let q = vec3f(qxz.x, q0.y, qxz.y);
    let r = length(q);
    let dir = q / max(r, 1e-4);

    var cm = 0.0;
    var disp = 0.0;
    // Only evaluate expensive displacement near the meteor shell
    if (r < 0.72) {
        let md = meteorDisp(dir);
        disp = md.d;
        cm = md.crackMask;
    }
    let dMeteor = (r - (0.435 + disp)) * 0.78;
    var res = vec2f(dMeteor, 1.0); // matID 1 = meteor
    var crackMask = cm;

    // 3 small levitating obsidian debris pebbles inside the dome
    let a0 = phase * TAU;
    let p1 = vec3f(-0.62, 0.68 + 0.04 * sin(a0), 0.14);
    let p2 = vec3f(0.42, 0.86 + 0.03 * cos(a0), -0.32);
    let p3 = vec3f(-0.24, 0.96 + 0.03 * sin(a0 + 2.1), -0.45);

    let d1v = p - p1;
    let d1 = length(d1v) - (0.062 + 0.014 * (noise3D(d1v * 22.0) - 0.5));
    if (d1 < res.x) { res = vec2f(d1, 2.0); crackMask = 0.0; }

    let d2v = p - p2;
    let d2 = length(d2v) - (0.042 + 0.010 * (noise3D(d2v * 26.0) - 0.5));
    if (d2 < res.x) { res = vec2f(d2, 2.0); crackMask = 0.0; }

    let d3v = p - p3;
    let d3 = length(d3v) - (0.034 + 0.008 * (noise3D(d3v * 30.0) - 0.5));
    if (d3 < res.x) { res = vec2f(d3, 2.0); crackMask = 0.0; }

    return MapResult(res.x, res.y, crackMask);
}

fn mapDist(p: vec3f, phase: f32) -> f32 {
    return mapScene(p, phase).d;
}

// Unit-weight tetrahedral normal (exact contract)
fn calcNormal(p: vec3f, phase: f32) -> vec3f {
    let h = 0.0018;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapDist(p + k.xyy * h, phase) +
        k.yyx * mapDist(p + k.yyx * h, phase) +
        k.yxy * mapDist(p + k.yxy * h, phase) +
        k.xxx * mapDist(p + k.xxx * h, phase)
    );
}

// ============================================================================
// Analytic Intersections
// ============================================================================
fn intersectSphere(ro: vec3f, rd: vec3f, center: vec3f, radius: f32) -> vec2f {
    let oc = ro - center;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - radius * radius;
    var h = b * b - c;
    if (h < 0.0) { return vec2f(-1.0); }
    h = sqrt(h);
    return vec2f(-b - h, -b + h);
}

// ============================================================================
// Wet Tiled Obsidian Floor Surface Properties
// ============================================================================
struct FloorMat {
    albedo: vec3f,
    normal: vec3f,
    roughness: f32,
    grout: f32,
    wetness: f32,
};

fn evalObsidianFloor(xz: vec2f) -> FloorMat {
    // Rotate tile grid ~28 deg for dramatic arena perspective
    let p = rot2(0.49) * xz;
    let tileSize = 1.25;
    let gp = p / tileSize;
    let id = floor(gp);
    let f = fract(gp) - vec2f(0.5);

    // Beveled grout lines between large obsidian slabs
    let edgeDist = vec2f(0.5) - abs(f);
    let minEdge = min(edgeDist.x, edgeDist.y);
    let grout = 1.0 - smoothstep(0.008, 0.024, minEdge);

    // Per-tile slight tonal & tilt variation
    let tileHash = hash12(id);
    let tileTilt = (hash22(id + vec2f(13.7)) - vec2f(0.5)) * 0.018;

    // Wetness puddles & damp micro-stone texture
    let puddleNoise = fbm2(p * 0.65 + vec2f(3.1, 1.7));
    let microNoise = fbm2(p * 5.2 + vec2f(tileHash * 17.0));
    let fineNoise = noise2D(p * 18.0 + vec2f(tileHash * 7.0));

    let wetness = smoothstep(0.36, 0.66, puddleNoise) * (1.0 - grout);
    var roughness = mix(0.28, 0.045, wetness);
    roughness = mix(roughness, 0.65, grout);
    roughness = roughness + (microNoise - 0.5) * 0.06 * (1.0 - wetness * 0.7);
    roughness = clamp(roughness, 0.035, 0.78);

    // Micro-bump + tile bevel normal
    let eps = 0.012;
    let h0 = fbm2(p * 6.5) * 0.65 + noise2D(p * 20.0) * 0.35;
    let hx = fbm2((p + vec2f(eps, 0.0)) * 6.5) * 0.65 + noise2D((p + vec2f(eps, 0.0)) * 20.0) * 0.35;
    let hz = fbm2((p + vec2f(0.0, eps)) * 6.5) * 0.65 + noise2D((p + vec2f(0.0, eps)) * 20.0) * 0.35;

    // Flatten bump inside wet puddles for crisp mirror-like reflections
    let bumpAmp = mix(0.042, 0.007, wetness);
    let grad = vec2f(hx - h0, hz - h0) / eps * bumpAmp;

    // Bevel slope right next to grout seams
    var bevel = vec2f(0.0);
    let bZone = smoothstep(0.045, 0.012, minEdge) * (1.0 - grout);
    if (edgeDist.x < edgeDist.y) {
        bevel = vec2f(sign(f.x) * bZone * 0.22, bevel.y);
    } else {
        bevel = vec2f(bevel.x, sign(f.y) * bZone * 0.22);
    }

    let totalSlope = rot2(-0.49) * (grad + bevel + tileTilt);
    let n = normalize(vec3f(-totalSlope.x, 1.0, -totalSlope.y));

    var baseCol = PAL_OBSIDIAN * (0.85 + 0.35 * tileHash + 0.18 * (microNoise - 0.5) + 0.08 * fineNoise);
    baseCol = baseCol * mix(1.0, 0.45, grout);
    // Wet darkening
    baseCol = baseCol * mix(1.0, 0.78, wetness);

    return FloorMat(baseCol, n, roughness, grout, wetness);
}

// ============================================================================
// Concentric Ground Plasma Shock Rings & Electric Filaments
// ============================================================================
fn evalGroundShockRings(xz: vec2f, domeR: f32, phase: f32, openAmt: f32) -> vec3f {
    let r = length(xz);
    let ang = atan2(xz.y, xz.x);

    // Subtle organic wave warp on the shock rings
    let warp = 0.016 * sin(ang * 7.0 + phase * TAU) + 0.010 * (noise2D(xz * 3.5) - 0.5);
    let rw = r + warp;

    var col = vec3f(0.0);

    // 1. Intense white-cyan impact core directly under the meteor
    let corePower = mix(0.85, 1.35, openAmt);
    let core = exp(-r * r * 6.8) * 3.4 * corePower;
    let coreHalo = exp(-r * r * 1.9) * 1.05 * corePower;
    col = col + mix(PAL_CYAN, PAL_WHITE_GOLD, 0.72) * core;
    col = col + PAL_CYAN * coreHalo;

    // 2. Radiating electric crackle tendrils from the impact core
    let radialNoise = noise2D(vec2f(ang * 6.5, r * 4.5 - phase * 6.0));
    let arc1 = abs(sin(ang * 9.0 + fbm2(vec2f(ang * 3.0, r * 3.5 - phase * 3.0)) * 5.2));
    let filaments = pow(clamp(1.0 - arc1, 0.0, 1.0), 10.0);
    let filMask = smoothstep(0.12, 0.32, r) * smoothstep(domeR * 1.55, 0.45, r);
    col = col + mix(PAL_COBALT, PAL_CYAN, 0.65 + 0.35 * radialNoise) * filaments * filMask * (1.8 + 0.9 * openAmt);

    // 3. Tight inner concentric cyan-white rings inside the dome footprint
    for (var i: i32 = 0; i < 4; i = i + 1) {
        let fi = f32(i);
        let t = fract(phase + fi * 0.25);
        let ringR = mix(0.42, domeR * 0.96, t);
        let dist = abs(rw - ringR);
        let sharpness = exp(-dist * dist * 1600.0);
        let glow = exp(-dist * dist * 140.0);
        let fade = smoothstep(0.0, 0.15, t) * smoothstep(1.0, 0.85, t);
        let azMod = 0.75 + 0.25 * sin(ang * 5.0 + fi * 2.1 - phase * TAU);
        col = col + mix(PAL_CYAN, vec3f(0.85, 0.97, 1.0), 0.55) * (sharpness * 1.45 + glow * 0.38) * fade * azMod;
    }

    // 4. Blazing dome-base contact plasma seam right at r = domeR
    let dBase = abs(rw - domeR);
    let baseCore = exp(-dBase * dBase * 680.0);
    let baseHalo = exp(-dBase * dBase * 45.0);
    let baseCrackle = 0.82 + 0.28 * noise2D(vec2f(ang * 12.0, phase * 18.0));
    col = col + mix(PAL_CYAN, PAL_WHITE_GOLD, 0.68) * baseCore * 3.2 * baseCrackle * (0.85 + 0.35 * openAmt);
    col = col + mix(PAL_COBALT, PAL_CYAN, 0.72) * baseHalo * 1.15 * (0.85 + 0.35 * openAmt);

    // 5. Expanding outer shockwave rings racing across the wet obsidian tiles
    let maxOuter = mix(2.25, 2.85, openAmt);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        let fi = f32(i);
        let t = fract(phase + fi / 3.0);
        // Ease-out radial expansion
        let ease = 1.0 - pow(1.0 - t, 1.75);
        let ringR = mix(domeR * 1.02, maxOuter, ease);
        let dist = abs(rw - ringR);
        let line = exp(-dist * dist * 950.0);
        let halo = exp(-dist * dist * 75.0);
        let fade = smoothstep(0.0, 0.12, t) * smoothstep(1.0, 0.18, t);
        // Transition from bright cyan near dome to deep electric cobalt further out
        let ringCol = mix(PAL_CYAN, PAL_COBALT, smoothstep(0.15, 0.85, t));
        let coreCol = mix(vec3f(0.75, 0.96, 1.0), PAL_CYAN, t);
        col = col + (coreCol * line * 1.75 + ringCol * halo * 0.52) * fade * (0.8 + 0.4 * openAmt);
    }

    // 6. Outer secondary cobalt electric arc ring
    let outerR = domeR * 1.52 + 0.06 * sin(phase * TAU);
    let dOuter = abs(rw - outerR);
    let outerLine = exp(-dOuter * dOuter * 520.0);
    let outerGlow = exp(-dOuter * dOuter * 40.0);
    let arcBreak = 0.55 + 0.45 * noise2D(vec2f(ang * 8.0 - phase * TAU, 2.3));
    col = col + mix(PAL_COBALT, PAL_CYAN, 0.45) * (outerLine * 1.1 + outerGlow * 0.32) * arcBreak;

    return col;
}

// ============================================================================
// Arena Environment Skylight & Softbox Reflection
// ============================================================================
fn evalArenaEnv(rd: vec3f, lightModeF: f32, keyDir: vec3f) -> vec3f {
    let y = clamp(rd.y, 0.0, 1.0);
    // Rich dark midnight-blue arena studio backdrop (never crushed pure black)
    let skyLow = PAL_OBSIDIAN * 0.72;
    let skyHigh = vec3f(0.04, 0.08, 0.19);
    var env = mix(skyLow, skyHigh, pow(y, 0.65));

    // Broad cool studio overhead skylight reflection (creates glossy wet-tile sheen)
    let softboxDir1 = normalize(vec3f(0.42, 0.62, -0.66));
    let sb1 = smoothstep(0.74, 0.96, dot(rd, softboxDir1));
    env = env + vec3f(0.24, 0.36, 0.56) * sb1 * 1.45;

    let softboxDir2 = normalize(vec3f(-0.55, 0.48, 0.68));
    let sb2 = smoothstep(0.78, 0.97, dot(rd, softboxDir2));
    env = env + vec3f(0.16, 0.28, 0.48) * sb2 * 0.95;

    // Key light specular glint
    let keySpec = pow(max(0.0, dot(rd, keyDir)), 28.0);
    env = env + vec3f(0.55, 0.72, 0.95) * keySpec * 0.85;

    if (lightModeF > 0.5 && lightModeF < 1.5) {
        let lum = dot(env, vec3f(0.299, 0.587, 0.114));
        env = vec3f(max(lum, 0.055));
    }
    return env;
}

// ============================================================================
// Lighting Setup by uLightMode
// ============================================================================
struct Lighting {
    keyDir: vec3f,
    keyCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    emScale: f32,
    neutralGray: bool,
};

fn getLighting() -> Lighting {
    let neutralGray = (u.light_mode == 1);
    let emScale = select(1.0, 0.04, neutralGray);

    var keyDir = vec3f(0.0);
    var keyCol = vec3f(0.0);
    var rimDir = vec3f(0.0);
    var rimCol = vec3f(0.0);

    if (u.light_mode == 1) {
        // Pure neutral grayscale with emission muted
        keyDir = normalize(vec3f(0.55, 0.78, 0.30));
        keyCol = vec3f(1.15);
        rimDir = normalize(vec3f(-0.60, 0.45, -0.66));
        rimCol = vec3f(0.45);
    } else if (u.light_mode == 2) {
        // Grazing low-angle raking light
        keyDir = normalize(vec3f(0.88, 0.22, 0.42));
        keyCol = vec3f(1.25, 1.38, 1.65);
        rimDir = normalize(vec3f(-0.82, 0.20, -0.54));
        rimCol = vec3f(0.35, 0.75, 1.15);
    } else if (u.light_mode == 3) {
        // Dramatic backlit silhouette
        keyDir = normalize(vec3f(-0.22, 0.35, -0.91));
        keyCol = vec3f(0.75, 1.25, 1.85);
        rimDir = normalize(vec3f(0.40, 0.55, -0.73));
        rimCol = vec3f(1.15, 1.45, 1.75);
    } else {
        // 0: Hero Pixar/DreamWorks lighting
        keyDir = normalize(vec3f(0.52, 0.76, 0.38));
        keyCol = vec3f(0.95, 1.12, 1.42);
        rimDir = normalize(vec3f(-0.58, 0.48, -0.66));
        rimCol = vec3f(0.35, 0.75, 1.25);
    }

    return Lighting(keyDir, keyCol, rimDir, rimCol, emScale, neutralGray);
}

// ============================================================================
// Shade Solid Scene (Meteor, Debris, Wet Obsidian Floor)
// ============================================================================
struct SolidResult {
    col: vec3f,
    hitDist: f32,
};

fn shadeSolid(
    ro: vec3f, rd: vec3f, phase: f32, openAmt: f32, domeR: f32,
    keyDir: vec3f, keyCol: vec3f, rimDir: vec3f, rimCol: vec3f,
    emScale: f32, neutralGray: bool
) -> SolidResult {
    var hitDist = 1e5;

    // 1. Floor analytic intersection (y = 0)
    var tFloor = -1.0;
    if (rd.y < -1e-4) {
        let tf = -ro.y / rd.y;
        if (tf > 0.0 && tf < 45.0) {
            tFloor = tf;
        }
    }

    // 2. Raymarch meteor & levitating debris inside bounding sphere
    let bound = intersectSphere(ro, rd, vec3f(0.0, 0.60, 0.0), 1.15);
    var tSolid = -1.0;
    var matID = 0.0;
    var crackMask = 0.0;

    if (bound.y > 0.0) {
        var t = max(0.02, bound.x);
        let tEnd = min(bound.y, select(20.0, tFloor, tFloor > 0.0));
        for (var i: i32 = 0; i < 64; i = i + 1) {
            let p = ro + rd * t;
            let mres = mapScene(p, phase);
            if (mres.d < 0.0014) {
                tSolid = t;
                matID = mres.matID;
                crackMask = mres.crackMask;
                break;
            }
            t = t + max(mres.d, 0.004);
            if (t > tEnd) { break; }
        }
    }

    // Determine closest opaque hit
    if (tSolid > 0.0 && (tFloor < 0.0 || tSolid < tFloor)) {
        // --- METEOR / DEBRIS SHADING ---
        hitDist = tSolid;
        let p = ro + rd * tSolid;
        let n = calcNormal(p, phase);
        let v = -rd;

        // Craggy obsidian-basalt albedo
        let rockVar = fbm3(p * 6.5);
        var albedo = mix(vec3f(0.045, 0.055, 0.085), vec3f(0.11, 0.13, 0.18), rockVar);
        if (neutralGray) {
            albedo = vec3f(mix(0.20, 0.42, rockVar));
        }

        // Approximate ambient occlusion in crater crevices
        let ao = clamp(0.5 + 0.5 * mapDist(p + n * 0.045, phase) / 0.045, 0.22, 1.0);

        // Key light (GGX-like specular + wrapped diffuse)
        let ndl = max(0.0, dot(n, keyDir));
        let h = normalize(keyDir + v);
        let ndh = max(0.0, dot(n, h));
        let rough = mix(0.58, 0.34, rockVar);
        let specPow = mix(12.0, 48.0, 1.0 - rough);
        let spec = pow(ndh, specPow) * (0.28 + 0.35 * (1.0 - rough));

        var col = albedo * keyCol * (ndl * 0.95 + 0.06) * ao;
        col = col + keyCol * spec * ndl * ao;

        // Rim light
        let ndr = max(0.0, dot(n, rimDir));
        let fres = pow(clamp(1.0 - max(0.0, dot(n, v)), 0.0, 1.0), 3.2);
        col = col + albedo * rimCol * ndr * 0.45 * ao;
        col = col + rimCol * fres * 0.32;

        // Ambient sky bounce
        let skyAmb = select(vec3f(0.05, 0.09, 0.18), vec3f(0.14), neutralGray);
        col = col + albedo * skyAmb * (0.5 + 0.5 * n.y) * ao;

        // Strong upward cyan-white impact core bounce light on underside of meteor
        let toCore = vec3f(0.0, 0.02, 0.0) - p;
        let coreDist = length(toCore);
        let coreDir = toCore / max(coreDist, 1e-4);
        let coreAtten = 1.0 / (0.25 + coreDist * coreDist * 2.4);
        let coreNdl = clamp(dot(n, coreDir) * 0.7 + 0.35, 0.0, 1.0);
        let coreLightCol = select(mix(PAL_COBALT, PAL_CYAN, 0.65), vec3f(0.25), neutralGray);
        col = col + (albedo * 1.4 + vec3f(0.15) * fres) * coreLightCol * coreNdl * coreAtten * (1.5 + 0.7 * openAmt) * mix(0.25, 1.0, emScale);

        // Dome cyan-cobalt ambient wrap
        if (!neutralGray) {
            col = col + mix(PAL_COBALT, PAL_CYAN, 0.45) * fres * 0.55 * emScale;
        }

        // Glowing arcane meteor cracks & golden ember pores driven by uOpen
        if (matID < 1.5 && emScale > 0.05) {
            let crackGlow = crackMask * mix(0.25, 1.85, openAmt);
            let pulse = 0.85 + 0.15 * sin(phase * TAU + p.y * 6.0);
            // Hotter near bottom (cyan-white) and golden-amber on upper facets
            let heightBlend = smoothstep(0.18, 0.68, p.y);
            let crackCol = mix(PAL_CYAN, PAL_GOLD, heightBlend);
            col = col + crackCol * crackGlow * pulse * emScale;

            // Tiny hot golden ember spots embedded on the meteor surface
            let spotNoise = noise3D(p * 14.0 + vec3f(2.3));
            let emberDot = smoothstep(0.84, 0.95, spotNoise) * smoothstep(0.25, 0.75, p.y);
            col = col + PAL_WHITE_GOLD * emberDot * (0.8 + 1.2 * openAmt) * emScale;
        }

        return SolidResult(col, hitDist);
    }

    if (tFloor > 0.0) {
        // --- WET TILED OBSIDIAN ARENA FLOOR ---
        hitDist = tFloor;
        let p = ro + rd * tFloor;
        let v = -rd;
        let fm = evalObsidianFloor(p.xz);
        let n = fm.normal;

        var albedo = fm.albedo;
        if (neutralGray) {
            let g = dot(albedo, vec3f(0.299, 0.587, 0.114));
            albedo = vec3f(max(0.16, g * 4.5));
        }

        // Fresnel Schlick for wet obsidian
        let ndv = max(0.0, dot(n, v));
        let F0 = mix(0.04, 0.09, fm.wetness);
        let fresnel = F0 + (1.0 - F0) * pow(clamp(1.0 - ndv, 0.0, 1.0), 4.2);

        // Soft contact shadow directly beneath meteor
        let rCenter = length(p.xz);
        let meteorShadow = smoothstep(0.18, 0.58, rCenter);

        // Key light diffuse + crisp wet specular
        let ndl = max(0.0, dot(n, keyDir));
        let h = normalize(keyDir + v);
        let ndh = max(0.0, dot(n, h));
        let specExp = mix(24.0, 180.0, 1.0 - fm.roughness);
        let spec = pow(ndh, specExp) * mix(0.25, 2.2, fm.wetness);

        var col = albedo * keyCol * (ndl * 0.75 + 0.10) * mix(0.45, 1.0, meteorShadow);
        col = col + keyCol * spec * ndl * fresnel * 1.4;

        // Wet floor environment reflections (gives those glossy wet-tile sheen patches)
        let rDir = reflect(rd, n);
        let envRefl = evalArenaEnv(rDir, f32(u.light_mode), keyDir);
        // Glossy roughness attenuation
        let reflStrength = mix(0.32, 1.05, fm.wetness) * (1.0 - fm.grout * 0.85);
        col = col + envRefl * fresnel * reflStrength;

        // Wet reflection of the glowing dome & impact plasma onto the dark tiles
        if (!neutralGray) {
            // Distance from reflected ray to the dome center/ring
            let rDome = intersectSphere(p + n * 0.01, rDir, vec3f(0.0), domeR);
            if (rDome.y > 0.0) {
                let rp = p + rDir * max(0.0, rDome.x);
                if (rp.y > 0.0) {
                    let rn = normalize(rp);
                    let rFres = pow(clamp(1.0 - abs(dot(rn, -rDir)), 0.0, 1.0), 2.2);
                    var domeReflCol = mix(PAL_COBALT, PAL_CYAN, rFres) * (0.55 + 1.35 * rFres);
                    domeReflCol = domeReflCol * exp(-rCenter * 0.28);
                    col = col + domeReflCol * fresnel * reflStrength * emScale;
                }
            }
            // Diffuse & specular floor illumination from the impact core + shock rings
            let lightAtten = 1.0 / (0.35 + rCenter * rCenter * 0.55);
            let toCore = normalize(vec3f(0.0, 0.35, 0.0) - p);
            let cNdl = max(0.0, dot(n, toCore));
            let hCore = normalize(toCore + v);
            let cSpec = pow(max(0.0, dot(n, hCore)), mix(16.0, 96.0, fm.wetness));
            let plasmaLight = mix(PAL_COBALT, PAL_CYAN, exp(-rCenter * 0.45));
            col = col + albedo * plasmaLight * cNdl * lightAtten * 2.2 * emScale;
            col = col + plasmaLight * cSpec * lightAtten * mix(0.25, 1.35, fm.wetness) * emScale;
        }

        // Concentric glowing white-cyan and cobalt ground plasma shock rings
        var rings = evalGroundShockRings(p.xz, domeR, phase, openAmt);
        // Rings slightly catch grout seams & wet sheen
        rings = rings * mix(1.0, 1.18, fm.wetness);
        col = col + rings * emScale;

        // Subtle atmospheric distance fog into deep arena obsidian (never pure black)
        let fog = 1.0 - exp(-tFloor * tFloor * 0.0085);
        let fogCol = select(PAL_OBSIDIAN * 0.65, vec3f(0.09), neutralGray);
        col = mix(col, fogCol, clamp(fog, 0.0, 0.85));

        return SolidResult(col, hitDist);
    }

    // Sky background
    return SolidResult(evalArenaEnv(rd, f32(u.light_mode), keyDir), hitDist);
}

// ============================================================================
// Translucent Hemispherical Refractive Cyan-Cobalt Shockwave Dome
// ============================================================================
fn shadeDomeOverlay(
    ro: vec3f, rd: vec3f, baseCol: vec3f, baseDist: f32,
    domeR: f32, phase: f32, openAmt: f32,
    keyDir: vec3f, keyCol: vec3f, rimDir: vec3f, rimCol: vec3f,
    emScale: f32, neutralGray: bool
) -> vec3f {
    let hit = intersectSphere(ro, rd, vec3f(0.0), domeR);
    if (hit.y <= 0.0) { return baseCol; }

    let tNear = max(0.0, hit.x);
    let tFar = hit.y;

    // Check if the ray actually intersects the upper hemisphere (y >= 0)
    let pNear = ro + rd * tNear;
    let pFar = ro + rd * tFar;
    if (pNear.y < 0.0 && pFar.y < 0.0) { return baseCol; }

    // Clip entry/exit to y >= 0 plane
    let tPlane = select(-1.0, -ro.y / rd.y, abs(rd.y) > 1e-4);
    var tEntry = tNear;
    var tExit = tFar;
    let hitOuterShell = (hit.x > 0.0 && pNear.y >= 0.0 && hit.x < baseDist);

    if (pNear.y < 0.0 && tPlane > tNear && tPlane < tFar) {
        tEntry = tPlane;
    }
    if (pFar.y < 0.0 && tPlane > tNear && tPlane < tFar) {
        tExit = tPlane;
    }
    tExit = min(tExit, baseDist);
    let pathLen = max(0.0, tExit - tEntry);

    var col = baseCol;

    // 1. Refractive interior sampling when ray enters the outer dome shell
    if (hitOuterShell) {
        let nOut = normalize(pNear);
        // Physical glass-like refraction (IOR ~ 1.14)
        let refrDir = refract_(rd, nOut, 1.0 / 1.14);
        if (length(refrDir) > 0.001) {
            let rr = shadeSolid(
                pNear + refrDir * 0.002, refrDir, phase, openAmt, domeR,
                keyDir, keyCol, rimDir, rimCol, emScale, neutralGray
            );
            let refrCol = rr.col;
            // Subtle chromatic dispersion along dome rim
            let fres = pow(clamp(1.0 - max(0.0, dot(nOut, -rd)), 0.0, 1.0), 2.8);
            col = mix(refrCol, baseCol, 0.15 * (1.0 - fres));
        }
    }

    // 2. Soft volumetric interior cobalt-cyan plasma haze
    if (pathLen > 0.001) {
        let midP = ro + rd * (0.5 * (tEntry + tExit));
        let hFade = exp(-max(0.0, midP.y) * 1.85);
        let volDensity = pathLen * (0.14 + 0.24 * hFade);
        let volCol = select(mix(PAL_COBALT, PAL_CYAN, 0.35 + 0.45 * hFade), vec3f(0.22), neutralGray);
        col = col + volCol * volDensity * (0.75 + 0.35 * openAmt) * mix(0.2, 1.0, emScale);
    }

    // 3. Crisp outer dome shell Fresnel rim, specular highlight, & lightning arcs
    if (hitOuterShell) {
        let nOut = normalize(pNear);
        let v = -rd;
        let ndv = max(0.0, dot(nOut, v));
        let fresnel = pow(clamp(1.0 - ndv, 0.0, 1.0), 2.9);
        let rimSharp = pow(clamp(1.0 - ndv, 0.0, 1.0), 6.5);

        // Ground contact plasma brightening near y = 0
        let baseSeam = exp(-pNear.y * pNear.y * 24.0);

        // Crawling surface arcane lightning arcs on the dome shell
        let ang = atan2(nOut.z, nOut.x);
        let elev = asin(clamp(nOut.y, 0.0, 1.0));
        let domeUV = vec2f(ang * 2.5, elev * 4.0);
        let w1 = fbm2(domeUV * 1.8 + vec2f(phase * 2.0, -phase * 3.0));
        let arcA = abs(sin(ang * 4.0 + elev * 5.0 + w1 * 6.5 - phase * TAU));
        var lightning = pow(clamp(1.0 - arcA, 0.0, 1.0), 16.0);
        // Second crossing tendril
        let arcB = abs(sin(ang * 6.0 - elev * 4.0 + w1 * 5.0 + phase * TAU));
        lightning = lightning + 0.7 * pow(clamp(1.0 - arcB, 0.0, 1.0), 18.0);
        lightning = lightning * (0.45 + 0.55 * smoothstep(0.0, 0.35, nOut.y));

        // Subtle energy ripples traveling up the dome
        let wave = 0.5 + 0.5 * sin(elev * 18.0 - phase * TAU * 2.0 + w1 * 3.0);
        let ripple = pow(wave, 6.0) * 0.16;

        // Crisp studio softbox specular reflection on the glass dome (iconic Pixar look)
        let rDir = reflect(rd, nOut);
        let studioLight = normalize(vec3f(0.46, 0.68, 0.57));
        let domeSpec = pow(max(0.0, dot(rDir, studioLight)), 42.0);
        let domeSoftPatch = smoothstep(0.84, 0.95, dot(rDir, normalize(vec3f(0.55, 0.52, -0.65))));
        let envRefl = evalArenaEnv(rDir, f32(u.light_mode), keyDir);

        if (neutralGray) {
            // Pure neutral grayscale translucent glass shell
            col = col + vec3f(0.55) * fresnel * 0.45;
            col = col + vec3f(0.95) * (domeSpec * 0.75 + domeSoftPatch * 0.45);
            col = col + envRefl * fresnel * 0.35;
        } else {
            // Translucent cobalt-cyan glass tint + razor-crisp Fresnel rim
            let rimColDome = mix(PAL_COBALT, PAL_CYAN, 0.55 + 0.45 * fresnel);
            col = col + rimColDome * fresnel * 1.65 * emScale;
            col = col + mix(PAL_CYAN, PAL_WHITE_GOLD, 0.55) * rimSharp * 1.85 * emScale;

            // Dome base plasma glow
            col = col + mix(PAL_CYAN, PAL_WHITE_GOLD, 0.45) * baseSeam * (0.95 + 0.75 * fresnel) * (0.85 + 0.35 * openAmt) * emScale;

            // Electric lightning tendrils across the dome
            col = col + mix(PAL_COBALT, vec3f(0.75, 0.96, 1.0), 0.68) * lightning * (1.25 + 0.55 * openAmt) * emScale;
            col = col + PAL_CYAN * ripple * (0.35 + 0.65 * fresnel) * emScale;

            // Glossy glass reflections
            col = col + mix(vec3f(0.65, 0.90, 1.0), vec3f(1.0), 0.6) * (domeSpec * 1.15 + domeSoftPatch * 0.62);
            col = col + envRefl * fresnel * 0.55;
        }
    }

    return col;
}

// ============================================================================
// Rising Golden Ember Sparks & Arcane Trail (3D Analytic Depth-Tested)
// ============================================================================
fn evalGoldenEmbers(ro: vec3f, rd: vec3f, maxDist: f32, domeR: f32, phase: f32, openAmt: f32, emScale: f32) -> vec3f {
    if (emScale < 0.05) { return vec3f(0.0); }

    var acc = vec3f(0.0);
    // 32 golden embers: half along the sweeping foreground-to-upper-left arcane ribbon,
    // half rising organically around the dome & meteor impact zone.
    for (var i: i32 = 0; i < 32; i = i + 1) {
        let fi = f32(i);
        let h1 = hash11(fi * 17.3 + 1.1);
        let h2 = hash11(fi * 31.7 + 2.3);
        let h3 = hash11(fi * 47.9 + 5.7);

        let t = fract(h1 + phase);
        var pos = vec3f(0.0);
        var size = 0.0;

        if (i < 18) {
            // Sweeping 3D helical ribbon curving from lower-right foreground up around left sky
            let s = mix(-0.2, 1.15, t);
            let ang = mix(-0.75, 3.35, s);
            let rad = mix(domeR * 1.65, domeR * 1.18, sin(s * PI * 0.75)) + (h2 - 0.5) * 0.42;
            let y = mix(0.05, 2.35, pow(clamp(s, 0.0, 1.0), 1.35)) + (h3 - 0.5) * 0.28;
            pos = vec3f(cos(ang) * rad, y, sin(ang) * rad);
            size = mix(0.012, 0.032, h2);
        } else {
            // Rising golden sparks drifting upward around the dome & impact
            let ang = h2 * TAU + phase * TAU * (0.25 + 0.25 * h3);
            let rad = mix(0.35, domeR * 1.38, h3);
            let y = 0.08 + t * 1.95;
            pos = vec3f(cos(ang) * rad, y, sin(ang) * rad);
            size = mix(0.009, 0.024, h2);
        }

        // Ray-to-point closest approach
        let oc = pos - ro;
        let proj = dot(oc, rd);
        if (proj <= 0.1 || proj > maxDist + 0.15) { continue; }

        let closest = ro + rd * proj;
        let diff = pos - closest;
        let d2 = dot(diff, diff);

        let fade = smoothstep(0.0, 0.14, t) * smoothstep(1.0, 0.78, t);
        let twinkle = 0.65 + 0.35 * sin(phase * TAU * 3.0 + fi * 4.3);

        // Crisp white-gold core + warm arcane gold halo
        let core = exp(-d2 / max(1e-6, size * size * 0.45));
        let halo = exp(-d2 / max(1e-6, size * size * 5.2));

        // Subtle 4-point arcane star glint on larger ribbon sparks
        var star = 0.0;
        if (i < 10) {
            let dx = abs(diff.x) + abs(diff.z);
            let dy = abs(diff.y);
            star = exp(-(dx * 16.0 + dy * 1.5) / max(0.01, size * 4.0))
                 + exp(-(dy * 16.0 + dx * 1.5) / max(0.01, size * 4.0));
            star = star * exp(-d2 / max(1e-6, size * size * 18.0)) * 0.42;
        }

        let sparkCol = PAL_WHITE_GOLD * (core * 2.2 + star * 1.2) + PAL_GOLD * (halo * 1.15 + star * 0.9);
        acc = acc + sparkCol * fade * twinkle * (0.85 + 0.35 * openAmt);
    }

    return acc * emScale;
}

// ============================================================================
// ACES Filmic Tone Mapping
// ============================================================================
fn acesFilm(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

// ============================================================================
// Main Entry
// ============================================================================
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = max(u.res, vec2f(1.0));
    let uv = (fc - 0.5 * res) / res.y;

    let phase = getLoopPhase();
    let openAmt = getOpenAmount();
    let domeR = getDomeRadius(openAmt, phase);

    // Camera setup (uCamMode: 0 = hero 3/4 view, 1 = ~2.5x macro close-up)
    var ro = vec3f(0.0);
    var ta = vec3f(0.0);
    var fov = 0.0;
    if (u.cam_mode == 1) {
        // ~2.5x macro close-up on meteor craters, arcane cracks, impact core & dome rim
        ro = vec3f(0.42, 0.96, 1.88);
        ta = vec3f(0.0, 0.44, 0.0);
        fov = 1.95;
    } else {
        // Hero 3/4 elevated view matching 08.png composition
        ro = vec3f(0.18, 2.38, 4.15);
        ta = vec3f(0.0, 0.36, 0.0);
        fov = 1.48;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fov * cw);

    let lig = getLighting();

    // 1. Trace solid scene (meteor, debris, wet obsidian floor, ground shock rings)
    let solid = shadeSolid(
        ro, rd, phase, openAmt, domeR,
        lig.keyDir, lig.keyCol, lig.rimDir, lig.rimCol,
        lig.emScale, lig.neutralGray
    );
    let solidDist = solid.hitDist;
    var col = solid.col;

    // 2. Overlay translucent refractive cyan-cobalt shockwave dome
    col = shadeDomeOverlay(
        ro, rd, col, solidDist, domeR, phase, openAmt,
        lig.keyDir, lig.keyCol, lig.rimDir, lig.rimCol,
        lig.emScale, lig.neutralGray
    );

    // 3. Add depth-tested rising golden ember sparks & arcane trail
    col = col + evalGoldenEmbers(ro, rd, solidDist, domeR, phase, openAmt, lig.emScale);

    // 4. Subtle vignette (gentle so corners stay above pure black)
    let vig = 1.0 - 0.22 * dot(uv, uv);
    col = col * clamp(vig, 0.72, 1.0);

    // 5. Exposure + ACES Filmic Tone Mapping + Gamma
    col = max(col, vec3f(0.0));
    col = col * 0.92;
    col = acesFilm(col);
    col = pow(col, vec3f(1.0 / 2.2));

    // Gentle shadow floor lift (<2% black guarantee)
    col = max(col, select(vec3f(0.016, 0.024, 0.048), vec3f(0.04), lig.neutralGray));

    // Strict neutral grayscale contract for the harness's uLightMode == 1.
    if (u.light_mode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    return vec4f(col, 1.0);
}
