## What it costs and where to buy it, with the builder's own keys (buyparts,
## 12-10; beatall's AHEAD #4), in the app as a person has it:
##
##   godot --path . --resolution 1280x800 --script src/dev/buyparts_probe.gd -- --pictures=DIR
##   godot --headless --path . --script src/dev/buyparts_probe.gd -- --no-pictures
##   tools/probe.sh buyparts_probe --no-pictures        headless: every check, no pictures
##   tools/probe.sh buyparts_probe --pictures=@out      in a window, the pictures too
##   PROBE_SIZE=390x844 tools/probe.sh buyparts_probe --phone --pictures=@out
##
## Against the stand-in BrickLink (tools/web/shops_stand_in.mjs, started
## here on PORT, with the relay a browser asks), never the real shop, with the
## stand-in's own made-up keys, never anyone's. In the app (main.tscn),
## signed out, the 797-part corner shop open:
##   no keys: the parts list has no Price column, no cost and no Make it
##     cheaper; Settings › Shops says what keys would do and shows nothing
##     else; the colours carry no price;
##   the keys typed into Settings › Shops and Keep pressed: kept, the fields
##     cleared; Check asks one price and says it works;
##   cold: the parts list opened, every lot priced or marked (no sales, not
##     sold) in 60 s or less, a second's worth of calls at a time, the
##     stand-in never refusing one (429) or finding one badly signed; warm:
##     opened again, all of it in 10 s or less and no call made; through the
##     relay (as a browser asks), the same, cold;
##   each sub-model and step: the cost row pressed, its steps' costs adding
##     to the model's;
##   Make it cheaper: its lots offered with their savings, one swapped, the
##     model changed in one undo step and Undo putting it back;
##   the wanted list in one press: Add to a BrickLink wanted list copies
##     every lot BrickLink numbers and opens its upload page; the Brick Owl
##     wishlist file is the same XML; a sub-model's wanted list (the castle)
##     lists only its parts;
##   the colours: a part's colours marked $, $$ or $$$, and Hide colours with
##     no sales leaving out those none sold of;
##   the keys forgotten: no price anywhere again.
## Pictures (--pictures=DIR): the parts list with costs, the costs by
## sub-model and step, Make it cheaper, the priced colours, Settings › Shops
## and the wanted list's line, at 1280 x 800 (and with --phone at 390).
extends SceneTree

const SHOP := "res://models/corner_shop.ldr"
const CASTLE := "res://models/castle.ldr"
const PORT := 15871
## The stand-in's own made-up keys (tools/web/shops_stand_in.mjs KEYS).
const KEYS: Dictionary = {"consumer_key": "C0FFEE0000STANDIN0000000000000001",
	"consumer_secret": "5EC12E7000STANDIN0000000000000002", "token": "70CE40000STANDIN00000000000000003",
	"token_secret": "5EC12E7000STANDIN0000000000000004"}
const COLD_MOST_S := 60.0
const WARM_MOST_S := 10.0

var _failures: int = 0
var _checks: int = 0
var _main: Node = null
var _out: String = ""
var _phone: bool = false
var _stand_in: int = -1
var _origin: String = "http://127.0.0.1:%d" % PORT
var _times: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--phone":
			_phone = true
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	if _phone:
		var window: Vector2i = DisplayServer.window_get_size()
		Phone._on = 1
		Phone._wide = mini(window.x, window.y) >= int(Phone.NARROW)
		Input.emulate_touch_from_mouse = true
	# A port of each form's own, so a headless run, a window and a phone's can
	# run at once without one's stand-in counting the other's calls.
	var port: int = PORT + (2 if DisplayServer.get_name() != "headless" else 0) + (1 if _phone else 0)
	_origin = "http://127.0.0.1:%d" % port
	_stand_in = OS.create_process("node", [ProjectSettings.globalize_path("res://tools/web/shops_stand_in.mjs"),
		"--port=%d" % port, "--latency=250", "--relay"])
	if not await _stand_in_up():
		_check("the stand-in BrickLink came up on %d" % port, false)
		_finish()
		return
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	ShopPrices.forget_keys()
	ShellPrefs.put("hide_unsold_colours", false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ShopPrices.CACHE))
	ShopPrices.origin_for_checks = _origin
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	(_main.get("_store") as ModelStore).keeps = false
	ThemeChoice.choose("dark")
	var exports: Exports = _main.get("_exports") as Exports
	exports.folder = OS.get_user_data_dir().path_join("buyparts_probe")
	DirAccess.make_dir_recursive_absolute(exports.folder)
	await _open(SHOP)

	print("\nno keys: no price anywhere")
	var list: InventoryPanel = await _parts_list()
	var named: Dictionary = list.controls_by_name()
	_check("the parts list has no cost row and no Make it cheaper", not named.has("parts_cost")
		and not named.has("parts_cheaper"))
	_check("and no Price column", (named["parts_head"] as Node).get_node_or_null(^"PriceHead") == null)
	_check("but the one press to BrickLink and the Brick Owl list, for everyone",
		named.has("parts_bricklink_add") and named.has("parts_brickowl"))
	_hide(list)
	var settings: ControlsDialog = _main.get("_controls") as ControlsDialog
	settings.open_at("shops")
	await _frames(6)
	var shops: ShopSettings = settings.shops
	_check("Settings › Shops shows the keys' fields and no currency or Check without keys",
		shops.is_visible_in_tree() and not shops.currency.is_visible_in_tree() and not shops.check.is_visible_in_tree())
	await _shot("settings_shops_no_keys")

	print("\nthe keys kept from Settings › Shops")
	for name: String in KEYS:
		(shops.fields[name] as LineEdit).text = "  %s " % KEYS[name]
	(shops.fields["token_secret"] as LineEdit).text = "short"
	shops.keep.pressed.emit()
	_check("a key of the wrong shape is refused with words: \"%s\"" % shops.said.text,
		not ShopPrices.has_keys() and shops.said.text.contains("Token secret"))
	(shops.fields["token_secret"] as LineEdit).text = KEYS["token_secret"]
	shops.keep.pressed.emit()
	_check("kept, spaces trimmed", ShopPrices.has_keys() and ShopPrices.keys() == KEYS)
	_check("and the fields cleared", (shops.fields.values() as Array).all(func(f: LineEdit) -> bool:
		return f.text.is_empty()))
	_check("the secrets' fields hide what is typed", (shops.fields["consumer_secret"] as LineEdit).secret
		and (shops.fields["token_secret"] as LineEdit).secret)
	await _frames(4)
	_check("Currency and Check show with keys", shops.currency.is_visible_in_tree() and shops.check.is_visible_in_tree())
	shops.check.pressed.emit()
	await _until(func() -> bool: return not shops.check.disabled, 20.0)
	_check("Check asked one price: \"%s\"" % shops.said.text, shops.said.text.begins_with("They work")
		and not shops.said.text.contains("$0.00"))
	await _shot("settings_shops_kept")
	settings.visible = false
	await _frames(4)

	print("\ncold: the corner shop priced")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ShopPrices.CACHE))
	ShopPrices.of(self).set("_loaded", false)
	var before: Dictionary = await _stats()
	var began: int = Time.get_ticks_msec()
	list = await _parts_list()
	var priced: bool = await _until(func() -> bool: return _all_priced(list), COLD_MOST_S + 30.0)
	_times["cold_s"] = (Time.get_ticks_msec() - began) / 1000.0
	var after: Dictionary = await _stats()
	var result: Dictionary = list.get("_priced")
	_check("every lot priced or marked in %.1f s (60 s or less): %d priced, %d no sales, %d not sold" % [
		_times["cold_s"], int(result.get("priced", 0)), int(result.get("none", 0)), int(result.get("cannot", 0))],
		priced and float(_times["cold_s"]) <= COLD_MOST_S)
	_check("each row's Price says something", _rows_said(list))
	var calls: int = int(after["calls"]) - int(before["calls"])
	# One call a lot at most: two lots BrickLink numbers alike are asked once.
	_check("a call a lot at most (%d calls for %d lots), none refused (%d) or badly signed (%d), %d at most in a second" % [
		calls, int(result.get("priced", 0)) + int(result.get("none", 0)), int(after["refused"]) - int(before["refused"]),
		int(after["unsigned"]) - int(before["unsigned"]), int(after["most_in_a_second"])],
		calls > 0 and calls <= int(result.get("priced", 0)) + int(result.get("none", 0))
		and int(after["refused"]) == int(before["refused"])
		and int(after["unsigned"]) == int(before["unsigned"]) and int(after["most_in_a_second"]) <= ShopPrices.PER_SECOND)
	var row_words: String = (list.controls_by_name()["parts_cost"] as Button).text
	_check("the row says the total: \"%s\"" % row_words, row_words.contains(" at BrickLink"))
	await _shot("parts_list_priced")

	print("\nwarm: opened again")
	_hide(list)
	before = await _stats()
	began = Time.get_ticks_msec()
	list = await _parts_list()
	priced = await _until(func() -> bool: return _all_priced(list), WARM_MOST_S + 10.0)
	_times["warm_s"] = (Time.get_ticks_msec() - began) / 1000.0
	after = await _stats()
	_check("all of it in %.2f s (10 s or less), no call made (%d)" % [_times["warm_s"],
		int(after["calls"]) - int(before["calls"])], priced and float(_times["warm_s"]) <= WARM_MOST_S
		and int(after["calls"]) == int(before["calls"]))
	_check("the cache is this device's own file, holding no key",
		not FileAccess.get_file_as_string(ShopPrices.CACHE).contains(KEYS["consumer_secret"])
		and not FileAccess.get_file_as_string(ShopPrices.CACHE).contains(KEYS["token"]))

	print("\neach sub-model and step")
	(list.controls_by_name()["parts_cost"] as Button).pressed.emit()
	await _until(func() -> bool: return (list.get("_swap_note") as Label).text.begins_with("Each at"), 60.0)
	var total: float = float((list.get("_priced") as Dictionary)["total"])
	var steps: float = _sum_steps(list)
	_check("its steps add to the model's %s (%s)" % [ShopPrices.money(total), ShopPrices.money(steps)],
		steps > 0.0 and absf(steps - total) <= maxf(0.02, total * 0.01))
	await _shot("costs_by_step")
	(list.get("_swap_back") as Button).pressed.emit()
	await _frames(4)

	print("\nMake it cheaper")
	var undo_depth: int = (_main.get("_builder") as Builder).history_depth()
	var colours_before: Dictionary = _colours_of(_main.get("_world"))
	(list.controls_by_name()["parts_cheaper"] as Button).pressed.emit()
	await _until(func() -> bool: return not bool(list.get("_offering")) and bool(list.get("_listing_cheap")), 90.0)
	var cheap: Array = list.get("_cheap_lots")
	var offered: Array = cheap.filter(func(lot: RefCounted) -> bool: return bool(lot.call("offered")))
	_check("%d of the %d dearest lots offered a cheaper swap: \"%s\"" % [offered.size(), cheap.size(),
		(list.get("_heading") as Label).text], not offered.is_empty())
	var picked: Array = offered.filter(func(lot: RefCounted) -> bool: return bool(lot.get("picked")))
	_check("only close colours start picked", picked.all(func(lot: RefCounted) -> bool:
		return bool(lot.call("close")) and str(lot.get("into_part")).is_empty()))
	# In a builder's words: a close or a different colour, never "ΔE 15.7"
	# (the lead, 12-10), each row's lines as drawn.
	var drawn := PackedStringArray()
	for label: Node in (list.get("_swaps") as Control).find_children("*", "Label", true, false):
		drawn.append((label as Label).text)
	var cheap_swap: CheapSwap = list.get("_cheap")
	var colour_words: Array = offered.filter(func(lot: RefCounted) -> bool: return str(lot.get("into_part")).is_empty())
	_check("no row says ΔE, and each colour swap says close or different (%d rows; \"%s\")" % [drawn.size(),
		cheap_swap.into_words(offered[0]) if not offered.is_empty() else ""],
		not " ".join(drawn).contains("ΔE") and colour_words.all(func(lot: RefCounted) -> bool:
			var said: String = cheap_swap.into_words(lot)
			return said.ends_with("; a close colour") or said.ends_with("; a different colour")))
	await _shot("make_it_cheaper")
	if picked.is_empty() and not offered.is_empty():
		offered[0].set("picked", true)
	(list.controls_by_name()["parts_cheaper_now"] as Button).pressed.emit()
	await _until(func() -> bool: return not bool(list.get("_swapping")) and not bool(list.get("_filling")), 60.0)
	await _frames(10)
	var builder: Builder = _main.get("_builder") as Builder
	_check("one undo step (%d -> %d)" % [undo_depth, builder.history_depth()], builder.history_depth() == undo_depth + 1)
	var colours_after: Dictionary = _colours_of(_main.get("_world"))
	_check("the model changed", colours_after != colours_before)
	(_main.get("_shell") as Shell).run("undo")
	await _frames(20)
	_check("Undo puts it back as it was", _colours_of(_main.get("_world")) == colours_before)

	print("\nthe wanted list in one press")
	list = await _parts_list()
	await _until(func() -> bool: return _all_priced(list), 20.0)
	Outside.opened.clear()
	(list.controls_by_name()["parts_bricklink_add"] as Button).pressed.emit()
	await _frames(6)
	var note: String = (list.controls_by_name().get("parts_note", Label.new()) as Label).text
	# The model's lots as Export counts them (Exports.shop_list: Inventory.of).
	var stock: Inventory = Inventory.of(_main.get("_world"), list.library, (_main.get("_store") as ModelStore).scenery)
	var xml: Dictionary = ShopLists.bricklink_xml(stock, list.library, ShopLists.Wants.kept())
	_check("BrickLink's upload page opened (%s)" % str(Outside.opened), Outside.opened.has(Exports.BRICKLINK_UPLOAD))
	_check("the line says what was copied: \"%s\"" % note.left(120), note.begins_with("Copied %s" %
		Counted.of(int(xml["lots"]), "lot")))
	# Put on the clipboard (Xvfb's window reads none back: Exports.copied).
	_check("the wanted list went on the clipboard (%d characters)" % Exports.copied.length(),
		Exports.copied == str(xml["text"]))
	_check("the list is whole: %d lots, %d ITEMs, each with ITEMID, COLOR and MINQTY" % [int(xml["lots"]),
		str(xml["text"]).count("<ITEM>")], str(xml["text"]).count("<ITEM>") == int(xml["lots"])
		and str(xml["text"]).count("<COLOR>") == int(xml["lots"]) and str(xml["text"]).count("<MINQTY>") == int(xml["lots"])
		and int(xml["lots"]) + int(xml["left_out"]) == stock.lots.size())
	await _shot("wanted_list_copied")
	Outside.opened.clear()
	(list.controls_by_name()["parts_brickowl"] as Button).pressed.emit()
	await _frames(6)
	var owl_files: PackedStringArray = DirAccess.get_files_at(exports.folder)
	var owl: String = ""
	for file: String in owl_files:
		if file.ends_with("_brickowl.xml"):
			owl = FileAccess.get_file_as_string(exports.folder.path_join(file))
	_check("the Brick Owl wishlist file is the same XML (%s)" % ", ".join(owl_files), owl == str(xml["text"]))
	_check("and Brick Owl's wishlists opened", Outside.opened.has(Exports.BRICKOWL_WISHLISTS))
	_hide(list)

	print("\na sub-model's wanted list (the castle)")
	await _open(CASTLE)
	list = await _parts_list()
	await _until(func() -> bool: return _all_priced(list), COLD_MOST_S + 30.0)
	(list.controls_by_name()["parts_cost"] as Button).pressed.emit()
	await _until(func() -> bool: return (list.get("_swap_note") as Label).text.begins_with("Each at"), 60.0)
	named = list.controls_by_name()
	_check("each sub-model has its wanted list", named.has("parts_costs_list_0"))
	if named.has("parts_costs_list_0"):
		Outside.opened.clear()
		var whole: int = (list.get("_stock") as Inventory).lots.size()
		(named["parts_costs_list_0"] as Button).pressed.emit()
		await _frames(6)
		note = (list.controls_by_name().get("parts_note", Label.new()) as Label).text
		var lots: int = note.get_slice(" ", 1).to_int()
		_check("one press: copied %d lots of the castle's %d, and the upload page opened" % [lots, whole],
			lots > 0 and lots < whole and Outside.opened.has(Exports.BRICKLINK_UPLOAD))
	_hide(list)
	await _open(SHOP)

	print("\nthrough the relay, as a browser asks")
	ShopPrices.of(self).forget_prices()
	ShopPrices.relay_for_checks = _origin
	before = await _stats()
	began = Time.get_ticks_msec()
	list = await _parts_list()
	priced = await _until(func() -> bool: return _all_priced(list), COLD_MOST_S + 30.0)
	_times["relay_cold_s"] = (Time.get_ticks_msec() - began) / 1000.0
	after = await _stats()
	_check("priced through the relay in %.1f s, %d relayed requests, none refused" % [_times["relay_cold_s"],
		int(after["relayed"]) - int(before["relayed"])], priced and float(_times["relay_cold_s"]) <= COLD_MOST_S
		and int(after["relayed"]) > int(before["relayed"]) and int(after["refused"]) == int(before["refused"]))
	ShopPrices.relay_for_checks = ""
	_hide(list)

	print("\nthe colours")
	# As a person gets them at a desk: 3001 in hand from the parts' search, and
	# the panel's All colours, the picker grown in place (allcolours_probe's
	# way). On a phone, and wherever the panel has no room, the one picker on
	# its own over the window.
	var picker: ColourPicker = null
	var holder: PanelContainer = null
	var dock: PartsDock = _main.call("parts_dock") as PartsDock if not _phone else null
	var all_link: Button = null
	if dock != null:
		dock.search_for("3001")
		await _until(func() -> bool: return dock.answered_for == "3001" and not dock.searching(), 20.0)
		dock.take_first()
		await _frames(10)
		all_link = dock.controls_by_name().get("parts_all_colours") as Button
		if all_link != null:
			all_link.pressed.emit()
			await _frames(20)
			picker = dock.docked_picker()
	if picker == null:
		picker = ColourPicker.new()
		picker.library = _main.get("_library") as PartLibrary
		picker.part = "3001"
		picker.by_finger = _phone
		holder = PanelContainer.new()
		holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# In the app's own layer, its theme and all (HudFront, as a dialog is).
		(_main.get("_hud_front") as Node).add_child(holder)
		holder.add_child(picker)
		await _frames(4)
		picker.fill()
	_check("the picker shows 3001's colours first (%s)" % ("in the Parts panel" if holder == null else "on its own"),
		picker.part == "3001")
	await _until(func() -> bool: return _marks(picker).size() >= 3, 40.0)
	var marks: Array = _marks(picker)
	_check("the part's colours carry $, $$ and $$$ (%d marked: %s)" % [marks.size(), str(marks.slice(0, 8))],
		marks.has("$") and marks.has("$$") and marks.has("$$$"))
	# Its own colours in sight for the picture, as a person scrolls to them.
	var title: Control = picker.find_child("PartColoursTitle", true, false) as Control
	var scroller: Node = title.get_parent() if title != null else null
	while scroller != null and not scroller is ScrollContainer:
		scroller = scroller.get_parent()
	if scroller != null:
		(scroller as ScrollContainer).ensure_control_visible(title)
		await _frames(4)
		(scroller as ScrollContainer).scroll_vertical = int(title.get_global_rect().position.y
			- (scroller as Control).get_global_rect().position.y) + (scroller as ScrollContainer).scroll_vertical
	await _shot("colours_priced")
	var shown_before: int = _part_tiles(picker)
	ShellPrefs.put("hide_unsold_colours", true)
	picker.fill()
	await _frames(4)
	var unsold: int = _unsold(picker)
	_check("Hide colours with no sales leaves out those none sold of (%d -> %d)" % [shown_before, _part_tiles(picker)],
		_part_tiles(picker) < shown_before or unsold == 0)
	ShellPrefs.put("hide_unsold_colours", false)
	if holder != null:
		holder.queue_free()
	elif all_link != null:
		all_link.pressed.emit()
		(_main.get("_builder") as Builder).empty_hand()
	await _frames(6)

	print("\nthe keys forgotten")
	ShopPrices.forget_keys()
	list = await _parts_list()
	named = list.controls_by_name()
	_check("no price anywhere again", not named.has("parts_cost")
		and (named["parts_head"] as Node).get_node_or_null(^"PriceHead") == null)
	_hide(list)
	print("\n  times: %s" % JSON.stringify(_times))
	_finish()


# -- the parts list --------------------------------------------------------------------


func _parts_list() -> InventoryPanel:
	var list: InventoryPanel = _main.get("_inventory") as InventoryPanel
	if not list.is_showing():
		_main.call("_toggle_parts")
	await _until(func() -> bool: return list.visible and not list.is_filling(), 60.0)
	await _frames(4)
	return list


func _hide(list: InventoryPanel) -> void:
	if list.is_showing():
		list.hide_list()


func _all_priced(list: InventoryPanel) -> bool:
	var result: Dictionary = list.get("_priced")
	return not result.is_empty() and int(result["unpriced"]) == 0 and not bool(list.get("_pricing"))


## Every row's Price cell says a price, "no sales" or "not sold".
func _rows_said(list: InventoryPanel) -> bool:
	for pair: Array in list.get("_made"):
		var button: Button = pair[1]
		var cell: Label = button.get_child(0).get_node_or_null(^"Price") as Label
		if cell == null and button.has_meta("price_tag"):
			cell = button.get_meta("price_tag")
		if cell == null or cell.text.is_empty() or cell.text == "…":
			return false
	return true


func _sum_steps(list: InventoryPanel) -> float:
	var total: float = 0.0
	var in_steps: bool = false
	for child: Node in (list.get("_swaps") as Control).get_children():
		if child is Label:
			in_steps = (child as Label).text == "Steps"
			continue
		if in_steps and child is HBoxContainer:
			var price: Label = child.get_child(2) as Label
			total += float(price.text.replace("$", "").replace(",", ""))
	return total


func _colours_of(world: BrickWorld) -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		out[brick.id] = brick.color_code
	return out


# -- the colours -----------------------------------------------------------------------


func _marks(picker: ColourPicker) -> Array:
	var out: Array = []
	for tile: Node in picker.find_children("part_colour_*", "", true, false):
		var mark: String = str(tile.get("price_mark"))
		if not mark.is_empty():
			out.append(mark)
	return out


func _part_tiles(picker: ColourPicker) -> int:
	return picker.find_children("part_colour_*", "", true, false).size()


func _unsold(picker: ColourPicker) -> int:
	var count: int = 0
	for tile: Node in picker.find_children("part_colour_*", "", true, false):
		if str((tile as Control).tooltip_text).contains("no sales"):
			count += 1
	return count


# -- the stand-in ----------------------------------------------------------------------


func _stand_in_up() -> bool:
	for _n: int in 40:
		if not (await _stats()).is_empty():
			return true
		await create_timer(0.25).timeout
	return false


func _stats() -> Dictionary:
	var request := HTTPRequest.new()
	root.add_child(request)
	request.timeout = 3.0
	if request.request(_origin + "/stats") != OK:
		request.queue_free()
		return {}
	var got: Array = await request.request_completed
	request.queue_free()
	var read: Variant = JSON.parse_string((got[3] as PackedByteArray).get_string_from_utf8()) \
		if int(got[0]) == HTTPRequest.RESULT_SUCCESS else null
	return read if read is Dictionary else {}


# -- the rest --------------------------------------------------------------------------


func _open(path: String) -> void:
	var bar: ModelBar = _main.get("_bar") as ModelBar
	var placed: Variant = await bar.open_with_progress(path)
	if placed is int and int(placed) >= 0:
		bar.opened.emit(int(placed))
	await _frames(30)


func _until(done: Callable, seconds: float) -> bool:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if done.call():
			return true
		await process_frame
	return bool(done.call())


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(8)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("buyparts_%s_%s.png" % ["390" if _phone else "1280", name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _check(what: String, ok: bool) -> bool:
	_checks += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	if _stand_in > 0:
		OS.kill(_stand_in)
	ShopPrices.forget_keys()
	ShopPrices.origin_for_checks = ""
	print("\n%d checks, %d FAIL" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)
