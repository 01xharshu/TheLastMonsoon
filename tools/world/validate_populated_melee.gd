extends SceneTree

const WORLD := "res://world/suryagarh/suryagarh_world.tscn"
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	print("POPULATED MELEE ", "PASS " if condition else "FAIL ", label)
	if not condition:
		failures.append(label)

func run() -> void:
	var world: Node3D = load(WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	var deadline := Time.get_ticks_msec() + 80000
	while Time.get_ticks_msec() < deadline:
		var story := world.get_node_or_null("DevStory")
		if story != null and story.configured:
			break
		await process_frame
	var station := world.get_node_or_null("Settlement/DistrictPolice") as Node3D
	var officer := station.get_node_or_null("ThanaStaff/Burkundaz") as Node3D if station != null else null
	if officer == null:
		check(false, "authored Burkundaz loaded")
		quit(1)
		return
	var player := world.get_node("Player") as CharacterBody3D
	var opening := world.get_node_or_null("OpeningSequence")
	if opening != null:
		opening.skip_cinematic()
	player.get_node("UI/HUDRoot/MorningTutorial").restore_step(11)
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	var visual := player.get_node("VisualRoot/CharacterVisual")
	var vitality := officer.get_node("Vitality")
	var combat := player.get_node("CombatInput")
	var pivot := player.get_node("CameraPivot") as Node3D
	var camera := pivot.get_node("SpringArm3D/Camera3D") as Camera3D
	var forward := station.global_basis.z
	var base := station.to_global(Vector3(2, 0, 14))
	var ground := PhysicsRayQueryParameters3D.create(base + Vector3.UP * 2.0, base - Vector3.UP * 3.0, 1)
	var floor_hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(ground)
	if floor_hit.is_empty():
		check(false, "Thana encounter has physical floor")
		quit(1)
		return
	base = floor_hit.position
	player.global_position = base + Vector3.UP * 0.94
	var visual_root := player.get_node("VisualRoot") as Node3D
	visual_root.global_rotation.y = atan2(forward.x, forward.z)
	pivot.global_rotation = Vector3(0.0, atan2(-forward.x, -forward.z), 0.0)
	camera.rotation = Vector3.ZERO
	camera.make_current()
	for frame in 10:
		await physics_frame
	check(player.is_on_floor(), "Arjun is supported by the station floor")
	check(visual.retargeted_melee.has_animation("knife") and visual.retargeted_melee.has_animation("sword"), "populated player carries both library clips")
	officer.global_position = base + forward
	officer.global_rotation.y = atan2(-forward.x, -forward.z)
	for item in ["utility_knife", "talwar"]:
		player.inventory.add_item(item, 1)
	visual.equipment.selected = 4
	visual.equipment.stowed = false
	visual.equipment._refresh()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for frame in 2:
		await physics_frame
	var before: float = vitality.health
	var knife := player.get_node("KnifeStrike")
	combat.single_attack()
	check(knife.elapsed >= 0.0, "normal attack dispatch starts the utility knife")
	var contact_phase := -1.0
	for frame in 42:
		await physics_frame
		if frame == 17:
			print("POPULATED MELEE strike geometry ", station.to_local(player.global_position), " officer=", station.to_local(officer.global_position), " forward=", visual_root.global_basis.z.dot(forward), " blade=", visual.equipment.knife_blade_segment())
		if contact_phase < 0.0 and vitality.health < before:
			contact_phase = visual.knife_phase
	print("POPULATED MELEE knife health=", vitality.health, " start=", before, " phase=", contact_phase)
	check(vitality.health == before - 18.0, "one swept knife hit damages the authored officer")
	check(officer.has_meta("last_attacker") and officer.get_meta("last_attacker") == player, "world records Arjun as the attacker")
	check(visual.knife_phase < 0.0, "the knife returns control after recovery")
	var encounters := world.get_node("CombatEncounters")
	check(encounters.wanted and not encounters.evidence.is_empty(), "witnessed knife strike enters the live law response")
	if "--live" in OS.get_cmdline_user_args():
		await live_exchange(player, officer, combat, visual, pivot, camera)
		await finish()
		return
	# The first pass exercises live pursuit. Hold the second target at the
	# measured starting range so that its movement cannot invalidate the contact check.
	encounters.set_process(false)
	encounters.set_physics_process(false)
	officer.set_meta("external_combat_motion", true)
	var defence := officer.get_node_or_null("SelfDefence")
	if defence != null:
		defence.set_process(false)
		defence.set_physics_process(false)
	var arrest := station.get_node("ThanaStaff/ArrestCoordinator")
	arrest.set_physics_process(false)
	officer.global_position = base + forward
	officer.global_rotation.y = atan2(-forward.x, -forward.z)
	visual.equipment.selected = 0
	visual.equipment._refresh()
	await physics_frame
	camera.look_at(officer.global_position + Vector3.UP * 1.15)
	before = vitality.health
	combat.single_attack()
	check(visual.slash_phase >= 0.0, "normal attack dispatch starts the talwar")
	print("POPULATED MELEE talwar aim=", visual.slash_target_world)
	for frame in 48:
		await physics_frame
		if frame == 20:
			print("POPULATED MELEE talwar geometry officer=", officer.global_position, " blade=", visual.equipment.sword_blade_segment())
	print("POPULATED MELEE talwar health=", vitality.health, " start=", before)
	check(vitality.health == before - 45.0, "one swept talwar hit damages the authored officer")
	check(visual.slash_phase < 0.0, "the talwar returns control after recovery")
	await finish()

func live_exchange(player: CharacterBody3D, officer: Node3D, combat: Node, visual: Node, pivot: Node3D, camera: Camera3D) -> void:
	var initial_officer := officer.global_position
	var initial_player := player.global_position
	var initial_health: float = player.health
	visual.equipment.selected = 0
	visual.equipment._refresh()
	Input.action_press("move_backward")
	for frame in 24:
		await physics_frame
	Input.action_release("move_backward")
	check(player.global_position.distance_to(initial_player) > 0.4, "Arjun retreats using movement input")
	var counter_windup := false
	var slash_started := false
	var closest := INF
	for frame in 270:
		await physics_frame
		closest = minf(closest, player.global_position.distance_to(officer.global_position))
		if not counter_windup and officer.strike_progress >= 0.0:
			counter_windup = true
			print("POPULATED MELEE officer counter wind-up at frame ", frame)
		if counter_windup and not slash_started:
			pivot.look_at(officer.global_position + Vector3.UP * 1.15)
			camera.look_at(officer.global_position + Vector3.UP * 1.15)
			combat.single_attack()
			slash_started = visual.slash_phase >= 0.0
			if slash_started:
				print("POPULATED MELEE talwar counter starts at frame ", frame)
		if slash_started and visual.slash_phase < 0.0 and player.health < initial_health:
			break
	print("POPULATED MELEE live approach=", officer.global_position.distance_to(initial_officer), " closest=", closest, " health=", player.health, " initial health=", initial_health)
	check(officer.global_position.distance_to(initial_officer) > 0.4, "officer pursues without fixture movement")
	check(counter_windup, "live officer starts a counterattack")
	check(player.health < initial_health, "Arjun takes damage during the live exchange")
	check(slash_started and visual.slash_phase < 0.0, "Arjun starts and recovers from a talwar counter")

func finish() -> void:
	print("POPULATED MELEE RESULT ", "PASS" if failures.is_empty() else "FAIL", " ", failures)
	await preload("res://tools/test_audio_cleanup.gd").finish(self, 0 if failures.is_empty() else 1)
