## A person following steps sees a follower's bar (APP_UX12 unit 3, follower).
##
##   godot --path . --resolution 1280x800 --script src/dev/follower_probe.gd
##   PROBE_SIZE=1280x800 tools/probe.sh follower_probe      a desk's
##   PROBE_SIZE=820x1180 tools/probe.sh follower_probe      a tablet's
##   PROBE_SIZE=390x844 tools/probe.sh follower_probe       a phone's
##
## appwalk2 (P4) pressed Build it on 346-2's page at 1280 and met the author's
## 19 step controls under a follower's view: Merge, Order, Plan, Name, Delete
## and the rest beside Back and Next; at 820 the booklet's rows took about a
## third of the screen; the row of steps drew 16 cells for 11 steps. uxplan12
## (rough edge 13) opened the set's own version in Simple at 390 x 844, framed
## whole, then Full in the header and the timeline: step 5 sat so close one
## window filled the view. Here, with a stand-in library (tools/web/serve.py
## on --serve-port, 13321 unless named) answering omr-346-2:
##   A. Simple, the set opened in it as Make your own version opens it: its
##      step bar up there, in Simple's place for it, with Back and Next, at
##      its first step (stepstart), the model's room under it (walk4, appwalk3 F7); Full,
##      the bar back in Full's column and still up, step 5: every corner of
##      the model's box is inside the view, and the box takes a fair share of
##      it (rough edge 13);
##   B. Build it: on a desk or a tablet the bar is the follower's, 6 controls
##      or fewer of the page's steps_ and build_ names (window.brickworks-
##      Controls' list); the row draws one cell a step, 11 for 11; at 820 the
##      model's room keeps 60% of the window; Next four times reaches step 5,
##      "Step 5 of 11", its parts' pictures; a click on cell 3 shows step 3;
##      Edit steps shows the author's strip with its step edits (stepsbar),
##      every control pre261 showed kept by its name, and its Done the
##      follower's again;
##   C. an author's step edit with Edit steps on (Merge with next, at step 5)
##      is one undo, and Ctrl+Z with the follower's bar back takes it back:
##      the steps 11 again, Save's bytes as before; following (Next, Back, a
##      cell, Edit steps on and off) changes no byte of Save's and no undo;
##   D. a model of the person's own opens on the author's whole bar, as today.
## On a phone B to D are the phone's five (unchanged); its row of steps draws
## 11 cells for 11. pre261 (no Edit steps) runs it too: what it lacks is said,
## and its numbers are the before. Pictures in --pictures=DIR
## (shots/follower/ unless named). Exits non-zero when a check fails.
extends SceneTree

const SET_ID := "omr-346-2"
const SET_FILE := "res://vendor/omr/files/346-2.mpd"
const WATCHDOG := 900.0

var _failures: int = 0
var _size: String = ""
var _layout: String = "desktop"
var _pictures: String = "res://shots/follower/"
var _port: int = 13321
var _server: int = 0
var _main: Node
var _steps: StepsBar
## The window's model as it is now, read at each use: Build it opens the set
## in a tab of its own beside the first (document tabs), and a builder read at
## the start stayed the first tab's, whose undo never moved: "one undo (0, was
## 0)" (toolcolumn, 12-07; the app's own holders follow the tab shown,
## toolcolumn_probe --parts=tabs).
var _store: ModelStore:
	get:
		return _main.get("_store") if _main != null else null
var _world: BrickWorld:
	get:
		return _main.get("_world") if _main != null else null
var _camera: CadCamera
var _builder: Builder:
	get:
		return _main.get("_builder") if _main != null else null
var _verbs: Node
var _shell: Shell
var _bar: ModelBar
## pre261 has no follower's bar: the checks of it are skipped there.
var _new: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _n: int in n:
		await process_frame


func _until(done: Callable, most: int = 600) -> bool:
	for _n: int in most:
		if done.call():
			return true
		await process_frame
	return bool(done.call())


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("follower_probe: needs a window")
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--pictures="):
			_pictures = argument.trim_prefix("--pictures=").trim_suffix("/") + "/"
		elif argument.begins_with("--serve-port="):
			_port = int(argument.trim_prefix("--serve-port="))
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("follower_probe: FAILED, not finished in %d s" % int(WATCHDOG))
		_stop_server()
		quit(1))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var window: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [window.x, window.y]
	if mini(window.x, window.y) < int(Phone.NARROW):
		_layout = "phone"
	elif window.x < 1000 or window.y > window.x:
		_layout = "tablet"
	Phone._on = 0 if _layout == "desktop" else 1
	Phone._wide = _layout == "tablet"
	_start_server()
	await create_timer(1.5).timeout
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	if _main.get("_shell") == null:
		print("follower_probe: SKIPPED, the window did not come up")
		_stop_server()
		quit(3)
		return
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	if _layout == "phone":
		(_main.get("_phone") as Node).set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
	await _frames(20)
	_store.keeps = false
	_steps = _main.get("_steps")
	_camera = _main.get("_camera")
	_verbs = _main.get("_verbs")
	_shell = _main.get("_shell")
	_bar = _main.get("_bar")
	_new = _steps.has_method("bar_state")
	print("follower_probe: a %s window, laid out for a %s%s" % [_size, _layout,
		"" if _new else " (no follower's bar here: pre261's numbers)"])
	await _simple_then_steps()
	await _build_it()
	await _edit_and_undo()
	await _own_model()
	_stop_server()
	print("\nfollower_probe: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	quit(1 if _failures else 0)


# -- the stand-in library --------------------------------------------------------


## serve.py answering the library's index (an omr-346-2 entry of its own, in
## the run's data folder) and library/omr/ from vendor/omr/files.
func _start_server() -> void:
	var folder: String = ProjectSettings.globalize_path("user://follower_library")
	DirAccess.make_dir_recursive_absolute(folder)
	var index: Dictionary = {"version": 1, "models": [{
		"id": SET_ID, "kind": "set", "set": "346-2", "name": "House with Car",
		"theme": "Town > Classic Town", "year": 1981, "parts": 165,
		"file": "library/omr/346-2.mpd", "cover": "library/covers/%s.webp" % SET_ID,
		"author": "the OMR's author", "licence": "CCAL 2.0",
		"page": "https://library.ldraw.org/omr/sets/346-2", "alternate_of": null}]}
	var file := FileAccess.open(folder + "/index.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(index))
	file.close()
	_server = OS.create_process("python3", [ProjectSettings.globalize_path("res://tools/web/serve.py"),
		folder, str(_port), "--library", folder, "--omr", ProjectSettings.globalize_path("res://vendor/omr/files")])
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:%d" % _port)


func _stop_server() -> void:
	if _server > 0:
		OS.kill(_server)
		_server = 0


## The set opened as its page's address opens it: Build it ([param build]) at
## its first step, or Make your own version.
func _open_set(build: bool) -> bool:
	_main.set("_from_library", SET_ID)
	_main.set("_from_library_build", build)
	await _main.call("_maybe_open_library")
	await _frames(30)
	if build:
		await _steps_up()
	return _world.brick_count() > 100 and not _store.credit.is_empty()


func _steps_up() -> bool:
	var up: bool = await _until(func() -> bool: return _steps.is_playing_back() and not _steps.is_starting(), 900)
	await _frames(20)
	return up


# -- A. Simple, Full, the timeline, step 5 (rough edge 13) ---------------------


func _simple_then_steps() -> void:
	print("\nA. the set's own version opened in Simple, then Full and the timeline: step 5 in view")
	await _frames(60)
	if not _check("Simple chosen in the header", bool(_main.call("use_controls", &"simple"))):
		return
	await _frames(30)
	var opened: bool = await _open_set(false)
	if not _check("346-2 opened in Simple as Make your own version opens it (%d parts, credited to %s)"
			% [_world.brick_count(), _store.credit.get("by", "nobody")], opened):
		return
	await _frames(90)
	# walk4 (appwalk3 F7): its steps up in Simple, the bar Full shows, under
	# Simple's header, at the whole model as Simple shows it, nothing asked.
	var slot: Control = (_main.get("_simple") as Node).get("steps_slot") as Control
	var up: bool = await _steps_up()
	_check("in Simple, the set's step bar is up, in Simple's own place for it (up %s, in Simple %s)"
		% [up, slot != null and _steps.get_parent() == slot], up and slot != null and _steps.get_parent() == slot)
	var named: Dictionary = _steps.controls_by_name()
	_check("...with Back and Next a finger reaches (%s)" % ", ".join(named.keys().filter(
		func(key: String) -> bool: return key in ["steps_back", "steps_at", "steps_next", "steps_parts", "steps_more"])),
		named.has("steps_back") and named.has("steps_next") and _steps.is_visible_in_tree())
	# At its first step, as a booklet opens (stepstart): at the whole model it
	# said "Step 11 of 11" and Next did nothing (APP_UX13 #1).
	var first: Instructions.Step = _steps.current_step()
	_check("...at its first step, as a booklet opens (step %d of %d)" % [first.number if first != null else -1,
		_steps_count()], first != null and first.number == 1 and _steps_count() > 1)
	if slot != null and up:
		var room: Rect2 = (_main.get("_simple") as Node).call("model_room", _main.get_viewport().get_visible_rect())
		_check("...and the model's room starts under the bar (%d, the bar's foot %d)"
			% [room.position.y, _steps.get_global_rect().end.y], room.position.y >= _steps.get_global_rect().end.y - 1.0)
	var simple: Dictionary = _in_view()
	print("  in Simple: %s" % _view_words(simple))
	await _pic("A1_simple")
	_check("Full chosen in the header", bool(_main.call("use_controls", &"full")))
	await _frames(60)
	_check("in Full, the bar back in Full's column, still up (%s)" % _steps.is_playing_back(),
		_steps.get_parent() != slot and _steps.is_playing_back())
	print("  in Full: %s" % _view_words(_in_view()))
	await _pic("A2_full")
	if not _steps.is_playing_back():
		_shell.run("timeline")
	if not _check("the timeline opens on it", await _steps_up()):
		return
	_steps.to_start()
	for _n: int in 5:
		_steps.step_forward()
		await _frames(2)
	await _frames(90)
	var at: Instructions.Step = _steps.current_step()
	var seen: Dictionary = _in_view()
	await _pic("A3_step5")
	_check("at step %d: every corner of the model's box in the view (%s)"
		% [at.number if at != null else -1, _view_words(seen)],
		at != null and at.number == 5 and int(seen["inside"]) == 8)
	# Whole, and not a speck: a fair share of the room is the model.
	_check("...and the model's box takes a fair share of the view (%.0f%% of its room, 15%% or more)"
		% (float(seen["share"]) * 100.0), float(seen["share"]) >= 0.15)
	if _layout == "phone":
		var row: Dictionary = _steps.row_state()
		_check("a phone's row of steps draws %d cells for %d steps (one a step)"
			% [int(row["cells"]), _steps_count()], int(row["cells"]) == _steps_count())
	_steps.stop()
	await _frames(10)


## The model's box seen by the camera: how many of its 8 corners lie inside
## the model's room on the screen, and the share of the room it covers.
func _in_view() -> Dictionary:
	var box: AABB = _main.call("_built_bounds")
	var room: Rect2 = _main.call("_model_rect")
	var inside: int = 0
	var points: Array[Vector2] = []
	for n: int in 8:
		var corner: Vector3 = box.get_endpoint(n)
		if _camera.is_position_behind(corner):
			continue
		var at: Vector2 = _camera.unproject_position(corner)
		points.append(at)
		if room.grow(2.0).has_point(at):
			inside += 1
	var drawn := Rect2(points[0], Vector2.ZERO) if not points.is_empty() else Rect2()
	for at: Vector2 in points:
		drawn = drawn.expand(at)
	var covered: Rect2 = drawn.intersection(room)
	var share: float = covered.get_area() / maxf(room.get_area(), 1.0)
	return {"inside": inside, "share": share, "drawn": drawn, "room": room}


func _view_words(seen: Dictionary) -> String:
	var drawn: Rect2 = seen["drawn"]
	var room: Rect2 = seen["room"]
	return "%d of 8 corners inside, the box %dx%d at %d,%d in a room %dx%d at %d,%d (%.0f%% of it)" % [
		int(seen["inside"]), drawn.size.x, drawn.size.y, drawn.position.x, drawn.position.y,
		room.size.x, room.size.y, room.position.x, room.position.y, float(seen["share"]) * 100.0]


# -- B. Build it: the follower's bar ---------------------------------------------


func _build_it() -> void:
	print("\nB. Build it on 346-2's page")
	var opened: bool = await _open_set(true)
	if not _check("Build it opens 346-2 at its first step (%d parts, credited)" % _world.brick_count(),
			opened and _steps.is_playing_back()):
		return
	await _frames(30)
	var at: Instructions.Step = _steps.current_step()
	print("  at step %d of %d" % [at.number if at != null else -1, _steps_count()])
	await _pic("B1_build_it")
	var controls: Array = _step_controls()
	var row: Dictionary = _steps.row_state()
	print("  %d step controls: %s" % [controls.size(), ", ".join(controls)])
	if _layout != "phone":
		if _new:
			_check("the follower's bar: %d step controls, 6 or fewer (%s)" % [controls.size(), ", ".join(controls)],
				controls.size() <= 6 and str(_steps.bar_state()["bar"]) == "follower")
		_check("the row of steps draws %d cells for %d steps (one a step)" % [int(row["cells"]), _steps_count()],
			int(row["cells"]) == _steps_count() and _steps_count() == 11)
		var room: Rect2 = _main.call("_model_rect")
		var window: Rect2 = root.get_visible_rect()
		var share: float = room.intersection(window).get_area() / window.get_area()
		var said: String = "the model's room keeps %.0f%% of the window (%dx%d of %dx%d)" % [share * 100.0,
			room.size.x, room.size.y, window.size.x, window.size.y]
		if _layout == "tablet":
			_check(said + ", 60% or more", share >= 0.6)
		else:
			print("  " + said)
	else:
		_check("a phone's row of steps draws %d cells for %d steps" % [int(row["cells"]), _steps_count()],
			int(row["cells"]) == _steps_count())
	var before: String = _store.saved_text()
	var depth: int = _builder.history_depth()
	# Next four times, by the button on the screen.
	for _n: int in 4:
		await _click_named("steps_next")
	at = _steps.current_step()
	await _frames(20)
	await _pic("B2_step5")
	_check("Next four times: step %d" % [at.number if at != null else -1], at != null and at.number == 5)
	if _new:
		# Step 11's callout steps drew as six slivers, shorter than 10, "11"
		# across their seams (main, 1280 and 390): each cell is drawn whole
		# while the build is not in it.
		var drawn: Array = _steps.row_state().get("drawn", [])
		_check("the row at step 5: %d cells, each drawn whole as one (%s)" % [drawn.size(), _list(drawn)],
			drawn.size() == _steps_count() and drawn.all(func(n: int) -> bool: return n == 1))
		# The parts said once: as pictures, their words the pictures' name and
		# tip, not again on the line under the row.
		var bar: Dictionary = _steps.bar_state()
		_check("the step's parts said once: the pictures named \"%s\", the line under the row \"%s\""
			% [bar.get("pictures_named", ""), bar.get("line", "")],
			str(bar.get("pictures_named", "")).contains(" × ") and not str(bar.get("line", "")).contains(" × "))
		if _layout == "phone":
			var blue: Array = _blue_of_five()
			_check("one primary of the phone's five, Next (%s)" % ", ".join(blue), blue == ["steps_next"])
	if _new and _layout != "phone":
		var where: String = str((_steps.get("_where") as Label).text)
		var strip: Control = _steps.controls_by_name().get("steps_strip")
		_check("the line says \"%s\", and the step's parts are drawn as pictures (%d)" % [where,
			strip.get_child(0).get_child_count() if strip != null else -1],
			where == "Step 5 of 11" and strip != null and strip.is_visible_in_tree()
			and strip.get_child(0).get_child_count() > 0)
		# The row is the jump: a click on the third cell shows step 3.
		var step_row: Control = _steps.controls_by_name()["steps_row"]
		var rect: Rect2 = step_row.get_global_rect()
		await _click(rect.position + Vector2(rect.size.x * 2.5 / 11.0, rect.size.y * 0.5))
		at = _steps.current_step()
		_check("a click on the row's third cell shows step %d" % [at.number if at != null else -1],
			at != null and at.number == 3)
		await _click_named("steps_back")
		at = _steps.current_step()
		_check("Back: step %d" % [at.number if at != null else -1], at != null and at.number == 2)
		# The keys with the author's buttons put away, focus on the Back just
		# pressed: Right, Left, End and Home, then Right from the start.
		var keyed: PackedInt32Array = []
		var at_end: Array = []
		var end_bar: Dictionary = {}
		for code: Key in [KEY_RIGHT, KEY_LEFT, KEY_END, KEY_HOME, KEY_RIGHT, KEY_RIGHT]:
			await _key(code)
			await _frames(4)
			at = _steps.current_step()
			keyed.append(at.number if at != null else 0)
			if code == KEY_END:
				at_end = _steps.row_state().get("drawn", [])
				end_bar = _steps.bar_state()
				await _pic("B2b_last_step")
		_check("the keys while following: Right, Left, End, Home, Right, Right went to %s (3, 2, %d, start, 1, 2)"
			% [", ".join(Array(keyed).map(func(n: int) -> String: return str(n))), _steps_count()],
			keyed[0] == 3 and keyed[1] == 2 and keyed[2] == _steps_count() and keyed[4] == 1 and keyed[5] == 2)
		# At the last step, inside it: its cell shows its callout's steps, a
		# short bar each, and every other cell is still one.
		var inside: int = (_steps.get("_steps") as Array).filter(func(step: Instructions.Step) -> bool:
			return step.number == _steps_count()).size()
		_check("at the last step its cell is drawn as its %d steps, every other whole (%s)" % [inside,
			_list(at_end)], at_end.size() == _steps_count() and inside > 1 and int(at_end[-1]) == inside
			and at_end.slice(0, -1).all(func(n: int) -> bool: return n == 1))
		# Its parts as pictures too, the line saying only what they cannot:
		# the last step said its parts in words and drew no picture of them.
		_check("the last step's parts as pictures (\"%s\"), the line \"%s\"" % [end_bar.get("pictures_named", ""),
			end_bar.get("line", "")], str(end_bar.get("pictures_named", "")).contains(" × ")
			and not str(end_bar.get("line", "")).contains(" × "))
		# Edit steps: the author's strip with its step edits, one press away
		# (stepsbar: the edits on the strip's right, the rest in its "…" and
		# the booklet's in the Booklet's panel, each kept by its name).
		await _click_named("steps_edit")
		await _frames(10)
		var author: Array = _step_controls()
		await _pic("B3_edit_steps")
		var named: Dictionary = _steps.controls_by_name()
		var missing: Array = PRE261_1280.filter(func(name: String) -> bool: return not named.has(name)) \
			if _layout == "desktop" else []
		var edits: Array = ["steps_merge", "steps_to", "steps_delete", "steps_edit_more", "steps_edit_done"]
		var unseen: Array = edits.filter(func(name: String) -> bool: return not author.has(name)) \
			if _layout == "desktop" else []
		_check("Edit steps: the author's strip with its edits, %d controls (%s unseen); none of pre261's lost (%s)"
			% [author.size(), ", ".join(unseen) if not unseen.is_empty() else "none",
			", ".join(missing) if not missing.is_empty() else "all kept"],
			missing.is_empty() and unseen.is_empty() and str(_steps.bar_state()["bar"]) == "author")
		await _click_named("steps_edit_done" if _layout == "desktop" else "steps_edit")
		await _frames(10)
		_check("pressed again: the follower's bar, %d controls" % _step_controls().size(),
			_step_controls().size() <= 6 and str(_steps.bar_state()["bar"]) == "follower")
	_check("following changed no byte of Save's (%d bytes) and made no undo (%d steps, was %d)"
		% [_store.saved_text().length(), _builder.history_depth(), depth],
		_store.saved_text() == before and _builder.history_depth() == depth)


## pre261's step controls at 1280 with Build it's steps up (appwalk2's 19 and
## the slider): every one is on the author's bar behind Edit steps.
const PRE261_1280: Array[String] = ["steps_start", "steps_back", "steps_play", "steps_next", "steps_end",
	"steps_order", "steps_booklet", "steps_done", "steps_slider", "steps_row", "steps_earlier", "steps_later",
	"steps_merge", "steps_delete", "steps_new", "steps_to", "steps_plan", "steps_name", "steps_find"]


# -- C. an author's edit, Undo across Edit steps --------------------------------


func _edit_and_undo() -> void:
	if not _new or _layout == "phone":
		return
	print("\nC. an author's step edit with Edit steps on, undone with the follower's bar back")
	if not _steps.is_playing_back():
		_shell.run("timeline")
		await _steps_up()
	_steps.to_start()
	for _n: int in 5:
		_steps.step_forward()
		await _frames(2)
	var before: String = _store.saved_text()
	var depth: int = _builder.history_depth()
	var count: int = _steps_count()
	await _click_named("steps_edit")
	await _frames(10)
	await _click_named("steps_merge")
	await _until(func() -> bool: return _builder.history_depth() != depth, 240)
	await _frames(20)
	_check("Merge with next at step 5: %d steps (was %d), one undo (%d, was %d)" % [_steps_count(), count,
		_builder.history_depth(), depth], _steps_count() == count - 1 and _builder.history_depth() == depth + 1)
	# Done ends Edit steps (stepsbar): its button stands where Edit steps was.
	await _click_named("steps_edit_done")
	await _frames(10)
	_check("Edit steps off: the follower's bar", str(_steps.bar_state()["bar"]) == "follower")
	await _key(KEY_Z, true)
	await _until(func() -> bool: return _builder.history_depth() == depth, 240)
	await _frames(20)
	_check("Ctrl+Z with the follower's bar up takes it back: %d steps, Save's bytes as before (%s), undo %d"
		% [_steps_count(), "same" if _store.saved_text() == before else "DIFFER", _builder.history_depth()],
		_steps_count() == count and _store.saved_text() == before and _builder.history_depth() == depth)
	await _click_named("steps_edit")
	await _frames(10)
	_check("Edit steps again: Merge with next is there to press (%s)" % str(_step_controls().has("steps_merge")),
		_step_controls().has("steps_merge"))
	await _click_named("steps_edit_done")
	await _frames(6)


# -- D. a model of the person's own --------------------------------------------


func _own_model() -> void:
	print("\nD. a model of the person's own: the author's bar, as today")
	if _steps.is_playing_back():
		_steps.stop()
	_main.call("clear_model")
	await _frames(6)
	var placed: int = int(_main.call("_open", "res://models/car.ldr"))
	await _frames(30)
	_shell.run("timeline")
	if not _check("the sample car opened (%d parts), its timeline up" % placed, await _steps_up()):
		return
	var controls: Array = _step_controls()
	await _pic("D1_own_model")
	if _layout == "phone":
		_check("a phone's five: %s" % ", ".join(controls), controls.has("steps_next") and controls.has("steps_more"))
	elif _new:
		# The strip at rest (stepsbar): its steps the scrubber, the speed, Edit
		# steps; the order in Edit steps' "…".
		_check("the author's strip on the person's own: %d controls (%s)" % [controls.size(), ", ".join(controls)],
			str(_steps.bar_state()["bar"]) == "author" and controls.has("steps_row")
			and controls.has("steps_speed") and controls.has("steps_edit"))
	_steps.stop()
	await _frames(6)


# -- helpers ----------------------------------------------------------------------


## The step controls on screen by the page's own names (Main._page_controls),
## as appwalk2 counted them: steps_ and build_, visible, inside the window.
func _step_controls() -> Array:
	var window: Rect2 = root.get_visible_rect()
	var out: Array = []
	var named: Dictionary = _main.call("_page_controls")
	for name: String in named:
		if not (name.begins_with("steps_") or name.begins_with("build_")):
			continue
		var control: Control = named[name] as Control
		if control == null or not control.is_visible_in_tree():
			continue
		if not window.intersects(control.get_global_rect()):
			continue
		out.append(name)
	out.sort()
	return out


func _list(values: Array) -> String:
	return ", ".join(values.map(func(value: Variant) -> String: return str(value)))


## Which of the phone's five are drawn as the app's primary as they stand
## (pressed or not): its accent face, the one yellow (uxaudit6 #3: Next was
## the only blue button in the app).
func _blue_of_five() -> Array:
	var blue: Array = []
	var named: Dictionary = _steps.controls_by_name()
	for name: String in ["steps_back", "steps_at", "steps_next", "steps_parts", "steps_more"]:
		var button := named.get(name) as Button
		if button == null:
			continue
		var face := button.get_theme_stylebox("pressed" if button.button_pressed else "normal") as StyleBoxFlat
		if face != null and face.bg_color.is_equal_approx(BwTokens.colour("accent", BwTheme.dark)):
			blue.append(name)
	return blue


func _steps_count() -> int:
	var steps: Array = _steps.get("_steps")
	return (steps[-1] as Instructions.Step).number if not steps.is_empty() else 0


func _click_named(name: String) -> void:
	var control: Control = _steps.controls_by_name().get(name)
	if control == null or not control.is_visible_in_tree():
		_check("%s is on the screen to press" % name, false)
		return
	await _click(control.get_global_rect().get_center())


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	move.relative = Vector2(1, 0)
	Input.parse_input_event(move)
	await _frames(2)
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		press.position = _as_event(at)
		press.global_position = press.position
		Input.parse_input_event(press)
		await _frames(2)
	await _frames(6)


func _key(code: Key, ctrl: bool = false) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.ctrl_pressed = ctrl
		key.pressed = down
		Input.parse_input_event(key)
		await _frames(2)


func _pic(name: String) -> void:
	await RenderingServer.frame_post_draw
	var folder: String = ProjectSettings.globalize_path(_pictures) if _pictures.begins_with("res://") \
		or _pictures.begins_with("user://") else _pictures
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png("%s%s_%s.png" % [folder, _size, name])
