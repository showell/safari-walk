// Wind-blown grass, after Rocco's village example (shaders/grass.vert.glsl),
// with the noise texture replaced by noise computed here. The wind runs on the
// walk's clock (the `clock` parameter), not the engine's, so it stops when
// the walk does.
float grass_hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float grass_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = mix(grass_hash(i), grass_hash(i + vec2(1.0, 0.0)), f.x);
    float b = mix(grass_hash(i + vec2(0.0, 1.0)), grass_hash(i + vec2(1.0, 1.0)), f.x);
    return mix(a, b, f.y);
}

vec3 colour_linear(vec3 colour) {
    return mix(colour / 12.92, pow((colour + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), colour));
}

void rocco_vertex(inout Vertex vertex) {
    float tip = vertex.colour.r;
    vec2 direction = normalize(vec2(1.0, 0.35));
    float clock = param_clock();
    float gust = grass_noise(vertex.world_position.xz * 0.12 - clock * 0.35 * direction);
    float sway = sin(clock * 1.6 + dot(vertex.world_position.xz, vec2(0.55, 0.35))) * 0.5 + 0.5;
    vec3 offset = vec3(direction.x, -0.15, direction.y) * (sway * 0.5 + gust * 1.2) * 0.22 * tip * tip;
    vertex.position += vertex.world_to_local_direction * offset * param_wind();
    vec3 up = normalize(vertex.world_to_local_direction * vec3(0.0, 1.0, 0.0));
    vertex.normal = normalize(mix(vertex.normal, up, 0.75));
    float patch_noise = grass_noise(vertex.world_position.xz * 0.2);
    vec3 dry_tip = mix(colour_linear(vec3(0.86, 0.74, 0.46)), colour_linear(vec3(0.92, 0.78, 0.40)), smoothstep(0.45, 0.8, patch_noise));
    vertex.colour = vec4(mix(colour_linear(vec3(0.45, 0.46, 0.28)), dry_tip, smoothstep(0.0, 0.85, tip)), vertex.colour.a);
}
