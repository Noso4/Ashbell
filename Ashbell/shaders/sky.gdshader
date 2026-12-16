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
#include "press.gdshaderinc"
#include "foothills.gdshaderinc"
uniform vec2 parallax;
uniform vec3 march;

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
    vec2 p=vec2(u+.5+march.x,(256.-v*244.46)/304.);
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
    float descent=max(.0,range_eye.z-7.);
    distant-=.00036*descent;
    mid-=.00073*descent;
    line.b-=.00142*descent;
    near_line-=.00208*descent;
    float c=texture(heavens,vec2(fract(p.x+drift),p.y)).r;
    float silk=texture(heavens,vec2(fract(p.x-drift*1.75),p.y)).b;
    c=mix(c,high_cloud.r*.855,crown);
    c=clamp(c+(march.z-.55)*.237*step(.00001,march.x)*(1.-crown),.0,1.);
    silk=mix(silk,.656*wisp,crown);
    float roof=ceil(smoothstep(-.13,1.01,v)*12.)/12.;
    // Luminous air at the skyline; colder and more saturated towards the
    // zenith. The same warm break lights cirrus and the far ice field.
    vec3 day=mix(vec3(.986,.91,.659),vec3(.114,.364,.689),sqrt(roof));
    day=mix(day,vec3(.293,.652,.822),.39*smoothstep(.08,.407,v));
    float fringe=smoothstep(.612,.837,c)+step(.639,silk)*.156;
    vec3 noon=mix(vec3(.218,.396,.602),vec3(.871,.863,.774),smoothstep(.176,.767,c));
    noon=mix(noon,vec3(1.,.879,.623),fringe*.844);
    noon=mix(noon,vec3(.955,.521,.34),sunset*step(.31,c)*(1.-step(.67,c))*.763);
    day=mix(day,vec3(1.,.569,.193)*(1.217-roof*.813)+vec3(.023,.058,.152),sunset);
    if(march.x>.0){
        vec3 tone=march.y<.5?vec3(.213,.68,.721):(march.y<1.5?vec3(.346,.61,.86):(march.y<2.5?vec3(.483,.437,.716):vec3(.943,.627,.37)));
        day=mix(day,tone,.262*(1.-sunset));
        noon=mix(noon,tone,.217*(1.-sunset)*(1.-fringe));
    }
    vec3 indigo=mix(vec3(.309,.275,.609),vec3(.119,.169,.39),smoothstep(.015,.44,roof));
    indigo=mix(indigo,vec3(.027,.026,.118),smoothstep(.24,.985,roof));
    vec3 nights=mix(vec3(.072,.054,.19),vec3(.246,.242,.531),floor(smoothstep(.14,.919,c)*5.+.28)*.2);
    nights+=vec3(.114,.157,.21)*smoothstep(.775,.96,c);
    vec3 air=mix(day,indigo,night);
    vec3 billow=mix(noon*mix(vec3(1.),vec3(1.,.63,.57),sunset*.83),nights,night);
    vec3 color=mix(air,billow,smoothstep(.05,.204,c));
    color+=vec3(.076,.055,.029)*(1.-night)*max(0.,.62-abs(v-.16))*(1.-roof*.69);
    if(press==0){
        color+=vec3(.101,.021,-.077)*(dials.y-.5)*(1.-night)*smoothstep(.29,.68,c);
    }else if(press==1){
        float bank=stair(smoothstep(.154,.754,c+.107*silk),dials.x);
        vec3 clouds=mix(vec3(.339,.421,.651),vec3(1.,.568,.394),bank);
        clouds=mix(clouds,vec3(1.,.914,.758),step(.79,bank));
        clouds=mix(clouds,vec3(.127,.099,.268)+vec3(.256,.178,.346)*bank,night);
        vec3 raysky=mix(vec3(.741,.49,.552),vec3(.144,.271,.532),stair(sqrt(roof),9.));
        raysky=mix(raysky,vec3(.044,.027,.118),night);
        color=mix(color,mix(raysky,clouds,step(.187,c)),.68);
    }else if(press==2){
        color=poster(color,dials.x+2.);
    }else{
        color=mix(color,poster(color,dials.x+1.),.71);
        color=vec3(value_of(color))+(color-value_of(color))*1.23;
    }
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
    vec3 ice_ink=mix(vec3(.901,.817,.612),vec3(.252,.326,.616),night);
    color=mix(color,ice_ink,silk*(.38-.16*crown));
    // Ink four angular ridgelines in back-to-front order. The first
    // carries snow cornices, the last two break into ranks of firs.
    if(v<max(max(distant,mid),max(line.b,near_line))){
        float u0=u+slide*.49;
        // Keep ridges in separate hue and value families. Extra shoulders
        // are sampled at an oblique angle so that their sunny faces run
        // down from the notches, rather than tracing a horizontal band.
        vec3 cold=mix(vec3(.473,.704,.84),vec3(.136,.193,.339),night);
        vec3 shoulder=mix(vec3(.177,.461,.671),vec3(.083,.133,.246),night);
        vec3 wood=mix(vec3(.074,.343,.379),vec3(.038,.079,.152),night);
        vec3 spur=mix(vec3(.051,.202,.233),vec3(.026,.061,.108),night);
        vec3 firelight=vec3(1.,.629,.221);
        cold=mix(cold,firelight,sunset*.847);
        shoulder=mix(shoulder,vec3(.788,.29,.216),sunset*.834);
        wood=mix(wood,vec3(.551,.139,.207),sunset*.825);
        spur=mix(spur,vec3(.209,.079,.191),sunset*.865);
        float broken=texture(zenith,vec2(fract(u0*4.+.73),.762-v*1.29)).g-.483;
        float warm=smoothstep(.63,1.,max(.0,1.-.813*r))*(1.-night);
        if(v<distant){
            float cut=distant-v;
            vec2 ore=texture(zenith,vec2(fract(u0*12.+v*.41),fract(.89-v*3.31))).rg;
            float crevice=.48*ore.r+.52*ore.g;
            float ledge=(.36-v)*.082+.018*broken+.009*(crevice-.51);
            float l=texture(ridges,vec2(u0+ledge-.004,.5)).r;
            float h=texture(ridges,vec2(u0+ledge+.004,.5)).r;
            float glint=smoothstep(-.061,.079,h-l+broken*.116+.081*(crevice-.466));
            float cornice=smoothstep(.239,.363,v+.066*glint+.042*broken);
            float snow=cornice*step(.234,(1.-smoothstep(.02,.122,cut))*glint+broken*.318);
            float talus=.139*step(.47,crevice)+.127*step(.619,ore.r);
            color=mix(shoulder,cold,.114+.705*glint+talus);
            if(h-l<-.051)color=mix(color,wood,.16+.291*step(.39,crevice));
            color=mix(color,mix(vec3(.93,.912,.769),firelight,sunset*.648),snow*(1.-night));
            color=mix(color,cold,.219*smoothstep(.0,.087,cut));
            color+=vec3(.184,.068,.012)*warm;
        }
        if(v<mid){
            float spur_line=texture(ridges,vec2(u+slide*.74+.012-v*.084,.5)).g/1.84;
            float notch=step(v+.063*broken,spur_line-.028-.00073*descent);
            color=mix(shoulder,cold,.172*smoothstep(.024,.124,mid-v)+.284*notch);
            color+=vec3(.142,.081,.019)*warm;
        }
        if(v<line.b){
            float pine=texture(ridges,vec2(u+slide+.017,.5)).b*.54;
            float lee=step(v+.028*broken,pine-.068);
            color=mix(wood,shoulder,.203+.201*lee);
        }
        if(v<near_line){
            float hollow=texture(ridges,vec2(u+1.22*slide-.031,.5)).a;
            color=mix(spur,wood,.169+.361*smoothstep(.21,.38,hollow-v+.024*broken));
        }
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
    float look=low_mask(ray.y);
    // The sun never burns through this lid. Fold the cloud brush into
    // midnight blue, wine and a narrow seam of molten copper. Mountains
    // have four distinct inks under the lid, even in heavy weather.
    float tint=clamp(.566*c+.244*silk+.241*high_cloud.r,.0,1.);
    float lid=stair(smoothstep(.216,.836,tint),8.);
    vec3 low=mix(vec3(.266,.152,.283),vec3(.087,.226,.326),march.z);
    low=mix(low,vec3(.418,.121,.177),sunset);
    vec3 deep=mix(low,vec3(.019,.026,.101),smoothstep(.018,.914,v));
    vec3 cloud=mix(vec3(.043,.048,.139),vec3(.233,.191,.358),lid);
    cloud=mix(cloud,vec3(.536,.231,.16),smoothstep(.76,.96,lid)*(.62+.31*sunset));
    vec3 umbra=mix(deep,cloud,smoothstep(.051,.287,c));
    umbra=mix(umbra,umbra*vec3(.43,.489,.767),night);
    umbra+=color*vec3(.091,.122,.163);
    umbra+=vec3(.44,.114,.052)*smoothstep(.73,.95,tint)*(1.-night);
    umbra+=vec3(.465,.541,.779)*stars*(.233+.669*night)*(1.-smoothstep(.035,.32,c))*smoothstep(.124,.461,v);
    umbra+=mix(vec3(.592,.163,.021),vec3(.471,.052,.093),night)*(1.-smoothstep(.04,.297,r));
    if(r<disc)umbra=color*vec3(.734,.533,.526);
    umbra=mix(umbra,eclipse*vec3(.634,.357,.61),veil*.897);
    float highest=max(max(distant,mid),max(line.b,near_line));
    if(v<highest){
        vec4 vein=texture(zenith,vec2(fract(u*11.+v*.7),fract(.899-v*3.87)));
        vec4 vein2=texture(ridges,vec2(u+.711*slide+v*.139+.017*vein.r,.5));
        float ledge=.51*vein.r+.437*vein.g+.237*vein2.g;
        float facet=step(.469,ledge)+step(.619,ledge)+step(.72,ledge);
        vec3 cobalt=mix(vec3(.159,.181,.419),vec3(.369,.213,.348),sunset);
        vec3 base=cobalt;
        if(v<mid)base=vec3(.093,.194,.357);
        if(v<line.b)base=vec3(.038,.162,.241);
        if(v<near_line)base=vec3(.026,.081,.161);
        float light=smoothstep(.479,.736,ledge+.157*vein2.r);
        base+=vec3(.129,.054,.062)*light;
        base*=.63+.173*facet+.244*light;
        float cut=highest-v;
        if(v>mid && cut<.042*(.62+vein.g) && ledge>.562)base+=vec3(.098,.143,.179);
        if(vein.b>.62 && cut>.019)base*=vec3(.641,.761,.833);
        umbra=base*mix(vec3(1.),vec3(.479,.476,.68),night);
        umbra+=color*vec3(.163,.16,.172);
        umbra=mix(umbra,umbra.bgr*vec3(.577,.34,.882)+.041,veil*.69);
        if(cut<.006 && ledge>.518)umbra+=vec3(.083,.066,.112);
    }
    color=umbra;
    if(look>.0)color=mix(color,low_ranges(ray,night,sunset,weather.w,veil),look);
    if(cycle.w>.5)color=vec3(.024,.016,.057);
    COLOR=color;
}
