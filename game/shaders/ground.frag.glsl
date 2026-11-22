// The ground: dry savanna grass, and a dirt road along z with ragged edges,
// two wheel ruts and a scatter of pale stones. All noise is computed here,
// so the ground needs no texture. It covers half the screen, so each layer of
// noise has only the octaves it shows: two for the fine grain and the ruts,
// three for the rest.
float ground_hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ground_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = mix(ground_hash(i), ground_hash(i + vec2(1.0, 0.0)), f.x);
    float b = mix(ground_hash(i + vec2(0.0, 1.0)), ground_hash(i + vec2(1.0, 1.0)), f.x);
    return mix(a, b, f.y);
}

float ground_fbm(vec2 p, int octaves) {
    float sum = 0.0;
    float amplitude = 0.5;
    for (int octave = 0; octave < octaves; octave++) {
        sum += amplitude * ground_noise(p);
        p = p * 2.03 + vec2(1.7, 9.2);
        amplitude *= 0.5;
    }
    return sum;
}

void rocco_surface(inout Surface surface, SurfaceInput data) {
    vec2 p = data.world.xz;
    float edge = param_road_half_width() + (ground_fbm(p * vec2(0.6, 0.12), 3) - 0.5) * 1.2;
    float road = 1.0 - smoothstep(edge - 0.45, edge + 0.3, abs(p.x));
    float rut = exp(-pow((abs(p.x) - 0.85) / 0.25, 2.0)) * (0.6 + 0.4 * ground_fbm(p * vec2(3.0, 0.4), 2));
    float broad = ground_fbm(p * 0.045, 3);
    float middle = ground_fbm(p * 0.37 + 3.1, 3);
    float fine = ground_fbm(p * 2.3 + 7.7, 2);
    vec3 grass = mix(vec3(0.075, 0.085, 0.022), vec3(0.23, 0.18, 0.06), smoothstep(0.3, 0.7, broad));
    grass *= mix(0.72, 1.15, middle) * mix(0.88, 1.08, fine);
    vec3 dirt = mix(vec3(0.19, 0.11, 0.055), vec3(0.33, 0.21, 0.11), fine) * mix(0.85, 1.1, middle);
    dirt *= 1.0 - 0.3 * rut;
    float stones = smoothstep(0.8, 0.9, ground_noise(p * 16.0)) * road;
    dirt = mix(dirt, vec3(0.30, 0.26, 0.21), stones * 0.6);
    // Round the duck pond (`pond`: its centre in x and z, its radius in y; a
    // radius of 0 is no pond), wet dark mud that fades into the grass over
    // three metres. It is only a little smoother than the grass: at 0.45 it
    // caught the low sun as a white glare bigger than the pond.
    vec3 pond = param_pond();
    float from_pond = length(p - pond.xz) - pond.y;
    float wet = pond.y > 0.0 ? 1.0 - smoothstep(-0.5, 3.0 + 1.5 * fine, from_pond) : 0.0;
    vec3 mud = vec3(0.055, 0.04, 0.022) * mix(0.8, 1.1, middle);
    surface.base_colour = mix(mix(grass, dirt, road), mud, wet);
    surface.roughness = mix(mix(0.96, 0.86, road), 0.82, wet);
    surface.metallic = 0.0;
    surface.occlusion *= mix(1.0, 0.8, rut * road);
}
