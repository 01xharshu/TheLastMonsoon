extends Node
## Playable firearm rehearsal. Does not award disguise/main-story completion.
const Prompts=preload("res://characters/npcs/mangal/mangal_lesson_prompt.gd")
var world: Node3D
var phase:="waiting"
var lesson:=0
var clock:=0.0
var reload_started:=false
var initial_shots:=0
var hud: Label
var demo_camera: Camera3D
var player_camera: Camera3D
const LESSONS:=["aim_shoot","reload"]
func setup(scene: Node3D) -> void:
	world=scene
	world.target.hit.connect(_on_target_hit)
	var canvas:=CanvasLayer.new();world.add_child(canvas)
	var panel:=PanelContainer.new();canvas.add_child(panel);panel.position=Vector2(24,24);panel.custom_minimum_size=Vector2(610,80)
	hud=Label.new();hud.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;hud.add_theme_font_size_override("font_size",20);panel.add_child(hud)
	demo_camera=Camera3D.new();world.add_child(demo_camera);demo_camera.position=Vector3(-1,10,4);demo_camera.look_at(world.mentor.position+Vector3.UP*.95)
	player_camera=world.player.get_node("CameraPivot/SpringArm3D/Camera3D")
func _input(event: InputEvent) -> void:
	if world==null or not event.is_action_pressed("interact"):return
	if phase=="waiting" and world.player.position.distance_to(world.mentor.position)<8:
		begin_demo();get_viewport().set_input_as_handled()
	elif phase=="demonstration":
		begin_practice();get_viewport().set_input_as_handled()
func begin_demo() -> void:
	phase="demonstration";clock=0.0
	world.player.set_physics_process(false)
	demo_camera.make_current()
	world.mentor.weapon_demo.aim_direction=(world.target.global_position-world.mentor.global_position-Vector3.UP*1.4).normalized()
	world.mentor.set_weapon_demo("Aim" if lesson==0 else "Reload")
func begin_practice() -> void:
	phase="practice";reload_started=false
	world.mentor.set_weapon_demo("Ready")
	world.player.set_physics_process(true)
	player_camera.make_current();Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	var inventory=world.player.inventory
	if not inventory.has_item("enfield"):inventory.add_item("enfield",1)
	if inventory.get_item_count("paper_cartridges")<3:inventory.add_item("paper_cartridges",3-inventory.get_item_count("paper_cartridges"))
	var gear=world.player.get_node("VisualRoot/CharacterVisual").equipment
	gear.select_weapon(1);gear.stowed=false;gear._refresh()
	var rifle=world.player.get_node("RifleCombat")
	initial_shots=rifle.shots_fired
	if lesson==0:rifle.rounds=1;rifle.loaded=true
	else:rifle.rounds=0;rifle.loaded=false
func _process(delta: float) -> void:
	if world==null:return
	var controller:bool=SaveManager.active_input_device=="controller"
	if phase=="waiting":hud.text="Mangal · Weapons practice\n%s to begin"%Prompts.binding("interact",controller)
	elif phase=="demonstration":
		clock+=delta
		hud.text="Mangal demonstrates %s · %s to skip"%["aiming and firing" if lesson==0 else "loading",Prompts.binding("interact",controller)]
		if lesson==0 and clock>1.5 and world.mentor.weapon_demo.mode!="Fire":world.mentor.set_weapon_demo("Fire")
		if clock>(3.0 if lesson==0 else 12.0):begin_practice()
	elif phase=="practice":
		hud.text=Prompts.text(LESSONS[lesson],controller)
		var rifle=world.player.get_node("RifleCombat")
		if lesson==0 and rifle.rounds==0:
			hud.text="%s to reload, then aim and hit the target"%Prompts.binding("reload",controller)
			if world.player.inventory.get_item_count("paper_cartridges")==0 and rifle.reload_remaining<=0:world.player.inventory.add_item("paper_cartridges",3)
		if lesson==1:
			if rifle.reload_remaining>0:reload_started=true
			if reload_started and rifle.reload_remaining<=0 and rifle.rounds>0:complete_practice()
	elif phase=="complete":hud.text="Mangal · Good. Keep your search quiet.\nWeapons practice complete."
func _on_target_hit() -> void:
	if phase=="practice" and lesson==0:
		var rifle=world.player.get_node("RifleCombat")
		if rifle.aiming and rifle.shots_fired>initial_shots:complete_practice()
func complete_practice() -> void:
	lesson+=1
	if lesson<LESSONS.size():begin_demo()
	else:
		phase="complete";world.mentor.set_weapon_demo("None");world.mentor.set_story_state("Speak");world.player.set_physics_process(true);player_camera.make_current()
func _exit_tree() -> void:
	if is_instance_valid(world) and is_instance_valid(world.player):world.player.set_physics_process(true)
	if is_instance_valid(player_camera):player_camera.make_current()
