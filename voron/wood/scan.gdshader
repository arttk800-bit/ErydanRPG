shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D albedo:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D mask:filter_linear_mipmap,repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap,repeat_enable;
uniform bool cutout;
uniform bool realism;
varying float foot_moss;
uniform float wind;
uniform float coat;
uniform float autumn;
uniform float reach;
uniform float lod_role=0.;
uniform float lod_center=.36;
varying float lod_weight;
uniform float range_m;
uniform vec2 focus;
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
 if(!cutout){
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
 if(cutout) VERTEX.x+=.004*wind*height*height*sin(TIME*1.9+phase);
 shade=.86+.13*sin(phase)+.23*height;
 float east=(base.x-443.)*100.;
 if(realism && range_m>30.){
  float stand=smoothstep(30.,54.,east)*(1.-smoothstep(249.,274.,east));
  shade*=mix(1.,.78+.21*height+.08*sin(phase*3.),stand);
 }
 float dist=distance(base.xz,focus);
 lod_weight=smoothstep(lod_center-.05,lod_center+.05,dist);
 float limit=abs(lod_role)>.5 ? reach : min(reach,range_m*.01);
 fade=1.-smoothstep(limit*.8,limit,distance(base.xz,focus));
 vec3 eye=(VIEW_MATRIX*vec4(rider,1.)).xyz;
 vec3 leaf=(VIEW_MATRIX*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float r=PROJECTION_MATRIX[3][3]<.5?clamp(leaf.z/min(-.001,eye.z),.12,1.):1.;
 sight=vec3((leaf.xy-eye.xy*r)/r,leaf.z-eye.z);
}
void fragment(){
 if(cutout && texture(mask,UV,-.45).r<.28)discard;
 float dither=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))));
 if((lod_role<-.5 && dither<lod_weight) || (lod_role>.5 && dither>=lod_weight))discard;
 float alpha=fade;
 if(sight.z>0.)alpha*=smoothstep(.016,.032,length(sight.xy*vec2(1.,.77)));
 if(alpha<1. && alpha<=fract(dither+.47))discard;
 if(!FRONT_FACING)NORMAL=-NORMAL;
 vec3 c=texture(albedo,cutout?UV:bark_uv).rgb*shade;
 if(cutout){
  NORMAL=normalize(mix(NORMAL,VIEW_MATRIX[1].xyz,.43));
  c*=vec3(.71+.13*autumn,.83,.76);

 }else{
  NORMAL_MAP=texture(relief,bark_uv).rgb;
  NORMAL_MAP_DEPTH=.62;
  c*=1.32;
  if(realism){
   float moss=smoothstep(.22,.73,foot_moss+.42*(NORMAL_MAP.y-.5));
   c=mix(c,c*vec3(.62,.91,.48),moss);
   NORMAL_MAP_DEPTH=.91;
  }
 }
 ALBEDO=mix(c,vec3(.74,.81,.87),coat*smoothstep(.1,.85,(mat3(INV_VIEW_MATRIX)*NORMAL).y));
}

// Keep transmission tied to the same shadow sample as diffuse lighting.
void light(){
 float nl=dot(NORMAL,LIGHT);
 float response=max(nl,0.);
 if(realism && LIGHT_IS_DIRECTIONAL && cutout){
  float through=pow(max(0.,-dot(VIEW,LIGHT)),3.);
  vec3 transmission=vec3(.84,.90,.48)*through*(.10+.26*max(-nl,0.))*(1.-coat);
  DIFFUSE_LIGHT+=(vec3(response*.88)+transmission)*LIGHT_COLOR*ATTENUATION/PI;
 }else{
  if(cutout && !realism)response+=max(-nl,0.)*.23*(1.-coat);
  DIFFUSE_LIGHT+=response*LIGHT_COLOR*ATTENUATION/PI;
 }
}
