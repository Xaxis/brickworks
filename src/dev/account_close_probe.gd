## Does the account menu go away whole, every way a person puts it away?
##
##   godot --headless --path . --script src/dev/account_close_probe.gd
##
## contrast2 (12-09): contrast_probe's walk saw the Account command leave a
## dark dim over the whole window and, later, an empty "Your account" sheet
## over every panel after it. The menu (AccountPanel) is moved into a
## BwPopover as it opens and home into its sheet's dialog (BwPanel) as it
## shuts. Hiding the popover told the panel inside it that it was hidden
## (the engine tells every child as an ancestor's visibility changes), and
## BwPanel, which opens its dialog whenever its panel says it changed while
## its own flag is on, opened the "Your account" sheet behind the menu as the
## menu went: its dim over the window and nothing in it, the panel still in
## the closing popover (whose column was busy telling its children, so the
## move home failed) and freed with it.
##
## Each way it is put away, from the menu open under the face:
##   - a press beside it, Escape, another popover, a dialog asked (all
##     BwPopover.close), and the face pressed again (AccountPanel.open);
##   - the popover's face hidden round it first (an ancestor hidden, as the
##     probe that found it did), then a press beside it;
## after each: no dialog up, no dim over the window, the panel home in its
## sheet's dialog and not freed, its rows there when opened again, and no
## script error. And where it opens with the assistant on and this tab
## listening (oauthfix): under the face, which stays clear to be pressed
## again, its foot under its last row, as it opens and as a line comes and goes.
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
		# The engine's errors from a script's call (remove_child on a busy
		# parent says so from node.cpp) and every script's own.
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
	_run()


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_start_decided", true)
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: Node = _main.get("_playback")
	if playback != null:
		playback.call("stop")
	var account: Account = _main.get("_account")
	account.state = Account.State.SIGNED_IN
	account.email = "builder@example.com"
	account.over_13 = true
	account.user_id = "00000000-0000-4000-8000-0000c0a5e002"
	account.set("_access", "probe")
	account.set("_expires_at", Time.get_unix_time_from_system() + 3600.0)
	account.changed.emit()
	await _frames(10)
	var panel: AccountPanel = _main.get("_account_panel")
	var held: BwPanel = BwPanel.of(panel)
	_check("the account's menu and its sheet are made", panel != null and held != null)
	if panel == null or held == null:
		_end()
		return

	var ways: Array = [
		["a press beside it (the popover's close)", func() -> void: BwPopover.current().close()],
		["another popover or a dialog (BwPopover.close_any)", func() -> void: BwPopover.close_any()],
		["the face pressed again", func() -> void: panel.open()],
		["its face hidden round it, then a press beside it", func() -> void:
			var popover: BwPopover = BwPopover.current()
			(popover.get_node(^"%Panel") as Control).hide()
			await _frames(5)
			popover.close()],
		["a dialog asked over it", func() -> void:
			var other: BwDialog = BwDialog.create(_main, "Probe", "A question.", "OK", "Cancel")
			other.ask()
			await _frames(20)
			other.close(BwDialog.Result.DISMISSED)],
	]
	for way: Array in ways:
		await _open_and_shut(panel, held, str(way[0]), way[1] as Callable)
	await _where_it_opens(panel)
	_end()


## oauthfix (12-22): with the assistant on, the menu opened in a 1280 x 860
## window had a face as tall as the window, pushed up over the face that
## opened it and blank down to the foot. Its wrapped lines were measured before
## they had the menu's width, a word a line, and the popover kept that first
## size: the face pressed again pressed the menu's head, and it stayed up over
## the assistant's panel (oauth_flow's never_opened_panel_connect.png). Each
## time, as it opens and as what it says changes while it is open (Connect
## Claude pressed, and that undone): under the face, the face left clear to be
## pressed again, and its foot under its last row.
func _where_it_opens(panel: AccountPanel) -> void:
	root.size = Vector2i(1280, 860)
	_main.call("set_assistant", true)
	await _frames(30)
	# This tab listening, as after Connect Claude: its lines about the tab and
	# the chats in it are made while the menu is shut, with no width yet.
	var connector: Node = _main.get("_connector_made")
	if connector != null:
		connector.call("start")
	await _frames(30)
	var said: Label = panel.get("_claude_state") as Label
	panel.open()
	await _frames(20)
	_check("with the assistant on and this tab listening, Your AI and this tab's lines are in it",
		(panel.get("_claude_box") as Control).is_visible_in_tree() and not panel.tab_words().is_empty())
	_check_place(panel, "as it opens")
	var opened: float = BwPopover.current().panel_rect().size.y if BwPopover.current() != null else 0.0
	# A line more while it is open (as Connect Claude's words come), made
	# with no width, and then gone again.
	var more := Label.new()
	more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	more.text = "Claude has opened with Brickworks filled in: press Add, then Connect, and Allow when asked."
	said.add_sibling(more)
	await _frames(20)
	_check_place(panel, "with a line more")
	var grown: float = BwPopover.current().panel_rect().size.y if BwPopover.current() != null else 0.0
	more.queue_free()
	await _frames(20)
	_check_place(panel, "with that line gone")
	var back: float = BwPopover.current().panel_rect().size.y if BwPopover.current() != null else 0.0
	_check("it grows with a line more and comes back without it (%.0f, %.0f, %.0f)" % [opened, grown, back],
		grown > opened and absf(back - opened) < 1.0)
	panel.visible = false
	await _frames(20)


func _check_place(panel: AccountPanel, when: String) -> void:
	var popover: BwPopover = BwPopover.current()
	if popover == null or not panel.is_visible_in_tree():
		_check("%s: the menu is open in a popover" % when, false)
		return
	var face: Rect2 = popover.panel_rect()
	var opener: Rect2 = panel.anchor.get_global_rect()
	var last: Rect2 = (panel.controls_by_name()["sign_out"] as Control).get_global_rect()
	var window: Vector2 = root.get_visible_rect().size
	_check("%s: under the face that opened it, which stays clear to be pressed again (menu %s, face %s)"
		% [when, face, opener], not face.intersects(opener) and face.position.y >= opener.end.y)
	_check("%s: its foot is under its last row, not lower (foot %.0f, Sign out's %.0f, window %.0f)"
		% [when, face.end.y, last.end.y, window.y], face.end.y - last.end.y <= 24.0)


func _open_and_shut(panel: AccountPanel, held: BwPanel, how: String, shut: Callable) -> void:
	var errors_before: int = _errors.count()
	panel.open()
	await _frames(20)
	var popover: BwPopover = BwPopover.current()
	_check("%s: the menu opens in a popover under the face" % how,
		popover != null and popover.is_ancestor_of(panel) and panel.is_visible_in_tree())
	if popover == null:
		return
	await shut.call()
	await _frames(40)
	var up: Array[String] = []
	for dialog: BwDialog in BwDialog.open_now():
		up.append(dialog.title)
	_check("%s: no dialog is left up (%s)" % [how, ", ".join(up)],
		up.is_empty() and not held.is_open())
	_check("%s: nothing dims the window" % how, _dims().is_empty())
	_check("%s: the menu is home in its sheet, hidden, not freed" % how,
		is_instance_valid(panel) and not panel.visible and held.dialog.is_ancestor_of(panel)
			and BwPopover.current() == null)
	if not is_instance_valid(panel):
		return
	var said: PackedStringArray = _errors.since(errors_before)
	_check("%s: no error%s" % [how, "" if said.is_empty() else ": " + " | ".join(said.slice(0, 3))],
		said.is_empty())
	# Opened again, it has its rows.
	panel.open()
	await _frames(20)
	var rows: Dictionary = panel.controls_by_name()
	var sign_out: Control = rows.get("sign_out") as Control
	_check("%s: opened again, its rows are there (Sign out shown)" % how,
		BwPopover.current() != null and sign_out != null and sign_out.is_visible_in_tree())
	panel.visible = false
	await _frames(20)


## Every scrim drawn over the window now, by its dialog's title.
func _dims() -> Array[String]:
	var out: Array[String] = []
	var walk: Array[Node] = [root]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		for n: int in node.get_child_count(true):
			walk.append(node.get_child(n, true))
		if node is Control and str(node.name) == "Scrim" and (node as Control).is_visible_in_tree():
			var layer: CanvasLayer = (node as Control).get_canvas_layer_node()
			if layer != null and layer.visible:
				out.append(str(layer.get("title")))
	return out


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _check(what: String, ok: bool) -> void:
	print("%s %s" % ["  ok  " if ok else "  FAIL", what])
	if not ok:
		_failures += 1


func _end() -> void:
	print("account_close probe: %s" % ("all ok" if _failures == 0 else "%d FAIL" % _failures))
	quit(1 if _failures > 0 else 0)
