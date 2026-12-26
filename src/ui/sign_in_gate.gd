## The door to an account, asked for one act at a time.
##
## The studio is anybody's (trystudio, 2026-12-09): a stranger builds at
## once, signed out, and this comes up only when an act needs an account
## ([method Account.ask], the one door: Publish, Build together, a comment,
## Ask the builders, Talk, the connector, keeping models with the account,
## Account's own face pressed signed out), saying what for in its title and
## what the account gives under it ([member purpose], [member gives]), with
## Not now, which takes them back to what they were doing. Before, everyone
## signed in before anything could be used (2026-10-11), and 34 of 49
## studio visits left without putting a part down (growth1).
##
## Up, it lies over the whole window, the builder dimmed behind it, and
## takes every click and key until [Account] lets them in or they say Not
## now; then it goes, and the builder is as they left it.
##
## What it shows follows the account: "Signing you in…" while the
## deployment is still asked where to sign in, or just after a code, for
## the age question; the email-then-code form ([SignInForm]), with the
## reason when a session ended rather than being ended; and "cannot reach
## Brickworks" with Try again when there is nowhere to sign in. The steps of
## a sign-in just made come whether or not an act asked (the app's own
## screen, [member steps_owed]): a code typed on the site in another tab
## still meets the age question here.
##
## Then, once, the age question (2026-10-18, supabase/trust.sql): the month
## and year they were born, asked of everyone the same way, with nothing
## before the answer to say which answer opens what. Brickworks accounts are
## for 13 and over (2026-11-03): 13 or over, the deployment keeps only that
## ([method Account.answer_age]) and lets them in; under 13, it deletes the
## account just made, and the screen goes back to the way in, saying that
## accounts are for 13 and over and to ask a parent or guardian to sign in
## with their own email and build with them. It says so at once on this
## device from then on ([member Account.refused]), and a new account signed
## in here is not asked again. Not asked offline, nor by a deployment from
## before the question.
##
## Then, while the beta is open, a new account's welcome to it (betajoin,
## 2026-11-09): joining the beta is a step of signing up. Once, right after
## the code and the age question: what Brickworks is, that it is in beta,
## what a tester does and gets, and Join the beta testers or Not now, with
## nothing chosen for them. Join makes the account a tester at once and
## says so in place, with where things are now and Start building; Not now
## lets them in, and the deployment keeps either answer, so it is never
## asked again ([method Account.join_beta], [method Account.leave_beta]).
## The deployment says when it is due ([member Account.beta_welcome]).
##
## Not made at all when nobody is in front of the window: a probe, a
## headless run, or a command-line run that renders, exports or designs
## and quits (Main._gate_wanted). And never asked when the deployment has
## no accounts (a local server, somebody's own copy): there is nothing to
## sign in to.
##
## Over a shared model's viewer it is asked the same way, for the visitor's
## own account (makes, 2026-11-23): a visitor building a model with no
## account until the photo of their build, who presses Post, signs in here
## in place, the step player and the photo they chose as they left them.
class_name SignInGate
extends Control

## Asked for, the visitor signed in and let in: the act can go on.
signal let_in
## Not now: put away with nobody signed in.
signal dismissed

## What it is asked for, in its title ("Sign in to publish").
var purpose: String = "Sign in to Brickworks"
## What the account gives for it, or what signing in then does, the line
## under the title ("A link anyone can open, with your name on it"; a Build
## together link's TogetherLink.door_reason, invitepage); "" for none.
var gives: String = ""
## Asked for [member purpose], and not answered yet.
var asking: bool = false
## The app's own screen: the steps of a sign-in just made (the age question,
## the beta's welcome) come up whether or not an act asked, so a sign-in in
## another tab of the site still meets them here. Not the viewer's, whose
## account is the visitor's for one act.
var steps_owed: bool = false
var _put_off: LinkButton

## The card's width, before the window has its say.
const WIDE := 420.0

var account: Account

var _card: PanelContainer
var _form: SignInForm
var _ended: Label
## The line saying what an account is and where the models are kept.
var _keeps: Label
var _checking: Label
var _unreachable: VBoxContainer
var _retry: Button
var _shown_form: bool = false
var _title: Label
## Under the title, what the account gives for the act asked ([member gives]).
var _gives_line: Label
## Over the title, what the act asked shows (Account.asked_picture), in its
## well; hidden for an act that shows nothing.
var _picture_frame: Panel
var _picture: TextureRect
## The most of the window's height the picture takes, where the form, a
## phone's keyboard and Not now share the rest (a short window, a phone).
const PICTURE_MOST_TALL := 0.24
## The least the picture is shown at; with less room, none ([method _fit_picture]).
const PICTURE_LEAST_TALL := 72.0
## The column's gap between its rows, and the room kept above and below the
## card in the window.
const COLUMN_GAP := 12.0
const EDGE := 24.0
## Whether the door shows the act's picture now ([method _follow]), and
## whether the window leaves it too little room ([method _fit_picture]).
var _picture_wanted: bool = false
var _picture_short: bool = false
var _age: VBoxContainer
var _months: Array[Button] = []
var _year: LineEdit
var _age_go: Button
var _age_note: Label
## News once a week, asked beside the age question and unticked until they
## tick it (weekly, growth1's PLAN § 5); kept only once the answer lets them
## in ([method Account.choose_news]), never for an account it ends.
var _news: CheckBox
## Accounts are for 13 and over, said to a device told so, and that the
## account just made is gone, said just after.
var _refused: VBoxContainer
var _gone: Label
var _answering: bool = false
## The beta's welcome: its words and two choices, then the thank-you after
## Join, which stays until Start building.
var _beta_mark: Label
var _welcome: VBoxContainer
var _welcome_join: Button
var _welcome_later: Button
var _welcome_note: Label
var _thanks: VBoxContainer
var _thanks_go: Button
var _thanking: bool = false
var _welcome_busy: bool = false
var _welcome_shown: bool = false
## The rule over what an account is, which the welcome leaves out.
var _rule: HSeparator
## Up on the app's own screen for a sign-in's steps ([member steps_owed]),
## or for the news after them, until they are done or put away.
var _owed: bool = false

const MONTHS: PackedStringArray = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
	"Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
## The months' grid: six across at a desk, four on a phone ([method _fit]),
## where six finger-sized months stood the card past the screen's right edge.
var _month_grid: GridContainer


func setup(with_account: Account) -> void:
	account = with_account
	# Over the frame: Tab and F6 go into it, and Tab in its fields goes on to
	# the next control (FocusGuard). Every button here is in the keys' reach
	# (Access), so the way in needs no mouse.
	add_to_group(FocusGuard.OVER)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	# In the system's theme of the moment, light or dark, as every dialog is
	# (BwDialog): under the HUD's CanvasLayer nothing above it gave it one, so
	# it fell back to the dark default and stayed dark in light (polish6).
	theme = BwTheme.surface_theme()
	add_to_group(BwTheme.FOLLOWS)

	# The builder behind, dimmed: what they are signing in to, under the
	# dialogs' own scrim.
	var shade := Panel.new()
	shade.theme_type_variation = &"Scrim"
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	# A dialog's face (the theme's Dialog: its ground, line, corners, room and
	# shadow), never one drawn here.
	_card = PanelContainer.new()
	_card.theme_type_variation = &"Dialog"
	centre.add_child(_card)
	# The act's picture takes only the room the rest of the card leaves.
	_card.resized.connect(func() -> void: _fit_picture.call_deferred())

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_card.add_child(column)

	var mark := HBoxContainer.new()
	mark.add_theme_constant_override("separation", 8)
	column.add_child(mark)
	# The Brickworks mark, the app bar's cube (ModelBar.MARK), drawn at the
	# window's pixels as it enters the tree ([method _draw_logo]).
	_logo = TextureRect.new()
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = Vector2(LOGO_TALL, LOGO_TALL)
	_logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_child(_logo)
	var name_label := Label.new()
	name_label.text = "Brickworks"
	name_label.theme_type_variation = &"PanelTitle"
	mark.add_child(name_label)
	# The beta named beside the name, small, in the accent's ink: the
	# welcome's only label, not a banner.
	_beta_mark = Label.new()
	_beta_mark.text = "Open beta"
	_beta_mark.uppercase = true
	_beta_mark.add_theme_font_size_override("font_size", 11)
	_beta_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_beta_mark.visible = false
	mark.add_child(_beta_mark)

	# What the account is for, over the title, where the act shows it
	# (Account.ask_showing; villagedoor: the village's street with the
	# person's house on its next free plot). In a well, the picture's middle
	# kept where the room cuts it (the house is in its middle).
	_picture_frame = Panel.new()
	_picture_frame.name = "signin_picture"
	_picture_frame.theme_type_variation = &"Well"
	_picture_frame.clip_contents = true
	_picture_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture_frame.visible = false
	column.add_child(_picture_frame)
	_picture = TextureRect.new()
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture_frame.add_child(_picture)

	_title = Label.new()
	_title.text = purpose
	_title.theme_type_variation = &"DialogTitle"
	_title.add_theme_font_size_override("font_size", 20)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)

	_gives_line = _line("", 14, 0.95)
	_gives_line.name = "signin_gives"
	_gives_line.visible = false
	column.add_child(_gives_line)

	_ended = _line("", 12, 1.0)
	_ended.theme_type_variation = &"FieldError"
	column.add_child(_ended)

	_refused = VBoxContainer.new()
	_refused.add_theme_constant_override("separation", 8)
	_refused.add_child(_line("Brickworks accounts are for 13 and over. Ask a parent or guardian "
		+ "to sign in with their own email and build with you.", 14, 0.95))
	_gone = _line("The account is deleted, with your email address. The date was never kept.",
		12, 0.75)
	_refused.add_child(_gone)
	_refused.add_child(_line("A parent or guardian new to Brickworks makes their account on "
		+ "their own phone or computer first, then signs in here.", 12, 0.75))
	column.add_child(_refused)

	_checking = _line("Signing you in…", 14, 0.8)
	column.add_child(_checking)

	_form = SignInForm.new()
	_form.setup(account)
	column.add_child(_form)

	_unreachable = VBoxContainer.new()
	_unreachable.add_theme_constant_override("separation", 10)
	_unreachable.add_child(_line("Cannot reach Brickworks to sign in. Check "
		+ "your connection, then try again.", 13, 0.85))
	_retry = Button.new()
	_retry.text = "Try again"
	_retry.custom_minimum_size = Vector2(0, 36)
	_retry.focus_mode = Control.FOCUS_NONE
	_retry.pressed.connect(func() -> void: account.boot())
	_unreachable.add_child(_retry)
	column.add_child(_unreachable)

	_build_age(column)
	_build_welcome(column)

	_rule = HSeparator.new()
	column.add_child(_rule)
	# What an account is and is not, where it is asked for.
	_keeps = _line(keeps_words(), 11, 0.6)
	column.add_child(_keeps)
	_put_off = Look.link("Not now", 13)
	_put_off.tooltip_text = "Back, signed out: what you chose is kept"
	_put_off.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_put_off.custom_minimum_size = Vector2(0, 36)
	_put_off.visible = false
	_put_off.pressed.connect(func() -> void:
		asking = false
		_owed = false
		_follow()
		dismissed.emit())
	column.add_child(_put_off)

	_paint()
	account.changed.connect(_follow)
	_follow()


## Up for [member purpose], until the visitor is let in or says Not now:
## for [param what] with [param gave] under it when given (Account.ask).
func ask(what: String = "", gave: String = "") -> void:
	if not what.is_empty():
		purpose = what
		gives = gave
	asking = true
	_follow()
	# An address typed where the act was asked (Account.ask_for, Share's
	# "Email me when someone opens it"): its code sent now, the form on the
	# code, as its own Email me a code would have.
	if account != null and not account.asked_email.is_empty() and _form.visible:
		_form.send_to(account.asked_email)



## The age question, and what an answer under 13 means, said after it.
## Neutral: the same question for everyone, no hint before it of what
## either answer opens.
func _build_age(column: VBoxContainer) -> void:
	_age = VBoxContainer.new()
	_age.add_theme_constant_override("separation", 10)
	column.add_child(_age)
	_age.add_child(_line("When were you born?", 15, 0.95))
	var grid := GridContainer.new()
	grid.columns = 6
	_month_grid = grid
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_age.add_child(grid)
	var group := ButtonGroup.new()
	for at: int in MONTHS.size():
		var month := Button.new()
		month.text = MONTHS[at]
		month.toggle_mode = true
		month.button_group = group
		month.focus_mode = Control.FOCUS_NONE
		month.custom_minimum_size = Vector2(52, 34)
		month.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		month.add_theme_font_size_override("font_size", 13)
		grid.add_child(month)
		_months.append(month)
	_year = LineEdit.new()
	_year.placeholder_text = "Year"
	_year.max_length = 4
	_year.custom_minimum_size = Vector2(0, 36)
	_year.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_year.keep_editing_on_text_submit = true
	_year.text_submitted.connect(func(_t: String) -> void: _answer())
	_age.add_child(_year)
	_news = CheckBox.new()
	_news.text = "Tell me about challenges and new builds, once a week"
	_news.tooltip_text = "At most one email a week. Stop it from any of them, or in Settings."
	_news.button_pressed = false
	_news.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_news.focus_mode = Control.FOCUS_NONE
	_age.add_child(_news)
	_age_go = Button.new()
	_age_go.text = "Carry on"
	_age_go.custom_minimum_size = Vector2(0, 36)
	_age_go.focus_mode = Control.FOCUS_NONE
	_age_go.pressed.connect(_answer)
	_age.add_child(_age_go)
	_age_note = _line("", 12, 1.0)
	_age_note.theme_type_variation = &"FieldError"
	_age_note.visible = false
	_age.add_child(_age_note)
	_age.add_child(_line("Brickworks asks everyone this once. The date itself is not kept.",
		11, 0.6))


## The beta's welcome and the thank-you after Join.
func _build_welcome(column: VBoxContainer) -> void:
	_welcome = VBoxContainer.new()
	_welcome.add_theme_constant_override("separation", 10)
	# The welcome holds the keys itself, so Enter, Space or Escape choose
	# nothing: joining agrees to the beta's terms and its mail, and must be a
	# press of Join, or Tab to it (its focus drawn) then Enter. It held
	# Join's focus, undrawn, and one Enter made a tester (betaopen, 11-10).
	_welcome.focus_mode = Control.FOCUS_ALL
	column.add_child(_welcome)
	_welcome.add_child(_line("A CAD for LEGO® models: every LDraw part, joined where the real ones "
		+ "join.", 15, 0.95))
	_welcome.add_child(_line("It is in open beta: it works, and it gets better every week with what "
		+ "builders tell us.", 13, 0.8))
	_welcome.add_child(_aside("Testers try new features first and tell us what is wrong. The "
		+ "first 100 we pick get a month of Pro."))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_welcome.add_child(row)
	_welcome_join = Button.new()
	_welcome_join.text = "Join the beta testers"
	_welcome_join.theme_type_variation = &"DefaultButton"
	_welcome_join.custom_minimum_size = Vector2(0, 38)
	_welcome_join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_welcome_join.focus_mode = Control.FOCUS_ALL
	_welcome_join.pressed.connect(_join)
	row.add_child(_welcome_join)
	_welcome_later = Button.new()
	_welcome_later.text = "Not now"
	_welcome_later.custom_minimum_size = Vector2(0, 38)
	# Two to one, as the site's pair: Not now a real button, not its words
	# against the border; Join keeps its words whole in any language.
	_welcome_join.size_flags_stretch_ratio = 2.0
	_welcome_later.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_welcome_later.focus_mode = Control.FOCUS_ALL
	_welcome_later.pressed.connect(_not_now)
	row.add_child(_welcome_later)
	_welcome_note = _line("", 12, 1.0)
	_welcome_note.theme_type_variation = &"FieldError"
	_welcome_note.visible = false
	_welcome.add_child(_welcome_note)
	_welcome.add_child(_line("Joining agrees to the beta's terms and to emails about the beta. "
		+ "Leave any time in Account.", 11, 0.6))

	_thanks = VBoxContainer.new()
	_thanks.add_theme_constant_override("separation", 10)
	column.add_child(_thanks)
	_thanks.add_child(_line("Thank you. Report a bug whenever something is wrong, from wherever you "
		+ "are. What you send, and our answers, are kept with your account.", 14, 0.9))
	_thanks.add_child(_aside("For a month of Pro, tell us what you build on the beta's page: it "
		+ "takes a minute."))
	var about: LinkButton = Look.link("Tell us what you build", 12)
	about.uri = (Origin.here() if OS.has_feature("web") else Deployment.api_base()) + "/beta#about"
	_thanks.add_child(about)
	_thanks_go = Button.new()
	_thanks_go.text = "Start building"
	_thanks_go.theme_type_variation = &"DefaultButton"
	_thanks_go.custom_minimum_size = Vector2(0, 38)
	_thanks_go.focus_mode = Control.FOCUS_NONE
	_thanks_go.pressed.connect(func() -> void:
		_thanking = false
		_follow())
	_thanks.add_child(_thanks_go)


## A line set apart: the tester's part, on a faint panel with the accent
## down its left edge, in the theme's colours of the moment ([method _paint]).
func _aside(text: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var face := StyleBoxFlat.new()
	face.border_width_left = 3
	face.corner_radius_top_right = 4
	face.corner_radius_bottom_right = 4
	face.content_margin_left = 12
	face.content_margin_right = 10
	face.content_margin_top = 8
	face.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", face)
	panel.add_child(_line(text, 13, 0.92))
	_asides.append(face)
	_paint()
	return panel


## The Brickworks mark's height, units.
const LOGO_TALL := 18.0
var _logo: TextureRect
## The asides' faces ([method _aside]), painted with the theme.
var _asides: Array[StyleBoxFlat] = []


## Light or dark turned (BwTheme.set_dark calls the FOLLOWS group): the
## theme of the moment, and the few colours drawn here from its tokens.
func retheme() -> void:
	theme = BwTheme.surface_theme()
	_paint()


func _paint() -> void:
	var dark: bool = BwTheme.dark
	if _beta_mark != null:
		_beta_mark.add_theme_color_override("font_color", BwTokens.colour("accent_ink", dark))
	for face: StyleBoxFlat in _asides:
		face.bg_color = BwTokens.colour("panel_hi", dark)
		face.border_color = BwTokens.colour("accent", dark)


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE:
		_draw_logo.call_deferred()


## The mark drawn at the window's pixels (Icons.density), as the bar's is.
func _draw_logo() -> void:
	if _logo != null and is_inside_tree():
		_logo.texture = Icons.icon_for(ModelBar.MARK, LOGO_TALL, Icons.density(self))


func _join() -> void:
	if _welcome_busy:
		return
	_welcome_busy = true
	_welcome_join.disabled = true
	_welcome_later.disabled = true
	_welcome_note.visible = false
	var problem: String = await account.join_beta("app")
	_welcome_busy = false
	_welcome_join.disabled = false
	_welcome_later.disabled = false
	if not problem.is_empty():
		_welcome_note.text = problem
		_welcome_note.visible = true
		return
	_thanking = true
	_follow()


func _not_now() -> void:
	if _welcome_busy:
		return
	_welcome_busy = true
	_welcome_join.disabled = true
	_welcome_later.disabled = true
	var problem: String = await account.leave_beta()
	_welcome_busy = false
	_welcome_join.disabled = false
	_welcome_later.disabled = false
	if not problem.is_empty():
		# Not kept: let in all the same. The welcome comes again at the next
		# sign-in, which is the most it can do.
		account.beta_welcome = false
	_follow()


## Whether the age question was showing at the last _follow: the keys are
## put on it once, as it shows.
var _asked_shown: bool = false


## The month chosen, 1 to 12, or 0 for none.

func _month() -> int:
	for at: int in _months.size():
		if _months[at].button_pressed:
			return at + 1
	return 0


func _answer() -> void:
	if _answering:
		return
	var month: int = _month()
	var typed: String = _year.text.strip_edges()
	var this_year: int = int(Time.get_datetime_dict_from_system()["year"])
	if month == 0 or not typed.is_valid_int() or typed.length() != 4 \
			or int(typed) > this_year or int(typed) < this_year - 120:
		_age_note.text = "Choose the month, and type the year as four digits."
		_age_note.visible = true
		return
	_answering = true
	_age_go.disabled = true
	_age_note.visible = false
	var problem: String = await account.answer_age(month, int(typed))
	if problem.is_empty() and account.over_13 == true and _news.button_pressed and _news.visible:
		await account.choose_news(true)
	_answering = false
	_age_go.disabled = false
	if not problem.is_empty():
		_age_note.text = problem
		_age_note.visible = true
		return
	_follow()


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


## The form's controls and Try again, for the page to find.
func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	if _welcome.visible:
		return {"beta_join": _welcome_join, "beta_not_now": _welcome_later}
	if _thanks.visible:
		return {"beta_start": _thanks_go}
	if _put_off.visible:
		var asked_for: Dictionary = _form.controls_by_name() if _form.visible else {}
		if _age.visible:
			asked_for = {"age_year": _year, "age_go": _age_go, "age_news": _news}
			for at: int in _months.size():
				asked_for["age_month_%d" % (at + 1)] = _months[at]
		asked_for["signin_not_now"] = _put_off
		# Asked with nowhere to sign in, Try again is on the screen above Not
		# now: the page is told of it too. Since every way in is asked for
		# (trystudio), this branch is the main door's, and it left Try again
		# out, so a check could not press it.
		if _unreachable.visible:
			asked_for["signin_retry"] = _retry
		return asked_for
	if _age.visible:
		var asked: Dictionary = {"age_year": _year, "age_go": _age_go, "age_news": _news}
		for at: int in _months.size():
			asked["age_month_%d" % (at + 1)] = _months[at]
		return asked
	var named: Dictionary = _form.controls_by_name()
	named["signin_retry"] = _retry
	return named


## What the screen says now, its title and the line under it, for a check to
## read off the page (Main's window.brickworksAccount "door", invitepage).
func said() -> Dictionary:
	var pictured: bool = _picture_frame != null and _picture_frame.is_visible_in_tree() and _picture.texture != null
	return {"title": _title.text if _title != null else "",
		"line": _gives_line.text if _gives_line != null and _gives_line.visible else "",
		# The picture over the title, its size on the screen ([] for none).
		"picture": [roundi(_picture_frame.size.x), roundi(_picture_frame.size.y)] if pictured else []}


## What an account is and where the models are kept, true in every way
## they stand with it (CloudModels.standing): saved on this device and,
## signed in, with the account too (2026-10-23), so they open wherever the
## person signs in; not with it only on a deployment that keeps none. It
## said "not with your account" to somebody whose account had their model
## (walk239's A12). Claude only for a device that has the assistant
## (Settings, Assistant (AI)). What an account is the form says once, over
## the address (SignInForm): said here too, the screen said "your email
## address is your account" twice in three paragraphs (uxaudit5).
static func keeps_words() -> String:
	var where: String = "saved on this device, not with your account" \
		if CloudModels.standing == "none" \
		else "saved on this device and kept with your account, so they open wherever you sign in"
	return "Your models are %s%s" % [where,
		"; Claude runs on your own plan or API key." if ShellPrefs.assistant_shown() else "."]


func _line(text: String, size: int, alpha: float) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.modulate = Color(1, 1, 1, alpha)
	return label


func _fit() -> void:
	var room: Vector2 = get_viewport_rect().size
	if _month_grid != null:
		_month_grid.columns = 4 if Phone.on() else 6
	# In the layout for a finger, as wide in points as the desktop's card,
	# and the screen's width less a gutter each side at the most: in units
	# it was 227 points of a phone's 390, with its words grown to points
	# (TouchSizing).
	if Phone.on():
		_card.custom_minimum_size = Vector2(minf(Phone.px(get_viewport(), WIDE),
			room.x - Phone.px(get_viewport(), 2.0 * TouchSizing.GUTTER)), 0)
	else:
		_card.custom_minimum_size = Vector2(minf(WIDE, room.x - 24.0), 0)
	_fit_picture()


## The picture as wide as the card's column and as tall as it is drawn for
## that width, no more than PICTURE_MOST_TALL of the window, and only in the
## room the rest of the card leaves in the window (its middle kept, the sides
## cut): at 1280 x 720 the door with orangecheck's way in stood past the
## window's foot, Not now under it. Less room than PICTURE_LEAST_TALL, none:
## the title still says the plot. Measured from the card as it is laid out
## (its wrapped words' height is known only then), so it runs again as the
## card's size changes.
func _fit_picture() -> void:
	if _picture_frame == null:
		return
	if not _picture_wanted or _picture.texture == null:
		_picture_frame.visible = false
		return
	var face: StyleBox = _card.get_theme_stylebox("panel")
	var wide: float = maxf(_card.custom_minimum_size.x - (face.get_minimum_size().x if face != null else 0.0), 1.0)
	var size: Vector2 = _picture.texture.get_size()
	var room: float = get_viewport_rect().size.y
	var own: float = _picture_frame.custom_minimum_size.y + COLUMN_GAP if _picture_frame.visible else 0.0
	var rest: float = _card.size.y - own
	var tall: float = roundf(minf(wide * size.y / maxf(size.x, 1.0), minf(room * PICTURE_MOST_TALL, room - EDGE - rest)))
	_picture_short = tall < PICTURE_LEAST_TALL
	if not _picture_short and _picture_frame.custom_minimum_size.y != tall:
		_picture_frame.custom_minimum_size = Vector2(0, tall)
	if _picture_frame.visible == _picture_short:
		_picture_frame.visible = not _picture_short


func _follow() -> void:
	var state: int = account.state
	var signed_in: bool = state == Account.State.SIGNED_IN
	# A device told before is not asked: it waits while the new account goes.
	var asking_age: bool = signed_in and account.age_ask and not account.refused
	var waiting: bool = signed_in and (account.asking_who or (account.age_ask and account.refused)) \
		and not asking_age
	# The beta's welcome after the age question, and its thank-you.
	if not signed_in:
		_thanking = false
	var thanking: bool = signed_in and _thanking and not asking_age
	var welcoming: bool = signed_in and account.beta_welcome and not asking_age and not waiting \
		and not thanking
	var steps: bool = asking_age or waiting or welcoming or thanking
	var needed: bool = not account.lets_in() or steps
	# Asked for one act: up while asked and not yet let in, and the act goes
	# on the moment it is. The app's own screen also for the steps of a
	# sign-in made without an ask, and for the news that the account just
	# made is gone (accounts are for 13 and over) until Not now.
	var was: bool = visible
	var told: bool = account.refused and state == Account.State.SIGNED_OUT
	if steps_owed and steps and not asking:
		_owed = true
	if not steps and not (told and account.refused_now):
		_owed = false
	visible = (asking and needed) or (steps_owed and _owed)
	if asking and not needed and account.signed_in():
		asking = false
		if was:
			let_in.emit.call_deferred()
	_title.text = "One question first" if asking_age else (
		"Welcome to Brickworks" if welcoming else (
		"You are a beta tester" if thanking else (
		"Accounts are for 13 and over" if told else purpose)))
	_put_off.visible = not welcoming and not thanking and not asking_age and not waiting
	_gives_line.text = gives
	_gives_line.visible = not gives.is_empty() and state != Account.State.SIGNED_IN and not told
	# What the act shows, over its title while the door asks: gone with the
	# steps after the code, which are about the account, not the act.
	var shown: Texture2D = account.asked_picture if asking else null
	if _picture.texture != shown:
		_picture.texture = shown
	_beta_mark.visible = welcoming or thanking
	_welcome.visible = welcoming
	_thanks.visible = thanking
	_age.visible = asking_age
	# An orangecheck address takes no mail: no box to tick for it.
	_news.visible = not account.email.to_lower().ends_with("@oc.brickworks.diy")
	_refused.visible = told
	_gone.visible = account.refused_now
	_checking.visible = state == Account.State.CHECKING or waiting
	_form.visible = state == Account.State.SIGNED_OUT
	_unreachable.visible = state == Account.State.UNREACHABLE
	_keeps.text = keeps_words()
	_keeps.visible = not (welcoming or thanking)
	_rule.visible = _keeps.visible
	_ended.text = account.ended
	_ended.visible = state == Account.State.SIGNED_OUT and not account.ended.is_empty()
	# The act's picture, fitted to what the rest of the card leaves of the
	# window once it is laid out (the form's steps are not one height).
	_picture_wanted = shown != null and state != Account.State.SIGNED_IN and not told
	if not _picture_wanted:
		_picture_frame.visible = false
	_fit_picture.call_deferred()
	# The keys go to the screen as it shows, whatever had them under it: it is
	# drawn over every panel and dialog, so Tab and F6 are its (FocusGuard). A
	# step's keys were given as the step came, the screen hidden or not, so
	# the form's were given once at the start with nothing up, and a door put
	# up later over the first visit's Welcome left them in the Welcome (reds8).
	var form_up: bool = visible and _form.visible
	if form_up and not _shown_form:
		_shown_form = true
		# Not a phone's field, whose keyboard would come up over the sheet
		# unasked: there the keys only leave what lies under it (below).
		if not Phone.on():
			_form.focus_first.call_deferred()
	if not form_up:
		_shown_form = false
	# The keys on the question's first control, as they are on the form's
	# field, so the keyboard alone carries on (the focus not drawn till a
	# key moves it).
	var age_up: bool = visible and asking_age
	if age_up and not _asked_shown:
		_months[0].grab_focus.call_deferred(true)
	_asked_shown = age_up
	var welcome_up: bool = visible and welcoming
	if welcome_up and not _welcome_shown:
		_welcome.grab_focus.call_deferred(true)
	_welcome_shown = welcome_up
	if visible and thanking:
		_thanks_go.grab_focus.call_deferred(true)
	# Up with none of those (Signing you in…, nowhere to sign in), the keys
	# leave whatever lies under it.
	if visible and not was and (Phone.on() or not form_up) and not age_up and not welcome_up and not thanking:
		var held: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		if held != null and not is_ancestor_of(held):
			held.release_focus()


## Every click and key that reaches here while it is up stops here: they
## are the builder's, and a shortcut pressed on the sign-in screen would
## change a model nobody can see.
func _unhandled_input(event: InputEvent) -> void:
	if visible:
		get_viewport().set_input_as_handled()


func _unhandled_key_input(_event: InputEvent) -> void:
	if visible:
		get_viewport().set_input_as_handled()
