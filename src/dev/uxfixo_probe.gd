## The Booklet, Render and Steps on a real model (uxfixO, uxaudit7 items 3, 4
## and 7), on the 797-part corner shop, windowed:
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixo_probe.gd
##   tools/probe.sh uxfixo_probe --pictures=DIR
##   PROBE_SIZE=1024x768 tools/probe.sh uxfixo_probe --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh uxfixo_probe --pictures=DIR
##
## #3: closing the Booklet left the timeline it had opened at step 16, 226 of
## 797 parts up, with nothing saying the rest was hidden. Here the timeline is
## left at a step and shut, the Booklet opens it, a step is moved to, and the
## Booklet's × shuts it again with the whole shop up; opened over a timeline
## already up at step 5, its × puts the timeline back at step 5, still up.
##
## #7: the timeline opened on step 1 of the shop showed one 1×1 on a 32×32
## plate from across the room. Here the step's new parts are measured on the
## screen as the timeline opens on step 1 and as Next goes on: step 1, the
## plate itself since the shop's steps were put in building order, framed
## whole; step 2's walls framed on what they add and what they stand on, the
## new parts a real share of the view, not a speck; shut, the whole shop is
## back in view. The Steps tab's first row picture is timed and pictured.
##
## #4: Render showed a black (grey on a phone) box for the whole render and,
## on a phone, the shop a third of the picture's width. Here a picture "As
## in the window" at 1080p Good is rendered: its frames are shown as they
## land (more than one before it ends), and the shop fills the picture.
##
## Pictures dark and light. --pictures=DIR (never --out, the app's export).
extends SceneTree

var _main: Node
var _failures: int = 0
var _out: String = ""
var _size: String = ""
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


func _shot(name: String, both: bool = true) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	root.warp_mouse(Vector2(root.size.x - 4, root.size.y - 4))
	for theme: String in (["dark", "light"] if both else [ThemeChoice.chosen()]):
		if both:
			ThemeChoice.choose(theme)
		await _frames(12)
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		var path: String = _out.path_join("uxfixo_%s_%s_%s.png" % [_size, name, theme])
		if image != null and image.save_png(path) == OK:
			print("    picture: %s" % path)
	if both:
		ThemeChoice.choose("dark")
		await _frames(8)


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	var window: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [window.x, window.y]
	_phone = window.x < 600
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	(_main.get("_store") as ModelStore).keeps = false
	ThemeChoice.choose("dark")
	print("uxfixo: a %s window" % _size)
	_main.call("_open", "res://models/corner_shop.ldr")
	for _n: int in 3600:
		await process_frame
		if (_main.get("_world") as BrickWorld).brick_count() > 700:
			break
	await create_timer(2.0).timeout
	await _frames(30)
	var steps: StepsBar = _main.get("_steps") as StepsBar
	if steps.booklet_panel != null:
		await _booklet(steps)
	await _framing(steps)
	if not _phone:
		await _steps_tab()
	await _render()
	print("\nuxfixo: %d failures" % _failures)
	print("uxfixo: %s" % ("passed" if _failures == 0 else "FAILED"))
	quit(0 if _failures == 0 else 1)


## Until the timeline is up and its steps worked out, or shut.
func _settle(steps: StepsBar) -> void:
	for _n: int in 3600:
		await process_frame
		if not steps.is_starting():
			break
	await _frames(20)


## Every part of the model up: none is left ahead of the timeline.
func _whole_up() -> bool:
	var builder: Builder = _main.get("_builder") as Builder
	return (builder.lattice.ahead as Dictionary).is_empty()


# -- #3: the Booklet's close puts back what it found ---------------------------


func _booklet(steps: StepsBar) -> void:
	print("\n#3 the Booklet's close")
	if steps.is_playing_back():
		await _main.call("_toggle_steps")
		await _settle(steps)
	# The timeline opened, left at step 16 and shut (Done), as the walk left it.
	await _main.call("_toggle_steps")
	await _settle(steps)
	steps.show_step(16)
	await _frames(10)
	await _main.call("_toggle_steps")
	await _settle(steps)
	_check("the timeline shut, the whole shop up", not steps.is_playing_back() and _whole_up())
	await _main.call("toggle_booklet")
	for _n: int in 1800:
		await process_frame
		if steps.booklet_open() and not steps.is_starting():
			break
	await create_timer(1.0).timeout
	var opened_at: Instructions.Step = steps.current_step()
	_check("the tool bar's Booklet opens it with the timeline (step %s)" % [
		opened_at.number if opened_at != null else "-"], steps.booklet_open() and steps.is_playing_back())
	steps.show_step(40)
	await _frames(10)
	var shut: Button = steps.controls_by_name().get("booklet_close") as Button
	if not _check("the Booklet has its ×", shut != null):
		return
	shut.pressed.emit()
	await _settle(steps)
	await create_timer(1.0).timeout
	_check("its × shuts the Booklet and the timeline it opened: the whole shop up again (timeline up %s)"
		% steps.is_playing_back(), not steps.booklet_open() and not steps.is_playing_back() and _whole_up())
	await _shot("booklet_closed")
	# Over a timeline already up at step 5: back to step 5, the timeline up.
	await _main.call("_toggle_steps")
	await _settle(steps)
	steps.show_step(5)
	await _frames(10)
	await _main.call("toggle_booklet")
	for _n: int in 600:
		await process_frame
		if steps.booklet_open():
			break
	await _frames(20)
	steps.show_step(30)
	await _frames(10)
	shut.pressed.emit()
	await _frames(30)
	var back: Instructions.Step = steps.current_step()
	_check("opened over the timeline at step 5, its × leaves the timeline up at step 5 (step %s)"
		% [back.number if back != null else "-"], not steps.booklet_open() and steps.is_playing_back()
		and back != null and back.number == 5)
	await _main.call("_toggle_steps")
	await _settle(steps)


# -- #7: a step framed on what it adds and what it stands on --------------------


## The screen rect of [param box] as the window's camera draws it.
func _on_screen(box: AABB) -> Rect2:
	var camera: Camera3D = _main.get("_camera") as Camera3D
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for n: int in 8:
		var at: Vector2 = camera.unproject_position(box.get_endpoint(n))
		low = low.min(at)
		high = high.max(at)
	return Rect2(low, high - low)


## The boxes of [param step]'s new parts, merged.
func _fresh_box(step: Instructions.Step) -> AABB:
	var world: BrickWorld = _main.get("_world") as BrickWorld
	var library: PartLibrary = _main.get("_library") as PartLibrary
	var box := AABB()
	var any: bool = false
	for id: int in step.brick_ids:
		var brick: BrickWorld.Brick = world.get_brick(id)
		var part: Lbm.PartMesh = library.mesh_for(brick.part_id) if brick != null else null
		if part == null:
			continue
		var one: AABB = (brick.transform * part.bounds).abs()
		box = one if not any else box.merge(one)
		any = true
	return box


## How much of the view [param step]'s new parts take, across or down,
## whichever is more, of the room the model is seen in.
func _share_of_view(step: Instructions.Step) -> float:
	var camera: CadCamera = _main.get("_camera") as CadCamera
	var room: Rect2 = camera.seen_rect()
	var drawn: Rect2 = _on_screen(_fresh_box(step))
	return maxf(drawn.size.x / room.size.x, drawn.size.y / room.size.y)


func _framing(steps: StepsBar) -> void:
	print("\n#7 a step framed on what it adds")
	if steps.is_playing_back():
		await _main.call("_toggle_steps")
		await _settle(steps)
	# Opened afresh, from the first step, as a first visit opens it.
	await _main.call("_toggle_steps", false)
	await _settle(steps)
	await create_timer(1.5).timeout
	var first: Instructions.Step = steps.current_step()
	if not _check("the timeline opens on step 1", first != null and first.number == 1):
		return
	var room: Rect2 = (_main.get("_camera") as CadCamera).seen_rect()
	# Step 1 is the shop's 32×32 plate since its steps were put in building
	# order (40b3bd6ee, 12-10: they began with a 1×1 in the air). A step that
	# is the whole footprint is the view, and is framed whole; the measure of
	# a small step framed with what it stands on is step 2's, the first walls
	# on that plate. Measured on step 1 still, the plate read as "the whole
	# view" (67%) on every run since (walkfix, reds12).
	var share: float = _share_of_view(first)
	var drawn: Rect2 = _on_screen(_fresh_box(first))
	_check("step 1, the plate, framed whole: %.0f%% of the view, all of it in sight (%s in %s)"
		% [share * 100.0, str(drawn), str(room)],
		share >= 0.5 and room.grow(room.size.x * 0.05).encloses(drawn))
	await _shot("steps_first")
	steps.step_forward()
	await _frames(4)
	await create_timer(1.5).timeout
	var second: Instructions.Step = steps.current_step()
	share = _share_of_view(second)
	var whole: Rect2 = _on_screen(_main.call("step_box", second))
	_check("step %d's new parts are no speck, nor the whole view: %.1f%% of it (step 1's 1×1 was about 1%%)"
		% [second.number if second != null else -1, share * 100.0], share >= 0.04 and share <= 0.5)
	_check("framed with what they stand on, which takes the view (%.0f%% across, %.0f%% down)"
		% [whole.size.x / room.size.x * 100.0, whole.size.y / room.size.y * 100.0],
		maxf(whole.size.x / room.size.x, whole.size.y / room.size.y) >= 0.5)
	await _shot("steps_second")
	for _n: int in 19:
		steps.step_forward()
		await _frames(4)
	await create_timer(1.5).timeout
	var later: Instructions.Step = steps.current_step()
	share = _share_of_view(later)
	_check("Next on to step %d: its new parts %.1f%% of the view, with what is round them"
		% [later.number, share * 100.0], share >= 0.04 and share <= 0.6)
	await _shot("steps_next")
	await _main.call("_toggle_steps")
	await _settle(steps)
	await create_timer(1.5).timeout
	var all: Rect2 = _on_screen(_main.call("_built_bounds"))
	_check("shut, the whole shop is in view again (%s in %s)" % [str(all), str(room)],
		room.grow(room.size.x * 0.05).encloses(all))


func _steps_tab() -> void:
	print("\n#7 the Steps tab's pictures")
	var frame: Node = _main.get("_frame")
	var left: Control = frame.get("left") if frame != null else null
	if left == null:
		return
	var began: int = Time.get_ticks_msec()
	left.call("choose", "Steps")
	var list: Control = left.get("steps_list") as Control
	var first_ms: int = -1
	for _n: int in 3600:
		await process_frame
		var state: Dictionary = list.call("state")
		if int(state.get("pictures", 0)) >= 1 and first_ms < 0:
			first_ms = Time.get_ticks_msec() - began
		if int(state.get("pictures", 0)) >= 6:
			break
	print("    the first row's picture at %d ms" % first_ms)
	_check("the Steps tab's top rows have their pictures", first_ms >= 0)
	await _shot("steps_tab")
	left.call("choose", "Parts")
	await _frames(10)


# -- #4: Render shows each frame as it lands; the picture filled ----------------


func _render() -> void:
	print("\n#4 Render")
	_main.call("open_render")
	await _frames(30)
	var dialog: Node = _main.get("_render")
	var settings: RenderSettings = dialog.get("settings") as RenderSettings
	settings.view = "current"
	settings.quality = RenderSettings.Quality.GOOD
	settings.size = Vector2i(1920, 1080)
	settings.forget_eye()
	await create_timer(1.0).timeout
	var go: Button = dialog.call("controls_by_name").get("render_go") as Button
	if not _check("Render has its Render picture", go != null):
		return
	go.pressed.emit()
	var began: int = Time.get_ticks_msec()
	var pictured: bool = false
	var landed_ms: int = -1
	while Time.get_ticks_msec() - began < 600000:
		await process_frame
		var shown: int = int(dialog.get("frames_shown"))
		if shown >= 1 and landed_ms < 0:
			landed_ms = Time.get_ticks_msec() - began
		if shown >= 2 and not pictured and bool(dialog.call("is_rendering")):
			pictured = true
			await _shot("render_going", false)
		if not bool(dialog.call("is_rendering")) and Time.get_ticks_msec() - began > 500:
			break
	var frames: int = int(dialog.get("frames_shown"))
	_check("its frames are shown as they land: %d shown, the first at %d ms" % [frames, landed_ms],
		frames >= 2)
	var last: Dictionary = dialog.get("_last")
	var image: Image = last.get("image") as Image
	if not _check("the picture is drawn", image != null):
		return
	var fill: Vector2 = _filled(image)
	_check("the shop fills the picture: %.0f%% across, %.0f%% down (a third across before, on a phone)"
		% [fill.x * 100.0, fill.y * 100.0], maxf(fill.x, fill.y) >= 0.6)
	if not _out.is_empty():
		image.save_png(_out.path_join("uxfixo_%s_render_picture.png" % _size))
	await _shot("render_done")
	dialog.call("close")
	await _frames(20)


## How much of [param image] across and down the model takes: what differs
## from its corner's colour.
static func _filled(image: Image) -> Vector2:
	var ground: Color = image.get_pixel(2, 2)
	var low := Vector2i(image.get_width(), image.get_height())
	var high := Vector2i(-1, -1)
	var step: int = 4
	for y: int in range(0, image.get_height(), step):
		for x: int in range(0, image.get_width(), step):
			var c: Color = image.get_pixel(x, y)
			if absf(c.r - ground.r) + absf(c.g - ground.g) + absf(c.b - ground.b) > 0.25:
				low = Vector2i(mini(low.x, x), mini(low.y, y))
				high = Vector2i(maxi(high.x, x), maxi(high.y, y))
	if high.x < 0:
		return Vector2.ZERO
	return Vector2(float(high.x - low.x) / image.get_width(), float(high.y - low.y) / image.get_height())
