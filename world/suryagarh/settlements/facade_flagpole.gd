extends RefCounted
## One projecting banner connects two adjacent upper bays.
static func install(building: Node3D, timber: Material, iron: Material) -> void:
	var wall: float = building.width * .5
	var floor_y: float = building.floor_y
	var source := _portal(building, "UpperFlagDeparture", Vector3(wall, floor_y + 1.30, 4), timber, false)
	var entry := _portal(building, "UpperFlagEntry", Vector3(wall, floor_y + 1.30, 0), timber, true)
	# Existing piers are at z=2 and z=6 on this wall. The banner bracket
	# sits over the pier between the open bays.
	var anchor := Marker3D.new()
	anchor.name = "UpperWindowFlagpole"
	anchor.position = Vector3(wall + 1.26, floor_y + 2.06, 2)
	anchor.set_meta("swing_window", entry)
	building.add_child(anchor)
	anchor.add_to_group("traversal_swing_bars")
	source.set_meta("departure_bar", anchor)
	building.piece(building, "FlagpoleWallPlate", Vector3(wall + .28, floor_y + 1.79, 2),
		Vector3(.09, .82, .24), iron, false)
	var brace: Node3D = building.piece(building, "FlagpoleKneeBrace", Vector3(wall+.64,floor_y+1.75,2),
		Vector3(.79,.12,.12), timber, false)
	brace.rotation.z = .66
	var pole := StaticBody3D.new()
	pole.name = "FlagpoleTimber"
	anchor.add_child(pole)
	pole.position.x = -.26
	pole.rotation.z = PI * .5
	var timber_mesh := CylinderMesh.new()
	timber_mesh.top_radius = .055
	timber_mesh.bottom_radius = .07
	timber_mesh.height = 1.48
	timber_mesh.radial_segments = 12
	var mesh := MeshInstance3D.new()
	mesh.mesh = timber_mesh
	mesh.material_override = timber
	pole.add_child(mesh)
	var shape := CylinderShape3D.new()
	shape.radius = .065
	shape.height = timber_mesh.height
	var collision := CollisionShape3D.new()
	collision.shape = shape
	pole.add_child(collision)
	var cloth := MeshInstance3D.new()
	cloth.name = "HangingCompanyFlag"
	var textile := QuadMesh.new()
	textile.size = Vector2(.52, .81)
	cloth.mesh = textile
	cloth.position = Vector3(-.70, -.43, 0)
	var material := StandardMaterial3D.new()
	material.albedo_texture = preload("res://assets/props/flags/eic/prop_eic_checkpoint_flag_01_TLM_EIC_Flag_1801.png")
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = .96
	cloth.material_override = material
	anchor.add_child(cloth)

static func _portal(building: Node3D, label: String, at: Vector3, timber: Material, closed: bool) -> Marker3D:
	var marker := preload("res://world/suryagarh/settlements/upper_traversal_window.gd").new()
	marker.name = label
	marker.position = at
	building.add_child(marker)
	marker.add_to_group("upper_traversal_windows")
	building.piece(marker, "TimberSill", Vector3(.04, -.025, 0), Vector3(.67, .10, 2.16), timber)
	for side in [-1.0, 1.0]:
		building.piece(marker, "WindowJamb", Vector3(.19, 1.0, side * 1.12), Vector3(.14, 2, .13), timber)
	marker.shutter = building.piece(marker, "WindowShutters", Vector3(.30, 1.0, 0), Vector3(.12, 1.94, 2.13), timber)
	marker.set_open(not closed)
	return marker
