shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D wear : filter_linear,repeat_disable;
uniform sampler2D lut : filter_linear_mipmap,repeat_enable;
uniform float wind = 1.;
uniform int hour=0;
varying vec3 world;
varying vec3 slope;
void vertex(){
 world=VERTEX;
 slope=NORMAL;
}
void fragment(){
 vec2 uv=world.xz;
 vec4 broad=texture(lut,uv/345.);
 vec4 patch=texture(lut,uv/53.);
 vec2 tilt=vec2(dot(world,vec3(.72,.68,.34)),dot(world,vec3(-.44,.78,.62)));
 vec4 grain=texture(lut,(tilt+patch.r*.73)/11.6);
 vec4 cracks=texture(lut,(vec2(dot(world,vec3(.94,-.42,-.75)),dot(world,vec3(.51,1.52,.23)))+grain.r*.43)/27.);
 float n=patch.r*.41+patch.g*.25+patch.b*.2+patch.a*.14;
 float rough=grain.r*.36+grain.b*.28+grain.a*.36;
 float h=world.y;
 float s=1.-normalize(slope).y;
 float dry=smoothstep(.22,.81,broad.r*.66+broad.g*.29+n*.27-.06);
 vec3 grass=mix(vec3(.15,.256,.143),vec3(.57,.462,.232),dry);
 grass=mix(grass,vec3(.21,.318,.138),smoothstep(.48,.82,broad.b*.38+patch.r*.62)*.69);
 grass*=.61+.56*n+.26*rough;
 vec3 rock=mix(vec3(.175,.18,.196),vec3(.533,.492,.417),smoothstep(.12,.86,n*.57+rough*.43));
 float strata=cracks.g*.65+cracks.b*.35;
 rock*=.32+.34*rough+.78*strata+.16*grain.g;
 float crag=smoothstep(.12,.46,s+(n-.52)*.62+smoothstep(15.,53.,h)*.3);
 vec3 dirt=mix(vec3(.42,.34,.23),vec3(.63,.565,.412),n);
 vec3 col=mix(grass,dirt,1.-smoothstep(.02,.74,h+crag*.88+.38*(rough-.5)));
 col=mix(col,rock,crag);
 float cold=h+broad.b*12.+n*9.+rough*3.-s*21.;
 float snow=smoothstep(42.,48.,cold);
 col=mix(col,vec3(.635,.698,.775)*(.74+.37*rough),snow);
 col*=.99+.21*(grain.a-.5);
 float clouds=texture(lut,uv/620.+vec2(TIME*.0015,TIME*.0005)*wind).r;
 col*=1.-.26*smoothstep(.53,.87,clouds);
 col*=mix(vec3(1.),vec3(.33,.51,.46),COLOR.r);
 col*=.88+.20*smoothstep(.15,.83,rough);
 float track=texture(wear,uv/512.+.5).r;
 float edge=smoothstep(.035,.74,track*(.84+.35*rough)+.11*(grain.b-.5));
 col=mix(col,mix(vec3(.32,.204,.106),vec3(.74,.57,.34),rough)*(.87+.16*grain.g),edge*.95);
 col=mix(col,vec3(.39,.263,.165)*(.58+rough*.68),smoothstep(.05,.95,COLOR.g)*.91);
 ALBEDO=col;
 ROUGHNESS=1.;
}
