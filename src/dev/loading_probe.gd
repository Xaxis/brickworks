## Everything that loads, one way (loadingux; the owner, 12-07: Welcome back
## and everywhere else that loads; docs/APP_DESIGN_SYSTEM.md "Loading"). With
## every loader held, each surface shows skeletons in its content's own shape
## and size and no word of loading; when the content lands nothing moves; a
## failure is one row with Retry that asks again; an empty answer one row.
##
##   godot --path . --resolution 1440x900 --script src/dev/loading_probe.gd
##   ... -- --pictures=DIR   its pictures, windowed: loading_<width>_<what>.png
##   PROBE_SIZE=390x844 a phone
##
## No network: HeldShared answers as api/people.js ?op=studio_start and
## api/share.js ?op=list do, HeldPictures as the gallery's pictures and its
## list, each only once let go. Four models are saved here first.
##
## (a) Welcome back, signed in, its answers held: the week's quick build,
##     what came back and the gallery's tiles stand as skeletons, a picture
##     on its way breathes in its frame, and no "Loading", "Looking" or
##     "Fetching" is shown anywhere on it.
## (b) The answers let go: the quick build's card, each came-back row and
##     each gallery tile the size its skeleton stood at, and the search and
##     the tick under them where they stood; the pictures let go, nothing
##     breathes.
## (c) The server away: one row with Retry in the quick build's place and in
##     what came back; Retry, the server back, brings them.
## (d) A search that finds nothing: one row saying so, with Clear the search,
##     which brings the gallery's tiles back.
## (e) The Library's gallery shelf held: its cards' skeletons, no "Looking…";
##     its cards land the skeletons' size; the gallery away: one row with
##     Retry, which brings the cards.
## (f) A part's tile waiting for its picture breathes with the skeletons'
##     own material: one look.
##
## Written against no class of the loading pattern's own (it finds bones by
## their group, the rows by their names), so it runs on a tree from before
## it too: there it fails, and its pictures are the "before".
##
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends SceneTree

const ID := "Pr0beLoad1"
const TOKEN := "probe.loading.token"
const BONES := &"bw_skeleton"
const PHOTOS: Array[String] = ["3001", "3039", "3062b", "3069b", "3700"]
## Words no place may show while its content comes.
const LOADING_WORDS: Array[String] = ["loading", "looking", "fetching", "bringing your models"]

var _failures: int = 0
var _main: Node
var _pictures: String = ""
var _width: int = 0


## The server's answers, each held until let go.
class HeldShared extends SharedModels:
	signal let_go
	var holding: bool = true
	var failing: bool = false
	var start: Dictionary = {}
	var gallery_answer: Dictionary = {}

	func studio_start(_token: String, _lang: String = "en", _links: PackedStringArray = PackedStringArray()) -> Dictionary:
		await _held()
		return {"code": 503, "body": {}} if failing else {"code": 200, "body": start.duplicate(true)}

	func gallery(words: String, _token: String = "") -> Dictionary:
		await _held()
		if failing:
			return {"code": 503, "body": {}}
		return {"code": 200, "body": {"models": []} if not words.is_empty() else gallery_answer.duplicate(true)}

	func comments(_id: String, _version: int = 0, _token: String = "") -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"comments": []}}

	func prompt_of(_template: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {}

	func _held() -> void:
		await (Engine.get_main_loop() as SceneTree).process_frame
		while holding:
			await let_go


## The pictures and the Library's gallery list, each held until let go.
class HeldPictures extends ModelLibrary:
	signal let_go
	var holding: bool = true
	var list_failing: bool = false
	var listing: Array = []

	func fetch(url: String, _most: int, _job: Working.Job = null, _headers := PackedStringArray()) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		while holding:
			await let_go
		if url.contains("/api/share?"):
			if list_failing:
				return {"code": 503, "bytes": PackedByteArray()}
			return {"code": 200, "bytes": JSON.stringify({"models": listing, "more": false}).to_utf8_buffer()}
		var n: int = absi(url.hash()) % PHOTOS.size()
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes("res://tests/fixtures/photos/%s.jpg" % PHOTOS[n])
		return {"code": 200 if not bytes.is_empty() else 404, "bytes": bytes}


func _initialize() -> void:
	_run()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	# Motion on whatever the display says (headless asks for it reduced):
	# the breath is what is checked.
	BwTheme.reduce_override = 0
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	# Named by the window's width (1440, 390): the app lays itself out in
	# units of its own, 1600 across at either.
	_width = DisplayServer.window_get_size().x if DisplayServer.get_name() != "headless" \
		else int(root.get_visible_rect().size.x)
	# The pointer away in a corner: a part's tooltip under it stood over the pictures.
	if DisplayServer.get_name() != "headless":
		DisplayServer.warp_mouse(Vector2i(2, 2))
	_save_models()
	var shared := _shared()
	var pictures := HeldPictures.new()
	pictures.listing = _listing()
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", shared)
	_main.set("start_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	account.email = "delivered+loading-app@resend.dev"
	account.user_id = "00000000-0000-4000-8000-00000010ad1a"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	var start: Control = null
	for _n: int in 600:
		await process_frame
		start = _main.get("_studio_start")
		if start != null and start.visible:
			break
	if start == null or not start.visible:
		_check(false, "(a) Welcome back opens for somebody signed in")
		_finish()
		return
	# Its pictures through the held fetcher, Continue's tiles made again
	# with it, as Main's own fetcher would be on a slow line. Made again from
	# nothing: since fec64f348 a tile showing the same file and picture is
	# kept (a look at the account no longer sets it breathing), and the
	# pictures Main's fetcher already answered are kept by their address
	# (_covers), so the held fetcher was never asked and (a) found 0 bones.
	start.set("pictures", pictures)
	((start.get_script() as GDScript).get("_covers") as Dictionary).clear()
	start.call("_clear", start.get("_continue"))
	start.call("_fill_continue")
	await _a_while(60)
	await _welcome(start, shared, pictures)
	await _library(pictures)
	_tiles()
	_finish()


# -- Welcome back -------------------------------------------------------------------

func _welcome(start: Control, shared: HeldShared, pictures: HeldPictures) -> void:
	var prompt_box: Control = start.get("_prompt_box")
	var came_list: Control = start.get("_came_list")
	var found_grid: Control = start.get("_found_grid")
	var search: Control = start.get("_search")
	var keep: Control = start.get("_keep")
	var continue_grid: Control = start.get("_continue")
	_check(_bones(prompt_box) > 0, "(a) the week's quick build stands as a skeleton while it is asked (%d bones)"
		% _bones(prompt_box))
	_check(_bones(came_list) > 0 and came_list.get_child_count() >= 1,
		"(a) what came back stands as skeleton rows (%d rows, %d bones)" % [came_list.get_child_count(), _bones(came_list)])
	_check(found_grid.get_child_count() == 6 and _bones(found_grid) >= 6,
		"(a) the gallery's six tiles stand as skeletons (%d tiles, %d bones)" % [found_grid.get_child_count(),
			_bones(found_grid)])
	_check(_bones(continue_grid) > 0, "(a) a Continue picture on its way breathes in its frame (%d bones)"
		% _bones(continue_grid))
	var said: Array = _loading_words(start)
	_check(said.is_empty(), "(a) no word of loading on it: %s" % (str(said) if not said.is_empty() else "none"))
	var before: Dictionary = _sizes(start)
	await _picture("loading_%d_held_dark.png" % _width)
	BwTheme.set_dark(self, false)
	await _a_while(4)
	await _picture("loading_%d_held_light.png" % _width)
	BwTheme.set_dark(self, true)
	# (b) The answers let go, the pictures still held.
	shared.holding = false
	shared.let_go.emit()
	for _n: int in 300:
		await process_frame
		if str(start.get("asked")) == "ok" and (start.get("found") as Array).size() > 0:
			break
	await _a_while(20)
	var after: Dictionary = _sizes(start)
	_check(str(start.get("asked")) == "ok" and (start.get("found") as Array).size() == 6,
		"(b) the answers landed: asked %s, %d gallery models" % [start.get("asked"), (start.get("found") as Array).size()])
	_same(before, after, "prompt", "(b) the week's card is the size its skeleton stood at")
	_same(before, after, "came_row", "(b) each came-back row is the size its skeleton stood at")
	_same(before, after, "came", "(b) what came back stands as tall as its skeleton")
	_same(before, after, "tile", "(b) each gallery tile is the size its skeleton stood at")
	_same(before, after, "search_y", "(b) the search under them did not move")
	_same(before, after, "keep_y", "(b) the tick at the foot did not move")
	_check(_bones(prompt_box) == 0 and _bones(came_list) == 0,
		"(b) nothing breathes where the answers landed (%d, %d bones)" % [_bones(prompt_box), _bones(came_list)])
	await _picture("loading_%d_landed_dark.png" % _width)
	pictures.holding = false
	pictures.let_go.emit()
	for _n: int in 600:
		await process_frame
		if _bones(start) == 0:
			break
	_check(_bones(start) == 0, "(b) the pictures let go, nothing on it breathes (%d bones)" % _bones(start))
	await _a_while(20)
	await _picture("loading_%d_pictured_dark.png" % _width)
	BwTheme.set_dark(self, false)
	await _a_while(4)
	await _picture("loading_%d_pictured_light.png" % _width)
	BwTheme.set_dark(self, true)

	# (c) The server away, then Retry with it back.
	shared.failing = true
	start.set("answer", {})
	start.set("asked", "")
	start.call("_ask")
	for _n: int in 120:
		await process_frame
		if str(start.get("asked")) == "away":
			break
	await _a_while(10)
	var errors: Array = _named(start, "StateError")
	var retries: Array = errors.map(func(row: Node) -> Node: return row.find_child("Retry", true, false)).filter(
		func(button: Node) -> bool: return button is Button)
	_check(errors.size() >= 2 and retries.size() == errors.size(),
		"(c) the server away: one row with Retry in each place it fed (%d rows, %d Retry)" % [errors.size(), retries.size()])
	_check(_bones(prompt_box) == 0 and _bones(came_list) == 0, "(c) no skeleton left breathing for good")
	await _picture("loading_%d_error_dark.png" % _width)
	shared.failing = false
	if not retries.is_empty():
		(retries[0] as Button).pressed.emit()
	for _n: int in 300:
		await process_frame
		if str(start.get("asked")) == "ok":
			break
	await _a_while(10)
	_check(str(start.get("asked")) == "ok" and prompt_box.find_child("StartPrompt", true, false) != null
		and _named(start, "StateError").is_empty(),
		"(c) Retry with the server back brings the week's build and what came back")

	# (d) A search that finds nothing.
	var field: LineEdit = search as LineEdit
	field.text = "zzqqxx"
	field.text_submitted.emit(field.text)
	for _n: int in 120:
		await process_frame
		if not _named(start, "StateEmpty").is_empty():
			break
	await _a_while(5)
	var empty: Array = _named(start.get("_found_said"), "StateEmpty")
	var clear: Button = (empty[0] as Node).find_child("Action", true, false) as Button if not empty.is_empty() else null
	_check(empty.size() == 1 and clear != null and clear.text == "Clear the search",
		"(d) a search that finds nothing: one row with Clear the search (%d rows)" % empty.size())
	await _picture("loading_%d_empty_dark.png" % _width)
	if clear != null:
		clear.pressed.emit()
	for _n: int in 120:
		await process_frame
		if (start.get("found") as Array).size() == 6:
			break
	_check((start.get("found") as Array).size() == 6 and _named(start, "StateEmpty").is_empty(),
		"(d) Clear the search brings the gallery's tiles back")
	start.call("close", "probe")
	await _a_while(5)


## Where the welcome's pieces stand and how big, to compare before and after.
func _sizes(start: Control) -> Dictionary:
	var prompt_box: Control = start.get("_prompt_box")
	var came_list: Control = start.get("_came_list")
	var found_grid: Control = start.get("_found_grid")
	var rows: Array = came_list.get_children().map(func(row: Control) -> float: return roundf(row.size.y))
	var tiles: Array = found_grid.get_children().map(func(tile: Control) -> Vector2: return tile.size.round())
	return {"prompt": (prompt_box.get_child(1) as Control).size.round() if prompt_box.get_child_count() > 1 else Vector2.ZERO,
		"came_row": rows[0] if not rows.is_empty() else -1.0, "came": roundf(came_list.size.y),
		"tile": tiles[0] if not tiles.is_empty() else Vector2.ZERO,
		"search_y": roundf((start.get("_search") as Control).global_position.y),
		"keep_y": roundf((start.get("_keep") as Control).global_position.y)}


func _same(before: Dictionary, after: Dictionary, key: String, what: String) -> void:
	var a: Variant = before.get(key)
	var b: Variant = after.get(key)
	var near: bool = (a is Vector2 and b is Vector2 and ((a as Vector2) - (b as Vector2)).length() <= 1.0) \
		or (a is float and b is float and absf(float(a) - float(b)) <= 1.0)
	_check(near and not (a is Vector2 and (a as Vector2) == Vector2.ZERO),
		"%s: %s then %s" % [what, str(a), str(b)])


# -- the Library --------------------------------------------------------------------

func _library(pictures: HeldPictures) -> void:
	var shell: Node = _main.get("_shell")
	var dialog: Control = shell.get("library_dialog")
	dialog.set("books", pictures)
	pictures.holding = true
	dialog.call("open", "community")
	await _a_while(30)
	var grid: Control = dialog.get("_grid")
	var status: Label = dialog.get("_status")
	_check(_bones(grid) > 0 and grid.get_child_count() > 0,
		"(e) the Library's cards stand as skeletons while its shelf is asked (%d cards, %d bones)"
			% [grid.get_child_count(), _bones(grid)])
	var said: Array = _loading_words(dialog)
	_check(said.is_empty() and not status.text.to_lower().contains("looking"),
		"(e) no word of loading on it: %s" % (str(said) if not said.is_empty() else "none"))
	var skeleton_card: Vector2 = (grid.get_child(0) as Control).size.round() if grid.get_child_count() > 0 \
		else Vector2.ZERO
	await _picture("loading_%d_library_held.png" % _width)
	pictures.holding = false
	pictures.let_go.emit()
	for _n: int in 300:
		await process_frame
		if _bones(grid) == 0 and grid.get_child_count() > 0:
			break
	await _a_while(10)
	var card: Vector2 = (grid.get_child(0) as Control).size.round() if grid.get_child_count() > 0 else Vector2.ZERO
	_check(card != Vector2.ZERO and (card - skeleton_card).length() <= 1.0,
		"(e) a card lands the size its skeleton stood at: %s then %s" % [skeleton_card, card])
	await _picture("loading_%d_library_landed.png" % _width)
	pictures.list_failing = true
	dialog.call("_fill")
	for _n: int in 120:
		await process_frame
		if not _named(dialog, "StateError").is_empty():
			break
	await _a_while(5)
	var errors: Array = _named(dialog, "StateError")
	var retry: Button = (errors[0] as Node).find_child("Retry", true, false) as Button if not errors.is_empty() else null
	_check(errors.size() == 1 and retry != null and retry.is_visible_in_tree(),
		"(e) the gallery away: one row with Retry where the cards were (%d rows)" % errors.size())
	await _picture("loading_%d_library_error.png" % _width)
	pictures.list_failing = false
	if retry != null:
		retry.pressed.emit()
	for _n: int in 300:
		await process_frame
		if _named(dialog, "StateError").is_empty() and grid.get_child_count() > 0 and _bones(grid) == 0:
			break
	_check(_named(dialog, "StateError").is_empty() and grid.get_child_count() == _listing().size(),
		"(e) Retry brings the cards (%d)" % grid.get_child_count())
	dialog.call("close")


# -- a part's tile --------------------------------------------------------------------

func _tiles() -> void:
	var tile_material: Material = ThumbTile._shimmer_material()
	# A bone made the pattern's way, where this tree has it.
	var bone_material: Material = null
	if ResourceLoader.exists("res://ui/components/bw_skeleton.gd"):
		var made: Control = (load("res://ui/components/bw_skeleton.gd") as GDScript).new()
		root.add_child(made)
		bone_material = made.material
		made.queue_free()
	_check(tile_material != null and tile_material == bone_material,
		"(f) a part's tile waiting for its picture breathes with the skeletons' own material (%s)"
			% ("the same" if tile_material == bone_material and tile_material != null else "another, or none"))


# -- what is set up -----------------------------------------------------------------

func _save_models() -> void:
	DirAccess.make_dir_recursive_absolute(ModelStore.SAVE_DIR)
	DirAccess.make_dir_recursive_absolute("user://thumbnails/")
	for file: String in DirAccess.get_files_at("user://thumbnails/"):
		DirAccess.remove_absolute("user://thumbnails/" + file)
	var names: Array[String] = ["Harbour Tug", "Castle Gate", "Red Racer", "Pinned Tower"]
	for n: int in names.size():
		var lines := PackedStringArray(["0 " + names[n], "0 Name: %s.ldr" % names[n], "0 Author: Probe Builder"])
		if n == 3:
			lines.append(ModelStore.SHARE_META + ID)
		for k: int in 3 + n:
			lines.append("1 %d %d 0 0 1 0 0 0 1 0 0 0 1 3001.dat" % [[4, 1, 2, 14][k % 4], (k - 2) * 80])
		var file: FileAccess = FileAccess.open(ModelStore.SAVE_DIR + names[n] + ".ldr", FileAccess.WRITE)
		file.store_string("\n".join(lines) + "\n")
		file.close()
		OS.delay_msec(1100)


func _shared() -> HeldShared:
	var shared := HeldShared.new()
	shared.start = {"ready": true, "prompt": {"id": 7, "title": "Tiny Lighthouse", "starts_on": "2026-11-23",
		"brief": "A lighthouse no taller than 12 bricks, with a light that turns.", "ends_on": "2026-11-29",
		"page": "/challenge?id=7", "start": "/app?copy=Pr0beTemp1", "entries": 14},
		"came": [
			{"kind": "comment", "model": ID, "name": "Pinned Tower", "line": "{who} commented on your model",
				"who": "Lia", "by": {"handle": "lia", "name": "Lia"}, "said": "This yellow brick wants a slope",
				"at": "2026-12-07T10:00:00Z", "new": true, "comment": 0, "pinned": false},
			{"kind": "photo", "model": ID, "name": "Pinned Tower", "line": "{who} posted a photo of their build",
				"who": "Sam", "by": {"handle": "sam", "name": "Sam"}, "said": "Built it with my daughter",
				"at": "2026-12-06T10:00:00Z", "new": false, "comment": 0, "pinned": false},
			{"kind": "remix", "model": ID, "name": "Pinned Tower", "line": "{who} remixed it as “Tall Tower”",
				"who": "Bo", "by": {"handle": "bo", "name": "Bo"}, "said": "", "at": "2026-12-05T10:00:00Z",
				"new": false, "comment": 0, "pinned": false}]}
	var models: Array = []
	var names: Array[String] = ["Gallery Tower", "Moon Base", "Steam Train", "Fire Station", "Mini Mech", "Bonsai"]
	for n: int in names.size():
		models.append({"id": "Pr0beGal0%d" % n, "name": names[n], "author": "Probe Maker", "parts": 20 + n * 7})
	shared.gallery_answer = {"models": models}
	return shared


## The Library's gallery shelf, as api/share.js ?op=list lists it.
func _listing() -> Array:
	var out: Array = []
	for n: int in 6:
		out.append({"id": "Pr0beLib0%d" % n, "name": "Shelf Model %d" % (n + 1), "author": "Probe Maker",
			"licence": "CC-BY-4.0", "parts": 40 + n})
	return out


# -- looking --------------------------------------------------------------------------

## How many bones on show under [param under].
func _bones(under: Node) -> int:
	var n: int = 0
	for bone: Node in get_nodes_in_group(BONES):
		if under != null and (under == bone or under.is_ancestor_of(bone)) and (bone as CanvasItem).is_visible_in_tree():
			n += 1
	return n


## The nodes named [param name] on show under [param under].
func _named(under: Node, name: String) -> Array:
	return under.find_children(name, "", true, false).filter(
		func(node: Node) -> bool: return node is CanvasItem and (node as CanvasItem).is_visible_in_tree())


## Every word of loading on show under [param under].
func _loading_words(under: Node) -> Array:
	var out: Array = []
	for label: Node in under.find_children("*", "Label", true, false):
		var text: String = (label as Label).text.to_lower()
		if not (label as Label).is_visible_in_tree():
			continue
		for word: String in LOADING_WORDS:
			if text.contains(word):
				out.append((label as Label).text)
				break
	return out


func _a_while(frames: int) -> void:
	for _n: int in frames:
		await process_frame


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
	print("%d FAILED" % _failures if _failures else "everything that loads, one way: every check passed")
	quit(1 if _failures else 0)
