extends SceneTree
## Safety-envelope geometry only; no human or placeholder geometry is made.
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var social:Script=load("res://world/suryagarh/population_social.gd")
	var cases:Array=[
		[Vector3(0,0,-5),Vector3(0,0,-1),false,"walking away ahead"],
		[Vector3(0,0,-5),Vector3(0,0,1),true,"approaching front"],
		[Vector3(0,0,3),Vector3(0,0,1),false,"walking away behind"],
		[Vector3(0,0,3),Vector3(0,0,-1),true,"approaching rear"],
		[Vector3(1,0,0),Vector3(1,0,0),false,"leaving right side"],
		[Vector3(-1,0,0),Vector3(-1,0,0),false,"leaving left side"],
		[Vector3(1,0,0),Vector3(-1,0,0),true,"crossing into body"],
		[Vector3(0,0,0),Vector3(0,0,-1),true,"inside body"],
		[Vector3(0,0,-10),Vector3(0,0,1),false,"outside front zone"],
		[Vector3(0,4,-5),Vector3(0,0,1),false,"different floor"]]
	var errors:Array[String]=[]
	for item in cases:
		if social.cart_blocks_walk(item[0],item[1])!=item[2]:errors.append(item[3])
	print("CART PEDESTRIAN PACING ",JSON.stringify({"passed":errors.is_empty(),"checks":cases.size(),"errors":errors}))
	await root.get_node("SaveManager").quit_game(0 if errors.is_empty() else 1)
