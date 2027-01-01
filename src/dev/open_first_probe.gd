## openfirst (01-01, the owner: "when I open the studio it loads one of the
## last things I had open (at first) before it loads the correct thing I
## actually clicked to open"): a desktop start asked for a model shows that
## model from its first frame drawn, never the work the window left first.
##
## Each case leaves a window's work as a person's stop does, in a session of
## its own: its first tab Tower (the session's autosave) and a second tab
## Boat (its journal), the window left showing Boat (tabs.json). Then it
## starts the app itself, in a process of its own as a person's start is (no
## --script: a probe's own start brings nothing back, Main._ready), on that
## session (--session=), with BRICKWORKS_SHOWN_FRAMES naming a file the app
## writes a line to each time a frame drawn shows another tab, model or
## count of parts (Main._shown_frame_drawn). Every line is printed.
##
##   file   a file given, as a double-click gives it (House.ldr): House shown
##          from the first frame a model is, no frame showing Tower or Boat;
##          House ends shown, Tower and Boat in tabs beside it.
##   copy   Open in Brickworks (brickworks://brickworks.diy/app?copy=ID), the
##          shared model "Kart to copy" answered by this probe on a port of its
##          own (BRICKWORKS_API): the same, for the kart.
##   plain  no request: the work comes back as it always has, Boat ends shown
##          and Tower is in its tab (nothing of the fix changes it).
##
## On the code before openfirst, file and copy fail: Tower, then Boat, drawn
## for frames before the asked model.
##
##   tools/probe.sh open_first_probe [-- --case=file,copy,plain]
##   godot --path . --resolution 1400x900 --script src/dev/open_first_probe.gd -- [--case=file,copy,plain] [--port=N]
extends SceneTree

const CASES := ["file", "copy", "plain"]
## A start from source takes 10-40 s on this box under load; its request
## seconds more.
const START_MOST_S := 300.0
## How long the window is watched once the asked model is up.
const AFTER_S := 4.0
## The stand-in API's port (--port= for another run beside this one).
var _port: int = 18631
const SHARED_ID := "OpenFirst1"
const SESSIONS := {"file": "fstpk", "copy": "fstpm", "plain": "fstpn"}

var _failures: int = 0
var _checks: int = 0
var _server: TCPServer = null
var _kart: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	_checks += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	var cases: Array = CASES
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--case="):
			cases = Array(argument.trim_prefix("--case=").split(","))
		if argument.begins_with("--port="):
			_port = argument.trim_prefix("--port=").to_int()
	_kart = FileAccess.get_file_as_string("res://models/kart.ldr")
	_server = TCPServer.new()
	if _server.listen(_port, "127.0.0.1") != OK:
		_check("the probe's stand-in API listens on %d" % _port, false)
		_end()
		return
	for name: String in cases:
		print("\n== %s" % name)
		await _case(name)
	_server.stop()
	_end()


func _end() -> void:
	print("\nopen_first_probe: %d checks, %d FAIL" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


## The window's work left as a stop leaves it, in session [param id]: Tower
## in its first tab, Boat in a second, Boat shown.
func _leave_work(id: String) -> void:
	var folder: String = "user://sessions/%s/" % id
	DirAccess.make_dir_recursive_absolute(folder + "docs")
	_write(folder + "autosave.ldr", FileAccess.get_file_as_string("res://models/tower.ldr"))
	var journal: String = folder + "docs/openfirstboat.ldr"
	_write(journal, FileAccess.get_file_as_string("res://models/boat.ldr"))
	_write(folder + "tabs.json", JSON.stringify({"version": 1, "active": 1, "closed": [], "tabs": [
		{"title": "Tower", "camera": {}, "dirty": false, "home": true},
		{"title": "Boat", "camera": {}, "dirty": false, "journal": journal, "said": {}}]}))


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _case(name: String) -> void:
	var id: String = SESSIONS[name]
	_leave_work(id)
	var frames: String = ProjectSettings.globalize_path("user://shown_frames_%s.jsonl" % name)
	DirAccess.remove_absolute(frames)
	# The file or the link as the system hands them (TabSession.given_file,
	# AppLink.given: the engine's own arguments), the session after "--".
	var args := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "--resolution", "1400x900"])
	var asked: String = ""
	match name:
		"file":
			var house: String = ProjectSettings.globalize_path("user://House.ldr")
			_write(house, FileAccess.get_file_as_string("res://models/house.ldr"))
			args.append(house)
			asked = "House"
		"copy":
			args.append("--uri=brickworks://brickworks.diy/app?copy=" + SHARED_ID)
			asked = "Kart to copy"
		"plain":
			asked = "Boat"
	args.append_array(["--", "--session=" + id])
	OS.set_environment("BRICKWORKS_SHOWN_FRAMES", frames)
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:%d" % _port)
	var pid: int = OS.create_process(OS.get_executable_path(), args)
	OS.unset_environment("BRICKWORKS_SHOWN_FRAMES")
	if not _check("%s: the app started (pid %d)" % [name, pid], pid > 0):
		return
	var since: int = Time.get_ticks_msec()
	var up_at: int = -1
	var lines: Array = []
	while Time.get_ticks_msec() - since < START_MOST_S * 1000.0:
		_answer()
		await process_frame
		lines = _read(frames)
		if up_at < 0 and not lines.is_empty():
			var last: Dictionary = lines[-1]
			if str(last.get("title", "")) == asked and int(last.get("bricks", 0)) > 0 and bool(last.get("done", false)):
				up_at = Time.get_ticks_msec()
		if up_at >= 0 and Time.get_ticks_msec() - up_at > AFTER_S * 1000.0:
			break
		if not OS.is_process_running(pid):
			break
	OS.kill(pid)
	lines = _read(frames)
	for line: Dictionary in lines:
		print("    frame %4d  %-14s %3d parts  tab %d of %d %s%s%s" % [int(line.get("frame", 0)),
			"\"%s\"" % str(line.get("title", "")), int(line.get("bricks", 0)), int(line.get("tab", -1)) + 1,
			int(line.get("tabs", 0)), str(line.get("titles", [])),
			"  ui" if bool(line.get("ui", false)) else "", "  shown" if bool(line.get("shown", false)) else ""])
	_check("%s: \"%s\" was up within %d s" % [name, asked, int(START_MOST_S)], up_at >= 0)
	if lines.is_empty():
		return
	# The first frame drawn with a model on it, and every one after.
	var first: Dictionary = {}
	var others: Array = []
	for line: Dictionary in lines:
		if int(line.get("bricks", 0)) <= 0:
			continue
		if first.is_empty():
			first = line
		if str(line.get("title", "")) != asked:
			others.append("%s at frame %d" % [str(line.get("title", "")), int(line.get("frame", 0))])
	var end: Dictionary = lines[-1]
	var titles: Array = end.get("titles", [])
	if name == "plain":
		_check("plain: the work left comes back, the tab the window was left on shown (\"%s\")"
			% str(end.get("title", "")), str(end.get("title", "")) == "Boat")
		_check("plain: Tower in its tab beside it %s" % str(titles), titles.has("Tower") and titles.has("Boat"))
		return
	_check("%s: the first frame with a model on it shows \"%s\" (\"%s\", frame %d)" % [name, asked,
		str(first.get("title", "")), int(first.get("frame", 0))], str(first.get("title", "")) == asked)
	_check("%s: no frame shows another model %s" % [name, str(others)], others.is_empty())
	var named_old: Array = []
	for line: Dictionary in lines:
		if str(line.get("title", "")) in ["Tower", "Boat"]:
			named_old.append("%s at frame %d" % [str(line.get("title", "")), int(line.get("frame", 0))])
	_check("%s: no frame shows the work left's tab, even empty %s" % [name, str(named_old)], named_old.is_empty())
	_check("%s: \"%s\" ends shown, Tower and Boat in tabs beside it %s" % [name, asked, str(titles)],
		str(end.get("title", "")) == asked and titles.has("Tower") and titles.has("Boat"))


func _read(path: String) -> Array:
	var out: Array = []
	if not FileAccess.file_exists(path):
		return out
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var said: Variant = JSON.parse_string(line)
		if said is Dictionary:
			out.append(said)
	return out


## The stand-in API: GET /api/share?id=SHARED_ID answers the kart as a
## shared model's page does; anything else 404, at once.
func _answer() -> void:
	while _server != null and _server.is_connection_available():
		var peer: StreamPeerTCP = _server.take_connection()
		var waited: int = 0
		while peer.get_available_bytes() == 0 and waited < 200:
			OS.delay_msec(5)
			peer.poll()
			waited += 1
		var request: String = peer.get_utf8_string(peer.get_available_bytes())
		var first: String = request.get_slice("\r\n", 0)
		var code: String = "404 Not Found"
		var body: String = "{}"
		if first.begins_with("GET /api/share?") and first.contains("id=" + SHARED_ID):
			code = "200 OK"
			body = JSON.stringify({"id": SHARED_ID, "name": "Kart to copy", "model": _kart, "version": 1,
				"listed": true, "author": "probe"})
		var bytes: PackedByteArray = body.to_utf8_buffer()
		peer.put_data(("HTTP/1.1 %s\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n"
			% [code, bytes.size()]).to_utf8_buffer())
		peer.put_data(bytes)
		peer.disconnect_from_host()
