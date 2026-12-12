## No surface the app raises at no press of the person's takes the press they
## are making as it comes up (modals1, 12-11).
##
##   PROBE_SIZE=1280x720 tools/probe.sh unasked_probe --pictures=DIR
##   godot --path . --resolution 1280x720 --script src/dev/unasked_probe.gd -- --pictures=DIR
##
## sharefix (12-11) found Simple's "can't change this model" up 1-2 s after
## an open: its dim took the next press, on Share, which only closed it, and
## Share opened nothing. Its siblings are every question the app raises
## seconds after anything the person did (bench/results/modals1-2026-12-11/
## TABLE.txt). The rule (docs/APP_DESIGN_SYSTEM.md, Unasked): one nobody
## needs to answer is a toast; one that needs an answer lets a press beside
## it in its first second go on to what is under it, and stays to be
## answered.
##
## The app's main scene in Full, a small model of the run's own opened as a
## person opens one. The pointer rests on the app bar's Share; each surface
## is raised by the app's own path for it; 0.3 to 0.8 s after it shows, the
## mouse goes down and up where it rests, as a person's press does. Share
## must open each time, as it does with nothing up (measured first), and
## each question must still be up to be answered: the seat offer (an open's
## loose parts), the newer save (another tab's), the missing parts (an open's),
## the update (a toast now, no question), Welcome back (it goes, as a
## shortcut puts it away), the bell's list opened by the start. Then a press
## on a part of the model under a question in its first second selects that
## part; a field being typed in keeps the keys as a question comes; and past
## its first second a question holds the window again (a press beside it is
## its own, and Share stays shut). --pictures=DIR (not --out, the app's export).
extends SceneTree

var _failures: int = 0
var _main: Node
var _bar: ModelBar
var _out: String = "user://unasked"
## What Share opens with nothing up: the titles of the dialogs it put up.
var _share_opens: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = true
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("  unasked probe: SKIPPED — a button is pressed, so it needs a window")
		quit(3)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	_bar = _main.get("_bar")
	await _settle()
	var size: Vector2i = DisplayServer.window_get_size()
	print("unasked: a %d x %d window" % [size.x, size.y])
	# Far apart, so the view framing them puts each near the room's side,
	# beside a question centred in the window (the model case presses one).
	var text: String = "0 Two bricks\n0 Name: two.ldr\n0 Author: a builder\n1 4 %s 3001.dat\n1 1 %s 3001.dat\n" % [
		LdrModel._line_numbers(Transform3D(Basis.IDENTITY, Vector3(-480, 24, 0))),
		LdrModel._line_numbers(Transform3D(Basis.IDENTITY, Vector3(480, 24, 0)))]
	if not await _open_file("two.ldr", text):
		_finish()
		return
	if not await _baseline():
		_finish()
		return
	await _case("the seat offer (an open's loose parts)", 0.3, _raise_seat, _seat_up)
	await _case("the newer save (another tab saved it)", 0.55, _raise_reload, _reload_up)
	await _case("the missing parts (an open found one with no file)", 0.8, _raise_missing, _missing_up)
	await _update_case()
	await _welcome_back_case()
	await _bell_case()
	await _model_case()
	await _keys_case()
	await _late_case()
	_finish()


func _finish() -> void:
	print("")
	print("unasked probe: %s" % ("no unasked surface took the press a person was making"
		if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


# -- Share, with nothing up and under each surface ---------------------------------

func _share_button() -> Button:
	var frame: Node = _main.get("_frame")
	if frame != null and frame.has_method("controls_by_name"):
		var named: Dictionary = frame.call("controls_by_name")
		var button: Variant = named.get("tool_share")
		if button is Button and (button as Button).is_visible_in_tree():
			return button
	var bar_share: Variant = _bar.get("share_button")
	return bar_share if bar_share is Button else null


## What Share does with nothing up: the dialogs it puts up, by title.
func _baseline() -> bool:
	var share: Button = _share_button()
	_check("the app bar's Share is in sight", share != null and share.is_visible_in_tree())
	if share == null:
		return false
	await _rest_on(share)
	var before: Array[BwDialog] = BwDialog.open_now()
	await _press_here()
	await _settle()
	for dialog: BwDialog in BwDialog.open_now():
		if not before.has(dialog):
			_share_opens.append(dialog.title)
	_check("Share pressed with nothing up opens %s" % [_share_opens], not _share_opens.is_empty())
	await _shot("00_share_alone")
	await _close_all()
	return not _share_opens.is_empty()


## Whether Share opened what it opens with nothing up.
func _share_opened() -> bool:
	for dialog: BwDialog in BwDialog.open_now():
		if _share_opens.has(dialog.title) and dialog.is_shown():
			return true
	return false


## One surface raised by [param raise] under the pointer resting on Share,
## and the press [param after] s after it shows: Share opens, and
## [param still_up] (the question) is still up to be answered.
func _case(label: String, after: float, raise: Callable, still_up: Callable) -> void:
	print("\n%s" % label)
	for attempt: int in 3:
		await _close_all()
		var share: Button = _share_button()
		await _rest_on(share)
		var before: Array[BwDialog] = BwDialog.open_now()
		raise.call()
		var up: BwDialog = await _new_dialog(before)
		if up == null:
			_check("%s comes up" % label, false)
			return
		_check("...it is up (“%s”), a press beside it in its first second let through" % up.title,
			up.lets_presses_through())
		var waited: int = await _press_after(up.shown_ms(), after)
		if waited >= BwDialog.UNASKED_GRACE_MS:
			print("    the press came %d ms after it showed (a slow frame): again" % waited)
			continue
		await _settle()
		await _shot("%s_%d" % [label.get_slice(" (", 0).replace(" ", "_"), attempt])
		_check("a press %d ms after it showed, on Share under its dim, opens Share" % waited, _share_opened())
		_check("...and the question is still up to be answered", bool(still_up.call()) and _still(up))
		return
	_check("%s: a press within its first second (every try was slower)" % label, false)


func _raise_seat() -> void:
	var offer: SeatOffer = _main.get("_seat_offer")
	var world: BrickWorld = _main.get("_world")
	var brick: BrickWorld.Brick = world.bricks()[0]
	# An open's loose part, as Seating.misplaced finds one (seat_offer_probe
	# builds the old model itself): asked by the offer's own path.
	offer.set("_moves", {brick.id: brick.transform.translated(Vector3(2, 0, 0))})
	offer.set("_words", "One part in this model sits a fraction of a stud off its studs.")
	offer.call("_ask")


func _seat_up() -> bool:
	var offer: SeatOffer = _main.get("_seat_offer")
	return offer.showing() and offer.controls_by_name().has("seat_parts")


func _raise_reload() -> void:
	var offer: ReloadOffer = _main.get("_reload_offer")
	offer.offer("Two bricks")


func _reload_up() -> bool:
	var offer: ReloadOffer = _main.get("_reload_offer")
	return offer.showing() and offer.controls_by_name().has("reload_model")


## The missing parts' list as an open with a part that has no file raises it
## (Shell._show_moved), the open's own record of it in the store.
func _raise_missing() -> void:
	var store: ModelStore = _main.get("_store")
	store.moved["zzmissing1.dat"] = {"kind": MovedParts.MISSING, "to": "", "name": "", "by": "",
		"colour": 4, "count": 1, "in": {"": 1}, "lines": []}
	var shell: Node = _main.get("_shell")
	shell.call("_show_moved", false, "two.ldr")


func _missing_up() -> bool:
	for dialog: BwDialog in BwDialog.open_now():
		if dialog.title == MovedPartsDialog.TITLE:
			return true
	return false


## The update said as a toast with Reload, no question; Share pressed as it
## comes opens.
func _update_case() -> void:
	print("\nthe update (a newer build is live)")
	await _close_all()
	var share: Button = _share_button()
	await _rest_on(share)
	var offer: UpdateOffer = _main.get("_update_offer")
	var before: Array[BwDialog] = BwDialog.open_now()
	offer.offer("probe-newer")
	await _frames(3)
	var raised: bool = false
	for dialog: BwDialog in BwDialog.open_now():
		raised = raised or not before.has(dialog)
	var toast: BwToast = null
	for said: BwToast in BwToast.shown():
		if said.words == "Brickworks has been updated":
			toast = said
	_check("a newer build is said in a toast with Reload, no question over the window",
		not raised and toast != null and toast.act_button() != null and toast.act_button().visible
			and toast.act_button().text == "Reload")
	_check("...Reload kept in the bell's list for the visit", Notices.items().any(
		func(item: Dictionary) -> bool: return str(item["id"]) == "update"))
	_check("...its Reload is what a check presses (update_reload)",
		offer.controls_by_name().get("update_reload") == (toast.act_button() if toast != null else null))
	await _press_after(Time.get_ticks_msec(), 0.5)
	await _settle()
	_check("a press on Share as it comes opens Share", _share_opened())


## Welcome back, up once the account has answered: a press beside its card in
## its first second puts it away and goes on, as a shortcut does.
func _welcome_back_case() -> void:
	print("\nWelcome back (up once the account has answered)")
	for attempt: int in 3:
		await _close_all()
		var share: Button = _share_button()
		await _rest_on(share)
		var none: Array[ModelStore.Entry] = []
		_main.call("_welcome_back", none, false)
		var start: Control = _main.get("_studio_start")
		_check("Welcome back is up", start != null and start.visible)
		if start == null:
			return
		_check("...its first second lets a press beside its card through",
			bool(start.call("lets_presses_through")))
		var waited: int = await _press_after(int(start.get("shown_ms")), 0.5)
		if waited >= BwDialog.UNASKED_GRACE_MS:
			print("    the press came %d ms after it showed (a slow frame): again" % waited)
			continue
		await _settle()
		_check("a press %d ms after it showed, on Share beside its card, opens Share" % waited, _share_opened())
		_check("...and Welcome back went, as a shortcut puts it away", not start.visible)
		return
	_check("Welcome back: a press within its first second (every try was slower)", false)


## The bell's list, opened by the start on a link's trouble: a press beside it
## in its first second puts it away and goes on.
func _bell_case() -> void:
	print("\nthe bell's list (opened by the start: a link led nowhere)")
	for attempt: int in 3:
		await _close_all()
		var share: Button = _share_button()
		await _rest_on(share)
		Notices.post("link", "That link opens nothing.", "", Callable(), "", "info")
		_bar.open_notices(true)
		await process_frame
		var listed: BwPopover = BwPopover.current()
		_check("the bell's list is up", listed != null)
		if listed == null:
			return
		var opened_ms: int = Time.get_ticks_msec()
		var waited: int = await _press_after(opened_ms, 0.4)
		if waited >= BwDialog.UNASKED_GRACE_MS:
			print("    the press came %d ms after it showed (a slow frame): again" % waited)
			continue
		await _settle()
		_check("a press %d ms after it opened, on Share beside it, opens Share" % waited, _share_opened())
		_check("...and the list went", BwPopover.current() == null)
		Notices.drop("link")
		return
	Notices.drop("link")
	_check("the bell's list: a press within its first second (every try was slower)", false)


## A press on a part of the model under a question in its first second is the
## model's: the part is selected.
func _model_case() -> void:
	print("\na press on the model under a question in its first second")
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	# With nothing up first: where a press on the part lands, and that it
	# selects it, so a miss under the question is the question's.
	await _close_all()
	builder.clear_selection()
	# The part farthest from the window's middle, where a question stands.
	var middle: float = root.get_visible_rect().size.x * 0.5
	var brick: BrickWorld.Brick = world.bricks()[0]
	for each: BrickWorld.Brick in world.bricks():
		if absf(_part_point(each).x - middle) > absf(_part_point(brick).x - middle):
			brick = each
	await _rest_at(_part_point(brick))
	await _press_here()
	await _settle()
	_check("with nothing up, a press on a part selects it (%s; under the pointer %s; %s)"
			% [builder.selection.keys(), _hovered_path(), _bar.call("status_text")],
		builder.selection.has(brick.id))
	if not builder.selection.has(brick.id):
		return
	for attempt: int in 3:
		await _close_all()
		builder.clear_selection()
		await _settle()
		await _rest_at(_part_point(brick))
		var before: Array[BwDialog] = BwDialog.open_now()
		_raise_reload()
		var up: BwDialog = await _new_dialog(before)
		if up == null:
			_check("the newer save's question comes up", false)
			return
		# On its dim, never its face: a press on the face is the question's.
		var face: Control = up.get_node(^"%Panel") as Control
		var place: Transform2D = face.get_global_transform_with_canvas()
		var faced: Rect2 = Rect2(place.origin, face.size * place.get_scale())
		if faced.has_point(_resting):
			_check("the part (%s) lies beside the question's face (%s)" % [_resting, faced], false)
			return
		var waited: int = await _press_after(up.shown_ms(), 0.45)
		if waited >= BwDialog.UNASKED_GRACE_MS:
			print("    the press came %d ms after it showed (a slow frame): again" % waited)
			continue
		await _settle()
		_check("a press %d ms after it showed, on a part under its dim, selects that part (%s; under the pointer %s)"
				% [waited, builder.selection.keys(), _hovered_path()], builder.selection.has(brick.id))
		_check("...and the question is still up", _reload_up() and _still(up))
		builder.clear_selection()
		return
	_check("the model: a press within its first second (every try was slower)", false)


## Where [param brick]'s top shows in the window now.
func _part_point(brick: BrickWorld.Brick) -> Vector2:
	var camera: Camera3D = _main.get("_camera")
	return camera.unproject_position(brick.transform.origin)


## What the window's pointer is over, by its path.
func _hovered_path() -> String:
	var over: Control = root.gui_get_hovered_control()
	return str(over.get_path()) if over != null else "nothing"


## Whether [param dialog] is still up (a closed one is freed once it fades).
func _still(dialog: BwDialog) -> bool:
	return is_instance_valid(dialog) and dialog.is_shown()


## A field being typed in as a question comes keeps the keys.
func _keys_case() -> void:
	print("\na field being typed in as a question comes")
	await _close_all()
	var finder: Control = _main.call("parts_finder")
	if finder == null:
		_check("the parts' search is there", false)
		return
	finder.call(&"focus_search")
	await _frames(3)
	var field: Control = root.gui_get_focus_owner()
	_check("the parts' search has the keys (%s)" % (field.get_class() if field != null else "nothing"),
		field is LineEdit)
	var before: Array[BwDialog] = BwDialog.open_now()
	_raise_reload()
	var up: BwDialog = await _new_dialog(before)
	await _frames(5)
	_check("...a newer save's question comes, and the search keeps the keys (%s)"
			% (root.gui_get_focus_owner().get_class() if root.gui_get_focus_owner() != null else "nothing"),
		up != null and root.gui_get_focus_owner() == field)


## Past its first second a question holds the window: a press beside it is its
## own (closing it, as any click beside a question does), and Share stays shut.
func _late_case() -> void:
	print("\npast its first second")
	await _close_all()
	var share: Button = _share_button()
	await _rest_on(share)
	var before: Array[BwDialog] = BwDialog.open_now()
	_raise_reload()
	var up: BwDialog = await _new_dialog(before)
	if up == null:
		_check("the newer save's question comes up", false)
		return
	await create_timer(1.6).timeout
	await _frames(3)
	_check("...after %d ms it holds the window again" % (Time.get_ticks_msec() - up.shown_ms()),
		not up.lets_presses_through())
	await _press_here()
	await _settle()
	# Closed, it is freed once it has faded: never called on after that.
	_check("a press beside it then is its own: it closes, and Share does not open",
		not _share_opened() and (not is_instance_valid(up) or not up.is_shown()))
	var offer: ReloadOffer = _main.get("_reload_offer")
	_check("...the newer save still waits to be answered at the next Save", offer.showing())
	offer.dismiss()


# -- input as a person gives it --------------------------------------------------

var _resting: Vector2 = Vector2.ZERO


func _rest_on(control: Control) -> void:
	await _rest_at(control.get_global_rect().get_center())


## The pointer moved to [param at] and left there, as a hand resting on the
## mouse before a press.
func _rest_at(at: Vector2) -> void:
	_resting = at
	var point: Vector2 = _as_event(at)
	Input.warp_mouse(point)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await _frames(4)


## Down and up where the pointer rests, [param after] s from [param since]
## (Time.get_ticks_msec): how many ms after [param since] it went down.
func _press_after(since: int, after: float) -> int:
	var left: float = after - float(Time.get_ticks_msec() - since) / 1000.0
	if left > 0.0:
		await create_timer(left).timeout
	var waited: int = Time.get_ticks_msec() - since
	await _press_here()
	return waited


func _press_here() -> void:
	var point: Vector2 = _as_event(_resting)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = point
		event.global_position = point
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _frames(2)


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


## The first dialog up that was not up in [param before], once it is.
func _new_dialog(before: Array[BwDialog]) -> BwDialog:
	for _n: int in 300:
		for dialog: BwDialog in BwDialog.open_now():
			if not before.has(dialog) and dialog.is_shown():
				return dialog
		await process_frame
	return null


## Every question, list, toast and start screen put away, as Escape would.
func _close_all() -> void:
	for _round: int in 4:
		for dialog: BwDialog in BwDialog.open_now():
			dialog.close(BwDialog.Result.DISMISSED)
		BwPopover.close_any()
		var start: Control = _main.get("_studio_start")
		if start != null and start.visible:
			start.call("close")
		await _frames(5)
	for offer_name: String in ["_reload_offer", "_seat_offer"]:
		var offer: Node = _main.get(offer_name)
		if offer != null:
			offer.call("dismiss")
	var store: ModelStore = _main.get("_store")
	store.moved.erase("zzmissing1.dat")
	for toast: BwToast in BwToast.shown():
		toast.go()
	await _settle()


## [param text] written to a file of this run's own and opened as File ›
## Open opens what is chosen (seat_offer_probe's way).
func _open_file(name: String, text: String) -> bool:
	var path: String = ProjectSettings.globalize_path("user://" + name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var by: Builder.Intent = Builder.carry()
	if not await _bar.ask_to_replace("“%s”" % name, by):
		_check("File › Open goes ahead with %s" % name, false)
		return false
	var landed: Variant = await Builder.on_wait(by, _bar.open_with_progress.bind(path))
	var placed: int = landed if landed is int else -1
	_check("%s opens (%d parts)" % [name, placed], placed == 2)
	if placed <= 0:
		return false
	_bar.opened.emit(placed)
	await _settle()
	await _close_all()
	return true


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(_out.path_join(name + ".png")))
