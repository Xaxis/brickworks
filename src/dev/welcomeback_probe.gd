## A builder signed in on a device that has none of their models is welcomed
## back, not as a first visit (uxaudit7 #8, uxfixN, 12-10). On pre261
## a7ba84b5e the pool account opening /app?start in a browser with nothing
## saved met "Welcome to Brickworks · Build your first model" over a bare
## plate: no name, none of the account's models, and Ctrl+O did nothing.
##
##   PROBE_SIZE=1440x900 tools/probe.sh welcomeback_probe -- --signed-in --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh welcomeback_probe -- --signed-in --light --pictures=DIR
##   godot --path . --resolution 1440x900 --script src/dev/welcomeback_probe.gd -- --signed-in --pictures=DIR
##
## No network: the deployment is a port nobody answers, and the session is
## one kept on this device (Account.where, a file of the probe's own), so the
## start lets the builder in at once as a returning one is, with the face the
## account panel kept for them (AccountPanel.KEPT). --signed-in is the app's
## own (Main._gate_wanted): the window reads the session kept, as a person's
## does, where a probe's otherwise starts signed out. FakeShared answers as
## api/share.js ?op=mine (two links of theirs) and ?op=fetch.
## (a) Signed in with nothing saved here and nothing kept with the account:
##     Welcome back (StudioStart), never the first visit's card (FirstWelcome).
## (b) By their name, with New model and Open… at its head, and Continue's
##     line that a model saved is there next time on any device, under no
##     Continue heading; the gallery's six in whole rows inside the card
##     (uxaudit8 #9: five in a row and the sixth alone under them).
## (c) Shared by you: the account's links, each a tile.
## (d) Open… opens File, Open.
## (e) A link of theirs pressed opens it as their own at its link (its
##     share_id, no remix credit), so Publish updates it.
##
## Pictures in --pictures=DIR. One PASS or FAIL line per check; it exits 1 on
## any FAIL.
extends "res://src/dev/studio_start_probe.gd"

const PERSON := "Ann Probe"
const MINE_ONE := "Pr0beMine1"
const MINE_TWO := "Pr0beMine2"
const MINE_THREE := "Pr0beMine3"

var _tag: String = ""


## SharedModels as api/share.js answers the account's own links: one with its
## pictures (has_thumb and has_image, its card's .webp and its page's .png),
## one published with none, and one that says it has both, none of whose
## addresses answers. Each names its page's .png whatever it has (links()),
## as the real answer does; has_thumb is in its row (PUBLIC), and the start
## asks no .webp a row does not say (picguess, card_picture).
class MineShared extends FakeShared:
	func mine(_token: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		var at: String = Deployment.api_base()
		return {"code": 200, "body": {"shared": [
			{"id": MINE_ONE, "name": "Harbour Crane", "parts": 212, "published": true, "has_image": true,
				"has_thumb": true, "image": "%s/m/%s.png" % [at, MINE_ONE], "updated_at": "2026-12-08T10:00:00Z"},
			{"id": MINE_TWO, "name": "Tiny Lighthouse", "parts": 64, "published": true, "has_image": false,
				"has_thumb": false, "image": "%s/m/%s.png" % [at, MINE_TWO], "updated_at": "2026-12-01T10:00:00Z"},
			{"id": MINE_THREE, "name": "Canal Barge", "parts": 120, "published": true, "has_image": true,
				"has_thumb": true, "image": "%s/m/%s.png" % [at, MINE_THREE], "updated_at": "2026-11-20T10:00:00Z"}]}}

	# A link of theirs as api/share.js ?op=fetch answers it, named as listed.
	func fetch(id: String, _version: int = 0) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"id": id, "name": "Harbour Crane" if id == MINE_ONE else "Tiny Lighthouse",
			"author": "Ann Probe", "licence": "CC-BY-4.0", "parts": 25, "model": model_text, "version": 1}}


## The pictures as the deployment serves them: Harbour Crane's card picture
## (a photograph from the fixtures), nothing for any other.
class MinePictures extends ModelLibrary:
	var asked: PackedStringArray = PackedStringArray()

	func fetch(url: String, _most: int, _job: Working.Job = null, _headers := PackedStringArray()) -> Dictionary:
		asked.append(url)
		await (Engine.get_main_loop() as SceneTree).process_frame
		if url.contains(MINE_ONE) and url.ends_with(".webp"):
			return {"code": 200, "bytes": FileAccess.get_file_as_bytes("res://tests/fixtures/photos/3001.jpg")}
		return {"code": 404, "bytes": PackedByteArray()}


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var light: bool = false
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		elif given == "--light":
			light = true
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	var touch: bool = mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if touch else 0
	_tag = "%d_%s" % [window.x, "light" if light else "dark"]
	print("welcomeback_probe: a %dx%d window, %s, %s" % [window.x, window.y,
		"a phone" if touch else "a desktop", "light" if light else "dark"])
	if DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR) and not DirAccess.get_files_at(ModelStore.SAVE_DIR).is_empty():
		_check(false, "a data folder with no saved model: run it through tools/probe.sh")
		_finish()
		return
	if not OS.get_cmdline_user_args().has("--signed-in"):
		_check(false, "run with -- --signed-in, so the window reads the session kept (its header)")
		_finish()
		return
	# A session kept on this device, and the face kept for it: a returning
	# builder on a computer that has none of their models.
	var user: String = "00000000-0000-4000-8000-0000000bacc1"
	Account.where = "user://welcomeback_probe/session.json"
	DirAccess.make_dir_recursive_absolute("user://welcomeback_probe")
	var file: FileAccess = FileAccess.open(Account.where, FileAccess.WRITE)
	file.store_string(JSON.stringify({"refresh_token": "probe-refresh", "email": "delivered+welcomeback@resend.dev",
		"user_id": user, "url": "http://127.0.0.1:9", "key": "probe-key"}))
	file.close()
	ShellPrefs.put(AccountPanel.KEPT, {"user_id": user, "person": {"name": PERSON, "handle": "ann-probe"}})
	var fake := MineShared.new()
	fake.model_text = _grid_text("Harbour Crane", 5, false)
	# The gallery's first page as it comes: six models (StudioStart.FOUND_MOST).
	var gallery: Array = []
	for n: int in 6:
		gallery.append({"id": GALLERY % n, "name": ["Foxglove Creek Covered Bridge", "Dustwater Trading Post",
			"Kingfisher Lock", "Weathervane Barn", "Snowgable Ski Chalet", "Herring Wharf"][n],
			"author": "BrickManBill", "parts": 500 + n * 61, "licence": "CC-BY-4.0"})
	fake.gallery_answer = {"models": gallery, "more": false}
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", fake)
	# The first screen is due as it is for a person (Main._start_wanted).
	_main.set("start_for_probe", true)
	root.add_child(_main)
	if light:
		for _n: int in 60:
			await process_frame
		(_main.get("_shell") as Shell).run("theme_light")
	var account: Account = _main.get("_account")
	var start: Control = null
	var welcome: RefCounted = null
	for _n: int in 900:
		await process_frame
		start = _main.get("_studio_start")
		welcome = _main.get("_welcome_shown")
		if (start != null and start.visible) or (welcome != null and bool(welcome.call("is_open"))):
			break
	await _a_while(30)
	await _settle()

	print("\n(a) signed in, nothing saved here or kept")
	_check(account.signed_in(), "signed in from the session kept here (%s)" % account.email)
	var first_visit: bool = welcome != null and bool(welcome.call("is_open"))
	_check(start != null and start.visible and not first_visit,
		"Welcome back is up, not the first visit's card (welcome back %s, first visit %s)"
		% [start != null and start.visible, first_visit])
	await _picture("%s_1_welcome_back.png" % _tag)
	if start == null or not start.visible:
		_finish()
		return

	print("\n(b) by name, New and Open")
	var title: String = str((start.get("_title") as Label).text)
	_check(title == "Welcome back, %s" % PERSON, "its title: \"%s\"" % title)
	var named: Dictionary = start.call("controls_by_name")
	_check(named.has("start_new") and named.has("start_open"),
		"New model and Open… at its head: %s" % [named.keys().filter(func(k: String) -> bool: return k.begins_with("start_"))])
	var said: String = _text_on(start)
	_check(said.contains("Nothing saved yet"), "Continue says a saved model is there next time")
	_check(not said.contains("Build your first model"), "...and no first visit's offer")
	# uxaudit8 #9: "Continue" headed that line over nothing, and the gallery's
	# six went five in a row and the sixth alone under them, cut by the
	# card's foot.
	var headed: Label = start.get("_continue_title")
	_check(headed != null and not headed.is_visible_in_tree(),
		"nothing to continue: no Continue heading over the line (%s)" % (headed.is_visible_in_tree() if headed != null else "none"))
	for _n: int in 300:
		await process_frame
		if int(start.call("page_state")["found"]) > 0:
			break
	await _settle()
	var grid: GridContainer = start.get("_found_grid")
	var card: Rect2 = (start.get("_card") as Control).get_global_rect()
	var tiles: Array = grid.get_children().filter(func(tile: Node) -> bool: return (tile as Control).is_visible_in_tree())
	var columns: int = grid.columns
	var inside: bool = tiles.all(func(tile: Control) -> bool:
		var at: Rect2 = tile.get_global_rect()
		return at.position.x >= card.position.x - 0.5 and at.end.x <= card.end.x + 0.5)
	_check(not tiles.is_empty() and (tiles.size() % columns == 0 or tiles.size() < columns) and inside,
		"the gallery's tiles fill whole rows inside the card: %d in sight of %d, %d to a row" % [tiles.size(),
			grid.get_child_count(), columns])
	await _picture("%s_1b_gallery_rows.png" % _tag)

	print("\n(c) Shared by you")
	# The token as a renewed session has it, then the account's links asked.
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	var served := MinePictures.new()
	start.set("pictures", served)
	await start.call("_ask_mine")
	# Each tile's picture landed, or its mark: at most 10 s.
	var shown: Array = []
	for _n: int in 600:
		await process_frame
		shown = _shared_pictures(start)
		if shown.size() == 3 and shown.all(func(rect: TextureRect) -> bool: return rect.texture != null):
			break
	await _a_while(10)
	await _settle()
	named = start.call("controls_by_name")
	said = _text_on(start)
	_check(said.contains("Shared by you") and named.has("start_shared_0") and named.has("start_shared_2"),
		"Shared by you lists the account's three links: %s" % said.contains("Harbour Crane"))
	var whole: bool = shown.size() == 3 and (shown[0] as TextureRect).texture != null \
		and not (shown[0] as TextureRect).has_meta("mark") and (shown[0] as TextureRect).texture.get_width() > 64
	_check(whole, "Harbour Crane's tile shows its picture, the card's as the gallery shows it (%s)"
		% (", ".join(served.asked.slice(0, 1)) if not served.asked.is_empty() else "none asked"))
	var marked: bool = shown.size() == 3 and (shown[1] as TextureRect).has_meta("mark") \
		and (shown[1] as TextureRect).texture != null
	_check(marked and not Array(served.asked).any(func(url: String) -> bool: return url.contains(MINE_TWO)),
		"Tiny Lighthouse, shared with no picture, wears the brick mark and asks for none")
	var fell: bool = shown.size() == 3 and (shown[2] as TextureRect).has_meta("mark") \
		and served.asked.has("%s/m/%s.png" % [Deployment.api_base(), MINE_THREE])
	_check(fell, "Canal Barge, whose card and page pictures do not come, tried both and wears the mark")
	_check(shown.size() == 3 and shown.all(func(rect: TextureRect) -> bool: return rect.texture != null),
		"no tile is an empty box")
	await _picture("%s_2_shared_by_you.png" % _tag)

	print("\n(d) Open…")
	var dialogs: int = BwDialog.open_now().size()
	await _press_now(named["start_open"])
	await _a_while(20)
	await _settle()
	_check(not start.visible and (BwDialog.open_now().size() > dialogs or _texts_shown().contains("Open")),
		"Open… puts Welcome back away and opens File, Open (%d dialogs)" % BwDialog.open_now().size())
	await _picture("%s_3_open.png" % _tag)
	for dialog: BwDialog in BwDialog.open_now():
		dialog.close(BwDialog.Result.DISMISSED)
	await _a_while(20)

	print("\n(e) a link of theirs opened as their own")
	start.call("open", [], false)
	await _a_while(20)
	start.call("_fill_mine")
	await _settle()
	named = start.call("controls_by_name")
	if named.has("start_shared_0"):
		await _press_now(named["start_shared_0"])
	var store: ModelStore = _main.get("_store")
	for _n: int in 900:
		await process_frame
		if store.share_id == MINE_ONE and not str(_main.get("_copy_made")).is_empty():
			break
	await _settle()
	_check(store.share_id == MINE_ONE and store.remixed_from.is_empty(),
		"it opens at its own link (%s), not as a remix (%s)" % [store.share_id, store.remixed_from])
	_check(store.title.begins_with("Harbour Crane"), "...named as it was shared: %s" % store.title)
	await _picture("%s_4_own_link_open.png" % _tag)
	_finish()


## The picture of each Shared by you tile, in order.
func _shared_pictures(start: Control) -> Array:
	var out: Array = []
	var named: Dictionary = start.call("controls_by_name")
	for n: int in 3:
		var tile: Control = named.get("start_shared_%d" % n)
		if tile != null:
			out.append(tile.find_child("Shown", true, false) as TextureRect)
	return out


## Every Label's and Button's words now shown under [param node].
func _text_on(node: Node) -> String:
	var out: PackedStringArray = []
	for one: Node in node.find_children("*", "Control", true, false):
		var control: Control = one
		if not control.is_visible_in_tree():
			continue
		if control is Label:
			out.append((control as Label).text)
		elif control is Button:
			out.append((control as Button).text)
	return "\n".join(out)


## Every Label's and Button's words now shown in the window.
func _texts_shown() -> String:
	return _text_on(root)


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "a builder signed in is welcomed back: every check passed")
	quit(1 if _failures else 0)
