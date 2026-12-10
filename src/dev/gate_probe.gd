## The door to an account in the real window: the studio is anybody's
## (trystudio, 2026-12-09), and the sign-in screen comes up only when an act
## asks for the account (Account.ask_for), saying what it gives.
##
##   godot --path . --resolution 1400x900 --script src/dev/gate_probe.gd
##   BRICKWORKS_API=http://127.0.0.1:8790 \
##     godot --path . --resolution 1400x900 --script src/dev/gate_probe.gd -- live
##
## Offline (in the suite): the deployment is pointed at a port nobody
## answers, so there is nowhere to sign in. No screen is up: a first visit's
## welcome over a bare baseplate, put away as its × does, then a click
## places a brick and a key picks the next colour, signed out. Account asked
## puts the door up with what an account gives, saying it cannot reach
## Brickworks, with Try again and Not now; Not now puts it away, the ask
## answered no. Publish asked, then the account letting somebody in as
## signing in does: the screen goes and the ask is answered yes; signed in,
## an act asks nothing. Signed out again, the studio stays theirs.
##
## Live (by hand, with tools/web/relay_server.mjs running and .env): the
## real form against the real functions — an address typed, Email me a
## code pressed, the code (minted on this side, as a probe has no inbox)
## typed a box a digit, sent by its last — then Account on the bar and Sign out, and the
## screen is back. A throwaway account at a Resend test address, deleted
## at the end.
##
## Signed out again: Sign in with orangecheck under the email, offered as
## the deployment says (everybody, and on the desktop where to open it,
## 2026-10-24), with orangecheck's mark before its words, drawn at the
## screen's pixels, and a 44 px target, in orangecheck.png. Not before the
## deployment offers the desktop's.
##
## Then an answer under 13, as the deployment answers it (2026-11-03): the
## account deleted, so signed out here, and the screen says accounts are
## for 13 and over, to ask a parent or guardian, and that the account and
## its address are gone, with the form still there for the parent. This
## computer keeps that it was told, "1" in a file of its own, read back;
## and a new account signed in after is not asked the question.
##
## Pictures in shots/signin/. A window is needed: the screen is drawn.
extends SceneTree

const SHOTS := "res://shots/signin/"

var _failures: int = 0
var _main: Node
var _live: bool = false


func _initialize() -> void:
	_run()


func _run() -> void:
	_live = OS.get_cmdline_user_args().has("live")
	if not _live:
		OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_main = load("res://src/main.tscn").instantiate()
	_main.set("gate_for_probe", true)
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	var account: Account = _main.get("_account")
	var gate: SignInGate = _main.get("_gate")
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	_ok(gate != null and account != null, "the app made a sign-in screen")
	if gate == null:
		_finish()
		return
	while account.state == Account.State.CHECKING:
		await account.changed
	await _settle()

	if _live:
		await _live_sign_in(account, gate, world, builder)
		_finish()
		return

	print("\nthe studio is anybody's (trystudio)")
	_ok(account.state == Account.State.UNREACHABLE, "the deployment cannot be reached")
	_ok(not gate.visible, "no sign-in screen over the studio: building needs no account")
	# A first visit, signed out, is welcomed over a bare baseplate (Main.
	# _maybe_start), never the example car. Put away as its × does, the
	# baseplate is theirs.
	var welcomed: bool = false
	for _n: int in 240:
		var welcome: RefCounted = _main.get("_welcome_shown")
		if welcome != null and bool(welcome.call("is_open")):
			welcome.call("put_away")
			welcomed = true
			break
		await process_frame
	await _settle()
	_ok(welcomed, "a stranger's first visit is welcomed, signed out, and put away as its × does")
	# (The count is the baseplate's with the part in hand's preview: the
	# click below is counted from it.)
	var before: int = world.brick_count()
	var colour: int = builder.held_color
	await _click_model(true)
	_ok(world.brick_count() == before + 1,
		"a click places a brick, signed out (%d, %d before)" % [world.brick_count(), before])
	await _key(KEY_BRACKETRIGHT)
	_ok(builder.held_color != colour, "a key picks the next colour: %d" % builder.held_color)
	_save("guest.png")

	print("\nthe door, asked for an act")
	var answers: Array = []
	var asking: Callable = func(act: String) -> void: answers.append(await account.ask_for(act))
	asking.call("account")
	await _settle()
	var said: String = _text_on(gate)
	_ok(gate.visible and said.contains("Sign in to Brickworks") and said.contains("Building needs no account"),
		"Account asks with what an account gives: %s" % said.get_slice("\n", 1))
	_ok(said.contains("Cannot reach Brickworks") and gate.controls_by_name().has("signin_retry"),
		"...and, with nowhere to sign in, says it cannot reach Brickworks, with Try again")
	_ok(gate.controls_by_name().has("signin_not_now"), "...and Not now")
	_save("offline.png")
	await _click_control(gate.controls_by_name()["signin_not_now"])
	await _settle()
	_ok(not gate.visible and answers == [false], "Not now puts it away, the act not done: %s" % [answers])
	before = world.brick_count()
	await _click_model(true)
	_ok(world.brick_count() == before + 1, "...and the builder is theirs again")

	print("\nsigned in from the door")
	# What a sign-in does to the account, without anywhere to sign in: an
	# address and a session that needs no renewing.
	asking.call("publish")
	await _settle()
	_ok(gate.visible and _text_on(gate).contains("Sign in to publish")
		and _text_on(gate).contains("A link anyone can open"), "Publish asks for the account, saying what for")
	account.email = "probe@example.com"
	account._access = "probe.signed.in"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	await _settle()
	_ok(not gate.visible and answers == [false, true], "the screen goes once they are in, the act let on: %s"
		% [answers])
	_save("let_in.png")
	answers.clear()
	asking.call("together")
	await _settle()
	_ok(not gate.visible and answers == [true], "signed in, an act asks nothing")
	# As a deployment offering orangecheck to everybody says it, but not yet
	# where the desktop opens it.
	if account.deployment != null:
		account.deployment.orangecheck_for_everyone = true
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	await _settle()
	_ok(not gate.visible, "signed out, the studio stays theirs: no screen")
	account._url = "http://127.0.0.1:9"
	asking.call("account")
	await _settle()
	_ok(gate.visible and _text_on(gate).contains("Your email address is your account"),
		"asked again, the door asks for an address")
	var named: Dictionary = gate.controls_by_name()
	var oc: Button = named.get("signin_orangecheck")
	_ok(oc != null and not oc.is_visible_in_tree(),
		"no Sign in with orangecheck while the deployment does not say where the desktop opens it")
	_save("signed_out.png")

	print("\nSign in with orangecheck, on the desktop")
	if account.deployment != null:
		account.deployment.orangecheck_native = {"project": "pk_test_gate_probe",
			"auth": "https://ochk.io", "audience": "https://brickworks.diy"}
	(gate.get("_form") as SignInForm).focus_first()
	await _settle()
	_ok(oc != null and oc.is_visible_in_tree() and oc.text == "Sign in with orangecheck",
		"offered under the email, with its words")
	if oc != null:
		var send: Button = named["signin_send"]
		var density: float = Icons.density(oc)
		var icon: Texture2D = oc.icon
		# Its pixels: it is shown MARK_TALL units tall (Icons.icon_for).
		var tall: int = icon.get_image().get_height() if icon != null else 0
		var wide: int = icon.get_image().get_width() if icon != null else 0
		# orangecheck's tile (ocbutton, 2026-12-05): square, 20 units, as
		# the site's button draws it and as Google's and GitHub's marks are.
		_ok(icon != null and wide == tall and absi(tall - roundi(20.0 * density)) <= 1,
			"orangecheck's tile is on it, square, drawn %dx%d for a density of %.2f" % [wide, tall, density])
		_ok(oc.get_theme_constant("icon_max_width") == 20 and oc.get_theme_constant("h_separation") == 10,
			"...shown 20 units wide, 10 clear of the words, as Google's and GitHub's marks")
		_ok(oc.size.y >= 44.0, "its target is at least 44 px tall: %d" % roundi(oc.size.y))
		_ok(oc.global_position.y > send.global_position.y and absf(oc.size.x - send.size.x) < 1.0,
			"...under Email me a code, as wide")
		_ok(oc.focus_mode == Control.FOCUS_ALL and oc.get_theme_stylebox("focus") is StyleBoxFlat,
			"...reached with Tab, its ring drawn")
		var why: Label = gate.get("_form").get("_orangecheck_why")
		var made: Control = named["signin_made"]
		_ok(why != null and (why.is_visible_in_tree() != made.is_visible_in_tree()),
			"one quiet line under the ways in, never two (what orangecheck is %s, the made line %s)"
				% [why != null and why.is_visible_in_tree(), made.is_visible_in_tree()])
	_save("orangecheck.png")
	await _under_13(account, gate)
	_finish()


func _under_13(account: Account, gate: SignInGate) -> void:
	print("\nan answer under 13")
	# Somewhere to sign in, so the way in is the form rather than "cannot reach".
	account._url = "http://127.0.0.1:9"
	account.email = "probe@example.com"
	account._access = "probe.signed.in"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.age_ask = true
	account.changed.emit()
	await _settle()
	_ok(gate.visible and gate.controls_by_name().has("age_go"), "a new account is asked its age")
	# Beside the question, news once a week (weekly, 2026-12-09): there,
	# unticked until they tick it, in its words; kept only once the answer
	# lets them in (Account.choose_news). Not for an orangecheck address.
	var news: CheckBox = gate.controls_by_name().get("age_news") as CheckBox
	_ok(news != null and news.is_visible_in_tree() and not news.button_pressed
		and news.text == "Tell me about challenges and new builds, once a week",
		"beside it, the box for news once a week, unticked")
	_save("age_news.png")
	account.email = "probe@oc.brickworks.diy"
	account.changed.emit()
	await _settle()
	_ok(news != null and not news.is_visible_in_tree() and gate.controls_by_name().has("age_go"),
		"an orangecheck address, which takes no mail, is not offered it")
	account.email = "probe@example.com"
	account.changed.emit()
	await _settle()
	# What answer_age does with the deployment's 403 {deleted: true}.
	account._refused_now()
	await _settle()
	var said: String = _text_on(gate)
	_ok(account.state == Account.State.SIGNED_OUT and account.email.is_empty() and account.refused,
		"the account is gone: signed out here, and told")
	_ok(gate.visible and said.contains("Accounts are for 13 and over")
		and said.contains("Brickworks accounts are for 13 and over. Ask a parent or guardian to sign in "
			+ "with their own email and build with you."),
		"the screen says accounts are for 13 and over, and to ask a parent or guardian")
	_ok(said.contains("The account is deleted, with your email address."), "...that the account is deleted")
	_ok(said.contains("makes their account on their own phone or computer first"),
		"...and how a parent new to Brickworks signs in here")
	_ok(gate.controls_by_name().has("signin_email") and not gate.controls_by_name().has("age_go"),
		"the form is there for the parent; the question is not")
	_save("under_13.png")
	# This computer's note of it, as a desktop run keeps it (a probe's account
	# keeps nothing of its own).
	var was: String = Account.refused_where
	Account.refused_where = "user://gate_probe_age_refused"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Account.refused_where))
	_ok(not Account._read_refused(), "a computer never told has no note")
	Account._write_refused()
	_ok(Account._read_refused() and FileAccess.get_file_as_string(Account.refused_where) == "1",
		"told, it keeps \"1\" and nothing else, and reads it back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Account.refused_where))
	Account.refused_where = was
	# A retry: a new account signed in here is not asked, but waits while it goes.
	account.email = "probe2@example.com"
	account._access = "probe.signed.in"
	account.state = Account.State.SIGNED_IN
	account.age_ask = true
	account.changed.emit()
	await _settle()
	_ok(gate.visible and not gate.controls_by_name().has("age_go") and _text_on(gate).contains("Signing you in"),
		"a new account signed in after is not asked the question")


func _live_sign_in(account: Account, gate: SignInGate, world: BrickWorld,
		builder: Builder) -> void:
	print("\nthe real form, against %s" % Deployment.api_base())
	_ok(account.state == Account.State.SIGNED_OUT and not gate.visible,
		"signed out, the studio is theirs with no screen")
	# Account on the bar, signed out: the door.
	await _click_control((_main.get("_bar") as ModelBar).controls_by_name()["account"])
	await _settle()
	_ok(gate.visible, "Account pressed signed out puts the door up with the form")
	# Sign in with orangecheck on the desktop (on since m167), exactly where
	# the deployment offers it: wherever orangecheck takes a token, never
	# where it has not the project's keys.
	var oc: Button = gate.controls_by_name()["signin_orangecheck"]
	var offered: bool = not account.deployment.orangecheck_native.is_empty()
	_ok(oc.is_visible_in_tree() == offered,
		"Sign in with orangecheck %s, as the deployment offers it" % ("shown" if offered else "not shown"))
	_save("1_form.png")
	var email: String = SignInHelper.throwaway("gate")
	var named: Dictionary = gate.controls_by_name()
	await _click_control(named["signin_email"])
	await _type(email)
	_ok((named["signin_email"] as LineEdit).text == email, "the address is typed in")
	await _click_control(named["signin_send"])
	var code_field: LineEdit = named["signin_code"]
	for _n: int in 600:
		await process_frame
		if code_field.is_visible_in_tree():
			break
	_ok(code_field.is_visible_in_tree(), "Email me a code moves on to the code")
	_ok(_text_on(gate).contains("We sent a code to %s" % email), "...saying where it went")
	_save("2_code.png")
	# A whole wrong code, one digit a box: the last digit sends it by
	# itself (signinux), so Sign in is not pressed after it.
	await _click_control(code_field)
	await _type("00000000")
	for _n: int in 600:
		await process_frame
		if _text_on(gate).contains("wrong or has expired"):
			break
	_ok(_text_on(gate).contains("wrong or has expired") and gate.visible,
		"a wrong code is refused in words, and nobody is let in")
	_save("3_wrong.png")
	var code: String = await SignInHelper.mint(email, root)
	# Refused, the boxes are empty and the keys in the first again.
	await _click_control(code_field)
	await _type(code)
	for _n: int in 900:
		await process_frame
		if not gate.visible or account.age_ask:
			break
	# A new account is asked its age once (supabase/trust.sql, once applied):
	# answered 13 or over here; tools/web/age_flow.mjs is about the question.
	if account.age_ask:
		_ok((await account.answer_age(3, int(Time.get_datetime_dict_from_system()["year"]) - 30)).is_empty(),
			"a new account is asked its age, and the answer is taken")
		for _n: int in 300:
			await process_frame
			if not gate.visible:
				break
	await _settle()
	_ok(not gate.visible and account.signed_in() and account.email == email,
		"the right code signs in and the screen goes: %s" % account.email)
	_save("4_signed_in.png")
	var before: int = world.brick_count()
	await _click_model(true)
	_ok(world.brick_count() == before + 1, "...and the builder can be used")

	print("\nthe account panel")
	var bar: ModelBar = _main.get("_bar")
	await _click_control(bar.controls_by_name()["account"])
	var panel: AccountPanel = _main.get("_account_panel")
	await _settle()
	# A menu on the face: their name (or Signed in) over their address.
	_ok(panel.visible and _text_on(panel).contains(email),
		"Account on the bar says who is signed in")
	_save("5_account.png")
	await _click_control(panel.controls_by_name()["sign_out"])
	for _n: int in 600:
		await process_frame
		if not account.signed_in():
			break
	await _settle()
	_ok(not gate.visible and not account.signed_in(), "Sign out leaves the studio theirs, with no screen")
	_save("6_signed_out.png")
	var gone: int = await SignInHelper.delete_accounts("delivered+bwgate", root)
	print("  (removed %d throwaway account(s))" % gone)
	_ok(builder.held_part != "", "(the builder was there throughout)")


func _settle() -> void:
	for _n: int in 20:
		await process_frame
	await RenderingServer.frame_post_draw


## The middle of the model's part of the window, clicked as a hand does.
## [param aimed]: wait for the ghost brick to be aimed first, which it is
## not while the sign-in screen takes the pointer.
func _click_model(aimed: bool) -> void:
	var view: Control = (_main.get("_marquee") as Control).get_parent()
	var at: Vector2 = view.get_global_rect().get_center() + Vector2(0, 60)
	var builder: Builder = _main.get("_builder")
	# A part in hand, so a click on the model is one that would put it
	# down: Select, where the app rests, puts nothing down.
	(_main.get("_verbs") as EditVerbs).set_mode("place")
	builder.hide_preview()
	await process_frame
	_move(at)
	for _n: int in (600 if aimed else 30):
		await process_frame
		if aimed and builder.hovered_brick() != 0:
			break
	_button(at, true)
	_button(at, false)
	for _n: int in 20:
		await process_frame


func _click_control(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	_move(at)
	await process_frame
	_button(at, true)
	await process_frame
	_button(at, false)
	for _n: int in 6:
		await process_frame


func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _as_event(at)
	event.global_position = event.position
	Input.parse_input_event(event)


func _button(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = _as_event(at)
	event.global_position = event.position
	Input.parse_input_event(event)


## Viewport coordinates as the window's, which an event carries: the
## interface is scaled, so the two differ (see feel_probe.gd).
func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	if rect.x <= 0.0 or rect.y <= 0.0:
		return at
	return at * (Vector2(DisplayServer.window_get_size()) / rect)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	for _n: int in 4:
		await process_frame


func _type(text: String) -> void:
	for character: String in text:
		var event := InputEventKey.new()
		event.unicode = character.unicode_at(0)
		event.pressed = true
		Input.parse_input_event(event)
		await process_frame
		event = event.duplicate()
		event.pressed = false
		Input.parse_input_event(event)
	for _n: int in 4:
		await process_frame


## Everything a panel says, visible or not, for a check to look for words in.
func _text_on(node: Node) -> String:
	var said := PackedStringArray()
	for child: Node in node.find_children("*", "Label", true, false):
		if (child as Label).is_visible_in_tree():
			said.append((child as Label).text)
	return "\n".join(said)


func _save(name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	var image: Image = root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(SHOTS + name))
	print("  wrote shots/signin/%s" % name)


func _ok(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "the sign-in screen keeps the builder until someone is in")
	quit(1 if _failures else 0)
