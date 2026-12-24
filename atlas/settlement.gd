extends Node3D
# All permanent structures share one vertex-coloured mesh per settlement.
const WOOD="503426"
const DARK="2e2522"
const ROCK="918879"
const PAINT=["cdb692","e1cba7","af9477","c7bca9"]
const ROOF=["663d31","91442b","49484a","773e2e"]
var st=SurfaceTool.new()
var mat=StandardMaterial3D.new()
var people=[]
var sails:MeshInstance3D
var rng=RandomNumberGenerator.new()
var town=false
var origin=Vector3.ZERO
var rot=Basis.IDENTITY


func start():
 st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_material(mat)

func finish(parent):
 var node=MeshInstance3D.new()
 node.mesh=st.commit()
 parent.add_child(node)
 return node

func face(a,b,c,col,d=null):
 var n=(c-a).cross(b-a).normalized()
 st.set_color(Color(col))
 st.set_normal(n)
 for v in [a,b,c]:st.add_vertex(v)
 if d!=null:
  for v in [a,c,d]:st.add_vertex(v)

func box(x,y,z,w,h,l,col,angle=0.):
 var p=origin+rot*Vector3(x,y,z)
 var basis=rot*Basis(Vector3.BACK,angle)
 var a=basis.x*w*.5
 var b=basis.y*h*.5
 var c=basis.z*l*.5
 for i in [-1,1]:
  var t=p+c*i
  face(t-a*i-b,t-a*i+b,t+a*i+b,col,t+a*i-b)
  t=p+a*i
  face(t+c*i-b,t+c*i+b,t-c*i+b,col,t-c*i-b)
  t=p+b*i
  face(t-a-c*i,t+a-c*i,t+a+c*i,col,t-a+c*i)

func house(x,z,angle,w,l,h,idx):
 origin=Vector3(x,0,z)
 rot=Basis(Vector3.UP,angle)
 var plaster=PAINT[idx%4]
 var roof=ROOF[idx%4] if town else ["89623d","785236","a37543"][idx%3]
 box(0,h/2,0,w,h,l,plaster)
 box(0,.1,0,w+.06,.2,l+.06,ROCK)
 for y in [.21,h-.04,h*.58]:
  box(0,y,0,w+.05,.052,l+.05,WOOD)
 for side in [-1,1]:
  for j in [-1,0,1]:
   box(j*w*.49,h/2,side*l*.5,.052,h,.05,WOOD)
   box(side*w*.5,h/2,j*l*.49,.052,h,.052,WOOD)
  for j in [-1,1]:
   var u=j*w*.29
   box(u,.52,side*l*.508,.21,.27,.05,DARK)
   box(u,.53,side*l*.525,.14,.19,.026,"d69746" if idx%2 else "63584a")
   box(u,.38,side*l*.53,.26,.04,.08,WOOD)
   box(side*w*.51,.51,j*l*.26,.04,.24,.17,DARK)
  if h>1.3:
   for j in [-1,1]:
    box(j*w*.28,h-.33,side*l*.514,.23,.32,.062,WOOD)
    box(j*w*.28,h-.33,side*l*.53,.15,.25,.055,"d5a257")
   box(0,h-.43,side*l*.54,.28,.59,.034,"84342b")
   box(0,h-.43,side*l*.555,.05,.35,.035,"edb85a")
  box(0,.31,side*l*.52,.31,.62,.045,WOOD)
  box(0,.28,side*l*.54,.235,.56,.03,"704832")
  box(0,.055,side*(l*.5+.09),.42,.11,.21,ROCK)
  var rise=l*.43
  var a=origin+rot*Vector3(side*w*.5,h,-l*.5)
  var b=origin+rot*Vector3(side*w*.5,h,l*.5)
  var c=origin+rot*Vector3(side*w*.5,h+rise,0)
  face(a,b,c,plaster)
  box(side*w*.51,h+.16,0,.06,.18,.15,DARK)
  rot=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,side*atan(.86))
  var offset=Vector3(0,h+rise,0)
  origin=Vector3(x,0,z)+offset
  var reach=l*.66+.16
  box(0,0,side*reach*.5,w+.27,.09,reach,roof)
  for row in 5:box(0,.055,side*reach*(row+.9)/5,w+.28,.02,.025,Color(roof).darkened(.18))
  origin=Vector3(x,0,z)
  rot=Basis(Vector3.UP,angle)
 box(0,h+l*.43+.04,0,w+.32,.105,.115,WOOD)
 box(-w*.26,h+l*.27,l*.22,.19,.98,.195,"765847")
 box(-w*.26,h+l*.27+.5,l*.22,.24,.07,.24,ROCK)
 origin=Vector3.ZERO
 rot=Basis.IDENTITY

func tower(x,z):
 box(x,1.18,z,1.2,2.36,1.2,ROCK)
 box(x,2.27,z,1.36,.27,1.36,"736e64")
 for i in [-1,1]:
  for j in [-1,0,1]:
   box(x+i*.57,2.53,z+j*.57,.21,.27,.25,ROCK)
   box(x+j*.57,2.53,z+i*.57,.25,.27,.21,ROCK)
  box(x+i*.61,1.74,z,.03,.35,.09,DARK)
  box(x,1.74,z+i*.61,.09,.35,.03,DARK)
 box(x,2.94,z,.045,1.36,.045,WOOD)
 box(x+.25,3.41,z,.51,.29,.034,"922e21")
 box(x+.15,3.41,z,.054,.29,.04,"ebbd61")

func build(city):
 town=city
 rng.seed=201 if city else 98
 mat.vertex_color_use_as_albedo=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.roughness=1.
 start()
 # Main street, cross street and market square
 box(0,.008,0,1.66,.018,23 if town else 13,"a68b66")
 box(0,.009,0,22 if town else 11,.02,1.45,"ac916f")
 box(0,.01,0,4,.023,3.7,"ac916f")
 for k in 310:
  var x=rng.randf_range(-.78,.78)
  var z=rng.randf_range(-7,7)
  if k%2:
   var swap=x
   x=z*.89
   z=swap
  box(x,.023,z,.125,.009,.08,"89704f" if k%3 else "b79b74")
 finish(self).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 start()
 for i in [-1,1]:
  for j in [-1,1]:
   var a=0. if j==-1 else PI
   if town or i!=1 or j!=1:house(i*2.7,j*2.63,a,2.12,1.53,1.34 if town else .89,rng.randi_range(0,3))
   if town:house(i*4.86,j*2.61,a,1.55,1.41,.99,rng.randi_range(0,3))
   if town:
    tower(i*5.33,j*4.76)
    for k in 7:
     box(i*(1.71+k*.49),1.25,j*4.8,.26,.23,.33,"847d70")
     box(i*5.67,1.15,j*(1.1+k*.5),.31,.24,.25,"847d70")
    box(i*3.23,.56,j*4.8,4.23,1.12,.28,ROCK)
    box(i*3.23,1.12,j*4.8,4.25,.1,.36,"59544d")
    box(i*5.64,.55,j*2.74,.26,1.1,3.6,ROCK)
 if town:
  # Suburbs outside the keep, with a clear approach to the south gate.
  for side in [-1,1]:
   for k in [-2,-1,1,2]:
    house(side*7.53,k*2.35,-side*PI*.5,1.94,1.62,rng.randf_range(1.12,1.84),rng.randi_range(0,3))
    house(k*2.42,side*6.96,PI if side>0 else 0.,1.98,1.64,rng.randf_range(1.12,1.55),rng.randi_range(0,3))
   for k in [-1,1]:
    house(side*9.67,k*2.01,-side*PI*.5,2.4,1.51,1.05,1)
    house(k*2.77,side*9.41,PI if side>0 else 0.,2.34,1.55,1.22,3)
  for k in [-1,1]:
   for i in 4:
    box(k*5.34,.22+i*.04,k*(.06+i*.43),.47,.36+i*.08,.39,"735038")
    box(k*5.34,.33+i*.055,k*(.06+i*.43),.49,.044,.41,WOOD)
  house(0,-4.58,0.,3.12,1.72,3.15,2)
  for i in [-1,1]:
   tower(i*1.55,4.81)
   for k in [-1,1]:
    box(i*3.37+k*.58,.38,1.17,.045,.76,.05,WOOD)
   box(i*3.37,.19,1.17,1.18,.38,.45,WOOD)
   for k in 7:box(i*3.37+(k-3)*.18,.77,1.17,.18,.045,.75,"ad412e" if k%2 else "efe0be")
  box(0,1.4,4.81,2.26,.43,.69,ROCK)
 else:
  for k in range(2,7):
   for j in 2:
    box(k*.82,.23+j*.17,-4.15,.85,.063,.071,"825930")
   box(k*.82,.23,-4.15,.08,.51,.08,WOOD)
  house(-5.41,.18,PI*.5,2.48,1.7,1.11,1)
  house(3.49,3.44,0.,1.66,1.66,2.,0)
  for i in range(2,6):
   for j in [-1,1]:
    box(-i,.22,j*4.04,.061,.46,.066,WOOD)
    box(-i,.03,j*5.26,.96,.08,2.16,"845c38")
    for k in 7:box(-i+(k-3)*.135,.145,j*5.26,.102,rng.randf_range(.18,.32),2.08,"cd9839" if k%2 else "b6863d")
  for j in [-1,1]:box(-3.5,.32,j*4.04,3.1,.08,.063,WOOD)
 for i in 12:
  var a=TAU*i/12
  rot=Basis(Vector3.UP,a)
  box(0,.14,.36,.19,.28,.09,ROCK)
 rot=Basis.IDENTITY
 for i in [-1,1]:box(i*.37,.38,0,.05,.76,.05,WOOD)
 box(0,.76,0,.86,.06,.09,WOOD)
 finish(self)
 if not town:
  start()
  for i in 4:
   var a=i*PI/2+.24
   box(cos(a)*.67,sin(a)*.67,0,1.38,.048,.065,WOOD,a)
   box(cos(a)*.89,sin(a)*.89,.04,.95,.23,.03,"ede0b7",a)
  sails=finish(self)
  sails.position=Vector3(3.49,1.66,4.49)
 for i in (32 if town else 9):walker(i)

func walker(i):
 var root=Node3D.new()
 add_child(root)
 start()
 var coat=["933e32","4e6770","684827","c08a42","536244","673f4b"][i%6]
 box(0,.305,0,.156,.211,.105,coat)
 box(0,.24,0,.163,.03,.11,DARK)
 box(0,.47,0,.11,.125,.11,"ce966d")
 box(0,.528,-.012,.135,.064,.14,WOOD)
 if i%3==0:box(0,.534,0,.205,.034,.195,"bf8c49")
 finish(root)
 var limbs=[]
 for signum in [-1,1]:
  for arm in [false,true]:
   start()
   box(0,-.099,0,.057,.198,.064,coat if arm else DARK)
   box(0,-.187,.012,.06,.053,.08,"c48868" if arm else WOOD)
   var limb=finish(root)
   limb.position=Vector3(signum*(.106 if arm else .046),.39 if arm else .22,0)
   limbs.append(limb)
 var lane=.59+rng.randf_range(-.1,.1)
 var end=rng.randf_range(5.2,10.8) if town else rng.randf_range(3.4,6.3)
 var left=-9.5 if town else -3.64
 var route=[Vector2(-lane,-lane),Vector2(left,-lane),Vector2(left,lane),Vector2(-lane,lane),Vector2(-lane,end),Vector2(lane,end),Vector2(lane,lane),Vector2(4.3,lane),Vector2(4.3,-lane),Vector2(lane,-lane),Vector2(lane,-3.3),Vector2(-lane,-3.3)]
 if town and i%3==0:
  route=[Vector2(-lane,10.4),Vector2(-lane,8.29),Vector2(-5.4,8.29),Vector2(-lane,8.29),Vector2(-lane,5.91),Vector2(-6.43,5.91),Vector2(-6.43,-5.91),Vector2(6.43,-5.91),Vector2(6.43,5.91),Vector2(lane,5.91),Vector2(lane,10.4)]
 if i%2:route.reverse()
 var k=i%route.size()
 var p=route[k].lerp(route[(k+1)%route.size()],rng.randf())
 root.position=Vector3(p.x,.025,p.y)
 people.append([root,limbs,route,(k+1)%route.size(),rng.randf_range(.44,.81),0.,rng.randf()*6])

func tick(dt):
 if sails:sails.rotation.z+=dt*.47
 for man in people:
  var body=man[0]
  var pos=Vector2(body.position.x,body.position.z)
  var dest=man[2][man[3]]
  var speed=man[4]
  if man[5]>0:
   man[5]-=dt
   continue
  var step=pos.move_toward(dest,speed*dt)
  body.rotation.y=lerp_angle(body.rotation.y,(dest-pos).angle_to(Vector2.DOWN),minf(1,dt*13))
  man[6]+=dt*speed*17
  body.position=Vector3(step.x,.026+.012*abs(sin(man[6])),step.y)
  for i in 4:man[1][i].rotation.x=sin(man[6])*.52*(1 if i in [0,3] else -1)
  if step.is_equal_approx(dest):
   man[3]=(man[3]+1)%man[2].size()
   if rng.randf()<.35:man[5]=rng.randf_range(.45,2.1)
