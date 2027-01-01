shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D albedo:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D mask:filter_linear_mipmap,repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap,repeat_enable;
uniform bool cutout;
uniform bool fern;
uniform float growth=1.;
uniform float shrubs=.28;
uniform bool realism;
uniform bool leaf_light;
varying float foot_moss;
uniform float wind;
uniform float coat;
uniform float autumn;
uniform float reach;
uniform float lod_role=0.;
uniform float lod_center=.36;
varying float lod_weight;
varying float outer_mix;
uniform float range_m;
uniform vec2 focus;
uniform bool north=false;
uniform bool painted=false;
uniform float pixel_cell;
uniform vec3 rider;
varying float shade;
varying vec2 bark_uv;
varying float fade;
varying vec3 sight;
void vertex(){
 vec3 base=MODEL_MATRIX[3].xyz;
 bark_uv=UV*(realism?vec2(2.5,8.):vec2(1.8,5.));
 foot_moss=0.;
 float phase=dot(base.xz,vec2(53.,123.));
 float height=clamp(VERTEX.y,0.,1.);
 // The scan includes a flat patch of soil. Tuck it into steep banks.
 if(painted){
  // Reinforce the base, let the upper boughs trail downward.
  float r=length(VERTEX.xz);
  if(!cutout)VERTEX.xz*=1.24+.32*(1.-smoothstep(.0,.17,height));
  else VERTEX.y-=.16*r*smoothstep(.04,.18,height);
 }else if(!cutout){
  if(realism){
   float flare=1.-smoothstep(.0,.11,height);
   float ridge=sin(atan(VERTEX.z,VERTEX.x)*7.+phase+height*14.);
   VERTEX.xz*=1.16+flare*(.15+.13*ridge);
   foot_moss=flare*(.52+.22*ridge);
  }
  float foot=1.-smoothstep(.012,.065,height);
  float skirt=smoothstep(.021,.055,length(VERTEX.xz))*foot;
  VERTEX.xz*=1.+.46*(1.-smoothstep(.03,.25,height))-.97*skirt;
  if(realism && height<.073)VERTEX.xz*=min(1.,(.021+.005*foot)/max(.0001,length(VERTEX.xz)));
  VERTEX.y-=.14*skirt+.035*foot;
 }
 shade=.86+.13*sin(phase)+.23*height;
 float east=(base.x-443.)*100.;
 if(leaf_light && range_m>30.){
  float stand=smoothstep(30.,54.,east)*(1.-smoothstep(249.,274.,east));
  shade*=mix(1.,.78+.21*height+.08*sin(phase*3.),stand);
 }
 float dist=distance(base.xz,focus);
 outer_mix=lod_role>.5?smoothstep(1.02,1.35,dist):0.;
 lod_weight=smoothstep(lod_center-.05,lod_center+.05,dist);
 float limit=abs(lod_role)>.5 ? reach : min(reach,fern?shrubs:range_m*.01);
 if(fern){
  float rise=smoothstep(.0,.94,growth);
  VERTEX.x+=VERTEX.y*(1.-rise)*.55;
  VERTEX.y*=rise;
  VERTEX*=smoothstep(.0,.26,rise);
 }
 fade=1.-smoothstep(limit*.8,limit,distance(base.xz,focus));

 if(north && cutout){
  float sway=sin(dot(base.xz-vec2(443.,456.),vec2(73.,41.))-TIME*2.35);
  VERTEX.xz+=vec2(.009,.004)*height*height*sway*wind;
 }
 if(cutout) VERTEX.x+=.004*wind*height*height*sin(TIME*1.9+phase);
 vec3 eye=(VIEW_MATRIX*vec4(rider,1.)).xyz;
 vec3 leaf=(VIEW_MATRIX*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float r=PROJECTION_MATRIX[3][3]<.5?clamp(leaf.z/min(-.001,eye.z),.12,1.):1.;
 sight=vec3((leaf.xy-eye.xy*r)/r,leaf.z-eye.z);
}
void fragment(){
 vec2 sample_uv=UV;
 if(pixel_cell>0.)sample_uv=(floor(UV*160./pixel_cell)+.5)*pixel_cell/160.;
 if(cutout && !painted && texture(mask,sample_uv,-.45).r<.28)discard;
 float dither=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))));
 if(dither<outer_mix)discard;
 if((lod_role<-.5 && dither<lod_weight) || (lod_role>.5 && dither>=lod_weight))discard;
 float alpha=fade;
 if(sight.z>0.)alpha*=smoothstep(.027,.058,length(sight.xy*vec2(1.,.77)));
 if(alpha<1. && alpha<=fract(dither+.47))discard;
 if(!FRONT_FACING)NORMAL=-NORMAL;
 vec2 detail_uv=bark_uv;
 if(pixel_cell>0.)detail_uv=(floor(detail_uv*112./pixel_cell)+.5)*pixel_cell/112.;
 vec2 pigment=cutout?sample_uv:detail_uv;
 if(painted){
  // Quantize UVs in object space. Mip selection uses continuous gradients.
  float steps=128./max(1.,pixel_cell);
  vec2 snapped=(floor(UV*steps)+.5)/steps;
  vec4 tex=textureGrad(albedo,snapped,dFdx(UV),dFdy(UV));
  if(cutout && tex.a<.32)discard;
  float leaf=cutout?1.:0.;
  vec3 tone=tex.rgb*mix(vec3(1.19,.97,.79),vec3(.76,1.,.72),leaf)*shade;
  if(cutout){
   NORMAL=normalize(mix(NORMAL,VIEW_MATRIX[1].xyz,.42));
   float luma=dot(tone,vec3(.25,.65,.1));
   tone=mix(tone,luma*vec3(.57,.87,.69),.65)*mix(.64,1.05,clamp(shade-.47,0.,1.));
  }else{
   vec3 face=cross(dFdx(VERTEX),dFdy(VERTEX));
   face*=inversesqrt(max(dot(face,face),1e-32));
   NORMAL=normalize(mix(NORMAL,dot(face,NORMAL)<0.?-face:face,.63));
  }
  float snow=coat*smoothstep(.03,.85,(mat3(INV_VIEW_MATRIX)*NORMAL).y);
  ALBEDO=mix(floor(tone*36.+.5)/36.,vec3(.74,.81,.87),snow);
  EMISSION=tone*.047;
 }else{
 // Keep the full-resolution cutout silhouette, quantize only the colour.
 float grid=cutout?128.:64.;
 if(north && pixel_cell==0.)pigment=mix((floor(pigment*grid)+.5)/grid,pigment,smoothstep(.09,.24,length(VERTEX)));
 vec3 c=textureGrad(albedo,pigment,dFdx(cutout?UV:bark_uv),dFdy(cutout?UV:bark_uv)).rgb*shade;
 if(north){
  c=mix(c,floor(c*30.+.5)/30.,.48);
  c*=cutout?vec3(.94,1.09,.93):vec3(1.09,.97,.86);
 }
 if(cutout){
  NORMAL=normalize(mix(NORMAL,VIEW_MATRIX[1].xyz,.43));
  c*=mix(vec3(.71,.83,.76),vec3(1.02,.58,.29),fern?autumn:0.);

 }else{
  NORMAL_MAP=texture(relief,detail_uv).rgb;
  NORMAL_MAP_DEPTH=.62;
  c*=1.32;
  if(realism){
   vec2 broken=detail_uv*vec2(2.17,2.83)+vec2(.13,.41);
   float ridge=texture(albedo,broken).g;
   NORMAL_MAP=normalize((NORMAL_MAP*2.-1.)+vec3(texture(relief,broken).rg*2.-1.,0.)*.44)*.5+.5;
   c*=.81+.52*ridge;
   float moss=smoothstep(.12,.70,foot_moss+.48*(NORMAL_MAP.y-.5)+.18*ridge);
   c=mix(c,c*vec3(.47,1.08,.38),moss);
   NORMAL_MAP_DEPTH=north?.45:.91;
  }
 }
 if(pixel_cell>0.)c=floor(c*22.+.5)/22.;
 EMISSION=c*.06;
 ALBEDO=mix(c,vec3(.74,.81,.87),coat*smoothstep(.1,.85,(mat3(INV_VIEW_MATRIX)*NORMAL).y));
 }
}

// Keep transmission tied to the same shadow sample as diffuse lighting.
void light(){
 float nl=dot(NORMAL,LIGHT);
 float response=max(nl,0.);
 if(leaf_light && LIGHT_IS_DIRECTIONAL && cutout){
  float through=pow(max(0.,-dot(VIEW,LIGHT)),3.);
  vec3 transmission=vec3(.84,.90,.48)*through*(.10+.26*max(-nl,0.))*(1.-coat);
  DIFFUSE_LIGHT+=(vec3(response*.88)+transmission)*LIGHT_COLOR*ATTENUATION/PI;
 }else{
  if(cutout && !leaf_light)response+=max(-nl,0.)*.23*(1.-coat);
  DIFFUSE_LIGHT+=response*LIGHT_COLOR*ATTENUATION/PI;
 }
}
