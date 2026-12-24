extends Control
const Fighter=preload("res://actor.gd")
const Yard=preload("res://yard.gd")
var yard
var hero
var foe
var screen=SubViewport.new()
var display=TextureRect.new()
var hud=Control.new()
var where=0
var here=0
var ranged=false
var rival=true
var mode="map"
var travel=0.0
var elapsed=0.0
var hitstop=0.0
var result_time=0.0
var arrows=[]
var controls={}
var motion=Vector2.ZERO
var axis=Vector2.ZERO
var manual=false
var buttons=[]
var tips=[]
var left_origin=Vector2.ZERO
var won=[false,false]
var test=false
var rng=RandomNumberGenerator.new()
var block_dir=Vector2.ZERO
var hit_count=0
var block_count=0
var shot_count=0
var clash_count=0
var last_scene=-1

func _ready():
 screen.own_world_3d=true
 screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(screen)
 display.texture=screen.get_texture()
 display.mouse_filter=Control.MOUSE_FILTER_IGNORE
 display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 display.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 var grade=ShaderMaterial.new()
 grade.shader=preload("res://pixels.gdshader")
 display.material=grade
 add_child(display)
 display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 display.hide()
 add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.draw.connect(paint)
 resized.connect(rescale)
 rescale()
 get_tree().quit_on_go_back=false
 test="--test" in OS.get_cmdline_user_args()
 if test:call_deferred("tests")

func rescale():
 screen.size=Vector2i(roundi(360*size.aspect()),360)

func _notification(what):
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  if mode=="fight":pause_duel()
 if what==NOTIFICATION_WM_GO_BACK_REQUEST:
  if mode=="fight":pause_duel()
  elif mode=="map":get_tree().quit()
  else:to_map()

func reset_touch():
 controls.clear()
 motion=Vector2.ZERO
 axis=Vector2.ZERO
 manual=false
 block_dir=Vector2.ZERO
 if hero:hero.block=false

func pause_duel():
 if hero.state=="wind":hero.enter("free")
 reset_touch()
 mode="pause"

func to_map():
 reset_touch()
 mode="map"
 display.hide()
 screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
 buttons.clear()

func start():
 reset_touch()
 if yard:yard.free()
 arrows.clear()
 tips.clear()
 elapsed=0
 hitstop=0
 where=clampi(where,0,1)
 here=where
 yard=Yard.new()
 screen.add_child(yard)
 yard.setup(where==1)
 hero=Fighter.new()
 foe=Fighter.new()
 for f in [hero,foe]:
  var mine=f==hero
  var x=3.45 if where==0 else 4.9
  yard.add_child(f)
  f.setup(ranged if mine else rival,Vector2(-x if mine else x,0))
  f.dir=Vector2.RIGHT if mine else Vector2.LEFT
  f.aim=f.dir
  f.pose(0.01)
 yard.follow(hero.pos,foe.pos,1)
 mode="pause"
 buttons.clear()
 screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 display.show()

func _physics_process(dt):
 hud.queue_redraw()
 if test:return
 if mode=="trip":
  travel+=dt*.78
  if travel>=1:start()
 elif mode=="end":
  result_time+=dt
  for f in [hero,foe]:
   if f.hp<=0:
    f.clock+=dt
    f.pose(dt)
 elif mode=="fight":
  if hitstop>0:
   hitstop-=dt
   return
  step(dt,false)

func step(dt,bots):
 elapsed+=dt
 if bots:think(hero,foe,dt)
 else:
  hero.wish=motion
  if block_dir.length()>.12:hero.aim=block_dir.normalized()
  elif manual:hero.aim=axis.normalized()
  else:hero.aim=hero.pos.direction_to(foe.pos)
  if hero.state!="wind" and hero.state!="strike":manual=false
 think(foe,hero,dt)
 for f in [hero,foe]:
  f.move_tick(dt)
  f.pos=yard.clamp_pos(f.pos+f.vel*dt,.34)
 var d=foe.pos-hero.pos
 if d.length()<.79:
  var push=(.79-d.length())*.5*d.normalized()
  hero.pos=yard.clamp_pos(hero.pos-push,.34)
  foe.pos=yard.clamp_pos(foe.pos+push,.34)
 for f in [hero,foe]:f.pose(dt)
 if int(elapsed*60)%2:
  contact(hero,foe,dt)
  contact(foe,hero,dt)
 else:
  contact(foe,hero,dt)
  contact(hero,foe,dt)
 fly(dt)
 yard.follow(hero.pos,foe.pos,dt)
 for i in range(tips.size()-1,-1,-1):
  tips[i].t-=dt
  if tips[i].t<=0:tips.remove_at(i)
 if hero.hp<=0 or foe.hp<=0:
  mode="end"
  result_time=0
  if hero.hp>0:won[where]=true
  reset_touch()

func think(f,t,dt):
 var delta=t.pos-f.pos
 var dist=delta.length()
 var face=delta.normalized()
 var side=face.orthogonal()*f.sign_side
 var rock=yard.obstruction(f.pos,t.pos,.36)
 var free=rock==Vector3.ZERO
 if f.ai_timer<=0:
  f.ai_timer=rng.randf_range(.27,.58)
  f.plan=rng.randi_range(0,9)
  if rng.randf()<.22:f.sign_side*=-1
 f.aim=face
 f.wish=Vector2.ZERO
 f.block=false
 if f.bow and t.bow:
  if t.state=="strike" and t.clock<.33 and f.state=="free" and f.plan<7:
   f.wish=side
   return
  if yard.clamp_pos(f.pos+side*.96,.39).distance_to(f.pos)<.58:
   f.sign_side*=-1
   side=-side
  if t.state=="wind" and t.charge>.58 and f.plan<7:
   f.wish=side
 if f.state=="wind":
  if f.bow:
   f.aim=(delta+t.vel*(dist/19.0)*.62).normalized().rotated((f.plan-5)*.013)
   if f.charge>=.80+f.plan*.02 or dist<2.1 and f.charge>.38:f.release()
  elif f.charge>=.45+.045*f.plan or dist<1.1:f.release()
  return
 if f.state not in ["free","guard"]:return
 if not free and dist>1.5:
  var w=Vector2(rock.x,rock.y)-f.pos
  var steer=w.normalized().orthogonal()
  if steer.dot(face)<0:steer=-steer
  f.wish=(face*.62+steer*1.12).normalized()
  return
 if f.bow:
  if dist<2.75 and f.ability<=0 and f.stamina>=26:
   f.skill()
  elif dist<2.25 and t.state in ["wind","strike"] and f.plan<6:
   f.block=true
   f.wish=-face
  elif dist<3.6 and f.plan<6:
   f.wish=(-face+side*.86).normalized()
   if yard.clamp_pos(f.pos+f.wish,.45).distance_to(f.pos)<.5:f.wish=side
  elif dist>9.6:f.wish=face
  elif t.bow and t.state=="wind" and t.charge>.35 and f.plan<8:f.wish=side
  elif f.cooldown<=0 and f.stamina>21 and f.plan>0:f.begin()
  else:f.wish=side*.65
 else:
  var danger=(t.state=="wind" and t.charge>.42) or (t.state=="strike" and t.clock<.5)
  for a in arrows:
   if a.owner==t and f.pos.distance_to(a.p)<3.7:danger=true
  if danger and (t.bow or dist<2.45) and f.plan<7 and f.stamina>14:
   f.block=true
   f.wish=face if t.bow else -face*.25
  elif dist<1.9 and f.ability<=0 and (t.state=="guard" or f.plan==7):f.skill()
  elif dist<=1.83 and f.cooldown<=0 and f.stamina>20 and f.plan>0:f.begin()
  elif dist>1.65:f.wish=(face+side*(.42 if danger else .1)).normalized()
  else:f.wish=(side*.69-face*.68).normalized()

func note(f,text,color):
 tips.append({"p":f.pos,"text":text,"c":color,"t":.68})

func damage(t,source,power,push,kind):
 if t.hp<=0:return
 var incoming=(source-t.pos).normalized()
 var front=t.dir.dot(incoming)>(.51 if t.bow else .18)
 var guard=t.state=="guard" and front and (not t.bow or kind!="arrow")
 var perfect=guard and t.clock<.22
 if guard:
  var cost=power*(.23 if perfect else 1.07 if t.bow else .7)
  if kind=="bash":cost+=39
  var broken=t.stamina<cost
  t.pay(cost)
  if not broken:
   t.vel-=incoming*push*.45
   block_count+=1
   note(t,"ПАРИРОВАНИЕ" if perfect else "БЛОК",Color("a7e4f2"))
   hitstop=.065
   return 2 if perfect else 1
  note(t,"ПРОБОЙ",Gold)
  power*=.66
 var loss=roundi(power)
 t.hp=maxf(0,t.hp-loss)
 hit_count+=1
 t.hurt=.33
 hitstop=.075
 note(t,"−"+str(loss),Color("ffc1a4"))
 if t.hp<=0:
  t.enter("dead")
  t.vel=-incoming*push
 else:t.react(.65 if kind=="bash" or guard else .24,-incoming*push)
 return 0

func flat(v):
 return Vector2(v.x,v.z)

func contact(f,t,dt):
 if f.hp<=0 or t.hp<=0 or f.resolved:return
 if f.state=="bash":
  if f.clock>.055 and f.pos.distance_to(t.pos)<1.32 and f.dir.dot(t.pos-f.pos)>.25 and yard.obstruction(f.pos,t.pos,.04)==Vector3.ZERO:
   f.resolved=true
   damage(t,f.pos,12,6.1,"bash")
  return
 if f.state!="strike":return
 if f.bow:
  f.resolved=true
  var arrow=yard.box(Vector3.ZERO,Vector3(.048,.048,.8),"e7c98e")
  var p=f.pos+f.dir*.39
  arrow.rotation.y=atan2(f.dir.x,f.dir.y)
  arrows.append({"owner":f,"p":p,"v":f.dir*(10+f.charge*10),"o":arrow,"power":12+f.charge*25,"from":f.pos})
  shot_count+=1
  return
 var hand=f.socket("prop-weapon_R")
 var base=hand*Vector3.UP*.1
 var tip=hand*Vector3.UP*.946
 var phase=f.player.current_animation_position
 if f.old_tip!=Vector3.ZERO and phase>.29 and phase<.68:
  var velocity=flat(tip-f.old_tip)/dt
  var reach=t.pos-f.pos
  var speed=velocity.dot(reach.normalized())
  if speed>1.0:
   for j in 4:
    var h=f.old_hand.lerp(base,(j+1)*.25)
    var end=f.old_tip.lerp(tip,(j+1)*.25)
    var x=flat(h)
    var y=flat(end)
    if yard.obstruction(f.pos,y,.035)!=Vector3.ZERO:
     f.resolved=true
     clash_count+=1
     f.react(.34,-f.dir*1.4)
     note(f,"КАМЕНЬ" if where==0 else "ДЕРЕВО",Gold)
     return
    var near=Geometry2D.get_closest_point_to_segment(t.pos,x,y)
    if near.distance_to(t.pos)<.375 and end.y>.25 and end.y<1.98:
     f.resolved=true
     var dmg=14+f.charge*15+minf(13,speed*1.27)
     var parry=damage(t,f.pos,dmg,2.1+f.charge*1.3,"blade")
     if parry==2:f.react(.53,-f.dir*2.6)
     break
 f.old_tip=tip
 f.old_hand=base

func fly(dt):
 for i in range(arrows.size()-1,-1,-1):
  var a=arrows[i]
  var t=hero if a.owner==foe else foe
  var p=a.p+a.v*dt
  var stop=yard.obstruction(a.p,p,.035)!=Vector3.ZERO or absf(p.x)>yard.limit.x+.4 or absf(p.y)>yard.limit.y+.4
  if not stop and Geometry2D.get_closest_point_to_segment(t.pos,a.p,p).distance_to(t.pos)<.36 and t.hp>0:
   damage(t,a.from,a.power,2.7,"arrow")
   stop=true
  if stop:
   a.o.queue_free()
   arrows.remove_at(i)
  else:
   a.p=p
   a.o.position=Vector3(p.x,1.21,p.y)
const Gold=Color("eac384")
func tests():
 for k in 8:
  rng.seed=k+93
  where=k%2
  ranged=bool(k&2)
  rival=bool(k&4)
  hit_count=0
  shot_count=0
  block_count=0
  start()
  mode="fight"
  for i in 3600:
   step(1.0/60,true)
   if mode=="end":break
  print("BOUT ",k," ",elapsed," ",hero.hp," ",foe.hp," ",hero.pos," ",foe.pos," shots ",shot_count," blocks ",block_count," hits ",hit_count)
 get_tree().quit()

const Paper=Color("f1e7d0")
const Muted=Color("b4b1a3")
const Ink=Color("101719f7")
const Copper=Color("91704a")
const Jade=Color("7dc6b3")
const Red=Color("eb7860")
const FontSize=24
var W:float
var H:float
var attack_pad:Vector2
var guard_pad:Vector2
var skill_pad:Vector2

func label(text,p,sz=FontSize,c=Paper,align=0):
 var font=ThemeDB.fallback_font
 var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var base=(p+Vector2(-width*.5*(1-align),sz*.34)).round()
 hud.draw_string_outline(font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color("00000095"))
 hud.draw_string(font,base,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func panel(rect,c=Ink,line=Copper):
 hud.draw_rect(rect,c)
 hud.draw_rect(rect,line,false,1.7)

func button(text,p,width,id,chosen=false):
 var rect=Rect2(p-Vector2(width/2,34),Vector2(width,68))
 panel(rect,Color("69472b") if chosen else Ink,Gold if chosen else Copper)
 label(text,p,25,Gold if chosen else Paper)
 buttons.append([rect,id])

func travel_pos(t):
 return Vector2(W*(.208+.563*t),H*(.426+.075*t+.058*sin(t*TAU)))

func paint_map():
 hud.draw_rect(Rect2(Vector2.ZERO,size),Color("151d20"))
 var land=Rect2(38,95,W-76,H-311)
 panel(land,Color("3b4134"))
 var rr=RandomNumberGenerator.new()
 rr.seed=182
 for i in 50:
  var p=Vector2(rr.randf_range(105,W-105),rr.randf_range(142,H-266))
  hud.draw_circle(p,rr.randf_range(22,51),Color("82854e12"))
 for i in 540:
  var p=Vector2(rr.randf_range(55,W-55),rr.randf_range(125,H-222))
  if (sin(p.x*.014)+sin(p.y*.026))<.32 or absf(p.x-W*.5)<100:continue
  var s=rr.randf_range(6,15)
  hud.draw_colored_polygon([p+Vector2(-s*.6,0),p+Vector2(0,-s*1.65),p+Vector2(s*.6,0)],Color("202e27"))
  hud.draw_line(p-Vector2.UP,p-Vector2.UP*s*-.99,Color("51624b"),2)
 for i in 25:
  var p=Vector2(96+i*(W-220)/25,rr.randf_range(166,212))
  var s=rr.randf_range(22,56)
  hud.draw_colored_polygon([p-Vector2(s*.91,0),p-Vector2(0,s),p+Vector2(s*.9,0)],Color("292c28"))
  hud.draw_colored_polygon([p-Vector2(s*.92,0),p-Vector2(0,s),p+Vector2(-s*.17,-s*.18)],Color("696853"))
 var river=PackedVector2Array()
 for i in 80:
  var t=i/79.0
  river.append(Vector2(W*.49+sin(t*7.9)*36+t*42,97+land.size.y*t-4))
 hud.draw_polyline(river,Color("232e29"),31,true)
 hud.draw_polyline(river,Color("436369"),24,true)
 hud.draw_polyline(river,Color("628083"),2,true)
 var road=PackedVector2Array()
 for i in 65:road.append(travel_pos(i/64.0))
 hud.draw_polyline(road,Color("352e23"),10,true)
 hud.draw_polyline(road,Color("b28a55"),5,true)
 for i in 2:
  var p=travel_pos(i)
  hud.draw_circle(p,41,Ink)
  hud.draw_arc(p,40,0,TAU,48,Gold if where==i else Muted,3)
  if i==0:
   for j in [-1,0,1]:
    hud.draw_rect(Rect2(p+Vector2(j*14-6,-18 if j else -8),Vector2(12,33 if j else 23)),Gold)
   hud.draw_rect(Rect2(p+Vector2(-5,3),Vector2(10,12)),Ink)
  else:
   for j in [-1,1,0]:
    var a=p+Vector2(j*12,7 if j else -6)
    hud.draw_colored_polygon([a+Vector2(-11,11),a+Vector2(0,-18),a+Vector2(11,11)],Jade)
  var rect=Rect2(p-Vector2(155,47),Vector2(310,133))
  buttons.append([rect,"place"+str(i)])
  label(["Каменный двор","Лесная дорога"][i]+("   ✓" if won[i] else ""),p+Vector2(0,66),28,Gold if where==i else Paper)
 var at=travel_pos(lerpf(here,where,travel) if mode=="trip" else here)
 hud.draw_colored_polygon([at+Vector2(-9,-60),at+Vector2(9,-60),at+Vector2(0,-46)],Paper)
 label("Э Й Р Д А Н    /    Д У Э Л Ь",Vector2(55,47),31,Gold,1)
 label("Кряж Ворона     •     Две арены",Vector2(W-55,47),22,Muted,-1)
 if mode=="trip":
  label("В пути…",Vector2(W/2,H-110),32,Gold)
  buttons.clear()
  return
 for j in 2:
  var x=260+j*460
  label("ТВОЙ БОЕЦ" if j==0 else "ПРОТИВНИК",Vector2(x,H-176),20,Jade if j==0 else Red)
  for k in 2:
   button("Воин" if k==0 else "Лучник",Vector2(x+(k*2-1)*106,H-111),198,("me" if j==0 else "enemy")+str(k),(ranged if j==0 else rival)==bool(k))
 button("Войти в бой" if here==where else "Отправиться",Vector2(W-245,H-111),360,"start",true)
 label("Коснись места на карте. Жёлтый треугольник отмечает твоё положение.",Vector2(W/2,H-36),21,Muted)

func paint():
 W=size.x
 H=size.y
 buttons.clear()
 if mode in ["map","trip"]:
  paint_map()
  return
 if not hero:return
 attack_pad=Vector2(W-176,H-176)
 guard_pad=Vector2(W-372,H-107)
 skill_pad=Vector2(W-369,H-270)
 for f in [hero,foe]:
  var p=project(f.position)
  var color=Jade if f==hero else Red
  if f.hp>0:
   hud.draw_set_transform(p,0,Vector2(1,.65))
   hud.draw_arc(Vector2.ZERO,36,0,TAU,40,Color(color,.7),3)
   if f.state=="guard":
    hud.draw_arc(Vector2.ZERO,48,f.dir.angle()-.94,f.dir.angle()+.94,28,Gold if f.clock<.22 else Jade,6)
   hud.draw_set_transform(Vector2.ZERO)
   if f.state=="wind":
    hud.draw_arc(p+Vector2(0,5),43,-PI,-PI+PI*f.charge,25,Gold,5)
  if f==hero and f.hp>0 and (f.state=="wind" or manual):
   var end=f.pos+f.dir*(12 if f.bow else 2.05)
   var ray=Vector3(f.dir.x,0,f.dir.y)
   var origin=f.position+Vector3.UP*(1.18 if f.bow else .03)
   hud.draw_dashed_line(project(origin+ray*.5),project(origin+ray*(12 if f.bow else 2.05)),Color("efd2a5ce"),3,13)
   if not f.bow:hud.draw_circle(project(Vector3(end.x,.02,end.y)),6,Gold)
  var x=56 if f==hero else W-516
  panel(Rect2(x-14,15,488,98),Color("0d1416db"),Color("736247"))
  label(("Ты   ·   " if f==hero else "Враг   ·   ")+("Лучник" if f.bow else "Воин"),Vector2(x,40),24,color,1)
  label(str(int(f.hp))+" / 100",Vector2(x+460,40),21,Paper,-1)
  for j in 2:
   var y=65+j*22
   hud.draw_rect(Rect2(x,y,460,12),Color("35332a"))
   hud.draw_rect(Rect2(x,y,4.6*(f.hp if j==0 else f.stamina),12),Color("be4e39") if j==0 else Jade)
 for n in tips:
  label(n.text,project(Vector3(n.p.x,2.1,n.p.y))-Vector2(0,75*(.68-n.t)),26,n.c)
 if mode=="fight":
  button("Пауза",Vector2(W/2,57),174,"pause")
  var origin=left_origin if "move" in controls.values() else Vector2(188,H-167)
  hud.draw_circle(origin,100,Color("161d22a1"))
  hud.draw_arc(origin,99,0,TAU,60,Color("b1ab9399"),3)
  hud.draw_circle(origin+motion*70,37,Color("ded1b888"))
  pad(attack_pad,83,"Натянуть" if ranged else "Удар",Gold,hero.state=="wind")
  pad(guard_pad,63,"Блок",Jade,hero.state=="guard")
  pad(skill_pad,67,("%.1f" % hero.ability) if hero.ability>0 else ("Отскок" if ranged else "Таран"),Muted if hero.ability>0 else Paper,false)
  if hero.hurt>0:hud.draw_rect(Rect2(Vector2.ZERO,size),Color(1,.2,.1,hero.hurt*.34))
  return
 if mode=="end" and result_time<1.12:return
 var center=size/2
 hud.draw_rect(Rect2(Vector2.ZERO,size),Color("03070883"))
 if mode=="pause":
  panel(Rect2(center-Vector2(530,208),Vector2(1060,416)))
  label(("Лесная дорога" if where else "Каменный двор")+"    /    "+("Лучник" if ranged else "Воин"),center-Vector2(0,152),33,Gold)
  label("Слева двигайся. Справа удерживай атаку, веди пальцем и отпусти.",center-Vector2(0,84),25)
  label("Без свайпа боец смотрит на врага. Зелёная полоса — выносливость.",center-Vector2(0,39),23,Muted)
  label("Натяни лук до конца. Отскок создаёт дистанцию." if ranged else "Замах усиливает выпад. Таран отталкивает и оглушает врага.",center+Vector2(0,12),25,Jade)
  label("Блок спасает от меча. От стрел уходи в сторону." if ranged else "Щит ловит стрелы. Подними его перед самым ударом для парирования.",center+Vector2(0,60),23)
  button("На карту",center+Vector2(-210,143),340,"map")
  button("Продолжить" if elapsed>0 else "Начать",center+Vector2(210,143),340,"resume",true)
 else:
  panel(Rect2(center-Vector2(390,148),Vector2(780,296)))
  label("Победа" if hero.hp>0 else "Ничья" if foe.hp<=0 else "Поражение",center-Vector2(0,82),41,Gold)
  label("Время дуэли   %.1f с" % elapsed,center-Vector2(0,14),25,Muted)
  button("На карту",center+Vector2(-180,77),320,"map")
  button("Реванш",center+Vector2(180,77),320,"restart",true)

func project(p):
 return yard.camera.unproject_position(p)*size/Vector2(screen.size)

func pad(p,r,text,color,on):
 hud.draw_circle(p,r,Color("604327da") if on else Color("0d1418ce"))
 hud.draw_arc(p,r,0,TAU,48,color,3)
 label(text,p,23,color)

func click(id):
 match id:
  "place0","place1":where=int(id.right(1))
  "me0","me1":ranged=id=="me1"
  "enemy0","enemy1":rival=id=="enemy1"
  "pause":pause_duel()
  "resume":mode="fight"
  "map":to_map()
  "restart":start()
  "start":
   if where!=here:
    mode="trip"
    travel=0
   else:start()
 buttons.clear()
 hud.queue_redraw()

func stick(p):
 return Vector2(p.x,p.y/.65).normalized()

func touch(i,p,pressed,cancel=false):
 if not pressed:
  if i not in controls:return
  var cmd=controls[i]
  controls.erase(i)
  if cmd=="move":motion=Vector2.ZERO
  if cmd=="guard":
   hero.block=false
   block_dir=Vector2.ZERO
  if cmd=="attack" and hero.state=="wind":
   if cancel:hero.enter("free")
   else:hero.release()
  return
 for pair in buttons:
  if pair[0].has_point(p):
   click(pair[1])
   return
 if mode!="fight":return
 if p.x<W*.47 and "move" not in controls.values():
  controls[i]="move"
  left_origin=p
 elif p.distance_to(skill_pad)<80:hero.skill()
 elif p.distance_to(guard_pad)<81 and "guard" not in controls.values():
  controls[i]="guard"
  if hero.state=="wind":hero.enter("free")
  hero.block=true
 elif p.distance_to(attack_pad)<115 and "attack" not in controls.values():
  controls[i]="attack"
  manual=false
  hero.begin()

func drag(i,p):
 if i not in controls:return
 match controls[i]:
  "move":motion=((p-left_origin)/76).limit_length()
  "attack":
   if p.distance_to(attack_pad)>24:
    axis=stick(p-attack_pad)
    manual=true
  "guard":
   if p.distance_to(guard_pad)>22:block_dir=stick(p-guard_pad)

func _input(e):
 if e is InputEventScreenTouch:touch(e.index,e.position,e.pressed,e.canceled)
 if e is InputEventScreenDrag:drag(e.index,e.position)
 if e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:touch(-3,e.position,e.pressed)
 if e is InputEventMouseMotion and e.device!=-1:drag(-3,e.position)
