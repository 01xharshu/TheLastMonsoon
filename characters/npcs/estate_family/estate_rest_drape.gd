extends "res://characters/npcs/households/household_drape.gd"
## Reuse the household's continuous pose-following cloth for Indian lower wraps.
func configure(person: Node3D) -> bool:
	actor=person;rig=actor.get("_skeleton");female=actor.get("movement_profile")==&"female"
	var originals:Array[MeshInstance3D]=[]
	for mesh:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		var label:=str(mesh.name).to_lower()
		if "wrapped sari lower drape" in label or "wrapped dhoti" in label:
			cotton=mesh.get_active_material(0);originals.append(mesh)
		elif "sari lower border" in label or "dhoti woven border" in label:
			border=mesh.get_active_material(0);originals.append(mesh)
	if cotton==null:return false
	for mesh in originals:mesh.hide()
	garment=MeshInstance3D.new();garment.name="EstateContinuousLowerWrap"
	add_child(garment);update_pose()
	return true
