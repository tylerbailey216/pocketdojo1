extends Control

const BACKDROP = preload("res://art/arena/moon_dojo.png")
const Audio = preload("res://training_audio.gd")
const Motion = preload("res://motion_study.gd")
const MovementArt = preload("res://movement_art.gd")
var motion_art = MovementArt.new()
var idle_clock = Motion.new()
var audio: Node
var frames: Array[Texture2D] = []
var drill
var elapsed := 0.0
var last_broken := false
var debris: Array[Dictionary] = []
var impact_age := 10.0
const HIT_HOLD := .065

func _ready() -> void:
	custom_minimum_size.y = 310
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	audio = Audio.new()
	add_child(audio)
	for index in 16:
		frames.append(load("res://art/training_2d/strike_%04d.png" % index))

func _process(delta: float) -> void:
	if drill == null: return
	elapsed += delta
	idle_clock.tick(delta)
	impact_age += delta
	if drill.boards_broken() and not last_broken:
		impact_age = 0.0
		audio.play_cue("board_hit")
		for index in 18:
			debris.append({"p": Vector2(size.x*.64, size.y*.61), "v": Vector2((index%2*2-1)*(60+index*9),-80-index*7), "life": 1.4, "angle": index*.7})
	last_broken = drill.boards_broken()
	# Hold the contact pose and splinters briefly; the lesson clock stays real-time.
	var motion_delta := delta if impact_age >= HIT_HOLD else 0.0
	for piece in debris:
		piece.life -= delta
		piece.p += piece.v * motion_delta
		piece.v.y += motion_delta * 430
		piece.angle += motion_delta * 4
	debris = debris.filter(func(p): return p.life > 0)
	queue_redraw()

func _draw() -> void:
	if drill == null or frames.is_empty(): return
	draw_texture_rect(BACKDROP,Rect2(Vector2.ZERO,size),false,Color(.78,.75,.72))
	var font := ThemeDB.fallback_font
	draw_string(font,Vector2(14,24),"BLUE GUARD / STRIKE PRACTICE",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("dceaff"))
	var shake := Vector2.ZERO
	if impact_age < .22:
		var strength := 3.0 * (1.0-impact_age/.22)
		shake = Vector2(sin(impact_age*180),cos(impact_age*145)) * strength
	draw_set_transform(shake)
	var x: float = 65 if drill.distance == 2 or drill.lesson >= 3 else 45
	var index := 0
	if drill.action_time >= 0:
		var pose_time: float = drill.action_time
		if drill.success and pose_time >= drill.IMPACT_SECONDS:
			pose_time = drill.IMPACT_SECONDS + maxf(0,pose_time-drill.IMPACT_SECONDS-HIT_HOLD) * (drill.STRIKE_SECONDS-drill.IMPACT_SECONDS)/(drill.STRIKE_SECONDS-drill.IMPACT_SECONDS-HIT_HOLD)
		index = mini(15, int(pose_time / drill.STRIKE_SECONDS * 16))
	elif drill.lesson == 3:
		index = 0
	var rect := Rect2(Vector2(x,37),Vector2(216,288))
	if drill.action_time >= .30 and drill.action_time < .48:
		# A short descending arc reads as speed without hiding the contact pose.
		var fade: float = sin((drill.action_time-.30)/.18*PI)
		for trail in 3:
			draw_arc(Vector2(x+115,155),58+trail*6,-1.3,.55,24,Color(.6,.88,1,fade*(.38-trail*.09)),3-trail*.7,true)
	if drill.action_time < 0:
		motion_art.draw_pose(self,Motion.idle_pose(elapsed),rect,idle_clock.blink())
	else:
		draw_texture_rect(frames[index],rect,false)
	# A floor ring keeps charge progress legible without tinting the character.
	draw_set_transform(Vector2(97+x,size.y*.93)+shake,0,Vector2(1,.15))
	draw_arc(Vector2.ZERO,52,0,TAU,48,Color("76d9ff"),2,true)
	if drill.charge > 0:
		draw_arc(Vector2.ZERO,59,-PI/2,-PI/2+TAU*drill.charge/100.0,48,Color(.6,.88,1,.55+sin(elapsed*7)*.15),3,true)
	draw_set_transform(shake)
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
		draw_set_transform(piece.p+shake,piece.angle)
		draw_rect(Rect2(-12,-3,24,6),Color(Color("e9b975"),minf(1,piece.life*2)))
	draw_set_transform(shake)
	if drill.boards_broken():
		var age: float = impact_age
		if age >= 0 and age < .25:
			for ray in 12:
				var outward := Vector2.from_angle(ray*TAU/12)
				var origin := Vector2(board_x+35,board_y)
				draw_line(origin+outward*12,origin+outward*(35+age*100),Color("ffe1a1"),3,true)
		if age < .10:
			draw_circle(Vector2(board_x+35,board_y),25*(1-age/.10),Color(1,.88,.62,.8*(1-age/.10)))
	if drill.lesson == 2:
		draw_arc(Vector2(124+x,160),44,-1.5,1.5,32,Color("75dfd2"),3,true)
	draw_set_transform(Vector2.ZERO)

func board_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("e9b975")
	style.border_color = Color("9b6436")
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	return style
