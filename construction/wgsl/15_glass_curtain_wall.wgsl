// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-construction-lib-15-glass-curtain-wall
// Blue hour | two captured curtain-wall elevations meet at a glazed corner.
// Ported from construction/lib/15_glass_curtain_wall.glsl.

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

fn finishColor(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

const TAU: f32 = 6.28318531;

fn rnd(id: vec2f) -> f32 {
    let p = vec2u(vec2i(floor(id)));
    var v: u32 = (p.x * 1597334677u) ^ (p.y * 3812015801u) ^ 1013904223u;
    v = (v ^ (v >> 16u)) * 2246822519u;
    return f32(v ^ (v >> 13u)) * (1.0 / 4294967296.0);
}
fn noiseAt(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(rnd(i), rnd(i + vec2f(1.0, 0.0)), f.x),
               mix(rnd(i + vec2f(0.0, 1.0)), rnd(i + 1.0), f.x), f.y);
}
fn fb(p: vec2f) -> f32 {
    let m = mat2x2f(1.74, 1.01, -1.01, 1.74);
    return 0.55 * noiseAt(p) + 0.27 * noiseAt(m * p + 11.0) + 0.13 * noiseAt(m * m * p - 7.0)
         + 0.05 * noiseAt(m * m * m * p + 29.0);
}
fn sq(a: f32) -> f32 { return a * a; }
fn grade(col: vec3f, uv: vec2f, fc: vec2f) -> vec3f {
    return clamp(col * (1.0 - 0.12 * smoothstep(0.16, 0.9, length(uv))) + 0.009 * (rnd(fc) - 0.5), vec3f(0.0), vec3f(1.0));
}

fn evening(ray: vec3f) -> vec3f {
    let y = ray.y;
    let sky = mix(vec3f(0.95, 0.66, 0.48), vec3f(0.27, 0.46, 0.61), smoothstep(-0.04, 0.58, y));
    let at = ray.xz / max(0.12, y + 0.34);
    let cloud = fb(at * vec2f(2.0, 5.0) + 31.0);
    return mix(sky, vec3f(0.69, 0.705, 0.72), 0.48 * smoothstep(0.53, 0.76, cloud));
}
fn exterior(r: vec3f) -> vec3f {
    var col = evening(r);
    let bearing = atan2(r.z, r.x);
    for (var k: i32 = 0; k < 2; k = k + 1) {
        let f = f32(k);
        let fcol = bearing * (9.0 + 4.0 * f) + 9.7 * f;
        let id = floor(fcol);
        let h = rnd(vec2f(id, 13.0 + f));
        let roof = -0.13 + 0.39 * h - 0.12 * f;
        if (r.y < roof) {
            let facade = vec2f(fract(fcol) * (6.0 + floor(h * 5.0)), r.y * 81.0);
            let cell = fract(facade);
            let tower = mix(vec3f(0.21, 0.264, 0.31), vec3f(0.38, 0.404, 0.42), 0.36 * f + 0.48 * fract(fcol));
            let window = smoothstep(0.09, 0.21, cell.x) * (1.0 - smoothstep(0.77, 0.91, cell.x))
                       * smoothstep(0.13, 0.25, cell.y) * (1.0 - smoothstep(0.68, 0.84, cell.y));
            let lit = smoothstep(0.76, 0.90, rnd(floor(facade) + vec2f(id, 37.0)));
            col = tower + window * mix(vec3f(-0.07, -0.05, -0.03), vec3f(0.53, 0.36, 0.19), lit);
        }
    }
    return col;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU fragment y is top-down; GLSL gl_FragCoord is bottom-up.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let zoom = select(1.0, 0.4, u.cam_mode == 1);
    let uv = (fc - 0.5 * u.res) / max(1.0, min(u.res.x, u.res.y)) * zoom;
    let ro = vec3f(5.3, 3.75, 7.3);
    let aim = vec3f(-0.50, 6.3, 0.0);
    let forward = normalize(aim - ro);
    let right = normalize(cross(forward, vec3f(0.0, 1.0, 0.0)));
    let up = cross(right, forward);
    let ray = normalize(forward + 0.77 * (uv.x * right + uv.y * up));
    let tz = -ro.z / min(ray.z, -0.001);
    let tx = -ro.x / min(ray.x, -0.001);
    let side = tx > tz;
    let t = select(tz, tx, side);
    let pos = ro + t * ray;
    // Above the parapet the reflected sky gives way to open sky.
    let parapet = 9.30;
    if (pos.y > parapet) { return finishColor(grade(evening(ray), uv, fc)); }
    let p = vec2f(select(pos.x, -pos.z, side), pos.y);
    let panel = vec2f(1.26, 2.10);
    let cell = floor(p / panel);
    let uvp = fract(p / panel);
    let seed = rnd(cell + vec2f(select(0.0, 1.0, side) * 31.0));
    let n = select(vec3f(0.0, 0.0, 1.0), vec3f(1.0, 0.0, 0.0), side);
    let orient = select(vec3f(1.0, 0.0, 0.0), vec3f(0.0, 0.0, -1.0), side);
    let bow = sin(TAU * uvp) * 0.014 + vec2f(0.006 * (seed - 0.5));
    let refl = reflect(ray, normalize(n + orient * bow.x + vec3f(0.0, bow.y, 0.0)));
    let reflection = exterior(refl);
    // Ray continuation behind the exterior pane locates recessed floor and lighting strips.
    let room = pos + ray * (1.0 / max(0.16, -dot(ray, n)));
    let y = fract(room.y / panel.y);
    let roomX = dot(room, orient) / panel.x;
    let warm = step(0.61, rnd(vec2f(floor(roomX * 0.56), cell.y) + 17.0));
    var inside = mix(vec3f(0.106, 0.18, 0.20), vec3f(0.42, 0.273, 0.148), warm);
    inside = inside + vec3f(0.37, 0.26, 0.13) * warm * exp(-sq((y - 0.78) / 0.021))
           * smoothstep(0.06, 0.18, fract(roomX * 0.66)) * (1.0 - smoothstep(0.76, 0.88, fract(roomX * 0.66)));
    let fresnel = 0.35 + 0.48 * pow(1.0 - abs(dot(n, ray)), 2.0);
    var col = mix(inside, reflection * vec3f(0.86, 0.96, 1.0), fresnel + 0.13);
    if (uvp.y < 0.19) { col = mix(vec3f(0.121, 0.191, 0.215), reflection, 0.31); }
    let edge = min(uvp, 1.0 - uvp) * panel;
    let w = max(0.52 * fwidth(p), vec2f(0.0003));
    let seal = 1.0 - smoothstep(vec2f(0.048, 0.055) - w, vec2f(0.048, 0.055) + w, edge);
    col = mix(col, vec3f(0.061, 0.079, 0.085), max(seal.x, seal.y));
    let bar = 1.0 - smoothstep(vec2f(0.033, 0.037) - w, vec2f(0.033, 0.037) + w, edge);
    let signedDist = (fract(p / panel + vec2f(0.5)) - vec2f(0.5)) * panel;
    let lip = 1.0 - smoothstep(vec2f(0.004) - w, vec2f(0.009) + w, abs(signedDist + vec2f(0.020, 0.021)));
    let metal = mix(vec3f(0.21, 0.245, 0.255), vec3f(0.47, 0.47, 0.437), select(1.0, 0.0, side));
    col = mix(col, metal + vec3f(0.29 * lip.y), bar.y);
    col = mix(col, metal + vec3f(0.33 * lip.x), bar.x);
    if (abs(p.x) < 0.045) { col = mix(metal * 0.77, metal + vec3f(0.19), smoothstep(-0.005, 0.035, p.x)); }
    let coping = pos.y - (parapet - 0.16);
    if (coping > 0.0) { col = metal * (0.80 + 0.55 * smoothstep(0.105, 0.145, coping)); }
    return finishColor(grade(col, uv, fc));
}
