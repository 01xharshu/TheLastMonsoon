extends SceneTree
## Actual MPFB-driven bullock cart at the recorded Government House wall jam.
class FixtureWorld extends Node3D:
	var layout=preload("res://world/suryagarh/landscape_layout.gd").new()
var errors:Array[String]=[]
func _initialize() -> void: run.call_deferred()
func solid(parent:Node, label:String, at:Vector3, size:Vector3) -> StaticBody3D:
	var body:=StaticBody3D.new();body.name=label;body.position=at
	var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size;shape.shape=box;body.add_child(shape);parent.add_child(body)
	return body
func run() -> void:
	var world:=FixtureWorld.new();root.add_child(world);current_scene=world
	var clock:=preload("res://world/suryagarh/systems/game_time_system.gd").new();clock.name="GameTimeSystem";clock.clock_paused=true;world.add_child(clock)
	solid(world,"GroundCollision",Vector3(-350,8.44,-18),Vector3(200,.2,80))
	solid(world,"NorthWallRight",Vector3(-339,11.24,-18),Vector3(90,5.4,1.2))
	var cart:=preload("res://vehicles/bullock_cart.gd").new()
	cart.position=Vector3(-380.7074,8.540001,-20.56758);cart.rotation.y=1.28663194;world.add_child(cart)
	for frame in 5:await physics_frame
	var start:=cart.global_position
	var layers:=Vector2i(cart.boarding.collision_body.collision_layer,cart.boarding.collision_body.collision_mask)
	var journey:=preload("res://world/suryagarh/city_cart_journey.gd").new();journey.configure(cart);journey.retreat_remaining=2.5
	journey.ground_collision_mask=preload("res://world/suryagarh/tree_trunk_collision.gd").TERRAIN_SUPPORT_LAYER
	preload("res://world/suryagarh/tree_trunk_collision.gd").configure_terrain_support(cart)
	var used_forward:=false
	for frame in 480:
		await physics_frame
		journey.retreat(1.0/60.0)
		used_forward=used_forward or journey.recovery_sign<0
		if not cart.boarding._clearance_at(cart.global_position):errors.append("escape entered solid geometry");break
		if absf(cart.global_position.y-start.y)>.01:errors.append("escape lost floor support");break
		if journey.retreat_remaining<=0:break
	if not used_forward:errors.append("blocked reverse never tried forward clearance")
	if cart.global_position.z>=start.z-.3:errors.append("cart did not move away from north wall")
	if journey.retreat_remaining>0 or journey.distance_travelled<2:errors.append("bounded recovery did not finish with real travel")
	if layers!=Vector2i(cart.boarding.collision_body.collision_layer,cart.boarding.collision_body.collision_mask):errors.append("recovery changed collision")
	print("CITY CART WALL ESCAPE ",JSON.stringify({"passed":errors.is_empty(),"errors":errors,"start":str(start),"end":str(cart.global_position),"travel":journey.distance_travelled,"used_forward":used_forward}))
	journey.free()
	await root.get_node("SaveManager").quit_game(0 if errors.is_empty() else 1)
