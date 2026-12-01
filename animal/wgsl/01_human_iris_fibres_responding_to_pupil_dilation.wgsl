// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-animal-lib-01-human-iris-fibres-responding-to-pupil-dilation
// Human iris fibres responding to pupil dilation.
// Ported from animal/lib/01_human_iris_fibres_responding_to_pupil_dilation.glsl.
// The GLSL study's uDilation maps to u.open here: 0.0 = contracted pupil,
// 1.0 = dilated. The standard Uniforms block adds the grayscale/macro modes.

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

fn pixel() -> f32 { return 2.0 / min(u.res.x, u.res.y); }
fn screenCoord(frag_coord: vec4f) -> vec2f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (fc - 0.5 * u.res) * pixel();
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}
fn sat(x: f32) -> f32 { return clamp(x, 0.0, 1.0); }

fn hash(p: vec2f) -> f32 {
    var q: vec3f = fract(vec3f(p.xyx) * vec3f(.1031,.1030,.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2f(1.0,0.0)), f.x),
               mix(hash(i + vec2f(0.0,1.0)), hash(i + 1.0), f.x), f.y);
}
fn fbm(p: vec2f) -> f32 {
    return .56 * noise2(p) + .28 * noise2(p * 2.07 + 11.0) + .16 * noise2(p * 4.13 - 5.0);
}
fn turn(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, s, -s, c);
}
fn bump(height: f32) -> vec3f {
    // GLSL dFdy is window-up; WGSL dpdy is framebuffer-down (y was flipped).
    return normalize(vec3f(-dpdx(height) / pixel(), dpdy(height) / pixel(), 1.0));
}

const limbus: f32 = .80;

fn periodicNoise(angle: f32, cells: f32, radius: f32) -> f32 {
    let uu = angle * cells / 6.2831853;
    let id = vec2f(uu - cells * floor(uu / cells), floor(radius));
    let nextID = vec2f(id.x + 1.0 - cells * floor((id.x + 1.0) / cells), id.y);
    var f = vec2f(fract(uu), fract(radius));
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(id), hash(nextID), f.x),
               mix(hash(id + vec2f(0.0,1.0)), hash(nextID + vec2f(0.0,1.0)), f.x), f.y);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let p = screenCoord(frag_coord);
    let dir = normalize(p + vec2f(.00001));
    let r = length(p);
    let a = atan2(dir.y, dir.x);
    let ctrl = sat(u.open);
    let pupil = mix(.216, .532, ctrl);
    let t = sat((r - pupil) / (limbus - pupil));
    let collar = .31 + .15 * (periodicNoise(a, 21.0, .3) - .5) + .052 * sin(8.0 * a);
    // Long bundles divide around irregular radial crypts. Tissue-space t
    // carries both crypts and trabeculae when the pupil margin moves.
    let whorl = .070 * sin(5.0 * a + 2.2 * t) + .064 * (periodicNoise(a, 19.0, 2.8 * t) - .5);
    let streak = a + whorl + .027 * sin(15.0 * a + 6.0 * t) * sin(3.14 * t);
    let bundles = periodicNoise(streak, 157.0, 4.0 * t);
    let fibre = periodicNoise(streak + .012 * sin(a * 19.0 + 7.0 * t), 391.0, 6.4 * t);
    let crypts = periodicNoise(streak, 57.0, 1.5 + 5.8 * t);
    let crypt = smoothstep(.51, .78, crypts) * exp(-24.0 * pow(abs(t - collar - .12), 2.0));
    let ridge = 1.0 - smoothstep(.04, .16, abs(t - collar));
    let cuff = exp(-43.0 * abs(t - collar - .03));
    let furrowAngle = t * 103.0 + 4.3 * periodicNoise(a, 9.0, .6) + 1.9 * sin(4.0 * a);
    let furrow = pow(.5 + .5 * cos(furrowAngle), 9.0) * smoothstep(.64, .88, t)
               * smoothstep(.15, .64, periodicNoise(a, 11.0, 2.0)) * mix(.37, 1.0, ctrl);
    let laceAngle = streak + .023 * sin(17.0 * a + 11.0 * t) + .014 * sin(31.0 * a - 7.0 * t);
    let ridges = periodicNoise(laceAngle, 243.0, 10.0 * t);
    var lace = smoothstep(.48, .84, ridges) * smoothstep(.08, .67, bundles);
    let threadAngle = streak + .050 * crypt * sin(18.0 * a + 1.3);
    let threads = cos(223.0 * threadAngle + 3.1 * bundles + 1.3 * sin(9.0 * t + a));
    let resolved = 1.0 - smoothstep(.6, 2.7, 223.0 * fwidth(threadAngle));
    lace = lace + .42 * resolved * pow(.5 + .5 * threads, 5.0) * (1.0 - crypt);
    let relief = .0033 * lace + .007 * bundles + .0042 * fibre + .014 * cuff - .010 * crypt - .009 * furrow;
    let n = bump(relief);
    let L = normalize(vec3f(-.55, .59, .65));
    let green = mix(vec3f(.18,.265,.235), vec3f(.58,.62,.46), .68 * bundles + .32 * fibre);
    let honey = (1.0 - smoothstep(collar - .13, collar + .17, t)) * (.48 + .40 * periodicNoise(a, 13.0, 1.0));
    var stroma = mix(green, mix(vec3f(.37,.24,.11), vec3f(.76,.51,.235), fibre), honey);
    stroma = stroma * ((.65 + .4 * max(dot(n, L), 0.0)) * (1.0 - .53 * crypt - .29 * furrow));
    stroma = stroma + vec3f(.105,.105,.071) * lace;
    stroma = stroma + vec3f(.13,.107,.062) * (cuff + .18 * ridge) * (.33 + .60 * bundles);
    stroma = stroma * (1.0 - .66 * smoothstep(.86, 1.0, t));
    stroma = mix(vec3f(.115,.080,.052), stroma, smoothstep(.009, .045, t + .01 * (bundles - .5)));
    // Damp sclera and a soft peripheral shadow from the corneoscleral border.
    let sclera0 = mix(vec3f(.70,.63,.57), vec3f(.91,.87,.78), .6 + .22 * fbm(p * 8.0));
    let vessel = abs(sin(14.0 * a + 1.9 * sin(5.0 * r + 7.0 * a) + 1.1 * sin(13.0 * r + 3.0 * a)));
    var sclera = mix(sclera0, vec3f(.65,.34,.31), .22 * exp(-23.0 * vessel) * smoothstep(.83, 1.29, r));
    sclera = sclera * (.90 - .15 * exp(-18.0 * abs(r - limbus)) + .04 * p.y);
    var col = mix(stroma, sclera, smoothstep(limbus - .009, limbus + .013, r));
    col = mix(vec3f(.014,.019,.018), col, smoothstep(pupil - pixel(), pupil + pixel(), r));
    // The catchlight stays on the cornea as the pupil moves beneath it.
    let w = turn(-.32) * (p - vec2f(-.252, .278));
    let box = length(max(abs(w) - vec2f(.050,.021), vec2f(0.0))) - .009;
    let reflection = (1.0 - smoothstep(-.002, .009, box)) * (.64 + .16 * w.y / .04);
    col = mix(col, vec3f(.985,.98,.91), sat(reflection));
    col = col + vec3f(.115,.132,.125) * exp(-17.0 * dot(p + vec2f(.22,-.27), p + vec2f(.22,-.27)));
    return finish(col);
}
