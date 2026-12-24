shader_type sky;
uniform sampler2D lut : filter_linear_mipmap,repeat_enable;
uniform float wind=1.;
uniform vec3 sun_dir=vec3(.62,.67,.41);
uniform float day=1.;
uniform float dusk=0.;
void sky(){
 vec3 d=EYEDIR;
 float h=max(.001,d.y);
 vec2 cloud_uv=d.xz/(h+.08)*.032+TIME*wind*vec2(.00033,.00016);
 vec4 a=texture(lut,cloud_uv);
 float cover=smoothstep(.414,.69,a.r*.62+a.g*.29+a.b*.09);
 float sd=max(0.,dot(d,sun_dir));
 float md=max(0.,dot(d,-sun_dir));
 vec3 base=mix(vec3(.773,.786,.72),vec3(.14,.308,.494),pow(min(1.,h*1.72),.58));
 vec3 deep=mix(vec3(.088,.125,.186),vec3(.012,.026,.067),smoothstep(.0,.63,h));
 vec3 col=mix(deep,base,day);
 col=mix(col,vec3(.957,.383,.172),dusk*exp(-h*4.)*(.25+.75*sd));
 col+=vec3(.95,.55,.24)*pow(sd,15.)*.5;
 col+=vec3(.20,.27,.39)*pow(md,52.);
 vec2 stars=d.xz/(h+.36)*348.;
 float speck=fract(sin(dot(floor(stars),vec2(23.61,53.42)))*754.212);
 col+=vec3(.82,.895,1.)*step(.996,speck)*(1.-smoothstep(.0,.296,length(fract(stars)-.5)))*(1.-day)*smoothstep(.01,.35,h);
 col+=vec3(.96,.944,.818)*smoothstep(.99965,.99979,sd);
 col+=vec3(.737,.802,.858)*smoothstep(.99969,.99982,md);
 vec3 vapor=mix(vec3(.089,.12,.17),vec3(.947,.917,.868),day)+dusk*vec3(.42,.107,.041);
 COLOR=mix(col,vapor*(.89+.15*a.g),cover*.85*smoothstep(.02,.16,h));
}
