## A colour says in how many sets the part in hand comes in it, and "rare in
## this colour" for three sets or fewer (APP_UX7 #21, rarity), where a person
## meets it now: the palette at the foot of the left panel's Parts tab (the
## parts browser, PartsDock) and the one colour picker its "All colours"
## opens (ColourPicker).
##
##   godot --path . --resolution 1400x900 --script src/dev/rarity_probe.gd [-- --shots=DIR]
##
## BrickMissing tells a person who lost a piece whether it can be replaced:
## a part and colour in three sets or fewer is rare. The bin's swatch said
## only "3001 comes in it", and PartLibrary counted sets per part, never per
## colour. The counts are Rebrickable's set inventories, beside the shards
## (tools/collection_data.py, colours_NN.json); tests/test_collection.py
## counts ten of them straight off Rebrickable's tables.
##
## It drove the old parts bin (its search, grid, swatches and long list),
## hidden since the studio's frame (studio2, menus2) put the parts browser
## in its place; now the browser and the picker, as a person does.
##
## Through the way in first, as a person comes: the sign-in screen up over
## the app (gate_for_probe), a throwaway account signed in with a password
## grant (as binrow_probe), the screen gone; the account deleted at the end.
## Needs .env (SUPABASE_URL, SUPABASE_SECRET_KEY). Then at 1400 x 900 and
## 1280 x 720, the window made each size in turn, each part typed in the
## browser's search and its tile clicked:
## - 3002, a 2 x 3 brick the file has in Bright Green in three sets: the
##   palette's Bright Green, rested on until its tooltip is up, reads "3002
##   comes in it, in 3 sets: rare in this colour"; every swatch of the
##   palette says its own count, rare exactly at three or fewer, and nothing
##   of sets where the file has none; and in All colours, "Brick 2 x 3 comes
##   in" lists its colours each with "N sets" under it, "rare" exactly at
##   three or fewer, and "Also made in" those no set has it in, with none;
## - 3001, the 2 x 4 brick: the palette's Red reads "3001 comes in it, in N
##   sets", N the colours file's, not rare, and every swatch its own count; in
##   All colours its Red, rested on, the same and "N sets" under it, every
##   colour listed its own count; any swatch there that speaks of 3001's sets
##   says the file's; and a colour the file has it in three sets or fewer
##   (fourteen today, Yellowish Green in one) has a swatch there saying "rare
##   in this colour", as every swatch of the bin's long list said its count.
##   On 12-09 none did: the picker's own list holds the part's first 24
##   colours by how much each colour is used (ColourPicker.PART_MOST), which
##   leaves out the colours a part is rare in, and its swatches by kind say no
##   part's sets;
## - 7049b, a 2 x 4 brick with axle bushes, which the catalogue's colour list
##   says was never made in Black: the palette's Black says it comes in it,
##   in the sets the file counts, never "never made"; in All colours Black is
##   among "7049b comes in" (where the bin drew its dot), "N sets" under it,
##   and that list holds exactly the colours the file has it in. The bin's
##   line under its palette, "A dot marks the 2 colours 7049b comes in", is
##   in neither: the panels carry no prose (12-06), and the picker's list is
##   what it counted, so that list is judged instead.
## And the three sentences in German, French and Spanish (Language.says),
## each count grouped as the language groups it. Pictures go to --shots=DIR,
## else user://rarity: each tooltip up over the palette or the picker.
extends SceneTree

const SIZES: Array[Vector2i] = [Vector2i(1400, 900), Vector2i(1280, 720)]
const PART := "3001"
const RED := 4
## A part the palette shows a colour it is rare in: 3001's rare colours are
## none of the palette's twenty.
const RARE_PART := "3002"
const BRIGHT_GREEN := 10
const ODD := "7049b"
const BLACK := 0
## BrickMissing's: three sets or fewer is rare. Written out, so the probe
## needs nothing of the code it checks.
const RARE_IN := 3
## The colours files, and their rule (tools/collection_data.py colour_shard_of).
const FILES := "res://assets/generated/sets/colours_%02d.json"
const FILE_COUNT := 64
## French's is a no-break space (Language.THOUSANDS says why, languages2).
const THOUSANDS: Dictionary = {"de": ".", "fr": " ", "es": "."}

var _failures: int = 0
var _main: Node
var _dock: PartsDock
var _builder: Builder
var _library: PartLibrary
var _out: String = "user://rarity"
var _email: String = ""
var _password: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_out = arg.trim_prefix("--shots=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_main = load("res://src/main.tscn").instantiate()
	# The sign-in screen over the app, as a person opening it meets it.
	_main.set("gate_for_probe", true)
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	if not await _way_in():
		await _finish()
		return
	await SignInHelper.put_away_first_screen(_main)
	# A throwaway's is a first visit: its welcome over the bare baseplate
	# (FirstWelcome), put away as its × does, as a person who came to look
	# at a part's colours would.
	for _n: int in 600:
		var welcome: RefCounted = _main.get("_welcome_shown")
		if welcome != null and bool(welcome.call("is_open")):
			welcome.call("put_away")
			print("    (the first visit's welcome put away, as its × does)")
			break
		await process_frame
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	_dock = _main.call("parts_dock")
	_builder = _main.get("_builder")
	_library = _main.get("_library")
	await _until(func() -> bool: return _library.search_ready(), 1800)
	await _settle()
	var counts: Dictionary = _counts(PART)
	var rare_counts: Dictionary = _counts(RARE_PART)
	var odd: Dictionary = _counts(ODD)
	var odd_info: PartLibrary.PartInfo = _library.parts.get(ODD)
	_check("the colours file has %s in %d colours, Red in %d sets, %d colours in %d or fewer; %s in Bright Green in %d; %s in Black in %d, which its colour list (%s) has not"
		% [PART, counts.size(), int(counts.get(RED, 0)), _rare_codes(counts).size(), RARE_IN, RARE_PART,
		int(rare_counts.get(BRIGHT_GREEN, 0)), ODD, int(odd.get(BLACK, 0)),
		str(odd_info.colors) if odd_info != null else "none"],
		int(counts.get(RED, 0)) > RARE_IN and not _rare_codes(counts).is_empty()
		and int(rare_counts.get(BRIGHT_GREEN, 0)) >= 1 and int(rare_counts.get(BRIGHT_GREEN, 0)) <= RARE_IN
		and int(odd.get(BLACK, 0)) > RARE_IN
		and odd_info != null and not odd_info.colors.has(BLACK))
	for size: Vector2i in SIZES:
		await _at(size, counts, rare_counts, odd)
	_in_languages(counts)
	await _finish()


## The sign-in screen up, a throwaway account signed in, the screen gone.
func _way_in() -> bool:
	var account: Account = _main.get("_account")
	var gate: Control = _main.get("_gate")
	for _n: int in 900:
		if account.state != Account.State.CHECKING:
			break
		await process_frame
	_check("no sign-in screen as it opens: the studio is anybody's", gate != null and not gate.visible)
	_email = SignInHelper.throwaway("rarity")
	var problem: String = await _sign_in(account, _email)
	for _n: int in 120:
		if gate == null or not gate.visible:
			break
		await process_frame
	_check("signed in as a throwaway account, and the screen goes: %s" % (problem
		if not problem.is_empty() else _email), problem.is_empty() and account.signed_in()
		and gate != null and not gate.visible)
	return account.signed_in()


## Signed in with a password grant on an account the admin key made: the
## token bucket, not a code's verify, which is 1 per 10 s for every agent.
func _sign_in(account: Account, email: String) -> String:
	_password = "Probe-%d-%d-Aa1" % [randi(), Time.get_ticks_usec()]
	var made: Dictionary = await SignInHelper.admin(root, HTTPClient.METHOD_POST,
		"/auth/v1/admin/users", JSON.stringify({"email": email, "password": _password,
			"email_confirm": true}))
	if int(made.get("code", 0)) != 200:
		return "the account was not made: %d" % int(made.get("code", 0))
	var reply: Dictionary = await account._fetch(account._url + "/auth/v1/token?grant_type=password",
		PackedStringArray(["content-type: application/json", "apikey: " + account._key]),
		HTTPClient.METHOD_POST, JSON.stringify({"email": email, "password": _password}))
	if int(reply.get("code", 0)) != 200 or not reply.get("body") is Dictionary:
		return "no session: %d" % int(reply.get("code", 0))
	account._keep(reply["body"])
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	return ""


## [param part]'s colour -> sets, read from its colours file here, as
## tools/collection_data.py wrote it.
func _counts(part: String) -> Dictionary:
	var h: int = 0
	for byte: int in part.to_lower().to_utf8_buffer():
		h = (h * 31 + byte) % 1000003
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILES % (h % FILE_COUNT)))
	var out: Dictionary = {}
	if raw is Dictionary and (raw as Dictionary).get("parts") is Dictionary:
		var row: Array = ((raw as Dictionary)["parts"] as Dictionary).get(part, [])
		for at: int in range(0, row.size() - 1, 2):
			out[int(row[at])] = int(row[at + 1])
	return out


## The colours [param counts] has in three sets or fewer, fewest first.
func _rare_codes(counts: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for code: int in counts:
		if int(counts[code]) > 0 and int(counts[code]) <= RARE_IN:
			out.append(code)
	out.sort_custom(func(a: int, b: int) -> bool:
		return int(counts[a]) < int(counts[b]) or (counts[a] == counts[b] and a < b))
	return out


## What a colour's tooltip should say of a part in [param sets] sets.
static func _said(part: String, sets: int, grouped: String = ",") -> String:
	if sets > RARE_IN:
		return "%s comes in it, in %s sets" % [part, _grouped(sets, grouped)]
	if sets == 1:
		return "%s comes in it, in 1 set: rare in this colour" % part
	return "%s comes in it, in %d sets: rare in this colour" % [part, sets]


## The line under a picker swatch's name for [param sets] sets.
static func _sets_line(sets: int) -> String:
	return "1 set" if sets == 1 else "%s sets" % _grouped(sets, ",")


static func _grouped(value: int, mark: String) -> String:
	var text: String = str(value)
	var out: String = ""
	for n: int in text.length():
		if n > 0 and (text.length() - n) % 3 == 0:
			out += mark
		out += text[n]
	return out


## A palette swatch's sets: a rubber colour reads its plain one's, as a tyre
## in Rubber Black is in the sets with a Black one (PartLibrary.sets_in_colour).
func _plain_sets(counts: Dictionary, code: int) -> int:
	var colour: PartLibrary.BrickColor = _library.color(code)
	return maxi(int(counts.get(code, 0)), int(counts.get(colour.plain_code, 0)) if colour != null else 0)


# -- each size ---------------------------------------------------------------


func _at(size: Vector2i, counts: Dictionary, rare_counts: Dictionary, odd: Dictionary) -> void:
	if root.size != size:
		root.size = size
		await _frames(40)
		await _settle()
	var tag: String = "%dx%d" % [size.x, size.y]
	print("")
	print("%s (a %s window, %s units)" % [tag, DisplayServer.window_get_size(), root.get_visible_rect().size])
	await _parts_tab(tag)

	# 1. 3002: a colour it is rare in, in the palette.
	_check("%s: %s typed in the parts browser and its tile clicked: in hand" % [tag, RARE_PART],
		await _hold(RARE_PART))
	var green: Control = await _palette_saying(BRIGHT_GREEN, RARE_PART)
	var tip: String = await _rest_on(green, "%s_%s_bright_green" % [tag, RARE_PART])
	var sets: int = int(rare_counts.get(BRIGHT_GREEN, 0))
	_check("%s: the palette's Bright Green, rested on: \"%s\"" % [tag, tip.replace("\n", " / ")],
		tip.split("\n").has(_said(RARE_PART, sets)) and tip.contains("rare in this colour"))
	_judge_palette(tag, RARE_PART, rare_counts, true)
	var picker: ColourPicker = await _all_colours(tag, RARE_PART)
	if picker != null:
		_judge_part_list(tag, picker, RARE_PART, rare_counts, true)
		await _shot("%s_%s_all_colours" % [tag, RARE_PART])
		await _put_away()

	# 2. 3001: Red's count in the palette and the picker, every count, and a
	# colour it is rare in.
	_check("%s: %s typed in the parts browser and its tile clicked: in hand" % [tag, PART], await _hold(PART))
	var red: Control = await _palette_saying(RED, PART)
	tip = await _rest_on(red, "%s_%s_red" % [tag, PART])
	_check("%s: the palette's Red, rested on: \"%s\"" % [tag, tip.replace("\n", " / ")],
		tip.split("\n").has(_said(PART, int(counts[RED]))) and not tip.contains("rare"))
	_judge_palette(tag, PART, counts, false)
	picker = await _all_colours(tag, PART)
	if picker != null:
		var tile: Control = picker.find_child("part_colour_%d" % RED, true, false) as Control
		tip = await _rest_on(tile, "%s_%s_red_all_colours" % [tag, PART])
		_check("%s: All colours' Red, rested on: \"%s\", \"%s\" under it" % [tag, tip.replace("\n", " / "),
			str(tile.get("sub")) if tile != null else ""], tile != null
			and tip.split("\n").has(_said(PART, int(counts[RED]))) and not tip.contains("rare")
			and str(tile.get("sub")) == _sets_line(int(counts[RED])) and not bool(tile.get("rare")))
		_judge_part_list(tag, picker, PART, counts, false)
		_judge_kinds(tag, picker, PART, counts)
		await _rare_in_picker(tag, picker, PART, counts)
		await _put_away()

	# 3. 7049b in Black: in sets, though its colour list says never.
	_check("%s: %s typed in the parts browser and its tile clicked: in hand" % [tag, ODD], await _hold(ODD))
	var black: Control = await _palette_saying(BLACK, ODD)
	tip = await _rest_on(black, "%s_%s_black" % [tag, ODD])
	_check("%s: the palette's Black for %s, rested on: \"%s\"" % [tag, ODD, tip.replace("\n", " / ")],
		tip.split("\n").has(_said(ODD, int(odd[BLACK]))) and not tip.contains("never"))
	picker = await _all_colours(tag, ODD)
	if picker != null:
		var flow: Node = picker.find_child("PartColours", true, false)
		var tile: Control = picker.find_child("part_colour_%d" % BLACK, true, false) as Control
		var listed: Array[int] = []
		for one: Node in flow.get_children() if flow != null else []:
			listed.append(int(one.get_meta("code", -1)))
		listed.sort()
		var wanted: Array[int] = []
		for code: int in odd:
			if int(odd[code]) > 0:
				wanted.append(code)
		wanted.sort()
		_check("%s: All colours' \"%s comes in\" holds the colours the file has it in, Black among them (%s; the file's %s)"
			% [tag, ODD, str(listed), str(wanted)], listed == wanted and tile != null and flow != null
			and flow.is_ancestor_of(tile))
		tip = await _rest_on(tile, "%s_%s_black_all_colours" % [tag, ODD])
		_check("%s: All colours' Black for %s, rested on: \"%s\", \"%s\" under it" % [tag, ODD,
			tip.replace("\n", " / "), str(tile.get("sub")) if tile != null else ""], tile != null
			and tip.split("\n").has(_said(ODD, int(odd[BLACK]))) and not tip.contains("never")
			and str(tile.get("sub")) == _sets_line(int(odd[BLACK])))
		await _put_away()


## The left panel on its Parts tab, the browser in sight: its tab pressed
## where another is up.
func _parts_tab(tag: String) -> void:
	if not _dock.is_visible_in_tree():
		var frame: Node = _main.get("_frame")
		var left: Node = frame.get("left") if frame != null else null
		var tab: Control = (left.call("controls_by_name") as Dictionary).get("panel_tab_parts") \
			if left != null else null
		if tab != null and tab.is_visible_in_tree():
			await _click_on(tab)
			await _settle()
	_check("%s: the parts browser is in sight in the left panel" % tag, _dock.is_visible_in_tree())


## [param part] typed in the browser's search and its tile clicked, as a
## person picks it: in hand after, and not before.
func _hold(part: String) -> bool:
	var before: String = _builder.held_part
	var search: LineEdit = _dock.controls_by_name().get("parts_search")
	search.text = part
	search.text_changed.emit(part)
	await _until(func() -> bool: return _dock.answered_for == part and not _dock.searching(), 900)
	await _frames(10)
	var tile: Control = _dock.controls_by_name().get("parts_tile_" + part)
	if tile == null:
		var shown: Array[String] = []
		for key: String in _dock.controls_by_name():
			if key.begins_with("parts_tile_") and shown.size() < 6:
				shown.append(key.trim_prefix("parts_tile_"))
		print("    no tile of %s in sight for \"%s\" (%s)" % [part, search.text, ", ".join(shown)])
		return false
	await _click_on(tile)
	await _until(func() -> bool: return _builder.held_part == part, 120)
	await _frames(10)
	return before != part and _builder.held_part == part


## The palette's swatch of [param code], once it speaks of [param part] (it
## is made again for the part in hand, its tips once its counts are read).
func _palette_saying(code: int, part: String) -> Control:
	var swatch: Control = null
	for _n: int in 300:
		swatch = _dock.controls_by_name().get("parts_hand_colour%d" % code)
		if swatch != null and swatch.tooltip_text.contains(part + " "):
			break
		await process_frame
	return swatch


## Every swatch of the palette says [param part]'s count in its colour, rare
## exactly at three or fewer (one at least, where [param rare_wanted]), and
## nothing of sets where the file has none.
func _judge_palette(tag: String, part: String, counts: Dictionary, rare_wanted: bool) -> void:
	var right: int = 0
	var rare_said: int = 0
	var total: int = 0
	var wrong: Array[String] = []
	var named: Dictionary = _dock.controls_by_name()
	for key: String in named:
		if not key.begins_with("parts_hand_colour"):
			continue
		total += 1
		var code: int = int(key.trim_prefix("parts_hand_colour"))
		var said: String = (named[key] as Control).tooltip_text
		var sets: int = _plain_sets(counts, code)
		var ok: bool = said.split("\n").has(_said(part, sets)) if sets > 0 \
			else not said.contains(" sets") and not said.contains(" set:")
		ok = ok and said.contains("rare in this colour") == (sets > 0 and sets <= RARE_IN)
		if ok:
			right += 1
			rare_said += 1 if sets > 0 and sets <= RARE_IN else 0
		elif wrong.size() < 4:
			wrong.append("%d: %s" % [code, said.replace("\n", " / ")])
	_check("%s: every swatch of the palette (%d) says %s's sets, rare in %d of them%s" % [tag, total, part,
		rare_said, "" if wrong.is_empty() else "; wrong: " + "; ".join(wrong)],
		total >= 10 and right == total and (rare_said > 0 or not rare_wanted))


## The palette's "All colours" clicked: the one picker, [param part]'s own
## colours first.
func _all_colours(tag: String, part: String) -> ColourPicker:
	var link: Control = _dock.controls_by_name().get("parts_all_colours")
	if link == null or not link.is_visible_in_tree():
		_check("%s: the palette's \"All colours\" is in sight" % tag, false)
		return null
	await _click_on(link)
	await _settle()
	var picker: ColourPicker = _main.get("_colour_picker")
	var title: Label = picker.find_child("PartColoursTitle", true, false) as Label \
		if picker != null and is_instance_valid(picker) else null
	var info: PartLibrary.PartInfo = _library.parts.get(part)
	# In a popover, or grown in place in the Parts panel's colours (splitpanel).
	var shown: bool = BwPopover.current() != null or (picker != null and _dock.docked_picker() == picker)
	var ok: bool = shown and picker != null and is_instance_valid(picker) \
		and picker.is_visible_in_tree() and title != null and info != null \
		and title.text == tr("%s comes in") % PartsBin.said_name(info)
	_check("%s: the palette's \"All colours\" opens the picker, \"%s\" first" % [tag,
		title.text if title != null else ""], ok)
	return picker if ok else null


## Every colour the picker lists as [param part]'s says its own count: under
## "comes in", "N sets" under its name, rare exactly at three or fewer (one at
## least, where [param rare_wanted]) and its tooltip the file's; under "Also
## made in", none of sets.
func _judge_part_list(tag: String, picker: ColourPicker, part: String, counts: Dictionary,
		rare_wanted: bool) -> void:
	var right: int = 0
	var rare_said: int = 0
	var total: int = 0
	var wrong: Array[String] = []
	for flow_name: String in ["PartColours", "PartColoursAlso"]:
		var flow: Node = picker.find_child(flow_name, true, false)
		for tile: Node in flow.get_children() if flow != null else []:
			total += 1
			var code: int = int(tile.get_meta("code", -1))
			var sets: int = int(counts.get(code, 0))
			var said: String = (tile as Control).tooltip_text
			var sub: String = str(tile.get("sub"))
			var rare: bool = bool(tile.get("rare"))
			var ok: bool = false
			if flow_name == "PartColours":
				ok = sets > 0 and said.split("\n").has(_said(part, sets)) and sub == _sets_line(sets) \
					and rare == (sets <= RARE_IN)
			else:
				ok = sets == 0 and sub.is_empty() and not rare and not said.contains(" sets") \
					and not said.contains(" set:")
			if ok:
				right += 1
				rare_said += 1 if rare else 0
			elif wrong.size() < 4:
				wrong.append("%d (%d in the file): \"%s\", \"%s\"%s" % [code, sets, said.replace("\n", " / "), sub,
					" rare" if rare else ""])
	_check("%s: All colours lists %d of %s's colours, each its own count, rare in %d%s" % [tag, total, part,
		rare_said, "" if wrong.is_empty() else "; wrong: " + "; ".join(wrong)],
		total > 0 and right == total and (rare_said > 0 or not rare_wanted))


## The picker's swatches by kind: any that speaks of [param part]'s sets says
## the file's count.
func _judge_kinds(tag: String, picker: ColourPicker, part: String, counts: Dictionary) -> void:
	var speak: int = 0
	var wrong: Array[String] = []
	var tiles: Array[Node] = picker.find_children("swatch_*", "", true, false)
	for tile: Node in tiles:
		var said: String = (tile as Control).tooltip_text
		if not said.contains("%s comes in it, in " % part):
			continue
		speak += 1
		var code: int = int(tile.get_meta("code", -1))
		var lines: PackedStringArray = said.split("\n")
		if not lines.has(_said(part, int(counts.get(code, 0)))) and not lines.has(_said(part, _plain_sets(counts, code))) \
				and wrong.size() < 4:
			wrong.append("%d: %s" % [code, said.replace("\n", " / ")])
	_check("%s: of All colours' %d swatches by kind, %d speak of %s's sets, each the file's count%s" % [tag,
		tiles.size(), speak, part, "" if wrong.is_empty() else "; wrong: " + "; ".join(wrong)],
		tiles.size() >= 60 and wrong.is_empty())


## A colour the file has [param part] in three sets or fewer says so in the
## picker: its swatch, among the part's colours or by its kind, rested on,
## "rare in this colour".
func _rare_in_picker(tag: String, picker: ColourPicker, part: String, counts: Dictionary) -> void:
	var rare: Array[int] = _rare_codes(counts)
	var saying: Control = null
	var sets: int = 0
	var seen: Array[String] = []
	for code: int in rare:
		for called: String in ["part_colour_%d" % code, "swatch_%d" % code]:
			var tile: Control = picker.find_child(called, true, false) as Control
			if tile == null:
				continue
			if seen.size() < 3:
				seen.append("%s in %d: \"%s\"" % [_library.color(code).name, int(counts[code]),
					tile.tooltip_text.replace("\n", " / ")])
			if saying == null and tile.tooltip_text.split("\n").has(_said(part, int(counts[code]))):
				saying = tile
				sets = int(counts[code])
	if saying == null:
		_check("%s: a colour %s is in %d sets or fewer says so in All colours: none of its %d does (%s)" % [tag,
			part, RARE_IN, rare.size(), "; ".join(seen) if not seen.is_empty() else "no swatch of any"], false)
		return
	var tip: String = await _rest_on(saying, "%s_%s_rare_all_colours" % [tag, part])
	_check("%s: All colours' %s, rested on: \"%s\"" % [tag, str(saying.name), tip.replace("\n", " / ")],
		tip.split("\n").has(_said(part, sets)) and tip.contains("rare in this colour"))


## The picker put away.
func _put_away() -> void:
	BwPopover.close_any()
	# The palette's colours grown in place (splitpanel): back as they were.
	var split: BwSplit = _dock.colours_split() if _dock != null else null
	if split != null:
		split.reset(false)
	await _settle()


## [param control] rested on until its tooltip is up, its words read off the
## tooltip and the window pictured; "" when none comes up.
func _rest_on(control: Control, picture: String) -> String:
	if control == null:
		return ""
	_into_view(control)
	await _frames(3)
	_move(root.get_visible_rect().size * Vector2(0.55, 0.62))
	await _frames(3)
	var at: Vector2 = control.get_global_rect().get_center()
	_move(at)
	await _frames(3)
	_move(at + Vector2(1, 0))
	var until: int = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < until:
		await process_frame
		for sub: Window in root.get_embedded_subwindows():
			if Tooltips.is_tooltip(sub) and sub.visible:
				await _frames(4)
				await _shot(picture)
				for label: Node in sub.get_children():
					if label is Label:
						return (label as Label).text
	var over: Control = root.gui_get_hovered_control()
	print("    no tooltip over %s: the pointer over %s" % [control.name, str(over.get_path()) if over != null
		else "nothing"])
	return ""


# -- in German, French and Spanish ---------------------------------------------


func _in_languages(counts: Dictionary) -> void:
	print("")
	print("in German, French and Spanish")
	var lines: Array[String] = [_said(PART, int(counts[RED])), _said(PART, 1), _said(PART, 2)]
	for code: String in ["de", "fr", "es"]:
		Language.apply(code)
		var said: Array[String] = []
		var ok: bool = true
		for line: String in lines:
			var drawn: String = Language.says(line)
			said.append(drawn)
			var count: String = _grouped(int(counts[RED]), THOUSANDS[code]) \
				if line == lines[0] else ""
			ok = ok and not drawn.is_empty() and drawn != line and drawn.begins_with(PART) \
				and (count.is_empty() or drawn.contains(count))
		_check("%s: %s" % [code, " | ".join(said)], ok)
	Language.apply("en")


# -- the window, as a person uses it ---------------------------------------------


## A click on [param control]'s middle; what the pointer was over said when
## it heard less than the press and the release.
func _click_on(control: Control) -> void:
	var heard: Array[int] = [0]
	var hear := func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			heard[0] += 1
	control.gui_input.connect(hear)
	await _click(control.get_global_rect().get_center())
	if is_instance_valid(control) and control.gui_input.is_connected(hear):
		control.gui_input.disconnect(hear)
	if heard[0] < 2:
		print("    %s heard %d of the click's 2, the pointer over %s" % [control.name, heard[0], _over])


## What the pointer was over as the last click went down, by its path.
var _over: String = ""


func _click(at: Vector2) -> void:
	var spot: Vector2 = root.get_final_transform() * at
	if OS.get_environment("XAUTHORITY").contains("xvfb-run"):
		Input.warp_mouse(spot)
	var motion := InputEventMouseMotion.new()
	motion.position = spot
	motion.global_position = spot
	Input.parse_input_event(motion)
	await _frames(3)
	var over: Control = root.gui_get_hovered_control()
	_over = str(over.get_path()) if over != null else "nothing"
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = spot.floor()
		event.global_position = spot.floor()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(4)


## The pointer moved, as an event and, on Xvfb, for real (tooltip_probe's
## _move says why).
func _move(at: Vector2) -> void:
	var spot: Vector2 = root.get_final_transform() * at
	if OS.get_environment("XAUTHORITY").contains("xvfb-run"):
		Input.warp_mouse(spot)
	var event := InputEventMouseMotion.new()
	event.position = spot
	event.global_position = spot
	Input.parse_input_event(event)


func _into_view(control: Control) -> void:
	var up: Node = control.get_parent()
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up != null:
		(up as ScrollContainer).ensure_control_visible(control)


func _settle() -> void:
	await _frames(20)
	await create_timer(SideDock.SLIDE_SECONDS + 0.1).timeout
	await _frames(10)


func _until(test: Callable, frames: int) -> void:
	for _n: int in frames:
		if test.call():
			return
		await process_frame


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	# No frame is drawn without a window, and frame_post_draw never comes.
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	if not _email.is_empty():
		var gone: int = await SignInHelper.delete_accounts(_email, root)
		print("    (removed %d throwaway account(s))" % gone)
	print("")
	if _failures == 0:
		print("rarity probe: each colour's tooltip says the part's sets in it, and rare in three or fewer")
	else:
		print("rarity probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
