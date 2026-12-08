## A newcomer's way into Simple and out of it with their model kept and
## shown (appwalk2, 2026-11-28). The walk at 390 x 844 found Simple only as
## a tile inside More, so the first-timer built in Full; at 820 and 1280,
## in Simple, a brick house could be neither saved under a name nor shared,
## Simple's header having no File, no name and no toolbar.
##
##   PROBE_SIZE=390x844 tools/probe.sh simplestart_probe                 a phone
##   PROBE_SIZE=820x1180 tools/probe.sh simplestart_probe -- --tablet    a tablet held upright
##   PROBE_SIZE=1280x800 tools/probe.sh simplestart_probe                a desktop's
##   godot --path . --resolution 390x844 --script src/dev/simplestart_probe.gd -- --pictures=DIR
##
## (a) A first visit on a phone or a tablet, signed in, nothing saved: the
##     first visit's welcome (FirstWelcome, firstbuild4) offers Simple at its
##     foot and Start from a blank plate among its doors. On a desktop the
##     welcome is put away (Simple is in the header there).
## (b) Simple, then Start from a blank plate: the welcome gone, Simple's
##     controls up and kept for next time, an empty baseplate, nothing asked.
##     On a desktop the header's Simple over the first visit's bare plate:
##     Simple's own empty plate, nothing asked, Build your first model not
##     begun.
## (c) In Simple, Share is the app bar's one yellow button, a phone's and a
##     tablet's too (uxfixA), inside the window and over the tray nowhere,
##     greyed while nothing is built; Save is the bar's unsaved dot, there
##     once something is built.
## (d) Two bricks put down, Save pressed: the model's name is asked, and
##     answered it is saved under it, still in Simple.
## (e) Share pressed: the share panel opens over Simple's controls.
## (f) To Full and back into Simple: the saved house and its name stay (a
##     model of the person's is never put away going into Simple).
## (g) A model opened over the untouched example car through Main._open,
##     then Simple: the model stays. Before, the car's flag outlived the
##     open and Simple put the opened model away for an empty plate (the
##     docs picture simple-selected found nothing to select).
##
## No network: studio_start_probe's FakeShared answers. Its data folder must
## hold no saved model (tools/probe.sh gives each run its own).
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends "res://src/dev/firststart_probe.gd"

const CALLED := "Little house"
const HOUSE := "res://tests/fixtures/docs/simple_house.ldr"


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var tablet: bool = false
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		elif given == "--tablet":
			tablet = true
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	var touch: bool = tablet or mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if touch else 0
	Phone._wide = tablet
	var size: String = "%dx%d" % [window.x, window.y]
	print("simplestart_probe: a %s window, laid out for a %s"
		% [size, "tablet" if tablet else ("phone" if touch else "desktop")])
	var saved_before: int = _saved_count()
	if saved_before > 0:
		_check(false, "a data folder with no saved model (%d there): run it through tools/probe.sh" % saved_before)
		_finish()
		return
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", _fake())
	_main.set("start_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	account.email = "delivered+simplestart-app@resend.dev"
	account.user_id = "00000000-0000-4000-8000-0000005ad1f6"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	for _n: int in 600:
		await process_frame
		if bool(_main.get("_start_decided")):
			break
	await _a_while(60)
	await _settle()
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	var bar: ModelBar = _main.get("_bar")
	# The first visit's welcome at every size (FirstWelcome, firstbuild4):
	# Simple | Full at its foot, Start from a blank plate among its doors.
	var welcome: RefCounted = null
	for _n: int in 300:
		welcome = _main.get("_welcome_shown")
		if welcome != null and bool(welcome.call("is_open")):
			break
		await process_frame
	var shown: bool = welcome != null and bool(welcome.call("is_open"))
	var named: Dictionary = welcome.call("controls_by_name") if shown else {}
	var simple_button: Button = named.get("start_simple") as Button
	var blank_button: Button = named.get("welcome_blank") as Button
	await _picture("simplestart_%s_first.png" % size)

	# (a) and (b): the way into Simple.
	if touch:
		_check(shown and simple_button != null and blank_button != null,
			"(a) a first visit on a %s: the welcome offers Simple at its foot (%s), Start from a blank plate (%s)"
			% ["tablet" if tablet else "phone", "yes" if simple_button != null else "no",
			"yes" if blank_button != null else "no"])
		if simple_button == null or blank_button == null:
			_finish()
			return
		await _press_now(simple_button)
		await _a_while(30)
		await _press_now(blank_button)
		for _n: int in 180:
			await process_frame
			if not bool(welcome.call("is_open")) and StringName(_main.call("controls_layer")) == &"simple" \
					and world.brick_count() <= store.scenery.size():
				break
		await _settle()
		await _a_while(30)
		var asked: bool = BwDialog.newest() != null
		_check(not bool(welcome.call("is_open")) and StringName(_main.call("controls_layer")) == &"simple"
			and str(ShellPrefs.value("controls")) == "simple"
			and world.brick_count() <= store.scenery.size() and store.scenery.size() > 0 and not asked,
			"(b) Simple, then Start from a blank plate: the welcome %s, controls %s (kept: %s), %d parts on %d of baseplate, asked %s"
			% ["gone" if not bool(welcome.call("is_open")) else "still up", _main.call("controls_layer"),
			ShellPrefs.value("controls"), world.brick_count() - store.scenery.size(), store.scenery.size(), asked])
	else:
		# A desktop's window: the header has Simple | Full; the welcome put
		# away by its ×, the car behind it.
		if shown:
			welcome.call("put_away")
			await _a_while(20)
		var car: int = world.brick_count() - store.scenery.size()
		var untouched: bool = bool(_main.get("_sample_untouched"))
		# The header's Simple, as its switch calls it.
		_main.call("use_controls", &"simple")
		for _n: int in 180:
			await process_frame
			if world.brick_count() <= store.scenery.size():
				break
		await _settle()
		var asked: bool = false
		for node: Node in root.find_children("*", "AcceptDialog", true, false):
			asked = asked or (node as Window).visible
		var first_build: Node = (_main.get("_shell") as Shell).first_build
		var offer: String = str(first_build.call("step_name")) if first_build != null else ""
		# A first visit starts on a bare baseplate now, never the example car
		# (firstbuild4); over the car untouched, as before, Simple's own plate.
		_check(((untouched and car > 30) or car == 0) and StringName(_main.call("controls_layer")) == &"simple"
			and world.brick_count() <= store.scenery.size() and store.title == ModelStore.UNTITLED
			and not asked and offer.is_empty(),
			"(b) the header's Simple over a first visit's baseplate (%d parts, the car untouched %s): Simple's own empty plate (%d parts, \"%s\"), nothing asked (%s), no Build your first model begun (%s)"
			% [car, untouched, world.brick_count() - store.scenery.size(), store.title, asked,
			offer if not offer.is_empty() else "none"])
	var layer: Control = _main.get("_simple")
	if layer == null or not layer.is_visible_in_tree():
		_check(false, "Simple's controls are up")
		_finish()
		return
	await _a_while(10)
	await _picture("simplestart_%s_simple.png" % size)

	# (c) Save and Share on the screen, a fingertip tall, in nobody's way.
	var save: Button = layer.call("button", "save") as Button
	var share: Button = layer.call("button", "share") as Button
	if save == null or share == null:
		_check(false, "(c) Simple has a Save and a Share (save %s, share %s)" % [save != null, share != null])
		_finish()
		return
	var tall: float = float(layer.call("p", Phone.TARGET)) - 0.5
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var in_way: Array = []
	for other: String in ["fit", "undo", "redo", "turn", "copy", "delete"]:
		var control: Button = layer.call("button", other) as Button
		for mine: Button in [save, share]:
			if control != null and control.is_visible_in_tree() and control.get_global_rect().intersects(mine.get_global_rect()):
				in_way.append("%s over %s" % [mine.name, control.name])
	var foot: Control = (layer.call("controls_by_name") as Dictionary).get("simple_foot") as Control
	var top: float = float(layer.call("_header_foot"))
	# Under the studio's frame on a desktop's width (docs/STUDIO_LAYOUT.md:
	# Simple is the same frame, its app bar Full's) Share is the app bar's
	# one yellow button and Save the tab's unsaved dot (studio3), there once
	# something is not saved: in the header by design, at a desk's sizes; a
	# phone's and a tablet's the same of the touch bar (uxfixA).
	var framed: bool = bool(layer.call("_in_frame")) and not touch
	# And on a touch screen since uxfixA (uxaudit3, item 9): the phone's top
	# bar is Simple's, Share its one yellow button and Save its unsaved dot.
	var on_bar: bool = framed or bool(layer.call("_bar_owns"))
	var header_bar: Control = bar if framed else _main.get("_phone").get("_top") as Control
	if on_bar:
		var header: Rect2 = header_bar.get_global_rect()
		for mine: Button in [share]:
			if foot != null and foot.get_global_rect().intersects(mine.get_global_rect()):
				in_way.append("%s over the tray" % mine.name)
		_check(share.is_visible_in_tree() and header.grow(0.5).encloses(share.get_global_rect())
			and screen.encloses(share.get_global_rect()) and in_way.is_empty(),
			"(c) Share the app bar's as in Full (%s in the bar %s), inside the window, in nobody's way %s"
			% [_rect(share), _rect(header_bar), in_way])
		var dot: bool = _save_dot(bar) != null
		_check(not dot and share.disabled,
			"...and while nothing is built no Save dot on the tab, nothing to save (%s), and Share greyed (%s)"
			% ["a dot" if dot else "none", "greyed" if share.disabled else "lit"])
	else:
		for mine: Button in [save, share]:
			if foot != null and foot.get_global_rect().intersects(mine.get_global_rect()):
				in_way.append("%s over the tray" % mine.name)
			if mine.get_global_rect().position.y < top - 0.5:
				in_way.append("%s over the header" % mine.name)
		if save.get_global_rect().intersects(share.get_global_rect()):
			in_way.append("save over share")
		_check(save.is_visible_in_tree() and share.is_visible_in_tree()
			and save.size.y >= tall and share.size.y >= tall
			and screen.encloses(save.get_global_rect()) and screen.encloses(share.get_global_rect())
			and in_way.is_empty(),
			"(c) Save (%s, %d tall) and Share (%s, %d tall) shown, at least %d, inside the window, in nobody's way %s"
			% [_rect(save), roundi(save.size.y), _rect(share), roundi(share.size.y), ceili(tall), in_way])
		_check(save.disabled and share.disabled,
			"...and dimmed while nothing is built (save %s, share %s)"
			% ["dimmed" if save.disabled else "lit", "dimmed" if share.disabled else "lit"])

	# (d) Two bricks down, then Save: the name asked, and saved under it.
	var room: Rect2 = layer.call("model_room", root.get_visible_rect()) as Rect2
	var middle: Vector2 = room.get_center()
	for at: Vector2 in [middle, middle + Vector2(0.0, room.size.y * 0.08)]:
		layer.call("_take", "3001")
		layer.call("_place_at", at)
		layer.call("_put_hand_away")
		await _a_while(10)
	var built: int = world.brick_count() - store.scenery.size()
	await _a_while(5)
	# What a person presses to save: Simple's own Save, or under the frame the
	# tab's dot (a Label: SimpleLayer.button, typed Button, cannot hand it
	# over and gives Simple's own hidden Save instead).
	var save_at: Control = save
	var save_lit: bool = not save.disabled
	if on_bar:
		# The tab's dot (a touch bar's), now there is something not saved:
		# shown as the world's rebuild lands (ModelBar.show_unsaved), a few
		# frames on.
		for _n: int in 120:
			save_at = _save_dot(bar)
			if save_at != null:
				break
			await process_frame
		save_lit = save_at != null
		_check(save_at != null,
			"(d) the bar's Save dot shown once something is built (%s)"
			% (_rect(save_at) if save_at != null else "none"))
		if save_at == null:
			save_at = save
	_check(built >= 1 and save_lit and not share.disabled,
		"(d) %d bricks put down: Save and Share lit (save %s, share %s)"
		% [built, "lit" if save_lit else "dimmed", "lit" if not share.disabled else "dimmed"])
	await _press_now(save_at)
	var question: NameQuestion = null
	for _n: int in 60:
		await process_frame
		question = bar.get("_ask_name")
		if question != null and question.dialog != null:
			break
	await _settle()
	await _picture("simplestart_%s_save_asks.png" % size)
	var asked_name: bool = question != null and question.dialog != null
	_check(asked_name, "...Save pressed: the model's name asked (%s)" % ("asked" if asked_name else "not asked"))
	if asked_name:
		var field: LineEdit = question.field.text_box()
		field.text = CALLED
		field.text_changed.emit(CALLED)
		question.dialog.primary_button().pressed.emit()
		for _n: int in 240:
			await process_frame
			if _saved_count() > 0 and bar.model_name() == CALLED:
				break
		await _settle()
	_check(bar.model_name() == CALLED and _saved_count() > 0
		and StringName(_main.call("controls_layer")) == &"simple",
		"...answered \"%s\": saved under \"%s\" (%d saved), still in %s"
		% [CALLED, bar.model_name(), _saved_count(), _main.call("controls_layer")])

	# (e) Share: the panel over Simple's controls.
	await _press_now(share)
	var panel: Control = null
	for _n: int in 240:
		await process_frame
		panel = _main.get("_share_panel_made") as Control
		if panel != null and panel.visible:
			break
	await _settle()
	await _a_while(20)
	await _picture("simplestart_%s_share.png" % size)
	# Share is a panel in a BwDialog since 12-06 (b5338a691): a layer over
	# the whole window, Simple's controls under it. Before, a sibling of
	# Simple's layer drawn after it.
	var held_in: Node = panel.get_parent() if panel != null else null
	while held_in != null and not held_in is BwDialog:
		held_in = held_in.get_parent()
	var over: bool = panel != null and panel.is_visible_in_tree() and (
		(held_in is BwDialog and (held_in as BwDialog).is_shown())
		or (panel.get_parent() == layer.get_parent() and panel.get_index() > layer.get_index()))
	_check(over and screen.intersects(panel.get_global_rect()),
		"(e) Share pressed: the share panel open over Simple's controls (%s)"
		% ("open, in front" if over else ("open, behind" if panel != null and panel.visible else "not open")))
	if panel != null:
		panel.visible = false
	# (f) The person's own model is never replaced on the way into Simple:
	# to Full and back, the house and its name stay.
	var kept: int = world.brick_count()
	_main.call("use_controls", &"full")
	await _a_while(10)
	_main.call("use_controls", &"simple")
	await _a_while(20)
	_check(world.brick_count() == kept and bar.model_name() == CALLED,
		"(f) to Full and back into Simple: the house kept (%d parts, was %d), \"%s\""
		% [world.brick_count(), kept, bar.model_name()])
	# (g) A model opened over the untouched car through Main._open (as File,
	# Open and a docs picture open one) is not the car: Simple keeps it. The
	# car opened as _maybe_start opens it, flag and all.
	_main.call("use_controls", &"full")
	await _a_while(10)
	_main.set("_sample_untouched", int(_main.call("_open", "res://models/car.ldr")) > 0)
	var car_again: bool = bool(_main.get("_sample_untouched"))
	await _a_while(10)
	var opened: int = int(_main.call("_open", HOUSE))
	await _a_while(10)
	var flag: bool = bool(_main.get("_sample_untouched"))
	var depth: int = (_main.get("_builder") as Builder).history_depth()
	var had: int = world.brick_count()
	var title: String = store.title
	_main.call("use_controls", &"simple")
	await _a_while(20)
	await _picture("simplestart_%s_opened_kept.png" % size)
	_check(car_again and opened > 0 and not flag and world.brick_count() == had and had > store.scenery.size()
		and store.title == title and title != ModelStore.UNTITLED,
		"(g) %s opened over the untouched car (car flagged %s, flag after %s, undo depth %d), then Simple: kept (%d parts, was %d, \"%s\")"
		% [HOUSE.get_file(), car_again, flag, depth, world.brick_count(), had, store.title])
	# (h) A Build together session begun over the untouched car makes it the
	# session's: Together forgets the history as it starts and ends, and a
	# guest's parts land past it, so depth 0 no longer says nothing was done.
	# Simple after it keeps the car (carreview, 2026-11-28).
	_main.call("use_controls", &"full")
	await _a_while(10)
	_main.set("_sample_untouched", int(_main.call("_open", "res://models/car.ldr")) > 0)
	var car_flag: bool = bool(_main.get("_sample_untouched"))
	var together: Node = _main.get("_together")
	together.set("live", true)
	together.emit_signal("changed")
	together.set("live", false)
	together.emit_signal("changed")
	(_main.get("_builder") as Builder).forget_history()
	var after_session: bool = bool(_main.get("_sample_untouched"))
	var car_parts: int = world.brick_count()
	_main.call("use_controls", &"simple")
	await _a_while(20)
	_check(car_flag and not after_session and world.brick_count() == car_parts and car_parts > store.scenery.size(),
		"(h) the car, then a Build together session begun and ended, then Simple: kept (car flagged %s, flag after %s, %d parts, was %d)"
		% [car_flag, after_session, world.brick_count(), car_parts])
	_finish()


func _saved_count() -> int:
	if not DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR):
		return 0
	var n: int = 0
	for file: String in DirAccess.get_files_at(ModelStore.SAVE_DIR):
		n += 1 if file.ends_with(".ldr") or file.ends_with(".mpd") or file.ends_with(".bwx") else 0
	return n


## The tab's unsaved dot (DocTabs: Save under the studio's frame), shown, or
## null.
func _tab_dot(bar: ModelBar) -> Control:
	var dot: Control = bar.tabs.controls_by_name().get("save") as Control if bar.tabs != null else null
	return dot if dot != null and dot.is_visible_in_tree() else null


## Save as the bar shows it: the tab's unsaved dot at a desk, the touch bar's
## ("phone_save", round the dot by the name) on a phone or a tablet; or null.
func _save_dot(bar: ModelBar) -> Control:
	var phone: Node = _main.get("_phone")
	if phone == null:
		return _tab_dot(bar)
	var dot: Control = (phone.call("controls_by_name") as Dictionary).get("phone_save") as Control
	return dot if dot != null and dot.is_visible_in_tree() else null


func _rect(control: Control) -> String:
	var rect: Rect2 = control.get_global_rect()
	return "%d,%d %dx%d" % [roundi(rect.position.x), roundi(rect.position.y), roundi(rect.size.x), roundi(rect.size.y)]
