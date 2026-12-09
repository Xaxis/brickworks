## A picture's place while it is drawn: a soft brick, two studs on a body,
## in the faint ink of what it stands in for (uxaudit5 item 8). The Steps
## list's step and part pictures and the booklet's step picture were empty
## boxes, or words cut to "Ste" in a small one, for seconds on a phone drawing
## in software; a shape reads as "a picture comes here" at any size. Square
## edges on the pixel grid, drawn without a box of its own (the theme's
## roles draw boxes: docs/APP_DESIGN_SYSTEM.md).
extends RefCounted

## Of the box's shorter side, how much the brick takes.
const FILLS := 0.56


## The brick drawn on [param canvas] in the middle of [param box], in [param ink].
static func draw(canvas: CanvasItem, box: Rect2, ink: Color) -> void:
	var side: float = roundf(minf(box.size.x, box.size.y) * FILLS)
	if side < 6.0:
		return
	var body_tall: float = roundf(side * 0.5)
	var stud_tall: float = maxf(1.0, roundf(side * 0.16))
	var stud_wide: float = roundf(side * 0.26)
	var corner: Vector2 = (box.get_center() - Vector2(side, body_tall + stud_tall) * 0.5).round()
	canvas.draw_rect(Rect2(corner + Vector2(0.0, stud_tall), Vector2(side, body_tall)), ink)
	# Standing on the body's top edge, never over it: see-through ink laid
	# twice drew a darker seam.
	for at: float in [0.17, 0.57]:
		canvas.draw_rect(Rect2(corner + Vector2(roundf(side * at), 0.0), Vector2(stud_wide, stud_tall)), ink)
