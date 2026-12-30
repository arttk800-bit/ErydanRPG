shader_type canvas_item;
render_mode unshaded;
uniform float sim_clock;
uniform float forest;
uniform vec3 shaft;
uniform float under_trees;
uniform float strength=0.56;
uniform vec3 storm;
uniform float density;
uniform float haze;
uniform float daylight;
uniform vec2 grid;

float hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float layer(vec2 pixel,float speed,float stride,float rain,float gale){
 float s=sim_clock*speed;
 float skew=.23+gale*1.65;
 vec2 p=vec2(pixel.x-pixel.y*skew,pixel.y-s);
 p.x+=sin(s*.042+floor(p.y/stride)*.33)*2.*(1.-rain);
 vec2 id=floor(p/stride);
 float h=hash(id);
 vec2 a=fract(p/stride)-.5+(vec2(h,hash(id+43.))-.5)*.64;
 a*=stride;
 a.y/=1.+rain*7.;
 return (1.-smoothstep(.2,1.15+gale*.35-rain*.34,length(a)))*step(h,.74*density);
}
void fragment(){
 // One nearest-filtered sample per world pixel at every zoom level.
 vec3 base=texture(TEXTURE,UV).rgb;
 float luma=dot(base,vec3(.27,.63,.1));
 vec3 grey=mix(vec3(luma),base,.63)*vec3(.79,.87,.96)+vec3(.005,.021,.036)*(1.-luma);
 grey=mix(grey,vec3(.33,.413,.48),.17*pow(1.-UV.y,3.));
 vec3 c=mix(base,grey,strength);
 vec3 air=mix(vec3(.18,.23,.33),vec3(.76,.815,.84),daylight);
 float fog=(.11*storm.x+.13*storm.y+.42*storm.z)*haze;
 c=mix(c,air,fog*(1.-.52*UV.y));
 if(density>.01 && storm.x+storm.y>.001){
  vec2 p=floor(UV*grid);
  float r=storm.x;
  float fall=layer(p,36.+r*310.+storm.z*59.,15.,r,storm.z)*.58;
  fall+=layer(p+67.,61.+r*348.+storm.z*100.,23.,r,storm.z)*.87;
  c=mix(c,vec3(.84,.9,1.),min(.95,fall*(.53*r+storm.y)*(.45+.55*daylight)));
 }
 {
  // Luminance bands retain local hues, even in moonlight.
  float lum=dot(c,vec3(.27,.63,.1));
  float lift=.055*(1.-daylight)*smoothstep(.015,.16,lum);
  vec3 lit=c+lift*vec3(.75,.88,1.12);
  float value=dot(lit,vec3(.27,.63,.1));
  float step_size=mix(38.,23.,daylight);
  float ramp=floor(value*step_size+.5)/step_size;
  c=mix(c,lit+vec3(ramp-value)*.22,.53);
 }
 float far_plane=pow(1.-UV.y,3.);
 vec3 shadows=vec3(.039,.075,.097)*(1.-smoothstep(.06,.48,luma));
 vec3 amber=vec3(1.13,1.035,.89);
 vec3 toned=mix(c+shadows,c*amber,smoothstep(.04,.57,luma));
 toned=mix(toned,vec3(.77,.78,.70),far_plane*.085*daylight);
 if(strength>.9){
  vec2 dx=vec2(2.6/grid.x,0.);
  vec2 dy=vec2(0.,2.6/grid.y);
  vec3 halo=.25*(texture(TEXTURE,UV+dx).rgb+texture(TEXTURE,UV-dx).rgb+texture(TEXTURE,UV+dy).rgb+texture(TEXTURE,UV-dy).rgb);
  toned+=max(halo-vec3(.56),vec3(0.))*.28;
 }
 float dim=1.-smoothstep(.04,.44,luma);
 toned=mix(toned,toned*vec3(.99,.98,.965)+dim*vec3(.009,.024,.027),forest);
 toned=mix(toned,vec3(dot(toned,vec3(.25,.65,.1))),.11*forest);
 vec2 corner=UV-.5;
 toned*=1.-.23*dot(corner,corner);
 vec3 final_rgb=mix(c,toned,strength);
 if(under_trees>.001){
  // Separate cool shade from sunlit surfaces, keeping the sky and HUD intact.
  float y=dot(final_rgb,vec3(.26,.64,.10));
  float leaf=smoothstep(.018,.19,final_rgb.g-max(final_rgb.r,final_rgb.b));
  vec3 forest_rgb=mix(final_rgb,vec3(y),.27*leaf);
  forest_rgb*=mix(vec3(.91,.97,1.04),vec3(1.075,1.025,.94),smoothstep(.21,.64,y));
  final_rgb=mix(final_rgb,forest_rgb,under_trees*(1.-smoothstep(.65,.94,y)));
 }
 if(shaft.z>.001){
  // Sample the area around the projected disk, not just bright clouds.
  vec2 aspect=vec2(grid.x/grid.y,1.);
  float visibility=0.;
  for(int j=0;j<9;j++){
   vec2 tap=shaft.xy+vec2(float(j%3)-1.,float(j/3)-1.)*.007/aspect;
   vec2 border=min(tap,1.-tap);
   vec3 probe=textureLod(TEXTURE,clamp(tap,vec2(.001),vec2(.999)),0.).rgb;
   visibility+=smoothstep(.76,.97,dot(probe,vec3(.26,.64,.10)))*smoothstep(0.,.035,min(border.x,border.y))/9.;
  }
  // Radial integration of bright gaps in the game viewport, before the HUD.
  vec2 toward=shaft.xy-UV;
  float radius=length(toward*vec2(grid.x/grid.y,1.));
  float rays=0.;
  float jitter=hash(floor(UV*grid));
  for(int i=0;i<32;i++){
   float t=(float(i)+jitter)/32.;
   vec2 sample_uv=UV+toward*t;
   vec2 margin=min(sample_uv,1.-sample_uv);
   float edge=smoothstep(.0,.034,min(margin.x,margin.y));
   vec3 sky_sample=textureLod(TEXTURE,clamp(sample_uv,vec2(.001),vec2(.999)),0.).rgb;
   float hot=smoothstep(.69,.97,dot(sky_sample,vec3(.25,.62,.13)));
   rays+=hot*edge*(1.-.45*t);
  }
  float glow=visibility*shaft.z*(rays/32.)*(.36+.52*exp(-7.*radius))*(1.-smoothstep(.32,1.08,radius));
  final_rgb+=vec3(1.,.83,.56)*glow*(1.-clamp(final_rgb,vec3(0.),vec3(1.)));
 }
 COLOR=vec4(final_rgb,1.);
}
