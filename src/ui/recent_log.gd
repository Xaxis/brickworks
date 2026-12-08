## The app's last log lines, kept so Help, Send feedback… can offer them
## with a report ([FeedbackDialog]): what the app was doing when something
## went wrong, which nobody can be asked to dig out of a file (and on the
## web there is no file). Kept in memory only, the last [constant KEPT]
## lines, and sent only when the person ticks it, having been able to read
## every one.
##
## A script's own error (a call on nothing, a wrong type: the app's bug,
## never the person's) is also handed to [member on_error], on the main
## thread, with the lines as they were up to it: an error notice offers
## Report this with them (ErrorNotice, bugreport 2026-11-09).
##
## The engine calls a logger from whichever thread printed, so every write
## and every read holds the lock.
class_name RecentLog
extends Logger

const KEPT := 200
## Characters of one line kept: a stack of numbers printed in one line is
## not worth the rest.
const WIDEST := 400
const KINDS: Array[String] = ["ERROR", "WARNING", "SCRIPT ERROR", "SHADER ERROR"]
## Logger.ERROR_TYPE_SCRIPT: an error in the app's own scripts.
const SCRIPT := 2

## (said: String, lines: PackedStringArray) -> void, called on the main
## thread for each script error: its line, and the last lines up to and with
## it. Unset: nothing is handed on.
var on_error: Callable = Callable()

var _lines: PackedStringArray = []
var _lock := Mutex.new()


## The threads writing a line now, by id: an error raised while one is
## written is not written again.
var _writing: Dictionary = {}


# Each of these calls no function of this script, only the engine's own. A
# logger is called for "Stack overflow" at the bottom of the stack that
# overflowed, and one more script call there overflowed again: lookrules2's
# runs printed "While attempting to print an error, another error was
# printed: Stack overflow ... at: RecentLog._log_error" with each of 44,020
# overflows, doubling a log that filled the disk (startfix, 12-07). And an
# error raised while a line is written (on the same thread) returns at once
# rather than being written in turn.
func _log_message(message: String, error: bool) -> void:
	var thread: int = OS.get_thread_caller_id()
	_lock.lock()
	if not _writing.has(thread):
		_writing[thread] = true
		for one: String in (("ERROR: " if error else "") + message).strip_edges(false, true).split("\n", false):
			_lines.append(one.left(WIDEST))
		if _lines.size() > KEPT:
			_lines = _lines.slice(_lines.size() - KEPT)
		_writing.erase(thread)
	_lock.unlock()


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	var thread: int = OS.get_thread_caller_id()
	_lock.lock()
	if _writing.has(thread):
		_lock.unlock()
		return
	_writing[thread] = true
	var said: String = "%s: %s (%s:%d, %s)" % [KINDS[clampi(error_type, 0, KINDS.size() - 1)],
		rationale if not rationale.is_empty() else code, file.get_file(), line, function]
	for one: String in said.strip_edges(false, true).split("\n", false):
		_lines.append(one.left(WIDEST))
	if _lines.size() > KEPT:
		_lines = _lines.slice(_lines.size() - KEPT)
	var upto: PackedStringArray = _lines.duplicate()
	_writing.erase(thread)
	_lock.unlock()
	if error_type == SCRIPT and on_error.is_valid():
		# Deferred: from whichever thread printed, to the main one, where a
		# notice can be shown.
		on_error.call_deferred(said.left(WIDEST), upto)


## The last [param most] lines, oldest first.
func last(most: int = KEPT) -> PackedStringArray:
	_lock.lock()
	var out: PackedStringArray = _lines.slice(maxi(0, _lines.size() - most))
	_lock.unlock()
	return out
