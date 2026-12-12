## The catalogue of every part, and the geometry cache behind it.
##
## Two separate things live here on purpose. The [b]catalogue[/b] is small,
## always resident, and answers questions about parts — what exists, how big
## it is, where its studs are. The [b]geometry[/b] is large, loaded only for
## parts actually placed, and thrown away under memory pressure.
##
## That split is what makes a 19,000 part library usable. Browsing the
## catalogue, searching it, and letting the design assistant reason over it
## all touch metadata only; a few megabytes of JSON rather than a gigabyte
## of vertices.
class_name PartLibrary
extends RefCounted

## Where the assets live. The full library is 875 MB of geometry, which
## is fine to ship in a desktop binary and out of the question over the
## wire, so the web build carries a curated pack of 881 parts instead.
##
## Which one wins depends on the build, and getting that backwards is
## expensive: preferring the pack everywhere meant the desktop app — with
## the whole library sitting on disk beside it — offered 881 parts, and
## the design assistant noticed before I did, reporting that "search is
## returning a thin slice of the catalogue".
const FULL_ROOT := "res://assets/generated/"
const PACK_ROOT := "res://assets/web/"

var _root: String = ""


## Pick the asset root once, so the catalogue and the meshes cannot
## disagree about which build this is.
func _resolve_root() -> String:
	if not _root.is_empty():
		return _root
	# The full library first everywhere it exists; the pack is what the
	# web build ships and the only thing it has.
	# Written out rather than as a ternary: a conditional array literal is
	# untyped, and assigning it to Array[String] is an error at runtime.
	var order: Array[String] = []
	if OS.has_feature("web"):
		order = [PACK_ROOT, FULL_ROOT]
	else:
		order = [FULL_ROOT, PACK_ROOT]
	for candidate: String in order:
		if FileAccess.file_exists(candidate + "catalogue.json") or FileAccess.file_exists(candidate + COLUMNS):
			_root = candidate
			return _root
	_root = FULL_ROOT
	return _root


## The kinds of real set a brief is describing, most specific first.
##
## Matching a brief's words against the names of fifteen thousand real
## sets, which is crude and works: "a medieval fire station" finds the
## fire kind, and what fire sets are built from is a tap, a steering
## stand and trans-blue.
##
## Most specific first — fewest sets — because the narrow kind is the
## informative one. "castle" over 175 sets says more than "house" over
## 208, and a brief that matches both wants the castle.
func kinds_for(words: String, most: int = 3) -> Array:
	if kinds.is_empty():
		return []
	var found: Array = []
	var seen: Dictionary = {}
	var place: int = 0
	# A brief says castles and the catalogue says castle; it says spaceship
	# where the catalogue, reading real set names, says space. Whole words
	# only (SubjectWords): any kind a word began with was taken, so a
	# planetarium and an orrery's planets were the plane kind, tail planes
	# and jet engines. A word made of two may be two kinds, what it is
	# first: a firetruck is a truck, then fire's; and so are two words side
	# by side, a fire truck, in a phrase: "a castle, tower" is two things.
	# A word that is no kind is what it is a kind of, where that is known
	# (SubjectWords.IS_A): a sailboat a boat, a forklift cargo's and a
	# loader's, each marked "is_a" with the word it was read from.
	for phrase: PackedStringArray in SubjectWords.phrases(words):
		var reads: Array[PackedStringArray] = SubjectWords.kinds_of_phrase(phrase, kinds)
		for n: int in reads.size():
			var read: PackedStringArray = reads[n]
			var is_a: PackedStringArray = SubjectWords.kinds_it_is(phrase[n], kinds)
			if not is_a.is_empty():
				read = is_a
			place += 1
			var within: float = 0.0
			for form: String in read:
				if seen.has(form):
					continue
				seen[form] = true
				var entry: Dictionary = (kinds[form] as Dictionary).duplicate()
				entry["kind"] = form
				if not is_a.is_empty():
					entry["is_a"] = phrase[n]
				entry["place"] = place + within
				within += 1.0 / (read.size() + 1)
				found.append(entry)
	# In the order the brief names them, because a brief names its subject
	# first and its features after. Fewest sets first was the rule, and
	# "a large space cruiser with ... two engine pods" came back as engine,
	# cruiser and pod: fire-engine ladders and X-Pod storage tubs, with
	# space pushed out for having more sets. Generic words that once
	# needed the specific rule are a word list now (NOT_A_KIND).
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["place"]) < float(b["place"]))
	if found.size() > most:
		found.resize(most)
	return found


## What a real set of this many parts is made of, or an empty Dictionary
## when nothing is known or the model is smaller than any real set.
func normal_for(parts: int) -> Dictionary:
	for band: Variant in set_norms:
		var entry: Dictionary = band
		if parts >= int(entry.get("from", 0)) \
				and parts < int(entry.get("to", 0)):
			return entry
	return {}


## The LEGO element number for a part in a colour, or "" when there is
## none.
##
## Empty is the common case and means nothing is known: the table has
## 40,474 pairs and real sets contain millions, so a design is still
## perfectly buildable without one. It must never be shown as though the
## element did not exist.
func element_for(part_id: String, code: int) -> String:
	_read_elements()
	var found: String = str(_elements.get("%s/%d" % [part_id, plain_code(code)], ""))
	# LDraw draws cloth twice, flat as it is sold (50231) and as it is
	# worn (50231c01 "Cape Cloth (Formed)"); Rebrickable lists the element
	# once, by its flat number. A figure wears the worn drawing.
	var info: PartInfo = parts.get(part_id)
	if found.is_empty() and info != null and info.name.contains("(Formed") \
			and part_id.length() > 3 and part_id[-3] == "c" and part_id.right(2).is_valid_int():
		return element_for(part_id.left(-3), code)
	return found


## The part and colour a LEGO element number names, as an instruction booklet
## prints it beside each part: ["32316", 0] for 4142135, a black 1 x 5 beam;
## or [] for a number that is no element known, or the number of a part
## offered as itself (LDraw numbers a few as LEGO numbered an element). One it
## keeps for old files is its element: 4121715, a black 2780. Every element of
## a part and colour, not only the one a parts list orders.
func part_of_element(number: String) -> Array:
	var wanted: String = number.strip_edges()
	if ELEMENT_NUMBER.search(wanted) == null or parts.has(wanted) and not superseded(wanted):
		return []
	_read_elements()
	var pair: String = str(_by_element.get(wanted, ""))
	if pair.is_empty():
		return []
	return [current(pair.get_slice("/", 0)), int(pair.get_slice("/", 1))]


## Six to eight digits: 300121 then, 4142135 now. Fewer are part numbers.
static var ELEMENT_NUMBER := RegEx.create_from_string("^\\d{6,8}$")


## Whether the element table can be read now, without waiting for it. Always,
## but on the web before the code after the start has come: elements.json rides
## in index.code.bin (WebPacks.CODE), 0.45 MB (brotli) the start waited for in
## the data pack and no first visit reads before its Welcome (speed4,
## 2026-12-12). An Inventory lot made before then asks again when its number is
## read (Inventory.Lot.element); the search's index leaves the table to the
## first element number typed. Any thread; one look at the file a frame.
func elements_here() -> bool:
	if _looked_for_elements or not OS.has_feature("web"):
		return true
	var frame: int = Engine.get_process_frames()
	if frame == _elements_missed_at:
		return false
	if FileAccess.file_exists(_resolve_root() + "elements.json"):
		return true
	_elements_missed_at = frame
	return false


## elements.json, the first time anything asks: the element to order for each
## part and colour, and every other element of one (its "also"). Read with the
## search's index where there are threads (prepare_search): a seventh of a
## second, which the first element number typed waited. On the web an ask
## before the late code has come waits for it ([method elements_here],
## WebPacks.code_for), as a late class does.
func _read_elements() -> void:
	if not elements_here():
		WebPacks.code_for(_resolve_root() + "elements.json")
	_elements_lock.lock()
	if not _looked_for_elements:
		_looked_for_elements = true
		var path: String = _resolve_root() + "elements.json"
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) \
			if FileAccess.file_exists(path) else null
		if typeof(raw) == TYPE_DICTIONARY:
			var pairs: Variant = (raw as Dictionary).get("pairs", {})
			if typeof(pairs) == TYPE_DICTIONARY:
				_elements = pairs
				for key: Variant in _elements:
					_by_element[str(_elements[key])] = str(key)
			var also: Variant = (raw as Dictionary).get("also", {})
			if typeof(also) == TYPE_DICTIONARY:
				for element: Variant in also:
					_by_element[str(element)] = str(also[element])
	_elements_lock.unlock()


## The colour a part in this code is filed under by LEGO and Rebrickable:
## a rubber or canvas variant's ordinary colour, otherwise the code
## itself. A tyre drawn in Rubber Black is a Black tyre to a shop.
func plain_code(code: int) -> int:
	var found: BrickColor = colors.get(code)
	return found.plain_code if found != null else code


## The colour [param part] was made in nearest [param code] as an eye judges
## (CIEDE2000, HiddenColours.de2000), a transparent one for a transparent colour
## where it was made in any: what a design is given in place of a colour the
## catalogue knows the part was never made in (PartInfo.never_made_in, as the
## Tested mark asks it). [param code] itself where it was, where nothing is
## known, and for a code that is no colour a part can be.
func made_nearest(part: String, code: int) -> int:
	var info: PartInfo = parts.get(part)
	var want: BrickColor = colors.get(code)
	if info == null or want == null or not want.is_plastic() or not info.never_made_in(code):
		return code
	var here: Vector3 = HiddenColours.lab(want.rgb)
	var best: int = code
	var gap: float = INF
	for alike: bool in [true, false]:
		for made: int in info.colors:
			var colour: BrickColor = colors.get(made)
			if colour == null or not colour.is_plastic() \
					or alike and colour.is_transparent() != want.is_transparent():
				continue
			var apart: float = HiddenColours.de2000(here, HiddenColours.lab(colour.rgb))
			if apart < gap:
				gap = apart
				best = made
		if best != code:
			break
	return best


## BrickLink's colour numbers -> LDraw's plain colour for each, filled as the
## colours load: for reading a Studio file's model2.ldr.
static var by_bricklink: Dictionary = {}
## LDraw's colour codes -> each code a part's colours may hold for it, filled
## as the colours load, for [method PartInfo.never_made_in]: its plain
## colour too (a tyre in Rubber Black is a Black tyre), and the colour the
## code was before LDraw moved that plastic to a new code, which an older
## file means by it and Rebrickable still numbers it by (179 was Flat
## Silver, now 315; 41 was Trans Light Blue, now 43). Absent: the code alone.
static var made_as: Dictionary = {}


## The colour number a BrickLink wanted list or catalogue page names this
## code by: its plain colour's (a Rubber Black tyre is a Black one), or -1
## where BrickLink has none known, which is left off and never guessed.
func bricklink_colour(code: int) -> int:
	var found: BrickColor = colors.get(plain_code(code))
	return found.bricklink if found != null else -1


## The number [param shop] ("BrickLink" or "Rebrickable") lists a part
## under: the one LDraw records for it ("BrickLink 78c09", a ribbed hose
## 9L that LDraw numbers 71917), else LDraw's own, less a formed shape's
## "-f1", which is the same part to a shop. The shop's name in any case, as
## LDraw's authors write it: 8,704 parts say "Bricklink 3010pb029" and 5,564
## "BrickLink", and up to sellerbook (12-10) only the second was read, so a
## printed brick went on a wanted list by LDraw's number, which BrickLink
## does not know (by_shop always read both).
func shop_part(part_id: String, shop: String) -> String:
	var info: PartInfo = parts.get(part_id)
	if info != null:
		var prefix: String = shop.to_lower() + " "
		for word: String in info.keywords:
			if word.to_lower().begins_with(prefix) and word.get_slice_count(" ") == 2:
				return word.get_slice(" ", 1)
	var formed: int = part_id.rfind("-f")
	if formed > 0 and part_id.substr(formed + 2).is_valid_int():
		return part_id.substr(0, formed)
	return part_id


## The part here a shop's number names, or "": the part that carries it as
## its "BrickLink 3062" keyword (3062b; LDraw records the shop's number where
## it is not LDraw's own), else the part numbered so, else the same mould
## under a letter, as the part made now in that shape (current). How a
## photo's BrickLink numbers become parts (Brickognize).
func by_shop(number: String, shop: String = "BrickLink") -> String:
	var wanted: String = number.strip_edges().to_lower()
	if wanted.is_empty():
		return ""
	if not _by_shop.has(shop):
		var named: Dictionary = {}
		var prefix: String = shop.to_lower() + " "
		for id: String in parts:
			var info: PartInfo = parts[id]
			if info.is_redirect():
				continue
			for word: String in info.keywords:
				if word.to_lower().begins_with(prefix) and word.get_slice_count(" ") == 2:
					var theirs: String = word.get_slice(" ", 1).to_lower()
					# Two parts named so: the shorter number, the plain mould.
					if not named.has(theirs) or id.length() < str(named[theirs]).length():
						named[theirs] = id
		_by_shop[shop] = named
	var found: String = str((_by_shop[shop] as Dictionary).get(wanted, ""))
	if found.is_empty():
		for id: String in [wanted, wanted + "b", wanted + "a", wanted + "c"]:
			if parts.has(id):
				found = id
				break
	return "" if found.is_empty() else current(found)


## Shop -> {its number, in lower case -> the part here} (by_shop).
var _by_shop: Dictionary = {}


## What a part is, without its geometry.
class PartInfo extends RefCounted:
	var id: String              ## LDraw number, e.g. "3001"
	var name: String            ## "Brick  2 x  4"
	var category: String
	var kind: String            ## Part / Shortcut / Part Alias / ...
	var mesh_hash: String       ## names the .lbm file
	var triangles: int
	var size: Vector3           ## LDU
	var bounds: AABB
	var stud_count: int
	var socket_count: int
	var box_count: int
	var recolourable: bool
	var unofficial: bool
	## False when this build ships no geometry for the part, which is the
	## normal case on the web for anything outside the pack.
	var packed: bool = true
	## False when the part cannot be had at all in this build — not
	## shipped and not served. The difference matters: an unpacked part
	## is a short wait, an unreachable one is a dead end, and only the
	## second should be hidden.
	var reachable: bool = true
	## False when this build has no exact shape for the part (Exact): BrickNet
	## has none, or none was made for its mesh. The web pack says so
	## (tools/web_pack.py mark_exact), so nothing asks storage for a file that
	## is not there. The desktop's catalogue does not say; it reads its own
	## folder.
	var exact: bool = true
	## When this id is only a redirect, the part it was renamed to. 1,160
	## entries in the library are stubs like "~Moved to 3665": they render
	## correctly, because each forwards to its target, but they are not
	## things anyone should be offered.
	var moved_to: String = ""
	## And where the stub puts that part, in the stub's own frame: a turn or
	## a shift for 68 of them (3139, a tyre, forwards to 3139b a quarter
	## turn round), the identity for the rest.
	var moved_by: Transform3D = Transform3D.IDENTITY
	## And the colour the stub draws that part in, whatever it is placed in:
	## 15 for 86037a and 86037b, 47 for s9 and s10, 0 for 889c01; -1 for the
	## rest, which draw it in the colour they are placed in.
	var moved_colour: int = -1

	## The one colour LDraw draws it in whatever it is placed in, for one of
	## its "physical colour" parts (303923, a slope brick in blue, kept for
	## old files); -1 for every other part.
	var fixed_colour: int = -1

	func is_redirect() -> bool:
		return not moved_to.is_empty()

	## The colours LEGO really moulded this part in, as LDraw codes, and
	## the subset still appearing in sets since PartLibrary.recent_since.
	## Empty means nobody knows: two thirds of the library has no
	## inventory data behind it, so emptiness is never evidence.
	var colors: PackedInt32Array
	var colors_recent: PackedInt32Array
	## How many catalogued sets this part is in. Zero means nobody knows
	## — four fifths of the library does not join to a set inventory — so
	## it may never be read as "never used", only as "not known to be a
	## staple". What a name cannot tell you: 3062b, the 1x1 round brick,
	## is in 4,496 sets and 71075a is in seventeen, and both are named
	## like the ordinary thing.
	var in_sets: int = 0
	## In how many sets the set inventories have it, and how many pieces of
	## it they hold in all (assets/ldraw/part_usage.json): prints and a
	## figure's parts too, which in_sets does not reach. Zero is silence.
	var used_in: int = 0
	var pieces: int = 0
	## For an assembly LDraw draws whole ("Window 1 x 2 x 3 without Sill w/
	## Trans-Clear Glass (Complete)", 60593c01), the part it is built on:
	## 60593. Empty for every other part.
	var whole_of: String = ""
	var _whole: PartInfo = null
	## Which listing of the parts bin it was last in (PartsBin._fold), so a
	## print is folded under its part only when the part is listed too.
	var listed_in: int = 0

	## The part it is a print, a stickered version or an assembly of, or null.
	func folds_under() -> PartInfo:
		return _plain if _plain != null else _whole

	## How much real sets use it: the sets it is in and, for half as much,
	## the pieces of it they hold, each counted logarithmically, since a part
	## in ten sets against one in a hundred matters and five thousand against
	## nine does not. 2780, the black friction pin, is in as many sets as
	## 43093 and in two and a half times its pieces. An assembly no set lists
	## whole, which the inventories list as its parts, is used as its part is.
	## Zero when nothing is known, which is never evidence of disuse.
	func commonness() -> float:
		var sets: int = maxi(used_in, in_sets)
		if sets <= 0:
			# A hair under its part's, so the part itself is listed first.
			return 0.0 if _whole == null else _whole.commonness() * 0.999
		return log(1.0 + sets) + 0.5 * log(1.0 + maxi(pieces, sets))
	## The years this part first and last appeared in a catalogued set.
	var first_year: int = 0
	var last_year: int = 0
	## True when `colors` is known to be short: the part was made in a
	## Rebrickable colour the join cannot name in LDraw terms (HO, vintage,
	## Clikits and the like — sixty-one of them), or its list comes from
	## element numbers alone with no set inventory behind it. Nothing may
	## read a gap in a short list as proof the colour was never made.
	var colors_partial: bool = false

	## Whether anything is known about what this part was moulded in.
	func availability_known() -> bool:
		return not colors.is_empty()

	## Whether this part is known *never* to have been made in a colour.
	## Deliberately hard to get a true out of: it wants a colour list
	## that is both present and complete. Everything else is silence,
	## because telling a designer a part does not exist in a colour it
	## does exist in costs more than saying nothing.
	##
	## A code is asked as every colour it may be (PartLibrary.made_as), and
	## made in it when any mould of the part was ([member mould_colors]).
	## Asked as it was typed, every tyre of the gallery's real sets was never
	## made in Rubber Black, and 3665a in Green, which 5891-1 has (tested301).
	func never_made_in(code: int) -> bool:
		if colors.is_empty() or colors_partial:
			return false
		for made: Variant in PartLibrary.made_as.get(code, [code]):
			if colors.has(made) or mould_colors.has(made):
				return false
		return true

	## The colours the part's other moulds were made in: 3665a and 3665b
	## are one inverted slope to a builder, which LDraw and Rebrickable
	## number apart each their own way, and an older file's 3665 is LDraw's
	## 3665a now and Rebrickable's 3665 still. Empty for most parts.
	var mould_colors: PackedInt32Array

	## Whether the part has been in a set recently enough to buy. Only
	## meaningful when something is known about it at all.
	func still_made() -> bool:
		return not colors_recent.is_empty()
	var keywords: PackedStringArray
	## The words set inventories name it by that its name does not have
	## (assets/ldraw/part_names.json): "curved macaroni" on 27507, Tile 4 x 4
	## Corner Round. Searched as its name is.
	var also_called: String = ""
	## And the size they name it by, where its name gives none or another:
	## "1 x 5" for 32316, Technic Beam 5. Searched as its name's is.
	var also_size: String = ""
	## Counts by connector kind. The connectors themselves live in the
	## .lbm beside the geometry and arrive with it; keeping them here took
	## the catalogue past 25 MB, to answer questions about parts nobody
	## had placed.
	var connector_counts: Dictionary = {}
	## True for a part made in the element maker rather than moulded by
	## LEGO. Its category is "Custom", so the bin shows them together;
	## [member ldraw_category] is what its own header says it is.
	var custom: bool = false
	var ldraw_category: String = ""
	## Where a custom part shipped in the catalogue keeps its LDraw source,
	## under the asset root (tools/build_custom.py --into).
	var source_path: String = ""
	## For a model file's own copy of a part LEGO made, drawn as that part
	## is (CustomParts.copy_of): the part's id, whose joints, cover and
	## exact shape it is read with. Empty for every other part.
	var copy_of: String = ""

	## What kind of part this is to the LDraw world: a custom tile is a
	## Tile, whatever the bin files it under.
	func family_category() -> String:
		return ldraw_category if custom and not ldraw_category.is_empty() else category

	func has_connector(kind: String) -> bool:
		return int(connector_counts.get(kind, 0)) > 0

	## What is on the part besides plastic, as bits: a print, which LDraw
	## names a Pattern; a sticker put on it, which LDraw files as a Sticker
	## Shortcut; or, alone, a sticker itself. Forty-nine parts have a print
	## and a sticker both.
	const PRINTED := 1
	const STICKERED := 2
	const STICKER := 4

	## Which of those it is, read from what LDraw calls it, 0 for plain.
	func decor() -> int:
		if _decor < 0:
			_decor = PartLibrary.decor_of(name, category)
		return _decor

	## The plain part a print or a stickered part is a version of: 3623
	## for 3623pt1, 3068b for 3068bd2j. Empty for a plain part and for the
	## 584 decorated parts whose plain part the catalogue does not have.
	var print_of: String = ""
	var _plain: PartInfo = null
	var _printed: String = ""
	var _decor: int = -1

	## What is printed or stuck on it: the words of its name the plain
	## part's has not got, '"PORSCHE" First Half' for 3623pt1, or what
	## follows the first "with" when there is no plain part.
	##
	## Not the name less the plain one's from the front: 1995p01 is "Flame
	## / Vapor Trail 3 x 12 with Axle Hole and Bright Light Yellow Marbled
	## Core", 1995 the same without the colour, and the whole name left in
	## made it a print of a flame.
	func printed() -> String:
		if not _printed.is_empty() or decor() == 0:
			return _printed
		var words: PackedStringArray = name.split(" ", false)
		if _plain != null:
			var plain_words: PackedStringArray = _plain.name.to_lower().split(" ", false)
			var kept := PackedStringArray()
			for word: String in words:
				if not plain_words.has(word.to_lower()):
					kept.append(word)
			words = kept
		elif name.contains(" with "):
			words = name.substr(name.find(" with ")).split(" ", false)
		if not words.is_empty() and words[0].to_lower() == "with":
			words = words.slice(1)
		if not words.is_empty() \
				and words[-1].to_lower() in ["pattern", "patt.", "sticker", "stickers"]:
			words = words.slice(0, -1)
		_printed = " ".join(words)
		return _printed
	var _own: String = ""
	var _keyed: String = ""

	## The words a search finds it by, lowercase: its number, name and
	## category, and "print" or "sticker" for what is on it, which LDraw's
	## names say as Pattern and Sticker and a builder says as print.
	func own_words() -> String:
		if _own.is_empty():
			_own = own_words_now()
		return _own

	## [method own_words] worked out and not kept: what the search's index is
	## made of on a thread of its own, which must write nothing a part holds.
	func own_words_now() -> String:
		var on: int = PartLibrary.decor_of(name, category)
		var words: String = "%s %s %s" % [id, name, category]
		if on & PRINTED:
			words += " print"
		if on & (STICKERED | STICKER):
			words += " sticker"
		return words.to_lower()

	## Its !KEYWORDS, lowercase: what it was made for ("Porsche", "Speed
	## Champions"), the sets it came in and its numbers at the shops, less
	## the shops' names. "brick" is in every one of those, and with them
	## a search for "brick" found 17,039 parts where it had found 3,633.
	func keyword_words() -> String:
		if _keyed.is_empty() and not keywords.is_empty():
			_keyed = keyword_words_now()
		return _keyed

	## [method keyword_words] worked out and not kept (own_words_now).
	func keyword_words_now() -> String:
		var words := PackedStringArray()
		for keyword: String in keywords:
			var word: String = keyword.to_lower()
			for shop: String in NOT_WORDS:
				if word.begins_with(shop):
					word = word.substr(shop.length())
					break
			words.append(word)
		return " ".join(words)

	const NOT_WORDS: Array[String] = ["bricklink ", "rebrickable ", "brickowl ",
		"brick owl ", "brickset ", "set "]

	## Footprint in whole studs, rounded up. Useful for sorting and for
	## the assistant's reasoning; not a substitute for real collision.
	func footprint_studs() -> Vector2i:
		return Vector2i(
			maxi(1, ceili((size.x - BrickLattice.CLEARANCE) / 20.0)),
			maxi(1, ceili((size.z - BrickLattice.CLEARANCE) / 20.0)))


## A colour the palette knows about.
class BrickColor extends RefCounted:
	## How the plastic is drawn. The shader reads this number per brick
	## (plastic_body.gdshaderinc, FINISH_*), so the two lists are one list
	## and the order matters.
	enum Finish {
		PLASTIC, CHROME, METAL, PEARL, SPECKLE, GLITTER, OPAL, GLOW,
		FLUORESCENT, RUBBER, FABRIC, MILKY,
	}

	var code: int
	var name: String
	var rgb: Color
	## The colour the renderer draws, which is rgb but for black: see
	## PartLibrary.shown_for(). Drawing only — a parts list, an export and
	## the mosaic's matching all keep to rgb.
	var shown: Color
	var edge: Color
	var alpha: int
	var finish: String          ## solid / transparent / chrome / ...
	## The LDConfig section it is declared in: "solid", "transparent",
	## "rubber", "internal common material", ...
	var group: String = ""
	## LEGO's own name and numbers, from LDConfig: LDraw's Light Bluish
	## Grey is LEGO's Medium Stone Grey, 194. Empty where LDConfig gives
	## none.
	var lego_name: String = ""
	var lego_ids: PackedInt32Array = PackedInt32Array()
	## Rebrickable's number for it, or -1 where the join reaches none.
	var rebrickable_id: int = -1
	## BrickLink's number for it (colors.json, from
	## tools/bricklink_colours.py), or -1 where BrickLink has none known.
	var bricklink: int = -1
	## The years it was in catalogued sets, and in how many. Zero when
	## nothing is known, which is never evidence it was not made.
	var first_year: int = 0
	var last_year: int = 0
	var sets: int = 0
	## In sets of the last couple of years, by Rebrickable's inventories.
	var current: bool = false
	## For a rubber or canvas colour, the ordinary colour it is — what a
	## shop and Rebrickable file a black tyre under. Otherwise its own code.
	var plain_code: int = 0
	## LDConfig's LUMINANCE, 0-255: how much the plastic gives off light.
	var luminance: int = 0
	## The second colour in the plastic — a speckle's or a glitter's
	## flecks — and how much of the surface it covers. From LDConfig's
	## MATERIAL line; black and nothing for most colours.
	var fleck: Color = Color.BLACK
	var fleck_fraction: float = 0.0
	var drawn_as: int = Finish.PLASTIC
	## What BrickWorld hands the shader for every brick in this colour:
	## the fleck colour, and the finish number plus the fleck fraction in
	## the fourth channel. Packed once here rather than per brick.
	var instance_custom: Color = Color(0, 0, 0, 0)

	## Fill in instance_custom from the finish and the fleck. The fraction
	## is kept below one so the finish number survives in the integer
	## part, which the Compatibility renderer carries as a half float.
	func pack_finish() -> void:
		instance_custom = Color(fleck.r, fleck.g, fleck.b,
			float(drawn_as) + minf(fleck_fraction, 0.95))

	## Whether it is drawn see-through. Glow-in-the-dark plastic is filed
	## at alpha 245 and is milky-opaque in the hand ("Glow In Dark
	## Opaque" is its name); drawn transparent it was a ghost of a brick.
	func is_transparent() -> bool:
		return alpha < 255 and not (drawn_as == Finish.GLOW and alpha >= 240)

	## What it is, said the way a builder would: "chrome", "glitter".
	func finish_name() -> String:
		if drawn_as == Finish.PLASTIC and is_transparent():
			return "transparent"
		return FINISH_NAMES[drawn_as]

	## Whether a part can be this colour. 16 and 24 are LDraw's "inherit"
	## codes, and the rest of LDConfig's internal section is sticker film
	## and electrical contacts; "obsolete" is a code LDraw retired. They
	## are in the palette because LDConfig declares them, and nothing
	## should be built in them.
	func is_plastic() -> bool:
		return group != "internal common material" and group != "obsolete"


const FINISH_NAMES: Array[String] = [
	"solid", "chrome", "metallic", "pearl", "speckle", "glitter",
	"opal", "glow in the dark", "fluorescent", "rubber", "fabric", "milky",
]


## What the renderer draws for a palette value: the value itself, except
## for black.
##
## LDraw's black is #1B2A34 and LEGO's own is #05131D, both blue-blacks,
## chosen so black reads as black on a screen with nothing around it.
## Lit, which every face in the app is, the dark is what the light lifts
## and the blue is what is left: a black tower read as navy. So plastic
## both dark and nearly grey — which is the black family and nothing
## else in the palette — keeps its lightness and loses most of its tint.
## A real colour that is dark is not nearly grey: Dark Blue and Dark
## Brown are untouched.
static func shown_for(rgb: Color) -> Color:
	var lab: Vector3 = Mosaic._oklab(rgb)
	if lab.x >= 0.35 or Vector2(lab.y, lab.z).length() >= 0.04:
		return rgb
	var drawn: Color = Mosaic._from_oklab(
		Vector3(lab.x, lab.y * 0.25, lab.z * 0.25)).linear_to_srgb()
	return Color(clampf(drawn.r, 0.0, 1.0), clampf(drawn.g, 0.0, 1.0),
		clampf(drawn.b, 0.0, 1.0), rgb.a)


## How a colour's plastic is drawn, from what LDConfig says of it.
##
## LDConfig names chrome, metal, pearl, rubber and the rest as finishes,
## and carries glitter and speckle as a MATERIAL with its own colour.
## Two it does not name, and both are visibly their own plastic: the
## trans-neon colours fluoresce, and milky white scatters light like a
## lampshade. Those are known by name, which is how LEGO tells them apart.
static func finish_for(finish: String, name: String, material_kind: String) -> int:
	match finish:
		"chrome":
			return BrickColor.Finish.CHROME
		"metal":
			return BrickColor.Finish.METAL
		"pearlescent":
			return BrickColor.Finish.PEARL
		"speckle":
			return BrickColor.Finish.SPECKLE
		"glitter":
			return BrickColor.Finish.GLITTER
		"opalescent":
			return BrickColor.Finish.OPAL
		"glow":
			return BrickColor.Finish.GLOW
		"rubber":
			return BrickColor.Finish.RUBBER
		"fabric":
			return BrickColor.Finish.FABRIC
	if material_kind == "glitter":
		return BrickColor.Finish.GLITTER
	if material_kind == "speckle":
		return BrickColor.Finish.SPECKLE
	if name.contains("Neon"):
		return BrickColor.Finish.FLUORESCENT
	if name.contains("Milky"):
		return BrickColor.Finish.MILKY
	return BrickColor.Finish.PLASTIC


## Where a part's geometry is fetched from when this build does not
## carry it. Set at start-up: on the web it is the deployment root, or
## wherever the deployment says the geometry lives, because the library
## is larger than a deployment can hold as files.
var remote_parts: String = "":
	set(value):
		remote_parts = value
		if not value.is_empty():
			_release_waiting()

## Parts asked for before the deployment said where geometry lives.
var _waiting: PackedStringArray = PackedStringArray()

var parts: Dictionary = {}          ## String id -> PartInfo
var colors: Dictionary = {}         ## int code -> BrickColor
var _ordered_ids: PackedStringArray = PackedStringArray()
## The year from which PartInfo.colors_recent counts as current, and
## where the availability data came from. Zero when the catalogue was
## built without it, which a clone that has not fetched the tables is.
var recent_since: int = 0
var availability_source: String = ""
## What a real LEGO set of a given size is made of, measured over every
## catalogued set. Each band is {from, to, sets, lots, shapes,
## most_of_one, colours}. Empty when the catalogue was built without the
## Rebrickable tables.
var set_norms: Array = []
## Word -> what real sets of that kind are built from:
## {sets, parts: [[id, lift]], colors: [[code, lift]], props: [...]}.
## A "kind" is a word in a real set's name, which is crude and is also
## what a brief says. Lift rather than count, so the answer is what is
## characteristic of castle sets and not the plates every set is made
## of. Empty when the catalogue was built without the Rebrickable
## tables. A catalogue read from its columns (the web's) has them in a file
## of their own beside it, read the first time either is asked
## ([method _read_kinds]). Kept in [member _kinds]: a version of the library
## ([method _version]) copies that, and never reads these, so it never reads
## the file (on the web before the late code, it held the page for it).
var kinds: Dictionary:
	get:
		if not _kinds_at.is_empty():
			_read_kinds()
		return _kinds
	set(value):
		_kinds = value
var kinds_measured_over: int:
	get:
		if not _kinds_at.is_empty():
			_read_kinds()
		return _kinds_over
	set(value):
		_kinds_over = value
var _kinds: Dictionary = {}
var _kinds_over: int = 0
## Where [constant KINDS] is while it is still to be read: beside a catalogue
## read from its columns, which leave the kinds out.
var _kinds_at: String = ""
var _kinds_lock := Mutex.new()
## The members read through an accessor, which a version copies the fields
## of instead ([method _version]).
const _READ_THROUGH: PackedStringArray = ["kinds", "kinds_measured_over"]
## Part and colour -> the LEGO element number to order, read from
## elements.json the first time anything asks. Its own file and loaded
## on demand because it is 0.8 MB that only a parts list needs, where
## the catalogue is loaded at start-up by everything.
var _elements: Dictionary = {}
## Element number -> "part/colour", every element known (part_of_element).
var _by_element: Dictionary = {}
var _looked_for_elements: bool = false
var _elements_lock := Mutex.new()
## The frame elements.json was last looked for and not there (elements_here).
var _elements_missed_at: int = -1
var _mesh_cache: Dictionary = {}    ## String hash -> Lbm.PartMesh
var _missing: Dictionary = {}       ## hashes already reported, to log once
## hash -> the part ids that asked for it, while it is fetched or waits to be
## asked again ([constant RETRY_AFTER]), so nothing fetches twice.
var _fetching: Dictionary = {}
## Waiting their turn. The parts bin asks for a thumbnail per visible
## cell, so without a ceiling a single scroll opens a hundred connections
## at once and every one of them finishes later than it would have.
var _queued_fetches: PackedStringArray = PackedStringArray()
var _fetch_host: Node = null

## Emitted when a part fetched from the network is ready to place.
signal fetched(part_id: String)
## Emitted when one cannot be had at all, asked again where that may help.
signal fetch_failed(part_id: String, reason: String)

## Emitted once the catalogue is parsed and the library is usable.
signal loaded(part_count: int)


func load_catalogue(path: String = "") -> bool:
	if path.is_empty():
		path = _resolve_root() + "catalogue.json"
	# The web ships the catalogue as columns alone (COLUMNS): read those
	# where the text is not.
	var columns: String = path.get_base_dir().path_join(COLUMNS)
	_kinds_at = ""
	if path.get_file() == COLUMNS or (path.get_file() == "catalogue.json"
			and not FileAccess.file_exists(path) and FileAccess.file_exists(columns)):
		# The kinds of build in their own file beside them (KINDS).
		_kinds_at = columns.get_base_dir().path_join(KINDS)
		# Its columns let go before the indexes are made (_catalogue_read).
		if not _read_columns_file(columns):
			push_error("part library: %s is not a catalogue this build reads" % columns)
			return false
		return _catalogue_read()
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("part library: no catalogue at %s — run tools/build_meshes.py" % path)
		return false

	var raw: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(raw) != TYPE_DICTIONARY:
		push_error("part library: catalogue at %s is not valid JSON" % path)
		return false

	var document: Dictionary = raw
	_read_head(document)
	var entries: Array = document.get("parts", [])
	for entry: Variant in entries:
		var info: PartInfo = _read_part(entry)
		parts[info.id] = info
		_ordered_ids.append(info.id)
	return _catalogue_read()


## What a catalogue says beside its parts: the set norms, the kinds of
## build, and where availability comes from. A catalogue.json's own
## fields, which its columns (columns_of) keep as they are, but for the
## kinds, in their own file beside them (KINDS).
func _read_head(document: Dictionary) -> void:
	var norms: Dictionary = document.get("set_norms", {})
	var bands: Variant = norms.get("bands", [])
	if typeof(bands) == TYPE_ARRAY:
		set_norms = bands
	if document.has("kinds"):
		_kinds_at = ""
		_kinds_from(document.get("kinds"))
	var made: Dictionary = document.get("availability", {})
	recent_since = int(made.get("recent_since", 0))
	availability_source = str(made.get("source", ""))


## A catalogue's "kinds" ({kinds, measured_over}) as [member kinds] keeps them.
func _kinds_from(builds: Variant) -> void:
	if typeof(builds) != TYPE_DICTIONARY:
		return
	var by_word: Variant = (builds as Dictionary).get("kinds", {})
	if typeof(by_word) == TYPE_DICTIONARY:
		_kinds = by_word
		_kinds_over = int((builds as Dictionary).get("measured_over", 0))


## [constant KINDS], the first time the kinds are asked of a catalogue read
## from its columns. On the web it comes with the code after the start
## (pck_split.AFTER_THE_START): only the assistant reads the kinds, and it is
## in that code, so it is here by then; asked sooner, it waits for it as a
## late class does (WebPacks.code_for). Any thread.
func _read_kinds() -> void:
	var path: String = _kinds_at
	WebPacks.code_for(path)
	_kinds_lock.lock()
	# Cleared once they are in: another thread that finds it clear reads them.
	if not _kinds_at.is_empty():
		if FileAccess.file_exists(path):
			_kinds_from(bytes_to_var(FileAccess.get_file_as_bytes(path)))
		_kinds_at = ""
	_kinds_lock.unlock()


## The indexes over the parts once they are read, however they were.
func _catalogue_read() -> bool:
	_index_prints()
	_read_names()
	_read_usage()
	_index_wholes()
	_index_moulds()
	_search_index = null
	_current_lock.lock()
	_current_of.clear()
	_superseded = {}
	_current_lock.unlock()
	# A spare of the parts read before holds none of these.
	_spare = {}
	_spare_ready = false
	_spare_at = -1

	_load_colors()
	# A moved number's words name the part it moved to (PartWords.shown):
	# the catalogue just read is the one asked.
	PartWords.name_of = _name_of
	Wake.all("part")
	loaded.emit(parts.size())
	return true


## What set inventories call each part, where LDraw's name says otherwise
## (tools/part_names.py). Without the file a part is searched by its own name.
const NAMES := "res://assets/ldraw/part_names.json"


func _read_names() -> void:
	if not FileAccess.file_exists(NAMES):
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(NAMES))
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var words: Dictionary = (raw as Dictionary).get("words", {})
	for id: Variant in words:
		var info: PartInfo = parts.get(id)
		if info != null:
			info.also_called = str(words[id])
	var sizes: Dictionary = (raw as Dictionary).get("sizes", {})
	for id: Variant in sizes:
		var info: PartInfo = parts.get(id)
		if info != null:
			info.also_size = str(sizes[id])


## How much the set inventories use each part (tools/part_usage.py). Without
## the file the catalogue's in_sets is all a search knows.
const USAGE := "res://assets/ldraw/part_usage.json"


func _read_usage() -> void:
	if not FileAccess.file_exists(USAGE):
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(USAGE))
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var used: Dictionary = (raw as Dictionary).get("parts", {})
	for id: Variant in used:
		var info: PartInfo = parts.get(id)
		var pair: Variant = used[id]
		if info != null and pair is Array and (pair as Array).size() == 2:
			info.used_in = int(pair[0])
			info.pieces = int(pair[1])


## In how many sets each part comes in each colour, beside the set
## inventories (tools/collection_data.py): 64 files of {"parts": {id:
## [colour, sets, colour, sets, ...]}}, a part in the file [method
## colour_shard_of] says. Not in the start: for every part they are 104 kB
## (brotli) a first visit would wait for, for a tooltip. The desktop reads
## a part's file from its own; the web fetches it from the deployment's
## /sets/, as a typed set's shard is (SetInventories).
const COLOUR_SETS := "res://assets/generated/sets/colours_%02d.json"
const COLOUR_SHARDS := 64
## A part and colour in this many sets or fewer is rare in it, as
## BrickMissing has it: a lost one is hard to replace.
const RARE_IN := 3

## A part's colours file came in, or would not: ask again what was -1.
signal colour_sets_came

## File number -> {part id -> {colour -> sets}}; false while it is on its
## way, or when it could not be had.
var _colour_sets: Dictionary = {}


## Which colours file a part is in: SetInventories.shard_of's sum, in 64.
## tools/collection_data.py colour_shard_of is the same, and the two must
## agree, or a part's counts are looked for in the wrong file and are none.
static func colour_shard_of(part_id: String) -> int:
	var h: int = 0
	for byte: int in part_id.strip_edges().to_lower().to_utf8_buffer():
		h = (h * 31 + byte) % 1000003
	return h % COLOUR_SHARDS


## In how many sets [param part_id] comes in [param code], by Rebrickable's
## inventories: a set's own parts and its figures', not a spare alone, not
## what a pack has only by holding another set, and none of Rebrickable's
## database sets. A part moved to another number is counted as that one, and
## a code as itself or its plain colour: a tyre in Rubber Black is in the
## sets with a Black one. Not made_as's other leg: the counts are LDraw codes
## already, and LDraw's Olive Green is Rebrickable's 326, which would give
## Yellowish Green (326) Olive Green's sets. 0 when no set is known to have
## it, which is silence, not evidence. -1 while its file is still to come: asked for
## here, and [signal colour_sets_came] says when to ask again.
func sets_in_colour(part_id: String, code: int) -> int:
	var info: PartInfo = parts.get(part_id)
	if info != null and info.is_redirect():
		part_id = info.moved_to
	var file: int = colour_shard_of(part_id)
	var held: Variant = _colour_sets.get(file)
	if held == null:
		_read_colour_sets(file)
		held = _colour_sets.get(file)
	if not held is Dictionary:
		return -1 if held == null or _colour_sets_out.has(file) else 0
	var row: Dictionary = (held as Dictionary).get(part_id, {})
	var most: int = int(row.get(code, 0))
	var color: BrickColor = colors.get(code)
	if color != null and color.plain_code != code:
		most = maxi(most, int(row.get(color.plain_code, 0)))
	return most


## The most sets [param part_id] comes in, in any one colour, by the same
## inventories as [method sets_in_colour]: 0 when no set is known to have
## it, -1 while its file is still to come. One read of its row, where asking
## every colour in turn was 400 reads (rsfix: the parts list's rare count).
func most_sets(part_id: String) -> int:
	var info: PartInfo = parts.get(part_id)
	if info != null and info.is_redirect():
		part_id = info.moved_to
	var file: int = colour_shard_of(part_id)
	var held: Variant = _colour_sets.get(file)
	if held == null:
		_read_colour_sets(file)
		held = _colour_sets.get(file)
	if not held is Dictionary:
		return -1 if held == null or _colour_sets_out.has(file) else 0
	var most: int = 0
	var row: Dictionary = (held as Dictionary).get(part_id, {})
	for code: Variant in row:
		most = maxi(most, int(row[code]))
	return most


## Every colour [param part_id] comes in by the same inventories as
## [method sets_in_colour], {colour code -> sets}, in one read of its row: the
## parts browser's part in hand lists its colours by it. Null while its file
## is still to come ([signal colour_sets_came] says when to ask again), empty
## when no set is known to have it.
func colour_sets_of(part_id: String) -> Variant:
	var info: PartInfo = parts.get(part_id)
	if info != null and info.is_redirect():
		part_id = info.moved_to
	var file: int = colour_shard_of(part_id)
	var held: Variant = _colour_sets.get(file)
	if held == null:
		_read_colour_sets(file)
		held = _colour_sets.get(file)
	if not held is Dictionary:
		return null if held == null or _colour_sets_out.has(file) else {}
	return (held as Dictionary).get(part_id, {})


## The colours files still on their way, by number.
var _colour_sets_out: Dictionary = {}


func _read_colour_sets(file: int) -> void:
	var path: String = COLOUR_SETS % file
	if not OS.has_feature("web") or FileAccess.file_exists(path):
		_colour_sets[file] = _colour_rows(FileAccess.get_file_as_string(path).to_utf8_buffer())
		return
	_colour_sets[file] = false
	_colour_sets_out[file] = true
	var url: String = Deployment.api_base() + "/sets/" + path.get_file()
	if not _ask(url, func(status: int, body: PackedByteArray) -> void:
			_colour_sets_out.erase(file)
			_colour_sets[file] = _colour_rows(body) if status == 200 else false
			colour_sets_came.emit()):
		_colour_sets_out.erase(file)


## A colours file's parts, each {colour -> sets}; false for one that does not read.
static func _colour_rows(body: PackedByteArray) -> Variant:
	var raw: Variant = JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	if not raw is Dictionary or not (raw as Dictionary).get("parts") is Dictionary:
		return false
	var out: Dictionary = {}
	var rows: Dictionary = (raw as Dictionary)["parts"]
	for id: Variant in rows:
		var pairs: Array = rows[id] if rows[id] is Array else []
		var row: Dictionary = {}
		for at: int in range(0, pairs.size() - 1, 2):
			row[int(pairs[at])] = int(pairs[at + 1])
		out[str(id)] = row
	return out


## A part with the number of another and cNN after it is that part made
## whole: 60593c01 the window 60593 with its glass, 56145c03 a rim with its
## tyre, 73194c01 a door with its glass. Only of a plain part LDraw keeps for
## use, and not of a sticker (a sticker "formed" to a slope is one too).
static var WHOLE_NUMBER := RegEx.create_from_string("^(.+?)c\\d\\d$")

## Part -> the assemblies built on it, by number.
var _wholes: Dictionary = {}


func _index_wholes() -> void:
	_wholes.clear()
	for id: String in _ordered_ids:
		if not id.contains("c"):
			continue
		var found: RegExMatch = WHOLE_NUMBER.search(id)
		if found == null:
			continue
		var info: PartInfo = parts[id]
		var base: PartInfo = parts.get(found.get_string(1))
		if base == null or base.is_redirect() or info.is_redirect() or base.decor() != 0 \
				or is_stale(base) or is_stale(info) or base.category.begins_with("Sticker"):
			continue
		info.whole_of = base.id
		info._whole = base
		if not _wholes.has(base.id):
			_wholes[base.id] = []
		(_wholes[base.id] as Array).append(id)


## A part number with a mould letter: 3665a, 3665b.
static var MOULD_NUMBER := RegEx.create_from_string("^([ux]?\\d+)[a-z]$")


## Each part's [member PartInfo.mould_colors]: the colours of the parts
## numbered as it is but for a mould letter, itself among them. And
## [method moulds_of]'s index, kept from the same pass (rsfix: RareSwap built
## its own over every part, 122-178 ms, on the first rare row pressed).
func _index_moulds() -> void:
	var by_number: Dictionary = {}
	_moulds_by_number.clear()
	for id: String in _ordered_ids:
		var info: PartInfo = parts[id]
		info.mould_colors = PackedInt32Array()
		if info.colors.is_empty() or info.is_redirect():
			continue
		var found: RegExMatch = MOULD_NUMBER.search(id)
		var number: String = found.get_string(1) if found != null else id
		if not by_number.has(number):
			by_number[number] = []
		(by_number[number] as Array).append(info)
	for number: String in by_number:
		var moulds: Array = by_number[number]
		if moulds.size() < 2:
			continue
		var all: Dictionary = {}
		var ids := PackedStringArray()
		for info: PartInfo in moulds:
			ids.append(info.id)
			for code: int in info.colors:
				all[code] = true
		for info: PartInfo in moulds:
			info.mould_colors = PackedInt32Array(all.keys())
		_moulds_by_number[number] = ids


## Number -> the parts made in it, by mould letter or none, where there are
## two or more: "3794" -> 3794a, 3794b. A redirect is left out.
var _moulds_by_number: Dictionary = {}


## The parts numbered [param number] but for a mould letter ("3665" for
## 3665a and 3665b), in catalogue order; empty where there is only one.
func moulds_of(number: String) -> PackedStringArray:
	return _moulds_by_number.get(number, PackedStringArray())


## The assemblies LDraw draws whole that are built on [param id]: 60593c01
## for 60593. Empty for most parts.
func wholes_of(id: String) -> PackedStringArray:
	return PackedStringArray(_wholes.get(id, []))


func _read_part(entry: Dictionary) -> PartInfo:
	var info: PartInfo = PartInfo.new()
	info.id = entry.get("id", "")
	info.name = entry.get("name", "")
	info.category = entry.get("category", "")
	info.kind = entry.get("kind", "Part")
	info.mesh_hash = entry.get("mesh", "")
	info.triangles = int(entry.get("triangles", 0))
	info.stud_count = int(entry.get("stud_count", 0))
	info.socket_count = int(entry.get("socket_count", 0))
	info.box_count = int(entry.get("box_count", 0))
	var counts: Variant = entry.get("connector_counts", {})
	if typeof(counts) == TYPE_DICTIONARY:
		info.connector_counts = counts
	info.in_sets = int(entry.get("in_sets", 0))
	info.recolourable = bool(entry.get("recolourable", true))
	var fixed: Array = entry.get("fixed_colors", [])
	if fixed.size() == 1 and not info.recolourable and info.kind.contains("Physical_Colour"):
		info.fixed_colour = int(fixed[0])
	info.packed = bool(entry.get("packed", true))
	info.reachable = bool(entry.get("reachable", true))
	info.exact = bool(entry.get("exact", true))
	info.moved_to = entry.get("moved_to", "")
	var moved_by: Variant = entry.get("moved_by", [])
	if moved_by is Array and (moved_by as Array).size() == 12:
		info.moved_by = LdrModel.to_transform(PackedFloat64Array(moved_by))
	info.moved_colour = int(entry.get("moved_colour", -1))
	info.unofficial = bool(entry.get("unofficial", false))
	info.custom = bool(entry.get("custom", false))
	info.ldraw_category = str(entry.get("ldraw_category", ""))
	info.source_path = str(entry.get("source", ""))
	for code: Variant in entry.get("colors", []):
		info.colors.append(int(code))
	for code: Variant in entry.get("colors_recent", []):
		info.colors_recent.append(int(code))
	info.colors_partial = bool(entry.get("colors_partial", false))
	var span: Array = entry.get("years", [])
	if span.size() == 2:
		info.first_year = int(span[0])
		info.last_year = int(span[1])

	var size: Array = entry.get("size_ldu", [0, 0, 0])
	info.size = Vector3(size[0], size[1], size[2])
	var lo: Array = entry.get("bounds_min", [0, 0, 0])
	var hi: Array = entry.get("bounds_max", [0, 0, 0])
	var low := Vector3(lo[0], lo[1], lo[2])
	info.bounds = AABB(low, Vector3(hi[0], hi[1], hi[2]) - low)

	for word: Variant in entry.get("keywords", []):
		info.keywords.append(str(word))

	return info


## The web's catalogue as columns: catalogue.bin, made from the web pack's
## catalogue.json at export (src/dev/write_all_order.gd, columns_of) and
## shipped in its place. Each field of every part is one packed array, so
## reading it makes no text and no tree of dictionaries. Read as JSON, the
## 17 MB file became a 67 MB string and then a tree of 29,668 dictionaries:
## 264 MB more at its height on a desktop, gone a second later. A web page's
## Wasm memory never gives back what it grew to, so the engine kept that
## height all visit: most of the 519 MB every start grew to (webstart11,
## 2026-11-18). A file of any other format is not read.
const COLUMNS := "catalogue.bin"
const COLUMNS_FORMAT := 1
## The catalogue's kinds of build ([member kinds]), which its columns leave
## out, in a file of their own beside them ([method kinds_bytes]): only the
## assistant reads them (kinds_for, SubjectWords), and on the web they come
## with the code after the start, which the assistant is (index.code.bin,
## pck_split.AFTER_THE_START), not in the data pack the start waits for:
## 0.12 MB (brotli) of catalogue.bin's 1.65 (speed5, 2026-12-12).
const KINDS := "kinds.bin"
## The whole numbers of a part, in this order, WHOLES to a part.
const WHOLES := 9
## The yes-or-no fields of a part, one bit each.
const _RECOLOURABLE := 1
const _PACKED := 2
const _REACHABLE := 4
const _EXACT := 8
const _UNOFFICIAL := 16
const _CUSTOM := 32
const _COLORS_PARTIAL := 64


## [param document], a catalogue.json read whole, as catalogue.bin keeps it:
## each field _read_part reads, worked out as it reads it, in one packed
## array per field in the parts' order. A list of each part's (its words,
## colours, connector counts) is one array of them all and where each
## part's begin. The catalogue's own fields beside its parts are kept as
## they are.
static func columns_of(document: Dictionary) -> Dictionary:
	# Each its own: a packed array is a value, so one kept in a dictionary
	# would be appended to as a copy.
	var ids := PackedStringArray()
	var names := PackedStringArray()
	var categories := PackedStringArray()
	var kinds_of := PackedStringArray()
	var meshes := PackedStringArray()
	var moved := PackedStringArray()
	var ldraw_categories := PackedStringArray()
	var sources := PackedStringArray()
	var wholes := PackedInt32Array()
	var flags := PackedInt32Array()
	var boxes := PackedFloat32Array()
	var words := PackedStringArray()
	var word_at := PackedInt32Array([0])
	var colours := PackedInt32Array()
	var colour_at := PackedInt32Array([0])
	var recent := PackedInt32Array()
	var recent_at := PackedInt32Array([0])
	var joint_names := PackedStringArray()
	var joint_name_of: Dictionary = {}
	var joint_kind := PackedInt32Array()
	var joint_count := PackedInt32Array()
	var joint_at := PackedInt32Array([0])
	var turned := PackedInt32Array()
	var turns := PackedFloat64Array()
	var entries: Array = document.get("parts", [])
	for at: int in entries.size():
		var entry: Dictionary = entries[at]
		ids.append(str(entry.get("id", "")))
		names.append(str(entry.get("name", "")))
		categories.append(str(entry.get("category", "")))
		var kind: String = str(entry.get("kind", "Part"))
		kinds_of.append(kind)
		meshes.append(str(entry.get("mesh", "")))
		moved.append(str(entry.get("moved_to", "")))
		ldraw_categories.append(str(entry.get("ldraw_category", "")))
		sources.append(str(entry.get("source", "")))
		var recolourable: bool = bool(entry.get("recolourable", true))
		var fixed: Array = entry.get("fixed_colors", [])
		var fixed_colour: int = int(fixed[0]) \
			if fixed.size() == 1 and not recolourable and kind.contains("Physical_Colour") else -1
		var span: Array = entry.get("years", [])
		wholes.append_array([int(entry.get("triangles", 0)), int(entry.get("stud_count", 0)),
			int(entry.get("socket_count", 0)), int(entry.get("box_count", 0)), int(entry.get("in_sets", 0)),
			int(entry.get("moved_colour", -1)), int(span[0]) if span.size() == 2 else 0,
			int(span[1]) if span.size() == 2 else 0, fixed_colour])
		flags.append((_RECOLOURABLE if recolourable else 0)
			| (_PACKED if bool(entry.get("packed", true)) else 0)
			| (_REACHABLE if bool(entry.get("reachable", true)) else 0)
			| (_EXACT if bool(entry.get("exact", true)) else 0)
			| (_UNOFFICIAL if bool(entry.get("unofficial", false)) else 0)
			| (_CUSTOM if bool(entry.get("custom", false)) else 0)
			| (_COLORS_PARTIAL if bool(entry.get("colors_partial", false)) else 0))
		for field: String in ["size_ldu", "bounds_min", "bounds_max"]:
			var three: Array = entry.get(field, [0, 0, 0])
			boxes.append_array([three[0], three[1], three[2]])
		for word: Variant in entry.get("keywords", []):
			words.append(str(word))
		word_at.append(words.size())
		for code: Variant in entry.get("colors", []):
			colours.append(int(code))
		colour_at.append(colours.size())
		for code: Variant in entry.get("colors_recent", []):
			recent.append(int(code))
		recent_at.append(recent.size())
		var counts: Variant = entry.get("connector_counts", {})
		if typeof(counts) == TYPE_DICTIONARY:
			for name: Variant in counts:
				if not joint_name_of.has(str(name)):
					joint_name_of[str(name)] = joint_names.size()
					joint_names.append(str(name))
				joint_kind.append(int(joint_name_of[str(name)]))
				joint_count.append(int((counts as Dictionary)[name]))
		joint_at.append(joint_kind.size())
		var moved_by: Variant = entry.get("moved_by", [])
		if moved_by is Array and (moved_by as Array).size() == 12:
			turned.append(at)
			turns.append_array(PackedFloat64Array(moved_by))
	var columns: Dictionary = {"format": COLUMNS_FORMAT, "count": entries.size(),
		"id": ids, "name": names, "category": categories, "kind": kinds_of, "mesh": meshes,
		"moved_to": moved, "ldraw_category": ldraw_categories, "source": sources,
		"wholes": wholes, "flags": flags, "boxes": boxes, "words": words, "word_at": word_at,
		"colours": colours, "colour_at": colour_at, "recent": recent, "recent_at": recent_at,
		"joint_names": joint_names, "joint_kind": joint_kind, "joint_count": joint_count, "joint_at": joint_at,
		"turned": turned, "turns": turns}
	# The kinds of build are not among them: KINDS, kinds_bytes.
	for field: String in ["set_norms", "availability"]:
		if document.has(field):
			columns[field] = document[field]
	return columns


## [param document]'s kinds of build as [constant KINDS] keeps them, written
## beside its columns: what [method _read_kinds] reads.
static func kinds_bytes(document: Dictionary) -> PackedByteArray:
	return var_to_bytes(document.get("kinds", {}))


## catalogue.bin at [param path] read into the parts (_read_columns) a
## column at a time, never whole: false when it is not a catalogue of
## [constant COLUMNS_FORMAT].
##
## Its 11.4 MB in one PackedByteArray was the start's one block too large for
## any hole the compile before it left in the page's Wasm memory, so it was
## put above them all: on WebKit as an iPhone the heap grew past what the
## compile had needed for it alone (phonefit, 2026-11-29; an iPhone gives a
## page about 300 MB). Read so, the largest block is one column's, 2 MB.
##
## The file is var_to_bytes of the columns (columns_of): a Dictionary's type
## and size, then each key and its value. A packed array of numbers is read
## straight into its array, one of strings as its own bytes, found by the
## length before each string (_strings_read); what is not a packed array (the
## catalogue's own fields, at its end), with all after it, as a Dictionary of
## what is left.
func _read_columns_file(path: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 8 or file.get_32() != TYPE_DICTIONARY:
		return false
	var left: int = file.get_32() & 0x7FFFFFFF
	var columns: Dictionary = {}
	while left > 0:
		var at: int = file.get_position()
		var key: String = _string_read(file)
		var value: Variant = _packed_read(file)
		if key.is_empty() or value == null:
			file.seek(at)
			var rest := PackedByteArray([TYPE_DICTIONARY, 0, 0, 0, 0, 0, 0, 0])
			rest.encode_u32(4, left)
			rest.append_array(file.get_buffer(file.get_length() - at))
			var tail: Variant = bytes_to_var(rest)
			if typeof(tail) != TYPE_DICTIONARY:
				return false
			columns.merge(tail)
			break
		columns[key] = value
		left -= 1
	if int(columns.get("format", 0)) != COLUMNS_FORMAT:
		return false
	_read_head(columns)
	_read_columns(columns)
	return true


## A String as var_to_bytes writes one, read from [param file]: its type,
## its length and its bytes to a 4-byte edge; "" for anything else.
static func _string_read(file: FileAccess) -> String:
	if file.get_32() != TYPE_STRING:
		return ""
	var length: int = file.get_32()
	var text: String = file.get_buffer(length).get_string_from_utf8()
	file.seek(file.get_position() + (-length & 3))
	return text


## The value var_to_bytes wrote next in [param file], if it is a whole
## number or a packed array of numbers or of strings; else null, and the
## file read on past it no further than its type.
static func _packed_read(file: FileAccess) -> Variant:
	var header: int = file.get_32()
	var count: int = 0
	match header & 0xFF:
		TYPE_INT:
			# A number past 32 bits is flagged and written in 64.
			return file.get_64() if header & (1 << 16) else (file.get_32() << 32) >> 32
		TYPE_PACKED_INT32_ARRAY:
			count = file.get_32()
			return file.get_buffer(count * 4).to_int32_array()
		TYPE_PACKED_FLOAT32_ARRAY:
			count = file.get_32()
			return file.get_buffer(count * 4).to_float32_array()
		TYPE_PACKED_FLOAT64_ARRAY:
			count = file.get_32()
			return file.get_buffer(count * 8).to_float64_array()
		TYPE_PACKED_STRING_ARRAY:
			return _strings_read(file, file.get_32())
	return null


## How much of a file is read at a time while a column of strings is found.
const _STRINGS_BLOCK := 1 << 16


## A PackedStringArray of [param count] strings, var_to_bytes' own after its
## type and count: each string's length with its 0 after it, the bytes and
## the 0, to a 4-byte edge. Its bytes are found by those lengths, a block of
## the file at a time, and made into the array by the engine in one go; the
## file is left just past it. Null when the file ends first.
static func _strings_read(file: FileAccess, count: int) -> Variant:
	var data := PackedByteArray([TYPE_PACKED_STRING_ARRAY, 0, 0, 0, 0, 0, 0, 0])
	data.encode_u32(4, count)
	var at: int = 8
	var left: int = count
	while left > 0:
		if at + 4 > data.size():
			if file.eof_reached():
				return null
			data.append_array(file.get_buffer(_STRINGS_BLOCK))
			continue
		var next: int = at + 4 + ((data.decode_u32(at) + 3) & ~3)
		if next > data.size():
			if file.eof_reached():
				return null
			data.append_array(file.get_buffer(maxi(_STRINGS_BLOCK, next - data.size())))
			continue
		at = next
		left -= 1
	# Read past it: the next key's bytes, given back.
	file.seek(file.get_position() - (data.size() - at))
	data.resize(at)
	return bytes_to_var(data)


## The parts of catalogue.bin's [param columns], each as _read_part makes
## it from catalogue.json.
func _read_columns(columns: Dictionary) -> void:
	var ids: PackedStringArray = columns["id"]
	var names: PackedStringArray = columns["name"]
	var categories: PackedStringArray = columns["category"]
	var kinds_of: PackedStringArray = columns["kind"]
	var meshes: PackedStringArray = columns["mesh"]
	var moved: PackedStringArray = columns["moved_to"]
	var ldraw_categories: PackedStringArray = columns["ldraw_category"]
	var sources: PackedStringArray = columns["source"]
	var wholes: PackedInt32Array = columns["wholes"]
	var flags: PackedInt32Array = columns["flags"]
	var boxes: PackedFloat32Array = columns["boxes"]
	var words: PackedStringArray = columns["words"]
	var word_at: PackedInt32Array = columns["word_at"]
	var colours: PackedInt32Array = columns["colours"]
	var colour_at: PackedInt32Array = columns["colour_at"]
	var recent: PackedInt32Array = columns["recent"]
	var recent_at: PackedInt32Array = columns["recent_at"]
	var joint_names: PackedStringArray = columns["joint_names"]
	var joint_kind: PackedInt32Array = columns["joint_kind"]
	var joint_count: PackedInt32Array = columns["joint_count"]
	var joint_at: PackedInt32Array = columns["joint_at"]
	var turns: PackedFloat64Array = columns["turns"]
	var turned: Dictionary = {}
	var turned_at: PackedInt32Array = columns["turned"]
	for k: int in turned_at.size():
		turned[turned_at[k]] = k
	for at: int in int(columns["count"]):
		var info: PartInfo = PartInfo.new()
		info.id = ids[at]
		info.name = names[at]
		info.category = categories[at]
		info.kind = kinds_of[at]
		info.mesh_hash = meshes[at]
		var whole: int = at * WHOLES
		info.triangles = wholes[whole]
		info.stud_count = wholes[whole + 1]
		info.socket_count = wholes[whole + 2]
		info.box_count = wholes[whole + 3]
		info.in_sets = wholes[whole + 4]
		info.moved_colour = wholes[whole + 5]
		info.first_year = wholes[whole + 6]
		info.last_year = wholes[whole + 7]
		info.fixed_colour = wholes[whole + 8]
		var flag: int = flags[at]
		info.recolourable = flag & _RECOLOURABLE != 0
		info.packed = flag & _PACKED != 0
		info.reachable = flag & _REACHABLE != 0
		info.exact = flag & _EXACT != 0
		info.unofficial = flag & _UNOFFICIAL != 0
		info.custom = flag & _CUSTOM != 0
		info.colors_partial = flag & _COLORS_PARTIAL != 0
		if joint_at[at + 1] > joint_at[at]:
			var counts: Dictionary = {}
			for j: int in range(joint_at[at], joint_at[at + 1]):
				# As JSON reads a number: a float.
				counts[joint_names[joint_kind[j]]] = float(joint_count[j])
			info.connector_counts = counts
		info.moved_to = moved[at]
		if turned.has(at):
			var k: int = turned[at]
			info.moved_by = LdrModel.to_transform(turns.slice(k * 12, k * 12 + 12))
		info.ldraw_category = ldraw_categories[at]
		info.source_path = sources[at]
		info.colors = colours.slice(colour_at[at], colour_at[at + 1])
		info.colors_recent = recent.slice(recent_at[at], recent_at[at + 1])
		var box: int = at * 9
		info.size = Vector3(boxes[box], boxes[box + 1], boxes[box + 2])
		var low := Vector3(boxes[box + 3], boxes[box + 4], boxes[box + 5])
		info.bounds = AABB(low, Vector3(boxes[box + 6], boxes[box + 7], boxes[box + 8]) - low)
		info.keywords = words.slice(word_at[at], word_at[at + 1])
		parts[info.id] = info
		_ordered_ids.append(info.id)


func _load_colors() -> void:
	var colors_path: String = _resolve_root() + "colors.json"
	var file: FileAccess = FileAccess.open(colors_path, FileAccess.READ)
	if file == null:
		push_warning("part library: no colours at %s" % colors_path)
		return
	var raw: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(raw) != TYPE_ARRAY:
		return

	for item: Variant in raw:
		var entry: Dictionary = item
		var color: BrickColor = BrickColor.new()
		color.code = int(entry.get("code", 0))
		color.name = entry.get("name", "")
		color.alpha = int(entry.get("alpha", 255))
		color.finish = entry.get("finish", "solid")
		color.luminance = int(entry.get("luminance", 0))
		var rgb: Array = entry.get("rgb", [255, 0, 255])
		var edge: Array = entry.get("edge", [0, 0, 0])
		# Stored as 0-255 sRGB; the shader linearises, so keep it raw here.
		color.rgb = Color(rgb[0] / 255.0, rgb[1] / 255.0, rgb[2] / 255.0, color.alpha / 255.0)
		color.shown = shown_for(color.rgb)
		color.edge = Color(edge[0] / 255.0, edge[1] / 255.0, edge[2] / 255.0)
		# A colors.json from before these fields existed reads as all
		# plastic and nothing known, which is what it was.
		color.group = str(entry.get("group", ""))
		color.lego_name = str(entry.get("lego_name", ""))
		for number: Variant in entry.get("lego_ids", []):
			color.lego_ids.append(int(number))
		color.rebrickable_id = int(entry.get("rebrickable_id", -1))
		color.bricklink = int(entry.get("bricklink", -1))
		var years: Array = entry.get("years", [0, 0])
		color.first_year = int(years[0])
		color.last_year = int(years[1])
		color.sets = int(entry.get("sets", 0))
		color.current = bool(entry.get("current", false))
		color.plain_code = int(entry.get("plain_code", color.code))
		# BrickLink's number back to LDraw's plain colour: a Studio file's
		# model2.ldr is in BrickLink's numbers (StudioDecor).
		if color.bricklink >= 0 and (not by_bricklink.has(color.bricklink)
				or color.plain_code == color.code):
			by_bricklink[color.bricklink] = color.code

		var material_kind: String = ""
		var material: Variant = entry.get("material", null)
		if typeof(material) == TYPE_DICTIONARY:
			var stuff: Dictionary = material
			material_kind = str(stuff.get("kind", ""))
			var fleck: Variant = stuff.get("rgb", null)
			if typeof(fleck) == TYPE_ARRAY and (fleck as Array).size() >= 3:
				var parts_of: Array = fleck
				color.fleck = Color(parts_of[0] / 255.0, parts_of[1] / 255.0,
					parts_of[2] / 255.0)
			color.fleck_fraction = clampf(float(stuff.get("fraction", 0.0)), 0.0, 1.0)
		color.drawn_as = finish_for(color.finish, color.name, material_kind)
		color.pack_finish()
		colors[color.code] = color

	# What a part's colours may hold for each code (made_as): its plain
	# colour, and the colour Rebrickable's id of the same number went to.
	made_as.clear()
	for code: int in colors:
		var plain: int = (colors[code] as BrickColor).plain_code
		if plain != code:
			made_as[code] = [code, plain]
	for code: int in colors:
		var was: int = (colors[code] as BrickColor).rebrickable_id
		if was >= 0 and was != code and colors.has(was):
			if not made_as.has(was):
				made_as[was] = [was]
			(made_as[was] as Array).append(code)


## Geometry for a part, loading it on first use.
##
## Returns null when the part has no mesh on disk, which happens for parts
## the build skipped; callers should treat that as "cannot place" rather
## than as an error worth stopping for.
func mesh_for(part_id: String) -> Lbm.PartMesh:
	# A version read on the main thread (a reader's answer made there after
	# all) reads the library itself, which loads and fetches.
	if _live != null and _on_main_thread():
		return _live.mesh_for(part_id)
	var info: PartInfo = parts.get(part_id)
	if info == null:
		return null
	if _mesh_cache.has(info.mesh_hash):
		return _mesh_cache[info.mesh_hash]
	if _custom_meshes.has(info.mesh_hash):
		return _custom_meshes[info.mesh_hash]
	if _readers > 0:
		# A reader on another thread only reads: what it needs was loaded
		# before it began (Assistant._checked), and loading here would
		# write the cache it is reading. Loaded while another reader was
		# out, it is in _arrived, read under the lock the main thread
		# writes it under: until 2026-10-20 a worker saw none of it, and
		# readers overlap. 10179-1 opened while Grab read the model before
		# it, so its 214 new parts waited there through the weighing and
		# the next Grab read, and Suggest sections' worker read 1,665 of
		# its 5,266 parts: no pin, axle or clip, a 3,517-part section.
		if not _on_main_thread():
			_arrived_lock.lock()
			var waiting: Lbm.PartMesh = _arrived.get(info.mesh_hash)
			if waiting == null:
				_unread[part_id] = true
			_arrived_lock.unlock()
			return waiting
		if _arrived.has(info.mesh_hash):
			return _arrived[info.mesh_hash]

	var path: String = _on_disk(info.mesh_hash)
	if path.is_empty():
		# Not in this build. Start fetching it; the caller gets null now
		# and a [signal fetched] shortly. Not one an open has heard fail
		# ([member held_back]).
		if not held_back.has(info.mesh_hash):
			request_mesh(part_id)
		return null

	if _on_main_thread():
		read_here += 1
	var part: Lbm.PartMesh = Lbm.load_part(path)
	if part == null:
		if not _missing.has(info.mesh_hash):
			_missing[info.mesh_hash] = true
			push_warning("part library: %s has no geometry at %s" % [part_id, path])
		return null

	_keep(info.mesh_hash, part)
	return part


## Where the web build keeps the part of its working set the first screen
## does not draw, once the page has fetched it: index.parts.bin beside the
## build (tools/web_pack.py), each part of it written into the engine's files
## here once the engine has started (src/boot/shell.html). Read as the pack
## is, so a part of it is to hand from then on, offline too.
const LATER := "/later/"


## Parts of the later part asked for while it was on its way, held for it
## ([method request_mesh]) and asked for again once it is written in, or has
## failed, or [constant LATER_WAIT_MS] has gone by.
var _for_later: PackedStringArray = PackedStringArray()
## What the page last said of the later part (window.brickworksLater):
## "coming", or "" once it is written in, has failed for good or never was.
var _later: String = "?"
var _later_asked_at: int = -LATER_ASK_MS
## When the first part was held for it.
var _later_held_at: int = 0
const LATER_ASK_MS := 100
## The longest a part is held for the later part before it is fetched alone.
const LATER_WAIT_MS := 15000


## Whether the web build's later part is on its way: the page has asked for
## it, not written it in and not given up. Asked of the page at most every
## [constant LATER_ASK_MS].
func _later_coming() -> bool:
	if not OS.has_feature("web") or _later.is_empty():
		return false
	var now: int = Time.get_ticks_msec()
	if now - _later_asked_at >= LATER_ASK_MS:
		_later_asked_at = now
		var said: Variant = JavaScriptBridge.eval(
			"(function (l) { return l && l.asked && !l.written && !l.gave_up ? 'coming' : ''; })"
			+ "(window.brickworksLater)", true)
		_later = str(said) if said != null else ""
	return not _later.is_empty()


## Ask again for the parts held for the later part once it is no longer on
## its way, or has been waited for long enough.
func _watch_later() -> void:
	if _later_held_at == 0:
		_later_held_at = Time.get_ticks_msec()
	if _fetch_host == null or not _fetch_host.is_inside_tree() or _later_watched:
		return
	_later_watched = true
	_fetch_host.get_tree().create_timer(LATER_ASK_MS / 1000.0, true, false, true).timeout.connect(func() -> void:
		_later_watched = false
		if _later_coming() and Time.get_ticks_msec() - _later_held_at < LATER_WAIT_MS:
			_watch_later()
			return
		# Written in, failed or too slow: each read from it, or fetched.
		_later = ""
		_later_held_at = 0
		var held: PackedStringArray = _for_later.duplicate()
		_for_later.clear()
		for part_id: String in held:
			request_mesh(part_id, true))
var _later_watched: bool = false


## The file [param hash_name]'s geometry is read from in this build: the
## pack's, or the web build's later part of it once it has come, or "".
func _on_disk(hash_name: String) -> String:
	var path: String = _resolve_root() + "parts/" + hash_name + ".lbm"
	if FileAccess.file_exists(path):
		return path
	if OS.has_feature("web") and FileAccess.file_exists(LATER + hash_name + ".lbm"):
		return LATER + hash_name + ".lbm"
	return ""


# -- read from another thread ----------------------------------------------
#
# Checking a big design is seconds of work, and on the web the page has one
# thread: the owner's 4,242-part Falcon Heavy held it for 31 s a check. So the
# check runs on a worker (Assistant._checked), reading this library. A
# Dictionary written on one thread while another reads it can be read in the
# middle of growing, and one put in its place mid-read can be read as none
# (gdscript-static-tables-threads), so a worker never reads this library: it
# reads a version of it ([method begin_reading]), its own object holding the
# tables as they were when it began. A part made meanwhile (add_custom), or
# the cache let go of (release_geometry), writes copies of the tables it
# changes, the version keeping the ones it began with, and waits for no
# reader: until 2026-11-28 both waited for every reader to end, and a print
# made while the opened model was weighed, its booklet's shapes read or its
# autosave written held the window 0.6 to 3 s (twofix2 N1/N2, savereview9
# F3). The parts table, too big to copy in a frame, is not copied: a spare
# made ahead takes its place (_spare). Geometry that arrives while a reader
# is out still waits in _arrived, where a reader on a worker finds it under
# the lock.


## Readers on other threads now. Changed only on the main thread.
var _readers: int = 0
## The library a version was taken of ([method begin_reading]); null in the
## library itself.
var _live: PartLibrary = null
## The tables a version out still shares with this library (_LENT_*): each
## is copied before it is next written, the version keeping the one it
## began with. Main thread only.
var _lent: int = 0
const _LENT_PARTS := 1
const _LENT_CUSTOM := 2
const _LENT_MESHES := 4
const _LENT_CACHE := 8
const _LENT_ALL := 15
## The names of the members a version copies ([method _version]), read once.
## Main thread only.
static var _member_names: PackedStringArray = PackedStringArray()
## A second parts table that no version ever holds, the same as [member
## parts] once made: a part made while parts is lent to a version out takes
## it as its table at once ([method _parts_unlent]), the version keeping
## the lent one, where the lent one was copied whole first: 30,000 entries,
## 54 to 110 ms of the frame on a loaded box, and the 98 ms a print waited
## behind the booklet's exact shapes (libread2, 2026-11-28). Made in
## frames, [constant SPARE_BUDGET_MS] of each, once the start is over
## ([method let_search_ahead]) and again each time it is taken; a part
## made meanwhile is written into it too (add_custom). Main thread only.
var _spare: Dictionary = {}
var _spare_ready: bool = false
## While [member _spare] is made: the ids to copy into it (_ordered_ids as
## it was) and how far it has got; -1 when it is not being made.
var _spare_ids: PackedStringArray = PackedStringArray()
var _spare_at: int = -1
## Where there are no threads no version is read across frames, and no
## spare is made.
var spare_ahead: bool = not OS.has_feature("nothreads")
const SPARE_BUDGET_MS := 2.0
## How many times a part made copied the parts table whole, no spare being
## ready: a second made while the first's was made again, or after a
## probe's own write to parts. Probes read it.
var parts_copied: int = 0
## Geometry that arrived while a reader was out: hash -> Lbm.PartMesh.
## Written on the main thread under [member _arrived_lock], which a reader
## on a worker takes to read it.
var _arrived: Dictionary = {}
var _arrived_lock := Mutex.new()
## Parts a reader on a worker asked for that were not loaded, which it read
## as having no geometry: id -> true, under [member _arrived_lock]. A shape
## laid on a worker with one of its parts read so lays other parts than the
## same shape laid on the main thread, which loads it (bigedit, 2026-11-06).
var _unread: Dictionary = {}
## The WorkerThreadPool tasks reading ([method being_read]).
var _reading_tasks: Array[int] = []


## Called on the main thread before a reader's task is started: the version
## of this library the task reads, and nothing else of it. Its own object,
## holding this library's tables as they are now; what changes this library
## from now on (a part made, the cache let go of) changes copies, and the
## version keeps what it began with. Everything else of it is this library's
## (geometry that arrives, the exact shapes, the colours). Name the task with
## [method reading_in]; end it with [method end_reading] once collected.
func begin_reading() -> PartLibrary:
	if _live != null:
		return _live.begin_reading()
	_readers += 1
	_lent = _LENT_ALL
	return _version()


## A new object holding every member of this library as it is now, the
## tables the same tables, not copies: a moment, whatever their size.
func _version() -> PartLibrary:
	var own := PartLibrary.new()
	if _member_names.is_empty():
		var names := PackedStringArray()
		for property: Dictionary in get_property_list():
			# Not remote_parts: set, it asks for what waits for it. Nor the
			# kinds' accessors: read, they read their file (_READ_THROUGH).
			if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 \
					and str(property["name"]) != "remote_parts" and not _READ_THROUGH.has(str(property["name"])):
				names.append(str(property["name"]))
		_member_names = names
	for name: String in _member_names:
		own.set(name, get(name))
	own._live = self
	own._lent = 0
	# The live library's own tasks and what it lets go are its own to
	# collect: a version collecting one too waited on a task twice.
	own._reading = -1
	own._current_task = -1
	own._preparing = -1
	own._index_stop = null
	own._index_tasks = {}
	own._letting_go = []
	# An index of its own is made under a lock of its own (_version_finder),
	# and one the live library makes in frames is the live library's to make.
	own._search_lock = Mutex.new()
	own._index_making = null
	# The spare is the live library's alone: no version ever holds it.
	own._spare = {}
	own._spare_ready = false
	own._spare_ids = PackedStringArray()
	own._spare_at = -1
	return own


## The live library of a version, or this one.
func live() -> PartLibrary:
	return _live if _live != null else self


## Name the reader's task, for [method being_read].
func reading_in(task: int) -> void:
	if _live != null:
		_live.reading_in(task)
		return
	_reading_tasks.append(task)


## After the task has been waited for, on the main thread.
func end_reading(task: int = -1) -> void:
	if _live != null:
		_live.end_reading(task)
		return
	_reading_tasks.erase(task)
	_readers = maxi(0, _readers - 1)
	if _readers > 0:
		return
	_lent = 0
	_mesh_cache.merge(_arrived)
	_arrived_lock.lock()
	_arrived.clear()
	_arrived_lock.unlock()


## The tables [param lent] (_LENT_*) this library's own again, copied from
## a version out that still reads them, before one is written.
func _own(lent: int) -> void:
	var shared: int = _lent & lent
	if shared == 0:
		return
	if shared & _LENT_PARTS:
		var unlent: Dictionary = _parts_unlent()
		# Under the search's lock: a version's search on a worker asks whether
		# its parts are still this library's ([method _index_of]).
		_search_lock.lock()
		parts = unlent
		_search_lock.unlock()
		_make_spare()
	if shared & _LENT_CUSTOM:
		custom = custom.duplicate()
	if shared & _LENT_MESHES:
		_custom_meshes = _custom_meshes.duplicate()
	if shared & _LENT_CACHE:
		_mesh_cache = _mesh_cache.duplicate()
	_lent &= ~shared


## A parts table of this library's own to write in place of the lent one,
## holding the same parts: the spare, where it is made and holds as many
## (a part put in or taken out other than by add_custom, as a probe's, is
## one it never had), else a copy of the lent one.
func _parts_unlent() -> Dictionary:
	var unlent: Dictionary
	if _spare_ready and _spare.size() == parts.size():
		unlent = _spare
	else:
		unlent = parts.duplicate()
		parts_copied += 1
	_spare = {}
	_spare_ready = false
	_spare_at = -1
	return unlent


## [member _spare] made from [member parts], a frame's share at a time
## ([method _spare_frame]), unless it is made or being made.
func _make_spare() -> void:
	if _live != null or not spare_ahead or _spare_ready or _spare_at >= 0:
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_spare = {}
	_spare_ids = _ordered_ids
	_spare_at = 0
	if not tree.process_frame.is_connected(_spare_frame):
		tree.process_frame.connect(_spare_frame)


## Each frame while [member _spare] is made: [constant SPARE_BUDGET_MS] of
## copying parts into it, until it holds every one. Read from parts as it is
## now, a version reading it meanwhile only reads.
func _spare_frame() -> void:
	var until: int = Time.get_ticks_usec() + roundi(SPARE_BUDGET_MS * 1000.0)
	while _spare_at >= 0 and _spare_at < _spare_ids.size() and Time.get_ticks_usec() < until:
		var to: int = mini(_spare_at + 256, _spare_ids.size())
		for n: int in range(_spare_at, to):
			var id: String = _spare_ids[n]
			var info: PartInfo = parts.get(id)
			if info != null:
				_spare[id] = info
		_spare_at = to
	if _spare_at >= 0 and _spare_at < _spare_ids.size():
		return
	_spare_ready = _spare_at >= 0
	_spare_at = -1
	_spare_ids = PackedStringArray()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.process_frame.is_connected(_spare_frame):
		tree.process_frame.disconnect(_spare_frame)


## The parts readers on workers asked for and found not loaded since this
## was last called ([member _unread]), forgotten here: load them and read
## again for the answer the main thread would give.
func unread_by_readers() -> PackedStringArray:
	_arrived_lock.lock()
	var out := PackedStringArray(_unread.keys())
	_unread.clear()
	_arrived_lock.unlock()
	return out


## Whether a worker is reading a version of the library now. Nothing waits
## for that. Main thread only.
func being_read() -> bool:
	for task: int in live()._reading_tasks:
		if not WorkerThreadPool.is_task_completed(task):
			return true
	return false


## The version of [param library] the work on this thread reads ([method
## bind]), or [param library] itself: on the main thread, or on a thread
## given none. For an object both threads hold whose library a worker reads
## (Assistant, Grab): its own member stays the live library.
static func here(library: PartLibrary) -> PartLibrary:
	if library == null or OS.get_thread_caller_id() == OS.get_main_thread_id():
		return library
	var thread: int = OS.get_thread_caller_id()
	_bound_lock.lock()
	var held: Array = _bound.get(thread, [])
	var found: PartLibrary = null
	for n: int in range(held.size() - 1, -1, -1):
		if (held[n] as PartLibrary)._live == library.live():
			found = held[n]
			break
	_bound_lock.unlock()
	return found if found != null else library


## [param work] run with [param version] as the library [method here] gives
## the thread it runs on, while it runs: a work's own nested inside it (a
## pool's thread waiting on a task may run another meanwhile) keeps its own.
static func bind(version: PartLibrary, work: Callable) -> Callable:
	return func() -> Variant:
		var thread: int = OS.get_thread_caller_id()
		_bound_lock.lock()
		if not _bound.has(thread):
			_bound[thread] = []
		(_bound[thread] as Array).append(version)
		_bound_lock.unlock()
		var out: Variant = work.call()
		_bound_lock.lock()
		var held: Array = _bound[thread]
		held.remove_at(held.rfind(version))
		if held.is_empty():
			_bound.erase(thread)
		_bound_lock.unlock()
		return out
## thread id -> the versions bound on it ([method bind]), last innermost.
## Made as the class loads and read under its lock (racefix).
static var _bound: Dictionary = {}
static var _bound_lock := Mutex.new()


static func _on_main_thread() -> bool:
	return OS.get_thread_caller_id() == OS.get_main_thread_id()


func _keep(hash_name: String, part: Lbm.PartMesh) -> void:
	if _readers > 0:
		_arrived_lock.lock()
		_arrived[hash_name] = part
		_arrived_lock.unlock()
	else:
		_mesh_cache[hash_name] = part


## Where HTTPRequest nodes are parented. The library is a RefCounted and
## has no tree of its own, so whoever owns it lends one.
func set_fetch_host(host: Node) -> void:
	_fetch_host = host
	if not _for_later.is_empty():
		_watch_later()


## Geometry whose fetch failed while a model was being opened, by hash
## (ModelStore._fetch_failed): not asked for again by a part that wants it
## ([method mesh_for]) until that model is laid, as each part the open lays
## asked for it again, and that open asks each part once. Asked for in
## words ([method request_mesh], [method want]), it goes as ever.
var held_back: Dictionary = {}


## True when this build has the part's geometry to hand.
func is_resident(part_id: String) -> bool:
	var info: PartInfo = parts.get(part_id)
	return info != null and (_mesh_cache.has(info.mesh_hash)
		or _custom_meshes.has(info.mesh_hash) or _arrived.has(info.mesh_hash))


## True while the part's geometry has been asked for and has not arrived:
## being fetched, queued behind other fetches, or waiting to be told
## where to fetch it from. Not true of a part that failed, which is not
## coming at all.
func is_on_its_way(part_id: String) -> bool:
	var info: PartInfo = parts.get(part_id)
	if info == null or _mesh_cache.has(info.mesh_hash) \
			or _arrived.has(info.mesh_hash):
		return false
	return (_fetching.has(info.mesh_hash) or _queued_fetches.has(part_id)
		or _waiting.has(part_id) or _for_later.has(part_id))


## Ask for a part this build did not ship.
##
## The web build carries a working set of a few hundred parts, because
## the whole library is a gigabyte and nobody waits for that before
## placing their first brick. Everything else is a request away: the
## catalogue lists all 29,479 either way, so search and the design
## assistant see the entire library, and what is missing is bytes rather
## than knowledge.
##
## Returns false when the part cannot be fetched at all. Listen for
## [signal fetched].
## [param urgent] is for the part someone just clicked, as against the
## thumbnails filling in behind them. Without it the held part queues
## behind six previews nobody asked for, and the ghost does not appear
## until they are done — the one wait in the whole app that is felt.
func request_mesh(part_id: String, urgent: bool = false) -> bool:
	var info: PartInfo = parts.get(part_id)
	if info == null:
		return false
	if _mesh_cache.has(info.mesh_hash) or _custom_meshes.has(info.mesh_hash) \
			or _arrived.has(info.mesh_hash):
		Wake.all("part")
		fetched.emit(part_id)
		return true
	# Here on disk, this build's or the web build's later part come since it
	# was asked for: read off the frame (_read_soon), not fetched.
	var path: String = "" if _fetching.has(info.mesh_hash) else _on_disk(info.mesh_hash)
	if not path.is_empty():
		_fetching[info.mesh_hash] = [part_id]
		_read_soon([LBM, info.mesh_hash, FileAccess.get_file_as_bytes(path), part_id, AABB()],
			urgent)
		return true
	# One of them, while they are on their way whole: held for them rather
	# than fetched alone. The bin's first pictures were asked for in the
	# frames before the page could write them in, and fetched one by one.
	if info.packed and not _fetching.has(info.mesh_hash) and _later_coming():
		if not _for_later.has(part_id):
			_for_later.append(part_id)
		_watch_later()
		return true
	if _fetching.has(info.mesh_hash):
		# Already on its way for somebody else. Join them, or this part
		# is told "coming" and never told it came.
		#
		# Fetches are deduplicated by geometry, and different parts
		# share geometry all the time — a brick and its printed
		# variant, a part and the same part under another number. The
		# request carried only the first asker's id, so everyone else
		# heard a fetched() for a part they had not asked about and
		# went on waiting for one that never came.
		var waiting: Array = _fetching[info.mesh_hash]
		if not waiting.has(part_id):
			waiting.append(part_id)
		return true
	if int(_open.get("lbm", 0)) >= _most_in_flight:
		if urgent:
			_urgent[part_id] = true
		if _queued_fetches.has(part_id):
			# Already waiting. Promote it rather than queue it twice.
			if urgent:
				_queued_fetches.remove_at(_queued_fetches.find(part_id))
				_queued_fetches.insert(0, part_id)
		elif urgent:
			_queued_fetches.insert(0, part_id)
		else:
			_queued_fetches.append(part_id)
		return true
	if _fetch_host == null or not _fetch_host.is_inside_tree():
		return false

	# Nothing may go out before the deployment has said where the
	# geometry lives. It bit immediately: the bin asks for thumbnails the
	# moment it opens, those requests beat the probe, and they fell back
	# to /parts/ next to the app — where the catch-all route answers with
	# the landing page. HTML, status 200, and the only complaint was
	# "does not start with LBM1".
	if OS.has_feature("web") and remote_parts.is_empty():
		if not _waiting.has(part_id):
			_waiting.append(part_id)
		return true

	_fetching[info.mesh_hash] = [part_id]
	if not _ask(_remote_root() + info.mesh_hash + ".lbm",
			_on_fetched.bind(info.mesh_hash, part_id)):
		_fetching.erase(info.mesh_hash)
		fetch_failed.emit(part_id, "could not start the request")
		return false
	return true


## How many part fetches may be open at once. Enough to keep the link
## busy, few enough that a scroll does not queue a hundred of them behind
## each other in the browser's own connection limit. Sixteen, not six,
## since the store answers over HTTP/2, one connection for them all, and
## each is polled once a frame: a big set's own parts were most of its open
## (walk180, A8).
const MAX_IN_FLIGHT := 16
## On the web each is the page's own fetch, answered between frames rather
## than polled in them, and the next is asked only once an answer has been
## heard there: sixteen at a time came in waves a frame or more apart, the
## Rally Racer's 47 geometries in three, 2 to 7 s at 0.5 to 2 s a frame
## (fetchparts, 2026-11-08). The browser's one HTTP/2 connection carries
## them all, so there a big set's parts are asked in one wave.
const MAX_IN_FLIGHT_PAGE := 48
var _most_in_flight: int = MAX_IN_FLIGHT_PAGE if OS.has_feature("web") else MAX_IN_FLIGHT


## Ask now for the geometry of each of [param part_ids] this build has not
## got, ahead of the parts bin's pictures: the parts of a model being
## opened, fetched while the rest of its open goes on (ModelStore
## .open_text_fetched). With [param first], ahead of those too, as asked
## already or not. A part this build has on disk is read when it is first
## asked for, as before. How many were asked for.
func want(part_ids: Array, first: bool = false) -> int:
	var asked: int = 0
	for part_id: String in part_ids:
		var info: PartInfo = parts.get(part_id)
		# Read ahead of anything read ahead, as it comes (_read_soon), asked
		# for here or already on its way.
		if info != null and not is_resident(part_id):
			_waited_on_parts[part_id] = true
		if info == null or is_resident(part_id) or (is_on_its_way(part_id) and not first) \
				or not _on_disk(info.mesh_hash).is_empty():
			continue
		request_mesh(part_id, true)
		asked += 1
	return asked

## Seconds to wait before asking again for what failed in a way that may
## pass ([method may_pass]): three more tries, 20 s in all. Nothing asked
## again until 2026-10-20: on a loaded box the release's browser check
## opened a 29-part crane whose 3709b timed out once, and it was never put
## down and nothing said so (m115's preview). A phone's connection drops
## the same way.
const RETRY_AFTER: Array[float] = [2.0, 6.0, 12.0]

## Requests open now, by what they fetch ("lbm", "bwx"): what
## [constant MAX_IN_FLIGHT] counts. One waiting to be asked again holds no
## connection, so it holds no place either.
var _open: Dictionary = {}

## Fetches asked again after a fault, since start-up. Probes read it.
var retries: int = 0


## Whether a fetch that ended so may succeed asked again: no answer at all
## (code 0: a timeout, a cut connection, a host not reached), a timeout
## (408), too many requests (429), or the server's own fault (5xx). A 404,
## or the bucket's 400 for an object it has not got, is an answer.
static func may_pass(result: int, code: int) -> bool:
	return result != HTTPRequest.RESULT_SUCCESS or code == 0 or code == 408 \
		or code == 429 or code >= 500


## Fetch [param url], and call [param done] with (code, body) once, with an
## answer that asking again would not change or the last of
## [constant RETRY_AFTER]'s tries. The one way geometry and exact shapes are
## fetched, and so the parts bin's pictures. In a browser the page fetches
## each ([method _ask_page]); HTTPRequest is the desktop's. False when no
## request could be sent.
func _ask(url: String, done: Callable, tries: int = 0) -> bool:
	if _fetch_host == null or not _fetch_host.is_inside_tree():
		return false
	var kind: String = url.get_extension()
	if OS.has_feature("web"):
		return _ask_page(url, kind, done, tries)
	var request := HTTPRequest.new()
	_fetch_host.add_child(request)
	request.request_completed.connect(func(result: int, code: int,
			_headers: PackedStringArray, body: PackedByteArray) -> void:
		request.queue_free()
		_answered(url, kind, done, tries, result, code, body))
	if request.request(url) != OK:
		request.queue_free()
		return false
	_open[kind] = int(_open.get(kind, 0)) + 1
	return true


## [method _ask]'s answer to [param url]: [param done] called with it, or,
## where asking again may change it, asked again after a wait.
func _answered(url: String, kind: String, done: Callable, tries: int, result: int, code: int,
		body: PackedByteArray) -> void:
	_open[kind] = int(_open.get(kind, 1)) - 1
	if may_pass(result, code) and tries < RETRY_AFTER.size() \
			and _fetch_host != null and _fetch_host.is_inside_tree():
		retries += 1
		_fetch_host.get_tree().create_timer(RETRY_AFTER[tries], true, false, true) \
			.timeout.connect(func() -> void:
				if not _ask(url, done, tries + 1):
					done.call(0, PackedByteArray()))
		# Its place is free while it waits. When the wait is over it goes
		# out whether or not there is room: it was asked for first.
		_next_fetch()
		_next_exact()
		return
	done.call(code, body)


## In a browser, a part file of [param kind] (its geometry, its exact shape)
## fetched by the page itself and handed over the moment its bytes are in.
## The engine polls an HTTPRequest once a frame and each of its states takes
## a frame: a part took 7 frames from asked to answered, and a frame of a
## model being drawn in software is most of a second, so 47 parts of a
## Technic car took seconds after the last of their bytes had come
## (fetchparts, 2026-11-08), as the house's gates' shapes did (playweb,
## 2026-11-07) and Together's requests (Together._ask_page). Its bytes are
## kept by the page and taken in one copy ([constant PAGE_FETCH]), not
## carried as base64 through the callback, which is handed only strings and
## numbers.
func _ask_page(url: String, kind: String, done: Callable, tries: int) -> bool:
	if _page_answer == null:
		_page_answer = JavaScriptBridge.create_callback(_on_page_answer)
		JavaScriptBridge.get_interface("window").brickworksPartFetched = _page_answer
		JavaScriptBridge.eval(PAGE_FETCH, true)
	_page_asked += 1
	_page_asks[_page_asked] = [url, kind, done, tries]
	JavaScriptBridge.eval("window.brickworksPartFetch(%d, %s)" % [_page_asked, JSON.stringify(url)], true)
	_open[kind] = int(_open.get(kind, 0)) + 1
	return true


## The page's end of [method _ask_page]: brickworksPartFetch(id, url)
## fetches, keeps an answer's bytes by its id, and says (id, status, size)
## to brickworksPartFetched, status 0 for none; brickworksPartTake(id) hands
## the bytes over, once, as a Uint8Array, which JavaScriptBridge.eval gives
## the app as a PackedByteArray in a single copy.
const PAGE_FETCH := """(function () {
	const kept = new Map();
	window.brickworksPartFetch = function (id, url) {
		fetch(url).then(function (answer) {
			if (!answer.ok) return [answer.status, null];
			return answer.arrayBuffer().then(function (bytes) { return [answer.status, bytes]; });
		}).then(function (got) {
			if (got[1]) kept.set(id, new Uint8Array(got[1]));
			window.brickworksPartFetched(id, got[0], got[1] ? got[1].byteLength : 0);
		}, function () {
			window.brickworksPartFetched(id, 0, 0);
		});
	};
	window.brickworksPartTake = function (id) {
		const bytes = kept.get(id) || new Uint8Array();
		kept.delete(id);
		return bytes;
	};
})();"""


## The page's answer to [method _ask_page]'s fetch [param args][0]: its
## status (0 for none) and how many bytes came, taken from the page here.
func _on_page_answer(args: Array) -> void:
	var id: int = int(args[0])
	var asked: Array = _page_asks.get(id, [])
	_page_asks.erase(id)
	var bytes: Variant = JavaScriptBridge.eval("window.brickworksPartTake(%d)" % id, true) \
		if int(args[2]) > 0 else PackedByteArray()
	if asked.is_empty():
		return
	var code: int = int(args[1])
	_answered(asked[0], asked[1], asked[2], int(asked[3]),
		HTTPRequest.RESULT_SUCCESS if code != 0 else HTTPRequest.RESULT_CANT_CONNECT, code,
		bytes if bytes is PackedByteArray else PackedByteArray())


## The page's fetches: the callback it answers through, and id -> [url, kind,
## done, tries] for each still out.
var _page_answer: JavaScriptObject = null
var _page_asked: int = 0
var _page_asks: Dictionary = {}


## Start the next waiting fetch, if there is room.
func _next_fetch() -> void:
	while not _queued_fetches.is_empty() and int(_open.get("lbm", 0)) < _most_in_flight:
		var part_id: String = _queued_fetches[0]
		_queued_fetches.remove_at(0)
		_urgent.erase(part_id)
		request_mesh(part_id)


## Waiting parts somebody clicked, which nothing reordering the queue may
## put behind anything else.
var _urgent: Dictionary = {}


## Fetch these next, in this order, ahead of everything else waiting
## except a part somebody clicked.
##
## The parts bin's previews ask for geometry as their tiles come into
## sight, and the queue is first come first served, so after a fast
## scroll the screen being looked at waited behind every part asked for
## on the way to it. Only reorders: what is left behind is still fetched,
## after.
func prefer(part_ids: PackedStringArray) -> void:
	if _queued_fetches.size() < 2 or part_ids.is_empty():
		return
	var waiting: Dictionary = {}
	for part_id: String in _queued_fetches:
		waiting[part_id] = true
	var placed: Dictionary = {}
	var order := PackedStringArray()
	for part_id: String in _queued_fetches:
		if _urgent.has(part_id):
			order.append(part_id)
			placed[part_id] = true
	for part_id: String in part_ids:
		if waiting.has(part_id) and not placed.has(part_id):
			order.append(part_id)
			placed[part_id] = true
	for part_id: String in _queued_fetches:
		if not placed.has(part_id):
			order.append(part_id)
	_queued_fetches = order


## Send the requests that arrived before there was anywhere to send them.
func _release_waiting() -> void:
	_next_exact()
	if _waiting.is_empty():
		return
	var held: PackedStringArray = _waiting.duplicate()
	_waiting.clear()
	for part_id: String in held:
		request_mesh(part_id)


## Absolute, always. A relative URL is not merely resolved differently
## here — HTTPRequest rejects it outright, so every on-demand part
## failed to load in the browser and looked like a part the build did
## not have.
func _remote_root() -> String:
	if not remote_parts.is_empty():
		return remote_parts if remote_parts.ends_with("/") else remote_parts + "/"
	return Origin.here() + "/parts/"


func _on_fetched(code: int, body: PackedByteArray, hash_name: String,
		part_id: String) -> void:
	_next_fetch()
	if code != 200 or body.is_empty():
		# Taken before the entry goes, not looked up after it.
		var asked_for: Array = _fetching.get(hash_name, [part_id])
		_fetching.erase(hash_name)
		for asked: String in asked_for:
			_waited_on_parts.erase(asked)
			fetch_failed.emit(asked, "HTTP %d" % code)
		return
	# Still on its way until it is read: one asked for meanwhile joins it.
	if not _fetching.has(hash_name):
		_fetching[hash_name] = [part_id]
	_read_soon([LBM, hash_name, body, part_id, AABB()])


# -- read off the frames a person watches -------------------------------------
#
# A part's geometry and its exact shape are read from their bytes in GDScript,
# 1 to 50 ms a part on this box: 35011's geometry 52 ms, a Technic beam 15's
# shape 49 ms. Read where they were wanted, on the main thread, a search typed
# in the bin drew 20 to 30 tiles' pictures a frame and held it 100 to 150 ms
# (watched_frames_probe), the part taken read its shape for its hinges on the
# click's frame, and in a browser every fetch's answer was read on the frame it
# came in, four of 8808-1's shapes a frame holding it 50 ms. So what is wanted
# ahead of the frame that shows it (a tile's picture, the part under the
# pointer, a fetch's answer) is read here: on a worker where there are threads,
# a few at a time, in frames under [constant READ_BUDGET_MS] where there are
# none; kept on the main thread as each is done, and said (fetched,
# exact_fetched) as a fetch is. What needs one now still reads it there
# (mesh_for, Exact.shape_for), as before.

const LBM := "lbm"
const BWX := "bwx"
## What one frame reads where there are no threads, ms: at least one thing.
const READ_BUDGET_MS := 4.0
## What one frame keeps of what a worker has read (meshes made, parts put
## down), ms: at least one thing, and no more than this or [constant
## KEEP_SHARE] of what the frame before cost besides keeping, whichever is
## more.
##
## A worker read six a task, and a frame kept what it had read and started
## the next six. In a browser drawing on its CPU a frame is 0.5 to 2 s, so
## the 47 geometries of the Rally Racer came in 8 frames, 5.5 s after the
## last had arrived (fetchparts, 2026-11-08). A worker now reads all that
## waits, the most wanted first as it comes, and each frame keeps what fits.
##
## Where a frame is quick, as with any graphics card (16 ms at 60 a second),
## that is 4 ms. Where it is slow, every frame while parts come is the model
## drawn again, whatever it keeps: 4 ms there spread the car's 47 over 33 to
## 43 frames of 0.6 to 4 s each, its shapes in 23 to 43 s on a phone against
## 15 s before (bench/results/fetchparts-2026-11-08/ab7_fixed4ms). So a
## slow frame keeps a quarter of its own cost. Of its own cost only: sized by
## the whole frame before, keeping bought itself more keeping, and a long
## frame stayed a third longer.
const KEEP_BUDGET_MS := 4.0
const KEEP_SHARE := 0.25
## Whether what is read ahead is read on a worker: where there are threads. A
## probe turns it off to read in frames under the budget, as a browser without
## threads does.
var read_on_a_worker: bool = not OS.has_feature("nothreads")
## Parts' geometry read from disk on the main thread, since start-up, by one
## that wanted it at once (mesh_for). Probes read it.
var read_here: int = 0
## Waiting to be read: [kind, hash, bytes, part id, box], under [member
## _read_lock], which the worker takes too; and what it has read, [that, what
## it made], under the same lock. The geometry a model being opened waits on
## ([member _waited_on_parts]) waits in a queue of its own, read before the
## other.
var _to_read: Array = []
var _to_read_first: Array = []
var _was_read: Array = []
## Parts a model being opened waits on ([method want]) whose geometry is not
## kept yet: read and kept before anything read ahead. Read in the order they
## came, the geometry 346-2 waited on, here within 70 ms of being asked for,
## was still behind the parts bin's pictures two seconds later (setopen,
## 2026-11-23). The main thread's alone.
var _waited_on_parts: Dictionary = {}
var _read_lock := Mutex.new()
var _reading: int = -1
## Read and not kept yet, [that, what it made]: the main thread's alone.
var _to_keep: Array = []
## When [method _read_frame] last began, and how long it took, µs: the frame
## before's cost besides its parts.
var _read_frame_at: int = 0
var _kept_us: int = 0
## Exact shapes being read from this build's files ahead (read_ahead): hash ->
## true. Not on their way as a fetch is: one wanted now is read there, as before.
var _reading_shapes: Dictionary = {}


## [param item] ([kind, hash, bytes, part id, box]) read off the frame, first
## with [param first], and before all else when a model being opened waits on
## it ([method _waited_on]); read here and now where there is no frame (no tree).
func _read_soon(item: Array, first: bool = false) -> void:
	var tree: SceneTree = _read_tree()
	if tree == null:
		_kept_read(item, _read_one(item))
		return
	var waited_on: bool = _waited_on(item)
	_read_lock.lock()
	if waited_on:
		_to_read_first.append(item)
	elif first:
		_to_read.push_front(item)
	else:
		_to_read.append(item)
	_read_lock.unlock()
	if not tree.process_frame.is_connected(_read_frame):
		tree.process_frame.connect(_read_frame)


## Whether a model being opened waits on [param item]'s geometry: one of
## those who asked for it is in [member _waited_on_parts]. Main thread.
func _waited_on(item: Array) -> bool:
	if item[0] != LBM or _waited_on_parts.is_empty():
		return false
	var askers: Array = _fetching.get(item[1], [item[3]])
	return askers.any(func(one: Variant) -> bool: return _waited_on_parts.has(str(one)))


## The geometry a model waits on whose bytes are here ([member
## _to_read_first]), read and kept now on this thread, not left to a worker:
## for a wait with nothing drawn and this thread idle under the page's screen
## (Main._await_early_set). Left to the workers, 346-2's 12 waited the whole
## 2 s (setopen, 2026-11-24). How many were read.
func read_first_here() -> int:
	_read_lock.lock()
	var mine: Array = _to_read_first
	_to_read_first = []
	_read_lock.unlock()
	for item: Array in mine:
		# The first of its kind alone, as a worker reads it (_read_some).
		var made: Array = [null]
		var read: Callable = func() -> void: made[0] = _read_one(item)
		if not WorkerTasks.first_here("read a part's " + str(item[0]), read):
			read.call()
		_kept_read(item, made[0])
	return mine.size()


## What is read next, under [member _read_lock]: what a model waits on first,
## then the rest in order; [] when nothing waits.
func _next_to_read() -> Array:
	if not _to_read_first.is_empty():
		return _to_read_first.pop_front()
	return _to_read.pop_front() if not _to_read.is_empty() else []


## The tree whose frames [method _read_soon] reads in: the fetch host's.
func _read_tree() -> SceneTree:
	return _fetch_host.get_tree() if _fetch_host != null and _fetch_host.is_inside_tree() else null


## Each frame while anything is to be read: what a worker has read kept, and
## the next started; or, with no worker, read under the budget.
func _read_frame() -> void:
	if _reading >= 0 and WorkerThreadPool.is_task_completed(_reading):
		WorkerTasks.collect(_reading)
		_reading = -1
	_read_lock.lock()
	var came: Array = _was_read
	_was_read = []
	var waiting: bool = not _to_read.is_empty() or not _to_read_first.is_empty()
	_read_lock.unlock()
	# What a model waits on kept first, ahead of what was read before it.
	var first: Array = []
	for one: Array in came:
		if _waited_on(one[0]):
			first.append(one)
		else:
			_to_keep.append(one)
	if not first.is_empty():
		_to_keep = first + _to_keep
	var now: int = Time.get_ticks_usec()
	var drawn_us: int = now - _read_frame_at - _kept_us if _read_frame_at > 0 else 0
	var budget_us: float = maxf(KEEP_BUDGET_MS * 1000.0, drawn_us * KEEP_SHARE)
	_read_frame_at = now
	while not _to_keep.is_empty():
		var one: Array = _to_keep.pop_front()
		_kept_read(one[0], one[1])
		if Time.get_ticks_usec() - now > budget_us:
			break
	if waiting and not read_on_a_worker and _reading < 0:
		var began: int = Time.get_ticks_usec()
		while true:
			_read_lock.lock()
			var item: Array = _next_to_read()
			_read_lock.unlock()
			if item.is_empty():
				break
			_kept_read(item, _read_one(item))
			if Time.get_ticks_usec() - began > READ_BUDGET_MS * 1000.0:
				break
	elif waiting and _reading < 0:
		_reading = WorkerTasks.add(_read_some, false, "read parts' geometry and shapes")
	_kept_us = Time.get_ticks_usec() - now
	_read_lock.lock()
	var idle: bool = _to_read.is_empty() and _to_read_first.is_empty() and _reading < 0 and _to_keep.is_empty()
	_read_lock.unlock()
	var tree: SceneTree = _read_tree()
	if idle and tree != null and tree.process_frame.is_connected(_read_frame):
		tree.process_frame.disconnect(_read_frame)
		_read_frame_at = 0


## On a worker: all that waits, read, the first waiting first, so what is
## wanted most meanwhile goes next (_next_to_read). The first of each kind the
## app reads is read alone (WorkerTasks.first_here).
func _read_some() -> void:
	while true:
		_read_lock.lock()
		var item: Array = _next_to_read()
		_read_lock.unlock()
		if item.is_empty():
			return
		var made: Array = [null]
		var read: Callable = func() -> void: made[0] = _read_one(item)
		if not WorkerTasks.first_here("read a part's " + str(item[0]), read):
			read.call()
		_read_lock.lock()
		_was_read.append([item, made[0]])
		_read_lock.unlock()


## What [param item]'s bytes are: a part's geometry, its meshes not made yet,
## or its exact shape, or null. Any thread.
static func _read_one(item: Array) -> Variant:
	var kind: String = item[0]
	var bytes: PackedByteArray = item[2]
	if kind == LBM:
		var source: String = item[3]
		return Lbm.parse(bytes, source, false)
	var box: AABB = item[4]
	return Exact.own(Exact.parse(bytes), box, bytes)


## [param made], read from [param item], kept here on the main thread and said
## to whoever asked for it.
func _kept_read(item: Array, made: Variant) -> void:
	var hash_name: String = item[1]
	var part_id: String = item[3]
	if item[0] == BWX:
		Exact.keep_shape(hash_name, made, _reading_shapes.has(hash_name))
		_fetching_exact.erase(hash_name)
		_reading_shapes.erase(hash_name)
		Wake.all("part")
		exact_fetched.emit(part_id)
		return
	var asked_for: Array = _fetching.get(hash_name, [part_id])
	_fetching.erase(hash_name)
	for asked: String in asked_for:
		_waited_on_parts.erase(asked)
	var part: Lbm.PartMesh = made
	if part == null and not is_resident(part_id):
		for asked: String in asked_for:
			fetch_failed.emit(asked, "the geometry did not parse")
		return
	# Read meanwhile by one that wanted it at once (mesh_for): that one stays.
	if part != null and not is_resident(part_id):
		Lbm.make_meshes(part)
		_keep(hash_name, part)
	# Everyone who asked for this geometry, not only whoever asked
	# first.
	for asked: String in asked_for:
		Wake.all("part")
		fetched.emit(asked)


## The geometry of [param part_id] if it is here, else null: nothing read for
## it (mesh_for reads it, request_mesh asks for it).
func mesh_here(part_id: String) -> Lbm.PartMesh:
	var info: PartInfo = parts.get(part_id)
	if info == null:
		return null
	if _mesh_cache.has(info.mesh_hash):
		return _mesh_cache[info.mesh_hash]
	if _custom_meshes.has(info.mesh_hash):
		return _custom_meshes[info.mesh_hash]
	return _arrived.get(info.mesh_hash)


## [param part_id]'s geometry and exact shape read ahead of the frame that
## wants them, off it, first: the part under the pointer in the bin, read
## before it is clicked (PartsBin). Its first aim, on the click's frame, read
## its shape for its hinges (JointSnap.hinges_of), 25 to 60 ms of a Technic
## beam's. In a browser its geometry is fetched, as asked for.
func read_ahead(part_id: String) -> void:
	var info: PartInfo = parts.get(part_id)
	if info == null:
		return
	if not is_resident(part_id) and not is_on_its_way(part_id):
		request_mesh(part_id, true)
	var shaped: PartInfo = shaped_as(part_id)
	if OS.has_feature("web") or shaped == null or not shaped.exact or shaped.mesh_hash.is_empty() \
			or _reading_shapes.has(shaped.mesh_hash) or Exact.known(self, shaped.id):
		return
	var file: String = Exact.file_for(self, shaped.id)
	if not FileAccess.file_exists(file):
		return
	_reading_shapes[shaped.mesh_hash] = true
	_read_soon([BWX, shaped.mesh_hash, FileAccess.get_file_as_bytes(file), shaped.id,
		shaped.bounds], true)


## Ask for a part's exact shape (Exact, tools/build_exact.py) where this build
## did not ship it: the web build's, fetched from beside the geometry as
## <hash>.bwx. A part the catalogue says has none ([member PartInfo.exact])
## is kept as "none" at once, and so is a 404 or the bucket's 400, so it is
## not asked again; a fault that may pass is asked again first, as geometry
## is ([method _ask]). Listen for [signal exact_fetched].
func request_exact(part_id: String) -> bool:
	var info: PartInfo = shaped_as(part_id)
	if info == null or info.mesh_hash.is_empty():
		return false
	if not info.exact:
		Exact.keep(info.mesh_hash, PackedByteArray())
		return false
	part_id = info.id
	if _fetching_exact.has(info.mesh_hash) or _exact_waiting.has(part_id):
		return true
	if _fetch_host == null or not _fetch_host.is_inside_tree():
		return false
	# A check of a big design asks for a shape a part: a few at a time, as
	# the geometry is fetched, the rest in turn. And held, as geometry is,
	# until the deployment has said where they live (remote_parts): dropped
	# then, a link's motion's shapes asked as its model was first shown were
	# asked again only once every part was here, and came 4 to 8 s after it
	# (playweb, 2026-11-07).
	if int(_open.get("bwx", 0)) >= _most_in_flight or (OS.has_feature("web") and remote_parts.is_empty()):
		_exact_waiting.append(part_id)
		return true
	_fetching_exact[info.mesh_hash] = true
	if not _ask(_remote_root() + info.mesh_hash + ".bwx",
			_on_fetched_exact.bind(info.mesh_hash, part_id)):
		_fetching_exact.erase(info.mesh_hash)
		Exact.keep(info.mesh_hash, PackedByteArray())
		return false
	return true


## Exact shapes being fetched, or waiting to be asked again: hash -> true;
## and parts waiting their turn.
var _fetching_exact: Dictionary = {}
var _exact_waiting: PackedStringArray = PackedStringArray()

## Emitted when a part's exact shape has been fetched or found not to exist.
signal exact_fetched(part_id: String)


## The exact shapes of these parts fetched next, ahead of the others still
## waiting their turn: a motion's press waits for its own (main.gd). Only
## reorders.
func prefer_exact(part_ids: Array) -> void:
	var first := PackedStringArray()
	for part_id: Variant in part_ids:
		var info: PartInfo = shaped_as(str(part_id))
		if info != null and _exact_waiting.has(info.id) and not first.has(info.id):
			first.append(info.id)
	if first.is_empty():
		return
	for part_id: String in _exact_waiting:
		if not first.has(part_id):
			first.append(part_id)
	_exact_waiting = first


## Whether a part's exact shape is still on its way.
func is_exact_on_its_way(part_id: String) -> bool:
	var info: PartInfo = shaped_as(part_id)
	return info != null and (_fetching_exact.has(info.mesh_hash) or _exact_waiting.has(info.id))


## The part whose exact shape [param part_id] has: itself, or for a model
## file's own copy of a part LEGO made, that part (PartInfo.copy_of).
func shaped_as(part_id: String) -> PartInfo:
	var info: PartInfo = parts.get(part_id)
	if info != null and not info.copy_of.is_empty():
		return parts.get(info.copy_of)
	return info


func _on_fetched_exact(code: int, body: PackedByteArray, hash_name: String,
		part_id: String) -> void:
	var info: PartInfo = parts.get(part_id)
	if code == 200 and not body.is_empty():
		# On its way until it is read (_read_soon), as a fetch is.
		_read_soon([BWX, hash_name, body, part_id, info.bounds if info != null else AABB()])
	else:
		_fetching_exact.erase(hash_name)
		Exact.keep(hash_name, PackedByteArray())
		Wake.all("part")
		exact_fetched.emit(part_id)
	_next_exact()


## Start the next exact shape waiting, if there is room.
func _next_exact() -> void:
	while not _exact_waiting.is_empty() and int(_open.get("bwx", 0)) < _most_in_flight \
			and not (OS.has_feature("web") and remote_parts.is_empty()):
		var next: String = _exact_waiting[0]
		_exact_waiting.remove_at(0)
		request_exact(next)


## Drop cached geometry. The catalogue stays; only vertices go. A made
## part's stay too: there is nowhere to fetch one back from.
func release_geometry() -> void:
	if _lent & _LENT_CACHE:
		_mesh_cache = {}
		_lent &= ~_LENT_CACHE
	else:
		_mesh_cache.clear()


## Parts made in the element maker, or carried into a model file from
## someone else's: id -> the LDraw source, which goes out with any model
## that uses the part. Their geometry is kept apart from the cache.
var custom: Dictionary = {}
var _custom_meshes: Dictionary = {}

## Emitted when a made part joins the library, or is replaced.
signal custom_added(part_id: String)


## Put a made part beside the catalogue's, or replace one made before. A
## reader out goes on reading the version it began with ([method
## begin_reading]): this writes copies of what it shares, and waits for none.
func add_custom(info: PartInfo, mesh: Lbm.PartMesh, source: String) -> void:
	if _live != null:
		_live.add_custom(info, mesh, source)
		return
	# The index made from the parts without it let go of, and one being made
	# from them on a worker stopped before they change under it; made again
	# ahead of the next search once this frame's parts are in (a file brings
	# several), where the next key waited for it (handbuild, 2026-11-05).
	var indexed: bool = forget_search()
	_own(_LENT_PARTS | _LENT_CUSTOM | _LENT_MESHES
		| (_LENT_CACHE if _mesh_cache.has(info.mesh_hash) else 0))
	if not parts.has(info.id):
		# A PackedStringArray: a version holding it keeps its own as this grows.
		_ordered_ids.append(info.id)
	parts[info.id] = info
	if _spare_ready or _spare_at >= 0:
		_spare[info.id] = info
	custom[info.id] = source
	_mesh_cache.erase(info.mesh_hash)
	_custom_meshes[info.mesh_hash] = mesh
	custom_added.emit(info.id)
	if indexed:
		prepare_search.call_deferred()


## The LDraw source of a custom part, from this session's or the
## catalogue's, or "" for a part LEGO made.
func custom_source(part_id: String) -> String:
	if custom.has(part_id):
		return custom[part_id]
	var info: PartInfo = parts.get(part_id)
	if info == null or not info.custom or info.source_path.is_empty():
		return ""
	var path: String = _resolve_root() + info.source_path
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func cached_mesh_count() -> int:
	return _mesh_cache.size()


func color(code: int) -> BrickColor:
	var found: BrickColor = colors.get(code)
	if found != null:
		return found
	var direct: BrickColor = direct_color(code)
	if direct != null:
		return direct
	# Unknown codes render magenta rather than silently picking grey, so a
	# bad colour in a model is visible instead of plausible.
	var fallback: BrickColor = BrickColor.new()
	fallback.code = code
	fallback.name = "Unknown %d" % code
	fallback.rgb = Color.MAGENTA
	fallback.shown = Color.MAGENTA
	fallback.alpha = 255
	fallback.finish = "solid"
	return fallback


## A direct colour (LdrModel.is_direct_colour) as the palette's colours are:
## its own RGB (LdrModel.direct_rgb), opaque plain plastic, named by its hex
## ("#FF0000", as the site's parts list and room name it), with no number in
## any shop or palette, as no one ever made it. Null for a palette code.
## Made afresh each time, as color's magenta is: nothing is written to a
## table a worker may be reading.
static func direct_color(code: int) -> BrickColor:
	if not LdrModel.is_direct_colour(code):
		return null
	var made: BrickColor = BrickColor.new()
	made.code = code
	made.name = "#%06X" % (code & 0xFFFFFF)
	made.rgb = LdrModel.direct_rgb(code)
	made.shown = shown_for(made.rgb)
	made.edge = Color(0.2, 0.2, 0.2)
	made.alpha = 255
	made.finish = "solid"
	made.group = "direct"
	made.plain_code = code
	made.pack_finish()
	return made


## The catalogue colour a shop's list orders a part of direct colour [param
## code] in (Inventory.Lot.stand_in), as no shop sells plastic in a colour
## typed into a file: the nearest as an eye judges it (CIEDE2000,
## HiddenColours.de2000) of the plain solid colours still made
## (stand_in_codes), so BrickLink, Rebrickable and Pick a Brick all sell it;
## the lowest code of two as near. The site's lists choose by the same rule
## (api/_parts.js standIn). -1 for a palette code, which is ordered as
## itself, or with no palette loaded.
func catalogue_nearest(code: int) -> int:
	if not LdrModel.is_direct_colour(code):
		return -1
	var here: Vector3 = HiddenColours.lab(LdrModel.direct_rgb(code))
	var best: int = -1
	var gap: float = INF
	for choice: int in stand_in_codes():
		var apart: float = HiddenColours.de2000(here, HiddenColours.lab(
			(colors[choice] as BrickColor).rgb))
		if apart < gap:
			gap = apart
			best = choice
	return best


## The colours a direct colour may stand in as on a shop's list: LDConfig's
## solid section, opaque, each its own plain colour (not a rubber twin), with
## a BrickLink number, in sets of the last couple of years. The current
## colours rather than every one BrickLink files, as Pick a Brick sells only
## those and a colour in one set in 1979 is no colour to order a part in.
## In code order. api/_parts.js deriveTable keeps the same list.
func stand_in_codes() -> PackedInt32Array:
	var out := PackedInt32Array()
	for code: int in colors:
		var colour: BrickColor = colors[code]
		if colour.group == "solid" and colour.alpha == 255 and colour.plain_code == code \
				and colour.bricklink >= 0 and colour.current:
			out.append(code)
	out.sort()
	return out


## How many parts were made in a colour: x since recent_since, y ever.
## Counted over every part's availability the first time anything asks.
var _colour_use: Dictionary = {}


func colour_use(code: int) -> Vector2i:
	if _colour_use.is_empty():
		for id: String in _ordered_ids:
			var info: PartInfo = parts[id]
			for made: int in info.colors:
				var was: Vector2i = _colour_use.get(made, Vector2i.ZERO)
				_colour_use[made] = Vector2i(was.x, was.y + 1)
			for made: int in info.colors_recent:
				var was: Vector2i = _colour_use.get(made, Vector2i.ZERO)
				_colour_use[made] = Vector2i(was.x + 1, was.y)
		# So an empty answer is not mistaken for "not counted yet".
		_colour_use[-1] = Vector2i.ZERO
	return _colour_use.get(code, Vector2i.ZERO)


## Whether a colour is in LEGO's palette now: in a set since
## recent_since.
##
## The colour's own years decide when the colour data carries them.
## Otherwise it is current if any part has been in a set in it since
## then. A colour no part's list mentions is not called current — the
## join cannot place sixty-nine of Rebrickable's colours, so silence is
## not knowing — and a catalogue built with no availability at all
## calls everything current rather than nothing.
func is_current(code: int) -> bool:
	var color_of: BrickColor = colors.get(code)
	if color_of == null:
		return false
	if color_of.last_year > 0 and recent_since > 0:
		return color_of.last_year >= recent_since
	if recent_since == 0:
		return true
	return colour_use(code).x > 0


## Parts whose name, category, id or keywords contain every word of the
## query (PartLibrary.matched).
##
## A plain substring match: predictable, no index, and it scans 24,731
## short strings faster than a frame. What it must not do is stop at the
## first N matches in catalogue order — those are whatever sorts first
## numerically, which is never what was wanted. It collects everything,
## ranks, and then takes the top of the list.
## What a builder calls a part, against what LDraw calls it.
##
## The library's names are not the words people use, and the difference
## is not small. A wedge plate is filed as "Wedge 4 x 6" — searching
## "wedge plate" finds one part out of two hundred, and it is a 2 x 16
## triple with an axle hole. A cheese slope is "Slope Brick 31 1 x 1".
## A jumper is a plate "with 1 Centre Stud". None of those words appear
## in the name a designer would type.
##
## An assistant that takes the first result never discovers this; it
## just builds with the wrong part, or decides the library does not have
## one. The saucer of a starship is wedge plates, so the cost of the gap
## is the whole shape.
const ALSO_KNOWN_AS: Dictionary = {
	# Measured, not guessed: of the 203 parts with "wedge" in the name,
	# 126 are three and a half plates tall — wedge *bricks*. The one
	# plate wedges, the ones a saucer or a swept wing is made of, are all
	# filed as "Wing": 61 of them, Wing 2 x 2 through Wing 6 x 12. So
	# "wedge plate" pointed at the wrong family entirely, and the word
	# that reaches the right one is one no builder says out loud. A wedge
	# brick is asked as it is said: the Wedge family, brick tall (PartSearch
	# reads brick, plate and tile as a height in another family).
	"wedge plate": "wing",
	"minifigure": "minifig",
	"cheese slope": "slope brick 31 1 x 1",
	# The 18 degree grille slope, before "cheese" is taken for a cheese slope.
	"cheese grater": "slope brick 18 grille",
	"jumper plate": "with 1 centre stud",
	"snot brick": "with stud on 1 side",
	"stud on side": "with stud on 1 side",
	"headlight brick": "brick 1 x 1 with headlight",
	"curved slope": "slope brick curved",
	"inverted slope": "slope brick inverted",
	"cheese": "slope brick 31 1 x 1",
	"jumper": "with 1 centre stud",
	# A builder says print, LDraw says Pattern, and the index says print
	# for every part LDraw names a Pattern (PartInfo.own_words). So
	# "porsche print" finds 3623pt1, which it did not: no name has the
	# word print in it (2026-10-13). Listed as themselves for the plural.
	"print": "print",
	"printed": "print",
	"pattern": "print",
	"patterned": "print",
	"sticker": "sticker",
	"stickered": "sticker",
	"decal": "sticker",
}


## How a part answers the words of a query: not at all, by its own name,
## number and category, or only with its !KEYWORDS too.
const NOT_MATCHED := 0
const BY_NAME := 1
const BY_KEYWORDS := 2


## Whether every word is in the part's own words, or failing that in
## them and its keywords.
##
## The keywords were in the catalogue all along and nothing read them:
## 15068pt2, a turbo printed on a Porsche, says Porsche only there. But a
## part found only through its keywords answers the query less directly
## than one whose name does, and the search lists those after
## (PartsBin._sort_for). A plain query keeps the answers it had, in the
## order it had them, with any new ones below.
static func matched(info: PartInfo, needles: PackedStringArray) -> int:
	var own: String = info.own_words()
	var by: int = BY_NAME
	for needle: String in needles:
		if own.contains(needle):
			continue
		if not info.keyword_words().contains(needle):
			return NOT_MATCHED
		by = BY_KEYWORDS
	return by


## A print, a stickered part or a sticker, from what LDraw calls it.
##
## The name and not the number. LDraw ends every print's name with
## "Pattern", where a p in the number is also a part moulded in two
## colours: 61406p06 is a plate with a tooth whose tip is sand green.
## A Sticker Shortcut is a part with its stickers on; the Sticker
## category is the stickers themselves. One of your own is filed under
## My prints or My stickers.
static func decor_of(name: String, category: String) -> int:
	if category == "Sticker" or category == PartPrints.MY_STICKERS:
		return PartInfo.STICKER
	var lowered: String = name.to_lower()
	var on: int = 0
	# The plain contains first: every part is read at start-up, a third of
	# them say either word, and a regular expression is the slow part.
	if category == PartPrints.MY_PRINTS or (lowered.contains("patt")
			and PATTERN_WORD.search(lowered) != null
			and not lowered.contains("without pattern")):
		on |= PartInfo.PRINTED
	if category == "Sticker Shortcut" or (lowered.contains("sticker")
			and STICKER_WORD.search(lowered) != null):
		on |= PartInfo.STICKERED
	return on


static var PATTERN_WORD := RegEx.create_from_string("\\bpatt(ern|\\.)")
static var STICKER_WORD := RegEx.create_from_string("\\bstickers?\\b")
## The plain part's number in a print's or a stickered part's: 3623 in
## 3623pt1, 3068b in 3068bd2j, 3626c in 3626cp01. Minifig._family's
## pattern, with a sticker's d beside a print's p.
static var DECORATED_NUMBER := RegEx.create_from_string(
	"^([a-z]?\\d+[a-z]?(?:-f\\d)?)[pd][0-9a-z]+$")

## Plain part -> its prints and stickered versions, by number.
var _prints: Dictionary = {}


## Which plain part each print is of, and what is printed on it.
##
## By number first, which most parts fail at once: this runs as the
## catalogue loads, on the web too.
func _index_prints() -> void:
	_prints.clear()
	for id: String in _ordered_ids:
		var found: RegExMatch = DECORATED_NUMBER.search(id)
		if found == null:
			continue
		var info: PartInfo = parts[id]
		if (info.decor() & (PartInfo.PRINTED | PartInfo.STICKERED)) == 0 \
				or info.is_redirect():
			continue
		var plain: PartInfo = parts.get(found.get_string(1))
		# A print whose own code starts with its p or d: 3039pd0 reads as a
		# print of a 3039p no catalogue has, and is a print of 3039.
		if plain == null and found.get_string(1).right(1) in ["p", "d"]:
			plain = parts.get(found.get_string(1).left(-1))
		if plain == null or plain.is_redirect() or plain.decor() != 0:
			continue
		info.print_of = plain.id
		info._plain = plain
		if not _prints.has(plain.id):
			_prints[plain.id] = []
		(_prints[plain.id] as Array).append(id)


## Whether a part holds by its glue: a film laid on a face, one of ours or
## one LDraw files as a Sticker ([method decor_of]). What it is stuck to is
## Stickers.lies_on's, which Later loads.
func sticks(part_id: String) -> bool:
	var info: PartInfo = parts.get(part_id)
	return info != null and (info.decor() & PartInfo.STICKER) != 0


## The prints and stickered versions of a plain part: the prints first,
## then the most used, then by number. 3623 has eleven prints.
func prints_of(plain: String) -> Array[PartInfo]:
	var out: Array[PartInfo] = []
	for id: Variant in _prints.get(plain, []):
		var info: PartInfo = parts.get(id)
		if info != null and info.reachable:
			out.append(info)
	out.sort_custom(func(a: PartInfo, b: PartInfo) -> bool:
		var a_print: bool = (a.decor() & PartInfo.PRINTED) != 0
		var b_print: bool = (b.decor() & PartInfo.PRINTED) != 0
		if a_print != b_print:
			return a_print
		if a.in_sets != b.in_sets:
			return a.in_sets > b.in_sets
		return a.id.naturalnocasecmp_to(b.id) < 0)
	return out


## A size as people type it: "2x4", "1 x2", "2×4".
static var SIZE_TYPED := RegEx.create_from_string("(\\d)\\s*[x×]\\s*(?=\\d)")


## The query in the library's own words.
##
## Longest phrase first, so "cheese slope" is not taken apart by the
## entry for "cheese" before it has been recognised.
##
## And a size spelled the way LDraw spells it, "2 x 4". Nearly everyone
## types "2x4", and the words of a query are matched one by one, so
## "brick 2x4" looked for the text "2x4" in "Brick  2 x  4" and the bin
## said nothing matches (brickworks.diy at dd5c10c, 2026-10-12).
static func in_ldraw_words(query: String) -> String:
	var text: String = " %s " % SIZE_TYPED.sub(query.strip_edges().to_lower(), "$1 x ", true)
	var phrases: Array = ALSO_KNOWN_AS.keys()
	phrases.sort_custom(func(a: String, b: String) -> bool:
		return a.length() > b.length())
	for phrase: String in phrases:
		# And the plural, which is what somebody types when they want
		# more than one of something. "wedge plates" missed the table
		# over a trailing letter and went to the library untranslated.
		for said: String in [phrase, phrase + "s"]:
			if text.contains(" %s " % said):
				text = text.replace(" %s " % said,
					" %s " % ALSO_KNOWN_AS[phrase])
	return text.strip_edges()


## The parts real sets are most often made of, most used first.
##
## Not a taste. It is the catalogue's own in_sets, counted over every
## catalogued set inventory, and it says something a designer does not
## guess: a LEGO set is mostly plates and tiles. The 2x4 brick everybody
## pictures is twenty-second.
##
## Redirects are left out, or the list leads with the same part twice
## under two numbers.
func staples(most: int = 30) -> Array[PartInfo]:
	var ranked: Array[PartInfo] = []
	for id: String in _ordered_ids:
		var info: PartInfo = parts[id]
		if info.in_sets > 0 and not info.is_redirect():
			ranked.append(info)
	ranked.sort_custom(func(a: PartInfo, b: PartInfo) -> bool:
		return a.in_sets > b.in_sets)
	if ranked.size() > most:
		ranked.resize(most)
	return ranked


## The parts that answer a builder's query, best first (PartSearch): ranked
## by how much of it each has, so a word the catalogue does not use lowers
## a part and never hides it, and then by how much sets use it. With
## [param every_word], only the parts that have every word; a [param limit]
## under zero is every part that answers. Without [param loose], a word is
## matched whole and as written, never as the start of one or misspelt.
## With [param spoken], in the reader's language too (PartSearch.terms_of).
func search(query: String, limit: int = 100, every_word: bool = false,
		loose: bool = true, spoken: Dictionary = {}) -> Array[PartInfo]:
	var found: Array[PartInfo] = _finder().find(in_ldraw_words(query), limit, every_word, loose,
		spoken)
	# A number LDraw keeps only for old files, typed: the part made now in its
	# shape, first (current), as the index leaves the old one out.
	var typed: String = query.strip_edges().to_lower()
	var first: PartInfo = null
	if superseded(typed):
		first = parts.get(current(typed))
	# An element number, as a booklet prints it: its part (part_of_element
	# says in which colour).
	var element: Array = part_of_element(typed)
	if not element.is_empty():
		first = parts.get(element[0])
	if first != null:
		found.erase(first)
		found.push_front(first)
		if limit >= 0 and found.size() > limit:
			found.resize(limit)
	# A bench's run (DesignMemory.holding): no piece of the real set under
	# test, by any word or its number (DesignMemory.holds_part).
	if DesignMemory.holding():
		var open: Array[PartInfo] = []
		for info: PartInfo in found:
			if not DesignMemory.holds_part(info):
				open.append(info)
		return open
	return found


## The words of [param query] that no part has, by name, keyword or the
## words sets name it by.
func unknown_words(query: String) -> PackedStringArray:
	return _finder().unknown(in_ldraw_words(query))


var _search_index: PartSearch = null
var _search_lock := Mutex.new()
## Whether the search's index is made on a worker, ahead of need: where there
## are threads. Where there are none it is made in frames instead, [constant
## INDEX_BUDGET_MS] of each; a probe turns it off to stand in for a browser
## without threads.
var index_on_a_worker: bool = not OS.has_feature("nothreads")
## Of a frame, what making the index takes where there are no threads, ms;
## and while a search waits for it.
const INDEX_BUDGET_MS := 4.0
const INDEX_WANTED_MS := 12.0
## The index being made in frames, until it is (_index_frame); and whether a
## search waits for it.
var _index_making: PartSearch = null
var _index_wanted: bool = false
## While the app's start lays its first model (Main), the index is not made
## ahead of need: asked so meanwhile ([method prepare_search] without
## wanted), it is made once [method let_search_ahead] is called. A search
## typed meanwhile still has it made at once. On WebKit as an iPhone 13 on
## live, a worker grew the Wasm memory from 360 to 432 MB about 5 s after
## the window was built, as the start's model was being drawn: every growth
## the page's own thread asked for stopped at 360 (webstart13). This index,
## made on a worker from the bin's first fill, is the start's worker task
## over every part of the catalogue, its words and names and element
## numbers. A page's Wasm memory never shrinks; made once the start's own
## work is let go of, it is made in the room that left.
var search_ahead_held: bool = false
var _ahead_asked: bool = false
## The index [method current] reads, made on a worker while the search's
## waits ([member search_ahead_held]): the index's own worker made it first
## (_offered_ids), and held with it, the start's open made it on the page's
## thread instead (ModelStore's current, in its "known" phase), 0.9 to 2.6 s
## against live's 0.02 (webstart14, 2026-11-27). Its task until collected.
var _current_task: int = -1


## [method _index_current] on a worker, unless it is made or being made.
## Without threads it is made where it is first read, as before.
func _current_ahead() -> void:
	if not index_on_a_worker or _current_task >= 0 or current_here():
		return
	# Of a version (begin_reading): a part made meanwhile writes copies of
	# what it reads. The tables it makes are this library's too.
	var reading: PartLibrary = begin_reading()
	var task: int = WorkerTasks.add(func() -> void: reading.superseded_ids(), false,
		"index the parts' current moulds")
	_current_task = task
	reading_in(task)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while tree != null and not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerTasks.collect(task)
	end_reading(task)
	if _current_task == task:
		_current_task = -1


## The start is over: the index asked for ahead of need while it was
## ([member search_ahead_held]) is made now, and the spare parts table.
func let_search_ahead() -> void:
	_make_spare()
	if not search_ahead_held:
		return
	search_ahead_held = false
	if _ahead_asked:
		_ahead_asked = false
		prepare_search()


## Whether the search's index is made, and where there are threads the
## element numbers read with it: a search asked now does not wait. Never
## waits itself: the bin asks every frame while a search waits for it
## (PartsBin._search_soon), and a worker may hold the lock a moment.
func search_ready() -> bool:
	if not _search_lock.try_lock():
		return false
	var made: bool = _search_index != null
	_search_lock.unlock()
	if made and _preparing >= 0 and not WorkerThreadPool.is_task_completed(_preparing):
		return false
	if made:
		_collect_preparing()
	return made


## Make the search's index ahead of the first key typed in the parts bin,
## which otherwise waits the second and more it takes: on a worker where
## there are threads, and where there are none in frames ([member
## index_on_a_worker]), the faster for [param wanted], a search waiting for
## it. A search asked meanwhile waits for it (_finder); the bin's waits
## without holding a frame. Without threads the element numbers are read
## when the first is typed (part_of_element), a seventh of a second.
func prepare_search(wanted: bool = false) -> void:
	_index_wanted = _index_wanted or wanted
	if search_ahead_held and not wanted:
		_ahead_asked = true
		_current_ahead()
		return
	if _index_stop != null or _index_making != null:
		return
	if search_ready():
		_index_wanted = false
		return
	if index_on_a_worker:
		_index_ahead()
		return
	var tree: SceneTree = _read_tree()
	if tree == null:
		return
	var offered: PackedStringArray = _offered_ids()
	_search_lock.lock()
	_index_making = PartSearch.new(parts, offered, false)
	_search_lock.unlock()
	if not tree.process_frame.is_connected(_index_frame):
		tree.process_frame.connect(_index_frame)


## Each frame while the index is made in frames: a frame's share of it, kept
## once it is all made; and then, while one let go of is still held, a
## frame's share of letting go of it ([constant INDEX_BUDGET_MS]). Never
## waits for the lock: a worker making the index held it all the while until
## 2026-12-05 (asframe), and waited for, a first key's frame held 1.3 s.
func _index_frame() -> void:
	if not _making_lock.try_lock():
		_let_go_some()
		return
	if not _search_lock.try_lock():
		_making_lock.unlock()
		_let_go_some()
		return
	var making: PartSearch = _index_making
	var budget: float = INDEX_WANTED_MS if _index_wanted else INDEX_BUDGET_MS
	if making != null and making.made_for(roundi(budget * 1000.0)):
		if _search_index == null:
			_search_index = making
		_index_making = null
		making = null
	_search_lock.unlock()
	_making_lock.unlock()
	if making != null:
		return
	# Made in frames, a search waits no more. On a worker, whether one waits
	# is the worker's to read as it starts (_index_ahead).
	if not index_on_a_worker:
		_index_wanted = false
	if _let_go_some():
		return
	var tree: SceneTree = _read_tree()
	if tree != null and tree.process_frame.is_connected(_index_frame):
		tree.process_frame.disconnect(_index_frame)


## A frame's share of letting go of an index let go of (forget_search), the
## first in line that nothing else holds, as a search on a worker or a
## version of the library out may still be reading one: whether any is still
## held. Not only the first: one a version held kept every index made after
## it waiting behind it, ~23 MB each (librev N1, 2026-11-29).
func _let_go_some() -> bool:
	if _letting_go.is_empty():
		return false
	for n: int in _letting_go.size():
		# Held by the queue and by this.
		var going: PartSearch = _letting_go[n]
		if going.get_reference_count() <= 2:
			if going.let_go_for(roundi(INDEX_BUDGET_MS * 1000.0)):
				_letting_go.remove_at(n)
			break
	return true


## The index made on a worker (prepare_search) from a version of the library
## (begin_reading), and that version ended once it is done. A part made
## meanwhile (add_custom) asks it to stop and writes copies of what it reads,
## waiting for nothing. The worker held the search's lock all the while it
## made the index from the library's own parts, so the part made next waited
## on the frame for it to see the stop and let go: 16 to 128 ms a part, as
## long as the worker was off its core at a load past the box's (savereview9's
## grid45, 146.5 ms on rel-m376's code and on pre261's, asframe 2026-12-05).
## Started only once the spare parts table is made again (_make_spare), so a
## part made while it reads takes the spare: a part made a frame after the
## last one did not wait for it, and would copy the whole table on its frame.
## A search that wants the index now does not wait for that.
func _index_ahead() -> void:
	var stop := WorkerTasks.Stop.new()
	_index_stop = stop
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while tree != null and _spare_at >= 0 and not _index_wanted and not stop.asked():
		await tree.process_frame
	if stop.asked():
		return
	_index_wanted = false
	var reading: PartLibrary = begin_reading()
	var task: int = WorkerTasks.add(func() -> void:
		# The element table with it only where it is here: on the web before
		# the late code has come a worker would wait for it (speed4).
		if reading._made_unless(stop) and elements_here():
			_read_elements(), false, "index the parts for search")
	_preparing = task
	_index_tasks[task] = true
	reading_in(task)
	while tree != null and _index_tasks.has(task) and not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	_index_done(task)


## The tasks [method _index_ahead] set going and nothing has collected yet:
## task -> true. Main thread only.
var _index_tasks: Dictionary = {}


## [param task] of [method _index_ahead] collected, done, and its version
## ended; nothing if it has been already.
func _index_done(task: int) -> void:
	if not _index_tasks.erase(task):
		return
	WorkerTasks.collect(task)
	end_reading(task)
	if _preparing == task:
		_preparing = -1
		_index_stop = null


## The tasks [method _index_ahead] set going that are done, collected now
## rather than at their next frame.
func _collect_preparing() -> void:
	if not _on_main_thread():
		return
	for task: int in _index_tasks.keys():
		if WorkerThreadPool.is_task_completed(task):
			_index_done(task)


## On a worker, of a version ([method _index_ahead]): the index made from its
## parts unless [param stop] is asked first or as it is made, and kept as the
## live library's if nothing was made meanwhile; whether the live library has
## one. Under the live library's [member _making_lock] all the while, which a
## search asked meanwhile waits on (_finder), and its [member _search_lock]
## only to look and to keep, which the frame takes as a part is made.
func _made_unless(stop: WorkerTasks.Stop) -> bool:
	var live: PartLibrary = _live
	live._making_lock.lock()
	live._search_lock.lock()
	var made: bool = live._search_index != null
	live._search_lock.unlock()
	if not made and not stop.asked():
		var making := PartSearch.new(parts, _offered_ids(), false)
		var done: bool = false
		while not done and not stop.asked():
			done = making.made_for(roundi(INDEX_BUDGET_MS * 1000.0))
		if done:
			live._search_lock.lock()
			# A part made since this version was taken put another parts table
			# in the live library's place (_own), and asked the stop.
			made = live._search_index != null
			if not made and not stop.asked() and is_same(parts, live.parts):
				live._search_index = making
				made = true
			live._search_lock.unlock()
	live._making_lock.unlock()
	return made


## The index let go of, to be made again from the parts as they are now:
## whether there was one, made, being made or asked for. One being made on a
## worker is told to stop, and waited for by nothing: it reads a version of
## the library, and holds the search's lock only to look and to keep
## (_made_unless), never as this would wait. Its task is collected and its
## version ended as it ends (_index_ahead). What it held is let go of in
## frames (_index_frame), where all at once held the frame for 60 to 80 ms:
## the first search of bin_first_probe's browser without threads, and a part
## made in the app (bintiles, 2026-11-05).
func forget_search() -> bool:
	var had: bool = _index_stop != null
	if _index_stop != null:
		_index_stop.ask()
		_index_stop = null
	_preparing = -1
	_search_lock.lock()
	had = had or _search_index != null or _index_making != null
	for gone: PartSearch in [_search_index, _index_making]:
		if gone != null:
			_letting_go.append(gone)
	_search_index = null
	_index_making = null
	_search_lock.unlock()
	var tree: SceneTree = _read_tree()
	if tree == null:
		_letting_go.clear()
	elif not tree.process_frame.is_connected(_index_frame):
		tree.process_frame.connect(_index_frame)
	return had


## Indexes let go of (forget_search), a frame's share at a time (_index_frame).
var _letting_go: Array[PartSearch] = []


## The task making the index on a worker (_index_ahead), until it is done or
## stopped; and what stops it, from when it is asked for. Main thread only.
var _preparing: int = -1
var _index_stop: WorkerTasks.Stop = null
## Held by the worker making the index all the while it does (_made_unless):
## a search asked meanwhile waits on it for that index rather than make a
## second (_finder). Nothing on a frame waits on it but a search.
var _making_lock := Mutex.new()


## The word index: under a second over the whole catalogue, once, where every
## search read all of it (a tenth of a second a search, 2026-10-22); made
## ahead (prepare_search), and here when it is wanted first, or the rest of
## it when it is being made in frames. A part made in the app lets it go
## (add_custom).
func _finder() -> PartSearch:
	if _live != null:
		return _version_finder()
	# One index made at a time (_making_lock): being made on a worker, that
	# one, once it is.
	_making_lock.lock()
	_search_lock.lock()
	if _search_index == null and _index_making != null:
		_index_making.made_for(-1)
		_search_index = _index_making
		_index_making = null
	if _search_index == null:
		_search_index = PartSearch.new(parts, _offered_ids())
	var index: PartSearch = _search_index
	_search_lock.unlock()
	_making_lock.unlock()
	return index


## A version's index ([method _finder]): the one it was taken with; else the
## live library's, made since from the same parts (_index_of), waited for if
## a worker is making it; else one of its own, made here and kept by it.
## Made under the live library's [member _making_lock], one at a time as
## before, and never under its [member _search_lock], which the frame takes
## as a part is made (forget_search, _own): a reader on a worker made a whole
## index under it, 1.4 s and more, and a part made then waited on its frame
## for all of it. Read on the main thread (a reader's answer made there after
## all, as without threads), the live library's own.
func _version_finder() -> PartSearch:
	if _on_main_thread() and is_same(parts, _live.parts):
		return _live._finder()
	_search_lock.lock()
	var index: PartSearch = _search_index
	_search_lock.unlock()
	if index != null:
		return index
	_live._making_lock.lock()
	_live._search_lock.lock()
	index = _live._index_of(parts)
	_live._search_lock.unlock()
	if index == null:
		_search_lock.lock()
		if _search_index == null:
			_search_index = PartSearch.new(parts, _offered_ids())
		index = _search_index
		_search_lock.unlock()
	_live._making_lock.unlock()
	return index


## This library's search index, made, if [param table] is still its parts
## table (a version's, nothing made since it was taken: a part made while one
## is out puts another table in its place, [method _own]), else null. Under
## [member _search_lock], which every write of the index and of [member
## parts] while a version is out holds.
func _index_of(table: Dictionary) -> PartSearch:
	return _search_index if is_same(table, parts) else null


## The parts the search offers: not one LDraw keeps only for old files where
## one made now is the same shape (current): search offered 3660a beside 3660c.
func _offered_ids() -> PackedStringArray:
	var offered := PackedStringArray()
	var old: Dictionary = superseded_ids()
	for id: String in _ordered_ids:
		if not old.has(id):
			offered.append(id)
	return offered


## The part a number actually means today.
##
## LDraw keeps a stub for every number it has retired — 4073 is now
## "~Moved to 6141" — and those stubs render perfectly well, because
## the stub's geometry is a reference to the part it moved to. So a
## model built on an old number looks right and is wrong underneath:
## the parts list offers "~Moved to 3023b" where the name should be,
## the booklet says it, and anyone reading either to buy the bricks is
## handed a sentence instead of a part.
##
## Search already declines to suggest them. This is for the numbers
## that arrive another way: out of somebody else's .ldr, or out of a
## model that knows 4073 from memory.
## [param part_id]'s LDraw name, "" for a number not in the catalogue
## (PartWords.name_of): read on any thread, as a list row's name is said.
func _name_of(part_id: String) -> String:
	var info: PartInfo = parts.get(part_id)
	return info.name if info != null else ""


func resolve(part_id: String) -> String:
	var at: String = part_id
	# Chains exist — a number moved once can move again — and a cycle
	# in somebody's data should not be an infinite loop.
	for _hop: int in 8:
		var info: PartInfo = parts.get(at)
		if info == null or not info.is_redirect():
			return at
		if not parts.has(info.moved_to):
			return at
		at = info.moved_to
	return at


## Where [method resolve]'s part goes for one placed at the identity by
## [param part_id]: the turns and shifts of every stub on the way. A part
## opened by its old number is the new one placed there, so a file's 3139
## tyres, renamed 3139b where they stood, stood turned across their own
## axles: drawn right, since the stub's geometry is the new part turned,
## and checked, read back and saved wrong.
func moved_by(part_id: String) -> Transform3D:
	var at: String = part_id
	var by := Transform3D.IDENTITY
	for _hop: int in 8:
		var info: PartInfo = parts.get(at)
		if info == null or not info.is_redirect() or not parts.has(info.moved_to):
			return by
		by = by * info.moved_by
		at = info.moved_to
	return by


## The colour [method resolve]'s part is drawn in for one placed by
## [param part_id]: the colour a stub on the way draws it in, the last that
## gives one (86037a draws 4548064a white, 15); -1 where none does and the
## part is drawn in the colour it is placed in.
func moved_colour(part_id: String) -> int:
	var at: String = part_id
	var colour: int = -1
	for _hop: int in 8:
		var info: PartInfo = parts.get(at)
		if info == null or not info.is_redirect() or not parts.has(info.moved_to):
			return colour
		if info.moved_colour >= 0:
			colour = info.moved_colour
		at = info.moved_to
	return colour


## The part a design places for [param part_id]: [method resolve]'s, and for
## one LDraw keeps only for old files, the part made now of the same shape
## and size. A design that knew 3660 from memory built a tug of nineteen
## 3660a, "~Slope Brick 45 2 x 2 Inverted without Inner Stopper Ring
## (Obsolete)", which the parts list and the BrickLink order then carried
## (walk180, 2026-10-23); 3660c is that slope as it is moulded today. An
## alias ("=Tail 2 x 3 x 2 Fin") is the part it names, drawn the same; an
## obsolete mould or a "~" part is the current part of its family (its name
## up to "with") in the same box, the closest named, then the most used.
## One with no such twin is itself. A part LDraw draws in one colour only
## (303923, a slope brick in blue) is the part it draws, placed in that
## colour ([method current_colour]): 3039 in blue. Only for what a design
## places, and for a file opened only such a part in one colour: otherwise it
## keeps the numbers its maker wrote.
func current(part_id: String) -> String:
	var at: String = resolve(part_id)
	# A stub that turns its part (3139 a quarter round to 3139b) is placed
	# through BrickWorld, which turns it; renamed here it would not be.
	if moved_by(part_id) != Transform3D.IDENTITY:
		return part_id
	_current_lock.lock()
	if _current_of.is_empty():
		_index_current()
	var twin: String = str(_current_of.get(at, at))
	_current_lock.unlock()
	return twin


## The colour [method current] places [param part_id] in, for a part LDraw
## draws in one colour only, kept for old files: 1 (blue) for 303923, which is
## 3039 in blue. -1 for every other part, which keeps the colour it is given.
## A design placing 241901, a white 3 x 6 plate, was given 2419 in its own
## red, and a file's 303923 opened as itself, for its parts list and its
## BrickLink order to carry.
func current_colour(part_id: String) -> int:
	_current_lock.lock()
	if _current_of.is_empty():
		_index_current()
	var colour: int = int(_colour_of.get(resolve(part_id), -1))
	_current_lock.unlock()
	return colour


## Whether [param part_id] is a part LDraw keeps only for old files that
## [method current] places as another: what a search leaves out.
func superseded(part_id: String) -> bool:
	_current_lock.lock()
	if _current_of.is_empty():
		_index_current()
	var twin: String = str(_current_of.get(part_id, part_id))
	_current_lock.unlock()
	return twin != part_id


## Every part [method superseded] says is, as one set (id -> true), for a
## loop over the whole catalogue: taken under the lock once, where a call a
## part took it 30,000 times. On the web the page's thread cannot sleep on a
## lock, so it spun while the search's index (prepare_search) held it, 0.4 s
## of a first visit's start (webload, 2026-10-30). Not changed once made; a
## catalogue read again makes a new one.
func superseded_ids() -> Dictionary:
	_current_lock.lock()
	if _current_of.is_empty():
		_index_current()
	var old: Dictionary = _superseded
	_current_lock.unlock()
	return old


## Whether the index [method current] reads is made, asked without waiting:
## a worker making it (prepare_search's _offered_ids) holds its lock all the
## while, and the page's thread spins on a lock. Made by a caller on that
## thread, it held the app's start 1.4 s (viewopen, 2026-11-24).
func current_here() -> bool:
	if not _current_lock.try_lock():
		return false
	var here: bool = not _current_of.is_empty()
	_current_lock.unlock()
	return here


## Whether LDraw keeps [param info] only for old files: an alias, an
## obsolete mould, a "~" part (which LDraw files as not to be used alone).
static func is_stale(info: PartInfo) -> bool:
	if info == null or info.is_redirect() or info.custom:
		return false
	var name: String = info.name.strip_edges()
	return name.begins_with("~") or name.begins_with("=") \
		or info.category == "Obsolete" or name.contains("(Obsolete)")


## What a part is before what it is with: "slope brick 45 2 x 2 inverted" for
## every 3660, "window 1 x 3 x 2 classic" for 31b and 31bc01.
static func family_of(info: PartInfo) -> String:
	var name: String = info.name.to_lower().replace("(obsolete)", "").replace("(complete)", "")
	name = name.lstrip("~=_ ")
	for cut: String in [" with ", " without ", " ("]:
		var found: int = name.find(cut)
		if found > 0:
			name = name.substr(0, found)
	return " ".join(name.split(" ", false))


var _current_of: Dictionary = {}
## The parts [member _current_of] gives another for (superseded_ids).
var _superseded: Dictionary = {}
var _current_lock := Mutex.new()


func _index_current() -> void:
	# The stale parts first, by a look at their names, so that only a current
	# part sharing one's mesh or box is read further: a second's work over
	# every part's name was a tenth of that.
	var stale: Array[PartInfo] = []
	var meshes: Dictionary = {}
	var boxes: Dictionary = {}
	for id: String in _ordered_ids:
		var info: PartInfo = parts[id]
		if is_stale(info):
			stale.append(info)
			meshes[info.mesh_hash] = true
			for key: String in _sizes_near(info):
				boxes[key] = true
	var by_mesh: Dictionary = {}
	var by_family: Dictionary = {}
	for id: String in _ordered_ids:
		var info: PartInfo = parts[id]
		if info.is_redirect() or info.custom or not info.reachable or is_stale(info):
			continue
		if meshes.has(info.mesh_hash):
			if not by_mesh.has(info.mesh_hash):
				by_mesh[info.mesh_hash] = []
			(by_mesh[info.mesh_hash] as Array).append(info)
		if boxes.has(_size_key(info.size)):
			var family: String = family_of(info)
			if not by_family.has(family):
				by_family[family] = []
			(by_family[family] as Array).append(info)
	for info: PartInfo in stale:
		var id: String = info.id
		var twins: Array = by_mesh.get(info.mesh_hash, [])
		# A print only by its drawing: another print of the mould in the same
		# box is another picture (3626bp30's messy hair is not 3626bp7g's glasses).
		if twins.is_empty() and info.decor() == 0:
			for other: PartInfo in by_family.get(family_of(info), []):
				if other.decor() == 0 \
						and other.bounds.position.distance_to(info.bounds.position) <= 1.0 \
						and other.bounds.end.distance_to(info.bounds.end) <= 1.0:
					twins.append(other)
		var best: PartInfo = null
		var best_score: float = -1.0
		var words: PackedStringArray = _name_words(info)
		var says: PackedStringArray = _clauses(info)
		for other: PartInfo in twins:
			var theirs: PackedStringArray = _name_words(other)
			var shared: int = 0
			for word: String in words:
				if theirs.has(word):
					shared += 1
			# What it is with or without first: 3660a is "without Inner
			# Stopper Ring", as 3660c is and 7261, "with Inner Stopper
			# Ring without Bottom Stud", is not, though its words are closer.
			var agreed: int = 0
			for clause: String in _clauses(other):
				if says.has(clause):
					agreed += 1
			var score: float = agreed + float(shared) / float(maxi(1, words.size() + theirs.size() - shared))
			# Of two named alike, the one sets use, and the one made now.
			score += (0.01 if other.in_sets > 0 else 0.0) + (0.005 if other.still_made() else 0.0)
			if score > best_score or (is_equal_approx(score, best_score) and best != null
					and other.in_sets > best.in_sets):
				best_score = score
				best = other
		_current_of[id] = best.id if best != null else id
	_index_colours()
	# Read once every part is in it, those drawn in one colour too: read
	# before them, search offered 303923 beside the 3039 it places (corefix,
	# 2026-10-31).
	# Into the table in place (empty until now, as _catalogue_read leaves it):
	# made by a reader on a worker, it is made for the library it is a
	# version of too (begin_reading), which holds the same table.
	for id: Variant in _current_of:
		if str(_current_of[id]) != str(id):
			_superseded[id] = true
	# Marked as built even where nothing is stale.
	_current_of[""] = ""


## The parts LDraw draws in one colour (PartInfo.fixed_colour) -> that
## colour, [method _index_current]'s with them: each is the part it draws, in
## that colour. The catalogue says what each draws only by its geometry, so
## it is the part of the same box and the same triangles that takes any
## colour, the current before one kept for old files, the plain mould before
## a print, then the one named most alike (2419 for 241901, "~_Plate 3 x 6
## without Corners White", over its alias 43127), then the most used; and that
## part's own current twin. One whose drawing no part made now has (73587, a
## hinge stick and its base as one) is itself.
var _colour_of: Dictionary = {}


func _index_colours() -> void:
	_colour_of.clear()
	var drawn: Dictionary = {}    ## box and triangles -> the parts drawn so
	for id: String in _ordered_ids:
		if (parts[id] as PartInfo).fixed_colour >= 0:
			drawn[_drawn_key(parts[id])] = []
	if drawn.is_empty():
		return
	for id: String in _ordered_ids:
		var info: PartInfo = parts[id]
		if info.recolourable and not info.kind.contains("Physical_Colour") and not info.is_redirect() \
				and not info.custom and drawn.has(_drawn_key(info)):
			(drawn[_drawn_key(info)] as Array).append(info)
	for id: String in _ordered_ids:
		var info: PartInfo = parts[id]
		if info.fixed_colour < 0:
			continue
		var words: PackedStringArray = _name_words(info)
		var best: PartInfo = null
		var best_score: float = -1.0
		for other: PartInfo in drawn[_drawn_key(info)]:
			var shared: int = 0
			for word: String in _name_words(other):
				if words.has(word):
					shared += 1
			var score: float = (4.0 if not is_stale(other) else 0.0) \
				+ (2.0 if other.decor() == 0 else 0.0) + shared * 0.01 + other.in_sets * 1e-7
			if score > best_score:
				best_score = score
				best = other
		var now: String = str(_current_of.get(best.id, best.id)) if best != null else ""
		# Only for a part made now: one drawing only an alias kept for old
		# files has (4298609's helmet, 30124) is itself.
		if now.is_empty() or is_stale(parts[now]):
			continue
		_colour_of[id] = info.fixed_colour
		_current_of[id] = now


## A part's box to the LDU and its triangles: what a part drawn in one colour
## shares with the part it draws.
static func _drawn_key(info: PartInfo) -> String:
	return "%s %s %d" % [Vector3i(info.bounds.position.round()), Vector3i(info.bounds.end.round()),
		info.triangles]


## A size to four LDU, and the sizes a part within one LDU of [param info]'s
## may be filed under.
static func _size_key(size: Vector3) -> String:
	return "%d %d %d" % [floori(size.x / 4.0), floori(size.y / 4.0), floori(size.z / 4.0)]


static func _sizes_near(info: PartInfo) -> PackedStringArray:
	var out := PackedStringArray()
	for dx: float in [-2.0, 0.0, 2.0]:
		for dy: float in [-2.0, 0.0, 2.0]:
			for dz: float in [-2.0, 0.0, 2.0]:
				var key: String = _size_key(info.size + Vector3(dx, dy, dz))
				if not out.has(key):
					out.append(key)
	return out


## What a name says a part is with and without, a clause each: "without
## inner stopper ring", "with flat bottom pin", "with small holes".
static func _clauses(info: PartInfo) -> PackedStringArray:
	var out := PackedStringArray()
	var name: String = " ".join(info.name.to_lower().replace("(obsolete)", "").replace(",", " ")
		.lstrip("~=_ ").split(" ", false))
	var keyword: String = ""
	var clause := PackedStringArray()
	for word: String in (name + " with").split(" ", false):
		if word == "with" or word == "without" or (word == "and" and not keyword.is_empty()):
			if not keyword.is_empty() and not clause.is_empty():
				out.append(keyword + " " + " ".join(clause))
			clause = PackedStringArray()
			if word != "and":
				keyword = word
		elif not keyword.is_empty():
			clause.append(word)
	return out


static func _name_words(info: PartInfo) -> PackedStringArray:
	var out := PackedStringArray()
	var name: String = info.name.to_lower().replace("(obsolete)", "").lstrip("~=_ ")
	for word: String in name.split(" ", false):
		if not word in ["x", "with", "and", "the"] and not out.has(word):
			out.append(word)
	return out


func ids() -> PackedStringArray:
	return _ordered_ids
