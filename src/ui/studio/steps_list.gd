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
## The plan is the booklet's (the author's steps when the model has them,
## Instructions.plan): worked out at once for a small model, a light slice a
## frame for a big one (Instructions.plan_paced), and ahead of time once a model
## opens, so the list opens at once with its rows. A 1,073-part train's plan
## is 1.5 to 2 s of work (10194-1): worked out on the press, the tab held the
## window that long. While a changed model's steps are worked out again the
## rows it had stay, and the line over them says so.
extends ScrollContainer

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
	pad.theme_type_variation = &"PanelPad"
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
	_refresh()
	opened_ms = (Time.get_ticks_usec() - began) / 1000.0


## How many steps are listed, and whether they are the model's as it stands.
func state() -> Dictionary:
	return {"rows": _rows.size(), "current": _plan_key == _key_now() and _job == null,
		"note": _note.text if _note != null else "", "lit": _lit.number if _lit != null else -1,
		"pictures": _pictures.get("made") if _pictures != null else 0}


## Every row by the name a check presses it by.
func rows_by_name() -> Dictionary:
	var out: Dictionary = {}
	for row: Row in _rows:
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
		if key != _plan_key or shown != _plan or _rows.size() != shown.size():
			_show(shown, key)
		return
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
	if _changed_at > 0 and Time.get_ticks_msec() - _changed_at >= SETTLE_MS:
		_changed_at = 0
		_refresh()
	_light_shown()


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
	_note.text = tr("No parts yet: the steps come as the model is built.") if steps.is_empty() \
		else Language.count(steps.size(), "%d step", "%d steps") % steps.size()
	_pictures.call("use", shell.world, steps, key)
	var big: float = (64.0 if finger else 52.0) * point
	var small: float = (28.0 if finger else 22.0) * point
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
		if step.callout_step > 0:
			row.title += "  ·  %s %d/%d" % [step.assembly, step.callout_step, step.callout_steps]
		elif not step.name.is_empty():
			row.title += "  ·  " + step.name
		row.lots = _lots_of(step)
		var parts: int = 0
		for lot: Array in row.lots:
			parts += int(lot[2])
		row.said = Language.count(parts, "%d part", "%d parts") % parts
		row.tooltip_text = "%s: %s" % [row.title, ", ".join(row.lots.map(func(lot: Array) -> String:
			return "%d × %s" % [int(lot[2]), str(lot[3])]))]
		row.accessibility_name = row.tooltip_text
		row.pressed.connect(_pressed.bind(row))
		_list.add_child(row)
		_rows.append(row)
	_light_shown()
	_ask_soon()
	filled.emit()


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
			ensure_control_visible(row)


func _light(row: Row) -> void:
	for one: Row in _rows:
		one.set_pressed_no_signal(one == row)
	_lit = row


## The rows in sight and a screen's either side ask for their pictures,
## those in sight first.
func _ask_pictures() -> void:
	if _rows.is_empty() or not is_visible_in_tree():
		return
	var top: float = scroll_vertical
	var bottom: float = top + size.y
	var shown: Array = []
	var near: Array = []
	for row: Row in _rows:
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


func _part_came(_key: String) -> void:
	if not is_visible_in_tree():
		return
	var top: float = scroll_vertical
	for row: Row in _rows:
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

	## Its parts' pictures asked for, now it is in sight.
	func ask_parts() -> void:
		if thumbnails == null:
			return
		for lot: Array in lots:
			# Taken from the open model's sheet of pictures at once (LotPictures).
			if thumbnails.request(str(lot[0]), int(lot[1])) != null:
				queue_redraw()

	func _draw() -> void:
		var box: StyleBox = get_theme_stylebox(&"normal")
		var left: float = box.get_margin(SIDE_LEFT)
		var right: float = size.x - box.get_margin(SIDE_RIGHT)
		var tile_at := Rect2(left, (size.y - big) * 0.5, big, big)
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
		var said_wide: float = font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var first: float = tile_at.position.y + font.get_ascent(font_size) + 2.0
		# A long name cut with an ellipsis before the count, never under it.
		var line := TextLine.new()
		line.add_string(title, font, font_size)
		line.width = maxf(1.0, room - said_wide - 8.0)
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.draw(get_canvas_item(), Vector2(x, first - font.get_ascent(font_size)), ink)
		draw_string(font, Vector2(right - said_wide, first), said, HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size, faint)
		# The parts, as a booklet's box shows them: each picture, how many beside.
		var count_size: int = maxi(9, font_size - 2)
		var y: float = tile_at.end.y - small
		var at: float = x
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
