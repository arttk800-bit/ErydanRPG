shader_type sky;
uniform sampler2D lut : filter_linear_mipmap,repeat_enable;
uniform float wind=1.;
uniform int hour=0;
void sky(){
 vec3 d=EYEDIR;
 float h=max(.001,d.y);
 vec3 col=mix(vec3(.83,.808,.726),vec3(.19,.382,.585),pow(min(1.,h*1.9),.61));
 vec4 a=texture(lut,d.xz/(h+.08)*.032+TIME*wind*vec2(.0007,.00025));
 float cover=smoothstep(.45,.66,a.r*.66+a.g*.23+a.b*.11);
 COLOR=(hour==0?vec3(1.):(hour==1?vec3(1.,.72,.52):vec3(.32,.43,.65)))*mix(col,vec3(.98,.951,.899),cover*.87*smoothstep(.02,.18,h));
}
