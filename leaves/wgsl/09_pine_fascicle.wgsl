// Pine fascicle
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-leaves-lib-09-pine-fascicle
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from leaves/lib/09_pine_fascicle.glsl. Optional studio camera and
// light presets are folded onto the standard Uniforms block.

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

fn evalNeedlePos(id: i32, s: f32) -> vec3f {
    var p0 = vec3f(0.0);
    var p1 = vec3f(0.0);
    var p2 = vec3f(0.0);
    if (id == 0) {
        p0 = vec3f(0.000, -0.78, 0.010);
        p1 = vec3f(-0.04, -0.02, 0.08);
        p2 = vec3f(-0.14, 0.82, 0.22);
    } else if (id == 1) {
        p0 = vec3f(0.015, -0.78, 0.005);
        p1 = vec3f(0.14, -0.06, 0.06);
        p2 = vec3f(0.42, 0.64, 0.14);
    } else if (id == 2) {
        p0 = vec3f(-0.015, -0.78, 0.004);
        p1 = vec3f(-0.18, -0.05, 0.02);
        p2 = vec3f(-0.48, 0.58, -0.04);
    } else if (id == 3) {
        p0 = vec3f(0.010, -0.78, -0.014);
        p1 = vec3f(0.09, -0.08, -0.14);
        p2 = vec3f(0.28, 0.48, -0.34);
    } else {
        p0 = vec3f(-0.010, -0.78, -0.014);
        p1 = vec3f(-0.11, -0.04, -0.11);
        p2 = vec3f(-0.30, 0.70, -0.26);
    }
    let uu = 1.0 - s;
    var curve = uu * uu * p0 + 2.0 * uu * s * p1 + s * s * p2;
    let cxz = mix(p0.xz, curve.xz, smoothstep(0.15, 0.62, s));
    curve = vec3f(cxz.x, curve.y, cxz.y);
    return curve;
}

fn sdCapsule3D(p: vec3f, a: vec3f, b: vec3f, ra: f32, rb: f32, tSeg: ptr<function, f32>) -> f32 {
    let pa = p - a;
    let ba = b - a;
    *tSeg = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * (*tSeg)) - mix(ra, rb, *tSeg);
}

fn evalFascicle(
    p: vec3f,
    dTotal: ptr<function, f32>,
    part: ptr<function, f32>,
    attr: ptr<function, vec4f>,
) {
    var dNeedles = 1e5;
    var bestS = 0.0;
    var bestRad = 0.018;
    var bestId = 0.0;
    var bestStomata = 0.0;

    for (var id: i32 = 0; id < 5; id = id + 1) {
        let baseR = 0.0175;
        var prev = evalNeedlePos(id, 0.0);
        for (var seg: i32 = 1; seg <= 4; seg = seg + 1) {
            let s0 = f32(seg - 1) * 0.25;
            let s1 = f32(seg) * 0.25;
            let cur = evalNeedlePos(id, s1);
            let r0 = baseR * mix(1.0, 0.14, pow(s0, 1.65));
            var r1 = baseR * mix(1.0, 0.14, pow(s1, 1.65));
            if (seg == 4) { r1 = 0.0022; }
            var ts = 0.0;
            let dSeg = sdCapsule3D(p, prev, cur, r0, r1, &ts);
            if (dSeg < dNeedles) {
                dNeedles = dSeg;
                bestS = mix(s0, s1, ts);
                bestRad = mix(r0, r1, ts);
                bestId = f32(id);
                let posOn = mix(prev, cur, ts);
                let toAxis = normalize(-posOn.xz + vec2f(1e-5));
                let toP = normalize(p.xz - posOn.xz + vec2f(1e-5));
                let innerFace = smoothstep(0.15, 0.65, dot(toAxis, toP));
                let lines = 0.5 + 0.5 * sin(dot(toP, vec2f(-toAxis.y, toAxis.x)) * 28.0);
                bestStomata = innerFace * (0.45 + 0.55 * lines);
            }
            prev = cur;
        }
    }

    let yc = clamp(p.y, -0.82, -0.52);
    let sy = clamp((yc + 0.82) / 0.30, 0.0, 1.0);
    let scales = 0.0035 * fract(sy * 5.5) * smoothstep(0.0, 0.15, sy) * smoothstep(-1.0, -0.85, -sy);
    var sheathR = mix(0.044, 0.031, sy) + scales;
    sheathR = sheathR + 0.004 * smoothstep(0.82, 1.0, sy);
    var dSheath = length(vec2f(length(p.xz) - 0.0, p.y - yc)) - sheathR;
    dSheath = max(dSheath, p.y - (-0.515));

    let yw = clamp(p.y, -0.94, -0.79);
    let dWood = length(p - vec3f(0.0, yw, 0.0)) - mix(0.036, 0.045, (yw + 0.94) / 0.15);

    var d = smin(dNeedles, dSheath, 0.006);
    d = smin(d, dWood, 0.008);

    var pt = bestId;
    if (dSheath < dNeedles && dSheath <= dWood) { pt = 5.0; }
    else if (dWood < dNeedles && dWood < dSheath) { pt = 6.0; }

    *dTotal = d;
    *part = pt;
    *attr = vec4f(bestS, bestStomata, bestRad * 2.0, bestId / 4.0);
}

fn leafNormal(p: vec3f, eps: f32) -> vec3f {
    var d0 = 0.0;
    var d1 = 0.0;
    var d2 = 0.0;
    var d3 = 0.0;
    var pt = 0.0;
    var a = vec4f(0.0);
    let e = vec2f(eps, -eps);
    evalFascicle(p + e.xyy, &d0, &pt, &a);
    evalFascicle(p + e.yyx, &d1, &pt, &a);
    evalFascicle(p + e.yxy, &d2, &pt, &a);
    evalFascicle(p + e.xxx, &d3, &pt, &a);
    return normalize(e.xyy * d0 + e.yyx * d1 + e.yxy * d2 + e.xxx * d3);
}

fn softShadow(ro: vec3f, rd: vec3f, mint: f32, maxt: f32) -> f32 {
    var res = 1.0;
    var t = mint;
    var h = 0.0;
    var pt = 0.0;
    var a = vec4f(0.0);
    for (var i: i32 = 0; i < 18; i = i + 1) {
        evalFascicle(ro + rd * t, &h, &pt, &a);
        if (h < 0.0005) { return 0.0; }
        res = min(res, 12.0 * h / t);
        t = t + clamp(h, 0.006, 0.07);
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
    l.bgTop = vec3f(0.10, 0.115, 0.11);
    l.bgBot = vec3f(0.038, 0.044, 0.042);
    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 1; }
    if (preset == 1) {
        l.keyDir = normalize(vec3f(-0.15, -0.35, -0.92));
        l.keyCol = vec3f(3.6, 3.3, 2.7);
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
        l.keyDir = normalize(vec3f(0.58, 0.68, 0.45));
        l.keyCol = vec3f(2.6, 2.48, 2.24);
        l.fillDir = normalize(vec3f(-0.74, 0.42, 0.52));
        l.fillCol = vec3f(0.50, 0.58, 0.64);
        l.backDir = normalize(vec3f(-0.22, -0.25, -0.94));
        l.backCol = vec3f(1.55, 1.48, 1.18);
    }
    return l;
}

fn shadeLeaf(ro: vec3f, rd: vec3f, t: f32, part: f32, attr: vec4f, pxScale: f32) -> vec3f {
    let p = ro + rd * t;
    let eps = clamp(t * pxScale * 0.70, 0.0004, 0.0022);
    let N = leafNormal(p, eps);
    let V = -rd;
    let Nf = faceForward(N, rd, N);

    let sAlong = attr.x;
    let stomata = attr.y;
    let thick = attr.z;
    let idNorm = attr.w;

    let detailFade = clamp(1.0 - pxScale * t * 180.0, 0.0, 1.0);
    let micro = (vnoise(vec2f(p.x * 60.0, p.y * 85.0)) - 0.5) * detailFade;

    let L = getLighting();

    var albedo = vec3f(0.0);
    var rough = 0.0;
    var F0 = 0.036;
    if (part > 5.5) {
        albedo = vec3f(0.18, 0.12, 0.075) + micro * 0.03;
        rough = 0.82;
        F0 = 0.02;
    } else if (part > 4.5) {
        let band = fract((p.y + 0.82) / 0.30 * 5.5);
        albedo = mix(vec3f(0.32, 0.22, 0.12), vec3f(0.48, 0.36, 0.21), smoothstep(0.1, 0.7, band)) + micro * 0.03;
        rough = 0.72;
        F0 = 0.024;
    } else {
        let baseGreen = mix(vec3f(0.045, 0.155, 0.055), vec3f(0.062, 0.185, 0.068), idNorm);
        let tipCol = vec3f(0.14, 0.24, 0.08);
        let stomCol = vec3f(0.28, 0.38, 0.30);
        albedo = mix(baseGreen, tipCol, smoothstep(0.86, 1.0, sAlong));
        albedo = mix(albedo, stomCol, stomata * 0.42);
        albedo = albedo + micro * 0.015;
        rough = mix(0.26, 0.44, stomata);
    }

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

    var sss = vec3f(0.0);
    if (part < 4.5) {
        let sigma = vec3f(28.0, 12.0, 52.0);
        let trans = exp(-sigma * thick);
        let rim = pow(1.0 - NoV, 2.2) * 0.65 + max(dot(-Nf, L.backDir), 0.0) * 0.45;
        sss = vec3f(0.16, 0.34, 0.09) * trans * L.backCol * rim * 0.55;
    }

    let amb = albedo * mix(vec3f(0.05, 0.065, 0.055), vec3f(0.14, 0.16, 0.15), Nf.y * 0.5 + 0.5);
    return amb + diff + spec + fill + sss;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = select(vec2f(960.0, 720.0), u.res, u.res.x > 1.0 && u.res.y > 1.0);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let camPos = vec3f(0.12, 0.08, 3.14);
    let camTar = vec3f(-0.02, -0.08, 0.0);
    let fov = 38.0;

    let ww = normalize(camTar - camPos);
    let up = select(vec3f(0.0, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), abs(ww.y) > 0.98);
    let uu = normalize(cross(ww, up));
    let vv = cross(uu, ww);
    let fl = 0.5 / tan(fov * PI / 360.0);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * fl);
    let pxScale = 1.0 / (res.y * fl);

    let L = getLighting();
    var col = mix(L.bgBot, L.bgTop, smoothstep(-0.45, 0.55, uv.y)) * (1.0 - 0.25 * dot(uv, uv));

    let box = boxIntersect(camPos, rd, vec3f(-0.56, -0.98, -0.42), vec3f(0.50, 0.90, 0.30));
    if (box.y > max(box.x, 0.0)) {
        var t = max(box.x, 0.001);
        let tMax = box.y;
        var prevT = t;
        var attr = vec4f(0.0);
        var dHit = 1e5;
        var part = 0.0;
        var found = false;

        for (var i: i32 = 0; i < 84; i = i + 1) {
            evalFascicle(camPos + rd * t, &dHit, &part, &attr);
            if (dHit < 0.00045) { found = true; break; }
            prevT = t;
            t = t + max(dHit, 0.002);
            if (t > tMax) { break; }
        }
        if (found) {
            if (dHit < 0.0) {
                var lo = prevT;
                var hi = t;
                for (var j: i32 = 0; j < 5; j = j + 1) {
                    let mid = 0.5 * (lo + hi);
                    var dm = 0.0;
                    var pm = 0.0;
                    var ma = vec4f(0.0);
                    evalFascicle(camPos + rd * mid, &dm, &pm, &ma);
                    if (dm < 0.0) { hi = mid; } else { lo = mid; }
                }
                t = 0.5 * (lo + hi);
                evalFascicle(camPos + rd * t, &dHit, &part, &attr);
            }
            col = shadeLeaf(camPos, rd, t, part, attr, pxScale);
        }
    }

    col = pow(aces(col), vec3f(1.0 / 2.2));
    return finish(clamp(col, vec3f(0.0), vec3f(1.0)));
}
