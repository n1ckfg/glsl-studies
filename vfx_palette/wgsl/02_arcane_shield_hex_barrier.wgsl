// 02_arcane_shield_hex_barrier.wgsl
// Exact icosahedral geodesic hex/pentagon arcane shield barrier over a wet
// tiled obsidian arena. Ported faithfully from
// vfx_palette/lib/02_arcane_shield_hex_barrier.glsl.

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

const COL_OBSIDIAN: vec3f = vec3f(0.03, 0.05, 0.12);
const COL_COBALT: vec3f = vec3f(0.08, 0.32, 0.98);
const COL_CYAN: vec3f = vec3f(0.10, 0.85, 1.00);
const COL_GOLD: vec3f = vec3f(1.00, 0.68, 0.18);
const COL_CORE: vec3f = vec3f(1.00, 0.96, 0.86);

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

const SPHERE_CENTER: vec3f = vec3f(0.0, 1.06, 0.0);
const SPHERE_RADIUS: f32 = 0.95;

fn mod_(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }

// -----------------------------------------------------------------------------
// Hash & Noise Utilities (NaN-safe, deterministic)
// -----------------------------------------------------------------------------
fn hash12(p: vec2f) -> f32 {
    var p3 = fract(p.xyx * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p_in: vec3f) -> f32 {
    var p3 = fract(p_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(p.xyx * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn noise2D(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn fbm2D(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    var p = p_in;
    let rot = mat2x2f(0.80, 0.60, -0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise2D(p);
        p = rot * p * 2.03 + vec2f(17.1, 31.7);
        a = a * 0.5;
    }
    return v;
}

fn noise3D(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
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
    let nxy0 = mix(nx00, nx10, uu.y);
    let nxy1 = mix(nx01, nx11, uu.y);
    return mix(nxy0, nxy1, uu.z);
}

fn rot2D(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

// -----------------------------------------------------------------------------
// Exact Icosahedral Geodesic Goldberg GP(2,0) Hex/Pentagon Lattice on Sphere
// -----------------------------------------------------------------------------
struct GeodesicInfo {
    edgeDist: f32,
    nodeDist: f32,
    cellHash: f32,
    cellCenter: vec3f,
    isPentagon: f32,
};

fn evalGeodesicHex(dir: vec3f) -> GeodesicInfo {
    let n3 = vec3f(-0.5, -0.80901699437, 0.30901699437);

    let v2 = vec3f(0.0, 0.0, 1.0);
    let v5 = vec3f(0.52573111212, 0.0, 0.85065080835);
    let v3 = vec3f(0.0, 0.35682208977, 0.93417235896);
    let s2 = vec3f(0.30901699437, 0.50000000000, 0.80901699437);
    let s3 = vec3f(-0.30901699437, 0.50000000000, 0.80901699437);
    let V0 = vec3f(0.26800150160, 0.19471449603, 0.94354834406);

    var p = normalize(dir);
    var c0 = vec3f(1.0, 0.0, 0.0);
    var c1 = vec3f(0.0, 1.0, 0.0);
    var c2 = vec3f(0.0, 0.0, 1.0);

    for (var i: i32 = 0; i < 5; i = i + 1) {
        if (p.x < 0.0) {
            p = vec3f(-p.x, p.y, p.z);
            c0 = vec3f(-c0.x, c0.y, c0.z);
            c1 = vec3f(-c1.x, c1.y, c1.z);
            c2 = vec3f(-c2.x, c2.y, c2.z);
        }
        if (p.y < 0.0) {
            p = vec3f(p.x, -p.y, p.z);
            c0 = vec3f(c0.x, -c0.y, c0.z);
            c1 = vec3f(c1.x, -c1.y, c1.z);
            c2 = vec3f(c2.x, -c2.y, c2.z);
        }
        let t = dot(p, n3);
        if (t < 0.0) {
            p = p - 2.0 * t * n3;
            c0 = c0 - 2.0 * dot(c0, n3) * n3;
            c1 = c1 - 2.0 * dot(c1, n3) * n3;
            c2 = c2 - 2.0 * dot(c2, n3) * n3;
        }
    }

    let d0 = dot(p, v2);
    let d1 = dot(p, v5);
    let d2 = dot(p, s2);
    let d3 = dot(p, s3);

    var site1 = v2;
    var m1 = d0;
    var isPent = 0.0;

    var site2 = v5;
    var m2 = d1;

    if (d1 > m1) {
        site2 = site1; m2 = m1;
        site1 = v5;    m1 = d1;
        isPent = 1.0;
    }

    if (d2 > m1) {
        site2 = site1; m2 = m1;
        site1 = s2;    m1 = d2;
        isPent = 0.0;
    } else if (d2 > m2) {
        site2 = s2;    m2 = d2;
    }

    if (d3 > m1) {
        site2 = site1; m2 = m1;
        site1 = s3;    m1 = d3;
        isPent = 0.0;
    } else if (d3 > m2) {
        site2 = s3;    m2 = d3;
    }

    let denom = max(length(site1 - site2), 1e-4);
    let edgeDist = max(0.0, (m1 - m2) / denom);
    let nodeDist = min(length(p - V0), length(p - v3));

    let worldCenter = normalize(vec3f(dot(c0, site1), dot(c1, site1), dot(c2, site1)));
    let cHash = hash13(floor(worldCenter * 100.0 + 0.5));

    var info: GeodesicInfo;
    info.edgeDist = edgeDist;
    info.nodeDist = nodeDist;
    info.cellHash = cHash;
    info.cellCenter = worldCenter;
    info.isPentagon = isPent;
    return info;
}

// -----------------------------------------------------------------------------
// Analytical Ray-Sphere Intersection
// -----------------------------------------------------------------------------
fn intersectSphere(ro: vec3f, rd: vec3f, center: vec3f, radius: f32) -> vec2f {
    let oc = ro - center;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - radius * radius;
    var h = b * b - c;
    if (h < 0.0) { return vec2f(-1.0); }
    h = sqrt(max(h, 0.0));
    return vec2f(-b - h, -b + h);
}

fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let dp = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - dp * dp);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * i - (eta * dp + sqrt(k)) * n;
}

// -----------------------------------------------------------------------------
// Wet Obsidian Floor Heightfield & Normal
// -----------------------------------------------------------------------------
struct FloorTile {
    height: f32,
    groutMask: f32,
    wetness: f32,
    tileId: vec2f,
};

fn floorTileHeight(xz: vec2f) -> FloorTile {
    let p = rot2D(0.52) * xz * 0.92;
    let tileId = floor(p);
    let f = fract(p) - 0.5;
    let d = abs(f);
    let edge = 0.5 - max(d.x, d.y);

    let groutMask = smoothstep(0.008, 0.028, edge);
    let bevel = smoothstep(0.008, 0.055, edge);

    let tRand = hash12(tileId);
    let micro = fbm2D(xz * 3.8 + tRand * 11.0);
    let puddleNoise = fbm2D(xz * 0.85 + vec2f(4.2, -1.7));

    let radialWet = exp(-dot(xz, xz) * 0.32);
    let wetness = clamp(smoothstep(0.32, 0.68, puddleNoise + 0.35 * radialWet) * groutMask, 0.0, 1.0);

    let r = length(xz);
    let phase = mod_(u.time, 3.0) / 3.0;
    let rippleEnv = exp(-r * 1.45) * smoothstep(0.06, 0.25, r);
    let ripple = sin(r * 26.0 - phase * TAU * 2.0) * 0.0035 * rippleEnv;

    let h = bevel * 0.012 + (tRand - 0.5) * 0.004 + (micro - 0.5) * 0.005 * (1.0 - 0.75 * wetness) + ripple;

    var out: FloorTile;
    out.height = h;
    out.groutMask = groutMask;
    out.wetness = wetness;
    out.tileId = tileId;
    return out;
}

struct FloorNormal {
    n: vec3f,
    groutMask: f32,
    wetness: f32,
    tileId: vec2f,
};

fn floorNormal(xz: vec2f) -> FloorNormal {
    let ft0 = floorTileHeight(xz);
    let k = vec2f(1.0, -1.0);
    let eps = 0.004;
    let h1 = floorTileHeight(xz + vec2f(k.x, k.x) * eps).height;
    let h2 = floorTileHeight(xz + vec2f(k.x, k.y) * eps).height;
    let h3 = floorTileHeight(xz + vec2f(k.y, k.x) * eps).height;
    let h4 = floorTileHeight(xz + vec2f(k.y, k.y) * eps).height;

    var n = vec3f(
        (h3 + h4) - (h1 + h2),
        4.0 * eps,
        (h2 + h4) - (h1 + h3)
    );
    let tilt = (hash22(ft0.tileId) - 0.5) * 0.018 * ft0.groutMask * (1.0 - 0.6 * ft0.wetness);
    n = vec3f(n.x + tilt.x * (4.0 * eps), n.y, n.z + tilt.y * (4.0 * eps));

    var out: FloorNormal;
    out.n = normalize(n);
    out.groutMask = ft0.groutMask;
    out.wetness = ft0.wetness;
    out.tileId = ft0.tileId;
    return out;
}

// -----------------------------------------------------------------------------
// Studio Environment Backdrop
// -----------------------------------------------------------------------------
fn evalStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let y = clamp(rd.y, -1.0, 1.0);
    let base = mix(COL_OBSIDIAN * 0.08, COL_OBSIDIAN * 0.42, smoothstep(-0.15, 0.65, y));

    var keyDir = normalize(vec3f(0.58, 0.68, 0.45));
    if (lightMode == 2) { keyDir = normalize(vec3f(0.92, 0.24, 0.30)); }
    if (lightMode == 3) { keyDir = normalize(vec3f(-0.20, 0.45, -0.87)); }

    let keySpec = pow(max(dot(rd, keyDir), 0.0), 22.0);
    let rimSpec = pow(max(dot(rd, normalize(vec3f(-0.72, 0.52, -0.46))), 0.0), 14.0);
    let softBand = smoothstep(0.02, 0.35, y) * smoothstep(0.85, 0.25, y) * 0.032;

    var col = base + vec3f(0.08, 0.14, 0.28) * softBand;
    col = col + vec3f(0.32, 0.48, 0.78) * keySpec * select(0.55, 1.15, lightMode == 3);
    col = col + vec3f(0.14, 0.38, 0.72) * rimSpec * select(0.32, 0.85, lightMode == 2);

    if (lightMode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        return vec3f(lum * 1.15 + 0.025);
    }
    return col;
}

// -----------------------------------------------------------------------------
// Arcane Rune SDFs
// -----------------------------------------------------------------------------
fn sdSegment(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
    return length(pa - ba * h);
}

fn evalRuneSDF(uv: vec2f, ty: i32) -> f32 {
    if (ty == 0) {
        let a = abs(uv);
        let d1 = sdSegment(a, vec2f(0.0, 0.62), vec2f(0.20, 0.20));
        let d2 = sdSegment(a, vec2f(0.20, 0.20), vec2f(0.62, 0.0));
        let inner = abs(length(a) - 0.14);
        return min(min(d1, d2), inner + 0.03);
    } else if (ty == 1) {
        let p = uv;
        let curveX = 0.22 - 0.07 * cos(p.y * 3.0);
        var pillars = abs(abs(p.x) - curveX);
        pillars = max(pillars, abs(p.y) - 0.52);
        let topBar = sdSegment(vec2f(abs(p.x), p.y), vec2f(0.0, 0.48), vec2f(0.38, 0.54));
        let botBar = sdSegment(vec2f(abs(p.x), p.y), vec2f(0.0, -0.48), vec2f(0.38, -0.54));
        let midBar = sdSegment(p, vec2f(-0.22, 0.04), vec2f(0.22, 0.04));
        return min(min(pillars, midBar), min(topBar, botBar));
    } else if (ty == 2) {
        let a = abs(uv);
        let d = sdSegment(a, vec2f(0.0, 0.58), vec2f(0.46, 0.0));
        let c1 = sdSegment(a, vec2f(0.0, 0.0), vec2f(0.24, 0.24));
        return min(d, c1 + 0.015);
    } else {
        var arc = abs(length(uv - vec2f(0.0, 0.18)) - 0.34);
        arc = max(arc, uv.y - 0.22);
        let stem = sdSegment(uv, vec2f(0.0, -0.16), vec2f(0.0, -0.54));
        let base = sdSegment(uv, vec2f(-0.28, -0.54), vec2f(0.28, -0.54));
        return min(arc, min(stem, base));
    }
}

// -----------------------------------------------------------------------------
// Shade Geodesic Energy Barrier Shell (Front or Back Face)
// -----------------------------------------------------------------------------
fn shadeBarrierShell(
    hitPos: vec3f,
    normal: vec3f,
    viewDir: vec3f,
    isFront: bool,
    loopPhase: f32,
    openAmt: f32,
    lightMode: i32
) -> vec4f {
    let localDir = normalize(hitPos - SPHERE_CENTER);
    var latticeDir = localDir;
    let latXZ = rot2D(0.04 * sin(loopPhase * TAU)) * latticeDir.xz;
    latticeDir = vec3f(latXZ.x, latticeDir.y, latXZ.y);
    let latYZ = rot2D(0.08) * latticeDir.yz;
    latticeDir = vec3f(latticeDir.x, latYZ.x, latYZ.y);

    let geo = evalGeodesicHex(latticeDir);

    let impactDir = normalize(vec3f(0.01, 0.03, 1.0));
    let cosTheta = clamp(dot(localDir, impactDir), -1.0, 1.0);
    let theta = acos(cosTheta);

    let cellTheta = acos(clamp(dot(geo.cellCenter, impactDir), -1.0, 1.0));

    let wave1Pos = fract(loopPhase) * (PI + 0.65) - 0.15;
    let wave2Pos = fract(loopPhase + 0.5) * (PI + 0.65) - 0.15;

    let sd1 = (theta - wave1Pos) * 5.2;
    let sd2 = (theta - wave2Pos) * 5.8;
    let sd3 = (cellTheta - wave1Pos) * 4.5;
    let shock1 = exp(-(sd1 * sd1)) * smoothstep(PI + 0.2, 0.15, wave1Pos);
    let shock2 = exp(-(sd2 * sd2)) * smoothstep(PI + 0.2, 0.15, wave2Pos) * 0.65;
    let cellShock = exp(-(sd3 * sd3)) * smoothstep(PI + 0.2, 0.15, wave1Pos);
    let shock = (shock1 + shock2) * (1.0 + 0.75 * openAmt);

    let lineSharp = smoothstep(0.022, 0.004, geo.edgeDist);
    let lineHalo = exp(-geo.edgeDist * 26.0);
    let nodeCore = smoothstep(0.042, 0.012, geo.nodeDist);
    let nodeHalo = exp(-geo.nodeDist * 22.0);

    let burstPulse = 0.88 + 0.12 * sin(loopPhase * TAU * 2.0);
    let burstScale = mix(1.0, 1.55, openAmt) * burstPulse;

    let upRef = vec3f(0.0, 1.0, 0.0);
    let impRight = normalize(cross(upRef, impactDir));
    let impUp = cross(impactDir, impRight);
    let impUV = vec2f(dot(localDir, impRight), dot(localDir, impUp));
    let impAng = atan2(impUV.y, impUV.x);

    let rayNoise1 = noise2D(vec2f(impAng * 9.0, theta * 4.5 - loopPhase * 6.0));
    let rayNoise2 = noise2D(vec2f(impAng * 22.0 + 3.1, theta * 7.0 - loopPhase * 9.0));
    let starRays = pow(clamp(0.55 * rayNoise1 + 0.45 * rayNoise2, 0.0, 1.0), 2.8);
    let fineSpikes = pow(max(0.0, cos(impAng * 18.0 + sin(impAng * 5.0) * 1.4)), 8.0);
    let rayMask = exp(-theta * mix(4.2, 2.9, openAmt)) * (0.28 + 1.25 * starRays + 0.55 * fineSpikes);

    let impactCore = exp(-theta * theta * mix(46.0, 28.0, openAmt)) * burstScale;
    let impactCorona = exp(-theta * mix(5.2, 3.6, openAmt)) * burstScale;

    let fracNoise = abs(noise3D(localDir * 14.0 + geo.cellHash * 7.0) - 0.5);
    let fracLines = smoothstep(0.052, 0.008, fracNoise) * exp(-theta * 2.4) * (0.14 + 0.85 * openAmt);

    let swirl = noise3D(localDir * 3.8 + vec3f(0.0, -loopPhase * 1.5, loopPhase * 0.8));
    let swirl2 = noise3D(localDir * 7.5 - vec3f(loopPhase * 1.2, 0.0, 0.0));
    let plasmaC = 0.55 * swirl + 0.45 * swirl2;

    let ndotv = clamp(abs(dot(normal, viewDir)), 0.0, 1.0);
    let fresnel = pow(1.0 - ndotv, 3.0);
    let rimTight = pow(1.0 - ndotv, 5.5);

    var geomN = normal;
    if (isFront) {
        let tang = normalize(cross(normal, geo.cellCenter + vec3f(1e-4)));
        geomN = normalize(normal + tang * (lineHalo * 0.10));
    }

    var keyDir = normalize(vec3f(0.58, 0.66, 0.48));
    if (lightMode == 2) { keyDir = normalize(vec3f(0.92, 0.24, 0.30)); }
    if (lightMode == 3) { keyDir = normalize(vec3f(-0.20, 0.45, -0.87)); }

    let H = normalize(keyDir + viewDir);
    let specSoftbox = smoothstep(0.962, 0.994, dot(geomN, H)) * 0.75;
    let specBroad = pow(max(dot(geomN, H), 0.0), 48.0) * 0.32;

    if (lightMode == 1) {
        let diff = max(dot(geomN, keyDir), 0.0) * 0.50 + 0.16;
        var gray = diff * (0.18 + 0.16 * geo.cellHash) + fresnel * 0.48 + specSoftbox * 0.68 + specBroad * 0.28;
        gray = gray + (lineSharp * 0.35 + nodeCore * 0.42 + fracLines * 0.18) * select(0.42, 1.0, isFront);
        gray = gray + impactCore * 0.15;
        let alpha = select(
            clamp(0.14 + fresnel * 0.28 + lineSharp * 0.22, 0.0, 0.62),
            clamp(0.24 + fresnel * 0.55 + lineSharp * 0.42 + specSoftbox * 0.38, 0.0, 0.92),
            isFront
        );
        return vec4f(vec3f(gray), alpha);
    }

    var col = vec3f(0.0);

    let cellTint = mix(COL_COBALT * 0.55, COL_CYAN * 0.72, 0.14 + 0.24 * plasmaC + 0.16 * geo.cellHash);
    col = col + cellTint * (0.06 + 0.34 * fresnel);

    let edgeCol = mix(COL_CYAN, COL_CORE, 0.25 + 0.40 * shock + 0.30 * impactCorona);
    let nodeCol = mix(COL_CYAN, COL_CORE, 0.55 + 0.25 * shock);
    let latticeWeight = select(0.38, 1.0, isFront);

    col = col + edgeCol * lineSharp * (1.15 + 0.75 * shock) * latticeWeight;
    col = col + mix(COL_COBALT, COL_CYAN, 0.55) * lineHalo * (0.32 + 0.42 * shock) * latticeWeight;
    col = col + nodeCol * nodeCore * 1.45 * latticeWeight;
    col = col + COL_CYAN * nodeHalo * 0.38 * latticeWeight;

    col = col + mix(COL_COBALT, COL_CYAN, 0.55) * cellShock * (0.28 + 0.35 * openAmt) * select(0.35, 0.75, isFront);

    if (isFront) {
        col = col + COL_GOLD * (impactCorona * 0.95 + rayMask * 1.15 * burstScale);
        col = col + COL_CORE * (impactCore * 1.55 + rayMask * impactCore * 0.75);
        col = col + mix(COL_GOLD, COL_CORE, 0.42) * fracLines * 1.15;
    } else {
        col = col + COL_GOLD * impactCorona * 0.16;
    }

    let rimBoost = select(select(1.0, 1.20, lightMode == 2), 1.45, lightMode == 3);
    col = col + mix(COL_CYAN, COL_CORE, 0.32) * rimTight * 1.35 * rimBoost * select(0.48, 1.0, isFront);

    if (isFront) {
        let reflDir = reflect(-viewDir, geomN);
        let envRefl = evalStudioEnv(reflDir, lightMode);
        col = col + envRefl * (0.14 + 0.48 * fresnel);
        col = col + mix(COL_CYAN, COL_CORE, 0.85) * (specSoftbox * 0.85 + specBroad * 0.35);
    }

    let bottomGlow = smoothstep(-0.42, -0.96, localDir.y);
    col = col + mix(COL_CYAN, COL_CORE, 0.38) * bottomGlow * 0.65;

    let alpha = select(
        clamp(0.10 + 0.28 * fresnel + 0.32 * lineSharp, 0.0, 0.68),
        clamp(0.14 + 0.50 * fresnel + 0.58 * lineSharp + 0.32 * impactCore + 0.28 * specSoftbox, 0.0, 0.95),
        isFront
    );

    return vec4f(col, alpha);
}

// -----------------------------------------------------------------------------
// Volumetric Interior Glow & Downward Energy Column
// -----------------------------------------------------------------------------
fn evalInteriorVolume(ro: vec3f, rd: vec3f, tHit: vec2f, loopPhase: f32, openAmt: f32, lightMode: i32) -> vec3f {
    if (lightMode == 1) { return vec3f(0.0); }

    let pMid = ro + rd * (0.5 * (tHit.x + tHit.y));
    let chord = max(0.0, tHit.y - tHit.x);
    let rel = pMid - SPHERE_CENTER;

    let corePos = SPHERE_CENTER + vec3f(0.01, 0.02, 0.35);
    let toCore = corePos - ro;
    let tClosest = clamp(dot(toCore, rd), tHit.x, tHit.y);
    let dCore = length((ro + rd * tClosest) - corePos);
    let coreVol = exp(-dCore * dCore * 11.5) * (0.55 + 0.42 * openAmt);

    let tCol = clamp(dot(SPHERE_CENTER - ro, rd), tHit.x, tHit.y);
    let pCol = ro + rd * tCol;
    let colRad = length(pCol.xz - SPHERE_CENTER.xz);
    let colYMask = smoothstep(SPHERE_CENTER.y + 0.08, SPHERE_CENTER.y - 0.18, pCol.y)
                 * smoothstep(0.0, 0.16, pCol.y);
    let colNoise = noise3D(vec3f(pCol.xz * 7.0, pCol.y * 5.0 + loopPhase * 4.0));
    let energyCol = exp(-colRad * colRad * 26.0) * colYMask * (0.55 + 0.55 * colNoise);

    let neb = noise3D(rel * 2.8 + vec3f(0.0, loopPhase * 1.2, 0.0));
    var vol = COL_COBALT * chord * 0.065 * (0.4 + 0.6 * neb);
    vol = vol + mix(COL_GOLD, COL_CORE, 0.45) * coreVol * 0.62;
    vol = vol + mix(COL_CYAN, COL_CORE, 0.48) * energyCol * 0.58;
    return vol;
}

// -----------------------------------------------------------------------------
// Concentric Cyan Water/Energy Rings on Wet Floor
// -----------------------------------------------------------------------------
fn evalFloorRings(xz: vec2f, loopPhase: f32, openAmt: f32, lightMode: i32) -> vec3f {
    let r = length(xz);

    let ringWave1 = pow(0.5 + 0.5 * sin(r * 22.0 - loopPhase * TAU * 2.0), 7.0);
    let ringWave2 = pow(0.5 + 0.5 * sin(r * 35.0 - loopPhase * TAU * 3.0 + 1.2), 9.0);
    let shimmer = 0.72 + 0.28 * noise2D(vec2f(atan2(xz.y, xz.x) * 4.0, r * 6.0 - loopPhase * 6.0));

    let ringEnv = smoothstep(0.16, 0.34, r) * smoothstep(1.32, 0.48, r);
    let rings = (ringWave1 * 0.85 + ringWave2 * 0.55) * ringEnv * shimmer;

    let pool = exp(-r * r * 18.0) * (0.95 + 0.35 * openAmt);
    let prq = (r - 0.32) * 15.0;
    let poolRing = exp(-(prq * prq)) * 0.85;

    let spill = exp(-r * 2.05) * (0.28 + 0.16 * openAmt);

    if (lightMode == 1) {
        return vec3f((rings * 0.12 + pool * 0.15) * 0.42);
    }

    var col = COL_COBALT * spill * 0.72;
    col = col + mix(COL_CYAN, COL_CORE, 0.30) * rings * (1.05 + 0.32 * openAmt);
    col = col + mix(COL_CYAN, COL_CORE, 0.60) * (pool + poolRing * 0.60);
    return col;
}

// -----------------------------------------------------------------------------
// Shade Wet Tiled Obsidian Arena Floor (with Real Sphere Reflection)
// -----------------------------------------------------------------------------
fn shadeFloor(hitPos: vec3f, rd: vec3f, loopPhase: f32, openAmt: f32, lightMode: i32) -> vec3f {
    let fnrm = floorNormal(hitPos.xz);
    let N = fnrm.n;
    let groutMask = fnrm.groutMask;
    let wetness = fnrm.wetness;
    let tileId = fnrm.tileId;
    let V = -rd;

    let tRand = hash12(tileId);
    var albedo = mix(COL_OBSIDIAN * 0.08, COL_OBSIDIAN * (0.18 + 0.10 * tRand), groutMask);
    if (lightMode == 1) {
        albedo = vec3f(mix(0.03, 0.08 + 0.03 * tRand, groutMask));
    }

    var keyDir = normalize(vec3f(0.55, 0.72, 0.42));
    if (lightMode == 2) { keyDir = normalize(vec3f(0.92, 0.20, 0.32)); }
    if (lightMode == 3) { keyDir = normalize(vec3f(-0.18, 0.42, -0.89)); }

    let ndotl = max(dot(N, keyDir), 0.0);
    let ndotv = clamp(dot(N, V), 0.0, 1.0);
    let fresnel = mix(0.04, 0.85, pow(1.0 - ndotv, 4.0));
    let gloss = mix(0.22, 0.92, wetness);

    let H = normalize(keyDir + V);
    let specPow = mix(20.0, 150.0, wetness);
    let spec = pow(max(dot(N, H), 0.0), specPow) * mix(0.10, 0.85, wetness);

    let keyCol = select(vec3f(0.45, 0.65, 0.95), vec3f(0.75), lightMode == 1);
    var col = albedo * (0.20 + 0.65 * ndotl) + keyCol * spec * 0.45;

    let R = reflect(rd, N);
    var envRefl = evalStudioEnv(R, lightMode);

    let reflSphere = intersectSphere(hitPos + N * 0.005, R, SPHERE_CENTER, SPHERE_RADIUS);
    if (reflSphere.x > 0.0) {
        let spHit = hitPos + N * 0.005 + R * reflSphere.x;
        let spN = normalize(spHit - SPHERE_CENTER);
        let spShade = shadeBarrierShell(spHit, spN, -R, true, loopPhase, openAmt, lightMode);
        envRefl = mix(envRefl, spShade.xyz, spShade.w * mix(0.35, 0.88, wetness));
    }

    col = col + envRefl * fresnel * gloss * select(0.82, 0.48, lightMode == 1);

    let rings = evalFloorRings(hitPos.xz, loopPhase, openAmt, lightMode);
    col = col + rings * mix(0.65, 1.12, wetness);

    if (lightMode != 1) {
        let fgDist = length(hitPos.xz - vec2f(0.18, 1.38));
        let sparkleField = pow(noise2D(hitPos.xz * 14.0 + vec2f(0.0, loopPhase * 2.0)), 6.0);
        let goldSpill = exp(-fgDist * 1.75) * wetness * (0.18 + 1.5 * sparkleField);
        col = col + COL_GOLD * goldSpill * 0.48;
    }

    let dist = length(hitPos.xz);
    let fog = 1.0 - exp(-dist * dist * 0.025);
    let fogCol = select(COL_OBSIDIAN * 0.14, vec3f(0.045), lightMode == 1);
    col = mix(col, fogCol, clamp(fog, 0.0, 0.90));

    return col;
}

// -----------------------------------------------------------------------------
// Floating Golden Rune Motes & Sparkles Orbiting Outside the Dome
// -----------------------------------------------------------------------------
fn evalFloatingRunes(
    ro: vec3f,
    rd: vec3f,
    camRight: vec3f,
    camUp: vec3f,
    maxT: f32,
    loopPhase: f32,
    openAmt: f32,
    lightMode: i32
) -> vec3f {
    if (lightMode == 1) { return vec3f(0.0); }

    var accum = vec3f(0.0);
    let loopAng = loopPhase * TAU;

    for (var i: i32 = 0; i < 14; i = i + 1) {
        let fi = f32(i);
        let baseAng = fi * (TAU / 14.0) + 0.22;
        let ang = baseAng + 0.14 * sin(loopAng + fi * 0.9);
        let rad = SPHERE_RADIUS + 0.21 + 0.07 * sin(fi * 2.3 + loopAng);
        let zOff = 0.28 * cos(fi * 1.7 + loopAng);

        var rPos = SPHERE_CENTER + vec3f(cos(ang) * rad, sin(ang) * rad * 0.98 + 0.04, zOff);
        rPos = vec3f(rPos.x, max(rPos.y, 0.16), rPos.z);

        let denom = dot(rd, normalize(rPos - ro));
        let toRune = rPos - ro;
        let t = dot(toRune, rd);
        if (t <= 0.1 || t > maxT) { continue; }

        let closest = ro + rd * t;
        let diff = closest - rPos;
        let size = 0.078 + 0.014 * sin(fi * 3.1);
        var uv = vec2f(dot(diff, camRight), dot(diff, camUp)) / size;

        if (dot(uv, uv) > 1.8) { continue; }

        uv = rot2D(0.18 * sin(loopAng + fi * 1.3)) * uv;

        let rType = i - (i / 4) * 4;
        let d = evalRuneSDF(uv, rType);
        let stroke = smoothstep(0.095, 0.025, d);
        let glow = exp(-d * 7.5) * 0.45;
        let twinkle = 0.78 + 0.22 * sin(loopAng * 2.0 + fi * 1.9);

        accum = accum + (COL_CORE * stroke * 0.95 + COL_GOLD * (stroke * 0.75 + glow)) * twinkle * (1.0 + 0.30 * openAmt);
    }

    for (var j: i32 = 0; j < 3; j = j + 1) {
        let fj = f32(j);
        let rPos = vec3f(
            mix(-0.08, 0.55, fj * 0.5) + 0.04 * sin(loopAng + fj * 2.1),
            0.09 + 0.03 * sin(loopAng + fj * 1.7),
            1.42 + fj * 0.24
        );
        let t = dot(rPos - ro, rd);
        if (t <= 0.1 || t > maxT) { continue; }

        let diff = (ro + rd * t) - rPos;
        let uv = vec2f(dot(diff, camRight), dot(diff, camUp)) / 0.095;
        if (dot(uv, uv) > 1.8) { continue; }

        let d = evalRuneSDF(uv, select(select(0, 3, j == 1), 1, j == 0));
        let stroke = smoothstep(0.095, 0.025, d);
        let glow = exp(-d * 6.5) * 0.42;
        accum = accum + (COL_CORE * stroke * 0.85 + COL_GOLD * (stroke * 0.85 + glow)) * 0.92;
    }

    for (var k: i32 = 0; k < 26; k = k + 1) {
        let fk = f32(k);
        let a = fk * 2.3999632 + loopAng * select(-0.5, 0.5, mod_(fk, 2.0) < 0.5);
        let elev = sin(fk * 1.7 + loopAng) * 0.85;
        let r = SPHERE_RADIUS + 0.10 + 0.26 * hash12(vec2f(fk, 7.3));
        var mPos = SPHERE_CENTER + vec3f(cos(a) * r, elev * 0.95, sin(a) * r * 0.65);
        if (k >= 20) {
            let tF = (fk - 20.0) / 6.0;
            mPos = vec3f(0.45 + 0.28 * sin(tF * 5.0 + loopAng), 0.06 + 0.08 * tF, 0.95 + tF * 0.85);
        }
        mPos = vec3f(mPos.x, max(mPos.y, 0.04), mPos.z);

        let t = dot(mPos - ro, rd);
        if (t <= 0.1 || t > maxT) { continue; }
        let dist = length((ro + rd * t) - mPos);
        let mote = exp(-dist * dist * 4200.0);
        let halo = exp(-dist * 52.0) * 0.22;
        let tw = 0.65 + 0.35 * sin(loopAng * 3.0 + fk * 2.7);
        accum = accum + (COL_CORE * mote * 1.4 + COL_GOLD * halo) * tw;
    }

    return accum;
}

// -----------------------------------------------------------------------------
// ACES Filmic Tone Mapping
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

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = max(u.res, vec2f(1.0));
    let uv = (fc - 0.5 * res) / min(res.x, res.y);

    let loopPhase = mod_(max(u.time, 0.0), 3.0) / 3.0;
    let openAmt = clamp(u.open, 0.0, 1.0);

    var ro = vec3f(0.0, 2.02, 3.02);
    var ta = vec3f(0.0, 0.92, 0.0);
    var fov = 1.18;

    if (u.cam_mode == 1) {
        ro = vec3f(0.46, 1.40, 2.38);
        ta = vec3f(0.18, 1.12, 0.48);
        fov = 2.10;
    }

    let camForward = normalize(ta - ro);
    let camRight = normalize(cross(camForward, vec3f(0.0, 1.0, 0.0)));
    let camUp = cross(camRight, camForward);
    let rd = normalize(camForward * fov + camRight * uv.x + camUp * uv.y);

    var col = evalStudioEnv(rd, u.light_mode);
    var sceneT = 1e5;

    if (rd.y < -1e-4) {
        let tFloor = -ro.y / rd.y;
        if (tFloor > 0.0 && tFloor < 60.0) {
            sceneT = tFloor;
            let floorPos = ro + rd * tFloor;
            col = shadeFloor(floorPos, rd, loopPhase, openAmt, u.light_mode);
        }
    }

    let tSphere = intersectSphere(ro, rd, SPHERE_CENTER, SPHERE_RADIUS);
    if (tSphere.x > 0.0 && tSphere.x < sceneT) {
        let frontPos = ro + rd * tSphere.x;
        let frontN = normalize(frontPos - SPHERE_CENTER);
        let refrDir = refract_(rd, frontN, 0.94);
        if (length(refrDir) > 0.1 && refrDir.y < -1e-4) {
            let tRefrFloor = -frontPos.y / refrDir.y;
            if (tRefrFloor > 0.0 && tRefrFloor < 40.0) {
                let rfPos = frontPos + refrDir * tRefrFloor;
                let rfCol = shadeFloor(rfPos, refrDir, loopPhase, openAmt, u.light_mode);
                col = mix(col, rfCol, 0.65);
            }
        }

        if (u.light_mode != 1) {
            col = col * vec3f(0.45, 0.58, 0.88);
        }

        if (tSphere.y > 0.0 && tSphere.y < sceneT) {
            let backPos = ro + rd * tSphere.y;
            let backN = normalize(backPos - SPHERE_CENTER);
            let backShade = shadeBarrierShell(backPos, -backN, -rd, false, loopPhase, openAmt, u.light_mode);
            col = mix(col, backShade.xyz, backShade.w * 0.45) + backShade.xyz * 0.35;
        }

        col = col + evalInteriorVolume(ro, rd, tSphere, loopPhase, openAmt, u.light_mode);

        let frontShade = shadeBarrierShell(frontPos, frontN, -rd, true, loopPhase, openAmt, u.light_mode);
        col = mix(col, frontShade.xyz, frontShade.w * 0.42) + frontShade.xyz * 0.68;
    }

    if (u.light_mode != 1) {
        let toCenter = SPHERE_CENTER - ro;
        let tNear = max(dot(toCenter, rd), 0.0);
        let dAxis = length((ro + rd * tNear) - SPHERE_CENTER);
        let outerHalo = exp(-max(dAxis - SPHERE_RADIUS, 0.0) * 6.5) * smoothstep(SPHERE_RADIUS * 0.78, SPHERE_RADIUS, dAxis);
        col = col + mix(COL_COBALT, COL_CYAN, 0.55) * outerHalo * 0.24;

        let impWorld = SPHERE_CENTER + normalize(vec3f(0.01, 0.03, 1.0)) * SPHERE_RADIUS;
        let tImp = max(dot(impWorld - ro, rd), 0.0);
        let dImp = length((ro + rd * tImp) - impWorld);
        let impBloom = exp(-dImp * 5.2) * (0.12 + 0.10 * openAmt);
        col = col + mix(COL_GOLD, COL_CORE, 0.38) * impBloom;
    }

    let runeMaxT = select(sceneT, min(sceneT, tSphere.x + 0.35), tSphere.x > 0.0);
    col = col + evalFloatingRunes(ro, rd, camRight, camUp, runeMaxT, loopPhase, openAmt, u.light_mode);

    let vig = 1.0 - 0.24 * dot(uv, uv);
    col = col * vig;
    col = col + select(COL_OBSIDIAN * 0.03, vec3f(0.004), u.light_mode == 1);

    col = acesToneMap(col * 0.82);
    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
