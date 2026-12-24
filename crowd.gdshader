shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float sim_clock;
varying float hit;
varying vec3 paint;
void vertex(){
 vec4 anim=INSTANCE_CUSTOM;
 paint=vec3(UV2,UV.x<-.5 ? .161 : UV.y);
 float stride=sin(sim_clock*8.6+anim.x)*anim.y;
 vec3 p=VERTEX;
 if (UV.x<-.5) p.z+=stride*UV.y*.155;
 if (UV.x>.5){
  float angle=anim.z*1.77-.22+.12*stride;
  vec2 hand=p.yz-vec2(.59,.12);
  p.yz=vec2(hand.x*cos(angle)-hand.y*sin(angle),hand.x*sin(angle)+hand.y*cos(angle))+vec2(.59,.12);
 }
 p.y+=abs(stride)*.025;
 p.z+=anim.z*.13-anim.w*.105;
 p.z-=anim.w*p.y*.16;
 if(anim.w>1.){
  float fall=(anim.w-1.)*1.48;
  p.yz=vec2(p.y*cos(fall)+p.z*sin(fall),p.z*cos(fall)-p.y*sin(fall));
 }
 hit=clamp(2.-anim.w,0.,1.)*min(1.,anim.w);
 VERTEX=p;
}
void fragment(){
 ALBEDO=mix(paint,vec3(.95,.12,.038),hit*.85);
 EMISSION=paint*.32+hit*vec3(.37,.066,.02);
 ROUGHNESS=.9;
}
