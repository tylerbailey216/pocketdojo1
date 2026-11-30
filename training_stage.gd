extends Control

const BACKDROP = preload("res://art/arena/moon_dojo.png")
const Audio = preload("res://training_audio.gd")
var audio: Node
var frames: Array[Texture2D] = []
var drill
var elapsed := 0.0
var last_broken := false
var debris: Array[Dictionary] = []

func _ready() -> void:
	custom_minimum_size.y = 310
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	audio = Audio.new()
	add_child(audio)
	for index in 16:
		frames.append(load("res://art/training/strike_%04d.png" % index))

func _process(delta: float) -> void:
	if drill == null: return
	elapsed += delta
	if drill.boards_broken() and not last_broken:
		audio.play_cue("board_hit")
		for index in 18:
			debris.append({"p": Vector2(size.x*.64, size.y*.61), "v": Vector2((index%2*2-1)*(60+index*9),-80-index*7), "life": 1.4, "angle": index*.7})
	last_broken = drill.boards_broken()
	for piece in debris:
		piece.life -= delta
		piece.p += piece.v * delta
		piece.v.y += delta * 430
		piece.angle += delta * 4
	debris = debris.filter(func(p): return p.life > 0)
	queue_redraw()

func _draw() -> void:
	if drill == null or frames.is_empty(): return
	draw_texture_rect(BACKDROP,Rect2(Vector2.ZERO,size),false,Color(.55,.65,.8))
	var font := ThemeDB.fallback_font
	draw_string(font,Vector2(14,24),"BLUE GUARD / TECHNIQUE HOLOGRAM",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("8bddff"))
	var x: float = 65 if drill.distance == 2 or drill.lesson >= 3 else 45
	var index := 0
	if drill.action_time >= 0:
		index = mini(15, int(drill.action_time / drill.STRIKE_SECONDS * 16))
	elif drill.lesson == 3:
		index = 0
	var lift: float = sin(elapsed*3.0)*1.4 if drill.action_time < 0 else 0
	var rect := Rect2(Vector2(x,37+lift),Vector2(216,288))
	draw_texture_rect(frames[index],rect,false,Color(.65,.9,1,.94))
	# A projected base makes the motion-study model read as an intentional coach.
	draw_set_transform(Vector2(97+x,size.y*.93),0,Vector2(1,.15))
	draw_arc(Vector2.ZERO,52,0,TAU,48,Color("76d9ff"),2,true)
	draw_set_transform(Vector2.ZERO)
	var board_x: float = size.x * .52
	var board_y: float = size.y * .63
	for side in [-1,1]:
		draw_line(Vector2(board_x+43+side*30,board_y+25),Vector2(board_x+43+side*42,size.y*.92),Color("82502d"),10,true)
	draw_rect(Rect2(board_x-4,board_y+24,94,9),Color("6a3e26"))
	if not drill.boards_broken():
		for board in 3:
			var y: float = board_y + board*8
			draw_style_box(board_style(),Rect2(board_x,y,86,7))
	for piece in debris:
		draw_set_transform(piece.p,piece.angle)
		draw_rect(Rect2(-12,-3,24,6),Color(Color("e9b975"),minf(1,piece.life*2)))
	draw_set_transform(Vector2.ZERO)
	if drill.boards_broken():
		var age: float = drill.action_time-drill.IMPACT_SECONDS
		if age >= 0 and age < .25:
			for ray in 12:
				var outward := Vector2.from_angle(ray*TAU/12)
				var origin := Vector2(board_x+35,board_y)
				draw_line(origin+outward*12,origin+outward*(35+age*100),Color("ffe1a1"),3,true)
	if drill.lesson == 2:
		draw_arc(Vector2(124+x,160),44,-1.5,1.5,32,Color("75dfd2"),3,true)

func board_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("e9b975")
	style.border_color = Color("9b6436")
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	return style
