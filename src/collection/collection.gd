## What a person owns, and the sums done with it.
##
## A collection is what somebody said they have: sets by number, and
## loose parts by part, colour and how many. Everything here is in LDraw's
## numbers — api/collection.js maps every import into them before it is
## kept — so a part the model uses and a part in the drawer can be
## compared directly.
##
## The sums, all pure, so a probe checks them with numbers it chose:
##
##   pool        the sets expanded through their inventories, plus the
##               loose parts: part and colour -> how many are on hand
##   shortfall   what a model needs that the pool cannot give
##   plan        the same, with what could stand in: the part in another
##               colour that is spare, or two smaller parts in the right
##               colour that make the same footprint
##   coverage    how much of a model the pool already holds, for ranking
##               what could be built
##
## A part is compared by the number it means today (PartLibrary.resolve:
## LDraw retires numbers and keeps a stub) and a colour by the one a shop
## files it under (PartLibrary.plain_code: a tyre in Rubber Black is a
## Black tyre), on both sides, so the two ends of a comparison cannot be
## spelled differently.
class_name Collection
extends RefCounted

## [{"set": "10237-1", "qty": 1, "spares": false, "src": "hand"}, ...]. A
## set with parts missing says which ("missing", [method missing_lots]); a
## minifigure is kept here by BrickLink's number ("fig", [method is_fig]).
var sets: Array = []
## [{"part": "3001", "colour": 4, "qty": 12, "src": "hand"}, ...]. Each lot
## and set says where it came from ("src", [constant SOURCES]; none for one
## kept before sources were), and a lot a session added says who instead
## ("by": "Claude") and which of its chats ("chat"). Each is a lot apart
## from the same part and colour from anywhere else, so a Rebrickable fetch
## replaces only what Rebrickable brought (fetched or exported: one list,
## the person's) and what was brought in before sources were, and taking
## back what a session added takes back exactly that (mybricks, mybricks2,
## 2026-11-06).
var parts: Array = []
## When the account last kept it, as the server says; empty when never.
var updated_at: String = ""
## The account's rev of it (supabase/collection_ops.sql): what Start over
## says it saw. Null when the account keeps none, or for a copy from
## before revs were.
var rev: Variant = null
## Where each part and colour is kept (partplaces, APP_UX9 #14): key
## ([method key_of]) -> the place as the person named it ("drawer 3"), one
## line of at most [constant MOST_PLACE] characters ([method place_text]).
## Apart from the lots, since a drawer holds a part and colour whatever
## brought it; kept with the account (api/collection.js op "place").
var places: Dictionary = {}
## Whether what this was read from said where things are kept: false for a
## copy an older build wrote, which keeps no places (it drops them, and
## says nothing of what it never knew), or one from before places were.
var places_read: bool = false

## Where a lot or a set came from, and the words My collection heads it
## with. "hand" is My collection's own: a lot added there, a set typed.
const SOURCES := {
	"hand": "Loose parts",
	"rebrickable": "From Rebrickable",
	"bricklink_xml": "From a BrickLink XML",
	"": "Loose parts brought in before",
}

## Set numbers [method pool] was given no inventory for, last time.
var unknown_sets: PackedStringArray = PackedStringArray()


static func from_json(data: Variant) -> Collection:
	var made := Collection.new()
	if typeof(data) != TYPE_DICTIONARY:
		return made
	var body: Dictionary = data
	for entry: Variant in body.get("sets", []):
		if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("set", "")) != "":
			var kept: Dictionary = {"set": str(entry["set"]), "qty": maxi(1, int(entry.get("qty", 1))),
				"spares": bool(entry.get("spares", false))}
			var from: String = _text(entry, "src")
			if not from.is_empty():
				kept["src"] = from
			_read_set_marks(entry, kept)
			made.sets.append(kept)
	for entry: Variant in body.get("parts", []):
		if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("part", "")) != "":
			var lot: Dictionary = {"part": str(entry["part"]), "colour": int(entry.get("colour", 0)),
				"qty": maxi(1, int(entry.get("qty", 1)))}
			var by: String = _text(entry, "by")
			if not by.is_empty():
				lot["by"] = by
				var chat: String = _text(entry, "chat")
				if not chat.is_empty():
					lot["chat"] = chat
			else:
				var from: String = _text(entry, "src")
				if not from.is_empty():
					lot["src"] = from
			made.parts.append(lot)
	var when: Variant = body.get("updated_at")
	made.updated_at = str(when) if when != null else ""
	var kept_rev: Variant = body.get("rev")
	made.rev = int(kept_rev) if kept_rev is float or kept_rev is int else null
	# partplaces: each place as the account spells it, anything else left out.
	var kept_places: Variant = body.get("places")
	if kept_places is Dictionary:
		made.places_read = true
		for key: Variant in kept_places:
			var place: Variant = kept_places[key]
			if key is String and _PLACE_KEY.search(key) != null and place is String \
					and not (place as String).is_empty() and place_text(place) == place \
					and (place as String).length() <= MOST_PLACE:
				made.places[key] = place
	return made


static func _text(entry: Dictionary, field: String) -> String:
	return str(entry.get(field, "")) if entry.get(field) != null else ""


func to_json() -> Dictionary:
	return {"sets": sets, "parts": parts, "places": places, "updated_at": updated_at, "rev": rev}


## A lot or a set as an op names it (api/collection.js lotId): its part and
## colour, or its set number, and whose it is. No count.
static func named(entry: Dictionary) -> Dictionary:
	var out: Dictionary = {"set": entry["set"]} if entry.has("set") \
		else {"part": entry["part"], "colour": int(entry["colour"])}
	for field: String in ["src", "by", "chat"]:
		if not str(entry.get(field, "")).is_empty():
			out[field] = entry[field]
	# A minifigure is named as one (mysets): its number is no set's.
	if entry.has("set") and is_fig(entry):
		out["fig"] = true
	return out


## A session's name as a person reads it, the account's way
## (api/collection.js whoName): any printable name, with control
## characters, line breaks and the marks that turn text round made spaces,
## spaces run together, trimmed, 60 characters at most.
static func who_name(raw: String) -> String:
	var out := ""
	for at: int in raw.length():
		var c: int = raw.unicode_at(at)
		var gone: bool = c < 32 or (c >= 127 and c <= 159) or c == 0x2028 or c == 0x2029 \
			or (c >= 0x202A and c <= 0x202E) or (c >= 0x2066 and c <= 0x2069)
		out += " " if gone else String.chr(c)
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.lstrip(" ").rstrip(" ").left(60).rstrip(" ")


func is_empty() -> bool:
	return sets.is_empty() and parts.is_empty()


func set_numbers() -> PackedStringArray:
	var out := PackedStringArray()
	for entry: Dictionary in sets:
		out.append(str(entry["set"]))
	return out


func loose_pieces() -> int:
	var total: int = 0
	for entry: Dictionary in parts:
		total += int(entry["qty"])
	return total


## The loose lots the person gave themselves, in their order; only those
## from [param from] when it is given ("" for those kept before sources).
func own_lots(from: Variant = null) -> Array:
	return parts.filter(func(lot: Dictionary) -> bool:
		return str(lot.get("by", "")).is_empty() and (from == null or str(lot.get("src", "")) == str(from)))


## The loose lots a session added, in their order; only [param chat]'s
## when one is named.
func added_lots(chat: String = "") -> Array:
	return parts.filter(func(lot: Dictionary) -> bool:
		return not str(lot.get("by", "")).is_empty() \
			and (chat.is_empty() or str(lot.get("chat", "")) == chat))


## The lot [param part] in [param colour] of [param by]'s and [param chat]'s,
## or, when [param by] is empty, the person's own from [param from] (any
## source when null); {} when there is none.
func lot_of(part: String, colour: int, by: String = "", chat: String = "", from: Variant = null) -> Dictionary:
	for lot: Dictionary in parts:
		if str(lot["part"]) == part and int(lot["colour"]) == colour \
				and str(lot.get("by", "")) == by and str(lot.get("chat", "")) == chat \
				and (not by.is_empty() or from == null or str(lot.get("src", "")) == str(from)):
			return lot
	return {}


## The one spelling of a part and a colour that both sides are compared by.
static func key_of(part: String, colour: int, library: PartLibrary = null) -> String:
	var id: String = part.to_lower()
	var code: int = colour
	if library != null:
		id = library.resolve(id)
		code = library.plain_code(colour)
	return "%s/%d" % [id, code]


static func part_of(key: String) -> String:
	return key.get_slice("/", 0)


static func colour_of(key: String) -> int:
	return int(key.get_slice("/", 1))


## Everything free to build with: part and colour -> how many.
##
## [param inventories] is set number -> its record from
## tools/collection_data.py ({"n", "y", "p": [[part, colour, qty]], "s"}).
## A set with no record is counted in [member unknown_sets] and adds
## nothing, rather than being guessed at.
##
## A copy kept built ([method built_of]) stands on a shelf, so its parts are
## not here (keptbuilt). Its spares are: they are what was left over when it
## was built. The parts marked missing come off the copies still apart, as
## far as those hold them, so nothing is counted that may not be there.
##
## A set is counted once by its number, all its entries together (kbfix):
## the copies are alike, so which entry holds a Built mark or a missing one
## changes nothing. Two copies, one built and three 3001s missing, count
## the same as one entry or as two, the marks on either.
func pool(inventories: Dictionary, library: PartLibrary = null) -> Dictionary:
	var on_hand: Dictionary = {}
	unknown_sets = PackedStringArray()
	for entry: Dictionary in parts:
		_add(on_hand, key_of(str(entry["part"]), int(entry["colour"]), library), int(entry["qty"]))
	# Each number's copies, those kept built, and those whose spares were
	# kept. A minifigure adds nothing: no inventory of BrickLink's is here
	# (mysets).
	var numbers: Dictionary = {}
	for entry: Dictionary in sets:
		if is_fig(entry):
			continue
		var number: String = str(entry["set"])
		if not numbers.has(number):
			numbers[number] = {"copies": 0, "built": 0, "spares": 0}
		var held: Dictionary = numbers[number]
		var copies: int = maxi(1, int(entry.get("qty", 1)))
		held["copies"] = int(held["copies"]) + copies
		held["built"] = int(held["built"]) + built_of(entry)
		if bool(entry.get("spares", false)):
			held["spares"] = int(held["spares"]) + copies
	var marked: Dictionary = marks(library)
	for number: String in numbers:
		var record: Variant = inventories.get(number)
		if typeof(record) != TYPE_DICTIONARY:
			unknown_sets.append(number)
			continue
		var held: Dictionary = numbers[number]
		var apart: int = int(held["copies"]) - int(held["built"])
		# Only what is really there: the parts marked missing are not (mysets).
		# They are marked against the inventory's lots, never its spares, so
		# they come off the apart copies' lots alone: the rest are missing
		# from a copy on the shelf, whose parts are not counted anyway.
		var gone: Dictionary = ((marked.get(number, {}) as Dictionary).get("missing", {}) as Dictionary).duplicate()
		for row: Variant in (record as Dictionary).get("p", []):
			var lot: Array = row
			var key: String = key_of(str(lot[0]), int(lot[1]), library)
			var count: int = int(lot[2]) * apart
			var taken: int = mini(count, int(gone.get(key, 0)))
			if taken > 0:
				gone[key] = int(gone[key]) - taken
			_add(on_hand, key, count - taken)
		for row: Variant in (record as Dictionary).get("s", []):
			var spare: Array = row
			_add(on_hand, key_of(str(spare[0]), int(spare[1]), library), int(spare[2]) * int(held["spares"]))
	return on_hand


static func _add(into: Dictionary, key: String, count: int) -> void:
	into[key] = int(into.get(key, 0)) + count


## What a model needs, in the same spelling as [method pool]: part and
## colour -> how many. From the parts list the app already makes.
static func needs_of(stock: Inventory, library: PartLibrary = null) -> Dictionary:
	var needs: Dictionary = {}
	for lot: Inventory.Lot in stock.lots:
		if lot.custom or (library != null and not ownable(lot.part_id, library)):
			continue
		_add(needs, key_of(lot.part_id, lot.color_code, library), lot.count)
	return needs


## Whether anybody owns [param part] on its own. Not a sticker, which comes
## on its set's sheet; not a link of a chain or a hose drawn link by link
## (LDraw's Flexible_Section); and not one of the pieces LDraw draws a
## bigger part with and names with a ~ (a train wheel's axle, a motor's
## case, a hose's centre section), unless the ~ only says the number moved
## or is obsolete. A model drawing them needs the whole thing, which no
## parts list names. A number LDraw moved is judged by the one it means
## today: OMR files draw pneumatic tubes in segments under their old
## numbers. api/_owned.js deriveOwnedFacts is the same rule.
static func ownable(part: String, library: PartLibrary) -> bool:
	var info: PartLibrary.PartInfo = library.parts.get(library.resolve(part))
	if info == null or info.category == "Sticker" or info.kind.contains("Flexible_Section"):
		return false
	return not info.name.begins_with("~") or info.is_redirect() or info.name.contains("(Obsolete)")


## What a model file needs, read with the app's own LDraw reader so a
## model counts the same here as it does when opened.
static func needs_of_ldraw(text: String, library: PartLibrary = null) -> Dictionary:
	var needs: Dictionary = {}
	var model: LdrModel = LdrModel.parse(text, "model")
	if model == null:
		return needs
	var known: Dictionary = library.parts if library != null else {}
	for placement: LdrModel.Placement in model.flatten(known):
		# Not a part anyone can own: a primitive drawn straight into the
		# model (a hose as a run of cylinders), a sub-model the file names
		# and does not carry, or a piece nobody has on its own ([method
		# ownable]). Counting them made a set's own model look a quarter
		# missing to the person who owns the set.
		if library != null and not ownable(placement.part_id, library):
			continue
		_add(needs, key_of(placement.part_id, placement.color_code, library), 1)
	return needs


## Another moulding of one part, written as one more letter on its number:
## 3794a and 3794b are the jumper plate without and with its groove, 3660a
## and 3660b the inverted slope before and after its stopper ring. Either
## builds the model, so one stands in for the other before anything is
## called short. A number with more after the letter (3626bp01,
## 973pr1234c01) is a print or an assembly, and is only ever itself.
const _MOULD := "^([ux]?\\d+)[a-z]$"
static var _mould: RegEx = RegEx.create_from_string(_MOULD)


static func family_of(part: String) -> String:
	var found: RegExMatch = _mould.search(part)
	return found.get_string(1) if found != null else part


## What of the pool goes to the model, piece by piece: its own part in its
## own colour first, then another moulding of it in that colour, each piece
## given once.
##
## {"have": {key -> pieces covered}, "spare": {key -> pieces left over},
##  "moulds": {key -> [[other key, pieces]]}}
static func allocate(needs: Dictionary, on_hand: Dictionary) -> Dictionary:
	var spare: Dictionary = on_hand.duplicate()
	var have: Dictionary = {}
	for key: String in needs:
		var take: int = mini(int(needs[key]), int(spare.get(key, 0)))
		have[key] = take
		if take > 0:
			spare[key] = int(spare[key]) - take
	var siblings: Dictionary = {}
	for key: String in spare:
		if int(spare[key]) <= 0:
			continue
		var family: String = "%s/%d" % [family_of(part_of(key)), colour_of(key)]
		if family != key:
			if not siblings.has(family):
				siblings[family] = []
			(siblings[family] as Array).append(key)
	var moulds: Dictionary = {}
	var keys: Array = needs.keys()
	keys.sort()
	for key: String in keys:
		var left: int = int(needs[key]) - int(have[key])
		if left <= 0:
			continue
		var family: String = "%s/%d" % [family_of(part_of(key)), colour_of(key)]
		for other: String in siblings.get(family, []) + ([family] if spare.has(family) and family != key else []):
			if left <= 0:
				break
			if other == key:
				continue
			var take: int = mini(left, int(spare.get(other, 0)))
			if take <= 0:
				continue
			spare[other] = int(spare[other]) - take
			have[key] = int(have[key]) + take
			left -= take
			if not moulds.has(key):
				moulds[key] = []
			(moulds[key] as Array).append([other, take])
	return {"have": have, "spare": spare, "moulds": moulds}


## What is short: [{"key", "part", "colour", "need", "have", "short",
## "moulds"}], the biggest shortfall first, then by part. "moulds" names
## the other mouldings counted as had.
static func shortfall(needs: Dictionary, on_hand: Dictionary, given: Dictionary = {}) -> Array:
	var shared: Dictionary = given if not given.is_empty() else allocate(needs, on_hand)
	var out: Array = []
	for key: String in needs:
		var need: int = int(needs[key])
		var have: int = int(shared["have"].get(key, 0))
		if have < need:
			out.append({"key": key, "part": part_of(key), "colour": colour_of(key),
				"need": need, "have": have, "short": need - have,
				"moulds": shared["moulds"].get(key, [])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["short"]) != int(b["short"]):
			return int(a["short"]) > int(b["short"])
		return str(a["key"]) < str(b["key"]))
	return out


## How much of a model is already on hand.
##
## {"pieces", "owned", "exact": 0-1, "any_colour": 0-1, "missing"}:
## exact counts a piece only in its own colour (in either moulding);
## any_colour counts the shape in whatever colour it is owned, which is
## what a builder willing to swap colours has.
static func coverage(needs: Dictionary, on_hand: Dictionary) -> Dictionary:
	var shared: Dictionary = allocate(needs, on_hand)
	var pieces: int = 0
	var owned: int = 0
	var need_by_part: Dictionary = {}
	for key: String in needs:
		var need: int = int(needs[key])
		pieces += need
		owned += int(shared["have"].get(key, 0))
		_add(need_by_part, family_of(part_of(key)), need)
	var have_by_part: Dictionary = {}
	for key: String in on_hand:
		var part: String = family_of(part_of(key))
		if need_by_part.has(part):
			_add(have_by_part, part, int(on_hand[key]))
	var shaped: int = 0
	for part: String in need_by_part:
		shaped += mini(int(need_by_part[part]), int(have_by_part.get(part, 0)))
	return {"pieces": pieces, "owned": owned, "missing": pieces - owned,
		"exact": float(owned) / pieces if pieces > 0 else 0.0,
		"any_colour": float(maxi(shaped, owned)) / pieces if pieces > 0 else 0.0}


## An official model's parts as its own set holds them.
##
## The Official Model Repository draws a set by hand from its instructions,
## and Rebrickable counts the box, and the two often say one piece two
## ways: a colour read differently (Light Grey for Light Bluish Grey, an
## old code for Flat Silver), an alias, an assembly drawn as its parts or
## listed as them (a figure's arms and hands apart from its torso, a lever
## and its base), another mould or print of the same shape (one of the
## Siege Tower's soldiers drawn with another's torso). Counted as drawn, the
## Turbo Track Racer's own model was 96% buildable from the Turbo Track
## Racer and the Siege Tower's 84% from the Siege Tower.
##
## So each piece drawn is matched to a piece of the set, each given once:
## the same part and colour; another mould of it ([method family_of]); its
## parts, where it is drawn as an assembly or an alias and the set has
## them; the set's assembly or alias, where it is drawn as the parts; the
## same part in another colour the set has left; another part of the same
## shape (category, size and studs) in its colour. What none of these
## finds stays as drawn, and shows as missing to the person who owns the
## set: the model draws more than the box holds.
##
## [param needs] and [param held] are key -> count in [method key_of]'s
## spelling; [param made_of] is an LDraw shortcut's or alias's number ->
## [[part, colour]], 16 for the colour it is placed in (empty for anything
## else). Returns the model's needs in the set's keys.
static func as_its_set(needs: Dictionary, held: Dictionary, made_of: Callable,
		library: PartLibrary) -> Dictionary:
	var left: Dictionary = held.duplicate()
	var inside: Dictionary = {}   ## what the assemblies given hold that nothing drawn took yet
	var out: Dictionary = {}
	var short: Dictionary = {}
	for key: String in _sorted(needs):
		var take: int = mini(int(needs[key]), int(left.get(key, 0)))
		if take > 0:
			_add(out, key, take)
			left[key] = int(left[key]) - take
		if int(needs[key]) > take:
			short[key] = int(needs[key]) - take
	var mould := func(key: String, other: String) -> bool:
		return colour_of(other) == colour_of(key) and family_of(part_of(other)) == family_of(part_of(key))
	_match(short, out, left, inside, mould, false)
	for key: String in _sorted(short):
		var pieces: Dictionary = _pieces(key, made_of, library)
		var count: int = int(short.get(key, 0))
		if pieces.is_empty() or count <= 0:
			continue
		short.erase(key)
		for piece: String in pieces:
			var want: int = int(short.get(piece, 0)) + int(pieces[piece]) * count
			var take: int = mini(want, int(left.get(piece, 0)))
			if take > 0:
				_add(out, piece, take)
				left[piece] = int(left[piece]) - take
			if want > take:
				short[piece] = want - take
			else:
				short.erase(piece)
	for whole: String in _sorted(left):
		var pieces: Dictionary = {} if int(left[whole]) <= 0 else _pieces(whole, made_of, library)
		while not pieces.is_empty() and int(left[whole]) > 0 \
				and pieces.keys().any(func(piece: String) -> bool: return short.has(piece)):
			left[whole] = int(left[whole]) - 1
			_add(out, whole, 1)
			for piece: String in pieces:
				var used: int = mini(int(pieces[piece]), int(short.get(piece, 0)))
				if used > 0:
					short[piece] = int(short[piece]) - used
					if int(short[piece]) <= 0:
						short.erase(piece)
				if int(pieces[piece]) > used:
					_add(inside, piece, int(pieces[piece]) - used)
	_match(short, out, left, inside, mould, false)
	_match(short, out, left, inside, func(key: String, other: String) -> bool:
		return family_of(part_of(other)) == family_of(part_of(key)), true)
	_match(short, out, left, inside, func(key: String, other: String) -> bool:
		if colour_of(other) != colour_of(key):
			return false
		var shape: Variant = _shape(part_of(key), library)
		return shape != null and shape == _shape(part_of(other), library), true)
	for key: String in short:
		_add(out, key, int(short[key]))
	return out


static func _sorted(counts: Dictionary) -> Array:
	var keys: Array = counts.keys()
	keys.sort()
	return keys


## Gives what is short of [param left] (taking a piece of the set) and of
## [param inside] (a piece an assembly already given holds), the pieces
## [param fits] allows; the most plentiful first when [param most_first].
static func _match(short: Dictionary, out: Dictionary, left: Dictionary, inside: Dictionary,
		fits: Callable, most_first: bool) -> void:
	for key: String in _sorted(short):
		for from: Dictionary in [inside, left]:
			var others: Array = []
			for other: String in from:
				if other != key and int(from[other]) > 0 and fits.call(key, other):
					others.append(other)
			others.sort_custom(func(a: String, b: String) -> bool:
				if most_first and int(from[a]) != int(from[b]):
					return int(from[a]) > int(from[b])
				return a < b)
			for other: String in others:
				var take: int = mini(int(short.get(key, 0)), int(from[other]))
				if take <= 0:
					break
				from[other] = int(from[other]) - take
				short[key] = int(short[key]) - take
				if is_same(from, left):
					_add(out, other, take)
		if int(short.get(key, 0)) <= 0:
			short.erase(key)


## An assembly's or alias's pieces: key -> count, through nested
## shortcuts, its stickers left off (they come on the sheet). Empty for a
## part, and for an assembly with a piece nobody owns on its own (a train
## wheel's axle), which is then the one piece.
static func _pieces(key: String, made_of: Callable, library: PartLibrary, depth: int = 0) -> Dictionary:
	var info: PartLibrary.PartInfo = library.parts.get(part_of(key))
	if depth > 6 or info == null or not (info.kind.contains("Shortcut") or info.kind.contains("Alias")):
		return {}
	var out: Dictionary = {}
	for pair: Variant in made_of.call(part_of(key)):
		var child: String = library.resolve(str(pair[0]))
		var code: int = colour_of(key) if int(pair[1]) in [16, 24] else int(pair[1])
		var found: PartLibrary.PartInfo = library.parts.get(child)
		if found != null and found.category == "Sticker":
			continue
		if not ownable(child, library):
			return {}
		var at: String = key_of(child, code, library)
		var below: Dictionary = _pieces(at, made_of, library, depth + 1)
		if below.is_empty():
			_add(out, at, 1)
		for piece: String in below:
			_add(out, piece, int(below[piece]))
	return out


## What a part is shaped like, for another mould or print of it: its
## category, its size to the LDU and its studs. A number the catalogue
## does not have (Rebrickable's for a print LDraw has not drawn) is shaped
## like the part it is a print of.
static var _base: RegEx = RegEx.create_from_string("^[ux]?\\d+[a-z]?")


static func _shape(part: String, library: PartLibrary) -> Variant:
	var info: PartLibrary.PartInfo = library.parts.get(part)
	if info == null:
		var found: RegExMatch = _base.search(part)
		if found != null:
			info = library.parts.get(found.get_string(), library.parts.get(family_of(found.get_string())))
	if info == null:
		return null
	return [info.category, Vector3i(info.size.round()), info.stud_count]


## The shortfall, with what could stand in for each piece that is short.
##
## Each row of [method shortfall], plus "swaps" — [{"colour", "qty"}]: the
## same part in another colour, out of what the model does not itself use —
## and "combos" — [{"parts": [[part, each]], "qty"}]: two smaller bricks,
## plates or tiles in the needed colour that cover the same footprint (a
## 1 x 4 from two 1 x 2s, a 2 x 4 from two 1 x 4s) — and "left", what is
## still short after both. A spare piece is promised once: the largest
## shortfall is offered first, and what it is offered is no longer spare.
## [param library] names the bricks for the combinations; without one
## there are none.
static func plan(needs: Dictionary, on_hand: Dictionary, library: PartLibrary = null) -> Array:
	var shared: Dictionary = allocate(needs, on_hand)
	var spare: Dictionary = {}
	for key: String in shared["spare"]:
		if int(shared["spare"][key]) > 0:
			spare[key] = int(shared["spare"][key])
	var by_part: Dictionary = {}
	for key: String in spare:
		var part: String = part_of(key)
		if not by_part.has(part):
			by_part[part] = []
		(by_part[part] as Array).append(key)
	var sizes: Dictionary = _sizes(library)
	var rows: Array = shortfall(needs, on_hand, shared)
	for row: Dictionary in rows:
		var left: int = int(row["short"])
		var swaps: Array = []
		var others: Array = by_part.get(str(row["part"]), [])
		others.sort_custom(func(a: String, b: String) -> bool:
			return int(spare.get(a, 0)) > int(spare.get(b, 0)))
		for other: String in others:
			if left <= 0:
				break
			var take: int = mini(left, int(spare.get(other, 0)))
			if take <= 0:
				continue
			spare[other] = int(spare[other]) - take
			left -= take
			swaps.append({"colour": colour_of(other), "qty": take})
		var combos: Array = []
		if left > 0:
			for split: Array in _splits(str(row["part"]), sizes):
				if left <= 0:
					break
				var each: Dictionary = {}
				for piece: String in split:
					each[piece] = int(each.get(piece, 0)) + 1
				var can: int = left
				for piece: String in each:
					can = mini(can, int(spare.get(key_of(piece, int(row["colour"])), 0)) / int(each[piece]))
				if can <= 0:
					continue
				var named: Array = []
				for piece: String in each:
					var at: String = key_of(piece, int(row["colour"]))
					spare[at] = int(spare[at]) - can * int(each[piece])
					named.append([piece, int(each[piece])])
				combos.append({"parts": named, "qty": can})
				left -= can
		row["swaps"] = swaps
		row["combos"] = combos
		row["left"] = left
	return rows


## Plain bricks, plates and tiles by size: "Brick/1/4" -> "3010", the one
## real sets use most where LDraw draws several.
static var _sized: Dictionary = {}
static var _sized_for: PartLibrary = null
static var _size_of: Dictionary = {}
## Read and made under a lock: Brickify's stock asks on a worker while the
## collection asks here, and a table put on one thread while another copies
## it leaves the copy holding nothing, as Mechanism's gear table did
## (racefix, 2026-10-20).
static var _sizes_lock := Mutex.new()

static func _sizes(library: PartLibrary) -> Dictionary:
	if library == null:
		return {}
	_sizes_lock.lock()
	if _sized_for != library:
		_size_tables(library)
	var sized: Dictionary = _sized
	_sizes_lock.unlock()
	return sized


static func _size_tables(library: PartLibrary) -> void:
	_sized = {}
	_size_of = {}
	_sized_for = library
	var plain := RegEx.create_from_string("^(Brick|Plate|Tile) +(\\d+) +x +(\\d+)( +with +Groove)?$")
	var best: Dictionary = {}
	for id: String in library.parts:
		var info: PartLibrary.PartInfo = library.parts[id]
		if info.is_redirect():
			continue
		var found: RegExMatch = plain.search(info.name.strip_edges())
		if found == null:
			continue
		var across: int = mini(found.get_string(2).to_int(), found.get_string(3).to_int())
		var along: int = maxi(found.get_string(2).to_int(), found.get_string(3).to_int())
		var size: String = "%s/%d/%d" % [found.get_string(1), across, along]
		if not best.has(size) or info.in_sets > int(best[size]):
			best[size] = info.in_sets
			_sized[size] = id
	for size: String in _sized:
		_size_of[_sized[size]] = size


## Two smaller pieces of the same kind that cover a part's footprint:
## along its length first (a 1 x 6 from a 1 x 4 and a 1 x 2), then across
## it (a 2 x 4 from two 1 x 4s). The even split first, then the rest.
static func _splits(part: String, sizes: Dictionary) -> Array:
	_sizes_lock.lock()
	var size: String = str(_size_of.get(part, ""))
	_sizes_lock.unlock()
	if size.is_empty():
		return []
	var kind: String = size.get_slice("/", 0)
	var across: int = size.get_slice("/", 1).to_int()
	var along: int = size.get_slice("/", 2).to_int()
	var out: Array = []
	for first: int in range(along / 2, 0, -1):
		var a: String = str(sizes.get(_size_key(kind, across, first), ""))
		var b: String = str(sizes.get(_size_key(kind, across, along - first), ""))
		if not a.is_empty() and not b.is_empty():
			out.append([a, b])
	for first: int in range(across / 2, 0, -1):
		var a: String = str(sizes.get(_size_key(kind, first, along), ""))
		var b: String = str(sizes.get(_size_key(kind, across - first, along), ""))
		if not a.is_empty() and not b.is_empty():
			out.append([a, b])
	return out


static func _size_key(kind: String, one: int, other: int) -> String:
	return "%s/%d/%d" % [kind, mini(one, other), maxi(one, other)]


## The shortfall as a parts list of its own, so it leaves through the same
## wanted-list and Rebrickable writers a whole model does (ShopLists).
## [param stock] is the model's parts list, which carries every lot's
## names and numbers; each lot comes out at the count that is short.
static func shortfall_stock(stock: Inventory, rows: Array, library: PartLibrary = null) -> Inventory:
	var short: Dictionary = {}
	for row: Dictionary in rows:
		short[str(row["key"])] = int(row["short"])
	var out := Inventory.new()
	var given: Dictionary = {}
	for lot: Inventory.Lot in stock.lots:
		var key: String = key_of(lot.part_id, lot.color_code, library)
		var wanted: int = int(short.get(key, 0)) - int(given.get(key, 0))
		if lot.custom or wanted <= 0:
			continue
		var copy := Inventory.Lot.new()
		for field: String in ["part_id", "name", "color_code", "color_name", "lego_colour",
				"rebrickable_colour", "element", "rgb_hex", "each_grams", "custom",
				"bricklink_id", "rebrickable_id", "stand_in", "stand_in_name", "stand_in_element",
				"stand_in_rebrickable"]:
			copy.set(field, lot.get(field))
		copy.count = mini(wanted, lot.count)
		given[key] = int(given.get(key, 0)) + copy.count
		out.lots.append(copy)
		out.pieces += copy.count
		out.grams += copy.total_grams()
	return out


## BrickLink's catalogue page for a part, under BrickLink's number for it
## (PartLibrary.shop_part), in a colour where BrickLink has a number for
## it. Linked rather than priced: BrickLink's prices are
## behind its API's sign-up and its terms, and a page is what a buyer
## wants anyway.
static func bricklink_page(part: String, colour: int, library: PartLibrary = null) -> String:
	var number: int = library.bricklink_colour(colour) if library != null else -1
	var listed: String = library.shop_part(part, "BrickLink") if library != null else part
	var url: String = "https://www.bricklink.com/v2/catalog/catalogitem.page?P=%s" % listed.uri_encode()
	if number >= 0:
		url += "&idColor=%d" % number
	return url


## The few words a design brief uses to ask for the person's own parts.
const ONLY_MINE := ["my collection", "my own parts", "parts i own", "parts i have",
	"bricks i own", "bricks i have", "what i own", "what i have"]


## Whether a brief asks to be built from what the person owns.
static func wanted_in(brief: String) -> bool:
	var said: String = brief.to_lower()
	for words: String in ONLY_MINE:
		if said.contains(words):
			return true
	return false


## part -> {colour -> how many}, out of a pool.
static func by_part(on_hand: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in on_hand:
		var part: String = part_of(key)
		if not out.has(part):
			out[part] = {}
		(out[part] as Dictionary)[colour_of(key)] = int(on_hand[key])
	return out


## Search results with the parts the person owns first, each group in the
## order the search ranked it. The assistant's part ranking (search_parts)
## calls this for a brief that asks to be built from the collection.
static func owned_first(found: Array[PartLibrary.PartInfo], on_hand: Dictionary) -> Array[PartLibrary.PartInfo]:
	var held: Dictionary = by_part(on_hand)
	var mine: Array[PartLibrary.PartInfo] = []
	var rest: Array[PartLibrary.PartInfo] = []
	for info: PartLibrary.PartInfo in found:
		if held.has(info.id):
			mine.append(info)
		else:
			rest.append(info)
	return mine + rest


## What the search line says about a part and the person's collection:
## ", you own 14: Red 8, Black 6" or ", not in your collection".
static func owned_note(part: String, on_hand: Dictionary, library: PartLibrary = null) -> String:
	var colours: Dictionary = by_part(on_hand).get(part, {})
	if colours.is_empty():
		return ", not in your collection"
	var codes: Array = colours.keys()
	codes.sort_custom(func(a: int, b: int) -> bool: return int(colours[a]) > int(colours[b]))
	var named := PackedStringArray()
	var total: int = 0
	for code: int in codes:
		total += int(colours[code])
		if named.size() < 6:
			named.append("%s %d" % [_colour_name(code, library), int(colours[code])])
	return ", you own %d: %s" % [total, ", ".join(named)]


## What a run asked to use the person's collection is told with the brief:
## how much there is, and the colours and parts there are most of.
static func brief_note(on_hand: Dictionary, library: PartLibrary = null) -> String:
	var by_colour: Dictionary = {}
	var by_shape: Dictionary = {}
	var total: int = 0
	for key: String in on_hand:
		var count: int = int(on_hand[key])
		total += count
		_add(by_colour, str(colour_of(key)), count)
		_add(by_shape, part_of(key), count)
	var colours: Array = by_colour.keys()
	colours.sort_custom(func(a: String, b: String) -> bool: return int(by_colour[a]) > int(by_colour[b]))
	var shapes: Array = by_shape.keys()
	shapes.sort_custom(func(a: String, b: String) -> bool: return int(by_shape[a]) > int(by_shape[b]))
	var colour_words := PackedStringArray()
	for code: String in colours.slice(0, 12):
		colour_words.append("%s (%d)" % [_colour_name(int(code), library), int(by_colour[code])])
	var shape_words := PackedStringArray()
	for part: String in shapes.slice(0, 20):
		var info: PartLibrary.PartInfo = library.parts.get(part) if library != null else null
		shape_words.append("%s %s (%d)" % [part,
			PartWords.english(info.name) if info != null else "", int(by_shape[part])])
	return ("Build this only from the person's own collection: %d pieces in %d lots. "
		+ "Use parts and colours they own; search_parts lists what they own first and "
		+ "says how many of each colour. Where the design needs more of a part than they "
		+ "have, use another part they own in the same colour, or the same part in a colour "
		+ "they have spare.\nTheir colours, most first: %s.\nTheir most plentiful parts: %s.") % [
		total, on_hand.size(), ", ".join(colour_words), ", ".join(shape_words)]


static func _colour_name(code: int, library: PartLibrary) -> String:
	var found: PartLibrary.BrickColor = library.color(code) if library != null else null
	return found.name.replace("_", " ") if found != null else "colour %d" % code


# --- a set as it really is (mysets, APP_UX6 #6, 2026-11-07) ---------------
#
# Most people own old sets mixed in a tub (BrickBack, brick-tidy): a set
# with parts missing. A set entry says which lots it is short of
# ("missing": [{"part", "colour", "qty"}], in the numbers its inventory has
# them, kept by api/collection.js's "missing" op), and the pool counts only
# what is there. A set's own What do I need? is its inventory against what
# is there towards it: its own lots less those missing, and every loose lot,
# so a part found in the tub and added as a loose one counts towards it.
# Another set's parts do not: they are that set's, and taking them breaks
# it. A minifigure ("fig": true, BrickLink's number and "name") is kept and
# listed, and adds no parts: no inventory of BrickLink's minifigures is here.

## Whether a set entry is a minifigure.
static func is_fig(entry: Dictionary) -> bool:
	return entry.get("fig") == true


## A set entry's missing lots as kept: [{"part", "colour", "qty"}].
static func missing_lots(entry: Dictionary) -> Array:
	return entry.get("missing", []) if entry.get("missing") is Array else []


## A set entry's missing lots by [method key_of]: key -> count.
static func missing_keys(entry: Dictionary, library: PartLibrary = null) -> Dictionary:
	var out: Dictionary = {}
	for lot: Dictionary in missing_lots(entry):
		_add(out, key_of(str(lot["part"]), int(lot["colour"]), library), int(lot["qty"]))
	return out


## Every entry of set [param number] the person owns (typed, fetched from
## Rebrickable, a BrickLink list), minifigures apart, in the order kept.
func entries_of(number: String) -> Array:
	var out: Array = []
	for entry: Dictionary in sets:
		if str(entry["set"]) == number and not is_fig(entry):
			out.append(entry)
	return out


## What each set is marked as missing, one count per part per set (lbfix):
## set number -> {"copies": how many they own, "missing": key ([method
## key_of]) -> pieces}, every entry of that number together, so a mark kept
## under an older number of a part (179 for 6141) is the same mark. A set
## with nothing marked is left out. CollectionStore.marks, SetBin and
## edit_collection missing= all read it.
func marks(library: PartLibrary = null) -> Dictionary:
	var out: Dictionary = {}
	for entry: Dictionary in sets:
		if is_fig(entry):
			continue
		var number: String = str(entry["set"])
		if not out.has(number):
			out[number] = {"copies": 0, "missing": {}}
		out[number]["copies"] = int(out[number]["copies"]) + maxi(1, int(entry.get("qty", 1)))
		var gone: Dictionary = missing_keys(entry, library)
		for key: String in gone:
			_add(out[number]["missing"], key, int(gone[key]))
	for number: String in out.keys():
		if (out[number]["missing"] as Dictionary).is_empty():
			out.erase(number)
	return out


## How many of a set entry's copies stand built on a shelf (keptbuilt):
## none to all of them. Their parts are not free to build with ([method
## pool]); the mark is kept with the account as the entry's "built"
## (api/collection.js op "built"), and an older build reads the set without
## it.
static func built_of(entry: Dictionary) -> int:
	return built_count(entry.get("built"), maxi(1, int(entry.get("qty", 1)))) if not is_fig(entry) else 0


## How many copies a kept "built" says stand built, of [param copies]: a
## whole number, from none to all of them. Anything else (a string, true,
## 1.5) is none. One rule, the app's and the site's (api/_owned.js
## builtCount): JSON gives every number as a float, so a float counts only
## when it is whole.
static func built_count(value: Variant, copies: int) -> int:
	if value is int:
		return clampi(value, 0, copies)
	if value is float and is_finite(value) and value == floorf(value):
		return int(clampf(value, 0.0, float(copies)))
	return 0


## Each set kept built, all its copies together as the op "built" counts
## them: set number -> {"copies": how many they own, "built": how many of
## those are kept built, "pieces": the pieces of its inventory those built
## copies hold (0 when no inventory is in [param records])}. A set with none
## built is left out.
func kept_built(records: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	for entry: Dictionary in sets:
		if is_fig(entry):
			continue
		var number: String = str(entry["set"])
		if not out.has(number):
			out[number] = {"copies": 0, "built": 0, "pieces": 0}
		out[number]["copies"] = int(out[number]["copies"]) + maxi(1, int(entry.get("qty", 1)))
		out[number]["built"] = int(out[number]["built"]) + built_of(entry)
	for number: String in out.keys():
		if int(out[number]["built"]) == 0:
			out.erase(number)
			continue
		var pieces: int = 0
		for row: Variant in (records.get(number, {}) as Dictionary).get("p", []):
			pieces += int((row as Array)[2])
		out[number]["pieces"] = pieces * int(out[number]["built"])
	return out


## How many copies of set [param number] the person owns, every entry of it.
func copies_of(number: String) -> int:
	var total: int = 0
	for entry: Dictionary in entries_of(number):
		total += maxi(1, int(entry.get("qty", 1)))
	return total


## How many copies of every set the person owns, minifigures apart.
func copies_of_all() -> int:
	var total: int = 0
	for entry: Dictionary in sets:
		if not is_fig(entry):
			total += maxi(1, int(entry.get("qty", 1)))
	return total


## The sets as a Rebrickable sets list (Set Number, Quantity, Includes
## Spares, the columns Rebrickable's own export has), with a Built column of
## how many of each row's copies are kept built (keptbuilt), which
## api/collection.js reads back. Minifigures are left out: their numbers are
## BrickLink's, no set's.
func sets_csv() -> String:
	var lines := PackedStringArray(["Set Number,Quantity,Includes Spares,Built"])
	for entry: Dictionary in sets:
		if is_fig(entry):
			continue
		lines.append("%s,%d,%s,%d" % [str(entry["set"]), maxi(1, int(entry.get("qty", 1))),
			"True" if bool(entry.get("spares", false)) else "False", built_of(entry)])
	return "\r\n".join(lines) + "\r\n"


## The sets as a BrickLink XML (an INVENTORY of ITEMTYPE S, BrickLink's set
## numbers being Rebrickable's), the copies kept built an item of their own
## whose REMARKS say Built, which BrickLink keeps beside it and
## api/collection.js reads back (keptbuilt). Minifigures are left out.
func sets_xml() -> String:
	var lines := PackedStringArray(["<INVENTORY>"])
	for entry: Dictionary in sets:
		if is_fig(entry):
			continue
		var number: String = str(entry["set"]).xml_escape()
		var copies: int = maxi(1, int(entry.get("qty", 1)))
		var built: int = built_of(entry)
		if built > 0:
			lines.append("<ITEM><ITEMTYPE>S</ITEMTYPE><ITEMID>%s</ITEMID><QTY>%d</QTY><REMARKS>Built</REMARKS></ITEM>"
				% [number, built])
		if copies > built:
			lines.append("<ITEM><ITEMTYPE>S</ITEMTYPE><ITEMID>%s</ITEMID><QTY>%d</QTY></ITEM>" % [number, copies - built])
	lines.append("</INVENTORY>")
	return "\n".join(lines) + "\n"


## How many of [param part] in [param colour] a set entry is marked as missing.
static func missing_count(entry: Dictionary, part: String, colour: int) -> int:
	for lot: Dictionary in missing_lots(entry):
		if str(lot["part"]) == part and int(lot["colour"]) == colour:
			return int(lot["qty"])
	return 0


## The marks of a set entry as read ([method from_json]): its missing lots,
## each a part, an LDraw colour and a count of one or more; how many of its
## copies are kept built, one up to its count; and a minifigure's mark and
## name. Anything else is left out.
static func _read_set_marks(entry: Dictionary, kept: Dictionary) -> void:
	if entry.get("fig") == true:
		kept["fig"] = true
		var name: String = _text(entry, "name")
		if not name.is_empty():
			kept["name"] = name
		return
	var built: int = built_count(entry.get("built"), int(kept["qty"]))
	if built > 0:
		kept["built"] = built
	var missing: Array = []
	var listed: Array = entry.get("missing") if entry.get("missing") is Array else []
	for lot: Variant in listed:
		if lot is Dictionary and not str((lot as Dictionary).get("part", "")).is_empty() \
				and int((lot as Dictionary).get("qty", 0)) > 0:
			missing.append({"part": str(lot["part"]), "colour": int(lot.get("colour", 0)),
				"qty": int(lot["qty"])})
	if not missing.is_empty():
		kept["missing"] = missing


## What a set needs to be whole: its inventory's lots (no spares) times its
## copies, key -> count. [param record] is SetInventories'.
static func set_needs(entry: Dictionary, record: Dictionary, library: PartLibrary = null) -> Dictionary:
	var needs: Dictionary = {}
	var times: int = maxi(1, int(entry.get("qty", 1)))
	for row: Variant in record.get("p", []):
		var lot: Array = row
		_add(needs, key_of(str(lot[0]), int(lot[1]), library), int(lot[2]) * times)
	return needs


## What is there towards a set: its own lots less those marked missing, and
## every loose lot (the person's, an import's, a session's).
func toward_set(entry: Dictionary, record: Dictionary, library: PartLibrary = null) -> Dictionary:
	var there: Dictionary = set_needs(entry, record, library)
	var gone: Dictionary = missing_keys(entry, library)
	for key: String in gone:
		if there.has(key):
			there[key] = maxi(0, int(there[key]) - int(gone[key]))
	for lot: Dictionary in parts:
		_add(there, key_of(str(lot["part"]), int(lot["colour"]), library), int(lot["qty"]))
	return there


## How whole a set is: {"pieces" its inventory holds, "marked" missing (no
## more of a lot than it holds), "short" still once the loose parts are
## counted towards it, "loose" the missing ones the loose parts make up}.
func wholeness(entry: Dictionary, record: Dictionary, library: PartLibrary = null) -> Dictionary:
	var needs: Dictionary = set_needs(entry, record, library)
	var pieces: int = 0
	for key: String in needs:
		pieces += int(needs[key])
	var gone: Dictionary = missing_keys(entry, library)
	var marked: int = 0
	for key: String in gone:
		marked += mini(int(gone[key]), int(needs.get(key, 0)))
	var short: int = 0
	for row: Dictionary in shortfall(needs, toward_set(entry, record, library)):
		short += int(row["short"])
	return {"pieces": pieces, "marked": marked, "short": short, "loose": maxi(0, marked - short)}


## The sets with parts marked missing, closest to whole first: fewest
## pieces still short, then the smallest share of the set, then by number.
## Each {"entry", "record", "pieces", "marked", "short", "loose"}; a set
## with no inventory in [param records] is left out (nothing to count).
func closest_to_whole(records: Dictionary, library: PartLibrary = null) -> Array:
	var out: Array = []
	for entry: Dictionary in sets:
		if is_fig(entry) or missing_lots(entry).is_empty():
			continue
		var record: Variant = records.get(str(entry["set"]))
		if not record is Dictionary:
			continue
		var whole: Dictionary = wholeness(entry, record, library)
		whole["entry"] = entry
		whole["record"] = record
		out.append(whole)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["short"]) != int(b["short"]):
			return int(a["short"]) < int(b["short"])
		var x: float = float(a["short"]) / maxi(1, int(a["pieces"]))
		var y: float = float(b["short"]) / maxi(1, int(b["pieces"]))
		if not is_equal_approx(x, y):
			return x < y
		return str(a["entry"]["set"]) < str(b["entry"]["set"]))
	return out


## A set's inventory as a parts list, every lot named and numbered as the
## app's own lists are, so its shortfall leaves through the same wanted-list
## and Rebrickable writers a model's does ([method shortfall_stock]).
static func set_stock(entry: Dictionary, record: Dictionary, library: PartLibrary) -> Inventory:
	var stock := Inventory.new()
	var by_key: Dictionary = {}
	var times: int = maxi(1, int(entry.get("qty", 1)))
	for row: Variant in record.get("p", []):
		var lot: Array = row
		for _n: int in int(lot[2]) * times:
			stock._add(by_key, library, str(lot[0]), int(lot[1]))
	return stock


# --- where each part is kept (partplaces, APP_UX9 #14, 2026-11-17) ----------
#
# A builder with a sorted collection walks to the same drawers again and
# again. A place is free text, as the person names it ("drawer 3", "B3",
# "Technic case, tray 2"): storage differs too much from one person to the
# next for a container and a number to fit everybody, and a natural sort
# ([method place_less]) puts "drawer 2" before "drawer 10" all the same. It
# is kept by part and colour, as a BrickLink lot is, whatever brought it:
# the drawer holds the 3001 in red, not the set it came in. A person who
# sorts by part, every colour together, sets one place on all its colours
# at once (My collection's Where it's kept, edit_collection place=).

## The most characters a place is (api/collection.js MOST_PLACE).
const MOST_PLACE := 40
## A key as the account keeps one: a part number, a slash, a colour code.
static var _PLACE_KEY: RegEx = RegEx.create_from_string("^[a-z0-9][a-z0-9._-]{0,40}/[0-9]{1,9}$")


## A place as the person typed it, made one line the account's way
## (api/collection.js placeText): control characters, line breaks, every
## space of Unicode's and the marks that turn text round made spaces, the
## marks that take no room (U+200B, U+2060, U+FEFF) left out, so a place
## that looks blank is none; spaces run together, trimmed. Not cut: the
## caller refuses one over [constant MOST_PLACE].
static func place_text(raw: String) -> String:
	var out := ""
	for at: int in raw.length():
		var c: int = raw.unicode_at(at)
		if c == 0x200B or c == 0x2060 or c == 0xFEFF:
			continue
		var gone: bool = c < 32 or (c >= 127 and c <= 160) or c == 0x1680 or (c >= 0x2000 and c <= 0x200A) \
			or c == 0x2028 or c == 0x2029 or (c >= 0x202A and c <= 0x202F) or c == 0x205F \
			or (c >= 0x2066 and c <= 0x2069) or c == 0x3000
		out += " " if gone else String.chr(c)
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.lstrip(" ").rstrip(" ")


## Where [param part] in [param colour] is kept, or "": by its key, and
## else by another moulding of the same part in the colour ([method
## family_of]: a 3794b found in the 3794a's drawer).
func place_of(part: String, colour: int, library: PartLibrary = null) -> String:
	return place_in(places, part, colour, library)


## [method place_of] in [param kept] (key -> place).
static func place_in(kept: Dictionary, part: String, colour: int, library: PartLibrary = null) -> String:
	if kept.is_empty():
		return ""
	var key: String = key_of(part, colour, library)
	if kept.has(key):
		return str(kept[key])
	var family: String = family_of(part_of(key))
	var code: int = colour_of(key)
	# A print or a pattern (3626bp01) is only itself.
	if family == part_of(key) and _MOULDED.search(part_of(key)) == null:
		return ""
	for other: String in kept:
		if colour_of(other) == code and family_of(part_of(other)) == family:
			return str(kept[other])
	return ""


static var _MOULDED: RegEx = RegEx.create_from_string("^[ux]?\\d+$")


## Whether place [param a] sorts before [param b] as a person reads them:
## case apart, and a run of digits as the number it is, so "drawer 2"
## comes before "drawer 10" and "B3" before "b12". An empty place (none)
## sorts last.
static func place_less(a: String, b: String) -> bool:
	if a.is_empty() != b.is_empty():
		return b.is_empty()
	var x: Array = _place_runs(a)
	var y: Array = _place_runs(b)
	for at: int in mini(x.size(), y.size()):
		if x[at] == y[at]:
			continue
		if x[at] is int and y[at] is int:
			return int(x[at]) < int(y[at])
		if x[at] is int or y[at] is int:
			return x[at] is int
		return str(x[at]) < str(y[at])
	if x.size() != y.size():
		return x.size() < y.size()
	return a < b


## [param text] lower-cased, as its runs: each run of digits a number (an
## int; past 18 digits, text), each run of anything else text.
static func _place_runs(text: String) -> Array:
	var out: Array = []
	var run: String = ""
	var digits: bool = false
	for c: String in text.to_lower():
		var is_digit: bool = c >= "0" and c <= "9"
		if not run.is_empty() and is_digit != digits:
			out.append(int(run) if digits and run.length() <= 18 else run)
			run = ""
		digits = is_digit
		run += c
	if not run.is_empty():
		out.append(int(run) if digits and run.length() <= 18 else run)
	return out


## Every part and colour the collection holds, by [method key_of]: its loose
## lots, and each set's inventory in [param records] (its spares too, built
## or apart: a set kept built still holds its parts). What a place may be
## set on (api/collection.js heldKeys, the same rule): key -> true.
func held_keys(records: Dictionary, library: PartLibrary = null) -> Dictionary:
	var out: Dictionary = {}
	for lot: Dictionary in parts:
		out[key_of(str(lot["part"]), int(lot["colour"]), library)] = true
	for entry: Dictionary in sets:
		if is_fig(entry):
			continue
		var record: Variant = records.get(str(entry["set"]))
		if not record is Dictionary:
			continue
		for row: Variant in (record as Dictionary).get("p", []) + (record as Dictionary).get("s", []):
			out[key_of(str((row as Array)[0]), int((row as Array)[1]), library)] = true
	return out


## Every place kept as a CSV: Part (LDraw's number), Colour (its LDraw code),
## Colour name and Place, in the order a walk round the drawers takes
## ([method place_less]), which [method read_places_csv] and My collection's
## Places CSV… read back. A place a spreadsheet would read as a formula
## (=, +, -, @ first) is written after a ', which reading back takes off;
## so is one that begins with a ' of its own, so it reads back with it.
func places_csv(library: PartLibrary = null) -> String:
	var keys: Array = places.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		if str(places[a]) != str(places[b]):
			return place_less(str(places[a]), str(places[b]))
		return a < b)
	var lines := PackedStringArray(["Part,Colour,Colour name,Place"])
	for key: String in keys:
		var place: String = str(places[key])
		if place.left(1) in CSV_GUARDED:
			place = "'" + place
		lines.append("%s,%d,%s,%s" % [Inventory._csv(part_of(key)), colour_of(key),
			Inventory._csv(_colour_name(colour_of(key), library)), Inventory._csv(place)])
	return "\r\n".join(lines) + "\r\n"


## The parts bin, whose colours by name a places CSV is read with
## (PartsBin.colours_named), by its path and never by name: the bin names
## a dozen scripts (the shelf, the thumbnails, the set's booklet) that name
## this back, and naming it here put them in the first screen's largest
## cycle, which compiles in one load holding every parse of it (phonefit,
## 2026-11-29; Keymap.SHELL says why that matters).
const PARTS_BIN := "res://src/ui/parts_bin.gd"


## A places CSV read ([method places_csv]'s, or a spreadsheet's with a
## Part, a Colour and a Place column: Color, Location, Drawer, Bin and
## Where are read as their names too): {"places": [{"part", "colour",
## "place"}] in the file's order, "bad": what could not be read, each "line
## N: why"}. A part by its LDraw number or BrickLink's, a colour by its
## LDraw code or its name. A place left empty takes one off.
static func read_places_csv(text: String, library: PartLibrary) -> Dictionary:
	var rows: Array = _csv_rows(text)
	var out: Array = []
	var bad := PackedStringArray()
	if rows.is_empty():
		return {"places": out, "bad": PackedStringArray(["the file is empty"])}
	var head: Array = (rows[0] as Array).map(func(cell: String) -> String: return cell.strip_edges().to_lower())
	# The headings as this app writes them, as others name them, and in the
	# app's other languages (the file is the person's, in theirs).
	var at_part: int = _column(head, ["part", "part number", "part num", "part_num", "item no", "itemid", "teil", "pièce",
		"piece", "pieza"])
	var at_colour: int = _column(head, ["colour", "color", "colour code", "color code", "ldraw colour", "ldraw color",
		"color_id", "colour id", "farbe", "couleur"])
	var at_place: int = _column(head, ["place", "location", "drawer", "bin", "where", "storage", "ort", "schublade",
		"emplacement", "tiroir", "sitio", "lugar", "cajón"])
	if at_part < 0 or at_colour < 0 or at_place < 0:
		var lacking := PackedStringArray()
		for named: Array in [["Part", at_part], ["Colour", at_colour], ["Place", at_place]]:
			if int(named[1]) < 0:
				lacking.append(str(named[0]))
		return {"places": out, "bad": PackedStringArray(["its first line names no %s column" % ", no ".join(lacking)])}
	var seen: Dictionary = {}
	var parts_bin: GDScript = load(PARTS_BIN)
	for n: int in range(1, rows.size()):
		var row: Array = rows[n]
		if row.size() == 1 and str(row[0]).strip_edges().is_empty():
			continue
		var cell: Callable = func(at: int) -> String: return str(row[at]).strip_edges() if at < row.size() else ""
		var asked: String = (cell.call(at_part) as String).to_lower().trim_suffix(".dat")
		var id: String = library.resolve(asked) if not asked.is_empty() else ""
		if not id.is_empty() and not library.parts.has(id):
			id = library.by_shop(asked)
		if id.is_empty() or not library.parts.has(id):
			bad.append("line %d: no part numbered %s" % [n + 1, asked if not asked.is_empty() else "(none)"])
			continue
		var colour: String = cell.call(at_colour)
		var code: int = -1
		if colour.is_valid_int():
			code = int(colour)
		else:
			for known: int in library.colors:
				if (library.colors[known] as PartLibrary.BrickColor).name.replace("_", " ").to_lower() == colour.to_lower():
					code = known
					break
			if code < 0:
				var named: Array = parts_bin.colours_named(library, colour)
				code = (named[0] as PartLibrary.BrickColor).code if not named.is_empty() else -1
		if code in parts_bin.NOT_A_COLOUR or not library.colors.has(code):
			bad.append("line %d: “%s” is not a colour here" % [n + 1, colour])
			continue
		var place: String = place_text(cell.call(at_place))
		if place.left(1) == "'" and place.substr(1, 1) in CSV_GUARDED:
			place = place.substr(1)
		if place.length() > MOST_PLACE:
			bad.append("line %d: a place is at most %d characters" % [n + 1, MOST_PLACE])
			continue
		var key: String = key_of(id, code, library)
		if seen.has(key):
			bad.append("line %d: %s in colour %d is named on line %d too" % [n + 1, id, code, int(seen[key])])
			continue
		seen[key] = n + 1
		out.append({"part": id, "colour": code, "place": place})
	return {"places": out, "bad": bad}


## What a place in a CSV is written after a ' for when it begins with
## ([method places_csv]): what a spreadsheet takes for a formula, and the '
## itself, which [method read_places_csv] takes off once before any of them.
const CSV_GUARDED: Array = ["=", "+", "-", "@", "'"]


## Which of [param names] [param head] has first, or -1.
static func _column(head: Array, names: Array) -> int:
	for name: String in names:
		var at: int = head.find(name)
		if at >= 0:
			return at
	return -1


## [param text] as CSV rows (RFC 4180: a quoted cell may hold commas, line
## breaks and "" for a quote), a byte-order mark first left off.
static func _csv_rows(text: String) -> Array:
	var rows: Array = []
	var row: Array = []
	var cell: String = ""
	var quoted: bool = false
	var at: int = 0
	var body: String = text.trim_prefix(String.chr(0xFEFF))
	while at < body.length():
		var c: String = body[at]
		if quoted:
			if c == "\"":
				if at + 1 < body.length() and body[at + 1] == "\"":
					cell += "\""
					at += 1
				else:
					quoted = false
			else:
				cell += c
		elif c == "\"" and cell.is_empty():
			quoted = true
		elif c == ",":
			row.append(cell)
			cell = ""
		elif c == "\n" or c == "\r":
			if c == "\r" and at + 1 < body.length() and body[at + 1] == "\n":
				at += 1
			row.append(cell)
			rows.append(row)
			row = []
			cell = ""
		else:
			cell += c
		at += 1
	if not cell.is_empty() or not row.is_empty():
		row.append(cell)
		rows.append(row)
	return rows

