// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Pahoehoe lava crust folding. Ported from thermal/lib/01_pahoehoe_lava_crust_folding.glsl.
// The GLSL study declares only the five core uniforms, so the standard 32-byte
// Uniforms block covers it (no study extras need baking).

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

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = fract(p3_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uv = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uv.x), mix(c, d, uv.x), uv.y);
}

fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uv = f * f * (3.0 - 2.0 * f);
    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));
    return mix(
        mix(mix(n000, n100, uv.x), mix(n010, n110, uv.x), uv.y),
        mix(mix(n001, n101, uv.x), mix(n011, n111, uv.x), uv.y),
        uv.z
    );
}

fn fbm2(p_in: vec2f) -> f32 {
    var s = 0.0;
    var a = 0.5;
    let rot = mat2x2f(0.80, 0.60, -0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s = s + a * vnoise2(p);
        p = rot * p * 2.03 + vec2f(17.1, 31.7);
        a = a * 0.5;
    }
    return s;
}

fn fbm3(p_in: vec3f) -> f32 {
    var s = 0.0;
    var a = 0.5;
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s = s + a * vnoise3(p);
        p = p * 2.04 + vec3f(13.7, 29.3, 41.1);
        a = a * 0.5;
    }
    return s;
}

// Voronoi edge distance for jagged tectonic tension cracks
fn voronoiEdge(x: vec2f) -> vec2f {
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
    return vec2f(md, hash12(n + mg));
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * h * k * (1.0 / 6.0);
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn sdEllipsoid(p: vec3f, r: vec3f) -> f32 {
    let k0 = length(p / r);
    let k1 = length(p / (r * r));
    return k0 * (k0 - 1.0) / max(k1, 0.0001);
}

fn flowCoords(p: vec3f) -> vec2f {
    let c = 0.94;
    let s = 0.34;
    let xz = mat2x2f(c, -s, s, c) * p.xz;
    return xz;
}

// Returns vec4(tearMask, tearFloorDepth, lipMask, glowProximity)
fn evalTears(p: vec3f) -> vec4f {
    let openAmt = clamp(u.open, 0.0, 1.0);
    let uv = flowCoords(p);
    let creep = u.time * 0.14;

    let warp1 = vec2f(
        fbm2(uv * 2.6 + vec2f(0.0, -creep * 0.45)),
        fbm2(uv * 2.6 + vec2f(5.2, 1.3 - creep * 0.45))
    ) - 0.5;
    let warp2 = vec2f(
        fbm2(uv * 6.8 + warp1 * 1.4),
        fbm2(uv * 6.8 + warp1 * 1.4 + vec2f(9.1, 4.7))
    ) - 0.5;

    let wuv = uv + warp1 * 0.28 + warp2 * 0.065;

    let arc1 = abs((wuv.y - 0.16) + 0.50 * wuv.x * wuv.x - 0.16 * sin(wuv.x * 2.3));
    let arc2 = abs((wuv.y + 0.28) + 0.34 * wuv.x * wuv.x - 0.38 * wuv.x);
    let arc3 = abs(wuv.x - 0.11 * sin(wuv.y * 2.5) + 0.08) + max(0.0, -wuv.y - 0.12) * 0.45;

    let vor = voronoiEdge(uv * 2.15 + warp1 * 0.42 + vec2f(0.0, -creep * 0.35));

    let dMain = min(arc1, min(arc2 * 1.18, arc3 * 1.28));
    let dCrack = min(dMain, vor.x * 0.92 + 0.028);

    let rimFade = smoothstep(0.06, 0.25, p.y) * smoothstep(1.28, 0.68, length(uv * vec2f(1.05, 0.88)));

    let baseWidth = mix(0.017, 0.048, openAmt) * rimFade;
    let edgeSoft = mix(0.012, 0.018, openAmt);

    let tearMask = (1.0 - smoothstep(baseWidth * 0.45, baseWidth + edgeSoft, dCrack)) * rimFade;

    var tearFloor = (1.0 - smoothstep(0.0, baseWidth * 1.45 + edgeSoft * 1.35, dCrack)) * rimFade;
    tearFloor = tearFloor * tearFloor * (3.0 - 2.0 * tearFloor);

    let lip = smoothstep(baseWidth * 0.75, baseWidth * 1.45, dCrack)
              * (1.0 - smoothstep(baseWidth * 1.45, baseWidth * 2.55 + 0.032, dCrack))
              * rimFade;

    let glowProx = exp(-dCrack * mix(18.0, 11.5, openAmt)) * smoothstep(0.03, 0.18, p.y);

    return vec4f(tearMask, tearFloor, lip, glowProx);
}

fn mapHero(p: vec3f) -> f32 {
    let uv = flowCoords(p);
    let creep = u.time * 0.22;

    let q1 = vec3f(uv.x, p.y - 0.16, uv.y + 0.05);
    let lobe1 = sdEllipsoid(q1, vec3f(1.02, 0.44, 1.22));

    let q2 = vec3f(uv.x - 0.24, p.y - 0.12, uv.y - 0.68);
    let lobe2 = sdEllipsoid(q2, vec3f(0.62, 0.34, 0.66));

    let q3 = vec3f(uv.x + 0.56, p.y - 0.11, uv.y - 0.18);
    let lobe3 = sdEllipsoid(q3, vec3f(0.56, 0.30, 0.74));

    let q4 = vec3f(uv.x + 0.12, p.y - 0.22, uv.y + 0.68);
    let lobe4 = sdEllipsoid(q4, vec3f(0.74, 0.44, 0.64));

    var baseLobe = smin(lobe1, lobe2, 0.26);
    baseLobe = smin(baseLobe, lobe3, 0.24);
    baseLobe = smin(baseLobe, lobe4, 0.28);

    let bottomCut = -p.y + 0.002;
    baseLobe = smax(baseLobe, bottomCut, 0.085);

    let macroNoise = fbm2(uv * 1.45 + vec2f(2.3, -1.7)) - 0.5;
    baseLobe = baseLobe - macroNoise * 0.058 * smoothstep(0.02, 0.22, p.y);

    let flowWarp = (fbm2(uv * 2.1 + vec2f(3.1, -creep * 0.35)) - 0.5) * 0.22;
    let arcPhase = (uv.y + 0.56 * uv.x * uv.x + flowWarp) * 15.5 - creep * 2.8;

    let rope1 = sin(arcPhase + 0.42 * sin(arcPhase));
    let rope2 = sin(arcPhase * 2.0 + 0.30 * sin(arcPhase * 2.0) + 1.1);
    let rope3 = sin(arcPhase * 4.0 + flowWarp * 6.0);

    let sidePhase = (uv.y - 0.45 * uv.x + 0.42 * uv.x * uv.x) * 18.5 - creep * 2.4;
    let sideRope = sin(sidePhase + 0.32 * sin(sidePhase));

    let topMask = smoothstep(0.05, 0.26, p.y);
    let ropeDisp = (rope1 * 0.028 + rope2 * 0.010 + rope3 * 0.0032 + sideRope * 0.007) * topMask;

    let micro = (fbm3(vec3f(uv * 11.5, p.y * 6.5 - creep * 0.3)) - 0.5) * 0.008 * topMask;

    let tears = evalTears(p);
    let openAmt = clamp(u.open, 0.0, 1.0);
    let tearDepth = mix(0.048, 0.082, openAmt) * tears.y;
    let lipLift = 0.014 * tears.z;

    let magmaBillow = (vnoise2(uv * 12.0 + vec2f(0.0, -u.time * 0.35)) - 0.5) * 0.009 * tears.x;

    let crustWeight = 1.0 - tears.x * 0.88;
    let d = baseLobe - (ropeDisp + micro) * crustWeight - lipLift + tearDepth - magmaBillow;

    return d * 0.38;
}

fn map(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0014;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * map(p + k.xyy * e) +
        k.yyx * map(p + k.yyx * e) +
        k.yxy * map(p + k.yxy * e) +
        k.xxx * map(p + k.xxx * e)
    );
}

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
        let h = 0.02 + 0.075 * f32(i);
        let d = map(p + n * h);
        occ = occ + (h - d) * sca;
        sca = sca * 0.72;
    }
    return clamp(1.0 - 2.4 * occ, 0.08, 1.0);
}

fn planckMagma(tempK: f32) -> vec3f {
    let t = clamp((tempK - 900.0) / 1050.0, 0.0, 1.0);
    let c0 = vec3f(0.28, 0.012, 0.002);
    let c1 = vec3f(0.95, 0.14, 0.012);
    let c2 = vec3f(1.00, 0.48, 0.055);
    let c3 = vec3f(1.00, 0.84, 0.34);
    let c4 = vec3f(1.00, 0.97, 0.84);

    var col = mix(c0, c1, smoothstep(0.00, 0.28, t));
    col = mix(col, c2, smoothstep(0.25, 0.56, t));
    col = mix(col, c3, smoothstep(0.54, 0.82, t));
    col = mix(col, c4, smoothstep(0.80, 1.00, t));
    return col;
}

fn studioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let up = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    var sky = mix(vec3f(0.045, 0.048, 0.055), vec3f(0.11, 0.115, 0.128), smoothstep(0.45, 0.95, up));

    var box1Dir = normalize(vec3f(-0.62, 0.66, 0.42));
    var box2Dir = normalize(vec3f(0.72, 0.42, -0.55));
    var box3Dir = normalize(vec3f(0.05, 0.94, 0.20));

    var box1Col = vec3f(1.35, 1.28, 1.20);
    var box2Col = vec3f(0.82, 0.94, 1.15);
    var box3Col = vec3f(0.42, 0.44, 0.48);

    if (lightMode == 1) {
        box1Col = vec3f(1.25);
        box2Col = vec3f(0.75);
        box3Col = vec3f(0.48);
        sky = vec3f(mix(0.08, 0.16, smoothstep(0.42, 0.95, up)));
    } else if (lightMode == 2) {
        box1Dir = normalize(vec3f(-0.92, 0.24, 0.30));
        box2Dir = normalize(vec3f(0.86, 0.22, -0.45));
        box1Col = vec3f(1.55, 1.44, 1.32);
        box2Col = vec3f(0.55, 0.65, 0.80);
        box3Col = vec3f(0.22, 0.24, 0.28);
    } else if (lightMode == 3) {
        box1Dir = normalize(vec3f(-0.25, 0.44, -0.86));
        box2Dir = normalize(vec3f(0.55, 0.36, -0.75));
        box1Col = vec3f(1.75, 1.65, 1.55);
        box2Col = vec3f(0.95, 1.05, 1.22);
        box3Col = vec3f(0.24, 0.25, 0.28);
    }

    let sb1 = smoothstep(0.74, 0.94, dot(rd, box1Dir));
    let sb2 = smoothstep(0.78, 0.95, dot(rd, box2Dir));
    let sb3 = smoothstep(0.68, 0.92, dot(rd, box3Dir));

    let negFlagL = smoothstep(0.62, 0.88, dot(rd, normalize(vec3f(-0.96, 0.14, -0.22))));
    let negFlagR = smoothstep(0.62, 0.88, dot(rd, normalize(vec3f(0.95, 0.18, 0.25))));
    let negMask = 1.0 - 0.68 * max(negFlagL, negFlagR);

    let env = sky * negMask + sb1 * box1Col + sb2 * box2Col + sb3 * box3Col;
    return env;
}

fn fresnelSchlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

fn distGGX(NdotH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let d = NdotH * NdotH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 0.0001);
}

fn geomSmith(NdotV: f32, NdotL: f32, rough: f32) -> f32 {
    var k = (rough + 1.0);
    k = (k * k) * 0.125;
    let g1 = NdotV / (NdotV * (1.0 - k) + k);
    let g2 = NdotL / (NdotL * (1.0 - k) + k);
    return g1 * g2;
}

fn evalDirectLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, F0: vec3f) -> vec3f {
    let NdotL = max(dot(N, L), 0.0);
    if (NdotL <= 0.0) { return vec3f(0.0); }
    let NdotV = max(dot(N, V), 0.001);
    let H = normalize(V + L);
    let NdotH = max(dot(N, H), 0.0);
    let HdotV = max(dot(H, V), 0.0);

    let F = fresnelSchlick(HdotV, F0);
    let D = distGGX(NdotH, rough);
    let G = geomSmith(NdotV, NdotL, rough);

    let spec = (D * G * F) / max(4.0 * NdotV * NdotL, 0.001);
    let kD = (vec3f(1.0) - F);
    return (kD * albedo / PI + spec) * lightCol * NdotL;
}

fn obsidianIridescence(NdotV: f32, p: vec3f) -> vec3f {
    let film = 1.65 + 0.75 * fbm2(flowCoords(p) * 3.8 + vec2f(p.y * 2.5));
    let opd = film * (1.0 - 0.65 * NdotV);
    let phase = 6.28318 * (opd + vec3f(0.02, 0.28, 0.58));
    var irid = 0.5 + 0.5 * cos(phase);
    irid = mix(vec3f(0.42, 0.45, 0.52), irid, 0.72);
    let graz = pow(clamp(1.0 - NdotV, 0.0, 1.0), 2.2);
    return irid * graz;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    let mapped = clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
    return mapped * 0.90;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / u.res.y;

    var ro = vec3f(0.42, 1.72, 2.58);
    var ta = vec3f(0.02, 0.24, 0.06);
    var fov = 2.05;

    if (u.cam_mode == 1) {
        ro = vec3f(0.18, 0.86, 1.12);
        ta = vec3f(0.00, 0.30, 0.10);
        fov = 2.65;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fov * cw);

    var t = 0.0;
    let tMax = 18.0;
    var hit = false;
    for (var i: i32 = 0; i < 200; i = i + 1) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.0008) {
            hit = true;
            break;
        }
        t = t + d;
        if (t > tMax) { break; }
    }

    let bg = studioEnv(rd, u.light_mode);
    let bgGrad = smoothstep(-0.15, 0.55, rd.y);
    var col = mix(vec3f(0.042, 0.044, 0.050), bg * 0.55, bgGrad);
    if (u.light_mode == 1) {
        col = vec3f(mix(0.09, 0.16, bgGrad));
    }

    if (hit) {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        let N = calcNormal(p);
        let V = -rd;
        let NdotV = max(dot(N, V), 0.001);
        let ao = calcAO(p, N);

        var L1 = normalize(vec3f(-0.62, 0.68, 0.40));
        var C1 = vec3f(2.25, 2.15, 2.02);
        var L2 = normalize(vec3f(0.74, 0.40, -0.54));
        var C2 = vec3f(1.18, 1.32, 1.58);
        let L3 = normalize(vec3f(0.08, 0.92, 0.25));
        var C3 = vec3f(0.42, 0.44, 0.48);

        if (u.light_mode == 1) {
            C1 = vec3f(2.15);
            C2 = vec3f(1.05);
            C3 = vec3f(0.55);
        } else if (u.light_mode == 2) {
            L1 = normalize(vec3f(-0.92, 0.24, 0.30));
            C1 = vec3f(2.85, 2.68, 2.48);
            L2 = normalize(vec3f(0.86, 0.22, -0.45));
            C2 = vec3f(0.82, 0.94, 1.12);
            C3 = vec3f(0.24, 0.26, 0.30);
        } else if (u.light_mode == 3) {
            L1 = normalize(vec3f(-0.22, 0.42, -0.88));
            C1 = vec3f(3.10, 2.95, 2.80);
            L2 = normalize(vec3f(0.55, 0.36, -0.75));
            C2 = vec3f(1.35, 1.48, 1.68);
            C3 = vec3f(0.28, 0.30, 0.34);
        }

        let sh1 = softShadow(p + N * 0.014, L1, 6.0, 10.0);
        let sh2 = softShadow(p + N * 0.014, L2, 6.0, 8.0);

        let openAmt = clamp(u.open, 0.0, 1.0);

        if (isBench) {
            let grain = fbm2(p.xz * 7.5);
            let pores = vnoise2(p.xz * 28.0);
            var benchAlbedo = mix(vec3f(0.042, 0.043, 0.048), vec3f(0.068, 0.066, 0.064), grain);
            benchAlbedo = benchAlbedo * (0.86 + 0.14 * pores);
            var benchRough = mix(0.36, 0.56, grain);
            let benchF0 = vec3f(0.045);

            if (u.light_mode == 1) {
                benchAlbedo = vec3f(0.18 + 0.03 * grain);
                benchRough = 0.52;
            }

            let direct = evalDirectLight(N, V, L1, C1, benchAlbedo, benchRough, benchF0) * sh1
                        + evalDirectLight(N, V, L2, C2, benchAlbedo, benchRough, benchF0) * sh2
                        + evalDirectLight(N, V, L3, C3, benchAlbedo, benchRough, benchF0) * ao;

            let R = reflect(-V, N);
            let envSpec = studioEnv(R, u.light_mode) * fresnelSchlick(NdotV, benchF0) * (1.0 - benchRough * 0.65);
            let envDiff = studioEnv(N, u.light_mode) * benchAlbedo * 0.65;

            var surf = direct + (envDiff + envSpec) * ao;

            if (u.light_mode != 1) {
                let lobeDist = max(dHero, 0.0);
                let benchGlow = exp(-lobeDist * 2.35) * mix(0.45, 1.05, openAmt);
                let tearBias = 0.65 + 0.35 * fbm2(p.xz * 1.8);
                let magmaBounceCol = vec3f(1.0, 0.28, 0.035);
                surf = surf + magmaBounceCol * benchGlow * tearBias * (benchAlbedo * 3.8 + vec3f(0.06) * fresnelSchlick(NdotV, benchF0));
            }

            let fog = smoothstep(3.8, 12.5, length(p.xz));
            col = mix(surf, col, fog);
        } else {
            let tears = evalTears(p);
            let tearMask = tears.x;
            let tearFloor = tears.y;
            let lipMask = tears.z;
            let glowProx = tears.w;

            let fuv = flowCoords(p);
            let microTex = fbm3(vec3f(fuv * 11.0, p.y * 8.0));
            let striae = vnoise2(vec2f(fuv.x * 24.0, fuv.y * 5.0));

            var crustAlbedo = mix(vec3f(0.014, 0.015, 0.018), vec3f(0.036, 0.038, 0.042), microTex);
            let crestFactor = smoothstep(0.10, 0.52, N.y) * (1.0 - lipMask * 0.40);
            var roughSharp = mix(0.17, 0.075, crestFactor * (0.65 + 0.35 * striae));
            var roughBroad = mix(0.62, 0.40, microTex);
            var crustF0 = vec3f(0.075);

            var iridTint = vec3f(0.0);
            if (u.light_mode != 1) {
                iridTint = obsidianIridescence(NdotV, p) * crestFactor * (1.0 - tearMask);
                crustF0 = mix(crustF0, vec3f(0.125) + iridTint * 0.30, 0.78);
            } else {
                crustAlbedo = vec3f(0.36 + 0.06 * microTex);
                roughSharp = 0.44;
                roughBroad = 0.62;
                crustF0 = vec3f(0.04);
            }

            let dSharp = evalDirectLight(N, V, L1, C1, crustAlbedo, roughSharp, crustF0) * sh1
                        + evalDirectLight(N, V, L2, C2, crustAlbedo, roughSharp, crustF0) * sh2;
            let dBroad = evalDirectLight(N, V, L1, C1, crustAlbedo, roughBroad, vec3f(0.035)) * sh1
                        + evalDirectLight(N, V, L2, C2, crustAlbedo, roughBroad, vec3f(0.035)) * sh2
                        + evalDirectLight(N, V, L3, C3, crustAlbedo, roughBroad, vec3f(0.035)) * ao;
            let direct = mix(dBroad, dSharp, 0.68);

            let R = reflect(-V, N);
            let envR = studioEnv(R, u.light_mode);
            let envN = studioEnv(N, u.light_mode);
            let F_ibl = fresnelSchlick(NdotV, crustF0);
            let envSpec = envR * F_ibl * mix(0.65, 1.38, crestFactor);
            let envDiff = envN * crustAlbedo * 0.72;

            var crustCol = direct + (envDiff + envSpec) * ao;

            if (u.light_mode != 1) {
                crustCol = crustCol + iridTint * (envR * 0.65 + vec3f(0.06)) * ao;

                let eps = 0.022;
                let tearGrad = vec2f(
                    evalTears(p + vec3f(eps, 0.0, 0.0)).w - evalTears(p - vec3f(eps, 0.0, 0.0)).w,
                    evalTears(p + vec3f(0.0, 0.0, eps)).w - evalTears(p - vec3f(0.0, 0.0, eps)).w
                );
                let bounceDir = normalize(vec3f(tearGrad.x, 0.22, tearGrad.y) + vec3f(0.0001));
                let bounceWrap = clamp(dot(N, bounceDir) * 0.75 + 0.25, 0.0, 1.0);
                let bounceSpec = pow(max(dot(reflect(-V, N), bounceDir), 0.0), 16.0) * crestFactor;

                let bounceStrength = glowProx * (1.0 - tearMask * 0.75) * mix(0.55, 1.05, openAmt);
                let bounceColor = mix(vec3f(1.0, 0.22, 0.02), vec3f(1.0, 0.38, 0.05), openAmt);
                crustCol = crustCol + bounceColor * bounceStrength * (bounceWrap * (crustAlbedo * 3.2 + vec3f(0.045)) + bounceSpec * 0.55);

                let convect = fbm2(fuv * 7.5 + vec2f(u.time * 0.12, -u.time * 0.26));
                let convect2 = vnoise2(fuv * 16.0 - vec2f(0.0, u.time * 0.32));
                let crustSkim = smoothstep(0.54, 0.78, convect * 0.68 + convect2 * 0.32) * (1.0 - tearFloor * 0.45);

                let pulse = 0.5 + 0.5 * sin(u.time * 1.4 + fuv.y * 3.5);
                let tempK = 940.0
                            + pow(tearFloor, 1.15) * mix(540.0, 860.0, openAmt)
                            + convect * 140.0
                            + pulse * 48.0
                            - crustSkim * 380.0;

                let magmaCol = planckMagma(tempK);
                let emitGain = mix(1.30, 3.10, pow(tearFloor, 1.35)) * mix(0.85, 1.18, openAmt);
                let emission = magmaCol * emitGain * smoothstep(0.08, 0.58, tearMask);

                let moltenMix = smoothstep(0.22, 0.76, tearMask) * (1.0 - crustSkim * 0.48);
                col = mix(crustCol, crustCol * 0.15 + emission, moltenMix);
                col = col + planckMagma(1020.0 + openAmt * 210.0) * lipMask * 0.22 * mix(0.55, 1.05, openAmt);
            } else {
                let luma = dot(crustCol, vec3f(0.2126, 0.7152, 0.0722));
                col = vec3f(luma);
            }
        }
    }

    col = max(col, vec3f(0.006));

    col = acesToneMap(col);
    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));

    let vig = 1.0 - 0.16 * dot(uv, uv);
    col = col * clamp(vig, 0.80, 1.0);

    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(g);
    }

    return vec4f(col, 1.0);
}
