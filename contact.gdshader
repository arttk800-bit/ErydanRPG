shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D field : filter_nearest, repeat_disable;
uniform vec3 sun;
uniform float daylight;
uniform float scale_factor=1.;
uniform float snow;
float level(ivec2 cell) {
 return dot(texelFetch(field,cell,0).rg,vec2(85.,.33203125))-16.;
}
void vertex(){
 vec2 d=-sun.xz;
 vec2 across=normalize(vec2(-d.y,d.x));
 vec2 q=MODEL_MATRIX[3].xz+scale_factor*(across*(UV.x-.5)*.51+d*(UV.y-.12)/max(.45,sun.y));
 ivec2 ij=ivec2(floor(q));
 vec2 t=fract(q);
 float h=mix(mix(level(ij),level(ij+ivec2(1,0)),t.x),mix(level(ij+ivec2(0,1)),level(ij+ivec2(1,1)),t.x),t.y);
 VERTEX=vec3(q.x,max(0.,h)+.026+.035*snow,q.y)-MODEL_MATRIX[3].xyz;
}
void fragment(){
 vec2 coord=UV*2.-1.;
 float ellipse=length(coord);
 ALBEDO=vec3(.014,.019,.027);
 ALPHA=(.20+.32*daylight)*(1.-smoothstep(.38,1.,ellipse));
}
