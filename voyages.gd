extends Node3D
var fleet=[]
var units
const BOARD=13.
const WALK=10.
const GAP=3.25
const CREW=7
var landings=0
func setup(parties):
 units=parties
 var f=FileAccess.open("res://lanes.bin",FileAccess.READ)
 while f.get_position()<f.get_length():
  var a=Vector2(f.get_16(),f.get_16())
  var b=Vector2(f.get_16(),f.get_16())
  var vessel=units.models.mesh(self,"Wayfarer")
  var deck=[]
  for j in CREW:
   deck.append(units.models.actor(self,units.models.PEOPLE[j%4]))
  var boat={"a":a,"b":b,"ship":vessel,"crew":deck,"time":fleet.size()*8.,"duration":(a.distance_to(b)-2*GAP)/4.3,"pos":a,"landed":0}
  var ramp=MeshInstance3D.new()
  ramp.mesh=BoxMesh.new()
  var wood=StandardMaterial3D.new()
  wood.albedo_color=Color("ae7944")
  ramp.material_override=wood
  add_child(ramp)
  boat.ramp=ramp
  fleet.append(boat)
  advance_ship(boat,0.)
func advance_ship(b,dt):
 b.time+=dt
 var finish=BOARD+b.duration+WALK+5.
 if b.time>=finish:
  b.time-=finish
  var prev=b.a
  b.a=b.b
  b.b=prev
  b.landed=0
  b.crew.reverse()
  landings+=1
 var dir=b.a.direction_to(b.b)
 var right=Vector2(-dir.y,dir.x)
 var src=b.a+dir*GAP
 var dst=b.b-dir*GAP
 var journey=clampf((b.time-BOARD)/b.duration,0.,1.)
 var center=src.lerp(dst,journey)
 b.pos=center
 var bob=.052*sin(2.4*b.time)
 b.ship.position=Vector3(center.x,bob,center.y)
 b.ship.rotation=Vector3(.013*sin(b.time*2.),atan2(dir.x,dir.y),.031*sin(1.7*b.time))
 var port=b.a if journey==0 else b.b
 var sign_dir=1. if journey==0. else -1.
 var end=port+dir*sign_dir*2.35
 var foot=Vector3(port.x,units.ground(port)+.05,port.y)
 var top=Vector3(end.x,1.08+bob,end.y)
 b.ramp.position=(foot+top)*.5
 b.ramp.look_at(top)
 b.ramp.scale=Vector3(.51,.092,foot.distance_to(top))
 for j in CREW:
  var actor=b.crew[j]
  var seat=center+right*(.39 if j%2 else -.39)+dir*(1.12-.72*floorf(j*.5))
  var pt=seat
  var height=.77+bob
  var walk=0.
  var arrive=b.time-BOARD-b.duration-.72*j
  var embark=b.time-.72*j
  if journey==0. and embark<7.:
   var progress=clampf(embark/5.,0.,1.)
   var shore=b.a-dir*(2.24+.76*j)*(1.-progress)
   var ramp_t=smoothstep(5.,6.15,embark)
   var deck_t=smoothstep(6.15,7.,embark)
   pt=shore.lerp(end,ramp_t).lerp(seat,deck_t)
   height=lerpf(lerpf(units.ground(shore),top.y,ramp_t),height,deck_t)
   walk=.44 if embark>0. else 0.
  elif journey>=1. and arrive>0.:
   var shore=b.b+dir*(6.8-.76*j)*clampf((arrive-2.)/(6.8-.76*j),0.,1.)
   var deck_t=smoothstep(0.,.85,arrive)
   var ramp_t=smoothstep(.85,2.,arrive)
   pt=seat.lerp(end,deck_t).lerp(shore,ramp_t)
   height=lerpf(lerpf(height,top.y,deck_t),units.ground(shore),ramp_t)
   if arrive>2.:b.landed=maxi(b.landed,j+1)
   walk=.44 if arrive<8.8-.76*j else 0.
  actor.position=Vector3(pt.x,height,pt.y)
  actor.rotation.y=atan2(dir.x,dir.y)
  actor.scale=Vector3.ONE*units.size_factor
  units.models.walk(actor,b.time*8.+j,walk)
func tick(dt,focus,span):
 for b in fleet:
  advance_ship(b,dt)
  var near=b.pos.distance_to(focus)<span+18.
  b.ship.visible=near and span<850.
  b.ramp.visible=near and span<105. and (b.time<BOARD or b.time>=BOARD+b.duration)
  b.ship.scale=Vector3.ONE*clampf(span/108.,1.,3.8)
  for actor in b.crew:
   actor.visible=near and span<105.
   if actor.visible:units.models.detail(actor,units.size_factor*get_viewport().size.x/maxf(span,1.))
