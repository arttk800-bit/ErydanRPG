shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float sim_clock;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float span;
uniform float wind;
uniform float autumn;
uniform float green;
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
  VERTEX.x+=sin(2.4*sim_clock+dot(MODEL_MATRIX[3].xz,vec2(.6,.4)))*wind*max(0.,VERTEX.y)*.46;
  float drift=textureLod(grain,MODEL_MATRIX[3].xz*.093/256.,0.).r;
  VERTEX*=1.-smoothstep(.05,.46,coat-drift*.19);
 }
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 shade=small_detail ? .48+.96*smoothstep(.0,.32,VERTEX.y) : .68+.32*smoothstep(-.1,1.95,VERTEX.y);
}
void fragment(){
 vec2 uv=pos.xz+pos.y*vec2(.5,.8);
 float g=texture(grain,uv*.035,bias).r;
 float t=texture(grain,uv*.077,bias).r;
 vec3 base=COLOR.rgb*(.54+.53*g+.34*t)*shade;
 if(COLOR.r>COLOR.g*1.12 && COLOR.g>COLOR.b*1.32){
  base=mix(vec3(.19+.08*green,.345+.10*green,.12)*shade*(.6+.64*g),base,autumn);
 }
 float frosting=smoothstep(.35,.91,coat*(.32+.73*upward)+.42*g-.16);
 ALBEDO=mix(base,vec3(.79,.853,.92)*(.73+.32*t),frosting);
}
