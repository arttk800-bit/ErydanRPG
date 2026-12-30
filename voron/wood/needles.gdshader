shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D bark:source_color,filter_linear_mipmap;
uniform vec2 focus;
uniform float pixel_cell;
uniform vec3 rider;
uniform float reach;
uniform float range_m;
uniform float wind;
uniform float coat;
uniform float autumn;
uniform bool foliage;
varying float fade;
varying float value;
varying vec3 sight;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 float phase=dot(root.xz,vec2(47.,149.));
 float h=clamp(VERTEX.y,0.,1.);
 value=.78+.095*sin(phase)+.17*h;
 float dist=distance(root.xz,focus);
 float end=min(reach*1.05,range_m*.01);
 fade=1.-smoothstep(end*.77,end,dist);
 if(pixel_cell>0.){
  vec3 axes=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
  vec3 unit=min(vec3(.015),vec3(.00016*pixel_cell)/max(axes,vec3(.000001)));
  VERTEX=round(VERTEX/unit)*unit;
 }
 if(foliage)VERTEX.x+=wind*.009*h*h*sin(phase+TIME*1.7);
 vec3 eye=(VIEW_MATRIX*vec4(rider,1.)).xyz;
 vec3 leaf=(VIEW_MATRIX*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float ratio=PROJECTION_MATRIX[3][3]<.5?clamp(leaf.z/min(-.001,eye.z),.12,1.):1.;
 sight=vec3((leaf.xy-eye.xy*ratio)/ratio,leaf.z-eye.z);
}
void fragment(){
 vec2 sample_uv=UV;
 if(pixel_cell>0.)sample_uv=(floor(UV*160./pixel_cell)+.5)*pixel_cell/160.;
 vec4 tex=texture(bark,sample_uv);
 if(tex.a<.39)discard;
 float opacity=fade;
 if(sight.z>0.)opacity*=smoothstep(.027,.058,length(sight.xy*vec2(1.,.77)));
 if(opacity<1. && opacity<=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005837)))))discard;
 if(!FRONT_FACING)NORMAL=-NORMAL;
 vec3 c=tex.rgb*value;
 if(foliage){
  float green=smoothstep(.0,.08,c.g-.81*c.r);
  NORMAL=normalize(mix(NORMAL,VIEW_MATRIX[1].xyz,green*.57));
  c*=mix(vec3(.86,.79,.71),vec3(.68+.13*autumn,.79,.61),green);
  c=mix(c,vec3(dot(c,vec3(.26,.63,.11))),.22);
 }
 if(pixel_cell>0.)c=floor(c*22.+.5)/22.;
 EMISSION=c*.06;
 ALBEDO=mix(c,vec3(.74,.81,.87),coat*smoothstep(.1,.85,(mat3(INV_VIEW_MATRIX)*NORMAL).y));
}
