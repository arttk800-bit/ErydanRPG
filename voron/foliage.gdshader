shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float sim_clock;
uniform vec3 actor_pos=vec3(-100.,-100.,-100.);
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float span;
uniform float growth=1.;
uniform float grass_limit=.25;
uniform float far_limit;
uniform bool skyline_pass;
uniform bool north=false;
uniform float pixel_cell;
varying float distance_fade;
varying vec3 sight;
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
 float distance_m=distance(MODEL_MATRIX[3].xz,observer);
 distance_fade=far_limit>0.?1.-smoothstep(far_limit*.72,far_limit*.98,distance_m):1.;
 if(skyline_pass)distance_fade*=smoothstep(.864,1.176,distance_m)*smoothstep(1.2,1.6,far_limit);
 vec3 eye=(VIEW_MATRIX*vec4(actor_pos,1.)).xyz;
 vec3 canopy=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
 float ratio=PROJECTION_MATRIX[3][3]<.5?clamp(canopy.z/min(-.001,eye.z),.14,1.):1.;
 sight=vec3((canopy.xy-eye.xy*ratio)/ratio,canopy.z-eye.z);
 if(small_detail){
  // Thin whole tufts rather than shortening blades as the camera pulls back.
  float seed=fract(dot(MODEL_MATRIX[3].xz,vec2(.754877,.56984)));
  if(span>.86+.68*fract(seed+float(INSTANCE_ID)*.618034))VERTEX=vec3(0.);
  vec2 ground=(MODEL_MATRIX[3].xz-vec2(443.,456.))*100.;
  float gust=sin(sim_clock*2.1+dot(ground,vec2(.96,.57)))+.36*sin(sim_clock*3.4+ground.y*2.6);
  vec2 away=(MODEL_MATRIX[3].xz-actor_pos.xz)*100.;
  float press=1.-smoothstep(.19,.62,length(away));
  vec3 bend=vec3(gust*.025*(.24+wind),0.,gust*.012);
  bend.xz+=away*press*.59;
  VERTEX+=transpose(mat3(MODEL_MATRIX))*bend/max(.0001,length(MODEL_MATRIX[0].xyz))*UV.y*UV.y;
  VERTEX.y*=1.-.57*press*UV.y;
  float range_fade=1.-smoothstep(.72*grass_limit,grass_limit,distance(MODEL_MATRIX[3].xz,observer));
  VERTEX.y*=growth;
  VERTEX*=smoothstep(0.,.26,growth)*range_fade*(1.-smoothstep(.05,.46,coat-seed*.19));
 }
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 shade=small_detail ? .31+.69*UV.y : .68+.32*smoothstep(-.1,1.95,VERTEX.y);
}
void fragment(){
 float d=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))));
 if(d<smoothstep(38.,65.,span) || d>=distance_fade)discard;
 if(!small_detail && sight.z>0. && d>smoothstep(.029,.059,length(sight.xy*vec2(1.,.82))))discard;
 vec2 uv=(pos.xz+pos.y*vec2(.5,.8))*22.;
 float g=texture(grain,uv*.035,bias).r;
 float t=texture(grain,uv*.077,bias).r;
 vec3 base=COLOR.rgb*(.54+.53*g+.34*t)*shade;
 if(COLOR.r>COLOR.g*1.12 && COLOR.g>COLOR.b*1.32){
  base=mix(vec3(.19+.08*green,.345+.10*green,.12)*shade*(.6+.64*g),base,autumn);
 }
 if(small_detail){
  base=mix(base,base*vec3(1.4,.84,.59),autumn);
  base*=mix(vec3(.64,.74,.72),vec3(.98,1.,.85),UV.y);
  if(north){
   float straw=clamp(.8*smoothstep(.35,.68,g)+.65*autumn,0.,1.);
   vec3 blade=mix(vec3(.18,.37,.09),vec3(.56,.39,.11),straw);
   base=mix(base,blade*shade*(.65+.95*UV.y),.68);
  }
  BACKLIGHT=base*.26*UV.y*(1.-coat);
 }
 float frosting=smoothstep(.35,.91,coat*(.32+.73*upward)+.42*g-.16);
 if(pixel_cell>0.)base=floor(base*22.+.5)/22.;
 EMISSION=base*.075;
 ALBEDO=mix(base,vec3(.79,.853,.92)*(.73+.32*t),frosting);
}
