extends Control

const Bout = preload("res://bout.gd")
const SAVE = "user://fighter_profile.cfg"
const ROSTER = ["Office", "Panther", "Blue Guard", "Pink"]
const STYLES = ["Fast striker", "Power striker", "Long reach", "All-rounder"]
const ART = [
	preload("res://art/office.jpg"),
	preload("res://art/panther.jpg"),
	preload("res://art/blue.jpg"),
	preload("res://art/pink.jpg"),
]

var profile = ConfigFile.new()
var fighter_index = 0
var xp = 0
var energy = 3
var bout: Bout
var layout: VBoxContainer
var readout: Label
var controls: HBoxContainer
var exit_button: Button
var cpu_index = 1
var pending_action = ""

func _ready() -> void:
	var ui_theme := Theme.new()
	ui_theme.default_font_size = 20
	theme = ui_theme
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 9)
	margin.add_child(layout)
	profile.load(SAVE)
	fighter_index = clampi(int(profile.get_value("fighter", "active", 0)), 0, ROSTER.size() - 1)
	load_fighter()
	show_home()

func load_fighter() -> void:
	var section: String = ROSTER[fighter_index]
	xp = maxi(0, int(profile.get_value(section, "xp", 0)))
	energy = clampi(int(profile.get_value(section, "energy", 3)), 0, 3)

func save_fighter() -> void:
	var section: String = ROSTER[fighter_index]
	profile.set_value("fighter", "active", fighter_index)
	profile.set_value(section, "xp", xp)
	profile.set_value(section, "energy", energy)
	if profile.save(SAVE) != OK:
		push_warning("Could not save fighter profile.")

func clear_screen() -> void:
	for child in layout.get_children():
		layout.remove_child(child)
		child.queue_free()

func label(parent: Container, value: String, font_size: int = 20) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", font_size)
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(item)
	return item

func button(parent: Container, caption: String, callback: Callable) -> Button:
	var item := Button.new()
	item.text = caption
	item.custom_minimum_size.y = 46
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.pressed.connect(callback)
	parent.add_child(item)
	return item

func portrait(parent: Container, source: Texture2D, height: int) -> void:
	var image := TextureRect.new()
	image.texture = source
	image.custom_minimum_size.y = height
	image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parent.add_child(image)

func show_home(message: String = "Choose a fighter to raise.") -> void:
	bout = null
	clear_screen()
	label(layout, "Pocket Dojo", 36)
	label(layout, "%s   •   %s XP   •   %s/3 energy" % [ROSTER[fighter_index], xp, energy])
	label(layout, STYLES[fighter_index], 16)
	portrait(layout, ART[fighter_index], 345)
	for row in range(0, ROSTER.size(), 2):
		var choices := HBoxContainer.new()
		layout.add_child(choices)
		for index in range(row, row + 2):
			button(choices, ROSTER[index], select_fighter.bind(index)).disabled = index == fighter_index
	var actions := HBoxContainer.new()
	layout.add_child(actions)
	button(actions, "Train", train).disabled = energy == 0
	button(actions, "Rest", rest).disabled = energy == 3
	button(layout, "CPU Bout", start_bout).disabled = xp < 10
	label(layout, message if xp >= 10 else message + "\nFirst CPU bout unlocks at 10 XP.", 16)

func select_fighter(index: int) -> void:
	fighter_index = index
	load_fighter()
	save_fighter()
	show_home()

func train() -> void:
	if energy > 0:
		energy -= 1
		xp += 10
		save_fighter()
		show_home("Training complete. +10 XP.")

func rest() -> void:
	energy = 3
	save_fighter()
	show_home("Your fighter is rested.")

func start_bout() -> void:
	if xp < 10:
		return
	cpu_index = (fighter_index + 1) % ROSTER.size()
	bout = Bout.new(randi(), ROSTER[fighter_index], ROSTER[cpu_index])
	pending_action = ""
	clear_screen()
	label(layout, "CPU Bout", 34)
	label(layout, "%s vs. %s" % [ROSTER[fighter_index], ROSTER[cpu_index]], 18)
	var lineup := HBoxContainer.new()
	layout.add_child(lineup)
	portrait(lineup, ART[fighter_index], 255)
	portrait(lineup, ART[cpu_index], 255)
	readout = label(layout, "", 21)
	readout.custom_minimum_size.y = 155
	controls = HBoxContainer.new()
	layout.add_child(controls)
	for action in ["Back", "Step", "Guard", "Quick", "Heavy"]:
		button(controls, action, queue_action.bind(action))
	label(layout, "Step to close in. Heavy reaches farther.\nBlock a hit, then tap Quick to counter.", 16)
	exit_button = button(layout, "Leave Bout", show_home.bind("Back from the arena."))
	update_bout()

func queue_action(action: String) -> void:
	pending_action = action

func _physics_process(_delta: float) -> void:
	if bout == null or not bout.result.is_empty():
		return
	if not pending_action.is_empty():
		bout.act(bout.player, pending_action)
		pending_action = ""
	bout.tick()
	if not bout.result.is_empty():
		var reward := 20 if bout.result == "Win" else 10 if bout.result == "Draw" else 5
		xp += reward
		save_fighter()
		bout.event = "%s  •  +%s XP" % [bout.result, reward]
		controls.hide()
		exit_button.text = "Return to Fighter"
	update_bout()

func update_bout() -> void:
	var rival_action: String = bout.cpu.move if bout.cpu.windup > 0 else ("Guard" if bout.cpu.guard > 0 else "Ready")
	var player_action := "Counter now" if bout.player.counter_window > 0 else ("Recovering" if bout.player.busy > 0 else "Ready")
	readout.text = "You %s HP   •   %ss   •   Rival %s HP\nRange %s/5   •   Rival: %s\n%s\n%s" % [
		bout.player.hp, ceili(bout.remaining / 60.0), bout.cpu.hp, bout.gap, rival_action, player_action, bout.event
	]
