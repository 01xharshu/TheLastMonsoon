extends Node3D
## Camera-local arms reuse Arjun's skin, rig poses, and held equipment.
## The world body never rotates in response to this view model.
const Equipment = preload("res://player/arjun_equipment.gd")
var source: Node3D
var skeleton: Skeleton3D
var equipment: Node3D
var arm_mesh_count := 0
var carried_mango: MeshInstance3D
var chacha_spear: Node3D

func setup(character: Node3D) -> void:
	source = character
	var model = preload("res://characters/arjun/arjun.glb").instantiate()
	add_child(model)
	model.rotation.y = PI
	model.position = Vector3(0, -1.46, -0.28)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for animation in model.find_children("*", "AnimationPlayer", true, false):
		animation.stop()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		_keep_arms(node)
	equipment = Equipment.new()
	add_child(equipment)
	equipment.inventory = source.actor.inventory
	equipment.setup(skeleton)
	chacha_spear=equipment.attach_at_rest("hand_r",preload("res://environment/weapons/period_spear/period_spear.glb"),Transform3D.IDENTITY,"ChachaSpearView")
	chacha_spear.hide()
	# Update after the world animation has applied its weapon grip.
	process_priority = 12

func _keep_arms(node: MeshInstance3D) -> void:
	var mesh := arm_mesh(node)
	if mesh == null:
		node.hide()
		return
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm_mesh_count += 1

static func arm_mesh(node: MeshInstance3D, include_forearms := true) -> ArrayMesh:
	if node.skin == null:
		return null
	var arm_binds: Dictionary = {}
	for i in node.skin.get_bind_count():
		var bone := String(node.skin.get_bind_name(i))
		if (include_forearms and bone.begins_with("lowerarm_")) or bone.begins_with("hand_") or bone.begins_with("thumb_") or bone.begins_with("index_") or bone.begins_with("middle_") or bone.begins_with("ring_") or bone.begins_with("pinky_"):
			arm_binds[i] = true
	var mesh := ArrayMesh.new()
	for surface in node.mesh.get_surface_count():
		var arrays := node.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if arrays[Mesh.ARRAY_WEIGHTS] == null or arrays[Mesh.ARRAY_BONES] == null:
			continue
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		if weights.is_empty():
			continue
		var count: int = weights.size() / vertices.size()
		var keep := PackedByteArray()
		keep.resize(vertices.size())
		for v in vertices.size():
			var arm_weight := 0.0
			for w in count:
				if arm_binds.has(joints[v * count + w]): arm_weight += weights[v * count + w]
			keep[v] = 1 if arm_weight > 0.55 else 0
		if indices.is_empty():
			for v in vertices.size(): indices.append(v)
		var filtered := PackedInt32Array()
		for triangle in range(0, indices.size(), 3):
			if keep[indices[triangle]] and keep[indices[triangle + 1]] and keep[indices[triangle + 2]]:
				filtered.append_array(indices.slice(triangle, triangle + 3))
		if filtered.is_empty(): continue
		arrays[Mesh.ARRAY_INDEX] = filtered
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if count == 8 else 0
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		mesh.surface_set_material(mesh.get_surface_count() - 1, node.get_active_material(surface))
	return mesh if mesh.get_surface_count() > 0 else null

func _process(_delta: float) -> void:
	if not visible or skeleton == null: return
	for i in skeleton.get_bone_count():
		skeleton.set_bone_pose_rotation(i, source.skeleton.get_bone_pose_rotation(i))
		skeleton.set_bone_pose_position(i, source.skeleton.get_bone_pose_position(i))
	var kit: Node=source.actor.get_node_or_null("ChachaKit")
	chacha_spear.visible=kit != null and kit.active and kit.spear.visible
	if chacha_spear.visible:chacha_spear.transform=kit.spear.transform
	equipment.selected = source.equipment.selected
	equipment.stowed = source.equipment.stowed
	equipment._refresh()
	equipment.reload_progress = source.equipment.reload_progress
	equipment.enfield_hand.transform = source.equipment.enfield_hand.transform
	equipment.double_hand.transform = source.equipment.double_hand.transform
	equipment.animate_ramrod()
	equipment.enfield_cartridge.call("update_loading", int(equipment.selected), equipment.stowed, equipment.reload_progress, equipment.enfield_hand)
	# Only held weapons belong in the camera view; carried weapons stay on the body.
	equipment.talwar_waist.hide()
	equipment.enfield_back.hide()
	equipment.bow_back.hide()
	equipment.quiver_back.hide()
	equipment.pistol_hip.hide()
	if equipment.bow_hand and source.equipment.bow_hand:
		equipment.bow_hand.set_draw_fraction(source.equipment.bow_hand.draw_fraction)

	var pickup = source.actor.get_node("InteractionPoseComponent")
	if carried_mango == null:
		carried_mango = MeshInstance3D.new()
		carried_mango.mesh = pickup.carried_mango.mesh
		carried_mango.material_override = pickup.carried_mango.material_override
		add_child(carried_mango)
	carried_mango.visible = pickup.carried_mango.visible
	carried_mango.mesh = pickup.carried_mango.mesh
	carried_mango.material_override = pickup.carried_mango.material_override
	if carried_mango.visible:
		skeleton.force_update_all_bone_transforms()
		var hand_index := skeleton.find_bone("hand_r")
		var world_hand: Transform3D = source.skeleton.global_transform * source.skeleton.get_bone_global_pose(hand_index)
		var hand_offset: Transform3D = world_hand.affine_inverse() * pickup.carried_mango.global_transform
		carried_mango.global_transform = skeleton.global_transform * skeleton.get_bone_global_pose(hand_index) * hand_offset
