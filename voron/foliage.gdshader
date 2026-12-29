shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float sim_clock;
uniform vec3 actor_pos=vec3(-100.,-100.,-100.);
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float span;
uniform vec2 observer;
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
 upward=NORMAL.y;
 if(small_detail){
  // Thin whole tufts rather than shortening blades as the camera pulls back.
  float seed=fract(dot(MODEL_MATRIX[3].xz,vec2(.754877,.56984)));
  if(span>.86+.68*fract(seed+float(INSTANCE_ID)*.618034))VERTEX=vec3(0.);
  VERTEX.x+=sin(2.4*sim_clock+dot(MODEL_MATRIX[3].xz,vec2(.6,.4)))*wind*max(0.,VERTEX.y)*.46;
  float range_fade=1.-smoothstep(.17,.241,distance(MODEL_MATRIX[3].xz,observer));
  VERTEX*=range_fade*(1.-smoothstep(.05,.46,coat-seed*.19));
 }
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 shade=small_detail ? .45+.49*smoothstep(.0,.32,VERTEX.y) : .68+.32*smoothstep(-.1,1.95,VERTEX.y);
}
void fragment(){
 float d=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))));
 if(d<smoothstep(38.,65.,span))discard;
 vec2 uv=(pos.xz+pos.y*vec2(.5,.8))*22.;
 float g=texture(grain,uv*.035,bias).r;
 float t=texture(grain,uv*.077,bias).r;
 vec3 base=COLOR.rgb*(.54+.53*g+.34*t)*shade;
 if(COLOR.r>COLOR.g*1.12 && COLOR.g>COLOR.b*1.32){
  base=mix(vec3(.19+.08*green,.345+.10*green,.12)*shade*(.6+.64*g),base,autumn);
 }
 if(small_detail){
  float lum=dot(base,vec3(.28,.6,.12));
  base=mix(base,vec3(lum),.22)*vec3(.86,.84,.88);
 }
 float frosting=smoothstep(.35,.91,coat*(.32+.73*upward)+.42*g-.16);
 ALBEDO=mix(base,vec3(.79,.853,.92)*(.73+.32*t),frosting);
}
