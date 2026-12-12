// Grass blade
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-leaves-lib-10-grass-blade
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from leaves/lib/10_grass_blade.glsl. The optional wind rig is left at
// its still default; the standard Uniforms block supplies grayscale/macro.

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

fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

const PI: f32 = 3.14159265359;

fn hash21(p: vec2f) -> f32 {
    var p3: vec3f = fract(vec3f(p.xyx) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn vnoise(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i), hash21(i + vec2f(1.0, 0.0)), f.x),
        mix(hash21(i + vec2f(0.0, 1.0)), hash21(i + vec2f(1.0, 1.0)), f.x),
        f.y
    );
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn safeDir(rd: vec3f) -> vec3f {
    return 1.0 / (rd + select(vec3f(0.0), vec3f(1.0), abs(rd) < vec3f(1e-7)) * 1e-7);
}

fn boxIntersect(ro: vec3f, rd: vec3f, bmin: vec3f, bmax: vec3f) -> vec2f {
    let inv = safeDir(rd);
    let t0 = (bmin - ro) * inv;
    let t1 = (bmax - ro) * inv;
    let tsm = min(t0, t1);
    let tbg = max(t0, t1);
    return vec2f(max(max(tsm.x, tsm.y), tsm.z), min(min(tbg.x, tbg.y), tbg.z));
}

fn grassCenter(s: f32) -> vec3f {
    let x = 0.04 * sin(s * PI * 1.15);
    let y = -0.78 + 1.62 * s - 0.56 * s * s * s;
    let z = -0.35 + 0.15 * s + 0.92 * s * s;
    return vec3f(x, y, z);
}

fn grassTangent(s: f32) -> vec3f {
    let dx = 0.04 * PI * 1.15 * cos(s * PI * 1.15);
    let dy = 1.62 - 1.68 * s * s;
    let dz = 0.15 + 1.84 * s;
    return normalize(vec3f(dx, dy, dz));
}

fn projectGrassS(p: vec3f) -> f32 {
    var s = clamp((p.y + 0.78) * 0.52 + (p.z + 0.35) * 0.38, 0.0, 1.0);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        let c = grassCenter(s);
        let t = vec3f(
            0.04 * PI * 1.15 * cos(s * PI * 1.15),
            1.62 - 1.68 * s * s,
            0.15 + 1.84 * s
        );
        let num = dot(p - c, t);
        let den = max(dot(t, t), 1e-4);
        s = clamp(s + num / den, 0.0, 1.0);
    }
    return s;
}

fn leafSDF(p0: vec3f, attr: ptr<function, vec4f>) -> vec2f {
    let p = p0;
    let s = projectGrassS(p);
    let c = grassCenter(s);
    let T = grassTangent(s);
    let refX = vec3f(1.0, 0.0, 0.0);
    let N = normalize(cross(T, refX));
    let B = normalize(cross(N, T));

    let twist = 0.28 * sin(s * PI * 0.9) - 0.18 * s;
    let ct = cos(twist);
    let st = sin(twist);
    let Bw = B * ct + N * st;
    let Nw = -B * st + N * ct;

    let rel = p - c;
    let uu = dot(rel, Bw);
    let v = dot(rel, Nw);
    let wAlong = dot(rel, T);

    var halfW = 0.135 * mix(0.23, 1.0, smoothstep(0.0, 0.20, s)) * pow(clamp(1.0 - max(s - 0.12, 0.0) / 0.88, 0.0, 1.0), 0.72);
    halfW = max(halfW, 0.004);
    let qx = clamp(abs(uu) / halfW, 0.0, 1.0);

    let splitOn = smoothstep(0.74, 0.82, s);
    let splitGap = halfW * 0.36 * pow(clamp((s - 0.74) / 0.26, 0.0, 1.0), 1.35);
    let splitCenter = 0.012 * halfW;
    let splitCurl = splitOn * 0.012 * clamp((s - 0.74) / 0.26, 0.0, 1.0) * sign(uu - splitCenter);

    let foldDepth = min(mix(0.058, 0.018, s), 0.55 * halfW);
    let vFold = foldDepth * sqrt(qx * qx + 0.015) - 0.012 * foldDepth + splitCurl;

    let midW = mix(0.011, 0.0025, s);
    let midM = exp(-(uu * uu) / (midW * midW));
    let parPhase = qx * 16.0 * PI;
    let parRib = pow(0.5 + 0.5 * cos(parPhase), 2.0) * smoothstep(0.06, 0.14, qx) * smoothstep(-0.98, -0.86, -qx);
    let veinMask = clamp(max(midM, parRib * 0.58), 0.0, 1.0);
    let vH = midM * mix(0.0085, 0.002, s) + parRib * 0.0018 * (1.0 - 0.4 * s);

    let dEdge = abs(uu) - halfW;
    let dSplit = splitGap - abs(uu - splitCenter);
    let dPlanU = select(dEdge, smax(dEdge, dSplit, 0.004), splitOn > 0.01);
    var dPlan = max(dPlanU, abs(wAlong) - 0.015);
    if (dPlanU > 0.0 && abs(wAlong) > 0.015) { dPlan = length(vec2f(dPlanU, abs(wAlong) - 0.015)); }

    let halfT = mix(0.0068, 0.0026, s) + vH * 0.45;
    let dv = v - vFold;
    let ridge = select(midM * mix(0.011, 0.0025, s), parRib * 0.0015, dv >= 0.0);
    let dSlab = abs(dv) - (halfT + ridge);

    let box2 = vec2f(dPlan, dSlab);
    let dBlade = (min(max(box2.x, box2.y), 0.0) + length(max(box2, vec2f(0.0))) - 0.0014) * mix(0.74, 0.38, splitOn);

    let c0 = grassCenter(0.0);
    let yc = clamp(p.y, c0.y - 0.22, c0.y + 0.04);
    let dSheath = length(p - vec3f(c0.x, yc, c0.z - 0.01)) - mix(0.042, 0.036, (yc - (c0.y - 0.22)) / 0.26);

    let d = smin(dBlade, dSheath, 0.018);
    let part = select(0.0, 1.0, dSheath < dBlade);

    *attr = vec4f(veinMask, sign(dv + 1e-6), halfT * 2.0, s);
    return vec2f(d, part);
}

fn leafNormal(p: vec3f, eps: f32) -> vec3f {
    var a = vec4f(0.0);
    let e = vec2f(eps, -eps);
    return normalize(
        e.xyy * leafSDF(p + e.xyy, &a).x +
        e.yyx * leafSDF(p + e.yyx, &a).x +
        e.yxy * leafSDF(p + e.yxy, &a).x +
        e.xxx * leafSDF(p + e.xxx, &a).x
    );
}

fn softShadow(ro: vec3f, rd: vec3f, mint: f32, maxt: f32) -> f32 {
    var res = 1.0;
    var t = mint;
    var a = vec4f(0.0);
    for (var i: i32 = 0; i < 18; i = i + 1) {
        let h = leafSDF(ro + rd * t, &a).x;
        if (h < 0.0005) { return 0.0; }
        res = min(res, 10.0 * h / t);
        t = t + clamp(h, 0.007, 0.07);
        if (t > maxt) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn aces(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

struct Lighting {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    backDir: vec3f,
    backCol: vec3f,
    bgTop: vec3f,
    bgBot: vec3f,
};

fn getLighting() -> Lighting {
    var l: Lighting;
    l.bgTop = vec3f(0.10, 0.125, 0.11);
    l.bgBot = vec3f(0.038, 0.048, 0.042);
    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 1; }
    if (preset == 1) {
        l.keyDir = normalize(vec3f(-0.20, -0.35, -0.91));
        l.keyCol = vec3f(3.6, 3.35, 2.65);
        l.fillDir = normalize(vec3f(0.4, 0.8, 0.45));
        l.fillCol = vec3f(0.45, 0.52, 0.58);
        l.backDir = l.keyDir;
        l.backCol = l.keyCol * 1.25;
    } else if (preset == 2) {
        l.keyDir = normalize(vec3f(0.92, 0.24, 0.30));
        l.keyCol = vec3f(2.9, 2.75, 2.4);
        l.fillDir = normalize(vec3f(-0.6, 0.55, -0.55));
        l.fillCol = vec3f(0.32, 0.38, 0.44);
        l.backDir = normalize(vec3f(-0.7, -0.25, -0.65));
        l.backCol = vec3f(0.7, 0.65, 0.5);
    } else {
        l.keyDir = normalize(vec3f(0.56, 0.74, 0.37));
        l.keyCol = vec3f(2.6, 2.48, 2.2);
        l.fillDir = normalize(vec3f(-0.72, 0.45, 0.52));
        l.fillCol = vec3f(0.48, 0.56, 0.60);
        l.backDir = normalize(vec3f(-0.25, -0.35, -0.90));
        l.backCol = vec3f(1.65, 1.55, 1.18);
    }
    return l;
}

fn shadeLeaf(ro: vec3f, rd: vec3f, t: f32, part: f32, attr: vec4f, pxScale: f32) -> vec3f {
    let p = ro + rd * t;
    let eps = clamp(t * pxScale * 0.72, 0.00045, 0.0025);
    let N = leafNormal(p, eps);
    let V = -rd;
    let side = attr.y;
    let Nf = faceForward(N, rd, N);

    let veinMask = attr.x;
    let thick = attr.z;
    let sAlong = attr.w;

    let detailFade = clamp(1.0 - pxScale * t * 180.0, 0.0, 1.0);
    let dampVein = mix(0.35, 1.0, detailFade) * veinMask;

    let L = getLighting();

    let topCol = mix(vec3f(0.12, 0.28, 0.065), vec3f(0.19, 0.35, 0.08), smoothstep(0.6, 1.0, sAlong));
    let botCol = mix(vec3f(0.17, 0.32, 0.10), vec3f(0.22, 0.37, 0.11), smoothstep(0.6, 1.0, sAlong));
    let veinCol = vec3f(0.30, 0.44, 0.13);
    let sheathCol = vec3f(0.32, 0.38, 0.16);

    var albedo = mix(botCol, topCol, step(0.0, side));
    albedo = mix(albedo, veinCol, dampVein * 0.48);
    if (part > 0.5) { albedo = sheathCol; }

    var rough = select(mix(0.54, 0.64, dampVein), mix(0.28, 0.42, dampVein), side > 0.0);
    if (part > 0.5) { rough = 0.58; }
    let F0 = select(0.024, 0.042, side > 0.0);

    let sh = softShadow(p + Nf * 0.004, L.keyDir, 0.008, 1.2);

    let NoL = max(dot(Nf, L.keyDir), 0.0);
    let NoV = max(dot(Nf, V), 1e-4);
    let H = normalize(L.keyDir + V);
    let NoH = max(dot(Nf, H), 0.0);
    let VoH = max(dot(V, H), 0.0);
    let a2 = rough * rough * rough * rough;
    let denom = NoH * NoH * (a2 - 1.0) + 1.0;
    let D = a2 / (PI * denom * denom + 1e-5);
    let F = F0 + (1.0 - F0) * pow(1.0 - VoH, 5.0);
    var kG = rough + 1.0;
    kG = kG * kG * 0.125;
    let G = (NoV / (NoV * (1.0 - kG) + kG)) * (NoL / (NoL * (1.0 - kG) + kG));
    let spec = vec3f(D * F * G / (4.0 * NoV * NoL + 1e-4)) * NoL * L.keyCol * sh;
    let diff = (albedo / PI) * (1.0 - F) * NoL * L.keyCol * sh;
    let fill = (albedo / PI) * max(dot(Nf, L.fillDir), 0.0) * L.fillCol;

    let sigma = vec3f(15.0, 6.5, 42.0) * select(1.0, 6.0, part > 0.5);
    let pathLen = thick / max(abs(dot(Nf, L.backDir)), 0.35);
    let trans = exp(-sigma * pathLen);
    let backWrap = max(dot(-Nf, L.backDir), 0.0) * 0.80 + 0.22 * pow(max(dot(V, -L.backDir), 0.0), 3.0);
    let keyBackWrap = max(dot(-Nf, L.keyDir), 0.0) * 0.45;
    var sss = albedo * trans * (L.backCol * backWrap * 0.88 + L.keyCol * keyBackWrap * 0.38);
    sss = sss * mix(1.0, 0.55, dampVein);

    let amb = albedo * mix(vec3f(0.05, 0.07, 0.05), vec3f(0.14, 0.16, 0.14), Nf.y * 0.5 + 0.5);
    return amb + diff + spec + fill + sss;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = select(vec2f(960.0, 720.0), u.res, u.res.x > 1.0 && u.res.y > 1.0);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let camPos = vec3f(1.77, 0.20, 1.63);
    let camTar = vec3f(0.02, -0.30, 0.08);
    let fov = 36.0;

    let ww = normalize(camTar - camPos);
    let up = select(vec3f(0.0, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), abs(ww.y) > 0.98);
    let uu = normalize(cross(ww, up));
    let vv = cross(uu, ww);
    let fl = 0.5 / tan(fov * PI / 360.0);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * fl);
    let pxScale = 1.0 / (res.y * fl);

    let L = getLighting();
    var col = mix(L.bgBot, L.bgTop, smoothstep(-0.45, 0.55, uv.y)) * (1.0 - 0.25 * dot(uv, uv));

    let grassBoxMin = vec3f(-0.34, -1.06, -0.52);
    let grassBoxMax = vec3f(0.36, 0.54, 0.92);
    let box = boxIntersect(camPos, rd, grassBoxMin, grassBoxMax);
    if (box.y > max(box.x, 0.0)) {
        var t = max(box.x, 0.001);
        let tMax = box.y;
        var prevT = t;
        var attr = vec4f(0.0);
        var hit = vec2f(1e5, 0.0);
        var found = false;

        for (var i: i32 = 0; i < 128; i = i + 1) {
            hit = leafSDF(camPos + rd * t, &attr);
            if (hit.x < 0.00045) { found = true; break; }
            prevT = t;
            t = t + max(hit.x, 0.0009);
            if (t > tMax) { break; }
        }
        if (found) {
            if (hit.x < 0.0) {
                var lo = prevT;
                var hi = t;
                for (var j: i32 = 0; j < 5; j = j + 1) {
                    let mid = 0.5 * (lo + hi);
                    var ma = vec4f(0.0);
                    if (leafSDF(camPos + rd * mid, &ma).x < 0.0) { hi = mid; } else { lo = mid; }
                }
                t = 0.5 * (lo + hi);
                hit = leafSDF(camPos + rd * t, &attr);
            }
            col = shadeLeaf(camPos, rd, t, hit.y, attr, pxScale);
        }
    }

    col = pow(aces(col), vec3f(1.0 / 2.2));
    return finish(clamp(col, vec3f(0.0), vec3f(1.0)));
}
