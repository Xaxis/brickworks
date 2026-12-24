## A phone's on-screen keyboard for the studio's text fields, in a browser.
##
## The studio is drawn on one canvas, and a browser brings its keyboard up
## only for an element it types in: a canvas has none. Godot's own answer
## (html/experimental_virtual_keyboard) focuses a hidden input once the
## field has the focus, a frame or more after the tap, and Safari brings the
## keyboard up only for a focus asked inside the touch's own event; and
## Godot's canvas takes the focus back at every touch that follows. So on an
## iPhone a tap in the parts' search, the model's name or the assistant's box
## brought no keyboard up at all: nothing could be typed (phonefeel,
## 2026-11-30).
##
## Here the page holds the element typed in (window.brickworksKeyboard,
## src/boot/shell.html), and this tells it, every frame it changed, where the
## fields a finger may tap are ([method _fields_now]); the page focuses it in
## the tap's own touchend when the tap lands on one, so the keyboard comes up
## as it does for a field of the page. Then the field the studio gives the
## focus to is the one typed in: its words and caret are handed to the
## element ([method _show]) and back ([method heard_text]) as the person
## types, the keys a field acts on (Enter, Escape, Tab, and those held with
## Control or Command) to the studio as keys, never ahead of the letters
## typed before them ([method _key_in]), and the keyboard put away by the
## person ends the field's editing ([method heard_gone]).
##
## Only where a finger is the pointer and nothing fine is there: a desktop's
## browser, or a tablet with a mouse, keeps typing into the canvas as it did
## ([method wanted] is false there, and the app makes none).
class_name WebKeyboard
extends Node

## What the page is told and asked, for a probe to stand in for: the page's
## own brickworksKeyboard in a browser.
var page: Object = null

## The fields known, LineEdits and TextEdits, as they are made.
var _fields: Array[Control] = []
## The Windows over the studio, in the order they were last shown: the last
## shown is drawn over the rest.
var _windows: Array[Window] = []
## The field that has the focus, as its signals said.
var _focused: Control = null
## The field the page's element types for now, and what it was last told.
var _shown: Control = null
var _told: Dictionary = {}
var _told_where: String = ""
## What the page said since the last frame, in order: [kind, value, from, to].
var _heard: Array = []
var _ears: JavaScriptObject = null
## CSS pixels to the window's, asked again when the window's size changes.
var _per_css: float = 1.0
## How often at most, in ms, where the fields are is worked out again while
## nothing says it changed: a person taps a field a reaction's time after it
## shows, far longer than this, and every frame would cost a phone's frames
## a walk of every field. A Window shown or hidden, a field made or gone and
## the window resized are told in the next frame.
var every_ms: int = 100
var _where_at: int = 0
var _where_soon: bool = true


## Whether this browser wants one: the page's brickworksKeyboard says a
## finger is the pointer. Asked before one is made (Main._build_ui), never
## by the node itself: one that freed itself in _ready on a desktop was still
## processed in that frame with no page, and a release build's call on null
## trapped ("RuntimeError: null function", pffix 2026-12-01).
static func wanted() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval(
		"!!(window.brickworksKeyboard && window.brickworksKeyboard.wanted())", true))


func _ready() -> void:
	if page == null:
		page = _Page.new()
		_ears = JavaScriptBridge.create_callback(_on_page)
		JavaScriptBridge.get_interface("window").brickworksKeysHeard = _ears
	get_tree().node_added.connect(_on_added)
	get_tree().root.window_input.connect(_key_in)
	_watch_all(get_tree().root)
	_ratio_again()
	get_tree().root.size_changed.connect(_ratio_again)
	process_priority = 1000


## The page's way in (window.brickworksKeysHeard) taken away with the node,
## so the page never calls into one that is gone.
func _exit_tree() -> void:
	if _ears != null:
		JavaScriptBridge.eval("delete window.brickworksKeysHeard", true)
		_ears = null


func _ratio_again() -> void:
	var said: float = float(page.call("ratio"))
	_per_css = said if said > 0.0 else 1.0
	_where_soon = true


func _watch_all(node: Node) -> void:
	for child: Node in node.get_children(true):
		_on_added(child)
		_watch_all(child)


func _on_added(node: Node) -> void:
	if node is LineEdit or node is TextEdit:
		var field: Control = node
		if field in _fields:
			return
		_fields.append(field)
		_where_soon = true
		# A field taken out of the tree and put back keeps its connections.
		if not field.tree_exiting.is_connected(_forget.bind(field)):
			field.focus_entered.connect(_on_focus.bind(field, true))
			field.focus_exited.connect(_on_focus.bind(field, false))
			field.tree_exiting.connect(_forget.bind(field))
		if field.has_focus():
			_focused = field
	elif node is Window and node != get_tree().root:
		var window: Window = node
		if not window.visibility_changed.is_connected(_on_window.bind(window)):
			window.visibility_changed.connect(_on_window.bind(window))
			window.tree_exiting.connect(_window_gone.bind(window))
		if window.visible:
			_on_window(window)


func _forget(held: Variant) -> void:
	_fields.erase(held)
	_where_soon = true
	if _focused == held:
		_focused = null
	# The field typed in leaving the tree (freed, or its panel gone): the
	# keyboard put away now, while it is still there to be compared.
	if _shown == held:
		_shown = null
		_told = {}
		page.call("hide")


func _window_gone(held: Variant) -> void:
	_windows.erase(held)
	_where_soon = true


func _on_focus(held: Variant, got: bool) -> void:
	if not is_instance_valid(held):
		return
	if got:
		_focused = held
	elif _focused == held:
		_focused = null


func _on_window(held: Variant) -> void:
	if not is_instance_valid(held):
		return
	var window: Window = held
	_windows.erase(window)
	if window.visible:
		_windows.append(window)
	_where_soon = true


## The field being typed in: the one with the focus while it edits (a
## LineEdit after Enter keeps the focus and stops editing).
func typing_in() -> Control:
	var field: Control = _focused
	if field == null or not is_instance_valid(field) or not field.is_visible_in_tree():
		return null
	if field is LineEdit:
		var line: LineEdit = field
		return field if line.editable and line.virtual_keyboard_enabled and line.is_editing() else null
	var text: TextEdit = field
	return field if text.editable and text.virtual_keyboard_enabled and text.has_focus() else null


func _process(_delta: float) -> void:
	if not is_instance_valid(_shown):
		_shown = null
	for said: Array in _heard:
		_take(said)
	_heard.clear()
	var target: Control = typing_in()
	if target != _shown:
		if _shown != null and target == null:
			page.call("hide")
		_shown = target
		if target != null:
			_show(target)
	elif target != null:
		var now: Dictionary = _spec(target)
		if now.text != _told.get("text") or now.from != _told.get("from") or now.to != _told.get("to"):
			_told = now
			page.call("sync", now)
	var now_ms: int = Time.get_ticks_msec()
	if not _where_soon and now_ms - _where_at < every_ms:
		return
	_where_soon = false
	_where_at = now_ms
	var where: String = JSON.stringify(_fields_now())
	if where != _told_where:
		_told_where = where
		page.call("fields", where)


func _show(field: Control) -> void:
	_told = _spec(field)
	page.call("show", _told)


## What the page's element is to hold for [param field]: its words, the
## caret or the selection as from and to (characters from the start), the
## keyboard a phone shows for it and whether Enter is a new line.
func _spec(field: Control) -> Dictionary:
	var text: String = ""
	var from: int = 0
	var to: int = 0
	var kind: int = LineEdit.KEYBOARD_TYPE_DEFAULT
	var lines: bool = false
	if field is LineEdit:
		var line: LineEdit = field
		text = line.text
		from = line.caret_column
		to = from
		if line.has_selection():
			from = line.get_selection_from_column()
			to = line.get_selection_to_column()
		kind = line.virtual_keyboard_type
		if line.secret:
			kind = LineEdit.KEYBOARD_TYPE_PASSWORD
	else:
		var area: TextEdit = field
		text = area.text
		lines = true
		kind = LineEdit.KEYBOARD_TYPE_MULTILINE
		from = _index_of(area, area.get_caret_line(), area.get_caret_column())
		to = from
		if area.has_selection():
			from = _index_of(area, area.get_selection_from_line(), area.get_selection_from_column())
			to = _index_of(area, area.get_selection_to_line(), area.get_selection_to_column())
	return {"text": text, "from": from, "to": to, "kind": KINDS.get(kind, "text"), "lines": lines}


const KINDS := {
	LineEdit.KEYBOARD_TYPE_DEFAULT: "text", LineEdit.KEYBOARD_TYPE_MULTILINE: "text",
	LineEdit.KEYBOARD_TYPE_NUMBER: "number", LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL: "decimal",
	LineEdit.KEYBOARD_TYPE_PHONE: "tel", LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS: "email",
	LineEdit.KEYBOARD_TYPE_PASSWORD: "password", LineEdit.KEYBOARD_TYPE_URL: "url",
}


static func _index_of(area: TextEdit, line: int, column: int) -> int:
	var at: int = 0
	for n: int in mini(line, area.get_line_count()):
		at += area.get_line(n).length() + 1
	return at + column


## Where a finger's tap brings the keyboard up, in the page's CSS pixels:
## {"fields": [[x, y, w, h, layer]], "windows": [[x, y, w, h, layer]]}. A
## field counts only where no Window shown after its own is over it
## (layer: 0 for the studio's own window, n for the nth Window shown).
func _fields_now() -> Dictionary:
	var per_css: float = _per_css
	var out: Array = []
	for field: Control in _fields:
		if not is_instance_valid(field) or not field.is_visible_in_tree():
			continue
		if field.focus_mode == Control.FOCUS_NONE or field.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		var editable: bool = (field as LineEdit).editable if field is LineEdit else (field as TextEdit).editable
		if not editable:
			continue
		var window: Window = field.get_window()
		var layer: int = _windows.find(window) + 1
		if window != get_tree().root and layer == 0:
			continue
		var box: Rect2 = _seen_box(field)
		if box.size.x < 1.0 or box.size.y < 1.0:
			continue
		out.append([_css(box.position.x, per_css), _css(box.position.y, per_css),
			_css(box.size.x, per_css), _css(box.size.y, per_css), layer])
	var over: Array = []
	for n: int in _windows.size():
		var window: Window = _windows[n]
		if not is_instance_valid(window) or not window.visible:
			continue
		# An embedded Window's size is in its embedder's pixels; its screen
		# transform is the embedder's, then its place, then its own contents'
		# scale (Window.get_screen_transform_internal), which is taken off.
		# One that is exclusive or a popup takes every tap while it shows (a
		# tap beside a menu shuts the menu), so it covers the whole window.
		var to_screen: Transform2D = window.get_screen_transform() * window.get_final_transform().affine_inverse()
		var box: Rect2 = to_screen * Rect2(Vector2.ZERO, Vector2(window.size))
		if window.exclusive or window.popup_window:
			box = Rect2(Vector2.ZERO, Vector2(get_tree().root.size))
		over.append([_css(box.position.x, per_css), _css(box.position.y, per_css),
			_css(box.size.x, per_css), _css(box.size.y, per_css), n + 1])
	return {"fields": out, "windows": over}


## Where [param field] is seen, in the window's pixels: its box cut to every
## container round it that clips (a list scrolled shows only part of a field,
## or none, and a tap beside it is on something else).
static func _seen_box(field: Control) -> Rect2:
	var to_screen: Transform2D = field.get_viewport().get_screen_transform()
	var box: Rect2 = to_screen * field.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, field.size)
	var up: Node = field.get_parent()
	while up != null and not (up is Viewport):
		if up is Control and (up as Control).clip_contents:
			var clip: Control = up
			box = box.intersection(to_screen * clip.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, clip.size))
		up = up.get_parent()
	return box


static func _css(value: float, per_css: float) -> float:
	return roundf(value / per_css * 10.0) / 10.0


## The page's word, as it came: the element's words and caret as typed
## ("text"), the keyboard put away ("gone"), or a tap on a field that
## brought the keyboard up ahead of the studio ("primed"). Taken in the next
## frame, in order. The keys a field acts on the page hands to the canvas
## itself, where the engine hears every key, saying "key" first, in line
## with the rest ([method _key_in]).
func _on_page(args: Array) -> void:
	_heard.append(args.duplicate())


## A key come in, before any control hears it (the root window's
## window_input, ahead of every window and field): what the page said before
## it handed this key to the canvas is taken now. The engine hears the
## canvas's keys at the start of a frame, ahead of this node's _process,
## where the words typed are taken; so a name typed and entered between two
## frames (a slow phone's frame outlasts a quick typist's 40 ms a key) was
## submitted without its last letter, and Save as named the model "Walk s"
## for "Walk se" (lastletter, devicewalk on rel-m532 at load 80). What the
## page said after the key waits for _process, as it came after it.
func _key_in(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or _heard.is_empty():
		return
	var upto: int = -1
	for n: int in _heard.size():
		var said: Array = _heard[n]
		if said.size() > 0 and str(said[0]) == "key":
			upto = n
			break
	if upto < 0:
		return
	var before: Array = _heard.slice(0, upto)
	_heard = _heard.slice(upto + 1)
	for said: Array in before:
		_take(said)


func _take(said: Array) -> void:
	var kind: String = str(said[0]) if said.size() > 0 else ""
	match kind:
		"text":
			heard_text(str(said[1]), int(said[2]), int(said[3]))
		"gone":
			heard_gone()
		"primed":
			heard_primed()


## The element's words and selection, typed: put in the field as its own,
## its text_changed told as a key typed tells it. Words over the field's
## max_length are refused as the field refuses them, and the element told
## what the field kept.
func heard_text(value: String, from: int, to: int) -> void:
	var field: Control = _shown
	if field == null or not is_instance_valid(field):
		return
	if field is LineEdit:
		var line: LineEdit = field
		if line.text != value:
			line.call("_set_text", value, true)  # callcheck: dynamic, bound in ClassDB (Viewport._push_text_input calls it), hidden from the docs by its underscore
		var length: int = line.text.length()
		line.caret_column = clampi(to, 0, length)
		if from != to:
			line.select(clampi(from, 0, length), clampi(to, 0, length))
		else:
			line.deselect()
	else:
		var area: TextEdit = field
		if area.text != value:
			area.call("_set_text", value, true)  # callcheck: dynamic, bound in ClassDB (Viewport._push_text_input calls it), hidden from the docs by its underscore
		var a: Vector2i = _line_column(area, from)
		var b: Vector2i = _line_column(area, to)
		if from != to:
			area.select(a.x, a.y, b.x, b.y)
		else:
			area.deselect()
			area.set_caret_line(b.x)
			area.set_caret_column(b.y)
	# What the field kept, as the element is to show it (a max_length cut).
	var kept: Dictionary = _spec(field)
	_told = {"text": value, "from": from, "to": to}
	if kept.text != value:
		_told = kept
		page.call("sync", kept)


static func _line_column(area: TextEdit, index: int) -> Vector2i:
	var left: int = maxi(index, 0)
	for n: int in area.get_line_count():
		var length: int = area.get_line(n).length()
		if left <= length:
			return Vector2i(n, left)
		left -= length + 1
	var last: int = maxi(area.get_line_count() - 1, 0)
	return Vector2i(last, area.get_line(last).length())


## The keyboard put away by the person (Safari's Done, a tap on the page
## outside it): the field stops editing, as a click away from it does.
func heard_gone() -> void:
	var field: Control = _shown
	_shown = null
	if field == null or not is_instance_valid(field):
		return
	if field is LineEdit:
		(field as LineEdit).unedit()
	else:
		field.release_focus()


## A tap on a field brought the keyboard up before the studio had heard the
## tap: the field being typed in already (its keyboard put away before) is
## shown to the element again.
func heard_primed() -> void:
	var target: Control = typing_in()
	if target != null:
		_shown = target
		_show(target)


## The page's own brickworksKeyboard, in a browser.
class _Page:
	extends RefCounted

	func show(spec: Dictionary) -> void:
		JavaScriptBridge.eval("window.brickworksKeyboard.show(%s)" % JSON.stringify(spec), true)

	func sync(spec: Dictionary) -> void:
		JavaScriptBridge.eval("window.brickworksKeyboard.sync(%s)" % JSON.stringify(spec), true)

	func hide() -> void:
		JavaScriptBridge.eval("window.brickworksKeyboard.hide()", true)

	func fields(where: String) -> void:
		JavaScriptBridge.eval("window.brickworksKeyboard.fields(%s)" % where, true)

	func ratio() -> float:
		var said: Variant = JavaScriptBridge.eval("window.devicePixelRatio", true)
		return float(said) if said != null else 1.0
