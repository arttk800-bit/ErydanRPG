shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D hide_map:source_color,repeat_enable,filter_nearest_mipmap;
uniform vec4 dye:source_color;
uniform float lift;
uniform bool riding;
void vertex(){
 float h=COLOR.r;
 float wave=sin(TIME*(2.5+lift*7.)-h*5.+COLOR.g*2.);
 float free_edge=smoothstep(.22,1.,h);
 VERTEX.z-=free_edge*(.04+lift+(.026+lift*.08)*wave);
 VERTEX.x+=free_edge*wave*(.022+lift*.052);
 VERTEX.y+=free_edge*(lift*.34+(riding?.21:0.)+.021*wave);
}
void fragment(){
 vec2 at=(floor(UV*196.)+.5)/196.;
 float leather=textureGrad(hide_map,at,dFdx(UV),dFdy(UV)).r;
 float hem=smoothstep(.87,.98,COLOR.r);
 float ruff=1.-smoothstep(.115,.145,COLOR.r+.035*sin(73.*COLOR.g)+.022*sin(153.*COLOR.g));
 vec3 base=dye.rgb*(.18+leather*1.35)*(1.-.53*hem);
 ALBEDO=mix(base,vec3(.69,.58,.41)*(.56+leather*1.8),ruff);
 if(!FRONT_FACING)NORMAL=-NORMAL;
 ROUGHNESS=1.;
}
