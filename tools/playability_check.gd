extends SceneTree

const Bout = preload("res://bout.gd")
const TrainingDrill = preload("res://training_drill.gd")
const MotionStudy = preload("res://motion_study.gd")
var failures = 0

func check(ok: bool, description: String) -> void:
	print("PASS: " if ok else "FAIL: ", description)
	if not ok:
		failures += 1

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var b = Bout.new(1)
	b.cpu_delay = 9999
	b.act(b.player, "Step")
	check(b.gap == 2, "Step closes range")
	b.act(b.player, "Step")
	check(b.gap == 2, "Recovery prevents repeated movement")
	for i in 14: b.tick()
	b.act(b.player, "Heavy")
	for i in 26: b.tick()
	check(b.cpu.hp == 77, "Heavy lands at range two")
	b = Bout.new(1)
	b.cpu_delay = 9999
	b.gap = 1
	b.act(b.cpu, "Quick")
	b.act(b.player, "Guard")
	for i in 10: b.tick()
	check(b.player.hp == 100 and b.player.counter_window > 0, "Guard blocks and opens counter")
	b.act(b.player, "Quick")
	check(b.player.move == "Counter", "Quick becomes counter after block")
	for i in 8: b.tick()
	check(b.cpu.hp == 84, "Counter deals damage")
	for name in ["Office", "Panther", "Blue Guard", "Pink"]:
		for seed_value in 20:
			b = Bout.new(seed_value, name, "Pink")
			for tick_index in Bout.ROUND_TICKS:
				if b.player.busy == 0:
					b.act(b.player, "Step" if b.gap > 1 else "Quick")
				b.tick()
				if not b.result.is_empty(): break
			check(b.result in ["Win", "Loss", "Draw"] and b.player.hp >= 0 and b.cpu.hp >= 0, "%s seed %s completes" % [name, seed_value])
	b = Bout.new(1)
	b.cpu_delay = 9999
	for i in Bout.ROUND_TICKS: b.tick()
	check(b.result == "Draw", "Equal HP timeout draws")
	root.size = Vector2i(480, 854)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	await process_frame
	await process_frame
	check(main.layout.get_global_rect().end.y <= 854, "Home fits 480 x 854 viewport")
	main.xp = 10
	main.start_bout()
	await process_frame
	await process_frame
	check(main.controls.get_global_rect().end.x <= 480, "All combat buttons fit viewport width")
	check(main.exit_button.get_global_rect().end.y <= 854, "Leave Bout fits viewport height")
	check(main.arena != null and main.arena.bout == main.bout, "Arena follows the active simulation")
	var before: float = main.arena.elapsed
	main.arena._process(.1)
	check(main.arena.elapsed > before, "Arena presentation advances independently")
	main.bout.player.hp -= 10
	main.arena._process(.016)
	check(main.arena.hit_pulse[0] > 0 and main.arena.particles.size() == 12, "Damage triggers recoil and impact particles")
	for fighter_name in main.ROSTER:
		check(main.arena.SPRITES.has(fighter_name), "%s has a separate combat sprite" % fighter_name)
	var drill := TrainingDrill.new()
	check(not drill.act("Heavy") and drill.lesson == 0, "Lesson ignores out-of-order inputs")
	drill.act("Step")
	check(drill.distance == 2 and drill.lesson == 1, "Lesson Step closes range")
	drill.act("Back")
	check(drill.distance == 3 and drill.lesson == 2, "Lesson Back opens range")
	drill.act("Guard")
	check(drill.lesson == 3, "Guard advances to charging")
	for i in 3: drill.act("Build Strength")
	check(drill.charge == 75 and drill.lesson == 3, "Charge requires four deliberate taps")
	drill.act("Build Strength")
	check(drill.charge == 100 and drill.lesson == 4, "Full charge opens timing challenge")
	drill.act("Quick")
	check(not drill.success and not drill.boards_broken(), "Mistimed strike does not break boards")
	check(not drill.act("Heavy"), "Recovery prevents overlapping strikes")
	check(not drill.tick(.8) and not drill.completed, "Miss allows a free retry without completing")
	drill.clock = .45
	drill.act("Heavy")
	drill.tick(.39)
	check(not drill.boards_broken(), "Boards wait for strike contact")
	drill.tick(.02)
	check(drill.boards_broken(), "Successful strike breaks boards on contact")
	check(drill.tick(.4) and drill.completed, "Successful recovery completes lesson")
	check(absf(drill.cue()-.5) < .001, "Successful timing marker remains on the contact score")
	check(not drill.tick(1) and not drill.act("Quick"), "Completed lesson emits completion only once")
	main.energy = 3
	main.train()
	await process_frame
	await process_frame
	check(main.exit_button.get_global_rect().end.y <= 854, "Tutorial and exit fit portrait viewport")
	check(main.training_buttons["Step"].disabled == false and main.training_buttons["Quick"].disabled, "Tutorial highlights the current control")
	main.show_home()
	check(main.training == null, "Leaving lesson clears training state")
	var motion := MotionStudy.new()
	motion.time=.8
	check(motion.pose()==2,"Breathing uses a separate inhale drawing")
	motion.playing=false
	motion.manual_blink=0
	motion.tick(.08)
	check(motion.time==.8 and motion.blink()>.9,"Blink advances independently while body playback is paused")
	motion.step_now()
	check(motion.pose()==4 and motion.playing,"Step input immediately acknowledges with the load pose")
	motion.tick(.25)
	check(motion.pose()==5,"Lead boot lifts before its plant drawing")
	motion.tick(10)
	check(motion.time==5 and motion.pose()==11 and not motion.playing,"Study settles and stops at five seconds")
	# Source pixels are the registration contract. Godot's alpha-border fixup may
	# alter invisible RGB in imported textures, which is not physical foot drift.
	var lower: PackedByteArray = Image.load_from_file(ProjectSettings.globalize_path("res://art/movement_2d/pose_00.png")).get_region(Rect2i(0,280,384,232)).get_data()
	var fixed_boots := true
	for pose in [1,2,3]:
		fixed_boots = fixed_boots and lower == Image.load_from_file(ProjectSettings.globalize_path("res://art/movement_2d/pose_%02d.png"%pose)).get_region(Rect2i(0,280,384,232)).get_data()
	check(fixed_boots,"Breathing drawings preserve exact hips, legs and boot pixels")
	var registration = JSON.parse_string(FileAccess.get_file_as_string("res://source_art/blue_guard_movement_registration.json"))
	var rear_lock := true
	var lead_lock := true
	for pose in range(7):
		rear_lock = rear_lock and absf(registration.poses[pose].rear[0]-105)<1.5 and absf(registration.poses[pose].rear[1]-480)<1.5
	for pose in range(7,12):
		lead_lock = lead_lock and absf(registration.poses[pose].lead[0]-registration.poses[6].lead[0])<1.5 and absf(registration.poses[pose].lead[1]-registration.poses[6].lead[1])<1.5
	check(rear_lock and lead_lock,"Weight-bearing boot anchors remain within 1.5 source pixels across steps")
	main.show_motion_study()
	await process_frame
	await process_frame
	check(main.exit_button.get_global_rect().end.y <= 854,"Motion Lab and controls fit the portrait viewport")
	main.show_home()
	check(main.motion_study==null,"Leaving Motion Lab stops playback")
	print("Playability checks finished; failures: ", failures)
	quit(1 if failures else 0)
