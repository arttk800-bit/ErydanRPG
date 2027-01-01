extends CanvasLayer
const SAVE="user://landscape19.cfg"
const PAGES=["Графика","Камера","Лес","Стиль","Мир","Тест"]
const KEYS=[["preset","shadow","grass","effects","grade","resolution","fps","monitor"],["lens","weather","season","snow","clock","ambient","safe"],["forest","distance","tree_lod","height","mist","rays","glare","aa"],["style","blocks","budget"],["stones","shrubs","meadow","grass_mix","drifts","prints","leaves","fall"],[]]
var bench=preload("res://benchmark.gd").new()
var FIELDS={
 "stones":["Камни",["25 м","40 м","65 м","95 м","150 м","250 м"]],
 "shrubs":["Подлесок",["18 м","28 м","42 м","60 м","100 м","150 м"]],
 "meadow":["Дальность травы",["12 м","18 м","25 м","36 м","60 м","80 м","100 м"]],
 "grass_mix":["Разная высота",["Выкл.","До 300 %","До 500 %"]],
 "drifts":["Сугробы",["Выкл.","Низкие","Глубокие"]],
 "prints":["Следы в снегу",["Выкл.","Рельеф","Объём"]],
 "leaves":["Листопад",["Выкл.","Вкл."]],
 "fall":["Густота осадков",["Редкие","Обычные","Густые"]],
 "style":["Рендер",["Объёмный","Пиксельный"]],
 "blocks":["Пиксельная сетка",["Мелкая","Средняя","Крупная"]],
 "budget":["Нагрузка эффектов",["Легче","Баланс","Полная"]],
 "forest":["Детализация леса",["Стандарт","Реализм"]],
 "distance":["Дальность леса",["60 м","80 м","100 м","120 м","Авто","200 м","350 м","600 м","1 км","2 км","5 км","10 км"]],
 "tree_lod":["Детальные деревья",["20 м","36 м","52 м","70 м","95 м"]],
 "height":["Высота травы",["100 %","135 %","170 %","210 %"]],
 "mist":["Дымка вдали",["Выкл.","Лёгкая","Лесная","Плотная"]],
 "rays":["Солнечные лучи",["Выкл.","Мягкие","Обычные","Сильные"]],
 "glare":["Блики солнца",["Выкл.","Слабый","Обычный"]],
 "aa":["Сглаживание",["Выкл.","MSAA 2×","MSAA 4×"]],
 "preset":["Профиль",["Экономный","Средний","Высокий","Ультра","Реализм","Вручную"]],
 "shadow":["Тени",["Выкл.","Мягкие","Рельеф и лес"]],
 "grass":["Трава",["Выкл.","Редкая","Густая","Очень густая"]],
 "effects":["Частицы осадков",["Выкл.","Вкл."]],
 "grade":["Фильтр «Сумерки»",["Выкл.","Мягкий","Полный"]],
 "resolution":["Разрешение сцены",["360p","540p","720p","1080p"]],
 "fps":["Лимит кадров",["30 FPS","45 FPS","60 FPS","90 FPS","120 FPS","Авто 30–45"]],
 "monitor":["Производительность",["Скрыть","Показать"]],
 "safe":["Режим совместимости",["Выкл.","Вкл."]],
 "ambient":["Звуки окружения",["Выкл.","Тише","Обычные"]],
 "lens":["Камера",["Обзор","Ортография","От третьего лица","От первого лица"]],
 "weather":["Погода",["Авто","Ясно","Дождь","Снег","Метель"]],
 "snow":["Снежный покров",["Выкл.","Вкл."]],
 "season":["Сезон",["Авто","Весна","Лето","Осень","Зима"]],
 "clock":["Время суток",["Авто","Утро","Полдень","Вечер","Ночь"]],
}
const REALISM=4
const MANUAL=5
const PRESETS=[[0,0],[1,1],[2,2],[2,3],[2,3]]
var values={"stones":1,"shrubs":1,"meadow":2,"grass_mix":2,"drifts":2,"prints":1,"leaves":1,"fall":1,"style":0,"blocks":1,"budget":1,"forest":0,"distance":1,"tree_lod":1,"height":1,"mist":2,"rays":0,"glare":0,"aa":0,"safe":1,"ambient":2,"lens":0,"resolution":1,"monitor":0,"preset":2,"shadow":2,"grass":2,"effects":1,"grade":1,"fps":1,"weather":0,"snow":1,"season":0,"clock":0}
var world
var opened=false
var launch=Button.new()
var panel=PanelContainer.new()
var rows=VBoxContainer.new()
var tabs=[]
var labels={}
var page=0
var ink=Color("f1e4c8")
var gold=Color("eac780")
var muted=Color("afbfbc")
func box(bg,line):
 var s=StyleBoxFlat.new()
 s.bg_color=Color(bg)
 s.border_color=Color(line)
 s.set_border_width_all(1)
 s.set_corner_radius_all(7)
 return s
func button(b,caption,callback):
 b.text=caption
 b.focus_mode=Control.FOCUS_NONE
 b.custom_minimum_size=Vector2(62,58)
 b.add_theme_font_size_override("font_size",24)
 b.add_theme_color_override("font_color",ink)
 b.add_theme_stylebox_override("normal",box("1a2829fa","52615c"))
 b.add_theme_stylebox_override("hover",box("273737","b09a6b"))
 b.add_theme_stylebox_override("pressed",box("53442f","eac780"))
 b.pressed.connect(callback)
 return b
func label(t,color,sz=23):
 var l=Label.new()
 l.text=t
 l.add_theme_color_override("font_color",color)
 l.add_theme_font_size_override("font_size",sz)
 return l
func setup(scene):
 world=scene
 bench.setup(self)
 add_child(stats)
 stats.position=Vector2(24,101)
 stats.mouse_filter=Control.MOUSE_FILTER_IGNORE
 stats.add_theme_constant_override("outline_size",6)
 stats.add_theme_color_override("font_outline_color",Color("10191a"))
 layer=5
 var config=ConfigFile.new()
 if config.load(SAVE)==OK:
  for k in values:values[k]=clampi(int(config.get_value("graphics",k,values[k])),0,FIELDS[k][1].size()-1)
 var fresh=not config.has_section_key("graphics","fps")
 if not config.has_section_key("graphics","ambient"):
  values.fps=mini(values.fps,1)
  config.set_value("graphics","fps",values.fps)
  config.set_value("graphics","ambient",values.ambient)
  config.save(SAVE)
 if not config.has_section_key("graphics","auto41"):
  if fresh:values.fps=2
  elif values.safe and values.fps==1:values.fps=5
  config.set_value("graphics","auto41",true)
  config.set_value("graphics","fps",values.fps)
  config.save(SAVE)
 if not config.has_section_key("graphics","follow43") and values.lens==0:
  values.lens=2
 if not config.has_section_key("graphics","forest"):
  # Migrate old saves without overwriting their chosen resolution or camera.
  apply_forest_defaults(values.preset if values.preset!=MANUAL else 3)
  persist()
 # Select the new profile once. Save camera, time and gameplay preferences intact.
 if not config.has_section_key("graphics","forest47"):
  select_profile(REALISM)
  persist()
 if not config.has_section_key("graphics","outlook52"):
  values.distance=4
  persist()
 add_child(launch)
 button(launch,"",toggle)
 launch.icon=load("res://gear.svg")
 launch.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
 launch.set_anchors_preset(Control.PRESET_TOP_RIGHT)
 launch.offset_left=-100
 launch.offset_right=-24
 launch.offset_top=19
 launch.offset_bottom=91
 add_child(panel)
 panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
 panel.offset_left=-696
 panel.offset_right=-18
 panel.offset_top=12
 panel.offset_bottom=-12
 var bg=box("101a1afa","a68b5c")
 bg.content_margin_left=22
 bg.content_margin_right=22
 bg.content_margin_top=12
 bg.content_margin_bottom=12
 panel.add_theme_stylebox_override("panel",bg)
 panel.hide()
 var layout=VBoxContainer.new()
 layout.add_theme_constant_override("separation",10)
 panel.add_child(layout)
 var bar=HBoxContainer.new()
 layout.add_child(bar)
 var title=label("Настройки",gold,31)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 bar.add_child(title)
 bar.add_child(button(Button.new(),"  Готово  ",toggle))
 var nav=HBoxContainer.new()
 nav.add_theme_constant_override("separation",8)
 layout.add_child(nav)
 for i in PAGES.size():
  var b=button(Button.new(),PAGES[i],show_page.bind(i))
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  nav.add_child(b)
  tabs.append(b)
 layout.add_child(rows)
 rows.add_theme_constant_override("separation",6)
 show_page(0)
 apply()
func toggle():
 opened=!opened
 panel.visible=opened
 launch.visible=!opened
 world.fingers.clear()
 world.reset_pair()
func show_page(i):
 page=i
 for j in tabs.size():
  tabs[j].add_theme_stylebox_override("normal",box("4b3b27","d8b576") if i==j else box("1a2829","52615c"))
 for child in rows.get_children():
  rows.remove_child(child)
  child.queue_free()
 labels.clear()
 for k in KEYS[i]:
  var line=HBoxContainer.new()
  rows.add_child(line)
  var title=label(FIELDS[k][0],ink)
  title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  line.add_child(title)
  line.add_child(button(Button.new(),"‹",adjust.bind(k,-1)))
  var val=label(FIELDS[k][1][values[k]],gold,22)
  val.custom_minimum_size.x=204
  val.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  labels[k]=val
  line.add_child(val)
  line.add_child(button(Button.new(),"›",adjust.bind(k,1)))
 if i==5:bench.page(rows)
 if i==3:
  rows.add_child(label("Сетка 400 / 266 / 166p, в пределах разрешения.",muted,20))
  rows.add_child(label("В пиксельном режиме MSAA отключено.",muted,20))
  rows.add_child(label("Нагрузка меняет тени, лучи и изгиб травы.",muted,20))
 if i==1:
  rows.add_child(HSeparator.new())
  rows.add_child(label("Совместимость · до 540p и 60 FPS, без MSAA.",muted,20))
  rows.add_child(label("Без объёмных эффектов и фоновых звуков.",muted,20))
func apply_forest_defaults(index):
 values.forest=int(index==REALISM)
 values.distance=[0,0,1,2,4][index]
 values.tree_lod=[0,0,1,1,2][index]
 values.height=[0,1,1,1,2][index]
 values.mist=2
 values.rays=[0,0,1,2,2][index]
 values.glare=[0,0,0,1,1][index]
 values.aa=[0,0,0,1,2][index]
func select_profile(index):
 values.preset=index
 if index==MANUAL:return
 apply_forest_defaults(index)
 values.shadow=PRESETS[index][0]
 values.grass=PRESETS[index][1]
 values.safe=0
 values.grade=0 if index==REALISM else 1
 values.effects=1

func adjust(k,dir):
 values[k]=posmod(values[k]+dir,FIELDS[k][1].size())
 if k=="preset":select_profile(values[k])
 elif k in KEYS[2] or k in ["shadow","grass","safe","grade","effects"]:values.preset=MANUAL
 for key in labels:labels[key].text=FIELDS[key][1][values[key]]
 if k=="resolution":world.resize()
 elif k!="lens":apply()
 persist()
func persist():
 var config=ConfigFile.new()
 config.set_value("graphics","forest47",true)
 config.set_value("graphics","auto41",true)
 config.set_value("graphics","follow43",true)
 config.set_value("graphics","outlook52",true)
 for key in values:config.set_value("graphics",key,values[key])
 config.save(SAVE)
func apply():
 Engine.max_fps=[30,45,60,90,120,45][values.fps]
 if values.safe:Engine.max_fps=mini(60,Engine.max_fps)

 var detailed=values.forest==1
 world.flora.configure_ranges(values)
 world.flora.set_grass_height([1.,1.35,1.70,2.1][values.height])
 world.flora.set_realism(detailed)
 world.mat.set_shader_parameter("realism",detailed)
 for m in (world.link.hunt.canopies if world.link.hunt else []):
  if m.shader==preload("res://wood/scan.gdshader"):m.set_shader_parameter("realism",detailed)
 # Wrobot Jungle.tscn cascade blending, rescaled for the short forest camera.
 var sun=world.sky
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if detailed else DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_split_1=.105
 sun.directional_shadow_split_2=.26
 sun.directional_shadow_split_3=.54
 sun.directional_shadow_blend_splits=detailed
 sun.directional_shadow_fade_start=.9
 world.vp.msaa_3d=Viewport.MSAA_DISABLED if values.safe or values.style==1 else [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][values.aa]
 var tier=mini(values.budget,1) if values.style==1 else values.budget
 RenderingServer.directional_shadow_atlas_set_size([1024,2048,4096][tier],true)
 world.flora.set_budget(tier)
 world.follow.set_samples(tier)
 world.apply_style()
 world.resize()
 world.mat.set_shader_parameter("shade_mode",mini(values.shadow,1) if values.safe else values.shadow)
 world.grade.set_shader_parameter("strength",[0.,.56,1.][values.grade])
 for m in [world.mat,world.flora.material,world.flora.undergrowth]:
  m.set_shader_parameter("bias",0.)
 world.flora.set_grass(mini(values.grass,2) if values.safe else values.grass)
 world.weather.mode=values.weather
 world.weather.season=values.season
 world.weather.accumulation=values.snow==1
 world.running_clock=values.clock==0
 if values.clock:world.hour=[0.,8.25,12.,17.2,22.][values.clock]
 world.light_at(world.hour)
var stats=label("",Color("fff4dc"),20)
var timer=0.
var slow=0.
var idle_time=0.
var previous=Vector2.INF
var prev_yaw=0.
func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:bench.cancel()
func _process(delta):
 bench.tick(Time.get_ticks_usec())
 if values.fps==5:
  var l=world.link
  var fighting=l.hunt.active() and l.pos[0].distance_to(l.hunt.CAMP)<.24
  if fighting or previous.distance_squared_to(world.target)>.000000001 or prev_yaw!=world.yaw or world.follow.look_id!=-99 or not world.fingers.is_empty():
   idle_time=0.
  else:idle_time+=delta
  previous=world.target
  prev_yaw=world.yaw
  var cap=30 if idle_time>1.6 or opened or l.hunt.modal.visible else 45
  if Engine.max_fps!=cap:Engine.max_fps=cap
 stats.visible=values.monitor==1
 if not stats.visible:return
 timer+=delta
 slow=maxf(slow,delta)
 if timer<.5:return
 var mem=OS.get_static_memory_usage()/1048576.
 var memory="   Godot %.0f МБ"%mem if mem>0 else ""
 stats.text="%d FPS   Макс. кадр %.1f мс%s\nВ очереди %d   Участков %d"%[Engine.get_frames_per_second(),slow*1000.,memory,world.flora.waiting,world.flora.chunks.size()]
 timer=0.
 slow=0.
