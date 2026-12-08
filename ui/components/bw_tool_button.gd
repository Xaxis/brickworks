## A tool's button: its picture over its word, laid out by itself (lookrules2,
## 12-07; the owner: "minute spacing between tops and bottoms of buttons").
## The engine's Button puts a picture set at its top against the face's top
## margin and its words against the foot, and gives the gap between whatever
## the height leaves: the tool bar's words sat 2 px over its foot and 11 under
## their picture, the phone dock's Rotate 3 px from its top and 35 from its
## foot. Here the picture's square and the word's capitals are one block,
## centred in the face with as much room above the square as below the word,
## a grid step (BwTokens.SPACE s1) between them, at any height and density.
##
## The picture's square, not its ink (lookrules3): each icon is drawn in a
## square of one size with its own room round its strokes, and a block made
## of the ink put Move's word a pixel or two under Select's along the bar.
## Every tool of a row is one height with one square, so every word stands
## on one line and every picture in one row of squares, as on a CAD tool bar.
##
##   var tool := BwToolButton.new()
##   tool.theme_type_variation = &"FrameTool"
##   tool.picture = StudioLook.icon("move", 18.0, self)
##   tool.word = "Move"          # "" for the picture alone, in the middle
##   tool.lay = BwToolButton.Lay.BESIDE   # the word beside it (a rail on its side)
##
## The Button's own [member Button.text] and [member Button.icon] stay empty:
## the face (normal, hover, pressed, disabled, focus) is the theme role's as
## any button's, and the word and picture take that role's colours for the
## state. A screen reader hears [member Control.accessibility_name], which a
## caller sets to the word; [member Control.tooltip_text] says it where the
## word is not shown.
class_name BwToolButton
extends Button

enum Lay { OVER, BESIDE }

## Inter's capital, of its em (OS/2 sCapHeight 1490 of 2048): the ink the eye
## centres a word by.
const CAP := 1490.0 / 2048.0

## The word, said in the language shown (as a Button's own text is); "" for
## the picture alone.
var word: String = "":
	set(value):
		if word == value:
			return
		word = value
		_line = null
		queue_redraw()
## The picture; null for the word alone.
var picture: Texture2D = null:
	set(value):
		if picture == value:
			return
		picture = value
		queue_redraw()
## The word under the picture, or beside it on one centre line.
var lay: Lay = Lay.OVER:
	set(value):
		lay = value
		queue_redraw()
## Room between the picture's ink and the word's, in units: a grid step.
var gap: float = float(BwTokens.SPACE["s1"])

var _line: TextLine = null
var _line_key: String = ""


## The words [param button] shows: a tool's word, or any button's text, for a
## check or a screen's audit that reads what is written on it.
static func words_of(button: Button) -> String:
	return (button as BwToolButton).word if button is BwToolButton else button.text


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_TRANSLATION_CHANGED:
		_line = null
		queue_redraw()


## The least it needs to show its picture and its word whole inside its face.
func needs() -> Vector2:
	var face: StyleBox = get_theme_stylebox(&"normal")
	var room: Vector2 = face.get_minimum_size() if face != null else Vector2.ZERO
	var art: Vector2 = picture.get_size() if picture != null else Vector2.ZERO
	var line: TextLine = _words()
	var said: Vector2 = Vector2(line.get_line_width(), _cap()) if line != null else Vector2.ZERO
	if line == null:
		return room + art
	if picture == null:
		return room + said
	if lay == Lay.BESIDE:
		return room + Vector2(art.x + gap + said.x, maxf(art.y, said.y))
	return room + Vector2(maxf(art.x, said.x), art.y + gap + said.y)


## Where the picture is drawn, in its own units: a control that draws a
## picture of its own over the room (a colour's swatch) draws it here.
func picture_rect() -> Rect2:
	return _laid()[0]


func _draw() -> void:
	var laid: Array = _laid()
	var ink: Array[Color] = _ink_colours()
	if picture != null:
		draw_texture_rect(picture, laid[0], false, ink[1])
	var line: TextLine = _words()
	if line != null:
		line.draw(get_canvas_item(), laid[1], ink[0])


## [the picture's rect, the line's top-left], each snapped to the window's
## pixels so the ink above and below comes out whole pixels alike.
func _laid() -> Array:
	var face: StyleBox = get_theme_stylebox(&"normal")
	var inner := Rect2(Vector2.ZERO, size)
	if face != null:
		# The face's room above and below as one, each half of the two: the
		# picture and word are laid to the pixel here.
		var down: float = (face.get_margin(SIDE_TOP) + face.get_margin(SIDE_BOTTOM)) * 0.5
		inner = Rect2(Vector2(face.get_margin(SIDE_LEFT), down), size - face.get_minimum_size())
	var art: Vector2 = picture.get_size() if picture != null else Vector2.ZERO
	var line: TextLine = _words()
	var cap: float = _cap()
	var wide: float = line.get_line_width() if line != null else 0.0
	var ascent: float = line.get_line_ascent() if line != null else 0.0
	var art_at := Vector2.ZERO
	var line_at := Vector2.ZERO
	if line == null:
		# The picture alone: its square in the middle.
		art_at = inner.get_center() - art * 0.5
	elif picture == null:
		line_at = Vector2(inner.get_center().x - wide * 0.5, inner.get_center().y - cap * 0.5 - (ascent - cap))
	elif lay == Lay.BESIDE:
		var across: float = art.x + gap + wide
		var left: float = inner.position.x if alignment == HORIZONTAL_ALIGNMENT_LEFT \
			else inner.get_center().x - across * 0.5
		art_at = Vector2(left, inner.get_center().y - art.y * 0.5)
		line_at = Vector2(left + art.x + gap, inner.get_center().y - cap * 0.5 - (ascent - cap))
	else:
		# The picture's square, the gap, the capitals: one block in the
		# middle, the same for every tool of the row's height.
		var block: float = art.y + gap + cap
		var top: float = _snap_y(inner.get_center().y - block * 0.5)
		art_at = Vector2(inner.get_center().x - art.x * 0.5, top)
		var cap_top: float = top + art.y + gap
		# The block ends at the word's foot, where the line puts it: the
		# type's lowering (BwTokens.WORDS_DOWN) balances a capital's drawn top
		# against its foot in a line's box, and here it put the block 2 px
		# low at 3x (lookrules3).
		var lowered: float = 0.0
		var font := get_theme_font(&"font") as FontVariation
		if font != null:
			lowered = font.baseline_offset * (ascent + line.get_line_descent())
		line_at = Vector2(inner.get_center().x - wide * 0.5, cap_top - (ascent - cap) - lowered)
	return [Rect2(_snap(art_at), art), _snap(line_at)]


## The word as one line, its font and size the role's, cut with an ellipsis
## where it is wider than the face.
func _words() -> TextLine:
	if word.is_empty():
		return null
	var font: Font = get_theme_font(&"font")
	var font_size: int = get_theme_font_size(&"font_size")
	var shown: String = atr(word)
	var face: StyleBox = get_theme_stylebox(&"normal")
	var room: float = size.x - (face.get_minimum_size().x if face != null else 0.0)
	var key: String = "%s|%d|%d|%s|%.1f" % [shown, font.get_instance_id(), font_size, lay, room]
	if _line != null and _line_key == key:
		return _line
	_line = TextLine.new()
	_line.add_string(shown, font, font_size)
	_line_key = key
	if lay == Lay.OVER and room > 0.0 and _line.get_line_width() > room:
		_line.width = room
		_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return _line


func _cap() -> float:
	return float(get_theme_font_size(&"font_size")) * CAP


## The word's colour and the picture's for the state it is drawn in, the
## role's as a Button takes them.
func _ink_colours() -> Array[Color]:
	var words: StringName = &"font_color"
	var art: StringName = &"icon_normal_color"
	match get_draw_mode():
		DRAW_HOVER:
			words = &"font_hover_color"
			art = &"icon_hover_color"
		DRAW_PRESSED:
			words = &"font_pressed_color"
			art = &"icon_pressed_color"
		DRAW_HOVER_PRESSED:
			words = &"font_hover_pressed_color" if has_theme_color(&"font_hover_pressed_color") else &"font_pressed_color"
			art = &"icon_hover_pressed_color" if has_theme_color(&"icon_hover_pressed_color") else &"icon_pressed_color"
		DRAW_DISABLED:
			words = &"font_disabled_color"
			art = &"icon_disabled_color"
		_:
			if has_focus():
				words = &"font_focus_color"
				art = &"icon_focus_color"
	return [get_theme_color(words), get_theme_color(art)]


## [param at] on the window's pixel grid, so a line of ink starts on a whole
## pixel row wherever the button stands.
func _snap(at: Vector2) -> Vector2:
	var to_pixels: Transform2D = get_viewport().get_final_transform() * get_global_transform_with_canvas() \
		if is_inside_tree() else Transform2D.IDENTITY
	var dense: Vector2 = to_pixels.get_scale().abs()
	if dense.x < 0.01 or dense.y < 0.01:
		return at
	var pixel: Vector2 = to_pixels * at
	return to_pixels.affine_inverse() * pixel.round()


func _snap_y(y: float) -> float:
	return _snap(Vector2(0.0, y)).y
