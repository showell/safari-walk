// The kangaroo's fur, on its primitive parts: a fine grain of short hairs
// (noise in the world, at about a centimetre), larger soft patches, a darker
// back and a paler belly and chest (by which way the part faces), the grain
// raised into the normal so the light catches it, and a matte surface.
float fur_hash(vec3 p) {
    return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float fur_noise(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = mix(mix(fur_hash(i), fur_hash(i + vec3(1.0, 0.0, 0.0)), f.x), mix(fur_hash(i + vec3(0.0, 1.0, 0.0)), fur_hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
    float b = mix(mix(fur_hash(i + vec3(0.0, 0.0, 1.0)), fur_hash(i + vec3(1.0, 0.0, 1.0)), f.x), mix(fur_hash(i + vec3(0.0, 1.0, 1.0)), fur_hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
    return mix(a, b, f.z);
}

void rocco_surface(inout Surface surface, SurfaceInput data) {
    vec3 p = data.world;
    // Hairs run mostly up and down a body, so the grain is finer across y.
    vec3 q = p * vec3(70.0, 150.0, 70.0);
    float grain = fur_noise(q);
    float patches = fur_noise(p * 5.0);
    float up = data.geometric_normal.y;
    float belly = 1.0 - smoothstep(-0.7, 0.35, up);
    float back = smoothstep(0.2, 0.9, up);
    float shade = mix(1.0, 1.45, belly) * mix(1.0, 0.78, back);
    surface.base_colour *= shade * mix(0.78, 1.12, grain) * mix(0.9, 1.07, patches);
    float step = 0.4;
    vec3 slope = vec3(fur_noise(q + vec3(step, 0.0, 0.0)), fur_noise(q + vec3(0.0, step, 0.0)), fur_noise(q + vec3(0.0, 0.0, step))) - grain;
    surface.normal = normalize(surface.normal + slope * 0.9);
    surface.roughness = 0.88;
    surface.metallic = 0.0;
}
