## toolcolumn_settle: the tools' column on a tablet on its side stands beside
## the model or under it and stays there, never moving back and forth in one
## frame (partmaker, 2026-12-08).
##
##   godot --path . --resolution 1024x768 --script src/dev/toolcolumn_settle_probe.gd -- [--pictures=DIR]
##
## The live site's tab crashed on a 1024 x 768 tablet at More > Colour the
## hidden parts (rel-m401, dialogs_1024's rest step): the column beside the
## model, the panel sized for a finger and wider than SIMULATE_WIDTH, left the
## model under MODEL_LEAST, so Main._place_tool_column put it under the model;
## from under it, _tool_crowds_model counted the column at SIMULATE_WIDTH
## alone, found it fitted, and put it back. Each move resized the model's
## column, whose resized (CONNECT_DEFERRED) placed it again in the same
## flush: the frame never ended, and every button the move took out and put
## back queued Access._set_up_later until "Message queue out of memory" and
## "Target crashed".
##
## Laid out as a tablet's browser lays it (Phone on and wide, 1024 x 768
## points, the web's scale):
## 1. Colour the hidden parts opened from its command as More's row runs it
##    (about 640 units wide, sized for a finger): it settles, and it does not
##    stand beside the model leaving it under its least (MODEL_LEAST).
## 2. Hidden colours closed and a narrower panel (Simulate, else Motions)
##    opened in its place while the column is under the model: it settles
##    beside the model, which keeps its least.
## Settled: no frame moved the column more than MOVES_A_FRAME times, then
## QUIET frames with no move. A frame that moves it MOVES_CUT times is cut
## here (the column's placing disconnected), said, and the run goes on to
## say so. rel-m401 (c41b70660) never ended the frame that opened Hidden
## colours. pre261 8276cc618 (one move a frame, the column reckoned from
## under as wide as it last stood beside) left it beside the model with the
## model 322 across: the placing ran on the model's column's resize, before
## the model's room under it was laid out, and read the room as 960.
## With --pictures=DIR the window with Hidden colours open: DIR/toolcolumn_1024x768.png.
extends SceneTree

## The moves one frame may take: one there, and one to settle.
const MOVES_A_FRAME := 4
## A frame that moved the column this many times is one that never ends.
const MOVES_CUT := 40
## Frames with nothing changing in which a settled column does not move.
const QUIET := 12

var _main: Node
var _column: Control
var _moves: int = 0
var _seen: int = 0
var _worst: int = 0
var _cut: bool = false
var _failures: int = 0
var _pictures: String = ""
var _least_model: float = 0.0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("toolcolumn_settle_probe: needs a window")
		quit(1)
		return
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _frames(4)
	Phone._on = 1
	Phone._wide = true
	(load("res://src/ui/app_header.gd") as GDScript).set("web_layout", true)
	Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	(load("res://src/main.gd") as GDScript).set("scaled_as_web", true)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 2400:
		await process_frame
		if bool(_main.get("_built")):
			break
	if not _check(bool(_main.get("_built")), "the app came up"):
		_finish()
		return
	await _frames(60)
	_column = _main.get("_tool_column")
	if not _check(_column != null and Phone.wide(), "laid out for a tablet on its side (%s, %s)"
			% [root.get_visible_rect().size, root.content_scale_factor]):
		_finish()
		return
	_column.tree_entered.connect(_moved)
	process_frame.connect(_tick)
	var constants: Dictionary = (_main.get_script() as GDScript).get_script_constant_map()
	_least_model = float(constants["MODEL_LEAST"])
	var shell: Shell = _main.get("_shell")

	# 1. Opened as a person opens it, at 1024 x 768.
	_check(shell.run("hidden_colours"), "Colour the hidden parts run as More's row runs it")
	var why: String = await _after(90)
	var panel: Control = _shown_panel()
	if not _check(why.is_empty() and panel != null, "Colour the hidden parts open, the column settled %s%s"
			% [_where(), "" if why.is_empty() else ": " + why]):
		_finish()
		return
	_check(not _crowds(), "%d across, it leaves the model its least (%d) %s"
		% [panel.get_combined_minimum_size().x, _least_model, _where()])
	await _picture("toolcolumn_1024x768")

	# 2. A narrower panel in its place, the wide one closed: from under the
	# model the column is reckoned as it stands now, not as the wide one stood.
	var was_under: bool = bool(_main.get("_tool_sheet"))
	panel.call("close")
	_check(shell.run("simulate") or shell.run("pose"), "a narrower panel opened in its place (Simulate or Motions)")
	why = await _after(90)
	var narrow: Control = _shown_panel()
	_check(why.is_empty() and narrow != null and not bool(_main.get("_tool_sheet")) and not _crowds(),
		"from %s, %s (%d across) settles beside the model with its least %s%s" % [
		"under the model" if was_under else "beside it", narrow.name if narrow != null else "nothing",
		narrow.get_combined_minimum_size().x if narrow != null else 0, _where(),
		"" if why.is_empty() else ": " + why])
	_finish()


## Whether the column stands beside the model and leaves it under its least.
func _crowds() -> bool:
	return not bool(_main.get("_tool_sheet")) and _column.is_visible_in_tree() \
		and float(_main.call("_model_rect").size.x) < _least_model - 0.5


## Each time the column enters the tree, it was moved (Main._place_tool_column
## reparents it). Past MOVES_CUT in one frame the frame would never end: its
## placing is cut from the model's room and column, so the run can say so.
func _moved() -> void:
	_moves += 1
	if _moves - _seen < MOVES_CUT or _cut:
		return
	_cut = true
	var room: Control = _main.get("_over_model")
	for watched: Control in [room, room.get_parent() as Control]:
		for link: Dictionary in watched.resized.get_connections():
			var call: Callable = link["callable"]
			if str(call.get_method()).begins_with("_place_tool_column"):
				watched.resized.disconnect(call)
	print("  --    the column moved %d times in one frame: its placing cut so the frame can end" % (_moves - _seen))


## Each frame, the moves the frame before took.
func _tick() -> void:
	_worst = maxi(_worst, _moves - _seen)
	_seen = _moves


## The frames after a change: the most moves one took, then whether the column
## stood still for QUIET frames. "" when both held, else why not.
func _after(frames: int) -> String:
	_worst = 0
	await _frames(frames)
	if _cut:
		return "a frame that never ended (cut at %d moves)" % MOVES_CUT
	var busy: String = ""
	if _worst > MOVES_A_FRAME:
		busy = "a frame moved it %d times" % _worst
	var moves: int = _moves
	await _frames(QUIET)
	if _cut:
		return "a frame that never ended (cut at %d moves)" % MOVES_CUT
	if _moves != moves:
		busy += ("; " if not busy.is_empty() else "") + "never settled (%d moves in %d quiet frames)" \
			% [_moves - moves, QUIET]
	return busy


func _where() -> String:
	return "(%s, the model %d across)" % ["under the model" if bool(_main.get("_tool_sheet")) else "beside the model",
		_main.call("_model_rect").size.x]


## The tools' panel the column shows.
## The tool panel shown in the column: never the grip at a sheet's top middle
## (Main._tool_grip, uxfixK), which shows under the model and was taken for the
## panel, its close called on it (turnframe: red on b4464e47b and since uxfixK).
func _shown_panel() -> Control:
	for child: Node in (_main.get("_tool_panels") as Node).get_children():
		if child is Control and (child as Control).visible and child.name != "SheetGrip":
			return child
	return null


func _picture(name: String) -> void:
	if _pictures.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_pictures)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_pictures.path_join(name + ".png"))


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _check(ok: bool, what: String) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	print("")
	print("toolcolumn_settle_probe: %d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)
