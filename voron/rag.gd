extends SubViewport
# Separate metre-scale physics space for a map with 100 metres per scene unit.
var sk
var bodies={}
var limits={}
var offsets={}
var floor_body
func begin(skeleton):
 sk=skeleton
 own_world_3d=true
 render_target_update_mode=SubViewport.UPDATE_DISABLED
 floor_body=StaticBody3D.new()
 add_child(floor_body)
 floor_body.position.y=-.1
 shape(floor_body,Vector3(80,.2,80))
 part("pelvis","spine_02","",.245,.18,15.,Vector3.ZERO,Vector3.ZERO)
 part("spine_02","neck_01","pelvis",.27,.19,24.,Vector3(-22,-18,-20),Vector3(32,18,20))
 part("Head",Vector3(0,.18,.02),"spine_02",.17,.19,5.,Vector3(-35,-40,-28),Vector3(35,40,28))
 for sd in ["_l","_r"]:
  part("upperarm"+sd,"lowerarm"+sd,"spine_02",.09,.09,2.3,Vector3(-110,-60,-90),Vector3(50,60,90))
  part("lowerarm"+sd,"hand"+sd,"upperarm"+sd,.077,.076,1.5,Vector3(-135,-15,-10),Vector3(6,15,10))
  part("hand"+sd,Vector3(0,-.13,.025),"lowerarm"+sd,.055,.08,.5,Vector3(-50,-25,-20),Vector3(50,25,20))
  part("thigh"+sd,"calf"+sd,"pelvis",.136,.136,7.4,Vector3(-110,-40,-35),Vector3(25,40,35))
  part("calf"+sd,"foot"+sd,"thigh"+sd,.1,.1,3.5,Vector3(-4,-6,-5),Vector3(130,6,5))
  part("foot"+sd,Vector3(0,-.036,.145),"calf"+sd,.102,.08,1.,Vector3(-30,-16,-12),Vector3(42,16,12))
 await get_tree().physics_frame
 await get_tree().physics_frame
 if is_queued_for_deletion():return
 bodies["spine_02"].apply_central_impulse(Vector3(randf_range(-7,7),0,18))
func shape(o,dims):
 var col=CollisionShape3D.new()
 col.shape=BoxShape3D.new()
 col.shape.size=dims
 o.add_child(col)
func part(n,dest,parent,w,h,mass,lo,hi):
 var pose=sk.get_bone_global_pose(sk.find_bone(n))
 var a=pose.origin
 var b=a+dest if dest is Vector3 else sk.get_bone_global_pose(sk.find_bone(dest)).origin
 var obj=RigidBody3D.new()
 obj.mass=mass
 obj.angular_damp=1.8
 obj.linear_damp=.14
 obj.position=(a+b)*.5
 obj.basis=Basis(Quaternion(Vector3.BACK,(b-a).normalized()))
 add_child(obj)
 shape(obj,Vector3(w,h,a.distance_to(b)*.9))
 bodies[n]=obj
 offsets[n]=obj.transform.affine_inverse()*pose
 if parent=="" :return
 if n.begins_with("calf") or n.begins_with("lowerarm"):
  var limb=(a-sk.get_bone_global_pose(sk.find_bone(parent)).origin).normalized()
  var distal=(b-a).normalized()
  var axis=limb.cross(distal)
  if axis.length_squared()<.001:axis=Vector3.RIGHT if n.begins_with("calf") else Vector3.LEFT
  axis=axis.normalized()
  var hinge=HingeJoint3D.new()
  add_child(hinge)
  hinge.transform=Transform3D(Basis(Quaternion(Vector3.BACK,axis)),a)
  hinge.node_a=hinge.get_path_to(bodies[parent])
  hinge.node_b=hinge.get_path_to(obj)
  var start=limb.angle_to(distal)
  var upper=sk.get_bone_global_pose(sk.find_bone(parent)).basis.orthonormalized()
  var local_axis=upper.inverse()*axis
  var neutral=Basis(local_axis,-start)*upper.inverse()*pose.basis.orthonormalized()
  limits[n]=[local_axis,neutral,deg_to_rad(133 if n.begins_with("calf") else 142),parent]
  hinge.set_param(HingeJoint3D.PARAM_LIMIT_LOWER,-start+.028)
  hinge.set_param(HingeJoint3D.PARAM_LIMIT_UPPER,deg_to_rad(133 if n.begins_with("calf") else 142)-start)
  hinge.set_flag(HingeJoint3D.FLAG_USE_LIMIT,true)
  return
 var joint=Generic6DOFJoint3D.new()
 add_child(joint)
 joint.position=a
 joint.node_a=joint.get_path_to(bodies[parent])
 joint.node_b=joint.get_path_to(obj)
 for k in 3:
  var axis=["x","y","z"][k]
  joint.set("linear_limit_"+axis+"/enabled",true)
  joint.set("linear_limit_"+axis+"/upper_distance",0.)
  joint.set("linear_limit_"+axis+"/lower_distance",0.)
  joint.set("angular_limit_"+axis+"/enabled",true)
  joint.set("angular_limit_"+axis+"/lower_angle",deg_to_rad(lo[k]))
  joint.set("angular_limit_"+axis+"/upper_angle",deg_to_rad(hi[k]))
func _process(_dt):
 if is_queued_for_deletion():return
 for n in bodies:
  var i=sk.find_bone(n)
  var p=sk.get_bone_parent(i)
  var t=sk.get_bone_global_pose(p).affine_inverse()*bodies[n].transform*offsets[n]
  if limits.has(n):
   var data=limits[n]
   var upper=(bodies[data[3]].transform*offsets[data[3]]).basis.orthonormalized()
   var joint=upper.inverse()*(bodies[n].transform*offsets[n]).basis.orthonormalized()
   var q=(joint*data[1].inverse()).get_rotation_quaternion()
   var angle=wrapf(2.*atan2(Vector3(q.x,q.y,q.z).dot(data[0]),q.w),-PI,PI)
   t.basis=Basis(data[0],clampf(angle,.035,data[2]))*data[1]
  sk.set_bone_pose_rotation(i,t.basis.orthonormalized().get_rotation_quaternion())
  if n=="pelvis":sk.set_bone_pose_position(i,t.origin)
