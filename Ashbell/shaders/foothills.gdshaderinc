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
    vec3 air=mix(vec3(.459,.742,.896),vec3(.083,.154,.336),night);
    vec3 pine=mix(vec3(.063,.287,.258),vec3(.017,.061,.099),night);
    vec3 shelf=mix(vec3(.133,.413,.614),vec3(.041,.089,.174),night);
    air=mix(air,vec3(1.,.567,.212),dusk*.874);
    shelf=mix(shelf,vec3(.726,.282,.237),dusk*.793);
    pine=mix(pine,vec3(.264,.073,.192),dusk*.781);
    vec3 tone=air;
    if(v<far_belt){
        float lit=smoothstep(-.018,.131,a.b-slope);
        tone=mix(air,shelf,.863-lit*.396-.147*step(.186,tips));
        tone=mix(tone,air,.186*smoothstep(.0,.122,far_belt-v));
    }
    if(v<wood){
        float light=smoothstep(-.019,.112,lay-b.a+tips*.231);
        tone=mix(shelf,pine,.53-.41*light);
        tone=mix(tone,air,.133*smoothstep(.015,.12,wood-v));
    }
    if(v<holt){
        float light=smoothstep(-.021,.151,tips-.831*c.b+lay*.167);
        tone=mix(pine,shelf,.086+.372*light);
        tone+=vec3(.017,.066,.012)*light*(1.-night)*(1.-dusk);
    }
    tone=mix(tone,air,.29*cloud);
    return mix(tone,vec3(.266,.104,.18),dark*.808);
}
