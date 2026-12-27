## The second guided build, a small car (nextbuild, docs/APP_UX16.md F4 and
## unit 5), offered once after the house and done as a person does it: every
## act a click or a tap on what the card names, or on its glow, and every
## check what the app did. Signed in, nothing saved here or in the account.
##
##   (a) the house put in place by the probe's own hand (its guide is
##       first_build_probe's), saved by the Save on its card: its last card
##       offers "Next build: a small car", once (--return: Keep building, and
##       Welcome back offers it at What came back's head instead);
##   (b) pressed: the house kept as done in its own tab, the car begun on a
##       plate of its own in a tab beside it, named "My first car", its card
##       saying the one next thing, and nothing offered twice;
##   (c) each step: the control the card names ringed where it lives, the
##       card in the model's room and off the glow, nine marks filled as parts
##       stand, a picture of every step and of every part just put down;
##   (d) Search: the seat and the windscreen are in no tray. The card asks
##       for the search (ringed: the parts' search at a desk, a phone's Parts
##       then its sheet's, Simple's More then its sheet's), the word typed as
##       a person types it, the part's tile ringed where the search lists it,
##       taken from there;
##   (e) under: each wheel holder put under the plate, its studs in the
##       plate's underside, the plate held in the air for its wheels until
##       they are on;
##   (f) Play: four wheels turning more than a whole round out and back as
##       the car drives (MotionPlayer's drive), a picture mid-drive, and after
##       it the car where it was built, no step in the history, nothing drawn
##       elsewhere;
##   (g) Save: saved as "My first car", the view turned once round it, the
##       end card's head "Your first car is built", Share it its primary, no
##       village and no next build on it;
##   (h) told: begun by the house's card (n 4) or Welcome back (n 5), steps 1
##       to 9 with rising ms, done with n 2 (the house's was n 1);
##   (i) the saved car marked Tested, one piece standing on its tyres, and
##       Motions finding its four wheels;
##   (j) kept as done (next_build), the house too (first_build): the car is
##       offered no more.
##
##   PROBE_SIZE=1280x800 tools/probe.sh next_build_probe -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh next_build_probe -- --simple --pictures=DIR
##   PROBE_SIZE=1280x800 tools/probe.sh next_build_probe -- --return --pictures=DIR
##   godot --path . --resolution 1280x800 --script src/dev/next_build_probe.gd -- --pictures=DIR
##
## No network: studio_start_probe's FakeShared answers. Its data folder must
## hold no saved model (tools/probe.sh gives each run its own). One PASS or
## FAIL line per check; it exits 1 on any FAIL.
extends "res://src/dev/first_build_probe.gd"

## The car's presses at most: nine parts, a pick (and a search) each, Play
## and Save.
const CAR_PRESSES := 44
## --return: the car begun from Welcome back, not the house's last card.
var _return: bool = false
## --simple: in Simple's controls.
var _simple_run: bool = false


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var simple: bool = false
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		elif given == "--simple":
			simple = true
			_simple_run = true
		elif given == "--return":
			_return = true
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	_touch = mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if _touch else 0
	_size = "%dx%d" % [window.x, window.y]
	_tag = "car_%d%s%s" % [window.x, "_simple" if simple else "", "_return" if _return else ""]
	print("next_build_probe: a %s window, %s, %s" % [_size, "a phone" if _touch else "a desktop",
		"Simple" if simple else "Full"])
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
	BwTheme.reduce_override = 0
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	account.email = "delivered+nextbuild-app@resend.dev"
	account.user_id = "00000000-0000-4000-8000-0000005ad1f9"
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
	if welcome == null or not bool(welcome.call("is_open")):
		_check(false, "the welcome is up")
		_finish()
		return
	var named: Dictionary = welcome.call("controls_by_name")
	if simple:
		await _press_now(named["start_simple"])
		await _a_while(40)
		named = welcome.call("controls_by_name")
	var shell: Shell = _main.get("_shell")
	var guide: FirstBuild = shell.first_build
	_check(not guide.next_offerable(), "(a) before the house, no next build is offered (next_offerable %s)"
		% guide.next_offerable())
	await _press_now(named["welcome_guide"])
	for _n: int in 240:
		await process_frame
		if guide.is_running():
			break
	await _a_while(20)
	if not await _house_in(guide):
		_finish()
		return
	await _settle()
	await _picture("%s_01_house_end.png" % _tag)
	await _one_column(guide, "house", "%s_01_house_end" % _tag)
	var house_doc: ModelDocument = guide.get("_doc")
	var house_title: String = (_main.get("_store") as ModelStore).title
	var offers: Dictionary = guide.controls_by_name()
	_check(guide.step_name() == "end" and guide.build == FirstBuild.BUILD_HOUSE and offers.has("first_build_next")
		and (offers["first_build_next"] as Button).text == "Next build: a small car" and guide.next_offerable(),
		"(a) the house's last card offers \"Next build: a small car\" (%s; at \"%s\")" % [offers.keys(), guide.step_name()])
	if _return:
		if not await _from_welcome_back(guide, offers):
			_finish()
			return
	else:
		await _settle_answers()
		await _press_now(guide.controls_by_name()["first_build_next"])
	for _n: int in 600:
		await process_frame
		if guide.is_running() and guide.build == FirstBuild.BUILD_CAR and not guide.said().get("lit", "").is_empty():
			break
	await _a_while(30)
	var store: ModelStore = _main.get("_store")
	var car_doc: ModelDocument = guide.get("_doc")
	_check(guide.is_running() and guide.build == FirstBuild.BUILD_CAR and store.title.begins_with(FirstBuild.CAR_NAME)
		and car_doc != null and car_doc != house_doc and house_doc.is_open
		and str(ShellPrefs.value("first_build")) == "done",
		"(b) pressed: the car begun on a plate of its own, \"%s\", in a tab beside the house (\"%s\", still open %s), the house kept as done (%s)"
		% [store.title, house_title, house_doc.is_open if house_doc != null else false, ShellPrefs.value("first_build")])
	var card: Rect2 = guide.said().get("card", Rect2())
	var model_room: Rect2 = _main.call("_model_rect")
	_check(card.has_area() and model_room.grow(1.0).encloses(card),
		"...its card on the plate beside the glow, inside the model's room (%s in %s)" % [card, model_room])
	await _the_car(guide, shell)
	_finish()


## (a) The house as its guide plans it, put in place part by part by the
## probe's own hand on each glow (first_build_probe walks it by presses), its
## roof red and a door of its own, then the Save on its card pressed: true
## once its last card is up.
func _house_in(guide: FirstBuild) -> bool:
	var shell: Shell = _main.get("_shell")
	# Undo's lesson is the house's walk's: here every part goes in at once.
	guide.set("_undo", 3)
	for n: int in FirstBuild.HOUSE.size():
		await _put_on_glow(guide, guide.target(n))
	for _n: int in 120:
		await process_frame
		if guide.step_name() == "roof_colour":
			break
	await _settle_answers()
	var roof: Control = guide.controls_by_name().get("first_build_roof_4")
	if roof != null:
		await _press_now(roof)
	for _n: int in 120:
		await process_frame
		if guide.step_name() == "own":
			break
	await _settle_answers()
	var door: Control = guide.controls_by_name().get("first_build_own_door")
	if door != null:
		await _press_now(door)
	await _a_while(20)
	await _put_on_glow(guide, guide.target(FirstBuild.OWN_AT))
	for _n: int in 120:
		await process_frame
		if guide.step_name() == "save":
			break
	await _settle_answers()
	var save: Control = guide.controls_by_name().get("first_build_save")
	if save != null:
		await _press_now(save)
	for _n: int in 600:
		await process_frame
		if guide.step_name() == "end":
			break
	# The view's turn at Save out of the way of the card's answers.
	for _n: int in 400:
		await process_frame
		if (_main.get("_camera") as CadCamera).round_share() < 0.0:
			break
	_check(guide.step_name() == "end" and guide.standing() == FirstBuild.PARTS
		and str(ShellPrefs.value("first_build")) == "done" and shell.store.title.begins_with(FirstBuild.MODEL_NAME),
		"(a) the house in and saved by its card's Save: %d of %d parts, at \"%s\", kept %s, \"%s\""
		% [guide.standing(), FirstBuild.PARTS, guide.step_name(), ShellPrefs.value("first_build"), shell.store.title])
	return guide.step_name() == "end"


## A part of [param t] ({part, colour, at}) put on its glow by the probe's own
## hand: in hand as the step hands it, aimed from over its glow (the guide's
## magnet draws it there), and put down as a click puts it.
func _put_on_glow(guide: FirstBuild, t: Dictionary) -> void:
	if t.is_empty():
		return
	var shell: Shell = _main.get("_shell")
	var builder: Builder = shell.builder
	shell.builder.library.request_mesh(str(t["part"]), true)
	for _n: int in 300:
		if builder.library.mesh_for(str(t["part"])) != null:
			break
		await process_frame
	builder.held_part = str(t["part"])
	builder.held_color = int(t["colour"])
	builder.held_face = "up"
	builder.held_rotation = BrickLattice.turns_about((t["at"] as Transform3D).basis, "up")
	guide.set("_finger_waits", false)
	var place: Vector3 = (t["at"] as Transform3D).origin
	builder.update_preview(place + Vector3(0.0, 2000.0, 0.0), Vector3.DOWN)
	builder.place()
	await _a_while(8)


## The card's answers pressable: FirstBuild.ANSWERS_SETTLE_MS waited out.
func _settle_answers() -> void:
	var until: int = Time.get_ticks_msec() + FirstBuild.ANSWERS_SETTLE_MS + 150
	while Time.get_ticks_msec() < until:
		await process_frame


## --return: Keep building on the house's last card, then Welcome back (as a
## return opens it) offers the next build at What came back's head, pressed:
## true once pressed.
func _from_welcome_back(guide: FirstBuild, offers: Dictionary) -> bool:
	await _settle_answers()
	await _press_now(offers["first_build_keep"])
	await _a_while(20)
	_check(not guide.is_running() and guide.next_offerable(), "(a) Keep building: the card away, the car still offered (%s)"
		% guide.next_offerable())
	var store: ModelStore = _main.get("_store")
	_main.call("_welcome_back", store.list_saved(), false)
	var start: Control = _main.get("_studio_start")
	var row: Control = null
	for _n: int in 600:
		await process_frame
		if start != null and bool(start.call("is_open")):
			row = (start.call("controls_by_name") as Dictionary).get("start_next")
			if row != null and row.is_visible_in_tree():
				break
	await _settle()
	await _picture("%s_01b_welcome_back.png" % _tag)
	var said: Dictionary = start.call("page_state") if start != null else {}
	_check(row != null and bool(said.get("next_offer", false)),
		"(a) Welcome back offers \"Next build: a small car\" at What came back's head (%s)" % said.get("next_offer"))
	if row == null:
		return false
	await _into_sight(row)
	await _press_now(row)
	await _a_while(10)
	_check(not bool(start.call("is_open")), "...pressed, Welcome back is put away")
	return true


## (c) to (j): the car, one press at a time on what the card names.
func _the_car(guide: FirstBuild, shell: Shell) -> void:
	var camera: Camera3D = _main.get("_camera")
	var presses: int = 0
	var seen: Dictionary = {}
	var off_room: PackedStringArray = []
	var on_glow: PackedStringArray = []
	var unseen: PackedStringArray = []
	var unnamed: PackedStringArray = []
	var marks_wrong: PackedStringArray = []
	var asked_wrong: PackedStringArray = []
	var fix_seen: PackedStringArray = []
	var searched: Dictionary = {}     ## part -> [search ringed, typed, tile ringed]
	var puts: int = 0
	var played_seen: bool = false
	while presses < CAR_PRESSES:
		await _a_while(16)
		var said: Dictionary = guide.said()
		var lesson: String = str(said.get("lesson"))
		if lesson == "end" or not guide.is_running():
			break
		var step: int = guide.step_index()
		var key: String = "%s_%d" % [lesson, step]
		var model: Rect2 = _main.call("_model_rect")
		var card: Rect2 = said.get("card", Rect2())
		var glow: Rect2 = said.get("glow", Rect2())
		if card.has_area() and not model.grow(1.0).encloses(card):
			off_room.append("%s card %s" % [key, card])
		if not card.has_area():
			unseen.append(key)
		var squeezed: bool = bool(said.get("squeezed", false))
		if card.has_area() and glow.has_area() and lesson not in ["save", "end", "play"]:
			var covered: float = card.intersection(glow).get_area() / maxf(glow.get_area(), 1.0)
			if (covered > 0.0 and not squeezed) or covered > 0.5:
				on_glow.append("%s (%d%% covered)" % [key, roundi(covered * 100.0)])
		if lesson in ["colour", "turn", "undo"]:
			asked_wrong.append(key)
		# One instruction at a time: no Fix it line while the card guides
		# (the car tips until its four wheels are on).
		var fix: Variant = _main.get("_fix_offer")
		if fix is Control and is_instance_valid(fix) and (fix as Control).is_visible_in_tree():
			fix_seen.append(key)
		if lesson not in ["save", "end", "play"] and (int(said.get("marks", -1)) != guide.standing()
				or int(said.get("of", 0)) != FirstBuild.PARTS):
			marks_wrong.append("%s %s of %s, %d standing" % [key, said.get("marks"), said.get("of"), guide.standing()])
		if not seen.has(key):
			seen[key] = true
			await _settle()
			await _picture("%s_%02d_%s.png" % [_tag, seen.size() + 1, key])
			print("     step %s: \"%s\" ringed %s" % [key, said.get("words"), said.get("lit")])
		var part: String = str(guide.target(step).get("part", ""))
		match lesson:
			"search":
				var lit: Control = guide.get("lit")
				if not searched.has(part):
					searched[part] = [false, false, false]
				if lit is LineEdit and lit.is_visible_in_tree():
					(searched[part] as Array)[0] = true
					var word: String = TranslationServer.translate(str(FirstBuild.SEARCHED.get(part, "")))
					if (lit as LineEdit).text.strip_edges() != word:
						# Words left from the last search, taken out as a person
						# would: the field's own clear button, else select and type.
						await _press_now(lit)
						await _a_while(4)
						(lit as LineEdit).select_all()
						await _type(word)
						(searched[part] as Array)[1] = true
					# The search's index may still be made on a worker: its
					# answer waited for, not typed again.
					for _n: int in 600:
						await process_frame
						if str(guide.said().get("lesson")) != "search":
							break
				elif lit != null and lit.is_visible_in_tree():
					await _press_now(lit)
					await _a_while(20)
				else:
					unnamed.append(key)
					await _a_while(30)
			"pick":
				var lit: Control = guide.get("lit")
				if lit == null or not lit.is_visible_in_tree():
					unnamed.append(key)
					await _a_while(30)
				else:
					if searched.has(part) and not lit is LineEdit:
						(searched[part] as Array)[2] = true
					await _into_sight(lit)
					await _press_now(lit)
					await _a_while(12)
			"air", "under", "under_other", "wheel", "seat", "windscreen", "refused":
				var box: AABB = guide.target(step).get("box", AABB())
				var at: Vector2 = camera.unproject_position(box.get_center())
				var standing_was: int = guide.standing()
				await _click_at(at)
				await _a_while(8)
				if guide.standing() > standing_was:
					puts += 1
					await _settle()
					await _picture("%s_put_%d_%s.png" % [_tag, puts, lesson])
			"play":
				played_seen = true
				await _settle_answers()
				await _drive_watched(guide)
			"save":
				await _settle_answers()
				var save: Control = guide.controls_by_name().get("first_build_save")
				if save == null:
					unnamed.append(key)
					await _a_while(30)
				else:
					await _press_now(save)
					await _watch_turn(guide)
			_:
				var lit: Control = guide.get("lit")
				if lit == null or not lit.is_visible_in_tree():
					unnamed.append(key)
					await _a_while(30)
				else:
					await _press_now(lit)
		presses += 1
		await _a_while(12)
	_check(off_room.is_empty() and unseen.is_empty(), "(c) the card in the model's room at every step (outside: %s; not shown: %s)"
		% [", ".join(off_room) if not off_room.is_empty() else "none", ", ".join(unseen) if not unseen.is_empty() else "none"])
	_check(on_glow.is_empty(), "...beside the glow, never over it (%s)" % (", ".join(on_glow) if not on_glow.is_empty() else "none"))
	_check(unnamed.is_empty(), "...every step's control ringed where it lives (%s)"
		% (", ".join(unnamed) if not unnamed.is_empty() else "all"))
	_check(marks_wrong.is_empty(), "...nine marks, as many filled as parts stand (%s)"
		% (" | ".join(marks_wrong) if not marks_wrong.is_empty() else "each step"))
	_check(asked_wrong.is_empty(), "...no colour, turn or Undo asked: every part comes in hand turned and coloured (%s)"
		% (", ".join(asked_wrong) if not asked_wrong.is_empty() else "none asked"))
	_check(puts >= FirstBuild.CAR.size(), "...each of the %d parts put on its glow by a press on it (%d)" % [FirstBuild.CAR.size(), puts])
	_check(fix_seen.is_empty(), "...no Fix it line beside the card while it guides (%s)"
		% (", ".join(fix_seen) if not fix_seen.is_empty() else "none"))
	for found: String in FirstBuild.SEARCHED:
		# Simple's tray holds the wheel: taken from there with no search.
		if _simple_run and found in FirstBuild.IN_SIMPLE_TRAY:
			_check(not searched.has(found), "(d) the %s taken from Simple's tray, no search asked" % FirstBuild.SEARCHED[found])
			continue
		var how: Array = searched.get(found, [false, false, false])
		_check(bool(how[0]) and bool(how[1]) and bool(how[2]),
			"(d) the %s found by Search: the search ringed %s, the word typed %s, its tile ringed in what it listed %s"
			% [FirstBuild.SEARCHED[found], how[0], how[1], how[2]])
	_check(played_seen, "(f) Play was asked")
	await _the_end(guide)


## (f) Play pressed: the car driven out and back a frame at a time, a
## picture mid-drive, the wheels turning more than a round, and after it the
## car where it was built, nothing kept.
func _drive_watched(guide: FirstBuild) -> void:
	var shell: Shell = _main.get("_shell")
	var world: BrickWorld = shell.world
	var builder: Builder = shell.builder
	var store: ModelStore = shell.store
	var before: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if not store.scenery.has(brick.id):
			before[brick.id] = brick.transform
	# (e) the holders under the plate, its underside on their studs' plate.
	var plate_bottom: float = INF
	var tops: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if brick.part_id == "3034":
			plate_bottom = brick.transform.origin.y - 8.0
		elif brick.part_id == "4600":
			tops.append(brick.transform.origin.y)
	_check(tops.size() == 2 and tops.all(func(y: float) -> bool: return absf(y - plate_bottom) < 0.5),
		"(e) both wheel holders under the plate, their tops at its underside (%s, the plate's underside %.1f)"
		% [tops, plate_bottom])
	var depth: int = builder.history_depth()
	await _picture("%s_play_before.png" % _tag)
	var play: Control = guide.controls_by_name().get("first_build_play")
	if play == null:
		_check(false, "(f) Play on the card")
		return
	await _press_now(play)
	var began: int = Time.get_ticks_msec()
	var drawn_most: int = 0
	var pictured: bool = false
	while Time.get_ticks_msec() - began < 20000:
		await process_frame
		var driving: Array = guide.get("_drive")
		if driving.is_empty() and guide.played:
			break
		drawn_most = maxi(drawn_most, world.drawn_ids().size())
		if not pictured and float(guide.get("_drive_at")) >= float(driving.size()) * 0.25:
			pictured = true
			await _picture("%s_play_middle.png" % _tag)
	await _a_while(10)
	var said: Dictionary = guide.drive_said
	var back: bool = true
	for brick: BrickWorld.Brick in world.bricks():
		if before.has(brick.id) and not (before[brick.id] as Transform3D).is_equal_approx(brick.transform):
			back = false
	_check(guide.played and int(said.get("wheels", 0)) == 4 and int(said.get("turning", 0)) == 4
		and float(said.get("turned", 0.0)) >= 300.0 and drawn_most >= 9,
		"(f) Play: the car drove out and back, its four wheels turning %.0f degrees each way at least (%d wheels, %d turning, %d parts drawn; \"%s\")"
		% [float(said.get("turned", 0.0)), int(said.get("wheels", 0)), int(said.get("turning", 0)), drawn_most, said.get("said", "")])
	_check(back and world.drawn_ids().is_empty() and builder.history_depth() == depth and before.size() == FirstBuild.CAR.size(),
		"...and after it the car stands where it was built, nothing drawn elsewhere, no step kept (history %d, was %d)"
		% [builder.history_depth(), depth])


## (g) to (j): the end, what was told, the saved car tested, and the offer gone.
func _the_end(guide: FirstBuild) -> void:
	var shell: Shell = _main.get("_shell")
	var store: ModelStore = shell.store
	await _settle()
	await _picture("%s_end.png" % _tag)
	await _one_column(guide, "car", "%s_end" % _tag)
	_check(guide.step_name() == "end" and guide.standing() == FirstBuild.PARTS,
		"(g) the car finished: %d of %d parts, at \"%s\"" % [guide.standing(), FirstBuild.PARTS, guide.step_name()])
	_check(not store.has_unsaved_work() and store.title.begins_with(FirstBuild.CAR_NAME)
		and FileAccess.file_exists(ModelStore.saved_path(store.title)),
		"...saved as the person's own by their Save (\"%s\")" % store.title)
	var turned: float = _turn_shares.max() if not _turn_shares.is_empty() else -1.0
	_check(turned >= 0.9 and _turn_shares.size() >= 3, "...at Save the view turned once round it (%d frames, up to %.2f)"
		% [_turn_shares.size(), turned])
	var card: Control = guide.get("_callout")
	var title: Label = card.get("title") as Label
	var named: Dictionary = guide.controls_by_name()
	var share: Button = named.get("first_build_share")
	_check(title != null and title.is_visible_in_tree() and title.text == "Your first car is built"
		and share != null and share.theme_type_variation == &"PrimaryButton"
		and not named.has("first_build_village") and not named.has("first_build_next") and named.has("first_build_keep"),
		"...its end card: \"%s\", Share it its primary, no village and no next build (%s)"
		% [title.text if title != null else "", named.keys()])
	# (h) What it told, from the car's beginning.
	var from: int = -1
	for k: int in guide.told.size():
		if str(guide.told[k][0]) == FirstBuild.BEGUN and int(guide.told[k][1]) in [FirstBuild.BY_NEXT, FirstBuild.BY_RETURN]:
			from = k
	var wanted: Array = [[FirstBuild.BEGUN, FirstBuild.BY_RETURN if _return else FirstBuild.BY_NEXT]]
	for n: int in range(1, FirstBuild.PARTS + 1):
		wanted.append([FirstBuild.STEP, n])
	wanted.append([FirstBuild.DONE, FirstBuild.BUILD_CAR])
	_told_as(guide.told.slice(maxi(from, 0)), wanted, "(h) the car")
	var house_done: bool = guide.told.any(func(one: Array) -> bool:
		return str(one[0]) == FirstBuild.DONE and int(one[1]) == FirstBuild.BUILD_HOUSE)
	_check(house_done, "...and the house's done before it told n %d" % FirstBuild.BUILD_HOUSE)
	# (i) The saved car tested as Share tests it.
	var text: String = await store.text_for_file(store.title, "the probe's car")
	var made: Dictionary = await SharedPages.attach_tested(text, store.library, store)
	var found: Dictionary = made.get("tested", {})
	_check(Tested.passed(found), "(i) the saved car is marked Tested: %s" % Tested.words(found))
	var player: MotionPlayer = _main.get("_motions")
	var wheels: int = player.find_wheels().size() if player != null else 0
	_check(wheels == 4, "...and Motions finds its four wheels turning on their pins (%d)" % wheels)
	# (j) Kept, and offered no more.
	_check(str(ShellPrefs.value("next_build")) == "done" and str(ShellPrefs.value("first_build")) == "done"
		and not guide.next_offerable(),
		"(j) kept as done (car %s, house %s): the car is offered no more (%s)"
		% [ShellPrefs.value("next_build"), ShellPrefs.value("first_build"), guide.next_offerable()])


## Words typed as a person types them, a key at a time.
func _type(text: String) -> void:
	for c: String in text:
		for down: bool in [true, false]:
			var key := InputEventKey.new()
			key.keycode = OS.find_keycode_from_string(c.to_upper())
			key.physical_keycode = key.keycode
			key.unicode = c.unicode_at(0)
			key.pressed = down
			Input.parse_input_event(key)
			await process_frame


## The end card's answers as one column (backpolish: the car's had a pair at
## the right over two quiet link rows at the left): each at the card's left
## and its whole inner width, one gap between each, one primary and it
## first, every other one a secondary button. Pictured light and dark as
## [param picture]_light.png and _dark.png.
func _one_column(guide: FirstBuild, which: String, picture: String) -> void:
	var callout: Control = guide.get("_callout")
	var card: PanelContainer = callout.find_child("first_build_card", true, false) as PanelContainer
	var foot: Control = callout.get("foot")
	if card == null or foot == null:
		_check(false, "(%s) the end card and its foot are drawn" % which)
		return
	var face: StyleBox = card.get_theme_stylebox(&"panel")
	var scale: Vector2 = card.get_global_transform().get_scale()
	var whole: Rect2 = card.get_global_rect()
	var inner := Rect2(whole.position + Vector2(face.get_margin(SIDE_LEFT), face.get_margin(SIDE_TOP)) * scale,
		whole.size - face.get_minimum_size() * scale)
	var shown: Array = foot.find_children("*", "Button", true, false).filter(
		func(one: Node) -> bool: return (one as Button).is_visible_in_tree())
	shown.sort_custom(func(a: Button, b: Button) -> bool: return a.get_global_rect().position.y < b.get_global_rect().position.y)
	var faults: PackedStringArray = []
	var primaries: Array = shown.filter(func(one: Button) -> bool: return one.theme_type_variation == &"PrimaryButton")
	if primaries.size() != 1 or shown.is_empty() or shown.front() != primaries[0]:
		faults.append("primaries %s, first \"%s\"" % [primaries.map(func(one: Button) -> String: return one.text),
			(shown.front() as Button).text if not shown.is_empty() else ""])
	var gaps: Dictionary = {}
	for n: int in shown.size():
		var one: Button = shown[n]
		var at: Rect2 = one.get_global_rect()
		if one not in primaries and one.theme_type_variation != &"SecondaryButton":
			faults.append("\"%s\" a %s" % [one.text, one.theme_type_variation])
		if absf(at.position.x - inner.position.x) > 1.0 or absf(at.size.x - inner.size.x) > 1.0:
			faults.append("\"%s\" at %.0f, %.0f wide, in %.0f, %.0f" % [one.text, at.position.x, at.size.x,
				inner.position.x, inner.size.x])
		if n > 0:
			gaps[roundi(at.position.y - (shown[n - 1] as Button).get_global_rect().end.y)] = true
	if gaps.size() > 1:
		faults.append("gaps %s" % [gaps.keys()])
	_check(shown.size() >= 3 and faults.is_empty(),
		"(%s) the end card's %d answers one column, \"%s\" the one primary at its head, the rest secondary, each the card's width (%s)"
		% [which, shown.size(), (primaries[0] as Button).text if primaries.size() == 1 else "?",
			"; ".join(shown.map(func(one: Button) -> String: return one.text)) if faults.is_empty() else "; ".join(faults)])
	var shell: Shell = _main.get("_shell")
	for theme: String in ["light", "dark"]:
		shell.run("theme_" + theme)
		await _a_while(12)
		await _picture("%s_%s.png" % [picture, theme])


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "next_build: every check passed")
	quit(1 if _failures else 0)
