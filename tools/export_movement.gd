extends SceneTree
## Native atlas slicing and registration. No whole-body deformation.
const SCALE := 1.14

func sole(image: Image, right_boot: bool) -> Vector2:
	var start_x := int(image.get_width()*.50) if right_boot else 0
	var end_x := image.get_width() if right_boot else int(image.get_width()*.47)
	var bottom := 0
	for y in range(int(image.get_height()*.78), image.get_height()):
		for x in range(start_x, end_x):
			if image.get_pixel(x,y).a > .8: bottom = maxi(bottom,y)
	var sum_x := 0.0
	var count := 0
	for y in range(maxi(0,bottom-2),bottom+1):
		for x in range(start_x,end_x):
			if image.get_pixel(x,y).a > .8:
				sum_x += x
				count += 1
	assert(count > 0, "Missing support boot")
	return Vector2(sum_x/maxi(1,count),bottom)

func _initialize() -> void:
	var sheet := Image.load_from_file("res://source_art/blue_guard_movement_sheet.png")
	assert(sheet != null and sheet.get_size() == Vector2i(1254,1254))
	sheet.convert(Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute("res://art/movement_2d")
	var lead_lock := Vector2.ZERO
	var base: Image
	var records: Array = []
	for pose in 12:
		var col := pose % 4
		var row := pose / 4
		var left := roundi(col*1254.0/4)
		var right := roundi((col+1)*1254.0/4)
		var cell := sheet.get_region(Rect2i(left, int(row)*418, right-left,418))
		var rear := sole(cell,false)*SCALE
		var lead := sole(cell,true)*SCALE
		var offset := Vector2(105,480)-rear if pose <= 6 else lead_lock-lead
		if pose == 6: lead_lock = lead+offset
		cell.resize(roundi(cell.get_width()*SCALE),roundi(cell.get_height()*SCALE),Image.INTERPOLATE_LANCZOS)
		var canvas := Image.create(384,512,false,Image.FORMAT_RGBA8)
		canvas.fill(Color.TRANSPARENT)
		canvas.blit_rect(cell,Rect2i(Vector2i.ZERO,cell.get_size()),Vector2i(offset.round()))
		if pose == 0: base=canvas.duplicate()
		# Breathing affects drawn upper-body poses only. Reuse the exact planted
		# hips/legs/boots so generation drift cannot create idle skating.
		if pose in [1,2,3]:
			canvas.blit_rect(base,Rect2i(0,280,384,232),Vector2i(0,280))
		assert(canvas.save_png("res://art/movement_2d/pose_%02d.png" % pose) == OK)
		if pose == 0:
			var detail := canvas.get_region(Rect2i(175,110,80,60))
			detail.resize(640,480,Image.INTERPOLATE_NEAREST)
			detail.save_png("res://.cache/movement_face_detail.png")
		records.append({"pose":pose,"rear":[(rear+offset.round()).x,(rear+offset.round()).y],"lead":[(lead+offset.round()).x,(lead+offset.round()).y],"offset":[offset.round().x,offset.round().y],"support":"rear" if pose<=6 else "lead"})
	var file := FileAccess.open("res://source_art/blue_guard_movement_registration.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"scale":SCALE,"size":[384,512],"poses":records},"\t")+"\n")
	print("Exported twelve 2D movement drawings; fixed rear/lead support anchors and constant scale")
	quit()
