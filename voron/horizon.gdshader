shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform vec3 horizon:source_color;
uniform vec3 sun;
uniform float halo;
uniform float daylight;
uniform float overcast;
varying vec3 ray;
void vertex(){
 POSITION=vec4(VERTEX.xy,CLIP_SPACE_FAR,1.);
 ray=mat3(INV_VIEW_MATRIX)*(INV_PROJECTION_MATRIX*vec4(VERTEX.xy,CLIP_SPACE_FAR,1.)).xyz;
}
void fragment(){
 vec3 d=normalize(ray);
 float h=max(d.y,0.);
 float up=smoothstep(0.,.64,h);
 float glow=max(dot(d,sun),0.);
 vec3 zenith=mix(vec3(.009,.018,.049),vec3(.19,.40,.65),daylight);
 vec3 c=mix(horizon,zenith,up*(1.-.69*overcast));
 vec2 q=d.xz/(h+.15)*.042+vec2(TIME*.0004,0.);
 float n=.53*texture(grain,q).r+.3*texture(grain,q*2.32).r+.17*texture(grain,q*5.6).r;
 float mist=smoothstep(.38,.71,n+.21*overcast)*smoothstep(.01,.21,h);
 c=mix(c,horizon*(1.19-.34*overcast),mist*.79);
 c+=vec3(1.,.76,.42)*(halo*(pow(glow,25.)*.15+pow(glow,235.)*.53)+1.7*smoothstep(.99963,.99982,glow)+.38*pow(glow,1080.))*daylight*(1.-overcast);
 // Match the near-horizontal sky to the distant terrain fog.
 float horizon_mix=1.-smoothstep(.0,.145,max(0.,d.y));
 c=mix(c,horizon*.76,horizon_mix*.92*(1.-pow(glow,65.)));
 ALBEDO=c;
}
