// Incandescent coiled tungsten filament. Ported from thermal/lib/08_incandescent_coiled_tungsten_filament.glsl.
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

const PI: f32 = 3.14159265359;
const TWO_PI: f32 = 6.28318530718;

// Material IDs
const MAT_BENCH: i32 = 0;
const MAT_PLINTH: i32 = 1;
const MAT_BRASS: i32 = 2;
const MAT_STEM: i32 = 3;
const MAT_LEAD: i32 = 4;
const MAT_FILAMENT: i32 = 5;

const ARCH_CENTER: vec3f = vec3f(0.0, 1.46, 0.0);
const ARCH_RADIUS: f32 = 0.32;

struct CoilSample {
    d: f32,
    sNorm: f32,
};

struct BaseSample {
    d: f32,
    matId: i32,
};

struct HeroDetail {
    d: f32,
    matId: i32,
    filS: f32,
};

struct FilamentState {
    tempK: f32,
    radiance: vec3f,
};

// -----------------------------------------------------------------------------
// Noise & utility helpers
// -----------------------------------------------------------------------------
fn hash12(p: vec2f) -> f32 {
    let p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    let p3b = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3b.x + p3b.y) * p3b.z);
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u_ = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, u_.x), mix(c, d, u_.x), u_.y);
}

fn fbm2(p_in: vec2f) -> f32 {
    var s = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, 0.60, -0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s = s + a * noise2(p);
        p = m * p * 2.03;
        a = a * 0.5;
    }
    return s;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

// -----------------------------------------------------------------------------
// SDF primitives
// -----------------------------------------------------------------------------
fn sdCapsule(p: vec3f, a: vec3f, b: vec3f, r: f32) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}

fn sdCappedCylinder(p: vec3f, h: f32, r: f32) -> f32 {
    let d = abs(vec2f(length(p.xz), p.y)) - vec2f(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdTorus(p: vec3f, t: vec2f) -> f32 {
    let q = vec2f(length(p.xz) - t.x, p.y);
    return length(q) - t.y;
}

// -----------------------------------------------------------------------------
// Blackbody tungsten temperature & emission
// -----------------------------------------------------------------------------
fn blackbodyColor(tempK: f32) -> vec3f {
    let t = clamp((tempK - 750.0) / 2450.0, 0.0, 1.0);
    let deepRed = vec3f(0.95, 0.045, 0.002);
    let cherry = vec3f(1.00, 0.160, 0.012);
    let amber = vec3f(1.00, 0.440, 0.065);
    let warmGold = vec3f(1.00, 0.720, 0.260);
    let whiteGold = vec3f(1.00, 0.900, 0.620);

    var col = mix(deepRed, cherry, smoothstep(0.0, 0.24, t));
    col = mix(col, amber, smoothstep(0.22, 0.52, t));
    col = mix(col, warmGold, smoothstep(0.48, 0.78, t));
    col = mix(col, whiteGold, smoothstep(0.74, 1.00, t));
    return col;
}

fn filamentState(sNorm: f32) -> FilamentState {
    let dim = clamp(u.open, 0.0, 1.0);
    let peakTemp = mix(2980.0, 1340.0, dim);

    let endHeat = smoothstep(0.0, 0.17, sNorm) * smoothstep(1.0, 0.83, sNorm);
    let dip = (sNorm - 0.5) / 0.042;
    let anchorDip = 1.0 - 0.13 * exp(-(dip * dip));
    let shimmer = 1.0 + 0.012 * sin(u.time * 3.4 + sNorm * 6.0);

    let tempK = mix(peakTemp * 0.48, peakTemp, endHeat) * anchorDip * shimmer;

    let bb = blackbodyColor(tempK);
    let power = mix(11.5, 2.4, dim);
    let endPower = mix(0.22, 1.0, pow(endHeat, 0.85)) * anchorDip;
    let radiance = bb * power * endPower;
    return FilamentState(tempK, radiance);
}

// -----------------------------------------------------------------------------
// Edison bulb geometry (Hero solid scene + clear glass envelope)
// -----------------------------------------------------------------------------
// Exact coiled helical tungsten filament stretched along an arched bridge
fn sdCoiledFilament(p: vec3f) -> CoilSample {
    let q = p - ARCH_CENTER;
    let ang = atan2(q.y, q.x);
    let angC = clamp(ang, 0.0, PI);
    let sNorm = angC / PI;

    let dir = vec2f(cos(angC), sin(angC));

    // Local coordinates around the arch centerline
    let uu = dot(q.xy, dir) - ARCH_RADIUS;
    let v = q.z;
    let rho = length(vec2f(uu, v));
    let psi = atan2(v, uu);

    let rCoil = 0.042;
    let rWire = 0.0112;
    let nTurns = 34.0;
    let pitch = (PI * ARCH_RADIUS) / nTurns;

    // Distance to nearest helical strand
    let phase = psi - angC * nTurns;
    let dPsi = ((phase + PI) - TWO_PI * floor((phase + PI) / TWO_PI)) - PI;
    let dAlong = dPsi * (pitch / TWO_PI) * 0.992;

    // Clamping extension below the arch endpoints (y < ARCH_CENTER.y)
    let tEnd = max(0.0, -q.y);

    let d = length(vec3f(rho - rCoil, dAlong, tEnd)) - rWire;
    // Slight conservative scale for arch curvature Lipschitz safety
    return CoilSample(d * 0.80, sNorm);
}
// Brass E26 screw base + dark porcelain/bronze studio plinth
fn sdBaseAssembly(p: vec3f) -> BaseSample {
    // 1. Dark porcelain/bronze studio socket plinth (y = 0.0 .. 0.13)
    let rPlinth = 0.47 - 0.04 * smoothstep(0.02, 0.12, p.y);
    var dPlinth = sdCappedCylinder(p - vec3f(0.0, 0.065, 0.0), 0.065, rPlinth) - 0.012;
    // Recessed lip at top of plinth
    let dLip = sdTorus(p - vec3f(0.0, 0.13, 0.0), vec2f(0.39, 0.022));
    dPlinth = smin(dPlinth, dLip, 0.015);

    // 2. Vintage threaded brass E26 screw shell (y = 0.13 .. 0.63)
    let rXZ = length(p.xz);
    let ang = atan2(p.z, p.x);

    // Smooth helical Edison screw thread ridges between y = 0.16 and y = 0.52
    let threadMask = smoothstep(0.15, 0.19, p.y) * smoothstep(0.54, 0.49, p.y);
    let threadWave = sin(p.y * 62.0 + ang);
    var rBrass = 0.338 + 0.017 * threadWave * threadMask;
    // Slight flare at the rolled upper brass collar (y = 0.54 .. 0.63)
    rBrass = rBrass + 0.024 * smoothstep(0.52, 0.60, p.y);

    let dBrassShell = max(rXZ - rBrass, max(0.13 - p.y, p.y - 0.625));
    // Rolled bead ring at top of brass neck where glass meets metal
    let dCollarBead = sdTorus(p - vec3f(0.0, 0.615, 0.0), vec2f(0.358, 0.020));
    // Subtle decorative knurled ring at base of brass shell
    let dLowerRing = sdTorus(p - vec3f(0.0, 0.155, 0.0), vec2f(0.355, 0.018));
    var dBrass = smin(dBrassShell * 0.72, dCollarBead, 0.012);
    dBrass = smin(dBrass, dLowerRing, 0.012);

    if (dPlinth < dBrass) {
        return BaseSample(dPlinth, MAT_PLINTH);
    } else {
        return BaseSample(dBrass, MAT_BRASS);
    }
}

// Internal glass stem press & central arbor
fn sdGlassStem(p: vec3f) -> f32 {
    // Flared lower glass trumpet rising from brass collar
    let yNorm = clamp((p.y - 0.60) / 0.34, 0.0, 1.0);
    let rFlare = mix(0.21, 0.068, smoothstep(0.0, 0.75, yNorm));
    // Flattened stem pinch near y = 0.85..0.98
    let pinchMask = smoothstep(0.72, 0.92, p.y);
    var qPinch = p;
    qPinch = vec3f(qPinch.x, qPinch.y, qPinch.z * mix(1.0, 1.85, pinchMask));
    let dTrumpet = max(length(qPinch.xz) - rFlare, max(0.60 - p.y, p.y - 0.96)) * 0.65;

    // Central glass arbor rod up to the anchor button
    let dRod = sdCapsule(p, vec3f(0.0, 0.92, 0.0), vec3f(0.0, 1.18, 0.0), 0.028);
    // Glass anchor bead at top of arbor
    let dBead = length(p - vec3f(0.0, 1.19, 0.0)) - 0.048;

    return smin(smin(dTrumpet, dRod, 0.025), dBead, 0.020);
}

// Metallic lead-in support wires & central molybdenum anchor
fn sdLeadWires(p: vec3f) -> f32 {
    // Mirror X for symmetric left/right lead-in posts
    let q = vec3f(abs(p.x), p.y, p.z);

    // Lower diagonal leg emerging from glass stem pinch
    let d1 = sdCapsule(q, vec3f(0.055, 0.88, 0.0), vec3f(0.32, 1.14, 0.0), 0.0145);
    // Vertical post rising to filament mount
    let d2 = sdCapsule(q, vec3f(0.32, 1.14, 0.0), vec3f(0.32, 1.46, 0.0), 0.0135);
    // Crimped hook collar holding the filament end
    let dHook = length(q - vec3f(0.32, 1.46, 0.0)) - 0.024;
    let dPosts = smin(smin(d1, d2, 0.012), dHook, 0.008);

    // Fine central molybdenum anchor wire from glass bead to arch apex
    let dCenter = sdCapsule(p, vec3f(0.0, 1.20, 0.0), vec3f(0.0, 1.78, 0.0), 0.0075);
    // Tiny eyelet loop cradling the top of the tungsten coil
    let pEye = p - vec3f(0.0, 1.78, 0.0);
    let dEye = length(vec2f(length(pEye.yz) - 0.048, pEye.x)) - 0.007;

    return min(dPosts, min(dCenter, dEye));
}

// Hero solid SDF (everything except bench and clear outer glass envelope)
fn mapHeroDetail(p: vec3f) -> HeroDetail {
    let base = sdBaseAssembly(p);
    var d = base.d;
    var matId = base.matId;
    var filS = 0.5;

    // Bounding sphere quick-skip for upper interior hardware
    if (p.y > 0.52) {
        let dStem = sdGlassStem(p);
        if (dStem < d) {
            d = dStem;
            matId = MAT_STEM;
        }

        let dLeads = sdLeadWires(p);
        if (dLeads < d) {
            d = dLeads;
            matId = MAT_LEAD;
        }

        let fil = sdCoiledFilament(p);
        if (fil.d < d) {
            d = fil.d;
            matId = MAT_FILAMENT;
            filS = fil.sNorm;
        }
    }
    return HeroDetail(d, matId, filS);
}

fn mapHero(p: vec3f) -> f32 {
    let hd = mapHeroDetail(p);
    return hd.d;
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

// -----------------------------------------------------------------------------
// Vintage Edison ST64 Clear Glass Bulb Envelope SDF
// -----------------------------------------------------------------------------
fn bulbProfileRadius(y: f32) -> f32 {
    // Classic Edison ST64 pear/teardrop profile from y = 0.61 to y = 2.34
    let t = clamp((y - 0.61) / 1.73, 0.0, 1.0);
    // Neck cylinder flaring smoothly into bulbous belly
    let neck = mix(0.355, 0.62, smoothstep(0.0, 0.38, t));
    // Belly swell peaking around t = 0.62 (y ~ 1.68)
    let belly = 0.145 * sin(smoothstep(0.18, 0.88, t) * PI);
    let r = neck + belly;
    // Smooth dome closure near top
    let domeT = clamp((y - 1.66) / 0.68, 0.0, 1.0);
    let dome = sqrt(max(0.0, 1.0 - domeT * domeT)) * 0.755;
    let blend = smoothstep(0.58, 0.74, t);
    return mix(r, dome, blend);
}

fn sdGlassBulb(p: vec3f) -> f32 {
    // Main ST64 glass volume
    let yClamped = clamp(p.y, 0.61, 2.34);
    let rProf = bulbProfileRadius(yClamped);
    let dBody = length(p.xz) - rProf;
    let dCapTop = p.y - 2.34;
    let dCapBot = 0.61 - p.y;
    let dMain = max(dBody, max(dCapTop, dCapBot)) * 0.68;

    // Iconic hand-blown Edison exhaust pip at the crown (y = 2.31 .. 2.43)
    let pipT = clamp((p.y - 2.30) / 0.13, 0.0, 1.0);
    let rPip = mix(0.085, 0.012, pow(pipT, 0.72));
    let dPip = max(length(p.xz) - rPip, max(2.30 - p.y, p.y - 2.43)) * 0.75;

    return smin(dMain, dPip, 0.045);
}
// -----------------------------------------------------------------------------
// Unit-weight tetrahedral normals
// -----------------------------------------------------------------------------
fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0008;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapScene(p + k.xyy * e) +
        k.yyx * mapScene(p + k.yyx * e) +
        k.yxy * mapScene(p + k.yxy * e) +
        k.xxx * mapScene(p + k.xxx * e)
    );
}

fn calcGlassNormal(p: vec3f) -> vec3f {
    let e = 0.0012;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * sdGlassBulb(p + k.xyy * e) +
        k.yyx * sdGlassBulb(p + k.yyx * e) +
        k.yxy * sdGlassBulb(p + k.yxy * e) +
        k.xxx * sdGlassBulb(p + k.xxx * e)
    );
}

// -----------------------------------------------------------------------------
// Hero-only soft shadow
// -----------------------------------------------------------------------------
fn softShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + rd * t);
        if (h < 0.0008) { return 0.0; }
        res = min(res, k * h / t);
        t = t + max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 5; i = i + 1) {
        let h = 0.02 + 0.045 * f32(i);
        let d = mapScene(p + h * n);
        occ = occ + (h - d) * sca;
        sca = sca * 0.72;
    }
    return clamp(1.0 - 2.6 * occ, 0.15, 1.0);
}

// -----------------------------------------------------------------------------
// Studio sky with softboxes + negative-fill flags
// -----------------------------------------------------------------------------
fn studioEnv(rd: vec3f, rough: f32) -> vec3f {
    let y = rd.y;
    // Smooth studio cyclorama base (moody charcoal-slate in hero, neutral in clay)
    let floorCol = select(vec3f(0.011, 0.011, 0.013), vec3f(0.045), u.light_mode == 1);
    let midCol = select(vec3f(0.018, 0.019, 0.023), vec3f(0.072), u.light_mode == 1);
    let ceilCol = select(vec3f(0.028, 0.030, 0.036), vec3f(0.115), u.light_mode == 1);
    var env = mix(floorCol, midCol, smoothstep(-0.25, 0.15, y));
    env = mix(env, ceilCol, smoothstep(0.15, 0.85, y));

    let softEdge = mix(0.04, 0.30, rough);

    // 1. Key softbox (upper-left-front)
    var keyDir = normalize(vec3f(-0.62, 0.58, 0.52));
    if (u.light_mode == 2) { keyDir = normalize(vec3f(-0.92, 0.16, 0.35)); }
    if (u.light_mode == 3) { keyDir = normalize(vec3f(-0.22, 0.36, -0.90)); }
    let dKey = dot(rd, keyDir);
    let keyBox = smoothstep(0.76 - softEdge, 0.88 + softEdge * 0.4, dKey);
    let keyTint = select(vec3f(1.00, 0.97, 0.92), vec3f(1.0), u.light_mode == 1);
    let keyScale = select(2.2, 1.55, u.light_mode == 0);
    env = env + keyTint * keyBox * mix(keyScale, 0.55, rough);

    // 2. Vertical strip softbox on right (iconic curved glass & brass highlight)
    let stripAz = smoothstep(0.28 + softEdge, 0.04, abs(rd.x - 0.76)) *
                  smoothstep(0.45 + softEdge, 0.08, abs(rd.z - 0.25)) *
                  smoothstep(-0.08, 0.12, rd.y) * smoothstep(0.88, 0.58, rd.y);
    let rimTint = select(vec3f(0.88, 0.93, 1.00), vec3f(1.0), u.light_mode == 1);
    env = env + rimTint * stripAz * mix(1.65, 0.55, rough);

    // 3. Back-left kicker strip (subtle in hero so backdrop stays moody, strong in backlit)
    let backDir = normalize(vec3f(-0.45, 0.42, -0.78));
    let backBox = smoothstep(0.82 - softEdge, 0.93 + softEdge * 0.3, dot(rd, backDir));
    let backGain = select(select(0.24, 0.95, u.light_mode == 1), 3.0, u.light_mode == 3);
    env = env + rimTint * backBox * backGain * mix(1.1, 0.45, rough);

    // 4. Negative-fill dark studio flags (carve crisp dark contrast into glass & brass)
    let negFlagL = smoothstep(0.42, 0.14, length(rd - normalize(vec3f(-0.85, 0.05, -0.35))));
    let negFlagR = smoothstep(0.38, 0.12, length(rd - normalize(vec3f(0.58, -0.02, -0.72))));
    let negMask = clamp(negFlagL + negFlagR, 0.0, 0.78);
    env = env * (1.0 - negMask * 0.72);

    if (u.light_mode == 1) {
        let lum = dot(env, vec3f(0.2126, 0.7152, 0.0722));
        env = vec3f(lum);
    }
    return env;
}

// -----------------------------------------------------------------------------
// PBR direct lighting helper (GGX + Schlick)
// -----------------------------------------------------------------------------
fn evalPBR(N: vec3f, V: vec3f, L: vec3f, albedo: vec3f, metal: f32, rough: f32, lightCol: vec3f) -> vec3f {
    let H = normalize(V + L);
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 0.001);
    let NoH = max(dot(N, H), 0.0);
    let HoV = max(dot(H, V), 0.0);
    if (NoL <= 0.0) { return vec3f(0.0); }

    let a = max(rough * rough, 0.003);
    let a2 = a * a;
    let denom = NoH * NoH * (a2 - 1.0) + 1.0;
    let D = a2 / (PI * denom * denom);

    let k = (rough + 1.0) * (rough + 1.0) * 0.125;
    let gV = NoV / (NoV * (1.0 - k) + k);
    let gL = NoL / (NoL * (1.0 - k) + k);
    let G = gV * gL;

    let F0 = mix(vec3f(0.04), albedo, metal);
    let F = F0 + (vec3f(1.0) - F0) * pow(1.0 - HoV, 5.0);

    let spec = (D * G * F) / max(4.0 * NoV * NoL, 0.001);
    let diff = (vec3f(1.0) - F) * (1.0 - metal) * albedo / PI;
    return (diff + spec) * lightCol * NoL;
}

// -----------------------------------------------------------------------------
// Warm tungsten filament spill light across brass base, leads, stem & bench
// -----------------------------------------------------------------------------
fn evalFilamentSpill(p: vec3f, N: vec3f, V: vec3f, albedo: vec3f, metal: f32, rough: f32, isBench: bool) -> vec3f {
    if (u.light_mode == 1) { return vec3f(0.0); }

    var total = vec3f(0.0);
    // 3 emitter taps along the arched coiled filament (left, apex, right)
    let taps = array<f32, 3>(0.22, 0.50, 0.78);
    let dim = clamp(u.open, 0.0, 1.0);
    let spillGain = mix(1.75, 0.55, dim);

    for (var i: i32 = 0; i < 3; i = i + 1) {
        let sN = taps[i];
        let ang = sN * PI;
        let lPos = ARCH_CENTER + vec3f(cos(ang) * ARCH_RADIUS, sin(ang) * ARCH_RADIUS, 0.0);

        let toL = lPos - p;
        let dist2 = dot(toL, toL) + 0.06;
        let dist = sqrt(dist2);
        let L = toL / dist;

        let fs = filamentState(sN);
        let lCol = blackbodyColor(fs.tempK) * (spillGain / dist2);

        // Soft shadow onto bench from the brass base assembly
        var sh = 1.0;
        if (isBench) {
            sh = softShadow(p + N * 0.014, L, dist - 0.15, 7.0);
        }
        total = total + evalPBR(N, V, L, albedo, metal, rough, lCol) * sh;
    }
    return total;
}

// -----------------------------------------------------------------------------
// Volumetric incandescent halo around the coiled filament
// -----------------------------------------------------------------------------
fn evalFilamentHalo(ro: vec3f, rd: vec3f, tLimit: f32) -> vec3f {
    if (u.light_mode == 1) { return vec3f(0.0); }

    let dim = clamp(u.open, 0.0, 1.0);
    let haloGain = mix(0.16, 0.055, dim);
    var glow = vec3f(0.0);

    // 7-point line integral along the arched filament
    for (var i: i32 = 0; i < 7; i = i + 1) {
        let sN = (f32(i) + 0.5) / 7.0;
        let ang = sN * PI;
        let fPos = ARCH_CENTER + vec3f(cos(ang) * ARCH_RADIUS, sin(ang) * ARCH_RADIUS, 0.0);

        let tProj = clamp(dot(fPos - ro, rd), 0.0, tLimit);
        let closest = ro + rd * tProj;
        let d = length(closest - fPos);

        let fs = filamentState(sN);
        let bb = blackbodyColor(fs.tempK);

        // Tight core aura + wider soft glass-interior bloom
        let coreAura = exp(-d * 18.0) * 0.90;
        let softBloom = exp(-d * 4.2) * 0.18;
        glow = glow + bb * (coreAura + softBloom) * haloGain;
    }
    return glow;
}
// -----------------------------------------------------------------------------
// Raymarching helpers
// -----------------------------------------------------------------------------
fn traceScene(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var t = 0.0;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let h = mapScene(p);
        if (h < 0.0005) { return t; }
        t = t + h;
        if (t > tMax) { break; }
    }
    return -1.0;
}

fn traceGlass(ro: vec3f, rd: vec3f, tStart: f32, tMax: f32) -> f32 {
    var t = tStart;
    for (var i: i32 = 0; i < 96; i = i + 1) {
        let p = ro + rd * t;
        let h = sdGlassBulb(p);
        if (abs(h) < 0.0008) { return t; }
        t = t + abs(h) * 0.85;
        if (t > tMax) { break; }
    }
    return -1.0;
}

// -----------------------------------------------------------------------------
// ACES Filmic Tone Mapping
// -----------------------------------------------------------------------------
fn acesToneMap(x: vec3f) -> vec3f {
    // Gentle highlight shoulder so incandescent core stays luminous white-gold without flat clipping
    let x2 = x / (vec3f(1.0) + x * 0.045);
    let mapped = (x2 * (2.51 * x2 + vec3f(0.03))) / (x2 * (2.43 * x2 + vec3f(0.59)) + vec3f(0.14));
    // Keep strictly within [0.0, 0.94] linear so sRGB stays cleanly below 248 (0% clipped)
    return clamp(mapped * 0.935, vec3f(0.0), vec3f(0.94));
}
// -----------------------------------------------------------------------------
// Main render
// -----------------------------------------------------------------------------
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / min(u.res.x, u.res.y);

    // Camera setup (0 = Hero full bulb + bench, 1 = ~2.5x Macro on coiled tungsten filament)
    var ro: vec3f;
    var ta: vec3f;
    var fl: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.24, 1.62, 1.38);
        ta = vec3f(0.00, 1.59, 0.00);
        fl = 2.15;
    } else {
        ro = vec3f(0.55, 1.48, 5.15);
        ta = vec3f(0.00, 1.18, 0.00);
        fl = 2.05;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * fl);

    // Studio background
    var col = studioEnv(rd, 0.25);

    // Studio key & fill lights
    var keyDir = normalize(vec3f(-0.60, 0.62, 0.50));
    let fillDir = normalize(vec3f(0.75, 0.35, 0.52));
    var keyCol = vec3f(0.72, 0.70, 0.66);
    var fillCol = vec3f(0.24, 0.27, 0.32);

    if (u.light_mode == 1) {
        keyCol = vec3f(1.35);
        fillCol = vec3f(0.55);
    } else if (u.light_mode == 2) {
        // Grazing raking light
        keyDir = normalize(vec3f(-0.94, 0.15, 0.31));
        keyCol = vec3f(1.45, 1.38, 1.28);
        fillCol = vec3f(0.24, 0.26, 0.30);
    } else if (u.light_mode == 3) {
        // Backlit rim mode
        keyDir = normalize(vec3f(-0.24, 0.38, -0.89));
        keyCol = vec3f(1.65, 1.68, 1.75);
        fillCol = vec3f(0.22, 0.23, 0.26);
    }

    // 1. Primary solid scene trace (bench + brass base + stem + lead wires + coiled filament)
    let tHit = traceScene(ro, rd, 22.0);
    let tSceneLimit = select(12.0, tHit, tHit > 0.0);

    if (tHit > 0.0) {
        let p = ro + rd * tHit;
        let N = calcNormal(p);
        let V = -rd;

        let dHero = mapHero(p);
        // Exact bench classification
        let isBench = (p.y <= dHero + 0.001);

        var matId = MAT_BENCH;
        var filS = 0.5;
        if (!isBench) {
            let hd = mapHeroDetail(p);
            matId = hd.matId;
            filS = hd.filS;
        }

        // Material properties
        var albedo = vec3f(0.5);
        var metal = 0.0;
        var rough = 0.5;
        var emission = vec3f(0.0);

        if (isBench) {
            // Subtle brushed dark slate/anodized studio bench surface
            let grain = fbm2(p.xz * vec2f(4.5, 14.0));
            let fine = noise2(p.xz * 48.0);
            albedo = mix(vec3f(0.036, 0.037, 0.040), vec3f(0.056, 0.055, 0.059), grain);
            albedo = albedo * (0.94 + 0.12 * fine);
            metal = 0.08;
            rough = mix(0.28, 0.44, grain);
        } else if (matId == MAT_PLINTH) {
            // Matte dark porcelain / blackened bronze studio socket foot
            let g = fbm2(p.xz * 18.0 + p.y * 8.0);
            albedo = mix(vec3f(0.09, 0.085, 0.082), vec3f(0.14, 0.13, 0.125), g);
            metal = 0.18;
            rough = mix(0.38, 0.52, g);
        } else if (matId == MAT_BRASS) {
            // Aged brushed vintage brass screw base with micro-lathe grain
            let ang = atan2(p.z, p.x);
            let lathe = noise2(vec2f(ang * 14.0, p.y * 160.0));
            let patina = fbm2(vec2f(ang * 3.0, p.y * 9.0));
            let brightBrass = vec3f(0.84, 0.64, 0.28);
            let agedBrass = vec3f(0.56, 0.40, 0.16);
            albedo = mix(agedBrass, brightBrass, 0.45 + 0.55 * patina);
            metal = 0.92;
            rough = clamp(0.22 + 0.18 * lathe + 0.08 * (1.0 - patina), 0.14, 0.48);
        } else if (matId == MAT_STEM) {
            // Clear-grey internal glass stem press
            albedo = vec3f(0.68, 0.72, 0.76);
            metal = 0.12;
            rough = 0.10;
        } else if (matId == MAT_LEAD) {
            // Nickel-iron lead-in support wires & molybdenum anchor
            albedo = vec3f(0.68, 0.67, 0.65);
            metal = 0.94;
            rough = 0.26;
        } else if (matId == MAT_FILAMENT) {
            // Dark sintered tungsten wire + incandescent blackbody emission
            albedo = vec3f(0.26, 0.25, 0.24);
            metal = 0.88;
            rough = 0.34;
            if (u.light_mode != 1) {
                let fs = filamentState(filS);
                emission = fs.radiance;
            }
        }

        // Pure neutral grayscale clay override for u.light_mode == 1
        if (u.light_mode == 1) {
            if (isBench) {
                albedo = vec3f(0.24);
                metal = 0.0;
                rough = 0.55;
            } else if (matId == MAT_PLINTH) {
                albedo = vec3f(0.32);
                metal = 0.0;
                rough = 0.52;
            } else if (matId == MAT_BRASS) {
                albedo = vec3f(0.52);
                metal = 0.12;
                rough = 0.36;
            } else if (matId == MAT_STEM) {
                albedo = vec3f(0.62);
                metal = 0.05;
                rough = 0.28;
            } else if (matId == MAT_LEAD) {
                albedo = vec3f(0.46);
                metal = 0.15;
                rough = 0.35;
            } else if (matId == MAT_FILAMENT) {
                albedo = vec3f(0.66);
                metal = 0.15;
                rough = 0.32;
            }
            emission = vec3f(0.0);
        }

        let ao = calcAO(p, N);
        let shKey = softShadow(p + N * 0.014, keyDir, 6.0, 12.0);
        let shFill = softShadow(p + N * 0.014, fillDir, 5.0, 8.0);

        // Direct studio softboxes
        var lit = evalPBR(N, V, keyDir, albedo, metal, rough, keyCol) * shKey;
        lit = lit + evalPBR(N, V, fillDir, albedo, metal, rough, fillCol) * shFill;

        // Environment IBL reflection & diffuse bounce
        let R = reflect(-V, N);
        let envSpec = studioEnv(R, rough);
        let envDiff = studioEnv(N, 0.90);
        let F0 = mix(vec3f(0.04), albedo, metal);
        let NoV = max(dot(N, V), 0.0);
        let F = F0 + (max(vec3f(1.0 - rough), F0) - F0) * pow(1.0 - NoV, 5.0);

        lit = lit + (envDiff * albedo * (1.0 - metal) * 0.42 + envSpec * F * 0.85) * ao;

        // Warm incandescent tungsten light spilled onto brass, wires, stem & bench
        if (matId != MAT_FILAMENT) {
            lit = lit + evalFilamentSpill(p, N, V, albedo, metal, rough, isBench);
        }

        lit = lit + emission;

        // Subtle studio distance fog on far bench into cyclorama
        if (isBench) {
            let fog = 1.0 - exp(-0.0065 * tHit * tHit);
            let bg = studioEnv(rd, 0.35);
            lit = mix(lit, bg, clamp(fog, 0.0, 0.92));
        }

        col = lit;
    }

    // 2. Volumetric incandescent filament glow inside the bulb
    col = col + evalFilamentHalo(ro, rd, tSceneLimit);

    // 3. Clear blown glass Edison bulb envelope (Fresnel reflections + grazing rim + warm internal bounce)
    let tGlass = traceGlass(ro, rd, 0.05, tSceneLimit);
    if (tGlass > 0.0 && tGlass < tSceneLimit) {
        let pg = ro + rd * tGlass;
        let Ng = calcGlassNormal(pg);
        let V = -rd;
        let NoV = max(dot(Ng, V), 0.0);

        // Physically-based Schlick Fresnel for borosilicate glass (IOR ~ 1.50, F0 = 0.04)
        let fresnel = 0.04 + 0.96 * pow(1.0 - NoV, 5.0);
        let Rg = reflect(-V, Ng);
        let glassRefl = studioEnv(Rg, 0.035);

        // Subtle glass thickness attenuation at grazing edge
        let edgeMask = pow(1.0 - NoV, 2.8);
        let glassTint = select(vec3f(0.95, 0.96, 0.94), vec3f(0.82), u.light_mode == 1);

        if (u.light_mode == 1) {
            // Clean translucent neutral clay shell rim so bulb envelope + interior both read crisply
            col = mix(col, col * glassTint, 0.14 + 0.22 * edgeMask);
            col = col + glassRefl * (0.10 + 0.42 * fresnel);
        } else {
            // Subtle warm internal filament scatter / total-internal-reflection rim on glass wall
            let dim = clamp(u.open, 0.0, 1.0);
            let fsMid = filamentState(0.5);
            let warmRimCol = blackbodyColor(fsMid.tempK);

            let distToArch = length(pg - ARCH_CENTER);
            let warmGlass = exp(-distToArch * 1.45) * (0.045 + 0.30 * edgeMask) * mix(1.0, 0.38, dim);

            // Slight transmission darkening at steep glass thickness edges
            col = col * mix(vec3f(1.0), glassTint * 0.88, edgeMask * 0.45);
            // Soft glass Fresnel studio softbox reflections + warm internal edge glow
            col = col + glassRefl * (fresnel * 1.15);
            col = col + warmRimCol * warmGlass;

            // Secondary back-wall subtle internal reflection for double-walled blown glass depth
            let tGlassBack = traceGlass(ro, rd, tGlass + 0.08, tSceneLimit);
            if (tGlassBack > 0.0 && tGlassBack < tSceneLimit) {
                let pb = ro + rd * tGlassBack;
                let Nb = -calcGlassNormal(pb);
                let NoVb = max(dot(Nb, V), 0.0);
                let fb = 0.03 + 0.97 * pow(1.0 - NoVb, 5.0);
                let Rb = reflect(-V, Nb);
                col = col + studioEnv(Rb, 0.07) * fb * 0.28;
            }
        }
    }

    // Subtle studio vignette (preserves dark floor > 10 lum)
    let vig = 1.0 - 0.14 * dot(uv, uv);
    col = col * vig;

    // Neutral grayscale safeguard in clay mode
    if (u.light_mode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    // ACES Filmic tone mapping + sRGB gamma
    col = acesToneMap(max(col, vec3f(0.005)));
    col = pow(col, vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
