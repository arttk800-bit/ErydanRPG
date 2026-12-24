extends SceneTree
# Encode crown cover, deciduous colour and exposed rocks at 2 samples/unit.
func _initialize():
 var f=preload("res://flora.gd").new()
 f.field=Image.create_from_data(1536,1024,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://world.bin"))
 var atlas=Image.create(3072,2048,false,Image.FORMAT_RGBA8)
 atlas.fill(Color(0,0,0,0))
 for y in 64:
  for x in 96:
   var groups=f.scatter(Vector2i(x,y),162)
   for k in range(9,-1,-1):
    for tr in groups[k]:
     var radius=tr.basis.x.length()*(1.9 if k<7 else 2.2)
     if radius<.65:continue
     var center=Vector2(tr.origin.x,tr.origin.z)*2.
     var tint=Color(["253e33","304534","394d34","ab6428","797033","9c4426","465632","656461","716c60","45484a"][k])
     var size=ceili(radius)
     for j in range(-size,size+1):
      for i in range(-size,size+1):
       var q=Vector2i(center)+Vector2i(i,j)
       if q.x<0 or q.y<0 or q.x>=3072 or q.y>=2048:continue
       var delta=(Vector2(q)+Vector2(.5,.5)-center)/radius
       var opacity=clampf((1.-delta.length())*3.,0.,1.)
       if opacity<=0.:continue
       var col=tint*(.85-.24*delta.x+.16*delta.y)*opacity
       col.a=opacity
       if atlas.get_pixelv(q).a<opacity:atlas.set_pixelv(q,col)
 var file=FileAccess.open("res://canopy.bin",FileAccess.WRITE)
 file.store_buffer(atlas.get_data())
 file.close()
 f.free()
 print("Canopy complete")
 quit()
