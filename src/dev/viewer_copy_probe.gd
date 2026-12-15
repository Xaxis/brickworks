## The desktop viewer's Open in Brickworks (--view=ID) opens the model in the
## full app, not the web app in the browser (Main._open_copy).
##
##   godot --headless --path . --script src/dev/viewer_copy_probe.gd
##
## On the web the viewer's page goes to /app?copy=ID, the studio in its
## place. On the desktop it opened https://brickworks.diy/app?copy=ID in the
## browser (desktopparity, 12-14). Here the viewer of a link's id, at its
## newest version and at an older one; Open in Brickworks pressed. Then:
##
##   1. Nothing opens in the browser.
##   2. The app is started again (a real process, headless as this run is,
##      stopped at the end), with --copy=ID and a session of its own
##      (--new-session), and an older version's number with it (--v=N).
##   3. The viewer goes once the app is on its way (kept here to be read).
extends SceneTree

const ID := "AbCdEfGhIj"

var _failures: int = 0
var _main: Node


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_viewing", ID)
	_main.set("viewer_leaves_on_copy", false)
	root.add_child(_main)
	for _n: int in 30:
		await process_frame
	for older: bool in [false, true]:
		print("\nOpen in Brickworks, %s" % ("an older version (2 of 3)" if older else "the newest version"))
		_main.set("_view_version", 2 if older else 1)
		_main.set("_view_newest", 3 if older else 1)
		Outside.opened.clear()
		TabSession.started = 0
		_main.call("_open_copy")
		var pid: int = TabSession.started
		_check("nothing opened in the browser: %s" % str(Outside.opened), Outside.opened.is_empty())
		_check("the app started again (process %d)" % pid, pid > 0)
		var line: PackedStringArray = _command_line(pid)
		print("     its command line: %s" % " ".join(line))
		_check("...with the copy asked for (--copy=%s)" % ID, line.has("--copy=" + ID))
		_check("...in a session of its own (--new-session)", line.has(TabSession.NEW_WINDOW))
		var versions: int = 0
		for one: String in line:
			if one.begins_with("--v="):
				versions += 1
		_check("...and the version looked at (--v=2)" if older else "...and no version: the newest",
			line.has("--v=2") if older else versions == 0)
		if pid > 0:
			OS.kill(pid)
	print("\n%s" % ("ALL OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(0 if _failures == 0 else 1)


## The arguments process [param pid] was started with, as /proc says: one a
## line through xargs, since the engine reads a command's output as C
## strings and /proc's are parted by NULs.
static func _command_line(pid: int) -> PackedStringArray:
	if pid <= 0:
		return PackedStringArray()
	var output: Array = []
	OS.execute("xargs", ["-0", "-a", "/proc/%d/cmdline" % pid, "printf", "%s\\n"], output)
	return str(output[0] if not output.is_empty() else "").split("\n", false)
