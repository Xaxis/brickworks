## Our own scored designs, found by what they are: the designer's memory.
##
## The design bench (tools/bench, docs/DESIGN_SCORES.md) has a calibrated
## judge score each design it makes, with a line of reason a dimension.
## tools/design_memory.py keeps every scored design in
## assets/knowledge/designs.json.gz: its subject and brief, its scores, the
## judge's reasons, how it was built and a small picture of it. A designer
## starting a subject is handed what the best design of the nearest one
## did and what the judge faulted in it, so it starts past those faults
## rather than at them.
##
## Search is the real-set index's (src/ai/real_snippets.gd): BM25 over
## the weighted words tools/design_memory.py wrote, stemmed by the same
## words(), and a word naming a subject also asks for its kinds (an eagle
## for birds and animals, a store for houses). A design is near only if
## the query shares a word of its title or a kind of subject with it, so
## a revision ("make it two studs taller") is handed nothing; designs
## whose subject the query names come first, then designs of its kind.
##
## The bench's subjects are its test set. A batch designing one passes
## --held-out=<its id>, and that subject's designs are never found while
## it runs: memory may teach the designer about other subjects, never hand
## it the answer for the one being scored. A person's subject is new, and
## for them nothing is held out.
##
## Like the real-set index, the web build does not carry it in the pack;
## ensure() fetches it from beside the build (knowledge/).
class_name DesignMemory
extends RefCounted

const INDEX := "res://assets/knowledge/designs.json.gz"
const K1 := 1.2
const B := 0.75
## A word naming a subject asks for its kinds at this weight.
const KIND_WEIGHT := 0.5
## The judge's dimensions a picture is scored on, weakest across the suite
## first, which is the order a tie between faults is told in.
const VISUAL := ["technique", "surface", "creativity", "colour", "likeness"]
## Subjects told below the nearest.
const ALSO := 2
## A reason said in at most this many characters.
const SAID := 240

static var _document: Dictionary = {}
static var _tried: bool = false
static var _fetching: bool = false
## Stemmed word -> the kinds of subject it names.
static var _kinds_of: Dictionary = {}
static var _held_out: PackedStringArray = PackedStringArray()
static var _held_read: bool = false
static var _held_names: PackedStringArray = PackedStringArray()
## The words of each held name (RealSnippets.words), as they are compared.
static var _held_words: Array = []
static var _names_read: bool = false


static func document() -> Dictionary:
	if not _tried and (not OS.has_feature("web") or FileAccess.file_exists(INDEX)):
		_tried = true
		_take(RealSnippets.read(INDEX))
	return _document


## The index, wherever this build keeps it. True when there is one. Awaited.
static func ensure(host: Node) -> bool:
	if not _tried and OS.has_feature("web") and not FileAccess.file_exists(INDEX):
		while _fetching:
			await host.get_tree().process_frame
		if not _tried:
			_fetching = true
			_take(RealSnippets.parse(await RealSnippets.fetch(host, INDEX.get_file())))
			_tried = true
			_fetching = false
	return not document().get("entries", []).is_empty()


static func _take(read_in: Dictionary) -> void:
	_document = read_in
	_kinds_of.clear()
	var subjects: Dictionary = _document.get("subjects", {})
	for kind: String in subjects:
		for word: Variant in [kind] + (subjects[kind] as Array):
			for said: String in RealSnippets.words(str(word)):
				if not _kinds_of.has(said):
					_kinds_of[said] = []
				if not (_kinds_of[said] as Array).has(kind):
					(_kinds_of[said] as Array).append(kind)
	var held: PackedStringArray = held_out()
	if not held.is_empty():
		var hidden: int = 0
		for raw: Variant in _document.get("entries", []):
			if held.has(str((raw as Dictionary)["subject"])):
				hidden += 1
		# In the run's log, so a batch shows the flag took.
		print("design memory: holding out %s (%d designs)" % [", ".join(held), hidden])


## The subjects under test, from --held-out=a,b on the command line. Never
## in a browser, where the arguments are the address's query (shell.html):
## a link with ?held-out= made the person's tab a bench's, whose save takes
## parts off (savereview2 G1). realset starts desktop builds.
static func held_out() -> PackedStringArray:
	if not _held_read:
		_held_read = true
		_held_out = held_out_of(bench_arguments(OS.get_cmdline_user_args(), OS.has_feature("web")))
	return _held_out


## The command line's arguments a bench may set: none in a browser
## ([param web]).
static func bench_arguments(arguments: PackedStringArray, web: bool) -> PackedStringArray:
	return PackedStringArray() if web else arguments


static func held_out_of(arguments: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for argument: String in arguments:
		if argument.begins_with("--held-out="):
			for id: String in argument.trim_prefix("--held-out=").split(",", false):
				out.append(id.strip_edges())
	return out


## Hold out these subjects instead, as the flag would. For probes.
static func hold_out(subjects: PackedStringArray) -> void:
	_held_read = true
	_held_out = subjects


## The names of the real sets under test, from --held-out-name=<a set's
## name>, a flag each. A set of the same name under another number is the
## same answer: 21004-1 is the Solomon R. Guggenheim Museum as much as
## 21035-1 is.
static func held_names() -> PackedStringArray:
	if not _names_read:
		_names_read = true
		for argument: String in bench_arguments(OS.get_cmdline_user_args(), OS.has_feature("web")):
			if argument.begins_with("--held-out-name="):
				hold_name(argument.trim_prefix("--held-out-name="))
	return _held_names


## Hold out a set's name too, as the flag would. For probes.
static func hold_name(name: String) -> void:
	_names_read = true
	var said: PackedStringArray = RealSnippets.words(name)
	if not said.is_empty():
		_held_names.append(name.strip_edges())
		_held_words.append(said)


## Whether this run holds anything out, by number or by name: a bench's run,
## never a person's.
static func holding() -> bool:
	return not (held_out().is_empty() and held_names().is_empty())


## Whether a real set is under test, by its number (7242-1, or 7242 as a
## technique cites it) or its name: its facts stay out of every path that
## hands a session a real set's (src/dev/holdout_probe.gd). A name is held
## when its words are all a held name's, or a held name's all its: City
## Street Sweeper and Street Sweeper, Guggenheim Museum and Solomon R.
## Guggenheim Museum.
static func holds(number: String, name: String = "") -> bool:
	var base: String = number.strip_edges().get_slice("-", 0)
	if not base.is_empty():
		for id: String in held_out():
			if id.get_slice("-", 0) == base:
				return true
	if held_names().is_empty():
		return false
	var said: PackedStringArray = RealSnippets.words(name)
	if said.is_empty():
		return false
	for held: PackedStringArray in _held_words:
		if Array(said).all(func(word: String) -> bool: return held.has(word)) \
				or Array(held).all(func(word: String) -> bool: return said.has(word)):
			return true
	return false


## A keyword that names a set, as LDraw writes them: "Set 42107", "set 70127-1".
static var SET_KEYWORD := RegEx.create_from_string("(?i)^set\\s+([0-9]{3,7})(?:-[0-9]+)?$")

## Every set's number and name (tools/set_catalog.py): which numbers a held
## name holds ([method _named_set]).
const SET_CATALOG := "res://assets/generated/set_catalog.json"
static var _named_numbers: Dictionary = {}
static var _named_for: int = -1


## Whether [param info] is a piece of a real set under test: its LDraw keywords
## name a held set, by its number ("Set 42107" on 67144, the Panigale's own
## windscreen) or as another set of a held name ([method _named_set]), or are
## the whole of a held name ("Solomon R. Guggenheim Museum" on 6636p03, 21004-1's
## name tile, when 21035-1 is held by its name). search_parts handed 67144 to
## four of round fifty-one's 42107-1 sessions and 15068p01, the wolf armour
## printed for 70127-1, to two, one of which built it in. Every path that
## offers a session parts leaves these out while a set is under test; a part
## only named like a held set ("Forklift" for Heavy Duty Forklift) stays. A
## person's app holds nothing out.
static func holds_part(info: PartLibrary.PartInfo) -> bool:
	if info == null or info.keywords.is_empty() or not holding():
		return false
	for keyword: String in info.keywords:
		var named: RegExMatch = SET_KEYWORD.search(keyword.strip_edges())
		if named != null:
			if holds(named.get_string(1)) or _named_set(named.get_string(1)):
				return true
		elif _is_a_held_name(keyword):
			return true
	return false


## Whether [param number] (a set's, without its -1) is another set of a held
## name, as [method holds] reads a name: 1470 and 690 are Shell Stations as
## much as 40195 is, and "Set 1470" on 973p60, the 1971 Shell torso, put it in
## round fifty-one's 40195-1 sessions' searches and figures (design52's replay
## of their calls). From every set's catalogue, read once a held name is first
## asked about. A number two sets share (604-1 Shell Service Car, 604-2
## Excavator) is held for either.
static func _named_set(number: String) -> bool:
	var names: PackedStringArray = held_names()
	if names.is_empty():
		return false
	if _named_for != names.size():
		var numbers: Dictionary = {}
		if FileAccess.file_exists(SET_CATALOG):
			var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(SET_CATALOG))
			if read is Dictionary:
				for row: Variant in (read as Dictionary).get("sets", []):
					if row is Array and (row as Array).size() >= 2 \
							and holds("", str((row as Array)[1])):
						numbers[str((row as Array)[0]).get_slice("-", 0)] = true
		_named_numbers = numbers
		_named_for = names.size()
	return _named_numbers.has(number)


## Whether [param said] is a held name word for word: not a word more or less,
## and two words at least. A one-word name says too little alone: "Robin" is
## the keyword of every Robin figure's torso, and 41587-1 is a BrickHeadz.
static func _is_a_held_name(said: String) -> bool:
	held_names()
	var words: PackedStringArray = RealSnippets.words(said)
	if words.size() < 2:
		return false
	for held: PackedStringArray in _held_words:
		if held.size() == words.size() and Array(words).all(
				func(word: String) -> bool: return held.has(word)):
			return true
	return false


## The query's words and their weights: each word, and the kinds of
## subject a word names at KIND_WEIGHT.
static func query_words(query: String) -> Dictionary:
	document()
	var out: Dictionary = {}
	for word: String in RealSnippets.words(query):
		out[word] = maxf(float(out.get(word, 0.0)), 1.0)
		for kind: Variant in _kinds_of.get(word, []):
			out[str(kind)] = maxf(float(out.get(str(kind), 0.0)), KIND_WEIGHT)
	return out


## The designs near a query, as [score, entry] pairs, best first, none of
## a held-out subject's.
static func search(query: String, limit: int = 8) -> Array:
	var doc: Dictionary = document()
	var idf: Dictionary = doc.get("idf", {})
	var average: float = maxf(float(doc.get("average", 1.0)), 0.001)
	var asked: Dictionary = query_words(query)
	var named: Dictionary = {}
	var kinds: Dictionary = {}
	for word: String in RealSnippets.words(query):
		named[word] = true
		for kind: Variant in _kinds_of.get(word, []):
			kinds[str(kind)] = true
	var held: PackedStringArray = held_out()
	var scored: Array = []
	for raw: Variant in doc.get("entries", []):
		var entry: Dictionary = raw
		if held.has(str(entry["subject"])):
			continue
		var direct: bool = (entry["named"] as Array).any(
			func(word: Variant) -> bool: return named.has(str(word)))
		var of_kind: bool = (entry["kinds"] as Array).any(
			func(kind: Variant) -> bool: return kinds.has(str(kind)))
		if not direct and not of_kind:
			continue
		# Named and of the kind asked for first; then of the kind; then a
		# word of its title alone ("speed" in a speed boat is no Porsche).
		var tier: int = 2 if direct and (of_kind or kinds.is_empty()) else 1 if of_kind else 0
		var terms: Dictionary = entry["t"]
		var score: float = 0.0
		for word: String in asked:
			var tf: float = float(terms.get(word, 0.0))
			if tf > 0.0:
				score += float(asked[word]) * float(idf.get(word, 0.0)) * tf * (K1 + 1.0) / (
					tf + K1 * (1.0 - B + B * float(entry["n"]) / average))
		scored.append([tier, snappedf(score, 0.000001), entry])
	scored.sort_custom(func(one: Array, other: Array) -> bool:
		if one[0] != other[0]:
			return one[0] > other[0]
		if one[1] != other[1]:
			return one[1] > other[1]
		return str(one[2]["id"]) < str(other[2]["id"]))
	var out: Array = []
	for row: Array in scored.slice(0, limit):
		out.append([row[1], row[2]])
	return out


## The subjects near a query, nearest first, each as its designs best
## first by the judge's visual mean.
static func near(query: String) -> Array:
	var order: PackedStringArray = PackedStringArray()
	for pair: Variant in search(query, 64):
		var subject: String = str((pair as Array)[1]["subject"])
		if not order.has(subject):
			order.append(subject)
	var out: Array = []
	for subject: String in order:
		var designs: Array = (document().get("entries", []) as Array).filter(
			func(entry: Variant) -> bool: return str((entry as Dictionary)["subject"]) == subject)
		designs.sort_custom(func(one: Dictionary, other: Dictionary) -> bool:
			if float(one["visual"]) != float(other["visual"]):
				return float(one["visual"]) > float(other["visual"])
			return str(one["id"]) > str(other["id"]))
		out.append(designs)
	return out


## What a designer starting [param query] is handed: the best design of the
## nearest subject — its scores, how it was built, the judge's faults to
## avoid and what it did best — a line for the next ALSO subjects, and,
## with [param picture], a picture of that best design. Content blocks; none
## when nothing is near. The app's own loop takes the words only: its first
## message's pictures are the reference, which a picture of our design must
## not be read as (src/dev/reference_probe.gd).
static func recall(query: String, picture: bool = true) -> Array:
	var subjects: Array = near(query)
	if subjects.is_empty():
		return []
	var designs: Array = subjects[0]
	var best: Dictionary = designs[0]
	var scores: Dictionary = best["scores"]
	var lines := PackedStringArray()
	lines.append("FROM OUR OWN SCORED DESIGNS. The design bench's judge scored "
		+ "designs made here 1-10 (%s). " % str(document().get("anchors", ""))
		+ "Start past them: keep what worked, and design out every fault "
		+ "below before you build.")
	lines.append("")
	var said_scores := PackedStringArray()
	for dimension: String in ["likeness", "surface", "colour", "technique", "creativity"]:
		said_scores.append("%s %d" % [dimension, int(scores[dimension])])
	lines.append("Nearest: %s. The best of %d design%s: %s (%d parts)." % [
		best["title"], designs.size(), "" if designs.size() == 1 else "s",
		", ".join(said_scores), int(best["parts"])])
	if not str(best.get("built", "")).is_empty():
		var shaped := PackedStringArray()
		for pair: Variant in best.get("shaped", []):
			shaped.append("%s x%d" % [(pair as Array)[0], int((pair as Array)[1])])
		lines.append("  Built with: %s (real sets since 2010: about a third plain)%s." % [
			best["built"], "" if shaped.is_empty() else "; most-used shaped parts " + ", ".join(shaped)])
	var process: Dictionary = best.get("process", {})
	var did := PackedStringArray()
	for pair: Array in [["features", "features worked"], ["laid", "real-set pieces laid"],
			["techniques", "worked techniques read"]]:
		var listed: Array = process.get(pair[0], [])
		if not listed.is_empty():
			did.append("%s: %s" % [pair[1], ", ".join(PackedStringArray(listed.slice(0, 6)))])
	if not did.is_empty():
		lines.append("  " + "; ".join(did) + ".")
	lines.append("  What the judge faulted, to design out:")
	for dimension: String in _faults(best):
		lines.append("  - %s %d: %s" % [dimension, int(scores[dimension]),
			_cut(str(best["reasons"][dimension]))])
	var strongest: String = _strongest(best)
	lines.append("  Its best, %s %d: %s" % [strongest, int(scores[strongest]),
		_cut(str(best["reasons"][strongest]))])
	for designs_of: Variant in subjects.slice(1, 1 + ALSO):
		var other: Dictionary = (designs_of as Array)[0]
		var weakest: String = _faults(other)[0]
		lines.append("Also near: %s, %s %d: %s" % [other["title"], weakest,
			int(other["scores"][weakest]), _cut(str(other["reasons"][weakest]), 160)])
	var blocks: Array = [{"type": "text", "text": "\n".join(lines)}]
	var thumb: String = str(best.get("thumb", ""))
	if picture and not thumb.is_empty():
		blocks.append({"type": "text", "text": "The picture is that best %s, scored %.1f "
			% [str(best["title"]).trim_prefix("a ").trim_prefix("an "), float(best["visual"])]
			+ "on the five: build better than it."})
		blocks.append({"type": "image", "source": {"type": "base64",
			"media_type": "image/jpeg", "data": thumb}})
	return blocks


## The text of recall(), for a caller that takes words only.
static func recall_text(query: String) -> String:
	var said := PackedStringArray()
	for block: Variant in recall(query, false):
		said.append(str((block as Dictionary)["text"]))
	return "\n".join(said)


## Its three weakest visual dimensions, and buildability when the build
## check faulted it (6 or less) and was the fixed check, weakest first.
static func _faults(entry: Dictionary) -> Array:
	var scores: Dictionary = entry["scores"]
	var order: Array = VISUAL.duplicate()
	order.sort_custom(func(one: String, other: String) -> bool:
		if int(scores[one]) != int(scores[other]):
			return int(scores[one]) < int(scores[other])
		return VISUAL.find(one) < VISUAL.find(other))
	var out: Array = order.slice(0, 3)
	if int(scores.get("buildability", 10)) <= 6 and bool(entry.get("build_told", true)):
		out.append("buildability")
	return out


static func _strongest(entry: Dictionary) -> String:
	var scores: Dictionary = entry["scores"]
	var best: String = VISUAL[0]
	for dimension: String in VISUAL:
		if int(scores[dimension]) > int(scores[best]):
			best = dimension
	return best


static func _cut(text: String, most: int = SAID) -> String:
	text = text.strip_edges()
	if text.length() <= most:
		return text
	var at: int = text.rfind(" ", most - 1)
	return text.left(at if at > most / 2 else most - 1).rstrip(",;:") + "…"
