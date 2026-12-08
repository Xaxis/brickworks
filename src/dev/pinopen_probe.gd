## A pin on the studio's first screen pressed (Main._open_came, pinopen
## 2026-12-06): over another of their models it opens the pinned one and
## lights the pin's part from the pins asked for when the first screen listed
## the row (Main._ask_pins_ahead), or at the press, never only after the open:
## op=comments took a second and more of a browser's press that laid the
## model in 40-70 ms. The open's own ask still asks afresh, and what it
## answers is what is shown once it comes. Over the pinned model itself the
## part lights at once.
##
##   godot --headless --path . --script src/dev/pinopen_probe.gd
##
## No network: FakeShared answers op=comments as api/people.js does, each
## answer a few frames after the ask (a round trip), and keeps when each was
## asked and answered. Signed in as partpins_probe signs in. The pinned model
## is saved here with its link, 30 parts in a grid each in a colour of its
## own, so the part a pin means is known by its colour; the other model is
## saved with no link.
##
## (a) Listed ahead: the first screen's rows told (came_listed), its pins
##     asked for then; over the other model the row pressed: the pinned model
##     opened and the pin's part lit as it was laid, before the open's own ask
##     was answered and with nothing asked by the light; once that ask is
##     answered, the pins shown are its (a pin written since the listing is
##     there); the time and where it went told to the page (pin_ms,
##     pin_phases).
## (b) Over the pinned model: lit again, and nothing asked.
## (c) Not listed ahead: asked at the press, before the model was laid, and
##     the part lit as that answer came, before the open's own.
## (d) The ask ahead fails: the part is lit all the same, by an ask after the
##     open, as before this.
## (e) Rows on no part, or on the model open, ask nothing ahead.
## (f) Signed out: the pins asked ahead as them are let go.
##
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends SceneTree

const ID := "Pr0bePinOp"
const TOKEN := "probe.pinopen.token"
const COLOURS: Array[int] = [0, 1, 2, 4, 5, 6, 14, 15, 19, 25, 26, 27, 28, 70, 71, 72, 73, 84, 85,
	191, 212, 226, 272, 288, 308, 320, 321, 322, 323, 326]
const ROWS: Array[String] = ["3001", "3003", "3020", "3022", "3068b"]
## The comment the press is about, and the colour of the part it is on.
const COMMENT := 701
const PINNED_COLOUR := 72
## Frames an answer takes.
const ROUND_TRIP := 8

var _failures: int = 0
var _main: Node
var _placed: Dictionary = {}
var _part_of_colour: Dictionary = {}


class FakeShared extends SharedModels:
	var comment_answer: Dictionary = {}
	## When each op=comments was asked, and answered, in ticks.
	var asks: Array[int] = []
	var answered: Array[int] = []
	## How many asks still to answer 500.
	var failing: int = 0

	func comments(_id: String, _version: int = 0, _token: String = "") -> Dictionary:
		asks.append(Time.get_ticks_msec())
		var fails: bool = failing > 0
		failing -= 1
		# Answered as the server is at the ask.
		var now: Dictionary = comment_answer.duplicate(true)
		for _n: int in ROUND_TRIP:
			await (Engine.get_main_loop() as SceneTree).process_frame
		answered.append(Time.get_ticks_msec())
		if fails:
			return {"code": 500, "body": {"error": "probe: the database is busy"}}
		return {"code": 200, "body": now}

	func talk_asks(_token: String, _model: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"asks": [], "every": 20}}


func _initialize() -> void:
	_run()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	await process_frame
	var fake := FakeShared.new()
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", fake)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	var account: Account = _main.get("_account")
	var bar: ModelBar = _main.get("_bar")
	await account.deployment.wait()
	account.email = "delivered+pinopen-app@resend.dev"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	# The two models saved here, as their account brought them.
	DirAccess.make_dir_recursive_absolute(ModelStore.SAVE_DIR)
	var pinned_path: String = ModelStore.SAVE_DIR + "Probe Pinned.ldr"
	var other_path: String = ModelStore.SAVE_DIR + "Probe Other.ldr"
	_write(pinned_path, _model_text("Probe Pinned", true))
	_write(other_path, _model_text("Probe Other", false))
	fake.comment_answer = {"model": ID, "ready": true, "version": 1, "newest": 1, "open": true,
		"replies": true, "pins": true, "count": 1, "comments": [_a_pin(COMMENT, PINNED_COLOUR)],
		"you": {"signed_in": true, "may_write": true, "why_not": "", "owner": true}}
	var item: Dictionary = {"kind": "comment", "model": ID, "comment": COMMENT, "pinned": true,
		"who": "Probe Friend", "said": "This one wants a slope on top."}
	# The page's telling of the first screen, which the press's time is in.
	_main.call("_studio_start_now")

	var listed: Callable = (_main.get("_studio_start") as Object).get("came_listed")
	_check(listed.is_valid(), "the first screen tells the studio the rows it lists (came_listed)")
	if not listed.is_valid():
		_finish()
		return

	print("\n(a) listed ahead, pressed over the other model")
	await _open_other(bar, other_path)
	var asked: int = fake.asks.size()
	listed.call([item, item.duplicate()])
	_check(fake.asks.size() == asked + 1, "(a) its pins asked for as the row is listed, once a model (%d asks)"
		% (fake.asks.size() - asked))
	for _n: int in ROUND_TRIP + 4:
		await process_frame
	# A pin written after the listing, which the open's own ask answers.
	(fake.comment_answer["comments"] as Array).append(_a_pin(COMMENT + 1, COLOURS[3]))
	asked = fake.asks.size()
	var answers: int = fake.answered.size()
	await _press(item)
	var lit: int = _lit()
	var meant: int = _brick_coloured(_main.get("_world"), PINNED_COLOUR)
	var phases: Dictionary = _main.get("_came_phases")
	print("     pin_ms %d, phases %s" % [int(_main.get("_came_lit_ms")), phases])
	_check(_share_id() == ID and meant != 0 and lit == meant,
		"(a) the pinned model opened and the pin's part lit (lit %d, the part %d)" % [lit, meant])
	_check(fake.asks.size() == asked + 1 and fake.answered.size() == answers,
		"(a) lit from the answer asked ahead, as the model was laid: the open's own ask (%d) not answered yet (%d)"
		% [fake.asks.size() - asked, fake.answered.size() - answers])
	_check(int(phases.get("pins", -1)) == 0 and phases.has("opened")
		and int(phases.get("lit", -1)) == int(_main.get("_came_lit_ms")),
		"(a) the time and where it went kept for the page (pin_ms %d, %s)" % [int(_main.get("_came_lit_ms")), phases])
	var told: Dictionary = _main.call("_start_state")
	_check(told.get("pin_phases") == phases and int(told.get("pin_ms", -1)) == int(_main.get("_came_lit_ms")),
		"(a) the page told them (studio_start.pin_ms, pin_phases)")
	_check((_main.get("_pins_ahead") as Dictionary).is_empty(), "(a) the answer asked ahead let go once used")
	for _n: int in ROUND_TRIP + 4:
		await process_frame
	var shown: int = (_main.get("_part_pins") as Node).call("pinned").size()
	_check(shown == 2 and _lit() == meant,
		"(a) once the open's own ask is answered, its pins are shown, the one written since too (%d), the part still lit"
		% shown)
	(fake.comment_answer["comments"] as Array).pop_back()

	print("\n(b) over the pinned model itself")
	(_main.get("_builder") as Builder).clear_selection()
	asked = fake.asks.size()
	await _press(item)
	_check(_lit() == meant and int(_main.get("_came_lit_ms")) >= 0
		and (_main.get("_builder") as Builder).selection.has(meant),
		"(b) the part lit and selected again (%d ms)" % int(_main.get("_came_lit_ms")))
	_check(fake.asks.size() == asked, "(b) nothing asked: its pins are known (%d asks)" % (fake.asks.size() - asked))

	print("\n(c) not listed ahead, pressed over the other model")
	await _open_other(bar, other_path)
	asked = fake.asks.size()
	answers = fake.answered.size()
	await _press(item)
	var pressed: int = int(_main.get("_came_pressed_ms"))
	phases = _main.get("_came_phases")
	var asks: Array = fake.asks.slice(asked).map(func(at: int) -> int: return at - pressed)
	print("     pin_ms %d, phases %s, asks at %s ms from the press" % [int(_main.get("_came_lit_ms")), phases, asks])
	_check(_share_id() == ID and _lit() == _brick_coloured(_main.get("_world"), PINNED_COLOUR),
		"(c) the pinned model opened and the pin's part lit")
	_check(not asks.is_empty() and int(asks[0]) <= int(phases.get("opened", -1)),
		"(c) its pins asked at the press, before the model was laid (asked at %s ms, laid at %s ms)"
		% [asks[0] if not asks.is_empty() else -1, phases.get("opened", -1)])
	_check(fake.answered.size() - answers < fake.asks.size() - asked,
		"(c) lit as that answer came, before the open's own (%d asks, %d answered)"
		% [fake.asks.size() - asked, fake.answered.size() - answers])

	print("\n(d) the ask ahead fails")
	await _open_other(bar, other_path)
	fake.failing = 1
	listed.call([item])
	for _n: int in ROUND_TRIP + 4:
		await process_frame
	asked = fake.asks.size()
	await _press(item)
	_check(_share_id() == ID and _lit() == _brick_coloured(_main.get("_world"), PINNED_COLOUR)
		and int(_main.get("_came_lit_ms")) >= 0,
		"(d) the part lit all the same, by an ask after the open (%d asks)" % (fake.asks.size() - asked))

	print("\n(e) rows that ask nothing ahead")
	asked = fake.asks.size()
	listed.call([item, {"kind": "comment", "model": "Pr0beNoPin", "comment": 9, "pinned": false},
		{"kind": "photo", "model": "Pr0bePhoto", "pinned": false}])
	_check(fake.asks.size() == asked and (_main.get("_pins_ahead") as Dictionary).is_empty(),
		"(e) none for a row on no part, nor for the model open (%d asks)" % (fake.asks.size() - asked))

	print("\n(f) signed out")
	await _open_other(bar, other_path)
	listed.call([item])
	var held: int = (_main.get("_pins_ahead") as Dictionary).size()
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	_check(held == 1 and (_main.get("_pins_ahead") as Dictionary).is_empty(),
		"(f) the pins asked ahead as them go with the sign-out (%d held, then %d)"
		% [held, (_main.get("_pins_ahead") as Dictionary).size()])
	_finish()


## The link of the model open now. Read from Main each time: each tab has
## its own store and world, bound onto Main as the tab opens (DocRebind),
## so one taken at the start is the first tab's, never the pinned model's
## (since document tabs, rel-m398: (a), (c) and (d) failed on a store that
## still had the other model).
func _share_id() -> String:
	return (_main.get("_store") as ModelStore).share_id


func _lit() -> int:
	return int((_main.get("_part_pins") as Node).get("lit")) if _main.get("_part_pins") != null else 0


## [param item] pressed (Main._open_came), waited for up to 20 s of frames: a
## question over the model open would hold it, and is a FAIL, not a hang.
func _press(item: Dictionary) -> void:
	var done: Array[bool] = [false]
	var run := func() -> void:
		await _main.call("_open_came", item)
		done[0] = true
	run.call()
	var began: int = Time.get_ticks_msec()
	while not done[0] and Time.get_ticks_msec() - began < 20000:
		await process_frame
	if not done[0]:
		_check(false, "the press ended (still waiting after 20 s: a question over the model open?)")
		_finish()


## [param path] opened as File › Open does, and the pins of the model open
## before it let go (it has no link).
func _open_other(bar: ModelBar, path: String) -> void:
	var placed: int = await bar.open_with_progress(path)
	bar.opened.emit(placed)
	for _n: int in 30:
		await process_frame
	var store: ModelStore = _main.get("_store")
	_check(placed > 0 and store.share_id.is_empty(), "the other model open, with no link (%d parts)" % placed)


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## 30 parts, 6 across and 5 deep, each its own colour; with its link's meta
## line when [param with_link].
func _model_text(title: String, with_link: bool) -> String:
	var lines: PackedStringArray = PackedStringArray(["0 " + title, "0 Name: %s.ldr" % title,
		"0 Author: Brickworks"])
	if with_link:
		lines.append(ModelStore.SHARE_META + ID)
	var n: int = 0
	for row: int in ROWS.size():
		for column: int in 6:
			var colour: int = COLOURS[n]
			var at := [float((column - 2) * 120 - 60), 0.0, float((row - 2) * 80)]
			if with_link:
				_placed[colour] = at
				_part_of_colour[colour] = ROWS[row]
			lines.append("1 %d %d %d %d 1 0 0 0 1 0 0 0 1 %s.dat" % [colour, int(at[0]), int(at[1]),
				int(at[2]), ROWS[row]])
			n += 1
		lines.append("0 STEP")
	return "\n".join(lines) + "\n"


func _a_pin(id: int, colour: int) -> Dictionary:
	return {"id": id, "version": 1, "step": null, "on_step": null, "body": "This one wants a slope on top.",
		"at": "2026-12-06T10:00:00+00:00", "edited_at": null, "by": "Probe Friend", "handle": null,
		"by_owner": false, "mine": false, "hidden": false, "older": false, "said": "on version 1",
		"parent": null, "resolved": false, "resolved_at": null,
		"pin": {"part": _part_of_colour.get(colour, "3001"), "colour": colour, "at": _placed.get(colour, [0, 0, 0]),
			"section": "", "line": 4, "near": [], "full": true}}


func _brick_coloured(world: BrickWorld, colour: int) -> int:
	for brick: BrickWorld.Brick in world.bricks():
		if brick.color_code == colour:
			return brick.id
	return 0


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "a pin pressed on the first screen: every check passed")
	quit(1 if _failures else 0)
