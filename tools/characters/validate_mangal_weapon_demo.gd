extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var actor=load("res://characters/npcs/mangal/mangal_actor.tscn").instantiate()
	root.add_child(actor);actor.set_process(false)
	var errors: Array[String]=[]
	var samples := {}
	if actor.setup_error != "" or actor.weapon_demo.gun == null:
		printerr("Mentor setup failed");quit(1);return
	for mode in ["Ready","Aim","Fire","Reload"]:
		actor.set_weapon_demo(mode)
		var worst := 0.0
		for frame in (360 if mode=="Reload" else 30):
			actor.step_motion(1.0/30.0)
			for error in actor.weapon_demo.contact_errors().values():worst=maxf(worst,error)
		samples[mode]=worst
		if worst>.02:errors.append(mode+": palm target error > 2cm")
		if mode in ["Fire","Reload"] and not actor.weapon_demo.completed:errors.append(mode+": not completed")
	actor.set_weapon_demo("Reload")
	actor.weapon_demo.elapsed=actor.weapon_demo.reload_duration*.2
	actor.step_motion(0.0)
	if not actor.weapon_demo.cartridge.visible or not actor.weapon_demo.pinch_loading:errors.append("Cartridge phase missing")
	actor.weapon_demo.elapsed=actor.weapon_demo.reload_duration*.4
	actor.step_motion(0.0)
	if actor.weapon_demo.cartridge.visible:errors.append("Cartridge persisted into ramrod phase")
	actor.set_weapon_demo("None");actor.step_motion(.3)
	if actor.weapon_demo.gun.visible:errors.append("Hidden weapon visible")
	var report={"passed":errors.is_empty(),"errors":errors,"worst_palm_target_m":samples,"scope":"palm/pinch target reach, cartridge visibility and timers only; fingers, stock/cheek and complete historical reload review open"}
	print("MANGAL_WEAPON ",JSON.stringify(report));quit(0 if errors.is_empty() else 1)
