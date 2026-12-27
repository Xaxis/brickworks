## Signing in, in two steps and without a password.
##
## There is no password anywhere in this app. A password is a thing to
## choose badly, reuse, forget and then reset by email — which is the
## same email, one step later and less securely. So the email is the
## whole of it: ask for a code, type the code.
##
## One form, not two. There is no separate sign-up: a code sent to an
## address nobody has used before makes the account when it is redeemed,
## so there is nothing for a person to choose between.
##
## What is shown never says whether an address has an account. The
## server answers the same way either way, and so does this — otherwise
## a sign-in form becomes a way of asking who is a member.
##
## As the site's dialog has it (signinux, 2026-11-13, web/account.js), in
## the same words and order: the address and Email me a code, then "or",
## then Sign in with Google, with GitHub (signin3, 2026-11-24, where the
## deployment offers them) and with orangecheck, each button as tall and as
## wide as the others; and under them all, where the deployment makes one,
## the line that signing in also makes the person's orangecheck account. The code is typed one digit to a box ([CodeBoxes]), as many as
## the deployment says it has (eight), and the last digit signs in by
## itself; a wrong or expired code shakes the row, empties it and puts the
## keys back in the first box, where a limit or no connection keeps the
## digits for another try.
class_name SignInForm
extends VBoxContainer

enum Step { ADDRESS, CODE }

## orangecheck's tile, its orange check on its own ink square, the variant
## orangecheck draws for any ground (@orangecheck/mark 0.4.0, tools/web/
## vendor_orangecheck.sh), as the site's button has it (ocbutton,
## 2026-12-05): 20 units square, as Google's and GitHub's marks are.
const ORANGECHECK_MARK := "res://assets/ui/orangecheck-mark-tile.svg"
const MARK_TALL := 20.0
## Google's G in its colours, GitHub's mark in the button's white: each
## 20 units tall, as the site's buttons draw them, and each mark 10 units
## from its words (Google's own spacing), so the ways in read as one family.
const WAY_MARKS := {"google": "res://assets/ui/google-mark.svg", "github": "res://assets/ui/github-mark-white.svg"}
const WAY_MARK_TALL := 20.0
const MARK_GAP := 10
## Each mark stands 12 units in from its button's start, in one column down
## the ways in, and the words are centred as Email me a code's are: the
## site's stack draws them so too (ocbutton, 2026-12-05).
const MARK_INSET := 12.0

var account: Account

var _why: Label
var _email: LineEdit
var _code_row: CodeBoxes
var _send: Button
var _verify: Button
var _again: LinkButton
var _resend: LinkButton
var _note: Label
var _or: HBoxContainer
var _orangecheck: Button
var _orangecheck_why: Label
## Sign in with Google and with GitHub, by name.
var _ways: Dictionary = {}
## That signing in also makes the orangecheck account, with a link to what it is.
var _made: HBoxContainer
## What the orangecheck button started says, under it, and Cancel while the
## desktop waits on the browser.
var _oc_said: Label
var _oc_cancel: LinkButton
## Which press of the orangecheck button is the latest: an older one's
## wait, ended by a newer press, says nothing.
var _oc_try: int = 0
var _step: int = Step.ADDRESS
var _busy: bool = false

signal done


func setup(with_account: Account) -> void:
	account = with_account
	add_theme_constant_override("separation", 8)

	_why = Label.new()
	_why.add_theme_font_size_override("font_size", 13)
	_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_why.modulate = Color(1, 1, 1, 0.8)
	add_child(_why)

	_email = LineEdit.new()
	_email.placeholder_text = "you@example.com"
	# Said as what it asks for: its placeholder is an example, not a name.
	_email.accessibility_name = "Email"
	_email.custom_minimum_size = Vector2(0, 44)
	_email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	_email.keep_editing_on_text_submit = true
	_email.text_submitted.connect(func(_t: String) -> void: _ask())
	add_child(_email)

	# Each way in a 44 px button the form's width, as the site's are. Email
	# me a code is the step's one strong act, filled (PrimaryButton), the
	# other ways in outlined under the "or": outlined alike, it read as one
	# choice of four (uxaudit5). So is the code step's Sign in.
	_send = Button.new()
	_send.text = "Email me a code"
	_send.theme_type_variation = &"PrimaryButton"
	_send.custom_minimum_size = Vector2(0, 44)
	_reachable(_send)
	_send.pressed.connect(_ask)
	add_child(_send)

	_code_row = CodeBoxes.new()
	_code_row.filled.connect(func(_digits: String) -> void: _redeem())
	_code_row.submitted.connect(_redeem)
	add_child(_code_row)

	_verify = Button.new()
	_verify.text = "Sign in"
	_verify.theme_type_variation = &"PrimaryButton"
	_verify.custom_minimum_size = Vector2(0, 44)
	_verify.focus_mode = Control.FOCUS_NONE
	_verify.pressed.connect(_redeem)
	add_child(_verify)

	# Right under the button that caused it, so it reads as the answer.
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 12)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.visible = false
	add_child(_note)

	var links := HFlowContainer.new()
	links.add_theme_constant_override("h_separation", 16)
	add_child(links)
	_resend = Look.link("Send a new code", 12)
	_resend.pressed.connect(_ask)
	links.add_child(_resend)
	_again = Look.link("Use a different address", 12)
	_again.pressed.connect(func() -> void:
		_show(Step.ADDRESS)
		_email.grab_focus())
	links.add_child(_again)

	# Or: the second way in, apart from the first.
	_or = HBoxContainer.new()
	_or.add_theme_constant_override("separation", 10)
	for at: int in 3:
		if at == 1:
			var word := Label.new()
			word.text = "or"
			word.add_theme_font_size_override("font_size", 12)
			word.modulate = Color(1, 1, 1, 0.6)
			_or.add_child(word)
		else:
			var line := HSeparator.new()
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_or.add_child(line)
	add_child(_or)

	# Google and GitHub, as the deployment offers them (signin3): on the web
	# the site's own sign-in with each, which comes back to this address
	# signed in (web/profile.js); on the desktop, in the person's browser,
	# which hands a code back to this app (Account.sign_in_with_way).
	for name: String in ["google", "github"]:
		var way := Button.new()
		way.text = "Sign in with %s" % Account.WAY_NAMES[name]
		way.theme_type_variation = &"SecondaryButton"
		way.add_theme_constant_override("icon_max_width", roundi(WAY_MARK_TALL))
		way.add_theme_constant_override("h_separation", MARK_GAP)
		way.custom_minimum_size = Vector2(0, 44)
		_reachable(way)
		way.visible = false
		way.pressed.connect(_to_way.bind(name))
		add_child(way)
		_ways[name] = way

	# orangecheck too, as the deployment offers it (2026-10-23,
	# api/orangecheck.js). On the web its window cannot answer this page,
	# which keeps the isolation the engine's threads need, so the button
	# takes the person to the site's sign-in, which brings them back here
	# signed in (web/profile.js). On the desktop (2026-10-24) it opens in
	# the person's own browser, which hands a code back to this app
	# (Account.sign_in_with_orangecheck).
	_orangecheck = Button.new()
	_orangecheck.text = "Sign in with orangecheck"
	# The design system's secondary button, its faces and words the theme's
	# of the moment, light or dark (_inset_marks).
	_orangecheck.theme_type_variation = &"SecondaryButton"
	# orangecheck's tile before the words, and its 44 px target
	# (2026-10-24, the owner's step 4; the tile, ocbutton 2026-12-05).
	_orangecheck.add_theme_constant_override("icon_max_width", roundi(MARK_TALL))
	_orangecheck.add_theme_constant_override("h_separation", MARK_GAP)
	_orangecheck.custom_minimum_size = Vector2(0, 44)
	_reachable(_orangecheck)
	_orangecheck.pressed.connect(_to_orangecheck)
	add_child(_orangecheck)
	_oc_said = Label.new()
	_oc_said.add_theme_font_size_override("font_size", 12)
	_oc_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_oc_said.visible = false
	add_child(_oc_said)
	_oc_cancel = Look.link("Cancel", 12)
	_oc_cancel.visible = false
	_oc_cancel.pressed.connect(func() -> void: account.cancel_orangecheck())
	add_child(_oc_cancel)
	_orangecheck_why = Label.new()
	_orangecheck_why.text = ("A Bitcoin wallet, email, Google or GitHub. "
		+ "Brickworks gets an id for you, not your address.")
	_orangecheck_why.add_theme_font_size_override("font_size", 12)
	_orangecheck_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_orangecheck_why.modulate = Color(1, 1, 1, 0.75)
	add_child(_orangecheck_why)

	_made = HBoxContainer.new()
	_made.add_theme_constant_override("separation", 6)
	_made.visible = false
	var made_said := Label.new()
	made_said.text = "Signing in without orangecheck also makes your orangecheck account."
	made_said.add_theme_font_size_override("font_size", 12)
	made_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made_said.modulate = Color(1, 1, 1, 0.75)
	_made.add_child(made_said)
	var what := Look.link("What is that?", 12)
	what.pressed.connect(func() -> void: Outside.open_link(Deployment.api_base() + "/docs/account#orangecheck"))
	_made.add_child(what)
	add_child(_made)
	_draw_mark()

	_show(Step.ADDRESS)


func focus_first() -> void:
	# Shown again now the deployment has answered whether it offers
	# orangecheck to everybody, its mark drawn for the screen it is on.
	_draw_mark()
	if _step == Step.ADDRESS:
		_show_ways()
	if _step == Step.ADDRESS:
		_email.grab_focus()
	else:
		_code_row.focus_first(true)


## The form's own controls, for the page to find (Main._tell_page).
func controls_by_name() -> Dictionary:
	# signin_code is the first box: a flow clicks it and types the whole code.
	return {"signin_email": _email, "signin_send": _send,
		"signin_code": _code_row.first_box(), "signin_code_row": _code_row,
		"signin_go": _verify, "signin_orangecheck": _orangecheck, "signin_google": _ways["google"],
		"signin_github": _ways["github"], "signin_made": _made}


func _show(step: int) -> void:
	_step = step
	var asking: bool = step == Step.ADDRESS
	_email.visible = asking
	_send.visible = asking
	_code_row.visible = not asking
	_verify.visible = not asking
	_again.visible = not asking
	_resend.visible = not asking
	_show_ways()
	if not (asking and _orangecheck_offered()):
		_oc_said.visible = false
		_oc_cancel.visible = false
	# One short paragraph, said once on the screen (uxaudit5): the gate's
	# line at its foot is about the models alone (SignInGate.keeps_words).
	_why.text = ("Your email address is your account: we email you a code, and there is no password."
		if asking else
		"We sent a code to %s. It works once and expires in ten minutes; "
			% _email.text.strip_edges().to_lower()
		+ "if it is not there, look in spam.")
	if not asking:
		var address: String = _email.text.strip_edges().to_lower()
		_code_row.setup(account.code_digits if account != null else 8)
		_code_row.set_label("The code sent to %s" % address)
	_note.visible = false


## [param address] typed elsewhere (Account.asked_email: Share's "Email me
## when someone opens it"): put in the field and its code asked at once, as
## Email me a code does, so the form comes up on the code.
func send_to(address: String) -> void:
	_email.text = address.strip_edges()
	_ask()


func _ask() -> void:
	if _busy:
		return
	var address: String = _email.text.strip_edges()
	# Checked here as well as on the server, because a round trip to be
	# told the field is empty is a round trip nobody needed.
	if address.is_empty() or not address.contains("@") or not address.contains("."):
		_show(Step.ADDRESS)
		_say("Enter the email address to sign in with.", false)
		_email.grab_focus()
		return

	var again: bool = _step == Step.CODE
	_set_busy(true)
	if again:
		_say("Sending a new code…", true)
	var problem: String = await account.request_code(address)
	_set_busy(false)
	if not problem.is_empty():
		_say(problem, false)
		return
	# Moves on whether or not an account existed, because the answer is
	# the same either way and the person is now waiting for an email.
	_show(Step.CODE)
	if again:
		_say("Sent a new code. Use the newest one.", true)
	_code_row.focus_first()


func _redeem() -> void:
	if _busy or _step != Step.CODE:
		return
	var typed: String = _code_row.code()
	if not _code_row.is_full():
		# Nothing sent for a code with a box still empty.
		_say("Enter all %d digits of the code." % _code_row.count(), false)
		_code_row.focus_first(true)
		return

	_set_busy(true)
	var problem: String = await account.verify_code(_email.text.strip_edges(), typed)
	_set_busy(false)
	if problem.is_empty():
		_code_row.clear()
		_show(Step.ADDRESS)
		done.emit()
		return
	if problem == Account.WRONG_CODE:
		# Refused: shaken, emptied, the keys back in the first box.
		_code_row.clear()
		_code_row.shake()
		_code_row.focus_first()
	else:
		# A limit or no connection: the same digits, to try again.
		_code_row.focus_first(true)
	_say(problem, false)


## The other ways in, each as the deployment offers it, on the address step
## alone; "or" before them when there is one; and the line that signing in
## makes the orangecheck account, where it does.
func _show_ways() -> void:
	var asking: bool = _step == Step.ADDRESS
	var offered: bool = asking and _orangecheck_offered()
	_orangecheck.visible = offered
	var any: bool = offered
	for name: String in _ways:
		var shown: bool = asking and _way_offered(name)
		(_ways[name] as Button).visible = shown
		any = any or shown
	_or.visible = any
	_made.visible = asking and account != null and account.deployment != null and account.deployment.orangecheck_made
	# One quiet line under the ways in, never two (ocbutton): that signing
	# in makes the orangecheck account where it does, else what orangecheck is.
	_orangecheck_why.visible = offered and not _made.visible


## A way in Tab reaches and a click does not keep (FocusGuard.by_keyboard,
## as Access makes of every button), with the ring the app's own controls
## draw where the keys are (FocusGuard.ring), so each way in shows it alike.
func _reachable(button: Button) -> void:
	FocusGuard.by_keyboard(button)
	button.add_theme_stylebox_override("focus", FocusGuard.ring())


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_inset_marks()
		_ink_github()


## GitHub's mark is drawn white (github-mark-white.svg): in the words' own
## ink, so it is dark on a light button and white on a dark one, as the
## site's is (polish6: the form follows light and dark now). Set only when
## the ink is another: each override set is a theme change of the button's.
func _ink_github() -> void:
	var button: Button = _ways.get("github")
	if button == null:
		return
	var ink: Color = _role_item(button, &"font_color", false)
	for state: StringName in [&"icon_normal_color", &"icon_hover_color", &"icon_pressed_color",
			&"icon_focus_color", &"icon_hover_pressed_color"]:
		if not button.has_theme_color_override(state) or button.get_theme_color(state) != ink:
			button.add_theme_color_override(state, ink)


## The faces a way in wears, each inset ([method _inset_marks]).
const INSET_FACES: Array[StringName] = [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]


## Each way in with a mark, its mark [constant MARK_INSET] in from its start:
## the button's own faces, as the theme draws them here for its role (the
## design system's SecondaryButton, light or dark), with that much room
## before the mark (the engine's is 4 units, which left the mark against the
## edge). Again whenever the theme changes, from the faces the theme draws
## then: the inset copy made first was read back as the theme's own and kept,
## so a form made dark and turned light kept the dark faces under the light
## theme's near-black words (uxaudit7 #1: Sign in with orangecheck on a light
## phone).
## The theme's face is read through the form ([method _role_item]), never by
## taking the button's own off, and a face is put on only when it is another:
## each face taken off and put back was two theme changes of the button, each
## a resize, at every theme change the form heard. A phone's shell drawing
## the pictures by the point said hundreds in one frame, and each way in was
## resized 100 times in it (reds11: the settle guard ended docs_shots'
## phone picture of Share).
func _inset_marks() -> void:
	var marked: Array = _ways.values()
	if _orangecheck != null:
		marked.append(_orangecheck)
	for button: Button in marked:
		for state: StringName in INSET_FACES:
			var face: StyleBox = _role_item(button, state, true)
			if face == null:
				continue
			var inset := face.duplicate() as StyleBox
			inset.content_margin_left = MARK_INSET
			if not button.has_theme_stylebox_override(state) \
					or not _same_box(button.get_theme_stylebox(state), inset):
				button.add_theme_stylebox_override(state, inset)


## [param button]'s face [param item] ([param is_face]) or colour as the
## theme draws it for the button's role now, read through the form: not the
## button's own override (an inset face, the ink), and not the button's own
## reading, which is still the old theme's while the form hears a change (a
## change is told to the form before its buttons). The role's chain as the
## engine walks it: the role, the role it is a variation of, the engine's
## Button.
func _role_item(button: Button, item: StringName, is_face: bool) -> Variant:
	var type: StringName = button.theme_type_variation
	var bases: Theme = ThemeDB.get_default_theme()
	while type != &"" and not (has_theme_stylebox(item, type) if is_face else has_theme_color(item, type)):
		type = bases.get_type_variation_base(type)
	if type == &"":
		type = &"Button"
	return get_theme_stylebox(item, type) if is_face else get_theme_color(item, type)


## Whether [param a] and [param b] are the same face, field by field.
static func _same_box(a: StyleBox, b: StyleBox) -> bool:
	if a == null or b == null or a.get_class() != b.get_class():
		return false
	for property: Dictionary in b.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_STORAGE and a.get(property["name"]) != b.get(property["name"]):
			return false
	return true


## Whether this deployment signs people in with [param name].
func _way_offered(name: String) -> bool:
	return account != null and account.deployment != null and bool(account.deployment.ways_offered.get(name, false))


## Whether this tab is offered orangecheck: everybody, as the deployment
## says (web/account.js orangecheckOffer, api/_oc_config.js); and on the
## desktop, only where the deployment says where to open it.
func _orangecheck_offered() -> bool:
	return account != null and account.deployment != null and account.deployment.orangecheck_for_everyone \
		and (OS.has_feature("web") or not account.deployment.orangecheck_native.is_empty())


## The mark on the orangecheck button, drawn at the pixels it is shown at.
func _draw_mark() -> void:
	_orangecheck.icon = Icons.icon_for(ORANGECHECK_MARK, MARK_TALL, Icons.density(self))
	for name: String in _ways:
		(_ways[name] as Button).icon = Icons.icon_for(WAY_MARKS[name], WAY_MARK_TALL, Icons.density(self))


## To the site's sign-in, which comes back to this very address; on the
## desktop, orangecheck in the person's browser, waited on here. A second
## press starts again, for a browser tab closed by mistake.
##
## On the web each step says what is happening: here, that the site's
## sign-in is next; there (web/profile.js, with=orangecheck), that its button
## opens orangecheck's window and then the app again, signed in. A window
## opened from here could not answer this page, so it takes one press there.
func _to_orangecheck() -> void:
	_oc_try += 1
	var mine: int = _oc_try
	if OS.has_feature("web"):
		_oc_say("Taking you to brickworks.diy to sign in with orangecheck…", true)
		# Drawn before the page goes.
		await get_tree().process_frame
		await get_tree().process_frame
		# How a visit that began here came, kept for the tab, so the site's
		# sign-in tells the owner (Account.came); and what the door was up for,
		# taken up again once the page is back signed in (Account.leaving: the
		# village's house placed with no second press, villagedoor).
		Account.came()
		account.leaving()
		JavaScriptBridge.eval("location.assign('/profile?then=' "
			+ "+ encodeURIComponent(location.pathname + location.search) + '&with=orangecheck')", true)
		return
	_oc_say("Finish signing in with orangecheck in your browser.", true)
	_oc_cancel.visible = true
	var problem: String = await account.sign_in_with_orangecheck()
	if mine != _oc_try:
		return
	_oc_cancel.visible = false
	if problem == Account.SUPERSEDED:
		# Cancelled here, or signed in by email meanwhile.
		_oc_said.visible = false
		return
	if problem.is_empty():
		_oc_said.visible = false
		_show(Step.ADDRESS)
		done.emit()
		return
	_oc_say(problem, false)


## Sign in with Google or GitHub ([param name]): on the web, the site's own
## sign-in with it, back to this very address signed in; on the desktop, in
## the person's browser, waited on here, its words under orangecheck's
## button's place, as orangecheck's are. A second press starts again.
func _to_way(name: String) -> void:
	_oc_try += 1
	var mine: int = _oc_try
	var said: String = Account.WAY_NAMES[name]
	if OS.has_feature("web"):
		_oc_say("Taking you to %s to sign in…" % said, true)
		await get_tree().process_frame
		await get_tree().process_frame
		Account.came()
		account.leaving()
		# With the challenge of a verifier this page keeps, as the site's own
		# links have (web/account.js wayLink, the same bw_way_takes): the
		# session /profile takes on the way back opens only with it.
		JavaScriptBridge.eval(("(async () => {"
			+ " const b64 = (u) => btoa(String.fromCharCode(...u)).replace(/\\+/g, '-').replace(/\\//g, '_').replace(/=+$/, '');"
			+ " const v = b64(crypto.getRandomValues(new Uint8Array(32)));"
			+ " const c = b64(new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(v))));"
			+ " let kept = {}; try { kept = JSON.parse(localStorage.getItem('bw_way_takes') || '{}') || {}; } catch (_) {}"
			+ " kept[c] = { v: v, t: Date.now() }; localStorage.setItem('bw_way_takes', JSON.stringify(kept));"
			+ " location.assign('/auth/%s?' + new URLSearchParams({ then: location.pathname + location.search, take: c }));"
			+ " })()") % name, true)
		return
	_oc_say("Finish signing in with %s in your browser." % said, true)
	_oc_cancel.visible = true
	var problem: String = await account.sign_in_with_way(name)
	if mine != _oc_try:
		return
	_oc_cancel.visible = false
	if problem == Account.SUPERSEDED:
		_oc_said.visible = false
		return
	if problem.is_empty():
		_oc_said.visible = false
		_show(Step.ADDRESS)
		done.emit()
		return
	_oc_say(problem, false)


func _set_busy(busy: bool) -> void:
	_busy = busy
	# The button pressed busy with a ring before its words, which stay
	# (docs/APP_DESIGN_SYSTEM.md "Loading"); neither pressable meanwhile.
	BwSpinner.busy(_send, busy and _step == Step.ADDRESS)
	BwSpinner.busy(_verify, busy and _step == Step.CODE)
	_send.disabled = busy
	_verify.disabled = busy
	_email.editable = not busy
	_code_row.set_editable(not busy)
	_send.text = "Email me a code"
	_verify.text = "Sign in"
	if busy:
		_note.visible = false


func _say(text: String, quiet: bool) -> void:
	_note.text = text
	_note.visible = true
	_note.add_theme_color_override("font_color",
		Color(1, 1, 1, 0.75) if quiet else Color(1.0, 0.55, 0.45))


## The orangecheck button's own line, under it.
func _oc_say(text: String, quiet: bool) -> void:
	_oc_said.text = text
	_oc_said.visible = true
	_oc_said.add_theme_color_override("font_color",
		Color(1, 1, 1, 0.75) if quiet else Color(1.0, 0.55, 0.45))
