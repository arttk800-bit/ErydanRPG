shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D wear: filter_linear,repeat_disable;
uniform float wind;
uniform vec2 eye;
uniform float radius;
uniform float amount;
varying float shade;
void vertex(){
 vec2 p=MODEL_MATRIX[3].xz;
 float track=textureLod(wear,p/512.+.5,0.).r;
 float scale=amount*(1.-smoothstep(radius*.64,radius,length(p-eye)))*(1.-smoothstep(.04,.44,track));
 VERTEX.x+=UV.y*wind*(sin(dot(p,vec2(1.7,.8))+TIME*2.1)*.19+.1);
 VERTEX.y=(VERTEX.y+.025)*scale-.025;
 shade=.61+UV.y*4.6+.14*sin(UV.x*1.3);
}
void fragment(){NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz); ALBEDO=mix(COLOR.rgb,vec3(.39,.39,.18),.32)*shade;}
