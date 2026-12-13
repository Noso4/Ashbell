shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,fog_disabled;
void fragment(){
    vec2 d=(UV-.5)*2.;
    float a=atan(d.x,d.y);
    float r=length(d);
    float bands=max(1.-smoothstep(.014,.048,abs(r-.904)),1.-smoothstep(.012,.025,abs(r-.751)));
    float rays=smoothstep(.86,.98,cos(a*16.))*smoothstep(.38,.76,r)*(1.-smoothstep(.8,1.,r));
    float spokes=(1.-smoothstep(.0,.32,abs(sin(a*4.))))*smoothstep(.25,.75,r);
    ALBEDO=vec3(1.,.19,.037)+.34*bands*vec3(1.,.78,.22);
    ALPHA=clamp(.17+bands*.93+.76*rays+.77*spokes,0.,1.)*(1.-smoothstep(.94,.989,r));
}
