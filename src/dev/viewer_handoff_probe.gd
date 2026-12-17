## deskpolish (desktopwalk2 L3, 2026-12-17): the viewer window takes a model
## file a later start hands it, and opens it in the studio as its own Open in
## Brickworks does (DeskHandoff.listen_viewer, Main._hand_on).
##
##   godot --headless --path . --script src/dev/viewer_handoff_probe.gd
##
## With only a viewer up (the window a brickworks:// link or --view opens), a
## double-clicked model started a whole studio, stacked over it. The probe
## plays a viewer (Main with a link's id) listening as the desktop's does,
## and second starts in processes of their own (this script again, with
## --send=JSON: DeskHandoff.hand, then quit):
##
## listen   The viewer listens in viewers/<its pid>/ (held/pid, inbox, its
##          listener), never in a session: no sessions/probe folder, no
##          session made, so no plain start can take it for the person's.
## file     A second start given Red car.ldr hands it to the viewer, ends
##          told so; the viewer starts the app given the file, on the session
##          the person left (no --new-session), marked --handed-on, and
##          listens no more (its folder gone).
## link     A link is never handed to a viewer: the second start opens it
##          itself at once.
## onward   A start the viewer began (--handed-on) hands nothing to a viewer.
## order    A studio window up comes before a viewer; a viewer whose process
##          has gone is no window, and its folder is cleared.
extends SceneTree

const WATCHDOG := 600.0
const ID := "AbCdEfGhIj"
const WAIT_S := 90

var _failures: int = 0
var _checks: int = 0
var _main: Node


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--send="):
			_send.call_deferred(argument.trim_prefix("--send="))
			return
	_run.call_deferred()


## The second start's half: hand [param said] over, say whether it was
## taken, and end.
func _send(said: String) -> void:
	var what: Variant = JSON.parse_string(said)
	var began: int = Time.get_ticks_msec()
	var took: bool = DeskHandoff.hand(self, what if what is Dictionary else {})
	var out: FileAccess = FileAccess.open("user://viewer_handoff_sent.json", FileAccess.WRITE)
	out.store_string(JSON.stringify({"took": took, "ms": Time.get_ticks_msec() - began}))
	out.close()
	quit(0)


func _check(what: String, ok: bool) -> bool:
	_checks += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _until(test: Callable) -> bool:
	var since: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < WAIT_S * 1000:
		if test.call():
			return true
		await process_frame
	return test.call()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("viewer_handoff probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	await process_frame
	var sessions_before: PackedStringArray = _sessions()
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_viewing", ID)
	_main.set("viewer_leaves_on_copy", false)
	root.add_child(_main)
	await _frames(60)
	for name: String in ["listen", "file", "link", "onward", "order"]:
		print("\n== %s" % name)
		var before: int = _failures
		if name == "listen":
			await _case_listen(sessions_before)
		else:
			await call("_case_" + name)
		print("CASE %s: %s" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before)])
	DeskHandoff.stop()
	print("\nviewer_handoff probe: %d checks, %s" % [_checks, "all passed" if _failures == 0
		else "%d FAILED" % _failures])
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _sessions() -> PackedStringArray:
	return DirAccess.get_directories_at(TabSession.ROOT) if DirAccess.dir_exists_absolute(TabSession.ROOT) \
		else PackedStringArray()


func _mine() -> String:
	return DeskHandoff.VIEWERS + str(OS.get_process_id()) + "/"


func _case_listen(sessions_before: PackedStringArray) -> void:
	_check("the window is a viewer: %s" % str(_main.get("_viewing")), str(_main.get("_viewing")) == ID)
	DeskHandoff.listen_viewer()
	var listener: String = _mine() + DeskHandoff.INBOX + DeskHandoff.LISTENER
	_check("it listens in %s: its hold and its listener this process" % _mine(),
		DeskHandoff.viewer_listening() and FileAccess.file_exists(listener)
		and FileAccess.get_file_as_string(listener) == str(OS.get_process_id())
		and FileAccess.get_file_as_string(_mine() + "held/pid") == str(OS.get_process_id()))
	_check("...never in a session: no sessions/probe folder, no session made (%s)" % ", ".join(_sessions()),
		not DirAccess.dir_exists_absolute(TabSession.ROOT + "probe") and _sessions() == sessions_before)


## The second start, a process of its own handing [param what] over, with
## [param extra] user arguments.
func _second_start(what: Dictionary, extra: PackedStringArray = PackedStringArray()) -> int:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://viewer_handoff_sent.json"))
	var arguments := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://src/dev/viewer_handoff_probe.gd", "--", "--send=" + JSON.stringify(what)])
	arguments.append_array(extra)
	return OS.create_process(OS.get_executable_path(), arguments)


func _answer() -> Dictionary:
	var path: String = "user://viewer_handoff_sent.json"
	var said: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) \
		if FileAccess.file_exists(path) else null
	return said if said is Dictionary else {}


func _case_file() -> void:
	var folder: String = ProjectSettings.globalize_path("user://viewer handoff")
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("Red car.ldr")
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://models/car.ldr"), path)
	TabSession.started_pid = 0
	var pid: int = _second_start({"file": path})
	_check("a second start given Red car.ldr begun (%d)" % pid, pid > 0)
	await _until(func() -> bool: return not _answer().is_empty())
	var said: Dictionary = _answer()
	print("    the second start: %s" % JSON.stringify(said))
	_check("...it handed the file to the viewer and ended", bool(said.get("took", false)))
	var started: bool = await _until(func() -> bool: return TabSession.started_pid > 0)
	var app: int = TabSession.started_pid
	_check("the viewer started the app (process %d)" % app, started)
	var line: PackedStringArray = await _command_line(app)
	print("    its command line: %s" % " ".join(line))
	_check("...given the file", line.has(path))
	_check("...on the session the person left (no %s), as a double-click starts it" % TabSession.NEW_WINDOW,
		not line.is_empty() and not line.has(TabSession.NEW_WINDOW))
	_check("...marked %s, so it hands the file to no viewer" % DeskHandoff.HANDED_ON,
		line.has(DeskHandoff.HANDED_ON))
	_check("the viewer listens no more: its folder gone",
		not DeskHandoff.viewer_listening() and not DirAccess.dir_exists_absolute(_mine()))
	if app > 0:
		OS.kill(app)
		await _until(func() -> bool: return not OS.is_process_running(app))
	await _until(func() -> bool: return not OS.is_process_running(pid))


func _case_link() -> void:
	DeskHandoff.listen_viewer()
	TabSession.started_pid = 0
	var pid: int = _second_start({"link": "brickworks://brickworks.diy/m/" + ID})
	await _until(func() -> bool: return not _answer().is_empty())
	var said: Dictionary = _answer()
	print("    the second start: %s" % JSON.stringify(said))
	_check("a link is never handed to a viewer: the start opens it itself, at once",
		not said.is_empty() and not bool(said["took"]) and int(said["ms"]) < 1000)
	await _frames(10)
	_check("...and the viewer started nothing", TabSession.started_pid == 0 and DeskHandoff.viewer_listening())
	await _until(func() -> bool: return not OS.is_process_running(pid))


func _case_onward() -> void:
	TabSession.started_pid = 0
	var pid: int = _second_start({"file": "/nowhere/z.ldr"}, PackedStringArray([DeskHandoff.HANDED_ON]))
	await _until(func() -> bool: return not _answer().is_empty())
	var said: Dictionary = _answer()
	print("    the second start: %s" % JSON.stringify(said))
	_check("a start a viewer began (%s) hands its file to no viewer: it opens it itself, at once"
		% DeskHandoff.HANDED_ON, not said.is_empty() and not bool(said["took"]) and int(said["ms"]) < 1000)
	await _until(func() -> bool: return not OS.is_process_running(pid))


## Windows played by processes that only wait: their folders as the app lays
## them out, read by DeskHandoff._windows_up as a start reads them.
func _case_order() -> void:
	DeskHandoff.stop()
	var viewer_pid: int = OS.create_process("sleep", PackedStringArray(["120"]))
	var studio_pid: int = OS.create_process("sleep", PackedStringArray(["120"]))
	var viewer: String = DeskHandoff.VIEWERS + str(viewer_pid) + "/"
	var studio: String = TabSession.ROOT + "vwrst/"
	for pair: Array in [[viewer, viewer_pid], [studio, studio_pid]]:
		DirAccess.make_dir_recursive_absolute(str(pair[0]) + "held")
		DirAccess.make_dir_recursive_absolute(str(pair[0]) + DeskHandoff.INBOX)
		_put(str(pair[0]) + "held/pid", str(pair[1]))
		_put(str(pair[0]) + DeskHandoff.INBOX + DeskHandoff.LISTENER, str(pair[1]))
		_put(str(pair[0]) + DeskHandoff.FRONT, "1")
	_check("a studio window and a viewer up: a file goes to the studio window",
		Array(DeskHandoff._windows_up(true)) == [studio])
	_check("...and a link, or a start a viewer began, never looks for a viewer",
		Array(DeskHandoff._windows_up(false)) == [studio])
	OS.kill(studio_pid)
	# Asked whether it runs, Godot reaps it: a zombie keeps its /proc folder.
	await _until(func() -> bool: return not OS.is_process_running(studio_pid))
	_check("the studio window gone: a file goes to the viewer", Array(DeskHandoff._windows_up(true)) == [viewer])
	OS.kill(viewer_pid)
	await _until(func() -> bool: return not OS.is_process_running(viewer_pid))
	_check("the viewer gone too: no window", DeskHandoff._windows_up(true).is_empty())
	DeskHandoff.listen_viewer()
	_check("...and the next viewer to listen clears the folder it left",
		not DirAccess.dir_exists_absolute(viewer) and DeskHandoff.viewer_listening())
	DeskHandoff.stop()
	for file: String in ["held/pid", DeskHandoff.INBOX + DeskHandoff.LISTENER, DeskHandoff.FRONT]:
		DirAccess.remove_absolute(studio + file)
	for inner: String in ["held", DeskHandoff.INBOX, ""]:
		DirAccess.remove_absolute(studio + inner)


func _put(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## The arguments process [param pid] was started with, as /proc says, once
## it has become the app (read at once, it can still be this one's copy).
func _command_line(pid: int) -> PackedStringArray:
	var out := PackedStringArray()
	for _try: int in 40:
		await create_timer(0.25).timeout
		var file: FileAccess = FileAccess.open("/proc/%d/cmdline" % pid, FileAccess.READ) if pid > 0 else null
		if file == null:
			return out
		var bytes: PackedByteArray = file.get_buffer(1 << 16)
		out.clear()
		var start: int = 0
		for index: int in bytes.size():
			if bytes[index] == 0:
				out.append(bytes.slice(start, index).get_string_from_utf8())
				start = index + 1
		if out.has(DeskHandoff.HANDED_ON):
			return out
	return out
