extends Control
var w
var sim
var actors=[]
var paused=false
var aim=""
var cursor=null
var orders=false
var buttons=[]
var inspect_id=-1
var inspect_end=0.
var pressing={}
const GOLD=Color("f6d79a")
const INK=Color("101c20ee")
const WHITE=Color("f6f1df")
const RED=Color("ff836d")
const GREEN=Color("8ce7ac")
const BLUE=Color("79cbff")
func setup(world):
 w=world
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=MOUSE_FILTER_IGNORE
 w.parties.visible=false
 w.voyages.visible=false
 sim=preload("res://encounter.gd").new(w.parties.nav,w.flora)
 prefs()
 w.MIN_SPAN=13.
 w.width=25.
 w.span=w.width
 w.focus=sim.START
 w.target=w.focus
 w.tilt=.94
 w.follow=7
 w.weather.clock=240.
 w.mat.set_shader_parameter("crossing",true)
 w.flora.set_grass(1)
 for q in sim.buildings:
  for x in range(-5,6):
   for y in range(-4,5):sim.nav.cells[(roundi(q.y*4)+y)*6144+roundi(q.x*4)+x]=0
  for x in range(-4,5):
   for y in range(-3,4):
    var at=(int(q.y*2)+y)*3072+int(q.x*2)+x
    for d in 8:
     if (sim.nav.edges[at] & (1<<d)) and not sim.nav.clear_segment(sim.nav.point(at),sim.nav.point(at+sim.nav.STEP[d])):
      sim.nav.edges[at]&=~(1<<d)
  block(q,Vector3(2.4,1.9,1.86),.53,"b2966b")
  for i in 2:
   block(q+Vector2(0.,(.5 if i==0 else -.5)),Vector3(2.73,.19,1.52),1.85,"673d2a",.64 if i==0 else -.64)
  block(q+Vector2(-.61,.94),Vector3(.44,.45,.09),.87,"332b25")
  block(q+Vector2(-.81,.1),Vector3(.36,1.56,.36),2.09,"625548")
  block(q+Vector2(.44,1.),Vector3(.51,1.04,.08),.5,"43372a")
func block(q,extent,h,col,slope=0.):
 var node=MeshInstance3D.new()
 var box=BoxMesh.new()
 box.size=extent
 node.mesh=box
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(col)
 node.material_override=mat
 w.vp.add_child(node)
 node.position=Vector3(q.x,w.parties.ground(q)+h,q.y)
 node.rotation.x=slope
func start(job):
 buttons.clear()
 sim.start(job)
 for a in sim.people:
  var key=w.parties.models.PEOPLE[(1 if sim.ranged(a) else 0)+2*(a.id%2)]
  actors.append(w.parties.models.actor(w.vp,key))
 tick(0.)
func tick(dt):
 w.apply_pair()
 w.width=minf(w.width,64.)
 var elapsed=0. if paused or settings or orders or sim.hero==null or sim.ended else minf(dt,.25)
 sim.weather_wet=w.weather.rain
 sim.advance(elapsed)
 w.sim_clock+=elapsed
 for shader in [w.mat,w.grade,w.flora.material,w.flora.undergrowth]:
  shader.set_shader_parameter("sim_clock",w.sim_clock)
 if w.follow==7 and sim.hero!=null:w.target=sim.hero.pos
 w.update_camera(minf(dt,.08))
 w.weather.step(elapsed)
 for a in sim.people:
  var n=actors[a.id]
  var q=a.pos
  var swing=clampf(1.-(sim.time-a.swing)*3.,0.,1.)
  n.position=Vector3(q.x,w.parties.ground(q)+(.1 if a.state else 0.),q.y)
  n.rotation=Vector3(swing*.54,atan2(a.face.x,a.face.y),1.52 if a.state else 0.)
  w.parties.models.detail(n,w.vp.size.x/w.span)
  w.parties.models.walk(n,a.walk,.43 if a.moving else 0.)
 if aimer!=null:point_skill(origin+offset)
 queue_redraw()
func screen(q,h=0.):
 return w.camera.unproject_position(Vector3(q.x,w.parties.ground(q)+h,q.y))*size/Vector2(w.vp.size)
func ground(p):
 var uv=p*Vector2(w.vp.size)/size
 var origin=w.camera.project_ray_origin(uv)
 var ray=w.camera.project_ray_normal(uv)
 var lo=(40.-origin.y)/ray.y
 var hi=-origin.y/ray.y
 for i in 16:
  var v=origin+ray*((lo+hi)*.5)
  if v.y>w.parties.ground(Vector2(v.x,v.z)):lo=(lo+hi)*.5
  else:hi=(lo+hi)*.5
 var dest=origin+ray*hi
 return Vector2(dest.x,dest.z)
func pick(p,down):
 var best=-1
 var dist=clampf(size.x/w.span*.46,24.,42.)
 for a in sim.people:
  if a.state==2 or (a.state and not down):continue
  var q=screen(a.pos,.1 if a.state else .54)
  if p.distance_to(q)<dist:
   dist=p.distance_to(q)
   best=a.id
 return best
var settings=false
var movement=0
var aiming=0
var mover=null
var aimer=null
var origin=Vector2.ZERO
var offset=Vector2.ZERO
var icons=preload("res://skill_art.gd").make()
const PREFS="user://controls.cfg"
const TARGETS=["Касание","Ближайший","Смешанный"]
const ORDERS=["Рядом","В атаку","Стоять","Отход"]
const MODES=["Оборона","Агрессия","Не атаковать"]
func prefs(save=false):
 var cfg=ConfigFile.new()
 if save:
  cfg.set_value("input","move",movement)
  cfg.set_value("input","target",sim.targeting)
  cfg.set_value("input","aim",aiming)
  cfg.save(PREFS)
 elif cfg.load(PREFS)==OK:
  movement=clampi(cfg.get_value("input","move",0),0,1)
  sim.targeting=clampi(cfg.get_value("input","target",2),0,2)
  aiming=clampi(cfg.get_value("input","aim",0),0,1)
 sim.chase=movement==0
func reset_controls():
 mover=null
 aimer=null
 cursor=null
 aim=""
 sim.stick=Vector2.ZERO
 pressing.clear()
 w.fingers.clear()
 w.reset_pair()
 w.tap=false
func stick_center():return Vector2(158,size.y-151)
func direction(d):
 return Vector2(d.x,d.y/sin(w.view_tilt)).rotated(-w.view_yaw).normalized()
func steer(p):
 var d=p-stick_center()
 sim.stick=direction(d)*clampf((d.length()-11.)/64.,0.,1.)
 if not sim.stick.is_zero_approx():
  sim.stopped=false
  sim.hero.going=false
  sim.hero.path.clear()
  w.follow=7
func point_skill(p):
 offset=(p-origin).limit_length(78.)
 if offset.length()<14.:
  cursor=null
  return
 var q=sim.hero.pos+direction(offset)*sim.SKILLS[aim][0]*((offset.length()-14.)/64.)
 cursor=screen(q)
func select(p):
 var id=pick(p,aim!="" and sim.SKILLS[aim][6]=="heal")
 if aim!="":
  var q=sim.people[id].pos if id>=0 and sim.SKILLS[aim][6]=="shot" and aimer==null else ground(p)
  if sim.request(aim,q,id):aim=""
 elif id>=0:
  var a=sim.people[id]
  inspect_id=id
  inspect_end=sim.time+3.
  if sim.enemy(sim.hero,a):
   if sim.targeting!=1:sim.target_hero(a)
   else:
    sim.stopped=false
    sim.hero.think=0.
 elif movement==0:
  inspect_id=-1
  sim.move_hero(ground(p))
func action(key):
 cursor=null
 w.tap=false
 if key=="Управление" or key=="Приказы" or key=="Готово":
  reset_controls()
  settings=key=="Управление"
  orders=key=="Приказы"
  buttons.clear()
  queue_redraw()
  return
 if settings:
  if key=="Движение":movement=1-movement
  if key=="Цель":sim.targeting=(sim.targeting+1)%3
  if key=="Навыки":aiming=1-aiming
  if sim.hero!=null:
   sim.stop()
   sim.stopped=false
  prefs(true)
  return
 if sim.hero==null:
  start(int(key))
  return
 if key in MODES or key in ORDERS:
  if sim.mutiny:return
  if key in MODES:sim.stance=key
  sim.command(key if key in ORDERS else sim.order)
  return
 match key:
  "Сначала":get_tree().call_deferred("reload_current_scene")
  "Пауза","Играть":
   reset_controls()
   paused=!paused
  "К герою":w.follow=7
  "Стоп","Отмена":
   if aim=="":sim.stop()
   reset_controls()
  _:
   if key not in sim.SKILLS:return
   if sim.SKILLS[key][6] in ["self","area"]:
    aim=""
    sim.request(key,sim.hero.pos)
   else:aim="" if aim==key else key
func hit(p):
 for b in buttons:
  if b[0].has_point(p):return b[1]
 return ""
func handle(e):
 var mouse=e is InputEventMouseButton or e is InputEventMouseMotion
 if mouse and e.device==-1:return
 if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:
  if e.pressed:w.zoom(.81 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.24)
  return
 if not mouse and not (e is InputEventScreenTouch or e is InputEventScreenDrag):return
 var i=-5 if mouse else e.index
 var p=e.position
 if e is InputEventScreenTouch or e is InputEventMouseButton:
  w.apply_pair()
  if e.pressed:
   var key=hit(p)
   if key!="":
    if aiming and key in sim.SKILLS and sim.SKILLS[key][6] not in ["self","area"] and aimer==null:
     aimer=i
     origin=p
     offset=Vector2.ZERO
     aim=key
     cursor=null
     w.tap=false
    elif aimer==null:pressing[i]=key
    return
   if settings or orders or sim.hero==null or sim.ended or (p.x<347 and p.y<104):return
   if movement and mover==null and p.distance_to(stick_center())<117.:
    mover=i
    steer(p)
    return
   if aimer!=null:return
   w.fingers[i]=p
   w.press=p
   w.tap=w.fingers.size()==1
   cursor=p if w.tap and aim!="" else null
  elif i==mover:
   mover=null
   sim.stick=Vector2.ZERO
  elif i==aimer:
   point_skill(p)
   if cursor!=null and not (e is InputEventScreenTouch and e.canceled):select(cursor)
   cursor=null
   aimer=null
   aim=""
  elif pressing.has(i):
   var key=pressing[i]
   pressing.erase(i)
   if hit(p)==key and not (e is InputEventScreenTouch and e.canceled):action(key)
  elif w.fingers.has(i):
   if w.tap and hit(p)=="" and not (e is InputEventScreenTouch and e.canceled):select(p)
   cursor=null
   w.fingers.erase(i)
   w.tap=false
  w.reset_pair()
 elif i==mover:steer(p)
 elif i==aimer:point_skill(p)
 elif w.fingers.has(i):
  if w.fingers.size()==1:
   if aim!="" and w.tap:cursor=p
   elif p.distance_to(w.press)>12. or not w.tap:
    w.tap=false
    w.pan(e.relative)
  w.fingers[i]=p
func panel(r,col=INK,border=Color("63716b")):
 var box=StyleBoxFlat.new()
 box.bg_color=col
 box.set_corner_radius_all(9)
 box.set_border_width_all(1)
 box.border_color=border
 draw_style_box(box,r)
func label_at(p,s,font_size=21,col=WHITE):
 var font=ThemeDB.fallback_font
 var dx=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x*.5
 var pt=p+Vector2(-dx,font_size*.34)
 draw_string_outline(font,pt,s,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,Color("101619cc"))
 draw_string(font,pt,s,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,col)
func button(x,y,width,height,key,caption,sub="",active=false):
 var rect=Rect2(x,y,width,height)
 buttons.append([rect,key])
 panel(rect,Color("55412bfa") if active else INK,GOLD if active else Color("697875"))
 label_at(rect.get_center()-Vector2(0,12 if sub!="" else 0),caption,22,GOLD if active else WHITE)
 if sub!="":label_at(rect.get_center()+Vector2(0,16),sub,17,GOLD)
func ring(q,r,c,opacity=.0):
 var pts=PackedVector2Array()
 var center=screen(q)
 var right=screen(q+Vector2.RIGHT*r)-center
 var down=screen(q+Vector2.DOWN*r)-center
 for i in 37:
  var t=i*TAU/36.
  pts.append(center+right*cos(t)+down*sin(t))
 if opacity>0.:draw_colored_polygon(pts,Color(c,opacity))
 draw_polyline(pts,c,2.)
func title_screen():
 var mid=size*.5
 var x=mid.x-467
 var y=mid.y-206
 draw_rect(Rect2(Vector2.ZERO,size),Color("09101571"))
 panel(Rect2(x,y,934,412),Color("101b20f8"),Color("aa9161"))
 label_at(mid+Vector2(0,-158),"E I R D A N     /     П Е Р Е П Р А В А",25,GOLD)
 label_at(mid+Vector2(0,-96),"Выбери героя",38)
 var roles=["Щит и таран","Стрелы и капкан","Огонь и лечение","Яд и рывок"]
 for i in 4:
  button(x+29+i*222,y+151,210,93,str(i),sim.JOBS[i],roles[i])
 label_at(mid+Vector2(0,76),"7 в твоём отряде   ·   17 разбойников   ·   16 дозорных",20)
 label_at(mid+Vector2(0,109),"Огонь по своим включён. Повторный урон добивает раненых.",19,RED)
 button(mid.x-121,mid.y+135,242,56,"Управление","Управление")
func _draw():
 buttons.clear()
 if sim==null:return
 if settings or orders:
  menu()
  return
 if sim.hero==null:
  title_screen()
  return
 var h=sim.hero
 var x=size.x*.5
 var y=size.y
 for z in sim.areas:
  ring(z.pos,z.r,{"Капкан":GOLD,"Огнешар":Color("ff7938"),"Яд":GREEN}[z.key],.25)
 for f in sim.fx:ring(f.pos,f.r,Color(Color(f.color),clampf((f.end-sim.time)/f.life,0.,1.)),.15)
 if h.going and not h.path.is_empty():
  var prev=screen(h.pos)
  for q in h.path:
   draw_dashed_line(prev,screen(q),GOLD,2.,8.)
   prev=screen(q)
  ring(h.path[-1],.25,GOLD,.25)
 for a in sim.people:
  if a.state==2:continue
  if a.state==1:
   label_at(screen(a.pos,.3),"+",21,WHITE)
   continue
  var c=GOLD if a==h else (RED if sim.enemy(h,a) else (BLUE if a.side==0 else GREEN))
  var p=screen(a.pos,.35 if a.state else 1.18)
  var length=clampf(660./w.span,15.,42.)
  if a==h or a.id==h.foe or a.ward>sim.time or a.guard>sim.time:
   ring(a.pos,.49,BLUE if a.ward>sim.time or a.guard>sim.time else c,.16)
  draw_rect(Rect2(p.x-length*.5-1,p.y-4,length+2,7),INK)
  draw_rect(Rect2(p.x-length*.5,p.y-3,length*(a.hp/a.maxhp),5),WHITE if sim.time-a.hit<.15 else c)
  if a==h:label_at(p-Vector2(0,17),"Я",18,GOLD)
  elif a.stun>sim.time:label_at(p-Vector2(0,16),"✦",17,GOLD)
  if sim.time-a.swing<.2 and not a.state and not sim.ranged(a):
   draw_line(screen(a.pos,.5),screen(a.pos+a.face*1.1,.55),WHITE,3.)
 for s in sim.shots:
  var p=screen(s.pos,.6)
  var hot=s.key=="Огнешар"
  draw_line(screen(s.pos-s.dir*.48,.6),p,Color("ff6b25") if hot else GOLD,6. if hot else 2.)
  draw_circle(p,7. if hot else 2.,WHITE)
 if aim!="":
  var spec=sim.SKILLS[aim]
  ring(h.pos,spec[0],Color(GOLD,.8))
  if cursor!=null:
   var q=ground(cursor)
   var id=pick(cursor,true)
   if spec[6]=="shot" and id>=0 and aimer==null:q=sim.people[id].pos
   var color=GREEN if sim.check(aim,q,id)=="" else RED
   if spec[6]=="heal" and id>=0:q=sim.people[id].pos
   if spec[6]=="shot":q=sim.forecast(q)
   draw_line(screen(h.pos),screen(q),color,2.)
   ring(q,maxf(.32,spec[1]),color,.2)
   if aim=="Веер":
    for t in [-.22,.22]:
     var stop=sim.forecast(h.pos+h.pos.direction_to(ground(cursor)).rotated(t)*10.)
     draw_line(screen(h.pos),screen(stop),color,2.)
 panel(Rect2(18,16,329,88))
 label_at(Vector2(82,42),sim.JOBS[h.job],22,GOLD)
 label_at(Vector2(82,76),"%d / %d"%[ceili(h.hp),h.maxhp],19)
 for i in 3:
  var ratio=[h.hp/h.maxhp,sim.stam*.01,sim.mana*.01][i]
  var rect=Rect2(145,29+i*24,182,14)
  draw_rect(rect,Color("384041"))
  rect.size.x*=ratio
  draw_rect(rect,[RED,GREEN,BLUE][i])
  label_at(Vector2(236,36+i*24),["Здоровье","Силы  %d"%sim.stam,"Мана  %d"%sim.mana][i],15)
 var top=["К герою","Управление","Играть" if paused else "Пауза","Сначала"]
 for i in 4:button(size.x-594+i*145,16,141,62,top[i],top[i],"",i==2 and paused)
 if not sim.notes.is_empty() and sim.time-sim.notes[0][1]<3.8:
  label_at(Vector2((size.x-207)*.5,46),sim.notes[0][0],18)
 var viewed=inspect_id if sim.time<inspect_end else h.foe
 if viewed>=0:
  var a=sim.people[viewed]
  label_at(Vector2(x,89),"%s   ·   %d / %d"%[a.title,ceili(a.hp),a.maxhp],19)
 if movement:
  var base=stick_center()
  draw_circle(base,95.,Color("101c20a0"))
  draw_arc(base,93.,0.,TAU,60,Color(GOLD,.74),2.)
  var dir=sim.stick.rotated(w.view_yaw)
  dir.y*=sin(w.view_tilt)
  draw_circle(base+dir.normalized()*sim.stick.length()*59.,34.,Color("ebcc8ec9"))
 button(20,119,183,70,"Приказы","Командование",sim.order)
 var cancel="Отмена" if aim!="" else "Стоп"
 button(size.x-142,y-98,120,72,cancel,cancel)
 var start_x=size.x-700 if aiming else x-255
 panel(Rect2(start_x-14,y-142,538,135),Color("0c151bf3"),Color("92784f"))
 for i in 4:
  var k=sim.KITS[h.job][i]
  var spec=sim.SKILLS[k]
  var left=sim.cooldown.get(k,0.)-sim.time
  var r=Rect2(start_x+i*129+17,y-132,90,90)
  buttons.append([r.grow(9),k])
  panel(r.grow(3),Color("33281b"),GOLD if aim!=k else GREEN)
  draw_texture_rect(icons[k],r,false)
  if (sim.mana if spec[5] else sim.stam)<spec[2]:draw_rect(r,Color("971b246d"))
  if left>0.:
   var height=r.size.y*left/spec[3]
   draw_rect(Rect2(r.position.x,r.end.y-height,r.size.x,height),Color("050910d9"))
   label_at(r.get_center(),"%.1f"%left,27)
  if aim==k:draw_rect(r.grow(3),GREEN,false,4.)
  label_at(r.position+Vector2(74,76),str(spec[2]),17,BLUE if spec[5] else GREEN)
  label_at(Vector2(r.get_center().x,y-24),k,18)
 if aimer!=null:
  draw_circle(origin,78.,Color("09141ca1"))
  draw_arc(origin,78.,0.,TAU,64,GOLD,2.)
  draw_circle(origin+offset,28.,GOLD)
 var hint=""
 if h.hp<h.maxhp*.3:hint="Тяжёлое ранение  ·  движение замедлено"
 if aim!="":hint=sim.SKILLS[aim][7]+("  ·  Верни палец в центр для отмены" if aiming else "")
 if not sim.cast.is_empty():hint="Подготовка   ·   "+sim.cast.key
 if h.state==1:hint="Герой ранен   ·   ждёт помощи"
 if paused:hint="Пауза   "+hint
 if sim.ended:
  var tally=[0,0,0]
  for a in sim.people:
   if a.side==0:tally[a.state]+=1
  hint=sim.result+"   ·   В строю %d   /   ранены %d   /   погибли %d"%tally
 if hint!="":label_at(Vector2(x,y-170),hint,21,GOLD)
func menu():
 var c=size*.5
 var x=c.x-425
 var y=c.y-270
 draw_rect(Rect2(Vector2.ZERO,size),Color("080f15aa"))
 panel(Rect2(x,y,850,540),Color("101b20fa"),Color("b79a69"))
 label_at(Vector2(x+176,y+51),"Управление" if settings else "Командование",30,GOLD)
 button(x+673,y+20,153,62,"Готово","Готово")
 if settings:
  var titles=["Движение","Цель","Навыки"]
  var values=[["Касание","Стик"][movement],TARGETS[sim.targeting],["Касание","Стик"][aiming]]
  var hints=[
   "Левый стик двигает героя. Автопогони нет." if movement else "Коснись земли, чтобы идти. Выбранного врага герой преследует.",
   ["Коснись врага, чтобы атаковать.","Герой сам атакует ближайшего врага в радиусе удара.","Выбор вручную важнее автоматической атаки в радиусе удара."][sim.targeting],
   "Тяни от иконки и отпусти. Для отмены верни палец в центр." if aiming else "Нажми иконку, затем укажи цель на поле. Удерживай для прицела."]
  for i in 3:
   var line=y+109+i*138
   label_at(Vector2(x+135,line+33),titles[i],23)
   button(x+334,line,470,67,titles[i],"‹      "+values[i]+"      ›","",true)
   label_at(Vector2(c.x,line+99),hints[i],20,Color("b7c9c4"))
 else:
  var count=[0,0,0]
  for a in sim.people:
   if a.side==0 and a!=sim.hero:count[a.state]+=1
  label_at(Vector2(c.x,y+113),"Спутники   ·   в строю %d   /   ранены %d   /   погибли %d"%count,21)
  label_at(Vector2(c.x,y+167),"ПРИКАЗ",18,GOLD)
  for i in 4:button(x+29+200*i,y+194,190,69,ORDERS[i],ORDERS[i],"",sim.order==ORDERS[i])
  label_at(Vector2(c.x,y+293),["Следуют за героем","Сосредоточатся на цели героя","Удерживают свои позиции","Отходят к востоку от места приказа"][ORDERS.find(sim.order)],20)
  label_at(Vector2(c.x,y+350),"ПОВЕДЕНИЕ",18,GOLD)
  for i in 3:button(x+29+267*i,y+374,256,69,MODES[i],MODES[i],"",sim.stance==MODES[i])
  var msg=["Защищаются вблизи. Приказ атаковать расширяет поиск.","Сами ищут врагов на расстоянии до 14 м.","Не применяют оружие даже при нападении."][MODES.find(sim.stance)]
  label_at(Vector2(c.x,y+482),"Спутники отказались сражаться после гибели своего." if sim.mutiny else msg,20,GOLD)
