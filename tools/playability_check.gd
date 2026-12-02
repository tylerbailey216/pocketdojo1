extends SceneTree

const Bout = preload("res://bout.gd")
const TrainingDrill = preload("res://training_drill.gd")
const MotionStudy = preload("res://motion_study.gd")
const FighterStep = preload("res://fighter_step.gd")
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
	for i in Bout.STEP_TICKS: b.tick()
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
	var walking_bout = Bout.new(7,"Blue Guard","Pink")
	walking_bout.cpu_delay=9999
	var walker := FighterStep.new(150.0,1.0)
	var rear_pin := walker.rear_world()
	var front_pin := 0.0
	var front_set := false
	var planted := true
	walking_bout.act(walking_bout.player,"Step")
	walker.sync(walking_bout.player,Bout.STEP_TICKS)
	check(walker.pose==4 and walker.active,"Combat Step immediately shows a load drawing")
	for tick_index in Bout.STEP_TICKS:
		walking_bout.tick()
		walker.sync(walking_bout.player,Bout.STEP_TICKS)
		if walker.pose <= 6:
			planted=planted and absf(walker.rear_world()-rear_pin)<.001
		else:
			if not front_set:
				front_pin=walker.lead_world()
				front_set=true
			planted=planted and absf(walker.lead_world()-front_pin)<.001
	check(planted and front_set,"Combat shuffle locks rear support, then the planted lead boot")
	check(walker.center()>150 and not walker.active and walking_bout.player.busy==0,"Forward drawing travel completes with simulation recovery")
	walking_bout.act(walking_bout.player,"Back")
	walker.sync(walking_bout.player,Bout.STEP_TICKS)
	for i in 4: walking_bout.tick()
	walker.sync(walking_bout.player,Bout.STEP_TICKS)
	check(walker.pose==9 and absf(walker.lead_world()-front_pin)<.001,"Back lifts the rear boot first with the lead boot planted")
	for i in Bout.STEP_TICKS-4: walking_bout.tick()
	walker.sync(walking_bout.player,Bout.STEP_TICKS)
	check(absf(walker.center()-150)<.001,"Forward and Back return to the initial stance position")
	walking_bout.gap=1
	var old_id: int=walking_bout.player.step_id
	walking_bout.act(walking_bout.player,"Step")
	check(walking_bout.player.step_id==old_id and walking_bout.player.busy==0,"Blocked Step at minimum range does not animate phantom travel")
	var mirrored := FighterStep.new(300.0,-1.0)
	walking_bout.gap=3
	walking_bout.act(walking_bout.player,"Step")
	for i in Bout.STEP_TICKS:
		walking_bout.tick()
		mirrored.sync(walking_bout.player,Bout.STEP_TICKS)
	check(mirrored.center()<300,"Mirrored Blue Guard advances toward a left-side opponent")
	var arena_test = load("res://arena.gd").new()
	arena_test.bout=Bout.new(12,"Blue Guard","Pink")
	arena_test.bout.cpu_delay=9999
	arena_test.size=Vector2(444,345)
	root.add_child(arena_test)
	arena_test.set_process(false)
	var rival_x: float=arena_test.positions[1]
	arena_test.bout.act(arena_test.bout.player,"Step")
	for i in Bout.STEP_TICKS:
		arena_test.bout.tick()
		arena_test._process(0)
	check(arena_test.positions[1]==rival_x,"One fighter's Step leaves the stationary rival's world position unchanged")
	arena_test.queue_free()
	var anchors_match := true
	for pose in 12:
		anchors_match = anchors_match and absf(FighterStep.REAR[pose]-registration.poses[pose].rear[0])<.001 and absf(FighterStep.LEAD[pose]-registration.poses[pose].lead[0])<.001
	check(anchors_match,"Combat foot anchors match the exported 2D artwork registration")
	var Quest=load("res://quest_run.gd")
	var q=Quest.new()
	check(not q.travel("junction"),"Quest sentry locks the entry exit")
	q.win(62)
	check(q.travel("junction") and q.health==62,"Quest carries encounter health into the junction")
	check(not q.travel("boss"),"Quest rejects travel through a missing doorway")
	check(q.travel("loading") and q.route=="loading","Quest records the optional loading route")
	check(not q.recover(),"Recovery remains locked during the loading encounter")
	q.win(49)
	check(q.recover() and q.health==84 and not q.recover(),"Loading recovery adds 35 HP exactly once")
	var resumed=Quest.new()
	resumed.restore(q.snapshot())
	check(resumed.room=="loading" and resumed.pickup and resumed.health==84 and resumed.enemy().is_empty(),"Quest checkpoint restores room, health, enemies and pickup")
	check(resumed.travel("boss"),"Cleared loading bay rejoins the boss route")
	resumed.win(33)
	check(resumed.claim()==40 and resumed.claim()==0,"Quest victory pays once")
	q=Quest.new()
	q.win(80)
	q.travel("junction")
	q.travel("service")
	check(q.travel("boss") and q.route=="service" and not q.pickup,"Short service route reaches boss without recovery")
	var boss=Bout.new(23,"Blue Guard","Panther")
	boss.quest_role="champion"
	boss.gap=2
	boss.cpu_delay=1
	boss.tick()
	check(boss.cpu.windup==54 and boss.cpu.busy==109,"Quest champion has a readable planted heavy and long recovery")
	main.quest=q
	main.quest_active=true
	main.show_quest_room()
	await process_frame
	await process_frame
	check(main.layout.get_global_rect().end.y<=854,"Quest floor and touch controls fit portrait viewport")
	check(main.quest_floor!=null,"Quest reuses the supplied warehouse and existing 2D drawing renderer")
	var floor_test=main.quest_floor
	floor_test.set_physics_process(false)
	floor_test.feet=Vector2(360,540)
	floor_test.touch=Vector2.UP
	for i in 4: floor_test._physics_process(.4)
	check(floor_test.feet.y>=525,"Quest crate blocks walking through its collision footprint")
	var doors_clear:=true
	for destination in [Vector2(220,410),Vector2(440,410),Vector2(660,410)]:
		for obstacle in floor_test.obstacles:
			doors_clear=doors_clear and not obstacle.grow(38).has_point(destination)
	check(doors_clear,"Quest doorway triggers remain clear of crate collision")
	var Scale=load("res://fighter_scale.gd")
	var same_size:=absf((480.0-134.0)*FighterStep.SCALE-Scale.BODY_HEIGHT)<.01
	for fighter_name in main.ROSTER:
		same_size=same_size and absf(Scale.eye_height(fighter_name,load("res://arena.gd").SPRITES[fighter_name])-Scale.BODY_HEIGHT)<.5
	check(same_size,"Every fighter shares Blue Guard's eye-to-sole body height")
	var FramePlayer=load("res://frame_player.gd")
	var manifest:={"canvas":[384,512],"eye_y":134,"sole_y":480,"actions":{
		"idle":{"loop":true,"frames":[["res://art/movement_2d/pose_00.png",4],["res://art/movement_2d/pose_01.png",6]]},
		"quick":{"next":"idle","frames":[["res://art/movement_2d/pose_04.png",3],["res://art/movement_2d/pose_05.png",2]]}}}
	DirAccess.make_dir_recursive_absolute("user://frame_check")
	var manifest_file:=FileAccess.open("user://frame_check/animation.json",FileAccess.WRITE)
	manifest_file.store_string(JSON.stringify(manifest))
	manifest_file.close()
	var drawn=FramePlayer.new("Blue Guard","user://frame_check/")
	drawn.play("idle")
	var first: Texture2D=drawn.frame()
	drawn.tick(3.0/60)
	var held: bool=drawn.frame()==first
	drawn.tick(1.5/60)
	var advanced: bool=drawn.frame()!=first
	drawn.tick(6.0/60)
	check(held and advanced and drawn.frame()==first,"Drawn frames hold for their tick counts, then loop")
	drawn.play("quick")
	drawn.tick(5.5/60)
	check(drawn.action=="idle","A finished one-shot drawn action hands back to idle")
	check(absf(drawn.rect(Vector2.ZERO).size.y*(480-134)/512.0-Scale.BODY_HEIGHT)<.01,"Drawn frame sets use the shared body height")
	var missing=FramePlayer.new("Nobody")
	check(not missing.play("idle") and missing.frame()==null,"Fighters without drawn frames fall back to their still drawing")
	floor_test.obstacles.clear()
	floor_test.feet=Vector2(150,600)
	floor_test.touch=Vector2.RIGHT
	for i in 60: floor_test._physics_process(1.0/60)
	var walked: float=floor_test.feet.x-150
	floor_test.touch=Vector2.ZERO
	for i in 30: floor_test._physics_process(1.0/60)
	floor_test.feet=Vector2(150,600)
	floor_test.run_toggle=true
	floor_test.touch=Vector2.RIGHT
	for i in 60: floor_test._physics_process(1.0/60)
	var sprinted: float=floor_test.feet.x-150
	check(walked>25 and sprinted>walked*4 and floor_test.running,"Quest run covers ground several times faster than the planted walk")
	floor_test.touch=Vector2.ZERO
	floor_test._physics_process(1.0/60)
	check(not floor_test.running and floor_test.settled_pose==11,"Releasing run settles into the stance drawing")
	var blink_inspection=MotionStudy.new()
	blink_inspection.inspect_blink=true
	blink_inspection.tick(.8)
	check(blink_inspection.blink()==1,"Motion Lab can hold closed eyelids for visual inspection")
	blink_inspection.inspect_blink=false
	check(blink_inspection.blink()<1,"Releasing blink inspection returns to the independent blink clock")
	main.show_home()
	var office_frames=FramePlayer.new("Office")
	check(office_frames.has("idle") and office_frames.has("quick") and office_frames.has("hit"),"Office loads real illustrated idle, quick and hit actions")
	office_frames.sample_ticks("quick",6)
	var driving: bool=office_frames.index==1
	office_frames.sample_ticks("quick",7)
	check(driving and office_frames.index==2,"Office drive precedes contact on the existing seven-tick Quick")
	var office_arena=load("res://arena.gd").new()
	office_arena.bout=Bout.new(12,"Blue Guard","Office")
	office_arena.bout.cpu.hp=75
	office_arena.bout.cpu_delay=99999
	office_arena.bout.gap=1
	office_arena.size=Vector2(444,345)
	root.add_child(office_arena)
	office_arena.set_process(false)
	office_arena._process(0)
	check(office_arena.players[1].action=="idle" and office_arena.hit_pulse[1]==0,"Lower quest starting HP does not trigger a false hit reaction")
	office_arena.bout.act(office_arena.bout.cpu,"Quick")
	for i in 7:
		office_arena.bout.tick()
		office_arena._process(1.0/60)
	check(office_arena.bout.player.hp==92 and office_arena.players[1].index==2,"Office punch drawing and damage land on the same simulation tick")
	office_arena.bout.cpu.hp-=8
	office_arena._process(1.0/60)
	check(office_arena.players[1].action=="hit","Damage switches Office to her drawn hit reaction")
	office_arena.queue_free()
	print("Playability checks finished; failures: ", failures)
	quit(1 if failures else 0)
