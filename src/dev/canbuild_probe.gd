## "You have 87%" on every model (canbuild): what the site says a collection
## owns of a model and of a set is what the app says, one way of counting
## everywhere.
##
##   godot --headless --path . --script src/dev/canbuild_probe.gd
##
## A collection of three sets (one copy each, no spares: as the site's own
## "I have it" keeps a set) and twenty of the LDraw library's set models.
## The site's numbers come from its own code (tools/web/canbuild_counts.mjs,
## run here with node: a model's needs as a share keeps them, the pool as
## api/_owned.js counts it, the sums supabase/canbuild.sql's owned_shares_of
## and the gallery's list count with; a set's as its page counts it). The
## app's are counted here:
##   a model   Collection.needs_of_ldraw of its file (the app's own LDraw
##             reader) against Collection.pool, Collection.coverage's owned
##             (in their colours, another moulding standing in), pieces, and
##             any_colour: the site's have, pieces and shaped
##   a set     SetRanking.rank of the pool (What can I build?): its owned and
##             pieces for the set, the site's set page's have and pieces
## Every number must be the same.
##
## Reads only: the library's files, the sets' shards and all_sets.bin.
extends SceneTree

## The collection: three sets whose LDraw models the house shares in the
## gallery (tools/web/canbuild_flow.mjs owns the same three).
const SETS: Array[String] = ["10183-1", "5891-1", "928-1"]
## Twenty set models of the LDraw library (vendor/omr/files), the gallery's
## own: two of the collection's sets, the rest from 2% to 60% owned.
const MODELS: Array[String] = ["42022-1", "5521-1", "8862-1", "5891-1", "21011-1", "31025-1", "10124-1", "40448-1",
	"851-1", "40138-1", "6043-1", "6951-1", "6396-1", "6973-1", "7815-1", "5935-1", "6361-1", "21016-1", "928-1", "6080-1"]
const OMR := "res://vendor/omr/files/"

var _failures: int = 0


func _initialize() -> void:
	_run()


func _ok(good: bool, what: String) -> void:
	print(("  ok   " if good else "  FAIL ") + what)
	if not good:
		_failures += 1


func _run() -> void:
	var library := PartLibrary.new()
	if not library.load_catalogue():
		print("FAIL no catalogue")
		quit(1)
		return
	# The site's numbers, from its own code.
	var files := PackedStringArray()
	for number: String in MODELS:
		files.append("vendor/omr/files/%s.mpd" % number)
	var out: Array = []
	var code: int = OS.execute("node", [ProjectSettings.globalize_path("res://tools/web/canbuild_counts.mjs"),
		"--sets=" + ",".join(SETS), "--files=" + ",".join(files), "--of=" + ",".join(MODELS + SETS)], out, true)
	var site: Variant = JSON.parse_string(str(out[0]) if not out.is_empty() else "")
	_ok(code == 0 and site is Dictionary, "the site's count ran (node tools/web/canbuild_counts.mjs): exit %d" % code)
	if not site is Dictionary:
		print(str(out[0]).left(800) if not out.is_empty() else "")
		quit(1)
		return
	var said: Dictionary = site

	# The app's pool: the three sets' records, as CollectionStore makes it.
	var mine := Collection.new()
	var records: Dictionary = {}
	for number: String in SETS:
		mine.sets.append({"set": number, "qty": 1, "spares": false})
		var shard: Variant = JSON.parse_string(FileAccess.get_file_as_string(
			SetInventories.ROOT + "%03d.json" % SetInventories.shard_of(number)))
		records[number] = ((shard as Dictionary).get("sets", {}) as Dictionary).get(number, {})
	var pool: Dictionary = mine.pool(records, library)
	# What anybody can own on their own (Collection.ownable), a moulding the
	# library does not name (3001a) as its part: the site keeps no other.
	var pieces_held: int = 0
	var unnamed: int = 0
	for key: String in pool:
		var part: String = Collection.part_of(key)
		if Collection.ownable(part, library) or Collection.ownable(Collection.family_of(part), library):
			pieces_held += int(pool[key])
		else:
			unnamed += int(pool[key])
	_ok(pieces_held == int((said["pool"] as Dictionary)["pieces"]),
		"the pool of %s: %d pieces anybody can own here (and %d no model needs), %d on the site"
		% [", ".join(SETS), pieces_held, unnamed, int((said["pool"] as Dictionary)["pieces"])])

	print("\n1. twenty models: Collection.coverage against the site's share")
	var models: Array = said["models"]
	var same: int = 0
	for n: int in MODELS.size():
		var text: String = FileAccess.get_file_as_string(OMR + MODELS[n] + ".mpd")
		var cover: Dictionary = Collection.coverage(Collection.needs_of_ldraw(text, library), pool)
		var pieces: int = int(cover["pieces"])
		var owned: int = int(cover["owned"])
		var shaped: int = roundi(float(cover["any_colour"]) * pieces)
		var theirs: Dictionary = models[n]
		var alike: bool = pieces == int(theirs["pieces"]) and owned == int(theirs["have"]) and shaped == int(theirs["shaped"])
		if alike:
			same += 1
		_ok(alike, "%s: app %d of %d (%d%%), %d in any colour; site %d of %d (%d%%), %d in any colour" % [MODELS[n],
			owned, pieces, floori(100.0 * owned / maxi(pieces, 1)), shaped, int(theirs["have"]), int(theirs["pieces"]),
			floori(100.0 * int(theirs["have"]) / maxi(int(theirs["pieces"]), 1)), int(theirs["shaped"])])
	_ok(same == MODELS.size(), "%d of %d models' numbers the same" % [same, MODELS.size()])

	print("\n2. the sets: SetRanking.rank (What can I build?) against the site's set page")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(SetInventories.ROOT + SetRanking.FILE)
	var index: SetRanking = SetRanking.read(bytes)
	_ok(index != null, "all_sets.bin reads")
	if index == null:
		quit(1)
		return
	var ranked: SetRanking.Ranked = index.rank(pool)
	var sets: Array = said["sets"]
	var alike_sets: int = 0
	for one: Dictionary in sets:
		var at: int = index.index_of(str(one["set"]))
		if at < 0 or one["pieces"] == null:
			_ok(false, "%s: not ranked here or not counted there" % one["set"])
			continue
		var alike: bool = ranked.owned[at] == int(one["have"]) and index.pieces[at] == int(one["pieces"])
		if alike:
			alike_sets += 1
		_ok(alike, "%s: What can I build? %d of %d (%d%%); its page %d of %d" % [one["set"], ranked.owned[at],
			index.pieces[at], floori(100.0 * ranked.exact(at)), int(one["have"]), int(one["pieces"])])
	_ok(alike_sets == sets.size(), "%d of %d sets' numbers the same" % [alike_sets, sets.size()])
	print("\ncanbuild_probe: %s" % ("PASS" if _failures == 0 else "%d FAIL" % _failures))
	quit(1 if _failures > 0 else 0)
