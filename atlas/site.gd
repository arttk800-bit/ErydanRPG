extends "res://settlement.gd"
# One manifest entry per load. Finished geometry uses the same manifest.
const LOG=0
const STONE=1
const BOARD=2
const NAMES=["Бревно","Камень","Доска"]
var parts=[]
var job
var size
var kind
var levels
var stock=[0,0,0]
var stack
var assembly
var loads=[]
var interval=1.65
var pads=[]

func item(unit,phase,pos,dim,col,angle=0.,axis=0):
 parts.append([unit,phase,pos,dim,col,angle,axis])
 stock[unit]+=1

func floor_at(p):
 var pt=position+basis*p
 return land_ref.altitude(pt.x,pt.z)-position.y

func layout(h):
 var w=size.x
 var l=size.y
 var stone=fabric==1
 var slab=stone or levels.y-levels.x>.3 or kind in [2,3]
 # Masonry follows the exposed height beneath each part of the perimeter.
 var blocks=[]
 for side in [-1,1]:
  for axis in 2:
   var n=ceili(size[axis]/.49)
   var width=size[axis]/n
   for k in n:
    var along=-size[axis]*.5+(k+.5)*width
    var p=Vector3(along,0,side*(l*.5-.065)) if axis==0 else Vector3(side*(w*.5-.065),0,along)
    var depth=maxf(.13,-floor_at(p)+.1)
    if not slab and k!=0 and k!=n-1:continue
    var rows=ceili(depth/.235)
    for row in rows:
     var dy=depth/rows
     var dim=Vector3(width-.006,dy-.003,.219) if axis==0 else Vector3(.219,dy-.003,width-.006)
     blocks.append([row-rows,p-Vector3.UP*(rows-row-.5)*dy,dim])
 blocks.sort_custom(func(a,b):return a[0]<b[0])
 for b in blocks:
  item(STONE if slab else LOG,1,b[1],b[2],["807765","978e7c","6c685c"][parts.size()%3] if slab else "68452d")
 for k in 5:
  item(BOARD,1,Vector3(0,.034,(k-2)*l*.2),Vector3(w+.08,.075,l*.2+.003),"966f4d")
 for side in [-1,1]:
  for z in [-1,1]:
   item(LOG,2,Vector3(side*w*.48,h*.5+.04,z*l*.48),Vector3(.104,h,.104),WOOD)
 var rows=ceili(h/.15)
 var dy=h/rows
 for row in rows:
  var y=(row+.5)*dy+.066
  var rock=stone or (fabric==2 and row<rows*.39)
  for side in [-1,1]:
   var opening=side==1 and y<.69
   var window=kind!=2 and y>.39 and y<.74
   for axis in 2:
    var extent=size[axis]
    var spans=[Vector2(-extent*.5,extent*.5)]
    if axis==0 and opening:
     spans=[Vector2(-w*.5,-.177),Vector2(.177,w*.5)]
    if axis==1 and window:spans=[Vector2(-l*.5,-.155),Vector2(.155,l*.5)]
    for seg in spans:
     var count=ceili((seg.y-seg.x)/.56) if rock else 1
     var length=(seg.y-seg.x)/count
     for m in count:
      var center=seg.x+length*(m+.5)
      var pos=Vector3(center,y,side*l*.5) if axis==0 else Vector3(side*w*.5,y,center)
      var thickness=.14 if rock else .12
      var edge=length-.006 if rock else length+.055
      var dim=Vector3(edge,dy-.005,thickness) if axis==0 else Vector3(thickness,dy-.005,edge)
      var colors=["898273","aca390","9a907d","807c73"] if rock else ["7e4c31","906041","845136","a0714a"]
      item(STONE if rock else LOG,3,pos,dim,colors[(m+row+axis)%4])
 # Joinery, shutters and steps
 for k in 3:
  item(BOARD,3,Vector3((k-1)*.106,.379,l*.5),Vector3(.102,.62,.06),"62412c")
 for side in [-1,1]:
  if kind!=2:
   item(BOARD,3,Vector3(side*w*.5,.57,0),Vector3(.058,.396,.32),"40352b")
   item(BOARD,3,Vector3(side*(w*.5+.038),.57,0),Vector3(.028,.216,.19),"db9654")
 var rise=clampf(-floor_at(Vector3(0,0,1.83)),.08,1.4)
 for k in range(4,-1,-1):
  var z=l*.5+.09+k*.18
  var top=.09-rise*k*.22
  var deep=maxf(.115,top-floor_at(Vector3(0,0,z))+.06)
  item(STONE,3,Vector3(0,top-deep*.5,z),Vector3(.51,deep,.188),"938776")
 if kind!=2:
  for side in [-1,1]:
   var x=side*w*.302
   item(BOARD,3,Vector3(x,.506,l*.5+.081),Vector3(.244,.321,.036),"43291e")
   item(BOARD,3,Vector3(x,.506,l*.5+.103),Vector3(.175,.238,.019),"c78643")
   item(BOARD,3,Vector3(x,.508,l*.5+.118),Vector3(.024,.26,.021),"4c3021")
   item(BOARD,3,Vector3(x,.329,l*.5+.1),Vector3(.32,.048,.161),"5a3926")
   item(BOARD,3,Vector3(side*.176,.398,l*.5+.083),Vector3(.058,.716,.058),"493021")
  item(BOARD,3,Vector3(0,.738,l*.5+.082),Vector3(.454,.076,.067),"4d3220")
 if kind==2:
  for k in 6:item(BOARD,4,Vector3(0,h+.1,(k-2.5)*.24),Vector3(1.48,.08,.242),"6a5039")
  for s in [-1,1]:
   for k in [-1,0,1]:
    item(STONE,4,Vector3(s*.61,h+.24,k*.61),Vector3(.25,.31,.25),ROCK)
   item(STONE,4,Vector3(0,h+.24,s*.61),Vector3(.25,.31,.25),ROCK)
 else:
  var rise_h=l*.43
  for s in [-1,1]:
   for step in 4:
    var width=w*(1.-(step+.5)/4.)
    item(LOG,4,Vector3(s*w*.5,h+.06+rise_h*(step+.5)/4.,0),Vector3(.09,rise_h*.25,l*width/w),"936545")
   for k in 4:
    item(LOG,4,Vector3((k-1.5)*w*.32,h+.06+rise_h*.5,s*l*.25),Vector3(.076,.085,l*.7),"4c3424",s*atan(.86))
  var roof=["90764e" if kind in [0,1] else "80532f","47474b","803a2b"][fabric]
  for k in 6:
   var z=(l*.5+.13)*(5.5-k)/6.
   for s in [-1,1]:
    item(BOARD,4,Vector3(0,h+.164+rise_h-z*.86,s*z),Vector3(w+.31,.078,(l*.5+.13)*1.34/6.),Color(roof).darkened(.035*(k%3)),s*atan(.86))
  item(LOG,4,Vector3(0,h+rise_h+.19,0),Vector3(w+.36,.106,.12),WOOD)
 if kind in [0,1,3,4,5]:
  for n in 5:
   item(STONE,4,Vector3(-w*.26,h+l*.251+n*.13,l*.21),Vector3(.206,.136,.213),"825c4b" if n%2 else "76503b")
  item(STONE,4,Vector3(-w*.26,h+l*.251+.647,l*.21),Vector3(.264,.114,.254),"514037")
 if kind in [2,3]:
  var y=h+(.31 if kind==2 else l*.43+.15)
  item(LOG,4,Vector3(0,y+.42,0),Vector3(.042,1.,.042),WOOD)
  item(BOARD,4,Vector3(.24,y+.712,0),Vector3(.48,.26,.025),"9c3528")
 if kind in [4,5]:
  for side in [-1,1]:item(LOG,4,Vector3(.89*side,.44,1.32),Vector3(.066,.97,.066),WOOD)
  for k in 9:item(BOARD,4,Vector3((k-4)*.218,.93,1.077),Vector3(.22,.067,.75),"ecd49b" if k%2 else ("993527" if kind==4 else "31605a"),.15)
 if kind==6:
  for k in 4:
   var a=k*PI*.5+.24
   item(BOARD,4,Vector3(cos(a)*.67,1.66+sin(a)*.67,1.088),Vector3(1.34,.16,.062),"ead8af",a,1)

func timber(center,length,radius,along_x,col):
 var axis=Vector3.RIGHT if along_x else Vector3.BACK
 var side=axis.cross(Vector3.UP)
 var end=axis*length*.5
 coord_axis=axis
 coord_side=Vector3.UP
 coord_origin=center
 coord_scale=1.
 for i in 12:
  var a=TAU*(i+.5)/12
  var b=TAU*(i+1.5)/12
  var u=(Vector3.UP*cos(a)+side*sin(a))*radius
  var v=(Vector3.UP*cos(b)+side*sin(b))*radius
  coord_origin=center
  coord_scale=1.
  coord_axis=axis
  coord_side=Vector3.UP+side*.37
  material_id=3
  face(center+u-end,center+v-end,center+v+end,col,center+u+end)
  for s in [-1,1]:
   var p=center+end*s
   material_id=4
   coord_origin=p
   coord_axis=Vector3.UP
   coord_side=side
   coord_scale=radius
   face(p,p+v,p+u,"c69560")
   face(p+axis*.003*s,p+axis*.003*s+v*.54,p+axis*.003*s+u*.54,"9b633e")

func draw_one(part):
 origin=part[2]
 rot=Basis(Vector3.BACK if part[6] else Vector3.RIGHT,part[5])
 var dim=part[3]
 if part[0]==LOG and part[1]==3 and dim.y<.18:
  timber(origin,maxf(dim.x,dim.z)+.041,dim.y*.58,dim.x>dim.z,part[4])
 else:
  var roof=part[0]==BOARD and part[1]==4 and dim.x>1.3 and absf(part[5])>.2
  box(0,0,0,dim.x,dim.y,dim.z,part[4],0.,(10 if fabric==0 and kind in [0,1] else 6) if roof else (5 if part[0]==STONE else 0))
  if part[0]==BOARD and part[1]==4 and dim.x>1.3 and absf(part[5])>.2:
   for s in [-1,1]:box(s*(dim.x*.5-.014),0,0,.043,.107,dim.z+.008,"4b3931")
 origin=Vector3.ZERO
 rot=Basis.IDENTITY

func configure(terrain,t,p,r,config,dims,h,bounds):
 if config.has("paused"):surface_mat=terrain.craft
 job=config
 land_ref=terrain
 size=dims
 levels=bounds
 kind=t
 fabric=job.mat
 position=Vector3(p.x,levels.y-minf(.19,(levels.y-levels.x)*.24),p.y)
 rotation.y=r*PI*.5
 mat.vertex_color_use_as_albedo=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.roughness=1.
 layout(h)
 if not job.has("placed"):
  job.placed=floori(job.progress*parts.size())
  job.clock=0.
  job.total=parts.size()
 job.placed=clampi(job.placed,0,parts.size())
 job.total=parts.size()
 job.progress=float(job.placed)/parts.size()
 for k in job.placed:stock[parts[k][0]]-=1
 if job.placed<parts.size():
  for side in [-1,1]:
   var pad=Vector3(side*(size.x*.5+.49),0,1.75)
   pad.y=floor_at(pad)
   pads.append(pad)
   walker(3 if side<0 else 4)
   start()
   timber(Vector3.ZERO,1.04,.063,false,"925934")
   var carry=finish(self)
   loads.append(carry)
   start()
   box(0,0,0,.247,.155,.16,"938874")
   loads.append(finish(self))
   start()
   box(0,0,0,.785,.058,.164,"bf9058")
   loads.append(finish(self))
 redraw_site()
 if job.placed<job.total:pose_team(0.)

func redraw_site():
 if assembly:assembly.queue_free()
 start()
 if job.placed<job.total:
  for x in [-1,1]:
   for z in [-1,1]:
    var p=Vector3(x*size.x*.5,0,z*size.y*.5)
    box(p.x,floor_at(p)+.2,p.z,.042,.43,.042,WOOD)
    box(p.x,floor_at(p)+.394,p.z,.064,.053,.064,"e2bb70")
 var limit=job.placed
 if kind==6 and limit==job.total:limit-=4
 for k in limit:draw_one(parts[k])
 assembly=finish(self)
 if job.placed==job.total:
  if kind==6 and not sails:
   start()
   for k in 4:
    var blade=parts[limit+k].duplicate()
    blade[2]-=Vector3(0,1.66,1.088)
    draw_one(blade)
   sails=finish(self)
   sails.position=Vector3(0,1.66,1.088)
  if stack:stack.queue_free()
  for actor in people:actor[0].queue_free()
  people.clear()
  for load_node in loads:load_node.queue_free()
  loads.clear()
 else:redraw_stock()

func redraw_stock():
 if stack:stack.queue_free()
 stack=null
 if job.looted:return
 start()
 var any=false
 for i in 3:
  var p=pads[0 if i==0 else 1]
  var units=mini(stock[i],15)
  for k in units:
   any=true
   var x=p.x+(0. if i==0 else (-.22 if i==1 else .27))
   var y=p.y+.068+int(k/3)*.116
   var z=p.z+(k%3-1)*.146
   if i==0:
    timber(Vector3(x+.028*sin(k),y,z),.94+.08*cos(4.4*k),.065,true,["805133","925c37","704629"][k%3])
   elif i==1:
    box(x+.015*cos(k),y,z,.248+.019*sin(k),.103,.133,["928979","736e64","aca390"][k%3],.043*sin(k*7.),5)
   else:
    box(x+.027*sin(k),y,z,.55,.098,.136,["ac7846","98693f","b3834d"][k%3],.017*cos(k))
 if any:stack=finish(self)

func pose_team(dt):
 if people.is_empty():return
 var u=job.clock/interval
 for k in loads.size():loads[k].visible=false
 for i in 2:
  var man=people[i]
  var body=man[0]
  body.visible=not job.paused
  var active=job.placed%2==i
  var n=job.placed if active else job.placed-1
  var dest=parts[maxi(n,0)][2]
  var type=parts[maxi(n,0)][0]
  var next_type=parts[mini(job.placed+1,job.total-1)][0]
  var source=pads[0 if (type if active else next_type)==0 else 1]
  var signum=-1 if i==0 else 1
  var edge=Vector3(signum*(size.x*.5+.29),0,clampf(dest.z,-size.y*.48,size.y*.48))
  if dest.z>size.y*.39:edge=Vector3(clampf(dest.x,-size.x*.46,size.x*.46),0,size.y*.5+.39)
  var corner=Vector3(signum*(size.x*.5+.29),0,1.31)
  var pickup=source
  source+=Vector3(.34 if source.x<0 else -.42,0,-.29)
  var f=smoothstep(.15,.83,u) if active else 1.-smoothstep(.0,.82,u)
  if n<0:
   edge=source
   f=0.
  var p=source.lerp(corner,f*2.) if f<.5 else corner.lerp(edge,f*2.-1.)
  p.y=floor_at(p)+.012
  var dir=p-body.position
  if active and u>.79:dir=dest-p
  elif active and u<.15:dir=pickup-p
  dir.y=0.
  if dir.length_squared()>.00001:body.rotation.y=lerp_angle(body.rotation.y,atan2(dir.x,dir.z),1.-exp(-dt*20.))
  body.position=p
  var bend=1.-smoothstep(.02,.18,u)+smoothstep(.81,1.,u) if active else 0.
  body.rotation.x=bend*.58
  animate(man,f*23.,1. if f>.01 and f<.99 else 0.,dt)
  if active and not job.paused and u>.08:
   var load_node=loads[i*3+type]
   load_node.visible=true
   var on_shoulder=type==LOG
   var held=p+body.basis*Vector3(.135 if on_shoulder else 0.,.482 if on_shoulder else .302,.06 if on_shoulder else .14)
   load_node.position=(pickup+Vector3.UP*.28).lerp(held,smoothstep(.08,.2,u)).lerp(dest,smoothstep(.83,1.,u))
   var land_angle=PI*.5 if (on_shoulder and parts[n][3].x>parts[n][3].z) else 0.
   load_node.rotation.y=lerp_angle(body.rotation.y,land_angle,smoothstep(.83,1.,u))
   load_node.rotation.x=parts[n][5]*smoothstep(.83,1.,u)
   for arm in [1,3]:
    man[1][arm].rotation.x=-1.24 if on_shoulder else -.53
    man[7][arm].rotation.x=-1.

func advance(dt):
 if job.paused or job.placed>=job.total:return false
 job.clock+=dt
 var changed=false
 while job.clock>=interval and job.placed<job.total:
  job.clock-=interval
  stock[parts[job.placed][0]]-=1
  job.placed+=1
  changed=true
 if changed:
  job.progress=float(job.placed)/job.total
  redraw_site()
 if job.placed<job.total:pose_team(dt)
 return changed
