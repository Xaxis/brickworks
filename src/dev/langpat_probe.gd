## A line no entry says is drawn whole in English, never in two languages
## (langpat, 2026-12-03). "%s as %s" took any sentence with " as " in it, and
## a German notice read "… so it was kept als it was: it is in Files, …".
##
##   godot --path . --resolution 390x844 --script src/dev/langpat_probe.gd -- --pictures=DIR
##   godot --headless --path . --script src/dev/langpat_probe.gd -- --words
##
## In German, French and Spanish (Language):
##   - sentences of the interface's kind with no entry, each with a bare
##     connective's words in it (" as ", " in ", " of ", "by", "on") (UNSAID),
##     are drawn as they are written, whole in English: no pattern takes one
##     and puts its own words in, nor says a bare place through another
##     pattern whose own place stays English (langfix);
##   - the patterns the app uses still take their lines (PATTERNED): a name
##     a person gave ("opened Car — 61 bricks"), a key and a quoted name
##     ("Press Ctrl+S to save “Car”."), a menu's path, a key after a row's
##     words, the status bar's joined parts, a count, a person's handle, a
##     part's name the glossary cannot say, an example's title beside its
##     count (langpat2), Ask's line; each translated, nothing kept in
##     English but its names;
##   - the notice of a last model that could not be opened, as the store
##     words it, is said whole in each.
## With --pictures=DIR (a window): the app at 390 x 844, the notice of a last
## model none of whose parts this build has, made as a start-up makes it
## (ModelStore.restore), drawn in English, German, French and Spanish:
## DIR/390x844_<code>_notice.png, and the notice's words drawn are each
## language's whole. Exits non-zero when a check fails.
extends SceneTree

const LANGUAGES: Array[String] = ["de", "fr", "es"]
const WATCHDOG := 600.0
## Sentences of the interface's kind that no entry says.
const UNSAID: Array[String] = [
	"The model you were working on could not be opened, so it was kept as it was: it is in Files, "
		+ "Recovered, under its own name.",
	"It is kept as it was in the file you opened.",
	"Your part was saved as a copy in the folder you chose.",
	"Three of the parts in this model were made in another program.",
	"The rest of the model stays as you left it.",
	"Some of the colours in this file are not in the library.",
	"This works as a guide only in the browser.",
	"Most of it is in place. The rest could not be found as it was saved.",
	"A copy of it is kept in Files, Recovered, as it was when it stopped.",
	"Opened as read-only: it is in use in another window.",
	"kept as it was",
	"one of them is in the way",
	"saved as a draft in your models",
	"3 in the box, as you left them",
	"none of the bricks of this kind are kept as they were",
	# Other bare connectives ("by %s", "on %s", "the %s in %s"), and a line
	# whose only part said is a count ("%d of %d") beside one with no entry
	# (langpat2).
	"by the time it was saved, the copy was gone",
	"on the left it was kept as it was",
	"the part in this file is kept",
	"3 of 5 · it was kept as it was",
	# A bare connective's place said through another pattern, whose own place
	# stayed English: "the %s in %s" took "wing you made (gone)" through "%s
	# (gone)" and drew "wing you made (weg) (Tower)" (langfix).
	"the wing you made (gone) in Tower",
]
## Lines the app makes that a pattern takes: [English, the names it keeps
## in English, German's words where they are known].
const PATTERNED: Array = [
	["opened Car — 61 parts", ["Car"], "Car geöffnet — 61 Teile"],
	# A height in bricks is Stein, beside a count of parts in Teile (plurals).
	["4 × 2 studs, 1 brick", [], "4 × 2 Noppen, 1 Stein"],
	["8 × 4 studs, 2 bricks tall", [], "8 × 4 Noppen, 2 Steine hoch"],
	["8 × 4 studs, 1 brick tall", [], "8 × 4 Noppen, 1 Stein hoch"],
	["3 levels 2 bricks apart", [], "3 Ebenen, 2 Steine auseinander"],
	["Press Ctrl+S to save “Car”.", ["Ctrl+S", "Car"], ""],
	["View › Show everything", [], "Ansicht › Alles zeigen"],
	["Save   Ctrl+S", [], "Speichern   Ctrl+S"],
	["copied 1 part — Ctrl-V to paste", ["Ctrl-V"], ""],
	["by brickmanbill", ["brickmanbill"], "von brickmanbill"],
	["Place Moved to 3023b", ["Moved to 3023b"], "Moved to 3023b absetzen"],
	["3 of 5", [], "3 von 5"],
	["Step 3 of 12", [], "Schritt 3 von 12"],
	["saved “my first car”", ["my first car"], "„my first car“ gespeichert"],
	["opened my first car", ["my first car"], "my first car geöffnet"],
	["1,575 parts", [], "1.575 Teile"],
	["placed Plate 1 x 2", [], ""],
	["Wrote car.png", ["car.png"], "car.png geschrieben"],
	# A title is what a pattern with words of its own holds, and what a part
	# said beside it names ("%s — %d parts", the examples' list), though its
	# words are the interface's: langpat left these whole in English
	# (langpat2). A model's count is in parts, as LEGO's boxes say: "797
	# Teile" beside its title and after "opened" alike (plurals; it was
	# "Steine" after "opened"), and in English too (uxaudit6 #10).
	["A small modular corner shop — 797 parts", ["A small modular corner shop"],
		"A small modular corner shop — 797 Teile"],
	["A sports car, and its driver — 187 parts", ["A sports car, and its driver"],
		"A sports car, and its driver — 187 Teile"],
	["Orrery of the Sun and eight planets — 502 parts", ["Orrery of the Sun and eight planets"],
		"Orrery of the Sun and eight planets — 502 Teile"],
	["The Brickworks mark — 189 parts", ["The Brickworks mark"], "The Brickworks mark — 189 Teile"],
	["opened A small modular corner shop — 797 parts", ["A small modular corner shop"],
		"A small modular corner shop geöffnet — 797 Teile"],
	# Ask's line: its own words name it, each part in "the %s in %s", a bare
	# one whose places a part's and a colour's names fill (langpat2; parts
	# named with " in " and " and " are studio_words_probe's).
	["Asks in Talk's Help about step 3, with the 2×4 brick in red and the 1×2 plate in blue lit in 3D.",
		[], ""],
	# The twelve lines a worded pattern with an open place at its edge took
	# while they had no entry ("%s again", "Undo %s", "Not saved: %s.",
	# "%s studs", "%s parts", "Wrote %s", "Sign in with %s", "Not asked: %s",
	# "This week's quick build: %s"), drawn half in each language (langpat2's
	# known edge): each is said whole by its own entry now (locale390).
	["The booklet is open in a new tab, 12 steps; the picture behind its pages is missing from the "
		+ "model's file: Page setup… chooses it again", [], ""],
	["Kept \"Wave\": every motion, in order. Name it; Up and Down change the order. Undo takes it out.",
		["\"Wave\""], ""],
	["Not asked: it could not be published just now.", [], ""],
	["Not saved: there are no parts on the baseplate, and “Tower” has 3. Clear the baseplate first if "
		+ "it is meant to be empty.", ["Tower"], ""],
	["The photo you choose is sent to Brickognize (brickognize.com), a third party that identifies "
		+ "LEGO® parts. Under its terms it may keep the photo and use it to train its recognition, and "
		+ "it is for personal, non-commercial use: Pro’s licence for commercial use does not cover "
		+ "it.\n\nNothing is sent until you choose a photo.", [], ""],
	["This week's quick build: Lighthouse. Publish it by 7 December to enter.", ["Lighthouse"], ""],
	["Took \"Hinge 2\" out of it; the motion stays in the model. Undo puts it back.", ["\"Hinge 2\""], ""],
	["a round part is 1 to 16 studs across", [], ""],
	["could not paste: 3 parts did not load — paste again to try again", [], ""],
	["each side is 1 to 32 studs", [], ""],
	["orangecheck did not answer in time. Sign in with orangecheck again.", [], ""],
	["Wrote car.html, 12 steps", ["car.html"], ""],
]
## The notices of a last model that did not open, as ModelStore words them.
const NOTICES: Array = [
	["Your last model, “Tower”, could not be opened: none of the 2 parts in that file are in the "
		+ "library (langpatprobe ×2). It is kept as it was, as “Tower - could not open” in File › Open.",
		["Tower", "langpatprobe ×2", "Tower - could not open"]],
	["Your last model, “Tower”, could not be opened: none of its 3 parts came back. It could not be "
		+ "copied anywhere, so it is left as it was and this window keeps nothing until it is reloaded.",
		["Tower"]],
	["Your last model, “Tower”, could not be opened: that is not an LDraw file. It could not be "
		+ "copied anywhere, so it is left as it was and this tab keeps nothing until it is reloaded.",
		["Tower"]],
	["“Tower” could not be copied: there are no parts in that file. Nothing was saved.", ["Tower"]],
]
## The five longest German lines locale390 gave the status bar, with values
## in their places, pictured on the bar in English and German
## (DIR/<size>_<code>_bar<N>.png): a German line runs a third longer, and the
## bar is one line.
const BAR_LINES: Array[String] = [
	"its axle is square to this one's, and gears like these mesh only on parallel axles: at right "
		+ "angles it takes two bevels, a crown and a spur, or two knob wheels",
	"“Tower” was saved elsewhere after it was deleted here: kept in File › Open",
	"unlock it with the lock on its row in Build › Motions… (New motion lists every joint), or "
		+ "pose_model {\"joint\": …, \"lock\": false}",
	"“Tower” was deleted elsewhere after it was changed here: this one is kept",
	"“Tower” was saved elsewhere too: this one is kept as “Tower 2” in File › Open",
]
## A model whose parts no build has, as a start-up finds it in the autosave.
const UNOPENED := "0 Tower\n0 Name: Tower.ldr\n0 Author: Brickworks\n" \
	+ "1 4 0 0 0 1 0 0 0 1 0 0 0 1 langpatprobe.dat\n1 4 0 -24 0 1 0 0 0 1 0 0 0 1 langpatprobe.dat\n"

var _failures: int = 0
var _pictures: String = ""
var _label: Label


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--pictures="):
			_pictures = argument.trim_prefix("--pictures=").trim_suffix("/") + "/"
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("langpat_probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	if not _pictures.is_empty() and DisplayServer.get_name() == "headless":
		print("langpat_probe: --pictures needs a window")
		quit(1)
		return
	_label = Label.new()
	root.add_child(_label)
	Language.keep_name("Car")
	Language.keep_name("my first car")
	Language.keep_name("Tower")
	for code: String in LANGUAGES:
		var began: int = Time.get_ticks_usec()
		Language.apply(code)
		print("\n%s (its words made in %.1f ms)" % [code, (Time.get_ticks_usec() - began) / 1000.0])
		await _frames(2)
		_unsaid(code)
		_patterned(code)
		_notices(code)
		_builder_lines(code)
	Language.apply("en")
	_label.queue_free()
	if not _pictures.is_empty():
		await _pictured()
	print("\nlangpat_probe: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	quit(1 if _failures else 0)


## [param english] as a label draws it in the language in use.
func _drawn(english: String) -> String:
	_label.text = english
	return _label.atr(english)


func _unsaid(code: String) -> void:
	var whole: int = 0
	for english: String in UNSAID:
		var entry: String = String(Language._words._source.get_message(english))
		var drawn: String = _drawn(english)
		if not entry.is_empty():
			_check("%s: \"%s\" has an entry of its own, so it says nothing here" % [code, english], false)
			continue
		if _check("%s: \"%s\" drawn whole in English (%s)" % [code, english.left(60),
				"so" if drawn == english else "drawn \"%s\"" % drawn], drawn == english):
			whole += 1
	print("    %d of %d sentences with no entry drawn whole in English, none in two languages"
		% [whole, UNSAID.size()])


func _patterned(code: String) -> void:
	for case: Array in PATTERNED:
		var english: String = case[0]
		var names: Array = case[1]
		var drawn: String = _drawn(english)
		var kept: Array = Language.left_in_english(english)
		var stray: Array = kept.filter(func(words: Variant) -> bool: return not names.has(words))
		var named: bool = names.all(func(name: Variant) -> bool: return str(name) in drawn)
		var wanted: String = case[2] if code == "de" else ""
		_check("%s: \"%s\" -> \"%s\": said, keeping only its names in English%s" % [code, english, drawn,
			"" if stray.is_empty() else " (also kept: %s)" % ", ".join(stray)],
			drawn != english and not Language.says(english).is_empty() and stray.is_empty() and named
			and (wanted.is_empty() or drawn == wanted))


func _notices(code: String) -> void:
	for notice: Array in NOTICES:
		var english: String = notice[0]
		var names: Array = notice[1]
		var drawn: String = _drawn(english)
		var stray: Array = Language.left_in_english(english).filter(func(words: Variant) -> bool:
			return not names.has(words))
		_check("%s: the notice \"%s…\" said whole (%s)" % [code, english.left(48), drawn],
			drawn != english and stray.is_empty()
			and names.all(func(name: Variant) -> bool: return str(name) in drawn))


## The builder's words for a step, every one with a place ("moved %s",
## "turned %s", "tipped %s over"), read from its source so that a new one is
## read too, its place a count of parts as Builder says one (1 and 3) and a
## part's name; each said alone, and as an undo and a redo say it on the
## status line (EditVerbs, "Undid: %s", "Redid: %s"): said whole, nothing
## left in English, and holding the words said alone, so a count stays with
## its noun. "%s part" took "Undid: moved 1" into its place and drew
## "Rückgängig gemacht: 1 verschoben Teil" (reds5).
const BUILDER_SOURCE := "res://src/assembly/builder.gd"


func _builder_lines(code: String) -> void:
	var source: String = FileAccess.get_file_as_string(BUILDER_SOURCE)
	var templates: PackedStringArray = []
	for found: RegExMatch in RegEx.create_from_string("\"([a-z][a-z ]* %s(?: [a-z ]+)?)\"").search_all(source):
		if not templates.has(found.get_string(1)):
			templates.append(found.get_string(1))
	var wrong: PackedStringArray = []
	var read: int = 0
	for template: String in templates:
		for filler: String in [Builder._many(1), Builder._many(3), "Plate 1×2"]:
			var words: String = template % filler
			var alone: String = Language.says(words)
			read += 1
			if alone.is_empty() or not Language.left_in_english(words).is_empty():
				wrong.append("\"%s\" alone: \"%s\" (kept %s)" % [words, alone, str(Language.left_in_english(words))])
				continue
			for line: String in ["Undid: %s" % words, "Redid: %s" % words]:
				var drawn: String = _drawn(line)
				if drawn == line or not Language.left_in_english(line).is_empty() or not drawn.contains(alone):
					wrong.append("\"%s\" -> \"%s\" (alone \"%s\")" % [line, drawn, alone])
	_check("%s: the builder's %d lines with a place (%d read, each alone, undone and redone) said whole, a count beside its noun%s"
		% [code, templates.size(), read, "" if wrong.is_empty() else ":\n      " + "\n      ".join(_most(wrong))],
		templates.size() >= 15 and wrong.is_empty())


func _most(lines: PackedStringArray) -> PackedStringArray:
	if lines.size() <= 12:
		return lines
	var out: PackedStringArray = lines.slice(0, 12)
	out.append("and %d more" % (lines.size() - 12))
	return out


## The app at the window's size, the notice of a last model that did not
## open made as a start-up makes it, pictured in each language.
func _pictured() -> void:
	Account.where = "user://probe_session.json"
	Account._clear()
	ShellPrefs.put("first_build", "skipped")
	ShellPrefs.put("assistant_offered", true)
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	for _n: int in 1800:
		await process_frame
		if bool(main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	var store: ModelStore = main.get("_store")
	var notice: RestoreNotice = main.get("_restore_notice")
	if not _check("the app came up, with its notice", store != null and notice != null):
		return
	# Start-up as Main plays it (unrestored_probe): the working model, none
	# of whose parts come back, kept; then the sample in its place.
	store.keeps = true
	var autosave: String = ModelStore.autosave()
	DirAccess.make_dir_recursive_absolute(autosave.get_base_dir())
	var file: FileAccess = FileAccess.open(autosave, FileAccess.WRITE)
	file.store_string(UNOPENED)
	file.close()
	if store.restore() == 0:
		main.call("_open", main.get_script().get_script_constant_map()["SAMPLE_MODEL"])
	store.keeps = false
	await _frames(30)
	var english: String = store.unrestored
	print("\nthe notice: %s" % english)
	_check("the store kept the model and said so (%s)" % english.left(60),
		english.begins_with("Your last model, “Tower”, could not be opened: ") and notice.visible)
	var folder: String = ProjectSettings.globalize_path(_pictures) if _pictures.begins_with("res://") \
		or _pictures.begins_with("user://") else _pictures
	DirAccess.make_dir_recursive_absolute(folder)
	var window: Vector2i = DisplayServer.window_get_size()
	var words: Label = notice.get("_words")
	for code: String in ["en"] + LANGUAGES:
		Language.apply(code)
		await _frames(20)
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		var path: String = "%s%dx%d_%s_notice.png" % [folder, window.x, window.y, code]
		image.save_png(path)
		var drawn: String = words.atr(words.text)
		var said: String = Language.says(english)
		print("  %s: %s\n      %s" % [code, drawn, path])
		if code != "en":
			_check("%s: the notice drawn whole in the language, as it is said" % code,
				drawn == said and drawn != english and not said.is_empty())
	notice.visible = false
	var bar: Node = main.get("_bar")
	for code: String in ["en", "de"]:
		Language.apply(code)
		for n: int in BAR_LINES.size():
			bar.call("say", BAR_LINES[n])
			await _frames(20)
			await RenderingServer.frame_post_draw
			var path: String = "%s%dx%d_%s_bar%d.png" % [folder, window.x, window.y, code, n + 1]
			root.get_texture().get_image().save_png(path)
			print("  %s bar %d: %s\n      %s" % [code, n + 1, Language.says(BAR_LINES[n]), path])
	Language.apply("en")
