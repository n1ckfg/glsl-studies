// Watercolor pigment gathering at a drying edge
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-print-lib-07-watercolor-pigment-gathering-at-a-drying-edge
// Ported from print/lib/07_watercolor_pigment_gathering_at_a_drying_edge.glsl.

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

fn hashCell(p: vec2i) -> f32 {
    var h = u32(p.x) * 2246822519u + u32(p.y) * 3266489917u + 1597334677u;
    h = h ^ (h >> 16u);
    h = h * 2246822519u;
    return f32(h ^ (h >> 13u)) / 4294967295.0;
}

fn noise2(p: vec2f) -> f32 {
    let i = vec2i(floor(p));
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hashCell(i), hashCell(i + vec2i(1, 0)), f.x),
               mix(hashCell(i + vec2i(0, 1)), hashCell(i + vec2i(1)), f.x), f.y);
}

fn cloud(p_in: vec2f) -> f32 {
    var p = p_in;
    var n = 0.0;
    var weight = 0.53;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        n = n + weight * noise2(p);
        p = mat2x2f(1.67, 1.21, -1.21, 1.67) * p + vec2f(5.1, 7.6);
        weight = weight * 0.48;
    }
    return n;
}

fn inside(d: f32) -> f32 {
    let w = max(0.0001, 0.65 * fwidth(d));
    return 1.0 - smoothstep(-w, w, d);
}

fn rotate(a: f32) -> mat2x2f {
    return mat2x2f(cos(a), sin(a), -sin(a), cos(a));
}

fn coord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (fc - 0.5 * u.res) / min(u.res.x, u.res.y);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn pulpHeight(p: vec2f) -> f32 {
    let warp = vec2f(noise2(p * 45.0), noise2(p * 43.0 + 4.0)) * 0.007;
    let q = rotate(0.51) * (p + warp);
    let pits = noise2(q * vec2f(148.0, 213.0));
    let hills = cloud((p + warp) * 63.0);
    return 0.49 * hills + 0.31 * pits + 0.20 * noise2(q * vec2f(326.0, 558.0));
}

fn strands(p: vec2f) -> f32 {
    let q = p * 112.0;
    let cell = vec2i(floor(q));
    var fiber = 0.0;
    for (var y: i32 = -1; y <= 1; y = y + 1) {
        for (var x: i32 = -1; x <= 1; x = x + 1) {
            let id = cell + vec2i(x, y);
            let v = q - vec2f(id) - vec2f(hashCell(id), hashCell(id + vec2i(19)));
            let angle = 6.28 * hashCell(id + vec2i(53));
            var local = rotate(angle) * v;
            local = vec2f(local.x, local.y + 0.16 * local.x * local.x);
            let d = length(vec2f(max(abs(local.x) - 0.46, 0.0), local.y));
            fiber = max(fiber, (1.0 - smoothstep(0.018, 0.083, d))
                      * (0.2 + 0.8 * hashCell(id + vec2i(73))));
        }
    }
    return fiber;
}

fn stock(p: vec2f, base: vec3f, roughness: f32) -> vec3f {
    let h = pulpHeight(p);
    let f = strands(p);
    let relief = h + 0.048 * f;
    let slope = vec2f(dpdx(relief), -dpdy(relief)) * min(u.res.x, u.res.y) * 0.0031;
    let n = normalize(vec3f(-slope * roughness, 1.0));
    let light = dot(n, normalize(vec3f(-0.72, 0.55, 0.83)));
    return base * (0.64 + 0.50 * light) + 0.075 * (h - 0.46) + 0.021 * f;
}

fn deckle(p: vec2f) -> f32 {
    return 0.012 * (cloud(p * 27.0) - 0.5) + 0.003 * (noise2(p * 246.0) - 0.5);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let w = coord(frag_coord);
    let p = rotate(0.20) * (w - vec2f(-0.09, 0.03));
    let s = p * vec2f(1.0, 1.22);
    let tooth = pulpHeight(w);
    let f = strands(w);
    let flow = cloud(s * 5.0 + vec2f(0.7, 5.8));
    let ridge = s.y + 0.19 + 0.062 * sin(7.0 * s.x) + 0.064 * sin(2.2 + s.x * 15.0)
              + 0.056 * (cloud(s * 19.0) - 0.48);
    let edge = ridge + 0.007 * (tooth - 0.5) - 0.0025 * f;
    let shoulder = s.x - 0.83 + 0.071 * (cloud(s * 13.0) - 0.5);
    let wet = inside(max(-edge, shoulder));
    let bead = exp(-abs(edge - 0.004) / (0.004 + 0.013 * flow)) * (1.05 + 1.15 * flow);
    let terrace = exp(-abs(edge - 0.043 - 0.025 * (cloud(s * 16.0) - 0.5)) / 0.009)
                * smoothstep(0.32, 0.66, flow);
    let packed = (1.0 - smoothstep(0.28, 0.56, tooth))
               * (0.26 + 0.99 * smoothstep(0.36, 0.67, flow));
    let diffusion = 0.10 + 0.65 * flow + 0.57 * smoothstep(-0.04, 0.44, s.y);
    var c = stock(w, vec3f(0.947, 0.92, 0.847), 1.27);
    let pigment = vec3f(2.18, 0.79, 0.43) * (0.46 * diffusion + bead + 0.40 * terrace)
                + vec3f(1.28, 0.95, 0.60) * packed;
    c = c * exp(-wet * pigment);
    let old = edge + 0.081 + 0.052 * (cloud(s * 7.0 + 9.0) - 0.52);
    c = c * exp(-vec3f(0.36, 0.26, 0.15)
        * (inside(-old) * (0.10 + 0.11 * flow)
        + (0.11 + 0.47 * smoothstep(0.29, 0.63, flow + 0.24 * (0.5 - tooth))) * exp(-abs(old) * 250.0)));
    let page = w.x + 0.608 + 0.071 * w.y + deckle(w);
    let table = vec3f(0.157, 0.168, 0.157) * (0.66 + 0.28 * smoothstep(-0.02, -0.003, -page));
    c = mix(table, c, inside(-page));
    return finish(c);
}
