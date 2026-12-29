## The small things uxaudit5 and keys4fix saw below the ten (polish6, 12-09),
## as a person meets them, in a window:
## - the sign-in screen says what an account is once, in one short paragraph,
##   and Email me a code is the filled primary (--signin);
## - the month's challenge is a command: Find a command finds it by
##   "challenge", and it opens the challenge's rules over the model;
## - Simple's line on the parts it leaves alone and the booklet's Undid are
##   each one short sentence;
## - a tablet's dock spreads its six buttons for the width, each with its word
##   (--tablet, a 1180 x 820 window);
## - an import of a file a tab already holds is "house 2", as a second new
##   model is "Untitled 2" (a file goes by its file's name, c360f340f);
## - a change to the picture to build over alone shows the tab's dot, as the
##   close question counts it;
## - Help › Search the parts says /, the key that does it.
## Pictures of each, dark then light, with --pictures=DIR.
##
##   godot --path . --resolution 1440x900 --script src/dev/polish6_probe.gd -- --pictures=DIR
##   godot --path . --resolution 1440x900 --script src/dev/polish6_probe.gd -- --signin --pictures=DIR
##   godot --path . --resolution 1180x820 --script src/dev/polish6_probe.gd -- --tablet --pictures=DIR
extends SceneTree

const TODAY := "2026-11-29"

var _main: Node
var _shell: Shell
var _bar: ModelBar
var _failures: int = 0
var _out: String = ""
var _tablet: bool = false
var _signin: bool = false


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
	_run.call_deferred()
	create_timer(900.0).timeout.connect(func() -> void:
		print("polish6: cut off after 900 s")
		quit(2))


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null and image.save_png(_out.path_join(name + ".png")) == OK:
		print("    picture: %s" % _out.path_join(name + ".png"))


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  polish6: needs a window (its pictures and its drawn faces are the point)")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--tablet":
			_tablet = true
		elif arg == "--signin":
			_signin = true
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	ShellPrefs.kept_by_a_check = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if _tablet:
		Phone._on = 1
		Phone._wide = true
		Input.emulate_touch_from_mouse = true
	var fake := ChallengeShared.new()
	fake.challenge = {"id": 77, "title": "Microscale",
		"brief": "A whole place at the smallest scale.", "starts_on": "2026-11-01",
		"ends_on": "2026-12-01", "entries_until": null, "entering": true, "test": false,
		"page": "https://brickworks.diy/challenge?id=77",
		"rules": {"most_parts": 150, "set": null, "tested": false}, "rules_said": []}
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", fake)
	_main.set("challenge_today_for_probe", TODAY)
	if _signin:
		_main.set("gate_for_probe", true)
	root.add_child(_main)
	for _n: int in 2400:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_shell = _main.get("_shell")
	_bar = _main.get("_bar")
	if _signin:
		await _sign_in_screen()
		_finish()
		return
	await SignInHelper.put_away_first_screen(_main)
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
	if not _tablet and _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var world: BrickWorld = _main.get("_world")
	if world.brick_count() <= 20:
		_main.call("_open", ProjectSettings.globalize_path("res://models/car.ldr"))
		for _n: int in 600:
			await process_frame
			if world.brick_count() > 20:
				break
	await _settle()
	if _tablet:
		for theme: String in ["dark", "light"]:
			ThemeChoice.choose(theme)
			await _settle()
			await _dock(theme)
		ThemeChoice.choose("system")
		_finish()
		return
	await _search_key()
	await _challenge()
	# A model of the person's own (the first visit's car is an example, and
	# Simple starts a sketch over an example nobody has touched).
	await _import("sports_car.ldr")
	_check("the sports car is open (%s, %d parts)" % [(_main.get("_store") as ModelStore).title,
		(_main.get("_world") as BrickWorld).brick_count()], (_main.get("_world") as BrickWorld).brick_count() > 20)
	await _simple_words()
	await _booklet_words()
	await _apart()
	await _dot()
	ThemeChoice.choose("system")
	_finish()


## res://models/[param file] opened as File › Import › LDraw model… opens one:
## the file dialog's choice handed to its picker (ModelFilePicker.take), in a
## tab of its own beside a model of somebody's. Waited for until the window's
## tabs have one more, or its one untouched tab holds it, and it is laid.
func _import(file: String) -> void:
	var before: Array = _main.call("tabs_state")["titles"]
	_bar.call("_import")
	await _frames(2)
	var picker: Node = _bar.get("_picker")
	for dialog: Node in picker.find_children("*", "FileDialog", true, false):
		(dialog as Window).hide()
	picker.call("take", FileAccess.get_file_as_bytes("res://models/" + file), file)
	for _n: int in 1200:
		await process_frame
		var now: Array = _main.call("tabs_state")["titles"]
		if int(_bar.get("opening")) == 0 and now != before \
				and (_main.get("_world") as BrickWorld).brick_count() > 20:
			break
	await _settle()


func _finish() -> void:
	print("\npolish6: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


# -- 1. the sign-in screen ------------------------------------------------------


func _sign_in_screen() -> void:
	print("\nthe sign-in screen")
	var account: Account = _main.get("_account")
	var gate: SignInGate = _main.get("_gate")
	if not _check("the app made a sign-in screen", gate != null and account != null):
		return
	while account.state == Account.State.CHECKING:
		await account.changed
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	# The door, as Account on the bar puts it up signed out (trystudio).
	(func() -> void: await account.ask_for("account")).call()
	await _settle()
	for theme: String in ["dark", "light"]:
		ThemeChoice.choose(theme)
		await _settle()
		var said: String = _text_on(gate)
		var times: int = said.count("is your account") + said.count("An account is your email")
		_check("%s: the screen says what an account is once (%d) in one short paragraph" % [theme, times],
			gate.visible and times == 1 and said.contains("Your email address is your account")
			and said.contains("Your models are saved on this device"))
		var send: Button = gate.controls_by_name().get("signin_send")
		var face: StyleBoxFlat = send.get_theme_stylebox(&"normal") as StyleBoxFlat if send != null else null
		var ground: Color = face.bg_color if face != null else Color.TRANSPARENT
		_check("%s: Email me a code is the filled primary (%s, its face %s)" % [theme,
			send.theme_type_variation if send != null else &"none", ground.to_html()],
			send != null and send.theme_type_variation == &"PrimaryButton" and ground.a > 0.9
			and ground.is_equal_approx(BwTokens.colour("accent", theme == "dark")))
		# The card a dialog's face in the theme of the moment, never drawn by
		# hand: dark in light before (polish6 slice 2).
		var card: PanelContainer = gate.get("_card")
		var card_face: StyleBoxFlat = card.get_theme_stylebox(&"panel") as StyleBoxFlat if card != null else null
		var card_ground: Color = card_face.bg_color if card_face != null else Color.TRANSPARENT
		var field: LineEdit = gate.controls_by_name().get("signin_email")
		var field_face: StyleBoxFlat = field.get_theme_stylebox(&"normal") as StyleBoxFlat if field != null else null
		_check("%s: the card is the theme's Dialog (%s, its ground %s), its field the theme's (%s)" % [theme,
			card.theme_type_variation if card != null else &"none", card_ground.to_html(),
			field_face.bg_color.to_html() if field_face != null else "none"],
			card != null and card.theme_type_variation == &"Dialog"
			and card_ground.is_equal_approx(BwTokens.colour("panel", theme == "dark"))
			and (card_ground.get_luminance() > 0.8) == (theme == "light"))
		var logo: TextureRect = gate.get("_logo")
		_check("%s: its mark is the Brickworks cube (%s)" % [theme, logo.texture.resource_path if logo != null
			and logo.texture != null else "none"], logo != null and logo.texture != null and logo.is_visible_in_tree())
		await _shot("signin_%s" % theme)
	ThemeChoice.choose("system")


func _text_on(node: Node) -> String:
	var out: String = ""
	if node is Label and (node as Label).is_visible_in_tree():
		out += (node as Label).text + "\n"
	elif node is Button and (node as Button).is_visible_in_tree():
		out += (node as Button).text + "\n"
	for child: Node in node.get_children():
		out += _text_on(child)
	return out


# -- 7. Help › Search the parts says its key --------------------------------------


func _search_key() -> void:
	print("\nHelp › Search the parts")
	var key: String = _shell.key_words("search_parts")
	_check("Search the parts says the key that does it: \"%s\" (the keys' own search: %s)" % [key,
		Keymap.listed("search")], key == "/" and Keymap.key_of("search") == KEY_SLASH)
	# Its row in Help, as the menu draws it.
	var help: PopupMenu = null
	var row: int = -1
	for popup: PopupMenu in _shell.find_children("*", "PopupMenu", true, false):
		for index: int in popup.item_count:
			if popup.get_item_text(index).begins_with("Search the parts"):
				help = popup
				row = index
				break
		if help != null:
			break
	if help == null:
		for popup: Node in _bar.find_children("*", "PopupMenu", true, false):
			var menu: PopupMenu = popup as PopupMenu
			for index: int in menu.item_count:
				if menu.get_item_text(index).begins_with("Search the parts"):
					help = menu
					row = index
					break
			if help != null:
				break
	if not _check("Help has a row Search the parts", help != null):
		return
	_shell.call("_refresh", help)
	var accel: int = help.get_item_accelerator(row)
	var shown: String = help.get_item_text(row)
	_check("...and its row shows / (%s, \"%s\")" % [Shell.key_text(accel & ~KEY_CODE_MASK | KEY_SLASH) if accel != 0
		else "no key", shown], accel != 0 and (accel & KEY_CODE_MASK) == Shell.SHOWN_AS[KEY_SLASH])
	help.position = Vector2i(400, 60)
	help.popup()
	await _frames(8)
	await _shot("help_menu_dark")
	help.hide()
	await _frames(4)


# -- 2. the challenge as a command ------------------------------------------------


func _challenge() -> void:
	print("\nthe month's challenge as a command")
	for _n: int in 900:
		await process_frame
		var made: Variant = _main.get("_challenge_line")
		if made is Control and not (_main.call("challenge_about") as Dictionary).is_empty():
			break
	var line: Variant = _main.get("_challenge_line")
	if not _check("the challenge's line is made, with Microscale open", line is Control
			and str((_main.call("challenge_about") as Dictionary).get("title", "")) == "Microscale"):
		return
	(line as Node).set("where", "user://polish6_challenge.cfg")
	var palette: CommandPalette = _shell.get("palette")
	var found: Array[String] = palette.matches("challenge")
	_check("Find a command finds it by \"challenge\": %s" % ", ".join(found),
		found.has("challenge") and found.has("challenge_enter"))
	_check("...both can run (a challenge is open, the model has parts)",
		_shell.can("challenge") and _shell.can("challenge_enter"))
	palette.open()
	await _frames(4)
	var field: LineEdit = palette.controls_by_name().get("palette_field")
	if field == null:
		for child: Node in palette.find_children("*", "LineEdit", true, false):
			field = child as LineEdit
			break
	if field != null:
		field.text = "challenge"
		field.text_changed.emit("challenge")
	await _settle()
	await _shot("find_challenge_dark")
	if palette.visible:
		palette.hide()
	await _frames(4)
	_shell.run("challenge")
	await _settle()
	var held: BwPanel = BwPanel.of(line as Control)
	_check("Tools › Challenge › This month's challenge… opens its rules over the model (shown %s, rules %s, its dialog up %s)"
		% [(line as Control).is_visible_in_tree(), (line as Node).get("open_rules"), held != null and held.is_open()],
		(line as Control).is_visible_in_tree() and bool((line as Node).get("open_rules"))
		and held != null and held.is_open())
	await _shot("challenge_open_dark")
	ThemeChoice.choose("light")
	await _settle()
	# Its words and buttons in light's colours: gold and cream on the light
	# dialog, and See the challenge dark, before (polish6 slice 2).
	var heading: Button = (line as Node).get("_toggle")
	var heading_ink: Color = heading.get_theme_color(&"font_color") if heading != null else Color.WHITE
	var page: Button = (line as Node).get("_page")
	var page_face: StyleBox = page.get_theme_stylebox(&"normal") if page != null else null
	var page_ground: Color = (page_face as StyleBoxFlat).bg_color if page_face is StyleBoxFlat else Color.TRANSPARENT
	_check("light: its name in the accent's ink (%s) and See the challenge on light's face (%s)" % [
		heading_ink.to_html(), page_ground.to_html()],
		heading_ink.is_equal_approx(BwTokens.colour("accent_ink", false))
		and (page_ground.a < 0.1 or page_ground.get_luminance() > 0.7))
	await _shot("challenge_open_light")
	ThemeChoice.choose("dark")
	await _settle()
	await _close_held(line as Control)
	_check("...its × puts it away", not (line as Control).is_visible_in_tree())
	# Hidden for this challenge by its ×, the command still opens it.
	(line as Node).call("hide_for_now")
	await _frames(4)
	_shell.run("challenge")
	await _settle()
	_check("...and again after Hide put it away for this challenge",
		(line as Control).is_visible_in_tree() and bool((line as Node).get("open_rules")))
	await _close_held(line as Control)


func _close_held(line: Control) -> void:
	var held: BwPanel = BwPanel.of(line)
	if held != null and held.is_open():
		held.dialog.close(BwDialog.Result.DISMISSED)
	await _settle()


# -- 3. one short sentence each -----------------------------------------------------


func _simple_words() -> void:
	print("\nSimple's word on the parts it leaves alone")
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	# A part turned off the studs' way: Simple leaves it alone.
	var first: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in world.bricks():
		first = brick
		break
	if first != null:
		builder.select_bricks([first.id])
	var verbs: EditVerbs = _main.get("_verbs")
	if verbs != null and first != null:
		verbs.lock(true)
	# The lock's own word on the status line said and gone (4 s), so the
	# picture shows Simple's.
	await create_timer(4.5).timeout
	_main.call("use_controls", &"simple")
	var layer: Node = _main.get("_simple")
	var said: String = ""
	for _n: int in 300:
		await process_frame
		said = str(layer.get("_said")) if layer != null else ""
		if said.contains("only be changed in Full"):
			break
	_check("Simple says it in one short sentence: \"%s\"" % said,
		said.ends_with("can only be changed in Full") and not said.contains("·") and said.length() <= 48)
	await _shot("simple_line_dark")
	_main.call("use_controls", &"full")
	await _settle()
	if verbs != null:
		verbs.unlock_all()
	builder.select_bricks([])
	await _frames(4)


func _booklet_words() -> void:
	print("\nthe booklet's Undid")
	var world: BrickWorld = _main.get("_world")
	# The steps a person sees (authored), as the booklet's commands take them.
	var steps: Array[Instructions.Step] = Instructions.plan(world, _main.get("_library"), {}, {}, true)
	if not _check("the car has steps (%d)" % steps.size(), not steps.is_empty()):
		return
	var did: String = _shell.change_look("parts", steps[0])
	var builder: Builder = _main.get("_builder")
	var undo: String = builder.history_words(1)[0] if builder.history_depth() > 0 else ""
	_check("left off, it says \"%s\"; Undo says \"Undid: %s\"" % [did, undo],
		undo == "hid step 1's parts list" and not undo.contains("left off"))
	var verbs: EditVerbs = _main.get("_verbs")
	await verbs.press("undo")
	await _frames(4)
	var status: String = _bar.status_text()
	_check("...the status line: \"%s\"" % status, status == "Undid: hid step 1's parts list")
	await _shot("booklet_undid_dark")


# -- 5. a second of the same file is "house 2" ----------------------------------------


func _apart() -> void:
	print("\nthe same file imported twice")
	var titles: Array = []
	for n: int in 2:
		await _import("house.ldr")
		titles = _main.call("tabs_state")["titles"]
	# A file picked goes by its file's name, on the web as on the desktop
	# (c360f340f, 12-25: "10283-1", never the "main" its first line says), so
	# house.ldr is "house"; two tabs of one name are told apart in the tab's
	# label alone, "house 2".
	_check("two imports of house.ldr: tabs %s, the second \"house 2\"" % str(titles),
		titles.size() >= 3 and str(titles[titles.size() - 2]) == "house" and str(titles[titles.size() - 1]) == "house 2")
	# The number is the tab's words alone: the model, and what a Save writes,
	# keep the file's name until the builder names it (the lead, slice 2).
	var store: ModelStore = _main.get("_store")
	var shown_name: Label = (_bar.tabs as Node).get("_name").get_node_or_null(^"shown_name") as Label \
		if (_bar.tabs as Node).get("_name") != null else null
	_check("...the model keeps the file's name (\"%s\"), the shown tab reads \"%s\", nothing of it unsaved (%s)" % [
		store.title, shown_name.text if shown_name != null else "?", store.has_unsaved_work()],
		store.title == "house" and shown_name != null and shown_name.text == "house 2"
		and not store.has_unsaved_work())
	_check("...and the name a Save writes is house, not house 2 (%s)" % _bar.model_name(),
		_bar.model_name() == "house")
	await _shot("tabs_apart_dark")
	# Saved as a person saves it (Save, over the house already kept if there
	# is one): the file written is house.ldr, its title the file's own
	# ("0 House"), and nothing of it says "house 2" (themefaces, polish6's (f);
	# c360f340f: a second of two never comes back with a line of ours).
	var wrote: bool = await _bar.call("_on_save", -1, true)
	await _settle()
	var path: String = ModelStore.saved_path(_bar.model_name())
	var text: String = FileAccess.get_file_as_string(path)
	_check("...a Save of the untouched copy writes %s (%s), its own title and never house 2 (first line \"%s\")" % [
		path.get_file(), "written" if wrote else "NOT written", text.get_slice("\n", 0).strip_edges()],
		wrote and path.get_file() == "house.ldr" and text.begins_with("0 House")
		and not text.to_lower().contains("house 2"))
	ThemeChoice.choose("light")
	await _settle()
	await _shot("tabs_apart_light")
	ThemeChoice.choose("dark")
	await _settle()


# -- 6. the dot follows the picture to build over ------------------------------------


func _dot() -> void:
	print("\nthe tab's dot and the picture to build over")
	var store: ModelStore = _main.get("_store")
	var reference: ReferenceImage = _main.get("_reference")
	var picture := Image.create(64, 48, false, Image.FORMAT_RGBA8)
	picture.fill(Color(0.7, 0.2, 0.6))
	var file: String = ProjectSettings.globalize_path("user://polish6_plan.png")
	picture.save_png(file)
	_shell.run("reference")
	await _frames(6)
	var chooser: FileDialog = (reference.controls_by_name()["reference_files"] as PictureFile).get("_dialog")
	if not _check("Reference picture… asks for a picture", chooser != null and chooser.visible):
		return
	chooser.current_path = file
	await _frames(2)
	chooser.get_ok_button().pressed.emit()
	await _settle()
	_check("...laid (%s)" % reference.picture_name, reference.has_picture())
	_check("saved as \"Polish six\"", store.save_as("Polish six"))
	await _settle()
	var tabs: Node = _bar.tabs
	_check("...as saved: no dot, nothing unsaved (%s, %s)" % [bool(tabs.call("is_unsaved_shown")), store.has_unsaved_work()],
		not bool(tabs.call("is_unsaved_shown")) and not store.has_unsaved_work())
	reference.open()
	await _frames(4)
	var opacity: Range = reference.controls_by_name().get("reference_opacity") as Range
	if not _check("its opacity's field", opacity != null):
		return
	opacity.value = 60.0
	await _settle()
	_check("its opacity alone changed (%.0f%%): unsaved (%s) and the tab's dot shows it (%s)" % [
		reference.opacity * 100.0, store.has_unsaved_work(), bool(tabs.call("is_unsaved_shown"))],
		is_equal_approx(reference.opacity, 0.6) and store.has_unsaved_work() and bool(tabs.call("is_unsaved_shown")))
	reference.close_settings()
	await _settle()
	await _shot("dot_reference_dark")
	var verbs: EditVerbs = _main.get("_verbs")
	await verbs.press("undo")
	await _settle()
	_check("Undo back to as saved: the dot goes (%s, %s)" % [bool(tabs.call("is_unsaved_shown")), store.has_unsaved_work()],
		not bool(tabs.call("is_unsaved_shown")) and not store.has_unsaved_work())


# -- 4. a tablet's dock -------------------------------------------------------------


func _dock(theme: String) -> void:
	print("\na tablet's dock (%s)" % theme)
	var phone: Node = _main.get("_phone")
	if not _check("laid out for a tablet", phone != null and bool(phone.get("wide"))):
		return
	var buttons: Array = []
	for tool: Array in PhoneShell.TOOLS:
		var button: Variant = (phone.get("_tool_buttons") as Dictionary).get(str(tool[0]))
		if button is BwToolButton:
			buttons.append(button)
	var rects: Array = buttons.map(func(b: Control) -> Rect2: return b.get_global_rect())
	var across: float = root.get_visible_rect().size.x
	var widths := PackedFloat32Array()
	var gaps := PackedFloat32Array()
	var worded: bool = true
	for n: int in rects.size():
		widths.append((rects[n] as Rect2).size.x)
		worded = worded and not str((buttons[n] as BwToolButton).word).is_empty()
		if n > 0:
			# The pictures' centres apart: a fingertip's 44 was packed edge to edge.
			gaps.append((rects[n] as Rect2).get_center().x - (rects[n - 1] as Rect2).get_center().x)
	var row: float = (rects.back() as Rect2).end.x - (rects.front() as Rect2).position.x if not rects.is_empty() else 0.0
	var k: float = float(phone.call("p", 1.0))
	print("    %d buttons, each %s units wide, centres %s apart, the row %.0f of %.0f (%.2f units a point)" % [
		rects.size(), str(widths), str(gaps), row, across, k])
	_check("%s: six buttons, each with its word" % theme, rects.size() == 6 and worded)
	_check("%s: spread for the width: each at least 96 points, the row over half the bar (%.0f of %.0f)" % [
		theme, row, across], widths.size() == 6 and Array(widths).all(func(w: float) -> bool: return w >= 96.0 * k - 0.5)
		and row >= across * 0.5)
	_check("%s: evenly spaced, centred" % theme, gaps.size() == 5 and Array(gaps).all(func(g: float) -> bool:
		return absf(g - gaps[0]) < 1.5) and absf(((rects.front() as Rect2).position.x + (rects.back() as Rect2).end.x) * 0.5
		- across * 0.5) < 2.0)
	# Simple | Full on the header from the theme's roles, as the desk's bar
	# has it: the site header's dark track stood on a light bar (slice 2).
	var switch: PanelContainer = phone.get("_switch")
	var track: StyleBox = switch.get_theme_stylebox(&"panel") if switch != null else null
	var track_ground: Color = (track as StyleBoxFlat).bg_color if track is StyleBoxFlat else Color.TRANSPARENT
	var sides_ok: bool = switch != null
	if switch != null:
		for side: Node in switch.get_child(0).get_children():
			var button := side as Button
			sides_ok = sides_ok and button.theme_type_variation == &"AppSegment" and button.size.y >= 44.0 * k - 1.0
	_check("%s: Simple | Full is the theme's track (%s, its ground %s), each side AppSegment a fingertip tall" % [theme,
		switch.theme_type_variation if switch != null else &"none", track_ground.to_html()],
		switch != null and switch.theme_type_variation == &"SegmentedTrack"
		and (theme == "dark" or track_ground.a < 0.1 or track_ground.get_luminance() > 0.7) and sides_ok)
	await _shot("tablet1180_dock_%s" % theme)
