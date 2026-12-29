extends Node3D
var st=SurfaceTool.new()
var joints=[]
var body
var far
var tool
var beast=false
var gait=0.
var tone
var skin
var hair
var cloth
func begin():
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
func face(a,b,c,t):
 var n=(c-a).cross(b-a).normalized()
 st.set_color(Color(t))
 st.set_normal(n)
 for p in [a,b,c]:st.add_vertex(p)
func lathe(rows,t,n=10):
 var prev=[]
 for r in rows:
  var ring=[]
  for j in n:
   var a=j*TAU/n
   ring.append(Vector3(r[1]*cos(a),r[0],r[2]*sin(a)+r[3]))
  if not prev.is_empty():
   for j in n:
    var k=(j+1)%n
    face(prev[j],prev[k],ring[k],t)
    face(prev[j],ring[k],ring[j],t)
  prev=ring
func oval(x,y,z,w,h,d,c,n=8):
 var last=[]
 for j in 6:
  var a=PI*j/5.
  var ring=[]
  for k in n:
   var b=k*TAU/n
   ring.append(Vector3(x+w*sin(a)*cos(b),y-h*cos(a),z+d*sin(a)*sin(b)))
  if j>0:
   for k in n:
    if j<5:face(last[k-1],ring[k],ring[k-1],c)
    if j>1:face(last[k-1],last[k],ring[k],c)
  last=ring
func end(parent):
 var m=StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=true
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.roughness=.92
 st.set_material(m)
 var part=MeshInstance3D.new()
 part.mesh=st.commit()
 parent.add_child(part)
 return part
func human(id):
 var female=id%2==1
 skin=["c88b65","dda581","aa7453","d1a37c","a77150","dc9e77"][id]
 hair=["4a3022","773b20","726455","39291f","282223","987144"][id]
 cloth=["286588","9d4125","516240","72474d","826038","40706b"][id]
 var hem=.71 if not female else .55
 begin()
 lathe([[hem,.244,.18,0],[.85,.204,.156,0],[1.04,.158,.127,0],[1.27,.214,.16,-.02],[1.4,.225,.124,0],[1.48,.082,.08,0]],cloth)
 lathe([[.99,.18,.15,0],[1.065,.177,.147,0]],"38281f")
 oval(0,1.027,-.152,.046,.039,.014,"d5a74a")
 oval(.17,.95,-.09,.075,.103,.059,"724123")
 lathe([[1.37,.265,.174,0],[1.45,.235,.14,0],[1.5,.1,.104,0]],"524638")
 oval(0,1.413,-.175,.035,.038,.012,"b8924c")
 lathe([[1.43,.075,.072,0],[1.53,.07,.07,0],[1.54,.063,.078,-.044],[1.63,.118,.119,-.012],[1.715,.112,.12,0],[1.79,.038,.044,0]],skin)
 oval(0,1.625,-.132,.023,.032,.029,skin)
 oval(0,1.732,.012,.14,.103,.149,hair,12)
 oval(0,1.638,.079,.119,.133,.085,hair)
 if female:
  for j in 6:oval(.014*sin(j*2.),1.61-j*.06,.155,.066-j*.005,.082,.06,hair)
 else:
  oval(0,1.56,-.075,.084,.061,.061,hair)
 for side in [-1,1]:
  oval(side*.05,1.664,-.12,.021,.01,.012,"30271e")
  oval(side*.11,1.618,0,.022,.035,.02,skin)
 body=end(self)
 for side in [-1,1]:
  begin()
  lathe([[-.76,.063,.071,0],[-.47,.077,.089,-.025],[-.34,.08,.08,-.028],[0,.109,.115,0]],"59483b")
  lathe([[-.806,.077,.091,0],[-.51,.086,.093,0],[-.48,.093,.11,0]],"39261c")
  oval(0,-.806,-.046,.084,.073,.15,"30251e")
  var leg=end(self)
  leg.position=Vector3(.108*side,.87,0)
  joints.append(leg)
 for side in [-1,1]:
  begin()
  lathe([[-.335,.07,.076,0],[-.12,.09,.094,0],[.015,.082,.078,0],[.063,.01,.015,0]],cloth)
  lathe([[-.54,.05,.058,-.1],[-.33,.072,.077,0]],"593b27")
  oval(0,-.574,-.111,.052,.09,.06,skin)
  var arm=end(self)
  arm.position=Vector3(.228*side,1.365,0)
  joints.append(arm)
 begin()
 lathe([[-.85,.024,.024,-.12],[-.015,.026,.026,-.12]],"764924",6)
 oval(0,-.8,-.165,.054,.096,.164,"93969a")
 tool=end(joints[3])
 tool.position=Vector3(0,-.53,-.01)
 tool.rotation.x=1.35
 tool.hide()
 begin()
 lathe([[0,.13,.11,0],[1.04,.17,.12,0],[1.45,.26,.15,0],[1.53,.063,.07,0]],cloth,5)
 oval(0,1.64,0,.14,.18,.15,hair,5)
 far=end(self)
func horse(id):
 beast=true
 tone="75412a" if id==0 else "a99b85"
 begin()
 oval(0,1.26,.04,.39,.39,.905,tone,14)
 oval(0,1.28,-.48,.367,.431,.44,tone)
 oval(0,1.33,.61,.388,.396,.439,tone)
 for side in [-1,1]:
  oval(side*.351,1.38,.023,.035,.211,.37,"8f3721")
  oval(side*.365,1.31,.04,.026,.29,.035,"3b241b")
  oval(side*.368,1.048,.04,.045,.045,.063,"bf9346")
 oval(0,1.59,.04,.383,.119,.431,"472c1f")
 oval(0,1.654,.348,.318,.138,.093,"583824")
 body=end(self)
 neck=Node3D.new()
 body.add_child(neck)
 neck.position=Vector3(0,1.38,-.55)
 begin()
 lathe([[1.2,.23,.26,-.53],[1.53,.272,.32,-.69],[1.82,.198,.238,-.866],[2.06,.166,.19,-1.02]],tone)
 lathe([[1.54,.099,.149,-1.39],[1.64,.121,.155,-1.36],[1.92,.166,.203,-1.17],[2.102,.122,.145,-1.065],[2.13,.052,.055,-1.05]],tone)
 oval(0,1.573,-1.397,.127,.106,.161,"40302b")
 for j in 9:
  oval(.04,1.55+j*.065,-.39-j*.061,.122,.146,.094,"281f1b")

 for side in [-1,1]:
  oval(side*.108,2.139,-1.024,.046,.133,.055,tone)
  oval(side*.151,1.935,-1.217,.028,.029,.035,"170f0b")
  oval(side*.12,1.69,-1.34,.019,.027,.154,"452920")
  oval(side*.148,1.71,-1.31,.026,.026,.025,"c39d64")
  begin_rein(side)
 end(neck).position=-neck.position
 begin()
 for j in 10:oval(0,-j*.107,.119*sin(j*.36),.081+.005*j,.15,.082,"30221e")
 tail=end(body)
 tail.position=Vector3(0,1.51,.94)
 for j in 4:
  begin()
  var d=.075 if j>1 else -.046
  lathe([[-.59,.074,.072,0],[-.41,.093,.092,d],[-.19,.137,.157,d],[.06,.155,.204,0]],tone)
  oval(0,-.565,0,.079,.084,.085,tone)
  var leg=end(self)
  leg.position=Vector3(.208*(1 if j%2 else -1),1.21,.64 if j>1 else -.49)
  joints.append(leg)
  begin()
  lathe([[-.52,.07,.07,0],[-.39,.051,.056,.028],[-.21,.053,.052,.016],[0,.068,.071,0]],tone)
  lathe([[-.565,.068,.077,0],[-.47,.069,.069,0],[-.41,.058,.058,.018]],"ccb7a1" if j in [1,2] else "513023")
  var shin=end(leg)
  shin.position.y=-.57
  begin()
  lathe([[-.083,.095,.123,-.034],[.018,.077,.085,0]],"282021")
  end(shin).position.y=-.56
func begin_rein(side):
 var prev=[]
 for j in 7:
  var t=j/6.
  var center=Vector3(side*(.153+.096*sin(PI*t)),1.71+.27*t-.104*sin(PI*t),-1.31+.93*t)
  var ring=[]
  for k in 5:
   ring.append(center+Vector3(cos(k*TAU/5.),sin(k*TAU/5.),0)*.013)
  if j>0:
   for k in 5:
    var q=(k+1)%5
    face(prev[k],ring[k],ring[q],"382016")
    face(prev[k],ring[q],prev[q],"382016")
  prev=ring
var neck
var tail
var speed=0.
var effort=0.
var elapsed=0.
func stride(dt,distance):
 elapsed+=dt
 speed=lerpf(speed,clampf(distance/maxf(dt,.001),0.,11.),1.-exp(-dt*13.))
 effort=smoothstep(.04,2.4,speed)
 var gallop=smoothstep(3.,8.,speed)
 gait=fmod(gait+TAU*distance/lerpf(2.35,5.25,gallop),TAU)
 var bounce=lerpf(-cos(2.*gait)*.023,-cos(gait)*.067,gallop)
 body.position.y=lerpf(.008*sin(elapsed*2.),.022+bounce,effort)
 body.rotation.x=.058*sin(gait)*gallop
 neck.rotation.x=lerpf(.026*sin(elapsed*1.6),.085*sin(gait-.85)-.12*gallop,effort)
 tail.rotation.z=.14*sin(elapsed*2.7)+.09*sin(gait)*effort
 tail.rotation.x=-.11-.52*gallop+.091*cos(gait)*effort
 for j in 4:
  var leg=joints[j]
  var shin=leg.get_child(0)
  var phase=fposmod(gait/TAU+lerpf([0.,.5,.75,.25][j],[0.,.141,.51,.64][j],gallop),1.)
  var contact=lerpf(.51,.265,gallop)
  var recovery=clampf((phase-contact)/(1.-contact),0.,1.)
  var reach=effort*lerpf(.47,.68,gallop)
  var forward=reach*(1.-2.*phase/contact if phase<contact else -cos(PI*recovery))
  var lift=effort*sin(PI*recovery)*(.21+.21*gallop)
  leg.position.y=1.21+body.position.y*.67-leg.position.z*body.rotation.x
  var down=leg.position.y-.083-lift
  var bend=acos(clampf(Vector2(down,forward).length()/1.13,0.,1.))*(1. if j<2 else -1.)
  leg.rotation.x=atan2(forward,down)+bend
  shin.rotation.x=-2.*bend
  shin.get_child(0).rotation.x=-leg.rotation.x+2.*bend-.52*lift
func animate(dt,walk,riding,nearby,work=false):
 if tool!=null:tool.visible=work and nearby
 if far!=null:far.visible=not nearby
 body.visible=nearby or beast
 if beast:
  stride(dt,dt*7. if walk else 0.)
  return
 if walk:gait+=dt*13.
 for j in joints.size():
  var part=joints[j]
  part.visible=body.visible
  if not part.visible:continue
  var signum=1 if j==0 or j==3 else -1
  part.rotation.x=signum*sin(gait)*.56 if walk else 0.
  part.rotation.z=0.
  if riding:
   part.rotation.x=.25 if j<2 else .96
   if j<2:part.rotation.z=.51*signum
  elif work and j>=2:part.rotation.x=1.5+sin(Time.get_ticks_msec()*.013)*.98
