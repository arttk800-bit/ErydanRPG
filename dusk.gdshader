shader_type canvas_item;
render_mode unshaded;
uniform float sim_clock;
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
 COLOR=vec4(c,1.);
}
