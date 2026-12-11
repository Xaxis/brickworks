## Fix it (beatall #8, fixit): the fix for a model that would not stand,
## offered in one quiet line, never a question in the way: why it holds, as
## its reason ("Ties the Plate 2 x 10 to the Brick 1 x 1: then it holds 4x
## the load"), Fix it, and × for not now. The fix itself is a ghost in the
## model where it would go (Strengthen.ghost_mesh, as View, Stress shows
## its own).
##
## Studio's stability check colours parts pink and red and gives no reason;
## ours said why a model stands and where it tips, and stopped there. Now
## the weakest place past its working load, or a model tipping whole, is
## offered the fewest parts that make it stand (Strengthen.offer): the part
## past a weak joint tied to what holds it by a plate across the seam, propped
## from below, pinned on a second line, or a foot under the side a model tips
## toward. Each part has room, a colour its part was made in, and Fix it puts
## them down as one step to undo.
##
## When: in Simple, after each weighing of the model as it stands (Main._weigh,
## a second after a change at most), whenever something is past its working
## load; in Full, when Check stability finds it (Shell._check_stability).
## Gone at the next change, at Escape, at ×, and when another model is
## opened; × keeps the place said for that model, so it is not offered
## again until it changes.
##
## Where it stands: at a desk, a bar of the studio's frame at the head of the
## model's column ([method as_bar]), as a copy's first acts are; on a phone
## or a tablet, a line of the strip over the model, folded to its title on a
## phone in Simple (SimpleLayer.NOTICE_TITLE).
class_name FixOffer
extends PanelContainer

## Under this much room across, a strip's line goes without its words.
const NARROW := 560.0
## Its words at a desk give way before Fix it does: under this many units of
## room they are not shown.
const LEAST_WORDS := 96.0

var world: BrickWorld
var builder: Builder
var library: PartLibrary
## Main's: what finds the fix and puts it down (Strengthen, one of Later's).
var make_fixer: Callable = Callable()
## Main's: the floor's parts (ModelStore.scenery), which no fix moves.
var scenery: Callable = func() -> Dictionary: return {}
## Main's: the status bar's line, and what follows an edit by hand.
var say: Callable = func(_line: String) -> void: pass
var edited: Callable = func() -> void: pass

## Main's: Check stability's marks put away (the floor's shape and ring, the
## tinted parts: Shell.clear_balance), as Done clears them.
var clear_marks: Callable = func() -> void: pass

## The fix offered, null while none is; and its model's generation.
var fix: RefCounted = null
var fixer: RefCounted = null
## Whether a look is under way (a probe waits for it).
var looking: bool = false
## Check stability's verdict shown in the line instead of a fix (a model
## with nothing to fix: [method show_verdict]), and the model's revision it
## was said of.
var verdict_shown: bool = false
var _verdict_revision: int = -1

var _words: Label
var _fix_it: Button
var _done: Button
var _close: Button
var _row: Container
var _gap: Control
var _bar: bool = false
var _ghost: MeshInstance3D = null
## The newest look: an older one coming in late is dropped.
var _asked: int = 0
## Places put away with ×, "generation|part|kind" -> true: not offered again
## while the model is as it was.
var _put_away: Dictionary = {}
var _put_away_revision: int = -1


func _ready() -> void:
	# Its folded line's words in Simple on a phone (SimpleLayer.NOTICE_TITLE).
	set_meta(&"notice_title", "Fix it")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theme = BwTheme.theme()
	_build()
	get_viewport().size_changed.connect(_fit)


## Its row: at a desk ([method as_bar]) the words, Fix it and × in one row
## of the frame's FrameNotices role, the words trimmed to the room; a line
## of the strip elsewhere, laid as every line of the strip is (NoticeRows:
## the words, then the buttons at the right, under the words where the line
## is narrow). An HBoxContainer there was rebuilt words-over-buttons by Main
## on a phone (Main._words_over_buttons), and its wrapping label never
## settled (fixit_look on a 390 phone: LAYOUT LOOP).
func _build() -> void:
	if _row != null:
		remove_child(_row)
		_row.queue_free()
	theme_type_variation = &"FrameNotices" if _bar else &"Notice"
	if _bar:
		var row := HBoxContainer.new()
		row.theme_type_variation = &"ButtonRow"
		_row = row
	else:
		_row = NoticeRows.new()
	add_child(_row)
	_words = Label.new()
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.mouse_filter = Control.MOUSE_FILTER_PASS
	if _bar:
		_words.autowrap_mode = TextServer.AUTOWRAP_OFF
		_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_words.clip_text = true
		_words.size_flags_horizontal = Control.SIZE_FILL
	else:
		_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_row.add_child(_words)
	# Quiet: no accent (Share is the one yellow button).
	_fix_it = Look.strip_button("Fix it", false)
	_fix_it.name = "fix_it"
	_fix_it.tooltip_text = "Put the parts shown down: the model then stands. One step to undo"
	_fix_it.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fix_it.pressed.connect(fix_it)
	_row.add_child(_fix_it)
	# In its place under a verdict: the marks and the line put away.
	_done = Look.strip_button("Done", false)
	_done.name = "stability_done"
	_done.tooltip_text = "Put away the colours Check stability drew"
	_done.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_done.pressed.connect(done)
	_row.add_child(_done)
	if _bar:
		_gap = Control.new()
		_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_row.add_child(_gap)
	_close = BwDialog.close_control(not_now, "Not now")
	_row.add_child(_close)
	if fix != null:
		_words.text = str(fix.get("reason"))
	_show_buttons()
	_fit()


## Fix it and × under a fix, Done under a verdict. At a desk a verdict may
## take a second line rather than be cut: it is the whole answer, where a
## fix's reason is a line with its ghost in the model beside it. Wrapping, it
## neither clips nor trims: a wrapping Label that does either asks for one
## pixel of height (Label.get_minimum_size), so the row stayed a button high
## and no line of it was drawn at all. Its width is the bar's room
## ([method _fit_words]), never its own, so its height follows from that.
func _show_buttons() -> void:
	_fix_it.visible = not verdict_shown
	_close.visible = not verdict_shown
	_done.visible = verdict_shown
	if _bar and _words != null:
		_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if verdict_shown else TextServer.AUTOWRAP_OFF
		_words.clip_text = not verdict_shown
		_words.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if verdict_shown \
			else TextServer.OVERRUN_TRIM_ELLIPSIS
		_words.max_lines_visible = 2 if verdict_shown else -1


## A bar of the studio's frame at the head of the model's column, in the
## notices strip's own role (FrameNotices), as FirstActs.as_bar.
func as_bar() -> void:
	_bar = true
	if _row != null:
		_build()


## Look for the fix of the model as [param weighed] has it, and offer it
## when there is one: nothing past its working load, no fix, or (unless
## [param asked], Check stability's own look) a place put away with × while
## this model is built, and the line goes. A coroutine; a newer look, or a
## change meanwhile, drops it.
func look(weighed: Stability.Report, asked: bool = false) -> void:
	if world == null or weighed == null or not _weak(weighed):
		dismiss()
		return
	if fix != null and fix.get("revision") == world.revision:
		return
	_asked += 1
	var mine: int = _asked
	if fixer == null and make_fixer.is_valid():
		fixer = make_fixer.call()
	if fixer == null:
		return
	fixer.scenery = scenery.call()
	fixer.owned = {}
	looking = true
	var found: RefCounted = await fixer.offer(weighed)
	if mine != _asked:
		return
	looking = false
	if found == null or int(found.get("revision")) != world.revision \
			or not asked and _put_away.has(_key_of(found)):
		dismiss()
		return
	if asked:
		_put_away.erase(_key_of(found))
	fix = found
	verdict_shown = false
	_words.text = str(found.get("reason"))
	_words.tooltip_text = ""
	_show_buttons()
	_show_ghost()
	visible = true
	_fit()


## Check stability's answer for a model with nothing to fix, in the line's
## place (uxaudit8 #7): [param words], the verdict with its margin and what
## the colours drawn mean (Balance.Report.verdict); [param more], the
## figures behind it, on its tooltip; Done puts the line and the marks away.
## "Stands." in the status bar's foot and a green plinth with no legend were
## the whole answer, beside a finder that had promised the joints that would
## give way.
func show_verdict(words: String, more: String = "") -> void:
	if world == null:
		return
	_asked += 1
	looking = false
	fix = null
	if _ghost != null:
		_ghost.visible = false
	verdict_shown = true
	_verdict_revision = world.revision
	_words.text = words
	_words.tooltip_text = (words + "\n" + more) if not more.is_empty() else words
	_show_buttons()
	visible = true
	_fit()


## Done under a verdict: the line goes, and the colours it explained.
func done() -> void:
	dismiss()
	clear_marks.call()


## Whether [param weighed] has a place past its working load, or tips whole:
## what a fix is looked for.
static func _weak(weighed: Stability.Report) -> bool:
	for risk: Stability.Risk in weighed.risks:
		if risk.kind in ["levered", "rests on a touch", "tips"]:
			return true
	return false


## Fix it: the parts down, one step to undo.
func fix_it() -> void:
	if fix == null or fixer == null:
		return
	var put: RefCounted = fix
	var made: PackedInt64Array = fixer.place(put)
	dismiss()
	if made.is_empty():
		say.call(tr("The model changed: check its stability again"))
		return
	say.call(Keymap.filled("Fixed: %s — {undo|takes it back}") % str(put.get("what")))
	edited.call()


## ×: put away, and that place (its part and the kind of fix) not offered
## by itself again while this model is built; Check stability still offers
## it when asked.
func not_now() -> void:
	if fix != null:
		_put_away[_key_of(fix)] = true
	dismiss()


func _key_of(found: RefCounted) -> String:
	return "%d|%d|%s" % [world.generation(), int(found.get("weak")), str(found.get("kind"))]


## Gone, with its ghost, and any look under way dropped.
func dismiss() -> void:
	_asked += 1
	looking = false
	fix = null
	visible = false
	if verdict_shown:
		verdict_shown = false
		_show_buttons()
	if _ghost != null:
		_ghost.visible = false


## The model changed since the fix was found, or the verdict said: it goes
## (the next look offers what the model needs now; the marks a verdict
## explained go by themselves, BalanceMark).
func follow() -> void:
	if world == null:
		return
	if fix != null and int(fix.get("revision")) != world.revision \
			or verdict_shown and _verdict_revision != world.revision:
		dismiss()


func _show_ghost() -> void:
	if builder == null or library == null or fix == null:
		return
	if _ghost == null:
		_ghost = MeshInstance3D.new()
		_ghost.name = "FixItGhost"
		_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		builder.add_child(_ghost)
	_ghost.mesh = Later.script(&"Strengthen").ghost_mesh(fix.get("parts"), library)
	_ghost.visible = true


## The ghost, for a probe: null while none shows.
func ghost() -> MeshInstance3D:
	return _ghost if _ghost != null and _ghost.visible else null


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and (event as InputEventKey).pressed \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		if verdict_shown:
			done()
		else:
			dismiss()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _bar:
		_fit_words.call_deferred()


func _fit() -> void:
	if _words == null:
		return
	if _bar:
		_fit_words.call_deferred()


## In a bar, the words as wide as they are where the column has the room,
## trimmed to it where not, and gone under [constant LEAST_WORDS], as
## FirstActs fits its own.
func _fit_words() -> void:
	if _words == null or not _bar or not is_inside_tree() or not is_instance_valid(_row):
		return
	var room: float = size.x
	var box: StyleBox = get_theme_stylebox(&"panel")
	if box != null:
		room -= box.get_minimum_size().x
	var gap: float = float(_row.get_theme_constant(&"separation"))
	for button: Button in [_fix_it, _close, _done]:
		if button.visible:
			room -= button.get_combined_minimum_size().x + gap
	var font: Font = _words.get_theme_font(&"font")
	var shown: String = tr(_words.text)
	var wide: float = ceilf(font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1,
		_words.get_theme_font_size(&"font_size")).x) + 2.0
	var given: float = minf(wide, room - gap)
	_words.visible = given >= LEAST_WORDS
	var least := Vector2(maxf(given, 0.0) if _words.visible else 0.0, 0.0)
	if not _words.custom_minimum_size.is_equal_approx(least):
		_words.custom_minimum_size = least


func is_bar() -> bool:
	return _bar


func controls_by_name() -> Dictionary:
	if not is_visible_in_tree():
		return {}
	if verdict_shown:
		return {"stability_done": _done, "stability_verdict": _words}
	return {"fix_it": _fix_it, "fix_not_now": _close}


## Offered ([code]shown[/code]), in sight, where ("bar" or "strip"), its
## words and the fix's kind and parts; or a verdict ([code]verdict[/code]).
func page_state() -> Dictionary:
	return {"shown": visible, "in_sight": is_visible_in_tree(), "where": "bar" if _bar else "strip",
		"verdict": verdict_shown,
		"words": _words.text if _words != null else "", "looking": looking,
		"kind": str(fix.get("kind")) if fix != null else "",
		"parts": (fix.get("parts") as Array).size() if fix != null else 0}
