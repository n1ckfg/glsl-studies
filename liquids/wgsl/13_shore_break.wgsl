// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-liquids-lib-13-shore-break
// An oblique water-level view of a plunging shore breaker and its entrained air tube.
// Ported from liquids/lib/13_shore_break.glsl.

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

const PI: f32 = 3.14159265;
fn hash(p: vec2f) -> f32 {
    var q: vec3f = fract(p.xyx*vec3f(.1031,.1030,.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y)*q.z);
}
fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f*f*(3.0 - 2.0*f);
    return mix(mix(hash(i), hash(i + vec2f(1.0,0.0)), f.x),
               mix(hash(i + vec2f(0.0,1.0)), hash(i + 1.0), f.x), f.y);
}
fn terrain(p: vec2f) -> f32 {
    let m = mat2x2f(1.62,1.19,-1.19,1.62);
    return .54*noise2(p) + .27*noise2(m*p + 7.1) + .13*noise2(m*m*p + 19.0)
         + .06*noise2(m*m*m*p - 8.3);
}

fn smoothUnion(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0)/k;
    return min(a,b) - .25*k*h*h;
}
fn crestX(z: f32, t: f32) -> f32 {
    return -.068*z + .12*sin(1.1*z - .53*t) + .10*sin(.61*t);
}
fn strength(z: f32) -> f32 {
    return .10 + .90*smoothstep(-2.38,-.38,z)*(1.0 - smoothstep(2.3,5.7,z));
}
fn rollerHeight(p: vec2f, t: f32) -> f32 {
    let plunge = .5 + .5*sin(.95*t - .39*p.y);
    let x = p.x - crestX(p.y,t);
    let band = exp(-pow(abs(x - .79)/.31, 2.0))*strength(p.y)*smoothstep(.31,.86,plunge);
    return band*(.16 + .10*sin(8.0*p.y - 2.8*t) + .040*sin(20.0*p.y + 6.0*p.x - t));
}
fn seaLevel(p: vec2f, t: f32) -> f32 {
    return -.26 + rollerHeight(p,t) + .049*sin(2.9*p.x + .7*p.y - 1.7*t)
         + .025*sin(4.6*p.y - 1.7*p.x - .92*t);
}
fn waterField(world: vec3f, t: f32) -> f32 {
    let intensity = strength(world.z);
    let plunge = .5 + .5*sin(.95*t - .39*world.z);
    var x = world.x - crestX(world.z,t);
    let fold = .018*sin(11.0*world.z + 3.1*world.x - 2.2*t) + .010*sin(21.0*world.z + 8.0*world.y - 3.1*t);
    x = x + fold*smoothstep(.03,.56,world.y);
    let y = (world.y + .26)/intensity - .26;
    // The asymmetric exterior shoulder runs into a rounded nose. A swept
    // elliptical cavity and its open mouth allow an overturning, multivalued face.
    let wide = select(.96, 2.10, x < -.16);
    let skin = (length(vec2f((x + .16)/wide, (y - .12 + .13*plunge*smoothstep(.15,.90,x))/.87)) - 1.0)*.83;
    let cavity = (length(vec2f((x - .20 + .027*plunge)/(.60 - .017*plunge),
                               (world.y - .10 + .065*plunge)/(.70 - .045*plunge))) - 1.0)*.62;
    let opening = max(.39 - x, world.y - (.28 - .72*plunge + .16*(x - .55)));
    let air = smoothUnion(cavity, opening, .13);
    let breaker = -smoothUnion(-skin*intensity, air, .065);
    return smoothUnion(world.y - seaLevel(world.xz,t), breaker, .11);
}
fn normalAt(p: vec3f, t: f32, e: f32) -> vec3f {
    let d = vec2f(e, 0.0);
    return normalize(vec3f(waterField(p + d.xyy, t) - waterField(p - d.xyy, t),
                          waterField(p + d.yxy, t) - waterField(p - d.yxy, t),
                          waterField(p + d.yyx, t) - waterField(p - d.yyx, t)));
}
fn sky(d: vec3f) -> vec3f {
    let up = max(0.0, d.y);
    var c = mix(vec3f(.84,.85,.75), vec3f(.34,.62,.76), smoothstep(0.0,.60,up));
    let haze = terrain(d.xz/max(.09, d.y + .08)*vec2f(.74,1.42));
    c = mix(c, vec3f(.92,.91,.80), .44*smoothstep(.4,.64,haze)*smoothstep(.02,.19,up));
    return c + .25*vec3f(1.0,.80,.50)*pow(max(dot(d, normalize(vec3f(-.50,.45,.74))),0.0), 17.0);
}
fn sand(p: vec2f) -> vec3f {
    let grains = .48*noise2(99.0*p) + .32*noise2(166.0*p) + .2*terrain(5.0*p);
    let fade = exp(-.055*length(p));
    return mix(vec3f(.69,.58,.41), mix(vec3f(.49,.40,.28), vec3f(.89,.77,.56), grains), fade);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let uv = sceneCoord(frag_coord);
    let t = u.time + 1.21;
    let ro = vec3f(.73,.30,-4.15);
    let forward = normalize(vec3f(-.18,-.025,1.0));
    let right = normalize(cross(vec3f(0.0,1.0,0.0), forward));
    let up = cross(forward, right);
    let ray = normalize(2.42*forward + uv.x*right + uv.y*up);
    var col = sky(ray);
    var dist = .02;
    var prev = 0.0;
    var hit = false;
    for (var i: i32 = 0; i < 166; i = i + 1) {
        let pos = ro + dist*ray;
        let fld = waterField(pos, t);
        if (fld < .0012) { hit = true; break; }
        if (dist > 21.0 || (pos.y > 1.12 && ray.y > 0.0)) { break; }
        prev = dist;
        dist = dist + max(.003, min(.67, .73*fld));
    }
    if (!hit && ray.y < -.001) {
        let farSea = (-.26 - ro.y)/ray.y;
        if (farSea > 10.0) { hit = true; dist = farSea; prev = farSea; }
    }
    let ground = (ro.y + .53 - .045*ro.x)/(.045*ray.x - ray.y);
    let beach = ground > 0.0 && ground < 65.0 && (!hit || ground < dist);
    if (beach) {
        let p = ro + ray*ground;
        col = sand(p.xz)*(.83 + .12*smoothstep(2.0,7.0,p.x));
        col = mix(col, sky(ray), .52*smoothstep(8.0,53.0,ground));
        dist = ground;
    } else if (hit) {
        for (var i: i32 = 0; i < 5; i = i + 1) {
            let mid = .5*(prev + dist);
            if (waterField(ro + ray*mid, t) > .0012) { prev = mid; } else { dist = mid; }
        }
        let p = ro + ray*dist;
        var n = normalAt(p, t, .0028);
        let material = vec2f(p.z + .43*p.x, p.y + .77*p.x + .10*terrain(p.xz*2.0));
        let flow = material*vec2f(4.0,11.0) + vec2f(.42*t,-.58*t);
        let e = vec2f(.01, 0.0);
        let rough = vec2f(terrain(flow + e) - terrain(flow - e), terrain(flow + e.yx) - terrain(flow - e.yx))/.02;
        n = normalize(n + vec3f(.055*rough.y, .045*rough.x, .077*rough.x)*exp(-.050*dist));
        let refl = reflect(ray,n);
        let fres = .032 + .86*pow(1.0 - clamp(dot(-ray,n),0.0,1.0), 4.0);
        let crest = smoothstep(.03,.90,p.y);
        let innerShade = smoothstep(-.54,.83,n.y);
        var body = mix(vec3f(.025,.19,.215), vec3f(.10,.55,.52), .15 + .63*crest + .22*innerShade);
        let sunD = normalize(vec3f(-.55,.63,.55));
        body = body + vec3f(.075,.19,.12)*crest*max(dot(-n,sunD),0.0);
        let bedDepth = p.y + .53 - .045*p.x;
        body = mix(sand(p.xz - .14*n.xz)*vec3f(.65,.87,.76), body, smoothstep(.015,.36,bedDepth));
        body = body*(.75 + .25*smoothstep(-.25,.55,n.y));
        col = mix(body, sky(normalize(vec3f(refl.x, abs(refl.y), refl.z))), fres);
        col = col + vec3f(.80,.78,.58)*pow(max(dot(refl,sunD),0.0), 85.0);
        let x = p.x - crestX(p.z,t);
        let plunge = .5 + .5*sin(.95*t - .39*p.z);
        let roller = rollerHeight(p.xz, t);
        let splashZone = exp(-7.0*abs(x - .80))*(1.0 - smoothstep(.04,.27,p.y));
        let impact = clamp(roller*4.8 + .34*plunge*splashZone, 0.0, 1.0);
        var crestBand = smoothstep(.49,.83,p.y)*smoothstep(-.76,-.09,x);
        crestBand = crestBand*(.76 + .24*sin(3.4*p.z - .8*t));
        let toe = exp(-abs(p.y + .13)/.23)*smoothstep(.05,.77,x)*exp(-.68*abs(x - .95));
        var lip = smoothstep(.34,.61,x)*(1.0 - smoothstep(.79,1.03,x))
                * smoothstep(-.23,.14, p.y + .10*plunge);
        lip = lip*(.72 + .28*terrain(material*9.0 + vec2f(.2*t,-.6*t)));
        var frothCoord = vec2f(p.z*.78 + p.x*.57, p.y + p.x*.45);
        frothCoord = frothCoord + .085*vec2f(terrain(material*7.0 + t*.30), terrain(material*9.0 - .27*t));
        let clusters = terrain(7.0*frothCoord + vec2f(.57*t,-.68*t));
        let bubbles = terrain(41.0*frothCoord + 1.9*clusters + vec2f(.38*t,-.47*t));
        var foam = clamp(1.18*crestBand + .96*lip + toe*(.20 + .95*plunge), 0.0, 1.0);
        foam = clamp(foam + .95*impact, 0.0, 1.0);
        foam = smoothstep(.18,.78, foam*.89 + .55*clusters + .44*bubbles - .40);
        let entrained = exp(-9.0*abs(x - .67))*smoothstep(.01,.62,p.y)*plunge;
        col = mix(col, vec3f(.47,.72,.66), .39*entrained);
        let foamColor = mix(vec3f(.59,.71,.67), vec3f(.99,.98,.88), .20 + .74*bubbles);
        col = mix(col, foamColor, foam);
        col = mix(col, sky(ray), .91*smoothstep(9.0,37.0,dist));
    } else if (ray.y < .005) {
        col = mix(vec3f(.29,.49,.51), sky(ray), smoothstep(-.018,.005,ray.y));
    }
    // Backlit spindrift above the same curling crest, sampled only before the hit.
    let limit = select(20.0, dist, hit || beach);
    for (var j: i32 = 0; j < 13; j = j + 1) {
        let z = -1.5 + .34*f32(j);
        let along = (z - ro.z)/ray.z;
        let p = ro + ray*along;
        let x = p.x - crestX(z,t);
        let h = strength(z)*1.25 - .26;
        let envelope = exp(-3.0*abs(x - .18 - 1.28*(p.y - h)) - 7.6*abs(p.y - h - .065));
        if (along > 0.0 && along < limit && p.y > h - .12 && envelope > .035) {
            let cloud = vec2f(x, p.y)*vec2f(13.0,21.0) + vec2f(.51*t + z*2.0, -.73*t + z);
            let mist = terrain(cloud) + .22*(noise2(4.1*cloud + z) - .5);
            let spray = smoothstep(.41,.72,mist);
            col = mix(col, vec3f(.94,.94,.85), .70*spray*envelope);
        }
    }
    return finish(col);
}
