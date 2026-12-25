extends Control
var w
var sim
var actors=[]
var paused=false
var aim=""
var cursor=null
var page=""
var selected_job=0
var gender=0
var bonus=[0,0,0,0]
var name_field=LineEdit.new()
var camp=preload("res://camp.gd").new()
var chosen_tree={}
var selected_site={}
var plan=-1
var plot=null
var status=""
var axe_node
var save_exists=FileAccess.file_exists("user://wanderer17.dat")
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
 w.vp.add_child(camp)
 add_child(name_field)
 name_field.max_length=15
 name_field.placeholder_text="Имя героя"
 name_field.select_all_on_focus=true
 name_field.text="Дорин"
 name_field.add_theme_font_size_override("font_size",25)
 name_field.alignment=HORIZONTAL_ALIGNMENT_CENTER
 name_field.text_submitted.connect(func(_name):name_field.release_focus())
 prefs()
 if get_tree().has_meta("load17"):
  get_tree().remove_meta("load17")
  start.call_deferred(-1)
 w.MIN_SPAN=13.
 w.width=21.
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
 if job<0:
  if not sim.restore():
   status="Не удалось загрузить сохранение"
   return
 else:
  var title=name_field.text.strip_edges()
  sim.start(job,title if title!="" else "Странник",gender,bonus)
 name_field.release_focus()
 name_field.hide()
 w.target=sim.hero.pos
 w.focus=w.target
 w.width=21.
 w.span=w.width
 for a in sim.people:
  var key=w.parties.models.PEOPLE[(1 if sim.ranged(a) else 0)+2*(sim.sex if a==sim.hero else 0)]
  actors.append(w.parties.models.actor(w.vp,key))
 axe_node=Node3D.new()
 actors[0].add_child(axe_node)
 camp.box(axe_node,Vector3(.0,0.,.29),Vector3(.043,.043,.66),"916340")
 camp.box(axe_node,Vector3(.0,.06,.57),Vector3(.08,.27,.15),"adc4ca")
 axe_node.position=Vector3(-.25,.67,.15)
 tick(0.)
func tick(dt):
 w.apply_pair()
 w.width=minf(w.width,84.)
 var elapsed=0. if paused or settings or page!="" or sim.hero==null or sim.ended else minf(dt,.25)
 sim.weather_wet=w.weather.rain
 sim.advance(elapsed)
 camp.update(sim,elapsed)
 if axe_node:
  axe_node.visible=sim.work.get("verb","")=="Рубить" and not sim.hero.going
  if axe_node.visible:axe_node.rotation.x=-1.24*(1.-sim.work.progress)
 w.sim_clock+=elapsed
 for shader in [w.mat,w.grade,w.flora.material,w.flora.undergrowth]:
  shader.set_shader_parameter("sim_clock",w.sim_clock)
 if w.follow==7 and sim.hero!=null:w.target=sim.hero.pos
 w.update_camera(minf(dt,.08))
 var ice=w.parties.nav.frozen
 w.weather.step(elapsed)
 if ice!=w.parties.nav.frozen:sim.refresh_map()
 for a in sim.people:
  var n=actors[a.id]
  var q=a.pos
  var swing=clampf(1.-(sim.time-a.swing)*3.,0.,1.)
  var pos=Vector3(q.x,w.parties.ground(q)+(.1 if a.state else 0.),q.y)
  n.position=n.position.lerp(pos,1.-exp(-dt*30.)) if n.position.distance_to(pos)<.6 and elapsed>0. else pos
  if a==sim.hero:w.flora.material.set_shader_parameter("actor_pos",n.position+Vector3.UP*.58)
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
  sim.interrupt()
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
 if plan>=0:
  plot=ground(p)
  return
 var id=pick(p,aim!="" and sim.SKILLS[aim][6]=="heal")
 if aim!="":
  var q=sim.people[id].pos if id>=0 and sim.SKILLS[aim][6]=="shot" and aimer==null else ground(p)
  sim.interrupt()
  if sim.request(aim,q,id):aim=""
 elif id>=0:
  var a=sim.people[id]
  inspect_id=id
  inspect_end=sim.time+3.
  if sim.enemy(sim.hero,a):
   deselect()
   sim.interrupt()
   if sim.targeting!=1:sim.target_hero(a)
   else:
    sim.stopped=false
    sim.hero.think=0.
 elif interact_at(p):return
 elif movement==0:
  deselect()
  sim.interrupt()
  inspect_id=-1
  sim.move_hero(ground(p))
func action(key):
 cursor=null
 w.tap=false
 if key=="Закрыть":
  page=""
  status=""
  buttons.clear()
  return
 if key=="Меню":
  page="Меню"
  reset_controls()
  return
 if key=="Управление" or key=="Готово":
  reset_controls()
  settings=key=="Управление"
  name_field.visible=sim.hero==null and not settings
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
  creation_action(key)
  return
 if world_action(key):return
 match key:
  "Сначала":page="Сброс"
  "Пауза","Играть":
   reset_controls()
   paused=!paused
  "К герою":w.follow=7
  "Стоп","Отмена":
   deselect()
   sim.interrupt()
   if aim=="":sim.stop()
   reset_controls()
  _:
   if key not in sim.SKILLS:return
   sim.interrupt()
   deselect()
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
   if page!="" or settings or sim.hero==null or sim.ended or (p.x<347 and p.y<104):return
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
func _draw():
 buttons.clear()
 if sim==null:return
 if settings:
  menu()
  return
 if sim.hero==null:
  title_screen()
  return
 if page!="":
  modal()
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
   if (aim in ["Лечение","Перевязка"] or a.side==0):label_at(screen(a.pos,.3),"+",18,WHITE)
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
 var top=["К герою","Меню","Играть" if paused else "Пауза","Сохранить"]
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
 field_tools(x,y)
 var cancel="Отмена" if aim!="" or plan>=0 or not sim.work.is_empty() else "Стоп"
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
 if paused:hint="Пауза   "+hint
 if sim.ended or h.state:hint="Поражение   ·   Меню → Загрузить или новая игра"
 if hint!="":label_at(Vector2(x,y-170),hint,21,GOLD)
func menu():
 var c=size*.5
 var x=c.x-425
 var y=c.y-270
 draw_rect(Rect2(Vector2.ZERO,size),Color("080f15aa"))
 panel(Rect2(x,y,850,540),Color("101b20fa"),Color("b79a69"))
 label_at(Vector2(x+176,y+51),"Управление",30,GOLD)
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

func points():
 return 3-bonus[0]-bonus[1]-bonus[2]-bonus[3]
func creation_action(key):
 if key.begins_with("class"):selected_job=int(key.right(1))
 elif key.begins_with("plus") and points()>0:bonus[int(key.right(1))]+=1
 elif key.begins_with("minus") and bonus[int(key.right(1))]>0:bonus[int(key.right(1))]-=1
 elif key=="Пол":gender=1-gender
 elif key=="В путь":start(selected_job)
 elif key=="Продолжить" and save_exists:start(-1)
func icon(k,center,extent=48,active=false):
 var rect=Rect2(center-Vector2.ONE*extent*.5,Vector2.ONE*extent)
 frame(rect,active)
 draw_texture_rect(icons[k],rect,false)
func title_screen():
 var c=size*.5
 var x=c.x-531
 var y=c.y-313
 draw_rect(Rect2(Vector2.ZERO,size),Color("0c0b10a1"))
 panel(Rect2(x,y,1062,626),Color("151417f8"),Color("c49c64"))
 label_at(Vector2(x+176,y+46),"E I R D A N",30,GOLD)
 label_at(Vector2(x+749,y+46),"Создание героя",29,WHITE)
 draw_line(Vector2(x+376,y+25),Vector2(x+376,y+601),Color("765637"))
 icon(["Мужчина","Женщина"][gender],Vector2(x+188,y+175),176,true)
 button(x+52,y+288,272,54,"Пол","‹    "+["Мужчина","Женщина"][gender]+"    ›")
 name_field.position=Vector2(x+52,y+359)
 name_field.size=Vector2(272,58)
 button(x+52,y+448,272,68,"В путь","В путь","Новая игра",true)
 if save_exists:button(x+52,y+535,272,58,"Продолжить","Загрузить")
 else:label_at(Vector2(x+188,y+564),"Сохранений пока нет",17)
 for j in 4:
  var left=x+405+157*j
  var r=Rect2(left,y+90,145,124)
  buttons.append([r,"class"+str(j)])
  panel(r,Color("48301f") if j==selected_job else INK,GOLD if j==selected_job else Color("715431"))
  icon(["Защита","Следопыт","Огнешар","Кинжал"][j],Vector2(left+72,y+138),64,j==selected_job)
  label_at(Vector2(left+72,y+190),sim.JOBS[j],21)
 label_at(Vector2(x+717,y+250),"Свободных очков  ·  "+str(points()),21,GOLD)
 for j in 4:
  var line=y+311+j*68
  icon(sim.ATTR[j],Vector2(x+437,line),38)
  label_at(Vector2(x+551,line-10),sim.ATTR[j],20)
  label_at(Vector2(x+551,line+13),["Урон и рубка","Скорость бега","Здоровье и силы","Восст. маны"][j],16,GOLD)
  button(x+708,line-26,74,52,"minus"+str(j),"−")
  label_at(Vector2(x+855,line),str(sim.BASE[selected_job][j]+bonus[j]),25,GOLD)
  button(x+934,line-26,74,52,"plus"+str(j),"+")
 label_at(Vector2(x+719,y+585),status if status!="" else "На старте есть оружие, топор и три порции еды.",17)
func deselect():
 chosen_tree={}
 selected_site={}
 plan=-1
 plot=null
func nearest(p=null):
 var best={}
 var score=INF
 var nearby_trees=[]
 var middle=sim.hero.pos if p==null else ground(p)
 for key in w.flora.chunks:
  if (Vector2(key)*16.+Vector2(8,8)).distance_to(middle)>28.:continue
  for t in w.flora.trees_at(key):
   var d=sim.hero.pos.distance_to(t.pos)
   if p!=null:
    var bottom=screen(t.pos)
    var top=screen(t.pos,t.height*.87)
    var spot=Geometry2D.get_closest_point_to_segment(p,bottom,top)
    d=spot.distance_to(p)+absf(spot.y-lerpf(bottom.y,top.y,.58))*.075
    if d>clampf(size.x/w.span*.72,24.,66.):continue
   if p==null:
    nearby_trees.append(t)
    continue
   if d<score:
    score=d
    best=t
 if p==null:
  var origin_pt=sim.hero.pos
  nearby_trees.sort_custom(func(a,b):return origin_pt.distance_squared_to(a.pos)<origin_pt.distance_squared_to(b.pos))
  for t in nearby_trees.slice(0,12):
   if sim.approach(t.pos,1.38,true):return t
 return best
func interact_at(p):
 if not sim.work.is_empty():return false
 for site in sim.sites:
  var top=screen(site.pos,1.8 if site.type==3 else .65)
  if p.distance_to(Geometry2D.get_closest_point_to_segment(p,screen(site.pos),top))<maxf(28.,size.x/w.span*sim.RAD[site.type]):
   deselect()
   selected_site=site
   return true
 var t=nearest(p)
 if t.is_empty():return false
 deselect()
 chosen_tree=t
 return true
func world_action(key):
 match key:
  "Сохранить":
   if sim.save_game():
    save_exists=true
    status="Сохранено"
   else:status="Сохраняй на суше вне боя и работы"
   sim.note(status)
  "Продолжить":
   if save_exists:
    get_tree().set_meta("load17",true)
    get_tree().call_deferred("reload_current_scene")
  "Заново":get_tree().call_deferred("reload_current_scene")
  "Рюкзак","Стройка":
   deselect()
   reset_controls()
   page=key
   status=""
  "Еда":status="Восстановлено здоровье" if sim.eat() else "Не нужна еда или запасы закончились"
  "Топор":
   reset_controls()
   deselect()
   chosen_tree=nearest()
   if chosen_tree.is_empty():sim.note("Поблизости нет деревьев")
   else:
    w.follow=-1
    w.target=chosen_tree.pos
  "Рубить":
   if not chosen_tree.is_empty() and sim.begin("Рубить",chosen_tree):
    w.follow=7
    deselect()
  "Поставить":
   if plot!=null and sim.place(plan,plot):
    w.follow=7
    deselect()
  "Продолжить стройку","Отдых","Открыть":
   if not selected_site.is_empty():
    var verb="Строить" if key=="Продолжить стройку" else key
    if sim.begin(verb,selected_site):
     w.follow=7
     if key!="Открыть":deselect()
  "Сложить","Забрать":
   if not selected_site.is_empty():sim.store_wood(selected_site,key=="Сложить")
  _:
   if not key.begins_with("build"):return false
   plan=int(key.right(1))
   page=""
   plot=null
 return true
func modal():
 var c=size*.5
 var x=c.x-461
 var y=c.y-250
 draw_rect(Rect2(Vector2.ZERO,size),Color("090a10a6"))
 panel(Rect2(x,y,922,500),Color("181417fc"),Color("b38c54"))
 label_at(Vector2(x+200,y+48),{"Рюкзак":"Герой и рюкзак","Стройка":"Лагерь и стройка","Меню":"Путешествие","Сброс":"Новая игра"}[page],29,GOLD)
 button(x+740,y+19,157,58,"Закрыть","Закрыть")
 if page=="Меню":
  button(x+132,y+130,310,88,"Сохранить","Сохранить","Один слот",true)
  if save_exists:button(x+476,y+130,310,88,"Продолжить","Загрузить","Последнее сохранение")
  button(x+132,y+253,310,88,"Управление","Управление")
  button(x+476,y+253,310,88,"Сначала","Новая игра")
 elif page=="Сброс":
  label_at(c,"Несохранённый прогресс будет потерян.",23)
  button(c.x-136,c.y+82,272,70,"Заново","Создать героя", "",true)
 elif page=="Рюкзак":
  var h=sim.hero
  icon(["Мужчина","Женщина"][sim.sex],Vector2(x+100,y+151),100)
  label_at(Vector2(x+282,y+127),h.title,23,GOLD)
  label_at(Vector2(x+282,y+166),sim.JOBS[h.job]+"  ·  %d / %d ОЗ"%[h.hp,h.maxhp],18)
  for i in 4:
   var py=y+253+i*50
   icon(sim.ATTR[i],Vector2(x+64,py),30)
   label_at(Vector2(x+188,py),sim.ATTR[i],19)
   label_at(Vector2(x+326,py),str(sim.stats[i]),21,GOLD)
  draw_line(Vector2(x+422,y+93),Vector2(x+422,y+430),Color("745335"))
  var names=[sim.WEAPONS[h.job],"Топор лесоруба","Брёвна  %d / %d"%[sim.pack["Брёвна"],sim.wood_limit],"Провизия  × "+str(sim.pack["Провизия"])]
  for i in 4:
   var py=y+133+i*81
   icon([sim.KITS[h.job][0],"Топор","Брёвна","Провизия"][i],Vector2(x+488,py),54)
   label_at(Vector2(x+652,py),names[i],20)
  button(x+763,y+345,134,60,"Еда","Съесть")
  if status=="":label_at(Vector2(c.x,y+460),"Урон  %d    ·    Скорость  %.2f    ·    Еда восстанавливает 24 ОЗ"%[h.damage,h.speed],18,GOLD)
 elif page=="Стройка":
  for i in 4:
   var r=Rect2(x+28+i*218,y+111,209,234)
   panel(r,INK,Color("946c43"))
   buttons.append([r,"build"+str(i)])
   icon(sim.PLANS[i],r.get_center()-Vector2(0,39),111)
   label_at(r.get_center()+Vector2(0,52),sim.PLANS[i],22)
   label_at(r.get_center()+Vector2(0,87),"Брёвна  × "+str(sim.COST[i]),19,GOLD)
  label_at(Vector2(c.x,y+385),"В рюкзаке брёвен  ·  "+str(sim.pack["Брёвна"]),22,GOLD)
  label_at(Vector2(c.x,y+429),"Выбери проект и коснись земли. Незаконченную стройку можно продолжить позже.",18)
 if status!="":label_at(Vector2(c.x,y+461),status,18,GOLD)
func field_tools(x,y):
 for i in 3:
  var k=["Рюкзак","Топор","Стройка"][i]
  var pos=Vector2(60+93*i,166)
  icon(k,pos,64,k=="Стройка" and plan>=0)
  buttons.append([Rect2(pos-Vector2(42,43),Vector2(84,101)),k])
  label_at(pos+Vector2(0,53),k,16)
 label_at(Vector2(143,251),"Брёвна   %d / %d"%[sim.pack["Брёвна"],sim.wood_limit],18,GOLD)
 var base=Vector2(x,y-202)
 if not sim.work.is_empty():
  var task=sim.work
  var progress=task.progress
  var text=task.verb
  if sim.hero.going:text="Подойти"
  elif task.verb=="Рубить":progress=(sim.hits.get(task.obj.pos,0)+progress)/4.
  elif task.verb=="Строить":progress=(task.obj.built+progress)/sim.COST[task.obj.type]
  ring(task.obj.pos,.8,GOLD)
  panel(Rect2(base-Vector2(172,33),Vector2(344,66)))
  label_at(base-Vector2(0,9),text,20,GOLD)
  draw_rect(Rect2(base+Vector2(-150,12),Vector2(300,8)),Color("55412b"))
  draw_rect(Rect2(base+Vector2(-150,12),Vector2(300*progress,8)),GREEN)
 elif plan>=0:
  var msg="Коснись земли для размещения"
  if plot!=null:
   msg=sim.blocked(plan,plot)
   ring(plot,sim.RAD[plan],GREEN if msg=="" else RED,.28)
   if msg=="":msg=sim.PURPOSE[plan]
  button(x-227,y-241,454,76,"Поставить","Построить  ·  "+sim.PLANS[plan],msg,true)
 elif not chosen_tree.is_empty():
  ring(chosen_tree.pos,.8,GOLD,.16)
  button(x-165,y-243,330,76,"Рубить","Срубить дерево","Четыре удара  ·  до 4 брёвен",true)
 elif not selected_site.is_empty():
  var s=selected_site
  ring(s.pos,sim.RAD[s.type],GOLD)
  if not sim.complete(s):
   button(x-178,y-242,356,75,"Продолжить стройку","Достроить  ·  "+sim.PLANS[s.type],"%d / %d брёвен"%[s.built,sim.COST[s.type]],true)
  elif s.type==2 and sim.hero.pos.distance_to(s.pos)<2.:
   button(x-198,y-242,192,75,"Сложить","Сложить","Рюкзак  ·  "+str(sim.pack["Брёвна"]))
   button(x+5,y-242,192,75,"Забрать","Забрать","Сундук  ·  "+str(s.wood))
  else:
   var action_name="Открыть" if s.type==2 else "Отдых"
   button(x-175,y-242,350,75,action_name,sim.PLANS[s.type]+"  ·  "+action_name,sim.PURPOSE[s.type],true)
