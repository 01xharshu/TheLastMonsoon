extends RefCounted
## Sill-supported traversal of registered, unbarred window apertures.
var active := false
var progress := 0.0
var duration := 3.2
var sill := Vector3.ZERO
var normal := Vector3.ZERO
var tangent := Vector3.ZERO
var start := Vector3.ZERO
var landing := Vector3.ZERO
var saved_mask := 0
var profile := "window"
var deep_sill := false
var body_clearance := .50
var bend_amount := 1.0
var solid := preload("res://player/climb_collision.gd").new()
var surface: RefCounted
var returning := false
var blocked_seconds := 0.0
var clothing_fit := preload("res://player/window_climb_clothing.gd").new()

var upper_portal: Node3D
var hanging := false
var lowering := false
var hang_target := Vector3.ZERO
var lower_path: Array[Vector3] = []

func seek_upper_departure(actor: CharacterBody3D) -> bool:
	var forward: Vector3 = actor.visual_root.global_basis.z
	for portal in actor.get_tree().get_nodes_in_group("upper_traversal_windows"):
		if not portal.has_meta("departure_bar") or not portal.opened:
			continue
		var outward: Vector3 = portal.global_basis.x.normalized()
		var offset: Vector3 = actor.global_position - portal.global_position
		if forward.dot(outward) < .65 or offset.dot(outward) > -.38 or offset.dot(outward) < -1.5:
			continue
		if absf(offset.dot(Vector3.UP.cross(outward))) > .48 or absf(offset.y) > .72:
			continue
		if _start_upper(actor, portal, true):
			return true
	return false

func catch_upper(actor: CharacterBody3D, portal: Node3D) -> bool:
	if not is_instance_valid(portal) or not portal.is_in_group("upper_traversal_windows"):
		return false
	var outward := portal.global_basis.x.normalized()
	var offset := actor.global_position - portal.global_position
	if absf(offset.dot(Vector3.UP.cross(outward))) > .67 or absf(offset.y + .76) > .55:
		return false
	var distance := offset.dot(outward)
	if distance < .52 or distance > 1.62:
		return false
	return _start_upper(actor, portal, false)

func _start_upper(actor: CharacterBody3D, portal: Node3D, from_inside: bool) -> bool:
	var outward := portal.global_basis.x.normalized()
	var edge := portal.global_position
	var target := edge + outward * .95 - Vector3.UP * .78
	var path: Array[Vector3] = []
	if from_inside:
		path.append(edge - outward * .60 + Vector3.UP * .54)
		path.append(edge + outward * .95 + Vector3.UP * .54)
	path.append(target)
	var previous := actor.global_position
	for point in path:
		if not solid.can_move(actor, previous, point, .9):
			return false
		previous = point
	upper_portal = portal
	sill = edge
	normal = outward
	tangent = Vector3.UP.cross(normal).normalized()
	hang_target = target
	lower_path = path
	lowering = true
	hanging = false
	profile = "window"
	surface = null
	deep_sill = false
	progress = 0.0
	body_clearance = .54
	bend_amount = 1.0
	saved_mask = actor.collision_mask
	solid.begin(actor, .9)
	active = true
	actor.velocity = Vector3.ZERO
	actor.set_meta("climbing", true)
	actor.visual_root.global_rotation.y = atan2(-normal.x, -normal.z)
	var gear: Node = actor.get_node("VisualRoot/CharacterVisual").equipment
	gear.stowed = true
	gear._refresh()
	return true

func advance_lower(actor: CharacterBody3D, delta: float) -> bool:
	var next := actor.global_position.move_toward(lower_path[0], delta * 3.2)
	if not solid.move_to(actor, next, .9):
		return false
	if actor.global_position.distance_to(lower_path[0]) < .025:
		lower_path.pop_front()
	if lower_path.is_empty():
		lowering = false
		hanging = true
	return true

func commit_upper(actor: CharacterBody3D) -> bool:
	if not is_instance_valid(upper_portal) or not upper_portal.opened:
		return false
	var space := actor.get_world_3d().direct_space_state
	var inner := sill - normal * .95
	var floor_ray := PhysicsRayQueryParameters3D.create(inner+Vector3.UP*.3, inner-Vector3.UP*1.8, actor.collision_mask)
	floor_ray.exclude = [actor.get_rid()]
	var hit := space.intersect_ray(floor_ray)
	if hit.is_empty() or hit.normal.y < .7:
		return false
	var destination: Vector3 = hit.position + Vector3.UP * .94
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = solid.original_shape
	query.transform = Transform3D(Basis.IDENTITY, destination)
	query.collision_mask = actor.collision_mask
	query.exclude = [actor.get_rid()]
	if not space.intersect_shape(query, 1).is_empty():
		return false
	var raised := sill + normal * .38 + Vector3.UP * body_clearance
	var crossed := sill - normal * .52 + Vector3.UP * body_clearance
	var lift := hang_target + Vector3.UP * (body_clearance + .78)
	start = actor.global_position
	if not solid.can_move(actor, start, lift, .9) or not solid.can_move(actor, lift, raised, .9) or not solid.can_move(actor, raised, crossed, .9) or not solid.can_move(actor, crossed, destination, .9):
		return false
	landing = destination
	progress = 0.0
	returning = false
	blocked_seconds = 0.0
	hanging = false
	return true

func start_ledge(actor: CharacterBody3D, point: Vector3, outward: Vector3, destination: Vector3, height: float) -> bool:
	surface = null
	profile = "low_step" if height<=1.05 else "high_mantle"
	duration = lerpf(1.65,2.8,clampf((height-.55)/1.60,0.0,1.0))
	body_clearance = .22 if profile=="low_step" else .18
	bend_amount = .85 if profile=="low_step" else 1.10
	sill = point
	normal = outward
	tangent = Vector3.UP.cross(normal).normalized()
	landing = destination
	body_clearance += maxf(0.0,landing.y-.94-sill.y)
	return _begin(actor)

func _begin(actor: CharacterBody3D) -> bool:
	upper_portal = null
	hanging = false
	lowering = false
	start = actor.global_position
	var centre := Vector3.UP*.30 if profile!="window" else Vector3.ZERO
	var raised := sill+normal*.38+Vector3.UP*body_clearance
	var crossed := sill-normal*.52+Vector3.UP*body_clearance
	if not solid.can_move(actor,start,raised,.9,centre) or not solid.can_move(actor,raised,crossed,.9,centre): return false
	if not solid.can_move(actor,crossed,landing,.9,centre): return false
	progress = 0.0
	returning = false
	blocked_seconds = 0.0
	active = true
	saved_mask = actor.collision_mask
	# The compact shape follows the crouched torso above the hips; its bottom
	# clears the top while the pose keeps a supporting palm at the edge.
	solid.begin(actor,.9,Vector3.UP*.30 if profile!="window" else Vector3.ZERO)
	actor.velocity = Vector3.ZERO
	actor.survival.set_sprinting(false)
	actor.set_meta("climbing",true)
	actor.visual_root.global_rotation.y = atan2(-normal.x,-normal.z)
	var visual: Node = actor.get_node("VisualRoot/CharacterVisual")
	visual.equipment.stowed = true
	visual.equipment._refresh()
	return true

func try_start(actor: CharacterBody3D, takeoff_only: bool = false) -> bool:
	var forward: Vector3 = actor.visual_root.global_basis.z.normalized()
	for portal in actor.get_tree().get_nodes_in_group("climbable_windows"):
		var point: Vector3 = portal.global_position
		var outward: Vector3 = portal.global_basis.x.normalized()
		if (actor.global_position-point).dot(outward)<0.0: outward = -outward
		var across: Vector3 = Vector3.UP.cross(outward).normalized()
		var offset: Vector3 = actor.global_position-point
		if absf(offset.dot(across))>.65 or offset.dot(outward)<.2 or offset.dot(outward)>1.5: continue
		# Keep the chosen strip of the aperture, rather than pulling every entry
		# through the centre where furniture may occupy the far-side landing.
		point += across*offset.dot(across)
		var sill_height: float = point.y-(actor.global_position.y-.9)
		if forward.dot(-outward)<.65 or sill_height<.45 or sill_height>1.55: continue
		var space := actor.get_world_3d().direct_space_state
		var destination: Vector3 = point-outward*.95
		var floor_query := PhysicsRayQueryParameters3D.create(destination+Vector3.UP*.4,destination-Vector3.UP*2.0)
		floor_query.exclude = [actor.get_rid()]
		floor_query.collision_mask = actor.collision_mask
		var floor_hit := space.intersect_ray(floor_query)
		if floor_hit.is_empty() or floor_hit.normal.y<.7: continue
		destination.y = floor_hit.position.y+.94
		var shape := PhysicsShapeQueryParameters3D.new()
		shape.shape = actor.get_node("CollisionShape3D").shape
		shape.transform = Transform3D(Basis.IDENTITY,destination)
		shape.exclude = [actor.get_rid()]
		shape.collision_mask = actor.collision_mask
		if not space.intersect_shape(shape,1).is_empty(): continue
		# Check the open aperture itself, so a newly closed shutter blocks entry.
		var opening := PhysicsRayQueryParameters3D.create(point+Vector3.UP*.45+outward*.6,point+Vector3.UP*.45-outward*.6)
		opening.exclude = [actor.get_rid()]
		opening.collision_mask = actor.collision_mask
		if not space.intersect_ray(opening).is_empty(): continue
		# Grounded contextual Space may inspect eligibility without changing the
		# body, pose or control owner. The airborne catch still validates its path.
		if takeoff_only:return true
		sill = point
		profile = "window"
		deep_sill = portal.get_meta("deep_sill",false)
		surface = null
		duration = 3.2
		body_clearance = .50
		bend_amount = 1.0
		normal = outward
		tangent = across
		landing = destination
		if _begin(actor): return true
	return false

func advance(actor: CharacterBody3D, delta: float) -> void:
	var previous_progress := progress
	progress = clampf(progress+(-delta if returning else delta)/duration,0.0,1.0)
	var raised: Vector3 = sill+normal*.38+Vector3.UP*body_clearance
	var crossed: Vector3 = sill-normal*.52+Vector3.UP*body_clearance
	var destination := actor.global_position
	if is_instance_valid(upper_portal) and progress < .32:
		var lift := hang_target + Vector3.UP * (body_clearance + .78)
		if progress < .23:
			destination = start.lerp(lift, smoothstep(0.0, .23, progress))
		else:
			destination = lift.lerp(raised, smoothstep(.23, .32, progress))
	elif progress<.32: destination = start.lerp(raised,smoothstep(0.0,.32,progress))
	elif progress<.80: destination = raised.lerp(crossed,smoothstep(.32,.80,progress))
	else: destination = crossed.lerp(landing,smoothstep(.80,1.0,progress))
	if not solid.move_to(actor,destination,.9):
		progress = previous_progress
		blocked_seconds += delta
		if profile == "window" and not returning and blocked_seconds >= .45:
			returning = true
			blocked_seconds = 0.0
		return
	if (returning and progress <= 0.0) or (not returning and progress >= 1.0):
		if solid.finish(actor):
			clothing_fit.restore()
			active = false
			actor.collision_mask = saved_mask
			actor.velocity = Vector3.ZERO
			actor.set_meta("climbing",false)
		elif profile == "window":
			blocked_seconds += delta
			if not returning and blocked_seconds >= .45:
				returning = true
				blocked_seconds = 0.0
	else:
		blocked_seconds = 0.0

func _pose_upper_hang(visual: Node, delta: float) -> void:
	if visual.motion_tree != null:
		visual.motion_tree.update_climb(delta, .28, "hang")
	visual.model.position = Vector3(0, -1.05, .38)
	visual.model.rotation = Vector3.ZERO
	visual.skeleton.force_update_all_bone_transforms()
	for side in ["l", "r"]:
		var index: int = visual.skeleton.find_bone("hand_" + side)
		var palm: Vector3 = sill + normal * .30 + tangent * (-.32 if side == "l" else .32)
		for iteration in 3:
			var hand: Transform3D = visual.skeleton.get_bone_global_pose(index)
			visual.equipment._solve_arm(side, visual.skeleton.to_local(palm) - hand.basis * visual.equipment.palm_offsets[side])
			visual.skeleton.force_update_all_bone_transforms()
		visual.equipment._grasp(side, .54, false)

func pose(visual: Node, delta: float) -> void:
	if (hanging or lowering) and is_instance_valid(upper_portal):
		_pose_upper_hang(visual, delta)
		return
	var u := progress
	if profile == "window": clothing_fit.apply(visual.model,u)
	var weight := 1.0
	if visual.motion_tree != null:
		visual.motion_tree.release_climb(delta)
		visual.motion_tree.advance(delta)
	var crouch := smoothstep(.08,.30,u)*(1.0-smoothstep(.78,1.0,u))
	visual.model.position = Vector3(0,-.9,0)
	if profile == "window":
		visual.model.position.y -= .34*crouch
		if deep_sill:
			# Keep the hips above thick masonry while the two feet cross in turn.
			visual.model.position.y += .34*smoothstep(.17,.34,u)*(1.0-smoothstep(.71,.94,u))
	visual.model.rotation.x = .30*crouch*bend_amount
	visual.model.rotation.z = 0.0
	var press := crouch*(1.0-.30*smoothstep(.42,.68,u))
	visual.pose("spine_01",Vector3(.55*press*bend_amount,0,0),weight)
	visual.pose("spine_02",Vector3(.25*press*bend_amount,0,0),weight)
	if profile!="window": visual.keep_climb_body_outside(normal,sill,sill.y,0.0)
	visual.model.force_update_transform()
	visual.skeleton.force_update_transform()
	visual.skeleton.force_update_all_bone_transforms()
	if profile == "window":
		# Keep the shoulders within natural arm reach of the supporting palms.
		# The torso follows this contact before the arms and feet are solved.
		var support_weight := smoothstep(.10,.26,u)*(1.0-smoothstep(.60,.78,u))
		var support_shift := Vector3.ZERO
		var world_palm := Basis((-normal).cross(Vector3.DOWN).normalized(),-normal,Vector3.DOWN)
		for side in ["l","r"]:
			var shoulder_index: int = visual.skeleton.find_bone("upperarm_"+side)
			var elbow_index: int = visual.skeleton.find_bone("lowerarm_"+side)
			var hand_index: int = visual.skeleton.find_bone("hand_"+side)
			var shoulder: Vector3 = visual.skeleton.get_bone_global_pose(shoulder_index).origin
			var reach: float = visual.skeleton.get_bone_global_rest(shoulder_index).origin.distance_to(visual.skeleton.get_bone_global_rest(elbow_index).origin)+visual.skeleton.get_bone_global_rest(elbow_index).origin.distance_to(visual.skeleton.get_bone_global_rest(hand_index).origin)-.008
			var palm_point: Vector3 = sill+normal*(.08-.22*smoothstep(.30,.64,u))+tangent*(-.32 if side=="l" else .32)+Vector3.UP*.03
			var hand_basis: Basis = visual.skeleton.global_basis.inverse()*world_palm*(visual.equipment.palm_axes[side] as Basis).inverse()
			var wrist: Vector3 = visual.skeleton.to_local(palm_point)-hand_basis*visual.equipment.palm_offsets[side]
			var toward: Vector3 = wrist-shoulder
			support_shift += visual.skeleton.global_basis*toward.normalized()*maxf(0.0,toward.length()-reach)
		visual.model.global_position += (support_shift*.5).limit_length(.36)*support_weight
		visual.model.force_update_transform()
		visual.skeleton.force_update_transform()
		visual.skeleton.force_update_all_bone_transforms()
	for side in ["l","r"]:
		var lead: bool = side=="l"
		var lift: float = smoothstep(.12 if lead else .36,.35 if lead else .55,u)*(1.0-smoothstep(.73 if lead else .80,.90 if lead else .95,u))
		visual.pose("thigh_"+side,Vector3(-2.1*lift,0,(.25 if lead else -.25)*lift),weight)
		visual.pose("calf_"+side,Vector3(1.6*lift,0,0),weight)
		visual.pose("foot_"+side,Vector3(-.12*lift,0,0),weight)
		var contact := smoothstep(.10,.26,u)*(1.0-smoothstep(.60,.78,u)) if profile == "window" else smoothstep(0.0,.12,u)*(1.0-smoothstep(.65,.84,u))
		# On a solid top, transfer the palm from the rim to a supporting push
		# beside the hips. A window keeps its hands on the sill until release.
		var palm_travel: float = (.48 if surface!=null else .55)*smoothstep(.42,.75,u) if profile!="window" else .22*smoothstep(.30,.64,u)
		var palm_point: Vector3 = sill+normal*(.08-palm_travel)+tangent*(-.32 if lead else .32)+Vector3.UP*.03
		var palm_normal := Vector3.UP
		if surface != null:
			var palm_hit: Dictionary = surface.contact(sill-normal*(.22+palm_travel)+tangent*(-.32 if lead else .32))
			if not palm_hit.is_empty():
				palm_point = palm_hit.position+palm_hit.normal*.03
				palm_normal = palm_hit.normal
		var target: Vector3 = visual.skeleton.to_local(palm_point)
		var index: int = visual.skeleton.find_bone("hand_"+side)
		var initial_hand: Transform3D = visual.skeleton.get_bone_global_pose(index)
		var hand_basis: Basis = initial_hand.basis.orthonormalized()
		if surface != null or profile == "window":
			var palm_in: Vector3 = -palm_normal
			var fingers: Vector3 = (-normal+palm_normal*normal.dot(palm_normal)).normalized()
			var world_palm := Basis(fingers.cross(palm_in).normalized(),fingers,palm_in)
			hand_basis = visual.skeleton.global_basis.inverse()*world_palm*(visual.equipment.palm_axes[side] as Basis).inverse()
			if profile == "window": hand_basis = initial_hand.basis.orthonormalized().slerp(hand_basis.orthonormalized(),contact).orthonormalized()
			# Keep the wrist endpoint within the actual two-bone arm reach.
			# A lower broken stone can require a less horizontal palm.
			var shoulder_index: int = visual.skeleton.find_bone("upperarm_"+side)
			var elbow_index: int = visual.skeleton.find_bone("lowerarm_"+side)
			var shoulder: Vector3 = visual.skeleton.get_bone_global_pose(shoulder_index).origin
			var reach: float = visual.skeleton.get_bone_global_rest(shoulder_index).origin.distance_to(visual.skeleton.get_bone_global_rest(elbow_index).origin)+visual.skeleton.get_bone_global_rest(elbow_index).origin.distance_to(visual.skeleton.get_bone_global_rest(index).origin)-.001
			var flat_basis := hand_basis.orthonormalized()
			for attempt in 13:
				hand_basis = flat_basis.slerp(initial_hand.basis.orthonormalized(),float(attempt)/12.0).orthonormalized()
				if shoulder.distance_to(target-hand_basis*visual.equipment.palm_offsets[side])<=reach: break
		var desired_palm: Vector3 = (initial_hand*visual.equipment.palm_offsets[side]).lerp(target,contact)
		for pass_index in 5:
			visual.equipment._solve_arm(side,desired_palm-hand_basis*visual.equipment.palm_offsets[side])
			var parent: int = visual.skeleton.get_bone_parent(index)
			if surface != null or profile == "window": _forearm_roll(visual,index,hand_basis)
			var local_hand: Basis = visual.skeleton.get_bone_global_pose(parent).basis.inverse()*hand_basis
			visual.skeleton.set_bone_pose_rotation(index,local_hand.orthonormalized().get_rotation_quaternion())
			visual.skeleton.force_update_all_bone_transforms()
		visual.equipment._grasp(side,.18*contact)
		var foot_transfer: float = smoothstep(.30 if lead else .50,.50 if lead else .74,u)
		var foot_lift: float = smoothstep(.12 if lead else .36,.28 if lead else .50,u)
		if profile == "window" and deep_sill and not lead:
			foot_lift = smoothstep(.25,.42,u)
		var foot: Vector3 = sill+normal*lerpf(.65,-.65,foot_transfer)+tangent*(-.22 if lead else .22)
		foot.y = lerpf(start.y-.86,sill.y+.13,foot_lift)
		var lower_start: float = (.50 if lead else .76) if profile == "window" else .82
		var lower_end: float = (.80 if lead else .98) if profile == "window" else .98
		foot.y = lerpf(foot.y,landing.y-.86,smoothstep(lower_start,lower_end,u))
		# The second foot steps inward as the body stands, rather than leaving
		# both boots tucked at the rim until locomotion suddenly resumes.
		var settle := smoothstep(.50 if lead else .72,.82 if lead else .98,u) if profile == "window" else smoothstep(.72 if lead else .79,.94 if lead else .98,u)
		foot = foot.lerp(landing+tangent*(-.18 if lead else .18)-Vector3.UP*.86,settle)
		var sole_normal := Vector3.UP
		if surface != null and foot_transfer>.55:
			var foot_hit: Dictionary = surface.contact(foot)
			if not foot_hit.is_empty():
				foot.y = maxf(foot.y,foot_hit.position.y+.10)
				sole_normal = foot_hit.normal
		visual._horse_foot_contact(side,foot,1.0,visual.skeleton.global_basis.inverse()*-normal,sole_normal)

func _forearm_roll(visual: Node, hand_index: int, hand_basis: Basis) -> void:
	var rig: Skeleton3D = visual.skeleton
	var forearm_index := rig.get_bone_parent(hand_index)
	var forearm := rig.get_bone_global_pose(forearm_index)
	var rest_link: Basis = rig.get_bone_global_rest(forearm_index).basis.inverse()*rig.get_bone_global_rest(hand_index).basis
	var wanted: Basis = hand_basis*rest_link.inverse()
	var axis: Vector3 = (rig.get_bone_global_pose(hand_index).origin-forearm.origin).normalized()
	var reference: Vector3 = forearm.basis.x
	if absf(reference.normalized().dot(axis))>.9: reference = forearm.basis.z
	var desired: Vector3 = wanted*(forearm.basis.inverse()*reference)
	reference = (reference-axis*reference.dot(axis)).normalized()
	desired = (desired-axis*desired.dot(axis)).normalized()
	var roll := atan2(axis.dot(reference.cross(desired)),reference.dot(desired))
	var rolled: Basis = Basis(Quaternion(axis,roll))*forearm.basis
	var parent := rig.get_bone_parent(forearm_index)
	var local: Basis = rig.get_bone_global_pose(parent).basis.inverse()*rolled
	rig.set_bone_pose_rotation(forearm_index,local.orthonormalized().get_rotation_quaternion())
	rig.force_update_all_bone_transforms()
