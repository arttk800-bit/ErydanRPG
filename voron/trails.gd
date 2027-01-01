extends Node2D
# A moving snow mask in ground coordinates. Repaint only after steps or fading.
const BOOTS=["foot_l","foot_r"]
const HOOVES=["BN_L_Toe_042_0_end_091","BN_R_Toe_047_0_end_092","BN_L_Toe_2_055_0_end_096","BN_R_Toe_2_059_0_end_097"]
var stamps=[]
var prev={}
var feet={}
var decay=0.
var last_draw=-1.
var origin=Vector2.ZERO
var buffer
var world
var detail=MeshInstance3D.new()
const AREA=.512
const RES=1024
func setup(w):
 world=w
 # 12 terrain cells, 16 samples per cell. All boundary vertices share
 # the same coarse world lattice as the surrounding terrain.
 detail.mesh=w.map_grid
 detail.scale=Vector3(.09375,1.,.09375)
 detail.material_override=w.mat
 detail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 detail.custom_aabb=AABB(Vector3(-1,-18,-1),Vector3(2,128,2))
 detail.hide()
 w.vp.add_child(detail)
 buffer=SubViewport.new()
 buffer.size=Vector2i(RES,RES)
 buffer.transparent_bg=true
 buffer.disable_3d=true
 buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED
 w.add_child(buffer)
 buffer.add_child(self)
 w.mat.set_shader_parameter("prints",buffer.get_texture())
func step(dt):
 var w=world.weather
 var mode=world.options.values.prints
 var center3=world.link.shown[world.link.mine].snapped(Vector2.ONE/128.)
 detail.visible=mode==2 and world.follow.active and w.accumulation and w.cover>.05
 if detail.visible:
  detail.position=Vector3(center3.x,0.,center3.y)
  world.mat.set_shader_parameter("patch_center",center3)
 world.mat.set_shader_parameter("use_detail",detail.visible)
 if mode==0 or not w.accumulation or w.cover<.05:
  if stamps or prev:
   stamps.clear();prev.clear();feet.clear()
   world.mat.set_shader_parameter("traces",false)
  return
 var v=world.link.valley
 decay+=dt*(.021+.057*w.snow+.085*w.gale)
 var dirty=false
 while stamps and stamps[0][2]+1.<decay:
  stamps.pop_front()
  dirty=true
 for a in v.people+v.npcs:
  var id=v.people.find(a)
  var mount=id>=0 and world.link.rider[id]
  var body=v.horses[id] if mount else a
  var p=Vector2(body.position.x,body.position.z)
  var moved=p.distance_to(prev.get(a,p))
  prev[a]=p
  if world.shore.depth(p)>.02 or moved>.04 or not body.visible or p.distance_to(world.focus)>.32 or v.room(p)>=0 or v.shop_at(p)>=0:
   feet.erase(a)
   continue
  if moved<.000015:
   feet.erase(a)
   continue
  if not feet.has(a) or feet[a].mount!=mount:
   var ids=[]
   for n in (HOOVES if mount else BOOTS):
    var bone=body.skeleton.find_bone(n)
    if bone>=0:ids.append(bone)
   feet[a]={"mount":mount,"ids":ids,"lift":{}}
  var state=feet[a]
  var sk=body.skeleton
  for bone in state.ids:
   var tip=sk.global_transform*sk.get_bone_global_pose(bone).origin
   var height=(body.global_transform.affine_inverse()*tip).y*absf(body.global_basis.get_scale().y)*100.
   # Hysteresis prevents stamping repeatedly while a foot stays planted.
   var low=.053 if mount else .12
   var armed=state.lift.get(bone,false)
   if height>low+.025:state.lift[bone]=true
   if not armed or height>low:continue
   state.lift[bone]=false
   var forward=-body.global_basis.z.normalized()
   var dir=Vector2(forward.x,forward.z).normalized()
   var at=Vector2(tip.x,tip.z)+dir*(-.00045 if mount else .00055)
   if world.climate.shelter(at).r>.05:continue
   stamps.append([at,dir.angle(),decay,mount])
   if stamps.size()>384:stamps.pop_front()
   dirty=true
 var center=world.focus.snapped(Vector2(.06,.06))
 if center!=origin:
  origin=center
  dirty=true
 if dirty or (stamps and decay-last_draw>.034):
  last_draw=decay
  world.mat.set_shader_parameter("traces",not stamps.is_empty())
  world.mat.set_shader_parameter("track_origin",origin)
  buffer.render_target_update_mode=SubViewport.UPDATE_ONCE
  queue_redraw()
func _draw():
 for mark in stamps:
  var pt=(mark[0]-origin)*(RES/AREA)+Vector2(512,512)
  if pt.x<0 or pt.y<0 or pt.x>1024 or pt.y>1024:continue
  draw_set_transform(pt,mark[1])
  var color=Color(1,1,1,clampf(1.-(decay-mark[2]),0,1))
  if mark[3]:draw_arc(Vector2.ZERO,1.72,-2.22,2.22,10,color,1.35,true)
  else:
   draw_rect(Rect2(-3,-1.25,2,2.5),color)
   draw_rect(Rect2(.01,-1.33,1.77,2.66),color)
   draw_circle(Vector2(1.78,0),1.39,color,true,-1,true)
 draw_set_transform(Vector2.ZERO)
