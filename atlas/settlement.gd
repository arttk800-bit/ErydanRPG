extends Node3D
# Shared mesh helpers for buildings, residents and the party.
const WOOD="503426"
const DARK="2e2522"
const ROCK="918879"
const PAINT=["cdb692","e1cba7","af9477","c7bca9"]
const ROOF=["663d31","91442b","49484a","773e2e"]
var surface_mat
var material_id=0
var coord_origin=Vector3.ZERO
var coord_axis=Vector3.RIGHT
var coord_side=Vector3.UP
var coord_scale=.1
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
 st.set_material(surface_mat if surface_mat else mat)

func finish(parent):
 var node=MeshInstance3D.new()
 node.mesh=st.commit()
 parent.add_child(node)
 return node

func vertex(v):
 if surface_mat:
  var offset=v-coord_origin
  st.set_uv(Vector2(offset.dot(coord_axis),offset.dot(coord_side))/coord_scale)
 st.add_vertex(v)

func face(a,b,c,col,d=null):
 var n=(c-a).cross(b-a).normalized()
 st.set_color(Color(col))
 st.set_normal(n)
 if surface_mat:st.set_uv2(Vector2(material_id,1. if material_id==5 and a.distance_to(c)>1.15 else 0.))
 for v in [a,b,c]:vertex(v)
 if d!=null:
  for v in [a,c,d]:vertex(v)

func box(x,y,z,w,h,l,col,angle=0.,tag=0):
 if surface_mat:
  material_id=tag
  if tag==0:
   if col in ["d69746","63584a","d5a257","db9654","c78643"]:material_id=7
   elif col in [ROCK,"978576","736e64","756e60","928973","888071","897f70","938776","807765","978e7c","6c685c","898273","aca390","9a907d","807c73","857e70","948b7a","9c9382","837868","797063","8a7f70","70695e","a1937e","5d574d","938874","928979"]:material_id=5
   elif col in PAINT:material_id=8
   elif h>maxf(l,w):material_id=2
   else:material_id=1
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

var fabric=2
func house(x,z,angle,w,l,h,idx):
 origin=Vector3(x,0,z)
 rot=Basis(Vector3.UP,angle)
 var plaster=["946443","a79f8c",PAINT[idx%4]][fabric]
 var roof=ROOF[idx%4] if town else ["89623d","785236","a37543"][idx%3]
 box(0,h/2,0,w,h,l,plaster)
 box(0,.1,0,w+.06,.2,l+.06,ROCK)
 for k in int(h/.145):
  var y=.12+k*.145
  if fabric==0:
   box(0,y,0,w+.035,.126,l+.036,["885638","946443","794932"][k%3])
  elif fabric==1 or y<h*.39:
   box(0,y,0,w+.027,.135,l+.028,["857e70","948b7a","9c9382"][k%3])
   for side in [-1,1]:
    for j in 4:box((j-1.6+(k%2)*.35)*w*.245,y,side*(l*.5+.016),.012,.135,.006,"685f54")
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
   box(u,.53,side*(l*.525+.021),.016,.205,.018,WOOD)
   box(u,.55,side*(l*.525+.024),.16,.018,.019,WOOD)
   for shutter in [-1,1]:
    box(u+shutter*.148,.53,side*(l*.5+.036),.066,.252,.029,"655039")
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
  for plank in [-1,1]:
   box(plank*.142,.314,side*(l*.54+.02),.043,.613,.052,"402f26")
  box(0,.645,side*(l*.54+.034),.432,.064,.148,"4a3629")
  box(.067,.277,side*(l*.54+.033),.022,.025,.032,"b08845")
  for j in [-1,1]:box(0,.306+j*.169,side*(l*.54+.019),.247,.024,.016,"392c27")
  var rise=l*.43
  var a=origin+rot*Vector3(side*w*.5,h,-l*.5)
  var b=origin+rot*Vector3(side*w*.5,h,l*.5)
  var c=origin+rot*Vector3(side*w*.5,h+rise,0)
  material_id=8
  face(a,b,c,plaster)
  box(side*w*.51,h+.16,0,.06,.18,.15,DARK)
  rot=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,side*atan(.86))
  var offset=Vector3(0,h+rise,0)
  origin=Vector3(x,0,z)+offset
  var reach=l*.66+.16
  box(0,0,side*reach*.5,w+.27,.09,reach,roof,0.,6)
  for end in [-1,1]:
   box(end*(w*.5+.127),.022,side*reach*.5,.052,.11,reach+.04,"45382e")

  origin=Vector3(x,0,z)
  rot=Basis(Vector3.UP,angle)
 box(0,h+l*.43+.04,0,w+.32,.105,.115,WOOD)
 box(-w*.26,h+l*.27,l*.22,.19,.98,.195,"765847")
 box(-w*.26,h+l*.27+.5,l*.22,.24,.07,.24,ROCK)
 origin=Vector3.ZERO
 rot=Basis.IDENTITY

func tower(x,z):
 box(x,1.18,z,1.2,2.36,1.2,ROCK)
 for k in 16:
  var timber=fabric==0 or (fabric==2 and k>9)
  box(x,.08+k*.145,z,1.214,.136,1.214,["825335","754826"][k%2] if timber else ["928973","888071"][k%2])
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

# Local Y is up. Profiles carry width, depth and a forward offset.
func section(x,y,z,profile,col,count=9):
 var last=[]
 for b in profile:
  var ring=[]
  for k in count:
   var a=TAU*(k+.5)/count
   ring.append(Vector3(x+cos(a)*b[1],y+b[0],z+sin(a)*b[2]+b[3]))
  if not last.is_empty():
   for k in count:face(last[k-1],last[k],ring[k],col,ring[k-1])
  else:
   for k in range(2,count):face(ring[0],ring[k],ring[k-1],col)
  last=ring
 for k in range(2,count):face(last[0],last[k-1],last[k],col)

func walker(i):
 var root=Node3D.new()
 add_child(root)
 start()
 var military=land_ref==null
 var coat=["793729","31545f","82502e","a2783e","47543c","623b43","3e5270"][i%7]
 var skin=["c28a63","daa27a","ab714c","e0aa81"][i%4]
 var hair=["432c22","a36637","392622","716457","4e3022"][i%5]
 var boot="37271e"
 var cloth="534332" if i%2 else "3e3933"
 var trim="a58049" if military else "70513a"
 var slim=(i%3==2 and not military)
 if military:coat="284957" if i else "7e3227"
 var shoulder=.087 if slim else (.11 if military else .092+(i%4)*.004)
 var waist=.056 if slim else .067
 var jaw=.033 if slim else .041
 root.scale=Vector3.ONE*(.93+.036*(i%5))
 # Pelvis, fitted tunic, sloping shoulders and neck
 section(0,0,0,[[.217 if not slim else .163,.106 if slim else .087,.067,0],[.264,.078,.061,-.005],[.318,waist,.051,0],[.382,shoulder*.86,.062,.007],[.421,shoulder,.057,.003],[.444,.063,.043,.001],[.453,.039,.037,.002]],coat,12)
 section(0,0,0,[[.297,waist+.011,.059,0],[.32,waist+.009,.058,0]],boot)
 box(0,.307,.06,.027,.02,.008,"bb9558")
 section(-.067,.266,.03,[[0,.019,.016,0],[.036,.025,.023,0],[.049,.016,.017,0]],trim)
 section(0,.424,0,[[0,.034,.033,0],[.052,.028,.029,.009]],skin)
 section(0,.417,0,[[0,.063,.049,.004],[.022,.052,.045,.004],[.036,.039,.041,.004]],trim)
 # Sculpted jaw, cheekbones, brow and nose
 section(0,.453,.009,[[0,.022,.024,.021],[.014,jaw,.037,.013],[.048,.049,.046,.006],[.081,.046,.048,.001],[.101,.039,.041,0],[.112,.014,.025,-.002]],skin,12)
 section(0,.486,.057,[[0,.009,.006,.003],[.009,.008,.01,.006],[.028,.005,.006,0]],skin,6)
 for side in [-1,1]:
  section(side*.046,.488,.003,[[0,.005,.009,0],[.019,.008,.01,0],[.03,.004,.006,0]],skin,6)
  box(side*.018,.507,.056,.011,.004,.004,"30271f")
  box(side*.018,.515,.055,.019,.004,.004,hair,side*.12)
 box(0,.48,.058,.018,.002,.003,"854f40")
 section(0,.517,.002,[[0,.052,.052,0],[.027,.052,.055,-.004],[.048,.037,.04,-.006],[.054,.015,.017,-.008]],hair,12)
 section(0,.481,-.027,[[0,.039,.017,0],[.044,.05,.024,0],[.071,.037,.023,0]],hair)
 if i%3==0:
  section(0,.436,.034,[[0,.015,.015,0],[.031,.04,.031,0],[.05,.043,.028,0]],hair)
 elif slim:
  section(0,.372,-.054,[[0,.018,.019,-.02],[.078,.032,.025,0],[.146,.035,.023,.014]],hair)
 if military:
  section(0,.516,0,[[0,.057,.064,.005],[.028,.054,.06,0],[.057,.029,.036,0],[.066,.009,.009,0]],"68737a",12)
  section(0,.516,0,[[0,.061,.067,.004],[.01,.061,.067,.004]],"b1945f")
  section(0,.292,-.067,[[0,.058,.022,0],[.097,.069,.032,0],[.119,.057,.028,0]],"694329")
  for s in [-1,1]:box(s*.044,.37,.056,.012,.127,.013,"50321d",s*.15)
 elif i%3==0:
  section(0,.522,0,[[0,.11,.112,0],[.023,.067,.07,0],[.068,.033,.039,0]],"a47c40",12)
 finish(root)
 var limbs=[]
 var joints=[]
 for side in [-1,1]:
  for arm in [false,true]:
   start()
   if arm:
    section(0,0,0,[[-.112,.02,.021,0],[-.065,.027,.027,0],[-.012,.035,.037,0],[.018,.024,.025,0]],coat)
    if military:section(0,0,0,[[-.033,.04,.04,0],[.002,.039,.039,0],[.022,.022,.026,0]],"666965")
   else:
    section(0,0,0,[[-.12,.025,.029,0],[-.058,.033,.036,-.006],[.01,.038,.043,0]],cloth)
   var upper=finish(root)
   upper.position=Vector3(side*(shoulder-.001 if arm else .041),.418 if arm else .266,0)
   upper.rotation.z=side*.095 if arm else side*.025
   start()
   if arm:
    section(0,0,0,[[-.097,.016,.017,0],[-.038,.023,.024,0],[.009,.021,.022,0]],skin if not military else boot)
    section(0,-.116,0,[[-.017,.012,.015,0],[.005,.02,.022,0],[.024,.016,.018,0]],skin)
    if military and side==1:
     box(0,.014,.024,.013,.599,.013,"6e4931")
     section(0,.313,.024,[[0,.017,.017,0],[.076,.001,.001,0]],"b2bcc0",6)
   else:
    section(0,0,0,[[-.112,.019,.02,0],[-.059,.028,.029,-.006],[.012,.025,.027,0]],cloth)
    section(0,0,0,[[-.13,.027,.047,.016],[-.109,.027,.045,.016],[-.094,.023,.026,0],[-.044,.03,.032,-.005]],boot)
   var lower=finish(upper)
   lower.position.y=-.107 if arm else -.123
   limbs.append(upper)
   joints.append(lower)
 people.append([root,limbs,[],0,rng.randf_range(.44,.81),0.,rng.randf()*6,joints])

func animate(man,phase_value,motion,dt):
 var blend=1.-exp(-dt*24.)
 for k in 4:
  var signum=1 if k in [0,3] else -1
  var wave=sin(phase_value)*signum*motion
  var lift=maxf(0.,cos(phase_value)*signum)*motion
  var arm=k%2==1
  var swing=wave*.32 if arm else wave*.51-lift*.27
  var bend=-.36+wave*.14 if arm else .08+lift*.69
  man[1][k].rotation.x=lerpf(man[1][k].rotation.x,swing,blend)
  man[7][k].rotation.x=lerpf(man[7][k].rotation.x,bend,blend)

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
   animate(man,0.,0.,dt)
   man[5]-=dt
   continue
  var step=pos.move_toward(dest,speed*dt)
  body.rotation.y=lerp_angle(body.rotation.y,(dest-pos).angle_to(Vector2.DOWN),minf(1,dt*13))
  man[6]+=dt*speed*17
  body.position=Vector3(step.x,land_ref.altitude(step.x,step.y)+.026+.012*abs(sin(man[6])),step.y)
  animate(man,man[6],1.,dt)
  if step.is_equal_approx(dest):
   man[3]=(man[3]+1)%man[2].size()
   if rng.randf()<.35:man[5]=rng.randf_range(.45,2.1)
