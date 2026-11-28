extends Node
## Fixed gunner view: cannon and camera share traverse/elevation; no free look or head bob.
var gun: Node3D
var actor: CharacterBody3D
var camera: Camera3D
var previous_camera: Camera3D
var first_person := true
var controls_open := false
var zoom := 0.0
var shot_kick := 0.0
var last_shots := 0
const IGNITION_PROP_LAYER := 1 << 18
const OPERATOR_VIEW_LAYER := 1 << 17
const MOUNT := Vector3(0,1.55,-.15)
const DEFAULT_FOV := 48.0
const FOCUS_FOV := 34.0
var ready_frames := 0
var closed := false
func _ready() -> void:
	process_priority=90
	previous_camera=get_viewport().get_camera_3d()
	camera=Camera3D.new();camera.name="CannonGunnerCamera";camera.near=.04;camera.fov=DEFAULT_FOV;camera.set_as_top_level(true);add_child(camera)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	last_shots=gun.shots_fired
	camera.make_current()
func activate() -> void:camera.make_current()
func set_first_person(value: bool) -> void:first_person=value;activate()
func set_controls(value: bool) -> void:
	controls_open=value
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
func _process(delta: float) -> void:
	if closed or not is_instance_valid(gun.operator_motion) or gun.operator==null:return
	var motion:Node=gun.operator_motion
	if not controls_open and gun.pending_fire<=0 and not motion.returning:
		var look:=Input.get_vector("look_left","look_right","look_up","look_down")
		if look.length()>.01:gun.set_aim(gun.traverse+look.x*delta*28,gun.elevation-look.y*delta*22)
	zoom=move_toward(zoom,1.0 if Input.is_action_pressed("aim") and not controls_open else 0.0,delta*5)
	camera.fov=lerpf(DEFAULT_FOV,FOCUS_FOV,zoom) if first_person else 58
	if gun.shots_fired!=last_shots:
		last_shots=gun.shots_fired;shot_kick=1.0
	shot_kick=move_toward(shot_kick,0,delta*5.0)
	if first_person:
		camera.cull_mask=0xFFFFF & ~IGNITION_PROP_LAYER & ~OPERATOR_VIEW_LAYER
		# A fixed carriage-relative mount. Only aiming and a brief shot impulse move the view.
		var mount:Vector3=gun.to_global(MOUNT+Vector3(0,0,gun.loading_offset))
		var forward:Vector3=-gun.barrel.global_basis.z
		camera.global_position=mount+gun.global_basis.z*shot_kick*.07
		var pitch_kick:=sin(shot_kick*PI*.5)*.025
		camera.look_at(camera.global_position+forward*10+Vector3.UP*pitch_kick*10)

	else:
		camera.cull_mask=0xFFFFF
		camera.global_position=gun.global_position+gun.global_basis*Vector3(-5.5,3.0,5.5)
		camera.look_at(gun.global_position+Vector3.UP)
	ready_frames+=1
func _input(event: InputEvent) -> void:
	if closed:return
	if event.is_action_pressed("open_map") or event.is_action_pressed("toggle_inventory"):
		gun.stop_operating();return
	if event.is_action_pressed("toggle_view"):
		set_first_person(not first_person);get_viewport().set_input_as_handled();return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_TAB:
		set_controls(not controls_open);get_viewport().set_input_as_handled();return
	if controls_open:return
	if event is InputEventMouseMotion:
		gun.set_aim(gun.traverse+event.relative.x*.08,gun.elevation-event.relative.y*.08)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack"):
		gun.fire();get_viewport().set_input_as_handled()
	elif event.is_action_pressed("reload"):
		gun.start_reload();get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and not gun.trained:
		gun.practice_next();get_viewport().set_input_as_handled()
func finish() -> void:
	if closed:return
	closed=true
	if is_instance_valid(previous_camera) and previous_camera.is_inside_tree():previous_camera.make_current()
	if is_instance_valid(camera):camera.queue_free()
func _exit_tree() -> void:finish()
