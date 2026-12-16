shader_type canvas_item;
render_mode unshaded;
#include "press.gdshaderinc"
uniform vec2 cell;
uniform sampler2D palette : filter_nearest,repeat_disable;
float diff(vec3 a,vec3 b){vec3 d=a-b;return dot(d*d,vec3(.29,.59,.12));}
vec2 cube(vec3 c,float n){
    vec3 id=floor(clamp(c,vec3(0.),vec3(1.))*(n-1.)+.5);
    return (vec2(mod(id.b,8.),floor(id.b*.125))*n+id.rg+.5)/(n*8.);
}
vec3 ink(vec3 c){return textureLod(palette,cube(c,64.),.0).rgb;}
float max4(vec4 v){return max(max(v.x,v.y),max(v.z,v.w));}

// Tempera: trace a brush along the least-changing direction. A stray speck
// can join four agreeing neighbours; a glint or rung against the sky cannot.
vec3 tempera(vec3 first,vec3 last,vec2 uv,vec3 c,vec3 a,vec3 b,vec3 u,vec3 v,float pen,float rim){
    vec4 w=1.-smoothstep(.0024,.039,vec4(diff(a,c),diff(b,c),diff(u,c),diff(v,c)));
    vec3 family=(a*w.x+b*w.y+u*w.z+v*w.w+c*1.56)/(1.56+dot(w,vec4(1.)));
    vec3 mean=(a+b+u+v)*.25;
    float scatter=diff(a,b)+diff(u,v)+diff(a,u)+diff(b,v);
    float lonely=(1.-smoothstep(.007,.043,scatter))*(1.-smoothstep(.009,.046,diff(c,mean)));
    vec3 color=mix(c,mix(family,mean,.68*lonely),min(1.,finish.x*1.28));
    float join=1.-smoothstep(.003,.054,diff(first,c)+diff(last,c));
    color=mix(color,(first+last)*.5,dials.w*join*.69);
    color=mix(color,vec3(.038,.055,.127),smoothstep(.222,.49,pen)*.39*(1.-smoothstep(.12,.38,rim)));
    color+=vec3(.103,.087,.042)*finish.y*smoothstep(.246,.52,rim)*(1.-smoothstep(.08,.28,pen));
    color=mix(vec3(value_of(color)),color,1.073);
    vec2 q=(uv-.5)*2.;
    float corner=max(.0,dot(q,q)-.729);
    color=mix(color,vec3(.036,.041,.122),.16*corner*corner);
    return ink(color*1.086-.021);
}

// Keep the *actual pigment* of the best-supported subsample, not a grey
// intermediate at a discontinuity. A two-against-two tie stays a coverage
// average. Deterministic for a stationary eye, no blending of past frames.
vec3 resolve_glass(vec3 l,vec3 r,vec3 j,vec3 k,vec3 c){
    float lr=diff(l,r);float jk=diff(j,k);
    float lj=diff(l,j);float rk=diff(r,k);
    float lk=diff(l,k);float rj=diff(r,j);
    vec4 votes=vec4(lr+lj+lk,lr+rk+rj,jk+lj+rj,jk+rk+lk);
    float worst=max4(votes);
    float best=-max4(-votes);
    vec4 pick=1.-smoothstep(vec4(best+.0002),vec4(best+.005+.24*(worst-best)),votes);
    vec3 mass=(l*pick.x+r*pick.y+j*pick.z+k*pick.w)/max(.001,dot(pick,vec4(1.)));
    return mix(c,mass,smoothstep(.00033,.047,worst-best)*(.19+.71*finish.y));
}
vec3 glass(vec3 fine,vec3 a,vec3 b,vec3 u,vec3 v,float pen,float rim){
    vec4 err=vec4(diff(a,fine),diff(b,fine),diff(u,fine),diff(v,fine));
    vec4 agree=1.-smoothstep(.00063,.014,err);
    float count=dot(agree,vec4(1.));
    vec3 united=(a*agree.x+b*agree.y+u*agree.z+v*agree.w+fine)/(count+1.);
    vec3 col=mix(fine,united,finish.y*smoothstep(.45,2.5,count));
    float l=value_of(col);
    float seam=smoothstep(.144,.42,pen)*(1.-smoothstep(.073,.25,rim));
    col*=1.-seam*(.13+.24*finish.x);
    col+=vec3(.078,.05,.034)*smoothstep(.24,.521,rim)*smoothstep(.17,.58,l);
    float red=max(max(a.r-a.b,b.r-b.b),max(u.r-u.b,v.r-v.b));
    col+=vec3(.109,.049,.046)*dials.w*smoothstep(.38,.688,red)*smoothstep(.122,.36,pen);
    return ink(col*1.06-.022);
}

// Woodcut: separate the key block, a warmer paper and three accent plates.
// Only the dark side receives the outline, even for the broad nib.
vec3 print_cut(vec3 color,float edge){
    float y=value_of(color);
    float dark=1.-smoothstep(.26,.78,stair(y,dials.x+1.));
    float coverage=y+.056-.092*dials.y;
    float width=finish.x;
    float border=step(.232-.208*width,edge)*step(.037,width)*(1.-step(.746,y));
    float l=clamp(stair(coverage+.035*(1.-smoothstep(.16,.39,y)),dials.x+1.),.0,1.);
    vec3 night=vec3(.047,.057,.107);
    vec3 pine=mix(night,vec3(.166,.344,.359),min(1.,l*2.76));
    vec3 paper=mix(vec3(.526,.619,.553),vec3(1.,.908,.679),smoothstep(.36,.87,l));
    vec3 base=mix(pine,paper,smoothstep(.261,.519,l));
    float bias=color.r-max(color.g,color.b);
    float green=color.g-max(color.r,color.b);
    if(bias>.048 || green>.038 || color.b-color.r>.052){
        vec3 mid=green>.038?vec3(.349,.496,.243):vec3(.172,.354,.504);
        if(bias>.048)mid=vec3(.797,.243,.159);
        vec3 accent=mix(night,mid,smoothstep(.02,.469,l));
        vec3 gold=bias>.048?vec3(1.,.742,.317):vec3(.964,.846,.493);
        accent=mix(accent,gold,smoothstep(.48,.807,l));
        base=mix(base,accent,finish.y*dark);
    }
    if(l>.85)base=vec3(1.,.949,.777);
    return mix(base,night,border);
}

// A recursive Bayer threshold at the *output* resolution. Derive the mix
// from the projection onto a chosen segment in the 48-ink palette, not
// independent per-channel comparisons. Turning dithering off selects ink A.
float quad(vec2 v){
    vec2 bit=mod(floor(v),2.);
    return mod(bit.x+bit.y,2.)*2.+bit.y;
}
float screen_rank(vec2 p){
    float b=quad(p);
    if(finish.x<1.5)return (b+.5)/4.;
    b=b*4.+quad(p*.5);
    if(finish.x<2.5)return (b+.5)/16.;
    return (b*4.+quad(p*.25)+.5)/64.;
}
vec3 arcade(vec3 color,vec2 p,float pen,float rim){
    vec3 vivid=mix(vec3(value_of(color)),color,1.24);
    float key=smoothstep(.123,.342,pen)*(1.-smoothstep(.061,.16,rim));
    vivid=mix(vivid,vec3(.131,.101,.268),finish.y*key);
    vivid+=vec3(.14,.142,.146)*finish.y*smoothstep(.27,.472,rim);
    vec2 uv=cube(vivid,32.);
    vec3 a=textureLod(palette,uv,.0).rgb;
    vec3 b=textureLod(palette,uv+vec2(.0,.5),.0).rgb;
    vec3 d=b-a;
    float f=clamp(dot(vivid-a,d)/max(.00001,dot(d,d)),0.,.5);
    float coverage=dials.w*f*(1.-.7*smoothstep(.125,.32,pen+rim));
    return coverage>screen_rank(p)?b:a;
}

void fragment(){
    vec3 c=texture(TEXTURE,UV).rgb;
    vec2 h=vec2(cell.x,.0);vec2 k=vec2(.0,cell.y);
    vec3 a=texture(TEXTURE,UV-h).rgb;vec3 b=texture(TEXTURE,UV+h).rgb;
    vec3 u=texture(TEXTURE,UV-k).rgb;vec3 v=texture(TEXTURE,UV+k).rgb;
    vec4 edge=vec4(value_of(a),value_of(b),value_of(u),value_of(v))-value_of(c);
    float pen=max4(edge);float rim=max4(-edge);
    vec3 paint;
    if(press==0){
        vec2 delta=(diff(a,b)<diff(u,v)?h:k)*(1.+1.86*dials.w);
        vec3 first=textureLod(TEXTURE,UV-delta,.0).rgb;
        vec3 last=textureLod(TEXTURE,UV+delta,.0).rgb;
        paint=tempera(first,last,UV,c,a,b,u,v,pen,rim);
    }else if(press==1){
        vec3 pigment=c;
        if(finish.w>1.5){
            vec2 q=cell*.25;
            pigment=resolve_glass(textureLod(TEXTURE,UV-q,.0).rgb,textureLod(TEXTURE,UV+q,.0).rgb,
                textureLod(TEXTURE,UV+vec2(q.x,-q.y),.0).rgb,textureLod(TEXTURE,UV+vec2(-q.x,q.y),.0).rgb,c);
        }
        paint=glass(pigment,a,b,u,v,pen,rim);
    }else if(press==2){
        vec3 wide_x=textureLod(TEXTURE,UV+2.*h,.0).rgb;
        vec3 wide_y=textureLod(TEXTURE,UV+2.*k,.0).rgb;
        float wide=max(value_of(wide_x),value_of(wide_y))-value_of(c);
        float cut=max(pen,.72*wide*smoothstep(.43,.96,finish.x));
        float chroma=max4(vec4(diff(a,c),diff(b,c),diff(u,c),diff(v,c)));
        paint=print_cut(c,max(cut,.42*sqrt(chroma)));
    }else{
        paint=arcade(c,floor(UV/cell),pen,rim);
    }
    COLOR=vec4(paint,1.);
}
