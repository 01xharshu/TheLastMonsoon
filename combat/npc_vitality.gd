extends Node
signal died
var health := 75.0
var dead := false
var actor: Node3D
var skeleton: Skeleton3D
var spine_bone: int=-1
var pelvis_bone: int=-1
var neck_bone: int=-1
var head_bone: int=-1
var torso_shape: CollisionShape3D
var head_shape: CollisionShape3D
var hit_body: AnimatableBody3D
func _ready() -> void:
	actor = get_parent()
	call_deferred("_install_defence")
	skeleton=actor.get("_skeleton")
	spine_bone=skeleton.find_bone("spine_02");pelvis_bone=skeleton.find_bone("pelvis")
	neck_bone=skeleton.find_bone("neck_01");head_bone=skeleton.find_bone("head")
	hit_body = preload("res://combat/damage_hit_body.gd").new()
	hit_body.name = "CombatHitBody"
	hit_body.damage_receiver = self
	hit_body.collision_layer = 8
	hit_body.collision_mask = 0
	hit_body.sync_to_physics = false
	actor.add_child(hit_body)
	torso_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .24
	capsule.height = .95
	torso_shape.shape = capsule
	torso_shape.position.y = 1.15
	hit_body.add_child(torso_shape)
	head_shape = CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = .18
	head_shape.shape = sphere
	hit_body.add_child(head_shape)
	# Existing body collision must also forward ground-level shots.
	var body: AnimatableBody3D = actor.get_node("BodyCollider")
	body.set_script(preload("res://combat/damage_hit_body.gd"))
	body.set("damage_receiver",self)

func take_damage(amount: float) -> void:
	receive_hit(amount,get_tree().root.find_child("Player",true,false),"weapon")

func _install_defence() -> void:
	# Do not allocate an unattached Node before a deferred call: a short-lived
	# actor can be freed before that call runs, leaving the Node orphaned.
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion() or actor.has_node("SelfDefence"):return
	var defence: Node=load("res://combat/npc_defence.gd").new()
	defence.name="SelfDefence"
	actor.add_child(defence)

func receive_hit(amount: float, attacker: Node, kind: String = "weapon") -> bool:
	if dead or not is_finite(amount) or amount <= 0.0: return false
	if actor.get_meta("knocked_out",false) and kind in ["punch","kick","takedown","silent_takedown","abuse"]:return false
	if preload("res://combat/damage_policy.gd").player_protected(actor, attacker, "indian"): return false
	if actor.has_meta("pending_impact_context"):
		actor.set_meta("impact_context",actor.get_meta("pending_impact_context"))
		actor.remove_meta("pending_impact_context")
	elif actor.has_meta("impact_context"):
		actor.remove_meta("impact_context")
	var defence: Node=actor.get_node_or_null("SelfDefence")
	if defence!=null:
		if defence.blocks(attacker,kind):amount*=.3
		defence.alert(attacker)
	actor.set_meta("last_attacker",attacker)
	var reported_kind := "murder" if amount>=health and kind not in ["punch","kick","takedown","silent_takedown","abuse"] else kind
	actor.set_meta("last_hit_kind",reported_kind)
	if attacker != null and attacker.name == "Player" and kind != "silent_takedown":
		# Capture the incident before lethal damage removes the victim's awareness.
		for observer in get_tree().get_nodes_in_group("police_crime_observers"):
			if observer.has_method("record_incident"): observer.report_assault(actor,attacker)
			elif observer.has_method("report_assault"): observer.report_assault(actor,attacker)
	health = maxf(0.0,health-amount)
	if actor.has_method("combat_react"): actor.combat_react("down" if actor.get_meta("knocked_out",false) else "hit" if health > 0 else "fall")
	if health > 0: return true
	if kind in ["punch","kick","takedown","silent_takedown","abuse"]:
		health=1.0
		actor.set_meta("knocked_out",true)
		actor.set("movement_enabled",false)
		actor.get_node("BodyCollider/BodyShape").set_deferred("disabled",true)
		return true
	dead = true
	actor.set_meta("knocked_out",false)
	actor.set_meta("dead",true)
	actor.set_meta("fear",0.0);actor.set_meta("speaking",false);actor.set_meta("social_warmth",0.0)
	var world:=preload("res://systems/world_context.gd").find_world(actor)
	var awareness:=world.get_node_or_null("CivilianAwareness") if world!=null else null
	if awareness!=null:awareness.settle_face(actor)
	actor.set("movement_enabled",false)
	actor.get_node("BodyCollider/BodyShape").set_deferred("disabled",true)
	var hostile_defeat: bool = is_instance_valid(defence) and defence.active and defence.opponent == attacker
	died.emit()
	if hostile_defeat and is_instance_valid(attacker) and attacker.has_method("react_to_hostile_defeat"):
		attacker.react_to_hostile_defeat(actor)
	return true

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(hit_body): return
	if skeleton == null or spine_bone < 0:return
	var centre := skeleton.to_global(skeleton.get_bone_global_pose(spine_bone).origin)
	torso_shape.global_position=centre
	var up:=Vector3.UP
	if pelvis_bone>=0 and neck_bone>=0:
		var hips:=skeleton.to_global(skeleton.get_bone_global_pose(pelvis_bone).origin)
		var neck:=skeleton.to_global(skeleton.get_bone_global_pose(neck_bone).origin)
		up=(neck-hips).normalized()
		var reference:=Vector3.FORWARD if absf(up.dot(Vector3.FORWARD))<.95 else Vector3.RIGHT
		var right:=up.cross(reference).normalized()
		torso_shape.global_basis=Basis(right,up,right.cross(up).normalized())
	if head_bone >= 0:head_shape.global_position=skeleton.to_global(skeleton.get_bone_global_pose(head_bone).origin)+up*.08
	hit_body.force_update_transform()
