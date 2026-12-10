## phone_signin_settle: a phone's sign-in form settles when the pictures of
## the themes are drawn by the point again (reds11, 12-10).
##
##   godot --path . --resolution 1170x2532 --script src/dev/phone_signin_settle_probe.gd
##   tools/probe.sh phone_signin_settle_probe
##   ... -- --measure     count only, the settle guard silent: pre261's numbers
##   godot --path . --resolution 1170x2532 -d --profiling --script src/dev/phone_signin_settle_probe.gd -- --profile
##                        (stdin fed "c") each change's first frames held 1.1 s, so the
##                        local debugger's once-a-second profile prints them, each after a
##                        "PROFILE MARK <step> frame <n>" line: where a turn's frame goes
##
## In a window: headless has no window size, so the room (Room.across) is 0,
## the phone's units a point stay 1 and no density is ever matched.
##
## heroshot's picture of Share on a phone (docs_shots_probe
## --only=simple-share-phone) was ended by the settle guard on plain pre261:
## each way in of the sign-in form (Sign in with orangecheck, Google, GitHub)
## heard resized 100 times in one frame. The phone's shell, built again for a
## new scale, draws the themes' pictures by the point
## (BwTheme.icons_by_the_point): every picture's scale set and every role's
## icon width, five themes, each set a theme change told to every control.
## The form's NOTIFICATION_THEME_CHANGED took each off and put back the
## inset faces of every way in (SignInForm._inset_marks): five faces a
## button, each taken off and put back a resize, at every one of those
## changes.
##
## A browser lays the phone out (Main.scaled_as_web, 3 device pixels a point,
## 390 x 844 points), the sign-in screen made as a deployment with accounts
## makes it, and the counts start before the app does. Then, as a person
## turns the phone on its side and back, with the sign-in screen put away
## and then up for Share (each turn a new scale, as the docs picture's held
## one), and changes Settings > Interface size:
## - at each turn the pictures are drawn at the new scale
##   (BwTheme.icon_scale moves: the path that looped ran);
## - no way in is resized more than MOST_A_FRAME times in one frame, and
##   none in the QUIET frames after;
## - the form hears a theme change at most THEMES_A_FRAME times in that
##   frame (one a theme, not one a picture), none of them from inside its
##   own insets (a change it made itself, re-entering), and where they came
##   from is printed;
## - the settle guard says nothing (src/ui/settle_guard.gd).
## And light and dark turned: each way in wears the theme's own secondary
## faces with the mark's room before it (uxaudit7 #1: a form made dark and
## turned light kept dark faces).
## It exits 1 on any FAIL.
extends SceneTree

## The most times a way in may be resized in one frame: laid out at its new
## size, and once more by a sort a beat later.
const MOST_A_FRAME := 3
## Frames that must pass with no way in resized, after the frame that changed.
const QUIET := 30
## The most theme changes the form may hear in one frame. A turn's frame,
## measured: 20, one for each theme the pictures are in, and the rest from
## the turn's own sizing (TouchSizing's fingertip sizes 8, the themes'
## corners smoothed at the new density 3, the tools' column placed 3, the
## engine's 3). pre261's was 237: one a picture and one a role's width.
const THEMES_A_FRAME := 40
## The device pixels a point, and the phone's size in points.
const RATIO := 3.0
const PHONE := Vector2i(390, 844)

var _failures: int = 0
var _measure: bool = false
## --profile: each change's first PROFILED_FRAMES frames held for a -d
## --profiling run to print, each after a "PROFILE MARK" line.
var _profile: bool = false
var _profile_name: String = ""
const PROFILED_FRAMES := 4
var _main: Node
var _gate: Control
var _form: Control
## The ways in: Sign in with orangecheck and each other way the form has.
var _ways: Array[Button] = []

## Counted as they are heard, this frame: instance id -> resizes.
var _resized: Dictionary = {}
## The theme changes the form heard this frame, and those heard inside its
## own _inset_marks.
var _form_heard: int = 0
var _form_reentered: int = 0
## Where this frame's theme changes came from: the stack's first script
## calls -> how many.
var _form_from: Dictionary = {}
## Each frame's counts, newest last: [resized (id -> n), form heard, frame µs].
var _log: Array = []
var _frame_at: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _check(ok: bool, what: String) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	_measure = OS.get_cmdline_user_args().has("--measure")
	_profile = OS.get_cmdline_user_args().has("--profile")
	if _profile:
		SettleGuard.measuring = true
	if _measure:
		SettleGuard.measuring = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://phone_signin_settle_session.json"
	Account._clear()
	ShellPrefs.put("interface_size", 1.0)
	# Laid out as a phone's browser lays it out, from the first frame.
	(load("res://src/main.gd") as GDScript).set("scaled_as_web", true)
	(load("res://src/ui/app_header.gd") as GDScript).set("web_layout", true)
	Room.device_ratio = RATIO
	Phone._on = 1
	Phone._wide = false
	Input.emulate_touch_from_mouse = true
	if DisplayServer.get_name() == "headless":
		print("phone_signin_settle_probe: needs a window (Room.across is 0 headless)")
		quit(1)
		return
	root.size = Vector2i(roundi(PHONE.x * RATIO), roundi(PHONE.y * RATIO))
	await _frames(3)
	# Counted from before the app is made: the phone's shell is built in its
	# first frame.
	node_added.connect(_added)
	process_frame.connect(_next_frame)
	_frame_at = Time.get_ticks_usec()
	_main = load("res://src/main.tscn").instantiate()
	# The sign-in screen made, as a deployment with accounts makes it.
	_main.set("gate_for_probe", true)
	root.add_child(_main)
	for _n: int in 3600:
		await process_frame
		if bool(_main.get("_built")):
			break
	if not _check(bool(_main.get("_built")) and _main.get("_phone") != null, "the app up, laid out for a phone"):
		_finish()
		return
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	_gate = _main.get("_gate")
	_form = _gate.get("_form") if _gate != null else null
	if _form != null:
		var ways: Dictionary = _form.get("_ways")
		for name: String in ways:
			_ways.append(ways[name])
		_ways.append(_form.get("_orangecheck"))
	if not _check(_form != null and _ways.size() >= 3 and not _gate.visible,
			"the sign-in screen made and put away, its form's %d ways in found" % _ways.size()):
		_finish()
		return
	print("phone_signin_settle_probe: %s points at %sx, %.2f units a point, the pictures at %.2f%s" % [
		PHONE, str(RATIO), Phone.per_point(root), BwTheme.icon_scale,
		" (--measure: the guard counts only)" if _measure else ""])
	_report_start()

	# A phone's units a point are its width over the points across, and
	# Interface size scales both: its pictures keep their scale. On its side
	# they are drawn at another (1.85 to 1.23 units a point, measured).
	var upright: Vector2i = root.size
	print("\n1. the phone turned on its side, and upright again, the sign-in screen put away")
	await _changed(func() -> void: root.size = Vector2i(upright.y, upright.x), true, "side_away")
	await _changed(func() -> void: root.size = upright, true, "upright_away")
	print("\n2. Share asks for an account: the sign-in screen up; turned on its side and upright again")
	_gate.call("ask", "share", "")
	await _frames(20)
	_check(_gate.visible, "the sign-in screen is up")
	await _changed(func() -> void: root.size = Vector2i(upright.y, upright.x), true, "side_up")
	await _changed(func() -> void: root.size = upright, true, "upright_up")
	print("\n3. Settings > Interface size 130% and back, the sign-in screen up")
	await _changed(func() -> void: _size_to(1.3), false, "size_130")
	await _changed(func() -> void: _size_to(1.0), false, "size_100")
	print("\n4. light and dark: each way in in the theme's own faces, the mark's room before it")
	var was: bool = BwTheme.dark
	for dark: bool in [not was, was]:
		BwTheme.set_dark(self, dark)
		await _frames(10)
		_faces("dark" if dark else "light")
	_finish()


## Each frame's counts kept from the start, the way-in ids read after.
func _added(node: Node) -> void:
	if node is Button:
		var id: int = node.get_instance_id()
		(node as Button).resized.connect(func() -> void: _resized[id] = int(_resized.get(id, 0)) + 1)
	elif node is SignInForm:
		(node as Control).theme_changed.connect(_form_theme)


func _form_theme() -> void:
	_form_heard += 1
	var calls := PackedStringArray()
	for frame: Dictionary in get_stack():
		var function: String = str(frame.get("function", ""))
		if function == "_inset_marks":
			_form_reentered += 1
		if str(frame.get("source", "")) != (get_script() as Script).resource_path and calls.size() < 3:
			calls.append("%s.%s" % [str(frame.get("source", "")).get_file().get_basename(), function])
	var said: String = " < ".join(calls) if not calls.is_empty() else "the engine's deferred calls"
	_form_from[said] = int(_form_from.get(said, 0)) + 1


func _next_frame() -> void:
	var now: int = Time.get_ticks_usec()
	_log.append([_resized, _form_heard, now - _frame_at, _form_from])
	_frame_at = now
	_resized = {}
	_form_heard = 0
	_form_from = {}


## The most a way in was resized in one frame over [param frames] of the log,
## and in which of them (its index), or [0, -1].
func _most(frames: Array) -> Array:
	var most: int = 0
	var at: int = -1
	for i: int in frames.size():
		var counts: Dictionary = frames[i][0]
		for way: Button in _ways:
			var n: int = int(counts.get(way.get_instance_id(), 0))
			if n > most:
				most = n
				at = i
	return [most, at]


func _report_start() -> void:
	var most: Array = _most(_log)
	var heard: int = 0
	for frame: Array in _log:
		heard = maxi(heard, int(frame[1]))
	print("  (the start, %d frames: a way in resized at most %d times in one frame, the form heard at most %d theme changes in one)"
		% [_log.size(), int(most[0]), heard])


## Interface size [param size] as Settings sets it (ControlsDialog's
## interface_sized, Main._match_screen_density).
func _size_to(size: float) -> void:
	ShellPrefs.put("interface_size", size)
	_main.call("_match_screen_density")


## [param act] done, and the frames after it counted; with [param rescaled],
## the pictures must have been drawn at a new scale.
func _changed(act: Callable, rescaled: bool, label: String) -> void:
	_profile_name = label
	var scale_was: float = BwTheme.icon_scale
	var guard: SettleGuard = SettleGuard.on(self)
	var said_was: int = guard.said.size() if guard != null else 0
	await _frames(2)
	_log.clear()
	_form_reentered = 0
	act.call()
	if _profile:
		# Each of the change's first frames held 1.1 s, so the -d --profiling
		# run's once-a-second profile prints exactly those frames (perfmap's
		# --catch), each after its mark.
		for n: int in PROFILED_FRAMES:
			print("PROFILE MARK %s frame %d" % [_profile_name, n])
			OS.delay_msec(1100)
			await process_frame
		print("PROFILE MARK end")
	await _frames(QUIET + 10)
	var line: String = "the pictures drawn at %.2f (was %.2f), %.2f units a point" % [BwTheme.icon_scale, scale_was,
		Phone.per_point(root)]
	if rescaled:
		_check(not is_equal_approx(BwTheme.icon_scale, scale_was), line + ": the shell built again at a new scale")
	else:
		print("    (%s)" % line)
	var most: Array = _most(_log)
	var at: int = int(most[1])
	var heard: int = int(_log[at][1]) if at >= 0 else 0
	var longest: int = 0
	for frame: Array in _log:
		longest = maxi(longest, int(frame[2]))
	_check(int(most[0]) <= MOST_A_FRAME, "no way in resized more than %d times in one frame (%d, frame %d of the change)"
		% [MOST_A_FRAME, int(most[0]), at])
	var late: Array = _most(_log.slice(_log.size() - QUIET))
	_check(int(late[0]) == 0, "none resized in the last %d frames (%d)" % [QUIET, int(late[0])])
	var heard_most: int = 0
	var from: Dictionary = {}
	for frame: Array in _log:
		if int(frame[1]) > heard_most:
			heard_most = int(frame[1])
			from = frame[3]
	_check(heard_most <= THEMES_A_FRAME, "the form heard at most %d theme changes in one frame (%d; %d in the frame the ways in moved most)"
		% [THEMES_A_FRAME, heard_most, heard])
	var whence: Array = from.keys()
	whence.sort_custom(func(a: String, b: String) -> bool: return int(from[a]) > int(from[b]))
	for said: String in whence.slice(0, 4):
		print("      %d from %s" % [int(from[said]), said])
	_check(_form_reentered == 0, "none of them from inside its own insets (%d)" % _form_reentered)
	print("    (the longest frame of the change: %.1f ms)" % (longest / 1000.0))
	if guard != null and not _measure:
		var lines: Array = guard.said.slice(said_was)
		_check(lines.is_empty(), "the settle guard said nothing%s" % ("" if lines.is_empty() else ": " + str(lines[0])))


## Each way in in the theme's own secondary faces, the mark's room before it.
func _faces(theme_name: String) -> void:
	var wrong: PackedStringArray = PackedStringArray()
	var source: Theme = _gate.theme
	for way: Button in _ways:
		for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
			var shown := way.get_theme_stylebox(state) as StyleBoxFlat
			var own := source.get_stylebox(state, &"SecondaryButton") as StyleBoxFlat if source != null else null
			if shown == null or own == null:
				wrong.append("%s %s: no face" % [way.text, state])
				continue
			if not shown.bg_color.is_equal_approx(own.bg_color) or not shown.border_color.is_equal_approx(own.border_color):
				wrong.append("%s %s: %s on %s, the theme's %s on %s" % [way.text, state, shown.bg_color.to_html(),
					shown.border_color.to_html(), own.bg_color.to_html(), own.border_color.to_html()])
			elif not is_equal_approx(shown.content_margin_left, SignInForm.MARK_INSET):
				wrong.append("%s %s: %.0f before the mark" % [way.text, state, shown.content_margin_left])
	_check(wrong.is_empty(), "%s: %d ways in, each face the theme's, %.0f before the mark%s" % [theme_name,
		_ways.size(), SignInForm.MARK_INSET, "" if wrong.is_empty() else ": " + "; ".join(wrong.slice(0, 3))])


func _finish() -> void:
	ShellPrefs.put("interface_size", 1.0)
	print("")
	print("phone_signin_settle_probe: %s" % ("all passed" if _failures == 0 else "%d FAIL" % _failures))
	quit(1 if _failures > 0 else 0)
