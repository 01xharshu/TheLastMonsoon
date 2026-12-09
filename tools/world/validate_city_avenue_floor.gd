extends SceneTree
## Actual MPFB walker crossing the authored Government House carriage avenue's 9cm rise.
class FixtureWorld extends Node3D:
	var layout=preload("res://world/suryagarh/landscape_layout.gd").new()
func _initialize() -> void:run.call_deferred()
func floor_body(parent:Node, at:Vector3, size:Vector3) -> StaticBody3D:
	var body:=StaticBody3D.new();body.position=at
	var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size;shape.shape=box;body.add_child(shape);parent.add_child(body)
	return body
func run() -> void:
	var world:=FixtureWorld.new();root.add_child(world);current_scene=world
	var clock:=preload("res://world/suryagarh/systems/game_time_system.gd").new();clock.name="GameTimeSystem";world.add_child(clock);clock.total_game_minutes=600;clock.clock_paused=true;clock._update_readable_time(true)
	var ground:=floor_body(world,Vector3(-390,8.44,-20),Vector3(40,.2,130));ground.name="GroundCollision"
	var parent:Node=world
	for label in ["Settlement","GovernmentHouse","CarriageAvenue"]:
		var node:=Node3D.new();node.name=label;parent.add_child(node);parent=node
	var avenue:=floor_body(parent,Vector3(-390,8.575,-68),Vector3(10,.11,101))
	var wall:=floor_body(world,Vector3(-380,10,-10),Vector3(7,3,.24))
	var actor:=preload("res://characters/npcs/indian/indian_street_actor.gd").new();actor.movement_enabled=false;actor.position=Vector3(-383,8.54,-19.8);actor.ground_height=world.layout.height
	actor.add_child(preload("res://characters/human_scene.gd").instantiate("res://characters/npcs/street_residents/male_01.glb",false));world.add_child(actor)
	var points:Array[Vector2]=[Vector2(-383,-19.8),Vector2(-397,-19.8)]
	var journey:Node=load("res://world/suryagarh/city_street_journey.gd").new();journey.configure(actor,points,0);actor.add_child(journey)
	var peak:=actor.position.y
	for frame in 1200:
		await physics_frame
		peak=maxf(peak,actor.position.y)
		if journey.visits>0:break
	var errors:Array[String]=[]
	var support_layer:int=preload("res://world/suryagarh/tree_trunk_collision.gd").TERRAIN_SUPPORT_LAYER
	if journey.visits==0:errors.append("walker did not cross avenue")
	if absf(peak-8.63)>.01:errors.append("walker did not use raised floor support")
	if (avenue.collision_layer&1)==0 or (avenue.collision_layer&support_layer)==0:errors.append("floor lost collision or support")
	if (wall.collision_layer&support_layer)!=0:errors.append("wall was misclassified as support")
	print("CITY AVENUE FLOOR ",JSON.stringify({"passed":errors.is_empty(),"errors":errors,"end":str(actor.global_position),"peak_y":peak,"walked":journey.distance_walked,"visits":journey.visits}))
	await root.get_node("SaveManager").quit_game(0 if errors.is_empty() else 1)
