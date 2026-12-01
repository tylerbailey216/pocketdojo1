extends Control

const Bout = preload("res://bout.gd")
const Motion = preload("res://motion_study.gd")
const MovementArt = preload("res://movement_art.gd")
const FramePlayer = preload("res://frame_player.gd")
var blue_guard := false
## Roster name; a drawn "room_idle" frame set plays here when it exists.
var fighter_name := ""
var portrait
var motion_art

var accent: Color
var art: Texture2D
var rival_art: Texture2D
var bout: Bout
var elapsed := 0.0
var player_flash := 0.0
var rival_flash := 0.0
var last_player_hp := 100
var last_rival_hp := 100
var animated_gap := 3.0

func _ready() -> void:
	if blue_guard: motion_art = MovementArt.new()
	if not fighter_name.is_empty():
		portrait = FramePlayer.new(fighter_name)
		portrait.play("room_idle")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	custom_minimum_size.y = 250
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func _process(delta: float) -> void:
	elapsed += delta
	if portrait != null: portrait.tick(delta)
	if bout != null:
		if bout.player.hp < last_player_hp:
			player_flash = 0.24
		if bout.cpu.hp < last_rival_hp:
			rival_flash = 0.24
		last_player_hp = bout.player.hp
		last_rival_hp = bout.cpu.hp
		animated_gap = lerpf(animated_gap, float(bout.gap), 1.0 - exp(-15.0 * delta))
		player_flash = maxf(0, player_flash - delta)
		rival_flash = maxf(0, rival_flash - delta)
	queue_redraw()

func _draw() -> void:
	var center := size.x / 2.0
	var floor_y := size.y - 31.0
	draw_rect(Rect2(Vector2.ZERO, size), Color("#141522"))
	for band in range(20, 0, -1):
		var fraction := float(band) / 20.0
		draw_set_transform(Vector2(center, size.y * 0.45), 0, Vector2(1.0, 1.45))
		draw_circle(Vector2.ZERO, size.x * 0.54 * fraction, Color(accent, 0.025))
	draw_set_transform(Vector2.ZERO)
	for post in [-1, 1]:
		var x: float = center + post * size.x * 0.39
		draw_line(Vector2(x, 14), Vector2(x, floor_y - 21), Color(accent, 0.16))
		draw_line(Vector2(x, 34), Vector2(x, 104), Color(accent, 0.66), 3.0)
	draw_set_transform(Vector2(center, floor_y + 7.0), 0, Vector2(1.0, 0.16))
	var platform_radius := size.x * (0.34 if bout == null else 0.47)
	draw_circle(Vector2.ZERO, platform_radius, Color("#0c0d16"))
	draw_set_transform(Vector2(center, floor_y), 0, Vector2(1.0, 0.16))
	draw_circle(Vector2.ZERO, platform_radius, Color("#272838"))
	draw_arc(Vector2.ZERO, platform_radius, 0, TAU, 80, Color(accent, 0.75), 3, true)
	draw_set_transform(Vector2.ZERO)
	if bout == null:
		if portrait != null and portrait.frame() != null:
			# Drawn room idle frames share one canvas, so the scale stays constant.
			draw_fighter(portrait.frame(), Vector2(center, floor_y), size.x * 0.74, 0.0)
		elif blue_guard and motion_art != null:
			var fixed_scale := minf((floor_y-20)/480.0,size.x*.74/384.0)
			var rect := Rect2(Vector2(center-192*fixed_scale,floor_y-480*fixed_scale),Vector2(384,512)*fixed_scale)
			draw_texture_rect(motion_art.frames[0],rect,false)
		else:
			draw_fighter(art, Vector2(center, floor_y), size.x * 0.74, 0.0)
		return
	var offset := size.x * (0.12 + 0.042 * animated_gap)
	draw_combatant(art, bout.player, Vector2(center - offset, floor_y), 1.0, player_flash)
	draw_combatant(rival_art, bout.cpu, Vector2(center + offset, floor_y), -1.0, rival_flash)

func draw_combatant(texture: Texture2D, fighter: Bout.Fighter, feet: Vector2, direction: float, flash: float) -> void:
	var attacking: bool = fighter.windup > 0
	var guarding: bool = fighter.guard > 0
	feet.x += direction * (8.0 if attacking else -3.0 if guarding else 0.0)
	feet.x -= direction * flash * 48.0
	draw_fighter(texture, feet, size.x * 0.38, flash, direction < 0)
	if guarding:
		var shield := feet + Vector2(direction * 17.0, -size.y * 0.35)
		draw_arc(shield, 28.0, -1.1 if direction > 0 else PI - 1.1, 1.1 if direction > 0 else PI + 1.1, 24, Color(accent, 0.8), 3.0, true)
	if flash > 0.12:
		var hit_point := feet + Vector2(direction * 12.0, -size.y * 0.4)
		for ray in range(8):
			var outward := Vector2.from_angle(ray * TAU / 8.0)
			draw_line(hit_point + outward * 8.0, hit_point + outward * 20.0, Color("#ffe4a8"), 2.5, true)

func draw_fighter(texture: Texture2D, feet: Vector2, max_width: float, flash: float, flipped := false) -> void:
	if texture == null:
		return
	var art_scale := minf(maxf(1.0, feet.y - 20.0) / texture.get_height(), max_width / texture.get_width())
	var art_size := Vector2(texture.get_size()) * art_scale
	draw_set_transform(feet, 0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, art_size.x * 0.32, Color(0.025, 0.018, 0.04, 0.7))
	draw_set_transform(feet, 0, Vector2(-1.0 if flipped else 1.0, 1.0))
	var portrait_rect := Rect2(Vector2(-art_size.x / 2.0, -art_size.y), art_size)
	var tint := Color.WHITE.lerp(Color("#ff9287"), flash * 2.6)
	draw_texture_rect(texture, portrait_rect, false, tint)
	draw_set_transform(Vector2.ZERO)
