extends Node
## One assigned rampart guard. No ambient shooting or free ammunition.
var gun: Node3D
var sample := 0.0
var enabled := true
func target_solution() -> Dictionary:
	var world := get_tree().current_scene
	var player: CharacterBody3D = world.get_node_or_null("Player") if world != null else null
	if player == null or player.health<=0 or not player.get_meta("guard_wanted",false):return {}
	if player.has_meta("mounted_vehicle") or player.get_meta("climbing",false) or player.is_swimming:return {}
	var origin: Vector3 = gun.barrel.to_global(Vector3(0,0,-1.44))
	var target := player.global_position + Vector3.UP*.35
	var offset := target-origin
	var distance := Vector2(offset.x,offset.z).length()
	if distance<20 or distance>100:return {}
	var yaw := rad_to_deg(wrapf(atan2(-offset.x,-offset.z)-PI/2,-PI,PI))
	if absf(yaw)>25:return {}
	var v2 := 90.0*90.0
	var determinant := v2*v2-9.8*(9.8*distance*distance+2*offset.y*v2)
	if determinant<0:return {}
	var pitch := rad_to_deg(atan((v2-sqrt(determinant))/(9.8*distance)))
	if pitch < -8 or pitch > 25:return {}
	var query := PhysicsRayQueryParameters3D.create(origin,target)
	query.exclude = [gun.get_rid(),player.get_rid(),gun.get_node("AmmunitionCase").get_rid()]
	if is_instance_valid(gun.operator) and not gun.operator is CollisionObject3D:query.exclude.append(gun.operator.body_collider.get_rid())
	if not gun.get_world_3d().direct_space_state.intersect_ray(query).is_empty():return {}
	var transmission := 1.0
	for tree in get_tree().get_nodes_in_group("climbable_trees"):transmission *= 1.0-tree.foliage_screen(origin,target)
	if transmission<.65:return {}
	# Check the curved path too: a clear straight sightline is not clearance.
	var direction := Basis(Vector3.UP,PI/2+deg_to_rad(yaw))*Basis(Vector3.RIGHT,deg_to_rad(pitch))*Vector3.FORWARD
	var velocity := direction*90
	var flight := distance/Vector2(velocity.x,velocity.z).length()
	var previous := origin
	for step in 12:
		var t := flight*float(step+1)/12
		var point := origin+velocity*t+Vector3.DOWN*4.9*t*t
		query.from = previous;query.to = point
		if not gun.get_world_3d().direct_space_state.intersect_ray(query).is_empty():return {}
		previous = point
	return {"valid":true,"yaw":yaw,"pitch":pitch}
func _physics_process(delta: float) -> void:
	if not enabled:return
	sample+=delta
	if sample<.15:return
	sample=0
	var solution := target_solution()
	if is_instance_valid(gun.operator):
		if not gun.operator_is_police:return
		if solution.is_empty():gun.stop_operating();return
		if not gun.operator_ready():return
		gun.set_aim(solution.yaw,solution.pitch)
		if gun.loaded:gun.fire()
		elif gun.reserve>0:gun.start_reload()
		else:gun.stop_operating()
	elif not solution.is_empty() and (not is_instance_valid(gun.operator_motion) or gun.operator_motion.closed):
		if not gun.loaded and gun.reserve<=0:return
		for officer in get_tree().get_nodes_in_group("rampart_guards"):
			if officer.name=="RampartGuard0" and not officer.has_meta("cannon_motion") and officer.global_position.distance_to(gun.to_global(Vector3(0,0,3)))<5:
				gun.begin_operator(officer,true);break
