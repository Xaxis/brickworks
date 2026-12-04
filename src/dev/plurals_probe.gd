## Every counted line is drawn in the form its language's own rule gives its
## count (plurals, 2026-12-04). Lines built from an English "s" ("%d set%s",
## "Kept %s: %d drag%s") drew one form for every count in German, French and
## Spanish; French says one for 0 as well as 1 ("0 pièce"), which an English
## rule never gives.
##
##   godot --headless --path . --script src/dev/plurals_probe.gd -- [--expect=DIR]
##   godot --path . --resolution 390x844 --script src/dev/plurals_probe.gd -- --pictures=DIR
##
## For each entry with a form for each count in DIR/<code>.po (DIR the
## worktree's locale/ unless given, so a tree without them is judged by the
## same lines): its English as the app draws it (one for 1, the other for any
## other count) at 0, 1, 2 and 5, drawn in English, German, French and
## Spanish (Language). Each is the English itself in English, and in each
## language the form that language's rule gives the count, as CLDR has it:
## de and es one for 1 only, fr one for 0 and 1; never English, never the
## other form. With --pictures=DIR (a window): two of the lines at 0, 1, 2
## and 5 in German at 390 x 844, DIR/390x844_de_plurals.png. Exits non-zero
## when a check fails.
extends SceneTree

const LANGUAGES: Array[String] = ["de", "fr", "es"]
const COUNTS: Array[int] = [0, 1, 2, 5]
const WATCHDOG := 900.0
## The lines drawn in the pictures: a part's description (Part tool) and the
## collection's summary, whose counts each take their own form. Before, the
## first was English at every count and the second English at 1.
const PICTURED: Array = [
	["%d Technic hole through it", "%d Technic holes through it"],
	["%s and %s — %s piece in all, kept with your account", "%s and %s — %s pieces in all, kept with your account"],
]

var _failures: int = 0
var _checked: int = 0
var _pictures: String = ""
var _expect: String = "res://locale"
var _label: Label
var _places: RegEx = RegEx.create_from_string("%(?:(\\d+)\\$)?([sd])")


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	_checked += 1
	if not ok:
		print("  FAIL  %s" % what)
		_failures += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--pictures="):
			_pictures = argument.trim_prefix("--pictures=").trim_suffix("/") + "/"
		elif argument.begins_with("--expect="):
			_expect = argument.trim_prefix("--expect=").trim_suffix("/")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("plurals_probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	if not _pictures.is_empty() and DisplayServer.get_name() == "headless":
		print("plurals_probe: --pictures needs a window")
		quit(1)
		return
	_label = Label.new()
	root.add_child(_label)
	Language.keep_name("Tug")
	if not _pictures.is_empty():
		await _pictured()
		quit(1 if _failures else 0)
		return
	var lines: Array = _entries(_expect.path_join("de.po"))
	_check("%s holds entries with a form for each count (%d)" % [_expect, lines.size()], lines.size() > 0)
	Language.apply("en")
	await _frames(2)
	var english_ok: int = 0
	for line: Array in lines:
		for n: int in COUNTS:
			var english: String = _english(line, n)
			if _check("en, %d: \"%s\" drawn as \"%s\"" % [n, english, _drawn(english)], _drawn(english) == english):
				english_ok += 1
	print("  %s  en: %d of %d drawn as written" % ["ok" if english_ok == lines.size() * COUNTS.size() else "--",
		english_ok, lines.size() * COUNTS.size()])
	for code: String in LANGUAGES:
		Language.apply(code)
		await _frames(2)
		var forms: Dictionary = {}
		for entry: Array in _entries(_expect.path_join(code + ".po")):
			forms[entry[0]] = entry[2]
		var right: int = 0
		var english_left: int = 0
		for line: Array in lines:
			var said: Array = forms.get(line[0], [])
			if not _check("%s has \"%s\"" % [code, line[0]], said.size() == 2):
				continue
			for n: int in COUNTS:
				var english: String = _english(line, n)
				var drawn: String = _drawn(english)
				var form: int = _form(code, n)
				var whole: bool = _shape(str(said[form])).search(drawn) != null
				if drawn == english:
					english_left += 1
				# Drawn as its English only where its form says just that
				# ("2 sets" in French): the form's words decide.
				if _check("%s, %d: \"%s\" drawn as \"%s\", not its form %d \"%s\"" % [code, n, english,
						drawn, form, said[form]], whole):
					right += 1
		print("  %s  %s: %d of %d lines in their count's form; %d drawn as their English" % [
			"ok" if right == lines.size() * COUNTS.size() else "--", code, right,
			lines.size() * COUNTS.size(), english_left])
	Language.apply("en")
	print("\nplurals_probe: %d of %d checks pass" % [_checked - _failures, _checked])
	quit(1 if _failures else 0)


## The form [param code]'s rule gives [param n] (CLDR's cardinal "one", the
## first form, and "other"): German and Spanish one for 1, French for 0 and 1.
static func _form(code: String, n: int) -> int:
	if code == "fr":
		return 0 if n <= 1 else 1
	return 0 if n == 1 else 1


## [param line]'s English ([one, many]) as the app draws it at [param n]: one
## for 1 and many for any other count, the count in its place and the rest
## filled with a name and a number.
func _english(line: Array, n: int) -> String:
	var one: String = line[0]
	var many: String = line[1]
	var at: int = _count_place(one, many)
	var said: String = one if n == 1 else many
	var places: Array[RegExMatch] = _places.search_all(said)
	var values: Array = []
	var shift: int = 0 if places.size() == _places.search_all(many).size() else 1
	for i: int in places.size():
		var place_in_many: int = i + (shift if i >= at else 0)
		var digit: bool = places[i].get_string(2) == "d"
		if place_in_many == at:
			values.append(n if digit else str(n))
		else:
			values.append(3 if digit else "Tug")
	return said % values if not values.is_empty() else said


## The place of [param many] that holds the count: the one where the English
## for one and for many first differ, else the last before it (as Words finds
## it, src/ui/language.gd).
func _count_place(one: String, many: String) -> int:
	var differ: int = 0
	while differ < mini(one.length(), many.length()) and one[differ] == many[differ]:
		differ += 1
	var at: int = -1
	for place: RegExMatch in _places.search_all(many):
		if place.get_start() > differ:
			break
		at += 1
	return maxi(at, 0)


## A form's words as a whole line: its places any words, its own exactly.
func _shape(form: String) -> RegEx:
	var expression: String = "^"
	var at: int = 0
	for place: RegExMatch in _places.search_all(form):
		expression += _escaped(form.substr(at, place.get_start() - at)) + "(.+?)"
		at = place.get_end()
	return RegEx.create_from_string(expression + _escaped(form.substr(at)) + "$")


static func _escaped(text: String) -> String:
	var out: String = ""
	for c: String in text:
		out += ("\\" + c) if c in ".^$*+?()[]{}|\\/" else c
	return out


## [param english] as a label draws it in the language in use.
func _drawn(english: String) -> String:
	_label.text = english
	return _label.atr(english)


## The entries of the .po at [param path] with a form for each count:
## [msgid, msgid_plural, [msgstr[0], msgstr[1]]].
static func _entries(path: String) -> Array:
	var out: Array = []
	var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	var entry: Dictionary = {}
	var field: String = ""
	for line: String in lines + PackedStringArray([""]):
		var key: String = ""
		for name: String in ["msgid_plural", "msgstr[0]", "msgstr[1]", "msgid", "msgstr", "msgctxt"]:
			if line.begins_with(name + " "):
				key = name
				break
		if not key.is_empty():
			if key == "msgid" or key == "msgctxt":
				_take(entry, out)
				entry = {}
			field = key
			entry[field] = _unquoted(line.trim_prefix(key + " "))
		elif line.begins_with("\"") and not field.is_empty():
			entry[field] = str(entry[field]) + _unquoted(line)
		elif line.strip_edges().is_empty():
			_take(entry, out)
			entry = {}
			field = ""
	return out


static func _take(entry: Dictionary, out: Array) -> void:
	if entry.has("msgid_plural") and not str(entry.get("msgid", "")).is_empty():
		out.append([entry["msgid"], entry["msgid_plural"], [str(entry.get("msgstr[0]", "")),
			str(entry.get("msgstr[1]", ""))]])


static func _unquoted(quoted: String) -> String:
	var inner: String = quoted.strip_edges()
	return inner.substr(1, inner.length() - 2).c_unescape() if inner.length() >= 2 else ""


func _pictured() -> void:
	DirAccess.make_dir_recursive_absolute(_pictures)
	Language.apply("de")
	# The project's stretch draws a 390 window at a third of its size; a
	# picture to read is drawn at the window's own pixels, as a phone shows it.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(panel)
	var rows := VBoxContainer.new()
	panel.add_child(rows)
	for line: Array in PICTURED:
		for n: int in COUNTS:
			var row := Label.new()
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_theme_font_size_override("font_size", 18)
			row.text = _english(line, n)
			rows.add_child(row)
	await _frames(6)
	for row: Label in rows.get_children():
		_check("de 390: \"%s\" drawn in German" % row.text, row.atr(row.text) != row.text)
		print("  de: %s" % row.atr(row.text))
	var path: String = _pictures + "390x844_de_plurals.png"
	root.get_texture().get_image().save_png(path)
	print("plurals_probe: %s" % path)
	Language.apply("en")
