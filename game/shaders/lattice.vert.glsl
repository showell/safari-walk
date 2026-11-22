// The towers' steel, after Humus's "phone-wire anti-aliasing": a lattice
// member or a guy thinner than a pixel is drawn a pixel wide, and as faint
// as it is thin, so it neither breaks up nor flickers as the walk moves and
// rolls. Without it, a far member is hit or missed by each pixel from one
// frame to the next.
//
// scripts/tower/make_towers.roc gives each member's vertex, as its tangent,
// the unit direction out from the member's centre line, and half the
// member's width as the tangent's fourth number; anything else has 0 there.
// A square member's corner lies half a width times the square root of two
// from its centre line.
void rocco_vertex(inout Vertex vertex) {
    float half_width = vertex.tangent.w;
    if (half_width <= 0.0) {
        return;
    }
    // One pixel at this distance, in the mesh's own units.
    float units_per_metre = length(vertex.world_to_local_direction * vec3(1.0, 0.0, 0.0));
    float pixel = length(vertex.world_position - param_eye()) * param_pixel_angle() * units_per_metre;
    float widen = max(1.0, pixel / (2.0 * half_width));
    vertex.position += vertex.tangent.xyz * (half_width * 1.41421356 * (widen - 1.0));
    vertex.colour.a *= 1.0 / widen;
}
