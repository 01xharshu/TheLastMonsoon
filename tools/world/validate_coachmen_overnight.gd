extends SceneTree
var travels:Array[Node]=[]
var errors:Array[String]=[]
var clock:GameTimeSystem
var camera:Camera3D
var capture_mode:=false
var captured:Dictionary={}

func _initialize() -> void:_run.call_deferred()
func _advance() -> void:
	for travel in travels:travel.step(.1)
	await physics_frame
	if capture_mode:
		for travel in travels:
			var life=travel.driver_life
			if life.phase not in ["step_down","quarters","step_up","sit_box"]:continue
			if life.phase=="quarters" and life.daily.pose_amount<.999:continue
			if life.phase!="quarters" and life.elapsed<.75:continue
			var label:String=str(travel.coach.name).to_snake_case()+"_"+str(life.phase)
			if captured.has(label):continue
			captured[label]=true
			var actor:Node3D=travel.driver
			camera.global_position=actor.global_position+travel.coach.global_basis.x*life.side*3.0+travel.coach.global_basis.z*2.0+Vector3(0,1.8,0)
			camera.look_at(actor.global_position+Vector3(0,.9,0))
			if life.phase=="quarters":
				camera.global_position=actor.global_position+Vector3(0,1.8,1.8)
				camera.look_at(actor.global_position+Vector3(0,.2,-.5))
			for frame in 4:await process_frame
			RenderingServer.force_draw(false)
			var folder:="res://docs/world/estate_family_2026-10-08"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
			root.get_texture().get_image().save_png(folder+"/"+label+".png")
func _all(state: String) -> bool:
	for travel in travels:
		if travel.driver_life.phase!=state:return false
	return true
func _run() -> void:
	capture_mode="--capture" in OS.get_cmdline_user_args()
	if capture_mode:
		root.size=Vector2i(1280,720);root.content_scale_size=root.size
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	var world:=load("res://world/suryagarh/suryagarh_world.tscn").instantiate() as Node3D
	root.add_child(world);current_scene=world
	for node in [world.get_node("Player")]+world.get_node("Player").find_children("*","",true,false):node.set_process(false);node.set_physics_process(false)
	for frame in 8:await physics_frame
	var manager:=world.get_node("WealthyHouseholds")
	for node in world.find_children("*","",true,false):
		if manager.is_ancestor_of(node) or node==manager or node is Interactable:continue
		if node.get_script()!=null:node.set_process(false);node.set_physics_process(false)
	clock=world.get_node("GameTimeSystem");clock.clock_paused=true;clock.current_hour=21
	if capture_mode:
		world.get_node("Player").hide()
		for node in world.find_children("*","CanvasItem",true,false):node.hide()
		camera=Camera3D.new();camera.fov=50;world.add_child(camera);camera.make_current()
	for routine in get_nodes_in_group("estate_person_routines"):routine.set_physics_process(false)
	for coach in get_nodes_in_group("household_coach"):
		var travel=coach.get_node("HouseholdTravel")
		travel.process_mode=Node.PROCESS_MODE_DISABLED;travel.set_physics_process(true);travels.append(travel)
	for frame in 3500:
		await _advance()
		if _all("quarters"):break
	for frame in 60:await _advance()
	if not _all("quarters"):errors.append("coachmen failed to reach their quarters")
	for travel in travels:
		var life=travel.driver_life
		if life.phase=="quarters":
			if life.daily.activity!="sleep":errors.append(str(travel.coach.name)+": driver did not sleep")
			var saved:Dictionary=life.export_state()
			life.phase="driving";life.restore_state(saved)
			if life.phase!="quarters":errors.append("driver lifecycle restore failed")
	clock.current_hour=8
	for frame in 3500:
		await _advance()
		if _all("driving"):break
	if not _all("driving"):errors.append("coachmen failed to return to their boxes")
	var rows:Array=[]
	for travel in travels:
		var life=travel.driver_life
		rows.append({"coach":str(travel.coach.name),"phase":life.phase,"visited":life.visited,"blocked_frames":life.daily.blocked_frames,"obstacle":life.daily.last_obstacle,"position":str(travel.driver.global_position),"path_point":life.daily.point})
		if life.daily.blocked_frames>250:errors.append(str(travel.coach.name)+": persistent driver route obstruction")
		for stage in ["stand_box","step_down","ground","walk_home","quarters","step_up","footboard","sit_box"]:
			if not life.visited.has(stage):errors.append(str(travel.coach.name)+": missing "+stage)
	var result:={"passed":errors.is_empty(),"errors":errors,"drivers":rows,"scope":"actual carriage box/side-step transitions, world quarters routes, sleep and lifecycle save; rendered motion/contact review separate"}
	FileAccess.open("res://docs/world/coachmen_overnight_validation.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  ")+"\n")
	print("COACHMEN_OVERNIGHT ",JSON.stringify(result));quit(0 if errors.is_empty() else 1)
