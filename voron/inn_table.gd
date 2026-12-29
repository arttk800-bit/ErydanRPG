extends Node3D
# Dimensions in metres, including the two rows of stools.
const TOP=.79
const S = Vector3(1.51,TOP/.548849,2.38)
const OFFSET=Vector2(0,-1.9)
const SEAT=Vector2(0,1.54)
static func wood():
 var desk=preload("res://gear/table.glb").instantiate()
 desk.scale=S
 var surface=MeshInstance3D.new()
 surface.mesh=PlaneMesh.new()
 surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 surface.mesh.size=Vector2(1.775,.64)
 surface.position.y=.553
 var oak=StandardMaterial3D.new()
 oak.albedo_texture=preload("res://gear/oak_board.webp")
 oak.roughness=.91
 surface.material_override=oak
 desk.add_child(surface)
 return desk
func setup():
 add_child(wood())
 var mug=preload("res://gear/jug.glb").instantiate()
 add_child(mug)
 mug.position=Vector3(1.11,TOP,-.51)
 for side in [-1,1]:
  for x in [-.93,0.,.93]:

   var stool=wood()
   add_child(stool)
   stool.position=Vector3(x,0,side*1.17)
   stool.scale=Vector3(.245,.85,.65)
   for i in 2:card(Vector3(x+.096*i,TOP+.012+i*.001,side*.50),side*(.23*i-.09),52)
 for i in 4:card(Vector3(.17*i-.25,TOP+.011,0),.035*i,[24,10,38,15][i])
 for i in 5:card(Vector3(-1.08,TOP+.012+i*.005,0),.08*i,52)
func card(p,angle,id):
 var o=MeshInstance3D.new()
 o.mesh=PlaneMesh.new()
 o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 o.mesh.size=Vector2(.133,.187)
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=load("res://faces/"+str(id)+".svg")
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
 o.material_override=mat
 o.position=p
 o.rotation.y=angle
 add_child(o)
