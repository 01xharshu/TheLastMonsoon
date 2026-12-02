extends StaticBody3D
signal hit
var hit_count:=0
func _ready() -> void:
	var mesh:=MeshInstance3D.new();var board:=CylinderMesh.new();board.top_radius=.55;board.bottom_radius=.55;board.height=.15;mesh.mesh=board;mesh.rotation.x=PI/2
	var m:=StandardMaterial3D.new();m.albedo_color=Color("c29e65");mesh.material_override=m;add_child(mesh)
	var collision:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(1.1,1.1,.2);collision.shape=shape;add_child(collision)
func take_damage(_amount: float) -> void:
	hit_count+=1;hit.emit()
