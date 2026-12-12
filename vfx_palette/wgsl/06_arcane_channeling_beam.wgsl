// Arcane channeling beam: horizontal white-gold/cyan/cobalt plasma beam firing
// from an ornate gold emitter through two rotating golden-rune containment rings
// over a wet obsidian tiled arena floor, with helical filaments and golden sparks.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-vfx_palette-lib-06-arcane-channeling-beam
// Hash adapted from David Hoskins, Hash without Sine. GGX specular (Walter et al.),
// Schlick Fresnel, and Narkowicz ACES curve. See THIRD_PARTY_NOTICES.md.
// Ported from vfx_palette/lib/06_arcane_channeling_beam.glsl. The GLSL study only
// used uResolution; the standard Uniforms block adds the grayscale/macro modes.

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
// UNIFIED ARCANE PALETTE (LOCKED)
// ============================================================================
const COL_OBSIDIAN: vec3f = vec3f(0.03, 0.05, 0.12);
const COL_COBALT: vec3f = vec3f(0.08, 0.32, 0.98);
const COL_CYAN: vec3f = vec3f(0.10, 0.85, 1.00);
const COL_GOLD: vec3f = vec3f(1.00, 0.68, 0.18);
const COL_WHITEGOLD: vec3f = vec3f(1.00, 0.96, 0.86);

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

// Scene layout constants
const BEAM_Y: f32 = 0.62;
const EMITTER_X: f32 = -1.85;
const RING1_X: f32 = -0.15;
const RING2_X: f32 = 1.25;
const RING1_R: f32 = 0.54;
const RING2_R: f32 = 0.46;

// Material IDs
const MAT_FLOOR: f32 = 1.0;
const MAT_GOLD: f32 = 2.0;
const MAT_OBSID_M: f32 = 3.0;
const MAT_CORE_G: f32 = 4.0;

// ============================================================================
// UTILITY & NOISE
// ============================================================================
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
    var p3: vec3f = fract(p.xyx * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + vec3f(33.33)));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash33(p3_in: vec3f) -> vec3f {
    var p3 = fract(p3_in * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yxz + vec3f(33.33)));
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let a = hash12(i + vec2f(0.0, 0.0));
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fn fbm2(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.8, 0.6, -0.6, 0.8);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * vnoise2(p);
        p = m * p * 2.03 + vec2f(13.7, 7.1);
        a = a * 0.5;
    }
    return v;
}

fn sdTorusX(p: vec3f, t: vec2f) -> f32 {
    let q = vec2f(length(p.yz) - t.x, p.x);
    return length(q) - t.y;
}

fn sdBox(p: vec3f, b: vec3f) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn sdCapsuleX(p_in: vec3f, x0: f32, x1: f32, r: f32) -> f32 {
    var p = p_in;
    p.x = p.x - clamp(p.x, x0, x1);
    return length(p) - r;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-4), 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

// ============================================================================
// FLOOR TILE FIELD
// ============================================================================
struct TileInfo {
    groove: f32,     // 0 in deep groove, 1 on flat tile
    height: f32,     // micro-height for bump/SDF
    wetness: f32,    // 0..1 puddle wetness
    tile_id: f32,    // random per tile
    local_uv: vec2f, // -0.5..0.5 inside tile
};

fn evalFloorTile(xz: vec2f) -> TileInfo {
    let p = rot2(0.32) * xz * 0.78;
    let id = floor(p);
    let f = fract(p) - 0.5;
    let localUV = f;
    let tileId = hash12(id);

    // Beveled mortar groove
    let dEdge = 0.5 - abs(f);
    let edgeDist = min(dEdge.x, dEdge.y);
    let groove = smoothstep(0.012, 0.042, edgeDist);

    // Subtle stone micro-variation + per-tile slight tilt
    let n1 = fbm2(p * 3.8 + vec2f(tileId * 11.3));
    let n2 = vnoise2(p * 18.0 + vec2f(tileId * 5.7));
    let tilt = dot(f, vec2f(tileId - 0.5, fract(tileId * 7.3) - 0.5)) * 0.015;
    let height = groove * (0.018 + 0.008 * n1 + 0.0025 * n2 + tilt);

    // Wet puddles pooled across obsidian tiles
    let puddleNoise = fbm2(xz * 0.52 + vec2f(2.3, -1.7));
    let fineWet = vnoise2(xz * 2.8);
    var wetness = clamp(smoothstep(0.34, 0.66, puddleNoise * 0.85 + fineWet * 0.25), 0.18, 0.96);
    wetness = wetness * mix(0.35, 1.0, groove);
    return TileInfo(groove, height, wetness, tileId, localUV);
}

// ============================================================================
// PROCEDURAL ARCANE RUNES (RING + FLOOR CORRIDOR)
// ============================================================================
fn sdSegment2D(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
    return length(pa - ba * h);
}

// Crisp geometric arcane glyph inside [-1, 1]^2 cell
fn arcaneGlyph(uv: vec2f, seed: f32) -> f32 {
    var g = 1e5;
    let idx = i32(floor(fract(seed) * 6.0));
    if (idx == 0) {
        // 4-point arcane star
        let a = abs(uv);
        g = min(sdSegment2D(a, vec2f(0.0, 0.58), vec2f(0.18, 0.18)),
                sdSegment2D(a, vec2f(0.58, 0.0), vec2f(0.18, 0.18)));
    } else if (idx == 1) {
        // Diamond + vertical axis
        let a = abs(uv);
        g = sdSegment2D(a, vec2f(0.0, 0.55), vec2f(0.42, 0.0));
        g = min(g, sdSegment2D(uv, vec2f(0.0, -0.62), vec2f(0.0, 0.62)));
    } else if (idx == 2) {
        // Double chevron sigil
        let a = vec2f(abs(uv.x), uv.y);
        g = sdSegment2D(a, vec2f(0.0, 0.52), vec2f(0.45, -0.05));
        g = min(g, sdSegment2D(a, vec2f(0.0, 0.05), vec2f(0.42, -0.52)));
    } else if (idx == 3) {
        // Arcane H-rune / gate
        let a = vec2f(abs(uv.x), uv.y);
        g = sdSegment2D(a, vec2f(0.32, -0.52), vec2f(0.32, 0.52));
        g = min(g, sdSegment2D(uv, vec2f(-0.34, 0.08), vec2f(0.34, -0.08)));
        g = min(g, sdSegment2D(uv, vec2f(-0.38, 0.50), vec2f(0.38, 0.50)));
    } else if (idx == 4) {
        // Circle + cross
        g = abs(length(uv) - 0.36);
        g = min(g, sdSegment2D(uv, vec2f(-0.48, 0.0), vec2f(0.48, 0.0)));
        g = min(g, sdSegment2D(uv, vec2f(0.0, -0.52), vec2f(0.0, 0.52)));
    } else {
        // Crescent + inner dot
        g = abs(length(uv - vec2f(-0.08, 0.0)) - 0.38);
        g = max(g, -(length(uv - vec2f(0.16, 0.0)) - 0.32));
        g = min(g, length(uv - vec2f(0.20, 0.0)) - 0.08);
    }
    return g;
}

// ============================================================================
// 3D SCENE SDF (EMITTER, CONTAINMENT RINGS, FLOOR)
// ============================================================================
fn opU(a: vec2f, b: vec2f) -> vec2f {
    return select(b, a, a.x < b.x);
}

fn sdEmitterHousing(p: vec3f, openAmt: f32) -> f32 {
    let q = p - vec3f(EMITTER_X, BEAM_Y, 0.0);
    // Main sculpted focus collar
    let collar = sdTorusX(q - vec3f(0.14, 0.0, 0.0), vec2f(0.18 + 0.04 * openAmt, 0.036));
    let backRing = sdTorusX(q - vec3f(-0.04, 0.0, 0.0), vec2f(0.13, 0.032));
    var d = smin(collar, backRing, 0.04);

    // Ornate curved focus prongs (top & bottom crescent guard inspired by ref)
    var qp = q;
    qp.y = abs(qp.y);
    var prongP = qp - vec3f(0.08, 0.25 + 0.04 * openAmt, 0.0);
    let prongXY = rot2(-0.45) * prongP.xy;
    prongP = vec3f(prongXY.x, prongXY.y, prongP.z);
    let prong = sdBox(prongP, vec3f(0.09, 0.022, 0.028)) - 0.012;
    d = smin(d, prong, 0.03);

    // Swept rear focus tail arc on the left
    let tailP = q - vec3f(-0.36, 0.08, 0.0);
    var tailArc = abs(length(tailP.xy - vec2f(0.0, 0.36)) - 0.42) - 0.035;
    tailArc = max(tailArc, abs(tailP.z) - 0.022);
    tailArc = max(tailArc, tailP.x - 0.26);
    tailArc = max(tailArc, -tailP.x - 0.44);
    tailArc = max(tailArc, tailP.y - 0.24);
    d = min(d, tailArc);

    return d;
}

fn sdContainmentRingFrame(p: vec3f, ringX: f32, ringR: f32, rotAngle: f32) -> f32 {
    var q = p - vec3f(ringX, BEAM_Y, 0.0);
    let qYZ = rot2(rotAngle) * q.yz;
    q = vec3f(q.x, qYZ.x, qYZ.y);

    // Outer & inner chamfered metallic gold rims
    let outerRim = sdTorusX(q, vec2f(ringR, 0.016));
    let innerRim = sdTorusX(q, vec2f(ringR * 0.78, 0.010));
    var d = min(outerRim, innerRim);

    // 4 ornate cardinal node mounts around the outer rim
    let ang = atan2(q.z, q.y);
    let sector = TAU / 4.0;
    let aMod = (ang + sector * 0.5) - sector * floor((ang + sector * 0.5) / sector) - sector * 0.5;
    let rad = length(q.yz);
    let qNode = vec3f(q.x, rad - ringR * 0.89, aMod * ringR * 0.89);
    let node = sdBox(qNode, vec3f(0.018, 0.055, 0.016)) - 0.006;
    d = min(d, node);

    return d;
}

fn mapScene(p: vec3f, loopAngle: f32, openAmt: f32) -> vec2f {
    // Floor plane with tile relief
    let ti = evalFloorTile(p.xz);
    let dFloor = p.y - ti.height;
    var res = vec2f(dFloor, MAT_FLOOR);

    // Emitter ornate gold housing
    let dEmit = sdEmitterHousing(p, openAmt);
    res = opU(res, vec2f(dEmit, MAT_GOLD));

    // Emitter dark obsidian inner mount
    let qe = p - vec3f(EMITTER_X + 0.02, BEAM_Y, 0.0);
    let dMount = sdTorusX(qe, vec2f(0.11, 0.024));
    res = opU(res, vec2f(dMount, MAT_OBSID_M));

    // Two rotating containment rings
    let rScale = 1.0 + 0.14 * openAmt;
    let dRing1 = sdContainmentRingFrame(p, RING1_X, RING1_R * rScale, loopAngle);
    let dRing2 = sdContainmentRingFrame(p, RING2_X, RING2_R * rScale, -loopAngle);
    res = opU(res, vec2f(min(dRing1, dRing2), MAT_GOLD));

    // In neutral clay inspection mode (uLightMode == 1), give the beam core a subtle physical form
    if (u.light_mode == 1) {
        let beamR = 0.055 + 0.045 * openAmt;
        let dBeam = sdCapsuleX(p - vec3f(0.0, BEAM_Y, 0.0), EMITTER_X + 0.05, 4.5, beamR);
        res = opU(res, vec2f(dBeam, MAT_CORE_G));
    }

    return res;
}

// Unit-weight tetrahedron normal
fn calcNormal(p: vec3f, loopAngle: f32, openAmt: f32) -> vec3f {
    let h = 0.0018;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapScene(p + k.xyy * h, loopAngle, openAmt).x +
        k.yyx * mapScene(p + k.yyx * h, loopAngle, openAmt).x +
        k.yxy * mapScene(p + k.yxy * h, loopAngle, openAmt).x +
        k.xxx * mapScene(p + k.xxx * h, loopAngle, openAmt).x
    );
}

// Fast soft shadow for floor & ring grounding
fn calcSoftShadow(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32, loopAngle: f32, openAmt: f32) -> f32 {
    var res = 1.0;
    var t = tMin;
    for (var i: i32 = 0; i < 20; i = i + 1) {
        let h = mapScene(ro + rd * t, loopAngle, openAmt).x;
        res = min(res, 10.0 * h / max(t, 1e-4));
        t = t + clamp(h, 0.03, 0.25);
        if (res < 0.01 || t > tMax) { break; }
    }
    return clamp(res, 0.15, 1.0);
}

// ============================================================================
// ANALYTICAL CONTAINMENT RING HOLOGRAMS
// ============================================================================
fn evalRuneRingPlane(ro: vec3f, rd: vec3f, tMax: f32, ringX: f32, ringR: f32, rotAngle: f32, openAmt: f32) -> vec3f {
    if (abs(rd.x) < 1e-4) { return vec3f(0.0); }
    let t = (ringX - ro.x) / rd.x;
    if (t <= 0.02 || t >= tMax) { return vec3f(0.0); }

    let p = ro + rd * t;
    let q = p.yz - vec2f(BEAM_Y, 0.0);
    let r = length(q);
    if (r > ringR * 1.45) { return vec3f(0.0); }

    // Rotate coordinates
    let qr = rot2(rotAngle) * q;
    let ang = atan2(qr.y, qr.x);

    // Outer double golden rim glow (rich saturated amber-gold)
    let rimOuter = exp(-abs(r - ringR) * 58.0);
    let rimInner = exp(-abs(r - ringR * 0.76) * 68.0);
    let goldHalo = exp(-abs(r - ringR * 0.88) * 14.0);
    var col = COL_GOLD * (rimOuter * 2.8 + rimInner * 1.9 + goldHalo * 0.55);
    col = col + COL_WHITEGOLD * (exp(-abs(r - ringR) * 170.0) * 1.15);

    // Arcane runes in the band between 0.76*R and 1.0*R
    let bandMid = ringR * 0.88;
    let bandHalf = ringR * 0.105;
    if (abs(r - bandMid) < bandHalf * 1.2) {
        let N_RUNES = 16.0;
        let seg = (ang + PI) / TAU * N_RUNES;
        let idx = floor(seg);
        let fx = fract(seg) - 0.5;
        let fy = (r - bandMid) / max(bandHalf, 1e-4);
        let glyphUV = vec2f(fx * 1.65, fy * 1.12);
        let gd = arcaneGlyph(glyphUV, idx * 0.371 + ringX * 0.5);
        let glyphGlow = smoothstep(0.13, 0.03, gd);
        let glyphHalo = exp(-max(gd, 0.0) * 14.0) * 0.55;
        let pulse = 0.85 + 0.15 * sin(rotAngle * 2.0 + idx * 1.3);
        col = col + mix(COL_GOLD, COL_WHITEGOLD, glyphGlow * 0.55) * (glyphGlow * 3.1 + glyphHalo * 1.4) * pulse;
    }

    // Concentric inner cyan & white-gold energy containment halos (counter-rotating)
    let qc = rot2(-rotAngle * 2.0) * q;
    let angC = atan2(qc.y, qc.x);
    let arcMod1 = 0.75 + 0.25 * sin(angC * 3.0);
    let arcMod2 = 0.72 + 0.28 * sin(angC * 5.0 + 1.2);

    let cRing1 = exp(-abs(r - ringR * 0.60) * 82.0) * arcMod1;
    let cRing2 = exp(-abs(r - ringR * 0.44) * 92.0) * arcMod2;
    let cRing3 = exp(-abs(r - ringR * 0.29) * 105.0);

    col = col + COL_CYAN * (cRing1 * 2.1 + cRing2 * 1.9);
    col = col + COL_COBALT * exp(-abs(r - ringR * 0.52) * 16.0) * (0.48 + 0.32 * openAmt);
    col = col + COL_WHITEGOLD * (cRing3 * 1.55 + cRing1 * 0.40);

    // Subtle volumetric disc sheen inside the ring
    let disc = exp(-r * r / max(ringR * ringR * 0.48, 1e-4));
    col = col + mix(COL_COBALT, COL_CYAN, 0.55) * disc * (0.14 + 0.10 * openAmt);

    // Keep ring legible across oblique angles
    let facing = mix(0.75, 1.0, abs(rd.x));
    return col * facing;
}

// ============================================================================
// CRISP ANALYTICAL GOLDEN SPARKS (ZERO DUSTY ALIASING, 3S SEAMLESS LOOP)
// ============================================================================
fn evalGoldenSparks(ro: vec3f, rd: vec3f, tMax: f32, loopPhase: f32, openAmt: f32) -> vec3f {
    var acc = vec3f(0.0);
    let loopAngle = loopPhase * TAU;

    for (var i: i32 = 0; i < 26; i = i + 1) {
        let fi = f32(i);
        let h1 = hash11(fi * 17.31 + 1.7);
        let h2 = hash11(fi * 31.17 + 4.3);
        let h3 = hash11(fi * 53.89 + 9.1);

        // Seamless 3s-looping spark position
        let life = fract(loopPhase + h1);
        var sp = vec3f(0.0);
        if (i < 9) {
            // Bursting golden embers around the left white-gold emitter
            let ang = h2 * TAU + loopAngle * (0.5 + floor(h3 * 2.0));
            let rad = 0.08 + life * (0.42 + 0.16 * openAmt);
            sp = vec3f(EMITTER_X + 0.04 + (h3 - 0.35) * 0.45 * life,
                       BEAM_Y + sin(ang) * rad * 0.85 - life * life * 0.12,
                       cos(ang) * rad * 0.85);
        } else if (i < 18) {
            // Streaming golden sparks drifting along the beam & cascading off Ring 1
            let xStart = EMITTER_X + 0.25 + h2 * 1.8;
            let xPos = xStart + life * 1.85;
            let swirlAng = h3 * TAU + life * TAU * 1.5;
            let swirlR = 0.16 + 0.28 * h1 + 0.12 * openAmt;
            sp = vec3f(xPos,
                       max(0.06, BEAM_Y + sin(swirlAng) * swirlR - life * 0.18),
                       cos(swirlAng) * swirlR);
        } else {
            // Cascading golden embers around Ring 1 & Ring 2 dropping toward wet floor
            let rx = select(RING2_X, RING1_X, i < 22);
            let ang = h2 * TAU + loopAngle;
            let rad = (0.34 + 0.24 * h3) * (1.0 - 0.25 * life);
            sp = vec3f(rx + (h1 - 0.5) * 0.32 + life * 0.22,
                       max(0.05, BEAM_Y + sin(ang) * rad - life * 0.38),
                       cos(ang) * rad);
        }

        // Fade smoothly at birth & death for seamless 3s loop
        let env = sin(life * PI);
        let twinkle = 0.65 + 0.35 * sin(loopAngle * 3.0 + fi * 2.7);
        let intensity = env * twinkle * (1.0 + 0.45 * openAmt);

        // Exact ray-to-point distance
        let tPt = dot(sp - ro, rd);
        if (tPt > 0.05 && tPt < tMax) {
            let closest = ro + rd * tPt;
            let d = length(closest - sp);
            let sz = mix(0.0085, 0.015, h3);
            let core = exp(-d * d / (sz * sz));
            let halo = exp(-d / (sz * 4.5));
            acc = acc + (COL_WHITEGOLD * core * 3.8 + COL_GOLD * (core * 2.2 + halo * 1.35)) * intensity;
        }
    }
    return acc;
}

// ============================================================================
// VOLUMETRIC BEAM, HELICAL FILAMENTS, EMITTER FLARE & SPARKS
// ============================================================================
fn evalVolumetrics(ro: vec3f, rd: vec3f, tMax: f32, loopPhase: f32, openAmt: f32, fc: vec2f) -> vec3f {
    var acc = vec3f(0.0);
    let loopAngle = loopPhase * TAU;
    let rScale = 1.0 + 0.14 * openAmt;

    // ------------------------------------------------------------------------
    // 1. ANALYTICAL HORIZONTAL PLASMA BEAM CORE (Closest approach to X-axis)
    // ------------------------------------------------------------------------
    let b0 = vec3f(EMITTER_X + 0.02, BEAM_Y, 0.0);
    let bDir = vec3f(1.0, 0.0, 0.0);
    let w0 = ro - b0;
    let bDot = dot(rd, bDir);
    let denom = max(1.0 - bDot * bDot, 1e-4);
    var tRay = (bDot * dot(bDir, w0) - dot(rd, w0)) / denom;
    tRay = clamp(tRay, 0.02, tMax);
    let pRay = ro + rd * tRay;
    let xBeam = clamp(pRay.x, EMITTER_X + 0.02, 5.5);
    let pBeam = vec3f(xBeam, BEAM_Y, 0.0);

    // Refine closest ray parameter to clamped beam point
    let tClose = clamp(dot(pBeam - ro, rd), 0.02, tMax);
    let pClose = ro + rd * tClose;
    let dAxis = length(pClose - pBeam);

    // Beam thickness widens with uOpen and has subtle focus pinch at rings
    let pinch1 = 1.0 - 0.16 * exp(-pow((xBeam - RING1_X) * 2.8, 2.0));
    let pinch2 = 1.0 - 0.14 * exp(-pow((xBeam - RING2_X) * 2.8, 2.0));
    let beamW = (1.0 + 0.85 * openAmt) * pinch1 * pinch2;

    // Seamless 3s-looping plasma energy flow along X
    let flow1 = sin(xBeam * 5.0 - loopAngle * 4.0) * 0.5 + 0.5;
    let flow2 = sin(xBeam * 11.0 - loopAngle * 8.0 + 1.4) * 0.5 + 0.5;
    let flowMod = 0.86 + 0.14 * (flow1 * 0.65 + flow2 * 0.35);

    // Smooth entry fade at emitter and subtle distance boost
    let startMask = smoothstep(EMITTER_X - 0.08, EMITTER_X + 0.12, xBeam);
    let core   = exp(-dAxis * dAxis / max(0.0014 * beamW * beamW, 1e-5));
    let inner  = exp(-dAxis * dAxis / max(0.0095 * beamW * beamW, 1e-5));
    let sheath = exp(-dAxis / max(0.11 * beamW, 1e-4));
    let aura   = exp(-dAxis / max(0.38 * beamW, 1e-4));

    // Color progression along beam: white-gold ignition -> brilliant cyan -> electric cobalt
    let emitterProx = exp(-max(xBeam - EMITTER_X, 0.0) * 2.2);
    let downMix = smoothstep(0.4, 2.8, xBeam);
    var beamMidCol = mix(COL_CYAN, COL_COBALT, downMix * 0.55);
    beamMidCol = mix(beamMidCol, COL_GOLD, emitterProx * 0.72);

    let beamCol = COL_WHITEGOLD * (core * 3.1 + inner * 0.65)
                 + beamMidCol    * (inner * 1.9 + sheath * 0.95)
                 + COL_COBALT    * (aura * (0.28 + 0.18 * openAmt));
    acc = acc + beamCol * startMask * flowMod;

    // ------------------------------------------------------------------------
    // 2. WHITE-GOLD EMITTER FLARE ON THE LEFT (BOOSTED WARM AMBER-GOLD)
    // ------------------------------------------------------------------------
    let emitPos = vec3f(EMITTER_X + 0.04, BEAM_Y, 0.0);
    let tEmit = clamp(dot(emitPos - ro, rd), 0.02, tMax);
    let pEmit = ro + rd * tEmit;
    let dEmitV = pEmit - emitPos;
    let dEmit = length(dEmitV);

    let flareCore = exp(-dEmit * dEmit / (0.015 * (1.0 + 0.5 * openAmt)));
    let flareHalo = exp(-dEmit / (0.28 * (1.0 + 0.35 * openAmt)));
    // Starburst rays around emitter
    let starAng = atan2(dEmitV.y, dEmitV.x + dEmitV.z * 0.5);
    let rays = pow(abs(cos(starAng * 4.0 + loopAngle)), 6.0) * 0.60
             + pow(abs(cos(starAng * 7.0 - loopAngle * 2.0)), 10.0) * 0.45;
    let flareStar = exp(-dEmit * 3.8) * rays;

    acc = acc + COL_WHITEGOLD * (flareCore * 3.6 + flareStar * 1.15);
    acc = acc + COL_GOLD      * (flareHalo * 2.35 + flareStar * 1.55);

    // ------------------------------------------------------------------------
    // 3. TWO ROTATING GOLDEN-RUNE CONTAINMENT RINGS
    // ------------------------------------------------------------------------
    acc = acc + evalRuneRingPlane(ro, rd, tMax, RING1_X, RING1_R * rScale,  loopAngle, openAmt);
    acc = acc + evalRuneRingPlane(ro, rd, tMax, RING2_X, RING2_R * rScale, -loopAngle, openAmt);

    // ------------------------------------------------------------------------
    // 4. CRISP WARM GOLDEN SPARKS (ANALYTICAL, ZERO DUSTY NOISE)
    // ------------------------------------------------------------------------
    acc = acc + evalGoldenSparks(ro, rd, tMax, loopPhase, openAmt);

    // ------------------------------------------------------------------------
    // 5. COMPACT VOLUMETRIC MARCH: HELICAL COBALT & CYAN ENERGY FILAMENTS
    // ------------------------------------------------------------------------
    let boxMin = vec3f(-2.45, 0.04, -0.85);
    let boxMax = vec3f( 3.80, 1.35,  0.85);
    let invRd = vec3f(1.0) / (rd + vec3f(
        select(0.0, 1e-5, abs(rd.x) < 1e-5),
        select(0.0, 1e-5, abs(rd.y) < 1e-5),
        select(0.0, 1e-5, abs(rd.z) < 1e-5)
    ));
    let t0v = (boxMin - ro) * invRd;
    let t1v = (boxMax - ro) * invRd;
    let tNearV = min(t0v, t1v);
    let tFarV  = max(t0v, t1v);
    let tStart = max(max(tNearV.x, max(tNearV.y, tNearV.z)), 0.05);
    let tEnd   = min(min(tFarV.x,  min(tFarV.y,  tFarV.z)),  tMax);

    if (tEnd > tStart) {
        let STEPS = 28;
        let dt = (tEnd - tStart) / f32(STEPS);
        let jitter = hash12(fc + vec2f(fract(u.time) * 13.0));
        var t = tStart + dt * jitter;

        for (var i: i32 = 0; i < 28; i = i + 1) {
            let p = ro + rd * t;
            let relYZ = p.yz - vec2f(BEAM_Y, 0.0);
            let rad = length(relYZ);

            if (p.x > EMITTER_X + 0.04 && rad < 0.62) {
                let theta = atan2(relYZ.y, relYZ.x);
                var helixR = (0.14 + 0.11 * openAmt)
                             * (1.0 + 0.22 * sin(p.x * 2.5 - loopAngle * 2.0));
                helixR = helixR * (1.0 - 0.25 * exp(-pow((p.x - RING1_X) * 2.2, 2.0)));
                helixR = helixR * (1.0 - 0.22 * exp(-pow((p.x - RING2_X) * 2.2, 2.0)));

                let phase1 = theta - p.x * 3.4 + loopAngle * 3.0;
                let phase2 = theta + p.x * 2.2 - loopAngle * 2.0 + 1.8;
                let h1 = abs(sin(phase1 * 1.0));
                let h2 = abs(sin(phase2 * 1.5));

                let dr1 = abs(rad - helixR);
                let dr2 = abs(rad - helixR * 1.32);

                let strand1 = exp(-dr1 * dr1 / 0.0018) * exp(-h1 * h1 * 14.0);
                let strand2 = exp(-dr2 * dr2 / 0.0024) * exp(-h2 * h2 * 11.0);

                let xFade = smoothstep(EMITTER_X + 0.02, EMITTER_X + 0.25, p.x);
                var filCol = COL_CYAN * strand1 * 1.65 + COL_COBALT * strand2 * 2.1;
                filCol = filCol + COL_WHITEGOLD * strand1 * strand1 * 0.45;
                acc = acc + filCol * xFade * dt * 3.2;
            }
            t = t + dt;
        }
    }

    return acc;
}

// ============================================================================
// FLOOR SHADING (PBR GGX + CORRIDOR LIGHTS + ETCHED RUNES + REFLECTION)
// ============================================================================
fn ggxD(NdotH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let d = (NdotH * NdotH) * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn fresnelSchlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

// Evaluate etched arcane floor runes along the wet corridor (inspired by 06.png)
fn evalFloorRunes(xz: vec2f, loopAngle: f32, openAmt: f32) -> vec3f {
    // Arcing trail of glowing golden runes on the wet floor below the beam & ring 1
    let p = xz;
    var glow = vec3f(0.0);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        let fi = f32(i);
        let center = vec2f(-0.55 + fi * 0.52, 0.72 - fi * 0.24);
        var local = (p - center) * (4.4 + fi * 0.5);
        if (length(local) < 1.15) {
            local = rot2(0.35 - fi * 0.2) * local;
            let gd = arcaneGlyph(local, 0.18 + fi * 0.27);
            let gCore = smoothstep(0.11, 0.025, gd);
            let gHalo = exp(-max(gd, 0.0) * 9.0) * 0.35;
            let pulse = 0.78 + 0.22 * sin(loopAngle + fi * 1.4);
            glow = glow + mix(COL_GOLD, COL_WHITEGOLD, gCore) * (gCore * 1.65 + gHalo) * pulse * (0.85 + 0.35 * openAmt);
        }
    }
    return glow;
}

fn shadeLightContrib(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, F0: vec3f, metallic: f32) -> vec3f {
    let H = normalize(V + L);
    let NdotL = max(dot(N, L), 0.0);
    let NdotV = max(dot(N, V), 0.001);
    let NdotH = max(dot(N, H), 0.0);
    let HdotV = max(dot(H, V), 0.0);

    let D = ggxD(NdotH, rough);
    let F = fresnelSchlick(HdotV, F0);
    var k = (rough + 1.0);
    k = (k * k) * 0.125;
    let G = (NdotL / max(NdotL * (1.0 - k) + k, 1e-4)) * (NdotV / max(NdotV * (1.0 - k) + k, 1e-4));

    let spec = (D * F * G) / max(4.0 * NdotL * NdotV, 1e-4);
    let diff = (vec3f(1.0) - F) * (1.0 - metallic) * albedo / PI;
    return (diff + spec) * lightCol * NdotL;
}

fn evalEnvironment(rd: vec3f, lightMode: i32) -> vec3f {
    let up = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    if (lightMode == 1) {
        return vec3f(mix(0.16, 0.42, up));
    }
    let horizon = COL_OBSIDIAN * 0.28 + COL_COBALT * 0.008;
    let zenith  = COL_OBSIDIAN * 0.09 + vec3f(0.001, 0.002, 0.005);
    var bg = mix(horizon, zenith, pow(up, 0.65));

    // Subtle moody arena light pool in upper background
    let pool = exp(-length(rd.xz - vec2f(-0.15, -0.6)) * 2.4) * smoothstep(-0.05, 0.35, rd.y);
    bg = bg + mix(COL_COBALT, COL_CYAN, 0.35) * pool * 0.035;

    if (lightMode == 3) {
        // Backlit atmospheric rim glow
        let backDir = normalize(vec3f(0.1, 0.22, -0.97));
        let sun = pow(max(dot(rd, backDir), 0.0), 10.0);
        bg = bg + mix(COL_CYAN, COL_WHITEGOLD, 0.55) * sun * 0.55;
    }
    return bg;
}

fn shadeSurface(p: vec3f, N: vec3f, V: vec3f, matId: f32, loopPhase: f32, openAmt: f32, lightMode: i32, fc: vec2f) -> vec3f {
    let loopAngle = loopPhase * TAU;
    let emissiveScale = select(1.0, 0.0, lightMode == 1);

    var albedo = COL_OBSIDIAN;
    var rough = 0.28;
    var metallic = 0.0;
    var F0 = vec3f(0.04);
    var wetness = 0.0;

    if (matId == MAT_FLOOR) {
        let ti = evalFloorTile(p.xz);
        wetness = ti.wetness;
        let stoneVar = 0.72 + 0.48 * ti.tile_id;
        albedo = COL_OBSIDIAN * (0.42 * stoneVar) * mix(0.32, 1.0, ti.groove);
        rough = mix(0.40, 0.075, wetness);
        F0 = vec3f(mix(0.04, 0.085, wetness));
    } else if (matId == MAT_GOLD) {
        albedo = COL_GOLD * 0.92;
        rough = 0.20;
        metallic = 0.92;
        F0 = mix(vec3f(0.04), albedo, metallic);
    } else if (matId == MAT_OBSID_M) {
        albedo = COL_OBSIDIAN * 0.9;
        rough = 0.24;
        metallic = 0.45;
        F0 = mix(vec3f(0.04), albedo, metallic);
    } else if (matId == MAT_CORE_G) {
        albedo = vec3f(0.75);
        rough = 0.32;
        metallic = 0.0;
        F0 = vec3f(0.04);
    }

    // Mode 1: pure neutral clay/grayscale inspection
    if (lightMode == 1) {
        let lum = dot(albedo, vec3f(0.299, 0.587, 0.114));
        albedo = vec3f(mix(0.26, 0.62, clamp(lum * 8.0, 0.0, 1.0)));
        if (matId == MAT_GOLD) { albedo = vec3f(0.68); }
        if (matId == MAT_CORE_G) { albedo = vec3f(0.82); }
        metallic = 0.0;
        F0 = vec3f(0.04);
        rough = clamp(rough, 0.24, 0.48);
    }

    var col = vec3f(0.0);

    // 1. Arena directional key / fill / rim light based on uLightMode
    var keyDir = vec3f(0.0);
    var keyCol = vec3f(0.0);
    var fillCol = vec3f(0.0);
    if (lightMode == 1) {
        keyDir  = normalize(vec3f(-0.45, 0.78, 0.42));
        keyCol  = vec3f(1.55);
        fillCol = vec3f(0.24);
    } else if (lightMode == 2) {
        // Grazing raking light across wet tiles & metallic bevels
        keyDir  = normalize(vec3f(-0.88, 0.16, 0.44));
        keyCol  = mix(COL_GOLD, COL_WHITEGOLD, 0.5) * 1.45;
        fillCol = COL_OBSIDIAN * 0.35 + COL_COBALT * 0.015;
    } else if (lightMode == 3) {
        // Backlit dramatic rim light
        keyDir  = normalize(vec3f(0.15, 0.28, -0.95));
        keyCol  = mix(COL_CYAN, COL_WHITEGOLD, 0.45) * 1.65;
        fillCol = COL_OBSIDIAN * 0.30 + COL_COBALT * 0.012;
    } else {
        // Hero mode: deep dark arena fill so the arcane beam & rings pop with Pixar contrast
        keyDir  = normalize(vec3f(-0.35, 0.65, -0.68));
        keyCol  = mix(COL_COBALT, COL_CYAN, 0.35) * 0.24;
        fillCol = COL_OBSIDIAN * 0.36 + COL_COBALT * 0.012;
    }

    let sh = calcSoftShadow(p + N * 0.012, keyDir, 0.04, 4.0, loopAngle, openAmt);
    col = col + shadeLightContrib(N, V, keyDir, keyCol * sh, albedo, rough, F0, metallic);

    // Ambient hemisphere fill (subtle, preserves deep wet obsidian contrast)
    let hemi = N.y * 0.5 + 0.5;
    col = col + albedo * fillCol * mix(0.38, 1.05, hemi);

    // 2. Arcane Dynamic Lights (Beam Corridor + Emitter + Two Rings)
    if (emissiveScale > 0.0) {
        // A) Horizontal Beam Line Light (closest point on beam segment)
        let bx = clamp(p.x, EMITTER_X + 0.05, 4.5);
        let beamPt = vec3f(bx, BEAM_Y, 0.0);
        let toBeam = beamPt - p;
        let distB = max(length(toBeam), 0.08);
        let lBeam = toBeam / distB;
        let attenB = 1.0 / (1.0 + 1.45 * distB * distB);

        let emitProx = exp(-max(bx - EMITTER_X, 0.0) * 1.6);
        let downMix  = smoothstep(0.3, 2.4, bx);
        var beamLightCol = mix(COL_CYAN, COL_COBALT, downMix * 0.6);
        beamLightCol = mix(beamLightCol, COL_GOLD, emitProx * 0.72);
        beamLightCol = beamLightCol * ((3.8 + 2.2 * openAmt) * attenB);
        col = col + shadeLightContrib(N, V, lBeam, beamLightCol, albedo, rough, F0, metallic);

        // B) Emitter White-Gold Flare Light
        let emitPt = vec3f(EMITTER_X + 0.04, BEAM_Y, 0.0);
        let toEmit = emitPt - p;
        let distE = max(length(toEmit), 0.12);
        let lEmit = toEmit / distE;
        let attenE = 1.0 / (1.0 + 1.55 * distE * distE);
        let emitLightCol = mix(COL_GOLD, COL_WHITEGOLD, 0.32) * ((6.2 + 2.2 * openAmt) * attenE);
        col = col + shadeLightContrib(N, V, lEmit, emitLightCol, albedo, rough, F0, metallic);

        // C) Two Containment Ring Lights (warm golden-cyan pools on wet tiles)
        let r1Pt = vec3f(RING1_X, BEAM_Y, 0.0);
        let toR1 = r1Pt - p;
        let distR1 = max(length(toR1), 0.14);
        let r1Light = mix(COL_GOLD, COL_CYAN, 0.28) * ((4.2 + 1.4 * openAmt) / (1.0 + 1.85 * distR1 * distR1));
        col = col + shadeLightContrib(N, V, toR1 / distR1, r1Light, albedo, rough, F0, metallic);

        let r2Pt = vec3f(RING2_X, BEAM_Y, 0.0);
        let toR2 = r2Pt - p;
        let distR2 = max(length(toR2), 0.14);
        let r2Light = mix(COL_GOLD, COL_COBALT, 0.34) * ((3.2 + 1.2 * openAmt) / (1.0 + 1.85 * distR2 * distR2));
        col = col + shadeLightContrib(N, V, toR2 / distR2, r2Light, albedo, rough, F0, metallic);

        // D) Wet Obsidian Floor Mirror Reflection of Volumetrics & Environment
        if (matId == MAT_FLOOR) {
            var R = reflect(-V, N);
            R.y = max(R.y, 0.015);
            R = normalize(R);
            let F = fresnelSchlick(max(dot(N, V), 0.0), F0);
            let reflStrength = mix(0.24, 0.94, wetness) * (1.0 - rough * 0.65);

            let envRefl = evalEnvironment(R, lightMode);
            let volRefl = evalVolumetrics(p + N * 0.015, R, 7.5, loopPhase, openAmt, fc);
            col = col + (envRefl * 0.35 + volRefl * 0.92) * (F * 3.0 + vec3f(0.06)) * reflStrength;

            // Glowing etched arcane floor runes along the wet corridor
            col = col + evalFloorRunes(p.xz, loopAngle, openAmt) * 0.85;
        }
    }

    if (lightMode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        return vec3f(g);
    }
    return col;
}

// ============================================================================
// ACES FILMIC TONE MAPPING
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
// MAIN
// ============================================================================
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = max(u.res, vec2f(1.0));
    let uv = (fc - 0.5 * res) / res.y;

    let loopPhase = fract(u.time / 3.0);
    let loopAngle = loopPhase * TAU;
    let openAmt   = clamp(u.open, 0.0, 1.0);

    // Camera setup: 0 = Hero wide-corridor view (open oblique angle on golden rune rings),
    //               1 = ~2.5x Macro on primary golden-rune ring & helical beam core
    var ro = vec3f(0.0);
    var ta = vec3f(0.0);
    var fov = 0.0;
    if (u.cam_mode == 1) {
        ro  = vec3f( 0.62, 0.94, 1.38);
        ta  = vec3f(-0.14, 0.56, 0.00);
        fov = 1.95;
    } else {
        ro  = vec3f( 0.92, 1.56, 3.35);
        ta  = vec3f(-0.22, 0.45, 0.00);
        fov = 1.42;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(cu * uv.x + cv * uv.y + cw * fov);

    // Raymarch 3D scene
    var t = 0.05;
    let tMax = 18.0;
    var hitMat = -1.0;
    for (var i: i32 = 0; i < 84; i = i + 1) {
        let p = ro + rd * t;
        let h = mapScene(p, loopAngle, openAmt);
        if (h.x < 0.0018) {
            hitMat = h.y;
            break;
        }
        t = t + clamp(h.x, 0.012, 0.45);
        if (t > tMax) { break; }
    }

    var col = evalEnvironment(rd, u.light_mode);
    var sceneDist = tMax;

    if (hitMat > 0.0) {
        sceneDist = t;
        let p = ro + rd * t;
        let N = calcNormal(p, loopAngle, openAmt);
        let V = -rd;

        col = shadeSurface(p, N, V, hitMat, loopPhase, openAmt, u.light_mode, fc);

        // Subtle atmospheric distance fog blending into arena background
        let fog = 1.0 - exp(-0.018 * t * t);
        let fogCol = evalEnvironment(rd, u.light_mode);
        col = mix(col, fogCol, clamp(fog, 0.0, 0.88));
    }

    // Add volumetric channeling beam, emitter flare, containment rings & sparks
    if (u.light_mode != 1) {
        let vol = evalVolumetrics(ro, rd, sceneDist, loopPhase, openAmt, fc);
        // Slightly boost rim contrast in grazing/backlit modes
        let volGain = select(select(1.0, 1.05, u.light_mode == 3), 0.92, u.light_mode == 2);
        col = col + vol * volGain;
    }

    // Subtle deep-obsidian lift to avoid pure crushed black (<2% black QA rule, lumMin ~12-16)
    col = max(col, vec3f(0.0));
    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.299, 0.587, 0.114)));
        col = acesFilm(col * 0.95);
    } else {
        col = col + COL_OBSIDIAN * 0.032;
        // Soft radial vignette
        let vig = 1.0 - 0.24 * dot(uv, uv);
        col = col * clamp(vig, 0.65, 1.0);
        col = acesFilm(col * 0.86);
    }

    // Gamma encode
    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));
    return vec4f(col, 1.0);
}
