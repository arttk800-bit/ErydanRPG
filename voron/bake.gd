extends SceneTree
func _initialize():
 var f=load("res://flora.gd").new()
 f.field=Image.create_from_data(1536,1024,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://world.bin"))
 f.sampler.field=f.field
 f.atlas.bake(f)
 f.free()
 quit()
