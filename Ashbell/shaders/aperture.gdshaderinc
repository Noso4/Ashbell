// A live opening. The *same* eye, projection and depth buffer draw both
// halves of the joined space. The two tests are complementary at the sill.
// jamb.w = half width, reveal.xy points into the viewer's current half.
// reveal.z = height, reveal.w = +1 local or -1 beyond the opening.
uniform vec4 jamb;
uniform vec4 reveal;
bool in_frame(vec3 v) {
    return abs(v.x*reveal.y-v.z*reveal.x)<jamb.w && v.y>-.024 && v.y<reveal.z;
}
bool hidden_side(vec3 eye,vec3 p) {
    if(jamb.w<=.0)return false;
    vec3 f=eye-jamb.xyz;
    vec3 b=p-jamb.xyz;
    float s=dot(f.xz,reveal.xy);
    float d=dot(b.xz,reveal.xy);
    if(s<-.011)return reveal.w<.0;
    // Cut through the vertical wall reveal, not the walking surface! The
    // old 154 mm cut punched out the entire front edge of each floor too.
    if(d>=.0)return reveal.w<.0 || (d<.154 && b.y>.071 && in_frame(b));
    // No projection near-plane singularity when standing on the threshold.
    float side=max(.0,s);
    bool through=in_frame(mix(f,b,side/max(.000001,side-d)));
    return reveal.w>.0?through:!through;
}
