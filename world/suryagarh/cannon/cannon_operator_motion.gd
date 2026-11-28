extends Node
## Shared full-body motion on the existing Arjun/police rig. Never swaps meshes.
const Contact = preload("res://world/suryagarh/wells/arm_contact.gd")
var gun: Node3D
var actor: Node3D
var rig: Skeleton3D
var visual: Node3D
var facing: Node3D
var collider: CollisionObject3D
var shape: CollisionShape3D
var tree: AnimationTree
var tree_active := false
var visual_process := true
var saved_stowed := true
var equipment: Node3D
var staff_was_visible := false
var body_was_visible := true
var fpv_was_visible := false
var render_layers:Dictionary={}
var base_pose: Array[Transform3D] = []
var base_model := Transform3D.IDENTITY
var entry := Vector3.ZERO
var root_height := 0.0
var route: Array[Vector3] = []
var at_station := false
var returning := false
var blocked_time := 0.0
var walk_phase := 0.0
var strike := -1.0
var recovery := -1.0
var haul_link:MeshInstance3D
var haul_rope:StandardMaterial3D
var haul_wood:StandardMaterial3D
var haul_grip_error:=0.0
var rod: MeshInstance3D
var ember: MeshInstance3D
var right_target := Vector3.ZERO
var left_target := Vector3.ZERO
var tip_target := Vector3.ZERO
var max_grip_error := 0.0
var worst_grip := {}
var discharged := false
var fire_vent := Vector3.ZERO
var closed := false
func configure(person: Node3D, cannon: Node3D) -> bool:
	actor = person;gun = cannon
	var rigs := actor.find_children("*", "Skeleton3D", true, false)
	if rigs.is_empty():return false
	rig = rigs[0]
	var player_visual := actor.get_node_or_null("VisualRoot/CharacterVisual")
	visual = player_visual if player_visual != null else actor
	facing = actor.get_node("VisualRoot") if player_visual != null else actor
	collider = actor as CollisionObject3D if actor is CollisionObject3D else actor.get_node_or_null("BodyCollider")
	if collider == null:return false
	for child in collider.get_children():
		if child is CollisionShape3D:shape = child;break
	if shape == null:return false
	root_height = .9 if player_visual != null else 0.0
	entry = actor.global_position - Vector3.UP * root_height
	visual_process = visual.is_processing()
	visual.set_process(false)
	if player_visual != null:
		tree = visual.motion_tree
		body_was_visible = facing.visible;facing.show()
		for mesh in actor.find_children("*","MeshInstance3D",true,false):
			render_layers[mesh]=mesh.layers
			mesh.layers=(mesh.layers & ~1) | (1<<17)
		if is_instance_valid(actor.first_person_view):fpv_was_visible=actor.first_person_view.visible;actor.first_person_view.hide()
		equipment = visual.equipment
		saved_stowed = equipment.stowed
		equipment.stowed = true;equipment._refresh()
		base_model = visual.model.transform
		visual.model.position = Vector3(0,-.9,0)
		visual.model.rotation = Vector3.ZERO
	else:
		actor._set_animation(&"idle", .3)
		tree = actor.animation_tree
		staff_was_visible = actor.watch_staff.visible
		actor.watch_staff.hide()
	if tree != null:tree_active = tree.active;tree.active = false
	for i in rig.get_bone_count():base_pose.append(rig.get_bone_pose(i))
	actor.set_meta("cannon_motion", self)
	route = [gun.to_global(Vector3(-1.5,0,3)), gun.to_global(Vector3(-1.5,0,1.05+gun.loading_offset))]
	return true
func _ready() -> void:
	process_priority = 70
	haul_link=MeshInstance3D.new();haul_link.layers=1<<18
	var link_mesh:=CylinderMesh.new();link_mesh.top_radius=.018;link_mesh.bottom_radius=.018;link_mesh.height=1.0;haul_link.mesh=link_mesh
	haul_rope=StandardMaterial3D.new();haul_rope.albedo_color=Color(.45,.36,.22);haul_rope.roughness=1
	haul_wood=StandardMaterial3D.new();haul_wood.albedo_color=Color(.22,.12,.06);haul_wood.roughness=.9
	add_child(haul_link);haul_link.hide()
	rod = MeshInstance3D.new();rod.layers=1<<18
	var cylinder := CylinderMesh.new();cylinder.top_radius = .014;cylinder.bottom_radius = .018;cylinder.height = 1.55
	rod.mesh = cylinder
	var wood := StandardMaterial3D.new();wood.albedo_color = Color(.24,.13,.065);wood.roughness = .9
	rod.material_override = wood;add_child(rod)
	ember = MeshInstance3D.new();ember.layers=1<<18
	var sphere := SphereMesh.new();sphere.radius = .02;sphere.height = .04
	ember.mesh = sphere
	var glow := StandardMaterial3D.new();glow.albedo_color = Color(.25,.055,.012);glow.emission_enabled = true;glow.emission = Color(.8,.16,.015);glow.emission_energy_multiplier = .8
	ember.material_override = glow;add_child(ember)
func realign() -> void:
	if returning or closed or route.size()>1:return
	var destination:Vector3=gun.to_global(Vector3(-1.5,0,1.05+gun.loading_offset))
	if (destination+Vector3.UP*root_height-actor.global_position).length()>.08:
		route=[destination];at_station=false
	elif route.size()==1:route.clear()
func start_strike() -> void:
	strike = 0;recovery = -1;discharged = false
func on_discharge() -> void:
	fire_vent = gun.barrel.to_global(Vector3(0,.15,.32))
	discharged = true;strike = -1;recovery = 0
func _physics_process(delta: float) -> void:
	if closed or not is_instance_valid(actor) or not is_instance_valid(gun):
		finish();return
	if route.size() > 0:
		at_station = false
		var offset := route[0] + Vector3.UP * root_height - actor.global_position
		offset.y = 0
		if offset.length() < .06:
			route.remove_at(0)
			if route.is_empty() and returning:finish();return
		else:
			var step := offset.normalized() * minf(offset.length(), delta * 1.05)
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = shape.shape;query.transform = shape.global_transform;query.transform.origin.y += .06
			query.motion = step;query.exclude = [collider.get_rid()]
			var sweep := actor.get_world_3d().direct_space_state.cast_motion(query)
			var ground := PhysicsRayQueryParameters3D.create(actor.global_position + step + Vector3.UP * (1-root_height), actor.global_position + step - Vector3.UP * (root_height+.3))
			ground.exclude = [collider.get_rid()]
			var hit := actor.get_world_3d().direct_space_state.intersect_ray(ground)
			if sweep.size() == 2 and sweep[0] > .999 and not hit.is_empty() and hit.normal.y > .7 and absf(hit.position.y + root_height - actor.global_position.y) < .2:
				actor.global_position += step;actor.global_position.y = hit.position.y + root_height;blocked_time = 0
				var look:Vector3=(gun.model.global_position-actor.global_position) if gun.reload_phase!=&"idle" else offset
				facing.global_rotation.y = rotate_toward(facing.global_rotation.y,atan2(look.x,look.z),delta*4)
				walk_phase += delta * 7
			else:
				blocked_time += delta
				if blocked_time > 2:
					if returning:finish()
					else:gun.stop_operating()
					return
	else:
		var offset:Vector3 = gun.model.global_position - actor.global_position
		facing.global_rotation.y = rotate_toward(facing.global_rotation.y,atan2(offset.x,offset.z),delta*4)
		at_station = not returning and absf(angle_difference(facing.global_rotation.y,atan2(offset.x,offset.z)))<.08
	if strike >= 0:strike += delta
	if recovery >= 0:
		recovery += delta
		if recovery > 1:recovery = -1
func _process(_delta: float) -> void:
	if closed or not is_instance_valid(rig):return
	for i in base_pose.size():rig.set_bone_pose(i,base_pose[i])
	var walking := not route.is_empty()
	var brace := sin(PI * clampf(recovery,0,1)) if recovery >= 0 else 0.0
	for side in ["l","r"]:
		var gait := sin(walk_phase + (PI if side == "r" else 0)) if walking else 0.0
		rotate_bone("thigh_"+side,Vector3.RIGHT,gait*.22)
		rotate_bone("calf_"+side,Vector3.RIGHT,maxf(0,gait)*.36)
		rotate_bone("foot_"+side,Vector3.RIGHT,-gait*.18)
	if gun.reload_phase!=&"idle" and gun.operator==actor:
		rod.hide();ember.hide()
		if gun.reload_phase in [&"running_in",&"running_out"]:pose_haul()
		else:haul_link.hide()
		return
	haul_link.hide()
	if walking:
		for side in ["l","r"]:rotate_bone("upperarm_"+side,Vector3.RIGHT,sin(walk_phase+(PI if side=="r" else 0))*.12)
		rod.hide();ember.hide();return
	rotate_bone("spine_02",Vector3.RIGHT,-.10*brace)
	rotate_bone("head",Vector3.RIGHT,.12*brace)
	var outward:Vector3=-gun.global_basis.z
	rotate_bone("head",Vector3.UP,clampf(angle_difference(facing.global_rotation.y,atan2(outward.x,outward.z)),-1.1,1.1))
	rig.force_update_all_bone_transforms()
	var vent: Vector3 = fire_vent if recovery>=0 else gun.barrel.to_global(Vector3(0,.15,.32))
	var withdrawal := 1.0
	if strike >= 0:withdrawal = 1.0-smoothstep(0,.2,strike)
	elif recovery >= 0:withdrawal = smoothstep(0,.25,recovery)
	tip_target = vent + gun.global_basis * Vector3(-.12,.24,.42) * withdrawal
	var away := (actor.global_position + Vector3.UP*(1.3-root_height) - vent).normalized()
	right_target = tip_target + away * 1.55
	left_target = actor.global_position + Vector3.UP*(1.12-root_height) + facing.global_basis*Vector3(-.22,0,.16)
	Contact.reach(rig,"r",right_target)
	Contact.reach(rig,"l",left_target)
	grasp_staff(away)
	Contact.reach(rig,"r",right_target)
	if at_station:
		var error:=Contact.palm(rig,"r").distance_to(right_target)
		if error>max_grip_error:
			max_grip_error=error
			worst_grip={"actor":str(actor.global_position),"target":str(right_target),"shoulder":str(rig.to_global(rig.get_bone_global_pose(rig.find_bone("upperarm_r")).origin)),"strike":strike,"recovery":recovery}
	var axis := (tip_target-right_target).normalized()
	var across := axis.cross(Vector3.UP).normalized()
	rod.global_transform = Transform3D(Basis(across,axis,across.cross(axis)), (tip_target+right_target)*.5)
	ember.global_position = tip_target
	rod.visible = at_station and not returning;ember.visible = rod.visible
func follow_carriage(next_offset:float) -> bool:
	if returning or closed:return true
	var goal:Vector3=gun.to_global(Vector3(-1.5,0,1.05+next_offset))+Vector3.UP*root_height
	var distance:=actor.global_position.distance_to(goal)
	route=[goal-Vector3.UP*root_height];at_station=false
	return distance<.14
func pose_haul() -> void:
	rig.force_update_all_bone_transforms()
	var anchor:Vector3=gun.model.to_global(Vector3(-.55,1.1,.75))
	var right:Vector3=gun.model.to_global(Vector3(-1.3,1.12,1.1))
	var left:=anchor.lerp(right,.85)
	Contact.reach(rig,"r",right);Contact.reach(rig,"l",left)
	grasp_staff((right-anchor).normalized());Contact.reach(rig,"r",right)
	haul_grip_error=maxf(haul_grip_error,maxf(Contact.palm(rig,"r").distance_to(right),Contact.palm(rig,"l").distance_to(left)))
	var axis:Vector3=right-anchor
	var normal:=axis.normalized();var across:=normal.cross(Vector3.UP).normalized()
	haul_link.global_transform=Transform3D(Basis(across,normal,across.cross(normal))*Basis.from_scale(Vector3(1,axis.length(),1)),(anchor+right)*.5)
	haul_link.material_override=haul_rope if gun.reload_phase==&"running_in" else haul_wood
	haul_link.show()
func rotate_bone(bone: String, world_axis: Vector3, angle: float) -> void:
	var index := rig.find_bone(bone)
	if index < 0:return
	var axis := rig.get_bone_global_pose(index).basis.inverse() * rig.global_basis.inverse() * facing.global_basis * world_axis
	rig.set_bone_pose_rotation(index,rig.get_bone_pose_rotation(index)*Quaternion(axis.normalized(),angle))
func grasp_staff(axis: Vector3) -> void:
	var index := rig.find_bone("hand_r")
	var hand := rig.get_bone_global_rest(index)
	var across := (rig.get_bone_global_rest(rig.find_bone("index_01_r")).origin-rig.get_bone_global_rest(rig.find_bone("pinky_01_r")).origin).normalized()
	var forward := (rig.get_bone_global_rest(rig.find_bone("middle_02_r")).origin-rig.get_bone_global_rest(rig.find_bone("middle_01_r")).origin).normalized()
	var local_palm := hand.basis.inverse()*Basis(across,forward,across.cross(forward)).orthonormalized()
	var world_across := axis.normalized()
	var world_forward := world_across.cross(Vector3.UP).normalized()
	var desired := rig.global_basis.inverse()*Basis(world_across,world_forward,world_across.cross(world_forward))*local_palm.inverse()
	var parent := rig.get_bone_parent(index)
	rig.set_bone_pose_rotation(index,(rig.get_bone_global_pose(parent).basis.inverse()*desired).orthonormalized().get_rotation_quaternion())
	rig.force_update_all_bone_transforms()
	for finger in ["index","middle","ring","pinky"]:
		for joint in ["01","02","03"]:
			rotate_bone(finger+"_"+joint+"_r",facing.global_basis.inverse()*axis, .85 if joint == "01" else .65)
	rotate_bone("thumb_02_r",Vector3.RIGHT,.55)
func release(return_to_entry: bool) -> void:
	if return_to_entry and at_station:
		returning = true;at_station = false
		route = [gun.to_global(Vector3(-1.5,0,3)), entry]
	else:finish()
func finish() -> void:
	if closed:return
	closed = true
	if is_instance_valid(actor):
		actor.remove_meta("cannon_motion")
		for mesh in render_layers:
			if is_instance_valid(mesh):mesh.layers=render_layers[mesh]
		if is_instance_valid(rig):
			for i in base_pose.size():rig.set_bone_pose(i,base_pose[i])
		if is_instance_valid(tree):tree.active = tree_active
		if is_instance_valid(visual):
			visual.set_process(visual_process)
			if equipment != null:
				facing.visible = body_was_visible
				if is_instance_valid(actor.first_person_view):actor.first_person_view.visible=fpv_was_visible
				visual.model.transform = base_model
				equipment.stowed = saved_stowed;equipment._refresh()
			elif is_instance_valid(actor.watch_staff):actor.watch_staff.visible = staff_was_visible
	queue_free()
func _exit_tree() -> void:
	if not closed:finish()
