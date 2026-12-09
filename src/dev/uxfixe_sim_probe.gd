## Simulate's panel read as a designed panel beside Stress (uxfixE, 12-09;
## uxaudit4 item 7), 1440 x 900, on the orrery (Tools › Simulate mechanism):
## - a head: the driver by its name ("Driver: Crank, the model marks it"),
##   never its parts' numbers, Play (pressed: Pause, the crank turning), the
##   speed and the slider with where the driver is beside it;
## - a table of what turns: Name, Ratio, Real, Error, a row a planet with its
##   numbers, six rows until Show all, no part numbers and none of the
##   solver's words ("freedoms left", "undecided", "following what carries
##   them") anywhere it shows;
## - Range, Balance, Program and Record each a heading that folds what is
##   under it, folded at first on a model with no motor and nothing that
##   meets; a heading pressed opens it, its chevron turned;
## - no words sized by hand but the title's, the tool column's own (Stress's).
## With --light the same in the light theme. Pictures with --pictures=DIR:
## simulate_<theme>_playing, _balance, _all_rows, and Stress beside it.
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixe_sim_probe.gd -- --pictures=DIR
extends SceneTree

var _main: Node
var _shell: Shell
var _failures: int = 0
var _out: String = ""
var _theme: String = "dark"


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("simulate_%s_%s.png" % [_theme, name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if OS.get_cmdline_user_args().has("--light"):
		_theme = "light"
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://uxfixe_sim_session.json"
	Account._clear()
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
	_shell = _main.get("_shell")
	if _theme == "light":
		ThemeChoice.choose("light")
	await _settle()
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	store.keeps = false
	_main.call("clear_model")
	await _frames(3)
	_main.call("_open", ProjectSettings.globalize_path("res://models/orrery.ldr"))
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 300000:
		await process_frame
		if store.awaited.is_empty() and world.brick_count() > 0:
			break
	playback = _main.get("_playback")
	if playback is BuildPlayback and (playback as BuildPlayback).is_playing():
		(playback as BuildPlayback).stop()
	(_main.get("_builder") as Builder).clear_selection()
	_shell.run("fit_model")
	await _settle()

	await _main.call("open_simulate")
	var panel: SimulatePanel = _main.get("_simulate")
	began = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 300000:
		await process_frame
		if panel.sim != null and panel.sim.stops_done and not bool(panel.get("_driving")) \
				and not Working.is_busy() and not str(panel.said().get("balance", "")).is_empty():
			break
	await _settle()
	if not _check("Simulate opens on the orrery and reads it (%d parts turn)" % (panel.sim.turning.size()
			if panel.sim != null else 0), panel.sim != null and panel.sim.turning.size() > 8):
		_finish()
		return
	_head(panel)
	_table(panel)
	_words(panel)
	_folds(panel)
	_sizes(panel)
	panel.play()
	await _frames(40)
	_check("Play pressed: it plays, its button says Pause, the crank has turned (%.3f turns)" % panel.turns,
		panel.playing and (panel.get("_play") as Button).text == "Pause" and panel.turns > 0.0)
	await _shot("playing")
	panel.play()
	await _frames(4)
	# A fold opened by its heading, its chevron turned.
	var folds: Dictionary = panel.get("_folds")
	var balance: Button = (folds["balance"] as Array)[0]
	var up: Texture2D = balance.get_theme_icon(&"chevron_up", &"BwIcons")
	balance.pressed.emit()
	await _frames(4)
	_check("Balance's heading pressed opens it: the balance over the cycle and Worst balance under it, its chevron up",
		panel.is_unfolded("balance") and (panel.get("_weighed") as Label).is_visible_in_tree()
		and (panel.get("_worst") as Button).is_visible_in_tree() and balance.icon == up)
	await _shot("balance")
	balance.pressed.emit()
	await _frames(4)
	_check("...and pressed again folds it", not panel.is_unfolded("balance")
		and not (panel.get("_weighed") as Label).is_visible_in_tree())
	var more: Button = panel.get("_more_rows")
	var shown_before: int = _rows(panel)
	more.pressed.emit()
	await _frames(4)
	_check("Show all lists every part that turns (%d rows from %d; %d turn)" % [_rows(panel), shown_before,
		panel.sim.turning.size()], _rows(panel) == panel.sim.listed().size() and _rows(panel) > shown_before)
	await _shot("all_rows")
	more.pressed.emit()
	await _frames(4)
	_check("...and Show fewer goes back to %d" % SimulatePanel.ROWS_SHOWN, _rows(panel) == SimulatePanel.ROWS_SHOWN)
	var simulate_wide: float = panel.get_global_rect().size.x
	panel.close()
	await _frames(4)
	_shell.run("stress")
	await _settle()
	await _shot("stress_beside")
	var stress: Control = _shell.stress.panel
	_check("as wide as Stress's panel beside the model (%.0f and %.0f): the tool column's own width" % [
		simulate_wide, stress.get_global_rect().size.x], absf(simulate_wide - stress.get_global_rect().size.x) < 1.0)
	_shell.run("stress")
	await _frames(4)
	_finish()


## The head: the driver by its name, Play, the speed and the slider in sight.
func _head(panel: SimulatePanel) -> void:
	var driver: String = (panel.get("_driver") as Label).text
	_check("the head names the driver as a person says it: \"%s\"" % driver,
		driver.begins_with("Driver: Crank") and not driver.contains("#"))
	_check("...and said() keeps its parts by number for a session's check: \"%s\"" % panel.said()["driver"],
		str(panel.said()["driver"]).contains("#"))
	var screen: Rect2 = root.get_visible_rect()
	var out: Array = []
	# In the right column's Simulate tab (uxfixK) the close is the tab's ×.
	var tab_close: Variant = (_main.call("_page_controls") as Dictionary).get("panel_tab_tool_close")
	for name: String in ["_play", "_speed", "_scrub", "_at", "_close"]:
		var control: Control = panel.get(name)
		if name == "_close" and tab_close is Control and (tab_close as Control).is_visible_in_tree():
			control = tab_close
		if control == null or not control.is_visible_in_tree() or not screen.encloses(control.get_global_rect()):
			out.append(name)
	_check("Play, the speed, the slider, where it is and the close in sight at its head (%s)" % (
		"all" if out.is_empty() else "missing " + ", ".join(out)), out.is_empty()
		and (panel.get("_play") as Control).get_global_rect().position.y
			< (panel.get("_table") as Control).get_global_rect().position.y)


## The table: Name, Ratio, Real, Error, and Mercury's numbers in a row.
func _table(panel: SimulatePanel) -> void:
	var grid: GridContainer = panel.get("_table")
	var cells: Array = []
	for cell: Node in grid.get_children():
		cells.append((cell as Label).text)
	var heads: Array = cells.slice(0, grid.columns)
	_check("the table's heads: %s" % " | ".join(heads), heads == ["Name", "Ratio", "Real", "Error"])
	var rows: Array = []
	for n: int in range(grid.columns, cells.size(), grid.columns):
		rows.append(cells.slice(n, n + grid.columns))
	var mercury: Array = []
	for row: Array in rows:
		if str(row[0]).begins_with("Mercury"):
			mercury = row
	print("    rows: %s" % " / ".join(rows.map(func(row: Array) -> String: return " | ".join(row))))
	_check("Mercury's row: its period, the real one and the error (%s)" % " | ".join(mercury),
		mercury.size() == 4 and str(mercury[1]).is_valid_float() and str(mercury[2]).is_valid_float()
		and str(mercury[3]).ends_with("%"))
	_check("%d rows at first, the rest behind \"%s\"" % [rows.size(), (panel.get("_more_rows") as Button).text],
		rows.size() == SimulatePanel.ROWS_SHOWN and (panel.get("_more_rows") as Button).is_visible_in_tree())


## None of the solver's words nor a part's number anywhere it shows.
func _words(panel: SimulatePanel) -> void:
	var shown: String = panel.shown_words()
	print("    shown: %s" % shown.replace("\n", " / "))
	var found: Array = []
	for words: String in ["freedom", "undecided", "following what carries", "bodies"]:
		if shown.contains(words):
			found.append(words)
	if RegEx.create_from_string("#\\d").search(shown) != null:
		found.append("a part's number")
	_check("no part numbers and none of the solver's words where it shows (%s)" % (
		"none" if found.is_empty() else ", ".join(found)), found.is_empty())


## Range, Balance, Program and Record folded under their headings at first.
func _folds(panel: SimulatePanel) -> void:
	var folds: Dictionary = panel.get("_folds")
	var said: Array = []
	var ok: bool = true
	for key: String in ["range", "balance", "program", "record"]:
		var head: Button = (folds[key] as Array)[0]
		said.append("%s %s" % [head.text, "open" if panel.is_unfolded(key) else "folded"])
		ok = ok and head.is_visible_in_tree() and not panel.is_unfolded(key)
	var power: Button = (folds["power"] as Array)[0]
	_check("the rest under headings, each folded (%s); no Power on a crank's model" % ", ".join(said),
		ok and not power.is_visible_in_tree())


## No words sized by hand but the title's (the tool column's).
func _sizes(panel: SimulatePanel) -> void:
	var sized: Array = []
	var walk: Array[Node] = [panel]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		walk.append_array(node.get_children())
		var control := node as Control
		if control != null and control != panel.get("_title") and control.has_theme_font_size_override(&"font_size"):
			sized.append("%s %s" % [control.get_class(), str(control.get("text")).left(20)])
	_check("no words sized by hand but its title's (%s)" % ("none" if sized.is_empty() else ", ".join(sized)),
		sized.is_empty())


func _rows(panel: SimulatePanel) -> int:
	var grid: GridContainer = panel.get("_table")
	return grid.get_child_count() / grid.columns - 1


func _finish() -> void:
	print("")
	print("  %s  uxfixe_sim: %d failed" % ["ok  " if _failures == 0 else "FAIL", _failures])
	if _main != null:
		_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
