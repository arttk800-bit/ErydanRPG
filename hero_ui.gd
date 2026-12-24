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
 var elapsed=0. if paused or sim.hero==null or sim.ended else minf(dt,.25)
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
func select(p):
 var id=pick(p,true)
 if aim!="":
  var q=sim.people[id].pos if id>=0 and sim.SKILLS[aim][6]=="shot" else ground(p)
  if sim.request(aim,q,id):aim=""
 elif id>=0:
  var a=sim.people[id]
  inspect_id=id
  inspect_end=sim.time+3.
  if sim.enemy(sim.hero,a) and not a.state:sim.target_hero(a)
 else:
  inspect_id=-1
  sim.move_hero(ground(p))
func action(key):
 cursor=null
 w.tap=false
 if sim.hero==null:
  start(int(key))
  return
 match key:
  "Сначала":get_tree().call_deferred("reload_current_scene")
  "Пауза","Играть":paused=!paused
  "К герою":w.follow=7
  "Стоп","Отмена":
   if aim=="":sim.stop()
   aim=""
   orders=false
  "Приказы":
   orders=!orders
   aim=""
  "Рядом","Стоять","В атаку","Отход":
   orders=false
   sim.command(key)
  _:
   if key not in sim.SKILLS:return
   orders=false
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
   if p.x<347 and p.y<104:return
   var key=hit(p)
   if key!="":
    pressing[i]=key
    return
   if sim.hero==null or sim.ended:return
   w.fingers[i]=p
   w.press=p
   w.tap=w.fingers.size()==1
   cursor=p if w.tap and aim!="" else null
  elif pressing.has(i):
   var key=pressing[i]
   pressing.erase(i)
   if hit(p)==key:action(key)
  elif w.fingers.has(i):
   if w.tap and hit(p)=="" and not (e is InputEventScreenTouch and e.canceled):select(p)
   cursor=null
   w.fingers.erase(i)
   w.tap=false
  w.reset_pair()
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
 label_at(mid+Vector2(0,79),"Тап по земле — идти, по врагу — атаковать. Спутникам отдавай приказы.",21)
 label_at(mid+Vector2(0,116),"Выбери навык, удерживай палец на поле для прицела и отпусти.",21)
 label_at(mid+Vector2(0,163),"Огонь по своим включён. Дозор ответит на удар.",21,RED)
func _draw():
 buttons.clear()
 if sim==null:return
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
  var c=GOLD if a==h else (RED if sim.enemy(h,a) else (BLUE if a.side==0 else GREEN))
  var p=screen(a.pos,.35 if a.state else 1.18)
  var length=clampf(660./w.span,15.,42.)
  if a==h or a.id==h.foe or a.ward>sim.time or a.guard>sim.time:
   ring(a.pos,.49,BLUE if a.ward>sim.time or a.guard>sim.time else c,.16)
  draw_rect(Rect2(p.x-length*.5-1,p.y-4,length+2,7),INK)
  draw_rect(Rect2(p.x-length*.5,p.y-3,length*(a.hp/a.maxhp if not a.state else a.bleed/16.),5),WHITE if sim.time-a.hit<.15 else c)
  if a.state:label_at(p-Vector2(0,14),"+ %d"%ceili(a.bleed),15,WHITE)
  elif a==h:label_at(p-Vector2(0,17),"Я",18,GOLD)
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
   if spec[6]=="shot" and id>=0:q=sim.people[id].pos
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
 var top=["К герою","Играть" if paused else "Пауза","Сначала"]
 for i in 3:button(size.x-428+i*138,16,130,62,top[i],top[i],"",i==1 and paused)
 if not sim.notes.is_empty() and sim.time-sim.notes[0][1]<3.8:
  label_at(Vector2(x,46),sim.notes[0][0],21)
 if inspect_id>=0 and sim.time<inspect_end:
  var a=sim.people[inspect_id]
  label_at(Vector2(x,82),"%s   ·   %d / %d"%[a.title,ceili(a.hp),a.maxhp],20)
 var sy=y-100
 var kit=sim.KITS[h.job]
 button(x-532,sy,160,80,"Приказы","Приказы",sim.order,orders)
 for i in 4:
  var key=kit[i]
  var spec=sim.SKILLS[key]
  var left=sim.cooldown.get(key,0.)-sim.time
  var info="%.1f с"%left if left>0. else ("%d маны" if spec[5] else "%d сил")%spec[2]
  button(x-362+i*182,sy,172,80,key,"Огненный шар" if key=="Огнешар" else key,info,aim==key)
 var cancel="Отмена" if aim!="" else "Стоп"
 button(x+366,sy,160,80,cancel,cancel)
 if orders:
  var choices=["Рядом","В атаку","Стоять","Отход"]
  for i in 4:button(x-532+i*170,sy-78,162,66,choices[i],choices[i],"",choices[i]==sim.order)
 else:
  var text=""
  if h.hp<h.maxhp*.3:text="Тяжёлое ранение  ·  движение замедлено"
  if aim!="":text=sim.SKILLS[aim][7]
  if not sim.cast.is_empty():text="Подготовка   ·   "+sim.cast.key
  if h.state==1:text="Без сознания   ·   %d с до гибели"%ceili(h.bleed)
  if sim.ended:text="Герой погиб   ·   нажми «Сначала»"
  elif paused:text="Пауза   ·   "+text
  if text!="":label_at(Vector2(x,sy-32),text,23,GOLD)
