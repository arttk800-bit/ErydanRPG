extends SceneTree
# Reuse the exact deterministic transforms at all detail levels.
func _initialize():
 var flora=load("res://flora.gd").new()
 flora.field=Image.create_from_data(1536,1024,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://world.bin"))
 var f=FileAccess.open("res://obstacles.bin",FileAccess.WRITE)
 for y in 64:
  for x in 96:
   var groups=flora.scatter(Vector2i(x,y),162)
   for k in 10:
    for tr in groups[k]:
     var scale=tr.basis.x.length()
     if k>=7 and scale<.42:continue
     f.store_float(tr.origin.x)
     f.store_float(tr.origin.z)
     f.store_float(.24*scale+.19 if k<7 else scale*1.25+.17)
 print("Solid obstacles ",f.get_position()/12)
 f.close()
 flora.free()
 quit()
