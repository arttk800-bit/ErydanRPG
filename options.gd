extends CanvasLayer
const SAVE="user://display.cfg"
const PAGES=["Графика","Погода","Отряды","Карта"]
const KEYS=[["preset","shadow","grass","effects","grade","fps"],["weather","season","snow","clock"],["limit","enemies","count","cap","scale","spacing","formation"],[]]
var FIELDS={
 "preset":["Профиль",["Экономный","Средний","Высокий","Ультра","Вручную"]],
 "shadow":["Тени",["Выкл.","Мягкие","Рельеф и лес"]],
 "grass":["Трава",["Выкл.","Редкая","Густая","Очень густая"]],
 "limit":["Свои отряды",[]],
 "effects":["Частицы осадков",["Выкл.","Вкл."]],
 "grade":["Фильтр «Сумерки»",["Выкл.","Мягкий","Полный"]],
 "fps":["Лимит кадров",["30 FPS","45 FPS","60 FPS","90 FPS","120 FPS"]],
 "weather":["Погода",["Авто","Ясно","Дождь","Снег","Метель"]],
 "snow":["Снежный покров",["Выкл.","Вкл."]],
 "season":["Сезон",["Авто","Весна","Лето","Осень","Зима"]],
 "clock":["Время суток",["Авто","Утро","Полдень","Вечер","Ночь"]],
 "formation":["Построение",["Авто","Колонна","Пары","Клин","Шеренги"]],
 "count":["Бойцов у всех",["Авто"]],
 "enemies":["Налётчики",[]],
 "cap":["Пешек на отряд",["32","64","100","200","300","500","750","1000"]],
 "scale":["Рост пешек",["60 %","80 %","100 %","120 %"]],
 "spacing":["Шаг колонны",["Плотный","Обычный","Свободный"]]}
const PRESETS=[[0,0,0],[1,1,1],[2,2,2],[2,3,3]]
var values={"limit":50,"enemies":13,"cap":3,"formation":0,"preset":2,"shadow":2,"grass":2,"effects":1,"grade":1,"fps":2,"weather":0,"snow":1,"season":0,"clock":0,"count":0,"scale":0,"spacing":1}
var world
var opened=false
var launch=Button.new()
var panel=PanelContainer.new()
var rows=VBoxContainer.new()
var tabs=[]
var labels={}
var page=0
var orders=VBoxContainer.new()
var speeds=HBoxContainer.new()
const RATES=[0.,.5,1.,2.,4.]
func speed(index):
 world.rate=RATES[index]
 for i in speeds.get_child_count():
  var btn=speeds.get_child(i)
  btn.add_theme_stylebox_override("normal",box("57442a","e3bc76") if index==i else box("101a1ae6","506364"))
  btn.add_theme_color_override("font_color",gold if index==i else ink)
var army=Button.new()
var chosen=[]
var adding=false
var aiming=false
var cursor=0
var multi=Button.new()
var march_button=Button.new()
var commands=HBoxContainer.new()
var editor=HBoxContainer.new()
var size_slider=HSlider.new()
var size_value=Label.new()
var notice=Label.new()
var hide_at=0
var markers=preload("res://markers.gd").new()
var sliders={}
var limit_slider
var selected=null
var order_hold=Button.new()
var order_form=Button.new()
var status=Label.new()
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
 if FIELDS.limit[1].is_empty():
  for n in 51:FIELDS.limit[1].append(str(n))
  for n in 14:FIELDS.enemies[1].append(str(n))
  for n in range(1,1001):FIELDS.count[1].append(str(n))
 markers.ui=self
 add_child(markers)
 markers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 markers.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layer=5
 var config=ConfigFile.new()
 if config.load(SAVE)==OK:
  for k in values:values[k]=clampi(int(config.get_value("graphics",k,values[k])),0,FIELDS[k][1].size()-1)
  if not config.has_section_key("graphics","enemies"):
   values.count=[0,3,6,10,15,20][clampi(values.count,0,5)]
   var old=int(config.get_value("graphics","limit",63))
   values.limit=0
   values.enemies=0
   for i in 50:
    if values.limit+values.enemies>=old:break
    values.limit+=1
    var index=i if i<2 else 2+((i-2)*13)%48
    if values.limit+values.enemies<old and index in [1,2,6,10,14,18,22,26,30,34,38,42,46]:values.enemies+=1
  if not config.has_section_key("graphics","season"):
   values.scale=0
   values.effects=int(values.effects!=0)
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
 add_child(speeds)
 speeds.set_anchors_preset(Control.PRESET_CENTER_TOP)
 speeds.offset_left=-223
 speeds.offset_right=223
 speeds.offset_top=19
 speeds.offset_bottom=80
 for i in RATES.size():
  var btn=button(Button.new(),["Ⅱ","0,5×","1×","2×","4×"][i],speed.bind(i))
  btn.custom_minimum_size=Vector2(86,61)
  speeds.add_child(btn)
 speed(2)
 add_child(army)
 button(army," Войска ",cycle.bind(0))
 army.set_anchors_preset(Control.PRESET_TOP_LEFT)
 army.position=Vector2(22,20)
 army.custom_minimum_size=Vector2(140,67)
 add_child(orders)
 orders.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
 orders.offset_left=-550
 orders.offset_right=550
 orders.offset_top=-152
 orders.offset_bottom=-16
 var info=HBoxContainer.new()
 info.alignment=BoxContainer.ALIGNMENT_CENTER
 orders.add_child(info)
 info.add_child(button(Button.new(),"‹",cycle.bind(-1)))
 info.add_child(status)
 status.custom_minimum_size.x=316
 status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 status.add_theme_font_size_override("font_size",22)
 status.add_theme_color_override("font_color",ink)
 status.add_theme_stylebox_override("normal",box("101a1afa","a68b5c"))
 status.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 info.add_child(button(Button.new(),"›",cycle.bind(1)))
 info.add_child(button(Button.new(),"  Найти  ",center_unit))
 info.add_child(button(multi,"  + Отряд  ",toggle_group))
 info.add_child(button(Button.new(),"  Состав  ",edit_size))
 info.add_child(button(Button.new(),"×",dismiss))
 orders.add_child(commands)
 commands.alignment=BoxContainer.ALIGNMENT_CENTER
 commands.add_child(button(march_button,"  Марш  ",aim))
 commands.add_child(button(order_hold,"",stop_order))
 commands.add_child(button(Button.new(),"  В патруль  ",patrol))
 commands.add_child(button(order_form,"",formation_order))
 order_hold.custom_minimum_size.x=180
 order_form.custom_minimum_size.x=232
 orders.add_child(editor)
 editor.alignment=BoxContainer.ALIGNMENT_CENTER
 editor.add_child(button(Button.new(),"−",step_size.bind(-1)))
 editor.add_child(size_slider)
 size_slider.min_value=1
 size_slider.max_value=1000
 size_slider.custom_minimum_size=Vector2(400,55)
 size_slider.value_changed.connect(func(v):size_value.text="  %d  "%int(v))
 editor.add_child(size_value)
 size_value.custom_minimum_size.x=108
 size_value.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 size_value.add_theme_stylebox_override("normal",box("101a1afa","a68b5c"))
 size_value.add_theme_font_size_override("font_size",24)
 editor.add_child(button(Button.new(),"+",step_size.bind(1)))
 editor.add_child(button(Button.new(),"  Применить  ",commit_size))
 editor.add_child(button(Button.new(),"×",close_editor))
 close_editor()
 orders.hide()
 add_child(notice)
 notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
 notice.offset_left=-388
 notice.offset_right=388
 notice.offset_top=92
 notice.offset_bottom=144
 notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 notice.add_theme_font_size_override("font_size",22)
 notice.add_theme_color_override("font_color",gold)
 notice.add_theme_stylebox_override("normal",box("101a1aef","a68b5c"))
 notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
 notice.hide()
 show_page(0)
 apply()
func hint(msg):
 notice.text=msg
 notice.show()
 hide_at=Time.get_ticks_msec()+3300
func dismiss():
 selected=null
 chosen.clear()
 adding=false
 aiming=false
 notice.hide()
 close_editor()
 orders.hide()
func select_band(b):
 if not adding:chosen.clear()
 if chosen.has(b):
  if chosen.size()>1:chosen.erase(b)
 else:chosen.append(b)
 selected=chosen.back()
 orders.show()
 close_editor()
func center_unit():
 if selected==null:return
 world.follow=-1
 world.target=world.parties.sample_at(selected,selected.distance)
 world.focus=world.target
 world.width=world.MIN_SPAN
 world.span=world.MIN_SPAN
 world.elevation=world.flora.height(world.focus)
 world.update_camera(1.)
func cycle(dir):
 var start=selected.id-1 if selected!=null else -1
 if dir==0:
  dir=1
  start=-1
  adding=false
 aiming=false
 if adding and selected!=null:start=cursor
 for i in range(1,51):
  var idx=posmod(start+dir*i,50)
  var b=world.parties.bands[idx]
  if not b.enabled or not b.active:continue
  cursor=idx
  if adding and chosen.has(b):continue
  select_band(b)
  center_unit()
  return
 hint("Все доступные отряды выбраны" if adding else "Включите свои отряды в настройках или дождитесь подкрепления")
func toggle_group():
 close_editor()
 adding=not adding
 cursor=selected.id-1
 aiming=false
 if adding:hint("Касайтесь знамён для выбора группы или листайте стрелками")
 else:notice.hide()
func edit_size():
 if chosen.any(func(b):return b.fighting):
  hint("Состав нельзя изменить во время боя")
  return
 aiming=false
 adding=false
 commands.hide()
 editor.show()
 size_slider.value=selected.size
 size_value.text="  %d  "%selected.size
 hint("Численность каждого выбранного отряда")
func step_size(dir):size_slider.value+=dir
func close_editor():
 editor.hide()
 commands.show()
func commit_size():
 if chosen.any(func(b):return b.fighting):
  hint("Состав нельзя изменить во время боя")
 else:
  for b in chosen:world.parties.resize_one(b,int(size_slider.value))
 close_editor()
func aim():
 aiming=not aiming
 adding=false
 if aiming:hint("Выберите берег  ·  Лёд проходим" if world.parties.can_cross else "Выберите точку на суше  ·  Вода непроходима")
 else:notice.hide()
func patrol():
 aiming=false
 var n=0
 for b in chosen:
  if world.parties.march(b,Vector2.ZERO,true):n+=1
 hint("Возврат к патрулированию  ·  %d из %d"%[n,chosen.size()])
func stop_order():
 aiming=false
 if selected==null:return
 var hold=chosen.any(func(b):return not b.fighting and not b.hold)
 for b in chosen:
  if b.fighting:continue
  if not hold and b.manual and b.distance>=b.length:world.parties.march(b,Vector2.ZERO,true)
  elif not b.evacuate and not b.blocked:b.hold=hold
func formation_order():
 if selected==null:return
 var style=(selected.style+1)%5
 for b in chosen:b.style=style
func ground_point(screen):
 var cam=world.camera
 var uv=screen*Vector2(world.vp.size)/get_viewport().get_visible_rect().size
 var origin=cam.project_ray_origin(uv)
 var ray=cam.project_ray_normal(uv)
 var lo=(-origin.y+40.)/ray.y
 var hi=-origin.y/ray.y
 for i in 16:
  var mid=(lo+hi)*.5
  var v=origin+ray*mid
  if v.y>maxf(0.,world.flora.height(Vector2(v.x,v.z))):lo=mid
  else:hi=mid
 var p=origin+ray*hi
 return Vector2(p.x,p.z)
func select_at(point):
 if opened:return
 if aiming:
  var dest=ground_point(point)
  var n=world.parties.dispatch(chosen,dest)
  if n>0:
   aiming=false
   hint("Приказ принят  ·  %d из %d"%[n,chosen.size()])
  else:hint("Нет пути или идёт бой. Укажите свободное место на берегу")
  return
 var nearest=54.
 var choice=null
 for b in world.parties.bands:
  if b.node==null or not b.active or not b.enabled:continue
  var pixel=world.camera.unproject_position(b.flag.position+Vector3.UP*b.flag.scale.y)
  var d=point.distance_to(pixel*get_viewport().get_visible_rect().size/Vector2(world.vp.size))
  if d<nearest:
   nearest=d
   choice=b
 if nearest>6:
  for i in range(markers.hits.size()-1,-1,-1):
   var hit=markers.hits[i]
   if hit[0].has_point(point):
    choice=hit[1]
    break
 if choice!=null:select_band(choice)
 elif not adding:dismiss()
func _process(_dt):
 if Time.get_ticks_msec()>hide_at:notice.hide()
 if selected==null:return
 chosen=chosen.filter(func(b):return b.active and b.enabled)
 if chosen.is_empty():
  dismiss()
  return
 selected=chosen.back()
 var total=0
 var busy=0
 for b in chosen:
  total+=b.size
  if b.fighting:busy+=1
 var state="Бой" if selected.fighting else ("Стоит" if selected.hold else ("Марш" if selected.manual else "Патруль"))
 status.text="№ %d  ·  %d  ·  %s"%[selected.id,total,state] if chosen.size()==1 else "Отряды  %d   ·   Бойцы  %d"%[chosen.size(),total]
 multi.text="  Готово  " if adding else "  + Отряд  "
 order_hold.text="В бою" if busy==chosen.size() else ("Стоять" if chosen.any(func(b):return not b.fighting and not b.hold) else "В путь")
 order_hold.disabled=busy==chosen.size()
 order_form.text="Строй · "+FIELDS.formation[1][selected.style]
 march_button.text="  Отмена  " if aiming else "  Марш  "
 march_button.disabled=busy==chosen.size() and not aiming
func toggle():
 dismiss()
 opened=!opened
 panel.visible=opened
 launch.visible=!opened
 army.visible=!opened
 speeds.visible=!opened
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
 sliders.clear()
 for k in KEYS[i]:
  var line=HBoxContainer.new()
  rows.add_child(line)
  var title=label(FIELDS[k][0],ink)
  title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  line.add_child(title)
  if k in ["limit","count","enemies"]:
   var slider=HSlider.new()
   slider.min_value=0
   slider.max_value=FIELDS[k][1].size()-1
   slider.value=values[k]
   slider.custom_minimum_size=Vector2(166,52)
   slider.value_changed.connect(slide.bind(k))
   line.add_child(slider)
   slider.name="LimitSlider"
   sliders[k]=slider
   if k=="limit":limit_slider=slider
  line.add_child(button(Button.new(),"‹",adjust.bind(k,-1)))
  var val=label(FIELDS[k][1][values[k]],gold,22)
  val.custom_minimum_size.x=78 if sliders.has(k) else 204
  val.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  labels[k]=val
  line.add_child(val)
  line.add_child(button(Button.new(),"›",adjust.bind(k,1)))
 if i==3:
  for idx in 6:
   var name_plate=["Горный хребет","Следовать за кораблём","Волчья стая","Речная долина","Медведи","Следовать за патрулём"][idx]
   var shortcut=button(Button.new(),name_plate,jump.bind(idx))
   if idx==5:shortcut.disabled=values.limit==0 or not world.parties.bands[0].active
   rows.add_child(shortcut)
  rows.add_child(label("Сдвиньте карту, чтобы отпустить камеру.",muted,21))
 elif i!=0:
  var note=label("Сезон длится 2 минуты, погода меняется каждые 30 с.\nПосле ледостава укажите цель на другом берегу." if i==1 else "Лимит пешек влияет только на отображение.",muted,21)
  rows.add_child(HSeparator.new())
  rows.add_child(note)
func jump(idx):
 world.visit(idx)
 toggle()
func slide(v,k):
 adjust(k,int(v)-values[k])
func adjust(k,dir):
 values[k]=clampi(values[k]+dir,0,FIELDS[k][1].size()-1) if k in ["limit","count","enemies"] else posmod(values[k]+dir,FIELDS[k][1].size())
 if k=="preset" and values[k]<4:
  for j in 2:values[KEYS[0][j+1]]=PRESETS[values[k]][j]
 elif k in KEYS[0].slice(1,3):values.preset=4
 if sliders.has(k):sliders[k].set_value_no_signal(values[k])
 for key in labels:labels[key].text=FIELDS[key][1][values[key]]
 apply()
 var config=ConfigFile.new()
 for key in values:config.set_value("graphics",key,values[key])
 config.save(SAVE)
func apply():
 Engine.max_fps=[30,45,60,90,120][values.fps]
 world.parties.configure(values.limit,values.enemies)
 world.parties.display_cap=int(FIELDS.cap[1][values.cap])
 world.resize()
 world.mat.set_shader_parameter("shade_mode",values.shadow)
 world.grade.set_shader_parameter("strength",[0.,.56,1.][values.grade])
 for m in [world.mat,world.flora.material,world.flora.undergrowth]:
  m.set_shader_parameter("bias",0.)
 world.flora.set_grass(values.grass)
 world.weather.density=[0.,.79][values.effects]
 world.weather.mode=values.weather
 world.weather.season=values.season
 world.weather.accumulation=values.snow==1
 world.running_clock=values.clock==0
 if values.clock:world.hour=[0.,8.25,12.,17.2,22.][values.clock]
 world.parties.formation=values.formation
 world.parties.shadows=values.shadow!=0
 world.parties.size_factor=[.6,.8,1.,1.2][values.scale]
 world.parties.contact.set_shader_parameter("scale_factor",world.parties.size_factor)
 world.parties.spacing=[.70,.96,1.26][values.spacing]*world.parties.size_factor
 world.parties.resize_bands(values.count)
