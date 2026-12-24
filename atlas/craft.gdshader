shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D lut : filter_linear_mipmap,repeat_enable;
uniform float night=0.;
uniform float hours=12.;
uniform float wind=1.;
varying vec3 local;
varying vec3 dir;
varying float seed;
float random2(vec2 uv) {return fract(52.982*.01*fract(dot(uv,vec2(.06711056,.00583715)))*98.654);}
void vertex(){
 local=VERTEX;
 dir=NORMAL;
 seed=fract(dot(MODEL_MATRIX[3].xz,vec2(.371,.716)));
}
void fragment(){
 vec3 n=abs(dir);
 vec2 p=n.y>.75?local.xz:vec2(n.x>.69?local.z:local.x,local.y);
 int tag=int(UV2.x+.5);
 vec3 c=COLOR.rgb;
 float grit=texture(lut,p*.73+seed).a;
 vec4 detail=texture(lut,p*.318+seed);
 float coarse=detail.r*.5+detail.g*.32+detail.b*.18;
 float fade=1.-smoothstep(.007,.055,length(fwidth(p)));
 float rough=.88;
 vec3 light=vec3(0.);
 float modulation=.82+.29*coarse+.09*grit;
 if(tag==1 || tag==2 || tag==3){
  vec2 grain=tag==2?p.yx:p;
  if(tag==3)grain=UV;
  vec2 st=grain*vec2(.86,5.5);
  vec4 fibers=texture(lut,vec2(grain.x*.08,grain.y*.81+coarse*.03)+seed);
  vec2 cell=st+vec2(seed*5.,seed*11.);
  vec2 d=fract(cell)-.5;
  float knot=length(d*vec2(2.4,1.3));
  float swirl=(1.-smoothstep(.01,.43,knot))*step(.6,random2(floor(cell)));
  float bands=grain.y*190.+fibers.r*14.+fibers.g*4.+swirl*6.;
  float line=smoothstep(.56,.99,sin(bands));
  float scar=smoothstep(.69,.86,fibers.b*.7+fibers.a*.3);
  modulation=(.66+.53*fibers.r+.16*coarse)*mix(1.,.98+.26*(fibers.g-.5)-.24*line-.38*scar-.47*swirl,fade);
  c=mix(c,vec3(.32,.23,.145),.09);
  rough=.83;
 }else if(tag==4){
  float r=length(UV+vec2(.045,.07));
  float ring=sin((r+detail.b*.042)*45.);
  modulation=.92+.13*ring+.15*(grit-.5)-.24*smoothstep(.87,.98,r);
 }else if(tag==5){
  vec2 stone=p*vec2(2.5,5.9);
  stone.x+=mod(floor(stone.y),2.)*.5;
  vec2 f=abs(fract(stone)-.5);
  float joint=smoothstep(.432,.497,max(f.x,f.y)+(detail.a-.5)*.032);
  modulation=.70+.34*coarse+.24*detail.b+.22*(grit-.5);
  if(UV2.y>.5)modulation*=1.-joint*.32*fade;
  c=mix(c,vec3(.35,.361,.34),.31);
  c=mix(c,vec3(.22,.255,.148),.36*smoothstep(.49,.72,detail.r)*(1.-smoothstep(0.,.67,local.y)));
 }else if(tag==6){
  vec2 roof=vec2(local.x*6.7,abs(local.z)*8.);
  float row=floor(roof.y);
  roof.x+=mod(row,2.)*.5;
  float rand=random2(floor(roof)+seed);
  vec2 t=fract(roof);
  float seam=smoothstep(.42,.5,abs(t.x-.5))*.45+smoothstep(.88,.995,t.y)*.45;
  float bevel=smoothstep(.04,.16,t.x)*(1.-smoothstep(.2,.82,t.x));
  modulation=.72+rand*.35+.2*(coarse-.5)+.19*bevel-.17*t.y-seam*.66;
  modulation=mix(.81,modulation,smoothstep(.01,.6,1.-fwidth(roof.x)));
  c=mix(c,vec3(.23,.18,.16),.14);
  rough=.78;
 }else if(tag==7){
  float household=mod(abs(MODEL_MATRIX[3].x*13.+MODEL_MATRIX[3].z*7.),11.)/11.;
  float t=hours<12.?hours+24.:hours;
  float on=smoothstep(17.7+household,18.3+household,t)*(1.-smoothstep(20.8+household*4.,21.2+household*4.,t));
  on=max(on,smoothstep(28.5+household,29.1+household,t));
  float flicker=.91+.047*sin(TIME*3.+seed*13.)+.035*sin(TIME*7.7+seed*3.);
  float heat=night*on;
  float edge=smoothstep(.005,.054,abs(fract(p.x*3.1)-.5));
  heat*=mix(.54,1.,edge)*(.58+.51*detail.r+.18*sin(p.y*18.));

  c=mix(vec3(.18,.144,.097),vec3(.32,.107,.026),heat);
  light=vec3(1.,.435,.093)*heat*flicker*(.81+.28*seed);
 }else if(tag==8){
  modulation=.78+coarse*.46+(.5-grit)*.14;
  c*=vec3(.87,.87,.82);
  c*=.81+.16*detail.r;
  c=mix(c,vec3(.21,.158,.087),.46*(1.-smoothstep(.03,.38,local.y+.09*detail.r)));
 }else if(tag==10 || tag==11){
  vec2 reed=vec2(local.x+.012*sin(local.z*13.+local.x*7.),abs(local.z)+local.y*.07);
  vec4 blades=texture(lut,reed*vec2(4.2,.35));
  float course=fract(reed.y*8.6+.11*detail.b);
  modulation=.46+.24*detail.r+.28*blades.r+.33*blades.g+.24*blades.b;
  modulation*=1.-fade*(.28*smoothstep(.78,.998,course)+.21*step(.69,blades.a));
  if(tag==11)modulation*=.66;
 }else if(tag==9){
  modulation=.87+detail.b*.16+.17*(grit-.5);
  rough=.51;
 }
 ALBEDO=c*clamp(modulation,.25,1.32);
 EMISSION=light;
 ROUGHNESS=rough;
}
