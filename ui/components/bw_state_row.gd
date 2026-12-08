## What a place says when its content did not come, or came and is empty
## (docs/APP_DESIGN_SYSTEM.md "Loading"): one row in the content's place.
##
##   BwStateRow.error("The gallery could not be reached just now.", _find_again)
##       what failed, in words, and Retry
##   BwStateRow.empty("Nothing in the gallery matches.", "Clear the search", _clear)
##       what is empty, and the one thing to do about it (or none)
##
## Never a line in a status bar far from the place, never a toast, never a
## skeleton left breathing for good: a failure that says nothing reads as a
## page that never finishes loading.
class_name BwStateRow
extends HBoxContainer

enum Kind { ERROR, EMPTY }

var kind: Kind = Kind.EMPTY
## Its words and its button, for a check.
var words: Label
var button: Button


## What failed, in [param said], and Retry calling [param retry].
static func error(said: String, retry: Callable, is_dark: int = -1) -> BwStateRow:
	return _made(Kind.ERROR, said, "Retry", retry, is_dark)


## What is empty, in [param said], and the one thing to do about it:
## [param action] called by a button [param doing] (none without one).
static func empty(said: String, doing: String = "", action: Callable = Callable(),
		is_dark: int = -1) -> BwStateRow:
	return _made(Kind.EMPTY, said, doing, action, is_dark)


## A picture's place with nothing to show, a saved model with no parts in
## it: the theme's outline of a model, quiet, and [param said] under it,
## centred over [param place]. Never a blank card (Open's cards, polish1).
## Returns what it laid there.
static func empty_picture(place: Control, said: String = "Empty") -> Control:
	var middle := CenterContainer.new()
	middle.name = "StateEmptyPicture"
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.theme_type_variation = &"DialogColumn"
	middle.add_child(column)
	var glyph := TextureRect.new()
	glyph.name = "Glyph"
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.custom_minimum_size = Vector2(EMPTY_GLYPH, EMPTY_GLYPH)
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# Quiet, and still seen: the line picture (drawn white, BwLineIcons) in
	# the ink of the words under it, the help role's, light or dark as it
	# changes: over 3:1 on the card in both. Half of white was all but gone
	# on light's white card (polish1).
	var dress := func() -> void:
		if glyph.has_theme_icon(&"cube", &"BwLineIcons"):
			glyph.texture = glyph.get_theme_icon(&"cube", &"BwLineIcons")
		glyph.self_modulate = glyph.get_theme_color(&"font_color", &"FieldHelp")
	glyph.theme_changed.connect(dress)
	# Made before it is in the window, it read the theme of no window (dark's
	# ink on light's card, 1.6:1): dressed again once it is in one.
	glyph.tree_entered.connect(func() -> void: dress.call_deferred())
	column.add_child(glyph)
	var words := Label.new()
	words.name = "Words"
	words.text = said
	words.theme_type_variation = &"FieldHelp"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(words)
	place.add_child(middle)
	dress.call()
	return middle


## The empty picture's outline, across and down, in units.
const EMPTY_GLYPH := 32.0


static func _made(of: Kind, said: String, doing: String, action: Callable, is_dark: int) -> BwStateRow:
	var row := BwStateRow.new()
	row.kind = of
	row.name = "StateError" if of == Kind.ERROR else "StateEmpty"
	row.theme_type_variation = &"ButtonRow"
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	# Dressed as the app is unless something above it is (a dock, a dialog);
	# in the dark form on a surface that is dark in both (the welcome's card).
	if is_dark >= 0:
		row.theme = BwTheme.theme(is_dark == 1, BwTheme.touch)
	row.words = Label.new()
	row.words.name = "Words"
	row.words.text = said
	row.words.theme_type_variation = &"DialogBody"
	row.words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.words.custom_minimum_size = Vector2(120, 0)
	row.add_child(row.words)
	if not doing.is_empty() and action.is_valid():
		row.button = Button.new()
		row.button.name = "Retry" if of == Kind.ERROR else "Action"
		row.button.text = doing
		row.button.theme_type_variation = &"SecondaryButton"
		row.button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.button.pressed.connect(action)
		row.add_child(row.button)
	return row


func _ready() -> void:
	if theme == null and not _dressed(get_parent()):
		theme = BwTheme.theme(BwTheme.dark, BwTheme.touch)


## Whether something above it is dressed in one of the app's themes.
static func _dressed(node: Node) -> bool:
	while node != null:
		var control := node as Control
		if control != null and control.theme != null:
			return true
		node = node.get_parent()
	return false
