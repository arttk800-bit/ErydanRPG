shader_type canvas_item;
void fragment(){
 vec3 c=texture(TEXTURE,UV).rgb;
 float l=dot(c,vec3(.25,.65,.1));
 c=mix(c,vec3(l),.15);
 c=(c-.34)*1.13+.34+mix(vec3(.015,.021,.036),vec3(.04,.013,-.012),l);
 c*=1.-.39*smoothstep(.22,.71,length(UV-.5));
 COLOR=vec4(floor(c*40.+.5)/40.,1.);
}
