shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, fog_disabled, shadows_disabled;

// One exposure for the entire theatre. Positions and normals never track camera yaw.
uniform sampler2D brush : filter_nearest_mipmap,repeat_enable;
uniform sampler2D leafinks : source_color,filter_nearest,repeat_disable;
uniform sampler2D tiles : source_color, filter_nearest_mipmap, repeat_disable;
uniform sampler2D field : filter_nearest, repeat_disable;
uniform int mode=0;
uniform vec4 motion; // stride, gesture, breath, farewell
uniform sampler2D floor_plate : filter_linear,repeat_disable;
uniform float tier_scale=1.;

#include "press.gdshaderinc"
#include "cut.gdshaderinc"
#include "aperture.gdshaderinc"
#include "foothills.gdshaderinc"
// Map back to local metres for the indoor light atlas. Isometric only:
// a stride has exactly the same length on either side of a threshold.
uniform mat4 survey;
varying vec3 stage;
varying vec3 hill_face;
varying vec3 observer;
uniform float span;
// Floating-origin pigment coordinates; z = 0 in the original campaign.
uniform vec3 domain;
uniform vec4 cycle;
uniform vec4 shine; // lantern, ward, cast, sundown
uniform sampler2D torches : filter_nearest,repeat_disable; // local light lists
uniform sampler2D wash : filter_nearest_mipmap,repeat_enable;
uniform vec4 motes[3];
uniform vec4 wake;
uniform vec4 weather; // rain, snow, dry wind, clouds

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
    // A broad ink mark at arm’s length, but retain small mullions and the
    // masonry of remote towers. Never magnify the tiny noise of a wall tile.
    float level=clamp(log2(max(.016,max(gradient.x,gradient.y))*64.)-.49,0.,3.);
    if(i<16.||i==26.||i==29.||i==30.||i==40.)level=max(level,1.65);
    // Fixed, world-anchored relief underfoot. In particular a cobble must
    // not switch atlas pages when a grazing angle spans a mip boundary.
    if(mode==24 || mode==0 || i==29. || i==30. || i==25. || i==1. || i==26.)level=2.;
    vec2 cell=vec2(mod(i,8.),floor(i*.125));
    vec2 local=fract(v);
    bool masonry=(i>=1. && i<=3.) || i==13. || i==14. || i==29. || i==30.;
    if(press==1 && (i<16. || i>=24. && i<=30. || i==40.)){
        // Finer joints at hand distance. Quantised mips, a fixed sampling
        // lattice and a broad copy at distance keep crenellations intact.
        float stride=64.*max(gradient.x,gradient.y)*finish.w;
        level=mix(2.,min(level,1.),finish.x);
        if(masonry)level=finish.x>.29?.0:1.;
        float far_lod=smoothstep(1.12,6.5,stride);
        level=max(level,floor(3.*far_lod+.25));
        float side=64.*exp2(-level);
        local=(floor(local*side)+.5)/side;
        vec4 block=textureLod(tiles,(cell+local)*.125,level);
        if(masonry){
            // A nick on the light-facing lip and a black mortar joint.
            float north=value_of(textureLod(tiles,(cell+fract(local-vec2(.0,1./side)))*.125,level).rgb);
            float east=value_of(textureLod(tiles,(cell+fract(local+vec2(1./side,.0)))*.125,level).rgb);
            float h=value_of(block.rgb);
            float uplift=clamp((h-north)*2.+(h-east)*1.06,-.88,.54);
            block.rgb*=1.+finish.x*(1.-far_lod)*uplift;
        }
        return block;
    }
    if(press==2 && masonry)level=max(.92,level-.78);
    if(press==3 && (i<16. || i>=24. && i<=30.)){
        float side=64.*exp2(-floor(dials.y*3.+.44));
        local=(floor(local*side)+.5)/side;
        level=max(1.,level-1.);
    }
    return textureLod(tiles,(cell+clamp(local,vec2(.001),vec2(.999)))*.125,level);
}

mat2 spin(float t){return mat2(vec2(cos(t),sin(t)),vec2(-sin(t),cos(t)));}
// Pivot chains operate on the original model positions. The lower limbs
// change angle relative to the upper limbs, then inherit the parent hinge.
vec3 articulate(vec3 p,float joint,vec4 pose){
    float side=sign(joint);
    float j=abs(joint);
    if(j>1.5&&j<2.5){
        float leg=pose.x*side;
        vec2 knee=vec2(.243,0.);
        float fold=smoothstep(.0,.69,-leg)*.591*(1.-smoothstep(.192,.28,p.y));
        p.yz=knee+spin(fold)*(p.yz-knee);
        vec2 hip=vec2(.489,.0);
        p.yz=hip+spin(-.321*leg)*(p.yz-hip);
    }else if(j>3.5&&j<4.5){
        vec2 hinge=vec2(.056*side,.51);
        p.xy=hinge+spin(side*pose.x*.83)*(p.xy-hinge);
    }else{
        if(j>.5&&j<1.5){
            // A lead hand offers while the other remains by the belt.
            float say=pose.y*(side>0.?1.19:.47);
            float bend=(1.-smoothstep(.561,.632,p.y))*(.93*say+.166*max(0.,-side*pose.x));
            vec2 elbow=vec2(.607,.012);
            p.yz=elbow+spin(-bend)*(p.yz-elbow);
            vec2 hinge=vec2(.761,.0);
            p.yz=hinge+spin(.52*side*pose.x-.71*say)*(p.yz-hinge);
            vec2 shoulder=vec2(side*.114,.765);
            p.xy=shoulder+spin(side*(.074+.42*say))*(p.xy-shoulder);
        }
        if(j>2.5&&j<3.5||j>5.5){
            vec2 neck=vec2(.835,.0);
            p.yz=neck+spin(.071*pose.z-.152*pose.y)*(p.yz-neck);
            p.xz=spin(.082*pose.z-.126*pose.y)*p.xz;
            if(j>5.5)p.y-=.009*max(0.,pose.y);
        }
        if(j>4.5&&j<5.5){
            p.z-=.046*abs(pose.x)*max(0.,1.-p.y*1.9);
            p.x+=.019*pose.x*(1.-smoothstep(.0,.511,p.y));
        }
        p.y+=smoothstep(.38,.81,p.y)*pose.z*.007;
    }
    p.y*=1.-.977*pose.w;
    p.xz*=1.-.68*pose.w;
    return p;
}

// The soil has a NW/SE diagonal; the linear hardware filter would
// otherwise pull a long taproot loose at a rock face. On the campaign
// grid samples are 1.5 m apart; on the travelling page they are 2 m.
float root_height(vec2 point){
    float pitch=domain.z>.5?2.:1.5;
    float width=domain.z>.5?241.:289.;
    vec2 v=point/pitch+floor(width*.5);
    vec2 f=fract(v); vec2 k=floor(v)+.5;
    float a=textureLod(floor_plate,k/width,.0).r;
    float b=textureLod(floor_plate,(k+(f.x>f.y?vec2(1.,.0):vec2(.0,1.)))/width,.0).r;
    float c=textureLod(floor_plate,(k+1.)/width,.0).r;
    return a*(1.-max(f.x,f.y))+b*abs(f.x-f.y)+c*min(f.x,f.y);
}

void vertex(){
    vec3 p=VERTEX;
    spread=0.;
    vec3 root=MODEL_MATRIX[3].xyz;
    vec3 anchor=root+vec3(domain.x,0.,domain.y);
    if(mode==5||mode==6)spread=seed(floor(anchor.xz*7.));
    center=0.;
    meta=UV2;
    normal_plane=vec2(0.);
    stipple=1.;
    hill_face=mode==24?NORMAL:vec3(.0,1.,.0);
    if(mode==24){center=1.-COLOR.r;normal_plane=COLOR.gb;spread=COLOR.a;}
    if(mode==26 && UV2.y>2.5){
        float t=fract(cycle.x*(.338+.356*UV2.x)+UV2.x*7.);
        VERTEX.y*=.379+.62*sin(3.14*t);
        VERTEX.xz+=vec2(.71,-.46)*t*UV.y;
    }
    if(mode==28 && meta.y!=.0){
        float breeze=seed(floor(anchor.xz*6.));
        if(meta.y<.0){
            float billow=sin(2.41*cycle.x+anchor.z*.43+VERTEX.x*1.72+VERTEX.z*2.53);
            vec3 wind=vec3(.117,-.024,.056)*billow+vec3(.081,.0,.027);
            VERTEX-=meta.y*wind;
        }else{
            // A flue emits at the pot, not on the ground. The last
            // flakes of smoke pinch away before the cycle wraps.
            float u=fract(meta.y+cycle.x*.142+breeze);
            float pulse=smoothstep(.674,.96,u);
            float strength=(1.-pulse)*(.271+.921*u+.109*sin(u*41.+breeze));
            vec3 wind=vec3(3.768*u*u,6.41*u,-1.037*u*u);
            wind.x+=sin(cycle.x*.754+13.*u+breeze*2.)*u*.836;
            wind.z+=cos(cycle.x*.531+11.*u+breeze*2.)*u*.81;
            VERTEX=root+(VERTEX-root)*strength+wind*MODEL_MATRIX[1].y;
            p=VERTEX;
            center=u;
        }
    }
    if(mode==22){
        float variety=floor(INSTANCE_CUSTOM.r*64.+.49);
        spread=seed(floor(anchor.xz*9.));
        center=UV.y;
        meta=vec2(INSTANCE_CUSTOM.g,floor(variety/8.));
        // No extra instance stream: the exact same two dyes as UV2
        // of the ground mesh are already registered on the height page.
        if(domain.z>.5)normal_plane=textureLod(floor_plate,root.xz/482.+.5,.0).ba;
        else normal_plane=textureLod(field,root.xz/span+.5,.0).bg;
        // Taper whole clumps at a slightly different range per root. This
        // avoids a screen-door band across distant slopes. Fully retired
        // clumps collapse to one vertex and cost no fragment work.
        float range=distance(root,CAMERA_POSITION_WORLD)*tier_scale;
        float tips=1.-smoothstep(15.+spread*4.,24.+spread*9.,range);
        if(meta.y>5.5)tips=1.-smoothstep(22.+spread*4.,33.+spread*7.8,range);
        // A separate, seeded taper for the low arching fringe. No
        // surviving vein changes either its topology or its pigment.
        if(UV.x>3.51){
            UV.x-=4.;
            tips*=1.-smoothstep(12.37+spread*2.1,17.9+spread*3.37,range);
        }else if(UV.x>1.51){
            UV.x-=2.;
            tips*=1.-smoothstep(6.7+spread*1.72,10.24+spread*2.99,range);
        }
        p=root;
        if(tips>0.){
            // Custom BA contains both the x and z local derivatives.
            vec2 delta=VERTEX.xz-root.xz;
            float stalk=MODEL_MATRIX[1].y*center*tips*(.88+.03*mod(variety,8.));
            p.xz+=delta;
            p.y+=stalk+dot(delta,INSTANCE_CUSTOM.ba-.5);
            // The ripple travels across the meadow, strongest at a dry
            // seed head. The buried end of every vein stays at its root.
            float gust=sin(cycle.x*1.37+anchor.x*.61+anchor.z*.374);
            gust+=.469*sin(cycle.x*2.19-anchor.x*.407+anchor.z*.718);
            p.xz+=vec2(.062,.019)*gust*stalk*max(.0,UV.x);
        }
        VERTEX=p;
    }
    if(mode==16){
        if(cycle.w<.5){
            if(INSTANCE_CUSTOM.a>.8){
                float height=max(.01,MODEL_MATRIX[1].y);
                float up=(p.y-root.y)/height;
                if(up<1.61 && UV2.x<.5){
                    float low=root_height(p.xz)-root.y-.052;
                    // Carry a buttress down the bank but leave the trunk vertical.
                    p.y+=low*(1.-smoothstep(.19,1.61,up));
                }
                // Raise the low forks of saplings along with their attached
                // foliage. Buttress roots do not move. Includes both LODs.
                float lift=max(.0,1.74-1.96*MODEL_MATRIX[1].y);
                p.y+=lift*smoothstep(.46,2.31,up*height);
                VERTEX.y=p.y;
            }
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
            // All the neighbouring pixels of a bough move together. Paint
            // remains in the unswayed world frame; no crawling noise field.
            float wave=sin(cycle.x*.764+anchor.z*.36+anchor.x*.287+spread);
            float sway=.014*floor(wave*3.+.5);
            VERTEX.xz+=vec2(sway,sway*.42)*smoothstep(.0,7.,p.y-root.y);
        }
    }
    if((mode>=18 && mode<=20)||mode==23){
        // Each actor has a uniform scale, so the transpose recovers local space.
        mat3 basis=mat3(MODEL_MATRIX);
        vec3 local=transpose(basis)*(p-root)/max(.0001,dot(basis[0],basis[0]));
        p=root+basis*articulate(local,meta.y,motion);
        VERTEX=p;
    }
    if(mode==5||mode==6){
        float rise=max(0.,p.y-root.y);
        if(mode==6 && cycle.w<.5){
            if(domain.z>.5)normal_plane=textureLod(floor_plate,root.xz/482.+.5,.0).ba;
            else normal_plane=textureLod(field,root.xz/span+.5,.0).bg;
        }
        float slow=sin(cycle.x*(mode==5?1.71:.76)+spread*4.+anchor.z*.35);
        float stepper=floor(slow*2.5+.5);
        if(mode==5){
            VERTEX.y+=rise*.052*stepper;
            VERTEX.x+=rise*.036*stepper;
        }else{
            if(cycle.w<.5){
                float far_edge=meta.y*(.88+.12*spread);
                float f=1.-smoothstep(far_edge*.72,far_edge,length(root-CAMERA_POSITION_WORLD)*tier_scale);
                VERTEX=mix(root,p,f);
                rise*=f;
            }
            VERTEX.xz+=vec2(.021,.009)*rise*stepper;
        }
    }
    stage=VERTEX;
    world=(survey*vec4(p,1.)).xyz;
    observer=(survey*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}

// A bank occupies a thin stratum over the real terrain, not a screen overlay.
// Sampling along the line of sight lets the bank pass *in front of* a tower,
// retreat behind a tree, follow the river and settle in a low saddle.
float layer(vec3 p,float drift,float room,float night){
    vec2 uv=(p.xz+domain.xy)*.021+vec2(.00234*drift,-.0017*drift);
    float grain=textureLod(wash,uv,1.54).r;
    float bed=.0;
    float moisture=.0;
    if(room<.5){
        bed=max(.0,texture(floor_plate,p.xz/(domain.z>.5?482.:433.5)+.5).r);
        float fen=1.-smoothstep(.71,5.7,bed);
        float graves=1.-smoothstep(11.,44.,length(p.xz-vec2(52.,91.)));
        float strait=1.-smoothstep(4.,15.,abs(p.z-17.));
        moisture=domain.z>.5?max(fen,.26):max(fen,max(graves*.76,strait*.83));
        moisture=max(moisture,.22*night);
    }else{
        if(room==1.||room==4.)moisture=.82;
        if(room==3.)moisture=.47;
    }
    float depth=p.y-bed;
    float cloud=grain+.189*textureLod(wash,uv*3.31,1.18).g;
    float body=1.-smoothstep(.38,1.69+.84*night,depth+1.58*(.54-cloud));
    return moisture*body*smoothstep(-.39,.13,depth)*smoothstep(.33,.678,cloud);
}

// The same weathered joint traverses a slope and its projecting rock.
// One metre is one metre on both, including the shattered edges of a pool.
vec3 stone_face(vec3 p,vec3 n,float warm,float chalk){
    vec2 uv=vec2(p.x+.609*p.z,-.913*p.y+.173*p.x-.126*p.z);
    vec3 grit=textureLod(wash,uv*vec2(.083,.054),1.79).rgb;
    float veins=textureLod(brush,uv*vec2(.047,.206),1.48).b;
    float fault=uv.y*.66+(grit.g-.512)*.457+floor(uv.x*.362+.31*grit.r)*.096;
    vec2 seam=fract(vec2(fault,uv.x*.423+floor(fault)*.31+grit.b*.38));
    float joint=min(seam.x,seam.y);
    float sun=clamp(.36+dot(n,vec3(-.487,.628,-.558))*.56,.0,1.);
    float rank=floor((.73*grit.g+.321*veins)*5.)*.2;
    vec3 rock=mix(vec3(.146,.184,.228),vec3(.529,.498,.417),sun+.31*rank);
    rock=mix(rock,mix(vec3(.243,.158,.171),vec3(.57,.327,.17),sun),warm);
    rock=mix(rock,mix(vec3(.262,.306,.319),vec3(.692,.664,.557),sun),chalk*.79);
    rock*=.691+.484*rank+.238*step(.663,veins);
    float moss=smoothstep(.66,.88,grit.r+grit.b*.27+.151*n.y)*(1.-warm);
    rock=mix(rock,vec3(.217,.286,.141)*(.66+sun*.96),moss*.773);
    if(joint<.069 && veins<.651)rock*=.66;
    if(joint>.071 && joint<.164 && grit.r>.343)rock*=1.17;
    if(p.y<.67)rock=mix(rock,vec3(.086,.139,.139),.49);
    if(p.y>34. && n.y>.42)rock=mix(rock,vec3(.679,.732,.741),smoothstep(.523,.846,grit.g+.017*(p.y-47.))*smoothstep(.452,.793,n.y));
    return rock;
}

float frost(vec2 climate,float bed){
    float line=1.-smoothstep(.272,.459,climate.x+climate.y);
    return max(line,smoothstep(29.5,48.,bed));
}

// One set of climatic pigments. A blade reads the land at its foot,
// never a random "green" variant from another district.
vec3 herbage(vec2 c,float t){
    float rust=smoothstep(.36,.68,c.x)*smoothstep(.31,.65,c.y);
    float salt=smoothstep(.63,.89,c.x-c.y*.41);
    vec3 leaf=mix(vec3(.049,.304,.173),vec3(.381,.741,.236),t);
    leaf=mix(leaf,mix(vec3(.361,.214,.101),vec3(.869,.553,.174),t),rust);
    leaf=mix(leaf,mix(vec3(.064,.308,.243),vec3(.269,.667,.367),t),1.-smoothstep(.05,.303,distance(c,vec2(.31,.426))));
    leaf=mix(leaf,mix(vec3(.226,.143,.305),vec3(.696,.358,.614),t),1.-smoothstep(.07,.322,distance(c,vec2(.516,.063))));
    leaf=mix(leaf,mix(vec3(.371,.212,.12),vec3(.873,.481,.137),t),salt);
    leaf=mix(leaf,mix(vec3(.043,.213,.167),vec3(.167,.566,.288),t),1.-smoothstep(.064,.221,distance(c,vec2(.027,.693))));
    leaf=mix(leaf,mix(vec3(.211,.33,.152),vec3(.748,.687,.287),t),1.-smoothstep(.049,.221,distance(c,vec2(.845,.519))));
    leaf=mix(leaf,mix(vec3(.169,.358,.264),vec3(.567,.771,.484),t),1.-smoothstep(.065,.197,distance(c,vec2(.078,.411))));
    return mix(leaf,mix(vec3(.127,.377,.156),vec3(.664,.797,.192),t),1.-smoothstep(.069,.284,distance(c,vec2(.41,.956))));
}

// A roof, a tree and the next slope can each interrupt a beam. The
// registered height page moves by EXACTLY 48 texels at an origin change.
// A smooth comparison keeps grazing paths from lighting in steps.
float lee(vec3 p,float r){
    vec2 tap=p.xz+vec2(-.561,-.827)*r;
    vec2 ridge=textureLod(floor_plate,tap/482.+.5,.0).rg;
    float cap=press==1?mix(ridge.r,ridge.g,.73):ridge.g;
    return smoothstep(-.714,1.331,cap-p.y-.673*r);
}
float banks(vec3 p,vec3 d,float r){
    float cap=textureLod(floor_plate,(p.xz+d.xz*r)/482.+.5,.0).g;
    return smoothstep(-.67,1.338,cap+d.y*r);
}

void fragment(){
    if(hidden_side(CAMERA_POSITION_WORLD,stage))discard;
    vec3 view_dir=world-observer;
    vec3 dyed=world+vec3(domain.x,0.,domain.y);
    float dist=length(view_dir);
    vec3 d=view_dir/max(.001,dist);
    vec3 dx=dFdx(world);
    vec3 dy=dFdy(world);
    vec3 face=cross(dx,dy);
    face=face*inversesqrt(max(1.e-18,dot(face,face)));
    face*=dot(face,-d)<.0?-1.:1.;
    float footprint=finish.w*max(length(dx),length(dy));
    float shelter=1.-smoothstep(16.,29.,dist);
    float night=cycle.y;
    float gloom=cycle.z;
    float room=cycle.w;
    float lightness=1.;
    float emit=0.;
    float t=cycle.x;
    vec4 base=vec4(1.);
    // Open an aperture in leaves actually touching the eye. Whole leaf
    // groups recede rather than a Bayer grid superimposed on every blade.
    if((mode==16 && meta.x>.5)||mode==6||mode==22){
        // A larger clearance at eye height, a narrow one near the feet.
        // The cut is anchored in metres, not in the camera's image plane.
        float room_to_see=1.-smoothstep(.37,1.21,abs(view_dir.y));
        float limit=mode==16?(1.17+.68*room_to_see):(.58+.51*room_to_see);
        if(dist<limit){
            vec3 part=floor(dyed*vec3(6.,8.,6.));
            float cut=seed(part.xz+part.y*vec2(.65,.84));
            if(dist<limit*(.813+.187*cut))discard;
        }
    }
    float detail=smoothstep(5.,34.,dist);
    float speckle=seed(floor(dyed.xz*vec2(5.,8.)));
    if(mode==24){
        // Ten climate signatures, continuously interpolated across borders.
        // Make the facets of a snowfield, the track and the cuts in a cliff
        // out of the same strokes. Noise belongs to the land, not the eye.
        vec2 pt=chip(dyed.xz,vec2(8.,11.));
        vec3 pool=textureLod(wash,pt*vec2(.027,.041),1.97).rgb;
        vec3 mark=textureLod(wash,pt*vec2(.054,.127),1.43).rgb;
        vec3 broad=textureLod(brush,pt*.061,2.18).rgb;
        float stroke=.43*pool.r+.27*mark.r+.214*broad.b+.096*pool.g;
        vec2 climate=meta+.137*(pool.gr-.5);
        float west=climate.x;
        float green=climate.y;
        float snow=frost(meta,world.y);
        float salt=smoothstep(.63,.89,west-green*.41);
        float bog=(1.-smoothstep(.06,.33,distance(climate,vec2(.31,.426))));
        float dusk=1.-smoothstep(.076,.36,distance(climate,vec2(.516,.063)));
        // The base of the sward stays green in a cut hayfield. It is the
        // ripeness of the parcel, not a whole climate, that gilds a bank.
        vec2 leaf_uv=vec2(pt.x-.41*pt.y,pt.y)*vec2(.048,.116);
        float blade=textureLod(wash,leaf_uv,.0).g;
        float turf_mark=stroke+.17*(mark.g-.48)+.14*(blade-.5);
        float light=smoothstep(.29,.692,turf_mark);
        vec3 turf=herbage(climate,light);
        float chalk=1.-smoothstep(.065,.197,distance(climate,vec2(.078,.411)));
        if(blade>.637)turf+=vec3(.113,.097,.026);
        if(blade<.338)turf*=vec3(.638,.731,.782);
        if(spread>.03){
            float across=72.*normal_plane.x;
            float stalk=80.*normal_plane.y;
            float stripe=sin(3.01*across+.39*sin(.48*stalk)+.471*pool.g);
            float row=1.-smoothstep(.057,.427,abs(stripe));
            vec3 grain=mix(vec3(.231,.562,.121),vec3(1.,.731,.227),smoothstep(.31,.967,spread));
            grain*=.939+.16*stroke-.203*row+.113*step(.23,stripe);
            grain*=1.-.191*step(.638,mark.b)*step(.417,broad.g);
            turf=mix(turf,grain,smoothstep(.117,.383,spread+.106*mark.g-.057));
        }
        turf=mix(turf,mix(vec3(.536,.683,.842),vec3(.917,.969,.994),light),snow);
        vec3 normal=normalize(cross(dFdx(world),dFdy(world)));
        normal*=dot(normal,-d)<0.?-1.:1.;
        if(normal.y<.0)normal=-normal;
        normal=normalize(mix(normal,normalize(hill_face),.817));
        float slope=abs(normal.y);
        float shade=clamp(dot(normal,vec3(-.629,.642,.409))*.634+.48,.084,1.);
        vec2 face=vec2(dyed.x+.539*dyed.z,world.y*.768-.27*dyed.z+.218*dyed.x);
        float stria=textureLod(brush,face*vec2(.04,.082),1.67).b;
        vec3 cliff=mix(vec3(.153,.184,.296),vec3(.563,.551,.553),shade);
        cliff=mix(cliff,mix(vec3(.274,.152,.235),vec3(.692,.327,.174),shade),salt);
        cliff=mix(cliff,mix(vec3(.311,.439,.56),vec3(.812,.837,.729),shade),chalk);
        if(stria>.643)cliff*=vec3(1.071,1.118,1.11);
        if(stria<.412)cliff*=.779;
        cliff=mix(cliff,stone_face(dyed,normal,salt,chalk),.867);
        float crest=(1.-smoothstep(.621+.054*stria,.871+.087*stria,slope))*(1.-smoothstep(.23,.714,UV.x));
        if(world.y<.47+.473*mark.g)turf=mix(vec3(.184,.282,.266),vec3(.669,.548,.391),step(.475,stroke));
        float road=UV.x+.579*stroke+.081*speckle;
        if(road>.784 && slope>.591){
            vec3 pack=mix(vec3(.676,.526,.346),vec3(.576,.639,.722),snow);
            pack=mix(pack,vec3(.891,.736,.504),salt);
            if(road<.942)pack=mix(pack,turf,.67);
            if(mark.b>.73)pack*=1.17;
            if(pool.g<.21)pack*=.75;
            // At carriage width two broken ruts follow the signed road
            // coordinate through bends. A pack trail has only one groove.
            float bank=abs(12.*(normal_plane.x-.5)+.071*(speckle-.5));
            float groove=normal_plane.y>.72?abs(bank-.769):bank;
            float lane=(1.-smoothstep(.077,.281,groove))*(1.-smoothstep(13.,43.,dist));
            float rut=lane*smoothstep(.037,.538,stroke)*(1.-center);
            pack=mix(pack,pack*vec3(.584,.586,.628)+vec3(.041,.036,.058),rut);
            float chips=seed(floor(pt*vec2(6.62,8.82)+broad.r));
            if(chips>.82 && speckle>.41)pack=mix(pack,chips>.938?vec3(.846,.776,.595):vec3(.389,.314,.351),.46);
            if(normal_plane.y>.727 && bank<.504 && center<.34){
                float median=(1.-smoothstep(.114,.48,bank))*smoothstep(.294,.596,stroke);
                pack=mix(pack,turf,.841*median);
            }
            turf=pack;
        }
        turf*=stroke<.378?.74:stroke>.609?1.144:1.;
        // Laid cobbles break up towards the unpaved track. This mask fades
        // to zero at the town edge, well before any terrain LOD change.
        if(center>.01){
            vec3 stones=tile(1.,dyed.xz*.262).rgb;
            vec3 slate=stones.bgr*vec3(.728,.77,.913);
            stones=mix(stones,slate,.39+.33*bog+.38*dusk);
            stones=mix(stones,vec3(.718,.821,.946),snow*smoothstep(.392,.716,stroke));
            float gravel=smoothstep(.583,.917,center+stroke*.421-.274*mark.g);
            float moss=(1.-smoothstep(.347,.622,stroke+.33*broad.r))*(1.-smoothstep(.79,.97,center));
            stones=mix(stones,vec3(.186,.367,.136)*(.81+.726*mark.g),.72*moss*(1.-snow));
            turf=mix(turf,stones,gravel*(.739+.188*step(.36,broad.r)));
        }
        base.rgb=mix(turf,cliff,crest);
        if(spread>.076)base.rgb=mix(base.rgb,vec3(.856,.676,.247)*(.884+stroke*.29),.179*spread*(1.-snow));
        lightness=mix(UV.y*(.624+shade*.604),.69+shade*.43,crest);
        // Snow lies on the horizontal shoulders, not the vertical cuts.
        if(snow>.8 && slope>.68 && world.y>24.)base.rgb*=1.176;
    }else if(mode==0){
        // Paint in world space. A path is one connected ribbon, not rows of
        // foreshortened bricks. Keep a few segments at the harbour and breaks
        // along wheel tracks. The darkest shades are blue rather than brown.
        vec2 brush_pt=chip(world.xz,vec2(8.,12.));
        vec3 broad=textureLod(wash,brush_pt*.024,2.1).rgb;
        vec3 stroke=textureLod(wash,brush_pt*vec2(.037,.072),1.66).rgb;
        vec2 offset=(stroke.gr-.5)*.89;
        vec3 data=texture(field,clamp((brush_pt+offset)/span+.5,vec2(0.),vec2(1.))).rgb;
        float cut=broad.r*.63+stroke.r*.31+.06*stroke.g;
        float warm=data.b+.08*(stroke.r-.5);
        float edge=data.r+stroke.g*.33+.27*stroke.r+speckle*.064;
        bool harbor=world.x< -132. && world.z>51. && world.z<112.;
        bool path=edge>.735;
        float shade=data.g+.236*(stroke.r-.5)+.148*(broad.g-.5);
        vec3 sod=cut<.422?vec3(.208,.443,.257):vec3(.387,.587,.209);
        if(cut>.617)sod=vec3(.527,.728,.243);
        if(shade<.52)sod=cut<.526?vec3(.09,.251,.239):vec3(.143,.348,.263);
        if(warm>.371)sod=cut>.53?vec3(.714,.533,.226):vec3(.457,.343,.193);
        vec3 paint=sod;
        if(world.y<.48+.17*stroke.g)paint=cut>.57?vec3(.618,.563,.413):vec3(.257,.339,.312);
        if(harbor){
            paint=mix(vec3(.451,.374,.314),tile(63.,UV*.618).rgb,.592);
        }else if(path){
            vec3 road=cut<.42?vec3(.641,.489,.357):vec3(.789,.663,.422);
            if(cut>.592)road=vec3(.899,.795,.617);
            if(edge<1.06)road=mix(road,sod,.64);
            float chip=textureLod(wash,brush_pt*vec2(.053,.123),.0).b;
            if(chip>.38&&broad.g>.456)road=chip>.71?vec3(.942,.817,.64):vec3(.571,.403,.318);
            // Occasional neighbouring facets in a stroke, not a sand texture.
            float nib=seed(floor(brush_pt*vec2(2.31,7.55)));
            if(nib>.861 && broad.r<.669)road*=speckle>.794?.88:.76;
            if(nib<.093 && stroke.r>.455)road=mix(road,vec3(.963,.913,.714),.41);
            paint=road;
        }else{
            // Broken, slanted lips of turf between the standing blades.
            vec2 wind=vec2(brush_pt.x-.33*brush_pt.y,brush_pt.y);
            float leaf=textureLod(wash,wind*vec2(.057,.117),.0).g;
            if(stroke.g>.598 && broad.r>.43)paint=sod*1.27;
            if(leaf>.672)paint=mix(paint,vec3(.786,.884,.358),.361);
            if(leaf<.264)paint=mix(paint,vec3(.104,.369,.277),.61);
        }
        if(night>.48 && path)paint=mix(paint,vec3(.234,.501,.657),.69*night);
        base.rgb=paint;
        lightness=shade<.466?.57:(shade<.728?.789:1.03);
        if(world.y<.1)lightness*=.64;
    }else if(mode==22){
        // Fescue, fern shadow, sedge, flowering brome, rust and rushes.
        // The vein UV still reaches the sun on a short, arching leaf.
        vec3 blade=vec3(.372,.729,.161);
        if(meta.y>.5)blade=vec3(.19,.628,.224);
        if(meta.y>1.5)blade=vec3(.362,.584,.247);
        if(meta.y>2.5)blade=vec3(.586,.7,.137);
        if(meta.y>3.5)blade=vec3(.816,.455,.158);
        if(meta.y>4.5)blade=vec3(.331,.557,.199);
        float high=UV.x+.147*(spread-.36);
        if(meta.y>5.5){
            blade=meta.y>6.5?vec3(.997,.722,.187):vec3(.663,.643,.157);
            if(spread<.217 && meta.y<6.5)blade=vec3(.402,.62,.163);
        }
        vec3 root_ink=meta.y>5.5?vec3(.256,.239,.057):vec3(.041,.226,.12);
        base.rgb=mix(root_ink,blade,smoothstep(.093,.917,high));
        base.rgb*=.842+.255*spread;
        if(high>.918)base.rgb+=vec3(.199,.141,.023)*smoothstep(.906,1.117,high);
        if(high>1.064 && meta.y>5.5)base.rgb+=vec3(.14,.19,.221);
        if(domain.z>.5){
            float growth=smoothstep(.06,.93,high);
            if(meta.y<5.5)base.rgb=herbage(normal_plane,clamp(.21*spread+.806*growth,.0,1.))*(.69+.38*growth);
            float ice=smoothstep(.048,.681,frost(normal_plane,world.y));
            vec3 white=mix(vec3(.472,.621,.784),vec3(1.04,1.074,1.098),growth);
            base.rgb=mix(base.rgb,white*(.877+.213*spread),ice);
        }else if(meta.y<5.5){
            float dry=smoothstep(.315,.444,normal_plane.x);
            vec3 straw=mix(vec3(.259,.166,.082),vec3(.897,.574,.173),smoothstep(.071,.96,high));
            base.rgb=mix(base.rgb,straw*(.787+.247*spread),dry);
        }
        lightness=.801+.329*smoothstep(.489,.885,meta.x);
    }else if(mode==1||mode==25){
        float k=floor(meta.x+.1);
        vec2 tiling=UV;
        if(mode==25){
            vec3 side=abs(normalize(cross(dFdx(world),dFdy(world))));
            vec2 axis=side.y>.81?dyed.xz:(side.x>side.z?dyed.zy:dyed.xy);
            tiling=axis*(k==39.?.333:.45);
        }
        base=tile(k,tiling);
        lightness=meta.y;
        if(k>=16.&&k<=19.){
            emit=clamp(dot(base.rgb,vec3(.62,.81,.28))-.23,0.,1.);
        }
        if(k==32.||k==33.||k==34.||k==41.)emit=.98;
        if(k==23.)lightness*=.71;
        if(k<=15.||k==29.||k==30.||k==26.||k==24.||k==25.){
            vec2 wall=vec2(dyed.x+.74*dyed.z,dyed.y-.29*dyed.z+.24*dyed.x);
            float stain=textureLod(wash,wall*.045,2.16).r;
            // Discard fine relief close up; retain the building's dark timbers.
            float dye=dot(base.rgb,vec3(.27,.59,.14));
            float mass=floor(.41+5.5*dye)/5.5;
            if(press!=1)base.rgb=mix(base.rgb,base.rgb*(.056+mass)/(.056+dye),.79*(1.-detail));
            base.rgb*=stain<.352?.786:1.;
            if(k==4.&&stain>.63)base.rgb+=vec3(.041,.038,.008);
            if((k==3.||k==2.||k==30.)&&stain<.331)base.rgb*=vec3(.74,.95,.89);
        }
        if(k==11.){
            float moss=seed(floor(world.xy*.47)+floor(world.z*.71));
            float shade=seed(floor(world.xz*.19+world.y*.04));
            float belt=smoothstep(.24,.74,moss*.54+shade*.53+.36-world.y*.023);
            base.rgb=mix(base.rgb,vec3(.131,.254,.182)*(.83+shade*.58),belt*.63);
            if(meta.x>11.05){
                vec2 slope=vec2(dyed.x+.33*dyed.z,dyed.y+.13*dyed.z);
                vec3 tufts=textureLod(wash,slope*vec2(.029,.077),1.64).rgb;
                float cover=meta.x-11.+tufts.r*.47+tufts.g*.22;
                vec3 turf=tufts.g<.43?vec3(.182,.414,.276):vec3(.456,.656,.227);
                if(cover>1.03)turf=vec3(.606,.796,.308);
                base.rgb=mix(base.rgb*vec3(.83,.963,1.09),turf,smoothstep(.541,.623,cover));
                lightness=clamp(lightness,.69,1.01);
            }
        }
        if(k==3.||k==8.){
            lightness*=1.-.23*gloom;
            // The citadel gains value separation as it shrinks on the horizon.
            float far=smoothstep(36.,112.,dist);
            if(k==3.){
                float key=floor(meta.y*6.+.31)/6.;
                vec3 limestone=key>.90?vec3(.711,.703,.631):(key>.736?vec3(.43,.46,.521):vec3(.162,.218,.321));
                base.rgb=mix(base.rgb,limestone,far*.8);
                lightness=mix(lightness,.981,far*.836);
            }else base.rgb*=1.-.268*far;
        }
    }else if(mode==16){
        if(abs(stipple)<.999){
            float rank=fract(dot(floor(FRAGCOORD.xy),vec2(.754877666,.56984029)));
            if(stipple>0.?rank>=stipple:rank<1.+stipple)discard;
        }
        if(meta.x<.5){
            // Knots and long, broken bark furrows on the twisted limb, not its projection.
            base=tile(40.,UV);
            float moss=texture(brush,dyed.xz*.412-dyed.y*.27).b;
            lightness=meta.y*(.84+.28*spread);
            if(abs(center-11.)<.4||abs(center-13.)<.4){
                float scars=textureLod(brush,vec2(dyed.x+dyed.z,dyed.y*3.)*.127,1.49).b;
                if(scars>.364)base.rgb=mix(base.rgb,vec3(.857,.763,.602),.83);
            }
            if(moss>.764 && meta.y>.77){base.rgb=mix(base.rgb,vec3(.33,.39,.16),.65);}
        }else{
            bool fir=meta.x>1.5&&meta.x<2.5;
            bool hedge=meta.x>2.5;
            // Lobed volume; brush coordinates stay fixed to the branch as it sways.
            vec2 slope=vec2(dyed.x+.32*dyed.z, -dyed.y+.28*dyed.z);
            vec2 slope2=vec2(dyed.z-.26*dyed.y, -.683*dyed.x-dyed.y);
            float brush_lod=clamp(log2(max(.01,dist*(hedge?.134:.061))),1.42,2.85);
            if(press==1){
                // Far leaves reduce to broad lobes; keep two contrasts in
                // the crown instead of pinpricks against a moving sky.
                brush_lod+=.64*smoothstep(14.,60.,dist)+.33*(1.-finish.x);
                slope=chip(slope,vec2(8.));slope2=chip(slope2,vec2(8.));
            }
            if(press==3)brush_lod+=dials.y*.91;
            vec3 marks=textureLod(brush,slope*(hedge?.331:.156),brush_lod).rgb;
            vec3 highlights=textureLod(brush,slope2*(hedge?.62:.283),brush_lod+.2).rgb;
            float cut=marks.g*.61+highlights.g*.39;
            vec3 ln=vec3(normal_plane.x,meta.y,normal_plane.y);
            float edge=abs(dot(ln,d));
            float fuzzy=1.-smoothstep(.09,.72,edge);
            if(cut<.216+fuzzy*.276+(fir?.062:.0)-.083*smoothstep(23.,60.,dist))discard;
            float v=.285+.365*meta.y+.196*(-ln.x-.24*ln.z);
            v+=.573*(marks.r-.51)+.248*(highlights.r-.51)+.11*(marks.b-.51)+.063*spread;
            if(fir)v+=.047;else v+=.087;
            // Narrow flecks of reflected sky break up the shaded skirts.
            v=max(v,.106+.17*marks.r+.127*highlights.g-.065*(1.-detail));
            if(hedge)v+=.062;
            float masses=v<.24?1.:(v<.451?3.:(v<.64?6.:(v<.803?8.:10.)));
            float level=clamp(floor(mix(masses,floor(v*12.+.26),detail)+.41),.0,11.);
            if(press==1)level=clamp(floor(mix(v*12.,masses,detail)+.21),.0,11.);
            if(press==2 || press==3)level=masses;
            base=texture(leafinks,vec2((level+.5)/12.,(floor(center+.5)+.5)/16.));
            if(center>7.6 && center<10.5 && highlights.g>.627 && marks.g>.621){
                base.rgb=marks.r>.59?vec3(1.,.719,.47):mix(vec3(.543,.084,.167),vec3(.983,.262,.287),step(.44,marks.r));
            }
            // Flecks of blossom, pale poplar bark and the high sun-facing
            // planes on a cedar. Ink remains fixed to the bough in wind.
            if((center>9.5 && center<10.5 || center>11.5 && center<12.5) && marks.b>.635 && highlights.r>.516)
                base.rgb=mix(base.rgb,vec3(1.,.871,.729),.719);
            lightness=1.124;
        }
    }else if(mode==27){
        vec3 normal=normalize(cross(dFdx(world),dFdy(world)));
        normal*=dot(normal,-d)<0.?-1.:1.;
        base.rgb=stone_face(dyed,normal,.0,step(2.51,meta.x));
        lightness=mix(.617,1.09,meta.y);
    }else if(mode==26){
        // Deep cold water, silver combs, broken skirts and blown spray.
        // UV.y measures travelled metres from the spring above the brink.
        float pace=t;
        float rapid=smoothstep(.0,.596,meta.y);
        float speed=7.39;
        vec2 stream=vec2(UV.x,UV.y-pace*speed);
        float streak=textureLod(wash,stream*vec2(.213,.027),1.62).g;
        float comb=textureLod(brush,stream*vec2(.743,.121),1.32).r;
        float spew=textureLod(wash,stream*vec2(.496,.17),.77).b;
        float spray=.52*streak+.32*comb+.16*spew;
        if(meta.y<1.5){
            float seam=abs(UV.x-meta.x-.063*sin(world.y*.594)-.101*(comb-.37));
            float tongue=.663+.184*streak+.269*spray+.086*sin(15.413*UV.x+world.y*.527+.296*pace);
            if(abs(UV.x)>tongue || (rapid>.02 && seam<.162 && seam+spray*.28<.207))discard;
            float mist=smoothstep(.0,.122,meta.y)*.68+.3*rapid;
            float lace=step(.623-.169*mist,spray);
            vec3 river=mix(vec3(.056,.211,.256),vec3(.487,.733,.753),streak);
            river=mix(river,vec3(.662,.805,.811),mist*.837);
            base.rgb=mix(river,vec3(.924,.946,.877),lace*(.466+.383*rapid));
            base.rgb*=.769+.371*streak+.091*step(.617,spew);
            lightness=.766+.19*streak+.17*lace;
        }else{
            float rank=dot(UV,UV);
            if(meta.y>2.5){
                float smoke=textureLod(wash,UV*.358+vec2(meta.x,.423*pace),1.98).g;
                if(rank+1.82*(1.-smoke)+.4*spew>1.64)discard;
            }else if(rank>.92 || spray<.361+meta.x*.194)discard;
            base.rgb=mix(vec3(.356,.589,.653),vec3(.918,.962,.97),smoothstep(.242,.64,spray));
            lightness=.811+.216*spray;
        }
    }else if(mode==3){
        // Parallel, broken ripples and a narrow trail below the sun / garnet moon.
        float time=floor(t*2.)*.296;
        vec2 cell=floor(dyed.xz*vec2(1.64,9.68));
        float wave=cell.y;
        float f=seed(cell+floor(vec2(.43*time+sin(wave),1.48*time+sin(cell.x))));
        // Near the eye break broad reflections into shorter strokes rather
        // than magnifying one distant highlight into a giant rectangle.
        vec2 here=floor(dyed.xz*vec2(8.6,34.));
        float foam_seed=seed(here+floor(vec2(1.5*time,2.1*time)));
        float ripple=seed(vec2(floor((here.x+sin(here.y*.23)*3.)*.64),floor(here.y*.5-time*2.)));
        f=mix(f,.31*f+.21*foam_seed+.48*ripple,1.-smoothstep(.96,6.33,dist));
        float lake=sin(dyed.x*.36+dyed.z*.992+.85*time)*.16;
        float gloom_band=clamp(.53+lake+.43*f+d.y*.38,0.,1.);
        vec3 low=mix(vec3(.039,.167,.205),vec3(.109,.392,.363),gloom_band);
        vec3 high=mix(vec3(.13,.407,.49),vec3(.537,.807,.724),gloom_band);
        float far=smoothstep(-.54,.06,d.y+f*.108+lake*.1);
        base.rgb=mix(low,high,far*.86);
        if(domain.z>.5){
            // Opposite bank and foliage, seen in wind-broken reflection.
            vec3 mirror=d+vec3(.037*(f-.37),.082*(f-.47),.027*(f-.51));
            float trees=max(max(banks(world,mirror,3.66),banks(world,mirror,8.64)),.94*banks(world,mirror,14.733));
            trees=max(trees,max(.82*banks(world,mirror,24.72),.66*banks(world,mirror,54.1)));
            float depth=-textureLod(floor_plate,world.xz/482.+.5,.0).r;
            vec3 water=mix(vec3(.034,.214,.224),vec3(.147,.424,.306),f);
            vec3 wet=mix(vec3(.166,.286,.171),vec3(.397,.434,.189),f);
            base.rgb=mix(base.rgb,water,trees*.841);
            base.rgb=mix(base.rgb,wet,(1.-smoothstep(.0,.977,depth))*.65);
            if(depth+.227*ripple<.31 && foam_seed>.68)base.rgb+=vec3(.213,.219,.174);
        }
        float glint=abs(dot(normalize(d.xz),vec2(.97705,-.213)));
        float sunpath=(1.-smoothstep(.002,.093,glint))*step(.234,-d.z);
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
        // UV/UV2 contain face ink, not a reference to a view-dependent atlas.
        base.rgb=vec3(UV,meta.x);
        lightness=1.05;
        if(mode==28 && meta.y>.0){
            base.rgb=mix(base.rgb*.66,vec3(.82,.802,.741),center);
            lightness=.914+.188*center;
        }
        if(mode==6){
            lightness=spread<.38?.865:1.061;
            if(domain.z>.5){
                float light=clamp(base.g*.91+.18*spread,.04,.99);
                if(base.g>base.b && base.g>base.r)base.rgb=herbage(normal_plane,light);
                base.rgb=mix(base.rgb,vec3(.693,.804,.966)*(.589+.59*light),smoothstep(.061,.733,frost(normal_plane,world.y)));
            }else if(room<.5 && base.g>base.r && base.g>base.b){
                float warm=smoothstep(.315,.444,normal_plane.x);
                base.rgb=mix(base.rgb,vec3(.941,.634,.284)*(.167+.971*base.g),warm);
            }
        }
        if(mode==5||mode==12){emit=1.;}
        if(mode==11){base.rgb+=vec3(.056,.168,.16);emit=.98;}
        if(mode==19){base.rgb=mix(base.rgb,vec3(1.,.95,.76),.8);emit=.93;}
        if(mode==20){base.rgb+=vec3(.37,.074,.031);emit=.72;}
        if((base.r>.935&&base.g>.492)||(base.b>.82&&base.g>.75))emit=max(emit,.748);
    }
    if(mode==17){
        // Marble, bronze and stained glass: sculpted planes take real
        // light. Pale stone is reflective, not a self-lit white cutout.
        vec3 rock=normalize(cross(dFdx(world),dFdy(world)));
        rock*=dot(rock,-d)<0.?-1.:1.;
        float sunlit=dot(rock,vec3(-.491,.694,.521));
        float patina=textureLod(wash,vec2(dyed.x+.73*dyed.z,dyed.y)*.193,1.48).r;
        float stain=.78+.19*patina+.14*step(.673,patina);
        lightness=(.813+.331*sunlit+.092*max(.0,rock.y))*stain;
        emit=base.b>.82 && base.r<.52?.76:.0;
        base.rgb+=vec3(.087,.092,.04)*max(0.,sunlit);
    }
    if(mode==18||mode==23){
        // Cloth, skin and travelling light have a real common surface normal,
        // including the newly posed fingers, braids and the back of a mantle.
        vec3 norm=normalize(cross(dFdx(world),dFdy(world)));
        norm*=dot(norm,-d)<0.?-1.:1.;
        float sunlit=clamp(dot(norm,vec3(-.54,.58,.61)),0.,1.);
        float rim=max(0.,dot(norm,vec3(.72,.31,-.57)));
        lightness*=.754+.325*sunlit;
        base.rgb+=vec3(.076,.123,.148)*rim*rim;
        if(mode==23)base.rgb=mix(base.rgb*vec3(.716,.738,.971),base.rgb*vec3(1.17,1.04,.873),sunlit);
    }
    if(base.a<.49)discard;
    // Broad leaf and grass planes take their orientation from the parent
    // plane. Per-blade Lambert light here would sparkle on every wind tick.
    bool growing_surface=mode==22 || mode==6 || (mode==16 && meta.x>.5);
    if(growing_surface)face=vec3(.0,1.,.0);
    if(mode==24)face=normalize(mix(face,normalize(hill_face),.81));
    if(press==1 && emit<.55){
        float half_light=dot(face,vec3(-.479,.558,-.678));
        float facet=mix(.56+.44*max(.0,half_light),.59+.44*step(.09,half_light),dials.y);
        float face_light=growing_surface?.89:mix(.21,1.,facet);
        lightness*=.39+.76*face_light;
        // Deepen mortar and split the near leaves into local islands of
        // tone. Above the footprint limit only the big masses survive.
        float albedo=value_of(base.rgb);
        float focus=1.-smoothstep(.06,.237,footprint);
        float bump=(stair(albedo,8.)-albedo)*.58+(albedo-.307)*.29;
        base.rgb=max(vec3(.0),base.rgb+bump*finish.x*focus);
    }
    if(press==2){
        float plate_key=max(.0,dot(face,vec3(.665,.671,.33)));
        lightness*=.8+stair(plate_key,dials.x)*.47;
        base.rgb=poster(base.rgb,dials.x+2.);
    }
    if(press==3){
        float bank=mix(1.,.83+.33*step(.73,lightness),dials.z);
        lightness*=bank;
        base.rgb=poster(base.rgb,dials.x+3.);
    }
    if(room<.5 && gloom<.93 && (mode<8||mode>15)){
        float penumbra=sin(.069*dyed.x+.092*dyed.z-.032*floor(t))+.546*sin(.177*dyed.x-.04*dyed.z+.021*floor(t));
        lightness*=1.-.092*smoothstep(-.076,1.073,penumbra)*(1.-night);
    }
    vec3 amb=mix(vec3(1.026,1.001,1.026),vec3(1.188,.764,.676),shine.w*.94);
    amb=mix(amb,vec3(.255,.408,.738),night);
    amb=mix(amb,vec3(.624,.454,.533),.91*gloom);
    amb*=mix(vec3(1.),vec3(.656,.751,.879),weather.w*(1.-night*.64));
    amb*=vec3(1.,1.,1.)+weather.z*vec3(.46,-.079,-.34)+weather.y*vec3(.191,.22,.12);
    if(room<.5 && mode!=23 && mode!=5){
        float noon=(1.-night)*(1.-gloom);
        float shade=.0;
        if(domain.z>.5 && mode!=3 && mode!=26){
            shade=max(lee(world,2.63),max(lee(world,5.96),lee(world,10.51)));
            shade=max(shade,max(.936*lee(world,16.9),.811*lee(world,26.129)));
        }
        // Curl the penumbra continuously in metres. A thresholded nearest
        // mip here used to print large square texels on an empty meadow.
        vec2 wind=dyed.xz-vec2(.09,.055)*floor(t);
        float curl=sin(.133*wind.x-.187*wind.y)+.396*cos(.463*wind.x+.119*wind.y);
        float cloud=sin(.176*wind.y+.071*wind.x+curl)+.76*cos(.083*wind.x+.081*wind.y-.53*curl);
        float bank_shade=.371*smoothstep(-.616,1.158,cloud);
        float shadow=max(bank_shade,shade);
        if(mode==24 && hill_face.y<.8)shadow*=.481;
        if(mode==27)shadow*=.548;
        if(press==1){
            shadow=max(bank_shade,mix(shade,smoothstep(.217,.766,shade),dials.y*.79));
            if(shelter>.0 && mode!=3 && mode!=26){
                shadow=max(shadow,shelter*blocker_sun(world+face*.112));
            }
        }else if(press==2)shadow=stair(shadow,dials.x);
        vec3 gold=mix(vec3(1.145,1.067,.895),vec3(.456,.597,.768),shadow);
        if(press==0){
            vec3 leaf=mix(vec3(.974,1.008,1.075),vec3(1.302,1.108,.752),dials.y);
            vec3 cool=mix(vec3(.648,.613,.496),vec3(.264,.582,1.04),dials.z);
            gold=mix(leaf,cool,shadow);
        }
        if(press==1)gold=mix(vec3(1.29,1.091,.909),vec3(.266,.344,.644)+.22*dials.z,shadow);
        // Old gold on the lip, cold blue-white down the plunge. Keep
        // white spray distinct from orange wick and candle particles.
        if(mode==26)gold=mix(gold,vec3(.776,.957,1.17),.49+.416*smoothstep(.12,.7,meta.y));
        amb*=mix(vec3(1.),gold,noon);
        if(mode==16 && meta.x>.5)amb*=mix(vec3(1.),vec3(.937,.996,.907),noon);
        if(mode==22||mode==24){
            // Reflected skylight is cyan, not an extra multiply by the
            // colour of wet slate. Let gold stay warmer in the sun.
            amb+=vec3(.006,.063,.021)*shadow*noon;
        }
    }
    if(room>.5){
        amb=vec3(.206,.211,.414);
        if(room>1.5&&room<2.5)amb=vec3(.49,.408,.501);
        if(room>2.5&&room<3.5)amb=vec3(.329,.23,.391);
        if(room>3.5)amb=vec3(.134,.24,.4);
        if(room>4.5)amb=mix(vec3(.387,.364,.52),vec3(.181,.155,.346),night);
    }
    vec3 lux=vec3(0.);
    if(press==1){
        // Cool sky bounce from the *other* side, even indoors and after
        // dusk. Retain the shapes under the eaves rather than lifting black.
        float bounce_key=stair(.5+.5*dot(face,vec3(.78,.212,.588)),dials.x);
        float midnight=room>.5?.83:night;
        amb*=mix(vec3(1.,.99,1.),vec3(.382,.434,.84),midnight);
        amb+=vec3(.12,.172,.339)*bounce_key*dials.z*(.83+midnight);
        amb*=.64+.68*dials.z;
    }
    if(room<.5){
        float sunless=(1.-night)*(1.-gloom);
        amb*=mix(vec3(.79,.774,.838),vec3(.53,.562,.651),sunless);
        amb*=mix(vec3(1.),vec3(.61,.59,.789),gloom);
        // Narrow, low gold light on the crown of a bank. Dark blue lee.
        float rim_light=max(.0,dot(face,vec3(.774,.192,-.57)));
        amb+=vec3(.176,.088,.036)*rim_light*rim_light*sunless;
    }
    vec3 bounce=vec3(0.);
    bool reflect_floor=((mode==0||mode==24)&&night>.03&&dist<50.) || (room>.5 && world.y<.04 && mode==1 && (meta.x==30.||meta.x==29.||meta.x==25.));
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
            // Six levels over a 7–9 second respiration; no independent
            // high-frequency noise per fragment or camera-relative dimming.
            float beat=1.+.021*floor(3.*sin(t*.817+r*.52+flame.y*.43)+.5);
            float k=max(0.,1.-length(delta)/max(.001,radius*beat));
            vec3 tone=flame.w<0.?vec3(.34,1.16,1.38):mix(vec3(2.28,1.05,.364),vec3(2.46,.913,.456),night*.83);
            if(press==1){
                vec3 source=flame.w<0.?vec3(.24,1.31,1.98):vec3(2.92,1.072,.508);
                lux+=torch_ink(source,k,delta,face,world,shelter);
            }else if(press==2)lux+=tone*stair(k*k,dials.x*2.);
            else if(press==3)lux+=tone*k*stair(k,dials.x);
            else lux+=tone*k*k;
            if(reflect_floor){
                vec3 ray=vec3(flame.x,world.y*2.-flame.y,flame.z)-observer;
                float diff=length(ray.xz*(observer.y-world.y)/max(.12,-ray.y)+observer.xz-world.xz);
                float b=max(.0,1.-diff/3.49);
                bounce+=b*b*smoothstep(.0,.24,k)*(flame.w>0.?vec3(.872,.263,.127):vec3(.11,.43,.51));
            }
        }
        lux*=1.-smoothstep(66.,130.,dist);
        if(room<.5)lux*=min(1.3,.179+1.01*night+.62*gloom);
        else lux*=(room>4.5?.795:1.12);
        for(int i=0;i<3;i++){
            vec4 b=motes[i];
            float k=max(0.,1.-length(b.xyz-world)/max(.01,abs(b.w)));
            lux+=k*k*(b.w<0.?vec3(.32,1.68,2.31):vec3(2.55,.533,.19));
        }
        // No camera-following pool of light in daylight. A lit lantern
        // and real spell light have continuous falloff, not circular steps.
        float fall=1.-smoothstep(.04,8.73,dist);
        vec3 torch=shine.x*vec3(1.41,.761,.279)+shine.y*vec3(.192,.725,.91)+shine.z*vec3(.16,.831,1.09);
        if(press==1 && value_of(torch)>.0)lux+=torch_ink(torch,fall,-view_dir,face,world,shelter);
        else lux+=fall*fall*torch;
        if(room>.5)lux+=vec3(.015,.024,.029);
    }
    // Cel-lit texture ramps; the palette and contours live in the texels themselves.
    // The shade belongs to the surface, never to a camera-distance band.
    float broad_ink=stair(lightness,dials.x);
    float fine=stair(lightness,2.*dials.x);
    float ramp=broad_ink;
    if(press==0){
        // Two strokes of different widths: the half-tone is painted over
        // the flat key. Fine bands survive in a receding facade.
        float ratio=mode==0 || mode==24?.32:smoothstep(11.,36.,dist);
        ramp=mix(broad_ink,fine,ratio);
    }
    if(press==1)ramp=mix(broad_ink,fine,.31*(1.-dials.y));
    if(press==2 || press==3)ramp=.315+.775*stair(clamp(lightness-.071,.0,1.),dials.x);
    ramp=max(.073,ramp);
    // Separate the sunlit side into gold leaf, lilac half-light and blue ink.
    if(room<.5 && (mode==0 || mode==1 || mode==6 || mode==16 || mode==17 || mode==22)){
        float k=smoothstep(.49,1.07,ramp);
        if(mode==22)k=.57+.43*k;
        amb*=mix(vec3(.593,.606,.831),vec3(1.075,1.023,1.02),k);
        if(mode==1 && (meta.x<16.||meta.x>22.)){
            float eaves=.77+.248*step(.35,textureLod(wash,vec2(world.x+world.z,world.y)*.032,2.).r);
            amb*=eaves;
        }
    }
    vec3 reflectance=base.rgb*mix(vec3(.77,.864,1.18),vec3(1.02,1.,.985),clamp((ramp-.4)*1.83,0.,1.));
    if(mode==8||mode>=18&&mode<=20){
        // Light cloth without erasing facial pixels in bright highlights.
        if(room>.5){amb+=room>1.5&&room<2.5?vec3(.16,.145,.159):vec3(.36,.273,.271);}
        lux=min(vec3(.44,.45,.51),lux*.49);
    }
    vec3 shadow_tint=vec3(.018,.013,.048)*max(.0,1.14-ramp);
    vec3 color=reflectance*(ramp*amb+lux)+clamp(lux-.33,vec3(0.),vec3(3.))*.038+shadow_tint;
    if(reflect_floor){
        vec3 inlay=textureLod(brush,dyed.xz*vec2(.144,.51),1.74).rgb;
        float wet=step(.627,inlay.g+.27*inlay.b);
        color+=wet*(lux*.061+bounce*inlay.r*.77)*(room>.5?.74:night*(1.-smoothstep(26.,50.,dist)));
    }
    if(weather.x>.001 && mode==24){
        // Wet flagstones use a world-locked mask, never an eye-distance LOD.
        float damp=smoothstep(.42,.71,textureLod(wash,dyed.xz*.121,1.21).g);
        color*=1.-weather.x*(.11+.15*damp);
        color+=weather.x*damp*(.091*lux+vec3(.043,.052,.097)*(1.-.53*night));
    }
    color=mix(color,max(color,base.rgb*1.09),emit);
    if(press==1){
        float blue=1.-smoothstep(.04,.392,value_of(color));
        color*=mix(vec3(1.049,.985,.982),vec3(.844,.872,1.057),blue);
        color+=vec3(.011,.009,.051)*blue*dials.z;
        // Distinct bright core, warm radiance and cool transmitted light.
        color+=max(vec3(.0),lux-.259)*vec3(.158,.125,.173)*dials.w;
        color+=max(base.rgb-.29,vec3(.0))*emit*.261;
    }
    if(press==2){
        color=incisions(color,plane_coords(dyed,face),footprint,value_of(lux));
        color*=1.184-.383*dials.y;
    }
    if(room<.5 && mode!=23){
        // Split toning: cool the stone shadows and keep cloth warm, but
        // don't push all pigments through grey before the palette lookup.
        float L=dot(color,vec3(.261,.607,.132));
        float blue=1.-smoothstep(.118,.551,L);
        float noon=(1.-night)*(1.-gloom)*(1.-.81*emit);
        bool growing=mode==22||mode==6||mode==24||(mode==16&&meta.x>.5);
        float chroma=growing?1.061:((mode==3||mode==26)?1.17:.937);
        vec3 dry=mix(vec3(L),color,chroma);
        dry*=mix(vec3(1.021,1.,.958),vec3(.879,.958,1.04),blue);
        dry+=vec3(.008,.022,.038)*blue;
        if(growing)dry+=vec3(.011,.036,.011)*blue;
        color=mix(color,dry,noon);
    }
    vec3 haze=mix(vec3(.247,.511,.625),vec3(.117,.167,.316),night);
    haze=mix(haze,vec3(.76,.498,.525),shine.w*.792);
    haze=mix(haze,vec3(.58,.227,.322),gloom);
    // Reversed depth hierarchy: dark, joined foreground shapes; distant
    // gables, hats and castellations keep their light/dark breaks in the air.
    // Close banks of air overlap in depth, and dissolve at walking distance.
    float amount=.187*smoothstep(7.,98.,dist)+.312*smoothstep(71.,186.,dist)+.491*smoothstep(166.,291.,dist);
    if(room<.5){
        float close=(1.-smoothstep(2.2,12.,dist))*(1.-.47*night);
        if(mode==0||mode==24||mode==1&&meta.x<2.)close=.233;
        if(mode==6||mode==16||mode==22)close*=.29;
        float paper=dot(base.rgb,vec3(.27,.59,.14));
        if(mode==1||mode==16||mode==6||mode==22||mode==24||mode==25||mode==0){
            float weight=close*(1.-emit)*(.87-.52*step(.58,paper));
            vec3 fore=color*vec3(.639,.748,.836)+vec3(.019,.03,.061);
            color=mix(color,fore,weight);
        }
        if(mode==1||mode==25){
            float distance_ink=smoothstep(28.,122.,dist);
            amount*=.83;
            color=mix(color,max(vec3(.0),(color-.225)*1.43+.204),distance_ink);
            if(meta.x>10.8&&meta.x<11.2)amount+=.23*smoothstep(30.,161.,dist);
        }
    }else{
        haze=room<1.5?vec3(.095,.227,.312):vec3(.219,.134,.253);
        if(room>3.5)haze=vec3(.086,.254,.291);
        if(room>4.5)haze=vec3(.175,.102,.167);
        amount=.61*smoothstep(7.,61.,dist);
    }
    float cover=weather.w*(1.-gloom*.74);
    haze=mix(haze,mix(vec3(.571,.655,.76),vec3(.147,.187,.291),night),.54*cover);
    haze=mix(haze,mix(vec3(.984,.641,.37),vec3(.316,.176,.239),night),weather.z*.91);
    float outlook=domain.z>.5?1.-smoothstep(9.,66.,observer.y):1.;
    amount+=smoothstep(3.,71.,dist)*(.108*cover+.291*weather.z+.157*weather.y);
    if(room<.5&&domain.z>.5){
        float mist=clamp(.235*cover+.343*weather.x+.41*weather.y+.52*weather.z,0.,.82);
        amount+=mist*smoothstep(1.85,42.,dist)*(.48+.52*outlook);
        float hollow=(1.-smoothstep(1.,29.,max(.0,world.y)))*smoothstep(14.,78.,dist);
        amount+=.068*hollow*(1.-.6*cover)*outlook;
        // Deep green-blue on the close shore, glacial blue high up.
        // Each slope keeps its value grouping through the intervening air.
        vec3 falloff=mix(vec3(.113,.446,.417),vec3(.318,.594,.756),smoothstep(56.,238.,dist));
        haze=mix(haze,falloff,.684*(1.-night)*(1.-shine.w)*(1.-gloom)*(1.-cover));
        amount=mix(amount,min(1.,amount*(.516+.237*outlook)+.008),1.-smoothstep(149.,259.,dist));
    }
    if(room<.5 && mode==16){
        // Fade to the same air as the slope before silhouette retirement.
        amount+=.407*smoothstep(122.,194.,dist*tier_scale);
    }
    if(press==1){
        vec3 ether=mix(vec3(.416,.459,.689),vec3(.129,.135,.326),night);
        if(room>.5)ether=vec3(.273,.221,.353);
        haze=mix(haze,ether,.624);
        amount+=.17*smoothstep(8.,72.,dist)*(1.-.496*night);
    }else if(press==2){
        amount=mix(amount,stair(amount,6.),.72);
        haze=mix(haze,vec3(.782,.736,.596)*(.98-.603*night),.31);
    }else if(press==3){
        // Separate planes read as bands of scenery with a chromatic key.
        float layer_key=stair(smoothstep(5.3,146.,dist),4.);
        amount=mix(amount,stair(amount,6.),dials.z);
        color=mix(color,vec3(.246,.411,.854)*(.98-.61*night),dials.z*layer_key*.379);
    }
    amount*=mix(.24,1.76,finish.z);
    if(room<.5){
        // Saturated, nested layers. Cap extinction so crenellations and
        // valleys remain separate even with the mist dial at its last stop.
        float distant=smoothstep(54.,252.,dist);
        vec3 fore=mix(vec3(.037,.232,.264),vec3(.052,.117,.226),night);
        vec3 far=mix(vec3(.23,.289,.564),vec3(.119,.131,.35),night);
        float plume=textureLod(wash,dyed.xz*.0083+world.y*.0042,2.38).g;
        float height=smoothstep(.0,47.,world.y+13.*plume);
        vec3 veil=mix(fore,far,.14+.644*distant+.183*height);
        veil=mix(veil,vec3(.429,.196,.248),.67*shine.w);
        veil=mix(veil,vec3(.194,.043,.186),gloom*.69);
        haze=mix(haze*vec3(.443,.537,.676),veil,.669);
        float shelf=smoothstep(.395,.607,plume+.134*height);
        haze*=.809+.353*shelf;
        amount=min(amount,.46+.21*distant+.071*cover);
        float sunless=(1.-night)*(1.-gloom);
        // A cool toe and a compressive shoulder, not a grey screen veil.
        vec3 rich=color*vec3(.981,1.037,1.097);
        rich=mix(rich,rich/(.94+rich*.48),.68*sunless);
        color=mix(rich,color,clamp(emit+.714*value_of(lux),.0,1.));
    }
    amount=min(.961,amount);
    float local_glow=emit*(1.-smoothstep(69.,182.,dist));
    color=mix(color,haze,amount*(1.-.78*local_glow));
    if(dist>.78&&room!=2.&&room<5.){
        vec3 eye=observer;
        float beat=floor(t);
        float extent=min(dist,58.);
        float fog=layer(eye+d*extent*.92,beat,room,night)*.52;
        fog+=layer(eye+d*extent*.621,beat,room,night)*.29;
        fog+=layer(eye+d*extent*.329,beat,room,night)*.19;
        fog*=smoothstep(.68,9.36,dist);
        // Daylight burns holes in the banks. Keep the first wisps close
        // without turning every dry noon by a stream into white weather.
        if(room<.5 && domain.z>.5)fog*=(.267+.331*night+.288*cover)*(.36+.64*outlook);
        color=mix(color,haze+vec3(.065,.089,.139),fog*(.12+1.2*finish.z)*(1.-.72*emit));
    }
    color=min(color,vec3(.831))+.185*(1.-exp(-max(color-.831,vec3(0.))*5.37));
    if(room<.5 && domain.z>.5 && dist>134. && range_eye.z>11.){
        float ridge=low_mask(d.y);
        // Break long low-detail banks into their own silhouettes before
        // reaching the edge of the loaded valley, including from above.
        float far_ink=smoothstep(163.,253.,dist);
        color=mix(color,low_ranges(d,night,shine.w,weather.w,gloom),ridge*far_ink);
    }
    if(mode==23)color=floor(42.*base.rgb+.5)/42.;
    ALBEDO=max(color,vec3(.018,.015,.043));
}
