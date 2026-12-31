shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D field:filter_linear,repeat_disable;
uniform sampler2D relief:filter_linear,repeat_disable;
uniform sampler2D shelter:filter_nearest,repeat_disable;
uniform vec2 anchor;
uniform float clock;
uniform float blizzard;
uniform float rain;
uniform float growth;
uniform bool indoors;
uniform bool leaf;
varying vec4 tint;
varying float kind;
float seed(float x){return fract(sin(x*12.981)*4375.32);}
void vertex(){
 float i=float(INSTANCE_ID)+1.;
 float a=seed(i), b=seed(i+524.), s=seed(i+274.);
 bool drop=!leaf && s<rain;
 kind=leaf?2.:(drop?1.:0.);
 float time=clock*(drop?1.14:(leaf?.16:.22+.12*blizzard));
 float t=fract(time*(.82+.31*b)+a);
 float radius=leaf?14.:12.;
 vec2 center=(anchor-vec2(443.,456.))*100.;
 vec2 flow=vec2(1.2+blizzard*4.,.33)*time;
 if(!drop)flow+=vec2(sin(i+time*5.),cos(time*3.+i))*(leaf?.71:.21);
 vec2 m=mod(vec2(seed(i+9.),b)*2.*radius+flow-center+radius,2.*radius)+center-radius;
 vec2 p=vec2(443.,456.)+m*.01;
 vec4 v=textureLod(field,(p+.5)/vec2(1536.,1024.),0.);
 float floor_y=max(0.,dot(v.rg,vec2(85.,.33203125))-16.);
 if(m.x>31. && m.x<350. && m.y> -49. && m.y<73.)floor_y+=textureLod(relief,(m*4.+vec2(64.5,208.5))/vec2(1536.,512.),0.).r;
 vec3 roof=textureLod(shelter,(m*4.+vec2(200.,256.))/vec2(1800.,512.),0.).rgb*32.;
 float fall=(1.-t)*(leaf?min(7.,roof.b):10.);
 float top=roof.r;
 if(!leaf && seed(i+78.)<.75*(roof.b>0.?growth:1.))top=max(top,roof.g);
 vec3 at=vec3(p.x,floor_y+fall*.01,p.y);
 vec3 eye=(VIEW_MATRIX*vec4(at,1.)).xyz;
 float alpha=smoothstep(.004,.024,-eye.z)*(1.-smoothstep(radius*.7,radius,length(m-center)));
 alpha*=smoothstep(top,top+.13,fall)*smoothstep(0.,.08,t);
 if((leaf && roof.b<.5) || (indoors && roof.r>1.5))alpha=0.;
 vec2 corner=VERTEX.xy;
 float r=leaf?clock*2.7+i:(drop?-.08:-blizzard*.24);
 corner*=drop?vec2(.014,.32):(leaf?vec2(.105,.058):vec2(.035+.036*a));
 corner=mat2(vec2(cos(r),sin(r)),vec2(-sin(r),cos(r)))*corner;
 eye.xy+=corner*.01;
 POSITION=PROJECTION_MATRIX*vec4(eye,1.);
 tint=leaf?vec4(mix(vec3(.46,.101,.022),vec3(.97,.63,.115),s),alpha):vec4(.82,.89,.98,alpha*(drop?.43:.88));
}
void fragment(){
 vec2 d=abs(UV*2.-1.);
 float shape=kind>1.5?d.y+.76*d.x:(kind>.5?max(d.x,d.y):length(d));
 ALBEDO=tint.rgb;
 ALPHA=tint.a*(1.-smoothstep(.44,1.,shape));
}
