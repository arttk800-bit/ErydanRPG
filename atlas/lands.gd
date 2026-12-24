extends Node3D
const Farm=preload("res://farm.gd")
const Site=preload("res://site.gd")
const Place=preload("res://settlement.gd")
const TYPES=["Изба","Усадьба","Сторожевая башня","Ратуша","Зерновая лавка","Лесной склад","Мельница"]
const SIZES=[Vector2(1.72,1.34),Vector2(2.24,1.61),Vector2(1.22,1.22),Vector2(3.1,1.95),Vector2(2.14,1.45),Vector2(2.26,1.63),Vector2(1.66,1.66)]
const HIGH=[.91,1.55,2.4,2.55,1.15,1.25,2.]
const RADIUS=10.
var land
var party
var lots=[]
var centers=[]
var names=[]
var groups=[]
var models=[]
var locals=[]
var wear=Image.create(1024,1024,false,Image.FORMAT_R8)
var texture
var dirty=false
var wait=0.
var walk=0.
var stored={}
var claims={}

func setup(world,squad,data,tracks):
 land=world
 party=squad
 if tracks.size()==1048576:wear.set_data(1024,1024,false,Image.FORMAT_R8,tracks)
 texture=ImageTexture.create_from_image(wear)
 land.ground.set_shader_parameter("wear",texture)
 party.tracked.connect(track)
 if data.is_empty():
  seed_world()
 else:
  for item in data:put(item[0],item[1],item[2],item[3])
 for id in groups.size():residents(id)
 if groups.size()>1:
  if tracks.is_empty():lanes()
  for i in groups[1]:
   if models[i] is Farm:decorate(i)
 if not earth.is_empty():flags=outline(earth.cells.keys(),true)

func seed_world():
 # Both starting settlements use the same fitting and occupancy checks.
 for id in 2:
  var c=land.SITES[id]
  var plans=[]
  if id==0:
   plans=[[3,0,-3,0],[4,-3,0,1],[5,3,0,3],[2,-9,-8,0],[2,8,7,2],[2,-8,7,2],[2,7,-7,0]]
   for z in [-7,-3,1,5,8]:
    for x in [-9,-6,-3,0,3,6,9]:
     if x==0 or (abs(x)==3 and z==1):continue
     plans.append([int((x+z)%2==0),x,z,0 if z<0 else 2])
  else:
   # A lane follows the shelf above the river. Choose the gentlest usable lot on each side.
   for spec in [[4,14,1],[0,12,-1],[0,18,1],[0,16,-1],[1,21,-1],[6,23,1]]:
    var z=spec[1]
    var x=38+roundi(sin((z-13)*.53))+3*spec[2]
    var best=INF
    var choice=[]
    var turn=3 if spec[2]>0 else 1
    for dx in [0,-1,1,-2,2]:
     for dz in [0,-1,1]:
      var p=Vector2(x+dx,z+dz)
      if reason(spec[0],p,turn,true)!="":continue
      var limits=bounds(spec[0],p,turn)
      var cost=limits.y-limits.x+.255*abs(dx)+.226*abs(dz)
      for other in groups[1] if groups.size()>1 else []:
       cost+=maxf(0.,3.68-p.distance_to(lots[other][1]))*1.1
      if cost<best:
       best=cost
       choice=[spec[0],p,turn]
    if choice:put(choice[0],choice[1],choice[2],id)
   continue
  for plan in plans:
   var p=c+Vector2(plan[1],plan[2])
   for offset in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
    var placed=false
    for turn in 4:
     var r=(plan[3]+turn)%4
     if reason(plan[0],p+offset,r,true)=="":
      put(plan[0],p+offset,r,id)
      placed=true
      break
    if placed:break

func footprint(t,r):
 var size=SIZES[t]
 return size if r%2==0 else Vector2(size.y,size.x)

func door(t,p,r):
 return p+[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT][r]*2

func bounds(t,p,r):
 var half=footprint(t,r)*.5
 var low=100.
 var high=-100.
 for i in range(-4,5):
  for j in range(-4,5):
   var sample=p+Vector2(i,j)*half*.25
   var h=land.altitude(sample.x,sample.y)
   low=minf(low,h)
   high=maxf(high,h)
 return Vector2(low,high+.04)

func cells(t,p,r):
 var half=footprint(t,r)*.5+Vector2(.24,.24)
 var list=[]
 for i in range(-1,2):
  for j in range(-1,2):
   if abs(i)<=half.x and abs(j)<=half.y:list.append(Vector2i(p)+Vector2i(i,j))
 return list

func reason(t,p,r,seeding=false):
 if abs(p.x)>218 or abs(p.y)>217:return "За пределами карты"
 if Rect2(14,8,15,6).has_point(p):return "Оставь проход к мосту"
 if p.distance_to(party.point)<2.4:return "Здесь стоит отряд"
 var levels=bounds(t,p,r)
 for v in cells(t,p,r):
  if land.trenches.has(v) or (not earth.is_empty() and earth.cells.has(v)):return "Идут земляные работы"
 for v in land.trenches:
  if p.distance_to(Vector2(v))<2.1:return "Слишком близко ко рву"
 if levels.x<.22:return "Вода под фундаментом"
 if levels.y-levels.x>1.36 or levels.y>42:return "Слишком крутой склон"
 var d=door(t,p,r)
 if not party.available(Vector2i(d)) or absf(land.altitude(d.x,d.y)-levels.y)>1.38:return "Поверни вход к ровной земле"
 var area=footprint(t,r)*.5
 for lot in lots:
  var gap=(lot[1]-p).abs()-area-footprint(lot[0],lot[2])*.5
  if gap.x<.55 and gap.y<.55:return "Здания слишком близко"
  var blocked=(d-lot[1]).abs()-footprint(lot[0],lot[2])*.5
  if blocked.x<.45 and blocked.y<.45:return "Вход занят"
  blocked=(door(lot[0],lot[1],lot[2])-p).abs()-area
  if blocked.x<.45 and blocked.y<.45:return "Перекрыт соседний вход"
 for id in cells(t,p,r):
  if Vector2(id) in party.GATES:return "Оставь проход"
 if not seeding:
  var temp=[]
  for id in cells(t,p,r):
   if party.available(id):
    temp.append(id)
    party.grid.set_point_solid(id)
  var path=party.grid.get_id_path(Vector2i(party.point.round()),Vector2i(d))
  for id in temp:party.grid.set_point_solid(id,false)
  if path.is_empty():return "Отряд не доберётся до входа"
 return ""

func nearby(p):
 var best=RADIUS+.001
 var group=-1
 for lot in lots:
  var dist=p.distance_to(lot[1])
  if dist<best:
   group=lot[3]
   best=dist
 return group

func title(id):
 if ready_count(id)<2:return "Застройка" if groups[id].size()>1 or not complete(groups[id][0]) else "Одинокая постройка"
 return names[id]

func put(t,p,r,id=-1,material=-1,parent=-1):
 if id<0:id=nearby(p)
 if id<0:id=groups.size()
 if id==groups.size():
  groups.append([])
  names.append(["Ирмград","Златое"][id] if id<2 else ["Ольхово","Сосновка","Речное","Каменка","Верховье"][(id-2)%5]+(" "+str(id) if id>=7 else ""))
  centers.append(p)
  locals.append(null)
 var index=lots.size()
 lots.append([t,p,r,id])
 groups[id].append(index)
 centers[id]+=(p-centers[id])/groups[id].size()
 for cell in cells(t,p,r):party.grid.set_point_solid(cell)
 if works.size()<=index:
  var wood=material if material>=0 else (1 if t in [2,3] else (index%3))
  works.append({"mat":wood,"parent":parent,"paused":false,"looted":false,"progress":0. if material>=0 else 1.,"duration":float([26,44,35][wood]+[0,8,7,17,5,4,8][t])})
 models.append(project(index))
 return index

func model(t,p,r,preview=0,material=2,rural=false):
 if preview!=0:
  var template=Site.new()
  add_child(template)
  template.configure(land,t,p,r,{"progress":1.,"mat":material},SIZES[t],HIGH[t],bounds(t,p,r))
  template.mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  template.mat.albedo_color=Color(.54,1,.68,.85) if preview>0 else Color(1,.26,.23,.8)
  template.mat.emission_enabled=true
  template.mat.emission=Color("247249") if preview>0 else Color("a32923")
  return template
 var node=Farm.new() if rural and t in [0,1] else Place.new()
 add_child(node)
 var levels=bounds(t,p,r)
 var size=SIZES[t]
 node.surface_mat=land.craft
 node.fabric=material
 # Seat the uphill edge partly into the ground, with a limited cut.
 levels.y-=minf(.19,(levels.y-levels.x)*.24)
 node.position=Vector3(p.x,levels.y,p.y)
 node.rotation.y=r*PI*.5
 if node is Farm:
  node.land_ref=land
  node.rotation.y+=.125*sin(p.y*.54+p.x*.18)
 node.mat.vertex_color_use_as_albedo=true
 node.mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 node.mat.roughness=1.
 node.start()
 var depth=levels.y-levels.x+.16
 foundation(node,size,depth)
 var d=door(t,p,r)
 var rise=clampf(levels.y-land.altitude(d.x,d.y),0.,1.4)
 for i in (2 if node is Farm and rise<.19 else 5):
  var tread=size.y*.5+.09+i*.16
  var down=rise*i*.2
  var h=land.altitude(p.x+sin(r*PI*.5)*tread,p.y+cos(r*PI*.5)*tread)
  var thick=maxf(.15,levels.y-h-down+.16)
  node.box(0,-down-thick*.5+.04,tread,.58,thick,.179,"978576")
 node.town=t!=0 and t!=6
 if node is Farm:node.cottage(size,t)
 elif t==2:
  node.tower(0,0)
  node.box(0,.32,.615,.39,.66,.05,"543827")
 else:node.house(0,0,0.,size.x,size.y,HIGH[t],[0,1,2,2,3,0,1][t])
 if t==3:
  node.box(0,3.55,0,.8,1.05,.75,"ad997c")
  node.box(0,4.1,0,1.,.15,1.,"534743")
  node.box(0,4.59,0,.044,1.,.044,"593920")
  node.box(.34,4.84,0,.68,.38,.042,"9f3526")
 if t==4 or t==5:
  for side in [-1,1]:
   node.box(.88*side,.45,1.32,.052,.9,.052,"533427")
   for k in 3:node.box(side*(.5+k*.19),.17,1.11,.16,.34,.33,"cb9939" if t==4 else "775238")
  for k in 11:node.box((k-5)*.18,.92,1.02,.18,.067,.78,"eed6a1" if k%2 else ("b44129" if t==4 else "275151"))
 node.finish(node)
 if t==6:
  node.start()
  for i in 4:
   var a=i*PI/2+.24
   node.box(cos(a)*.67,sin(a)*.67,0,1.38,.048,.065,"52372a",a)
   node.box(cos(a)*.89,sin(a)*.89,.04,.95,.23,.03,"ede0b7",a)
  node.sails=node.finish(node)
  node.sails.position=Vector3(0,1.66,1.07)
 return node

func clear_trees(index):
 var p=lots[index][1]
 for tile in land.tiles:
  for item in tile[1]:
   var mm=item.multimesh
   for k in mm.instance_count:
    var tr=mm.get_instance_transform(k)
    if tr.origin.y< -50:continue
    if Vector2(tr.origin.x,tr.origin.z).distance_squared_to(p)<(8.7 if works[index].has("placed") else 6.25):
     tr.origin.y=-100.
     mm.set_instance_transform(k,tr)

func entrance(i):
 var a=lots[i]
 return door(a[0],a[1],a[2])

func residents(id):
 if locals[id]:locals[id].queue_free()
 if groups[id].size()<2:return
 var node=Place.new()
 add_child(node)
 locals[id]=node
 node.land_ref=land
 node.mat.vertex_color_use_as_albedo=true
 node.mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 node.rng.seed=83+id
 var list=groups[id].filter(func(i):return complete(i))
 if list.size()<2:return
 for j in mini(32,list.size()+3):
  var start=entrance(list[j%list.size()])
  var end=entrance(list[(j+1+j%3)%list.size()])
  var route=party.grid.get_point_path(Vector2i(start),Vector2i(end))
  if route.size()<2:continue
  var back=route.slice(1,route.size()-1)
  back.reverse()
  route.append_array(back)
  node.walker(j)
  var man=node.people.back()
  var k=(j*7)%route.size()
  man[2]=route
  man[3]=(k+1)%route.size()
  man[0].position=party.at(route[k])

func track(a,b):
 var len=a.distance_to(b)
 while walk<=len:
  var p=a.lerp(b,walk/len)
  walk+=.24
  if party.on_bridge(p):continue
  var uv=p*2.+Vector2(511.5,511.5)
  for i in range(-2,3):
   for j in range(-2,3):
    var cell=uv.round()+Vector2(i,j)
    var add=maxf(0.,1.-cell.distance_to(uv)/1.52)*.145
    if add<.004:continue
    var c=wear.get_pixel(int(cell.x),int(cell.y))
    c.r=minf(1.,c.r+add)
    wear.set_pixel(int(cell.x),int(cell.y),c)
  dirty=true
 walk-=len

func tick(dt,eye):
 wait-=dt
 if dirty and wait<=0:
  texture.update(wear)
  dirty=false
  wait=.18
 for i in models.size():
  var node=models[i]
  if node is Site:
   node.visible=node.position.distance_squared_to(eye)<380000
  if node.sails:node.sails.rotation.z+=dt*.47
 for i in locals.size():
  if locals[i]:
   locals[i].visible=eye.distance_squared_to(party.at(centers[i]))<4900
   if locals[i].visible:locals[i].tick(dt)

func coverage(tower_id):
 var count=0
 for lot in lots:
  if lot[0]!=2 and lot[1].distance_to(lots[tower_id][1])<=9.:count+=1
 return count

func guarded(idx):
 for lot in lots:
  if lot[0]==2 and complete(lots.find(lot)) and lots[idx][1].distance_to(lot[1])<=9.:return true
 return false

func ready_count(id):
 var count=0
 for i in groups[id]:
  if complete(i):count+=1
 return count
const MATERIALS=["Дерево","Камень","Смешанный"]
const STAGES=["Разметка","Основание","Каркас","Стены","Кровля","Готово"]
var works=[]
var earth={}
var changed=false
var autosave=0.
var flags

func courtyard(i):
 var root=i
 while works[root].parent>=0:root=works[root].parent
 return root

func in_yard(i):
 var root=courtyard(i)
 for j in groups[lots[i][3]]:
  if complete(j) and courtyard(j)==root and party.point.distance_to(entrance(j))<.8:return true
 return false

func complete(i):
 return works[i].progress>=1.

func stage(i):
 if complete(i):return 5
 if works[i].placed==0:return 0
 return models[i].parts[works[i].placed][1]

func project(i):
 var a=lots[i]
 var job=works[i]
 if job.has("placed") or not complete(i):
  var site=Site.new()
  add_child(site)
  site.configure(land,a[0],a[1],a[2],job,SIZES[a[0]],HIGH[a[0]],bounds(a[0],a[1],a[2]))
  return site
 return model(a[0],a[1],a[2],0,job.mat,a[3]==1)

func renew(i):
 models[i].queue_free()
 models[i]=project(i)
 changed=true

func progress_jobs(dt):
 var ongoing=false
 for i in works.size():
  var job=works[i]
  if job.paused or complete(i):continue
  ongoing=true
  if models[i].advance(dt) and complete(i):
   changed=true
   party.alert(TYPES[lots[i][0]]+" · готово")
   residents(lots[i][3])
 if not earth.is_empty() and not earth.paused:
  for v in earth.cells:
   if Vector2(v).distance_to(party.point)<1.9:
    earth.paused=true
    party.alert("Отведите отряд от работ")
    changed=true
    return
  ongoing=true
  earth.time+=dt
  var fraction=minf(1.,earth.time/earth.duration)
  var step=int(fraction*4.)
  if step>earth.step:
   earth.step=step
   excavate(step)
   changed=true
   if step==4:
    earth={}
    flags.queue_free()
    flags=null
    party.alert("Земляные работы завершены")
 if ongoing:
  autosave+=dt
  if autosave>5.:
   autosave=0.
   changed=true

func foundation(node,size,depth):
 # A footing with offset masonry courses, corner stones and a coping slab.
 node.box(0,-depth*.5,0,size.x+.025,depth,size.y+.025,"5d574d")
 var n=ceili(depth/.155)
 for row in n:
  var y=-.083-row*.155
  for side in [-1,1]:
   for axis in 2:
    var span=size[axis]
    var blocks=ceili(span/.42)+(row%2)
    var width=span/blocks
    for j in blocks:
     var offset=-span*.5+width*(j+.5)
     var col=["837868","797063","8a7f70","70695e"][(j+row*3)%4]
     if axis==0:node.box(offset,y,side*(size.y*.5+.013),width-.009,.144,.069,col)
     else:node.box(side*(size.x*.5+.013),y,offset,.069,.144,width-.009,col)
 node.box(0,-.013,0,size.x+.14,.079,size.y+.14,"a1937e")

func zones(p,mode,r,span):
 var list=[]
 for i in range(-span,span+1):
  for j in range(-span,span+1):
   if mode==1 and j!=0:continue
   list.append(Vector2i(p)+(Vector2i(i,j) if r%2==0 else Vector2i(j,i)))
 return list

func soil_reason(list):
 if not earth.is_empty():return "Уже идут земляные работы"
 for v in list:
  var p=Vector2(v)
  if abs(v.x)>218 or abs(v.y)>217:return "За пределами карты"
  if land.altitude(p.x,p.y)<.38:return "Слишком близко к воде"
  if land.trenches.has(v):return "Здесь уже выкопан ров"
  if Rect2(14,8,15,6).has_point(p):return "Здесь мост"
  if p.distance_to(party.point)<3.:return "Здесь стоит отряд"
  for i in lots.size():
   var lot=lots[i]
   var dist=(p-lot[1]).abs()-footprint(lot[0],lot[2])*.5
   if maxf(dist.x,dist.y)<1.42 or p.distance_to(entrance(i))<1.6:return "Рядом здание или вход"
 return ""

func outline(list,ok):
 var node=Place.new()
 add_child(node)
 node.mat.vertex_color_use_as_albedo=true
 node.mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 node.start()
 var col="f4c55e" if ok else "dc442e"
 for p in list:
  var y=land.altitude(p.x,p.y)
  node.box(p.x,y+.25,p.y,.044,.54,.044,"6a4631")
  node.box(p.x+.09,y+.46,p.y,.21,.115,.045,col)
  node.box(p.x,y+.08,p.y,.6,.036,.6,col)
 node.finish(node)
 return node

func start_soil(list,mode):
 if soil_reason(list)!="":return
 var originals={}
 var sum=0.
 for v in list:
  originals[v]=land.altitude(v.x,v.y)
  sum+=originals[v]
 earth={"cells":originals,"mode":mode,"time":0.,"duration":10.+list.size()*.46,"step":0,"level":sum/list.size(),"paused":false}
 flags=outline(list,true)
 party.halt()
 changed=true

func excavate(step):
 var patch={}
 for v in earth.cells:
  var h=earth.cells[v]
  var end=maxf(.07,h-1.85) if earth.mode==1 else earth.level
  patch[v]=lerpf(h,end,step*.25)
 land.revise(patch,earth.mode==1)
 var protect={}
 for a in lots:
  for id in cells(a[0],a[1],a[2]):protect[id]=true
 for v in patch:
  for x in range(-1,2):
   for z in range(-1,2):
    var cell=v+Vector2i(x,z)
    var n=(cell.y+256)*513+cell.x+256
    var slope=land.normals[n].y
    var h=land.height[n]
    party.grid.set_point_solid(cell,h<.27 or h>45 or slope<.665 or protect.has(cell) or land.trenches.has(cell))
    party.grid.set_point_weight_scale(cell,1.+(1.-slope)*5.+maxf(0,h-10.)*.05)
 if not party.path.is_empty():
  var end=party.path[-1]
  var visiting=party.visiting
  var paused=party.paused
  party.halt()
  if party.order(end,visiting):party.paused=paused
 for i in groups.size():residents(i)

func lanes():
 # Reconstruct existing traffic once without accumulating new wear on reload.
 var root=groups[1][0]
 for i in groups[1]:
  if works[i].has("placed"):continue
  var route=party.grid.get_point_path(Vector2i(entrance(i)),Vector2i(entrance(root)))
  if route.is_empty():continue
  var prev=lots[i][1].lerp(entrance(i),.42)
  for point in route:
   var steps=maxi(1,ceili(prev.distance_to(point)*6.))
   for k in steps:
    var uv=prev.lerp(point,float(k)/steps)*2.+Vector2(511.5,511.5)
    for x in range(-2,3):
     for y in range(-2,3):
      var px=uv.round()+Vector2(x,y)
      var value=.81*(1.-smoothstep(.24,1.81,uv.distance_to(px)))
      if value>wear.get_pixelv(Vector2i(px)).r:wear.set_pixelv(Vector2i(px),Color(value,0,0))
   prev=point
 texture.update(wear)

func decorate(i):
 var node=models[i]
 var rear=node.position+node.basis*Vector3(0,0,-node.half-.68)
 var p=Vector2(rear.x,rear.z)
 var space=true
 for j in lots.size():
  if j!=i and (p.distance_to(lots[j][1])<2.35 or p.distance_to(entrance(j))<1.46):space=false
 for sx in [-1,0,1]:
  for sz in [-1,1]:
   if absf(node.foot(sx*node.broad,-node.half-.61+sz*.56)-node.foot(0,-node.half-.61))>.45:space=false
 if space:
  node.start()
  node.garden()
  node.finish(node).visibility_range_end=38.
 node.ambience()
 node.start()
 node.shed()
 node.finish(node).visibility_range_end=44.
