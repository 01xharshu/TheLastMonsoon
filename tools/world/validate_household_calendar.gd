extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var travel = load("res://world/suryagarh/settlements/household_coach_travel.gd").new()
	var errors: Array[String] = []
	for hour in [0,6,8,17,20,23]:
		if travel.departure_due(1,hour): errors.append("departure outside work window: " + str(hour))
	if not travel.departure_due(1,9): errors.append("missing morning departure")
	if not travel.departure_due(1,16): errors.append("late arrival cannot start today's journey")
	travel.last_departure_day = 1
	if travel.departure_due(1,10): errors.append("duplicate same-day trip")
	if not travel.departure_due(2,9): errors.append("next-day departure missing")
	var scene := Node3D.new()
	root.add_child(scene)
	current_scene = scene
	var door = load("res://objects/hinged_door.gd").new()
	door.night_lock = false
	door.build(StandardMaterial3D.new())
	scene.add_child(door)
	var marker := Node3D.new() # Logic probe only; no human mesh or placeholder.
	scene.add_child(marker)
	travel.residents.append(marker)
	travel.home_door = door
	travel.phase = "home"
	travel._update_home_access()
	for frame in 90: await physics_frame
	if door.opened or not door.locked or door.swing > .001: errors.append("home entrance failed to close/latch")
	travel.phase = "leaving_home"
	marker.global_position = door.global_position + Vector3(0,0,-2)
	travel._update_home_access()
	for frame in 90: await physics_frame
	if not door.opened or door.locked or door.swing < .999: errors.append("resident approach failed to release/open entrance")
	marker.position = Vector3(0,0,20)
	travel._update_home_access()
	for frame in 90: await physics_frame
	if door.opened or not door.locked: errors.append("entrance did not close behind departing resident")
	var result := {"passed":errors.is_empty(),"errors":errors,"scope":"production calendar admission and physical entrance tween/locking; rendered residents, body sweeps and save persistence remain unverified"}
	FileAccess.open("res://docs/world/household_calendar_validation.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  ")+"\n")
	print("HOUSEHOLD_CALENDAR ",JSON.stringify(result))
	travel.free()
	quit(0 if errors.is_empty() else 1)
