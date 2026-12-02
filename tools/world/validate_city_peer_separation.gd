extends SceneTree
const Recovery=preload("res://world/suryagarh/city_contact_recovery.gd")
func _initialize() -> void:run.call_deferred()
func person(world:Node,at:Vector3) -> Node3D:
	var actor:Node3D=load("res://characters/npcs/indian/indian_street_actor.gd").new()
	actor.set("movement_enabled",false);actor.set("ground_height",func(_x:float,_z:float)->float:return 0.0)
	actor.position=at
	actor.add_child(preload("res://characters/human_scene.gd").instantiate("res://characters/npcs/street_residents/male_01.glb",false))
	world.add_child(actor);actor.set_process(false)
	return actor
func box(parent:Node,at:Vector3,size:Vector3) -> StaticBody3D:
	var body:=StaticBody3D.new();body.position=at
	var collision:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;collision.shape=shape;body.add_child(collision);parent.add_child(body)
	return body
func run() -> void:
	var world:=Node3D.new();root.add_child(world);current_scene=world
	var clock:=preload("res://world/suryagarh/systems/game_time_system.gd").new();clock.name="GameTimeSystem";clock.clock_paused=true;world.add_child(clock)
	var floor:=box(world,Vector3(0,-.05,0),Vector3(20,.1,20));floor.name="GroundCollision"
	var a:=person(world,Vector3.ZERO);var b:=person(world,Vector3(.25,0,0))
	var body:PhysicsBody3D=a.get("body_collider");var other:PhysicsBody3D=b.get("body_collider")
	for frame in 4:await physics_frame
	var before:=b.global_position
	var small_step:=Recovery.separate_capsules(a,body,1.0/60.0)
	var moved:=small_step+Recovery.separate_capsules(a,body,.5)
	var errors:Array[String]=[]
	if small_step<=0 or small_step>.014:errors.append("nearby recovery exceeded physical-frame motion")
	if moved<=0 or moved>.41:errors.append("bounded separation did not execute")
	if a.global_position.distance_to(b.global_position)<.59:errors.append("peer overlap remained")
	if b.global_position!=before:errors.append("recovery moved the other actor")
	if absf(a.position.y)>.001:errors.append("support changed")
	for frame in 2:await physics_frame
	if Recovery.separate_capsules(a,body,.5)!=0:errors.append("clear actor kept moving")
	a.position=Vector3.ZERO;body.force_update_transform()
	box(world,Vector3(-.4,1,0),Vector3(.2,2,2))
	for frame in 2:await physics_frame
	if Recovery.separate_capsules(a,body,.5)!=0 or a.position!=Vector3.ZERO:errors.append("separation crossed a wall")
	a.position=Vector3(-15,0,0);b.position=Vector3(-14.75,0,0);body.force_update_transform();other.force_update_transform()
	for frame in 2:await physics_frame
	if Recovery.separate_capsules(a,body,.5)!=0 or a.position!=Vector3(-15,0,0):errors.append("unsupported movement accepted")
	if body.collision_layer!=1 or body.collision_mask!=1 or other.collision_layer!=1:errors.append("collision changed")
	print("CITY PEER SEPARATION ",JSON.stringify({"passed":errors.is_empty(),"errors":errors,"separated_distance":moved}))
	await root.get_node("SaveManager").quit_game(0 if errors.is_empty() else 1)
