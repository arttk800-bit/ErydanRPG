shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D field : filter_linear,repeat_disable;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform sampler2D canopy_map : filter_linear_mipmap,repeat_disable;
uniform float span;
uniform vec3 sun;
uniform float daylight;
varying vec2 p;
float noise2(vec2 xy){return texture(grain,xy/256.).r;}
vec4 lookup(vec2 q){return texelFetch(field,ivec2(q),0);}
vec4 data(vec2 pt){
 vec2 a=clamp(pt,vec2(0.),vec2(1534.999,1022.999));
 vec2 f=fract(a); a=floor(a);
 return mix(mix(lookup(a),lookup(a+vec2(1,0)),f.x),mix(lookup(a+vec2(0,1)),lookup(a+vec2(1)),f.x),f.y);
}
float elev(vec4 v){return dot(v.rg,vec2(85.,.33203125))-16.;}
float h(vec2 pt){return max(0.,elev(data(pt)));}
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 VERTEX.y=h(p);
 float s=clamp(span*.002,.54,1.8);
 NORMAL=normalize(vec3(h(p-vec2(s,0))-h(p+vec2(s,0)),2.*s,h(p-vec2(0,s))-h(p+vec2(0,s))));
}
void fragment(){
 vec4 v=data(p);
 float z=min(elev(v),min(min(p.x,p.y),min(1535.-p.x,1023.-p.y))*.23-21.+6.*noise2(p*.038));
 float small=noise2(p*4.3);
 float speck=noise2(p*17.);
 float n=noise2(p*.56)*.56+small*.24+speck*.20;
 float farview=smoothstep(105.,385.,span);
 vec4 cover=texture(canopy_map,(p+.25)/vec2(1536.,1024.));
 float coast=z+(n-.5)*.24;
 vec3 c;
 if(coast<0.){
  float w=noise2(p*vec2(.8,8.)+vec2(0.,TIME*.54));
  float d=-coast;
  c=mix(vec3(.29,.48,.45),vec3(.11,.29,.33),smoothstep(.0,1.15,d));
  c=mix(c,vec3(.054,.133,.188),smoothstep(.7,8.,d));
  c+=.019*(noise2(p*.056)-.5)+.07*(w-.5)*(1.-farview);
  c+=.26*smoothstep(.822,.97,w)*small*(1.-farview);
  c+=.19*(1.-smoothstep(.0,.13+.5*farview,d));
 }else{
  float cold=1.-smoothstep(80.,275.,p.y-z*4.+24.*(v.a-.5));
  float snow=smoothstep(21.,27.,z+17.*cold+4.*n);
  float arid=(1.-smoothstep(.08,.38,v.a))*smoothstep(530.,770.,p.y);
  float steep=1.-dot(normalize(NORMAL),normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz));
  vec3 meadow=mix(vec3(.55,.435,.249),vec3(.256,.344,.192),v.a);
  meadow=mix(meadow,vec3(.7,.47,.285),arid);
  meadow=mix(meadow,vec3(.42,.46,.39),cold);
  float trees=smoothstep(.35,.91,v.b+(small-.5)*.39)*(1.-arid);
  vec3 woodland=mix(vec3(.28,.29,.145),vec3(.099,.204,.156),v.a);
  c=mix(meadow,woodland,trees*(.48+.51*farview));
  c=mix(vec3(.55,.508,.388),c,smoothstep(.08,.47,coast));
  c=mix(c,mix(vec3(.23,.222,.211),vec3(.52,.49,.426),n),smoothstep(.064,.31,steep+n*.11));
  c=mix(c,vec3(.821,.861,.873),snow*(1.-smoothstep(.15,.55,steep)));
  c*=.60+.56*n+.16*speck;
  c=c*(1.-cover.a*smoothstep(92.,216.,span))+cover.rgb*smoothstep(92.,216.,span);
  float canopy=noise2(p*.97);
  c*=1.-trees*.32*smoothstep(.15,.83,canopy);
  c*=1.-.19*smoothstep(.14,.55,steep);
 }
 // Soft contact and canopy shadows beyond the directional shadow cascade.
 vec2 shift=sun.xz/max(.22,sun.y);
 vec2 extent=vec2(1536.,1024.);
 float occlusion=cover.a*.35;
 occlusion+=texture(canopy_map,(p+shift*.9)/extent).a*.28;
 occlusion+=texture(canopy_map,(p+shift*1.7)/extent).a*.35;
 occlusion+=texture(canopy_map,(p+shift*2.35)/extent).a*.23;
 c*=1.-occlusion*(.46+.28*daylight)*(1.-smoothstep(125.,350.,span));
 if(coast<0.){
  float glitter=pow(max(0.,noise2(p*vec2(.78,9.)+vec2(TIME*.25,TIME*.6))),8.);
  c+=vec3(.87,.64,.33)*glitter*.42*daylight*(1.-farview);
 }
 ALBEDO=c*vec3(.85,.89,.93);
}
