extends RefCounted
## Story progression accepts resolved gameplay events, never raw button presses.
signal changed
const EVENTS := ["british_inquiry_failed", "brother_trace_found", "escape_fight_resolved", "wanted_identity_confirmed", "mangal_encounter_entered", "hideout_arrived"]
const LESSONS := ["peasant_disguise", "sadhu_disguise", "concealment", "run_cover", "weapon_handling", "aim_shoot", "reload"]
var event_index := 0
var lesson_index := 0
var phase := "story"
var completed_lessons: Array[String] = []

func record_story_event(event: String) -> bool:
	if phase != "story" or event_index >= EVENTS.size() or event != EVENTS[event_index]: return false
	event_index += 1
	if event_index == EVENTS.size(): phase = "demonstration"
	changed.emit()
	return true

func current_lesson() -> String:
	return LESSONS[lesson_index] if lesson_index < LESSONS.size() else ""

func finish_demonstration() -> bool:
	if phase != "demonstration": return false
	phase = "practice"
	changed.emit()
	return true

func skip_demonstration() -> bool:
	return finish_demonstration()

func record_practice_success(lesson: String) -> bool:
	if phase != "practice" or lesson != current_lesson(): return false
	completed_lessons.append(lesson)
	lesson_index += 1
	phase = "complete" if lesson_index == LESSONS.size() else "demonstration"
	changed.emit()
	return true

func checkpoint() -> Dictionary:
	return {"version":1, "event_index":event_index, "lesson_index":lesson_index, "phase":phase, "completed_lessons":completed_lessons.duplicate()}

func restore(data: Dictionary) -> bool:
	# Validate the entire checkpoint before mutating live progress.
	if data.get("version") != 1: return false
	var next_event = data.get("event_index")
	var next_lesson = data.get("lesson_index")
	var next_phase = data.get("phase")
	var completed = data.get("completed_lessons")
	if not (next_event is int or next_event is float) or not (next_lesson is int or next_lesson is float): return false
	if next_event != int(next_event) or next_lesson != int(next_lesson): return false
	if next_event < 0 or next_event > EVENTS.size() or next_lesson < 0 or next_lesson > LESSONS.size(): return false
	if not completed is Array or completed.size() != int(next_lesson): return false
	for i in completed.size():
		if completed[i] != LESSONS[i]: return false
	if next_event < EVENTS.size():
		if next_phase != "story" or next_lesson != 0: return false
	elif next_lesson == LESSONS.size():
		if next_phase != "complete": return false
	elif next_phase not in ["demonstration","practice"]: return false
	event_index = int(next_event)
	lesson_index = int(next_lesson)
	# Re-enter demonstrations from their start, practices from a safe reset.
	phase = next_phase
	completed_lessons.assign(completed)
	changed.emit()
	return true
