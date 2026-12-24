extends Node
const Terrain=preload("res://relief.gd")
const PRESETS=[
 [Vector2(7,-12),107.,.06,20.],
 [Vector2(-7,-77),70.,-.74,19.],
 [Vector2(16,123),70.,2.8,33.],
 [Vector2(0,-11),527.,0.,81.],
 [Terrain.SITES[0],29.,.29,43.],
 [Vector2(38,18),15.,-.45,41.]
]
var saves_open=false
var records=[]
var confirmation=""
var message=""
var build_id=ProjectSettings.get_setting("application/config/version")
const GOLD=Color("f1ce94")
const PAPER=Color("f4f0e2")
const DARK=Color("101c20e4")
var terrain=Terrain.new()
var camera=Camera3D.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var hud=Control.new()
const Place=preload("res://settlement.gd")
const NAMES=["Ирмград","Златое"]
const CAPS=[30,45,60,90,120]
var world=preload("res://lands.gd").new()
var selected=-1
var page=0
var blueprint=-2
var fabric=2
var annex=-1
var span=3
var raid=false
var plot=Vector2.INF
var turn=0
var issue=""
var hover=-1
var ghost
var shop=-1
var note=""
var tap=-100
var tap_start=Vector2.ZERO
var pixel=ColorRect.new()
var company=preload("res://company.gd").new()
var follow=false
var prefs={"hours":9.5,"date":1,"period":0,"wood":0,"flour":0,"pixel":false,"camp":Vector2(-11,10),"cap":2,"coins":20,"grain":0,"quality":1,"motion":true,"shadows":true,"fps":false,"time":0}
var focus=Vector2.ZERO
var yaw=0.0
var pitch=40.
var distance=82.
var goal=Vector2.ZERO
var heading=0.
var tilt=40.
var meadow=preload("res://meadow.gd").new()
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
var elevation=0.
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
 # An explicit Load transfers one verified snapshot to a fresh scene.
 var cfg=ConfigFile.new()
 var tracks=PackedByteArray()
 if get_tree().has_meta("load_snapshot"):
  var snapshot=get_tree().get_meta("load_snapshot")
  get_tree().remove_meta("load_snapshot")
  if not test and not capture and snapshot.build==build_id:
   cfg=snapshot.cfg
   tracks=snapshot.tracks
   for k in prefs:prefs[k]=cfg.get_value("graphics",k,prefs[k])
 pixel.material=ShaderMaterial.new()
 pixel.material.shader=preload("res://pixel.gdshader")
 pixel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(pixel)
 pixel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.draw.connect(paint)
 hud.resized.connect(hud.queue_redraw)
 await get_tree().process_frame
 add_child(terrain)
 terrain.prepare()
 # Ease the ledge around the original village before building the navigation grid.
 var terrace={}
 for x in range(30,50):
  for z in range(4,33):
   var weight=(1.-smoothstep(4.35,8. if x<38 else 12.,absf(x-38.)))*(1.-smoothstep(6.7,14.,absf(z-18.)))
   if weight>.001:
    var h=terrain.altitude(x,z)
    terrace[Vector2i(x,z)]=lerpf(h,6.65+.058*(x-38)+.036*(z-18),weight*.966)
 terrain.revise(terrace,false,false)
 terrain.edits.clear()
 if not test and not capture:
  terrain.trenches=cfg.get_value("world","trenches",{})
  terrain.revise(cfg.get_value("world","edits",{}),false,false)
  parcels=cfg.get_value("world","parcels",[])
  world.works=cfg.get_value("world","works",[])
  world.earth=cfg.get_value("world","earth",{})
 terrain.add_child(company)
 company.setup(terrain)
 company.pace=cfg.get_value("party","pace",0)
 company.formation=cfg.get_value("party","formation",0)
 terrain.add_child(world)
 var data=[]
 if not test and not capture:
  data=cfg.get_value("world","lots",[])
  world.stored=cfg.get_value("world","stored",{})
  world.claims=cfg.get_value("world","claims",{})
 world.setup(terrain,company,data,tracks)
 terrain.add_child(meadow)
 meadow.setup(world)
 if not test and not capture and company.available(Vector2i(prefs.camp.round())):
  company.point=prefs.camp
  company.pose(0.)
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
 for i in 4:
  var lamp=OmniLight3D.new()
  lamp.shadow_enabled=false
  lamp.omni_range=2.15
  lamp.light_color=Color("ffab5e")
  lamp.visible=false
  add_child(lamp)
  lamps.append(lamp)
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.shadow_bias=.12
 sun.shadow_normal_bias=1.55
 sun.shadow_blur=1.15
 add_child(camera)
 camera.current=true
 camera.fov=49
 camera.far=1200
 camera.near=.065
 preset(0 if test or capture else 5,true)
 if cfg.has_section_key("world","view"):
  var view=cfg.get_value("world","view")
  focus=view[0]
  goal=focus
  zoom=view[1]
  distance=zoom
  pitch=view[2]
  tilt=pitch
  heading=view[3]
  yaw=heading
  active=-1
 camera_step(1)
 for i in 64:
  terrain.chunk(i%8*64,int(i/8)*64)
  progress=.12+.88*(i+1)/64.
  if i%5==4:await get_tree().process_frame
 terrain.clear_area(terrain.edits)
 var lane={}
 for x in range(35,42):
  for z in range(12,24):
   if terrain.altitude(x,z)<7.8:lane[Vector2i(x,z)]=true
 terrain.clear_area(lane)
 for i in world.lots.size():world.clear_trees(i)
 graphics()
 print("ATLAS_READY ",terrain.tiles.size()," tiles, ",terrain.total," instances")
 loading=false
 if capture:call_deferred("frames")
 if test:call_deferred("checks")

func graphics():
 pixel.visible=prefs.pixel
 var q=prefs.quality
 get_viewport().scaling_3d_scale=[.59,.78,1.][q]
 Engine.max_fps=CAPS[prefs.cap]
 get_viewport().msaa_3d=Viewport.MSAA_2X if q==2 else Viewport.MSAA_DISABLED
 terrain.quality(q)
 sun.shadow_enabled=prefs.shadows
 illuminate()
 terrain.leaves.set_shader_parameter("wind",1. if prefs.motion else 0.)
 for m in [terrain.water,terrain.ground,terrain.sky_mat]:
  m.set_shader_parameter("wind",1. if prefs.motion else 0.)


func snapshot_config():
 prefs.camp=company.point
 var cfg=ConfigFile.new()
 for k in prefs:cfg.set_value("graphics",k,prefs[k])
 cfg.set_value("world","lots",world.lots)
 cfg.set_value("world","stored",world.stored)
 cfg.set_value("world","claims",world.claims)
 cfg.set_value("world","parcels",parcels)
 cfg.set_value("world","works",world.works)
 cfg.set_value("world","earth",world.earth)
 cfg.set_value("world","edits",terrain.edits)
 cfg.set_value("world","trenches",terrain.trenches)
 cfg.set_value("world","view",[focus,distance,pitch,yaw])
 cfg.set_value("party","pace",company.pace)
 cfg.set_value("party","formation",company.formation)
 return cfg

func slot_path(i):
 return "user://atlas_%s_%d.sav"%[build_id,i+1]

func read_record(path,header_only=false):
 if not FileAccess.file_exists(path):return {}
 var file=FileAccess.open_compressed(path,FileAccess.READ)
 if not file:return {}
 var info=file.get_var(false)
 if not (info is Dictionary) or info.get("build","")!=build_id or not info.has("summary"):return {}
 if header_only:return info
 var data=file.get_var(false)
 if not (data is Dictionary) or not (data.get("tracks") is PackedByteArray) or data.tracks.size()!=1048576:return {}
 var cfg=ConfigFile.new()
 if cfg.parse(data.get("state",""))!=OK:return {}
 var lots=cfg.get_value("world","lots",[])
 if lots.size()<1 or cfg.get_value("world","works",[]).size()!=lots.size():return {}
 return {"cfg":cfg,"tracks":data.tracks,"build":build_id}

func write_record(path):
 var tmp=path+".tmp"
 var file=FileAccess.open_compressed(tmp,FileAccess.WRITE)
 if not file:return false
 file.store_var({"build":build_id,"summary":"День %d · %s · %d мон."%[prefs.date,clock_text(),prefs.coins]})
 file.store_var({"state":snapshot_config().encode_to_text(),"tracks":world.wear.get_data()})
 file.close()
 if read_record(tmp).is_empty():return false
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(path))==OK

func open_saves():
 saves_open=true
 settings=true
 confirmation=""
 message="При запуске открывается чистая карта. Сохраняй игру вручную."
 records.clear()
 for i in 3:records.append(read_record(slot_path(i),true))

func save_action(action):
 var i=int(action.right(1))
 var path=slot_path(i)
 var writing=action.begins_with("write")
 if (not writing or FileAccess.file_exists(path)) and confirmation!=action:
  confirmation=action
  message=("Заменить запись %d? " % (i+1) if writing else "Текущий мир будет закрыт. ")+"Нажми ещё раз."
  return
 confirmation=""
 if writing:
  var ok=write_record(path)
  open_saves()
  message="Игра сохранена в слот %d."%(i+1) if ok else "Не удалось записать игру."
 else:
  var record=read_record(path)
  if record.is_empty():
   message="Запись недоступна. Текущий мир сохранён на экране."
   return
  get_tree().set_meta("load_snapshot",record)
  loading=true
  get_tree().call_deferred("reload_current_scene")

func save_panel(m):
 hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color("0910149e"))
 var r=Rect2(m-Vector2(456,304),Vector2(912,608))
 hud.draw_rect(r,Color("111b1efc"))
 hud.draw_rect(r,GOLD,false,1.5)
 label("Сохранения   ·   "+build_id,m-Vector2(0,249),32,GOLD)
 label("После обновления эта версия мира останется в архиве.",m-Vector2(0,204),20)
 for i in 3:
  var y=-130+i*106
  var suffix=str(i)
  var info=records[i]
  var summary=info.get("summary","Пусто" if not FileAccess.file_exists(slot_path(i)) else "Ошибка чтения")
  label(str(i+1),m+Vector2(-395,y),30,GOLD)
  label(summary,m+Vector2(-195,y),21)
  button("Подтвердить" if confirmation=="write"+suffix else "Сохранить",m+Vector2(83,y),190,"write"+suffix,confirmation=="write"+suffix)
  if not info.is_empty():button("Подтвердить" if confirmation=="read"+suffix else "Загрузить",m+Vector2(303,y),194,"read"+suffix,confirmation=="read"+suffix)
 label(message,m+Vector2(0,165),21,GOLD)
 button("Назад",m+Vector2(-166,243),255,"save_back")
 button("К карте",m+Vector2(166,243),255,"save_close",true)

func preset(index,instant=false):
 follow=false
 active=index
 goal=world.centers[1] if index==5 and world.centers.size()>1 else PRESETS[index][0]
 zoom=PRESETS[index][1]
 heading=PRESETS[index][2]
 tilt=PRESETS[index][3]
 if instant:
  focus=goal
  distance=zoom
  yaw=heading
  pitch=tilt

func camera_step(dt):
 var w=1.-exp(-dt*(12. if not fingers.is_empty() else 6.))
 focus=focus.lerp(goal,w)
 distance=lerpf(distance,zoom,w)
 yaw=lerp_angle(yaw,heading,w)
 pitch=lerpf(pitch,tilt,w)
 var angle=deg_to_rad(pitch)
 var dir=Vector2(sin(yaw),cos(yaw))
 # Hold orientation independently of ridgeline and ground noise.
 var radius=cos(angle)*distance
 var high=sin(angle)*distance
 var eye=focus+dir*radius
 var ground=terrain.altitude(eye.x,eye.y)
 var low=lerpf(maxf(.85,ground+.61),maxf(2.6,ground+1.65),smoothstep(2.,6.,distance))
 var target=maxf(0,terrain.altitude(focus.x,focus.y))*4.
 var guard=low
 var reach=clampf(distance*.115,1.3,12.)
 for k in 8:
  var offset=Vector2.from_angle(k*TAU/8.)
  var p=focus+offset*reach
  target+=maxf(0,terrain.altitude(p.x,p.y))
  p=eye+offset*minf(4.,reach)
  guard=maxf(guard,terrain.altitude(p.x,p.y)+lerpf(.36,1.2,smoothstep(2.,6.,distance)))
 # Smooth only the terrain offset, keep zoom and tilt in sync.
 target=maxf(guard-high,target/12.+.6)
 if dt>=.9:elevation=target
 else:
  var rate=clampf(distance*.39,6.,66.)
  elevation=move_toward(elevation,lerpf(elevation,target,1.-exp(-dt*5.)),rate*dt)
 elevation=maxf(elevation,low-high)
 camera.position=Vector3(eye.x,clampf(high+elevation,.85,625.),eye.y)
 camera.rotation=Vector3(-angle,yaw,0)
 terrain.forest_detail(camera.position)
 env.fog_density=.46/maxf(204.,distance*2.48+136.)
 sun.directional_shadow_max_distance=minf(445.,distance*1.72+45.)
 sun.shadow_enabled=prefs.shadows and distance<285.

func _process(dt):
 if not loading:
  if not settings:
   if not capture and not test:
    step_clock(minf(dt,.2))
    world.progress_jobs(minf(.2,dt)*company.SPEED[company.pace])
    if world.changed:
     world.changed=false
     hud.queue_redraw()
   var arrival=company.march(minf(.1,dt))
   if arrival>=0:
    show_lot(arrival)
    hud.queue_redraw()
   if follow:goal=company.point
   camera_step(minf(.1,dt))
   meadow.tend(world,focus,distance,prefs.quality,prefs.motion,capture)
   company.marker.visible=distance>6.
   if not company.paused or company.timer>0:hud.queue_redraw()
   world.tick(minf(dt,.1),camera.position)
   lamplight()
   if distance>23 or not fingers.is_empty() or focus.distance_to(goal)>.002 or abs(distance-zoom)>.002 or abs(yaw-heading)>.002 or abs(pitch-tilt)>.002:hud.queue_redraw()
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
  if saves_open:saves_open=false
  elif settings:settings=false
  elif shop>=0 or blueprint!=-2:command("close")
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
   if fingers.is_empty():
    tap=id
    tap_start=p
   else:tap=-100
   fingers[id]=p
 else:
  fingers.erase(id)
  if tap==id:
   tap=-100
   if not settings and not clean and tap_start.distance_to(p)<14:
    map_tap(p)
    hud.queue_redraw()
  if id==grabbed:
   grabbed=-100
   for b in buttons:
    if b[0].has_point(p) and p.distance_to(anchor)<30:
     command(b[1])
     return

func pick_ground(screen):
 var ray=camera.project_ray_normal(screen)
 var p=camera.project_ray_origin(screen)
 var step=ray*.42
 for i in 2450:
  if p.y<0:return Vector2.INF
  var flat=Vector2(p.x,p.z)
  if absf(p.x)<255 and absf(p.z)<255 and p.y<=maxf(0,company.at(flat).y):
   for j in 6:
    step*=.5
    p-=step
    if p.y>maxf(0,company.at(Vector2(p.x,p.z)).y):p+=step
   return Vector2(p.x,p.z)
  p+=step
 return Vector2.INF

func drag(id,p):
 if not fingers.has(id):return
 if tap_start.distance_to(p)>14:tap=-100
 var prev=fingers[id]
 fingers[id]=p
 var delta=p-prev
 var height=hud.size.y
 if fingers.size()==1:
  if tap==-100:follow=false
  var right=Vector2(cos(heading),-sin(heading))
  var down=Vector2(sin(heading),cos(heading))
  var units=2.*distance*tan(deg_to_rad(camera.fov*.5))/height
  goal-=(delta.x*right+delta.y*down/sin(deg_to_rad(tilt)))*units
  goal=goal.clamp(Vector2(-222,-220),Vector2(222,221))
 else:
  var other=fingers.values()[1] if fingers.keys()[0]==id else fingers.values()[0]
  var a=prev-other
  var b=p-other
  if minf(a.length(),b.length())>38:
   zoom=clampf(zoom*a.length()/b.length(),1.7,542.)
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
   zoom=clampf(zoom*(.86 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.16),1.7,542.)
 elif e is InputEventMouseMotion and e.device!=-1:
  if not loading and not settings and not clean and shop<0 and blueprint==-2 and e.button_mask==0:
   hover=pick_lot(e.position)
   if hover>=0:hud.queue_redraw()
  if e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
   heading+=e.relative.x*.006
   tilt=clampf(tilt+e.relative.y*.16,19.,82.)
  else:drag(-1,e.position)
 elif e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
  if saves_open:saves_open=false
  else:settings=not settings
  hud.queue_redraw()

func command(id):
 match id:
  "close":
   reset_parcel()
   blueprint=-2
   annex=-1
   shop=-1
   selected=-1
  "scheme":
   layout_id=(layout_id+1)%PLANS.size()
   plan_area()
  "material":
   fabric=(fabric+1)%3
   if blueprint==9:plan_area()
   elif plot!=Vector2.INF:inspect_plot(plot)
  "span":
   span={2:3,3:5,5:2}[span]
   if blueprint==9:plan_area()
   elif plot!=Vector2.INF:inspect_plot(plot)
  "earth":
   if not world.earth.is_empty():
    world.earth.paused=not world.earth.paused
    world.changed=true
  "freeze":
   var job=world.works[selected]
   if world.complete(selected):return
   job.paused=not job.paused
   if job.looted and not job.paused:
    job.looted=false
    world.renew(selected)
   world.models[selected].pose_team(0.)
   world.changed=true
   raid=false
  "raid":
   if not raid:
    raid=true
    note="Повторите для подтверждения"
   else:
    var job=world.works[selected]
    job.paused=true
    job.looted=true
    job.placed=maxi(0,job.placed-ceili(job.total*.26))
    job.clock=0.
    job.progress=float(job.placed)/job.total
    world.renew(selected)
    note="Часть материалов утрачена"
    raid=false
  "build","annex":
   annex=selected if id=="annex" else -1
   clear_preview()
   company.paused=true
   follow=false
   if annex>=0:
    goal=world.lots[annex][1]
    zoom=17.
    tilt=58.
   elif distance>32:
    goal=focus if active!=0 else company.point
    zoom=22.
    tilt=52.
   shop=-1
   selected=-1
   blueprint=-1
   hint=0
  "catalog":
   reset_parcel()
   blueprint=-1
  "turn":
   turn=(turn+1)%4
   if blueprint==9:plan_area()
   elif plot!=Vector2.INF:inspect_plot(plot)
  "confirm":build_now()
  "use","other":interact(id)
  "list":
   var old=page
   show_group(shop)
   selected=-1
   page=old
  "prev","next":page=posmod(page+(1 if id=="next" else -1),ceili(world.groups[shop].size()/5.))
  "squad":
   follow=true
   active=-1
   hint=0
   goal=company.point
   zoom=29.
   tilt=48.
  "go":
   if company.order(world.entrance(selected),selected):
    shop=-1
    command("squad")
   else:note=company.message
  "formation":
   company.formation=(company.formation+1)%3
   company.settled=false
   company.alert(["Клин","Шеренга","Колонна"][company.formation])
  "pace":company.pace=(company.pace+1)%3
  "pause":
   if company.path.is_empty():company.alert("Коснись земли, чтобы идти")
   else:company.paused=not company.paused
  "stop":
   company.halt()
   company.alert("Отряд остановлен")
  "pixel":
   prefs.pixel=not prefs.pixel
   graphics()
  "cap":
   prefs.cap=(prefs.cap+1)%CAPS.size()
   graphics()
  "settings":
   confirmation=""
   settings=not settings
  "hide":clean=not clean
  "saves":open_saves()
  "save_back":saves_open=false
  "save_close":
   saves_open=false
   settings=false
  "write0","write1","write2","read0","read1","read2":save_action(id)
  "quit":
   if confirmation=="quit":get_tree().quit()
   else:confirmation="quit"
  "guide":
   settings=false
   hint=12
  "period":
   prefs.period=(prefs.period+1)%PERIOD.size()
   graphics()
  "time":
   prefs.time=(prefs.time+1)%4
   prefs.hours=HOURS[prefs.time]
   graphics()
  "quality":
   prefs[id]=(prefs[id]+1)%3
   graphics()
  "shadows","motion","fps":
   prefs[id]=not prefs[id]
   graphics()
  _:
   if id>=100000:
    blueprint=id-100000
    turn=0
   elif id>=1000:show_lot(id-1000)
   elif id>=4:show_group(id-4)
   else:
    shop=-1
    selected=-1
    hint=0
    preset(id)
 hud.queue_redraw()

func label(s,p,sz=23,col=PAPER):
 var f=ThemeDB.fallback_font
 var base=(p+Vector2(-f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5,sz*.34)).round()
 hud.draw_string_outline(f,base,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color("00000091"))
 hud.draw_string(f,base,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func button(s,p,w,id,chosen=false):
 var bh=48 if settings and w==279 else (55 if blueprint==-1 else 64)
 var rect=Rect2(p-Vector2(w*.5,bh*.5),Vector2(w,bh))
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
 if saves_open:
  save_panel(m)
  return
 if settings:
  hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color("0910148e"))
  var r=Rect2(m-Vector2(370,317),Vector2(740,634))
  hud.draw_rect(r,Color("111b1efc"))
  hud.draw_rect(r,GOLD,false,1.5)
  label("Настройки карты",m-Vector2(0,277),32,GOLD)
  for i in 8:
   var y=-221+i*51
   label(["Рендер","Детализация","Лимит FPS","Смена времени","Длина суток","Тени","Ветер и волны","Счётчик FPS"][i],m+Vector2(-155,y))
   button(["Пиксельный" if prefs.pixel else "Обычный",["Низкая","Средняя","Высокая"][prefs.quality],str(CAPS[prefs.cap]),clock_text(),("%d мин"%PERIOD[prefs.period] if PERIOD[prefs.period] else "Стоп"),"Вкл." if prefs.shadows else "Выкл.","Вкл." if prefs.motion else "Выкл.","Вкл." if prefs.fps else "Выкл."][i],m+Vector2(164,y),279,["pixel","quality","cap","time","period","shadows","motion","fps"][i])
  label("Без записи!" if confirmation=="quit" else "Мир "+build_id,m+Vector2(-155,187))
  button("Сохранения",m+Vector2(164,187),279,"saves")
  button("Управление",m+Vector2(-220,258),199,"guide")
  button("Точно выйти?" if confirmation=="quit" else "Выйти",m+Vector2(0,258),196,"quit")
  button("К карте",m+Vector2(220,258),199,"settings",true)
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
 label(clock_text(),Vector2(207,45),25,GOLD)
 label("День "+str(prefs.date),Vector2(207,75),18)
 if prefs.fps:label(str(Engine.get_frames_per_second())+" FPS",Vector2(207,102),18)
 if blueprint!=-2:
  build_menu(m,h)
  return
 if shop>=0:
  city_menu(Vector2(w-247,m.y+35))
  return
 draw_route()
 button(["Клин","Шеренга","Колонна"][company.formation],Vector2(m.x-333,56),141,"formation")
 button("Отряд · 5",Vector2(m.x-176,56),154,"squad",follow)
 button("Дальше" if company.paused and not company.path.is_empty() else "Пауза",Vector2(m.x-22,56),138,"pause",company.paused)
 button("×"+str(company.SPEED[company.pace]),Vector2(m.x+99,56),90,"pace")
 button("Стоп",Vector2(m.x+216,56),128,"stop")
 for j in 6:
  button(["Долина","Озеро","Побережье","Обзор","Ирмград","Златое"][j],Vector2(m.x+91+(j-2.5)*175,h-58),164,j,j==active)
 button("Строить",Vector2(122,h-58),172,"build")
 if not world.earth.is_empty():
  var job=world.earth
  button(("Продолжить" if job.paused else "Работы") + " %d%%"%int(job.time/job.duration*100),Vector2(156,h-144),248,"earth",job.paused)
 var occupied=[]
 for i in world.groups.size():
  if distance<22 or (world.groups[i].size()<2 and distance<32):continue
  var pt=company.at(world.centers[i])+Vector3.UP*2.
  if camera.is_position_behind(pt):continue
  var loc=camera.unproject_position(pt)-Vector2(0,40)
  if loc.x<100 or loc.x>w-100 or loc.y<139 or loc.y>h-(214 if hint>0 else 136):continue
  var blocked=false
  for other in occupied:
   if abs(other.x-loc.x)<186 and abs(other.y-loc.y)<68:blocked=true
  if not blocked:
   occupied.append(loc)
   button(world.names[i] if world.ready_count(i)>=2 else "Участок",loc,179,4+i)
 if hover>=0 and not OS.has_feature("mobile") and fingers.is_empty() and not capture:
  var row=world.lots[hover]
  var text=world.title(row[3])+"   ·   "+world.TYPES[row[0]]+"   ·   Зданий "+str(world.groups[row[3]].size())
  hud.draw_rect(Rect2(m.x-350,h-171,700,54),DARK)
  label(text,Vector2(m.x,h-144),21,GOLD)
 elif company.timer>0:
  hud.draw_rect(Rect2(m.x-232,h-173,464,60),DARK)
  label(company.message,Vector2(m.x,h-143),22,GOLD)
 elif hint>0:
  var r=Rect2(m.x-542,h-173,1084,60)
  hud.draw_rect(r,DARK)
  label("Коснись земли для марша, здания для осмотра. Две постройки рядом образуют поселение.",r.get_center(),21)

func draw_route():
 var unit=company.at(company.point)+Vector3.UP*1.9
 if not camera.is_position_behind(unit):
  var loc=camera.unproject_position(unit)
  hud.draw_colored_polygon([loc,loc+Vector2(-10,-16),loc+Vector2(10,-16)],GOLD)
  hud.draw_circle(loc-Vector2(0,25),15,DARK)
  label("5",loc-Vector2(0,25),18,GOLD)
 for k in range(company.index,company.path.size()):
  var pt=company.at(company.path[k])+Vector3.UP*.13
  if camera.is_position_behind(pt):continue
  var pos=camera.unproject_position(pt)
  if k==company.path.size()-1:
   hud.draw_arc(pos,14,0,TAU,32,GOLD,3.)
   hud.draw_circle(pos,5,GOLD)
  elif hud.get_rect().has_point(pos):hud.draw_circle(pos,2.8,GOLD)

func frames():
 if "--farm" in OS.get_cmdline_user_args():
  await village_photos()
  return
 prefs.quality=2
 graphics()
 var b=world.put(0,Vector2(-42,0),0,-1,0)
 world.clear_trees(b)
 var site=world.models[b]
 for i in range(10):
  hint=0
  shop=-1
  settings=false
  var look=Vector2(-42,.45)
  zoom=5.45
  heading=.34
  tilt=27.
  if i<4:
   var entries=[]
   for n in site.parts.size():
    if site.parts[n][1]==3 and site.parts[n][0]==0:entries.append(n)
   var number=[3,entries[entries.size()/2],entries.back()+5,site.parts.size()][i]
   var job=world.works[b]
   world.progress_jobs(maxf(0,(number-job.placed+.37)*site.interval-job.clock))
   print("FRAME ",i," ",job.placed," of ",job.total)
   if ui_preview:
    show_lot(b)
    zoom=7.
  if i==4:
   command("build")
   command(100009)
   layout_id=1
   fabric=2
   mark_parcel(Vector2(-48,-14))
   mark_parcel(Vector2(-38,-4))
   look=Vector2(-43,-9)
   tilt=56.
   zoom=20.
   heading=.07
  if i==5:
   command("confirm")
   world.progress_jobs(78.)
   look=Vector2(-43,-9)
   tilt=39.
   zoom=15.
  if i>=6:
   look=Vector2(-11,-2)
   zoom=14.
   tilt=30.
   heading=.47
  prefs.hours=[7.8,9.5,11.,16.5,12.,12.,7.,12.,18.1,22.][i]
  illuminate()
  focus=look
  goal=focus
  distance=zoom
  pitch=tilt
  yaw=heading
  camera_step(1)
  hud.queue_redraw()
  for j in 3:await get_tree().process_frame
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(OS.get_environment("ATLAS_OUTPUT")+"/six"+str(i+int(ui_preview)*10)+".png")
 get_tree().quit()

func checks():
 var bad=0
 var clock_before=prefs.duplicate()
 prefs.hours=23.999
 prefs.period=0
 step_clock(1.)
 if prefs.date!=clock_before.date+1 or prefs.hours>.02:bad+=1
 prefs.period=3
 var stop=prefs.hours
 step_clock(8.)
 if prefs.hours!=stop:bad+=1
 prefs=clock_before
 illuminate()
 print("CLOCK ERRORS ",bad)
 var rng=RandomNumberGenerator.new()
 rng.seed=83
 for i in 500:
  focus=Vector2(rng.randf_range(-220,220),rng.randf_range(-220,220))
  goal=focus
  heading=rng.randf_range(-PI,PI)
  tilt=rng.randf_range(19,82)
  zoom=rng.randf_range(8,542)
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
 for cap in CAPS.size():
  prefs.cap=cap
  for quality in 3:
   prefs.quality=quality
   graphics()
   if Engine.max_fps!=CAPS[cap]:bad+=1
 prefs.coins=20
 prefs.grain=0
 print("LOTS ",world.groups)
 var homes=0
 for i in world.groups[1]:
  var cottage=world.models[i]
  if cottage.has_method("cottage"):
   homes+=1
   if not is_instance_valid(cottage.plume):bad+=1
   if world.bounds(world.lots[i][0],world.lots[i][1],world.lots[i][2]).y-cottage.position.y>.22:bad+=1
 if homes<3:bad+=1
 var saved_hour=prefs.hours
 prefs.hours=19.9
 illuminate()
 lamplight()
 for i in world.groups[1]:
  if world.models[i].has_method("cottage") and world.models[i].projection.get_shader_parameter("fire")<.5:bad+=1
 prefs.hours=2.
 illuminate()
 lamplight()
 for i in world.groups[1]:
  if world.models[i].has_method("cottage") and world.models[i].projection.get_shader_parameter("fire")>.01:bad+=1
 prefs.hours=saved_hour
 illuminate()
 print("HOMESTEADS ",homes," ERRORS ",bad)
 for i in world.lots.size():
  if not company.order(world.entrance(i)):bad+=1
 for site in [1,0]:
  var idx=world.groups[site][0 if site==1 else 1]
  show_lot(idx)
  if local_access():bad+=1
  command("go")
  print("ROUTE ",site," ",company.path.size()," bridge ",company.path.has(Vector2(21,11)))
  if not company.path.has(Vector2(21,11)):bad+=1
  command("pause")
  var old=company.point
  company.march(.1)
  if old!=company.point:bad+=1
  command("pause")
  for k in 8000:
   if company.march(1./60)>=0:break
  show_lot(idx)
  if not local_access():bad+=1
  command("use" if site==1 else "other")
 if prefs.coins!=22 or prefs.grain!=0:bad+=1
 if world.wear.get_data().count(0)>=1048576:bad+=1
 command("close")
 var count=world.groups.size()
 for x in [-42,-38]:
  command("build" if x==-42 else "annex")
  command(100000)
  inspect_plot(Vector2(x,0))
  print("LOT CHECK ",x," ",issue)
  command("confirm")
 if world.groups.size()!=count+1 or world.groups.back().size()!=2:bad+=1
 if world.reason(0,Vector2(-42,0),0)=="":bad+=1
 if world.reason(0,Vector2(20,11),0)=="":bad+=1
 var last=world.lots.size()-1
 world.progress_jobs(.7)
 if world.works[last].placed!=0:bad+=1
 world.progress_jobs(1.)
 if world.works[last].placed!=1:bad+=1
 world.progress_jobs(14.3)
 if world.works[last].placed!=9:bad+=1
 print("PIECES ",world.works[last].placed," / ",world.works[last].total)
 show_lot(last)
 command("freeze")
 var progress=world.works[last].progress
 world.progress_jobs(45.)
 if world.works[last].progress!=progress:bad+=1
 command("raid")
 command("raid")
 if not world.works[last].looted or world.works[last].progress>=progress:bad+=1
 command("freeze")
 world.progress_jobs(900.)
 if not world.complete(last) or world.ready_count(world.groups.size()-1)!=2:bad+=1
 if world.courtyard(last)!=last-1:bad+=1
 if not company.order(world.entrance(last-1)):bad+=1
 for k in 8000:
  company.march(1./60)
  if company.paused:break
 if not world.in_yard(last):bad+=1
 print("YARD ",world.courtyard(last)," ERRORS ",bad)
 var strip=world.zones(Vector2(-36,4),1,0,5)
 if world.soil_reason(strip)!="Здесь стоит отряд":bad+=1
 if not company.order(company.GATES[0]):bad+=1
 for k in 8000:
  company.march(1./60)
  if company.paused:break
 print("DITCH ",world.soil_reason(strip))
 world.start_soil(strip,1)
 for j in 4:world.progress_jobs(4.)
 if world.earth.size()>0 or terrain.trenches.size()!=11:bad+=1
 if company.available(Vector2i(-36,4)):bad+=1
 var route=company.grid.get_point_path(Vector2i(-36,1),Vector2i(-36,7))
 if route.is_empty():bad+=1
 for pt in route:
  if terrain.trenches.has(Vector2i(pt)):bad+=1
 print("DETOUR ",route.size()," ERRORS ",bad)
 var pad=world.zones(Vector2(-46,8),0,0,2)
 print("GRADE ",world.soil_reason(pad))
 world.start_soil(pad,0)
 for j in 4:world.progress_jobs(6.)
 if abs(terrain.altitude(-46,8)-terrain.altitude(-44,10))>.01:bad+=1
 print("GRADING ERRORS ",bad)
 # Exercise actual Variant and compressed trail serialization outside the player save.
 if not write_record("user://atlas_check.sav"):bad+=1
 var record=read_record("user://atlas_check.sav")
 if record.cfg.get_value("world","lots")!=world.lots or record.cfg.get_value("world","trenches")!=terrain.trenches:bad+=1
 if record.tracks!=world.wear.get_data():bad+=1
 var current_build=build_id
 build_id="other_build"
 if not read_record("user://atlas_check.sav").is_empty():bad+=1
 build_id=current_build
 print("SAVE CHECK ",bad)
 var current=world.lots.size()-1
 var target=world.models[current].position+Vector3.UP*.6
 focus=world.lots[current][1]
 goal=focus
 distance=12.
 zoom=distance
 tilt=45.
 pitch=tilt
 camera_step(1.)
 if pick_lot(camera.unproject_position(target))!=current:bad+=1
 for item in world.lots.size():
  if not company.order(world.entrance(item)):bad+=1
 command("stop")
 print("BUILD TEST ",bad)
 command("close")
 preset(3,true)
 camera_step(1)
 for i in [4,5,0,3]:
  preset(i)
  for k in 180:
   camera_step(1./60)
   var pos=camera.position
   if pos.y<2.59 or pos.y>625.01 or pos.y<terrain.altitude(pos.x,pos.z)+1.6:bad+=1
  if i>=4 and camera.unproject_position(company.at(world.centers[i-4])).distance_to(hud.size/2)>130:bad+=1
 preset(0,true)
 camera_step(1)
 # A nearer hillside obscures this point from the valley preset.
 var hidden=Vector2(-5,12)
 var front=pick_ground(camera.unproject_position(company.at(hidden)))
 print("OCCLUSION ",front," ",bad)
 if front==Vector2.INF or front.y<13.1 or front.y>13.4:bad+=1
 var chosen=Vector2(7,18)
 var picked=pick_ground(camera.unproject_position(company.at(chosen)))
 print("PICK ",picked," ",chosen," ",company.available(Vector2i(chosen))," ",bad)
 if picked.distance_to(chosen)>.3:bad+=1
 if not company.order(chosen):bad+=1
 command("formation")
 command("formation")
 command("formation")
 if company.formation!=0:bad+=1
 command("stop")
 if not company.paused or not company.path.is_empty():bad+=1
 command("pixel")
 if pixel.visible!=prefs.pixel:bad+=1
 command("build")
 command(100009)
 for plan in 3:
  reset_parcel()
  layout_id=plan
  mark_parcel(Vector2(-48,-14))
  mark_parcel(Vector2(-38,-4))
  print("PARCEL ",layout_id," ",pending," ",issue," ",proposals)
  if not pending:bad+=1
 if pending:
  var before=world.lots.size()
  command("confirm")
  if world.lots.size()!=before+3:bad+=1
  world.progress_jobs(3.55)
  for index in parcels.back().indices:
   if world.works[index].placed!=2:bad+=1
  if not write_record("user://atlas_check.sav"):bad+=1
  var cfg6=read_record("user://atlas_check.sav").cfg
  if cfg6.get_value("world","parcels")!=parcels:bad+=1
  for index in parcels.back().indices:
   if cfg6.get_value("world","works")[index].placed!=2:bad+=1
  world.progress_jobs(1400.)
  for index in parcels.back().indices:
   if not world.complete(index) or world.models[index].stock!=[0,0,0]:bad+=1
 print("CAMERA_FAILURES ",bad)
 get_tree().quit(1 if bad else 0)

func clear_preview():
 if ghost:
  ghost.queue_free()
  ghost=null
 plot=Vector2.INF

func inspect_plot(p):
 clear_preview()
 if p==Vector2.INF:return
 plot=p.round()
 if blueprint>=7:
  var zone=world.zones(plot,blueprint-7,turn,span)
  issue=world.soil_reason(zone)
  ghost=world.outline(zone,issue=="")
  return
 issue=world.reason(blueprint,plot,turn)
 if annex>=0 and issue=="" and plot.distance_to(world.lots[annex][1])>5.2:issue="Поставьте ближе к дому"
 if not world.earth.is_empty():issue="Дождитесь земляных работ"
 ghost=world.model(blueprint,plot,turn,1 if issue=="" else -1,fabric)

func build_now():
 if blueprint==9:
  accept_area()
  return
 if plot==Vector2.INF:return
 if blueprint>=7:
  var zone=world.zones(plot,blueprint-7,turn,span)
  issue=world.soil_reason(zone)
  if issue!="":return
  world.start_soil(zone,blueprint-7)
  command("close")
  return
 inspect_plot(plot)
 if issue!="":return
 var idx=world.put(blueprint,plot,turn,world.lots[annex][3] if annex>=0 else -1,fabric,annex)
 annex=-1
 var group=world.lots[idx][3]
 world.clear_trees(idx)
 world.residents(group)
 company.halt()
 clear_preview()
 blueprint=-2
 show_lot(idx)
 note="Работы начаты"

func show_group(id):
 follow=false
 hint=0
 shop=id
 selected=-1
 page=0
 note=""
 goal=world.centers[id]
 zoom=clampf(16.+world.groups[id].size()*.55,17.,45.)
 tilt=48.
 heading=.21
 active=4+id
 if world.groups[id].size()==1:show_lot(world.groups[id][0])

func show_lot(i):
 raid=false
 selected=i
 shop=world.lots[i][3]
 page=int(world.groups[shop].find(i)/5)
 note=""
 follow=false
 hint=0
 goal=world.lots[i][1]
 heading=world.lots[i][2]*PI*.5+.32
 tilt=38.
 zoom=12.5 if world.complete(i) else 6.8
 if world.models[i].has_method("cottage"):
  zoom=5.1
  tilt=33.
  heading=world.models[i].rotation.y+.23

func pick_lot(screen):
 var eye=camera.project_ray_origin(screen)
 var ray=camera.project_ray_normal(screen)
 var best=INF
 var hit=-1
 for i in world.lots.size():
  var item=world.lots[i]
  var size=world.footprint(item[0],item[2])
  var b=Vector3(size.x+.22,world.HIGH[item[0]]+1.15,size.y+.22)
  var box=AABB(world.models[i].position-Vector3(b.x*.5,.12,b.z*.5),b)
  var pos=box.intersects_ray(eye,ray)
  if pos!=null and pos.distance_to(eye)<best:
   best=pos.distance_to(eye)
   hit=i
 if hit>=0:
  var surface=pick_ground(screen)
  if surface!=Vector2.INF and eye.distance_to(company.at(surface))+1.<best:return -1
 return hit

func map_tap(p):
 if blueprint==9:
  mark_parcel(pick_ground(p))
  return
 if blueprint>=0:
  inspect_plot(pick_ground(p))
  return
 if blueprint==-1:return
 var idx=pick_lot(p)
 if idx>=0:
  show_lot(idx)
  return
 if shop>=0:
  command("close")
  return
 var hit=pick_ground(p)
 if hit==Vector2.INF or company.at(hit).y<.12:company.alert("Выбери участок суши")
 else:company.order(hit)

func local_access():
 return selected>=0 and world.complete(selected) and world.in_yard(selected) and company.paused

func charge(buy):
 var lumber=world.lots[selected][0]==5
 var key="wood" if lumber else "grain"
 var price=4 if lumber else (5 if shop==0 else 3)
 if buy and prefs.coins<price:note="Не хватает монет"
 elif not buy and prefs[key]<1:note="Нечего продать"
 else:
  var n=1 if buy else -1
  prefs.coins-=n*price
  prefs[key]+=n
  note="Куплено" if buy else "Продано"

func interact(id):
 if not local_access():return
 var type=world.lots[selected][0]
 match type:
  0:
   prefs.hours+=6.
   if prefs.hours>=24.:
    prefs.hours-=24.
    prefs.date+=1
   graphics()
   note="Прошло шесть часов"
  1:
   var value=world.stored.get(selected,0)
   if id=="use" and prefs.grain>0:
    world.stored[selected]=value+1
    prefs.grain-=1
   elif id=="other" and value>0:
    world.stored[selected]=value-1
    prefs.grain+=1
   note="В доме зерна · %d" % world.stored.get(selected,0)
  2:
   zoom=43.
   tilt=68.
   shop=-1
   company.alert("Обзор с башни")
  3:
   var due=world.ready_count(shop)-world.claims.get(shop,0)
   prefs.coins+=due
   world.claims[shop]=world.ready_count(shop)
   note="Собрано монет · %d" % due
  4,5:charge(id=="use")
  6:
   if prefs.grain>0:
    prefs.grain-=1
    prefs.flour+=1
    note="Муки в отряде · %d" % prefs.flour
   else:note="Нужно зерно"

func panel(c):
 hud.draw_rect(Rect2(c-Vector2(205,282),Vector2(410,564)),DARK)
 hud.draw_rect(Rect2(c-Vector2(205,282),Vector2(410,564)),GOLD,false,1.4)

func city_menu(c):
 panel(c)
 var members=world.groups[shop]
 if selected<0:
  var title=world.title(shop)
  for parcel in parcels:
   if parcel.group==shop:
    title+="  ·  "+PLANS[parcel.plan]
    break
  label(title+"  ·  "+str(members.size()),c-Vector2(0,246),20 if title.length()>14 else 26,GOLD)
  for j in 5:
   if page*5+j>=members.size():break
   var idx=members[page*5+j]
   var status="" if world.complete(idx) else " · %d%%"%int(world.works[idx].progress*100)
   button("%02d   %s"%[idx+1,world.TYPES[world.lots[idx][0]]]+status,c+Vector2(0,-182+j*68),354,1000+idx)
  button("‹",c+Vector2(-128,158),92,"prev")
  label("%d / %d"%[page+1,ceili(members.size()/5.)],c+Vector2(0,158),21)
  button("›",c+Vector2(128,158),92,"next")
  button("Строить",c+Vector2(-91,235),170,"build")
  button("К карте",c+Vector2(91,235),170,"close")
 else:
  var t=world.lots[selected][0]
  label(world.title(shop)+" · "+world.MATERIALS[world.works[selected].mat],c-Vector2(0,244),18,GOLD)
  var parent=world.works[selected].parent
  var suffix="  /  двор "+str(world.courtyard(selected)+1) if parent>=0 else ""
  label(world.TYPES[t]+" · "+str(selected+1)+suffix,c-Vector2(0,198),22 if parent>=0 else 28)
  var job=world.works[selected]
  if not world.complete(selected):
   label(world.MATERIALS[job.mat]+"   ·   "+world.STAGES[world.stage(selected)],c-Vector2(0,142),22)
   label(("Разграблено" if job.looted else ("Приостановлено" if job.paused else "Строится"))+"   %d%%"%int(job.progress*100),c-Vector2(0,101),23,GOLD)
   hud.draw_rect(Rect2(c-Vector2(164,69),Vector2(328,7)),Color("453d30"))
   hud.draw_rect(Rect2(c-Vector2(164,69),Vector2(328*job.progress,7)),GOLD)
   button("Возобновить" if job.paused else "Остановить",c-Vector2(0,11),337,"freeze")
   if job.paused and not job.looted:button("Подтвердить" if raid else "Разграбить",c+Vector2(0,64),337,"raid")
   if not job.paused:
    var site=world.models[selected]
    var unit=site.parts[job.placed][0]
    label("%s   ·   %d из %d"%[site.NAMES[unit],job.placed,job.total],c+Vector2(0,57),21,GOLD)
    label("Осталось   брёвен %d  ·  камней %d  ·  досок %d"%site.stock,c+Vector2(0,103),16)
   else:label(note,c+Vector2(0,121),19)
   button("Добавить крыло",c+Vector2(0,168),337,"annex")
   button("Здания",c+Vector2(-91,237),168,"list")
   button("К карте",c+Vector2(91,237),168,"close")
   return
  label("Монеты %d   Зерно %d"%( [prefs.coins,prefs.grain]),c-Vector2(0,148),21)
  label("Лес %d   Мука %d"%[prefs.wood,prefs.flour],c-Vector2(0,115),20)
  if t!=2 and world.guarded(selected):label("Под защитой башни",c+Vector2(0,84),16,GOLD)
  var price=4 if t==5 else (5 if shop==0 else 3)
  var actions=["Отдохнуть","Оставить зерно","Осмотреть округу","Собрать налог","Купить зерно −%d"%price,"Купить лес −4","Смолоть зерно"]
  if not local_access():
   label(actions[t],c-Vector2(0,36),22,GOLD)
   button("Идти ко входу",c+Vector2(0,40),322,"go",true)
  else:
   button(actions[t],c-Vector2(0,35),330,"use",true)
   if t in [1,4,5]:button("Забрать зерно" if t==1 else "Продать +%d"%price,c+Vector2(0,44),330,"other")
   if t==2:label("Охраняет построек · %d"%world.coverage(selected),c+Vector2(0,44),19)
   if t==3:label("По монете за новое здание",c+Vector2(0,44),19)
  label(note,c+Vector2(0,119),20,GOLD)
  button("Добавить крыло",c+Vector2(0,166),340,"annex")
  button("Здания",c+Vector2(-91,237),168,"list")
  button("К карте",c+Vector2(91,237),168,"close")
  var pos=world.models[selected].position+Vector3.UP*(world.HIGH[t]+1.25)
  if not camera.is_position_behind(pos):
   var loc=camera.unproject_position(pos)
   hud.draw_colored_polygon([loc,loc+Vector2(-12,-19),loc+Vector2(12,-19)],GOLD)

func build_menu(m,h):
 if blueprint==9:
  parcel_ui(m,h)
  return
 if blueprint==-1:
  var c=m+Vector2(0,27)
  hud.draw_rect(Rect2(c-Vector2(362,263),Vector2(724,526)),DARK)
  hud.draw_rect(Rect2(c-Vector2(362,263),Vector2(724,526)),GOLD,false,1.4)
  label("План двора · корпус № %d"%(annex+1) if annex>=0 else "Строительство",c-Vector2(0,221),30,GOLD)
  for i in world.TYPES.size():
   button(world.TYPES[i],c+Vector2(-170+(i%2)*340,-156+int(i/2)*74),322,100000+i)
  if annex<0:
   button("Выровнять землю",c+Vector2(-170,140),322,100007)
   button("Выкопать ров",c+Vector2(170,140),322,100008)
  else:label("Выберите корпус и место рядом со зданием",c+Vector2(0,140),21)
  button("Отмена",c+Vector2(170,66),322,"close")
  if annex<0:button("Разметить участок  ·  3 проекта",c+Vector2(0,215),662,100009,true)
  return
 if annex>=0:
  var link=company.at(world.lots[annex][1])+Vector3.UP*.4
  if not camera.is_position_behind(link):
   var base=camera.unproject_position(link)
   hud.draw_arc(base,19,0,TAU,32,GOLD,3.)
   if plot!=Vector2.INF and not camera.is_position_behind(company.at(plot)):
    hud.draw_dashed_line(base,camera.unproject_position(company.at(plot)),GOLD,2.,9.)
 var msg="Коснись участка земли"
 var earthwork=blueprint>=7
 if plot!=Vector2.INF:
  msg=issue
  if msg=="":
   if earthwork:msg="Работы займут %d с"%ceili(10.+world.zones(plot,blueprint-7,turn,span).size()*.46)
   else:
    var group=world.nearby(plot)
    msg="Отдельный участок" if group<0 else world.names[group]
    if annex>=0:msg="Крыло здания № %d"%(annex+1)
    msg+="   ·   Доставок %d"%ghost.parts.size()
    var pt=company.at(world.door(blueprint,plot,turn))
    if not camera.is_position_behind(pt):
     var at=camera.unproject_position(pt)
     hud.draw_circle(at,10,GOLD)
     label("Вход",at+Vector2(0,26),18)
 var title=(("Ров" if blueprint==8 else "Выравнивание") if earthwork else world.TYPES[blueprint])
 hud.draw_rect(Rect2(m.x-480,h-168,960,54),DARK)
 label(title+"   ·   "+msg,Vector2(m.x,h-140),22,GOLD)
 var mode=("Длина " if blueprint==8 else "Сторона ")+str(2*span+1) if earthwork else world.MATERIALS[fabric]
 for k in 5:
  button(["Каталог",mode,"Поворот","Начать","Отмена"][k],Vector2(m.x+(k-2.)*211,h-63),199,["catalog","span" if earthwork else "material","turn","confirm","close"][k],k==3 and issue=="" and plot!=Vector2.INF)

# Two opposite corners define a parcel in map coordinates.
const PLANS=["Жилой двор","Мельничный двор","Застава"]
const SCHEMES=[[[0,-1,0,1],[1,1,0,3]],[[6,-1,-1,0],[4,1,-1,0],[0,0,1,2]],[[2,-1,-1,0],[2,1,-1,0],[0,0,1,2]]]
var corner=Vector2.INF
var second=Vector2.INF
var layout_id=0
var proposals=[]
var parcels=[]
var marked=[]
var pending=false
var parcel_cost=0

func reset_parcel():
 clear_preview()
 corner=Vector2.INF
 second=Vector2.INF
 proposals=[]
 marked=[]
 issue=""
 pending=false

func mark_parcel(p):
 if p==Vector2.INF:return
 if corner==Vector2.INF or second!=Vector2.INF:
  reset_parcel()
  corner=p.round()
 else:
  second=p.round()
  plan_area()

func perimeter(a,b):
 var low=a.min(b)
 var high=a.max(b)
 var list=[]
 for x in range(int(low.x),int(high.x)+1):
  list.append(Vector2(x,low.y))
  list.append(Vector2(x,high.y))
 for z in range(int(low.y)+1,int(high.y)):
  list.append(Vector2(low.x,z))
  list.append(Vector2(high.x,z))
 return list

func plan_area():
 parcel_cost=0
 clear_preview()
 proposals=[]
 marked=[]
 issue=""
 pending=false
 if second==Vector2.INF:return
 var low=corner.min(second)
 var high=corner.max(second)
 var width=high-low
 if minf(width.x,width.y)<8 or maxf(width.x,width.y)>26:
  issue="Нужен участок от 8 × 8 до 26 × 26"
  return
 var rectangle=Rect2(low,width)
 for parcel in parcels:
  if rectangle.intersects(Rect2(parcel.a,parcel.b-parcel.a)):
   issue="Участок уже занят"
 for lot in world.lots:
  if rectangle.grow(1.).has_point(lot[1]):issue="Здесь уже есть здания"
 if not world.earth.is_empty():issue="Дождитесь земляных работ"
 if absf(low.x)>218 or absf(high.x)>218 or absf(low.y)>217 or absf(high.y)>217:issue="За пределами карты"
 if issue!="":return
 marked=perimeter(low,high)
 var center=(low+high)*.5
 var reserved=[]
 for spec in SCHEMES[layout_id]:
  var t=spec[0]
  var dir=Vector2(spec[1],spec[2]).rotated(-turn*PI*.5)
  var target=(center+dir*(width*.5-Vector2(2,2))).round()
  var found=false
  for delta in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN,Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
   var p=target+delta
   if not rectangle.grow(-1.95).has_point(p):continue
   var close=false
   for entry in proposals:
    if entry[1].distance_to(p)<3.9:close=true
   if close:continue
   for dr in 4:
    var r=(spec[3]+turn+dr)%4
    if not rectangle.grow(.1).has_point(world.door(t,p,r)):continue
    if world.reason(t,p,r,true)!="":continue
    proposals.append([t,p,r])
    found=true
    break
   if found:break
  if not found:
   issue="Нет места · поверните или смените участок"
   break
 if issue=="":
  for entry in proposals:
   for cell in world.cells(entry[0],entry[1],entry[2]):
    if company.available(cell):
     reserved.append(cell)
     company.grid.set_point_solid(cell)
  for entry in proposals:
   var start=Vector2i(company.point.round())
   var end=Vector2i(world.door(entry[0],entry[1],entry[2]))
   if not company.available(end) or company.grid.get_id_path(start,end).is_empty():
    issue="Нет подхода к одному из входов"
    break
  for cell in reserved:company.grid.set_point_solid(cell,false)
 ghost=world.outline(marked,issue=="")
 for entry in proposals:
  var building=world.model(entry[0],entry[1],entry[2],1 if issue=="" else -1,fabric)
  parcel_cost+=building.parts.size()
  building.reparent(ghost)
 pending=issue==""

func accept_area():
 if not pending:return
 plan_area()
 if not pending:return
 var group=world.nearby((corner+second)*.5)
 if group<0:group=world.groups.size()
 var indices=[]
 for design in proposals:
  var index=world.put(design[0],design[1],design[2],group,fabric,indices[0] if not indices.is_empty() else -1)
  indices.append(index)
  world.clear_trees(index)
 parcels.append({"a":corner.min(second),"b":corner.max(second),"plan":layout_id,"indices":indices,"group":group})
 company.halt()
 reset_parcel()
 blueprint=-2
 show_group(group)

func parcel_ui(m,h):
 var tip="Коснитесь первого угла"
 if corner!=Vector2.INF:
  var pos=company.at(corner)
  if not camera.is_position_behind(pos):
   var at=camera.unproject_position(pos)
   hud.draw_circle(at,10,GOLD)
   hud.draw_arc(at,16,0,TAU,24,GOLD,2.)
  tip="Укажите противоположный угол · от 8 до 26 клеток"
 if second!=Vector2.INF:
  var dims=(corner-second).abs()
  tip="%d × %d   ·   "%[dims.x,dims.y]+(issue if issue!="" else "Зданий %d   ·   Доставок %d   ·   Касание земли сбросит границы"%[proposals.size(),parcel_cost])
 hud.draw_rect(Rect2(m.x-557,h-165,1114,52),DARK)
 label(tip,Vector2(m.x,h-139),21,GOLD)
 for k in 6:
  button(["Каталог",PLANS[layout_id],world.MATERIALS[fabric],"Поворот","Начать","Отмена"][k],Vector2(m.x+(k-2.5)*218,h-63),208,["catalog","scheme","material","turn","confirm","close"][k],k==4 and pending)

const PERIOD=[24,12,48,0]
const HOURS=[5.7,11.5,18.3,23.5]
var illumination=0.
var minute_tick=-1
var lamps=[]

func step_clock(dt):
 var period=PERIOD[prefs.period]
 if period<=0:return
 prefs.hours+=dt*24.*company.SPEED[company.pace]/(period*60.)
 if prefs.hours>=24.:
  prefs.hours-=24.
  prefs.date+=1
 if int(prefs.hours*60)!=minute_tick:
  minute_tick=int(prefs.hours*60)
  hud.queue_redraw()
 illuminate()

func illuminate():
 # Apparent solar path at 48 degrees north with a late-summer declination.
 var a=(prefs.hours-12.)*PI/12.
 var latitude=deg_to_rad(48.)
 var decl=deg_to_rad(11.)
 var light=Vector3(-sin(a)*cos(decl),sin(latitude)*sin(decl)+cos(latitude)*cos(decl)*cos(a),sin(latitude)*cos(decl)*cos(a)-cos(latitude)*sin(decl)).normalized()
 var y=light.y
 var day=smoothstep(-.145,.145,y)
 var dusk=exp(-pow(absf(y-.045)*4.7,2.))
 illumination=day
 var source=light if y>=0 else -light
 source.y=maxf(.085,source.y)
 sun.look_at(-source.normalized(),Vector3.UP)
 sun.light_color=Color("acc7fc") if y<0 else Color("ff9856").lerp(Color("fff1d2"),smoothstep(.015,.55,y))
 sun.light_energy=.34*smoothstep(.005,.28,-y) if y<0 else 1.24*smoothstep(.0,.31,y)+.12*smoothstep(.02,.09,y)
 env.ambient_light_color=Color("7993bf").lerp(Color("c2d2e3"),day)
 env.ambient_light_energy=lerpf(.29,.48,day)+dusk*.05
 env.fog_light_color=Color("172841").lerp(Color("9eafbc"),day).lerp(Color("dd8f6c"),dusk*.73)
 terrain.sky_mat.set_shader_parameter("sun_dir",light)
 terrain.sky_mat.set_shader_parameter("dusk",dusk)
 terrain.sky_mat.set_shader_parameter("day",day)
 terrain.water.set_shader_parameter("sunlight",source.normalized())
 terrain.water.set_shader_parameter("day",day)
 terrain.water.set_shader_parameter("dusk",dusk)
 terrain.craft.set_shader_parameter("hours",prefs.hours)
 terrain.craft.set_shader_parameter("night",1.-smoothstep(-.11,.16,y))

func lamplight():
 var strength=1.-smoothstep(.04,.8,illumination)
 var budget=0 if distance>33. or strength<.025 else [0,2,4][prefs.quality]
 var candidates=[]
 if budget or world.groups.size()>1:
  for i in world.lots.size() if budget else world.groups[1]:
   if not world.complete(i) or world.lots[i][0]==2:continue
   var pos=world.lots[i][1]
   var phase=fmod(absf(pos.x*13.+pos.y*7.),11.)/11.
   var time=prefs.hours+24. if prefs.hours<12 else prefs.hours
   var fire=smoothstep(17.7+phase,18.3+phase,time)*(1.-smoothstep(20.8+phase*4.,21.2+phase*4.,time))
   fire=maxf(fire,smoothstep(28.5+phase,29.1+phase,time))
   if world.models[i].has_method("ambience"):
    var hut=world.models[i]
    hut.projection.set_shader_parameter("fire",fire*strength)
    hut.plume.visible=fire>.04 or (time>=30. and time<=33.) or (prefs.hours>=6. and prefs.hours<=9.) or (prefs.hours>16. and prefs.hours<19.7)
    hut.smoke.set_shader_parameter("wind",float(prefs.motion))
   if fire<.01 or budget==0:continue
   var d=focus.distance_squared_to(pos)
   if d<240.:candidates.append([d,i,fire])
  candidates.sort_custom(func(u,v):return u[0]<v[0])
 for i in lamps.size():
  var lamp=lamps[i]
  lamp.visible=i<mini(budget,candidates.size())
  if not lamp.visible:continue
  var model=world.models[candidates[i][1]]
  lamp.position=model.position+model.basis*Vector3(.48,.45,world.SIZES[world.lots[candidates[i][1]][0]].y*.5+.37)
  lamp.light_energy=strength*candidates[i][2]*1.17

func clock_text():
 return "%02d:%02d"%[int(prefs.hours),int(prefs.hours*60.)%60]

func village_photos():
 prefs.quality=2
 graphics()
 print("HOMES ",world.lots.slice(29))
 var i=world.groups[1][1]
 for k in 6:
  if k==0:i=world.groups[1][3]
  if k==1:i=world.groups[1][2]
  if k==2:i=world.groups[1][1]
  var close=k<3
  focus=world.lots[i][1] if close else world.centers[1]
  heading=world.models[i].rotation.y+[-.49,-.49,.27][k] if close else [-.48,-.88,.6][k-3]
  zoom=[5.6,5.35,4.66,15.,10.,15.][k]
  tilt=[25.,26.,24.,47.,32.,41.][k]
  prefs.hours=[8.8,15.7,19.72,10.,16.,19.8][k]
  illuminate()
  goal=focus
  pitch=tilt
  yaw=heading
  distance=zoom
  camera_step(1.)
  for j in 3:await get_tree().process_frame
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(OS.get_environment("ATLAS_OUTPUT")+"/farm"+str(k)+".png")
 get_tree().quit()
