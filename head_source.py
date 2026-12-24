"""Run in the Eirdan-Bodies scene. Base and targets from MakeHuman hm08, CC0."""
import bpy,bmesh,json
from pathlib import Path
out=[]
for j in range(2):
 obj=next(o for o in bpy.context.scene.objects if o.name.startswith('0'+str(j+1)))
 bm=bmesh.new()
 bm.from_object(obj,bpy.context.evaluated_depsgraph_get())
 bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<[1.525,1.435][j]],context='VERTS')
 # discard internal oral cavity
 parts=[]
 todo=set(bm.verts)
 while todo:
  stack=[todo.pop()];part=set(stack)
  while stack:
   v=stack.pop()
   for e in v.link_edges:
    u=e.other_vert(v)
    if u in todo:todo.remove(u);stack.append(u);part.add(u)
  parts.append(part)
 keep=max(parts,key=len)
 bmesh.ops.delete(bm,geom=[v for v in bm.verts if v not in keep],context='VERTS')
 mesh=bpy.data.meshes.new('head');bm.to_mesh(mesh)
 o=bpy.data.objects.new('head',mesh);bpy.context.scene.collection.objects.link(o)
 mod=o.modifiers.new('simplify','DECIMATE');mod.ratio=min(1.,1050/len(mesh.polygons))
 bpy.context.view_layer.update()
 mesh=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
 out.append([[[round(x,5) for x in v.co] for v in mesh.vertices],[list(f.vertices) for f in mesh.polygons],list(obj.children[0].location)])
Path(__file__).with_name('heads.json').write_text(json.dumps(out,separators=(',',':')))
