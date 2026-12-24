shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float sim_clock;
uniform sampler2D field : filter_linear,repeat_disable;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform sampler2D canopy_map : filter_linear_mipmap,repeat_disable;
uniform float side;
uniform float span;
uniform float wet;
uniform bool crossing=false;
uniform sampler2D fresh : filter_linear,repeat_disable;
uniform float freeze;
uniform float autumn;
uniform float green;
uniform float coat;
uniform float bias;
uniform float cloud;
uniform int shade_mode;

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
 VERTEX.xz*=side;
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 VERTEX.y=h(p);
 float s=clamp(span*.002,.54,1.8);
 vec3 normal=normalize(vec3(h(p-vec2(s,0))-h(p+vec2(s,0)),2.*s,h(p-vec2(0,s))-h(p+vec2(0,s))));

 hill=0.;
 if(shade_mode==2 && span<480.){
  // Horizon samples in world space avoid self-shadowing on the displaced mesh.
  for(int j=1;j<=4;j++){
   float step_len=float(j*j)*.83;
   float gap=h(p+sun.xz*step_len)-VERTEX.y-sun.y*step_len;
   hill=max(hill,smoothstep(.04,.38+step_len*.13,gap));
  }
 }
 if(VERTEX.y>.0)VERTEX.y+=coat*.035*smoothstep(.0,.3,VERTEX.y);
 NORMAL=normal;
}
void fragment(){
 vec4 v=data(p);
 float z=min(elev(v),min(min(p.x,p.y),min(1535.-p.x,1023.-p.y))*.23-21.+6.*noise2(p*.038));
 // Use the geometric face slope only on exposed ridges.
 vec3 face_normal=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
 if(dot(face_normal,NORMAL)<0.)face_normal=-face_normal;
 NORMAL=normalize(mix(normalize(NORMAL),face_normal,.43*smoothstep(12.,34.,z)));
 float small=noise2(p*4.3);
 float speck=noise2(p*17.);
 float n=noise2(p*.56)*.56+small*.24+speck*.20;
 float farview=smoothstep(105.,385.,span);
 vec4 cover=texture(canopy_map,(p+.25)/vec2(1536.,1024.));
 float coast=z+(n-.5)*.24;
 vec3 c;
 if(coast<0.){
  vec2 sea_uv=p+vec2(.31*sin(p.y*1.6+sim_clock*.5),.16*sin(p.x*1.7+sim_clock*.7));
  float w=.62*noise2(sea_uv*vec2(1.7,5.3)+vec2(.17,sim_clock*.54))+.38*noise2(sea_uv.yx*vec2(2.4,1.8)-sim_clock*.27);
  float d=-coast;
  c=mix(vec3(.29,.48,.45),vec3(.11,.29,.33),smoothstep(.0,1.15,d));
  c=mix(c,vec3(.054,.133,.188),smoothstep(.7,8.,d));
  c+=.019*(noise2(p*.056)-.5)+.07*(w-.5)*(1.-farview);
  c+=.26*smoothstep(.822,.97,w)*small*(1.-farview);
  c+=.19*(1.-smoothstep(.0,.13+.5*farview,d));
 }else{
  float cold=1.-smoothstep(80.,275.,p.y-z*4.+24.*(v.a-.5));
  float snow=smoothstep(30.,46.,z+11.*cold+9.*(n-.5));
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
  float strata=z*1.35+p.x*.32-p.y*.18+1.6*noise2(p*.19);
  float bands=.52*noise2(vec2(strata,p.y*.38))+.48*smoothstep(.03,.31,fract(strata*.36));
  vec3 slate=mix(vec3(.215,.232,.262),vec3(.62,.57,.497),.63*bands+.37*n);
  c=mix(c,slate,max(smoothstep(13.,24.,z),smoothstep(.12,.48,steep)));
  c=mix(c,vec3(.865,.91,.948),snow*(1.-smoothstep(.28,.92,steep+.31*(bands-.53))));
  c*=.60+.56*n+.16*speck;
  c=c*(1.-cover.a*smoothstep(92.,216.,span))+cover.rgb*smoothstep(92.,216.,span);
  float canopy=noise2(p*.97);
  c*=1.-trees*.32*smoothstep(.15,.83,canopy);
  c*=1.-.08*smoothstep(.14,.55,steep);
  c*=mix(vec3(.91,1.08,.96),vec3(1.09,.98,.85),autumn);
  c+=vec3(.035,.07,.0)*green;
  if(crossing){
   float dist=abs(p.y-455.25-.33*sin(p.x*.62))+.38*(speck-.5);
   float trail=(1.-smoothstep(.56,1.24,dist))*(1.-smoothstep(11.,16.,abs(p.x-438.)));
   c=mix(c,vec3(.46,.341,.226)*(.72+.5*n+.15*speck),trail*.86);
  }
  c*=1.-.24*wet;
  float drift=.45*noise2(p*.093)+.35*noise2(p*.027)+.20*n;
  float spread=smoothstep(.04,.31,coat*1.28-.82*drift+.002*z-steep*.73);
  c=mix(c,vec3(.76,.826,.914)*(.72+.38*n),spread*(1.-smoothstep(.28,.82,steep)));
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
  float glitter=pow(max(0.,noise2(p*vec2(1.85,5.5)+vec2(sim_clock*.25,sim_clock*.6))),8.);
  c+=vec3(.87,.64,.33)*glitter*.23*daylight*(1.-farview);
  float inland=texture(fresh,(p+.5)/vec2(1536.,1024.)).r;
  float frost=smoothstep(.03,.24,freeze-.27*min(-coast,1.)-.35*noise2(p*.19)-.035*small)*inland;
  vec3 ice=mix(vec3(.32,.54,.625),vec3(.63,.795,.847),n);
  ice+=.16*smoothstep(.79,.96,noise2(p*vec2(3.4,.85)));
  ice=mix(ice,vec3(.77,.85,.89),coat*.48*noise2(p*.71));
  c=mix(c,ice,frost);
 }
 EMISSION=vec3(.048,.061,.084)*smoothstep(14.,42.,z)*daylight;
 ALBEDO=c*vec3(.85,.89,.93);
}
