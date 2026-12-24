shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float span;
uniform bool small_detail=false;
varying vec3 pos;
varying float shade;
void vertex(){
 float fade=small_detail?smoothstep(32.,50.,span):smoothstep(146.,220.,span);
 VERTEX*=1.-fade;
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 shade=.68+.32*smoothstep(-.1,1.95,VERTEX.y);
}
void fragment(){
 vec2 uv=pos.xz+pos.y*vec2(.5,.8);
 float g=texture(grain,uv*.035).r;
 float t=texture(grain,uv*.077).r;
 ALBEDO=COLOR.rgb*(.54+.53*g+.34*t)*shade;
}
