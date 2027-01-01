## The interface in German, French or Spanish, or in English as it is
## written (Settings, Language), as Mecabricks offers eight and LeoCAD six.
##
## Every word the app puts on screen is written in English, and Godot draws
## a control's words through the translation the TranslationServer holds for
## its locale. So a language is one file, locale/<code>.po, loaded when it is
## chosen and not before: a first visit in English reads none of them, and
## on the web fetches none (each is its own file beside the build, the
## visitor's written in before the engine starts: WebPacks.words). Each
## control's text stays the English it was given and only what is drawn
## changes, so a probe or a browser check reading a label, a menu row or a
## tooltip reads English in any language, and the app's own code still
## compares English.
##
## Kept on this device (ShellPrefs "language"), and applied at the settings'
## first read, before anything is drawn. An address can ask for one, as it
## can for the assistant: brickworks.diy/app?lang=de (a browser hands its
## query to the app as --lang=de), kept as if chosen.
##
## Words made at the moment ("Press Ctrl+S to save “Car”", a tool's tooltip
## with its key after it) are matched as patterns: an entry whose English has
## %s or %d in it takes a number in a %d and words in a %s, and they go into
## the translation's own place for them ("%2$s" names which), each said
## where it is words of the interface (an entry, a part's or a colour's
## name). Where the pattern's own words name its sentence ("opened %s —
## %d bricks", "Press %s to save “%s”."), the line is that sentence, and its
## places take what the code put there, a model's title or a part's name,
## said or as it is. Where they are only connectives (CONNECTIVES: "%s as
## %s", "%d in %s", "by %s", "%s, %s"), they name none, and would take any
## sentence with them in it: "%s as %s" took "… so it was kept as it was: …"
## and drew "… kept als it was …", English with one German word (langpat).
## So such a place takes only what nobody translates, drawn as it is (_holds:
## a name, a key, a code, a handle), else the line is drawn whole in English,
## one language a person can read and a check finds whole; and a place it
## says through another pattern is said only as far as that one's own places
## are ("the %s in %s" took "this file is kept" through "%s kept" and drew
## "Teil (this file is behalten)", langfix). A key after a
## row's words (three spaces or more, then the key) and a tooltip's lines
## are found one by one, and so are a line's parts where " · ", " — ", ". "
## or "; " joins them (the status bar's), or " › " a menu's path (View ›
## Show everything, where the status bar names a command with no key), when
## the whole is in no entry: each part said, or kept as it is, a title's
## ("A small modular corner shop — 797 bricks") where a part said names the
## line, a name's alone where none does. A count is said
## one way (count): the code writes the whole English sentence for one and
## for many, never a noun with an "s" put on, and the file has one entry
## for both, with each form of the language's own (msgid_plural, msgstr[n]),
## chosen by its Plural-Forms rule for the count the line holds: "0 sets" is
## "0 Sets" in German and "0 ensemble" in French, which says one below two.
## A part's
## and a colour's name are said through a glossary of
## LDraw's words (PartWords: "Plaque lisse 1×4 avec rainure", "Gris bleuté
## clair"), whole or not at all; a model's name is in no file, and is
## drawn as it is, as is what an entry's English puts in quotes (“%s”),
## even a model named Car, and a name a person gave (keep_name) in the
## place of an entry with words of its own: "opened Car — 61 bricks" is
## "Car geöffnet — 61 Steine".
class_name Language
extends Node

## The choices, each in its own language, as every program lists them.
const CHOICES: Array = [["en", "English"], ["de", "Deutsch"], ["fr", "Français"],
	["es", "Español"]]

## The languages that keep a row's capital where English lowers it, as the
## keys sheet does a menu row's ("zoom in"): German capitalises its nouns,
## and its lists start with a capital.
const CAPITALISED: Array[String] = ["de"]
## What each language groups a count's thousands with, where the interface's
## English writes 1,575: German and Spanish 1.575, French 1 575. French's is
## a no-break space, not the narrow one its printers use: the interface's
## font has no narrow one, and a browser, with no system font to take it
## from, draws it half a space wide, 1.4 px in the parts bin's 11 px type,
## so "10 850" read "10850" there (languages2, 2026-10-31).
const THOUSANDS: Dictionary = {"de": ".", "fr": "\u00a0", "es": "."}
## The small words a name is joined with, which say nothing of whether words
## are the interface's or a name: LDraw writes only these in lower case in a
## part's name (of 29,740 names: with, x, and, on, to, without, in, for,
## over, of, at; "Hat with Hair in Braid", "Brick 1 x 2 without Bottom
## Tube"), and the units a measure is written in ("12 mm", "3 s").
const NAME_JOINS: Dictionary = {"with": true, "without": true, "and": true, "or": true, "x": true,
	"on": true, "to": true, "in": true, "for": true, "over": true, "of": true, "at": true, "by": true,
	"from": true, "w/": true, "w/o": true, "mm": true, "cm": true, "ms": true, "px": true, "kg": true,
	"min": true}
## The words any English sentence is built with and that name nothing: the
## closed classes (articles and determiners, prepositions, conjunctions,
## pronouns, auxiliaries), never a noun, a verb, an adjective or an adverb
## of the interface's own. A pattern whose own words are all of these, or
## that has none, is a bare connective ("%s as %s", "%d in %s", "by %s", "the
## %s in %s", "%s, then %s", "%s: %s"). Over the interface's 3,536 sentences
## with no place, each matched as if it had no entry, the 49 such patterns
## took one 1,886 times, the 1,340 with a word of their own 244 times, and
## those mostly their own kind ("refused: …", "Ask Claude …") (langpat2): so
## only a bare one holds its places to what nobody translates (_names_none).
const CONNECTIVES: Dictionary = {
	"a": true, "an": true, "the": true, "this": true, "that": true, "these": true, "those": true,
	"its": true, "their": true, "his": true, "her": true, "my": true, "your": true, "our": true,
	"some": true, "any": true, "each": true, "every": true, "no": true, "all": true, "both": true,
	"either": true, "neither": true, "more": true, "most": true, "other": true, "another": true,
	"such": true, "about": true, "above": true, "across": true, "after": true, "against": true,
	"along": true, "among": true, "around": true, "as": true, "at": true, "before": true,
	"behind": true, "below": true, "beside": true, "besides": true, "between": true, "beyond": true,
	"by": true, "down": true, "during": true, "except": true, "for": true, "from": true, "in": true,
	"inside": true, "into": true, "like": true, "near": true, "of": true, "off": true, "on": true,
	"onto": true, "out": true, "outside": true, "over": true, "past": true, "per": true, "since": true,
	"than": true, "through": true, "till": true, "to": true, "toward": true, "towards": true,
	"under": true, "until": true, "up": true, "upon": true, "via": true, "with": true, "within": true,
	"without": true, "x": true, "and": true, "but": true, "or": true, "nor": true, "so": true,
	"yet": true, "if": true, "then": true, "because": true, "while": true, "when": true, "where": true,
	"whether": true, "though": true, "although": true, "unless": true, "once": true, "not": true,
	"it": true, "they": true, "them": true, "he": true, "she": true, "we": true, "you": true, "i": true,
	"me": true, "us": true, "him": true, "what": true, "which": true, "who": true, "whom": true,
	"whose": true, "there": true, "here": true, "is": true, "are": true, "was": true, "were": true,
	"be": true, "been": true, "being": true, "am": true, "has": true, "have": true, "had": true,
	"do": true, "does": true, "did": true, "can": true, "could": true, "will": true, "would": true,
	"shall": true, "should": true, "may": true, "might": true, "must": true}

## The one in use: "en" until another is applied.
static var _code: String = "en"
## Its words, while one other than English is in use.
static var _words: Words = null
## The names people gave, as keep_name has them: read by the words from any
## thread, so made at the class's load and locked at every read.
static var _names: Dictionary = {}
static var _names_lock := Mutex.new()


## The language in use, as its code: "en", "de", "fr" or "es".
static func current() -> String:
	return _code


static func codes() -> Array[String]:
	var out: Array[String] = []
	for choice: Array in CHOICES:
		out.append(str(choice[0]))
	return out


## The settings' first read (ShellPrefs): the language an address asks for,
## kept as the choice, then the choice applied.
static func start() -> void:
	var asked: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--lang="):
			asked = argument.trim_prefix("--lang=").to_lower().left(2)
	if asked in codes():
		ShellPrefs.put("language", asked)
		_tell_site(asked)
		# Out of the address once read, so a reload after another choice in
		# Settings keeps that one.
		if OS.has_feature("web"):
			JavaScriptBridge.eval("""(function () {
				var here = new URL(location.href);
				here.searchParams.delete("lang");
				history.replaceState(history.state, "", here.pathname + here.search + here.hash);
			})()""", true)
	apply(str(ShellPrefs.value("language")))


## Settings, Language: [param code] used from now on, and kept.
static func choose(code: String) -> void:
	ShellPrefs.put("language", code if code in codes() else "en")
	_tell_site(code if code in codes() else "en")
	apply(code)


## In a browser, the site's own choice made the same (web/theme.js keeps it
## as "brickworks.lang"): its pages, and this app's loading page
## (src/boot/shell.html), are then in the language the app is in.
static func _tell_site(code: String) -> void:
	if OS.has_feature("web") and code in codes():
		JavaScriptBridge.eval("try { localStorage.setItem('brickworks.lang', '%s'); } catch (e) {}" % code, true)


## Every word drawn from now on in [param code]'s language; English for a
## code there is no file for.
static func apply(code: String) -> void:
	if not code in codes():
		code = "en"
	if code == _code:
		return
	if _words != null:
		TranslationServer.remove_translation(_words)
		_words = null
	_code = "en"
	if code != "en":
		var path: String = "res://locale/%s.po" % code
		# On the web each language's file comes on its own, the visitor's
		# before the engine starts, another when chosen (WebPacks.words).
		WebPacks.words(code, path)
		var source: Translation = load(path) as Translation
		if source == null:
			push_error("language: no locale/%s.po" % code)
		else:
			_words = Words.new(source)
			_words.locale = code
			_words.capitals = code in CAPITALISED
			_words.thousands = str(THOUSANDS.get(code, ","))
			TranslationServer.add_translation(_words)
			_code = code
			_keep_until_exit()
	TranslationServer.set_locale(_code)


## What [param text] is drawn as in the language in use, or "" when it has no
## translation there (always "" in English): for a check of the words. With
## a [param context], only its entry in that context ("theme", "backdrop").
static func says(text: String, context: String = "") -> String:
	if _words == null:
		return ""
	if not context.is_empty():
		return String(_words._source.get_message(text, context))
	return _words.find(text)


## The words [param text]'s translation keeps in English, as a pattern's
## place or a line it has no entry for: a part's or a model's name, a key,
## or words of the interface the file lacks. For a check of the words.
static func left_in_english(text: String) -> Array:
	var kept: Array = []
	if _words != null:
		_words._find(text, 0, kept)
	return kept


## The English sentence for [param n] of something: [param one] for 1 (and
## -1), [param many] for every other count, 0 and 1.5 among them. Each is a
## whole sentence with the count's place in it ("%d part", "%d parts"; "%s
## step" where the count is written 1,575), filled by the caller; the file
## has one entry for the two (msgid and msgid_plural), so every language
## draws its own form for the count. Never a noun with an "s" put on:
## German, French and Spanish drew the singular for every count, and a
## static check refuses the suffix (tools/plural_check.py).
static func count(n: float, one: String, many: String) -> String:
	return one if is_equal_approx(absf(n), 1.0) else many


## [param names] (apps', people's) in a sentence: [param one], the English
## for a single name, or [param two], for more, its first place taking all
## but the last joined by ", ", its second the last; [param rest] fills the
## places after. Each language says "and" in its entry for [param two] ("%s
## und %s können …", "%s et %s peuvent …"), never an English " and " put
## between the names: German drew "Claude and Claude Code kann …" (reds6's
## picture of Account, langsweep2).
static func named(one: String, two: String, names: PackedStringArray, rest: Array = []) -> String:
	if names.size() <= 1:
		return one % ([("".join(names) if not names.is_empty() else "Claude")] + rest)
	return two % ([", ".join(names.slice(0, names.size() - 1)), names[names.size() - 1]] + rest)


## [param value] with its thousands grouped as the language in use groups
## them (THOUSANDS): "28.548", "28 548". Only for a count drawn beside words
## already said in the language, which no translation passes over again (a
## kind's chip, "Stein  1.234"). A count in an English line is written
## "28,548" (Working.comma) and grouped by the line's translation as it is
## drawn, in whatever language is in use then: said in the language first
## and the count put in after, the parts panel's hint read "Rechercher
## parmi 28,548 pièces" at a French start (reds22).
static func grouped(value: int) -> String:
	return Working.comma(value).replace(",", str(THOUSANDS.get(_code, ",")))


## [param name], a model's or a sub-model's, drawn as it is where an
## entry with words of its own takes it, in every language: a model named
## Car stays Car in "opened %s", though Car is a word of the parts' too.
static func keep_name(name: String) -> void:
	if name.strip_edges().is_empty():
		return
	_names_lock.lock()
	var known: bool = _names.has(name)
	_names[name] = true
	_names_lock.unlock()
	# What was found with it as a word, found again.
	if not known and _words != null:
		_words.forget()


static func _is_kept_name(text: String) -> bool:
	_names_lock.lock()
	var kept: bool = _names.has(text)
	_names_lock.unlock()
	return kept


## Taken out of the TranslationServer as the window closes, while the
## scripts are still there to free it: a translation made by a script and
## left in the server crashes the engine at exit (4.7.2), as a probe's
## lambda left in a static does.
static func _keep_until_exit() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root.has_node("Language"):
		return
	var keeper := Language.new()
	keeper.name = "Language"
	tree.root.add_child.call_deferred(keeper)


func _exit_tree() -> void:
	if Language._words != null:
		TranslationServer.remove_translation(Language._words)
		Language._words = null


## One language's words: its file's, and its patterns.
class Words extends Translation:
	var _source: Translation
	## Whether a row's words lowered keep the translation's capital.
	var capitals: bool = false
	## What it groups a count's thousands with (Language.THOUSANDS).
	var thousands: String = ","
	## A pattern's first word -> its patterns, as [RegEx, translation, how
	## many of its letters are its own, whether it has words of its own,
	## which of its places are in quotes, its own words between its places,
	## which places are counts, whether its own words name no sentence
	## (_names_none), the msgid of its entry where it has a form for each
	## count ("" where not), and which place holds that count]; those that
	## start with what they take, under "". Each first word's made when a
	## line first asks for it (_bucket), from _raw: a start in Spanish asks
	## for 15 of 495, and making all 2,596 patterns at once was most of the
	## 0.3 s the language cost a start before its first screen on this box,
	## several times that on a phone (phonestart).
	var _patterns: Dictionary = {}
	## A first word -> its entries' [English, translation, plural msgid,
	## count's place], in the file's order, for _bucket to make patterns of.
	var _raw: Dictionary = {}
	## Held while _patterns or _interface is made or read: find runs on
	## more than one thread (_lock).
	var _made := Mutex.new()
	## An entry with a form for each count: its msgid, the English for one,
	## -> its msgid_plural, the English for every other count ("%d part" ->
	## "%d parts"). Read from the file: Godot keeps an entry's msgid and its
	## forms, not its msgid_plural, and both English sentences are drawn.
	var _plural_of: Dictionary = {}
	## What each text was found as, "" for nothing: a part's name is asked
	## for every time a list row is drawn.
	var _found: Dictionary = {}
	var _lock := Mutex.new()
	## A thread's find under way -> what _find said of each (depth, line) in
	## it, and what that left in English: a line is asked again and again as
	## its places are tried each way (243 of 316 asks in finding one Spanish
	## tooltip), and the answer is the same each time.
	var _memos: Dictionary = {}
	var _places: RegEx = RegEx.create_from_string(r"%(?:(\d+)\$)?[sd]")
	var _key_after: RegEx = RegEx.create_from_string(r"^(.*?\S)( {3,}\S.*)$")
	var _joins: RegEx = RegEx.create_from_string(r" · | — |\. |; | › ")
	var _letter: RegEx = RegEx.create_from_string(r"\p{L}")
	## What a count's place takes ("%d"), as its pattern does.
	var _count: RegEx = RegEx.create_from_string(r"^-?\d+$")
	## A count the interface groups in English: "1,575", "-12,000".
	var _grouped: RegEx = RegEx.create_from_string(r"^-?\d{1,3}(?:,\d{3})+$")
	## A colour with its finish after it, as the palette names one: "Red,
	## solid", "Trans Red (36), transparent".
	var _finished: RegEx = RegEx.create_from_string("^(.+?)( \\(\\d+\\))?, (%s)$"
		% "|".join(PartLibrary.FINISH_NAMES + ["transparent"]))
	## The interface's own English: every word its entries write in lower
	## case ("kept", "was", "could"), but the small words a name is joined
	## with. A place's words found nowhere with one of these in them are the
	## interface's, with no entry, not a name (_holds). Learned from every
	## entry when _holds first asks (_interface_words), not as the file is
	## read: most lines are found without it.
	var _interface: Dictionary = {}
	var _interface_learned: bool = false
	## A word that is a code, not a word: a digit, or ".", "/", "@", "_", "+",
	## "\\" or "#" inside it ("3023b", "car.ldr", "brickworks.diy/m/x").
	var _code: RegEx = RegEx.create_from_string(r"\d|\S[./@_+\\#]\S")
	## A word, for whether a pattern's own are connectives: "Talk's" one.
	var _word: RegEx = RegEx.create_from_string("\\p{L}[\\p{L}'’]*")

	func _init(source: Translation) -> void:
		_source = source
		_plural_of = _plurals_in(source.resource_path)
		for english: String in source.get_message_list():
			# A place is a "%": an entry with none has no pattern.
			if not "%" in english or _places.search(english) == null:
				continue
			var translated: String = String(source.get_message(english))
			if translated.is_empty():
				continue
			var plural: String = str(_plural_of.get(english, ""))
			# An entry with a form for each count is found by either English
			# sentence. English says its one sentence only of one (Language.count),
			# so that takes the form for one (-1); its other takes the form for
			# the count the line holds.
			_add_pattern(english, translated, english if not plural.is_empty() else "", -1)
			if not plural.is_empty() and _places.search(plural) != null:
				_add_pattern(plural, translated, english, _count_place(english, plural))

	## The patterns under the first word [param first], made the first time
	## a line asks (_raw): the most particular first, "press %s, %s, %s or
	## %s to move it" before "press %s to move it", which would take the
	## four keys as one.
	## Each is what a line is sorted and passed over by (how many letters are
	## its own, whether it has words, the words it begins and ends with),
	## its expression and the rest made when a line first gets past those
	## (_whole).
	func _bucket(first: String) -> Array:
		_made.lock()
		var made: Variant = _patterns.get(first)
		if made == null:
			var patterns: Array = []
			for raw: Array in _raw.get(first, []):
				patterns.append(_pattern(raw[0], raw[1], raw[2], raw[3]))
			patterns.sort_custom(func(a: Array, b: Array) -> bool:
				return int(a[2]) > int(b[2]))
			_patterns[first] = patterns
			made = patterns
		_made.unlock()
		return made

	## [param pattern] (_pattern) with its expression, its places' quotes
	## and counts, its words between them and whether they name a sentence.
	func _whole(pattern: Array) -> Array:
		_made.lock()
		if pattern[0] == null:
			var english: String = pattern[10]
			var expression: String = "^"
			var at: int = 0
			var quoted: Array[bool] = []
			var pieces := PackedStringArray()
			var counts: Array[bool] = []
			for place: RegExMatch in _places.search_all(english):
				pieces.append(english.substr(at, place.get_start() - at))
				expression += _escaped(pieces[-1])
				counts.append(place.get_string().ends_with("d"))
				expression += "(-?\\d+)" if counts[-1] else "(.+?)"
				at = place.get_end()
				quoted.append(english.substr(place.get_start() - 1, 1) == "“"
					and english.substr(at, 1) == "”")
			pieces.append(english.substr(at))
			expression += _escaped(pieces[-1]) + "$"
			pattern[4] = quoted
			pattern[5] = pieces
			pattern[6] = counts
			pattern[7] = _names_none(_places.sub(english, "", true))
			pattern[0] = RegEx.create_from_string(expression)
		_made.unlock()
		return pattern

	## The interface's own English (_interface), learned from every entry
	## the first time it is asked for.
	func _interface_words() -> Dictionary:
		_made.lock()
		if not _interface_learned:
			# Each word once: the same few hundred are in most of its 8,000
			# entries, and each was bared and checked again where it came.
			var all := PackedStringArray()
			for english: String in _source.get_message_list():
				all.append(english)
				var plural: String = str(_plural_of.get(english, ""))
				if not plural.is_empty():
					all.append(plural)
			var seen: Dictionary = {}
			for word: String in " ".join(all).replace("\n", " ").split(" ", false):
				seen[word] = true
			for word: String in seen:
				_learn_word(word)
			_interface_learned = true
		_made.unlock()
		return _interface

	## Which place of [param many] holds the count its forms are for: the one
	## where the English for one and for many first differ, where a number
	## stands for a word ("the other one stays", "the other %d stay"), else the
	## last before it ("page %d's layout on %d later page", "… pages": the
	## second).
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

	## [param english], an entry's English with places in it, as a pattern
	## drawn as [param translated]; [param plural] is the msgid of an entry
	## with a form for each count, whose count is in place [param count_at].
	func _add_pattern(english: String, translated: String, plural: String, count_at: int) -> void:
		# Its first word, where the words before its first place have one.
		var before: String = english.substr(0, _places.search(english).get_start())
		var first: String = before.get_slice(" ", 0) if " " in before else ""
		if not _raw.has(first):
			_raw[first] = []
		(_raw[first] as Array).append([english, translated, plural, count_at])

	## The pattern _add_pattern kept, as _bucket sorts it and _matched passes
	## it over: its expression (0), quotes (4), words between its places (5),
	## counts (6) and whether those words name a sentence (7) come with
	## _whole; 10 is its English, 11 and 12 the words it begins and ends with.
	func _pattern(english: String, translated: String, plural: String, count_at: int) -> Array:
		var places: Array[RegExMatch] = _places.search_all(english)
		var own: String = _places.sub(english, "", true)
		return [null, translated, own.length(), _letter.search(own) != null, null, null, null, null,
			plural, count_at, english, english.substr(0, places[0].get_start()),
			english.substr(places[-1].get_end())]

	## Each entry of the .po at [param path] with a form for each count: its
	## msgid -> its msgid_plural.
	static func _plurals_in(path: String) -> Dictionary:
		var out: Dictionary = {}
		var text: String = FileAccess.get_file_as_string(path) if not path.is_empty() else ""
		if not "\nmsgid_plural " in text:
			return out
		var lines: PackedStringArray = text.split("\n")
		var n: int = 0
		while n < lines.size():
			if not lines[n].begins_with("msgid_plural "):
				n += 1
				continue
			# The msgid above it, over as many lines as it takes.
			var top: int = n - 1
			while top > 0 and lines[top].begins_with("\""):
				top -= 1
			var english: String = ""
			if lines[top].begins_with("msgid "):
				english = _unquoted(lines[top].trim_prefix("msgid "))
				for line: int in range(top + 1, n):
					english += _unquoted(lines[line])
			var plural: String = _unquoted(lines[n].trim_prefix("msgid_plural "))
			n += 1
			while n < lines.size() and lines[n].begins_with("\""):
				plural += _unquoted(lines[n])
				n += 1
			if not english.is_empty():
				out[english] = plural
		return out

	static func _unquoted(quoted: String) -> String:
		var inner: String = quoted.strip_edges()
		return inner.substr(1, inner.length() - 2).c_unescape() if inner.length() >= 2 else ""

	## [param pattern]'s translation for the count among [param values], the
	## English its places took: the form its language's rule (the file's
	## Plural-Forms) gives that count, where its entry has one for each.
	func _form(pattern: Array, values: Array[String]) -> String:
		var plural: String = str(pattern[8])
		var at: int = int(pattern[9])
		if plural.is_empty() or at >= values.size():
			return str(pattern[1])
		var said: String = String(_source.get_plural_message(plural, "",
			1 if at < 0 else _how_many(values[at])))
		return said if not said.is_empty() else str(pattern[1])

	## The count [param value] holds, as a plural rule takes it: "1,575" is
	## 1575, "-1" is 1. A rule counts whole numbers only, and a part of one
	## is many in German and Spanish ("0,5 Umdrehungen") and one below one in
	## French ("0,5 tour"), which a whole 0 gives in each; above one, a whole
	## 2 gives many, as German and Spanish say 1.5 (French's own rule says one
	## up to 2, and its usage is split there).
	static func _how_many(value: String) -> int:
		var digits: String = value.strip_edges().replace(",", "").trim_prefix("+").trim_prefix("-")
		if digits.is_valid_int():
			return digits.to_int()
		if digits.is_valid_float():
			var amount: float = digits.to_float()
			return 0 if amount < 1.0 else ceili(amount)
		return 2

	## One of an entry's words, kept as the interface's own
	## ([member _interface]) where it is in lower case.
	func _learn_word(word: String) -> void:
		word = _bare(word)
		var first: int = word.unicode_at(0) if word.length() > 1 else 0
		if first >= 97 and first <= 122 and not Language.NAME_JOINS.has(word) \
				and _code.search(word) == null:
			_interface[word] = true

	## [param word] without the stops, quotes and brackets around it.
	static func _bare(word: String) -> String:
		return word.lstrip("(“\"'‘[«¿¡").rstrip(".,:;!?…)”\"'’]»")

	## Whether [param english], a pattern's own words or a line's parts said,
	## names no sentence: it has no word, or each is a connective
	## (Language.CONNECTIVES), "as", "in", "the", "by". One word of its own
	## ("opened", "bricks", "Press", "Asks") and only the code's sentence fits
	## around it, so its places hold what the code put there.
	func _names_none(english: String) -> bool:
		for word: RegExMatch in _word.search_all(english):
			if not Language.CONNECTIVES.has(word.get_string().to_lower()):
				return false
		return true

	## Whether [param value], words found nowhere in a bare connective's place
	## or in a line whose parts said name none (_names_none), may stand as it
	## is in a line said in the language: what nobody translates. A name a
	## person gave (Language.keep_name), or words that are a name's, a key's,
	## a count's or a code's: each word capitalised ("Hat with Hair in
	## Braid", "Ctrl+S", "House"), a code ("3023b", "car.ldr"), with no
	## letters, a small word a name is joined with (NAME_JOINS), or a word
	## the interface never writes (a handle, "brickmanbill"). Not when one
	## word is the interface's own English in lower case: "it was: it is in
	## Files, Recovered" has no entry, and is no name, so "%s as %s" taking
	## it would draw the line half in each language.
	func _holds(value: String) -> bool:
		if Language._is_kept_name(value):
			return true
		var interface: Dictionary = _interface_words()
		for word: String in value.replace("\n", " ").split(" ", false):
			if interface.has(_bare(word)):
				return false
		return true

	## Whether each of [param kept], what a find left in English, may stand
	## as it is (_holds).
	func _all_hold(kept: Array) -> bool:
		for words: Variant in kept:
			if not _holds(str(words)):
				return false
		return true

	func _get_message(src_message: StringName, context: StringName) -> StringName:
		# A word with two senses has an entry of its own for the second:
		# "White", a render's backdrop, beside LDraw's colour of that name,
		# which every language keeps (msgctxt "backdrop" in the file,
		# tr("White", "backdrop") where it is drawn); "Train", a theme of
		# sets, beside the interface's word. Found by that entry alone, or
		# drawn as it is: Architecture, a theme that is a name, never takes
		# the interface's Architektur.
		if not String(context).is_empty():
			return _source.get_message(src_message, context)
		return StringName(find(String(src_message)))

	## [param text] in this language, or "" when there is no translation.
	func find(text: String) -> String:
		_lock.lock()
		var known: Variant = _found.get(text)
		_lock.unlock()
		if known != null:
			return known
		# This thread's answers while the line is found (_find); a find inside
		# this one (a part's name said as the line is) keeps its own.
		var thread: int = OS.get_thread_caller_id()
		_lock.lock()
		var outer: Variant = _memos.get(thread)
		_memos[thread] = {}
		_lock.unlock()
		var out: String = _find(text, 0, [])
		_lock.lock()
		if outer == null:
			_memos.erase(thread)
		else:
			_memos[thread] = outer
		if _found.size() > 40000:
			_found.clear()
		_found[text] = out
		_lock.unlock()
		return out

	func forget() -> void:
		_lock.lock()
		_found.clear()
		_lock.unlock()

	## [param text] in this language, or "": what it keeps in English, a
	## place's words or a line, added to [param kept].
	func _find(text: String, depth: int, kept: Array) -> String:
		_lock.lock()
		var memo: Variant = _memos.get(OS.get_thread_caller_id())
		_lock.unlock()
		if memo == null:
			return _find_once(text, depth, kept)
		var key: String = "%d|%s" % [depth, text]
		var had: Variant = (memo as Dictionary).get(key)
		if had != null:
			kept.append_array(had[1])
			return had[0]
		var left: Array = []
		var out: String = _find_once(text, depth, left)
		memo[key] = [out, left]
		kept.append_array(left)
		return out

	## [param text] in this language, as _find says it, worked out: what it
	## says depends on the line and its depth alone, never on what [param
	## kept] holds when asked.
	func _find_once(text: String, depth: int, kept: Array) -> String:
		if text.is_empty() or depth > 5:
			return ""
		var whole: String = String(_source.get_message(text))
		if not whole.is_empty():
			return whole
		# A count in the thousands, alone or in a place ("%s of %s sets"):
		# grouped as this language groups it, wherever it was made.
		if _grouped.search(text) != null:
			return text.replace(",", thousands)
		# Its lines, one by one: a tooltip's words and key, then what it does.
		if "\n" in text:
			var lines: PackedStringArray = text.split("\n")
			var any: bool = false
			for n: int in lines.size():
				var line: String = _find(lines[n], depth + 1, kept)
				if not line.is_empty():
					lines[n] = line
					any = true
				elif _letter.search(lines[n]) != null:
					kept.append(lines[n])
			return "\n".join(lines) if any else ""
		var edges: String = text.strip_edges()
		if edges != text:
			var inner: String = _find(edges, depth + 1, kept)
			return text.replace(edges, inner) if not inner.is_empty() else ""
		# A row's words and its key after them: the words, the key as it is.
		var keyed: RegExMatch = _key_after.search(text)
		if keyed != null:
			var words: String = _find(keyed.get_string(1), depth + 1, kept)
			return words + keyed.get_string(2) if not words.is_empty() else ""
		# A colour with its finish, "Red, solid", said whole or left whole as
		# it is: "Red, opaque" was half of each (languages2, 2026-10-31).
		var finished: RegExMatch = _finished.search(text)
		if finished != null:
			var colour: String = PartWords.colour(finished.get_string(1), locale)
			var finish: String = String(_source.get_message(finished.get_string(3)))
			if colour.is_empty() or finish.is_empty():
				return text
			return "%s%s, %s" % [colour, finished.get_string(2), finish]
		# A part's or a colour's name, said through the glossary as LEGO's
		# own sites say it (PartWords), or left as it is; never a name a
		# person gave.
		if not Language._is_kept_name(text):
			var named: String = PartWords.said(text, locale)
			if not named.is_empty():
				return named
			# LDraw's name of a number it moved ("~Moved to 3023b") is a
			# part's name, said by the glossary or not at all: lowered, it was
			# read as the sentence "moved %s" and drawn "To 3023b verschoben"
			# (reds7).
			if PartWords.MOVED.search(text) != null:
				return ""
		# Then each way below in turn, the first that leaves nothing in
		# English, else the one that leaves the fewest letters in it: "%s
		# parts" takes "outline new parts", which the keys sheet's lowered row
		# says whole, and "copied 1 part — Ctrl-V to paste" is two parts and a
		# key, not "Copied 1 part" raised and found nowhere.
		var fallback: String = ""
		var fallback_kept: Array = []
		var fallback_letters: int = 0
		for way: int in 5:
			var left: Array = []
			var said: String = _way(way, text, depth, left)
			if said.is_empty():
				continue
			if left.is_empty():
				return said
			var letters: int = 0
			for words: String in left:
				letters += _letter.search_all(words).size()
			if fallback.is_empty() or letters < fallback_letters:
				fallback = said
				fallback_kept = left
				fallback_letters = letters
		kept.append_array(fallback_kept)
		return fallback

	## [param text] found the [param way]th way, or "".
	func _way(way: int, text: String, depth: int, kept: Array) -> String:
		match way:
			0:
				return _matched(text, depth, true, kept)
			1:
				# The words a menu row ends with "…" for, said without it
				# (Toolbar).
				var dotted: String = String(_source.get_message(text + "…"))
				return dotted.trim_suffix("…")
			2:
				# A row's words with their first letter lowered (the keys
				# sheet's "zoom in"): the row's translation, lowered too where
				# the language lowers it.
				var first: String = text.left(1)
				if first == first.to_lower() and first == first.to_upper():
					return ""
				if first == first.to_upper():
					# And a sentence with its first letter raised (the status
					# bar's "Nothing to undo", uxaudit4 item 8) where the entry
					# is lowered: found whole or as a pattern, never by this
					# way again (it would raise it back), and raised.
					var lowered: String = first.to_lower() + text.substr(1)
					var found: String = String(_source.get_message(lowered))
					if found.is_empty():
						# Raised by the pattern, as a pattern raises it
						# (_matched): never a name its place kept.
						return _matched(lowered, depth + 1, true, kept, true)
					return found.left(1).to_upper() + found.substr(1)
				var upper: String = first.to_upper() + text.substr(1)
				var raised_kept: Array = []
				var raised: String = _find(upper, depth + 1, raised_kept)
				# Raised, the line's first word of the interface stands as a
				# name's would, capital first: "use in another window" kept
				# "Use" through "%s in %s", and "Opened as read-only: it is in
				# use in another window." was drawn "… ist es in Use in einem
				# anderen Fenster." (trainfix2). What the raise left in English
				# at its start stands only where it would as written.
				for words: Variant in raised_kept:
					var at_start: String = str(words)
					if not at_start.is_empty() and upper.begins_with(at_start) \
							and not _holds(text.left(at_start.length())):
						return ""
				kept.append_array(raised_kept)
				# Lowered back only where it begins with its own words: "opened
				# Car — 61 parts" was "car ouvert — 61 pièces", the model's name
				# lowered with the sentence (reds7, as "Car.png geschrieben").
				if raised.is_empty() or capitals or _begins_with_name(raised, kept):
					return raised
				return raised.left(1).to_lower() + raised.substr(1)
			3:
				# A pattern with no words of its own ("%s %d", "%s, %s"), which
				# would take any text, where nothing more particular has.
				return _matched(text, depth, false, kept)
		return _joined(text, depth, kept)

	## [param text]'s parts, where " · ", " — ", ". ", "; " or " › " joins
	## them, each found, or "" when none is. A part found nowhere is kept as
	## it is, whole, and said in [param kept]: a title beside its count ("A
	## small modular corner shop — 797 bricks"), as a pattern's place is
	## beside its own words. Where the parts said name no sentence, only
	## connectives and counts ("3 of 5 · it was kept as it was"), one found
	## nowhere stands only as a name does (_holds), else the line is not said.
	func _joined(text: String, depth: int, kept: Array) -> String:
		var joins: Array[RegExMatch] = _joins.search_all(text)
		if joins.is_empty():
			return ""
		# A whole entry before a join and what follows it found: a notice's
		# more, "Your work is kept on this device. Sharing, … come back with
		# the connection. · Just now", is its entry and its when, where the
		# parts at every join (". " inside the entry too) were found nowhere
		# (langsweep2).
		# Each join looked for itself: ". " is found first in "connection. ·
		# Just now", and takes the space " · " begins with.
		for between: String in [" · ", " — ", " › ", "; "]:
			var at: int = text.rfind(between)
			while at > 0:
				var before: String = String(_source.get_message(text.substr(0, at)))
				var after_kept: Array = []
				var after: String = _find(text.substr(at + between.length()), depth + 1, after_kept) \
					if not before.is_empty() else ""
				if not after.is_empty() and after_kept.is_empty():
					return before + (String.chr(0xA0) + "; " if between == "; " and locale == "fr" else between) \
						+ after
				at = text.rfind(between, at - 1)
		var out: String = ""
		var at: int = 0
		var any: bool = false
		var named: bool = false
		var left: Array = []
		var unsaid: Array[String] = []
		for n: int in joins.size() + 1:
			var end: int = joins[n].get_start() if n < joins.size() else text.length()
			var part: String = text.substr(at, end - at)
			var said: String = _find(part, depth + 1, left)
			if said.is_empty() and _letter.search(part) != null:
				unsaid.append(part)
				left.append(part)
			elif not said.is_empty() and not _names_none(part):
				named = true
			any = any or not said.is_empty()
			out += said if not said.is_empty() else part
			if n < joins.size():
				var join: String = joins[n].get_string()
				# French puts a space before its semicolon too.
				out += "\u00a0; " if join == "; " and locale == "fr" else join
				at = joins[n].get_end()
		if not any:
			return ""
		if not named:
			for part: String in unsaid:
				if not _holds(part):
					return ""
		kept.append_array(left)
		return out

	## [param text] as one of the patterns, those with words of their own
	## ([param worded]) or those without; [param raised] where [param text]
	## is a sentence's start lowered, to be raised again as it is said.
	func _matched(text: String, depth: int, worded: bool, kept: Array, raised: bool = false) -> String:
		var first: String = text.get_slice(" ", 0)
		var partial: String = ""
		var partial_kept: Array = []
		# The patterns that begin with the line's first word, then those that
		# begin with a place. And between them, a sentence raised at its start
		# ("Undid: moved 1 part") as its lowered entry ("undid: %s"), raised
		# again: before any pattern that begins with a place, which took the
		# whole sentence into its place ("%s part" over "Undid: moved 1") and
		# drew "Rückgängig gemacht: 1 verschoben Teil" (reds5). A line's own
		# head is the longest whole phrase it begins with; what follows it is
		# said inside it.
		var heads: Array = [[first, text, raised]]
		var lowered: String = text.left(1).to_lower() + text.substr(1)
		if worded and lowered != text:
			heads.append([lowered.get_slice(" ", 0), lowered, true])
		heads.append(["", text, raised])
		for head: Array in heads:
			var key: String = head[0]
			var line: String = head[1]
			var raise: bool = head[2]
			# Its expression is anchored: the pattern's words before its first
			# place begin the line and those after its last end it (before a
			# line's last "\n", where "$" matches too). A line that does not is
			# passed over before the expression runs: a line found nowhere was
			# tried against every pattern that begins with a place, 1,029 in
			# Spanish, 10 to 440 ms a line on this box, most of a non-English
			# start's window on a phone (phonestart).
			var plain: bool = not line.ends_with("\n")
			for pattern: Array in _bucket(key):
				if bool(pattern[3]) != worded:
					continue
				if not line.begins_with(str(pattern[11])) or plain and not line.ends_with(str(pattern[12])):
					continue
				var found: RegExMatch = (_whole(pattern)[0] as RegEx).search(line)
				if found == null:
					continue
				var first_way: Array[String] = []
				for n: int in range(1, found.get_group_count() + 1):
					first_way.append(found.get_string(n))
				var ways: Array = [first_way]
				var tried: int = 0
				while tried < ways.size():
					var values: Array[String] = ways[tried]
					var placed: Array = _placed(pattern, values, depth, worded, raise)
					var taken: Array[String] = placed[0]
					var left: Array = placed[1]
					var form: String = _form(pattern, values)
					tried += 1
					# One with no words of its own only where it has words of the
					# interface in it: "Brick 1448", but not a part's name,
					# "Technic Beam 15". A place never takes a line's parts, nor
					# in a bare connective the interface's English found
					# nowhere: "%s as %s" took "kept as it was: it is in
					# Files", and drew "kept als it was: …" (langpat).
					var refused: bool = bool(placed[4])
					if bool(placed[3]) or (not worded and not bool(placed[2])):
						continue
					if not refused:
						# The first that leaves nothing in English, else the first.
						var said: String = _filled(form, taken)
						if raise and not _starts_kept(form, values, taken):
							said = said.left(1).to_upper() + said.substr(1)
						if left.is_empty():
							return said
						if partial.is_empty():
							partial = said
							partial_kept = left
					# Its places split where the line allows another way, a
					# place's words having the pattern's own in them: "with %s
					# and %s" over a part "with Black Suit and Red Tie", "the %s
					# in %s" over "Hat with Hair in Braid" (greenreds). Tried
					# where the first way left English, to a line's own places,
					# or put the interface's English in a place where only a
					# name may stand: "the %s in %s" over "the Hat with Hair in
					# Braid in red" first reads "Braid in red" as the colour.
					if tried == 1 and worded and depth < 2 and (pattern[5] as PackedStringArray).size() > 2:
						for way: Array[String] in _splits(line, pattern[5], pattern[6], 12):
							if way != first_way:
								ways.append(way)
		kept.append_array(partial_kept)
		return partial

	## [param values] in [param pattern]'s places, each found: [taken,
	## what it left in English, whether any was found, whether one took a
	## line's parts, whether one is the interface's English found nowhere in
	## a pattern whose own words name no sentence, which its places hold only
	## as nobody translates them (_holds)]. [param raised]: the line's first
	## letter was lowered to find the pattern (_matched).
	func _placed(pattern: Array, values: Array[String], depth: int, worded: bool,
			raised: bool = false) -> Array:
		var taken: Array[String] = []
		var left: Array = []
		var any: bool = false
		var across: bool = false
		for n: int in values.size():
			var said: String = values[n]
			# What the English quotes is a name, kept as it is: a model's
			# ("saved “Car”"), a file's, the words searched for; and a
			# name a person gave (keep_name), where the entry has words
			# of its own ("opened %s"). One with none ("%s %d") takes
			# the interface's: the parts' Car in "Car 117" is "Auto 117"
			# with a model named Car open.
			if bool((pattern[4] as Array)[n]) or worded and Language._is_kept_name(said):
				taken.append(said)
				continue
			# A place never takes a line's parts: "1 selected — Ctrl-C" is
			# two of them, each found on its own.
			across = across or _joins.search(said) != null
			var inner: Array = []
			var own: String = _find(said, depth + 1, inner)
			left.append_array(inner)
			any = any or not own.is_empty()
			if own.is_empty() and _letter.search(said) != null:
				left.append(said)
				# A title or a part's name in "opened %s — %d parts" is what
				# the code put there; in "%s as %s" it may be any sentence's.
				if bool(pattern[7]) and not _holds(said):
					return [taken, left, any, across, true]
				# Nor where the line's capital was lowered to find the entry
				# ("Opened …" as "opened %s"): what follows a sentence's first
				# word, in lower case and the interface's own English, is the
				# rest of that sentence, not a title (a title, a part's or a
				# model's name, begins with a capital or is a name kept, a
				# file's holds): "Opened as read-only: it is in use in another
				# window." was drawn "As read-only: … geöffnet" (reds7).
				if raised and said.left(1) != said.left(1).to_upper() and not _holds(said):
					return [taken, left, any, across, true]
			# Said through another pattern, a place of a bare connective is said
			# only as far as that pattern's own places are: "the %s in %s" took
			# "this file is kept" through "%s kept", whose "this file is" stayed
			# English, and drew "Teil (this file is behalten)" (langfix). What
			# that pattern left must stand as a name does, as a place here must.
			elif bool(pattern[7]) and not _all_hold(inner):
				return [taken, left, any, across, true]
			taken.append(own if not own.is_empty() else said)
		return [taken, left, any, across, false]

	## Every way [param text] splits into the places between [param pieces]
	## (a pattern's own words, one more than its places; a count's place,
	## [param counts], only digits), in order, at most [param most].
	func _splits(text: String, pieces: PackedStringArray, counts: Array[bool], most: int) -> Array:
		var out: Array = []
		if text.begins_with(pieces[0]):
			_split_from(text, pieces, counts, pieces[0].length(), [], out, most)
		return out

	func _split_from(text: String, pieces: PackedStringArray, counts: Array[bool], at: int,
			values: Array[String], out: Array, most: int) -> void:
		var place: int = values.size()
		var next: String = pieces[place + 1]
		if place + 2 == pieces.size():
			# The last place: all that is left before the pattern's last words.
			var end: int = text.length() - next.length()
			if end > at and text.substr(end) == next and (not counts[place]
					or _count.search(text.substr(at, end - at)) != null):
				var whole: Array[String] = values.duplicate()
				whole.append(text.substr(at, end - at))
				out.append(whole)
			return
		# Two places side by side split anywhere: left to the first way.
		if next.is_empty():
			return
		var end: int = text.find(next, at + 1)
		while end >= 0 and out.size() < most:
			var value: String = text.substr(at, end - at)
			if not counts[place] or _count.search(value) != null:
				var more: Array[String] = values.duplicate()
				more.append(value)
				_split_from(text, pieces, counts, end + next.length(), more, out, most)
			end = text.find(next, end + 1)

	## Whether [param form], filled with [param taken] from the line's
	## [param values], begins with a place that kept its value as it is (a
	## name, a file's, what was quoted): its case is the name's, never raised
	## with the sentence. "Wrote car.png" is "car.png geschrieben", not
	## "Car.png geschrieben", and "Opened my first car" keeps "my first car"
	## (reds7).
	func _starts_kept(form: String, values: Array[String], taken: Array[String]) -> bool:
		var place: RegExMatch = _places.search(form)
		if place == null or place.get_start() != 0:
			return false
		var which: int = int(place.get_string(1)) - 1 if not place.get_string(1).is_empty() else 0
		return which >= 0 and which < values.size() and which < taken.size() and taken[which] == values[which]

	## Whether [param said] begins with a name, a word for word: one a person
	## gave (Language.keep_name) or what its finding [param kept] in English,
	## so its first letter is the name's, not the sentence's.
	func _begins_with_name(said: String, kept: Array) -> bool:
		var names: Array = kept.duplicate()
		Language._names_lock.lock()
		names.append_array(Language._names.keys())
		Language._names_lock.unlock()
		for name: Variant in names:
			var words: String = str(name)
			if words.is_empty() or not said.begins_with(words):
				continue
			var after: String = said.substr(words.length(), 1)
			if after.is_empty() or _letter.search(after) == null:
				return true
		return false

	## [param translated] with what was taken in its places: in order, or
	## where "%2$s" names one.
	func _filled(translated: String, taken: Array[String]) -> String:
		var out: String = ""
		var at: int = 0
		var next: int = 0
		for place: RegExMatch in _places.search_all(translated):
			out += translated.substr(at, place.get_start() - at)
			at = place.get_end()
			var which: int = next
			if not place.get_string(1).is_empty():
				which = int(place.get_string(1)) - 1
			else:
				next += 1
			out += taken[which] if which >= 0 and which < taken.size() else ""
		return out + translated.substr(at)

	static func _escaped(literal: String) -> String:
		var out: String = ""
		for c: String in literal:
			out += ("\\" + c) if c in ".^$*+?()[]{}|\\/" else c
		return out
