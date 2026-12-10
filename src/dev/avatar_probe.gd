## The account button wears the signed-in builder's own face (avatar, 12-07;
## the owner: "the user account icon isnt loading the users account
## image/minifig in the app"), drawn by the one face component Welcome back
## draws people with (BwFace), so the two never differ.
##
##   godot --path . --resolution 1440x900 --script src/dev/avatar_probe.gd -- --pictures=DIR
##   godot --headless --path . --script src/dev/avatar_probe.gd -- --checks
##   PROBE_SIZE=390x844 tools/probe.sh avatar_probe --pictures=DIR --phone
##
## No network: the pictures are tests/fixtures/avatar's, drawn as api/people.js
## ?op=avatar draws them (make.mjs), handed in where BwFace would fetch them,
## and the deployment's word of who is signed in (api/_notifications.js
## feedCount's me) is said to the account panel as its answer would be.
##
## (a) BwFace: each handle's colour is the site's (web/card.js avatarTone);
##     a person's own picture, else their handle's minifigure, else none
##     (the house, an address from elsewhere never fetched); the letter on
##     the colour until the picture comes, then the picture, a minifigure
##     closer at a small size, a photo over the whole disc; one ask however
##     many faces; a 404 keeps the letter; the house its mark.
## (b) The app: signed out the person; signed in with nothing said yet the
##     face breathes, and with no profile said the minifigure made from the
##     address, laid together from the site's layers as the site draws it
##     (never left breathing); told, the builder's letter on their colour at once and
##     their minifigure over it; a picture saved on Edit profile replaces it
##     at the next telling with no blank between; light, dark, a refit,
##     Simple and a new tab keep it (the frame's dressing put the generic
##     person back on every refit); signed out the person again and nothing
##     kept; somebody else signed in never shows the first one's face.
##     Welcome back's face of the same person is the same (one component).
##     With --phone, More's Account row wears the face too.
## --pictures=DIR (not --out, the app's export): close-ups of the bar's
## right end, dark and light, with a picture, with the minifigure only and
## signed out (on a phone, the top bar and More's Account row).
##
## One "ok" or "FAIL" line per check; exits 1 on any FAIL.
extends SceneTree

const LIA_PICTURE := "/api/people?op=avatar&id=Av4tarL1a0"
const ADA_PICTURE := "/api/people?op=avatar&id=Av4tarAda1"
const EMAIL := "delivered+avatar-probe@resend.dev"
const OTHER := "delivered+avatar-other@resend.dev"
## The address the account with no profile signs in with (--as-address=, to
## picture the same account as a site's picture beside it).
var _address: String = EMAIL

var _failures: int = 0
var _main: Node
var _out: String = ""
var _phone: bool = false
var _pictures: FakePictures
var _tones: Dictionary = {}


## The pictures as api/people.js ?op=avatar answers them: the fixtures by
## address, 404 for anything else; held while [member hold] is on, so a
## check can see what shows while one is on its way.
class FakePictures extends ModelLibrary:
	var asked: Dictionary = {}
	var hold: bool = false

	func fetch(url: String, _most: int, _job: Working.Job = null, _headers := PackedStringArray()) -> Dictionary:
		asked[url] = int(asked.get(url, 0)) + 1
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		await tree.process_frame
		while hold:
			await tree.process_frame
		var file: String = ""
		# A minifigure's layers, the site's own files (web/minifig/), as
		# BwFace lays one together for an account with no profile.
		var layer: int = url.find("/minifig/")
		if layer >= 0:
			var bytes: PackedByteArray = FileAccess.get_file_as_bytes("res://web" + url.substr(layer))
			return {"code": 200 if not bytes.is_empty() else 404, "bytes": bytes}
		if url.ends_with("op=avatar&handle=ada-builds"):
			file = "minifig_ada-builds.jpg"
		elif url.ends_with("op=avatar&id=Av4tarL1a0") or url.ends_with("op=avatar&id=Av4tarAda1"):
			file = "own_lia.jpg"
		if file.is_empty():
			return {"code": 404, "bytes": PackedByteArray()}
		return {"code": 200, "bytes": FileAccess.get_file_as_bytes("res://tests/fixtures/avatar/" + file)}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--as-address="):
			_address = arg.trim_prefix("--as-address=")
	_phone = OS.get_cmdline_user_args().has("--phone")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	var tones: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/avatar/tones.json"))
	_tones = tones if tones is Dictionary else {}
	_pictures = FakePictures.new()
	root.add_child(_pictures)
	await process_frame
	print("\n(a) the face, as the site draws a person")
	await _the_component()
	if _phone:
		Phone._on = 1
		Phone._wide = false
	Account.where = "user://avatar_probe_session.json"
	Account._clear()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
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
	# Main hands its own library in; the fixtures stand in for the network.
	BwFace.source = _pictures
	print("\n(b) the account button in the app%s" % (", laid out for a finger" if _phone else ""))
	await _the_app()
	_finish()


# -- (a) the component --------------------------------------------------------

func _the_component() -> void:
	var off: Array[String] = []
	for handle: String in _tones:
		if BwFace.tone_of(handle) != BwFace.TONES[int(_tones[handle]) - 1]:
			off.append(handle)
	_check(not _tones.is_empty() and off.is_empty(),
		"each handle's colour is the site's avatarTone (%d handles%s)" % [_tones.size(),
			"" if off.is_empty() else "; off: " + ", ".join(off)])
	_check(BwFace.picture_of({"handle": "lia", "picture": LIA_PICTURE}) == LIA_PICTURE
		and BwFace.picture_of({"handle": "ada-builds"}) == "/api/people?op=avatar&handle=ada-builds"
		and BwFace.picture_of({"handle": BwFace.HOUSE}).is_empty() and BwFace.picture_of({}).is_empty()
		and BwFace.picture_of({"name": "Bo"}) == BwFace.picture_of({}, "Bo")
		and BwFace.picture_of({}, EMAIL).begins_with(BwFace.MINIFIG_KEY)
		and BwFace.picture_of({"handle": "bo", "picture": "https://example.com/me.jpg"})
			== "/api/people?op=avatar&handle=bo",
		"a person's own picture, else their handle's minifigure, else the minifigure made from their name or "
			+ "address (as the site's minifigOf), else none; never an address from elsewhere")
	# The same recipe as web/card.js minifigOf (tests/test_face_minifig.py
	# holds the tables and the hash to card.js; this the app's own answer).
	var ada_fig: Dictionary = BwFace.minifig_of("Ada")
	_check(ada_fig == {"face": "3626cp8b", "hair": "6093a", "hairColour": 70, "print": "973p1a", "torso": 1,
		"legs": 0, "background": 4} and BwFace.minifig_layers(ada_fig, 256) == Array(["/minifig/256/hair-6093a-70.webp",
		"/minifig/256/face-3626cp8b.webp", "/minifig/256/print-973p1a.webp", "/minifig/256/torso-1.webp",
		"/minifig/256/legs-0.webp"], TYPE_STRING, "", null),
		"\"Ada\"'s minifigure and its layers are card.js minifigOf's and minifigLayers' (%s)" % JSON.stringify(ada_fig))
	var holder := Control.new()
	root.add_child(holder)
	_pictures.hold = true
	var ada := BwFace.made(28.0)
	holder.add_child(ada)
	ada.show_person({"handle": "ada-builds", "name": "Ada"}, "", _pictures)
	var twin := BwFace.made(40.0)
	holder.add_child(twin)
	twin.show_person({"handle": "ada-builds", "name": "Ada"}, "", _pictures)
	await _frames(4)
	_check(ada.letter == "A" and ada.tone == BwFace.tone_of("ada-builds") and not ada.pictured and not ada.waiting(),
		"while the picture comes: the first letter of the name on their colour (%s, %s)" % [ada.letter, ada.tone.to_html(false)])
	_pictures.hold = false
	for _n: int in 30:
		await process_frame
		if ada.pictured and twin.pictured:
			break
	var drawn: TextureRect = ada.find_child("Picture", false, false) as TextureRect
	_check(ada.pictured and drawn != null and drawn.texture != null,
		"then their minifigure over it")
	_check(drawn != null and is_equal_approx(drawn.size.x, 28.0 * BwFace.CLOSER)
		and absf(drawn.position.x + 28.0 * 0.25) < 0.01 and absf(drawn.position.y + 28.0 * 0.5 * BwFace.CLOSE_TOP) < 0.01,
		"a minifigure closer at a small size, head and shoulders as the site's .minifig (%s at %s)"
			% [drawn.size if drawn != null else Vector2.ZERO, drawn.position if drawn != null else Vector2.ZERO])
	_check(int(_pictures.asked.get(BwFace._absolute("/api/people?op=avatar&handle=ada-builds"), 0)) == 1,
		"two faces of one person ask for the picture once (%s)" % _pictures.asked)
	var lia := BwFace.made(40.0)
	holder.add_child(lia)
	lia.show_person({"handle": "lia", "name": "Lia", "picture": LIA_PICTURE}, "", _pictures)
	for _n: int in 30:
		await process_frame
		if lia.pictured:
			break
	var own: TextureRect = lia.find_child("Picture", false, false) as TextureRect
	_check(lia.pictured and own != null and own.size == Vector2(40, 40) and own.position == Vector2.ZERO,
		"a picture of their own over the whole disc")
	var bo := BwFace.made(40.0)
	holder.add_child(bo)
	bo.show_person({"handle": "bo", "name": "Bo"}, "", _pictures)
	await _frames(10)
	_check(not bo.pictured and bo.letter == "B", "none to be had (a 404): the letter stays")
	var house := BwFace.made(40.0)
	holder.add_child(house)
	house.show_person({"handle": BwFace.HOUSE, "name": "Brickworks"}, "", _pictures)
	await _frames(2)
	_check(house.letter.is_empty() and house.find_child("Mark", false, false) != null and house.address.is_empty(),
		"Brickworks' own account: its mark, never a minifigure")
	holder.queue_free()


# -- (b) the app ----------------------------------------------------------------

func _the_app() -> void:
	var bar: ModelBar = _main.get("_bar")
	var panel: AccountPanel = _main.get("_account_panel")
	var account: Account = _main.get("_account")
	var button: Button = bar.controls_by_name().get("account")
	if not _check(bar != null and panel != null and account != null and button != null, "the bar, its Account and the panel"):
		return
	await account.deployment.wait()
	_sign_out(account)
	await _settle()
	var face: BwFace = bar.get("_face")
	_check((face == null or not face.visible) and (_phone or button.icon != null),
		"signed out: the person, no face")
	await _shoot_both("signed_out")
	# Signed in, nothing kept and nothing said yet.
	# A fresh start's: no picture fetched yet.
	BwFace._pictures.clear()
	_sign_in(account, _address, "00000000-0000-4000-8000-00000a7a7a01")
	# As the sign-in is told, before the deployment can be asked.
	face = bar.get("_face")
	_check(face != null and face.visible and face.waiting() and button.icon == null,
		"signed in, nobody has said who yet: the face's place breathes, not the person")
	# The deployment cannot be reached here, so no profile is said: the
	# minifigure made from the address, as the site draws it (web/card.js
	# minifigOf), its letter on its colour only until the layers come
	# (uxfixJ: it kept the letter where the site drew the minifigure).
	for _n: int in 600:
		await process_frame
		if not face.waiting() and face.pictured:
			break
	_check(not face.waiting() and face.pictured and face.address == BwFace.picture_of({}, _address)
		and face.tone == BwFace.tone_of(_address) and face.letter == _address.left(1).to_upper(),
		"no profile: the minifigure made from the address on its colour, as the site's (%s)" % face.address)
	await _shoot_both("no_profile")
	# And its menu open, for a picture beside the site's (--pictures only).
	if not _out.is_empty() and DisplayServer.get_name() != "headless":
		panel.call("open")
		await _settle()
		await _shoot_both("no_profile_menu")
		panel.call("open")
		await _settle()
	# Told who it is (feedCount's me): their letter at once, their minifigure over it.
	_pictures.hold = true
	panel.call("_tell_person", {"handle": "ada-builds", "name": "Ada"}, account.user_id)
	await _frames(2)
	_check(face.letter == "A" and face.tone == BwFace.tone_of("ada-builds") and not face.pictured,
		"told who: Ada's letter on Ada's colour at once (%s, %s, pictured %s)" % [face.letter,
			face.tone.to_html(false), face.pictured])
	_pictures.hold = false
	await _until(func() -> bool: return face.pictured)
	await create_timer(0.4).timeout
	await _frames(4)
	var first: TextureRect = face.find_child("Picture", false, false) as TextureRect
	_check(face.pictured and face.address.ends_with("op=avatar&handle=ada-builds") and first != null
		and is_equal_approx(first.size.x, face.size.x * BwFace.CLOSER) and first.modulate.a > 0.99,
		"then the minifigure made from her handle, laid closer and faded in (%s)" % [first.size if first != null else Vector2.ZERO])
	_check(absf(face.size.x - (button.size.x - 2.0)) < 0.5 and absf(face.size.y - (button.size.y - 2.0)) < 0.5,
		"round, the button's size inside its ring (%s in %s)" % [face.size, button.size])
	var kept: Variant = ShellPrefs.value("account_face")
	_check(kept is Dictionary and str((kept as Dictionary).get("user_id", "")) == account.user_id
		and ((kept as Dictionary).get("person", {}) as Dictionary).get("handle", "") == "ada-builds",
		"kept for the next start, as this account's")
	await _shoot_both("minifig")
	# A picture saved on Edit profile: the minifigure stays until it has come.
	_pictures.hold = true
	panel.call("_tell_person", {"handle": "ada-builds", "name": "Ada", "picture": ADA_PICTURE}, account.user_id)
	await _frames(3)
	var showing: TextureRect = face.find_child("Picture", false, false) as TextureRect
	_check(face.pictured and showing != null and showing.texture != null,
		"a new picture on its way: the old one shows meanwhile, no blank")
	_pictures.hold = false
	await _until(func() -> bool: return showing.size == face.size)
	await _frames(4)
	_check(face.pictured and face.address.ends_with(ADA_PICTURE) and showing.size == face.size,
		"then her own picture over the whole disc")
	# Every redressing keeps it: the frame's put the generic person back.
	BwTheme.set_dark(self, false)
	await _settle()
	_check(face.visible and face.pictured and button.icon == null, "light: still her face")
	await _shoot("picture_light")
	BwTheme.set_dark(self, true)
	await _settle()
	bar.refit()
	await _settle()
	_check(face.visible and face.pictured and button.icon == null, "dark and a refit: still her face")
	await _shoot("picture")
	if not _phone:
		_main.call("use_controls", &"simple")
		await _settle()
		_check(face.is_visible_in_tree() and face.pictured, "Simple: the same bar, the same face")
		await _shoot("picture_simple")
		_main.call("use_controls", &"full")
		await _settle()
		if bar.tabs != null:
			bar.tabs.new_wanted.emit()
			await _settle()
			bar.tabs.tab_picked.emit(0)
			await _settle()
			_check(face.is_visible_in_tree() and face.pictured and button.icon == null,
				"a new tab and back: the same face")
	# Welcome back draws the same person with the same component.
	var start: Control = _main.get("_studio_start")
	if start != null:
		var other: Control = start.call("_face_of", {"handle": "ada-builds", "name": "Ada", "picture": ADA_PICTURE}, "")
		_check(other is BwFace and (other as BwFace).letter == face.letter and (other as BwFace).tone == face.tone
			and (other as BwFace).address == face.address,
			"Welcome back's face of her is the same (one component)")
		other.free()
	if _phone:
		await _the_phone(face)
	# Signed out: the person again, nothing kept.
	_sign_out(account)
	await _settle()
	kept = ShellPrefs.value("account_face")
	_check(not face.visible and (_phone or button.icon != null) and kept is Dictionary and (kept as Dictionary).is_empty(),
		"signed out: the person again, and nothing kept of her")
	# Somebody else: never the first one's face.
	_sign_in(account, OTHER, "00000000-0000-4000-8000-00000a7a7a02")
	await _frames(2)
	_check(face.visible and not face.pictured and face.letter != "A", "somebody else signed in: never her face")
	panel.call("_tell_person", {"handle": "lia", "name": "Lia", "picture": LIA_PICTURE}, account.user_id)
	await _until(func() -> bool: return face.pictured)
	_check(face.letter == "L" and face.pictured and face.address.ends_with(LIA_PICTURE), "their own face once told")


## On a phone, the studio's top bar has no account (phone.png): More's
## Account row wears the face.
func _the_phone(face: BwFace) -> void:
	var phone: Node = _main.get("_phone")
	if not _check(phone != null, "a phone's layout (PhoneShell)"):
		return
	var more_button: Button = phone.call("controls_by_name").get("phone_more")
	more_button.pressed.emit()
	await _settle()
	var more: Node = phone.get("_more")
	# More's Account is a tile of its grid (phonemore, bd58e69a0), the face
	# in its column where the tile's picture was.
	var row: Node = more.find_child("tile_account", true, false)
	var on_row: BwFace = row.find_child("account_face", true, false) as BwFace if row != null else null
	_check(on_row != null and on_row.address == face.address and on_row.letter == face.letter,
		"More's Account wears the same face")
	await _until(func() -> bool: return on_row != null and on_row.pictured)
	await _frames(4)
	var shown: TextureRect = on_row.find_child("Picture", false, false) as TextureRect if on_row != null else null
	_check(shown != null and shown.texture != null and on_row.size.x > 0.0 and shown.size.x >= on_row.size.x - 0.5
		and shown.modulate.a > 0.99,
		"and its picture laid over the whole of it, drawn (%s over %s)" % [shown.size if shown != null else Vector2.ZERO,
			on_row.size if on_row != null else Vector2.ZERO])
	await _shoot("phone_more")
	more.call("close")
	await _settle()


func _sign_in(account: Account, email: String, id: String) -> void:
	account.email = email
	account.user_id = id
	account._access = "probe.avatar.token"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.over_13 = true
	account.state = Account.State.SIGNED_IN
	account.changed.emit()


func _sign_out(account: Account) -> void:
	account._forget("")
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()


# -- pictures and waits ------------------------------------------------------------

## The bar's right end (the phone's whole top), twice the size, as
## [param tag] in light or dark.
func _shoot(tag: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var size: Vector2 = root.get_visible_rect().size
	var scale: float = float(image.get_width()) / size.x
	var cut := Rect2i()
	if _phone:
		cut = Rect2i(0, 0, image.get_width(), roundi(64.0 * scale))
		if tag == "phone_more":
			var row: Control = (_main.get("_phone").get("_more") as Node).find_child("tile_account", true, false) as Control
			if row != null:
				var at: Rect2 = row.get_global_rect()
				cut = Rect2i(roundi((at.position.x - 8.0) * scale), roundi((at.position.y - 8.0) * scale),
					roundi((at.size.x + 16.0) * scale), roundi((at.size.y + 16.0) * scale))
	else:
		var bar: Control = _main.get("_bar")
		var at: Rect2 = bar.get_global_rect()
		var wide: float = 560.0
		cut = Rect2i(roundi((at.end.x - wide) * scale), roundi(at.position.y * scale), roundi(wide * scale),
			roundi(at.size.y * scale))
	cut = cut.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	var close: Image = image.get_region(cut)
	close.resize(close.get_width() * 2, close.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var name: String = "%s_%s_%s.png" % ["390" if _phone else str(roundi(size.x)), tag,
		"light" if not BwTheme.dark else "dark"]
	var path: String = ProjectSettings.globalize_path(_out.path_join(name))
	if close.save_png(path) == OK:
		print("    picture: %s" % path)
	image.save_png(ProjectSettings.globalize_path(_out.path_join("whole_" + name)))


## [param tag] pictured dark, then light, then dark again.
func _shoot_both(tag: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _shoot(tag)
	BwTheme.set_dark(self, false)
	await _settle()
	await _shoot(tag)
	BwTheme.set_dark(self, true)
	await _settle()


func _until(done: Callable, frames: int = 300) -> void:
	for _n: int in frames:
		if done.call():
			return
		await process_frame


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _finish() -> void:
	print("")
	print("avatar probe: %s" % ("the account wears the builder's face" if _failures == 0 else "%d FAIL" % _failures))
	if _main != null:
		_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
