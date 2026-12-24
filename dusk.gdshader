shader_type canvas_item;
render_mode unshaded;
uniform float strength=0.56;
void fragment(){
 vec3 base=texture(TEXTURE,UV).rgb;
 float luma=dot(base,vec3(.27,.63,.1));
 vec3 grey=mix(vec3(luma),base,.63)*vec3(.79,.87,.96);
 grey+=vec3(.005,.021,.036)*(1.-luma);
 grey=mix(grey,vec3(.33,.413,.48),.17*pow(1.-UV.y,3.));
 COLOR=vec4(mix(base,grey,strength),1.);
}
