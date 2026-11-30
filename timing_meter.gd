extends Control
var drill

func _ready() -> void:
	custom_minimum_size.y = 38
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if drill == null: return
	var r := Rect2(5,8,size.x-10,20)
	draw_rect(r,Color("222b40"))
	if drill.lesson < 4:
		draw_rect(Rect2(r.position,Vector2(r.size.x*drill.charge/100.0,20)),Color("67ccf4"))
	else:
		draw_rect(Rect2(r.position+Vector2(r.size.x*.32,0),Vector2(r.size.x*.36,20)),Color("dab05c"))
		var x: float = r.position.x + r.size.x*drill.cue()
		draw_line(Vector2(x,3),Vector2(x,33),Color.WHITE,4,true)
