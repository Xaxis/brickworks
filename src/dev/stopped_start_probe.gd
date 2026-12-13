## Does a desktop window that stopped while opening its model keep the next
## window from opening it again?
##
##   godot --headless --path . --script src/dev/stopped_start_probe.gd
##
## A window takes the newest session nobody holds (TabSession._claim_here) and
## reopens its model. When that model crashes the app as it opens, every start
## crashed again: the desktop had no word for it and no way out, where the
## web's stop screen offers Start without reopening your last model
## (desktopback, 12-13). Now a window marks its session as starting
## (TabSession.STARTING) until its start is on the screen
## (TabSession.started, Main._mark_shown), a clean close takes its hold away
## (TabSession.release), and a hold left by a window that has gone with that
## mark beside it is passed over: a new session instead, the old one kept and
## named (TabSession.passed_over), said in the bell with Try again
## (Main._say_passed_over). Sessions are made by hand in the probe's own data
## folder: one that stopped while starting, one that stopped once it was up,
## one closed cleanly, and their holds are a process that has gone.
extends SceneTree

var _failures: int = 0


func _initialize() -> void:
	var gone: int = _gone_pid()
	print("  a process that has gone: %d" % gone)

	# Stopped while starting, the newest: passed over, a new session made.
	_session("olderaa", false, false, gone)
	_session("crashbb", true, true, gone, "0 Wizard's Tower\n0 Name: tower.ldr\n")
	var took: String = TabSession._claim_here()
	_check("a window that stopped while starting is not taken back: %s, passed over %s"
		% [took, TabSession.passed_over],
		TabSession.passed_over == "crashbb" and took != "crashbb" and took != "olderaa"
			and TabSession.shaped(took))
	_check("...and the new one holds its session, marked as starting",
		DirAccess.dir_exists_absolute(TabSession.ROOT + took + "/held")
			and FileAccess.file_exists(TabSession.ROOT + took + "/" + TabSession.STARTING))
	_check("...the one passed over is left as it was, its model there",
		FileAccess.file_exists(TabSession.ROOT + "crashbb/autosave.ldr")
			and TabSession.stopped_starting("crashbb"))
	var said: String = TabSession.passed_over_words(TabSession.tabs_left("crashbb"))
	print("    the bell: %s" % said)
	_check("...and the bell names it: %s" % said, said.begins_with("Brickworks closed while opening")
		and (said.contains("your last model") or said.contains("Wizard's Tower")))
	var named: String = TabSession.passed_over_words(PackedStringArray(["Wizard's Tower"]))
	_check("...by its name when its tabs name it: %s" % named, named.contains("“Wizard's Tower”"))
	TabSession.started()
	_check("its start on the screen takes the mark away",
		not FileAccess.file_exists(TabSession.ROOT + took + "/" + TabSession.STARTING))
	TabSession.release()
	_check("a clean close takes the hold away", not DirAccess.dir_exists_absolute(TabSession.ROOT + took + "/held"))

	# Stopped once it was up: taken back as before, nothing passed over.
	TabSession.passed_over = ""
	_session("runcc", true, false, gone)
	var again: String = TabSession._claim_here()
	_check("a window that stopped once it was up is taken back as before: %s" % again,
		again == "runcc" and TabSession.passed_over.is_empty())
	TabSession.release()

	# Closed cleanly: taken back, nothing passed over.
	_session("cleandd", false, true, gone)
	var clean: String = TabSession._claim_here()
	_check("a window closed cleanly is taken back: %s" % clean,
		clean == "cleandd" and TabSession.passed_over.is_empty())
	TabSession.release()

	print("stopped_start: %s" % ("a start that stopped is passed over once, and said"
		if _failures == 0 else "%d failures" % _failures))
	quit(1 if _failures > 0 else 0)


## A session [param name], the newest yet, its hold left by process [param pid]
## when [param held], its start mark there when [param starting].
func _session(name: String, held: bool, starting: bool, pid: int, model: String = "0 Model\n") -> void:
	var folder: String = TabSession.ROOT + name
	DirAccess.make_dir_recursive_absolute(folder)
	var file: FileAccess = FileAccess.open(folder + "/autosave.ldr", FileAccess.WRITE)
	file.store_string(model)
	file.close()
	if held:
		DirAccess.make_dir_recursive_absolute(folder + "/held")
		file = FileAccess.open(folder + "/held/pid", FileAccess.WRITE)
		file.store_string(str(pid))
		file.close()
	if starting:
		file = FileAccess.open(folder + "/" + TabSession.STARTING, FileAccess.WRITE)
		file.store_string(str(pid))
		file.close()
	# Newer than every session made before it, by the second the folder's
	# times are kept to.
	OS.delay_msec(1100)
	file = FileAccess.open(folder + "/touched", FileAccess.WRITE)
	file.store_string(name)
	file.close()


## A process id nobody has now.
func _gone_pid() -> int:
	for pid: int in range(4000000, 4100000, 997):
		if not DirAccess.dir_exists_absolute("/proc/%d" % pid):
			return pid
	return 4194301


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
