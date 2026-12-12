// Arcane chain lightning arc — three sculpted obsidian obelisk pylons wreathed in
// chain-lightning plasma, golden floating runes, drifting embers and a wet tiled
// obsidian floor with true planar reflections.
// Ported from vfx_palette/lib/09_arcane_chain_lightning_arc.glsl.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-vfx_palette-lib-09-arcane-chain-lightning-arc
// Hash adapted from David Hoskins (Hash without Sine); Narkowicz ACES fit;
// Quilez tetrahedral SDF normal. See THIRD_PARTY_NOTICES.md.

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
const COL_FLOOR: vec3f = vec3f(0.03, 0.05, 0.12);
const COL_COBALT: vec3f = vec3f(0.08, 0.32, 0.98);
const COL_CYAN: vec3f = vec3f(0.10, 0.85, 1.00);
const COL_GOLD: vec3f = vec3f(1.00, 0.68, 0.18);
const COL_CORE: vec3f = vec3f(1.00, 0.96, 0.86);

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

// Pylon world base centers & tip apexes
const P0_BASE: vec3f = vec3f(-1.26, 0.0, 0.66);
const P1_BASE: vec3f = vec3f(0.04, 0.0, -0.78);
const P2_BASE: vec3f = vec3f(1.30, 0.0, 0.60);

const P0_H: f32 = 1.36;
const P1_H: f32 = 1.44;
const P2_H: f32 = 1.38;

const P0_TIP: vec3f = vec3f(-1.26, 1.36, 0.66);
const P1_TIP: vec3f = vec3f(0.04, 1.44, -0.78);
const P2_TIP: vec3f = vec3f(1.30, 1.38, 0.60);

const MAT_FLOOR: f32 = 1.0;
const MAT_PEDESTAL: f32 = 2.0;
const MAT_OBSIDIAN: f32 = 3.0;

const BRIDGE_SEGS: i32 = 8;
const WHIP_SEGS: i32 = 10;

// ============================================================================
// DETERMINISTIC HASHES & NOISE (NaN-SAFE)
// ============================================================================
fn hash11(_arg_p: f32) -> f32 {
    var p = _arg_p;
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn hash31(p: f32) -> vec3f {
    var p3 = fract(vec3f(p) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xxy + p3.yzz) * p3.zyx);
}

fn hash33(_arg_p3: vec3f) -> vec3f {
    var p3 = _arg_p3;
    p3 = fract(p3 * vec3f(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let a = hash12(i + vec2f(0.0, 0.0));
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fn fbm2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, 0.60, -0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise2(p);
        p = m * p * 2.03 + vec2f(11.3, 7.1);
        a *= 0.5;
    }
    return v;
}

// 3D Voronoi cell + fracture edge distance for obsidian crystal facets & veins
fn voronoi3Edge(x: vec3f) -> vec2f {
    let n = floor(x);
    let f = fract(x);
    var md1 = 8.0;
    var md2 = 8.0;
    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let o = hash33(n + g);
                let r = g + o - f;
                let d = dot(r, r);
                if (d < md1) {
                    md2 = md1;
                    md1 = d;
                } else if (d < md2) {
                    md2 = d;
                }
            }
        }
    }
    let d1 = sqrt(max(md1, 1e-6));
    let d2 = sqrt(max(md2, 1e-6));
    return vec2f(d1, d2 - d1);
}

// ============================================================================
// SDF PRIMITIVES & SCULPTED OBELISK PYLONS
// ============================================================================
fn sdHex2D(_arg_p: vec2f, r: f32) -> f32 {
    var p = _arg_p;
    const k: vec3f = vec3f(-0.866025404, 0.5, 0.577350269);
    p = abs(p);
    p -= 2.0 * min(dot(k.xy, p), 0.0) * k.xy;
    p -= vec2f(clamp(p.x, -k.z * r, k.z * r), r);
    return length(p) * sign(p.y);
}

fn sdBevelHexTier(p: vec3f, y0: f32, y1: f32, r: f32, bevel: f32) -> f32 {
    let h = 0.5 * (y1 - y0);
    let yc = 0.5 * (y0 + y1);
    let dy = abs(p.y - yc) - h;
    let dh = sdHex2D(p.xz, r);
    // Chamfer top rim
    let chamf = dh + max(p.y - (y1 - bevel), 0.0) * 0.85;
    let q = vec2f(max(dh, chamf), dy);
    return min(max(q.x, q.y), 0.0) + length(max(q, vec2f(0.0))) - 0.008;
}

fn opU(a: vec2f, b: vec2f) -> vec2f {
    return select(b, a, a.x < b.x);
}

fn sdPylon(p: vec3f, basePos: vec3f, height: f32, yaw: f32) -> vec2f {
    var q = p - basePos;
    // Quick bounding sphere/cylinder reject
    let rBound = length(vec2f(max(length(q.xz) - 0.56, 0.0), max(abs(q.y - height * 0.5) - (height * 0.55 + 0.12), 0.0)));
    if (rBound > 0.35) {
        return vec2f(rBound + 0.25, MAT_OBSIDIAN);
    }

    let qRot = rot2(yaw) * q.xz;
    q = vec3f(qRot.x, q.y, qRot.y);

    // 1. Floor medallion ring
    let rXZ = length(q.xz);
    var dRing = max(rXZ - 0.48, abs(q.y - 0.009) - 0.009);
    dRing = max(dRing, -(abs(rXZ - 0.445) - 0.008) * 0.5 - (0.014 - q.y));

    // 2. Two-tier beveled hexagonal stone pedestal
    let dTier1 = sdBevelHexTier(q, 0.0, 0.088, 0.355, 0.025);
    let dTier2 = sdBevelHexTier(q, 0.082, 0.162, 0.295, 0.024);
    let dPed = min(dRing, min(dTier1, dTier2));

    // 3. Tapered faceted obsidian obelisk shaft + chiseled pyramid apex
    let shoulderY = height - 0.29;
    let tShaft = clamp((q.y - 0.15) / max(shoulderY - 0.15, 0.01), 0.0, 1.0);
    let rShaft = mix(0.242, 0.158, tShaft);

    // Taper smoothly to pointed crystal tip above shoulderY
    let tTip = clamp((q.y - shoulderY) / max(height - shoulderY, 0.01), 0.0, 1.0);
    let rOb = mix(rShaft, 0.010, tTip);

    // Subtle hexagonal cross-section slightly rotated for sculpted facet look
    let obXZ = rot2(0.5236) * q.xz;
    let dHex = sdHex2D(obXZ, rOb);

    // Vertical bounds of obelisk
    let dVert = max(0.145 - q.y, q.y - height);
    var dOb = max(dHex * 0.86, dVert);

    // Subtle chiseled obsidian facet planes (Lipschitz-safe small displacement)
    let facetCut = sin(q.y * 7.5 + atan2(obXZ.y, obXZ.x) * 3.0) * 0.0045
                 + sin(q.y * 13.0 - obXZ.x * 11.0 + obXZ.y * 9.0) * 0.0025;
    dOb += facetCut * smoothstep(0.18, 0.35, q.y) * (1.0 - 0.7 * tTip);

    return opU(vec2f(dPed, MAT_PEDESTAL), vec2f(dOb, MAT_OBSIDIAN));
}

// Floor tile coordinates & grout SDF
struct TileInfo {
    tileId: vec2f,
    localUV: vec2f,
    grout: f32,
}
fn tileInfo(xz: vec2f) -> TileInfo {
    let p = rot2(0.35) * xz;
    let tileSize = 1.24;
    let g = p / tileSize;
    let tileId = floor(g);
    let localUV = fract(g) - 0.5;
    let edge = vec2f(0.5) - abs(localUV);
    let dEdge = min(edge.x, edge.y) * tileSize;
    let grout = smoothstep(0.018, 0.003, dEdge);
    return TileInfo(tileId, localUV, grout);
}

fn mapScene(p: vec3f) -> vec2f {
    // Wet tiled obsidian floor
    let ti = tileInfo(p.xz);
    let tileJitter = (hash12(ti.tileId) - 0.5) * 0.004;
    let dFloor = p.y - tileJitter + ti.grout * 0.012;

    var res = vec2f(dFloor, MAT_FLOOR);
    res = opU(res, sdPylon(p, P0_BASE, P0_H, 0.22));
    res = opU(res, sdPylon(p, P1_BASE, P1_H, -0.08));
    res = opU(res, sdPylon(p, P2_BASE, P2_H, -0.26));
    return res;
}

// Pylons-only SDF for fast planar reflection raymarch
fn mapPylonsOnly(p: vec3f) -> vec2f {
    var res = sdPylon(p, P0_BASE, P0_H, 0.22);
    res = opU(res, sdPylon(p, P1_BASE, P1_H, -0.08));
    res = opU(res, sdPylon(p, P2_BASE, P2_H, -0.26));
    return res;
}

// Unit-weight tetrahedral normal (zero-bug rule)
fn calcNormal(p: vec3f) -> vec3f {
    const k: vec2f = vec2f(1.0, -1.0);
    const eps: f32 = 0.0014;
    return normalize(
        k.xyy * mapScene(p + k.xyy * eps).x +
        k.yyx * mapScene(p + k.yyx * eps).x +
        k.yxy * mapScene(p + k.yxy * eps).x +
        k.xxx * mapScene(p + k.xxx * eps).x
    );
}

fn calcPylonNormal(p: vec3f) -> vec3f {
    const k: vec2f = vec2f(1.0, -1.0);
    const eps: f32 = 0.0018;
    return normalize(
        k.xyy * mapPylonsOnly(p + k.xyy * eps).x +
        k.yyx * mapPylonsOnly(p + k.yyx * eps).x +
        k.yxy * mapPylonsOnly(p + k.yxy * eps).x +
        k.xxx * mapPylonsOnly(p + k.xxx * eps).x
    );
}

// ============================================================================
// RAYMARCHING & SOFT SHADOWS / AO
// ============================================================================
fn raymarch(ro: vec3f, rd: vec3f, tMax: f32) -> vec2f {
    var t = 0.02;
    var mat = -1.0;
    for (var i: i32 = 0; i < 96; i = i + 1) {
        let p = ro + rd * t;
        let h = mapScene(p);
        if (h.x < 0.0012 * (1.0 + t * 0.25)) {
            mat = h.y;
            break;
        }
        t += h.x * 0.92;
        if (t > tMax) { break; }
    }
    return vec2f(t, mat);
}

fn raymarchPylons(ro: vec3f, rd: vec3f, tMax: f32) -> vec2f {
    var t = 0.02;
    var mat = -1.0;
    for (var i: i32 = 0; i < 42; i = i + 1) {
        let p = ro + rd * t;
        let h = mapPylonsOnly(p);
        if (h.x < 0.0025 * (1.0 + t * 0.3)) {
            mat = h.y;
            break;
        }
        t += h.x * 0.95;
        if (t > tMax) { break; }
    }
    return vec2f(t, mat);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 4; i = i + 1) {
        let h = 0.03 + 0.09 * f32(i);
        let d = mapScene(p + n * h).x;
        occ += (h - d) * sca;
        sca *= 0.65;
    }
    return clamp(1.0 - 1.8 * occ, 0.15, 1.0);
}

fn softShadow(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32) -> f32 {
    var res = 1.0;
    var t = tMin;
    for (var i: i32 = 0; i < 24; i = i + 1) {
        let h = mapPylonsOnly(ro + rd * t).x;
        res = min(res, 9.0 * h / max(t, 0.001));
        t += clamp(h, 0.03, 0.28);
        if (res < 0.02 || t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

// ============================================================================
// ANALYTICAL 3D CHAIN-LIGHTNING ENGINE (SEAMLESS 3-SECOND LOOP)
// ============================================================================
// Exact closest distance between ray (ro + t*rd, t>=0) and 3D segment (a..b)
struct RaySegDist {
    d: f32,
    tRay: f32,
    uSeg: f32,
}
fn raySegDist(ro: vec3f, rd: vec3f, a: vec3f, b: vec3f) -> RaySegDist {
    let v = b - a;
    let w = ro - a;
    let vv = max(dot(v, v), 1e-6);
    let rv = dot(rd, v);
    let rw = dot(rd, w);
    let vw = dot(v, w);
    let denom = max(vv - rv * rv, 1e-5);

    var tRay = (rv * vw - vv * rw) / denom;
    var uSeg = (vw + rv * tRay) / vv;

    if (uSeg < 0.0) {
        uSeg = 0.0;
        tRay = max(0.0, -rw);
    } else if (uSeg > 1.0) {
        uSeg = 1.0;
        tRay = max(0.0, -dot(rd, ro - b));
    } else if (tRay < 0.0) {
        tRay = 0.0;
        uSeg = clamp(vw / vv, 0.0, 1.0);
    }

    let pRay = ro + rd * tRay;
    let pSeg = a + v * uSeg;
    return RaySegDist(length(pRay - pSeg), tRay, uSeg);
}

fn addBoltSeg(
    ro: vec3f, rd: vec3f, tMax: f32,
    a: vec3f, b: vec3f,
    radius: f32, intensity: f32, chainPhase: f32
) -> vec3f {
    let rs = raySegDist(ro, rd, a, b);
    let tRay = rs.tRay;
    let uSeg = rs.uSeg;
    let d = rs.d;
    if (tRay <= 0.001 || tRay > tMax + 0.04) { return vec3f(0.0); }

    let occ = smoothstep(tMax + 0.04, tMax - 0.03, tRay);
    let dn = d / max(radius, 1e-4);

    // Subtle chain-link energy nodes along the plasma filament
    let linkMod = 0.84 + 0.24 * pow(0.5 + 0.5 * sin(uSeg * PI * 3.0 + chainPhase), 2.0);

    // Three-layer Pixar plasma profile: white-gold core + electric cyan sheath + deep cobalt corona
    let core = exp(-dn * dn * 1.95);
    let sheath = 1.0 / (1.0 + dn * dn * 0.42);
    let corona = 1.0 / (1.0 + dn * dn * 0.032);

    let col = COL_CORE * (core * 2.1 * linkMod)
            + COL_CYAN * (sheath * 0.92 * linkMod)
            + COL_COBALT * (corona * 0.26);

    return col * intensity * occ;
}

// Periodic 3D jagged offset in a 3-second loop (18 crackle frames per 3s)
fn boltJitter(seed: f32, idx: f32, snapA: f32, snapB: f32, blend: f32, amp: f32) -> vec3f {
    let jA = hash31(seed * 37.1 + idx * 13.7 + snapA * 5.3) - vec3f(0.5);
    let jB = hash31(seed * 37.1 + idx * 13.7 + snapB * 5.3) - vec3f(0.5);
    return mix(jA, jB, blend) * amp;
}

// Primary arched bolt between two 3D points
fn evalBridgeBolt(
    ro: vec3f, rd: vec3f, tMax: f32,
    pStart: vec3f, pEnd: vec3f, bowY: f32, seed: f32,
    snapA: f32, snapB: f32, blend: f32, phase: f32,
    thick: f32, intensity: f32
) -> vec3f {
    var prev = pStart;
    var acc = vec3f(0.0);
    for (var i: i32 = 1; i <= BRIDGE_SEGS; i = i + 1) {
        let uu = f32(i) / f32(BRIDGE_SEGS);
        let env = sin(uu * PI);
        let baseP0 = mix(pStart, pEnd, uu);
        let baseP = vec3f(baseP0.x, baseP0.y + bowY * env, baseP0.z);
        let jit = boltJitter(seed, f32(i), snapA, snapB, blend, 0.26) * env;
        let curr = select(baseP + jit, pEnd, i == BRIDGE_SEGS);
        acc += addBoltSeg(ro, rd, tMax, prev, curr, thick, intensity, phase + f32(i) * 1.4);
        prev = curr;
    }
    return acc;
}

// Dramatic sweeping upper arcane lightning whip from center pylon curving upper-left -> top
fn sweepCurve(uu: f32, loopAng: f32) -> vec3f {
    // Cubic Bezier matching the sweeping upper-left crescent in reference
    let c0 = P1_TIP;
    let c1 = vec3f(-0.85, 1.98, -0.25);
    let c2 = vec3f(-1.82, 2.38, 0.10);
    let c3 = vec3f(0.22, 2.52, -0.95);
    let m = 1.0 - uu;
    let p = m * m * m * c0 + 3.0 * m * m * uu * c1 + 3.0 * m * uu * uu * c2 + uu * uu * uu * c3;
    // Gentle seamless 3s breathing sway
    let py = p.y + 0.05 * sin(loopAng + uu * 4.0) * sin(uu * PI);
    let px = p.x + 0.04 * cos(loopAng + uu * 3.0) * sin(uu * PI);
    return vec3f(px, py, p.z);
}

fn evalLightningSystem(ro: vec3f, rd: vec3f, tMax: f32, energyScale: f32) -> vec3f {
    if (energyScale <= 0.001) { return vec3f(0.0); }

    let loopT = fract(u.time / 3.0);
    let loopAng = loopT * TAU;

    // 18 crackle states per 3s loop with snappy transition
    let fSnap = loopT * 18.0;
    let fl = floor(fSnap);
    let snapA = fl - 18.0 * floor(fl / 18.0);
    let snapB = (snapA + 1.0) - 18.0 * floor((snapA + 1.0) / 18.0);
    let blend = smoothstep(0.65, 1.0, fract(fSnap));

    let flicker = 0.90 + 0.10 * sin(loopAng * 6.0) * cos(loopAng * 3.0 + 0.7);
    let phase = loopAng * 4.0;
    let open = clamp(u.open, 0.0, 1.0);

    var boltCol = vec3f(0.0);

    // 1. Primary bridge: Left tip -> Center tip
    boltCol += evalBridgeBolt(ro, rd, tMax, P0_TIP, P1_TIP, 0.24, 1.1, snapA, snapB, blend, phase, 0.023, 0.92 * flicker);

    // 2. Primary bridge: Center tip -> Right tip
    boltCol += evalBridgeBolt(ro, rd, tMax, P1_TIP, P2_TIP, 0.22, 2.3, snapA, snapB, blend, phase + 1.7, 0.023, 0.92 * flicker);

    // 3. Sweeping upper chain-lightning arc from center pylon curving high to upper-left
    {
        var prev = P1_TIP;
        for (var i: i32 = 1; i <= WHIP_SEGS; i = i + 1) {
            let uu = f32(i) / f32(WHIP_SEGS);
            let baseP = sweepCurve(uu, loopAng);
            let env = sin(uu * PI) * (1.0 - 0.25 * uu);
            let jit = boltJitter(3.7, f32(i), snapA, snapB, blend, 0.28) * env;
            let curr = baseP + jit;
            let taper = mix(1.0, 0.35, uu * uu);
            let fadeTail = smoothstep(1.0, 0.62, uu);
            boltCol += addBoltSeg(ro, rd, tMax, prev, curr, 0.020 * taper, 0.78 * fadeTail * flicker, phase + f32(i) * 1.8);
            prev = curr;
        }
    }

    // 4. Secondary crackling filaments (always present softly, supercharged by uOpen 0..1)
    let forkBoost = mix(0.45, 1.15, open);
    // Twin delicate companion arcs hugging the primary bridges
    boltCol += evalBridgeBolt(ro, rd, tMax, P0_TIP + vec3f(0.02, -0.04, 0.0), P1_TIP, 0.33, 4.9, snapA, snapB, blend, phase + 2.1, 0.011, 0.42 * forkBoost);
    boltCol += evalBridgeBolt(ro, rd, tMax, P1_TIP, P2_TIP + vec3f(-0.02, -0.04, 0.0), 0.08, 5.7, snapA, snapB, blend, phase + 0.9, 0.011, 0.40 * forkBoost);

    // Outward branching forks supercharged by uOpen
    let numForks = 3 + i32(floor(open * 5.0 + 0.5));
    for (var f: i32 = 0; f < 8; f = f + 1) {
        if (f >= numForks) { break; }
        let ff = f32(f);
        let branchFade = select(smoothstep(f32(f - 3) * 0.18, f32(f - 2) * 0.20, open), 1.0, f < 3);
        if (branchFade <= 0.01) { continue; }

        var origin: vec3f;
        var dir: vec3f;
        if (f == 0) {
            origin = mix(P0_TIP, P1_TIP, 0.52) + vec3f(0.0, 0.18, 0.0);
            dir = vec3f(-0.45, 0.42, -0.25);
        } else if (f == 1) {
            origin = mix(P1_TIP, P2_TIP, 0.48) + vec3f(0.0, 0.16, 0.0);
            dir = vec3f(0.48, 0.34, -0.18);
        } else if (f == 2) {
            origin = sweepCurve(0.38, loopAng);
            dir = vec3f(-0.42, -0.22, 0.32);
        } else if (f == 3) {
            origin = P0_TIP;
            dir = vec3f(-0.62, 0.48, 0.18);
        } else if (f == 4) {
            origin = P2_TIP;
            dir = vec3f(0.65, 0.44, 0.22);
        } else if (f == 5) {
            origin = mix(P0_TIP, P2_TIP, 0.45) + vec3f(0.0, 0.12, 0.0);
            dir = vec3f(0.15, -0.35, 0.45);
        } else if (f == 6) {
            origin = sweepCurve(0.62, loopAng);
            dir = vec3f(0.55, 0.38, -0.22);
        } else {
            origin = P1_TIP;
            dir = vec3f(0.12, 0.72, -0.36);
        }

        // 3-segment jagged fork branch
        var fp = origin;
        let lenScale = mix(0.65, 1.18, open);
        for (var s: i32 = 1; s <= 3; s = s + 1) {
            let su = f32(s) / 3.0;
            let jit = boltJitter(10.0 + ff * 3.1, f32(s), snapA, snapB, blend, 0.26);
            let nextP = origin + (dir * lenScale) * su + jit * su;
            let segThick = mix(0.011, 0.0055, su);
            let segInt = 0.55 * (1.0 - 0.55 * su) * branchFade * forkBoost * flicker;
            boltCol += addBoltSeg(ro, rd, tMax, fp, nextP, segThick, segInt, phase + ff);
            fp = nextP;
        }
    }

    // 5. Explosive plasma convergence nodes at the three pylon tips
    let tips = array<vec3f, 3>(P0_TIP, P1_TIP, P2_TIP);
    let tipStrength = array<f32, 3>(0.78, 1.25, 0.78); // Center junction brightest, matching reference

    for (var i: i32 = 0; i < 3; i = i + 1) {
        let toTip = tips[i] - ro;
        let tTip = dot(toTip, rd);
        if (tTip > 0.0 && tTip < tMax + 0.06) {
            let dTip = length(toTip - rd * tTip);
            let occ = smoothstep(tMax + 0.06, tMax - 0.04, tTip);
            let cGlow = exp(-dTip * dTip * 135.0);
            let sGlow = 1.0 / (1.0 + dTip * dTip * 28.0);
            let halo = 1.0 / (1.0 + dTip * dTip * 4.5);
            let nodeCol = COL_CORE * (cGlow * 1.45)
                        + COL_CYAN * (sGlow * 0.55)
                        + COL_COBALT * (halo * 0.16);
            boltCol += nodeCol * tipStrength[i] * flicker * occ;
        }
    }

    return boltCol * energyScale;
}

// ============================================================================
// ARCANE GOLDEN RUNE GLYPHS & DRIFTING SPARKS
// ============================================================================
fn sdSeg2D(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h);
}

// Crisp geometric arcane rune glyphs inspired by reference
fn sdArcaneRune(p: vec2f, id: i32) -> f32 {
    if (id == 0) {
        // 4-point concave arcane diamond star
        let q = abs(p);
        let d1 = sdSeg2D(q, vec2f(0.0, 0.42), vec2f(0.14, 0.14));
        let d2 = sdSeg2D(q, vec2f(0.14, 0.14), vec2f(0.42, 0.0));
        let dDot = length(p) - 0.045;
        return min(min(d1, d2), dDot);
    } else if (id == 1) {
        // Hourglass / Gemini arcane rune
        let topBar = sdSeg2D(p, vec2f(-0.24, 0.34), vec2f(0.24, 0.34));
        let botBar = sdSeg2D(p, vec2f(-0.24, -0.34), vec2f(0.24, -0.34));
        let midBar = sdSeg2D(p, vec2f(-0.14, 0.00), vec2f(0.14, 0.00));
        let leftC = sdSeg2D(vec2f(abs(p.x) - 0.16 + 0.06 * cos(p.y * 5.0), p.y), vec2f(0.0, -0.34), vec2f(0.0, 0.34));
        return min(min(topBar, botBar), min(midBar, leftC));
    } else if (id == 2) {
        // Crossed crescent / arcane A-sigil
        let dRing = abs(length(p - vec2f(0.0, 0.04)) - 0.24);
        let dBar = sdSeg2D(p, vec2f(-0.32, -0.08), vec2f(0.32, 0.14));
        let dVert = sdSeg2D(p, vec2f(0.00, -0.32), vec2f(0.00, 0.34));
        return min(dRing, min(dBar, dVert));
    } else {
        // Arcane solar eye rune
        let dRing = abs(length(p) - 0.28);
        let dDot = length(p) - 0.06;
        let dLine = sdSeg2D(p, vec2f(-0.36, 0.0), vec2f(0.36, 0.0));
        return min(dRing, min(dDot, dLine));
    }
}

fn addSpark(ro: vec3f, rd: vec3f, tMax: f32, pos: vec3f, size: f32, bright: f32) -> vec3f {
    let toP = pos - ro;
    let t = dot(toP, rd);
    if (t <= 0.01 || t > tMax) { return vec3f(0.0); }
    let d = length(toP - rd * t);
    let dn = d / max(size, 1e-4);
    let core = exp(-dn * dn * 2.2);
    let halo = 1.0 / (1.0 + dn * dn * 0.28);
    return (COL_CORE * core * 1.4 + COL_GOLD * halo * 0.55) * bright;
}

fn addBillboardRune(ro: vec3f, rd: vec3f, tMax: f32, pos: vec3f, camR: vec3f, camU: vec3f, scale: f32, runeId: i32, bright: f32) -> vec3f {
    let toP = pos - ro;
    let t = dot(toP, rd);
    if (t <= 0.02 || t > tMax) { return vec3f(0.0); }
    let diff = (ro + rd * t) - pos;
    let uv = vec2f(dot(diff, camR), dot(diff, camU)) / max(scale, 1e-4);
    if (dot(uv, uv) > 0.65) { return vec3f(0.0); }
    let d = sdArcaneRune(uv, runeId);
    let line = exp(-d * d * 520.0);
    let glow = 1.0 / (1.0 + d * d * 55.0);
    return (COL_CORE * line * 1.15 + COL_GOLD * glow * 0.42) * bright;
}

fn evalGoldenSparksAndRunes(
    ro: vec3f, rd: vec3f, tMax: f32,
    camR: vec3f, camU: vec3f, energyScale: f32
) -> vec3f {
    if (energyScale <= 0.001) { return vec3f(0.0); }

    let loopT = fract(u.time / 3.0);
    let loopAng = loopT * TAU;
    let open = clamp(u.open, 0.0, 1.0);
    var goldCol = vec3f(0.0);

    // 1. Floating golden runes along the sweeping upper lightning crescent
    for (var i: i32 = 0; i < 6; i = i + 1) {
        let fi = f32(i);
        let uu = 0.28 + fi * 0.135;
        let baseP = sweepCurve(uu, loopAng);
        let offset = vec3f(
            0.22 * sin(fi * 2.4 + loopAng),
            0.16 * cos(fi * 1.9 + loopAng) + 0.14,
            0.14 * sin(fi * 3.1 - loopAng)
        );
        let pulse = 0.72 + 0.28 * sin(loopAng * 2.0 + fi * 1.3);
        goldCol += addBillboardRune(ro, rd, tMax, baseP + offset, camR, camU, 0.18, i & 3, 0.78 * pulse);
    }

    // 2. Drifting golden ember sparks along the upper crescent arc
    for (var i: i32 = 0; i < 16; i = i + 1) {
        let fi = f32(i);
        let uu = fract(fi * 0.0625 + 0.14);
        let baseP = sweepCurve(uu, loopAng);
        let h = hash31(fi * 17.3 + 4.1) - vec3f(0.5);
        let drift = vec3f(
            sin(loopAng + fi * 1.7) * 0.10,
            cos(loopAng + fi * 2.3) * 0.08,
            sin(loopAng * 2.0 + fi * 1.1) * 0.08
        );
        let sp = baseP + h * vec3f(0.65, 0.48, 0.45) + drift;
        let tw = 0.55 + 0.45 * sin(loopAng * 3.0 + fi * 2.7);
        let sz = mix(0.011, 0.022, hash11(fi * 9.1));
        goldCol += addSpark(ro, rd, tMax, sp, sz, 0.85 * tw * mix(0.85, 1.25, open));
    }

    // 3. Floor-skimming S-curve stream of golden sparks weaving between pylons into foreground
    for (var i: i32 = 0; i < 18; i = i + 1) {
        let fi = f32(i);
        let uu = fi / 17.0;
        // S-curve from left-mid -> between pylons -> front-right -> front-center
        let ang = uu * 4.4 - 0.6;
        let curveP = vec3f(
            sin(ang) * 0.92 + 0.12 * cos(uu * 6.0),
            0.035 + 0.09 * hash11(fi * 5.7) + 0.025 * sin(loopAng + fi * 1.9),
            mix(-0.25, 1.85, uu) + 0.18 * cos(ang * 1.4)
        );
        let jitter = (hash31(fi * 29.1 + 8.3) - vec3f(0.5)) * vec3f(0.28, 0.05, 0.24);
        let tw = 0.60 + 0.40 * sin(loopAng * 2.0 + fi * 3.1);
        let sz = mix(0.010, 0.021, hash11(fi * 13.3));
        goldCol += addSpark(ro, rd, tMax, curveP + jitter, sz, 0.90 * tw);
    }

    return goldCol * energyScale;
}

// Floor-projected glowing golden arcane runes (appear crisp on floor & in wet reflections)
fn evalFloorRunes(p: vec3f) -> vec3f {
    let loopAng = fract(u.time / 3.0) * TAU;
    var glow = vec3f(0.0);

    let rPos = array<vec2f, 4>(
        vec2f(-0.55, 0.18),
        vec2f(0.58, 1.22),
        vec2f(-0.08, 1.72),
        vec2f(0.88, 0.86)
    );
    let rScale = array<f32, 4>(0.24, 0.28, 0.34, 0.16);

    for (var i: i32 = 0; i < 4; i = i + 1) {
        var uv = (p.xz - rPos[i]) / rScale[i];
        uv = rot2(0.32 * f32(i) - 0.25) * uv;
        if (dot(uv, uv) < 0.55) {
            let d = sdArcaneRune(uv, (i + 1) & 3);
            let line = exp(-d * d * 560.0);
            let halo = 1.0 / (1.0 + d * d * 48.0);
            let pulse = 0.78 + 0.22 * sin(loopAng * 2.0 + f32(i) * 1.6);
            glow += (COL_CORE * line * 1.35 + COL_GOLD * halo * 0.48) * pulse;
        }
    }
    return glow;
}

// ============================================================================
// PBR LIGHTING & MATERIAL SHADING
// ============================================================================
struct KeyLight {
    lDir: vec3f,
    lCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    ambCol: vec3f,
}
fn getKeyLight() -> KeyLight {
    if (u.light_mode == 1) {
        // Pure neutral grayscale studio lighting
        return KeyLight(
            normalize(vec3f(0.55, 0.78, 0.45)),
            vec3f(1.55),
            normalize(vec3f(-0.65, 0.45, -0.35)),
            vec3f(0.55),
            vec3f(0.24)
        );
    } else if (u.light_mode == 2) {
        // Grazing low-angle dramatic rim key
        return KeyLight(
            normalize(vec3f(0.88, 0.18, 0.38)),
            vec3f(0.85, 0.94, 1.15) * 1.45,
            normalize(vec3f(-0.75, 0.22, -0.55)),
            COL_COBALT * 0.55,
            COL_FLOOR * 1.65
        );
    } else if (u.light_mode == 3) {
        // Strong cool backlit silhouette
        return KeyLight(
            normalize(vec3f(-0.18, 0.42, -0.89)),
            mix(COL_CYAN, vec3f(0.88, 0.95, 1.0), 0.55) * 1.75,
            normalize(vec3f(0.45, 0.65, 0.42)),
            COL_COBALT * 0.38,
            COL_FLOOR * 1.55
        );
    } else {
        // Hero cinematic Pixar arcane lighting
        return KeyLight(
            normalize(vec3f(0.48, 0.75, 0.44)),
            vec3f(0.68, 0.78, 0.98) * 1.05,
            normalize(vec3f(-0.62, 0.42, -0.65)),
            COL_COBALT * 0.52,
            COL_FLOOR * 1.85
        );
    }
}

fn ggxSpec(n: vec3f, v: vec3f, l: vec3f, rough: f32) -> f32 {
    let h = normalize(v + l);
    let ndh = max(dot(n, h), 0.0);
    let a = max(rough * rough, 0.002);
    let a2 = a * a;
    let denom = ndh * ndh * (a2 - 1.0) + 1.0;
    return a2 / (PI * denom * denom + 1e-5);
}

fn fresnelSchlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

// Shade a pylon surface (used both for primary rays and wet-floor planar reflections)
fn shadePylon(p: vec3f, n: vec3f, v: vec3f, mat: f32, emissiveScale: f32, ao: f32) -> vec3f {
    let kl = getKeyLight();

    // Subtle crystal facet micro-normal perturbation on obsidian
    let vor = voronoi3Edge(p * 4.4);
    let veinMask = smoothstep(0.065, 0.008, vor.y);

    var albedo: vec3f;
    var rough: f32;
    var F0: vec3f;

    if (u.light_mode == 1) {
        albedo = select(vec3f(0.22), vec3f(0.36), mat == MAT_PEDESTAL);
        rough = select(0.22, 0.34, mat == MAT_PEDESTAL);
        F0 = vec3f(0.05);
    } else if (mat == MAT_PEDESTAL) {
        let grain = fbm2(p.xz * 14.0 + p.y * 8.0);
        albedo = mix(vec3f(0.065, 0.082, 0.135), vec3f(0.11, 0.135, 0.195), grain);
        rough = mix(0.24, 0.42, grain);
        F0 = vec3f(0.08, 0.09, 0.12);
    } else {
        // Sculpted dark volcanic obsidian
        let grain = fbm2(p.xy * 7.0 + p.zy * 5.0);
        albedo = mix(vec3f(0.020, 0.028, 0.060), vec3f(0.045, 0.062, 0.115), grain);
        rough = mix(0.11, 0.24, grain);
        F0 = vec3f(0.06, 0.08, 0.12);
    }

    let ndv = max(dot(n, v), 0.001);
    let F = fresnelSchlick(ndv, F0);

    // Key + Fill directional lights
    let ndl1 = max(dot(n, kl.lDir), 0.0);
    let ndl2 = max(dot(n, kl.fillDir), 0.0);
    var col = albedo * kl.ambCol * ao;
    col += (albedo * (vec3f(1.0) - F) / PI + F * ggxSpec(n, v, kl.lDir, rough)) * kl.lCol * ndl1;
    col += (albedo * (vec3f(1.0) - F) / PI + F * ggxSpec(n, v, kl.fillDir, rough + 0.08)) * kl.fillCol * ndl2;

    // Vivid electric blue-cyan dynamic lighting from the 3 lightning tips + upper arc
    if (emissiveScale > 0.001) {
        let lights = array<vec3f, 4>(
            P0_TIP + vec3f(0.0, 0.05, 0.0),
            P1_TIP + vec3f(0.0, 0.06, 0.0),
            P2_TIP + vec3f(0.0, 0.05, 0.0),
            vec3f(-0.65, 2.05, -0.25)
        );

        let lColors = array<vec3f, 4>(
            mix(COL_COBALT, COL_CYAN, 0.58) * 1.45,
            mix(COL_COBALT, COL_CYAN, 0.72) * 2.10,
            mix(COL_COBALT, COL_CYAN, 0.58) * 1.45,
            mix(COL_COBALT, COL_CYAN, 0.45) * 1.25
        );

        for (var i: i32 = 0; i < 4; i = i + 1) {
            let toL = lights[i] - p;
            let d2 = dot(toL, toL) + 0.18;
            let L = normalize(toL);
            let ndl = max(dot(n, L), 0.0);
            let att = 1.0 / d2;
            let spec = ggxSpec(n, v, L, rough);
            col += (albedo * (vec3f(1.0) - F) * 0.55 + F * spec * 1.35) * lColors[i] * ndl * att * emissiveScale;
        }

        // Subtle warm golden bounce on lower pedestal & obelisk edges from floor rune stream
        let toGold = vec3f(0.15, 0.10, 1.15) - p;
        let gd2 = dot(toGold, toGold) + 0.45;
        let gNdl = max(dot(n, normalize(toGold)), 0.0);
        col += (albedo * 0.4 + F * ggxSpec(n, v, normalize(toGold), rough + 0.12)) * COL_GOLD * (0.42 * gNdl / gd2) * emissiveScale;

        // Glowing internal cyan obsidian fracture veins (concentrated toward upper half)
        if (mat == MAT_OBSIDIAN) {
            let hMask = smoothstep(0.32, 1.28, p.y);
            let veinGlow = veinMask * (0.14 + 0.72 * hMask);
            col += mix(COL_COBALT, COL_CYAN, 0.65) * veinGlow * 0.68 * emissiveScale;

            // Subtle cyan energy seam right at the base of the obelisk where it meets the pedestal
            let seam = exp(-abs(p.y - 0.17) * 32.0);
            col += COL_CYAN * seam * 0.34 * emissiveScale;

            // Carved glowing golden arcane rune on front-facing facet of left pylon (matching 09.png!)
            let lp = p - P0_BASE;
            if (length(lp.xz) < 0.35 && lp.y > 0.72 && lp.y < 1.18 && n.z > 0.35) {
                let ruv = vec2f(lp.x, lp.y - 0.94) / 0.16;
                let rd = sdArcaneRune(ruv, 1);
                let rLine = exp(-rd * rd * 420.0);
                let rHalo = 1.0 / (1.0 + rd * rd * 42.0);
                col += (COL_CORE * rLine * 1.1 + COL_GOLD * rHalo * 0.45) * emissiveScale;
            }
        }
    }

    // Crisp cool rim edge highlight
    let rim = pow(clamp(1.0 - ndv, 0.0, 1.0), 3.6);
    let rimCol = select(mix(COL_COBALT, COL_CYAN, 0.45) * 0.42, vec3f(0.35), u.light_mode == 1);
    col += rimCol * rim * ao;

    return col;
}

// ============================================================================
// SKY / ATMOSPHERIC ARENA BACKGROUND
// ============================================================================
fn evalBackground(rd: vec3f) -> vec3f {
    if (u.light_mode == 1) {
        let g = clamp(0.18 + 0.14 * max(rd.y, 0.0), 0.14, 0.36);
        return vec3f(g);
    }
    let horizon = exp(-abs(rd.y) * 5.0);
    var bg = COL_FLOOR * (1.10 + 0.55 * horizon);
    bg += COL_COBALT * (0.065 * horizon + 0.03 * clamp(rd.y, 0.0, 1.0));
    if (u.light_mode == 3) {
        // Backlit cool horizon rim glow
        let back = pow(max(dot(rd, normalize(vec3f(-0.12, 0.16, -0.98))), 0.0), 6.0);
        bg += mix(COL_COBALT, COL_CYAN, 0.4) * back * 0.45;
    }
    return bg;
}

// ============================================================================
// ACES TONE MAPPING (ZERO-BUG RULE)
// ============================================================================
fn acesToneMap(x: vec3f) -> vec3f {
    const a: f32 = 2.51;
    const b: f32 = 0.03;
    const c: f32 = 2.43;
    const d: f32 = 0.59;
    const e: f32 = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + e, vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

// ============================================================================
// MAIN RENDER PIPELINE
// ============================================================================
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let res = max(u.res, vec2f(1.0));
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * res) / res.y;

    // Camera setup (0 = Hero cinematic 3/4 matching 09.png, 1 = ~2.5x macro on lightning junction)
    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(-0.35, 1.92, 1.95);
        ta = vec3f(-0.18, 1.32, -0.35);
        fov = 1.68; // ~2.5x closer framing on tips, crystal facets & plasma junction
    } else {
        ro = vec3f(0.06, 3.05, 4.15);
        ta = vec3f(-0.04, 1.08, 0.08);
        fov = 1.24;
    }

    let camF = normalize(ta - ro);
    let camR = normalize(cross(camF, vec3f(0.0, 1.0, 0.0)));
    let camU = cross(camR, camF);
    let rd = normalize(camF * fov + camR * uv.x + camU * uv.y);

    let emissiveScale = select(1.0, 0.0, u.light_mode == 1);

    // Primary raymarch
    const T_MAX: f32 = 26.0;
    let hit = raymarch(ro, rd, T_MAX);
    let tHit = hit.x;
    let mat = hit.y;

    var col = evalBackground(rd);

    if (mat > 0.5) {
        let p = ro + rd * tHit;
        let n = calcNormal(p);
        let v = -rd;
        let ao = calcAO(p, n);

        if (mat == MAT_FLOOR) {
            let kl = getKeyLight();

            let ti = tileInfo(p.xz);

            // Wet puddle distribution: glossy mirror puddles + damp textured stone islands
            let puddleNoise = fbm2(p.xz * 0.48 + vec2f(1.8, -0.9));
            let wet = smoothstep(0.36, 0.62, puddleNoise) * (1.0 - ti.grout * 0.85);

            // Subtle stone micro-bump (smoothed inside wet puddles)
            let micro = fbm2(p.xz * 8.5 + ti.tileId * 3.1);
            let bumpN = normalize(n + vec3f(
                (micro - 0.5) * 0.085 * (1.0 - wet * 0.88),
                0.0,
                (fbm2(p.xz * 8.5 + vec2f(4.2, 2.7)) - 0.5) * 0.085 * (1.0 - wet * 0.88)
            ));

            let rough = mix(0.36, 0.045, wet);
            var baseAlbedo: vec3f;
            var F0: vec3f;
            if (u.light_mode == 1) {
                baseAlbedo = vec3f(0.27 + (hash12(ti.tileId) - 0.5) * 0.04) * (1.0 - ti.grout * 0.35);
                F0 = vec3f(0.05);
            } else {
                let tVar = hash12(ti.tileId);
                baseAlbedo = COL_FLOOR * mix(0.82, 1.35, tVar) * (1.0 - ti.grout * 0.55);
                baseAlbedo *= mix(1.0, 0.68, wet); // Wet obsidian looks darker & richer
                F0 = mix(vec3f(0.045, 0.058, 0.095), vec3f(0.11, 0.14, 0.21), wet);
            }

            let ndv = max(dot(bumpN, v), 0.001);
            let F = fresnelSchlick(ndv, F0);
            let sh = softShadow(p + bumpN * 0.02, kl.lDir, 0.04, 6.0);

            // Base directional lighting on wet tiles
            let ndl1 = max(dot(bumpN, kl.lDir), 0.0);
            let ndl2 = max(dot(bumpN, kl.fillDir), 0.0);
            col = baseAlbedo * kl.ambCol * ao;
            col += (baseAlbedo * (vec3f(1.0) - F) / PI + F * ggxSpec(bumpN, v, kl.lDir, rough)) * kl.lCol * ndl1 * (0.28 + 0.72 * sh);
            col += (baseAlbedo * (vec3f(1.0) - F) / PI + F * ggxSpec(bumpN, v, kl.fillDir, rough + 0.10)) * kl.fillCol * ndl2;

            // Direct cyan-cobalt illumination from the 3 pylon tips + upper lightning arc onto wet tiles
            if (emissiveScale > 0.001) {
                let pLights = array<vec3f, 4>(
                    P0_TIP,
                    P1_TIP,
                    P2_TIP,
                    vec3f(-0.55, 2.05, -0.20)
                );

                let pLCols = array<vec3f, 4>(
                    mix(COL_COBALT, COL_CYAN, 0.60) * 1.15,
                    mix(COL_COBALT, COL_CYAN, 0.75) * 1.65,
                    mix(COL_COBALT, COL_CYAN, 0.60) * 1.15,
                    mix(COL_COBALT, COL_CYAN, 0.45) * 1.10
                );

                for (var i: i32 = 0; i < 4; i = i + 1) {
                    let toL = pLights[i] - p;
                    let d2 = dot(toL, toL) + 0.55;
                    let L = normalize(toL);
                    let ndl = max(dot(bumpN, L), 0.0);
                    let spec = ggxSpec(bumpN, v, L, mix(0.28, 0.075, wet));
                    col += (baseAlbedo * 0.55 + F * spec * (0.45 + 0.95 * wet)) * pLCols[i] * (ndl / d2) * emissiveScale;
                }
            }

            // TRUE PLANAR REFLECTION ON WET OBSIDIAN TILES
            let rDir0 = reflect(rd, bumpN);
            let rDir = vec3f(rDir0.x, max(rDir0.y, 0.01), rDir0.z);
            let rRo = p + vec3f(0.0, 0.012, 0.0);

            var reflCol = evalBackground(rDir);
            let rHit = raymarchPylons(rRo, rDir, 10.0);
            let rTMax = select(10.0, rHit.x, rHit.y > 0.5);
            if (rHit.y > 0.5) {
                let rp = rRo + rDir * rHit.x;
                let rn = calcPylonNormal(rp);
                reflCol = shadePylon(rp, rn, -rDir, rHit.y, emissiveScale, 0.85);
            }

            // Vivid blue-cyan lightning reflections & golden spark reflections across wet tiles!
            if (emissiveScale > 0.001) {
                let rBolt = evalLightningSystem(rRo, rDir, rTMax, emissiveScale);
                // Slightly soften & cool-shift reflected lightning on rougher damp stone
                reflCol += rBolt * mix(0.38, 0.92, wet);

                let rGold = evalGoldenSparksAndRunes(rRo, rDir, rTMax, camR, camU, emissiveScale);
                reflCol += rGold * mix(0.28, 0.82, wet);
            }

            let reflStrength = mix(0.24, 0.88, wet) * (0.42 + 0.58 * F.b);
            col += reflCol * reflStrength * ao;

            // Floor-projected arcane golden rune glyphs
            if (emissiveScale > 0.001) {
                col += evalFloorRunes(p) * emissiveScale;
            }
        } else {
            col = shadePylon(p, n, v, mat, emissiveScale, ao);
        }

        // Smooth cinematic distance fog (keeps horizon rich deep obsidian, never pure black)
        let fog = 1.0 - exp(-tHit * tHit * 0.0125);
        col = mix(col, evalBackground(rd), clamp(fog, 0.0, 0.92));
    }

    // Additive 3D analytical chain-lightning & drifting golden rune sparks (properly depth-occluded)
    if (emissiveScale > 0.001) {
        let occT = select(T_MAX, tHit, mat > 0.5);
        col += evalLightningSystem(ro, rd, occT, emissiveScale);
        col += evalGoldenSparksAndRunes(ro, rd, occT, camR, camU, emissiveScale);
    }

    // Subtle cinematic vignette (gentle so corners stay >2% above pure black)
    let vig = 1.0 - 0.22 * dot(uv * vec2f(0.75, 0.92), uv * vec2f(0.75, 0.92));
    col *= clamp(vig, 0.72, 1.0);

    // Pure neutral grayscale guarantee for uLightMode == 1
    if (u.light_mode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    // ACES filmic tone mapping + sRGB gamma (0% NaN, <1% clipped, <2% black)
    col = acesToneMap(max(col, vec3f(0.0)) * 0.92);
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
