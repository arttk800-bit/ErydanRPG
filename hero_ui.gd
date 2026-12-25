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
const INK=Color("191518f4")
const WHITE=Color("f6f1df")
const RED=Color("ff836d")
const GREEN=Color("8ce7ac")
const BLUE=Color("79cbff")
func setup(world):
 w=world
 texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=MOUSE_FILTER_IGNORE
 w.parties.visible=false
 w.voyages.visible=false
 sim=preload("res://battle.gd").new(w.parties.nav,w.flora)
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
  if q.y>465.:
   for direction_sign in [-1,1]:
    block(q+Vector2(0.,direction_sign*.46),Vector3(2.42,.09,1.61),.65,"aa8761",direction_sign*.96)
   block(q+Vector2(-1.16,0.),Vector3(.09,1.37,.09),.65,"43261d")
   continue
  block(q,Vector3(2.4,1.9,1.86),.53,"b2966b")
  for i in 2:
   block(q+Vector2(0.,(.5 if i==0 else -.5)),Vector3(2.73,.19,1.52),1.85,"673d2a",.64 if i==0 else -.64)
  block(q+Vector2(-.61,.94),Vector3(.44,.45,.09),.87,"332b25")
  block(q+Vector2(-.81,.1),Vector3(.36,1.56,.36),2.09,"625548")
  block(q+Vector2(.44,1.),Vector3(.51,1.04,.08),.5,"43372a")
 var banner=sim.CAMP+Vector2(1.7,1.7)
 block(banner,Vector3(.055,2.52,.055),1.25,"70472b")
 block(banner+Vector2(.44,0.),Vector3(.88,.52,.06),2.21,"396ab1")
 block(banner+Vector2(.21,0.),Vector3(.09,.52,.08),2.21,"f2d783")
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
 w.target=sim.hero.pos
 w.focus=w.target
 w.width=25.
 w.span=w.width
 for a in sim.people:
  var key=w.parties.models.PEOPLE[(1 if sim.ranged(a) else 0)+2*(a.id%2)]
  actors.append(w.parties.models.actor(w.vp,key))
 tick(0.)
 if begin_rts:switch_orders(true)
func tick(dt):
 w.apply_pair()
 w.width=minf(w.width,84.)
 var elapsed=0. if paused or settings or sim.hero==null or sim.ended else minf(dt,.25)
 if orders:elapsed*=[0.,.25,1.][pace]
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
  var pos=Vector3(q.x,w.parties.ground(q)+(.1 if a.state else 0.),q.y)
  n.position=n.position.lerp(pos,1.-exp(-dt*30.)) if n.position.distance_to(pos)<.6 and elapsed>0. else pos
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
 if key=="Роль":
  begin_rts=not begin_rts
  return
 if key=="Сводка":
  reset_controls()
  log_open=not log_open
  aim=""
  queue_redraw()
  return
 if key in ["Штаб0","Штаб1"]:
  log_index=0 if key=="Штаб0" else 1
  return
 if key.begins_with("fix_"):
  sim.correct(log_index,key.substr(4))
  return
 if key=="Приказы":
  switch_orders(true)
  return
 if key=="Управление" or key=="Готово":
  reset_controls()
  settings=key=="Управление"
  log_open=false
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
 if orders:
  command_event(e,i,p)
  return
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
   if (log_open and p.x<505 and p.y<542) or settings or orders or sim.hero==null or sim.ended or (p.x<347 and p.y<104):return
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
 box.set_corner_radius_all(4)
 box.set_border_width_all(1)
 box.border_color=border
 draw_style_box(box,r)
 draw_line(r.position+Vector2(3,3),Vector2(r.end.x-3,r.position.y+3),Color("ebcc8d36"),2.)
 draw_line(Vector2(r.position.x+3,r.end.y-3),r.end-Vector2(3,3),Color("00000091"),2.)
func frame(r,selected):
 draw_rect(r.grow(7),Color("0c0806"))
 draw_rect(r.grow(6),Color("f6dd91") if selected else Color("8b6a44"))
 draw_rect(r.grow(4),Color("332525"))
 draw_rect(r.grow(2),Color("ffde8a") if selected else Color("b18c5a"))
 for dx in [-1,1]:
  for dy in [-1,1]:
   var p=r.get_center()+Vector2(dx,dy)*(r.size*.5+Vector2(3,3))
   draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),Color("dbbb82"))
   draw_rect(Rect2(p-Vector2(1,1),Vector2(3,3)),Color("583d24"))
func label_at(p,s,font_size=21,col=WHITE):
 var font=ThemeDB.fallback_font
 var dx=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x*.5
 var pt=p+Vector2(-dx,font_size*.34)
 draw_string_outline(font,pt,s,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,Color("101619cc"))
 draw_string(font,pt,s,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,col)
func button(x,y,width,height,key,caption,sub="",active=false):
 var rect=Rect2(x,y,width,height)
 buttons.append([rect,key])
 panel(rect,Color("55412bfa") if active else INK,GOLD if active else Color("96714b"))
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
 label_at(mid+Vector2(0,-158),"E I R D A N     /     П О Г Р А Н И Ч Ь Е",25,GOLD)
 label_at(mid+Vector2(0,-96),"Выбери героя",38)
 var roles=["Щит и таран","Лук и капкан","Огонь и свет","Яд и рывок"]
 for i in 4:
  var rx=x+29+i*222
  button(rx,y+151,210,93,str(i),"       "+sim.JOBS[i],"           "+roles[i])
  var image_rect=Rect2(rx+10,y+171,52,52)
  frame(image_rect,false)
  draw_texture_rect(icons[["Защита","Следопыт","Огнешар","Кинжал"][i]],image_rect,false)
 var route="Бран и Ида ждут приказов в южном лагере." if begin_rts else "На западе одиночка, на востоке трое. Отряд ждёт на юге."
 label_at(mid+Vector2(0,76),route,20)
 label_at(mid+Vector2(0,109),"Сменить роль можно в любой момент прямо на карте.",18,GOLD)
 button(mid.x-280,mid.y+135,270,56,"Роль","‹  Командование  ›" if begin_rts else "‹  Игра за героя  ›","",true)
 button(mid.x+10,mid.y+135,270,56,"Управление","Управление")
func _draw():
 buttons.clear()
 if sim==null:return
 if settings:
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
   if not orders and (aim in ["Лечение","Перевязка"] or a.side==0):label_at(screen(a.pos,.3),"+",18,WHITE)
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
  var height=sim.altitude(s,s.pos)-w.parties.ground(s.pos)
  var p=screen(s.pos,height)
  var hot=s.key=="Огнешар"
  draw_line(screen(s.pos-s.dir*.48,height),p,Color("ff6b25") if hot else GOLD,6. if hot else 2.)
  draw_circle(p,7. if hot else 2.,WHITE)
 if orders:
  field_orders()
  return
 if aim!="":
  var spec=sim.SKILLS[aim]
  ring(h.pos,spec[0],Color(GOLD,.8))
  if cursor!=null:
   var q=ground(cursor)
   var id=pick(cursor,true)
   if spec[6]=="shot" and id>=0 and aimer==null:q=sim.people[id].pos
   var color=GREEN if sim.check(aim,q,id)=="" else RED
   if spec[6]=="heal" and id>=0:q=sim.people[id].pos
   if spec[6]=="shot":
    var ray=sim.missile(h,aim,q,0.)
    q=sim.forecast(q,aim)
    for j in 23:
     var point=h.pos.lerp(q,j/22.)
     draw_circle(screen(point,sim.altitude(ray,point)-w.parties.ground(point)),2.8,color)
   else:draw_line(screen(h.pos),screen(q),color,2.)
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
  draw_rect(rect.grow(2),Color("0a0808"))
  draw_rect(rect,Color("302627"))
  rect.size.x*=ratio
  draw_rect(rect,[Color("ab3027"),Color("488244"),Color("265e9b")][i])
  draw_rect(Rect2(rect.position,Vector2(rect.size.x,4)),Color("fff2ca4a"))
  label_at(Vector2(236,36+i*24),["Здоровье","Силы  %d"%sim.stam,"Мана  %d"%sim.mana][i],15)
 var top=["К герою","Управление","Играть" if paused else "Пауза","Сначала"]
 for i in 4:button(size.x-594+i*145,16,141,62,top[i],top[i],"",i==2 and paused)
 if not sim.notes.is_empty() and sim.time-sim.notes[0][1]<3.8:
  label_at(Vector2((size.x-240)*.5,46),sim.notes[0][0],17)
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
 button(20,119,225,68,"Приказы","       Командир", "         Обзор поля")
 draw_texture_rect(icons["Приказы"],Rect2(29,128,50,50),false)
 button(20,194,225,55,"Сводка","Приказы  ▾" if not log_open else "Скрыть приказы","",log_open)
 if not log_open and not sim.reports.is_empty() and sim.time-sim.reports[0].time<4. and sim.time>1.:
  label_at(Vector2(x,125),sim.reports[0].line,18,GOLD)
 var cancel="Отмена" if aim!="" else "Стоп"
 button(size.x-142,y-98,120,72,cancel,cancel)
 var start_x=size.x-700 if aiming else x-255
 panel(Rect2(start_x-14,y-142,538,135),Color("1a1010f5"),Color("92784f"))
 for i in 4:
  var k=sim.KITS[h.job][i]
  var spec=sim.SKILLS[k]
  var left=sim.cooldown.get(k,0.)-sim.time
  var r=Rect2(start_x+i*129+17,y-132,90,90)
  buttons.append([r.grow(9),k])
  frame(r,aim==k)
  draw_texture_rect(icons[k],r,false)
  draw_rect(Rect2(r.end-Vector2(32,23),Vector2(32,23)),Color("100c09ce"))
  if (sim.mana if spec[5] else sim.stam)<spec[2]:draw_rect(r,Color("971b246d"))
  if left>0.:
   var height=r.size.y*left/spec[3]
   draw_rect(Rect2(r.position.x,r.end.y-height,r.size.x,height),Color("050910d9"))
   label_at(r.get_center(),"%.1f"%left,27)
  if aim==k:draw_rect(r.grow(3),GREEN,false,4.)
  label_at(r.position+Vector2(74,76),str(spec[2]),17,BLUE if spec[5] else GREEN)
  label_at(Vector2(r.get_center().x,y-24),"Огненный шар" if k=="Огнешар" else k,16,GOLD)
 if aimer!=null:
  draw_circle(origin,78.,Color("09141ca1"))
  draw_arc(origin,78.,0.,TAU,64,GOLD,2.)
  draw_circle(origin+offset,28.,GOLD)
 var hint=""
 if h.hp<h.maxhp*.3:hint="Тяжёлое ранение  ·  движение замедлено"
 if aim!="":hint=sim.SKILLS[aim][7]+("  ·  Верни палец в центр для отмены" if aiming else "")
 if not sim.cast.is_empty():hint="Подготовка   ·   "+sim.cast.key
 if h.state==1:
  var rescue=sim.people.any(func(a):return a!=h and a.side==0 and a.state==0)
  hint="Герой ранен   ·   Приказы → Рядом" if rescue and not sim.mutiny else "Некому помочь   ·   Нажми «Сначала»"
 if paused:hint="Пауза   "+hint
 if sim.ended:
  var tally=[0,0,0]
  for a in sim.people:
   if a.side==0:tally[a.state]+=1
  hint=sim.result+"   ·   В строю %d   /   ранены %d   /   погибли %d"%tally
 if hint!="":label_at(Vector2(x,y-170),hint,21,GOLD)
 if log_open:reports_panel()
var begin_rts=false
var log_open=false
var log_index=0
func reports_panel():
 panel(Rect2(18,255,484,285),Color("151215f9"),Color("886841"))
 for i in 2:
  var group=sim.squads[i]
  var leader=sim.people[group.leader]
  var count=sim.alive(group).size()
  button(30+231*i,265,223,60,"Штаб"+str(i),leader.title+"  ·  "+str(count),("Сам решает" if group.auto else "Твой приказ") if count else "Выбыли",log_index==i)
 for i in mini(3,sim.reports.size()):
  var msg=sim.reports[i]
  label_at(Vector2(257,344+25*i),"%02d:%02d   "%[int(msg.time/60.),int(msg.time)%60]+msg.line,16,GOLD if msg.index==log_index else WHITE)
 var cmds=["Рядом","Стоять","В атаку","Отход","Доверить"]
 for i in 5:
  var x=29+(i%3)*154 if i<3 else 29+(i-3)*232
  button(x,410 if i<3 else 474,147 if i<3 else 224,54,"fix_"+cmds[i],cmds[i])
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
var chosen=[0]
var pace=2
var old_zoom=25.
var drag_id=null
var drag_start=Vector2.ZERO
var drag_end=Vector2.ZERO
var drag_time=0
var format_mode="Поле"
var preview={}
var destination=Vector2.ZERO
var heading=Vector2.LEFT
var frontage=0.
var feedback=""
var multi=false
const CLOCK=["Пауза","¼×","1×"]
const MODES_MAP=["Поле","Камера","Защита"]
func switch_orders(on):
 reset_controls()
 drag_id=null
 preview.clear()
 log_open=false
 sim.switch_mode(on)
 orders=on
 feedback=""
 format_mode="Поле"
 if on:
  if paused:pace=0
  old_zoom=w.width
  w.follow=-1
  var center=sim.CAMP
  var n=0
  for g in sim.squads:
   for id in sim.alive(g):
    center+=sim.people[id].pos
    n+=1
  w.target=(center-sim.CAMP)/n if n else sim.hero.pos
  w.target+=Vector2.LEFT*3.
  w.width=39.
 else:
  w.width=old_zoom
  w.follow=7
 buttons.clear()
 queue_redraw()
func tactics(key):
 if key=="Мой герой":
  w.target=sim.hero.pos
  return
 if key=="Герой":
  switch_orders(false)
  return
 if key=="Время":
  paused=false
  pace=(pace+1)%3
 if key=="Несколько":multi=!multi
 if key=="Обзор":
  var g=sim.squads[chosen[0]]
  w.target=sim.people[g.leader].pos
  return
 if key=="Все":chosen=range(sim.squads.size())
 if key.begins_with("unit"):
  var i=int(key.substr(4))
  if not multi:chosen=[i]
  elif i not in chosen:chosen.append(i)
  elif chosen.size()>1:chosen.erase(i)
 if key in MODES_MAP:format_mode=key
 var base=sim.squads[chosen[0]]
 if key=="Строй":
  var form=sim.FORMS[(sim.FORMS.find(base.form)+1)%sim.FORMS.size()]
  for i in chosen:
   var g=sim.squads[i]
   g.form=form
   var pos=Vector2.ZERO
   var ids=sim.alive(g)
   if ids.is_empty():continue
   for id in ids:pos+=sim.people[id].pos
   pos/=ids.size()
   if g.cmd in ["Позиция","Стоять"]:sim.issue([i],"Позиция",pos,g.face)
   elif g.cmd in ["Защита","Рядом"]:sim.issue([i],g.cmd,g.anchor,g.face,g.width,g.mark)
  feedback="Строй   ·   "+form
 if key=="Тактика":
  var mode=sim.BEHAVIOR[(sim.BEHAVIOR.find(base.mode)+1)%sim.BEHAVIOR.size()]
  for i in chosen:sim.squads[i].mode=mode
  feedback="Поведение   ·   "+mode
 if key=="Огонь":
  var mute=not base.silent
  for i in chosen:
   var g=sim.squads[i]
   g.silent=mute
   for id in g.ids:
    sim.people[id].foe=-1
    sim.people[id].think=0.
  feedback="Прекратить огонь" if mute else "Огонь разрешён"
 if key in ["Рядом","Стоять","В атаку","Отход"]:
  sim.issue(chosen,key,sim.CAMP if key=="Отход" else sim.hero.pos,Vector2.LEFT)
  feedback=key
func update_drag(p):
 drag_end=p
 var a=ground(drag_start)
 var b=ground(p)
 destination=a
 heading=sim.squads[chosen[0]].face
 frontage=0.
 if drag_start.distance_to(p)>19.:
  if Time.get_ticks_msec()-drag_time>370 and not line_gesture:
   frontage=sim.squads[chosen[0]].width
   heading=a.direction_to(b)
  else:
   line_gesture=true
   frontage=a.distance_to(b)
   heading=a.direction_to(b).orthogonal()
   if heading.dot(sim.squads[chosen[0]].face)<0.:heading=-heading
   destination=(a+b)*.5
 if format_mode=="Поле":preview=sim.plan_groups(chosen,destination,heading,frontage)
var line_gesture=false
func commit_drag(p):
 update_drag(p)
 var tapped=drag_start.distance_to(p)<=19.
 var id=pick(p,false) if tapped else -1
 if sim.ended or sim.mutiny:
  feedback="Командование недоступно"
 elif format_mode=="Защита":
  if id>=0 and not sim.enemy(sim.hero,sim.people[id]) and sim.people[id].get("unit",-1) not in chosen:
   sim.issue(chosen,"Защита",sim.people[id].pos,heading,0.,id)
   feedback="Защищать   ·   "+sim.people[id].title
   format_mode="Поле"
  else:feedback="Выбери героя или союзника вне выбранной группы"
 elif id>=0 and sim.enemy(sim.hero,sim.people[id]):
  sim.issue(chosen,"В атаку",sim.people[id].pos,heading,0.,id)
  feedback="Атаковать   ·   "+sim.people[id].title
 elif preview.is_empty():feedback="В строю никого нет"
 else:
  sim.issue(chosen,"Позиция",destination,heading,frontage)
  feedback="Занять позицию   ·   "+str(preview.size())
func command_event(e,i,p):
 if e is InputEventScreenTouch or e is InputEventMouseButton:
  if e.pressed:
   var key=hit(p)
   if key!="":
    pressing[i]=key
   elif drag_id==null and p.y<size.y-160 and p.y>82:
    drag_id=i
    drag_start=p
    line_gesture=false
    drag_time=Time.get_ticks_msec()
    if format_mode!="Камера":update_drag(p)
  else:
   var canceled=e is InputEventScreenTouch and e.canceled
   if i==drag_id:
    if format_mode!="Камера" and hit(p)=="" and not canceled:commit_drag(p)
    drag_id=null
    preview.clear()
   elif pressing.has(i):
    if not canceled and hit(p)==pressing[i]:tactics(pressing[i])
    pressing.erase(i)
 elif drag_id==i:
  if format_mode=="Камера":w.pan(e.relative)
  else:update_drag(p)
func arrow(start,end,col):
 draw_line(start,end,col,3.)
 var dir=end.direction_to(start)
 for sign_dir in [-1,1]:draw_line(end,end+dir.rotated(sign_dir*.52)*12.,col,3.)
func field_orders():
 var x=size.x*.5
 var y=size.y
 for i in chosen:
  var g=sim.squads[i]
  var ids=sim.alive(g)
  if ids.is_empty():continue
  var center=Vector2.ZERO
  for id in ids:
   var a=sim.people[id]
   center+=a.pos
   draw_circle(screen(a.pos),7.,GOLD,false,1.5)
   if g.cmd=="Позиция" and preview.is_empty():draw_circle(screen(a.hold),4.,Color(GOLD,.6))
  center/=ids.size()
  var to=g.anchor
  if g.cmd=="Рядом":to=sim.hero.pos
  if g.mark>=0:to=sim.people[g.mark].pos
  if g.cmd!="Стоять" and center.distance_to(to)>1. and (g.cmd!="В атаку" or g.mark>=0):
   arrow(screen(center),screen(to),RED if g.cmd=="В атаку" else GOLD)
  label_at(screen(sim.people[g.leader].pos,1.9),str(i+1),18,GOLD)
 for q in preview.values():
  draw_circle(screen(q),8.,Color("60dcba99"))
  draw_circle(screen(q),8.,GREEN,false,1.5)
 if not preview.is_empty():arrow(screen(destination),screen(destination+heading*2.),GREEN)
 var first=sim.squads[chosen[0]]
 var top=["Герой","Время","Поле","Камера","Защита","Строй","Тактика","Огонь"]
 var captions=["К герою",CLOCK[pace],"Приказ","Камера","Защищать",first.form,first.mode,"Запрещён" if first.silent else "Разрешён"]
 var subs=["","Время","","","","Строй","Поведение","Огонь"]
 for j in 8:
  button(x-696+j*174,12,168,68,top[j],captions[j],subs[j],top[j]==format_mode or j==0)
 var tip="Тап — идти или атаковать   ·   Линия — растянуть строй   ·   Зажми и потяни — повернуть"
 if format_mode=="Камера":tip="Перетаскивай карту. Для приказа нажми «Приказ»."
 if format_mode=="Защита":tip="Укажи того, кого нужно охранять"
 if feedback!="" and format_mode=="Поле":tip=feedback
 if not sim.front and feedback=="" and format_mode=="Поле":tip="«В атаку» — начать бой у лагеря   ·   Тап по земле — занять позицию"
 if sim.hero.state==1:tip="Герой ранен   ·   «Рядом» отправит бойцов на помощь"
 if sim.mutiny:tip="Спутники отказались сражаться"
 if sim.ended:tip=sim.result+"   ·   Вернись к герою для итогов"
 label_at(Vector2(x,104),tip,19,GOLD)
 var keys=["Все","Несколько","Рядом","Стоять","В атаку","Отход"]
 for j in 6:button(x-615+j*206,y-159,199,57,keys[j],keys[j],"",j==1 and multi)
 var width=295.
 for i in sim.squads.size():
  var g=sim.squads[i]
  var count=sim.alive(g).size()
  button(x+(i-1)*width,y-92,width-6,80,"unit"+str(i),g.name+"  ·  "+str(count),sim.people[g.leader].title+"  /  "+g.cmd if count else "Выбыли",i in chosen)
 button(x+308,y-92,196,80,"Обзор","К отряду")
 button(x-510,y-92,200,80,"Мой герой","Где герой")
