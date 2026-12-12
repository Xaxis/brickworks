## A stranger's first acts on their copy, on screen (firstacts, 12-10): after
## Open in the studio, signed out, Recolour a part, Add a part and Build it
## are seen on the studio's frame, not only as a line in the bell.
##
##   godot --path . --resolution 1440x900 --script src/dev/firstacts_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh firstacts_probe --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh firstacts_probe --phone --pictures=DIR
##
## At a desk, 1280 x 800 and 1440 x 900, dark and light: the offer is a bar
## of the frame at the head of the model's column, as a sub-assembly's path
## is (AssemblyBanner.as_bar): under the tool bar, above the model's room,
## never over the model (framed, the model is clear of it); one row, its
## words, the three acts and ×; in the theme of the moment, its words 4.5:1 on
## its ground; the same height and the same buttons at both sizes; not a line
## of the bell's list as well. Then × puts it away, a press of an act puts it
## away and does the act, and Escape puts it away. Under the studio's frame
## the notices' strip stays down and its notes are the bell's (studio2), so
## the offer was a bell line nobody opened (firstminute_probe red on pre261,
## the trystudio walk at 1280).
##
## On a phone (--phone) the strip keeps it: a line of the strip, in sight,
## its acts in one row, in the theme of the moment.
## Pictures: <size>_<theme>.png in --pictures. --before records what an older
## build shows (pictures and the checks' words) and exits 0.
extends SceneTree

const LINK := "Pr0beActs"
const NAME := "First Acts Probe House"
const MINE := "First Acts Probe House, my version"
## The link Send it back makes, as the server would answer it.
const BACK := "Pr0beBack1"
const DESKS: Array[Vector2i] = [Vector2i(1280, 800), Vector2i(1440, 900)]

var _failures: int = 0
var _main: Node
var _out: String = ""
var _phone: bool = false
var _before: bool = false
## What each size measured, to compare 1280 with 1440: {size: {tall, buttons}}.
var _seen: Dictionary = {}


## A gallery that answers with the model it is given.
class FakeShared extends SharedModels:
	var text: String = ""

	var sent: Array = []

	func fetch(_id: String, _version: int = 0) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"name": NAME, "model": text, "version": 1,
			"author": "Probe Designer", "handle": "probe-designer", "licence": "CC BY 4.0"}}

	## Send it back's link, as api/share.js ?op=unlisted answers a first one.
	func publish_unlisted(body: Dictionary) -> Dictionary:
		sent.append(body)
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 201, "body": {"id": BACK, "url": "https://brickworks.diy/m/" + BACK,
			"parts": 9, "version": 1, "listed": false, "unlisted": true}}


func _initialize() -> void:
	_run.call_deferred()
	create_timer(900.0).timeout.connect(func() -> void:
		print("firstacts: cut off after 900 s")
		quit(2))


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  firstacts: needs a window (what is drawn is the point)")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--phone":
			_phone = true
		elif arg == "--before":
			_before = true
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	ShellPrefs.kept_by_a_check = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	if _phone:
		Phone._on = 1
		Phone._wide = false
		Input.emulate_touch_from_mouse = true
	AskedCopy.forget()
	ShellPrefs.put("first_acts", [])
	ThemeChoice.choose("dark")
	var shared := FakeShared.new()
	shared.text = FileAccess.get_file_as_string("res://models/house.ldr")
	_main = load("res://src/main.tscn").instantiate()
	_main.set("gate_for_probe", true)
	_main.set("_copying", LINK)
	_main.set("_shared", shared)
	root.add_child(_main)
	for _n: int in 2400:
		await process_frame
		if bool(_main.get("_built")):
			break
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	var acts: FirstActs = _main.get("_first_acts")
	var account: Account = _main.get("_account")
	if not _check(acts != null and account != null, "the app made the first acts"):
		_finish()
		return
	while account.state == Account.State.CHECKING:
		await account.changed
	var kept: String = ""
	for _n: int in 900:
		kept = str(_main.get("_copy_made"))
		if not kept.is_empty() and acts.visible:
			break
		await process_frame
	# Named as theirs (uxaudit11 #5, loopfixA).
	_check(kept == MINE and not account.signed_in(),
		"the copy made on this device, signed out, named as theirs: “%s”" % kept)
	_check(acts.visible, "its first acts offered")
	if _phone:
		await _on_a_phone(acts)
		await _send_back(acts, kept, "390")
		_finish()
		return
	for at: Vector2i in DESKS:
		await _size_to(at)
		for theme: String in ["dark", "light"]:
			ThemeChoice.choose(theme)
			await _settle(30)
			await _at_a_desk(acts, "%dx%d %s" % [at.x, at.y, theme], theme == "dark")
			await _shot("%dx%d_%s" % [at.x, at.y, theme])
	ThemeChoice.choose("dark")
	_check(_seen.size() == 2 and _seen.values()[0] == _seen.values()[1],
		"the same bar at 1280 and 1440: %s" % [_seen])
	await _put_away(acts, kept)
	await _size_to(DESKS[0])
	await _send_back(acts, kept, "1280x800")
	_finish()


## At a desk: where the offer is, what it holds and how it looks.
func _at_a_desk(acts: FirstActs, label: String, dark: bool) -> void:
	print("\n%s" % label)
	var named: Dictionary = acts.controls_by_name()
	if not _check(acts.is_visible_in_tree() and named.size() == 4,
			"%s: Recolour a part, Add a part, Build it and × in sight: %s" % [label, named.keys()]):
		return
	var notices: Control = _main.get("_notices")
	var view: Control = _main.get("_over_model")
	var frame: Node = _main.get("_frame")
	var tool_bar: Control = frame.get("tool_bar") if frame != null else null
	var rect: Rect2 = acts.get_global_rect()
	var column: Rect2 = view.get_parent_control().get_global_rect()
	_check(not notices.is_ancestor_of(acts),
		"%s: a bar of the frame, not a line of the strip the frame keeps down" % label)
	_check(tool_bar != null and rect.position.y >= tool_bar.get_global_rect().end.y - 1.0
		and rect.end.y <= view.get_global_rect().position.y + 1.0,
		"%s: under the tool bar and above the model's room (%s; room from y %.0f)" % [
			label, rect, view.get_global_rect().position.y])
	_check(rect.position.x >= column.position.x - 1.0 and rect.end.x <= column.end.x + 1.0,
		"%s: the model's column across (%s in %s)" % [label, rect, column])
	var buttons: Array = []
	var middle: float = -1.0
	var one_row: bool = true
	for key: String in ["first_recolour", "first_add", "first_build", "first_close"]:
		var button: Control = named[key]
		var at: Rect2 = button.get_global_rect()
		buttons.append(Vector2i(roundi(at.size.x), roundi(at.size.y)))
		if middle < 0.0:
			middle = at.get_center().y
		one_row = one_row and absf(at.get_center().y - middle) <= 1.5 and rect.encloses(at)
	_check(one_row and rect.size.y <= 48.0, "%s: one row, %.0f high: %s" % [label, rect.size.y, buttons])
	var words: Label = _words(acts)
	_check(words != null and words.is_visible_in_tree() and words.text.contains("“%s”" % MINE)
		and absf(words.get_global_rect().get_center().y - middle) <= 2.0,
		"%s: its words on the row: %s" % [label, words.text if words != null else "none"])
	_check(not _in_the_bell(acts), "%s: not a line of the bell's list as well: %s" % [label, Notices.items()])
	# Its ground the bars' of the moment and its words to be read on it.
	var ground: Color = _ground(acts)
	var ink: Color = words.get_theme_color(&"font_color") if words != null else Color.TRANSPARENT
	var contrast: float = _contrast(ink, ground)
	_check((ground.get_luminance() < 0.3) == dark and contrast >= 4.5,
		"%s: in the theme of the moment, words %.1f:1 on its ground %s" % [label, contrast, ground.to_html(false)])
	# Never over the model: framed, the model is clear of it.
	await _camera_still()
	var drawn: Rect2 = _model_drawn()
	_check(drawn.size.x > 0.0 and not drawn.intersects(rect),
		"%s: never over the model (the model drawn in %s, the bar %s)" % [label, drawn, rect])
	var size: String = label.get_slice(" ", 0)
	_seen[size] = {"tall": roundi(rect.size.y), "buttons": buttons}


## × puts it away; a press of an act puts it away and does it; Escape puts it
## away. Each a real click or key in the window.
func _put_away(acts: FirstActs, kept: String) -> void:
	print("\nput away")
	if not acts.is_visible_in_tree():
		_check(false, "nothing in sight to put away")
		return
	await _click(acts.controls_by_name()["first_close"])
	_check(not acts.visible, "× puts it away")
	_check(acts.offer(kept, "probe-person-b"), "offered to somebody new")
	await _settle(10)
	await _click(acts.controls_by_name()["first_recolour"])
	_check(not acts.visible and (_main.get("_verbs") as EditVerbs).mode == "paint",
		"Recolour a part: put away, the Paint tool taken")
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	_check(acts.offer(kept, "probe-person-c"), "offered to somebody new")
	await _settle(10)
	await _key(KEY_ESCAPE)
	_check(not acts.visible, "Escape puts it away")
	await _settle(10)
	_check(_main.get("_over_model").get_global_rect().position.y <= \
		(_main.get("_frame").get("tool_bar") as Control).get_global_rect().end.y + 1.0,
		"put away, the model's room is the column's again")


## On a phone: a line of the strip, in sight, one row, in the theme.
func _on_a_phone(acts: FirstActs) -> void:
	for theme: String in ["dark", "light"]:
		ThemeChoice.choose(theme)
		await _settle(30)
		var label: String = "390 %s" % theme
		print("\n%s" % label)
		var notices: Control = _main.get("_notices")
		var named: Dictionary = acts.controls_by_name()
		_check(notices.is_ancestor_of(acts) and notices.is_visible_in_tree() and named.size() == 4,
			"%s: a line of the strip, in sight, its acts and ×: %s" % [label, named.keys()])
		var middle: float = -1.0
		var one_row: bool = not named.is_empty()
		var window := Rect2(Vector2.ZERO, root.get_visible_rect().size)
		for key: String in named:
			var at: Rect2 = (named[key] as Control).get_global_rect()
			if middle < 0.0:
				middle = at.get_center().y
			one_row = one_row and absf(at.get_center().y - middle) <= 1.5 and window.encloses(at)
		_check(one_row, "%s: its acts in one row, inside the screen" % label)
		var ground: Color = _ground(acts)
		_check((ground.get_luminance() < 0.3) == (theme == "dark"),
			"%s: its ground the theme's: %s" % [label, ground.to_html(false)])
		await _shot("390x844_%s" % theme)


## Send it back (uxaudit11's eleventh, loopfixA): at the copy's first change
## the acts stay, and once that change is kept the bar says "Your version of
## “NAME”" with one primary, Send it back, and ×. One press makes the link
## with no account and sends it (copied: a window here has no share sheet),
## the bar then saying the link, with Copy link. This browser's record then
## knows that link as this model's, and the copy as the link's own a day on:
## the link again opens the copy, never a second one; the link it made opens
## this model, not a copy of itself.
func _send_back(acts: FirstActs, kept: String, label: String) -> void:
	var store: ModelStore = _main.get("_store")
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var shared: FakeShared = _main.get("_shared")
	for theme: String in ["dark", "light"]:
		ThemeChoice.choose(theme)
		var at: String = "%s %s" % [label, theme]
		print("\nSend it back, %s" % at)
		store.share_id = ""
		_main.set("_send_back_for", "")
		_check(acts.offer(kept, "probe-person-back-" + theme), "%s: the acts offered" % at)
		await _settle(10)
		# A change, as Paint makes it (EditVerbs then tells Main), then kept, as
		# the studio keeps it at a pause.
		var brick: int = -1
		for one: Variant in world.bricks():
			if not store.scenery.has((one as BrickWorld.Brick).id):
				brick = (one as BrickWorld.Brick).id
				break
		_check(builder.paint_brick(brick, 22 if theme == "dark" else 25), "%s: a part painted" % at)
		_main.call("_on_model_edited")
		await _settle(4)
		_check(acts.visible and acts.mode() == "acts",
			"%s: at the first change the acts stay, Send it back to come in their place (%s)" % [at, acts.mode()])
		_check(store.save_as(kept, true), "%s: the change kept" % at)
		await _settle(10)
		var named: Dictionary = acts.controls_by_name()
		var words: Label = _words(acts)
		_check(acts.is_visible_in_tree() and acts.mode() == "back" and named.keys() == ["first_close", "first_back"],
			"%s: once kept, Send it back and × in sight: %s" % [at, named.keys()])
		_check(words != null and words.is_visible_in_tree() and words.text == "Your version of “%s”" % NAME,
			"%s: its words: %s" % [at, words.text if words != null else "none"])
		var back: Button = named.get("first_back")
		var share: Button = _studio_share()
		_check(back != null and back.theme_type_variation == &"PrimaryButton" and back.text == "Send it back"
			and share != null and share.theme_type_variation == &"SecondaryButton",
			"%s: Send it back the one primary, the studio's Share stepped down meanwhile (%s, Share %s)" % [at,
				back.theme_type_variation if back != null else &"", share.theme_type_variation if share != null else &""])
		var window := Rect2(Vector2.ZERO, root.get_visible_rect().size)
		var rows: Array = []
		for key: String in named:
			var box: Rect2 = (named[key] as Control).get_global_rect()
			rows.append(roundi(box.get_center().y))
			_check(window.encloses(box), "%s: %s inside the window (%s)" % [at, key, box])
		_check(rows.size() == 2 and absi(int(rows[0]) - int(rows[1])) <= 2, "%s: one row: %s" % [at, rows])
		await _shot("back_%s_%s" % [label, theme])
		# Pressed: the link made with no account, and copied.
		var asked: int = shared.sent.size()
		DisplayServer.clipboard_set("")
		await _click(back)
		for _n: int in 600:
			if acts.back_state() != "making":
				break
			await process_frame
		_check(shared.sent.size() == asked + 1 and str((shared.sent[-1] as Dictionary).get("name", "")) == kept
			and str((shared.sent[-1] as Dictionary).get("remixed_from", "")) == LINK,
			"%s: one press made the link with no account, named as theirs and crediting the link: %s" % [
				at, (shared.sent[-1] as Dictionary).get("name", "") if shared.sent.size() > asked else "nothing sent"])
		_check(acts.back_state() == "made" and acts.link().ends_with("/m/" + BACK) and store.share_id == BACK,
			"%s: the link is theirs: %s (%s)" % [at, acts.link(), acts.back_state()])
		_check(DisplayServer.clipboard_get().ends_with("/m/" + BACK),
			"%s: ...on the clipboard: %s" % [at, DisplayServer.clipboard_get()])
		_check(words.text.begins_with("Link copied: brickworks.diy/m/" + BACK) and back.text == "Copy link",
			"%s: ...said, with Copy link: %s / %s" % [at, words.text, back.text])
		_check(AskedCopy.shared(BACK) == kept, "%s: this browser's record knows the link as “%s”" % [at, AskedCopy.shared(BACK)])
		await _shot("back_%s_%s_sent" % [label, theme])
		acts.dismiss()
		_check(share != null and share.theme_type_variation == &"PrimaryButton",
			"%s: the bar gone, Share is yellow again (%s)" % [at, share.theme_type_variation if share != null else &""])
	ThemeChoice.choose("dark")
	# A day on, the link again: their version opened, never a second copy.
	print("\nthe link again, a day on (uxaudit11 #1)")
	var entry: Array = (AskedCopy._made["here"] as Dictionary)[LINK]
	entry[1] = int(entry[1]) - 86400
	var saved: PackedStringArray = DirAccess.get_files_at(ModelStore.SAVE_DIR)
	_main.set("_copying", LINK)
	_main.set("_copy_started", false)
	await _main.call("_maybe_copy")
	await _settle(10)
	_check(store.title == kept and DirAccess.get_files_at(ModelStore.SAVE_DIR) == saved,
		"their version open, “%s”, and no second copy" % store.title)
	# The link it made: this model, not a copy of itself.
	print("\nthe link it made, opened here")
	_main.set("_copying", BACK)
	_main.set("_copy_started", false)
	await _main.call("_maybe_copy")
	await _settle(10)
	_check(store.title == kept and store.share_id == BACK and DirAccess.get_files_at(ModelStore.SAVE_DIR) == saved,
		"“%s” opened at its link %s, nothing copied" % [store.title, store.share_id])
	_main.set("_copying", "")


## The studio's own Share: a phone's top bar's, else the desk's bar's.
func _studio_share() -> Button:
	var phone: Node = _main.get("_phone")
	if phone != null:
		return phone.get("_share") as Button
	var bar: Node = _main.get("_bar")
	return bar.get("share_button") as Button if bar != null else null


func _words(acts: FirstActs) -> Label:
	for label: Node in acts.find_children("*", "Label", true, false):
		if (label as Label).text.contains("“"):
			return label
	return null


func _ground(control: Control) -> Color:
	var box := control.get_theme_stylebox(&"panel") as StyleBoxFlat
	return box.bg_color if box != null else Color.TRANSPARENT


func _in_the_bell(acts: FirstActs) -> bool:
	var words: Label = _words(acts)
	for item: Dictionary in Notices.items():
		if str(item.get("id", "")).contains(str(acts.name)) or (words != null
				and str(item.get("words", "")).contains(NAME)):
			return true
	return false


static func _contrast(a: Color, b: Color) -> float:
	var la: float = a.get_luminance() + 0.05
	var lb: float = b.get_luminance() + 0.05
	return maxf(la, lb) / minf(la, lb)


## Where the model is drawn on the screen: its box's corners, projected.
func _model_drawn() -> Rect2:
	var camera: Camera3D = _main.get("_camera")
	var box: AABB = _main.call("_built_bounds")
	var drawn := Rect2()
	var first: bool = true
	for n: int in 8:
		var corner: Vector3 = box.get_endpoint(n)
		if camera.is_position_behind(corner):
			continue
		var at: Vector2 = camera.unproject_position(corner)
		drawn = Rect2(at, Vector2.ZERO) if first else drawn.expand(at)
		first = false
	return drawn


func _camera_still() -> void:
	var camera: Camera3D = _main.get("_camera")
	var last: Transform3D = camera.global_transform
	for _n: int in 240:
		await process_frame
		if camera.global_transform.is_equal_approx(last):
			return
		last = camera.global_transform


func _size_to(points: Vector2i) -> void:
	root.size = points
	await _settle(3)
	if root.size != points:
		root.size = points
		await _settle(3)
	root.size_changed.emit()
	await _settle(10)
	await create_timer(0.5).timeout
	await _settle(6)
	_check(Vector2i(root.get_visible_rect().size.round()) == points,
		"the window at %dx%d (%s)" % [points.x, points.y, root.get_visible_rect().size])


func _click(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	Input.warp_mouse(_as_event(at))
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await _settle(2)
	await _settle(8)


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	if rect.x <= 0.0 or rect.y <= 0.0:
		return at
	return at * (Vector2(DisplayServer.window_get_size()) / rect)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _settle(4)


func _settle(frames: int) -> void:
	for _n: int in frames:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty():
		return
	await _settle(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null and image.save_png(_out.path_join(name + ".png")) == OK:
		print("    picture: %s" % _out.path_join(name + ".png"))


func _check(ok: bool, what: String) -> bool:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	print("")
	if _before:
		print("firstacts (before): %d of the checks above would fail" % _failures)
		quit(0)
		return
	print("%d FAILED" % _failures if _failures else "a stranger's first acts are on screen at a desk and on a phone")
	quit(1 if _failures else 0)
