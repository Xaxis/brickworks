## deskfiles: a second start's file or link handed to the studio window that
## is up (DeskHandoff, desktopwalk 5, 2026-12-15).
##
##   godot --headless --path . --script src/dev/handoff_probe.gd
##
## The probe plays a studio window (its own session, held and listening) and
## starts the app's hand-off as a second start does, in a process of its own
## (this script again, with --send=JSON: DeskHandoff.hand, then quit):
##
## file     Red car.ldr handed over: a tab "Red car" in this window within
##          seconds, and the second start ends saying it handed it over.
## launcher A Linux package's launcher's request (the argument as given, a
##          file:// address): the tab, the request taken.
## held     A launcher's request while a frame holds the main loop 3 s (with
##          no GPU, the first frame of a model just opened held it 24 s while
##          the driver compiled its pipelines: deblaunch): taken within a
##          second, during the frame, by the window's thread, and a tab once
##          the frame ends. Taken between frames, it waited out the frame.
## none     No window listening: hand() says no at once, nothing waited for.
## hung     A window whose main loop has stopped (DeskHandoff.ALIVE_MS, here
##          1 s): it takes nothing, the second start waits its 5 s, takes
##          the file back and opens it itself; the inbox is left empty.
## page     A link to a page the app has nothing for: the browser, from here.
## shared   A shared model's link (/m/ID): fetched and opened in a tab of its
##          own, credited to the link.
extends SceneTree

const WATCHDOG := 600.0
const CASES := ["file", "launcher", "held", "none", "hung", "page", "shared"]
const ME := "hndfa"

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _bar: ModelBar


## A shared model's page answered here, with no network.
class Shared extends SharedModels:
	var body: Dictionary = {}

	func fetch(_id: String, _version: int = 0) -> Dictionary:
		return {"code": 200, "body": body}


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--send="):
			_send.call_deferred(argument.trim_prefix("--send="))
			return
	_run.call_deferred()


## The second start's half: hand [param said] over, say whether it was
## taken in a file beside the inbox, and end.
func _send(said: String) -> void:
	var what: Variant = JSON.parse_string(said)
	var began: int = Time.get_ticks_msec()
	var took: bool = DeskHandoff.hand(self, what if what is Dictionary else {})
	var out: FileAccess = FileAccess.open("user://handoff_sent.json", FileAccess.WRITE)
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


## [param test] true, looked at each frame, for up to [constant WAIT_S]: a
## second start is a process of its own, which a loaded box took 12 s to
## start (by frames, a wait of 1,800 ended before it had).
func _until(test: Callable, _frames: int = 0) -> bool:
	var since: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < WAIT_S * 1000:
		if test.call():
			return true
		await process_frame
	return test.call()


const WAIT_S := 90


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("handoff probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_main.set("_start_decided", true)
	_bar = _main.get("_bar")
	# A studio window of a person's: a session of its own, held, listening.
	_check("this window holds a session of its own", TabSession._hold(ME))
	DeskHandoff.listen()
	_check("...and listens: it is the window a second start finds",
		Array(DeskHandoff._windows_up()) == [] and FileAccess.file_exists(TabSession.path("inbox/listener")))
	# Its own process is never its own target; another process finds it.
	for name: String in CASES:
		print("\n== %s" % name)
		var before: int = _failures
		await call("_case_" + name)
		print("CASE %s: %s" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before)])
	DeskHandoff.stop()
	_check("...and its thread stopped when asked", DeskHandoff._taker == null)
	TabSession.release()
	print("\nhandoff probe: %d checks, %s" % [_checks, "all passed" if _failures == 0
		else "%d FAILED" % _failures])
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _store() -> ModelStore:
	return (_main.get("_docs") as DocumentManager).active().doc.store


func _shown_tab() -> String:
	var tabs: Dictionary = _main.call("tabs_state")
	var titles: Array = tabs.get("titles", [])
	var shown: int = int(tabs.get("shown", -1))
	return str(titles[shown]) if shown >= 0 and shown < titles.size() else ""


## The second start, a process of its own handing [param what] over: its
## process id. Its answer is user://handoff_sent.json ([method _answer]).
func _second_start(what: Dictionary) -> int:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://handoff_sent.json"))
	return OS.create_process(OS.get_executable_path(), PackedStringArray(["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "--script", "res://src/dev/handoff_probe.gd", "--",
		"--send=" + JSON.stringify(what)]))


func _answer() -> Dictionary:
	var path: String = "user://handoff_sent.json"
	var said: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) \
		if FileAccess.file_exists(path) else null
	return said if said is Dictionary else {}


func _inbox_left() -> PackedStringArray:
	var left := PackedStringArray()
	for file: String in DirAccess.get_files_at(TabSession.path("inbox/")):
		if file != DeskHandoff.LISTENER:
			left.append(file)
	return left


func _case_file() -> void:
	var folder: String = ProjectSettings.globalize_path("user://handoff probe")
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("Red car.ldr")
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://models/car.ldr"), path)
	var began: int = Time.get_ticks_msec()
	var pid: int = _second_start({"file": path})
	_check("a second start begun (%d)" % pid, pid > 0)
	var shown: bool = await _until(func() -> bool:
		return _shown_tab() == "Red car" and not _bar.is_opening(), 3600)
	var ms: int = Time.get_ticks_msec() - began
	_check("Red car.ldr is a tab of this window, shown, %d ms after the second start began" % ms,
		shown and ms < WAIT_S * 1000)
	_check("...bound to the file: Save writes it", _bar.disk != null and _bar.disk.path == path)
	await _until(func() -> bool: return not _answer().is_empty(), 600)
	var said: Dictionary = _answer()
	print("    the second start: %s" % JSON.stringify(said))
	_check("the second start was told it was taken, and ended", bool(said.get("took", false))
		and await _until(func() -> bool: return not OS.is_process_running(pid), 600))
	_check("...the inbox left empty", _inbox_left().is_empty())


## As a Linux package's launcher hands it over before the engine starts
## (tools/release.py HAND_OFF_SH): the argument as given, a file:// address.
func _case_launcher() -> void:
	var folder: String = ProjectSettings.globalize_path("user://handoff probe")
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("Launched car.ldr")
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://models/car.ldr"), path)
	var inbox: String = TabSession.path("inbox/")
	var file: FileAccess = FileAccess.open(inbox + "1-launched.part", FileAccess.WRITE)
	file.store_string(JSON.stringify({"arg": "file://" + path.uri_encode().replace("%2F", "/"), "from": 1}))
	file.close()
	DirAccess.rename_absolute(inbox + "1-launched.part", inbox + "1-launched.json")
	var shown: bool = await _until(func() -> bool:
		return _shown_tab() == "Launched car" and not _bar.is_opening())
	_check("a launcher's file:// address is a tab of this window: %s" % _shown_tab(), shown)
	_check("...its request taken", not FileAccess.file_exists(inbox + "1-launched.json"))


## A launcher's request while one frame holds the main loop: this loop held
## 3 s here, watching the request, as the driver's pipeline compile held it.
func _case_held() -> void:
	var folder: String = ProjectSettings.globalize_path("user://handoff probe")
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("Held car.ldr")
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://models/car.ldr"), path)
	var inbox: String = TabSession.path("inbox/")
	var file: FileAccess = FileAccess.open(inbox + "2-held.part", FileAccess.WRITE)
	file.store_string(JSON.stringify({"arg": path, "from": 2}))
	file.close()
	DirAccess.rename_absolute(inbox + "2-held.part", inbox + "2-held.json")
	var began: int = Time.get_ticks_msec()
	var took_ms: int = -1
	while Time.get_ticks_msec() - began < 3000:
		if took_ms < 0 and not FileAccess.file_exists(inbox + "2-held.json"):
			took_ms = Time.get_ticks_msec() - began
		OS.delay_msec(10)
	_check("a frame holding the main loop 3 s: the launcher's request taken during it, in %d ms" % took_ms,
		took_ms >= 0 and took_ms < 1000)
	var shown: bool = await _until(func() -> bool:
		return _shown_tab() == "Held car" and not _bar.is_opening())
	_check("...and a tab of this window once the frame ended: %s" % _shown_tab(), shown)


func _case_none() -> void:
	DeskHandoff._listening = false
	DirAccess.remove_absolute(TabSession.path("inbox/" + DeskHandoff.LISTENER))
	var began: int = Time.get_ticks_msec()
	var pid: int = _second_start({"file": "/nowhere/x.ldr"})
	await _until(func() -> bool: return not _answer().is_empty(), 1800)
	var said: Dictionary = _answer()
	print("    the second start: %s (%d ms)" % [JSON.stringify(said), Time.get_ticks_msec() - began])
	_check("no window listening: the second start opens it itself, waiting for nothing",
		not said.is_empty() and not bool(said["took"]) and int(said["ms"]) < 1000)
	await _until(func() -> bool: return not OS.is_process_running(pid), 600)
	DeskHandoff.listen()


func _case_hung() -> void:
	# Listening by its file, its main loop stopped: a window that hangs. Its
	# thread takes nothing once the loop has not run for 1 s.
	DeskHandoff.alive_for(1000)
	_main.set_process(false)
	await create_timer(1.5).timeout
	var pid: int = _second_start({"file": "/nowhere/y.ldr"})
	await _until(func() -> bool: return not _answer().is_empty(), 1800)
	var said: Dictionary = _answer()
	print("    the second start: %s" % JSON.stringify(said))
	_check("a window that takes nothing: the second start waits its %d ms, takes it back and opens it itself"
		% DeskHandoff.WAIT_MS, not said.is_empty() and not bool(said["took"])
		and int(said["ms"]) >= DeskHandoff.WAIT_MS and int(said["ms"]) < DeskHandoff.WAIT_MS + 3000)
	_check("...the inbox left empty: %s" % ", ".join(_inbox_left()), _inbox_left().is_empty())
	await _until(func() -> bool: return not OS.is_process_running(pid), 600)
	_main.set_process(true)
	DeskHandoff.alive_for(DeskHandoff.ALIVE_MS)
	await _frames(2)


func _case_page() -> void:
	Outside.opened.clear()
	var pid: int = _second_start({"link": "brickworks://brickworks.diy/gallery"})
	_check("a link to a page the app has nothing for opens it in the browser, from this window",
		await _until(func() -> bool: return Outside.opened.has("https://brickworks.diy/gallery"), 1800))
	await _until(func() -> bool: return not OS.is_process_running(pid), 600)
	_check("...and the second start was told it was taken", bool(_answer().get("took", false)))


func _case_shared() -> void:
	var shared := Shared.new()
	shared.body = {"name": "Handed Lighthouse", "version": 2,
		"model": FileAccess.get_file_as_string("res://models/car.ldr")}
	var was: Variant = _main.get("_shared")
	_main.set("_shared", shared)
	var pid: int = _second_start({"link": "brickworks://brickworks.diy/m/AbCdEfGh12"})
	var shown: bool = await _until(func() -> bool:
		return _shown_tab() == "Handed Lighthouse" and not _bar.is_opening(), 3600)
	_check("a shared model's link opens it in a tab of this window: %s" % _shown_tab(), shown)
	_check("...credited to its link, as Open in Brickworks' copy is",
		_store().remixed_from == "AbCdEfGh12" and _store().remixed_from_version == 2)
	await _until(func() -> bool: return not OS.is_process_running(pid), 600)
	_main.set("_shared", was)
	shared.free()
