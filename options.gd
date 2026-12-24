extends CanvasLayer
const SAVE="user://tactics.cfg"
const PAGES=["Графика","Погода","Отряды","Карта"]
const KEYS=[["preset","shadow","grass","effects","grade","fps"],["weather","season","snow","clock"],["limit","enemies","count","cap","scale","spacing","formation"],[]]
var FIELDS={
 "preset":["Профиль",["Экономный","Средний","Высокий","Ультра","Вручную"]],
 "shadow":["Тени",["Выкл.","Мягкие","Рельеф и лес"]],
 "grass":["Трава",["Выкл.","Редкая","Густая","Очень густая"]],
 "limit":["Свои подразделения",[]],
 "effects":["Частицы осадков",["Выкл.","Вкл."]],
 "grade":["Фильтр «Сумерки»",["Выкл.","Мягкий","Полный"]],
 "fps":["Лимит кадров",["30 FPS","45 FPS","60 FPS","90 FPS","120 FPS"]],
 "weather":["Погода",["Авто","Ясно","Дождь","Снег","Метель"]],
 "snow":["Снежный покров",["Выкл.","Вкл."]],
 "season":["Сезон",["Авто","Весна","Лето","Осень","Зима"]],
 "clock":["Время суток",["Авто","Утро","Полдень","Вечер","Ночь"]],
 "formation":["Построение",["Авто","Колонна","Блок","Клин","Шеренги"]],
 "count":["В подразделении",["100"]],
 "enemies":["Враг",[]],
 "cap":["Пешек на отряд",["32","64","100","200","300","500","750","1000"]],
 "scale":["Рост пешек",["60 %","80 %","100 %","120 %"]],
 "spacing":["Шаг колонны",["Плотный","Обычный","Свободный"]]}
const PRESETS=[[0,0,0],[1,1,1],[2,2,2],[2,3,3]]
var values={"limit":3,"enemies":3,"cap":3,"formation":0,"preset":2,"shadow":2,"grass":2,"effects":1,"grade":1,"fps":2,"weather":0,"snow":1,"season":0,"clock":0,"count":0,"scale":0,"spacing":1}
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
var multi=Button.new()
var commands=HBoxContainer.new()
var notice=Label.new()
var hide_at=0
var markers=preload("res://markers.gd").new()
var sliders={}
var limit_slider
var selected=null
var order_form=Button.new()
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
  for n in 4:FIELDS.limit[1].append(str(n))
  for n in 4:FIELDS.enemies[1].append(str(n))
  for n in range(1,1001):FIELDS.count[1].append(str(n))
 markers.ui=self
 add_child(markers)
 markers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 markers.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layer=5
 var config=ConfigFile.new()
 if config.load(SAVE)==OK:
  for k in values:values[k]=clampi(int(config.get_value("graphics",k,values[k])),0,FIELDS[k][1].size()-1)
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
 speed(0)
 add_child(army)
 button(army," Войска ",open_army)
 army.position=Vector2(22,20)
 army.custom_minimum_size=Vector2(140,67)
 add_child(orders)
 orders.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
 orders.offset_left=-560
 orders.offset_right=560
 orders.offset_top=-147
 orders.offset_bottom=-14
 var line=HBoxContainer.new()
 line.alignment=BoxContainer.ALIGNMENT_CENTER
 orders.add_child(line)
 line.add_child(button(Button.new()," Все ",all_units))
 for i in 3:
  var card=button(Button.new(),"",pick.bind(i))
  card.add_theme_font_size_override("font_size",18)
  card.custom_minimum_size.x=238
  card.button_down.connect(start_card.bind(i))
  var morale_bar=ColorRect.new()
  morale_bar.name="Morale"
  morale_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
  morale_bar.position=Vector2(7,51)
  card.add_child(morale_bar)
  cards.append(card)
  line.add_child(card)
 line.add_child(button(multi," + ",toggle_group))
 line.add_child(button(Button.new()," Найти ",center_unit))
 line.add_child(button(Button.new(),"×",dismiss))
 orders.add_child(commands)
 commands.alignment=BoxContainer.ALIGNMENT_CENTER
 for item in ["Держать","Атака","Отход","Следом","Фланг","Авто","Линия"]:
  var btn=button(Button.new()," "+item+" ",issue.bind(item))
  btn.add_theme_font_size_override("font_size",21)
  commands.add_child(btn)
 commands.add_child(button(order_form," Строй ",formation_order))
 order_form.add_theme_font_size_override("font_size",21)
 orders.hide()
 add_child(context)
 for order in ["Марш","Отход","Отмена"]:
  context.add_child(button(Button.new()," "+order+" ",context_order.bind(order)))
 context.hide()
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
 setup_staff()
 show_page(0)
 apply()
 restart()
func hint(msg):
 notice.text=msg
 notice.show()
 hide_at=Time.get_ticks_msec()+3300
var context=HBoxContainer.new()
var location=Vector2.ZERO
var cards=[]
var mode=""
var last_pick=-1
var last_ms=-1000
var pressed_ms=0
var drawing=false
var line_start=Vector2.ZERO
var line_end=Vector2.ZERO
var result=""
func context_order(order):
 context.hide()
 if order!="Отмена":send(order,location)
func long_press(point):
 if not orders.visible or mode!="":return
 location=ground_point(point)
 if not world.parties.nav.dry(location):
  hint("Выберите свободное место")
  return
 context.show()
 context.reset_size()
 context.position=(point-Vector2(context.size.x*.5,84)).clamp(Vector2(4,4),get_viewport().get_visible_rect().size-context.size-Vector2(4,4))
func dismiss():
 context.hide()
 mode=""
 adding=false
 drawing=false
 notice.hide()
 orders.hide()
func open_army():
 if world.campaign!=null:
  if not world.campaign.at_war:
   world.campaign.center()
   return
  if world.parties.outcome!="":
   world.campaign.leave()
   return
 if world.parties.outcome!="":
  restart()
  return
 if orders.visible:
  dismiss()
  return
 if chosen.is_empty():all_units()
 orders.show()
func restart():
 dismiss()
 chosen.clear()
 selected=null
 world.parties.reset(maxi(1,values.limit),maxi(1,values.enemies),values.count if values.count else 100)
 world.visit(3)
 speed(0)
 result=""
 army.text=" Войска "
 all_units()
func all_units():
 context.hide()
 chosen=world.parties.bands.filter(func(b):return b.active and not b.flee)
 selected=chosen.back() if chosen.size() else null
 mode=""
 adding=false
 orders.show()
func start_card(_i):pressed_ms=Time.get_ticks_msec()
func pick(i):
 context.hide()
 if i>=world.parties.bands.size():return
 var b=world.parties.bands[i]
 if not b.active or b.flee:return
 if mode in ["Следом","Фланг"]:
  send(mode,Vector2.ZERO,world.parties.roster.find(b))
  return
 var now=Time.get_ticks_msec()
 if not adding and (not pressed_ms or now-pressed_ms<450):chosen.clear()
 if chosen.has(b):
  if chosen.size()>1:chosen.erase(b)
 else:chosen.append(b)
 selected=chosen.back()
 orders.show()
 mode=""
 notice.hide()
 if last_pick==i and now-last_ms<350:center_unit()
 last_pick=i
 last_ms=now
 pressed_ms=0
func center_unit():
 if selected==null:return
 world.follow=-1
 world.target=selected.center
 world.focus=world.target
 world.width=world.MIN_SPAN
 world.span=world.MIN_SPAN
 world.elevation=world.flora.height(world.focus)
 world.update_camera(1.)
func toggle_group():
 adding=not adding
 mode=""
func formation_order():
 if not selected:return
 var style=(selected.style+1)%5
 for b in chosen:
  b.style=style
  b.width=0
func issue(order):
 context.hide()
 mode="" if mode==order else order
 adding=false
 if mode=="":notice.hide()
 elif mode=="Линия":hint("Проведите линию фронта по земле")
 elif mode in ["Следом","Фланг"]:hint("Выберите другое своё подразделение")
 elif mode=="Атака":hint("Коснитесь врага или его красной метки")
 elif mode=="Отход":hint("Укажите место отхода")
 else:send(order)
func send(order,point=Vector2.ZERO,idx=-1):
 var p=world.parties
 var n=0
 var axis=Vector2.RIGHT
 if chosen.size()>1:axis=chosen[0].center.direction_to(chosen[-1].center)
 if axis.length_squared()<.2:axis=Vector2.RIGHT
 for i in chosen.size():
  var b=chosen[i]
  if p.roster.find(b)==idx:continue
  var dest=point
  if order in ["Марш","Отход"]:
   dest+=axis*(i-(chosen.size()-1)*.5)*7.
   if not p.nav.dry(dest):dest=p.nearest_land(dest)
  if p.command(b,order,dest,idx):n+=1
 if n:mode=""
 hint(order+"  ·  %d из %d"%[n,chosen.size()] if n else "Приказ недоступен. Проверьте цель и путь")
func finish_line():
 drawing=false
 var length=line_start.distance_to(line_end)
 if length<1. or chosen.is_empty():
  mode=""
  hint("Линия отменена")
  return
 var axis=line_start.direction_to(line_end)
 var normal=Vector2(-axis.y,axis.x)
 var n=0
 for i in chosen.size():
  var b=chosen[i]
  var dest=line_start.lerp(line_end,(i+.5)/chosen.size())
  if not world.parties.command(b,"Марш",dest):continue
  b.face=normal if normal.dot(b.face)>=0. else -normal
  b.width=clampi(roundi(length/chosen.size()/world.parties.spacing),ceili(b.size/30.),b.size)
  n+=1
 mode=""
 hint("Линия фронта  ·  %d из %d"%[n,chosen.size()])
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
 var p=world.parties
 var b=null
 for hit in markers.hits:
  if hit[0].has_point(point):b=hit[1]
 var dist=46.
 if b==null:
  for unit in p.roster:
   if not unit.active:continue
   var d=markers.project(unit.center).distance_to(point)
   if d<dist:
    dist=d
    b=unit
 if b!=null and mode!="Отход":
  if b.id:
   if mode=="Атака":return
   pressed_ms=0
   pick(b.num)
  elif orders.visible:send("Атака",Vector2.ZERO,p.roster.find(b))
  return
 if not orders.visible or mode in ["Атака","Следом","Фланг"]:return
 var dest=ground_point(point)
 if not p.nav.dry(dest):
  hint("Нужна свободная земля или крепкий лёд")
  return
 send("Отход" if mode=="Отход" else "Марш",dest)
func _process(_dt):
 if Time.get_ticks_msec()>hide_at:notice.hide()
 var p=world.parties
 if world.campaign!=null and not world.campaign.at_war:return
 if result!=p.outcome:
  result=p.outcome
  dismiss()
  speed(0)
  army.text=" На карту " if world.campaign!=null else " Новый бой "
  if world.campaign!=null:world.campaign.exit_button.text=" На карту "
  hint(result+"  ·  Потери в меню «Штаб»")
 chosen=chosen.filter(func(b):return b.active and not b.flee)
 selected=chosen.back() if chosen.size() else null
 if not orders.visible:return
 for i in cards.size():
  var card=cards[i]
  card.visible=i<p.bands.size()
  if not card.visible:continue
  var b=p.bands[i]
  card.disabled=not b.active or b.flee
  var state="Выбыл" if not b.active else ("Бегство" if b.flee else ("Бой" if b.fighting and not b.retreat else b.order))
  if b.panic>0. and not b.flee and b.active:state="Паника"
  elif b.active and not b.flee and b.kind==p.BOW and p.clock-b.volley<1. and not b.retreat:state="Залп"
  card.text=p.NAMES[i]+" · %d · "%b.size+state
  var bar=card.get_node("Morale")
  bar.size=Vector2((card.size.x-14)*b.morale*.01,3.)
  bar.color=Color("89bfa6") if b.morale>40 else Color("ef9269")
  var picked=chosen.has(b)
  if card.get_meta("picked",-1)!=int(picked):
   card.set_meta("picked",int(picked))
   card.add_theme_stylebox_override("normal",box("594628","efc777") if picked else box("142325","566b65"))
  card.add_theme_color_override("font_color",Color("ffa387") if b.fighting else ink)
 multi.text=" ✓ " if adding else " + "
 order_form.text=" Строй · "+FIELDS.formation[1][selected.style]+" " if selected else " Строй "
var prior_menu=0
func toggle():
 if world.campaign!=null:
  if not opened:
   prior_menu=maxi(0,RATES.find(world.rate))
   speed(0)
  else:speed(prior_menu)
 dismiss()
 opened=!opened
 panel.visible=opened
 launch.visible=!opened
 hq.visible=!opened
 army.visible=!opened
 speeds.visible=!opened
 if world.campaign!=null:
  world.campaign.exit_button.visible=world.campaign.at_war and not opened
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
  if world.campaign!=null and k in ["limit","count","enemies"]:continue
  var line=HBoxContainer.new()
  rows.add_child(line)
  var title=label(FIELDS[k][0],ink)
  title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  line.add_child(title)
  if k in ["limit","count","enemies"]:
   var slider=HSlider.new()
   slider.min_value=0 if k=="count" else 1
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
 if i==2 and world.campaign==null:
  rows.add_child(button(Button.new(),"Начать бой заново с этим составом",new_battle))
 if i==3:
  for idx in 6:
   if world.campaign!=null and idx in [3,5]:continue
   var name_plate=["Горный хребет","Следовать за кораблём","Волчья стая","Поле боя","Медведи","Следовать за I"][idx]
   var shortcut=button(Button.new(),name_plate,jump.bind(idx))
   if idx==5:shortcut.disabled=values.limit==0 or not world.parties.bands[0].active
   rows.add_child(shortcut)
  rows.add_child(label("Сдвиньте карту, чтобы отпустить камеру.",muted,21))
 elif i!=0:
  var note=label("Сезон длится 2 минуты, погода меняется каждые 30 с.\nПосле ледостава укажите цель на другом берегу." if i==1 else "Лимит пешек влияет на видимые фигуры.",muted,21)
  rows.add_child(HSeparator.new())
  rows.add_child(note)
func jump(idx):
 world.visit(idx)
 toggle()
func slide(v,k):
 adjust(k,int(v)-values[k])
func adjust(k,dir):
 values[k]=clampi(values[k]+dir,0,FIELDS[k][1].size()-1) if k in ["limit","count","enemies"] else posmod(values[k]+dir,FIELDS[k][1].size())
 if k in ["limit","enemies"]:values[k]=maxi(1,values[k])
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


func new_battle():
 toggle()
 restart()
var curtain=ColorRect.new()
var staff=PanelContainer.new()
var book=VBoxContainer.new()
var hq=Button.new()
var prior=0
var staff_page=-1
func setup_staff():
 add_child(hq)
 button(hq," Штаб ",staff_open)
 hq.position=Vector2(174,20)
 hq.custom_minimum_size=Vector2(130,67)
 add_child(curtain)
 curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 curtain.color=Color("080e1255")
 curtain.hide()
 add_child(staff)
 staff.set_anchors_preset(Control.PRESET_CENTER)
 staff.offset_left=-535
 staff.offset_right=535
 staff.offset_top=-319
 staff.offset_bottom=319
 staff.add_theme_stylebox_override("panel",box("101c1dfc","bd9d67"))
 var wrap=VBoxContainer.new()
 staff.add_child(wrap)
 var tabs_row=HBoxContainer.new()
 tabs_row.alignment=BoxContainer.ALIGNMENT_CENTER
 wrap.add_child(tabs_row)
 for i in range(-1,3):
  tabs_row.add_child(button(Button.new()," "+(["Сводка","Пехота","Лучники","Конница"][i+1])+" ",staff_show.bind(i)))
 tabs_row.add_child(button(Button.new()," Закрыть ",staff_close))
 var scroller=ScrollContainer.new()
 scroller.size_flags_vertical=Control.SIZE_EXPAND_FILL
 wrap.add_child(scroller)
 scroller.add_child(book)
 book.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 staff.hide()
func staff_open():
 if world.campaign!=null and not world.campaign.at_war:
  world.campaign.council()
  return
 prior=RATES.find(world.rate)
 speed(0)
 context.hide()
 curtain.show()
 staff.show()
 staff_show(-1)
func staff_close():
 curtain.hide()
 staff.hide()
 speed(maxi(0,prior))
func staff_promote(b,f):
 if world.parties.appoint(b,f):
  staff_show(b.num)
func staff_show(idx,page_num=0):
 staff_page=idx
 for node in book.get_children():
  book.remove_child(node)
  node.queue_free()
 book.get_parent().scroll_vertical=0
 var p=world.parties
 if idx<0:
  book.add_child(label("   "+(p.outcome if p.outcome!="" else "Бой продолжается")+"    ·    %d с"%int(p.clock),gold,27))
  for army_list in [p.bands,p.raiders]:
   var totals=[0,0,0,0,0]
   var title="Наши" if army_list[0].id else "Противник"
   staff_row(title,["В строю","Ранены","Погибли","Бежали","Убийства"],gold)
   for b in army_list:
    var injured=0
    for f in b.feet:
     if f.hp>0 and f.hp<f.max_hp:injured+=1
    var nums=[0 if b.flee else b.size,injured,b.dead,b.size if b.flee else 0,b.kills]
    for k in 5:totals[k]+=nums[k]
    staff_row(p.NAMES[b.kind],nums,ink)
   staff_row("Всего",totals,muted)
  book.add_child(label("   Ранены — все раненые среди живых, включая бежавших.",muted,20))
  book.add_child(label("   Смена командования",gold))
  if p.reports.is_empty():book.add_child(label("   Потерь среди командиров нет.",muted,21))
  for note in p.reports:book.add_child(label("   "+note,ink,21))
  return
 if idx>=p.bands.size():
  book.add_child(label("   Подразделение не развёрнуто",muted))
  return
 var b=p.bands[idx]
 book.add_child(label("   Командир — "+(b.leader.title if b.leader else "нет")+"     ·     Мораль %d / 100"%roundi(b.morale),gold,25))
 book.add_child(label("   Преемник выбирается по лидерству, мастерству и убийствам.",muted,21))
 book.add_child(label("   Боец                                  Здоровье    Лидерство    Мастерство    Убийства",gold,21))
 var sorted=b.personnel.duplicate()
 sorted.sort_custom(func(a,c):return (a.hp>0 and c.hp<=0) or ((a.hp>0)==(c.hp>0) and a.merit()>c.merit()))
 if sorted.size()>30:
  var pages=HBoxContainer.new()
  book.add_child(pages)
  pages.add_child(button(Button.new()," ‹ ",staff_show.bind(idx,maxi(0,page_num-1))))
  pages.add_child(label("  Страница %d / %d  "%[page_num+1,ceili(sorted.size()/30.)],ink,22))
  pages.add_child(button(Button.new()," › ",staff_show.bind(idx,mini((sorted.size()-1)/30,page_num+1))))
 for f in sorted.slice(page_num*30,page_num*30+30):
  var row=HBoxContainer.new()
  book.add_child(row)
  var name_label=label("  %d. "%f.uid+f.title,gold if b.leader==f else ink,20)
  name_label.custom_minimum_size.x=301
  row.add_child(name_label)
  for stat in ["%d/%d"%[maxi(0,f.hp),f.max_hp],f.leadership,f.skill,f.kills]:
   var l=label(str(stat),ink,21)
   l.custom_minimum_size.x=130
   l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   row.add_child(l)
  if b.active and not b.flee and f.hp>0 and b.leader!=f and p.outcome=="":
   var btn=button(Button.new()," Назначить ",staff_promote.bind(b,f))
   btn.add_theme_font_size_override("font_size",20)
   row.add_child(btn)
  else:row.add_child(label("Погиб" if f.hp<=0 else ("Командир" if b.leader==f else "Выбыл"),muted,20))
func staff_row(title,nums,col):
 var row=HBoxContainer.new()
 book.add_child(row)
 var cap=label("   "+title,col,22)
 cap.custom_minimum_size.x=186
 row.add_child(cap)
 for n in nums:
  var l=label(str(n),col,22)
  l.custom_minimum_size.x=152
  l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  row.add_child(l)
