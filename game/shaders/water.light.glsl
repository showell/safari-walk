// The water's light. A pond in low sun shows a narrow, broken glitter path,
// not a sheet of white: the sun's specular highlight is cut to a twentieth
// and held well under the bloom's threshold, so it glitters on the ripples
// without flaring; the diffuse light is the engine's.
vec3 rocco_lighting(Lighting data) {
    float facing = max(dot(data.normal, data.direction), 0.0);
    vec3 light = data.radiance * data.attenuation * facing;
    vec3 glitter = min(data.specular * light * 0.05, vec3(0.35));
    return data.diffuse * light + glitter;
}
