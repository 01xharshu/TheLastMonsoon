extends RefCounted
## Existing low shop paving is support, unlike the adjoining walls and counters.
const Ground = preload("res://world/suryagarh/tree_trunk_collision.gd")
static func configure(world:Node) -> void:
	if world==null or world.has_meta("city_shop_support_registered"):return
	var complete:=true
	for shop in ["VillageShop","CityShop"]:
		for surface in ["StoneFloor","VerandaFloor"]:
			var floor:=world.get_node_or_null("ProvisionShops/"+shop+"/Building/"+surface)
			if floor==null:complete=false;continue
			for body:CollisionObject3D in floor.find_children("*","CollisionObject3D",true,false):
				Ground.register_terrain_support(world,body)
	if complete:world.set_meta("city_shop_support_registered",true)
