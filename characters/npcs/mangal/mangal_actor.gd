extends Node3D
## Reusable story candidate. Clips are in-place; navigation owns world movement.
@export var walk_speed := 1.15
var requested_speed := 0.0
var locomotion_blend := 0.0
var story_state := "Locomotion"
var animation_player: AnimationPlayer
var animation_tree: AnimationTree
var playback: AnimationNodeStateMachinePlayback
var setup_error := ""
var weapon_demo: Node3D

func _ready() -> void:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(ProjectSettings.globalize_path("res://characters/npcs/mangal/mangal_idle_candidate.glb"), state)
	if error != OK:
		setup_error = "Mangal GLB load failed: %s" % error
		push_error(setup_error)
		return
	var figure := document.generate_scene(state)
	figure.name = "MangalFigure"
	add_child(figure)
	animation_player = figure.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null:
		setup_error = "Mangal AnimationPlayer missing"
		return
	for clip in ["idle", "walk", "listen", "speak"]:
		var name := "Mangal_%s_study" % clip
		if not animation_player.has_animation(name):
			setup_error = "Mangal clip missing: " + name
			push_error(setup_error)
			return
		animation_player.get_animation(name).loop_mode = Animation.LOOP_LINEAR
	animation_player.stop()
	animation_tree = AnimationTree.new()
	animation_tree.name = "MangalAnimationTree"
	add_child(animation_tree)
	animation_tree.anim_player = animation_tree.get_path_to(animation_player)
	animation_tree.root_node = animation_tree.get_path_to(animation_player.get_node(animation_player.root_node))
	var locomotion := AnimationNodeBlendTree.new()
	for clip in ["idle", "walk"]:
		var node := AnimationNodeAnimation.new()
		node.animation = "Mangal_%s_study" % clip
		locomotion.add_node(clip, node)
	locomotion.add_node("walk_rate", AnimationNodeTimeScale.new())
	locomotion.add_node("blend", AnimationNodeBlend2.new())
	locomotion.connect_node("walk_rate", 0, "walk")
	locomotion.connect_node("blend", 0, "idle")
	locomotion.connect_node("blend", 1, "walk_rate")
	locomotion.connect_node("output", 0, "blend")
	var graph := AnimationNodeStateMachine.new()
	graph.add_node("Locomotion", locomotion, Vector2(200, 100))
	for mode in ["Listen", "Speak"]:
		var node := AnimationNodeAnimation.new()
		node.animation = "Mangal_%s_study" % mode.to_lower()
		graph.add_node(mode, node, Vector2(450, 50 if mode == "Listen" else 180))
	for from_state in ["Locomotion", "Listen", "Speak"]:
		for to_state in ["Locomotion", "Listen", "Speak"]:
			if from_state == to_state: continue
			var transition := AnimationNodeStateMachineTransition.new()
			transition.xfade_time = 0.22
			graph.add_transition(from_state, to_state, transition)
	animation_tree.tree_root = graph
	animation_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animation_tree.active = true
	playback = animation_tree.get("parameters/playback")
	playback.start("Locomotion")
	weapon_demo=Node3D.new()
	weapon_demo.set_script(load("res://characters/npcs/mangal/mangal_weapon_demo.gd"))
	add_child(weapon_demo)
	weapon_demo.setup(figure.find_children("*","Skeleton3D",true,false)[0])
	step_motion(0.0)

func set_move_speed(speed: float) -> void:
	requested_speed = clampf(speed, 0.0, maxf(walk_speed, 0.01) * 1.5)

func set_story_state(mode: String) -> bool:
	if mode not in ["Locomotion", "Listen", "Speak"] or playback == null:
		return false
	story_state = mode
	playback.travel(mode)
	return true

func _process(delta: float) -> void:
	step_motion(delta)

func step_motion(delta: float) -> void:
	if animation_tree == null: return
	var dt := maxf(delta, 0.0)
	var speed := requested_speed if story_state == "Locomotion" else 0.0
	locomotion_blend = move_toward(locomotion_blend, clampf(speed / maxf(walk_speed, 0.01), 0.0, 1.0), dt / 0.2)
	animation_tree.set("parameters/Locomotion/blend/blend_amount", locomotion_blend)
	animation_tree.set("parameters/Locomotion/walk_rate/scale", clampf(speed / maxf(walk_speed, 0.01), 0.5, 1.5))
	animation_tree.advance(dt)
	if weapon_demo: weapon_demo.apply_pose(dt)

func set_weapon_demo(mode: String) -> bool:
	if weapon_demo == null: return false
	if not weapon_demo.set_mode(mode): return false
	if mode != "None":
		set_move_speed(0.0)
		set_story_state("Listen")
	else:
		set_story_state("Locomotion")
	return true
