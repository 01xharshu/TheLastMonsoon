extends Control
## Fixed mounted-gun aim pointer; this is bore direction, not an impact guarantee.
var gun: Node3D
var view: Node
func _ready() -> void:mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(_delta: float) -> void:queue_redraw()
func _draw() -> void:
	if not view.first_person or view.controls_open:return
	var point:=get_viewport_rect().size*.5
	var tint:=Color(1,.94,.79,.9)
	draw_arc(point,5,0,TAU,24,Color(0,0,0,.8),3,true)
	draw_arc(point,5,0,TAU,24,tint,1,true)
	for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		draw_line(point+direction*9,point+direction*17,Color(0,0,0,.8),3,true)
		draw_line(point+direction*9,point+direction*17,tint,1,true)
