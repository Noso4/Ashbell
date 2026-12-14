shader_type canvas_item;
render_mode unshaded;

// Ink plate. A pixel advances by the same bearing at centre and periphery. This is the
// inverse cylindrical map of the guard-banded 3-D canvas, not a low-res screen grab.
uniform sampler2D palette : filter_nearest,repeat_disable;
uniform vec2 vertical = vec2(1.,0.);
uniform vec4 lens; // half longitude, latitude, focal scale of the source, vertical curvature

float luma(vec3 c){return dot(c,vec3(.265,.595,.14));}
vec3 ink(vec3 c){
    vec3 id=floor(clamp(c,vec3(0.),vec3(1.))*63.+.5);
    vec2 ij=vec2(mod(id.b,8.),floor(id.b*.125))*64.+id.rg;
    return texture(palette,(ij+.5)/512.).rgb;
}
void fragment(){
    vec2 a=(UV*2.-1.)*lens.xy;
    float v=tan(a.y)*mix(1.,1./cos(a.x),lens.w);
    vec2 p=vec2(tan(a.x)*.5625*(vertical.x+v*vertical.y),v)/lens.z*.5+.5;
    vec2 d=TEXTURE_PIXEL_SIZE;
    vec2 ij=floor(p/d-.5);
    vec2 k=fract(p/d-.5);
    vec2 q=(ij+.5)*d;
    vec3 t=texture(TEXTURE,q).rgb;
    vec3 r=texture(TEXTURE,q+vec2(d.x,0.)).rgb;
    vec3 l=texture(TEXTURE,q+vec2(.0,d.y)).rgb;
    vec3 b=texture(TEXTURE,q+d).rgb;
    // Resolve single-texel crawl before selecting pigments, and retain a sharper value
    // boundary where two painted regions meet. No screen-space dithering or frame history.
    k=mix(k,vec2(.5),.19);
    vec3 mid=mix(mix(t,r,k.x),mix(l,b,k.x),k.y);
    vec3 nw=texture(TEXTURE,p-d*vec2(.98,1.26)).rgb;
    vec3 se=texture(TEXTURE,p+d*vec2(.98,1.26)).rgb;
    vec3 ne=texture(TEXTURE,p+d*vec2(1.29,-.96)).rgb;
    vec3 sw=texture(TEXTURE,p+d*vec2(-1.29,.96)).rgb;
    float value=luma(mid);
    float hi=max(max(luma(nw),luma(se)),max(luma(ne),luma(sw)));
    float lo=min(min(luma(nw),luma(se)),min(luma(ne),luma(sw)));
    float silhouette=smoothstep(.18,.49,hi-lo);
    float under=smoothstep(.05,.25,hi-value);
    float above=smoothstep(.07,.39,value-lo);
    vec3 shape=mid+(mid-.25*(nw+se+ne+sw))*.227;
    shape=mix(shape,vec3(.059,.044,.116),.296*under*silhouette*(1.-above*.7));
    shape+=vec3(.046,.029,.012)*above*silhouette*(1.-under);
    shape=mix(shape,vec3(value),.028);
    vec3 paint=ink(shape);
    paint+=.48*(luma(shape)-luma(paint));
    COLOR=vec4(mix(shape,paint,.82),1.);
}
