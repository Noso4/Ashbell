// The same distant, seeded woodcut on both sides of the far water plane.
// When looking down from a summit the *bottom* of the sky is visible;
// a constant fog colour there would turn the view into a set of stripes.
uniform sampler2D ridges : filter_nearest, repeat_enable;
uniform vec3 range_eye;

// From a summit the distant ground starts BELOW the third skyline,
// not in a horizontal window of blue sky above the trees.
float low_mask(float slope){
    float depth=clamp(range_eye.z-6.,.0,111.);
    return smoothstep(11.,34.,range_eye.z)*(1.-smoothstep(-.034,.077,slope+.00116*depth));
}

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
    float far_belt=(a.b-.134)*.436+.058-altitude*.00123;
    float wood=(b.a-.303)*.38+(b.g-.302)*.277+.023-altitude*.00178;
    float holt=(c.b-.188)*.324+(c.r-.519)*.104+(.01-.00278*altitude);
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
    vec3 tone=mix(shelf,air,.274);
    if(v<far_belt){
        float lit=smoothstep(-.018,.131,a.b-slope);
        tone=mix(air,shelf,.914-lit*.133+.065*step(.186,tips));
        tone=mix(tone,air,.078*smoothstep(.0,.122,far_belt-v));
    }
    if(v<wood){
        float light=smoothstep(-.019,.112,lay-b.a+tips*.231);
        tone=mix(shelf,pine,.53-.41*light);
        tone=mix(tone,air,.133*smoothstep(.015,.12,wood-v));
    }
    if(v<holt){
        // Oblique bands split up the lower skirts. This is an extension
        // of the painted range under the real valley, not a vertical smear.
        vec4 cut=textureLod(ridges,vec2(close+v*.417+.086,.5),.0);
        float fold=cut.r*.381+cut.g*.227+.593*lay+tips*.31;
        float lit=smoothstep(.297,.81,fold);
        float low=smoothstep(.041,.177,holt-v);
        tone=mix(pine,shelf,.108+.247*lit);
        tone+=vec3(.052,.104,.033)*lit*(1.-night)*(1.-dusk);
        tone=mix(tone,pine,.743*low);
    }
    // Counter-running folds carry the canopy all the way down past
    // the horizon, including on a flight above the playable mountains.
    vec4 seam=textureLod(ridges,vec2(close+v*.274+lay*.016,.5),.0);
    float spur=step(.52,.43*seam.r+.37*seam.g+.84*tips+.37*lay);
    tone=mix(tone,air,.138*cloud);
    tone=(tone*vec3(.487,.642,.76)+vec3(.026,.028,.081))*(.79+.26*spur+.145*step(.46,seam.g));
    return mix(tone,vec3(.117,.034,.14)+.277*tone,dark*.81);
}
