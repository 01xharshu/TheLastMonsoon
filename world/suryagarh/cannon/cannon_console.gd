extends CanvasLayer
var gun: Node
var view: Node
var status: Label
var practice: Button
var reload_button: Button
var fire_button: Button
var panel: PanelContainer
var readout: Label
var heading: Label
var hints: Label
var yaw_slider: HSlider
var pitch_slider: HSlider
func _ready() -> void:
	layer=44
	view=preload("res://world/suryagarh/cannon/cannon_view.gd").new();view.gun=gun;view.actor=gun.operator;add_child(view)
	var root_control:=Control.new();root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root_control.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(root_control)
	var guide:=preload("res://world/suryagarh/cannon/cannon_aim_guide.gd").new();guide.name="AimPointer";guide.gun=gun;guide.view=view;root_control.add_child(guide)
	heading=Label.new();heading.text="RAMPART CANNON · GUNNER VIEW";heading.position=Vector2(28,24);heading.add_theme_font_size_override("font_size",19);root_control.add_child(heading)
	var shade:=ColorRect.new();shade.color=Color(0,0,0,.42);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE;shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE);shade.offset_top=-132;root_control.add_child(shade)
	var bottom:=VBoxContainer.new();bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE);bottom.offset_left=28;bottom.offset_right=-28;bottom.offset_top=-122;bottom.offset_bottom=-20;bottom.mouse_filter=Control.MOUSE_FILTER_IGNORE;root_control.add_child(bottom)
	readout=Label.new();readout.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;readout.add_theme_font_size_override("font_size",20);bottom.add_child(readout)
	hints=Label.new();hints.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;hints.add_theme_font_size_override("font_size",16);bottom.add_child(hints)
	panel=PanelContainer.new();panel.position=Vector2(24,100);panel.visible=false;add_child(panel)
	var theme:=Theme.new();theme.default_font_size=18;panel.theme=theme
	var column:=VBoxContainer.new();panel.add_child(column)
	var title:=Label.new();title.text="GUN CONTROLS · Tab to close";column.add_child(title)
	status=Label.new();status.custom_minimum_size=Vector2(380,110);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;column.add_child(status)
	practice=button(column,"Practice next drill step",gun.practice_next)
	var yaw_label:=Label.new();yaw_label.text="Traverse";column.add_child(yaw_label)
	yaw_slider=HSlider.new();yaw_slider.min_value=-25;yaw_slider.max_value=25;yaw_slider.step=1;column.add_child(yaw_slider);yaw_slider.value_changed.connect(func(value):gun.set_aim(value,gun.elevation))
	var pitch_label:=Label.new();pitch_label.text="Elevation";column.add_child(pitch_label)
	pitch_slider=HSlider.new();pitch_slider.min_value=-8;pitch_slider.max_value=25;pitch_slider.step=1;column.add_child(pitch_slider);pitch_slider.value_changed.connect(func(value):gun.set_aim(gun.traverse,value))
	reload_button=button(column,"Sponge and reload",gun.start_reload)
	fire_button=button(column,"Fire",gun.fire)
	button(column,"Leave gun · Esc",gun.stop_operating)
func button(parent: Node,text: String,action: Callable) -> Button:
	var b:=Button.new();b.text=text;b.pressed.connect(action);parent.add_child(b);return b
func _process(_delta: float) -> void:
	if not is_instance_valid(gun) or not is_instance_valid(gun.operator):return
	panel.visible=view.controls_open
	status.text=gun.status_text()
	heading.text="RAMPART CANNON · "+("GUNNER VIEW" if view.first_person else "EXTERIOR VIEW")
	var state:String="LOADED" if gun.loaded else "EMPTY"
	if not gun.operator_ready():state="MOVING INTO POSITION"
	elif gun.pending_fire>0:state="IGNITING"
	elif gun.reload_phase!=&"idle":state=gun.reload_status()
	elif gun.cooldown>0:state="RECOVERING · %.1fs"%gun.cooldown
	elif not gun.trained:state="UNLOADED PRACTICE · %d/4"%gun.drill_step
	readout.text="%s    |    Traverse %+.0f°    Elevation %+.0f°    |    Rounds %d"%[state,gun.traverse,gun.elevation,gun.operator.inventory.get_item_count("cannon_round")]
	hints.text="Mouse: aim   ·   Hold right mouse: focus   ·   Left mouse: fire   ·   R: load   ·   V: view   ·   Tab: controls   ·   Esc: leave" if gun.trained else "E: practice next step   ·   V: view   ·   Tab: controls   ·   Esc: leave"
	if SaveManager.active_input_device=="controller":hints.text="Right stick: aim   ·   Aim trigger: focus   ·   Attack: fire   ·   Reload: load   ·   View: camera   ·   Pause: leave" if gun.trained else "Interact: practice next step   ·   View: camera   ·   Pause: leave"
	practice.visible=not gun.trained;practice.disabled=gun.drill_remaining>0 or not gun.operator_ready() or gun.reload_phase!=&"idle"
	reload_button.disabled=not gun.trained or gun.loaded or gun.reload_remaining>0 or gun.cooldown>0 or gun.pending_fire>0 or not gun.operator_ready() or gun.reload_phase!=&"idle"
	fire_button.disabled=not gun.trained or not gun.loaded or gun.cooldown>0 or gun.pending_fire>0 or not gun.operator_ready() or gun.reload_phase!=&"idle"
	yaw_slider.editable=gun.reload_phase==&"idle" and gun.pending_fire<=0;pitch_slider.editable=yaw_slider.editable
	yaw_slider.set_value_no_signal(gun.traverse);pitch_slider.set_value_no_signal(gun.elevation)
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled();gun.stop_operating()
func _exit_tree() -> void:
	if is_instance_valid(view):view.finish()
