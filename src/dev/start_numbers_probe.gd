## The counts the studio draws at a language's start are grouped as that
## language groups them (reds22). Started in German or French, before any
## Settings choice (/app?lang=de is --lang=de), the parts panel's search said
## "Rechercher parmi 28,548 pièces": it said its words in the language first
## and put the count in after, so no translation ever grouped it, and it
## stayed French after another language was chosen. Here, for German and
## French, each in a run of its own started in it:
## - the parts panel's search hint and the line under it draw the whole
##   catalogue's count as the language groups it ("28.548", "28 548"), never
##   "28,548";
## - every kind's chip under More and its tooltip, and every other control's
##   words, hint and tooltip in sight, have no count grouped as English
##   groups it;
## - another language chosen mid-session (Language.apply), the search hint and
##   the line follow it, the count grouped its way.
##
##   godot --headless --path . --script src/dev/start_numbers_probe.gd
##   ... -- --lang=de   one language's run, started in it (the line above runs de and fr)
extends SceneTree

const LANGUAGES: Array[String] = ["de", "fr"]
## Where a run started in one language goes on to mid-session.
const THEN: Dictionary = {"de": "fr", "fr": "de"}

var _failures: int = 0
var _main: Node
## A count grouped as English groups it, alone or in words: "28,548",
## "1,152". Not a decimal ("0,5"), and not inside a longer run of digits.
var _english: RegEx = RegEx.create_from_string(r"(?<![\d.,])\d{1,3}(?:,\d{3})+(?![\d,])")


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _run() -> void:
	var lang: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--lang="):
			lang = argument.trim_prefix("--lang=")
	if lang.is_empty():
		_each_language()
	else:
		await _started_in(lang)
		print("\nstart numbers (%s): %s" % [lang, "passed" if _failures == 0 else "%d FAILED" % _failures])
		quit(1 if _failures > 0 else 0)


## Each language in a Godot of its own, started in it as a page asking for it
## starts (Language.start reads --lang= before anything is drawn).
func _each_language() -> void:
	for lang: String in LANGUAGES:
		print("\n== started in %s" % lang)
		var output: Array = []
		var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), "--script", "res://src/dev/start_numbers_probe.gd",
			"--", "--lang=" + lang], output, true)
		var text: String = "".join(PackedStringArray(output))
		var lines: int = 0
		for line: String in text.split("\n"):
			if line.begins_with("  ok  ") or line.begins_with("  FAIL") or line.begins_with("    "):
				print(line)
				lines += 1
			elif "SCRIPT ERROR" in line or line.begins_with("ERROR"):
				print("    (%s) %s" % [lang, line])
		_check("%s: its run ended passed (exit %d, %d lines read)" % [lang, code, lines],
			code == 0 and "start numbers (%s): passed" % lang in text)
	print("\nstart numbers: %s" % ("passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## [param text] as [param node] draws it: through the language in use where it
## translates its words, else as it is.
func _drawn(node: Node, text: String) -> String:
	return node.atr(text) if node.can_auto_translate() else text


## [param count] as [param lang] groups it.
func _grouped_in(lang: String, count: int) -> String:
	return Working.comma(count).replace(",", str(Language.THOUSANDS.get(lang, ",")))


func _started_in(lang: String) -> void:
	Account.where = "user://probe_session.json"
	Account._clear()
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
	_check("%s: the app started in it (%s)" % [lang, Language.current()], Language.current() == lang)
	var dock: Control = _main.call("parts_dock")
	var search: LineEdit = dock.get("_search")
	var status: Label = dock.get("_status")
	var count: int = 0
	for _n: int in 600:
		count = int(dock.call("catalogue_count"))
		if count > 0 and (dock.get("_items") as Array).size() > 0 and status.text.length() > 0:
			break
		await process_frame
	await _frames(10)
	if not _check("%s: the parts panel has the catalogue (%d parts)" % [lang, count], count >= 1000):
		return
	var whole: String = _grouped_in(lang, count)
	_panel(lang, "at its start", search, status, whole)
	_controls(lang, dock)

	# Another language chosen: the panel's words follow it, its count too.
	var then: String = str(THEN[lang])
	Language.apply(then)
	await _frames(10)
	_check("%s, then %s: the language in use (%s)" % [lang, then, Language.current()], Language.current() == then)
	_panel(then, "chosen after %s" % lang, search, status, _grouped_in(then, count))


## The parts panel's search hint and its line in [param lang], the catalogue's
## [param whole] count in them as [param lang] groups it.
func _panel(lang: String, when: String, search: LineEdit, status: Label, whole: String) -> void:
	var hint: String = _drawn(search, search.placeholder_text)
	_check("%s %s: the parts' search says the whole catalogue's count its way, %s (\"%s\")" % [lang, when,
		whole, hint], whole in hint and _english.search(hint) == null)
	_check("%s %s: the search's words are the language's (\"%s\")" % [lang, when, hint],
		not hint.begins_with("Search"))
	# Every part listed, nothing asked: "10,466 parts · 18,082 more".
	var line: String = _drawn(status, status.text)
	var its_way := RegEx.create_from_string("\\d%s\\d{3}" % str(Language.THOUSANDS[lang]).replace(".", "\\."))
	_check("%s %s: the line under it groups its counts the language's way (\"%s\")" % [lang, when, line],
		its_way.search(line) != null and _english.search(line) == null and not line.contains(" parts"))


## Every control in sight, and every kind's chip under More (made at the
## start, shown when More is pressed): no count in its words, hint or tooltip
## grouped as English groups it.
func _controls(lang: String, dock: Control) -> void:
	var seen: int = 0
	var counted: int = 0
	var wrong: Array[String] = []
	var flow: Node = dock.get("_kinds_flow")
	var thousands := RegEx.create_from_string("\\d{4}|\\d[.,\\x{00a0}]\\d{3}")
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child: Node in node.get_children(true):
			stack.append(child)
		var control := node as Control
		if control == null:
			continue
		var chip: bool = flow != null and flow.is_ancestor_of(control)
		if not chip and not control.is_visible_in_tree():
			continue
		var words: Array[String] = []
		var text: Variant = control.get("text")
		if text is String:
			words.append(_drawn(control, text))
		var hint: Variant = control.get("placeholder_text")
		if hint is String:
			words.append(_drawn(control, hint))
		words.append(_drawn(control, control.tooltip_text))
		for said: String in words:
			if said.strip_edges().is_empty():
				continue
			seen += 1
			if thousands.search(said) != null:
				counted += 1
			if _english.search(said) != null:
				wrong.append("%s: \"%s\"" % [control.name, said.replace("\n", " / ").left(80)])
	var chips: int = flow.get_child_count() if flow != null else 0
	_check("%s: %d words read, %d of %d kinds' chips among them, %d with a count in the thousands" % [lang,
		seen, chips, chips, counted], seen > 50 and chips > 10 and counted > 0)
	_check("%s: no count grouped as English groups it (%d: %s)" % [lang, wrong.size(),
		"; ".join(wrong.slice(0, 6))], wrong.is_empty())
