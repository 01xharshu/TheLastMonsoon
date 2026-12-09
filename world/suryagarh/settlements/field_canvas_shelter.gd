extends RefCounted
## Reusable period canvas fly on wooden poles.
const Props = preload("res://world/suryagarh/settlements/activity_props.gd")

static func pitch(parent: Node3D, offset: Vector3, half: Vector2, canvas: Material, wood: Material, ground: Callable) -> Node3D:
	var shelter := Node3D.new()
	shelter.name = "CanvasShelter"
	parent.add_child(shelter,true)
	shelter.global_position = ground.call(parent.to_global(offset))
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0,1.0]:
		for panel in 6:
			var first := lerpf(-half.y,half.y,float(panel)/6.0)
			var last := lerpf(-half.y,half.y,float(panel+1)/6.0)
			var corners := [
				Vector3(0,2.72-.16*cos(first/half.y*PI*.5),first),
				Vector3(side*half.x,1.55-.10*cos(first/half.y*PI*.5),first),
				Vector3(0,2.72-.16*cos(last/half.y*PI*.5),last),
				Vector3(side*half.x,1.55-.10*cos(last/half.y*PI*.5),last),
			]
			for index in [0,1,2,2,1,3]:
				cloth.add_vertex(corners[index])
	cloth.generate_normals()
	var roof := MeshInstance3D.new()
	roof.name = "SaggingCanvas"
	roof.mesh = cloth.commit()
	roof.material_override = canvas
	roof.visibility_range_end = 120.0
	shelter.add_child(roof)
	for end in [-1.0,1.0]:
		for side in [-1.0,0.0,1.0]:
			var top := Vector3(side*half.x,2.73 if side==0 else 1.57,end*half.y)
			var foot := shelter.to_local(ground.call(shelter.to_global(top)))
			var height: float = maxf(.1,top.y-foot.y)
			Props.box(shelter,"TimberPole",(foot+top)*.5,Vector3(.079,height,.079),wood,true)
	return shelter
