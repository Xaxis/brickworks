## New pressed under the studio's frame, then a part chosen in the parts
## browser: the part is in hand in the document now in front, as placing_flow
## takes 3022 after New (rel-m392: "the search would not put 3022 in hand").
##
##   godot --path . --resolution 1440x900 --script src/dev/newtab_take_probe.gd
##   PROBE_SIZE=1440x900 tools/probe.sh newtab_take_probe
extends SceneTree

var _failures: int = 0
var _main: Node


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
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
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	await _settle()
	var dock: PartsDock = _main.get("_parts_dock")
	# First in the document the app opened, as the flow's edge stage does.
	await _take(dock, "4081b", "before New")
	var named: Dictionary = _main.call("_page_controls")
	var fresh: BaseButton = named.get("new") as BaseButton
	_check("New is a control the page can press (%s)" % (fresh.name if fresh != null else "none"), fresh != null)
	if fresh == null:
		_finish()
		return
	var before: Object = DocumentManager.active_doc(_main)
	fresh.pressed.emit()
	await _settle()
	await _settle()
	var after: Object = DocumentManager.active_doc(_main)
	print("  --    New: %s document in front, %d parts" % ["another" if after != before else "the same",
		(after.get("world") as BrickWorld).brick_count() if after != null and after.get("world") != null else -1])
	await _take(dock, "3022", "after New")
	_finish()


func _take(dock: PartsDock, id: String, when: String) -> void:
	dock.part_chosen.emit(id)
	var doc: Object = null
	var held: String = ""
	for _n: int in 240:
		await process_frame
		doc = DocumentManager.active_doc(_main)
		held = str((doc.get("builder") as Builder).held_part) if doc != null else ""
		if held == id:
			break
	var main_held: String = str((_main.get("_builder") as Builder).held_part)
	_check("%s: %s in hand in the document in front (%s; Main's builder holds %s)" % [when, id, held, main_held],
		held == id)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _finish() -> void:
	print("")
	print("newtab_take probe: %s" % ("a part chosen after New is in hand" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)
