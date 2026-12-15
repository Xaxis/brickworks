## The desktop app's crash report (CrashReport): what the next start tells
## /admin of a run that crashed, and when it tells nothing.
##
##   godot --headless --path . --script src/dev/crash_report_probe.gd
##
## Before desktopparity (12-14) a desktop crash reached nobody: the web's page
## tells its own (src/boot/shell.html brickworksCrash), and the desktop app
## had no page left to send from. This run's data folder (tools/probe.sh gives
## one) is the person's: a run's mark in user://crash/, its log in user://logs/
## as the engine writes it, crash handler's lines and all, from a home of
## /home/ada-lovelace with a user named ada-lovelace, the app unpacked in
## ~/Apps/Brickworks. Then:
##
##   1. The report from that log: the crash's line, its backtrace, the 40
##      lines before it, the build, the system and the GPU, still starting or
##      not. Not one line holds the home folder, the user name, an email
##      address, a token or a model's name in quotes.
##   2. A run gone with no crash in its log is told only if it went while
##      starting; one gone after its start is not (killed, logged out).
##      An engine error said again and again is said once (desktopwalk,
##      12-15: 40 lines of one popup's disconnect errors).
##   3. Which marks are runs gone: a process that is not running is; pid 1
##      (running) and this run's own are not.
##   4. The send, to a stand-in for /api/plans?op=crash on this machine (never
##      the live site): one POST, as a check's (test), the report as above,
##      every mark forgotten after; a second send in the same start sends
##      nothing. The person told in one bell line (CrashReport.tell), with
##      Settings: desktopwalk's next start after a forced stop said nothing.
##   5. Settings, Send crash reports off: nothing sent, the marks forgotten;
##      the bell line still says it closed, with no word of a report.
##   6. A check that did not ask for the report (a smoke's, BRICKWORKS_CHECK):
##      nothing sent, nothing said.
extends SceneTree

const PORT := 16861
const HOME := "/home/ada-lovelace"
const USER := "ada-lovelace"
const APP := "/home/ada-lovelace/Apps/Brickworks"

var _failures: int = 0
var _heard: Array[String] = []


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	var from: Dictionary = {"home": HOME, "user": USER, "app": APP, "image": ""}
	var token: String = "4242-a1b2c3d4e5f6"
	var lines: PackedStringArray = ["Godot Engine v4.7.2.stable.official - https://godotengine.org",
		"Vulkan 1.3.278 - Forward+ - Using Device #0: AMD - AMD Radeon RX 6600 (RADV NAVI23)", ""]
	lines.append(CrashReport.MARK_LINE + token)
	for n: int in 50:
		lines.append("line %d of the start" % n)
	lines.append_array([
		"opened “Ada’s secret castle” · 61 parts from /home/ada-lovelace/Models/castle.ldr",
		"signed in as ada@example.com",
		"saved C:\\Users\\Ada Lovelace\\Documents\\castle.ldr",
		"refresh abcdefghijklmnopqrstuvwxyz0123456789ABCD",
		"ada-lovelace's models at ~/Models",
		"",
		"================================================================",
		"handle_crash: Program crashed with signal 11",
		"Engine version: Godot Engine v4.7.2.stable.official (abcdef0123456789abcdef0123456789abcdef01)",
		"Dumping the backtrace. Please include this when reporting the bug to the project developer.",
		"[1] /lib/x86_64-linux-gnu/libc.so.6(+0x45330) [0x7f2b1c845330] (??:0)",
		"[2] /home/ada-lovelace/Apps/Brickworks/brickworks.x86_64(+0x2b0c1f4) [0x55d1a2b0c1f4] (??:0)",
		"[3] /tmp/.mount_Brickwa1B2c3/usr/bin/brickworks.x86_64(+0x1a2b3c) [0x55d1a21a2b3c] (??:0)",
		"-- END OF C++ BACKTRACE --",
		"================================================================",
		"GDScript backtrace (most recent call first):",
		"    [0] _open (res://src/main.gd:7123)",
		"-- END OF GDSCRIPT BACKTRACE --",
		"================================================================"])
	var mark: Dictionary = {"token": token, "pid": 4242, "at": int(Time.get_unix_time_from_system()) - 90,
		"stage": "up", "check": false, "version": "0.20.0", "build": "ce51b2e13", "package": "appimage",
		"system": "Linux", "display": "X11", "renderer": "forward_plus", "driver": "vulkan",
		"gpu": "AMD Radeon RX 6600 (RADV NAVI23)"}

	print("\n1. the report of a crash")
	var report: Dictionary = CrashReport.report_of(mark, "\n".join(lines), from)
	print(JSON.stringify(report, "  "))
	_check("its message is the crash's line", report.get("message") == "Program crashed with signal 11")
	_check("its stack is the backtrace, frames and the script's",
		str(report.get("stack", "")).contains("[2] <app>/brickworks.x86_64(+0x2b0c1f4)")
		and str(report.get("stack", "")).contains("_open (res://src/main.gd:7123)"))
	var before: Array = report.get("lines", [])
	_check("its lines are the %d before the crash (at most %d), the run's own"
		% [before.size(), CrashReport.LINES_MOST], before.size() == CrashReport.LINES_MOST
		and not str(before).contains("Godot Engine v4.7.2.stable.official - https")
		and before.has("<user>'s models at ~/Models"))
	_check("it says the build, the system, the GPU and that it had started", report.get("build") == "ce51b2e13"
		and str(report.get("agent")).begins_with("Brickworks/0.20.0 (Linux") and str(report.get("gpu")).contains("RX 6600")
		and report.get("stage") == "up" and report.get("page") == "/desktop")
	var details: Dictionary = report.get("details", {})
	_check("its details: signal 11, the AppImage, crashed, the log found", int(details.get("signal", 0)) == 11
		and details.get("package") == "appimage" and details.get("crashed") == true and details.get("log_found") == true)
	_check("every detail is a name the server keeps", details.keys().all(func(name: Variant) -> bool:
		return RegEx.create_from_string("^[a-z_]{1,30}$").search(str(name)) != null) and details.size() <= 12)
	var sent: String = JSON.stringify(report)
	for gone: String in ["ada-lovelace", "Ada Lovelace", "ada@example.com", "secret castle",
			"abcdefghijklmnopqrstuvwxyz0123456789ABCD", "/home/", "Apps/Brickworks"]:
		_check("nothing of the person: no %s" % gone, not sent.contains(gone))
	_check("...and what stood for them is said: ~, <user>, <app>, <email>, <token>",
		sent.contains("~/Models/castle.ldr") and sent.contains("C:\\\\Users\\\\<user>\\\\Documents")
		and sent.contains("<email>") and sent.contains("<token>") and sent.contains("<app>/"))

	print("\n2. a run gone with no crash in its log, as a release build's goes")
	var quiet: PackedStringArray = lines.slice(0, 40)
	var up: Dictionary = CrashReport.report_of(mark, "\n".join(quiet), from)
	_check("gone after its start: told as %s, its lines with it" % up.get("message"),
		up.get("message") == "Brickworks stopped without quitting" and up.get("stage") == "up"
		and (up.get("lines", []) as Array).size() == 36 and (up.get("details", {}) as Dictionary).get("crashed") == false)
	var starting: Dictionary = mark.duplicate()
	starting["stage"] = "starting"
	var stopped: Dictionary = CrashReport.report_of(starting, "\n".join(quiet), from)
	_check("gone while starting: told as %s" % stopped.get("message"),
		stopped.get("message") == "Brickworks stopped without quitting while starting" and stopped.get("stage") == "starting")
	_check("a run whose log is gone is told without lines",
		(CrashReport.report_of(starting, "", from).get("details", {}) as Dictionary).get("log_found") == false)
	var placed: Dictionary = _with(mark, {"boot": "boot-a", "session": "7"})
	_check("the machine restarted since (another boot id): nothing to tell",
		CrashReport.report_of(placed, "\n".join(quiet), from, {"boot": "boot-b", "session": "7"}).is_empty())
	_check("its login session ended since (another session): nothing to tell",
		CrashReport.report_of(placed, "\n".join(quiet), from, {"boot": "boot-a", "session": "9"}).is_empty())
	_check("the same boot and session: told",
		not CrashReport.report_of(placed, "\n".join(quiet), from, {"boot": "boot-a", "session": "7"}).is_empty())
	_check("this machine says its boot: %s" % CrashReport.boot_id(), CrashReport.boot_id().length() == 36)
	# desktopwalk's 40 lines were two engine errors said again and again, the
	# app's own pushed out (12-15): each line is said once, an error with
	# its "at:" line as one.
	var noisy: PackedStringArray = lines.slice(0, 6)
	for n: int in 12:
		noisy.append_array(["ERROR: Attempt to disconnect a nonexistent connection from 'root:<Window#1>'. Signal: 'focus_entered', callable: ''.",
			"   at: _disconnect (core/object/object.cpp:1644)",
			"ERROR: Attempt to disconnect a nonexistent connection from 'root:<Window#1>'. Signal: 'tree_exited', callable: ''.",
			"   at: _disconnect (core/object/object.cpp:1644)"])
		if n == 5:
			noisy.append("update: You're up to date (0.20.0)")
	var once: Array = CrashReport.report_of(mark, "\n".join(noisy), from).get("lines", [])
	var counted: Dictionary = {}
	for line: Variant in once:
		counted[line] = int(counted.get(line, 0)) + 1
	_check("an engine error said 24 times is said once, each with its at: line, the app's own lines kept: %d lines"
		% once.size(), once.size() == 7 and once.has("update: You're up to date (0.20.0)")
		and once.has("line 1 of the start") and counted.get("   at: _disconnect (core/object/object.cpp:1644)") == 2
		and counted.values().filter(func(times: int) -> bool: return times > 1).size() == 1)

	print("\n3. which runs are gone")
	DirAccess.make_dir_recursive_absolute(CrashReport.WHERE)
	DirAccess.make_dir_recursive_absolute(CrashReport.LOGS)
	var dead: int = _no_process()
	_write_mark("running-%d-dead.json" % dead, _with(mark, {"token": "%d-dead" % dead, "pid": dead}))
	_write_mark("running-1-alive.json", _with(mark, {"token": "1-alive", "pid": 1}))
	_write_mark("running-old.json", _with(mark, {"token": "%d-old" % dead, "pid": dead, "at": int(mark["at"]) - 600}))
	# The gone run's log as this machine's own would be, its home and user
	# name this run's: what send takes out is this machine's (scrub).
	var here_home: String = str(CrashReport.scrub()["home"])
	var here_user: String = str(CrashReport.scrub()["user"])
	_write(CrashReport.LOGS + "godot2026-12-14T02.00.00.log", "\n".join(lines).replace(token, "%d-dead" % dead)
		.replace(HOME, here_home).replace(USER, here_user))
	CrashReport.begin()
	var left: Array[Dictionary] = CrashReport.left_behind()
	var names: Array = left.map(func(entry: Dictionary) -> String: return str((entry["mark"] as Dictionary)["token"]))
	_check("the runs of processes gone, newest first: %s" % str(names), names == ["%d-dead" % dead, "%d-old" % dead])
	_check("its log found by its mark line", CrashReport.log_of("%d-dead" % dead).contains("Program crashed"))

	print("\n4. the send, to a stand-in on this machine")
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:%d" % PORT)
	OS.set_environment("BRICKWORKS_CRASH_CHECK", "1")
	var server := TCPServer.new()
	_check("the stand-in listens on %d" % PORT, server.listen(PORT, "127.0.0.1") == OK)
	CrashReport.send(root, true)
	await _serve(server, 20.0)
	_check("one POST to /api/plans?op=crash: %s" % str(_heard.map(func(said: String) -> String:
		return said.get_slice("\n", 0))), _heard.size() == 1 and _heard[0].begins_with("POST /api/plans?op=crash "))
	var posted: Variant = JSON.parse_string(_heard[0].get_slice("\r\n\r\n", 1)) if _heard.size() == 1 else null
	var body: Dictionary = posted if posted is Dictionary else {}
	_check("the report as above, a check's (test), the other run counted",
		body.get("message") == "Program crashed with signal 11" and body.get("test") == true
		and int((body.get("details", {}) as Dictionary).get("others", -1)) == 1)
	var whole: String = _heard[0] if _heard.size() == 1 else ""
	var person: Array = ["Ada Lovelace", "ada@example.com", "secret castle"]
	if here_home.length() > 1:
		person.append(here_home)
	if here_user.length() >= 2:
		person.append(here_user)
	var found: Array = person.filter(func(gone: String) -> bool: return whole.contains(gone))
	_check("nothing of the person in what was sent: %s" % (str(found) if not found.is_empty() else "none of it"),
		not whole.is_empty() and found.is_empty())
	_check("it says it was sent: %s" % CrashReport.said, CrashReport.said == "sent 200")
	# ...and the person is told, once, in the bell (desktopwalk: the window
	# vanished under a forced stop and the next start said nothing).
	CrashReport.tell(func() -> void: pass)
	var bell: Array = Notices.items().filter(func(item: Dictionary) -> bool: return item["id"] == "crash_told")
	_check("the person is told in one bell line: %s / %s" % [
		str(bell[0]["words"]) if bell.size() == 1 else "none", str(bell[0]["detail"]) if bell.size() == 1 else ""],
		CrashReport.told and bell.size() == 1 and str(bell[0]["words"]) == "Brickworks closed unexpectedly last time"
		and str(bell[0]["detail"]).contains("without your name or your files")
		and str(bell[0]["act_words"]) == "Settings")
	Notices.drop("crash_told")
	_check("the marks of the gone runs are forgotten, this run's and the live one's kept",
		_marks() == ["running-%s.json" % CrashReport._token, "running-1-alive.json"]
		or _marks() == ["running-1-alive.json", "running-%s.json" % CrashReport._token])
	_write_mark("running-again.json", _with(mark, {"token": "%d-again" % dead, "pid": dead}))
	CrashReport.send(root, true)
	await _serve(server, 3.0)
	_check("a second send in the same start sends nothing", _heard.size() == 1)

	print("\n5. Settings, Send crash reports off")
	# Still the check that asks (as a person's run reads its marks), with
	# the person's setting off: nothing goes, whoever asked.
	CrashReport._sent = false
	CrashReport.send(root, false)
	await _serve(server, 3.0)
	_check("nothing sent (%s), the mark forgotten" % CrashReport.said, _heard.size() == 1 and CrashReport.said == "off"
		and not _marks().has("running-again.json"))
	CrashReport.tell(func() -> void: pass)
	var off: Array = Notices.items().filter(func(item: Dictionary) -> bool: return item["id"] == "crash_told")
	_check("...and the person is still told it closed, with no word of a report",
		CrashReport.told and off.size() == 1 and str(off[0]["detail"]).is_empty() and str(off[0]["act_words"]).is_empty())
	Notices.drop("crash_told")
	_write_mark("running-off.json", _with(mark, {"token": "%d-off" % dead, "pid": dead}))
	OS.set_environment("BRICKWORKS_CRASH_CHECK", "0")
	CrashReport._sent = false
	CrashReport.send(root, false)
	_check("a check that did not ask, off: nothing sent (%s), the mark forgotten" % CrashReport.said,
		_heard.size() == 1 and CrashReport.said == "off" and not _marks().has("running-off.json"))

	print("\n6. a check that did not ask")
	_write_mark("running-check.json", _with(mark, {"token": "%d-check" % dead, "pid": dead}))
	CrashReport._sent = false
	CrashReport.send(root, true)
	await _serve(server, 3.0)
	_check("a probe is a check (%s): nothing sent, and no bell line" % CrashReport.said,
		CrashReport.checking() and _heard.size() == 1 and CrashReport.said == "check" and not CrashReport.told)
	server.stop()
	CrashReport.end()
	_check("a clean quit takes this run's mark away", not _marks().any(func(name: String) -> bool:
		return name.contains(str(OS.get_process_id()) + "-")))

	print("\n%s" % ("ALL OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(0 if _failures == 0 else 1)


## Answer every request that comes in [param seconds] as the server does a
## crash kept: 200 {"id": 1}.
func _serve(server: TCPServer, seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if server.is_connection_available():
			var peer: StreamPeerTCP = server.take_connection()
			var got: PackedByteArray = PackedByteArray()
			var since: int = Time.get_ticks_msec()
			while Time.get_ticks_msec() - since < 5000:
				peer.poll()
				var waiting: int = peer.get_available_bytes()
				if waiting > 0:
					got.append_array(peer.get_data(waiting)[1])
				var text: String = got.get_string_from_utf8()
				var head: int = text.find("\r\n\r\n")
				if head >= 0:
					var length: RegExMatch = RegEx.create_from_string("(?i)content-length: *(\\d+)").search(text)
					if length == null or got.size() - (text.substr(0, head + 4).to_utf8_buffer().size()) \
							>= length.get_string(1).to_int():
						break
				await process_frame
			_heard.append(got.get_string_from_utf8())
			peer.put_data(("HTTP/1.1 200 OK\r\ncontent-type: application/json\r\ncontent-length: 8\r\n"
				+ "connection: close\r\n\r\n{\"id\":1}").to_utf8_buffer())
			await process_frame
			peer.disconnect_from_host()
		if CrashReport.said.begins_with("sent") and seconds > 10.0 and _heard.size() > 0:
			return
		await process_frame


## A process number no process has.
static func _no_process() -> int:
	for pid: int in range(4194000, 4000000, -1):
		if not DirAccess.dir_exists_absolute("/proc/%d" % pid):
			return pid
	return 0


static func _with(mark: Dictionary, changes: Dictionary) -> Dictionary:
	var out: Dictionary = mark.duplicate()
	out.merge(changes, true)
	return out


static func _write_mark(name: String, mark: Dictionary) -> void:
	_write(CrashReport.WHERE + name, JSON.stringify(mark))


static func _marks() -> Array:
	var out: Array = Array(DirAccess.get_files_at(CrashReport.WHERE))
	out.sort()
	return out


static func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
