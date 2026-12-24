extends Node
const Terrain=preload("res://relief.gd")
const PRESETS=[
 [Vector2(7,-12),107.,.06,20.],
 [Vector2(-7,-77),70.,-.74,19.],
 [Vector2(16,123),70.,2.8,33.],
 [Vector2(0,-11),527.,0.,81.]
]
const CFG="user://atlas.cfg"
const GOLD=Color("f1ce94")
const PAPER=Color("f4f0e2")
const DARK=Color("101c20e4")
var terrain=Terrain.new()
var camera=Camera3D.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var hud=Control.new()
var prefs={"quality":1,"motion":true,"shadows":true,"fps":false,"time":0}
var focus=Vector2.ZERO
var yaw=0.0
var pitch=40.
var distance=82.
var goal=Vector2.ZERO
var heading=0.
var tilt=40.
var zoom=82.
var fingers={}
var anchor=Vector2.ZERO
var buttons=[]
var grabbed=-100
var loading=true
var progress=0.
var settings=false
var idle=0.
var hint=8.
var clean=false
var lift=0.
var active=0
var capture=false
var ui_preview=false
var test=false

func _ready():
 get_tree().quit_on_go_back=false
 var args=OS.get_cmdline_user_args()
 capture=OS.has_feature("editor") and "--frames" in args
 ui_preview="--ui" in args
 test=OS.has_feature("editor") and "--check-map" in args
 var cfg=ConfigFile.new()
 if cfg.load(CFG)==OK:
  for k in prefs:prefs[k]=cfg.get_value("graphics",k,prefs[k])
 add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.draw.connect(paint)
 hud.resized.connect(hud.queue_redraw)
 await get_tree().process_frame
 add_child(terrain)
 terrain.prepare()
 progress=.12
 var we=WorldEnvironment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 env.sky.sky_material=terrain.sky_mat
 env.sky.radiance_size=Sky.RADIANCE_SIZE_32
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("b1c8e3")
 env.ambient_light_energy=.64
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.fog_enabled=true
 env.fog_light_color=Color("a6bbc5")
 env.fog_light_energy=1.0
 env.fog_sky_affect=.1
 env.fog_sun_scatter=.07
 we.environment=env
 add_child(we)
 add_child(sun)
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.shadow_bias=.046
 sun.shadow_normal_bias=1.55
 sun.shadow_blur=1.15
 add_child(camera)
 camera.current=true
 camera.fov=49
 camera.far=1200
 camera.near=.23
 preset(0,true)
 camera_step(1)
 for i in 64:
  terrain.chunk(i%8*64,int(i/8)*64)
  progress=.12+.88*(i+1)/64.
  if i%5==4:await get_tree().process_frame
 graphics()
 print("ATLAS_READY ",terrain.tiles.size()," tiles, ",terrain.total," instances")
 loading=false
 if capture:call_deferred("frames")
 if test:call_deferred("checks")

func graphics():
 var q=prefs.quality
 get_viewport().scaling_3d_scale=[.59,.78,1.][q]
 Engine.max_fps=[30,45,60][q]
 get_viewport().msaa_3d=Viewport.MSAA_2X if q==2 else Viewport.MSAA_DISABLED
 terrain.quality(q)
 sun.shadow_enabled=prefs.shadows
 sun.rotation_degrees=[Vector3(-41,-58,0),Vector3(-18,65,0),Vector3(-29,133,0)][prefs.time]
 sun.light_color=[Color("ffe5b9"),Color("ffaf68"),Color("acc9ff")][prefs.time]
 sun.light_energy=[1.31,1.28,.66][prefs.time]
 env.ambient_light_energy=[.45,.42,.29][prefs.time]
 env.fog_light_color=[Color("a6bbc5"),Color("ce9a75"),Color("526783")][prefs.time]
 terrain.water.set_shader_parameter("sunlight",sun.global_basis.z)
 terrain.leaves.set_shader_parameter("wind",1. if prefs.motion else 0.)
 for m in [terrain.water,terrain.ground,terrain.sky_mat]:
  m.set_shader_parameter("wind",1. if prefs.motion else 0.)
  m.set_shader_parameter("hour",prefs.time)
 var cfg=ConfigFile.new()
 for k in prefs:cfg.set_value("graphics",k,prefs[k])
 cfg.save(CFG)

func preset(index,instant=false):
 active=index
 goal=PRESETS[index][0]
 zoom=PRESETS[index][1]
 heading=PRESETS[index][2]
 tilt=PRESETS[index][3]
 if instant:
  focus=goal
  distance=zoom
  yaw=heading
  pitch=tilt
  lift=0.

func camera_step(dt):
 var w=1.-exp(-dt*(12. if not fingers.is_empty() else 6.))
 focus=focus.lerp(goal,w)
 distance=lerpf(distance,zoom,w)
 yaw=lerp_angle(yaw,heading,w)
 pitch=lerpf(pitch,tilt,w)
 var angle=deg_to_rad(pitch)
 var dir=Vector2(sin(yaw),cos(yaw))
 var center=Vector3(focus.x,maxf(0,terrain.altitude(focus.x,focus.y))+.6,focus.y)
 var radius=cos(angle)*distance
 var high=sin(angle)*distance
 var extra=0.
 for j in range(1,49):
  var t=j/48.
  var p=focus+dir*radius*t
  var clearance=terrain.altitude(p.x,p.y)+.38+1.6*t
  extra=maxf(extra,(clearance-center.y)/t-high)
 lift=maxf(extra,lerpf(lift,extra,minf(1,dt*4.3)))
 camera.position=center+Vector3(dir.x*radius,high+lift,dir.y*radius)
 camera.look_at(center)
 env.fog_density=.46/maxf(204.,distance*2.48+136.)
 sun.directional_shadow_max_distance=minf(445.,distance*1.72+45.)
 sun.shadow_enabled=prefs.shadows and distance<285.

func _process(dt):
 if not loading:
  if not settings:camera_step(minf(.1,dt))
  hint=maxf(0,hint-dt)
  idle+=dt
 if loading or hint>0 or idle>.25:
  idle=0
  hud.queue_redraw()

func _notification(what):
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  fingers.clear()
  grabbed=-100
 if what==NOTIFICATION_WM_GO_BACK_REQUEST:
  if settings:settings=false
  elif clean:clean=false
  else:settings=true
  hud.queue_redraw()

func press(id,p,on):
 if loading:return
 if on:
  if fingers.is_empty() and grabbed==-100:
   for b in buttons:
    if b[0].has_point(p):
     grabbed=id
     anchor=p
     return
  if not settings and grabbed==-100 and fingers.size()<2:
   fingers[id]=p
 else:
  fingers.erase(id)
  if id==grabbed:
   grabbed=-100
   for b in buttons:
    if b[0].has_point(p) and p.distance_to(anchor)<30:
     command(b[1])
     return

func drag(id,p):
 if not fingers.has(id):return
 var prev=fingers[id]
 fingers[id]=p
 var delta=p-prev
 var height=hud.size.y
 if fingers.size()==1:
  var right=Vector2(cos(heading),-sin(heading))
  var down=Vector2(sin(heading),cos(heading))
  var units=2.*(distance+lift*.43)*tan(deg_to_rad(camera.fov*.5))/height
  goal-=(delta.x*right+delta.y*down/sin(deg_to_rad(tilt)))*units
  goal=goal.clamp(Vector2(-222,-220),Vector2(222,221))
 else:
  var other=fingers.values()[1] if fingers.keys()[0]==id else fingers.values()[0]
  var a=prev-other
  var b=p-other
  if minf(a.length(),b.length())>38:
   zoom=clampf(zoom*a.length()/b.length(),8.,542.)
   heading=wrapf(heading+a.angle_to(b),-PI,PI)
   tilt=clampf(tilt+delta.y*47./height,19.,82.)
 if delta.length()>.3:
  active=-1
  hint=0
  hud.queue_redraw()

func _input(e):
 if e is InputEventScreenTouch:
  if e.canceled:
   fingers.erase(e.index)
   if grabbed==e.index:grabbed=-100
  else:press(e.index,e.position,e.pressed)
 elif e is InputEventScreenDrag:drag(e.index,e.position)
 elif e is InputEventMouseButton and e.device!=-1:
  if e.button_index==MOUSE_BUTTON_LEFT:press(-1,e.position,e.pressed)
  elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   zoom=clampf(zoom*(.86 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.16),8.,542.)
 elif e is InputEventMouseMotion and e.device!=-1:
  if e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
   heading+=e.relative.x*.006
   tilt=clampf(tilt+e.relative.y*.16,19.,82.)
  else:drag(-1,e.position)
 elif e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
  settings=not settings
  hud.queue_redraw()

func command(id):
 match id:
  "settings":settings=not settings
  "hide":clean=not clean
  "quit":get_tree().quit()
  "guide":
   settings=false
   hint=12
  "quality","time":
   prefs[id]=(prefs[id]+1)%3
   graphics()
  "shadows","motion","fps":
   prefs[id]=not prefs[id]
   graphics()
  _:preset(id)
 hud.queue_redraw()

func label(s,p,sz=23,col=PAPER):
 var f=ThemeDB.fallback_font
 var base=(p+Vector2(-f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5,sz*.34)).round()
 hud.draw_string_outline(f,base,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color("00000091"))
 hud.draw_string(f,base,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func button(s,p,w,id,chosen=false):
 var rect=Rect2(p-Vector2(w*.5,32),Vector2(w,64))
 hud.draw_rect(rect,Color("28443ff1") if chosen else DARK)
 hud.draw_rect(rect,GOLD if chosen else Color("968568b9"),false,1.5)
 label(s,p,22,GOLD if chosen else PAPER)
 buttons.append([rect,id])

func paint():
 buttons.clear()
 var m=hud.size*.5
 var w=hud.size.x
 var h=hud.size.y
 if loading:
  hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color("101b20"))
  label("Э Й Р Д А Н",m-Vector2(0,48),40,GOLD)
  label("Долина Ирмы",m+Vector2(0,10),23)
  hud.draw_rect(Rect2(m+Vector2(-170,57),Vector2(340,3)),Color("504c3c"))
  hud.draw_rect(Rect2(m+Vector2(-170,57),Vector2(340*progress,3)),GOLD)
  return
 if capture and not ui_preview:return
 if settings:
  hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color("0910148e"))
  var r=Rect2(m-Vector2(370,317),Vector2(740,634))
  hud.draw_rect(r,Color("111b1efc"))
  hud.draw_rect(r,GOLD,false,1.5)
  label("Настройки карты",m-Vector2(0,257),34,GOLD)
  for i in 5:
   var y=-173+i*76
   label(["Детализация","Время суток","Тени","Ветер и волны","Счётчик FPS"][i],m+Vector2(-155,y))
   button([["Низкая","Средняя","Высокая"][prefs.quality],["День","Закат","Сумерки"][prefs.time],"Вкл." if prefs.shadows else "Выкл.","Вкл." if prefs.motion else "Выкл.","Вкл." if prefs.fps else "Выкл."][i],m+Vector2(164,y),279,["quality","time","shadows","motion","fps"][i])
  button("Управление",m+Vector2(-220,244),199,"guide")
  button("Выйти",m+Vector2(0,244),196,"quit")
  button("К карте",m+Vector2(220,244),199,"settings",true)
  return
 if clean:
  var rect=Rect2(w-113,23,69,67)
  hud.draw_circle(rect.get_center(),14,Color("111a1ba1"))
  hud.draw_arc(rect.get_center(),10,0,TAU,36,GOLD,2)
  buttons.append([rect,"hide"])
  return
 button("Скрыть",Vector2(w-313,57),145,"hide")
 button("Настройки",Vector2(w-137,57),180,"settings")
 var center=Vector2(85,77)
 hud.draw_circle(center,40,DARK)
 hud.draw_arc(center,39,0,TAU,60,GOLD,1.5)
 var north=Vector2(sin(yaw),-cos(yaw))
 hud.draw_colored_polygon([center+north*24,center+north.orthogonal()*7,center-north.orthogonal()*7],GOLD)
 hud.draw_colored_polygon([center-north*24,center+north.orthogonal()*7,center-north.orthogonal()*7],PAPER)
 label("С",center+north*51,18,GOLD)
 if prefs.fps:label(str(Engine.get_frames_per_second())+" FPS",Vector2(203,77),24)
 for j in 4:
  button(["Долина","Озеро","Побережье","Обзор"][j],Vector2(m.x+(j-1.5)*194,h-58),181,j,j==active)
 if hint>0:
  var r=Rect2(m.x-542,h-173,1084,60)
  hud.draw_rect(r,DARK)
  label("Один палец — сдвиг карты. Два — масштаб и поворот. Веди оба вверх или вниз для наклона.",r.get_center(),21)

func frames():
 for i in ([0,1] if ui_preview else [0,1,2,3]):
  if ui_preview:
   hint=6
   settings=i==1
   hud.queue_redraw()
  preset(i,true)
  camera_step(1)
  for j in 3:await get_tree().process_frame
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(OS.get_environment("ATLAS_OUTPUT")+"/view"+str(i+int(ui_preview)*4)+".png")
 get_tree().quit()

func checks():
 var bad=0
 var rng=RandomNumberGenerator.new()
 rng.seed=83
 for i in 500:
  focus=Vector2(rng.randf_range(-220,220),rng.randf_range(-220,220))
  goal=focus
  heading=rng.randf_range(-PI,PI)
  tilt=rng.randf_range(19,82)
  zoom=rng.randf_range(8,542)
  lift=0
  camera_step(3.)
  var p=camera.position
  if p.y<maxf(0,terrain.altitude(p.x,p.z))+.22 or not p.is_finite():bad+=1
 preset(0,true)
 camera_step(1.)
 press(1,Vector2(350,350),true)
 drag(1,Vector2(416,350))
 if goal.x>=focus.x:bad+=1
 press(2,Vector2(610,350),true)
 drag(2,Vector2(695,373))
 if zoom>=distance or heading==yaw or tilt==pitch:bad+=1
 press(2,Vector2.ZERO,false)
 press(1,Vector2.ZERO,false)
 print("CAMERA_FAILURES ",bad)
 get_tree().quit(1 if bad else 0)
