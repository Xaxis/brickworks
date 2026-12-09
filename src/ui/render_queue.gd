## Tools › Render queue…: pictures lined up and drawn one after the other
## while the window goes on being used, as a renderer's queue does
## (APP_UX3 pathtrace).
##
## Each is added as the window is then: the view looked from, Render's
## settings (File, Render…, RenderDialog), and the model as it stood, kept
## in a world of its own that draws nothing, so building on meanwhile
## changes none of them. They are drawn by a renderer of the queue's own
## (StudioRender: Best path traced where the graphics card traces rays),
## saved where Render saves, numbered so none is written over, and said
## in the status bar (Working), whose Cancel stops the one being drawn
## and pauses the rest.
##
## Over MCP, render_queue (AppTools) adds, lists and pauses the same queue.
## Opened by name ([method of]) so the shell and main need not load it
## before it is first asked for.
##
## Its list and its acts are Render's own (RenderDialog's Queue tab, beside
## the picture, with the views saved with the model under them): opening the
## queue opens Render on that tab (uxaudit5 #2). It was a card of its own
## laid over the model's corner, which nothing but the view cube and the
## gizmos may be (LAYOUT.md). This node keeps the queue and its renderer,
## and draws on whether Render is open or not.
class_name RenderQueue
extends PanelContainer

## Found by this group, without loading this script.
const GROUP := "render_queue"

## Rows shown before the list scrolls.
const MOST_ROWS := 5
const ROW_TALL := 46.0
## The picture kept with a finished render, for render_queue to show, at
## most this wide.
const KEPT_WIDE := 800
## A pass of the path tracer's share of a frame, in ms: under half of
## Render's (PathTracer.PASS_MS), so the window goes on turning smoothly.
const PASS_MS := 8.0

## One picture asked for.
class Item extends RefCounted:
	var number: int = 0
	var settings: RenderSettings
	## The model as it stood when added; freed once drawn.
	var model: BrickWorld
	var named: String = ""
	## waiting, drawing, saving, done, failed or cancelled.
	var state: String = "waiting"
	var fraction: float = 0.0
	var words: String = ""
	## Where it was written, or downloaded as.
	var path: String = ""
	var took_ms: int = 0
	var samples: int = 0
	var traced: bool = false
	## The finished picture, at most KEPT_WIDE across.
	var picture: Image = null

	## What it is, in a row's words: "car, 1280×720, Best", and the view
	## saved with the model it is from: "car, “Cockpit”, 1280×720, Best".
	func what() -> String:
		var grade: String = ["Quick", "Good", "Best"][settings.quality]
		var from: String = "" if settings.saved_view.is_empty() \
			else ", “%s”" % settings.saved_view
		return "%s%s, %d×%d, %s" % [named, from, settings.size.x, settings.size.y, grade]

	func finished() -> bool:
		return state in ["done", "failed", "cancelled"]

signal changed
## It has started drawing what it was given, and has drawn all of it and
## stands empty: [param drawn] pictures written, [param failed] not. Not when
## it was paused or stopped. Main's done note says so when nobody is looking
## (DoneNote, Main.follow_render_queue).
signal began
signal emptied(drawn: int, failed: int)

var items: Array[Item] = []
## Where pictures go: Render's own folder when empty.
var folder: String = ""
## Held after the one being drawn: Pause, or Cancel in the status bar.
var paused: bool = false

var _app: Node
var _renderer: StudioRender
var _running: bool = false
var _current: Item = null
## The one being drawn was stopped by the person, not by a failure.
var _stopped: bool = false
var _job: Working.Job = null
var _next_number: int = 1
var _rows: VBoxContainer
var _scroll: ScrollContainer
var _note: Label
var _status: Label
var _add_button: Button
var _add_views_button: Button
var _pause_button: Button
var _finish_button: Button
var _clear_button: Button
## The list and its acts (Render's Queue tab holds it: [method panel_column]).
var _column: VBoxContainer


## The app's queue, made the first time it is asked for: the shell's
## command and render_queue reach it through this.
##
## In the model's room (Main._over_model), first of what is there, so all
## of it and all that is over the model is drawn over this; where the app
## has no such room (a check's bare scene), in the HUD.
static func of(app: Node) -> RenderQueue:
	for node: Node in app.get_tree().get_nodes_in_group(GROUP):
		if node is RenderQueue and (node as RenderQueue)._app == app:
			return node as RenderQueue
	var room: Node = app.get("_over_model") as Node
	var hud: Node = app.get_node_or_null("HUD")
	var holder: Node = room if room != null else (hud if hud != null else app)
	var queue := RenderQueue.new()
	queue.name = "RenderQueue"
	queue._app = app
	queue.add_to_group(GROUP)
	holder.add_child(queue)
	if holder == room:
		holder.move_child(queue, 0)
	if app.has_method("follow_render_queue"):
		app.call("follow_render_queue", queue)
	return queue


func _ready() -> void:
	visible = false
	_renderer = StudioRender.new()
	_renderer.pass_ms = PASS_MS
	add_child(_renderer)
	_renderer.progress.connect(_on_progress)
	# Light or dark as the app is (ThemeChoice): under the HUD it took the
	# engine's default, the dark theme, and stood dark in a light studio.
	theme = BwTheme.theme()
	add_to_group(BwTheme.FOLLOWS)
	_build()


## Light or dark changed (BwTheme.set_dark): dressed in the theme of now.
func retheme() -> void:
	BwTheme.redress(self)


## Render opened on its Queue tab (Main.open_render_queue), where the list
## and its acts are; in a check's bare scene with no Render, shown alone.
func open() -> void:
	if _app != null and _app.has_method("open_render_queue"):
		_app.call("open_render_queue")
	else:
		visible = true
	_refresh()


## Put away: Render with it, as its × does, when it is Render's tab in sight;
## alone, hidden.
func close() -> void:
	var render: Node = _app.get("_render_made") if _app != null else null
	if render != null and _seen() and render.is_ancestor_of(_column):
		render.call("close")
	visible = false


## The list and its acts, for Render's Queue tab to hold.
func panel_column() -> Control:
	return _column


## The rows and the buttons again, as Render's Queue tab is shown.
func refresh() -> void:
	_refresh()


## Add this view, which Render's foot holds as its primary while the Queue
## is the view (RenderDialog.show_queue): the one act the queue is opened for.
func add_button() -> Button:
	return _add_button


## How many are still to be drawn: waiting, or being drawn.
func unfinished() -> int:
	return items.filter(func(item: Item) -> bool: return not item.finished()).size()


## Whether its list is where it can be seen: Render's Queue tab, or alone.
func _seen() -> bool:
	return _column != null and _column.is_visible_in_tree()


# -- the queue ------------------------------------------------------------------


## Add the window's view now, with Render's settings or [param chosen]'s,
## and begin drawing unless paused. Null when there is nothing to draw,
## with why in [member last_refusal].
##
## From the view saved with the model as [param view_name] (SavedViews), or
## the one the settings' camera names, it is drawn from exactly there,
## wherever the window looks: what the window shows turned to that view.
func add(chosen: RenderSettings = null, view_name: String = "") -> Item:
	last_refusal = ""
	var dialog: Node = _app.get("_render") if _app != null else null
	var world: BrickWorld = DocumentManager.active_doc(_app).world if _app != null else null
	var store: ModelStore = DocumentManager.active_doc(_app).store if _app != null else null
	var scenery: Dictionary = store.scenery if store != null else {}
	if world == null or world.brick_count() - scenery.size() <= 0:
		last_refusal = "There is nothing on the baseplate to render yet."
		return null
	if not StudioRender.possible():
		last_refusal = "Rendering needs a window to draw in."
		return null
	var given: RenderSettings = chosen
	if given == null:
		given = dialog.get("settings") as RenderSettings if dialog != null else null
	if given == null:
		given = RenderSettings.new()
		given.view = "current"
	var from_view: String = view_name if not view_name.is_empty() else given.saved_view
	var view_at: int = SavedViews.index_of(world.saved_views, from_view)
	if not from_view.is_empty() and view_at < 0:
		last_refusal = SavedViews.not_kept(world.saved_views, from_view)
		return null
	var item := Item.new()
	item.number = _next_number
	_next_number += 1
	item.settings = given.copy()
	var eye: Camera3D = _app.get("_camera") as Camera3D
	if view_at >= 0:
		item.settings.keep_view(world.saved_views[view_at], eye)
	elif eye != null:
		item.settings.keep_eye(eye)
	item.model = _model_now(world, scenery)
	var bar: ModelBar = _app.get("_bar") as ModelBar
	item.named = bar.model_name() if bar != null else "Model"
	items.append(item)
	_refresh()
	if not paused:
		_run()
	return item


## Why the last [method add] added nothing.
var last_refusal: String = ""


## A picture from each view saved with the model (SavedViews), in order,
## with Render's settings or [param chosen]'s: View › Viewpoint › Render each
## saved view. Those added; none, with why in [member last_refusal], when the
## model keeps no view or there is nothing to draw.
func add_views(chosen: RenderSettings = null) -> Array[Item]:
	var added: Array[Item] = []
	var world: BrickWorld = DocumentManager.active_doc(_app).world if _app != null else null
	var views: Array = world.saved_views if world != null else []
	if views.is_empty():
		last_refusal = ("The model keeps no views yet: %s keeps one."
			% Keymap.menu_row("save_view"))
		return added
	for name: String in SavedViews.names(views):
		var item: Item = add(chosen, name)
		if item == null:
			break
		added.append(item)
	return added


## The model as it stands, in a world of its own: what is hidden, and the
## scenery, is left hidden there.
func _model_now(world: BrickWorld, scenery: Dictionary) -> BrickWorld:
	var copy: BrickWorld = world.copy_for_reading()
	for brick: BrickWorld.Brick in copy.bricks():
		var own: BrickWorld.Brick = world.get_brick(brick.id)
		brick.hidden = own == null or own.hidden or scenery.has(brick.id)
	return copy


## Hold the rest after the one being drawn, or go on.
func pause(held: bool) -> void:
	paused = held
	_refresh()
	if not paused:
		_run()


## Keep the one being drawn as it is now: a path-traced picture is as
## clean as its samples so far.
func finish_now() -> bool:
	if _current == null or not _current.settings.traced_here():
		return false
	_renderer.finish_now()
	return true


## Take a waiting one out, or stop the one being drawn. False when there
## is no such one still to finish.
func cancel(number: int) -> bool:
	for item: Item in items:
		if item.number != number or item.finished():
			continue
		if item == _current:
			_stopped = true
			_renderer.cancel()
		else:
			_drop(item, "cancelled")
		_refresh()
		return true
	return false


## Forget the finished ones.
func clear_finished() -> void:
	var left: Array[Item] = []
	for item: Item in items:
		if not item.finished():
			left.append(item)
	items = left
	_refresh()


func waiting() -> int:
	var count: int = 0
	for item: Item in items:
		if item.state == "waiting":
			count += 1
	return count


func is_drawing() -> bool:
	return _current != null


func find(number: int) -> Item:
	for item: Item in items:
		if item.number == number:
			return item
	return null


func _drop(item: Item, state: String) -> void:
	item.state = state
	if item.model != null:
		item.model.free()
		item.model = null


func _run() -> void:
	if _running:
		return
	_running = true
	var drawn: int = 0
	var failed: int = 0
	while not paused:
		var next: Item = null
		for item: Item in items:
			if item.state == "waiting":
				next = item
				break
		if next == null:
			break
		if drawn + failed == 0:
			began.emit()
		await _render_one(next)
		if next.state == "done":
			drawn += 1
		else:
			failed += 1
	_running = false
	if not paused and drawn + failed > 0:
		emptied.emit(drawn, failed)
	if _job != null:
		_job.end()
		_job = null
	_refresh()


func _render_one(item: Item) -> void:
	_current = item
	item.state = "drawing"
	item.fraction = 0.0
	if _job == null:
		_job = Working.begin("", 100, true)
		_job.percent = true
		_job.cancel_wanted.connect(func() -> void:
			paused = true
			_stopped = true
			_renderer.cancel())
	_job.say(_job_words(item))
	_job.count(0)
	_refresh()
	_renderer.library = (_app.get("_library") as PartLibrary) if _app != null else null
	_renderer.scenery = {}
	var dialog: Node = _app.get("_render") if _app != null else null
	if dialog != null:
		_renderer.look = dialog.get("look") as Environment
		var lights: Array = dialog.get("rig_lights")
		_renderer.rig_lights.assign(lights)
	var started: int = Time.get_ticks_msec()
	_stopped = false
	var image: Image = await _renderer.render(item.model, item.settings)
	item.took_ms = Time.get_ticks_msec() - started
	item.traced = _renderer.traced_last() and item.settings.traced_here()
	item.samples = _renderer.last_samples
	_drop(item, "saving" if image != null else ("cancelled" if _stopped else "failed"))
	if image != null:
		_refresh()
		item.words = await _keep(image, item)
		item.state = "done" if Download.handed(item.words) else "failed"
		var kept: Image = image.duplicate() as Image
		if kept.get_width() > KEPT_WIDE:
			kept.resize(KEPT_WIDE, maxi(roundi(float(KEPT_WIDE) * kept.get_height()
				/ kept.get_width()), 1), Image.INTERPOLATE_BILINEAR)
		item.picture = kept
	_current = null
	_refresh()


func _job_words(item: Item) -> String:
	var left: int = waiting()
	return "Rendering %s%s…" % [item.what(),
		" (%d more queued)" % left if left > 0 else ""]


func _on_progress(fraction: float, words: String) -> void:
	if _current == null:
		return
	_current.fraction = fraction
	_current.words = words
	if _job != null:
		_job.count(roundi(fraction * 100.0))
	_refresh_current()


## Write it as Render does, under a name no other picture has there.
func _keep(image: Image, item: Item) -> String:
	var output := RenderOutput.new()
	var dialog: Node = _app.get("_render") if _app != null else null
	output.folder = folder if not folder.is_empty() \
		else (str(dialog.get("folder")) if dialog != null else "")
	var name: String = RenderOutput.file_name(item.named, "_render_%d" % item.number, "png")
	if not OS.has_feature("web"):
		var n: int = item.number
		while FileAccess.file_exists(output.where().path_join(name)):
			n += 1
			name = RenderOutput.file_name(item.named, "_render_%d" % n, "png")
	var bytes: Array = [PackedByteArray()]
	var work := func() -> void: bytes[0] = image.save_png_to_buffer()
	if OS.has_feature("nothreads"):
		work.call()
	else:
		var task: int = WorkerTasks.add(work, false, "encode a queued render")
		while not WorkerThreadPool.is_task_completed(task):
			await get_tree().process_frame
		WorkerTasks.collect(task)
	var line: String = output.give(bytes[0], name, "image/png")
	item.path = output.paths[0] if not output.paths.is_empty() else ""
	return line


## As the app closes: what was still to draw is said, not lost without a
## word, and the models kept for it are freed.
func _exit_tree() -> void:
	var left: PackedStringArray = PackedStringArray()
	for item: Item in items:
		if not item.finished() and item.state != "saving":
			left.append(item.what())
		if item.model != null:
			item.model.free()
			item.model = null
	if not left.is_empty():
		print("render queue, as the app closed: not drawn: %s" % "; ".join(left))


# -- what it says, for the panel and for a session ------------------------------------


## A line for each, as render_queue lists them.
func lines() -> PackedStringArray:
	var said := PackedStringArray()
	for item: Item in items:
		said.append("%d. %s: %s" % [item.number, item.what(), state_words(item)])
	return said


func state_words(item: Item) -> String:
	match item.state:
		"waiting":
			return "waiting" + (", paused" if paused else "")
		"drawing":
			return "%d%%, %s" % [roundi(item.fraction * 100.0), item.words] \
				if not item.words.is_empty() else "starting"
		"saving":
			return "saving"
		"done":
			var how: String = ("path traced, %d samples" % item.samples) if item.traced \
				else ("%d frames averaged" % item.samples if item.settings.quality
					== RenderSettings.Quality.BEST else "")
			return "%s in %.1f s%s" % [item.words, float(item.took_ms) / 1000.0,
				" (%s)" % how if not how.is_empty() else ""]
		"failed":
			return item.words if not item.words.is_empty() else "could not be drawn"
	return "cancelled"


## How Best is drawn here, in a line.
static func best_here() -> String:
	if PathTracer.available():
		return "Best is path traced on this graphics card."
	# Once: a browser's reason says what Best becomes itself, and the line said
	# "Best is frames averaged" twice (uxaudit5 #2).
	var why: String = PathTracer.why_not()
	return why if why.contains("Best is frames averaged") else "Best is frames averaged here. " + why


# -- the panel --------------------------------------------------------------------


func _build() -> void:
	# Render's Queue tab holds it (panel_column): a section of the workspace,
	# in its type, never a card of its own over the model.
	mouse_filter = Control.MOUSE_FILTER_STOP
	var column := VBoxContainer.new()
	column.name = "QueueColumn"
	column.theme_type_variation = &"ButtonStack"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(column)
	_column = column
	var title := Label.new()
	title.text = "Queue"
	title.theme_type_variation = &"SectionHeader"
	column.add_child(title)
	_note = _words(column)
	_note.text = ("Pictures drawn one after another with these choices while you build on, "
		+ "each of the view and the model as they were when added.")
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.theme_type_variation = &"ButtonStack"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	_status = _words(column)
	var buttons := HFlowContainer.new()
	buttons.theme_type_variation = &"ButtonFlow"
	column.add_child(buttons)
	_add_button = _button(buttons, "Add this view", func() -> void:
		if add() == null:
			_status.text = last_refusal,
		"Queue a picture of the model as you see it now, with Render's settings")
	_add_views_button = _button(buttons, "Add each saved view", func() -> void:
		if add_views().is_empty():
			_status.text = last_refusal,
		"Queue a picture from each view saved with the model, with Render's settings")
	_pause_button = _button(buttons, "Pause", func() -> void: pause(not paused),
		"Hold the rest after the one being drawn")
	_finish_button = _button(buttons, "Finish now", func() -> void: finish_now(),
		"Keep the picture being drawn as clean as it is now")
	_clear_button = _button(buttons, "Clear finished", clear_finished,
		"Take the finished ones off the list; their files stay")


func _words(into: Control) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"PanelNote"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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


## The rows again, and the buttons as they now apply.
func _refresh() -> void:
	changed.emit()
	if _rows == null or not _seen():
		return
	for child: Node in _rows.get_children():
		child.queue_free()
	for item: Item in items:
		_rows.add_child(_row(item))
	_scroll.custom_minimum_size = Vector2(0, minf(float(items.size()), float(MOST_ROWS))
		* ROW_TALL)
	_scroll.visible = not items.is_empty()
	_pause_button.text = "Go on" if paused else "Pause"
	_pause_button.disabled = not paused and waiting() == 0
	_finish_button.disabled = _current == null or not _current.settings.traced_here()
	var world: BrickWorld = DocumentManager.active_doc(_app).world if _app != null else null
	_add_views_button.disabled = world == null or world.saved_views.is_empty()
	var finished: int = 0
	for item: Item in items:
		if item.finished():
			finished += 1
	_clear_button.disabled = finished == 0
	# How Best is drawn here, said only when Best is what the queue draws
	# with: it was two sentences on every opening of a browser's queue
	# (uxaudit5 #2).
	var said: PackedStringArray = []
	if not items.is_empty():
		said.append("%d waiting%s" % [waiting(), ", paused" if paused else ""])
	if _draws_best():
		said.append(best_here())
	_status.text = " · ".join(said)
	_status.visible = not said.is_empty()


## Whether the queue draws at Best: Render's choices are its choices.
func _draws_best() -> bool:
	var dialog: Node = _app.get("_render") if _app != null else null
	var chosen: RenderSettings = dialog.get("settings") as RenderSettings if dialog != null else null
	return chosen != null and chosen.quality == RenderSettings.Quality.BEST


func _row(item: Item) -> Control:
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	row.custom_minimum_size = Vector2(0, ROW_TALL - 4.0)
	row.set_meta("number", item.number)
	var number := Label.new()
	number.text = "%d" % item.number
	number.theme_type_variation = &"PanelNote"
	row.add_child(number)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var what := Label.new()
	what.text = item.what()
	what.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	what.clip_text = true
	words.add_child(what)
	if item.state == "drawing":
		var bar := ProgressBar.new()
		bar.name = "Progress"
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		bar.max_value = 1.0
		bar.value = item.fraction
		words.add_child(bar)
	var state := Label.new()
	state.name = "State"
	state.text = state_words(item)
	state.theme_type_variation = &"PanelNote"
	state.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	state.clip_text = true
	words.add_child(state)
	if item.state == "done" and not item.path.is_empty() and not OS.has_feature("web"):
		_button(row, "Show", func() -> void: Outside.show_in_folder(item.path),
			"Show the picture in its folder")
	elif not item.finished() and item.state != "saving":
		_button(row, "Stop" if item.state == "drawing" else "Remove",
			func() -> void: cancel(item.number),
			"Stop drawing this one" if item.state == "drawing" else "Take it out of the queue")
	return row


## Only the row being drawn, as it goes: a row each time would be a
## frame's worth of labels made and freed for every pass of the tracer.
func _refresh_current() -> void:
	if not _seen() or _rows == null or _current == null:
		return
	for row: Node in _rows.get_children():
		if int(row.get_meta("number", -1)) != _current.number:
			continue
		var bar: ProgressBar = row.find_child("Progress", true, false) as ProgressBar
		if bar != null:
			bar.value = _current.fraction
		var state: Label = row.find_child("State", true, false) as Label
		if state != null:
			state.text = state_words(_current)


func _process(_delta: float) -> void:
	# A view saved, or the last taken out, with the list in sight.
	if _seen() and _app != null:
		var world: BrickWorld = DocumentManager.active_doc(_app).world
		if world != null and _add_views_button.disabled != world.saved_views.is_empty():
			_add_views_button.disabled = world.saved_views.is_empty()
	# Asleep at rest (Wake): the views change with a press or an edit.
	Wake.rest(self)


func controls_by_name() -> Dictionary:
	if not _seen():
		return {}
	return {"queue_add": _add_button, "queue_add_views": _add_views_button,
		"queue_pause": _pause_button,
		"queue_finish": _finish_button, "queue_clear": _clear_button}
