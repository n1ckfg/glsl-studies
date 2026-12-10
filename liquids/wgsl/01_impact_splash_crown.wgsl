// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-01-impact-splash-crown
// Three-dimensional impact crown. A thin sheet rises, sheds beads, folds and settles.
// Ported from liquids/lib/01_impact_splash_crown.glsl.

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

fn sceneCoord(frag_coord: vec4f) -> vec2f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var p = (2.0 * fc - u.res) / max(1.0, min(u.res.x, u.res.y));
    if (u.cam_mode == 1) { p = p * 0.4; }
    return p;
}

fn hash(v: vec2f) -> f32 {
    var p: vec3f = fract(v.xyx*vec3f(.1031,.1030,.0973));
    p = p + vec3f(dot(p, p.yzx + 33.33));
    return fract((p.x + p.y)*p.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f*f*(3.0 - 2.0*f);
    return mix(mix(hash(i), hash(i + vec2f(1.0,0.0)), f.x),
               mix(hash(i + vec2f(0.0,1.0)), hash(i + 1.0), f.x), f.y);
}
fn fbm(p_in: vec2f) -> f32 {
    let octave = mat2x2f(1.73,1.12,-1.12,1.73);
    var p = p_in;
    var value = 0.0;
    var weight = .53;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        value = value + weight*noise2(p);
        p = octave*p + vec2f(9.4,17.1);
        weight = weight*.50;
    }
    return value;
}
fn sq(v: f32) -> f32 { return v*v; }
fn gauss(v: f32) -> f32 { return exp(-v*v); }
fn pixel() -> f32 { return 2.0/min(u.res.x,u.res.y); }
fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let d = dot(n, i);
    let k = 1.0 - eta*eta*(1.0 - d*d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta*i - (eta*d + sqrt(k))*n;
}

fn studio(r: vec3f) -> vec3f {
    // Softboxes, a dark flag and a warm bounce card seen in specular reflection.
    var c = mix(vec3f(.067,.083,.096), vec3f(.44,.57,.67), smoothstep(-.5,.85,r.y));
    let left = dot(r, normalize(vec3f(-.64,.72,.23)));
    let back = dot(r, normalize(vec3f(.41,.43,-.80)));
    c = c + vec3f(.94,1.02,1.06)*smoothstep(.82,.90,left);
    c = c + vec3f(1.01,.79,.51)*smoothstep(.92,.975,back);
    c = c*(1.0 - .66*smoothstep(.89,.97,dot(r, normalize(vec3f(.89,.24,.30)))));
    return c;
}
fn cameraRay(uv: vec2f, eye: vec3f, tgt: vec3f, scale: f32) -> vec3f {
    let f = normalize(tgt - eye);
    let right = normalize(cross(f, vec3f(0.0,1.0,0.0)));
    return normalize(f + scale*(right*uv.x + cross(right,f)*uv.y));
}

struct Event { age: f32, lift: f32, radius: f32, height: f32 };
fn impact() -> Event {
    let t = fract(.305 + max(u.time,0.0)*.112);
    let lift = smoothstep(.025,.23,t)*(1.0 - smoothstep(.48,.91,t));
    return Event(t, lift, .24 + .48*sqrt(t), .020 + .46*lift);
}
fn crest(a: f32, e: Event) -> f32 {
    let phase = 11.0*a + .83*sin(3.0*a + .6) + .32*sin(5.0*a - .7);
    let fingers = pow(.5 + .5*cos(phase), 2.35);
    let uneven = .54 + .27*sin(4.0*a + 1.7) + .17*cos(2.0*a + .4);
    return e.height*(.71 + .12*sin(3.0*a) + (.38 + .57*uneven)*fingers);
}
fn sheetRadius(y: f32, a: f32, e: Event) -> f32 {
    let t = clamp(y/max(e.height,.015), 0.0, 1.65);
    return e.radius + .115*t*t + .030*exp(-t*11.0) + .018*t*cos(11.0*a + .83*sin(3.0*a + .6));
}
fn rimPoint(a: f32, e: Event) -> vec3f {
    let y = crest(a,e);
    let r = sheetRadius(y,a,e);
    return vec3f(r*cos(a), y, r*sin(a));
}
fn sheetField(p: vec3f, e: Event) -> f32 {
    return length(p.xz) - sheetRadius(p.y, atan2(p.z,p.x), e);
}
fn sheetNormal(p: vec3f, e: Event) -> vec3f {
    let a = atan2(p.z,p.x);
    let cap = crest(a,e);
    let r = max(.01, length(p.xz));
    let radial = p.xz/r;
    let tangent = vec2f(-radial.y, radial.x);
    let dy = (sheetRadius(p.y + .001, a, e) - sheetRadius(p.y - .001, a, e))/.002;
    let da = (sheetRadius(p.y, a + .001, e) - sheetRadius(p.y, a - .001, e))/.002;
    let side = radial - tangent*da/r;
    let normal = normalize(vec3f(side.x, -dy, side.y));
    // Roll the sheet normal over its thickened upper edge.
    let lip = exp(-abs(cap - p.y)*108.0);
    let capSlope = (crest(a + .002, e) - crest(a - .002, e))/.004;
    let upper = normalize(vec3f(-tangent.x*capSlope/r, 1.0, -tangent.y*capSlope/r));
    return normalize(normal + .97*lip*upper);
}
fn poolHeight(r: f32, e: Event) -> f32 {
    let x = r - e.radius;
    let ring = .010*sin(32.0*x - 19.0*e.age)*exp(-sq((x - .24)/.44));
    let cavity = -.10*exp(-sq(r/max(.1, e.radius*.82)))*e.lift;
    return ring + cavity + .045*gauss(x/.082)*e.lift;
}
fn pool(eye: vec3f, ray: vec3f, e: Event) -> vec3f {
    if (ray.y > -.012) { return studio(ray)*.68; }
    // Evaluate the ripple normal at the mean water plane. This remains stable
    // for grazing rays seen through the slender wall.
    let t = max(0.0, -eye.y/ray.y);
    let p = eye + t*ray;
    let r = max(.001, length(p.xz));
    let slope = (poolHeight(r + .002, e) - poolHeight(r - .002, e))/.004;
    let g = slope*p.xz/r;
    let n = normalize(vec3f(-g.x, 1.0, -g.y));
    let rr = refract_(ray, n, .7502);
    let bed = p.xz + rr.xz*(.32/max(.1, -rr.y));
    let sand = fbm(bed*5.0);
    var col = mix(vec3f(.093,.230,.267), vec3f(.28,.402,.37), sand);
    let f = .066 + .90*pow(1.0 - clamp(dot(-ray,n),0.0,1.0), 4.0);
    col = mix(col, studio(reflect(ray,n)), f);
    col = col + vec3f(.07,.115,.111)*clamp(slope,0.0,.65)*exp(-.75*r);
    return col;
}
fn sphereHit(eye: vec3f, ray: vec3f, center: vec3f, radius: f32) -> f32 {
    let q = eye - center;
    let b = dot(q,ray);
    let h = b*b - dot(q,q) + radius*radius;
    return select(100.0, -b - sqrt(h), h > 0.0);
}
fn sampleCrown(uv: vec2f, e: Event) -> vec3f {
    let eye = vec3f(1.64,1.52,3.34);
    let ray = cameraRay(uv, eye, vec3f(0.0,.22,0.0), .255);
    let background = pool(eye, ray, e);
    let groundT = (-.10 - eye.y)/min(ray.y, -.01);
    let start = max(0.0, length(eye) - 1.38);
    let end = min(groundT, length(eye) + 1.25);
    var t = start;
    var previous = sheetField(eye + t*ray, e);
    var n = vec3f(0.0,1.0,0.0);
    var hit = false;
    // Bracket the two sides of the open sheet directly. Even a subpixel lip
    // cannot be skipped because intersections are tested against the midsurface.
    for (var j: i32 = 1; j <= 64; j = j + 1) {
        let next = mix(start, end, f32(j)/64.0);
        let current = sheetField(eye + next*ray, e);
        if (previous*current <= 0.0) {
            var lo = t;
            var hi = next;
            for (var i: i32 = 0; i < 10; i = i + 1) {
                let mid = .5*(lo + hi);
                if (sheetField(eye + mid*ray, e)*previous > 0.0) { lo = mid; } else { hi = mid; }
            }
            let root = .5*(lo + hi);
            let p = eye + root*ray;
            if (p.y >= -.005 && p.y <= crest(atan2(p.z,p.x), e)) {
                t = root;
                n = sheetNormal(p,e);
                hit = true;
                break;
            }
        }
        t = next;
        previous = current;
    }
    var nearest = select(100.0, t, hit);
    // Resolve the rolled rim as short connected round segments. Their
    // projections remain finite where the transparent sheet turns edge-on.
    var onRim = false;
    var a0 = rimPoint(0.0, e);
    for (var j: i32 = 1; j <= 208; j = j + 1) {
        let b = rimPoint(6.2831853*f32(j)/208.0, e);
        var axis = b - a0;
        let len = length(axis);
        axis = axis/max(.00001, len);
        let w = eye - a0;
        let v = ray - axis*dot(ray,axis);
        let offset = w - axis*dot(w,axis);
        let alongRay = dot(v,offset);
        let v2 = max(.000001, dot(v,v));
        let rimY = .5*(a0.y + b.y);
        let radius = .0055 + .0075*smoothstep(.43,.78,rimY);
        let h = alongRay*alongRay - v2*(dot(offset,offset) - radius*radius);
        if (h >= 0.0) {
            var td = (-alongRay - sqrt(h))/v2;
            let along = dot(w + td*ray, axis);
            let center = a0 + clamp(along,0.0,len)*axis;
            if (along < 0.0 || along > len) { td = sphereHit(eye, ray, center, radius); }
            if (td < nearest && td > 0.0) {
                nearest = td;
                n = normalize(eye + td*ray - center);
                hit = true;
                onRim = true;
            }
        }
        a0 = b;
    }
    // Drops leave the rim on ballistic arcs, with a smaller satellite on selected tips.
    for (var j: i32 = 0; j < 11; j = j + 1) {
        let id = f32(j);
        let phase = 6.2831853*id;
        var a = phase/11.0;
        for (var k: i32 = 0; k < 3; k = k + 1) {
            a = (phase - .83*sin(3.0*a + .6) - .32*sin(5.0*a - .7))/11.0;
        }
        let rnd = hash(vec2f(id,23.0));
        let release = .20 + .16*rnd;
        let age = e.age - release;
        if (age <= 0.0 || age > .55) { continue; }
        let launch = Event(release, 1.0, .24 + .48*sqrt(release), .48);
        let y0 = crest(a, launch);
        let y = y0 + .019 + age*(1.85 + .69*rnd) - 6.5*age*age;
        let dist = sheetRadius(y0, a, launch) + age*(.92 + .33*rnd);
        let c = vec3f(cos(a)*dist, y, sin(a)*dist);
        let rad = (.014 + .016*rnd)*smoothstep(0.0,.030,age);
        let td = sphereHit(eye, ray, c, rad);
        if (td < nearest && td > 0.0 && c.y > .025) {
            nearest = td;
            n = normalize(eye + td*ray - c);
            hit = true;
            onRim = true;
        }
    }
    if (!hit) { return background; }
    let p = eye + nearest*ray;
    n = faceForward(n, ray, n);
    let refracted = refract_(ray, n, .7502);
    var transmitted = pool(p + .018*refracted, refracted, e);
    let refl = reflect(ray,n);
    var reflected = studio(refl);
    let tallWindow = gauss((refl.x + .29*refl.z + .40)/.17)*smoothstep(-.38,.24,refl.y);
    let strip = gauss((refl.x - .48*refl.z - .54)/.087)*smoothstep(-.25,.29,refl.y);
    reflected = reflected + vec3f(.91,1.02,1.01)*tallWindow + vec3f(1.03,.79,.51)*strip;
    let f = .024 + .94*pow(1.0 - max(dot(-ray,n),0.0), 4.0);
    transmitted = mix(transmitted, background, .45);
    var water = mix(transmitted*vec3f(.89,.98,.99), reflected, .19 + .77*f);
    water = water + vec3f(.055,.093,.098)*clamp(p.y/.55,0.0,1.0);
    // The far bank and opposing wall are seen distorted through the crown.
    let interior = smoothstep(.04,.36,p.y);
    let band = dot(reflect(ray,n), normalize(vec3f(-.58,.70,.39)));
    water = water + vec3f(.24,.30,.29)*smoothstep(.91,.987,band)*interior;
    if (onRim) {
        let key = .5 + .5*dot(n, normalize(vec3f(-.40,.79,.46)));
        water = water + vec3f(.38,.47,.48)*pow(key,3.0);
    }
    water = water/(vec3f(1.0) + .20*water)*1.25;
    let skirt = smoothstep(0.0,.095,p.y);
    return mix(background, water, smoothstep(.025,.19,e.lift)*(.18 + .82*skirt));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let e = impact();
    let p = sceneCoord(frag_coord);
    let c = .5*(sampleCrown(p + vec2f(.22,.24)*pixel(), e) + sampleCrown(p - vec2f(.22,.24)*pixel(), e));
    return finish(clamp(c, vec3f(0.0), vec3f(1.0)));
}
