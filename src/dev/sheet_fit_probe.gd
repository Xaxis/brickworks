## Is every desk panel a phone's sheet holds as narrow as the sheet?
## (designreds, 12-09: My collection's What I own stood 300 points past a 390
## phone, uxfixJ's pictures, the same on pre261.)
##
##   tools/probe.sh sheet_fit_probe -- --pictures=DIR
##   godot --path . --resolution 390x844 --script src/dev/sheet_fit_probe.gd -- --pictures=DIR
##
## Laid out as a phone's browser lays the studio out (minifig_phone_probe's
## way), with a collection of its own (a set, loose parts: no account, as
## collection_ui_probe gives it), each panel the app holds in a sheet on a
## phone (BwPanel) is opened as its command opens it: My collection on What I
## own and on What do I need?, then Render, the parts list, Settings, the
## figure builder, the part maker, Account, Share and the Library. On each,
## once settled, every control drawn in the sheet stands inside the sheet's
## face, edge to edge: none past its right or left edge by more than half a
## point (what scrolls sideways is its own row's, and is let be). And My
## collection keeps every control of What I own, its file buttons and the
## Rebrickable fields among them, a fingertip tall where they were.
## Pictures: DIR/<panel>.png and DIR/collection_<page>.png, and in light
## DIR/collection_own_light.png.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")
## Each panel's command, and what it is called here.
## The Library last: on pre261 its cards grew its sheet a frame at a time
## until the layout guard ended the run, and every panel after it went
## unjudged.
const PANELS: Array = [["render", "Render"], ["parts_list", "the parts list"],
	["settings", "Settings"], ["minifig", "the figure builder"], ["part_maker", "the part maker"],
	["account", "Account"], ["share", "Share"], ["library", "the Library"]]

var _main: Node
var _shell: Shell
var _pictures: String = "user://sheet_fit"
var _failures: int = 0
var _sheets: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("sheet_fit_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	CollectionStore.where = OS.get_temp_dir().path_join("brickworks_sheet_fit_%d.json" % OS.get_process_id())
	var size: Vector2i = DisplayServer.window_get_size()
	# As a phone's browser lays it out (sizes_probe).
	Phone._on = 1
	Phone._wide = float(mini(size.x, size.y)) >= Phone.NARROW
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	ShellPrefs.put("first_build", "skipped")
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	var factor: float = main_script.sized_factor(Room.across(), Room.down(), true,
		ShellPrefs.interface_size(), true)
	root.content_scale_factor = factor
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_start_decided", true)
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	var phone: Variant = _main.get("_phone")
	if phone is Node:
		(phone as Node).set("holds_scale", true)
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	root.content_scale_factor = factor
	await _frames(30)
	_shell = _main.get("_shell")
	print("sheet_fit: a %d x %d window laid out as a %s" % [size.x, size.y,
		"tablet" if Phone.wide() else "phone"])

	# My collection with something in it: the car's parts, half of each lot,
	# and a set, as collection_ui_probe gives it.
	var models: ModelStore = _main.get("_store")
	var placed: int = models.open("res://models/car.ldr")
	(_main.get("_bar") as ModelBar).opened.emit(placed)
	await _frames(30)
	var library: PartLibrary = _main.get("_library")
	var stock: Inventory = Inventory.of(_main.get("_world"), library, models.scenery)
	var mine := Collection.new()
	for lot: Inventory.Lot in stock.lots:
		if lot.count >= 2:
			mine.parts.append({"part": lot.part_id, "colour": library.plain_code(lot.color_code),
				"qty": lot.count / 2})
	mine.sets = [{"set": "6020-1", "qty": 1, "spares": false}]
	var dialog: CollectionDialog = _shell.collection
	dialog.store.collection = mine
	await dialog.store.refresh_pool()
	dialog.store.changed.emit()
	await _frames(10)

	print("\n  My collection")
	_shell.run("collection")
	await _frames(60)
	_check("My collection opens in a sheet", _sheet() != null)
	var tall: Array[String] = []
	# What can I build? too, once its sets are ranked: its row of Real sets,
	# Models, Find a set and the size ran off a 390 sheet and its summary was
	# cut mid-word (uxfixJ's pictures, the lead 12-09), and no page here
	# judged it.
	for page: String in ["own", "need", "build"]:
		dialog.call("_show", page)
		await _frames(40)
		if page == "build":
			for _n: int in 1200:
				if int(dialog.get("_sets_shown")) > 0 and not bool(dialog.get("_sets_busy")):
					break
				await process_frame
			_check("What can I build? ranked its sets (%d shown)" % int(dialog.get("_sets_shown")),
				int(dialog.get("_sets_shown")) > 0)
			await _frames(30)
		await _inside("My collection, %s" % page, "collection_" + page)
		if page == "own":
			for named: String in ["collection_csv", "collection_xml", "collection_save_csv", "collection_clear",
					"collection_rb_key", "collection_rb_go", "collection_loose_search", "collection_loose_add"]:
				var control: Control = dialog.controls_by_name().get(named) \
					if dialog.has_method("controls_by_name") else null
				if control != null and control.is_visible_in_tree() and control.size.y < Phone.TARGET - 0.5:
					tall.append("%s %.0f" % [named, control.size.y])
	_check("What I own's buttons and fields are a fingertip tall%s" % (
		"" if tall.is_empty() else ": not " + ", ".join(tall)), tall.is_empty())
	dialog.call("_show", "own")
	_shell.run("theme_light")
	await _frames(30)
	await _picture("collection_own_light")
	_shell.run("theme_dark")
	await _frames(10)
	dialog.hide()
	await _frames(20)

	for panel: Array in PANELS:
		print("\n  %s" % panel[1])
		if _shell.command(str(panel[0])) == null:
			print("    (no such command here)")
			continue
		_shell.run(str(panel[0]))
		await _frames(60)
		if _sheet() == null:
			print("    (it opens no sheet here)")
			continue
		await _inside(str(panel[1]), str(panel[0]))
		_close_sheets()
		await _frames(20)
	_check("panels judged in their sheets: %d" % _sheets, _sheets >= 6)
	print("sheet_fit: %s" % ("all passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## The phone's sheet that is up, or null.
func _sheet() -> BwSheet:
	for dialog: BwDialog in BwDialog.open_now():
		if dialog is BwSheet and dialog.is_shown():
			return dialog as BwSheet
	return null


func _close_sheets() -> void:
	for dialog: BwDialog in BwDialog.open_now():
		if dialog.is_shown():
			dialog.close(BwDialog.Result.DISMISSED)


## Every control drawn in the sheet up now inside its face, pictured.
func _inside(what: String, picture: String) -> void:
	var sheet: BwSheet = _sheet()
	if sheet == null:
		_check("%s is in a sheet" % what, false)
		return
	_sheets += 1
	var face: Control = sheet.get_node(^"%Panel")
	var bounds: Rect2 = face.get_global_rect().grow(0.5)
	var out: Array[String] = []
	var walk: Array[Node] = [sheet.body()]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		var scroll := node as ScrollContainer
		if scroll != null and scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			continue
		# Not into a window, nor a SubViewport: what is in one is drawn off the
		# sheet, in its own place (Render's line-art pass, 632 wide).
		for child: Node in node.get_children():
			if not child is Viewport:
				walk.append(child)
		var control := node as Control
		if control == null or not control.is_visible_in_tree() or control.size.x < 1.0:
			continue
		# As drawn: cut to whatever clips it on the way up (Render's crop
		# shades reach past its picture, which clips them).
		var at: Rect2 = control.get_global_rect()
		var up: Node = control.get_parent()
		while at.has_area() and up != null and up != sheet:
			if up is Control and (up as Control).clip_contents:
				at = at.intersection((up as Control).get_global_rect())
			up = up.get_parent()
		if not at.has_area():
			continue
		if at.position.x < bounds.position.x or at.end.x > bounds.end.x:
			out.append("%s%s %.0f to %.0f" % [control.get_class(),
				" “%s”" % (control as Button).text.left(18) if control is Button
				else " “%s”" % (control as Label).text.left(18) if control is Label else "",
				at.position.x, at.end.x])
	_check("%s: everything inside its sheet, %.0f to %.0f%s" % [what, bounds.position.x + 0.5,
		bounds.end.x - 0.5, "" if out.is_empty() else "; %d past it: %s" % [out.size(),
		"; ".join(out.slice(0, 6))]], out.is_empty())
	await _picture(picture)


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_pictures).path_join("%s.png" % name)
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame
