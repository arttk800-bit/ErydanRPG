extends CanvasLayer
const SAVE="user://landscape19.cfg"
const PAGES=["Графика","Камера","Лес","Стиль","Мир","Тест","Деревья","Свет","Дальность","Профили"]
const KEYS=[
 ["preset","resolution","fps","cap","shadow","aa","budget","effects","safe","monitor"],
 ["lens","fov","arm","weather","season","snow","clock","ambient"],
 ["forest","ground","blades","beds","grass","density","height","grass_mix"],
 ["art","style","blocks","pixel_tex","atlas_size","beam_steps","segments","grade","contrast","saturation","warmth"],
 ["rock_size","plant_size","drifts","prints","leaves","leaf_amount","fall"],
 [],
 ["tree_shape","tree_height","tree_width","tilt","boughs","young","bark","leaf_light"],
 ["light","direct","ambient_power","cascade","shade_depth","mist","rays","glare"],
 ["automatic","distance","trees_end","tree_lod","meadow","shrubs","stones","shadow_end"],
 []]
# Optional physical overrides preserve old preset indices for existing saves.
const SCALE={
 "beam_steps":["Слои лучей",2,24,1,""],"segments":["Сегменты травы",2,4,1,""],
 "pixel_tex":["Шаг текстур",50,350,5,"%"],"cap":["Точный лимит",20,144,1," FPS"],
 "drifts":["Сугробы",0,160,1,"%"],"fall":["Осадки",0,100,1,"%"],"leaf_amount":["Листопад",0,100,1,"%"],
 "resolution":["Высота кадра",240,1440,10,"p"],"blocks":["Пиксельная сетка",96,720,2,"p"],
 "fov":["Поле зрения",50,120,1,"°"],"arm":["Камера сзади",50,180,1,"%"],
 "grade":["Сумерки",0,100,1,"%"],"contrast":["Контраст",50,150,1,"%"],
 "saturation":["Насыщенность",0,180,1,"%"],"warmth":["Теплота",-50,50,1,"%"],
 "tree_shape":["Форма крон",0,100,1,"%"],"tree_height":["Высота деревьев",40,250,1,"%"],
 "tree_width":["Ширина деревьев",40,220,1,"%"],"tilt":["Наклон стволов",0,180,1,"%"],
 "boughs":["Нижние ветви",0,100,1,"%"],"young":["Молодые ели",0,100,1,"%"],
 "rock_size":["Размер камней",50,200,1,"%"],"plant_size":["Размер подлеска",30,220,1,"%"],
 "beds":["Лесной покров",0,100,1,"%"],"density":["Плотность травы",10,150,1,"%"],
 "height":["Высота травы",25,500,5,"%"],"direct":["Свет солнца",0,200,1,"%"],
 "ambient_power":["Свет в тени",10,200,1,"%"],"shade_depth":["Сила теней",0,100,1,"%"],
 "mist":["Дымка",0,150,1,"%"],"rays":["Лучи солнца",0,150,1,"%"],"glare":["Блики",0,150,1,"%"],
 "distance":["Горизонт",30,30000,10," м"],"trees_end":["Ближний лес",30,400,1," м"],
 "tree_lod":["Детальные ели",10,95,1," м"],"meadow":["Трава",5,130,1," м"],
 "shrubs":["Подлесок",5,250,1," м"],"stones":["Камни",5,400,1," м"],"shadow_end":["Тени",5,150,1," м"]}
const LEGACY={"pixel_tex":[100,150,240],"cap":[30,45,60,90,120,45],"drifts":[0,48,100],"fall":[23,53,100],"leaf_amount":[27,58,100],"distance":[60,80,100,120,5000,200,350,600,1000,2000,5000,10000],"tree_lod":[20,36,52,70,95],"stones":[25,40,65,95,150,250],"shrubs":[18,28,42,60,100,150],"meadow":[12,18,25,36,60,80,100],"height":[100,135,170,210],"resolution":[360,540,720,1080],"blocks":[400,266,166],"rays":[0,50,74,100],"glare":[0,50,100],"grade":[0,56,100],"mist":[0,35,70,100]}
const SWITCH={"ground":"Материал земли","blades":"Модель травы","bark":"Кора и корни","leaf_light":"Свет на хвое","light":"Свет в лесу","cascade":"Каскады теней","automatic":"Дальность"}
var fine={}
var slots={}
var sliders={}
var pending=false
var scroll=ScrollContainer.new()
func number(k):
 if fine.has(k):return fine[k]
 if k=="beam_steps":return [8,16,24][tier()]
 if k=="segments":return tier()+2
 if k=="pixel_tex":return LEGACY[k][values.blocks]
 if k=="cap":return LEGACY[k][values.fps]
 if k=="leaf_amount":return LEGACY[k][values.fall]
 if LEGACY.has(k):return LEGACY[k][values[k]]
 if k in ["tree_shape","tilt","boughs","young","beds"]:return values.forest*100
 if k=="trees_end":return 400
 if k=="shadow_end":return 46 if enabled("cascade") else 24.5
 if k=="warmth":return 0
 return 100
func tier():return mini(values.budget,1) if values.style==1 else values.budget
func factor(k):return number(k)*.01
func enabled(k):return fine.get(k,int(values.distance==4) if k=="automatic" else values.forest)==1
func describe(k):
 if SWITCH.has(k):
  if k=="automatic":return "Авто" if enabled(k) else "Вручную"
  return "Реализм" if enabled(k) else "Стандарт"
 if SCALE.has(k):return str(number(k))+SCALE[k][4]
 return str(FIELDS[k][1][values[k]])
func validate(d):
 var out={}
 if d is Dictionary:
  for k in d:
   if not (d[k] is int or d[k] is float):continue
   if SCALE.has(k):out[k]=clampi(roundi(d[k]),SCALE[k][1],SCALE[k][2])
   elif SWITCH.has(k):out[k]=clampi(int(d[k]),0,1)
 return out
var bench=preload("res://benchmark.gd").new()
var FIELDS={
 "atlas_size":["Карта теней",["По нагрузке","1024","2048","4096"]],
 "stones":["Камни",["25 м","40 м","65 м","95 м","150 м","250 м"]],
 "shrubs":["Подлесок",["18 м","28 м","42 м","60 м","100 м","150 м"]],
 "meadow":["Дальность травы",["12 м","18 м","25 м","36 м","60 м","80 м","100 м"]],
 "grass_mix":["Разная высота",["Выкл.","До 300 %","До 500 %"]],
 "drifts":["Сугробы",["Выкл.","Низкие","Глубокие"]],
 "prints":["Следы в снегу",["Выкл.","Рельеф","Объём"]],
 "leaves":["Листопад",["Выкл.","Вкл."]],
 "fall":["Густота осадков",["Редкие","Обычные","Густые"]],
 "art":["Оформление",["Классика","Север"]],
 "style":["Рендер",["Объёмный","Пиксельный","Пикс. текстуры"]],
 "blocks":["Пиксельная сетка",["Мелкая","Средняя","Крупная"]],
 "budget":["Нагрузка эффектов",["Легче","Баланс","Полная"]],
 "forest":["База леса",["Стандарт","Реализм"]],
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
 "fps":["Лимит кадров",["30 FPS","45 FPS","60 FPS","90 FPS","120 FPS","Авто 30–45","Свой"]],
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
var values={"art":1,"atlas_size":0,"stones":1,"shrubs":1,"meadow":2,"grass_mix":2,"drifts":2,"prints":1,"leaves":1,"fall":1,"style":0,"blocks":1,"budget":1,"forest":0,"distance":1,"tree_lod":1,"height":1,"mist":2,"rays":0,"glare":0,"aa":0,"safe":1,"ambient":2,"lens":0,"resolution":1,"monitor":0,"preset":2,"shadow":2,"grass":2,"effects":1,"grade":1,"fps":1,"weather":0,"snow":1,"season":0,"clock":0}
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
  fine=validate(config.get_value("custom","fine",{}))
  var saved=config.get_value("custom","slots",{})
  if saved is Dictionary:slots=saved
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
 var title=label("Настройки",gold,29)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 bar.add_child(title)
 bar.add_child(button(Button.new(),"  Готово  ",toggle))
 var nav=GridContainer.new()
 nav.columns=5
 nav.add_theme_constant_override("h_separation",6)
 layout.add_child(nav)
 for i in PAGES.size():
  var b=button(Button.new(),PAGES[i],show_page.bind(i))
  b.add_theme_font_size_override("font_size",21)
  b.custom_minimum_size.y=48
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  nav.add_child(b)
  tabs.append(b)
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 layout.add_child(scroll)
 scroll.add_child(rows)
 rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 rows.add_theme_constant_override("separation",6)
 show_page(0)
 apply()
func toggle():
 finish_slide()
 opened=!opened
 panel.visible=opened
 launch.visible=!opened
 world.fingers.clear()
 world.reset_pair()
func show_page(i):
 finish_slide()
 page=i
 for j in tabs.size():
  tabs[j].add_theme_stylebox_override("normal",box("4b3b27","d8b576") if i==j else box("1a2829","52615c"))
 for child in rows.get_children():
  rows.remove_child(child)
  child.queue_free()
 labels.clear()
 sliders.clear()
 scroll.scroll_vertical=0
 for k in KEYS[i]:
  var line=HBoxContainer.new()
  rows.add_child(line)
  var title=label(SCALE[k][0] if SCALE.has(k) else (SWITCH[k] if SWITCH.has(k) else FIELDS[k][0]),ink,21)
  title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  line.add_child(title)
  var val=label(describe(k),gold,21)
  val.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  labels[k]=val
  if SCALE.has(k):
   val.custom_minimum_size.x=96
   line.add_child(val)
   var less=button(Button.new(),"−",nudge.bind(k,-1))
   var more=button(Button.new(),"+",nudge.bind(k,1))
   for b in [less,more]:
    b.custom_minimum_size=Vector2(48,52)
    b.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
   line.add_child(less)
   var slider=HSlider.new()
   slider.custom_minimum_size=Vector2(197,52)
   slider.min_value=SCALE[k][1]
   slider.max_value=SCALE[k][2]
   slider.step=SCALE[k][3]
   slider.exp_edit=k=="distance"
   slider.value=number(k)
   slider.scrollable=false
   slider.add_theme_stylebox_override("slider",box("344643","52615c"))
   slider.add_theme_stylebox_override("grabber_area",box("bc9657","eac780"))
   for part in ["slider","grabber_area"]:
    var style=slider.get_theme_stylebox(part)
    style.content_margin_top=4
    style.content_margin_bottom=4
   slider.value_changed.connect(slide.bind(k))
   slider.drag_ended.connect(finish_slide)
   sliders[k]=slider
   line.add_child(slider)
   line.add_child(more)
  else:
   line.add_child(button(Button.new(),"‹",adjust.bind(k,-1)))
   val.custom_minimum_size.x=205
   line.add_child(val)
   line.add_child(button(Button.new(),"›",adjust.bind(k,1)))
 if i==9:
  for id in ["A","B"]:
   var line=HBoxContainer.new()
   rows.add_child(line)
   line.add_child(button(Button.new()," Сохранить "+id+" ",slot.bind(id,true)))
   var load_btn=button(Button.new()," Применить "+id+" ",slot.bind(id,false))
   load_btn.disabled=not slots.has(id)
   line.add_child(load_btn)
  rows.add_child(label("Слоты сохраняют все вкладки, включая погоду.",muted,20))
 if i==0:rows.add_child(label("Точный лимит включает режим «Свой».",muted,19))
 if i==8:
  rows.add_child(label("Сдвиг горизонта включает ручной режим.",muted,20))
  rows.add_child(label("За 400 м остаются силуэты крон и рельеф.",muted,20))
 if i==6:
  var tree_bar=HBoxContainer.new()
  rows.add_child(tree_bar)
  rows.move_child(tree_bar,0)
  tree_bar.add_child(label("Только деревья",muted,20))
  for j in 2:
   var b=button(Button.new(),[" Стандарт "," Реализм "][j],tree_base.bind(j))
   b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   b.add_theme_font_size_override("font_size",21)
   tree_bar.add_child(b)
 if i==2:rows.add_child(label("База леса сбросит его отдельные настройки.",muted,20))
 if i==5:bench.page(rows)
 if i==3:
  rows.add_child(label("Сетка ограничена высотой 3D-кадра.",muted,20))
  rows.add_child(label("В пиксельном режиме MSAA отключено.",muted,20))
  rows.add_child(label("Нагрузка сбрасывает карту теней, слои и сегменты.",muted,20))
 if i==1:
  rows.add_child(HSeparator.new())
  rows.add_child(label("Совместимость · до 540p и 60 FPS, без MSAA.",muted,20))
  rows.add_child(label("Без объёмных эффектов и фоновых звуков.",muted,20))
func tree_base(mode):
 for k in KEYS[6]:
  fine[k]=100 if k in ["tree_height","tree_width"] else (mode if SWITCH.has(k) else mode*100)
 values.preset=MANUAL
 apply()
 persist()
 show_page(6)
func slot(id,writing):
 if writing:slots[id]=[values.duplicate(),fine.duplicate()]
 else:
  var data=slots[id]
  if not data is Array or data.size()!=2 or not data[0] is Dictionary:return
  for k in values:values[k]=clampi(int(data[0].get(k,values[k])),0,FIELDS[k][1].size()-1)
  fine=validate(data[1])
  apply()
 persist()
 show_page(page)
 rows.add_child(label(("Сохранено в " if writing else "Применено из ")+id,gold))
func nudge(k,d):
 sliders[k].value+=d*SCALE[k][3]
 finish_slide(true)
func slide(v,k):
 fine[k]=roundi(v)
 if k=="cap":
  values.fps=6
  labels.fps.text=describe("fps")
 if k=="distance":
  fine.automatic=0
  labels.automatic.text=describe("automatic")
 values.preset=MANUAL
 if labels.has("preset"):labels.preset.text=describe("preset")
 labels[k].text=describe(k)
 pending=true
func finish_slide(_changed=true):
 if not pending:return
 pending=false
 apply()
 persist()
func reset_forest():
 for k in ["ground","blades","bark","leaf_light","light","cascade","tree_shape","tilt","young","beds","boughs","tree_height","tree_width"]:fine.erase(k)
func apply_forest_defaults(index):
 reset_forest()
 for k in ["automatic","distance","tree_lod","height","mist","rays","glare","grade","shade_depth","shadow_end","density","direct","ambient_power","warmth","saturation","contrast"]:fine.erase(k)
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
 finish_slide()
 if SWITCH.has(k):fine[k]=int(not enabled(k))
 else:
  values[k]=posmod(values[k]+dir,FIELDS[k][1].size())
  fine.erase(k)
 if k=="fps" and values.fps!=6:fine.erase("cap")
 if k=="budget":
  fine.erase("beam_steps")
  fine.erase("segments")
  values.atlas_size=0
 if k=="forest":reset_forest()
 if k=="preset":select_profile(values[k])
 elif SWITCH.has(k) or k in KEYS[2] or k in ["shadow","safe","grade","effects"]:values.preset=MANUAL
 for key in labels:
  labels[key].text=describe(key)
  if sliders.has(key):sliders[key].set_value_no_signal(number(key))
 if k=="resolution":world.resize()
 elif k!="lens":apply()
 persist()
func persist():
 var config=ConfigFile.new()
 config.set_value("graphics","forest47",true)
 config.set_value("graphics","auto41",true)
 config.set_value("graphics","follow43",true)
 config.set_value("graphics","outlook52",true)
 config.set_value("custom","fine",fine)
 config.set_value("custom","slots",slots)
 for key in values:config.set_value("graphics",key,values[key])
 config.save(SAVE)
func apply():
 Engine.max_fps=number("cap")
 if values.safe:Engine.max_fps=mini(60,Engine.max_fps)

 var detailed=enabled("cascade")
 if world.link.hunt:world.link.hunt.woods_view.last=Vector3.INF
 world.flora.configure_ranges(self)
 for material in [world.mat,world.grade,world.flora.undergrowth,world.flora.meadow_mat]:
  material.set_shader_parameter("north",values.art==1)
 world.flora.set_grass_height(factor("height"))
 world.flora.set_realism(enabled("blades"))
 world.mat.set_shader_parameter("realism",enabled("ground"))
 for m in (world.link.hunt.canopies if world.link.hunt else []):
  m.set_shader_parameter("north",values.art==1)
  if m.shader==preload("res://wood/scan.gdshader"):
   m.set_shader_parameter("realism",enabled("bark"))
   m.set_shader_parameter("leaf_light",enabled("leaf_light"))
 # Wrobot Jungle.tscn cascade blending, rescaled for the short forest camera.
 var sun=world.sky
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if detailed else DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_split_1=.105
 sun.directional_shadow_split_2=.26
 sun.directional_shadow_split_3=.54
 sun.directional_shadow_blend_splits=detailed
 sun.directional_shadow_fade_start=.9
 world.vp.msaa_3d=Viewport.MSAA_DISABLED if values.safe or values.style==1 else [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][values.aa]
 var atlas=tier() if values.atlas_size==0 else values.atlas_size-1
 RenderingServer.directional_shadow_atlas_set_size([1024,2048,4096][atlas],true)
 world.flora.set_budget(number("segments")-2)
 world.follow.set_samples(number("beam_steps"))
 world.apply_style()
 world.resize()
 world.mat.set_shader_parameter("shade_mode",mini(values.shadow,1) if values.safe else values.shadow)
 world.grade.set_shader_parameter("strength",factor("grade"))
 world.grade.set_shader_parameter("tuning",Vector3(factor("contrast"),factor("saturation"),factor("warmth")))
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
