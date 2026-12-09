extends Node
## The existing idle owner supplies the seat pose and interruption rules.
var camera: Camera3D
var previous: Camera3D
var angle := 0.0
var body_visible := true
var hands_visible := false
var query := PhysicsRayQueryParameters3D.new()
@onready var idle: Node = get_parent()
@onready var actor: CharacterBody3D = idle.get_parent()

func _ready() -> void:
	query.collision_mask = 1
	query.exclude = [actor.get_rid()]
	camera = Camera3D.new()
	camera.name = "IdleShot"
	camera.fov = 43.0
	add_child(camera)

func _physics_process(delta: float) -> void:
	if actor.get_meta("photo_mode_open", false):
		return
	# Wait for the HUD fade before cutting. Unsafe ground retains the standing pose.
	if idle.elapsed < idle.sit_after or idle.idle_ui.opacity > 0.08 or not idle.eligible():
		restore()
		return
	var current := get_viewport().get_camera_3d()
	var gameplay: Camera3D = actor.get_node("CameraPivot/SpringArm3D/Camera3D")
	if current != camera and current != gameplay:
		return
	var height: float = lerpf(0.39, -0.36, idle.seat)
	var target := actor.global_position + Vector3.UP * height
	if current == gameplay:
		angle = atan2(actor.get_node("VisualRoot").global_basis.z.x, actor.get_node("VisualRoot").global_basis.z.z) + 0.82
	else:
		angle += delta * 0.065
	var offset := Vector3(sin(angle) * 3.6, 0.66, cos(angle) * 3.6)
	query.from = target
	query.to = target + offset
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		offset = offset.normalized() * maxf(0.0, target.distance_to(hit.position) - 0.28)
	if offset.length() < 1.15:
		restore()
		return
	camera.look_at_from_position(target + offset, target)
	if current != camera:
		previous = current
		body_visible = actor.visual_root.visible
		actor.visual_root.show()
		if is_instance_valid(actor.first_person_view):
			hands_visible = actor.first_person_view.visible
			actor.first_person_view.hide()
		camera.make_current()

func restore() -> void:
	if is_instance_valid(camera) and camera.current and is_instance_valid(previous):
		previous.make_current()
		actor.visual_root.visible = body_visible
		if is_instance_valid(actor.first_person_view):
			actor.first_person_view.visible = hands_visible
	previous = null
