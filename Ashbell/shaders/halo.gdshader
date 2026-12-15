shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
// Analytic chord through a closed volume. Only the segment that is actually
// in front of a wall glows. Its hull and local axes never track the camera.
#include "press.gdshaderinc"
#include "aperture.gdshaderinc"
uniform vec4 cycle;
uniform int mode;
varying vec3 ray;
varying vec3 lamp;
varying float radius;
varying float phase;
void vertex(){
    ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
    lamp=MODEL_MATRIX[3].xyz-CAMERA_POSITION_WORLD;
    radius=length(MODEL_MATRIX[1].xyz)*.5;
    phase=dot(MODEL_MATRIX[3].xyz,vec3(.52,.43,.39));
}
void fragment(){
    if(hidden_side(CAMERA_POSITION_WORLD,lamp+CAMERA_POSITION_WORLD))discard;
    vec3 axis=ray/max(.001,length(ray));
    float r=length(lamp-dot(lamp,axis)*axis)/max(.001,radius);
    float f=max(0.,1.-r);
    float k=floor((f*f*.54+f*f*f*.46)*8.+.32)*.125;
    float pulse=1.+.057*floor(.5+2.*sin(.813*cycle.x+phase));
    ALBEDO=mode==15?vec3(.14,.83,1.):vec3(1.,.404,.174);
    float fall=(1.-smoothstep(39.,111.,length(lamp)))*smoothstep(.22,.79,length(lamp)/max(.001,radius));
    ALPHA=k*pulse*fall*(.118+.133*max(cycle.y,step(.5,cycle.w)));
    if(press==1){
        ALBEDO=mode==15?vec3(.227,.64,1.):vec3(1.,.225,.125);
        ALPHA=(.12+1.98*dials.w)*pulse*fall*stair(f*f,dials.x+2.)*.33;
    }
    if(press==2 || press==3)ALPHA=stair(ALPHA,8.);
}
