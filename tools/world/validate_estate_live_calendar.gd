extends SceneTree
var travels: Array[Node] = []
var errors: Array[String] = []
var gate_wait_frames := 0

func _initialize() -> void:_run.call_deferred()

func _advance() -> void:
	for travel in travels:
		var before:float=travel.distance_travelled
		var gate_waiting:bool=travel.gate_for_coach and travel.phase in ["departing","returning"] and travel.home_door.swing<.999 and travel.coach.global_position.distance_to(travel.home_door.global_position)<24
		travel.step(.1)
		if gate_waiting:
			gate_wait_frames+=1
			if travel.distance_travelled>before+.0001:errors.append("coach moved through opening estate gate")
	await physics_frame

func _all(phase: String) -> bool:
	for travel in travels:
		if travel.phase!=phase:return false
	return true

func _run() -> void:
	var world:=load("res://world/suryagarh/suryagarh_world.tscn").instantiate() as Node3D
	root.add_child(world);current_scene=world
	for node in [world.get_node("Player")]+world.get_node("Player").find_children("*","",true,false):node.set_process(false);node.set_physics_process(false)
	for frame in 8:await physics_frame
	var manager:=world.get_node("WealthyHouseholds")
	for node in world.find_children("*","",true,false):
		if manager.is_ancestor_of(node) or node==manager or node is Interactable:continue
		node.set_process(false);node.set_physics_process(false)
	for routine in get_nodes_in_group("estate_person_routines"):routine.set_physics_process(false)
	var clock:GameTimeSystem=world.get_node("GameTimeSystem")
	clock.clock_paused=true;clock.current_day=3;clock.current_hour=9
	for coach in get_nodes_in_group("household_coach"):
		var travel=coach.get_node("HouseholdTravel")
		travel.process_mode=Node.PROCESS_MODE_DISABLED
		travel.set_physics_process(true) # Live calendar branch; engine callbacks suppressed.
		travels.append(travel)
	for frame in 2400:
		await _advance()
		if _all("working"):break
	if not _all("working"):errors.append("scheduled morning journeys failed")
	for frame in 240:await _advance()
	if not _all("working"):errors.append("residents left work before closing hour")
	for travel in travels:
		var saved:Dictionary=travel.export_state()
		var at:Vector3=travel.coach.global_position
		travel.last_departure_day=-1;travel.phase="home";travel.coach.global_position+=Vector3(10,0,0)
		travel.restore_state(saved)
		if travel.phase!="working" or travel.departure_due(3,9) or travel.coach.global_position.distance_to(at)>.001:errors.append("working journey save restore failed")
	clock.current_hour=17
	for frame in 2400:
		await _advance()
		if _all("home"):break
	if not _all("home"):errors.append("scheduled evening return failed")
	for frame in 200:await _advance()
	for travel in travels:
		if travel.completed_trips!=1 or travel.phase!="home":errors.append("extra trip after evening return")
		if travel.blocked_frames>0:errors.append(str(travel.coach.name)+": coach route obstruction")
		for journey in travel.journeys:
			if journey.blocked_frames>0:errors.append(str(journey.actor.name)+": resident route obstruction")
	if gate_wait_frames==0:errors.append("estate gate approach was not exercised")
	var result:={"passed":errors.is_empty(),"errors":errors,"gate_wait_frames":gate_wait_frames,"trips":travels.map(func(t):return {"household":str(t.coach.name),"trips":t.completed_trips,"phase":t.phase,"blocked_frames":t.blocked_frames}),"scope":"live calendar morning/closing/return and working-state save restoration with surveyed world collisions; unrelated district simulation bounded"}
	FileAccess.open("res://docs/world/estate_live_calendar_validation.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  ")+"\n")
	print("ESTATE_LIVE_CALENDAR ",JSON.stringify(result));quit(0 if errors.is_empty() else 1)
