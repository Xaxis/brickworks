## A desktop window's log: a file of its own, which no other start of the app
## opens.
##
## The engine's file log (debug/file_logging) is one file for every start,
## user://logs/godot.log, and each start copies it aside and then truncates it
## where it is, while a window already up goes on writing at its own offset.
## Since a second start hands its file to the window up (DeskHandoff), every
## double-click with Brickworks open did that: the window's log began with the
## second start's line, then a run of NUL bytes as long as everything the
## window had written, then the window's next lines; what it wrote before
## them, its crash mark among them, was in the copy (real systems 0.20.0, both
## Macs; deskreds, 12-15). A crash report then had the mark in one file and
## the last lines in another. A file browser's picture (--thumbnail) and every
## headless run did the same to the window's log.
##
## So the engine keeps no file (project.godot, debug/file_logging) and this
## does: what is printed from the main loop's start (BrickworksLoop) is held
## in memory, and written only once Main knows this start is a window that
## stays ([method keep], after DeskHandoff), into a file named by when it
## began and its process, one per window. A start that hands over, a headless
## run, a picture and a probe write no file at all. The newest [constant KEPT]
## are kept: older ones go as a window starts, unless written in the last
## [constant SPARE_S] (a window that is still up).
class_name WindowLog
extends Logger

const FOLDER := "user://logs/"
const PREFIX := "brickworks-"
## Logs kept, this window's among them.
const KEPT := 10
## An older log written to within this long may be a window still up: kept.
const SPARE_S := 86400
## Lines held before the file is opened; a start never prints near this many.
const HELD_MOST := 4000
## As the engine's own log said them.
const KINDS: Array[String] = ["ERROR", "WARNING", "SCRIPT ERROR", "SHADER ERROR"]
## What begins a start's step line ([method step]).
const STEP := "start: "
## Steps said at most in one start: a loop that marks cannot fill the file.
const STEPS_MOST := 120

static var _one: WindowLog = null

var _lock := Mutex.new()
var _held: PackedStringArray = []
var _file: FileAccess = null
## Set while a line is written: a line the write itself prints is let go,
## never written into itself.
var _writing: bool = false
## Steps said so far; [constant STEPS_MOST] once the start is done.
var _steps: int = 0


## A step of the start, said in this window's log as it begins and written
## at once (after [method keep]): a start that dies says how far it got.
## 0.20.x on Windows died on its first double-click with heap corruption
## (0xc0000374, ntdll), its log ending at its graphics line: nothing said
## where (winstart, 12-16). So each step that reaches the engine or the
## system early (the theme's fonts, the catalogue's files, the studio, the
## first frames drawn, the given file read, a compile or index begun on a
## worker) is named before it runs, from any thread, until
## [method steps_end]. Nothing for the web, a headless run or a probe, which
## hold no WindowLog.
static func step(what: String) -> void:
	if _one != null:
		_one._step(what)


## The start is done: no more steps.
static func steps_end() -> void:
	if _one != null:
		_one._lock.lock()
		_one._steps = STEPS_MOST
		_one._lock.unlock()


## Whether steps are still said (the start goes on, in a window that logs).
static func stepping() -> bool:
	return _one != null and _one._steps < STEPS_MOST


## [param what]'s line, begun [param ms] after the engine started. Pure,
## for the suite.
static func step_line(what: String, ms: int) -> String:
	return "%s%s, %d ms\n" % [STEP, what, ms]


func _step(what: String) -> void:
	_lock.lock()
	var said: bool = _steps < STEPS_MOST
	_steps += 1
	_lock.unlock()
	if said:
		_put(step_line(what, Time.get_ticks_msec()))


## From the main loop's start on, a desktop window's lines are held for its
## file (BrickworksLoop._init). Nothing for the web, a headless run, or one
## already holding.
static func start() -> void:
	if _one != null or OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	_one = WindowLog.new()
	OS.add_logger(_one)


## This start is a window that stays (Main, once DeskHandoff did not take
## what it was given): its file opened, the lines held so far written to it,
## and every line after as it is printed.
static func keep() -> void:
	if _one != null:
		_one._open()


## This start ends without a window (it handed over): nothing is written.
static func drop() -> void:
	if _one == null:
		return
	OS.remove_logger(_one)
	_one = null


## This window's file, as an absolute path; "" before [method keep] or with none.
static func path() -> String:
	if _one == null or _one._file == null:
		return ""
	return _one._file.get_path_absolute()


## The file for a window begun at [param at] (Time's datetime string) by
## process [param pid]: by name, oldest first.
static func name_for(at: String, pid: int) -> String:
	return "%s%s-%d.log" % [PREFIX, at.replace(":", ".").replace(" ", "T"), pid]


## The logs in [param folder] to take away as a window starts there with
## [param mine]: beyond the newest [constant KEPT], those not written in
## [constant SPARE_S] before [param now]. [param written] is each file's
## modified time, by name. Pure, for the suite.
static func to_remove(names: PackedStringArray, written: Dictionary, mine: String, now: int) -> PackedStringArray:
	var by_age: Array = []
	for name: String in names:
		if name != mine and name.get_extension() == "log":
			by_age.append([int(written.get(name, 0)), name])
	by_age.sort()
	by_age.reverse()
	var out := PackedStringArray()
	for at: int in range(by_age.size()):
		var pair: Array = by_age[at]
		if at >= KEPT - 1 and now - int(pair[0]) > SPARE_S:
			out.append(str(pair[1]))
	return out


func _open() -> void:
	_lock.lock()
	if _file == null:
		DirAccess.make_dir_recursive_absolute(FOLDER)
		var mine: String = name_for(Time.get_datetime_string_from_system(), OS.get_process_id())
		_file = FileAccess.open(FOLDER + mine, FileAccess.WRITE)
		if _file != null:
			_writing = true
			_file.store_string("Godot Engine v%s\n" % str(Engine.get_version_info().get("string", "")))
			for line: String in _held:
				_file.store_string(line)
			_file.flush()
			_writing = false
		_held = PackedStringArray()
		var written: Dictionary = {}
		var names: PackedStringArray = DirAccess.get_files_at(FOLDER)
		for name: String in names:
			written[name] = FileAccess.get_modified_time(FOLDER + name)
		for name: String in to_remove(names, written, mine, int(Time.get_unix_time_from_system())):
			DirAccess.remove_absolute(FOLDER + name)
	_lock.unlock()


func _log_message(message: String, _error: bool) -> void:
	_put(message)


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	var said: String = "%s: %s\n   at: %s (%s:%d)\n" % [KINDS[clampi(error_type, 0, KINDS.size() - 1)],
		rationale if not rationale.is_empty() else code, function, file, line]
	for backtrace: ScriptBacktrace in script_backtraces:
		if backtrace != null and not backtrace.is_empty():
			said += backtrace.format(3) + "\n"
	_put(said)


func _put(said: String) -> void:
	_lock.lock()
	if not _writing:
		if _file != null:
			_writing = true
			_file.store_string(said)
			# At once, as the engine's own did (run/flush_stdout_on_print): a
			# run that stops leaves its last lines.
			_file.flush()
			_writing = false
		elif _held.size() < HELD_MOST:
			_held.append(said)
	_lock.unlock()
