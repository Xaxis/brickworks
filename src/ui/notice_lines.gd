## The lines of the strip above the model (Main's notices), one under
## another: each as wide as the strip's room, [constant WIDE] at most and
## centred there, and none of it ever what holds the strip wide.
##
## The lines were a VBoxContainer given the strip's width as its least
## width, measured from the strip's own size. The strip's size was then that
## width and more, so the width never came down: on a tablet the strip keeps
## clear of the panel lying over the model by its margins (PhoneShell's
## _lay_beside), and with 600 units of lines and a panel's margin it held
## the model's column, the busy line under it, and the layout past a 1024
## tablet's right edge, the browser's warning's Got it and Cancel with them
## (phone390, dialogs_1024 after Save: 20 FAIL). Here the least width is the
## widest line's own; the room is whatever the strip is given.
##
## A line that fills (the strip's lines do) takes the room; one that shrinks
## stands at its own width, where its flags say.
class_name NoticeLines
extends Container

## The widest a line is: a card a person reads at a glance, not a tablet's
## whole width.
const WIDE := 600.0
## Room between the lines.
const GAP := 4.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_sort()


func _lines() -> Array[Control]:
	var out: Array[Control] = []
	for child: Node in get_children():
		var line := child as Control
		if line != null and line.visible and not line.top_level:
			out.append(line)
	return out


## The width the lines are laid in: the room, at most [constant WIDE].
func band() -> float:
	return minf(size.x, WIDE)


func _get_minimum_size() -> Vector2:
	var lines: Array[Control] = _lines()
	var least: float = 0.0
	var tall: float = 0.0
	for line: Control in lines:
		var own: Vector2 = line.get_combined_minimum_size()
		least = maxf(least, own.x)
		tall += own.y
	return Vector2(least, tall + GAP * maxf(lines.size() - 1, 0))


func _sort() -> void:
	var band_wide: float = band()
	var left: float = (size.x - band_wide) * 0.5
	var y: float = 0.0
	for line: Control in _lines():
		var own: Vector2 = line.get_combined_minimum_size()
		var flags: int = line.size_flags_horizontal
		var wide: float = band_wide
		var x: float = left
		if not flags & Control.SIZE_FILL:
			wide = minf(own.x, band_wide)
			if flags & Control.SIZE_SHRINK_CENTER:
				x = left + (band_wide - wide) * 0.5
			elif flags & Control.SIZE_SHRINK_END:
				x = left + band_wide - wide
		# Never under its own least: then from the left, inside the room.
		wide = maxf(wide, own.x)
		x = clampf(x, 0.0, maxf(size.x - wide, 0.0))
		fit_child_in_rect(line, Rect2(x, y, wide, own.y))
		y += own.y + GAP
