extends Node
## Terrain-following resident travel with swept collision and independent cadence.
const RouteBudget = preload("res://systems/simulation_budget.gd")
var actor: Node3D
var route: Array[Vector2]=[]
var goal := 1
var direction := 1
var wait := 0.0
var speed := .85
var distance_walked := 0.0
var visits := 0
var blocked_frames := 0
var last_obstacle := ""
var layout := preload("res://world/suryagarh/landscape_layout.gd").new()
var paused := false
var initial_wait := 0.0
var clock: Node
var closing := false
var ankle_offsets:Dictionary={}
var turn_angle:=0.0
var current_speed:=0.0
var pace_scale:=1.0
var turn_in_place:=false
var route_viewer: Node3D
var route_elapsed := 0.0

func _ready() -> void:
	var world:Node=preload("res://systems/world_context.gd").find_world(actor)
	clock = world.get_node_or_null("GameTimeSystem") if world!=null else null
	route_viewer = world.get_node_or_null("Player") if world!=null else null

func configure(person: Node3D, points: Array[Vector2], offset: float) -> void:
	actor=person;route=points;initial_wait=offset;wait=offset
	actor.set_process(false)
	for side in ["l","r"]:ankle_offsets[side]=actor.foot_plant.ankle_height[side]-actor.global_position.y

func _physics_process(delta: float) -> void:
	if paused or actor.get_meta("dead",false) or actor.get_meta("civilian_reacting",false) or actor.get_meta("defending",false):
		route_elapsed = 0.0
		return
	var essential: bool = actor.get_meta("mission_active", false) or actor.get_meta("player_conversation", false)
	var interval := RouteBudget.interval(actor, route_viewer, essential)
	if interval == 0.0:
		# Resume responsive movement immediately when the player approaches.
		route_elapsed = 0.0
		tick(delta)
		return
	route_elapsed += delta
	if route_elapsed < interval: return
	# Preserve the route clock, with swept movement bounded to short substeps.
	while route_elapsed > 0.0001:
		var step := minf(0.1, route_elapsed)
		route_elapsed -= step
		tick(step)

func tick(delta: float) -> void:
	if actor.get_meta("civilian_reacting",false) or actor.get_meta("defending",false):return
	if paused or actor.get_meta("dead",false):return
	if clock != null:
		var open: bool = clock.current_hour >= 6 and clock.current_hour < 18
		if not open:
			if direction > 0 and not closing:
				direction=-1;goal=maxi(0,goal-1);wait=0
			closing=true
			if goal==0 and actor.global_position.distance_to(Vector3(route[0].x,layout.height(route[0].x,route[0].y),route[0].y))<.05:
				actor.set("travel_speed",0.0);update_animation(&"idle",delta);actor.set_meta("street_action","home_at_night");return
		else: closing=false
	if wait>0:
		wait=maxf(0,wait-delta)
		actor.set("travel_speed",0.0);update_animation(&"idle",delta)
		return
	var next: Vector2=route[goal]
	var target:=route_target(next)
	var offset:=target-actor.global_position
	var desired:=atan2(offset.x,offset.z)
	var remaining:=absf(angle_difference(actor.global_rotation.y,desired))
	if (remaining>.08 if turn_in_place else remaining>1.05) and offset.length()>.04:
		if turn_angle<=0:turn_angle=remaining
		actor.global_rotation.y=rotate_toward(actor.global_rotation.y,desired,delta*2.8)
		actor._turn_progress=clampf(1-remaining/turn_angle,0,1)
		current_speed=0
		actor.travel_speed=0;update_animation(&"turn",delta)
		actor.foot_plant.clear();actor.get_node("BodyCollider").force_update_transform()
		return
	turn_angle=0
	var braking:=minf(1.0,sqrt(maxf(offset.length(),0.0)*2.0)/maxf(speed,.01))
	current_speed=move_toward(current_speed,speed*pace_scale*braking,delta*1.6)
	var motion:=travel_motion(target,delta)
	var amount:=motion.length()
	var shape:CollisionShape3D=actor.get_node("BodyCollider/BodyShape")
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape.shape;query.transform=Transform3D(actor.global_basis*shape.basis,actor.global_position+actor.global_basis*shape.position)
	query.transform.origin+=Vector3.UP*.025
	query.motion=motion;query.margin=.008;query.collision_mask=1
	query.exclude=motion_exclusions()
	var safe:=actor.get_world_3d().direct_space_state.cast_motion(query)
	# cast_motion ignores initial overlaps; validate the destination as well.
	var start:Transform3D=query.transform
	query.transform.origin+=motion;query.motion=Vector3.ZERO
	var occupied:=actor.get_world_3d().direct_space_state.intersect_shape(query,1)
	query.transform=start;query.motion=motion
	if safe[0]<.99 or not occupied.is_empty():
		current_speed=0
		blocked_frames+=1
		query.transform.origin+=motion*minf(1.0,safe[0]+.05)
		query.motion=Vector3.ZERO
		var hits:=actor.get_world_3d().direct_space_state.intersect_shape(query,4)
		last_obstacle=str(hits[0].collider.get_path()) if not hits.is_empty() else "swept collision"
		actor.set("travel_speed",0.0);update_animation(&"idle",delta)
		actor.set_meta("street_action","waiting_for_clear_path")
		on_blocked(target,delta)
		return
	actor.global_position+=motion
	last_obstacle=""
	actor.global_rotation.y=rotate_toward(actor.global_rotation.y,desired,delta*2.8)
	actor.set("travel_speed",amount/maxf(delta,.001))
	for side in ["l","r"]:actor.foot_plant.ankle_height[side]=actor.global_position.y+ankle_offsets[side]
	update_animation(&"walk",delta)
	actor.get_node("BodyCollider").force_update_transform()
	distance_walked+=amount
	actor.set_meta("street_action","walking_to_market" if direction>0 else "walking_home")
	if actor.global_position.distance_to(target)<.035:
		arrive()

func route_target(point:Vector2) -> Vector3:
	return Vector3(point.x,layout.height(point.x,point.y),point.y)

func travel_motion(target:Vector3,delta:float) -> Vector3:
	var offset:=target-actor.global_position
	return offset.normalized()*minf(offset.length(),current_speed*delta)

func motion_exclusions() -> Array[RID]:
	return [actor.get_node("BodyCollider").get_rid()]

func on_blocked(_target:Vector3,_delta:float) -> void:
	pass

func arrive() -> void:
	if goal==route.size()-1 or goal==0:
		visits+=1
		if goal==0 and closing:
			wait=0;return
		direction=-direction;wait=6.0
		actor.set_meta("street_action","market_visit" if goal>0 else "home_pause")
	goal+=direction

func update_animation(state: StringName, delta: float) -> void:
	actor.call("_set_animation",state,delta)
