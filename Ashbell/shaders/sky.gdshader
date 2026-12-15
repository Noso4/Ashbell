shader_type sky;
render_mode disable_fog;

// Three registered woodcuts. R = the lit faces of cloud banks, G = layered
// foothills, B = independently drifting filaments that transit the moon.
uniform sampler2D heavens : filter_nearest,repeat_disable;
uniform sampler2D zenith : filter_nearest,repeat_disable;
uniform sampler2D storm : source_color,filter_nearest,repeat_disable;
uniform vec4 cycle;
uniform float sunset;
uniform vec4 weather;

float noise2(vec2 p){
    vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    a+=dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}
void sky(){
    vec3 ray=EYEDIR;
    // Longitude is undefined straight up. Turn off the cylindrical plates
    // before their last row, then cover the pole with a planar ceiling.
    float u=length(ray.xz)<.001 ? .0 : atan(ray.x,-ray.z)/6.2831853;
    float v=asin(clamp(ray.y,-1.,1.));
    float night=cycle.y;
    float drift=floor(1536.*sin(floor(cycle.x)*.009)*.018)/1536.;
    float veil=smoothstep(.07,.87,cycle.z);
    vec2 p=vec2(u+.5,(256.-v*244.46)/304.);
    float crown=smoothstep(.69,1.012,v);
    vec2 disc_uv=ray.xz/(1.+max(ray.y,0.));
    vec2 cup=vec2(.5)+disc_uv*.931;
    vec3 high_cloud=texture(zenith,cup+vec2(drift,drift*.41)).rgb;
    float wisp=high_cloud.g;
    float hill=texture(heavens,p).g*(1.-crown);
    hill=max(hill,.091*(1.-smoothstep(-.236,-.054,v)));
    float c=texture(heavens,vec2(fract(p.x+drift),p.y)).r;
    float silk=texture(heavens,vec2(fract(p.x-drift*1.75),p.y)).b;
    c=mix(c,high_cloud.r*.855,crown);
    silk=mix(silk,.656*wisp,crown);
    float roof=ceil(smoothstep(-.13,1.01,v)*12.)/12.;
    vec3 day=mix(vec3(.87,.963,.978),vec3(.075,.419,.899),sqrt(roof));
    day=mix(day,vec3(.189,.637,.941),.49*step(.07,v)*(1.-step(.44,v)));
    // Separate the low, cool edge from the broad lit side and its pale rim.
    vec3 noon=c>.82?vec3(.993,.987,.869):(c>.574?vec3(.828,.916,.906):vec3(.577,.821,.953));
    if(c<.326)noon=vec3(.346,.626,.824);
    noon=mix(noon,vec3(1.,.71,.66),sunset*step(.31,c)*(1.-step(.67,c)));
    day=mix(day,vec3(.965,.412,.25)*(.96-roof*.58)+vec3(.015,.013,.219),sunset*.89);
    vec3 indigo=mix(vec3(.309,.275,.609),vec3(.119,.169,.39),smoothstep(.015,.44,roof));
    indigo=mix(indigo,vec3(.027,.026,.118),smoothstep(.24,.985,roof));
    vec3 nights=mix(vec3(.072,.054,.19),vec3(.246,.242,.531),floor(smoothstep(.14,.919,c)*5.+.28)*.2);
    nights+=vec3(.114,.157,.21)*smoothstep(.775,.96,c);
    vec3 air=mix(day,indigo,night);
    vec3 billow=mix(noon*mix(vec3(1.),vec3(1.,.63,.57),sunset*.83),nights,night);
    vec3 color=mix(air,billow,smoothstep(.05,.204,c));
    color+=vec3(.076,.055,.029)*(1.-night)*max(0.,.62-abs(v-.16))*(1.-roof*.69);
    // Sparse stars in two sizes, fixed to the sky, absent behind opaque banks.
    // A stereographic lattice has finite, uniform-sized stars at the pole.
    vec2 arc=disc_uv*407.;
    float dust=noise2(floor(arc));
    float stars=step(.996,dust)*(.64+.26*cos(.71*floor(cycle.x)+38.*dust+floor(arc.x)));
    stars+=step(.9985,noise2(floor(.633*arc)));
    color+=stars*night*(1.-smoothstep(.015,.31,c))*smoothstep(.085,.41,v)*vec3(.884,.922,1.);
    // The break above the citadel looks north-west; the lake picks up this same azimuth.
    vec3 beacon=normalize(mix(vec3(-.218,.325,-1.),vec3(.244,.533,-1.),veil));
    float r=length(ray-beacon);
    float disc=mix(.044,.104,night);
    vec3 rays=mix(vec3(1.,.608,.297),vec3(.952,.102,.159),night);
    color+=rays*max(0.,.62-r)*(.294-.144*night);
    color+=rays*max(.0,.224-r)*(.79+.38*sunset);
    color=mix(color,vec3(1.,.764,.559),.46*(1.-night)*(1.-smoothstep(.02,.22,r)));
    if(r<disc){
        vec2 cell=floor((ray.xy-beacon.xy)*248.);
        float sea=.54*noise2(floor(cell*.22))+.38*noise2(cell)+.092*noise2(floor(cell*.6));
        vec3 moon=mix(vec3(1.,.207,.359),vec3(1.,.696,.534),smoothstep(-.107,.09,beacon.y-ray.y+sea*.034));
        moon*=1.-step(.676,sea)*.148;
        moon+=step(disc-.007,r)*vec3(.22,.231,.093);
        color=mix(vec3(1.,1.,.96),moon,night);
    }
    vec3 ice_ink=mix(vec3(.923,.802,.864),vec3(.252,.326,.616),night);
    color=mix(color,ice_ink,silk*(.38-.16*crown));
    if(hill>.055){
        vec3 peak=mix(vec3(.158,.282,.416),vec3(.541,.847,.878),hill);
        color=mix(peak,vec3(.028,.029,.106)+vec3(.194,.211,.39)*hill*hill,night);
    }
    vec2 fire=vec2(abs(fract(u+.185+drift)*2.-1.),clamp(.956-v*.82,.0,1.));
    vec3 eclipse=texture(storm,fire).rgb*vec3(1.075,.79,.836);
    vec3 canopy=mix(vec3(.054,.042,.138),vec3(.317,.05,.156),smoothstep(.18,.678,high_cloud.b));
    canopy+=vec3(.512,.119,.076)*smoothstep(.618,.912,high_cloud.b);
    canopy+=stars*vec3(1.,.75,.47)*.78*(1.-smoothstep(.53,.77,high_cloud.b));
    eclipse=mix(eclipse,canopy,crown);
    if(r<.093)eclipse=r<.085?vec3(.041,.026,.098):vec3(1.,.684,.283);
    eclipse+=max(.0,.214-r)*vec3(.85,.184,.071);
    float rain_cloud=clamp(.233+.461*c+.23*silk+.232*(1.-roof),.0,1.);
    vec3 wet=mix(vec3(.193,.246,.36),vec3(.661,.738,.799),rain_cloud);
    wet+=vec3(.1,.111,.127)*weather.y;
    wet=mix(wet,mix(vec3(.314,.211,.297),vec3(1.,.677,.32),rain_cloud),weather.z*.931);
    wet*=mix(vec3(1.),vec3(.25,.29,.44),night);
    color=mix(color,wet,weather.w*(.61+.29*rain_cloud));
    color=mix(color,eclipse,veil);
    if(cycle.w>.5)color=vec3(.024,.016,.057);
    COLOR=color;
}
