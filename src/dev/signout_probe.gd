## Signing out on a tablet laid out for a finger, with the account wearing
## the builder's face (signoutfix, 12-07). rel-m405's dialogs_1024 signed out
## from More's Account and the page died a few seconds later, "RuntimeError:
## table index is out of bounds". A debug export said why: "Message queue out
## of memory", Main._place_tool_column putting Colour the hidden parts under
## the model and back beside it for ever in one frame. That needs the web
## build's widths (dialogs_flow at 1024 proves it); headless the column never
## crowds the model. This guards the rest of the sign-out on a tablet: the
## same steps natively, every frame ending, and no script error a debug run
## logs (a freed object cast or called traps the release template instead).
##
##   godot --headless --path . --resolution 1024x768 --script src/dev/signout_probe.gd
##
## The steps, as dialogs_flow.mjs's last one takes them at 1024 x 768 by a
## finger: signed in, told who (feedCount's me), their minifigure come; More
## opened and its Account row tapped; Sign out pressed; then, every frame
## for three seconds, what the page is told twice a second (Main's controls
## by name and where each is) and what a check's Phone ask is answered
## (Main._phone_audit). With the face's picture come before the sign-out,
## still on its way, with three tabs open, and with Colour the hidden parts
## open beside the model.
##
## One "ok" or "FAIL" line per check; exits 1 on any FAIL.
extends SceneTree

const EMAIL := "delivered+signout-probe@resend.dev"
const USER := "00000000-0000-4000-8000-00000519e001"

var _failures: int = 0
var _main: Node
var _errors := _Errors.new()
var _pictures: FakePictures


## Script errors, as a debug run logs them: the release template has no such
## check and goes through the freed memory instead.
class _Errors extends Logger:
	var lines: PackedStringArray = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String,
			rationale: String, _editor_notify: bool, _error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		# An engine error's words are its code (ERR_PRINT), a script's its
		# rationale.
		var said: String = rationale if not rationale.is_empty() else code
		# The engine's own word that the deferred calls ran away, and every
		# script's error.
		if not file.begins_with("res://") and not said.contains("Message queue"):
			return
		_lock.lock()
		if lines.size() < 500:
			lines.append("%s (%s:%d, %s)" % [said.left(200), file, line, function])
		_lock.unlock()

	func count() -> int:
		_lock.lock()
		var n: int = lines.size()
		_lock.unlock()
		return n

	func since(from: int) -> PackedStringArray:
		_lock.lock()
		var said: PackedStringArray = lines.slice(from)
		_lock.unlock()
		return said


## The pictures as api/people.js ?op=avatar answers them, from the fixtures;
## held while [member hold] is on.
class FakePictures extends ModelLibrary:
	var hold: bool = false

	func fetch(url: String, _most: int, _job: Working.Job = null, _headers := PackedStringArray()) -> Dictionary:
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		await tree.process_frame
		while hold:
			await tree.process_frame
		if url.ends_with("op=avatar&handle=ada-builds"):
			return {"code": 200, "bytes": FileAccess.get_file_as_bytes("res://tests/fixtures/avatar/minifig_ada-builds.jpg")}
		return {"code": 404, "bytes": PackedByteArray()}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	OS.add_logger(_errors)
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	# A tablet held sideways, laid out for a finger, as dialogs_1024 is.
	Phone._on = 1
	Phone._wide = true
	Account.where = "user://signout_probe_session.json"
	Account._clear()
	_pictures = FakePictures.new()
	root.add_child(_pictures)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
	# The sign-in screen over the app, as a deployment with accounts has it.
	_main.set("gate_for_probe", true)
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	BwFace.source = _pictures
	var account: Account = _main.get("_account")
	if not _check(account != null and _main.get("_phone") != null, "the app, its account and a finger's layout"):
		_finish()
		return
	await account.deployment.wait()
	print("\n(a) the face's picture come before Sign out")
	await _round(false)
	print("\n(b) the face's picture still on its way at Sign out, come after")
	await _round(true)
	print("\n(c) three models open, each in its tab, as the flow's library and New leave them")
	var tabs: Node = (_main.get("_bar") as ModelBar).tabs
	for _n: int in 2:
		tabs.new_wanted.emit()
		await _settle()
	_check(int(tabs.call("count")) >= 3, "three tabs open (%d)" % int(tabs.call("count")))
	await _round(false)
	print("\n(d) Colour the hidden parts left open beside the model, as the flow's has no way out")
	await _main.call("open_hidden_colours")
	await _settle()
	var column: Control = _main.get("_tool_column")
	_check(column != null and column.is_visible_in_tree(),
		"the tools' column up (%s)" % ("under the model" if bool(_main.get("_tool_sheet")) else "beside it"))
	await _round(false)
	_finish()


## Signed in and told who, More's Account tapped, Sign out pressed, and the
## page's two asks answered every frame for three seconds after.
func _round(held: bool) -> void:
	var account: Account = _main.get("_account")
	var panel: AccountPanel = _main.get("_account_panel")
	var phone: Node = _main.get("_phone")
	BwFace._pictures.clear()
	_pictures.hold = held
	_sign_in(account)
	await _settle()
	panel.call("_tell_person", {"handle": "ada-builds", "name": "Ada"}, account.user_id)
	await _settle()
	var face: BwFace = (_main.get("_bar") as ModelBar).get("_face")
	_check(face != null and face.letter == "A" and face.pictured != held,
		"signed in and told who: Ada's face (%s)" % ("its picture still on its way" if held else "her minifigure"))
	# More, and its Account row, by their own presses.
	var more_button: Button = phone.call("controls_by_name").get("phone_more")
	more_button.pressed.emit()
	await _settle()
	# More's Account is a tile of its grid (phonemore, bd58e69a0: it was a
	# row, head_account, of the menus' tree), the face in its column.
	var row: Button = (phone.get("_more") as Node).find_child("tile_account", true, false) as Button
	if not _check(row != null and row.find_child("account_face", true, false) != null,
			"More's Account row wears her face"):
		return
	row.pressed.emit()
	await _settle()
	if not _check(panel.visible, "Account open"):
		return
	_audit_now()
	var before: int = _errors.count()
	var sign_out: Button = panel.controls_by_name().get("sign_out")
	sign_out.pressed.emit()
	for _n: int in 30:
		await process_frame
		if not account.signed_in():
			break
	_check(not account.signed_in(), "Sign out pressed: signed out")
	# Signed out, the studio stays theirs to build in: since the studio is
	# anybody's (trystudio, 1b6e8074f) no sign-in screen comes up at Sign out,
	# only where an act asks for the account (Account.ask).
	for _n: int in 120:
		await process_frame
		if account.state == Account.State.SIGNED_OUT:
			break
	_check(account.state == Account.State.SIGNED_OUT and not bool(_main.call("_gated")),
		"signed out (%s), the studio still open to build in, no sign-in screen over it"
		% Account.State.keys()[account.state])
	if held:
		_pictures.hold = false
	# What the page asks twice a second, and a check's Phone ask, every frame.
	var until: int = Time.get_ticks_msec() + 3000
	var asks: int = 0
	var longest: int = 0
	var last: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() < until:
		await process_frame
		var now: int = Time.get_ticks_msec()
		longest = maxi(longest, now - last)
		last = now
		_audit_now()
		asks += 1
	# A run of deferred calls that never ends holds its frame until the
	# engine's queue of them is full (rel-m405: the page heard nothing for
	# 300 s, then the wasm trapped).
	_check(longest < 1000, "every frame after it ends (the longest %d ms)" % longest)
	var said: PackedStringArray = _errors.since(before)
	_check(said.is_empty(), "%d asks of the page's in the three seconds after: %d script errors%s"
		% [asks, said.size(), "" if said.is_empty() else " (" + "; ".join(said.slice(0, 4)) + ")"])
	var stale: Array[String] = _stale_names()
	_check(stale.is_empty(), "every control told to the page is there (%s)" % (", ".join(stale) if not stale.is_empty() else "all"))


## What the page is told (Main._tell_page_now's controls and their places)
## and what a Phone ask is answered.
func _audit_now() -> void:
	var to_window: Transform2D = _main.get_viewport().get_final_transform()
	var named: Dictionary = _main.call("_page_controls")
	_main.call("_page_places", named, to_window, 1.0)
	_main.call("_phone_audit", to_window, 1.0)


## The names whose control is freed, of all the app tells the page.
func _stale_names() -> Array[String]:
	var out: Array[String] = []
	var named: Dictionary = _main.call("_page_controls")
	for name: Variant in named:
		var held: Variant = named[name]
		if held != null and not is_instance_valid(held):
			out.append(str(name))
	return out


func _sign_in(account: Account) -> void:
	account.email = EMAIL
	account.user_id = USER
	account._access = "probe.signout.token"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.over_13 = true
	# An accounts server, so Sign out ends SIGNED_OUT, as on a deployment (its
	# logout asks a port nobody answers).
	account._url = "http://127.0.0.1:9"
	account._key = "probe.signout.key"
	account.state = Account.State.SIGNED_IN
	account.changed.emit()


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _finish() -> void:
	print("")
	print("signout probe: %s" % ("signing out on a tablet: every frame ends, nothing freed" if _failures == 0 else "%d FAIL" % _failures))
	quit(1 if _failures > 0 else 0)
