extends Node3D
## Temporary west-bank cloth-traders' stop. Errands owns all job/save state.
const Shelter = preload("res://world/suryagarh/settlements/field_canvas_shelter.gd")
const Terrain = preload("res://world/suryagarh/tree_trunk_collision.gd")
const CRATE = preload("res://objects/household/storage/crate.tscn")

func install(errands: Node3D) -> void:
	name = "RiverMerchantCamp"
	set_meta("parking_label", "Riverside Merchant Camp")
	var layout: RefCounted = errands.get_parent().layout
	global_position = select_camp_ground(layout)
	var wood := material(Color(.24,.135,.075))
	var canvas := material(Color(.57,.48,.31))
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	var darker := material(Color(.39,.40,.29))
	darker.cull_mode = BaseMaterial3D.CULL_DISABLED
	Shelter.pitch(self,Vector3(-5,0,2),Vector2(3.2,2.3),canvas,wood,ground)
	Shelter.pitch(self,Vector3(5,0,-3),Vector2(2.6,1.9),darker,wood,ground)
	for offset: Vector3 in [Vector3(-6,0,1),Vector3(-5,0,2),Vector3(6,0,-3)]:
		var crate := CRATE.instantiate() as Node3D
		add_child(crate)
		crate.global_position = ground(to_global(offset))
		crate.rotation.y = offset.x * .13
	var jobs := [
		["river_traders", "RiverClothMerchant", Vector3(-2,0,1.5), "record_clerk"],
		["river_trader_partner", "RiverMerchantPartner", Vector3(6.05,0,-1), "village_woman"],
		["river_trader_porter", "RiverMerchantPorter", Vector3(-5,0,4.8), "village_farmer"],
	]
	for job in jobs:
		await get_tree().process_frame
		var at := ground(to_global(job[2]))
		errands._person(job[0],job[1],at,job[3])
		errands.floor_levels[job[0]] = at.y

# Pick a dry, relatively level footprint on the same river reach. Lower
# riverside slopes are scenery rather than usable standing space for stalls.
func select_camp_ground(layout: RefCounted) -> Vector3:
	var best := Vector3.ZERO
	var best_score := INF
	var samples := [Vector2(-7,3),Vector2(-4,0),Vector2(0,0),Vector2(7,-4),Vector2(2,8)]
	for along in [0.0,-15.0,15.0,-30.0,30.0]:
		var z: float = 405.0 + along
		var bank: float = layout.river_x(z) - layout.river_width(z)
		for inland in [31.0,45.0,57.0,70.0,83.0]:
			var center := Vector3(bank-float(inland),0,z)
			var minimum := INF
			var maximum := -INF
			for offset: Vector2 in samples:
				var y := ground(center + Vector3(offset.x,0,offset.y)).y
				minimum = minf(minimum,y)
				maximum = maxf(maximum,y)
			var score: float = (maximum-minimum) + absf(along)*.015 + (float(inland)-31.0)*.011
			if score < best_score:
				best_score = score
				best = center
	return ground(best)

func ground(point: Vector3) -> Vector3:
	var trace := PhysicsRayQueryParameters3D.create(Vector3(point.x,220,point.z),Vector3(point.x,-30,point.z),Terrain.TERRAIN_SUPPORT_LAYER)
	var result := get_world_3d().direct_space_state.intersect_ray(trace)
	if not result.is_empty():
		return result.position
	var layout: RefCounted = get_parent().get_parent().layout
	return Vector3(point.x,layout.height(point.x,point.z),point.z)

func material(tint: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = tint
	result.roughness = 1.0
	return result
