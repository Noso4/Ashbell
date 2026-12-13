shader_type sky;
render_mode disable_fog;

uniform sampler2D storm : source_color,filter_nearest,repeat_disable;
uniform sampler2D ridge : source_color,filter_nearest,repeat_disable;
// clock, moon, eclipse strength, room
uniform vec4 cycle;
uniform float sunset;

float noise2(vec2 p){
    vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    a+=dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}

void sky(){
    vec3 ray=EYEDIR;
    float cloud=sin(cycle.x*.008)*.017;
    float u=atan(ray.x,-ray.z)/6.2831853;
    float v=asin(clamp(ray.y,-1.,1.));
    // Mirrored seams are behind the ridges, one panorama for each quarter of the sky.
    vec2 p=vec2(abs(fract(u*2.+.183)*2.-1.),.862-v*1.215);
    float original_y=p.y;
    p.x+=smoothstep(.69,.18,p.y)*cloud;
    if(p.y<.13){p.y=.13*exp((p.y-.13)*6.6);}
    vec3 raw=texture(ridge,clamp(p,vec2(.002),vec2(.998))).rgb;
    float luma=dot(raw,vec3(.36,.49,.15));
    float is_sky=smoothstep(.69,.35,p.y)+.24*step(.6,raw.b-raw.r);
    vec3 day=mix(raw,vec3(.076,.27,.55),smoothstep(.12,-.028,original_y));
    vec3 gold=vec3(.88,.335,.225)*(.33+.72*luma)+day*vec3(.31,.44,.69);
    gold=mix(gold,day*vec3(1.,.76,.76),smoothstep(.53,.7,p.y));
    vec3 dark=vec3(.019,.025,.083)+day*vec3(.20,.274,.414)*(.47+.56*luma);
    vec3 red=vec3(.098,.051,.135)+luma*luma*vec3(.99,.25,.117);
    red=mix(red,vec3(.074,.067,.139)+day*vec3(.58,.34,.33),smoothstep(.44,.76,p.y));
    vec2 flames=vec2(abs(fract(1.42*u+.185+cloud)*2.-1.),clamp(.941-v*.94,.0,1.));
    red=mix(texture(storm,flames).rgb,red,smoothstep(.54,.76,p.y));
    float stars=step(.9987,noise2(floor(vec2(u*2070.,v*360.))))*max(.0,is_sky);
    vec3 color=mix(mix(day,gold,sunset*.81),dark,cycle.y);
    color=mix(color,red,smoothstep(.11,.75,cycle.z)*.972);
    color+=stars*cycle.y*vec3(.9,.84,.73)*(1.-cycle.z);
    // Distant winter moon and the copper ring seen from the northern pass.
    vec3 sky_center=normalize(mix(vec3(-.46,.66,-1.),vec3(.30,.82,-1.),cycle.z));
    float r=length(ray-sky_center);
    vec3 moon=mix(vec3(.84,.946,1.),vec3(1.,.51,.21),cycle.z);
    float opacity=max(cycle.y*.91,cycle.z*cycle.z);
    color+=moon*max(0.,.19-r)*1.33*opacity;
    if(r<.066){
        vec3 sun=mix(moon,vec3(.088,.047,.102),step(r,.060)*cycle.z);
        color=mix(color,sun,opacity);
    }
    if(cycle.w>.5){color=vec3(.024,.016,.057);}
    COLOR=color;
}
