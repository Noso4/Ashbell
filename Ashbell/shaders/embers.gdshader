shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
uniform vec4 cycle;
varying float brightness;
varying vec3 light;
void vertex(){
    float k=UV2.x;
    float t=cycle.x*(.42+fract(k*23.44)*.26);
    vec3 eye=CAMERA_POSITION_WORLD;
    bool fire=UV2.y>.5;
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float r=fract(.43*t+k);
    if(fire){
        p+=vec3(.33*sin(k*3.23+t*3.)*r,1.08*r,.12*sin(2.7*t+k));
        brightness=sin(r*3.14);
        light=vec3(1.,.62,.17);
    }else{
        p+=vec3(.8*sin(k*4.+t*.63),cos(t*.84+k*4.)*.47+.14*t,.68*cos(t+k));
        p=eye+mod(p-eye+vec3(11.,4.25,11.),vec3(22.,8.5,22.))-vec3(11.,4.25,11.);
        brightness=(.6+.4*cos(t*2.67+11.*k))*(1.-smoothstep(7.,11.,length(eye-p)))*smoothstep(.19,.72,length(eye-p));
        light=cycle.w>0.5?vec3(.59,.85,1.):mix(vec3(.93,.86,.49),vec3(1.,.38,.16),cycle.z);
        if(cycle.w<.5)brightness*=.77+cycle.y*.38;
    }
    // All eight vertices carry the same origin. Expand the tetrahedron in
    // world space only after the cell is known; UV encodes the corner.
    vec3 corner=vec3(UV.x,1.-2.*step(.25,dot(UV,UV)),UV.y);
    VERTEX=p+corner*(fire?.014:.021);
}
void fragment(){ALBEDO=light;ALPHA=floor(brightness*5.)*.2;}
