// Nearby architecture casts short, hard shadows towards individual local
// lights. No one-ray-per-screen-column trick: all samples are in the local
// 3D chart of this floor, including when looking through the door.
uniform sampler2D blockers : filter_linear, repeat_disable;
uniform vec3 block_frame;
float coverage(vec2 shade,float height){
    float d=shade.r/max(.006,shade.g)-height;
    return shade.g*smoothstep(-.053,.16,d);
}
float occluded_at(vec3 sample_at){
    vec2 uv=(sample_at.xz-block_frame.xy)*block_frame.z;
    return coverage(textureLod(blockers,uv,.0).rg,sample_at.y+.079);
}
float contact_ray(vec3 p,vec3 toward){
    float hits=occluded_at(p+toward*.113)+occluded_at(p+toward*.243);
    hits+=occluded_at(p+toward*.37)+occluded_at(p+toward*.502);
    hits+=occluded_at(p+toward*.65625)+occluded_at(p+toward*.813);
    return mix(min(1.,hits*.391),smoothstep(.145,1.04,hits),dials.y);
}
float blocker_sun(vec3 p){
    vec2 uv=(p.xz-block_frame.xy)*block_frame.z;
    vec2 across=vec2(.832,-.555)*block_frame.z*mix(.406,.192,dials.y);
    float hits=.51*coverage(textureLod(blockers,uv,.0).ba,p.y+.091);
    hits+=.245*coverage(textureLod(blockers,uv+across,.0).ba,p.y+.091);
    hits+=.245*coverage(textureLod(blockers,uv-across,.0).ba,p.y+.091);
    return mix(hits,smoothstep(.241,.749,hits),dials.y);
}

// A dab, a fixed square chip, a carved block or a stamped console tile.
// Pigments move with the SURFACE, never with the camera or the shadow page.
vec2 chip(vec2 p,vec2 density){
    if(press==1)density=vec2(7.+floor(13.*finish.x));
    if(press==2)density=vec2(5.,6.);
    if(press==3)density=vec2(2.+floor(14.*(1.-dials.y)));
    return (floor(p*density)+.5)/density;
}
vec2 plane_coords(vec3 p,vec3 n){
    vec3 u=abs(n);
    return u.y>max(u.z,u.x)?p.xz:(u.x>u.z?p.zy:p.xy);
}
// A second direction only cuts into deep shade. The narrowing stroke fades
// into a solid tone before reaching its sub-pixel limit on a receding face.
vec3 incisions(vec3 color,vec2 p,float width,float energy){
    float pitch=1.5+floor(dials.w*15.)*.5;
    vec2 line=p*mat2(vec2(1.,.64),vec2(-.51,1.))*pitch;
    float bite=1.-smoothstep(.09,.66,value_of(color)+.08*energy);
    float first=step(fract(line.x),.34*bite);
    float second=step(fract(line.y),.47*max(.0,bite-.43));
    float mark=max(first,second)*(1.-smoothstep(.21,.51,pitch*width));
    return mix(color,vec3(.037,.046,.082),dials.z*mark*bite);
}
vec3 torch_ink(vec3 tone,float k,vec3 delta,vec3 face,vec3 p,float near_weight){
    // Quantise *irradiance*, not the normalised distance: a wick keeps its
    // bright core and a wide, low foot. Blue reflected light survives occlusion.
    float incidence=max(.0,dot(face,delta)/max(.001,length(delta)));
    float visibility=1.;
    if(near_weight>.0 && k>.018){
        visibility-=.94*near_weight*contact_ray(p+face*.116,delta-face*.116);
    }
    float energy=k*k*(.38+.98*incidence)*visibility;
    float step_light=stair(energy,2.*dials.x);
    vec3 fire=tone*mix(energy,step_light,.63)*(.23+dials.w*1.69);
    return fire+vec3(.047,.047,.099)*k*k*(1.-visibility)*dials.z;
}
