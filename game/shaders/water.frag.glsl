// The duck pond's water. It is a flat plane; this hook makes it water:
// a dark, fairly smooth, non-metallic surface, so the engine's image-based
// light reflects the sky into it, strongest at a grazing angle (the engine's
// Fresnel term). The reflection is held to about two fifths (`occlusion`
// scales the engine's sky light), so the pond reads as dark water with a
// soft sheen, and the lighting hook (water.light.glsl) keeps the low sun's
// highlight to a glitter. Its normal is
// bent by a few moving waves and by rings spreading from each duck (the
// game sends the ducks' places), all on the walk's clock, so a pause stills
// the water. The shore is a ragged circle round `pond` (its centre in x and
// z, its radius in y), where the water thins to nothing over a metre.
float water_hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float water_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = mix(water_hash(i), water_hash(i + vec2(1.0, 0.0)), f.x);
    float b = mix(water_hash(i + vec2(0.0, 1.0)), water_hash(i + vec2(1.0, 1.0)), f.x);
    return mix(a, b, f.y);
}

// The slope a wave of `height` along `direction`, `per_metre` crests a metre
// and `speed` crests a second gives the surface at `p`.
vec2 water_wave(vec2 p, vec2 direction, float per_metre, float speed, float height, float clock) {
    float k = 6.2831853 * per_metre;
    return direction * (height * k * cos(dot(p, direction) * k - clock * speed * 6.2831853));
}

// The slope of the rings spreading from a duck at `duck`.
vec2 water_wake(vec2 p, vec2 duck, float clock) {
    vec2 away = p - duck;
    float d = length(away);
    float ring = cos(d * 14.0 - clock * 5.0) * exp(-d * 1.1) * smoothstep(0.12, 0.4, d);
    return away / max(d, 1e-3) * ring * 0.35;
}

void rocco_surface(inout Surface surface, SurfaceInput data) {
    vec2 p = data.world.xz;
    vec3 pond = param_pond();
    float clock = param_clock();
    float distance = length(p - pond.xz);
    float shore = pond.y + (water_noise(p * 0.45) - 0.5) * 1.8;
    float water = 1.0 - smoothstep(shore - 1.0, shore, distance);
    // Past the shore the plane must add nothing. The engine blends a
    // surface premultiplied and scales only its diffuse light by the
    // opacity, so the sky's reflection (scaled by `occlusion` below) and
    // the sun's highlight (scaled by the base colour, in water.light.glsl)
    // fade with the water too; otherwise the plane's square corners showed
    // round the pond, ripples and all.

    vec2 slope = water_wave(p, vec2(0.8, 0.6), 0.55, 0.35, 0.012, clock)
        + water_wave(p, vec2(-0.45, 0.89), 1.3, 0.6, 0.006, clock)
        + water_wave(p, vec2(0.96, -0.28), 2.7, 0.9, 0.003, clock)
        + water_wake(p, param_duck_a().xz, clock)
        + water_wake(p, param_duck_b().xz, clock)
        + water_wake(p, param_duck_c().xz, clock)
        + water_wake(p, param_duck_d().xz, clock);
    surface.normal = normalize(vec3(-slope.x, 1.0, -slope.y));

    // Deep water is dark; near the shore it shows the mud beneath.
    vec3 deep = vec3(0.012, 0.03, 0.028);
    vec3 shallow = vec3(0.07, 0.06, 0.035);
    surface.base_colour = mix(shallow, deep, smoothstep(shore - 0.6, shore - 3.5, distance)) * water;
    surface.roughness = 0.24;
    surface.metallic = 0.0;
    // The sky's reflection fades with the water at the shore, for the same
    // reason (occlusion scales it).
    surface.occlusion = 0.4 * water;
    surface.opacity = water * 0.94;
}
