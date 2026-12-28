## LDraw's models of real sets, as a library to open any of them from (File,
## Open, Library…: LibraryDialog; open_model library= over MCP).
##
## Kept where the part geometry the build does not carry is kept
## (PartLibrary.remote_parts, which the deployment names), under library/:
##
##   library/index.json            every model: its id ("omr-10179-1"), set,
##                                 name, theme, year, parts, file, cover,
##                                 author, licence, LDraw page, and which
##                                 model it is an alternate of
##   library/covers/<id>.webp      its picture
##   library/omr/<file>.mpd        the model, as LDraw's Official Model
##                                 Repository has it
##
## The web asks for them as it asks for a part. The desktop asks the same
## store and keeps what it fetched under user://library/, so the index and
## a model opened once are there with no connection; a dev checkout reads
## vendor/omr/files when the store cannot be reached.
class_name ModelLibrary
extends Node

const ROOT := "library/"
const KEPT := "user://library/"
const VENDOR := "res://vendor/omr/files/"
## An id as the index makes them: "omr-10179-1", "omr-10001-1_B-Model-from-Instruction".
const ID := "^[a-z]{2,8}-[A-Za-z0-9._-]{1,120}$"
const PER_PAGE := 24
## How the shelf is sorted, and each in words.
const SORTS: Array[String] = ["newest", "oldest", "largest", "smallest", "name"]
const SORT_WORDS: Dictionary = {"newest": "Newest sets", "oldest": "Oldest sets",
	"largest": "Most parts", "smallest": "Fewest parts", "name": "By name"}
## The gallery's sizes (api/_directory.js SIZES), so the two shelves agree.
const SIZES: Dictionary = {"small": [0, 199], "medium": [200, 999], "large": [1000, 1 << 30]}
## What the library is, said where a model from it is credited.
const FROM := "LDraw's Official Model Repository"
## Most the index and a model may be: the largest repository model is
## 8466-1's, 36 MB (its parts carried in the file), the index ~0.5 MB.
const MOST_INDEX := 16 * 1024 * 1024
const MOST_MODEL := 64 * 1024 * 1024
const MOST_COVER := 512 * 1024

var parts: PartLibrary
var deployment: Deployment

## Every model, as the index has them, each checked (_entry).
var _models: Array = []
var _by_id: Dictionary = {}
var _reading: bool = false
## Why the index could not be read, for a person; "" when it was.
var trouble: String = ""
signal _read


static func is_id(text: String) -> bool:
	return RegEx.create_from_string(ID).search(text) != null


## Where the store is, once the deployment has said; "" when it cannot be
## known (offline on the desktop, before it answered).
func root() -> String:
	if deployment != null:
		await deployment.wait()
	var given: String = parts.remote_parts if parts != null else ""
	if given.is_empty():
		return ""
	return given if given.ends_with("/") else given + "/"


## Every model, read once: [] when the index could not be read, and
## [member trouble] says why.
func models() -> Array:
	if not _models.is_empty():
		return _models
	if _reading:
		await _read
		return _models
	_reading = true
	# The desktop reads the index it kept while it is under a day old: every
	# start that brought back a tab of a repository file fetched half a
	# megabyte again to credit it (creditreview).
	var got: Dictionary = await _kept_or_fetched(ROOT + "index.json", MOST_INDEX,
		not _kept_lately(ROOT + "index.json"))
	var read: Variant = await json_off_frame(got["bytes"]) if int(got["code"]) == 200 else null
	if not read is Dictionary or not (read as Dictionary).get("models") is Array:
		trouble = _unreached(got, "its index")
	else:
		trouble = ""
		_models = shelved((read as Dictionary)["models"], DesignMemory.held_out())
	_reading = false
	_read.emit()
	return _models


## How long the desktop reads a kept index before it asks the store again.
const INDEX_KEPT_FOR := 86400


## Whether the desktop kept [param path] under [constant INDEX_KEPT_FOR] ago.
static func _kept_lately(path: String) -> bool:
	var kept: String = KEPT + path.trim_prefix(ROOT)
	return not OS.has_feature("web") and FileAccess.file_exists(kept) \
		and Time.get_unix_time_from_system() - FileAccess.get_modified_time(kept) < INDEX_KEPT_FOR


## [param bytes] read as JSON on a worker, the frames going on meanwhile:
## null when they are not JSON. The index is half a megabyte, and read on
## the main thread it was one frame of 2.4 to 3.2 s in a browser on a busy
## box. That frame came before a set's page's Make your own version could
## open the set (sethub, 2026-11-23). Ahead of the pool's background work
## (high priority): on the web the pool has one thread for the rest.
static func json_off_frame(bytes: PackedByteArray) -> Variant:
	var out: Array = [null]
	var task: int = WorkerTasks.add(func() -> void:
		var json := JSON.new()
		if json.parse(bytes.get_string_from_utf8()) == OK:
			out[0] = json.data, true, "read the library's index")
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerTasks.collect(task)
	return out[0]


## The index's entries as the shelf keeps them: each checked at the edge
## (_entry), once by id, and none of a set a design run holds out ([param
## held], the bench's --held-out=, a set's number): a real-set test's session
## could search the shelf for its own set and open it (design286, 2026-10-26).
## Nor any set of the same subject (same_subject): 21008 Burj Khalifa is the
## answer to 21031 Burj Khalifa as much as 21031 is. Nor of a held set's name
## (DesignMemory.held_names) where the shelf has no model of the set itself:
## 21035-1's Guggenheim is not on it, 21004-1's is.
func shelved(raw_models: Array, held: PackedStringArray) -> Array:
	var entries: Array = []
	var held_names: PackedStringArray = DesignMemory.held_names().duplicate()
	for raw: Variant in raw_models:
		var entry: Dictionary = _entry(raw)
		if entry.is_empty():
			continue
		entries.append(entry)
		if held.has(str(entry["set"])) and not held_names.has(str(entry["name"])):
			held_names.append(str(entry["name"]))
	var kept: Array = []
	for entry: Dictionary in entries:
		if _by_id.has(entry["id"]) or held.has(str(entry["set"])) or Array(held_names).any(
				func(name: String) -> bool: return same_subject(name, str(entry["name"]))):
			continue
		_by_id[entry["id"]] = entry
		kept.append(entry)
	return kept


## Whether two sets' names name one subject: a word of one is a word of the
## other, or inside it from four letters (a Dozer is a Bulldozer). Wider than
## the subject on purpose, for a held-out set: a set kept off the shelf costs
## a session one example, a set left on it is the answer (Year of the Sheep
## keeps every Year of the ... off, Heartlake Vet every Heartlake).
static func same_subject(name: String, other: String) -> bool:
	var theirs: PackedStringArray = RealSnippets.words(other)
	for word: String in RealSnippets.words(name):
		for said: String in theirs:
			if word == said or (mini(word.length(), said.length()) >= 4
					and (word.contains(said) or said.contains(word))):
				return true
	return false


## One model by its id, or {} with [member trouble] saying why.
func find(id: String) -> Dictionary:
	if not is_id(id):
		trouble = "A library id is a kind and a name, like omr-10179-1."
		return {}
	# The one the address asked for, found by the page as it opened, before
	# the index is read here (src/boot/shell.html, window.brickworksEarly):
	# the index is half a megabyte, read on a worker a frame at a time. Not
	# for a run that holds sets out, which the whole index decides.
	if _models.is_empty() and DesignMemory.held_out().is_empty():
		var given: Dictionary = _early_entry(id)
		if not given.is_empty():
			return given
	await models()
	if _models.is_empty():
		return {}
	if not _by_id.has(id):
		trouble = "The library has no model %s." % id
		return {}
	return _by_id[id]


## An entry of the index, checked at the edge: {} for one that is not
## whole. Paths stay under library/, a page is an https address.
static func _entry(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var given: Dictionary = raw
	var id: String = str(given.get("id", ""))
	var file: String = str(given.get("file", ""))
	var cover: String = str(given.get("cover", "")) if given.get("cover") is String else ""
	var page: String = str(given.get("page", "")) if given.get("page") is String else ""
	if not is_id(id) or not _inside(file) or (not cover.is_empty() and not _inside(cover)):
		return {}
	return {"id": id, "set": str(given.get("set", "")) if given.get("set") is String else "",
		"name": str(given.get("name", id)).left(200), "theme": str(given.get("theme", "")).left(200)
			if given.get("theme") is String else "",
		"year": int(given.get("year", 0)) if given.get("year") is float or given.get("year") is int else 0,
		"parts": int(given.get("parts", 0)) if given.get("parts") is float or given.get("parts") is int else 0,
		"box": int(given.get("box", 0)) if given.get("box") is float or given.get("box") is int else 0,
		"file": file, "cover": cover,
		"author": str(given.get("author", "")).left(200) if given.get("author") is String else "",
		"licence": str(given.get("licence", "")).left(60) if given.get("licence") is String else "",
		"page": page if page.begins_with("https://") else "",
		"alternate_of": str(given["alternate_of"]) if given.get("alternate_of") is String else "",
		# What a file from disk is held to it by before any fetch (LibraryCredit,
		# tools/library_build.py): its name inside, the first 16 hex of its
		# bytes' SHA-256 and how many parts it needs; absent from an index made
		# before them.
		"inside": str(given.get("inside", "")).left(200) if given.get("inside") is String else "",
		"sha16": str(given.get("sha16", "")) if given.get("sha16") is String
			and str(given["sha16"]).length() == 16 else "",
		"needs": int(given.get("needs", 0)) if given.get("needs") is float or given.get("needs") is int else 0}


static func _inside(path: String) -> bool:
	return path.begins_with(ROOT) and not path.contains("..") and not path.contains("\\") \
		and not path.contains("//")


## A model's top theme, as the shelf filters by it: "Town" of "Town > Classic Town".
static func theme_of(entry: Dictionary) -> String:
	return tidy(str(entry.get("theme", "")).get_slice(" > ", 0).get_slice(" / ", 0).strip_edges())


## [param theme], a top theme or its path ("City > Police"), as it is drawn
## in the language in use: each part by its entry in the context "theme"
## (locale/<code>.po, which has one for every theme of the catalogue). A
## part that is a word as LEGO's own sites in each language have it: a kind
## of set (Collectible Minifigures, Seasonal, Books), what a city set is
## (Police, Fire, Farm), a holiday, a film's title in its language (Der Herr
## der Ringe). A product line's or a licence's name is the same in every
## language (City, Friends, Technic), its entry too.
static func theme_said(theme: String) -> String:
	var said := PackedStringArray()
	for part: String in theme.split(" > "):
		said.append(TranslationServer.translate(part, "theme"))
	return " > ".join(said)


## Every top theme, by name.
static func themes(of: Array) -> PackedStringArray:
	var seen: Dictionary = {}
	for entry: Dictionary in of:
		var theme: String = theme_of(entry)
		if not theme.is_empty():
			seen[theme] = true
	var out := PackedStringArray(seen.keys())
	out.sort()
	return out


## The decades the shelf filters by, newest first: "2020s" … "1970s".
static func decades(of: Array) -> PackedStringArray:
	var seen: Dictionary = {}
	for entry: Dictionary in of:
		if int(entry["year"]) > 0:
			seen[int(entry["year"]) / 10 * 10] = true
	var years: Array = seen.keys()
	years.sort()
	years.reverse()
	var out := PackedStringArray()
	for year: int in years:
		out.append("%ds" % year)
	return out


## How near a model's part count and its box's are to be the same count: a
## fiftieth. LDraw's model of a set and the set's inventory number some
## parts differently (a universal joint as two parts or one), so the Cat
## D11's 3,868 against its box's 3,853 is the same count; 67 against 212 is
## a model of part of the set.
const AGREES_WITHIN := 0.02


static func agrees(parts: int, box: int) -> bool:
	return box <= 0 or absf(parts - box) <= AGREES_WITHIN * box


## The parts its box holds, by the set's inventory (SetInventories, its spares
## left out), or 0 when the set is not known.
static func box_of(number: String) -> int:
	if number.is_empty():
		return 0
	if _inventories == null:
		_inventories = SetInventories.new()
	var found: Dictionary = await _inventories.lookup(PackedStringArray([number]))
	var record: Dictionary = found.get(number, {})
	var count: int = 0
	for row: Variant in record.get("p", []):
		count += int((row as Array)[2])
	return count


static var _inventories: SetInventories = null


## What a card says of a model's parts: its count, and its box's where the
## index has the box and the two are not the same count (agrees).
static func parts_words(entry: Dictionary) -> String:
	var parts: int = int(entry.get("parts", 0))
	var box: int = int(entry.get("box", 0))
	var said: String = "%s parts" % Working.comma(parts)
	if box > 0 and not agrees(parts, box):
		said += " · its box %s" % Working.comma(box)
	return said


## The LEGO Group's own words as the index has them, written as docs/TRADEMARKS.md
## asks where a person reads them: "LEGO Ideas" is "LEGO® Ideas".
static func tidy(text: String) -> String:
	return RegEx.create_from_string("\\bLEGO(?!®)\\b").sub(text, "LEGO®", true)


## The models [param ask] asks for, a page of them: {"models", "total",
## "page", "pages"}. [param ask]: q (words of a name or a set number),
## theme, decade ("1990s"), size (SIZES), sort (SORTS), page (from 1).
static func search(of: Array, ask: Dictionary) -> Dictionary:
	var words := PackedStringArray()
	for word: String in str(ask.get("q", "")).to_lower().split(" ", false):
		words.append(word)
	var theme: String = str(ask.get("theme", ""))
	var decade: int = str(ask.get("decade", "")).trim_suffix("s").to_int() \
		if not str(ask.get("decade", "")).is_empty() else -1
	var size: Array = SIZES.get(str(ask.get("size", "")), [])
	var found: Array = []
	for entry: Dictionary in of:
		if not theme.is_empty() and theme_of(entry) != theme:
			continue
		if decade >= 0 and int(entry["year"]) / 10 * 10 != decade:
			continue
		if not size.is_empty() and (int(entry["parts"]) < int(size[0]) or int(entry["parts"]) > int(size[1])):
			continue
		var said: String = ("%s %s %s %s" % [entry["name"], entry["set"], entry["theme"],
			entry["author"]]).to_lower()
		var all: bool = true
		for word: String in words:
			if not _begins_a_word(said, word):
				all = false
				break
		if all:
			found.append(entry)
	var sort: String = str(ask.get("sort", "newest"))
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		match sort:
			"oldest":
				if int(a["year"]) != int(b["year"]):
					return int(a["year"]) < int(b["year"])
			"largest":
				if int(a["parts"]) != int(b["parts"]):
					return int(a["parts"]) > int(b["parts"])
			"smallest":
				if int(a["parts"]) != int(b["parts"]):
					return int(a["parts"]) < int(b["parts"])
			"name":
				pass
			_:
				if int(a["year"]) != int(b["year"]):
					return int(a["year"]) > int(b["year"])
		return str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0)
	var pages: int = maxi(1, ceili(found.size() / float(PER_PAGE)))
	var page: int = clampi(int(ask.get("page", 1)), 1, pages)
	return {"models": found.slice((page - 1) * PER_PAGE, page * PER_PAGE), "total": found.size(),
		"page": page, "pages": pages}


## Whether [param word] begins one of [param said]'s words: "car" finds Car,
## Cars, Cargo and Carbonite, not Scarecrow or Helicarrier; "6080"
## finds 6080-1. Anywhere in a word, a first visitor's "car" filled the
## Library's first page with a scarecrow and a helicarrier (ux12).
static func _begins_a_word(said: String, word: String) -> bool:
	var at: int = said.find(word)
	while at >= 0:
		if at == 0:
			return true
		var before: String = said[at - 1]
		if before.to_upper() == before.to_lower() and not before.is_valid_int():
			return true
		at = said.find(word, at + 1)
	return false


## Who made [param entry] and on what terms, as the model carries it once
## opened from the Library or matched to it from a file (Main._credit_from_disk):
## {by, licence, page, from, name}, the name the Library's ("10283-1 NASA
## Space Shuttle Discovery"), which Share offers it under.
static func credit_of(entry: Dictionary) -> Dictionary:
	return {"by": str(entry.get("author", "")), "licence": str(entry.get("licence", "")),
		"page": str(entry.get("page", "")), "from": FROM, "name": title_of(entry)}


## "106-1 UNICEF Van": the set it is and what the LEGO Group called it.
static func title_of(entry: Dictionary) -> String:
	var number: String = str(entry.get("set", ""))
	var named: String = tidy(str(entry["name"]))
	return ("%s %s" % [number, named]) if not number.is_empty() else named


## The model's file: {"text", "error"}, the error in words for a person.
## [param job], when given, counts the download in it.
func model_text(entry: Dictionary, job: Working.Job = null) -> Dictionary:
	return _text_of(entry, await _kept_or_fetched(str(entry["file"]), MOST_MODEL, false, job))


## [param entry]'s file as its bytes, kept on the desktop, read by no one
## here (LibraryCredit reads it on a worker); empty when it did not come.
func model_bytes(entry: Dictionary) -> PackedByteArray:
	var got: Dictionary = await _kept_or_fetched(str(entry["file"]), MOST_MODEL, false)
	if int(got["code"]) == 200:
		return got["bytes"]
	var file: String = str(entry["file"])
	if not OS.has_feature("web") and FileAccess.file_exists(VENDOR + file.get_file()):
		return FileAccess.get_file_as_bytes(VENDOR + file.get_file())
	return PackedByteArray()


## The file an index names for [param id]: an id is omr-<the file's stem>,
## its file library/omr/<stem>.mpd (tools/library_build.py holds every index
## to it). "" for an id of another kind.
static func file_of(id: String) -> String:
	if not is_id(id) or not id.begins_with("omr-"):
		return ""
	return ROOT + "omr/" + id.trim_prefix("omr-") + ".mpd"


## The model [param id] and its file, the file asked for as the index is
## read rather than after (file_of): {"entry", "text", "error"}, the entry
## {} with [member trouble] saying why when there is no such model.
## [param job], when given, counts the download, and names the model once
## the index has. A set's file and the index were a second each on the web.
func fetch_model(id: String, job: Working.Job = null) -> Dictionary:
	var file: String = file_of(id)
	var early: Array = []
	# Fetched by the page as it opened, taken now: asked for here, it waited
	# first for the deployment to say where the library is, a frame away.
	var came: Dictionary = _early_file_at(file) if not file.is_empty() else {}
	if not came.is_empty():
		early.append(came)
	elif not file.is_empty():
		(func() -> void:
			early.append(await _kept_or_fetched(file, MOST_MODEL, false, job))).call()
	var entry: Dictionary = await find(id)
	if entry.is_empty():
		return {"entry": {}, "text": "", "error": trouble}
	if job != null:
		job.say("Fetching %s from the library…" % title_of(entry))
	var got: Dictionary
	if str(entry["file"]) == file:
		while early.is_empty():
			await get_tree().process_frame
		got = _text_of(entry, early[0])
	else:
		got = await model_text(entry, job)
	got["entry"] = entry
	return got


## What came for [param entry]'s file, as [method model_text] answers.
func _text_of(entry: Dictionary, got: Dictionary) -> Dictionary:
	var file: String = str(entry["file"])
	if int(got["code"]) == 200 and not (got["bytes"] as PackedByteArray).is_empty():
		return {"text": (got["bytes"] as PackedByteArray).get_string_from_utf8(), "error": ""}
	# A dev checkout has the repository's files themselves.
	if not OS.has_feature("web") and FileAccess.file_exists(VENDOR + file.get_file()):
		return {"text": FileAccess.get_file_as_string(VENDOR + file.get_file()), "error": ""}
	return {"text": "", "error": _unreached(got, title_of(entry))}


## How big a file is, as a person says it: "36 MB", "512 KB".
static func size_words(bytes: int) -> String:
	if bytes >= 1024 * 1024:
		return "%s MB" % String.num(bytes / 1048576.0, 0 if bytes >= 10 * 1048576 else 1)
	return "%d KB" % maxi(1, roundi(bytes / 1024.0))


## A model's cover, or null.
func cover(entry: Dictionary) -> Texture2D:
	var path: String = str(entry.get("cover", ""))
	if path.is_empty():
		return null
	var got: Dictionary = await _kept_or_fetched(path, MOST_COVER, false)
	return picture(got["bytes"]) if int(got["code"]) == 200 else null


## A WebP, PNG or JPEG as a texture, or null. The colour at its corner rides
## along as the texture's "corner" meta, read here from the decoded image:
## asking the texture for its image later reads it back from the GPU, which on
## the web waits for a whole frame each time (twelve start tiles stalled the
## returning visitor's first screen 2-20 s, rel-m415).
static func picture(bytes: PackedByteArray) -> Texture2D:
	var image: Image = picture_image(bytes)
	if image == null:
		return null
	var texture := ImageTexture.create_from_image(image)
	if not image.is_empty() and not image.is_compressed():
		texture.set_meta(&"corner", image.get_pixel(0, 0))
	return texture


## [param bytes] (WebP, PNG or JPEG) as an image, null when they are none
## of them: [method picture]'s, for what lays pictures together first (a
## minifigure's layers, BwFace).
static func picture_image(bytes: PackedByteArray) -> Image:
	if bytes.size() < 12:
		return null
	var image := Image.new()
	var read: int = ERR_FILE_UNRECOGNIZED
	if bytes.slice(0, 4).get_string_from_ascii() == "RIFF":
		read = image.load_webp_from_buffer(bytes)
	elif bytes[0] == 0x89 and bytes[1] == 0x50:
		read = image.load_png_from_buffer(bytes)
	elif bytes[0] == 0xFF and bytes[1] == 0xD8:
		read = image.load_jpg_from_buffer(bytes)
	return image if read == OK else null


## Why [param what] did not come, in words for a person: the store's
## answer for an object it has not got is a 400, which is not a word.
static func _unreached(got: Dictionary, what: String) -> String:
	if int(got["code"]) == 0:
		return "Could not reach the library. Check the connection and try again."
	return "The library did not send %s (it answered %d). Try again later." % [what, int(got["code"])]


## [param path] under the store: {code, bytes}. The desktop keeps what came
## and reads it back first, or, with [param fresh], only when the store
## cannot be reached.
func _kept_or_fetched(path: String, most: int, fresh: bool, job: Working.Job = null) -> Dictionary:
	var kept: String = KEPT + path.trim_prefix(ROOT)
	var desk: bool = not OS.has_feature("web")
	if desk and not fresh and FileAccess.file_exists(kept):
		return {"code": 200, "bytes": FileAccess.get_file_as_bytes(kept)}
	var base: String = await root()
	var got: Dictionary = {"code": 0, "bytes": PackedByteArray()}
	if not base.is_empty():
		got = await fetch(base + path, most, job)
	if int(got["code"]) == 200:
		if desk:
			DirAccess.make_dir_recursive_absolute(kept.get_base_dir())
			var file: FileAccess = FileAccess.open(kept, FileAccess.WRITE)
			if file != null:
				file.store_buffer(got["bytes"])
				file.close()
		return got
	if desk and FileAccess.file_exists(kept):
		return {"code": 200, "bytes": FileAccess.get_file_as_bytes(kept)}
	return got


## One request: {code, bytes}, code 0 when nothing came back. Asked again
## twice when nothing did, as SharedModels.fetch does. [param job], when
## given, says how much has come: "… 12 of 36 MB". What the page fetched
## as it opened is taken from it ([method _early_file]), not asked again.
func fetch(url: String, most: int, job: Working.Job = null, headers := PackedStringArray()) -> Dictionary:
	if headers.is_empty():
		var kept: Dictionary = await _early_file(url, most)
		if not kept.is_empty():
			return kept
	var words: String = job.words.trim_suffix("…") if job != null else ""
	for attempt: int in 3:
		var request := HTTPRequest.new()
		request.body_size_limit = most
		# Read a megabyte a frame, not 64 KB: a set's file was sixteen frames.
		request.download_chunk_size = 1 << 20
		# 36 MB on a slow line is minutes; the index and a cover are not.
		request.timeout = 600.0 if most > MOST_COVER else 60.0
		add_child(request)
		if request.request(url, headers) != OK:
			request.queue_free()
			return {"code": 0, "bytes": PackedByteArray()}
		var got: Array = []
		request.request_completed.connect(func(result: int, code: int, answered: PackedStringArray,
				body: PackedByteArray) -> void: got.append_array([result, code, answered, body]),
			CONNECT_ONE_SHOT)
		while got.is_empty():
			await get_tree().process_frame
			if job != null and request.get_downloaded_bytes() > 0:
				# In the words the job has now: the model's name, once the
				# index read meanwhile has said it (fetch_model).
				if not job.words.begins_with(words):
					words = job.words.trim_suffix("…")
				var size: int = request.get_body_size()
				job.say("%s… %s%s" % [words, size_words(request.get_downloaded_bytes()),
					" of " + size_words(size) if size > 0 else ""])
		request.queue_free()
		if int(got[0]) == HTTPRequest.RESULT_SUCCESS and int(got[1]) != 0:
			return {"code": int(got[1]), "bytes": got[3] as PackedByteArray}
		if attempt < 2:
			await get_tree().create_timer(1.0 + attempt * 2.0).timeout
	return {"code": 0, "bytes": PackedByteArray()}


# -- What the page fetched as it opened -----------------------------------
#
# A set's page opens the studio at /app?library=<id>, and the page asks for
# the model's file and the library's index as it opens (src/boot/shell.html,
# window.brickworksEarly), beside the engine's own files. Asked for here
# once the studio was up, each request went on a frame at a time under the
# studio's first frames drawn in software: the file came 3.5 s after the
# studio was up (setopen, 2026-11-23). Each is taken once, and what did not
# come is asked for here as before.


## How long a file the page is still fetching is waited for, in ms, before
## it is asked for here.
const EARLY_WAIT_MS := 20000


## [param url] as the page fetched it: {code, bytes}, waited for a frame at
## a time while it is on its way; {} when the page did not fetch it, or it
## failed, or came bigger than [param most].
static func _early_file(url: String, most: int) -> Dictionary:
	if not OS.has_feature("web"):
		return {}
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var until: int = Time.get_ticks_msec() + EARLY_WAIT_MS
	var state: String = _early_state(url)
	while state == "coming" and Time.get_ticks_msec() < until:
		await tree.process_frame
		state = _early_state(url)
	if not state.begins_with("came "):
		return {}
	var bytes: Variant = JavaScriptBridge.eval(("(function (u) { var all = window.brickworksEarly;"
		+ " var one = all && all.files[u]; if (!one) return null; delete all.files[u];"
		+ " return one.bytes; })(%s)") % JSON.stringify(url), true)
	if not bytes is PackedByteArray or (bytes as PackedByteArray).size() > most:
		return {}
	return {"code": int(state.trim_prefix("came ")), "bytes": bytes}


## The library's [param path] (library/omr/...) as the page fetched it, if it
## has come whole: {code, bytes}, or {}. Found by the path, so the open need
## not wait for the deployment to say where the library is (the page asked
## it itself, as Deployment does).
static func _early_file_at(path: String) -> Dictionary:
	var url: String = _early_url_of(path)
	if url.is_empty():
		return {}
	var bytes: Variant = JavaScriptBridge.eval(("(function (u) { var all = window.brickworksEarly;"
		+ " var one = all.files[u]; delete all.files[u]; return one.bytes; })(%s)") % JSON.stringify(url), true)
	if not bytes is PackedByteArray or (bytes as PackedByteArray).size() > MOST_MODEL:
		return {}
	return {"code": 200, "bytes": bytes}


## The address the page fetched the library's [param path] from, if it came
## whole, or "".
static func _early_url_of(path: String) -> String:
	if not OS.has_feature("web") or not _inside(path):
		return ""
	var url: Variant = JavaScriptBridge.eval(("(function (p) { var all = window.brickworksEarly;"
		+ " if (!all) return ''; for (var u in all.files) { var one = all.files[u];"
		+ " if (u.slice(-p.length - 1) === '/' + p && one.done && one.status === 200 && one.bytes) return u; }"
		+ " return ''; })(%s)") % JSON.stringify(path), true)
	return url if url is String else ""


## [param id]'s file as the page fetched it, read and left for the open to
## take: "" when it has not come whole. Main asks for its parts' geometry
## from it as the studio is made.
static func early_text(id: String) -> String:
	var url: String = _early_url_of(file_of(id))
	if url.is_empty():
		return ""
	var bytes: Variant = JavaScriptBridge.eval(("(function (u) { var one = window.brickworksEarly.files[u];"
		+ " return one ? one.bytes : null; })(%s)") % JSON.stringify(url), true)
	if not bytes is PackedByteArray or (bytes as PackedByteArray).size() > MOST_MODEL:
		return ""
	return (bytes as PackedByteArray).get_string_from_utf8()


## Where the deployment keeps the library and the parts' geometry, as the
## page heard it from the deployment as it opened (window.brickworksEarly),
## or "": what PartLibrary.remote_parts is once Deployment has asked too.
static func early_parts_url() -> String:
	if not OS.has_feature("web"):
		return ""
	var said: Variant = JavaScriptBridge.eval("(function () { var all = window.brickworksEarly;"
		+ " return all && typeof all.parts === 'string' ? all.parts : ''; })()", true)
	var url: String = str(said) if said is String else ""
	return url if url.begins_with("https://") or url.begins_with("http://") or url.begins_with("/") else ""


## "" (not fetched by the page), "coming", "failed" or "came <code>".
static func _early_state(url: String) -> String:
	var said: Variant = JavaScriptBridge.eval(("(function (u) { var all = window.brickworksEarly;"
		+ " var one = all && all.files && all.files[u]; if (!one) return '';"
		+ " if (!one.done) return 'coming'; return one.status && one.bytes ? 'came ' + one.status : 'failed'; })(%s)")
		% JSON.stringify(url), true)
	return str(said) if said is String else ""


## Whether the page has [param id]'s entry and its file whole now, so an open
## of it waits on nothing (Main opens it in the frame the studio comes up in).
static func early_here(id: String) -> bool:
	if not OS.has_feature("web"):
		return false
	return str(JavaScriptBridge.eval(("(function (i) { var all = window.brickworksEarly;"
		+ " if (!all || !all.entry || all.entry.id !== i) return '';"
		+ " for (var u in all.files) if (!all.files[u].done) return '';"
		+ " return 'here'; })(%s)") % JSON.stringify(id), true)) == "here"


## The index's entry for [param id] as the page found it, checked as every
## entry is ([method _entry]); {} when the page has none for it.
static func _early_entry(id: String) -> Dictionary:
	if not OS.has_feature("web"):
		return {}
	var said: Variant = JavaScriptBridge.eval(("(function (i) { var all = window.brickworksEarly;"
		+ " var one = all && all.entry; return one && one.id === i ? one.json : ''; })(%s)")
		% JSON.stringify(id), true)
	if not said is String or (said as String).is_empty():
		return {}
	var json := JSON.new()
	if json.parse(said) != OK:
		return {}
	var entry: Dictionary = _entry(json.data)
	return entry if str(entry.get("id", "")) == id else {}
