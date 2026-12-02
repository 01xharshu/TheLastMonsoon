extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var errors: Array[String] = []
	var actors: Array[Node3D] = []
	for i in 2:
		var actor := load("res://characters/npcs/mangal/mangal_actor.tscn").instantiate() as Node3D
		root.add_child(actor)
		actor.set_process(false)
		actors.append(actor)
		if actor.setup_error != "": errors.append(actor.setup_error)
	if not errors.is_empty():
		printerr(errors); quit(1); return
	var a = actors[0]
	var b = actors[1]
	if a.animation_tree.tree_root == b.animation_tree.tree_root: errors.append("Shared graph")
	var skeleton := a.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var thigh := skeleton.find_bone("thigh_l")
	a.set_move_speed(a.walk_speed)
	a.step_motion(.1)
	if not is_equal_approx(a.locomotion_blend, .5): errors.append("Start blend")
	a.step_motion(.1)
	var before := skeleton.get_bone_pose_rotation(thigh)
	a.step_motion(.15)
	if absf(before.dot(skeleton.get_bone_pose_rotation(thigh))) > .99999: errors.append("No walk motion")
	for mode in ["Listen", "Speak", "Locomotion"]:
		if not a.set_story_state(mode): errors.append("Rejected valid state")
		for frame in 100: a.step_motion(1.0/30.0)
		if mode in ["Listen", "Speak"]:
			var probe := skeleton.find_bone("neck_01" if mode == "Listen" else "upperarm_r")
			var pose := skeleton.get_bone_pose_rotation(probe)
			a.step_motion(.25)
			if absf(pose.dot(skeleton.get_bone_pose_rotation(probe))) > .999999: errors.append("No story motion: " + mode)
			if not is_zero_approx(a.locomotion_blend): errors.append("Dialogue kept walking")
		if a.playback.get_current_node() != mode: errors.append("Travel failed: " + mode)
		if b.playback.get_current_node() != "Locomotion" or not is_zero_approx(b.locomotion_blend): errors.append("Instance independence")
	if not is_equal_approx(a.locomotion_blend, 1.0): errors.append("Walk resume")
	a.set_move_speed(0)
	for frame in 15: a.step_motion(1.0/30.0)
	if not is_zero_approx(a.locomotion_blend): errors.append("Stop blend")
	if a.set_story_state("Invalid"): errors.append("Invalid state accepted")
	var report := {"passed":errors.is_empty(),"errors":errors,"states":["Locomotion","Listen","Speak"],"independent_instances":2,"scope":"runtime blending, live thigh motion, looping, story transitions, resume and stop; cloth/contact unapproved"}
	print("MANGAL_TREE ",JSON.stringify(report))
	quit(0 if errors.is_empty() else 1)
