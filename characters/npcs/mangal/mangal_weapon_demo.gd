extends Node3D
## Mentor weapon demonstration candidate; no damage or projectile spawning.
const LoadingSequence = preload("res://player/enfield_loading_sequence.gd")
const SCALE := 0.85
const GRIP := Vector3(-.09,-.045,0)
const SUPPORT := Vector3(.20,-.032,0)
var skeleton: Skeleton3D
var gun: Node3D
var mode := "None"
var elapsed := 0.0
var reload_duration := 12.0
var targets := {}
var palm_offsets := {}
var palm_axes := {}
var rest_rotations := {}
var rod_rest := {}
var completed := false
var cartridge: Node3D
var pinch_loading := false
var raise_blend_elapsed := 1.0
var raise_blend_from := Transform3D.IDENTITY
var raise_blending := false
var aim_direction := Vector3.ZERO

func setup(rig: Skeleton3D) -> void:
	skeleton = rig
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(ProjectSettings.globalize_path("res://environment/weapons/enfield_p53/weapon_enfield_p53_01.glb"),state) != OK:
		push_error("Mangal weapon load failed"); return
	gun = document.generate_scene(state) as Node3D
	add_child(gun)
	for player in gun.find_children("*","AnimationPlayer",true,false): player.stop()
	for node in gun.find_children("tlm_smoke_preview*","Node3D",true,false): node.hide()
	for node in gun.find_children("*","MeshInstance3D",true,false):
		if "ramrod" in node.name.to_lower(): rod_rest[node]=node.transform
	for i in skeleton.get_bone_count():
		rest_rotations[skeleton.get_bone_name(i)] = skeleton.get_bone_pose_rotation(i)
	for side_name in ["r", "l"]:
		var hand := skeleton.get_bone_global_rest(skeleton.find_bone("hand_"+side_name))
		var index := skeleton.get_bone_global_rest(skeleton.find_bone("index_01_"+side_name)).origin
		var pinky := skeleton.get_bone_global_rest(skeleton.find_bone("pinky_01_"+side_name)).origin
		var middle := skeleton.get_bone_global_rest(skeleton.find_bone("middle_01_"+side_name)).origin
		var middle_tip := skeleton.get_bone_global_rest(skeleton.find_bone("middle_02_"+side_name)).origin
		var thumb := skeleton.get_bone_global_rest(skeleton.find_bone("thumb_02_"+side_name)).origin
		var across := (index-pinky).normalized()
		var forward := (middle_tip-middle).normalized()
		forward = (forward-across*forward.dot(across)).normalized()
		var normal := across.cross(forward).normalized()
		if normal.dot(thumb-middle)<0:
			normal = -normal
			across = -across
		var centre := (index+pinky+middle)/3.0 + normal*.023 - forward*.005
		palm_offsets[side_name] = hand.affine_inverse()*centre
		palm_axes[side_name] = hand.basis.inverse()*Basis(across,forward,normal)
	cartridge=Node3D.new()
	cartridge.set_script(load("res://player/enfield_cartridge_visual.gd"))
	skeleton.add_child(cartridge)
	cartridge.setup(palm_offsets["l"],palm_axes["l"])
	gun.hide()

func set_mode(value: String) -> bool:
	if value not in ["None","Ready","Aim","Fire","Reload"]: return false
	raise_blending=gun != null and gun.visible and mode in ["Ready","Aim","Fire"] and value in ["Ready","Aim","Fire"] and mode != value
	if raise_blending:
		raise_blend_from=skeleton.global_transform.affine_inverse()*gun.global_transform
		raise_blend_elapsed=0.0
	mode=value; elapsed=0.0; completed=false
	return true

func apply_pose(delta: float) -> void:
	if gun == null: return
	elapsed+=maxf(delta,0.0)
	gun.visible=mode != "None"
	if mode == "None":
		cartridge.hide()
		return
	var barrel := Vector3(.25,.1,1).normalized()
	var grip := Vector3(-.05,1.18,.10)
	var held_contact := GRIP
	if mode in ["Aim","Fire"]:
		barrel=Vector3(0,.025,1).normalized() if aim_direction.is_zero_approx() else (skeleton.global_basis.inverse()*aim_direction).normalized()
		grip=Vector3(-.10,1.40,.10)
		if mode == "Fire":
			grip-=barrel*.035*exp(-elapsed*12.0)
			completed=elapsed>=.6
	if mode == "Reload":
		barrel=Vector3(0,.995,.10).normalized()
		grip=Vector3(-.12,.86,.20)
		held_contact=Vector3(.55,-.03,0)
		completed=elapsed>=reload_duration-.0001
	var side_axis := barrel.cross(Vector3.UP).normalized()
	var basis := Basis(barrel,side_axis.cross(barrel),side_axis).scaled(Vector3.ONE*SCALE)
	var transform := Transform3D(basis,grip-basis*held_contact)
	if raise_blending:
		raise_blend_elapsed+=maxf(delta,0.0)
		transform=raise_blend_from.interpolate_with(transform,smoothstep(0.0,.32,raise_blend_elapsed))
		if raise_blend_elapsed>=.32:raise_blending=false
	gun.global_transform=skeleton.global_transform*transform
	var loading := LoadingSequence.detailed_state(clampf(elapsed/reload_duration,0,1))
	pinch_loading=mode=="Reload" and loading.cartridge_visible
	for node in rod_rest:
		node.transform=(loading.rod if mode == "Reload" else Transform3D.IDENTITY)*rod_rest[node]
	targets={"r":transform*held_contact,"l":transform*(loading.contact if mode=="Reload" else SUPPORT)}
	for iteration in 12:
		for side in ["r","l"]:
			var wrist := skeleton.find_bone("hand_"+side)
			var parent := skeleton.get_bone_parent(wrist)
			var across := transform.basis.x.normalized()
			var forward := -transform.basis.z.normalized() if side=="l" and mode!="Reload" else -transform.basis.y.normalized()
			var normal := across.cross(forward).normalized()
			var desired := Basis(across,forward,normal)*(palm_axes[side] as Basis).inverse()
			skeleton.set_bone_pose_rotation(wrist,(skeleton.get_bone_global_pose(parent).basis.inverse()*desired).orthonormalized().get_rotation_quaternion())
			skeleton.force_update_all_bone_transforms()
			var hand := skeleton.get_bone_global_pose(skeleton.find_bone("hand_"+side))
			var offset: Vector3=palm_offsets[side]
			if side=="l" and pinch_loading:
				_grasp("l",loading.curl)
				var pinch := (skeleton.get_bone_global_pose(skeleton.find_bone("index_03_l")).origin+skeleton.get_bone_global_pose(skeleton.find_bone("thumb_03_l")).origin)*.5
				offset=hand.affine_inverse()*pinch
			_solve_arm(side,targets[side]-desired*offset)
			skeleton.set_bone_pose_rotation(wrist,(skeleton.get_bone_global_pose(parent).basis.inverse()*desired).orthonormalized().get_rotation_quaternion())
			skeleton.force_update_all_bone_transforms()

	_grasp("r",.85)
	_grasp("l",loading.curl if mode=="Reload" else .85)
	# The mentor demonstrates the detailed, slower loading sequence; keep
	# paper visibility and position on the same phase as its hand and ramrod.
	cartridge.visible = pinch_loading
	cartridge.get_node("FoldedEnd").visible = elapsed / reload_duration < .26
	if pinch_loading:
		var paper_pose: Transform3D = gun.global_transform * loading.cartridge
		paper_pose.basis = paper_pose.basis.orthonormalized()
		cartridge.global_transform = paper_pose

func contact_errors() -> Dictionary:
	var errors := {}
	for side in targets:
		var hand := skeleton.get_bone_global_pose(skeleton.find_bone("hand_"+side))
		var landmark: Vector3=hand*palm_offsets[side]
		if side=="l" and pinch_loading:
			landmark=(skeleton.get_bone_global_pose(skeleton.find_bone("index_03_l")).origin+skeleton.get_bone_global_pose(skeleton.find_bone("thumb_03_l")).origin)*.5
		errors[side]=landmark.distance_to(targets[side])
	return errors

func _aim_bone(name: String, endpoint: Vector3, child: String) -> void:
	var index := skeleton.find_bone(name)
	var current := skeleton.get_bone_global_pose(index)
	var child_position := skeleton.get_bone_global_pose(skeleton.find_bone(child)).origin
	var from_direction := (child_position - current.origin).normalized()
	var to_direction := (endpoint - current.origin).normalized()
	var desired := Basis(Quaternion(from_direction, to_direction)) * current.basis
	var parent := skeleton.get_bone_parent(index)
	if parent >= 0:
		desired = skeleton.get_bone_global_pose(parent).basis.inverse() * desired
	skeleton.set_bone_pose_rotation(index, desired.orthonormalized().get_rotation_quaternion())
	skeleton.force_update_all_bone_transforms()

func _solve_arm(side: String, target: Vector3) -> void:
	var upper := "upperarm_" + side
	var lower := "lowerarm_" + side
	var hand := "hand_" + side
	var origin := skeleton.get_bone_global_pose(skeleton.find_bone(upper)).origin
	var rest_upper := skeleton.get_bone_global_rest(skeleton.find_bone(upper)).origin
	var rest_lower := skeleton.get_bone_global_rest(skeleton.find_bone(lower)).origin
	var rest_hand := skeleton.get_bone_global_rest(skeleton.find_bone(hand)).origin
	var a := rest_upper.distance_to(rest_lower)
	var b := rest_lower.distance_to(rest_hand)
	var direction := (target - origin).normalized()
	var distance := clampf(origin.distance_to(target), 0.001, a + b - 0.0001)
	var pole := Vector3(0.35 if side == "l" else -0.35, -1.5, .15)
	pole = (pole - direction * pole.dot(direction)).normalized()
	var along := (a * a - b * b + distance * distance) / (2.0 * distance)
	var elbow := origin + direction * along + pole * sqrt(maxf(0, a * a - along * along))
	_aim_bone(upper, elbow, lower)
	_aim_bone(lower, origin + direction * distance, hand)


func _rotate_digit(name: String, axis: Vector3, angle: float) -> void:
	var index := skeleton.find_bone(name)
	var current := skeleton.get_bone_global_pose(index)
	var basis := Basis(Quaternion(axis.normalized(),angle))*current.basis
	var parent := skeleton.get_bone_parent(index)
	basis = skeleton.get_bone_global_pose(parent).basis.inverse()*basis
	skeleton.set_bone_pose_rotation(index,basis.orthonormalized().get_rotation_quaternion())
	skeleton.force_update_all_bone_transforms()

func _grasp(side: String, amount: float = 1.0) -> void:
	# Flex in the actual palm plane. The thumb opposes the fingers independently.
	for finger in ["index","middle","ring","pinky","thumb"]:
		for joint in ["01","02","03"]:
			var name: String = finger+"_"+joint+"_"+side
			skeleton.set_bone_pose_rotation(skeleton.find_bone(name),rest_rotations[name])
	skeleton.force_update_all_bone_transforms()
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("hand_"+side))
	var palm: Basis = hand.basis*palm_axes[side]
	for finger in ["index","middle","ring","pinky"]:
		var base_curl := 1.0
		_rotate_digit(finger+"_01_"+side,palm.x,base_curl*amount)
		_rotate_digit(finger+"_02_"+side,palm.x,0.96*amount)
		_rotate_digit(finger+"_03_"+side,palm.x,0.58*amount)
	var pistol_thumb := false
	_rotate_digit("thumb_01_"+side,palm.y,(1.10 if pistol_thumb else (-0.55 if side=="r" else 0.55))*amount)
	_rotate_digit("thumb_02_"+side,palm.x,(1.0 if pistol_thumb else 0.75)*amount)
	_rotate_digit("thumb_03_"+side,palm.x,(0.65 if pistol_thumb else 0.45)*amount)
