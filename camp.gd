extends Node3D
var sim
var revision=-1
var parts=[]
var fire=[]
var stumps={}
var falling
var fall_time=0.
var last={}
var materials={}
func piece(root,mesh,p,col,rot=Vector3.ZERO,glow=false):
 var node=MeshInstance3D.new()
 node.mesh=mesh
 if not materials.has(col):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(col)
  if glow:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  materials[col]=m
 node.material_override=materials[col]
 root.add_child(node)
 node.position=p
 node.rotation=rot
 return node
func box(root,p,s,c,rot=Vector3.ZERO):
 var mesh=BoxMesh.new()
 mesh.size=s
 return piece(root,mesh,p,c,rot)
func log_piece(root,p,r,h,c,rot=Vector3.ZERO,tip=1.,glow=false):
 var mesh=CylinderMesh.new()
 mesh.radial_segments=8
 mesh.height=h
 mesh.top_radius=r*tip
 mesh.bottom_radius=r
 return piece(root,mesh,p,c,rot,glow)
func render_site(site):
 var root=Node3D.new()
 add_child(root)
 root.position=Vector3(site.pos.x,sim.land.height(site.pos),site.pos.y)
 parts.append(root)
 var stage=site.built
 if not stage:
  for x in [-1,1]:
   for z in [-1,1]:log_piece(root,Vector3(x,.2,z)*sim.RAD[site.type],.04,.5,"c39155")
  return
 match site.type:
  0:
   for i in 9:
    var a=i*TAU/9.
    log_piece(root,Vector3(cos(a)*.38,.05,sin(a)*.38),.145,.24,"66615b",Vector3(.1,a,.18),.78)
   if stage==2:
    for i in 4:
     log_piece(root,Vector3(0,.15+i*.035,0),.074,.75,"49291d",Vector3(0,i*.87,1.3))
     fire.append(log_piece(root,Vector3(.11*cos(i*2),.39,.11*sin(i*2)),.14,.6,["ff7428","ffb22b","ef481a","fff39a"][i],Vector3(.25,i*2,.05),0.,true))
    var light=OmniLight3D.new()
    root.add_child(light)
    light.position=Vector3.UP*.82
    light.light_color=Color("ff942c")
    light.light_energy=2.
    light.omni_range=3.
  1:
   for i in mini(2,stage):
    var z=-.72+1.44*i
    for side in [-1,1]:log_piece(root,Vector3(side*.43,.56,z),.055,1.59,"855531",Vector3(0,0,side*.62))
   if stage>=2:log_piece(root,Vector3(0,1.15,0),.06,1.9,"633822",Vector3(PI/2,0,0))
   if stage>=3:
    for i in stage-2:
     var side=-1+i*2
     box(root,Vector3(side*.46,.55,0),Vector3(1.63,.065,1.74),"c59d69" if side==1 else "94704c",Vector3(0,0,-side*.92))
   if stage==4:
    box(root,Vector3(0,.06,0),Vector3(1.52,.1,1.5),"714935")
    box(root,Vector3(.16,.15,.19),Vector3(.61,.12,1.22),"8f4132")
  2:
   box(root,Vector3(0,.14,0),Vector3(1.,.28,.6),"6f3a20")
   if stage>=2:box(root,Vector3(0,.36,0),Vector3(1.,.16,.6),"985f31")
   if stage==3:
    for x in [-.32,.32]:box(root,Vector3(x,.23,0),Vector3(.09,.49,.63),"35353a")
    box(root,Vector3(0,.32,.32),Vector3(.16,.19,.04),"d7a85a")
  3:
   box(root,Vector3(0,-.08,0),Vector3(2.42,.43,2.1),"655849")
   for i in mini(7,stage):
    var h=.23+i*.2
    var c="865734" if i%2 else "704027"
    for side in [-1,1]:
     log_piece(root,Vector3(side*1.1,h,0),.125,2.25,c,Vector3(PI/2,0,0))
     log_piece(root,Vector3(side*.72,h,.97),.12,.96,c,Vector3(0,0,PI/2))
    log_piece(root,Vector3(0,h,-.97),.125,2.56,c,Vector3(0,0,PI/2))
   if stage>=8:
    for i in mini(2,stage-7):
     var side=-1+i*2
     box(root,Vector3(side*.68,1.88,0),Vector3(1.77,.16,2.58),"644130",Vector3(0,0,-side*.58))
     for j in 9:box(root,Vector3(side*.68,1.98,-1.2+.3*j),Vector3(1.77,.06,.24),"845036",Vector3(0,0,-side*.58))
   if stage==10:
    box(root,Vector3(0,.8,.98),Vector3(.64,1.4,.08),"4a3022")
    box(root,Vector3(.8,2.,-.32),Vector3(.36,1.5,.4),"68615c")
    for j in 5:box(root,Vector3(0,1.54+j*.16,.0),Vector3(2.2-j*.43,.18,2.),"845134")
func update(simulation,dt):
 sim=simulation
 if revision!=sim.revision:
  revision=sim.revision
  for root in parts:root.queue_free()
  parts.clear()
  fire.clear()
  for site in sim.sites:render_site(site)
  for p in sim.land.felled:
   if stumps.has(p):continue
   stumps[p]=log_piece(self,Vector3(p.x,sim.land.height(p)+.1,p.y),.15,.22,"795233")
  if sim.last_cut!=last:
   last=sim.last_cut
   if falling:falling.queue_free()
   falling=MeshInstance3D.new()
   falling.mesh=sim.land.types[last.kind]
   add_child(falling)
   falling.transform=last.transform
   fall_time=0.
 if falling:
  fall_time+=dt
  falling.transform=Transform3D(Basis(Vector3.RIGHT,minf(1.47,fall_time*fall_time*2.7))*last.transform.basis,last.transform.origin-Vector3.UP*maxf(0.,fall_time-.95)*2.)
  if fall_time>1.5:
   falling.queue_free()
   falling=null
 for i in fire.size():fire[i].scale.y=.86+.28*sin(sim.time*10.+i*1.5)
