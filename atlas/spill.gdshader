shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float fire=0.;
void fragment(){
 vec2 a=UV-vec2(.5,.45);
 float spread=.115+UV.y*.22;
 float beam=(1.-smoothstep(spread-.044,spread+.035,abs(a.x)))*(1.-smoothstep(.242,.418,abs(a.y)));
 float crossbar=smoothstep(.008,.045,abs(a.x))*smoothstep(.016,.054,abs(a.y));
 float haze=max(0.,1.-length(a*vec2(2.,2.23)));
 ALBEDO=vec3(1.,.452,.129);
 ALPHA=fire*(.22*haze+.31*beam*crossbar)*(.94+.05*sin(TIME*4.7));
}
