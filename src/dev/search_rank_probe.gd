## Does a search put first the part an expert would reach for?
##
##   godot --headless --path . --script src/dev/search_rank_probe.gd
##
## An expert's walk found the parts bin ranking by how a name reads and not by
## how much a part is used (walk239 A13, 2026-10-24): "door frame" gave 80400a,
## 28327, 33227, 2662 and 3417 first, not 60596, the 1 x 4 x 6 frame in hundreds
## of sets; "window 1 x 2 x 3" put the bare pane 3854 first; "3008" and "slope
## 45 2 x 4" gave the plain part and then dozens of its stickered versions.
##
## The queries below were written before the ranking was changed, and nothing
## was tuned on them (the five of the kind "category" after the rest, before
## the change they test): everyday names, sizes, part numbers and misspellings, each
## with the parts any one of which an expert expects among the first three
## tiles. Each answer was read off the catalogue by hand, the part in the most
## sets of the ones that are what was asked. Both the bin's tiles (what a
## person reads off the top of the list, PartsBin.first_found) and the
## assistant's search_parts are measured; each must have one of them in its
## first three for nine queries in ten.
##
## And the names builders use, which are BrickLink's and Rebrickable's more
## than LDraw's (names248, 2026-10-24): "liftarm 5" missed 32316, which LDraw
## calls Technic Beam 5. Thirty-one more, written before that change: the
## names as BrickLink and Rebrickable list a part, short and in full, Technic
## words, BrickLink numbers LDraw does not use, and element numbers as an
## instruction booklet prints them, each of which must find its part and take
## its colour in hand. The same bar, for each set apart.
##
## And the words builders type (appux371 A5): their own names for parts,
## a size alone, and the names they reach for most, every one with a right
## part in the first three, and a size alone the brick of that size first.
##
## And a size with a family's word lists that family first (appux2 bin2): the
## first eight tiles of "1x4 brick" are bricks, where two Spring Shooters were.
##
## And how long the bin takes to answer a first keystroke: one letter or digit,
## over the whole catalogue, the results and the tiles that show them; the
## 50 ms meant is said, and the probe fails past 150 (KEYSTROKE_GUARD_MS):
## the app's own time, less the main thread's wait for a CPU, three times
## the bar at a load past the box's cores (ProbeTime).
##
## `-- quality` or `-- time` runs one half.
extends SceneTree

## [what is typed, the parts any one of which is right, what kind of query].
const QUERIES: Array = [
	# Everyday names.
	["door frame", ["60596"], "name"],
	["door", ["60596", "60616b", "60623", "3821", "3822"], "name"],
	["window 1x2x3", ["60593", "60593c01"], "name"],
	["window 1x2x2", ["60592", "60592c01"], "name"],
	["window", ["60592", "60594", "60593", "3853"], "name"],
	["slope 45 2x4", ["3037"], "name"],
	["slope 45 2x2", ["3039"], "name"],
	["slope 2x1", ["3040b"], "name"],
	["cheese slope", ["54200"], "name"],
	["tile 1x2", ["3069b"], "name"],
	["tile 2x2", ["3068b"], "name"],
	["tile 1x1", ["3070b"], "name"],
	["plate 1x2", ["3023b"], "name"],
	["jumper", ["15573", "3794b", "87580"], "name"],
	["hinge", ["3937", "6134", "3938", "73983"], "name"],
	["technic pin", ["2780", "3673", "61332", "6558", "4274"], "name"],
	["axle 4", ["3705"], "name"],
	["axle 3", ["4519"], "name"],
	["wheel", ["6014b", "4624", "42610", "55981", "56145"], "name"],
	["minifig head", ["3626c", "28621", "3626b"], "name"],
	["round plate 1x1", ["6141"], "name"],
	["round tile 1x1", ["98138"], "name"],
	["round brick 1x1", ["3062b"], "name"],
	["headlight brick", ["4070"], "name"],
	["grille tile", ["2412b"], "name"],
	["bracket 1x2 2x2", ["44728", "99207"], "name"],
	["technic brick 1x2", ["3700"], "name"],
	["technic beam 5", ["32316"], "name"],
	["liftarm 5", ["32316"], "name"],
	["gear 24", ["3648b"], "name"],
	["steering wheel", ["3829c01", "16091", "30663"], "name"],
	["windscreen", ["3823", "2437"], "name"],
	["fence", ["3633", "3185"], "name"],
	["baseplate 32x32", ["3811"], "name"],
	["arch 1x4", ["3659"], "name"],
	["technic bush", ["3713", "32123b"], "name"],
	["plate with clip", ["60897", "61252", "4081b", "63868", "11476", "60470b"], "name"],
	["window with glass", ["60593c01", "60592c01"], "name"],
	# Part numbers.
	["3008", ["3008"], "number"],
	["3001", ["3001"], "number"],
	["3039", ["3039"], "number"],
	["3069", ["3069b"], "number"],
	["60596", ["60596"], "number"],
	["2780", ["2780"], "number"],
	["4073", ["6141"], "number"],
	["3794", ["3794b", "3794a", "15573"], "number"],
	# Sizes alone.
	["2x4", ["3001", "3020", "87079"], "size"],
	["1x2", ["3004", "3023b", "3069b"], "size"],
	["1 x 6 plate", ["3666"], "size"],
	["6x6", ["3958"], "size"],
	["1x1x3", ["14716"], "size"],
	# Misspelt, run together, spelt the other way.
	["tyle 1x2", ["3069b"], "misspelt"],
	["brik 2x4", ["3001"], "misspelt"],
	["plat 2x2", ["3022"], "misspelt"],
	["slop 45 2x2", ["3039"], "misspelt"],
	["techic pin", ["2780", "3673", "61332", "6558", "4274"], "misspelt"],
	["windw 1x2x3", ["60593", "60593c01"], "misspelt"],
	["hindge", ["3937", "6134", "3938", "73983"], "misspelt"],
	["axel 4", ["3705"], "misspelt"],
	["cheeze slope", ["54200"], "misspelt"],
	["minifig hed", ["3626c", "28621", "3626b"], "misspelt"],
	["doorframe", ["60596"], "misspelt"],
	["tile 1x2 grill", ["2412b"], "misspelt"],
	# A family word and what kind of it, as BrickLink files them: written
	# after the first 63 and before the change they test (search242, the
	# lead's "wedge brick"). A modified plate or brick is one with
	# something on it, not a round one.
	["round brick", ["3062b", "3941"], "category"],
	["curved slope", ["11477", "15068", "93273", "50950"], "category"],
	["tile round", ["98138", "14769", "4150"], "category"],
	["plate modified", ["15573", "87580", "2540", "48336", "60478", "32028", "4081b",
		"60897", "61252", "63868", "11476"], "category"],
	["brick modified", ["4070", "87087", "11211", "30414", "2877", "6091"], "category"],
]

## The names builders use (names248), written before the change that answers
## them: [what is typed, the parts any one of which is right, what kind]. An
## element's part is "part/colour", the colour the bin must take in hand.
const NAMED: Array = [
	# BrickLink's names, short and as its catalogue lists them.
	["liftarm 5", ["32316"], "bricklink"],
	["liftarm thick 1 x 5", ["32316"], "bricklink"],
	["Technic, Liftarm Thick 1 x 5", ["32316"], "bricklink"],
	["Technic, Liftarm Thin 1 x 3", ["6632"], "bricklink"],
	["Technic, Liftarm, Modified Bent Thick 1 x 9 (7 - 3)", ["32271"], "bricklink"],
	["Plate, Modified 1 x 2 with Clip on End (Horizontal Grip)", ["63868"], "bricklink"],
	["Brick, Round 2 x 2 with Axle Hole", ["3941", "6143"], "bricklink"],
	["Tile, Modified 1 x 2 Grille with Bottom Groove", ["2412b"], "bricklink"],
	["Technic, Pin with Friction Ridges Lengthwise and Center Slots", ["2780"], "bricklink"],
	["Technic, Axle and Pin Connector Perpendicular", ["6536"], "bricklink"],
	["Technic, Gear 24 Tooth (2nd Version - 1 Axle Hole)", ["3648b"], "bricklink"],
	# Rebrickable's.
	["Technic Beam 1 x 7 Thick", ["32524"], "rebrickable"],
	["Plate Special 1 x 2 with Clip Horizontal on End", ["63868"], "rebrickable"],
	["Technic Axle Pin with Friction Ridges Lengthwise", ["43093"], "rebrickable"],
	["Technic Bush 1/2 Smooth", ["32123b"], "rebrickable"],
	["Bracket 1 x 2 - 1 x 2 Inverted", ["99780"], "rebrickable"],
	["Plate Round 1 x 1 with Solid Stud", ["6141"], "rebrickable"],
	# Technic words, as a builder says them.
	["technic pin with friction", ["2780"], "technic"],
	["axle 4", ["3705"], "technic"],
	["bush 1/2", ["32123b"], "technic"],
	["3L axle", ["4519"], "technic"],
	["axle connector", ["59443", "6538b"], "technic"],
	["thin liftarm 1 x 4", ["32449"], "technic"],
	["bushing", ["3713", "32123b"], "technic"],
	["gear 8 tooth", ["3647", "10928"], "technic"],
	["L-shape liftarm 3 x 5", ["32526"], "technic"],
	# A BrickLink number that is not LDraw's.
	["4589b", ["59900"], "bl number"],
	# Element numbers, each in its colour: black, black, blue, light bluish grey.
	["4142135", ["32316/0"], "element"],
	["4121715", ["2780/0"], "element"],
	["300123", ["3001/1"], "element"],
	["4211398", ["3023b/71"], "element"],
]

## The words builders type for parts (appux371 A5, 2026-10-30), chosen as a
## builder types them before the change that answers them: their names for
## parts no catalogue uses (SNOT, Erling, Travis, macaroni, droid arm, click
## hinge, cheese grater), a size alone, and the everyday names and sizes a
## builder reaches for most. "snot" listed Technic pins, "erling" and
## "travis" nothing, "macaroni" a 4 x 4 tile first and "2x4" Plate 2 x 4
## before Brick 2 x 4. Every one must have a right part in the bin's first
## three and search_parts', not nine in ten; and a size alone the brick first.
const BUILDER: Array = [
	["snot", ["87087", "4070", "11211", "99780", "99781", "44728", "99207", "32952", "26604",
		"4733", "30414"], "nickname"],
	["erling", ["4070"], "nickname"],
	["travis", ["4733"], "nickname"],
	["macaroni", ["85080", "3063b", "27925"], "nickname"],
	["droid arm", ["30377"], "nickname"],
	["click hinge", ["44301b", "44301a", "44302a", "30383"], "nickname"],
	["cheese grater", ["61409b"], "nickname"],
	["cheese", ["54200"], "nickname"],
	["grill", ["2412b"], "nickname"],
	["2x4", ["3001"], "size"],
	["1x2", ["3004"], "size"],
	["2x2", ["3003"], "size"],
	["1x2 plate", ["3023b"], "name"],
	["jumper", ["15573", "3794b"], "name"],
	["tile 2x2", ["3068b"], "name"],
	["technic beam 7", ["32524"], "name"],
	["round 1x1", ["6141", "3062b", "98138"], "name"],
	["slope 45 2x2", ["3039"], "name"],
	["quarter tile", ["25269"], "name"],
	["half pin", ["4274"], "name"],
	["3l pin", ["6558"], "name"],
	["studs on side", ["87087", "11211", "30414", "32952"], "name"],
	["headlight", ["4070"], "name"],
	["log", ["30136"], "name"],
	["masonry", ["98283"], "name"],
	["1x1 cone", ["59900", "4589"], "name"],
]
## A size alone and the brick it means, first.
const SIZE_FIRST: Dictionary = {"2x4": "3001", "1x2": "3004", "2x2": "3003", "1x1": "3005"}
## A size and a family's word (appux2 bin2, 2026-10-30): the first eight tiles
## all called by that word. "1x4 brick" listed two Spring Shooter 1 x 4 x 1s,
## filed under Brick and called a brick by nobody; "1x6 brick" the arch 92950.
const FAMILY_FIRST: Dictionary = {"1x4 brick": "brick", "brick 1x4": "brick",
	"1x2 brick": "brick", "2x4 brick": "brick", "1x6 brick": "brick", "1x4 plate": "plate",
	"2x2 tile": "tile"}
const FAMILY_TILES := 8

## The share of queries with a right part in the first three, at least.
const TOP3_BAR := 0.9
## The bin's answer to a first keystroke, in milliseconds: what it is meant to
## take on a quiet desktop, and what fails the probe. About 30 ms the median and
## 54 ms the slowest letter at a load of 13, every time twice that at 38
## (2026-10-24); the scan it replaced took a second, and the guard is for that.
const KEYSTROKE_MS := 50.0
const KEYSTROKE_GUARD_MS := 150.0

var _failures: int = 0
## search_parts, whose answer to an element number must say its colour.
var _assistant: Assistant = null


func _initialize() -> void:
	_run()


func _run() -> void:
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		only = arg
	var library := PartLibrary.new()
	if not library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	var bin := PartsBin.new()
	bin.library = library
	get_root().add_child(bin)
	_assistant = Assistant.new()
	_assistant.library = library
	get_root().add_child(_assistant)
	await process_frame
	bin.populate()
	if only != "time":
		_quality(library, bin, QUERIES, "everyday names, sizes and numbers (search242)")
		_quality(library, bin, NAMED, "the names builders use (names248)")
		_quality(library, bin, BUILDER, "the words builders type (appux371 A5), every one", 1.0)
		_size_first(library, bin)
		_family_first(library, bin)
	if only != "quality":
		await _time(library, bin)
	bin.queue_free()
	_assistant.queue_free()
	print("")
	print("search ranks as an expert would" if _failures == 0
		else "%d FAILURE(S)" % _failures)
	quit(1 if _failures else 0)


func _quality(library: PartLibrary, bin: PartsBin, queries: Array, title: String,
		bar: float = TOP3_BAR) -> void:
	print("")
	print("  %s" % title)
	var tally: Dictionary = {}     ## kind -> [queries, bin top 1, bin top 3, search top 1, search top 3]
	var all: Array = [0, 0, 0, 0, 0]
	for row: Array in queries:
		var asked: String = row[0]
		var wanted: Array = []
		var kind: String = row[2]
		# An element's part is right only in its colour: the bin's colour in
		# hand after it is typed (white before), and the colour the library
		# reads the number as.
		var colour: int = -1
		for one: String in row[1]:
			wanted.append(one.get_slice("/", 0))
			if one.contains("/"):
				colour = int(one.get_slice("/", 1))
		if colour >= 0:
			bin._on_colour(15)
		bin._run_search(asked)
		var tiles: PackedStringArray = bin.first_found(3)
		var searched := PackedStringArray()
		for info: PartLibrary.PartInfo in library.search(asked, 3):
			searched.append(info.id)
		if colour >= 0:
			if bin._selected_color != colour:
				tiles = PackedStringArray()
			var read: Array = library.call("part_of_element", asked) \
				if library.has_method("part_of_element") else []
			# And search_parts says it, so a design places it in that colour.
			var told: String = _assistant._search(asked, 3)
			if read.size() != 2 or int(read[1]) != colour \
					or not told.contains("(colour %d)" % colour):
				searched = PackedStringArray()
		var hits: Array = [1,
			1 if not tiles.is_empty() and wanted.has(tiles[0]) else 0,
			1 if _any(wanted, tiles) else 0,
			1 if not searched.is_empty() and wanted.has(searched[0]) else 0,
			1 if _any(wanted, searched) else 0]
		if not tally.has(kind):
			tally[kind] = [0, 0, 0, 0, 0]
		for n: int in 5:
			tally[kind][n] += hits[n]
			all[n] += hits[n]
		print("  %s %s  %-20s bin %-26s search %-26s wanted %s" % [
			"ok  " if hits[2] else "MISS", "ok  " if hits[4] else "MISS", asked,
			", ".join(tiles), ", ".join(searched), ", ".join(PackedStringArray(wanted))])
	print("")
	print("  %-9s %7s  %-14s %-14s" % ["", "queries", "bin top 1/3", "search top 1/3"])
	for kind: String in tally:
		var t: Array = tally[kind]
		print("  %-9s %7d  %3d%% %3d%%      %3d%% %3d%%" % [kind, t[0],
			_share(t[1], t[0]), _share(t[2], t[0]), _share(t[3], t[0]), _share(t[4], t[0])])
	print("  %-9s %7d  %3d%% %3d%%      %3d%% %3d%%" % ["all", all[0],
		_share(all[1], all[0]), _share(all[2], all[0]), _share(all[3], all[0]),
		_share(all[4], all[0])])
	for at: int in [2, 4]:
		var share: float = float(all[at]) / float(all[0])
		if share < bar - 0.0001:
			_failures += 1
			print("  FAIL  the %s has a right part in its first three for %d%% of %s, under %d%%"
				% ["bin" if at == 2 else "search", _share(all[at], all[0]), title,
					roundi(bar * 100)])


## A size typed alone lists the brick of that size first, in the bin and in
## search_parts: "2x4" is Brick 2 x 4.
func _size_first(library: PartLibrary, bin: PartsBin) -> void:
	print("")
	print("  a size alone, the brick first")
	for asked: String in SIZE_FIRST:
		var wanted: String = SIZE_FIRST[asked]
		bin._run_search(asked)
		var tiles: PackedStringArray = bin.first_found(1)
		var found: Array[PartLibrary.PartInfo] = library.search(asked, 1)
		var first: String = found[0].id if not found.is_empty() else ""
		var ok: bool = tiles == PackedStringArray([wanted]) and first == wanted
		if not ok:
			_failures += 1
		print("  %s  %-6s bin %-8s search %-8s wanted %s" % ["ok  " if ok else "FAIL", asked,
			", ".join(tiles), first, wanted])


## A size and a family's word lists that family's parts on the bin's first
## eight tiles, each called so: "1x4 brick" is bricks.
func _family_first(library: PartLibrary, bin: PartsBin) -> void:
	print("")
	print("  a size and a family's word, that family's parts first (bin2)")
	for asked: String in FAMILY_FIRST:
		var word := RegEx.create_from_string("\\b%ss?\\b" % FAMILY_FIRST[asked])
		bin._run_search(asked)
		var tiles: PackedStringArray = bin.first_found(FAMILY_TILES)
		var other := PackedStringArray()
		for id: String in tiles:
			if word.search(library.parts[id].name.to_lower()) == null:
				other.append("%s (%s)" % [id, PartWords.english(library.parts[id].name)])
		var ok: bool = tiles.size() == FAMILY_TILES and other.is_empty()
		if not ok:
			_failures += 1
		print("  %s  %-10s %s%s" % ["ok  " if ok else "FAIL", asked, ", ".join(tiles),
			"" if other.is_empty() else "  not %ss: %s" % [FAMILY_FIRST[asked], ", ".join(other)]])


## The bin's answer to one keystroke, from the text changing to its tiles in
## the grid: the median and the slowest of each letter and digit a search
## starts with, every one after the first search of the session, which is
## timed apart.
func _time(library: PartLibrary, bin: PartsBin) -> void:
	var fresh := PartLibrary.new()
	fresh.load_catalogue()
	var cold_bin := PartsBin.new()
	cold_bin.library = fresh
	get_root().add_child(cold_bin)
	await process_frame
	var shown: int = Time.get_ticks_usec()
	cold_bin.populate()
	# The index is made off the main thread once the bin is filled, where
	# there are threads (PartLibrary.prepare_search); a person types after.
	var frames: int = 0
	if fresh.has_method("search_ready"):
		while not fresh.call("search_ready") and frames < 600:
			await process_frame
			frames += 1
	var ready: float = float(Time.get_ticks_usec() - shown) / 1000.0
	# Each the app's own, less the main thread's wait for a CPU; the
	# slowest's said with its wait and the load.
	var span := ProbeTime.Span.new()
	cold_bin._run_search("d")
	var cold: float = span.end().own
	var spans: Array = [span]
	# The first element number typed: elements.json is read once, with the index.
	span = ProbeTime.Span.new()
	cold_bin._run_search("4142135")
	var element: float = span.end().own
	spans.append(span)
	cold_bin.queue_free()

	var times: Array[float] = []
	var slowest: String = ""
	var worst: float = 0.0
	for key: String in ["a", "b", "c", "d", "g", "h", "p", "r", "s", "t", "w", "1", "2", "3", "6"]:
		bin._run_search("")
		span = ProbeTime.Span.new()
		bin._run_search(key)
		var took: float = span.end().own
		spans.append(span)
		times.append(took)
		if took > worst:
			worst = took
			slowest = key
	times.sort()
	var median: float = times[times.size() / 2]
	var whole: Array[float] = []
	for query: String in ["door frame", "slope 45 2x4", "3008", "brick 2 x 4", "technic pin"]:
		var at: int = Time.get_ticks_usec()
		bin._run_search(query)
		whole.append(float(Time.get_ticks_usec() - at) / 1000.0)
	print("")
	print("  a first keystroke over %d parts: median %.1f ms, slowest %.1f ms (\"%s\"); the session's first search %.1f ms, %.0f ms after the bin was filled"
		% [library.parts.size(), median, worst, slowest, cold, ready])
	print("  whole queries: %s ms" % ", ".join(whole.map(func(ms: float) -> String:
		return "%.1f" % ms)))
	print("  the session's first element number: %.1f ms (elements.json is read with the index)" % element)
	var slowest_span: ProbeTime.Span = ProbeTime.slowest(spans)
	var slowest_ms: float = slowest_span.own
	var guard: float = KEYSTROKE_GUARD_MS * ProbeTime.slack(ProbeTime.busiest(spans))
	if slowest_ms > guard:
		_failures += 1
		print("  FAIL  a first keystroke takes %s, over %d" % [slowest_span.said(), roundi(guard)])
	elif slowest_ms > KEYSTROKE_MS:
		print("  --    the slowest first keystroke, %s, is over the %d ms meant on a quiet desktop"
			% [slowest_span.said(), roundi(KEYSTROKE_MS)])
	else:
		print("  ok    the slowest first keystroke %s, under %d (%d meant)"
			% [slowest_span.said(), roundi(guard), roundi(KEYSTROKE_MS)])


static func _any(wanted: Array, found: PackedStringArray) -> bool:
	for id: String in found:
		if wanted.has(id):
			return true
	return false


static func _share(part: int, whole: int) -> int:
	return roundi(100.0 * float(part) / float(maxi(whole, 1)))
