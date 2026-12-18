## A stranger's first part (funnel, 2026-12-10): signed out, nothing saved,
## the first visit's welcome over a bare baseplate. Its doors are told to the
## page by name, so the counter keeps which one was taken. Start from a blank
## plate puts a Brick 2×4 in hand with one card over the plate (FirstPart);
## the card's × puts the brick back. Up again, the welcome's × does the same,
## and a click on the plate's middle puts the brick down: one part, the card
## gone. Before, both left a bare plate with the one thing to do said in grey
## at the status line's far corner, and 13 of 17 studio visits since the new
## studio put no part down (bench/results/funnel-2026-12-10/FUNNEL.md).
##
##   PROBE_SIZE=1280x800 tools/probe.sh firstpart_probe       a desktop
##   PROBE_SIZE=390x844 tools/probe.sh firstpart_probe        a phone
##   godot --path . --resolution 1280x800 --script src/dev/firstpart_probe.gd -- --pictures=DIR
##
## No network (studio_start_probe's FakeShared). One PASS or FAIL line per
## check; it exits 1 on any FAIL.
extends "res://src/dev/studio_start_probe.gd"


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	var phone: bool = mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if phone else 0
	Phone._wide = false
	var size: String = "%dx%d" % [window.x, window.y]
	print("firstpart_probe: a %s window, laid out for a %s" % [size, "phone" if phone else "desktop"])
	if DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR) and DirAccess.get_files_at(ModelStore.SAVE_DIR).size() > 0:
		_check(false, "a data folder with no saved model: run it through tools/probe.sh")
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
	# Nobody signed in: a stranger.
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	var builder: Builder = _main.get("_builder")
	var welcome: RefCounted = await _welcome_up()
	_check(welcome != null, "a stranger's first visit: the welcome over a bare baseplate (%d parts)"
		% (world.brick_count() - store.scenery.size()))
	if welcome == null:
		_finish()
		return
	# Which door a first visit takes, told to the page by name (the counter
	# dropped all three: first_welcome.gd made their names out of its sight).
	var doors: Dictionary = welcome.call("controls_by_name")
	_check(doors.has("welcome_guide") and doors.has("welcome_blank") and doors.has("welcome_open")
		and doors.has("welcome_close"), "...its doors and × told by name: %s" % ", ".join(doors.keys()))
	await _picture("firstpart_%s_0_welcome.png" % size)
	# What the start loaded of Later's: from here on, a door, the card and the
	# first part put down load none of the code after the web's start.
	var loaded_before: Array = Later.took.keys()
	print("firstpart_probe: Later loaded by the Welcome: %s" % ", ".join(loaded_before))

	# (1) Start from a blank plate: a brick in hand, the card over the plate.
	await _press_now(doors["welcome_blank"] as Control)
	var part: Node = await _card_up()
	await _picture("firstpart_%s_1_blank.png" % size)
	await _say_card(part, "Start from a blank plate", phone)
	# Its ×: the brick put back as Escape puts it (the Select tool, so a
	# click on the plate puts nothing down), the card gone.
	var close: Control = (part.call("controls_by_name") as Dictionary).get("first_part_close") if part != null else null
	_check(close != null, "...the card's × told by name (first_part_close)")
	if close != null:
		await _press_now(close)
		await _settle()
		var verbs: EditVerbs = _main.get("_verbs")
		var was: int = world.brick_count()
		await _put_at(_plate_middle(part))
		await _settle()
		_check(not bool(part.call("is_shown")) and verbs.mode == "select" and world.brick_count() == was,
			"...its × puts the brick back: the %s tool, a %s on the plate puts down %d, the card %s"
			% [verbs.mode, "tap" if phone else "click", world.brick_count() - was,
				"up" if bool(part.call("is_shown")) else "gone"])
		await _picture("firstpart_%s_2_put_back.png" % size)

	# (2) Up again, and its ×: the brick in hand, and a click on the plate's
	# middle puts it down.
	_main.set("_welcome_shown", null)
	_main.call("_welcome")
	welcome = await _welcome_up()
	_check(welcome != null, "...the welcome up again over the bare plate")
	if welcome == null:
		_finish()
		return
	await _press_now((welcome.call("controls_by_name") as Dictionary)["welcome_close"] as Control)
	part = await _card_up()
	await _say_card(part, "the welcome's ×", phone)
	await _picture("firstpart_%s_3_closed.png" % size)
	var before: int = world.brick_count() - store.scenery.size()
	var aim: Vector2 = _plate_middle(part)
	await _put_at(aim)
	for _n: int in 60:
		await process_frame
		if world.brick_count() - store.scenery.size() > before:
			break
	await _settle()
	var after: int = world.brick_count() - store.scenery.size()
	_check(after == before + 1 and not bool(part.call("is_shown")),
		"...a %s on the plate's middle (%d, %d) puts the brick down: %d part(s), the card %s"
		% ["tap" if phone else "click", roundi(aim.x), roundi(aim.y), after, "up" if bool(part.call("is_shown")) else "gone"])
	var state_part: Variant = _page_state().get("first_part")
	_check(state_part == false, "...and the page is told it is gone (first_part %s)" % str(state_part))
	await _a_while(120)
	var start_later: PackedStringArray = _start_later()
	var since: Array = Later.took.keys().filter(func(name: StringName) -> bool: return not loaded_before.has(name))
	var late: Array = since.filter(func(name: StringName) -> bool: return not start_later.has(String(name)))
	_check(not start_later.is_empty() and late.is_empty(),
		"...and the doors, the card and the part put down loaded nothing of the code after the web's start (%s; loaded since the Welcome: %s)"
		% ["late: " + ", ".join(late) if not late.is_empty() else "none of index.code.bin's",
			", ".join(since) if not since.is_empty() else "nothing"])
	await _picture("firstpart_%s_4_first_part.png" % size)
	_finish()


func _welcome_up() -> RefCounted:
	for _n: int in 600:
		await process_frame
		var welcome: RefCounted = _main.get("_welcome_shown")
		if welcome != null and bool(welcome.call("is_open")):
			await _settle()
			return welcome
	return null


func _card_up() -> Node:
	for _n: int in 240:
		await process_frame
		var part: Node = _main.get("_first_part")
		if part != null and bool(part.call("is_shown")):
			var callout: Control = part.get("_callout")
			if callout != null and callout.visible:
				await _settle()
				return part
	return _main.get("_first_part")


## The card's checks: a Brick 2×4 in hand with the Place tool, the card in
## sight inside the model's room with a mouse's or a finger's words, and the
## page told it is up.
func _say_card(part: Node, after: String, phone: bool) -> void:
	var builder: Builder = _main.get("_builder")
	var verbs: EditVerbs = _main.get("_verbs")
	var shown: bool = part != null and bool(part.call("is_shown"))
	_check(shown and builder.held_part == "3001" and verbs.mode == "place",
		"after %s: a Brick 2×4 in hand (%s) with the %s tool, its card %s"
		% [after, builder.held_part, verbs.mode, "up" if shown else "not up"])
	if not shown:
		return
	var callout: Control = part.get("_callout")
	var card: Rect2 = callout.call("drawn_rect")
	var room: Rect2 = _main.call("_model_rect")
	_check(callout.visible and card.has_area() and room.grow(1.0).encloses(card),
		"...the card in sight inside the model's room (card %s, room %s; %s)" % [card, room, part.call("page_state")])
	var words: String = (callout.get("words") as Label).text
	var said: String = "tap the baseplate" if phone else "click the baseplate"
	_check(words.contains(said) and words.contains("Parts"), "...it says \"%s\"" % words)
	# Its × a fingertip square on a phone, 44 points each way as a dialog's is
	# (phone_flow at 390 and 430 met it 30 wide, 12-17); a mouse's own at a desk.
	var close: Control = (part.call("controls_by_name") as Dictionary).get("first_part_close")
	var drawn: Vector2 = close.get_global_rect().size / Phone.per_point(close.get_viewport()) if close != null else Vector2.ZERO
	if phone:
		_check(drawn.x >= 44.0 and drawn.y >= 44.0, "...its × a finger's, at least 44 x 44 points (%.0f x %.0f)"
			% [drawn.x, drawn.y])
	else:
		_check(close != null and drawn.x < 44.0, "...its × a mouse's own size at a desk (%.0f x %.0f)" % [drawn.x, drawn.y])
	_check(_page_state().get("first_part") == true, "...and the page is told it is up (first_part)")
	await _a_while(10)
	if not phone:
		# The status line says what the card says, the part in hand named: it
		# said "Nothing built yet: pick a part" under it (uxaudit9 #7).
		var line: String = (_main.get("_counts") as Label).text
		_check(line.begins_with("Click the baseplate to put the ") and line.contains("Brick 2")
			and line.ends_with(" down"), "...and the status line names the part in hand: \"%s\"" % line)
	else:
		# A finger's ghost at the plate's middle, where the card points, never
		# where the last tap was: it waited half off the plate's edge, where the
		# Welcome's × was tapped (uxaudit9 #7).
		var ghost: Variant = builder.ghost_place()
		var middle: Vector3 = part.call("_plate_top")
		var off: float = Vector2(ghost.x - middle.x, ghost.z - middle.z).length() if ghost is Vector3 else INF
		_check(off <= 60.0, "...its ghost at the plate's middle, not under the last tap (%.0f LDU off; at %s)"
			% [off, str(ghost)])


## A press as a hand's or a finger's: the pointer there first (the ghost of a
## part in hand follows it), then pressed and let go.
func _press_now(control: Control) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _as_event(control.get_global_rect().get_center())
	move.global_position = move.position
	move.relative = Vector2(1.0, 1.0)
	Input.parse_input_event(move)
	await process_frame
	await super(control)


## The plate's middle on the screen, where the card's tail points.
func _plate_middle(part: Node) -> Vector2:
	var camera: Camera3D = (_main.get("_shell") as Shell).camera
	return camera.unproject_position(part.call("_plate_top"))


## A click at a desk, a tap on a phone: the pointer there, then pressed and let go.
func _put_at(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	Input.parse_input_event(move)
	await _a_while(6)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await _a_while(3)


## Later's classes that come with the web's data pack, the start's
## (tools/web/start_closure.py START_LATER): any other is in the code after
## the start (index.code.bin), and a first act that loads one holds the page
## until that has come, on a slow phone line a minute (speed5, 2026-12-12).
func _start_later() -> PackedStringArray:
	var text: String = FileAccess.get_file_as_string("res://tools/web/start_closure.py")
	var at: int = text.find("\nSTART_LATER = (")
	var names := PackedStringArray()
	if at < 0:
		return names
	var table: String = text.substr(at, text.find("\n)", at) - at)
	for found: RegExMatch in RegEx.create_from_string("\"(\\w+)\"").search_all(table):
		names.append(found.get_string(1))
	return names


## What the studio tells the page, as built for it (Main's state).
func _page_state() -> Dictionary:
	var first: Node = _main.get("_first_part")
	return {"first_part": first != null and bool(first.call("is_shown"))}
