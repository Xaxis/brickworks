## uxaudit10's smaller findings, each where a person meets it (uxfixZ).
##
##   ~/.claude/claude-core/bin/gpu godot --path . --resolution 1440x900 --script src/dev/uxfixz_probe.gd
##   tools/probe.sh uxfixz_probe -- --pictures=DIR
##   PROBE_SIZE=1024x768 tools/probe.sh uxfixz_probe -- --pictures=DIR   (columns that take turns)
##   PROBE_SIZE=390x844 tools/probe.sh uxfixz_probe -- --phone --pictures=DIR
##
## At a desk, one studio, in turn:
##   guest     A Build together link opened signed out (?together=): from the
##             frame the page's screen lifts on, the session's tab asks the
##             guest's name over the invitation, its field there and Join the
##             build pressable, and holds it for the next 6 s; the status line
##             never says "Nothing built yet: pick a part" under it. It stood an
##             empty studio with Parts open and that line until the account and
##             the invitation had answered, then the panels flipped (1440in_guest_41).
##   owner     Signed in, the owner's own session live: never asked "What should
##             the others call you?" (the third audit to see it); a member who
##             joined somebody else's session with no name is still looked into.
##   inspector A part in each of four dark colours (Dark Bluish Grey plate 6 x
##             16, Black, Dark Blue, Dark Brown) selected: from the frame the
##             card shows it, its picture or its shape in its colour while the
##             picture comes (ThumbTile.sketch), never an empty square; the
##             picture comes within 8 s, and reads: a tenth of its tile drawn
##             at least (a plate 6 x 16 from its corner is a thin slab), lit (the
##             drawn part's mean luminance 0.2 at least). It was a dark empty
##             square for the Dark Bluish Grey 6 x 16 in a browser (1440in_05),
##             where the picture is a software frame of the whole model away.
##   welcome   Welcome back, signed in: the card no taller than what it holds,
##             under 1440 x 900's (its lower third stood empty, 1440in_02).
## With --phone (a phone, 390 x 844): the Wall tool's sheet says how to draw a
##   wall, and the status line under it does not say it again (390outlight_07).
## --pictures=DIR (not --out, the app's export): each case as it stands.
extends SceneTree

const SECRET := "omw2tdIRAw_rmazLbgwVfpLP4Av99GnU"
const DARK: Array = [["3027", 72, "Dark Bluish Grey Plate 6 x 16"], ["3001", 0, "Black Brick 2 x 4"],
	["3020", 272, "Dark Blue Plate 2 x 4"], ["3022", 308, "Dark Brown Plate 2 x 2"]]

var _main: Node
var _failures: int = 0
var _out: String = ""
var _phone: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("uxfixz_%s.png" % name)
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	_phone = OS.get_cmdline_user_args().has("--phone")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	if _phone:
		Phone._on = 1
		Phone._wide = false
		Input.emulate_touch_from_mouse = true
		await _wall_on_phone()
	else:
		await _desk()
	print("\nuxfixz: %d failures" % _failures)
	print("uxfixz: %s" % ("passed" if _failures == 0 else "FAILED"))
	quit(0 if _failures == 0 else 1)


func _desk() -> void:
	_main = load("res://src/main.tscn").instantiate()
	# As the page hands the app a ?together= link (main's --together).
	_main.set("_together_wanted", SECRET)
	root.add_child(_main)
	await _guest()
	await _owner()
	await _inspector()
	await _welcome()


func _counts() -> String:
	var counts: Label = _main.get("_counts") as Label
	return counts.text if counts != null else ""


## What the session's tab shows now: its guest question up, and where.
func _asking() -> Dictionary:
	var dialog: Control = _main.get("_together_dialog") as Control
	var invite: Dictionary = dialog.get("guest_invite") as Dictionary if dialog != null else {}
	var named: Dictionary = dialog.call("controls_by_name") if dialog != null else {}
	var field: Control = named.get("together_name_field") as Control
	var join: Button = named.get("together_guest_join") as Button
	return {"asked": not invite.is_empty() and dialog.is_visible_in_tree() and field != null
		and field.is_visible_in_tree(), "join": join != null and join.is_visible_in_tree() and not join.disabled,
		"words": str(invite.get("words", ""))}


func _guest() -> void:
	print("\n  guest: a Build together link opened signed out")
	for _n: int in 3000:
		await process_frame
		if bool(_main.get("_shown_marked")):
			break
	var first: Dictionary = _asking()
	var first_counts: String = _counts()
	await _shot("guest_first_frame")
	_check("from the frame the screen lifts on, the session's tab asks the guest's name over the invitation (\"%s\")"
		% str(first["words"]).left(60), bool(first["asked"]))
	_check("...Join the build there to press", bool(first["join"]))
	var lost: int = 0
	var bare: int = 0
	var started: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 6000:
		await process_frame
		if not bool(_asking()["asked"]):
			lost += 1
		if _counts().begins_with("Nothing built yet"):
			bare += 1
	_check("...and holds it for the next 6 s (%d frames without it)" % lost, lost == 0)
	_check("the status line never says \"Nothing built yet\" under it (%d frames did; first: \"%s\")" % [bare,
		first_counts], bare == 0 and not first_counts.begins_with("Nothing built yet"))
	await _shot("guest_after_6s")
	# Put away as Sign in instead does: the studio theirs alone.
	var dialog: Control = _main.get("_together_dialog") as Control
	if dialog != null:
		dialog.set("guest_invite", {})
	_main.set("_together_wanted", "")
	_main.set("_together_guest_link", "")
	if _main.get("_frame") != null:
		(_main.get("_frame").get("inspector") as Control).call("choose", "Inspector")
	await _frames(10)


func _owner() -> void:
	print("\n  owner: their own session, signed in")
	await SignInHelper.put_away_first_screen(_main)
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	account.email = "delivered+uxfixz@resend.dev"
	account._access = "probe"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.over_13 = true
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	await _frames(10)
	var together: Node = _main.get("_together")
	together.call("check_alone", [{"who": "0123abcd", "name": "Guest", "here": true}])
	# Its link as a started session's (check_alone begins one with none).
	together.set("link", "probe-owners-link")
	together.emit_signal("changed")
	_main.call("open_together")
	await _frames(30)
	var named: Dictionary = (_main.get("_together_dialog") as Control).call("controls_by_name")
	_check("the owner's session live and its tab open (owns %s)" % together.get("owns"),
		bool(together.get("live")) and bool(together.get("owns")))
	_check("...never asked what the others should call them (looked into: \"%s\")" % _main.get("_together_name_for"),
		str(_main.get("_together_name_for")) != "probe-owners-link" and not bool(_main.get("_together_name_wanted"))
		and not named.has("together_name_field"))
	await _shot("owner_session")
	# A member of somebody else's session: still looked into (the server asked
	# for their profile's name; the probe's has none to give, port 9).
	together.set("owns", false)
	together.set("link", "probe-members-link")
	together.emit_signal("changed")
	await _frames(20)
	_check("a member who joined somebody else's session is still looked into (\"%s\")" % _main.get("_together_name_for"),
		str(_main.get("_together_name_for")) == "probe-members-link")
	together.set("owns", true)
	together.set("live", false)
	together.emit_signal("changed")
	_main.call("_put_together_away")
	await _frames(20)


func _inspector() -> void:
	print("\n  inspector: dark parts' pictures")
	var world: BrickWorld = _main.get("_world") as BrickWorld
	var builder: Builder = _main.get("_builder") as Builder
	var frame: Node = _main.get("_frame")
	if frame == null:
		_check("the studio's frame is up", false)
		return
	var inspector: Control = frame.get("inspector") as Control
	inspector.call("choose", "Inspector")
	var placed: Array[int] = []
	for n: int in DARK.size():
		var part: Array = DARK[n]
		placed.append(world.add_brick(str(part[0]), int(part[1]),
			Transform3D(Basis.IDENTITY, Vector3(-200.0 + n * 140.0, -8.0, 0.0))))
	await _frames(20)
	for n: int in DARK.size():
		var part: Array = DARK[n]
		builder.select_brick(placed[n], false)
		var card: Control = inspector.get("card") as Control
		var tile: ThumbTile = card.get("_picture") as ThumbTile if card != null else null
		var started: int = Time.get_ticks_msec()
		# The frame the card first shows this part: its picture, or its shape
		# while the picture comes, never an empty square (the picture is a
		# software frame of the whole model away in a browser).
		var empty: int = -1
		while Time.get_ticks_msec() - started < 8000:
			await process_frame
			if tile == null or tile.part_id != str(part[0]) or tile.color_code != int(part[1]):
				continue
			if empty < 0:
				empty = 1 if tile.state != ThumbTile.State.READY and tile.sketch == null else 0
			if tile.state == ThumbTile.State.READY and tile.texture != null:
				break
		_check("%s: from the frame the card shows it, its picture or its shape there (%s)" % [part[2],
			"an empty square" if empty == 1 else "never empty" if empty == 0 else "not shown"], empty == 0)
		var seen: Dictionary = _read(tile)
		_check("%s: the Inspector's picture came (state %s, %.1f s)" % [part[2],
			ThumbTile.State.keys()[tile.state] if tile != null else "none",
			(Time.get_ticks_msec() - started) / 1000.0], tile != null and tile.state == ThumbTile.State.READY
			and tile.texture != null)
		# A plate 6 x 16 from its corner is a thin slab: a tenth of the tile.
		_check("%s: ...and reads: %.0f%% of its tile drawn, lit %.2f" % [part[2], float(seen["drawn"]) * 100.0,
			float(seen["lit"])], float(seen["drawn"]) >= 0.1 and float(seen["lit"]) >= 0.2)
		await _shot("inspector_%s" % str(part[2]).to_snake_case().replace(" ", "_"))
	builder.clear_selection()
	await _frames(6)


## How much of [param tile]'s picture is drawn, and how lit what is drawn is.
static func _read(tile: ThumbTile) -> Dictionary:
	if tile == null or tile.texture == null:
		return {"drawn": 0.0, "lit": 0.0}
	var image: Image = tile.texture.get_image()
	if image == null or image.is_empty():
		return {"drawn": 0.0, "lit": 0.0}
	image.convert(Image.FORMAT_RGBA8)
	var drawn: int = 0
	var lit: float = 0.0
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a > 0.5:
				drawn += 1
				lit += pixel.get_luminance()
	return {"drawn": float(drawn) / float(image.get_width() * image.get_height()),
		"lit": lit / float(maxi(drawn, 1))}


func _welcome() -> void:
	print("\n  welcome: Welcome back at a desk")
	_main.call("_welcome_back", [] as Array[ModelStore.Entry], false)
	await create_timer(4.0).timeout
	var start: Control = _main.get("_studio_start") as Control
	var card: PanelContainer = start.get("_card") as PanelContainer if start != null else null
	if not _check("Welcome back is up", card != null and card.is_visible_in_tree()):
		return
	# What it holds, in its scroll (StudioStart._column; since uxfixY the scroll
	# stands over a phone sheet's foot in the card).
	var column: Control = start.get("_column") as Control
	var held: float = column.get_combined_minimum_size().y + card.get_theme_stylebox("panel").get_minimum_size().y
	var room: float = (start as Control).size.y
	_check("its card is no taller than what it holds (%.0f tall, holding %.0f, in %.0f)" % [card.size.y, held, room],
		card.size.y <= ceilf(held) + 2.0)
	_check("...and stands in the middle of the window (%.0f above, %.0f below)" % [card.position.y,
		room - card.position.y - card.size.y], absf(card.position.y - (room - card.position.y - card.size.y)) <= 2.0)
	await _shot("welcome_back")
	start.call("close", "closed")
	await _frames(6)


func _wall_on_phone() -> void:
	print("\n  phone: the Wall tool's sheet says it once")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	await SignInHelper.put_away_first_screen(_main)
	var verbs: EditVerbs = _main.get("_verbs") as EditVerbs
	verbs.set_mode("wall")
	await _frames(40)
	var house: HouseTool = _main.get("_house") as HouseTool
	var shell: Node = _main.get("_phone")
	var told: String = str(house.page_state().get("told", "")) if house != null else ""
	var line: String = str(shell.call("status_words")) if shell != null else ""
	_check("the Wall tool's sheet is up, saying how to draw a wall (\"%s\")" % told.left(50),
		house != null and house.panel.is_visible_in_tree() and told.begins_with("Drag on the plate"))
	_check("...and the status line under it does not say it again (\"%s\")" % line,
		not line.contains("Drag on the plate") and not line.contains("round a corner"))
	await _shot("phone_wall")
	verbs.set_mode("select")
	await _frames(10)
