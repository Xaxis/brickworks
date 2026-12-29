## phonechrome (docs/APP_UX12.md, unit 2): a phone's chrome gives the model
## the screen, measured by finger, as a person on a phone or a tablet does.
##
## 1. notices: the first visit's "Show the assistant" and the month's
##    challenge (a fake api/people.js, two days left, rules ticked) are one
##    row of chips that never cuts its words: one chip with a count, or each
##    said in full on two lines. The strip is 48 points or less, no chip's
##    words end in "…", every chip in the window; the count opens them, each
##    whole, and closes them again.
## 2. find: a part tapped, then More, Find a command and its row for "hide"
##    (the words typed): three taps, and the part hidden.
## 3. show all: "Show everything · 1 hidden" a chip over the model while it
##    is; with More open, a tap on it puts every part back and More away
##    (under More's sheet, by More's Edit tile and its Show everything row).
## 4. recent: the model saved, the window emptied, then More, Open, Open
##    recent and its first save: four taps, and the save open, every part of
##    it. More is a grid of features since bd58e69a0 (12-09): Open recent is
##    a row of the Open tile's sheet, Show everything one of Edit's.
## 5. house (phone only): 346-2 opened, out of its steps; a tap on its house
##    takes the house's 149 parts, and a finger held there (the ring, then
##    its More, 12-06) offers Edit inside, which goes in.
## 6. walls (tablet only): in Simple, a 2 x 4 from the tray tapped down four
##    times as tools/web walks it (a tap shows the ghost, a tap on it puts it
##    down): 4 of 4 go down, or the line over the model says why one did not.
## And at every step no control a finger presses under 44 points.
## --desktop: the notices at 1280 x 800 as they are drawn, for the picture
## beside pre261's; nothing of the phone's is checked there.
##
##   godot --path . --resolution 390x664 --script src/dev/phonechrome_probe.gd -- [--pictures=DIR] [--only=notices,find,show_all,recent,house]
##
##   PROBE_SIZE=820x1180 tools/probe.sh phonechrome -- --tablet
##   PROBE_SIZE=1280x800 tools/probe.sh phonechrome -- --desktop
## Exits 1 when a check fails, 0 when every one passes.
extends "res://src/dev/ux15_phone_probe.gd"

const TODAY := "2026-11-29"
const SET_FILE := "res://vendor/omr/files/346-2.mpd"
const SAVED := "Phonechrome probe house"

var _tablet: bool = false
var _desktop: bool = false
var _sections: PackedStringArray = []
var _passed: int = 0
var _failed: int = 0


## api/people.js as it answers the challenge's line: the month's challenge,
## its rules, nothing entered yet.
class ChallengeShared extends SharedModels:
	var challenge: Variant = null

	func _fetch(path: String, _method: int, _token: String, _body: String, _seconds: float = 90.0) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		if path.begins_with("/api/people?op=challenge_rules"):
			return _wire(200, {"ready": true, "challenge": challenge})
		if path.begins_with("/api/people?op=challenge_entry"):
			return _wire(200, {"entry": null})
		return _wire(404, {"error": "not here"})

	static func _wire(code: int, body: Dictionary) -> Dictionary:
		return {"code": code, "body": JSON.parse_string(JSON.stringify(body))}


func _initialize() -> void:
	_run_chrome.call_deferred()
	create_timer(1500.0).timeout.connect(func() -> void:
		print("phonechrome: cut off after 1500 s")
		quit(2))


func _run_chrome() -> void:
	if DisplayServer.get_name() == "headless":
		print("phonechrome_probe: needs a window")
		quit(1)
		return
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_out = "user://phonechrome"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--tablet":
			_tablet = true
		elif arg == "--desktop":
			_desktop = true
		elif arg.begins_with("--only="):
			_sections = arg.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	_on_phone = not _desktop
	if _on_phone:
		Phone._on = 1
		Phone._wide = _tablet
		Input.emulate_touch_from_mouse = true
	await process_frame
	var size: Vector2i = DisplayServer.window_get_size()
	print("phonechrome: a %d x %d window, %s" % [size.x, size.y,
		"the desktop's layout" if _desktop else "laid out for a tablet" if _tablet else "laid out for a phone"])
	if not await _up_chrome():
		quit(1)
		return
	_prefix = "tablet_" if _tablet else "desktop_" if _desktop else "phone_"
	if _wants_chrome("notices"):
		await _notices()
	if not _desktop:
		_store.keeps = false
		if _wants_chrome("find") or _wants_chrome("show_all"):
			await _find_and_show()
		if _wants_chrome("recent"):
			await _recent()
		if not _tablet and _wants_chrome("house"):
			await _house()
		if _tablet and _wants_chrome("walls"):
			await _walls()
	print("phonechrome done: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


var _prefix: String = ""


func _wants_chrome(section: String) -> bool:
	return _sections.is_empty() or _sections.has(section)


## The studio up with the challenge's fake and the first visit's offer.
func _up_chrome() -> bool:
	var fake := ChallengeShared.new()
	fake.challenge = {"id": 77, "title": "Microscale",
		"brief": "A whole place at the smallest scale.", "starts_on": "2026-11-01",
		"ends_on": "2026-12-01", "entries_until": null, "entering": true, "test": false,
		"page": "https://brickworks.diy/challenge?id=77",
		"rules": {"most_parts": 150, "set": null, "tested": true}, "rules_said": []}
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", fake)
	_main.set("challenge_today_for_probe", TODAY)
	# The line itself is what this checks: standing, as before its note.
	_main.set("challenge_line_stands", true)
	_main.set("offer_for_probe", true)
	root.add_child(_main)
	for _n: int in 2400:
		await process_frame
		if bool(_main.get("_built")):
			break
	if not bool(_main.get("_built")):
		print("phonechrome_probe: the app never came up")
		return false
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_phone = _main.get("_phone")
	if _on_phone and not _tablet:
		if _phone != null:
			_phone.set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
		await _frames(20)
	_camera = _main.get("_camera")
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_shell = _main.get("_shell")
	_store = _main.get("_store")
	_bin = _main.get("_bin")
	_bar = _main.get("_bar")
	var drawer: Variant = _main.get("_bin_dock")
	if drawer is SideDock and (drawer as SideDock).is_open() and _on_phone:
		(drawer as SideDock).set_open(false)
	await _frames(60)
	return true


# -- 1. the notices -----------------------------------------------------------------


func _notices() -> void:
	print("\nphonechrome 1: the notices")
	var line: Control = null
	for _n: int in 900:
		await process_frame
		var made: Variant = _main.get("_challenge_line")
		var offer: Variant = _main.get("_offer")
		if made is Control and (made as Control).visible and offer is Control and (offer as Control).visible:
			line = made
			break
	if not _ok("the offer and the challenge's line are both up", line != null):
		await _shot(_prefix + "notices")
		return
	# Until the line has said its rules (its first words are the title's).
	for _n: int in 300:
		await process_frame
		if str(line.call("page_state").get("text", "")).contains("days left"):
			break
	await _frames(20)
	await _shot(_prefix + "notices")
	if _desktop:
		var strip: Control = _main.get("_notices")
		print("phonechrome desktop: the strip %.0f units high, the line says \"%s\"" % [strip.size.y,
			line.call("page_state").get("text", "")])
		return
	var state: Dictionary = _main.call("chips_state")
	print("phonechrome chips: %s" % JSON.stringify(state))
	_ok("the strip is 48 points or less (%.1f)" % float(state.get("strip_points", 99.0)),
		float(state.get("strip_points", 99.0)) <= 48.0)
	await _chips_whole("as they first show")
	# A count: it opens them, each said whole, and closes them.
	var count: Variant = (_main.call("_page_controls") as Dictionary).get("notices_count")
	if count is Control:
		await _tap(_centre(count as Control))
		await _frames(10)
		await _shot(_prefix + "notices_open")
		var open: Dictionary = _main.call("chips_state")
		print("phonechrome chips opened: %s" % JSON.stringify(open))
		_ok("the count opens the notices (%d shown)" % (open.get("said", []) as Array).size(),
			bool(open.get("open")) and (open.get("said", []) as Array).size() >= 2)
		await _chips_whole("opened")
		await _tap(_centre(count as Control))
		await _frames(10)
		var closed: Dictionary = _main.call("chips_state")
		_ok("a second tap folds them (%.1f points)" % float(closed.get("strip_points", 99.0)),
			not bool(closed.get("open")) and float(closed.get("strip_points", 99.0)) <= 48.0)
	_small("notices")


## Every chip shown says its words whole: none ending in "…", none wider
## than it is drawn, each inside the window.
func _chips_whole(when: String) -> void:
	var state: Dictionary = _main.call("chips_state")
	var said: Array = state.get("said", [])
	var cut: Array = []
	for words: Variant in said:
		if str(words).strip_edges().ends_with("…"):
			cut.append(str(words))
	_ok("%s, no chip's words end in \"…\" (%s)" % [when, " | ".join(said).replace("\n", " / ")], cut.is_empty())
	# Laid out as they now are: a chip's lines changed this frame are sorted
	# into their boxes at its end.
	await _frames(2)
	var window: Rect2 = root.get_visible_rect()
	var out: Array = []
	var loose: Array = []
	# Each chip as [what is drawn, the button its words are in, its ×].
	var chips: Array = []
	var offer: Variant = _main.get("_offer")
	if offer is Control and (offer as Control).is_visible_in_tree():
		chips.append([offer, _main.get("_offer_show"), _main.get("_offer_close")])
	var line: Variant = _main.get("_challenge_line")
	if line is Control and (line as Control).is_visible_in_tree():
		chips.append([line, (line as Control).get("_toggle"), (line as Control).get("_hide")])
	var count: Variant = _main.get("_chips_count")
	if count is Button and (count as Button).is_visible_in_tree():
		chips.append([count, count, null])
	for pair: Array in chips:
		var chip: Control = pair[0]
		var button: Button = pair[1]
		# One bordered box round its words and its ×: the offer's border
		# was its words' button's, and its × sat outside it (the lead's look
		# at after2/390), while the challenge's line holds its × inside.
		var bordered: Control = _bordered(chip, button)
		var box: Rect2 = _drawn(bordered)
		var held: bool = bordered == button or box.grow(0.5).encloses(_drawn(button))
		if pair[2] is Control:
			held = held and box.grow(0.5).encloses(_drawn(pair[2] as Control))
		var boxes: int = (1 if bordered == chip else 0) + (1 if _has_border(button) else 0)
		if not held or (bordered == chip and boxes > 1):
			loose.append("%s: its border %s round %s%s" % [button.text.replace("\n", " / "), box,
				"its words" if bordered == button else "the chip", ", and its words in a box of their own"
				if boxes > 1 else ""])
		var rect: Rect2 = _drawn(chip)
		var wants: float = button.get_combined_minimum_size().x
		# The words' button inside its chip: one left as wide as its words
		# on one line, after they folded to two, ran under the chip's ×
		# ("Show the×", p390d's picture), and nothing was clipped.
		var words_rect: Rect2 = _drawn(button)
		print("phonechrome chip \"%s\": drawn at %s in a window of %s; its words %s wide for %s, at %s" % [
			button.text.replace("\n", " / "), rect, window, button.size.x, wants, words_rect])
		if not window.grow(0.5).encloses(rect) or wants > button.size.x + 0.5 \
				or not rect.grow(0.5).encloses(words_rect) \
				or button.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING and button.clip_text:
			out.append("%s %.0f wide for %.0f, at %s in %s" % [button.text.replace("\n", " / "), button.size.x,
				wants, words_rect, rect])
	_ok("%s, every chip drawn whole in the window%s" % [when, (": " + ", ".join(out)) if not out.is_empty() else ""],
		out.is_empty())
	_ok("%s, every chip one bordered box holding its words and its ×%s" % [when,
		(": " + ", ".join(loose)) if not loose.is_empty() else ""], loose.is_empty())


## Where [param control] is drawn in the window: the strip's layer and the
## canvas's own transform in.
func _drawn(control: Control) -> Rect2:
	var drawn: Transform2D = control.get_global_transform_with_canvas()
	return Rect2(drawn.origin, control.size * drawn.get_scale())


## What draws a chip's border: its own panel where that has one, else the
## button its words are in.
func _bordered(chip: Control, button: Button) -> Control:
	if chip is PanelContainer:
		var panel: StyleBoxFlat = chip.get_theme_stylebox("panel") as StyleBoxFlat
		if panel != null and panel.border_width_left > 0 and panel.border_color.a > 0.0:
			return chip
	return button


## Whether a button draws a border of its own.
func _has_border(button: Button) -> bool:
	if button.flat:
		return false
	var face: StyleBoxFlat = button.get_theme_stylebox("normal") as StyleBoxFlat
	return face != null and face.border_width_left > 0 and face.border_color.a > 0.0


# -- 2 and 3. Find a command, Show everything ----------------------------------------


func _find_and_show() -> void:
	print("\nphonechrome 2: Find a command \"hide\" by finger")
	await _close_all()
	_main.call("_open", "res://models/house.ldr")
	await _until_still(120)
	var brick: BrickWorld.Brick = _brick_near(_model_middle())
	if not _ok("a part on the screen to hide", brick != null):
		return
	await _quick_tap(_camera.unproject_position(brick.transform.origin))
	await _frames(10)
	if not _ok("a tap selects it (%d)" % _builder.selection.size(), not _builder.selection.is_empty()):
		return
	var taps: int = 0
	await _tap(_centre(_named_phone("phone_more")))
	taps += 1
	await _frames(15)
	await _shot(_prefix + "more")
	var tile: Control = _named_phone("phone_quick_palette")
	_more_rows(tile, _named_phone("phone_tile_open"))
	if not _ok("More has Find a command", tile != null):
		return
	await _tap(_centre(tile))
	taps += 1
	await _frames(15)
	var palette: Variant = _shell.get("palette")
	if palette == null:
		palette = _shell.get("_palette")
	if not _ok("Find a command opens, More put away (sheet \"%s\")" % _phone_sheet(),
			palette is Window and (palette as Window).visible and _phone_sheet().is_empty()):
		return
	await _type("hide")
	await _frames(10)
	await _shot(_prefix + "find_hide")
	var rows: Tree = (palette as Node).get("_list")
	var first: TreeItem = rows.get_root().get_first_child() if rows != null and rows.get_root() != null else null
	var lit: String = str((palette as Node).call("page_state").get("lit", ""))
	if not _ok("\"hide\" lists Hide first (%s)" % lit, first != null and lit == "hide"):
		return
	var area: Rect2 = rows.get_item_area_rect(first)
	var at: Vector2 = rows.get_global_transform() * area.get_center()
	at += Vector2((palette as Window).position)
	var had: int = _builder.selection.size()
	print("phonechrome Hide's row: tapped at %s, the box at %s size %s, %d selected" % [at,
		(palette as Window).position, (palette as Window).size, had])
	await _tap(at)
	taps += 1
	await _frames(20)
	var ran: Array = (palette as Node).get("recent")
	print("phonechrome after the tap: the box's last run \"%s\", %d selected" % [
		ran[0] if not ran.is_empty() else "", _builder.selection.size()])
	var hidden: int = _builder.lattice.unseen.size()
	_ok("hidden by finger in %d taps (%d hidden, the box %s)" % [taps, hidden,
		"gone" if not (palette as Window).visible else "still up"], taps <= 3 and hidden > 0)

	print("\nphonechrome 3: Show everything over the model")
	await _frames(10)
	var chip: Control = _named_phone("phone_show_all")
	_ok("\"%s\" over the model while a part is hidden" % (chip.get("text") if chip != null else ""),
		chip != null and chip.is_visible_in_tree())
	await _shot(_prefix + "show_all_chip")
	if chip == null:
		return
	_ok("the chip a fingertip (%.0f x %.0f points)" % [chip.size.x / _pt(), chip.size.y / _pt()],
		minf(chip.size.x, chip.size.y) / _pt() >= Phone.TARGET - 0.5)
	# More up over the model, and the chip pressed: every part back, More away.
	await _tap(_centre(_named_phone("phone_more")))
	await _frames(15)
	var more_up: String = _phone_sheet()
	chip = _named_phone("phone_show_all")
	if chip != null and _covered_by_sheet(chip):
		# Under the sheet, as More fills a phone: its own row, the Edit tile's
		# Show everything, is the way, and it puts More away as the chip does.
		print("phonechrome: the chip is under More (%s); Show everything by More's row" % more_up)
		var edit: Control = _named_phone("phone_tile_edit")
		if edit != null:
			await _scroll_to(edit)
			await _tap(_centre(edit))
			await _frames(15)
		var row: Control = _named_phone("phone_row_show_all")
		print("phonechrome: Edit %s, its Show everything row %s" % ["open" if edit != null else "not found",
			"found" if row != null else "not found"])
		if row != null:
			await _scroll_to(row)
			await _tap(_centre(row))
	elif chip != null:
		await _tap(_centre(chip))
	await _frames(20)
	await _shot(_prefix + "shown_all")
	_ok("with More up (%s), Show everything shows every part (%d hidden) and puts More away (\"%s\")" % [more_up,
		_builder.lattice.unseen.size(), _phone_sheet()],
		_builder.lattice.unseen.is_empty() and _phone_sheet().is_empty())
	_ok("and the chip goes (%s)" % ("gone" if _named_phone("phone_show_all") == null else "still up"),
		_named_phone("phone_show_all") == null)
	_small("show_all")


## [param control] brought into its sheet's sight, as a finger scrolls it.
func _scroll_to(control: Control) -> void:
	var up: Node = control.get_parent()
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up is ScrollContainer:
		(up as ScrollContainer).ensure_control_visible(control)
	await _frames(10)


## The part of the window [param control]'s scrolled list shows: a row
## scrolled out of it may still lie in the window, under the sheet's head.
func _scroll_rect(control: Control) -> Rect2:
	var up: Node = control.get_parent()
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	return (up as ScrollContainer).get_global_rect() if up is ScrollContainer else root.get_visible_rect()


## Whether an open sheet is drawn over [param control]'s middle.
func _covered_by_sheet(control: Control) -> bool:
	var named: Dictionary = _phone.call("controls_by_name")
	var at: Vector2 = control.get_global_rect().get_center()
	for key: String in named:
		if key.begins_with("phone_panel_"):
			var panel: Control = named[key]
			if panel != null and panel.is_visible_in_tree() and panel.get_global_rect().has_point(at):
				return true
	return false


## Find a command, and Open (whose sheet has Open recent), among More's first
## tiles, in sight as it opens.
func _more_rows(palette: Control, open: Control) -> void:
	var tiles: Array = []
	var named: Dictionary = _phone.call("controls_by_name")
	for key: String in named:
		if key.begins_with("phone_tile_"):
			tiles.append([(named[key] as Control).get_global_rect().position.y,
				(named[key] as Control).get_global_rect().position.x, key.trim_prefix("phone_tile_")])
	tiles.sort()
	var order: Array = tiles.map(func(t: Array) -> String: return str(t[2]))
	print("phonechrome More's first tiles: %s" % ", ".join(order))
	for pair: Array in [["Find a command", palette, "palette"], ["Open, where Open recent is", open, "open"]]:
		var control: Control = pair[1]
		_ok("%s among More's first four (at %d), in sight" % [pair[0], order.find(pair[2])],
			control != null and order.find(pair[2]) in [0, 1, 2, 3]
			and _scroll_rect(control).encloses(control.get_global_rect()))


# -- 4. Open recent ----------------------------------------------------------------


func _recent() -> void:
	print("\nphonechrome 4: the newest save from More")
	await _close_all()
	_main.call("_open", "res://models/house.ldr")
	await _until_still(120)
	await _laid()
	var parts: int = _model_parts()
	_store.keeps = true
	var saved: bool = _store.save_as(SAVED, true)
	_store.keeps = false
	_ok("the house saved as \"%s\" (%d parts)" % [SAVED, parts], saved)
	_main.call("clear_model")
	await _frames(30)
	var taps: int = 0
	await _tap(_centre(_named_phone("phone_more")))
	taps += 1
	await _frames(15)
	# More's grid (bd58e69a0): Open's tile, and Open recent a row of its sheet.
	var tile: Control = _named_phone("phone_tile_open")
	if not _ok("More has Open", tile != null):
		return
	# More was scrolled down to Edit in step 3: opened again, it starts at
	# its top, Open in sight where the finger goes.
	_ok("opened again, More starts at its top: Open in sight (%s in %s)" % [
		tile.get_global_rect(), _scroll_rect(tile)], _scroll_rect(tile).encloses(tile.get_global_rect()))
	await _tap(_centre(tile))
	taps += 1
	await _frames(15)
	var recent: Control = _named_phone("phone_row_recent")
	if not _ok("Open's sheet has Open recent, in sight", recent != null
			and _scroll_rect(recent).encloses(recent.get_global_rect())):
		return
	await _tap(_centre(recent))
	taps += 1
	await _frames(15)
	await _shot(_prefix + "recent")
	var row: Control = _named_phone("phone_row_recent_0")
	if not _ok("Open recent lists the save first (\"%s\")" % (row.get("text") if row != null else ""),
			row != null and str(row.get("text")).begins_with(SAVED)):
		return
	_small("recent")
	await _tap(_centre(row))
	taps += 1
	await _until_still(120)
	await _laid()
	await _shot(_prefix + "recent_opened")
	_ok("the newest save open from More in %d taps (\"%s\", %d parts of %d, sheet \"%s\")" % [taps,
		_store.title, _model_parts(), parts, _phone_sheet()],
		taps <= 4 and _store.title == SAVED and _model_parts() == parts and _phone_sheet().is_empty())


# -- 5. the house of 346-2 -----------------------------------------------------------


func _house() -> void:
	print("\nphonechrome 5: a hold on 346-2's house")
	await _close_all()
	_main.call("clear_model")
	await _frames(10)
	var text: String = FileAccess.get_file_as_string(SET_FILE)
	await _bar.open_text_with_progress(text, "346-2")
	await _until_still(240)
	await _laid()
	# Out of the steps, as Done in the steps' More takes a person: tried
	# until the model is whole (the steps may still be coming up).
	for _try: int in 4:
		if not _builder.at_a_step() and _control("steps_more") == null:
			break
		await _leave_steps()
		await _frames(60)
	var verbs: EditVerbs = _main.get("_verbs")
	var target: Vector2 = Vector2(-1, -1)
	for one: Dictionary in _main.call("_parts_to_click", 40):
		var unit: Variant = verbs.assemblies.unit_path_of(int(one["brick"]))
		if unit != null and str(unit).to_lower().contains("house"):
			target = one["at"]
			break
	if not _ok("a part of the house on the screen", target.x >= 0.0):
		return
	await _quick_tap(target)
	await _frames(10)
	var took: int = _builder.selection.size()
	await _shot(_prefix + "house_tapped")
	_ok("a tap takes the house (%d parts), out of the steps (at a step: %s)" % [took,
		_builder.at_a_step()], took >= 100 and not _builder.at_a_step())
	print("phonechrome house before the hold: over a panel %s (phone %s, shell %s), sheet \"%s\"" % [
		_main.call("_over_panel_at", target), _phone.call("covers", target),
		_shell.call("covers", target), _phone_sheet()])
	await _hold(target, 1.0)
	await _frames(10)
	await _shot(_prefix + "house_held")
	# A finger held on the model is the radial menu's (radialmenu, 12-06): its
	# More is the part's own sheet on a phone (Main._radial_more), where Edit
	# inside is, as the bar's More is.
	var ring: CanvasLayer = _main.get("_radial")
	if ring != null and bool(ring.call("is_open")):
		var more: Vector2 = ring.call("item_point", "more")
		_ok("a finger held there brings up the ring, More on it (%s)" % more, more.x >= 0.0)
		if more.x >= 0.0:
			await _quick_tap(more)
			await _frames(20)
	var inside: Control = _named_phone("phone_row_enter_assembly")
	if not _ok("a finger held there offers Edit inside (sheet \"%s\")" % _phone_sheet(),
			inside != null and inside.is_visible_in_tree()):
		print("phonechrome house: over a panel %s, laying %s, carrying %s, layer %s, mode %s" % [
			_main.call("_over_panel_at", target), _store.laying, _builder.is_carrying(),
			_main.get("_layer"), verbs.mode])
		return
	_small("house_held")
	await _tap(_centre(inside))
	await _frames(30)
	_ok("Edit inside goes in (editing \"%s\", sheet \"%s\")" % [verbs.assemblies.entered, _phone_sheet()],
		not verbs.assemblies.entered.is_empty() and _phone_sheet().is_empty())


# -- 6. the tablet's walls in Simple ---------------------------------------------------


func _walls() -> void:
	print("\nphonechrome 6: four walls in Simple")
	await _close_all()
	_main.call("clear_model")
	await _frames(10)
	_main.call("use_controls", &"simple")
	await _frames(40)
	var simple: Control = _main.get("_simple")
	var named: Dictionary = simple.call("controls_by_name") if simple != null else {}
	var tile: Control = named.get("simple_brick_3001")
	if not _ok("Simple's tray has the 2 x 4", tile != null):
		return
	var middle: Vector2 = _camera.unproject_position((_main.call("_built_bounds") as AABB).get_center())
	await _tap(_centre(tile))
	await _frames(10)
	var put: int = 0
	var said: Array = []
	for offset: Vector2 in [Vector2(0, 0), Vector2(90, 0), Vector2(-90, 0), Vector2(0, 60)]:
		var before: int = _world.brick_count()
		var spot: Vector2 = middle + offset * _pt()
		await _tap(spot)
		await _frames(10)
		if _world.brick_count() <= before:
			await _tap(spot)
			await _frames(15)
		# The ghost stood away from the finger (on a stud, or up on a wall
		# already down): tapped where it is drawn, as a person would.
		if _world.brick_count() <= before and bool(simple.call("ghost_waits")):
			var foot: Vector2 = simple.call("_ghost_foot")
			print("phonechrome walls: %s's ghost at %s, tapped there" % [offset, foot])
			await _tap(foot)
			await _frames(15)
		if _world.brick_count() > before:
			put += 1
		else:
			said.append("%s: \"%s\"" % [offset, str(simple.call("hint")) if simple.has_method("hint") else ""])
	await _shot(_prefix + "walls")
	_ok("4 of 4 walls go down, or why not is said (%d of 4%s)" % [put,
		("; " + ", ".join(said)) if not said.is_empty() else ""], put == 4)
	_main.call("use_controls", &"full")
	await _frames(20)


# -- what they share -------------------------------------------------------------------


func _named_phone(name: String) -> Control:
	var named: Dictionary = _phone.call("controls_by_name") if _phone != null else {}
	var found: Variant = named.get(name)
	if found == null:
		found = (_main.call("_page_controls") as Dictionary).get(name)
	return found as Control if found is Control and (found as Control).is_visible_in_tree() else null


## The model's parts, its baseplate not one (ModelStore.scenery, never saved).
func _model_parts() -> int:
	return _world.brick_count() - _store.scenery.size()


## Until a model being opened is all down (ModelStore.laying), 20 s at most.
func _laid() -> void:
	for _n: int in 1200:
		if not _store.laying:
			break
		await process_frame
	await _frames(10)


func _pt() -> float:
	return Phone.per_point(root)


func _small(where: String) -> void:
	var small: Array = _small_targets()
	_ok("%s: every control a fingertip (%s)" % [where, "all" if small.is_empty()
		else ", ".join(small.slice(0, 12))], small.is_empty())


func _ok(what: String, ok: bool) -> bool:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if ok:
		_passed += 1
	else:
		_failed += 1
	return ok
