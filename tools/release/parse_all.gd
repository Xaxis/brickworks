## The parse gate's reader: every script named in LIST loaded by one Godot,
## each line of LIST a path from the project's root.
##
##   godot --headless --path . --script tools/release/parse_all.gd -- LIST
##
## The gate ran `godot --check-only --script F` once a file, a whole Godot
## start each, and every start compiled most of the project again through
## the classes F names: 7 s a file at a load of 50, so rel-m410's 506 files
## took 60 minutes of the train (2026-12-09). Here the project's scripts
## compile once and each named file is read again by itself (CACHE_MODE_IGNORE),
## so its own errors are said under its own load even when an earlier file
## had already loaded it.
##
## Says, on stdout, for each file:
##   parsed FILE                        loaded, valid, no error said while it loaded
##   FILE:LINE: Parse Error: ...        an error Godot said while one loaded, at the
##   FILE:LINE: Compile Error: ...      file and line it names, which may be another
##                                      file than the one read (a script it uses)
##   not parsed FILE: WHY               no error said, but Godot holds it not valid
## and last `parse_all: N of M scripts parse in T s`, which the gate needs to
## see before it believes any of it. Exit 0 when every file parsed, 1 when
## one did not, 2 when LIST cannot be read.
extends SceneTree


## Every error Godot says while a script loads, kept in order. A parse error
## reaches a Logger as it reaches stderr: the file and line it names, and
## "Parse Error: ..." as its code (Godot 4.7).
class Heard extends Logger:
	var said: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var words: String = rationale if not rationale.is_empty() else code
		if not (words.begins_with("Parse Error") or words.begins_with("Compile Error")):
			return
		_lock.lock()
		said.append("%s:%d: %s" % [file.trim_prefix("res://"), line, words])
		_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func taken() -> Array[String]:
		_lock.lock()
		var out: Array[String] = said.duplicate()
		said.clear()
		_lock.unlock()
		return out


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var list: FileAccess = FileAccess.open(args[0], FileAccess.READ) if args.size() == 1 else null
	if list == null:
		printerr("parse_all: give one LIST of scripts, a path a line (%s)" % " ".join(args))
		quit(2)
		return
	var files: PackedStringArray = []
	for line: String in list.get_as_text().split("\n", false):
		if not line.strip_edges().is_empty():
			files.append(line.strip_edges())
	var heard := Heard.new()
	OS.add_logger(heard)
	var start: int = Time.get_ticks_msec()
	var parsed: int = 0
	var own: String = (get_script() as Script).resource_path
	for file: String in files:
		var path: String = file if file.begins_with("res://") else "res://" + file
		# Itself it has read, or it would not be running: loaded again apart
		# from the cache while its _init runs, Godot 4.7 crashes (SIGSEGV).
		if path == own:
			print("parsed %s" % file)
			parsed += 1
			continue
		var script: Script = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Script
		var errors: Array[String] = heard.taken()
		for error: String in errors:
			print(error if error.begins_with(file + ":") else "%s (said loading %s)" % [error, file])
		if not errors.is_empty():
			continue
		if script == null:
			print("not parsed %s: Godot loaded no script from it" % file)
		elif not (script.can_instantiate() or script.is_abstract()):
			print("not parsed %s: Godot holds it not valid, and said no error" % file)
		else:
			print("parsed %s" % file)
			parsed += 1
	OS.remove_logger(heard)
	print("parse_all: %d of %d scripts parse in %.1f s" % [parsed, files.size(),
		(Time.get_ticks_msec() - start) / 1000.0])
	quit(0 if parsed == files.size() else 1)
