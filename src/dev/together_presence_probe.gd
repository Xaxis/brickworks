## Build together as presence (uxfixJ, uxaudit5 item 7), in the real app:
## a session is never a dialog over the model. Share has Invite to build; a
## live session shows the others' faces beside Share in the app bar, here
## or away, three and "+N" past that; pressing them opens Build together as
## the right column's tab beside the Inspector, people and chat in it while
## the model stays in sight and in reach; Inspector takes the column back and
## the session goes on. On a phone the same panel is the sheet More opens.
##
##   godot --path . --resolution 1440x900 --script src/dev/together_presence_probe.gd
##   tools/probe.sh together_presence_probe
##   PROBE_SIZE=390x844 tools/probe.sh together_presence_probe     (the phone's sheet)
##   ... -- --pictures=DIR     each state pictured, dark then light
##   ... -- --before           pictures only, for the code before (no checks of the new)
##
## No server: Together.check_alone puts this window in a session of its own
## with four others as a poll gives them (Ada, Ben and Dev here, Cleo away)
## and a chat of a few lines, as together_pins_probe does.
##
## Each check fails on the code before: Share had no Invite, the bar showed
## nobody, and Build together was a dialog over the dimmed model.
extends SceneTree

var _failures: int = 0
var _main: Node
var _shell: Shell
var _world: BrickWorld
var _together: Together
var _shots: String = ""
var _before: bool = false
var _size: String = ""
var _step: int = 0

const OTHERS: Array = [
	{"who": "11111111", "name": "Ada", "here": true},
	{"who": "22222222", "name": "Ben", "here": true},
	{"who": "33333333", "name": "Cleo", "here": false},
	{"who": "44444444", "name": "Dev", "here": true},
]
const LINES: Array = [
	{"who": "11111111", "name": "Ada", "text": "Walls first?", "mine": false},
	{"who": "00000000", "name": "You", "text": "Yes, I'll do the front.", "mine": true},
	{"who": "22222222", "name": "Ben", "text": "I'll take the roof.", "mine": false},
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no rendering device — this probe needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_shots = arg.trim_prefix("--pictures=")
			DirAccess.make_dir_recursive_absolute(_shots)
		elif arg == "--before":
			_before = true
	# A phone-sized window is a phone, as a phone's browser is (together_fit
	# does the same): the phone's shell and sheets, not a narrow desk.
	var screen := DisplayServer.window_get_size()
	if minf(screen.x, screen.y) < 600:
		Phone._on = 1
		Phone._wide = false
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 900:
		await process_frame
		_world = _main.get("_world")
		_shell = _main.get("_shell")
		if _world != null and _world.brick_count() > 10 and _shell != null \
				and not (_main.get("_store") as ModelStore).laying:
			break
	if _world == null or _shell == null or _world.brick_count() <= 10:
		print("  together presence probe: SKIPPED — the window did not come up")
		quit(3)
		return
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_builder") as Builder).clear_selection()
	await _frames(60)
	var window := DisplayServer.window_get_size()
	_size = "%dx%d" % [window.x, window.y]
	var phone: bool = Phone.on()
	print("  a %d x %d window%s, %d parts" % [window.x, window.y, " (a phone)" if phone else "",
		_world.brick_count()])

	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(20)
		var look: String = "dark" if dark else "light"
		print("\n  %s" % look)
		await _share(look)
		if phone:
			await _phone_sheet(look)
		else:
			await _presence(look)
	BwTheme.set_dark(self, true)

	print("")
	if _failures == 0:
		print("together presence probe: all checks passed")
	else:
		print("together presence probe: %d check(s) FAILED" % _failures)
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


## Share: Invite to build among its acts, before any session (it starts one
## and opens the tab), and in one (it shows who is in it and opens the tab).
func _share(look: String) -> void:
	_main.call("_share_wanted")
	await _frames(40)
	var share: Control = _main.get("_share_panel_made")
	_check("Share opens", share != null and share.visible)
	var invite: Control = _named(share, "together_invite")
	if not _before:
		_check("Share has Invite to build", invite != null and invite.is_visible_in_tree())
		if invite != null:
			_check("...in words (%s)" % (invite as Button).text, (invite as Button).text == "Invite to build")
	await _shot("share_" + look)
	if share != null:
		share.visible = false
	await _frames(20)


## A live session at a desk: the faces beside Share, the tab beside the
## Inspector, nothing over the model.
func _presence(look: String) -> void:
	await _alone_with_others()
	await _frames(30)
	var bar: ModelBar = _shell.bar
	var faces: Control = bar.get("builders") as Control if not _before else null
	if not _before:
		_check("a live session shows faces in the app bar", faces != null and faces.is_visible_in_tree())
		if faces != null:
			var share: Rect2 = bar.share_button.get_global_rect()
			var at: Rect2 = faces.get_global_rect()
			_check("...beside Share, on its left (%d..%d, Share from %d)" % [at.position.x, at.end.x,
				share.position.x], at.end.x <= share.position.x + 0.5 and share.position.x - at.end.x <= 16.0
				and absf(at.get_center().y - share.get_center().y) <= 2.0)
			var shown: Dictionary = faces.call("state")
			_check("...three faces and +1 for four others (%s)" % str(shown),
				int(shown.get("faces", 0)) == 3 and int(shown.get("more", 0)) == 1)
			_check("...the ones here first, Cleo (away) past them (%s)" % str(shown.get("names", [])),
				shown.get("names", []) == ["Ada", "Ben", "Dev"])
			_check("...its tooltip names everyone (%s)" % faces.tooltip_text,
				faces.tooltip_text.contains("Ada") and faces.tooltip_text.contains("Cleo"))
			_check("the bar still fits on one line", bar.row_needs() <= root.get_visible_rect().size.x + 0.5)
	await _shot("bar_" + look)
	if faces != null:
		await _click(faces.get_global_rect().get_center())
		await _frames(30)
	else:
		_main.call("open_together")
		await _frames(30)
	var dialog: Control = _main.get("_together_dialog")
	if not _before:
		var frame: Node = _main.get("_frame")
		var inspector: Control = frame.get("inspector") if frame != null else null
		_check("pressing the faces opens Build together", dialog != null and dialog.is_visible_in_tree())
		_check("...as the right column's tab, no dialog over the model",
			dialog != null and inspector != null and inspector.is_ancestor_of(dialog)
			and BwDialog.newest() == null)
		var tabs: Dictionary = inspector.call("controls_by_name") if inspector != null else {}
		_check("...its tab beside the Inspector's, chosen",
			tabs.has("panel_tab_together") and (tabs["panel_tab_together"] as Button).button_pressed
			and tabs.has("panel_tab_inspector") and not (tabs["panel_tab_inspector"] as Button).button_pressed)
		var named: Dictionary = dialog.call("controls_by_name") if dialog != null else {}
		for name: String in ["together_copy", "together_end", "together_chat_field", "together_chat_send",
				"together_follow_1", "together_remove_1", "together_watch_open"]:
			_check("...%s in sight" % name, named.has(name) and (named[name] as Control).is_visible_in_tree()
				and _inside(named[name] as Control, inspector))
		var state: Dictionary = dialog.call("page_state") if dialog != null else {}
		_check("...the chat's lines in it (%s)" % str(state.get("chat", "")).replace("\n", " | "),
			str(state.get("chat", "")).contains("Ben: I'll take the roof."))
		_check("...everyone in it, Cleo away (%s)" % str(state.get("people", [])),
			(state.get("people", []) as Array).size() == 5
			and str(state.get("people", [])).contains("Cleo · away"))
		var view: Control = _main.get("_over_model")
		if view != null and inspector != null:
			_check("...the model beside it, not under it",
				not view.get_global_rect().intersects(inspector.get_global_rect().grow(-1.0)))
		if inspector != null and inspector.has_method("model_split"):
			_check("...in the Inspector's split's place, the split put by",
				not (inspector.call("model_split") as Control).is_visible_in_tree())
		# A part selected while the session goes on: the column stays on the
		# session's tab, and the Inspector's tab takes it back.
		await _shot("tab_" + look)
		if tabs.has("panel_tab_inspector"):
			await _click((tabs["panel_tab_inspector"] as Control).get_global_rect().get_center())
			await _frames(20)
			_check("Inspector takes the column back, the session going on",
				not dialog.is_visible_in_tree() and _together.live and faces.is_visible_in_tree())
			# The Inspector is a split (selection over the model's facts,
			# splitpanel): whole again under its tab, the facts in it (nothing
			# selected, the facts alone and no grip, as splitpanel has it); a
			# part selected, its grip in reach.
			var split: Control = inspector.call("model_split") if inspector.has_method("model_split") else null
			var facts: Control = inspector.find_child("fact_parts", true, false) as Control
			_check("...the Inspector's split whole again, the model's facts in it",
				split == null or (split.is_visible_in_tree() and _inside(split, inspector)
				and facts != null and facts.is_visible_in_tree()))
			if split != null:
				var standing: Array = _world.bricks()
				var part: int = (standing.back() as BrickWorld.Brick).id if not standing.is_empty() else 0
				var builder: Builder = _main.get("_builder")
				if part != 0:
					builder.select_brick(part, false)
				await _frames(20)
				_check("...a part selected, the split's grip in reach beside the Together tab",
					part == 0 or (inspector.call("controls_by_name") as Dictionary).has("split_inspector_model"))
				builder.clear_selection()
				await _frames(10)
		if look == "dark":
			await _simple_and_back()
	else:
		await _shot("tab_" + look)
		if dialog != null and dialog.has_method("close"):
			dialog.call("close")
		await _frames(20)


## Simple has no right column: the faces open Build together as its dialog
## there, and back in Full the column's tab again.
func _simple_and_back() -> void:
	_main.call("use_controls", &"simple")
	await _frames(40)
	var bar: ModelBar = _shell.bar
	var faces: Control = bar.get("builders") as Control
	_check("in Simple the faces still stand beside Share", faces != null and faces.is_visible_in_tree())
	if faces != null and faces.is_visible_in_tree():
		await _click(faces.get_global_rect().get_center())
		await _frames(40)
	var dialog: Control = _main.get("_together_dialog")
	_check("...and open Build together as its dialog, there being no right column",
		dialog != null and bool(dialog.call("is_up")) and not bool(dialog.get("docked"))
		and BwDialog.newest() != null and dialog.is_visible_in_tree())
	if dialog != null:
		dialog.call("close")
	await _frames(40)
	_main.call("use_controls", &"full")
	await _frames(40)
	if faces != null:
		await _click(faces.get_global_rect().get_center())
		await _frames(30)
	var inspector: Control = (_main.get("_frame") as Node).get("inspector")
	_check("back in Full the faces open the column's tab again",
		dialog != null and bool(dialog.get("docked")) and inspector.is_ancestor_of(dialog)
		and dialog.is_visible_in_tree() and BwDialog.newest() == null)
	var tabs: Dictionary = inspector.call("controls_by_name")
	if tabs.has("panel_tab_inspector"):
		await _click((tabs["panel_tab_inspector"] as Control).get_global_rect().get_center())
		await _frames(20)


## A phone: Build together is the sheet More opens, people and chat in it.
func _phone_sheet(look: String) -> void:
	await _alone_with_others()
	await _frames(20)
	_main.call("open_together")
	await _frames(40)
	var dialog: Control = _main.get("_together_dialog")
	_check("Build together opens on a phone", dialog != null and dialog.is_visible_in_tree())
	if not _before:
		var named: Dictionary = dialog.call("controls_by_name") if dialog != null else {}
		for name: String in ["together_copy", "together_end", "together_chat_field"]:
			_check("...%s in sight" % name, named.has(name) and (named[name] as Control).is_visible_in_tree()
				and root.get_visible_rect().encloses((named[name] as Control).get_global_rect()))
	await _shot("sheet_" + look)
	if dialog != null and dialog.has_method("close"):
		dialog.call("close")
	await _frames(30)


## This window in a session of its own with the four others (check_alone),
## its link as start gives one (check_alone makes none) and a few lines said.
func _alone_with_others() -> void:
	_together = _main.get("_together")
	if not _together.live:
		_together.check_alone(OTHERS)
	_together.link = "https://brickworks.diy/app?together=wv5o99Qwfl4hqfTR8LtPSRVz36un66No"
	_together.messages = LINES.duplicate(true)
	_together.changed.emit()
	await process_frame


func _named(panel: Control, name: String) -> Control:
	if panel == null or not panel.has_method("controls_by_name"):
		return null
	return (panel.call("controls_by_name") as Dictionary).get(name) as Control


func _inside(control: Control, within: Control) -> bool:
	return within != null and within.get_global_rect().grow(0.5).encloses(control.get_global_rect())


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	move.relative = Vector2(1, 0)
	Input.parse_input_event(move)
	await _frames(3)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(3)


func _shot(name: String) -> void:
	if _shots.is_empty():
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	var picture: Image = root.get_texture().get_image()
	_step += 1
	var path: String = _shots.path_join("%s_%02d_%s.png" % [_size, _step, name])
	picture.save_png(path)
	print("    picture: %s" % path)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok
