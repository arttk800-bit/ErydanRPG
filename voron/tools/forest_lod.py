"""Run Blender 4.3 --background --python tools/forest_lod.py from project root."""
import bpy
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
for path in sorted(Path('wood').glob('Eirdan_*.glb')):
 bpy.ops.import_scene.gltf(filepath=str(path.resolve()))
 ob=next(o for o in bpy.context.selected_objects if o.type=='MESH')
 bpy.context.view_layer.objects.active=ob
 ob.name=path.stem.split('_')[1]
 ob.data.materials.clear()
 bpy.ops.object.mode_set(mode='EDIT')
 bpy.ops.mesh.select_all(action='SELECT')
 bpy.ops.mesh.remove_doubles(threshold=0.00005)
 bpy.ops.object.mode_set(mode='OBJECT')
 mod=ob.modifiers.new('Distant silhouette','DECIMATE')
 mod.ratio=min(.34, (395 if ob.name in ('oak','pine','spruce','birch') else 110)/len(ob.data.polygons))
 bpy.ops.object.modifier_apply(modifier=mod.name)
 print(ob.name,len(ob.data.polygons))
bpy.ops.export_scene.gltf(filepath=str(Path('wood/range.glb').resolve()),export_materials='NONE',export_yup=True)
