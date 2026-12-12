// Welding arc and molten slag pool. Ported from thermal/lib/09_welding_arc_and_molten_slag_pool.glsl.
// Only the five core uniforms (uResolution, uTime, uOpen, uLightMode, uCamMode) are used,
// so the standard 32-byte Uniforms block covers it (no study extras need baking).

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

// ============================================================================
// Constants & Helpers
// ============================================================================
const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

// Material IDs
const MAT_BENCH: i32 = 0;
const MAT_PLATE_LOW: i32 = 1;
const MAT_PLATE_UP: i32 = 2;
const MAT_WELD_BEAD: i32 = 3;
const MAT_PUDDLE: i32 = 4;
const MAT_CORE_ROD: i32 = 5;
const MAT_FLUX: i32 = 6;
const MAT_HOLDER_JAW: i32 = 7;
const MAT_HOLDER_GRIP: i32 = 8;

const X_WELD_START: f32 = -1.02;

fn hash11(p_in: f32) -> f32 {
    var p = fract(p_in * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash12(p: vec2f) -> f32 {
    let p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    let p3b = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3b.x + p3b.y) * p3b.z);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = fract(p3_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn noise2D(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uv = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uv.x), mix(c, d, uv.x), uv.y);
}

fn fbm2(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let rot = mat2x2f(0.80, -0.60, 0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise2D(p);
        p = rot * p * 2.03 + vec2f(17.1, 31.7);
        a = a * 0.5;
    }
    return v;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn sdBox(p: vec3f, b: vec3f) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn sdRoundBox(p: vec3f, b: vec3f, r: f32) -> f32 {
    let q = abs(p) - b + vec3f(r);
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

fn sdCapsule(p: vec3f, a: vec3f, b: vec3f, r: f32) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}

fn sdCappedCone(p: vec3f, a: vec3f, b: vec3f, ra: f32, rb: f32) -> f32 {
    let rba = rb - ra;
    let baba = dot(b - a, b - a);
    let papa = dot(p - a, p - a);
    let paba = dot(p - a, b - a) / baba;
    let x = sqrt(max(0.0, papa - paba * paba * baba));
    let cax = max(0.0, x - select(rb, ra, paba < 0.5));
    let cay = abs(paba - 0.5) - 0.5;
    let k = rba * rba + baba;
    let f = clamp((rba * (x - ra) + paba * baba) / k, 0.0, 1.0);
    let cbx = x - ra - f * rba;
    let cby = paba - f;
    let s = select(1.0, -1.0, cbx < 0.0 && cay < 0.0);
    return s * sqrt(min(cax * cax + cay * cay * baba,
                        cbx * cbx + cby * cby * baba));
}

// ============================================================================
// Dynamic Weld Parameters
// ============================================================================
fn getWeldX() -> f32 {
    return mix(-0.48, 0.58, clamp(u.open, 0.0, 1.0));
}

fn getPuddleCenter(weldX: f32) -> vec3f {
    return vec3f(weldX + 0.03, 0.162, 0.055);
}

fn getElectrodeDir() -> vec3f {
    // Angled back along -x (drag angle) and tilted slightly toward +z
    return normalize(vec3f(-0.34, 0.87, 0.36));
}

fn getArcBot(weldX: f32) -> vec3f {
    let jx = (noise2D(vec2f(u.time * 29.0, 1.3)) - 0.5) * 0.014;
    let jz = (noise2D(vec2f(u.time * 33.0, 7.1)) - 0.5) * 0.014;
    return vec3f(weldX + 0.045 + jx, 0.168, 0.052 + jz);
}

fn getElectrodeTip(weldX: f32) -> vec3f {
    return vec3f(weldX + 0.045, 0.168, 0.052) + getElectrodeDir() * 0.088;
}
// ============================================================================
// Scene SDF
// ============================================================================
fn sdBeveledUpperPlate(p: vec3f) -> f32 {
    // Upper overlapping plate: x in [-1.22, 1.22], y in [0.14, 0.28], z in [-0.82, 0.0]
    let c = vec3f(0.0, 0.21, -0.41);
    let b = vec3f(1.22, 0.07, 0.41);
    var d = sdRoundBox(p - c, b, 0.012);
    // Crisp 45-degree chamfer bevel along the front lap-joint edge (z = 0, y = 0.28)
    let bevelPlane = (p.y - 0.28) * 0.7071 + (p.z - 0.0) * 0.7071 + 0.022;
    d = smax(d, bevelPlane, 0.006);
    return d;
}

fn sdLowerPlate(p: vec3f) -> f32 {
    // Grounded cleanly on y = 0.0: x in [-1.36, 1.36], y in [0.0, 0.14], z in [-0.84, 0.84]
    let c = vec3f(0.0, 0.07, 0.0);
    let b = vec3f(1.36, 0.07, 0.84);
    return sdRoundBox(p - c, b, 0.013);
}

struct WeldSample {
    d: f32,
    outPuddleMask: f32,
};

fn sdWeldBeadAndPuddle(p: vec3f, weldX: f32) -> WeldSample {
    // Fillet weld bead running along lap-joint seam from X_WELD_START to weldX
    let xClamped = clamp(p.x, X_WELD_START, weldX);
    let edgeTaper = smoothstep(X_WELD_START - 0.03, X_WELD_START + 0.08, p.x);

    // Local coordinates rotated ~34 deg to match the lap-joint fillet face
    let q = p - vec3f(xClamped, 0.158, 0.046);
    let ang = 0.58;
    let ca = cos(ang);
    let sa = sin(ang);
    let uv = mat2x2f(ca, -sa, sa, ca) * q.zy; // uv.x = across fillet, uv.y = outward normal

    // Elliptical fillet bead profile
    let wScale = mix(0.078, 0.095, edgeTaper);
    let hScale = mix(0.048, 0.056, edgeTaper);
    // Subtle organic wander in bead width
    let wander = (noise2D(vec2f(p.x * 4.5, 2.3)) - 0.5) * 0.008;
    let ePos = vec3f((p.x - xClamped) / wScale, uv.y / hScale, (uv.x + wander) / wScale);
    var dBead = (length(ePos) - 1.0) * min(wScale, hScale);

    // Stacked-dime crescent ripples curving forward (+x)
    let uNorm = clamp(uv.x / (wScale + 0.01), -1.4, 1.4);
    let dimeSpacing = 0.068;
    let phase = (p.x - weldX) / dimeSpacing + 0.42 * uNorm * uNorm;
    let dimeWave = 0.5 + 0.5 * sin(phase * TAU);
    // Sharpen overlapping dime ridges
    let dimeRidge = pow(dimeWave, 1.55);
    let inBeadSpan = smoothstep(X_WELD_START - 0.02, X_WELD_START + 0.04, p.x)
                   * smoothstep(weldX + 0.04, weldX - 0.06, p.x);
    let rippleAmp = 0.0115 * inBeadSpan * exp(-uNorm * uNorm * 1.1);
    dBead = dBead - rippleAmp * (dimeRidge - 0.35);

    // Subtle solidified slag micro-roughness on bead
    let slagBump = (noise2D(p.xz * 26.0) - 0.5) * 0.0022 * inBeadSpan;
    dBead = dBead - slagBump;

    // Churning molten weld puddle at the leading end of the bead
    let pc = getPuddleCenter(weldX);
    let pq = p - pc;
    // Slightly elongated oval pool aligned with the lap joint
    let pScaled = vec3f(pq.x / 0.115, pq.y / 0.052, (pq.z - 0.006) / 0.095);
    var dPuddle = (length(pScaled) - 1.0) * 0.052;

    // Animated churning convection & capillary ripples inside the molten puddle
    let rPud = length(pq.xz);
    let churn = sin(rPud * 65.0 - u.time * 11.5) * 0.0024
              + (noise2D(pq.xz * 24.0 + vec2f(-u.time * 2.4, u.time * 1.7)) - 0.5) * 0.0042;
    // Slight arc-pressure crater depression directly under the arc, with raised meniscus rim
    let dpud = rPud - 0.065;
    let crater = exp(-rPud * rPud / 0.0028) * 0.0085 - exp(-(dpud * dpud) / 0.0012) * 0.0045;
    dPuddle = dPuddle + (crater - churn) * smoothstep(0.14, 0.02, rPud);

    let outPuddleMask = smoothstep(0.035, -0.025, dPuddle - dBead);
    return WeldSample(smin(dBead, dPuddle, 0.024), outPuddleMask);
}

struct ElectrodeSample {
    d: f32,
    matOut: i32,
};

fn sdElectrodeAssembly(p: vec3f, weldX: f32) -> ElectrodeSample {
    let tip = getElectrodeTip(weldX);
    let dir = getElectrodeDir();
    let rel = p - tip;
    let t = dot(rel, dir);
    let perp = rel - dir * t;

    // 1. Bare core steel/tungsten rod tip (t in [0.0, 0.085])
    let dCore = sdCappedCone(p, tip, tip + dir * 0.085, 0.017, 0.023);

    // 2. Flux-coated electrode sleeve (t in [0.068, 0.86])
    let fluxBump = (noise2D(vec2f(t * 28.0, atan2(perp.z, perp.x) * 3.0)) - 0.5) * 0.0028;
    let burnTaper = smoothstep(0.068, 0.115, t);
    let dFlux = sdCapsule(p, tip + dir * 0.082, tip + dir * 0.86, mix(0.033, 0.043, burnTaper)) + fluxBump;

    // 3. Brass/copper electrode stinger jaw collar (t in [0.85, 1.04])
    var dJaw = sdCappedCone(p, tip + dir * 0.84, tip + dir * 1.03, 0.056, 0.072);
    // Subtle clamping groove on jaw
    let jawGroove = sin(t * 95.0) * 0.002 * step(0.86, t) * step(t, 1.02);
    dJaw = dJaw + jawGroove;

    // 4. Insulated ribbed torch handle (t in [1.02, 1.85])
    let rib = sin(t * 85.0) * 0.0045 * smoothstep(1.04, 1.08, t);
    let dGrip = sdCapsule(p, tip + dir * 1.05, tip + dir * 1.85, 0.086) + rib;

    var d = dCore;
    var matOut = MAT_CORE_ROD;
    if (dFlux < d) { d = dFlux; matOut = MAT_FLUX; }
    if (dJaw < d) { d = dJaw; matOut = MAT_HOLDER_JAW; }
    if (dGrip < d) { d = dGrip; matOut = MAT_HOLDER_GRIP; }
    return ElectrodeSample(d, matOut);
}

// Fast scalar SDF for hero geometry ONLY (used by normals, AO, shadows)
fn mapHero(p: vec3f) -> f32 {
    let weldX = getWeldX();
    let dLow = sdLowerPlate(p);
    let dUp = sdBeveledUpperPlate(p);
    let dPlates = min(dLow, dUp);

    let weld = sdWeldBeadAndPuddle(p, weldX);

    // Smoothly fuse weld bead & puddle into the steel plates
    var dMetal = smin(dPlates, weld.d, 0.011);

    let elec = sdElectrodeAssembly(p, weldX);

    // A few tiny solidified weld spatter beads fused on the lower plate
    var dSpatter = 1e5;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        let fi = f32(i);
        let sx = X_WELD_START + 0.22 + fi * 0.34;
        if (sx < weldX - 0.05) {
            let sz = 0.24 + hash11(fi * 13.7 + 1.2) * 0.28;
            let sr = 0.009 + hash11(fi * 7.3 + 4.1) * 0.006;
            dSpatter = min(dSpatter, length(p - vec3f(sx, 0.141, sz)) - sr);
        }
    }
    dMetal = smin(dMetal, dSpatter, 0.004);

    return min(dMetal, elec.d);
}

struct HeroMat {
    d: f32,
    matId: i32,
    puddleMask: f32,
};

// Full hero evaluation returning material ID
fn mapHeroMat(p: vec3f) -> HeroMat {
    let weldX = getWeldX();
    let dLow = sdLowerPlate(p);
    let dUp = sdBeveledUpperPlate(p);
    let dPlates = min(dLow, dUp);

    let weld = sdWeldBeadAndPuddle(p, weldX);
    let dMetal = smin(dPlates, weld.d, 0.011);

    let elec = sdElectrodeAssembly(p, weldX);

    // Determine material cleanly
    if (elec.d < dMetal) {
        return HeroMat(elec.d, elec.matOut, weld.outPuddleMask);
    }

    var matId: i32;
    if (weld.d < dPlates + 0.007) {
        matId = select(MAT_WELD_BEAD, MAT_PUDDLE, weld.outPuddleMask > 0.45);
    } else {
        matId = select(MAT_PLATE_LOW, MAT_PLATE_UP, dUp < dLow);
    }
    return HeroMat(dMetal, matId, weld.outPuddleMask);
}
// ============================================================================
// Normals (Unit-weight tetrahedral), Soft Shadow, Ambient Occlusion
// ============================================================================
fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0012;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * e) +
        k.yyx * mapHero(p + k.yyx * e) +
        k.yxy * mapHero(p + k.yxy * e) +
        k.xxx * mapHero(p + k.xxx * e)
    );
}

// Clean hero-only soft shadow (no ph), bias p+N*0.014, tMin=0.025, step max(h,0.015)
fn softShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + rd * t);
        res = min(res, k * h / t);
        if (res < 0.005 || t > tMax) { break; }
        t = t + max(h, 0.015);
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.018 + 0.048 * f32(i);
        let d = min(mapHero(p + n * h), p.y + n.y * h);
        occ = occ + (h - d) * sca;
        sca = sca * 0.72;
    }
    return clamp(1.0 - 2.6 * occ, 0.08, 1.0);
}

// ============================================================================
// Studio Sky Environment (Softboxes + Negative-Fill Flags)
// ============================================================================
fn evalStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let y = rd.y;

    // Base dark industrial studio cyclorama
    var baseCol = mix(vec3f(0.026, 0.029, 0.035), vec3f(0.068, 0.076, 0.092), smoothstep(-0.1, 0.65, y));
    if (lightMode == 1) {
        baseCol = mix(vec3f(0.055), vec3f(0.14), smoothstep(-0.1, 0.65, y));
    } else if (lightMode == 2) {
        baseCol = mix(vec3f(0.016, 0.018, 0.023), vec3f(0.042, 0.048, 0.060), smoothstep(-0.1, 0.65, y));
    } else if (lightMode == 3) {
        baseCol = mix(vec3f(0.018, 0.022, 0.030), vec3f(0.052, 0.062, 0.080), smoothstep(-0.1, 0.65, y));
    }

    // Overhead main softbox
    let sb1Dir = normalize(vec3f(-0.35, 0.88, 0.32));
    let sb1 = smoothstep(0.68, 0.94, dot(rd, sb1Dir));

    // Right warm-neutral key softbox
    let sb2Dir = normalize(vec3f(0.76, 0.48, 0.44));
    let sb2 = smoothstep(0.76, 0.96, dot(rd, sb2Dir));

    // Left cool rim strip softbox
    let sb3Dir = normalize(vec3f(-0.82, 0.34, -0.46));
    let sb3 = smoothstep(0.74, 0.95, dot(rd, sb3Dir));

    // Backlight strip (especially strong in backlit mode 3)
    let sbBackDir = normalize(vec3f(0.05, 0.32, -0.94));
    let sbBack = smoothstep(0.72, 0.96, dot(rd, sbBackDir));

    // Negative-fill flags (dark matte absorption panels for crisp metal specular contrast)
    let nf1Dir = normalize(vec3f(0.55, 0.18, -0.81));
    let nf1 = smoothstep(0.65, 0.90, dot(rd, nf1Dir));
    let nf2Dir = normalize(vec3f(-0.42, 0.15, 0.89));
    let nf2 = smoothstep(0.62, 0.88, dot(rd, nf2Dir));

    var env = baseCol;
    if (lightMode == 1) {
        // Pure neutral grayscale studio
        env = env + vec3f(0.88) * sb1 + vec3f(0.52) * sb2 + vec3f(0.40) * sb3;
        env = env * ((1.0 - 0.45 * nf1) * (1.0 - 0.35 * nf2));
    } else if (lightMode == 2) {
        // Grazing raking softboxes
        env = env + vec3f(0.24, 0.26, 0.30) * sb1;
        env = env + vec3f(0.95, 0.84, 0.72) * sb2 * 0.75;
        env = env + vec3f(0.45, 0.62, 0.88) * sb3 * 0.95;
        env = env * ((1.0 - 0.60 * nf1) * (1.0 - 0.55 * nf2));
    } else if (lightMode == 3) {
        // Strong dramatic backlit rim
        env = env + vec3f(0.20, 0.23, 0.28) * sb1;
        env = env + vec3f(0.32, 0.36, 0.42) * sb2;
        env = env + vec3f(1.15, 1.25, 1.45) * sbBack;
        env = env * (1.0 - 0.50 * nf2);
    } else {
        // Hero balanced studio lighting
        env = env + vec3f(0.58, 0.62, 0.68) * sb1;
        env = env + vec3f(0.52, 0.49, 0.46) * sb2;
        env = env + vec3f(0.32, 0.42, 0.56) * sb3;
        env = env + vec3f(0.26, 0.30, 0.38) * sbBack;
        env = env * ((1.0 - 0.55 * nf1) * (1.0 - 0.45 * nf2));
    }

    // Subtle ground bounce when looking downward
    if (y < 0.0) {
        env = mix(env, vec3f(0.025, 0.027, 0.032), smoothstep(0.0, -0.35, y));
    }
    return env;
}

// ============================================================================
// Thermal Physics: Blackbody Emission & Heat-Affected Rainbow Oxide (HAZ)
// ============================================================================
fn blackbodyColor(t_in: f32) -> vec3f {
    // t in [0..1.2]: dark red -> cherry -> bright orange -> molten yellow -> white-hot
    var t = clamp(t_in, 0.0, 1.2);
    let c0 = vec3f(0.0);
    let c1 = vec3f(0.36, 0.02, 0.004);
    let c2 = vec3f(0.95, 0.17, 0.015);
    let c3 = vec3f(1.00, 0.56, 0.075);
    let c4 = vec3f(1.00, 0.92, 0.58);
    let c5 = vec3f(1.00, 0.99, 0.92);

    var col = mix(c0, c1, smoothstep(0.05, 0.22, t));
    col = mix(col, c2, smoothstep(0.22, 0.44, t));
    col = mix(col, c3, smoothstep(0.44, 0.68, t));
    col = mix(col, c4, smoothstep(0.68, 0.92, t));
    col = mix(col, c5, smoothstep(0.92, 1.15, t));
    return col;
}

// Thin-film iron-oxide temper colors flanking the weld seam
fn evalHAZColor(distFromSeam: f32, baseSteel: vec3f) -> vec3f {
    // Straw yellow -> Bronze -> Violet -> Cobalt Blue -> Dark Heat-Blued Oxide
    let darkOxide = vec3f(0.055, 0.062, 0.080);
    let cyanBlue = vec3f(0.14, 0.34, 0.64);
    let violet = vec3f(0.42, 0.16, 0.52);
    let bronze = vec3f(0.68, 0.36, 0.16);
    let straw = vec3f(0.74, 0.62, 0.34);

    var col = darkOxide;
    col = mix(col, cyanBlue, smoothstep(0.03, 0.085, distFromSeam));
    col = mix(col, violet, smoothstep(0.085, 0.14, distFromSeam));
    col = mix(col, bronze, smoothstep(0.14, 0.20, distFromSeam));
    col = mix(col, straw, smoothstep(0.20, 0.27, distFromSeam));
    col = mix(col, baseSteel, smoothstep(0.27, 0.37, distFromSeam));
    return col;
}

// ============================================================================
// Microfacet GGX PBR Helper
// ============================================================================
fn D_GGX(NoH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / (PI * d * d + 1e-5);
}

fn G_SchlickGGX(NoV: f32, NoL: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) / 8.0;
    let gv = NoV / (NoV * (1.0 - k) + k);
    let gl = NoL / (NoL * (1.0 - k) + k);
    return gv * gl;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

fn shadeDirectLight(N: vec3f, V: vec3f, L: vec3f, radiance: vec3f, albedo: vec3f, metallic: f32, rough: f32, F0: vec3f) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) { return vec3f(0.0); }
    let NoV = max(dot(N, V), 0.001);
    let H = normalize(V + L);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let D = D_GGX(NoH, rough);
    let G = G_SchlickGGX(NoV, NoL, rough);
    let F = F_Schlick(VoH, F0);

    let spec = (D * G * F) / (4.0 * NoV * NoL + 1e-4);
    let kD = (vec3f(1.0) - F) * (1.0 - metallic);
    return (kD * albedo / PI + spec) * radiance * NoL;
}

// ============================================================================
// Analytic Ray-Segment Distance (for Electric Arc & Spatter Spark Streaks)
// ============================================================================
// Returns vec2(minDist, rayT) between ray (ro, rd) and segment (a, b)
fn raySegmentDist(ro: vec3f, rd: vec3f, a: vec3f, b: vec3f) -> vec2f {
    let u_ = rd;
    let v = b - a;
    let w = ro - a;
    let aDot = dot(u_, u_); // 1.0
    let bDot = dot(u_, v);
    let cDot = dot(v, v);
    let dDot = dot(u_, w);
    let eDot = dot(v, w);
    let denom = aDot * cDot - bDot * bDot;

    var sc: f32;
    var tc: f32;
    if (denom < 1e-6) {
        sc = 0.0;
        tc = select(eDot / (cDot + 1e-6), dDot / bDot, bDot > cDot);
    } else {
        sc = (bDot * eDot - cDot * dDot) / denom;
        tc = (aDot * eDot - bDot * dDot) / denom;
    }
    tc = clamp(tc, 0.0, 1.0);
    sc = max(0.0, dot(a + v * tc - ro, u_));
    let pRay = ro + u_ * sc;
    let pSeg = a + v * tc;
    return vec2f(length(pRay - pSeg), sc);
}
// ============================================================================
// Electric Arc & Ballistic Spatter Sparks Volumetric Overlay
// ============================================================================
fn renderArcAndSparks(ro: vec3f, rd: vec3f, tMax: f32, weldX: f32, arcFlicker: f32) -> vec3f {
    var glow = vec3f(0.0);

    // 1. Electric Welding Arc Column + Plasma Halo
    let arcTop = getElectrodeTip(weldX);
    let arcBot = getArcBot(weldX);
    let arcMid = 0.5 * (arcTop + arcBot);

    // Slightly curved plasma bow with rapid flicker
    let bowOffset = vec3f(
        (noise2D(vec2f(u.time * 41.0, 2.1)) - 0.5) * 0.022,
        0.0,
        (noise2D(vec2f(u.time * 37.0, 5.7)) - 0.5) * 0.022
    );
    let midPt = arcMid + bowOffset;

    let seg1 = raySegmentDist(ro, rd, arcTop, midPt);
    let seg2 = raySegmentDist(ro, rd, midPt, arcBot);
    let arcSeg = select(seg2, seg1, seg1.x < seg2.x);

    if (arcSeg.y > 0.01 && arcSeg.y < tMax + 0.02) {
        let d = arcSeg.x;
        // Core white-cyan plasma arc
        let core = exp(-d * d / 0.00018);
        let innerHalo = exp(-d * d / 0.0014);
        let outerHalo = exp(-d / 0.095) * 0.32;

        // Soft volumetric bloom around arc center
        let tCenter = max(0.0, dot(arcMid - ro, rd));
        let dCenter = length(ro + rd * tCenter - arcMid);
        let bloom = exp(-dCenter / 0.24) * 0.14 * step(tCenter, tMax + 0.12);

        let coreCol = vec3f(0.95, 0.99, 1.00);
        let innerCol = vec3f(0.32, 0.80, 1.00);
        let outerCol = vec3f(0.14, 0.44, 0.96);

        glow = glow + (coreCol * core * 3.8 + innerCol * innerHalo * 1.45 + outerCol * (outerHalo + bloom)) * arcFlicker;
    }

    // 2. Flying Glowing Spatter Sparks (ballistic parabolic arcs with plate/bench bounce)
    for (var i: i32 = 0; i < 18; i = i + 1) {
        let fi = f32(i);
        let lifeDur = 0.55 + hash11(fi * 19.3 + 3.1) * 0.55;
        let phase = fract(u.time / lifeDur + hash11(fi * 7.1 + 11.4));
        let age = phase * lifeDur;
        let cycleId = floor(u.time / lifeDur + hash11(fi * 7.1 + 11.4));

        // Deterministic launch direction mostly forward/upward/outward from the arc
        let r1 = hash12(vec2f(fi, cycleId * 1.37));
        let r2 = hash12(vec2f(fi + 17.3, cycleId * 2.91));
        let r3 = hash12(vec2f(fi + 41.7, cycleId * 4.13));

        let azim = -0.35 + (r1 - 0.5) * 3.8; // biased toward +z / +/-x
        let elev = 0.35 + r2 * 0.95;
        let spd = 1.15 + r3 * 1.85;

        let vel = vec3f(cos(azim) * cos(elev), sin(elev), sin(azim) * cos(elev)) * spd;
        let p0 = arcBot + vec3f(0.0, 0.015, 0.0);

        // Current & trailing position for motion-blur streak
        let dtTrail = 0.022;
        let agePrev = max(0.0, age - dtTrail);

        var posNow = p0 + vel * age + vec3f(0.0, -2.1 * age * age, 0.0);
        var posPre = p0 + vel * agePrev + vec3f(0.0, -2.1 * agePrev * agePrev, 0.0);

        // Simple bounce off steel plate / bench surface
        let floorY = select(0.006, 0.145, abs(posNow.x) < 1.36 && abs(posNow.z) < 0.84);
        if (posNow.y < floorY) {
            posNow = vec3f(posNow.x, floorY + abs(floorY - posNow.y) * 0.45, posNow.z);
        }
        if (posPre.y < floorY) {
            posPre = vec3f(posPre.x, floorY + abs(floorY - posPre.y) * 0.45, posPre.z);
        }

        let spSeg = raySegmentDist(ro, rd, posPre, posNow);
        if (spSeg.y > 0.02 && spSeg.y < tMax) {
            let cool = 1.0 - phase;
            let size = mix(0.0022, 0.0052, cool);
            let streak = exp(-spSeg.x * spSeg.x / (size * size));
            let halo = exp(-spSeg.x / (size * 5.0)) * 0.22;
            let spCol = blackbodyColor(0.28 + 0.85 * cool);
            glow = glow + spCol * (streak * 2.6 + halo * 0.65) * smoothstep(0.0, 0.08, cool);
        }
    }

    return glow;
}

// ============================================================================
// ACES Filmic Tone Mapping (Safe Range: 0% black, 0% clipped)
// ============================================================================
fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}
// ============================================================================
// Main Shader Entry
// ============================================================================
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / u.res.y;

    let weldX = getWeldX();
    let arcFlicker = 0.86 + 0.14 * sin(u.time * 53.0) * cos(u.time * 31.0)
                   + 0.10 * (noise2D(vec2f(u.time * 67.0, 4.2)) - 0.5);
    let isClayMode = (u.light_mode == 1);

    // Camera setup: u.cam_mode 0 = hero studio, 1 = ~2.5x macro close-up
    var ro: vec3f;
    var ta: vec3f;
    var focalLen: f32;
    if (u.cam_mode == 1) {
        ta = vec3f(weldX - 0.06, 0.20, 0.05);
        ro = vec3f(weldX + 0.34, 0.52, 0.94);
        focalLen = 2.35;
    } else {
        let trackX = weldX * 0.25;
        ta = vec3f(trackX - 0.04, 0.24, 0.02);
        ro = vec3f(trackX + 1.12, 1.14, 2.12);
        focalLen = 2.0;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + focalLen * ww);

    // Raymarch hero + studio bench (y = 0)
    var t = 0.01;
    let tMax = 14.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let d = min(dHero, p.y);
        if (d < 0.0007) {
            hit = true;
            break;
        }
        t = t + d * 0.85;
        if (t > tMax) { break; }
    }

    var col = evalStudioEnv(rd, u.light_mode);
    let hitT = select(tMax, t, hit);

    if (hit) {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        // Exact bench classification
        let isBench = (p.y <= dHero + 0.001);

        var matId = MAT_BENCH;
        var puddleMask = 0.0;
        var N = vec3f(0.0, 1.0, 0.0);

        if (isBench) {
            N = vec3f(0.0, 1.0, 0.0);
        } else {
            let hm = mapHeroMat(p);
            matId = hm.matId;
            puddleMask = hm.puddleMask;
            N = calcNormal(p);
        }

        let V = -rd;
        let ao = calcAO(p, N);

        // Material parameters
        var albedo = vec3f(0.5);
        var metallic = 0.0;
        var rough = 0.5;
        var emission = vec3f(0.0);

        if (isBench) {
            // Matte dark slate-steel studio bench with subtle machined brush lines
            let brush = noise2D(vec2f(p.x * 8.0, p.z * 64.0));
            let gridLine = smoothstep(0.985, 0.998, max(abs(sin(p.x * 4.0)), abs(sin(p.z * 4.0))));
            albedo = mix(vec3f(0.072, 0.078, 0.088), vec3f(0.095, 0.102, 0.115), brush);
            albedo = albedo * (1.0 - 0.18 * gridLine);
            // Subtle warm heat-scorch darkening near the plates
            let plateProx = smoothstep(1.8, 0.7, length(p.xz));
            albedo = albedo * mix(1.0, 0.85, plateProx);
            metallic = 0.18;
            rough = mix(0.46, 0.58, brush);
        } else if (matId == MAT_PLATE_LOW || matId == MAT_PLATE_UP) {
            // Brushed structural steel plate with subtle mill scale
            let brush = noise2D(vec2f(p.x * 9.0, p.z * 110.0 + p.y * 40.0));
            let millScale = fbm2(p.xz * 7.5 + vec2f(3.1, 1.7));
            var steelBase = mix(vec3f(0.28, 0.30, 0.33), vec3f(0.42, 0.45, 0.49), brush);
            steelBase = mix(steelBase, vec3f(0.16, 0.17, 0.19), smoothstep(0.58, 0.82, millScale) * 0.45);

            // Distance from welded seam segment [X_WELD_START, weldX + 0.08]
            let sx = clamp(p.x, X_WELD_START, weldX + 0.08);
            let dSeam = length(vec2f(p.x - sx, p.z - 0.045));
            // Organic thermal contour waviness
            let hazNoise = (fbm2(p.xz * 12.0) - 0.5) * 0.048;
            let hazDist = max(0.0, dSeam - 0.085 + hazNoise);

            // HAZ only appears alongside already-welded portion (and slightly ahead of puddle)
            let hazActive = smoothstep(weldX + 0.22, weldX - 0.02, p.x)
                          * smoothstep(X_WELD_START - 0.18, X_WELD_START + 0.02, p.x);

            let hazCol = evalHAZColor(hazDist, steelBase);
            albedo = mix(steelBase, hazCol, hazActive * 0.92);
            metallic = mix(0.86, 0.74, hazActive * smoothstep(0.18, 0.02, hazDist));
            rough = mix(0.24, 0.38, millScale * 0.6 + (1.0 - brush) * 0.4);

            // Faint red-hot thermal conduction glow right at the puddle toe
            let dPud = length(p - getPuddleCenter(weldX));
            let toeHeat = exp(-dPud * dPud / 0.016) * smoothstep(0.24, 0.07, dPud);
            emission = blackbodyColor(toeHeat * 0.72) * toeHeat * 1.1;
        } else if (matId == MAT_WELD_BEAD) {
            // Cooling rippled stacked-dime weld bead
            let behind = max(0.0, weldX - p.x);
            let coolTemp = exp(-behind * 2.85);
            // Dime valleys cool slightly faster than crests
            let grain = fbm2(p.xz * 32.0);
            let slagSheen = smoothstep(0.45, 0.75, grain);

            // Solidified weld metal + iridescent dark bluish-bronze slag
            var weldMetal = mix(vec3f(0.22, 0.24, 0.28), vec3f(0.11, 0.12, 0.16), slagSheen);
            // Subtle oxide tint on cooled bead
            weldMetal = mix(weldMetal, vec3f(0.20, 0.25, 0.36), smoothstep(0.4, 0.05, coolTemp) * 0.35);
            albedo = weldMetal;
            metallic = mix(0.82, 0.38, slagSheen);
            rough = mix(0.28, 0.15, slagSheen);

            let beadTemp = clamp(coolTemp * (0.86 + 0.14 * grain), 0.0, 1.0);
            emission = blackbodyColor(beadTemp) * pow(beadTemp, 1.5) * 2.8;
        } else if (matId == MAT_PUDDLE) {
            // Churning incandescent molten weld puddle
            let pc = getPuddleCenter(weldX);
            let rPud = length(p.xz - pc.xz);
            let swirl = fbm2((p.xz - pc.xz) * 28.0 + vec2f(-u.time * 1.8, u.time * 1.2));
            let temp = clamp(1.18 - rPud * 4.2 + (swirl - 0.5) * 0.26, 0.42, 1.2);

            albedo = vec3f(0.18, 0.12, 0.08);
            metallic = 0.65;
            rough = 0.12; // glossy liquid metal surface
            emission = blackbodyColor(temp) * (1.8 + 2.4 * smoothstep(0.5, 1.15, temp));
        } else if (matId == MAT_CORE_ROD) {
            // Glowing bare electrode core wire
            let tip = getElectrodeTip(weldX);
            let tRod = clamp(dot(p - tip, getElectrodeDir()) / 0.085, 0.0, 1.0);
            albedo = vec3f(0.48, 0.50, 0.54);
            metallic = 0.90;
            rough = 0.26;
            let tipHeat = pow(1.0 - tRod, 1.4);
            emission = blackbodyColor(tipHeat * 1.15) * tipHeat * 3.4;
        } else if (matId == MAT_FLUX) {
            // Rough mineral flux coating with charred burning collar
            let tip = getElectrodeTip(weldX);
            let tFlux = dot(p - tip, getElectrodeDir());
            let gran = fbm2(vec2f(tFlux * 36.0, atan2(p.z - tip.z, p.x - tip.x) * 6.0));
            let fluxGrey = mix(vec3f(0.24, 0.25, 0.27), vec3f(0.36, 0.37, 0.39), gran);
            let charZone = smoothstep(0.20, 0.08, tFlux);
            albedo = mix(fluxGrey, vec3f(0.055, 0.050, 0.048), charZone);
            metallic = 0.04;
            rough = 0.82;
            // Thin glowing ember rim where flux burns off
            let emberArg = (tFlux - 0.082) / 0.018;
            let ember = exp(-(emberArg * emberArg));
            emission = blackbodyColor(0.65 * ember) * ember * 1.4;
        } else if (matId == MAT_HOLDER_JAW) {
            // Machined brass/copper electrode holder jaw
            albedo = vec3f(0.76, 0.50, 0.26);
            metallic = 0.92;
            rough = 0.28;
        } else if (matId == MAT_HOLDER_GRIP) {
            // Ribbed dark industrial phenolic grip
            albedo = vec3f(0.08, 0.085, 0.095);
            metallic = 0.05;
            rough = 0.62;
        }

        // Mode 1: Pure neutral grayscale clay/satin with emission muted so geometry reads cleanly
        if (isClayMode) {
            let lum = dot(albedo, vec3f(0.299, 0.587, 0.114));
            if (isBench) {
                albedo = vec3f(0.14);
                metallic = 0.0;
                rough = 0.68;
            } else if (matId == MAT_WELD_BEAD || matId == MAT_PUDDLE) {
                albedo = vec3f(0.56);
                metallic = 0.12;
                rough = 0.34;
            } else if (matId == MAT_FLUX || matId == MAT_HOLDER_GRIP) {
                albedo = vec3f(0.36);
                metallic = 0.0;
                rough = 0.72;
            } else {
                albedo = vec3f(mix(0.42, 0.62, lum));
                metallic = 0.15;
                rough = 0.42;
            }
            emission = vec3f(0.0);
        }

        let F0 = mix(vec3f(0.04), albedo, metallic);

        // Studio Lights (configured per u.light_mode)
        var keyDir = vec3f(0.0, 1.0, 0.0);
        var keyCol = vec3f(0.0);
        var fillDir = vec3f(0.0, 1.0, 0.0);
        var fillCol = vec3f(0.0);
        var rimDir = vec3f(0.0, 1.0, 0.0);
        var rimCol = vec3f(0.0);
        if (u.light_mode == 1) {
            keyDir = normalize(vec3f(0.55, 0.78, 0.42));
            keyCol = vec3f(1.55);
            fillDir = normalize(vec3f(-0.68, 0.48, 0.55));
            fillCol = vec3f(0.55);
            rimDir = normalize(vec3f(-0.20, 0.52, -0.84));
            rimCol = vec3f(0.62);
        } else if (u.light_mode == 2) {
            // Grazing raking light
            keyDir = normalize(vec3f(0.92, 0.22, 0.32));
            keyCol = vec3f(1.85, 1.58, 1.32);
            fillDir = normalize(vec3f(-0.88, 0.18, 0.44));
            fillCol = vec3f(0.32, 0.44, 0.66);
            rimDir = normalize(vec3f(-0.15, 0.26, -0.95));
            rimCol = vec3f(0.55, 0.64, 0.80);
        } else if (u.light_mode == 3) {
            // Backlit silhouette & rim highlights
            keyDir = normalize(vec3f(0.12, 0.36, -0.92));
            keyCol = vec3f(2.10, 2.25, 2.55);
            fillDir = normalize(vec3f(-0.72, 0.52, 0.45));
            fillCol = vec3f(0.34, 0.38, 0.46);
            rimDir = normalize(vec3f(0.76, 0.38, -0.52));
            rimCol = vec3f(0.85, 0.78, 0.72);
        } else {
            // Hero balanced studio lighting
            keyDir = normalize(vec3f(0.58, 0.76, 0.42));
            keyCol = vec3f(1.22, 1.18, 1.14);
            fillDir = normalize(vec3f(-0.74, 0.44, 0.50));
            fillCol = vec3f(0.38, 0.45, 0.58);
            rimDir = normalize(vec3f(-0.18, 0.48, -0.86));
            rimCol = vec3f(0.62, 0.70, 0.86);
        }

        // Shadowed studio key light
        let shKey = softShadow(p + N * 0.014, keyDir, 5.5, 14.0);
        var Lo = vec3f(0.0);
        Lo = Lo + shadeDirectLight(N, V, keyDir, keyCol * shKey, albedo, metallic, rough, F0);
        Lo = Lo + shadeDirectLight(N, V, fillDir, fillCol, albedo, metallic, rough, F0);
        Lo = Lo + shadeDirectLight(N, V, rimDir, rimCol, albedo, metallic, rough, F0);

        // Dynamic Electric Arc & Molten Puddle Point Lights (muted in clay mode)
        if (!isClayMode) {
            // 1. Cyan-white electric arc light
            let arcPos = 0.5 * (getElectrodeTip(weldX) + getArcBot(weldX));
            let toArc = arcPos - p;
            let distArc = length(toArc);
            let Larc = toArc / (distArc + 1e-4);
            let attenArc = 1.0 / (0.045 + distArc * distArc * 1.65);
            let shArc = softShadow(p + N * 0.014, Larc, max(0.03, distArc - 0.03), 12.0);
            let arcRad = vec3f(0.52, 0.84, 1.00) * 2.55 * arcFlicker * attenArc * shArc;
            Lo = Lo + shadeDirectLight(N, V, Larc, arcRad, albedo, metallic, rough, F0);

            // 2. Warm incandescent molten puddle bounce light
            let pudPos = getPuddleCenter(weldX) + vec3f(0.0, 0.045, 0.0);
            let toPud = pudPos - p;
            let distPud = length(toPud);
            let Lpud = toPud / (distPud + 1e-4);
            let attenPud = 1.0 / (0.06 + distPud * distPud * 2.4);
            let pudRad = vec3f(1.00, 0.44, 0.08) * 1.15 * attenPud;
            Lo = Lo + shadeDirectLight(N, V, Lpud, pudRad, albedo, metallic, rough, F0);
        }

        // Studio IBL Ambient & Specular Reflections
        let R = reflect(-V, N);
        let envSpec = evalStudioEnv(mix(R, N, rough * rough), u.light_mode);
        let envDiff = evalStudioEnv(N, u.light_mode);
        let Fenv = F_Schlick(max(dot(N, V), 0.0), F0);
        let kDenv = (vec3f(1.0) - Fenv) * (1.0 - metallic);

        let ambient = (kDenv * albedo * envDiff * 0.75 + Fenv * envSpec * (1.0 - rough * 0.65)) * ao;
        col = ambient + Lo + emission;

        // Subtle atmospheric distance blending into studio background near far bench edges
        if (isBench) {
            let fog = smoothstep(3.2, 11.5, t);
            col = mix(col, evalStudioEnv(rd, u.light_mode), fog);
        }
    }

    // Additive Electric Arc & Flying Glowing Spatter Sparks (muted in clay mode)
    if (!isClayMode) {
        col = col + renderArcAndSparks(ro, rd, hitT, weldX, arcFlicker);
    }

    // Subtle studio vignette
    let vig = 1.0 - 0.18 * dot(uv, uv);
    col = col * clamp(vig, 0.72, 1.0);

    // ACES Filmic Tone Mapping + Safe Luminance Floor/Ceiling (10..248, 0% black/clipped)
    col = acesToneMap(col * 1.05);
    col = clamp(col, vec3f(0.004), vec3f(0.915));

    // Enforce pure neutral grayscale in u.light_mode == 1
    if (isClayMode) {
        let g = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(g);
    }

    // sRGB Gamma
    col = pow(col, vec3f(1.0 / 2.2));
    return vec4f(col, 1.0);
}
