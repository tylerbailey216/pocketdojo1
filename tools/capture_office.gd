extends SceneTree
## Render the real Quest and combat views without writing a fighter save.
var main
const OUT="res://test-results/office/"

func _initialize() -> void:
	call_deferred("run")

func shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT+name+".png"))

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size=Vector2i(480,854)
	main=load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	main.quest=load("res://quest_run.gd").new()
	main.quest_active=true
	main.show_quest_room()
	await create_timer(.2).timeout
	main.quest_floor.set_physics_process(false)
	main.quest_floor.enemy_frames.sample_ticks("idle",0)
	await shot("quest_guard")
	main.quest_floor.enemy_frames.sample_ticks("idle",39)
	await shot("quest_inhale")
	main.quest_floor.enemy_frames.sample_ticks("idle",106)
	await shot("quest_blink")
	main.start_quest_bout("Office")
	await process_frame
	await process_frame
	main.arena.set_process(false)
	main.bout.cpu_delay=99999
	main.bout.gap=1
	main.bout.act(main.bout.cpu,"Quick")
	main.arena._process(0)
	await shot("quick_load")
	for i in 3:
		main.bout.tick()
		main.arena._process(1.0/60)
	await shot("quick_drive")
	for i in 4:
		main.bout.tick()
		main.arena._process(1.0/60)
	await shot("quick_contact")
	for i in 7:
		main.bout.tick()
		main.arena._process(1.0/60)
	await shot("quick_recover")
	main.bout.cpu.hp-=8
	main.arena._process(1.0/60)
	await shot("hit_impact")
	main.arena._process(4.0/60)
	await shot("hit_recoil")
	quit()
