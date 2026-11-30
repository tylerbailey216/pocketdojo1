extends RefCounted
## A safe, repeatable input lesson. No saves or rewards are written here.

const LESSONS = ["Step", "Back", "Guard", "Build Strength", "Strike"]
const STRIKE_SECONDS = .8
const IMPACT_SECONDS = .4
var lesson := 0
var charge := 0
var clock := 0.0
var action_time := -1.0
var success := false
var completed := false
var distance := 3
var attempts := 0
var grade := ""
var strike_cue := -1.0
var message := "Tap Step to close the distance."

func cue() -> float:
	if strike_cue >= 0: return strike_cue
	return .5 - .5 * cos(clock * TAU / 1.8)

func act(action: String) -> bool:
	if completed or action_time >= 0:
		return false
	match lesson:
		0:
			if action != "Step": return false
			distance = 2
			message = "Good. Tap Back to make room again."
			lesson = 1
		1:
			if action != "Back": return false
			distance = 3
			message = "Tap Guard to practice preparing your defense."
			lesson = 2
		2:
			if action != "Guard": return false
			lesson = 3
			message = "Build Strength: four taps fill your training power."
		3:
			if action != "Build Strength": return false
			charge = mini(100, charge + 25)
			if charge == 100:
				lesson = 4
				clock = 0.0
				message = "Tap Quick or Heavy when the marker enters the gold zone."
		4:
			if action not in ["Quick", "Heavy"]: return false
			attempts += 1
			strike_cue = cue()
			var error := absf(strike_cue - .5)
			success = error <= .18
			grade = "Perfect timing!" if error <= .07 else "Good timing!"
			message = "Commit to the strike..." if success else "Too early. Watch the gold zone." if cue() < .32 else "Too late. Watch the gold zone."
			action_time = 0.0
	return true

func tick(delta: float) -> bool:
	if completed:
		return false
	clock += maxf(0, delta)
	if action_time >= 0:
		action_time += maxf(0, delta)
		if action_time >= STRIKE_SECONDS:
			action_time = -1.0
			if success:
				completed = true
				message = grade + " Boards broken. +10 XP."
				return true
			message += " Try again; practice attempts are free."
			strike_cue = -1.0
	return false

func boards_broken() -> bool:
	return success and (completed or action_time >= IMPACT_SECONDS)
