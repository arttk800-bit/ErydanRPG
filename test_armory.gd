extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 s.play_campaign=false
 root.add_child(s)
 var p=s.parties
 var o=s.options
 assert(p.roster.size()==6)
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
 p.reset(1,1,1000)
 p.display_cap=1000
 p.advance(.01,s.focus,61.)
 assert(p.bands[0].batch.multimesh.visible_instance_count==1000)
 p.reset(3,3,100)
 o.show_page(0)
 o.apply()
 assert(s.vp.size.y==356 and not o.labels.has("pixels"))
 o.values.scale=3
 o.apply()
 s.visit(5)
 p.advance(.01,s.focus,s.span)
 assert(p.bands[0].batch.multimesh.visible_instance_count>0)
 print("ARMORY, LIMIT, RENDER OK")
 quit()
