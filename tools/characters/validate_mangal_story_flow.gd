extends SceneTree
func _initialize() -> void:
	var flow = load("res://characters/npcs/mangal/mangal_story_flow.gd").new()
	assert(not flow.record_story_event("hideout_arrived"))
	for event in flow.EVENTS:
		assert(flow.record_story_event(event))
		assert(not flow.record_story_event(event))
	assert(flow.phase == "demonstration")
	assert(not flow.record_practice_success(flow.current_lesson()))
	assert(flow.skip_demonstration())
	assert(flow.phase == "practice" and flow.lesson_index == 0)
	assert(not flow.skip_demonstration())
	assert(not flow.record_practice_success("reload"))
	var copy = load("res://characters/npcs/mangal/mangal_story_flow.gd").new()
	assert(copy.restore(JSON.parse_string(JSON.stringify(flow.checkpoint()))))
	assert(copy.phase == "practice")
	var invalid: Dictionary = copy.checkpoint()
	invalid.lesson_index = 8
	assert(not copy.restore(invalid))
	assert(copy.lesson_index == 0)
	for lesson in copy.LESSONS:
		if copy.phase == "demonstration": assert(copy.finish_demonstration())
		assert(copy.record_practice_success(lesson))
	assert(copy.phase == "complete")
	assert(not copy.record_practice_success("reload"))
	var prompts=load("res://characters/npcs/mangal/mangal_lesson_prompt.gd")
	InputMap.add_action("aim") if not InputMap.has_action("aim") else null
	var mouse=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("aim",mouse)
	var trigger=InputEventJoypadMotion.new();trigger.axis=JOY_AXIS_TRIGGER_LEFT;trigger.axis_value=1.0
	InputMap.action_add_event("aim",trigger)
	assert(prompts.binding("aim",false).contains("Mouse"))
	assert(prompts.binding("aim",true)=="L2 / LT")
	assert(prompts.text("reload",false).contains("reload"))
	print("MANGAL_STORY PASS: ordered triggers, skip preserves practice, wrong/duplicate events rejected, JSON checkpoint roundtrip, invalid restore unchanged, all seven lessons")
	quit(0)
