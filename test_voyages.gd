extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 root.add_child(s)
 var p=s.parties
 var v=s.voyages
 assert(p.models.shapes.size()==31 and v.fleet.size()==3)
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
 s.options.stop_order()
 for i in 5:
  p.advance(.1,s.focus,s.span)
  assert(is_equal_approx(at,b.distance))
  s.options.formation_order()
  for actor in b.actors:
   assert(p.flora.height(Vector2(actor.position.x,actor.position.z))>.05)
 s.options.stop_order()
 p.advance(.1,s.focus,s.span)
 assert(b.distance>at)
 print("VOYAGES, FIGURES AND ORDERS OK")
 quit()
