extends SkeletonModifier3D
# Additive stroke on the live rig. The rest hierarchy and weapon sockets stay intact.
var mix_in=0.
var phase=0.
var bones={}
func bend(sk,key,axis,angle):
 if not bones.has(key):bones[key]=sk.find_bone(key)
 var id=bones[key]
 if id<0:return
 var parent=sk.get_bone_parent(id)
 var local=sk.get_bone_global_pose(parent).basis.orthonormalized().transposed()*axis
 sk.set_bone_pose_rotation(id,Quaternion(local.normalized(),angle*mix_in)*sk.get_bone_pose_rotation(id))
func _process_modification():
 if mix_in<.001:return
 var sk=get_skeleton()
 if not sk:return
 for side in [-1.,1.]:
  var end="_l" if side>0. else "_r"
  var t=phase+(PI if side<0. else 0.)
  bend(sk,"upperarm"+end,Vector3.BACK,side*(.56+.22*cos(t)))
  bend(sk,"upperarm"+end,Vector3.RIGHT,-1.47+1.33*sin(t))
  bend(sk,"lowerarm"+end,Vector3.RIGHT,-.39-.3*cos(t))
  bend(sk,"thigh"+end,Vector3.RIGHT,.32*sin(t*3.))
  bend(sk,"calf"+end,Vector3.RIGHT,.22+.18*sin(t*3.-1.))
 bend(sk,"neck_01",Vector3.RIGHT,-.58)
