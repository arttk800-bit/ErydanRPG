extends Node3D
const IDLE="Skeleton|1 Ilde"
const WALK="Skeleton|Walk"
const TROT="Trot"
const GALLOP="Skeleton|Gallop"
var speed=0.
var effort=0.
var gait=0.
var player:AnimationPlayer
var skeleton:Skeleton3D
var anchor:int
var rig:Node3D
var motion=""
var seat=Vector3(0,.0081,0)

# Shift hind limbs earlier in the walk cycle to pair diagonal hoof strikes.
func trot_from(walk:Animation):
 var trot=walk.duplicate()
 for i in walk.get_track_count():
  var bone=str(walk.track_get_path(i)).get_slice(":",1)
  if not ("Thing" in bone or "Calf" in bone or "HorseLink" in bone or "Foot" in bone or "Toe_2" in bone):continue
  for j in walk.track_get_key_count(i):
   var t=fposmod(walk.track_get_key_time(i,j)+walk.length*.25,walk.length)
   match walk.track_get_type(i):
    Animation.TYPE_ROTATION_3D:trot.track_set_key_value(i,j,walk.rotation_track_interpolate(i,t))
    Animation.TYPE_POSITION_3D:trot.track_set_key_value(i,j,walk.position_track_interpolate(i,t))
    Animation.TYPE_SCALE_3D:trot.track_set_key_value(i,j,walk.scale_track_interpolate(i,t))
 return trot

func horse(id):
 rig=preload("res://horse.glb").instantiate()
 add_child(rig)
 rig.rotation.y=PI
 rig.scale=Vector3.ONE*.1
 player=rig.find_children("*","AnimationPlayer",true,false)[0]
 skeleton=rig.find_children("*","Skeleton3D",true,false)[0]
 anchor=skeleton.find_bone("BN_Spine_02_04_04")
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var lib=player.get_animation_library("")
 if not lib.has_animation(TROT):lib.add_animation(TROT,trot_from(player.get_animation(WALK)))
 for key in [IDLE,WALK,TROT,GALLOP]:player.get_animation(key).loop_mode=Animation.LOOP_LINEAR
 for mesh in rig.find_children("*","MeshInstance3D",true,false):
  mesh.extra_cull_margin=.025
  var mat=mesh.mesh.surface_get_material(0).duplicate()
  mat.metallic=0.
  mat.roughness=maxf(.68,mat.roughness)
  if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA and "Hair" in mat.resource_name:
   mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
   mat.alpha_scissor_threshold=.38
  mesh.material_override=mat
 stride(0.,0.)
 player.seek(id*2.4,true)

func stride(dt,distance):
 speed=lerpf(speed,clampf(distance/maxf(dt,.001),0.,11.),1.-exp(-dt*9.))
 effort=smoothstep(.07,2.,speed)
 var next=IDLE
 if speed>(.12 if motion!=IDLE else .22):next=WALK
 if speed>(2.65 if motion==TROT else 3.):next=TROT
 if speed>(5.75 if motion==GALLOP else 6.25):next=GALLOP
 if next!=motion:
  var resume=motion!="" and motion!=IDLE and next!=IDLE
  player.play(next,.18)
  if resume:player.seek(gait/TAU*player.get_animation(next).length)
  motion=next
 var cadence=1.
 match motion:
  WALK:cadence=clampf(speed/1.86,.52,1.48)
  TROT:cadence=clampf(speed/2.18,1.38,2.26)
  GALLOP:cadence=clampf(speed/5.55,1.14,2.)
 player.speed_scale=cadence
 player.advance(dt)
 gait=TAU*player.current_animation_position/player.current_animation_length
 var spine=skeleton.global_transform*skeleton.get_bone_global_pose(anchor).origin
 seat=spine-global_position+basis.orthonormalized()*Vector3(0,-.0066,.0025)
