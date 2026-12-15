shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// Resolve each nearby ink cell from the same four fragments as before.
// Open up the existing supersamples beyond the foreground instead of
// blurring the silhouettes into the sky. Runs before transparent glows.
uniform sampler2D picture : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D z_store : hint_depth_texture, filter_nearest, repeat_disable;
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
void fragment(){
    vec2 centre=(floor(SCREEN_UV*VIEWPORT_SIZE*.5)*2.+1.)/VIEWPORT_SIZE;
    float z=textureLod(z_store,centre,0.).r;
    // Compatibility renderer: NDC z is in [-1,1], including reversed Z.
    vec4 ray=INV_PROJECTION_MATRIX*vec4(centre*2.-1.,z*2.-1.,1.);
    float focus=smoothstep(6.,32.,-ray.z/max(.000001,ray.w));
    vec3 mark=textureLod(picture,centre,0.).rgb;
    vec3 sample_ink=textureLod(picture,SCREEN_UV,0.).rgb;
    ALBEDO=clamp(mix(mark,sample_ink,focus*1.064),vec3(.0),vec3(1.));
    ALPHA=1.;
}
