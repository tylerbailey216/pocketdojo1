extends RefCounted
## Exposure timing only. Artwork keeps a constant scale and ground registration.
const DURATION := 5.0
const STARTS := [0.0, .30, .60, 1.05, 1.40, 1.75, 2.10, 2.34, 2.48, 2.62, 2.78, 2.92, 3.06, 3.24]
const POSES := [0, 1, 2, 1, 3, 0, 4, 5, 6, 7, 8, 9, 10, 11]
const BEATS := ["Set", "Inhale", "Inhale", "Exhale", "Hair settles", "Guard", "Load", "Lead boot lifts", "Lead boot plants", "Weight follows", "Rear heel lifts", "Rear boot catches", "Rear boot lands", "Settle"]
var time := 0.0
var playing := true
var blink_clock := 0.0
var manual_blink := -1.0
var inspect_blink := false

func tick(delta: float) -> void:
	blink_clock += maxf(0, delta)
	if manual_blink >= 0:
		manual_blink += maxf(0, delta)
		if manual_blink > .22: manual_blink = -1.0
	if playing:
		time = minf(DURATION, time + maxf(0, delta))
		if time >= DURATION: playing = false

func index() -> int:
	for i in range(STARTS.size()-1, -1, -1):
		if time >= STARTS[i]: return i
	return 0

func pose() -> int:
	return POSES[index()]

func beat() -> String:
	return BEATS[index()]

func replay() -> void:
	time = 0
	playing = true

func step_now() -> void:
	time = 2.10
	playing = true

func blink() -> float:
	if inspect_blink: return 1.0
	# An independent clock, never tied to inhale or to the five-second replay.
	var age := manual_blink if manual_blink >= 0 else fposmod(blink_clock + 1.1, 3.7)
	if age > .22: return 0.0
	return minf(1.0, age/.07) if age < .07 else 1.0 if age < .12 else maxf(0, 1.0-(age-.12)/.10)

static func idle_pose(time_value: float) -> int:
	var age := fposmod(time_value, 3.2)
	if age < .65: return 0
	if age < 1.1: return 1
	if age < 1.55: return 2
	if age < 2.0: return 1
	if age < 2.5: return 3
	return 0
