## The studio's bell tells what the site's bell does of being seen
## (featuredtell, docs/APP_UX16.md F7 and unit 8): a model of yours the
## gallery featured today, and a level you reached, each a line of the bell's
## list in the server's own words (api/_notifications.js noticeSaid), with
## Open, its page; nothing else of the newest five, nothing read already, and
## each once. AccountPanel asks op=notifications&most=5 only when the count of
## notifications moved; here its answer is given, as the API answers the
## stand-in's Sam (tools/web/design_stand_in.mjs, state.featured_today), so
## nothing leaves the machine.
##
## Checked: the two honours made from the answer, their words and what each
## marks read; posted unread with Open and the trophy, never twice; the bell's
## list open with both rows inside the window (pictured into --pictures=DIR,
## dark then light); Open opens the model's page and takes its line away; a
## group read since leaves the bell, and signed out none is left.
##
##   tools/probe.sh featuredtell_probe --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh featuredtell_probe --pictures=DIR   # a phone's: the bell under Menu
##   godot --path . --resolution 1280x800 --script src/dev/featuredtell_probe.gd -- --pictures=DIR
extends SceneTree

var _failures: int = 0
var _main: Node
var _shell: Shell

## The API's answer (op=notifications&most=5) for Sam with the tram featured
## today: each group's newest line, as noticeGroups words it.
const ANSWER := {
	"ready": true,
	"groups": [
		{"model": "SamModel01", "key": "SamModel01", "name": "Harbour Tram", "unread": true, "new": true,
			"link": "https://brickworks.diy/m/SamModel01",
			"rows": [{"kind": "featured", "who": null, "line": "Featured on Brickworks today",
				"link": "https://brickworks.diy/m/SamModel01", "unread": true, "new": true}]},
		{"model": "", "key": "achievements", "achievements": true, "name": "Your achievements", "unread": true,
			"link": "https://brickworks.diy/profile?tab=achievements",
			"rows": [{"kind": "achievement", "who": "You", "line": "{who} reached Designer · 3 models, level 2 of 6",
				"link": "https://brickworks.diy/profile?tab=achievements", "unread": true}]},
		{"model": "DesignGea1", "key": "DesignGea1", "name": "Two-Speed Gearbox", "unread": true,
			"link": "https://brickworks.diy/m/DesignGea1",
			"rows": [{"kind": "mention", "who": "Jo Brickley", "line": "{who} mentioned you in a comment on step 2",
				"link": "https://brickworks.diy/m/DesignGea1#comment-104", "unread": true}]},
		{"model": "SamModel02", "key": "SamModel02", "name": "Corner Bakery", "unread": false,
			"link": "https://brickworks.diy/m/SamModel02",
			"rows": [{"kind": "featured", "who": null, "line": "The pick of the week of 5 October",
				"link": "https://brickworks.diy/m/SamModel02", "unread": false}]},
	],
}


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _argument(prefix: String) -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix + "="):
			return argument.substr(prefix.length() + 1)
	return ""


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _picture(name: String) -> void:
	var folder: String = _argument("--pictures")
	await RenderingServer.frame_post_draw
	if folder.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(folder)
	var size: Vector2i = DisplayServer.window_get_size()
	root.get_texture().get_image().save_png(folder.path_join("%s_%d.png" % [name, size.x]))


## Each bell row's Open as it stands (backpolish: at 390 a long line dropped
## Open onto a line of its own while a short one kept it beside): "ok ..."
## where it is at its line's right, its middle level with the words' first
## line, and the words wrapped left of it; else what is wrong.
func _open_beside(rows: Array) -> PackedStringArray:
	var said := PackedStringArray()
	for row: Node in rows:
		var line: NoticeRows = row.find_child("notice_line", true, false) as NoticeRows
		var words: Label = line.get_child(0) as Label if line != null and line.get_child_count() > 0 else null
		var open: Button = row.find_children("notice_act_*", "Button", true, false).front() as Button \
			if not row.find_children("notice_act_*", "Button", true, false).is_empty() else null
		if line == null or words == null or open == null:
			said.append("%s: no line, words or Open" % row.name)
			continue
		var at: Rect2 = open.get_global_rect()
		var drawn: Rect2 = words.get_global_rect()
		var box: StyleBox = words.get_theme_stylebox(&"normal")
		var first: float = drawn.position.y + (box.get_margin(SIDE_TOP) if box != null else 0.0) \
			+ words.get_theme_font(&"font").get_height(words.get_theme_font_size(&"font_size")) * 0.5
		var right: bool = absf(at.end.x - line.get_global_rect().end.x) < 1.5
		var level: bool = absf(at.get_center().y - first) <= 2.0
		var left_of: bool = drawn.end.x <= at.position.x - NoticeRows.GAP + 0.5
		said.append("%s %s: %d line(s), Open %s, its middle %.0f for the first line's %.0f%s" % [
			"ok" if right and level and left_of else "FAULT", row.name, words.get_line_count(),
			"at the right" if right else "%.0f from the right" % (line.get_global_rect().end.x - at.end.x),
			at.get_center().y, first, "" if left_of else ", over the words"])
	return said


func _honours() -> Array[Dictionary]:
	return Notices.items().filter(func(item: Dictionary) -> bool: return str(item["id"]).begins_with(AccountPanel.HONOUR))


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no rendering device — this probe needs a window")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(150)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_shell = _main.get("_shell")
	var panel: AccountPanel = _main.get("_account_panel")
	await _frames(20)
	if not _check("the studio has its account panel", panel != null):
		quit(1)
		return

	# What the answer tells: the featured tram and the level, nothing else.
	var made: Array[Dictionary] = AccountPanel.honours_of(ANSWER)
	var made_ids := PackedStringArray(made.map(func(one: Dictionary) -> String: return str(one["id"])))
	_check("two honours of the newest four groups: %s" % ", ".join(made_ids), made.size() == 2)
	if made.size() == 2:
		_check("the tram featured, in the server's words, the tram named under them: %s · %s" % [made[0]["words"], made[0]["detail"]],
			made[0]["id"] == "honour_SamModel01" and made[0]["words"] == "Featured on Brickworks today"
			and made[0]["detail"] == "Harbour Tram"
			and made[0]["link"] == "https://brickworks.diy/m/SamModel01" and made[0]["read"] == {"model": "SamModel01"})
		_check("the level reached, who said: %s · %s" % [made[1]["words"], made[1]["detail"]],
			made[1]["id"] == "honour_achievements" and made[1]["words"] == "You reached Designer · 3 models, level 2 of 6"
			and made[1]["detail"] == "Your achievements" and made[1]["read"] == {"achievements": true})
	var others: Array = made.filter(func(one: Dictionary) -> bool: return str(one["id"]) in ["honour_DesignGea1", "honour_SamModel02"])
	_check("a mention is the feed's line, not an honour; a pick read already is not told again", others.is_empty())
	_check("nothing of an answer with no groups, or a broken one",
		AccountPanel.honours_of({}).is_empty() and AccountPanel.honours_of({"groups": "x"}).is_empty()
		and AccountPanel.honours_of({"groups": [{"unread": true, "rows": [{"kind": "featured"}]}]}).is_empty())

	# Told in the bell, unread, each once.
	panel.tell_honours(ANSWER)
	panel.tell_honours(ANSWER)
	var listed: Array[Dictionary] = _honours()
	_check("both in the bell, once each: %d" % listed.size(), listed.size() == 2)
	var tram: Array = listed.filter(func(item: Dictionary) -> bool: return item["id"] == "honour_SamModel01")
	if _check("the tram's line is there", tram.size() == 1):
		var item: Dictionary = tram[0]
		_check("its words, the tram, Open and the trophy: %s · %s · %s · %s" % [item["words"], item["detail"],
			item["act_words"], item["icon"]], item["words"] == "Featured on Brickworks today" and item["detail"] == "Harbour Tram"
			and bool(item["as_written"]) and item["act_words"] == "Open" and item["icon"] == "trophy")
		_check("unread: the bell's dot shows (%d unread)" % Notices.unread(), not bool(item["read"]) and Notices.unread() >= 2)

	# The bell's list open, as a person presses it, in dark and in light.
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(6)
		_check("the bell opens (%s)" % ("dark" if dark else "light"), _shell.run("notices"))
		await _frames(14)
		var rows: Array = root.find_children("notice_honour_*", "Control", true, false).filter(
			func(row: Node) -> bool: return (row as Control).is_visible_in_tree())
		var window := Rect2(Vector2.ZERO, Vector2(root.get_visible_rect().size))
		_check("both honours drawn in the list, inside the window: %d" % rows.size(), rows.size() == 2
			and rows.all(func(row: Node) -> bool: return window.encloses((row as Control).get_global_rect())))
		var beside: PackedStringArray = _open_beside(rows)
		var all_ok: bool = rows.size() == 2 and beside.size() == 2
		for said: String in beside:
			all_ok = all_ok and said.begins_with("ok")
		_check("each row's Open at the right of its words' first line, the words wrapped beside it, at %d across (%s)"
			% [roundi(window.size.x), "; ".join(beside)], all_ok)
		await _picture("bell_%s" % ("dark" if dark else "light"))
		for popover: Node in root.find_children("*", "BwPopover", true, false):
			if (popover as BwPopover).visible:
				(popover as BwPopover).close()
		await _frames(10)
	BwTheme.set_dark(self, true)
	# The count moves again (a like): the same honours, seen in the bell, stay seen.
	panel.tell_honours(ANSWER)
	_check("told again once seen: no dot for them again",
		_honours().size() == 2 and _honours().all(func(item: Dictionary) -> bool: return bool(item["read"])))

	# Open: the model's page, and the line goes.
	Outside.opened.clear()
	_check("Open runs", Notices.act("honour_SamModel01"))
	await _frames(3)
	_check("it opened the tram's page: %s" % ", ".join(PackedStringArray(Outside.opened)),
		Outside.opened.size() == 1 and Outside.opened[0].ends_with("/m/SamModel01"))
	_check("and its line is gone", _honours().all(func(item: Dictionary) -> bool: return item["id"] != "honour_SamModel01"))

	# Read on the site since: the next answer leaves it out, and the bell lets it go.
	panel.tell_honours(ANSWER)
	var later: Dictionary = ANSWER.duplicate(true)
	(later["groups"][0] as Dictionary)["unread"] = false
	panel.tell_honours(later)
	_check("the tram read on the site: only the level is left",
		_honours().map(func(item: Dictionary) -> String: return str(item["id"])) == ["honour_achievements"])
	panel.tell_honours({})
	_check("nothing to tell: none is left", _honours().is_empty())

	print("featuredtell_probe: %d FAIL" % _failures)
	quit(1 if _failures > 0 else 0)
