shader_type canvas_item;
render_mode unshaded;
// Four samples measure coverage of one ink cell. Clustering operates only
// on immediate neighbours; it never warps the projection or reprojects time.
uniform vec2 cell;
uniform sampler2D palette : filter_nearest,repeat_disable;
float luma(vec3 c){return dot(c,vec3(.265,.595,.14));}
vec3 ink(vec3 c){
    vec3 id=floor(clamp(c,vec3(0.),vec3(1.))*63.+.5);
    vec2 ij=vec2(mod(id.b,8.),floor(id.b*.125))*64.+id.rg;
    return texture(palette,(ij+.5)/512.).rgb;
}
float diff(vec3 a,vec3 b){vec3 d=a-b;return dot(d*d,vec3(.29,.59,.12));}
void fragment(){
    vec3 c=texture(TEXTURE,UV).rgb;
    vec3 a=texture(TEXTURE,UV-vec2(cell.x,0.)).rgb;
    vec3 b=texture(TEXTURE,UV+vec2(cell.x,0.)).rgb;
    vec3 u=texture(TEXTURE,UV-vec2(0.,cell.y)).rgb;
    vec3 v=texture(TEXTURE,UV+vec2(0.,cell.y)).rgb;
    float light=luma(c);
    vec4 edge=vec4(luma(a),luma(b),luma(u),luma(v))-light;
    vec4 w=1.-smoothstep(.0024,.039,vec4(diff(a,c),diff(b,c),diff(u,c),diff(v,c)));
    vec3 family=(a*w.x+b*w.y+u*w.z+v*w.w+c*1.56)/(1.56+dot(w,vec4(1.)));
    // A pair of near-identical flanking strokes may swallow a stray pixel,
    // but not a glint, contour, or thin rung set against the sky.
    vec3 mean=(a+b+u+v)*.25;
    float scatter=diff(a,b)+diff(u,v)+diff(a,u)+diff(b,v);
    float lonely=(1.-smoothstep(.007,.043,scatter))*(1.-smoothstep(.009,.046,diff(c,mean)));
    vec3 color=mix(family,mean,.68*lonely);
    float pen=max(max(edge.x,edge.y),max(edge.z,edge.w));
    float rim=-min(min(edge.x,edge.y),min(edge.z,edge.w));
    color=mix(color,vec3(.038,.055,.127),smoothstep(.222,.49,pen)*.39*(1.-smoothstep(.12,.38,rim)));
    color+=vec3(.043,.039,.019)*smoothstep(.246,.52,rim)*(1.-smoothstep(.08,.28,pen));
    color=mix(vec3(luma(color)),color,1.073);
    vec2 q=(UV-.5)*2.;
    float corner=max(.0,dot(q,q)-.729);
    color=mix(color,vec3(.036,.041,.122),.16*corner*corner);
    COLOR=vec4(ink(color*1.086-.021),1.);
}
