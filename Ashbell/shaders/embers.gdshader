shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
#include "aperture.gdshaderinc"
varying vec3 speck;
uniform vec4 cycle;
uniform vec4 weather;
uniform float elapsed;
varying float brightness;
varying vec3 light;
void vertex(){
    float k=UV2.x;
    float t=cycle.x*(.42+fract(k*23.44)*.26);
    vec3 eye=CAMERA_POSITION_WORLD;
    bool drizzle=UV2.y>1.5;
    bool fire=UV2.y>.5&&!drizzle;
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float r=fract(.43*t+k);
    float chance=fract(k*491.31);
    bool rain=chance<weather.x;
    bool snow=!rain && chance<weather.x+weather.y;
    if(drizzle){
        // The repeat width divides 96 m exactly, so every drop survives a
        // floating-origin shift. Depth test against real roofs and trees.
        float h=fract(k*99.612);
        float pace=.81+.404*h;
        vec3 speed=rain?vec3(1.34,-8.72,.17):(snow?vec3(.814,-1.221,.33):vec3(4.97,.14,1.57));
        p+=speed*pace*elapsed;
        if(!rain)p+=vec3(.51*sin(k+elapsed*1.72),.26*cos(k*3.+elapsed*2.34),.49*sin(k+elapsed));
        p=eye+mod(p-eye+vec3(12.,5.5,12.),vec3(24.,11.,24.))-vec3(12.,5.5,12.);
        float total=weather.x+weather.y+weather.z;
        brightness=smoothstep(chance,chance+.079,total)*(.47+.42*h);
        brightness*=(1.-smoothstep(7.,11.62,length(p-eye)))*smoothstep(.83,2.34,length(p-eye));
        light=rain?vec3(.351,.551,.716):(snow?vec3(.82,.927,.967):vec3(.653,.372,.19));
        light*=1.-cycle.y*.47;
    }else if(fire){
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
    vec3 extent=corner*(fire?.014:.021);
    if(drizzle){
        if(rain)extent=vec3(corner.x*.012-corner.y*.022,corner.y*.156,corner.z*.011);
        else extent=corner*(snow?.025:.018);
        if(brightness<.11)extent=vec3(0.);
    }
    speck=p;
    VERTEX=p+extent;
}
void fragment(){if(hidden_side(CAMERA_POSITION_WORLD,speck))discard;ALBEDO=light;ALPHA=floor(brightness*5.)*.2;}
