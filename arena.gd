extends Control
## Presentation follows the combat simulation; it never changes timing or damage.
## Fighters are shown only as drawn frames: Blue Guard's registered movement
## drawings, any frame sets in art/frames/, otherwise the single still drawing.

const BACKDROP = preload("res://art/arena/moon_dojo.png")
const SPRITES = {
	"Office": preload("res://art/fighters/office.png"),
	"Panther": preload("res://art/fighters/panther.png"),
	"Blue Guard": preload("res://art/fighters/blue.png"),
	"Pink": preload("res://art/fighters/pink.png"),
}
const JADE = Color("63e6cd")
const ROSE = Color("ff719c")
const Step = preload("res://fighter_step.gd")
const MovementArt = preload("res://movement_art.gd")
const Scale = preload("res://fighter_scale.gd")
const FramePlayer = preload("res://frame_player.gd")
## Fighters without drawn step frames keep the prior short lane travel.
const LEGACY_STRIDE = 13.0
var movement_art = MovementArt.new()
var steps: Array = []
var players: Array = []
var previous_steps := [0,0]
var legacy_from := [0.0,0.0]
var legacy_to := [0.0,0.0]
var camera_x := 0.0
var bout
var backdrop: Texture2D = BACKDROP
var elapsed := 0.0
var positions := [130.0, 310.0]
var attack_pulse := [0.0, 0.0]
var hit_pulse := [0.0, 0.0]
var block_pulse := [0.0, 0.0]
var previous_windup := [0, 0]
var previous_hp := [100, 100]
var previous_counter := [0, 0]
var particles: Array[Dictionary] = []
var shake := 0.0

func _ready() -> void:
	custom_minimum_size.y = 345
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	initialize_positions()

func initialize_positions() -> void:
	if not steps.is_empty() or bout == null or size.x < 100: return
	positions=[size.x*.5-68,size.x*.5+68]
	for i in 2:
		var fighter = bout.player if i == 0 else bout.cpu
		steps.append(Step.new(positions[i],1.0 if i==0 else -1.0))
		players.append(FramePlayer.new(fighter.roster_name))
		players[i].play("idle")
		previous_hp[i]=fighter.hp
		legacy_from[i]=positions[i]
		legacy_to[i]=positions[i]

func _process(delta: float) -> void:
	if bout == null:
		return
	elapsed += delta
	initialize_positions()
	if steps.is_empty(): return
	for i in 2:
		var fighter = bout.player if i == 0 else bout.cpu
		var new_step: bool = fighter.step_id != previous_steps[i]
		if fighter.roster_name == "Blue Guard":
			steps[i].sync(fighter,bout.STEP_TICKS)
			positions[i]=steps[i].center()
		else:
			if new_step:
				legacy_from[i]=legacy_to[i]
				legacy_to[i]=legacy_from[i]+fighter.step_direction*(1 if i==0 else -1)*LEGACY_STRIDE
			var progress: float = 1.0-float(fighter.step_left)/bout.STEP_TICKS
			positions[i]=lerpf(legacy_from[i],legacy_to[i],smoothstep(0,1,progress))
		previous_steps[i]=fighter.step_id
		attack_pulse[i] = maxf(0, attack_pulse[i] - delta * 4.5)
		hit_pulse[i] = maxf(0, hit_pulse[i] - delta * 3.8)
		block_pulse[i] = maxf(0, block_pulse[i] - delta * 3.8)
		var restart: bool = new_step or (previous_windup[i] == 0 and fighter.windup > 0)
		if previous_windup[i] > 0 and fighter.windup == 0:
			attack_pulse[i] = 1.0
		if fighter.hp < previous_hp[i]:
			hit_pulse[i] = 1.0
			shake = 1.0
			restart = true
			burst(Vector2(positions[i], size.y * .56), ROSE if i == 0 else JADE)
		if fighter.counter_window > previous_counter[i]:
			block_pulse[i] = 1.0
			burst(Vector2(positions[i], size.y * .56), Color("ffe0a1"))
		previous_windup[i] = fighter.windup
		previous_hp[i] = fighter.hp
		previous_counter[i] = fighter.counter_window
		var player = players[i]
		var wanted := action_for(i, fighter)
		if not player.play(wanted, restart and wanted != "idle"): player.play("idle")
		if wanted=="quick" and fighter.roster_name=="Office" and player.has("quick"):
			var contact_ticks: int=bout.move_value(fighter,fighter.move,"windup")
			var age: float=7.0*(1.0-float(fighter.windup)/contact_ticks) if fighter.windup>0 else 7.0+bout.move_value(fighter,fighter.move,"recovery")-fighter.busy
			player.sample_ticks("quick",age)
		else:
			player.tick(delta)
	# Follow only if world travel reaches the stage edge. Floor seams share this
	# offset so a camera move cannot masquerade as sliding planted feet.
	var camera_target := clampf(camera_x,maxf(positions[0],positions[1])-(size.x-64),minf(positions[0],positions[1])-64)
	camera_x=move_toward(camera_x,camera_target,delta*90)
	shake = maxf(0, shake - delta * 7)
	for p in particles:
		p.life -= delta
		p.position += p.velocity * delta
		p.velocity.y += 140 * delta
	particles = particles.filter(func(p): return p.life > 0)
	queue_redraw()

## Which drawn action the simulation state calls for; timings live in bout.gd.
func action_for(index: int, f) -> String:
	if hit_pulse[index] > .05: return "hit"
	if f.windup > 0 or attack_pulse[index] > 0: return "heavy" if f.move == "Heavy" else "quick"
	if f.guard > 0: return "guard"
	if f.step_left > 0: return "step_forward" if f.step_direction > 0 else "step_back"
	return "idle"

func burst(origin: Vector2, tint: Color) -> void:
	for index in 12:
		var angle := index * TAU / 12
		particles.append({"position": origin, "velocity": Vector2.from_angle(angle) * (65 + index * 6), "life": .4, "tint": tint})

func _draw() -> void:
	if bout == null:
		return
	# Cover-fit keeps the painted backdrop's proportions at any viewport.
	var source := Vector2(backdrop.get_size())
	var fit := maxf(size.x/source.x,size.y/source.y)
	var crop := size/fit
	draw_texture_rect_region(backdrop, Rect2(Vector2.ZERO, size), Rect2((source-crop)*Vector2(.5,.6), crop))
	for seam in range(-12,24):
		var floor_x: float=seam*40-fposmod(camera_x,40)
		draw_line(Vector2(floor_x,size.y*.80),Vector2(floor_x-15,size.y),Color(.9,.77,.6,.13),1,true)
	# Floating motes and subtle stage light keep the scene alive at rest.
	for i in 14:
		var x: float = fposmod(i * 47.0 + sin(elapsed * .25 + i) * 15, size.x)
		var y: float = fposmod(i * 29.0 - elapsed * (5 + i % 3), size.y)
		draw_circle(Vector2(x,y), 1.2, Color(1,.8,.47,.25 + .15 * sin(elapsed+i)))
	var offset := Vector2(sin(elapsed * 90) * shake * 3, cos(elapsed * 75) * shake * 2)
	for i in players.size():
		draw_fighter(i, offset)
	for p in particles:
		draw_circle(p.position + offset-Vector2(camera_x,0), 2, Color(p.tint, p.life / .4))
	draw_hud()
	if not bout.result.is_empty():
		draw_style_box(panel(Color(.035,.04,.09,.90), Color("dbb46c")), Rect2(65,110,size.x-130,86))
		text(bout.result.to_upper(), Vector2(size.x*.5,165), 36, Color("ffe2a5"), true)

func draw_fighter(index: int, offset: Vector2) -> void:
	var f = bout.player if index == 0 else bout.cpu
	var direction: float = 1 if index == 0 else -1
	var tint: Color = JADE if index == 0 else ROSE
	var foot := Vector2(positions[index]-camera_x, size.y * .80) + offset
	var windup: float = 0.0
	if f.windup > 0:
		windup = 1.0 - float(f.windup) / bout.move_value(f, f.move, "windup")
	draw_set_transform(foot, 0, Vector2(1,.22))
	draw_circle(Vector2.ZERO, 42, Color(0,0,0,.32))
	draw_arc(Vector2.ZERO, 42, 0,TAU,48,Color(tint,.48),3,true)
	var flash := Color.WHITE if hit_pulse[index] < .55 else Color(1,.55,.65)
	var player = players[index]
	var walker = steps[index]
	if f.roster_name == "Blue Guard" and (walker.active or player.frame() == null):
		# The physics tick selects the drawing and its planted-sole registration.
		var origin: float=walker.origin-camera_x+offset.x
		var rect := Rect2(Vector2(origin,foot.y-480*Step.SCALE),Vector2(384,512)*Step.SCALE)
		draw_set_transform(Vector2.ZERO)
		if index == 1:
			draw_set_transform(Vector2(origin,0),0,Vector2(-1,1))
			rect.position.x=0
		draw_texture_rect(movement_art.frames[walker.pose],rect,false,flash)
	elif player.frame() != null:
		draw_set_transform(foot, 0, Vector2(direction, 1.0))
		draw_texture_rect(player.frame(), player.rect(Vector2.ZERO), false, flash)
	else:
		draw_set_transform(foot, 0, Vector2(direction, 1.0))
		var texture: Texture2D = SPRITES[f.roster_name]
		draw_texture_rect(texture, Scale.still_rect(f.roster_name, texture, Vector2.ZERO), false, flash)
	draw_set_transform(foot, 0, Vector2(direction,1))
	# Windup charge and distinct slash arcs reflect the actual move state.
	if f.windup > 0:
		draw_arc(Vector2(12,-130),28, -1.4, -1.4 + TAU * windup,32,Color(tint,.8),2.5,true)
	if attack_pulse[index] > 0:
		var heavy: bool = f.move == "Heavy"
		draw_arc(Vector2(58,-126),65 if heavy else 48,-1.2,1.2,24,Color(tint,attack_pulse[index]),7 if heavy else 4,true)
	draw_set_transform(Vector2.ZERO)
	if f.guard > 0 or block_pulse[index] > 0:
		draw_arc(foot+Vector2(direction*25,-114),64,-1.5 if index==0 else 1.65,1.5 if index==0 else 4.63,40,
			Color("ffe3a3") if block_pulse[index]>0 else Color(tint,.7),4,true)
	if f.counter_window > 0:
		text("COUNTER",foot+Vector2(0,-211),14,Color("ffe3a3"),true)
	elif f.windup > 0:
		text(f.move.to_upper(),foot+Vector2(0,-211),14,tint,true)

func panel(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color=fill
	style.border_color=border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	return style

func text(value: String, point: Vector2, font_size: int, color: Color, centered: bool = false) -> void:
	var font := ThemeDB.fallback_font
	if centered:
		point.x -= font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x * .5
	draw_string(font,point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func draw_hud() -> void:
	draw_style_box(panel(Color(.025,.035,.07,.88),Color(.3,.4,.5,.5)),Rect2(8,8,size.x-16,61))
	for i in 2:
		var f = bout.player if i == 0 else bout.cpu
		var x: float = 18 if i == 0 else size.x*.5+40
		var width: float = size.x*.5-58
		text(f.roster_name.to_upper(),Vector2(x,30),14,JADE if i == 0 else ROSE)
		draw_style_box(panel(Color("152336"),Color.TRANSPARENT),Rect2(x,40,width,9))
		if f.hp > 0:
			draw_style_box(panel(JADE if i==0 else ROSE,Color.TRANSPARENT),Rect2(x,40,width*f.hp/100.0,9))
		text(str(f.hp),Vector2(x,62),12,Color("c8d9e5"))
	text(str(ceili(bout.remaining/60.0)),Vector2(size.x*.5,41),26,Color("ffe3a3"),true)
	text("RANGE  " + str(bout.gap),Vector2(size.x*.5,size.y-9),12,Color("c8d9e5"),true)
