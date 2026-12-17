## The studio is anybody's (trystudio, 2026-12-09): a stranger builds at
## once, signed out, and the account is asked for in place only at an act
## that needs one, saying what it gives. Done as a person does it, in the
## real window, signed out on a deployment with accounts:
##
##   (a) a first visit is welcomed over a bare baseplate with no sign-in
##       screen anywhere: Welcome and its three doors, never the example car;
##   (b) put away, a part goes down and the model is saved on this device,
##       nobody signed in;
##   (c) that first save offers the account once, in the bell's list, never
##       over the model: "Saved on this device. Sign in to keep it on every
##       device", with Sign in (and Download a copy where the browser would
##       not keep the models), and no storage warning; the next save offers
##       nothing;
##   (d) Share, signed out, makes the link at once with no account (uxfixW:
##       a link listed nowhere, said once, "Anyone with this link can open
##       it.", the email ask under it, growthA); List it in the gallery:
##       sign in, under the link, pressed, the
##       panel goes and the door comes up saying what for and what the
##       account gives, with the form and Not now; Not now puts it away and
##       Share comes back as it was;
##   (e) pressed again and signed in, the door goes, Share comes back with
##       Publish, and the offer in the bell is gone; File, Open lists the
##       model saved before signing in (CloudModels sends it up at its
##       next look);
##   (f) Account on the bar, signed out again, is the door too;
##   (g) on a tablet or a phone, the top bar has a quiet Sign in, whole
##       inside it, opening the door, as More's Account tile does; signed
##       in it is gone.
##
## The browser is taken to have refused to keep the models (StorageKeep),
## as the rel-m418 preview's at 1024: a guest is shown no storage warning,
## and the save's offer carries Download a copy.
##
##   PROBE_SIZE=1280x800 tools/probe.sh trystudio_probe -- --pictures=DIR
##   PROBE_SIZE=1024x768 tools/probe.sh trystudio_probe -- --tablet --pictures=DIR   a tablet
##   PROBE_SIZE=390x844 tools/probe.sh trystudio_probe -- --pictures=DIR      a phone
##   PROBE_SIZE=1280x800 tools/probe.sh trystudio_probe -- --light --pictures=DIR
##   godot --path . --resolution 1280x800 --script src/dev/trystudio_probe.gd -- --pictures=DIR
##
## No network: the deployment is a port nobody answers, and signing in is
## done to the account as a code's answer does it. Its data folder must hold
## no saved model (tools/probe.sh gives each run its own). One PASS or FAIL
## line per check; it exits 1 on any FAIL.
extends "res://src/dev/studio_start_probe.gd"

const MODEL := "Guest House"
const OFFER := "keep_offer"

var _tag: String = ""


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var light: bool = false
	var tablet: bool = false
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		elif given == "--light":
			light = true
		elif given == "--tablet":
			tablet = true
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	var touch: bool = tablet or mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if touch else 0
	Phone._wide = tablet
	# A browser that would not agree to keep the models (StorageKeep), as the
	# rel-m418 preview's at 1024 was: a guest is shown no storage warning, and
	# the save's offer carries Download a copy.
	StorageKeep._pretended = {"web": true, "asked": true, "answered": true, "kept": false,
		"safari": false, "account": "out"}
	_tag = "%d_%s" % [window.x, "light" if light else "dark"]
	print("trystudio_probe: a %dx%d window, %s" % [window.x, window.y,
		"a tablet" if tablet else "a phone" if touch else "a desktop"])
	if DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR) and not DirAccess.get_files_at(ModelStore.SAVE_DIR).is_empty():
		_check(false, "a data folder with no saved model: run it through tools/probe.sh")
		_finish()
		return
	_main = load("res://src/main.tscn").instantiate()
	# Share with no account (uxfixW) answers a link, as a deployment with
	# supabase/unlisted_links.sql does.
	var fake: FakeShared = _fake()
	fake.unlisted_answer = {"code": 201, "body": {"id": "Pr0beUnl01", "url": "https://brickworks.diy/m/Pr0beUnl01",
		"name": MODEL, "parts": 8, "updated": false, "listed": false, "unlisted": true, "version": 1, "author": null}}
	_main.set("_shared", fake)
	# The door is made as it is for a person (Main._gate_wanted), and the
	# first screen comes as it does for one (Main._start_wanted).
	_main.set("gate_for_probe", true)
	_main.set("start_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	if light:
		(_main.get("_shell") as Shell).run("theme_light")
	var account: Account = _main.get("_account")
	var gate: SignInGate = _main.get("_gate")
	var store: ModelStore = _main.get("_store")
	var world: BrickWorld = _main.get("_world")
	await account.deployment.wait()
	# Signed out on a deployment with accounts: somewhere to sign in.
	account._url = "http://127.0.0.1:9"
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	_check(gate != null, "the app made its door (SignInGate)")
	if gate == null:
		_finish()
		return

	print("\n(a) a first visit, signed out")
	var welcome: RefCounted = null
	for _n: int in 900:
		await process_frame
		welcome = _main.get("_welcome_shown")
		if welcome != null and bool(welcome.call("is_open")):
			break
	await _a_while(30)
	await _settle()
	var up: bool = welcome != null and bool(welcome.call("is_open"))
	var plate: int = store.scenery.size()
	_check(up and not gate.visible and not bool(_main.call("_gated")),
		"the welcome is up and no sign-in screen is (gate %s)" % gate.visible)
	_check(not bool(_main.call("car_untouched")) and world.brick_count() <= plate,
		"...over a bare baseplate, never the example car (%d parts)" % (world.brick_count() - plate))
	var named: Dictionary = welcome.call("controls_by_name") if up else {}
	_check(named.has("welcome_guide") and named.has("welcome_blank") and named.has("welcome_open"),
		"...its three doors, Build your first model first: %s" % [named.keys()])
	await _picture("%s_1_welcome_signed_out.png" % _tag)
	if not up:
		_finish()
		return

	print("\n(b) a part down and saved, nobody signed in")
	welcome.call("put_away")
	await _settle()
	var builder: Builder = _main.get("_builder")
	(_main.get("_verbs") as EditVerbs).set_mode("place")
	await _a_while(6)
	var placed: int = builder.place()
	await _a_while(6)
	_check(placed != 0 and world.brick_count() > plate, "a part goes down, signed out (%d parts)"
		% (world.brick_count() - plate))
	store.title = MODEL
	var saved: bool = store.save_as(MODEL)
	await _a_while(10)
	_check(saved and FileAccess.file_exists(ModelStore.saved_path(MODEL)) and not account.signed_in(),
		"...and the model is saved on this device: %s" % ModelStore.saved_path(MODEL))

	print("\n(c) the first save offers the account once, in the bell")
	var offers: Array = Notices.items().filter(func(item: Dictionary) -> bool: return str(item["id"]) == OFFER)
	_check(offers.size() == 1 and str(offers[0]["words"]) == "Saved on this device. Sign in to keep it on every device"
		and str(offers[0]["act_words"]) == "Sign in" and Notices.unread() > 0,
		"\"%s\" with %s" % [str(offers[0]["words"]) if not offers.is_empty() else "nothing",
			str(offers[0]["act_words"]) if not offers.is_empty() else "-"])
	_check(not offers.is_empty() and str(offers[0].get("also_words", "")) == "Download a copy",
		"...and Download a copy, as this browser would not agree to keep the models: \"%s\""
		% (str(offers[0].get("also_words", "")) if not offers.is_empty() else "-"))
	_check(not Notices.items().any(func(item: Dictionary) -> bool: return str(item["id"]) == "share_offer"),
		"...and not Share it, which needs an account")
	_check(not gate.visible, "...an offer, never a block: no screen")
	# The storage warning's own look (once a second, Main._watch_other_tabs)
	# given its time: never shown to a guest, whose is the line above. Asked
	# as a person's window asks it: a probe's store keeps nothing of its own
	# (Main), and the warning is never asked then; this run's data folder is
	# its own (tools/probe.sh).
	store.keeps = true
	ShellPrefs.put("storage_warned", false)
	await create_timer(2.5).timeout
	await _settle()
	var storage: StorageOffer = _main.get("_storage_offer")
	_check(storage != null and not storage.showing(),
		"no storage warning for a guest: its paragraph and three buttons are the offer's line")
	var bar: ModelBar = _main.get("_bar")
	var list: BwPopover = Notices.open_list(bar.bell)
	await _settle()
	await _picture("%s_2_save_offer.png" % _tag)
	if list != null:
		list.call("close")
	await _settle()
	Notices.drop(OFFER)
	store.save_as(MODEL)
	await _a_while(10)
	_check(not Notices.items().any(func(item: Dictionary) -> bool: return str(item["id"]) == OFFER),
		"...and the next save offers nothing")

	var phone: Control = _main.get("_phone")
	if phone != null:
		print("\n(g) a tablet's or phone's top bar, signed out: Sign in")
		var bar_named: Dictionary = phone.call("controls_by_name")
		var sign_in: Button = bar_named.get("phone_sign_in")
		_check(sign_in != null and sign_in.is_visible_in_tree()
			and (sign_in.text == "Sign in" or sign_in.accessibility_name == "Sign in"),
			"Sign in on the top bar: \"%s\"" % (sign_in.text if sign_in != null else "none"))
		var top: Rect2 = (bar_named.get("app_header") as Control).get_global_rect() if bar_named.has("app_header") \
			else Rect2()
		_check(sign_in != null and top.encloses(sign_in.get_global_rect()),
			"...whole inside the bar (%s in %s)" % [sign_in.get_global_rect() if sign_in != null else Rect2(), top])
		await _picture("%s_8_top_bar_sign_in.png" % _tag)
		if sign_in != null:
			await _press_now(sign_in)
			await _settle()
			var door_said: String = _text_on(gate)
			_check(gate.visible and door_said.contains("Sign in to Brickworks"),
				"pressed, the door with what an account gives: %s" % door_said.get_slice("\n", 1))
			await _picture("%s_9_top_bar_door.png" % _tag)
			await _press_now(gate.controls_by_name()["signin_not_now"])
			await _settle()
		# More's Account tile, the same door.
		var more: Control = phone.call("controls_by_name").get("phone_more")
		if more != null:
			await _press_now(more)
			await _settle()
			var tile: Control = phone.call("controls_by_name").get("phone_tile_account")
			_check(tile != null and tile.is_visible_in_tree(), "More has its Account tile")
			if tile != null:
				# Pressed as a finger does, once More's sheet has come to rest (it
				# slides in): the command waits on the sheet going (Shell.attend).
				await _a_while(60)
				# The tile is More's last, under the fold on a tablet: scrolled to,
				# as a finger scrolls to it.
				await _into_sight(tile)
				await _settle()
				await _press_now(tile)
				for _n: int in 300:
					if gate.visible:
						break
					await process_frame
				await _settle()
				_check(gate.visible and _text_on(gate).contains("Sign in to Brickworks"),
					"...which opens the same door")
				await _picture("%s_10_more_account_door.png" % _tag)
				if gate.controls_by_name().has("signin_not_now"):
					await _press_now(gate.controls_by_name()["signin_not_now"])
				await _settle()
			# More put away whatever came of it, for the rest of the walk.
			var more_sheet: Variant = phone.get("_more")
			if more_sheet is Control and (more_sheet as Control).visible:
				(more_sheet as Control).call("close")
				await _settle()

	print("\n(d) Share, signed out: a link with no account, and the door under it")
	_main.call("share_it")
	await _settle()
	var share: Control = _main.get("_share_panel")
	for _n: int in 1200:
		if share == null or str(share.get("state")) == "published":
			break
		await process_frame
	await _settle()
	var shown: Dictionary = share.call("controls_by_name") if share != null else {}
	var said_share: Dictionary = share.call("page_state") if share != null else {}
	# The link made and nothing changed: Copy link the foot's one primary, Done
	# beside it, Share it (Update the link now) put away until a change
	# (uxaudit11 #3).
	_check(share != null and share.visible and shown.has("share_send") and shown.has("share_finish")
		and not shown.has("share_unlisted") and not shown.has("share_publish")
		and not shown.has("share_sign_in") and str(said_share.get("url", "")).ends_with("/m/Pr0beUnl01")
		and str(said_share.get("primary", "")) == "Copy link",
		"Share, signed out, made the link at once (uxfixW), Copy link then its one primary: %s, %s" % [shown.keys(),
			said_share.get("url", "")])
	# The link said once (uxaudit14 #7): the intro gives way to the made link's
	# one line; under the link the ask for the account (growthA).
	_check(str(said_share.get("intro", "")) == "" and str(said_share.get("status", "")).begins_with(
			"Anyone with this link can open it.")
		and shown.has("share_copy_link") and shown.has("share_list_sign_in") and not shown.has("share_list")
		and shown.has("share_watch_email") and shown.has("share_watch_go"),
		"...the link said once, Copy link beside it, the email ask and List it in the gallery: sign in under it: \"%s\""
			% said_share.get("status", ""))
	await _picture("%s_3_share_signed_out.png" % _tag)
	if not shown.has("share_list_sign_in"):
		_finish()
		return
	await _tap_button(shown["share_list_sign_in"], gate)
	var said: String = _text_on(gate)
	_check(gate.visible and not share.visible and said.contains("Sign in to list it in the gallery")
		and said.contains("The link you made stays the same"),
		"the panel goes and the door says what for and what it gives: %s" % said.get_slice("\n", 1))
	var door: Dictionary = gate.controls_by_name()
	_check(door.has("signin_email") and door.has("signin_not_now"), "...with the form and Not now: %s" % [door.keys()])
	await _picture("%s_4_share_door.png" % _tag)
	await _press_now(door["signin_not_now"])
	await _settle()
	_check(not gate.visible and share.visible, "Not now puts it away, and Share is back as it was")

	print("\n(e) signed in from the door")
	shown = share.call("controls_by_name")
	await _tap_button(shown["share_list_sign_in"], gate)
	_check(gate.visible, "pressed again, the door is up")
	account.email = "delivered+trystudio-app@resend.dev"
	account.user_id = "00000000-0000-4000-8000-0000007a51e0"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	await _a_while(10)
	await _settle()
	shown = share.call("controls_by_name")
	said_share = share.call("page_state")
	# They signed in to list it: the tick is theirs, and Update the link, which
	# lists it, the one primary (loopfixB2: with the link holding the model,
	# Copy link was, and the reason for the door was lost).
	_check(not gate.visible and share.visible and shown.has("share_publish") and not shown.has("share_sign_in")
		and shown.has("share_list") and (shown["share_list"] as CheckBox).button_pressed
		and str(said_share.get("primary", "")) == "Update the link",
		"signed in, the door goes and Share is back with Publish: List it in the gallery ticked, \"%s\" the primary: %s"
		% [said_share.get("primary", ""), shown.keys()])
	await _picture("%s_5_share_signed_in.png" % _tag)
	if _main.get("_phone") != null:
		_check(not (_main.get("_phone") as Control).call("controls_by_name").has("phone_sign_in"),
			"signed in, the top bar's Sign in is gone")
	share.visible = false
	await _settle()
	var names: Array = store.list_saved().map(func(entry: ModelStore.Entry) -> String:
		return entry.path.get_file().get_basename())
	_check(names.has(MODEL), "the model saved before signing in is among theirs: %s" % [names])
	var cloud: CloudModels = _main.get("_cloud")
	_check(cloud != null and cloud.store == store and CloudModels.fits(MODEL),
		"...for the account's own sync to send up as new at its next look (CloudModels)")
	bar.call("_on_open")
	await _a_while(30)
	await _settle()
	await _picture("%s_6_open_after_sign_in.png" % _tag)
	var dialog_said: String = _texts_shown()
	_check(dialog_said.contains(MODEL), "File, Open lists “%s” after signing in" % MODEL)

	print("\n(f) Account, signed out, is the door")
	account.state = Account.State.SIGNED_OUT
	account.email = ""
	account.changed.emit()
	await _settle()
	_check(not gate.visible, "signed out, the studio stays theirs: no screen")
	bar.account_wanted.emit()
	await _settle()
	said = _text_on(gate)
	_check(gate.visible and said.contains("Sign in to Brickworks") and said.contains("Building needs no account"),
		"Account asks with what an account gives: %s" % said.get_slice("\n", 1))
	await _picture("%s_7_account_door.png" % _tag)
	_finish()


## [param button] tapped where it is drawn: its middle through its canvas
## transform, which a tablet's dialog scales for a finger (TouchSizing), so
## its rect's middle is not where it is drawn there. [param gate] the screen
## the tap should bring up.
func _tap_button(button: Control, _gate: Control) -> void:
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


## Every Label's and Button's words now shown in the window.
func _texts_shown() -> String:
	var out: PackedStringArray = []
	for node: Node in root.find_children("*", "Control", true, false):
		var control: Control = node
		if not control.is_visible_in_tree():
			continue
		if control is Label:
			out.append((control as Label).text)
		elif control is Button:
			out.append((control as Button).text)
		elif control is ItemList:
			for at: int in (control as ItemList).item_count:
				out.append((control as ItemList).get_item_text(at))
	return "\n".join(out)


func _text_on(node: Node) -> String:
	var out: PackedStringArray = []
	for label: Node in node.find_children("*", "Label", true, false):
		if (label as Label).is_visible_in_tree():
			out.append((label as Label).text)
	return "\n".join(out)


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "the studio is anybody's: every check passed")
	quit(1 if _failures else 0)
