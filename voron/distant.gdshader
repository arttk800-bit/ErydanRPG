shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D loaded:filter_nearest,repeat_disable;
uniform float span;
uniform float grass;
uniform float coat;
uniform float autumn;
uniform float green;
uniform bool coarse;
varying float frost;
varying float near_mix;
varying float far_mix;
void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz;
 float k=INSTANCE_CUSTOM.x;
 float s=INSTANCE_CUSTOM.y;
 float count=INSTANCE_CUSTOM.z;
 bool tree=k<6.5;
 bool tuft=k>9.5;
 float rnd=fract(dot(p.xz,vec2(.754877,.56984)));
 float angle=rnd*6.28;
 float top=VERTEX.y;
 vec2 radial=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*VERTEX.xz;
 float width=1.76*sqrt(s);
 float height=.26+.78*s;
 float blend=smoothstep(180.,920.,span);
 width*=1.+.46*blend;
 if(coarse){
  float zoom=smoothstep(580.,2350.,span);
  float mass=min(1.,sqrt(count)*.010);
  width=mix(width,(tree?9.4:6.3)*(.37+.63*mass),.35+.65*zoom);
  height=max(height,width*.51);
 }
 if(tuft)width*=.6+grass*.24;
 VERTEX=vec3(radial.x*width,mix(-.12,height,top),radial.y*width);
 NORMAL.xz=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*NORMAL.xz;
 vec3 pine=mix(vec3(.085,.20,.17),vec3(.24,.32,.16),k*.27);
 vec3 leaf=mix(vec3(.18+.09*green,.34+.09*green,.115),mix(vec3(.62,.235,.09),vec3(.38,.39,.12),rnd),autumn);
 vec3 stone=mix(vec3(.24,.25,.25),vec3(.46,.45,.415),rnd);
 COLOR.rgb=(tree?(k<2.5?pine:leaf):(tuft?vec3(.37,.40,.185):stone))*(.68+.45*top)*(.87+.24*rnd);
 frost=smoothstep(.18,.93,coat*(.7+top*.42)+.14*rnd);
 near_mix=smoothstep(38.,65.,span);
 far_mix=smoothstep(520.,960.,span);
 if(tuft){
  near_mix*=1.-smoothstep(190.,410.,span);
  if(grass<.5 || coat>.29)near_mix=0.;
 }
 if(near_mix==0.)VERTEX=vec3(0.);
}
void fragment(){
 float d=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))));
 if((coarse && d>=far_mix)||(!coarse && d<far_mix)||d>=near_mix)discard;
 ALBEDO=mix(COLOR.rgb,vec3(.77,.83,.89),frost);
}
