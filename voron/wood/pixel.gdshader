shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D skin_map:source_color,hint_default_white,filter_nearest_mipmap,repeat_enable;
uniform vec4 dye:source_color=vec4(1.);
uniform vec2 uv_scale=vec2(1.);
uniform float cell;
uniform int carved=0;
uniform float wetness;
uniform float cut;
uniform bool vertex_tint;
// Retain the exact skinned silhouette, including thin hair and fingers.
void fragment(){
 vec2 texels=vec2(carved==2?64.:128.)/cell;
 vec2 p=UV*uv_scale;
 vec2 at=(floor(p*texels)+.5)/texels;
 vec4 paint=textureGrad(skin_map,at,dFdx(p),dFdy(p))*dye;
 if(vertex_tint)paint*=COLOR;
 if(cut>0. && textureGrad(skin_map,p,dFdx(p),dFdy(p)).a*dye.a<cut)discard;
 if(!FRONT_FACING)NORMAL=-NORMAL;
 if(carved>0){
  vec3 facet=cross(dFdx(VERTEX),dFdy(VERTEX));
  facet*=inversesqrt(max(dot(facet,facet),1e-32));
  if(dot(facet,NORMAL)<0.)facet=-facet;
  NORMAL=normalize(mix(NORMAL,facet,carved==2?.90:.72));
  if(carved==2){
   float cloth=smoothstep(.0,.08,paint.g-paint.r*.87);
   float lum=dot(paint.rgb,vec3(.24,.66,.10));
   paint.rgb=mix(paint.rgb*vec3(1.18,.99,.83),lum*vec3(.56,.74,.72),cloth);
  }
 }else NORMAL=normalize(round(NORMAL*6.));
 ALBEDO=floor(paint.rgb*24.+.5)/24.*(1.-.24*wetness);
}
void light(){
 float diffuse=max(0.,dot(NORMAL,LIGHT));
 float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
 rim=rim*rim*rim*max(0.,-dot(VIEW,LIGHT));
 if(LIGHT_IS_DIRECTIONAL)DIFFUSE_LIGHT+=vec3(1.,.83,.56)*floor(rim*5.+.5)*.11*ATTENUATION*LIGHT_COLOR/PI;
 DIFFUSE_LIGHT+=(carved>0?diffuse:floor(diffuse*5.+.5)*.2)*ATTENUATION*LIGHT_COLOR/PI;
}
