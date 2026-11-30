extends RefCounted
## Drawings move the body around a planted sole, rather than tweening a cutout.
## X anchors are measured by tools/export_movement.gd at the exported scale.
const REAR = [104.658,105.325,105.266,104.880,104.827,105.273,105.104,104.880,114.397,135.683,139.168,135.658]
const LEAD = [285.349,286.105,286.285,285.570,248.404,228.550,305.057,304.950,304.520,305.273,304.883,304.729]
const FORWARD = [4,5,6,7,8,9,10,11]
const BACKWARD = [11,9,8,7,6,5,4,0]
const EXPOSURES = [0.0,.10,.30,.42,.54,.66,.82,.92]
const SCALE = 220.0/480.0
var origin := 0.0
var facing := 1.0
var pose := 0
var active := false
var direction := 1
var rear_pin := 0.0
var lead_pin := 0.0
var previous_id := 0

func _init(center := 0.0, facing_direction := 1.0) -> void:
	facing=facing_direction
	origin=center-facing*(REAR[0]+LEAD[0])*.5*SCALE

func rear_world() -> float:
	return origin+facing*REAR[pose]*SCALE

func lead_world() -> float:
	return origin+facing*LEAD[pose]*SCALE

func center() -> float:
	return (rear_world()+lead_world())*.5

func sync(fighter, step_ticks: int) -> void:
	if fighter.step_id != previous_id:
		# Finish a prior shuffle even if a rendered frame missed its final tick.
		if active: sample(1.0)
		previous_id=fighter.step_id
		direction=fighter.step_direction
		rear_pin=rear_world()
		lead_pin=lead_world()
		active=true
	if not active: return
	var progress := clampf(1.0-float(fighter.step_left)/step_ticks,0,1)
	sample(progress)
	if fighter.step_left == 0: active=false

func sample(progress: float) -> void:
	var beat := 0
	for index in EXPOSURES.size():
		if progress >= EXPOSURES[index]: beat=index
	pose=FORWARD[beat] if direction>0 else BACKWARD[beat]
	if direction>0:
		if beat <= 2:
			origin=rear_pin-facing*REAR[pose]*SCALE
		else:
			var planted_lead: float=rear_pin+facing*(LEAD[6]-REAR[6])*SCALE
			origin=planted_lead-facing*LEAD[pose]*SCALE
	else:
		if beat <= 4:
			origin=lead_pin-facing*LEAD[pose]*SCALE
		else:
			var planted_rear: float=lead_pin+facing*(REAR[6]-LEAD[6])*SCALE
			origin=planted_rear-facing*REAR[pose]*SCALE
