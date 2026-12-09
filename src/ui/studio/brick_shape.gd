## A picture's place while it is drawn: a soft brick, two studs on a body,
## in the faint ink of what it stands in for (uxaudit5 item 8). The Steps
## list's step and part pictures and the booklet's step picture were empty
## boxes, or words cut to "Ste" in a small one, for seconds on a phone drawing
## in software; a shape reads as "a picture comes here" at any size.
extends RefCounted

## Of the box's shorter side, how much the brick takes.
const FILLS := 0.56


## The brick drawn on [param canvas] in the middle of [param box], in [param ink].
static func draw(canvas: CanvasItem, box: Rect2, ink: Color) -> void:
	var side: float = minf(box.size.x, box.size.y) * FILLS
	if side < 6.0:
		return
	var body_tall: float = side * 0.5
	var stud_tall: float = side * 0.16
	var whole := Rect2(box.get_center() - Vector2(side, body_tall + stud_tall) * 0.5,
		Vector2(side, body_tall + stud_tall))
	var body := Rect2(whole.position + Vector2(0.0, stud_tall), Vector2(side, body_tall))
	var face := StyleBoxFlat.new()
	face.bg_color = ink
	face.anti_aliasing = true
	face.set_corner_radius_all(roundi(maxf(1.0, side * 0.08)))
	canvas.draw_style_box(face, body)
	var stud_wide: float = side * 0.26
	# Rounded on top alone, standing on the body's top edge: see-through ink
	# laid twice where they overlapped drew a darker seam.
	face.set_corner_radius_all(0)
	face.corner_radius_top_left = roundi(maxf(1.0, stud_tall * 0.35))
	face.corner_radius_top_right = face.corner_radius_top_left
	for at: float in [0.17, 0.57]:
		canvas.draw_style_box(face, Rect2(whole.position + Vector2(side * at, 0.0),
			Vector2(stud_wide, stud_tall)))
