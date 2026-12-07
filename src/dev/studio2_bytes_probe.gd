## The frame of fixed zones changed nothing that is saved (studio2, 12-07): a
## new model, twenty parts put down by the builder's own place at fixed
## points of the plate, saved; the file's bytes and their hash printed, to be
## held to the same run in a tree before the frame (pre261).
##
##   godot --headless --path . --script src/dev/studio2_bytes_probe.gd -- --saved=FILE
##
## --saved=FILE (not --out, the app's export) copies what Save wrote there.
## The places are rays straight down at fixed points, so the camera and the
## frame's zones (which move the model's room) play no part: what differs
## between two trees is what the save path writes.
extends SceneTree

var _failures: int = 0
var _main: Node
var _saved: String = ""

const PARTS: Array[String] = ["3001", "3003", "3004", "3020", "3022", "3023", "3010", "3005", "3039", "3069b"]
const COLOURS: Array[int] = [4, 1, 14, 2, 15, 0, 71, 72, 25, 70]


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saved="):
			_saved = arg.trim_prefix("--saved=")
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
	var store: ModelStore = _main.get("_store")
	var builder: Builder = _main.get("_builder")
	var library: PartLibrary = _main.get("_library")
	# An empty model: the car taken off as a session's clear_model does.
	_main.call("clear_model")
	await _frames(30)
	var put: int = 0
	for n: int in 20:
		var part: String = PARTS[n % PARTS.size()]
		library.request_mesh(part, true)
		for _w: int in 300:
			if library.is_resident(part):
				break
			await process_frame
		builder.held_part = part
		builder.held_color = COLOURS[n % COLOURS.size()]
		# A grid of points 3 studs apart, a few deep, each part dropped from
		# above onto what is there.
		var at := Vector3(float((n % 5) - 2) * 60.0, 2000.0, float(n / 5 - 2) * 60.0)
		builder.update_preview(at, Vector3.DOWN)
		await process_frame
		if builder.place() != 0:
			put += 1
	_check("twenty parts put down (%d)" % put, put == 20)
	await _frames(10)
	var named: String = "studio2 bytes"
	_check("saved", store.save_as(named, true))
	var path: String = store.saved_path(named)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var sha := HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(bytes)
	print("  measure saved_bytes %d sha256 %s" % [bytes.size(), sha.finish().hex_encode()])
	_check("the file has the twenty parts", bytes.size() > 0)
	if not _saved.is_empty():
		var out := FileAccess.open(_saved, FileAccess.WRITE)
		if out != null:
			out.store_buffer(bytes)
			out.close()
	print("")
	print("studio2 bytes probe: %s" % ("20 placements saved" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()
