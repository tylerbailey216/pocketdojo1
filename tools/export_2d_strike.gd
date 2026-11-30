extends SceneTree
## Slice the approved-style 2D sheet; no 3D character rendering or image warping.

const FRAME_POSES = [0, 1, 1, 2, 2, 2, 3, 3, 4, 4, 5, 5, 5, 3, 1, 0]
const POSE_NAMES = ["ready", "anticipation", "overhead", "descending", "contact", "follow_through"]

func _initialize() -> void:
	var sheet := Image.load_from_file("res://source_art/blue_guard_2d_strike_sheet.png")
	if sheet == null or sheet.get_size() != Vector2i(1254, 1254):
		push_error("Expected the reviewed 1254 x 1254 RGBA pose sheet")
		quit(1)
		return
	sheet.convert(Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute("res://art/training_2d")
	var poses: Array[Image] = []
	for pose in 6:
		var cell := sheet.get_region(Rect2i((pose % 3)*418, (pose/3)*627, 418, 627))
		cell.resize(314, 470, Image.INTERPOLATE_LANCZOS)
		var canvas := Image.create(384, 512, false, Image.FORMAT_RGBA8)
		canvas.fill(Color.TRANSPARENT)
		# The source sheet's boot baselines differ by seven pixels between rows.
		canvas.blit_rect(cell, Rect2i(0, 0, 314, 470), Vector2i(35, 23 if pose < 3 else 29))
		poses.append(canvas)
	for frame in FRAME_POSES.size():
		var error := poses[FRAME_POSES[frame]].save_png("res://art/training_2d/strike_%04d.png" % frame)
		if error != OK:
			push_error("Failed to export 2D strike frame")
			quit(1)
			return
	var manifest := {"pipeline": "2d_drawn_keyposes", "sheet": "blue_guard_2d_strike_sheet.png", "poses": POSE_NAMES, "frame_poses": FRAME_POSES, "contact_frame": 8, "size": [384, 512]}
	var file := FileAccess.open("res://source_art/blue_guard_2d_animation.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "\t") + "\n")
	print("Exported 16 timeline frames from 6 illustrated key poses; contact at frame 8")
	quit()
