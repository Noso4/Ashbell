// The same distant, seeded woodcut on both sides of the far water plane.
// When looking down from a summit the *bottom* of the sky is visible;
// a constant fog colour there would turn the view into a set of stripes.
uniform sampler2D ridges : filter_nearest, repeat_enable;
uniform vec3 range_eye;

vec3 low_ranges(vec3 ray, float night, float dusk, float cloud, float dark){
    float u=length(ray.xz)<.001?.0:atan(ray.x,-ray.z)/6.2831853;
    float altitude=max(.0,range_eye.z-5.);
    float move=dot(range_eye.xy,vec2(ray.z,-ray.x));
    float wide=u+move*1.42;
    float close=u+move*1.82;
    vec4 a=textureLod(ridges,vec2(wide+.451,.5),.0);
    vec4 b=textureLod(ridges,vec2(close+.708,.5),.0);
    vec4 c=textureLod(ridges,vec2(close+move*.315+.136,.5),.0);
    float v=ray.y;
    float far_belt=(a.b-.103)*.62+.017-altitude*.00086;
    float wood=(b.a-.231)*.376+(b.g-.307)*.411-altitude*.00157;
    float holt=(c.b-.116)*.423+(c.r-.512)*.213-altitude*.00254;
    // Raking light catches the spurs; blue vapour sits between them.
    float slope=textureLod(ridges,vec2(wide+.442+v*.096,.5),.0).b;
    float lay=textureLod(ridges,vec2(close+.703-v*.051,.5),.0).a;
    float tips=textureLod(ridges,vec2(close*3.+v*.13,.5),.0).b;
    vec3 air=mix(vec3(.459,.536,.565),vec3(.103,.149,.254),night);
    vec3 pine=mix(vec3(.148,.256,.257),vec3(.032,.054,.092),night);
    vec3 shelf=mix(vec3(.339,.409,.449),vec3(.044,.071,.153),night);
    vec3 tone=air;
    if(v<far_belt){
        float lit=smoothstep(.02,.141,a.b-slope);
        tone=mix(air,shelf,.73-lit*.349+.116*step(.126,tips));
        tone=mix(tone,air,.273*smoothstep(.0,.122,far_belt-v));
    }
    if(v<wood){
        float light=smoothstep(-.019,.103,lay-b.a+tips*.23);
        tone=mix(shelf,pine,.663-.352*light);
        tone=mix(tone,air,.044+.136*smoothstep(.015,.12,wood-v));
    }
    if(v<holt){
        tone=mix(pine,shelf,.033+.281*smoothstep(.156,.307,tips+lay*.28));
        tone=mix(tone,air,.041+.13*smoothstep(.0,.171,holt-v));
    }
    tone=mix(tone,air,.417*cloud);
    tone=mix(tone,vec3(.568,.359,.324),dusk*.452);
    return mix(tone,vec3(.266,.104,.18),dark*.808);
}
