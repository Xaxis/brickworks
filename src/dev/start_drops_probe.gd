## Does the app's start keep everything it adds, started as the app starts?
##
##   godot --headless --path . --script src/dev/start_drops_probe.gd
##
## startdrops (12-12): the real app's Main is readied inside the window's own
## ready pass (SceneTree.initialize readies root, and root its children), and
## through that pass the window refuses a child: "Parent node is busy setting
## up children, `add_child()` failed". Every start that made the studio
## before its first await (every desktop start; on the web, a person's
## return, with the data pack cached and no wait for the late code) dropped
## the window's smoother (BwTheme.follow: every rounded box smooth at the
## window's density) and Account's sheet (BwPanel.hold in _build_ui). The
## dropped sheet held the account's menu out of the tree: pressed, its face
## read get_viewport() as null (AccountPanel._on_face), a script error here
## and a call on a null object in a release web build. Every other probe adds
## Main to a window already readied, so none saw it.
##
## Here Main is added in _initialize, before the window enters the tree, as
## the app's own main scene is. Then:
##   - no "add_child() failed" (nor any other engine or script error) at start;
##   - the smoother is in the window, and Account's sheet in the tree;
##   - signed in, the face opens the account's menu under it, with no error;
##   - and the browser's copy of the files failing to save after the engine
##     saved it again (StorageKeep.save_failing, the page's answer played) is
##     said in the bell with the download, and taken away once a save goes
##     through (Main._say_save_failing).
##
## One "ok" or "FAIL" line per check; exits 1 on any FAIL.
extends SceneTree

var _failures: int = 0
var _main: Node
var _errors := _Errors.new()


class _Errors extends Logger:
	var lines: PackedStringArray = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String,
			rationale: String, _editor_notify: bool, _error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		var said: String = rationale if not rationale.is_empty() else code
		if said.contains("RID allocations") or said.contains("leaked"):
			return
		_lock.lock()
		if lines.size() < 200:
			lines.append("%s (%s:%d, %s)" % [said.left(160), file, line, function])
		_lock.unlock()

	func count() -> int:
		_lock.lock()
		var n: int = lines.size()
		_lock.unlock()
		return n

	func since(from: int) -> PackedStringArray:
		_lock.lock()
		var said: PackedStringArray = lines.slice(from)
		_lock.unlock()
		return said


func _initialize() -> void:
	OS.add_logger(_errors)
	# The window is not in the tree yet: Main is readied inside its ready
	# pass, as the app's main scene is (Main's own start, not a probe's).
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_start_decided", true)
	root.add_child(_main)
	_run()


func _run() -> void:
	for _n: int in 120:
		await process_frame
	var said: PackedStringArray = _errors.since(0)
	var dropped: PackedStringArray = []
	for line: String in said:
		if line.contains("add_child()") or line.contains("busy setting up children"):
			dropped.append(line)
	_check("the start adds nothing the window refuses (%s)" % " | ".join(dropped.slice(0, 2)), dropped.is_empty())
	_check("the start says no error%s" % ("" if said.is_empty() else ": " + " | ".join(said.slice(0, 3))),
		said.is_empty())
	var smoother: Node = root.get_node_or_null(^"BwSmoother")
	_check("the window's smoother is in the window (BwTheme.follow)", smoother != null and smoother.is_inside_tree())
	var playback: Node = _main.get("_playback")
	if playback != null:
		playback.call("stop")
	var panel: AccountPanel = _main.get("_account_panel")
	var held: BwPanel = BwPanel.of(panel) if panel != null else null
	_check("Account's sheet is in the tree (BwPanel.hold in _build_ui)",
		held != null and held.dialog != null and held.dialog.is_inside_tree())
	if panel == null or held == null:
		_end()
		return
	var account: Account = _main.get("_account")
	account.state = Account.State.SIGNED_IN
	account.email = "builder@example.com"
	account.over_13 = true
	account.user_id = "00000000-0000-4000-8000-0000c0a5e012"
	account.set("_access", "probe")
	account.set("_expires_at", Time.get_unix_time_from_system() + 3600.0)
	account.changed.emit()
	await _frames(10)
	var before: int = _errors.count()
	panel.open()
	await _frames(20)
	var popover: BwPopover = BwPopover.current()
	var now: PackedStringArray = _errors.since(before)
	_check("signed in, the face opens the account's menu under it",
		popover != null and popover.is_ancestor_of(panel) and panel.is_visible_in_tree())
	_check("opening it says no error%s" % ("" if now.is_empty() else ": " + " | ".join(now.slice(0, 3))),
		now.is_empty())
	panel.visible = false
	await _frames(10)
	# The browser's copy of the files failing to save after the engine saved
	# it again (the page's answer, played): said in the bell, gone once a
	# save goes through.
	StorageKeep.pretend({"kept": true, "answered": true, "failing": "QuotaExceededError: the quota was exceeded"})
	_look_at_other_tabs()
	_check("a save that keeps failing is said in the bell, with the download",
		Notices.items().any(func(item: Dictionary) -> bool:
			return str(item["id"]) == "save_failing" and str(item["act_words"]) == "Download my models"))
	StorageKeep.pretend({"kept": true, "answered": true, "failing": ""})
	_look_at_other_tabs()
	_check("once a save goes through, the bell's line is taken away",
		not Notices.items().any(func(item: Dictionary) -> bool: return str(item["id"]) == "save_failing"))
	StorageKeep.pretend({})
	_end()


## Main's once-a-second look (_watch_other_tabs), now: its last look put back.
func _look_at_other_tabs() -> void:
	_main.set("_tabs_looked", -1000000)
	_main.call("_watch_other_tabs")


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _check(what: String, ok: bool) -> void:
	print("%s %s" % ["  ok  " if ok else "  FAIL", what])
	if not ok:
		_failures += 1


func _end() -> void:
	print("start_drops probe: %s" % ("all ok" if _failures == 0 else "%d FAIL" % _failures))
	quit(1 if _failures > 0 else 0)
