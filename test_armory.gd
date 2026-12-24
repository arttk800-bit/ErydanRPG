extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 root.add_child(s)
 var p=s.parties
 var o=s.options
 assert(p.roster.size()==63)
 for name in p.models.PEOPLE:
  var actor=p.models.actor(p,name)
  var prev=10000
  for h in [100.,40.,9.]:
   p.models.detail(actor,h)
   var total=0
   for piece in [actor,actor.get_child(0),actor.get_child(1)]:
    total+=piece.mesh.get_faces().size()/3
   print(name," ",h,"px ",total)
   assert(total>300 and total<prev*.7)
   prev=total
  p.models.detail(actor,21.)
  assert(actor.get_meta("lod")==2)
  p.models.detail(actor,24.)
  assert(actor.get_meta("lod")==1)
  actor.free()
 p.configure(50,13)
 for j in 35:p.advance(.2,s.focus,29.)
 assert(p.encounters.size()>0)
 p.configure(0,0)
 assert(p.encounters.is_empty())
 for b in p.roster:assert(not b.enabled and not b.fighting and b.node==null)
 for n in [1,3,15,37,62,63]:
  o.values.limit=mini(n,50)
  o.values.enemies=maxi(n-50,0)
  o.apply()
  p.advance(.2,s.focus,29.)
  assert(p.roster.filter(func(b):return b.enabled).size()==n)
 o.show_page(2)
 o.limit_slider.value=17
 assert(p.limit==17+13)
 o.limit_slider.value=50
 o.show_page(0)
 o.values.pixelated=0
 o.apply()
 assert(s.vp.size==s.get_window().size)
 o.adjust("pixelated",1)
 assert(s.vp.size.y==s.pixels and o.labels.has("pixels"))
 o.values.scale=3
 o.apply()
 s.visit(5)
 p.advance(.01,s.focus,s.span)
 assert(p.bands[0].actors[0].get_meta("lod")==0)
 print("ARMORY, LIMIT, RENDER OK")
 quit()
