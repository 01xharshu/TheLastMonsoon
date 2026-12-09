extends CanvasLayer
## Holds the current gameplay frame while a separate lens composes the photograph.
const Style = preload("res://ui/menu_style.gd")
const MAX_DISTANCE := 18.0
const GRADES := ["Natural", "Muted", "Monochrome"]

var active := false
var orbit := true
var saving := false
var camera: Camera3D
var previous: Camera3D
var grade_environment: Environment
var lens: CameraAttributesPractical
var overlay: PanelContainer
var status: Label
var hidden: Array[CanvasLayer] = []
var previous_mouse: Input.MouseMode
var body_visible := true
var hands_visible := false
var capture_session := 0
var anchor := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var radius := 3.4
var grade := 0
var focus := 4.0
var depth := false
var query := PhysicsRayQueryParameters3D.new()
@onready var actor: CharacterBody3D = get_parent().get_parent()

static func is_shortcut(event: InputEvent) -> bool:
	return event is InputEventKey and (event.physical_keycode == KEY_F6 or event.keycode == KEY_F6)

func _ready() -> void:
	layer = 140
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	camera = Camera3D.new()
	camera.name = "PhotoCamera"
	add_child(camera)
	lens = CameraAttributesPractical.new()
	camera.attributes = lens
	query.collision_mask = 1
	query.exclude = [actor.get_rid()]
	overlay = PanelContainer.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	overlay.offset_left = -410
	overlay.offset_right = -24
	overlay.offset_top = -203
	overlay.offset_bottom = -24
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.theme = Style.make_theme()
	overlay.add_theme_stylebox_override("panel", Style.style(Color(.045,.057,.049,.88), Color(.60,.52,.35,.85), 10))
	add_child(overlay)
	var lines := VBoxContainer.new()
	overlay.add_child(lines)
	var title := Label.new()
	title.text = "Photo mode"
	title.add_theme_font_size_override("font_size", 21)
	lines.add_child(title)
	status = Label.new()
	lines.add_child(status)
	var controls := Label.new()
	controls.text = "Mouse / right stick   Aim\nWASD / left stick   Move     Q / E   Lower / raise\nWheel   Zoom     O   Orbit / free     R   Roll\nB   Focus blur     [ / ]   Focus     C   Filter\nH   Hide controls     Enter   Capture     Esc   Exit"
	lines.add_child(controls)
	overlay.hide()

func can_begin() -> bool:
	if active or get_tree().paused or actor.health <= 0.0 or not actor.is_physics_processing():
		return false
	if preload("res://systems/world_startup.gd").current != null or actor.inventory_ui.is_open():
		return false
	for flag in ["opening_active","story_cinematic","tutorial_reading","map_open","scroll_open","document_busy","weapon_wheel_open","weapon_inspection_open","telescope_open","provision_shop_open","rifle_lesson","door_latch_active","paired_combat"]:
		if actor.get_meta(flag, false):
			return false
	return actor.get_meta("detention_action", "") == ""

func begin() -> bool:
	if not can_begin():
		return false
	previous = get_viewport().get_camera_3d()
	var idle_camera := get_parent().get_node("CinematicIdleCamera")
	if previous == null or (previous != actor.get_node("CameraPivot/SpringArm3D/Camera3D") and previous != idle_camera.camera):
		return false
	actor.set_meta("photo_mode_open", true)
	get_parent().idle_ui.restore()
	active = true
	capture_session += 1
	body_visible = actor.visual_root.visible
	actor.visual_root.show()
	if is_instance_valid(actor.first_person_view):
		hands_visible = actor.first_person_view.visible
		actor.first_person_view.hide()
	orbit = false
	grade = 0
	depth = false
	lens.dof_blur_far_enabled = false
	lens.dof_blur_near_enabled = false
	camera.global_transform = previous.global_transform
	camera.fov = previous.fov
	camera.far = previous.far
	camera.cull_mask = previous.cull_mask
	yaw = camera.global_rotation.y
	pitch = camera.global_rotation.x
	var environment: Environment = previous.environment
	if environment == null:
		environment = actor.get_world_3d().environment
	grade_environment = environment.duplicate() as Environment if environment != null else null
	camera.environment = grade_environment
	hidden.clear()
	for layer_node in actor.get_parent().find_children("*", "CanvasLayer", true, false):
		if layer_node != self and layer_node.visible and layer_node.layer >= 0:
			hidden.append(layer_node)
			layer_node.hide()
	previous_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().paused = true
	camera.make_current()
	overlay.show()
	set_process(true)
	_refresh()
	return true

func close() -> void:
	if not active:
		return
	active = false
	saving = false
	actor.visual_root.visible = body_visible
	if is_instance_valid(actor.first_person_view):
		actor.first_person_view.visible = hands_visible
	set_process(false)
	overlay.hide()
	if is_instance_valid(previous):
		previous.make_current()
	for canvas in hidden:
		if is_instance_valid(canvas):
			canvas.show()
	hidden.clear()
	camera.environment = null
	grade_environment = null
	actor.remove_meta("photo_mode_open")
	Input.mouse_mode = previous_mouse
	get_tree().paused = false

func _exit_tree() -> void:
	if active and is_instance_valid(actor):
		close()

func _input(event: InputEvent) -> void:
	if not active:
		if is_shortcut(event) and event.is_pressed() and not event.is_echo() and begin():
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion:
		_look(event.screen_relative * .003)
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _zoom(-4.0)
			MOUSE_BUTTON_WHEEL_DOWN: _zoom(4.0)
			MOUSE_BUTTON_LEFT: capture()
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_B: close()
			JOY_BUTTON_A: capture()
			JOY_BUTTON_Y: _toggle_orbit()
			JOY_BUTTON_X: overlay.visible = not overlay.visible
			JOY_BUTTON_LEFT_SHOULDER: _zoom(-4.0)
			JOY_BUTTON_RIGHT_SHOULDER: _zoom(4.0)
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode else event.keycode
	match key:
		KEY_ESCAPE, KEY_F6: close()
		KEY_ENTER, KEY_KP_ENTER: capture()
		KEY_H: overlay.visible = not overlay.visible
		KEY_O: _toggle_orbit()
		KEY_R: camera.rotation.z = wrapf(camera.rotation.z + deg_to_rad(5.0), -PI, PI)
		KEY_B:
			depth = not depth
			_update_focus()
		KEY_BRACKETLEFT: _focus_step(-.5)
		KEY_BRACKETRIGHT: _focus_step(.5)
		KEY_C:
			grade = (grade + 1) % GRADES.size()
			if grade_environment != null:
				grade_environment.adjustment_enabled = grade != 0
				grade_environment.adjustment_saturation = [1.0, .83, 0.0][grade]
				grade_environment.adjustment_contrast = [1.0, 1.09, 1.16][grade]
				grade_environment.adjustment_brightness = [1.0, 1.035, 1.0][grade]
			_refresh()

func _look(delta: Vector2) -> void:
	yaw -= delta.x
	pitch = clampf(pitch - delta.y, -1.35, 1.35)

func _process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	_look(stick * delta * 1.6)
	var travel := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var height := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	var basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var position := camera.global_position
	if orbit:
		var nudge := basis.x * travel.x + Vector3.UP * height
		anchor = actor.global_position + (anchor - actor.global_position + nudge * delta * 2.0).limit_length(3.0)
		radius = clampf(radius + travel.y * delta * 3.0, 1.2, 10.0)
		position = _clear_path(anchor, anchor + basis.z * radius)
	else:
		var shift := basis * Vector3(travel.x, 0, travel.y) + Vector3.UP * height
		var desired := actor.global_position + (position - actor.global_position + shift * delta * 4.0).limit_length(MAX_DISTANCE)
		position = _clear_path(position, desired)
	camera.global_position = position
	camera.global_rotation = Vector3(pitch, yaw, camera.rotation.z)

func _clear_path(from: Vector3, to: Vector3) -> Vector3:
	if from.distance_squared_to(to) < .000001:
		return to
	query.from = from
	query.to = to
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(query)
	return to if hit.is_empty() else from.move_toward(hit.position, maxf(0.0, from.distance_to(hit.position) - .24))

func _toggle_orbit() -> void:
	orbit = not orbit
	if orbit:
		anchor = actor.global_position + Vector3.UP * lerpf(.45, -.25, get_parent().seat)
		var offset := camera.global_position - anchor
		radius = clampf(offset.length(), 1.2, 10.0)
		if offset.length_squared() > .01:
			yaw = atan2(offset.x, offset.z)
			pitch = clampf(-asin(offset.normalized().y), -1.35, 1.35)
	_refresh()

func _zoom(change: float) -> void:
	camera.fov = clampf(camera.fov + change, 22.0, 90.0)
	_refresh()

func _focus_step(change: float) -> void:
	focus = clampf(focus + change, 1.0, 24.0)
	_update_focus()

func _update_focus() -> void:
	lens.dof_blur_near_enabled = depth
	lens.dof_blur_far_enabled = depth
	lens.dof_blur_near_distance = focus * .7
	lens.dof_blur_far_distance = focus * 1.3
	lens.dof_blur_amount = .09
	_refresh()

func _refresh() -> void:
	status.text = "%s  ·  %d°  ·  %s  ·  %s" % [
		"Orbit" if orbit else "Free camera", roundi(camera.fov), GRADES[grade],
		"Focus %.1f m" % focus if depth else "Focus blur off"]

func capture() -> void:
	if not active or saving or DisplayServer.get_name() == "headless":
		return
	saving = true
	var session := capture_session
	var show_controls := overlay.visible
	overlay.hide()
	await RenderingServer.frame_post_draw
	if not active or capture_session != session:
		return
	var image := get_viewport().get_texture().get_image()
	var directory := "user://Photos"
	var error := DirAccess.make_dir_recursive_absolute(directory)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var file := "Monsoon-%s-%d.png" % [stamp, Time.get_ticks_msec()]
	if error == OK:
		error = image.save_png(directory.path_join(file))
	overlay.visible = show_controls
	_refresh()
	status.text = "Saved to Photos" if error == OK else "Capture failed (%s)" % error
	saving = false
