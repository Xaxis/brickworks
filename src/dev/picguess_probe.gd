## The studio's start asks only for the pictures that are there (picguess):
## never a model's /m/<link>.webp guessed from its link, which a model shared
## from the site has not got (a 404 per tile per visit, Vercel requests the
## owner pays for, then a blank tile or a fallback).
##
##   godot --headless --path . --script src/dev/picguess_probe.gd
##
## No network: PicShared answers as api/people.js ?op=studio_start and
## api/share.js ?op=mine do, and PicPictures as the site's /m/ does: the
## pictures in [constant THERE] at 200, any other a 404. A model shared from
## the site has its page's .png and no .webp; one with no picture, neither.
##
## (a) Signed out, this browser's three links (one with both pictures, one
##     with its page's alone, one with none): each row asks for the one its
##     count says it has, the one with none asks nothing and wears the brick
##     mark; and an answer from a server before has_thumb (has_image alone)
##     asks no .webp either.
## (b) Signed in with a house in the village whose model has its page's
##     picture alone: its row asks for that one and shows it; a house whose
##     model has none asks nothing and wears the roof's mark.
## (c) Continue, a saved model shared under a link with no .webp: no picture
##     asked for it; its file drawn.
## (d) File › Open's card of the same model (StudioStart.picture_into): no
##     picture asked; its file drawn.
## (f) A session's gallery open= (GalleryTool): the picture its link's
##     answer says it has (has_thumb, has_image), as an image; none asked
##     for a model with none.
## (e) Over all of it: not one picture asked that is not there, and every
##     tile and row shows one (its own, or the model drawn, or the mark).
##
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends SceneTree

const BOTH := "Pr0bePicB1"
const PAGE_ONLY := "Pr0bePicP1"
const BARE := "Pr0bePicN1"
const HOUSE := "Pr0beHous1"
const HOUSE_BARE := "Pr0beHous2"
const LINKED := "Pr0beLink1"
## What the site has under /m/: BOTH both, the rest their page's .png alone,
## BARE and HOUSE_BARE nothing.
const THERE: Array[String] = ["/m/%s.webp" % BOTH, "/m/%s.png" % BOTH, "/m/%s.png" % PAGE_ONLY,
	"/m/%s.png" % HOUSE, "/m/%s.png" % LINKED]
const SAVED := "user://picguess_probe/"

var _failures: int = 0


class PicShared extends SharedModels:
	var answer: Dictionary = {}

	func studio_start(_token: String, _lang: String = "en", _links: PackedStringArray = PackedStringArray()) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": answer.duplicate(true)}

	func mine(_token: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"shared": []}}

	func gallery(_words: String, _token: String = "") -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"models": [], "more": false}}


## The gallery tool (a session's gallery open=), its link's answer as
## api/share.js ?id= gives it, with which pictures it has, and the site's
## /m/ as PicPictures answers it; every /m/ address asked kept.
class PicGallery extends GalleryTool:
	var asked := PackedStringArray()
	var missing := PackedStringArray()
	const HAS := {BOTH: [true, true], PAGE_ONLY: [false, true], BARE: [false, false]}

	func _ask(path: String, _most: int, _token: String = "") -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		if path.begins_with("/api/share?id="):
			var id: String = path.get_slice("=", 1).get_slice("&", 0)
			var has: Array = HAS.get(id, [false, false])
			return {"code": 200, "bytes": JSON.stringify({"id": id, "name": "Probe " + id, "author": "Probe",
				"parts": 2, "licence": "cc-by-4.0", "url": "https://brickworks.diy/m/" + id,
				"has_thumb": has[0], "has_image": has[1],
				"model": "0 Probe\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"}).to_utf8_buffer()}
		if not path.begins_with("/m/"):
			return {"code": 404, "bytes": PackedByteArray()}
		asked.append(path)
		if not THERE.has(path):
			missing.append(path)
			return {"code": 404, "bytes": PackedByteArray()}
		return {"code": 200, "bytes": FileAccess.get_file_as_bytes("res://tests/fixtures/photos/3001.jpg")}


## The site's /m/ pictures: what is there at 200 (a fixture's photo), the
## rest 404, each address asked kept in order.
class PicPictures extends ModelLibrary:
	var asked := PackedStringArray()
	var missing := PackedStringArray()

	func fetch(url: String, _most: int, _job: Working.Job = null, _headers := PackedStringArray()) -> Dictionary:
		asked.append(url)
		await (Engine.get_main_loop() as SceneTree).process_frame
		var at: int = url.find("/m/")
		var path: String = url.substr(at).get_slice("?", 0) if at >= 0 else url
		if not THERE.has(path):
			missing.append(url)
			return {"code": 404, "bytes": PackedByteArray()}
		return {"code": 200, "bytes": FileAccess.get_file_as_bytes("res://tests/fixtures/photos/3001.jpg")}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> bool:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _n: int in n:
		await process_frame


## Whether [param rect] shows something: a picture, a drawing or a mark.
static func _shows(rect: TextureRect) -> bool:
	return rect != null and rect.texture != null


## The Shown picture of the control named [param key] (controls_by_name).
static func _shown_of(start: StudioStart, key: String) -> TextureRect:
	var named: Dictionary = start.controls_by_name()
	var control: Node = named.get(key)
	return control.find_child("Shown", true, false) as TextureRect if control != null else null


## Waits until [param done] says so, at most [param most] frames.
func _until(done: Callable, most: int = 600) -> void:
	for _n: int in most:
		if done.call():
			return
		await process_frame


## The addresses asked since [param from], by their /m/ path.
static func _paths(pictures: PicPictures, from: int) -> Array:
	var out: Array = []
	for n: int in range(from, pictures.asked.size()):
		var url: String = pictures.asked[n]
		out.append(url.substr(maxi(url.find("/m/"), 0)))
	return out


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	AskedCopy.forget()
	# No first house saved here: the village row shows the house's link.
	ShellPrefs.put("first_house", "")
	var shared := PicShared.new()
	root.add_child(shared)
	var library := PartLibrary.new()
	if not library.load_catalogue():
		_check(false, "the part catalogue loads (to draw the models)")
		quit(1)
		return
	var pictures := PicPictures.new()
	root.add_child(pictures)
	var start := StudioStart.new()
	start.shared = shared
	start.library = library
	start.pictures = pictures
	start.size = Vector2(1280, 800)
	root.add_child(start)
	await _frames(2)

	print("\n(a) signed out, this browser's links: both pictures, its page's alone, none")
	AskedCopy.mark_shared(BARE, "No picture", "No picture")
	AskedCopy.mark_shared(PAGE_ONLY, "Page alone", "Page alone")
	AskedCopy.mark_shared(BOTH, "Both pictures", "Both pictures")
	var counted: Array = [
		{"id": BOTH, "name": "Both pictures", "parts": 9, "views": 1, "remixes": 0, "builds": 0,
			"has_image": true, "has_thumb": true},
		{"id": PAGE_ONLY, "name": "Page alone", "parts": 9, "views": 0, "remixes": 0, "builds": 0,
			"has_image": true, "has_thumb": false},
		{"id": BARE, "name": "No picture", "parts": 9, "views": 0, "remixes": 0, "builds": 0,
			"has_image": false, "has_thumb": false}]
	shared.answer = {"ready": false, "signed_in": false, "came": [], "prompt": null, "links_read": true,
		"links": counted}
	var from: int = pictures.asked.size()
	start.open([])
	var rows: Callable = func() -> bool:
		return range(3).all(func(n: int) -> bool: return _shows(_shown_of(start, "start_link_%d" % n)))
	await _until(rows)
	await _frames(10)
	var asked: Array = _paths(pictures, from)
	print("    asked: %s" % [asked])
	_check(asked.has("/m/%s.webp" % BOTH), "the link with both pictures asks for its card's (.webp)")
	_check(asked.has("/m/%s.png" % PAGE_ONLY) and not asked.has("/m/%s.webp" % PAGE_ONLY),
		"the link with its page's picture alone asks for that (.png), never a .webp")
	_check(not asked.any(func(path: String) -> bool: return path.contains(BARE)),
		"the link with no picture asks for none")
	_check(rows.call(), "...and each of the three rows shows a picture or the mark")
	var page_row: TextureRect = _shown_of(start, "start_link_1")
	_check(page_row != null and page_row.texture != null and not page_row.has_meta("mark"),
		"...the page-alone link shows its own picture, not the mark")
	var bare_row: TextureRect = _shown_of(start, "start_link_2")
	_check(bare_row != null and bare_row.has_meta("mark"), "...the link with none wears the brick mark")

	print("\n(a2) the same, answered by a server before has_thumb (has_image alone)")
	for one: Dictionary in counted:
		one.erase("has_thumb")
	shared.answer["links"] = counted
	start.set("_covers", {})
	start.set("answer", {})
	from = pictures.asked.size()
	start.call("_ask")
	await _frames(4)
	await _until(rows)
	await _frames(10)
	asked = _paths(pictures, from)
	print("    asked: %s" % [asked])
	_check(not asked.any(func(path: String) -> bool: return path.ends_with(".webp")) and not asked.any(
		func(path: String) -> bool: return path.contains(BARE)),
		"no .webp asked when the answer says nothing of one, none for the link with no picture")
	_check(rows.call(), "...and each row shows a picture or the mark")

	print("\n(b) signed in, their house in the village")
	var account := Account.new()
	account.email = "delivered+picguess@resend.dev"
	account._access = "probe.picguess.token"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	start.account = account
	shared.answer = {"ready": true, "came": [], "prompt": null, "village": {"plot": 7, "founder": null,
		"neighbours": 0, "page": "/village?house=7", "model": HOUSE, "picture": "/m/%s.png" % HOUSE}}
	start.set("answer", {})
	from = pictures.asked.size()
	start.call("_ask")
	var house: Callable = func() -> bool:
		var row: Node = start.controls_by_name().get("start_village")
		var shown: TextureRect = row.find_child("Shown", true, false) as TextureRect if row != null else null
		return shown != null and shown.texture != null
	await _frames(4)
	await _until(house, 120)
	asked = _paths(pictures, from)
	print("    asked: %s" % [asked])
	_check(asked == ["/m/%s.png" % HOUSE], "the house's row asks for its model's own picture alone (.png)")
	_check(house.call(), "...and shows it")
	shared.answer["village"] = {"plot": 8, "founder": null, "neighbours": 0, "page": "/village?house=8",
		"model": HOUSE_BARE, "picture": null}
	start.set("answer", {})
	from = pictures.asked.size()
	start.call("_ask")
	await _frames(30)
	asked = _paths(pictures, from)
	var village: Node = start.controls_by_name().get("start_village")
	var mark: TextureRect = null
	if village != null:
		for one: Node in village.find_children("*", "TextureRect", true, false):
			if (one as TextureRect).texture != null:
				mark = one
	print("    asked: %s" % [asked])
	_check(asked.is_empty(), "a house whose model has no picture asks for none")
	_check(mark != null, "...and its row wears a mark")

	print("\n(c) Continue: a saved model shared under a link with no .webp")
	DirAccess.make_dir_recursive_absolute(SAVED)
	var path: String = SAVED + "Linked Lighthouse.ldr"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(["0 Linked Lighthouse", "0 Name: Linked Lighthouse.ldr", "0 Author: Probe",
		ModelStore.SHARE_META + LINKED, "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat"]) + "\n")
	file.close()
	var entry := ModelStore.Entry.new()
	entry.name = "Linked Lighthouse"
	entry.path = path
	entry.bricks = 2
	entry.modified = int(Time.get_unix_time_from_system())
	from = pictures.asked.size()
	start.set_models([entry])
	var tile: Callable = func() -> bool:
		return _shows(_shown_of(start, "start_continue_0"))
	await _until(tile, 1200)
	asked = _paths(pictures, from)
	print("    asked: %s" % [asked])
	_check(not asked.any(func(one: String) -> bool: return one.ends_with(".webp")),
		"Continue asks no .webp of a saved model's link")
	_check(tile.call(), "...and its tile shows the model")

	print("\n(d) File › Open's card of the same model")
	var frame := Panel.new()
	frame.size = Vector2(176, 132)
	var rect := TextureRect.new()
	frame.add_child(rect)
	root.add_child(frame)
	# Asked afresh, as in a visit whose start never showed this model.
	start.set("_covers", {})
	from = pictures.asked.size()
	start.picture_into(rect, path)
	await _until(func() -> bool: return rect.texture != null, 1200)
	asked = _paths(pictures, from)
	print("    asked: %s" % [asked])
	_check(not asked.any(func(one: String) -> bool: return one.ends_with(".webp")),
		"File › Open's card asks no .webp of a saved model's link")
	_check(rect.texture != null, "...and shows the model")

	print("\n(f) a session's gallery open=, with its picture")
	var gallery := PicGallery.new()
	var opened: Dictionary = {}
	for id: String in [BOTH, PAGE_ONLY, BARE]:
		var from_at: int = gallery.asked.size()
		var said: Variant = await gallery.run({"open": id})
		var image: bool = said is Array and (said as Array).any(func(block: Variant) -> bool:
			return block is Dictionary and (block as Dictionary).get("type") == "image")
		opened[id] = [Array(gallery.asked.slice(from_at)), image]
	print("    %s" % [opened])
	_check(opened[BOTH] == [["/m/%s.webp" % BOTH], true], "a model with both: its card's .webp, as an image")
	_check(opened[PAGE_ONLY] == [["/m/%s.png" % PAGE_ONLY], true],
		"a model with its page's picture alone: that .png, never a .webp first")
	_check(opened[BARE] == [[], false], "a model with none: none asked, and the words say it has none")

	print("\n(e) over it all")
	print("    every address asked: %s" % [Array(pictures.asked) + Array(gallery.asked)])
	var all_missing: Array = Array(pictures.missing) + Array(gallery.missing)
	_check(all_missing.is_empty(), "no picture asked that is not there (%d 404s: %s)" % [
		all_missing.size(), all_missing])
	DirAccess.remove_absolute(path)
	AskedCopy.forget()
	print("\n%s: %d FAIL" % ["picguess probe", _failures])
	quit(1 if _failures > 0 else 0)
