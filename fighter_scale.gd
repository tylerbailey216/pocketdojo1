extends RefCounted
## One body scale for every fighter on every screen. Size is matched eye-line to
## soles (hairstyles differ too much for top-of-head matching). Blue Guard's
## registered movement drawings define the baseline: 346 source px at
## fighter_step.gd SCALE.
const BODY_HEIGHT := 346.0 * 220.0 / 480.0
## Per-fighter size multipliers. Everyone matches unless a value is set here.
const SIZE := {"Office": 1.0, "Panther": 1.0, "Blue Guard": 1.0, "Pink": 1.0}
## Eye-line and sole y (source pixels) of the single combat drawings in art/fighters.
const STILLS := {
	"Office": {"eye": 285.0, "sole": 1529.0},
	"Blue Guard": {"eye": 255.0, "sole": 1515.0},
	"Panther": {"eye": 262.0, "sole": 1512.0},
	"Pink": {"eye": 245.0, "sole": 1518.0},
}

## Rectangle for a drawing whose soles stand on `feet`. anchor_x is the source x
## placed over feet.x (defaults to the canvas center).
static func rect(fighter: String, canvas: Vector2, eye: float, sole: float, feet: Vector2, anchor_x := -1.0) -> Rect2:
	var k: float = BODY_HEIGHT * float(SIZE.get(fighter, 1.0)) / (sole - eye)
	var anchor := canvas.x * .5 if anchor_x < 0 else anchor_x
	return Rect2(Vector2(feet.x - anchor * k, feet.y - sole * k), canvas * k)

static func still_rect(fighter: String, texture: Texture2D, feet: Vector2) -> Rect2:
	var p: Dictionary = STILLS[fighter]
	return rect(fighter, Vector2(texture.get_size()), p.eye, p.sole, feet)

## On-screen eye-to-sole height of a still; used by checks.
static func eye_height(fighter: String, texture: Texture2D) -> float:
	var p: Dictionary = STILLS[fighter]
	return still_rect(fighter, texture, Vector2.ZERO).size.y * (p.sole - p.eye) / texture.get_height()
