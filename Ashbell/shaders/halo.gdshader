shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec4 cycle;
uniform vec4 shine;
uniform int mode;
varying vec2 position;
varying float hue;
varying float phase;
varying float fade;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec2 offset=UV2*length(MODEL_MATRIX[1].xyz);
    vec3 ray=normalize(CAMERA_POSITION_WORLD-p);
    fade=1.-smoothstep(42.,108.,distance(p,CAMERA_POSITION_WORLD));
    phase=p.x+p.y+p.z;
    p+=ray*min(.37,length(offset)*.39);
    p+=mat3(INV_VIEW_MATRIX)*vec3(offset,0.);
    VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1.)).xyz;
    position=fract(UV*.5)*4.-1.;
    hue=mode==4?floor(UV.x*.5):float(mode-14);
}
void fragment(){
    float r=length(position);
    float f=max(0.,1.-r);
    vec3 color=hue>.5?vec3(.16,.86,1.):vec3(1.,.44,.123);
    float k=clamp(f*f*f,.0,1.);
    float pulse=1.+.112*cos(cycle.x*9.+phase)+.093*sin(cycle.x*14.+phase);
    ALBEDO=color;
    ALPHA=(.46*k+.077*f)*pulse*fade;
}
