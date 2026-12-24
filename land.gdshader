shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D field : filter_linear,repeat_disable;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform sampler2D canopy_map : filter_linear_mipmap,repeat_disable;
uniform float span;
uniform float wet;
uniform float rain;
uniform float coat;
uniform float bias;
uniform float cloud;
uniform int shade_mode;
varying float pool;
varying float hill;
uniform vec3 sun;
uniform float daylight;
varying vec2 p;
float noise2(vec2 xy){return texture(grain,xy/256.,bias).r;}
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
 vec3 normal=normalize(vec3(h(p-vec2(s,0))-h(p+vec2(s,0)),2.*s,h(p-vec2(0,s))-h(p+vec2(0,s))));
 pool=0.;
 hill=0.;
 if(shade_mode==2 && span<480.){
  // Horizon samples in world space avoid self-shadowing on the displaced mesh.
  for(int j=1;j<=4;j++){
   float step_len=float(j*j)*.83;
   float gap=h(p+sun.xz*step_len)-VERTEX.y-sun.y*step_len;
   hill=max(hill,smoothstep(.04,.38+step_len*.13,gap));
  }
 }
 if(VERTEX.y>.12 && span<88. && wet>.015 && normal.y>.91){
  // A fixed shallow basin per patch, filled to a level surface during rain.
  vec2 cell=floor(p/2.7);
  float seed=textureLod(grain,(cell+.5)/256.,0.).r;
  vec2 center=(cell+.5+vec2(seed-.5,sin(seed*21.)*.45)*.31)*2.7;
  vec2 q=p-center;
  float edge=length(q*vec2(.89,1.26))+.35*textureLod(grain,p*2.7/256.,0.).r;
  float level=h(center)-.09+.11*wet;
  float bank=level-VERTEX.y+.095*(.66+.48*seed-edge);
  pool=smoothstep(.00,.065,bank)*smoothstep(.0,.32,wet)*smoothstep(.91,.993,normal.y)
   *(1.-smoothstep(.56+.36*seed,.78+.36*seed,edge))*(1.-smoothstep(.09,.26,level-VERTEX.y))
   *(1.-smoothstep(44.,88.,span))*(1.-coat);
  VERTEX.y=mix(VERTEX.y,level,pool);
  normal=normalize(mix(normal,vec3(0.,1.,0.),pool));
 }
 if(VERTEX.y>.0)VERTEX.y+=coat*.035*smoothstep(.0,.3,VERTEX.y);
 NORMAL=normal;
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
  c*=1.-.28*wet;
  float spread=smoothstep(.12,.54,coat*1.22+.58*(n-.5)-steep*.71);
  c=mix(c,vec3(.76,.826,.914)*(.72+.38*n),spread);
  float mirror=smoothstep(.12,.76,pool+(small-.5)*.23);
  if(mirror>0.){
   vec2 patch=p*3.;
   float pulse=fract(TIME*1.85+noise2(floor(patch)));
   float ring=1.-smoothstep(.006,.072,abs(length(fract(patch)-.5)-pulse*.47));
   float fresnel=pow(1.-abs(dot(NORMAL,VIEW)),2.);
   vec3 sky=mix(vec3(.21,.32,.38),vec3(.56,.71,.81),.4+fresnel);
   c=mix(c,sky*(.78+.29*noise2(p*.5))+.37*rain*ring*(1.-pulse),mirror);
  }
 }
 // Soft contact and canopy shadows beyond the directional shadow cascade.
 if(shade_mode>0){
  vec2 shift=sun.xz/max(.36,sun.y);
  vec2 extent=vec2(1536.,1024.);
  float occlusion=cover.a*.42;
  occlusion+=texture(canopy_map,(p+shift*.9)/extent).a*.35;
  if(shade_mode==2){
   occlusion+=texture(canopy_map,(p+shift*1.54)/extent).a*.31;
   occlusion+=texture(canopy_map,(p+shift*2.19)/extent).a*.19;
  }
  float dim=max(occlusion*.57*(1.-smoothstep(120.,290.,span)),hill*.48*(1.-smoothstep(300.,480.,span)));
  c*=1.-dim*(.42+.58*daylight)*(1.-.68*cloud);
 }
 if(coast<0.){
  float glitter=pow(max(0.,noise2(p*vec2(.78,9.)+vec2(TIME*.25,TIME*.6))),8.);
  c+=vec3(.87,.64,.33)*glitter*.42*daylight*(1.-farview);
 }
 ALBEDO=c*vec3(.85,.89,.93);
}
