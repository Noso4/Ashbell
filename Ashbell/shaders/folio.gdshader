shader_type canvas_item;
render_mode unshaded;

// The centre of each output pixel falls exactly between four camera samples.
// Average coverage, NOT fractional UV coordinates: no projection in this pass.
uniform vec2 cell;
uniform sampler2D palette : filter_nearest,repeat_disable;
float luma(vec3 c){return dot(c,vec3(.265,.595,.14));}
vec3 ink(vec3 c){
    vec3 id=floor(clamp(c,vec3(0.),vec3(1.))*63.+.5);
    vec2 ij=vec2(mod(id.b,8.),floor(id.b*.125))*64.+id.rg;
    return texture(palette,(ij+.5)/512.).rgb;
}
void fragment(){
    // Single-sample mode still reads the immediately adjacent ink cells.
    vec2 d=cell;
    vec3 c=texture(TEXTURE,UV).rgb;
    // Group close values into islands of colour. Ink the darker side of major
    // boundaries only. Minor strokes keep their original hue, even in a pan.
    vec3 a=texture(TEXTURE,UV-vec2(d.x,0.)).rgb;
    vec3 b=texture(TEXTURE,UV+vec2(d.x,0.)).rgb;
    vec3 u=texture(TEXTURE,UV-vec2(0.,d.y)).rgb;
    vec3 v=texture(TEXTURE,UV+vec2(0.,d.y)).rgb;
    float light=luma(c);
    vec4 edges=vec4(luma(a),luma(b),luma(u),luma(v))-light;
    vec4 w=1.-smoothstep(.018,.115,abs(edges));
    vec3 color=(c*3.2+a*w.x+b*w.y+u*w.z+v*w.w)/(3.2+dot(w,vec4(1.)));
    float pen=max(max(edges.x,edges.y),max(edges.z,edges.w));
    float rim=-min(min(edges.x,edges.y),min(edges.z,edges.w));
    color=mix(color,vec3(.027,.018,.079),smoothstep(.153,.43,pen)*.49*(1.-smoothstep(.17,.39,rim)));
    color+=vec3(.051,.037,.028)*smoothstep(.152,.42,rim)*(1.-smoothstep(.08,.26,pen));
    color=mix(vec3(light),color,1.13);
    color+=(c-.25*(a+b+u+v))*.218;
    color=color*(1.08+.06*smoothstep(.15,.49,light))-.031;
    COLOR=vec4(ink(color),1.);
}
