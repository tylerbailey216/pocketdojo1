extends Control

var accent: Color
var art: Texture2D
var cutout := false
var elapsed := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	custom_minimum_size.y = maxf(custom_minimum_size.y, 250)
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func _process(delta: float) -> void:
	if not cutout:
		return
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	var center := size.x / 2.0
	var floor_y := size.y - 23.0
	draw_rect(Rect2(Vector2.ZERO, size), Color("#141522"))
	for band in range(24, 0, -1):
		var fraction := float(band) / 24.0
		draw_set_transform(Vector2(center, size.y * 0.43), 0, Vector2(1.0, 1.65))
		draw_circle(Vector2.ZERO, size.x * 0.43 * fraction, Color(accent, 0.023))
	draw_set_transform(Vector2.ZERO)
	for post in [-1, 1]:
		var x: float = center + post * size.x * 0.37
		draw_line(Vector2(x, 14), Vector2(x, floor_y - 21), Color(accent, 0.16))
		draw_line(Vector2(x, 34), Vector2(x, 104), Color(accent, 0.66), 3.0)
	draw_set_transform(Vector2(center, floor_y), 0, Vector2(1.0, 0.21))
	draw_circle(Vector2.ZERO, size.x * 0.32, Color("#222333"))
	draw_arc(Vector2.ZERO, size.x * 0.32, 0, TAU, 80, Color(accent, 0.75), 3, true)
	draw_set_transform(Vector2.ZERO)
	if art == null:
		return
	var art_scale := minf((floor_y - 16.0) / art.get_height(), (size.x * 0.72) / art.get_width())
	var sway := sin(elapsed * 2.4) * 0.004 if cutout else 0.0
	var art_size := Vector2(art.get_size()) * art_scale * Vector2(1.0, 1.0 + sway)
	var portrait_rect := Rect2(Vector2(center - art_size.x / 2.0, floor_y - art_size.y), art_size)
	if not cutout:
		draw_rect(portrait_rect.grow(3), Color(accent, 0.45), false, 1.0)
	draw_texture_rect(art, portrait_rect, false)
