## My collection, the parts list and their one Buy or export menu as a
## person sees them (uxfixJ, uxaudit5 item 6), in a window.
##
##   godot --path . --resolution 1440x900 --script src/dev/collection_look_probe.gd -- --pictures=DIR [--light] [--phone]
##
## The house on the baseplate (71 parts, as the audit walked it) and a
## collection of its own (no account: the panel works from what it is
## given): empty first, then three sets, a minifigure kept as
## {"set": "fig-NNNNNN", "fig": true} and a few loose lots. Set pictures come
## from a stand-in for the deployment's /library/set/N.webp that reads
## vendor/rebrickable/set_pictures (nothing asked of the network; a set with
## none shows the card's placeholder).
##
## Checks, after the pictures: What I own shows each set as a card with its
## picture's place and how many are owned, the minifigure as a figure's card,
## one field to add a set and one Bring in from… menu holding every import;
## the parts list and What do I need? draw the same table head (Short of only
## where it applies) and one Buy or export menu whose rows are the words File
## › Export uses (ShopMenu.WORDS); no row of What do I need? is a web link.
##
## Pictures (DIR): own_empty, own_sets, bring_in, need, need_menu, build,
## parts_list, parts_menu, file_export; each _dark or _light. Look at them.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = ""
var _tag: String = "dark"

## The lists every place writes (ShopMenu.WORDS' keys): the parts list's Buy or
## export, What do I need?'s and File › Export.
const SHARED_LISTS: Array[String] = ["csv", "bricklink", "rebrickable", "pickabrick"]


## The deployment's set pictures, read from the vendor's downloads.
class Stand extends ModelLibrary:
	func fetch(url: String, _most: int, _job: Working.Job = null,
			_headers := PackedStringArray()) -> Dictionary:
		var number: String = url.get_file().get_basename().trim_suffix(".page")
		var path: String = "res://vendor/rebrickable/%s_pictures/%s.jpg" % [
			"fig" if url.contains("/library/fig/") else "set", number]
		if FileAccess.file_exists(path):
			return {"code": 200, "bytes": FileAccess.get_file_as_bytes(path)}
		return {"code": 404, "bytes": PackedByteArray()}


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("%s_%s.png" % [name, _tag])
	image.save_png(path)
	print("    picture: %s" % path)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no rendering device — this probe needs a window")
		quit(1)
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var light: bool = args.has("--light")
	var phone: bool = args.has("--phone")
	if phone:
		Phone._on = 1
		Phone._wide = false
	for arg: String in args:
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
			DirAccess.make_dir_recursive_absolute(_out)
	_tag = ("light" if light else "dark") + ("_390" if phone else "")
	CollectionStore.where = OS.get_temp_dir().path_join("brickworks_collection_look_%d.json"
		% OS.get_process_id())
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	if phone and not OS.has_feature("web"):
		(_main.get("_phone") as Node).set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
	if light:
		BwTheme.set_dark(self, false)
	await _frames(20)
	var library: PartLibrary = _main.get("_library")
	var models: ModelStore = _main.get("_store")
	var shell: Shell = _main.get("_shell")
	var dialog: CollectionDialog = shell.collection
	dialog.set("pictures", Stand.new())
	_main.call("clear_model")
	await _frames(10)
	var placed: int = models.open("res://models/house.ldr")
	(_main.get("_bar") as ModelBar).opened.emit(placed)
	await _frames(30)
	_check("the house is on the baseplate (%d parts)" % placed, placed > 60)

	# Empty: what I own, first.
	dialog.open("own")
	await _frames(20)
	await _shot("own_empty")
	var named: Dictionary = dialog.controls_by_name()
	var bring: Control = named.get("collection_bring_in")
	_check("What I own has one field to add a set (collection_sets) and one Bring in from… menu",
		named.get("collection_sets") is LineEdit and bring is Button and bring.is_visible_in_tree())
	if bring is Button:
		(bring as Button).pressed.emit()
		await _frames(15)
		await _shot("bring_in")
		named = dialog.controls_by_name()
		var imports: Array = ["collection_rb_open", "collection_csv", "collection_xml", "collection_sets_photo"]
		var held: int = 0
		for one: String in imports:
			if named.get(one) is Button and (named[one] as Button).is_visible_in_tree():
				held += 1
		_check("...which holds every import: a Rebrickable account, its CSV, a BrickLink XML, a photo (%d of 4)"
			% held, held == imports.size())
		BwPopover.close_any()
		await _frames(10)

	# Three sets, a minifigure and loose parts.
	var world: BrickWorld = _main.get("_world")
	var stock: Inventory = Inventory.of(world, library, models.scenery)
	var mine := Collection.new()
	var lots: int = 0
	for lot: Inventory.Lot in stock.lots:
		if lot.count >= 2 and lots < 6:
			mine.parts.append({"part": lot.part_id, "colour": library.plain_code(lot.color_code),
				"qty": lot.count / 2})
			lots += 1
	mine.sets = [{"set": "6020-1", "qty": 1, "spares": false}, {"set": "10237-1", "qty": 2, "spares": false},
		{"set": "31120-1", "qty": 1, "spares": false},
		{"set": "fig-000001", "qty": 1, "fig": true, "name": "Toy Store Employee"}]
	dialog.store.collection = mine
	await dialog.store.refresh_pool()
	dialog.store.changed.emit()
	dialog.open("own")
	await _frames(60)
	await _shot("own_sets")
	var cards: Array = dialog.call("set_cards") if dialog.has_method("set_cards") else []
	_check("each set is a card (%d of 3 sets, 1 minifigure)" % cards.size(), cards.size() == 4)
	var pictured: int = 0
	var counted: bool = true
	for card: Control in cards:
		if card.find_child("Picture", true, false) != null:
			pictured += 1
		var entry: Dictionary = card.get_meta("entry", {})
		var owned: Label = card.find_child("Owned", true, false) as Label
		counted = counted and owned != null and owned.text.contains(str(int(entry.get("qty", 0))))
	_check("every card has its picture's place (%d) and says how many are owned" % pictured,
		pictured == cards.size() and counted and not cards.is_empty())
	var fig: Control = null
	for card: Control in cards:
		if Collection.is_fig(card.get_meta("entry", {})):
			fig = card
	var fig_shown: TextureRect = fig.find_child("Shown", true, false) as TextureRect if fig != null else null
	_check("the minifigure is shown as a figure, its own picture (/library/fig/N.webp)", fig != null
		and fig.has_meta("fig") and fig_shown != null and fig_shown.texture != null)
	# A card carries its picture, words and how many; Built, Missing parts…,
	# Build from it and Remove are its ••• menu's rows.
	var on_cards: int = 0
	for card: Control in cards:
		for button: Node in card.find_children("*", "Button", true, false):
			if (button as Button).is_visible_in_tree() and ((button as Button).text in ["Built", "Remove",
					"Build from it"] or (button as Button).text.ends_with("missing…")
					or (button as Button).text == "Missing parts…"):
				on_cards += 1
	var opens: Button = dialog.controls_by_name().get("collection_more_10237-1")
	_check("no card shows those four (%d shown), each set's ••• opens them" % on_cards,
		on_cards == 0 and opens != null and opens.is_visible_in_tree())
	if opens != null:
		opens.pressed.emit()
		await _frames(15)
		var rows: PackedStringArray = _menu_words()
		await _shot("card_menu")
		_check("...its rows: %s" % ", ".join(rows), rows.has("Built") and rows.has("Build from it")
			and rows.has("Remove") and rows.has("Missing parts…"))
		BwPopover.close_any()
		await _frames(10)

	# What do I need? and its menu.
	dialog._show("need")
	await _frames(30)
	await _shot("need")
	named = dialog.controls_by_name()
	var need_head: Control = named.get("collection_need_head")
	_check("What do I need? has the parts table's head, with Short of",
		need_head != null and _words(need_head).has("Short of"))
	var links: int = 0
	for node: Node in dialog._need_rows.find_children("*", "LinkButton", true, false):
		links += 1
	_check("no row of What do I need? is a web link (%d)" % links, links == 0)
	var need_menu: Button = named.get("collection_export")
	_check("What do I need? has one Buy or export menu", need_menu != null and need_menu.is_visible_in_tree())
	var need_rows: PackedStringArray = []
	if need_menu != null:
		need_menu.pressed.emit()
		await _frames(15)
		await _shot("need_menu")
		need_rows = _menu_words()
		BwPopover.close_any()
		await _frames(10)

	# What can I build? as ranked set cards.
	dialog._show("build")
	for _n: int in 1200:
		if dialog._sets_shown > 0 and not dialog._sets_busy:
			break
		await process_frame
	await _frames(40)
	await _shot("build")
	var build_cards: int = 0
	for child: Node in dialog._build_rows.find_children("*", "", true, false):
		if child.has_meta("ranked"):
			build_cards += 1
	_check("What can I build? lists the sets as ranked cards (%d)" % build_cards, build_cards > 0)
	dialog.close()
	await _frames(10)

	# The parts list: the same head and the same menu.
	var parts_list: InventoryPanel = _main.get("_inventory")
	_main.call("_toggle_parts")
	for _n: int in 300:
		if parts_list.visible and not parts_list.is_filling():
			break
		await process_frame
	await _frames(40)
	await _shot("parts_list")
	var list_named: Dictionary = parts_list.controls_by_name()
	var list_head: Control = list_named.get("parts_head")
	var not_short := func(word: String) -> bool: return word != "Short of"
	_check("the parts list has the same table head (%s), Short of named where a row is short"
		% ", ".join(_words(list_head) if list_head != null else []),
		list_head != null and need_head != null and _words(list_head).filter(not_short)
			== _words(need_head).filter(not_short))
	var tagged: int = 0
	var off_column: int = 0
	for row: Node in parts_list.find_children("*", "HBoxContainer", true, false):
		var cell: Label = row.get_node_or_null(^"Short") as Label
		if cell != null and not cell.text.is_empty():
			tagged += 1
		for label: Node in row.get_children():
			if label is Label and label != cell and ((label as Label).text.ends_with("not yours")
					or (label as Label).text.ends_with(" short")):
				off_column += 1
	_check("what is short is said in the Short of column, \"N short\" (%d rows), nowhere else (%d)"
		% [tagged, off_column], phone or (tagged > 0 and off_column == 0))
	var own_line: Control = list_named.get("parts_own")
	_check("the line over the table is one sentence and the act: \"%s\"" % (own_line.get("text") if own_line != null
		else ""), phone or (own_line != null and str(own_line.get("text")).begins_with("You're ")
		and not str(own_line.get("text")).contains("(")))
	var list_menu: Button = list_named.get("parts_export")
	var in_menu: bool = true
	for one: String in ["parts_csv", "parts_bricklink", "parts_rebrickable", "parts_pickabrick"]:
		in_menu = in_menu and list_named.get(one) is Button and (list_named[one] as Button).get_parent() is MenuRows
	_check("the parts list has one Buy or export menu, and no shop buttons of its own (each list a row of it)",
		list_menu != null and in_menu)
	# Number and Colour in their columns on every row, a row's tag ("3 not
	# yours") or none: each row's Colour starts where the head's does.
	var colour_x: float = -1.0
	var aligned: bool = list_head != null
	for label: Node in list_head.find_children("*", "Label", true, false) if list_head != null else []:
		if (label as Label).text == "Colour":
			colour_x = (label as Label).global_position.x
	var rows_seen: int = 0
	var least: float = INF
	var most: float = -INF
	for row: Node in parts_list.find_children("*", "HBoxContainer", true, false):
		if row.get_node_or_null(^"Name") == null or not (row as Control).is_visible_in_tree() or row == list_head:
			continue
		rows_seen += 1
		var shade: Control = row.get_child(row.get_node(^"Name").get_index() + 1)
		while shade != null and not shade is HBoxContainer and shade.get_index() + 1 < row.get_child_count():
			shade = row.get_child(shade.get_index() + 1)
		if shade != null:
			least = minf(least, shade.global_position.x)
			most = maxf(most, shade.global_position.x)
	# A phone's sheet has no head: its rows are a name over a note.
	if phone:
		_check("a phone's parts list has no head over its two-line rows", list_head == null or not list_head.visible)
	else:
		_check("every row's colour is under the head's Colour (%d rows, from %.0f to %.0f; the head's at %.0f)"
			% [rows_seen, least, most, colour_x], aligned and rows_seen > 5 and most - least < 1.0
			and absf(least - colour_x) <= 4.0)
	var list_rows: PackedStringArray = []
	if list_menu != null:
		list_menu.pressed.emit()
		await _frames(15)
		await _shot("parts_menu")
		list_rows = _menu_words()
		BwPopover.close_any()
		await _frames(10)
	var words: Array = []
	var shop: Variant = load("res://src/ui/shop_menu.gd") if ResourceLoader.exists("res://src/ui/shop_menu.gd") else null
	if shop is GDScript:
		words = ((shop as GDScript).get("WORDS") as Dictionary).values()
	var every: bool = not words.is_empty()
	for one: String in words:
		every = every and list_rows.has(one)
	_check("its rows are the one vocabulary: %s" % ", ".join(list_rows), every)
	# The four files every place writes, by the same names (docs-site/exports.md
	# "Buy the parts": File › Export has the same four, What do I need? the
	# same menu). The parts list's own Add to a BrickLink wanted list and Brick
	# Owl wishlist (buyparts, 12-10) are its alone: read from WORDS as a whole,
	# this check and File › Export's failed on every build since (reds21).
	var shared: Array = []
	if shop is GDScript:
		var by_key: Dictionary = (shop as GDScript).get("WORDS") as Dictionary
		for key: String in SHARED_LISTS:
			if by_key.has(key):
				shared.append(by_key[key])
	var shortfall: bool = shared.size() == SHARED_LISTS.size()
	for one: String in shared:
		shortfall = shortfall and need_rows.has(one)
	_check("What do I need?'s menu says the same words (%s)" % ", ".join(need_rows), shortfall)
	_main.call("_toggle_parts")
	await _frames(10)

	# File › Export, as its rows read.
	var file: MenuButton = shell.menu("File")
	var export_words := PackedStringArray()
	if file != null:
		var popup: PopupMenu = file.get_popup()
		file.show_popup()
		await _frames(10)
		var sub: PopupMenu = null
		for at: int in popup.item_count:
			if popup.get_item_text(at) == "Export":
				var sub_name: String = popup.get_item_submenu(at)
				sub = popup.get_node_or_null(sub_name) as PopupMenu
				if sub == null:
					sub = popup.get_item_submenu_node(at)
				var rect: Rect2i = Rect2i(popup.position + Vector2i(popup.size.x - 4, 260), Vector2i.ZERO)
				if sub != null:
					sub.popup(rect)
		await _frames(15)
		await _shot("file_export")
		if sub != null:
			for at: int in sub.item_count:
				export_words.append(sub.get_item_text(at))
			sub.hide()
		popup.hide()
	var file_has: bool = shared.size() == SHARED_LISTS.size()
	for one: String in shared:
		file_has = file_has and export_words.has(one)
	_check("File › Export says the same words: %s" % ", ".join(export_words), file_has)

	print("\ncollection_look_probe: %s" % ("passed" if _failures == 0 else "%d FAIL" % _failures))
	DirAccess.remove_absolute(CollectionStore.where)
	quit(0 if _failures == 0 else 1)


## The words of the menu open now (the popover's rows).
func _menu_words() -> PackedStringArray:
	var out := PackedStringArray()
	var open: BwPopover = BwPopover.current()
	if open == null:
		return out
	for row: Node in open.find_children("*", "Button", true, false):
		if (row as Button).is_visible_in_tree() and not (row as Button).text.is_empty():
			out.append((row as Button).text)
	return out


## The words of a table's head, in order.
func _words(head: Control) -> Array:
	var out: Array = []
	for label: Node in head.find_children("*", "Label", true, false):
		if not (label as Label).text.is_empty():
			out.append((label as Label).text)
	return out
