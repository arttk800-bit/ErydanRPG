extends SceneTree
func _initialize():call_deferred("test")
func test():
 var w=load("res://main.tscn").instantiate()
 root.add_child(w)
 await process_frame
 await process_frame
 var c=w.climate
 var v=w.link.valley
 var o=w.options
 var s=w.weather
 o.values.lens=2
 o.values.style=1
 o.values.prints=2
 o.values.effects=1
 o.values.season=4
 o.values.weather=3
 o.values.snow=1
 o.apply()
 w.sync_view(.1)
 for h in v.huts:assert(c.shelter(h.p).r>.1)
 for shop in v.shops:assert(c.shelter(v.spot(shop.center)).r>.1)
 for i in 80:
  s.step(.25)
  c.step(.25)
 w.trails.step(.2)
 assert(c.drops.visible and w.trails.detail.visible and s.cover>.2 and s.cover<1.)
 assert(not w.flora.growing and v.huts[0].roof.material_overlay!=null)
 var player=v.people[0]
 player.position.x+=.014
 w.trails.step(.2)
 assert(w.trails.stamps.size()>0)
 o.values.prints=0
 w.trails.step(.2)
 assert(not w.trails.detail.visible and w.trails.stamps.is_empty())
 print("Snow and shelter OK ",s.cover)
 s.season=1
 s.mode=2
 for i in 120:
  s.step(.25)
  c.step(.25)
 assert(w.flora.growing and c.growth>.9 and c.wetness>.4)
 w.link.shown[w.link.mine]=v.huts[0].p
 for i in 50:c.step(.25)
 assert(c.wetness==0.)
 s.season=3
 s.mode=1
 for i in 44:
  s.step(.25)
  c.step(.25)
 assert(c.leaves.visible and not c.drops.visible)
 print("Seasons OK ",c.growth)
 o.toggle()
 for i in [4,5]:
  o.show_page(i)
  await process_frame
  await process_frame
  print("page ",i," minimum ",o.panel.get_combined_minimum_size())
 quit()
