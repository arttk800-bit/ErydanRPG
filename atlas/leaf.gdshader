shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D lut: filter_linear_mipmap,repeat_enable;
uniform float wind=1.;
varying vec3 branch;
varying vec3 surface;
void vertex(){
 branch=VERTEX;
 surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float gust=sin(TIME*1.35+surface.x*.39+surface.z*.21)+sin(TIME*.92+surface.z*.72);
 VERTEX.x+=gust*wind*.012*max(0.,VERTEX.y);
 VERTEX.z+=.009*wind*sin(TIME*1.76+surface.x*.64)*max(0.,VERTEX.y);
}
void fragment(){
 vec4 noise=texture(lut,(surface.xz+surface.y*vec2(.38,1.))*.29);
 float leaves=noise.g*.64+noise.b*.36;
 if(UV2.x>.5){ALBEDO=COLOR.rgb*(.62+texture(lut,vec2(branch.x+branch.z,branch.y*.09)*3.).b*.76);}
 else{
 float fine=texture(lut,(surface.xz+surface.y*vec2(.21,1.))*.81).a;
 if(length(branch.xz)>.063 && leaves*.61+fine*.39<.39)discard;
 vec3 tint=COLOR.rgb;
 ALBEDO=tint*(.22+leaves*.94+fine*.62)*(.76+branch.y*.45);}
}
