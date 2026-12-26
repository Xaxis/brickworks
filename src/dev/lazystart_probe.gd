## The first screen compiles none of what Later loads, and loads none of it
## as it starts; each panel and dialog the window reaches is made the first
## time it is asked for, where it was made before, and opens.
##
##   godot --headless --path . --script src/dev/lazystart_probe.gd
##
## Loading main.gd compiled all 308 of the app's scripts before the first
## frame (webstart, 2026-10-30): it named 147 classes, and they nearly all
## named each other. The features are now reached through Later, by name,
## and this reads what Godot itself loaded, not what the code says:
##
##   main.tscn loaded, none of Later's scripts is (ResourceLoader.has_cached),
##   and how long the load took, which is main.gd's compile;
##   the window up and settled, still none, and nothing asked Later for one
##   (but the desktop's updater, which a web build never makes, and its
##   first lift's code compiled on a worker; the parts browser the studio's
##   frame shows on the first screen; and the pause watcher every start
##   makes, KeepByName), nor once
##   My collection is made and the person's collection has come;
##   each member asked for as a probe or a check asks (main.get), made once,
##   over the window under the sign-in screens, or in the tools' column
##   above Stress's legend; the assistant with its panel and Claude's
##   connector; and the bin's Techniques tab counted them all along;
##   the menus' commands open the parts list, a figure, Settings and its keys,
##   Motions and Simulate, and Escape puts each away;
##   and what each first load took, printed.
##
## It names no class Later loads: naming one would compile it here first.
extends SceneTree

var _failures: int = 0
var _main: Node
var _shell: Shell


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check("before the app, none of Later's scripts is loaded: %s" % ", ".join(_loaded()),
		_loaded().is_empty())
	var began: int = Time.get_ticks_usec()
	var scene: PackedScene = load("res://src/main.tscn")
	var compiled_ms: float = (Time.get_ticks_usec() - began) / 1000.0
	print("  main.tscn loaded, main.gd and all it names compiled, in %.0f ms" % compiled_ms)
	_check("main.gd compiled without one of them: %s" % ", ".join(_loaded()), _loaded().is_empty())

	_main = scene.instantiate()
	root.add_child(_main)
	for _n: int in 600:
		await process_frame
		_shell = _main.get("_shell")
		if _shell != null and _main.get("_bin") != null and bool(_main.get("_built")):
			break
	if _shell == null:
		print("  lazystart probe: SKIPPED — the shell never came up")
		quit(3)
		return
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await _frames(120)
	_check("the window up and settled, still none loaded: %s" % ", ".join(_loaded()),
		_loaded().is_empty())
	_check("and nothing asked Later for one: %s" % str(_took()), _took().is_empty())
	# What no layout shows is not made by the start either (buildlazy, 12-08):
	# the registry's old toolbar (Shell.toolbar; the tab walk made it once,
	# right after the first frame) and the hidden bin's list of parts.
	_check("the old toolbar no layout shows is not made", _shell.get("_toolbar") == null)
	_check("...nor the hidden bin's list of parts", bool((_main.get("_bin") as Node).get("_list_due")))
	# A signed-in person's collection arrives a few seconds after the window
	# is made (Shell.collection_store): it told the assistant, and asking for
	# it made one then, on the web 5 to 9 s of compiling under the person's
	# first click (load_check, 2026-10-31). Nor does it make My collection's
	# panel, which reads the same store once it is opened.
	_shell.collection_store.changed.emit()
	await _frames(3)
	_check("their collection arriving makes no assistant and no panel: %s" % str(_took()),
		_took().is_empty() and _main.get("_assistant_made") == null)

	await _a_model()
	_made_where_they_were()
	await _opened_by_the_menus()
	print("  first loads, ms: %s" % str(Later.took))
	_finish()


## The desktop's own, made as its window is (Main, where not on the web):
## it looks for a newer version as the app starts.
## And on the desktop, compiled on a worker once the first model is back, so
## the first part lifted does not compile them in its frame (bigdrag,
## 2356e6914): the marks round the hand, and Select by's reading of what
## rests on a section dragged. The web warms them a frame at a time
## (Main._warm_first_pick).
const DESKTOP_START: Array[StringName] = [&"Updater", &"Updates", &"UpdateNotice", &"UpdateDialog",
	&"JointMarks", &"SelectBy"]


## What the first screen shows by design, made as the window is: the parts
## browser, in the studio's left column on a desktop's width (studioshell,
## 12-06), where the bin was on the first screen before it.
const FIRST_SCREEN: Array[StringName] = [&"PartsDock"]


## What watches every window from its start, in any layout: a person's
## unnamed build kept by a name at a pause (KeepByName, loop1, 5cb43d6f2),
## looking every 2 s; and a guest's one ask to keep that build with an
## account (KeepAsk, guestask 58557161d, 12-17), which counts the studio's
## minutes open from the start and is asked by KeepByName at a pause. The
## web's start waits for both with the data pack (tools/web/start_closure.py
## START_LATER: loaded before the Welcome).
const EVERY_START: Array[StringName] = [&"KeepByName", &"KeepAsk"]


## Later's classes whose scripts are loaded, but the desktop's own, the
## first screen's and every start's (once the window is made: main.gd's own
## compile never takes them).
func _loaded() -> PackedStringArray:
	var out := PackedStringArray()
	for name: StringName in Later.PATHS:
		if Later.loaded(name) and not (name in DESKTOP_START and not OS.has_feature("web")) \
				and not (name in FIRST_SCREEN and _framed()) and not (name in EVERY_START and _main != null):
			out.append(name)
	return out


## What Later was asked for, but the desktop's own, the first screen's and
## every start's.
func _took() -> Dictionary:
	var out: Dictionary = Later.took.duplicate()
	if not OS.has_feature("web"):
		for name: StringName in DESKTOP_START:
			out.erase(name)
	if _framed():
		for name: StringName in FIRST_SCREEN:
			out.erase(name)
	for name: StringName in EVERY_START:
		out.erase(name)
	return out


## Whether the studio's frame is up, holding the parts browser.
func _framed() -> bool:
	return _main != null and _main.get("_frame") != null


## A few bricks, for the commands that want a model.
func _a_model() -> void:
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	builder.held_part = "3001"
	builder.held_color = 4
	for column: int in 3:
		builder.update_preview(Vector3(column * 80.0 + 40.0, 400.0, 40.0), Vector3.DOWN)
		builder.place()
	await _frames(5)
	_check("a model of %d bricks to work on" % world.brick_count(), world.brick_count() >= 3)


## Each member, asked for, is made once and put where _build_ui put it.
func _made_where_they_were() -> void:
	var hud: Node = _main.get_node("HUD")
	var over: Array[String] = ["_inventory", "_figures", "_controls", "_mosaic", "_brickify",
		"_elements", "_render", "_share_panel", "_page_editor"]
	var column: Array[String] = ["_pose", "_hidden_colours", "_simulate"]
	var gates: Array[Node] = []
	var found: Variant = _main.get("_gate")
	if is_instance_valid(found) and (found as Node).get_parent() == hud:
		gates.append(found)
	# What another makes first: what plays motions (Render's, Motions'), and the
	# assistant (its panel's).
	var others: Array[String] = ["_motions", "_assistant"]
	for member: String in others + over + column + ["_studio", "_saved_models", "_chat"]:
		_check("%s not made before it is asked for" % member, _main.get(member + "_made") == null)
		var got: Object = _main.get(member)
		_check("%s made when asked for" % member, got != null)
		if got == null:
			continue
		_check("%s made once" % member, is_same(_main.get(member), got)
			and is_same(_main.get(member + "_made"), got))
		if member in over:
			var panel: Control = got
			# A panel the design system holds (BwPanel: Settings, Share; panels,
			# 12-06) is in a dialog of its own, over everything as a dialog is,
			# and shut until it is opened.
			var held: BwPanel = BwPanel.of(panel)
			if held != null:
				_check("%s held in its own dialog, shut" % member, not held.is_open() and not panel.visible)
				continue
			var under: bool = gates.all(func(gate: Node) -> bool:
				return panel.get_index() < gate.get_index())
			_check("%s over the window, under the sign-in screens" % member,
				panel.get_parent() == hud and under and not panel.visible)
		elif member in column:
			var panel: Control = got
			var stress: Control = _shell.stress.panel
			_check("%s in the tools' column above Stress's legend" % member,
				panel.get_parent() == stress.get_parent()
				and panel.get_index() < stress.get_index() and not panel.visible)
		elif got is Node:
			_check("%s in the tree" % member, (got as Node).is_inside_tree())
	_check("the assistant's panel is bound to the assistant",
		is_same(_main.get("_chat").get("assistant"), _main.get("_assistant")))
	var connector: Node = _main.get("_connector_made")
	_check("and Claude's connector made with it, in the tree",
		connector != null and connector.is_inside_tree())
	# The bin's Techniques tab says its count without loading them, once the
	# bin's list is asked for (PartsBin.populate makes none at the start).
	var said: String = ""
	(_main.get("_bin") as Node).call("_list_now")
	for child: Node in (_main.get("_bin") as Node).get("_category_row").get_children():
		if str(child.get_meta("category", "")) == "Techniques":
			said = (child as Button).text
	var count: int = Later.script(&"Techniques").all().size()
	_check("the bin's tab says \"%s\", and there are %d techniques" % [said, count],
		said == "Techniques %d" % count)


## The menus' commands open what was made on first use, and Escape puts it away.
func _opened_by_the_menus() -> void:
	for pair: Array in [["parts_list", "_inventory"], ["minifig", "_figures"],
			["settings", "_controls"], ["keys", "_controls"], ["pose", "_pose"],
			["simulate", "_simulate"]]:
		var command: String = pair[0]
		var panel: Control = _main.get(pair[1])
		_check("%s can be run" % command, _shell.can(command))
		await _shell.run(command)
		await _frames(6)
		var showing: bool = panel.visible if pair[1] != "_inventory" else bool(panel.call("is_showing"))
		_check("%s opens %s" % [command, pair[1]], showing)
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.pressed = true
		root.push_input(escape)
		var up := escape.duplicate() as InputEventKey
		up.pressed = false
		root.push_input(up)
		await _frames(6)
		if panel.visible and pair[1] in ["_pose", "_simulate"]:
			panel.call("close")
			await _frames(3)
		var still: bool = panel.visible if pair[1] != "_inventory" else bool(panel.call("is_showing"))
		_check("%s put away again" % pair[1], not still)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	print("")
	if _failures == 0:
		print("lazystart probe: all checks passed")
	else:
		print("lazystart probe: %d check(s) FAILED" % _failures)
	if _main != null:
		_main.queue_free()
		await process_frame
	quit(1 if _failures else 0)
