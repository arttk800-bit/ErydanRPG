shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene_color:hint_screen_texture,filter_nearest,repeat_disable;
uniform float pixel_cell;
uniform float sim_clock;
uniform float forest;
uniform float under_trees;
uniform float strength=0.56;
uniform vec3 storm;

uniform float haze;
uniform float daylight;
uniform vec2 grid;

void fragment(){
 vec2 lattice=min(grid,vec2(grid.x/grid.y,1.)*floor(400./max(pixel_cell,1.)));
 vec2 coord=pixel_cell>0.?(floor(SCREEN_UV*lattice)+.5)/lattice:SCREEN_UV;
 // One nearest-filtered sample per world pixel at every zoom level.
 vec3 base=texture(scene_color,coord).rgb;
 float luma=dot(base,vec3(.27,.63,.1));
 vec3 grey=mix(vec3(luma),base,.63)*vec3(.79,.87,.96)+vec3(.005,.021,.036)*(1.-luma);
 grey=mix(grey,vec3(.33,.413,.48),.17*pow(1.-coord.y,3.));
 vec3 c=mix(base,grey,strength);
 vec3 air=mix(vec3(.18,.23,.33),vec3(.76,.815,.84),daylight);
 float fog=(.11*storm.x+.13*storm.y+.42*storm.z)*haze;
 c=mix(c,air,fog*(1.-.52*coord.y));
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
 float far_plane=pow(1.-coord.y,3.);
 vec3 shadows=vec3(.039,.075,.097)*(1.-smoothstep(.06,.48,luma));
 vec3 amber=vec3(1.13,1.035,.89);
 vec3 toned=mix(c+shadows,c*amber,smoothstep(.04,.57,luma));
 toned=mix(toned,vec3(.77,.78,.70),far_plane*.085*daylight);
 if(strength>.9){
  vec2 dx=vec2(2.6/grid.x,0.);
  vec2 dy=vec2(0.,2.6/grid.y);
  vec3 halo=.25*(texture(scene_color,coord+dx).rgb+texture(scene_color,coord-dx).rgb+texture(scene_color,coord+dy).rgb+texture(scene_color,coord-dy).rgb);
  toned+=max(halo-vec3(.56),vec3(0.))*.28;
 }
 float dim=1.-smoothstep(.04,.44,luma);
 toned=mix(toned,toned*vec3(.99,.98,.965)+dim*vec3(.009,.024,.027),forest);
 toned=mix(toned,vec3(dot(toned,vec3(.25,.65,.1))),.11*forest);
 vec2 corner=coord-.5;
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
 if(pixel_cell>0.){
  vec2 step_uv=1./lattice;
  vec3 east=texture(scene_color,coord+vec2(step_uv.x,0.)).rgb;
  vec3 south=texture(scene_color,coord+vec2(0.,step_uv.y)).rgb;
  float edge=smoothstep(.15,.43,max(length(east-base),length(south-base)));
  final_rgb*=1.-edge*.24;
  vec3 levels=vec3(22.,25.,20.)/sqrt(pixel_cell);
  final_rgb=floor(final_rgb*levels+.5)/levels;
 }
 COLOR=vec4(final_rgb,1.);
}
