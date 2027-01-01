shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D bark:source_color,filter_linear_mipmap;
uniform vec2 focus;
uniform float pixel_cell;
uniform bool north=false;
uniform vec3 rider;
uniform float reach;
uniform float range_m;
uniform float wind;
uniform float coat;
uniform float autumn;
uniform bool foliage;
uniform vec4 dye:source_color=vec4(1.);
uniform bool plant;
uniform bool briar;
uniform bool stone;
uniform bool leafy;
uniform float growth=1.;
uniform float stones=.4;
uniform float shrubs=.28;
varying float fade;
varying float value;
varying vec3 sight;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 float phase=dot(root.xz,vec2(47.,149.));
 float h=clamp(VERTEX.y,0.,1.);
 value=.78+.095*sin(phase)+.17*h;
 float dist=distance(root.xz,focus);
 float end=min(reach,stone?stones:(leafy?shrubs:range_m*.01));
 if(leafy){VERTEX.x+=VERTEX.y*(1.-growth)*.54;VERTEX.y*=growth;VERTEX*=smoothstep(0.,.25,growth);}
 fade=1.-smoothstep(end*.77,end,dist);

 if(foliage)VERTEX.x+=wind*.009*h*h*sin(phase+TIME*1.7);
 vec3 eye=(VIEW_MATRIX*vec4(rider,1.)).xyz;
 vec3 leaf=(VIEW_MATRIX*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float ratio=PROJECTION_MATRIX[3][3]<.5?clamp(leaf.z/min(-.001,eye.z),.12,1.):1.;
 sight=vec3((leaf.xy-eye.xy*ratio)/ratio,leaf.z-eye.z);
}
void fragment(){
 vec2 sample_uv=UV;
 float grid=128./max(1.,pixel_cell);
 if(north || pixel_cell>0.)sample_uv=(floor(UV*grid)+.5)/grid;
 vec4 tex=textureGrad(bark,sample_uv,dFdx(UV),dFdy(UV))*dye;
 if(tex.a<.39)discard;
 float opacity=fade;
 if(sight.z>0.)opacity*=smoothstep(.027,.058,length(sight.xy*vec2(1.,.77)));
 if(opacity<1. && opacity<=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837)))))discard;
 if(!FRONT_FACING)NORMAL=-NORMAL;
 vec3 c=tex.rgb*value;
 if(foliage){
  float green=smoothstep(.0,.08,c.g-.81*c.r);
  NORMAL=normalize(mix(NORMAL,VIEW_MATRIX[1].xyz,green*.57));
  c*=mix(vec3(.86,.79,.71),mix(vec3(.68,.79,.61),vec3(1.1,.56,.25),leafy?autumn:0.),green);
  c=mix(c,vec3(dot(c,vec3(.26,.63,.11))),.22);
 }
 if(briar){
  float pigment=max(c.g,c.r*.67);
  c=mix(vec3(.33,.56,.14),vec3(.62,.85,.23),smoothstep(.0,.42,pigment))*(.13+1.6*pigment);
 }
 if(plant)c*=mix(vec3(1.),vec3(1.48,.65,.31),autumn);
 if(stone){
  if(north){
   vec3 facet=cross(dFdx(VERTEX),dFdy(VERTEX));
   facet*=inversesqrt(max(dot(facet,facet),1e-32));
   NORMAL=normalize(mix(NORMAL,dot(facet,NORMAL)<0.?-facet:facet,.83));
  }
  float up=(mat3(INV_VIEW_MATRIX)*NORMAL).y;
  float moss=smoothstep(.29,.64,textureGrad(bark,sample_uv*2.4+.12,dFdx(UV)*2.4,dFdy(UV)*2.4).g+.34*up);
  c=mix(c,c*vec3(.52,1.17,.43)+vec3(.018,.035,.01),moss*.87);
 }
 if(pixel_cell>0.)c=floor(c*22.+.5)/22.;
 EMISSION=c*.06;
 ALBEDO=mix(c,vec3(.74,.81,.87),coat*smoothstep(.1,.85,(mat3(INV_VIEW_MATRIX)*NORMAL).y));
}
