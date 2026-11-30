extends Control
const BACKDROP = preload("res://art/arena/moon_dojo.png")
const Art = preload("res://movement_art.gd")
var art = Art.new()
var study
var guides := true
var frame_rect := Rect2()

func _ready() -> void:
	custom_minimum_size.y = 450
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if study == null: return
	draw_texture_rect(BACKDROP,Rect2(Vector2.ZERO,size),false,Color(.63,.61,.62))
	var scale_value := minf((size.y-22)/512.0,(size.x-36)/384.0)
	frame_rect=Rect2(Vector2((size.x-384*scale_value)/2, size.y-18-480*scale_value),Vector2(384,512)*scale_value)
	var floor_y := frame_rect.position.y+480*scale_value
	draw_rect(Rect2(0,floor_y-8,size.x,size.y-floor_y+8),Color("393142"))
	for seam in range(0,int(size.x),32):
		draw_line(Vector2(seam,floor_y-8),Vector2(seam-12,size.y),Color("776878"),1,true)
	draw_line(Vector2(0,floor_y),Vector2(size.x,floor_y),Color("d5bb8d"),1,true)
	if guides:
		for point in [Vector2(105,480),Vector2(304.95,469.74)]:
			var anchor: Vector2=frame_rect.position+point*scale_value
			draw_line(anchor-Vector2(0,14),anchor+Vector2(0,12),Color("8ce6df"),1,true)
			draw_circle(anchor,4,Color("8ce6df"),false,1,true)
	art.draw_pose(self,study.pose(),frame_rect,study.blink())
	if guides:
		draw_string(ThemeDB.fallback_font,Vector2(12,24),"FIXED CAMERA / CONSTANT SCALE",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("e9dcbe"))
		draw_string(ThemeDB.fallback_font,Vector2(12,43),"Cyan marks: rear support / new lead plant",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("9ee7e2"))
