extends CharacterBody3D


# =========================================================
# MOVEMENT SETTINGS
# =========================================================

@export_category("Movement")

@export var walk_speed: float = 4.0

@export var sprint_speed: float = 7.0

@export var acceleration: float = 12.0

@export var deceleration: float = 16.0

@export var jump_velocity: float = 5.0

@export_range(0.05, 0.6, 0.01) var max_walk_step_height: float = 0.38
@export_range(0.0, 0.5, 0.01) var ground_snap_distance: float = 0.45
var step_lift: float = 0.0
var step_ground_grace: float = 0.0
var step_up_grace: float = 0.0
const MAX_HEALTH := 100.0
var health: float = MAX_HEALTH
var melee_reaction_attacker: Node3D
var melee_reaction_turn_time := 0.0

func take_damage(amount: float) -> void:
	if amount <= 0.0 or health <= 0.0: return
	health = maxf(0.0, health - amount)
	if health <= 0.0: get_node("PlayerSafety").show_death.call_deferred()
	WorldAudio.play_at("impact",global_position)
	var climb := get_node_or_null("ClimbComponent")
	if climb != null and climb.active: climb.release_grip()
	var hit_visual := get_node_or_null("VisualRoot/CharacterVisual")
	if hit_visual != null: hit_visual.hit_phase = 0.0

func receive_combat_hit(amount: float, attacker: Node3D) -> void:
	if not get_meta("climbing",false) and get_meta("combat_blocking",false) and survival.stamina>=5:
		var toward:=attacker.global_position-global_position;toward.y=0
		if toward.normalized().dot($VisualRoot.global_basis.z)>.2:
			survival.stamina-=5;take_damage(amount*.2);return
	take_damage(amount)
	if is_instance_valid(attacker):
		melee_reaction_attacker = attacker
		melee_reaction_turn_time = .65
	var combat:=get_node_or_null("CombatInput")
	if combat!=null:combat.interrupt()
	var grapple:=get_node_or_null("RearGrapple")
	if grapple!=null and grapple.active:grapple.cancel()
	var visual:=get_node_or_null("VisualRoot/CharacterVisual")
	if visual!=null:visual.hit_phase=0.0

@export var swim_speed: float = 2.6
var is_swimming := false
var water_surface := 0.0

func set_water_state(active: bool, surface: float) -> void:
	is_swimming = active and (get_meta("mounted_vehicle") if has_meta("mounted_vehicle") else null) == null and not get_meta("climbing",false)
	water_surface = surface


# =========================================================
# CAMERA SETTINGS
# =========================================================

@export_category("Camera")

@export var mouse_sensitivity: float = 0.0025

@export var min_camera_angle: float = -70.0

@export var max_camera_angle: float = 60.0

var first_person := false
var first_person_view: Node3D
var third_person_height: float
var third_person_distance: float
var aim_camera_distance: float = 0.55
var camera_angle_offset := 0.0
var aim_camera_angle_offset := 0.0
var aim_blend := 0.0
var climb_camera_blend := 0.0
var aim_sound: AudioStreamPlayer
const AIM_CLICK = preload("res://audio/weapons/aim_click.wav")

func set_first_person(enabled: bool) -> void:
	first_person = enabled
	if enabled and first_person_view == null:
		first_person_view = preload("res://player/first_person_view.gd").new()
		$CameraPivot/SpringArm3D/Camera3D.add_child(first_person_view)
		first_person_view.setup($VisualRoot/CharacterVisual)
	if first_person_view:
		first_person_view.visible = enabled
	visual_root.visible = not enabled
	camera_pivot.position.y = 0.68 if enabled else third_person_height
	$CameraPivot/SpringArm3D.spring_length = 0.0 if enabled else third_person_distance
	if enabled: $CameraPivot/SpringArm3D.position.x = 0.0
	$CameraPivot/SpringArm3D/Camera3D.near = 0.03 if enabled else 0.05
	if enabled: $CameraPivot/SpringArm3D/Camera3D.fov = 75.0
	# Only snap inward. On return, let the spring arm find a clear position.
	if enabled: $CameraPivot/SpringArm3D/Camera3D.position.z = 0.0


# =========================================================
# NODE REFERENCES
# =========================================================

@onready var camera_pivot: Node3D = (
	$CameraPivot
)


@onready var visual_root: Node3D = (
	$VisualRoot
)


@onready var interaction_ray: RayCast3D = (
	$CameraPivot/SpringArm3D/Camera3D/InteractionRay
)


# =========================================================
# INTERACTION UI
# =========================================================

@onready var primary_interaction_label: Label = (
	$UI/HUDRoot/PrimaryInteractionLabel
)


@onready var secondary_interaction_label: Label = (
	$UI/HUDRoot/SecondaryInteractionLabel
)
@onready var interaction_overlay: Control = $UI/HUDRoot/InteractionOverlay


# =========================================================
# PLAYER SYSTEMS
# =========================================================

@onready var survival: SurvivalComponent = (
	$SurvivalComponent
)


@onready var inventory: InventoryComponent = (
	$InventoryComponent
)


@onready var consumables: ConsumableComponent = (
	$ConsumableComponent
)

@onready var river_water = $RiverWaterComponent


@onready var inventory_ui = (
	$UI/HUDRoot/InventoryPanel
)


# =========================================================
# INTERNAL VARIABLES
# =========================================================

var gravity: float = ProjectSettings.get_setting(
	"physics/3d/default_gravity"
)


var camera_pitch: float = 0.0


var current_interactable: Interactable = null
var hold_target: Interactable = null
var hold_action := ""
var hold_elapsed := 0.0
var hold_lease := -1
var interaction_index: Node


# =========================================================
# STARTUP
# =========================================================

func _ready() -> void:
	# Fresh starting cash; SaveManager replaces inventory with the saved balance on Continue.
	inventory.items["rupees"] = 100
	var safety := preload("res://player/player_safety.gd").new()
	safety.name = "PlayerSafety"
	add_child(safety)
	preload("res://systems/action_permissions.gd").install(self)
	if not inventory.has_water_bag():
		inventory.add_item("water_bag", 1)
		# Starting equipment is already owned when play begins, not a pickup.
		interaction_overlay.rewards.clear()
		interaction_overlay.reward_timer = 0.0
	floor_snap_length = ground_snap_distance

	third_person_height = camera_pivot.position.y
	third_person_distance = $CameraPivot/SpringArm3D.spring_length
	third_person_distance = minf(third_person_distance, 1.25)
	camera_pitch = camera_pivot.rotation.x
	$CameraPivot/SpringArm3D.add_excluded_object(get_rid())
	aim_sound = AudioStreamPlayer.new()
	aim_sound.stream = AIM_CLICK
	aim_sound.volume_db = -20.0
	add_child(aim_sound)

	Input.mouse_mode = (
		Input.MOUSE_MODE_CAPTURED
	)


	interaction_ray.add_exception(
		self
	)


	primary_interaction_label.visible = false

	secondary_interaction_label.visible = false


# =========================================================
# INPUT
# =========================================================

func _unhandled_input(
	event: InputEvent
) -> void:

	# InventoryPanel handles TAB itself.
	#
	# While the inventory is open, gameplay input
	# should not control Arjun.

	if get_meta("provision_shop_open",false) or get_meta("tutorial_reading",false) or inventory_ui.is_open() or get_meta("map_open", false) or get_meta("weapon_wheel_open", false) or get_meta("scroll_open", false) or get_meta("river_action", "") != "" or get_meta("rest_action", "") != "" or get_meta("detention_action", "") != "":
		return


	# -----------------------------------------------------
	# CAMERA
	# -----------------------------------------------------

	if event.is_action_pressed("toggle_view"):
		set_first_person(not first_person)
		get_viewport().set_input_as_handled()

	if event is InputEventMouseMotion:

		_handle_mouse_look(
			event
		)


	# -----------------------------------------------------
	# ESCAPE
	# -----------------------------------------------------

	if event.is_action_pressed(
		"pause"
	):

		if get_parent().has_node("GameMenu"):
			get_parent().get_node("GameMenu").toggle()
		else:
			_toggle_mouse_capture()
		get_viewport().set_input_as_handled()


	# -----------------------------------------------------
	# E — PRIMARY INTERACTION
	# -----------------------------------------------------

	if event.is_action_pressed(
		"interact"
	):

		if (get_meta("mounted_vehicle") if has_meta("mounted_vehicle") else null)==null and not get_meta("climbing",false):
			if Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("context_modifier"):
				_try_secondary_interaction()
			else:
				var selected := _find_interactable()
				if selected != null and selected.hold_duration > 0.0:
					_begin_interaction_hold(selected,"interact")
				else:
					_try_primary_interaction()
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_Q and (get_meta("mounted_vehicle") if has_meta("mounted_vehicle") else null) == null and not get_meta("climbing",false):
		var restraint := get_node_or_null("RearGrapple")
		if restraint != null and (restraint.active or restraint.begin()):
			get_viewport().set_input_as_handled()
			return
		_try_secondary_interaction()


	# -----------------------------------------------------
	# F — SECONDARY INTERACTION
	# -----------------------------------------------------

	if event.is_action_pressed(
		"secondary_interact"
	):
		if has_meta("mounted_vehicle") and get_meta("mounted_vehicle") != null:
			$RideComponent.try_toggle()
		else:
			var selected := _find_interactable()
			if selected != null and selected.hold_duration > 0.0:
				_begin_interaction_hold(selected,"secondary_interact")
			elif selected != null and selected.has_secondary_interaction():
				_try_secondary_interaction()
			else:
				$RideComponent.try_toggle()


	# -----------------------------------------------------
	# 0 — QUICK DRINK
	# -----------------------------------------------------

	if event.is_action_pressed(
		"drink_water"
	):

		consumables.drink_from_water_bag()


# =========================================================
# PHYSICS
# =========================================================

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		cancel_held_interaction()

func cancel_held_interaction() -> void:
	if not hold_action.is_empty():
		_hide_interaction_labels()

func _physics_process(
	delta: float
) -> void:
	if health <= 0.0:
		if not hold_action.is_empty(): _hide_interaction_labels()
		return
	melee_reaction_turn_time = maxf(0.0, melee_reaction_turn_time - delta)
	var escape_remaining := float(get_meta("river_escape_remaining", 0.0))
	if escape_remaining > 0.0:
		set_meta("river_escape_remaining", maxf(0.0, escape_remaining-delta))
		velocity.y -= 9.8*delta
		_move_with_fall_damage()
		if escape_remaining <= delta: get_node("PlayerSafety").finish_river_escape()
		return
	if get_meta("rifle_lesson",false):
		velocity.x=0
		velocity.z=0
		survival.set_sprinting(false)
		_apply_gravity(delta)
		_move_with_fall_damage()
		_hide_interaction_labels()
		return
	if $LongIdle.tick(delta):
		velocity = Vector3.ZERO
		survival.set_sprinting(false)
		_hide_interaction_labels()
		return
	if get_meta("tutorial_reading",false) or get_meta("provision_shop_open",false):
		_hide_interaction_labels()
		velocity = Vector3.ZERO
		survival.set_sprinting(false)
		return
	if get_meta("door_latch_active",false):
		survival.set_sprinting(false)
		return
	if get_meta("paired_combat",false) or get_meta("rest_action", "") != "" or get_meta("detention_action", "") != "":
		velocity = Vector3.ZERO
		survival.set_sprinting(false)
		_hide_interaction_labels()
		return
	if has_meta("combat_dodge"):
		var direction: Vector3=get_meta("combat_dodge")
		velocity.x=direction.x*3.2;velocity.z=direction.z*3.2
		_apply_gravity(delta);_move_with_fall_damage();return
	if get_meta("river_action", "") != "":
		velocity = Vector3.ZERO
		survival.set_sprinting(false)
		_move_with_fall_damage()
		_hide_interaction_labels()
		return

	if (get_meta("mounted_vehicle") if has_meta("mounted_vehicle") else null) != null or get_meta("climbing",false):
		velocity = Vector3.ZERO
		survival.set_sprinting(false)
		_hide_interaction_labels()
		return

	# -----------------------------------------------------
	# INVENTORY OPEN
	# -----------------------------------------------------

	if inventory_ui.is_open() or get_meta("map_open", false) or get_meta("weapon_wheel_open", false) or get_meta("scroll_open", false) or get_meta("document_busy", false):

		_apply_gravity(
			delta
		)


		survival.set_sprinting(
			false
		)


		var water_drift: Vector3=get_meta('river_current',Vector3.ZERO) if is_swimming else Vector3.ZERO

		velocity.x = move_toward(
			velocity.x,
			water_drift.x,
			deceleration
			* delta
		)


		velocity.z = move_toward(
			velocity.z,
			water_drift.z,
			deceleration
			* delta
		)


		_move_with_fall_damage()


		_hide_interaction_labels()


		return


	# -----------------------------------------------------
	# NORMAL GAMEPLAY
	# -----------------------------------------------------

	_apply_gravity(
		delta
	)


	if (not is_instance_valid(hold_target) or hold_target.interaction_pose == "none") and not $StealthStance.is_low():
		_handle_jump()


	if $ClimbComponent.swing_flight <= 0.0 or is_on_floor():
		_handle_movement(delta)
	if hold_target != null and is_instance_valid(hold_target) and hold_target.interaction_pose != "none":
		velocity.x = 0.0
		velocity.z = 0.0


	var movement_start := global_position
	var intended_horizontal := Vector3(velocity.x, 0.0, velocity.z) * delta
	step_ground_grace = 0.15 if is_on_floor() else maxf(0.0, step_ground_grace - delta)
	step_up_grace = maxf(0.0, step_up_grace - delta)
	_move_with_fall_damage()
	_try_walk_step(delta, intended_horizontal)
	_try_walk_step_down()
	# Only distance actually travelled counts as sprint effort. A wall or held
	# ground interaction can stop movement even while Shift + W is pressed.
	var travelled := global_position - movement_start
	var actual_speed := Vector2(travelled.x, travelled.z).length() / maxf(delta, 0.0001)
	if survival.is_sprinting:
		survival.set_sprinting(actual_speed > 0.1, actual_speed / maxf(sprint_speed, 0.1))


	_update_interaction()
	_advance_interaction_hold(delta)


func play_arjun_callout(event: String, interval: int = 18000) -> void:
	var callouts := get_node_or_null("ArjunCallouts")
	if callouts == null:
		callouts = preload("res://player/arjun_callouts.gd").new()
		callouts.name = "ArjunCallouts"
		add_child(callouts)
		callouts.position = Vector3.UP * .5
		callouts.volume_db = -7.0
	callouts.play_event(event, interval)

func react_to_hostile_defeat(victim: Node3D) -> void:
	var threat := false
	for person in get_tree().get_nodes_in_group("combat_actors"):
		if person == victim or person.get_meta("dead", false) or person.get_meta("knocked_out", false):
			continue
		if global_position.distance_squared_to(person.global_position) > 144.0:
			continue
		var defence := person.get_node_or_null("SelfDefence")
		if defence != null and defence.active and defence.opponent == self:
			threat = true
			break
	play_arjun_callout("combat_threat" if threat else "combat_done", 25000)

func _move_with_fall_damage() -> void:
	var landing_speed := -velocity.y if not is_on_floor() else 0.0
	var incoming := velocity
	move_and_slide()
	if get_slide_collision_count() > 0:
		var awareness := get_parent().get_node_or_null("CivilianAwareness")
		if awareness != null:
			awareness.player_contacts(self, incoming)
	if is_on_floor() and landing_speed > 9.0 and not is_swimming and not get_meta("climbing",false) and (get_meta("mounted_vehicle") if has_meta("mounted_vehicle") else null) == null:
		take_damage(MAX_HEALTH if landing_speed >= 15.3 else (landing_speed - 9.0) * 7.0)
	elif is_on_floor() and landing_speed >= 7.0 and not is_swimming and not get_meta("climbing",false) and get_meta("mounted_vehicle", false) in [null, false]:
		play_arjun_callout("close_landing", 30000)

func _try_walk_step(delta: float, horizontal: Vector3) -> void:
	step_lift = move_toward(step_lift, 0.0, delta * 4.0)
	if is_swimming or not is_on_floor() or velocity.y > 0.0:
		return
	# A blocked body may only regain acceleration-sized motion each frame.
	# Keep checking that small motion so a stop at a riser can recover.
	if horizontal.length_squared() < 0.00000001:
		return
	# Only step when the normal slide was blocked in the intended direction.
	var traveled := get_position_delta()
	if Vector2(traveled.x, traveled.z).dot(Vector2(horizontal.x, horizontal.z)) > horizontal.length_squared() * 0.8:
		return
	# Small period props have their own visible colliders; do not step over them.
	for collision_index in get_slide_collision_count():
		var hit := get_slide_collision(collision_index).get_collider()
		if hit is Node and hit.is_in_group("solid_period_prop"):
			return
	var space := get_world_3d().direct_space_state
	var raised := global_transform.translated(Vector3.UP * max_walk_step_height)
	if test_move(global_transform, Vector3.UP * max_walk_step_height):
		return
	if test_move(raised, horizontal):
		return
	var capsule: CapsuleShape3D = $CollisionShape3D.shape
	var probe_forward: Vector3 = horizontal.normalized() * (capsule.radius + 0.08)
	var probe_at: Vector3 = raised.origin + horizontal + probe_forward
	var query := PhysicsRayQueryParameters3D.create(probe_at + Vector3.UP * 0.05, probe_at - Vector3.UP * (capsule.height * 0.5 + max_walk_step_height + 0.2))
	query.exclude = [get_rid()]
	var floor_hit := space.intersect_ray(query)
	if floor_hit.is_empty() or floor_hit.normal.dot(Vector3.UP) < cos(floor_max_angle):
		return
	var rise: float = floor_hit.position.y + capsule.height * 0.5 - global_position.y
	if rise < 0.025 or rise > max_walk_step_height + 0.02:
		return
	global_position = Vector3(global_position.x + horizontal.x, global_position.y + rise, global_position.z + horizontal.z)
	step_lift = maxf(step_lift, rise)
	step_up_grace = 0.25
	velocity.x = horizontal.x / delta
	velocity.z = horizontal.z / delta
	velocity.y = 0.0

func _try_walk_step_down() -> void:
	if is_on_floor() or step_ground_grace <= 0.0 or step_up_grace > 0.0 or is_swimming or velocity.y > 0.0 or velocity.y < -3.0:
		return
	# Sweep the whole capsule down. The rounded capsule can meet a tread edge
	# before its centre reaches that tread; follow that contact without overlap.
	var contact := KinematicCollision3D.new()
	if not test_move(global_transform, Vector3.DOWN * max_walk_step_height, contact):
		return
	if contact.get_normal().y < 0.3:
		return
	global_position += contact.get_travel()
	velocity.y = 0.0
	step_ground_grace = 0.15
	apply_floor_snap()


# =========================================================
# CAMERA
# =========================================================

func _handle_mouse_look(
	event: InputEventMouseMotion
) -> void:
	if SaveManager.active_input_device == "controller" or has_meta("consignment_fpv_camera"): return

	if (
		Input.mouse_mode
		!= Input.MOUSE_MODE_CAPTURED
	):

		return


	# Orbit the camera without rotating the actor or its visual children.
	camera_pivot.rotate_y(
		-event.relative.x
		* mouse_sensitivity
	)


	camera_pitch -= (
		event.relative.y
		* mouse_sensitivity
	)


	camera_pitch = clampf(
		camera_pitch,
		deg_to_rad(
			min_camera_angle
		),
		deg_to_rad(
			max_camera_angle
		)
	)


	camera_pivot.rotation.x = (
		camera_pitch
	)

func _process(delta: float) -> void:
	_update_weapon_camera(delta)
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or inventory_ui.is_open() or get_meta("map_open",false) or get_meta("weapon_wheel_open",false):
		return
	var stick := Input.get_vector("look_left","look_right","look_up","look_down")
	if SaveManager.active_input_device == "controller" and bool(SaveManager.options.get("gyro_aim",false)) and Input.is_action_pressed("aim"):
		var device: int = SaveManager.active_joypad_id
		if device in Input.get_connected_joypads() and Input.has_joy_motion_sensors(device) and Input.is_joy_motion_sensors_calibrated(device):
			var gyro := Input.get_joy_gyroscope(device)
			stick += Vector2(gyro.x,gyro.y) * 0.42
	if has_meta("consignment_fpv_camera"): return
	if stick.length_squared() < 0.0001: return
	camera_pivot.rotate_y(-stick.x * 2.4 * delta)
	camera_pitch = clampf(camera_pitch - stick.y * 1.9 * delta,deg_to_rad(min_camera_angle),deg_to_rad(max_camera_angle))
	camera_pivot.rotation.x = camera_pitch

func _update_weapon_camera(delta: float) -> void:
	if first_person:
		$CameraPivot/SpringArm3D/Camera3D.rotation.x = 0.0
		camera_pivot.position.y = maxf(-.42 if $StealthStance.is_low() else .45,$StealthStance.camera_height()-.05)-$LongIdle.camera_drop()
		return
	var equipment: Node = $VisualRoot/CharacterVisual.equipment
	var gun_aiming: bool = equipment != null and not equipment.stowed and ((equipment.selected == 1 and $RifleCombat.aiming) or (equipment.selected == 3 and $PistolCombat.aiming) or (equipment.selected == 6 and $IndianPistolCombat.aiming) or (equipment.selected == 5 and $DoubleGunCombat.aiming))
	var previous: float = aim_blend
	aim_blend = move_toward(aim_blend, 1.0 if gun_aiming else 0.0, delta * 4.5)
	if previous <= 0.0 and gun_aiming: aim_sound.play()
	var arm: SpringArm3D = $CameraPivot/SpringArm3D
	climb_camera_blend = move_toward(climb_camera_blend,1.0 if get_meta("climbing",false) or ($ClimbComponent.catch_seconds>0 and not is_on_floor()) else 0.0,delta*3.0)
	if get_meta("consignment_camera",false):
		var chasing:bool=get_meta("consignment_camera_chase",false)
		arm.spring_length=lerpf(1.45 if chasing else 4.2,1.25,aim_blend)
		var rear_camera:Node=$CameraPivot/SpringArm3D/Camera3D
		rear_camera.desired_shoulder_offset=lerpf(.42 if chasing else .65,.28,aim_blend)
		arm.position.x=rear_camera.desired_shoulder_offset*rear_camera.shoulder_scale
		camera_pivot.position.y=float(get_meta("consignment_camera_pivot_height",1.0))+lerpf(.04 if chasing else 0.0,0.0,aim_blend)
		rear_camera.fov=lerpf(72.0,58.0,aim_blend)
		rear_camera.rotation.x=0
		return
	var mount: Node = get_meta("mounted_vehicle") if has_meta("mounted_vehicle") else null
	if is_instance_valid(mount) and mount.is_in_group("horses"):
		# Frame horse and rider together; keep the normal orbit and wall clearance.
		var riding_camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
		arm.spring_length = 5.8
		riding_camera.desired_shoulder_offset = 0.0
		arm.position.x = 0.0
		camera_pivot.position.y = 0.65
		riding_camera.fov = 70.0
		riding_camera.rotation.x = deg_to_rad(-8.0)
		return
	var travel_distance := lerpf(third_person_distance,maxf(third_person_distance,2.8),climb_camera_blend)
	arm.spring_length = lerpf(travel_distance, aim_camera_distance + (0.20 if equipment != null and equipment.selected in [3,6] else 0.40), aim_blend)
	var camera_clearance: Camera3D = $CameraPivot/SpringArm3D/Camera3D
	camera_clearance.desired_shoulder_offset = lerpf(lerpf(.6,.35,climb_camera_blend), .50, aim_blend)
	arm.position.x = camera_clearance.desired_shoulder_offset * camera_clearance.shoulder_scale
	var stance_height: float = $StealthStance.camera_height()-$LongIdle.camera_drop()
	var aimed_height := stance_height if $StealthStance.is_low() else maxf(.45,stance_height-1.00)
	camera_pivot.position.y = lerpf(stance_height, aimed_height, aim_blend)
	$CameraPivot/SpringArm3D/Camera3D.fov = lerpf(75.0, 54.0, aim_blend)
	$CameraPivot/SpringArm3D/Camera3D.rotation.x = deg_to_rad(lerpf(camera_angle_offset,aim_camera_angle_offset,aim_blend))


# =========================================================
# MOVEMENT
# =========================================================

func _handle_movement(
	delta: float
) -> void:

	var input_vector := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_backward"
	)


	var input_direction := Vector3(
		input_vector.x,
		0.0,
		input_vector.y
	)


	# Movement follows camera yaw only; looking up/down cannot change speed.
	input_direction = (
		Basis(Vector3.UP, camera_pivot.global_rotation.y)
		* input_direction
	).normalized()


	# -----------------------------------------------------
	# SPRINT
	# -----------------------------------------------------

	# Escape from a low stance only after the existing standing-clearance check.
	if Input.is_action_pressed("sprint") and input_direction != Vector3.ZERO and $StealthStance.is_low():
		$StealthStance.stand()

	var wants_to_sprint: bool = (
		Input.is_action_pressed(
			"sprint"
		)
		and input_direction
		!= Vector3.ZERO
		and not $StealthStance.is_low()
	)


	var is_sprinting: bool = (
		wants_to_sprint
		and survival.can_sprint()
		and not is_swimming
	)


	survival.set_sprinting(
		is_sprinting
	)


	# -----------------------------------------------------
	# SPEED
	# -----------------------------------------------------

	var river_current: Vector3=get_meta('river_current',Vector3.ZERO) if is_swimming else Vector3.ZERO
	velocity-=river_current

	var current_speed := swim_speed if is_swimming else walk_speed
	if $StealthStance.is_low(): current_speed = $StealthStance.move_speed()


	if is_sprinting:

		current_speed = (
			sprint_speed
		)


	# -----------------------------------------------------
	# MOVING
	# -----------------------------------------------------

	if input_direction != Vector3.ZERO:

		velocity.x = move_toward(
			velocity.x,
			input_direction.x
			* current_speed,
			acceleration
			* delta
		)


		velocity.z = move_toward(
			velocity.z,
			input_direction.z
			* current_speed,
			acceleration
			* delta
		)


		_rotate_character_visual(
			input_direction,
			delta
		)


	# -----------------------------------------------------
	# STOPPING
	# -----------------------------------------------------

	else:
		# Regain awareness of a melee attacker while idle; movement and special
		# poses keep their own facing authority.
		if melee_reaction_turn_time > 0.0 and is_instance_valid(melee_reaction_attacker) and not get_meta("story_cinematic", false):
			var toward_attacker := melee_reaction_attacker.global_position - global_position
			toward_attacker.y = 0.0
			if toward_attacker.length_squared() > .001:
				_rotate_character_visual(toward_attacker, delta)

		survival.set_sprinting(
			false
		)


		velocity.x = move_toward(
			velocity.x,
			0.0,
			deceleration
			* delta
		)


		velocity.z = move_toward(
			velocity.z,
			0.0,
			deceleration
			* delta
		)

	velocity+=river_current


# =========================================================
# VISUAL ROTATION
# =========================================================

func _rotate_character_visual(
	direction: Vector3,
	delta: float
) -> void:

	if (
		direction.length_squared()
		== 0.0
	):

		return


	var target_angle := atan2(
		direction.x,
		direction.z
	)


	visual_root.global_rotation.y = lerp_angle(
		visual_root.global_rotation.y,
		target_angle,
		1.0 - exp(-10.0 * delta)
	)


# =========================================================
# GRAVITY
# =========================================================

func _apply_gravity(
	delta: float
) -> void:

	if is_swimming:
		# Damped buoyancy keeps the head above the surface, even with inventory open.
		var target_y := water_surface - 0.25
		velocity.y = move_toward(velocity.y, clampf((target_y - global_position.y) * 4.0, -2.0, 3.0), delta * 10.0)
	elif not is_on_floor():

		velocity.y -= (
			gravity
			* delta
		)


# =========================================================
# JUMP
# =========================================================

func _handle_jump() -> void:
	# The key that completed a cutscene must not also launch the player.
	if get_meta("cinematic_jump_block_until_released",false):
		if Input.is_action_pressed("jump"):return
		remove_meta("cinematic_jump_block_until_released")
	if Input.is_action_just_pressed("jump"):
		if $ClimbComponent.start_upper_departure():
			play_arjun_callout("risky_move", 30000)
			return
		if $ClimbComponent.try_start():
			return

	if (
		Input.is_action_just_pressed(
			"jump"
		)
		and is_on_floor()
		and not is_swimming
		and preload("res://player/contextual_jump.gd").new().available(self,visual_root.global_basis.z,max_walk_step_height,jump_velocity*jump_velocity/(2.0*gravity))
	):

		velocity.y = (
			jump_velocity
		)
		$ClimbComponent.arm_jump()
		WorldAudio.play_at("cloth",global_position,-24.0)
		ControllerFeedback.pulse("jump")


# =========================================================
# INTERACTION DETECTION
# =========================================================

func _find_interactable() -> Interactable:
	var forward: Vector3 = -camera_pivot.global_basis.z if first_person else visual_root.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var view_camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
	var view_rect: Rect2 = get_viewport().get_visible_rect()
	var best: Interactable
	var best_score := -INF
	var origin := global_position + Vector3.UP * 1.35
	for node in nearby_interactables():
		if not is_instance_valid(node) or node.is_queued_for_deletion(): continue
		var candidate := node as Interactable
		if candidate == null: continue
		# Door roots can be far from their latch: retain the authored anchor for range.
		var target_point := candidate.interaction_anchor() if candidate.is_in_group("house_doors") else candidate.global_position
		var offset := target_point - global_position
		if offset.length_squared() > candidate.interaction_max_distance * candidate.interaction_max_distance: continue
		if not candidate.interaction_available(): continue
		var distance := offset.length()
		var screen_point := Vector2.ZERO
		if view_camera != null and (candidate.is_in_group("weapon_pickups") or candidate.is_in_group("family_weapon_racks")):
			if view_camera.is_position_behind(candidate.interaction_anchor()): continue
			screen_point = view_camera.unproject_position(candidate.interaction_anchor())
			if not view_rect.has_point(screen_point): continue
		var flat := Vector3(offset.x, 0, offset.z)
		var alignment := forward.dot(flat.normalized()) if flat.length() > 0.1 else 1.0
		if alignment < 0.65: continue
		var query := PhysicsRayQueryParameters3D.create(origin, target_point)
		query.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit.collider != candidate:
			query.from = global_position + Vector3.UP * 0.2
			hit = get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit.collider != candidate: continue
		var score := alignment * 2.0 - distance * 0.25
		if (candidate.is_in_group("weapon_pickups") or candidate.is_in_group("family_weapon_racks")) and view_camera != null:
			score -= screen_point.distance_to(view_rect.size * 0.5) / maxf(view_rect.size.y, 1.0) * 1.5
		if score > best_score:
			best = candidate
			best_score = score
	return best

func nearby_interactables(marker_range := 0.0) -> Array[Node]:
	if not is_instance_valid(interaction_index):
		var world:=preload("res://systems/world_context.gd").find_world(self)
		if world==null:return get_tree().get_nodes_in_group("interactables")
		interaction_index=world.get_node_or_null("InteractionSpatialIndex")
		if interaction_index==null:
			interaction_index=preload("res://systems/interaction_spatial_index.gd").new()
			interaction_index.name="InteractionSpatialIndex";world.add_child(interaction_index)
	return interaction_index.candidates(global_position,marker_range)

func _hold_target_reachable(target: Interactable) -> bool:
	if not is_instance_valid(target) or not target.is_inside_tree() or target.is_queued_for_deletion():
		return false
	if not target.interaction_available():
		return false
	var anchor := target.interaction_anchor() if target.is_in_group("house_doors") else target.global_position
	return global_position.distance_to(anchor) <= target.interaction_max_distance

func _update_interaction() -> void:
	if _hold_target_reachable(hold_target) and Input.is_action_pressed(hold_action):
		current_interactable = hold_target
	else:
		current_interactable = _find_interactable()
	if current_interactable == null:
		interaction_overlay.set_target(null)
		if river_water.can_use_river() and inventory.has_water_bag() and inventory.get_available_water_capacity_liters() > 0.0:
			primary_interaction_label.visible = false
			secondary_interaction_label.visible = false
			interaction_overlay.set_river_actions(true, false)
		else:
			_hide_interaction_labels()
		return
	interaction_overlay.set_river_actions(false, false)
	primary_interaction_label.visible = false
	secondary_interaction_label.visible = false
	interaction_overlay.set_target(current_interactable,hold_elapsed/maxf(current_interactable.hold_duration,.001) if hold_target == current_interactable else 0.0)

func _begin_interaction_hold(selected: Interactable, action: String) -> void:
	_cancel_interaction_hold()
	if not _hold_target_reachable(selected):
		return
	var domains: Array[StringName]=[&"attack",&"board"]
	if selected.interaction_pose!="none": domains.append(&"move")
	hold_lease=get_node("ActionPermissions").acquire(selected,domains)
	if hold_lease<0: return
	hold_target = selected
	hold_action = action
	hold_elapsed = 0.0
	set_meta("interaction_reach",selected.interaction_pose != "none")
	set_meta("interaction_pose_kind",selected.interaction_pose)
	interaction_overlay.set_target(selected,0.0)

func _advance_interaction_hold(delta: float) -> void:
	if hold_action.is_empty():
		return
	if not _hold_target_reachable(hold_target) or hold_target != current_interactable or not Input.is_action_pressed(hold_action):
		_cancel_interaction_hold()
		interaction_overlay.set_target(null)
		return
	hold_elapsed += delta
	interaction_overlay.set_target(hold_target,hold_elapsed/maxf(hold_target.hold_duration,.001))
	if hold_elapsed >= hold_target.hold_duration:
		var completed := hold_target
		_cancel_interaction_hold()
		WorldAudio.interaction(completed)
		completed.interact(self)
		ControllerFeedback.pulse("interaction")


# =========================================================
# HIDE INTERACTION LABELS
# =========================================================

func _release_hold_lease() -> void:
	var permissions:=get_node_or_null("ActionPermissions")
	if permissions!=null and hold_lease>=0: permissions.release(hold_lease)
	hold_lease=-1

func _cancel_interaction_hold() -> void:
	_release_hold_lease()
	hold_target = null
	hold_action = ""
	hold_elapsed = 0.0
	set_meta("interaction_reach", false)
	set_meta("interaction_pose_kind", "none")

func _hide_interaction_labels() -> void:
	_cancel_interaction_hold()

	primary_interaction_label.visible = false

	secondary_interaction_label.visible = false
	interaction_overlay.set_target(null)
	interaction_overlay.set_river_actions(false, false)


# =========================================================
# E — PRIMARY
# =========================================================

func _try_primary_interaction() -> void:

	current_interactable = _find_interactable()

	if current_interactable == null:
		if river_water.can_use_river() and inventory.has_water_bag() and inventory.get_available_water_capacity_liters() > 0.0 and river_water.start_fill(): ControllerFeedback.pulse("interaction")
		return


	WorldAudio.interaction(current_interactable)
	current_interactable.interact(
		self
	)
	ControllerFeedback.pulse("interaction")


# =========================================================
# F — SECONDARY
# =========================================================

func _try_secondary_interaction() -> void:

	current_interactable = _find_interactable()

	if current_interactable == null:
		return


	if not (
		current_interactable
		.has_secondary_interaction()
	):

		return


	WorldAudio.interaction(current_interactable)
	current_interactable.secondary_interact(
		self
	)
	ControllerFeedback.pulse("interaction")


# =========================================================
# MOUSE CAPTURE
# =========================================================

func _toggle_mouse_capture() -> void:

	if (
		Input.mouse_mode
		== Input.MOUSE_MODE_CAPTURED
	):

		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE
		)


	else:

		Input.mouse_mode = (
			Input.MOUSE_MODE_CAPTURED
		)
