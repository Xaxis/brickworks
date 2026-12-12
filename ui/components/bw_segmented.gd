## One of a few, side by side on a track: a view's mode, a unit, light or
## dark. The chosen one stands on the panel's ground with the accent's edge
## (the site's .segmented), and that look slides from one to the next as the
## choice changes, over BwTokens.MOTION.control.
##
##   var mode: BwSegmented = BwSegmented.make(["Build", "Paint", "Inspect"], 0)
##   mode.changed.connect(_on_mode)
##
## A screen reader hears radio buttons in a group named [member group_name],
## the chosen one checked. The keys: Tab reaches the chosen one only, and
## the arrows choose the one beside it, as a radio group's do.
class_name BwSegmented
extends BwSurface

signal changed(index: int)

const SCENE_PATH := "res://ui/components/bw_segmented.tscn"

@export var options: PackedStringArray = []:
	set(value):
		options = value
		if is_node_ready():
			_build()
## -1 for none: one of a choice laid on two rows (Simple's kinds of part
## in a long language) is chosen in one row's track, and the other's has none.
@export var selected: int = 0:
	set(value):
		var was: int = selected
		selected = -1 if value < 0 else clampi(value, 0, maxi(options.size() - 1, 0))
		if is_node_ready() and was != selected:
			_mark(true)
@export var group_name: String = ""
## The segments' node names, by option, for a check that presses one by its
## name; the engine's own where none is given.
@export var names: PackedStringArray = []

## Where the chosen look is drawn now, in the track's own space.
var thumb: Rect2 = Rect2():
	set(value):
		thumb = value
		queue_redraw()

var _group := ButtonGroup.new()
var _tween: Tween

@onready var _row: HBoxContainer = %Row


static func make(choices: PackedStringArray, chosen: int = 0, named: String = "") -> BwSegmented:
	var made: BwSegmented = BwDialog.scene(SCENE_PATH).instantiate() as BwSegmented
	made.options = choices
	made.selected = chosen
	made.group_name = named
	return made


## A segmented choice whose owner keeps its buttons (Render's rows, the flex
## tool's kinds), put in [param into]: the same track, the Segmented role's
## buttons in one group, [param chosen] pressed; at most [param most] to a
## line where it is more than 0. They stand on one line where they fit
## whole, else on even lines, so none is squeezed narrower than its words:
## Render's chosen "White" was drawn here by hand with no room at its sides,
## and in a short row it shrank to its word (uxaudit2).
## [param button] marked as its group's one choice, saying nothing: every
## other button of its ButtonGroup let go. A ButtonGroup keeps one pressed
## only for a press; set_pressed_no_signal(true) alone left the last choice
## marked too (Settings showed General, Navigation and Look all chosen).
static func press_only(button: BaseButton) -> void:
	if button.button_group != null:
		for other: BaseButton in button.button_group.get_buttons():
			if other != button:
				other.set_pressed_no_signal(false)
	button.set_pressed_no_signal(true)


static func row_of(into: Control, choices: Array, chosen: int, most: int = 0) -> Array[Button]:
	var track := PanelContainer.new()
	track.theme_type_variation = &"SegmentedTrack"
	into.add_child(track)
	var flow := HFlowContainer.new()
	flow.theme_type_variation = &"SegmentFlow"
	track.add_child(flow)
	var group := ButtonGroup.new()
	var out: Array[Button] = []
	for index: int in choices.size():
		var segment := Segment.new()
		segment.text = str(choices[index])
		segment.theme_type_variation = &"Segmented"
		segment.toggle_mode = true
		segment.button_group = group
		segment.button_pressed = index == chosen
		segment.focus_mode = Control.FOCUS_NONE
		segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		segment.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		flow.add_child(segment)
		out.append(segment)
	flow.resized.connect(_even_lines.bind(flow, most))
	# And again when the words change with the language (Segment).
	flow.set_meta(&"most", most)
	return out


## The one rule of a segmented choice too long for its line, everywhere
## (uxaudit10 #9): [param flow]'s segments on one line where they all fit it
## whole (and [param most] allows); else on even lines, the same number on
## each, as many to a line as fit whole; else one to a line, each the line's
## width. Never a short last line: half of three went 2 + 1, the German
## looks' "Ziegel | Fachwerk" over a lone "Naturstein" stretched the panel's
## width, which read as a broken control.
static func _even_lines(flow: HFlowContainer, most: int) -> void:
	var count: int = per_line_of(flow, most)
	var segments: Array[Node] = flow.get_children()
	if count == 0:
		return
	var gap: float = flow.get_theme_constant(&"h_separation")
	# Several to a line: each as wide as the others, so the line holds that
	# many and no more. One: over half the line, so no two share one, each
	# stretched to it (SIZE_EXPAND_FILL); never the line's whole width, which
	# would hold the flow that wide when its room narrows.
	var each: float = 0.0
	if count == 1 and segments.size() > 1:
		each = floorf(flow.size.x / 2.0) + 1.0
	elif count < segments.size():
		each = floorf((flow.size.x - gap * (count - 1)) / count)
	for segment: Control in segments:
		if segment.custom_minimum_size.x != each:
			segment.custom_minimum_size.x = each


## How many of [param flow]'s segments stand on a line under the rule of
## [method _even_lines]: all of them, a whole share of them, or one; 0
## before it has a width. Worked out from the segments' words and the
## flow's width alone, never from how they stand now, so a pass that
## re-lays them asks the same.
static func per_line_of(flow: HFlowContainer, most: int = 0) -> int:
	var segments: Array[Node] = flow.get_children()
	var count: int = segments.size()
	if count == 0 or flow.size.x <= 0.0:
		return 0
	var gap: float = flow.get_theme_constant(&"h_separation")
	var need: float = gap * (count - 1)
	var widest: float = 0.0
	for segment: Control in segments:
		need += segment.get_minimum_size().x
		widest = maxf(widest, segment.get_minimum_size().x)
	if need <= flow.size.x and (most <= 0 or count <= most):
		return count
	for per_line: int in range(mini(count - 1, most if most > 0 else count - 1), 1, -1):
		if count % per_line == 0 and floorf((flow.size.x - gap * (per_line - 1)) / per_line) >= widest:
			return per_line
	return 1


func _ready() -> void:
	role = DisplayServer.ROLE_CONTAINER
	accessibility_name = group_name
	_build()
	_row.sort_children.connect(_mark.bind(false))


## The segments' buttons, in order.
func buttons() -> Array[Button]:
	var out: Array[Button] = []
	for child: Node in _row.get_children():
		if child is Button:
			out.append(child)
	return out


func _build() -> void:
	for child: Node in _row.get_children():
		child.queue_free()
	for index: int in options.size():
		var segment := Segment.new()
		segment.text = options[index]
		segment.theme_type_variation = &"SegmentedInTrack"
		segment.toggle_mode = true
		segment.button_group = _group
		segment.button_pressed = index == selected
		if index < names.size():
			segment.name = names[index]
		segment.pressed.connect(_choose.bind(index))
		segment.gui_input.connect(_on_key.bind(index))
		_row.add_child(segment)
	_mark.call_deferred(false)


func _choose(index: int) -> void:
	if index == selected:
		return
	selected = index
	changed.emit(index)


## The arrows choose the one beside, and take the keys there.
func _on_key(event: InputEvent, index: int) -> void:
	var step: int = 0
	if event.is_action_pressed(&"ui_right", true):
		step = 1
	elif event.is_action_pressed(&"ui_left", true):
		step = -1
	if step == 0 or options.is_empty():
		return
	accept_event()
	var next: int = posmod(index + step, options.size())
	_choose(next)
	buttons()[next].grab_focus()


## The chosen one pressed and the only one Tab stops at; its look moved
## there, eased when [param animate].
func _mark(animate: bool) -> void:
	var all: Array[Button] = buttons()
	if all.is_empty() or selected >= all.size():
		return
	for index: int in all.size():
		all[index].set_pressed_no_signal(index == selected)
		all[index].focus_mode = Control.FOCUS_ALL if index == selected or (selected < 0 and index == 0) \
			else Control.FOCUS_CLICK
	if selected < 0:
		if _tween != null:
			_tween.kill()
		thumb = Rect2()
		return
	var chosen: Button = all[selected]
	var to := Rect2(chosen.position + _row.position, chosen.size)
	if _tween != null:
		_tween.kill()
	if not animate or thumb.size == Vector2.ZERO:
		thumb = to
		return
	_tween = BwTheme.tween(self)
	BwTheme.eased(_tween, self, ^"thumb", to, BwTheme.duration("control"))


func _draw() -> void:
	if thumb.size != Vector2.ZERO:
		draw_style_box(get_theme_stylebox(&"panel", &"SegmentedThumb"), thumb)


## A segment: a radio button to a screen reader, as the engine's toggle in
## a group is only a checked button.
class Segment extends Button:

	func _notification(what: int) -> void:
		# Its words in another language: its row's lines worked out again
		# (_even_lines), as a width's change does.
		if what == NOTIFICATION_TRANSLATION_CHANGED and is_inside_tree():
			_relay.call_deferred()
		if what == NOTIFICATION_ACCESSIBILITY_UPDATE:
			var element: RID = get_accessibility_element()
			if element.is_valid():
				DisplayServer.accessibility_update_set_role(element, DisplayServer.ROLE_RADIO_BUTTON)

	## Its row laid out again under the one rule, where it is a row of
	## BwSegmented.row_of's.
	func _relay() -> void:
		var flow := get_parent() as HFlowContainer
		if flow != null and flow.has_meta(&"most"):
			BwSegmented._even_lines(flow, int(flow.get_meta(&"most")))
