extends Node3D
const GUARD=preload("res://assets/guard.glb")
const HUNTER=preload("res://assets/hunter.glb")
var bow=false
var hp=100.0
var stamina=100.0
var pos=Vector2.ZERO
var vel=Vector2.ZERO
var dir=Vector2.RIGHT
var wish=Vector2.ZERO
var aim=Vector2.RIGHT
var state="free"
var clock=0.0
var cooldown=0.0
var spent=0.0
var hurt=0.0
var charge=0.0
var ability=0.0
var resolved=false
var block=false
var ai_timer=0.0
var plan=0
var sign_side=1.0
var model:Node3D
var bones:Skeleton3D
var player:AnimationPlayer
var old_tip=Vector3.ZERO
var old_hand=Vector3.ZERO
var strings=[]
var air=0.0
var lift=0.0
var pain=0.0

func setup(ranged,p):
 bow=ranged
 pos=p
 model=(HUNTER if bow else GUARD).instantiate()
 add_child(model)
 bones=model.find_children("*","Skeleton3D")[0]
 player=model.find_children("*","AnimationPlayer")[0]
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 for clip in ["rest","run"]:
  player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
 player.play("rest")
 player.advance(0)
 if bow:
  for i in 2:
   var line=MeshInstance3D.new()
   line.mesh=CylinderMesh.new()
   line.mesh.top_radius=.009
   line.mesh.bottom_radius=.009
   line.mesh.radial_segments=5
   line.mesh.height=1.0
   var mat=StandardMaterial3D.new()
   mat.albedo_color=Color("dfd0a6")
   line.material_override=mat
   add_child(line)
   strings.append(line)

func enter(action):
 state=action
 clock=0
 resolved=false
 if state=="wind":
  charge=0
  old_tip=Vector3.ZERO


func pay(cost):
 stamina=maxf(0,stamina-cost)
 spent=.72

func begin():
 if state=="free" and cooldown<=0 and stamina>=16:
  enter("wind")
  pay(7)

func release():
 if state!="wind":return
 if bow and charge<.23:
  enter("free")
  return
 pay(9+charge*6)
 enter("strike")

func skill():
 if state not in ["free","guard"] or ability>0 or stamina<26:return
 pay(26)
 ability=5.5 if bow else 6.0
 enter("evade" if bow else "bash")
 vel=dir*(-7.8 if bow else 6.8)

func react(time,impulse):
 if hp<=0:return
 vel=impulse
 pain=time
 enter("hurt")

func move_tick(dt):
 clock+=dt
 cooldown-=dt
 spent-=dt
 hurt-=dt
 ability-=dt
 ai_timer-=dt
 if hp<=0:
  vel=vel.move_toward(Vector2.ZERO,dt*9)
  return
 if spent<=0 and state=="free":stamina=minf(100,stamina+24*dt)
 if state=="hurt" and clock>=pain:enter("free")
 if state in ["evade","bash"] and clock>=.34:enter("free")
 if state=="guard":
  pay(dt*(9 if bow else 5))
  if not block or stamina<1:enter("free")
 if block and state=="free" and stamina>=5:enter("guard")
 if state=="wind":
  charge=minf(1,clock/(.93 if bow else .56))
  pay(dt*5)
  if stamina<=0:release()
 if state=="strike" and clock>=(.63 if bow else .84):
  cooldown=.14
  enter("free")
 if state not in ["strike","bash","evade","hurt"]:
  dir=dir.rotated(clampf(dir.angle_to(aim),-dt*10,dt*10)).normalized()
 var speed=3.65 if bow else 3.36
 if state=="guard":speed*=.55
 if state=="wind":speed*=.4
 if wish.dot(dir)<-.1:speed*=.77
 if state in ["strike","hurt","bash","evade"]:
  if state=="strike" and not bow and clock<.25:
   vel=dir*(.55+charge*1.35)
  else:vel=vel.move_toward(Vector2.ZERO,dt*(10 if state in ["evade","bash"] else 17))
 else:vel=vel.move_toward(wish*speed,dt*17)

func socket(n):
 return bones.global_transform*bones.get_bone_global_pose(bones.find_bone(n))

func pose(dt):
 position=Vector3(pos.x,0,pos.y)
 rotation.y=atan2(dir.x,dir.y)
 var clip="rest"
 var phase=-1.0
 var rate=1.0
 if hp<=0:
  clip="fall"
  phase=minf(1,clock/1.05)
 elif state=="wind":
  clip="attack"
  phase=charge*(.425 if bow else .29)
 elif state=="strike":
  clip="attack"
  phase=lerpf(charge*(.425 if bow else .29),1,minf(1,clock/(.63 if bow else .84)))
  if bow:phase=lerpf(.43,1,minf(1,clock/.63))
 elif vel.length()>.28 and state not in ["hurt","guard","bash"]:
  clip="run"
  rate=clampf(vel.length()/3.6,.38,1.3)*(-1 if vel.dot(dir)<-.15 else 1)
 if player.current_animation!=clip:player.play(clip,.065)
 player.advance(dt*rate)
 if phase>=0:player.seek(phase*player.current_animation_length,true)
 lift=move_toward(lift,1.0 if state in ["guard","bash"] and hp>0 else 0.0,dt*9)
 if lift>0:
  var arm=bones.find_bone("arm_L")
  var parent=bones.get_bone_global_pose(bones.get_bone_parent(arm)).basis
  var axis=parent.inverse()*Vector3.LEFT
  bones.set_bone_pose_rotation(arm,Quaternion(axis.normalized(),lift*(.29 if not bow else .43))*bones.get_bone_pose_rotation(arm))
 bones.force_update_all_bone_transforms()
 var tilt=0.0
 if state=="hurt":tilt=-.23*sin(PI*clock/pain)
 if state=="bash":tilt=.20*sin(PI*clock/.34)
 if state=="guard":tilt=.13
 model.rotation.x=lerpf(model.rotation.x,tilt,minf(1,dt*20))
 model.position.z=-sin(model.rotation.x)*.82
 model.position.y=.17*sin(PI*clock/.34) if state=="evade" else 0
 if bow:
  var grip=socket("prop-weapon_bow")
  var mid=grip*Vector3(0,0,-.22)
  if state=="wind":mid=mid.lerp(socket("hand_R").origin,charge)
  for i in 2:
   var end=grip*Vector3(0,.74 if i else -.74,-.22)
   var up=(mid-end).normalized()
   var axis=up.cross(Vector3.RIGHT if absf(up.x)<.9 else Vector3.FORWARD).normalized()
   strings[i].global_transform=Transform3D(Basis(axis,mid-end,axis.cross(up)),(end+mid)/2)
