## The History (undotimeline2, 12-07; docs/NEXTGEN.md point 3): undo as a
## timeline you scrub, hanging from the app bar's Undo and Redo.
##
##   godot --path . --resolution 1280x800 --script src/dev/undotimeline_probe.gd
##   godot --headless --path . --script src/dev/undotimeline_probe.gd -- --exact-only
##   tools/probe.sh undotimeline_probe --pictures=DIR       the popover's pictures
##   PROBE_SIZE=390x844 tools/probe.sh undotimeline_probe --pictures=DIR --phone
##   UNDOTIMELINE_CASES=exact,new_change,speed,doc   some of them
##
## In a window: every case. Headless (--exact-only, the release train's):
## exact, new_change and doc, which time nothing (a headless frame's slices
## are no measure).
##
##   exact       30 mixed steps (parts put down, moved and turned, painted
##               alone and three at once, taken off alone and two at once):
##               the model at every point by Edit › Undo and Redo pressed
##               (EditVerbs.own_undo) kept as its saved text; then the
##               History scrubbed to every point, back and forth and in
##               jumps: each the same text; back at the end, the file saved
##               the same bytes (SHA-256) as the one saved before scrubbing.
##               Its rows: one a step, the words Undo says, yours, a time;
##               the steps after the point dimmed (to redo).
##   new_change  scrubbed back five and a part put down: the five gone, as
##               Undo has always dropped them, and the History says so.
##   speed       10297-1 (3,114 parts), 120 steps made on it: one scrub step
##               under 16 ms of the app's own work (the jump, the app told,
##               the world's batches rewritten), and a jump of 100 steps
##               under 500 ms, drawn once (the world rebuilt once).
##   doc         document tabs on: another model brought to the front puts
##               the History away, and it reads the model in front.
##   hold        (in a window) Undo held opens it, and the press does not
##               also undo; the chevron and Ctrl+Alt+Z too.
## --pictures=DIR (in a window) takes the History mid-scrub, dark and light:
## the popover at a desk's size, the sheet with --phone. --pictures, not
## --out (the app's own export).
extends SceneTree

const CASES: Array = ["exact", "new_change", "hold", "speed", "doc"]
const NAME := "Undotimeline"

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _verbs: EditVerbs
var _shell: Shell
var _out: String = ""
var _phone: bool = false


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _windowed() -> bool:
	return DisplayServer.get_name() != "headless"


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	_phone = OS.get_cmdline_user_args().has("--phone")
	if _phone:
		Phone._on = 1
		Phone._wide = false
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	var cases: Array = CASES if OS.get_environment("UNDOTIMELINE_CASES").is_empty() \
		else Array(OS.get_environment("UNDOTIMELINE_CASES").split(",", false))
	if OS.get_cmdline_user_args().has("--exact-only"):
		cases = cases.filter(func(name: String) -> bool: return name in ["exact", "new_change", "doc"])
	create_timer(1500.0).timeout.connect(func() -> void:
		print("undotimeline probe: not finished in time")
		quit(1))
	await process_frame
	if _windowed():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	_shell = _main.get("_shell")
	_take_fields()
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
		await _pictures()
	else:
		for name: String in cases:
			print("\n== %s" % name)
			match name:
				"exact": await _case_exact()
				"new_change": await _case_new_change()
				"hold":
					if _windowed():
						await _case_hold()
					else:
						print("  (in a window only)")
				"speed": await _case_speed()
				"doc": await _case_doc()
				_: _check("no such case %s" % name, false)
	print("\nundotimeline probe: %s" % ("all checks passed" if _failures == 0
		else "%d checks failed" % _failures))
	var shown: HistoryTimeline = HistoryTimeline.shown()
	if shown != null:
		shown.close()
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## The model in front's fields, as Main holds them now.
func _take_fields() -> void:
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = false
	_verbs = _main.get("_verbs")


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


# -- making steps ------------------------------------------------------------


func _top_of_floor() -> float:
	var library: PartLibrary = _main.get("_library")
	var top: float = -INF
	for id: Variant in _store.scenery:
		var brick: BrickWorld.Brick = _world.get_brick(int(id))
		if brick == null:
			continue
		var box: AABB = (brick.transform * library.mesh_for(brick.part_id).bounds).abs()
		var studs: float = 4.0 if library.parts[brick.part_id].stud_count > 0 else 0.0
		top = maxf(top, box.end.y - studs)
	return top if top > -INF else 0.0


## A new empty model, then 30 steps of every kind: 14 parts put down, three
## moved at once, one moved alone, one turned, three painted at once, one
## painted alone, one taken off, two taken off at once, and the rest put
## down and moved by turns. How many steps the history holds after.
func _thirty_steps() -> int:
	_main.call("clear_model")
	await _frames(10)
	var colours: Array[int] = [4, 1, 14, 2, 15, 0, 25]
	var parts: Array[String] = ["3001", "3003", "3004", "3010", "3020", "3022", "3023"]
	var top: float = _top_of_floor() + 24.0
	var laid: Array[int] = []
	var start: int = _builder.history_depth()
	for n: int in 14:
		var at := Transform3D(Basis.IDENTITY, Vector3((n % 5) * 160.0, top, (n / 5) * 160.0))
		var brick_id: int = _builder.put_part(parts[n % parts.size()], colours[n % colours.size()], at)
		if brick_id != 0:
			laid.append(brick_id)
		_verbs.edited.call()
	_check("14 parts put down (%d)" % laid.size(), laid.size() == 14)
	_builder.select_bricks([laid[0], laid[1], laid[2]])
	_builder.move_selection(Vector3i(10, 0, 0))
	_builder.select_bricks([laid[5]])
	_builder.move_selection_by(Vector3(0.0, 0.0, -20.0))
	_builder.select_bricks([laid[6]])
	_builder.turn_selection(1)
	_builder.select_bricks([laid[3], laid[4], laid[7]])
	_builder.paint_selection(25)
	_builder.paint_brick(laid[8], 2)
	_builder.select_bricks([laid[9]])
	_builder.remove_selection()
	_builder.select_bricks([laid[10], laid[11]])
	_builder.remove_selection()
	_verbs.edited.call()
	var more: int = 0
	while _builder.history_depth() - start < 30 and more < 20:
		if more % 2 == 0:
			var at := Transform3D(Basis.IDENTITY, Vector3(more * 40.0, top + 24.0 * (1 + more / 2), 480.0))
			var brick_id: int = _builder.put_part("3001", colours[more % colours.size()], at)
			if brick_id != 0:
				laid.append(brick_id)
		else:
			_builder.select_bricks([laid.back()])
			_builder.move_selection(Vector3i(0, 0, 10))
		_verbs.edited.call()
		more += 1
	_builder.clear_selection()
	await _frames(6)
	return _builder.history_depth() - start


func _text() -> String:
	return _store.to_text(_store.title, true)


## Saved under [constant NAME], and its bytes' SHA-256.
func _saved_sha() -> String:
	await _frames(3)
	var ok: bool = _store.save_as(NAME, true)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(_store.saved_path(NAME))
	if not ok or bytes.is_empty():
		return "not saved"
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish().hex_encode()


func _open_history() -> HistoryTimeline:
	_main.call("toggle_history")
	await _frames(3)
	return HistoryTimeline.shown()


# -- the cases ---------------------------------------------------------------


func _case_exact() -> void:
	var steps: int = await _thirty_steps()
	_check("30 steps in the history (%d)" % steps, steps == 30)
	var depth: int = _builder.history_depth()
	var before_sha: String = await _saved_sha()
	print("    saved before scrubbing: %s" % before_sha)
	# The model at every point by the app's own Undo, then Redo back.
	var by_undo: Dictionary = {depth: _text()}
	for n: int in range(depth - 1, -1, -1):
		await _verbs.own_undo()
		await _frames(1)
		by_undo[n] = _text()
	_check("Edit › Undo went to the start (%d)" % _builder.history_depth(), _builder.history_depth() == 0)
	for n: int in depth:
		await _verbs.own_undo(true)
	await _frames(2)
	_check("...and Redo back to the end, the text as it was", _text() == by_undo[depth])
	var history: HistoryTimeline = await _open_history()
	if not _check("the History opens", history != null):
		return
	_check("it reads the model in front (%s)" % history.doc.id, history.doc == DocumentManager.active_doc(_main))
	_check("one row a step (%d), at the end" % history.entries.size(),
		history.entries.size() == depth and history.depth == depth)
	var first: Dictionary = history.entries[0]
	_check("a step in the words Undo says (\"%s\"), yours, with a time" % first["words"],
		str(first["words"]).begins_with("placed ") and str(first["by"]).is_empty() and int(first["kept_ms"]) > 0)
	var kinds: Dictionary = {}
	for entry: Dictionary in history.entries:
		kinds[entry["kind"]] = true
	_check("every kind among them (%s)" % ", ".join(PackedStringArray(kinds.keys())),
		kinds.has("place") and kinds.has("move") and kinds.has("paint") and kinds.has("remove"))
	# Every point, down and up, and jumps.
	var order: Array[int] = []
	for n: int in range(depth, -1, -1):
		order.append(n)
	for n: int in range(0, depth + 1):
		order.append(n)
	order.append_array([7, 29, 3, 18, 0, 30, 12, 13, 11, 24])
	var wrong: Array[int] = []
	for point: int in order:
		history.go_to(point)
		await _frames(1)
		if _builder.history_depth() != point or _text() != by_undo[point]:
			wrong.append(point)
	_check("scrubbed to %d points, each the model Undo and Redo give there%s" % [order.size(),
		"" if wrong.is_empty() else " (not at %s)" % str(wrong)], wrong.is_empty())
	# Mid-way: the rows after it to redo.
	history.go_to(17)
	await _frames(2)
	_check("at 17: 17 done and 13 to redo, the History's point 17",
		_builder.history_depth() == 17 and _builder._redo.size() == 13 and history.depth == 17)
	var rows: Control = history.rows()
	_check("the dimmed rows stand under the point's, with the words between",
		history.row_rect(18).position.y > history.row_rect(17).end.y)
	# A click on a row jumps there.
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = history.row_rect(5).get_center()
	rows.call("_gui_input", click)
	var let_go: InputEventMouseButton = click.duplicate()
	let_go.pressed = false
	rows.call("_gui_input", let_go)
	await _frames(2)
	_check("a click on step 5's row goes there (%d)" % _builder.history_depth(), _builder.history_depth() == 5)
	# The scrubber dragged: the model under the hand, a step at a time.
	var scrub: Control = history.scrubber()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(scrub.call("x_of", 10), scrub.size.y * 0.5)
	scrub.call("_gui_input", press)
	var seen: Array[int] = [_builder.history_depth()]
	for point: int in range(11, 21):
		var drag := InputEventMouseMotion.new()
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		drag.position = Vector2(scrub.call("x_of", point), scrub.size.y * 0.5)
		scrub.call("_gui_input", drag)
		seen.append(_builder.history_depth())
		await _frames(1)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = Vector2(scrub.call("x_of", 20), scrub.size.y * 0.5)
	scrub.call("_gui_input", up)
	await _frames(2)
	_check("dragging the scrubber walks the model step by step (%s)" % str(seen),
		seen == [10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20] and _text() == by_undo[20])
	# The keys: Left a step back, End the end.
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_LEFT
	scrub.call("_gui_input", key)
	_check("Left: a step back (%d)" % _builder.history_depth(), _builder.history_depth() == 19)
	key.keycode = KEY_END
	scrub.call("_gui_input", key)
	await _frames(2)
	_check("End: back at the end (%d)" % _builder.history_depth(), _builder.history_depth() == depth)
	# Escape puts it away, the model where it was left.
	history.go_to(25)
	await _frames(2)
	history.close()
	await _frames(12)
	_check("put away, the History is gone from the window", HistoryTimeline.shown() == null)
	_check("...and the model stays where it was scrubbed to (%d)" % _builder.history_depth(),
		_builder.history_depth() == 25 and _text() == by_undo[25])
	history = await _open_history()
	history.go_to(depth)
	await _frames(2)
	history.close()
	await _frames(6)
	var after_sha: String = await _saved_sha()
	print("    saved after scrubbing:  %s" % after_sha)
	_check("back at the end, the file saved is the same bytes as before scrubbing",
		after_sha == before_sha and before_sha != "not saved")


func _case_new_change() -> void:
	if _builder.history_depth() < 10:
		await _thirty_steps()
	var depth: int = _builder.history_depth()
	var history: HistoryTimeline = await _open_history()
	if not _check("the History opens", history != null):
		return
	var total: int = history.entries.size()
	history.go_to(depth - 5)
	await _frames(2)
	_check("scrubbed back five: five to redo (%d)" % _builder._redo.size(), _builder._redo.size() == 5)
	var top: float = _top_of_floor() + 24.0 * 8.0
	_builder.put_part("3005", 4, Transform3D(Basis.IDENTITY, Vector3(-400.0, top, -400.0)))
	_verbs.edited.call()
	await _frames(3)
	_check("a new change: nothing to redo, as Undo has always had it", _builder._redo.size() == 0)
	_check("the History reads it at once: %d steps, the new one last (\"%s\")" % [history.entries.size(),
		history.entries.back()["words"] if not history.entries.is_empty() else ""],
		history.entries.size() == total - 5 + 1 and history.depth == history.entries.size())
	history.close()
	await _frames(6)


## Undo held a moment opens the History and takes nothing back; a quick
## press still undoes; the chevron and the key open it too.
func _case_hold() -> void:
	if _builder.history_depth() < 3:
		await _thirty_steps()
	var bar: ModelBar = _main.get("_bar")
	var undo: Button = bar.undo_button
	if not _check("the app bar's Undo is in sight", undo.is_visible_in_tree()):
		return
	var depth: int = _builder.history_depth()
	await _press_at(undo, true)
	for _n: int in 40:
		await process_frame
	await _press_at(undo, false)
	await _frames(6)
	_check("Undo held opens the History", HistoryTimeline.shown() != null)
	_check("...and the press it was does not also undo (%d, %d)" % [depth, _builder.history_depth()],
		_builder.history_depth() == depth)
	if HistoryTimeline.shown() != null:
		HistoryTimeline.shown().close()
	await _frames(12)
	await _press_at(undo, true)
	await _frames(2)
	await _press_at(undo, false)
	await _frames(8)
	_check("a quick press still undoes one step (%d)" % _builder.history_depth(),
		_builder.history_depth() == depth - 1 and HistoryTimeline.shown() == null)
	await _verbs.own_undo(true)
	var chevron: Button = bar.history_button
	_check("the chevron is beside Redo", chevron != null and chevron.is_visible_in_tree()
		and chevron.get_index() == bar.redo_button.get_index() + 1)
	chevron.pressed.emit()
	await _frames(6)
	_check("the chevron opens it", HistoryTimeline.shown() != null)
	if HistoryTimeline.shown() != null:
		HistoryTimeline.shown().close()
	await _frames(12)
	# The key as the window hears it, through the keymap: run by name it opened
	# the History while the key itself reached Ctrl+Z's handler and undid
	# (keys4fix, Main.ROW_KEYS).
	depth = _builder.history_depth()
	root.gui_release_focus()
	for down: bool in [true, false]:
		var key: InputEventKey = Keymap.press_of(Keymap.key_of("history"))
		key.pressed = down
		Input.parse_input_event(key)
		await process_frame
	await _frames(6)
	_check("Edit › History's key (%s) pressed opens it, and undoes nothing (%d, %d)" % [
		Keymap.said("history"), depth, _builder.history_depth()],
		HistoryTimeline.shown() != null and _builder.history_depth() == depth)
	if HistoryTimeline.shown() != null:
		HistoryTimeline.shown().close()
	await _frames(12)


func _press_at(button: Control, down: bool) -> void:
	var at: Vector2 = button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = down
	press.position = at
	press.global_position = at
	if down:
		press.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	await process_frame


## 10297-1, 3,114 parts, given 120 steps: a scrub step, and a jump of 100.
func _case_speed() -> void:
	var bar: ModelBar = _main.get("_bar")
	_main.call("clear_model")
	await _frames(4)
	var opened: Dictionary = await bar.open_text_with_progress(
		FileAccess.get_file_as_string("res://vendor/omr/files/10297-1.mpd"), "model")
	bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(20)
	while BwDialog.newest() != null:
		BwDialog.newest().close(BwDialog.Result.DISMISSED)
		await _frames(2)
	_take_fields()
	var parts: int = _world.brick_count() - _store.scenery.size()
	_check("10297-1 open: %d parts" % parts, parts >= 3000)
	# 120 steps of three kinds, each one that is always made: a part of the
	# model painted a colour it is not, a brick put down in the clear air
	# above the model, and that brick moved a stud along.
	var ids: Array = []
	var top: float = -INF
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			ids.append(brick.id)
			top = maxf(top, brick.transform.origin.y)
	var start: int = _builder.history_depth()
	var laid: int = 0
	for n: int in 120:
		match n % 3:
			0:
				var brick: BrickWorld.Brick = _world.get_brick(ids[(n * 97) % ids.size()])
				_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
			1:
				var at := Transform3D(Basis.IDENTITY,
					Vector3((n % 10) * 80.0, top + 400.0 + 24.0 * (n / 10), 0.0))
				laid = _builder.put_part("3001", 14, at)
			2:
				if laid != 0:
					_builder.select_bricks([laid])
					_builder.move_selection(Vector3i(0, 0, 10))
		_verbs.edited.call()
		if n % 20 == 19:
			await _frames(1)
	_builder.clear_selection()
	await _frames(10)
	var made: int = _builder.history_depth() - start
	_check("120 steps made on it (%d)" % made, made == 120)
	var history: HistoryTimeline = await _open_history()
	if not _check("the History opens", history != null):
		return
	var rebuilds: Array[int] = [0]
	var count_rebuild: Callable = func(_a: int, _b: int, _c: int) -> void: rebuilds[0] += 1
	_world.rebuilt.connect(count_rebuild)
	# One step at a time, back 20.
	var worst: float = 0.0
	var each: PackedFloat64Array = []
	for _n: int in 20:
		await process_frame
		var batch_ms: float = _world.rebuilt_ms
		var started: int = Time.get_ticks_usec()
		history.go_to(history.depth - 1)
		var jump_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		await process_frame
		await process_frame
		var cost: float = jump_ms + (_world.rebuilt_ms - batch_ms)
		each.append(cost)
		worst = maxf(worst, cost)
	each.sort()
	print("    one scrub step: median %.1f ms, worst %.1f ms of the app's own work (the jump with the app told %.1f, the batches the rest)" % [
		each[each.size() / 2], worst, history.last_jump_us / 1000.0])
	_check("one scrub step under 16 ms of the app's own work on 3,114 parts (median %.1f, worst %.1f)" % [
		each[each.size() / 2], worst], each[each.size() / 2] < 16.0)
	# A jump of 100 back, then 100 forward.
	for way: int in [-1, 1]:
		await _frames(3)
		rebuilds[0] = 0
		var batch_ms: float = _world.rebuilt_ms
		var started: int = Time.get_ticks_usec()
		history.go_to(history.depth + way * 100)
		var jump_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		await _frames(4)
		var cost: float = jump_ms + (_world.rebuilt_ms - batch_ms)
		_check("a jump of 100 steps %s in %.0f ms (under 500), drawn once (%d rebuild)" % [
			"back" if way < 0 else "forward", cost, rebuilds[0]],
			history.last_jump_steps == 100 and cost < 500.0 and rebuilds[0] == 1)
	_world.rebuilt.disconnect(count_rebuild)
	history.close()
	await _frames(6)


## With document tabs on: the History reads the model in front, and another
## brought to the front puts it away.
func _case_doc() -> void:
	var docs: DocumentManager = _main.get("_docs")
	if not _check("document tabs are on", DocumentManager.tabs_on()):
		return
	if _builder.history_depth() < 2:
		await _thirty_steps()
	var first: DocView = docs.active()
	var history: HistoryTimeline = await _open_history()
	if not _check("the History opens on the model in front", history != null
			and history.doc == first.doc):
		return
	# Another model opened as File › Open opens one (docs_probe._open): in a
	# tab of its own, in front.
	var path: String = "user://undotimeline_other.ldr"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("0 Other\n0 Name: undotimeline_other.ldr\n1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n")
	file.close()
	var bar: ModelBar = _main.get("_bar")
	var by: Builder.Intent = Builder.carry()
	if await bar.ask_to_replace("“undotimeline_other.ldr”", by):
		var landed: Variant = await Builder.on_wait(by, bar.open_with_progress.bind(path))
		if landed is int and int(landed) >= 0:
			bar.opened.emit(int(landed))
	for _n: int in 600:
		await process_frame
		if docs.active() != first and not (_main.get("_store") as ModelStore).laying:
			break
	_check("File › Open put another model in front (%d tabs)" % docs.views.size(), docs.active() != first)
	await _frames(12)
	_check("...and the History was put away with the model it read", HistoryTimeline.shown() == null)
	_take_fields()
	var other: HistoryTimeline = await _open_history()
	_check("opened again, it reads the new model: nothing done in it (%d)" % (other.entries.size() if other != null else -1),
		other == null or (other.doc == docs.active().doc and other.entries.is_empty()))
	if other != null:
		other.close()
	await _frames(6)
	# Its tab pressed, as a person presses it (docs_probe._show).
	bar.tabs.pick(docs.views.find(first))
	await _frames(10)
	_check("the first model's tab brought it back in front", docs.active() == first)
	_take_fields()


# -- the pictures --------------------------------------------------------------


func _pictures() -> void:
	var steps: int = await _thirty_steps()
	_check("30 steps for the pictures (%d)" % steps, steps == 30)
	var size: Vector2i = DisplayServer.window_get_size()
	var tag: String = ("phone" if _phone else "desk") + "_%dx%d" % [size.x, size.y]
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(10)
		var history: HistoryTimeline = await _open_history()
		if not _check("the History opens (%s)" % ("dark" if dark else "light"), history != null):
			continue
		history.go_to(18)
		await _frames(20)
		await _shot("history_%s_%s" % [tag, "dark" if dark else "light"])
		history.close()
		await _frames(20)
		_check("put away, nothing of it is left over the model", HistoryTimeline.shown() == null)
	BwTheme.set_dark(self, true)
	await _frames(6)
	await _shot("closed_%s" % tag)


func _shot(name: String) -> void:
	if not _windowed():
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)
