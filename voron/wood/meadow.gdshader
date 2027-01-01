// Adapted from Ethan Truong's Godot-Grass (MIT), see Credits.txt.
// World units here are 100 metres. UV2 is the blade's root within a tuft.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform vec3 actor;
uniform vec2 observer;
uniform float wind;
uniform float autumn;
uniform float clock;
uniform bool north=false;
uniform float pixel_cell;
uniform float coat;
uniform float growth=1.;
uniform float grass_limit=.25;
varying float tint;
mat3 rotate_x(float angle) {
  float s = sin(angle), c = cos(angle);
  return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c));
}

mat3 rotate_y(float angle) {
  float s = sin(angle), c = cos(angle);
  return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c));
}

float ease_in_quartic(float x) {
	float a = x*x;
	return a*a;
}

float ease_out_quartic(float x) {
	float a = 1.0 - x;
	float b = a*a;
	return 1.0 - b*b;
}


void vertex(){
 float height_factor=1.-UV.y;
 vec3 root=vec3(UV2.x,0.,UV2.y);
 vec3 at=(MODEL_MATRIX*vec4(root,1.)).xyz;
 vec2 metres=(at.xz-vec2(443.,456.))*100.;
 float clump0=textureLod(grain,metres*.0025,0.).r;
 float clump1=textureLod(grain,metres*.011,0.).r;
 float hash0=COLOR.r;
 float hash1=COLOR.g;
 float height_offset=mix(.63,1.31,mix(hash0,clump0,.68));
 vec3 camera_offset=CAMERA_POSITION_WORLD-at;
 float camera_distance=length(camera_offset)*100.;
 VERTEX.x*=mix(.85,1.15,hash1)*(1.+min(ease_in_quartic(.045*camera_distance),1.6));
 VERTEX.y*=height_offset;
 vec3 vertex_model=VERTEX;
 float player_distance=length(actor.xz-at.xz)*100.;
 float crushed_factor=min(player_distance*player_distance*1.65,1.);
 float turn_angle_base=(hash0+.28*clump0)*TAU;
 float wind_speed=clamp(.24+wind,.18,1.45);
 vec2 flow=metres*.004+vec2(.032,.014)*clock;
 float gust=textureLod(grain,flow,0.).r;
 float wind_direction=turn_angle_base+(gust-.5)*2.;
 float wind_strength=mix(.25,1.,gust)*crushed_factor;
	wind_strength *= wind_strength;
	wind_strength *= mix(0.6, 0.7, hash1) * wind_speed;
	mat3 grass_rotate = rotate_y(mix(turn_angle_base, wind_direction, wind_strength));

	float bend_angle_base = mix(0.085, 0.215, hash1 + height_offset*0.1)*PI*height_factor;

 float wind_strength_turbulence=mix(.25,1.,textureLod(grain,flow+height_factor*height_factor*.001,0.).x);
	wind_strength_turbulence *= wind_strength_turbulence;
	wind_strength_turbulence *= mix(0.16, 0.25*hash0, clump1)*PI * min(wind_speed, 1.0);
	mat3 grass_bend = rotate_x(mix(0.45*PI, bend_angle_base + wind_strength_turbulence, crushed_factor));

	// Apply rotations to the vertex and normal
	mat3 grass_rotation_matrix = grass_rotate * grass_bend;
	VERTEX = grass_rotation_matrix * VERTEX;
	NORMAL = grass_rotation_matrix * NORMAL;


 // Widen edge-on blades along their own rotated axis.
 vec3 normal_world=normalize(mat3(MODEL_MATRIX)*NORMAL);
 float dot_nv=dot(normal_world,normalize(camera_offset+vec3(.000001)));
 float thicken_factor=ease_in_quartic(1.-abs(dot_nv))*abs(vertex_model.x);
 VERTEX+=grass_rotate[0]*(thicken_factor*sign(vertex_model.x));
 float fade=1.-smoothstep(.72*grass_limit,grass_limit,distance(at.xz,observer));
 if(north){
  VERTEX.xz+=grass_rotate[0].xz*vertex_model.x*.52;
  // Project wind into each tuft's rotated local axes. All tips follow one front.
  float wave=sin(dot(metres,vec2(.73,.41))-clock*2.35);
  vec2 push=vec2(.91,.42)*(.14+.24*wave+.19*gust)*wind_speed;
  VERTEX.xz+=vec2(dot(normalize(MODEL_MATRIX[0].xz),push),dot(normalize(MODEL_MATRIX[2].xz),push))*height_factor*height_factor*.31*crushed_factor;

 }
 float rise=smoothstep(hash0*.21,.78+hash0*.22,growth);
 VERTEX.xz+=grass_rotate[0].xz*VERTEX.y*(1.-rise)*.8;
 VERTEX.y*=rise;
 fade*=smoothstep(.0,.21,rise);
 VERTEX=VERTEX*fade*(1.-smoothstep(.05,.46,coat-hash0*.14))+root;
 tint=north?(.72+.48*clump0+.09*hash1):.68+.28*clump1+.22*COLOR.b;
}
void fragment(){
 vec3 base_color=mix(vec3(.29,.407,.175),vec3(.43,.34,.15),autumn*smoothstep(.72,1.12,tint));
 vec3 tip_color=mix(vec3(.55,.65,.29),vec3(.69,.54,.24),autumn*smoothstep(.66,1.14,tint));
 if(north){
  float straw=clamp(smoothstep(.86,1.15,tint)*.82+autumn*.66,0.,1.);
  base_color=mix(vec3(.12,.26,.085),vec3(.39,.285,.085),straw);
  tip_color=mix(vec3(.48,.63,.24),vec3(.81,.59,.27),straw);
 }
 float fog_factor=exp(-length(VERTEX)*1.7);
 if(!FRONT_FACING) NORMAL=-NORMAL;
 mat3 normal_offset=rotate_y(mix(-.12,.12,UV.x)*PI);
 NORMAL=normalize(mix(VIEW_MATRIX[1].xyz,normal_offset*NORMAL,.63*fog_factor));
 float height_factor=1.-UV.y;
 if(north){
  float bands=max(3.,floor(8./max(1.,pixel_cell)));
  height_factor=floor(height_factor*bands+.5)/bands;
 }
 ALBEDO=mix(base_color,tip_color,north?smoothstep(.27,.96,height_factor):ease_in_quartic(height_factor));
 ALBEDO*=mix(.45,1.,height_factor*(.6+.4*height_factor));
 ALBEDO=tint*mix(mix(base_color,tip_color,.5)*.55,ALBEDO,fog_factor);
 if(pixel_cell>0.)ALBEDO=floor(ALBEDO*17.+.5)/17.;
 ROUGHNESS=mix(1.,.58,ease_out_quartic(height_factor));
}
void light(){
 vec3 subsurface_scattering_color=vec3(.64,.81,.35);
	float diffuse_factor = pow(4.0, dot(NORMAL, LIGHT)) / 4.0; // Diffuse never drops to 0 to simulate ambient bounces
	float sss_factor = max(-dot(VIEW, LIGHT), 0.0) * 0.5;
	DIFFUSE_LIGHT += (diffuse_factor + sss_factor*subsurface_scattering_color) * ATTENUATION * LIGHT_COLOR / PI;

}
