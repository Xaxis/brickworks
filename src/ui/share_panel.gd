## Share this model: File › Share…, and the toolbar's Share.
##
## Publishes the model that is open as the signed-in account and hands
## back a link, https://brickworks.diy/m/<id>, that anyone can open with no
## account: the model in 3D, its steps, its booklet and its parts list
## (the app in its read-only mode, ShareView). Also the snippet that puts
## the link's card in a blog or a forum. Publishing again updates the same
## link; Unpublish takes it down and the link then says so.
##
## Opens (2026-11-06, docs/APP_UX5.md playlink): for a model with motions of
## its own, the link opens still or playing one of them, over and over
## (?motion=open-the-gates, Motions.slug; ShareView). The link, Copy link and
## Open are that link; the embed's card is the same either way.
##
## What goes up: the model as LDraw (to_text, so the prints, stickers and
## parts made here travel inside it as they do in any export), its name,
## the name it is credited to only if the box is ticked, and a picture of
## it from where the view is looking, for the link's preview on other
## sites. The link is kept with the model (ModelStore.share_id), so the
## next Publish of the same model updates it.
##
## Publishing again makes the link's next version and keeps the one before
## (2026-10-18, api/share.js): What changed? says it in its owner's words,
## shown with the version on its page and in the viewer beside what the
## server works out changed from the two files, which the status line then
## says too ("Version 2: 2 parts added and 2 removed in step 3.").
##
## List it in the gallery, off unless ticked, also puts the model on
## brickworks.diy/gallery for anyone to find (2026-10-13); unticked and
## published again, it leaves the gallery and keeps its link. A model
## copied from somebody's link says so when it is published
## (ModelStore.remixed_from), and its page names the one it came from.
##
## And tested as it goes up (2026-10-18, Tested): built by the very steps
## the link carries, it stands at every step, no part of a step goes in the
## air or behind what is built, every part is made in its colour, nothing
## is loose. What the app found goes with it, and the server keeps it as
## this app's finding (api/_tested.js). Passed, the link is marked Tested
## for everybody; failed, the status line says which test and why, and only
## its owner is ever told.
##
## This week's quick build (2026-11-23, api/people.js ?op=prompt_of): a copy
## of a weekly prompt's template (ModelStore.remixed_from), listed in the
## gallery while the week is open, enters it unless its box under List it in
## the gallery is unticked, which sends prompt_out. Asked each time the panel
## opens, so a copy reopened days later enters as one just made does; the
## status line then says it was entered, or the server's words why not.
##
## The month's challenge (2026-11-23, challengestudio): while one is open and
## its rules pass on the model as the studio ticks them (ChallengeLine), Enter
## <title> under Publish, with the way it was built as the site's Enter asks
## (by hand, with the assistant; the app's own record of who laid its parts
## first). One press lists it in the gallery with its designer's name on it,
## publishes, and enters it (?op=enter): the status line says it is in and
## where, or the server's words why not. A rule it breaks is said under it
## with what to change, and Enter waits; Publish alone is one press as ever.
## A model in the challenge already says so, and publishing again keeps it in.
##
## And what the model's page and the gallery say about it (2026-10-13, the
## directory): a few lines about it, tags, its kind — guessed from the name
## and the tags (ModelKinds), for its owner to change — and a licence, CC
## BY unless they choose otherwise. With the big picture goes a small one
## for the gallery's cards, so a page of them is quick on a phone.
##
## And Share progress beside Publish (2026-11-23, buildlog; api/_wip.js): the
## same publish, marked work in progress, in one press. It lists the model
## and credits its designer, so their followers see each version in their
## feeds, and the model's one Show and tell thread in Talk gets a post a
## version (its picture, its note, what changed); the gallery keeps it out
## of Top, This week's pick and the challenges while it is being built.
## Publish then says Publish as finished: that version finishes it, said in
## the thread too, and from then it ranks as any model does.
##
## And Ask the builders (2026-11-23, askhelp; api/_asks.js): a question about
## the step open in the studio, posted to Talk's Help board in one press, with
## the parts picked. A model with no link, or changed since this panel last
## published it, is published first as Publish or Share progress would (a
## work in progress stays one, a finished model stays finished); the thread
## then shows the model in 3D at that step with those parts lit, and its
## answers on parts come back to the studio (PartPins, main.gd's watch).
##
## In Simple, the same panel with Simple's few controls (2026-11-29, sharesimple,
## docs/APP_UX12.md unit 5): the name, List it in the gallery, Publish, and once
## it has a link the link in words with Copy link, one tap. Every other control
## of Full's form is behind More options, the very same controls holding the
## same values, so a person who opens it and sets them publishes exactly what
## Full's form would; Full's own form is as it was. The box of Ask the builders
## starts empty in both, its step's question shown as its hint and sent as the
## question when nothing is typed, so a question typed anywhere in the box is
## kept whole; and the line above it follows the model as it is edited, a part
## painted named in its new colour.
##
## And Full's the same way (2026-12-05, sharefull, docs/APP_UX13.md unit 3):
## Full's form was about 18 controls, drawn over the menu bar and the toolbar.
## Now it shows the name, List it in the gallery, Publish, the link with Copy
## link, Enter for the month's challenge, Ask the builders and Close, eight at
## most; the rest of the form (who made it, about, tags, kind, licence, what
## changed, Share progress, how it was built for the challenge, the link's
## motion, the embed, Open and Unpublish) is behind More options, the same
## controls holding the same values. It stands under the toolbar
## (keep_under), and in the layout for a finger every row is a fingertip
## tall and every tick box one a finger can see, in Full as in Simple.
##
## Asked from here, a model that must be published first goes up without
## its steps worked out and tested (2026-12-05, sharefull): that work held
## the question "Asking…" for over a minute on a phone, under "Working out
## its steps for the link, and testing it". The link's viewer works its steps
## out as it opens, as it does for any link that carries none, and the next
## Publish carries them and tests it. The status line says "Asking in Talk…"
## from the press, and a question not asked says why in words.
##
## Beside Publish, the community guidelines (2026-10-18, web/guidelines.html):
## publishing means agreeing to them. And for an account that said it is
## under 13 (Account.over_13, supabase/trust.sql), List it in the gallery and
## Show who made it are off, with a line saying why; sharing by link is as
## it is for anyone. The server refuses both for such an account too.
class_name SharePanel
extends PanelContainer

## A question was asked in Talk (Ask the builders): [param said] is the
## server's answer, {thread, ask, path, url, every}.
signal asked(said: Dictionary)
## The height the panel wants has changed (Simple's few controls, or all of
## them): Main lays it out again at [method wanted_tall].
signal relaid

const WIDE := 490.0
## A question's first line is its thread's title: 3 to 120 characters.
const MOST_TITLE := 120
## The longest question Talk takes (a post's 4,000 characters): a longer one
## is refused with words, never cut where nobody sees it.
const MOST_QUESTION := 4000
## The parts a question may be about, as api/_asks.js takes them.
const MOST_ASKED := 12
const TALL := 780.0
## The size social sites show a link's picture at.
const CARD := Vector2i(1200, 630)
## Under the server's 600 KB, with room to spare.
const MOST_PNG := 560 * 1024
## The gallery's cards, four to three as every card is (docs/SOCIAL.md D3),
## at twice the size a phone shows one. Drawn at twice that and made
## smaller, for its edges.
const THUMB := Vector2i(480, 360)
## Under the server's 64 KB.
const MOST_THUMB := 60 * 1024
## As api/share.js keeps them.
const MOST_ABOUT := 1000
const MOST_NOTE := 280
## [id, name, what it lets others do], as api/_directory.js LICENCES.
const LICENCES: Array = [
	["cc-by-4.0", "CC BY 4.0",
		"Anyone may share it, change it and build on it, crediting you."],
	["cc-by-sa-4.0", "CC BY-SA 4.0",
		"As CC BY, and what others make from it is shared the same way."],
	["all-rights-reserved", "All rights reserved",
		"Others may look at it and build it for themselves, and ask you before sharing it."],
]

var account: Account
## Brings up signing in (Main: Account…), for Sign in… while signed out.
var sign_in: Callable = Callable()
## Sign in…, shown while nobody is: Share said "Sign in to Brickworks to
## share a model" and gave nothing to press (ux13's walk, left 5).
var _sign_in: Button
var store: ModelStore
var shared: SharedModels
## What moves in the model as it stands (main.gd: Playable's words, from the
## joints a drag uses), sent with it: its gallery card says them.
var moves_of: Callable = Callable()
## What the last publish sent of it.
var moves: PackedStringArray = PackedStringArray()
var picture: Picture
## The window's environment and its Sun, Fill and Rim (main's), for the card
## drawn as a photograph (CardPhoto).
var look: Environment
var rig_lights: Array[DirectionalLight3D] = []
var _card: CardPhoto
## The last card drawn as a photograph after a publish answered, for a check
## to read: {id, kind (traced or raster), ms (drawing it), code (the
## server's answer to op=card), answered_ms (how long after the publish's
## answer it was put)}; {} while none has been.
var card_put: Dictionary = {}
## The model's name as the bar has it.
var named: Callable = func() -> String: return "Model"

## idle, publishing, published, unpublishing, unpublished, failed.
var state: String = "idle"
var url: String = ""
var embed: String = ""
## The motion the link opens playing (Opens), "" for still.
var playing: String = ""

var _name: LineEdit
var _credit: CheckBox
var _author: LineEdit
## Under List it in the gallery: a listing with no name is on no profile.
var _unnamed: Label
var _about: TextEdit
var _tags: LineEdit
var _kind: OptionButton
## Whether the kind is the owner's choice, not the guess: then a new name
## does not change it.
var _kind_chosen: bool = false
## Whether the person pressed Show who made it for this model: then ticking
## List it in the gallery leaves it as they set it.
var _credit_chosen: bool = false
## Which model the words are about: its link and its name.
var _words_for: String = "-"
var _licence: OptionButton
var _licence_says: Label
var _list: CheckBox
## Whether its page says how it was made (supabase/made_with_shown.sql):
## off unless ticked, and only for a model made with the assistant or
## Brickify. Nothing on the site says so otherwise (the owner, 2026-11-23).
var _say_made: CheckBox
## This week's quick build the model is a copy of the template of
## (SharedModels.prompt_in), {} for none; its box, shown only then; and
## whether the person keeps it in (ticked unless they untick it), for the
## template it was asked for. And what the last publish's answer said of it.
var prompt: Dictionary = {}
var _prompt_box: CheckBox
var _prompt_in: bool = true
var _prompt_for: String = ""
var prompt_said: String = ""
## The month's challenge's line (Main._make_challenge_line), null until it
## is made: its challenge and its ticks are what Enter follows.
var challenge_line: Control = null:
	set(line):
		challenge_line = line
		if line != null and line.has_signal(&"ticked") and not line.is_connected(&"ticked", _follow_enter):
			line.connect(&"ticked", _follow_enter)
var _enter_row: HBoxContainer
var _enter: Button
var _way: OptionButton
var _enter_said: Label
## The way it is being entered while Enter's publish goes on, else "".
var entering: String = ""
## What the last Enter said, for a probe and the status line.
var enter_said: String = ""
## The model's entry in the challenge open now ({way, label}), {} for none,
## for the link it was asked of (?op=challenge_entry).
var entry: Dictionary = {}
var _entry_for: String = ""
## What changed, said by its owner: for a model that has a link already.
var _note_label: Label
var _note: LineEdit
## The version the link is at after the last publish, and what the server
## said changed in it.
var version: int = 0
var version_said: String = ""
## Said to an account under 13, under the box it cannot tick.
var _young: Label
var _guidelines: LinkButton
## What the last publish's tests found (Tested.check), and what the panel
## said of it to its owner.
var tested: Dictionary = {}
var tested_said: String = ""
var _status: Label
var _publish: Button
## Share progress: Publish, marked work in progress.
var _progress: Button
## Whether the link is work in progress, as the server last said it, and
## what Talk said of the last publish's post ({url} or {why}).
var wip: bool = false
var talk: Dictionary = {}
## What a question is about, from the studio (main.gd): {step, parts}, the
## step its timeline is on (0: the whole model) and the parts picked, each
## as a pin sends one ({part, colour, at, turn}) with its words ("the 2 × 4
## brick in red").
var ask_context: Callable = Callable()
## idle, asking, asked, failed.
var ask_state: String = "idle"
## The thread the last question opened: {thread, path, url}.
var asked_thread: Dictionary = {}
var ask_said: String = ""
## What was last asked about, for the box and a check.
var _asking: Dictionary = {}
var _ask_about: Label
var _question: LineEdit
var _ask: Button
## Open the thread, once asked: a link under the question's row, as the
## guidelines are a link (sharefull: a button there made Full's ninth).
var _ask_open: LinkButton
## The model as this panel last published it: its link and the world's
## revision then. A question about it as it still is needs no new version.
var _published_for: String = ""
var _published_revision: int = -1
## The model the panel's name, words and link were last shown for
## (ModelStore.model_now): -1 before it is first shown.
var _shown_for: int = -1
## The acts under way (Publish, Share progress, Enter, Ask in Talk, Take
## down), counted, for Enter and Ask in Talk publish inside themselves:
## while one is, the panel stays on the model it was pressed on, and the
## last to end shows the model open then (_begin_act, _end_act).
var _acts: int = 0
## What an act says when another model was opened before it could send:
## nothing was sent, said of the model it was pressed on, by name, for the
## panel then shows the other (ModelStore.ANOTHER_OPENED's words).
const NOT_PUBLISHED := "“%s” was not published: another model was opened."
const NOT_ENTERED := "“%s” was not entered: another model was opened."
const NOT_ASKED := "The question about “%s” was not asked: another model was opened."
const NOT_TAKEN_DOWN := "“%s” was not taken down: another model was opened."
## Published at its link (the second place), then another model opened
## before the entry or the question was sent.
const PUBLISHED_NOT_ENTERED := "“%s” was published at %s but not entered: another model was opened."
const PUBLISHED_NOT_ASKED := "“%s” was published at %s, but the question about it was not asked: another model was opened."
## Said after what an act did for the model it was pressed on, when another
## was opened before the server answered.
const ANOTHER_MEANWHILE := "Another model was opened meanwhile."
## The link whose state (published, work in progress) has been read.
var _checked_for: String = ""
var _link_box: VBoxContainer
var _link: LineEdit
var _opens_row: HBoxContainer
var _opens: OptionButton
var _copy_link: Button
var _copy_embed: Button
var _open_link: Button
var _unpublish: Button
var _done: Button

## Whether Simple's controls are in use (Main: its layer), asked as the panel
## opens and when the layer changes under it (follow_layer).
var simple: Callable = Callable()
## Laid out as Simple's: Full's other controls behind More options.
var _compact: bool = false
## More options opened, for the model it was opened on: kept while that model
## is shown, closed again for another.
var _more: bool = false
var _more_button: Button
var _intro: Label
var _scroll: ScrollContainer
## Round the whole column: still, as a plain box is, but where all of it is
## taller than a finger's screen leaves it (fit_to), when it scrolls as one,
## Close last. On a phone on its side Full's form, its acts and Ask the
## builders were 433 units of a screen 390 tall, and Close under it.
var _whole: ScrollContainer
## The height the screen leaves the panel: a finger's screen's (TouchSizing),
## or on a desktop the room under the toolbar (keep_under); 0 before either.
var _most: float = 0.0
## The link in words, in Simple's place of the field Full shows it in.
var _link_said: Label
## Full's controls alone: in Simple shown only once More options is open.
var _full_only: Array[Control] = []
## The rest of Full's form, behind Full's own More options (sharefull): who
## made it, what it is, the licence, what changed, Share progress, how it was
## built for the challenge, and the link's motion, embed, Open and Unpublish.
## Every one is in _full_only too: Simple shows fewer still.
var _more_only: Array[Control] = []
## How far it stands from the toolbar's foot and from the window's (keep_under).
const GAP := 12.0
## The publish of an ask, under way: it goes without its steps worked out
## and tested, which held a question for over a minute on a phone.
var _quick: bool = false
## What the panel's own logic wants of a control it shows and hides (a credit
## ticked, a challenge open, a link up), whether or not Simple hides it now:
## what is sent and what is said follow this, never what Simple shows.
var _wanted: Dictionary = {}
## The model's revision the line about the question was last said for: a part
## painted or moved while the panel is open is said as it is now.
var _asked_revision: int = -1
## When the line about a question was last said, in ms.
var _asked_at: int = -100000
## The line about a question follows the model no more often than this.
const FRESH_MS := 250
## The panel's face, its column and the form in it: in points in Simple, as
## Simple's other sheets are (_dress).
var _backing: StyleBoxFlat
var _column: VBoxContainer
var _form: VBoxContainer
## Full's row of Copy link, Copy embed code and Open.
var _copy_row: HBoxContainer
## Simple's Copy link: the link's one act, in the strong colour.
var _copy_simple: Button
## The points to the unit Simple's tick box was last drawn at.
var _ticks_at: float = 0.0
## Simple's More options' chevron, which way it opens.
const CHEVRON_DOWN := """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16">
<path d="M4 6 L8 10 L12 6" fill="none" stroke="#d4d9e2" stroke-width="1.8" stroke-linecap="round"
 stroke-linejoin="round"/></svg>"""
const CHEVRON_UP := """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16">
<path d="M4 10 L8 6 L12 10" fill="none" stroke="#d4d9e2" stroke-width="1.8" stroke-linecap="round"
 stroke-linejoin="round"/></svg>"""
const INTRO := "A link anyone can open, with no account: the model in 3D, its building steps, the booklet " \
	+ "and the parts list. It is a copy as it is now; publish again to update it."
const INTRO_SIMPLE := "A link anyone can open, with no account."


func setup() -> void:
	visible = false
	# A question is about the model it was typed for: another opened, or a
	# new one begun, starts the box afresh, never asking it about the other.
	store.loaded.connect(func(_title: String, _bricks: int) -> void: _question_afresh())
	store.begun.connect(func(_title: String) -> void: _question_afresh())
	# And the panel's name, words and link are the new model's, while it is
	# open: a Publish pressed next publishes that one as it is.
	store.loaded.connect(func(_title: String, _bricks: int) -> void: _follow_model())
	store.begun.connect(func(_title: String) -> void: _follow_model())
	var backing := StyleBoxFlat.new()
	# Opaque, as every sheet's body (devicewalk2).
	backing.bg_color = Color(0.10, 0.11, 0.13, 1.0)
	backing.border_color = Color(1, 1, 1, 0.14)
	backing.set_border_width_all(1)
	backing.set_corner_radius_all(6)
	backing.content_margin_left = 18
	backing.content_margin_right = 18
	backing.content_margin_top = 15
	backing.content_margin_bottom = 15
	add_theme_stylebox_override("panel", backing)
	_backing = backing

	_whole = ScrollContainer.new()
	_whole.name = "share_whole"
	_whole.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_whole.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_whole)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	# The whole room, as it had as the panel's own child.
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_whole.add_child(column)
	_column = column

	var title := Label.new()
	title.text = "Share this model"
	title.add_theme_font_size_override("font_size", 15)
	column.add_child(title)
	_intro = _line(INTRO, 12, 0.7)
	column.add_child(_intro)

	# What is said about it, in a scroll of its own: on a short window the
	# buttons below stay where they can be pressed.
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 7)
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(form)
	_form = form

	form.add_child(_line("Name", 12, 0.85))
	_name = LineEdit.new()
	_name.placeholder_text = "What is it called?"
	_name.max_length = 80
	_name.text_submitted.connect(func(_text: String) -> void: publish())
	_name.text_changed.connect(func(_text: String) -> void: _guess_kind())
	form.add_child(_name)

	_credit = CheckBox.new()
	_credit.text = "Show who made it"
	_credit.focus_mode = Control.FOCUS_NONE
	_credit.add_theme_font_size_override("font_size", 12)
	_credit.toggled.connect(func(on: bool) -> void:
		_show(_author, on)
		if on and _author.text.is_empty():
			_suggest_author()
		_follow_unnamed())
	_credit.pressed.connect(func() -> void: _credit_chosen = true)
	form.add_child(_credit)
	_author = LineEdit.new()
	_author.placeholder_text = "The name to credit"
	_author.max_length = 60
	form.add_child(_author)
	_show(_author, false)

	# Off unless ticked: a link is for whoever it is sent to, and the
	# gallery is for everybody. Under Show who made it, at the form's top:
	# the two say where it shows and with whose name. Under the licence it
	# lay below the scroll's foot on a phone, so a first build was published
	# as a link only (sitewalk3, 2026-11-26, at 390 x 844).
	_list = CheckBox.new()
	_list.text = "List it in the gallery"
	_list.tooltip_text = "Anyone can find it at brickworks.diy/gallery, not only people sent the link. " \
		+ "Untick it and publish again to take it out and keep the link."
	_list.focus_mode = Control.FOCUS_NONE
	_list.add_theme_font_size_override("font_size", 12)
	_list.toggled.connect(func(_on: bool) -> void:
		_follow_prompt()
		_follow_unnamed())
	# Ticked by the person, it ticks Show who made it too, with the profile's
	# name, as Enter and Share progress do: a model in the gallery with
	# nobody's name on it is on nobody's profile and in no follower's feed.
	# A new member's first build, listed from the studio, was on neither
	# (sitewalk3, 2026-11-26: "Nothing in the gallery yet" on their profile
	# minutes after). Only on a press (pressed, never toggled): a link's
	# listing read back from the server leaves its credit as it was. Never
	# over the person's own choice: unticked by them first, it stays so, and
	# it can be unticked after.
	_list.pressed.connect(func() -> void:
		if _list.button_pressed and not _credit.disabled and not _credit.button_pressed and not _credit_chosen:
			_credit.button_pressed = true)
	form.add_child(_list)
	# Listed with Show who made it unticked, it is in the gallery with no
	# name: on no profile and in no follower's feed, which nothing said
	# (feedself, 2026-11-26). Said under the two while it is so.
	_unnamed = _line("Listed without your name, it will not be on your profile or in your followers' feeds.", 11, 0.7)
	_unnamed.visible = false
	form.add_child(_unnamed)
	# Under it: an entry is a gallery model, so it is ticked only with it.
	_prompt_box = CheckBox.new()
	_prompt_box.tooltip_text = "Shown in the gallery, it enters this week's quick build"
	_prompt_box.focus_mode = Control.FOCUS_NONE
	_prompt_box.add_theme_font_size_override("font_size", 12)
	_prompt_box.toggled.connect(func(on: bool) -> void: _prompt_in = on)
	form.add_child(_prompt_box)
	_show(_prompt_box, false)
	# Off unless ticked: how it was made is the builder's to say. After the
	# quick build's box, which belongs to List it in the gallery.
	_say_made = CheckBox.new()
	_say_made.tooltip_text = "Its page and the gallery say so. Unticked, nothing on the site says how it was made."
	_say_made.focus_mode = Control.FOCUS_NONE
	_say_made.add_theme_font_size_override("font_size", 12)
	form.add_child(_say_made)
	_show(_say_made, false)
	_young = _line("The gallery and a name shown on a link are for people 13 and over. "
		+ "Anyone you send the link to can open it all the same.", 11, 0.7)
	_young.visible = false
	form.add_child(_young)

	var about_said: Label = _line("About it (shown on its page)", 12, 0.85)
	form.add_child(about_said)
	_about = TextEdit.new()
	_about.placeholder_text = "What it is, how it goes together, what you would change."
	_about.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_about.custom_minimum_size = Vector2(0, 66)
	_about.add_theme_font_size_override("font_size", 13)
	_about.text_changed.connect(func() -> void:
		# Kept to what the server keeps, as it is typed.
		if _about.text.length() > MOST_ABOUT:
			_about.text = _about.text.left(MOST_ABOUT)
			_about.set_caret_column(_about.get_line(_about.get_line_count() - 1).length())
			_about.set_caret_line(_about.get_line_count() - 1)
		_guess_kind())
	form.add_child(_about)

	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	form.add_child(pair)
	var tag_side := VBoxContainer.new()
	tag_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag_side.size_flags_stretch_ratio = 1.4
	pair.add_child(tag_side)
	tag_side.add_child(_line("Tags", 12, 0.85))
	_tags = LineEdit.new()
	_tags.placeholder_text = "castle, tower, wizard"
	_tags.max_length = 200
	_tags.tooltip_text = "Up to eight, between commas. Anyone can find it by them in the gallery."
	_tags.text_changed.connect(func(_text: String) -> void: _guess_kind())
	tag_side.add_child(_tags)
	var kind_side := VBoxContainer.new()
	kind_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair.add_child(kind_side)
	kind_side.add_child(_line("Kind", 12, 0.85))
	_kind = OptionButton.new()
	_kind.focus_mode = Control.FOCUS_NONE
	_kind.add_theme_font_size_override("font_size", 12)
	_kind.add_item("Not said")
	for kind: Array in ModelKinds.KINDS:
		_kind.add_item(str(kind[1]))
	_kind.tooltip_text = "What the gallery files it under. A guess from its name and tags: change it if it is wrong."
	_kind.item_selected.connect(func(_at: int) -> void: _kind_chosen = true)
	kind_side.add_child(_kind)

	var licence_said: Label = _line("Licence", 12, 0.85)
	form.add_child(licence_said)
	_licence = OptionButton.new()
	_licence.focus_mode = Control.FOCUS_NONE
	_licence.add_theme_font_size_override("font_size", 12)
	for licence: Array in LICENCES:
		_licence.add_item(str(licence[1]))
	_licence.item_selected.connect(func(_at: int) -> void: _say_licence())
	form.add_child(_licence)
	_licence_says = _line("", 11, 0.65)
	form.add_child(_licence_says)
	_say_licence()

	_note_label = _line("What changed? (shown with the new version)", 12, 0.85)
	form.add_child(_note_label)
	_note = LineEdit.new()
	_note.placeholder_text = "Fixed the roof; the door opens now"
	_note.max_length = MOST_NOTE
	_note.tooltip_text = "Publishing again keeps the version before. Anyone can see what you say here " \
		+ "beside what changed, part by part and step by step."
	_note.text_submitted.connect(func(_text: String) -> void: publish())
	form.add_child(_note)
	_show_note(false)

	# Publish, and beside it the same marked work in progress.
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 8)
	column.add_child(acts)
	_publish = Button.new()
	_publish.text = "Publish"
	_publish.custom_minimum_size = Vector2(0, 34)
	_publish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_publish.focus_mode = Control.FOCUS_NONE
	_publish.pressed.connect(func() -> void: publish(false))
	acts.add_child(_publish)
	_progress = Button.new()
	_progress.text = "Share progress"
	_progress.custom_minimum_size = Vector2(0, 34)
	_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress.focus_mode = Control.FOCUS_NONE
	_progress.tooltip_text = "Publish this version as work in progress: listed with your name, in your " \
		+ "followers' feeds and in its own Talk thread, kept out of Top and the challenges until you " \
		+ "publish it as finished."
	_progress.pressed.connect(func() -> void: publish(true))
	acts.add_child(_progress)
	# Enter the month's challenge: one press more than Publish, and only
	# while its rules pass on the model (_follow_enter).
	_enter_row = HBoxContainer.new()
	_enter_row.add_theme_constant_override("separation", 6)
	column.add_child(_enter_row)
	_show(_enter_row, false)
	_enter = Button.new()
	_enter.custom_minimum_size = Vector2(0, 34)
	_enter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enter.focus_mode = Control.FOCUS_NONE
	_enter.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_enter.clip_text = true
	_enter.tooltip_text = "Lists it in the gallery with your name on it, publishes it and enters it"
	_enter.pressed.connect(publish_and_enter)
	_enter_row.add_child(_enter)
	_way = OptionButton.new()
	_way.focus_mode = Control.FOCUS_NONE
	_way.add_theme_font_size_override("font_size", 12)
	_way.add_item("Built by hand")
	_way.set_item_metadata(0, "hand")
	_way.add_item("Built with the assistant")
	_way.set_item_metadata(1, "assistant")
	_way.tooltip_text = "How it was built: the challenge judges the two apart"
	_enter_row.add_child(_way)
	_enter_said = _line("", 11, 0.75)
	column.add_child(_enter_said)
	_show(_enter_said, false)
	_sign_in = Button.new()
	_sign_in.text = "Sign in"
	_sign_in.name = "share_sign_in"
	_sign_in.custom_minimum_size = Vector2(0, 34)
	_sign_in.focus_mode = Control.FOCUS_NONE
	_sign_in.tooltip_text = "Sign in or make an account with your email: a link needs one, a look at it does not"
	_sign_in.visible = false
	_sign_in.pressed.connect(func() -> void:
		if sign_in.is_valid():
			sign_in.call())
	column.add_child(_sign_in)
	# What publishing agrees to, where it is agreed to: just under Publish,
	# never under the questions' row (Ask the builders came between them,
	# 28a1fe332, and the line read as asking's: age, nightly 2026-11-24).
	# One line, never wrapped: a wrapping label in a row is given no width
	# and stands one letter to a line down the panel.
	var agree := HBoxContainer.new()
	agree.add_theme_constant_override("separation", 4)
	column.add_child(agree)
	var agree_words: Label = _line("Publishing means you agree to the", 11, 0.7)
	agree_words.autowrap_mode = TextServer.AUTOWRAP_OFF
	agree.add_child(agree_words)
	_guidelines = Look.link("guidelines", 11)
	_guidelines.tooltip_text = "What may be shared here, credit and licences, and what gets a model taken out"
	_guidelines.pressed.connect(func() -> void: Outside.open_link(guidelines_url()))
	agree.add_child(_guidelines)
	# Ask the builders: the open step, its question in Talk.
	var ask_head: Label = _line("Ask the builders", 13, 0.9)
	ask_head.autowrap_mode = TextServer.AUTOWRAP_OFF
	column.add_child(ask_head)
	_ask_about = _line("", 11, 0.7)
	column.add_child(_ask_about)
	var ask_row := HBoxContainer.new()
	ask_row.add_theme_constant_override("separation", 6)
	column.add_child(ask_row)
	_question = LineEdit.new()
	_question.placeholder_text = "What are you stuck on?"
	_question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_question.custom_minimum_size = Vector2(0, 34)
	_question.text_submitted.connect(func(_text: String) -> void: ask_builders())
	# Read from its start once let go: a box shows the end of what was typed,
	# and on a phone the question read "es the white 1 x 2 go at this step?"
	# all the while it was asked (APP_UX13).
	_question.focus_exited.connect(func() -> void: _question.caret_column = 0)
	ask_row.add_child(_question)
	_ask = Button.new()
	_ask.text = "Ask in Talk"
	_ask.custom_minimum_size = Vector2(0, 34)
	_ask.focus_mode = Control.FOCUS_NONE
	_ask.tooltip_text = "Post the question in Talk's Help, with the model in 3D at this step and the " \
		+ "parts you picked lit. Builders answer on the parts, and the answers light them here."
	_ask.pressed.connect(ask_builders)
	ask_row.add_child(_ask)
	_ask_open = Look.link("Open the thread", 12)
	_ask_open.tooltip_text = "Open the question's thread in Talk"
	column.add_child(_ask_open)
	_show(_ask_open, false)
	_ask_open.pressed.connect(func() -> void:
		if asked_thread.has("url"):
			Outside.open_link(str(asked_thread["url"])))

	_status = _line("", 12, 0.85)
	column.add_child(_status)

	_link_box = VBoxContainer.new()
	_link_box.add_theme_constant_override("separation", 6)
	_link_box.visible = false
	column.add_child(_link_box)
	_link = LineEdit.new()
	_link.editable = false
	_link.selecting_enabled = true
	_link_box.add_child(_link)
	# Simple's: the link in words, Copy link under it.
	_link_said = _line("", 13, 0.9)
	_link_said.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_link_said.visible = false
	_link_box.add_child(_link_said)
	# Simple's Copy link, under the link's words: a row across the sheet in
	# the strong colour, Full's own staying as it is in its row.
	_copy_simple = Button.new()
	_copy_simple.text = "Copy link"
	_copy_simple.tooltip_text = "Put the link on the clipboard"
	_copy_simple.focus_mode = Control.FOCUS_NONE
	_copy_simple.theme_type_variation = &"DefaultButton"
	_copy_simple.visible = false
	_copy_simple.pressed.connect(_copy_the_link)
	_link_box.add_child(_copy_simple)
	# Still, or playing one of the model's motions: a model with none has
	# no choice to make.
	_opens_row = HBoxContainer.new()
	_opens_row.add_theme_constant_override("separation", 6)
	_link_box.add_child(_opens_row)
	_show(_opens_row, false)
	# On one line: a wrapping label beside a filling choice is squeezed to a
	# letter a line, and the row grows five lines tall.
	var opens_said: Label = _line("Opens", 12, 0.85)
	opens_said.autowrap_mode = TextServer.AUTOWRAP_OFF
	opens_said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_opens_row.add_child(opens_said)
	_opens = OptionButton.new()
	_opens.focus_mode = Control.FOCUS_NONE
	_opens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opens.tooltip_text = "Open the link with one of the model's motions playing"
	_opens.item_selected.connect(func(index: int) -> void:
		playing = str(_opens.get_item_metadata(index))
		_say_link())
	_opens_row.add_child(_opens)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_link_box.add_child(row)
	_copy_row = row
	_copy_link = _small(row, "Copy link", "Put the link on the clipboard")
	# The act once there is a link (_dress): as wide and as large as Publish's
	# words, the embed and Open small beside it under More options.
	_copy_link.remove_theme_font_size_override("font_size")
	_copy_link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_copy_link.pressed.connect(_copy_the_link)
	_copy_embed = _small(row, "Copy embed code",
		"An iframe of the model's card, for a blog or a forum")
	_copy_embed.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(embed)
		_status.text = "The embed code is on the clipboard: paste it into the page's HTML.")
	_open_link = _small(row, "Open", "Open the link in the browser")
	_open_link.pressed.connect(func() -> void: Outside.open_link(link()))
	_unpublish = Button.new()
	_unpublish.text = "Unpublish"
	_unpublish.focus_mode = Control.FOCUS_NONE
	_unpublish.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_unpublish.tooltip_text = "Take the model down. The link then says it is no longer shared."
	_unpublish.pressed.connect(unpublish)
	_link_box.add_child(_unpublish)

	# Simple's: the rest of Full's form, the same controls, one tap away; a
	# quiet row across the sheet, its chevron saying which way it opens.
	_more_button = Button.new()
	_more_button.name = "share_more"
	_more_button.text = "More options"
	_more_button.tooltip_text = "Who made it, what it is, tags, licence, work in progress, " \
		+ "the challenge and Ask the builders"
	_more_button.focus_mode = Control.FOCUS_NONE
	_more_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_more_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more_button.add_theme_font_size_override("font_size", 14)
	_more_button.visible = false
	_more_button.pressed.connect(func() -> void: show_more(not _more))
	column.add_child(_more_button)

	_done = Button.new()
	# Close, as every window and panel of the app closes (Look.CLOSE).
	_done.text = "Close"
	_done.custom_minimum_size = Vector2(0, 32)
	_done.focus_mode = Control.FOCUS_NONE
	_done.pressed.connect(func() -> void: visible = false)
	column.add_child(_done)
	# What Publish said and the link it made, under Publish, Enter and what
	# publishing agrees to (sharefull): below Ask the builders, a phone's link
	# and its Copy link sat under the question's box, read as the question's.
	column.move_child(_status, agree.get_index() + 1)
	column.move_child(_link_box, _status.get_index() + 1)

	# Full's alone, behind Simple's More options.
	_full_only = [_credit, _author, _prompt_box, _say_made, about_said, _about, pair, licence_said, _licence,
		_licence_says, _note_label, _note, _progress, _enter_row, _enter_said, ask_head, _ask_about, ask_row,
		_ask_open, _link, _opens_row, _copy_embed, _open_link, _unpublish]
	# Full's few (sharefull): the name, List it in the gallery (and this week's
	# quick build under it, which never shows with Enter), Publish, the link
	# and Copy link, Enter, Ask the builders and Close. The rest is here.
	_more_only = [_credit, _author, _say_made, about_said, _about, pair, licence_said, _licence, _licence_says,
		_note_label, _note, _progress, _way, _opens_row, _copy_embed, _open_link, _unpublish]
	# The few controls' height follows what they show (a link come, a status
	# said). The whole form's scrolls are decided again as what it holds
	# grows: decided when it opened, the link's rows that Publish brings made
	# it taller than an iPhone SE, all of it fixed, its Close under the
	# screen (devicewalk2).
	column.minimum_size_changed.connect(func() -> void:
		if not _more:
			relaid.emit()
		else:
			_set_scrolls.call_deferred(true))
	# The line about a question follows the model while the panel is open.
	visibility_changed.connect(func() -> void: set_process(visible))
	set_process(false)


## The community guidelines, on the site this app talks to.
static func guidelines_url() -> String:
	return Deployment.api_base() + "/guidelines"


## Whether the account said it is under 13: then nothing it shares is
## listed or credited (the server refuses both too).
func _kept_private() -> bool:
	return account != null and account.over_13 is bool and account.over_13 == false


## The boxes an account under 13 cannot tick, off, and why.
func _follow_age() -> void:
	var young: bool = _kept_private()
	_young.visible = young
	if young:
		_list.button_pressed = false
		_list.disabled = true
		_credit.button_pressed = false
		_credit.disabled = true
	else:
		_credit.disabled = false
	# Work in progress is shared in the gallery and in Talk, by name.
	_progress.disabled = young or _list.disabled or state in ["publishing", "unpublishing"]
	_progress.tooltip_text = ("Work in progress is shared in the gallery and Talk, which are for people 13 and over."
		if young else "Brickworks took it out of the gallery, so it cannot be shared there." if _list.disabled
		else "Publish this version as work in progress: listed with your name, in your followers' feeds and "
			+ "in its own Talk thread, kept out of Top and the challenges until you publish it as finished.")
	_follow_prompt()
	_follow_unnamed()


## The line under List it in the gallery: shown while it is ticked and
## Show who made it is not.
func _follow_unnamed() -> void:
	if _unnamed == null or _list == null or _credit == null:
		return
	_unnamed.visible = _list.button_pressed and not _list.disabled and not _credit.button_pressed


## The quick build's box as the gallery's stands: shown for a copy of an
## open prompt's template, ticked as the person left it while the model is
## listed, and unticked and greyed while it is not, for it cannot enter.
func _follow_prompt() -> void:
	if _prompt_box == null:
		return
	_show(_prompt_box, not prompt.is_empty())
	if prompt.is_empty():
		return
	_prompt_box.text = "Enters this week's quick build: %s" % prompt["title"]
	var listed: bool = _list.button_pressed and not _list.disabled
	_prompt_box.disabled = not listed
	_prompt_box.set_pressed_no_signal(listed and _prompt_in)
	_follow_enter()


## This week's quick build, for the model the copy was made from: what was
## known of it shown at once (Main asked as the copy opened), then as the
## server says it now. Nothing shown for a model copied from no link, nor
## when nothing answers.
func _ask_prompt() -> void:
	var template: String = store.remixed_from
	if template != _prompt_for:
		_prompt_for = template
		_prompt_in = true
	prompt = store.prompt_now()
	_follow_prompt()
	if template.is_empty() or shared == null:
		return
	var got: Dictionary = await shared.prompt_of(template)
	if store.remixed_from != template:
		return
	store.prompt = got
	prompt = got
	if not prompt.is_empty():
		Language.keep_name(str(prompt["title"]))
	_follow_prompt()


## What the status line adds of a publish's answer about the quick build
## ([param said], api/share.js "prompt"): that it was entered, and where
## every entry is; or the server's words why it was not; or nothing.
static func entry_words(said: Variant) -> String:
	if not said is Dictionary:
		return ""
	var entry: Dictionary = said
	var title: String = str(entry["title"]) if entry.get("title") is String else ""
	if entry.get("entered") == true and not title.is_empty():
		var page: String = str(entry["page"]) if entry.get("page") is String else ""
		if not page.begins_with("https://"):
			return "Entered in this week's quick build: %s." % title
		return "Entered in this week's quick build: %s. Every entry is at %s." % [title,
			page.trim_prefix("https://")]
	if entry.get("entered") == false and entry.get("said") is String:
		return str(entry["said"]).strip_edges()
	return ""


func _line(text: String, size: int, alpha: float) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.modulate = Color(1, 1, 1, alpha)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _small(row: Container, words: String, tip: String) -> Button:
	var button := Button.new()
	button.text = words
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	row.add_child(button)
	return button


## [param control] shown when [param yes], as the panel's own logic wants it;
## one put away behind More options is shown only once it is open.
func _show(control: Control, yes: bool) -> void:
	_wanted[control] = yes
	control.visible = yes and not _put_away(control)


## Whether [param control] is behind More options as the panel is laid out
## now: in Simple the whole of Full's form, in Full the rest of it.
func _put_away(control: Control) -> bool:
	if _more:
		return false
	return _full_only.has(control) if _compact else _more_only.has(control)


## Whether the panel's own logic shows [param control]: what is sent and said
## follows this, whatever Simple hides.
func _wants(control: Control) -> bool:
	return bool(_wanted.get(control, true))


## More options opened ([param yes]) or shut, as its button does: pressed,
## or by an act that wants a field behind it (Enter, Share progress: the name
## to credit), the field then where it can be typed into.
func show_more(yes: bool = true) -> void:
	if _more == yes:
		return
	_more = yes
	_lay_out()


## Whether every control of Full's form is shown: once More options is open,
## in Full as in Simple.
func _all_shown() -> bool:
	return _more


## Simple's controls or Full's as the layer in use is, asked as the panel
## opens and when the layer changes under it (Main.use_controls).
func follow_layer() -> void:
	var now: bool = simple.is_valid() and bool(simple.call())
	if now == _compact:
		return
	_compact = now
	# Into the other's few controls, whatever was open in the one before.
	_more = false
	_lay_out()


## Laid out as Simple's few controls, Full's few, or the whole form behind
## either's More options: the same controls, each shown as its logic wants
## it, those put away hidden until More options is open (_put_away).
func _lay_out() -> void:
	if _done == null:
		return
	for control: Control in _full_only + _more_only:
		control.visible = _wants(control) and not _put_away(control)
	var simple_few: bool = _compact and not _more
	_intro.text = INTRO_SIMPLE if simple_few else INTRO
	_link_said.visible = simple_few
	_say_link()
	_more_button.visible = true
	_more_button.text = "Fewer options" if _more else "More options"
	_more_button.tooltip_text = ("Who made it, what it is, tags, licence, work in progress, "
		+ "the challenge and Ask the builders") if _compact else ("Who made it, what it is, tags, licence, "
		+ "what changed, work in progress, how it was built, and the link's embed, Open and Unpublish")
	# Simple's own Copy link, Full's in its row with the rest of the link's.
	_copy_simple.visible = _compact
	_copy_link.visible = not _compact
	_copy_row.visible = not simple_few
	_said_or_not()
	_dress()
	_set_scrolls()
	relaid.emit()


## The room a finger's screen leaves it (TouchSizing._lay_panel), in the
## window's units: where Full's form, with what is round it and the room of
## three rows for the form, is taller, all of it scrolls as one.
func fit_to(most: float) -> void:
	_most = most
	if _done != null:
		_set_scrolls()


## What scrolls: the whole form alone in a room that has it, as on a desktop,
## the acts and Close under it where they can be pressed; all of it as one
## in a room too short for that; the few fields none, unless a finger's room
## is shorter than they are (a phone on its side), when they scroll as one.
func _set_scrolls(grown: bool = false) -> void:
	var was_whole: bool = _whole.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
	var all: bool = _all_shown()
	var k: float = Phone.per_point(get_viewport()) if is_inside_tree() else 1.0
	var around: float = _column.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y \
		+ _backing.get_minimum_size().y
	# The form's own scroll wants room for a few rows: under a desktop's
	# toolbar More options' form was left five rows' scroll, its fields
	# hidden in a slot (sharefull), so there it scrolls as one under six.
	var rows: float = 3.0 if _for_a_finger() else 6.0
	var needs: float = around + rows * k * Phone.TARGET if all \
		else _column.get_combined_minimum_size().y + _backing.get_minimum_size().y
	var short: bool = _most > 0.0 and needs > _most
	# The few fields need no scroll of their own: they are as tall as they
	# are, and the panel is no taller than them (wanted_tall).
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if all and not short \
		else ScrollContainer.SCROLL_MODE_DISABLED
	# Packed from the top, Close under the rest: on a phone's whole screen
	# the few fields are not pushed apart.
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL if all else Control.SIZE_FILL
	_whole.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if short \
		else ScrollContainer.SCROLL_MODE_DISABLED
	# Grown into scrolling as one while open (Publish's link rows on a small
	# phone): from its top, the form unfolded and pushed the link and the
	# row just pressed below the screen. What came is kept in view.
	if grown and short and not was_whole and is_visible_in_tree():
		_keep_acts_in_view()


func _keep_acts_in_view() -> void:
	await get_tree().process_frame
	if is_visible_in_tree() and _whole.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		_whole.ensure_control_visible(_link_box if _link_box.visible else _publish)


## Simple's sheet in points, as Simple's other sheets are (SimpleMore), and
## Full's too in the layout for a finger (sharefull: its tick boxes were a few
## points wide on a phone): its margins, every row a fingertip tall, a tick
## box a finger can see. In either, More options a quiet row across it, and
## one act in the strong colour: Publish until there is a link, Copy link
## once there is. Full's on a desktop keeps a desktop's rows. Its fonts are
## left to TouchSizing, which sizes them as the panel shows.
func _dress() -> void:
	var k: float = Phone.per_point(get_viewport()) if is_inside_tree() else 1.0
	var sized: bool = _sized()
	_backing.content_margin_left = k * 18.0 if sized else 18.0
	_backing.content_margin_right = k * 18.0 if sized else 18.0
	_backing.content_margin_top = k * 16.0 if sized else 15.0
	_backing.content_margin_bottom = k * 16.0 if sized else 15.0
	_column.add_theme_constant_override("separation", ceili(k * 8.0) if sized else 9)
	_form.add_theme_constant_override("separation", ceili(k * 8.0) if sized else 7)
	for row: Control in [_name, _publish, _done, _question, _ask, _enter, _link, _copy_link]:
		_tall_in_simple(row, k * Phone.TARGET)
	var linked: bool = _link_box.visible and not _copy_link.disabled
	_publish.theme_type_variation = &"DefaultButton" if not linked else &""
	_copy_link.theme_type_variation = &"DefaultButton" if linked else &""
	_copy_simple.custom_minimum_size.y = k * Phone.TARGET
	var row_tall: float = k * Phone.TARGET if sized else 32.0
	_more_button.custom_minimum_size.y = row_tall
	_more_button.icon = _drawn(CHEVRON_UP if _more else CHEVRON_DOWN, k * 16.0 if sized else 14.0)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var face := StyleBoxFlat.new()
		face.bg_color = Color(1, 1, 1, 0.09 if state.begins_with("hover") else 0.13 if state == "pressed" else 0.05)
		var r: float = k if sized else 0.75
		face.set_corner_radius_all(ceili(r * 12.0))
		face.content_margin_left = r * 14.0
		face.content_margin_right = r * 12.0
		_more_button.add_theme_stylebox_override(state, face)
	# Its tick boxes, More options' too: 22 points, in a row 44 tall, words
	# 10 points from them.
	var ticks: Array[StringName] = [&"checked", &"unchecked", &"checked_disabled", &"unchecked_disabled"]
	var boxes: Array[CheckBox] = [_list, _credit, _prompt_box, _say_made]
	if not sized:
		for box: CheckBox in boxes:
			for item: StringName in ticks:
				box.remove_theme_icon_override(item)
			box.remove_theme_constant_override("h_separation")
			_tall_in_simple(box, 0.0)
		_ticks_at = 0.0
	elif not is_equal_approx(_ticks_at, k):
		_ticks_at = k
		var drawn: Dictionary = {}
		for item: StringName in ticks:
			drawn[item] = _drawn(Look.CHECKED if item.begins_with("checked") else Look.UNCHECKED, k * 22.0,
				item.ends_with("disabled"))
		for box: CheckBox in boxes:
			for item: StringName in ticks:
				box.add_theme_icon_override(item, drawn[item])
			box.add_theme_constant_override("h_separation", ceili(k * 10.0))
			_tall_in_simple(box, k * Phone.TARGET)
	update_minimum_size()


## Whether it is laid out in points, a row a fingertip tall: Simple's always,
## Full's in the layout for a finger.
func _sized() -> bool:
	return _compact or _for_a_finger()


## Whether TouchSizing places it: the layout for a finger, a phone's or a
## tablet's (Main._inset hands it there).
func _for_a_finger() -> bool:
	return is_in_group(TouchSizing.GROUP)


## [param control] at least [param tall] high where it is laid out in points
## (_sized), as it was on a desktop's Full.
func _tall_in_simple(control: Control, tall: float) -> void:
	if _sized():
		if not control.has_meta(&"share_was_tall"):
			control.set_meta(&"share_was_tall", control.custom_minimum_size.y)
		control.custom_minimum_size.y = maxf(float(control.get_meta(&"share_was_tall")), tall)
	elif control.has_meta(&"share_was_tall"):
		control.custom_minimum_size.y = float(control.get_meta(&"share_was_tall"))
		control.remove_meta(&"share_was_tall")


## [param svg], drawn 16 units square, as a picture [param tall] units high
## for this screen's pixels; faded for a choice that cannot be made.
func _drawn(svg: String, tall: float, faded: bool = false) -> ImageTexture:
	var image := Image.new()
	if image.load_svg_from_string(svg, maxf(tall, 1.0) * Icons.density(self) / 16.0) != OK:
		return null
	if faded:
		image.convert(Image.FORMAT_RGBA8)
		for y: int in image.get_height():
			for x: int in image.get_width():
				var c: Color = image.get_pixel(x, y)
				c.a *= 0.4
				image.set_pixel(x, y, c)
	var texture := ImageTexture.create_from_image(image)
	texture.set_size_override(Vector2i(roundi(tall), roundi(tall)))
	return texture


## The status line only while it says something: empty, it stood as a blank
## line between the guidelines and More options.
func _said_or_not() -> void:
	var says: bool = not _status.text.is_empty()
	if _status.visible != says:
		_status.visible = says


func _copy_the_link() -> void:
	DisplayServer.clipboard_set(link())
	_status.text = "The link is on the clipboard."
	_said_or_not()


## The height the panel asks for: the whole form's, or the few controls' as
## tall as what they show.
func wanted_tall() -> float:
	# Scrolling as one, it is as tall as its room: its least height is then
	# the scroll's, and asked for that it shrank to a sliver (sharefull).
	if _all_shown() or _done == null or _whole.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		return TALL
	return minf(TALL, get_combined_minimum_size().y)


## Under the menu bar and the toolbar, never over them (sharefull): Main's
## _inset stands a panel in the middle of the window, and Full's form, as
## tall as the window less its margins, was drawn over both at 1280 x 800.
## From GAP under the foot of the lowest of [param bars] shown, as tall as it
## asks or as the room under them leaves, in the middle across. The layout
## for a finger is TouchSizing's, which keeps the screen's own bars clear.
func keep_under(bars: Array) -> void:
	if _for_a_finger() or not is_inside_tree():
		return
	var foot: float = 0.0
	for bar: Variant in bars:
		if bar is Control and is_instance_valid(bar) and (bar as Control).is_visible_in_tree():
			foot = maxf(foot, (bar as Control).get_global_rect().end.y)
	var room: Rect2 = get_viewport().get_visible_rect()
	var top: float = maxf(room.position.y, foot) + GAP
	var left: float = maxf(0.0, room.end.y - GAP - top)
	# What scrolls follows the room it is given (_set_scrolls).
	if not is_equal_approx(left, _most):
		_most = left
		_set_scrolls()
	var tall: float = minf(wanted_tall(), left)
	# Main._inset's anchors are the window's middle (the HUD is a layer of
	# the whole window): offsets from there.
	offset_top = top - (room.position.y + room.size.y * anchor_top)
	offset_bottom = offset_top + tall


## While it is open, the line about a question says the model as it is now:
## a part painted, moved or taken off since is said so (the walk's recolour).
## At most every FRESH_MS: the revision moves with what is drawn as well as
## with edits, and with parts picked the line reads every part of the model
## (PinPlace.bricks_of), too much for each frame of a big one.
func _process(_delta: float) -> void:
	_said_or_not()
	if store == null or store.world == null or ask_state == "asking":
		return
	if store.world.revision != _asked_revision and Time.get_ticks_msec() - _asked_at >= FRESH_MS:
		_fresh_ask()


## The kind the words say, unless the owner chose one.
func _guess_kind() -> void:
	if _kind_chosen or _kind == null:
		return
	var guessed: String = ModelKinds.guess_from(_name.text, _tags.text, _about.text)
	_kind.select(ModelKinds.ids().find(guessed) + 1)


## The kind chosen: an id of ModelKinds, or "" for none said.
func _kind_id() -> String:
	var at: int = _kind.selected - 1
	var ids: PackedStringArray = ModelKinds.ids()
	return ids[at] if at >= 0 and at < ids.size() else ""


func _set_kind(id: String) -> void:
	_kind.select(ModelKinds.ids().find(id) + 1)


func _licence_id() -> String:
	return str(LICENCES[clampi(_licence.selected, 0, LICENCES.size() - 1)][0])


func _set_licence(id: String) -> void:
	for at: int in LICENCES.size():
		if str(LICENCES[at][0]) == id:
			_licence.select(at)
	_say_licence()


func _say_licence() -> void:
	if _licence_says != null:
		_licence_says.text = str(LICENCES[clampi(_licence.selected, 0, LICENCES.size() - 1)][2])


## What is said about a model with no link yet: nothing, the kind its name
## says, and CC BY.
func _fresh_words() -> void:
	_about.text = ""
	_tags.text = ""
	_kind_chosen = false
	_credit_chosen = false
	_set_licence("cc-by-4.0")
	_guess_kind()


## What the link says about it now, from the account's own list.
func _words_from(row: Dictionary) -> void:
	_about.text = str(row["description"]) if row.get("description") is String else ""
	var tags: PackedStringArray = PackedStringArray()
	if row.get("tags") is Array:
		for tag: Variant in row["tags"]:
			tags.append(str(tag))
	_tags.text = ", ".join(tags)
	if row.get("kind") is String and not str(row["kind"]).is_empty():
		_set_kind(str(row["kind"]))
		_kind_chosen = true
	else:
		_kind_chosen = false
		_guess_kind()
	_set_licence(str(row["licence"]) if row.get("licence") is String else "cc-by-4.0")


## Who laid its parts and whether its page says so, as a publish sends
## them: made_with when this app knows (ModelStore.made_with), kept for its
## owner; made_with_shown only where the box is offered, as its owner left
## it, and nothing public says it otherwise (supabase/made_with_shown.sql).
func made_fields() -> Dictionary:
	var said: Dictionary = {}
	if store.made_with in ModelStore.MADE_WAYS:
		said["made_with"] = store.made_with
	if _wants(_say_made):
		said["made_with_shown"] = _say_made.button_pressed
	return said


## The box that says how it was made, for the way this model was made
## (ModelStore.made_with): with the assistant, or Brickify; none for one
## built by hand. Unticked on a model with no link; a link's own choice is
## put in by [method _check_link].
func _follow_made() -> void:
	var way: String = store.made_with if store != null else ""
	_show(_say_made, way == "assistant" or way == "brickify")
	_say_made.text = "Say it was made with Brickify" if way == "brickify" else "Say it was made with the assistant"
	if store == null or store.share_id.is_empty():
		_say_made.button_pressed = false


## The account's profile, by its name, in the box: what a credit is, as
## the server keeps it (api/share.js ?op=mine credit). Nothing with no
## profile shown in public, and never a name made from the address the
## account signs in with: "Delivered+walk 180 Web" was offered from it, and
## published (walk180, 2026-10-23). Put in only while the box is ticked and
## still empty, so it never takes the place of what was typed meanwhile.
func _suggest_author() -> void:
	if account == null:
		return
	var token: String = await account.access_token()
	if token.is_empty():
		return
	var answer: Dictionary = await shared.mine(token)
	var body: Variant = answer.get("body")
	var credit: Variant = (body as Dictionary).get("credit") if body is Dictionary else null
	if credit is Dictionary and _credit.button_pressed and _author.text.strip_edges().is_empty():
		_author.text = str((credit as Dictionary).get("name", ""))


func open() -> void:
	visible = not visible
	if not visible:
		return
	# Simple's few controls, or Full's form, as the layer in use is.
	_compact = simple.is_valid() and bool(simple.call())
	_show_model()


## The panel for the model on the baseplate: its name, its link and what
## was said of it. Shown when the panel opens, and again when another model
## is opened under it (setup), so nothing typed or ticked for one model is
## published with another (self_attack, hubprogram F1). [param said] is put
## in the status line in place of what the link's state would say: what an
## act begun on the model before became.
func _show_model(said: String = "") -> void:
	var another: bool = _shown_for != store.model_now()
	_shown_for = store.model_now()
	# More options is opened for a model: another starts with Simple's few.
	if another:
		_more = false
	var title: String = str(named.call())
	_name.text = "" if title == ModelStore.UNTITLED else title
	# A model never named that is one sub-assembly or figure is called what
	# it is: a minifigure named Nova, made and stood on the baseplate, was
	# shared under an empty name, and Publish said "Give the model a name
	# first" (ux13's walk, p10).
	if title == ModelStore.UNTITLED and store != null and store.world != null:
		_name.text = SharePanel.one_assembly(store.world, store.scenery)
	if state in ["publishing", "unpublishing"]:
		return
	# Another model's link is up, down or work in progress as the account's
	# list says (_check_link), never as the last model's was: that stayed
	# for a link the list does not hold (one shared from another account).
	if another:
		state = "idle"
		wip = false
	_show_link(store.share_id)
	# What was typed about a model is kept while the panel is closed and
	# opened again, and starts afresh for another model.
	var which: String = "%s|%s" % [store.share_id, title]
	var fresh: bool = which != _words_for
	if fresh:
		_words_for = which
		_fresh_words()
	_follow_made()
	if store.share_id.is_empty():
		state = "idle"
		wip = false
		_list.button_pressed = false
		_list.disabled = false
		_status.text = _waiting_words() if said.is_empty() else said
		if not account.changed.is_connected(_on_account):
			account.changed.connect(_on_account)
	else:
		_status.text = "This model has a link. Publish again to update what it shows." if said.is_empty() else said
		_check_link(store.share_id, fresh, said.is_empty())
	_follow_age()
	_ask_prompt()
	# Its way as the app knows who laid its parts; the rules ticked afresh.
	_way.select(1 if store.made_with == "assistant" else 0)
	_follow_enter()
	_ask_entry()
	_fresh_ask()
	if challenge_line != null:
		challenge_line.call("check_now")
	_lay_out()


## Enter's row as the month's challenge and its rules stand on the model
## (ChallengeLine): hidden with no challenge open, for a copy of a quick
## build's template (which publishing enters), for an account under 13, and
## for a model in it already, which says so; greyed with the rule it breaks
## and what to change, or while the rules are ticked.
func _follow_enter() -> void:
	if _enter_row == null:
		return
	var c: Dictionary = challenge_line.get("challenge") if challenge_line != null else {}
	var title: String = str(c.get("title", ""))
	var shown: bool = not c.is_empty() and bool(c.get("entering", true)) and prompt.is_empty() \
		and not _kept_private() and not _list.disabled
	if shown and not entry.is_empty():
		_show(_enter_row, false)
		_say_enter("In %s, %s. Publishing again keeps it in." % [title,
			"built with the assistant" if str(entry.get("way", "")) == "assistant" else "built by hand"])
		return
	_show(_enter_row, shown)
	if not shown:
		_say_enter("")
		return
	_enter.text = "Entering…" if not entering.is_empty() else "Enter %s" % title
	var failed: String = str(challenge_line.call("first_failed"))
	var passes: bool = bool(challenge_line.call("passes"))
	_enter.disabled = not passes or state in ["publishing", "unpublishing"] or not entering.is_empty()
	_way.disabled = _enter.disabled
	if not failed.is_empty():
		_say_enter("Not yet: %s" % failed)
	elif not passes:
		_say_enter("Ticking %s's rules on the model…" % title)
	else:
		var tested_rule: bool = bool((c.get("rules", {}) as Dictionary).get("tested", false))
		_say_enter("Enter lists it in the gallery with your name on it, publishes it and enters it. "
			+ "A publish tests it, as the rules ask." if tested_rule and not challenge_line.call("tested_now") is Dictionary
			else "Enter lists it in the gallery with your name on it, publishes it and enters it.")


func _say_enter(words: String) -> void:
	_enter_said.text = words
	_show(_enter_said, not words.is_empty())


## Whether the model's link is in the month's challenge (?op=challenge_entry),
## asked once a link, so Enter says it is in rather than asking again.
func _ask_entry() -> void:
	var id: String = store.share_id
	if id == _entry_for:
		return
	_entry_for = id
	entry = {}
	if id.is_empty() or challenge_line == null or (challenge_line.get("challenge") as Dictionary).is_empty():
		_follow_enter()
		return
	var token: String = await account.access_token()
	if token.is_empty():
		return
	var answer: Dictionary = await shared.challenge_entry(token, id)
	if store.share_id != id:
		return
	var body: Variant = answer.get("body")
	if int(answer.get("code", 0)) == 200 and body is Dictionary and (body as Dictionary).get("entry") is Dictionary:
		entry = (body as Dictionary)["entry"]
	_follow_enter()


## Enter: lists it in the gallery with its designer's name on it, publishes
## it, and enters it in the month's challenge the way chosen (?op=enter).
## The status line says it is in and where, or the server's words why not;
## a publish that fails says why and enters nothing.
func publish_and_enter() -> void:
	if _enter_row == null or not _wants(_enter_row) or _enter.disabled or not entering.is_empty():
		return
	# The model whose rules were ticked: one opened while it is entered is
	# neither published nor entered in its place. Entering… until the entry
	# is answered, and the way chosen kept.
	var press: int = _begin_act()
	entering = str(_way.get_item_metadata(maxi(0, _way.selected)))
	enter_said = ""
	_follow_enter()
	await _enter_on(press)
	entering = ""
	_follow_enter()
	_end_act(press)


## Enter's own work, for the model [param press]: every way out leaves
## the status line saying what became of it, by name once another is open.
func _enter_on(press: int) -> void:
	var c: Dictionary = challenge_line.get("challenge")
	var way: String = entering
	var name: String = _called()
	# An entry is a model in the gallery with its designer's name on it.
	_list.button_pressed = true
	if not _credit.button_pressed:
		_credit.button_pressed = true
	if _author.text.strip_edges().is_empty():
		await _suggest_author()
		if store.model_now() != press:
			_fail(NOT_ENTERED % name)
			return
	if _author.text.strip_edges().is_empty():
		# Behind More options in Full's few and Simple's: opened, so the field
		# the words name is there to type into.
		show_more()
		_author.grab_focus()
		_fail("Say the name to credit under Show who made it: an entry has its designer's name on it.")
		return
	var up: String = await publish()
	if store.model_now() != press:
		_fail(NOT_ENTERED % name if up.is_empty() else PUBLISHED_NOT_ENTERED % [name, up])
		return
	if state != "published" or store.share_id.is_empty():
		return
	# Its link as published, entered whatever is opened while the server answers.
	var id: String = store.share_id
	var token: String = await account.access_token()
	if store.model_now() != press:
		_fail(PUBLISHED_NOT_ENTERED % [name, up])
		return
	var answer: Dictionary = await shared.enter(token, id, way)
	var said: Variant = answer.get("body")
	var title: String = str(c.get("title", ""))
	# What the server said is the model before's, whatever is open now: the
	# entry is that model's alone, never shown as the entry of the model
	# open now, and the words name it (_end_act then shows the one open).
	var here: bool = store.model_now() == press
	var page: String = str(c.get("page", "")).trim_prefix("https://")
	var how: String = "built with the assistant" if way == "assistant" else "built by hand"
	var entered: bool = int(answer.get("code", 0)) == 201
	var already: bool = not entered and said is Dictionary \
		and str((said as Dictionary).get("refused", "")) == "entered"
	if (entered or already) and here:
		entry = {"way": way}
		_entry_for = id
	var why: String = "" if entered or already else SharedModels.trouble(answer,
		"Brickworks could not enter it just now. Press Enter again in a minute.")
	if here:
		if entered:
			enter_said = "Entered in %s, %s. It is on the challenge's page: %s." % [title, how, page] \
				if not page.is_empty() else "Entered in %s, %s. It is on the challenge's page." % [title, how]
		else:
			enter_said = "It is in %s already." % title if already else "Published, not entered: %s" % why
		# After what the publish said of it.
		_status.text = "%s %s" % [_status.text.strip_edges(), enter_said]
		return
	# Another open: alone, by name, for the publish's words named no model.
	if entered:
		enter_said = ("“%s” was entered in %s, %s. It is on the challenge's page: %s. Another model was opened meanwhile."
			% [name, title, how, page]) if not page.is_empty() \
			else "“%s” was entered in %s, %s. Another model was opened meanwhile." % [name, title, how]
	else:
		enter_said = "“%s” is in %s already. Another model was opened meanwhile." % [name, title] if already \
			else "“%s” was published but not entered: %s" % [name, why]
	_status.text = enter_said


## Whether the model's link is up or was taken down, so the buttons say
## the right thing. Asked of the account's own list, which is small. And,
## the first time the panel opens on it, what the link says about the
## model, to change or keep. [param say] false keeps the status line's
## words (_show_model's said).
func _check_link(id: String, words: bool = true, say: bool = true) -> void:
	var token: String = await account.access_token()
	if token.is_empty():
		return
	var answer: Dictionary = await shared.mine(token)
	if store.share_id != id or not answer.get("body") is Dictionary:
		return
	for one: Variant in (answer["body"] as Dictionary).get("shared", []):
		if one is Dictionary and str((one as Dictionary).get("id", "")) == id:
			var up: bool = bool((one as Dictionary).get("published", false))
			state = "published" if up else "unpublished"
			# The box as the link is, so Update the link does not take a
			# listed model out of the gallery by surprise.
			var barred: bool = bool((one as Dictionary).get("barred", false))
			# Work in progress: Publish then finishes it.
			wip = up and bool((one as Dictionary).get("wip", false))
			_checked_for = id
			if words:
				_words_from(one as Dictionary)
			_list.button_pressed = up and bool((one as Dictionary).get("listed", false)) and not barred
			_list.disabled = barred
			# As its link says it: shown only where its owner chose.
			_say_made.button_pressed = bool((one as Dictionary).get("made_with_shown", false))
			_follow_age()
			_show_link(id)
			if not say:
				return
			_status.text = ("Shared at this link. Publish again to update what it shows."
				if up else "Taken down. Publish again to bring it back at the same link.")
			if up and _list.button_pressed:
				_status.text = "Shared at this link and listed in the gallery. Publish again to update it."
			if barred:
				_status.text += " Brickworks took it out of the gallery, so it cannot be listed there."
			if wip:
				_status.text = "Shared as work in progress. Share progress posts the next version; " \
					+ "Publish as finished ends it."
			return


## What changed? is for a model with a link up: the next publish is its
## next version.
func _show_note(yes: bool) -> void:
	_show(_note_label, yes)
	_show(_note, yes)


func _show_link(id: String) -> void:
	_show_note(not id.is_empty() and state != "unpublished")
	_link_box.visible = not id.is_empty()
	url = SharedModels.link_for(id) if not id.is_empty() else ""
	embed = SharedModels.embed_for(id) if not id.is_empty() else ""
	_fill_opens()
	_say_link()
	var up: bool = not id.is_empty() and state != "unpublished"
	_copy_link.disabled = not up
	_copy_simple.disabled = not up
	_copy_embed.disabled = not up
	_open_link.disabled = not up
	_show(_unpublish, up)
	_publish.text = "Publish" if id.is_empty() else (
		"Publish as finished" if up and wip else "Update the link" if up else "Publish again")
	# The strong colour moves to Copy link once there is a link (_dress).
	if _done != null:
		_dress()


## The link in its field (Full's) and in words (Simple's).
func _say_link() -> void:
	_link.text = link()
	_link_said.text = link().trim_prefix("https://")


## The link as it opens: still, or playing [member playing] (?motion=, the
## name as a link writes it).
func link() -> String:
	if url.is_empty() or playing.is_empty():
		return url
	var words: String = Motions.slug(playing)
	return "%s%smotion=%s" % [url, "&" if url.contains("?") else "?",
		(words if not words.is_empty() else playing).uri_encode()]


## Opens' choices: still, and each of the model's own motions playing; the
## one chosen kept while the model still has it.
func _fill_opens() -> void:
	var names := PackedStringArray()
	var motions: Motions = store.world.motions if store != null and store.world != null else null
	if motions != null:
		for motion: Motions.Motion in motions.list:
			names.append(motion.name)
	if not names.has(playing):
		playing = ""
	_opens.clear()
	_opens.add_item("Still")
	_opens.set_item_metadata(0, "")
	for name: String in names:
		_opens.add_item("Playing “%s”" % name)
		_opens.set_item_metadata(_opens.item_count - 1, name)
		if name == playing:
			_opens.select(_opens.item_count - 1)
	if playing.is_empty():
		_opens.select(0)
	_show(_opens_row, not names.is_empty())


## What the panel says of a model with no link yet, as the account stands:
## nothing signed in, that sharing waits while the session kept here is
## renewed (Account.renewing), and that it needs a sign-in signed out.
func _waiting_words() -> String:
	_sign_in.visible = not account.renewing and not account.signed_in() and sign_in.is_valid()
	if account.renewing:
		return Account.waiting_words("Publish goes on")
	return "" if account.signed_in() else "Sign in to Brickworks to share a model."


## The account's renewal answered while the panel said it waited on it.
func _on_account() -> void:
	if visible and state == "idle" and store.share_id.is_empty() \
			and (_status.text == Account.waiting_words("Publish goes on") or _sign_in.visible):
		_status.text = _waiting_words()


## The name of the one sub-assembly or figure every part of [param world]
## but the floor ([param scenery]) is in; "" when some part is in none, or
## they are in more than one.
static func one_assembly(world: BrickWorld, scenery: Dictionary) -> String:
	var name: String = ""
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		var group: String = Assemblies.group_of(Assemblies.path_of(brick))
		if group.is_empty() or (not name.is_empty() and group != name):
			return ""
		name = group
	return name


## Another model opened, or a new one begun, while the panel is open: it
## shows that one. An act under way is about the model it was pressed on,
## and the panel shows the new one when the act ends (_end_act).
func _follow_model() -> void:
	if not visible or _shown_for == store.model_now() or _acts > 0:
		return
	_show_model()


## An act begins on the model open now, returned: the one it was pressed on.
## Every act begins here and ends at [method _end_act], whichever way it
## ends: done, refused, signed out, failed, or another model opened.
func _begin_act() -> int:
	_acts += 1
	return store.model_now()


## An act pressed on model [param press] has ended. Once no act is under
## way, a panel still on a model no longer open shows the one that is, its
## status line saying what the act became, of the model it was pressed on
## by name (the words each act's ways out put there).
func _end_act(press: int) -> void:
	_acts -= 1
	if _acts == 0 and visible and store.model_now() != press:
		_show_model(_status.text)


## The model's name, as the panel has it, else as the bar does: what the
## words of an act say once another model is open. Taken at the press.
func _called() -> String:
	var name: String = _name.text.strip_edges() if _name != null else ""
	return name if not name.is_empty() else str(named.call())


## Whether another model than [param press] is on the baseplate, a publish
## of [param name] then stopped before it sends anything, saying so.
func _not_on(press: int, name: String) -> bool:
	if store.model_now() == press:
		return false
	_fail(NOT_PUBLISHED % name)
	return true


## Publish the model as it stands, at its own link if it has one; [as_wip]
## marks it work in progress (Share progress), listed and credited. Gives
## the link it went up at, as it reads ("brickworks.diy/m/…"), or "" when
## nothing went up.
func publish(as_wip: bool = false, quick: bool = false) -> String:
	if state in ["publishing", "unpublishing"]:
		return ""
	# The model the press was made on: one opened while it signs in, takes
	# its picture or is written is not published under this one's name
	# (ModelStore.model_now).
	var press: int = _begin_act()
	_quick = quick
	var up: String = await _publish_on(as_wip, press)
	_quick = false
	_publish.disabled = false
	_follow_age()
	_end_act(press)
	return up


## Publish's own work, for the model [param press]: after each wait, the
## model open is asked first, and another stops it before anything is sent.
func _publish_on(as_wip: bool, press: int) -> String:
	var name: String = _name.text.strip_edges()
	if name.is_empty():
		_fail("Give the model a name first.")
		return ""
	if as_wip and (_progress.disabled or _list.disabled):
		_fail(_progress.tooltip_text)
		return ""
	if as_wip:
		# Shared with everybody, by name: in the gallery, so followers see it.
		_list.button_pressed = true
		if not _credit.button_pressed:
			_credit.button_pressed = true
	if account.renewing:
		_status.text = Account.waiting_words("It is published")
	var token: String = await account.access_token()
	if _not_on(press, name):
		return ""
	if token.is_empty():
		_fail("Sign in to Brickworks to share a model.")
		_sign_in.visible = sign_in.is_valid()
		return ""
	if as_wip and _author.text.strip_edges().is_empty():
		await _suggest_author()
		if _not_on(press, name):
			return ""
	# It is shown by its designer's name (api/share.js refuses it without).
	if as_wip and _author.text.strip_edges().is_empty():
		show_more()
		_fail("Work in progress is shown by your name: give the name to credit, or make a profile at brickworks.diy/profile.")
		return ""
	state = "publishing"
	_publish.disabled = true
	var revision: int = store.world.revision
	_follow_enter()
	_progress.disabled = true
	# An ask's publish says the ask, as it was said at the press.
	var quick: bool = _quick
	if not quick:
		_status.text = "Taking its picture…"
	var pictures: Dictionary = await _pictures()
	if _not_on(press, name):
		return ""
	var png: PackedByteArray = pictures["png"]
	if not quick:
		_status.text = "Publishing…"
	# A big model's build order a slice at a time, said and counted.
	var model: String = await store.text_for_file(name, "Writing “%s” for its link…" % name, press)
	if _not_on(press, name):
		return ""
	if model.is_empty():
		_fail("Stopped before it was published.")
		return ""
	# What else is the model's own, taken with its text from the model the
	# press was made on: the steps and tests below take a minute on a big
	# one, and another model opened meanwhile has its own link, its own remix
	# and its own moves (wholereview3 F1: 10030-1 was sent as the other's
	# next version, and the other was given its link).
	var link_id: String = store.share_id
	var remixed: Array = [store.remixed_from, store.remixed_from_version]
	var made_by: Dictionary = made_fields()
	var its_moves: Variant = moves_of.call() if moves_of.is_valid() else null
	# Whom it credits, when it is somebody else's (a model the Library
	# opened: ModelStore.credit), carried in it as a saved file carries it:
	# the site then says who modelled it and credits them in its licence
	# (api/_directory.js modelledByIn), whoever shares it.
	if not store.credit.is_empty():
		model = ModelStore.with_share(model, "", "", 0, store.credit)
	# Its build steps, worked out here once and carried with it, so a phone
	# opening the link to build from does not work them out (SharedPages).
	# And tested by them as it goes (Tested): the four tests the "Tested"
	# mark is, sent with it as this app's finding. Not for an ask: on a phone
	# that work held the question over a minute (APP_UX13), and a link that
	# carries none is worked out by its viewer as it opens, as an old link
	# is; the next Publish carries them and tests it.
	if quick:
		model = SharedPages.strip(model)
		tested = {}
	else:
		_status.text = "Working out its steps for the link, and testing it…"
		var steps_job: Working.Job = Working.begin("Working out the steps of “%s” for its link…" % name)
		await steps_job.shown()
		var made: Dictionary = await SharedPages.attach_tested(model, store.library, store, steps_job)
		steps_job.end()
		if _not_on(press, name):
			return ""
		model = str(made["text"])
		tested = made["tested"]
		# The four tests' finding, for the challenge's Tested rule on the
		# model as it was when this publish began.
		if challenge_line != null and tested.has("tests"):
			challenge_line.call("found_tested", tested["tests"], revision)
		_status.text = "Publishing…"
	var body: Dictionary = {"name": name, "model": model}
	if tested.has("tests"):
		body["tested"] = tested
	# What moves in it, from its joints: "Moves: steering, boom" on its card,
	# and what its link lets anybody take hold of.
	if its_moves != null:
		moves = its_moves
		body["moves"] = Array(moves)
	# Ticked a moment ago, the profile's name may still be on its way
	# (_suggest_author asks the server): waited for, so a quick Publish
	# is credited too.
	if _credit.button_pressed and _author.text.strip_edges().is_empty():
		await _suggest_author()
		if _not_on(press, name):
			return ""
	var author: String = _author.text.strip_edges()
	if _credit.button_pressed and not author.is_empty():
		body["author"] = author
	if not png.is_empty():
		body["image"] = Marshalls.raw_to_base64(png)
	if not (pictures["cutout"] as PackedByteArray).is_empty():
		body["cutout"] = Marshalls.raw_to_base64(pictures["cutout"])
	if not (pictures["thumb"] as PackedByteArray).is_empty():
		body["thumb"] = Marshalls.raw_to_base64(pictures["thumb"])
	body.merge(made_by)
	# What its page and the gallery say about it: said every time, so a
	# box emptied empties it there too.
	body["description"] = _about.text.strip_edges()
	body["tags"] = _tags.text.strip_edges()
	body["kind"] = _kind_id()
	body["licence"] = _licence_id()
	if not link_id.is_empty():
		body["id"] = link_id
	body["listed"] = _list.button_pressed and not _list.disabled
	# Kept out of this week's quick build only when its box was unticked:
	# the server enters a copy of the template by default.
	if not prompt.is_empty() and not _prompt_in:
		body["prompt_out"] = true
	# Work in progress, or not: a link that was one is finished by this.
	body["wip"] = as_wip
	if not str(remixed[0]).is_empty():
		body["remixed_from"] = remixed[0]
		if int(remixed[1]) > 0:
			body["remixed_from_version"] = remixed[1]
	# What changed, for a link already up: its next version's words.
	var note: String = _note.text.strip_edges()
	if body.has("id") and _wants(_note) and not note.is_empty():
		body["note"] = note
	var answer: Dictionary = await shared.publish(token, body)
	# A link that is not this account's — the model came from somebody
	# else's link, or another account shared it on this device — or one
	# that has gone: the model gets a link of its own.
	if int(answer["code"]) in [403, 404] and body.has("id"):
		# Nothing went up: not sent again once another model is open.
		if _not_on(press, name):
			return ""
		body.erase("id")
		# A first version: nothing it changed from.
		body.erase("note")
		answer = await shared.publish(token, body)
	var reply: Variant = answer.get("body")
	var here: bool = store.model_now() == press
	if not int(answer["code"]) in [200, 201] or not reply is Dictionary:
		var why: String = SharedModels.trouble(answer, "Brickworks could not publish it just now.")
		_fail(why if here else "“%s” was not published: %s" % [name, why])
		return ""
	var said: Dictionary = reply
	var up: String = str(said.get("url", SharedModels.link_for(str(said.get("id", ""))))).trim_prefix("https://")
	# Up, but another model is on the baseplate now: the link is the one
	# published, never given to the model open now, whose next Publish would
	# then put it on that page. Said with the link, which is not lost.
	if not here:
		_fail("Published “%s” at %s, but another model was opened meanwhile: the link was not given to it."
			% [name, up])
		return up
	store.share_id = str(said.get("id", ""))
	# Its card a photograph, drawn now the publish has answered (_card_after):
	# not waited for.
	_card_after(token, store.share_id, revision, Time.get_ticks_msec())
	# Kept with the model, so the next Publish updates this link.
	store.touch()
	# What was said stays in the boxes, as the link now has it: the credit
	# as the server kept it, which is the profile's name where there is one.
	_words_for = "%s|%s" % [store.share_id, str(named.call())]
	if said.get("author") is String and body.has("author"):
		_author.text = str(said["author"])
	state = "published"
	_published_for = store.share_id
	_published_revision = revision
	_checked_for = store.share_id
	# Work in progress now, or finished by this one (api/_wip.js), and what
	# Talk said of its post.
	wip = bool(said.get("wip", false))
	var finished: bool = bool(said.get("finished", false))
	talk = said.get("talk") if said.get("talk") is Dictionary else {}
	_show_link(store.share_id)
	url = str(said.get("url", url))
	embed = str(said.get("embed", embed))
	_say_link()
	var listed: bool = bool(said.get("listed", false))
	_list.button_pressed = listed
	version = int(said.get("version", 1))
	version_said = str(said.get("said", ""))
	_status.text = ("%s at this link and listed in the gallery, %d parts. Anyone can find it "
		+ "at brickworks.diy/gallery — no account needed." if listed
		else "%s at this link, %d parts. Anyone with it can look — no account needed.") % [
		"Updated" if bool(said.get("updated", false)) else "Shared", int(said.get("parts", 0))]
	# A new version: what changed, and that the one before is kept.
	if version > 1:
		_status.text = "Version %d is up at this link%s, and version %d is kept at its own. %s" % [
			version, " and listed in the gallery" if listed else "", version - 1, version_said]
		_status.text = _status.text.strip_edges()
	# Shared as work in progress, or finished: where it went, and Talk's word.
	if wip or finished:
		_status.text = ("Version %d is shared as work in progress: in the gallery's Newest and your followers' "
			+ "feeds, kept out of Top and the challenges until you publish it as finished.") % version if wip \
			else "Version %d is the finished one: it ranks in the gallery like any model now." % version
		if not version_said.is_empty():
			_status.text += " " + version_said
		_status.text += (" Its Talk thread has the post." if talk.has("url")
			else " Not posted in Talk: %s" % str(talk.get("why", "Talk could not take it just now.")) if not talk.is_empty()
			else "")
	_note.text = ""
	_show_note(true)
	# Whether it is marked Tested, or which test it failed and why: a note
	# to its designer, which nobody else is shown.
	var kept: Variant = said.get("tested")
	tested_said = "Not tested yet: Publish tests it." if quick else Tested.words(tested)
	if kept is Dictionary and not bool((kept as Dictionary).get("kept", false)) and tested.has("tests"):
		tested_said = "Not tested: %s." % str((kept as Dictionary).get("why", "it could not be kept"))
	_status.text = "%s %s" % [_status.text, tested_said]
	# Entered in this week's quick build, or why not.
	var entry: Variant = said.get("prompt")
	if entry is Dictionary and (entry as Dictionary).get("title") is String:
		Language.keep_name(str((entry as Dictionary)["title"]))
	prompt_said = entry_words(entry)
	if not prompt_said.is_empty():
		_status.text = "%s %s" % [_status.text.strip_edges(), prompt_said]
	_follow_enter()
	return up


# -- ask the builders --------------------------------------------------------

## What the studio has open to ask about: {step, parts}, the parts at most
## MOST_ASKED.
func _context() -> Dictionary:
	var said: Variant = ask_context.call() if ask_context.is_valid() else {}
	var context: Dictionary = said if said is Dictionary else {}
	var parts: Array = context.get("parts", []) if context.get("parts") is Array else []
	return {"step": int(context.get("step", 0)), "parts": parts.slice(0, MOST_ASKED)}


## The question a box starts with: the step that is open, or the model.
static func question_for(step: int) -> String:
	return "How should I build step %d?" % step if step > 0 else "How should I build this?"


## What a question is about, in words: "Asks in Talk's Help about step 12,
## with the 2 × 4 brick in red lit in 3D." One line for each count of parts
## named, each part in a place of its own: the locale's pattern then takes
## each part whole ("the %s in %s"), where one place holding the list ("the
## 2 × 4 brick in red and the 1 × 2 plate in blue") was read as one part
## (greenreds).
static func about_words(step: int, parts: Array) -> String:
	var named: Array = []
	for part: Variant in parts.slice(0, 3):
		var words: String = str((part as Dictionary).get("words", "")) if part is Dictionary else ""
		named.append(words if not words.is_empty() else "a part")
	if named.is_empty():
		return ("Asks in Talk's Help about step %d, shown in 3D. " % step if step > 0
			else "Asks in Talk's Help about the whole model, shown in 3D. ") + "Pick parts first to have them lit."
	var lines: Array = [
		["Asks in Talk's Help about the whole model, with %s lit in 3D.",
			"Asks in Talk's Help about step %d, with %s lit in 3D."],
		["Asks in Talk's Help about the whole model, with %s and %s lit in 3D.",
			"Asks in Talk's Help about step %d, with %s and %s lit in 3D."],
		["Asks in Talk's Help about the whole model, with %s, %s and %s lit in 3D.",
			"Asks in Talk's Help about step %d, with %s, %s and %s lit in 3D."],
		["Asks in Talk's Help about the whole model, with %s, %s, %s and %d more lit in 3D.",
			"Asks in Talk's Help about step %d, with %s, %s, %s and %d more lit in 3D."]]
	var taken: Array = ([step] if step > 0 else []) + named
	if parts.size() > 3:
		taken.append(parts.size() - 3)
	return str(lines[named.size() - 1 + (1 if parts.size() > 3 else 0)][1 if step > 0 else 0]) % taken


## What the status line says once it is asked.
static func asked_words(step: int, lit: int) -> String:
	var said: String
	if step > 0:
		said = "Asked in Talk's Help, step %d in 3D" % step if lit == 0 \
			else ("Asked in Talk's Help, step %d in 3D with 1 part lit" % step if lit == 1
			else "Asked in Talk's Help, step %d in 3D with %d parts lit" % [step, lit])
	else:
		said = "Asked in Talk's Help, the model in 3D" if lit == 0 \
			else ("Asked in Talk's Help, the model in 3D with 1 part lit" if lit == 1
			else "Asked in Talk's Help, the model in 3D with %d parts lit" % lit)
	return said + ". Answers on a part light it here as they come."


## The box and its line as the studio stands now: the step's question is the
## box's hint, never its text, so what is typed is the person's alone, whole
## wherever the box was clicked (the walk's question went in split round the
## caret: "How should I build ste<typed>p 5?", appwalk2 P6).
func _fresh_ask() -> void:
	if _question == null or ask_state == "asking":
		return
	_asking = _context()
	_asked_revision = store.world.revision if store != null and store.world != null else -1
	_asked_at = Time.get_ticks_msec()
	var step: int = int(_asking["step"])
	_ask_about.text = about_words(step, _asking["parts"])
	# In the language in use: it is what is posted when nothing is typed.
	_question.placeholder_text = String(TranslationServer.translate(question_for(step)))
	_ask.disabled = state in ["publishing", "unpublishing"]


## A question's thread title: its first line, cut to MOST_TITLE; one too
## short for Talk said as the model's.
func title_of(question: String) -> String:
	var first: String = question.strip_edges().get_slice("\n", 0).strip_edges()
	if first.length() > MOST_TITLE:
		first = first.left(MOST_TITLE - 1).strip_edges() + "…"
	if first.length() >= 3:
		return first
	var name: String = _name.text.strip_edges() if _name != null else ""
	return (String(TranslationServer.translate("Help with %s")) % name if not name.is_empty()
		else String(TranslationServer.translate("Help with my model"))).left(MOST_TITLE)


## Ask in Talk: the question posted to Talk's Help about the step open, with
## the parts picked, as the signed-in account. Published first unless this
## panel published the model as it still is: as Share progress for a work in
## progress, as Publish for any other, so asking never finishes one or
## starts one. The status line says where it went, or the server's words.
func ask_builders() -> void:
	if ask_state == "asking" or state in ["publishing", "unpublishing"]:
		return
	# The model asked about, with its step and parts: one opened while the
	# question waits is never published, nor asked about, in its place.
	var press: int = _begin_act()
	await _ask_on(press)
	if _ask != null:
		_ask.disabled = false
		_ask.text = "Ask in Talk"
	_end_act(press)


## Ask in Talk's own work, for the model [param press]: after each wait,
## the model open is asked first, and the words name the one asked about
## once another is open.
func _ask_on(press: int) -> void:
	_fresh_ask()
	var question: String = _question.text.strip_edges()
	if question.is_empty():
		question = String(TranslationServer.translate(question_for(int(_asking["step"]))))
	if question.length() > MOST_QUESTION:
		_ask_fail("The question is longer than Talk takes, 4,000 characters. Make it shorter and ask again.")
		return
	# Asking from here, before anything is waited on: Enter in the box and a
	# press of Ask in Talk at once ask once.
	ask_state = "asking"
	_ask.disabled = true
	_ask.text = "Asking…"
	_show(_ask_open, false)
	# Said at the press, and the question read from its start while it goes.
	_status.text = "Asking in Talk…"
	_said_or_not()
	_question.caret_column = 0
	var name: String = _called()
	if account.renewing:
		_status.text = Account.waiting_words("It is asked")
	var token: String = await account.access_token()
	if _ask_moved(press, name):
		return
	if token.is_empty():
		_ask_fail("Sign in to Brickworks to ask in Talk.")
		return
	# The link's state read first, so a work in progress publishes as one.
	if not store.share_id.is_empty() and _checked_for != store.share_id:
		await _check_link(store.share_id, false)
		if _ask_moved(press, name):
			return
	var revision: int = store.world.revision
	# Whether the ask published a version of its own, untested: said with the
	# question asked, so a Tested mark the link's page loses is not lost unsaid.
	var untested: bool = false
	if store.share_id.is_empty() or state != "published" or _published_for != store.share_id \
			or _published_revision != revision:
		# Without its steps worked out and tested: never held by them (quick).
		untested = true
		var up: String = await publish(wip and not store.share_id.is_empty(), true)
		if _ask_moved(press, name, up):
			return
		if state != "published" or store.share_id.is_empty():
			_ask_fail("Not asked: %s" % _status.text if not _status.text.is_empty()
				else "Not asked: it could not be published just now.")
			return
	_status.text = "Asking in Talk…"
	var parts: Array = []
	for part: Variant in _asking["parts"]:
		if part is Dictionary:
			var one: Dictionary = part
			parts.append({"part": one.get("part", ""), "colour": one.get("colour", 0), "at": one.get("at", []),
				"turn": one.get("turn")})
	var step: int = int(_asking["step"])
	var body: Dictionary = {"model": store.share_id, "step": step if step > 0 else null, "parts": parts,
		"title": title_of(question), "body": question}
	if version > 0 and _published_for == store.share_id:
		body["version"] = version
	var answer: Dictionary = await shared.talk_ask(token, body)
	var said: Variant = answer.get("body")
	var here: bool = store.model_now() == press
	if int(answer.get("code", 0)) != 201 or not said is Dictionary:
		var why: String = SharedModels.trouble(answer, "Talk could not take the question just now. Try again in a minute.")
		if not here:
			ask_state = "failed"
			_question_afresh()
		_ask_fail(why if here else "The question about “%s” was not asked: %s" % [name, why])
		return
	var made: Dictionary = said
	var thread: Variant = made.get("thread")
	var path: String = str(made.get("path", ""))
	asked_thread = {"thread": int((thread as Dictionary).get("id", 0)) if thread is Dictionary else 0,
		"path": path, "url": str(made.get("url", "")) if made.get("url") is String
			else SharedModels.talk_link(path)}
	ask_state = "asked"
	if here:
		_show(_ask_open, true)
		ask_said = asked_words(step, parts.size())
		if untested:
			ask_said = "%s %s" % [ask_said, "Not tested yet: Publish tests it."]
		# The question asked: the box starts again for the next one.
		_question.text = ""
		_fresh_ask()
	else:
		# Asked about the model it was pressed on, whose thread it is: the
		# words say where, and the box and Open the thread are the open one's.
		var words: String = "The question about “%s” is in Talk's Help at %s. Another model was opened meanwhile." % [
			name, str(asked_thread["url"]).trim_prefix("https://")]
		_question_afresh()
		ask_state = "asked"
		ask_said = words
	_status.text = ask_said
	asked.emit(made)


## Whether another model than [param press] is on the baseplate, the
## question about [param name] then not asked, saying so (and where it was
## published first, [param up]), its box started afresh for the model open
## now (_question_afresh).
func _ask_moved(press: int, name: String, up: String = "") -> bool:
	if store.model_now() == press:
		return false
	ask_state = "failed"
	_question_afresh()
	_ask_fail(NOT_ASKED % name if up.is_empty() else PUBLISHED_NOT_ASKED % [name, up])
	return true


## Another model open, or a new one begun: the box back to the question
## its step starts with, and the last question's thread put away.
func _question_afresh() -> void:
	if _question == null or ask_state == "asking":
		return
	_question.text = ""
	asked_thread = {}
	ask_state = "idle"
	ask_said = ""
	_show(_ask_open, false)
	_fresh_ask()


func _ask_fail(words: String) -> void:
	ask_state = "failed"
	ask_said = words
	_status.text = words


func unpublish() -> void:
	if store.share_id.is_empty() or state in ["publishing", "unpublishing"]:
		return
	# The link pressed on: one opened while the session is renewed is never
	# taken down in its place.
	var press: int = _begin_act()
	await _take_down(press)
	_end_act(press)


## Take down's own work, for the model [param press] and its link.
func _take_down(press: int) -> void:
	var id: String = store.share_id
	var name: String = _called()
	var token: String = await account.access_token()
	if store.model_now() != press:
		_fail(NOT_TAKEN_DOWN % name)
		return
	if token.is_empty():
		_fail("Sign in to Brickworks to take it down.")
		return
	state = "unpublishing"
	_status.text = "Taking it down…"
	var answer: Dictionary = await shared.unpublish(token, id)
	if store.model_now() != press:
		state = "failed"
		_status.text = ("“%s” was taken down: its link now says it is no longer shared. Another model was opened meanwhile."
			% name if int(answer["code"]) == 200 else "“%s” was not taken down: %s" % [name,
			SharedModels.trouble(answer, "Brickworks could not take it down just now.")])
		return
	if int(answer["code"]) != 200:
		state = "published"
		_fail(SharedModels.trouble(answer, "Brickworks could not take it down just now."))
		return
	state = "unpublished"
	wip = false
	# Out of the gallery with it (api/share.js); listed again only if
	# ticked again.
	_list.button_pressed = false
	_show_link(store.share_id)
	_status.text = "Taken down: the link now says the model is no longer shared. Publish again to bring it back at the same link."


func _fail(words: String) -> void:
	if state != "published" and state != "unpublished":
		state = "failed"
	_status.text = words
	_follow_enter()


## The link's pictures: the model from where the view is looking. For link
## previews on other sites, a PNG on a plain ground (Picture.on_ground),
## whatever their theme. For the site's own pages (2026-10-24, docs/SOCIAL.md
## U15), the same with nothing behind it, so the model sits on the page's
## own ground in its light theme and its dark one alike, and a WebP four
## to three, drawn so, for the cards. {png, cutout, thumb}, each empty when
## there is none to be had (a run with nothing to draw with), or when it
## came out too large to send. The card goes as the cut-out, and is drawn
## as a photograph once the publish has answered (_card_after).
func _pictures() -> Dictionary:
	var none := {"png": PackedByteArray(), "cutout": PackedByteArray(), "thumb": PackedByteArray()}
	if picture == null:
		return none
	var shot: Image = await picture.take(CARD)
	if shot == null or shot.is_empty():
		return none
	shot.convert(Image.FORMAT_RGBA8)
	var card: Image = Picture.on_ground(shot)
	var png: PackedByteArray = _png_under(card)
	var cutout: PackedByteArray = _png_under(shot)
	var thumb: PackedByteArray = _card_bytes(await picture.take(THUMB * 2), false)
	return {"png": png, "cutout": cutout, "thumb": thumb}


## [param framed] at twice the card's size as the card's WebP: opaque when
## [param photographed], the cut-out's clear ground kept when not. Empty when
## there is none, or even the smaller one is over the server's limit.
static func _card_bytes(framed: Image, photographed: bool) -> PackedByteArray:
	if framed == null or framed.is_empty():
		return PackedByteArray()
	framed.convert(Image.FORMAT_RGB8 if photographed else Image.FORMAT_RGBA8)
	framed.resize(THUMB.x, THUMB.y, Image.INTERPOLATE_LANCZOS)
	var thumb: PackedByteArray = framed.save_webp_to_buffer(true, 0.8)
	if thumb.size() > MOST_THUMB:
		thumb = framed.save_webp_to_buffer(true, 0.55)
	return thumb if thumb.size() <= MOST_THUMB else PackedByteArray()


## The card drawn as a photograph of the model (CardPhoto) once the publish
## has answered, and put on its link in place of the cut-out it went with
## (api/share.js op=card): a second or two the person does not wait for.
## Not when the model changed since the publish began (the photograph would
## be of another model), while another card is being drawn, or where none
## can be (CardPhoto.possible, a phone); tools/web/card_sweep.mjs draws
## those later, and a browser's frames-averaged ones again, traced.
func _card_after(token: String, id: String, revision: int, answered_at: int) -> void:
	if id.is_empty() or not CardPhoto.possible() or picture == null or picture.world == null \
			or picture.world.revision != revision:
		return
	if _card == null:
		_card = CardPhoto.new()
		add_child(_card)
	elif _card.busy:
		return
	_card.world = picture.world
	_card.library = picture.world.library
	_card.scenery = picture.scenery
	_card.eye = picture.camera
	_card.look = look
	_card.rig_lights = rig_lights
	var kind: String = "traced" if CardPhoto.traced() else "raster"
	var thumb: PackedByteArray = _card_bytes(await _card.take(THUMB * 2), true)
	# Not put when the model was changed, or published again, while it was drawn.
	if thumb.is_empty() or picture.world.revision != revision or store.share_id != id:
		return
	var answer: Dictionary = await shared.put_card(token, id, Marshalls.raw_to_base64(thumb), kind)
	card_put = {"id": id, "kind": kind, "ms": roundi(_card.last_ms), "code": int(answer["code"]),
		"answered_ms": Time.get_ticks_msec() - answered_at}
	if not int(answer["code"]) in [200, 201]:
		push_warning("share: the card's photograph was not put on %s: %s" % [id,
			SharedModels.trouble(answer, "no answer")])


## [param image] as a PNG under the server's limit: smaller if it must be,
## empty if even that is too large.
static func _png_under(image: Image) -> PackedByteArray:
	var png: PackedByteArray = image.save_png_to_buffer()
	if png.size() > MOST_PNG:
		var smaller: Image = image.duplicate()
		smaller.resize(800, 420, Image.INTERPOLATE_LANCZOS)
		png = smaller.save_png_to_buffer()
	return png if png.size() <= MOST_PNG else PackedByteArray()


## Its controls, for the page to find.
func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	var named_controls: Dictionary = {"share_name": _name, "share_credit": _credit,
		"share_about": _about, "share_tags": _tags, "share_kind": _kind,
		"share_licence": _licence, "share_list": _list, "share_publish": _publish, "share_progress": _progress,
		"share_guidelines": _guidelines, "share_done": _done, "share_question": _question, "share_ask": _ask}
	if _ask_open.is_visible_in_tree():
		named_controls["share_ask_open"] = _ask_open
	if _prompt_box.is_visible_in_tree():
		named_controls["share_prompt"] = _prompt_box
	if _say_made.is_visible_in_tree():
		named_controls["share_say_made"] = _say_made
	if _enter_row.is_visible_in_tree():
		named_controls["share_enter"] = _enter
		named_controls["share_way"] = _way
	if _author.is_visible_in_tree():
		named_controls["share_author"] = _author
	if _note.is_visible_in_tree():
		named_controls["share_note"] = _note
	if _link_box.is_visible_in_tree():
		named_controls["share_copy_link"] = _copy_simple if _compact else _copy_link
		if _opens_row.is_visible_in_tree():
			named_controls["share_opens"] = _opens
		named_controls["share_copy_embed"] = _copy_embed
		named_controls["share_open"] = _open_link
		if _unpublish.is_visible_in_tree():
			named_controls["share_unpublish"] = _unpublish
	if _more_button.is_visible_in_tree():
		named_controls["share_more"] = _more_button
	# Only what it shows, Simple's or Full's few, so nothing pressed by name
	# presses a control put away behind More options.
	for name: String in named_controls.keys():
		if not (named_controls[name] as Control).is_visible_in_tree():
			named_controls.erase(name)
	return named_controls


## The controls a person sees in the panel now, by name: every button, box
## and choice shown, More options apart, and the links apart, the guidelines
## and Open the thread, which are words in the panel's lines (Simple's bar is
## five or fewer, APP_UX12 unit 5; Full's eight, APP_UX13 unit 3).
func controls_shown() -> PackedStringArray:
	var shown := PackedStringArray()
	var named_controls: Dictionary = controls_by_name()
	for name: String in named_controls:
		if (named_controls[name] as Control).is_visible_in_tree() and name != "share_more" \
				and not named_controls[name] is LinkButton:
			shown.append(name)
	if _sign_in.is_visible_in_tree():
		shown.append("share_sign_in")
	return shown


## What a browser test cannot read off the canvas.
func page_state() -> Dictionary:
	return {"open": visible, "state": state, "id": store.share_id if store != null else "",
		"url": url, "embed": embed, "status": _status.text if _status != null else "",
		"link": link(), "playing": playing,
		"opens": _wants(_opens_row) if _opens_row != null else false,
		"simple": _compact, "more": _more, "shown": Array(controls_shown()) if visible else [],
		"tall": wanted_tall() if _done != null else 0.0,
		"moves": Array(moves),
		"listed": _list.button_pressed if _list != null else false,
		"remixed_from": store.remixed_from if store != null else "",
		"name": _name.text if _name != null else "",
		"author": _author.text if _author != null else "",
		"about": _about.text if _about != null else "",
		"tags": _tags.text if _tags != null else "",
		"made_with": store.made_with if store != null else "",
		"say_made": _say_made.text if _say_made != null and _wants(_say_made) else "",
		"made_with_shown": _say_made.button_pressed if _say_made != null else false,
		"kind": _kind_id() if _kind != null else "",
		"licence": _licence_id() if _licence != null else "",
		"note": _note.text if _note != null else "",
		"note_shown": _note.is_visible_in_tree() if _note != null else false,
		"version": version, "said": version_said,
		"tested": tested, "tested_said": tested_said, "tested_passed": Tested.passed(tested),
		"remixed_from_version": store.remixed_from_version if store != null else 0,
		"guidelines": guidelines_url(),
		"list_disabled": _list.disabled if _list != null else false,
		"credit_disabled": _credit.disabled if _credit != null else false,
		"young": _young.visible if _young != null else false,
		"unnamed": _unnamed.text if _unnamed != null and _unnamed.visible else "",
		"prompt": prompt.duplicate(), "prompt_said": prompt_said,
		"prompt_shown": _wants(_prompt_box) if _prompt_box != null else false,
		"prompt_in": _prompt_box.button_pressed if _prompt_box != null else false,
		"prompt_disabled": _prompt_box.disabled if _prompt_box != null else false,
		"enter_shown": _wants(_enter_row) if _enter_row != null else false,
		"enter_text": _enter.text if _enter != null else "",
		"enter_disabled": _enter.disabled if _enter != null else true,
		"enter_line": _enter_said.text if _enter_said != null and _wants(_enter_said) else "",
		"enter_said": enter_said, "entry": entry.duplicate(),
		"wip": wip, "talk": talk, "publish_text": _publish.text if _publish != null else "",
		"ask": {"state": ask_state, "said": ask_said, "thread": asked_thread.duplicate(),
			"question": _question.text if _question != null else "",
			"hint": _question.placeholder_text if _question != null else "",
			"about": _ask_about.text if _ask_about != null else "",
			"step": int(_asking.get("step", 0)), "parts": (_asking.get("parts", []) as Array).size()
				if _asking.get("parts") is Array else 0,
			"disabled": _ask.disabled if _ask != null else true},
		"progress_disabled": _progress.disabled if _progress != null else true}


## Escape closes it, like the other panels.
func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and (event as InputEventKey).pressed \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		visible = false
		get_viewport().set_input_as_handled()
