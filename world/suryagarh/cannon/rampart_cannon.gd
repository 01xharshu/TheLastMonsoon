extends Interactable
## Fictional balance parameters; not a recreation of a specified gun model.
const MuzzleEffect=preload("res://world/suryagarh/cannon/cannon_muzzle_effect.gd")
const Ball=preload("res://world/suryagarh/cannon/cannon_ball.gd")
const DRILL=["Wet sponge: clear the bore before introducing a charge.","Load: introduce the wrapped charge and round shot at the muzzle.","Ram: seat the charge and shot with the rammer.","Prime: prepare the vent; stand clear of the muzzle and recoil path."]
var model: Node3D
var barrel: Node3D
var trained:=false
var drill_step:=0
var drill_remaining:=0.0
var reserve:=8
var loaded:=false
var reload_remaining:=0.0
var reload_phase:StringName=&"idle"
var loading_offset:=0.0
var carriage_blocked:=false
var reload_cancelled:=false
var collision_rest:Dictionary={}
const LOADING_PULLBACK:=2.0
var cooldown:=0.0
var recoil:=0.0
var traverse:=0.0
var elevation:=5.0
var shots_fired:=0
var impact_count:=0
var last_impact:=Vector3.ZERO
var operator: Node3D
var operator_is_police:=false
var operator_motion: Node
var pending_fire:=0.0
var console: CanvasLayer
var saved_physics:=true
var saved_input:=true
var saved_mouse:=Input.MOUSE_MODE_CAPTURED
var report: AudioStreamPlayer3D
func _ready() -> void:
	interaction_text="Operate rampart cannon";interaction_icon="weapon";interaction_max_distance=2.6
	model=preload("res://environment/props/new_assets/wooden_gun_carriage_v1.glb").instantiate();add_child(model)
	barrel=model.find_child("CANNON_BarrelPivot",true,false)
	assert(barrel!=null,"Existing cannon barrel pivot required")
	for x in [-.82,.82]:
		var wheel:=CollisionShape3D.new();var shape:=CylinderShape3D.new();shape.radius=.76;shape.height=.2;wheel.shape=shape;wheel.position=Vector3(x,.75,-.12);wheel.rotation.z=PI/2;add_child(wheel)
	var body:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.95,.7,2.25);body.shape=box;body.position=Vector3(0,.95,-.55);add_child(body)
	var trail:=CollisionShape3D.new();var trail_box:=BoxShape3D.new();trail_box.size=Vector3(.6,.3,1.8);trail.shape=trail_box;trail.position=Vector3(0,.42,1);add_child(trail)
	report=AudioStreamPlayer3D.new();report.stream=preload("res://audio/weapons/enfield_shot.wav");report.pitch_scale=.55;report.max_distance=240;add_child(report)
	var supply:=preload("res://world/suryagarh/cannon/cannon_supply.gd").new();supply.name="AmmunitionCase";supply.gun=self;supply.position=Vector3(1.8,0,2.1);add_child(supply)
	var mesh:=MeshInstance3D.new();var crate:=BoxMesh.new();crate.size=Vector3(.65,.5,.7);mesh.mesh=crate;mesh.position.y=.25;supply.add_child(mesh)
	var wood:=StandardMaterial3D.new();wood.albedo_color=Color(.29,.19,.11);wood.roughness=.9;mesh.material_override=wood
	var solid:=CollisionShape3D.new();var size:=BoxShape3D.new();size.size=crate.size;solid.shape=size;solid.position.y=.25;supply.add_child(solid)
	for child in get_children():
		if child is CollisionShape3D:collision_rest[child]=child.position
	add_to_group("operable_cannons");set_aim(0,elevation)
	var duty:=preload("res://world/suryagarh/cannon/cannon_police_duty.gd").new();duty.name="CannonPoliceDuty";duty.gun=self;add_child(duty)
func interaction_position(_actor: CharacterBody3D) -> Vector3:return to_global(Vector3(0,.9,3))
func interaction_anchor() -> Vector3:return to_global(Vector3(0,1.1,3))
func interact(actor: CharacterBody3D) -> void:
	if operator!=null or actor!=get_tree().current_scene.get_node_or_null("Player"):return
	if actor.global_position.distance_to(interaction_position(actor))>interaction_max_distance or actor.has_meta("mounted_vehicle") or actor.get_meta("climbing",false) or actor.is_swimming:return
	if not begin_operator(actor,false):return
	console=preload("res://world/suryagarh/cannon/cannon_console.gd").new();console.gun=self;get_tree().root.add_child(console)
func begin_operator(actor: Node3D, police: bool) -> bool:
	if reload_phase!=&"idle" or operator!=null or (is_instance_valid(operator_motion) and not operator_motion.closed):return false
	if police and not actor.is_in_group("rampart_guards"):return false
	var motion:=preload("res://world/suryagarh/cannon/cannon_operator_motion.gd").new()
	if not motion.configure(actor,self):motion.free();return false
	operator_motion=motion;add_child(motion)
	operator=actor;operator_is_police=police
	saved_physics=actor.is_physics_processing();saved_input=actor.is_processing_unhandled_input();saved_mouse=Input.mouse_mode
	if actor is CharacterBody3D:actor.velocity=Vector3.ZERO
	actor.set_physics_process(false);actor.set_process_unhandled_input(false);actor.set_meta("cannon_operating",true)
	return true
func operator_ready() -> bool:
	return not is_instance_valid(operator_motion) or operator_motion.at_station
func operator_trained() -> bool:return trained or operator_is_police
func stop_operating() -> void:
	if operator==null:return
	var was_police:=operator_is_police
	# Incomplete manual work stops immediately when the operator leaves.
	cancel_reload();pending_fire=0
	if is_instance_valid(operator_motion):operator_motion.release(operator_is_police and is_inside_tree() and not is_queued_for_deletion())
	if drill_remaining>0:drill_step=maxi(0,drill_step-1)
	drill_remaining=0
	if is_instance_valid(operator):operator.set_physics_process(saved_physics);operator.set_process_unhandled_input(saved_input);operator.remove_meta("cannon_operating")
	operator=null;operator_is_police=false
	if is_instance_valid(console):
		if is_instance_valid(console.view):console.view.finish()
		console.queue_free()
	console=null
	if not was_police:Input.mouse_mode=saved_mouse
func practice_next() -> bool:
	if operator==null or operator_is_police or not operator_ready() or trained or drill_remaining>0:return false
	drill_step+=1;drill_remaining=2;return true
func set_aim(yaw: float, pitch: float) -> void:
	if pending_fire>0 or reload_phase!=&"idle":return
	traverse=clampf(yaw,-25,25);elevation=clampf(pitch,-8,25);rotation.y=PI/2+deg_to_rad(traverse)
	if barrel!=null:barrel.rotation.x=deg_to_rad(elevation)
	if is_instance_valid(operator_motion):operator_motion.realign()
func start_reload() -> bool:
	if reload_phase!=&"idle" or operator==null or not operator_ready() or not operator_trained() or loaded or cooldown>0 or reload_remaining>0 or pending_fire>0:return false
	if operator_is_police:
		if reserve<=0:return false
	elif operator.inventory.get_item_count("cannon_round")<=0:operator.inventory.request_message("Need cannon charge and ball");return false
	reload_remaining=8;reload_cancelled=false
	reload_phase=&"running_in" if is_instance_valid(operator_motion) else &"loading"
	return true
func fire() -> bool:
	if reload_phase!=&"idle" or operator==null or not operator_ready() or not operator_trained() or not loaded or cooldown>0 or reload_remaining>0 or pending_fire>0:return false
	if is_instance_valid(operator_motion):
		pending_fire=.20;operator_motion.start_strike();return true
	return discharge()
func discharge() -> bool:
	if operator==null or not loaded:return false
	if is_instance_valid(operator_motion):operator_motion.on_discharge()
	loaded=false;cooldown=3;shots_fired+=1;recoil=.35
	var shot:=Ball.new();shot.owner_gun=self;shot.excluded=[get_rid(),operator.get_rid() if operator is CollisionObject3D else operator.body_collider.get_rid(),get_node("AmmunitionCase").get_rid()]
	get_tree().current_scene.add_child(shot);shot.global_position=barrel.to_global(Vector3(0,0,-1.44));shot.velocity=-barrel.global_basis.z*90
	var effect:=MuzzleEffect.new();effect.direction=-barrel.global_basis.z
	effect.position=get_tree().current_scene.to_local(shot.global_position)
	get_tree().current_scene.add_child(effect);report.play()
	if not operator_is_police:
		for response in get_tree().get_nodes_in_group("police_response"):response.report_shot()
	return true
func _physics_process(delta: float) -> void:
	if operator!=null and (not is_instance_valid(operator) or operator.get_meta("cannon_operating",false)==false):stop_operating()
	if pending_fire>0:
		pending_fire=maxf(0,pending_fire-delta)
		if pending_fire==0 and is_instance_valid(operator):
			if not operator_is_police or get_node("CannonPoliceDuty").target_solution().get("valid",false):discharge()
			elif is_instance_valid(operator_motion):operator_motion.strike=-1
	cooldown=maxf(0,cooldown-delta);recoil=move_toward(recoil,0,delta*.4)
	if reload_phase==&"idle":apply_carriage_offset(recoil)
	if drill_remaining>0:
		drill_remaining=maxf(0,drill_remaining-delta)
		if drill_remaining==0 and drill_step>=4:trained=true
	if reload_phase==&"running_in":
		var next:=move_toward(loading_offset,LOADING_PULLBACK,delta*.8)
		var crew_ready:bool=not is_instance_valid(operator_motion) or operator_motion.follow_carriage(next)
		carriage_blocked=not crew_ready or not apply_carriage_offset(next)
		if not carriage_blocked:loading_offset=next
		if is_equal_approx(loading_offset,LOADING_PULLBACK):reload_phase=&"loading"
	elif reload_phase==&"loading":
		reload_remaining=maxf(0,reload_remaining-delta)
		if reload_remaining==0:
			if is_instance_valid(operator_motion):reload_phase=&"running_out"
			else:complete_reload();reload_phase=&"idle"
	elif reload_phase==&"running_out":
		var next:=move_toward(loading_offset,0,delta*.8)
		var crew_ready:bool=not is_instance_valid(operator_motion) or operator_motion.follow_carriage(next)
		carriage_blocked=not crew_ready or not apply_carriage_offset(next)
		if not carriage_blocked:loading_offset=next
		if is_zero_approx(loading_offset):
			if not reload_cancelled:complete_reload()
			reload_phase=&"idle";carriage_blocked=false
func cancel_reload() -> void:
	reload_remaining=0;reload_cancelled=true
	reload_phase=&"running_out" if loading_offset>.001 else &"idle"
func complete_reload() -> void:
	if not is_instance_valid(operator):return
	if operator_is_police:
		if reserve>0:reserve-=1;loaded=true
	else:loaded=operator.inventory.remove_item("cannon_round",1)
func apply_carriage_offset(offset:float) -> bool:
	if model==null:return false
	var step:=offset-model.position.z
	if absf(step)<.00001:return true
	for solid in collision_rest:
		var query:=PhysicsShapeQueryParameters3D.new()
		query.shape=solid.shape;query.transform=solid.global_transform;query.transform.origin.y+=.06
		query.motion=global_basis.z*step;query.exclude=[get_rid()]
		var sweep:=get_world_3d().direct_space_state.cast_motion(query)
		if sweep.size()!=2 or sweep[0]<.999:return false
		if solid.shape is CylinderShape3D:
			var base:Vector3=collision_rest[solid]+Vector3(0,-solid.shape.radius,offset)
			var point:=to_global(base)
			var support:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*.4,point+Vector3.DOWN*.4)
			support.exclude=[get_rid()]
			var hit:=get_world_3d().direct_space_state.intersect_ray(support)
			if hit.is_empty() or hit.normal.y<.7 or absf(hit.position.y-global_position.y)>.15:return false
	model.position.z=offset
	for solid in collision_rest:solid.position=collision_rest[solid]+Vector3(0,0,offset)
	return true

func record_impact(hit: Dictionary) -> void:
	impact_count+=1;last_impact=hit.position
func reload_status() -> String:
	if carriage_blocked:return "Carriage blocked · clear the loading bay"
	match reload_phase:
		&"running_in":return "Bringing the carriage inside the loading bay…"
		&"running_out":return "Returning the carriage to firing position…"
		&"loading":return "Sponge / charge / ram / prime · %.1fs"%reload_remaining
	return ""
func status_text() -> String:
	if reload_phase!=&"idle":return reload_status()
	if not operator_ready():return "Moving to the firing station beside the breech…"
	if pending_fire>0:return "Applying the ignition staff…"
	if not trained:return "Unloaded practice · %d/4\n%s\n%s"%[drill_step,DRILL[clampi(drill_step-1,0,3)],"Step in progress · %.1fs"%drill_remaining if drill_remaining>0 else "Ready for the next practice step"]
	return "Traverse %d° · Elevation %d°\n%s\nCannon rounds carried: %d"%[int(traverse),int(elevation),"Loaded" if loaded else ("Sponge / load / ram / prime · %.1fs"%reload_remaining if reload_remaining>0 else "Empty"),operator.inventory.get_item_count("cannon_round") if is_instance_valid(operator) else 0]
func snapshot() -> Dictionary:return {"trained":trained,"loaded":loaded,"reserve":reserve,"traverse":traverse,"elevation":elevation,"shots":shots_fired}
func restore(data: Variant) -> void:
	stop_operating();reload_remaining=0;reload_phase=&"idle";loading_offset=0;carriage_blocked=false;reload_cancelled=true
	if model!=null:model.position.z=0
	for solid in collision_rest:solid.position=collision_rest[solid]
	drill_remaining=0;drill_step=0;cooldown=0;recoil=0
	if not data is Dictionary:return
	trained=data.get("trained",false)==true;loaded=data.get("loaded",false)==true;reserve=clampi(int(data.get("reserve",8)),0,8);shots_fired=maxi(0,int(data.get("shots",0)));set_aim(float(data.get("traverse",0)),float(data.get("elevation",5)))
func _exit_tree() -> void:
	if is_instance_valid(report):report.stop();report.stream=null
	stop_operating()
	if is_instance_valid(operator_motion):operator_motion.finish()
