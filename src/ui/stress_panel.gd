## View, Stress's panel, in the tool column while the view is on: whether
## the model holds, in a sentence ("Holds: the weakest joint carries 40% of
## what it can"), and a table of the weakest joints, worst first, each by
## its part's one name (PartWords.shown) and how much of its strength it
## uses, to step through: ‹ 3 of 8 › says where you are. Each selects its
## part and frames it with what holds it, and says why in the words pointing
## at it says (StressView.part_words) and what would fix it as the designer
## is told (StressView.fix_words). What the colours mean is folded at its
## foot.
##
## Laid out as Simulate beside it (polish5, after uxfixE): each row read
## "margin 100+ · Technic Beam 3 x 0.5 Liftarm", an engineer's word before
## the part's old spelling, under a three-row legend for a head, with
## Previous and Next that never said which was shown.
##
## Studio's stability check colours parts red and pink and lists them; on
## walk180's 3,164-part hotel this view drew everything pale with nothing to
## say it stands (bench/results/walk180-2026-10-23, A9). It reads the
## weighing the view draws (StressView.ranked), so it says what a session's
## weakest_joints says, and it costs nothing more than filling its rows when
## a weighing comes in.
##
## And for the one stepped to, past its working load or near it, the fewest
## parts that make it hold (Strengthen): a plate across the seam, a brick
## under it or a second pin, shown as a ghost where it would go, and put
## down by Strengthen as one step to undo. With From my bricks, from the
## parts the person owns, as the parts bin counts them. A model that tips
## over whole, which no joint's fix stands up, is offered a foot under the
## side it tips toward (Strengthen.find_tip) when no row past or near its
## working load is stepped to, or says plainly why there is none.
##
## Its Lift (loadtest): pressed, the part chosen next (or the one selected)
## is the one the model is lifted by, off the floor (StressView.set_lift).
## The panel then heads with what comes away, lists each thing that lets go
## with all it takes, then the joints that hold past their working load and
## the nearest letting go, and says the one stepped to in words; its own
## legend says the colours. Pressed again, the model stands again.
##
## Its Swing (swoosh), beside Lift: the same with the model swung like a toy
## by the part (StressView.set_swing, SwingTest). The heading names what
## comes away first, when and at how many studs; a row that lets go offers
## Strengthen for its joint, and once that is down the model is swung again,
## so the panel shows whether it now holds.
class_name StressPanel
extends PanelContainer

const WIDE := 300.0
## The list: every part red or amber, and the weakest of the rest to make
## this many; past MOST, how many more it leaves out.
const AT_LEAST := 8
const MOST := 100
## Room left under it for the key strip and the timeline.
const FOOT := 72.0
## Each colour as the legend shows it: the view's red and amber, and a part
## drawn faded, as clay.
const SAFE := Color(0.78, 0.76, 0.72)
## Strengthen's tooltip for a joint's fix.
const HOLDS_TIP := "Put the parts shown down: the joint then holds. One step to undo"

var view: StressView
## Main's: [param ids] selected, and framed with [param around] (part ids).
var show_part: Callable = func(_ids: Array, _around: Array) -> void: pass
## Main's: makes what finds a joint's fix and puts it down (Strengthen,
## one of Later's, compiled the first time a fix is looked for); none where
## the panel has no model to change.
var make_fixer: Callable = Callable()
## What [member make_fixer] made ([method fixer_now]).
var fixer: RefCounted = null
## Main's: called once a fix is down, as after an edit by hand.
var edited: Callable = func() -> void: pass
## Main's: what the person owns, "part/colour" -> count
## (CollectionStore.on_hand); empty with no collection.
var owned: Callable = func() -> Dictionary: return {}
## The fix for the one stepped to, once found; null while it is looked for,
## or when there is none.
var fix: RefCounted = null

## What is listed, worst first (StressView.Weak), and the one stepped to,
## -1 for none.
var entries: Array = []
var chosen: int = -1

var _close: Button
## The verdict, in a sentence; lifted, what comes away.
var _count: Label
## The count as a session's weakest_joints says it (StressView.count_words),
## for a check that the two agree; "" while weighing.
var _tally: String = ""
var _tips: Label
## Lifted or swung, what to do next; standing, its words are the table
## head's tooltip.
var _of: Label
## The table's head: what it lists, and its figure's column.
var _head: Label
var _figure_head: Label
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _row_buttons: Array[Row] = []
## What the colours mean, folded under its heading at the foot.
var _colours_head: Button
var _colours: VBoxContainer
## The table's head, its rows and its foot, shown while it lists any.
var _table_rows: Array[Control] = []
## Where nothing is near its limit (uxfixK): the list folded under its
## Details head, open once the person opens it.
var _details_head: Button
var _details_open: bool = false
var _well: bool = false
var _picks := ButtonGroup.new()
var _more: Label
var _why: Label
var _fix: Label
var _previous: Button
var _next: Button
var _at: Label
var _chips: Dictionary = {}
var _offer: Label
var _strengthen: Button
var _mine: CheckBox
var _ghost: MeshInstance3D = null
## The newest look for a fix: an older one coming in late is dropped.
var _looking: int = 0
## Whether a look for a fix is under way.
var _finding: bool = false
## Lift: its button, the two legends, and each lifted row's kind and words
## (LiftTest.Result.rows), by row.
var _lift: Button
var _swing: Button
var _legend: VBoxContainer
var _lift_legend: VBoxContainer
var _swing_legend: VBoxContainer
var _lift_rows: Array = []
## The part the lift shown is by: 0 while none is (a car lifted by its roof
## may list no row at all).
var _lifted_by: int = 0


func _ready() -> void:
	visible = false
	_build()
	var parent: Control = get_parent() as Control
	if parent != null:
		parent.resized.connect(_fit_later)
	visibility_changed.connect(func() -> void:
		if not visible:
			_forget_fix())


## The list of [param weak] (StressView.ranked), the count over it; empty
## while the weighing is still to come in. The one stepped to stays chosen
## when it is still listed.
func show_weak(weak: Array) -> void:
	_lifted_look(false)
	var was: int = (entries[chosen] as StressView.Weak).id if chosen >= 0 else 0
	var listed: Array = []
	for one: StressView.Weak in weak:
		if listed.size() >= MOST or (one.margin >= StressView.CLOSE and listed.size() >= AT_LEAST):
			break
		listed.append(one)
	entries = listed
	chosen = -1
	var weighed: bool = view != null and view.report != null
	var counted: Array = StressView.tally(weak)
	_tally = StressView.count_words(weak) if weighed else ""
	var tips: bool = false
	_tips.visible = false
	if weighed:
		for risk: Stability.Risk in view.report.risks:
			if risk.kind == "tips":
				_tips.text = "The whole model tips over: %s." % risk.message
				_tips.visible = true
				tips = true
		# A part in the air is no joint to list, and was not said here at all
		# (ux13's walk, p8): said first, as the status bar says it.
		var floating: String = Stability.floating_words(view.report.risks.filter(
			func(risk: Stability.Risk) -> bool: return risk.kind == Stability.FLOATS))
		if not floating.is_empty():
			_tips.text = "In the air: %s." % floating + ("\n" + _tips.text if _tips.visible else "")
			_tips.visible = true
	var joints: int = StressView.joints_in(view.report, view.world, view.scenery) if weighed else 0
	_count.text = verdict(weak, joints, tips) if weighed else "Weighing every joint…"
	if view != null and view.lifting:
		_count.text = "Click the part to swing the model by." if view.swinging \
			else "Click the part to lift the model by."
	_of.visible = false
	_head.text = "Weakest joints"
	_figure_head.text = "Strength used"
	_head.tooltip_text = Language.count(joints, "Weakest first, of %d joint that alone holds what is past it.",
		"Weakest first, of %d joints that each alone hold what is past them.") % joints if joints > 0 \
		else "No joint alone holds what is past it: every part is held more than one way."
	# The rows kept from one weighing to the next, each said again: made
	# afresh after every change, they were most of the time it took to show.
	while _row_buttons.size() < entries.size():
		_row_buttons.append(_row(_row_buttons.size()))
	for n: int in _row_buttons.size():
		_row_buttons[n].visible = n < entries.size()
		_row_buttons[n].set_pressed_no_signal(false)
		if n < entries.size():
			_say_row(_row_buttons[n], entries[n])
	var left: int = counted[0] + counted[1] - entries.filter(func(one: StressView.Weak) -> bool:
		return one.margin < StressView.CLOSE).size()
	_more.visible = left > 0
	_more.text = "…and %d more red or amber, not listed" % left
	# Nothing near its limit: the verdict says it holds well, and the list of
	# joints each "under 1%" is detail, folded (uxfixK, uxaudit6 item 6).
	_well = weighed and int(counted[0]) + int(counted[1]) == 0 and not tips \
		and _count.text.begins_with("Holds")
	_details_head.visible = _well and not entries.is_empty()
	_show_table(not entries.is_empty() and (not _well or _details_open))
	for n: int in entries.size():
		if (entries[n] as StressView.Weak).id == was:
			_choose(n, false)
	_say_chosen()
	_fit_later()


## Whether the model holds, in a sentence a person reads first, from
## [param weak] (StressView.ranked, worst first), the [param joints] that
## alone hold what is past them, and whether the whole model [param tips]:
## "Holds: the weakest joint carries 40% of what it can", "Too weak: 3
## joints carry more than they can, the weakest 250%". It was "0 past working
## load · 0 near it", a count with no verdict (uxaudit4, polish5).
func verdict(weak: Array, joints: int, tips: bool) -> String:
	var counted: Array = StressView.tally(weak)
	var worst: StressView.Weak = weak[0] if not weak.is_empty() else null
	if worst != null and worst.joint == null and worst.margin < StressView.WEAK:
		return "Falls: the %s stands past where it touches." % _part_name(worst.id)
	if worst != null and worst.joint != null and worst.margin < StressView.WEAK:
		if worst.joint.holds_nothing() and worst.joint.moment > 0.000001:
			return "Too weak: nothing holds the %s where it is." % _part_name(worst.id)
		var past: int = int(counted[0])
		if past > 1:
			return "Too weak: %d joints carry more than they can, the weakest %s." % [past,
				StressView.used_words(worst.joint.ratio)]
		return "Too weak: the weakest joint carries %s of what it can." % StressView.used_words(
			worst.joint.ratio)
	if tips:
		return "Tips over: every joint holds, but the whole model does not stand."
	if joints == 0 or worst == null or worst.joint == null:
		return "Holds: every part is held more than one way."
	var near: int = int(counted[1])
	if near > 1:
		return "Holds, near its limit: %d joints carry over half of what they can, the weakest %s." % [
			near, StressView.used_words(worst.joint.ratio)]
	if near == 1:
		return "Holds, near its limit: the weakest joint carries %s of what it can." % StressView.used_words(
			worst.joint.ratio)
	return "Holds well: the weakest joint carries %s of what it can." % StressView.used_words(
		worst.joint.ratio)


## Part [param id]'s one name, as the app shows it everywhere
## (PartWords.shown); "#id" for one not in the model.
func _part_name(id: int) -> String:
	var brick: BrickWorld.Brick = view.world.get_brick(id) if view != null and view.world != null else null
	if brick == null:
		return "#%d" % id
	var info: PartLibrary.PartInfo = view.library.parts.get(brick.part_id) if view.library != null else null
	return PartWords.shown(info.name, brick.part_id) if info != null else brick.part_id


## Step to the next one listed ([param by] 1) or the one before (-1), from
## the first when none is chosen; selected and framed.
func step(by: int) -> void:
	if entries.is_empty():
		return
	_choose(0 if chosen < 0 else posmod(chosen + by, entries.size()))


func _choose(n: int, framed: bool = true) -> void:
	chosen = n
	for at: int in _row_buttons.size():
		_row_buttons[at].set_pressed_no_signal(at == n)
	_say_chosen()
	if n < 0 or n >= entries.size():
		return
	_scroll.ensure_control_visible.call_deferred(_row_buttons[n])
	if framed:
		var one: StressView.Weak = entries[n]
		# Shown, not chosen to lift by.
		if view != null:
			view.framing = true
		show_part.call(one.ids, [one.around] if one.around > 0 else [])
		if view != null:
			view.framing = false


func _say_chosen() -> void:
	var one: StressView.Weak = entries[chosen] if chosen >= 0 and chosen < entries.size() else null
	_why.visible = one != null
	_fix.visible = false
	_previous.disabled = entries.size() < 2
	_next.disabled = entries.is_empty()
	# Where you are in the table, between the arrows that step through it.
	_at.text = "%d of %d" % [chosen + 1, entries.size()] if one != null \
		else ("%d listed" % entries.size() if not entries.is_empty() else "")
	if one == null and _lift_rows.is_empty() and _tips.visible:
		_look_for_fix(null)
		_fit_later()
		return
	if one == null or not _lift_rows.is_empty():
		# Swung, what comes away (at a joint, or a piece nothing joins) is
		# offered Strengthen; once that is down the model is swung again
		# (StressView.show_report), held or not.
		if one != null and one.swung_by != 0 and view != null and view.swinging:
			_why.text = str((_lift_rows[chosen] as Dictionary)["why"])
			_look_for_fix(one)
			_fit_later()
			return
		_forget_fix()
		_offer.visible = false
		_strengthen.visible = false
		_mine.visible = false
		if one != null:
			_why.text = str((_lift_rows[chosen] as Dictionary)["why"])
			_fit_later()
		return
	_why.text = view.words(one.id) if view != null else ""
	_fix.text = StressView.fix_words(one, view.library if view != null else null)
	_fix.visible = not _fix.text.is_empty()
	_look_for_fix(one)
	# Its words take room from the list, not from under the key strip.
	_fit_later()


# -- Lift (loadtest) ---------------------------------------------------------------


## What lifting showed (LiftTest.Result), listed: each thing that comes away,
## then the joints that hold past their working load, and the nearest
## letting go. Null while the part to lift by is still to be chosen; a result
## that lifted nothing says why.
func show_lift(result: RefCounted) -> void:
	_lifted_look(true)
	_tips.visible = false
	_more.visible = false
	chosen = -1
	entries = []
	_lift_rows = []
	_lifted_by = int(result.get("by")) if result != null else 0
	var swung: bool = view != null and view.swinging
	_head.text = "In the swing" if swung else "In the lift"
	_head.tooltip_text = ("What comes away first, then the joints nearest letting go" if swung
		else "What comes away, then the joints nearest letting go")
	_figure_head.text = "Strength used"
	if result == null or int(result.get("by")) == 0:
		_count.text = str(result.get("problem")) if result != null else ("Click the part to swing the "
			+ "model by." if swung else "Click the part to lift the model by.")
		_of.text = "Swing again sets it down." if swung else "Lift again sets it down."
	else:
		_count.text = result.call("headline")
		_of.text = ("Click another part to swing by it; Swing again sets it down." if swung
			else "Click another part to lift by it; Lift again sets it down.")
		_lift_rows = (result.call("rows", AT_LEAST) as Array).slice(0, MOST)
		for row: Dictionary in _lift_rows:
			var one := StressView.Weak.new()
			one.id = int(row["id"])
			one.ids = row["ids"]
			one.around = int(row["around"])
			one.margin = 0.0 if str(row["kind"]) in ["lets go", "loose", "falls"] else INF
			# Swung, what comes away and the joint it lets go at (none for a
			# piece nothing joins), for Strengthen to make hold.
			one.joint = row.get("joint")
			if swung and str(row["kind"]) in ["lets go", "loose", "falls"]:
				for id: Variant in one.ids:
					one.side[int(id)] = true
				one.swung_by = int(result.get("by"))
				one.arc = {"metres": result.get("metres"), "seconds": result.get("seconds"),
					"turn": result.get("turn")}
			entries.append(one)
	_of.visible = true
	while _row_buttons.size() < entries.size():
		_row_buttons.append(_row(_row_buttons.size()))
	for n: int in _row_buttons.size():
		_row_buttons[n].visible = n < entries.size()
		_row_buttons[n].set_pressed_no_signal(false)
		if n < entries.size():
			_say_lift_row(_row_buttons[n], _lift_rows[n])
	# What comes away in the lift is the news, never folded: the weakest
	# joints' Details head is for a model that holds well.
	_well = false
	_details_head.visible = false
	_show_table(not entries.is_empty())
	_say_chosen()
	_fit_later()


## While part [param id] is being lifted by: said in the heading.
func lifting_now(id: int) -> void:
	_lifted_look(true)
	var brick: BrickWorld.Brick = view.world.get_brick(id) if view != null else null
	_count.text = ("Swinging it by %s…" if view != null and view.swinging else "Lifting it by %s…") % (
		StressView._named(view.library, brick.part_id) if brick != null else "#%d" % id)


## The panel as lifting draws it ([param on]) or as standing does: its
## legend, and Lift or Swing pressed while the view lifts or swings.
func _lifted_look(on: bool) -> void:
	if _lift == null:
		return
	var swung: bool = view != null and view.lifting and view.swinging
	_lift.set_pressed_no_signal(view != null and view.lifting and not swung)
	_swing.set_pressed_no_signal(swung)
	_legend.visible = not on
	_lift_legend.visible = on and not swung
	_swing_legend.visible = on and swung
	if not on:
		_lift_rows = []
		_lifted_by = 0


## A lifted row: the part's one name, then what it does in the lift, or how
## much of what lets it go it carries, as the standing rows give how much of
## its strength each uses.
func _say_lift_row(button: Row, row: Dictionary) -> void:
	var kind: String = str(row["kind"])
	var name: String = _part_name(int(row["id"]))
	var more: int = (row["ids"] as Array).size() - 1
	if more > 0:
		name = "%s and %d more" % [name, more]
	var away: bool = kind in ["lets go", "loose", "falls"]
	var said: String = {"lets go": "Lets go", "loose": "Left behind", "falls": "Falls off",
		"swings": "Swings"}.get(kind, StressView.used_words(float(row["give"])))
	button.show_as(StressView.RED if away else (StressView.AMBER if kind in ["strained", "swings"] else SAFE),
		name, said, away, str(row["why"]))


## A legend of [param rows] ([colour, words] each) under [param into].
func _key(into: Control, rows: Array) -> VBoxContainer:
	var legend := VBoxContainer.new()
	legend.add_theme_constant_override("separation", 2)
	into.add_child(legend)
	for each: Array in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		legend.add_child(row)
		var chip := TextureRect.new()
		chip.texture = _chip(each[0])
		chip.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(chip)
		var words := Label.new()
		words.text = each[1]
		words.theme_type_variation = &"PanelNote"
		row.add_child(words)
	return legend


# -- Strengthen ------------------------------------------------------------------


## Look for [param one]'s fix, past its working load or near it: the one
## found for it is kept while the model is as it was. With none such
## stepped to ([param one] null, or one that holds), a model that tips
## whole is looked at for a foot.
func _look_for_fix(one: StressView.Weak) -> void:
	var can: bool = make_fixer.is_valid() and view != null and view.report != null
	if can and (one == null or one.margin >= StressView.CLOSE) and _tips.visible:
		_look_for_foot()
		return
	_strengthen.tooltip_text = HOLDS_TIP
	var wanted: bool = can and one != null and one.margin < StressView.CLOSE
	var theirs: Dictionary = owned.call() if wanted else {}
	_mine.visible = wanted and not theirs.is_empty()
	_offer.visible = wanted
	_strengthen.visible = wanted
	if not wanted:
		_forget_fix()
		return
	if fix != null and fix.weak == one.id and fix.revision == view.world.revision:
		return
	_forget_fix()
	_looking += 1
	var asked: int = _looking
	_finding = true
	_offer.text = "Looking for the fewest parts that make it hold…"
	_strengthen.disabled = true
	fixer_now()
	fixer.scenery = view.scenery
	fixer.owned = theirs if _mine.visible and _mine.button_pressed else {}
	var found: RefCounted = await fixer.find(view.report, one)
	if asked != _looking:
		return
	_finding = false
	fix = found
	if found == null:
		_offer.text = "No fix of up to three parts has room here: %s" % (
			"brace it by hand." if one.joint != null else "hold it with studs by hand.")
		_fit_later()
		return
	_offer.text = _offer_words(found)
	_strengthen.disabled = false
	_show_ghost(found)
	_fit_later()


## The foot that stands a model that tips whole (Strengthen.find_tip), or
## why there is none: the walk's tower of 2 x 4s on one corner stud said
## "the whole model tips over" here, and Strengthen offered nothing
## (APP_UX9, smalls4).
func _look_for_foot() -> void:
	var theirs: Dictionary = owned.call()
	_mine.visible = not theirs.is_empty()
	_offer.visible = true
	_strengthen.visible = true
	_strengthen.tooltip_text = "Put the parts shown down: the model then stands. One step to undo"
	if fix != null and fix.kind == "foot" and fix.revision == view.world.revision:
		return
	_forget_fix()
	_looking += 1
	var asked: int = _looking
	_finding = true
	_offer.text = "Looking for the fewest parts that stand it up…"
	_strengthen.disabled = true
	fixer_now()
	fixer.scenery = view.scenery
	fixer.owned = theirs if _mine.visible and _mine.button_pressed else {}
	var found: RefCounted = await fixer.find_tip(view.report)
	if asked != _looking:
		return
	_finding = false
	fix = found
	if found == null:
		var why: String = str(fixer.get("tip_why"))
		_offer.text = why + "." if not why.is_empty() else ""
		_offer.visible = not why.is_empty()
		_fit_later()
		return
	_offer.text = _offer_words(found)
	_strengthen.disabled = false
	_show_ghost(found)
	_fit_later()


## The fix found, as Fix it's line says it (FixOffer): why it holds, with how
## much, then what it adds, and whether it is all from the person's bricks.
## "Ties the Plate 2 x 10 to the Brick 1 x 1: then it holds 4x the load. Fix
## it adds a Plate 1 x 4 across the seam, onto the Brick 1 x 1 beside it."
func _offer_words(found: RefCounted) -> String:
	return "%s. Fix it adds %s.%s" % [str(found.get("reason")), found.what,
		"" if fixer.owned.is_empty() else (" All from your bricks." if found.mine
			else " Not all from your bricks: you have none of one left.")]


## The Strengthen that finds the fixes, made the first time one is wanted;
## null where the panel has none.
func fixer_now() -> RefCounted:
	if fixer == null and make_fixer.is_valid():
		fixer = make_fixer.call()
	return fixer


## Put the fix down, one step to undo, and the parts it adds selected.
func strengthen() -> void:
	if fix == null or fixer == null:
		return
	var put: RefCounted = fix
	var made: PackedInt64Array = fixer.place(put)
	_forget_fix()
	if made.is_empty():
		view.say.call("The model changed: its fix is looked for again")
		var one: StressView.Weak = entries[chosen] if chosen >= 0 and chosen < entries.size() else null
		if one != null or _tips.visible:
			_look_for_fix(one)
		return
	fixer.builder.selection.clear()
	for id: int in made:
		fixer.builder.selection[id] = true
	fixer.builder.selection_changed.emit(fixer.builder.selection.size())
	view.say.call(Keymap.filled("Fixed: %s — {undo|takes it back}") % put.what)
	edited.call()


func _show_ghost(found: RefCounted) -> void:
	if _ghost == null:
		_ghost = MeshInstance3D.new()
		_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fixer.builder.add_child(_ghost)
	_ghost.mesh = Later.script(&"Strengthen").ghost_mesh(found.parts, view.library)
	_ghost.visible = true


func _forget_fix() -> void:
	_looking += 1
	_finding = false
	fix = null
	if _ghost != null:
		_ghost.visible = false
	if _strengthen != null:
		_strengthen.disabled = true


## The row for the [param n]th listed.
func _row(n: int) -> Row:
	var button := Row.new()
	button.button_group = _picks
	button.pressed.connect(func() -> void: _choose(n))
	_rows.add_child(button)
	return button


## A standing row: the part's one name, and how much of its strength the
## joint that alone holds it uses; a piece on a touch past where it touches
## falls, and one nothing holds has no strength to use.
func _say_row(button: Row, one: StressView.Weak) -> void:
	var figure: String = "Falls" if one.joint == null else ("No hold" if one.joint.holds_nothing()
		and one.joint.moment > 0.000001 else StressView.used_words(one.joint.ratio))
	button.show_as(_colour_of(one), _part_name(one.id), figure, one.margin < StressView.WEAK,
		view.words(one.id) if view != null else "")


static func _colour_of(one: StressView.Weak) -> Color:
	if one.margin < StressView.WEAK:
		return StressView.RED
	return StressView.AMBER if one.margin < StressView.CLOSE else SAFE


## A square of [param colour], as the legend and each row show it.
func _chip(colour: Color) -> Texture2D:
	var key: String = colour.to_html()
	if not _chips.has(key):
		var image := Image.create(10, 10, false, Image.FORMAT_RGBA8)
		image.fill(colour)
		_chips[key] = ImageTexture.create_from_image(image)
	return _chips[key]


func _fit_later() -> void:
	_fit.call_deferred()


## The list as tall as its rows, or as the room under the panel leaves for it
## above the key strip, scrolling past that.
func _fit() -> void:
	if not visible or _scroll == null:
		return
	var parent: Control = get_parent() as Control
	var tall: float = parent.size.y if parent != null else get_viewport_rect().size.y
	_scroll.custom_minimum_size.y = 0.0
	var wanted: float = _rows.get_combined_minimum_size().y
	var others: float = get_combined_minimum_size().y
	var room: float = tall - offset_top - FOOT - others
	_scroll.custom_minimum_size.y = clampf(wanted, minf(wanted, 48.0), maxf(room, 48.0))
	reset_size()


func _build() -> void:
	# A panel of the tool column, flat on its ground (the ToolPanel role,
	# uxaudit): it drew a bordered face of its own, as four others did.
	theme_type_variation = &"ToolPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(WIDE, 0)
	# Laid out as Simulate beside it (polish5): a head (the title, Lift,
	# Swing, the verdict in a sentence), the table of the weakest joints with
	# where you are in it, what to do about the one chosen, and the colours'
	# key folded at the foot.
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "Stress"
	# The tool column's panel title, as Simulate's, Motions' and the hose's.
	title.add_theme_font_size_override("font_size", 14)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	# loadtest: Lift, the model lifted by a part.
	# Each says what it does (uxfixK): "Lift" and "Swing" alone did not.
	_lift = _button(header, "Lift by a part", func() -> void:
		if view != null:
			view.set_lift(_lift.button_pressed),
		"Lift the model by a part, off the floor: press, then click the part. What lets go comes away, red")
	_lift.toggle_mode = true
	# swoosh: Swing, the model swung like a toy by a part.
	_swing = _button(header, "Swing by a part", func() -> void:
		if view != null:
			view.set_swing(_swing.button_pressed),
		"Swing the model by a part like a toy, 1 m in half a second and a quarter turn: press, then "
			+ "click the part. What comes away first is named, red")
	_swing.toggle_mode = true
	_close = BwDialog.close_control(func() -> void:
		if view != null:
			view.set_on(false), "Stress off: every part in its own colour again (View, Stress)")
	header.add_child(_close)
	# The verdict, in a sentence, first; what tips or floats under it.
	_count = _words(column, 1.0)
	_tips = _words(column, 1.0)
	_tips.theme_type_variation = &"FieldError"
	_tips.visible = false
	_of = _words(column, 0.6)
	column.add_child(HSeparator.new())
	# Where it holds well, the table folded under this head.
	_details_head = Button.new()
	_details_head.name = "stress_details"
	_details_head.text = "Details: the weakest joints"
	_details_head.theme_type_variation = &"QuietButton"
	_details_head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_details_head.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_details_head.focus_mode = Control.FOCUS_NONE
	_details_head.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_details_head.tooltip_text = "Every joint that alone holds what is past it, the weakest first"
	_details_head.visible = false
	_details_head.pressed.connect(func() -> void: open_details(not _details_open))
	column.add_child(_details_head)
	# The table: its head names what it lists and its figure, and steps
	# through it at its foot, saying where you are.
	var head := HBoxContainer.new()
	_table_rows.append(head)
	head.theme_type_variation = &"ButtonRow"
	column.add_child(head)
	_head = Label.new()
	_head.theme_type_variation = &"SectionHeader"
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.mouse_filter = Control.MOUSE_FILTER_PASS
	head.add_child(_head)
	_figure_head = Label.new()
	_figure_head.theme_type_variation = &"SectionHeader"
	_figure_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_figure_head.tooltip_text = ("How much of what its joint can hold each carries: past 100% it is "
		+ "past its working load, red; past 50%, amber")
	_figure_head.mouse_filter = Control.MOUSE_FILTER_PASS
	head.add_child(_figure_head)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 0)
	_scroll.add_child(_rows)
	var steps := HBoxContainer.new()
	steps.theme_type_variation = &"ButtonRow"
	column.add_child(steps)
	_table_rows.append_array([_scroll, steps])
	_more = _words(steps, 0.6)
	_more.custom_minimum_size.x = 0.0
	_more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_previous = _step_button(steps, &"chevron_left", "Previous joint", func() -> void: step(-1),
		"The joint before this one in the table, selected and in view")
	_at = Label.new()
	_at.theme_type_variation = &"StatusText"
	_at.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_at.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_at.custom_minimum_size.x = 64.0
	steps.add_child(_at)
	_next = _step_button(steps, &"chevron_right", "Next joint", func() -> void: step(1),
		"The next weakest joint, selected and in view")
	_why = _words(column, 1.0)
	_fix = _words(column, 0.8)
	_offer = _words(column, 1.0)
	_offer.visible = false
	var fixing := HBoxContainer.new()
	fixing.theme_type_variation = &"ButtonRow"
	column.add_child(fixing)
	# Fix it, as the line Check stability and Simple offer is (FixOffer): one
	# name for one act.
	_strengthen = _button(fixing, "Fix it", strengthen, HOLDS_TIP)
	_strengthen.visible = false
	_strengthen.disabled = true
	_mine = CheckBox.new()
	_mine.text = "From my bricks"
	_mine.tooltip_text = "Make the fix of parts you own, in colours you have one of left"
	_mine.focus_mode = Control.FOCUS_NONE
	_mine.visible = false
	_mine.toggled.connect(func(_on: bool) -> void:
		_forget_fix()
		var one: StressView.Weak = entries[chosen] if chosen >= 0 and chosen < entries.size() else null
		if one != null or _tips.visible:
			_look_for_fix(one))
	fixing.add_child(_mine)
	column.add_child(HSeparator.new())
	# What the colours mean, folded: a three-row key was the panel's head.
	_colours_head = Button.new()
	_colours_head.name = "stress_fold_colours"
	_colours_head.text = "What the colours mean"
	_colours_head.tooltip_text = "The key to the colours Stress draws the model in"
	_colours_head.theme_type_variation = &"QuietButton"
	_colours_head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_colours_head.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_colours_head.focus_mode = Control.FOCUS_NONE
	_colours_head.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	column.add_child(_colours_head)
	_colours = VBoxContainer.new()
	_colours.visible = false
	column.add_child(_colours)
	_colours_head.pressed.connect(func() -> void: unfold_colours(not _colours.visible))
	_colours_head.theme_changed.connect(_chevron)
	_legend = _key(_colours, [[StressView.RED, "Past its working load: the first to give"],
			[StressView.AMBER, "Near it: holds it less than twice over"],
			[SAFE, "Holds it twice over, or shares its load: faded"]])
	_lift_legend = _key(_colours, [[StressView.LIFTED, "In the hand: the part it is lifted by"],
			[StressView.RED, "Comes away: a joint lets go, or nothing holds it"],
			[StressView.AMBER, "Holds past its working load, or swings on a pin"],
			[SAFE, "Holds: faded"]])
	_lift_legend.visible = false
	_swing_legend = _key(_colours, [[StressView.LIFTED, "In the hand: the part it is swung by"],
			[StressView.RED, "Comes away in the swing: a joint lets go"],
			[StressView.AMBER, "Holds past its working load at its worst, or swings on a pin"],
			[SAFE, "Holds through the swing: faded"]])
	_swing_legend.visible = false
	# Its chevron now: the theme's first change came before this was built,
	# and a dark start had a heading with no chevron (light changed it after).
	_chevron()
	show_weak([])


## The table shown ([param shown]) or put away with its head and its foot.
func _show_table(shown: bool) -> void:
	for each: Control in _table_rows:
		each.visible = shown
	if _details_head != null:
		_details_head.icon = _details_head.get_theme_icon(&"chevron_up" if shown else &"chevron_down",
			&"BwIcons")


## The weakest joints opened ([param open]) or folded under Details, where
## the model holds well.
func open_details(open: bool) -> void:
	_details_open = open
	_show_table(not entries.is_empty() and (not _well or _details_open))
	_fit_later()


## The colours' key opened ([param open]) or folded, its chevron turned.
func unfold_colours(open: bool) -> void:
	_colours.visible = open
	_chevron()
	_fit_later()


func _chevron() -> void:
	_colours_head.icon = _colours_head.get_theme_icon(&"chevron_up" if _colours.visible else &"chevron_down",
		&"BwIcons")


func _words(into: Control, alpha: float) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDE - 28.0, 0)
	# Words sized by the theme's roles, quieter ones in its soft or faint
	# ink, never a fade of it; only the title keeps the tool column's size.
	label.theme_type_variation = BwTheme.words_role(alpha)
	into.add_child(label)
	return label


func _button(into: Control, words: String, action: Callable, tip: String) -> Button:
	var button := Button.new()
	button.text = words
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	into.add_child(button)
	return button


## An arrow that steps through the table: the theme's [param icon] alone,
## named [param words] for a screen reader.
func _step_button(into: Control, icon: StringName, words: String, action: Callable, tip: String) -> Button:
	var button := _button(into, "", action, tip)
	button.theme_type_variation = &"IconButton"
	button.accessibility_name = words
	button.icon = button.get_theme_icon(icon, &"BwIcons")
	button.theme_changed.connect(func() -> void: button.icon = button.get_theme_icon(icon, &"BwIcons"))
	return button


## A row of the table, drawn on the design system's ListRow, the chosen in
## the accent's tint: the colour its part is drawn in, the part's one name
## cut short with an ellipsis before the figure, never under it, and the
## figure (how much of its strength it uses; lifted, what it does) at the
## right, in the theme's bad when the joint is past it or the part comes
## away.
class Row extends Button:
	var chip: Color = Color.WHITE
	var said: String = ""
	var figure: String = ""
	var bad: bool = false

	func _init() -> void:
		theme_type_variation = &"ListRow"
		toggle_mode = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _notification(what: int) -> void:
		# A line of the row's type and its room above and below: the size
		# scale's 28 at a desk, a finger's 44 in the touch theme.
		if what == NOTIFICATION_THEME_CHANGED:
			var box: StyleBox = get_theme_stylebox(&"normal")
			custom_minimum_size.y = get_theme_font(&"font").get_height(get_theme_font_size(&"font_size")) \
				+ box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM)

	## Shown as [param colour]'s chip, [param name], [param how] at the
	## right ([param is_bad] in the bad), and [param tip] under the pointer.
	func show_as(colour: Color, name: String, how: String, is_bad: bool, tip: String) -> void:
		chip = colour
		said = name
		figure = how
		bad = is_bad
		tooltip_text = tip
		accessibility_name = "%s, %s" % [name, how]
		queue_redraw()

	## What it reads, as a person would: "Technic Axle 2 · 12%".
	func words() -> String:
		return "%s · %s" % [said, figure]

	func _draw() -> void:
		var box: StyleBox = get_theme_stylebox(&"normal")
		var left: float = box.get_margin(SIDE_LEFT)
		var right: float = size.x - box.get_margin(SIDE_RIGHT)
		var font: Font = get_theme_font(&"font")
		var font_size: int = get_theme_font_size(&"font_size")
		var ink: Color = get_theme_color(&"font_pressed_color" if button_pressed else &"font_color")
		var side: float = 10.0
		var chip_at := Rect2(left, roundf((size.y - side) * 0.5), side, side)
		draw_rect(chip_at, chip)
		# Edged in a grey seen on light and dark alike, as Simulate's key.
		draw_rect(chip_at.grow(-0.5), Color(0.5, 0.5, 0.5), false, 1.0)
		var shown: String = tr(figure)
		var wide: float = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var top: float = (size.y - font.get_height(font_size)) * 0.5
		draw_string(font, Vector2(right - wide, top + font.get_ascent(font_size)), shown,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
			get_theme_color(&"font_color", &"FieldError" if bad else &"StatusText"))
		var x: float = chip_at.end.x + 8.0
		var line := TextLine.new()
		line.add_string(tr(said), font, font_size)
		line.width = maxf(1.0, right - wide - 12.0 - x)
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.draw(get_canvas_item(), Vector2(x, top), ink)


## What it shows, for a probe to read as a person would.
func fields() -> Dictionary:
	var rows: Array = []
	for n: int in entries.size():
		rows.append(_row_buttons[n].words())
	return {"count": _count.text, "tally": _tally, "head": _head.text, "colours": _colours.visible,
		"tips": _tips.text if _tips.visible else "", "of": _of.text,
		"rows": rows, "more": _more.text if _more.visible else "",
		"why": _why.text if _why.visible else "", "fix": _fix.text if _fix.visible else "",
		"at": _at.text, "offer": _offer.text if _offer.visible else "",
		"strengthen": _strengthen.visible and not _strengthen.disabled,
		"finding": _finding, "mine": _mine.visible and _mine.button_pressed,
		"lift": _lift.button_pressed, "lifted": _lifted_by != 0, "swing": _swing.button_pressed,
		"kinds": _lift_rows.map(func(row: Dictionary) -> String: return str(row["kind"]))}


## Where each control is, for a probe or a browser test to press.
func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	var out: Dictionary = {"stress_close": _close, "stress_lift": _lift, "stress_swing": _swing,
		"stress_previous": _previous,
		"stress_next": _next, "stress_strengthen": _strengthen, "stress_mine": _mine,
		"stress_colours": _colours_head, "stress_details": _details_head}
	for n: int in mini(entries.size(), 12):
		out["stress_row_%d" % n] = _row_buttons[n]
	return out
