extends Node
## Clock-led domestic/work route. Every actor retains its own imported MPFB rig/tree.
var actor: Node3D
var clock: GameTimeSystem
var route: Array[Vector3] = [] # Home standing point to workplace standing point.
var home_seat: Vector3
var work_seat: Vector3
var bed_pelvis: Vector3
var bed_surface_y := 0.0
var back_depth := .12
var role := "tenant"
var at_work := false
var walking := false
var returning := false
var point := 0
var activity := "home"
var visited: Dictionary = {}
var blocked_frames := 0
var last_obstacle := ""
var pose_amount := 0.0
var standing_at: Vector3
var standing_yaw := 0.0
var age := 0.0
var departure_delay := 0.0
var departure_wait := 0.0
var budget_pending := 0.0
var doors: Array[Node3D] = []
var rest_drape: Node3D
var meal_roti: MeshInstance3D
var meal_piece: MeshInstance3D
var home_only := false
var externally_driven := false
var stand_requested := false

func configure(person: Node3D, points: Array[Vector3], seat_home: Vector3, seat_work: Vector3, bed: Vector3, job: String) -> void:
	actor=person;route=points;home_seat=seat_home;work_seat=seat_work;bed_pelvis=bed;role=job
	actor.set_process(false)
	actor.set("movement_enabled",false)
	standing_at=actor.global_position;standing_yaw=actor.global_rotation.y
	bed_surface_y=bed.y-(.10 if job=="household management" else .19)
	_measure_back_depth()
	var cloth:=preload("res://characters/npcs/estate_family/estate_rest_drape.gd").new()
	actor.add_child(cloth)
	if cloth.configure(actor):rest_drape=cloth
	else:cloth.queue_free()
	meal_roti=MeshInstance3D.new();meal_roti.name="HouseholdMealRoti"
	meal_roti.mesh=load("res://assets/props/household/roti.res")
	actor.add_child(meal_roti);meal_roti.hide()
	meal_piece=MeshInstance3D.new();meal_piece.name="RotiBite"
	meal_piece.mesh=meal_roti.mesh;meal_piece.scale=Vector3.ONE*.22
	actor.add_child(meal_piece);meal_piece.hide()
	add_to_group("estate_person_routines")
	add_to_group("institution_operations")
	if get_tree().current_scene != null:
		clock=get_tree().current_scene.find_child("GameTimeSystem",true,false) as GameTimeSystem

func _measure_back_depth() -> void:
	var rig:Skeleton3D=actor.get("_skeleton")
	var hip:=actor.to_local(rig.to_global(rig.get_bone_global_rest(rig.find_bone("pelvis")).origin))
	var depth:=0.0
	for mesh:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if not str(mesh.name).ends_with("MakeHuman_body"):continue
		var relative:=actor.global_transform.affine_inverse()*mesh.global_transform
		for surface in mesh.mesh.get_surface_count():
			for vertex:Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var at:Vector3=relative*vertex
				if absf(at.y-hip.y)<.15 and absf(at.x-hip.x)<.15:depth=maxf(depth,hip.z-at.z)
	if depth>.03 and depth<.30:back_depth=depth

func activity_at(hour: int) -> String:
	if hour < 6 or hour >= 21:return "sleep"
	if hour < 8:return "breakfast"
	if home_only and hour<17:return "home_idle"
	if hour < 12:return "work"
	if hour < 13:return "midday_meal"
	if hour < 17:return "work"
	if hour < 19:return "evening_meal"
	return "family_time"

func _physics_process(delta: float) -> void:
	if clock == null or externally_driven:return
	var camera:=get_viewport().get_camera_3d()
	budget_pending+=clampf(delta,0,.1)
	if camera!=null and actor.global_position.distance_squared_to(camera.global_position)>180*180 and budget_pending<.099999:return
	var amount:=minf(budget_pending,.1)
	budget_pending=maxf(0,budget_pending-amount)
	tick(amount,clock.current_hour)

func tick(delta: float,hour: int) -> void:
	if not is_instance_valid(actor) or actor.get_meta("dead",false) or actor.get_meta("knocked_out",false) or actor.get_meta("combat_action","") != "":return
	age+=delta
	if stand_requested:
		pose_amount=move_toward(pose_amount,0,delta/2.2)
		_pose(delta,activity,pose_amount)
		return
	var desired:=activity_at(hour)
	var needs_work:=desired in ["work","midday_meal"]
	# Finish the current crossing before changing destinations after a clock skip.
	if walking:
		_walk(delta)
		return
	if pose_amount > 0 and (needs_work != at_work or desired != activity):
		pose_amount=move_toward(pose_amount,0,delta/2.2)
		_pose(delta,activity,pose_amount)
		return
	if needs_work != at_work:
		departure_wait+=delta
		if departure_wait<departure_delay:return
		returning=not needs_work;walking=true
		point=route.size()-2 if returning else 1
		activity="return_home" if returning else "go_to_work"
		visited[activity]=true;actor.set_meta("daily_activity",activity)
		actor.global_rotation.x=0
		actor.set("foot_plant_enabled",true)
		actor.get_node("BodyCollider/BodyShape").set_deferred("disabled",false)
		return
	if activity != desired:
		activity=desired;visited[activity]=true;actor.set_meta("daily_activity",activity)
		standing_at=actor.global_position;standing_yaw=actor.global_rotation.y
	var resting:=activity in ["sleep","breakfast","midday_meal","evening_meal","family_time"]
	pose_amount=move_toward(pose_amount,1.0 if resting else 0.0,delta/2.2)
	_pose(delta,activity,pose_amount)

func _walk(delta: float) -> void:
	meal_roti.hide();meal_piece.hide()
	if point < 0 or point >= route.size():
		walking=false;at_work=not returning;activity="arrived"
		departure_wait=0
		standing_at=actor.global_position;standing_yaw=actor.global_rotation.y
		return
	# Reserve the door swing before entering it. Moving into a half-open leaf
	# would correctly stop its safety sweep and strand both residents.
	for door in doors:
		var from:=door.to_local(actor.global_position)
		var to:=door.to_local(route[point])
		var crossing:bool=from.z*to.z<=0 and minf(absf(from.x),absf(to.x))<door.width*.5+.3
		if crossing and actor.global_position.distance_to(door.global_position)<4.5 and (door.moving or door.swing<.999):
			actor.call("_set_animation",&"idle",delta)
			return
	var target:=route[point]
	var offset:=target-actor.global_position
	var motion:=offset.limit_length(delta*.95)
	var body:AnimatableBody3D=actor.get_node("BodyCollider")
	var shape:CollisionShape3D=body.get_node("BodyShape")
	var ray:=PhysicsRayQueryParameters3D.create(actor.global_position+motion+Vector3.UP*.5,actor.global_position+motion-Vector3.UP*.5,1,[body.get_rid()])
	var floor_hit:=actor.get_world_3d().direct_space_state.intersect_ray(ray)
	if not floor_hit.is_empty() and floor_hit.normal.y>.7 and absf(floor_hit.position.y-actor.global_position.y)<.31:motion.y=floor_hit.position.y+.012-actor.global_position.y
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape.shape;query.transform=shape.global_transform
	query.transform.origin+=Vector3.UP*.33
	query.motion=motion;query.exclude=[body.get_rid()];query.collision_mask=1;query.margin=.005
	var safe:=actor.get_world_3d().direct_space_state.cast_motion(query)
	if safe[0] < .99:
		blocked_frames+=1
		query.transform.origin+=motion;query.motion=Vector3.ZERO
		var hits:=actor.get_world_3d().direct_space_state.intersect_shape(query,4)
		last_obstacle=str(hits.map(func(h):return str(h.collider.get_path())))
		actor.call("_set_animation",&"idle",delta)
		return
	actor.global_position+=motion
	actor.set("travel_speed",motion.length()/maxf(delta,.001))
	if Vector2(offset.x,offset.z).length()>.01:actor.global_rotation.y=rotate_toward(actor.global_rotation.y,atan2(offset.x,offset.z),delta*3)
	actor.call("_set_animation",&"walk",delta)
	actor.get_node("BodyCollider").force_update_transform()
	if is_instance_valid(rest_drape):rest_drape.update_pose()
	if Vector2(actor.global_position.x-target.x,actor.global_position.z-target.z).length()<.035:point+=-1 if returning else 1

func _pitch(bone: String,angle: float) -> void:
	var bases:Dictionary=actor.get("_base_rotations")
	if not bases.has(bone):return
	var rig:Skeleton3D=actor.get("_skeleton")
	var axes:Dictionary=actor.get("_pitch_axes")
	rig.set_bone_pose_rotation(rig.find_bone(bone),bases[bone]*Quaternion(axes[bone],angle))

func _pose(delta: float,label: String,amount: float) -> void:
	actor.set("travel_speed",0.0)
	actor.set("foot_plant_enabled",amount<.01)
	var turning:=false
	if label=="work":
		var target_heading:float=-PI*.5 if role=="tenant" else 0.0
		turning=absf(angle_difference(standing_yaw,target_heading))>.05
		standing_yaw=rotate_toward(standing_yaw,target_heading,delta*3)
		actor.set("_turn_progress",1-clampf(absf(angle_difference(standing_yaw,target_heading))/PI,0,1))
	actor.call("_set_animation",&"turn" if turning else &"idle",delta)
	var tree:AnimationTree=actor.get("animation_tree")
	if (tree.tree_root as AnimationNodeBlendTree).has_node("work_pose"):
		tree.set("parameters/work_pose/blend_amount",1.0 if label=="work" else 0.0)
	var pot:=actor.get_node_or_null("CarriedWaterPot") as Node3D
	if pot!=null:pot.visible=label=="work"
	var sitting:=label in ["breakfast","midday_meal","evening_meal","family_time"]
	for side in ["l","r"]:
		_pitch("thigh_"+side,-1.5*amount if sitting else 0.0)
		_pitch("calf_"+side,1.5*amount if sitting else 0.0)
		if label=="sleep":
			_pitch("upperarm_"+side,.05*amount)
			_pitch("lowerarm_"+side,.05*amount)
			actor.call("set_grip",side,.15)
	var facing:=PI*.5 if label=="sleep" else PI
	if label=="family_time" and actor.has_meta("spouse_id"):
		var partner:=get_tree().current_scene.find_child(str(actor.get_meta("spouse_id")),true,false) as Node3D
		if partner!=null:
			var toward:=partner.global_position-actor.global_position
			facing=atan2(toward.x,toward.z)
	actor.global_rotation=Vector3(-PI*.5*amount if label=="sleep" else 0,lerp_angle(standing_yaw,facing,amount),0)
	actor.global_position=standing_at
	if amount>.0:
		var rig:Skeleton3D=actor.get("_skeleton")
		var hip:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("pelvis")).origin)
		var target:=bed_pelvis if label=="sleep" else (work_seat if at_work else home_seat)
		if label=="sleep":target.y=bed_surface_y+back_depth+.008
		actor.global_position+=(target-hip)*amount
		actor.set_meta("rest_pelvis_error_m",(rig.to_global(rig.get_bone_global_pose(rig.find_bone("pelvis")).origin)-target).length())
	actor.get_node("BodyCollider/BodyShape").set_deferred("disabled",amount>.01)
	if label=="sleep" and amount>.95:
		# Rest palms on the abdomen rather than leaving the idle elbows raised.
		for side in ["l","r"]:
			actor.call("solve_hand_contact",side,actor.to_global(Vector3(.16 if side=="l" else -.16,1.02,.14)))
	var eating:=label in ["breakfast","midday_meal","evening_meal"] and amount>.95
	meal_roti.visible=eating;meal_piece.visible=eating
	if eating:
		meal_roti.position=Vector3(.15,.95,.30)
		var rig:Skeleton3D=actor.get("_skeleton")
		var mouth:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("head"))*Vector3(0,-.04,.12))
		var bite:=smoothstep(.15,.65,(sin(age*1.5)+1)*.5)
		meal_piece.global_position=meal_roti.global_position.lerp(mouth,bite)
		actor.call("solve_hand_contact","l",meal_roti.to_global(Vector3(-.07,.02,0)))
		actor.call("solve_hand_contact","r",meal_piece.global_position)
		actor.call("set_grip","l",.35);actor.call("set_grip","r",.45)
	if label=="work":
		if role=="tenant":
			_pitch("spine_02",.22+.08*sin(age*1.8))
			_pitch("upperarm_l",-.35-.12*sin(age*1.8))
			_pitch("upperarm_r",-.35+.12*sin(age*1.8))
		elif role=="WaterBearer":
			pot.position=Vector3(0,.92,.36)
			for side in ["l","r"]:
				actor.call("solve_hand_contact",side,pot.to_global(Vector3(.135 if side=="l" else -.135,.035,0)))
				actor.call("set_grip",side,.45)
		elif role!="Cook":
			_pitch("spine_02",.12)
			actor.call("solve_hand_contact","r",standing_at+Vector3(.16,.95,.60+sin(age*2)*.025))
	actor.get_node("BodyCollider").force_update_transform()
	if is_instance_valid(rest_drape):rest_drape.update_pose()

func export_state() -> Dictionary:
	return {"at_work":at_work,"walking":walking,"returning":returning,"point":point,"activity":activity,
		"pose_amount":pose_amount,"standing_at":var_to_str(standing_at),"standing_yaw":standing_yaw,
		"position":var_to_str(actor.global_position),"rotation":var_to_str(actor.global_rotation),"age":age,"stand_requested":stand_requested}

func restore_state(data: Dictionary) -> void:
	if data.is_empty():return
	at_work=bool(data.get("at_work",false));walking=bool(data.get("walking",false));returning=bool(data.get("returning",false))
	point=clampi(int(data.get("point",0)),-1,route.size());activity=str(data.get("activity","home"))
	pose_amount=clampf(float(data.get("pose_amount",0)),0,1);standing_yaw=float(data.get("standing_yaw",0));age=maxf(0,float(data.get("age",0)))
	stand_requested=bool(data.get("stand_requested",false))
	for field in ["standing_at","position","rotation"]:
		var value = str_to_var(str(data.get(field,"")))
		if not value is Vector3 or not value.is_finite():continue
		if field=="standing_at":standing_at=value
		elif field=="position":actor.global_position=value
		else:actor.global_rotation=value
	actor.get_node("BodyCollider/BodyShape").set_deferred("disabled",pose_amount>.01)
	actor.set_meta("daily_activity",activity)

func set_home_overlay(active: bool) -> void:
	if is_instance_valid(rest_drape):rest_drape.visible=active
	if active:
		var carriage_drape:Node3D=actor.get_meta("household_drape") if actor.has_meta("household_drape") else null
		if is_instance_valid(carriage_drape):carriage_drape.hide()
	else:
		meal_roti.hide();meal_piece.hide()

func resume_at_home() -> void:
	standing_at=actor.global_position;standing_yaw=actor.global_rotation.y
	pose_amount=0;stand_requested=false;activity="home"
