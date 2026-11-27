extends Node
## The driver uses the actual box, footboard and side step before walking home.
var travel: Node
var daily: Node
var motion: Node
var phase := "driving"
var elapsed := 0.0
var side := 1.0
var visited: Dictionary = {"driving":true}
var walking: bool:
	get:return daily!=null and daily.walking

func configure(owner: Node,home_routine: Node) -> void:
	travel=owner;daily=home_routine;daily.externally_driven=true
	motion=preload("res://world/suryagarh/settlements/household_resident_journey.gd").new()
	motion.name="DriverBoxTransitions";add_child(motion)
	motion.configure(travel.driver,travel,0);motion.seat_name="CoachmanSeat"
	add_to_group("institution_operations");add_to_group("estate_coachman_lives")
	travel._seat(travel.driver,"CoachmanSeat",0)
	daily.set_home_overlay(true);daily.rest_drape.update_pose()

func ready_to_drive() -> bool:return phase=="driving"

func _route() -> void:
	var coach:Node3D=travel.coach
	var toward:Vector3=daily.route[0]-coach.global_position
	side=1.0 if toward.dot(coach.global_basis.x)>=0 else -1.0
	motion.side=side
	var ground:=coach.to_global(Vector3(side*1.8,0,.30))
	# Static quarters approach is kept; only the final parked-coach approach
	# changes with its return heading. Walk outside the body/horse envelope.
	var points:Array[Vector3]=daily.route.slice(0,int(daily.get_meta("fixed_points")))
	if travel.gate_for_coach:
		var gate:Vector3=travel.home_door.global_position
		points.append(Vector3(gate.x,ground.y,gate.z-3.3))
		points.append(Vector3(gate.x,ground.y,gate.z+3.3))
		points.append(Vector3(coach.global_position.x+3.5,ground.y,gate.z+3.3))
		points.append(Vector3(coach.global_position.x+3.5,ground.y,ground.z))
	else:
		var rear:=coach.to_global(Vector3(side*3.5,0,5.2))
		points.append(Vector3(rear.x,ground.y,points[-1].z))
		points.append(rear)
		points.append(coach.to_global(Vector3(side*3.5,0,.30)))
	points.append(ground);daily.route=points

func _change(next: String,target: Vector3=Vector3.ZERO) -> void:
	phase=next;elapsed=0;visited[phase]=true
	travel.driver.set_meta("coachman_activity",phase)
	if phase in ["stand_box","step_down","ground","step_up","footboard","sit_box"]:
		motion.change("climb_step") # Captures both feet for lead/follow IK.
		motion.transition_target=target
		travel.driver.set("foot_plant_enabled",false)
		travel.driver.get_node("BodyCollider/BodyShape").set_deferred("disabled",true)

func tick(delta: float,hour: int) -> void:
	if travel.driver.get_meta("dead",false) or travel.driver.get_meta("knocked_out",false):return
	var duty:bool=(hour>=8 and hour<18) or travel.phase!="home"
	elapsed+=delta
	if phase=="driving":
		if not duty:
			_route();daily.at_work=true;daily.pose_amount=0
			_change("stand_box",travel.coach.to_global(Vector3(0,1.13,.35)))
		return
	travel.driver.set_meta("seated_coach",null)
	if phase=="walk_home" or phase=="quarters":
		daily.tick(delta,8 if duty else hour)
		if daily.at_work and not daily.walking and duty:
			_change("step_up",travel.coach.to_global(Vector3(side*1.18,.665,.30)))
		elif not daily.at_work and not daily.walking and phase=="walk_home":_change("quarters")
		return
	motion.elapsed=elapsed
	var duration:=1.4
	var seated:float=1-clampf(elapsed/duration,0,1) if phase=="stand_box" else (clampf(elapsed/duration,0,1) if phase=="sit_box" else 0.0)
	motion._move_transition(duration,seated,delta)
	if phase in ["step_down","ground","step_up","footboard"]:
		motion._step_pose(duration)
		var arm:String="l" if side<0 else "r"
		var rail:Vector3=travel.coach.to_global(Vector3(side*.84,1.60,.70))
		var rig:Skeleton3D=travel.driver.get("_skeleton")
		var shoulder:Vector3=rig.to_global(rig.get_bone_global_pose(rig.find_bone("upperarm_"+arm)).origin)
		var reachable:bool=shoulder.distance_to(rail)<.63
		if reachable:travel.driver.call("solve_hand_contact",arm,rail)
		travel.driver.call("set_grip",arm,.5 if reachable else .15)
		travel.driver.set_meta("coach_rail_held",reachable)
	if is_instance_valid(daily.rest_drape):daily.rest_drape.update_pose()
	if elapsed<duration:return
	if phase=="stand_box":_change("step_down",travel.coach.to_global(Vector3(side*1.18,.665,.30)))
	elif phase=="step_down":_change("ground",daily.route[-1])
	elif phase=="ground":
		daily.activity="arrived";daily.standing_at=travel.driver.global_position;daily.standing_yaw=travel.driver.global_rotation.y
		daily.at_work=true;daily.walking=false;daily.pose_amount=0
		travel.driver.get_node("BodyCollider/BodyShape").set_deferred("disabled",false)
		_change("walk_home")
	elif phase=="step_up":_change("footboard",travel.coach.to_global(Vector3(0,1.13,.35)))
	elif phase=="footboard":_change("sit_box",motion._seat_root())
	elif phase=="sit_box":
		_change("driving");travel._seat(travel.driver,"CoachmanSeat",0)

func export_state() -> Dictionary:
	return {"phase":phase,"elapsed":elapsed,"side":side,"route":var_to_str(daily.route),"motion":motion.export_state()}

func restore_state(data: Dictionary) -> void:
	if data.is_empty():return
	phase=str(data.get("phase","driving"));elapsed=maxf(0,float(data.get("elapsed",0)));side=float(data.get("side",1))
	motion.side=side
	var points=str_to_var(str(data.get("route","[]")))
	if points is Array:
		var restored:Array[Vector3]=[]
		for at in points:
			if at is Vector3 and at.is_finite():restored.append(at)
		if not restored.is_empty():daily.route=restored
	if data.get("motion") is Dictionary:motion.restore_state(data.motion)
	var on_foot:bool=phase in ["walk_home","quarters"] and daily.pose_amount<.01
	travel.driver.get_node("BodyCollider/BodyShape").set_deferred("disabled",not on_foot)
