## Coming back after the guided builds (returnnext, docs/APP_UX16.md F5 and
## unit 6): Welcome back leads with one next thing, and under it one quiet
## line of what this device has made, counted from what the probe built.
## Signed in, nothing saved here or in the account; the house and the car are
## built as next_build_probe builds them, the car on the next day by a moved
## clock (MadeHere.now_said).
##
##   (a) before anything is built: no day kept, nothing told to the site;
##   (b) after the house: Welcome back leads with the next build, the car's
##       card and its Start building the one primary on the screen, the week's
##       box beside What came back with a secondary Start, and the line "First
##       house · 1 model · 9 parts" (one day built: left out); the site told
##       {built, put};
##   (c) the car begun from that card, and built on the next day;
##   (d) after the car, no quick build this week: Continue leads, its one
##       button "Continue “My first car”" the one primary, the week's box not
##       shown, What came back the whole width, and the line "First house ·
##       First car · 2 models · 18 parts · built on 2 days this week";
##   (e) a quick build open: the week's box leads, its Start the one primary;
##   (f) eight days on by the clock: "built on" left out, never 0;
##   (g) /app?village: the house this device built opened and put in by
##       Welcome back's path (Main.village_back).
## A picture of Welcome back in (b), (d) and (e).
##
##   PROBE_SIZE=1280x800 tools/probe.sh return_next_probe -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh return_next_probe -- --simple --pictures=DIR
##   godot --path . --resolution 1280x800 --script src/dev/return_next_probe.gd -- --pictures=DIR
##
## No network: studio_start_probe's FakeShared answers. Its data folder must
## hold no saved model (tools/probe.sh gives each run its own). One PASS or
## FAIL line per check; it exits 1 on any FAIL.
extends "res://src/dev/next_build_probe.gd"

var _shared_fake: FakeShared
## The week's quick build the fake answers with, kept to give back in (e).
var _week: Dictionary = {}


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var simple: bool = false
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		elif given == "--simple":
			simple = true
			_simple_run = true
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	_touch = mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if _touch else 0
	_size = "%dx%d" % [window.x, window.y]
	_tag = "back_%d%s" % [window.x, "_simple" if simple else ""]
	print("return_next_probe: a %s window, %s, %s" % [_size, "a phone" if _touch else "a desktop",
		"Simple" if simple else "Full"])
	if DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR) and not DirAccess.get_files_at(ModelStore.SAVE_DIR).is_empty():
		_check(false, "a data folder with no saved model: run it through tools/probe.sh")
		_finish()
		return
	# The car is begun from Welcome back, as next_build_probe --return tells it.
	_return = true
	_shared_fake = _fake()
	_week = (_shared_fake.start["prompt"] as Dictionary).duplicate(true)
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", _shared_fake)
	_main.set("start_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	BwTheme.reduce_override = 0
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	account.email = "delivered+returnnext-app@resend.dev"
	account.user_id = "00000000-0000-4000-8000-0000005ad2f9"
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
	# (a) Nothing built yet.
	_check(MadeHere.days().is_empty() and MadeHere.house_mark().is_empty(),
		"(a) before anything is built: no day kept (%s), nothing told to the site (%s)"
		% [MadeHere.days(), MadeHere.house_mark()])
	var named: Dictionary = welcome.call("controls_by_name")
	if simple:
		await _press_now(named["start_simple"])
		await _a_while(40)
		named = welcome.call("controls_by_name")
	var shell: Shell = _main.get("_shell")
	var guide: FirstBuild = shell.first_build
	await _press_now(named["welcome_guide"])
	for _n: int in 240:
		await process_frame
		if guide.is_running():
			break
	await _a_while(20)
	if not await _house_in(guide):
		_finish()
		return
	var house_parts: int = guide.standing()
	await _settle_answers()
	await _press_now(guide.controls_by_name()["first_build_keep"])
	await _a_while(20)

	# (b) Back after the house.
	var start: Control = await _back()
	var said: Dictionary = start.call("page_state")
	var controls: Dictionary = start.call("controls_by_name")
	var next: Button = controls.get("start_next") as Button
	var week: Button = controls.get("start_prompt") as Button
	var slot: Control = start.get("_lead_slot")
	var middle: Control = start.get("_middle")
	_check(str(said.get("lead")) == "next" and next != null and next.is_visible_in_tree()
		and slot.is_ancestor_of(next) and bool(said.get("next_offer")),
		"(b) after the house, Welcome back leads with the next build: its card at the head, Start building in it (lead %s)"
		% said.get("lead"))
	_check(_primaries(start) == ["start_next"] and _shows_words(next),
		"...its Start building the one primary on the screen (%s), as wide as its words" % [_primaries(start)])
	_check(week != null and week.is_visible_in_tree() and middle.is_ancestor_of(week)
		and week.theme_type_variation == &"SecondaryButton",
		"...the week's quick build beside What came back, its Start a secondary button (%s)"
		% (week.theme_type_variation if week != null else &"none"))
	var came_list: Control = start.get("_came_list")
	_check(came_list.find_child("StartNext", true, false) == null,
		"...and no second offer of the car among What came back")
	var line_b: String = "First house · 1 model · %d parts" % house_parts
	_check(str(said.get("made")) == line_b and MadeHere.days_this_week() == 1,
		"...under it the quiet line \"%s\" (wanted \"%s\": the probe built %d parts in 1 model on 1 day, a day left out)"
		% [said.get("made"), line_b, house_parts])
	var house_path: String = str(ShellPrefs.value("first_house"))
	_check(MadeHere.house_mark() == {"built": true, "put": true} and MadeHere.house_to_put() == house_path
		and not house_path.is_empty(),
		"...the site told the house is built and here to put in (%s, %s)" % [MadeHere.house_mark(), house_path])
	await _picture("%s_1_after_house.png" % _tag)
	start = await _laid_out(start, "1_after_house")
	next = start.call("controls_by_name").get("start_next") as Button

	# (c) The car, on the next day.
	MadeHere.now_said = int(Time.get_unix_time_from_system()) + 86400
	await _into_sight(next)
	await _press_now(next)
	for _n: int in 600:
		await process_frame
		if guide.is_running() and guide.build == FirstBuild.BUILD_CAR and not guide.said().get("lit", "").is_empty():
			break
	await _a_while(30)
	_check(not bool(start.call("is_open")) and guide.is_running() and guide.build == FirstBuild.BUILD_CAR,
		"(c) Start building: Welcome back away, the car begun")
	await _the_car(guide, shell)
	var car_parts: int = guide.standing()
	await _settle_answers()
	var keep: Control = guide.controls_by_name().get("first_build_keep")
	if keep != null:
		await _press_now(keep)
	await _a_while(20)

	# (d) Back after the car, no quick build this week.
	_shared_fake.start["prompt"] = null
	start = await _back()
	said = start.call("page_state")
	controls = start.call("controls_by_name")
	var resume: Button = controls.get("start_continue") as Button
	var store: ModelStore = _main.get("_store")
	var newest: String = str((said.get("names", []) as Array).front()) if not (said.get("names", []) as Array).is_empty() else ""
	_check(str(said.get("lead")) == "continue" and resume != null and resume.is_visible_in_tree()
		and slot.is_ancestor_of(resume) and resume.text == "Continue “%s”" % newest and newest.begins_with(FirstBuild.CAR_NAME),
		"(d) after the car with no quick build, Continue leads: \"%s\" at the head (lead %s, newest \"%s\")"
		% [resume.text if resume != null else "", said.get("lead"), newest])
	_check(_primaries(start) == ["start_continue"] and not controls.has("start_next"),
		"...the one primary on the screen (%s), the car offered no more" % [_primaries(start)])
	_check(resume != null and _shows_words(resume),
		"...as wide as its words (%.0f for %.0f)" % [resume.size.x if resume != null else 0.0,
			_words_wide(resume) if resume != null else 0.0])
	var prompt_box: Control = start.get("_prompt_box")
	_check(not prompt_box.is_visible_in_tree() and (middle as GridContainer).columns == 1,
		"...the week's box not shown, What came back the whole width (%d columns)" % (middle as GridContainer).columns)
	var line_d: String = "First house · First car · 2 models · %d parts · built on 2 days this week" % (house_parts + car_parts)
	_check(str(said.get("made")) == line_d,
		"...the line \"%s\" (wanted \"%s\": %d + %d parts in 2 models, on 2 days by the moved clock)"
		% [said.get("made"), line_d, house_parts, car_parts])
	await _picture("%s_2_after_car.png" % _tag)
	start = await _laid_out(start, "2_after_car")

	# (e) A quick build open.
	_shared_fake.start["prompt"] = _week.duplicate(true)
	start = await _back()
	said = start.call("page_state")
	controls = start.call("controls_by_name")
	week = controls.get("start_prompt") as Button
	_check(str(said.get("lead")) == "prompt" and week != null and week.is_visible_in_tree() and slot.is_ancestor_of(week)
		and str(said.get("prompt")) == "Tiny Lighthouse",
		"(e) a quick build open: the week's box leads, \"%s\" (lead %s)" % [said.get("prompt"), said.get("lead")])
	_check(_primaries(start) == ["start_prompt"] and not controls.has("start_continue") and _shows_words(week),
		"...its Start the one primary on the screen (%s), as wide as its words" % [_primaries(start)])
	_check(str(said.get("made")) == line_d, "...the same line under it (\"%s\")" % said.get("made"))
	await _picture("%s_3_quick_build.png" % _tag)
	start = await _laid_out(start, "3_quick_build")

	# (f) Eight days on.
	MadeHere.now_said += 8 * 86400
	start = await _back()
	said = start.call("page_state")
	var line_f: String = "First house · First car · 2 models · %d parts" % (house_parts + car_parts)
	_check(str(said.get("made")) == line_f and MadeHere.days_this_week() == 0,
		"(f) eight days on: \"built on\" left out, never said as 0 (\"%s\")" % said.get("made"))

	# (g) /app?village, as the home's Put it in opens it.
	start.call("close", "closed")
	AppLink._read = true
	AppLink._arguments = PackedStringArray(["--village"])
	_main.set("_start_decided", false)
	_main.call("_maybe_start")
	var opened: bool = false
	for _n: int in 900:
		await process_frame
		store = _main.get("_store")
		if store.known_path() == house_path and not (_main.get("_bar") as ModelBar).is_opening():
			opened = true
			break
	_check(bool(_main.get("_village_asked")) and opened,
		"(g) /app?village: the house this device built opened to be put in (\"%s\")" % store.known_path())
	AppLink._arguments = PackedStringArray()
	_finish()


## Welcome back opened as a return opens it, asked again as a return a
## minute on asks, its answer come: the screen.
func _back() -> Control:
	var start: Control = _main.get("_studio_start")
	if start != null and bool(start.call("is_open")):
		start.call("close", "closed")
		await _a_while(5)
	if start != null:
		start.set("_asked_ms", -1000000)
	var store: ModelStore = _main.get("_store")
	_main.call("_welcome_back", store.list_saved(), false)
	start = _main.get("_studio_start")
	for _n: int in 600:
		await process_frame
		if bool(start.call("is_open")) and str(start.get("asked")) == "ok":
			break
	await _a_while(30)
	await _settle()
	return start


## Welcome back in [param state] as the lead looked at it (backpolish), with
## the server answering and then away, each pictured light and dark
## (back_<width>_<state>[_away]_<theme>.png): "Continue" said once at most
## (once where Continue leads: it stood over a button "Continue “My first
## car”" as a heading); the line of what this device made under the Your
## models heading, not between the lead and it, where it read as the lead
## card's caption; beside What came back, the two columns' headings and
## first cards level, and the week's card with no room under its button.
## Back as it was (answered) after; that screen returned.
func _laid_out(start: Control, state: String) -> Control:
	for away: bool in [false, true]:
		if away:
			_shared_fake.away = true
			start.set("answer", {})
			start = await _back_away()
		var said: String = "%s%s" % [state, ", away" if away else ""]
		var lead: String = str(start.call("page_state").get("lead"))
		var continues: PackedStringArray = []
		for one: Node in start.find_children("*", "Control", true, false):
			var words: String = str(one.get("text")) if (one is Label or one is Button) else ""
			if (one as Control).is_visible_in_tree() and words.contains("Continue"):
				continues.append(words)
		_check(continues.size() <= 1 and (lead != "continue" or continues.size() == 1),
			"(%s) \"Continue\" said once at most, once where it leads (lead %s): %s" % [said, lead, continues])
		var made: Label = start.get("_made")
		var head: Control = start.get("_models_head")
		var title: Label = start.get("_continue_title")
		var slot: Control = start.get("_lead_slot")
		var grid: Control = start.get("_continue")
		if made != null and made.is_visible_in_tree():
			var placed: bool = head != null and made.get_parent() == head and title.is_visible_in_tree() \
				and title.get_parent() == head and title.get_index() < made.get_index() \
				and title.text == "Your models" and made.get_global_rect().end.y <= grid.get_global_rect().position.y + 0.5 \
				and (not slot.is_visible_in_tree() or slot.get_global_rect().end.y <= title.get_global_rect().position.y + 0.5)
			_check(placed, "(%s) the line \"%s\" under the Your models heading, over its models (heading %s, line at %.0f, models at %.0f)"
				% [said, made.text, title.text if title != null else "none", made.get_global_rect().position.y,
					grid.get_global_rect().position.y])
		var middle: GridContainer = start.get("_middle")
		var prompt_box: Control = start.get("_prompt_box")
		if middle.columns == 2 and prompt_box.is_visible_in_tree() and prompt_box.get_parent() == middle:
			var side: Control = middle.get_child(1) as Control
			var heads: Array[float] = [(prompt_box.get_child(0) as Control).get_global_rect().position.y,
				(side.get_child(0) as Control).get_global_rect().position.y]
			var tops: Array[float] = [(prompt_box.get_child(1) as Control).get_global_rect().position.y,
				(side.get_child(1) as Control).get_global_rect().position.y]
			_check(absf(heads[0] - heads[1]) <= 0.5 and absf(tops[0] - tops[1]) <= 0.5,
				"(%s) the week's box and What came back level: headings at %.0f and %.0f, first cards at %.0f and %.0f"
				% [said, heads[0], heads[1], tops[0], tops[1]])
		var card: Control = start.find_child("StartPrompt", true, false) as Control
		var go: Control = start.call("controls_by_name").get("start_prompt") as Control
		if card != null and card.is_visible_in_tree() and go != null and go.is_visible_in_tree():
			var blank: float = card.get_global_rect().end.y - go.get_global_rect().end.y \
				- card.get_theme_stylebox(&"panel").get_margin(SIDE_BOTTOM) * card.get_global_transform().get_scale().y
			_check(absf(blank) <= 1.0, "(%s) the week's card holds no room under its button (%.0f units)" % [said, blank])
			if middle.columns == 2 and middle.is_ancestor_of(card):
				# Beside What came back, none over it either: the card its own height.
				var over: Control = go.get_parent().get_child(go.get_index() - 1) as Control
				var room: float = go.get_global_rect().position.y - over.get_global_rect().end.y
				var stack: float = float((go.get_parent() as Control).get_theme_constant(&"separation"))
				_check(absf(room - stack * card.get_global_transform().get_scale().y) <= 1.0,
					"(%s) beside What came back, the week's card its words' own height: %.0f units over its button, the stack's %.0f"
					% [said, room, stack])
		var shell: Shell = _main.get("_shell")
		for theme: String in ["light", "dark"]:
			shell.run("theme_" + theme)
			await _a_while(12)
			await _picture("%s_%s%s_%s.png" % [_tag, state, "_away" if away else "", theme])
	_shared_fake.away = false
	return await _back()


## Welcome back opened again with the server away: asked, and no answer.
func _back_away() -> Control:
	var start: Control = _main.get("_studio_start")
	if start != null and bool(start.call("is_open")):
		start.call("close", "closed")
		await _a_while(5)
	if start != null:
		start.set("_asked_ms", -1000000)
	var store: ModelStore = _main.get("_store")
	_main.call("_welcome_back", store.list_saved(), false)
	start = _main.get("_studio_start")
	for _n: int in 600:
		await process_frame
		if bool(start.call("is_open")) and str(start.get("asked")) == "away":
			break
	await _a_while(30)
	await _settle()
	_check(str(start.get("asked")) == "away", "Welcome back asked with the server away (asked %s)" % start.get("asked"))
	return start


## Whether [param button] is wide enough for its words, none trimmed.
func _shows_words(button: Button) -> bool:
	return button.size.x + 0.5 >= _words_wide(button) and _words_wide(button) > 0.0


func _words_wide(button: Button) -> float:
	var font: Font = button.get_theme_font(&"font")
	return font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		button.get_theme_font_size(&"font_size")).x if font != null else 0.0


## The names of the primary buttons in sight on [param start]; an unnamed
## one counts as "?".
func _primaries(start: Control) -> Array:
	var names: Dictionary = {}
	var controls: Dictionary = start.call("controls_by_name")
	for key: String in controls:
		names[controls[key]] = key
	var out: Array = []
	var walk: Array[Node] = [start]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		walk.append_array(node.get_children())
		var button: Button = node as Button
		if button != null and button.theme_type_variation == &"PrimaryButton" and button.is_visible_in_tree():
			out.append(names.get(button, "?"))
	out.sort()
	return out


func _finish() -> void:
	MadeHere.now_said = -1
	print("")
	print("%d FAILED" % _failures if _failures else "return_next: every check passed")
	quit(1 if _failures else 0)
