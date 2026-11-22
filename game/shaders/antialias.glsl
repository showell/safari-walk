// Anti-aliasing after tone mapping, in place of 4x MSAA: FXAA 3.11's
// quality algorithm (Timothy Lottes, NVIDIA), as Simon Rodriguez explains
// it in "Implementing FXAA". Each pixel finds the direction of the edge
// through it from its neighbours' brightness, follows the edge both ways to
// its ends, and takes a blend with the pixel across the edge in proportion
// to where along the edge it lies; a pixel brighter or darker than all its
// neighbours (a thin wire, a far lattice member) is blended too, which
// keeps it from flickering as the walk moves.
//
// The engine reads the scene colour with a nearest sampler, so the blends
// between texels that FXAA reads are made here from four texels.

float aa_luma(vec3 colour) {
    return dot(colour, vec3(0.299, 0.587, 0.114));
}

vec3 aa_texel(vec2 uv) {
    return sample_scene_colour(uv).rgb;
}

vec3 aa_blended(vec2 uv, vec2 pixel) {
    vec2 at = uv / pixel - 0.5;
    vec2 part = fract(at);
    vec2 base = (floor(at) + 0.5) * pixel;
    vec3 a = aa_texel(base);
    vec3 b = aa_texel(base + vec2(pixel.x, 0.0));
    vec3 c = aa_texel(base + vec2(0.0, pixel.y));
    vec3 d = aa_texel(base + pixel);
    return mix(mix(a, b, part.x), mix(c, d, part.x), part.y);
}

// How far each step of the search along an edge goes, in pixels.
float aa_step(int i) {
    if (i < 5) return 1.0;
    if (i == 5) return 1.5;
    if (i < 10) return 2.0;
    if (i == 10) return 4.0;
    return 8.0;
}

vec4 rocco_post(PostInput data) {
    vec2 uv = data.uv;
    vec2 pixel = data.pixel_size;
    vec4 centre = sample_scene_colour(uv);
    float l_c = aa_luma(centre.rgb);
    float l_n = aa_luma(aa_texel(uv + vec2(0.0, pixel.y)));
    float l_s = aa_luma(aa_texel(uv - vec2(0.0, pixel.y)));
    float l_e = aa_luma(aa_texel(uv + vec2(pixel.x, 0.0)));
    float l_w = aa_luma(aa_texel(uv - vec2(pixel.x, 0.0)));
    float lowest = min(l_c, min(min(l_n, l_s), min(l_e, l_w)));
    float highest = max(l_c, max(max(l_n, l_s), max(l_e, l_w)));
    float range = highest - lowest;
    if (range < max(0.0312, highest * 0.125)) {
        return centre;
    }
    float l_ne = aa_luma(aa_texel(uv + pixel));
    float l_sw = aa_luma(aa_texel(uv - pixel));
    float l_nw = aa_luma(aa_texel(uv + vec2(-pixel.x, pixel.y)));
    float l_se = aa_luma(aa_texel(uv + vec2(pixel.x, -pixel.y)));

    // Which way the edge runs: along x (a horizontal edge) or along y.
    float across_y = abs(l_nw + l_sw - 2.0 * l_w) + 2.0 * abs(l_n + l_s - 2.0 * l_c) + abs(l_ne + l_se - 2.0 * l_e);
    float across_x = abs(l_nw + l_ne - 2.0 * l_n) + 2.0 * abs(l_w + l_e - 2.0 * l_c) + abs(l_sw + l_se - 2.0 * l_s);
    bool horizontal = across_y >= across_x;

    // The side of the pixel the edge lies on.
    float l_1 = horizontal ? l_s : l_w;
    float l_2 = horizontal ? l_n : l_e;
    float gradient_1 = l_1 - l_c;
    float gradient_2 = l_2 - l_c;
    bool first_side = abs(gradient_1) >= abs(gradient_2);
    float gradient = 0.25 * max(abs(gradient_1), abs(gradient_2));
    float step_length = horizontal ? pixel.y : pixel.x;
    float edge_luma;
    if (first_side) {
        step_length = -step_length;
        edge_luma = 0.5 * (l_1 + l_c);
    } else {
        edge_luma = 0.5 * (l_2 + l_c);
    }
    vec2 on_edge = uv;
    if (horizontal) on_edge.y += 0.5 * step_length; else on_edge.x += 0.5 * step_length;

    // Follow the edge both ways until the brightness along it changes.
    vec2 along = horizontal ? vec2(pixel.x, 0.0) : vec2(0.0, pixel.y);
    vec2 uv_1 = on_edge - along;
    vec2 uv_2 = on_edge + along;
    float end_1 = aa_luma(aa_blended(uv_1, pixel)) - edge_luma;
    float end_2 = aa_luma(aa_blended(uv_2, pixel)) - edge_luma;
    bool done_1 = abs(end_1) >= gradient;
    bool done_2 = abs(end_2) >= gradient;
    for (int i = 2; i < 12; i++) {
        if (done_1 && done_2) break;
        if (!done_1) {
            uv_1 -= along * aa_step(i);
            end_1 = aa_luma(aa_blended(uv_1, pixel)) - edge_luma;
            done_1 = abs(end_1) >= gradient;
        }
        if (!done_2) {
            uv_2 += along * aa_step(i);
            end_2 = aa_luma(aa_blended(uv_2, pixel)) - edge_luma;
            done_2 = abs(end_2) >= gradient;
        }
    }

    // Blend toward the edge by where along it this pixel lies.
    float distance_1 = horizontal ? uv.x - uv_1.x : uv.y - uv_1.y;
    float distance_2 = horizontal ? uv_2.x - uv.x : uv_2.y - uv.y;
    bool nearer_1 = distance_1 < distance_2;
    float nearest = min(distance_1, distance_2);
    float offset = 0.5 - nearest / (distance_1 + distance_2);
    bool centre_darker = l_c < edge_luma;
    bool right_way = ((nearer_1 ? end_1 : end_2) < 0.0) != centre_darker;
    float edge_offset = right_way ? offset : 0.0;

    // A pixel unlike all its neighbours, such as a wire thinner than a
    // pixel, is blended by how much it differs.
    float average = (2.0 * (l_n + l_s + l_e + l_w) + l_nw + l_ne + l_sw + l_se) / 12.0;
    float lone = clamp(abs(average - l_c) / range, 0.0, 1.0);
    float smooth_lone = (-2.0 * lone + 3.0) * lone * lone;
    float lone_offset = smooth_lone * smooth_lone * 0.75;

    vec2 sample_at = uv;
    float shift = max(edge_offset, lone_offset) * step_length;
    if (horizontal) sample_at.y += shift; else sample_at.x += shift;
    return vec4(aa_blended(sample_at, pixel), centre.a);
}
