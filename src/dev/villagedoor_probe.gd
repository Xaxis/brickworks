## The village's door shows the street before it asks (villagedoor, 12-26;
## docs/APP_UX16.md F3).
##
##   godot --path . --resolution 1280x800 --script src/dev/villagedoor_probe.gd -- --pictures=DIR
##   tools/probe.sh villagedoor_probe -- --pictures=@out
##   ... -- --street=FILE   the picture shown (a JPEG or PNG: api/_village.js villageTry's); one drawn here by default
##   PROBE_SIZE=1280x600 tools/probe.sh villagedoor_probe   a short window: the picture takes only the room
##                          the rest of the card leaves (none under 72), the whole card in the window
##
## Signed out, Put it in the village asked "Sign in to put your house in the
## Brickworks village" over an address field: no plot number, no street, no
## picture of the house, and the card behind it already said "Putting your
## house in the village…". 3 visits pressed it in 14 days and 1 house went in.
## Now Main.village_door asks the deployment to draw the street with the house
## on its next free plot and puts the door up with that picture over "Plot no.
## N is free: sign in to put your house there" (Account.ask_showing). Here,
## the sign-in screen as Main makes it, asked so:
##   (a) the picture is up over the title, as wide as the card's column and as
##       tall as it is drawn for that width (or as the window's room allows),
##       the whole card in the window, the title and the line under it the
##       act's own; the page is told its size (SignInGate.said);
##   (b) Not now: false, the picture let go, the screen down; the next act's
##       door (ask_for, no picture) shows none;
##   (c) signed in at the door (a code typed): the act goes on (true), and
##       the picture is let go;
##   (d) off the web a sign-in never takes the page away: nothing is kept to
##       take up again (Account.leaving, Account.taken_back).
## In a window, a picture of the screen at each of (a) and (b).
extends SceneTree

var _failures: int = 0
var _pictures: String = ""
var _street: String = ""


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--pictures="):
			_pictures = argument.trim_prefix("--pictures=")
		elif argument.begins_with("--street="):
			_street = argument.trim_prefix("--street=")
	_run()


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _shot(name: String) -> void:
	if _pictures.is_empty() or DisplayServer.get_name() == "headless":
		return
	for _n: int in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_pictures)
	var path: String = _pictures.path_join(name)
	root.get_texture().get_image().save_png(path)
	print("     picture: %s" % path)


## The sign-in screen's card (its Dialog face): where it stands on the window.
func _card_of(gate: SignInGate) -> Rect2:
	for panel: Node in gate.find_children("*", "PanelContainer", true, false):
		if (panel as PanelContainer).theme_type_variation == &"Dialog":
			return (panel as Control).get_global_rect()
	return Rect2()


## The street: the file asked for, else a stand-in of villageTry's size.
func _street_picture() -> Texture2D:
	if not _street.is_empty() and FileAccess.file_exists(_street):
		var texture: Texture2D = ModelLibrary.picture(FileAccess.get_file_as_bytes(_street))
		if texture != null:
			return texture
	var image := Image.create(960, 440, false, Image.FORMAT_RGB8)
	image.fill(Color(0.16, 0.45, 0.22))
	image.fill_rect(Rect2i(0, 0, 960, 150), Color(0.29, 0.30, 0.33))
	image.fill_rect(Rect2i(420, 200, 120, 90), Color(0.92, 0.92, 0.92))
	return ImageTexture.create_from_image(image)


func _run() -> void:
	await process_frame
	BwTheme.set_dark(self, true)
	var account := Account.new()
	account.keeps = false
	root.add_child(account)
	await process_frame
	var gate := SignInGate.new()
	gate.setup(account)
	root.add_child(gate)
	# As Main puts it up: the act's words, and its answer back.
	account.ask_wanted.connect(func(purpose: String, gives: String) -> void: gate.ask(purpose, gives))
	gate.dismissed.connect(func() -> void: account.answer(false))
	gate.let_in.connect(func() -> void: account.answer(true))
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	await process_frame
	var street: Texture2D = _street_picture()
	var title: String = "Plot no. 7 is free: sign in to put your house there"
	var gives: String = "It goes up beside everyone else's first house, with your name on it. Building needs no account."

	# (a) The street over the title.
	var answers: Array = []
	var asking: Callable = func() -> void:
		answers.append(await account.ask_showing("village", street, title, gives))
	asking.call()
	for _n: int in 6:
		await process_frame
	var said: Dictionary = gate.said()
	var shown: Array = said.get("picture", [])
	var frame: Control = gate.find_child("signin_picture", true, false) as Control
	var title_label: Label = null
	for label: Node in gate.find_children("*", "Label", true, false):
		if (label as Label).text == title:
			title_label = label
	var drawn: float = float(shown[0]) * street.get_height() / street.get_width() if shown.size() == 2 else 0.0
	var window: Rect2 = gate.get_viewport_rect()
	var most: float = minf(drawn, window.size.y * SignInGate.PICTURE_MOST_TALL)
	_check(gate.visible and shown.size() == 2 and float(shown[0]) > 300.0 and float(shown[1]) <= drawn + 1.5
		and (absf(float(shown[1]) - most) <= 1.5 or float(shown[1]) < most),
		"(a) the door is up with the street over its title, as tall as it is drawn for the card's width or the window allows (%s, drawn %.0f, at most %.0f)"
		% [shown, drawn, most])
	var card: Rect2 = _card_of(gate)
	_check(window.encloses(card), "...and the whole card is in the window (%s in %s)" % [card, window.size])
	_check(title_label != null and frame != null and frame.get_global_rect().end.y <= title_label.get_global_rect().position.y,
		"...above the title \"%s\"" % said.get("title", ""))
	_check(str(said.get("line", "")) == gives and account.asked_act == "village",
		"...the line under it the act's own (\"%s\"), the act named (%s)" % [said.get("line", ""), account.asked_act])
	await _shot("door_street_1280.png")

	# (b) Not now: false, the picture let go; the next door shows none.
	(gate.controls_by_name()["signin_not_now"] as BaseButton).pressed.emit()
	for _n: int in 4:
		await process_frame
	_check(answers == [false] and account.asked_picture == null and account.asked_act == "" and not gate.visible,
		"(b) Not now: the act told no (%s), the picture and the act let go, the screen down" % [answers])
	var plain: Array = []
	var plain_asking: Callable = func() -> void:
		plain.append(await account.ask_for("village"))
	plain_asking.call()
	for _n: int in 4:
		await process_frame
	_check(gate.visible and (gate.said().get("picture", []) as Array).is_empty()
		and str(gate.said().get("title", "")) == "Sign in to put your house in the Brickworks village",
		"...the next door, for an act that shows nothing, has no picture (\"%s\")" % gate.said().get("title", ""))
	await _shot("door_plain_1280.png")
	(gate.controls_by_name()["signin_not_now"] as BaseButton).pressed.emit()
	for _n: int in 4:
		await process_frame

	# (c) Signed in at the door: the act goes on, the picture let go.
	answers.clear()
	asking.call()
	for _n: int in 4:
		await process_frame
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	for _n: int in 6:
		await process_frame
	_check(answers == [true] and account.asked_picture == null and not gate.visible,
		"(c) signed in at the door: the act goes on (%s), the picture let go, the screen down" % [answers])

	# (d) Off the web nothing is kept for a sign-in that takes the page away.
	account.asked_act = "village"
	account.leaving()
	account.asked_act = ""
	_check(Account.taken_back() == "", "(d) off the web, a sign-in never takes the page away: nothing kept to take up")

	print("")
	print("villagedoor: %s" % ("all checks passed" if _failures == 0 else "%d check(s) FAILED" % _failures))
	quit(1 if _failures > 0 else 0)
