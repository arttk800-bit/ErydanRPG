shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D grain : filter_linear,repeat_enable;
uniform vec3 air_color;
uniform float wind_time;
uniform float sunlit;
uniform float damp;
varying float seed;
varying float weight;
void vertex(){
 vec3 anchor=MODEL_MATRIX[3].xyz;
 seed=fract(dot(anchor.xz,vec2(41.8,72.7)));
 float dist=length(anchor-CAMERA_POSITION_WORLD);
 weight=smoothstep(.12,.225,dist)*(1.-smoothstep(.38,.57,dist));
 vec3 right=normalize(vec3(INV_VIEW_MATRIX[0].x,0.,INV_VIEW_MATRIX[0].z));
 vec3 world=anchor+right*VERTEX.x+vec3(0.,VERTEX.y,0.);
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
}
void fragment(){
 vec2 uv=UV;
 float x=uv.x-.5;
 float mist=texture(grain,vec2(uv.x*6.-wind_time*.48,uv.y*3.+seed*71.)/256.).r;
 float pool=max(0.,1.-abs(x)*2.)*max(0.,1.-abs(uv.y-.81)*5.2)*(.028+.20*mist)*(1.+damp);
 float ray=x+(uv.y-.48)*.35+.07*(seed-.5);
 float shafts=(1.-smoothstep(.013,.094,abs(ray)))+.43*(1.-smoothstep(.006,.026,abs(ray+.117)));
 shafts*=sunlit*.16*sin(3.14159*uv.y)*(.24+mist);
 ALBEDO=mix(air_color,vec3(1.,.844,.568),shafts/max(.0001,pool+shafts));
 ALPHA=weight*(pool+shafts);
}
