shader_type spatial;
render_mode specular_disabled;
uniform sampler2D bark : source_color,filter_linear_mipmap;
uniform vec3 rider;
uniform vec2 focus;
uniform float pixel_cell;
uniform float reach=.54;
uniform bool distant=false;
varying float blend;
varying float cover;
uniform float wind;
uniform float coat;
uniform float autumn;
uniform bool deciduous;
uniform float growth=1.;
varying float exposure;
varying vec3 sight;
void vertex(){
 float crown=smoothstep(-.4,.42,VERTEX.y);
 float phase=dot(MODEL_MATRIX[3].xz,vec2(57.,31.));
 exposure=(.83+.14*crown+.065*sin(phase));
 if(pixel_cell>0.){
  vec3 axes=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
  vec3 unit=min(vec3(.015),vec3(.00016*pixel_cell)/max(axes,vec3(.000001)));
  VERTEX=round(VERTEX/unit)*unit;
 }
 VERTEX.x+=sin(TIME*1.83+phase)*wind*crown*.014;
 vec3 at=(VIEW_MATRIX*vec4(rider,1.)).xyz;
 vec3 leaf=(VIEW_MATRIX*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 trunk=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.)).xyz;
 float radius=distance(MODEL_MATRIX[3].xz,focus);
 blend=smoothstep(.17,.24,radius);
 float close=PROJECTION_MATRIX[3][3]<.5 ? 1.-smoothstep(.28,.65,trunk.z/min(-.001,at.z)) : 0.;
 cover=(1.-close)*(1.-smoothstep(reach*.82,reach*1.05,radius));
 float ratio=PROJECTION_MATRIX[3][3]<.5 ? clamp(leaf.z/min(-.001,at.z),.14,1.) : 1.;
 sight=vec3((leaf.xy-at.xy*ratio)/ratio,leaf.z-at.z);
}
void fragment(){
 vec2 sample_uv=UV;
 if(pixel_cell>0.)sample_uv=(floor(UV*160./pixel_cell)+.5)*pixel_cell/160.;
 float d=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837))));
 if(d>=cover || (distant ? d>=blend : d<blend))discard;
 if(sight.z>0.){
  float fade=smoothstep(.027,.058,length(sight.xy*vec2(1.,.8)));
  if(d>fade)discard;
 }
 vec3 c=texture(bark,sample_uv).rgb;
 float leaves=smoothstep(.01,.13,c.g-c.r*.74);
 vec3 tint=deciduous?mix(vec3(.78,1.,.68),vec3(.93,.75,.47),autumn):vec3(.63,.81,.65);
 if(deciduous){
  float mix_leaf=smoothstep(.0,.95,autumn+.19*sin(sample_uv.y*21.+exposure*16.));
  tint=mix(vec3(.8,1.,.72),vec3(1.64,.66,.23),mix_leaf);
  if(d>mix(1.,.12+.88*growth,leaves))discard;
 }
 c*=mix(vec3(1.),tint,leaves);
 float frost=coat*smoothstep(-.12,.8,(mat3(INV_VIEW_MATRIX)*NORMAL).y);
 if(pixel_cell>0.)c=floor(c*22.+.5)/22.;
 EMISSION=c*.06;
 ALBEDO=mix(c*exposure,vec3(.78,.83,.88),frost);
}
