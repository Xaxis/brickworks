## deskpolish (desktopwalk2 L3, 2026-12-17): with only a link's viewer up, a
## model double-clicked opens in the studio and the viewer gives way to it,
## as its own Open in Brickworks leaves for the studio (DeskHandoff
## .mark_viewer, .viewers_leave; Main._watch_other_tabs).
##
##   godot --headless --path . --script src/dev/viewer_handoff_probe.gd
##
## A double-click had started a whole studio stacked over the viewer, and
## both stayed. A first design had the viewer take the file and hold it while
## it started a studio; two reviews found files lost in the holding. Now the
## viewer takes nothing: the start given the file opens it itself, as with
## nothing up, and once listening asks each viewer to go. The probe plays a
## viewer (Main with a link's id) and second starts in processes of their own
## (this script again, with --send=JSON to hand a file over, or --leave to
## ask viewers to go as a studio given a file does):
##
## mark     The viewer says it is up in viewers/<its pid>/held/pid, never a
##          session: no sessions/probe folder, no session made.
## nothing  It takes no hand-off: a start given a file with only the viewer
##          up hands it to nobody, at once, and opens it itself.
## leave    A studio given a file asks it to give way: asked, it goes (here
##          kept, and it says it would).
## clear    A viewer killed leaves its folder: no studio asks it, and the
##          next viewer clears it; a viewer closing takes its own away.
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
		if argument == "--leave":
			_leave.call_deferred()
			return
	_run.call_deferred()


## A second start's half: hand [param said] over, say whether it was taken,
## and end.
func _send(said: String) -> void:
	var what: Variant = JSON.parse_string(said)
	var began: int = Time.get_ticks_msec()
	var took: bool = DeskHandoff.hand(self, what if what is Dictionary else {})
	_answer_with({"took": took, "ms": Time.get_ticks_msec() - began})
	quit(0)


## A studio given a file, listening now: asks the viewers up to go.
func _leave() -> void:
	_answer_with({"asked": DeskHandoff.viewers_leave()})
	quit(0)


func _answer_with(said: Dictionary) -> void:
	var out: FileAccess = FileAccess.open("user://viewer_handoff_sent.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(said))
	out.close()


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
	for name: String in ["mark", "nothing", "leave", "clear"]:
		print("\n== %s" % name)
		var before: int = _failures
		if name == "mark":
			_case_mark(sessions_before)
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


func _case_mark(sessions_before: PackedStringArray) -> void:
	_check("the window is a viewer: %s" % str(_main.get("_viewing")), str(_main.get("_viewing")) == ID)
	DeskHandoff.mark_viewer()
	_check("it says it is up in %s: its hold this process" % _mine(),
		FileAccess.get_file_as_string(_mine() + "held/pid") == str(OS.get_process_id()))
	_check("...never in a session: no sessions/probe folder, no session made (%s)" % ", ".join(_sessions()),
		not DirAccess.dir_exists_absolute(TabSession.ROOT + "probe") and _sessions() == sessions_before)
	_check("...and it listens to nothing", not DeskHandoff.listening()
		and not DirAccess.dir_exists_absolute(_mine() + DeskHandoff.INBOX))


## A second start, a process of its own: [param user] its user arguments.
func _second_start(user: PackedStringArray) -> int:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://viewer_handoff_sent.json"))
	var arguments := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://src/dev/viewer_handoff_probe.gd", "--"])
	arguments.append_array(user)
	return OS.create_process(OS.get_executable_path(), arguments)


func _answer() -> Dictionary:
	var path: String = "user://viewer_handoff_sent.json"
	var said: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) \
		if FileAccess.file_exists(path) else null
	return said if said is Dictionary else {}


func _case_nothing() -> void:
	var pid: int = _second_start(PackedStringArray(["--send=" + JSON.stringify({"file": "/nowhere/Red car.ldr"})]))
	await _until(func() -> bool: return not _answer().is_empty())
	var said: Dictionary = _answer()
	print("    the second start: %s" % JSON.stringify(said))
	_check("with only the viewer up, a start given a file hands it to nobody, at once: it opens it itself",
		not said.is_empty() and not bool(said["took"]) and int(said["ms"]) < 1000)
	_check("...and the viewer was asked nothing", not DeskHandoff.asked_to_leave())
	await _until(func() -> bool: return not OS.is_process_running(pid))


func _case_leave() -> void:
	var pid: int = _second_start(PackedStringArray(["--leave"]))
	await _until(func() -> bool: return not _answer().is_empty())
	var said: Dictionary = _answer()
	print("    the studio: %s" % JSON.stringify(said))
	_check("a studio given a file, listening, asks the one viewer up to give way",
		int(said.get("asked", -1)) == 1 and DeskHandoff.asked_to_leave())
	var gave_way: bool = await _until(func() -> bool: return bool(_main.get("gave_way")))
	_check("...and the viewer gives way (kept here: the probe is it)", gave_way)
	await _until(func() -> bool: return not OS.is_process_running(pid))


func _case_clear() -> void:
	var gone_pid: int = OS.create_process("sleep", PackedStringArray(["120"]))
	var gone: String = DeskHandoff.VIEWERS + str(gone_pid) + "/"
	DirAccess.make_dir_recursive_absolute(gone + "held")
	_put(gone + "held/pid", str(gone_pid))
	OS.kill(gone_pid)
	# Asked whether it runs, Godot reaps it: a zombie keeps its /proc folder.
	await _until(func() -> bool: return not OS.is_process_running(gone_pid))
	DirAccess.remove_absolute(_mine() + DeskHandoff.LEAVE)
	var pid: int = _second_start(PackedStringArray(["--leave"]))
	await _until(func() -> bool: return not _answer().is_empty())
	_check("a viewer killed (its folder left): a studio asks only the viewer up: %s"
		% JSON.stringify(_answer()), int(_answer().get("asked", -1)) == 1
		and not FileAccess.file_exists(gone + DeskHandoff.LEAVE))
	await _until(func() -> bool: return not OS.is_process_running(pid))
	DirAccess.make_dir_recursive_absolute(gone + "held")
	_put(gone + "held/pid", str(gone_pid))
	DeskHandoff.stop()
	_check("a viewer closing takes its own folder away", not DirAccess.dir_exists_absolute(_mine()))
	DeskHandoff.mark_viewer()
	_check("...and the next viewer clears the one a killed viewer left",
		not DirAccess.dir_exists_absolute(gone) and DirAccess.dir_exists_absolute(_mine()))
	DeskHandoff.stop()
	_check("the last viewer closing leaves no viewers folder", not DirAccess.dir_exists_absolute(DeskHandoff.VIEWERS))


func _put(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
