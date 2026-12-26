## No English left in German, French or Spanish (langsweep, 12-22: Settings ›
## AI in German drew "Who designs" in English, a word in no locale/*.po, on a
## page languages_probe never opened).
##
##   tools/probe.sh english_left_probe
##   tools/probe.sh english_left_probe -- --phone      (a phone's layout, its sheets)
##   PROBE_SIZE=390x844 tools/probe.sh english_left_probe -- --phone
##   godot --path . --resolution 1280x720 --script src/dev/english_left_probe.gd
##
## Every surface a person reaches, as uxaudit walks them: the studio frame
## with nothing, one part and six chosen, the left panel's pages, every top
## menu and its submenus, the app's menu and the right-click menus, the
## command search and the bell's list, every command that opens a dialog, a
## panel or a sheet, each page of Settings and its AI page (Claude, and
## another AI on your own key), the keys sheet, Simple, Welcome back, and on
## a phone the dock's sheets. On each, every word drawn in English (a
## label's, a button's, a row's, a tab's, a field's hint, a tooltip) is read
## from what is on screen. Then in each of de, fr and es each is said by the
## language's file (Language.says, a pattern's places filled) or is a name (a
## part's, a colour's, a model's, a person's, a key, a file, an address):
## one FAIL a language lists every word with no entry, where it was drawn and
## the line of code that set it (read from the script stack as the app asked
## the TranslationServer for it).
##
## The states a person reaches past a first visit too (langsweep2, 12-22:
## Account › Your AI connected still said "New chat for this tab", "Or in"
## and "Claude and Claude Code" in German): signed in with no AI connected,
## Claude connected once and several apps connected, the tab listening with
## no chat, one chat and two working in it, the relay out of reach, the
## notices the app posts in the bell's list, and Share signed in.
##
## And a language chosen live (langsweep2: a panel made in German kept its
## German after French was chosen, its words said once as it was built):
## the app starts in German and every surface is walked, then French is
## chosen as Settings chooses it and everything walked again, then Spanish,
## then English for the verdict above. In French, in Spanish and in English,
## a word drawn that the language before writes and this one never does
## (its file's, a colour's name; not English's, not a name's) is one left:
## one FAIL a language lists each, where it was drawn and by what.
##
##   --missing=FILE    the words left, one a line: words, why, where, code
##   --names=FILE      the words read as names, one a line, to look over
##   --lang=de,fr,es   walk in each language in turn and picture each surface, no verdict
##   --live=no         English alone: no start in German, no live change
##   --pictures=DIR    each surface pictured (with --lang, the before/after)
##   --parts=, --only= as uxaudit_probe's (and "states": the signed-in walk)
extends "res://src/dev/uxaudit_probe.gd"


## Asked for every word the app looks up while English is in use (and, as
## the fallback, for every word another language had no entry for): records
## the script lines that asked, so a word left can be found in the code.
class Recorder extends Translation:
	var known: Translation
	var asked: Dictionary = {}
	var lock := Mutex.new()

	func _get_message(src_message: StringName, context: StringName) -> StringName:
		_note(src_message, context)
		return &""

	func _get_plural_message(src_message: StringName, _plural: StringName, _n: int,
			context: StringName) -> StringName:
		_note(src_message, context)
		return &""

	func _note(message: StringName, context: StringName) -> void:
		if known != null and not String(known.get_message(message, context)).is_empty():
			return
		lock.lock()
		var had: bool = asked.has(message)
		lock.unlock()
		if had:
			return
		var lines: PackedStringArray = []
		for frame: Dictionary in get_stack():
			var source: String = str(frame.get("source", ""))
			if source.ends_with("english_left_probe.gd") or source.ends_with("uxaudit_probe.gd"):
				continue
			lines.append("%s:%d" % [source.trim_prefix("res://"), int(frame.get("line", 0))])
			if lines.size() >= 2:
				break
		lock.lock()
		asked[message] = " < ".join(lines)
		lock.unlock()


var _recorder: Recorder
## Each word drawn in English, and where it was first drawn: text -> where.
var _seen: Dictionary = {}
var _missing_to: String = ""
var _names_to: String = ""
var _lang: String = ""
var _pictures_wanted: bool = false
var _failed: int = 0
## Names, drawn as they are in any language.
var _names: Dictionary = {}
var _plain_names: Dictionary = {}

## A key's name, kept in every language: Ctrl-C, Shift+H, F1, Esc.
var _KEY: RegEx = RegEx.create_from_string(
	r"^((?i:Ctrl|Shift|Alt|Cmd|Option)[+-])*(Ctrl|Shift|Alt|Cmd|Option|[A-Z0-9]|F\d+|Esc|Enter|Space|Tab|Delete|Backspace|Home|End|Page Up|Page Down|Up|Down|Left|Right|\W)$")
## A file's name or its path: one word ("ldraw.xml"), never a sentence that
## ends in one ("… in one .zip", "… on brickworks.diy").
var _FILE: RegEx = RegEx.create_from_string(r"^\S*[/\\]\S*$|^[^/\\\s]+\.[a-z0-9]{2,4}$")
var _JOINS: RegEx = RegEx.create_from_string(r" · | — |\. |; | › |\n")
var _ROWS: RegEx = RegEx.create_from_string(r" · | — |\n")
var _ADDRESS: RegEx = RegEx.create_from_string(
	r"^(https?://\S+|[\w.-]+\.(org|com|diy|io|net|ai)(/\S*)?|[^@\s]+@[^@\s]+)$")
var _GLOBS: RegEx = RegEx.create_from_string(r"^\*\.[a-z0-9]+(, \*\.[a-z0-9]+)*$")
var _LEGAL: RegEx = RegEx.create_from_string(
	r"^(Copyright \(c\) .*|MIT License|SIL Open Font License [\d.]+|CC BY(-SA)? [\d.]+|CC0 [\d.]+|CCAL [\d.]+)$")
var _VERSIONED: RegEx = RegEx.create_from_string(r"^Brickworks \d+\.\d+")
var _MEASURE: RegEx = RegEx.create_from_string(r"^-?\d+([.,]\d+)? ?(s|ms|mm|cm|m|°|%|px|g|kg|LDU)$")
var _COUNTED: RegEx = RegEx.create_from_string(r"^\d+ × (.+)$")
var _LETTER: RegEx = RegEx.create_from_string(r"\p{L}")
## A colour written as its code, and a word with no vowel's sound to say
## (a unit's or a format's letters).
var _HEX: RegEx = RegEx.create_from_string(r"^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$")
## A file chooser's kind of file: its words, then its patterns.
var _FILTER: RegEx = RegEx.create_from_string(r"^(.+) \((\*\.[A-Za-z0-9]+(, ?\*\.[A-Za-z0-9]+)*)\)$")
var _BRACKETED: RegEx = RegEx.create_from_string(r"^(.*) \(([^()]+)\)$")
## The end of every part's name from its second word on, as lists shorten
## names ("1×2 Log", "Snout, Fangs and Whiskers Pattern"): two words or more.
var _name_ends: Dictionary = {}
## The live change: whether it is walked, the language before the one in use
## while a walk reads what is left of it ("" while none is), and while the
## first language's walk only makes what it opens.
var _live: bool = true
var _left_of: String = ""
var _making: bool = false
## Each language's own words: code -> {word: true}, a word of 4 letters or
## more in its file's translations and its colours' names; English's and the
## names' words, which no language's are.
var _words_of: Dictionary = {}
var _not_one_language: Dictionary = {}
## What a live walk found left: text -> where, and the failures by language.
var _left: Dictionary = {}
var _WORD: RegEx = RegEx.create_from_string(r"\p{L}{4,}")


func _initialize() -> void:
	_recorder = Recorder.new()
	_recorder.locale = "en"
	_recorder.known = load("res://locale/de.po") as Translation
	TranslationServer.add_translation(_recorder)
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--live=no" or arg.begins_with("--lang=") or arg.begins_with("--only="):
			_live = false
	if _live:
		# A person whose language is German, as the app starts: every panel
		# made in German.
		ShellPrefs.kept_by_a_check = true
		ShellPrefs.put("language", "de")
		Language.apply("de")
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  english_left: needs a window")
		quit(1)
		return
	_themes = PackedStringArray(["dark"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
			_pictures_wanted = true
		elif arg == "--phone":
			_phone = true
		elif arg == "--tablet":
			_tablet = true
		elif arg.begins_with("--parts="):
			_parts = arg.trim_prefix("--parts=").split(",")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
		elif arg.begins_with("--missing="):
			_missing_to = arg.trim_prefix("--missing=")
		elif arg.begins_with("--names="):
			_names_to = arg.trim_prefix("--names=")
		elif arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
	if _pictures_wanted:
		DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	ShellPrefs.kept_by_a_check = true
	Account.where = "user://probe_session.json"
	Account._clear()
	SaveTo.native = false
	ShellPrefs.put("photo_told", false)
	ShellPrefs.put("assistant", "on")
	ShellPrefs.put("assistant_offered", true)
	if _phone or _tablet:
		Phone._on = 1
		Phone._wide = _tablet
		Input.emulate_touch_from_mouse = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	_shell = _main.get("_shell")
	_bar = _main.get("_bar")
	var world: BrickWorld = _main.get("_world")
	await _frames(10)
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
		await _frames(6)
	if world.brick_count() <= 20:
		var bar: ModelBar = _bar as ModelBar
		var placed: int = await bar.open_with_progress("res://models/car.ldr")
		bar.opened.emit(placed)
		for _n: int in 600:
			await process_frame
			if world.brick_count() > 20:
				break
	await _settle()
	_bricks_at_start = world.brick_count()
	if _bricks_at_start == 0:
		print("  english_left: SKIPPED, no model came up")
		quit(3)
		return
	var size: Vector2i = DisplayServer.window_get_size()
	print("english_left: a %d x %d window%s, %d parts" % [size.x, size.y,
		", a phone" if _phone else ", a tablet" if _tablet else "", _bricks_at_start])
	_names_known()
	if not "states" in _parts:
		_parts.append("states")
	if _lang.is_empty():
		if _live:
			_language_words()
			# Everything made in German, as a person whose language it is
			# meets it; then each language chosen as Settings chooses it.
			_making = true
			await _walk()
			_making = false
			for code: String in ["fr", "es", "en"]:
				_left_of = Language.current()
				Language.choose(code)
				await _settle()
				if code != "en":
					await _walk()
					_say_left(code)
			_left_of = "es"
		await _walk()
		if _live:
			_say_left("en")
		print("")
		print("  read %d words drawn over %d of %d surfaces" % [_seen.size(), _opened, _tried])
		_judge()
	else:
		# Each language asked walked in turn, for its pictures.
		for code: String in _lang.split(","):
			Language.apply(code)
			await _settle()
			await _walk()
		print("  (walked in %s for its pictures: no verdict)" % _lang)
	TranslationServer.remove_translation(_recorder)
	Language.apply("en")
	_main.queue_free()
	await process_frame
	print("english_left: %s" % ("all checks passed" if _failed == 0 else "%d check(s) FAILED" % _failed))
	# Nothing read is no pass: the walk reached nothing.
	quit(1 if _failed > 0 or _seen.is_empty() else 0)


func _walk() -> void:
	print("  in %s" % Language.current())
	await _settle()
	if _only.is_empty():
		if "frame" in _parts:
			await _frame_states()
		if "menus" in _parts:
			await _menus()
		if "popovers" in _parts:
			await _popovers()
		if "settings" in _parts:
			await _settings()
	if "dialogs" in _parts:
		await _dialogs()
	if _only.is_empty():
		if "sheets" in _parts and (_phone or _tablet):
			await _sheets()
		if "simple" in _parts:
			await _simple()
		if "start" in _parts:
			await _welcome_back()
		if "states" in _parts:
			await _states()


## uxaudit's frame, and the left panel's Parts page pictured too: its tabs,
## chips, tiles and colour, which said their words once as they were made.
## Brought out first, the timeline put away: a walk before (Simple, the
## dialogs' timeline) left it folded, and a language's walk after the first
## read no word of it.
func _frame_states() -> void:
	var frame: Node = _main.get("_frame")
	var left: Node = frame.get("left") if frame != null else null
	if left != null and not _phone:
		if _shell.ticked("timeline") == 1:
			_shell.run("timeline")
			await _frames(6)
		_main.call("_rail_chosen", "parts", "left")
		await _settle()
	await super()
	if left != null and not _phone:
		_main.call("_rail_chosen", "parts", "left")
		await _settle()
		# Out as its rail brings it, in every language's walk: the walk put
		# away a column a command brought out by hiding it, and from the second
		# walk on no desk picture had the parts panel, nor were its words read
		# (polish7).
		var shown: bool = (left as Control).is_visible_in_tree()
		_failed += 0 if shown else 1
		print("  %s  the left panel's Parts in sight in %s, as its rail brings it out" % [
			"ok  " if shown else "FAIL", Language.current()])
		await _picture("frame", "left_parts", "The left panel's Parts", null)


# -- signed in, Claude connected, the tab listening, notices ------------------------


## The account as a person's: signed in (a probe's session, never sent),
## its AI connected once and several apps, this tab listening with no chat,
## one and two working in it, the relay out of reach (port 9 answers
## nothing, so the tab's listening says so as it does), the notices the app
## posts, Share signed in. Signed out again after.
func _states() -> void:
	_main.set("_start_decided", true)
	var account: Account = _main.get("_account")
	var connector: Node = _main.get("_connector")
	var panel: AccountPanel = _main.get("_account_panel")
	if account == null or connector == null or panel == null:
		print("  --   states: no account or connector")
		return
	_main.call("set_assistant", true)
	account.state = Account.State.SIGNED_IN
	account.email = "builder@example.com"
	account.over_13 = true
	account.user_id = "00000000-0000-4000-8000-0000c0a5e006"
	account.set("_access", "probe")
	account.set("_expires_at", Time.get_unix_time_from_system() + 3600.0)
	account.changed.emit()
	await _settle()
	# The badge's clock would take the chip back off between pictures.
	for timer: Node in _main.find_children("*", "Timer", true, false):
		if (timer as Timer).timeout.is_connected(Callable(_main, "_show_badge")):
			(timer as Timer).stop()
	var now: int = int(Time.get_unix_time_from_system())
	connector.call("_take_connections", {"connections": [], "before": false})
	await _account("signed_in", "Account, signed in, no AI connected", panel)
	connector.call("_take_connections", {"connections": [], "before": true})
	await _account("was_connected", "Account, Claude connected before, not now", panel)
	connector.call("_take_connections", {"connections": [
		{"id": "a", "client": "Claude", "since": _iso(now - 1800), "last_used": _iso(now - 600)}],
		"before": true})
	await _settle()
	await _account("connected_one", "Account, Claude connected once", panel)
	connector.call("_take_connections", {"connections": [
		{"id": "a", "client": "Claude", "since": _iso(now - 1800), "last_used": _iso(now - 1200)},
		{"id": "b", "client": "Claude Code", "since": _iso(now - 7200), "last_used": _iso(now - 3600)},
		{"id": "c", "client": "Claude", "since": _iso(now - 10800), "last_used": null},
		{"id": "d", "client": "ChatGPT", "since": _iso(now - 18000), "last_used": null}],
		"before": true})
	await _settle()
	await _account("connected_apps", "Account, three apps connected", panel)
	# This tab listening, with no chat, one, then two working in it.
	connector.set("_on", true)
	connector.emit_signal("listening", true, str(connector.call("address")))
	connector.call("_set_chats", [], true)
	_main.call("_show_badge")
	await _settle()
	await _account("listening", "Account, this tab listening, no chat", panel)
	var at: String = Time.get_datetime_string_from_unix_time(now, false) + "Z"
	connector.call("_set_chats", [{"chat": "one", "since": at, "last": at, "did": "submit_design",
		"who": "Claude"}], true)
	_main.call("_show_badge")
	await _settle()
	await _account("one_chat", "Account, one chat working in this tab", panel)
	await _picture("states", "one_chat_frame", "The studio, one chat working in this tab", null)
	connector.call("_set_chats", [{"chat": "one", "since": at, "last": at, "did": "submit_design",
		"who": "Claude"}, {"chat": "two", "since": at, "last": at, "who": "Claude"}], true)
	_main.call("_show_badge")
	await _settle()
	await _account("two_chats", "Account, two chats working in this tab", panel)
	connector.call("_set_chats", [{"chat": "one", "since": at, "last": at, "who": "Claude"},
		{"chat": "two", "since": at, "last": at, "who": "ChatGPT"}], true)
	await _settle()
	await _account("two_apps_chats", "Account, two apps' chats working in this tab", panel)
	# The relay out of reach, as the listening says it.
	connector.emit_signal("trouble", "Could not reach Brickworks' relay; trying again.")
	await _settle()
	await _picture("states", "relay_unreachable", "The studio, the relay out of reach", null)
	await _account("relay_unreachable", "Account, the relay out of reach", panel)
	connector.call("_set_chats", [], true)
	connector.set("_on", false)
	connector.emit_signal("listening", false, str(connector.call("address")))
	# Share, signed in.
	await _open("states", "share_signed_in", "Share, signed in", func() -> void: _shell.run("share"))
	# The notices the app posts, as the bell lists them.
	await _notices()
	# Signed out again, as the walk found the app.
	connector.call("_take_connections", {"connections": [], "before": false})
	account.state = Account.State.SIGNED_OUT
	account.email = ""
	account.set("_access", "")
	account.changed.emit()
	await _settle()


func _account(name: String, words: String, panel: AccountPanel) -> void:
	_tried += 1
	if panel.visible:
		panel.open()
		await _frames(6)
	panel.open()
	await _settle()
	if panel.is_visible_in_tree():
		_opened += 1
		await _picture("account", name, words, panel)
	else:
		print("  --   account %s: not shown" % name)
	var popover: BwPopover = BwPopover.current()
	if popover != null:
		popover.close()
	if panel.visible:
		panel.open()
	await _frames(8)


## The notices the studio posts as it would, each by its own call, then the
## bell's list with them in it, and each dropped after.
func _notices() -> void:
	var bar: ModelBar = _bar as ModelBar
	for one: Array in [["_offer_share", ["Car"]], ["_post_keep_offer", []], ["_storage_to_bell", []],
			["_say_save_failing", ["the quota is full"]], ["_offer_menu", []], ["_say_passed_over", []],
			["_deleted_elsewhere", ["Boat"]], ["_tell_behind", ["Car", "Car 2"]]]:
		if _main.has_method(str(one[0])):
			_main.callv(str(one[0]), one[1])
	if bar != null:
		bar.call("_show_offline", true)
		bar.show_feed_count(3)
	await _settle()
	var bell: Control = _bar.get("bell") if _bar != null else null
	var phone: Node = _main.get("_phone")
	_tried += 1
	var listed: int = Notices.items().size()
	if listed > 0 and bell != null and bell.is_visible_in_tree():
		Notices.open_list(bell)
	elif listed > 0 and phone != null:
		# A phone's top bar has no bell: Menu, then its row Notices, as a
		# finger opens them (polish7: no walk read a phone's list).
		await _tap(phone.get("_mark") as Control)
		await _settle()
		var menu: PopupMenu = (_bar as ModelBar).mark.get_popup()
		var id: int = (_shell.get("_ids") as Array).find("notices")
		var row: int = menu.get_item_index(id) if id >= 0 and menu.visible else -1
		_failed += 0 if row >= 0 else 1
		print("  %s  a phone's Menu has Notices (%d notices)" % ["ok  " if row >= 0 else "FAIL", listed])
		if row >= 0:
			menu.id_pressed.emit(id)
			menu.hide()
	await _settle()
	var shown: BwPopover = BwPopover.current()
	if shown != null and shown.visible:
		_opened += 1
		await _picture("states", "notices", "The bell's list, %d notices" % listed, shown)
		shown.close()
	else:
		_failed += 1
		print("  FAIL notices: the list of %d notices not opened" % listed)
	for item: Dictionary in Notices.items():
		Notices.drop(str(item["id"]))
	if bar != null:
		bar.call("_show_offline", false)
		bar.show_feed_count(0)
	await _settle()


static func _iso(unix: int) -> String:
	return Time.get_datetime_string_from_unix_time(unix, false) + "+00:00"


# -- a language chosen live ------------------------------------------------------------


## Each language's own words ([member _words_of]) and the words no one
## language owns ([member _not_one_language]): English's, and the names'.
func _language_words() -> void:
	var library: PartLibrary = _main.get("_library")
	var english: Translation = load("res://locale/de.po") as Translation
	for text: String in english.get_message_list():
		_note_words(text, _not_one_language)
	for name: String in _names:
		_note_words(name, _not_one_language)
	for name: String in _plain_names:
		_note_words(name, _not_one_language)
	for code: String in ["de", "fr", "es"]:
		var words: Dictionary = {}
		var file: Translation = load("res://locale/%s.po" % code) as Translation
		for said: String in file.get_translated_message_list():
			_note_words(said, words)
		for id: int in library.colors:
			_note_words(PartWords.colour((library.colors[id] as PartLibrary.BrickColor).name, code), words)
		var at: int = int(PartWords.LANGUAGES[code])
		for table: Dictionary in [PartWords.KINDS, PartWords.ADJECTIVES]:
			for key: String in table:
				_note_words(str((table[key] as Array)[at]), words)
		for key: String in PartWords.NOUNS:
			_note_words(str((PartWords.NOUNS[key] as Array)[at + 1]), words)
		_words_of[code] = words


func _note_words(text: String, into: Dictionary) -> void:
	for word: RegExMatch in _WORD.search_all(text):
		into[word.get_string().to_lower()] = true


## Every word drawn under [param node] now, in the language in use, that the
## language before ([member _left_of]) writes and this one never does.
func _read_left(node: Node, where: String) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is Window and node != root and (not (node as Window).visible
			or Tooltips.is_tooltip(node as Window)):
		return
	if node != root:
		_check_left_of(node, where)
	for child: Node in node.get_children(true):
		_read_left(child, where)


## [param node]'s words as drawn now, each with a word of the language
## before noted in [member _left].
func _check_left_of(node: Node, where: String) -> void:
	for text: String in _texts_of(node):
		var drawn: String = text
		if node.can_auto_translate():
			var said: String = Language.says(text)
			drawn = said if not said.is_empty() else text
		var word: String = _word_left(drawn)
		if not word.is_empty() and not _left.has(drawn):
			var path: PackedStringArray = str(node.get_path()).split("/")
			var at: String = "/".join(path.slice(maxi(0, path.size() - 3)))
			var script: Script = node.get_script()
			if script != null:
				at += " (%s)" % script.resource_path.get_file()
			_left[drawn] = "%s: %s [\"%s\" is %s's; held \"%s\"]" % [where, at, word, _left_of,
				text.c_escape().left(80)]


func _word_left(drawn: String) -> String:
	var before: Dictionary = _words_of.get(_left_of, {})
	var now: Dictionary = _words_of.get(Language.current(), {})
	for found: RegExMatch in _WORD.search_all(drawn):
		var word: String = found.get_string().to_lower()
		if before.has(word) and not now.has(word) and not _not_one_language.has(word):
			return found.get_string()
	return ""


func _say_left(code: String) -> void:
	var failed: bool = not _left.is_empty()
	_failed += 1 if failed else 0
	print("  %s  live %s after %s: %s" % ["FAIL" if failed else "ok  ", code, _left_of,
		"no word of %s left" % _left_of if not failed else "%d drawn with %s's words left:" % [_left.size(),
			_left_of]])
	for drawn: String in _left:
		print("        \"%s\"  at %s" % [drawn.c_escape().left(160), _left[drawn]])
	_left.clear()


# -- Settings, with its AI page ------------------------------------------------------


func _settings() -> void:
	_shell.run("settings")
	await _settle()
	var controls: Node = _main.get("_controls")
	if controls == null:
		return
	var sections: Array = (controls.get_script() as Script).get_script_constant_map().get("SECTIONS", [])
	for section: Array in sections:
		controls.call("_show_section", str(section[0]))
		await _settle()
		await _picture("settings", str(section[0]), "Settings, " + str(section[1]), null)
	# Assistant › AI, Claude chosen, then another AI on a key of one's own.
	controls.call("_show_section", "assistant")
	await _frames(6)
	controls.call("_show_ai", true)
	await _settle()
	var ai: AiSettings = controls.get("ai")
	ai.who_claude.button_pressed = true
	await _settle()
	await _picture("settings", "ai_claude", "Settings, AI, Claude", null)
	ai.who_key.button_pressed = true
	await _settle()
	await _picture("settings", "ai_own_key", "Settings, AI, another AI on your own key", null)
	# A server on this computer, as its row is chosen: its address and what
	# asking it for its models says when nothing answers there.
	var local: int = ProviderSettings.ORDER.find("ollama")
	if local >= 0:
		ai.provider_choice.select(local)
		ai.provider_choice.item_selected.emit(local)
		for _n: int in 3:
			await _settle()
		await _picture("settings", "ai_local", "Settings, AI, a server on this computer", null)
		ai.provider_choice.select(0)
		ai.provider_choice.item_selected.emit(0)
		await _settle()
	ai.who_claude.button_pressed = true
	await _frames(6)
	controls.call("_show_ai", false)
	await _frames(6)
	# The assistant off, whose note says what that leaves out.
	_main.call("set_assistant", false)
	controls.call("_show_section", "assistant")
	await _settle()
	await _picture("settings", "assistant_off", "Settings, Assistant, off", null)
	_main.call("set_assistant", true)
	await _frames(6)
	_shell.run("keys")
	await _settle()
	await _picture("settings", "keys", "Keys and controls", null)
	await _put_away_all()


# -- what is drawn ------------------------------------------------------------------


func _picture(kind: String, name: String, words: String, top: Variant) -> void:
	await _frames(4)
	var where: String = "%s %s" % [kind, name]
	var before: int = _seen.size()
	if not _making and not _left_of.is_empty():
		_read_left(root, where)
	if not _making and Language.current() == "en":
		_read_under(root, where)
	if _pictures_wanted and (not _making or kind == "account" or name in ["nothing_selected", "left_parts"]):
		await RenderingServer.frame_post_draw
		var file: String = "%s_%s_%s_%s.png" % [_size_tag(), Language.current(), kind, name]
		var image: Image = root.get_texture().get_image()
		if image != null:
			image.save_png(_out.path_join(file))
	print("  ok   %s: %s, %d new words" % [where, words, _seen.size() - before])


func _read_under(node: Node, where: String) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is Window and node != root and (not (node as Window).visible
			or Tooltips.is_tooltip(node as Window)):
		return
	# The window's own title is the system's (the model's name, the app's).
	if node != root and not _is_data(node):
		for text: String in _texts_of(node):
			_heard(text, node, where)
	if node is PopupMenu:
		_read_menu(node as PopupMenu, where)
	for child: Node in node.get_children(true):
		_read_under(child, where)


## A menu's rows and tooltips, and its submenus' though not opened, but for
## the models and changes Open recent and History list.
func _read_menu(popup: PopupMenu, where: String) -> void:
	for n: int in popup.item_count:
		var sub: PopupMenu = popup.get_item_submenu_node(n)
		if sub != null and not sub.visible and not str(sub.name) in ["recent", "history"]:
			for text: String in _texts_of(sub):
				_heard(text, sub, "%s › %s" % [where, popup.get_item_text(n)])
			_read_menu(sub, "%s › %s" % [where, popup.get_item_text(n)])


func _heard(text: String, node: Node, where: String) -> void:
	text = text.strip_edges()
	if text.is_empty() or _seen.has(text) or not _LETTER.search(text):
		return
	var path: PackedStringArray = str(node.get_path()).split("/")
	var at: String = "/".join(path.slice(maxi(0, path.size() - 3)))
	var script: Script = node.get_script()
	if script != null:
		at += " (%s)" % script.resource_path.get_file()
	_seen[text] = "%s: %s" % [where, at]


## The words [param node] draws itself: a label's, a button's, a menu's rows
## and their tooltips, a list's choices, a field's hint, a tab's title, a
## window's title, a spin box's ends, a tooltip.
func _texts_of(node: Node) -> Array[String]:
	var out: Array[String] = []
	if node is PopupMenu:
		for n: int in (node as PopupMenu).item_count:
			if not (node as PopupMenu).is_item_separator(n):
				out.append((node as PopupMenu).get_item_text(n))
				out.append((node as PopupMenu).get_item_tooltip(n))
	if node is Window:
		out.append((node as Window).title)
		return out
	if node is Label:
		out.append((node as Label).text)
	elif node is RichTextLabel:
		out.append((node as RichTextLabel).get_parsed_text())
	elif node is OptionButton:
		for n: int in (node as OptionButton).item_count:
			if (node as OptionButton).get_item_auto_translate_mode(n) != Node.AUTO_TRANSLATE_MODE_DISABLED:
				out.append((node as OptionButton).get_item_text(n))
	elif node is MenuButton:
		out.append((node as MenuButton).text)
	elif node is Button:
		out.append((node as Button).text)
	elif node is LinkButton:
		out.append((node as LinkButton).text)
	elif node is LineEdit:
		out.append((node as LineEdit).placeholder_text)
	elif node is TextEdit:
		out.append((node as TextEdit).placeholder_text)
	elif node is TabBar:
		for n: int in (node as TabBar).tab_count:
			out.append((node as TabBar).get_tab_title(n))
	elif node is SpinBox:
		out.append((node as SpinBox).prefix)
		out.append((node as SpinBox).suffix)
	if node is Control:
		out.append((node as Control).tooltip_text)
	return out


## Whether [param node] shows data rather than the interface's words: drawn
## as it is by its own choice (a name), the rows of a list or a tree (models,
## sets, parts, people), a typed field's own text.
func _is_data(node: Node) -> bool:
	if not node.can_auto_translate():
		return true
	var at: Node = node
	while at != null:
		if at is ItemList or at is Tree:
			return true
		if at.has_meta(&"names") or str(at.name) in ["cards", "results", "rows"]:
			return true
		at = at.get_parent()
	return false


# -- the verdict ----------------------------------------------------------------------


func _judge() -> void:
	var lines: PackedStringArray = []
	var names: PackedStringArray = []
	for text: String in _seen.keys():
		if _is_name(text):
			names.append("%s\t%s" % [text.c_escape(), _seen[text]])
			_seen.erase(text)
	print("  (%d of them names, drawn as they are in any language)" % names.size())
	if not _names_to.is_empty():
		var named := FileAccess.open(_names_to, FileAccess.WRITE)
		if named != null:
			named.store_string("\n".join(names) + "\n")
			named.close()
	for code: String in ["de", "fr", "es"]:
		Language.apply(code)
		var left: Array[String] = []
		var why: Dictionary = {}
		for text: String in _seen:
			# A file chooser's kind: its words said, its patterns as they are.
			var kind: RegExMatch = _FILTER.search(text)
			var judged: String = kind.get_string(1) if kind != null else text
			var said: String = Language.says(judged)
			if said.is_empty():
				left.append(text)
				why[text] = "no entry"
				continue
			var kept: Array[String] = []
			for piece: String in Language.left_in_english(judged):
				if not _is_name(piece):
					kept.append(piece)
			if not kept.is_empty():
				left.append(text)
				why[text] = "kept: " + " | ".join(kept)
		_failed += 0 if left.is_empty() else 1
		print("  %s  %s: every one of %d words drawn has its words in the language%s" % [
			"ok  " if left.is_empty() else "FAIL", code, _seen.size(),
			"" if left.is_empty() else "; %d left in English:" % left.size()])
		for text: String in left:
			var code_line: String = str(_recorder.asked.get(text, ""))
			print("        \"%s\"  (%s)  at %s%s" % [text.c_escape(), why[text], _seen[text],
				"" if code_line.is_empty() else "  [%s]" % code_line])
			if code == "de":
				lines.append("%s\t%s\t%s\t%s" % [text.c_escape(), why[text], _seen[text], code_line])
	if not _missing_to.is_empty():
		var file := FileAccess.open(_missing_to, FileAccess.WRITE)
		if file != null:
			file.store_string("\n".join(lines) + "\n")
			file.close()


## The names the app draws as they are: colours', parts', models', the
## assistants', the credits', Claude's models'.
func _names_known() -> void:
	var library: PartLibrary = _main.get("_library")
	for code: int in library.colors:
		var colour: PartLibrary.BrickColor = library.colors[code]
		_names[colour.name] = true
		_names["%s (%d)" % [colour.name, code]] = true
		# As the inspector and the parts list name it, "4 Red" (lduinspector).
		_names["%d %s" % [code, colour.name.replace("_", " ")]] = true
		if not colour.lego_name.is_empty():
			_names[colour.lego_name.replace("_", " ")] = true
	for part_id: String in library.parts:
		var info: PartLibrary.PartInfo = library.parts[part_id]
		for name: String in [info.name, PartsBin.tile_name(info), PartWords.english(info.name),
				PartsBin.said_name(info)]:
			var plain: String = _plain(name)
			_plain_names[plain] = true
			var words: PackedStringArray = plain.split(" ")
			for n: int in range(1, words.size() - 1):
				_name_ends[" ".join(words.slice(n))] = true
	for model: Dictionary in Brain.CHOICES:
		_names[str(model["name"])] = true
	# The providers' names, but where words of the interface are with one
	# ("Ollama (this computer)") or are one ("Another OpenAI-compatible server").
	for id: String in ProviderSettings.PRESETS:
		var provider: String = str(ProviderSettings.PRESETS[id]["name"])
		if not provider.contains(" (") and id != "custom":
			_names[provider] = true
	for name: String in ["Claude", "Claude Code", "BrickLink", "Brickworks", "Rebrickable", "Brickset"]:
		_names[name] = true
	# The models another AI offers, by their ids and their names ("GPT-6.1 Sol").
	for id: String in ProviderSettings.PRESETS:
		for model: Variant in (ProviderSettings.PRESETS[id] as Dictionary).get("models", []):
			_names[str(model)] = true
			_names[ProviderSettings.model_name(str(model))] = true
	# This tab as the relay knows it, and as its line names it ("probe (“Car”)").
	var connector: Node = _main.get("_connector")
	if connector != null:
		_names[str(connector.call("tab"))] = true
		_names[str(connector.call("tab_words"))] = true
	# The assistants' names, but those that are words ("Another app", which
	# Connect your AI calls by what it is).
	for one: Dictionary in Assistants.all():
		if not one.has("called"):
			_names[str(one["name"])] = true
	for one: Dictionary in Credits.LIST:
		_names[str(one["name"])] = true
		for link: Array in one["links"]:
			_names[str(link[0])] = true
	var store: ModelStore = _main.get("_store")
	_names[store.title] = true
	for entry: ModelStore.Entry in store.list_examples() + store.list_saved():
		_names[entry.name] = true


## Whether [param text] is names alone: each of its lines, and each part of
## a line where a join divides it, a name, a part's number, a key, a file,
## an address, a measure, or no word at all.
func _is_name(text: String) -> bool:
	if text.length() == 1 or _plain_names.has(_plain(text.replace("\n", " "))):
		return true
	# A part's number on one line and its name, or the words of its print
	# from it ("3024p01\nBlack Square Centered"), on the next.
	var lines: PackedStringArray = text.split("\n")
	var library: PartLibrary = _main.get("_library")
	if lines.size() == 2 and library.parts.has(lines[0].strip_edges()) and (
			_part_named(lines[0].strip_edges(), lines[1].strip_edges())
			or _plain((library.parts[lines[0].strip_edges()] as PartLibrary.PartInfo).name).contains(
				_plain(lines[1]))):
		return true
	# A list of parts counted ("4 × Tyre …, 2 × Plate 2×4").
	if text.contains(" × ") and _names_between(text, RegEx.create_from_string(r", (?=\d+ × )")):
		return true
	return _names_between(text, _ROWS) or _names_between(text, _JOINS)


func _names_between(text: String, joins: RegEx) -> bool:
	for piece: String in joins.sub(text.strip_edges(), "\n", true).split("\n"):
		piece = piece.strip_edges()
		if _names.has(piece) or _plain_names.has(_plain(piece)):
			continue
		piece = piece.trim_suffix(".")
		if piece.is_empty() or not _LETTER.search(piece) or _names.has(piece) or _KEY.search(piece) \
				or _FILE.search(piece) or _ADDRESS.search(piece) or _plain_names.has(_plain(piece)) \
				or _GLOBS.search(piece) or _LEGAL.search(piece) or _VERSIONED.search(piece) \
				or _MEASURE.search(piece) or _HEX.search(piece) \
				or RegEx.create_from_string(r"^F\d+$").search(piece):
			continue
		var counted: RegExMatch = _COUNTED.search(piece)
		if counted != null and _is_part_name(counted.get_string(1)):
			continue
		var bracketed: RegExMatch = _BRACKETED.search(piece)
		if bracketed != null and _part_named(bracketed.get_string(2), bracketed.get_string(1)):
			continue
		if _part_named(piece.get_slice(" ", 0), piece.substr(piece.find(" ") + 1)) \
				or _part_named(piece, "") or _is_part_name(piece):
			continue
		return false
	return true


## Whether [param shown] is a part's name as a list shows it: whole, the end
## of it (two words or more), or cut in its middle ("Brick 1×1 … on 1 Side").
func _is_part_name(shown: String) -> bool:
	var plain: String = _plain(shown)
	# The end of a name only with its size or count in it ("1×2 Log"): "Left
	# side", "No studs" and "Right panel" end parts' names and are words too.
	if _plain_names.has(plain) or plain.contains(" ") and _name_ends.has(plain) \
			and RegEx.create_from_string(r"\d").search(plain) != null:
		return true
	if shown.contains(" … "):
		var head: String = _plain(shown.get_slice(" … ", 0))
		var tail: String = _plain(shown.get_slice(" … ", 1))
		for name: String in _plain_names:
			if name.begins_with(head) and name.ends_with(tail):
				return true
	return false


## Whether [param id] is a part's number and [param shown] its name, the end
## of it, or nothing.
func _part_named(id: String, shown: String) -> bool:
	var library: PartLibrary = _main.get("_library")
	if library == null or not library.parts.has(id):
		return false
	if shown.is_empty():
		return true
	var info: PartLibrary.PartInfo = library.parts[id]
	var plain: String = _plain(shown)
	return _is_part_name(shown) or _plain(info.name).ends_with(" " + plain) \
		or _plain(PartWords.english(info.name)).ends_with(" " + plain)


## [param name] as names are compared: lower case, one space between words,
## sizes written one way (1 x 2), without "Minifig", which a figure's lists
## leave off, nor "with", which a tile's short name does ("Plate 1×1 Tooth
## In-line").
func _plain(name: String) -> String:
	var out: String = name.to_lower().replace("×", " x ").replace("minifig ", "")
	var words: PackedStringArray = out.split(" ", false)
	var kept: PackedStringArray = []
	for word: String in words:
		if word != "with":
			kept.append(word)
	return " ".join(kept)
