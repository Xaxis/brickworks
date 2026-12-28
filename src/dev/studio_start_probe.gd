## The studio's first screen for somebody signed in (studiostart,
## src/ui/studio_start.gd): what it lists, and that each choice does what it
## says, in the app.
##
##   godot --path . --resolution 1280x800 --script src/dev/studio_start_probe.gd
##   ... -- --pictures=DIR   its pictures, windowed (studio_start_1280.png, or
##                           at another PROBE_SIZE that size's)
##
## No network: FakeShared answers as api/people.js ?op=studio_start and
## ?op=comments and api/share.js ?op=list do, and its pictures come from
## tests/fixtures/photos. Four models are saved here first, one of them
## shared under ID with a comment on one of its parts.
##
## (a) Signed in, it opens by itself, once: Continue lists the four saved
##     models newest first, the week's quick build, what came back (three,
##     the pin said as one) and the gallery's six; three real things or more.
## (b) The pin pressed opens the shared model and selects the part it is on,
##     framed, within a second of the press.
## (c) A pin written while the studio is open shows within a minute: the
##     notice counts it, unasked (Main.PINS_EVERY).
## (d) Escape puts it away; a gallery model pressed (shown again for it)
##     opens as a copy of the person's own, credited to its link.
##
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends SceneTree

const ID := "Pr0beStart"
const GALLERY := "Pr0beGal0%d"
const TOKEN := "probe.start.token"
const COMMENT := 4101
const PIN_COLOUR := 14
const PHOTOS: Array[String] = ["3001", "3039", "3062b", "3069b", "3700"]

var _failures: int = 0
var _main: Node
var _pictures: String = ""
var _errors := _Errors.new()


class FakeShared extends SharedModels:
	var start: Dictionary = {}
	var comment_answer: Dictionary = {}
	var gallery_answer: Dictionary = {}
	var model_text: String = ""
	var asked_comments: int = 0
	var asked_start: int = 0
	var gallery_asked: int = 0

	## The server away: no answer comes (a probe's own switch).
	var away: bool = false

	func studio_start(_token: String, _lang: String = "en", _links: PackedStringArray = PackedStringArray()) -> Dictionary:
		asked_start += 1
		await (Engine.get_main_loop() as SceneTree).process_frame
		if away:
			return {"code": 0, "body": null}
		return {"code": 200, "body": start.duplicate(true)}

	func gallery(_words: String, _token: String = "") -> Dictionary:
		gallery_asked += 1
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": gallery_answer.duplicate(true)}

	func comments(_id: String, _version: int = 0, _token: String = "") -> Dictionary:
		asked_comments += 1
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": comment_answer.duplicate(true)}

	func fetch(id: String, _version: int = 0) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"id": id, "name": "Gallery Tower", "author": "Probe Maker",
			"licence": "CC-BY-4.0", "parts": 6, "model": model_text, "version": 1}}

	# Read at the edge as SharedModels.prompt_of reads it: no prompt, {}; or
	# [member prompt_answer] for its template (--village's week).
	var prompt_answer: Dictionary = {}

	func prompt_of(template: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return prompt_answer.duplicate(true) if str(prompt_answer.get("template", "")) == template else {}

	# Share with no account (uxfixW): [member unlisted_answer] where a probe
	# gives one, else what a deployment without its SQL says (503), and the
	# panel's door is Sign in to publish as before.
	var unlisted_answer: Dictionary = {}
	var unlisted_asked: int = 0

	func publish_unlisted(_body: Dictionary) -> Dictionary:
		unlisted_asked += 1
		await (Engine.get_main_loop() as SceneTree).process_frame
		if not unlisted_answer.is_empty():
			return unlisted_answer.duplicate(true)
		return {"code": 503, "body": {"error": "Sharing without an account is not open here yet: sign in to share."}}


## The pictures, from the fixtures' photos, as the gallery would send them.
class FakePictures extends ModelLibrary:
	## Every address asked, in order.
	var asked := PackedStringArray()

	func fetch(url: String, _most: int, _job: Working.Job = null, _headers := PackedStringArray()) -> Dictionary:
		asked.append(url)
		await (Engine.get_main_loop() as SceneTree).process_frame
		var n: int = absi(url.hash()) % PHOTOS.size()
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes("res://tests/fixtures/photos/%s.jpg" % PHOTOS[n])
		return {"code": 200 if not bytes.is_empty() else 404, "bytes": bytes}


func _initialize() -> void:
	OS.add_logger(_errors)
	_run()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var village: bool = false
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		elif given == "--village":
			village = true
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_save_models()
	var fake := _fake()
	if village:
		# Their house on plot 7, founding builder no. 3, two houses since
		# (api/_notifications.js studioStart's village); and the week's
		# template answered as a prompt's (api/_prompts.js prompt_of).
		fake.start["village"] = {"plot": 7, "founder": 3, "neighbours": 2, "page": "/village?house=7"}
		# The guide saved Red Racer as this device's first house (yourhouse):
		# the row shows it, drawn from its file, not the roof's mark.
		ShellPrefs.put("first_house", ModelStore.SAVE_DIR + "Red Racer.ldr")
		ShellPrefs.put("first_house_village", 7)
		fake.prompt_answer = (fake.start["prompt"] as Dictionary).duplicate(true)
		fake.prompt_answer["template"] = "Pr0beTemp1"
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", fake)
	_main.set("start_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	# Signed in now, as by the code: the first screen is due.
	account.email = "delivered+studiostart-app@resend.dev"
	account.user_id = "00000000-0000-4000-8000-0000005ad1a1"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	var signed_ms: int = Time.get_ticks_msec()
	account.changed.emit()
	var start: Control = null
	for _n: int in 600:
		await process_frame
		start = _main.get("_studio_start")
		if start != null and start.visible and int(start.get("filled_ms")) >= 0 \
				and str(start.get("asked")) == "ok" and (start.get("found") as Array).size() > 0:
			break
	if start == null:
		_check(false, "(a) the first screen opens for somebody signed in with saved models")
		_finish()
		return
	start.set("pictures", FakePictures.new())
	start.call("_fill_continue")
	start.call("_fill_came")
	start.call("_fill_found", true)
	await _settle()
	# Continue's three with no stored picture drawn from their files.
	var drawn_ms: int = Time.get_ticks_msec()
	for _n: int in 1200:
		if int(start.call("page_state")["pictured"]) >= 4:
			break
		await process_frame
	drawn_ms = Time.get_ticks_msec() - drawn_ms
	await _a_while(30)
	await _picture("studio_start_%d%s.png" % [int(root.get_visible_rect().size.x), "_village" if village else ""])
	if village:
		await _the_village(start)
		await _the_week(start)
		_finish()
		return
	await _the_list(start, signed_ms)
	_the_faces(start, drawn_ms)
	await _looked_again(start)
	await _the_pin(start, fake)
	await _a_new_pin(fake)
	await _a_copy(start, fake)
	await _parts_coming(start)
	_finish()


# -- what is set up -----------------------------------------------------------------

## Where StudioStart keeps the pictures it draws (StudioStart.DRAWN_AT),
## emptied first so this run draws them.
const DRAWN_AT := "user://thumbnails/"


func _save_models() -> void:
	DirAccess.make_dir_recursive_absolute(ModelStore.SAVE_DIR)
	for file: String in DirAccess.get_files_at(DRAWN_AT):
		DirAccess.remove_absolute(DRAWN_AT + file)
	var names: Array[String] = ["Harbour Tug", "Castle Gate", "Red Racer", "Pinned Tower"]
	for n: int in names.size():
		var text: String = _grid_text(names[n], 3 + n * 2, n == 3)
		var path: String = ModelStore.SAVE_DIR + names[n] + ".ldr"
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		# Newest last: Pinned Tower, saved last, is listed first.
		OS.delay_msec(1100)


func _grid_text(title: String, across: int, linked: bool) -> String:
	var lines := PackedStringArray(["0 " + title, "0 Name: %s.ldr" % title, "0 Author: Probe Builder"])
	if linked:
		lines.append(ModelStore.SHARE_META + ID)
	var colours: Array[int] = [4, 1, 2, PIN_COLOUR, 15, 0, 25, 27]
	for n: int in across:
		lines.append("1 %d %d 0 0 1 0 0 0 1 0 0 0 1 3001.dat" % [colours[n % colours.size()], (n - across / 2) * 80])
	return "\n".join(lines) + "\n"


func _fake() -> FakeShared:
	var fake := FakeShared.new()
	fake.model_text = _grid_text("Gallery Tower", 6, false)
	fake.start = {"ready": true, "prompt": {"id": 7, "title": "Tiny Lighthouse", "starts_on": "2026-11-23",
		"brief": "A lighthouse no taller than 12 bricks, with a light that turns.", "ends_on": "2026-11-29",
		"page": "/challenge?id=7", "start": "/app?copy=Pr0beTemp1", "entries": 14},
		"came": [
			{"kind": "comment", "model": ID, "name": "Pinned Tower", "picture": "/m/%s.webp" % ID,
				"line": "{who} commented on a part, step 1", "who": "Lia", "by": {"handle": "lia", "name": "Lia", "picture": "/api/people?op=avatar&id=Av4tarPrb1"},
				"said": "This yellow brick wants a slope on top",
				"at": _iso_ago(600), "new": true, "link": "/m/%s#comment-%d" % [ID, COMMENT],
				"comment": COMMENT, "pinned": true},
			{"kind": "photo", "model": ID, "name": "Pinned Tower", "picture": "/m/%s.webp" % ID,
				"line": "{who} posted a photo of their build", "who": "Sam", "by": {"handle": "sam-builds", "name": "Sam"}, "said": "Built it with my daughter",
				"at": _iso_ago(7200), "new": true, "link": "/m/%s#photo-abc" % ID, "comment": 0, "pinned": false},
			{"kind": "remix", "model": ID, "name": "Pinned Tower", "picture": "/m/%s.webp" % ID,
				"line": "{who} remixed it as “Tall Tower”", "who": "Bo", "by": {"handle": "bo", "name": "Bo"}, "said": "", "at": _iso_ago(90000),
				"new": false, "link": "/m/Pr0beRemx1", "comment": 0, "pinned": false}]}
	var models: Array = []
	# Newest first, as the gallery lists them: Builder 1's four newest ahead
	# of everybody else's (uxaudit14 #4: five of five by one maker), named
	# by their profile (by) as a card with one is, the rest by author alone.
	var names: Array[String] = ["Gallery Tower", "Barn", "Chalet", "Lock", "Moon Base", "Steam Train",
		"Fire Station", "Mini Mech", "Bonsai"]
	for n: int in names.size():
		var maker: int = 1 if n < 4 else n - 2
		var card: Dictionary = {"id": GALLERY % n, "name": names[n], "author": "Builder %d" % maker,
			"parts": 40 + n * 37, "licence": "CC-BY-4.0"}
		if maker == 1:
			card["by"] = {"handle": "builder-one", "name": "Builder 1"}
		# Its pictures as api/_directory.js cardOf names them: most with both;
		# Moon Base shared from the site, its page's .png and no .webp
		# (Benny's S2rNeEU8c4, rel-m540); Steam Train with neither.
		var url: String = "https://brickworks.diy/m/%s" % card["id"]
		card["thumb"] = null if n in [4, 5] else url + ".webp?v=abc"
		card["image"] = null if n == 5 else url + ".png"
		models.append(card)
	fake.gallery_answer = {"models": models, "more": false}
	fake.comment_answer = _comments([_a_pin(COMMENT, PIN_COLOUR)])
	return fake


func _comments(listed: Array) -> Dictionary:
	return {"model": ID, "ready": true, "version": 1, "newest": 1, "open": true, "replies": true, "pins": true,
		"count": listed.size(), "comments": listed,
		"you": {"signed_in": true, "may_write": true, "why_not": "", "owner": true}}


## A pin on the part of [param colour] in Pinned Tower as written (its
## place: the n-th brick at x = (n - across/2) * 80).
func _a_pin(id: int, colour: int) -> Dictionary:
	var colours: Array[int] = [4, 1, 2, PIN_COLOUR, 15, 0, 25, 27]
	var n: int = colours.find(colour)
	return {"id": id, "version": 1, "step": 1, "on_step": 1, "body": "pin %d" % id,
		"at": "2026-11-23T12:00:00+00:00", "edited_at": null, "by": "Lia", "handle": "lia", "by_owner": false,
		"mine": false, "hidden": false, "older": false, "said": "", "parent": null, "resolved": false,
		"resolved_at": null, "pin": {"part": "3001", "colour": colour, "at": [float((n - 9 / 2) * 80), 0.0, 0.0],
			"section": "", "line": 1, "near": [], "full": true}}


func _iso_ago(seconds: int) -> String:
	return Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()) - seconds) + "Z"


# -- (a) to (d) --------------------------------------------------------------------

func _the_list(start: Control, signed_ms: int) -> void:
	var state: Dictionary = start.call("page_state")
	print("     ", state)
	_check(bool(state["shown"]) and state["names"] == ["Pinned Tower", "Red Racer", "Castle Gate", "Harbour Tug"],
		"(a) opens by itself once signed in; Continue lists the saved models newest first (%s)" % [state["names"]])
	_check(str(state["prompt"]) == "Tiny Lighthouse" and start.call("controls_by_name").has("start_prompt"),
		"(a) this week's quick build, with Start from its template (%s)" % state["prompt"])
	_check(int(state["came"]) == 3 and int(state["pins"]) == 1 and int(state["found"]) == 6,
		"(a) what came back, 3 (1 on a part), and the gallery's 6 (%d, %d, %d)" % [
			state["came"], state["pins"], state["found"]])
	# New in the gallery, one a maker (uxaudit14 #4): six makers for six
	# tiles, Builder 1's four newest first in the list, so no maker twice.
	var makers: Array[String] = []
	for one: Variant in start.get("found"):
		makers.append(StudioStart.maker_of(one as Dictionary) if one is Dictionary else "")
	var twice: Array = makers.filter(func(m: String) -> bool: return makers.count(m) > 1)
	_check(makers.size() == 6 and twice.is_empty(),
		"(a) New in the gallery: with more makers than tiles, no maker has two (%s)" % [makers])
	# Each tile asks for the picture its card says it has, never a guessed
	# /m/<id>.webp: rel-m540's deploy check failed on that 404.
	# What this fake was asked, and what the screen keeps by address (_covers):
	# the first fill asked the real ModelLibrary, and a refill takes those kept.
	var asked: PackedStringArray = (start.get("pictures") as FakePictures).asked
	for address: Variant in (start.get("_covers") as Dictionary).keys():
		if not asked.has(str(address)):
			asked.append(str(address))
	var moon: String = GALLERY % 4
	var train: String = GALLERY % 5
	var guessed: Array = Array(asked).filter(func(url: String) -> bool:
		return url.contains("/m/%s.webp" % moon) or url.contains("/m/%s" % train))
	_check(asked.has("https://brickworks.diy/m/%s.png" % moon) and asked.has("https://brickworks.diy/m/%s.webp?v=abc" % (GALLERY % 0))
		and guessed.is_empty(),
		"(a) New in the gallery asks each card's own picture: Moon Base's .png (no .webp), none for Steam Train (guessed: %s; the gallery's asked: %s)"
		% [guessed, Array(asked).filter(func(url: String) -> bool: return url.contains("Pr0beGal"))])
	# And with fewer makers than tiles it fills, each maker's newest first.
	var few: Array = [{"id": "a1", "author": "A"}, {"id": "a2", "author": "A"}, {"id": "b1", "by": {"handle": "B"}},
		{"id": "a3", "author": "a"}, {"id": "b2", "author": "x", "by": {"handle": "b"}}]
	var kept: Array = StudioStart.one_a_maker(few, 4).map(func(one: Dictionary) -> String: return str(one["id"]))
	_check(kept == ["a1", "b1", "a2", "a3"] and StudioStart.one_a_maker(few, 9).size() == 5,
		"(a) ...with fewer makers than tiles it fills, each maker's newest first (%s)" % [kept])
	var filled: int = int(state["filled_ms"])
	_check(int(state["real"]) >= 3 and filled >= 0 and filled - signed_ms <= 1000,
		"(a) %d real things, three of them within %d ms of the sign-in" % [state["real"], filled - signed_ms])
	_check(bool(_main.get("_start_decided")), "(a) decided once a tab")


## (g) Continue built again at each look at the account (Main, on
## CloudModels.looked) keeps each tile whose model is the same, picture and
## all: a look that changed nothing changes no tile, and a model whose file
## changed makes one tile, the others kept where they are (returnvisit, 12-18:
## the newest tile went back to breathing at each look, 7 of 10 visits).
func _looked_again(start: Control) -> void:
	var store: ModelStore = _main.get("_store")
	var grid: Container = start.get("_continue")
	var before: Array[Node] = grid.get_children()
	var pictures: Array = before.map(func(tile: Node) -> Texture2D:
		return (tile.find_child("Shown", true, false) as TextureRect).texture)
	var built: int = int(start.call("page_state")["built"])
	for _n: int in 3:
		start.call("set_models", store.list_saved())
	var state: Dictionary = start.call("page_state")
	var same: bool = grid.get_children() == before and grid.get_children().map(func(tile: Node) -> Texture2D:
		return (tile.find_child("Shown", true, false) as TextureRect).texture) == pictures
	var last: Dictionary = (state["builds"] as Array).back()
	_check(same and int(state["built"]) >= built + 3 and last["tiles"] == ["kept", "kept", "kept", "kept"]
			and int(state["pictured"]) == 4 and bool((state["newest"] as Dictionary)["pictured"])
			and (start.call("controls_by_name") as Dictionary).get("start_continue_0") == before[0],
		"(g) three looks that changed nothing keep every tile and its picture (same: %s, built %d, last %s, %d pictured)"
		% [same, int(state["built"]) - built, last["tiles"], state["pictured"]])
	# Red Racer's file changed elsewhere (six parts, not seven): its tile alone
	# is made again.
	var racer: String = ModelStore.SAVE_DIR + "Red Racer.ldr"
	var file: FileAccess = FileAccess.open(racer, FileAccess.WRITE)
	file.store_string(_grid_text("Red Racer", 6, false))
	file.close()
	var at: int = -1
	for n: int in before.size():
		if (before[n].find_child("NameLine", true, false) as Label).text == "Red Racer":
			at = n
	start.call("set_models", store.list_saved())
	state = start.call("page_state")
	var now: Array[Node] = grid.get_children()
	var others: bool = at >= 0 and now.size() == before.size()
	for n: int in now.size():
		if n != at and others:
			others = now.has(before[n]) and not before[n].is_queued_for_deletion()
	last = (state["builds"] as Array).back()
	var made: int = (last["tiles"] as Array).filter(func(how: String) -> bool: return not how.begins_with("kept")).size()
	_check(others and at >= 0 and not now.has(before[at]) and made == 1,
		"(g) a model whose file changed makes its one tile again, the other three kept (%s)" % [last["tiles"]])
	for _n: int in 600:
		if int(start.call("page_state")["pictured"]) >= 4:
			break
		await process_frame
	_check(int(start.call("page_state")["pictured"]) == 4, "(g) and its picture drawn again (%d of 4)"
		% int(start.call("page_state")["pictured"]))


## (e) Every Continue tile shows its model, every row whoever it was, and
## the head's buttons are a button's height, × at the top right.
func _the_faces(start: Control, drawn_ms: int) -> void:
	var state: Dictionary = start.call("page_state")
	var kept: int = 0
	for file: String in DirAccess.get_files_at(DRAWN_AT):
		kept += 1 if file.get_extension() == "png" else 0
	_check(int(state["pictured"]) == 4 and kept >= 3,
		"(e) every Continue tile shows its model, the three with none stored drawn from their files in %d ms and kept (%d of 4 shown, %d kept)"
		% [drawn_ms, state["pictured"], kept])
	var letters: int = 0
	for tile: Node in (start.get("_continue") as Node).get_children():
		for label: Node in tile.find_children("*", "Label", true, false):
			letters += 1 if (label as Label).text.length() == 1 else 0
	_check(letters == 0, "(e) no tile is a letter (%d)" % letters)
	var rows: Array = (start.get("_came_list") as Node).get_children()
	var faces: Array = rows.map(func(row: Node) -> Node: return row.find_child("Face", true, false))
	var lia: TextureRect = faces[0].find_child("Picture", true, false) as TextureRect if faces[0] != null else null
	var sam: BwFace = faces[1] as BwFace
	_check(int(state["faces"]) == 3 and lia != null and lia.texture != null and sam != null and sam.letter == "S"
		and sam.tone == BwFace.tone_of("sam-builds"),
		"(e) each came-back row shows whoever it was: Lia's picture, Sam's initial on Sam's colour (%d faces)"
		% state["faces"])
	var row_left: float = (rows[0] as Control).get_global_rect().position.x if not rows.is_empty() else 0.0
	_check(faces[0] != null and (faces[0] as Control).get_global_rect().position.x - row_left <= 16.0 * float(start.get("text_k")),
		"(e) the face sits at the row's left, no gap before it")
	var card: Rect2 = (start.get("_card") as Control).get_global_rect()
	var close_at: Rect2 = (start.get("_close") as Control).get_global_rect()
	var new_at: Rect2 = (start.get("_new") as Control).get_global_rect()
	var least: float = 34.0 * maxf(1.0, float(start.get("text_k")))
	var titles: Rect2 = (start.get("_titles") as Control).get_global_rect()
	var phone: bool = float(start.get("text_k")) > 1.0
	_check(close_at.size.y <= least * 1.5 and new_at.size.y <= least * 1.5
		and card.end.x - close_at.end.x <= 40.0 and close_at.position.y - card.position.y <= 40.0,
		"(e) × at the card's top right and New model a button's height (× %d tall, %d from the right; New model %d tall)"
		% [close_at.size.y, card.end.x - close_at.end.x, new_at.size.y])
	_check(not phone or (titles.position.y >= close_at.end.y - 1.0 and titles.size.x >= card.size.x - 60.0),
		"(e) on a phone the title and its line have the card's width under the buttons (%d of %d)"
		% [titles.size.x, card.size.x])


func _the_pin(start: Control, fake: FakeShared) -> void:
	var row: Control = (start.call("controls_by_name") as Dictionary).get("start_came_0")
	if row == null:
		_check(false, "(b) the pin's row is there to press")
		return
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	var asked: int = fake.asked_comments
	await _into_sight(row)
	var pressed_ms: int = Time.get_ticks_msec()
	_press_now(row)
	var meant: int = 0
	var pins: Control = null
	var lit_ms: int = -1
	while Time.get_ticks_msec() - pressed_ms < 5000:
		await process_frame
		pins = _main.get("_part_pins")
		meant = _brick_coloured(world, PIN_COLOUR) if store.share_id == ID else 0
		if pins != null and meant != 0 and int(pins.get("lit")) == meant:
			lit_ms = Time.get_ticks_msec() - pressed_ms
			break
	var builder: Builder = _main.get("_builder")
	_check(not start.visible and store.title == "Pinned Tower" and lit_ms >= 0 and lit_ms <= 1000
		and builder.selection.has(meant),
		"(b) the pin pressed opens Pinned Tower with its part selected in %d ms (asked %d more)" % [
			lit_ms, fake.asked_comments - asked])
	await _settle()
	await _picture("studio_start_pin_%d.png" % int(root.get_visible_rect().size.x))


func _a_new_pin(fake: FakeShared) -> void:
	var pins: Control = _main.get("_part_pins")
	if pins == null:
		_check(false, "(c) a pin written meanwhile shows within a minute (no pins shown)")
		return
	# Put away, as the person would once read: a new one brings it back.
	var notice: Control = pins.get("_notice")
	if notice != null:
		notice.call("dismiss")
	var asked: int = fake.asked_comments
	fake.comment_answer = _comments([_a_pin(COMMENT, PIN_COLOUR), _a_pin(COMMENT + 1, 2)])
	var since: int = Time.get_ticks_msec()
	var shown_ms: int = -1
	while Time.get_ticks_msec() - since < 65000:
		await _a_while(10)
		notice = pins.get("_notice")
		if notice != null and notice.visible and (pins.call("open_ones") as Array).size() == 2:
			shown_ms = Time.get_ticks_msec() - since
			break
	_check(shown_ms >= 0 and shown_ms <= 60000,
		"(c) a pin written while the studio is open shows within a minute, unasked: %d ms (%d asks)" % [
			shown_ms, fake.asked_comments - asked])


func _a_copy(start: Control, fake: FakeShared) -> void:
	# Shown again (Escape put it away), as a check may: its gallery's first.
	start.call("open", (_main.get("_store") as ModelStore).list_saved())
	for _n: int in 30:
		await process_frame
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	Input.parse_input_event(key)
	await _a_while(5)
	_check(not start.visible, "(d) Escape puts it away")
	# Pasted words searched as typed: Unicode and zero-width spaces read as
	# one plain space, and a search past the gallery's limit said, not cut.
	var pasted: String = String.chr(0xA0) + "tug" + String.chr(0x200B) + "  " + String.chr(0x3000) + "boat" \
		+ String.chr(0x2009)
	var plain: String = start.get_script().plain(pasted)
	_check(plain == "tug boat", "(d) pasted spaces searched as plain ones: “%s”" % plain)
	start.call("open", (_main.get("_store") as ModelStore).list_saved())
	for _n: int in 30:
		await process_frame
	var field: LineEdit = start.find_child("StudioStartSearch", true, false)
	var asked_before: int = fake.gallery_asked
	field.text = "x".repeat(140)
	field.text_submitted.emit(field.text)
	await _a_while(5)
	var said: String = str((start.call("page_state") as Dictionary).get("found_title", ""))
	_check(fake.gallery_asked == asked_before and said.contains("at most 100"),
		"(d) a search of 140 letters is said to be too long, not cut and sent: “%s”" % said)
	field.text = ""
	start.call("close", "probe")
	start.call("open", (_main.get("_store") as ModelStore).list_saved())
	for _n: int in 30:
		await process_frame
	var tile: Control = (start.call("controls_by_name") as Dictionary).get("start_found_0")
	if tile == null:
		_check(false, "(d) a gallery model to press")
		return
	await _into_sight(tile)
	_press_now(tile)
	var store: ModelStore = _main.get("_store")
	for _n: int in 600:
		await process_frame
		if store.remixed_from == GALLERY % 0 and store.awaited.is_empty():
			break
	_check(not start.visible and store.remixed_from == GALLERY % 0 and store.title.begins_with("Gallery Tower"),
		"(d) a gallery model pressed opens as their own copy: “%s”, from %s" % [store.title, store.remixed_from])


## (v) --village: What came back leads with their house in the village
## (uxaudit13 #4): "Your house is no. 7 in the village", the founding mark,
## the builders who moved in since and See the street; pressed, the village's
## page at their house.
func _the_village(start: Control) -> void:
	var state: Dictionary = start.call("page_state")
	var rows: Array = (start.get("_came_list") as Node).get_children()
	var row: Control = (start.call("controls_by_name") as Dictionary).get("start_village")
	var words: PackedStringArray = PackedStringArray()
	if row != null:
		for label: Node in row.find_children("*", "Label", true, false):
			words.append((label as Label).text)
	var said: String = " | ".join(words)
	_check(int(state.get("village", 0)) == 7 and row != null and not rows.is_empty() and rows[0] == row
		and said.contains("no. 7") and said.contains("Founding builder no. 3") and said.contains("2 builders have moved in since")
		and said.contains("See the street") and int(state["came"]) == 3,
		"(v) What came back leads with their house: \"%s\", then the 3 that came back" % said)
	if row == null:
		return
	# (v') Its picture is the person's own house, drawn from the file this
	# device's guide saved (yourhouse: every row wore the roof's mark).
	var shown: TextureRect = row.find_child("Shown", true, false) as TextureRect
	for _n: int in 600:
		if shown != null and shown.texture != null:
			break
		await process_frame
	_check(row.find_child("HousePicture", true, false) != null and shown != null and shown.texture != null,
		"(v') the row's picture is their own house, drawn from its file (%s)"
		% ("drawn" if shown != null and shown.texture != null else "none"))
	await _into_sight(row)
	await _settle()
	await _picture("studio_start_%d_village_house.png" % int(root.get_visible_rect().size.x))
	await _into_sight(row)
	Outside.opened.clear()
	_press_now(row)
	await _a_while(5)
	_check(Outside.opened.any(func(one: String) -> bool: return one.ends_with("/village?house=7")),
		"(v) pressed, the village's page at their house (%s)" % [Outside.opened])


## (w) --village: the week's Start from its template opens a copy named for
## the week with the week's own bar: its brief, the day to publish by and
## Enter it, the one primary (uxaudit13 #7); Enter it opens Share with the
## copy listed in the gallery and the quick build's box ticked.
func _the_week(start: Control) -> void:
	if not start.visible:
		start.call("open", (_main.get("_store") as ModelStore).list_saved())
		await _a_while(30)
	var go: Control = (start.call("controls_by_name") as Dictionary).get("start_prompt")
	if go == null:
		_check(false, "(w) Start from its template to press")
		return
	await _into_sight(go)
	_press_now(go)
	var store: ModelStore = _main.get("_store")
	var acts: FirstActs = _main.get("_first_acts")
	for _n: int in 900:
		await process_frame
		if store.remixed_from == "Pr0beTemp1" and store.awaited.is_empty() and acts.visible:
			break
	await _a_while(20)
	await _settle()
	var bar: Dictionary = acts.page_state()
	var named: Dictionary = acts.controls_by_name()
	var enter: Button = named.get("first_enter") as Button
	var words: String = str(bar.get("words", ""))
	# The words drawn, not only set: in sight, a line tall and most of the
	# bar wide (the first try of this bar set them and drew nothing).
	var label: Label = acts.get("_words") as Label
	var drawn: Rect2 = label.get_global_rect() if label != null and label.is_visible_in_tree() else Rect2()
	_check(store.title.begins_with("Tiny Lighthouse, my entry") and store.remixed_from == "Pr0beTemp1",
		"(w) Start opens the template's copy named for the week: “%s”" % store.title)
	_check(str(bar.get("week", "")) == "Tiny Lighthouse" and acts.is_visible_in_tree() and words.contains("Tiny Lighthouse")
		and words.contains("29 November") and words.contains("no taller than 12 bricks") and enter != null
		and enter.is_visible_in_tree() and not named.has("first_recolour")
		and drawn.size.y >= 12.0 and drawn.size.x >= minf(300.0, acts.size.x * 0.4),
		"(w) the week's own bar: its title, the day and the brief drawn (%s), with Enter it, not the remix's acts: \"%s\""
		% [drawn, words])
	await _picture("studio_start_week_%d.png" % int(root.get_visible_rect().size.x))
	if enter == null:
		return
	var panel: Control = _main.get("_share_panel")
	_press_now(enter)
	for _n: int in 120:
		await process_frame
		if panel.visible:
			break
	await _a_while(20)
	var listed: CheckBox = panel.get("_list") as CheckBox
	var box: CheckBox = panel.get("_prompt_box") as CheckBox
	_check(panel.visible and listed != null and listed.button_pressed and box != null and box.is_visible_in_tree()
		and box.button_pressed and not box.disabled and not acts.visible,
		"(w) Enter it opens Share with the copy listed in the gallery and the quick build's box ticked (listed %s, box %s)"
		% [listed.button_pressed if listed != null else "-", box.button_pressed if box != null else "-"])
	await _picture("studio_start_week_share_%d.png" % int(root.get_visible_rect().size.x))


# -- helpers ------------------------------------------------------------------------

func _brick_coloured(world: BrickWorld, colour: int) -> int:
	for brick: BrickWorld.Brick in world.bricks():
		if brick.color_code == colour:
			return brick.id
	return 0


## Scrolled into sight, as a person does before pressing: below the fold of
## a phone's window a press landed on the scrim and put the screen away.
func _into_sight(control: Control) -> void:
	var scroll: ScrollContainer = _scroll_of(control)
	if scroll != null:
		scroll.ensure_control_visible(control)
		for _n: int in 3:
			await process_frame


func _press_now(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await process_frame


func _scroll_of(control: Control) -> ScrollContainer:
	var up: Node = control.get_parent()
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	return up as ScrollContainer


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	if rect.x <= 0.0 or rect.y <= 0.0:
		return at
	return at * (Vector2(DisplayServer.window_get_size()) / rect)


## (f) A model whose parts are still coming over the wire (the web build
## fetches what it does not carry, APP_UX13 returnvisit): its Continue tile
## shows nothing until they have come, never the model with holes in it, and
## then the whole model; Continue rebuilt meanwhile (the account's models
## arriving) leaves no lambda holding a freed tile ("Lambda capture at index 0
## was freed"), past the 6 s the drawing was once redrawn after.
func _parts_coming(start: Control) -> void:
	var store: ModelStore = _main.get("_store")
	var real: PartLibrary = _main.get("_library")
	var text: String = FileAccess.get_file_as_string("res://models/house.ldr")
	var name: String = "Coming House"
	text = text.replace("\r\n", "\n").strip_edges() + "\n0 // studio_start_probe %d\n" % Time.get_ticks_usec()
	var path: String = ModelStore.SAVE_DIR + name + ".ldr"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var slow := SlowLibrary.new()
	slow.real = real
	slow.parts = real.parts
	slow.colors = real.colors
	# Two of its parts on their way: every placement of them, the house's
	# walls and its roof, is missing until they come.
	var ids: Dictionary = {}
	for placement: LdrModel.Placement in LdrModel.parse(text, path.get_file()).flatten():
		ids[placement.part_id] = int(ids.get(placement.part_id, 0)) + 1
	var most: Array = ids.keys()
	most.sort_custom(func(a: String, b: String) -> bool: return int(ids[a]) > int(ids[b]))
	for id: String in most.slice(0, 2):
		slow.held[id] = true
	start.set("library", slow)
	var errors_before: int = _errors.count()
	start.call("open", store.list_saved())
	for _n: int in 60:
		await process_frame
	var state: Dictionary = start.call("page_state")
	var names: Array = state["names"]
	_check(not names.is_empty() and str(names[0]) == name,
		"(f) the new model is Continue's first (%s)" % ", ".join(PackedStringArray(names)))
	var shown_early: bool = _tile_texture(start) != null
	# Continue rebuilt while its parts are on their way, as the account's
	# list arriving does, then past the 6 s of the old redraw.
	start.call("set_models", store.list_saved())
	var waited: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - waited < 7500:
		await process_frame
		shown_early = shown_early or _tile_texture(start) != null
	var held: int = int((start.call("page_state") as Dictionary).get("held", -1))
	_check(not shown_early and held >= 1,
		"(f) with %s still coming its tile shows nothing yet, never the house with holes in it (shown: %s, held: %d)"
		% [", ".join(PackedStringArray(slow.held.keys())), shown_early, held])
	var came: int = Time.get_ticks_msec()
	slow.arrive()
	var whole_ms: int = -1
	while Time.get_ticks_msec() - came < 10000:
		await process_frame
		if int((start.call("page_state") as Dictionary).get("whole", -1)) >= 1 and _tile_texture(start) != null:
			whole_ms = Time.get_ticks_msec() - came
			break
	await _a_while(30)
	await _picture("studio_start_coming_%d.png" % int(root.get_visible_rect().size.x))
	_check(whole_ms >= 0, "(f) once they have come the tile shows the whole house, in %d ms" % whole_ms)
	var freed: PackedStringArray = []
	for line: String in _errors.since(errors_before):
		if line.contains("Lambda capture"):
			freed.append(line)
	_check(freed.is_empty(), "(f) no lambda held a freed tile (%d: %s)" % [freed.size(), " | ".join(freed)])
	start.set("library", real)
	DirAccess.remove_absolute(path)


## The picture Continue's first tile shows, or null.
func _tile_texture(start: Control) -> Texture2D:
	var tile: Control = (start.call("controls_by_name") as Dictionary).get("start_continue_0")
	if tile == null:
		return null
	var shown: TextureRect = tile.find_child("Shown", true, false) as TextureRect
	return shown.texture if shown != null else null


## The app's library with some parts not here yet, as the web build is before
## it has fetched them: not on disk, not in memory, until [method arrive].
class SlowLibrary extends PartLibrary:
	var real: PartLibrary
	var held: Dictionary = {}

	func _on_disk(hash_name: String) -> String:
		for id: String in held:
			var info: PartLibrary.PartInfo = real.parts.get(id)
			if info != null and info.mesh_hash == hash_name:
				return ""
		return real._on_disk(hash_name)

	func is_resident(part_id: String) -> bool:
		return not held.has(part_id) and real.is_resident(part_id)

	func want(_part_ids: Array, _first: bool = false) -> int:
		return 0

	func mesh_for(part_id: String) -> Lbm.PartMesh:
		return real.mesh_for(part_id)

	func arrive() -> void:
		var ids: Array = held.keys()
		held.clear()
		for id: String in ids:
			fetched.emit(id)


## What the engine says as an error, kept to be read.
class _Errors extends Logger:
	var lines: PackedStringArray = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String,
			rationale: String, _editor_notify: bool, _error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		_lock.lock()
		lines.append("%s %s (%s:%d, %s)" % [code, rationale, file, line, function])
		_lock.unlock()

	func since(from: int) -> PackedStringArray:
		_lock.lock()
		var said: PackedStringArray = lines.slice(from)
		_lock.unlock()
		return said

	func count() -> int:
		_lock.lock()
		var n: int = lines.size()
		_lock.unlock()
		return n


func _a_while(frames: int) -> void:
	for _n: int in frames:
		await process_frame


func _settle() -> void:
	for _n: int in 20:
		await process_frame
	await RenderingServer.frame_post_draw


func _picture(name: String) -> void:
	if _pictures.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_pictures)
	var image: Image = root.get_texture().get_image()
	if image != null and not image.is_empty():
		image.save_png(_pictures.path_join(name))
		print("     picture: ", _pictures.path_join(name))


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "the studio's first screen: every check passed")
	quit(1 if _failures else 0)
