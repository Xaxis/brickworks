## Every side panel folds to its edge, one pattern (panelfold, 12-07; the
## owner's ask; docs/STUDIO_LAYOUT.md): the left panel, the right column, a
## tool's panel and the timeline each fold by the chevron at its head's outer
## corner to a rail (or a bar) at its edge, and come back by the rail's
## pictures, its top's chevron (where the head's was), Ctrl+[ and Ctrl+], View › Panels and Focus
## the model (Ctrl+\). Folded, the model's room grows by the panel's width
## less the rail's, the rails never over the model; where the columns take
## turns (under 1350 points) a folded panel is its rail and opening one folds
## the other to its rail; the folds are kept for the next start; Simple's
## panel folds as Full's.
##
##   godot --path . --resolution 1440x900 --script src/dev/sidefold_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh sidefold_probe --pictures=DIR
##   PROBE_SIZE=1280x800 tools/probe.sh sidefold_probe --pictures=DIR
##   PROBE_SIZE=1100x700 tools/probe.sh sidefold_probe --pictures=DIR
##
## --pictures=DIR (not --out, the app's export): a picture of each state,
## WxH_open, _left_folded, _right_folded, _all_folded, _timeline_folded,
## _tools_folded, _simple_folded.
extends SceneTree

var _failures: int = 0
var _main: Node
var _shell: Shell
var _out: String = "user://sidefold"
var _tag: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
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
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	_shell = _main.get("_shell")
	var size: Vector2i = DisplayServer.window_get_size()
	_tag = "%dx%d" % [size.x, size.y]
	var frame: Node = _main.get("_frame")
	_check("the studio's frame is mounted", frame != null)
	if frame == null:
		_finish()
		return
	var left: Control = frame.get("left")
	var inspector: Control = frame.get("inspector")
	var view: Control = _main.get("_over_model")
	var left_rail: Control = _main.get("_left_rail")
	var right_rail: Control = _main.get("_right_rail")
	_check("both rails are made", left_rail != null and right_rail != null)
	if left_rail == null or right_rail == null:
		_finish()
		return
	var both_from: float = float((_main.get_script() as Script).get_script_constant_map()["SIDES_BOTH_FROM"])
	var wide: bool = Room.across() >= both_from
	var across: float = root.get_visible_rect().size.x
	print("sidefold: a %s window, %s" % [_tag, "both sides beside the model" if wide else "the sides take turns"])
	var rail_w: float = float(left_rail.call("width"))
	_check("the rail is the theme's rail_width, 40 (%.0f)" % rail_w, absf(rail_w - 40.0) < 0.5)

	# Everything open: no rail where both stand; under 1350 the inspector is
	# its rail.
	_check("open: the left panel stands, no left rail", left.is_visible_in_tree() and not left_rail.visible)
	if wide:
		_check("open: the inspector stands, no right rail", inspector.is_visible_in_tree() and not right_rail.visible)
	else:
		_check("open: under %.0f the inspector is its rail at the right edge (%s)" % [both_from,
			right_rail.get_global_rect()], not inspector.is_visible_in_tree() and right_rail.visible
			and absf(right_rail.get_global_rect().end.x - across) <= 1.0)
	_clear(view, "open")
	await _shot("open")
	var open_w: float = view.size.x

	# The left panel by its chevron.
	var left_w: float = left.get_global_rect().size.x
	var grip: float = float(SideDock.DockGrip.WIDE)
	var head_fold: Control = (left.call("controls_by_name") as Dictionary).get("fold_left")
	var fold_at: Vector2 = head_fold.get_global_rect().get_center() if head_fold != null else Vector2.ZERO
	_press(head_fold, "the left panel's chevron")
	await _settle()
	_check("its chevron folds the left panel", not left.is_visible_in_tree() and left_rail.visible)
	# Fold and unfold in the same spot (stepsbar): the rail's chevron at its
	# top, where the head's was; it was at the rail's foot.
	var unfold_at: Vector2 = _rail(left_rail, "rail_left_unfold").get_global_rect().get_center()
	_check("...the rail's chevron at its top, where the head's was (%s, was %s)" % [unfold_at, fold_at],
		unfold_at.distance_to(fold_at) <= 1.0)
	_check("...to a rail at the left edge (%s)" % left_rail.get_global_rect(),
		absf(left_rail.get_global_rect().position.x) <= 0.5)
	var grew: float = view.size.x - open_w
	_check("...the model %.0f wider: the panel's %.0f and its grip's %.0f less the rail's %.0f" % [grew, left_w,
		grip, rail_w], absf(grew - (left_w + grip - rail_w)) <= 2.0)
	_check("...its rail shows Parts, Model tree and Steps", _rail_has(left_rail, ["parts", "model", "steps"]))
	_clear(view, "left folded")
	await _shot("left_folded")
	_press(_rail(left_rail, "rail_left_unfold"), "the rail's chevron")
	await _settle()
	_check("the rail's chevron brings it back as it was", left.is_visible_in_tree() and not left_rail.visible
		and absf(view.size.x - open_w) <= 1.0)

	# The right column by its chevron where it stands; by its rail where the
	# sides take turns, which folds the left panel to its rail.
	if wide:
		var right_w: float = inspector.get_global_rect().size.x
		_press((inspector.call("controls_by_name") as Dictionary).get("fold_right"), "the inspector's chevron")
		await _settle()
		_check("its chevron folds the inspector to a rail at the right edge (%s)" % right_rail.get_global_rect(),
			not inspector.is_visible_in_tree() and right_rail.visible
			and absf(right_rail.get_global_rect().end.x - across) <= 1.0)
		var by: float = view.size.x - open_w
		_check("...the model %.0f wider: the inspector's %.0f and its grip's less the rail's" % [by, right_w],
			absf(by - (right_w + grip - rail_w)) <= 2.0)
		_check("...its rail shows the inspector", _rail_has(right_rail, ["inspector"]))
		_clear(view, "right folded")
		await _shot("right_folded")
		_press(_rail(right_rail, "rail_right_inspector"), "the rail's inspector")
		await _settle()
		_check("the rail's inspector brings it back", inspector.is_visible_in_tree() and not right_rail.visible
			and absf(view.size.x - open_w) <= 1.0)
	else:
		_press(_rail(right_rail, "rail_right_inspector"), "the rail's inspector")
		await _settle()
		_check("the right rail's inspector opens it, the left panel folds to its rail",
			inspector.is_visible_in_tree() and not left.is_visible_in_tree() and left_rail.visible
			and not right_rail.visible)
		_check("...the model keeps 60%% of the width (%.0f%%)" % (view.size.x / across * 100.0),
			view.size.x / across >= 0.6)
		_clear(view, "the inspector in turns")
		await _shot("right_open")
		_press((inspector.call("controls_by_name") as Dictionary).get("fold_right"), "the inspector's chevron")
		await _settle()
		_check("folded again, the left panel is back by itself, the inspector its rail",
			left.is_visible_in_tree() and right_rail.visible and not left_rail.visible)
		_press((left.call("controls_by_name") as Dictionary).get("fold_left"), "the left panel's chevron")
		await _settle()
		_check("the left panel folds too: one rail each side", left_rail.visible and right_rail.visible)
		_clear(view, "both rails in turns")
		await _shot("left_folded")
		_press(_rail(left_rail, "rail_left_unfold"), "the rail's chevron")
		await _settle()

	# The keys: Ctrl+[ and Ctrl+], and the colour in hand stays.
	var builder: Builder = _main.get("_builder")
	var colour: int = builder.held_color
	await _key(KEY_BRACKETLEFT)
	_check("Ctrl+[ folds the left panel", not left.is_visible_in_tree() and left_rail.visible)
	await _key(KEY_BRACKETLEFT)
	_check("...and again brings it back", left.is_visible_in_tree() and not left_rail.visible)
	var right_was: bool = inspector.is_visible_in_tree()
	await _key(KEY_BRACKETRIGHT)
	_check("Ctrl+] turns the right column over (%s to %s)" % [right_was, inspector.is_visible_in_tree()],
		inspector.is_visible_in_tree() != right_was)
	await _key(KEY_BRACKETRIGHT)
	_check("...and back", inspector.is_visible_in_tree() == right_was)
	if not wide:
		# Ctrl+] opened the inspector in the left panel's place: it came back.
		_check("...the left panel back with it", left.is_visible_in_tree())
	_check("the colour in hand is as it was (%d, %d)" % [colour, builder.held_color], builder.held_color == colour)

	# View › Panels, ticked as each side stands.
	var left_cmd: Shell.Command = _shell.command("panel_left")
	_check("View › Panels has Left panel, ticked open", left_cmd != null and bool(left_cmd.ticked.call()))
	_shell.run("panel_left")
	await _settle()
	_check("...which folds it, unticked", not left.is_visible_in_tree() and not bool(left_cmd.ticked.call()))
	# A tab's picture on the rail opens the panel on that tab.
	_press(_rail(left_rail, "rail_left_model"), "the rail's Model tree")
	await _settle()
	_check("the rail's Model tree opens the left panel on its Model tab",
		left.is_visible_in_tree() and str(left.call("chosen")) == "Model")
	left.call("choose", "Parts")

	# Focus the model: every side to its rail; again, back as they were.
	var before: Array = [left.is_visible_in_tree(), inspector.is_visible_in_tree()]
	await _key(KEY_BACKSLASH)
	_check("Ctrl+\\ (Focus the model) folds every side to its rail",
		not left.is_visible_in_tree() and not inspector.is_visible_in_tree() and left_rail.visible
		and right_rail.visible and bool(_main.call("focused")))
	_check("...the model the window less the two rails (%.0f of %.0f)" % [view.size.x, across],
		absf(view.size.x - (across - 2.0 * rail_w)) <= 2.0)
	_check("...ticked in View › Panels", bool(_shell.command("focus_model").ticked.call()))
	_clear(view, "all folded")
	await _shot("all_folded")
	# Kept: the file says so, and a start from it lays the sides out folded.
	var kept := ConfigFile.new()
	var file_read: bool = kept.load("user://shell.cfg") == OK
	if ShellPrefs.keeps() and file_read:
		var says: bool = not bool(kept.get_value("shell", "parts_open", true)) \
			and not bool(kept.get_value("shell", "frame_inspector", true)) if wide \
			else str(kept.get_value("shell", "narrow_side", "parts")).is_empty()
		_check("...kept on this device (shell.cfg)", says)
		ShellPrefs._loaded = false
		_main.set("_columns", "")
		_main.call("_fit_panels")
		await _settle()
		_check("...and a start from it lays every side out folded", not left.is_visible_in_tree()
			and not inspector.is_visible_in_tree() and left_rail.visible and right_rail.visible)
	else:
		print("  (no data folder of its own: what is kept is not read back)")
	await _key(KEY_BACKSLASH)
	_check("Ctrl+\\ again brings back what was open (%s)" % [before],
		[left.is_visible_in_tree(), inspector.is_visible_in_tree()] == before)

	# The timeline: folded to a bar of its step, and back by the bar.
	var steps: StepsBar = _main.get("_steps")
	_shell.run("timeline")
	for _n: int in 300:
		if steps.is_playing_back() and not steps.is_starting():
			break
		await process_frame
	await _settle()
	if steps.is_playing_back():
		var tall: float = steps.size.y
		var fold: Button = steps.find_child("Fold", true, false) as Button
		_press(fold, "the timeline's chevron")
		await _settle()
		var bar: Button = steps.find_child("timeline_unfold", true, false) as Button
		_check("its chevron folds the timeline to a bar (%.0f high, was %.0f): \"%s\"" % [steps.size.y, tall,
			bar.text if bar != null else ""], steps.is_folded() and bar != null and bar.is_visible_in_tree()
			and steps.size.y < 44.0 and bar.text.begins_with("Step"))
		_check("...ticked off in View › Panels", not bool(_shell.command("panel_timeline").ticked.call()))
		_clear(view, "the timeline folded")
		await _shot("timeline_folded")
		_press(bar, "the timeline's bar")
		await _settle()
		_check("the bar brings the timeline back", not steps.is_folded() and absf(steps.size.y - tall) <= 2.0)
		_shell.run("timeline")
		await _settle()
	else:
		_check("the timeline came up", false)

	# A tool's panel: the right column's tab at a desk (uxfixK), so it folds
	# with that column to the right rail, its picture there as its tab's.
	var tool_column: Control = _main.get("_tool_column")
	_shell.run("stress")
	await _settle()
	var stress_panel: Control = _shell.stress.panel
	if tool_column.is_visible_in_tree() and stress_panel.visible and inspector.is_ancestor_of(tool_column):
		var room: float = view.size.x
		var right_fold: Button = (inspector.call("controls_by_name") as Dictionary).get("fold_right")
		_press(right_fold, "the right column's chevron, Stress's tab shown")
		await _settle()
		_check("its chevron folds the column, Stress still open, to the right rail with Stress's picture",
			not tool_column.is_visible_in_tree() and stress_panel.visible and right_rail.visible
			and _rail_has(right_rail, ["tool"]))
		_check("...the model has its room (%.0f, was %.0f)" % [view.size.x, room], view.size.x > room)
		_clear(view, "a tool folded")
		await _shot("tools_folded")
		_press(_rail(right_rail, "rail_right_tool"), "the rail's Stress")
		await _settle()
		_check("the rail's Stress brings the column back on Stress's tab", tool_column.is_visible_in_tree()
			and str(inspector.call("chosen")) == "Tool")
		_shell.run("stress")
		await _settle()
	else:
		_check("Stress's panel came up as the right column's tab", false)

	# Simple's panel folds as Full's, with no right column or rail.
	_main.call("use_controls", &"simple")
	await _settle()
	await _settle()
	_check("Simple: no right rail", not right_rail.visible)
	_press((left.call("controls_by_name") as Dictionary).get("fold_left"), "Simple's panel's chevron")
	await _settle()
	_check("Simple's panel folds to the left rail, its one picture Parts", not left.is_visible_in_tree()
		and left_rail.visible and _rail_has(left_rail, ["parts"]) and not _rail_has(left_rail, ["model"]))
	_clear(view, "Simple folded")
	await _shot("simple_folded")
	_press(_rail(left_rail, "rail_left_unfold"), "the rail's chevron")
	await _settle()
	_check("...and back", left.is_visible_in_tree() and not left_rail.visible)
	_main.call("use_controls", &"full")
	await _settle()
	_finish()


## Nothing of a rail over the model: each beside it, in the row.
func _clear(view: Control, when: String) -> void:
	var room: Rect2 = view.get_global_rect()
	var over: Array[String] = []
	for name: String in ["_left_rail", "_right_rail"]:
		var rail: Control = _main.get(name)
		if rail != null and rail.is_visible_in_tree() and rail.get_global_rect().grow(-1.0).intersects(room):
			over.append("%s %s" % [name, rail.get_global_rect()])
	_check("%s: no rail over the model (%s)" % [when, ", ".join(over)], over.is_empty())


func _rail(rail: Control, name: String) -> Button:
	return (rail.call("controls_by_name") as Dictionary).get(name) as Button


func _rail_has(rail: Control, tabs: Array) -> bool:
	var side: String = "left" if str(rail.name) == "LeftRail" else "right"
	var named: Dictionary = rail.call("controls_by_name")
	for tab: String in tabs:
		var button: Control = named.get("rail_%s_%s" % [side, tab])
		if button == null or not button.is_visible_in_tree():
			return false
	return true


func _press(button: Variant, what: String) -> void:
	if button is Button and (button as Button).is_visible_in_tree():
		(button as Button).pressed.emit()
	else:
		_check("%s is there to press" % what, false)


## Ctrl and [param code], pressed and let go, as a person's keys come.
func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.ctrl_pressed = true
		key.command_or_control_autoremap = true
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await process_frame
	await _settle()


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join("%s_%s.png" % [_tag, name]))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("sidefold probe: every side folds to its edge and back, one pattern")
	else:
		print("sidefold probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
