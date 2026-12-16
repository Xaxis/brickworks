## The desktop app's crash, told to /admin the next time it starts, as the
## web's page tells its own (src/boot/shell.html brickworksCrash, POST
## /api/plans?op=crash, api/_crash.js). A program that has crashed has no
## page left to send from, so each run keeps a mark in its data folder while
## it runs ([method begin]) and takes it away as it quits ([method end]). A
## mark left by a run that has gone is a run that did not quit: the next start
## reads that run's log (its window's own file in user://logs/, WindowLog,
## where a crash handler wrote "Program crashed with signal 11" and the
## backtrace) and sends
## one report ([method send]), then forgets every mark it found.
##
## What is sent is what the web's beacon sends: the crash's line, its
## backtrace, the lines before it, the build, the system and its GPU, and
## whether the run was still starting. Never a model, a name or anything the
## person typed: every line loses the home folder, the user name and the
## app's own folder ([method plain]), then what api/_crash.js plain takes out
## (an email address, a token, words in quotes), here before it leaves.
##
## Nothing is sent:
## - from a check ([method checking]): a probe, check.sh, a run a Claude
##   session started (Outside.held), and the release's smokes, which start
##   the package with BRICKWORKS_CHECK=1 (tools/release.py clean_env) and kill
##   their windows. A check's own mark says so, so not even a person's next
##   start reports it. A check that wants the report (crash_report_probe, the
##   package's crash check) asks with BRICKWORKS_CRASH_CHECK=1: it goes, as a
##   check's (test), to BRICKWORKS_API's stand-in, never the live site
##   (Deployment.api_base).
## - when the person turned it off: Settings, Updates, Crash reports
##   (ShellPrefs "crash_reports").
## - more than once a start.
## The engine's release builds have no crash handler (it is built only into
## debug builds on Linux and macOS): a person's downloaded app that crashes
## leaves no crash line, only its log stopping. So a run gone without
## quitting is told as one ("Brickworks stopped without quitting", while
## starting or once up), with its last lines, unless the machine was
## restarted since (its boot id is another) or its login session ended (its
## XDG_SESSION_ID is another), which end a window without a crash
## (desktopparity, 12-14: an exported build killed by SIGSEGV or SIGTERM went
## the same way, with its mark left behind).
class_name CrashReport
extends RefCounted

const WHERE := "user://crash/"
## Each window's log, a file of its own (WindowLog); a run's is the one with
## its mark line. An earlier version's godot.log files too.
const LOGS := "user://logs/"
## Printed once as the run starts, with its token: the line that says which
## of the logs is this run's.
const MARK_LINE := "crash mark "
## What the engine's crash handler prints (Linux and macOS add the signal).
const CRASHED := "Program crashed"
## What api/_crash.js MOST keeps.
const LINES_MOST := 40
const LINE_MOST := 200
const STACK_MOST := 6000
const MESSAGE_MOST := 300
## A mark not said again for this long is a run gone, where the system
## cannot say whether its process is (no /proc): Main says it every minute.
const GONE_AFTER_S := 180
## On Linux, where /proc says: a mark a day old is gone whatever runs at
## its number (the number given to another program after a restart).
const STALE_S := 86400
## A mark is forgotten after this long unsent (no network at each start).
const KEPT_S := 7 * 86400

## This run's token ("" until [method begin]).
static var _token: String = ""
static var _stage: String = ""
## What the mark says of this run beside its stage, made once.
static var _base: Dictionary = {}
static var _sent: bool = false
## What [method send] did, for a probe and the log: "none" (no run left a
## mark), "off", "check", "nothing" (marks with no crash to tell), "sent
## CODE", "kept" (no answer: tried again next start).
static var said: String = ""
## The report last sent, as sent.
static var last: Dictionary = {}
## Whether [method send] found a run of the person's that went without
## quitting (a crash, a forced stop), sent or not: the start says so once.
static var told: bool = false


## Whether this run is a check's (see the class): it reports nothing unless
## it asked ([method asked]).
static func checking() -> bool:
	return Outside.held() or OS.get_environment("BRICKWORKS_CHECK") == "1"


## A check that wants the report sent, as a check's (test), to its stand-in.
static func asked() -> bool:
	return OS.get_environment("BRICKWORKS_CRASH_CHECK") == "1"


static func _mark_path() -> String:
	return WHERE + "running-" + _token + ".json"


## The run's mark, as it starts. Marks left by runs that have gone are read
## first ([method left_behind] at [method send]), by their own names.
static func begin() -> void:
	if OS.has_feature("web") or not _token.is_empty():
		return
	var bytes: PackedByteArray = Crypto.new().generate_random_bytes(6)
	_token = "%d-%s" % [OS.get_process_id(), bytes.hex_encode()]
	_stage = "starting"
	DirAccess.make_dir_recursive_absolute(WHERE)
	_write()
	print(MARK_LINE + _token)


## The run's start is on the screen.
static func up() -> void:
	if _stage == "starting":
		_stage = "up"
		_write()


## The run is still here (Main, every minute).
static func still_here() -> void:
	if not _token.is_empty():
		_write()


## The run quits as it should: no report of it.
static func end() -> void:
	if not _token.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_mark_path()))
		_token = ""
		_base = {}


static func _write() -> void:
	if _token.is_empty():
		return
	if _base.is_empty():
		_base = {"token": _token, "pid": OS.get_process_id(), "at": int(Time.get_unix_time_from_system()),
			"check": checking(), "version": BuildInfo.version(), "build": str(BuildInfo.stamp().get("commit", "")),
			# Updates is late code on the web, which names nothing of it here.
			"package": str((Later.script(&"Updates").call(&"here") as Dictionary).get("package", "")),
			"system": OS.get_name(),
			"display": DisplayServer.get_name(), "renderer": RenderingServer.get_current_rendering_method(),
			"driver": RenderingServer.get_current_rendering_driver_name(),
			"gpu": RenderingServer.get_video_adapter_name(), "boot": boot_id(),
			"session": OS.get_environment("XDG_SESSION_ID")}
	var mark: Dictionary = _base.duplicate()
	mark["stage"] = _stage
	var file: FileAccess = FileAccess.open(_mark_path(), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(mark))
		file.close()


## The marks of runs that have gone without quitting, newest first: each
## {path, mark, age}.
static func left_behind() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(WHERE):
		return found
	var now: int = int(Time.get_unix_time_from_system())
	for name: String in DirAccess.get_files_at(WHERE):
		if not name.begins_with("running-") or not name.ends_with(".json"):
			continue
		var path: String = WHERE + name
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		var mark: Dictionary = parsed if parsed is Dictionary else {}
		if str(mark.get("token", "")) == _token and not _token.is_empty():
			continue
		var seen: int = FileAccess.get_modified_time(path)
		var age: int = now - seen
		mark["seen"] = seen
		if mark.size() == 1 or _gone(int(mark.get("pid", 0)), age):
			found.append({"path": path, "mark": mark, "age": age})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int((a["mark"] as Dictionary).get("at", 0)) > int((b["mark"] as Dictionary).get("at", 0)))
	return found


## Whether the run at process [param pid], its mark said [param age] seconds
## ago, has gone.
static func _gone(pid: int, age: int) -> bool:
	# This run's own number on another run's mark (this run's own is passed
	# over by its token): that run was before a restart.
	if pid <= 0 or pid == OS.get_process_id():
		return true
	if DirAccess.dir_exists_absolute("/proc/self"):
		return not DirAccess.dir_exists_absolute("/proc/%d" % pid) or age > STALE_S
	return age > GONE_AFTER_S


## The log the run of [param token] wrote: the text of the file in
## [constant LOGS] that has its mark line, or "".
static func log_of(token: String, logs: String = LOGS) -> String:
	if token.is_empty() or not DirAccess.dir_exists_absolute(logs):
		return ""
	for name: String in DirAccess.get_files_at(logs):
		if not name.ends_with(".log"):
			continue
		var text: String = FileAccess.get_file_as_string(logs.path_join(name))
		if text.contains(MARK_LINE + token):
			return text
	return ""


## This boot of the machine's id (Linux; "" elsewhere): another after a
## restart. Read a line at a time, as /proc's files say no length.
static func boot_id() -> String:
	var file: FileAccess = FileAccess.open("/proc/sys/kernel/random/boot_id", FileAccess.READ) \
		if FileAccess.file_exists("/proc/sys/kernel/random/boot_id") else null
	return file.get_line().strip_edges() if file != null else ""


## What this start is, to hold a gone run's mark against: {boot, session}.
static func now_here() -> Dictionary:
	return {"boot": boot_id(), "session": OS.get_environment("XDG_SESSION_ID")}


## What is taken out of every line: {home, user, app}, this machine's.
static func scrub() -> Dictionary:
	var home: String = OS.get_environment("HOME")
	if home.is_empty():
		home = OS.get_environment("USERPROFILE")
	var user: String = OS.get_environment("USER")
	for name: String in ["USERNAME", "LOGNAME"]:
		if user.is_empty():
			user = OS.get_environment(name)
	if user.is_empty() and not home.is_empty():
		user = home.replace("\\", "/").rstrip("/").get_file()
	var app: String = OS.get_executable_path().get_base_dir()
	var image: String = OS.get_environment("APPIMAGE")
	return {"home": home.rstrip("/\\"), "user": user, "app": app,
		"image": image.get_base_dir() if not image.is_empty() else ""}


## [param text] with nothing of the person in it: the app's folder said as
## <app>, the home folder as ~, any other home or user folder's owner and
## the user name as <user>; then what api/_crash.js plain takes out.
static func plain(text: String, from: Dictionary) -> String:
	var out: String = text
	for key: String in ["image", "app"]:
		var folder: String = str(from.get(key, ""))
		if folder.length() > 1 and folder != "/":
			out = out.replace(folder, "<app>")
	var home: String = str(from.get("home", ""))
	if home.length() > 1:
		out = out.replace(home, "~")
		out = out.replace(home.replace("/", "\\"), "~")
	out = _HOMES.sub(out, "$1<user>", true)
	out = _WINDOWS_HOMES.sub(out, "$1<user>", true)
	var user: String = str(from.get("user", ""))
	if user.length() >= 2:
		var named := RegEx.create_from_string("(?i)(?<![A-Za-z0-9_.-])" + _escaped(user) + "(?![A-Za-z0-9_-])")
		if named.is_valid():
			out = named.sub(out, "<user>", true)
	out = _CONTROL.sub(out, " ", true)
	out = _EMAIL.sub(out, "<email>", true)
	out = _JWT.sub(out, "<token>", true)
	out = _QUERY.sub(out, "$1", true)
	for run: RegExMatch in _LONG.search_all(out):
		var word: String = run.get_string()
		if _SHA.search(word) == null:
			out = out.replace(word, "<token>")
	out = _QUOTED.sub(out, "\"…\"", true)
	return out


## Any home or user folder's owner: /home/NAME, /var/home/NAME, /Users/NAME,
## /media/NAME, /run/media/NAME; and C:\Users\NAME, where a name may have a
## space. api/_crash.js plain has the same rule as one.
static var _HOMES := RegEx.create_from_string(
	"((?:^|[\\s\"'(=:\\[])(?:/var/home|/home|/Users|/usr/home|/run/media|/media)/)[^/\\\\\\s\"':)]+")
static var _WINDOWS_HOMES := RegEx.create_from_string(
	"([A-Za-z]:[\\\\/](?:Users|Documents and Settings)[\\\\/])[^\\\\/\"':)\\n]+")
static var _CONTROL := RegEx.create_from_string("[\\x{00}-\\x{08}\\x{0b}-\\x{1f}\\x{7f}]")
static var _EMAIL := RegEx.create_from_string("[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}")
static var _JWT := RegEx.create_from_string("\\beyJ[A-Za-z0-9_-]{8,}(?:\\.[A-Za-z0-9_-]+){0,2}")
static var _QUERY := RegEx.create_from_string("(https?://[^\\s?#\"')]+)[?#][^\\s\"')]*")
static var _LONG := RegEx.create_from_string("\\b[A-Za-z0-9_-]{32,}\\b")
static var _SHA := RegEx.create_from_string("^[0-9a-f]{40}$")
static var _QUOTED := RegEx.create_from_string(
	"\\x{201c}[^\\x{201d}\\n]{0,200}\\x{201d}|\"[^\"\\n]{0,200}\"|\\x{ab}[^\\x{bb}\\n]{0,200}\\x{bb}|\\x{201e}[^\\x{201c}\\n]{0,200}\\x{201c}")


static func _escaped(word: String) -> String:
	var out: String = ""
	for character: String in word:
		out += ("\\" + character) if "\\^$.|?*+()[]{}/".contains(character) else character
	return out


## The report of the run [param mark] stood for, from its [param log_text],
## with [param from] taken out of every line ([method plain]); {} when there
## is nothing to tell: the machine restarted or the login session ended
## since, by [param here] ([method now_here]) against the mark's.
static func report_of(mark: Dictionary, log_text: String, from: Dictionary, here: Dictionary = {}) -> Dictionary:
	for key: String in ["boot", "session"]:
		var then: String = str(mark.get(key, ""))
		var now: String = str(here.get(key, ""))
		if not then.is_empty() and not now.is_empty() and then != now:
			return {}
	var lines: PackedStringArray = log_text.replace("\r", "").split("\n")
	var first: int = 0
	var token: String = str(mark.get("token", ""))
	for index: int in lines.size():
		if not token.is_empty() and lines[index].contains(MARK_LINE + token):
			first = index + 1
			break
	var crashed: int = -1
	for index: int in range(first, lines.size()):
		if lines[index].contains(CRASHED):
			crashed = index
			break
	var stage: String = "starting" if str(mark.get("stage", "")) == "starting" else "up"
	var before: PackedStringArray = said_once(lines.slice(first, crashed if crashed >= 0 else lines.size()), from)
	before = before.slice(maxi(0, before.size() - LINES_MOST))
	var message: String = "Brickworks stopped without quitting" + (" while starting" if stage == "starting" else "")
	var stack: String = ""
	var signal_number: int = 0
	if crashed >= 0:
		var said_line: String = lines[crashed]
		message = said_line.substr(said_line.find(CRASHED)).strip_edges()
		var number: RegExMatch = RegEx.create_from_string("signal (\\d+)").search(message)
		signal_number = number.get_string(1).to_int() if number != null else 0
		var after: PackedStringArray = PackedStringArray()
		for line: String in lines.slice(crashed + 1):
			if not line.strip_edges().is_empty():
				after.append(plain(line.strip_edges(false, true), from).left(LINE_MOST))
		stack = "\n".join(after).left(STACK_MOST)
	var at: int = int(mark.get("at", 0))
	var seen: int = int(mark.get("seen", 0))
	var details: Dictionary = {"system": str(mark.get("system", "")), "version": str(mark.get("version", "")),
		"package": str(mark.get("package", "")), "display": str(mark.get("display", "")),
		"renderer": str(mark.get("renderer", "")), "driver": str(mark.get("driver", "")),
		"crashed": crashed >= 0, "signal": signal_number, "log_found": not log_text.is_empty()}
	# How long it ran, to within the minute its mark is said again in.
	if at > 0 and seen >= at:
		details["ran_s"] = seen - at
	var build: String = str(mark.get("build", "")).to_lower()
	return {"message": plain(message, from).left(MESSAGE_MOST), "stack": stack, "lines": Array(before),
		"build": build if RegEx.create_from_string("^[0-9a-f]{0,40}$").search(build) != null else "",
		"agent": ("Brickworks/%s (%s; %s)" % [str(mark.get("version", "")), str(mark.get("system", "")),
			OS.get_distribution_name() if not OS.has_feature("web") else ""]).left(300),
		"gpu": plain(str(mark.get("gpu", "")), from).left(200), "page": "/desktop", "stage": stage,
		"details": details}


## [param lines] as the report keeps them ([method plain], cut to
## [constant LINE_MOST]), each said once: an engine error and its "   at:"
## line are one, and one said again is left out where it came again.
## desktopwalk's 40 lines were the same two engine errors over and over
## ("Attempt to disconnect a nonexistent connection from 'root'", from a
## popup the engine closes) with the app's own lines pushed out (12-15).
static func said_once(lines: PackedStringArray, from: Dictionary) -> PackedStringArray:
	var groups: Array[PackedStringArray] = []
	for line: String in lines:
		if line.strip_edges().is_empty():
			continue
		var kept: String = plain(line.strip_edges(false, true), from).left(LINE_MOST)
		if line.strip_edges().begins_with("at: ") and not groups.is_empty():
			groups[-1].append(kept)
		else:
			groups.append(PackedStringArray([kept]))
	var seen: Dictionary = {}
	var out: PackedStringArray = PackedStringArray()
	for group: PackedStringArray in groups:
		var key: String = "\n".join(group)
		if not seen.has(key):
			seen[key] = true
			out.append_array(group)
	return out


## Once a start, when the window is up: the newest run that went without
## quitting, told to /admin, and every mark found forgotten. [param wanted]
## is the person's Settings, Crash reports. [param host] holds the request.
static func send(host: Node, wanted: bool) -> void:
	if OS.has_feature("web") or _sent:
		return
	_sent = true
	told = false
	var left: Array[Dictionary] = left_behind()
	if left.is_empty():
		said = "none"
		return
	if not asked() and checking():
		said = "off" if not wanted else "check"
		_forget(left)
		return
	var report: Dictionary = {}
	for entry: Dictionary in left:
		var mark: Dictionary = entry["mark"]
		if bool(mark.get("check", false)) and not asked():
			continue
		report = report_of(mark, log_of(str(mark.get("token", ""))), scrub(), now_here())
		if not report.is_empty():
			report["details"]["others"] = left.size() - 1
			if asked() or bool(mark.get("check", false)):
				report["test"] = true
			break
	if report.is_empty():
		said = "nothing"
		_forget(left)
		return
	# A run of the person's went without quitting: Main tells them in the
	# bell, sent or not. desktopwalk's window vanished under GNOME's Force
	# Quit and the next start said nothing at all, while a report left (12-15).
	told = true
	if not wanted:
		said = "off"
		_forget(left)
		return
	last = report
	var answer: Array = await PageFetch.ask(host, Deployment.api_base() + "/api/plans?op=crash",
		PackedStringArray(["content-type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify(report), 20.0)
	var code: int = int(answer[1]) if int(answer[0]) == HTTPRequest.RESULT_SUCCESS else 0
	# Kept for the next start when nothing answered or the server could not
	# keep it then; forgotten once it was heard, kept or refused.
	if code == 0 or code >= 500:
		said = "kept"
		var now: int = int(Time.get_unix_time_from_system())
		_forget(left.filter(func(entry: Dictionary) -> bool:
			return now - int((entry["mark"] as Dictionary).get("at", now)) > KEPT_S))
		return
	said = "sent %d" % code
	print("crash report: %s, sent (%d)" % [str(report["message"]), code])
	_forget(left)


## What [method send] found, told to the person in one bell line (Notices
## "crash_told"): the app closed unexpectedly, and, when a report went (or
## goes at the next start), that it holds no name or file, with Settings
## ([param settings] opens it at Updates, where it is turned off). Nothing
## when no run of theirs went without quitting.
static func tell(settings: Callable) -> void:
	if not told:
		return
	var sent: bool = said != "off"
	Notices.post("crash_told", String(TranslationServer.translate("Brickworks closed unexpectedly last time")),
		String(TranslationServer.translate("Settings")) if sent else "", settings if sent else Callable(),
		String(TranslationServer.translate(
			"A report went to us without your name or your files. Settings › Updates turns this off."))
			if sent else "")


static func _forget(entries: Array) -> void:
	for entry: Dictionary in entries:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(str(entry["path"])))
