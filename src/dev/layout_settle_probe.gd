## layout_settle: every layout of the studio settles, across the window's
## sizes and the app's states (layoutloop, 12-08).
##
##   godot --path . --resolution 2880x2532 --script src/dev/layout_settle_probe.gd
##   tools/probe.sh layout_settle_probe                          the desktop, then the tablet and the phone
##   tools/probe.sh layout_settle_probe -- --layout=tablet       one layout alone (desktop, tablet, phone)
##   ... -- --states=out,tabs3 --step=8 --ratios=1,2 --across=1300,1440 --panels=hidden_colours   narrower
##
## Three layout loops reached releases in one day, each a frame that never
## ended: centre_words through the theme's follower (2x and 3x), ModelBar's
## fit giving the tabs the search's room and taking it back (several tabs
## near 1400), Main._place_tool_column putting the tools' column under the
## model and back (Colour the hidden parts on a sideways tablet). Each needed
## a size and a state no check had put together.
##
## So each layout is started as a browser lays it out (Main.scaled_as_web,
## Room.device_ratio) and, in each state, its window is sized across the
## widths where the frame folds (src/ui/studio/folds.gd) in steps of STEP
## units and back: the desktop 1440 to 760 and back at 1x and at 2x, 900 down
## (760, 933, 1100, 1280 and 1440 among them); a tablet laid out for a finger,
## 1024 x 768, 900 to 1194 across and turned upright and back; a phone at 3x,
## 390 x 844, 360 to 430 across and turned on its side and back. The states:
## signed out, then in (told who, the face); each of the tools' panels open in
## turn; three tabs (Car, Boat and House, whose names tip the tabs' fit near
## 1400) and then six; Simple; and each side panel folded.
##
## Every frame must settle: the settle guard (src/ui/settle_guard.gd) counts
## each control's layout signals and re-parents a frame and names the first
## one past its ceiling, and its line fails the run (probe.sh; probe_watch
## ends it at once, as such a frame may never end). And after each sweep
## nothing may move: QUIET frames in a row with no layout signal heard,
## within SETTLE_MOST. The guard's busiest control and count of each kind are
## printed at the end, the measure its ceilings came from.
##
## The default run starts the tablet and the phone each in a run of its own
## after the desktop (a layout is chosen as the app starts: Main's statics),
## under the watchdog, their lines said here. One "ok" or "FAIL" line per
## sweep; it exits 1 on any FAIL.
extends SceneTree

## Frames in a row with no layout signal, after a sweep's last size.
const QUIET := 30
## The frames a sweep's end may take to fall QUIET.
const SETTLE_MOST := 300
## Frames given each size of a sweep: the resize, its deferred fits, and a
## fit put off to the next frame (Main._place_tool_column's once a frame).
const STEP_FRAMES := 3
## The tools' panels, by their commands.
const PANELS: Array[String] = ["simulate", "pose", "flex", "hidden_colours", "stress", "finish_surfaces",
	"booklet"]
const ALL_STATES: Array[String] = ["out", "in", "panels", "tabs3", "tabs6", "simple", "left", "right"]
## Each layout: the size it starts at (units), its device ratios, the sweep's
## [narrowest, widest] across, the size turned to (none for the desktop), and
## its step: under the History chevron's width (about 28 units), the band in
## which ModelBar's old fit flipped, so a sweep lands in such a band. A
## windowed frame took 1 to 6 s on the loaded box (12-08): --step=8 is the
## fine sweep, by hand.
const LAYOUTS: Dictionary = {
	"desktop": {"size": Vector2i(1440, 900), "ratios": [1.0, 2.0], "across": [760, 1440], "turn": Vector2i.ZERO,
		"step": 24},
	"tablet": {"size": Vector2i(1024, 768), "ratios": [1.0], "across": [900, 1194], "turn": Vector2i(768, 1024),
		"step": 24},
	"phone": {"size": Vector2i(390, 844), "ratios": [3.0], "across": [360, 430], "turn": Vector2i(844, 390),
		"step": 10},
}

var _layout: String = "desktop"
var _alone: bool = false
var _states: Array[String] = ALL_STATES.duplicate()
var _ratios: Array[float] = []
## Units between sizes; 0 for the layout's own (LAYOUTS' step).
var _step: int = 0
var _step_given: bool = false
## The sweep's [narrowest, widest] across, when not the layout's own.
var _across: Array = []
var _panels: Array[String] = PANELS.duplicate()
var _pictures: String = ""
var _failures: int = 0
var _main: Node
var _guard: SettleGuard
var _shell: Shell
var _swept: int = 0
var _sizes: int = 0
var _began: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_began = Time.get_ticks_msec()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--layout="):
			_layout = arg.trim_prefix("--layout=")
			_alone = true
		elif arg.begins_with("--states="):
			_states.clear()
			for one: String in arg.trim_prefix("--states=").split(",", false):
				_states.append(one)
		elif arg.begins_with("--ratios="):
			for one: String in arg.trim_prefix("--ratios=").split(",", false):
				_ratios.append(one.to_float())
		elif arg.begins_with("--step="):
			_step = maxi(1, arg.trim_prefix("--step=").to_int())
		elif arg.begins_with("--across="):
			var two: PackedStringArray = arg.trim_prefix("--across=").split(",", false)
			if two.size() == 2:
				_across = [two[0].to_int(), two[1].to_int()]
		elif arg.begins_with("--panels="):
			_panels.clear()
			for one: String in arg.trim_prefix("--panels=").split(",", false):
				_panels.append(one)
		elif arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		elif arg == "--no-guard":
			# The sweep's own cost without the guard: what the guard adds.
			SettleGuard.wanted = false
		elif arg == "--measure":
			# The guard counts and says nothing: what settling frames hear,
			# printed at the end, the measure its ceilings come from.
			SettleGuard.measuring = true
	if DisplayServer.get_name() == "headless":
		print("layout_settle_probe: SKIPPED, it needs a window to size")
		quit(3)
		return
	if not LAYOUTS.has(_layout):
		_check(false, "a layout called %s (desktop, tablet, phone)" % _layout)
		_finish()
		return
	var spec: Dictionary = LAYOUTS[_layout]
	if _ratios.is_empty():
		for ratio: float in spec["ratios"]:
			_ratios.append(ratio)
	_step_given = _step > 0
	if not _step_given:
		_step = int(spec["step"])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://layout_settle_session.json"
	Account._clear()
	# Laid out as a browser lays it out, from the first frame.
	(load("res://src/main.gd") as GDScript).set("scaled_as_web", true)
	(load("res://src/ui/app_header.gd") as GDScript).set("web_layout", true)
	Room.device_ratio = _ratios[0]
	if _layout != "desktop":
		Phone._on = 1
		Phone._wide = _layout == "tablet"
		Input.emulate_touch_from_mouse = true
	var start: Vector2i = spec["size"]
	root.size = Vector2i(roundi(start.x * _ratios[0]), roundi(start.y * _ratios[0]))
	await _frames(3)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 3600:
		await process_frame
		if bool(_main.get("_built")):
			break
	if not _check(bool(_main.get("_built")), "%s: the app came up" % _layout):
		_finish()
		return
	_main.set("_start_decided", true)
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	_guard = SettleGuard.on(self)
	_shell = _main.get("_shell")
	if not SettleGuard.wanted:
		# --no-guard: one that hears nothing, for the sweep's time alone.
		_guard = SettleGuard.new()
		_check(SettleGuard.on(self) == null, "no settle guard in this run (--no-guard)")
	elif not _check(_guard != null, "the settle guard watches this run (a debug build's)"):
		_finish()
		return
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	print("layout_settle_probe: %s, %s, %d parts, %s; states %s, steps of %d units" % [_layout,
		"by a finger" if _layout != "desktop" else "with a mouse", world.brick_count(),
		", ".join(_ratios.map(func(r: float) -> String: return "@%sx" % str(r))), ",".join(_states), _step])
	for state: String in _states:
		await _state(state)
	_report()
	if _layout == "desktop" and not _alone:
		for other: String in ["tablet", "phone"]:
			await _layout_alone(other)
	_finish()


## One state set up, swept at each ratio in turn (the density changing under
## it, as a browser zoomed or a window moved to another screen), and put back.
func _state(state: String) -> void:
	match state:
		"out":
			await _sweeps("signed out")
		"in":
			_sign_in()
			await _settle()
			var face: Variant = (_main.get("_bar") as ModelBar).get("_face")
			_check(face != null and str((face as Object).get("letter")) == "A", "signed in and told who (her face)")
			await _sweeps("signed in")
			await (_main.get("_account") as Account).sign_out()
			await _settle()
		"panels":
			var opened: int = 0
			for name: String in _panels:
				if not _shell.run(name):
					print("  --    %s: not runnable here" % name)
					continue
				await _settle()
				var panel: Control = _shown_panel()
				if panel == null:
					print("  --    %s: ran, no panel in the tools' column" % name)
					continue
				opened += 1
				await _sweeps("%s open (%s)" % [name, "under the model" if bool(_main.get("_tool_sheet"))
					else "beside it"])
				if panel.has_method(&"close"):
					panel.call(&"close")
				else:
					panel.visible = false
				await _settle()
			_check(opened >= mini(4, _panels.size()), "%d of the %d tools' panels opened and swept" % [opened,
				_panels.size()])
		"tabs3":
			for model: String in ["car", "boat", "house"]:
				await _open("res://models/%s.ldr" % model)
			await _sweeps("tabs %s" % ", ".join(_titles()))
		"tabs6":
			if _titles().size() < 3:
				for model: String in ["car", "boat", "house"]:
					await _open("res://models/%s.ldr" % model)
			for model: String in ["kart", "tree", "bench"]:
				await _open("res://models/%s.ldr" % model)
			await _sweeps("%d tabs" % _titles().size())
		"simple":
			_main.call("use_controls", &"simple")
			await _settle()
			await _sweeps("Simple")
			_main.call("use_controls", &"full")
			await _settle()
		"left", "right":
			var command: String = "panel_" + state
			if not _shell.run(command):
				print("  --    %s: not runnable here" % command)
				return
			await _settle()
			await _sweeps("the %s panel folded" % state)
			_shell.run(command)
			await _settle()
		_:
			_check(false, "a state called %s" % state)


## [method _sweep] at each of the run's ratios in turn.
func _sweeps(what: String) -> void:
	for ratio: float in _ratios:
		await _to_ratio(ratio)
		await _sweep("%s @%sx" % [what, str(ratio)])


## The window sized across the layout's widths and back in steps of [member
## _step] units, then turned and back where the layout turns: every frame
## settled (the guard said nothing) and then QUIET frames with nothing moving.
func _sweep(what: String) -> void:
	var spec: Dictionary = LAYOUTS[_layout]
	var start: Vector2i = spec["size"]
	var across: Array = _across if not _across.is_empty() else spec["across"]
	var said: int = _guard.said.size()
	var frames_before: int = Engine.get_process_frames()
	var sizes: Array[Vector2i] = []
	for w: int in range(start.x, across[0] - 1, -_step):
		sizes.append(Vector2i(w, start.y))
	for w: int in range(across[0], across[1] + 1, _step):
		sizes.append(Vector2i(w, start.y))
	for w: int in range(across[1], start.x - 1, -_step):
		sizes.append(Vector2i(w, start.y))
	var turn: Vector2i = spec["turn"]
	if turn != Vector2i.ZERO:
		sizes.append(turn)
	sizes.append(start)
	var began: int = Time.get_ticks_msec()
	var busiest: int = 0
	for size: Vector2i in sizes:
		await _to_size(size)
		busiest = maxi(busiest, _guard.last_total)
	var still: String = await _still()
	_swept += 1
	_sizes += sizes.size()
	var tripped: PackedStringArray = _guard.said.slice(said)
	var took: float = (Time.get_ticks_msec() - began) / 1000.0
	var frames: int = maxi(1, Engine.get_process_frames() - frames_before)
	_check(tripped.is_empty() and still.is_empty(),
		"%s: %d sizes, %d..%d across%s and back, %d frames in %.0f s (%.0f ms a frame), every frame settled%s" % [
			what, sizes.size(), across[0], across[1], " and turned" if turn != Vector2i.ZERO else "", frames, took,
			took * 1000.0 / frames, ", then still" if still.is_empty() else ": " + still]
		+ ("" if tripped.is_empty() else " (" + "; ".join(tripped) + ")"))
	if not _pictures.is_empty():
		await _picture(what)


## The window at [param units] across and down, at the run's ratio.
func _to_size(units: Vector2i) -> void:
	var pixels := Vector2i(roundi(units.x * Room.device_ratio), roundi(units.y * Room.device_ratio))
	root.size = pixels
	await _frames(STEP_FRAMES)


## Another device ratio, the window kept in units: a browser zoomed, or the
## window taken to a screen of another density.
func _to_ratio(ratio: float) -> void:
	if is_equal_approx(Room.device_ratio, ratio) and _swept > 0:
		return
	Room.device_ratio = ratio
	var start: Vector2i = LAYOUTS[_layout]["size"]
	root.size = Vector2i(roundi(start.x * ratio), roundi(start.y * ratio))
	await _frames(3)
	root.size_changed.emit()
	await _settle()


## "" once QUIET frames in a row heard no layout signal, within SETTLE_MOST;
## else what still moved.
func _still() -> String:
	var quiet: int = 0
	var last: String = ""
	for n: int in SETTLE_MOST:
		await process_frame
		if _guard.last_total == 0:
			quiet += 1
			if quiet >= QUIET:
				return ""
		else:
			quiet = 0
			last = _guard.last_busiest
	return "still moving %d frames on (%s)" % [SETTLE_MOST, last]


func _settle() -> void:
	await _frames(10)
	await create_timer(0.3).timeout
	await _frames(10)


func _sign_in() -> void:
	var account: Account = _main.get("_account")
	account.email = "delivered+layout-settle-probe@resend.dev"
	account.user_id = "00000000-0000-4000-8000-00000519e0a1"
	account._access = "probe.layout_settle.token"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.over_13 = true
	# Sign out asks a port nobody answers, and ends signed out.
	account._url = "http://127.0.0.1:9"
	account._key = "probe.layout_settle.key"
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	var panel: AccountPanel = _main.get("_account_panel")
	if panel != null:
		panel.call("_tell_person", {"handle": "ada-builds", "name": "Ada"}, account.user_id)


## [param path] opened as File › Open opens a model: in a tab of its own.
func _open(path: String) -> void:
	var bar: ModelBar = _main.get("_bar")
	var by: Builder.Intent = Builder.carry()
	if not await bar.ask_to_replace("“%s”" % path.get_file(), by):
		return
	var landed: Variant = await Builder.on_wait(by, bar.open_with_progress.bind(path))
	var placed: int = landed if landed is int else -1
	if placed >= 0:
		bar.opened.emit(placed)
	var docs: DocumentManager = _main.get("_docs")
	for _n: int in 3000:
		var store: ModelStore = _main.get("_store")
		if not store.laying and store.awaited.is_empty() and not docs.active().doc.restoring:
			break
		await process_frame
	await _frames(6)


func _titles() -> PackedStringArray:
	var out := PackedStringArray()
	for view: DocView in (_main.get("_docs") as DocumentManager).views:
		out.append(str(_main.call("_title_of", view)))
	return out


## The tools' panel the column shows.
func _shown_panel() -> Control:
	var panels: Node = _main.get("_tool_panels")
	var column: Control = _main.get("_tool_column")
	if panels == null or column == null or not column.is_visible_in_tree():
		return null
	for child: Node in panels.get_children():
		if child is Control and (child as Control).visible:
			return child
	return null


## The other layout in a run of its own (a layout is chosen as the app
## starts), under the watchdog, its lines said here.
func _layout_alone(other: String) -> void:
	var args: PackedStringArray = ["-I", ProjectSettings.globalize_path("res://tools/probe_watch.py"), "--label",
		"layout_settle_probe --layout=" + other, "--silence", "900", "--", OS.get_executable_path(), "--path",
		ProjectSettings.globalize_path("res://"), "--resolution", "%dx%d" % [DisplayServer.window_get_size().x,
			DisplayServer.window_get_size().y], "--script", "res://src/dev/layout_settle_probe.gd", "--",
		"--layout=" + other, "--states=" + ",".join(_states)]
	if _step_given:
		args.append("--step=%d" % _step)
	if not _pictures.is_empty():
		args.append("--pictures=" + _pictures)
	if SettleGuard.measuring:
		args.append("--measure")
	print("\nlayout_settle_probe: the %s in a run of its own" % other)
	var output: Array = []
	var code: int = OS.execute("python3", args, output, true)
	for line: String in "\n".join(output).split("\n"):
		if line.begins_with("layout_settle_probe") or line.begins_with("  ") or line.contains("LAYOUT LOOP:") \
				or line.contains("SCRIPT ERROR") or line.contains("watchdog"):
			print(line)
	_check(code == 0, "the %s's run passed (exit %d)" % [other, code])


func _report() -> void:
	print("  (%s: %d sweeps, %d sizes in %.0f s; the most one control heard in one frame: %s)" % [_layout, _swept,
		_sizes, (Time.get_ticks_msec() - _began) / 1000.0, "; ".join(_guard.most.keys().map(
			func(key: String) -> String: return "%s %d (%s)" % [key, int(_guard.most[key][0]), _guard.most[key][1]]))])


func _picture(what: String) -> void:
	DirAccess.make_dir_recursive_absolute(_pictures)
	await RenderingServer.frame_post_draw
	var name: String = "%s_%s.png" % [_layout, what.to_snake_case().replace("@", "").replace(".", "_").left(60)]
	root.get_texture().get_image().save_png(_pictures.path_join(name))


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _check(ok: bool, what: String) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	if _guard != null and not _guard.is_inside_tree():
		_guard.free()
	print("")
	print("layout_settle_probe: %s" % ("every layout settled" if _failures == 0 else "%d FAIL" % _failures))
	quit(1 if _failures > 0 else 0)
