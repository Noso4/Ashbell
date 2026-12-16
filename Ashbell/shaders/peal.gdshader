shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,fog_disabled;
// The leading edge coincides with the jump test. Split the afterimage
// into dashes rather than filling the arena with a transparent disk.
uniform float wave_size = 1.;
void fragment(){
    vec2 p=(UV-.5)*2.;
    float d=length(p);
    float theta=atan(p.x,p.y);
    float lag=(1.-d)*wave_size;
    float front=1.-smoothstep(.04,.19,abs(lag-.12));
    float echo=step(.16,cos(theta*48.))*(1.-smoothstep(.01,.095,abs(lag-.42)));
    float flare=step(.72,cos(theta*24.))*(1.-smoothstep(.01,.75,abs(lag-.39)));
    ALBEDO=vec3(1.,.36,.095)+front*vec3(.24,.52,.23);
    ALPHA=step(.0,lag)*clamp(front+.58*echo+.35*flare,.0,1.);
}
