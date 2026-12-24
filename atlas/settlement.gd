extends Node3D
# Shared mesh helpers for buildings, residents and the party.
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
 people.append([root,limbs,[],0,rng.randf_range(.44,.81),0.,rng.randf()*6])

var land_ref
func tick(dt):
 if sails:sails.rotation.z+=dt*.47
 for man in people:
  if man[2].is_empty():continue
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
  body.position=Vector3(step.x,land_ref.altitude(step.x,step.y)+.026+.012*abs(sin(man[6])),step.y)
  for i in 4:man[1][i].rotation.x=sin(man[6])*.52*(1 if i in [0,3] else -1)
  if step.is_equal_approx(dest):
   man[3]=(man[3]+1)%man[2].size()
   if rng.randf()<.35:man[5]=rng.randf_range(.45,2.1)
