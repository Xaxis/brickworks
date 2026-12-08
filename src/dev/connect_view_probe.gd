## connect_view: Tools › Connect your AI… puts its form in sight, whole
## (apphunt2, 12-07), in a window: the panel's heights are a window's.
##
##   godot --path . --resolution 1400x900 --script src/dev/connect_view_probe.gd -- [--pictures=DIR]
##
## The docs' connect-your-ai picture (siteshots2) showed the form cut off under
## the status bar: the command opened the assistant's column and said the form
## is at its foot, but the panel, taller than its column, scrolls as a whole,
## and the form stood past the scroll's foot. Here, signed in as the docs'
## window is (an account nobody answers), the assistant shown, at the docs'
## 1400 x 900 and at 1280 x 720: after the command, the form and its Connect
## button are wholly inside the panel's scroll, the window, and above the
## status bar. With --pictures=DIR the window: DIR/connect_view_WxH.png.
extends SceneTree

var _failures: int = 0
var _main: Node
var _pictures: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	if DisplayServer.get_name() == "headless":
		_check("a window (headless has no heights to fit)", false)
		quit(1)
		return
	# Offline, as the docs' windows are: nothing answers.
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_main = load("res://src/main.tscn").instantiate()
	_main.set("gate_for_probe", true)
	root.add_child(_main)
	for _n: int in 900:
		await process_frame
		var world: BrickWorld = _main.get("_world")
		if world != null and world.brick_count() > 1 and _main.get("_shell") != null:
			break
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await _let_in()
	var shell: Shell = _main.get("_shell")
	for size: Vector2i in [Vector2i(1400, 900), Vector2i(1280, 720)]:
		root.size = size
		await _frames(30)
		_main.call("set_assistant", true)
		await _frames(30)
		var ran: bool = shell.run("connector")
		await _frames(30)
		var chat: Control = _main.get("_chat")
		var form: Control = chat.get("_connector_form") if chat != null else null
		_check("%dx%d: Tools › Connect your AI… ran (%s), its form shown" % [size.x, size.y, ran],
			ran and form != null and form.is_visible_in_tree())
		if form == null:
			continue
		var box: Rect2 = form.get_global_rect()
		var seen: Rect2 = _seen(form)
		var foot: float = shell.status.get_global_rect().position.y if shell.status != null \
			and shell.status.is_visible_in_tree() else root.get_visible_rect().end.y
		_check("%dx%d: the form whole in sight: %s inside what its panel shows %s, above the status bar at %d"
			% [size.x, size.y, _r(box), _r(seen), foot],
			seen.grow(0.5).encloses(box) and box.end.y <= foot + 0.5)
		var connect: Control = form.call("controls_by_name").get("connect_claude") \
			if form.has_method("controls_by_name") else null
		if connect != null:
			_check("%dx%d: its Connect button in sight (%s)" % [size.x, size.y, _r(connect.get_global_rect())],
				connect.is_visible_in_tree() and seen.grow(0.5).encloses(connect.get_global_rect())
				and connect.get_global_rect().end.y <= foot + 0.5)
		await _picture("connect_view")
		_main.call("set_assistant", false)
		await _frames(20)
	print("")
	print("connect_view: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## What of the window [param control]'s place is drawn: the window, cut by every
## control above it that clips what it holds (a scroll, a panel).
func _seen(control: Control) -> Rect2:
	var seen: Rect2 = root.get_visible_rect()
	var at: Node = control.get_parent()
	while at != null:
		if at is Control and (at as Control).clip_contents:
			seen = seen.intersection((at as Control).get_global_rect())
		at = at.get_parent()
	return seen


static func _r(rect: Rect2) -> String:
	return "%d,%d %dx%d" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


## Through the sign-in screen as the docs' windows are let in: an account with
## a fixed address and a session that needs no renewing; nobody is asked.
func _let_in() -> void:
	var account: Account = _main.get("_account")
	if account == null:
		return
	if account.deployment != null and not account.deployment.finished:
		await account.deployment.wait()
	for _n: int in 600:
		if account.state != Account.State.CHECKING and not account.renewing:
			break
		await process_frame
	account.email = "you@example.com"
	account._access = "connect.view.signed.in"
	account._expires_at = Time.get_unix_time_from_system() + 36000.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	await _frames(10)


func _picture(called: String) -> void:
	if _pictures.is_empty():
		return
	await RenderingServer.frame_post_draw
	var size: Vector2i = root.size
	DirAccess.make_dir_recursive_absolute(_pictures)
	var shot: String = _pictures.path_join("%s_%dx%d.png" % [called, size.x, size.y])
	root.get_texture().get_image().save_png(shot)
	print("  picture: %s" % shot)
