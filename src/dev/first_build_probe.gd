## A first visit's welcome and Build your first model in the studio's own
## places (firstbuild4), done as a person does it: every act a click or a tap
## sent to the window on the control the line names, every check what the
## app did. Signed in, nothing saved here or in the account:
##
##   (a) one welcome over an empty baseplate, never the example car (studio
##       start's rule for a new device): a dialog, a sheet under 600 units
##       across; three doors, Build your first model first, each whole in the
##       window and a fingertip tall on touch; no AI on it;
##   (b) Simple chosen at its foot (--simple) switches at once, the welcome up;
##   (c) Build your first model pressed: the car off, the house's plate, a
##       card beside the glow saying the one next thing to do, its Skip;
##   (d) each step: the control it names ringed where it lives, in a zone of
##       the frame, the ring clear of the model's room; a picture of the window;
##   (e) the house finished by pressing what the card names and the glowing
##       ghost alone, in 40 presses or fewer: every part standing, saved as the
##       person's own by their press of the Save on the card (uxaudit10 #1),
##       and it is kept as done;
##   (f) --skip: Skip ends it in one press, kept as skipped, and Help, Take
##       the tour brings it back.
##   (g) --car: Help, Take the tour over the example car untouched: the car
##       off, the house begun, and its tab names it.
##   (h) a part put down 4.5 studs off the glow is refused gently: nothing on
##       the plate, the part still in hand, the card saying the way back; and
##       at every step the card stands in the model's room beside the glow,
##       never on it, with no hint of the status line's own under it (uxaudit5
##       item 3).
##   (i) the end card offers Share it (the one primary) beside Keep building:
##       pressed, the house is published by link in the same press, not
##       listed, the link with Copy link and See its page, on the clipboard in
##       2 presses (3 on a phone), See its page opening it (firstshare);
##   (j) another model's first save offers Share it once in the bell's list,
##       which publishes it by link; its next save offers nothing.
##   (l) each press of the turn lesson's Rotate (the pointer on it, off the
##       model): the part in hand drawn on its glow in sight, turning there,
##       and a press short of it says how many more (uxaudit10 #4); a picture
##       after each press.
##   (m) what it tells the counter (guidecount): begun by the Welcome (n 1),
##       steps 1 to 9 with rising ms, done; and the beacon web/tally.js builds
##       of them (run in node, tests/fixtures/insights/guide_acts_check.mjs)
##       holds each as a row with its n and ms, every one kept by the server.
##       --skip-at=5: the house walked to the card's "Part 5 of 9", then Skip
##       and End guide: begun, steps 1 to 4, then skipped with n 5.
##   (n) the guide's own hand (guidefix, docs/APP_UX16.md F1): just after each
##       part goes down, the pointer where it pressed, no red refused part in
##       hand over it (a picture each); Rotate pressed once in the whole
##       house, each later part coming into the hand turned to its glow; the
##       colour asked once (never on a phone in Full, where colours are a
##       sheet of their own), later parts coming in their colour; the card's
##       box clear of the house's at every step; nine marks under "Part N of 9",
##       as many filled as parts stand; Undo's step named "Part 4 of 9", the
##       part it takes back.
##   (y) the house made the person's own (yourhouse, docs/APP_UX16.md unit 3):
##       after the eight parts, "Choose your roof" with six swatches on the
##       card, a press painting all four slopes (--roof=CODE, 1 blue by
##       default); then "Add something of your own", four chips and each
##       part's glow, the chip putting its part in hand turned and coloured,
##       the glow taking it (--own=door|window|chimney|flowers); nine parts
##       in all, their list printed ("parts: ..."), so two runs choosing
##       differently give two different houses. At Save the view turns once
##       round the house in about two seconds (a picture of its middle), and
##       comes back where it began, the end card standing still beside it
##       all the while (motionfix); the end card's head is a title. --calm:
##       Settings' Reduce motion on, and no turn. --stay: the end card still
##       up at 120 s.
##
##   PROBE_SIZE=1280x800 tools/probe.sh first_build_probe -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh first_build_probe -- --pictures=DIR      a phone
##   PROBE_SIZE=1280x800 tools/probe.sh first_build_probe -- --simple --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh first_build_probe -- --light --pictures=DIR
##   PROBE_SIZE=1280x800 tools/probe.sh first_build_probe -- --skip
##   PROBE_SIZE=1280x800 tools/probe.sh first_build_probe -- --skip-at=5
##   PROBE_SIZE=1280x800 tools/probe.sh first_build_probe -- --friend [--together-api=http://127.0.0.1:PORT]
##       (i') Build it with a friend in place of Share it (reds10): the card put
##       away, Build together open, and against a relay holding the together
##       tables (.env read) a session started on the house, its link copied
##   PROBE_SIZE=1280x800 tools/probe.sh first_build_probe -- --village --pictures=DIR
##       (i'') Put it in the village in place of Share it (village): published
##       by link to the account, placed, the card saying its plot and the
##       founder's number, See it in the village opening the page at the house
##   godot --path . --resolution 1280x800 --script src/dev/first_build_probe.gd -- --pictures=DIR
##
## No network: studio_start_probe's FakeShared answers. Its data folder must
## hold no saved model (tools/probe.sh gives each run its own). One PASS or
## FAIL line per check; it exits 1 on any FAIL.
extends "res://src/dev/studio_start_probe.gd"

const MOST_PRESSES := 40
## (y) The roof's swatches the card offers.
const ROOFS_WANTED: Array[int] = [4, 1, 2, 70, 72, 14]
## Words a welcome for somebody new never says (NEXTGEN 6: no AI offered).
const NO_AI: Array[String] = ["assistant", "Claude", " AI", "Describe"]

var _size: String = ""
var _touch: bool = false
var _tag: String = ""
## --friend: the end's Build it with a friend pressed, not Share it (reds10);
## --together-api=URL: against that relay, signed in for real.
var _friend: bool = false
var _together_api: String = ""
## --village: the end's Put it in the village pressed, not Share it (village).
var _village: bool = false
## --skip-at=N: the house walked to the card's "Part N of 9", then skipped (m).
var _skip_at: int = 0
## (y) The roof's colour chosen and the part of their own (--roof=, --own=);
## --calm: Settings' Reduce motion on; --stay: the end card waited 120 s.
var _roof: int = 1
var _own: String = "door"
var _calm: bool = false
var _stay: bool = false


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var simple: bool = false
	var light: bool = false
	var skip: bool = false
	var car: bool = false
	for given: String in OS.get_cmdline_user_args():
		if given == "--car":
			car = true
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		elif given == "--simple":
			simple = true
		elif given == "--light":
			light = true
		elif given == "--skip":
			skip = true
		elif given == "--friend":
			_friend = true
		elif given == "--village":
			_village = true
		elif given.begins_with("--together-api="):
			_together_api = given.substr("--together-api=".length())
		elif given.begins_with("--skip-at="):
			_skip_at = int(given.substr("--skip-at=".length()))
		elif given.begins_with("--roof="):
			_roof = int(given.substr("--roof=".length()))
		elif given.begins_with("--own="):
			_own = given.substr("--own=".length())
		elif given == "--calm":
			_calm = true
		elif given == "--stay":
			_stay = true
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	_touch = mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if _touch else 0
	_size = "%dx%d" % [window.x, window.y]
	_tag = "%d_%s%s" % [window.x, "light" if light else "dark", "_simple" if simple else ""]
	print("first_build_probe: a %s window, %s, %s" % [_size, "a phone" if _touch else "a desktop",
		"Simple" if simple else "Full"])
	if light:
		BwTheme.set_dark(self, false)
	if DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR) and not DirAccess.get_files_at(ModelStore.SAVE_DIR).is_empty():
		_check(false, "a data folder with no saved model: run it through tools/probe.sh")
		_finish()
		return
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", _fake())
	_main.set("start_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	# (y) Motion as a person's window has it (a window under Xvfb may say
	# the OS asks for less); --calm, Settings' Reduce motion on.
	BwTheme.reduce_override = 0
	if _calm:
		ShellPrefs.put("reduce_motion", true)
	# Light as a person chooses it (View, Theme, Light): the app's start puts
	# the theme it keeps back over BwTheme.set_dark, so --light alone drew dark.
	if light:
		(_main.get("_shell") as Shell).run("theme_light")
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	account.email = "delivered+firstbuild-app@resend.dev"
	account.user_id = "00000000-0000-4000-8000-0000005ad1f8"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	var welcome: RefCounted = null
	for _n: int in 900:
		await process_frame
		welcome = _main.get("_welcome_shown")
		if welcome != null and bool(welcome.call("is_open")):
			break
	await _a_while(30)
	await _settle()
	var up: bool = welcome != null and bool(welcome.call("is_open"))
	var world: BrickWorld = _main.get("_world")
	var plate: int = (_main.get("_store") as ModelStore).scenery.size()
	_check(up and not bool(_main.call("car_untouched")) and world.brick_count() <= plate,
		"(a) %s: the welcome is up over an empty baseplate, never the example car (%d parts)"
		% [_size, world.brick_count() - plate])
	if not up:
		_finish()
		return
	await _the_welcome(welcome)
	await _picture("%s_01_welcome.png" % _tag)
	var named: Dictionary = welcome.call("controls_by_name")
	if simple:
		await _press_now(named["start_simple"])
		await _a_while(40)
		_check(StringName(_main.call("controls_layer")) == &"simple" and bool(welcome.call("is_open")),
			"(b) Simple chosen on it: switched, the welcome still up (%s)" % _main.call("controls_layer"))
		await _settle()
		await _picture("%s_02_simple_chosen.png" % _tag)
		named = welcome.call("controls_by_name")
	var shell: Shell = _main.get("_shell")
	var guide: FirstBuild = shell.first_build
	if car:
		# Help, Take the tour over the example car untouched (a check's
		# browser, a device that skipped the welcome): the car comes off for
		# the house, and the tab names the house too.
		welcome.call("put_away")
		await _a_while(20)
		_main.call("_open", "res://models/car.ldr")
		_main.set("_sample_untouched", true)
		await _a_while(60)
		_check(bool(_main.call("car_untouched")), "(g) the example car open, untouched")
		shell.run("tour")
		for _n: int in 240:
			await process_frame
			if guide.is_running():
				break
		await _a_while(30)
		_check(guide.is_running(), "...Help, Take the tour over it begins the house (%s)" % guide.step_name())
		await _the_name_shown(shell)
		await _picture("%s_02_tour_over_car.png" % _tag)
		_finish()
		return
	await _press_now(named["welcome_guide"])
	for _n: int in 240:
		await process_frame
		if guide.is_running() and not guide.said().get("lit", "").is_empty():
			break
	await _a_while(20)
	_check(guide.is_running() and not bool(welcome.call("is_open")) and not bool(_main.call("car_untouched")),
		"(c) Build your first model pressed: the welcome away, the house begun")
	var card: Rect2 = guide.said().get("card", Rect2())
	var model_room: Rect2 = _main.call("_model_rect")
	_check(card.has_area() and model_room.grow(1.0).encloses(card),
		"...its card on the plate beside the glow, inside the model's room (%s in %s, %s)"
		% [card, model_room, guide.said().get("side")])
	_one_instruction(shell, "(c)")
	await _the_name_shown(shell)
	if skip:
		await _skip_and_back(guide, shell)
		_finish()
		return
	await _the_house(guide, shell)
	_finish()


## (a) The welcome: a dialog or a sheet by the window, three doors in order,
## each whole and a fingertip tall on touch, no AI.
func _the_welcome(welcome: RefCounted) -> void:
	var dialog: BwDialog = welcome.get("dialog")
	var narrow: bool = BwTheme.narrow(root.get_visible_rect().size.x / BwTheme.surface_scale_now())
	_check((dialog is BwSheet) == narrow, "...a %s, as the window is %s" % [
		"sheet" if dialog is BwSheet else "dialog", "a phone's" if narrow else "a desktop's"])
	var named: Dictionary = welcome.call("controls_by_name")
	var room: Rect2 = root.get_visible_rect()
	var order: Array = []
	var whole: bool = true
	var tall: bool = true
	for key: String in ["welcome_guide", "welcome_blank", "welcome_open"]:
		var door: Control = named.get(key)
		if door == null or not door.is_visible_in_tree():
			whole = false
			continue
		order.append([door.get_global_rect().position.y, key])
		whole = whole and room.grow(0.5).encloses(door.get_global_rect())
		tall = tall and (not _touch or door.size.y >= 44.0)
	order.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	_check(order.size() == 3 and str(order[0][1]) == "welcome_guide",
		"...three doors, Build your first model first (%s)" % ", ".join(order.map(func(o: Array) -> String: return str(o[1]))))
	_check(whole and tall, "...each whole in the window%s" % (" and a fingertip tall" if _touch else ""))
	var words: PackedStringArray = []
	for label: Node in dialog.find_children("*", "Label", true, false):
		words.append((label as Label).text)
	var said: String = " ".join(words)
	var ai: Array = NO_AI.filter(func(word: String) -> bool: return said.contains(word))
	_check(ai.is_empty(), "...no AI on it (%s)" % (", ".join(ai) if not ai.is_empty() else "none"))


## The house's name on its tab (a phone's top bar) from the first step, not
## only once it is saved: the tab stood empty, a dot and a × (the lead,
## 12-07).
func _the_name_shown(shell: Shell) -> void:
	await _settle()
	var field: LineEdit = shell.bar.get("_name")
	var shown: Label = field.get_node_or_null(^"shown_name") as Label if field != null else null
	var said: String = ""
	var drawn: bool = false
	# Simple's bar on a phone shows no model's name (SimpleLayer: no File, no
	# name): the house is named all the same.
	if (shown == null or not shown.is_visible_in_tree()) and (field == null or not field.is_visible_in_tree()) \
			and StringName(_main.call("controls_layer")) == &"simple" and _touch:
		var title: String = (_main.get("_store") as ModelStore).title
		_check(title.begins_with(FirstBuild.MODEL_NAME.left(6)),
			"...the house named from the first step (\"%s\"; Simple's bar on a phone shows no name)" % title)
		return
	if shown != null and shown.is_visible_in_tree():
		said = shown.text
		drawn = shown.get_theme_color("font_color").a > 0.5 and shown.modulate.a > 0.5
	elif field != null and field.is_visible_in_tree():
		said = field.text
		drawn = field.get_theme_color("font_color").a > 0.5
	_check(said.begins_with(FirstBuild.MODEL_NAME.left(6)) and drawn,
		"...the tab names the house from the first step (\"%s\", drawn %s; the field \"%s\", focused %s, %s wide)"
		% [said, drawn, field.text if field != null else "", field.has_focus() if field != null else false,
		field.size.x if field != null else 0.0])
	if shown != null and not drawn:
		print("     the tab's words: colour %s, modulate %s, self %s, field modulate %s, rect %s, field colour %s"
			% [shown.get_theme_color("font_color"), shown.modulate, shown.self_modulate, field.modulate,
			shown.get_global_rect(), field.get_theme_color("font_color")])


## (f) Skip asks once ("End the guide?", End guide and Keep going): a stray
## press ends nothing (uxaudit9 #10, a walk's click round the card the third
## time); Keep going puts the step back. End guide: kept as skipped, the card
## saying so with Bring it back for FirstBuild.BACK_MS, which a part put down
## meanwhile no longer takes away (the click a person was about to make took
## it), and which puts the guide back at its step; left alone the card goes,
## the status line saying the way back; Help, Take the tour again.
func _skip_and_back(guide: FirstBuild, shell: Shell) -> void:
	var at: int = guide.step_index()
	var card: Control = guide.get("_callout")
	await _press_now(guide.controls_by_name()["first_build_skip"])
	await _a_while(10)
	var named: Dictionary = guide.controls_by_name()
	_check(guide.is_running() and guide.asking() and str(guide.said().get("words")).begins_with("End the guide?")
		and named.has("first_build_end") and named.has("first_build_go_on") and not named.has("first_build_skip"),
		"(f) Skip asks once, the guide still on at its step (%s; \"%s\"; %s)"
		% [guide.step_name(), guide.said().get("words"), named.keys()])
	# A busy device's frame of 4 s takes none of the question's while: its clock
	# is the person's (FirstBuild._seen), each frame 50 ms of it at most.
	var asked_was: int = int(guide.get("_asked_seen"))
	OS.delay_msec(4000)
	await _a_while(3)
	var asked_took: int = int(guide.get("_asked_seen")) - asked_was
	_check(guide.asking() and asked_took < 1000,
		"...a 4 s frame took %d ms of the question's %d s, which is still up" % [asked_took, FirstBuild.ASK_MS / 1000])
	await _settle()
	await _picture("%s_f0_asked.png" % _tag)
	if named.has("first_build_go_on"):
		await _press_now(named["first_build_go_on"])
		await _a_while(10)
	_check(guide.is_running() and not guide.asking() and guide.step_index() == at
		and guide.controls_by_name().has("first_build_skip"),
		"...Keep going: the step's own words again (\"%s\"), Skip back" % guide.said().get("words"))
	await _press_now(guide.controls_by_name()["first_build_skip"])
	await _a_while(10)
	named = guide.controls_by_name()
	if named.has("first_build_end"):
		await _press_now(named["first_build_end"])
		await _a_while(10)
	named = guide.controls_by_name()
	_check(not guide.is_running() and str(ShellPrefs.value("first_build")) == "skipped"
		and card.visible and named.has("first_build_back"),
		"...End guide ends it, kept as skipped, the card saying so with Bring it back (%s; card %s; %s)"
		% [ShellPrefs.value("first_build"), card.visible, named.keys()])
	# And Bring it back's while, the same.
	var back_was: int = int(guide.get("_back_seen"))
	OS.delay_msec(4000)
	await _a_while(3)
	var back_took: int = int(guide.get("_back_seen")) - back_was
	_check(card.visible and back_took < 1000 and guide.controls_by_name().has("first_build_back"),
		"...a 4 s frame took %d ms of Bring it back's %d s, which is still on the card" % [back_took, FirstBuild.BACK_MS / 1000])
	await _settle()
	await _picture("%s_f1_skipped.png" % _tag)
	# The part the hand was about to put down, put down: Bring it back stays.
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var before: int = world.brick_count()
	var target: Dictionary = guide.target(at)
	if not target.is_empty():
		var place: Vector3 = (target["at"] as Transform3D).origin
		builder.held_part = str(target["part"])
		builder.update_preview(place + Vector3(0.0, 2000.0, 0.0), Vector3.DOWN)
		builder.place()
		await _a_while(10)
	_check(world.brick_count() > before and card.visible and guide.controls_by_name().has("first_build_back"),
		"...a part put down meanwhile (%d parts, was %d): Bring it back still there" % [world.brick_count(), before])
	named = guide.controls_by_name()
	if named.has("first_build_back"):
		await _press_now(named["first_build_back"])
		await _a_while(20)
	_check(guide.is_running() and str(ShellPrefs.value("first_build")) == "",
		"...Bring it back: the guide again (at part %d, was %d), no longer kept as skipped (\"%s\")"
		% [guide.step_index() + 1, at + 1, ShellPrefs.value("first_build")])
	await _settle()
	await _picture("%s_f2_brought_back.png" % _tag)
	# Skipped again and left alone: the card goes after its while, and the
	# status line says the way back.
	await _press_now(guide.controls_by_name()["first_build_skip"])
	await _a_while(10)
	await _press_now(guide.controls_by_name()["first_build_end"])
	# Its while is the person's clock (FirstBuild._seen: a frame counts 50 ms at
	# most), never shorter than the wall's: waited for until the card goes,
	# up to six times the while on a slow window.
	var offered: int = Time.get_ticks_msec()
	var until: int = offered + FirstBuild.BACK_MS * 6
	while Time.get_ticks_msec() < until and card.visible:
		await process_frame
	var stood: int = Time.get_ticks_msec() - offered
	await _a_while(5)
	var line: String = str(shell.bar.status_text())
	_check(not guide.is_running() and not card.visible and not guide.controls_by_name().has("first_build_back")
		and stood >= FirstBuild.BACK_MS and str(guide.get("_back_ended")) == "time",
		"...left alone, the card goes after its %d s, never sooner (it stood %.1f s; card %s; went for \"%s\")"
		% [FirstBuild.BACK_MS / 1000, stood / 1000.0, card.visible, guide.get("_back_ended")])
	_check(line.contains("Take the tour brings it back"), "...and the status line says the way back: \"%s\"" % line)
	await _picture("%s_f3_line.png" % _tag)
	shell.run("tour")
	await _a_while(30)
	# The part put down above is work the tour's new plate asks about first.
	if not guide.is_running():
		var asked: BwDialog = BwDialog.newest()
		if asked != null:
			asked.close(BwDialog.Result.EXTRA if asked.extra_button().visible else BwDialog.Result.PRIMARY)
	await _a_while(60)
	_check(guide.is_running(), "...and Help, Take the tour brings it back (%s)" % guide.step_name())
	# (m) Told: begun by the Welcome, each End guide with its step, Bring it
	# back no new beginning, Help's tour begun by Help (n 3).
	var told: Array = guide.told.map(func(one: Array) -> String: return "%s:%d" % [str(one[0]).trim_prefix("studio.guide_"), one[1]])
	_check(told.size() >= 4 and told[0] == "begun:1" and told[-1] == "begun:3" and told.count("begun:1") == 1
		and told.filter(func(one: String) -> bool: return one.begins_with("skipped:")).size() == 2,
		"(m) told: begun by the Welcome, skipped twice with the step, Bring it back no beginning, the tour begun by Help (%s)"
		% " ".join(told))


## (l) After a press of the turn lesson's control (the pointer on it, off the
## model): the part in hand drawn on its glow, inside the model's room, and
## while it does not match yet the card saying how many more (uxaudit10 #4:
## the hand was drawn under the pointer alone, nowhere on screen, and the
## words stayed the same till the third press matched). "" when so, else what
## was seen. Read off the builder and the card, as the app shows them.
func _turn_seen(guide: FirstBuild, camera: Camera3D, before: String) -> String:
	var builder: Builder = _main.get("_builder")
	var at: int = guide.step_index()
	var target: Dictionary = guide.target(at)
	var said: Dictionary = guide.said()
	var model: Rect2 = _main.call("_model_rect")
	var drawn: bool = builder.has_preview()
	var where: Transform3D = builder.ghost_transform()
	var on_glow: bool = drawn and not target.is_empty() \
		and where.origin.distance_to((target["at"] as Transform3D).origin) < 0.5
	var in_sight: bool = on_glow and not camera.is_position_behind(where.origin) \
		and model.has_point(camera.unproject_position(where.origin))
	var words: String = str(said.get("words"))
	var still: bool = str(said.get("lesson")) == "turn"
	var told: bool = not still or (words != before and (words.contains("once more") or words.contains("more times")))
	if in_sight and told:
		return ""
	return "part %d: drawn %s, on its glow %s, in sight %s; \"%s\" after \"%s\"" % [at + 1, drawn, on_glow,
		in_sight, words, before]


## (d), (e) The house, one press at a time on what the line names.
func _the_house(guide: FirstBuild, shell: Shell) -> void:
	var camera: Camera3D = _main.get("_camera")
	var presses: int = 0
	var seen: Dictionary = {}
	var over: PackedStringArray = []
	var unnamed: PackedStringArray = []
	var off_room: PackedStringArray = []
	var on_glow: PackedStringArray = []
	var unseen: PackedStringArray = []
	var squeezes: PackedStringArray = []
	var skip_near: PackedStringArray = []
	var nearest_skip: float = INF
	var refused_once: bool = false
	var turns_seen: int = 0
	var turns_wrong: PackedStringArray = []
	# (n) the guide's own hand.
	var builder: Builder = _main.get("_builder")
	var red_after: PackedStringArray = []
	var hand_after: PackedStringArray = []
	var puts: int = 0
	var colours_asked: Dictionary = {}
	var on_house: PackedStringArray = []
	var squeezed_on: PackedStringArray = []
	var marks_wrong: PackedStringArray = []
	var undo_said: String = ""
	# The framing: where the card stands beside the house (a desk), its
	# footprint about FirstBuild.FILL of the free width at every step, and one
	# frame for the whole guide (the camera's target never moves between parts).
	var fills: PackedStringArray = []
	var fill_off: PackedStringArray = []
	var framed: Array = []
	var moved: PackedStringArray = []
	var beside_card: bool = false
	# (y) the two last steps: the six swatches and the four chips offered, and
	# the four glows up while the chips are.
	var roof_offered: bool = false
	var own_offered: bool = false
	var own_glows: int = 0
	while presses < MOST_PRESSES:
		await _a_while(16)
		var said: Dictionary = guide.said()
		var lesson: String = str(said.get("lesson"))
		if lesson == "end" or not guide.is_running():
			break
		# --skip-at: the card at that part, past Undo's lesson (m).
		if _skip_at > 0 and int(guide.call("_step_said")) == _skip_at and lesson not in ["undo", "back"]:
			await _skipped_at(guide)
			return
		var model: Rect2 = _main.call("_model_rect")
		var ring: Control = guide.get("_ring")
		# A phone's sheets rise over the model by design (phone.png): a
		# control ringed inside an open one is in its place, not over it.
		var in_sheet: bool = false
		var lit_now: Control = guide.get("lit")
		var phone: Node = _main.get("_phone")
		if phone != null and lit_now != null:
			var phone_named: Dictionary = phone.call("controls_by_name")
			for key: String in phone_named:
				if key.begins_with("phone_panel_") and (phone_named[key] as Node).is_ancestor_of(lit_now):
					in_sheet = true
		# Simple's round buttons float over the model's foot by design
		# (SimpleLayer: Undo and Redo by the thumb, Rotate, Copy and Delete):
		# its Rotate ringed there, on a phone, is in its place.
		var simple_now: Node = _main.get("_simple")
		if simple_now != null and lit_now != null and lit_now.get_parent() == simple_now \
				and str(lit_now.name) in ["simple_turn", "simple_undo", "simple_redo", "simple_copy", "simple_delete"]:
			in_sheet = true
		if ring.visible and not in_sheet and model.grow(-4.0).intersects(Rect2(
				ring.get_global_rect().position + ring.get("rect").position, ring.get("rect").size)):
			over.append("%s ring %s" % [lesson, ring.get("rect")])
		# The card: inside the model's room, beside the glow and never on it.
		var card: Rect2 = said.get("card", Rect2())
		var glow: Rect2 = said.get("glow", Rect2())
		if card.has_area() and not model.grow(1.0).encloses(card):
			off_room.append("%s card %s" % [lesson, card])
		# Where no side holds it whole (a phone's room over a sheet at half),
		# it may cover the glow's edge, never most of it.
		var squeezed: bool = bool(said.get("squeezed", false))
		if squeezed and not seen.has("%s_%d" % [lesson, guide.step_index()]):
			squeezes.append(lesson)
		if card.has_area() and glow.has_area() and lesson not in ["save", "end", "undo"]:
			var covered: float = card.intersection(glow).get_area() / maxf(glow.get_area(), 1.0)
			if (covered > 0.0 and not squeezed) or covered > 0.5:
				on_glow.append("%s card %s glow %s (%d%% covered)" % [lesson, card, glow, roundi(covered * 100.0)])
		if not card.has_area():
			unseen.append(lesson)
		# Skip never within Callout.MIN_AWAY points of the glow (uxaudit8 #1;
		# the lead, 12-11): a click meant for the glow never ends the guide.
		var skip: Rect2 = said.get("skip", Rect2())
		if skip.has_area() and glow.has_area() and lesson not in ["save", "end", "undo"]:
			var apart: float = _apart(skip, glow)
			var need: float = FirstBuild.Callout.MIN_AWAY * float(said.get("points", 1.0)) - 1.0
			nearest_skip = minf(nearest_skip, apart / float(said.get("points", 1.0)))
			if apart < need:
				skip_near.append("%s skip %s glow %s (%d apart)" % [lesson, skip, glow, roundi(apart)])
		var key: String = "%s_%d" % [lesson, guide.step_index()]
		if lesson == "colour":
			colours_asked[guide.step_index()] = true
		if lesson == "undo" and undo_said.is_empty():
			undo_said = str(said.get("step"))
		# The card's box clear of the house's, all eight parts' (n). Where no
		# side holds it whole (a phone's sheet risen over the model), it may
		# cover some: said, not failed.
		var house: Rect2 = _house_box(guide, camera)
		if card.has_area() and house.has_area() and card.intersects(house) and lesson not in ["end"]:
			if squeezed:
				squeezed_on.append(key)
			else:
				on_house.append("%s card %s house %s" % [key, card, house])
		if lesson not in ["save", "end"] and (int(said.get("marks", -1)) != guide.standing()
				or int(said.get("of", 0)) != FirstBuild.PARTS):
			marks_wrong.append("%s %s of %s filled, %d standing" % [key, said.get("marks", "none"), said.get("of", "none"),
				guide.standing()])
		if not seen.has(key):
			var aim: Array = [camera.get("_target_focus"), camera.get("_target_distance"), camera.get("_target_pitch"),
				camera.get("_target_frame")]
			if framed.is_empty():
				framed = aim
			elif (aim[0] as Vector3).distance_to(framed[0]) > 0.5 or absf(float(aim[1]) - float(framed[1])) > 0.5 \
					or absf(float(aim[2]) - float(framed[2])) > 0.001 or not (aim[3] as Basis).is_equal_approx(framed[3]):
				moved.append("%s (focus %s, distance %.1f)" % [key, aim[0], aim[1]])
			var strip: Rect2 = guide.call("_card_room")
			beside_card = strip.has_area() and strip.position.x > model.position.x + 1.0
			var free: float = model.size.x - (strip.size.x if beside_card else 0.0)
			var fill: float = _footprint_width(guide, camera) / maxf(free, 1.0)
			fills.append("%s %.2f" % [key, fill])
			if beside_card and absf(fill - FirstBuild.FILL) > 0.05:
				fill_off.append("%s %.2f" % [key, fill])
		if not seen.has(key):
			seen[key] = true
			await _settle()
			await _picture("%s_%02d_%s.png" % [_tag, seen.size() + 2, key])
			print("     step %s: \"%s\" ringed %s" % [key, said.get("words"), said.get("lit")])
			_one_instruction(shell, "...at %s" % key)
		if lesson == "put" and not refused_once:
			refused_once = true
			await _refused_off_the_glow(guide, camera)
			continue
		if lesson in ["roof_colour", "own"]:
			# (y) The two last steps: a swatch, then a chip, each on the card,
			# pressed once its answers have settled (FirstBuild.ANSWERS_SETTLE_MS).
			var named_now: Dictionary = guide.controls_by_name()
			var choice: String = ("first_build_roof_%d" % _roof) if lesson == "roof_colour" else "first_build_own_" + _own
			if lesson == "roof_colour":
				roof_offered = ROOFS_WANTED.all(func(code: int) -> bool:
					return named_now.has("first_build_roof_%d" % code))
			else:
				own_offered = ["door", "window", "chimney", "flowers"].all(func(one: String) -> bool:
					return named_now.has("first_build_own_" + one)) and guide.offers().size() == 4
				own_glows = (guide.get("_offer_ghosts") as Array).filter(func(one: MeshInstance3D) -> bool:
					return one.visible).size()
			var settle_until: int = Time.get_ticks_msec() + FirstBuild.ANSWERS_SETTLE_MS + 100
			while Time.get_ticks_msec() < settle_until:
				await process_frame
			var pressed: Control = guide.controls_by_name().get(choice)
			if pressed == null:
				unnamed.append(lesson)
				await _a_while(30)
				if unnamed.size() > 4:
					break
				continue
			await _press_now(pressed)
		elif lesson in ["put", "again", "across", "same", "roof", "round", "back", "refused", "own_put"]:
			var box: AABB = guide.target(guide.step_index()).get("box", AABB())
			var at: Vector2 = camera.unproject_position(box.get_center() + Vector3(0, box.size.y * 0.3, 0))
			var standing_was: int = guide.standing()
			await _click_at(at)
			# Just after it goes down, the pointer still where it pressed: no
			# red part in hand drawn over it (n).
			await _a_while(6)
			if guide.standing() > standing_was:
				puts += 1
				await _settle()
				await _picture("%s_put_%d.png" % [_tag, puts])
				if builder.has_preview() and not builder.can_place():
					red_after.append("part %d at %s" % [standing_was + 1, builder.ghost_transform().origin])
				# Nor any hand but one drawn on the next glow.
				var next: Dictionary = guide.target(guide.step_index())
				if builder.has_preview() and (next.is_empty() or builder.ghost_transform().origin.distance_to(
						(next["at"] as Transform3D).origin) > 0.5):
					hand_after.append("part %d at %s" % [standing_was + 1, builder.ghost_transform().origin])
		elif lesson == "save":
			# Its Save is on the card, the card's primary (uxaudit10 #1): no ring
			# far away, the press on the card itself.
			var save: Control = guide.controls_by_name().get("first_build_save")
			if save == null:
				unnamed.append(lesson)
				await _a_while(30)
				if unnamed.size() > 4:
					break
				continue
			await _press_now(save)
			await _watch_turn(guide)
		else:
			var lit: Control = guide.get("lit")
			if lit == null or not lit.is_visible_in_tree():
				unnamed.append(lesson)
				await _a_while(30)
				if unnamed.size() > 4:
					break
				continue
			await _press_now(lit)
			if lesson == "turn":
				await _a_while(12)
				var turned: String = _turn_seen(guide, camera, str(said.get("words")))
				turns_seen += 1
				await _settle()
				await _picture("%s_turn_press_%d.png" % [_tag, turns_seen])
				if not turned.is_empty():
					turns_wrong.append(turned)
		presses += 1
		await _a_while(12)
	_check(over.is_empty(), "(d) no ring over the model (%s)" % (", ".join(over) if not over.is_empty() else "none"))
	_check(off_room.is_empty() and unseen.is_empty(),
		"...the card in the model's room at every step (outside: %s; not shown: %s)"
		% [", ".join(off_room) if not off_room.is_empty() else "none", ", ".join(unseen) if not unseen.is_empty() else "none"])
	_check(on_glow.is_empty(), "...beside the glow, never over it (%s; squeezed by a sheet at: %s)"
		% [", ".join(on_glow) if not on_glow.is_empty() else "none",
		", ".join(squeezes) if not squeezes.is_empty() else "no step"])
	_check(skip_near.is_empty() and nearest_skip < INF,
		"...Skip at least %d points from the glow at every step (nearest %.0f; %s)" % [
		roundi(FirstBuild.Callout.MIN_AWAY), nearest_skip, ", ".join(skip_near) if not skip_near.is_empty() else "none nearer"])
	_check(turns_seen >= 1 and turns_wrong.is_empty(),
		("(l) each of %d presses of the turn: the part in hand drawn on its glow in sight, the pointer on the "
		+ "button, and a press short of the glow says how many more (%s)")
		% [turns_seen, " | ".join(turns_wrong) if not turns_wrong.is_empty() else "all"])
	_check(puts >= FirstBuild.PARTS and red_after.is_empty(),
		"(n) just after each of %d parts went down, the pointer where it pressed: no red part in hand over it (%s)"
		% [puts, ", ".join(red_after) if not red_after.is_empty() else "none red"])
	_check(hand_after.is_empty(), "...and no hand drawn there at all but on the next glow (%s)"
		% (", ".join(hand_after) if not hand_after.is_empty() else "hidden or on its glow"))
	_check(turns_seen == 1, "...Rotate pressed once in the whole house (%d), each later part in hand turned to its glow" % turns_seen)
	# On a phone in Full every part comes in its colour, the first too: its
	# colours are a sheet of their own, and part 1 opened two (yourhouse).
	var phone_full: bool = _main.get("_phone") != null and StringName(_main.call("controls_layer")) != &"simple"
	_check(colours_asked.size() == (0 if phone_full else 1),
		"...the colour asked %s, at part %s; %s (asked at %d steps)" % ["never" if phone_full else "once",
		", ".join(colours_asked.keys().map(func(n: int) -> String: return str(n + 1))),
		"every part comes in its colour, so no part opens a second sheet" if phone_full
		else "later parts come in their colour", colours_asked.size()])
	_check(on_house.is_empty(), "...the card's box clear of the house's at every step (%s; over it with a sheet up: %s)"
		% [" | ".join(on_house) if not on_house.is_empty() else "clear",
		", ".join(squeezed_on) if not squeezed_on.is_empty() else "none"])
	_check(marks_wrong.is_empty(), "...nine marks under the step, as many filled as parts stand (%s)"
		% (" | ".join(marks_wrong) if not marks_wrong.is_empty() else "each step"))
	_check(undo_said == "Part 4 of 9", "...Undo's step names the part it takes back (\"%s\")" % undo_said)
	if beside_card:
		_check(fill_off.is_empty() and not fills.is_empty(),
			"...the house's footprint about %.2f of the free width beside the card (FirstBuild.FILL) at every step (%s)"
			% [FirstBuild.FILL, ", ".join(fills)])
		_check(moved.is_empty(), "...one frame for the whole guide: the camera's aim never moved between parts (%s)"
			% (", ".join(moved) if not moved.is_empty() else "still"))
	else:
		print("     framing, the card over the house: footprint over the room's width %s; aim moved at %s"
			% [", ".join(fills), ", ".join(moved) if not moved.is_empty() else "none"])
	_check(refused_once, "(h) a place off the glow was tried")
	_check(unnamed.is_empty(), "...every step's control ringed where it lives (%s)" % (
		", ".join(unnamed) if not unnamed.is_empty() else "all"))
	var store: ModelStore = _main.get("_store")
	_check(guide.step_name() == "end" and guide.standing() == FirstBuild.PARTS,
		"(e) the house finished in %d presses (at most %d): %d of %d standing, at \"%s\"" % [presses, MOST_PRESSES,
		guide.standing(), FirstBuild.PARTS, guide.step_name()])
	_check(not store.has_unsaved_work() and store.title.begins_with(FirstBuild.MODEL_NAME)
		and FileAccess.file_exists(ModelStore.saved_path(store.title)),
		"...saved as the person's own by their Save (\"%s\")" % store.title)
	_check(str(ShellPrefs.value("first_build")) == "done", "...kept as done (%s)" % ShellPrefs.value("first_build"))
	var wanted: Array = [[FirstBuild.BEGUN, FirstBuild.BY_WELCOME]]
	for n: int in range(1, FirstBuild.PARTS + 1):
		wanted.append([FirstBuild.STEP, n])
	wanted.append([FirstBuild.DONE, 1])
	_told_as(guide.told, wanted, "(m) done")
	await _settle()
	await _picture("%s_%02d_end.png" % [_tag, seen.size() + 3])
	await _yours(guide, roof_offered, own_offered, own_glows)
	if _friend:
		await _friend_the_house(guide, seen.size() + 4)
		return
	if _village:
		await _village_the_house(guide, seen.size() + 4)
		return
	await _share_the_house(guide, store, seen.size() + 4)


## (y) What the view did after Save: each share of the turn seen, how long it
## went (ms, -1 none), the share its middle picture was taken at, and the yaw
## before it and after.
var _turn_shares: Array[float] = []
var _turn_ms: int = -1
var _turn_pictured: float = -1.0
var _turn_yaw: Array[float] = []
## (y) The end card's place on the screen at each frame of the turn from a
## tenth of it in (its words laid out by then), and how far it went from
## the first of them, in pixels.
var _turn_card: Array[Vector2] = []
var _turn_card_moved: float = 0.0


## (y) Watched from the Save press: the view turning once round the house
## (CadCamera.round_share), a picture as near its middle as the window's
## frames come, and where it ends; under --calm, 4 s of no turn.
func _watch_turn(guide: FirstBuild) -> void:
	var camera: CadCamera = _main.get("_camera")
	_turn_yaw = [camera.yaw_turned()]
	var began: int = Time.get_ticks_msec()
	var first: int = -1
	while Time.get_ticks_msec() - began < (4000 if _calm else 12000):
		var share: float = camera.round_share()
		if share >= 0.0:
			if first < 0:
				first = Time.get_ticks_msec()
			_turn_shares.append(share)
			var card: Control = guide.get("_callout")
			if share >= 0.1 and card != null and card.is_visible_in_tree():
				_turn_card.append(card.get_global_rect().position)
				_turn_card_moved = maxf(_turn_card_moved, _turn_card[0].distance_to(_turn_card[-1]))
			if _turn_pictured < 0.0 and share >= 0.4:
				_turn_pictured = share
				await _picture("%s_turn_middle.png" % _tag)
				continue
		elif first >= 0:
			_turn_ms = Time.get_ticks_msec() - first
			break
		await process_frame
	await _a_while(4)
	_turn_yaw.append(camera.yaw_turned())
	print("     the turn: %d shares seen (%s), %d ms, pictured at %.2f, yaw %s, at \"%s\"" % [_turn_shares.size(),
		" ".join(_turn_shares.slice(0, 12).map(func(s: float) -> String: return "%.2f" % s)), _turn_ms,
		_turn_pictured, _turn_yaw, guide.step_name()])


## (y) The two last steps and the end: the swatches and the chips offered,
## the roof painted, the part of their own standing, nine parts, the turn (or
## none under --calm), the end card's head a title, and under --stay the card
## still up at 120 s.
func _yours(guide: FirstBuild, roof_offered: bool, own_offered: bool, own_glows: int) -> void:
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	_check(roof_offered and guide.roof == _roof,
		"(y) Choose your roof offered its six swatches on the card, and the one pressed is the roof's (%d, wanted %d)"
		% [guide.roof, _roof])
	var slopes: Array = []
	var parts: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if store.scenery.has(brick.id):
			continue
		parts.append("%s/%d" % [brick.part_id, brick.color_code])
		if brick.part_id == FirstBuild.SLOPE:
			slopes.append(brick.color_code)
	_check(slopes.size() == 4 and slopes.all(func(code: int) -> bool: return code == _roof),
		"...all four slopes painted it (%s)" % [slopes])
	var wanted: int = ["door", "window", "chimney", "flowers"].find(_own)
	_check(own_offered and own_glows == 4, "...Add something of your own offered four chips, each part on its own glow (%d glows up)"
		% own_glows)
	_check(guide.own_standing() == wanted and guide.standing() == FirstBuild.PARTS and parts.size() == FirstBuild.PARTS,
		"...the %s stands on its glow: %d of %d parts, %d in the model" % [_own, guide.standing(), FirstBuild.PARTS, parts.size()])
	parts.sort()
	print("     parts: %s" % " ".join(parts))
	var turned: float = _turn_shares.max() if not _turn_shares.is_empty() else -1.0
	var came_back: bool = _turn_yaw.size() == 2 and absf(angle_difference(_turn_yaw[0], _turn_yaw[1])) < 0.01
	if _calm:
		_check(_turn_shares.is_empty() and came_back,
			"...under Reduce motion no turn at Save (%d shares seen; yaw %s)" % [_turn_shares.size(), _turn_yaw])
	else:
		_check(turned >= 0.9 and _turn_shares.size() >= 3 and _turn_ms >= 1500 and _turn_ms <= 6000 and came_back,
			"...at Save the view turned once round the house in %.1f s (%d frames, up to %.2f of it) and came back where it began (%s)"
			% [_turn_ms / 1000.0, _turn_shares.size(), turned, _turn_yaw])
		_check(_turn_pictured >= 0.3 and _turn_pictured <= 0.8, "...a picture of its middle (at %.2f of the turn)" % _turn_pictured)
		# housepolish: kept beside the turning house, the card slid under a
		# press, which then landed on Build it with a friend beside Share it.
		_check(_turn_card.size() >= 2 and _turn_card_moved < 1.0,
			"...the end card stood still while the view turned (%.1f px at most over %d frames)"
			% [_turn_card_moved, _turn_card.size()])
	var card: Control = guide.get("_callout")
	var title: Label = card.get("title") as Label
	var tag: Label = card.get("tag") as Label
	_check(title != null and title.is_visible_in_tree() and title.text == "Your first house is built"
		and title.theme_type_variation == &"DialogTitle" and not tag.is_visible_in_tree()
		and title.get_theme_font_size(&"font_size") > tag.get_theme_font_size(&"font_size"),
		"...the end card's head is a title, \"%s\" at %d (the steps' head %d)" % [title.text if title != null else "",
		title.get_theme_font_size(&"font_size") if title != null else 0, tag.get_theme_font_size(&"font_size")])
	if _stay:
		var began: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - began < 120000:
			await _a_while(30)
		await _settle()
		await _picture("%s_end_at_120s.png" % _tag)
		_check(guide.is_running() and guide.step_name() == "end" and card.is_visible_in_tree()
			and guide.controls_by_name().has("first_build_keep"),
			"...the end card is still up at %d s, its answers on it (running %s, \"%s\")"
			% [(Time.get_ticks_msec() - began) / 1000, guide.is_running(), guide.step_name()])


## The house's footprint across the screen: its eight parts' boxes at the
## plate, projected, left to right.
func _footprint_width(guide: FirstBuild, camera: Camera3D) -> float:
	var low: float = INF
	var high: float = -INF
	var bottom: float = INF
	for n: int in FirstBuild.HOUSE.size():
		var box: AABB = guide.target(n).get("box", AABB())
		if box.size != Vector3.ZERO:
			bottom = minf(bottom, box.position.y)
	for n: int in FirstBuild.HOUSE.size():
		var box: AABB = guide.target(n).get("box", AABB())
		if box.size == Vector3.ZERO:
			continue
		for corner: Vector3 in [box.position, box.position + Vector3(box.size.x, 0, 0),
				box.position + Vector3(0, 0, box.size.z), box.position + Vector3(box.size.x, 0, box.size.z)]:
			var at: Vector3 = Vector3(corner.x, bottom, corner.z)
			if camera.is_position_behind(at):
				continue
			var x: float = camera.unproject_position(at).x
			low = minf(low, x)
			high = maxf(high, x)
	return high - low if high > low else 0.0


## The house's box on the screen, its eight parts' (the glows and the parts
## put down): what the card keeps off (n).
func _house_box(guide: FirstBuild, camera: Camera3D) -> Rect2:
	var out := Rect2()
	var any: bool = false
	var boxes: Array = []
	for n: int in FirstBuild.HOUSE.size():
		boxes.append(guide.target(n).get("box", AABB()))
	# And each part of their own's glow (yourhouse): the card keeps off them.
	for offer: Dictionary in guide.offers():
		boxes.append(offer["box"])
	for box: AABB in boxes:
		if box.size == Vector3.ZERO:
			continue
		for corner: int in 8:
			var point: Vector3 = box.get_endpoint(corner)
			if camera.is_position_behind(point):
				continue
			var at: Vector2 = camera.unproject_position(point)
			out = Rect2(at, Vector2.ZERO) if not any else out.expand(at)
			any = true
	return out


## (m) --skip-at: the card at that part, Skip pressed and End guide: what it
## told the counter, begun, the steps to the part before and skipped at it.
func _skipped_at(guide: FirstBuild) -> void:
	await _settle()
	await _picture("%s_m_skip_at_%d.png" % [_tag, _skip_at])
	await _press_now(guide.controls_by_name()["first_build_skip"])
	await _a_while(10)
	var named: Dictionary = guide.controls_by_name()
	if named.has("first_build_end"):
		await _press_now(named["first_build_end"])
		await _a_while(10)
	_check(not guide.is_running() and str(ShellPrefs.value("first_build")) == "skipped",
		"(m) Skip and End guide at the card's \"%s\": ended, kept as skipped (%s)" % [guide.said().get("step"),
		ShellPrefs.value("first_build")])
	var wanted: Array = [[FirstBuild.BEGUN, FirstBuild.BY_WELCOME]]
	for n: int in range(1, _skip_at):
		wanted.append([FirstBuild.STEP, n])
	wanted.append([FirstBuild.SKIPPED, _skip_at])
	_told_as(guide.told, wanted, "(m) skipped at %d" % _skip_at)


## (m) What the guide told the counter, [param told] ([name, n, ms] each),
## against [param wanted] ([name, n] each), its ms rising from 0; then the
## beacon web/tally.js builds of it, run for real in node, and what the server
## keeps of that beacon (tests/fixtures/insights/guide_acts_check.mjs).
func _told_as(told: Array, wanted: Array, what: String) -> void:
	var names: Array = told.map(func(one: Array) -> Array: return [one[0], one[1]])
	var rising: bool = true
	for n: int in range(1, told.size()):
		rising = rising and int(told[n][2]) >= int(told[n - 1][2])
	rising = rising and not told.is_empty() and int(told[0][2]) == 0 and int(told[-1][2]) > 0
	_check(names == wanted and rising, "%s: the guide told %s, its ms rising from 0 (%s)" % [what,
		" ".join(names.map(func(one: Array) -> String: return "%s:%d" % [str(one[0]).trim_prefix("studio.guide_"), one[1]])),
		" ".join(told.map(func(one: Array) -> String: return str(one[2])))])
	var out: Array = []
	var script: String = ProjectSettings.globalize_path("res://tests/fixtures/insights/guide_acts_check.mjs")
	# In a file: OS.execute takes the quotes out of an argument.
	var told_file: String = OS.get_user_data_dir().path_join("guide_told.json")
	var file := FileAccess.open(told_file, FileAccess.WRITE)
	file.store_string(JSON.stringify({"later": told}))
	file.close()
	var code: int = OS.execute("node", PackedStringArray([script, "@" + told_file]), out, true)
	var lines: PackedStringArray = (str(out[0]) if not out.is_empty() else "").strip_edges().split("\n")
	var got: Variant = JSON.parse_string(lines[-1]) if code == 0 and not lines.is_empty() else null
	if code != 0:
		print("     node said (exit %d): %s" % [code, (str(out[0]) if not out.is_empty() else "").right(1500)])
	var rows: Array = (got as Dictionary).get("rows", []) if got is Dictionary else []
	var kept: Array = (got as Dictionary).get("kept", []) if got is Dictionary else []
	var beacon: Array = rows.map(func(row: Array) -> Array: return [row[2], int(row[3]), int(row[4]) if row[4] != null else -1])
	var asked: Array = told.map(func(one: Array) -> Array: return [one[0], int(one[1]), int(one[2])])
	_check(code == 0 and beacon == asked and kept.size() == rows.size() and rows.all(func(row: Array) -> bool:
			return row[0] == "studio" and row[1] == "act" and row[5] == true),
		"...the beacon web/tally.js builds of it holds each as a row with its n and ms, all %d kept by the server (%d rows, %d kept; node %d)"
		% [told.size(), rows.size(), kept.size(), code])


## (i'') --village (village, 12-13): Put it in the village pressed at the end,
## signed in: the house published by link to the account, the panel left
## closed, and placed (api/_village.js village_place, a fake's answer here);
## the card stays up saying its plot and the founding builder's number, with
## See it in the village, which opens the village's page at the house.
func _village_the_house(guide: FirstBuild, shot: int) -> void:
	var village: Button = guide.controls_by_name().get("first_build_village")
	_check(village != null and village.theme_type_variation == &"PrimaryButton",
		"(i'') Put it in the village on the end card, its one primary")
	if village == null:
		return
	await _three_answers(guide)
	var placing := Publishing.new()
	var panel: Control = _main.get("_share_panel")
	panel.set("shared", placing)
	_main.set("_shared", placing)
	Outside.opened.clear()
	# The name on the plot, saved by the profile's own save in the app
	# (Main.save_profile_name); here the probe's, which says it was saved.
	var saved_names: Array[String] = []
	guide.name_saver = func(called: String) -> Dictionary:
		saved_names.append(called)
		return {"ok": true, "name": called}
	# (i''') villagedoor: signed out, the press shows the street first, the
	# house on the next free plot over "Plot no. N is free: sign in…", the card
	# as it was behind the door (never "Putting your house in the village…"
	# before anybody is in); signed in from there, the house goes in with no
	# second press. The door here is the probe's, as Main's SignInGate answers
	# Account.ask: it reads what it was asked, then lets the account in.
	var account: Account = _main.get("_account")
	account.state = Account.State.SIGNED_OUT
	var door: Dictionary = {}
	var at_door: Callable = func(purpose: String, gives: String) -> void:
		await _a_while(20)
		# Filled in place: a lambda's own copy of a local is what a new value would go to.
		door.merge({"purpose": purpose, "gives": gives, "picture": account.asked_picture,
			"act": account.asked_act, "state": guide.village_state, "words": str(guide.said().get("words", ""))}, true)
		await _picture("%s_%02d_village_door.png" % [_tag, shot])
		account.state = Account.State.SIGNED_IN
		account.changed.emit()
		account.answer(true)
	account.ask_wanted.connect(at_door)
	# The village's answer held, as a person reading their mail for the code
	# holds it (uxaudit13 #1): the card's while passes meanwhile.
	placing.hold = true
	await _press_now(village)
	for _n: int in 900:
		await process_frame
		if guide.village_state == "working" and placing.asked:
			break
	account.ask_wanted.disconnect(at_door)
	var shown: Texture2D = door.get("picture") as Texture2D
	_check(placing.tried.size() == 1 and str(placing.tried[0]).contains("3039") and shown != null
		and shown.get_size() == Vector2(960, 440) and str(door.get("act", "")) == "village",
		"(i''') signed out, the door shows the street: the house sent to be drawn on the next plot (%d asked), its picture %s"
		% [placing.tried.size(), shown.get_size() if shown != null else "none"])
	_check(str(door.get("purpose", "")) == "Plot no. 7 is free: sign in to put your house there"
		and str(door.get("gives", "")).contains("Building needs no account"),
		"...over \"%s\" / \"%s\"" % [door.get("purpose", ""), door.get("gives", "")])
	_check(str(door.get("state", "")) == "door" and not str(door.get("words", "")).contains("Putting")
		and account.asked_picture == null,
		"...the card as it was behind the door, saying nothing of putting it in (%s: \"%s\"), the picture gone after"
		% [door.get("state", ""), door.get("words", "")])
	_check(placing.asked and guide.village_state == "working"
		and str(guide.said().get("words", "")).contains("Putting your house in the village"),
		"...signed in there, the house is on its way in with no second press, and only now says so (\"%s\")"
		% guide.said().get("words", ""))
	# Its clock two minutes back: the card goes only by a choice (yourhouse).
	guide.ended_ms -= 125000
	await _a_while(30)
	var card: Rect2 = guide.said().get("card", Rect2())
	_check(guide.is_running() and guide.village_state == "working" and card.size.x > 0.0,
		"(i'') the end card stays while the house is on its way in, past its own while (%s, running %s, card %s)"
		% [guide.village_state, guide.is_running(), card])
	placing.hold = false
	for _n: int in 900:
		await process_frame
		if guide.village_state in ["in", "failed"]:
			break
	await _a_while(10)
	await _settle()
	var words: String = str(guide.said().get("words", ""))
	var sent: Dictionary = placing.published[0] if not placing.published.is_empty() else {}
	_check(placing.published.size() == 1 and not bool(sent.get("listed", true)) and not panel.visible,
		"...the house published by link to the account, the panel left closed (%d sent, listed %s)"
		% [placing.published.size(), sent.get("listed", "-")])
	_check(placing.placed == [LINK_ID], "...and placed in the village as the account's house (%s)" % [placing.placed])
	# No name on the account: the card asks the name on the plot (uxaudit13 #3).
	var named: Dictionary = guide.controls_by_name()
	var field: LineEdit = named.get("first_build_name") as LineEdit
	var save_name: Button = named.get("first_build_name_save") as Button
	_check(guide.is_running() and words.contains("no. 7") and words.contains("no. 3") and guide.name_asked
		and field != null and save_name != null and save_name.theme_type_variation == &"PrimaryButton"
		and named.has("first_build_name_skip") and not named.has("first_build_see_village"),
		"...the card says where it is and the founder's number, and asks the name on the plot: \"%s\" (field %s, Save name %s)"
		% [words, field != null, save_name != null])
	await _picture("%s_%02d_village_name.png" % [_tag, shot])
	# The question waits on the person too.
	guide.ended_ms -= 125000
	await _a_while(30)
	_check(guide.is_running() and guide.name_asked, "...and stays while the name is asked, past the card's while")
	if field != null and save_name != null:
		field.text = "Probe Builder"
		await _a_while(int(FirstBuild.ANSWERS_SETTLE_MS / 16.0) + 4)
		await _press_now(save_name)
		await _a_while(10)
		await _settle()
	words = str(guide.said().get("words", ""))
	var see: Button = guide.controls_by_name().get("first_build_see_village")
	_check(saved_names == ["Probe Builder"] and guide.village_state == "in" and guide.is_running()
		and words.contains("no. 7") and words.contains("Probe Builder") and words.contains("no. 3")
		and see != null and see.is_visible_in_tree() and not guide.name_asked,
		"...Save name saves it as the profile's, and the card says the house by it, with See it in the village: \"%s\" (saved %s)"
		% [words, saved_names])
	await _picture("%s_%02d_village.png" % [_tag, shot])
	if see != null:
		await _a_while(int(FirstBuild.ANSWERS_SETTLE_MS / 16.0) + 4)
		await _press_now(see)
		await _a_while(4)
	_check(Outside.opened.any(func(one: String) -> bool: return one.ends_with("/village?house=7")),
		"...See it in the village opens the village's page at the house (%s)" % [Outside.opened])
	# An answer that comes after the card was put away (Keep building pressed
	# while the house went in): the bell keeps it, with See it, and the
	# status line says it (uxaudit13 #1: it was dropped).
	guide.stop("done")
	await _a_while(4)
	guide.call("_tell_away", {"ok": true, "plot": 9, "founder": 4, "page": "https://brickworks.diy/village?house=9"})
	await _a_while(4)
	var kept: Array = Notices.items().filter(func(item: Dictionary) -> bool: return str(item["id"]) == "village_in")
	var line: String = (_main.get("_bar") as ModelBar).status_text()
	_check(kept.size() == 1 and str(kept[0]["words"]).contains("no. 9") and str(kept[0]["act_words"]) == "See it"
		and str(kept[0]["detail"]).contains("no. 4") and line.contains("no. 9"),
		"...an answer after the card went is in the bell with See it, and the status line says it (%s; \"%s\")"
		% [kept, line])
	Outside.opened.clear()
	Notices.act("village_in")
	await _a_while(4)
	_check(Outside.opened.any(func(one: String) -> bool: return one.ends_with("/village?house=9")),
		"...its See it opens the village's page at the house (%s)" % [Outside.opened])
	# (i'''') villagedoor: back from a sign-in that took the page away (on the
	# web, orangecheck: Account.leaving), another tab shown and the house not
	# in: Main.village_back shows the house's tab, its end card comes up again
	# saying it is putting the house in, and it is placed with no press
	# (FirstBuild.resume_village).
	var house_path: String = str(ShellPrefs.value("first_house"))
	ShellPrefs.put("first_house_village", 0)
	placing.placed.clear()
	(_main.get("_bar") as ModelBar).ask_for_new()
	await _a_while(30)
	var away: bool = not (_main.get("_store") as ModelStore).is_own_file(house_path)
	await _main.call("village_back", house_path)
	await _a_while(2)
	var resumed_state: String = guide.village_state
	for _n: int in 900:
		await process_frame
		if guide.village_state in ["in", "failed"]:
			break
	await _a_while(10)
	await _settle()
	var back_words: String = str(guide.said().get("words", ""))
	await _picture("%s_%02d_village_back.png" % [_tag, shot])
	_check(away and guide.is_running() and resumed_state in ["working", "in"] and placing.placed == [LINK_ID]
		and back_words.contains("no. 7") and (guide.said().get("card", Rect2()) as Rect2).size.x > 0.0,
		"(i'''') back signed in with another tab shown, the house's card is up again and the house in with no press "
		+ "(another tab before: %s; %s then %s; placed %s; \"%s\")"
		% [away, resumed_state, guide.village_state, placing.placed, back_words])


## Build it with a friend beside Share it (reds10), the end's three answers
## each whole inside the card, their words never cut.
func _three_answers(guide: FirstBuild) -> void:
	var named: Dictionary = guide.controls_by_name()
	var share: Button = named.get("first_build_share")
	var friend: Button = named.get("first_build_friend")
	var card: Control = (guide.get("_callout") as Control).find_child("first_build_card", true, false) as Control
	var outside: Array[String] = []
	for button: Variant in [named.get("first_build_keep"), friend, share, named.get("first_build_village")]:
		if not button is Button or card == null:
			continue
		var one: Button = button
		var wants: float = one.get_theme_font(&"font").get_string_size(one.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			one.get_theme_font_size(&"font_size")).x
		if not card.get_global_rect().grow(0.5).encloses(one.get_global_rect()) or one.size.x + 0.5 < wants:
			outside.append(one.text)
	_check(friend != null and share != null and friend.get_parent() == share.get_parent() and outside.is_empty(),
		"...and Build it with a friend beside Share it, every answer whole inside the card (cut or outside: %s)"
		% (", ".join(outside) if not outside.is_empty() else "none"))
	await _week_line(guide, card)


## (oneroom) This week's quick build beside Keep building: none while the
## studio was told no week (no server here), and once Welcome back's answer
## names one with a template, "This week: <title> · Start", whole inside the
## card; put back as it was after, so the rest of the run sees the end as before.
## The answer is told through a stand-in for the first screen kept out of the
## tree when the studio has none yet: making the real one put its screen over
## the studio, and Share's press after this met it (7 FAIL, the first run).
func _week_line(guide: FirstBuild, card: Control) -> void:
	var before: bool = guide.controls_by_name().has("first_build_week")
	var real: Variant = _main.get("_studio_start")
	var start: Control = real if real is Control else ToldStart.new()
	if not real is Control:
		_main.set("_studio_start", start)
	var kept: Variant = start.get("answer")
	start.set("answer", {"prompt": {"id": 41, "title": "Tiny workshop", "start": "/app?copy=Templ8x8ab"}})
	guide.call("_answers", "end")
	await process_frame
	await process_frame
	var week: Button = guide.controls_by_name().get("first_build_week")
	var whole: bool = week != null and card != null and card.get_global_rect().grow(0.5).encloses(week.get_global_rect()) \
		and week.size.x + 0.5 >= week.get_theme_font(&"font").get_string_size(week.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			week.get_theme_font_size(&"font_size")).x
	_check(not before and week != null and week.text == "This week: Tiny workshop · Start" and whole
		and week.get_parent() == (guide.controls_by_name().get("first_build_keep") as Control).get_parent(),
		"...and this week's quick build beside Keep building once the studio knows one (none before: %s), whole in the card: \"%s\""
		% [not before, week.text if week != null else "none"])
	start.set("answer", kept)
	if not real is Control:
		_main.set("_studio_start", null)
		start.free()
	guide.call("_answers", "end")
	# The card fits itself again without the line: Share pressed while it
	# still moved was let go off the button (7 FAIL on its first runs, none on
	# pre261). Waited till the card stands still, as a person's eye would.
	var share: Control = guide.controls_by_name().get("first_build_share")
	var was := Rect2()
	var still: int = 0
	for _n: int in 120:
		await process_frame
		var now: Rect2 = share.get_global_rect() if share != null else Rect2()
		still = still + 1 if now == was else 0
		was = now
		if still >= 6:
			break


## What Main.week_now reads of the studio's first screen: its answer alone.
class ToldStart extends Control:
	var answer: Dictionary = {}


## (i') --friend (reds10): Build it with a friend pressed at the end: the card
## put away as done, Build together's tab open, and a session started on the
## house with its link on the clipboard, said on the status line. With
## --together-api=URL (a relay holding the together tables, .env read) and a
## throwaway account signed in by the password grant, the session is real;
## without, the press is followed to the start, which no server answers.
func _friend_the_house(guide: FirstBuild, shot: int) -> void:
	var friend: Button = guide.controls_by_name().get("first_build_friend")
	_check(friend != null, "(i') Build it with a friend on the end card")
	if friend == null:
		return
	await _three_answers(guide)
	var together: Node = _main.get("_together")
	var said: Array[String] = []
	together.connect("said", func(words: String) -> void: said.append(words))
	if not _together_api.is_empty():
		var email: String = "delivered+bwfirstfriend-%d@resend.dev" % (Time.get_ticks_usec() % 1000000)
		await _sign_in_for_real(_main.get("_account"), email)
		together.set("base_url", _together_api)
	DisplayServer.clipboard_set("")
	await _press_now(friend)
	for _n: int in 1200:
		await process_frame
		if bool(together.get("live")) or not said.is_empty() and _together_api.is_empty():
			break
	await _a_while(10)
	await _settle()
	var dialog: Control = _main.get("_together_dialog")
	_check(not guide.is_running() and str(ShellPrefs.value("first_build")) == "done"
		and dialog != null and dialog.is_visible_in_tree(),
		"...one press puts the card away as done and opens Build together beside the model")
	if _together_api.is_empty():
		_check(not said.is_empty(), "...and starts a session on the house (offline here: \"%s\")"
			% (said[0] if not said.is_empty() else "nothing said"))
	else:
		var link: String = str(together.get("link"))
		_check(bool(together.get("live")) and bool(together.get("owns")) and not link.is_empty()
			and DisplayServer.clipboard_get() == link and said.any(func(words: String) -> bool:
				return words.contains("copied")),
			"...a session started on the house, its link on the clipboard and said (%s; \"%s\")"
			% [link.get_slice("/together/", 0) + "/together/<secret>" if not link.is_empty() else "no link",
				said.back() if not said.is_empty() else ""])
		await together.call("end")
		await SignInHelper.delete_accounts("delivered+bwfirstfriend", root)
	await _picture("%s_%02d_friend.png" % [_tag, shot])


## A throwaway account signed in by the password grant, as together_probe's
## are, put on the app's own account.
func _sign_in_for_real(account: Account, email: String) -> void:
	var url: String = SignInHelper.env("SUPABASE_URL").rstrip("/")
	var secret: String = SignInHelper.env("SUPABASE_SECRET_KEY")
	var key: String = SignInHelper.env("SUPABASE_PUBLISHABLE_KEY")
	var hmac := HMACContext.new()
	hmac.start(HashingContext.HASH_SHA256, secret.to_utf8_buffer())
	hmac.update(("brickworks test session " + email.to_lower()).to_utf8_buffer())
	var password: String = Marshalls.raw_to_base64(hmac.finish()).replace("+", "-").replace("/", "_") \
		.replace("=", "") + "-Aa1"
	await SignInHelper.admin(root, HTTPClient.METHOD_POST, "/auth/v1/admin/users",
		JSON.stringify({"email": email, "password": password, "email_confirm": true}))
	var http := HTTPRequest.new()
	root.add_child(http)
	http.request(url + "/auth/v1/token?grant_type=password", PackedStringArray([
		"apikey: " + key, "content-type: application/json"]), HTTPClient.METHOD_POST,
		JSON.stringify({"email": email, "password": password}))
	var done: Array = await http.request_completed
	http.queue_free()
	var body: Variant = JSON.parse_string((done[3] as PackedByteArray).get_string_from_utf8())
	if not body is Dictionary or str((body as Dictionary).get("access_token", "")).is_empty():
		_check(false, "a throwaway account signed in (%d)" % int(done[1]))
		return
	account._url = url
	account._key = key
	account._keep(body as Dictionary)
	account.state = Account.State.SIGNED_IN
	await SignInHelper.admin(root, HTTPClient.METHOD_POST, "/rest/v1/rpc/answer_age",
		JSON.stringify({"account": account.user_id, "at_least_13": true}))


## (i) The end offers Share it beside Keep building (firstshare): pressed, the
## Share panel opens over the card, which waits behind it, and the house is
## published by link in the same press, not listed; Share closed, the card is
## back with Put it in the village, and Keep building ends it (uxaudit14 #2); the link stands with Copy link and See its page,
## a link in 2 presses (3 on a phone); See its page opens the link's page.
## The model's first save offered it in the bell? Not while the build ran.
func _share_the_house(guide: FirstBuild, store: ModelStore, shot: int) -> void:
	var named: Dictionary = guide.controls_by_name()
	var share: Button = named.get("first_build_share")
	var keep: Button = named.get("first_build_keep")
	var village: Button = named.get("first_build_village")
	var words: String = str(guide.said().get("words", ""))
	# Put it in the village the one primary since the village (12-13), Share
	# it beside it.
	_check(share != null and keep != null and village != null and village.theme_type_variation == &"PrimaryButton"
		and share.theme_type_variation != &"PrimaryButton" and not named.has("first_build_skip")
		and words.contains("link") and words.contains("village"),
		"(i) the end card offers Put it in the village (the one primary), Share it and Keep building: \"%s\"" % words)
	await _three_answers(guide)
	_check(not Notices.items().any(func(item: Dictionary) -> bool: return str(item["id"]) == "share_offer"),
		"...and the first save's offer in the bell waited, the card offering it in place")
	if share == null:
		return
	# The link's answer, as api/share.js gives it, from a fake on the panel
	# (made before the press, as Share would make it).
	var panel: Control = _main.get("_share_panel")
	var publishing := Publishing.new()
	panel.set("shared", publishing)
	var presses: int = 1
	await _press_now(share)
	for _n: int in 900:
		await process_frame
		if not str(panel.call("link")).is_empty() and str(panel.get("state")) == "published":
			break
	await _a_while(10)
	await _settle()
	# uxaudit14 #2: Share it put the card away as done, and the village with
	# it; the card waits behind the panel now, the guide not ended.
	_check(guide.is_running() and guide.sharing and not (guide.get("_callout") as Control).visible,
		"...Share it opens Share over the card, which waits behind it (running %s, sharing %s)"
		% [guide.is_running(), guide.sharing])
	var sent: Dictionary = publishing.published[0] if not publishing.published.is_empty() else {}
	_check(panel.visible and publishing.published.size() == 1 and str(sent.get("name", "")) == store.title
		and not bool(sent.get("listed", true)),
		"...published by link in the same press: \"%s\", listed %s (%d sent)" % [sent.get("name", "-"),
			sent.get("listed", "-"), publishing.published.size()])
	var controls: Dictionary = panel.call("controls_by_name")
	var copy: Control = controls.get("share_copy_link")
	var see: Control = controls.get("share_open")
	_check(str(panel.call("link")).ends_with(LINK_ID) and copy != null and see != null and see.is_visible_in_tree()
		and (see as LinkButton).text == "See its page",
		"...its link stands with Copy link and See its page (%s)" % panel.call("link"))
	await _picture("%s_%02d_shared.png" % [_tag, shot])
	if copy != null:
		await _press_now(copy)
		presses += 1
		await _a_while(6)
	var copied: bool = str((panel.call("page_state") as Dictionary).get("status", "")) == "The link is on the clipboard."
	_check(copied and presses <= (3 if _touch else 2),
		"...the link on the clipboard in %d presses (at most %d)" % [presses, 3 if _touch else 2])
	Outside.opened.clear()
	if see != null:
		await _press_now(see)
		await _a_while(6)
	_check(Outside.opened.has(str(panel.call("link"))),
		"...See its page opens the link's page (%s)" % ", ".join(Outside.opened))
	# (j) Another model's first save offers it once, in the bell's list, and
	# its Share it publishes that model by link; its next save offers nothing.
	# Share closed first by its ×, as a person closes it once the link is copied.
	var close: Control = (panel.call("controls_by_name") as Dictionary).get("share_done")
	if close != null:
		await _press_now(close)
		await _a_while(10)
	_check(not panel.visible, "...Share closes by its ×")
	# The card back, Put it in the village still its one primary; only Keep
	# building ends it (uxaudit14 #2).
	var callout: Control = guide.get("_callout")
	for _n: int in 300:
		await process_frame
		if not guide.sharing and callout.visible and bool(guide.call("_answers_settled")):
			break
	var again: Dictionary = guide.controls_by_name()
	var village_again: Button = again.get("first_build_village")
	_check(guide.is_running() and guide.lesson == "end" and callout.visible and village_again != null
		and village_again.theme_type_variation == &"PrimaryButton",
		"...Share put away: the end card is back, Put it in the village still its primary (%s)" % [again.keys()])
	await _picture("%s_%02d_end_back.png" % [_tag, shot])
	var keep_again: Control = again.get("first_build_keep")
	if keep_again != null:
		await _press_now(keep_again)
		await _a_while(6)
	_check(not guide.is_running() and str(ShellPrefs.value("first_build")) == "done",
		"...and Keep building ends it (running %s, kept %s)" % [guide.is_running(), ShellPrefs.value("first_build")])
	store.begin("Probe Shed")
	await _a_while(6)
	var first: bool = store.save_as("Probe Shed")
	await _a_while(6)
	var offers: Array = Notices.items().filter(func(item: Dictionary) -> bool: return str(item["id"]) == "share_offer")
	_check(first and offers.size() == 1 and str(offers[0]["act_words"]) == "Share it"
		and str(offers[0]["words"]).contains("Probe Shed") and Notices.unread() > 0,
		"(j) a model's first save offers Share it once, in the bell: \"%s\"" % (
			str(offers[0]["words"]) if not offers.is_empty() else "nothing"))
	Notices.act("share_offer")
	for _n: int in 900:
		await process_frame
		if publishing.published.size() >= 2 and str(panel.get("state")) == "published":
			break
	_check(publishing.published.size() == 2 and str(publishing.published[1].get("name", "")) == "Probe Shed"
		and not bool(publishing.published[1].get("listed", true)),
		"...its Share it publishes that model by link (%s)" % (
			publishing.published[1].get("name", "-") if publishing.published.size() > 1 else "none"))
	store.save_as("Probe Shed")
	await _a_while(6)
	_check(not Notices.items().any(func(item: Dictionary) -> bool: return str(item["id"]) == "share_offer"),
		"...and its next save offers nothing")
	# (k) An offer pressed once another model is open shares nothing, and says so.
	store.begin("Probe Barn")
	await _a_while(6)
	store.save_as("Probe Barn")
	await _a_while(6)
	_main.call("_open", "res://models/car.ldr")
	await _a_while(60)
	var sent_before: int = publishing.published.size()
	Notices.act("share_offer")
	await _a_while(30)
	var said: String = (_main.get("_bar") as ModelBar).status_text()
	_check(publishing.published.size() == sent_before and said.contains("Probe Barn") and said.contains("not the model open"),
		"(k) the offer pressed with another model open publishes nothing (%d sent; the line: \"%s\")" % [
			publishing.published.size() - sent_before, said])


## The link's answer as api/share.js gives a first publish.
const LINK_ID := "Fb1rstH0us"


class Publishing extends FakeShared:
	var published: Array = []
	var placed: Array = []
	## The village's answer held while true (a person at their mail), and
	## whether it was asked.
	var hold: bool = false
	var asked: bool = false
	## The houses the door asked drawn on the next plot (village_try).
	var tried: Array = []

	# The street as api/_village.js villageTry draws it: plot 7 next, a picture
	# of the door's size.
	func village_try(text: String, _seconds: float = 10.0) -> Dictionary:
		tried.append(text)
		await (Engine.get_main_loop() as SceneTree).process_frame
		var image := Image.create(960, 440, false, Image.FORMAT_RGB8)
		image.fill(Color(0.2, 0.5, 0.25))
		return {"code": 200, "body": {"plot": 7, "picture": Marshalls.raw_to_base64(image.save_jpg_to_buffer(0.8)),
			"width": 960, "height": 440}}

	func publish(_token: String, body: Dictionary) -> Dictionary:
		published.append(body)
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 201, "body": {"id": LINK_ID, "url": "https://brickworks.diy/m/" + LINK_ID,
			"parts": FirstBuild.HOUSE.size(), "version": 1, "listed": false}}

	# The village's answer as api/_village.js gives it: plot 7, founder 3.
	# A new account has no profile name: "by" null.
	func village_place(_token: String, model: String) -> Dictionary:
		placed.append(model)
		asked = true
		await (Engine.get_main_loop() as SceneTree).process_frame
		while hold:
			await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 201, "body": {"plot": 7, "again": false, "founder": 3, "by": null,
			"page": "https://brickworks.diy/village?house=7"}}


## One instruction at a time: while the card says the step, the status line
## says no hint of its own (the desk's bar hides it; a phone's line, and
## Simple's, keep to what was just said and the facts).
func _one_instruction(shell: Shell, where: String) -> void:
	var phone: Node = _main.get("_phone")
	var line: String = ""
	if phone != null:
		line = str(phone.call("status_words"))
	else:
		var hint: Label = shell.status.get("_hint") as Label
		line = hint.text if hint != null and hint.is_visible_in_tree() else ""
		# The facts at its right say no "what to do first" either.
		var counts: Label = _main.get("_counts") as Label
		if counts != null and counts.is_visible_in_tree() and counts.text.begins_with("Nothing built yet"):
			line += counts.text
	var hints: Array = ["Parts to pick one", "tap a part", "Tap to put", "Tap where it goes", "Drag a brick",
		"click the baseplate", "pick a part", "Click to put", "Tap it to put"]
	var found: Array = hints.filter(func(h: String) -> bool: return line.to_lower().contains(h.to_lower()))
	if phone == null:
		_check(line.is_empty(), "%s one instruction: the status bar's hint is put away (\"%s\")" % [where, line])
	else:
		_check(found.is_empty(), "%s one instruction: the status line keeps to the facts (\"%s\")" % [where, line])


## (h) A part put down off the glow is refused gently: nothing goes down, the
## part stays in hand, the card says the way back and shakes; the next press
## on the glow puts it there.
func _refused_off_the_glow(guide: FirstBuild, camera: Camera3D) -> void:
	var world: BrickWorld = _main.get("_world")
	var before: int = world.brick_count()
	var refused: int = guide.refusals
	var box: AABB = guide.target(guide.step_index()).get("box", AABB())
	var room: Rect2 = (_main.call("_model_rect") as Rect2).grow(-24.0)
	var top: float = box.position.y + 4.0
	var away: float = 4.5 * 20.0
	var at: Vector2 = Vector2(-1, -1)
	# Not on the card either, which stands beside the house: a press there is
	# the card's, and puts nothing down.
	var card: Rect2 = (guide.said().get("card", Rect2()) as Rect2).grow(12.0)
	for spot: Vector3 in [Vector3(box.end.x + away, top, box.get_center().z),
			Vector3(box.position.x - away, top, box.get_center().z),
			Vector3(box.get_center().x, top, box.end.z + away),
			Vector3(box.get_center().x, top, box.position.z - away)]:
		var on_screen: Vector2 = camera.unproject_position(spot)
		# Not where the glow draws the hand onto it (FirstBuild.PULL).
		var part: String = str(guide.target(guide.step_index()).get("part"))
		if not camera.is_position_behind(spot) and room.has_point(on_screen) \
				and not guide.catches(on_screen, part) and not card.has_point(on_screen):
			at = on_screen
			break
	_check(at.x >= 0.0, "(h) a spot on the plate 4.5 studs off the glow is in sight (%s)" % at)
	if at.x < 0.0:
		return
	# A finger's first tap shows the ghost there, its second puts it down.
	for _n: int in (2 if _touch else 1):
		await _click_at(at)
		await _a_while(10)
	var said: Dictionary = guide.said()
	_check(world.brick_count() == before and guide.refusals > refused,
		"(h) put down off the glow: refused, nothing on the plate (%d parts, was %d; refusals %d)"
		% [world.brick_count(), before, guide.refusals])
	_check(str(said.get("lesson")) == "refused" and str(said.get("words")).contains("glow"),
		"...the card says the way back in one line (%s: \"%s\")" % [said.get("lesson"), said.get("words")])
	_check(str(guide.call("_held")) == str(guide.target(guide.step_index()).get("part")),
		"...and the part stays in hand (%s)" % guide.call("_held"))
	await _settle()
	await _picture("%s_02b_refused.png" % _tag)


## A click at [param at] in the window, the pointer moved there first so the
## part in hand is drawn onto the ghost.
func _click_at(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	Input.parse_input_event(move)
	for _n: int in 4:
		await process_frame
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await process_frame


static func _rect(control: Control) -> String:
	if control == null:
		return "none"
	var r: Rect2 = control.get_global_rect()
	return "%d,%d %dx%d" % [r.position.x, r.position.y, r.size.x, r.size.y]


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "first_build: every check passed")
	quit(1 if _failures else 0)


## How far apart two boxes are, 0 where they touch or overlap.
static func _apart(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy: float = maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dy).length()
