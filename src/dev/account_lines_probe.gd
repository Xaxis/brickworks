## Does Account › Your AI say each app connected once, never a line repeated?
##
##   godot --path . --resolution 1280x720 --script src/dev/account_lines_probe.gd -- --pictures=DIR
##   tools/probe.sh account_lines_probe --pictures=DIR
##
## reds6 (12-22): three grants from one person read as three identical lines,
## "Claude, connected today at 00:01, last used today at 00:01" (oauthfix's
## oauth_r1/9_account_connected.png). A grant keeps the app's name, its
## address and what it called itself, the same for each of one person's
## Claude connections, and no device: so an app's several are one line, how
## many and when one was last used. The account signed in as a probe's, the
## menu opened under its face with the assistant on, and its lines read as
## the label draws them:
##   - three Claude grants (two used, one not) and Claude Code's: one line
##     each, "Claude, 3 connections, last used <the latest>", Claude Code's
##     as one connection's ever was;
##   - three never used: "Claude, 3 connections, none used yet";
##   - one: "Claude, connected <when>, last used <when>", as before;
##   - in German, the folded line said whole in German.
## Pictures (--pictures=DIR): the menu with the four, in English and German.
## One "ok" or "FAIL" line per check; exits 1 on any FAIL.
extends SceneTree

var _failures: int = 0
var _main: Node
var _pictures: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_start_decided", true)
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Node = _main.get("_playback")
	if playback != null:
		playback.call("stop")
	var account: Account = _main.get("_account")
	account.state = Account.State.SIGNED_IN
	account.email = "builder@example.com"
	account.over_13 = true
	account.user_id = "00000000-0000-4000-8000-0000c0a5e006"
	account.set("_access", "probe")
	account.set("_expires_at", Time.get_unix_time_from_system() + 3600.0)
	account.changed.emit()
	_main.call("set_assistant", true)
	await _frames(30)
	var panel: AccountPanel = _main.get("_account_panel")
	var connector: Node = _main.get("_connector")
	if not _check("the account's menu and Claude's connector are made", panel != null and connector != null):
		_end()
		return
	var now: int = int(Time.get_unix_time_from_system())
	var used: String = _iso(now - 600)

	print("\nthree Claude connections, two used, and Claude Code's")
	connector.call("_take_connections", {"connections": [
		{"id": "a", "client": "Claude", "since": _iso(now - 1800), "last_used": _iso(now - 1200)},
		{"id": "b", "client": "Claude Code", "since": _iso(now - 7200), "last_used": _iso(now - 3600)},
		{"id": "c", "client": "Claude", "since": _iso(now - 10800), "last_used": null},
		{"id": "d", "client": "Claude", "since": _iso(now - 18000), "last_used": used},
	], "before": true})
	await _open(panel)
	var lines: PackedStringArray = _lines(panel)
	print("    " + "\n    ".join(lines))
	var folded: String = "Claude, 3 connections, last used %s" % AccountPanel.when(used)
	_check("no line said twice (%d lines)" % lines.size(), _repeated(lines).is_empty())
	_check("Claude's three are one line: \"%s\"" % folded, lines.count(folded) == 1
		and _starting(lines, "Claude,").size() == 1)
	var code: String = "Claude Code, connected %s, last used %s" % [AccountPanel.when(_iso(now - 7200)),
		AccountPanel.when(_iso(now - 3600))]
	_check("...and Claude Code's its own, as one connection's was: \"%s\"" % code, lines.count(code) == 1)
	await _shot("four_connections")

	Language.apply("de")
	await _frames(20)
	var german: String = Language.says(folded)
	var english: Array = Language.left_in_english(folded)
	_check("in German: \"%s\" (kept in English: %s)" % [german, english],
		german.begins_with("Claude, 3 Verbindungen, zuletzt genutzt ") and not german.contains("connections")
		and not german.contains("last used") and english.all(func(word: Variant) -> bool:
			return str(word) == "Claude"))
	await _shot("four_connections_de")
	Language.apply("en")
	await _frames(20)
	await _close(panel)

	print("\nthree, none used yet")
	connector.call("_take_connections", {"connections": [
		{"id": "a", "client": "Claude", "since": _iso(now - 1800), "last_used": null},
		{"id": "c", "client": "Claude", "since": _iso(now - 10800), "last_used": null},
		{"id": "d", "client": "Claude", "since": _iso(now - 18000), "last_used": null},
	], "before": true})
	await _open(panel)
	lines = _lines(panel)
	print("    " + "\n    ".join(lines))
	_check("one line: \"Claude, 3 connections, none used yet\" (%s)" % [lines],
		lines == PackedStringArray(["Claude, 3 connections, none used yet"]))
	await _close(panel)

	print("\none connection")
	connector.call("_take_connections", {"connections": [
		{"id": "a", "client": "Claude", "since": _iso(now - 1800), "last_used": used},
	], "before": true})
	await _open(panel)
	lines = _lines(panel)
	var one: String = "Claude, connected %s, last used %s" % [AccountPanel.when(_iso(now - 1800)),
		AccountPanel.when(used)]
	_check("as before: \"%s\" (%s)" % [one, lines], lines == PackedStringArray([one]))
	await _close(panel)
	_end()


## The lines under "Connected — …", as the label has them.
func _lines(panel: AccountPanel) -> PackedStringArray:
	var said: String = (panel.get("_claude_state") as Label).text
	var out: PackedStringArray = said.split("\n", false)
	if not out.is_empty() and out[0].begins_with("Connected"):
		out.remove_at(0)
	return out


func _repeated(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for line: String in lines:
		if lines.count(line) > 1 and not out.has(line):
			out.append(line)
	return out


func _starting(lines: PackedStringArray, head: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line: String in lines:
		if line.begins_with(head) and not line.begins_with("Claude Code"):
			out.append(line)
	return out


func _open(panel: AccountPanel) -> void:
	await _frames(10)
	panel.open()
	await _frames(30)
	_check("the menu is open, Your AI in it",
		panel.is_visible_in_tree() and (panel.get("_claude_box") as Control).is_visible_in_tree())


func _close(panel: AccountPanel) -> void:
	var popover: BwPopover = BwPopover.current()
	if popover != null:
		popover.close()
	await _frames(30)


static func _iso(unix: int) -> String:
	return Time.get_datetime_string_from_unix_time(unix, false) + "+00:00"


func _shot(name: String) -> void:
	if _pictures.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var size: Vector2i = DisplayServer.window_get_size()
	var path: String = _pictures.path_join("%s_%dx%d.png" % [name, size.x, size.y])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _end() -> void:
	print("")
	print("account_lines: every check passed" if _failures == 0 else "account_lines: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
