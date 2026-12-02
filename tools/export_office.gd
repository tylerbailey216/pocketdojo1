extends SceneTree
## Slice the reference-derived 2D sheet with one fixed scale and planted lead sole.
const MAGNIFICATION := 1.10
const OUT := "res://art/frames/office/"

func lead_sole(image: Image) -> Vector2:
	var bottom:=0
	for y in range(345,410):
		for x in range(200,265):
			if image.get_pixel(x,y).a>.85: bottom=maxi(bottom,y)
	var sum_x:=0.0
	var count:=0
	for y in range(bottom-2,bottom+1):
		for x in range(200,265):
			if image.get_pixel(x,y).a>.85:
				sum_x+=x
				count+=1
	assert(count>0,"Missing Office lead shoe")
	return Vector2(sum_x/count,bottom)

func _initialize() -> void:
	var sheet:=Image.load_from_file("res://source_art/office_motion_sheet_v2.png")
	assert(sheet.get_size()==Vector2i(1254,1254))
	sheet.convert(Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute(OUT)
	var base: Image
	var registration: Array=[]
	for pose in 12:
		var x0:=roundi((pose%4)*313.5)
		var x1:=roundi((pose%4+1)*313.5)
		var cell:=sheet.get_region(Rect2i(x0,(pose/4)*418,x1-x0,418))
		var sole:=lead_sole(cell)
		var offset: Vector2i=Vector2i((Vector2(290,480)-sole*MAGNIFICATION).round())
		cell.resize(roundi(cell.get_width()*MAGNIFICATION),roundi(cell.get_height()*MAGNIFICATION),Image.INTERPOLATE_LANCZOS)
		var canvas:=Image.create(384,512,false,Image.FORMAT_RGBA8)
		canvas.fill(Color.TRANSPARENT)
		canvas.blit_rect(cell,Rect2i(Vector2i.ZERO,cell.get_size()),offset)
		if pose==0: base=canvas.duplicate()
		# Hold exact hips/legs/shoes during idle; each upper-body pose is drawn.
		if pose in [1,2,3]: canvas.blit_rect(base,Rect2i(0,280,384,232),Vector2i(0,280))
		assert(canvas.save_png(OUT+"pose_%02d.png"%pose)==OK)
		registration.append({"pose":pose,"source_sole":[sole.x,sole.y],"offset":[offset.x,offset.y]})
	var manifest:={"canvas":[384,512],"eye_y":134,"sole_y":480,"anchor_x":192,"actions":{
		"idle":{"loop":true,"frames":[["pose_00.png",38],["pose_01.png",34],["pose_00.png",30],["pose_02.png",3],["pose_03.png",3],["pose_02.png",2],["pose_00.png",24]]},
		"quick":{"next":"idle","frames":[["pose_04.png",3],["pose_05.png",4],["pose_06.png",2],["pose_07.png",7],["pose_00.png",8]]},
		"hit":{"next":"idle","frames":[["pose_08.png",3],["pose_09.png",4],["pose_10.png",5],["pose_11.png",4]]}}}
	var file:=FileAccess.open(OUT+"animation.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest,"\t")+"\n")
	file=FileAccess.open("res://source_art/office_motion_registration_v1.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"scale":MAGNIFICATION,"poses":registration},"\t")+"\n")
	print("Exported 12 illustrated Office poses: idle/blink, quick and hit; fixed scale and lead sole")
	quit()
