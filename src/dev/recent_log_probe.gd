## RecentLog raises no error of its own while it writes one down, and still
## keeps and hands on an ordinary script error (guards, 12-07).
##
## A logger is called for "Stack overflow" at the bottom of the stack that
## overflowed. lookrules2's probes printed "While attempting to print an
## error, another error was printed: Stack overflow ... at:
## RecentLog._log_error (recent_log.gd:39)" with each of 44,020 overflows,
## read as RecentLog recursing. Line 39 is its func line: the engine refuses
## entry to any script logger there (an empty _log_error is refused the same,
## guards' experiment, 12-07), Godot ends that at one level, and the stack
## then unwinds with "Stack underflow! (Engine Bug)" a frame. RecentLog adds
## nothing of its own, and nothing recurses; the cure for that log was the
## follower's re-entry (BwTheme.Smoother) and probe.sh's watchdog (REPEATS,
## CAP). This holds RecentLog to that: no error in its body, the engine's
## one level, and an ordinary error still kept and handed on.
##
## A run of its own (this script with --child) installs a RecentLog as the app
## does (Main), recurses until GDScript says "Stack overflow", then raises an
## ordinary script error, and says what the log kept; this run reads that
## run's whole output, the engine's own lines with it.
##
##   godot --headless --path . --script src/dev/recent_log_probe.gd
extends SceneTree

var _failures: int = 0


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("--child"):
		_child()
	else:
		_parent()


func _parent() -> void:
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "--script", "res://src/dev/recent_log_probe.gd", "--", "--child"],
		output, true)
	var lines: PackedStringArray = "\n".join(output).split("\n")
	# The line RecentLog._log_error is declared on: an error there is the
	# engine refusing to enter it, one in its body is RecentLog's own.
	var entry: int = 0
	var source: PackedStringArray = FileAccess.get_file_as_string("res://src/ui/recent_log.gd").split("\n")
	for n: int in source.size():
		if source[n].begins_with("func _log_error("):
			entry = n + 1
	var overflows: int = 0
	var again: int = 0
	var own: PackedStringArray = []
	var said: String = ""
	var located := RegEx.create_from_string("at: RecentLog\\.(\\w+) \\(res://src/ui/recent_log\\.gd:(\\d+)\\)")
	for one: String in lines:
		if one.begins_with("SCRIPT ERROR: Stack overflow"):
			overflows += 1
		if one.contains("While attempting to print an error, another error was printed"):
			again += 1
		var m: RegExMatch = located.search(one)
		if m != null and not (m.get_string(1) == "_log_error" and m.get_string(2).to_int() == entry):
			own.append(one.strip_edges())
		if one.begins_with("recent_log child:"):
			said = one
	_check(code == 0 and not said.is_empty(), "the run with a RecentLog that overflowed its stack ran to its end (exit %d): %s"
		% [code, said if not said.is_empty() else "it said nothing of what was kept"])
	_check(overflows >= 1, "GDScript said Stack overflow in it (%d times)" % overflows)
	_check(entry > 0 and own.is_empty(),
		"RecentLog raised no error of its own while it wrote one down: %d errors in its body (its entry is line %d, which the engine refuses any script logger at an overflowed stack)"
		% [own.size(), entry])
	for one: String in own.slice(0, 4):
		print("    " + one.left(200))
	_check(again <= overflows,
		"no recursion: another error said while one was printed %d times for %d overflows (the engine ends it at one level)"
		% [again, overflows])
	_check(said.contains("the error kept once") and said.contains("handed on 1"),
		"an ordinary script error after it kept once and handed on once (an error notice offers it): %s" % said)
	print("")
	print("%d FAILED" % _failures if _failures else "recent_log: every check passed")
	quit(1 if _failures else 0)


## The overflow and then an ordinary error, in a run whose every line the
## parent reads.
func _child() -> void:
	var log := RecentLog.new()
	var handed: Array[int] = [0]
	OS.add_logger(log)
	_deeper(0)
	await process_frame
	log.on_error = func(said: String, _lines: PackedStringArray) -> void:
		if said.contains("guards_probe_nil"):
			handed[0] += 1
	_raise()
	await process_frame
	await process_frame
	var kept: int = 0
	for one: String in log.last():
		if one.contains("guards_probe_nil"):
			kept += 1
	print("recent_log child: kept %d lines, the error kept %s, handed on %d" % [log.last().size(),
		"once" if kept == 1 else "%d times" % kept, handed[0]])
	OS.remove_logger(log)
	log.on_error = Callable()
	quit(0)


func _deeper(depth: int) -> void:
	_deeper(depth + 1)


## "Invalid access to property or key 'guards_probe_nil'": a script error,
## which ends this function alone.
func _raise() -> void:
	var none: Dictionary = {}
	print("recent_log child: read %s" % str(none["guards_probe_nil"]))


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
