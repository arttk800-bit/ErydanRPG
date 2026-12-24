extends SceneTree
func _initialize():
 call_deferred("test")
func test():
 var world=load("res://main.tscn").instantiate()
 world.play_campaign=false
 root.add_child(world)
 var patrols=world.parties
 var count=0
 var lowest=100.
 assert(patrols.fauna.size()==10)
 for band in patrols.fauna:
  var n=ceili(band.length/.1)
  for i in n:
   var p=patrols.sample_at(band,i*band.length/n)
   assert(patrols.nav.kind(p)==1)
   lowest=minf(lowest,world.flora.height(p))
   count+=1
  assert(patrols.sample_at(band,band.length-.01).distance_to(patrols.sample_at(band,.01))<.04)
 assert(lowest>.12)
 for clock in [8.,12.,16.,22.]:
  world.light_at(clock)
  patrols.advance(1.,world.focus,29.)
  assert(patrols.bands[0].batch.multimesh.visible_instance_count==100)
  assert(patrols.bands[1].batch.multimesh.visible_instance_count==100)
  assert(patrols.bands[1].light.visible==(clock==22.))
  assert(not world.sky.shadow_enabled and world.parties.shadows)
 patrols.advance(1.,world.focus,500.)
 for b in patrols.bands:assert(b.node==null)
 print("PATROLS OK ",count," samples, min height ",lowest)
 quit()
