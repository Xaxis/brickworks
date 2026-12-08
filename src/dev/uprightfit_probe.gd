## This part's rows by use, and a part in hand when Settings or Sign out is
## pressed (uprightfit, 2026-12-03).
##
##   godot --path . --resolution 940x940 --script src/dev/uprightfit_probe.gd -- --pictures=DIR
##   godot --path . --resolution 1280x1024 --script src/dev/uprightfit_probe.gd -- --tablet --pictures=DIR
##
## A phone at 390 x 844 (--tablet: a tablet at 1024 x 768), at 100% and 150%,
## laid out as railfit_probe lays a browser of that size out:
##   This part  a finger held on a part opens its sheet: Delete, Paint,
##              Duplicate and Copy (Shell.ON_A_PART_BY_USE's first four)
##              wholly in sight without a scroll; the rows below are named.
##   Colour     the solid colours, the most used, first: their first row in
##              sight; what of Transparent is below is said.
## Then a part in hand, in Full and in Simple: three parts on the ground, one
## lifted off the model into hand.
##   Settings   from More's head in Full; in Simple, where More is not shown,
##              from the header's menu (the same command). Over a part in
##              hand it keeps it: a move of the pointer over Settings and a
##              tap on it neither move it nor put it down; closed, the part
##              is still in hand, and Delete puts it back where it stood.
##   Sign out   from Account (More's head, or the menu in Simple): the part
##              goes back where it stood, as Esc puts it, and nothing is in
##              hand under the sign-in screen.
## Each time every part of the model is there, where it stood.
extends "res://src/dev/railfit_probe.gd"

const GROUND: Array = [
	["3001", 1, Vector3(0, 24, 0)],
	["3001", 4, Vector3(0, 48, 0)],
	["3003", 14, Vector3(80, 24, 0)],
]

var _lifted_id: int = 0


func _initialize() -> void:
	_pictures = "user://uprightfit"
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--tablet":
			_tablet = true
	super()


func _phones() -> void:
	await _all(Vector2i(390, 844))


func _tablets() -> void:
	await _all(Vector2i(1024, 768))


func _all(size: Vector2i) -> void:
	for scale: float in [1.0, 1.5]:
		await _lay(size, scale, "en")
		await _ground()
		await _part_sheet(size, scale)
		await _colour_sheet(size, scale)
	await _lay(size, 1.0, "en")
	for layer: StringName in [&"full", &"simple"]:
		_main.call("use_controls", layer)
		await _frames(30)
		await _in_hand(size, layer, "settings")
		await _in_hand(size, layer, "account")
	_main.call("use_controls", &"full")
	await _frames(20)


# -- This part and Colour ------------------------------------------------------


func _part_sheet(size: Vector2i, scale: float) -> void:
	var label: String = "%dx%d_%d" % [size.x, size.y, roundi(scale * 100.0)]
	_close_sheets()
	await _frames(5)
	# Held on, the part is chosen first, as a finger's hold does: else every
	# row said "Select a part first".
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	builder.clear_selection()
	for brick: BrickWorld.Brick in world.bricks():
		if brick.color_code == 4:
			builder.selection[brick.id] = true
	builder.selection_changed.emit(builder.selection.size())
	await _frames(5)
	_phone.open_context("Brick 2 x 4")
	await _frames(30)
	var rows: Dictionary = _rows_by_sight(_sheet("Brick 2 x 4"))
	if rows.is_empty():
		_ok(false, "%s: a part's sheet opens with its rows" % label)
		return
	var order: Array = rows["order"]
	print("  --    %s: This part's rows in order: %s" % [label, ", ".join(order)])
	for command: String in ["delete", "paint", "duplicate", "copy"]:
		_ok(command in rows["seen"], "%s: This part's %s in sight without a scroll (row %d of %d)"
			% [label, command, order.find(command) + 1, order.size()])
	print("  --    %s: This part, %d of %d rows in sight; below the foot: %s" % [label,
		(rows["seen"] as Array).size(), order.size(),
		", ".join(rows["under"]) if not (rows["under"] as Array).is_empty() else "none"])
	await _picture("part_" + label)
	_close_sheets()
	builder.clear_selection()
	builder.selection_changed.emit(0)
	await _frames(5)


func _colour_sheet(size: Vector2i, scale: float) -> void:
	var label: String = "%dx%d_%d" % [size.x, size.y, roundi(scale * 100.0)]
	_close_sheets()
	await _frames(5)
	_phone.call("_chose", "colour")
	await _frames(30)
	var sheet: Control = _sheet("Colour")
	var scrolls: Array[Node] = sheet.find_children("*", "ScrollContainer", true, false) if sheet != null else []
	if scrolls.is_empty():
		_ok(false, "%s: Colour opens with its list" % label)
		return
	var room: Rect2 = (scrolls[0] as Control).get_global_rect()
	var swatches: Array[Node] = sheet.find_children("swatch_*", "", true, false)
	var first: Control = swatches[0] as Control if not swatches.is_empty() else null
	_ok(first != null and room.grow(0.5).encloses(first.get_global_rect()),
		"%s: Colour's first swatch, a solid colour, in sight %s" % [label,
			_r(first.get_global_rect()) if first != null else "(none)"])
	var seen: int = 0
	for swatch: Node in swatches:
		if room.grow(0.5).encloses((swatch as Control).get_global_rect()):
			seen += 1
	print("  --    %s: Colour, %d of %d swatches in sight" % [label, seen, swatches.size()])
	await _picture("colour_" + label)
	_close_sheets()
	await _frames(5)


## A sheet's rows (by command) in order, those wholly in its list's room, and
## those below its foot.
func _rows_by_sight(sheet: Control) -> Dictionary:
	if sheet == null:
		return {}
	var scrolls: Array[Node] = sheet.find_children("*", "ScrollContainer", true, false)
	if scrolls.is_empty():
		return {}
	var room: Rect2 = (scrolls[0] as Control).get_global_rect()
	var order: Array = []
	var seen: Array = []
	var under: Array = []
	var rows: Array[Node] = (scrolls[0] as Node).find_children("row_*", "Button", true, false)
	rows.sort_custom(func(a: Node, b: Node) -> bool:
		return (a as Control).global_position.y < (b as Control).global_position.y)
	for row: Node in rows:
		var command: String = str(row.get_meta("command", row.name))
		order.append(command)
		if room.grow(0.5).encloses((row as Control).get_global_rect()):
			seen.append(command)
		else:
			under.append(command)
	return {"order": order, "seen": seen, "under": under}


# -- a part in hand --------------------------------------------------------------


## Three parts on the ground, nothing selected and no history.
func _ground() -> void:
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	if builder.is_carrying():
		builder.cancel_carry()
	_main.call("clear_model")
	await _frames(4)
	for row: Array in GROUND:
		var at := Transform3D(Basis.IDENTITY, row[2] as Vector3)
		var id: int = world.add_brick(row[0], row[1], at)
		builder.register(id, row[0], at)
	builder.forget_history()
	builder.clear_selection()
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	await _frames(10)


## Each part of the model by part and colour, where it stands.
func _model() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in (_main.get("_world") as BrickWorld).bricks():
		var o: Vector3 = brick.transform.origin
		out.append("%s/%d@%d,%d,%d" % [brick.part_id, brick.color_code, roundi(o.x), roundi(o.y), roundi(o.z)])
	out.sort()
	return out


## The top part lifted into hand: selected, then lifted as Move does.
func _lift() -> bool:
	var builder: Builder = _main.get("_builder")
	var verbs: EditVerbs = _main.get("_verbs")
	var world: BrickWorld = _main.get("_world")
	_lifted_id = 0
	for brick: BrickWorld.Brick in world.bricks():
		if brick.color_code == 4:
			_lifted_id = brick.id
	if _lifted_id == 0:
		return false
	builder.clear_selection()
	builder.selection[_lifted_id] = true
	builder.selection_changed.emit(1)
	return verbs.lift() > 0 and builder.is_carrying()


func _in_hand(size: Vector2i, layer: StringName, what: String) -> void:
	var label: String = "%dx%d %s, %s" % [size.x, size.y, layer, "Settings" if what == "settings" else "Sign out"]
	var builder: Builder = _main.get("_builder")
	await _ground()
	var before: Array = _model()
	_ok(await _lift(), "%s: a part lifted into hand" % label)
	await _frames(10)
	var account: Account = _main.get("_account")
	var was_state: int = account.state
	var was_email: String = account.email
	if what == "account":
		# Signed in (as the a11y probes are), without a session to revoke:
		# signing out asks nothing of a server.
		account.email = "probe@example.com"
		account._access = ""
		account.state = Account.State.SIGNED_IN
		# Account asks the feed's count with the session's token as it opens:
		# with none kept it renews, is refused, and the session ends there
		# (the hand put back then, by the same rule). A renewal under way
		# holds the ask, so the panel opens on a live session as a person's
		# does, and nothing is sent to a server.
		account.renewing = true
		account.changed.emit()
		await _frames(10)
	# Account's open() turns it over: left open by the pass before (signed
	# out, it stays), the command closed it and "Account opens" failed.
	var left_open: Control = _main.get("_controls" if what == "settings" else "_account_panel") as Control
	if left_open != null and left_open.visible:
		left_open.visible = false
		await _frames(5)
	# Pressed where a finger finds it: More's head in Full, the header's menu
	# in Simple (the menu row runs the same command).
	var pressed: bool = false
	if layer == &"full":
		_close_sheets()
		_phone.call("_chose", "more")
		await _frames(30)
		var head: Button = _phone.controls_by_name().get("phone_sheet_more_" + what) as Button
		if head == null and what == "account":
			# At 150% on a phone Account gives way in the head; it is in Help.
			print("  --    %s: Account not in More's head here; run from Help" % label)
		if head != null:
			head.pressed.emit()
			pressed = true
	if not pressed:
		_close_sheets()
		_shell.run(what)
	await _frames(30)
	var panel: Control = _main.get("_controls" if what == "settings" else "_account_panel") as Control
	if pressed and panel != null and not panel.is_visible_in_tree():
		# Said, not hidden: the head's press ran and nothing opened.
		print("  --    %s: More's head %s pressed, %s not open after 30 frames (its own visible %s); run from its menu"
			% [label, what, what, str(panel.visible)])
		_shell.run(what)
		await _frames(30)
	_ok(panel != null and panel.is_visible_in_tree(), "%s: %s opens" % [label, "Settings" if what == "settings"
		else "Account"])
	_ok(builder.is_carrying(), "%s: with it open, the part is still in hand" % label)
	if what == "settings" and panel != null:
		# The pointer over Settings, and a tap on its own ground (no control).
		var at: Vector2 = panel.get_global_rect().position + Vector2(6, 6)
		var motion := InputEventMouseMotion.new()
		motion.position = at
		motion.global_position = at
		Input.parse_input_event(motion)
		await _frames(5)
		for down: bool in [true, false]:
			var touch := InputEventScreenTouch.new()
			touch.index = 0
			touch.position = at
			touch.pressed = down
			Input.parse_input_event(touch)
			await _frames(5)
		await _frames(10)
		_ok(builder.is_carrying(), "%s: a tap on Settings puts nothing down" % label)
		_ok(_model() == before, "%s: with Settings open every part is where it stood: %s"
			% [label, "yes" if _model() == before else "now %s, was %s" % [_model(), before]])
		await _picture("hand_%dx%d_%s_settings" % [size.x, size.y, layer])
		var done: Button = panel.get("_done") as Button
		if done != null:
			done.pressed.emit()
		else:
			panel.hide()
		await _frames(20)
		_ok(builder.is_carrying(), "%s: Settings closed, the part is still in hand" % label)
		# Put back by the person's own way: the dock's Delete puts back what
		# is in hand (no Select on the dock, phone.png).
		if layer == &"full":
			_phone.call("_chose", "delete")
		else:
			(_main.get("_verbs") as EditVerbs).put_away()
		await _frames(10)
		_ok(not builder.is_carrying() and _model() == before,
			"%s: put back, every part is where it stood: %s" % [label,
				"yes" if _model() == before else "now %s, was %s" % [_model(), before]])
	elif panel != null:
		var sign_out: Button = panel.get("_sign_out") as Button
		_ok(sign_out != null and sign_out.is_visible_in_tree(), "%s: Account shows Sign out" % label)
		account.renewing = false
		if sign_out != null:
			sign_out.pressed.emit()
		await _frames(40)
		_ok(not account.signed_in(), "%s: signed out" % label)
		_ok(not builder.is_carrying(), "%s: signed out, nothing is in hand" % label)
		_ok(_model() == before, "%s: signed out, every part is where it stood: %s" % [label,
			"yes" if _model() == before else "now %s, was %s" % [_model(), before]])
		await _picture("hand_%dx%d_%s_signout" % [size.x, size.y, layer])
		# As the run found it, for the next.
		account.state = was_state as Account.State
		account.email = was_email
		account.changed.emit()
		await _frames(10)
	if builder.is_carrying():
		builder.cancel_carry()
	_close_sheets()
	await _frames(5)
