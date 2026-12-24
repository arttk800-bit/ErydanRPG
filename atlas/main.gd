extends Node
const Terrain=preload("res://relief.gd")
const PRESETS=[
 [Vector2(7,-12),107.,.06,20.],
 [Vector2(-7,-77),70.,-.74,19.],
 [Vector2(16,123),70.,2.8,33.],
 [Vector2(0,-11),527.,0.,81.],
 [Terrain.SITES[0],29.,.29,43.],
 [Terrain.SITES[1],17.,-.45,34.]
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
const Place=preload("res://settlement.gd")
const NAMES=["Ирмград","Златое"]
const CAPS=[30,45,60,90,120]
var towns=[]
var shop=-1
var note=""
var tap=-100
var tap_start=Vector2.ZERO
var pixel=ColorRect.new()
var company=preload("res://company.gd").new()
var follow=false
var prefs={"pixel":false,"camp":Vector2(-11,10),"cap":2,"coins":20,"grain":0,"quality":1,"motion":true,"shadows":true,"fps":false,"time":0}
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
 var cfg=ConfigFile.new()
 if cfg.load(CFG)==OK:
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
 for i in 2:
  var village=Place.new()
  terrain.add_child(village)
  var point=Terrain.SITES[i]
  village.position=Vector3(point.x,terrain.altitude(point.x,point.y),point.y)
  village.build(i==0)
  towns.append(village)
 terrain.add_child(company)
 company.setup(terrain)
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
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.shadow_bias=.12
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
 pixel.visible=prefs.pixel
 var q=prefs.quality
 get_viewport().scaling_3d_scale=[.59,.78,1.][q]
 Engine.max_fps=CAPS[prefs.cap]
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
 if not test and not capture:save_prefs()

func save_prefs():
 prefs.camp=company.point
 var cfg=ConfigFile.new()
 for k in prefs:cfg.set_value("graphics",k,prefs[k])
 cfg.save(CFG)

func preset(index,instant=false):
 follow=false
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
 var low=maxf(2.6,ground+1.65)
 var target=maxf(0,terrain.altitude(focus.x,focus.y))*4.
 var guard=low
 var reach=clampf(distance*.115,1.3,12.)
 for k in 8:
  var offset=Vector2.from_angle(k*TAU/8.)
  var p=focus+offset*reach
  target+=maxf(0,terrain.altitude(p.x,p.y))
  p=eye+offset*minf(4.,reach)
  guard=maxf(guard,terrain.altitude(p.x,p.y)+1.2)
 # Smooth only the terrain offset, keep zoom and tilt in sync.
 target=maxf(guard-high,target/12.+.6)
 if dt>=.9:elevation=target
 else:
  var rate=clampf(distance*.39,6.,66.)
  elevation=move_toward(elevation,lerpf(elevation,target,1.-exp(-dt*5.)),rate*dt)
 elevation=maxf(elevation,low-high)
 camera.position=Vector3(eye.x,clampf(high+elevation,2.6,625.),eye.y)
 camera.rotation=Vector3(-angle,yaw,0)
 env.fog_density=.46/maxf(204.,distance*2.48+136.)
 sun.directional_shadow_max_distance=minf(445.,distance*1.72+45.)
 sun.shadow_enabled=prefs.shadows and distance<285.

func _process(dt):
 if not loading:
  if not settings:
   var arrival=company.march(minf(.1,dt))
   if arrival>=0:
    command(4+arrival)
   if company.paused and prefs.camp!=company.point and not test and not capture:save_prefs()
   if follow:goal=company.point
   camera_step(minf(.1,dt))
   if not company.paused or company.timer>0:hud.queue_redraw()
   for village in towns:
    var close=camera.position.distance_squared_to(village.position)<4900
    if close:village.tick(minf(dt,.1))
    if village.people[0][0].visible!=close:
     for person in village.people:person[0].visible=close
   if distance>23 or not fingers.is_empty() or focus.distance_to(goal)>.002 or abs(distance-zoom)>.002 or abs(yaw-heading)>.002 or abs(pitch-tilt)>.002:hud.queue_redraw()
  hint=maxf(0,hint-dt)
  idle+=dt
 if loading or hint>0 or idle>.25:
  idle=0
  hud.queue_redraw()

func _notification(what):
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  if not loading and not test and not capture:save_prefs()
  fingers.clear()
  grabbed=-100
 if what==NOTIFICATION_WM_GO_BACK_REQUEST:
  if settings:settings=false
  elif shop>=0:shop=-1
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
    if shop>=0:command("close")
    else:
     var hit=pick_ground(p)
     if hit==Vector2.INF:company.alert("Выбери участок суши")
     else:
      for i in 2:
       if hit.distance_to(Terrain.SITES[i])<(11.5 if i==0 else 7.):
        command(4+i)
        return
      if company.at(hit).y<.12:company.alert("Выбери участок суши")
      else:company.order(hit)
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
   zoom=clampf(zoom*a.length()/b.length(),5.,542.)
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
   zoom=clampf(zoom*(.86 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.16),5.,542.)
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
  "close":shop=-1
  "squad":
   follow=true
   active=-1
   hint=0
   goal=company.point
   zoom=29.
   tilt=48.
  "go":
   if company.order(company.GATES[shop],shop):
    shop=-1
    command("squad")
   else:note=company.message
  "formation":
   company.formation=(company.formation+1)%3
   company.pose(0.)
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
  "buy","sell":
   if shop<0 or not company.near_gate(shop):return
   var price=5 if shop==0 else 3
   if id=="buy" and prefs.coins<price:note="Не хватает монет"
   elif id=="sell" and prefs.grain<1:note="Нет зерна для продажи"
   else:
    var n=1 if id=="buy" else -1
    prefs.coins-=n*price
    prefs.grain+=n
    note="Куплен мешок зерна" if n>0 else "Продан мешок зерна"
    if not test and not capture:save_prefs()
  "rest":
   if shop<0 or not company.near_gate(shop):return
   prefs.time=(prefs.time+1)%3
   note=["Наступил день","Закат","Сумерки"][prefs.time]
   graphics()
  "cap":
   prefs.cap=(prefs.cap+1)%CAPS.size()
   graphics()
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
  _:
   shop=id-4 if id>=4 else -1
   hint=0
   note=""
   preset(id)
 hud.queue_redraw()

func label(s,p,sz=23,col=PAPER):
 var f=ThemeDB.fallback_font
 var base=(p+Vector2(-f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5,sz*.34)).round()
 hud.draw_string_outline(f,base,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color("00000091"))
 hud.draw_string(f,base,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func button(s,p,w,id,chosen=false):
 var bh=55 if settings and w==279 else 64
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
 if settings:
  hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color("0910148e"))
  var r=Rect2(m-Vector2(370,317),Vector2(740,634))
  hud.draw_rect(r,Color("111b1efc"))
  hud.draw_rect(r,GOLD,false,1.5)
  label("Настройки карты",m-Vector2(0,257),34,GOLD)
  for i in 7:
   var y=-200+i*62
   label(["Рендер","Детализация","Лимит FPS","Время суток","Тени","Ветер и волны","Счётчик FPS"][i],m+Vector2(-155,y))
   button(["Пиксельный" if prefs.pixel else "Обычный",["Низкая","Средняя","Высокая"][prefs.quality],str(CAPS[prefs.cap]),["День","Закат","Сумерки"][prefs.time],"Вкл." if prefs.shadows else "Выкл.","Вкл." if prefs.motion else "Выкл.","Вкл." if prefs.fps else "Выкл."][i],m+Vector2(164,y),279,["pixel","quality","cap","time","shadows","motion","fps"][i])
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
 if shop>=0:
  var c=Vector2(w-222,m.y+18)
  var panel=Rect2(c-Vector2(182,238),Vector2(364,476))
  hud.draw_rect(panel,DARK)
  hud.draw_rect(panel,GOLD,false,1.5)
  label(NAMES[shop],c-Vector2(0,200),32,GOLD)
  label("Город · рынок" if shop==0 else "Деревня · мельница",c-Vector2(0,158),21)
  label("Монеты  %d    Зерно  %d" % [prefs.coins,prefs.grain],c-Vector2(0,113),23)
  if not company.near_gate(shop):
   label("Отряд за пределами поселения",c-Vector2(0,57),19)
   button("Идти сюда",c+Vector2(0,18),304,"go",true)
   label(note,c+Vector2(0,109),19,GOLD)
   button("К карте",c+Vector2(0,193),304,"close")
   return
  var price=5 if shop==0 else 3
  button("Купить зерно  −%d" % price,c-Vector2(0,56),304,"buy")
  button("Продать зерно  +%d" % price,c+Vector2(0,18),304,"sell")
  button("Отдохнуть",c+Vector2(0,92),304,"rest")
  label(note,c+Vector2(0,145),19,GOLD)
  button("К карте",c+Vector2(0,193),304,"close",true)
  return
 draw_route()
 button(["Клин","Шеренга","Колонна"][company.formation],Vector2(m.x-333,56),141,"formation")
 button("Отряд · 5",Vector2(m.x-176,56),154,"squad",follow)
 button("Дальше" if company.paused and not company.path.is_empty() else "Пауза",Vector2(m.x-22,56),138,"pause",company.paused)
 button("×"+str(company.SPEED[company.pace]),Vector2(m.x+99,56),90,"pace")
 button("Стоп",Vector2(m.x+216,56),128,"stop")
 for j in 6:
  button(["Долина","Озеро","Побережье","Обзор","Ирмград","Златое"][j],Vector2(m.x+(j-2.5)*182,h-58),170,j,j==active)
 if distance>32:
  for i in 2:
   var pt=towns[i].position+Vector3.UP*3.
   if camera.is_position_behind(pt):continue
   var loc=camera.unproject_position(pt)-Vector2(0,37)
   if loc.x<88 or loc.x>w-88 or loc.y<138 or loc.y>h-(214 if hint>0 else 136):continue
   if i==1 and loc.distance_to(camera.unproject_position(towns[0].position+Vector3.UP*3.)-Vector2(0,37))<155:continue
   button(NAMES[i],loc,149,4+i)
 if company.timer>0:
  hud.draw_rect(Rect2(m.x-232,h-173,464,60),DARK)
  label(company.message,Vector2(m.x,h-143),22,GOLD)
 elif hint>0:
  var r=Rect2(m.x-542,h-173,1084,60)
  hud.draw_rect(r,DARK)
  label("Касание земли — идти. Один палец — сдвиг. Два — масштаб, поворот и наклон.",r.get_center(),21)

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
 for i in ([4,1,0] if ui_preview else [4,5,0]):
  if ui_preview:
   prefs.pixel=i==4
   graphics()
   shop=-1
   if i==0:
    company.order(company.GATES[1],1)
    company.paused=true
   hint=0
   settings=i==1
   hud.queue_redraw()
  preset(i,true)
  if not ui_preview and i==0:
   company.order(company.GATES[1],1)
   for k in 3000:
    company.march(1./60)
    if company.point.x>=21:break
   company.paused=true
   focus=company.point
   goal=focus
   distance=9.
   zoom=distance
   pitch=34.
   tilt=pitch
   yaw=-.6
   heading=yaw
  camera_step(1)
  for j in 3:await get_tree().process_frame
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(OS.get_environment("ATLAS_OUTPUT")+"/view"+str(i+int(ui_preview)*10)+".png")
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
 command(5)
 command("buy")
 if prefs.grain!=0:bad+=1
 for site in [1,0]:
  if not company.order(company.GATES[site],site):
   bad+=1
   print("UNREACHABLE ",site)
   continue
  print("ROUTE ",site," ",company.path.size()," bridge ",company.path.has(Vector2(21,11)))
  if not company.path.has(Vector2(21,11)):bad+=1
  command("pause")
  var old=company.point
  company.march(.1)
  if old!=company.point:bad+=1
  command("pause")
  var arrived=-1
  for k in 8000:
   arrived=company.march(1./60)
   if arrived>=0:break
  if arrived!=site or not company.paused:bad+=1
  if site==1:command("buy")
 if prefs.grain!=1 or prefs.coins!=17:bad+=1
 command("close")
 command(4)
 command("sell")
 command("sell")
 if prefs.coins!=22 or prefs.grain!=0:bad+=1
 for village in towns:
  var first=village.people[0][0].position
  for k in 120:village.tick(.016)
  if first.distance_to(village.people[0][0].position)<.1:bad+=1
 preset(3,true)
 camera_step(1)
 for i in [4,5,0,3]:
  preset(i)
  for k in 180:
   camera_step(1./60)
   var pos=camera.position
   if pos.y<2.59 or pos.y>625.01 or pos.y<terrain.altitude(pos.x,pos.z)+1.6:bad+=1
  if i>=4 and camera.unproject_position(towns[i-4].position).distance_to(hud.size/2)>130:bad+=1
 preset(0,true)
 camera_step(1)
 # A nearer hillside obscures this point from the valley preset.
 var hidden=Vector2(-5,12)
 var front=pick_ground(camera.unproject_position(company.at(hidden)))
 if front==Vector2.INF or front.y<14 or front.y>16:bad+=1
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
 print("CAMERA_FAILURES ",bad)
 get_tree().quit(1 if bad else 0)
