extends Node3D
## Applies the cosmetic document motion after ordinary locomotion.
var actor: CharacterBody3D
var visual: Node3D
var solver: Node
var sheet: MeshInstance3D
var rollers: Array[MeshInstance3D] = []
var elapsed := 0.0
var closing := false
var active := false
var notice: Node3D
var previous_stowed := true
var ink: Label3D
var open_amount := 0.0
var lift_amount := 0.0
var closing_amount := 0.0
var closing_lift := 0.0
var reach_amount := 0.0
var closing_reach := 0.0
var detached := false
var edge_targets: Dictionary = {}
var reading_camera: Camera3D
var artwork: Sprite3D
var previous_camera: Camera3D
var held_page := false
var zoomed := false
const BODY_LAYER := 1 << 19
var body_layers: Dictionary = {}
var arm_proxies: Array[MeshInstance3D] = []
var arms_prepared := false

func _ready() -> void:
	actor = get_parent()
	visual = actor.get_node("VisualRoot/CharacterVisual")
	solver = actor.get_node("InteractionPoseComponent")
	process_priority = 20
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(.78,.69,.49)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = .95
	sheet = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(.38,.003,.30)
	sheet.mesh = mesh
	sheet.material_override = material
	add_child(sheet)
	ink = Label3D.new()
	ink.font = preload("res://assets/ui/fonts/MFBOldstyle-Regular.otf")
	ink.font_size = 22
	ink.pixel_size = .0009
	ink.outline_size = 0
	ink.modulate = Color(.20,.14,.08)
	ink.rotation.x = -PI*.5
	ink.position.y = .003
	sheet.add_child(ink)
	for side in [-1,1]:
		var roller := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = .020
		cylinder.bottom_radius = .020
		cylinder.height = .34
		cylinder.radial_segments = 12
		roller.mesh = cylinder
		roller.rotation.z = PI*.5
		roller.position.z = side*.15
		roller.material_override = material
		sheet.add_child(roller)
		rollers.append(roller)
	hide()
	set_process(false)

func begin(source: Node3D = null, page: Dictionary = {}) -> void:
	held_page = is_instance_valid(source) or not page.is_empty()
	previous_camera = get_viewport().get_camera_3d()
	if held_page and reading_camera == null:
		reading_camera = Camera3D.new()
		reading_camera.near = .035
		reading_camera.cull_mask &= ~BODY_LAYER
		reading_camera.fov = 55.0
		add_child(reading_camera)
	notice = source
	elapsed = 0.0
	(sheet.mesh as BoxMesh).size.z = .50 if is_instance_valid(source) else .30
	sheet.scale = Vector3.ONE
	open_amount = 0.0
	lift_amount = 0.0
	detached = false
	reach_amount = 0.0
	ink.text = source.headline+"\nDISTRICT OFFICE\n────────" if is_instance_valid(source) else "ARJUN\nTRAVELLER'S RECORD\n────────"
	ink.rotation.z = PI if held_page else 0.0
	zoomed = false
	if held_page:
		print_page(page)
	else:
		ink.pixel_size = .0009
		if artwork != null:
			artwork.hide()
	closing = false
	active = true
	previous_stowed = visual.equipment.stowed
	visual.equipment.stowed = true
	visual.equipment._refresh()
	actor.set_meta("document_busy",true)
	show()
	set_process(true)

func _set_reading_arms(enabled: bool) -> void:
	if enabled and not arms_prepared:
		arms_prepared = true
		var filter = preload("res://player/first_person_view.gd")
		for limb in visual.find_children("*", "MeshInstance3D", true, false):
			if not limb.visible or limb.mesh == null:
				continue
			var mesh: ArrayMesh = filter.arm_mesh(limb, false)
			if mesh == null:
				continue
			var arms := MeshInstance3D.new()
			arms.mesh = mesh
			arms.skin = limb.skin
			arms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arms.transform = limb.transform
			limb.get_parent().add_child(arms)
			arms.skeleton = arms.get_path_to(limb.get_node(limb.skeleton))
			arm_proxies.append(arms)
	for mesh in actor.visual_root.find_children("*", "GeometryInstance3D", true, false):
		if mesh in arm_proxies:
			continue
		if enabled:
			body_layers[mesh] = mesh.layers
			mesh.layers = BODY_LAYER
		elif body_layers.has(mesh):
			mesh.layers = body_layers[mesh]
	for arms in arm_proxies:
		arms.visible = enabled
	if not enabled:
		body_layers.clear()


func print_page(page: Dictionary) -> void:
	var art: Texture2D = page.get("art")
	if art != null:
		if artwork == null:
			artwork = Sprite3D.new()
			artwork.rotation.x = -PI * .5
			artwork.rotation.z = PI
			artwork.position.y = .003
			sheet.add_child(artwork)
		artwork.texture = art
		artwork.pixel_size = minf(.34 / art.get_width(), .26 / art.get_height())
	if artwork != null:
		artwork.visible = art != null
	var title := str(page.get("title", "Notes"))
	var body := str(page.get("body", ""))
	var wrapped := PackedStringArray()
	for paragraph in body.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			if not line.is_empty() and line.length() + word.length() > 34:
				wrapped.append(line)
				line = ""
			line += ("" if line.is_empty() else " ") + word
		wrapped.append(line)
	ink.text = title + "\n────────────\n" + "\n".join(wrapped)
	var longest := title.length()
	for row in wrapped:
		longest = maxi(longest, row.length())
	ink.pixel_size = minf(.00065, minf(.24 / (22.0 * (wrapped.size() + 2)), .31 / (14.0 * maxi(longest, 1))))


func finish() -> void:
	if not active: return
	closing_amount = open_amount
	closing_lift = lift_amount
	closing_reach = reach_amount
	closing = true
	if is_instance_valid(reading_camera) and reading_camera.current and is_instance_valid(previous_camera):
		previous_camera.make_current()
	if not body_layers.is_empty():
		_set_reading_arms(false)
	elapsed = 0.0

func _exit_tree() -> void:
	if is_instance_valid(notice): notice.paper.show()

func _process(delta: float) -> void:
	if visual.skeleton == null: return
	elapsed += delta
	if is_instance_valid(notice) and not closing:
		var facing := notice.global_position-actor.global_position
		actor.visual_root.global_rotation.y = lerp_angle(actor.visual_root.global_rotation.y,atan2(facing.x,facing.z),1.0-exp(-10.0*delta))
	var t := smoothstep(0.0,.85,elapsed)
	var weight := closing_amount*(1.0-t) if closing else t
	open_amount = weight
	if closing and elapsed >= .85:
		if is_instance_valid(notice):
			notice.paper.show()
			notice.reading = false
		visual.equipment.stowed = previous_stowed
		visual.equipment._refresh()
		actor.set_meta("document_busy",false)
		actor.set_meta("scroll_open",false)
		active = false
		hide()
		set_process(false)
		return
	var reading := visual.to_global(Vector3(0,.24,.31))
	var shoulders: Vector3 = (visual.skeleton.get_bone_global_pose(visual.skeleton.find_bone("upperarm_l")).origin + visual.skeleton.get_bone_global_pose(visual.skeleton.find_bone("upperarm_r")).origin)*.5
	reading.y = visual.skeleton.to_global(shoulders).y - .18
	var at := reading
	var basis := visual.global_basis * Basis(Vector3.RIGHT,-.40)
	if is_instance_valid(notice):
		var lift := smoothstep(.25,.85,elapsed) if not closing else closing_lift*(1.0-smoothstep(0.0,.60,elapsed))
		lift_amount = lift
		(sheet.mesh as BoxMesh).size.z = lerpf(.50, .30, lift)
		at = notice.global_position.lerp(reading,lift)
		# Posted paper is vertical; held paper is tilted toward the eyes.
		var wall_basis := notice.global_basis * Basis(Vector3.RIGHT,PI*.5)
		basis = wall_basis.orthonormalized().slerp(basis.orthonormalized(),lift)
		if not closing and elapsed >= .25:
			detached = true
			notice.paper.hide()
		if closing and detached and elapsed >= .60:
			notice.paper.show()
			detached = false
		sheet.visible = detached
	else:
		sheet.visible = true
		at = visual.to_global(Vector3(0,-.10,.22)).lerp(reading,weight)
		var length := .30 if held_page else lerpf(.035,.30,weight)
		(sheet.mesh as BoxMesh).size.z = length
		for i in rollers.size(): rollers[i].position.z = (-1.0 if i == 0 else 1.0)*length*.5
	global_transform = Transform3D(basis,at)
	if held_page and not closing and elapsed >= .85:
		var page_basis := basis.orthonormalized()
		var aspect := get_viewport().get_visible_rect().size.aspect()
		var distance := maxf(.37, .40 / maxf(aspect, .35))
		var eye := at + page_basis.y * (distance * (.78 if zoomed else 1.0)) + page_basis.z * .14
		reading_camera.look_at_from_position(eye, at, page_basis.z)
		if not reading_camera.current and get_viewport().get_camera_3d() == previous_camera:
			_set_reading_arms(true)
			reading_camera.make_current()
	for roller in rollers: roller.visible = not held_page
	ink.visible = (weight >= .72 if not is_instance_valid(notice) else detached)
	if artwork != null and artwork.visible:
		ink.hide()
	visual.pose("head",Vector3(.28,0,0),weight)
	reach_amount = closing_reach*(1.0-smoothstep(.60,.85,elapsed)) if closing else minf(elapsed/.25,1.0)
	var hand_weight := reach_amount if is_instance_valid(notice) else weight
	for side in ["l","r"]:
		var sign_x := -1.0 if side == "l" else 1.0
		var grip := Vector3(sign_x * (.18 + .012 * (lift_amount if is_instance_valid(notice) else open_amount)), -.032, 0) if held_page else Vector3(sign_x*.13,.012,sign_x*(sheet.mesh as BoxMesh).size.z*.5)
		var desired := at + basis * grip
		edge_targets[side] = desired
		var rig: Skeleton3D = visual.skeleton
		var hand_index: int = rig.find_bone("hand_"+side)
		var hand: Transform3D = rig.get_bone_global_pose(hand_index)
		var palm: Vector3 = rig.to_global(hand * visual.equipment.palm_offsets[side])
		desired = palm.lerp(desired,hand_weight)
		# Define palm orientation from the paper, then solve elbow and wrist in rig space.
		# Fingers follow the sheet, with the thumb side facing upward.
		var forward: Vector3 = (basis.z + basis.x * sign_x * .55).normalized() if held_page else basis.z
		var normal: Vector3 = basis.y
		var across: Vector3 = forward.cross(normal).normalized()
		var grip_basis: Basis = Basis(across,forward,normal) * visual.equipment.palm_axes[side].inverse()
		var initial_basis: Basis = rig.global_basis * hand.basis
		grip_basis = initial_basis.orthonormalized().slerp(grip_basis.orthonormalized(), hand_weight)
		var pole: Vector3 = rig.global_basis.inverse() * (visual.global_basis * Vector3(sign_x*.7,-.45,-.4))
		for i in 4:
			solver._set_world_basis("hand_"+side,grip_basis)
			hand = rig.get_bone_global_pose(hand_index)
			var target: Vector3 = rig.to_local(desired)-hand.basis*visual.equipment.palm_offsets[side]
			solver._solve_limb("upperarm_"+side,"lowerarm_"+side,"hand_"+side,target,pole)
			solver._set_world_basis("hand_"+side,grip_basis)
		visual.equipment._grasp(side, (.68 if held_page else .40) * hand_weight, not held_page)
