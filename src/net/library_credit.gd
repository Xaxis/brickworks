## Who modelled a file the person opened from their own disk, when it is a
## model of the app's Library (ModelLibrary): one of LDraw's Official Model
## Repository files, downloaded from LDraw or anywhere else, credited as the
## Library's own open credits it (ModelLibrary.credit_of), so that Share
## names its modeller and its licence and never the person sharing it
## (APP_UX15 F7: 10283-1.mpd from disk was offered as CC BY 4.0, "crediting
## you", while the file and the Library both said Orion Pobursky, CCAL 2.0).
##
## Held to the Library model's own file by the rules the server holds a
## shared model to (api/_omr_credit.js, which stays the judge: this only
## says which model was opened): the same name inside (an .mpd's first FILE,
## or a single model's "0 Name:"), and at least half of each one's parts, by
## part and colour, in the other, counted as api/share.js checkModel counts a
## model's needs. Never what the file says of itself: a credit line typed
## into a file is anybody's to type (Main._credit_from_disk drops it).
class_name LibraryCredit
extends RefCounted

## Of a model's parts, the least that must be the Library model's, and of the
## Library model's the least that must be in it (api/_omr_credit.js
## LEAST_SHARED).
const LEAST_SHARED := 0.5
## A page names a set; the server holds a file to at most this many of a
## page's models, in the index's order (api/_omr_credit.js MOST_CANDIDATES).
const MOST_CANDIDATES := 8
## The Library models a file is held to at most: its own file's (by name),
## then those of the set its name inside says.
const MOST_TRIED := 16
## The licences the server passes on (api/_omr_credit.js SITE_LICENCE).
const LICENCES: Array[String] = ["CCAL 2.0", "CC BY 4.0"]
## The pieces a flexible part is laid from, by kind (api/share.js
## FLEX_PIECES): a sub-model of one kind's pieces alone is no part to count.
const FLEX_PIECES: Dictionary = {
	"71944k01": "ribbed_hose", "71944k02": "ribbed_hose",
	"71533k02": "pneumatic_tube", "71533k03": "pneumatic_tube",
	"u9053": "flex_hose", "77": "flex_hose",
	"u9010": "flex_axle", "u9011": "flex_axle", "u9012": "flex_axle",
	"71149k01": "string", "71149k02": "string",
}
const SPACE := " \t\n\r\u000b\u000c"
## The most a shared model may be (api/share.js MAX_MODEL_BYTES): on the web,
## a file over it is held only to the model its own name is for, since no
## publish of it can carry the credit; the rest is status-bar words.
const PUBLISH_MOST := 2 * 1024 * 1024
## A file named as the repository names its own ("10283-1.mpd",
## "8024-1_120270---Racer.mpd"): never "001.ldr" nor "2024-12-27 house.ldr".
const FILE_NAMED := "^[0-9]{3,7}-[0-9]{1,2}([_ .]|$)"

## How many [method find]s are under way: Share's Publish waits for none
## (SharePanel), so what it sends is what the check found.
static var under_way: int = 0
## The bytes of Library files [method find] has read, all told (kept on the
## desktop after the first time), for a check to count what a find costs.
static var read_bytes: int = 0


## The Library model [param text] is, opened from the file [param file_name]:
## {"entry": its index entry (ModelLibrary), "needs": that model's parts as
## [method needs] counts them, which Share holds the model to again as it is
## published}, or {} for none, or when the Library could not be read. The
## index says first what it can (tools/library_build.py: each model's name
## inside, its bytes' hash's first 16 hex and how many parts it needs; a
## false match only says whose it is, which the server holds again), so a file as LDraw
## has it, or one no model can hold, fetches nothing; only the rest is fetched
## (kept on the desktop) and compared, read and counted on a worker.
static func find(library: ModelLibrary, text: String, file_name: String) -> Dictionary:
	under_way += 1
	var found: Dictionary = await _find(library, text, file_name)
	under_way -= 1
	return found


static func _find(library: ModelLibrary, text: String, file_name: String) -> Dictionary:
	var inside: String = name_inside(text)
	if library == null or inside.is_empty():
		return {}
	# The index (half a megabyte) read only for a file named as the
	# repository names its files, inside or out: "car.ldr" asks nothing.
	if set_said(inside).is_empty() and not file_named(file_name):
		return {}
	var tried: Array = candidates(await library.models(), inside, file_name)
	if tried.is_empty():
		return {}
	var bytes: PackedByteArray = text.to_utf8_buffer()
	var read: Dictionary = await _read_off_frame(bytes)
	var ours: Dictionary = read["needs"]
	var ours_all: int = _sum(ours)
	var sha16: String = str(read["sha256"]).left(16)
	var stem: String = _stem(file_name)
	var over: bool = OS.has_feature("web") and bytes.size() > PUBLISH_MOST
	for entry: Dictionary in tried:
		# What the index says of it, where it says it: another name inside,
		# or too few or too many parts for either to hold half the other's,
		# is no model to fetch; the same bytes are the model, nothing to fetch.
		var said_inside: String = str(entry.get("inside", ""))
		if not said_inside.is_empty() and said_inside != inside:
			continue
		if not str(entry.get("sha16", "")).is_empty() and str(entry["sha16"]) == sha16:
			return {"entry": entry, "needs": ours}
		var said_needs: int = int(entry.get("needs", 0))
		if said_needs > 0 and (ours_all < LEAST_SHARED * said_needs or said_needs < LEAST_SHARED * ours_all):
			continue
		if over and str(entry["file"]).get_file().get_basename().to_lower() != stem:
			continue
		var theirs: PackedByteArray = await library.model_bytes(entry)
		read_bytes += theirs.size()
		if theirs.is_empty():
			continue
		# As LDraw has it, byte for byte: the same model, nothing to count.
		if theirs == bytes:
			return {"entry": entry, "needs": ours}
		var their_read: Dictionary = await _read_off_frame(theirs)
		if str(their_read["inside"]) == inside and held(ours, their_read["needs"]):
			return {"entry": entry, "needs": their_read["needs"]}
	return {}


## Whether [param file_name] is named as the repository names its files
## ([constant FILE_NAMED]).
static func file_named(file_name: String) -> bool:
	return RegEx.create_from_string(FILE_NAMED).search(file_name.get_file().to_lower()) != null


static func _stem(file_name: String) -> String:
	var stem: String = file_name.get_file().to_lower()
	if stem.get_extension() in ["mpd", "ldr", "dat", "io", "lxf"]:
		stem = stem.get_basename()
	return stem


## [param bytes] read on a worker, the frames going on meanwhile: {"inside"
## (its name inside), "needs" ([method needs]), "sha256" (of the bytes, hex)}.
## 36 MB decoded, split and counted in one frame held the app seconds.
static func _read_off_frame(bytes: PackedByteArray) -> Dictionary:
	var out: Dictionary = {}
	var task: int = WorkerTasks.add(func() -> void:
		var text: String = bytes.get_string_from_utf8()
		var hashing := HashingContext.new()
		hashing.start(HashingContext.HASH_SHA256)
		hashing.update(bytes)
		out["sha256"] = hashing.finish().hex_encode()
		out["inside"] = name_inside(text)
		out["needs"] = needs(text), false, "count a file's parts for its credit")
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while tree != null and not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerTasks.collect(task)
	return out


## The index's entries [param text] (its name inside [param inside]) may be,
## from [param models]: the one its file [param file_name] is named for
## ("10283-1.mpd", "8024-1_120270---Racer.mpd"), then each of the set its
## name inside begins with ("10283 - main.ldr": 10283-1, 10283-2…), in the
## index's order, [constant MOST_TRIED] at most. Only those the server would
## hold it to: a page and an author, a licence it passes on, and among the
## first [constant MOST_CANDIDATES] of their page's.
static func candidates(models: Array, inside: String, file_name: String) -> Array:
	var stem: String = _stem(file_name)
	var number: String = set_said(inside)
	var first: Array = []
	var rest: Array = []
	var per_page: Dictionary = {}
	for entry: Dictionary in models:
		if not _creditable(entry):
			continue
		var page: String = str(entry["page"])
		per_page[page] = int(per_page.get(page, 0)) + 1
		if int(per_page[page]) > MOST_CANDIDATES:
			continue
		var set_number: String = str(entry.get("set", "")).to_lower()
		if not stem.is_empty() and str(entry["file"]).get_file().get_basename().to_lower() == stem:
			first.append(entry)
		elif not number.is_empty() and (set_number == number or set_number.begins_with(number + "-")):
			rest.append(entry)
	return (first + rest).slice(0, MOST_TRIED)


## Whether the server credits [param entry]'s modeller (api/_omr_credit.js
## libraryCredit): an author, an LDraw page and a licence it passes on.
static func _creditable(entry: Dictionary) -> bool:
	return not str(entry.get("author", "")).strip_edges().is_empty() \
		and str(entry.get("page", "")).begins_with("https://library.ldraw.org/") \
		and str(entry.get("licence", "")) in LICENCES


## The set a name inside begins with, as the repository names every one of
## its files' models ("10283 - main.ldr": "10283"; "6080-1 - castle.ldr":
## "6080-1"), or "": never "001 house.ldr" nor "2024-12-27 house.ldr".
static func set_said(inside: String) -> String:
	var found: RegExMatch = RegEx.create_from_string("^([0-9]{3,7}(-[0-9]{1,2})?)[ \\t]+-[ \\t]").search(inside)
	return found.get_string(1) if found != null else ""


## What a model is called inside its file, as the server compares names
## (api/_omr_credit.js nameInside): an .mpd's first FILE, or a single model's
## "0 Name:", in lower case; "" for neither.
static func name_inside(text: String) -> String:
	var found: RegExMatch = RegEx.create_from_string("(?m)^[ \\t]*0[ \\t]+FILE[ \\t]+(.+?)[ \\t\\r]*$").search(text)
	if found == null:
		found = RegEx.create_from_string("(?m)^[ \\t]*0[ \\t]+Name:[ \\t]*(.+?)[ \\t\\r]*$").search(text)
	return found.get_string(1).to_lower() if found != null else ""


## Whether a model of parts [param ours] is the Library model of parts
## [param theirs] (each as [method needs] counts them), as the server holds
## them (api/_omr_credit.js heldTo): at least half of each one's parts, by
## part and colour, in the other.
static func held(ours: Dictionary, theirs: Dictionary) -> bool:
	var ours_all: int = _sum(ours)
	var theirs_all: int = _sum(theirs)
	if ours_all == 0 or theirs_all == 0:
		return false
	var shared: int = 0
	for key: String in ours:
		shared += mini(int(ours[key]), int(theirs.get(key, 0)))
	return shared >= LEAST_SHARED * ours_all and shared >= LEAST_SHARED * theirs_all


static func _sum(counted: Dictionary) -> int:
	var all: int = 0
	for key: String in counted:
		all += int(counted[key])
	return all


## [method needs] of [param text], counted on a worker.
static func needs_off_frame(text: String) -> Dictionary:
	return (await _read_off_frame(text.to_utf8_buffer()))["needs"]


## What [param text] needs, by part and colour, as api/share.js checkModel
## counts it: "<part>/<colour>" (the part as a reference names it, lower case
## and without .dat; the colour its number) to how many. Every part line
## through its sub-models, each in the colour it is placed in (16 is that
## colour); a FILE named .dat is a part; a sub-model laid from one flexible
## part's pieces is left out. A line the server would refuse counts nothing.
static func needs(text: String) -> Dictionary:
	var reading: Dictionary = _reading()
	var lines: PackedStringArray = text.trim_prefix(String.chr(0xFEFF)).split("\n")
	_read(reading, lines, 0, lines.size())
	return _needs_read(reading)


## A text's files as checkModel reads them, before any line: each file by its
## section's key {name, placed, colours, part}, in the order met.
static func _reading() -> Dictionary:
	return {"files": {}, "order": [], "blocks": {}, "in_data": false,
		"current": {"name": "", "placed": [], "colours": [], "part": false}}


## Lines [param from] to [param upto] of a text read into [param reading].
static func _read(reading: Dictionary, lines: PackedStringArray, from: int, upto: int) -> void:
	for n: int in range(from, upto):
		var raw: String = lines[n]
		var line: String = _trim(raw)
		if line.is_empty():
			continue
		var tokens: PackedStringArray = _words(line)
		var kind: String = tokens[0]
		if kind == "0":
			var meta: String = tokens[1].to_upper() if tokens.size() > 1 else ""
			if meta == "FILE":
				var name: String = after_fields(raw, 2)
				reading["current"] = {"name": section_key(name, reading["blocks"]), "placed": [],
					"colours": [], "part": name.to_lower().ends_with(".dat")}
				_keep(reading)
				reading["in_data"] = false
			elif meta == "!DATA":
				reading["in_data"] = true
				reading["current"] = {"name": "", "placed": [], "colours": [], "part": true}
			elif meta == "NOFILE":
				reading["in_data"] = false
			elif meta == "!LDRAW_ORG" and tokens.size() > 2 \
					and RegEx.create_from_string("(?i)part|shortcut|primitive|subpart").search(tokens[2]) != null:
				(reading["current"] as Dictionary)["part"] = true
			continue
		if bool(reading["in_data"]) or kind != "1" or tokens.size() < 15:
			continue
		_keep(reading)
		var current: Dictionary = reading["current"]
		(current["placed"] as Array).append(key_of(after_fields(raw, 14)))
		(current["colours"] as Array).append(tokens[1])


## The file being read kept by its name, the first time.
static func _keep(reading: Dictionary) -> void:
	var current: Dictionary = reading["current"]
	var files: Dictionary = reading["files"]
	if not files.has(current["name"]):
		files[current["name"]] = current
		(reading["order"] as Array).append(current["name"])


## What the read text's model needs: its first file that is no part, through
## its sub-models, by "<part>/<colour number>".
static func _needs_read(reading: Dictionary) -> Dictionary:
	var files: Dictionary = reading["files"]
	var main: Variant = null
	for name: String in reading["order"]:
		if not bool((files[name] as Dictionary)["part"]):
			main = name
			break
	if main == null:
		return {}
	var out: Dictionary = {}
	var top: Dictionary = _needs_of(files, str(main), "16", {}, {})
	for lot: String in top:
		var cut: int = lot.find("\n")
		var key: String = "%s/%d" % [lot.left(cut), colour_number(lot.substr(cut + 1))]
		out[key] = int(out.get(key, 0)) + int(top[lot])
	return out


## File [param name]'s parts placed in [param colour], by "<part>\n<colour>"
## (api/share.js needsOf), each sub-model's once per colour ([param memo]).
static func _needs_of(files: Dictionary, name: String, colour: String, memo: Dictionary,
		visiting: Dictionary) -> Dictionary:
	var key: String = "%s\n%s" % [name, colour]
	if memo.has(key):
		return memo[key]
	var out: Dictionary = {}
	# A model placing itself: the server refuses it.
	if visiting.has(name):
		return out
	visiting[name] = true
	var file: Dictionary = files[name]
	var placed: Array = file["placed"]
	var colours: Array = file["colours"]
	for at: int in placed.size():
		var ref: String = placed[at]
		var own: String = colours[at]
		var placed_in: String = colour if own == "16" else own
		var sub: Variant = files.get(ref)
		if sub != null and not bool((sub as Dictionary)["part"]):
			if laid_flexible((sub as Dictionary)["placed"]):
				continue
			var inner: Dictionary = _needs_of(files, ref, placed_in, memo, visiting)
			for lot: String in inner:
				out[lot] = int(out.get(lot, 0)) + int(inner[lot])
		else:
			var lot: String = "%s\n%s" % [ref.trim_suffix(".dat"), placed_in]
			out[lot] = int(out.get(lot, 0)) + 1
	visiting.erase(name)
	memo[key] = out
	return out


## Whether a file's parts are all one flexible part's pieces (api/share.js
## laidFlexible).
static func laid_flexible(placed: Array) -> bool:
	if placed.is_empty():
		return false
	var kind: String = ""
	for ref: String in placed:
		var said: String = str(FLEX_PIECES.get(ref.trim_suffix(".dat"), ""))
		if said.is_empty() or (not kind.is_empty() and said != kind):
			return false
		kind = said
	return true


## A colour's number as the server's Number() reads it: "0x2FF0000" in hex.
static func colour_number(colour: String) -> int:
	return colour.hex_to_int() if colour.to_lower().begins_with("0x") else colour.to_int()


## [param text] with what LDraw takes for space trimmed off its ends
## (api/_subfiles.js trimSpace).
static func _trim(text: String) -> String:
	var from: int = 0
	var upto: int = text.length()
	while from < upto and SPACE.contains(text[from]):
		from += 1
	while upto > from and SPACE.contains(text[upto - 1]):
		upto -= 1
	return text.substr(from, upto - from)


## A trimmed line's words, split at runs of space.
static func _words(line: String) -> PackedStringArray:
	for space: String in ["\t", "\r", "\u000b", "\u000c"]:
		if line.contains(space):
			line = line.replace(space, " ")
	return line.split(" ", false)


## [param line] after its first [param count] words, as written, its space
## trimmed (api/_subfiles.js afterFields): a FILE line's name (2), a placing
## line's reference (14).
static func after_fields(line: String, count: int) -> String:
	var rest: String = _trim(line)
	var at: int = 0
	for _n: int in count:
		while at < rest.length() and not SPACE.contains(rest[at]):
			at += 1
		if at >= rest.length():
			return ""
		while at < rest.length() and SPACE.contains(rest[at]):
			at += 1
	return rest.substr(at)


## A sub-file's name as LDraw compares it (api/_subfiles.js keyOf).
static func key_of(name: String) -> String:
	return _trim(name).replace("\\", "/").to_lower()


## The key the section a FILE line naming [param name] begins goes by
## (api/_subfiles.js sectionKey): the model's own " ", a name's first block
## by its key, a later one by a key no reference gives.
static func section_key(name: String, blocks: Dictionary) -> String:
	if blocks.is_empty():
		blocks[" "] = 1
		return " "
	var key: String = key_of(name)
	var seen: int = int(blocks.get(key, 0)) + 1
	blocks[key] = seen
	return key if seen == 1 else "%s\n%d" % [key, seen]
