// 0 tempera · 1 stained glass · 2 woodcut · 3 arcade.
// xyz w: light intervals, three knobs; then two knobs, air, samples per axis.
// The same material coordinates serve 1x and 2x. No displacement of vertices,
// screen-space refraction, jitter or time-dependent noise in the plate pass.
uniform int press=0;
uniform vec4 dials=vec4(5.,.55,.5,.45);
uniform vec4 finish=vec4(.7,.45,.5,2.);
float value_of(vec3 c){return dot(c,vec3(.265,.595,.14));}
float stair(float x,float n){return floor(x*n+.48)/n;}
vec3 poster(vec3 rgb,float n){
    float v=value_of(rgb);
    return rgb*((.064+stair(v,n))/(.064+v));
}
