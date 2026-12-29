shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float sim_clock;
uniform float forest;
uniform sampler2D forest_floor : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D field : filter_linear,repeat_disable;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform sampler2D canopy_map : filter_linear,repeat_disable;
uniform sampler2D crowns : filter_nearest,repeat_enable;
uniform float side;
uniform float morph;
uniform sampler2D alpine : filter_linear_mipmap,repeat_disable;
uniform float span;
uniform float wet;
uniform bool crossing=false;
uniform sampler2D fresh : filter_linear,repeat_disable;
uniform float freeze;
uniform float autumn;
uniform float green;
uniform float coat;
uniform bool traces=false;
uniform vec2 track_origin;
uniform sampler2D prints : filter_linear,repeat_disable;
uniform float bias;
uniform float cloud;
uniform int shade_mode;

varying float hill;
varying float rock_y;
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
uniform vec4 mount_at;
uniform sampler2D roots : filter_linear,repeat_disable;
uniform sampler2D relief : filter_linear,repeat_disable;
float h(vec2 pt){
 float height=max(0.,elev(data(pt)));
 if(pt.x>443.31 && pt.x<446.5 && pt.y>455.51 && pt.y<456.73){
  vec2 uv=((pt-vec2(443.,456.))*400.+vec2(64.5,208.5))/vec2(1536.,512.);
  height+=textureLod(relief,uv,0.).r;
 }
 return height;
}
void vertex(){
 vec2 index=round(VERTEX.xz*192.);
 VERTEX.xz=(index-mod(index,vec2(2.))*morph)*(side/192.);
 // More coverage on the outer grid while keeping the same centre spacing.
 vec2 rim=smoothstep(vec2(58.),vec2(96.),abs(index));
 VERTEX.xz*=1.+rim*.79;
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 VERTEX.y=h(p);
 float s=clamp(span*.014,.005,1.8);
 vec3 normal=normalize(vec3(h(p-vec2(s,0))-h(p+vec2(s,0)),2.*s,h(p-vec2(0,s))-h(p+vec2(0,s))));

 hill=0.;
 if(shade_mode==2 && span<1100.){
  // Horizon samples in world space avoid self-shadowing on the displaced mesh.
  for(int j=1;j<=3;j++){
   float step_len=float(j*j)*(span<1. ? .012 : .83);
   float gap=h(p+sun.xz*step_len)-VERTEX.y-sun.y*step_len;
   hill=max(hill,smoothstep(.001,.012+step_len*.13,gap));
  }
 }
 if(VERTEX.y>.0)VERTEX.y+=coat*.00065*smoothstep(.0,.3,VERTEX.y);
 float high=smoothstep(14.,26.,VERTEX.y)*(1.-smoothstep(75.,156.,span));
 if(high>0.){
  vec2 fault=vec2(p.x+.27*p.y,p.y+.14*VERTEX.y);
  float r=abs(textureLod(grain,fault*.005,0.).r-.48);
  VERTEX.y+=high*(.19-r)*1.32;
 }
 rock_y=VERTEX.y;
 NORMAL=normal;
}
// Project nearby crowns on the ground using the moving sun. Stable in
// world space, with a penumbra at least one render pixel wide.
float woodland(vec2 q,vec2 light){
 vec2 grid=q*14.;
 vec2 center=floor(grid+light*1.35);
 float occ=0.;
 float soft=.19+.022*span;
 for(int y=-1;y<=1;y++){
  for(int x=-1;x<=1;x++){
   vec2 cell=center+vec2(float(x),float(y));
   vec4 c=textureLod(crowns,(cell+.5)/588.,0.);
   vec2 offset=cell+c.xy-grid;
   vec2 axis=light*c.z*4.2;
   float t=clamp(dot(axis,offset)/max(.001,dot(axis,axis)),.26,.84);
   float d=length(offset-axis*t);
   float r=c.w*(.97-.46*t);
   occ=max(occ,step(.01,c.z)*(1.-smoothstep(r-soft,r+soft,d)));
  }
 }
 return occ;
}
void fragment(){
 vec3 plane=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
 vec4 v=data(p);
 float z=elev(v);
 float shore=min(z,min(min(p.x,p.y),min(1535.-p.x,1023.-p.y))*.23-21.+6.*noise2(p*.038));
 float near_rock=smoothstep(12.,20.,z);
 vec4 detail=vec4(.5,.5,.5,1.);
 if(near_rock>.001)detail=texture(alpine,(p+.25)/vec2(1536.,1024.));
 vec3 rock_normal=normalize(vec3(detail.r*2.-1.,max(.03,detail.a),detail.g*2.-1.));
 vec3 rock_view=(VIEW_MATRIX*vec4(rock_normal,0.)).xyz;
 NORMAL=normalize(mix(normalize(NORMAL),rock_view,.89*near_rock));
 float small=noise2(p*4.3);
 float speck=noise2(p*17.);
 float n=noise2(p*.56)*.56+small*.24+speck*.20;
 float farview=smoothstep(105.,385.,span);

 float coast=shore+(n-.5)*.024;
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
  float snow=smoothstep(34.,53.,z+5.*cold+16.*(n-.5));
  float arid=(1.-smoothstep(.08,.38,v.a))*smoothstep(530.,770.,p.y);
  float steep=1.-dot(normalize(NORMAL),normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz));
  vec3 meadow=mix(vec3(.55,.435,.249),vec3(.256,.344,.192),v.a);
  meadow=mix(meadow,vec3(.7,.47,.285),arid);
  meadow=mix(meadow,vec3(.42,.46,.39),cold);
  c=meadow;
  c=mix(vec3(.55,.508,.388),c,smoothstep(.08,.47,coast));
  c=mix(c,mix(vec3(.23,.222,.211),vec3(.52,.49,.426),n),smoothstep(.064,.31,steep+n*.11));
  float strata=z*1.35+p.x*.32-p.y*.18+1.6*noise2(p*.19);
  float bands=.52*noise2(vec2(strata,p.y*.38))+.48*smoothstep(.03,.31,fract(strata*.36));
  vec3 slate=mix(vec3(.215,.232,.262),vec3(.62,.57,.497),.63*bands+.37*n);
  c=mix(c,slate,max(smoothstep(13.,24.,z),smoothstep(.12,.48,steep)));
  c=mix(c,vec3(.865,.91,.948),snow*(1.-smoothstep(.28,.92,steep+.31*(bands-.53))));
  c*=.60+.56*n+.16*speck;
  if(near_rock>.001){
   vec3 nw=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
   vec3 weights=nw*nw;
   vec3 q=vec3(p.x,rock_y,p.y);
   float grain3=dot(weights,vec3(noise2(q.yz*12.),noise2(q.xz*12.),noise2(q.xy*12.)));
   if(dot(plane,NORMAL)<0.)plane=-plane;
   NORMAL=normalize(mix(NORMAL,plane,.37*near_rock*(1.-smoothstep(46.,133.,span))));
   float stain=noise2(vec2(p.x-p.y*.67,rock_y*.64+p.y*.32)*3.58);
   float seam=rock_y+p.x*.17+p.y*.08+.11*grain3+.31*stain;
   float bed=noise2(vec2(seam*9.47,(p.x+p.y)*1.53));
   float joint=1.-smoothstep(.11,.34,bed);
   vec3 rock=mix(vec3(.29,.32,.37),vec3(.53,.49,.43),stain);
   rock*=.56+.42*grain3+.41*stain+.37*bed-.28*joint;
   float cracks=abs(noise2(vec2(p.x+p.y*.3,p.y*.54+rock_y*.12)*1.84+grain3*.32)-.51);
   float ledge=smoothstep(.035,.16,cracks);
   rock*=.71+.29*ledge+.17*(grain3-.5);
   float shelf=smoothstep(.22,.83,nw.y+.47*(grain3-.5)+.45*(stain-.5)+.69*(.51-detail.b));
   float frost=smoothstep(.30,.58,snow*(shelf+.14)+.34*(bed-.5));
   rock*=.8+.36*detail.b;
   c=mix(c,mix(rock,vec3(.84,.89,.96)*(.86+.23*grain3),frost)*(.58+.68*detail.b),near_rock);
  }
  c*=1.-.08*smoothstep(.14,.55,steep);
  c*=mix(mix(vec3(.91,1.08,.96),vec3(1.09,.98,.85),autumn),vec3(1.),near_rock);
  c+=vec3(.035,.07,.0)*green;
  if(crossing){
   float dist=abs(p.y-455.25-.33*sin(p.x*.62))+.38*(speck-.5);
   float trail=(1.-smoothstep(.56,1.24,dist))*(1.-smoothstep(11.,16.,abs(p.x-438.)));
   c=mix(c,vec3(.46,.341,.226)*(.72+.5*n+.15*speck),trail*.86);
  }
  float micro=(noise2(p*72.)-.5)*.32+(noise2(p*305.)-.5)*.22+(noise2(p*835.)-.5)*.16;
  c*=1.+micro*(1.-smoothstep(2.,18.,span));
  if(span<.39){
   // Pebbles and broken patches of grass, anchored to world coordinates.
   vec2 clump_uv=(floor(p*1600.)+.5)/1600.;
   float grit=textureLod(grain,clump_uv*5.36,0.).r;
   float tufts=textureLod(grain,clump_uv*.81,0.).r;
   float shade=(floor(tufts*6.)-2.5)*.046+(floor(grit*5.)-2.)*.029;
   float leaf=smoothstep(.81,.95,grit)*smoothstep(.38,.78,tufts);
   c=mix(c,c*(1.+shade)+leaf*vec3(.145,.104,.033),1.-smoothstep(.17,.39,span));
  }
  vec2 lane=(p-vec2(442.92,456.231))*100.;
  if(abs(lane.x)<20. && abs(lane.y)<4.3){
   vec2 slab=(lane+vec2(sin(lane.y*1.31)*.086,sin(lane.x)*.02))*vec2(2.47,3.7);
   slab.x+=mod(floor(slab.y),2.)*.5;
   vec2 edge=abs(fract(slab)-.5);
   float joint=smoothstep(.347,.504,length(max(edge-.29,vec2(0.)))+.29);
   float tint=fract(sin(dot(floor(slab),vec2(42.71,18.011)))*4107.);
   vec3 cobble=mix(vec3(.205,.165,.125),vec3(.426,.38,.32),tint);
   cobble*=1.-.29*joint;
   float patch=noise2(lane*1.36);
   float border=max(abs(lane.x)-16.,abs(lane.y)-2.68);
   float road=1.-smoothstep(-.43,.72,border+(patch-.5)*1.2);
   c=mix(c,cobble*(.72+.49*patch),road);
  }
  vec2 east=(p-vec2(443.,456.))*100.;
  if(east.x>2.&&east.x<298.){
   float x=east.x;
   float z=23.+smoothstep(8.,45.,x)*(6.*sin(x*.057)+3.*sin(x*.139));
   float r=abs(east.y-z);
   float fleck=noise2(east*1.52);
   float litter=noise2(east*3.35);
   float clumps=noise2(east*.61);
   float banks=smoothstep(1.7,3.8,r)*smoothstep(25.,44.,x)*(1.-smoothstep(272.,283.,x));
   vec3 moss=mix(vec3(.168,.124,.065),vec3(.303,.338,.135),smoothstep(.21,.76,clumps+.25*(litter-.5)));
   c=mix(c,moss*(.65+.55*litter+.22*fleck),banks*.64);
   float grit=noise2(east*10.5);
   float rut=1.-smoothstep(.045,.245,abs(r-.76+.11*(fleck-.5))+.055*grit);
   float path=(1.-smoothstep(1.23,2.4,r+.86*(fleck-.5)))*smoothstep(2.,9.,x)*(1.-smoothstep(273.,288.,x));
   float clearing=1.-smoothstep(3.,11.,length(east-vec2(284.,23.))+fleck*2.);
   vec3 dirt=mix(vec3(.168,.102,.056),vec3(.39,.281,.154),.35*noise2(east*.24)+.65*fleck);
   float groove=exp(-pow(abs(r-2.27)*2.,2.));
   c*=1.-.29*groove;
   float clouds=smoothstep(.22,.74,noise2(east*.045+sim_clock*vec2(.05,.024)));
   c*=.84+.16*clouds;
   dirt*=.77+.39*grit+.18*smoothstep(.68,.77,grit);
   dirt=mix(dirt,c,.35*(1.-smoothstep(.08,.47,r)) * fleck);
   dirt+=vec3(.13,.11,.08)*smoothstep(.72,.86,grit)*smoothstep(.44,.62,litter);
   float pinewoods=smoothstep(97.,135.,x)*(1.-smoothstep(213.,247.,x));
   dirt=mix(dirt,dirt*vec3(1.42,1.62,1.93)+vec3(.045,.05,.047),pinewoods*.82);
   // Reuse the moss/stone atlas at two scales, anchored in metres.
   vec3 bed=texture(forest_floor,east*.197).rgb;
   vec3 fines=texture(forest_floor,vec2(east.y,-east.x)*.68).rgb;
   float floor_lum=dot(bed,vec3(.28,.6,.12));
   float grain_lum=dot(fines,vec3(.28,.6,.12));
   float shade_mask=smoothstep(.31,.71,clumps+.34*(litter-.5)+.25*(floor_lum-.34));
   vec3 duff=mix(vec3(.30,.215,.145),vec3(.225,.258,.139),shade_mask);
   duff*=.48+.84*floor_lum+.48*grain_lum;
   duff+=vec3(.12,.093,.052)*smoothstep(.66,.86,litter)*fleck;
   c=mix(c,duff,banks*(.52+.39*pinewoods));
   dirt*=.76+.45*grain_lum+.18*floor_lum;
   dirt=mix(dirt,bed*.92,smoothstep(.65,.86,clumps)*.31);
   dirt=mix(dirt,duff,smoothstep(1.05,2.28,r+.47*(litter-.5))*.67);
   dirt*=1.-wet*.29*max(rut,clumps);
   c=mix(c,dirt*(.86+.14*clouds)*(1.-rut*(.30-.16*pinewoods)),max(path*(.72+rut*.28),clearing));
  }
  c*=1.-.24*wet;
  float drift=.45*noise2(p*.093)+.35*noise2(p*.027)+.20*n;
  float spread=smoothstep(.04,.31,coat*1.28-.82*drift+.002*z-steep*.73);
  c=mix(c,vec3(.76,.826,.914)*(.72+.38*n),spread*(1.-smoothstep(.28,.82,steep)));
  if(traces && spread>.01){
   vec2 q=(p-track_origin)/.512+.5;
   float dent=texture(prints,q).a;
   float lip=texture(prints,q+vec2(-.0008,.001)).a;
   c=mix(c,vec3(.265,.335,.406),spread*dent*.81);
   c+=max(lip-dent,0.)*.14*spread;
  }
 }
 // Soft contact and canopy shadows beyond the directional shadow cascade.
 if(shade_mode>0){
  vec2 yard=p-mount_at.xy;
  vec2 oval=vec2(dot(yard,mount_at.zw),dot(yard,vec2(mount_at.w,-mount_at.z)))*vec2(79.,161.);
  float shadow=1.-smoothstep(.07,1.,dot(oval,oval));
  vec2 address=((p-vec2(443.,456.))*400.+vec2(64.5,208.5))/vec2(1536.,512.);
  c*=1.-.31*max(shadow,texture(roots,address).r);
  float dim=hill*.48*(1.-smoothstep(520.,1100.,span));
  if(span>.6){
  vec2 shift=sun.xz/max(.36,sun.y);
  vec2 extent=vec2(1536.,1024.);
  float occlusion=texture(canopy_map,p/extent).r*.60;
  occlusion+=texture(canopy_map,(p+shift*.22)/extent).r*.35;
  if(shade_mode==2){
   occlusion+=texture(canopy_map,(p+shift*.48)/extent).r*.31;
   occlusion+=texture(canopy_map,(p+shift*.76)/extent).r*.19;
  }
  float broad=occlusion*.51*(1.-.65*smoothstep(95.,600.,span));
  float local=broad;
  if(span<9. && span>.6 && coast>0.){
   vec2 ray=shift/max(1.,length(shift));
   local=mix(.59*woodland(p,ray),broad,smoothstep(3.6,9.,span));
  }
  dim=max(local*smoothstep(.65,1.65,span),dim);
  }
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
 c=mix(c,c*vec3(.99,.97,.94),forest);
 ALBEDO=c*vec3(.85,.89,.93);
}
