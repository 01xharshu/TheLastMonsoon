extends Node
class Builder extends Node3D:
	var stone := StandardMaterial3D.new()
	var wood := StandardMaterial3D.new()
	var ochre := StandardMaterial3D.new()
	var plaster := StandardMaterial3D.new()
	var tile := StandardMaterial3D.new()
	var layout = preload("res://world/suryagarh/landscape_layout.gd").new()
	func material(color: Color) -> Material:
		var result := StandardMaterial3D.new()
		result.albedo_color=color
		return result
	func piece(parent: Node3D, label: String, at: Vector3, size: Vector3, mat: Material, solid := true) -> Node3D:
		var node := Node3D.new()
		node.name=label
		node.position=at
		parent.add_child(node,true)
		if solid:
			var body := StaticBody3D.new()
			var collision := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size=size
			collision.shape=shape
			body.add_child(collision)
			node.add_child(body)
		return node

class Detail extends RefCounted:
	var roof_straw := StandardMaterial3D.new()
	func _cylinder(parent: Node3D, label: String, at: Vector3, radius: float, height: float, mat: Material, solid: bool) -> void:
		var node := Node3D.new()
		node.name=label
		node.position=at
		parent.add_child(node)

class Village extends RefCounted:
	var settlement: Node
	var earth: Material
	var fabric: Array
	var house_detail
	var roots: Array[Node3D] = []
	func _root(label: String, point: Vector2) -> Node3D:
		var node := Node3D.new()
		node.name=label
		node.position=Vector3(point.x,0,point.y)
		settlement.add_child(node)
		roots.append(node)
		return node

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var builder := Builder.new()
	add_child(builder)
	var village := Village.new()
	village.settlement=builder
	village.earth=builder.ochre
	village.fabric=[builder.wood,builder.plaster,builder.ochre]
	village.house_detail=Detail.new()
	preload("res://world/suryagarh/settlements/village_social_places.gd").new().build(village)
	var estate := builder.get_node("BhairavpurLandownerEstate")
	var errors: Array[String]=[]
	if estate.get_meta("livelihood","")!="landholding estate":errors.append("missing livelihood")
	var bins:=0
	for child in estate.get_children():
		if not child.name.begins_with("GrainBin"):continue
		bins+=1
		if absf(child.position.x-13)<2.2 and absf(child.position.z-6)<2.0:errors.append("bin intersects bed")
	if bins!=6:errors.append("incorrect bin count")
	if not estate.has_node("EstateLivelihoodKit/ProduceSortingDeck"):errors.append("missing sorting deck")
	if not estate.has_node("EstateLivelihoodKit/PrivateFrontScreenA"):errors.append("missing privacy screen")
	var positions: Array[Vector3]=[]
	for child in estate.get_children():
		if child.name.begins_with("GrainBin"):positions.append(child.position)
	for i in positions.size():
		for j in range(i+1,positions.size()):
			if absf(positions[i].x-positions[j].x)<2.0 and absf(positions[i].z-positions[j].z)<2.0:errors.append("bins overlap")
		if positions[i].z+1.0>13.775:errors.append("bin intersects rear wall")
		if absf(positions[i].z-9.2)<1.07 and positions[i].x>8.2:errors.append("bin intersects privacy screen")
	var merchant := Node3D.new()
	merchant.name="MerchantHousehold"
	builder.add_child(merchant)
	preload("res://world/suryagarh/settlements/merchant_trade_kit.gd").new().furnish(builder,merchant)
	var trade := merchant.get_node("MerchantTradeKit")
	if trade.find_children("TradeGrain*", "StaticBody3D", true, false).size()!=8:errors.append("incorrect stored sack count")
	if trade.find_children("SharedTradeSacks*", "MultiMeshInstance3D", true, false).size()!=2:errors.append("sack batches missing")
	for sack in trade.find_children("TradeGrain*", "StaticBody3D", true, false):
		if sack.position.x>21.0 or sack.position.z>-25.0:errors.append("sack blocks central aisle")
	print("HOUSEHOLD LIVELIHOOD ","PASS" if errors.is_empty() else "FAIL "+str(errors)," bins=",positions)
	get_tree().quit(0 if errors.is_empty() else 1)
