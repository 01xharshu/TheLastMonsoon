extends SceneTree
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var scene=load("res://world/mangal_hideout/hideout.tscn").instantiate()
	root.add_child(scene);current_scene=scene
	for frame in 6:await process_frame
	assert(scene.player!=null and scene.mentor.setup_error=="")
	var d=scene.director
	assert(d.phase=="waiting")
	d.begin_demo();assert(not scene.player.is_physics_processing())
	d.begin_practice();assert(scene.player.is_physics_processing() and d.lesson==0)
	assert(scene.player.inventory.has_item("enfield"))
	assert(d.phase=="practice")
	# The designated target, not a raw attack input, is the lesson's success event.
	scene.target.take_damage(60)
	assert(d.lesson==0,"Unverified target damage advanced practice")
	var first_rifle=scene.player.get_node("RifleCombat")
	var camera=scene.player.get_node("CameraPivot/SpringArm3D/Camera3D")
	for frame in 5:await physics_frame
	camera.look_at(scene.target.global_position)
	first_rifle.aiming=true
	first_rifle.fire()
	assert(d.lesson==1 and d.phase=="demonstration")
	d.begin_practice()
	var rifle=scene.player.get_node("RifleCombat")
	rifle.start_reload();assert(rifle.reload_remaining>0)
	d._process(.01);assert(d.reload_started)
	rifle._process(5.1);d._process(.01)
	assert(d.phase=="complete" and rifle.rounds==1 and scene.player.is_physics_processing())
	await create_timer(1.1).timeout
	print("MANGAL_HIDEOUT PASS: real player rig, demo/skip control restore, equipment/ammo, designated target hit and actual reload completion")
	await root.get_node("SaveManager").quit_game(0)
