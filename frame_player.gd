extends RefCounted
## Hand-drawn frame-by-frame playback. Every action is a list of drawn frames,
## each held for a whole number of 60 Hz ticks (animating on 2s/3s), all on one
## canvas with the soles registered to the same baseline. Nothing is warped,
## tweened, bobbed or rotated: if a frame isn't drawn, it isn't shown.
## Frame sets live in art/frames/<fighter_key>/animation.json; see
## source_art/FRAME_ANIMATION_BRIEF.md for the format and the frame list.
const Scale = preload("res://fighter_scale.gd")
const ROOT := "res://art/frames/"
var fighter := ""
var actions := {}
var canvas := Vector2.ZERO
var eye := 0.0
var sole := 0.0
var anchor_x := -1.0
var action := ""
var index := 0
var held := 0.0
var finished := false

static func folder(fighter_name: String) -> String:
	return ROOT + fighter_name.to_lower().replace(" ", "_") + "/"

func _init(fighter_name: String, manifest_folder := "") -> void:
	fighter = fighter_name
	var base := folder(fighter_name) if manifest_folder.is_empty() else manifest_folder
	var path := base + "animation.json"
	if not FileAccess.file_exists(path): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Unreadable frame manifest: " + path)
		return
	canvas = Vector2(data.canvas[0], data.canvas[1])
	eye = float(data.eye_y)
	sole = float(data.sole_y)
	anchor_x = float(data.get("anchor_x", -1.0))
	for name in data.actions:
		var entry: Dictionary = data.actions[name]
		var frames: Array[Texture2D] = []
		var holds: Array[int] = []
		for item in entry.frames:
			var file := str(item[0])
			var texture: Texture2D = load(file if file.begins_with("res://") else base + file)
			if texture == null: continue
			frames.append(texture)
			holds.append(maxi(1, int(item[1])))
		if not frames.is_empty():
			actions[name] = {"frames": frames, "holds": holds, "loop": bool(entry.get("loop", false)), "next": str(entry.get("next", "idle"))}

func has(action_name: String) -> bool:
	return actions.has(action_name)

## Starts an action; repeating the current one keeps its place unless restart.
func play(action_name: String, restart := false) -> bool:
	if not actions.has(action_name): return false
	if action_name == action and not restart: return true
	action = action_name
	index = 0
	held = 0
	finished = false
	return true

func tick(delta: float) -> void:
	if action.is_empty(): return
	var entry: Dictionary = actions[action]
	held += delta * 60.0
	while held >= entry.holds[index]:
		held -= entry.holds[index]
		if index + 1 < entry.frames.size():
			index += 1
		elif entry.loop:
			index = 0
		else:
			finished = true
			held = 0
			if actions.has(entry.next) and entry.next != action:
				play(entry.next)
			return

func frame() -> Texture2D:
	if action.is_empty(): return null
	return actions[action].frames[index]

## Sample a simulation-owned one-shot without restarting it during recovery.
func sample_ticks(action_name: String, ticks: float) -> bool:
	if not play(action_name): return false
	var entry: Dictionary=actions[action]
	index=0
	held=maxf(0,ticks)
	while index+1<entry.frames.size() and held>=entry.holds[index]:
		held-=entry.holds[index]
		index+=1
	return true

func rect(feet: Vector2) -> Rect2:
	return Scale.rect(fighter, canvas, eye, sole, feet, anchor_x)
