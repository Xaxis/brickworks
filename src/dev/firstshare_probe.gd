## A new account's first share, from Share's Sign in to publish to a link
## (uxaudit7 #1, uxfixN, 12-10). On pre261 a7ba84b5e the code was taken and
## Share came straight back with Publish lit, while the age question the new
## account owed came up after it, under the Share dialog: what the person saw
## answered no press, and what answered was out of sight.
##
##   PROBE_SIZE=1440x900 tools/probe.sh firstshare_probe -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh firstshare_probe -- --light --pictures=DIR
##   godot --path . --resolution 1440x900 --script src/dev/firstshare_probe.gd -- --pictures=DIR
##
## A host on 127.0.0.1 (the first port free from 9264) stands in for the
## deployment and for Supabase: /api/account says where to sign in (this
## host) and offers orangecheck; the code's verify hands out a session;
## asked who it is, the new account owes the age question; its answer lets
## it in. The session is kept in a file of the probe's own (Account.where).
##
## (a) Share, signed out, on a deployment with no sharing without an account
##     (its link refused 503, as before supabase/unlisted_links.sql): Sign in
##     to publish puts the door up, the panel away. Sign in with orangecheck on it is the design system's secondary
##     button in the theme of the moment: its words against its ground at 4.5
##     to 1 or more, the theme turned light after the door was made (the walk's
##     light phone had near-black words on a black button).
## (b) The code taken (Account.verify_code, as the form's last box sends it):
##     the act does not go on. Share stays away while who it is is asked and
##     while the age question is up.
## (c) The door is drawn over every dialog: a dialog opened over the question
##     is under it (its canvas layer under the door's), and Tab goes into the
##     door, the one drawn on top, never into the dialog beneath it.
## (d) The question answered (a month, a year, Carry on): the door goes and
##     Share comes back with Publish, nothing asked again.
## (e) Publish publishes: the link is the model's.
##
## Pictures in --pictures=DIR. One PASS or FAIL line per check; it exits 1 on
## any FAIL.
extends "res://src/dev/studio_start_probe.gd"

const EMAIL := "delivered+firstshare@resend.dev"
const LINK := "Pr0beFirst"
const NAME := "Sandpiper Hut"

var _server := TCPServer.new()
var _port: int = 9264
var _peers: Array[Dictionary] = []
## The age question answered at the stand-in deployment.
var _aged: bool = false
## What the stand-in was asked, in order ("who", "age", "verify", ...).
var _asked: PackedStringArray = PackedStringArray()
var _tag: String = ""


## SharedModels as api/share.js answers a first publish.
class PublishShared extends FakeShared:
	var published: int = 0

	func publish(_token: String, _body: Dictionary) -> Dictionary:
		published += 1
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"id": LINK, "url": "https://brickworks.diy/m/" + LINK, "version": 1}}


func _process(_delta: float) -> bool:
	_serve()
	return false


func _run() -> void:
	await process_frame
	while _server.listen(_port, "127.0.0.1") != OK:
		_port += 1
		if _port > 9273:
			_check(false, "a port to stand in for the deployment on")
			_finish()
			return
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:%d" % _port)
	Account.where = "user://firstshare_probe/session.json"
	DirAccess.make_dir_recursive_absolute("user://firstshare_probe")
	var light: bool = false
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		elif given == "--light":
			light = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	var touch: bool = mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if touch else 0
	_tag = "%d_%s" % [window.x, "light" if light else "dark"]
	print("firstshare_probe: a %dx%d window, %s, %s, the deployment on :%d" % [window.x, window.y,
		"a phone" if touch else "a desktop", "light" if light else "dark", _port])
	var shared := PublishShared.new()
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", shared)
	# The door is made as it is for a person (Main._gate_wanted).
	_main.set("gate_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	var account: Account = _main.get("_account")
	var gate: SignInGate = _main.get("_gate")
	_check(gate != null and account != null, "the app made its door (SignInGate)")
	if gate == null or account == null:
		_finish()
		return
	await account.deployment.wait()
	await _until(func() -> bool: return account.state != Account.State.CHECKING)
	_check(account.state == Account.State.SIGNED_OUT and account.deployment.accounts,
		"signed out, on a deployment with accounts (state %d)" % account.state)
	# The theme turned after the door was made, as a light system's is once
	# the window has read it.
	if light:
		(_main.get("_shell") as Shell).run("theme_light")
		await _settle()

	print("\n(a) Share, signed out: Sign in to publish")
	var store: ModelStore = _main.get("_store")
	var world: BrickWorld = _main.get("_world")
	var plate: int = store.scenery.size()
	(_main.get("_verbs") as EditVerbs).set_mode("place")
	await _a_while(6)
	(_main.get("_builder") as Builder).place()
	await _a_while(6)
	_check(world.brick_count() > plate, "a part down, signed out (%d)" % (world.brick_count() - plate))
	_main.call("share_it")
	await _settle()
	var share: Control = _main.get("_share_panel")
	# Signed out, Share tries a link with no account first (uxfixW); this
	# deployment has none (503, FakeShared), so its door is Sign in to publish.
	for _n: int in 1200:
		if share == null or str(share.get("state")) != "publishing":
			break
		await process_frame
	await _settle()
	var shown: Dictionary = share.call("controls_by_name") if share != null else {}
	_check(share != null and share.visible and shown.has("share_sign_in"),
		"Share has Sign in to publish: %s" % [shown.keys()])
	if not shown.has("share_sign_in"):
		_finish()
		return
	await _tap_button(shown["share_sign_in"])
	_check(gate.visible and not share.visible and _text_on(gate).contains("Sign in to publish"),
		"pressed, the door is up and Share is away")
	_orangecheck_reads(gate, light)
	await _picture("%s_1_door.png" % _tag)

	print("\n(b) the code taken: the act waits for the account to be wholly in")
	var verified: Array = [null]
	(func() -> void: verified[0] = await account.verify_code(EMAIL, "123456")).call()
	# Every frame from the code to the question: Share must not come back in any.
	var back: bool = false
	var until: int = Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < until:
		await process_frame
		back = back or share.visible
		if verified[0] != null and gate.controls_by_name().has("age_go"):
			break
	await _settle()
	back = back or share.visible
	_check(str(verified[0]) == "" and account.signed_in(), "the code is taken: %s" % account.email)
	_check(_asked.has("who"), "...and who it is asked: %s" % ", ".join(_asked))
	_check(not back, "Share did not come back at any frame between the code and the question")
	var door: Dictionary = gate.controls_by_name()
	_check(gate.visible and door.has("age_go") and _text_on(gate).contains("When were you born?"),
		"the age question is up: %s" % [door.keys()])
	_check(not _wholly_in(account), "...signed in, not yet wholly in (Account.wholly_in)")
	var card: Control = gate.get("_card")
	var screen: Rect2 = root.get_visible_rect()
	_check(card != null and screen.encloses(card.get_global_rect()),
		"...its card whole inside the window: %s in %s" % [card.get_global_rect() if card != null else Rect2(), screen])

	print("\n(c) the door over every dialog")
	var over: BwDialog = BwDialog.create(_main, "Probe dialog", "Opened over the question.", "OK", "")
	over.ask()
	await _settle()
	var layer: int = _layer_of(gate)
	var highest: int = -1
	for dialog: BwDialog in BwDialog.open_now():
		highest = maxi(highest, dialog.layer)
	_check(highest >= 0 and layer > highest,
		"the door's layer %d is over every open dialog's (highest %d)" % [layer, highest])
	var guard: FocusGuard = (_main.get("_shell") as Shell).focus_guard
	if guard != null:
		var focused: Control = root.gui_get_focus_owner()
		if focused != null:
			focused.release_focus()
		await _key(KEY_TAB)
		focused = root.gui_get_focus_owner()
		_check(focused != null and gate.is_ancestor_of(focused),
			"Tab goes into the door drawn on top: %s" % (_name_of(focused)))
	await _picture("%s_2_question_over_a_dialog.png" % _tag)
	over.close(BwDialog.Result.DISMISSED)
	await _settle()
	_check(gate.visible and not share.visible, "the dialog closed, the question is still up and Share away")
	await _picture("%s_3_question.png" % _tag)

	print("\n(d) the question answered: Share comes back with Publish")
	door = gate.controls_by_name()
	await _tap_button(door["age_month_3"])
	(door["age_year"] as LineEdit).text = "1990"
	await _tap_button(door["age_go"])
	await _until(func() -> bool: return not gate.visible and share.visible)
	await _settle()
	shown = share.call("controls_by_name")
	_check(_aged and _wholly_in(account), "the answer is taken, and the account wholly in")
	_check(not gate.visible and share.visible and shown.has("share_publish") and not shown.has("share_sign_in"),
		"the door goes and Share is back with Publish: %s" % [shown.keys()])
	await _picture("%s_4_share_back.png" % _tag)

	print("\n(e) Publish")
	var named: LineEdit = share.get("_name")
	if named != null and named.text.strip_edges().is_empty():
		named.text = NAME
	if shown.has("share_publish"):
		await _tap_button(shown["share_publish"])
	await _until(func() -> bool: return str(share.get("state")) == "published")
	await _settle()
	_check(shared.published == 1 and str(share.get("state")) == "published" and store.share_id == LINK,
		"Publish publishes, once, and the link is the model's: %s (state %s)" % [store.share_id, share.get("state")])
	_check(not gate.visible, "...and the door never came back")
	await _picture("%s_5_published.png" % _tag)
	_finish()


## Account.wholly_in, read by name so the same probe runs on a tree from
## before it (to show the fault there): signed in with no step owed.
func _wholly_in(account: Account) -> bool:
	if account.has_method(&"wholly_in"):
		return bool(account.call(&"wholly_in"))
	return account.signed_in() and not account.asking_who and not account.age_ask


## Sign in with orangecheck as drawn now: its words against its ground.
func _orangecheck_reads(gate: SignInGate, light: bool) -> void:
	var form: Control = gate.get("_form")
	var button: Button = form.get("_orangecheck") if form != null else null
	if button == null or not button.is_visible_in_tree():
		_check(false, "Sign in with orangecheck is offered on the door")
		return
	var face: StyleBoxFlat = button.get_theme_stylebox(&"normal") as StyleBoxFlat
	var ink: Color = button.get_theme_color(&"font_color")
	var ground: Color = face.bg_color if face != null else Color.TRANSPARENT
	# A face with no ground of its own stands on the door's card.
	if face == null or ground.a < 0.5:
		var card: StyleBoxFlat = (gate.get("_card") as Control).get_theme_stylebox(&"panel") as StyleBoxFlat
		ground = card.bg_color if card != null else Color.WHITE
	var ratio: float = _contrast(ink, ground)
	_check(ratio >= 4.5, "Sign in with orangecheck reads in %s: words %s on %s, %.1f to 1"
		% ["light" if light else "dark", ink.to_html(false), ground.to_html(false), ratio])
	var theme_face: StyleBoxFlat = BwTheme.surface_theme().get_stylebox(&"normal", &"SecondaryButton") as StyleBoxFlat
	_check(face != null and theme_face != null and face.bg_color.is_equal_approx(theme_face.bg_color),
		"...its ground the theme's own secondary button's (%s)"
		% (theme_face.bg_color.to_html(false) if theme_face != null else "none"))


static func _luminance(colour: Color) -> float:
	var linear: Color = colour.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


static func _contrast(a: Color, b: Color) -> float:
	var one: float = _luminance(a)
	var two: float = _luminance(b)
	return (maxf(one, two) + 0.05) / (minf(one, two) + 0.05)


func _layer_of(control: Control) -> int:
	var layer: CanvasLayer = control.get_canvas_layer_node()
	return layer.layer if layer != null else 0


func _name_of(control: Control) -> String:
	if control == null:
		return "nothing"
	var words: String = (control as Button).text if control is Button else ""
	return "%s \"%s\"" % [control.get_class(), words]


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _a_while(3)


## [param button] tapped where it is drawn: its middle through its canvas
## transform (a phone's sheet and the door's layer draw it larger).
func _tap_button(button: Control) -> void:
	var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await process_frame
	await _settle()


## Frames until [param test] holds, at most 20 s.
func _until(test: Callable) -> void:
	var until: int = Time.get_ticks_msec() + 20000
	while not test.call() and Time.get_ticks_msec() < until:
		await process_frame


func _text_on(node: Node) -> String:
	var out: PackedStringArray = []
	for label: Node in node.find_children("*", "Label", true, false):
		if (label as Label).is_visible_in_tree():
			out.append((label as Label).text)
	return "\n".join(out)


# -- the stand-in deployment and Supabase ------------------------------------

func _serve() -> void:
	while _server.is_listening() and _server.is_connection_available():
		_peers.append({"peer": _server.take_connection(), "got": PackedByteArray()})
	for client: Dictionary in _peers.duplicate():
		var peer: StreamPeerTCP = client["peer"]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_peers.erase(client)
			continue
		var available: int = peer.get_available_bytes()
		if available > 0:
			client["got"] = (client["got"] as PackedByteArray) + (peer.get_data(available)[1] as PackedByteArray)
		var text: String = (client["got"] as PackedByteArray).get_string_from_utf8()
		var head_end: int = text.find("\r\n\r\n")
		if head_end < 0:
			continue
		# The body whole, as its length says.
		var length: int = 0
		for line: String in text.left(head_end).split("\r\n"):
			if line.to_lower().begins_with("content-length:"):
				length = int(line.get_slice(":", 1).strip_edges())
		if (client["got"] as PackedByteArray).size() < head_end + 4 + length:
			continue
		_peers.erase(client)
		_answer(peer, text)


func _answer(peer: StreamPeerTCP, text: String) -> void:
	var path: String = text.get_slice(" ", 1)
	var bearer: String = ""
	for line: String in text.split("\r\n"):
		if line.to_lower().begins_with("authorization: bearer "):
			bearer = line.substr("authorization: bearer ".length()).strip_edges()
	if path.begins_with("/api/account?op=age"):
		_asked.append("age")
		_aged = true
		_send(peer, 200, {"age": {"ask": false, "over_13": true}})
	elif path.begins_with("/api/account") and not bearer.is_empty():
		_asked.append("who")
		_send(peer, 200, {"signed_in": true, "master": false,
			"age": {"ask": not _aged, "over_13": true if _aged else null}, "beta": {"open": false}})
	elif path.begins_with("/api/account"):
		_send(peer, 200, {"enabled": true, "url": "http://127.0.0.1:%d" % _port, "key": "probe-key",
			"orangecheck": {"everyone": true, "native": {"project": "pk_probe", "auth": "https://auth.example",
				"audience": "http://127.0.0.1:%d" % _port}}})
	elif path.begins_with("/auth/v1/verify"):
		_asked.append("verify")
		_send(peer, 200, {"access_token": "access-1", "refresh_token": "refresh-1", "expires_in": 3600,
			"user": {"email": EMAIL, "id": "00000000-0000-4000-8000-00000f175a2e"}})
	else:
		_asked.append(path.get_slice("?", 0))
		_send(peer, 404, {})


func _send(peer: StreamPeerTCP, status: int, body: Variant) -> void:
	var bytes: PackedByteArray = JSON.stringify(body).to_utf8_buffer() if body != null else PackedByteArray()
	var head: String = "HTTP/1.1 %d %s\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" \
		% [status, {200: "OK", 404: "Not Found"}.get(status, "?"), bytes.size()]
	peer.put_data(head.to_ascii_buffer())
	if not bytes.is_empty():
		peer.put_data(bytes)
	peer.disconnect_from_host()


func _finish() -> void:
	_server.stop()
	print("")
	print("%d FAILED" % _failures if _failures else "a new account's first share: every check passed")
	quit(1 if _failures else 0)
