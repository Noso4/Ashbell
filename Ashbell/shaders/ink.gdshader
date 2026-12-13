shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never,fog_disabled,shadows_disabled;
void fragment(){
    float edge=length((UV-.5)*vec2(2.,2.6));
    ALBEDO=vec3(.018,.015,.058);
    ALPHA=floor(5.2*smoothstep(1.,.1,edge))*.127;
}
