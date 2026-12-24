shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float span;
uniform float wind;
uniform float coat;
uniform float bias;
varying float upward;
uniform bool small_detail=false;
varying vec3 pos;
varying float shade;
void vertex(){
 float fade=small_detail?smoothstep(32.,50.,span):smoothstep(146.,220.,span);
 VERTEX*=1.-fade;
 upward=NORMAL.y;
 if(small_detail){
  VERTEX.x+=sin(2.4*TIME+dot(MODEL_MATRIX[3].xz,vec2(.6,.4)))*wind*max(0.,VERTEX.y)*.46;
  VERTEX.y*=1.-coat*.76;
 }
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 shade=small_detail ? .48+.96*smoothstep(.0,.32,VERTEX.y) : .68+.32*smoothstep(-.1,1.95,VERTEX.y);
}
void fragment(){
 vec2 uv=pos.xz+pos.y*vec2(.5,.8);
 float g=texture(grain,uv*.035,bias).r;
 float t=texture(grain,uv*.077,bias).r;
 vec3 base=COLOR.rgb*(.54+.53*g+.34*t)*shade;
 float frosting=smoothstep(.35,.91,coat*(.32+.73*upward)+.42*g-.16);
 ALBEDO=mix(base,vec3(.79,.853,.92)*(.73+.32*t),frosting);
}
