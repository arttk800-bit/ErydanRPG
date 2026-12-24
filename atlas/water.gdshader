shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D lut : filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_lut : filter_linear,repeat_disable;
uniform vec3 sunlight=vec3(.48,.66,-.56);
uniform float wind=1.;
uniform float day=1.;
uniform float dusk=0.;
varying vec3 p;
void vertex(){
 p=VERTEX;
 VERTEX.y+=.038*sin(VERTEX.x*1.52+TIME*wind*1.2)*sin(VERTEX.z*.77+TIME*wind);
}
void fragment(){
 float t=TIME*wind;
 vec2 u=p.xz*vec2(.019,.053);
 vec4 a=texture(lut,u+vec2(.015,.019)*t);
 vec4 b=texture(lut,u.yx*.61-vec2(.011,.013)*t);
 float depth=texture(depth_lut,(p.xz+256.5)/513.).r*12.-2.;
 float coast=depth+(a.r+b.g-1.)*.4;
 vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
 vec3 wave=normalize(vec3((a.r+b.g-1.)*.21,1.,(a.g+b.b-1.)*.29));
 vec3 base=mix(vec3(.193,.351,.303),vec3(.064,.193,.206),smoothstep(.04,2.4,coast));
 base=mix(base,vec3(.047,.128,.187),smoothstep(2.,7.,depth));
 base*=.86+.27*a.r+.12*b.b;
 base+=vec3(.32,.43,.48)*pow(1.-clamp(dot(wave,eye),0.,1.),3.);
 float sun=clamp(dot(reflect(-eye,wave),sunlight),0.,1.);
 base+=vec3(.99,.84,.59)*pow(sun,265.)*.74;
 float foam=1.-smoothstep(.008,.21,abs(coast-.14+.08*sin(t*1.7+a.b*7.)));
 base=mix(base,vec3(.76,.876,.755),foam*(.19+.23*b.g));
 ALBEDO=base*mix(vec3(.25,.34,.49),vec3(1.),day)+dusk*vec3(.48,.16,.061)*pow(sun,38.);
}
