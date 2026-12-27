## A line of the strip above the model, or of the bell's list, laid out one
## way (themefaces, the lead 12-09): its words, then its buttons as one row at
## the right.
##
## The row stands beside the words, level with their first line, wherever it
## takes no more than half the line: the words wrap in the room left of it
## (the bell's Open stays at the right of "You reached Designer · 3 models,
## level 2 of 6" at 320 as at 1280; backpolish: a long line dropped Open onto
## a line of its own while a short one kept it beside). A row wider than
## that, where the words do not fit beside it on one line, stands under them
## at the right; a row wider than the card stands one button under another,
## each the card's width. The row moves as a whole, so a button is never left
## on a line of its own ("Keep as is", "Got it" under the rest), and nothing
## is ever wider than the card: each line of the strip is one width (Main's
## strip sets it), a phone's included.
##
## The first child is the words (a Label, wrapping); every other child is a
## button or a link of the row, in order. Its room between them is the
## theme's ButtonRow separation.
class_name NoticeRows
extends Container

## Room between the words and the row, and between the buttons: the
## theme's ButtonRow room (BwTokens s2).
const GAP := 8.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_sort()
	elif what == NOTIFICATION_RESIZED:
		update_minimum_size()


func _words() -> Label:
	return get_child(0) as Label if get_child_count() > 0 else null


func _actions() -> Array[Control]:
	var out: Array[Control] = []
	for n: int in range(1, get_child_count()):
		var one := get_child(n) as Control
		if one != null and one.visible:
			out.append(one)
	return out


func _row_wide(actions: Array[Control]) -> float:
	var wide: float = 0.0
	for one: Control in actions:
		wide += one.get_combined_minimum_size().x
	return wide + GAP * maxf(actions.size() - 1, 0)


func _row_tall(actions: Array[Control]) -> float:
	var tall: float = 0.0
	for one: Control in actions:
		tall = maxf(tall, one.get_combined_minimum_size().y)
	return tall


## The words' height at [param wide] units across, wrapped as the label wraps.
func _words_tall(wide: float) -> float:
	var words: Label = _words()
	if words == null or not words.visible or words.text.is_empty():
		return 0.0
	var font: Font = words.get_theme_font(&"font")
	var font_size: int = words.get_theme_font_size(&"font_size")
	var box: StyleBox = words.get_theme_stylebox(&"normal")
	var room: Vector2 = box.get_minimum_size() if box != null else Vector2.ZERO
	var raw: float = font.get_multiline_string_size(words.atr(words.text), HORIZONTAL_ALIGNMENT_LEFT,
		maxf(wide - room.x, 1.0), font_size).y
	var line: float = font.get_height(font_size)
	var lines: int = maxi(1, roundi(raw / maxf(line, 1.0)))
	var spacing: float = float(words.get_theme_constant(&"line_spacing"))
	# A pixel or two to spare: the label shapes its lines itself.
	return ceilf(lines * line + (lines - 1) * spacing + room.y) + 2.0


## The words' width on one line.
func _words_wide() -> float:
	var words: Label = _words()
	if words == null or not words.visible or words.text.is_empty():
		return 0.0
	var font: Font = words.get_theme_font(&"font")
	var box: StyleBox = words.get_theme_stylebox(&"normal")
	return ceilf(font.get_string_size(words.atr(words.text), HORIZONTAL_ALIGNMENT_LEFT, -1,
		words.get_theme_font_size(&"font_size")).x + (box.get_minimum_size().x if box != null else 0.0)) + 2.0


## How it is laid at [param wide]: "line" (words and row side by side, the
## words wrapped in what the row leaves), "under" (the row under the words)
## or "stack" (each button under the last).
func how(wide: float) -> String:
	var actions: Array[Control] = _actions()
	var row: float = _row_wide(actions)
	if actions.is_empty() or _words_wide() + GAP + row <= wide or row + GAP <= wide * 0.5:
		return "line"
	return "under" if row <= wide else "stack"


## Where the words and the row stand in "line", at [param wide]: [words'
## top, row's top, height], the row's middle level with the first line's.
func _beside(wide: float, actions: Array[Control]) -> Array:
	var row_tall: float = _row_tall(actions)
	var words_tall: float = _words_tall(wide - _row_wide(actions) - (GAP if not actions.is_empty() else 0.0))
	var middle: float = _first_middle()
	var words_top: float = maxf(0.0, row_tall * 0.5 - middle)
	var row_top: float = maxf(0.0, middle - row_tall * 0.5) if words_tall > 0.0 else 0.0
	return [words_top, row_top, maxf(words_top + words_tall, row_top + row_tall)]


## The middle of the words' first line, from the words' top.
func _first_middle() -> float:
	var words: Label = _words()
	if words == null or not words.visible or words.text.is_empty():
		return 0.0
	var font: Font = words.get_theme_font(&"font")
	var box: StyleBox = words.get_theme_stylebox(&"normal")
	return (box.get_margin(SIDE_TOP) if box != null else 0.0) + font.get_height(words.get_theme_font_size(&"font_size")) * 0.5


func _get_minimum_size() -> Vector2:
	var actions: Array[Control] = _actions()
	var least: float = 0.0
	for one: Control in actions:
		least = maxf(least, one.get_combined_minimum_size().x)
	var wide: float = size.x if size.x > 0.0 else _words_wide() + GAP + _row_wide(actions)
	wide = maxf(wide, least)
	return Vector2(least, _tall_at(wide, actions))


func _tall_at(wide: float, actions: Array[Control]) -> float:
	var row: float = _row_tall(actions)
	match how(wide):
		"line":
			return float(_beside(wide, actions)[2])
		"under":
			var words: float = _words_tall(wide)
			return words + (GAP if words > 0.0 else 0.0) + row
		_:
			var words: float = _words_tall(wide)
			var tall: float = words
			for one: Control in actions:
				tall += (GAP if tall > 0.0 else 0.0) + one.get_combined_minimum_size().y
			return tall


func _sort() -> void:
	var wide: float = size.x
	var actions: Array[Control] = _actions()
	var words: Label = _words()
	var row_wide: float = _row_wide(actions)
	var row_tall: float = _row_tall(actions)
	match how(wide):
		"line":
			var words_wide: float = wide - row_wide - (GAP if not actions.is_empty() else 0.0)
			var at: Array = _beside(wide, actions)
			if words != null:
				fit_child_in_rect(words, Rect2(0, float(at[0]), words_wide, _words_tall(words_wide)))
			_lay_row(actions, wide - row_wide, float(at[1]), row_tall)
		"under":
			var words_tall: float = _words_tall(wide)
			if words != null:
				fit_child_in_rect(words, Rect2(0, 0, wide, words_tall))
			_lay_row(actions, wide - row_wide, words_tall + (GAP if words_tall > 0.0 else 0.0), row_tall)
		_:
			var y: float = _words_tall(wide)
			if words != null:
				fit_child_in_rect(words, Rect2(0, 0, wide, y))
			for one: Control in actions:
				var tall: float = one.get_combined_minimum_size().y
				y += GAP if y > 0.0 else 0.0
				fit_child_in_rect(one, Rect2(0, y, wide, tall))
				y += tall


func _lay_row(actions: Array[Control], x: float, y: float, tall: float) -> void:
	for one: Control in actions:
		var own: Vector2 = one.get_combined_minimum_size()
		fit_child_in_rect(one, Rect2(x, y + (tall - own.y) * 0.5, own.x, own.y))
		x += own.x + GAP
