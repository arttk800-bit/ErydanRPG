shader_type spatial;
uniform bool woods;
float grain(vec2 p){
 vec3 v=fract(p.xyx*.1031);
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.y)*v.z);
}
float noise2(vec2 uv){
 vec2 p=floor(uv), f=smoothstep(vec2(0.),vec2(1.),fract(uv));
 return mix(mix(grain(p),grain(p+vec2(1,0)),f.x),mix(grain(p+vec2(0,1)),grain(p+1.),f.x),f.y);
}
void fragment(){
 vec2 p=(UV-.5)*vec2(48.,42.);
 float n=noise2(p*.51)*.65+noise2(p*4.)*.35;
 float dust=grain(floor(p*34.));
 vec3 base;
 if(woods){
  float track=abs(p.y+.58*sin(p.x*.62));
  base=mix(vec3(.235,.143,.073),vec3(.097,.132,.047),smoothstep(.42,1.9,track+n*1.7-.64));
  if(abs(track-.68)<.09)base*=.69;
 }else{
  vec2 tile=p*vec2(.93,1.65);
  tile.x+=mod(floor(tile.y),2.)*.5;
  vec2 seam=abs(fract(tile)-.5);
  base=mix(vec3(.105,.102,.096),vec3(.24,.211,.174),grain(floor(tile))*.67+n*.27);
  if(max(seam.x,seam.y)>.48+n*.013)base*=.42;
 }
 ALBEDO=base*(.53+n*.71+dust*.24);
 ROUGHNESS=.96;
}
