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
