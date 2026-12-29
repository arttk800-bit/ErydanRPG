extends Node2D
# A moving snow mask in ground coordinates. Repaint only after steps or fading.
var stamps=[]
var prev={}
var feet={}
var decay=0.
var last_draw=-1.
var origin=Vector2.ZERO
var buffer
var world
const AREA=.512
const RES=1024
func setup(w):
 world=w
 buffer=SubViewport.new()
 buffer.size=Vector2i(RES,RES)
 buffer.transparent_bg=true
 buffer.disable_3d=true
 buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED
 w.add_child(buffer)
 buffer.add_child(self)
 w.mat.set_shader_parameter("prints",buffer.get_texture())
func step(dt):
 var w=world.weather
 if not w.accumulation or w.cover<.05:
  if stamps or prev:
   stamps.clear();prev.clear();feet.clear()
   world.mat.set_shader_parameter("traces",false)
  return
 var v=world.link.valley
 decay+=dt*(.021+.057*w.snow+.085*w.gale)
 var dirty=false
 while stamps and stamps[0][2]+1.<decay:
  stamps.pop_front()
  dirty=true
 for a in v.people+v.npcs:
  var p=Vector2(a.position.x,a.position.z)
  var d=p-prev.get(a,p)
  if not prev.has(a) or d.length()>.04 or v.room(p)>=0 or v.shop_at(p)>=0:
   prev[a]=p
   continue
  var mount=a.motion=="Ride"
  var stride=.011 if mount else (.009 if a.motion=="Sprint" else .006)
  if d.length()<stride:continue
  var dir=d.normalized()
  var side=feet.get(a,1.)
  for j in mini(5,int(d.length()/stride)):
   prev[a]+=dir*stride
   side=-side
   var at=prev[a]+dir.orthogonal()*side*(.0021 if mount else .00105)
   stamps.append([at,dir.angle(),decay,mount])
   if stamps.size()>384:stamps.pop_front()
   dirty=true
  feet[a]=side
 var center=world.focus.snapped(Vector2(.06,.06))
 if center!=origin:
  origin=center
  dirty=true
 if dirty or (stamps and decay-last_draw>.034):
  last_draw=decay
  world.mat.set_shader_parameter("traces",not stamps.is_empty())
  world.mat.set_shader_parameter("track_origin",origin)
  buffer.render_target_update_mode=SubViewport.UPDATE_ONCE
  queue_redraw()
func _draw():
 for mark in stamps:
  var pt=(mark[0]-origin)*(RES/AREA)+Vector2(512,512)
  if pt.x<0 or pt.y<0 or pt.x>1024 or pt.y>1024:continue
  draw_set_transform(pt,mark[1])
  var color=Color(1,1,1,clampf(1.-(decay-mark[2]),0,1))
  if mark[3]:draw_arc(Vector2.ZERO,1.72,-2.22,2.22,10,color,1.35,true)
  else:
   draw_rect(Rect2(-3,-1.25,2,2.5),color)
   draw_rect(Rect2(.01,-1.33,1.77,2.66),color)
   draw_circle(Vector2(1.78,0),1.39,color,true,-1,true)
 draw_set_transform(Vector2.ZERO)
