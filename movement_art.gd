extends RefCounted
## Shared 2D drawing playback; no sprite stretching, bobbing or root tween.
const Motion = preload("res://motion_study.gd")
const NEAR_EYE = [Vector2(203,134),Vector2(203,132),Vector2(204,128),Vector2(203,134),Vector2(203,137),Vector2(204,136),Vector2(209,138),Vector2(208,136),Vector2(208,138),Vector2(211,136),Vector2(214,136),Vector2(215,137)]
const FAR_EYE = [Vector2(226,139),Vector2(226,139),Vector2(226,135),Vector2(226,140),Vector2(225,144),Vector2(226,141),Vector2(232,145),Vector2(230,144),Vector2(231,146),Vector2(234,144),Vector2(238,142),Vector2(238,143)]
var frames: Array[Texture2D] = []
var skin: Array[Color] = []

func _init() -> void:
	for pose in 12:
		var texture: Texture2D = load("res://art/movement_2d/pose_%02d.png" % pose)
		frames.append(texture)
		var point: Vector2 = NEAR_EYE[pose]+Vector2(4,16)
		skin.append(texture.get_image().get_pixel(int(point.x),int(point.y)))

func draw_pose(canvas: CanvasItem, pose: int, rect: Rect2, blink := 0.0, tint := Color.WHITE) -> void:
	canvas.draw_texture_rect(frames[pose],rect,false,tint)
	draw_lids(canvas,pose,rect,blink)

func draw_lids(canvas: CanvasItem, pose: int, rect: Rect2, blink: float) -> void:
	if blink <= .01: return
	var factor := rect.size/Vector2(384,512)
	for far in [false,true]:
		var eye: Vector2 = FAR_EYE[pose] if far else NEAR_EYE[pose]
		var origin := eye-Vector2(2,3)
		var width := 10.0 if far else 17.0
		var height := 15.0
		var depth := height*blink
		var points := PackedVector2Array([
			origin+Vector2(-1,-1),origin+Vector2(width+1,-1),
			origin+Vector2(width+1,depth+2),origin+Vector2(width*.55,depth+3),origin+Vector2(-1,depth+1)])
		for i in points.size(): points[i]=rect.position+points[i]*factor
		canvas.draw_colored_polygon(points,skin[pose])
		var lash := PackedVector2Array([origin+Vector2(1,depth-1),origin+Vector2(width*.55,depth+2),origin+Vector2(width,depth)])
		for i in lash.size(): lash[i]=rect.position+lash[i]*factor
		canvas.draw_polyline(lash,Color("211726"),maxf(.7,factor.x*1.3),true)
