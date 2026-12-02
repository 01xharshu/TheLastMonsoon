extends AudioStreamPlayer3D
## Optional recordings are authored offline. Missing clips stay silent.
const FaceExpression = preload("res://story/dialogue_expression.gd")
const INTERRUPTS := ["opening_active", "story_cinematic", "document_busy", "map_open", "dead"]
var expression: RefCounted
var envelope: Dictionary = {}

func _ready() -> void:
	finished.connect(_release_expression)
	set_process(false)

func _process(_delta: float) -> void:
	var actor := get_parent()
	if _interrupted(actor):
		stop()
		_release_expression()
		return
	if expression != null:
		var age := get_playback_position()
		expression.apply(0.0, 0.0, 0.0, _speech_weight(age))

func _speech_weight(age: float) -> float:
	var weights: Array = envelope.get("weights", [])
	var step: float = envelope.get("step", 0.0)
	if weights.is_empty() or step <= 0.0:
		return FaceExpression.speech_weight(age, stream.get_length())
	var cursor := age / step
	var index := clampi(floori(cursor), 0, weights.size() - 1)
	return lerpf(float(weights[index]), float(weights[mini(index + 1, weights.size() - 1)]), fposmod(cursor, 1.0))

func _interrupted(actor: Node) -> bool:
	for flag in INTERRUPTS:
		if actor.get_meta(flag, false):
			return true
	return false

func _release_expression() -> void:
	if expression != null:
		expression.restore()
		expression = null
	var actor := get_parent()
	if is_instance_valid(actor):
		actor.remove_meta("arjun_callout_active")
	set_process(false)

func _exit_tree() -> void:
	_release_expression()

var next_line_at := 0
var next_by_event: Dictionary = {}
var recordings: Dictionary = {}
var envelopes: Dictionary = {}

func play_event(event: String, interval: int) -> void:
	var actor := get_parent()
	var now := Time.get_ticks_msec()
	if playing or now < next_line_at or now < int(next_by_event.get(event, 0)):
		return
	if _interrupted(actor):
		return
	var world := preload("res://systems/world_context.gd").find_world(actor)
	var dialogue := world.find_child("PlayerStreetConversation", true, false) if world != null else null
	if dialogue != null and int(dialogue.get("turn")) >= 0:
		return
	if not recordings.has(event):
		var path := "res://assets/audio/dialogue/arjun_callout_" + event + ".wav"
		if not ResourceLoader.exists(path, "AudioStream"):
			return
		recordings[event] = load(path) as AudioStream
	if not envelopes.has(event):
		var path := "res://assets/audio/dialogue/arjun_callout_" + event + "_envelope.json"
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		envelopes[event] = data if data is Dictionary else {}
	envelope = envelopes[event]
	stream = recordings[event]
	if stream == null:
		return
	var visual := actor.get_node_or_null("VisualRoot/CharacterVisual") as Node3D
	if visual != null:
		expression = FaceExpression.new()
		expression.configure(visual)
	actor.set_meta("arjun_callout_active", true)
	play()
	set_process(true)
	next_line_at = now + int(stream.get_length() * 1000.0) + 2500
	next_by_event[event] = now + interval
