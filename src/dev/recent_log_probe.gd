## RecentLog writes a stack overflow down once, and raises no error of its
## own while it writes (guards, 12-07).
##
## A logger is called for "Stack overflow" at the bottom of the stack that
## overflowed. RecentLog._log_error called a function of its own there, which
## overflowed again: lookrules2's probes printed "While attempting to print an
## error, another error was printed: Stack overflow ... at:
## RecentLog._log_error (recent_log.gd:39)" with each of 44,020 overflows,
## and the log that filled the disk was twice the size for it.
##
## A run of its own (this script with --child) installs a RecentLog as the app
## does (Main), recurses until GDScript says "Stack overflow", and says what
## the log kept; this run reads that run's whole output, the engine's own
## lines with it, for an error raised inside RecentLog.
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
	var text: String = "\n".join(output)
	var lines: PackedStringArray = text.split("\n")
	var overflows: int = 0
	var inside: int = 0
	var again: int = 0
	var said: String = ""
	for one: String in lines:
		if one.contains("Stack overflow"):
			overflows += 1
		if one.contains("RecentLog.") or one.contains("recent_log.gd"):
			inside += 1
		if one.contains("While attempting to print an error, another error was printed"):
			again += 1
		if one.begins_with("recent_log child:"):
			said = one
	_check(code == 0 and not said.is_empty(), "the run with a RecentLog that overflowed its stack ran to its end (exit %d): %s"
		% [code, said if not said.is_empty() else "it said nothing of what was kept"])
	_check(overflows >= 1, "GDScript said Stack overflow in it (%d lines say so)" % overflows)
	_check(inside == 0 and again == 0,
		"RecentLog raised no error of its own while it wrote the overflow down: %d lines name RecentLog, %d say another error was printed while one was"
		% [inside, again])
	if inside > 0 or again > 0:
		for one: String in lines:
			if one.contains("RecentLog.") or one.contains("another error was printed"):
				print("    " + one.strip_edges().left(200))
	_check(said.contains("the overflow kept once") and said.contains("handed on 1"),
		"the overflow kept in its lines once and handed on once (an error notice offers it): %s" % said)
	print("")
	print("%d FAILED" % _failures if _failures else "recent_log: every check passed")
	quit(1 if _failures else 0)


## The overflow, in a run whose every line the parent reads.
func _child() -> void:
	var log := RecentLog.new()
	var handed: Array[int] = [0]
	log.on_error = func(_said: String, _lines: PackedStringArray) -> void: handed[0] += 1
	OS.add_logger(log)
	_deeper(0)
	await process_frame
	await process_frame
	var kept: int = 0
	for one: String in log.last():
		if one.contains("Stack overflow"):
			kept += 1
	print("recent_log child: kept %d lines, the overflow kept %s, handed on %d" % [log.last().size(),
		"once" if kept == 1 else "%d times" % kept, handed[0]])
	OS.remove_logger(log)
	log.on_error = Callable()
	quit(0)


func _deeper(depth: int) -> void:
	_deeper(depth + 1)


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
