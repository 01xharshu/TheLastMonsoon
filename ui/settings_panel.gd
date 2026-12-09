extends VBoxContainer
## Shared category submenus for title and pause settings.

signal back_requested
const Style = preload("res://ui/menu_style.gd")
const Graphics = preload("res://systems/graphics_options.gd")
var device_callbacks: Array[Callable] = []
var waiting_action := ""
var waiting_button: Button
var input_selector: OptionButton
var night_preview: SubViewportContainer
var slider_dirty := false

var category := ""
const CATEGORIES := ["Audio", "Camera", "Controller", "Display", "Graphics", "Developer", "Keyboard controls"]
const CATEGORY_HINTS := ["Volume and ambience", "Sensitivity and framing", "Input, vibration and gyro", "Window and night visibility", "Resolution and shadows", "Performance diagnostics", "Movement and actions"]

func _ready() -> void:
	name="SettingsPanel"
	theme = Style.make_theme()
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	show_category("")

func show_category(title: String) -> void:
	_save_slider_changes()
	_disconnect_device_callbacks()
	waiting_action="";waiting_button=null;input_selector=null;night_preview=null
	for child in get_children():remove_child(child);child.queue_free()
	category=title
	var heading := Style.label("Settings" if title=="" else title, 34)
	heading.add_theme_font_override("font", Style.MENU_BOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(heading)
	if title=="":
		for index in CATEGORIES.size():
			var item: String = CATEGORIES[index]
			var button := _menu_button(item, show_category.bind(item))
			var hint := Style.label(CATEGORY_HINTS[index], 15)
			hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			hint.offset_right = -22
			hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			hint.add_theme_color_override("font_color", Color(0.75, 0.71, 0.61))
			hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(hint)
			add_child(button)
	elif title=="Audio":
		add_slider("Master volume","master",0,1,.01)
		add_slider("Music volume","music",0,1,.01)
		add_slider("Ambient volume","ambient",0,1,.01)
	elif title=="Camera":
		add_slider("Mouse sensitivity","mouse",.3,2,.05)
		add_slider("Camera distance","camera_distance",1.25,4,.05," m")
		add_slider("Aim camera distance","aim_camera_distance",.5,2,.05," m")
		add_slider("Camera angle","camera_angle",-10,10,1,"°")
		add_slider("Aim camera angle","aim_camera_angle",-10,10,1,"°")
	elif title=="Controller":
		add_input_device_selector()
		add_slider("Controller vibration","vibration",0,1,.05)
		add_toggle("Controller light","controller_light")
		add_toggle("Gyro aim (optional)","gyro_aim")
		add_gyro_calibration();add_controller_test()
	elif title=="Display":
		add_toggle("Fullscreen","fullscreen");add_toggle("VSync","vsync")
		night_preview = preload("res://ui/night_preview.gd").new()
		add_child(night_preview)
		add_slider("Night brightness","night_brightness",0,1,.01)
	elif title=="Graphics":
		var quality:=OptionButton.new()
		for item in ["Low · up to 540p / 40 m shadows","Medium · up to 720p / 80 m shadows","High · up to 1080p / 130 m shadows"]:quality.add_item(item)
		quality.selected=clampi(int(SaveManager.options.graphics_quality),0,2)
		quality.accessibility_name = "Graphics quality"
		quality.item_selected.connect(func(index: int):SaveManager.set_option("graphics_quality",index))
		add_child(quality)
		for page: String in Graphics.PAGES:
			add_child(_menu_button(page,show_category.bind(page)))
		var reset := _menu_button("Clear graphics overrides",func():
			SaveManager.set_option("graphics_overrides",{})
			show_category("Graphics")
		)
		reset.disabled = SaveManager.options.graphics_overrides.is_empty()
		add_child(reset)
	elif Graphics.PAGES.has(title):
		for spec: Array in Graphics.PAGES[title]:
			_add_graphics_option(spec)
	elif title=="Developer":
		add_toggle("Advanced performance display", "developer_performance")
		var note := Style.label("Shows frame rate, frame time and engine workload while playing.", 15)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(note)
	elif title=="Keyboard controls":
		add_child(_menu_button("Movement",show_category.bind("Movement")))
		add_child(_menu_button("Actions",show_category.bind("Actions")))
	elif title in ["Movement","Actions"]:
		var actions: Array=["move_forward","move_backward","move_left","move_right","jump","toggle_view"] if title=="Movement" else ["interact","toggle_inventory","kick","reload","stow_weapon","identity_scroll"]
		for action in actions:
			if not InputMap.has_action(action):continue
			var button:=_menu_button(binding_label(action),begin_binding.bind(action))
			button.set_meta("action",action);add_child(button)
	var back := _menu_button("Back",_back)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(back)
	var scroll:=get_parent() as ScrollContainer
	if scroll!=null:scroll.scroll_vertical=0
	focus_first_control.call_deferred()

func _back() -> void:
	if not handle_back():back_requested.emit()

func handle_back() -> bool:
	if waiting_action!="":
		if is_instance_valid(waiting_button):waiting_button.text=binding_label(waiting_action)
		waiting_action="";return true
	if category=="":return false
	if Graphics.PAGES.has(category):
		show_category("Graphics")
	else:
		show_category("Keyboard controls" if category in ["Movement","Actions"] else "")
	return true

func _add_graphics_option(spec: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := Style.label(spec[1], 17)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.tooltip_text = spec[3]
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(label)
	var selector := OptionButton.new()
	selector.accessibility_name = spec[1]
	selector.tooltip_text = spec[3]
	selector.set_meta("setting", spec[0])
	selector.custom_minimum_size.x = 136
	selector.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := selector.get_theme_stylebox(state).duplicate() as StyleBox
		box.content_margin_top = 5
		box.content_margin_bottom = 5
		selector.add_theme_stylebox_override(state, box)
	var choices: Array = spec[2]
	var forward_only: bool = spec[0] in ["gi", "ao", "full_ao", "reflection", "volume_near", "volume_far", "volume_light", "water_refraction"]
	var available: bool = not choices.is_empty() and (not forward_only or RenderingServer.get_current_rendering_method() == "forward_plus" or DisplayServer.get_name() == "headless")
	selector.add_item("Preset" if available else "Unavailable")
	selector.disabled = not available
	if available:
		for option in choices: selector.add_item(option)
		selector.select(Graphics.level(SaveManager.options.graphics_overrides,spec[0],-1)+1)
		selector.item_selected.connect(func(index: int): SaveManager.set_graphics_override(spec[0],index-1))
	row.add_child(selector)
	add_child(row)

func _menu_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(104, 42)
	button.add_theme_font_size_override("font_size", 19)
	button.pressed.connect(func():
		Style.play_ui_sound(button, Style.UI_BACK if text == "Back" else Style.UI_CLICK)
		action.call()
	)
	return button

# ── Section header ───────────────────────────────────────────
func _section(title: String) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 6
	add_child(spacer)
	var lbl := Style.subtitle(title.to_upper(), 15)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.add_theme_color_override("font_color", Style.GOLD)
	add_child(lbl)
	add_child(Style.divider(460.0))

# ── Input device selector ────────────────────────────────────
func add_input_device_selector() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var caption := Style.label("Input device", 19)
	caption.custom_minimum_size.x = 200
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(caption)
	var selector := OptionButton.new()
	input_selector = selector
	selector.accessibility_name = "Input device"
	selector.add_item("Auto", 0)
	selector.add_item("Keyboard + Mouse", 1)
	selector.add_item("PS5 DualSense", 2)
	selector.selected = ["auto", "keyboard_mouse", "controller"].find(str(SaveManager.options.input_device))
	selector.item_selected.connect(func(index: int): SaveManager.set_option("input_device", ["auto", "keyboard_mouse", "controller"][index]))
	row.add_child(selector)
	add_child(row)
	var status := Style.label("Active: " + ("PS5 DualSense" if SaveManager.active_input_device == "controller" else "Keyboard + Mouse"), 15)
	status.add_theme_color_override("font_color", Color(Style.IVORY.r, Style.IVORY.g, Style.IVORY.b, 0.55))
	_connect_input_changed(func(device: String):
		if is_instance_valid(status): status.text = "Active: " + ("PS5 DualSense" if device == "controller" else "Keyboard + Mouse")
	)
	add_child(status)

func focus_first_control() -> void:
	for child in find_children("*","Control",true,false):
		if child is BaseButton and child.disabled: continue
		if child.focus_mode==Control.FOCUS_ALL and child.is_visible_in_tree():
			child.grab_focus();return

# ── Gyro calibration ─────────────────────────────────────────
func add_gyro_calibration() -> void:
	var button := Button.new()
	button.text = "Calibrate gyro · set controller flat"
	button.pressed.connect(func(): _calibrate_gyro(button))
	button.disabled = not ControllerFeedback.can_calibrate_gyro()
	_connect_input_changed(func(_device: String):
		if is_instance_valid(button): button.disabled = not ControllerFeedback.can_calibrate_gyro()
	)
	add_child(button)

func _calibrate_gyro(button: Button) -> void:
	button.disabled = true
	button.text = "CALIBRATING · KEEP CONTROLLER FLAT"
	var success: bool = await ControllerFeedback.calibrate_gyro()
	if not is_instance_valid(button): return
	button.text = "GYRO CALIBRATED" if success else "CALIBRATION UNAVAILABLE · RETRY"
	button.disabled = not ControllerFeedback.can_calibrate_gyro()

# ── Controller test ──────────────────────────────────────────
func add_controller_test() -> void:
	var button := _menu_button("Test controller vibration", func(): ControllerFeedback.pulse("shot"))
	button.disabled = ControllerFeedback.usable_device() < 0
	button.tooltip_text=ControllerFeedback.capability_summary()
	add_child(button)
	_connect_input_changed(func(_device: String):
		if is_instance_valid(button):
			button.tooltip_text=ControllerFeedback.capability_summary()
			button.disabled = ControllerFeedback.usable_device() < 0
	)

# ── Slider widget ────────────────────────────────────────────
func add_slider(title: String, key: String, minimum: float, maximum: float, step: float, unit: String = "%") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var caption := Style.label(title, 18)
	caption.custom_minimum_size.x = 200
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(caption)

	var slider := HSlider.new()
	slider.accessibility_name = title
	slider.name=key+"_slider"
	slider.set_meta("setting",key)
	slider.custom_minimum_size.x = 180
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = float(SaveManager.options[key])
	row.add_child(slider)

	var amount := Style.label("%.2f%s" % [slider.value, unit] if unit == " m" else "%.0f°" % slider.value if unit == "°" else "%.0f%%" % (slider.value * 100.0), 16)
	amount.custom_minimum_size.x = 58
	amount.add_theme_color_override("font_color", Style.GOLD)
	row.add_child(amount)

	slider.drag_started.connect(func(): slider.set_meta("dragging", true))
	slider.drag_ended.connect(func(_changed: bool):
		slider.set_meta("dragging", false)
		_save_slider_changes()
	)
	slider.value_changed.connect(func(value: float):
		var dragging: bool = slider.get_meta("dragging", false)
		SaveManager.set_option(key, value, not dragging)
		slider_dirty = dragging
		if key == "night_brightness" and is_instance_valid(night_preview):
			night_preview._update_brightness()
		amount.text = "%.2f%s" % [value, unit] if unit == " m" else "%.0f°" % value if unit == "°" else "%.0f%%" % (value * 100.0)
	)
	add_child(row)

# ── Toggle widget ────────────────────────────────────────────
func add_toggle(title: String, key: String) -> void:
	var toggle := CheckButton.new()
	toggle.text = title
	toggle.set_meta("setting",key)
	toggle.custom_minimum_size.y = 34
	toggle.button_pressed = bool(SaveManager.options[key])
	toggle.toggled.connect(func(value: bool): SaveManager.set_option(key, value))
	add_child(toggle)

func binding_label(action: String) -> String:
	var key := "—"
	for event in SaveManager._original_input_events.get(action,[]):
		if event is InputEventKey: key = OS.get_keycode_string(event.physical_keycode)
	return action.replace("_"," ").capitalize() + " · " + key

func begin_binding(action: String) -> void:
	waiting_action = action
	for child in get_children():
		if child.get_meta("action","") == action:
			waiting_button = child
			waiting_button.text = "Press a key · Esc cancels"

func _input(event: InputEvent) -> void:
	if waiting_action == "" or not is_visible_in_tree(): return
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.physical_keycode == KEY_ESCAPE:
		waiting_button.text = binding_label(waiting_action)
		waiting_action = ""
	elif SaveManager.bind_key(waiting_action,event.physical_keycode):
		waiting_button.text = binding_label(waiting_action)
		waiting_action = ""
	else:
		waiting_button.text = "Key already used · choose another"
	get_viewport().set_input_as_handled()

func _connect_input_changed(callback: Callable) -> void:
	device_callbacks.append(callback)
	SaveManager.input_device_changed.connect(callback)

func _disconnect_device_callbacks() -> void:
	for callback in device_callbacks:
		if SaveManager.input_device_changed.is_connected(callback):
			SaveManager.input_device_changed.disconnect(callback)

	device_callbacks.clear()

func _exit_tree() -> void:
	_save_slider_changes()
	_disconnect_device_callbacks()

func _save_slider_changes() -> void:
	if not slider_dirty: return
	slider_dirty = false
	if is_instance_valid(SaveManager): SaveManager.save_options()
