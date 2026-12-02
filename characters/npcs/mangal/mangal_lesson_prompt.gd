extends RefCounted
## Resolve current action bindings when queried; no hardcoded keyboard fallback.
static func binding(action: String, controller: bool) -> String:
	if not InputMap.has_action(action): return "[" + action.replace("_"," ") + "]"
	for event in InputMap.action_get_events(action):
		if controller and event is InputEventJoypadMotion:
			if event.axis == JOY_AXIS_TRIGGER_LEFT: return "L2 / LT"
			if event.axis == JOY_AXIS_TRIGGER_RIGHT: return "R2 / RT"
			return event.as_text()
		if controller and event is InputEventJoypadButton:
			var names := {JOY_BUTTON_A:"Cross / A",JOY_BUTTON_B:"Circle / B",JOY_BUTTON_X:"Square / X",JOY_BUTTON_Y:"Triangle / Y",JOY_BUTTON_LEFT_SHOULDER:"L1 / LB",JOY_BUTTON_RIGHT_SHOULDER:"R1 / RB",JOY_BUTTON_LEFT_STICK:"L3",JOY_BUTTON_RIGHT_STICK:"R3"}
			return names.get(event.button_index,event.as_text())
		if not controller and event is InputEventKey: return OS.get_keycode_string(event.physical_keycode if event.physical_keycode!=0 else event.keycode)
		if not controller and event is InputEventMouseButton:return event.as_text()
	return "[" + action.replace("_"," ") + "]"

static func text(lesson: String, controller: bool) -> String:
	match lesson:
		"aim_shoot": return "Hold %s to aim · %s to shoot the practice target" % [binding("aim",controller),binding("attack",controller)]
		"reload": return "%s to reload · finish loading before firing" % binding("reload",controller)
		"run_cover": return "Hold %s to run · %s near cover to take cover" % [binding("sprint",controller),binding("take_cover",controller)]
		"concealment": return "%s to go prone · break the patrol's sightline" % binding("toggle_prone",controller)
		"weapon_handling": return "Equip the practice weapon · %s to attack the target" % binding("attack",controller)
		"peasant_disguise": return "Put on the peasant disguise at the clothing station"
		"sadhu_disguise": return "Put on the Sadhu disguise at the clothing station"
	return ""
