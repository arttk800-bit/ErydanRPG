shader_type spatial;
render_mode cull_disabled, blend_add, depth_draw_never, ambient_light_disabled, specular_disabled, fog_disabled;

uniform float scattering;
void fragment(){
 // Opaque depth rejects samples behind trunks, the ground and the rider.
 ALBEDO=vec3(1.);
 ALPHA=scattering;
}
void light(){
 if(LIGHT_IS_DIRECTIONAL){
  float forward=max(0.,-dot(VIEW,LIGHT));
  float phase=.024+.29*pow(forward,5.)+.44*pow(forward,20.);
  DIFFUSE_LIGHT+=vec3(1.,.945,.84)*LIGHT_COLOR*(phase*ATTENUATION/PI);
 }
}
