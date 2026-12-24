shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D lut: filter_linear_mipmap,repeat_enable;
uniform float wind=1.;
void vertex(){
 vec3 anchor=MODEL_MATRIX[3].xyz;
 vec3 side=INV_VIEW_MATRIX[0].xyz;
 vec3 v=side*VERTEX.x+vec3(0.,VERTEX.y,0.);
 v.x+=wind*VERTEX.y*(.31+.087*sin(TIME*1.1+anchor.x-VERTEX.y*2.7));
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(anchor+v,1.);
}
void fragment(){
 float t=1.-UV.y;
 vec4 fuzz=texture(lut,vec2(UV.x*.086,UV.y*.14+TIME*.031)+MODEL_MATRIX[3].xz*.031);
 float band=abs(UV.x-.5+(fuzz.r-.5)*t*.37);
 float width=.054+.35*t;
 float mask=(1.-smoothstep(.0,width,band))*smoothstep(0.,.065,t)*(1.-t);
 ALBEDO=vec3(.69,.66,.59);
 ALPHA=mask*clamp((fuzz.g+fuzz.r)*.7-.29,.0,.57);
}
