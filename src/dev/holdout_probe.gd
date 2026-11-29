## Does a real set under test reach a design run by any path?
##
##   godot --headless --path . --script src/dev/holdout_probe.gd
##
## tools/bench/realset.py judges a design against the real set of its brief
## and starts the app with --held-out=<the set's number> and
## --held-out-name=<its name>. Every path that hands a session a real set's
## facts has to leave that set out, and any set of the same name under
## another number: 21004-1 is the Solomon R. Guggenheim Museum as much as
## 21035-1 is. plan_scale told 7242-1's session "7242 Street Sweeper 15"
## (2026-10-31) and 7992-1's its own two models' lengths (2026-10-30), from
## an index that never asked what was held out.
##
## Held out here as the bench holds them, four sets by number and name.
## 21035-1 is in no index of its own: only its name keeps 21004-1 out. Each
## path is asked about them, and about a set not held, which must still answer:
##   plan_scale's official models (SetKnowledge.sizes)
##   the technique library's worked examples (Techniques: a fence from 3189,
##     a stone wall from 9471)
##   the real-set index of pieces (RealSnippets: find_techniques,
##     place_technique, how_real_sets_build_this, the feature pass)
##   the library shelf (ModelLibrary: gallery library=, open_model library=)
##   the catalogue's sets with no model (gallery library=, its parts lists)
##   the official models a collection is measured against (SetInventories)
##   every real set ranked against a collection (SetRanking: What can I
##     build?'s real sets, parts_list which="buildable"'s block)
##   the gallery's shared copies of LDraw's models (gallery search and open),
##     and every builder's own model, which can be the set under any name
##   the pictures of the real thing (find_reference: no picture of anything
##     built of bricks, by its title, categories or description)
##   a link (brickify url=, print_part picture_url=): nothing is fetched
## src/dev/reference_holdout_probe.gd asks find_reference as a session does,
## over MCP, with Commons' own answers for three of the bench's sets.
extends SceneTree

## The sets under test: number -> name, as realset.py passes them.
const HELD := {"7242-1": "Street Sweeper", "3189-1": "Heartlake Stables", "9471-1": "Uruk-hai Army",
	"21035-1": "Solomon R. Guggenheim Museum"}
## The museum's name: 21004-1 has it too.
const NAMED := "Solomon R. Guggenheim Museum"
## Numbers that must never be said: the sets held and those of their names.
const NEVER := ["7242", "6645", "6649", "3189", "9471", "21035", "21004"]

var _failures: int = 0


## The gallery's own deployment, answered here with a canned catalogue.
class Catalogue extends GalleryTool:
	var body: Dictionary = {}

	func _ask(_path: String, _most: int, _token: String = "") -> Dictionary:
		return {"code": 200, "bytes": JSON.stringify(body).to_utf8_buffer()}


## The set inventories' models.json, canned.
class Inventories extends SetInventories:
	var models: Array = []

	func _read(_file_name: String) -> Variant:
		return {"models": models}


## Commons' search, answered with canned pages; nothing is fetched.
class Commons extends ReferenceFinder:
	func _fetch_next() -> void:
		pass

	func titles() -> PackedStringArray:
		var out := PackedStringArray()
		for one: Dictionary in _pending:
			out.append(str(one["title"]))
		return out


func _initialize() -> void:
	_run()


func _run() -> void:
	# Before any index is read: each leaves out what is held as it is read.
	DesignMemory.hold_out(PackedStringArray(HELD.keys()))
	var named: bool = _hold_names(HELD.values())
	_ok(named, "the bench can hold a set out by its name (DesignMemory.hold_name)")
	var library := PartLibrary.new()
	if not library.load_catalogue():
		print("FAIL no catalogue")
		quit(1)
		return
	var world := BrickWorld.new()
	world.library = library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = library
	get_root().add_child(builder)
	var assistant := Assistant.new()
	assistant.library = library
	assistant.world = world
	assistant.builder = builder
	get_root().add_child(assistant)
	await process_frame

	print("── plan_scale: the official models of the kind ──")
	var swept: String = assistant._plan_scale({"longest_metres": 6.0, "subject": "street sweeper"})
	_never(swept, "plan_scale of a street sweeper")
	var stacker: String = assistant._plan_scale({"longest_metres": 11.0, "subject": "reach stacker"})
	_ok(stacker.contains("7992"), "...and a set not held still answers: %s" % _around(stacker, "7992"))

	print("── the technique library ──")
	var cited := PackedStringArray()
	for one: Variant in Techniques.all():
		var why: String = str((one as Dictionary).get("why", ""))
		for number: String in NEVER:
			if why.contains("built it in %s " % number):
				cited.append("%s (%s)" % [(one as Dictionary)["name"], number])
	_ok(cited.is_empty(), "no worked example of a held set: %s" % (", ".join(cited)
		if not cited.is_empty() else "none"))
	_never(assistant._show_technique("fence"), "show_technique fence")
	_never(assistant._show_technique("weathered stone wall"), "show_technique weathered stone wall")
	_ok(not Techniques.named("staggered wall").is_empty(), "...and one of no set is still there")

	print("── the real-set index of pieces ──")
	var pieces: Array = RealSnippets.document().get("entries", [])
	var from_held := PackedStringArray()
	for raw: Variant in pieces:
		var number: String = str((raw as Dictionary).get("set", "")).get_slice("-", 0)
		if NEVER.has(number) and not from_held.has(number):
			from_held.append(number)
	_ok(not pieces.is_empty() and from_held.is_empty(), "%d pieces, none of a held set: %s" % [
		pieces.size(), ", ".join(from_held) if not from_held.is_empty() else "none"])
	for query: String in ["street sweeper", "Guggenheim museum rotunda", "horse stable fence"]:
		var found: Array = RealSnippets.search(query, 0.0, [], 12)
		var said := PackedStringArray()
		for row: Variant in found:
			var entry: Dictionary = (row as Array)[1] if row is Array else row
			said.append(RealSnippets.credit(entry))
		_never("\n".join(said), "find_techniques \"%s\" (%d found)" % [query, found.size()])
	var known: bool = not RealSnippets.search("container stacker", 0.0, [], 12).is_empty()
	_ok(known, "...and a subject not held still finds pieces")

	print("── the library shelf ──")
	var shelf := ModelLibrary.new()
	var kept: Array = shelf.shelved([
		_omr("7242-1", "Street Sweeper"), _omr("6645-1", "Street Sweeper"),
		_omr("21004-1", NAMED), _omr("3189-1", "Heartlake Stables"),
		_omr("7992-1", "Container Stacker")], DesignMemory.held_out())
	var on_shelf := PackedStringArray()
	for entry: Dictionary in kept:
		on_shelf.append(str(entry["set"]))
	_ok(on_shelf == PackedStringArray(["7992-1"]), "the shelf keeps only the set not held: %s"
		% ", ".join(on_shelf))
	shelf.free()

	print("── the catalogue's sets with no model ──")
	var catalogue := Catalogue.new()
	catalogue.body = {"with_3d": 0, "models": [
		_card("7242-1", "Street Sweeper"), _card("6649-1", "Street Sweeper"),
		_card("21035-1", NAMED), _card("60073-1", "Service Truck")]}
	var listed: String = "\n".join(await catalogue._catalogue_sets("street sweeper"))
	_never(listed, "gallery library= sets with no model")
	_ok(listed.contains("60073"), "...and a set not held is still listed")

	print("── the official models a collection is measured against ──")
	var inventories := Inventories.new()
	inventories.models = [{"n": "Street Sweeper", "set": "7242-1", "p": []},
		{"n": NAMED, "set": "21004-1", "p": []}, {"n": "Container Stacker", "set": "7992-1", "p": []}]
	var official := PackedStringArray()
	for model: Dictionary in await inventories.official_models():
		official.append(str(model["set"]))
	_ok(official == PackedStringArray(["7992-1"]), "only the set not held: %s" % ", ".join(official))
	inventories.free()

	print("── every real set, ranked against a collection (What can I build?, parts_list buildable) ──")
	var every_set := SetInventories.new()
	var ranking: SetRanking = await every_set.ranking()
	_ok(ranking != null, "every set's parts read (all_sets.bin)%s" % ("" if ranking != null
		else ": " + every_set.trouble))
	if ranking != null:
		# A collection of the held sets' own parts and one set's not held: each
		# would rank first, were it listed.
		var pool: Dictionary = {}
		var records: Dictionary = await every_set.lookup(PackedStringArray(["7242-1", "21004-1", "3189-1",
			"7992-1"]))
		for number: String in records:
			var needs: Dictionary = OwnCounts.set_needs(records[number], library)
			for key: String in needs:
				pool[key] = int(pool.get(key, 0)) + int(needs[key])
		var ranked: SetRanking.Ranked = ranking.rank(pool)
		var ranked_sets: PackedInt32Array = ranked.listed()
		var lines := PackedStringArray()
		for n: int in ranked_sets.slice(0, 40):
			lines.append(ranked.said(n))
		_never("\n".join(lines), "What can I build?'s real sets, as the page and a session list them")
		var stacker_at: int = ranking.index_of("7992-1")
		_ok(records.size() == 4 and ranked_sets.has(stacker_at) and ranked.exact(stacker_at) == 1.0,
			"...and a set not held is still ranked, at 100%%: %s" % _around("\n".join(lines), "7992"))
	every_set.free()

	print("── the gallery's shared copies of LDraw's models, and builders' own ──")
	var copy := {"name": "Street Sweeper", "parts": 112, "modelled_by": {"name": "Someone"},
		"licence": "cc-by"}
	var own := {"name": "A city cleaner", "parts": 90, "author": "a builder", "licence": "cc-by"}
	var other := {"name": "Container Stacker", "parts": 300, "modelled_by": {"name": "Another"},
		"licence": "cc-by"}
	# Of the held set's subject under another name, as the shelf leaves out.
	var alike := {"name": "Road Sweeper", "parts": 80, "modelled_by": {"name": "Third"},
		"licence": "cc-by"}
	catalogue.body = {"models": [copy, own, alike, other], "more": false}
	var searched: String = str(await catalogue.run({"q": "street"}))
	_ok(not searched.contains("modelled by Someone") and not searched.contains("A city cleaner")
		and not searched.contains("Road Sweeper") and searched.contains("Container Stacker"),
		"a search lists LDraw's model of a set not held, not the held set's nor one of its subject, "
		+ "nor a builder's own, which can be the set by any name: %s" % searched.get_slice("\n", 1).left(80))
	catalogue.body = own
	var opened: String = str(await catalogue.run({"open": "AbCdE12345"}))
	_ok(opened.contains("builder's own model"), "gallery open= reads no builder's own: %s" % opened.left(80))

	print("── a link ──")
	var tools := AppTools.new()
	var refused := PackedStringArray([tools.refusal("brickify", {"url": "https://example.invalid/7242.obj"}),
		tools.refusal("print_part", {"brick": 1, "picture_url": "https://example.invalid/7242.png"})])
	_ok(refused[0].contains("no link is fetched") and refused[1] == refused[0],
		"brickify url= and print_part picture_url= fetch nothing: %s" % refused[1])
	# Their siblings fetched one, and a booklet page then showed it.
	var linked := PackedStringArray([
		tools.refusal("edit_steps", {"picture_url": "https://example.invalid/7242.jpg"}),
		tools.refusal("page_setup", {"cover_picture_url": "https://example.invalid/7242.jpg"}),
		tools.refusal("page_setup", {"picture_url": "https://example.invalid/7242.jpg"})])
	_ok(Array(linked).all(func(said: String) -> bool: return said == refused[0]),
		"edit_steps picture_url=, page_setup cover_picture_url= and picture_url= fetch nothing: %s"
		% " | ".join(linked))

	print("── a real set's own pieces ──")
	# LDraw's keywords tie a print or a sticker to its set: 4162p15, "THE
	# SOLOMON R GUGGENHEIM", says Set 21035; 6636p03-05 say Set 21004 and the
	# museum's whole name; 3068bdfg is one of 3189-1's stickers. search_parts
	# handed 42107-1's sessions the Panigale's own windscreen (round 51).
	var own_pieces := PackedStringArray(["4162p15", "6636p03", "6636p04", "6636p05", "3068bdfg"])
	var offered: PackedStringArray = _part_ids(library, ["guggenheim", "solomon museum tile",
		"horseshoe flower sticker", "4162p15"])
	var leaked := PackedStringArray()
	for id: String in own_pieces:
		if offered.has(id):
			leaked.append(id)
	_ok(leaked.is_empty(), "search_parts offers no piece of a held set: %s" % (", ".join(leaked)
		if not leaked.is_empty() else "none of %s" % ", ".join(own_pieces)))
	var big_ben: PackedStringArray = _part_ids(library, ["big ben"])
	_ok(big_ben.has("4162p0g"), "...and a set not held still has its own (4162p0g, 21013-1's "
		+ "name tile): %s" % ", ".join(big_ben.slice(0, 8)))
	_ok(DesignMemory.holds_part(library.parts.get("6636p03")) and not DesignMemory.holds_part(
		library.parts.get("4162p0g")) and not DesignMemory.holds_part(library.parts.get("3001")),
		"a piece is held by its set's number or its name, never a plain brick")
	# Another set of a held name is held as well: 60249-1 and 605-1 are Street
	# Sweepers as 7242-1 is. "Set 1470", a Shell Station, on the 1971 Shell
	# torso reached 40195-1's sessions so (round 51, replayed by design52).
	var namesakes: PackedStringArray = _part_ids(library, ["recycling arrows", "chevrons sweeper"])
	_ok(DesignMemory.holds_part(library.parts.get("3010p73")) and DesignMemory.holds_part(
		library.parts.get("3840d09")) and not namesakes.has("3010p73") and not namesakes.has("3840d09"),
		"a piece of another set of a held name is held: 3010p73 (Set 60249), 3840d09 (Set 605-1)")
	# A print's likes are its part's other prints (PartLike, folds_under).
	var like: String = await assistant._like("4162p0g", "", 400)
	_ok(not like.contains("4162p15") and like.contains("4162p01"),
		"parts like 4162p0g list no held set's print and still another set's: %s"
		% _around(like, "4162p1"))

	print("── pictures of the real thing ──")
	var commons := Commons.new()
	get_root().add_child(commons)
	var request := HTTPRequest.new()
	get_root().add_child(request)
	# Commons' own: "21020 Trevi Fountain.jpg" was the set, "Arc de triomph.jpg"
	# only its categories called LEGO Architecture, "MT Ursus C-330.jpg" only
	# its description a model in LEGO, "A Wizard Is Never Late Lego diorama"
	# named neither Gandalf Arrives nor 9469 (2026-11-05).
	commons._on_searched(0, 200, PackedStringArray(), JSON.stringify({"query": {"pages": [
		_page("File:LEGO 7242 Street Sweeper.jpg"), _page("File:Lego city street sweeper set.jpg"),
		_page("File:7242 Street Sweeper.jpg"), _page("File:A street cleaning diorama.jpg",
			{"Categories": {"value": "Lego models of vehicles|Brickworld 2014"}}),
		_page("File:P1060363.jpg", {"ImageDescription": {"value": "A <b>LEGO</b> sweeper at BrickCon"}}),
		_page("File:Legoland Miniland street.jpg"), _page("File:Legolas in Paris.jpg"),
		_page("File:Street sweeper in Paris.jpg")]}}).to_utf8_buffer(), request)
	var titles: PackedStringArray = commons.titles()
	_ok(titles == PackedStringArray(["Legolas in Paris.jpg", "Street sweeper in Paris.jpg"]),
		"find_reference shows the street, nothing built of bricks: %s" % ", ".join(titles))

	print("── a person's app ──")
	# Nothing held, as in every app a person runs: the pieces are found again.
	DesignMemory.hold_out(PackedStringArray())
	DesignMemory._held_names = PackedStringArray()
	DesignMemory._held_words = []
	_ok(not DesignMemory.holding() and _part_ids(library, ["guggenheim"]).has("4162p15"),
		"with nothing held, search_parts finds 4162p15 again")
	var found: PackedStringArray = _part_ids(library, ["recycling arrows", "chevrons sweeper"])
	_ok(found.has("3010p73") and found.has("3840d09"), "...and 3010p73 and 3840d09 by the words "
		+ "that found none of them held: %s" % ", ".join(found.slice(0, 12)))

	print("")
	if _failures == 0:
		print("holdout: no held-out set reaches a design run")
	else:
		print("holdout: %d FAILED" % _failures)
	quit(0 if _failures == 0 else 1)


## The method is there on this code, and holds [param names] out.
func _hold_names(names: Array) -> bool:
	for method: Dictionary in (DesignMemory as Script).get_script_method_list():
		if str(method["name"]) == "hold_name":
			for name: Variant in names:
				Callable(DesignMemory, "hold_name").call(str(name))
			return true
	return false


## No held set's number in [param text].
func _never(text: String, what: String) -> void:
	var said := PackedStringArray()
	for number: String in NEVER:
		if RegEx.create_from_string("(?<![0-9])%s(?![0-9])" % number).search(text) != null:
			said.append(_around(text, number))
	_ok(said.is_empty(), "%s names no held set%s" % [what,
		": " + " | ".join(said) if not said.is_empty() else ""])


## The parts search_parts' search finds for each of [param queries], their numbers.
func _part_ids(library: PartLibrary, queries: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for query: Variant in queries:
		for info: PartLibrary.PartInfo in library.search(str(query), 60):
			out.append(info.id)
	return out


func _around(text: String, what: String) -> String:
	var at: int = text.find(what)
	return text.substr(maxi(0, at - 30), 70).replace("\n", " ") if at >= 0 else "(not said)"


func _omr(number: String, name: String) -> Dictionary:
	return {"id": "omr-" + number, "set": number, "name": name, "theme": "Town", "year": 2005,
		"parts": 100, "file": "library/omr/%s.mpd" % number, "author": "a modeller", "licence": "CC BY 2.0"}


func _card(number: String, name: String) -> Dictionary:
	return {"name": name, "parts": 100,
		"library": {"set": number, "theme": "Town", "year": 2005, "model3d": false}}


func _page(title: String, about: Dictionary = {}) -> Dictionary:
	return {"title": title, "imageinfo": [{"thumburl": "https://upload.example.invalid/%s"
		% title.trim_prefix("File:").uri_encode(), "extmetadata": about}]}


func _ok(passed: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		_failures += 1
