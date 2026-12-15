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
#include "foothills.gdshaderinc"
uniform vec2 parallax;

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
    float slide=dot(parallax,vec2(ray.z,-ray.x));
    vec4 line=(texture(ridges,vec2(u+slide,.5))-vec4(.0,.0,.0,.24))/1.84;
    float distant=texture(ridges,vec2(u+.49*slide,.5)).r/1.84-.034;
    float mid=texture(ridges,vec2(u+.74*slide,.5)).g/1.84;
    float near_line=(texture(ridges,vec2(u+1.22*slide,.5)).a-.24)/1.84;
    float c=texture(heavens,vec2(fract(p.x+drift),p.y)).r;
    float silk=texture(heavens,vec2(fract(p.x-drift*1.75),p.y)).b;
    c=mix(c,high_cloud.r*.855,crown);
    silk=mix(silk,.656*wisp,crown);
    float roof=ceil(smoothstep(-.13,1.01,v)*12.)/12.;
    // Silver ceiling over a warm slit in the cloud deck. Bright gold
    // survives in the cloud edges and the visible shaft of sunlight.
    vec3 day=mix(vec3(.799,.784,.661),vec3(.193,.276,.369),sqrt(roof));
    day=mix(day,vec3(.362,.469,.532),.25*smoothstep(.063,.307,v));
    float fringe=smoothstep(.612,.837,c)+step(.639,silk)*.156;
    vec3 noon=mix(vec3(.218,.297,.355),vec3(.582,.587,.547),smoothstep(.147,.77,c));
    noon=mix(noon,vec3(.925,.811,.603),fringe*.737);
    noon=mix(noon,vec3(.955,.521,.34),sunset*step(.31,c)*(1.-step(.67,c))*.763);
    day=mix(day,vec3(.961,.471,.27)*(.94-roof*.653)+vec3(.012,.052,.131),sunset*.86);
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
    vec3 rays=mix(vec3(1.,.716,.343),vec3(.952,.102,.159),night);
    color+=rays*max(0.,.62-r)*(.294-.144*night);
    color+=rays*max(.0,.224-r)*(.79+.38*sunset);
    color=mix(color,vec3(1.,.776,.529),.483*(1.-night)*(1.-smoothstep(.02,.22,r)));
    vec2 star=normalize(ray.xy-beacon.xy+vec2(.001));
    float cast=.57*sin(star.x*37.+star.y*41.)+.43*sin(star.x*92.-star.y*23.);
    color+=vec3(.065,.048,.031)*smoothstep(.15,.94,cast)*(1.-smoothstep(.051,.381,r))*(1.-night);
    if(r<disc){
        vec2 cell=floor((ray.xy-beacon.xy)*248.);
        float sea=.54*noise2(floor(cell*.22))+.38*noise2(cell)+.092*noise2(floor(cell*.6));
        vec3 moon=mix(vec3(1.,.207,.359),vec3(1.,.696,.534),smoothstep(-.107,.09,beacon.y-ray.y+sea*.034));
        moon*=1.-step(.676,sea)*.148;
        moon+=step(disc-.007,r)*vec3(.22,.231,.093);
        color=mix(vec3(1.,.906,.671),moon,night);
    }
    vec3 ice_ink=mix(vec3(.859,.728,.567),vec3(.252,.326,.616),night);
    color=mix(color,ice_ink,silk*(.38-.16*crown));
    // Ink four angular ridgelines in back-to-front order. The first
    // carries snow cornices, the last two break into ranks of firs.
    if(v<max(max(distant,mid),max(line.b,near_line))){
        float u0=u+slide*.49;
        vec3 mist=mix(vec3(.468,.54,.553),vec3(.128,.167,.262),night);
        if(v<distant){
            vec2 sample_face=vec2(fract(u0*3.+.73),.74-v*1.17);
            float stratum=texture(zenith,sample_face).g-.547;
            float ledge=(.341-v)*.106+.009*stratum;
            float l=texture(ridges,vec2(u0+ledge-.004,.5)).r;
            float h=texture(ridges,vec2(u0+ledge+.004,.5)).r;
            float glint=smoothstep(-.068,.063,h-l+stratum*.095);
            float top=1.-smoothstep(.041,.134,distant-v);
            float snow=smoothstep(.234,.369,v+glint*.061+.043*stratum)*step(.38,top*glint);
            vec3 rock=mix(vec3(.301,.389,.447),vec3(.576,.583,.572),glint*.637);
            rock=mix(rock,vec3(.803,.756,.664),snow*.76);
            color=mix(mist,rock,smoothstep(.0,.278,v)*(.627-.54*night));
        }
        if(v<mid)color=mix(mist,mix(vec3(.231,.296,.37),vec3(.067,.09,.182),night),.311+.264*smoothstep(.02,.213,v));
        if(v<line.b)color=mix(mist,mix(vec3(.171,.247,.298),vec3(.052,.069,.136),night),.62-.228*smoothstep(.0,.147,line.b-v));
        if(v<near_line)color=mix(mist,mix(vec3(.136,.213,.246),vec3(.052,.066,.133),night),.651*smoothstep(-.169,.068,v));
        color+=vec3(.181,.113,.066)*max(.0,1.-r*1.91)*(1.-night);
        color=mix(color,vec3(.532,.337,.309),sunset*.478);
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
    vec3 wet=mix(vec3(.139,.197,.273),vec3(.566,.633,.629),rain_cloud);
    wet+=vec3(.1,.111,.127)*weather.y;
    wet=mix(wet,mix(vec3(.314,.211,.297),vec3(1.,.677,.32),rain_cloud),weather.z*.931);
    wet*=mix(vec3(1.),vec3(.25,.29,.44),night);
    color=mix(color,wet,weather.w*(.61+.29*rain_cloud));
    color=mix(color,eclipse,veil);
    float look=smoothstep(11.,37.,range_eye.z)*(1.-smoothstep(.011,.104,v));
    if(look>.0)color=mix(color,low_ranges(ray,night,sunset,weather.w,veil),look);
    if(cycle.w>.5)color=vec3(.024,.016,.057);
    COLOR=color;
}
