extends Control

const RoomStage = preload("res://room_stage.gd")
const PALETTES = [Color("#bc9aff"), Color("#f3c46b"), Color("#83d7ff"), Color("#f7a6bf")]
const Bout = preload("res://bout.gd")
const Arena = preload("res://arena.gd")
const TrainingDrill = preload("res://training_drill.gd")
const TrainingStage = preload("res://training_stage.gd")
const TimingMeter = preload("res://timing_meter.gd")
const MotionStudy = preload("res://motion_study.gd")
const MovementStage = preload("res://movement_stage.gd")
const SAVE = "user://fighter_profile.cfg"
const QuestRun = preload("res://quest_run.gd")
const QuestFloor = preload("res://quest_floor.gd")
var quest
var quest_floor
var quest_active := false
var quest_run_toggle := false
const ROSTER = ["Office", "Panther", "Blue Guard", "Pink"]
const STYLES = ["Fast striker", "Power striker", "Long reach", "All-rounder"]
const ART = [
	preload("res://art/office_stage.webp"),
	preload("res://art/panther_stage.png"),
	preload("res://art/blue_stage.webp"),
	preload("res://art/pink_stage.webp"),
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
var arena: Control
var training
var training_buttons: Dictionary = {}
var lesson_heading: Label
var training_status: Label
var training_stage: Control
var browser_qa := false
var motion_study
var movement_stage
var motion_readout: Label
var motion_slider: HSlider
var held_step := ""

func _ready() -> void:
	if OS.has_feature("web"):
		var browser_window = JavaScriptBridge.get_interface("window")
		browser_qa = str(browser_window.location.search).contains("qa=1")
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
	if OS.has_feature("web"):
		var storage=JavaScriptBridge.get_interface("PocketDojoStorage")
		if storage!=null:
			var text: String=storage.read()
			if not text.is_empty():
				var restored:=ConfigFile.new()
				if restored.parse(text)==OK: profile=restored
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
	if OS.has_feature("web"):
		var storage=JavaScriptBridge.get_interface("PocketDojoStorage")
		if storage!=null and not storage.write(profile.encode_to_text()):
			push_warning("Browser profile backup unavailable.")

func clear_screen() -> void:
	quest_floor = null
	held_step = ""
	motion_study = null
	movement_stage = null
	arena = null
	training = null
	training_stage = null
	training_buttons.clear()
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
	quest_active = false
	bout = null
	accent = PALETTES[fighter_index]
	clear_screen()
	label(layout, "POCKET DOJO / FIGHTER ROOM", 15).modulate = accent
	button(layout, "Quest Mode · Harbor", show_quest_entry, true)
	var mood := "Focused" if energy == 3 else ("Tired" if energy == 0 else "Ready")
	label(layout, "%s  ·  %s  ·  %s" % [ROSTER[fighter_index], STYLES[fighter_index], mood], 17)
	var stage := RoomStage.new()
	stage.accent = accent
	stage.art = ART[fighter_index]
	stage.blue_guard = fighter_index == 2
	stage.fighter_name = ROSTER[fighter_index]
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
	button(layout, "Train / Learn Controls", train, true).disabled = energy == 0
	var actions := HBoxContainer.new()
	layout.add_child(actions)
	button(actions, "Rest", rest).disabled = energy == 3
	button(actions, "CPU Bout", start_bout).disabled = xp < 10
	button(actions, "Motion Lab", show_motion_study)
	var status := message if not message.is_empty() else ("Sparring unlocked." if xp >= 10 else "Train once to unlock your first bout.")
	label(layout, status, 15)

func select_fighter(index: int) -> void:
	fighter_index = index
	load_fighter()
	save_fighter()
	show_home()

func train() -> void:
	if energy <= 0: return
	bout = null
	clear_screen()
	training = TrainingDrill.new()
	label(layout, "TEST YOUR MIGHT", 29).modulate = Color("ffe0a1")
	label(layout, "Controls lesson / %s" % ROSTER[fighter_index], 17)
	var stage := TrainingStage.new()
	training_stage = stage
	stage.drill = training
	layout.add_child(stage)
	lesson_heading = label(layout, "", 21)
	training_status = label(layout, "", 17)
	training_status.custom_minimum_size.y = 61
	var meter := TimingMeter.new()
	meter.drill = training
	layout.add_child(meter)
	var moves := HBoxContainer.new()
	layout.add_child(moves)
	for action in ["Back", "Step", "Guard"]:
		training_buttons[action] = button(moves, action, training_action.bind(action))
	training_buttons["Build Strength"] = button(layout, "Build Strength  [B]", training_action.bind("Build Strength"), true)
	var strikes := HBoxContainer.new()
	layout.add_child(strikes)
	for action in ["Quick", "Heavy"]:
		training_buttons[action] = button(strikes, action, training_action.bind(action))
	label(layout, "Arrows: move  /  G: Guard  /  J: Quick  /  K: Heavy\nBuild Strength is for this drill. Bouts use tap attacks.", 13)
	exit_button = button(layout, "Leave Lesson", show_home.bind("Practice again whenever you're ready."))
	update_training()

func training_action(action: String) -> void:
	if training != null:
		if training.act(action):
			if action == "Build Strength": training_stage.audio.play_cue("charge")
			elif action in ["Quick", "Heavy"]: training_stage.audio.play_cue("swing")
		update_training()

func update_training() -> void:
	lesson_heading.text = "Lesson complete" if training.completed else "%s / 5   %s" % [mini(5, training.lesson+1), training.LESSONS[training.lesson]]
	training_status.text = training.message
	for action in training_buttons:
		var expected: String = training.LESSONS[training.lesson]
		training_buttons[action].disabled = training.completed or training.action_time >= 0 or (action != expected and not (expected == "Strike" and action in ["Quick", "Heavy"]))
	if training.completed:
		exit_button.text = "Return to Fighter"

func _input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo: return
	if motion_study != null:
		if event.physical_keycode == KEY_SPACE: motion_study.step_now()
		elif event.physical_keycode == KEY_B: motion_study.manual_blink = 0.0
		else: return
		get_viewport().set_input_as_handled()
		return
	var action: String = {KEY_LEFT:"Back",KEY_RIGHT:"Step",KEY_G:"Guard",KEY_J:"Quick",KEY_K:"Heavy",KEY_B:"Build Strength"}.get(event.physical_keycode, "")
	if action.is_empty(): return
	if training != null:
		training_action(action)
	elif bout != null and action != "Build Strength":
		queue_action(action)
	else:
		return
	get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if motion_study != null:
		motion_study.inspect_blink=not motion_study.playing and Input.is_physical_key_pressed(KEY_B)
		motion_study.tick(_delta)
		motion_readout.text = "%s  /  %.2f s  /  pose %02d" % [motion_study.beat(),motion_study.time,motion_study.pose()]
		motion_slider.set_value_no_signal(motion_study.time)
	# Read-only browser QA state, enabled only by an explicit ?qa query.
	if not browser_qa: return
	var state := {"screen": "motion" if motion_study != null else "training" if training != null else "bout" if bout != null else "home", "xp": xp, "energy": energy}
	if motion_study != null:
		state.merge({"motion_time":motion_study.time,"pose":motion_study.pose(),"blink":motion_study.blink(),"playing":motion_study.playing,"sprite_scale":movement_stage.frame_rect.size.x/384.0})
	if training != null:
		state.merge({"lesson":training.lesson,"cue":training.cue(),"completed":training.completed,"action_time":training.action_time})
	if bout != null and arena != null and not arena.steps.is_empty():
		state.merge({"fighter":ROSTER[fighter_index],"gap":bout.gap,"step_id":bout.player.step_id,"step_left":bout.player.step_left,"step_direction":bout.player.step_direction,"player_pose":arena.steps[0].pose,"player_x":arena.positions[0],"cpu_x":arena.positions[1],"player_busy":bout.player.busy,"cpu_step_id":bout.cpu.step_id})
	state["fighter"]=ROSTER[fighter_index]
	state["buttons"]=[]
	for item in layout.find_children("*","Button",true,false):
		if item.is_visible_in_tree() and not item.disabled:
			var rect: Rect2=item.get_global_rect()
			state["buttons"].append({"text":item.text,"x":rect.get_center().x,"y":rect.get_center().y})
	if quest_active:
		state["screen"]="quest_bout" if bout!=null else "quest"
		state["quest"]=quest.snapshot()
		if quest_floor!=null:
			state["quest_position"]=[quest_floor.feet.x,quest_floor.feet.y]
			state["quest_running"]=quest_floor.running
			if quest_floor.enemy_frames!=null:
				state["quest_enemy_action"]=quest_floor.enemy_frames.action
				state["quest_enemy_frame"]=quest_floor.enemy_frames.index
	var browser_window = JavaScriptBridge.get_interface("window")
	browser_window.__pocketDojoQA = JavaScriptBridge.get_interface("JSON").parse(JSON.stringify(state))

func show_motion_study() -> void:
	bout = null
	clear_screen()
	motion_study = MotionStudy.new()
	label(layout,"BLUE GUARD / MOTION LAB",25).modulate=Color("a2deff")
	label(layout,"Five seconds: breath, step, settle",17)
	movement_stage=MovementStage.new()
	movement_stage.study=motion_study
	layout.add_child(movement_stage)
	motion_readout=label(layout,"",17)
	motion_slider=HSlider.new()
	motion_slider.min_value=0
	motion_slider.max_value=5
	motion_slider.step=.01
	motion_slider.custom_minimum_size.y=28
	motion_slider.value_changed.connect(func(value): motion_study.time=value; motion_study.playing=false)
	layout.add_child(motion_slider)
	var playback:=HBoxContainer.new()
	layout.add_child(playback)
	button(playback,"Replay",func(): motion_study.replay())
	button(playback,"Pause / Play",func(): motion_study.playing=not motion_study.playing)
	var actions:=HBoxContainer.new()
	layout.add_child(actions)
	button(actions,"Step now",func(): motion_study.step_now(),true)
	button(actions,"Blink",func(): motion_study.manual_blink=0.0)
	var guide_button:=button(actions,"Guides: On",func(): movement_stage.guides=not movement_stage.guides)
	guide_button.pressed.connect(func(): guide_button.text="Guides: On" if movement_stage.guides else "Guides: Off")
	label(layout,"Clean playback: no flash, shake or sound.\nSpace: step / B: blink (hold while paused)",13)
	exit_button=button(layout,"Return to Fighter",show_home.bind(""))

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
	arena = Arena.new()
	arena.bout = bout
	layout.add_child(arena)
	readout = label(layout, "", 18)
	readout.custom_minimum_size.y = 87
	controls = HBoxContainer.new()
	layout.add_child(controls)
	add_combat_buttons()
	label(layout, "Hold Step / Back or Left / Right to shuffle.\nHeavy reaches farther; Guard then Quick to counter.", 16)
	exit_button = button(layout, "Leave Bout", show_home.bind("Back from the arena."))
	update_bout()

func add_combat_buttons() -> void:
	for action in ["Back", "Step", "Guard", "Quick", "Heavy"]:
		var control := button(controls, action, queue_action.bind(action))
		if action in ["Back","Step"]:
			control.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
			control.button_down.connect(func(): held_step=action)
			control.button_up.connect(func():
				if held_step==action: held_step="")

func queue_action(action: String) -> void:
	pending_action = action

func _physics_process(_delta: float) -> void:
	if training != null:
		if training.tick(_delta):
			energy = maxi(0, energy-1)
			xp += 10
			save_fighter()
			training_stage.audio.play_cue("success")
		update_training()
		return
	if bout == null or not bout.result.is_empty():
		return
	var repeat_step := held_step
	if Input.is_physical_key_pressed(KEY_RIGHT): repeat_step="Step"
	elif Input.is_physical_key_pressed(KEY_LEFT): repeat_step="Back"
	if not repeat_step.is_empty() and bout.player.busy==0 and pending_action.is_empty():
		pending_action=repeat_step
	if not pending_action.is_empty():
		bout.act(bout.player, pending_action)
		pending_action = ""
	bout.tick()
	if not bout.result.is_empty():
		if quest_active:
			finish_quest_encounter()
			update_bout()
			return
		var reward := 20 if bout.result == "Win" else 10 if bout.result == "Draw" else 5
		xp += reward
		save_fighter()
		bout.event = "%s  •  +%s XP" % [bout.result, reward]
		controls.hide()
		exit_button.text = "Return to Fighter"
	update_bout()

func update_bout() -> void:
	if not bout.result.is_empty():
		readout.text = bout.event
		return
	var player_action := "Counter now" if bout.player.counter_window > 0 else ("Recovering" if bout.player.busy > 0 else "Ready")
	readout.text = "%s\n%s" % [player_action, bout.event]

func show_quest_entry() -> void:
	bout=null
	clear_screen()
	label(layout,"HARBOR QUEST",30)
	label(layout,"Blue Guard · animated demo lead",20)
	label(layout,"Your selected fighter stays %s. Blue Guard leads this harbor demo using the approved illustrated movement. All four profiles remain intact." % ROSTER[fighter_index],17)
	label(layout,"Clear the sentry, choose the short service passage or the loading bay with a one-use recovery, then face Panther. Health carries between fights. Cleared rooms save automatically.",18)
	var data: Dictionary=profile.get_value("quest_harbor","checkpoint",{})
	if not data.is_empty() and not data.get("paid",false):
		button(layout,"Resume Harbor Quest",func(): quest=QuestRun.new(); quest.restore(data); quest_active=true; show_quest_room(),true)
	button(layout,"New Harbor Run",func(): quest=QuestRun.new(); quest_active=true; save_quest(); show_quest_room(),data.is_empty())
	button(layout,"Return to Fighter Room",show_home.bind(""))

func save_quest() -> void:
	profile.set_value("quest_harbor","checkpoint",quest.snapshot())
	save_fighter()

func show_quest_room() -> void:
	bout=null
	clear_screen()
	if quest.complete:
		label(layout,"HARBOR CLEARED",32)
		label(layout,"Blue Guard · %s health remaining\nRoute: %s\n+40 Quest XP for Blue Guard" % [quest.health,quest.route.capitalize()],21)
		button(layout,"Return to Fighter Room",show_home.bind("Harbor cleared. Blue Guard earned 40 XP."),true)
		return
	label(layout,"HARBOR / "+quest.room.to_upper(),24)
	label(layout,"Blue Guard · HP %s / 100 · %s encounters cleared" % [quest.health,quest.cleared.size()],17)
	quest_floor=QuestFloor.new()
	quest_floor.run=quest
	quest_floor.encounter.connect(start_quest_encounter)
	quest_floor.doorway.connect(func(destination):
		if quest.travel(destination):
			save_quest()
			show_quest_room())
	quest_floor.pickup.connect(func():
		if quest.recover():
			save_quest()
			show_quest_room())
	layout.add_child(quest_floor)
	label(layout,"Approach %s to fight. Exits unlock on victory." % quest.enemy() if not quest.enemy().is_empty() else "Walk into an OPEN doorway. Loading bay: recovery +35 HP.",16)
	var pad:=HBoxContainer.new()
	layout.add_child(pad)
	for entry in [["Left",Vector2.LEFT],["Up",Vector2.UP],["Down",Vector2.DOWN],["Right",Vector2.RIGHT]]:
		var key:=button(pad,entry[0],func(): pass)
		key.button_down.connect(func():
			if quest_floor!=null: quest_floor.touch=entry[1])
		key.button_up.connect(func():
			if quest_floor!=null: quest_floor.touch=Vector2.ZERO)
	var run_key:=button(pad,"Run: On" if quest_run_toggle else "Run: Off",func(): pass,quest_run_toggle)
	quest_floor.run_toggle=quest_run_toggle
	run_key.pressed.connect(func():
		quest_run_toggle=not quest_run_toggle
		if quest_floor!=null: quest_floor.run_toggle=quest_run_toggle
		run_key.text="Run: On" if quest_run_toggle else "Run: Off")
	label(layout,"Arrows / WASD to walk · hold Shift or tap Run to sprint\nCrates block movement. Red exits are locked.",14)
	button(layout,"Save & Return to Dojo",show_home.bind("Quest checkpoint saved. Resume from Quest Mode."))

func start_quest_encounter() -> void:
	var opponent: String=quest.enemy()
	if opponent.is_empty(): return
	start_quest_bout(opponent)

func start_quest_bout(opponent: String) -> void:
	bout=Bout.new(randi(),"Blue Guard",opponent)
	bout.player.hp=quest.health
	bout.cpu.hp=75 if quest.room=="entry" else 85 if quest.room=="loading" else 100
	bout.quest_role="champion" if quest.room=="boss" else "sentry" if quest.room=="entry" else ""
	pending_action=""
	clear_screen()
	label(layout,"HARBOR / "+quest.room.to_upper(),26)
	label(layout,"Blue Guard vs. "+opponent,19)
	arena=Arena.new()
	arena.bout=bout
	arena.backdrop=QuestFloor.PLATE
	layout.add_child(arena)
	readout=label(layout,"",17)
	readout.custom_minimum_size.y=87
	controls=HBoxContainer.new()
	layout.add_child(controls)
	add_combat_buttons()
	label(layout,"Arrows: range · J Quick · K Heavy · G Guard\nChampion: evade the planted windup, then counter.",15)
	exit_button=button(layout,"Withdraw to Dojo",show_home.bind("Encounter not cleared. Resume at the last checkpoint."))
	update_bout()

func finish_quest_encounter() -> void:
	controls.hide()
	if bout.result=="Win":
		quest.win(bout.player.hp)
		var reward: int=quest.claim()
		if reward>0:
			if fighter_index==2: xp+=reward
			else: profile.set_value("Blue Guard","xp",int(profile.get_value("Blue Guard","xp",0))+reward)
		save_quest()
		bout.event="Room cleared · HP %s carried forward" % quest.health
		exit_button.text="Continue Quest" if not quest.complete else "Quest Results"
	else:
		bout.event="%s · checkpoint retained, no XP awarded" % bout.result
		exit_button.text="Retry from Checkpoint"
	for connection in exit_button.pressed.get_connections(): exit_button.pressed.disconnect(connection.callable)
	exit_button.pressed.connect(show_quest_room)
