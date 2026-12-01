extends SceneTree
## Visual review: drives the real screens in a window and saves screenshots to
## test-results/motion/. Run without --headless:
##   Godot_console.exe --path . --script tools/capture_motion.gd
const OUT = "res://test-results/motion/"
var main

func _initialize() -> void:
	call_deferred("run")

func shot(file: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + file + ".png"))

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(480, 854)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await wait(.3)
	for index in [0, 1, 3]:
		main.fighter_index = index
		main.show_home()
		for t in 3:
			await wait(.45)
			await shot("room_%s_%d" % [main.ROSTER[index].to_lower(), t])
	main.quest = load("res://quest_run.gd").new()
	main.quest_active = true
	main.show_quest_room()
	await wait(.4)
	await shot("quest_idle")
	var floor = main.quest_floor
	floor.touch = Vector2.RIGHT
	for t in 4:
		await wait(.11)
		await shot("quest_walk_%d" % t)
	floor.touch = Vector2.ZERO
	await wait(.5)
	floor.run_toggle = true
	floor.touch = Vector2.RIGHT
	for t in 6:
		await wait(.07)
		await shot("quest_run_%d" % t)
	floor.touch = Vector2.ZERO
	floor.run_toggle = false
	await wait(.08)
	await shot("quest_run_stop")
	await wait(.6)
	await shot("quest_near_enemy")
	print("quest feet ", floor.feet)
	for opponent in ["Office", "Panther"]:
		main.start_quest_bout(opponent)
		main.bout.cpu_delay = 9999
		await wait(.5)
		await shot("bout_%s_idle" % opponent.to_lower())
		main.bout.act(main.bout.cpu, "Heavy")
		await wait(.3)
		await shot("bout_%s_windup" % opponent.to_lower())
		await wait(.22)
		await shot("bout_%s_strike" % opponent.to_lower())
		main.bout.cpu.busy = 0
		main.bout.act(main.bout.cpu, "Step")
		await wait(.18)
		await shot("bout_%s_step" % opponent.to_lower())
		await wait(.5)
		main.bout.act(main.bout.player, "Quick")
		await wait(.3)
		await shot("bout_%s_player_quick" % opponent.to_lower())
	quit()
