extends Control

const RoomStage = preload("res://room_stage.gd")
const PANTHER_STAGE = preload("res://art/panther_stage.png")
const PALETTES = [Color("#bc9aff"), Color("#f3c46b"), Color("#83d7ff"), Color("#f7a6bf")]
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
var accent := Color.WHITE
var player_health: ProgressBar
var rival_health: ProgressBar

func _ready() -> void:
	var ui_theme := Theme.new()
	ui_theme.default_font_size = 18
	theme = ui_theme
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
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

func panel_style(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 8
	style.content_margin_right = 8
	return style

func bar(parent: Container, value: float, maximum: float, tint: Color) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.show_percentage = false
	meter.custom_minimum_size.y = 8
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter.max_value = maximum
	meter.value = value
	meter.add_theme_stylebox_override("background", panel_style(Color("#242634"), Color("#323546")))
	meter.add_theme_stylebox_override("fill", panel_style(tint, tint))
	parent.add_child(meter)
	return meter

func stage_art(index: int) -> Texture2D:
	if index == 1:
		return PANTHER_STAGE
	if index != 3:
		return ART[index]
	var crop := AtlasTexture.new()
	crop.atlas = ART[index]
	crop.region = Rect2(276, 0, 369, 1024)
	crop.filter_clip = true
	return crop

func button(parent: Container, caption: String, callback: Callable, primary := false) -> Button:
	var item := Button.new()
	item.text = caption
	item.custom_minimum_size.y = 46
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var background := accent if primary else Color("#242535")
	item.add_theme_stylebox_override("normal", panel_style(background, Color(accent, 0.5)))
	item.add_theme_stylebox_override("hover", panel_style(background.lightened(0.12), accent))
	item.add_theme_stylebox_override("pressed", panel_style(background.darkened(0.16), accent))
	item.add_theme_stylebox_override("disabled", panel_style(Color("#191a26"), Color("#373849")))
	item.add_theme_stylebox_override("focus", panel_style(Color.TRANSPARENT, accent))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		item.add_theme_color_override(state, Color("#14141a") if primary else Color("#f2eef5"))
	item.pressed.connect(callback)
	parent.add_child(item)
	return item

func show_home(message: String = "") -> void:
	bout = null
	accent = PALETTES[fighter_index]
	clear_screen()
	label(layout, "POCKET DOJO", 15).modulate = accent
	label(layout, "Fighter Room", 34)
	var mood := "Focused" if energy == 3 else ("Tired" if energy == 0 else "Ready")
	label(layout, "%s  ·  %s  ·  %s" % [ROSTER[fighter_index], STYLES[fighter_index], mood], 17)
	var stage := RoomStage.new()
	stage.accent = accent
	stage.art = stage_art(fighter_index)
	stage.cutout = fighter_index == 1
	layout.add_child(stage)
	label(layout, "%s XP     /     %s of 3 Energy" % [xp, energy], 19)
	bar(layout, energy, 3, accent)
	var roster := HBoxContainer.new()
	layout.add_child(roster)
	for index in ROSTER.size():
		var select := button(roster, ROSTER[index], select_fighter.bind(index), index == fighter_index)
		select.disabled = index == fighter_index
		if index == fighter_index:
			select.add_theme_stylebox_override("disabled", panel_style(accent, accent))
			select.add_theme_color_override("font_disabled_color", Color("#14141a"))
	button(layout, "Train  +10 XP", train, true).disabled = energy == 0
	var actions := HBoxContainer.new()
	layout.add_child(actions)
	button(actions, "Rest", rest).disabled = energy == 3
	button(actions, "CPU Bout", start_bout).disabled = xp < 10
	var status := message if not message.is_empty() else ("Sparring unlocked." if xp >= 10 else "Train once to unlock your first bout.")
	label(layout, status, 15)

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
	lineup.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(lineup)
	for index in [fighter_index, cpu_index]:
		var stage := RoomStage.new()
		stage.accent = PALETTES[index]
		stage.art = stage_art(index)
		stage.cutout = index == 1
		stage.custom_minimum_size.y = 280
		stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lineup.add_child(stage)
	var health := HBoxContainer.new()
	layout.add_child(health)
	player_health = bar(health, 100, 100, accent)
	rival_health = bar(health, 100, 100, PALETTES[cpu_index])
	readout = label(layout, "", 21)
	readout.custom_minimum_size.y = 140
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
	player_health.value = bout.player.hp
	rival_health.value = bout.cpu.hp
	var rival_action: String = bout.cpu.move if bout.cpu.windup > 0 else ("Guard" if bout.cpu.guard > 0 else "Ready")
	var player_action := "Counter now" if bout.player.counter_window > 0 else ("Recovering" if bout.player.busy > 0 else "Ready")
	readout.text = "You %s HP   •   %ss   •   Rival %s HP\nRange %s/5   •   Rival: %s\n%s\n%s" % [
		bout.player.hp, ceili(bout.remaining / 60.0), bout.cpu.hp, bout.gap, rival_action, player_action, bout.event
	]
