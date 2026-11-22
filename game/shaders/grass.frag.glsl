void rocco_surface(inout Surface surface, SurfaceInput data) {
    surface.normal *= gl_FrontFacing ? 1.0 : -1.0;
    surface.roughness = 0.9;
    surface.occlusion *= mix(0.35, 1.0, smoothstep(0.214, 1.0, data.colour.g));
}
