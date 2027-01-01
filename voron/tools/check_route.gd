extends SceneTree
# Run in a disposable XDG_DATA_HOME. Synthetic samples verify timing, not GPU speed.
func _initialize():call_deferred("run")
func run():
 if FileAccess.file_exists("user://benchmark.txt"):
  quit(1)
  return
 var w=load("res://main.tscn").instantiate()
 root.add_child(w)
 await process_frame
 await process_frame
 var o=w.options
 var b=o.bench
 var l=w.link
 o.values.prints=2
 o.values.style=1
 o.values.blocks=1
 o.values.meadow=6
 o.values.distance=11
 o.values.shrubs=5
 o.values.stones=5
 o.apply()
 assert(w.vp.size.y==266)
 o.toggle()
 o.show_page(5)
 await process_frame
 print("Panel ",o.panel.get_combined_minimum_size())
 var old=[l.pos.duplicate(),l.shown.duplicate(),l.rider.duplicate(),o.values.duplicate(),w.weather.cover,w.hour,w.follow.pitch]
 o.set_process(false)
 b.route_start()
 assert(b.touring)
 var base=b.begins
 b.tick(base-100000)
 for j in 121:
  b.tick(base+500000*j)
  if j%20==1:print("zone ",b.zone," ",w.panorama," tracks ",w.trails.stamps.size()," actor ",l.shown[l.mine])
  if j%2==0 and j<120:await process_frame
 assert(not b.running and not b.touring and l.is_processing())
 assert(old==[l.pos,l.shown,l.rider,o.values,w.weather.cover,w.hour,w.follow.pitch])
 for k in 6:
  assert(b.stages[k].size()==20)
  assert(b.ZONES[k] in b.last_report)
 print(b.last_report.left(520))
 assert(FileAccess.get_file_as_string(b.CSV).strip_edges().split("\n").size()==121)
 b.route_start()
 b.tick(b.begins)
 b.tick(b.begins+43000000)
 b.cancel()
 assert(old==[l.pos,l.shown,l.rider,o.values,w.weather.cover,w.hour,w.follow.pitch])
 assert(l.visible and l.is_processing())
 print("ROUTE OK")
 quit()
