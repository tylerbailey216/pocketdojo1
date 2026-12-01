extends Control
## Fixed three-quarter room. Original illustrated poses are reused at fixed scale.
signal encounter
signal doorway(destination: String)
signal pickup
const PLATE = preload("res://art/quest/warehouse.png")
const Art = preload("res://movement_art.gd")
const Step = preload("res://fighter_step.gd")
const Motion = preload("res://motion_study.gd")
const SPRITES = preload("res://arena.gd").SPRITES
var run
var art=Art.new()
var idle=Motion.new()
var step=Step.new(160.0)
var feet:=Vector2(160,560)
var facing:=1.0
var direction:=Vector2.ZERO
var touch:=Vector2.ZERO
var phase:=-1.0
var start_y:=560.0
var notified:=false
var settled_pose:=0
var obstacles: Array[Rect2] = [Rect2(330,480,80,45)]
var doors: Array = []

func _ready() -> void:
	custom_minimum_size.y=330
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	clip_contents=true
	var links: Array=run.LINKS[run.room]
	for i in links.size(): doors.append({"to":links[i],"at":Vector2(220+i*220,410)})

func _physics_process(delta: float) -> void:
	idle.tick(delta)
	var input:=touch
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A): input.x-=1
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D): input.x+=1
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W): input.y-=1
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S): input.y+=1
	if phase<0 and input.length()>.1:
		direction=input.normalized()
		if absf(direction.x)>.1: facing=signf(direction.x)
		step=Step.new(feet.x,facing)
		step.rear_pin=step.rear_world()
		step.lead_pin=step.lead_world()
		step.direction=1
		start_y=feet.y
		phase=0
	if phase>=0:
		phase=minf(1,phase+delta/.4)
		step.sample(phase)
		var next:=Vector2(step.center() if absf(direction.x)>.1 else feet.x,start_y+direction.y*14*smoothstep(.3,.92,phase))
		next=next.clamp(Vector2(85,400),Vector2(815,610))
		var blocked:=false
		for obstacle in obstacles:
			if obstacle.has_point(next): blocked=true
		if not blocked: feet=next
		if phase>=1:
			settled_pose=step.pose
			phase=-1
	if not notified:
		if not run.enemy().is_empty() and feet.distance_to(Vector2(650,510))<85:
			notified=true
			encounter.emit()
		elif run.enemy().is_empty():
			if run.room=="loading" and not run.pickup and feet.distance_to(Vector2(650,540))<65: pickup.emit()
			for door in doors:
				if feet.distance_to(door.at)<38:
					notified=true
					doorway.emit(door.to)
					break
	queue_redraw()

func _draw() -> void:
	if run==null: return
	var scale_factor:=minf(size.x/900.0,size.y/650.0)
	var inset:=(size-Vector2(900,650)*scale_factor)*.5
	draw_set_transform(inset,0,Vector2.ONE*scale_factor)
	draw_texture_rect(PLATE,Rect2(0,0,900,650),false)
	for obstacle in obstacles:
		draw_style_box(box(Color("5a3629"),Color("ecaa65")),obstacle)
		draw_line(obstacle.position,obstacle.end,Color("ecaa65"),4)
	for door in doors:
		var color:=Color("7be6d4") if run.enemy().is_empty() else Color("ff8068")
		draw_style_box(box(Color(.04,.06,.08,.85),color),Rect2(door.at-Vector2(75,50),Vector2(150,65)))
		text(door.to.capitalize(),door.at-Vector2(64,12),22,color)
		text("OPEN" if run.enemy().is_empty() else "LOCKED",door.at-Vector2(46,-8),16,color)
	if run.room=="loading":
		var tint:=Color("68817b") if run.pickup else Color("85ffd4")
		draw_circle(Vector2(650,540),22,tint)
		text("+" if not run.pickup else "USED",Vector2(639,548),20,Color("132f31"))
	if not run.enemy().is_empty():
		var enemy: Texture2D=SPRITES[run.enemy()]
		var h:=235.0
		var w:=h*enemy.get_width()/enemy.get_height()
		draw_set_transform(inset+Vector2(650,510)*scale_factor,0,Vector2(-scale_factor,scale_factor))
		draw_texture_rect(enemy,Rect2(-w/2,-h,w,h),false)
		draw_set_transform(inset,0,Vector2.ONE*scale_factor)
		text(run.enemy(),Vector2(592,535),22,Color("fff1cd"))
	draw_ellipse_shadow(feet)
	var pose: int=step.pose if phase>=0 else settled_pose
	draw_set_transform(inset+feet*scale_factor,0,Vector2(facing,1)*scale_factor)
	# Same dimensions for every frame. Support X follows the registered drawing.
	var origin: float=(step.origin-feet.x)*facing if phase>=0 and absf(direction.x)>.1 else -(Step.REAR[pose]+Step.LEAD[pose])*.5*Step.SCALE
	art.draw_pose(self,pose,Rect2(origin,-480*Step.SCALE,384*Step.SCALE,512*Step.SCALE),idle.blink())
	draw_set_transform(Vector2.ZERO)
	if inset.y>65:
		var names: Array=["entry","junction","service","loading","boss"]
		for i in names.size():
			var x: float=16+i*(size.x-32)/5
			var tint:=Color("83d7ff") if run.room==names[i] else Color("71818f")
			draw_style_box(box(Color("192330"),tint),Rect2(x,18,(size.x-42)/5,34))
			text(names[i].capitalize(),Vector2(x+4,39),12,tint)
		text("Service: short route  /  Loading: fight + recovery",Vector2(20,size.y-28),14,Color("c4d9df"))

func draw_ellipse_shadow(at: Vector2) -> void:
	draw_circle(at+Vector2(0,2),40,Color(0,0,0,.2))

func box(fill: Color,edge: Color) -> StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=fill
	b.border_color=edge
	b.set_border_width_all(3)
	return b

func text(value: String,at: Vector2,font_size: int,color: Color) -> void:
	draw_string(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
