shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D skin_map:source_color,hint_default_white,filter_nearest_mipmap,repeat_enable;
uniform vec4 dye:source_color=vec4(1.);
uniform vec2 uv_scale=vec2(1.);
uniform float cell;
uniform float wetness;
uniform float cut;
uniform bool vertex_tint;
void vertex(){
 // Quantize in the mesh's own frame. Translation and orbit remain continuous.
 vec3 unit=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 vec3 step_local=vec3(cell*.000075)/max(unit,vec3(.000001));
 VERTEX=round(VERTEX/step_local)*step_local;
}
void fragment(){
 vec2 texels=vec2(192.)/cell;
 vec2 p=UV*uv_scale;
 vec2 at=(floor(p*texels)+.5)/texels;
 vec4 paint=textureGrad(skin_map,at,dFdx(p),dFdy(p))*dye;
 if(vertex_tint)paint*=COLOR;
 if(paint.a<cut)discard;
 if(!FRONT_FACING)NORMAL=-NORMAL;
 NORMAL=normalize(round(NORMAL*6.));
 ALBEDO=floor(paint.rgb*24.+.5)/24.*(1.-.24*wetness);
}
void light(){
 float diffuse=max(0.,dot(NORMAL,LIGHT));
 float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.)*max(0.,-dot(VIEW,LIGHT));
 if(LIGHT_IS_DIRECTIONAL)DIFFUSE_LIGHT+=vec3(1.,.83,.56)*floor(rim*5.+.5)*.11*ATTENUATION*LIGHT_COLOR/PI;
 DIFFUSE_LIGHT+=floor(diffuse*5.+.5)*.2*ATTENUATION*LIGHT_COLOR/PI;
}
