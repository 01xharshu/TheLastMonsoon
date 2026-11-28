extends Node3D
## Transient visual candidate: emitted in world space, independent of camera/aim changes.
const DURATION := 3.0
var direction := Vector3.FORWARD
var age := 0.0
var smoke: CPUParticles3D
var flash: OmniLight3D
func _ready() -> void:
	direction = direction.normalized()
	flash = OmniLight3D.new()
	flash.light_color = Color(1.0, .68, .28)
	flash.light_energy = 8.0
	flash.omni_range = 8.0
	add_child(flash)
	smoke = CPUParticles3D.new()
	smoke.emitting = false
	smoke.local_coords = false
	smoke.one_shot = true
	smoke.amount = 48
	smoke.lifetime = 2.4
	smoke.explosiveness = 1.0
	smoke.direction = direction
	smoke.spread = 18.0
	smoke.initial_velocity_min = 2.5
	smoke.initial_velocity_max = 5.5
	smoke.gravity = Vector3(0, .65, 0)
	smoke.damping_min = .7
	smoke.damping_max = 1.3
	smoke.scale_amount_min = .35
	smoke.scale_amount_max = .65
	var growth := Curve.new()
	growth.add_point(Vector2(0, .35))
	growth.add_point(Vector2(.35, 1.0))
	growth.add_point(Vector2(1, 1.0))
	smoke.scale_amount_curve = growth
	var fade := Gradient.new()
	fade.set_color(0, Color(.64, .61, .55, .65))
	fade.set_color(1, Color(.69, .67, .61, 0))
	smoke.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2(2.0, 2.0)
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/suryagarh/cannon/powder_smoke.gdshader")
	puff.material = material
	smoke.mesh = puff
	add_child(smoke)
	smoke.emitting = true
func _process(delta: float) -> void:
	age += delta
	flash.light_energy = 8.0 * maxf(0, 1.0 - age / .09)
	if age >= DURATION:
		queue_free()
