extends RefCounted
# Per-species instance pools. The near and far batches overlap in the fade band.
var sets=[]
var variants=[]
# Both near and middle trees keep the same roots, visibility bins and fade
# bands. The alternate GLBs carry their own UVs and embedded branch alpha.
func prepare_stands():
 var timber={"Spire":preload("res://wood/Pine_4.res"),"Fir":preload("res://wood/Pine_2.res"),"Dry":preload("res://wood/DeadTree_2.res")}
 var distant=preload("res://wood/grove.glb").instantiate()
 for group in sets:
  var k=group[0]
  if k is String and k=="Dry":
   var snag=timber.Dry.duplicate()
   var bark=group[2].mesh.surface_get_material(0).duplicate()
   bark.set_shader_parameter("bark",snag.surface_get_material(0).albedo_texture)
   bark.set_shader_parameter("foliage",false)
   snag.surface_set_material(0,bark)
   far_mats.append(bark)
   variants.append([group[2],group[2].mesh,snag])
   continue
  if k not in ["Spire","Fir","Young","BedYoung"]:continue
  var species="Spire" if k=="Spire" else "Fir"
  for slot in [2,3]:
   var mm=group[slot]
   if not mm:continue
   var source=mm.mesh
   var alternate=(timber[species] if slot==2 else distant.get_node(k).mesh).duplicate()
   for surface in alternate.get_surface_count():
    var material=alternate.surface_get_material(surface)
    var copy=source.surface_get_material(0).duplicate()
    var crown=slot==3 or surface==1
    copy.set_shader_parameter("painted",true)
    copy.set_shader_parameter("cutout",crown)
    copy.set_shader_parameter("albedo",material.albedo_texture)
    alternate.surface_set_material(surface,copy)
    far_mats.append(copy)
    if group[3]:lod_materials.append(copy)
   variants.append([mm,source,alternate])
 distant.free()

func outfit(on):
 for v in variants:
  var mesh=v[2] if on else v[1]
  if v[0].mesh!=mesh:v[0].mesh=mesh
 last=Vector3.INF

var horizon={}
var last_focus=Vector2.INF
# Bin on the east-west route. Margin keeps the full camera cone and shadow casters.
func bins(items):
 var zones={}
 for t in items:
  var id=floori(t.origin.x*4.)
  if not zones.has(id):zones[id]=[]
  zones[id].append(t)
 return zones
var last=Vector3.INF
var turn=INF
var zoom=INF
var perspective=true
var was_real=false
var previous_grass=-1
var was_growing=true
var ranges=-1
var last_tilt=INF
var far_mats=[]
var lod_materials=[]
var last_range=-1.
var last_detail=-1.
func pool(parent,mesh,count,shadow):
 var node=MultiMeshInstance3D.new()
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=mesh
 mm.instance_count=count
 mm.visible_instance_count=0
 node.multimesh=mm
 if not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 return mm
func setup(parent,woods,trees,beds,plants):
 var kit=preload("res://wood/range.glb").instantiate()
 for i in woods.size():
  var name=["pine","spruce","birch","oak","boulder","crag","stump"][i]
  var low=kit.get_node(name).mesh
  var mat=woods[i].surface_get_material(0)
  if i<4:
   mat=mat.duplicate()
   mat.set_shader_parameter("distant",true)
   far_mats.append(mat)
  low.surface_set_material(0,mat)
  var items=trees[i]
  sets.append([i,bins(items),pool(parent,woods[i],items.size(),true),pool(parent,low,items.size(),false)])
 kit.free()
 for k in beds:
  var close_mesh=plants.get(k+"Near",plants[k])
  var proxy=null
  if plants.has(k+"Near"):
   # The young fir and low boughs share the source mesh. Only mature trees
   # participate in the complementary near/far transition.
   var distant=plants[k].duplicate()
   for i in distant.get_surface_count():
    var m=distant.surface_get_material(i).duplicate()
    m.set_shader_parameter("lod_role",1.)
    distant.surface_set_material(i,m)
    far_mats.append(m)
    lod_materials.append(m)
    var near_mat=close_mesh.surface_get_material(i)
    near_mat.set_shader_parameter("lod_role",-1.)
    lod_materials.append(near_mat)
   proxy=pool(parent,distant,beds[k].size(),false)
   # Reuse the lightweight pine already included in range.glb.
   var pine=sets[0][3].mesh.duplicate()
   var fade_mat=pine.surface_get_material(0).duplicate()
   fade_mat.set_shader_parameter("outer",true)
   pine.surface_set_material(0,fade_mat)
   far_mats.append(fade_mat)
   var box=pine.get_aabb()
   var target=distant.get_aabb()
   var sc=target.size/box.size
   var fit=Transform3D(Basis.from_scale(sc),target.get_center()-box.get_center()*sc)
   horizon[k]=[pool(parent,pine,beds[k].size(),false),fit]
  sets.append([k,bins(beds[k]),pool(parent,close_mesh,beds[k].size(),k in ["Snag","Brush","Spire","Fir","Dry","Young","Bough","BedYoung","BedMoss","Log"]),proxy])
 prepare_stands()
func refresh(w):
 var cam=w.camera
 var pos=cam.position
 var yaw=w.view_yaw
 var span=w.span
 var lens=cam.projection==Camera3D.PROJECTION_PERSPECTIVE
 var grass=w.flora.grass
 var opts=w.options.values
 var stone=w.options.factor("stones")
 var shrubs=w.options.factor("shrubs")
 var key=w.options.number("stones")*1000+w.options.number("shrubs")
 var tilt=cam.rotation.x
 var real_forest=w.options.enabled("cascade")
 var ui=w.options
 var shape=ui.factor("tree_shape")
 var lean=ui.factor("tilt")
 var tree_scale=w.flora.size_tree
 var tree_end=ui.factor("trees_end")
 var stone_scale=Vector3.ONE*ui.factor("rock_size")
 var plant_scale=Vector3.ONE*ui.factor("plant_size")
 var detail=ui.factor("tree_lod") if lens else (.36 if real_forest else .16)
 detail=minf(detail,minf(tree_end,w.reach)-.065)
 if detail!=last_detail:
  for m in lod_materials:m.set_shader_parameter("lod_center",detail)
 if last_detail==detail and absf(last_range-w.reach)<.012 and real_forest==was_real and last_focus.distance_squared_to(w.focus)<.000016 and last.distance_squared_to(pos)<.000049 and absf(yaw-turn)<.044 and absf(zoom-span)<.005 and perspective==lens and grass==previous_grass and was_growing==w.flora.growing and key==ranges and absf(tilt-last_tilt)<.035:return
 last_detail=detail
 last_range=w.reach
 last_focus=w.focus
 last=pos
 turn=yaw
 zoom=span
 perspective=lens
 was_real=real_forest
 previous_grass=grass
 ranges=key
 was_growing=w.flora.growing
 last_tilt=tilt
 var center=w.focus
 var front=Vector2(-sin(yaw),-cos(yaw))
 var right=Vector2(-front.y,front.x)
 var origin=Vector2(pos.x,pos.z)
 var tanhalf=tan(deg_to_rad(cam.fov*.5))
 var eye_basis=cam.global_basis.transposed()
 var eye_offset=center-origin
 var eye_depth=eye_offset.dot(front)
 var ahead=w.reach+.085
 var west=floori((center.x-ahead-.14)*4.)
 var east=ceili((center.x+ahead+.14)*4.)
 for group in sets:
  var k=group[0]
  var close=group[2]
  var far=group[3]
  var density=1.
  if k is String and k.begins_with("Bed"):
   density=ui.factor("young" if k=="BedYoung" else "beds")
   k=k.trim_prefix("Bed")
  if k is String and k=="Bough":density=ui.factor("boughs")
  if density==0.:
   close.visible_instance_count=0
   continue
  var conifer=k is String and far!=null
  var tree=far!=null and not conifer and k<4
  var root_y=close.mesh.get_aabb().position.y if tree else 0.
  var low_y=far.mesh.get_aabb().position.y if tree else 0.
  var tall=conifer or (far==null and k in ["Dry","Snag","Bough"])
  var radius={"Bough":.56,"Spire":w.reach+.025,"Fir":w.reach+.025,"Tuft":.19,"Fern":.245,"Flowers":.21,"Brush":.35,"Cap":.134,"Leaf":.312,"Young":.56,"Moss":.39,"Stone":.39}.get(k,INF)
  if tree or tall or (k is String and k=="Young"):radius=minf(radius,tree_end)
  if k in ["Stone","Moss",4,5]:radius=stone
  if k in ["Leaf","Cap","Fern","Tuft","Flowers","Brush"]:radius=shrubs
  if not was_growing and k in ["Leaf","Cap","Fern","Tuft","Flowers","Brush"]:
   close.visible_instance_count=0
   continue
  var count=0
  var back=0
  var outer_count=0
  var cells=ceili(minf(radius,ahead)*4.)+1
  var column=floori(center.x*4.)
  for cell in range(maxi(west,column-cells),mini(east,column+cells+1)):
   if not group[1].has(cell):continue
   var items=group[1][cell]
   var limit=items.size()
   if far==null and not tall and k not in ["Log","Stone","Moss","Young"]:
    limit=roundi(limit*[0.,.32,.78,1.][grass])
   var margin=.14*maxf(1.,maxf(tree_scale.x,tree_scale.y)) if tree or tall else .056*maxf(1.,plant_scale.x)
   for i in limit:
    var t:Transform3D=items[i]
    if density<1. and fposmod(t.origin.x*74.73+t.origin.z*137.31,1.)>=density:continue
    var offset=Vector2(t.origin.x,t.origin.z)-center
    if absf(offset.x)>ahead+margin or absf(offset.y)>ahead+margin:continue
    var z=offset.dot(front)
    var radial=offset.length_squared()
    var width=(maxf(.0,z+eye_depth)*tanhalf if lens else span*.5)
    if radial>radius*radius:continue
    var near_shadow=(tree or tall or (k is String and k=="Young")) and radial<(.073 if real_forest else .027)
    if not near_shadow:
     if lens:
      # Camera-space depth includes the offset behind the rider and pitch.
      var eye=eye_basis*(t.origin-pos)
      var pad=margin+(.065 if tall or tree else .018)
      if eye.z>pad or absf(eye.x)>maxf(0.,-eye.z+pad)*tanhalf+pad:continue
     elif z>ahead or z< -span-margin or absf(offset.dot(right))>width+margin:continue
    if conifer and (shape>0. or lean>0.):
     # Existing collision centres stay put. Grouped mature firs have broader
     # crowns and irregular lean. Keep clear of the travelled corridor.
     var local=(Vector2(t.origin.x,t.origin.z)-Vector2(443.,456.))*100.
     var edge=absf(local.y-w.link.hunt.trail(local.x))
     var wide=1.+smoothstep(3.,7.,edge)*(.28+.14*sin(local.x*8.))
     var stand=smoothstep(118.,134.,local.x)*(1.-smoothstep(222.,238.,local.x))
     var mature=stand*(1.-smoothstep(5.,11.,edge))*(.5+.5*sin(local.x*4.8))
     wide*=1.+.54*mature
     # Allow direct light between the high crowns at the two bends.
     var gap=maxf(1.-smoothstep(2.,6.,absf(local.x-162.)),1.-smoothstep(2.,6.,absf(local.x-193.)))
     wide=lerpf(wide,.76,gap)
     t.basis=t.basis.scaled(Vector3(1.,1.+shape*.31*mature,1.))
     t.basis=t.basis.scaled(Vector3(lerpf(1.,wide,shape),1.,lerpf(1.,wide,shape)))
     t.basis=Basis(Vector3.BACK,lean*.056*sin(local.x*14.+local.y))*t.basis
    if conifer and ui.values.art==1:
     # Stable variation shared by all three representations of one tree.
     var grove=sin((t.origin.x-443.)*32.+(t.origin.z-456.)*47.)
     var spread=1.04+.15*grove
     t.basis=t.basis.scaled(Vector3(spread,.96-.105*grove,spread))
    if tree:t.origin.y+=t.basis.y.length()*root_y*(1.-tree_scale.y)
    if tree or tall or (k is String and k=="Young"):t.basis=t.basis.scaled(tree_scale)
    elif k in ["Stone",4,5]:t.basis=t.basis.scaled(stone_scale)
    elif k in ["Leaf","Cap","Fern","Tuft","Flowers","Brush","Moss"]:t.basis=t.basis.scaled(plant_scale)
    if conifer:
     # Leave a one metre guard band around the shader's 10 m blend.
     if radial<(detail+.06)*(detail+.06):
      close.set_instance_transform(count,t)
      count+=1
     if radial>1.0:
      horizon[k][0].set_instance_transform(outer_count,t*horizon[k][1])
      outer_count+=1
     if radial<1.38*1.38 and radial>(detail-.06)*(detail-.06):
      far.set_instance_transform(back,t)
      back+=1
    elif tree:
     if radial<.066:
      close.set_instance_transform(count,t)
      count+=1
     if radial>.0225:
      t.origin.y+=t.basis.y.length()*(root_y-low_y)
      far.set_instance_transform(back,t)
      back+=1
    elif far!=null and (radial>.0225 or t.basis.y.length_squared()<.000003):
     far.set_instance_transform(back,t)
     back+=1
    else:
     close.set_instance_transform(count,t)
     count+=1
  close.visible_instance_count=count
  if far!=null:far.visible_instance_count=back
  if conifer:horizon[k][0].visible_instance_count=outer_count
