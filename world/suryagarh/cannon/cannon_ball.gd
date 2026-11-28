extends Node3D
var velocity:=Vector3.ZERO
var excluded: Array[RID]=[]
var lifetime:=0.0
var owner_gun: Node
func _ready() -> void:
	var mesh:=MeshInstance3D.new();var sphere:=SphereMesh.new();sphere.radius=.065;sphere.height=.13;mesh.mesh=sphere
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.09,.09,.08);mat.metallic=.6;mesh.material_override=mat;add_child(mesh)
func _physics_process(delta: float) -> void:
	lifetime+=delta
	var next:=global_position+velocity*delta+Vector3.DOWN*4.9*delta*delta
	var query:=PhysicsRayQueryParameters3D.create(global_position,next);query.exclude=excluded
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		if is_instance_valid(owner_gun):owner_gun.record_impact(hit)
		if hit.collider.has_method("take_damage"):hit.collider.take_damage(120.0)
		queue_free();return
	global_position=next;velocity.y-=9.8*delta
	if lifetime>8 or global_position.y<-30:queue_free()
