extends SceneTree
func _initialize():call_deferred("test")
func test():
 var s=load("res://main.tscn").instantiate()
 root.add_child(s)
 var w=s.weather
 var p=s.parties
 var distant=Vector2(768,512)
 var water=FileAccess.get_file_as_bytes("res://fresh.bin")
 assert(p.crossings.size()==11)
 for link in p.crossings:
  var across=false
  for i in int(link.length)+1:
   var pt=p.sample_at(link,i)
   if p.flora.height(pt)<0.:
    assert(water[roundi(pt.y)*1536+roundi(pt.x)]==255)
    across=true
   assert(p.ground(pt)>=0.)
  assert(across)
 w.mode=0
 w.season=4
 var fighting=false
 for i in 124:
  w.step(.2)
  p.advance(.2,distant,900.)
  if not p.encounters.is_empty():fighting=true
  if i<90:assert(not p.on_ice())
 assert(fighting and p.wins>0 and w.cover>.9 and p.on_ice())
 w.season=1
 for i in 450:
  w.step(.2)
  p.advance(.2,distant,900.)
  if p.on_ice():assert(w.ice>=.93)
 assert(not p.on_ice() and p.passes==11 and w.ice==0 and w.cover==0)
 w.season=0
 w.clock=0.
 var seen={}
 for i in 2400:
  w.step(.2)
  p.advance(.2,distant,900.)
  seen[w.active]=true
 assert(seen.size()==4 and p.wins>13)
 print("SEASONS OK, battles ",p.wins,", crossings ",p.passes)
 quit()
