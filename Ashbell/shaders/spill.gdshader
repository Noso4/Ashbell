shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never,fog_disabled;
// Stain, steam and sparks share an irregular edge fixed to their birthplace.
uniform int kind;
uniform float age;
uniform float power=1.;
float freckle(vec2 p){
    vec3 h=fract(vec3(p.xyx)*vec3(.1031,.1147,.0973));
    h+=dot(h,h.yzx+33.33);
    return fract((h.x+h.y)*h.z);
}
void vertex(){
    if(kind==3){
        vec3 p=MODEL_MATRIX[3].xyz;
        vec2 off=VERTEX.xz*2.;
        float t=floor(age*9.)/9.;
        off.x+=.13*sin(t*2.+VERTEX.z);
        off.y+=1.11+.14*t;
        VERTEX=(inverse(MODEL_MATRIX)*vec4(p+mat3(INV_VIEW_MATRIX)*vec3(off,0.),1.)).xyz;
    }
}
void fragment(){
    float t=floor(age*10.)/10.;
    vec2 p=floor((UV-.5)*56.)/28.;
    float k=freckle(floor(p*11.));
    float d=length(p)+.09*k+.214*freckle(floor(p*4.));
    if(d>1.)discard;
    float edge=step(.894,d);
    float shine=step(.853,freckle(floor(p*vec2(6.,16.)+t*.41)));
    vec3 color=vec3(.18,.51,.64)+vec3(.317,.398,.43)*shine;
    float alpha=.596+.22*edge;
    if(kind==1){color=vec3(.095,.041,.121)+vec3(.54,.243,.189)*shine+edge*vec3(.38,.224,.17);alpha=.91;}
    if(kind==2){color=vec3(.88,.142,.038)+vec3(.155,.5,.05)*shine;alpha=.84;}
    if(kind==3){
        float fleck=freckle(floor(p*7.+vec2(1.18*t,-1.56*t)));
        color=mix(vec3(.204,.334,.488),vec3(.79,.922,1.),floor(fleck*4.)/3.);
        alpha=clamp(1.-d+.146*k,0.,.873);
    }
    if(kind>=4){
        // Separated toe and heel cuts. A few dark square drips break the edge.
        vec2 toe=(p-vec2(.0,-.16))*vec2(3.28,2.73);
        vec2 heel=(p-vec2(.0,.413))*vec2(4.25,5.37);
        if(min(length(toe),length(heel))>1.-.12*k && k<.971)discard;
        color=kind==4?vec3(.26,.65,.74):vec3(.152,.073,.14);
        if(kind==6)color=vec3(.965,.18,.066);
        alpha=kind==4?.573:.95;
        if(k>.814)color+=kind==4?vec3(.396,.371,.28):vec3(.323,.147,.076);
    }
    ALBEDO=color;
    ALPHA=power*alpha;
}
