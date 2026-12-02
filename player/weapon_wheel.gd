extends Control
## Hold the physical backtick/tilde key; pointer or arrows select; release commits.
const Equipment = preload("res://player/arjun_equipment.gd")
const SERIF = preload("res://assets/ui/fonts/MFBOldstyle-Regular.otf")
const LABELS := ["TALWAR", "ENFIELD", "BOW", "PISTOL", "KNIFE", "DOUBLE GUN", "SPEAR", "SMOKE POUCH", "STOW WEAPONS", "INDIAN PISTOL"]
const DESCRIPTIONS := ["Curved sword", "Pattern 1853 rifle", "Bow and arrows", "Holstered sidearm", "Utility blade", "Two-barrel percussion sporting gun", "Chacha’s spear", "Throw escape smoke · B", "Hands free · weapons carried", "Single-shot percussion sidearm"]
const STOW_INDEX := 8
const IVORY := Color(0.93, 0.89, 0.78)
const BRASS := Color(0.67, 0.51, 0.29)
var actor: CharacterBody3D
var equipment: Node3D
var selected := 0
var previous_mouse_mode: Input.MouseMode
var previous_mouse_position := Vector2.ZERO
var previous_hud_visible := true

func _ready() -> void:
	name = "WeaponWheel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100
	hide()
	get_window().focus_exited.connect(_cancel)
	resized.connect(queue_redraw)

func open() -> void:
	if actor.get_meta("detention_action", "") != "": return
	if visible or actor.inventory_ui.is_open() or actor.get_meta("map_open", false) or (actor.has_meta("mounted_vehicle") and actor.get_meta("mounted_vehicle") != null) or actor.get_meta("climbing",false): return
	if not actor.is_physics_processing(): return
	selected = 6 if actor.has_node("ChachaKit") and actor.get_node("ChachaKit").active else (9 if int(equipment.selected) == 6 else int(equipment.selected))
	previous_mouse_mode = Input.mouse_mode
	previous_mouse_position = get_viewport().get_mouse_position()
	actor.cancel_held_interaction()
	actor.set_meta("weapon_wheel_open", true)
	previous_hud_visible = actor.get_node("UI/HUDRoot").visible
	actor.get_node("UI/HUDRoot").hide()
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.warp_mouse(size * 0.5)
	queue_redraw()

func close(commit: bool) -> void:
	if not visible: return
	if commit:
		if selected == STOW_INDEX:
			equipment.stowed = true
			if actor.has_node("ChachaKit"):actor.get_node("ChachaKit").active=false
			equipment._refresh()
		elif selected == 6 and owns_slot(selected):
			actor.get_node("ChachaKit").equip("spear")
		elif selected == 7 and owns_slot(selected):
			actor.get_node("ChachaKit").call_deferred("throw_smoke")
		elif owns_slot(selected):
			equipment.select_weapon(6 if selected == 9 else selected)
			# Swimming always wins over a wheel selection; selection is remembered.
			equipment.stowed = equipment.swimming or actor.is_swimming
			equipment._refresh()
	hide()
	actor.set_meta("weapon_wheel_open", false)
	actor.get_node("UI/HUDRoot").visible = previous_hud_visible
	Input.mouse_mode = previous_mouse_mode
	if previous_mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.warp_mouse(previous_mouse_position)

func owns_slot(slot: int) -> bool:
	if slot == STOW_INDEX:return true
	if slot == 9:return equipment.owns(6)
	if slot in [6,7]:return actor.has_node("ChachaKit") and actor.inventory.has_item("spear" if slot==6 else "smoke_bomb")
	return equipment.owns(slot)

func _cancel() -> void:
	close(false)

func select_from_pointer(point: Vector2) -> void:
	var offset := point - size * 0.5
	if offset.length() < 82.0: return
	# Five evenly spaced sectors start at the top.
	selected = int(floor(fposmod(offset.angle() + PI / 2.0 + PI / LABELS.size(), TAU) / (TAU / LABELS.size())))
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("weapon_wheel") and not event.is_echo():
		open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released("weapon_wheel"):
		close(true)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		if SaveManager.active_input_device == "controller": return
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if key == KEY_QUOTELEFT or event.keycode == KEY_ASCIITILDE:
			if event.pressed and not event.echo:
				open()
			elif not event.pressed:
				close(true)
			get_viewport().set_input_as_handled()
			return
		if not visible: return
		if event.pressed:
			match key:
				KEY_ESCAPE:
					close(false)
				KEY_RIGHT, KEY_DOWN:
					selected = posmod(selected + 1, LABELS.size())
				KEY_LEFT, KEY_UP:
					selected = posmod(selected - 1, LABELS.size())
			queue_redraw()
	if visible:
		if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			var direction := Input.get_vector("move_left","move_right","move_forward","move_backward")
			if direction.length() > 0.45:
				select_from_pointer(size * 0.5 + direction * 160.0)
		if event is InputEventMouseMotion: select_from_pointer(event.position)
		get_viewport().set_input_as_handled()

func _text(value: String, point: Vector2, font_size: int, color: Color = IVORY, serif: bool = false) -> void:
	var font: Font = SERIF
	var extent := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, point - Vector2(extent.x * 0.5, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _icon(slot: int, centre: Vector2, color: Color) -> void:
	if slot == 0:
		var blade := PackedVector2Array([centre+Vector2(-34,21),centre+Vector2(-17,6),centre+Vector2(0,-5),centre+Vector2(20,-14),centre+Vector2(43,-13)])
		draw_polyline(blade,color,5,true)
		draw_line(centre+Vector2(-24,17),centre+Vector2(-37,1),BRASS,4,true)
		draw_line(centre+Vector2(-35,22),centre+Vector2(-46,32),BRASS,7,true)
	elif slot == 1:
		draw_line(centre+Vector2(-46,16),centre+Vector2(48,-17),color,4,true)
		draw_polyline(PackedVector2Array([centre+Vector2(-48,21),centre+Vector2(-31,23),centre+Vector2(-20,7),centre+Vector2(20,-7)]),BRASS,8,true)
		draw_arc(centre+Vector2(-13,12),7,0,PI,16,color,2,true)
	elif slot == 2:
		draw_arc(centre+Vector2(8,0),30,-PI/2,PI/2,20,color,3,true)
		draw_line(centre+Vector2(8,-30),centre+Vector2(8,30),BRASS,2,true)
		draw_line(centre+Vector2(-22,0),centre+Vector2(37,0),color,2,true)
	elif slot in [3,9]:
		draw_line(centre+Vector2(-32,-7),centre+Vector2(28,-7),color,7,true)
		draw_arc(centre+Vector2(-9,8),13,0,PI,14,BRASS,3,true)
	elif slot == 4:
		draw_line(centre+Vector2(-25,16),centre+Vector2(28,-16),color,5,true)
		draw_line(centre+Vector2(-30,19),centre+Vector2(-20,13),BRASS,8,true)
	elif slot == 5:
		draw_line(centre+Vector2(-34,-11),centre+Vector2(34,-11),color,3,true)
		draw_line(centre+Vector2(-34,-5),centre+Vector2(34,-5),color,3,true)
		draw_line(centre+Vector2(-24,-3),centre+Vector2(-34,13),BRASS,6,true)
	elif slot == 6:
		draw_line(centre+Vector2(-25,25),centre+Vector2(20,-20),BRASS,4,true)
		draw_colored_polygon(PackedVector2Array([centre+Vector2(17,-12),centre+Vector2(30,-30),centre+Vector2(12,-17)]),color)
	elif slot == 7:
		draw_circle(centre,15,BRASS)
		draw_arc(centre+Vector2(10,-20),10,PI,TAU,12,color,3,true)
	else:
		draw_arc(centre,25,0,TAU,48,color,2,true)
		draw_line(centre+Vector2(-17,17),centre+Vector2(17,-17),BRASS,3,true)

func _draw() -> void:
	if not visible: return
	var centre := size * 0.5
	var outer := minf(242.0, size.y * 0.35)
	var inner := 97.0
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.015,0.019,0.015,0.66))
	draw_circle(centre+Vector2(0,5),outer+7,Color(.009,.013,.009,.55),true,-1,true)
	draw_circle(centre,outer+6,Color(.047,.051,.037),true,-1,true)
	draw_arc(centre,outer+5,0,TAU,128,Color(BRASS,.76),1,true)
	_text("ARJUN’S ARMAMENT",centre+Vector2(0,-outer-46),30,IVORY,true)
	for slot in LABELS.size():
		var angle := -PI/2 + slot*TAU/LABELS.size()
		var polygon := PackedVector2Array()
		for i in 41:
			var a := angle - PI/LABELS.size()+.018 + (TAU/LABELS.size()-.036)*i/40
			polygon.append(centre+Vector2.from_angle(a)*outer)
		for i in range(40,-1,-1):
			var a := angle - PI/LABELS.size()+.018 + (TAU/LABELS.size()-.036)*i/40
			polygon.append(centre+Vector2.from_angle(a)*inner)
		draw_colored_polygon(polygon,Color(0.23,0.19,0.115,0.98) if slot==selected else Color(0.047,0.059,0.047,0.97))
		polygon.append(polygon[0])
		draw_polyline(polygon,IVORY if slot==selected else Color(BRASS,.65),2 if slot==selected else 1,true)
		var half_angle := PI/LABELS.size()-.035
		var highlight := Color(.91,.74,.45,.92) if slot==selected else Color(.67,.51,.29,.24)
		draw_arc(centre,outer-5,angle-half_angle,angle+half_angle,24,highlight,2,true)
		if owns_slot(slot):
			var point := centre + Vector2.from_angle(angle)*(inner+outer)*.5
			_icon(slot,point-Vector2(0,9),IVORY if slot==selected else Color(0.64,0.65,0.57))
			_text(LABELS[slot],point+Vector2(0,40),18,IVORY,true)
	draw_circle(centre,inner-3,Color(.008,.012,.009),true,-1,true)
	draw_circle(centre,inner-8,Color(.039,.049,.037),true,-1,true)
	draw_arc(centre,inner-8,0,TAU,80,Color(BRASS,.62),1,true)
	if owns_slot(selected):
		_text(LABELS[selected],centre+Vector2(0,-6),19,IVORY,true)
		_text("RELEASE TO SELECT",centre+Vector2(0,17),10,BRASS)
		_text(DESCRIPTIONS[selected],centre+Vector2(0,outer+32),17)
	else:
		_text("Empty slot",centre+Vector2(0,4),19,IVORY,true)
	_text("Hold ~   ·   Move pointer or use arrow keys   ·   Esc cancels",centre+Vector2(0,outer+62),14)
	if actor.is_swimming:
		_text("Swimming — weapons stay stowed",centre+Vector2(0,outer+86),14,BRASS)
