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
 if b.fighting:
  var away=project(b.meet-b.axis*3.)-project(b.meet)
  return project(b.meet)+away.normalized()*clampf(size.x*5./w.span,64.,195.)
 var lift=clampf(w.parties.size_factor*size.x*1.98/maxf(w.span,1.),24.,160.) if w.span<=380. else 12.
 return p-Vector2(0,lift+14)
func _process(_delta):queue_redraw()
func _draw():
 if ui==null:return
 var w=ui.world
 var font=ThemeDB.fallback_font
 hits.clear()
 var used=[]
 for b in ui.chosen:
  if not b.manual or b.distance>=b.length:continue
  var points=PackedVector2Array([project(w.parties.sample_at(b,b.distance))])
  # Preserve corners while limiting projection work along straight segments.
  var end=project(b.path.get_point_position(b.path.point_count-1))
  var cursor=b.distance
  for i in range(61,b.path.point_count):
   var q=b.path.get_point_position(i)
   var last=b.distances[i-61]
   if last<=b.distance:continue
   if last-cursor>.01:
    var count=clampi(ceili((last-cursor)/maxf(2.,w.span/24.)),1,20)
    for k in range(1,count):points.append(project(w.parties.sample_at(b,lerpf(cursor,last,float(k)/count))))
   points.append(project(q))
   cursor=last
  if points.size()>1:
   draw_polyline(points,Color("eed091bc"),2.5,true)
   draw_arc(end,12,0,TAU,32,ui.gold,3,true)
   draw_circle(end,4,ui.gold)
 for layer in [false,true]:
  for b in w.parties.roster:
   if not b.enabled or not b.active:continue
   var picked=ui.chosen.has(b)
   if picked!=layer:continue
   var p=pin(b)
   if not Rect2(Vector2(-40,-20),size+Vector2(80,40)).has_point(p):continue
   var enemy=b.id==0
   var color=Color("f18973") if enemy else (ui.gold if picked else Color("aad7d4"))
   var txt=str(b.size)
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
   if crowded and not picked:
    draw_circle(p,5,color)
    continue
   used.append(rect)
   if not enemy:hits.append([rect.grow(6),b])
   draw_rect(rect,Color("112021ef"))
   draw_rect(rect,color,false,2 if picked else 1)
   draw_circle(rect.position+Vector2(10,15),4,Color("ff5333") if b.fighting else color)
   draw_string(font,rect.position+Vector2(18,22),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,20,ui.ink)
   if w.span>380.:draw_line(p+Vector2(0,15),p+Vector2(0,26),color,2)
