extends Node3D
const TYPES=[preload("res://Male.glb"),preload("res://Female.glb")]
const CUTS=[["SimpleParted","SlickBack","Mohawk"],["Ponytail_2","Bob","Buns"]]
var rig
var player
var skeleton
var motion=""
var timer=0.
var seated=false
var mode=0
var sim
var offset=0.
var wardrobe=[]
var traveller=false
var pack
var hero_id=-1

# Retain bind indices, weights, UVs and seams. Shape the leather layers in
# rest space so they move with the original skeleton and hand sockets.
func tailor(source,part):
 var result=ArrayMesh.new()
 for i in source.get_surface_count():
  var a=source.surface_get_arrays(i)
  var points=a[Mesh.ARRAY_VERTEX]
  for j in points.size():
   var v=points[j]
   if part=="Ranger_Hood":
    v.x*=1.13
    v.z*=1.12
    v.y+=.028*smoothstep(1.59,1.8,v.y)
   elif part=="Ranger_Pauldron":
    v=Vector3(.17,1.47,0.)+(v-Vector3(.17,1.47,0.))*Vector3(1.36,1.55,1.35)
   elif part=="Ranger_Body" or part.begins_with("Ranger_Belt"):
    var mantle=smoothstep(1.23,1.46,v.y)*(1.-smoothstep(1.49,1.61,v.y))
    var hem=1.-smoothstep(.97,1.12,v.y)
    v.x*=1.065+.18*mantle+.19*hem
    v.z*=1.08+.16*mantle+.17*hem
    v.y-=.088*hem
   elif part=="Ranger_Feet":
    var cuff=smoothstep(.34,.55,v.y)
    v.x=signf(v.x)*.094+(v.x-signf(v.x)*.094)*(1.08+.17*cuff)
    v.z*=1.08+.17*cuff
   elif part=="Ranger_Bracers":
    v.z*=1.22
    v.y=1.44+(v.y-1.44)*1.15
   points[j]=v
  a[Mesh.ARRAY_VERTEX]=points
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  result.surface_set_material(i,source.surface_get_material(i))
 return result

func outfit(on):
 if hero_id<0 or on==traveller:return
 traveller=on
 for entry in wardrobe:
  var part=entry[0]
  part.visible=entry[1] if not on else entry[2]
  part.mesh=entry[4] if on else entry[3]
 apply_look()

var mantle
var cloak_lift=0.
func fit_hide(id):
 # Open the back half of the existing oxhide pleats along its side seams.
 var original=preload("res://gear/pleats.glb").instantiate()
 var folds=original.find_children("*","MeshInstance3D",true,false)[0].mesh
 var cloth=SurfaceTool.new()
 cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
 var start=1.51 if appearance.get("body",id)==0 else 1.47
 var length=1.03 if id==0 else .90
 # The alternating folds occupy separate surface slots. Keep both bands.
 for slot in folds.get_surface_count():
  var a=folds.surface_get_arrays(slot)
  var points=a[Mesh.ARRAY_VERTEX]
  var idx=a[Mesh.ARRAY_INDEX]
  for j in range(0,idx.size(),3):
   var p=points[idx[j]]
   var q=points[idx[j+1]]
   var r=points[idx[j+2]]
   if maxf(p.z,maxf(q.z,r.z))>.001 or maxf(p.y,maxf(q.y,r.y))-minf(p.y,minf(q.y,r.y))<.01:continue
   for v in [p,q,r]:
    var u=snappedf(clampf(atan2(v.x,-v.z)*2./PI,-1.,1.),.25)
    var h=snappedf(clampf(1.-v.y/.291,0.,1.),.1)
    var ridge=cos(u*PI*4.)
    var width=.256+.106*h-.033*u*u
    var y=start-length*h-.04*u*u+.035*h*h*(sin(8.*u)+ridge)
    var z=-.172-.21*h+.132*u*u*(1.-h)+(.013+.025*h)*ridge
    cloth.set_uv(Vector2(.145+.12*u,.535+.118*h))
    cloth.set_color(Color(h,(u+1.)*.5,1.,1.))
    cloth.add_vertex(Vector3(u*width,y,z))
 cloth.generate_normals()
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://wood/mantle.gdshader")
 mat.set_shader_parameter("hide_map",rig.find_child("Ranger_Body",true,false).mesh.surface_get_material(0).albedo_texture)
 mat.set_shader_parameter("dye",Color("d69264") if id==0 else Color("8ba3bb"))
 cloth.set_material(mat)
 mantle=MeshInstance3D.new()
 mantle.name="TravelMantle"
 mantle.mesh=cloth.commit()
 mantle.extra_cull_margin=.65
 skeleton.add_child(mantle)
 mantle.hide()
 original.free()

func travel_gear(id):
 fit_hide(id)
 hero_id=id
 pack=load("res://gear/"+("bearded_axe" if appearance.get("axe",id==0) else "tower_shield")+".glb").instantiate()
 skeleton.add_child(pack)
 pack.hide()

var swim
var appearance={}
const LEATHER=["d69264","935246","627754","67849a","604755","b6a48b"]
func apply_look():
 if hero_id<0:return
 var sex=appearance.body
 var hair="Hair_"+CUTS[sex][appearance.hair]
 var hood=traveller and appearance.get("hood",true)
 for entry in wardrobe:
  var part=entry[0]
  if part.name=="Ranger_Hood":part.visible=hood
  elif str(part.name).begins_with("Hair_"):part.visible=not hood and part.name==hair
 mantle.mesh.surface_get_material(0).set_shader_parameter("dye",Color(LEATHER[appearance.get("tone",0)]))
 place()
func human(id,look={}):
 appearance=look.duplicate()
 var sex=clampi(appearance.get("body",id%2),0,1)
 rig=TYPES[sex].instantiate()
 add_child(rig)
 rig.rotation.y=PI
 player=rig.find_child("AnimationPlayer",true,false)
 skeleton=rig.find_child("*Skeleton*",true,false)
 var ranger=id==0 or id%4>=2
 var cut="Hair_"+CUTS[sex][clampi(appearance.get("hair",int(id/2)%3),0,2)]
 for obj in rig.find_children("*","MeshInstance3D",true,false):
  var n=str(obj.name)
  if id<2 and (n.begins_with("Ranger") or n.begins_with("Peasant") or n.trim_prefix("Hair_") in CUTS[sex]):
   var classic=n==cut or (n.begins_with("Ranger") and ranger and n!="Ranger_Hood") or (n.begins_with("Peasant") and not ranger)
   var worn=n.begins_with("Ranger")
   obj.visible=classic
   wardrobe.append([obj,classic,worn,obj.mesh,tailor(obj.mesh,n) if worn else obj.mesh])
  elif (n.begins_with("Peasant") and ranger) or (n.begins_with("Ranger") and not ranger) or n=="Ranger_Hood" or (n.begins_with("Hair") and n!=cut and not (n=="Hair_Beard" and id%4==0)):
   obj.free()
   continue
  if n.begins_with("Hair") or n=="Eyebrows":
   var mat=obj.mesh.surface_get_material(0).duplicate()
   mat.albedo_color=Color(["523024","863f24","b5814b","372a26","93836f","523424"][id%6])
   mat.roughness=1.
   obj.material_override=mat
  if id>=6:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for a in player.get_animation_list():
  player.get_animation(a).loop_mode=Animation.LOOP_LINEAR if a in ["Walk","Sprint","Sneak","Crouch","Ride","Carry","HoldLog","Idle","Seated","Lying","Forge","Chop","Mine","Split","Saw","Nail","Pump","Quench","HoldCrate","HoldSack","Sack","Crate"] else Animation.LOOP_NONE
 offset=fmod(id*.38197,1.)
 right=skeleton.find_bone("hand_r")
 left=skeleton.find_bone("hand_l")
 if id<2:
  appearance.body=sex
  appearance.hair=clampi(appearance.get("hair",0),0,2)
  travel_gear(id)
  apply_look()
  swim=preload("res://wood/stroke.gd").new()
  skeleton.add_child(swim)
 skeleton.skeleton_updated.connect(place)
 play("Idle")
var right
var left
var item
var lying=false
var loaded=false
var kit=""
var wraps=[]
var cargo="Load"
var profession=""
const ITEMS={"Mine":"pickaxe_old","Split":"bearded_axe","Nail":"carpenter_hammer","Saw":"saw","Quench":"steel","Crate":"crate_a","HoldCrate":"crate_a","Sack":"sack_open","HoldSack":"sack_open","Slash":"sword_1h","Sweep":"sword_1h","Parry":"sword_1h","Axe":"hand_axe","Bash":"tower_shield","Shield":"tower_shield","GreatSword":"sword_1h","GreatAxe":"bearded_axe","Chop":"bearded_axe","Spear":"bone_javelin","Forge":"carpenter_hammer","Drink":"jug","Eat":"apple","Dress":"linen","Carry":"timber","HoldLog":"timber"}
var weapons={}
func equip(n):
 if kit==n:return
 kit=n
 if item:
  if item in weapons.values():item.hide()
  else:item.queue_free()
 item=null
 if n=="":return
 var key="great" if motion=="GreatSword" else n
 if weapons.has(key):
  item=weapons[key]
  item.show()
  place()
  return
 item=Node3D.new()
 if n in ["hand_axe","sword_1h"]:weapons[key]=item
 skeleton.add_child(item)
 if n=="saw":
  part(Vector3(.015,0,.04),Vector3(.032,.115,.094),"8d532b")
  part(Vector3(0,-.034,.332),Vector3(.011,.082,.5),"afb3b6")
  for i in 21:part(Vector3(0,-.078,.109+i*.022),Vector3(.012,.017,.016),"898c90",.7)
  return
 if n=="steel":
  for i in [-1,1]:part(Vector3(.014*i,0,.107),Vector3(.013,.021,.36),"454341")
  part(Vector3(0,0,.34),Vector3(.039,.018,.27),"f57e32")
  return
 if n in ["apple","linen"]:
  var obj=MeshInstance3D.new()
  item.add_child(obj)
  var mat=StandardMaterial3D.new()
  if n=="apple":
   obj.mesh=SphereMesh.new()
   obj.mesh.radius=.043
   obj.mesh.height=.079
   mat.albedo_color=Color("b63c23")
   var stem=MeshInstance3D.new()
   stem.mesh=CylinderMesh.new()
   stem.mesh.top_radius=.002
   stem.mesh.bottom_radius=.004
   stem.mesh.height=.021
   stem.position.y=.043
   stem.rotation.z=.3
   obj.add_child(stem)
   var wood=StandardMaterial3D.new()
   wood.albedo_color=Color("534326")
   stem.material_override=wood
  else:
   obj.mesh=TorusMesh.new()
   obj.mesh.inner_radius=.019
   obj.mesh.outer_radius=.052
   mat.albedo_color=Color("eddab3")
   if wraps.is_empty():
    var attachment=BoneAttachment3D.new()
    skeleton.add_child(attachment)
    attachment.bone_name="lowerarm_l"
    for k in 6:
     var cloth=MeshInstance3D.new()
     cloth.mesh=CylinderMesh.new()
     cloth.mesh.height=.025
     cloth.mesh.top_radius=.053-k*.001
     cloth.mesh.bottom_radius=.054-k*.001
     cloth.position.y=.114+k*.016
     cloth.rotation.x=.11 if k%2 else -.09
     cloth.material_override=mat
     attachment.add_child(cloth)
     wraps.append(cloth)
   for cloth in wraps:cloth.hide()
   for i in 3:
    var layer=MeshInstance3D.new()
    layer.mesh=obj.mesh
    layer.position.y=(i-1)*.016
    layer.material_override=mat
    item.add_child(layer)
  obj.material_override=mat
 else:
  var obj=load("res://gear/"+n+".glb").instantiate()
  item.add_child(obj)
  if n=="pickaxe_old":
   var grip=obj.find_children("*","MeshInstance3D",true,false)[0].get_parent()
   grip.transform=Transform3D.IDENTITY
   obj.position.y=-.446
  if n=="carpenter_hammer":obj.scale.y=1.16
  if n=="crate_a":obj.scale=Vector3(.64,.94,.98);obj.position.y=-.16
  if n=="sack_open":obj.scale=Vector3(1.65,2.28,1.33);obj.position.y=-.155
  if n=="jug":obj.scale*=.74;obj.position.y=-.064
  if n=="timber":obj.scale*=Vector3.ONE;obj.position.y=-.035
  if motion=="GreatSword":obj.scale*=1.38;obj.position.y=-.08
  if n=="bearded_axe":obj.scale*=Vector3(1.28,1.85,1.4);obj.position.y=-.32
  if n=="bone_javelin":obj.scale*=1.24;obj.position.y=-.18
 place()
func part(p,size,c,angle=0.):
 var mesh=MeshInstance3D.new()
 mesh.mesh=BoxMesh.new()
 mesh.mesh.size=size
 mesh.position=p
 mesh.rotation.x=angle
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(c)
 mesh.material_override=m
 item.add_child(mesh)
func place():
 if pack:
  var dry=swim==null or swim.mix_in<.45
  pack.visible=appearance.get("pack",true) and dry and traveller and not lying and not loaded and kit not in ["tower_shield","bearded_axe","hand_axe","timber","crate_a","sack_open"]
  mantle.visible=appearance.get("cloak",true) and dry and traveller and not lying and not loaded and not seated and not sim
  if mantle.visible or pack.visible:
   var bone=skeleton.find_bone("spine_03")
   var delta=skeleton.get_bone_global_pose(bone)*skeleton.get_bone_global_rest(bone).affine_inverse()
   mantle.transform=delta
   var axe=appearance.get("axe",hero_id==0)
   var turn=Basis(Vector3.RIGHT,.22)*Basis(Vector3.BACK,-.69 if axe else .14)*Basis(Vector3.UP,PI)
   var size=.89 if axe else .39
   pack.transform=delta*Transform3D(turn.scaled(Vector3.ONE*size),Vector3(-.015,1.24,-.296 if axe else -.317))
 if not item:return
 var r=skeleton.get_bone_global_pose(right)
 var l=skeleton.get_bone_global_pose(left)
 var a=r*Vector3(-.038,.073,0)
 var b=l*Vector3(.038,.073,0)
 var dir=r.basis.z
 var edge=r.basis.y
 if kit=="saw":
  item.position=Vector3(-.11,a.y,a.z)
  return
 if kit=="steel":
  item.position=a
  item.rotation.x=.28+.57*(.5-.5*cos(TAU*player.current_animation_position/2.25))
  return
 if kit in ["timber","crate_a","sack_open"]:
  item.position=(a+b)*.5
  return
 if kit=="tower_shield":
  item.transform=Transform3D(Basis(Vector3.UP,PI),b+Vector3(0,-.06,.035))
  return
 if motion=="Forge":
  var f=player.current_animation_position/maxf(.01,player.current_animation_length)
  var swing=smoothstep(.31,.58,f)-smoothstep(.65,.94,f)
  dir=dir.lerp((Vector3(0,.938,.69)-a).normalized(),swing).normalized()
  edge=Vector3(0,-dir.z,dir.y)
 if motion in ["GreatSword","GreatAxe","Spear","Chop","Mine","Split"]:
  dir=(a-b).normalized() if motion=="GreatSword" else (b-a).normalized()
  a=(a+b)*.5
  if motion in ["Mine","Chop","Split"]:
   var f=player.current_animation_position/maxf(.01,player.current_animation_length)
   var strike=smoothstep(.36,.56,f)-smoothstep(.67,.87,f)
   var dst=Vector3(0,.86,.87) if motion=="Mine" else Vector3(0,.84,.87) if motion=="Split" else Vector3(0,.98,.87)
   dir=dir.lerp((dst-a).normalized(),strike*.68).normalized()
  edge=Vector3(0,-dir.z,dir.y)
 if kit=="linen":
  var amount=clampf((player.current_animation_position-.35)/2.35,0.,1.)
  for k in wraps.size():wraps[k].visible=amount*6.>=k+.5
  a=a.lerp(b,.38)
 var side=edge.cross(dir).normalized()
 if side.length_squared()>.9:item.transform=Transform3D(Basis(dir.cross(side),dir,side).orthonormalized(),a)
func play(n):
 if motion==n:return
 motion=n
 player.play(n,.14 if not n.begins_with("Fall") else 0.)
 if n in ["Walk","Idle","Sneak","Sprint","Carry"]:player.seek(offset*player.current_animation_length,true)
 if n=="Lower" or n=="Lift":equip(preload("res://trades.gd").CARGO[cargo])
 else:equip(ITEMS.get(n,""))
func act(n):
 if not player.has_animation(n) or sim:return
 cancel()
 play(n)
 timer=player.current_animation_length
func sit(flat=false):
 if timer>0 or sim:return
 if seated or lying:
  play("Stand" if lying else "Rise")
  lying=false
  seated=false
 else:
  loaded=false
  lying=flat
  seated=not flat
  play("Lie" if flat else "Sit")
 timer=player.current_animation_length
func fall(i):
 cancel()
 if i==4:
  sim=preload("res://rag.gd").new()
  add_child(sim)
  player.pause()
  sim.begin(skeleton)
 else:play(["FallFront","FallBack","FallSide","FallDrop"][i])
 timer=3.6
func cancel():
 if sim:
  sim.queue_free()
  sim=null
  skeleton.reset_bone_poses()
  motion=""
 timer=0.
 seated=false
 lying=false
 loaded=false
 motion=""
 equip("")
func animate(dt,moving,mounted,nearby,work=false):
 if mantle and traveller:
  var target=.64 if mounted else (.44 if moving else .0)
  cloak_lift=lerpf(cloak_lift,target,1.-exp(-dt*6.))
  var mat=mantle.mesh.surface_get_material(0)
  mat.set_shader_parameter("lift",cloak_lift)
  mat.set_shader_parameter("riding",mounted)
 visible=nearby
 player.active=nearby and not sim
 if (moving or mounted or work) and (timer>0 or seated or lying):cancel()
 if timer>0:
  timer-=dt
  if timer>0:return
  if not seated and not lying:cancel()
 if not nearby:return
 if mounted:play("Ride")
 elif work:play("Chop")
 elif lying:play("Lying")
 elif seated:play("Seated")
 elif loaded:
  if cargo=="Load":play("Carry" if moving else "HoldLog")
  else:play(cargo if moving else "Hold"+cargo)
 elif moving:play(["Walk","Sneak","Sprint"][mode])
 else:play("Crouch" if mode==1 else "Idle")
