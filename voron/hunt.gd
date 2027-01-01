extends Control
# A solo bounty in the existing Lipki world. All distances in map units (1 m = .01).
const HOME=Vector2(443.,456.)
const CAMP=Vector2(445.84,456.23)
const SAVE="user://tavern.cfg"
const GOLD=Color("f7ce87")
const RED=Color("ee7350")
const TEXT=Color("f4ebd8")
enum {FREE,OUT,DOWN,RETURN,LOST}
var state=FREE
var l
var v
var w
var bar
var modal=Control.new()
var paper
var accept
var cancel
var offer
var route
var strike
var guard
var leave
var enemies=[]
var selected=0
var hp=100
var cool=0.
var shield=0.
var impact=0.
var wound=0.
var pace=0.
var canopies=[]
var woods_view=preload("res://wood/visibility.gd").new()
var lead=Vector2.ZERO
var beat=0.
var alive=true
var balance=500
var paid=0
var sounds=[]
var torch=OmniLight3D.new()
var fire=MeshInstance3D.new()
var last_save=0.
var road=[]
var warned=false
var riding=false
var decision=-1
func active():return state!=FREE
func btn(parent,txt,fn,at,sz):
 var b=w.options.button(Button.new(),txt,fn)
 parent.add_child(b)
 b.position=at
 b.size=sz
 b.add_theme_font_size_override("font_size",22)
 return b
func setup(link,row):
 l=link
 v=l.valley
 w=l.world
 bar=row
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 offer=btn(self,"Заказ старосты",show_offer,Vector2(24,22),Vector2(235,62))
 route=btn(self,"В путь",navigate,Vector2.ZERO,Vector2(238,66))
 strike=btn(self,"Удар",attack,Vector2.ZERO,Vector2(173,70))
 guard=btn(self,"Парировать",parry,Vector2.ZERO,Vector2(184,70))
 leave=btn(self,"Отступить",give_up,Vector2.ZERO,Vector2(161,60))
 for b in [route,strike,guard,leave]:b.hide()
 add_child(modal)
 modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var veil=ColorRect.new()
 modal.add_child(veil)
 veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 veil.color=Color("090e10ad")
 paper=Panel.new()
 modal.add_child(paper)
 paper.size=Vector2(690,394)
 paper.add_theme_stylebox_override("panel",w.options.box("1b2323fc","997849"))
 paper.draw.connect(letter)
 accept=btn(paper,"Взять заказ",confirm,Vector2(352,303),Vector2(296,64))
 cancel=btn(paper,"Позже",close,Vector2(42,303),Vector2(277,64))
 modal.hide()
 forest()
 audio_setup()
 restore()
func trail(x):
 return 23.+smoothstep(8.,45.,x)*(6.*sin(x*.057)+3.*sin(x*.139))
func ground_shade(img,pos,r):
 var at=Vector2i(((Vector2(pos.x,pos.z)-Vector2(443.,456.))*400.+Vector2(64,208)).round())
 for j in range(-r+1,r):
  for i in range(-r+1,r):
   var d=(i*i+j*j)/float(r*r)
   if d>=1.:continue
   var pt=at+Vector2i(i,j)
   img.set_pixelv(pt,Color(maxf(img.get_pixelv(pt).r,(1.-d)*(1.-d)),0,0))
var understory=preload("res://wood/foliage/Understory.gd").new()
func forest():
 var shade=Image.create(1536,512,false,Image.FORMAT_L8)
 var rng=RandomNumberGenerator.new()
 rng.seed=12356
 for i in range(10,272,2):road.append(v.spot(Vector2(i,trail(i))))
 var woods=[]
 for species in ["pine","spruce","birch","oak","boulder","crag","stump"]:
  var source=load("res://wood/Eirdan_"+species+".glb").instantiate()
  var mesh=source.find_children("*","MeshInstance3D",true,false)[0].mesh
  if woods.size()<4:
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://wood/canopy.gdshader")
   mat.set_shader_parameter("bark",mesh.surface_get_material(0).albedo_texture)
   mat.set_shader_parameter("deciduous",woods.size()>=2)
   mesh.surface_set_material(0,mat)
   canopies.append(mat)
  woods.append(mesh)
  source.free()
 var field=preload("res://understory.glb").instantiate()
 var plants={}
 for child in field.get_children():
  plants[str(child.name)]=child.mesh
  if str(child.name) in ["Fern","Brush","Tuft"]:
   for i in child.mesh.get_surface_count():
    var material=child.mesh.surface_get_material(i).duplicate()
    material.albedo_color*=Color(.75,.67,.66) if str(child.name)!="Brush" else Color(.74,.76,.69)
    material.roughness=1.
    material.metallic=0.
    material.emission_enabled=false
    child.mesh.surface_set_material(i,material)
 field.free()
 var all_beds={"Fern":[],"Brush":[],"Flowers":[],"Tuft":[],"Snag":[]}
 var all_trees=[[],[],[],[],[],[],[]]
 for sector in range(1,17):
  var groups={}
  for j in (38 if sector<7 else 122):
   var x=sector*20.+rng.randf_range(-10,10)
   var z=rng.randf_range(-23,48)
   if w.shore.depth(v.spot(Vector2(x,z)))>-.48 or x<35 or absf(z-trail(x))<3.7 or Vector2(x-284,z-23).length()<11:continue
   var pt=v.spot(Vector2(x,z))
   var k=rng.randi_range(0,6) if j%5!=0 else rng.randi_range(7,10)
   var r=rng.randf_range(.012,.029) if k<7 else rng.randf_range(.004,.012)
   if k<7 and absf(z-trail(x))<6:r*=.58
   if k<7:
    for nav in [l.grid,l.mounted_grid]:nav.set_point_solid(l.cell(pt))
   if not groups.has(k):groups[k]=[]
   groups[k].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*r),v.ground(pt)))
  var stands={}
  for k in groups:
   for t in groups[k]:
    var local=(t.origin-Vector3(443,0,456))*100.
    var edge=absf(local.z-trail(local.x))
    var species=[0,1,0,1,2,2,3,4,5,4,6][k]
    var h=t.basis.get_scale().x*([4.3,3.8,3.5,2.85,1.42,1.7,.86][species])
    if sector>=7 and k<7 and edge>8.5:
     if k%3!=2:species=k%2
     h*=1.33 if species<2 else 1.07
    if k<7 and edge<8.5:
     species=0 if k%2 else 2
     h=minf(h,edge*.009)
    if not stands.has(species):stands[species]=[]
    var bounds=woods[species].get_aabb()
    t.origin.y-=h*(bounds.position.y+(.028 if k<7 else .13))
    t.basis=t.basis.orthonormalized().scaled(Vector3.ONE*h)
    stands[species].append(t)
  var scatter=RandomNumberGenerator.new()
  scatter.seed=716*sector
  if sector>=2 and sector<=13:
   for j in 4:
    var x=sector*20.+scatter.randf_range(-9.,9.)
    var z=trail(x)+(1. if j%2 else -1.)*scatter.randf_range(2.65,4.6)
    var k=4+j%2
    if not stands.has(k):stands[k]=[]
    for stone in 3:
     var point=v.spot(Vector2(x+scatter.randf_range(-.49,.49),z+scatter.randf_range(-.25,.25)))
     var size=scatter.randf_range(.003,.007)/(stone+1.)
     stands[k].append(Transform3D(Basis(Vector3.UP,scatter.randf()*TAU).scaled(Vector3.ONE*size),v.ground(point)-Vector3.UP*size*.16))
  if sector>=2 and sector<=14:
   var beds={"Fern":[],"Brush":[],"Flowers":[],"Tuft":[],"Snag":[]}
   for j in 35:
    var x=sector*20.+scatter.randf_range(-10,10)
    var side=1. if j%2 else -1.
    var kind=["Tuft","Flowers","Tuft","Fern","Brush","Fern","Tuft"][j%7]
    if j==0 and sector%2:kind="Snag"
    var d=scatter.randf_range(2.42,5.7) if kind in ["Flowers","Tuft"] else scatter.randf_range(3.65,10.)
    if kind=="Snag":d=8.6
    var z=trail(x)+side*d
    if Vector2(x-284,z-23).length()<11.:continue
    for m in (1 if kind=="Snag" else 3):
     var point=v.spot(Vector2(x+scatter.randf_range(-.74,.74),z+side*scatter.randf_range(0,.68)))
     var high={"Fern":.0044,"Brush":.011,"Flowers":.0041,"Tuft":.0058,"Snag":.067}[kind]*scatter.randf_range(.62,1.31)
     if kind in ["Brush","Tuft"] and x>34. and x<273.:continue
     beds[kind].append(Transform3D(Basis(Vector3.UP,scatter.randf()*TAU).scaled(Vector3.ONE*high),v.ground(point)-Vector3.UP*high*.09))
   for kind in beds:all_beds[kind].append_array(beds[kind])
  for species in stands:
   for t in stands[species]:ground_shade(shade,t.origin,7 if species<4 else 3)
   all_trees[species].append_array(stands[species])
 # Keep the dressing RNG independent of collision and quest spawns.
 var debris=RandomNumberGenerator.new()
 debris.seed=417
 var logs=preload("res://gear/dead_log.glb").instantiate()
 plants["Log"]=logs.find_children("*","MeshInstance3D",true,false)[0].mesh
 var bark=StandardMaterial3D.new()
 bark.albedo_texture=preload("res://understory_Eir_Bark_DeadTree.png")
 bark.uv1_triplanar=true
 bark.albedo_color=Color("957e65")
 bark.roughness=1.
 plants["Log"].surface_set_material(0,bark)
 logs.free()
 all_beds["Log"]=[]
 for j in range(38,269,9):
  var x=j+debris.randf_range(-2.,2.)
  var side=1 if j%2 else -1
  var z=trail(x)+side*debris.randf_range(3.35,6.1)
  var angle=debris.randf_range(-.68,.68)
  var dir=Vector2(cos(angle),-sin(angle))
  var pt=v.spot(Vector2(x,z))
  var h1=v.ground(pt+dir*.01).y
  var h2=v.ground(pt-dir*.01).y
  var frame=Basis(Vector3.UP,angle)*Basis(Vector3.BACK,atan2(h1-h2,.02))
  all_beds["Log"].append(Transform3D(frame.scaled(Vector3.ONE*debris.randf_range(.005,.010)),v.ground(pt)-Vector3.UP*.0006))
  for pebble in 11:
   var p=v.spot(Vector2(x+debris.randf_range(-1.6,1.6),trail(x)+side*debris.randf_range(1.45,3.8)))
   var sz=debris.randf_range(.00058,.0022)
   all_trees[4].append(Transform3D(Basis(Vector3.UP,debris.randf()*TAU).scaled(Vector3(sz,sz*.65,sz)),v.ground(p)))
 preload("res://wood/grove.gd").new().grow(self,plants,all_beds,all_trees,shade)
 w.shore.dress(self,all_trees,all_beds,woods)
 # Reuse the scanned forest kit for nearby field debris, too.
 for idx in [7,8,9]:
  w.flora.levels[0][idx]=plants["Moss" if idx==8 else "Stone"]
 w.flora.types[10]=plants["Leaf"]
 for idx in [4,5]:seasonal_surface(woods[idx],true)
 for kind in ["Flowers","Tuft","Brush"]:seasonal_surface(plants[kind],false)
 for surface in plants["Brush"].get_surface_count():
  plants["Brush"].surface_get_material(surface).set_shader_parameter("briar",true)
 woods_view.setup(v,woods,all_trees,all_beds,plants)
 v.add_child(understory)
 understory.setup(self)
 canopies.append_array(woods_view.far_mats)
 w.flora.root_field=shade
 w.mat.set_shader_parameter("roots",forest_light_field(shade,all_beds))
 for a in [["barrel",4,-4],["crate_a",3,-4],["sacks_stack",5,-3],["stump",-2,-3],["dead_log",-1,-5],["table",4,-5],["brazier",0,-2],["crate_a",-5,4],["barrel",-6,4]]:
  var obj=v.prop(a[0],Vector2(284+a[1],23+a[2]),Vector3.ONE)
  obj.rotation.y=rng.randf()*2.
  if a[0]=="brazier":obj.position+=obj.basis*Vector3(.723,0,0)
 v.add_child(torch)
 torch.position=v.ground(CAMP+Vector2(0,-.02))+Vector3.UP*.012
 torch.light_color=Color("ff782e")
 torch.omni_range=.075
 fire.hide()
 var shape=QuadMesh.new()
 shape.size=Vector2(.016,.017)
 var flame=ShaderMaterial.new()
 flame.shader=preload("res://wild/flame.gdshader")
 flame.set_shader_parameter("grain",w.mat.get_shader_parameter("grain"))
 shape.material=flame
 fire.mesh=shape
 fire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 fire.position.y=.002
 torch.add_child(fire)
 for i in 3:
  var actor=preload("res://person.gd").new()
  v.add_child(actor)
  actor.human([6,4,8][i])
  actor.scale=Vector3.ONE*(.0107 if i==0 else .01)
  actor.hide()
  for m in actor.rig.find_children("*","MeshInstance3D",true,false):
   if str(m.name).begins_with("Ranger") or str(m.name).begins_with("Peasant"):
    var mat=m.mesh.surface_get_material(0).duplicate()
    mat.albedo_color=Color("e15139") if i==0 else Color("968981")
    m.material_override=mat
  enemies.append({"a":actor,"p":CAMP,"hp":0,"delay":0.,"wind":0.,"stun":0.})
func audio_setup():
 var rng=RandomNumberGenerator.new()
 for i in 4:
  var player=AudioStreamPlayer.new()
  var wav=AudioStreamWAV.new()
  wav.format=AudioStreamWAV.FORMAT_16_BITS
  wav.mix_rate=22050
  var bytes=PackedByteArray()
  var n=[2205,4950,7200,9000][i]
  bytes.resize(n*2)
  for j in n:
   var t=j/float(n)
   var f=[.028,.051,.365,.19][i]
   var tone=sin(j*f*(1.-(.4 if i<2 else 0.)*t))+.5*sin(j*f*1.54)
   bytes.encode_s16(j*2,int((tone+rng.randf_range(-1.,1.)*(.44 if i<2 else .09))*5400*pow(1.-t,3)))
  wav.data=bytes
  player.stream=wav
  add_child(player)
  sounds.append(player)
func save():
 var cfg=ConfigFile.new()
 cfg.load(SAVE)
 cfg.set_value("table","coins",balance)
 cfg.set_value("hunt","state",state)
 cfg.set_value("hunt","data",[l.pos[0],l.rider[0],l.stable[0],hp,alive,enemies.map(func(e):return [e.p,e.hp])])
 cfg.save(SAVE)
 last_save=0.
func restore():
 var cfg=ConfigFile.new()
 cfg.load(SAVE)
 balance=int(cfg.get_value("table","coins",500))
 var data=cfg.get_value("hunt","data",[])
 state=int(cfg.get_value("hunt","state",FREE))
 if data.size()!=6 or state in [FREE,LOST]:
  state=FREE
  return
 l.pos[0]=data[0]
 l.shown[0]=data[0]
 l.goal[0]=data[0]
 l.rider[0]=data[1]
 l.stable[0]=data[2]
 hp=data[3]
 alive=data[4]
 for i in 3:
  var e=enemies[i]
  e.p=data[5][i][0]
  e.hp=data[5][i][1]
  if e.hp<=0:e.a.play("Lying")
 w.focus=l.pos[0]
 w.target=w.focus
 v.people[0].mode=2
func _notification(what):
 if what==NOTIFICATION_APPLICATION_PAUSED and active():save()
func write(canvas,msg,pt,sz=22,col=TEXT,width=-1):
 canvas.draw_string(ThemeDB.fallback_font,pt,msg,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width,sz,col)
func letter():
 var title="Ворон из Чёрного бора"
 var lines=["У восточной дороги пропали два возчика.","Привези Ворона в Липки. Живого я сам допрошу.","За пленника дам 180 монет. За тело — 100.","","Староста Липок   •   У тебя %d монет"%balance]
 if state==LOST:
  title="Тебя нашли у дороги"
  lines=["Возчики довезли тебя до Липок.","Ворон всё ещё в лесу. Заказ остаётся в силе."]
 elif active():
  title="Вернуться в Липки?"
  lines=["Заказ придётся начать заново.","Платы за этот выезд не будет."]
 elif paid>0:
  title="Заказ выполнен"
  lines=["Ворона увели под стражей." if alive else "Староста узнал тело Ворона.","Твоя награда — %d монет."%paid,"В кошеле теперь %d."%balance]
 write(paper,title,Vector2(42,59),34,GOLD)
 paper.draw_line(Vector2(42,82),Vector2(648,82),Color("856b46"),1.)
 for i in lines.size():write(paper,lines[i],Vector2(42,124+i*35),22)
func dialog(ok,no):
 w.cancel_touch()
 w.options.launch.hide()
 paper.position=size*.5-paper.size*.5
 accept.text=ok
 cancel.text=no
 cancel.visible=no!=""
 modal.show()
 paper.queue_redraw()
func close():
 modal.hide()
 w.options.launch.show()
 paid=0
func show_offer():
 if l.mine!=0 or l.role!=0 or v.people[0].loaded or l.picking:
  l.say("Заказ доступен Мирону в одиночной игре со свободными руками")
  return
 if l.pos[0].distance_to(HOME)>.32:
  l.say("За заказом вернись в Липки")
  return
 var cfg=ConfigFile.new()
 cfg.load(SAVE)
 balance=int(cfg.get_value("table","coins",500))
 dialog("Взять заказ","Позже")
func give_up():dialog("Отступить","Продолжить")
func confirm():
 var done=paid>0
 close()
 if done:return
 if active():
  reset()
  return
 start()
func stop():
 l.paths[0]=[]
 l.goal[0]=l.pos[0]
 l.pending[0]=-1
 l.work[0]=0.
func reset():
 stop()
 decision=-1
 warned=false
 calling=false
 riding=false
 v.people[0].player.speed_scale=1.
 for b in [route,strike,guard,leave]:b.hide()
 state=FREE
 l.rider[0]=false
 l.pos[0]=HOME
 l.shown[0]=HOME
 l.goal[0]=HOME
 l.stable[0]=HOME+Vector2(-.034,.057)
 v.people[0].cancel()
 v.people[0].mode=0
 for e in enemies:e.a.hide()
 w.yaw=0.
 w.width=.28
 lead=Vector2.ZERO
 save()
func start():
 reset()
 hp=100
 cool=0.
 shield=0.
 impact=0.
 wound=0.
 selected=0
 for i in 3:
  var e=enemies[i]
  e.p=CAMP+[Vector2(.035,.005),Vector2(-.049,-.018),Vector2(.004,.053)][i]
  e.hp=[112,50,54][i]
  e.wind=0.
  e.stun=0.
  e.delay=.6+i*.42
  e.a.cancel()
 state=OUT
 v.people[0].mode=2
 w.width=.186
 l.say("Твой гнедой ждёт у площади")
 save()
func mount():
 if cool>0. or impact>0.:return
 if l.rider[0]:
  l.perform(0,0)
  var p=l.pos[0]+Vector2(.013,0).rotated(-v.people[0].rotation.y)
  if l.grid.is_in_boundsv(l.cell(p)) and not l.grid.is_point_solid(l.cell(p)):l.pos[0]=p
  w.width=.17
 else:
  l.perform(0,0)
func travel(dt,left):
 if impact>0 or shield>.14:return 0.
 if not l.rider[0]:return minf(left,.043*dt)
 pace=move_toward(pace,0. if l.paths[0].is_empty() else .106,dt*.061)
 return minf(.12,dt)*maxf(.022,pace)
func navigate():
 if state==DOWN:
  take(true)
  return
 var back=state==RETURN
 if back and l.pos[0].distance_to(HOME)<.12 and (l.rider[0] or l.stable[0].distance_to(HOME)<.12):
  paid=180 if alive else 100
  balance+=paid
  reset()
  sounds[3].play()
  dialog("Забрать награду","")
  return
 if not l.rider[0]:
  mount()
  return
 if l.paths[0].size()>0:
  stop()
  return
 var arr=road.duplicate()
 if back:arr.reverse()
 var pts=[]
 for p in arr:
  if (p.x-l.pos[0].x)*(-1 if back else 1)>.006:pts.append(p)
 if back:pts.append(HOME+Vector2(0,.044))
 elif pts.is_empty():pts.append(road.back())
 var path=l.path_between(l.pos[0],pts.pop_front(),l.mounted_grid)
 if path.is_empty():l.say("Выйди на дорогу");return
 l.paths[0]=path+pts
 l.goal[0]=l.paths[0].back()
 if w.follow.active:w.follow.hold=0.
 else:w.yaw=PI*.5 if back else -PI*.5
 w.width=.161
func pick(pt):
 if impact>0:return
 for i in 3:
  var e=enemies[i]
  if w.follow.active and e.p.distance_to(l.pos[0])>.26:continue
  if e.hp>0 and pt.distance_to(l.screen_at(v.ground(e.p)+Vector3.UP*.009))<54.:
   selected=i
   if not l.rider[0]:
    if l.pos[0].distance_to(e.p)<.025:attack()
    else:l.route(0,e.p.move_toward(l.pos[0],.014))
   return
 var cam=w.camera
 var q=pt/size*Vector2(w.vp.size)
 var origin=cam.project_ray_origin(q)
 var dir=cam.project_ray_normal(q)
 var p=l.terrain_hit(origin,dir)
 if p!=null:l.route(0,p)
func take(live):
 decision=1 if live else 0
 if l.pos[0].distance_to(enemies[0].p)>.027:
  l.route(0,enemies[0].p)
  l.say("Подойди к Ворону")
  return
 if l.stable[0].distance_to(l.pos[0])>.045:
  l.say("Подзываешь коня…")
  calling=true
  return
 decision=-1
 calling=false
 alive=live
 state=RETURN
 l.say("Ворон связан и посажен в седло" if alive else "Тело закреплено за седлом")
 enemies[0].a.play("Ride" if alive else "Lying")
 save()
var calling=false
func closest():
 var best=INF
 var idx=-1
 for i in 3:
  var e=enemies[i]
  if e.hp<=0:continue
  var dist=l.pos[0].distance_to(e.p)
  if dist<best:
   best=dist
   idx=i
 return idx
func face(a,vec):
 a.rotation.y=atan2(-vec.x,-vec.y)
func attack():
 if state==DOWN:
  take(false)
  return
 if cool>0. or l.rider[0] or state!=OUT:return
 var nearest=closest()
 if nearest<0:return
 if enemies[selected].hp<=0 or enemies[selected].p.distance_to(l.pos[0])>.026:selected=nearest
 var d=enemies[selected].p-l.pos[0]
 if d.length()>.026:
  l.route(0,enemies[selected].p.move_toward(l.pos[0],.014))
  return
 stop()
 face(v.people[0],d)
 if w.follow.active and w.follow.look_id==-99:
  w.yaw=v.people[0].rotation.y
  w.follow.pitch=0.
  w.follow.hold=0.
 v.people[0].act("Slash")
 v.people[0].player.speed_scale=1.15
 impact=.22
 cool=.68
func parry():
 if cool>.14 or l.rider[0] or state!=OUT:return
 stop()
 shield=.56
 cool=.83
 v.people[0].act("Parry")
func hit():
 var e=enemies[selected]
 if e.hp<=0 or e.p.distance_to(l.pos[0])>.031:return
 sounds[1].play()
 e.hp=maxi(0,e.hp-(45 if e.stun>0 else 28))
 if e.hp==0:
  e.wind=0.
  e.a.fall(1)
  if selected==0:l.say("Ворон оглушён")
  if closest()<0:
   state=DOWN
   l.say("Судьба Ворона в твоих руках")
   save()
 else:
  e.p+=l.pos[0].direction_to(e.p)*.002
func battle(dt):
 var p=l.pos[0]
 for i in 3:
  var e=enemies[i]
  var a=e.a
  a.visible=p.distance_to(e.p)<.42
  a.position=v.ground(e.p)
  if e.hp<=0:continue
  var d=p-e.p
  var dist=d.length()
  if dist>.124 and e.p.distance_to(CAMP)<.095 and e.wind<=0:
   if dist<.42:a.animate(dt,false,false,true)
   continue
  if dist>.205:
   e.p=e.p.move_toward(CAMP,.022*dt)
   face(a,CAMP-e.p)
   a.animate(dt,true,false,true)
   continue
  face(a,d)
  e.delay-=dt
  e.stun-=dt
  if e.stun>0:
   a.play("Crouch")
   continue
  if e.wind>0:
   e.wind-=dt
   if e.wind<=0:
    a.act("Axe" if i==0 else "Slash")
    e.delay=1.6+i*.16
    if dist<.024:
     if shield>0:
      sounds[2].play()
      e.stun=1.45
      selected=i
     else:
      hp=maxi(0,hp-(19 if i==0 else 11))
      wound=.32
      sounds[1].play()
      if hp<=0:
       state=LOST
       stop()
       v.people[0].fall(1)
       dialog("В Липки","")
       return
   continue
  if dist>.016:
   var delta=d.normalized()*.027
   for other in enemies:
    if other==e or other.hp==0:continue
    var away=e.p-other.p
    if away.length()<.012:delta+=away.normalized()*.025
   var pt=e.p+delta*dt
   if l.grid.is_in_boundsv(l.cell(pt)) and not l.grid.is_point_solid(l.cell(pt)):e.p=pt
   a.animate(dt,true,false,true)
  elif e.delay<=0:
   e.wind=.74
   a.act("Guard")
   a.equip("hand_axe" if i==0 else "sword_1h")
  else:a.animate(dt,false,false,true)
func seasonal_surface(mesh,rock):
 for surface in mesh.get_surface_count():
  var src=mesh.surface_get_material(surface)
  if not src is StandardMaterial3D:continue
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://wood/needles.gdshader")
  if src.albedo_texture:mat.set_shader_parameter("bark",src.albedo_texture)
  mat.set_shader_parameter("dye",src.albedo_color)
  mat.set_shader_parameter("stone",rock)
  mat.set_shader_parameter("leafy",not rock)
  mat.set_shader_parameter("plant",not rock)
  mesh.surface_set_material(surface,mat)
  canopies.append(mat)

func update_canopies():
 for mat in canopies:
  mat.set_shader_parameter("focus",w.focus)
  var is_tree=mat.shader==preload("res://wood/canopy.gdshader") or (mat.shader==preload("res://wood/scan.gdshader") and not mat.get_shader_parameter("fern"))
  mat.set_shader_parameter("reach",minf(w.reach,w.options.factor("trees_end")) if is_tree else w.reach)
  mat.set_shader_parameter("rider",v.people[l.mine].position+Vector3.UP*.009)
  mat.set_shader_parameter("coat",w.weather.cover if w.weather.accumulation else 0.)
  mat.set_shader_parameter("wind",w.air.gust)
  mat.set_shader_parameter("autumn",w.weather.autumn)
func step(dt):
 update_canopies()
 visible=not w.options.opened and not l.panel.visible and not l.lab.visible and not l.actions.visible and not l.tavern
 offer.visible=not active() and l.role==0
 bar.visible=not active()
 l.lab_toggle.visible=l.lab_toggle.visible and not active()
 torch.visible=l.pos[0].distance_to(CAMP)<.32
 fire.visible=not w.options.values.safe
 torch.light_energy=.192+.026*sin(l.clock*17.)+.016*sin(l.clock*9.)
 if not active():
  for b in [route,strike,guard,leave]:b.visible=false
 queue_redraw()
 if not active() or not visible:return
 dt=minf(dt,.1)
 last_save+=dt
 if last_save>4.:save()
 l.table_btn.hide()
 l.upstairs.hide()
 for label in l.head:label.hide()
 cool=maxf(0.,cool-dt)
 shield=maxf(0.,shield-dt)
 wound=maxf(0.,wound-dt)
 if impact>0:
  impact-=dt
  if impact<=0:hit()
 var p=l.pos[0]
 var near=p.distance_to(CAMP)<.225 or enemies.any(func(e):return e.hp>0 and p.distance_to(e.p)<.15)
 var mounted=l.rider[0]
 if mounted!=riding:
  riding=mounted
  pace=.022
  if mounted:w.width=.178
 var horse=v.horses[0]
 var hero=v.people[0]
 if mounted:horse.rotation.y=hero.rotation.y
 if not mounted and state==OUT and near and hero.motion in ["Sprint","Idle","Walk"]:hero.equip("sword_1h")
 if not mounted and state==OUT and near and not l.paths[0].is_empty() and impact>0:stop()
 if mounted and horse.speed>.35:
  var ahead=Vector2(-sin(hero.rotation.y),-cos(hero.rotation.y))
  lead=lead.lerp(ahead*minf(.026,.0026*horse.speed),1.-exp(-dt*4.))
  beat-=dt
  if beat<=0.:
   sounds[0].pitch_scale=randf_range(.85,1.15)
   sounds[0].play()
   beat=.013/maxf(.032,pace)
 else:lead=lead.lerp(Vector2.ZERO,1.-exp(-dt*7.))
 if state==OUT:
  if near and not warned:
   warned=true
   l.say("Впереди костёр. Спешься перед схваткой.")
  battle(dt)
 if state==DOWN and decision>=0 and not calling and p.distance_to(enemies[0].p)<.026:take(decision==1)
 if state==DOWN and calling:
  l.stable[0]=l.stable[0].move_toward(p,.102*dt)
  face(horse,p-l.stable[0])
  horse.animate(dt,true,false,true)
  if l.stable[0].distance_to(p)<.022:
   calling=false
   if decision>=0:take(decision==1)
 if state==RETURN:
  var prisoner=enemies[0].a
  prisoner.show()
  prisoner.equip("")
  prisoner.rotation.y=horse.rotation.y+(0. if alive else PI*.5)
  prisoner.position=horse.position+horse.basis.orthonormalized()*Vector3(0,.0078 if alive else .015,.59*.01)
  prisoner.position.y+=horse.body.position.y*.01
 var fighting=state==OUT and near and not mounted
 leave.show()
 leave.position=Vector2(size.x-288,21)
 l.action.visible=state!=DOWN and not modal.visible
 l.action.text="Спешиться" if mounted else "В седло"
 l.action.position=Vector2(size.x-223,size.y-92)
 route.disabled=false
 route.visible=(mounted and not fighting and state!=LOST and not (near and state==OUT and l.paths[0].is_empty())) or state==DOWN or (state==RETURN and p.distance_to(HOME)<.12)
 route.position=Vector2(size.x-478,size.y-95)
 route.text="В Липки" if state==RETURN else "К лесу"
 if mounted and l.paths[0].size()>0:route.text="Остановиться"
 if state==DOWN:
  route.show()
  route.text="Ждём коня…" if calling else "Связать"
  route.disabled=calling
 if state==RETURN and p.distance_to(HOME)<.12:route.show();route.text="Сдать заказ"
 strike.visible=fighting or state==DOWN
 strike.position=Vector2(size.x-689,size.y-96)
 strike.text="Добить" if state==DOWN else "Удар"
 guard.visible=fighting
 guard.position=Vector2(size.x-488,size.y-96)
 strike.disabled=(cool>0 and fighting) or calling
 guard.disabled=cool>.14
func _draw():
 if not active() or modal.visible:return
 if wound>0:draw_rect(Rect2(Vector2.ZERO,size),Color(.74,.08,.04,wound*.36))
 var dest=CAMP
 var caption="Чёрный бор"
 if state==DOWN:dest=enemies[0].p;caption="Ворон"
 if state==RETURN:dest=HOME;caption="Липки"
 var dist=roundi(dest.distance_to(l.pos[0])*100)
 draw_rect(Rect2(24,22,307,76),Color("11191bed"))
 write(self,caption+"   •   %d м"%dist,Vector2(41,54),22,GOLD)
 draw_rect(Rect2(41,70,270,9),Color("483638"))
 draw_rect(Rect2(41,70,2.7*hp,9),Color("cc5944") if shield<=0 else GOLD)
 var delta=l.screen_at(v.ground(dest))-size*.5
 if w.follow.active and w.camera.is_position_behind(v.ground(dest)):
  delta=(dest-l.pos[0]).rotated(w.view_yaw).normalized()*size.x
 if absf(delta.x)>size.x*.44 or absf(delta.y)>size.y*.4:
  var u=delta.normalized()
  var q=size*.5+u*minf((size.x*.5-40)/maxf(absf(u.x),.001),(size.y*.5-116)/maxf(absf(u.y),.001))
  draw_colored_polygon([q+u*15,q-u*10+u.orthogonal()*10,q-u*10-u.orthogonal()*10],GOLD)
 if torch.visible and w.options.values.safe and not w.camera.is_position_behind(torch.position):
  var center=l.screen_at(torch.position)
  for j in 9:
   var t=fposmod(l.clock*1.6+j*.387,1.)
   draw_circle(center+Vector2(sin(j*2.7+t*4.)*.83,-t*3.)/w.span,(1.-t)*.81/w.span,Color("ffb33a") if j%2 else Color("fff3a7"))
 if state in [OUT,DOWN]:
  for i in 3:
   var e=enemies[i]
   if e.hp<=0 and i!=0:continue
   if w.follow.active and e.p.distance_to(l.pos[0])>.26:continue
   var q=l.screen_at(v.ground(e.p)+Vector3.UP*(.023 if e.hp>0 else .009))
   if w.follow.active and q.y<51. and q.x>0. and q.x<size.x:
    var chest=l.screen_at(v.ground(e.p)+Vector3.UP*.013)
    if Rect2(Vector2.ZERO,size).has_point(chest):q.y=51.
   if not Rect2(Vector2.ZERO,size).has_point(q):continue
   var label="Ворон" if i==0 else ""
   if e.wind>0:label="Замах!"
   elif e.stun>0:label="Оглушён"
   if label!="":
    draw_rect(Rect2(q-Vector2(55,35),Vector2(110,29)),Color("11191bdf"))
    write(self,label,q-Vector2(54,13),18,RED if e.wind>0 else GOLD,108)
   draw_rect(Rect2(q-Vector2(37,3),Vector2(74,7)),Color("211616"))
   draw_rect(Rect2(q-Vector2(36,2),Vector2(72.*e.hp/[112,50,54][i],5)),GOLD if selected==i else RED)
 if not l.rider[0] and state==OUT and dist<20:
  draw_rect(Rect2(18,size.y-135,430,40),Color("11191be6"))
  write(self,"Коснись цели. Парируй в момент замаха.",Vector2(26,size.y-107),19,GOLD)

# Preserve the red root mask used by the terrain. Green measures overlapping
# crowns for diffuse skylight, independent of directional cascade shadows.
func forest_light_field(roots,beds):
 var field=roots.duplicate()
 field.convert(Image.FORMAT_RG8)
 for kind in ["Spire","Fir","Young"]:
  for tree in beds[kind]:
   var q=(Vector2(tree.origin.x,tree.origin.z)-Vector2(443.,456.))*400.+Vector2(64,208)
   var radius=clampf(tree.basis.x.length()*95.,5.,27.)
   var r=ceili(radius)
   var center=Vector2i(q.round())
   if center.x<r or center.y<r or center.x+r>=field.get_width() or center.y+r>=field.get_height():continue
   for y in range(-r,r+1):
    for x in range(-r,r+1):
     var influence=1.-float(x*x+y*y)/(radius*radius)
     if influence<=0.:continue
     var at=center+Vector2i(x,y)
     var sample_color=field.get_pixelv(at)
     sample_color.g+=(1.-sample_color.g)*influence*.78
     field.set_pixelv(at,sample_color)
 return ImageTexture.create_from_image(field)
