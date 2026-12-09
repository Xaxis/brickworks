## The panels over the model on one component (panels, 12-06): Share,
## Settings, the keys, Account, the Library and My collection, each opened
## as a person opens it (its command), timed from the press to the first
## frame drawn with it, pictured, and closed by Escape.
##
##   godot --path . --resolution 1280x800 --script src/dev/panels_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1280x800 tools/probe.sh panels_probe --pictures=DIR [--light]
##   PROBE_SIZE=390x844 tools/probe.sh panels_probe --pictures=DIR --phone [--light]
##
## --pictures=DIR (not --out, the app's own export) keeps a picture of each,
## <tag>_<dark|light>_<panel>.png; --light shows them in the light theme;
## --phone lays the app out for a finger; --only=share,settings opens those
## alone; --tag=NAME names the pictures (the window's size else);
## --api=http://127.0.0.1:PORT a local relay with the project's .env, where
## the Library finds its store and shows its sets (a closed port else, and
## the Library says it could not reach them).
##
## The law each holds (docs/APP_DESIGN_SYSTEM.md, Closing): Escape closes
## it, one close control (its ×), at most one primary button. And Share's
## first open (the slowest of the app's, 5.2 s in the UI inventory) and
## Settings' drawn within 300 ms of the press.
extends SceneTree

const PANELS: Array[String] = ["share", "settings", "keys", "account", "library", "collection"]
## The first open's bar, from the press to the first frame drawn with it.
const FIRST_OPEN_MS := 300.0
## How long after the model is up the first panel is opened.
const WARM_SECONDS := 6.0

var _failures: int = 0
var _main: Node
var _shell: Node
var _out: String = "user://panels"
var _phone: bool = false
var _light: bool = false
var _tag: String = ""
var _only: PackedStringArray = PackedStringArray()
## Where the app's API is: a closed port unless --api=URL names a local relay
## (tools/web/relay_server.mjs with the project's .env), which gives the
## Library its store and so its sets' cards.
var _api: String = "http://127.0.0.1:9"


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--tag="):
			_tag = arg.trim_prefix("--tag=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",", false)
		elif arg.begins_with("--api="):
			_api = arg.trim_prefix("--api=")
	_phone = OS.get_cmdline_user_args().has("--phone")
	_light = OS.get_cmdline_user_args().has("--light")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	if _phone:
		Phone._on = 1
		Phone._wide = false
	Account.where = "user://probe_session.json"
	Account._clear()
	# Nothing reaches a server: every request fails at once.
	OS.set_environment("BRICKWORKS_API", _api)
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	if _light:
		BwTheme.set_dark(self, false)
	await _settle()
	_shell = _main.get("_shell")
	var size: Vector2i = DisplayServer.window_get_size()
	var tag: String = _tag if not _tag.is_empty() else "%dx%d" % [size.x, size.y]
	print("panels: a %d x %d window%s, %s" % [size.x, size.y,
		", laid out for a finger" if _phone else "", "light" if _light else "dark"])
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	_sign_in()
	await _settle()
	# Opened as a person opens them, a few seconds after the model is up:
	# what the app does while it idles first (Main._warm_panels) is theirs.
	await create_timer(WARM_SECONDS).timeout
	for name: String in PANELS:
		if not _only.is_empty() and not _only.has(name):
			continue
		await _one(name, tag + ("_light" if _light else "_dark"))
	_finish()


## [param name] opened by its command, timed, pictured, its law checked,
## and closed by Escape.
func _one(name: String, tag: String) -> void:
	print("%s:" % name)
	_sign_in()
	await _frames(10)
	await RenderingServer.frame_post_draw
	var started: int = Time.get_ticks_usec()
	_shell.call("run", name)
	var panel: Control = null
	var last: int = started
	var worst: int = 0
	for _n: int in 600:
		await process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
		panel = _panel(name)
		if panel != null and panel.is_visible_in_tree():
			break
	await RenderingServer.frame_post_draw
	var drawn: float = (Time.get_ticks_usec() - started) / 1000.0
	var settle_end: int = Time.get_ticks_usec() + 500000
	last = Time.get_ticks_usec()
	while Time.get_ticks_usec() < settle_end:
		await process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
	var shown: bool = panel != null and panel.is_visible_in_tree()
	_check("%s opens (%.0f ms to the first frame drawn with it, worst frame %.1f ms)"
		% [name, drawn, worst / 1000.0], shown)
	print("  timing %s first_open_ms=%.1f worst_frame_ms=%.1f" % [name, drawn, worst / 1000.0])
	if name in ["share", "settings"]:
		_check("%s's first open is drawn within %.0f ms" % [name, FIRST_OPEN_MS], drawn <= FIRST_OPEN_MS)
	if not shown:
		var held: Object = _held(panel)
		print("    not shown: panel %s, visible %s, in the tree %s; its dialog %s, open %s, layer shown %s" % [
			panel != null, panel.visible if panel != null else false,
			panel.is_inside_tree() if panel != null else false, held != null,
			held.call(&"is_open") if held != null else false,
			(held.get("dialog") as CanvasLayer).visible if held != null else false])
		return
	await _settle()
	# The Library's sets come over the network, and their covers after them.
	if name == "library":
		await create_timer(8.0).timeout
	await _shot("%s_%s" % [tag, name])
	# Share's whole form, behind More options, pictured too.
	if name == "share" and panel.has_method(&"show_more"):
		panel.call(&"show_more", true)
		await _settle()
		await _shot("%s_%s_more" % [tag, name])
		panel.call(&"show_more", false)
		await _settle()
	var surface: Control = _surface(panel)
	# Its face wholly in the window and drawn (not faded out, not placed
	# off it).
	var room: Rect2 = root.get_visible_rect().grow(1.0)
	var face: Rect2 = surface.get_global_rect()
	var alpha: float = surface.get_parent().get("modulate").a if surface.get_parent() is CanvasItem else 1.0
	_check("%s's face is in the window and drawn (%s, alpha %.2f)" % [name, face, alpha],
		surface != panel and room.encloses(face) and alpha > 0.99)
	if not (room.encloses(face) and alpha > 0.99):
		var held: Object = _held(panel)
		var dialog: BwDialog = held.get("dialog") if held != null else null
		if dialog != null:
			var frame: Control = dialog.get_node("%Frame")
			var ground: Control = dialog.get_node("%Root")
			print("    %s: %s, shown %s, frame at %s size %s, ground %s, window %s, tweens %d" % [name,
				dialog.get_class() if not dialog is BwSheet else "BwSheet", dialog.is_shown(),
				frame.position, frame.size, ground.get_rect(), room, get_processed_tweens().size()])
	if name == "account":
		await _grown_while_open(panel, surface)
	var closes: Array = _buttons(surface, func(button: Button) -> bool:
		var words: String = (button.text + " " + button.tooltip_text + " " + str(button.accessibility_name)).to_lower()
		return words.strip_edges() in ["close", "done"] or button.text in ["Close", "Done"] \
			or (button.text.is_empty() and str(button.tooltip_text) == "Close"))
	# A menu (Account on the face, uxfixF) has none: a press beside it, its
	# face again, or Escape shuts it, as every menu.
	var menu: bool = surface.theme_type_variation == &"Popover"
	_check("%s has %s close control (%d)" % [name, "no" if menu else "one", closes.size()],
		closes.size() == (0 if menu else 1))
	var primaries: Array = _buttons(surface, func(button: Button) -> bool:
		return button.theme_type_variation in [&"PrimaryButton", &"DefaultButton", &"DangerButton"])
	_check("%s has at most one primary button (%d)" % [name, primaries.size()], primaries.size() <= 1)
	# Escape, from wherever the keys are.
	_key(KEY_ESCAPE)
	await _frames(20)
	_check("Escape closes %s" % name, not panel.is_visible_in_tree())
	if panel.is_visible_in_tree():
		panel.visible = false
	await _settle()


## Signed in, as a person sharing is: the account's state alone, no session
## (nothing here talks to the server).
func _sign_in() -> void:
	var account: Account = _main.get("_account")
	account.state = Account.State.SIGNED_IN
	account.email = "builder@example.com"
	account.over_13 = true
	# A session that needs no renewal: asked for its token (Account's own
	# feed count, Share's list), it has one, and nothing it sends reaches
	# a server (BRICKWORKS_API is a closed port).
	account.set("_access", "probe")
	account.set("_expires_at", Time.get_unix_time_from_system() + 3600.0)
	account.changed.emit()


## Account grown while it is up, as its Your AI and its connections come
## seconds after it opens (here the beta's row, which needs no server): the
## dialog follows, its body showing all it holds and Sign out in sight. On
## pre261 the body kept its height at opening and scrolled, Sign out cut off
## at its foot (apphunt, the docs' account-panel picture).
func _grown_while_open(panel: Control, surface: Control) -> void:
	var scroll: ScrollContainer = surface.find_child("BodyScroll", true, false) as ScrollContainer
	if scroll == null:
		print("    a sheet, its body a finger's to scroll: no growth check")
		return
	var account: Account = _main.get("_account")
	var before: float = scroll.size.y
	account.beta_open = true
	account.changed.emit()
	await _settle()
	var sign_out: Button = null
	for button: Button in _buttons(panel, func(one: Button) -> bool: return one.text == "Sign out"):
		sign_out = button
	var room: float = root.get_visible_rect().size.y
	var natural: float = panel.get_combined_minimum_size().y
	var fits: bool = surface.size.y + natural - scroll.size.y < room - 32.0
	var whole: bool = sign_out != null and scroll.get_global_rect().grow(0.5).encloses(sign_out.get_global_rect()) \
		and not scroll.get_v_scroll_bar().visible
	_check("account grown while up (Beta shown): its body %.0f -> %.0f tall for %.0f of content, Sign out in sight%s"
		% [before, scroll.size.y, natural, "" if fits else " (taller than the window: it scrolls)"],
		whole or not fits)
	account.beta_open = false
	account.changed.emit()
	await _settle()


## The BwPanel holding [param panel], or null: read by its meta, so this
## probe runs on a build from before BwPanel too (the pictures before).
func _held(panel: Control) -> Object:
	return panel.get_meta(&"bw_panel") if panel != null and panel.has_meta(&"bw_panel") else null


## The panel [param name] opens, or null while it is not made.
func _panel(name: String) -> Control:
	match name:
		"share":
			return _main.get("_share_panel_made")
		"settings", "keys":
			return _main.get("_controls_made")
		"account":
			return _main.get("_account_panel")
		"library":
			return _shell.get("_library_dialog")
		"collection":
			return _shell.get("_collection")
	return null


## What a person sees as the panel: the dialog holding it, or itself.
func _surface(panel: Control) -> Control:
	var node: Node = panel
	while node != null:
		if node is PanelContainer and (node as Control).theme_type_variation in [&"Dialog", &"Sheet", &"Popover"]:
			return node as Control
		node = node.get_parent()
	return panel


func _buttons(from: Node, wanted: Callable) -> Array:
	var found: Array = []
	for node: Node in from.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree() and wanted.call(button):
			found.append(button)
	return found


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		Input.parse_input_event(key)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("panels probe: every panel opens fast, closes by Escape and by one control, one primary")
	else:
		print("panels probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
