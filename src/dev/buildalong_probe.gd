## Build along (docs/APP_UX12.md, unit 7 buildalong): Build it reads each
## step aloud, ticks each part off as it is tapped, lights the next, and turns
## to the next step on a tap anywhere on the model.
##
##   godot --path . --resolution 1280x800 --script src/dev/buildalong_probe.gd
##   PROBE_SIZE=1280x800 tools/probe.sh buildalong_probe      a desk's, by the mouse
##   PROBE_SIZE=390x844 tools/probe.sh buildalong_probe       a phone's, by a finger
##
## No network, and nothing said out loud: api/share.js is played by a stand-in
## that answers with a set's file, and under a probe BuildVoice keeps what it
## would have said (BuildVoice.heard) with when. Narrower than 700 points every
## press is a finger's (InputEventScreenTouch, the click emulated from it),
## wider the mouse's. On five sets, 346-2, 6657-1, 6660-1, 8808-1 and 31031-1,
## each opened as a shared link and built from its cover:
##   1. Build it opens with the speaker offered and on; the cover says nothing.
##   2. Start: step 1's words within 300 ms of the press, short (under 220
##      characters), its number and its first part's name in them; the card's
##      tick list is the step's parts, lot for lot, none ticked; the first is
##      lit, its ring on the card and the blue line round where it goes on.
##   3. Its picture tapped: ticked off, and the next lit (or none, all found);
##      tapped again, back.
##   4. A tap on the model is Next: step 2's words within 300 ms, the ticks
##      afresh; a drag across the model turns it and is no Next, nothing said.
##   5. The speaker tapped off: kept off; a tap on the model goes on to step 3
##      and nothing is said. Tapped on again: Next says step 4.
## And on the first set, step words in German, French and Spanish, each in that
## language's voice ("de-DE", "fr-FR", "es-ES"). Last, on the largest model
## (Orthanc) at its biggest step: its words and a tick with the next lit each
## take under a frame (16 ms). Pictures in --pictures=DIR
## (shots/buildalong/ unless named), by the window's size. Exits non-zero
## when a check fails.
extends SceneTree

const SETS := ["346-2", "6657-1", "6660-1", "8808-1", "31031-1"]
const SET_DIR := "res://vendor/omr/files/"
## The bar: a step's words start within this of the press, ms.
const WITHIN_MS := 300
const SHORT := 220
const WATCHDOG := 1500.0
const LANGUAGES := {"de": ["de-DE", "Schritt"], "fr": ["fr-FR", "Étape"], "es": ["es-ES", "Paso"]}

var _failures: int = 0
var _size: String = ""
var _touch: bool = false
var _pictures: String = "res://shots/buildalong/"
## Every press-to-words delay, ms.
var _delays: Array[int] = []


class FakeShared extends SharedModels:
	var answer: Dictionary = {}

	func fetch(_id: String, _version: int = 0) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return answer

	func built(_id: String, _device: String, _version: int = 1) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"counted": true, "builds": 1}}

	func comments(_id: String, _version: int = 0, _token: String = "") -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"comments": [], "open": true, "you": {"signed_in": false}}}


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=").trim_suffix("/") + "/"
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("buildalong_probe: WATCHDOG after %d s" % int(WATCHDOG))
		quit(4))
	_run()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	await process_frame
	var size: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [size.x, size.y]
	_touch = size.x < 700
	print("buildalong_probe: a %s window, by %s" % [_size, "a finger" if _touch else "the mouse"])
	BuildSteps._kept.clear()
	BuildVoice.keep(true)
	var first: bool = true
	for set_id: String in SETS:
		var text: String = FileAccess.get_file_as_string(SET_DIR + set_id + ".mpd")
		if text.is_empty():
			_ok(false, "%s: no %s%s.mpd" % [set_id, SET_DIR, set_id])
			continue
		await _one_set(set_id, text, first)
		first = false
	await _largest()
	_delays.sort()
	print("\nwords after a press: %d presses, %s ms (most %d, bar %d)" % [_delays.size(),
		_delays, _delays[-1] if not _delays.is_empty() else -1, WITHIN_MS])
	print("\nbuildalong_probe: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	quit(1 if _failures else 0)


func _one_set(set_id: String, text: String, languages: bool) -> void:
	print("\n== %s" % set_id)
	var main: Node = await _open("Bu1ld" + set_id.replace("-", ""), text, set_id)
	var mode: BuildMode = await _build_it(main)
	var pages: BuildSteps = main.get("_build_pages")
	if not _ok(mode.is_open() and pages != null and pages.last() >= 4,
			"%s: Build it opens the step player (%d steps)" % [set_id, pages.last() if pages != null else 0]):
		await _close(main)
		return
	var world: BrickWorld = main.get("_world")

	# 1. The speaker, and the cover's silence.
	var along: Dictionary = mode.along_state()
	_ok(bool(along["sound_offered"]) and bool(along["sound"]) and mode.controls_by_name().has("build_sound"),
		"1. the speaker offered and on (%s, %s)" % [along["sound_offered"], along["sound"]])
	var targets: Dictionary = mode.page_state().get("targets", {})
	var sound_size: Array = targets.get("build_sound", [0, 0])
	_ok(float(sound_size[0]) >= 44.0 and float(sound_size[1]) >= 44.0,
		"   ...a fingertip each way (%s points)" % [sound_size])
	_ok(str(along["spoken"]).is_empty(), "   the cover says nothing (\"%s\")" % along["spoken"])

	# 2. Start: step 1's words, ticks and the lit part.
	var heard: int = BuildVoice.heard.size()
	var at: int = await _tap(mode.controls_by_name()["build_next"])
	var said: Dictionary = await _said(heard, 1, at)
	var lots: Array[Dictionary] = pages.lots(1)
	_check_words(said, 1, pages, lots, "2. Start")
	_check_ticks(mode, lots, "   step 1")
	await _check_lit(main, mode, world, pages, 1, 0, "   step 1, before a tick")

	# 3. Tick the first part off, and back.
	var frame: Control = mode.controls_by_name().get("build_lot_0")
	if _ok(frame != null, "3. the first part's picture is on the card"):
		await _tap(frame)
		along = mode.along_state()
		var ticks: Array = along["ticks"]
		_ok(not ticks.is_empty() and bool(ticks[0]["ticked"]),
			"   tapped: ticked off (%s)" % [ticks.map(func(t: Dictionary) -> bool: return t["ticked"])])
		await _check_lit(main, mode, world, pages, 1, 1 if lots.size() > 1 else -1, "   ...and the next lit")
		await _shot("%s_ticked" % set_id)
		await _tap(frame)
		_ok(not bool(mode.along_state()["ticks"][0]["ticked"]), "   tapped again: back on the list")
		await _check_lit(main, mode, world, pages, 1, 0, "   ...and lit again")

	# 4. A tap on the model is Next; a drag is not.
	heard = BuildVoice.heard.size()
	var view: Rect2 = mode.free_rect()
	at = await _tap_at(view.get_center())
	said = await _said(heard, 2, at)
	_ok(int(main.call("build_state")["page"]) == 2,
		"4. a tap on the model turns to step 2 (page %d)" % int(main.call("build_state")["page"]))
	_check_words(said, 2, pages, pages.lots(2), "   step 2")
	_check_ticks(mode, pages.lots(2), "   step 2, afresh")
	await _check_lit(main, mode, world, pages, 2, 0, "   step 2")
	await _shot("%s_step2" % set_id)
	heard = BuildVoice.heard.size()
	await _drag(view.get_center() - Vector2(view.size.x * 0.08, 0), view.get_center() + Vector2(view.size.x * 0.08, 0))
	_ok(int(main.call("build_state")["page"]) == 2 and BuildVoice.heard.size() == heard,
		"   a drag across the model turns it: still step %d, nothing said" % int(main.call("build_state")["page"]))
	await _check_lit(main, mode, world, pages, 2, 0, "   step 2, turned", true)
	await _shot("%s_turned" % set_id)

	# 5. The speaker off, then on.
	await _tap(mode.controls_by_name()["build_sound"])
	along = mode.along_state()
	_ok(not bool(along["sound"]) and not BuildVoice.recall(),
		"5. the speaker tapped off: off, and kept so (%s)" % BuildVoice.recall())
	heard = BuildVoice.heard.size()
	await _tap_at(mode.free_rect().get_center())
	await _frames(20)
	_ok(int(main.call("build_state")["page"]) == 3 and BuildVoice.heard.size() == heard,
		"   a tap on the model: step %d, and nothing said (%d new)" % [
			int(main.call("build_state")["page"]), BuildVoice.heard.size() - heard])
	await _shot("%s_quiet" % set_id)
	await _tap(mode.controls_by_name()["build_sound"])
	_ok(bool(mode.along_state()["sound"]) and BuildVoice.recall(), "   tapped on again: on")
	heard = BuildVoice.heard.size()
	at = await _tap(mode.controls_by_name()["build_next"])
	said = await _said(heard, 4, at)
	_check_words(said, 4, pages, pages.lots(4), "   Next: step 4")

	if languages:
		print("\n   the words in German, French and Spanish")
		var page: int = 4
		for code: String in LANGUAGES:
			Language.apply(code)
			page += 1
			if page > pages.last():
				break
			heard = BuildVoice.heard.size()
			at = await _tap(mode.controls_by_name()["build_next"])
			said = await _said(heard, page, at)
			var want: Array = LANGUAGES[code]
			_ok(str(said.get("lang", "")) == str(want[0]) and str(said.get("text", "")).begins_with(str(want[1]))
					and str(said.get("text", "")) == BuildVoice.words_for(page, pages.caption(page),
						pages.note(page), pages.lots(page)),
				"   %s: \"%s\" in %s" % [code, said.get("text", ""), said.get("lang", "none")])
		Language.apply("en")
	await _close(main)


func _check_words(said: Dictionary, page: int, pages: BuildSteps, lots: Array[Dictionary], what: String) -> void:
	var text: String = str(said.get("text", ""))
	var delay: int = int(said.get("delay", -1))
	if delay >= 0:
		_delays.append(delay)
	var number: String = "Step %d of %d" % [page, pages.steps[-1].number]
	# The step's own words: its first part named by its name's first word.
	var named: bool = lots.is_empty() or text.contains(str(lots[0]["name"]).get_slice(" ", 0))
	var own: String = BuildVoice.words_for(page, pages.caption(page), pages.note(page), lots)
	_ok(not said.is_empty() and delay >= 0 and delay <= WITHIN_MS and text.begins_with(number)
			and named and text == own and text.length() <= SHORT and str(said.get("lang", "")) == "en-US",
		"%s: said within %d ms (%d): \"%s\"" % [what, WITHIN_MS, delay, text])


## The card's tick list, lot for lot, is the page's parts, none ticked.
func _check_ticks(mode: BuildMode, lots: Array[Dictionary], what: String) -> void:
	var ticks: Array = mode.along_state()["ticks"]
	var same: bool = ticks.size() == lots.size()
	for n: int in mini(ticks.size(), lots.size()):
		var tick: Dictionary = ticks[n]
		same = same and str(tick["part"]) == str(lots[n]["part"]) and int(tick["colour"]) == int(lots[n]["colour"]) \
			and int(tick["count"]) == int(lots[n]["count"]) and not bool(tick["ticked"])
	_ok(same, "%s: the tick list is the step's %d lots (%d listed, none ticked)" % [what, lots.size(), ticks.size()])


## [param want] lit (-1: none): on the card, and the blue line in the view
## round where that lot goes on, as the world draws it. [param turned]: the
## view turned by hand, which may take the part out of sight; its line is
## counted only while its middle is in the view.
func _check_lit(main: Node, mode: BuildMode, world: BrickWorld, pages: BuildSteps, page: int, want: int,
		what: String, turned: bool = false) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var along: Dictionary = mode.along_state()
	var outline: SelectionOutline = main.get("_hover_outline")
	var lots: Array[Dictionary] = pages.lots(page)
	# The line as drawn: its blue's pixels in the model's part of the window
	# (the card's ring is the same blue, so the card is left out).
	var blue: int = _blue_in(mode.free_rect())
	if want < 0:
		_ok(int(along["lit"]) == -1 and not outline.visible and blue < 6,
			"%s: none lit, all found (lit %d, line %s, %d blue pixels in the view)" % [what, int(along["lit"]),
				outline.visible, blue])
		return
	var bricks: Dictionary = pages.bricks_of(page, str(lots[want]["part"]), int(lots[want]["colour"]))
	var box: AABB = world.drawn_as(bricks)[2]
	var got: AABB = outline.get("_bounds")
	var ring: bool = bool((mode.controls_by_name()["build_lot_%d" % want] as Control).get_meta("lit", false))
	var camera: Camera3D = root.get_camera_3d()
	var middle: Vector3 = box.get_center()
	var seen: bool = camera != null and not camera.is_position_behind(middle) \
		and mode.free_rect().has_point(camera.unproject_position(middle))
	if turned and not seen:
		print("  --    %s: the turn took the part out of sight; its line not counted" % what)
	_ok(int(along["lit"]) == want and ring and outline.visible and (blue >= 40 or (turned and not seen))
			and not bricks.is_empty() and got.position.distance_to(box.position) < 0.5
			and got.size.distance_to(box.size) < 0.5,
		"%s: lot %d lit (%s), its ring on the card %s, the blue line round its %d part%s: %d blue pixels" % [
			what, want, lots[want]["name"], ring, bricks.size(), "" if bricks.size() == 1 else "s", blue])


## Pixels of the lit blue (SelectionOutline.LIT) in [param area], points.
func _blue_in(area: Rect2) -> int:
	var image: Image = root.get_texture().get_image()
	var scale: Vector2 = Vector2(image.get_size()) / root.get_visible_rect().size
	var from: Vector2i = Vector2i((area.position * scale).floor()).max(Vector2i.ZERO)
	var to: Vector2i = Vector2i((area.end * scale).ceil()).min(image.get_size())
	var lit: Color = SelectionOutline.LIT
	var count: int = 0
	for y: int in range(from.y, to.y):
		for x: int in range(from.x, to.x):
			var pixel: Color = image.get_pixel(x, y)
			if absf(pixel.r - lit.r) < 0.08 and absf(pixel.g - lit.g) < 0.08 and absf(pixel.b - lit.b) < 0.08:
				count += 1
	return count


## The newest words said for [param page] after [param before] entries, and
## how long after [param at] (ms) they were asked for; {} after 3 s.
func _said(before: int, page: int, at: int) -> Dictionary:
	var since: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 3000:
		for n: int in range(BuildVoice.heard.size() - 1, before - 1, -1):
			var one: Dictionary = BuildVoice.heard[n]
			if int(one["step"]) == page:
				var out: Dictionary = one.duplicate()
				out["delay"] = int(one["at"]) - at
				return out
		await process_frame
	return {}


func _open(id: String, text: String, called: String) -> Node:
	var fake := FakeShared.new()
	fake.answer = {"code": 200, "body": {"id": id, "name": called, "author": "Probe Builder",
		"parts": 100, "url": "https://brickworks.diy/m/" + id, "model": text}}
	var main: Node = load("res://src/main.tscn").instantiate()
	main.set("_viewing", id)
	main.set("_shared", fake)
	root.add_child(main)
	var view: ShareView = null
	for _n: int in 1200:
		await process_frame
		view = main.get("_share_view")
		if view != null and view.state in ["ready", "failed", "gone"]:
			break
	_ok(view != null and view.state == "ready", "%s opened as a shared link (%s)" % [called,
		view.state if view != null else "no viewer"])
	var steps: StepsBar = main.get("_steps")
	var since: int = Time.get_ticks_msec()
	while steps != null and steps.is_starting() and Time.get_ticks_msec() - since < 120000:
		await process_frame
	await _frames(20)
	return main


## Time: on the largest model (Orthanc) at its biggest step, what Build along
## adds to a press, its words and a tick with the next lit, each well inside a
## frame (16 ms), timed as it runs.
func _largest() -> void:
	print("\n== orthanc, the largest model")
	var text: String = FileAccess.get_file_as_string("res://models/orthanc.ldr")
	if not _ok(not text.is_empty(), "Orthanc: res://models/orthanc.ldr read"):
		return
	var main: Node = await _open("Bu1ldOrthnc", text, "orthanc")
	var mode: BuildMode = await _build_it(main)
	var pages: BuildSteps = main.get("_build_pages")
	if not _ok(mode.is_open() and pages != null and pages.last() >= 1, "Orthanc: Build it opens the step player"):
		await _close(main)
		return
	var big: int = 1
	var most: int = 0
	for page: int in range(1, pages.last() + 1):
		var count: int = 0
		for lot: Dictionary in pages.lots(page):
			count += int(lot.get("count", 1))
		if count > most:
			most = count
			big = page
	main.call("_build_go", big)
	await _settle()
	var lots: Array[Dictionary] = pages.lots(big)
	var started: int = Time.get_ticks_usec()
	var words: String = BuildVoice.words_for(big, "", "", lots)
	var words_us: int = Time.get_ticks_usec() - started
	var worst_us: int = 0
	for index: int in [0, 0, mini(1, lots.size() - 1)]:
		started = Time.get_ticks_usec()
		mode.tick(index)
		worst_us = maxi(worst_us, Time.get_ticks_usec() - started)
		await _frames(2)
	_ok(not words.is_empty() and words_us < 16000 and worst_us < 16000,
		"Orthanc, step %d of %d (%d parts in %d lots): its words in %.2f ms, a tick and the next lit in at most %.2f ms (a frame 16)" % [
			big, pages.last(), most, lots.size(), words_us / 1000.0, worst_us / 1000.0])
	await _close(main)


func _close(main: Node) -> void:
	main.call("_leave_build")
	# The pages work out their turns a slice a frame for as long as the app
	# runs; a probe that frees the app stops them first (on Orthanc, 607
	# steps, they were still going and read its freed world).
	var pages: BuildSteps = main.get("_build_pages")
	if pages != null:
		pages.stop()
	await _frames(2)
	main.queue_free()
	await process_frame
	await process_frame


func _build_it(main: Node) -> BuildMode:
	var view: ShareView = main.get("_share_view")
	await _tap(view.controls_by_name()["view_build"])
	var mode: BuildMode = main.get("_build_mode")
	var since: int = Time.get_ticks_msec()
	while not mode.is_open() and Time.get_ticks_msec() - since < 60000:
		await process_frame
	await _settle()
	return mode


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _settle() -> void:
	await _frames(12)
	await RenderingServer.frame_post_draw


## A press on [param control]'s middle, a finger's or the mouse's; when it was
## let go of, ms.
func _tap(control: Control) -> int:
	return await _tap_at(control.get_global_rect().get_center())


func _tap_at(at: Vector2) -> int:
	var up: int = 0
	for down: bool in [true, false]:
		var event: InputEvent
		if _touch:
			var touch := InputEventScreenTouch.new()
			touch.index = 0
			touch.pressed = down
			touch.position = _as_event(at)
			event = touch
		else:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
			click.position = _as_event(at)
			click.global_position = click.position
			event = click
		if not down:
			up = Time.get_ticks_msec()
		Input.parse_input_event(event)
		await process_frame
	await _settle()
	return up


func _drag(from: Vector2, to: Vector2) -> void:
	if _touch:
		var down := InputEventScreenTouch.new()
		down.index = 0
		down.pressed = true
		down.position = _as_event(from)
		Input.parse_input_event(down)
	else:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.button_mask = MOUSE_BUTTON_MASK_LEFT
		press.position = _as_event(from)
		press.global_position = press.position
		Input.parse_input_event(press)
	await process_frame
	for n: int in 8:
		var at: Vector2 = from.lerp(to, float(n + 1) / 8.0)
		if _touch:
			var drag := InputEventScreenDrag.new()
			drag.index = 0
			drag.position = _as_event(at)
			drag.relative = _as_event((to - from) / 8.0)
			Input.parse_input_event(drag)
		else:
			var move := InputEventMouseMotion.new()
			move.button_mask = MOUSE_BUTTON_MASK_LEFT
			move.position = _as_event(at)
			move.global_position = move.position
			move.relative = _as_event((to - from) / 8.0)
			Input.parse_input_event(move)
		await process_frame
	if _touch:
		var up := InputEventScreenTouch.new()
		up.index = 0
		up.pressed = false
		up.position = _as_event(to)
		Input.parse_input_event(up)
	else:
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.pressed = false
		release.position = _as_event(to)
		release.global_position = release.position
		Input.parse_input_event(release)
	await _settle()


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	if rect.x <= 0.0 or rect.y <= 0.0:
		return at
	return at * (Vector2(DisplayServer.window_get_size()) / rect)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	root.get_texture().get_image().save_png("%s%s_%s.png" % [ProjectSettings.globalize_path(_pictures),
		_size, name])


func _ok(ok: bool, what: String) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok
