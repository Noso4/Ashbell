shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, fog_disabled, shadows_disabled;

// Opaque cutouts write to the depth buffer, including the paper-thin reeds and robes.
uniform sampler2D tiles : source_color, filter_nearest_mipmap, repeat_disable;
uniform sampler2D field : filter_nearest, repeat_disable;
uniform sampler2D figures : source_color, filter_nearest_mipmap, repeat_disable;
uniform sampler2D ridge : source_color,filter_nearest,repeat_disable;
uniform int mode=0;
uniform vec4 cycle;
uniform vec4 shine; // lantern, ward, cast, sundown
uniform vec4 lights[8]; // xyz position, signed radius (gold or cyan)
uniform vec4 motes[3];

varying vec3 world;
varying float spread;
varying float center;
varying vec2 meta;

float seed(vec2 p){
    vec3 b=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
    b+=dot(b,b.yzx+33.33);
    return fract((b.x+b.y)*b.z);
}
vec4 tile(float i,vec2 v){
    vec2 gradient=abs(dFdx(v))+abs(dFdy(v));
    float level=clamp(floor(log2(max(.024,max(gradient.x,gradient.y))*64.)-.13),0.,3.);
    vec2 cell=vec2(mod(i,8.),floor(i*.125));
    return textureLod(tiles,(cell+clamp(fract(v),vec2(.001),vec2(.999)))*.125,level);
}

void vertex(){
    vec3 p=VERTEX;
    spread=0.;
    if(mode==5||mode==6) spread=seed(floor(p.xz*1.7));
    center=0.;
    meta=UV2;
    if(mode==2||mode==5||mode==6||mode>=8){
        vec2 off=UV2;
        center=off.y;
        if(mode>=8){off*=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));}
        if(mode==5){
            float f=floor(mod(cycle.x*8.+14.*spread,4.));
            UV.x+=f*.125;
            off.y*=.99+.12*sin(cycle.x*12.+47.*spread);
            off.x+=off.y*.11*cos(8.*cycle.x+spread*54.);
        }
        if(mode==6){
            float wind=sin(8.*spread+cycle.x*1.76+.129*p.z+.25*p.x);
            off.x+=min(1.2,off.y)*wind*.058;
            if(off.y>2.)off.x+=off.y*.011*wind;
        }
        p.xz+=normalize(INV_VIEW_MATRIX[0].xz)*off.x;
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
    float speckle=seed(floor(world.xz*7.));
    if(mode==0){
        vec3 data=texture(field,clamp(world.xz/288.+.5,vec2(0.),vec2(1.))).rgb;
        float dry=data.b+speckle*.045;
        float id=0.;
        if(dry>.38){id=9.;}
        if(dry>.583){id=10.;}
        if(dry<.37&&data.g<.69){id=12.;}
        if(world.y<.54||meta.y>speckle*.66+.1){id=11.;}
        bool path=data.r>.16+.56*speckle;
        if(path){id=dry<.46?1.:13.;}
        base=tile(id,UV*vec2(1.,1.08)+vec2(floor(UV.y*1.08)*.183,0.));
        if(id==9.)base.rgb*=vec3(.98,.89,.98);
        if(id==1.)base.rgb*=vec3(1.10,1.14,1.04);
        if(id==0.)base.rgb*=vec3(1.06,1.16,.91);
        float fleck=seed(floor(world.xz*.77));
        lightness=meta.x*(data.g*.86+.21)*(.962+.075*fleck);
        lightness*=.68+.34*smoothstep(-.18,.52,world.y);
    }else if(mode==1){
        float k=floor(meta.x+.1);
        base=tile(k,UV);
        lightness=meta.y;
        if(k>=16.&&k<=19.){
            emit=clamp(dot(base.rgb,vec3(.62,.81,.28))-.23,0.,1.);
        }
        if(k==32.||k==33.||k==34.)emit=.98;
        if(k==23.)lightness*=.64;
        if(k==11.){
            float moss=seed(floor(world.xy*.47)+floor(world.z*.71));
            float shade=seed(floor(world.xz*.19+world.y*.04));
            float belt=smoothstep(.24,.74,moss*.54+shade*.53+.36-world.y*.023);
            base.rgb=mix(base.rgb,vec3(.131,.254,.182)*(.83+shade*.58),belt*.63);
        }
        if(k==3.||k==8.){
            lightness*=mix(1.,.71,clamp(.69*gloom+.54*smoothstep(25.,124.,dist),0.,1.));
        }
    }else if(mode==3){
        // Reflection in long horizontal ink strokes, not a blurred screen copy.
        float wave=floor(world.z*8.)*.125;
        vec2 cell=floor(vec2(world.x*1.62+sin(wave*6.+t*.76),world.z*9.+t*.46));
        float f=seed(cell);
        float u=atan(d.x,-d.z)/6.2831853;
        vec2 uv=vec2(abs(fract(u*2.+.183)*2.-1.),.884+d.y*.87+.081*f+.019*sin(t+wave*12.));
        vec3 refl=texture(ridge,uv).rgb;
        base.rgb=mix(vec3(.08,.38,.414),refl*vec3(.83,1.05,.98),clamp(.81+d.y,.12,.93));
        base.rgb*=.8+.34*f;
        if(f>.964&&sin(wave+t+world.x)>.43)base.rgb+=vec3(.31,.39,.37);
        lightness=1.09;
    }else{
        base=texture(figures,UV);
        if(mode==6){
            lightness=mix(.88,1.08,spread)*(.77+.28*smoothstep(.0,.33,center));
        }
        if(mode==5)emit=1.;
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
    if(room<.5 && gloom<.93 && mode<8){
        float penumbra=sin(.086*world.x+.14*world.z-.121*t)+.48*sin(.261*world.x-.085*world.z+.076*t);
        lightness*=1.-.109*smoothstep(.54,1.25,penumbra)*(1.-night);
    }
    vec3 amb=mix(vec3(1.06,1.019,1.008),vec3(1.12,.776,.726),shine.w*.94);
    amb=mix(amb,vec3(.31,.369,.561),night);
    amb=mix(amb,vec3(.624,.454,.533),.91*gloom);
    if(room>.5){
        amb=vec3(.236,.308,.42);
        if(room>1.5&&room<2.5)amb=vec3(.49,.408,.501);
        if(room>2.5&&room<3.5)amb=vec3(.329,.23,.391);
        if(room>3.5)amb=vec3(.134,.24,.4);
    }
    vec3 lux=vec3(0.);
    if(dist<46.){
        for(int i=0;i<8;i++){
            vec4 light=lights[i];
            vec3 delta=light.xyz-world;
            float k=max(0.,1.-length(delta)/max(.001,abs(light.w)));
            vec3 tone=light.w<0.?vec3(.34,1.16,1.38):vec3(2.38,1.173,.333);
            lux+=tone*k*k;
        }
        if(room<.5)lux*=min(.91,.15+.72*night+.44*gloom);
        else lux*=.9;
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
    float ramp=floor(lightness*14.+.4)/14.;
    vec3 reflectance=base.rgb*mix(vec3(.77,.864,1.18),vec3(1.02,1.,.985),clamp((ramp-.4)*1.83,0.,1.));
    if(mode==8){
        // Light cloth without erasing facial pixels in bright highlights.
        if(room>.5){amb+=room>1.5&&room<2.5?vec3(.16,.145,.159):vec3(.36,.273,.271);}
        lux=min(vec3(.44,.45,.51),lux*.49);
    }
    vec3 shadow_tint=vec3(.018,.013,.048)*max(.0,1.14-ramp);
    vec3 color=reflectance*(ramp*amb+floor(lux*12.+.43)/12.)+clamp(lux-.33,vec3(0.),vec3(3.))*.038+shadow_tint;
    color=mix(color,max(color,base.rgb*1.09),emit);
    vec3 haze=mix(vec3(.51,.754,.861),vec3(.134,.174,.306),night);
    haze=mix(haze,vec3(.783,.462,.482),shine.w*.77);
    haze=mix(haze,vec3(.538,.22,.299),gloom);
    float amount=clamp((dist-6.)/237.,0.,1.);
    amount=.74*pow(amount,1.08);
    if(room>.5){
        haze=room<1.5?vec3(.032,.09,.126):vec3(.102,.055,.144);
        if(room>3.5)haze=vec3(.01,.11,.14);
        amount=min(.78,pow(max(dist-7.,0.)*.018,1.14));
    }
    if(mode==1&&meta.x>10.8&&meta.x<11.2)amount=min(.79,amount*1.27+smoothstep(30.,106.,dist)*.18);
    color=mix(color,haze,amount*(1.-.49*emit));
    color=min(color,vec3(.831))+.185*(1.-exp(-max(color-.831,vec3(0.))*5.37));
    ALBEDO=max(color,vec3(.018,.015,.043));
}
