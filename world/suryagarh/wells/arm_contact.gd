extends RefCounted
## Two-bone reach in the existing full skeleton; no body or clothing substitution.
static func aim(rig: Skeleton3D,bone: String,child: String,endpoint: Vector3) -> void:
 var index:=rig.find_bone(bone)
 var current:=rig.get_bone_global_pose(index)
 var child_position:=rig.get_bone_global_pose(rig.find_bone(child)).origin
 var desired:=Basis(Quaternion((child_position-current.origin).normalized(),(endpoint-current.origin).normalized()))*current.basis
 var parent:=rig.get_bone_parent(index)
 if parent>=0: desired=rig.get_bone_global_pose(parent).basis.inverse()*desired
 rig.set_bone_pose_rotation(index,desired.orthonormalized().get_rotation_quaternion()); rig.force_update_all_bone_transforms()
static func reach_wrist(rig: Skeleton3D,side: String,world_target: Vector3) -> void:
 var upper:="upperarm_"+side; var lower:="lowerarm_"+side; var hand:="hand_"+side
 var origin:=rig.get_bone_global_pose(rig.find_bone(upper)).origin
 var target:=rig.to_local(world_target)
 var a:=rig.get_bone_global_rest(rig.find_bone(upper)).origin.distance_to(rig.get_bone_global_rest(rig.find_bone(lower)).origin)
 var b:=rig.get_bone_global_rest(rig.find_bone(lower)).origin.distance_to(rig.get_bone_global_rest(rig.find_bone(hand)).origin)
 var direction: Vector3=(target-origin).normalized()
 var distance:=clampf(origin.distance_to(target),.001,a+b-.0001)
 var pole:=Vector3(.65 if side=="l" else -.65,-.7,-.1)
 pole=(pole-direction*pole.dot(direction)).normalized()
 var along: float=(a*a-b*b+distance*distance)/(2*distance)
 var elbow: Vector3=origin+direction*along+pole*sqrt(maxf(0,a*a-along*along))
 aim(rig,upper,lower,elbow); aim(rig,lower,hand,origin+direction*distance)

static func palm_offset(rig: Skeleton3D,side: String) -> Vector3:
 var hand:=rig.get_bone_global_rest(rig.find_bone("hand_"+side))
 var index:=rig.get_bone_global_rest(rig.find_bone("index_01_"+side)).origin
 var pinky:=rig.get_bone_global_rest(rig.find_bone("pinky_01_"+side)).origin
 var middle:=rig.get_bone_global_rest(rig.find_bone("middle_01_"+side)).origin
 var tip:=rig.get_bone_global_rest(rig.find_bone("middle_02_"+side)).origin
 var thumb:=rig.get_bone_global_rest(rig.find_bone("thumb_02_"+side)).origin
 var across: Vector3=(index-pinky).normalized()
 var forward: Vector3=(tip-middle).normalized()
 var normal:=across.cross(forward).normalized()
 if normal.dot(thumb-middle)<0: normal=-normal
 return hand.affine_inverse()*((index+pinky+middle)/3+normal*.023-forward*.005)
static func palm(rig: Skeleton3D,side: String) -> Vector3:
 return rig.to_global(rig.get_bone_global_pose(rig.find_bone("hand_"+side))*palm_offset(rig,side))
static func reach(rig: Skeleton3D,side: String,world_target: Vector3) -> void:
 var local_target:=rig.to_local(world_target)
 var offset:=palm_offset(rig,side)
 for pass_index in 4:
  var hand:=rig.get_bone_global_pose(rig.find_bone("hand_"+side))
  reach_wrist(rig,side,rig.to_global(local_target-hand.basis*offset))

static func plant_foot(rig: Skeleton3D,side: String,world_target: Vector3,basis: Basis,pole: Vector3=Vector3(0,0,1)) -> void:
 var thigh:="thigh_"+side; var calf:="calf_"+side; var foot:="foot_"+side
 var origin:=rig.get_bone_global_pose(rig.find_bone(thigh)).origin
 var target:=rig.to_local(world_target)
 var a:=rig.get_bone_global_rest(rig.find_bone(thigh)).origin.distance_to(rig.get_bone_global_rest(rig.find_bone(calf)).origin)
 var b:=rig.get_bone_global_rest(rig.find_bone(calf)).origin.distance_to(rig.get_bone_global_rest(rig.find_bone(foot)).origin)
 var direction: Vector3=(target-origin).normalized()
 var distance:=clampf(origin.distance_to(target),.001,a+b-.001)
 pole=(pole-direction*pole.dot(direction)).normalized()
 var along: float=(a*a-b*b+distance*distance)/(2*distance)
 aim(rig,thigh,calf,origin+direction*along+pole*sqrt(maxf(0,a*a-along*along)))
 aim(rig,calf,foot,origin+direction*distance)
 var index:=rig.find_bone(foot); var parent:=rig.get_bone_parent(index)
 rig.set_bone_pose_rotation(index,(rig.get_bone_global_pose(parent).basis.inverse()*basis).orthonormalized().get_rotation_quaternion()); rig.force_update_all_bone_transforms()
