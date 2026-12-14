shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, fog_disabled, shadows_disabled;

// Materials, heraldry, carved foliage, soft light, water and small cutouts share the sun cycle.
uniform sampler2D brush : filter_nearest_mipmap,repeat_enable;
uniform sampler2D leafinks : source_color,filter_nearest,repeat_disable;
uniform sampler2D tiles : source_color, filter_nearest_mipmap, repeat_disable;
uniform sampler2D field : filter_nearest, repeat_disable;
uniform sampler2D figures : source_color, filter_nearest_mipmap, repeat_disable;
uniform int mode=0;
uniform bool dyed=false;
uniform float tier_scale=1.;
varying float dye;
uniform float span;
uniform vec4 cycle;
uniform vec4 shine; // lantern, ward, cast, sundown
uniform sampler2D torches : filter_nearest,repeat_disable; // local light lists
uniform sampler2D wash : filter_nearest_mipmap,repeat_enable;
uniform vec4 motes[3];
uniform vec4 wake;

varying vec3 world;
varying float spread;
varying float center;
varying vec2 meta;
varying vec2 normal_plane;
varying float stipple;

float seed(vec2 p){
    vec3 b=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
    b+=dot(b,b.yzx+33.33);
    return fract((b.x+b.y)*b.z);
}
vec4 tile(float i,vec2 v){
    vec2 gradient=abs(dFdx(v))+abs(dFdy(v));
    float level=clamp(log2(max(.016,max(gradient.x,gradient.y))*64.)-.27,0.,3.);
    vec2 cell=vec2(mod(i,8.),floor(i*.125));
    return textureLod(tiles,(cell+clamp(fract(v),vec2(.001),vec2(.999)))*.125,level);
}

// Sightline to the *root*, not camera yaw. A pan in place cannot make a
// blade pivot. A little lean shows the tips in a view towards our feet.
vec2 rooted_side(vec3 at,vec3 eye,float angle){
    vec2 delta=at.xz-eye.xz;
    vec2 side=normalize(vec2(-delta.y,delta.x)+vec2(.0001,.0002));
    return side*cos(angle)+vec2(side.y,-side.x)*sin(angle);
}
void vertex(){
    vec3 p=VERTEX;
    spread=0.;
    if(mode==5||mode==6) spread=seed(floor(p.xz*1.7));
    center=0.;
    dye=0.;
    meta=UV2;
    normal_plane=vec2(0.);
    stipple=1.;
    if(mode==22){
        float tile_id=floor(INSTANCE_CUSTOM.r*64.+.49);
        vec3 root=MODEL_MATRIX[3].xyz;
        spread=seed(floor(root.xz*9.));
        center=1.-UV.y;
        meta=vec2(INSTANCE_CUSTOM.g,spread);
        // Taper whole clumps at a slightly different range per root. This
        // avoids a screen-door band across distant slopes. Fully retired
        // clumps collapse to one vertex and cost no fragment work.
        float range=distance(root,CAMERA_POSITION_WORLD)*tier_scale;
        float tips=1.-smoothstep(14.+spread*5.,23.+spread*10.,range);
        p=root;
        if(tips>0.){
            vec2 side=rooted_side(root,CAMERA_POSITION_WORLD,(spread-.5)*1.32);
            vec2 dx=side*length(MODEL_MATRIX[0].xz)*(UV.x-.5);
            float stalk=MODEL_MATRIX[1].y*center*tips;
            p.xz+=dx;
            p.y+=stalk+dot(dx,INSTANCE_CUSTOM.ba-.5);
            float gust=sin(floor(cycle.x*9.)*.19+p.x*.638+p.z*.48+spread*.43);
            p.xz+=vec2(.054,.017)*gust*center*center;
            p.xz+=vec2(side.y,-side.x)*stalk*(.18+.24*spread);
        }
        VERTEX=p;
        UV=(vec2(mod(tile_id,8.),floor(tile_id*.125))+mix(vec2(.016,.018),vec2(.984,.982),UV))/vec2(8.,6.);
    }
    if(mode==16){
        if(cycle.w<.5){
            float dist=tier_scale*distance(MODEL_MATRIX[3].xyz,CAMERA_POSITION_WORLD);
            float tier=INSTANCE_CUSTOM.b*4.;
            bool bush=INSTANCE_CUSTOM.a<.8;
            float mid=bush?smoothstep(11.52,14.48,dist):smoothstep(22.52,29.48,dist);
            float far=bush?smoothstep(31.55,36.45,dist):smoothstep(59.55,72.45,dist);
            // Positive intervals keep lower ranks of a coverage mask, negative the upper.
            if(tier<.5)stipple=1.-mid;
            else if(tier<1.5)stipple=-mid*(1.-far);
            else stipple=far;
        }
        spread=INSTANCE_CUSTOM.g;
        center=INSTANCE_CUSTOM.r*16.;
        normal_plane=mat2(normalize(MODEL_MATRIX[0].xz),normalize(MODEL_MATRIX[2].xz))*UV;
        if(UV2.x>.5){
            float beat=floor(cycle.x*9.)/9.;
            float sway=.041*sin(beat*1.47+p.z*.69+p.x*.54)+.023*cos(beat*2.15+p.z*.18+p.y*1.45);
            VERTEX.xz+=vec2(sway,sway*.37);
        }
    }
    if(mode==2||mode==5||mode==6||(mode>=8&&mode<=13)){
        vec2 off=UV2;
        if(dyed){
            dye=floor(.5*off.y+.25);
            off.y-=dye*2.;
        }
        center=off.y;
        if(mode>=8||mode==5){off*=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));}
        if(mode==5){
            float f=floor(mod(cycle.x*8.+14.*spread,4.));
            UV.x+=f*.125;
            off.y*=.99+.12*sin(cycle.x*12.+47.*spread);
            off.x+=off.y*.11*cos(8.*cycle.x+spread*54.);
        }
        if(mode==6){
            float wind=sin(8.*spread+floor(cycle.x*9.)*.195+.129*p.z+.25*p.x);
            off.x+=min(1.2,off.y)*wind*.058;
            if(off.y>2.)off.x+=off.y*.011*wind;
            vec2 side=rooted_side(p,CAMERA_POSITION_WORLD,(spread-.5)*1.28);
            p.xz+=side*off.x*1.184+vec2(side.y,-side.x)*off.y*(.18+.226*spread);
        }else p.xz+=normalize(INV_VIEW_MATRIX[0].xz)*off.x;
        p.y+=off.y;
        VERTEX=p;
    }
    world=p;
}

void fragment(){
    vec3 view_dir=world-CAMERA_POSITION_WORLD;
    float dist=length(view_dir);
    vec3 d=view_dir/max(.001,dist);
    float night=cycle.y;
    float gloom=cycle.z;
    float room=cycle.w;
    float lightness=1.;
    float emit=0.;
    float t=cycle.x;
    vec4 base=vec4(1.);
    // An ordered screen door at the *ink* resolution. All overlapping
    // blades share a rank: looking out of a bush never piles up opacity.
    if((mode==16 && meta.x>.5) || mode==6 || mode==22){
        vec2 xy=floor(FRAGCOORD.xy/(VIEWPORT_SIZE.x>600.?2.:1.));
        vec4 a=vec4(mod(xy,2.),mod(floor(xy*.5),2.));
        float rank=(8.*abs(a.x-a.y)+4.*a.y+2.*abs(a.z-a.w)+a.w+.5)/16.;
        float coverage=.124+.876*smoothstep(.09,mode==16?1.63:1.07,dist);
        if(rank>=coverage)discard;
    }
    float speckle=seed(floor(world.xz*7.));
    if(mode==0){
        // Paint in world coordinates. Broad islands of hue under short, broken
        // marks; only narrow patches of paving survive through the packed earth.
        vec3 broad=texture(wash,world.xz*.029).rgb;
        vec2 offset=(texture(wash,world.xz*.136).gr-.5)*1.22;
        vec3 data=texture(field,clamp((world.xz+offset)/span+.5,vec2(0.),vec2(1.))).rgb;
        vec2 plane=mat2(vec2(.837,.546),vec2(-.546,.837))*world.xz;
        vec3 stroke=texture(wash,plane*.0617).rgb;
        float cuts=floor((.57*stroke.r+.28*broad.g+.15*stroke.g)*8.)*.125;
        float dirt=.47*cuts+.288*broad.r+.242*stroke.g;
        float sunpatch=broad.r*.52+stroke.g*.32+cuts*.16;
        float warm=data.b+.11*(stroke.r-.5);
        float edge=data.r+stroke.g*.312+.23*stroke.r+speckle*.095;
        bool harbor=world.x< -132. && world.z>51. && world.z<112.;
        bool path=edge>.712;
        vec3 sod=mix(vec3(.087,.202,.151),vec3(.251,.397,.168),smoothstep(.225,.565,cuts));
        sod=mix(sod,vec3(.439,.518,.191),smoothstep(.49,.817,sunpatch));
        sod=mix(sod,vec3(.134,.258,.21),.62*(1.-smoothstep(.34,.72,data.g)));
        vec3 stubble=mix(vec3(.298,.185,.137),vec3(.676,.496,.213),cuts);
        sod=mix(sod,stubble,smoothstep(.343,.677,warm));
        sod*=vec3(.79,.925,1.02);
        vec3 soil=mix(vec3(.252,.092,.152),vec3(.581,.227,.197),smoothstep(.224,.644,dirt));
        soil=mix(soil,vec3(.711,.447,.299),smoothstep(.574,.751,dirt));
        vec3 paint=mix(sod,soil,(1.-smoothstep(.196,.296,broad.r+.134*(stroke.r-.42)))*.91);
        float beach=1.-smoothstep(.14,.72,world.y+stroke.g*.227);
        paint=mix(paint,mix(vec3(.151,.147,.185),vec3(.61,.414,.305),dirt),beach);
        if(path || harbor){
            bool village=abs(world.x)<27. && world.z>48. && world.z<103.;
            float slab=harbor?.94:(village?.61:.22);
            vec3 paving=tile(harbor?63.:(warm>.42?13.:1.),UV*.87+vec2(stroke.r*.036,broad.r*.043)).rgb;
            float broken=smoothstep(.44,.59,stroke.r*.352+broad.r*.3+data.r*.298+.166*(broad.g-.5));
            vec3 paving_tint=paving*vec3(.94,.874,.881);
            vec3 road=mix(soil,paving_tint,slab*broken);
            if(stroke.b>.15 && broad.g>.407)road=mix(road,vec3(.794,.657,.49)*stroke.b,.54);
            if(!harbor && edge<1.13 && broad.g+.24*stroke.g>.674)road=mix(road,sod,.72);
            float seam=harbor?1.:smoothstep(.711,.96,edge+stroke.b*.08);
            paint=mix(paint,road,seam);
        }else if(stroke.b>.31 && broad.r<.314){
            paint=mix(paint,vec3(.624,.446,.315)*stroke.b,.6);
        }
        // Flecks remain even where the glade opens or the grass goes out of view.
        if(!path && !harbor && stroke.b>.19 && warm<.43 && beach<.1){
            paint=mix(paint,paint*(stroke.b>.51?1.306:.589),.77);
        }
        base.rgb=paint*(.925+.153*floor(5.*stroke.g+.33)/5.);
        // Stencilled canopy shade instead of a plastic gradient on each triangle.
        float shade=clamp(data.g+.21*(stroke.r-.5)+.27*(broad.g-.53),.0,1.);
        lightness=(.69+.36*smoothstep(.41,.89,shade))*(.94+meta.x*.069);
        lightness*=.71+.31*smoothstep(-.18,.52,world.y);
    }else if(mode==22){
        base=texture(figures,UV);
        if(base.a<.43)discard;
        base.rgb*=vec3(.74,.906,.967);
        lightness=(.61+.424*smoothstep(.37,.913,meta.x))*(.773+.241*smoothstep(.12,.64,center)+.071*meta.y);
    }else if(mode==1){
        float k=floor(meta.x+.1);
        base=tile(k,UV);
        lightness=meta.y;
        if(k>=16.&&k<=19.){
            emit=clamp(dot(base.rgb,vec3(.62,.81,.28))-.23,0.,1.);
        }
        if(k==32.||k==33.||k==34.||k==41.)emit=.98;
        if(k==23.)lightness*=.71;
        if(k<=15.||k==29.||k==30.||k==26.||k==24.||k==25.){
            // Two scales of wear, anchored in the walls rather than in screen space.
            vec2 rect=vec2(world.x*1.03+world.z*.68,world.y-world.z*.39+world.x*.24);
            vec3 patina=texture(brush,rect*.196).rgb;
            float stain=texture(brush,vec2(world.x+world.z,world.y-world.z)*.059).b;
            float shadow=smoothstep(.23,.74,stain+.23*(patina.r-.5));
            base.rgb*=(.81+.34*shadow+.294*(patina.b-.42));
            base.rgb=mix(base.rgb,base.rgb*vec3(.69,.91,1.11),.32*(1.-shadow));
            if(k==4.)base.rgb+=vec3(.034,.024,.008)*step(.66,patina.r);
            if((k==3.||k==2.||k==30.) && patina.r+stain<.613){base.rgb*=vec3(.71,.95,.87);}
        }
        if(k==11.){
            float moss=seed(floor(world.xy*.47)+floor(world.z*.71));
            float shade=seed(floor(world.xz*.19+world.y*.04));
            float belt=smoothstep(.24,.74,moss*.54+shade*.53+.36-world.y*.023);
            base.rgb=mix(base.rgb,vec3(.131,.254,.182)*(.83+shade*.58),belt*.63);
        }
        if(k==3.||k==8.){
            lightness*=mix(1.,.71,clamp(.69*gloom+.54*smoothstep(25.,124.,dist),0.,1.));
        }
    }else if(mode==16){
        if(abs(stipple)<.999){
            float rank=fract(dot(floor(FRAGCOORD.xy),vec2(.754877666,.56984029)));
            if(stipple>0.?rank>=stipple:rank<1.+stipple)discard;
        }
        if(meta.x<.5){
            // Knots and long, broken bark furrows on the twisted limb, not its projection.
            base=tile(40.,UV);
            float moss=texture(brush,world.xz*.412-world.y*.27).b;
            lightness=meta.y*(.84+.28*spread);
            if(moss>.764 && meta.y>.77){base.rgb=mix(base.rgb,vec3(.33,.39,.16),.65);}
        }else{
            bool fir=meta.x>1.5&&meta.x<2.5;
            bool hedge=meta.x>2.5;
            // Lobed volume; brush coordinates stay fixed to the branch as it sways.
            vec2 slope=vec2(world.x+.32*world.z, -world.y+.28*world.z);
            vec2 slope2=vec2(world.z-.26*world.y, -.683*world.x-world.y);
            float brush_lod=clamp(log2(max(.01,dist*(hedge?.134:.061))),0.,2.85);
            vec3 marks=textureLod(brush,slope*(hedge?.51:.227),brush_lod).rgb;
            vec3 highlights=textureLod(brush,slope2*(hedge?.73:.357),brush_lod+.2).rgb;
            float cut=marks.g*.61+highlights.g*.39;
            vec3 ln=vec3(normal_plane.x,meta.y,normal_plane.y);
            float edge=abs(dot(ln,d));
            float fuzzy=1.-smoothstep(.09,.72,edge);
            if(cut<.304+fuzzy*.238+(fir?.04:.0)-.09*smoothstep(23.,60.,dist))discard;
            float v=.216 +.433*meta.y+.294*(-ln.x-.24*ln.z);
            v+=.88*(marks.r-.51)+.47*(highlights.r-.51)+.264*(marks.b-.51)+.085*spread;
            if(fir)v+=.014;
            if(hedge)v+=.062;
            float level=clamp(floor(v*11.+.31),.0,11.);
            base=texture(leafinks,vec2((level+.5)/12.,(floor(center+.5)+.5)/10.));
            if(center>7.6 && highlights.g>.646 && marks.g>.641){
                base.rgb=marks.r>.59?vec3(1.,.719,.47):mix(vec3(.543,.084,.167),vec3(.983,.262,.287),step(.44,marks.r));
            }
            lightness=1.02;
        }
    }else if(mode==17){
        if(meta.x<1.5){
            base=texture(figures,UV);
            if(base.a<.51)base=vec4(.153,.252,.307,1.);
        }else{base=tile(43.,UV*vec2(17.,12.));}
        lightness=meta.y*1.21;
    }else if(mode==3){
        // Parallel, broken ripples and a narrow trail below the sun / garnet moon.
        float time=floor(t*9.)/9.;
        vec2 cell=floor(world.xz*vec2(1.64,9.68));
        float wave=cell.y;
        float f=seed(cell+floor(vec2(.43*time+sin(wave),1.48*time+sin(cell.x))));
        // Near the eye break broad reflections into shorter strokes rather
        // than magnifying one distant highlight into a giant rectangle.
        vec2 here=floor(world.xz*vec2(8.6,34.));
        float foam_seed=seed(here+floor(vec2(1.5*time,2.1*time)));
        float ripple=seed(vec2(floor((here.x+sin(here.y*.23)*3.)*.64),floor(here.y*.5-time*2.)));
        f=mix(f,.31*f+.21*foam_seed+.48*ripple,1.-smoothstep(.96,6.33,dist));
        float lake=sin(world.x*.36+world.z*.992+.85*time)*.16;
        float gloom_band=clamp(.53+lake+.43*f+d.y*.38,0.,1.);
        vec3 low=mix(vec3(.043,.119,.254),vec3(.058,.37,.48),gloom_band);
        vec3 high=mix(vec3(.291,.26,.514),vec3(.99,.65,.64),gloom_band);
        float far=smoothstep(-.54,.06,d.y+f*.108+lake*.1);
        base.rgb=mix(low,high,far*.86);
        float glint=abs(dot(normalize(d.xz),vec2(.97705,-.213)));
        float sunpath=(1.-smoothstep(.002,.111,glint))*step(.234,-d.z);
        base.rgb*=1.+.13*step(.754,f);
        base.rgb=mix(base.rgb,vec3(.085,.113,.364)*(.71+f*.52),night*.53);
        base.rgb+=mix(vec3(.539,.31,.27),vec3(.978,.197,.284),night)*sunpath*(.48+f*.6);
        if(f>.986 || (sunpath>.05 && f>1.-sunpath*.649)){
            base.rgb+=mix(vec3(1.,.94,.869),vec3(1.,.399,.447),night)*(.31+.76*sunpath);
            emit=.648;
        }
        if(wake.w>0.){
            float radius=length(world.xz-wake.xy);
            float cycle_t=fract(1.12*radius-time*(.57+.514*wake.z)+.127*ripple+.036*foam_seed);
            cycle_t=floor(cycle_t*38.)/38.;
            float foam=(1.-smoothstep(.024,.074,abs(cycle_t-.7)))*(1.-smoothstep(.5,2.97,radius));
            base.rgb=mix(base.rgb,vec3(.769,.955,.929),foam*wake.w*(.31+f*.71)*smoothstep(.16,.53,foam_seed));
        }
        lightness=1.07;
    }else{
        if(dyed){
            // These alpha bytes are dye indices; never interpolate two codes.
            base=textureLod(figures,UV,0.);
            int code=int(floor(base.a*255.+.5))-208;
            if(code>=0 && code<21)base=texelFetch(figures,ivec2(code,1872+int(dye+.5)),0);
        }else base=texture(figures,UV);
        if(mode==6){
            lightness=mix(.88,1.08,spread)*(.77+.28*smoothstep(.0,.33,center));
        }
        if(mode==5)emit=1.-smoothstep(56.,112.,dist);
        if(mode==2){
            if(base.r>.92&&base.g>.43)emit=.86;
            if(base.b>.83&&base.g>.72)emit=.54;
        }
        if(mode>=8){
            lightness=1.09;
            if(mode==9){base.rgb=mix(base.rgb,vec3(1.,.94,.76),.8);emit=.93;}
            if(mode==10){base.rgb+=vec3(.382,.069,.036);emit=.73;}
            if(mode==11){base.rgb+=vec3(.08,.16,.14);emit=.88;}
            if(mode==12){base.rgb=vec3(1.,base.g*.57,.19);emit=1.;}
            if(mode==13){base.rgb*=vec3(.42,.7,.79);}
            if(base.r>.91&&base.g>.43||base.b>.91&&base.g>.81)emit=.93;
        }
    }
    if(base.a<.49)discard;
    if(room<.5 && gloom<.93 && (mode<8||mode>15)){
        float penumbra=sin(.086*world.x+.14*world.z-.121*t)+.48*sin(.261*world.x-.085*world.z+.076*t);
        lightness*=1.-.109*smoothstep(.54,1.25,penumbra)*(1.-night);
    }
    vec3 amb=mix(vec3(1.026,1.001,1.026),vec3(1.264,.686,.643),shine.w*.94);
    amb=mix(amb,vec3(.332,.382,.791),night);
    amb=mix(amb,vec3(.624,.454,.533),.91*gloom);
    if(room>.5){
        amb=vec3(.206,.211,.414);
        if(room>1.5&&room<2.5)amb=vec3(.49,.408,.501);
        if(room>2.5&&room<3.5)amb=vec3(.329,.23,.391);
        if(room>3.5)amb=vec3(.134,.24,.4);
        if(room>4.5)amb=mix(vec3(.387,.364,.52),vec3(.181,.155,.346),night);
    }
    vec3 lux=vec3(0.);
    vec3 bounce=vec3(0.);
    bool reflect_floor=(mode==0&&night>.03&&dist<50.) || (room>.5 && world.y<.04 && mode==1 && (meta.x==30.||meta.x==29.||meta.x==25.));
    if(dist<130.){
        ivec2 bin=ivec2(clamp(floor((world.xz+216.)/6.),vec2(0.),vec2(71.)));
        bin.x*=21;
        int count=int(texelFetch(torches,bin,0).r);
        // Every pixel sees its own bin of lights. No nearest-eight eviction
        // at the camera; the far attenuation runs over a full 64 metres.
        for(int i=1;i<=20;i++){
            if(i>count)break;
            vec4 flame=texelFetch(torches,bin+ivec2(i,0),0);
            vec3 delta=flame.xyz-world;
            float radius=abs(flame.w);
            if(dot(delta,delta)>radius*radius*1.24)continue;
            float r=flame.x+flame.z;
            float flicker=1.+.033*sin(t*7.+r)+.026*cos(r*.68+t*10.8)+.017*sin(t*19.5+r*1.81);
            float k=max(0.,1.-length(delta)/max(.001,radius*flicker));
            vec3 tone=flame.w<0.?vec3(.34,1.16,1.38):vec3(2.562,1.219,.398);
            lux+=tone*k*k;
            if(reflect_floor){
                vec3 ray=vec3(flame.x,world.y*2.-flame.y,flame.z)-CAMERA_POSITION_WORLD;
                float diff=length(ray.xz*(CAMERA_POSITION_WORLD.y-world.y)/max(.12,-ray.y)+CAMERA_POSITION_WORLD.xz-world.xz);
                float b=max(.0,1.-diff/3.49);
                bounce+=b*b*smoothstep(.0,.24,k)*(flame.w>0.?vec3(.872,.263,.127):vec3(.11,.43,.51));
            }
        }
        lux*=1.-smoothstep(66.,130.,dist);
        if(room<.5)lux*=min(1.3,.26+1.03*night+.61*gloom);
        else lux*=(room>4.5?.795:1.12);
        for(int i=0;i<3;i++){
            vec4 b=motes[i];
            float k=max(0.,1.-length(b.xyz-world)/max(.01,abs(b.w)));
            lux+=k*k*(b.w<0.?vec3(.32,1.68,2.31):vec3(2.55,.533,.19));
        }
        float fall=max(0.,1.-dist/8.73);
        lux+=fall*fall*(shine.x*vec3(1.41,.761,.279)+shine.y*vec3(.192,.725,.91)+shine.z*vec3(.16,.831,1.09));
        lux+=vec3(.073,.129,.14)*max(0.,1.-dist/3.8);
    }
    // Cel-lit texture ramps; the palette and contours live in the texels themselves.
    float ramp=floor(lightness*9.+.44)/9.;
    // Separate the sunlit side into gold leaf, lilac half-light and blue ink.
    if(room<.5 && (mode==0 || mode==1 || mode==6 || mode==16 || mode==17 || mode==22)){
        float k=smoothstep(.49,1.07,ramp);
        amb*=mix(vec3(.593,.606,.831),vec3(1.075,1.023,1.02),k);
        if(mode==1 && (meta.x<16.||meta.x>22.)){
            float eaves=.6+.42*smoothstep(.1,.73,texture(brush,vec2(world.x+world.z,world.y)*.056).r);
            amb*=eaves;
        }
    }
    vec3 reflectance=base.rgb*mix(vec3(.77,.864,1.18),vec3(1.02,1.,.985),clamp((ramp-.4)*1.83,0.,1.));
    if(mode==8){
        // Light cloth without erasing facial pixels in bright highlights.
        if(room>.5){amb+=room>1.5&&room<2.5?vec3(.16,.145,.159):vec3(.36,.273,.271);}
        lux=min(vec3(.44,.45,.51),lux*.49);
    }
    vec3 shadow_tint=vec3(.018,.013,.048)*max(.0,1.14-ramp);
    vec3 color=reflectance*(ramp*amb+mix(lux,floor(lux*17.+.5)/17.,.27))+clamp(lux-.33,vec3(0.),vec3(3.))*.038+shadow_tint;
    if(reflect_floor){
        vec3 inlay=texture(brush,world.xz*vec2(.144,.51)).rgb;
        float wet=smoothstep(.46,.73,inlay.g+.27*inlay.b);
        color+=wet*(lux*.061+bounce*inlay.r*.77)*(room>.5?.74:night*(1.-smoothstep(26.,50.,dist)));
    }
    color=mix(color,max(color,base.rgb*1.09),emit);
    vec3 haze=mix(vec3(.743,.599,.723),vec3(.166,.158,.381),night);
    haze=mix(haze,vec3(.783,.462,.482),shine.w*.77);
    haze=mix(haze,vec3(.538,.22,.299),gloom);
    float amount=clamp((dist-5.)/261.,0.,1.);
    amount=.827*pow(amount,.953);
    if(room<.5){
        amount=floor(amount*32.+.43)/32.;
        float vapour=1.-smoothstep(2.,17.,world.y);
        amount+=vapour*.085*smoothstep(19.,103.,dist);
        haze+=vec3(.163,.096,.061)*vapour*(1.-night);
    }
    if(room>.5){
        haze=room<1.5?vec3(.032,.09,.126):vec3(.102,.055,.144);
        if(room>3.5)haze=vec3(.01,.11,.14);
        if(room>4.5)haze=vec3(.175,.102,.167);
        amount=min(.78,pow(max(dist-7.,0.)*.018,1.14));
    }
    if(mode==1&&meta.x>10.8&&meta.x<11.2)amount=min(.79,amount*1.27+smoothstep(30.,106.,dist)*.18);
    color=mix(color,haze,amount*(1.-.49*emit));
    color=min(color,vec3(.831))+.185*(1.-exp(-max(color-.831,vec3(0.))*5.37));
    ALBEDO=max(color,vec3(.018,.015,.043));
}
