extends Node3D
## One camera-local rain volume. The saved world clock determines the showers.
const FALL_SPEED := 11.0
const PROBE_INTERVAL := 0.2

var rainfall := 0.0
var road_wetness := 0.0
var drops: CPUParticles3D
var streak_material: StandardMaterial3D
var wind: Node
var clock: GameTimeSystem
var player: CharacterBody3D
var shelter_query := PhysicsRayQueryParameters3D.new()
var until_probe := 0.0
var sheltered := false

static func shower_at(minutes: float) -> Vector2:
	# Two showers in a three-day cycle, with different onset times.
	var day := posmod(floori(minutes / 1440.0), 3)
	if day == 2:
		return Vector2.ZERO
	var since_start := fposmod(minutes, 1440.0) - (690.0 if day == 0 else 930.0)
	var fall := smoothstep(0.0, 20.0, since_start) * (1.0 - smoothstep(65.0, 95.0, since_start))
	var wetness := smoothstep(10.0, 55.0, since_start) * (1.0 - smoothstep(95.0, 185.0, since_start))
	return Vector2(fall, wetness)

func _ready() -> void:
	wind = get_tree().root.get_node("WindSystem")
	clock = get_parent().get_node("GameTimeSystem")
	player = get_parent().get_node("Player")
	shelter_query.collision_mask = 1
	shelter_query.exclude = [player.get_rid()]
	var streak := BoxMesh.new()
	streak.size = Vector3(0.005, 0.30, 0.005)
	streak_material = StandardMaterial3D.new()
	streak_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streak_material.albedo_color = Color(0.69, 0.79, 0.87, 0.0)
	streak.material = streak_material
	drops = CPUParticles3D.new()
	drops.name = "RainStreaks"
	drops.amount = 280
	drops.lifetime = 1.08
	drops.fixed_fps = 30
	drops.local_coords = false
	drops.emitting = false
	drops.particle_flag_align_y = true
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(6.0, 0.5, 6.0)
	drops.gravity = Vector3.ZERO
	drops.spread = 0.0
	drops.initial_velocity_min = FALL_SPEED
	drops.initial_velocity_max = FALL_SPEED + 1.5
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.mesh = streak
	add_child(drops)

func _physics_process(delta: float) -> void:
	var weather := shower_at(clock.total_game_minutes)
	rainfall = weather.x
	road_wetness = weather.y
	var camera := get_viewport().get_camera_3d()
	if rainfall <= 0.01 or camera == null or not camera.is_visible_in_tree():
		drops.emitting = false
		drops.hide()
		until_probe = 0.0
		return
	until_probe -= delta
	if until_probe <= 0.0:
		until_probe = PROBE_INTERVAL
		shelter_query.from = camera.global_position + Vector3.UP * 0.2
		shelter_query.to = camera.global_position + Vector3.UP * 18.0
		sheltered = not get_world_3d().direct_space_state.intersect_ray(shelter_query).is_empty()
		drops.direction = (wind.sample(camera.global_position) + Vector3.DOWN * FALL_SPEED).normalized()
		streak_material.albedo_color.a = rainfall * 0.28
	if sheltered:
		drops.emitting = false
		drops.hide()
		return
	drops.global_position = camera.global_position + Vector3.UP * 7.5
	if not drops.emitting:
		drops.restart()
		drops.emitting = true
	drops.show()
