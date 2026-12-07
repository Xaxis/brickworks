## The palette at the parts panel's foot (desk.png) says, on each colour's
## tooltip, in how many sets the part in hand comes in it, "rare in this
## colour" at three or fewer (PartsDock._tip_hand), and only the colour with
## nothing in hand. The palette drawn fixed said the colour's name alone, and
## rel-m392's bin check found "3001 comes in it, in N sets" nowhere.
##
##   godot --path . --resolution 1440x900 --script src/dev/palette_sets_probe.gd
##   PROBE_SIZE=1440x900 tools/probe.sh palette_sets_probe
extends SceneTree

const RED := 4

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
	var dock: Node = _main.call("parts_finder")
	_check("the parts browser is the parts finder under the frame", dock == _main.get("_parts_dock"))
	var builder: Builder = _main.get("_builder")
	var red: Control = _swatch(dock, RED)
	_check("Red is in the palette at the foot", red != null)
	if red == null:
		_finish()
		return
	var library: PartLibrary = _main.get("_library")
	(dock as PartsDock).part_chosen.emit("3001")
	for _n: int in 300:
		await process_frame
		if builder.held_part == "3001" and library.colour_sets_of("3001") != null:
			break
	await _settle()
	_check("3001 in hand (%s)" % builder.held_part, builder.held_part == "3001")
	var sets: int = library.sets_in_colour("3001", RED)
	red = _swatch(dock, RED)
	var tip: String = red.tooltip_text if red != null else ""
	_check("Red's swatch says 3001 comes in it, in %d sets (%s)" % [sets, tip.replace("\n", " / ")],
		sets > 3 and tip.contains("3001 comes in it, in %s sets" % Working.comma(sets)))
	var said: int = 0
	var wrong: Array[String] = []
	for child: Node in (dock.get("_hand_colours") as Node).get_children():
		var code: int = int(str(child.name).trim_prefix("Colour"))
		var words: String = (child as Control).tooltip_text
		var count: int = library.sets_in_colour("3001", code)
		if count > 0:
			said += 1
			var rare: bool = words.contains("rare in this colour")
			if rare != (count <= PartLibrary.RARE_IN):
				wrong.append("%d: %d sets, %s" % [code, count, words.replace("\n", " / ")])
	_check("every swatch with sets says its count, rare exactly at %d or fewer (%d said; %s)"
		% [PartLibrary.RARE_IN, said, ", ".join(wrong) if not wrong.is_empty() else "none wrong"],
		said > 0 and wrong.is_empty())
	_finish()


func _swatch(dock: Node, code: int) -> Control:
	var colours: Node = dock.get("_hand_colours")
	return colours.get_node_or_null("Colour%d" % code) as Control if colours != null else null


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
	if _failures == 0:
		print("palette_sets probe: the palette says the part's sets")
	else:
		print("palette_sets probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
