extends RefCounted

const DISTANCE_LIMIT = 5
const ROUND_TICKS = 45 * 60
const STEP_TICKS = 24
# Move data is measured in 60 Hz ticks and lane spaces.
const MOVES = {
	"Quick": {"reach": 1, "windup": 10, "recovery": 17, "damage": 10},
	"Heavy": {"reach": 2, "windup": 26, "recovery": 32, "damage": 23},
	"Counter": {"reach": 2, "windup": 8, "recovery": 22, "damage": 16},
}

const MOVE_OVERRIDES = {
	"Office": {"Quick": {"windup": 7, "damage": 8}},
	"Panther": {"Heavy": {"windup": 30, "damage": 28}},
	"Blue Guard": {"Heavy": {"reach": 3, "damage": 19}},
}

class Fighter:
	var roster_name: String
	var hp = 100
	var busy = 0
	var guard = 0
	var counter_window = 0
	var move = ""
	var windup = 0
	var step_id := 0
	var step_direction := 0
	var step_left := 0

	func _init(fighter_name: String) -> void:
		roster_name = fighter_name

var player: Fighter
var cpu: Fighter
var gap = 3
var remaining = ROUND_TICKS
var cpu_delay = 40
var intent = ""
var event = "Close the distance or let your rival approach."
var result = ""
var quest_role := ""
var rng = RandomNumberGenerator.new()

func _init(match_seed: int, player_name: String = "Pink", cpu_name: String = "Pink") -> void:
	rng.seed = match_seed
	player = Fighter.new(player_name)
	cpu = Fighter.new(cpu_name)

func move_value(fighter: Fighter, move_name: String, property: String) -> int:
	var fighter_moves: Dictionary = MOVE_OVERRIDES.get(fighter.roster_name, {})
	var overrides: Dictionary = fighter_moves.get(move_name, {})
	return overrides.get(property, MOVES[move_name][property])

func act(fighter: Fighter, action: String) -> void:
	if fighter.busy > 0 or not result.is_empty():
		return
	match action:
		"Step", "Back":
			var next_gap := maxi(1,gap-1) if action == "Step" else mini(DISTANCE_LIMIT,gap+1)
			if next_gap == gap: return
			gap = next_gap
			fighter.step_id += 1
			fighter.step_direction = 1 if action == "Step" else -1
			fighter.step_left = STEP_TICKS
			fighter.busy = STEP_TICKS
		"Guard":
			fighter.guard = 23
			fighter.busy = 33
		"Quick", "Heavy":
			var move_name = action
			if action == "Quick" and fighter.counter_window > 0:
				move_name = "Counter"
			fighter.move = move_name
			fighter.guard = 0
			fighter.counter_window = 0
			fighter.windup = move_value(fighter, move_name, "windup")
			fighter.busy = fighter.windup + move_value(fighter, move_name, "recovery")

func tick() -> void:
	if not result.is_empty():
		return
	remaining -= 1
	cpu_delay -= 1
	if cpu_delay <= 0 and cpu.busy == 0:
		var choices = ["Quick", "Heavy", "Guard", "Back"]
		if quest_role=="sentry": choices=["Quick","Quick","Guard"]
		elif quest_role=="champion": choices=["Heavy"]
		intent = "Step" if gap > move_value(cpu, "Heavy", "reach") else choices[rng.randi_range(0, choices.size() - 1)]
		act(cpu, intent)
		if quest_role=="champion" and intent=="Heavy":
			cpu.windup=55
			cpu.busy=110
			event="Champion plants: heavy incoming! Back away or Guard late."
		cpu_delay = rng.randi_range(38, 63)

	var player_strike = advance(player)
	var cpu_strike = advance(cpu)
	resolve(player_strike, player, cpu, "You")
	resolve(cpu_strike, cpu, player, "Rival")
	if player.hp == 0 or cpu.hp == 0 or remaining == 0:
		if player.hp == cpu.hp:
			result = "Draw"
		else:
			result = "Win" if player.hp > cpu.hp else "Loss"

func advance(fighter: Fighter) -> String:
	fighter.step_left = maxi(0,fighter.step_left-1)
	fighter.busy = maxi(0, fighter.busy - 1)
	fighter.guard = maxi(0, fighter.guard - 1)
	fighter.counter_window = maxi(0, fighter.counter_window - 1)
	if fighter.windup == 0:
		return ""
	fighter.windup -= 1
	if fighter.windup == 0:
		return fighter.move
	return ""

func resolve(strike: String, source: Fighter, target: Fighter, attacker: String) -> void:
	if strike.is_empty():
		return
	if gap > move_value(source, strike, "reach"):
		event = attacker + " missed."
	elif target.guard > 0:
		event = attacker + " got blocked."
		target.busy = 0
		target.counter_window = 24
	else:
		target.hp = maxi(0, target.hp - move_value(source, strike, "damage"))
		event = "%s landed %s." % [attacker, strike.to_lower()]
