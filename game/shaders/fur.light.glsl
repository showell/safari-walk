// The fur's light: the engine's own, and a soft sheen at the edge of the
// form, where light grazes the hairs, so the kangaroo's outline catches the
// dusk light against the road.
vec3 rocco_lighting(Lighting data) {
    float facing = max(dot(data.normal, data.direction), 0.0);
    vec3 light = data.radiance * data.attenuation;
    float rim = pow(1.0 - max(dot(data.normal, data.view), 0.0), 3.0);
    return (data.diffuse + data.specular) * light * facing + data.base_colour * light * rim * 0.35;
}
