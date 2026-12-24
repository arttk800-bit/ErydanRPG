extends Control
var ui
var hits=[]
func project(p):
 var w=ui.world
 var v=Vector3(p.x,w.parties.ground(p),p.y)
 return w.camera.unproject_position(v)*size/Vector2(w.vp.size)
func pin(b):
 var w=ui.world
 var p=project(w.parties.sample_at(b,b.distance))
 var lift=clampf(w.parties.size_factor*size.x*1.98/maxf(w.span,1.),24.,160.) if w.span<=380. else 12.
 return p-Vector2(0,lift+14)
func _process(_delta):queue_redraw()
func _draw():
 if ui==null:return
 var w=ui.world
 var font=ThemeDB.fallback_font
 hits.clear()
 var used=[]
 if ui.drawing:
  var a=project(ui.line_start)
  var z=project(ui.line_end)
  draw_line(a,z,ui.gold,3.)
  var cols=clampi(roundi(ui.line_start.distance_to(ui.line_end)/w.parties.spacing),2,64)
  for i in cols:draw_circle(a.lerp(z,float(i)/(cols-1)),4.,Color("ffdb88bb"))
 if ui.orders.visible:
  for b in ui.chosen:
   if b.kind==w.parties.BOW and ui.chosen.size()==1 and w.span<120.:
    var arc=PackedVector2Array()
    for i in 65:arc.append(project(b.center+Vector2.from_angle(i*TAU/64.)*w.parties.RANGE))
    draw_polyline(arc,Color("eed09190"),1.7,true)
   if b.route.is_empty():continue
   var path=PackedVector2Array([project(b.center)])
   for pt in b.route:path.append(project(pt))
   draw_polyline(path,Color("eed091bc"),2.,true)
   draw_circle(path[-1],6,ui.gold)
   if b.order=="Марш" and w.span<100.:
    for j in mini(b.size,150):
     var pos=b.goal+w.parties.slot(b,j)
     draw_circle(project(pos),3.,Color("f7de8c88") if w.parties.nav.dry(pos) else Color("ee765677"))
 for layer in [false,true]:
  for b in w.parties.roster:
   if not b.enabled or not b.active:continue
   var picked=ui.orders.visible and ui.chosen.has(b)
   if picked!=layer:continue
   var p=pin(b)
   if not Rect2(Vector2(-40,-20),size+Vector2(80,40)).has_point(p):continue
   var enemy=b.id==0
   var color=Color("f18973") if enemy else (ui.gold if picked else Color("aad7d4"))
   var txt=["П","Л","К"][b.kind]+" · "+str(b.size)
   if w.span<80. and b.leader!=null:
    var loc=project(b.leader.pos)-Vector2(0,ui.world.parties.size_factor*size.x/w.span*(1.9 if b.kind==2 else 1.3))
    draw_colored_polygon(PackedVector2Array([loc+Vector2(-6,-7),loc+Vector2(6,-7),loc]),Color("ffde83") if b.id else Color("f18c75"))
   var width=24+font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
   var rect=Rect2(p-Vector2(width/2,15),Vector2(width,30))
   var crowded=false
   for other in used:
    if rect.intersects(other):crowded=true;break
   if crowded and (picked or b.fighting):
    for j in range(1,7):
     var moved=Rect2(rect.position+Vector2(0,32*ceili(j*.5)*(1 if j%2 else -1)),rect.size)
     if moved.position.y<0 or moved.end.y>size.y:continue
     if not used.any(func(box):return box.intersects(moved)):
      rect=moved
      draw_line(p,rect.get_center(),color,1.5)
      break
   if crowded and not picked and not b.fighting:
    draw_circle(p,5,color)
    continue
   used.append(rect)
   hits.append([rect.grow(6),b])
   draw_rect(rect,Color("112021ef"))
   draw_rect(rect,color,false,2 if picked else 1)
   draw_circle(rect.position+Vector2(10,15),4,Color("ff5333") if b.fighting else color)
   draw_string(font,rect.position+Vector2(18,22),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,20,ui.ink)
   if w.span>380.:draw_line(p+Vector2(0,15),p+Vector2(0,26),color,2)
