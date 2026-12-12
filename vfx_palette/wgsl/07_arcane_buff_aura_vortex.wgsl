// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md
// Arcane buff aura: a levitating weathered hexagonal stone altar with a glowing
// cyan nexus disc, translucent cobalt-to-cyan spiral wind-ribbons, amber-gold
// glyph tablets, and golden stardust, over a wet obsidian tiled floor.
// Ported from vfx_palette/lib/07_arcane_buff_aura_vortex.glsl.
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

// ============================================================================
// UNIFIED ARCANE PALETTE (LOCKED)
// ============================================================================
const COL_OBSIDIAN: vec3f = vec3f(0.03, 0.05, 0.12);
const COL_COBALT: vec3f = vec3f(0.08, 0.32, 0.98);
const COL_CYAN: vec3f = vec3f(0.10, 0.85, 1.00);
const COL_GOLD: vec3f = vec3f(1.00, 0.68, 0.18);
const COL_WHITE_GOLD: vec3f = vec3f(1.00, 0.96, 0.86);

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

// ============================================================================
// MATH & NOISE UTILITIES
// ============================================================================
fn rot2D(a: f32) -> mat2x2f {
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
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + vec3f(33.33)));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = fract(p3_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + vec3f(31.32)));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yzx + vec3f(33.33)));
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn noise2D(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (vec2f(3.0) - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn noise3D(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (vec3f(3.0) - 2.0 * f);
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
    return mix(mix(nx00, nx10, uu.y), mix(nx01, nx11, uu.y), uu.z);
}

fn fbm2D(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise2D(p);
        p = m * p * 2.03 + vec2f(17.1, 31.7);
        a = a * 0.5;
    }
    return v;
}

fn fbm3D(p_in: vec3f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    var p = p_in;
    for (var i: i32 = 0; i < 3; i = i + 1) {
        v = v + a * noise3D(p);
        p = p * 2.07 + vec3f(13.3, 29.1, 7.7);
        a = a * 0.5;
    }
    return v;
}

// Voronoi edge distance for sculpted stone fracture cracks
fn voronoiEdge2D(x: vec2f) -> f32 {
    let n = floor(x);
    let f = fract(x);
    var mg = vec2f(0.0);
    var mr = vec2f(0.0);
    var md = 8.0;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let g = vec2f(f32(i), f32(j));
            let o = hash22(n + g);
            let r = g + o - f;
            let d = dot(r, r);
            if (d < md) {
                md = d;
                mr = r;
                mg = g;
            }
        }
    }
    md = 8.0;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let g = mg + vec2f(f32(i), f32(j));
            let o = hash22(n + g);
            let r = g + o - f;
            if (dot(mr - r, mr - r) > 0.0001) {
                md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
            }
        }
    }
    return md;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / max(k, 1e-5);
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

// ============================================================================
// SOLID GEOMETRY SDF: HEXAGONAL STONE ALTAR + WET OBSIDIAN TILED FLOOR
// ============================================================================
fn sdHexPrismY(p: vec3f, r: f32, h: f32, bevel: f32) -> f32 {
    const k: vec3f = vec3f(-0.866025404, 0.5, 0.577350269);
    var q = abs(p.xz);
    q = q - 2.0 * min(dot(k.xy, q), 0.0) * k.xy;
    let d = vec2f(
        length(q - vec2f(clamp(q.x, -k.z * r, k.z * r), r)) * sign(q.y - r),
        abs(p.y) - h
    );
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))) - bevel;
}

// Weathering fracture mask on the hexagonal altar
fn altarCrackField(p: vec3f) -> f32 {
    let ang = atan2(p.z, p.x);
    var uv = vec2f(ang * 1.45, p.y * 2.8);
    // Warp slightly for organic chiseled stone cracks
    uv = uv + vec2f((fbm2D(uv * 2.2) - 0.5) * 0.35);
    let e1 = voronoiEdge2D(uv * 1.55 + vec2f(1.3, 0.7));
    let e2 = voronoiEdge2D(uv * 3.10 + vec2f(4.2, 2.1));
    let crack1 = 1.0 - smoothstep(0.0, 0.065, e1);
    let crack2 = 1.0 - smoothstep(0.0, 0.040, e2);
    // Stronger diagonal fractures on the middle shaft & capstone edge
    let shaftZone = smoothstep(0.18, 0.34, p.y) * smoothstep(1.03, 0.88, p.y);
    return clamp(crack1 * 0.85 + crack2 * 0.35, 0.0, 1.0) * (0.35 + 0.65 * shaftZone);
}

// Returns vec2(distance, materialID)
// matID: 1.0 = wet obsidian floor, 2.0 = sculpted stone altar, 3.0 = glowing cyan nexus disc
fn mapSolid(p: vec3f) -> vec2f {
    // 1. Wet tiled obsidian floor (y = 0) with subtle mortar grooves
    let tileUV = rot2D(0.52) * p.xz * 1.05;
    let tileF = fract(tileUV) - vec2f(0.5);
    let tileEdge = abs(tileF);
    let groove = smoothstep(0.465, 0.495, max(tileEdge.x, tileEdge.y));
    var tileH = -0.008 * groove;
    // Slight per-tile height micro-variation
    let tileID = floor(tileUV);
    tileH = tileH + (hash12(tileID) - 0.5) * 0.004;
    let dFloor = p.y - tileH;

    // 2. Sculpted weathered hexagonal stone altar
    var q = p;
    let rxz = rot2D(0.42) * q.xz;
    q = vec3f(rxz.x, q.y, rxz.y);

    // Bounding optimization outside altar cylinder
    var dAltar = length(q - vec3f(0.0, 0.52, 0.0)) - 1.15;
    var dNexus = 1e5;

    if (dAltar < 0.35) {
        // Tier 1: Wide hexagonal lower plinth
        let dBase1 = sdHexPrismY(q - vec3f(0.0, 0.075, 0.0), 0.72, 0.065, 0.022);
        // Tier 2: Stepped hexagonal upper plinth
        let dBase2 = sdHexPrismY(q - vec3f(0.0, 0.195, 0.0), 0.59, 0.055, 0.020);
        // Tier 3: Main hexagonal column shaft with slight taper
        let taper = mix(0.51, 0.47, clamp((q.y - 0.24) / 0.54, 0.0, 1.0));
        let dShaft = sdHexPrismY(q - vec3f(0.0, 0.52, 0.0), taper, 0.28, 0.022);
        // Tier 4: Flared bevel collar beneath crown
        let dCollar = sdHexPrismY(q - vec3f(0.0, 0.80, 0.0), 0.57, 0.045, 0.024);
        // Tier 5: Thick sculpted hexagonal capstone
        let dCrown = sdHexPrismY(q - vec3f(0.0, 0.93, 0.0), 0.66, 0.075, 0.028);

        dAltar = smin(dBase1, dBase2, 0.025);
        dAltar = smin(dAltar, dShaft, 0.022);
        dAltar = smin(dAltar, dCollar, 0.030);
        dAltar = smin(dAltar, dCrown, 0.022);

        // Recessed circular nexus basin on top of capstone
        let rTop = length(q.xz);
        let dBasin = max(rTop - 0.43, -(q.y - 0.965));
        dAltar = smax(dAltar, -dBasin, 0.022);

        // Secondary shallow bevel ring around the nexus basin
        let dRim = max(abs(rTop - 0.46) - 0.035, -(q.y - 1.005));
        dAltar = smax(dAltar, -dRim, 0.012);

        // Sculpted stone weathering: chipped corners + fracture cracks + rock grain
        let crack = altarCrackField(q);
        let chip = (fbm3D(q * 4.5 + vec3f(2.1, 0.0, 5.3)) - 0.5) * 0.024;
        let grain = (noise3D(q * 18.0) - 0.5) * 0.004;
        // Keep the top nexus lip cleanly readable
        var topProtect = smoothstep(0.42, 0.54, rTop) + smoothstep(0.95, 0.85, q.y);
        topProtect = clamp(topProtect, 0.0, 1.0);
        dAltar = dAltar + (crack * 0.018 + chip * 0.75 + grain) * topProtect;

        // 3. Glowing cyan nexus disc seated inside the basin
        let dDisc = max(rTop - 0.415, abs(q.y - 0.968) - 0.016);
        dNexus = dDisc;
    }

    var res = vec2f(dFloor, 1.0);
    if (dAltar < res.x) { res = vec2f(dAltar, 2.0); }
    if (dNexus < res.x) { res = vec2f(dNexus, 3.0); }
    return res;
}

fn mapDist(p: vec3f) -> f32 {
    return mapSolid(p).x;
}

// Unit-weight tetrahedral normal (exact QA rule: const vec2 k = vec2(1., -1.);)
fn calcNormal(p: vec3f) -> vec3f {
    let eps = 0.0018;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapDist(p + k.xyy * eps) +
        k.yyx * mapDist(p + k.yyx * eps) +
        k.yxy * mapDist(p + k.yxy * eps) +
        k.xxx * mapDist(p + k.xxx * eps)
    );
}

fn calcAO(pos: vec3f, nor: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.02 + 0.11 * f32(i) / 4.0;
        let d = mapDist(pos + h * nor);
        occ = occ + (h - d) * sca;
        sca = sca * 0.82;
    }
    return clamp(1.0 - 2.6 * occ, 0.05, 1.0);
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, mint: f32, maxt: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = mint;
    for (var i: i32 = 0; i < 28; i = i + 1) {
        let h = mapDist(ro + rd * t);
        if (h < 0.001) { return 0.0; }
        res = min(res, k * h / t);
        t = t + clamp(h, 0.02, 0.25);
        if (t > maxt) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

// ============================================================================
// PIXAR-STYLE 3D TRANSLUCENT COBALT-TO-CYAN SPIRAL WIND-RIBBONS
// ============================================================================
// Evaluates local ribbon volumetric emission & opacity at world point p.
// Returns vec4(emissiveRGB, density)
fn evalVortexRibbons(p: vec3f, phase: f32, openAmt: f32) -> vec4f {
    var col = vec3f(0.0);
    var dens = 0.0;

    // ------------------------------------------------------------------------
    // RIBBON A: Grand Sweeping Ascending Magic Ribbon (matches upper-left arc)
    // ------------------------------------------------------------------------
    {
        // Slightly tilt the grand ribbon plane to match the dynamic Pixar sweep
        let pa = p - vec3f(-0.08, 1.05, 0.0);
        let axy = rot2D(0.24) * pa.xy;
        let pa1 = vec3f(axy.x, axy.y, pa.z);
        let ayz = rot2D(-0.18) * pa1.yz;
        let q = vec3f(pa1.x, ayz.x, ayz.y);

        let r = length(q.xz);
        let ang = atan2(q.z, q.x);

        // Spiral rises from y = -0.10 to y = 2.05 * openScale
        let openScale = mix(0.48, 1.0, openAmt);
        let pitch = 0.92 * openScale; // vertical rise per full turn

        // Evaluate 2 nearest spiral turns for seamless 3D ribbon continuity
        let baseTurn = floor((q.y / max(pitch, 0.05)) - (ang + phase) / TAU + 0.5);
        for (var k: i32 = 0; k < 2; k = k + 1) {
            let turn = baseTurn + f32(k) - 0.5;
            let theta = ang + phase + turn * TAU;
            // Normalized progress s along ribbon: 0 at nexus, 1 at upper-left crest
            let s = (theta - phase + 0.4) / (1.85 * TAU);
            if (s > -0.05 && s < 1.08) {
                let sClamp = clamp(s, 0.0, 1.0);
                // Radius expands gracefully from nexus (0.34) to wide sweeping arc (1.62)
                var targetR = mix(0.34, 1.62 * openScale, smoothstep(0.0, 0.88, sClamp));
                // Subtle organic wind wave
                targetR = targetR + 0.09 * sin(sClamp * 9.4247 - phase * 2.0) * sClamp;
                let targetY = -0.06 + sClamp * 1.98 * openScale + 0.08 * cos(sClamp * 6.2831 - phase);

                // Local cross-section coordinates (dr, dy) twisted along ribbon
                var dCross = vec2f(r - targetR, q.y - targetY);
                let twist = 0.55 + sClamp * 0.95;
                dCross = rot2D(twist) * dCross;

                // Ribbon is wide in v (dCross.y) and thin in w (dCross.x)
                let ribbonWidth = mix(0.11, 0.34, sin(sClamp * PI)) * mix(0.65, 1.0, openAmt);
                let ribbonThick = mix(0.035, 0.065, sClamp);

                let vNorm = dCross.y / max(ribbonWidth, 0.02);
                let wNorm = dCross.x / max(ribbonThick, 0.01);

                var env = exp(-wNorm * wNorm * 1.65) * exp(-vNorm * vNorm * 1.35);
                // Smooth head and tail fade
                let ends = smoothstep(0.0, 0.12, sClamp) * smoothstep(1.0, 0.80, sClamp);
                env = env * ends;

                if (env > 0.004) {
                    // Flowing silky streaks along the ribbon (looping seamlessly in 3s!)
                    let flowU = sClamp * 6.0 - phase / TAU * 2.0;
                    let streak1 = 0.5 + 0.5 * sin(vNorm * 7.5 + sin(flowU * TAU) * 1.2);
                    let streak2 = fbm2D(vec2f(flowU * 3.2, vNorm * 2.8 + 1.7));
                    let silky = mix(0.45, 1.35, streak2 * 0.65 + streak1 * 0.35);

                    // Crisp electric-cyan energy vein tracing along the ribbon
                    let veinPos = 0.32 * sin(sClamp * 18.8495 - phase * 2.0) + 0.14 * cos(sClamp * 31.4159 + phase);
                    let dv = (vNorm - veinPos) * 7.5;
                    let vein = exp(-(dv * dv)) * exp(-wNorm * wNorm * 2.5);

                    // Outer cobalt glow -> cyan silky body -> white-gold/cyan electric core
                    var rCol = mix(COL_COBALT, COL_CYAN, smoothstep(-0.2, 0.85, silky * exp(-vNorm * vNorm * 0.5)));
                    rCol = mix(rCol, COL_WHITE_GOLD, vein * 0.85);

                    // Rim-bright edges for translucent ribbon feel
                    let de = (abs(vNorm) - 0.78) * 5.0;
                    let edgeHighlight = exp(-(de * de)) * 0.55;
                    rCol = rCol + COL_CYAN * edgeHighlight;

                    let intensity = env * (0.85 * silky + 1.85 * vein + edgeHighlight) * mix(0.45, 1.15, openAmt);
                    col = col + rCol * intensity;
                    dens = dens + env * 0.55;
                }
            }
        }
    }

    // ------------------------------------------------------------------------
    // RIBBON B: Iconic Central Coiled Spiral Eye (above the nexus disc)
    // ------------------------------------------------------------------------
    {
        // Positioned at y = 1.68, tilted toward the camera so the spiral eye reads clearly
        let pb = p - vec3f(-0.02, 1.66 * mix(0.82, 1.0, openAmt), 0.06);
        let byz = rot2D(0.92) * pb.yz;
        let pb1 = vec3f(pb.x, byz.x, byz.y);
        let bxz = rot2D(0.18) * pb1.xz;
        let q = vec3f(bxz.x, pb1.y, bxz.y);

        let r = length(q.xz);
        let ang = atan2(q.z, q.x);
        let zDist = abs(q.y);

        if (r < 1.15 && zDist < 0.45) {
            // Double-arm logarithmic spiral coiling into the center
            let spiralLog = log(max(r, 0.035)) * 3.1;
            let armPhase = ang * 2.0 - spiralLog - phase * 2.0;
            let armWave = 0.5 + 0.5 * cos(armPhase);
            let armSharp = pow(armWave, 2.4);
            let armCore  = pow(armWave, 8.0);

            let radialEnv = smoothstep(0.02, 0.14, r) * smoothstep(0.92 * mix(0.6, 1.0, openAmt), 0.22, r);
            let thickness = mix(0.055, 0.13, r);
            let dz = zDist / thickness;
            let planeEnv = exp(-(dz * dz));

            // Funnel stem connecting the spiral eye down into the glowing nexus disc
            let swirlDens = radialEnv * planeEnv * (0.28 + 0.95 * armSharp);
            var sCol = mix(COL_COBALT, COL_CYAN, armSharp);
            sCol = mix(sCol, COL_WHITE_GOLD, armCore * 0.72);

            col = col + sCol * swirlDens * mix(0.55, 1.45, openAmt);
            dens = dens + swirlDens * 0.45;
        }
    }

    // ------------------------------------------------------------------------
    // RIBBON C: Rising Plume Funnel (connecting nexus disc to spiral eye)
    // ------------------------------------------------------------------------
    {
        let q = p - vec3f(0.0, 0.98, 0.0);
        if (q.y > -0.02 && q.y < 0.95) {
            let hNorm = clamp(q.y / 0.85, 0.0, 1.0);
            let r = length(q.xz);
            let ang = atan2(q.z, q.x);
            let targetR = mix(0.26, 0.46, smoothstep(0.0, 1.0, hNorm)) + 0.05 * sin(hNorm * 6.2831 - phase);
            let ds = (r - targetR) / 0.11;
            let shell = exp(-(ds * ds));
            let dc = r / 0.28;
            let coreFill = exp(-(dc * dc)) * (1.0 - hNorm * 0.65);
            let twist = 0.5 + 0.5 * sin(ang * 3.0 - hNorm * 7.5 - phase * 2.0);
            let plume = (shell * (0.45 + 0.75 * twist) + coreFill * 0.55) * smoothstep(0.0, 0.08, hNorm) * smoothstep(1.0, 0.65, hNorm);
            let pCol = mix(COL_CYAN, COL_WHITE_GOLD, clamp(coreFill * 0.85 + pow(twist, 4.0) * 0.4, 0.0, 1.0));
            col = col + pCol * plume * mix(0.60, 1.25, openAmt);
            dens = dens + plume * 0.35;
        }
    }

    // ------------------------------------------------------------------------
    // RIBBON D: Low Ground-Hugging Orbital Ribbon (sweeping around pedestal)
    // ------------------------------------------------------------------------
    {
        let pd = p - vec3f(0.12, 0.48, -0.05);
        let dxy = rot2D(-0.22) * pd.xy;
        let pd1 = vec3f(dxy.x, dxy.y, pd.z);
        let dyz = rot2D(0.14) * pd1.yz;
        let q = vec3f(pd1.x, dyz.x, dyz.y);

        let r = length(q.xz);
        let ang = atan2(q.z, q.x);
        let targetR = 1.28 * mix(0.85, 1.0, openAmt) + 0.18 * sin(ang - phase);
        let targetY = 0.12 * sin(ang - phase + 0.6);

        let dCross = rot2D(0.35) * vec2f(r - targetR, q.y - targetY);
        let wNorm = dCross.x / 0.055;
        let vNorm = dCross.y / 0.17;
        var env = exp(-wNorm * wNorm * 1.8) * exp(-vNorm * vNorm * 1.4);

        // Fade slightly on the very front-left so the pedestal base stays super clear
        let arcMask = 0.55 + 0.45 * sin(ang - 0.8);
        env = env * arcMask;

        if (env > 0.004) {
            let flow = 0.5 + 0.5 * sin(ang * 4.0 - phase * 2.0 + vNorm * 3.0);
            let dt = (vNorm - 0.35) * 6.0;
            let thinLine = exp(-(dt * dt));
            var lCol = mix(COL_COBALT, COL_CYAN, 0.35 + 0.65 * flow);
            lCol = mix(lCol, COL_WHITE_GOLD, thinLine * 0.55);
            col = col + lCol * env * (0.65 + 0.85 * thinLine) * mix(0.40, 0.95, openAmt);
            dens = dens + env * 0.35;
        }
    }

    return vec4f(col, dens);
}

// ============================================================================
// LEVITATING GLOWING AMBER-GOLD GLYPH TABLETS / CARDS (EXACT 3D RAY-QUAD)
// ============================================================================
fn sdSegment2D(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
    return length(pa - ba * h);
}

// Draws crisp glowing golden arcane rune sigil inside local card UV q in [-1, 1]^2
fn evalGlyphPattern(q: vec2f, variant: i32) -> f32 {
    // Outer card border (tall diamond-tablet / tarot proportion)
    let b = abs(q) - vec2f(0.76, 0.90);
    let boxD = length(max(b, vec2f(0.0))) + min(max(b.x, b.y), 0.0);
    var border = smoothstep(0.11, 0.025, abs(boxD));
    // Subtle inner fill
    var fill = smoothstep(0.02, -0.05, boxD) * 0.14;

    // Inner rune sigil
    var dRune = 1e5;
    if (variant == 0) {
        // Hourglass / Gemini arcane sigil
        dRune = min(dRune, sdSegment2D(q, vec2f(-0.42, 0.52), vec2f(0.42, 0.52)));
        dRune = min(dRune, sdSegment2D(q, vec2f(-0.42, -0.52), vec2f(0.42, -0.52)));
        dRune = min(dRune, sdSegment2D(q, vec2f(-0.34, 0.50), vec2f(0.34, -0.50)));
        dRune = min(dRune, sdSegment2D(q, vec2f(0.34, 0.50), vec2f(-0.34, -0.50)));
        dRune = min(dRune, abs(length(q) - 0.22));
    } else if (variant == 1) {
        // Compass diamond star sigil
        let diam = abs(q.x) * 1.15 + abs(q.y) * 0.85 - 0.52;
        dRune = min(dRune, abs(diam));
        dRune = min(dRune, sdSegment2D(q, vec2f(0.0, -0.62), vec2f(0.0, 0.62)));
        dRune = min(dRune, sdSegment2D(q, vec2f(-0.46, 0.0), vec2f(0.46, 0.0)));
    } else if (variant == 2) {
        // Circled arcane eye / sun sigil
        dRune = min(dRune, abs(length(q) - 0.42));
        dRune = min(dRune, abs(length(q) - 0.15));
        dRune = min(dRune, sdSegment2D(q, vec2f(-0.45, -0.45), vec2f(0.45, 0.45)));
        dRune = min(dRune, sdSegment2D(q, vec2f(-0.45, 0.45), vec2f(0.45, -0.45)));
    } else {
        // Twin-arc hourglass rune (no outer box, floating rune sigil!)
        border = border * 0.25;
        fill = fill * 0.2;
        dRune = min(dRune, sdSegment2D(q, vec2f(-0.48, 0.60), vec2f(0.48, 0.60)));
        dRune = min(dRune, sdSegment2D(q, vec2f(-0.48, -0.60), vec2f(0.48, -0.60)));
        let arcL = abs(length(q - vec2f(-0.62, 0.0)) - 0.44);
        let arcR = abs(length(q - vec2f(0.62, 0.0)) - 0.44);
        if (abs(q.y) < 0.60) {
            dRune = min(dRune, min(arcL, arcR));
        }
    }

    let runeGlow = smoothstep(0.11, 0.02, dRune);
    return clamp(border * 0.95 + runeGlow * 1.15 + fill, 0.0, 1.5);
}

fn evalGlyphTablets(ro: vec3f, rd: vec3f, maxT: f32, phase: f32, openAmt: f32) -> vec3f {
    var accum = vec3f(0.0);

    for (var i: i32 = 0; i < 16; i = i + 1) {
        let fi = f32(i);
        let h1 = hash11(fi * 13.7 + 1.3);
        let h2 = hash11(fi * 29.1 + 4.7);

        // Three orbital tiers: upper grand arc (0..7), mid swirl (8..11), low floor ring (12..15)
        var center = vec3f(0.0);
        var cardSize = 0.0;
        if (i < 8) {
            let a = (fi / 8.0) * TAU + phase * 1.0 + 0.3;
            let r = mix(1.25, 1.85, h1) * mix(0.65, 1.0, openAmt);
            let y = mix(1.55, 2.95, h2) * mix(0.75, 1.0, openAmt) + 0.12 * sin(phase + fi * 1.7);
            center = vec3f(cos(a) * r - 0.08, y, sin(a) * r);
            cardSize = mix(0.11, 0.16, h1);
        } else if (i < 12) {
            let a = ((fi - 8.0) / 4.0) * TAU - phase * 1.0 + 0.8;
            let r = mix(0.62, 1.10, h1) * mix(0.70, 1.0, openAmt);
            let y = mix(1.05, 1.85, h2) + 0.08 * cos(phase + fi * 2.1);
            center = vec3f(cos(a) * r, y, sin(a) * r);
            cardSize = mix(0.085, 0.12, h2);
        } else {
            let a = ((fi - 12.0) / 4.0) * TAU + phase * 1.0 + 1.4;
            let r = mix(1.25, 1.78, h1);
            let y = mix(0.22, 0.62, h2) + 0.06 * sin(phase + fi * 2.3);
            center = vec3f(cos(a) * r, y, sin(a) * r);
            cardSize = mix(0.12, 0.165, h1);
        }

        // Oriented card basis: tangent + tilted slightly toward camera
        let toCenter = normalize(vec3f(center.x, 0.0, center.z) + vec3f(0.001));
        let normal = normalize(mix(toCenter, normalize(ro - center), 0.55));
        var up = normalize(vec3f(sin(fi * 2.3 + phase) * 0.35, 1.0, cos(fi * 1.7) * 0.35));
        let right = normalize(cross(up, normal));
        up = cross(normal, right);

        // Analytical ray-plane intersection
        let denom = dot(rd, normal);
        if (abs(denom) > 0.02) {
            let t = dot(center - ro, normal) / denom;
            if (t > 0.15 && t < maxT) {
                let hit = ro + rd * t;
                let rel = hit - center;
                let uv = vec2f(dot(rel, right), dot(rel, up)) / cardSize;

                // Soft bloom halo around card
                let radialDist = length(uv);
                if (radialDist < 2.2) {
                    let halo = exp(-radialDist * radialDist * 1.8) * 0.22;
                    var glyph = 0.0;
                    if (abs(uv.x) < 1.05 && abs(uv.y) < 1.15) {
                        glyph = evalGlyphPattern(uv, i & 3);
                    }
                    let pulse = 0.85 + 0.15 * sin(phase * 2.0 + fi * 1.9);
                    let gCol = mix(COL_GOLD, COL_WHITE_GOLD, clamp(glyph * 0.65, 0.0, 1.0));
                    accum = accum + gCol * (glyph * 1.65 + halo) * pulse * mix(0.45, 1.0, openAmt);
                }
            }
        }
    }
    return accum;
}

// ============================================================================
// SPARKLING GOLDEN STARDUST MOTES (ANALYTICAL RAY-POINT PROXIMITY)
// ============================================================================
fn evalStardust(ro: vec3f, rd: vec3f, maxT: f32, phase: f32, openAmt: f32) -> vec3f {
    var accum = vec3f(0.0);

    for (var i: i32 = 0; i < 36; i = i + 1) {
        let fi = f32(i);
        let h1 = hash11(fi * 19.3 + 0.7);
        let h2 = hash11(fi * 37.9 + 2.1);
        let h3 = hash11(fi * 53.1 + 5.9);

        var mp = vec3f(0.0);
        var size = 0.0;
        if (i < 18) {
            // Dense shimmering golden stardust pooling around the pedestal base
            let a = (fi / 18.0) * TAU + phase * 1.0 + h1 * 0.6;
            let r = mix(0.76, 1.38, h2);
            let y = mix(0.04, 0.52, h3 * h3) + 0.04 * sin(phase * 2.0 + fi * 3.1);
            mp = vec3f(cos(a) * r, y, sin(a) * r);
            size = mix(0.012, 0.024, h1);
        } else {
            // Golden stardust trailing along the upper sweeping ribbons
            let a = ((fi - 18.0) / 18.0) * TAU + phase * 1.0 + h2 * 0.9;
            let r = mix(0.85, 1.82, h1) * mix(0.65, 1.0, openAmt);
            let y = mix(1.20, 2.95, h3) * mix(0.75, 1.0, openAmt) + 0.08 * cos(phase + fi * 2.7);
            mp = vec3f(cos(a) * r - 0.06, y, sin(a) * r);
            size = mix(0.011, 0.022, h2);
        }

        // Closest point on ray to mote position
        let toM = mp - ro;
        let t = dot(toM, rd);
        if (t > 0.1 && t < maxT) {
            let closest = ro + rd * t;
            let d = length(closest - mp);
            let dcore = d / size;
            let core = exp(-(dcore * dcore));
            let dglow = d / (size * 4.2);
            let glow = exp(-(dglow * dglow)) * 0.28;
            let twinkle = 0.65 + 0.35 * sin(phase * 3.0 + fi * 4.7);
            let mCol = mix(COL_GOLD, COL_WHITE_GOLD, core);
            accum = accum + mCol * (core * 2.2 + glow) * twinkle * mix(0.55, 1.0, openAmt);
        }
    }
    return accum;
}

// ============================================================================
// MATERIAL SHADING & LIGHTING
// ============================================================================
fn shadeSolid(p_in: vec3f, n_in: vec3f, v: vec3f, matID: f32, phase: f32, openAmt: f32, emissiveScale: f32) -> vec3f {
    var p = p_in;
    var n = n_in;

    // Key, fill, and rim directions depending on uLightMode
    var keyDir  = normalize(vec3f(-0.55, 0.78, 0.42));
    var keyCol  = vec3f(0.62, 0.70, 0.88) * 1.15;
    var fillCol = vec3f(0.14, 0.20, 0.34);

    if (u.light_mode == 1) {
        // Pure neutral studio grayscale clay mode
        keyDir  = normalize(vec3f(0.55, 0.82, 0.52));
        keyCol  = vec3f(1.15);
        fillCol = vec3f(0.28);
    } else if (u.light_mode == 2) {
        // Dramatic grazing raking light
        keyDir  = normalize(vec3f(0.92, 0.22, 0.32));
        keyCol  = vec3f(1.15, 0.92, 0.72) * 1.55;
        fillCol = vec3f(0.08, 0.12, 0.22);
    } else if (u.light_mode == 3) {
        // Strong backlit rim silhouette
        keyDir  = normalize(vec3f(-0.18, 0.42, -0.88));
        keyCol  = vec3f(0.55, 0.85, 1.15) * 1.85;
        fillCol = vec3f(0.08, 0.12, 0.20);
    }

    let ao = calcAO(p, n);
    let shadow = calcSoftShadow(p + n * 0.012, keyDir, 0.03, 5.0, 10.0);
    let ndl = max(dot(n, keyDir), 0.0);
    let hVec = normalize(keyDir + v);
    let ndh = max(dot(n, hVec), 0.0);
    let ndv = max(dot(n, v), 0.001);

    // Local arcane emissive point lights:
    // 1. Cyan nexus light at top of altar (0, 1.12, 0)
    let nexusPos = vec3f(0.0, 1.12, 0.0);
    let toNexus = nexusPos - p;
    let dNexus = length(toNexus);
    let lNexus = toNexus / max(dNexus, 0.001);
    let attNexus = 1.0 / (1.0 + 0.55 * dNexus * dNexus);
    let ndlNexus = max(dot(n, lNexus), 0.0);

    // 2. Upper cyan vortex ribbon glow light (-0.1, 2.05, 0.0)
    let vortexPos = vec3f(-0.10, 2.05, 0.0);
    let toVortex = vortexPos - p;
    let dVortex = length(toVortex);
    let lVortex = toVortex / max(dVortex, 0.001);
    let attVortex = 1.0 / (1.0 + 0.28 * dVortex * dVortex);
    let ndlVortex = max(dot(n, lVortex), 0.0);

    // 3. Warm golden stardust ring light around the pedestal base
    let rXZ = length(p.xz);
    let goldRingDist = length(vec2f(rXZ - 0.92, p.y - 0.12));
    let attGold = 1.0 / (1.0 + 2.8 * goldRingDist * goldRingDist);

    var col = vec3f(0.0);

    if (matID < 1.5) {
        // --------------------------------------------------------------------
        // MATERIAL 1: WET OBSIDIAN TILED ARENA FLOOR
        // --------------------------------------------------------------------
        let tileUV = rot2D(0.52) * p.xz * 1.05;
        let tileID = floor(tileUV);
        let tileF  = fract(tileUV) - vec2f(0.5);
        let groove = smoothstep(0.455, 0.495, max(abs(tileF.x), abs(tileF.y)));

        // Wet puddle mask & micro-roughness variation
        let puddle = fbm2D(p.xz * 1.45 + vec2f(3.1, 7.4));
        let tileVar = hash12(tileID);
        var roughness = mix(0.08, 0.34, smoothstep(0.32, 0.72, puddle) * (1.0 - groove * 0.5));
        roughness = mix(roughness, 0.72, groove);

        // Micro-bump normal perturbation on wet tiles
        let microN = fbm2D(p.xz * 12.0);
        n = normalize(n + vec3f(microN - 0.5, 0.0, fbm2D(p.xz * 12.0 + vec2f(9.2)) - 0.5) * mix(0.025, 0.09, roughness));

        var albedo = COL_OBSIDIAN * (0.75 + 0.45 * tileVar) * (1.0 - 0.65 * groove);
        if (u.light_mode == 1) {
            albedo = vec3f(0.24) * (0.85 + 0.25 * tileVar) * (1.0 - 0.5 * groove);
        }

        // Diffuse + Specular
        let specPow = mix(96.0, 12.0, roughness);
        let fresnel = 0.04 + 0.96 * pow(1.0 - ndv, 4.0);
        let specKey = pow(ndh, specPow) * mix(1.4, 0.2, roughness);

        col = albedo * (fillCol * ao + keyCol * ndl * shadow);
        col = col + keyCol * specKey * shadow * (0.4 + 0.8 * fresnel);

        // Emissive reflections & pools on the wet obsidian floor
        if (emissiveScale > 0.01) {
            // Cyan/cobalt vortex reflection on wet floor
            let reflDir = reflect(-v, n);
            let rSample1 = p + reflDir * clamp((1.55 - p.y) / max(reflDir.y, 0.15), 0.1, 4.0);
            let rSample2 = p + reflDir * clamp((2.25 - p.y) / max(reflDir.y, 0.15), 0.1, 5.5);
            let vRefl = evalVortexRibbons(rSample1, phase, openAmt) * 0.55
                      + evalVortexRibbons(rSample2, phase, openAmt) * 0.45;

            let gloss = 1.0 - roughness;
            col = col + vRefl.rgb * gloss * (0.28 + 0.75 * fresnel) * emissiveScale * (1.0 - 0.6 * groove);

            // Subtle slate-blue ambient sky reflection on wet tiles (matches top-right sheen in ref)
            let skyRefl = mix(COL_OBSIDIAN * 1.4, vec3f(0.14, 0.24, 0.42), smoothstep(0.0, 0.7, reflDir.y));
            col = col + skyRefl * gloss * fresnel * 0.45 * ao;

            // Direct cyan vortex + nexus bounce lighting on floor
            col = col + albedo * COL_CYAN * ndlVortex * attVortex * 1.15 * emissiveScale * mix(0.45, 1.0, openAmt);

            // Warm golden stardust glow pool around pedestal base on wet tiles
            let dgp = (rXZ - 0.92) / 0.48;
            let goldPool = exp(-(dgp * dgp)) * (0.65 + 0.35 * sin(atan2(p.z, p.x) * 3.0 + phase));
            col = col + (albedo * 2.0 + vec3f(0.08)) * COL_GOLD * goldPool * (0.45 + 0.85 * gloss) * emissiveScale * mix(0.5, 1.0, openAmt);
        }

        // Distance atmospheric depth fade (keep floor above pure black)
        let distFade = smoothstep(3.5, 16.0, length(p.xz));
        let horizonCol = select(COL_OBSIDIAN * 0.95, vec3f(0.12), u.light_mode == 1);
        col = mix(col, horizonCol, distFade * 0.78);
    } else if (matID < 2.5) {
        // --------------------------------------------------------------------
        // MATERIAL 2: SCULPTED WEATHERED HEXAGONAL STONE ALTAR
        // --------------------------------------------------------------------
        var q = p;
        let qxz = rot2D(0.42) * q.xz;
        q = vec3f(qxz.x, q.y, qxz.y);
        let crack = altarCrackField(q);
        let grain = fbm3D(q * 11.0);
        let fineGrain = noise3D(q * 34.0);

        // Weathered warm-cool limestone albedo
        var stoneBase = mix(vec3f(0.46, 0.44, 0.41), vec3f(0.64, 0.61, 0.56), grain);
        stoneBase = stoneBase * (0.88 + 0.22 * fineGrain);
        // Darken crevices & fractures
        stoneBase = stoneBase * mix(1.0, 0.32, smoothstep(0.15, 0.75, crack));

        // Subtle olive-moss patina tucked at the plinth-to-shaft seam (matches 07.png!)
        let dm = (p.y - 0.24) / 0.085;
        let mossZone = exp(-(dm * dm)) * smoothstep(0.32, 0.72, fbm3D(q * 6.5 + vec3f(3.1)));
        let mossCol = vec3f(0.24, 0.31, 0.14);
        var albedo = mix(stoneBase, mossCol, mossZone * 0.78);

        if (u.light_mode == 1) {
            let l = dot(albedo, vec3f(0.299, 0.587, 0.114));
            albedo = vec3f(l);
        }

        let spec = pow(ndh, 24.0) * 0.18 * (1.0 - crack * 0.7);
        col = albedo * (fillCol * ao + keyCol * ndl * shadow) + keyCol * spec * shadow;

        // Rim light accent on chiseled edges
        let rim = pow(1.0 - ndv, 3.0) * ao;
        let rimColLit = select(vec3f(0.16, 0.36, 0.58), vec3f(0.20), u.light_mode == 1);
        let rimScale = select(0.45, 1.6, u.light_mode == 3);
        col = col + rimColLit * rim * rimScale;

        // Emissive arcane bounce lighting on the sculpted stone
        if (emissiveScale > 0.01) {
            // Bright cyan inner glow on the top nexus basin rim & upper capstone
            let topMask = smoothstep(0.72, 1.01, p.y);
            let basinProximity = smoothstep(0.66, 0.40, length(p.xz)) * smoothstep(0.86, 1.0, p.y);
            col = col + albedo * COL_CYAN * (ndlNexus * attNexus * 2.2 + basinProximity * 2.6) * emissiveScale;
            col = col + albedo * mix(COL_COBALT, COL_CYAN, 0.5) * ndlVortex * attVortex * 1.1 * (0.4 + 0.6 * topMask) * emissiveScale * mix(0.5, 1.0, openAmt);

            // Warm golden stardust up-lighting on lower plinth & shaft facets
            let lowMask = smoothstep(0.75, 0.05, p.y);
            col = col + albedo * COL_GOLD * attGold * lowMask * 1.15 * emissiveScale * mix(0.5, 1.0, openAmt);
        }
    } else {
        // --------------------------------------------------------------------
        // MATERIAL 3: GLOWING CYAN NEXUS DISC (CROWN OF ALTAR)
        // --------------------------------------------------------------------
        let r = length(p.xz);
        let rNorm = clamp(r / 0.415, 0.0, 1.0);
        let ang = atan2(p.z, p.x);

        // Concentric pulsing cyan energy rings + spiral ripple
        let ripple = 0.5 + 0.5 * sin(rNorm * 18.8495 - phase * 2.0);
        let swirl = 0.5 + 0.5 * sin(ang * 2.0 + rNorm * 8.0 - phase * 2.0);
        let coreGlow = exp(-rNorm * rNorm * 2.8);

        var nexusCol = mix(COL_COBALT, COL_CYAN, smoothstep(1.0, 0.15, rNorm));
        nexusCol = mix(nexusCol, COL_WHITE_GOLD, clamp(coreGlow * 0.95 + ripple * 0.25 * (1.0 - rNorm), 0.0, 1.0));
        let intensity = (1.35 + 1.85 * coreGlow + 0.45 * ripple * swirl) * mix(0.65, 1.25, openAmt);

        if (u.light_mode == 1) {
            col = vec3f(0.45 + 0.20 * coreGlow) * (0.5 + 0.5 * ndl) * ao;
        } else {
            col = nexusCol * intensity * emissiveScale + vec3f(0.08, 0.14, 0.20) * (1.0 - emissiveScale);
        }
    }

    return col;
}

// ============================================================================
// ACES FILMIC TONE MAPPING
// ============================================================================
fn acesToneMap(x: vec3f) -> vec3f {
    let xm = max(x, vec3f(0.0));
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((xm * (a * xm + b)) / (xm * (c * xm + d) + e), vec3f(0.0), vec3f(1.0));
}

// ============================================================================
// MAIN RENDER ENTRY
// ============================================================================
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = max(u.res, vec2f(1.0));
    let uv = (fc - 0.5 * res) / min(res.x, res.y);

    // Seamless 3.0s loop phase
    let phase = TAU * fract(u.time / 3.0);
    let openAmt = clamp(u.open, 0.0, 1.0);
    let emissiveScale = select(1.0, 0.0, u.light_mode == 1);

    // Camera setup: 0 = Hero Pixar 3/4 wide, 1 = ~2.5x Macro on sculpted altar & nexus
    var ro = vec3f(0.0);
    var ta = vec3f(0.0);
    var focal = 0.0;
    if (u.cam_mode == 1) {
        ro = vec3f(0.42, 1.68, 1.88);
        ta = vec3f(0.0, 0.86, 0.0);
        focal = 2.05;
    } else {
        ro = vec3f(0.22, 2.55, 4.45);
        ta = vec3f(-0.02, 1.32, 0.0);
        focal = 1.62;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + focal * cw);

    // Background deep obsidian studio/arena gradient
    var bgCol = mix(COL_OBSIDIAN * 0.72, COL_OBSIDIAN * 1.45, smoothstep(-0.2, 0.55, rd.y));
    if (u.light_mode == 1) {
        bgCol = vec3f(0.11 + 0.06 * smoothstep(-0.2, 0.6, rd.y));
    }

    // ------------------------------------------------------------------------
    // 1. RAYMARCH SOLID GEOMETRY (HEXAGONAL ALTAR + WET OBSIDIAN FLOOR)
    // ------------------------------------------------------------------------
    var tSolid = 0.0;
    var matID = 0.0;
    var hitSolid = false;
    let MAX_DIST = 26.0;

    for (var i: i32 = 0; i < 84; i = i + 1) {
        let p = ro + rd * tSolid;
        let resMap = mapSolid(p);
        if (resMap.x < 0.0012) {
            matID = resMap.y;
            hitSolid = true;
            break;
        }
        tSolid = tSolid + resMap.x * 0.92;
        if (tSolid > MAX_DIST) { break; }
    }

    var col = bgCol;
    if (hitSolid) {
        let p = ro + rd * tSolid;
        let n = calcNormal(p);
        col = shadeSolid(p, n, -rd, matID, phase, openAmt, emissiveScale);
    } else {
        tSolid = MAX_DIST;
    }

    // ------------------------------------------------------------------------
    // 2. VOLUMETRIC RAYMARCH: TRANSLUCENT COBALT-TO-CYAN SPIRAL WIND-RIBBONS
    // ------------------------------------------------------------------------
    // Intersect ray with bounding sphere around vortex (center (0, 1.55, 0), radius 2.55)
    let vCenter = vec3f(0.0, 1.55, 0.0);
    let vRadius = 2.55;
    let oc = ro - vCenter;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - vRadius * vRadius;
    let disc = b * b - c;

    if (disc > 0.0) {
        let sqrtD = sqrt(max(disc, 0.0));
        let tNear = max(0.1, -b - sqrtD);
        let tFar  = min(tSolid, -b + sqrtD);

        if (tFar > tNear) {
            let VOL_STEPS: i32 = 44;
            let dt = (tFar - tNear) / f32(VOL_STEPS);
            // Blue-noise-like per-pixel jitter to eliminate slice banding
            let jitter = hash12(fc + vec2f(fract(u.time * 13.7) * 100.0));
            var t = tNear + dt * jitter;

            var volAccum = vec3f(0.0);
            var transmittance = 1.0;

            for (var i: i32 = 0; i < VOL_STEPS; i = i + 1) {
                let vp = ro + rd * t;
                let vr = evalVortexRibbons(vp, phase, openAmt);
                if (vr.w > 0.002) {
                    if (u.light_mode == 1) {
                        // Muted subtle translucent mist silhouette in grayscale mode
                        let gLum = dot(vr.rgb, vec3f(0.299, 0.587, 0.114)) * 0.14;
                        volAccum = volAccum + vec3f(gLum) * dt * transmittance;
                        transmittance = transmittance * exp(-vr.w * dt * 0.25);
                    } else {
                        volAccum = volAccum + vr.rgb * dt * 1.45 * transmittance;
                        // Gentle translucent absorption so overlapping ribbons have depth
                        transmittance = transmittance * exp(-vr.w * dt * 0.55);
                    }
                    if (transmittance < 0.04) { break; }
                }
                t = t + dt;
            }

            col = col * mix(1.0, transmittance, 0.65) + volAccum;
        }
    }

    // ------------------------------------------------------------------------
    // 3. LEVITATING GLOWING AMBER-GOLD GLYPH TABLETS & SPARKLING STARDUST
    // ------------------------------------------------------------------------
    if (emissiveScale > 0.01) {
        let glyphs = evalGlyphTablets(ro, rd, tSolid, phase, openAmt);
        let dust   = evalStardust(ro, rd, tSolid, phase, openAmt);
        col = col + glyphs + dust;

        // Soft atmospheric cyan halo blooming from the nexus core
        let toCore = vec3f(0.0, 1.08, 0.0) - ro;
        let tCore = dot(toCore, rd);
        if (tCore > 0.0 && tCore < tSolid + 0.6) {
            let dCore = length(ro + rd * tCore - vec3f(0.0, 1.08, 0.0));
            let halo = exp(-dCore * dCore * 3.8) * 0.32 * mix(0.5, 1.0, openAmt);
            col = col + mix(COL_CYAN, COL_WHITE_GOLD, exp(-dCore * dCore * 10.0)) * halo;
        }
    }

    // ------------------------------------------------------------------------
    // 4. POST-PROCESSING: ACES TONE MAP + GAMMA + SUBTLE VIGNETTE
    // ------------------------------------------------------------------------
    if (u.light_mode == 1) {
        // Guarantee pure neutral grayscale output in mode 1
        let lum = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(lum);
    }

    // Subtle filmic vignette preserving brightness (>2% black guard)
    let vig = 1.0 - 0.22 * dot(uv, uv);
    col = col * clamp(vig, 0.68, 1.0);

    // Exposure & ACES filmic curve
    col = acesToneMap(col * 0.92);

    // Gamma correction (sRGB approx)
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    // Lift deep floor slightly to ensure <2% pure black while keeping wet obsidian richness
    let lift = vec3f(0.012, 0.016, 0.028) * select(1.0, 0.0, u.light_mode == 1)
             + vec3f(0.015) * select(0.0, 1.0, u.light_mode == 1);
    col = max(col, lift);

    return vec4f(col, 1.0);
}
