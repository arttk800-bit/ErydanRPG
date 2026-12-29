shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform sampler2D grain : filter_linear,repeat_enable;
void vertex(){
 vec3 anchor=MODEL_MATRIX[3].xyz;
 vec3 right=normalize(vec3(INV_VIEW_MATRIX[0].x,0.,INV_VIEW_MATRIX[0].z));
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(anchor+right*VERTEX.x+vec3(0.,VERTEX.y,0.),1.);
}
void fragment(){
 vec2 uv=UV;
 float h=1.-uv.y;
 float x=(uv.x-.5)*2.;
 float n=texture(grain,(uv*vec2(8.,4.)+vec2(TIME*.6,TIME*6.))/256.).r;
 float r=abs(x+.16*h*sin(TIME*6.+7.*h)+.28*(n-.5));
 float flame=1.-smoothstep(.26,.46,r+h*.57-n*.33);
 float sparks=step(.85,texture(grain,(floor(uv*vec2(24.,36.)+vec2(sin(TIME*4.),TIME*20.))+.5)/256.).r);
 float halo=max(0.,1.-length(vec2(x,h-.16)));
 ALBEDO=mix(vec3(1.,.23,.029),vec3(1.,.92,.47),flame*(1.-h));
 ALPHA=min(1.,smoothstep(.0,.13,h)*(flame*(1.-smoothstep(.45,.92,h))+.21*halo*halo+sparks*.74*h*(1.-h)));
}
