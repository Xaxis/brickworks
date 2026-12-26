## The model's steps as a list a builder works from (uxfixG, uxaudit4 #6): the
## left panel's Steps page at a desk and the Parts sheet's Steps tab on a
## phone. A row a step: its picture as the booklet draws it (StepPictures),
## "Step 3" and how many parts, and those parts as the parts browser's
## pictures with how many of each, as a booklet's parts box shows them. A
## press goes to that step (the timeline follows); the step the timeline
## shows is the row lit, followed into sight as it plays. It was "Step 1 · 4
## parts" in words alone, beside a timeline and a booklet that have pictures.
##
## Each row is one Button in the design system's ListRow, drawing its own
## pictures and words (Row): a hundred steps are a hundred nodes, made in a
## few milliseconds. Pictures are drawn only for the rows in sight, nearest
## first, as the parts browser's are (PartThumbnails), and come in as they land.
##
## Its steps are the model's steps, counted as the timeline counts them
## (uxaudit9 #6): a sub-assembly built in steps of its own (a booklet's
## callout box) is one step of the model, the one that puts it on, "Step 6 ·
## Crank goes in" with its picture, and its own steps are rows nested under it,
## folded until that step is shown or its "Built in 3 steps" line is pressed.
## The tab said "151 steps" beside a timeline's "Step 40 of 87", and the step
## that puts the crank on read "Step 6 · 0 parts".
##
## The plan is the booklet's (the author's steps when the model has them,
## Instructions.plan): worked out at once for a small model, a light slice a
## frame for a big one (Instructions.plan_paced), and ahead of time once a model
## opens, so the list opens at once with its rows. A 1,073-part train's plan
## is 1.5 to 2 s of work (10194-1): worked out on the press, the tab held the
## window that long. While a changed model's steps are worked out again the
## rows it had stay, and the line over them says so.
extends BwScroll

const StepPicturesScript := preload("res://src/ui/studio/step_pictures.gd")
const BrickShape := preload("res://src/ui/studio/brick_shape.gd")

## The steps of a model this small are worked out on the spot (a few ms).
const AT_ONCE_MOST := 120
## The steps of a model this big are worked out ahead, once it opens, so the
## list opens with them; a bigger one's when the list is shown.
const AHEAD_MOST := 2500
## How long the model stands still after a change before its steps are worked
## out again while the list shows, ms.
const SETTLE_MS := 400

## Whose model: the world, the parts and the baseplate are read from it each
## time (a window's documents move them, DocRebind).
var shell: Shell
## The timeline (StepsBar), or null: its steps while it is up, numbered as it
## numbers them, and the step it shows lit.
var timeline: Callable
## A row pressed: [code]show_step.call(number, inside)[/code], the timeline
## shown on that step (inside: a callout's step, 0 for the main build's).
var show_step: Callable
## Laid out for a finger (the phone's Parts sheet): rows and pictures larger.
var finger: bool = false
## The window's units to a point: a phone's sheet is laid out in units a
## point is several of (PhoneShell.p), a desk's in points.
var point: float = 1.0
## The parts' pictures (Main's), as the parts browser draws them.
var thumbnails: PartThumbnails

## The plan the rows are of, and what it was worked out for: [the world's
## instance, its revision].
var _plan: Array = []
var _plan_key: Array = []
var _planning_key: Array = []
var _job: Working.Job = null
var _note: Label
var _list: VBoxContainer
var _rows: Array[Row] = []
var _pictures: Node
## When the model last changed while the list showed, ms; 0 for no change owed.
var _changed_at: int = 0
var _lit: Row = null
## How long the last opening took to show its rows, ms (a check reads it).
var opened_ms: float = -1.0

## The rows were made (a check waits on it).
signal filled


func _init() -> void:
	name = "StepsList"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.theme_type_variation = &"PanelPadScrolled"
	# The bar's kept room and its gutter are the rows' right margin, the
	# bar at the panel's edge (BwScroll): with a whole pad too the rows
	# stood twice as far from the right as from the left.
	add_child(pad)
	var column := VBoxContainer.new()
	column.theme_type_variation = &"ToolGroupRow"
	pad.add_child(column)
	_note = Label.new()
	_note.name = "StepsNote"
	_note.theme_type_variation = &"PanelNote"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_note)
	_list = VBoxContainer.new()
	_list.name = "StepsRows"
	_list.add_theme_constant_override("separation", 2)
	column.add_child(_list)
	_pictures = StepPicturesScript.new()
	_pictures.name = "StepPictures"
	_pictures.library = shell.library
	_pictures.drawn.connect(_picture_came)
	add_child(_pictures)
	get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _ask_pictures())
	resized.connect(_ask_pictures)
	if thumbnails != null:
		thumbnails.picture_drawn.connect(_part_came)
	shell.world.rebuilt.connect(_on_rebuilt)
	shell.store.loaded.connect(func(_name: String, _bricks: int) -> void: _ahead.call_deferred())
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _list != null:
		set_process(is_visible_in_tree())
		_ask_soon()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _list != null:
		# A step's title, count and tip are put together in the language of
		# the moment: made again in the one chosen ("Étape 1: …" stayed French
		# under Spanish and English, polish7), now or as the list next shows.
		_remake = true
		if is_visible_in_tree():
			_refresh.call_deferred()


## The rows' pictures asked for once they are laid out, a frame on: asked
## before, every row stood at the top and all of them were "in sight".
func _ask_soon() -> void:
	if is_inside_tree() and not get_tree().process_frame.is_connected(_ask_pictures):
		get_tree().process_frame.connect(_ask_pictures, CONNECT_ONE_SHOT)


## Shown: its rows made for the model as it stands, or those it has kept while
## they are worked out again.
func open() -> void:
	var began: int = Time.get_ticks_usec()
	set_process(is_visible_in_tree())
	# Edits made while it was away (a step named on the timeline) shown.
	if shell.builder != null and _edits_seen >= 0 and shell.builder.history_depth() != _edits_seen:
		_remake = true
	_refresh()
	opened_ms = (Time.get_ticks_usec() - began) / 1000.0


## How many steps are listed, and whether they are the model's as it stands:
## rows (every row, nested ones too), steps (the model's, the count the note
## says), nested (rows inside a sub-assembly's step) and shown of them, and
## how many rows say they put no part on ("0 parts").
func state() -> Dictionary:
	var steps: int = 0
	var shown_nested: int = 0
	var none: int = 0
	for row: Row in _rows:
		if row.depth == 0:
			steps += 1
		elif row.visible:
			shown_nested += 1
		if row.parts == 0:
			none += 1
	return {"rows": _rows.size(), "current": _plan_key == _key_now() and _job == null,
		"note": _note.text if _note != null else "", "lit": _lit.number if _lit != null else -1,
		"pictures": _pictures.get("made") if _pictures != null else 0,
		"steps": steps, "nested": _rows.size() - steps, "nested_shown": shown_nested, "no_parts": none,
		"first_picture_ms": first_picture_ms}


## Every row in sight by the name a check presses it by: a folded step's own
## steps are not there to press.
func rows_by_name() -> Dictionary:
	var out: Dictionary = {}
	for row: Row in _rows:
		if row.visible:
			out[str(row.name)] = row
	return out


func _key_now() -> Array:
	return [shell.world.get_instance_id(), shell.world.revision]


func _timeline() -> Node:
	return timeline.call() as Node if timeline.is_valid() else null


func _refresh() -> void:
	var key: Array = _key_now()
	var steps_bar: Node = _timeline()
	if steps_bar != null and steps_bar.visible:
		var shown: Array = steps_bar.call("steps")
		if _remake or key != _plan_key or shown != _plan or _rows.size() != shown.size():
			_remake = false
			_show(shown, key)
		return
	# Without the timeline, an edit's steps are the plan worked out again.
	if _remake:
		_remake = false
		_plan_key = []
	if key == _plan_key:
		if _rows.size() != _plan.size():
			_show(_plan, key)
		return
	if _count() <= AT_ONCE_MOST:
		_show(Instructions.plan(shell.world, shell.library, shell.store.scenery, {}, true), key)
		return
	# The rows of the plan it had stay while the model's are worked out.
	if _rows.size() != _plan.size():
		_show(_plan, _plan_key)
	_note.text = tr("Working out the steps…") if _plan.is_empty() else tr("Updating the steps…")
	_plan_paced(key)


func _count() -> int:
	return maxi(0, shell.world.brick_count() - shell.store.scenery.size())


## The steps worked out a light slice a frame (FramePace's share), the rows
## made of them when they are done, if the model is still as it was.
func _plan_paced(key: Array) -> void:
	if key == _planning_key:
		return
	if _job != null:
		_job.cancel()
	_planning_key = key
	var job := Working.Job.new()
	job.can_cancel = true
	job.slices_of(FramePace.LIGHT_US, FramePace.LIGHT_SHARE)
	job.first_slice(0)
	_job = job
	var steps: Array[Instructions.Step] = await Instructions.plan_paced(shell.world, shell.library,
		shell.store.scenery, {}, job, true)
	if job.cancelled or not is_instance_valid(self):
		return
	_job = null
	_planning_key = []
	if key != _key_now():
		# Changed meanwhile: worked out again while it shows.
		if is_visible_in_tree():
			_changed_at = Time.get_ticks_msec()
		return
	_plan = steps
	_plan_key = key
	if is_visible_in_tree():
		_show(steps, key)


## A model opened: its steps worked out ahead, so the list opens with them.
func _ahead() -> void:
	if not is_instance_valid(self) or shell == null:
		return
	var bricks: int = _count()
	if bricks <= AT_ONCE_MOST or bricks > AHEAD_MOST or _key_now() == _plan_key:
		return
	_plan_paced(_key_now())


func _on_rebuilt(_bricks: int, _batches: int, _triangles: int) -> void:
	if is_visible_in_tree() and _key_now() != _plan_key:
		_changed_at = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	# An edit or an undo while the list shows (a step merged, named, moved
	# from its own menu or the timeline): its rows made again once the
	# timeline has its steps, its pictures kept. A step edit moves no part,
	# so the world's rebuild never said it, and a merge from a row's menu
	# left the list a row too many (uxaudit6 #3).
	var depth: int = shell.builder.history_depth() if shell.builder != null else -1
	if depth != _edits_seen:
		if _edits_seen >= 0:
			_changed_at = Time.get_ticks_msec()
			_remake = true
		_edits_seen = depth
	if _changed_at > 0 and Time.get_ticks_msec() - _changed_at >= SETTLE_MS:
		_changed_at = 0
		_refresh()
	_light_shown()


## The undo history's depth when the rows were last made (-1 before any).
var _edits_seen: int = -1
## The rows owed again whatever the plan's key says: an edit changed the steps.
var _remake: bool = false


## The rows of [param steps], made again.
func _show(steps: Array, key: Array) -> void:
	_plan = steps
	_plan_key = key
	_lit = null
	for row: Row in _rows:
		_list.remove_child(row)
		row.queue_free()
	_rows.clear()
	if _note == null:
		return
	_pictures.call("use", shell.world, steps, key)
	var big: float = (64.0 if finger else 52.0) * point
	var small: float = (28.0 if finger else 22.0) * point
	# A callout's steps by its number, to nest under the step that puts it on.
	var inside: Dictionary = {}
	for index: int in steps.size():
		var step: Instructions.Step = steps[index]
		var row := Row.new()
		row.index = index
		row.number = step.number
		row.inside = step.callout_step
		row.name = "step_row_%d" % step.number if step.callout_step == 0 \
			else "step_row_%d_%d" % [step.number, step.callout_step]
		row.big = big
		row.small = small
		row.thumbnails = thumbnails
		row.pictures = _pictures
		row.title = tr("Step %d") % step.number
		row.lots = _lots_of(step)
		var parts: int = 0
		for lot: Array in row.lots:
			parts += int(lot[2])
		if step.callout_step > 0:
			# Nested under its step, which says the number: the sub-assembly's
			# own count.
			row.title = "%s %d/%d" % [step.assembly, step.callout_step, step.callout_steps]
			row.depth = 1
			if not inside.has(step.callout):
				inside[step.callout] = []
			(inside[step.callout] as Array).append(row)
		elif step.attaches():
			# The step that puts the built sub-assembly on, its copies' parts
			# counted with the loose ones beside it: it was "0 parts".
			var what: String = step.assembly + (" (%dx)" % step.times if step.times > 1 else "")
			row.title += "  ·  " + tr("%s goes in") % what
			for copy: PackedInt64Array in step.copies:
				parts += copy.size()
			for kid: Row in inside.get(step.callout, []):
				kid.parent = row
				row.kids.append(kid)
		elif not step.name.is_empty():
			row.title += "  ·  " + step.name
		row.parts = parts
		# In English, said in the language as the row draws it: tr_n finds no
		# plural in the app's own Translation (Language.Words), so "61 parts"
		# was drawn in every language (polish7's pictures of the Steps page).
		row.said = Language.count(parts, "%d part", "%d parts") % parts
		row.tooltip_text = "%s: %s" % [row.title, ", ".join(row.lots.map(func(lot: Array) -> String:
			return "%d × %s" % [int(lot[2]), str(lot[3])]))] if not row.lots.is_empty() else row.title
		row.accessibility_name = row.tooltip_text
		# One list and the timeline one model (uxaudit6 #3): its menu is the
		# timeline's own (Commands.CONTEXT "step"), its name typed in place.
		row.tooltip_text += "\n" + tr("Right-click for the step's edits; double-click to name it")
		row.pressed.connect(_pressed.bind(row))
		row.asked.connect(_menu_of.bind(row))
		row.rename_wanted.connect(rename.bind(row))
		row.fold_pressed.connect(_fold.bind(row))
		_rows.append(row)
	# In the list as a tree: each step of the model, then the steps of what it
	# puts on, under it. A callout whose step was not found stands alone.
	var steps_said: int = 0
	for row: Row in _rows:
		if row.depth == 1 and row.parent != null:
			continue
		_list.add_child(row)
		steps_said += 1 if row.depth == 0 else 0
		for kid: Row in row.kids:
			_list.add_child(kid)
	_note.text = tr("No parts yet: the steps come as the model is built.") if steps.is_empty() \
		else Language.count(steps_said, "%d step", "%d steps") % steps_said
	_folds.clear()
	_shown_at = Time.get_ticks_msec()
	first_picture_ms = -1
	_light_shown()
	_refold()
	_ask_soon()
	filled.emit()


## Folds a person set by a step's "Built in N steps" line: the callout's
## step number -> shown. A step with none shows its own steps while the
## timeline is on one of them or on it.
var _folds: Dictionary = {}
## When the rows were last made, and how long after the first picture of a
## row in sight came, ms (-1 till then), for a check.
var _shown_at: int = 0
var first_picture_ms: int = -1


## Each sub-assembly's steps shown or folded under the step that puts it on.
func _refold() -> void:
	var any: bool = false
	for row: Row in _rows:
		if row.kids.is_empty():
			continue
		var auto: bool = _lit != null and (_lit == row or _lit.parent == row)
		var open: bool = bool(_folds.get(row.number, auto))
		if row.open != open:
			row.open = open
			row.queue_redraw()
		for kid: Row in row.kids:
			if kid.visible != open:
				kid.visible = open
				any = true
	if any:
		_ask_soon()


## A step's "Built in N steps" line pressed: its own steps shown or folded.
func _fold(row: Row) -> void:
	_folds[row.number] = not row.open
	_refold()


## A step's parts as a booklet's box lists them: by part and colour, the most
## first, each [part, colour, how many, its name].
func _lots_of(step: Instructions.Step) -> Array:
	var counted: Dictionary = {}
	var ids: PackedInt64Array = step.shown_ids if step.callout_step > 0 and not step.shown_ids.is_empty() \
		else step.brick_ids
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = shell.world.get_brick(brick_id)
		if brick == null:
			continue
		var key: String = "%s|%d" % [brick.part_id, brick.color_code]
		if not counted.has(key):
			var info: PartLibrary.PartInfo = shell.library.parts.get(brick.part_id)
			counted[key] = [brick.part_id, brick.color_code, 0,
				PartsBin.said_name(info) if info != null else brick.part_id]
		counted[key][2] = int(counted[key][2]) + 1
	var out: Array = counted.values()
	out.sort_custom(func(a: Array, b: Array) -> bool: return int(a[2]) > int(b[2]))
	return out


func _pressed(row: Row) -> void:
	_light(row)
	if show_step.is_valid():
		show_step.call(row.number, row.inside)


## A row right-clicked, or held under a finger: the timeline goes to its
## step, then the step's menu opens at [param at], the timeline's own
## (Shell.open_context "step": name, new, move, earlier, later, merge,
## delete), so the list and the timeline edit the same steps the same way.
func _menu_of(at: Vector2, row: Row) -> void:
	_light(row)
	if show_step.is_valid():
		await show_step.call(row.number, row.inside)
	if is_instance_valid(self) and shell != null:
		shell.open_context(at, "step")


## The step's name typed in place over [param row]'s title: Return or a click
## away keeps it, Escape leaves it as it was. One undo, through the timeline's
## naming (StepsBar.name_step), as Name the step… is.
func rename(row: Row) -> void:
	if not is_instance_valid(row) or row.index >= _plan.size():
		return
	_light(row)
	var step: Instructions.Step = _plan[row.index]
	var field := LineEdit.new()
	field.name = "StepName"
	field.text = step.name
	field.placeholder_text = tr("Name this step")
	field.max_length = BookletLooks.NAME_MOST
	field.select_all_on_focus = true
	field.accessibility_name = tr("The name of step %d") % step.number
	row.add_child(field)
	var left: float = row.tile_rect().end.x + row.big * 0.2
	field.position = Vector2(left, 2.0)
	field.size = Vector2(maxf(row.size.x - left - 8.0, 60.0), field.get_combined_minimum_size().y)
	var done: Array = [false]
	var finish: Callable = func(keep: bool) -> void:
		if done[0] or not is_instance_valid(field):
			return
		done[0] = true
		var typed: String = field.text
		field.queue_free()
		# Words typed for this step of this model only: a list planned again
		# meanwhile (another model opened, an edit) has other steps, and the
		# focus leaving as the row goes must not name one of them.
		var still: bool = is_instance_valid(row) and row.index < _plan.size() \
			and _plan[row.index] == step
		if keep and still and typed.strip_edges() != step.name:
			var steps_bar: Node = _timeline()
			if steps_bar != null:
				steps_bar.call("name_step", step, typed)
	field.text_submitted.connect(func(_text: String) -> void: finish.call(true))
	field.focus_exited.connect(func() -> void: finish.call(true))
	field.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel"):
			field.accept_event()
			finish.call(false))
	field.grab_focus()
	renaming = field


## The name being typed in place, while it is (a check reads it).
var renaming: LineEdit


## F2 names the lit step in place while the pointer is over the list or the
## keys are in it, before the app's own F2 (Rename the sub-assembly).
func _shortcut_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_F2 or key.shift_pressed \
			or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	if _lit == null or not is_visible_in_tree():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if not get_global_rect().has_point(get_global_mouse_position()) \
			and not (focused != null and is_ancestor_of(focused)):
		return
	get_viewport().set_input_as_handled()
	rename(_lit)


## The row of the step the timeline shows lit, and brought into sight as the
## timeline moves on; none while it is down.
func _light_shown() -> void:
	var steps_bar: Node = _timeline()
	var step: Instructions.Step = steps_bar.call("current_step") if steps_bar != null \
		and steps_bar.visible else null
	var row: Row = null
	if step != null:
		for one: Row in _rows:
			if one.number == step.number and one.inside == step.callout_step:
				row = one
				break
	if row != _lit:
		_light(row)
		if row != null:
			# Once laid out: a row made or unfolded this frame has no place
			# yet. Its pictures are asked for once it is in sight, not those of
			# the rows at the top it scrolls away from.
			_bringing = true
			_bring_into_sight.call_deferred(row)


## A lit row being scrolled into sight: the rows' pictures are asked for once
## it is there.
var _bringing: bool = false


func _bring_into_sight(row: Row) -> void:
	if is_inside_tree():
		await get_tree().process_frame
	_bringing = false
	if is_instance_valid(row) and row.is_inside_tree() and row.visible:
		ensure_control_visible(row)
	_ask_pictures()


func _light(row: Row) -> void:
	for one: Row in _rows:
		one.set_pressed_no_signal(one == row)
	_lit = row
	# Its sub-assembly's steps shown while it is one of them or the step that
	# puts it on, whatever its fold said before.
	var holder: Row = (row.parent if row.parent != null else row) if row != null else null
	if holder != null:
		_folds.erase(holder.number)
	_refold()


## The rows in sight and a screen's either side ask for their pictures,
## those in sight first.
func _ask_pictures() -> void:
	if _rows.is_empty() or not is_visible_in_tree() or _bringing:
		return
	var top: float = scroll_vertical
	var bottom: float = top + size.y
	var shown: Array = []
	var near: Array = []
	# Top down as they stand, a folded step's own steps not at all.
	for child: Node in _list.get_children():
		var row: Row = child as Row
		if row == null or not row.visible:
			continue
		var y: float = row.position.y + _list.position.y
		var end: float = y + row.size.y
		if end >= top and y <= bottom:
			shown.append(row.index)
			row.ask_parts()
		elif end >= top - size.y and y <= bottom + size.y:
			near.append(row.index)
	_pictures.call("want", shown + near)


func _picture_came(index: int) -> void:
	if index >= 0 and index < _rows.size():
		_rows[index].queue_redraw()
		if first_picture_ms < 0:
			first_picture_ms = Time.get_ticks_msec() - _shown_at


func _part_came(_key: String) -> void:
	if not is_visible_in_tree():
		return
	var top: float = scroll_vertical
	for row: Row in _rows:
		if not row.visible:
			continue
		var y: float = row.position.y + _list.position.y
		if y + row.size.y >= top and y <= top + size.y:
			row.queue_redraw()


## A step's row: the design system's ListRow, lit while its step shows, with
## its picture, its words and its parts drawn on it.
class Row extends Button:
	var index: int = 0
	var number: int = 0
	var inside: int = 0
	var title: String = ""
	var said: String = ""
	## [part, colour, how many, name] each.
	var lots: Array = []
	var big: float = 52.0
	var small: float = 22.0
	var thumbnails: PartThumbnails
	var pictures: Node
	## How many parts it puts on (a sub-assembly's with the step that puts it
	## on).
	var parts: int = 0
	## 0 a step of the model; 1 a step of a sub-assembly, nested under
	## [member parent], the model's step that puts it on.
	var depth: int = 0
	var parent: Row = null
	## A model's step that puts a sub-assembly on: that sub-assembly's own
	## steps, nested under it, and whether they are shown.
	var kids: Array[Row] = []
	var open: bool = false
	## Right-clicked, or held a moment under a finger: the step's menu, at
	## [param at] in the window.
	signal asked(at: Vector2)
	## Its "Built in N steps" line pressed: its own steps shown or folded.
	signal fold_pressed
	## Double-clicked: its name typed in place.
	signal rename_wanted
	## How long a finger holds a row for its menu, as the model's parts are.
	const HOLD_S := 0.5
	## Held down now, and when (a finger's hold opens the menu).
	var _down_at: int = -1
	var _down_where: Vector2 = Vector2.ZERO
	## The hold opened the menu: its release is no press.
	var _held_open: bool = false

	func _init() -> void:
		theme_type_variation = &"ListRow"
		toggle_mode = true
		focus_mode = Control.FOCUS_ACCESSIBILITY
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _ready() -> void:
		var box: StyleBox = get_theme_stylebox(&"normal")
		custom_minimum_size.y = big + box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM)
		set_process(false)

	## A right-click, a double-click and a finger's hold, before the button
	## takes the press: the menu, the name in place, the menu.
	func _gui_input(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		# Its "Built in N steps" line folds its own steps, and goes to no step.
		if button != null and button.button_index == MOUSE_BUTTON_LEFT and not kids.is_empty() \
				and fold_rect().has_point(button.position):
			accept_event()
			_down_at = -1
			if not button.pressed:
				fold_pressed.emit()
			return
		if button != null and button.button_index == MOUSE_BUTTON_RIGHT:
			accept_event()
			if not button.pressed:
				asked.emit(button.global_position)
			return
		if button != null and button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed and button.double_click:
				accept_event()
				_down_at = -1
				rename_wanted.emit()
				return
			if button.pressed:
				_held_open = false
				# A finger's hold (a touch, or a phone's or tablet's layout);
				# a mouse has its right button.
				if Phone.on() or button.device == InputEvent.DEVICE_ID_EMULATION:
					_down_at = Time.get_ticks_msec()
					_down_where = button.global_position
					set_process(true)
				return
			_down_at = -1
			if _held_open:
				_held_open = false
				accept_event()
			return
		var moved := event as InputEventMouseMotion
		# A finger that moves is scrolling the list, not holding a row.
		if moved != null and _down_at >= 0 and moved.global_position.distance_to(_down_where) > 10.0:
			_down_at = -1

	func _process(_delta: float) -> void:
		if _down_at < 0:
			set_process(false)
			return
		if Time.get_ticks_msec() - _down_at >= int(HOLD_S * 1000.0):
			_down_at = -1
			_held_open = true
			set_process(false)
			asked.emit(_down_where)

	## Its parts' pictures asked for, now it is in sight.
	func ask_parts() -> void:
		if thumbnails == null:
			return
		for lot: Array in lots:
			# Taken from the open model's sheet of pictures at once (LotPictures).
			if thumbnails.request(str(lot[0]), int(lot[1])) != null:
				queue_redraw()

	## How far a sub-assembly's step stands in from the model's.
	func indent() -> float:
		return big * 0.45 * depth

	## The step's picture's box in the row.
	func tile_rect() -> Rect2:
		var box: StyleBox = get_theme_stylebox(&"normal")
		return Rect2(box.get_margin(SIDE_LEFT) + indent(), (size.y - big) * 0.5, big, big)

	## Where its "Built in N steps" line is pressed: the row's lower half right
	## of its picture.
	func fold_rect() -> Rect2:
		var tile: Rect2 = tile_rect()
		var x: float = tile.end.x + big * 0.1
		return Rect2(x, size.y * 0.5, size.x - x, size.y * 0.5)

	## "Built in 3 steps", for the step that puts a sub-assembly on.
	func fold_words() -> String:
		return TranslationServer.translate(Language.count(kids.size(), "Built in %d step",
			"Built in %d steps") % kids.size())

	func _draw() -> void:
		var box: StyleBox = get_theme_stylebox(&"normal")
		var right: float = size.x - box.get_margin(SIDE_RIGHT)
		var tile_at: Rect2 = tile_rect()
		# The parts browser's tile ground under the step's picture.
		draw_style_box(get_theme_stylebox(&"normal", &"CardButton"), tile_at)
		var font: Font = get_theme_font(&"font")
		var font_size: int = get_theme_font_size(&"font_size")
		var ink: Color = get_theme_color(&"font_color")
		var faint: Color = get_theme_color(&"font_color", &"PanelNote")
		# A brick's shape where a picture is still to come, never an empty box.
		var waiting := Color(faint, faint.a * 0.4)
		var picture: Texture2D = pictures.call("picture", index) if pictures != null else null
		if picture != null:
			draw_texture_rect(picture, tile_at.grow(-2.0), false)
		else:
			BrickShape.draw(self, tile_at, waiting)
		var x: float = tile_at.end.x + big * 0.2
		var room: float = right - x
		# The step that puts a sub-assembly on says its count on the line under
		# its name, so "Step 6 · Crank goes in" reads whole in the panel's width.
		var said_top: String = TranslationServer.translate(said) if kids.is_empty() else ""
		var said_wide: float = font.get_string_size(said_top, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var first: float = tile_at.position.y + font.get_ascent(font_size) + 2.0
		# A long name cut with an ellipsis before the count, never under it.
		var line := TextLine.new()
		line.add_string(title, font, font_size)
		line.width = maxf(1.0, room - said_wide - (8.0 if not said_top.is_empty() else 0.0))
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.draw(get_canvas_item(), Vector2(x, first - font.get_ascent(font_size)), ink)
		if not said_top.is_empty():
			draw_string(font, Vector2(right - said_wide, first), said_top, HORIZONTAL_ALIGNMENT_LEFT, -1,
				font_size, faint)
		# The parts, as a booklet's box shows them: each picture, how many beside.
		var count_size: int = maxi(9, font_size - 2)
		var y: float = tile_at.end.y - small
		var at: float = x
		# A sub-assembly's own steps, folded or shown under it: a chevron as
		# the model tree's, and how many.
		if not kids.is_empty():
			var mid: float = y + small * 0.5
			var arm: float = small * 0.22
			var tip := Vector2(at + arm * 1.2, mid)
			var chevron: PackedVector2Array = PackedVector2Array([Vector2(at + arm * 0.4, mid - arm),
				Vector2(at + arm * 1.4, mid), Vector2(at + arm * 0.4, mid + arm)]) if not open \
				else PackedVector2Array([Vector2(tip.x - arm, mid - arm * 0.5), Vector2(tip.x, mid + arm * 0.5),
					Vector2(tip.x + arm, mid - arm * 0.5)])
			draw_polyline(chevron, ink, maxf(1.0, small * 0.07), true)
			at += arm * 2.6 + 2.0
			var words: String = fold_words()
			var base: float = mid + font.get_ascent(count_size) * 0.5 - 1.0
			draw_string(font, Vector2(at, base), words, HORIZONTAL_ALIGNMENT_LEFT, maxf(1.0, right - at), count_size, ink)
			at += font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, count_size).x
			var count: String = "  ·  " + TranslationServer.translate(said)
			draw_string(font, Vector2(at, base), count, HORIZONTAL_ALIGNMENT_LEFT, maxf(1.0, right - at), count_size,
				faint)
			at += font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, count_size).x + small * 0.4
		for n: int in lots.size():
			var lot: Array = lots[n]
			var times: String = "%d×" % int(lot[2])
			var times_wide: float = font.get_string_size(times, HORIZONTAL_ALIGNMENT_LEFT, -1, count_size).x
			var more: String = "+%d" % (lots.size() - n)
			var more_wide: float = font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, count_size).x
			var last: bool = n == lots.size() - 1
			if at + small + times_wide > right or (not last and at + small + times_wide + 6.0 + more_wide > right):
				draw_string(font, Vector2(at, y + small * 0.5 + font.get_ascent(count_size) * 0.5), more,
					HORIZONTAL_ALIGNMENT_LEFT, -1, count_size, faint)
				break
			var shown: Texture2D = thumbnails.peek(str(lot[0]), int(lot[1])) if thumbnails != null else null
			if shown != null:
				draw_texture_rect(shown, Rect2(at, y, small, small), false)
			else:
				BrickShape.draw(self, Rect2(at, y, small, small).grow(small * 0.3), waiting)
			draw_string(font, Vector2(at + small + 1.0, y + small - 2.0), times, HORIZONTAL_ALIGNMENT_LEFT, -1,
				count_size, faint)
			at += small + times_wide + small * 0.3
