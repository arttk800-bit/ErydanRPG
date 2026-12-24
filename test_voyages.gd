extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 s.play_campaign=false
 root.add_child(s)
 var p=s.parties
 var v=s.voyages
 assert(p.models.shapes.size()==55 and v.fleet.size()==3)
 for ship in v.fleet:
  ship.time=0.
  var h=ship.a
  for i in 200:
   v.advance_ship(ship,.25)
   assert(p.flora.height(ship.pos)<0.)
   if ship.landed>0 and ship.landed<7:assert(ship.pos.distance_to(ship.b)<3.3)
   if ship.landed==7:break
  assert(ship.landed==7)
  for actor in ship.crew:
   assert(actor.position.y>0.)
  for i in 45:v.advance_ship(ship,.25)
  assert(ship.b==h)
 p.advance(.01,s.focus,s.span)
 var b=p.bands[1]
 var pos=s.camera.unproject_position(b.flag.position+Vector3.UP*b.flag.scale.y)
 s.options.select_at(pos*root.get_visible_rect().size/Vector2(s.vp.size))
 assert(s.options.selected==b)
 var at=b.distance
 s.options.issue("Держать")
 p.advance(.2,s.focus,s.span)
 assert(b.order=="Держать" and b.distance==at)
 s.options.issue("Авто")
 p.advance(.3,s.focus,s.span)
 assert(b.distance>at)
 print("VOYAGES AND ORDERS OK")
 quit()
