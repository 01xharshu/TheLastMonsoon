extends RefCounted
## Retained goods storage for the existing merchant receiving building.
const Sack = preload("res://objects/household/grain_sack.tscn")

func furnish(builder: Node, home: Node3D) -> void:
	if home.has_node("MerchantTradeKit"):
		return
	var kit := Node3D.new()
	kit.name = "MerchantTradeKit"
	home.add_child(kit)
	home.set_meta("trade_flow", ["receiving store", "merchant office"])
	# The store is at (23, -24); keep its front ramp and central aisle clear.
	builder.piece(kit, "RaisedGoodsDeck", Vector3(19.5, .52, -26), Vector3(2.4, .10, 1.3), builder.wood)
	for x in [18.55, 20.45]:
		for z in [-26.45, -25.55]:
			builder.piece(kit, "StoreLeg", Vector3(x, .375, z), Vector3(.12, .21, .12), builder.wood)
	for i in 8:
		var sack: Node3D = Sack.instantiate()
		sack.name = "TradeGrain%d" % i
		kit.add_child(sack)
		sack.position = Vector3(18.6 + float(i % 4) * .55, .57, -26.25 + float(i / 4) * .50)
		sack.set_meta("contents", "stored grain; local species unresolved")
	# Batch the two sack surfaces while retaining individual collision bodies.
	var groups: Dictionary = {}
	for sack in kit.find_children("TradeGrain*", "StaticBody3D", true, false):
		for mesh in sack.get_children():
			if not mesh is MeshInstance3D:
				continue
			if not groups.has(mesh.mesh):
				groups[mesh.mesh] = []
			groups[mesh.mesh].append(kit.global_transform.affine_inverse() * mesh.global_transform)
			mesh.hide()
	for source: Mesh in groups:
		var batch := MultiMeshInstance3D.new()
		batch.name = "SharedTradeSacks"
		batch.multimesh = MultiMesh.new()
		batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		batch.multimesh.mesh = source
		batch.multimesh.instance_count = groups[source].size()
		for i in groups[source].size():
			batch.multimesh.set_instance_transform(i, groups[source][i])
		batch.visibility_range_end = 120
		batch.visibility_range_end_margin = 10
		kit.add_child(batch, true)
