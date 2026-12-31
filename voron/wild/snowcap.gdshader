shader_type spatial;
render_mode depth_draw_never, specular_disabled;
uniform float coat;
varying vec3 surface;
varying float up;
void vertex(){
 surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 up=(MODEL_NORMAL_MATRIX*NORMAL).y;
 VERTEX+=NORMAL*.014*coat;
}
void fragment(){
 vec2 q=(surface.xz-vec2(443.,456.))*100.;
 float mottling=.5+.24*sin(q.x*4.+q.y*2.)+.24*cos(q.y*5.7-q.x);
 if(up<.28 || coat<.025+.51*mottling+.27*(1.-up))discard;
 ALBEDO=mix(vec3(.64,.74,.83),vec3(.92,.95,.98),mottling);
}
