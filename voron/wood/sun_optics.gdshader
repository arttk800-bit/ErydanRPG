shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 disk;
uniform float beams;
uniform float flare;
uniform float aspect;
uniform float disk_radius;

void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
}
// Reverse Z. Read sky gaps before transparent rendering, independent of
// the brightness of snow, fog, and the final pixel palette.
float opening(vec2 p){
 vec2 edge=min(p,1.-p);
 float inside=smoothstep(.0,.018,min(edge.x,edge.y));
 return inside*(1.-step(.00000001,textureLod(scene_depth,clamp(p,vec2(.0),vec2(1.)),0.).r));
}
float ghost(vec2 p,float r){
 float d=length(p)/r;
 return (1.-smoothstep(.82,1.,d))*(.36+.64*smoothstep(.42,.91,d));
}
void fragment(){
 vec2 scale_uv=vec2(aspect,1.);
 vec2 axis=(disk-.5)*scale_uv;
 vec2 p=(SCREEN_UV-.5)*scale_uv;
 vec2 delta=disk-SCREEN_UV;
 float radius=length(delta*scale_uv);
 vec3 light_rgb=vec3(0.);
 if(beams>.001){
  float gaps=0.;
  float jitter=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))));
  for(int i=0;i<24;i++){
   float t=(float(i)+jitter)/24.;
   gaps+=opening(SCREEN_UV+delta*(t*.82))*(1.-.6*t);
  }
  float depth=textureLod(scene_depth,SCREEN_UV,0.).r;
  // Limit haze over foreground faces and weapon models.
  float atten=1.-.85*smoothstep(.012,.08,depth);
  // Do not multiply by a hard silhouette of the current pixel.
  float veil=(gaps/16.8)*exp(-1.85*radius)*atten*.62;
  veil*=.55+.45*smoothstep(.0,.13,radius);
  light_rgb+=vec3(1.,.79,.48)*beams*veil;
 }
 if(flare>.001){
  float exposed=0.;
  for(int j=0;j<9;j++){
   vec2 offset=vec2(float(j%3)-1.,float(j/3)-1.)*.58;
   exposed+=opening(disk+offset*disk_radius/scale_uv)/9.;
  }
  vec2 rel=p-axis;
  vec3 glow=vec3(1.,.78,.44)*(.47*exp(-radius*7.)+.32*exp(-abs(rel.y)*235.-abs(rel.x)*5.));
  glow+=vec3(.09,.18,.145)*ghost(p+axis*.39,.045);
  glow+=vec3(.19,.084,.027)*ghost(p+axis*.87,.094);
  glow+=vec3(.08,.105,.18)*ghost(p-axis*.33,.019);
  light_rgb+=glow*exposed*flare;
 }
 ALBEDO=light_rgb;
 ALPHA=1.;
}
