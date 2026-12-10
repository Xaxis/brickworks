## A copy just made by Open in Brickworks (Main._maybe_copy): three first
## things to do with it, offered once: Recolour a part, Add a part and
## Build it, and × to put it away (firstminute, 2026-11-23).
##
## The walk behind docs/MASTERPLAN.md's row 11 found a stranger who pressed
## Open in Brickworks on a model, signed in, and was left in a full CAD with
## nothing to say what to do with the copy: of six visits, one put a part
## down and none saved. Each act is one press to the tool a first change
## takes, and does what the app's own commands do (EditVerbs, the parts,
## the timeline), so nothing here is a second way of doing anything.
##
## Where it stands: at a desk, a bar of the studio's frame at the head of the
## model's column, as a sub-assembly's path is ([method as_bar]): its words,
## the three acts beside them and × at the row's end, one row in the strip's
## FrameNotices role, quiet (no accent: Share is the one yellow button), above
## the model's room and never over the model. It was a line of the notices'
## strip, which the frame keeps down, its notes the bell's (studio2), so a
## stranger at 1280 saw nothing to do with the copy unless they opened the
## bell (trystudio's walk, firstminute_probe red on pre261; firstacts,
## 12-10). On a phone and a tablet it is a line of the strip, in the theme's
## Notice role, as every line there is (themefaces).
##
## Gone at the person's first change to the model, however it was made (Main
## ._on_model_edited), at Escape, at ×, and when another model is opened. It
## is offered to a person once ever on this device ([method offer] keeps who
## was offered, ShellPrefs "first_acts"), so a reload, a second copy or a
## second tab does not offer it again.
class_name FirstActs
extends PanelContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

## The acts, in order, and their words.
const ACTS: Array[String] = ["recolour", "add", "build"]
const WORDS: Dictionary = {"recolour": "Recolour a part", "add": "Add a part", "build": "Build it"}
## What each says it does, for the pointer and a screen reader.
const TIPS: Dictionary = {
	"recolour": "The Paint tool: pick a colour, then click a part to paint it",
	"add": "The parts: pick one, then click where it goes",
	"build": "The timeline: the model step by step, as its booklet builds it"}
## Each act's picture at a desk: the tool bar's own for the tool it takes
## (Paint, Place, Steps), so the press is seen to lead there.
const PICTURES: Dictionary = {"recolour": "paint", "add": "build", "build": "timeline"}
## Under this much room across, a strip's line goes without its words.
const NARROW := 560.0
## Its words at a desk give way (an ellipsis, then none) before the acts do:
## under this many units of room they are not shown.
const LEAST_WORDS := 96.0
## How many people this device remembers were offered it.
const KEPT := 40

## What each act does: a Callable of no arguments, set by Main.
var acts: Dictionary = {}

var _words: Label
var _buttons: Dictionary = {}
var _close: Button
var _row: HBoxContainer
## The room between the acts and × in a bar ([method as_bar]).
var _gap: Control
var _bar: bool = false


func _ready() -> void:
	# Its folded line's words in Simple on a phone (SimpleLayer.NOTICE_TITLE).
	set_meta(&"notice_title", "Your copy")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A line of the strip in the theme's Notice role, light or dark as the
	# app is (themefaces): it drew a dark face of its own and a blue first
	# button, dark in a light studio.
	theme = BwTheme.theme()
	theme_type_variation = &"FrameNotices" if _bar else &"Notice"
	_row = HBoxContainer.new()
	_row.theme_type_variation = &"ButtonRow"
	add_child(_row)
	_words = Label.new()
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Said with the copy's name in it, in the person's language.
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_words.mouse_filter = Control.MOUSE_FILTER_PASS
	_row.add_child(_words)
	for act: String in ACTS:
		var button: Button = Look.strip_button(str(WORDS[act]), false)
		button.name = "first_" + act
		button.tooltip_text = str(TIPS[act])
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(_do.bind(act))
		_row.add_child(button)
		_buttons[act] = button
	_gap = Control.new()
	_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_child(_gap)
	# The system's one close, the × in its IconButton role (uxaudit).
	_close = BwDialog.close_control(dismiss, "Not now")
	_row.add_child(_close)
	_lay()
	get_viewport().size_changed.connect(_fit)


## A bar of the studio's frame at the head of the model's column, in the
## notices strip's own role (FrameNotices), not a card in it: its words and
## the acts at the left, each act with its tool's picture, × at the row's end.
func as_bar() -> void:
	_bar = true
	if _row != null:
		theme_type_variation = &"FrameNotices"
		_lay()


func _lay() -> void:
	# In a strip's card the words take the room and the buttons stand at the
	# card's right, as every line of the strip lays them (NoticeRows); in a
	# bar the acts follow the words, as the sentence goes on into them.
	_words.autowrap_mode = TextServer.AUTOWRAP_OFF if _bar else TextServer.AUTOWRAP_WORD_SMART
	_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if _bar else TextServer.OVERRUN_NO_TRIMMING
	_words.clip_text = _bar
	_words.size_flags_horizontal = Control.SIZE_FILL if _bar else Control.SIZE_EXPAND_FILL
	_words.custom_minimum_size = Vector2.ZERO if _bar else Vector2(120, 0)
	_gap.visible = _bar
	# A phone held upright has the three acts and × on one line only with a
	# tool row's room between them (4, where a desk's buttons have 8): with
	# 8 its × went alone onto a second line at 390 (Main._words_over_buttons
	# takes this room for the row it wraps).
	_row.theme_type_variation = &"ButtonRow" if _bar else &"ToolRow"
	for act: String in ACTS:
		var button: Button = _buttons[act]
		button.icon = StudioLook.icon(str(PICTURES[act]), 16.0, self) if _bar else null
	_fit()


## Offered for the copy [param name] to [param person] (the account's id, or
## its address), unless they were offered it before on this device. True
## when it shows.
func offer(name: String, person: String) -> bool:
	if person.is_empty() or offered_before(person):
		return false
	_keep(person)
	_words.text = tr("“%s” is yours to change:") % name
	visible = true
	_fit()
	return true


## Whether [param person] was offered it before on this device.
static func offered_before(person: String) -> bool:
	var kept: Variant = ShellPrefs.value("first_acts")
	return kept is Array and (kept as Array).has(person)


static func _keep(person: String) -> void:
	var kept: Variant = ShellPrefs.value("first_acts")
	var people: Array = (kept as Array).duplicate() if kept is Array else []
	people.erase(person)
	people.append(person)
	ShellPrefs.put("first_acts", people.slice(maxi(people.size() - KEPT, 0)))


func dismiss() -> void:
	visible = false


func _do(act: String) -> void:
	dismiss()
	var done: Variant = acts.get(act)
	if done is Callable and (done as Callable).is_valid():
		(done as Callable).call()


## Escape, wherever the focus is, puts it away; and goes on to do what it
## does there (puts back what is in hand, lets go of the selection).
func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and (event as InputEventKey).pressed \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		dismiss()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _bar:
		_fit_words.call_deferred()


func _fit() -> void:
	if _words == null:
		return
	if _bar:
		_fit_words.call_deferred()
		return
	# A phone held upright has room for the three acts and × alone.
	_words.visible = get_viewport_rect().size.x >= NARROW and not (Phone.on() and not Phone.wide())


## In a bar, the words as wide as they are where the column has the room,
## trimmed to it where not, and gone under [constant LEAST_WORDS]: never what
## holds the model's column wide (a clipped label asks for no width of its
## own, so its width is given here, from the room the rest of the row leaves).
func _fit_words() -> void:
	if _words == null or not _bar or not is_inside_tree() or not is_instance_valid(_row):
		return
	var room: float = size.x
	var box: StyleBox = get_theme_stylebox(&"panel")
	if box != null:
		room -= box.get_minimum_size().x
	var gap: float = float(_row.get_theme_constant(&"separation"))
	for act: String in ACTS:
		room -= (_buttons[act] as Control).get_combined_minimum_size().x + gap
	room -= _close.get_combined_minimum_size().x + gap
	var font: Font = _words.get_theme_font(&"font")
	var wide: float = ceilf(font.get_string_size(_words.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		_words.get_theme_font_size(&"font_size")).x) + 2.0
	var given: float = minf(wide, room - gap)
	_words.visible = given >= LEAST_WORDS
	var least := Vector2(maxf(given, 0.0) if _words.visible else 0.0, 0.0)
	if not _words.custom_minimum_size.is_equal_approx(least):
		_words.custom_minimum_size = least


## Whether it is a bar of the frame ([method as_bar]) rather than a strip's line.
func is_bar() -> bool:
	return _bar


## Each act's button while it shows, for the page to find
## (tools/web/firstminute_flow.mjs).
func controls_by_name() -> Dictionary:
	if not is_visible_in_tree():
		return {}
	var named: Dictionary = {"first_close": _close}
	for act: String in ACTS:
		named["first_" + act] = _buttons[act]
	return named


## Offered ([code]shown[/code]); in sight ([code]in_sight[/code]: a line of a
## strip held down is offered and seen by nobody); and where: "bar" at a
## desk, "strip" on a phone or a tablet.
func page_state() -> Dictionary:
	return {"shown": visible, "in_sight": is_visible_in_tree(), "where": "bar" if _bar else "strip",
		"acts": ACTS.duplicate() if visible else [],
		"words": _words.text if _words != null else ""}
