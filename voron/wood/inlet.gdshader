shader_type spatial;
render_mode cull_disabled;
uniform sampler2D inlet : filter_linear,repeat_disable;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform vec3 sun_dir;
uniform vec2 actor;
uniform float gust;
uniform float wake;
uniform float clock;
uniform float frost;
varying vec2 q;
void vertex(){
 q=VERTEX.xz*100.+vec2(0.,-32.);
 float d=textureLod(inlet,(q+vec2(144.5,136.5))/vec2(289.,209.),0.).g;
 VERTEX.y+=.00036*sin(q.x*.93+q.y*1.35-clock*1.85)*smoothstep(0.,1.4,d);
}
void fragment(){
 float d=texture(inlet,(q+vec2(144.5,136.5))/vec2(289.,209.)).g;
 if(d<-.025)discard;
 vec2 p=floor(q*24.)/24.;
 float stream=smoothstep(-49.,-23.,p.x)*(1.-smoothstep(15.,29.,p.x));
 float t=clock*(.43+.36*gust);
 vec2 flow=p+vec2(t*(.4+stream),-.26*t);
 float a=texture(grain,flow*vec2(.021,.069)).r;
 float b=texture(grain,(p.yx-vec2(t,.1*t))*vec2(.013,.035)).r;
 float r=distance(actor,p);
 float waves=wake*exp(-1.18*r)*sin(14.*r-8.*clock);
 vec3 n=normalize(vec3(.20*(a-.5)+.07*waves,1.,.26*(b-.5)+.13*waves));
 NORMAL=mat3(VIEW_MATRIX)*n;
 vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
 float rim=pow(1.-clamp(dot(n,eye),0.,1.),3.);
 float glint=pow(max(0.,dot(reflect(-sun_dir,n),eye)),138.)*smoothstep(.0,.13,sun_dir.y);
 vec3 body=mix(vec3(.24,.47,.39),vec3(.024,.135,.185),smoothstep(.0,1.65,d+.18*a));
 float foam=(1.-smoothstep(.0,.23,d))*smoothstep(.32,.68,a+.16*b);
 ALBEDO=mix(mix(body,vec3(.49,.70,.79),rim),vec3(.78,.89,.82),foam);
 ALBEDO+=vec3(.12,.18,.18)*max(0.,waves);
 ALBEDO=mix(ALBEDO,vec3(.56,.71,.76),frost*foam);
 EMISSION=vec3(1.,.83,.56)*glint*.78;
 ROUGHNESS=.26;
}
