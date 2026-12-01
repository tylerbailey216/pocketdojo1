extends Control
## Fixed three-quarter room. Original illustrated poses are reused at fixed scale.
signal encounter
signal doorway(destination: String)
signal pickup
const PLATE = preload("res://art/quest/warehouse.png")
const Art = preload("res://movement_art.gd")
const Step = preload("res://fighter_step.gd")
const Scale = preload("res://fighter_scale.gd")
const FramePlayer = preload("res://frame_player.gd")
const SPRITES = preload("res://arena.gd").SPRITES
const ENEMY_AT := Vector2(650,510)
## Walking is the planted combat shuffle; one shuffle per WALK_TIME seconds.
const WALK_TIME := .30
## Running cycles existing drawings until drawn run frames ("run" in Blue
## Guard's frame set) arrive; those replace RUN_POSES automatically.
const RUN_SPEED := 250.0
const RUN_CYCLE := .40
const RUN_POSES := [4,5,6,9]
const RUN_BEATS := [0.0,.12,.5,.62]
const RUN_AIRBORNE := [false,true,false,true]
var run
var art=Art.new()
var frames=FramePlayer.new("Blue Guard")
var enemy_frames
var step=Step.new(160.0)
var feet:=Vector2(160,560)
var facing:=1.0
var direction:=Vector2.ZERO
var touch:=Vector2.ZERO
var run_toggle:=false
var running:=false
var run_clock:=0.0
var run_beat:=0
var phase:=-1.0
var start_y:=560.0
var notified:=false
var engage:=-1.0
var settled_pose:=0
var enemy_facing:=-1.0
var elapsed:=0.0
var dust: Array[Dictionary] = []
var obstacles: Array[Rect2] = [Rect2(330,480,80,45)]
var doors: Array = []

func _ready() -> void:
	custom_minimum_size.y=330
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	clip_contents=true
	var links: Array=run.LINKS[run.room]
	for i in links.size(): doors.append({"to":links[i],"at":Vector2(220+i*220,410)})
	if not run.enemy().is_empty():
		enemy_frames=FramePlayer.new(run.enemy())
		enemy_frames.play("idle")

func blocked(point: Vector2) -> bool:
	for obstacle in obstacles:
		if obstacle.has_point(point): return true
	return false

func bounded(point: Vector2) -> Vector2:
	return point.clamp(Vector2(85,400),Vector2(815,610))

## Slides along crates instead of sticking to them.
func move_to(next: Vector2) -> void:
	next=bounded(next)
	for candidate in [next,Vector2(next.x,feet.y),Vector2(feet.x,next.y)]:
		if not blocked(candidate):
			feet=candidate
			return

func wants_run() -> bool:
	return run_toggle or Input.is_physical_key_pressed(KEY_SHIFT)

func _physics_process(delta: float) -> void:
	elapsed+=delta
	var input:=touch
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A): input.x-=1
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D): input.x+=1
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W): input.y-=1
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S): input.y+=1
	if engage>=0: input=Vector2.ZERO
	if input.length()>.1 and wants_run() and phase<0:
		run_step(delta,input.normalized())
	else:
		if running: stop_run()
		walk_step(delta,input)
	frames.play("run" if running else "walk" if phase>=0 else "idle")
	frames.tick(delta)
	update_enemy(delta)
	for puff in dust:
		puff.life-=delta
		puff.p+=puff.v*delta
		puff.v*=.9
	dust=dust.filter(func(puff): return puff.life>0)
	check_triggers(delta)
	queue_redraw()

func walk_step(delta: float, input: Vector2) -> void:
	if phase<0 and input.length()>.1:
		var wanted:=input.normalized()
		# Pick a direction the shuffle can finish; turn in place if none.
		for option in [wanted,Vector2(wanted.x,0),Vector2(0,wanted.y)]:
			if option.length()>.1 and not blocked(bounded(feet+Vector2(option.x*14,option.y*14))):
				direction=option.normalized()
				break
			direction=Vector2.ZERO
		if absf(input.x)>.1: facing=signf(input.x)
		if direction==Vector2.ZERO: return
		step=Step.new(feet.x,facing)
		step.rear_pin=step.rear_world()
		step.lead_pin=step.lead_world()
		step.direction=1
		start_y=feet.y
		phase=0
	if phase>=0:
		phase=minf(1,phase+delta/WALK_TIME)
		step.sample(phase)
		move_to(Vector2(step.center() if absf(direction.x)>.1 else feet.x,start_y+direction.y*14*smoothstep(.3,.92,phase)))
		if phase>=1:
			settled_pose=step.pose
			phase=-1

func run_step(delta: float, wanted: Vector2) -> void:
	if not running:
		running=true
		run_clock=0
		run_beat=0
	direction=wanted
	if absf(wanted.x)>.1: facing=signf(wanted.x)
	run_clock+=delta
	var cycle:=fposmod(run_clock/RUN_CYCLE,1.0)
	var beat:=0
	for i in RUN_BEATS.size():
		if cycle>=RUN_BEATS[i]: beat=i
	if beat!=run_beat and not RUN_AIRBORNE[beat]: puff(feet,4)
	run_beat=beat
	var speed:=RUN_SPEED*(1.25 if RUN_AIRBORNE[beat] else .7)
	if run_clock<RUN_BEATS[1]*RUN_CYCLE: speed*=.4
	move_to(feet+wanted*speed*delta)
	settled_pose=RUN_POSES[beat]

func stop_run() -> void:
	running=false
	settled_pose=11
	puff(feet,6)

func puff(at: Vector2, count: int) -> void:
	for i in count:
		var side:=-1.0 if i%2==0 else 1.0
		dust.append({"p":at+Vector2(side*(8+i*3),-2),"v":Vector2(side*(25+i*9)-facing*20,-8-i*3),"life":.45+i*.03})

func update_enemy(delta: float) -> void:
	if enemy_frames==null: return
	if absf(feet.x-ENEMY_AT.x)>12: enemy_facing=signf(feet.x-ENEMY_AT.x)
	# A drawn "guard" set reads as the sentry tensing up as Blue Guard closes in.
	if not (feet.distance_to(ENEMY_AT)<180 and enemy_frames.play("guard")): enemy_frames.play("idle")
	enemy_frames.tick(delta)

func check_triggers(delta: float) -> void:
	if engage>=0:
		engage+=delta
		if engage>.5 and not notified:
			notified=true
			encounter.emit()
		return
	if notified: return
	if not run.enemy().is_empty() and feet.distance_to(ENEMY_AT)<85:
		engage=0
		if running: stop_run()
		phase=-1
	elif run.enemy().is_empty():
		if run.room=="loading" and not run.pickup and feet.distance_to(Vector2(650,540))<65: pickup.emit()
		for door in doors:
			if feet.distance_to(door.at)<38:
				notified=true
				doorway.emit(door.to)
				break

func _draw() -> void:
	if run==null: return
	var scale_factor:=minf(size.x/900.0,size.y/650.0)
	var inset:=(size-Vector2(900,650)*scale_factor)*.5
	draw_set_transform(inset,0,Vector2.ONE*scale_factor)
	draw_texture_rect(PLATE,Rect2(0,0,900,650),false)
	for door in doors: draw_door(door)
	if run.room=="loading":
		var tint:=Color("68817b") if run.pickup else Color("85ffd4")
		var pulse:=0.0 if run.pickup else .5+.5*sin(elapsed*4)
		floor_ellipse(Vector2(650,540),Vector2(34+pulse*6,11+pulse*2),Color(tint,.25))
		draw_circle(Vector2(650,530-pulse*3),20,tint)
		text("+" if not run.pickup else "USED",Vector2(641 if not run.pickup else 630,538-pulse*3),20 if not run.pickup else 13,Color("132f31"))
	# Depth sort: whoever stands lower on the floor is drawn in front.
	var layers: Array=[]
	for obstacle in obstacles: layers.append({"y":obstacle.end.y,"draw":draw_crate.bind(obstacle)})
	if not run.enemy().is_empty(): layers.append({"y":ENEMY_AT.y,"draw":draw_enemy})
	layers.append({"y":feet.y,"draw":draw_player.bind(inset,scale_factor)})
	layers.sort_custom(func(a,b): return a.y<b.y)
	for layer in layers:
		draw_set_transform(inset,0,Vector2.ONE*scale_factor)
		layer.draw.call()
	draw_set_transform(inset,0,Vector2.ONE*scale_factor)
	for puff_item in dust:
		floor_ellipse(puff_item.p,Vector2(9,5)*(1.6-puff_item.life),Color(.86,.76,.62,puff_item.life*.7))
	if engage>=0:
		var grow:=minf(1,engage/.18)
		text_centered("FIGHT!",Vector2(450,300),int(30+24*grow),Color(1,.88,.55,minf(1,engage*4)))
	draw_set_transform(Vector2.ZERO)
	if inset.y>65:
		var names: Array=["entry","junction","service","loading","boss"]
		for i in names.size():
			var x: float=16+i*(size.x-32)/5
			var tint:=Color("83d7ff") if run.room==names[i] else Color("71818f")
			draw_style_box(box(Color("192330"),tint),Rect2(x,18,(size.x-42)/5,34))
			text(names[i].capitalize(),Vector2(x+4,39),12,tint)
		text("Service: short route  /  Loading: fight + recovery",Vector2(20,size.y-28),14,Color("c4d9df"))

func draw_door(door: Dictionary) -> void:
	var open: bool=run.enemy().is_empty()
	var color:=Color("7be6d4") if open else Color("ff8068")
	var pulse:=.5+.5*sin(elapsed*3+door.at.x)
	floor_ellipse(door.at,Vector2(62,16),Color(color,.10+.12*pulse*float(open)))
	ring_ellipse(door.at,Vector2(62,16),Color(color,.55+.3*pulse*float(open)))
	var plaque:=Rect2(door.at-Vector2(58,92),Vector2(116,44))
	draw_style_box(box(Color(.04,.06,.08,.82),color),plaque)
	text_centered(door.to.capitalize(),plaque.position+Vector2(58,20),19,color)
	text_centered("OPEN" if open else "LOCKED",plaque.position+Vector2(58,38),13,color)

func draw_crate(footprint: Rect2) -> void:
	var height:=60.0
	var depth:=footprint.size.y
	var front:=Rect2(footprint.position.x,footprint.end.y-height,footprint.size.x,height)
	var top:=Rect2(front.position.x,front.position.y-depth,front.size.x,depth)
	floor_ellipse(Vector2(footprint.get_center().x+6,footprint.end.y+2),Vector2(footprint.size.x*.62,10),Color(0,0,0,.28))
	draw_rect(top,Color("b9814b"))
	for i in 3: draw_line(Vector2(top.position.x,top.position.y+(i+1)*depth/4),Vector2(top.end.x,top.position.y+(i+1)*depth/4),Color("8a5a32"),2)
	draw_rect(front,Color("8f5d33"))
	for i in 3: draw_line(Vector2(front.position.x,front.position.y+(i+1)*height/4),Vector2(front.end.x,front.position.y+(i+1)*height/4),Color("6b4224"),2)
	draw_line(front.position+Vector2(6,6),front.end-Vector2(6,6),Color("c99257"),5)
	draw_rect(front.grow(-3),Color("c99257"),false,5)
	draw_rect(Rect2(top.position,Vector2(top.size.x,top.size.y+height)),Color("2a1a10"),false,2.5)

func draw_enemy() -> void:
	var rival: String=run.enemy()
	var texture: Texture2D=SPRITES[rival]
	floor_ellipse(ENEMY_AT+Vector2(0,2),Vector2(46,11),Color(0,0,0,.3))
	draw_set_transform_matrix(get_canvas_transform_for_floor(ENEMY_AT,enemy_facing))
	if enemy_frames.frame()!=null: draw_texture_rect(enemy_frames.frame(),enemy_frames.rect(Vector2.ZERO),false)
	else: draw_texture_rect(texture,Scale.still_rect(rival,texture,Vector2.ZERO),false)
	draw_set_transform_matrix(get_canvas_transform_for_floor(Vector2.ZERO,1))
	var tag:=ENEMY_AT-Vector2(0,Scale.BODY_HEIGHT*1.32)
	draw_style_box(box(Color(.08,.04,.06,.85),Color("ff8068")),Rect2(tag-Vector2(48,16),Vector2(96,26)))
	text_centered(rival.to_upper(),tag+Vector2(0,3),15,Color("fff1cd"))

func draw_player(inset: Vector2, scale_factor: float) -> void:
	floor_ellipse(feet+Vector2(0,2),Vector2(40,10),Color(0,0,0,.24))
	draw_set_transform(inset+feet*scale_factor,0,Vector2(facing,1)*scale_factor)
	if frames.frame()!=null:
		draw_texture_rect(frames.frame(),frames.rect(Vector2.ZERO),false)
		return
	var pose: int=step.pose if phase>=0 else settled_pose
	# Same dimensions for every frame. Support X follows the registered drawing.
	var origin: float=(step.origin-feet.x)*facing if phase>=0 and absf(direction.x)>.1 else -(Step.REAR[pose]+Step.LEAD[pose])*.5*Step.SCALE
	draw_texture_rect(art.frames[pose],Rect2(origin,-480*Step.SCALE,384*Step.SCALE,512*Step.SCALE),false)

## Plate-space transform for a mirrored figure standing at `at`.
func get_canvas_transform_for_floor(at: Vector2, mirror: float) -> Transform2D:
	var scale_factor:=minf(size.x/900.0,size.y/650.0)
	var inset:=(size-Vector2(900,650)*scale_factor)*.5
	return Transform2D(0,Vector2(mirror,1)*scale_factor,0,inset+at*scale_factor)

func floor_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points:=PackedVector2Array()
	for i in 24: points.append(center+Vector2(cos(i*TAU/24)*radii.x,sin(i*TAU/24)*radii.y))
	draw_colored_polygon(points,color)

func ring_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points:=PackedVector2Array()
	for i in 33: points.append(center+Vector2(cos(i*TAU/32)*radii.x,sin(i*TAU/32)*radii.y))
	draw_polyline(points,color,2.5,true)

func box(fill: Color,edge: Color) -> StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=fill
	b.border_color=edge
	b.set_border_width_all(3)
	b.set_corner_radius_all(4)
	return b

func text(value: String,at: Vector2,font_size: int,color: Color) -> void:
	draw_string(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func text_centered(value: String,at: Vector2,font_size: int,color: Color) -> void:
	var width:=ThemeDB.fallback_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	draw_string_outline(ThemeDB.fallback_font,at-Vector2(width*.5,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,Color(0,0,0,color.a*.7))
	draw_string(ThemeDB.fallback_font,at-Vector2(width*.5,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
