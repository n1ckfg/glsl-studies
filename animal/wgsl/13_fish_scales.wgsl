// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-13-fish-scales
// Fish scales.
// Ported from animal/lib/13_fish_scales.glsl. uTime sweeps the nacre view.
// The standard Uniforms block adds grayscale/macro modes.
// randCell uses the two multiply/xorshift rounds of Austin Appleby's public-domain
// fmix32 from MurmurHash3: https://github.com/aappleby/smhasher/blob/master/src/MurmurHash3.cpp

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

const TAU: f32 = 6.28318530718;

fn sat(x: f32) -> f32 { return clamp(x, 0.0, 1.0); }
fn rot(a: f32) -> mat2x2f { return mat2x2f(cos(a), sin(a), -sin(a), cos(a)); }
fn randCell(id: vec2f) -> f32 {
    let k = vec2u(vec2i(floor(id)));
    var b: u32 = (k.x * 1664525u + 1013904223u) ^ (k.y * 747796405u);
    b = (b ^ (b >> 16u)) * 2246822519u;
    b = (b ^ (b >> 13u)) * 3266489917u;
    return f32(b >> 8u) * (1.0 / 16777216.0);
}
fn field(p: vec2f) -> f32 {
    let k = floor(p);
    var s = fract(p);
    s = s * s * (3.0 - 2.0 * s);
    return mix(mix(randCell(k), randCell(k + vec2f(1.0,0.0)), s.x),
               mix(randCell(k + vec2f(0.0,1.0)), randCell(k + 1.0), s.x), s.y);
}
fn stone(p_in: vec2f) -> f32 {
    let octave = mat2x2f(1.82, 1.07, -1.07, 1.82);
    var p = p_in;
    var v = .55 * field(p);
    p = octave * p + 8.3;
    v = v + .26 * field(p);
    p = octave * p + 5.7;
    v = v + .13 * field(p);
    return v + .06 * field(octave * p);
}
fn pixel() -> f32 { return 2.0 / min(u.res.x, u.res.y); }
fn inside(d: f32, w: f32) -> f32 { return 1.0 - smoothstep(-w, w, d); }
fn screenCoord(frag_coord: vec4f) -> vec2f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / min(u.res.x, u.res.y);
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

// A patch of the flank between the dorsal pigmentation and the silver belly.
// The cylindrical section foreshortens the rows at the upper silhouette.
fn study(p: vec2f) -> vec3f {
    let body = rot(-.135) * p * .94 - vec2f(.36, .005);
    let mid = .044 - .023 * body.x * body.x;
    let radius = .804 + .147 * body.x - .10 * body.x * body.x;
    let v = (body.y - mid) / radius;
    let curve = asin(clamp(v, -.996, .996));
    let z = sqrt(max(.006, 1.0 - v * v));
    let background = mix(vec3f(.096,.176,.173), vec3f(.33,.41,.347), .69 * stone(p * 2.0) + .18 * (1.0 - p.y));
    if (abs(v) > 1.0) { return background; }
    var q = vec2f(body.x + .06 * curve * curve, curve);
    q = vec2f(q.y * 5.25, q.x * 5.2 + .23 * cos(q.y * 2.4));
    let view = sin(.83 * u.time);
    let freckle = stone(p * 109.0);
    let pigment = stone(body * vec2f(3.8, 12.0));
    var skin = mix(vec3f(.68,.71,.65), vec3f(.12,.234,.198), smoothstep(-.55, .88, v));
    skin = mix(skin, vec3f(.102,.151,.142), .48 * exp(-pow(abs((curve - .12 - .044 * sin(body.x * 3.0)) * 8.0), 2.0)) * (.48 + .72 * pigment));
    var surf = skin * .64;
    for (var j: i32 = -1; j <= 2; j = j + 1) {
        let row = floor(q.y / .62) + f32(j);
        let phase = .5 * (row - 2.0 * floor(row / 2.0));
        let col = floor(q.x - phase + .5);
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let id = vec2f(col + f32(i), row);
            let k = randCell(id + 6.0);
            let s = q - vec2f(id.x + phase, row * .62) - .085 * vec2f(k - .5, randCell(id + 24.0) - .5);
            let e = s / vec2f(.63 + .059 * k, .76 + .068 * k);
            let r = length(e);
            if (r > 1.03) { continue; }
            let ring = cos(95.0 * length(e + vec2f(.01, -.19)) + 1.7 * field(s * 4.0 + id));
            let spoke = pow(.5 + .5 * cos(atan2(e.x, e.y + .002) * 49.0 + 4.0 * k), 9.0);
            let mantle = smoothstep(.65, .985, r);
            let n = normalize(vec3f(.14 * e.y + .03 * sin(curve * 7.0), v + .13 * e.x, z + .07 * (1.0 - r)));
            let h = normalize(vec3f(-.28 + .42 * view, .08, .90));
            let pearl = pow(max(0.0, dot(n, h)), 23.0);
            let flash = exp(-pow(abs(curve + .22 + .17 * view + .14 * e.y + .19 * e.x + .06 * k) * 4.5, 2.0));
            let streak = exp(-pow(abs((dot(n, normalize(vec3f(-.27, .51, .85))) - .957) * 32.0), 2.0));
            let nacre = mix(vec3f(.41,.82,.86), vec3f(.98,.71,.39), .5 + .5 * cos(4.1 * curve + .82 * e.x + .48 * k + view));
            var bed = skin * (.63 + .33 * z + .11 * k + .11 * freckle);
            bed = bed * (1.0 - .4 * smoothstep(.54, .83, field(18.0 * e + id)) * smoothstep(-.32, .61, v));
            var plate = bed + nacre * (pearl * (.19 + .39 * k) + .24 * flash + .10 * streak);
            let pore = length((s - vec2f(.065, -.29)) * vec2f(1.8, 1.0));
            if (id.x == 0.0) { plate = plate * (1.0 - .51 * exp(-pore * pore * 193.0)); }
            plate = plate + .022 * ring - .021 * spoke + .026 * (freckle - .5);
            // A hyaline lamina transmits the underlying neighbour at the free rim.
            let film = mix(surf, plate, .27) + .075 * nacre * (.44 + .56 * pearl);
            plate = mix(plate, film, mantle * .91);
            plate = plate + nacre * .19 * exp(-pow(abs((r - .958) * 60.0), 2.0)) * max(0.0, -.75 * e.y - .42 * e.x);
            plate = plate * (1.0 - .26 * exp(-pow(abs((r - .991) * 65.0), 2.0)));
            surf = mix(surf, plate, inside(r - 1.0, .010));
        }
    }
    // Smooth opercular bone overlaps the foremost scale row. The raised
    // cheek shares the light that travels across the flank.
    let gill = body.x - (.635 + .28 * v * v - .045 * v + .021 * sin(v * 5.0));
    let cheek = smoothstep(-.006, .012, gill);
    let cheekArc = length((body - vec2f(1.15, .02)) / vec2f(.58, .78));
    let ridge = exp(-pow(abs(gill - .015) * 81.0, 2.0)) - .66 * exp(-pow(abs(gill + .009) * 83.0, 2.0));
    var finPlate = mix(vec3f(.59,.626,.536), vec3f(.215,.333,.271), smoothstep(-.62, .77, v));
    finPlate = finPlate + vec3f(.28,.29,.224) * exp(-pow(abs(cheekArc - .76 + .087 * view) * 3.7, 2.0));
    finPlate = finPlate + .19 * ridge + .065 * (stone(body * 65.0) - .5);
    surf = mix(surf, finPlate, cheek);
    // A folded pectoral fin lies forward of the lateral line. Its narrow
    // membrane reveals the scales and casts a displaced shadow on the flank.
    let fin = rot(-.28) * (body - vec2f(.79, -.22));
    let t = -fin.x / .86;
    let span = .29 * pow(clamp(t, 0.0, 1.0), .84) + .025;
    let arch = .075 * sin(clamp(t, 0.0, 1.0) * 3.14);
    let fan = (fin.y - arch) / span;
    let end = 1.0 - .27 * fan * fan + .035 * fan;
    let silhouette = max(max(-t, t - end + .019 * cos(31.0 * fan) * smoothstep(.62, .98, t)), abs(fan) - 1.0);
    let shadowD = max(max(-t, t - end), abs((fin.y - arch + .042) / span) - 1.0);
    surf = surf * (1.0 - .27 * exp(-max(0.0, shadowD) * 12.0) * smoothstep(0.0, .19, t));
    let ribs = (fan * .5 + .5) * 14.0 + .29 * t * t;
    let rib = exp(-pow(abs(fract(ribs) - .50) * 9.0, 2.0));
    let splitRib = exp(-pow(abs(fract(2.0 * ribs + .17) - .5) * 10.0, 2.0)) * smoothstep(.44, .92, t);
    var membrane = mix(surf, vec3f(.32,.29,.208), .27 + .23 * (1.0 - clamp(t, 0.0, 1.0)));
    membrane = membrane + vec3f(.176,.148,.098) * (rib + .39 * splitRib) * (.78 + .22 * cos(t * 112.0));
    surf = mix(surf, membrane, inside(silhouette, pixel() / .22));
    return mix(background, surf, inside(abs(v) - 1.0, pixel()));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = screenCoord(frag_coord);
    // Two diagonally staggered samples soften subpixel grain and crystal boundaries.
    let offset = vec2f(0.28, -0.19) * pixel();
    let rgb = (study(p - offset) + study(p + offset)) * 0.5;
    return finish(clamp(rgb, vec3f(0.0), vec3f(1.0)));
}
