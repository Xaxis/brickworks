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
## link, Enter for the month's challenge and Ask the builders, eight at
## most; the rest of the form (who made it, about, tags, kind, licence, what
## changed, Share progress, how it was built for the challenge, the link's
## motion, the embed, Open and Unpublish) is behind More options, the same
## controls holding the same values.
##
## And on the design system (2026-12-06, panels; docs/APP_DESIGN_SYSTEM.md):
## a BwDialog over the model, a sheet on a phone (BwPanel), its title row and
## its × the dialog's, Escape closing it as every panel. The model's picture
## at the top, then what Publish said and the link, the form on BwField, and
## at the foot the one primary, Publish (Sign in while nobody is), Share
## progress beside it; on a phone stacked a finger tall. Every look is a role
## of the theme. Its first open drew in 5.0 s at a desk, the assistant's Style
## compiled for the kind's guess (ModelKinds now reads StyleWords) and its own
## script in the press (Main._warm_panels compiles it while the app idles):
## now under 300 ms.
##
## Asked from here, a model that must be published first goes up without
## its steps worked out and tested (2026-12-05, sharefull): that work held
## the question "Asking…" for over a minute on a phone, under "Working out
## its steps for the link, and testing it". The link's viewer works its steps
## out as it opens, as it does for any link that carries none, and the next
## Publish carries them and tests it. The status line says "Asking in Talk…"
## from the press, and a question not asked says why in words.
##
## And one job (2026-12-08, uxaudit3 #4): Full's few are the picture, the name,
## List it in the gallery and Publish, with the link and Copy link once there
## is one. The month's challenge and Ask the builders are under More options
## with the rest; its heading is in the one heading role, and the guidelines'
## link is a word of its sentence, so the foot is whole at 390 and at 1024.
##
## Beside Publish, the community guidelines (2026-10-18, web/guidelines.html):
## publishing means agreeing to them. And for an account that said it is
## under 13 (Account.over_13, supabase/trust.sql), List it in the gallery and
## Show who made it are off, with a line saying why; sharing by link is as
## it is for anyone. The server refuses both for such an account too.
##
## And where the link is made, the ask for the account (growthA, 2026-12-16;
## uxaudit14 #1 and #7): under the link, "Email me when someone opens it or
## makes their own version" with an email field, the account's door with the
## code already sent, and the link the account's once they are in
## ([method _make_watch]). A link listed nowhere is said once, "Anyone with
## this link can open it.", and its Hero picture and the guidelines' line are
## under More options, the room under the link the ask's.
class_name SharePanel
extends PanelContainer

## A question was asked in Talk (Ask the builders): [param said] is the
## server's answer, {thread, ask, path, url, every}.
signal asked(said: Dictionary)
## The height the panel wants has changed (Simple's few controls, or all of
## them): Main lays it out again at [method wanted_tall].
signal relaid

## Its width at most at a desk (BwPanel): the picture, and the form's fields
## a line each.
const WIDE := 540.0
## Told to the page when a model copied from a link is published, with an
## account or none: the person a link reached shared their own version
## (web/tally.js STUDIO_ACTS; loop2).
const COPY_SHARED := "studio.copy_shared"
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
## Sign in to publish, shown while nobody is: the door (Account.ask_for),
## saying what the account gives. Share said "Sign in to Brickworks to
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
## heroshot: the model's Hero picture as it is now, or null (main's
## hero_of_model): the link's picture when there is one. And one drawn now,
## at a size (main's draw_hero), for Use a Hero picture when there is none.
var hero_of: Callable = Callable()
var draw_hero: Callable = Callable()
## The Hero the link goes with, or null for the window's picture (Picture).
var _hero_used: Image = null
var _hero_button: Button
## The Hero is drawn at the card's shape, this much bigger than the card.
const HERO_OVER := 1.6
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
## "LDraw model by Orion Pobursky, CCAL 2.0: someone else's model…", under the
## name while the model is ([method _theirs]).
var _modelled: Label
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
var _note_label: Control
var _note: LineEdit
## The version the link is at after the last publish, and what the server
## said changed in it.
var version: int = 0
var version_said: String = ""
## Said to an account under 13, under the box it cannot tick.
var _young: Label
## "Publishing means you agree to the guidelines.", the link inside its
## sentence; the whole line opens them.
var _guidelines: RichTextLabel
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
var _opens_row: Control
var _opens: OptionButton
var _copy_link: Button
var _copy_embed: Button
## See its page, a link under the link's line.
var _open_link: LinkButton
var _unpublish: Button

## Whether Simple's controls are in use (Main: its layer), asked as the panel
## opens and when the layer changes under it (follow_layer).
var simple: Callable = Callable()
## Invite to build (uxfixJ, uxaudit5 item 7): Build together from Share, as
## Figma's Share invites people into the file. [member together_now] says
## whether a session is live and how many others are in it ({live, others}),
## asked as the panel opens; pressed, [signal invite_wanted] (Main starts the
## session, or shows the one live, in its tab). Hidden in Simple, which has no
## Build together.
var together_now: Callable = Callable()
signal invite_wanted
var _invite_row: HBoxContainer
var _invite_icon: TextureRect
var _invite_said: Label
var _invite: Button
## Laid out as Simple's: Full's other controls behind More options.
var _compact: bool = false
## More options opened, for the model it was opened on: kept while that model
## is shown, closed again for another.
var _more: bool = false
var _more_button: Button
var _intro: Label
var _scroll: ScrollContainer
## The form, scrolling inside the dialog over its foot, which stays: on a
## phone on its side Full's form, its acts and Ask the builders were 433
## units of a screen 390 tall.
var _whole: ScrollContainer
## The link in words, in Simple's place of the field Full shows it in.
var _link_said: Label
## Full's controls alone: in Simple shown only once More options is open.
var _full_only: Array[Control] = []
## The rest of Full's form, behind Full's own More options (sharefull): who
## made it, what it is, the licence, what changed, Share progress, how it was
## built for the challenge, and the link's motion, embed, Open and Unpublish.
## Every one is in _full_only too: Simple shows fewer still.
var _more_only: Array[Control] = []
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
## The scroll's column and the form in it.
var _column: VBoxContainer
var _form: VBoxContainer
## Full's row of the link and Copy link.
var _copy_row: HBoxContainer
## Simple's Copy link, across the sheet under the link's words.
var _copy_simple: Button
## The fields round the name, the credit, the licence (its words as its help).
var _name_field: BwField
var _author_field: BwField
## A remix's thanks line (hostdesk, api/_remix.js): one line its maker writes as it is
## published, shown under its credit on its page and in the original's Remixes,
## and told to whoever made the original. Shown for a remix alone.
var _thanks: LineEdit
var _thanks_field: BwField
## Send thanks: the line kept for a remix whose link is made already (api/share.js op=thanks).
var _thanks_send: Button
## A Send thanks on its way: Enter again, or the button, sends nothing more.
var _thanks_sending: bool = false
var _licence_field: BwField
## The model at the top, as it will be seen, and its card.
var _shot_card: PanelContainer
var _shot: TextureRect
## The model's revision the picture is of: drawn again when it changed.
var _shot_for: int = -1
## The foot under the scroll, its row of acts and the room in that row.
var _foot: VBoxContainer
var _answers: BoxContainer
var _answers_gap: Control
## The picture's height, and About's box's.
const SHOT_TALL := 168.0
const SHOT_TALL_PHONE := 132.0
const ABOUT_TALL := 66.0
const INTRO := "A link anyone can open, with no account: the model in 3D, its building steps, the booklet " \
	+ "and the parts list. It is a copy as it is now; publish again to update it."
const INTRO_SIMPLE := "A link anyone can open, with no account."
## Signed out, the panel's first line says exactly what Share it does (uxfixW).
const INTRO_GUEST := "A link anyone with it can open. Not listed anywhere."
## And once its link is made, the one line that says it (uxaudit14 #7): the
## intro gave way to it. It said the link twice, "A link anyone with it can
## open. Not listed anywhere." over "Shared at this link, 8 parts: anyone with
## it can open it, and it is listed nowhere. Copy it and send it."
const GUEST_LINK := "Anyone with this link can open it."
const GUEST_UPDATED := "Updated: anyone with this link can open it."

## Under the made link, the line that asks for the account where people share
## (growthA; uxaudit14 #1, its one change): the sharer was told nothing when
## their friend opened the link or made their own version, and "1 view · 1
## remix" was shown only in the browser that made it. Signed out, an email
## field and Email me, which goes through the app's one door with that
## address's code already sent (Account.ask_for "watch"), and once they are
## in the link is the account's (api/share.js ?op=watch with this browser's
## claim, unlisted_links.claimed_by) and the mail is on; signed in, one press.
## Hidden with no link up, in a Build together session, and where the
## deployment has no such mail ([member _watch_closed]).
const WATCH_ASK := "Email me when someone opens it or makes their own version"
const WATCH_ON := "On: we email you at %s when someone opens it or makes their own version."
const WATCH_TIP := "One email when someone first opens your link or makes their own version of it, at most " \
	+ "one a day for each link. Every email has a link to stop them."
var _watch_box: VBoxContainer
var _watch_said: Label
var _watch_row: HBoxContainer
var _watch_email: LineEdit
var _watch_go: Button
var _watch_off: LinkButton
## What the line offers now: "" (nothing), "ask" (signed out: the field and
## Email me), "offer" (signed in: one press), "on" (the mail is on).
var watch_state: String = ""
## The deployment has no such mail (503, or ready false): not offered again.
var _watch_closed: bool = false
## "link|account" the server's answer is for, whether that account owns the
## link, whether the mail is on, and to which address.
var _watch_for: String = ""
var _watch_owned: bool = false
var _watch_on: bool = false
var _watch_address: String = ""
## Asking the server or turning it on or off now; and what went wrong last.
var _watch_asking: String = ""
var _watch_busy: bool = false
var _watch_trouble: String = ""

## The ask at a member's first public act (commfixA, uxaudit16 #1): under
## List it in the gallery while it is ticked, for an account never asked, a
## box ticked for them. Its answer goes with Publish (api/share.js
## responses_mail); the line under the link then says what is on, with Turn
## off. Nobody is mailed who was not asked: an account asked before, or with
## any of the three on already, is not asked again.
const MAIL_ASK := "Email me once a day when someone comments, makes their own version or follows me"
const MAIL_TIP := "At most one email a day, and only when something came back. Every email has a link to stop " \
	+ "them, and Settings on brickworks.diy changes what they tell of."
const MAIL_ON := "On: once a day we email you at %s when someone comments, makes their own version or follows you."
const MAIL_OFF := "Off: no emails about what comes back. Settings on brickworks.diy turns them on."
var _mail_ask: CheckBox
var _mail_box: VBoxContainer
var _mail_said: Label
var _mail_off: LinkButton
## The ask as the server said it for the account: "" (not asked yet), "ask"
## (never answered: the box is offered), "on", "off", or "closed" (this
## deployment has none). [_mail_for] the account it is for.
var mail_state: String = ""
var _mail_for: String = ""
var _mail_address: String = ""
var _mail_asking: String = ""
## The account whose ask could not be read at this opening: asked again at the
## next open, not at once. Asked again at once, a failed answer asked again in
## the same breath, without end: offline, a request a frame for as long as the
## panel stood, and where the answer came back at once (first_build_probe's
## stand-in) the stack ran out and the run died.
var _mail_missed: String = ""
var _mail_busy: bool = false
## Answered in this panel: the line under the link says what is on.
var _mail_told: bool = false
## The founding builder's number this panel's publish was told (api/share.js
## founder), said in the status with the way to the founders' wall.
var founder: int = 0
var _founder_link: LinkButton
## The month open now that this publish may enter in one tap (challengedoor,
## api/share.js month): {id, title, words?, ends_on, page}, {} for none. Its
## row stands under what Publish said, where the person is looking: Enter it
## in <month>, and how it was built where the assistant is on. Shown for a
## copy of a week's template too, which publishing entered in the week: one
## model may be in both (Wheels and It moves, docs/CHALLENGES.md).
var month_offer: Dictionary = {}
var _month_row: HBoxContainer
var _month_enter: Button
var _month_way: OptionButton
## What the month's press does, said under it before it does it (its name
## goes on it; or that it publishes again first).
var _month_said: Label
## The press asked for more than the link as published (its name is not on
## it, it is not listed, or it changed since): More options is open, and the
## next press publishes again as it is now with the name, then enters.
var _month_confirm: bool = false
## Whether the link as last published has its designer's name on it, which
## an entry needs (else the offer publishes it again with the name first).
var _published_credited: bool = false

## Signed out: Share it, the one primary, makes an unlisted link from this
## browser with no account (uxfixW, uxaudit10's eleventh line; api/share.js
## ?op=unlisted). The gallery and a name on the link still need the account
## and the age question: one line under the link says so and is the door.
var _share_guest: Button
var _list_sign_in: LinkButton
## The deployment said sharing with no account is not open there (503, its
## SQL not applied): Sign in to publish is the door again, as before.
var _guest_closed: bool = false
## While a quick publish takes its pictures: its card cut from the one take.
var _quick_pictures: bool = false

## After the link (uxaudit11 #3): while the link holds the model as it is,
## the one primary is Send, the device's own share sheet (navigator.share,
## as the site's pages offer it) where a finger works the panel and the
## browser has one, else Copy link; Done beside it puts the panel away.
## Update the link (Publish's, or Share it's) is the primary again only once
## the model, or what the form sends of it, has changed since this panel
## published it. It was the primary the moment the link came, though nothing
## had changed, and on a phone the only way on was Copy link, another app,
## paste.
var _send: Button
var _done: Button
## What this panel last published, for [method _link_now]: the model as it
## was when the publish began (its world, that world's generation and its
## BrickWorld.model_revision), and the form's values as the link then had
## them ([method _form_now]); [] before it has published.
var _published_model: Array = []
var _published_form: Array = []
## The link whose listing the person came back signed in to make, through
## List it in the gallery: sign in ([method _list_through_door]): its tick
## kept so against the account's list read back meanwhile ([method
## _check_link]), which has the link unlisted until Update the link lists it.
## "" once that publish is done or the person ticks or unticks it themselves.
var _listing_asked: String = ""
## The link whose List it in the gallery the person ticked or unticked since
## the panel opened: the account's list read back after it ([method
## _check_link], slow on a loaded network) leaves their choice. Unticked a
## moment after opening, the box was ticked again by that answer and Update
## the link listed it again (commfixA, share_flow on a relay, 12-19).
var _list_chosen_for: String = ""
## How many times the account's list was read back for the link shown
## (page_state's link_checks): a check tells whether it answered after a press.
var link_checks: int = 0
## What [method _follow_send] last laid the foot out for ([method _link_now]).
var _send_for: String = "-"
## Whether the browser has a share sheet (navigator.share): -1 not asked yet.
static var _sheet_known: int = -1
const SEND_TIP := "Opens your device's share sheet with the link: a chat, a message, an email"
## navigator.share with the link's name and address, its answer kept on the
## page (window.brickworksShareSent: sent, closed or failed) for the panel to
## read; false when the browser refused it at once. Its own name: Send it
## back's (Main) keeps its own answers in window.brickworksSent.
const SEND_JS := "(function(t,u){window.brickworksShareSent='';try{navigator.share({title:t,url:u}).then(" \
	+ "function(){window.brickworksShareSent='sent'},function(e){window.brickworksShareSent=(e&&e.name==='AbortError')" \
	+ "?'closed':'failed'});return true}catch(e){return false}})(%s,%s)"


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

	# A dialog's body (BwPanel): the form scrolls, its foot (what publishing
	# agrees to, Share progress and Publish) stays under it, where it can be
	# pressed in any window. Every look is a role of the app's theme.
	var outer := VBoxContainer.new()
	outer.theme_type_variation = &"DialogColumn"
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(outer)
	_whole = BwScroll.new()
	_whole.name = "share_whole"
	_whole.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_whole.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_whole)
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_whole.add_child(column)
	_column = column

	# The model at the top, as it will be seen: drawn by Picture from where
	# the view looks, a few frames after the panel opens (_show_picture).
	_shot_card = PanelContainer.new()
	_shot_card.theme_type_variation = &"Card"
	_shot_card.custom_minimum_size.y = SHOT_TALL
	# A finger drawn up from the picture, or a wheel turned over it, scrolls
	# the form, as from anywhere else on it: a card takes every press for
	# itself, and on a 390 phone the question box, below the form's fold,
	# could not be reached (sharesimple at webkit_390).
	_shot_card.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(_shot_card)
	_shot = TextureRect.new()
	_shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_shot.accessibility_name = "The model as the link shows it"
	_shot_card.add_child(_shot)
	# heroshot: a picture worth posting for the link, when the model has no
	# Hero of its own: Render's Hero drawn here, in place of the window's.
	_hero_button = Button.new()
	_hero_button.name = "UseHero"
	_hero_button.text = "Use a Hero picture"
	_hero_button.theme_type_variation = &"SecondaryButton"
	_hero_button.tooltip_text = HERO_TIP
	_hero_button.focus_mode = Control.FOCUS_NONE
	_hero_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hero_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_hero_button.visible = false
	_hero_button.pressed.connect(_use_hero)
	column.add_child(_hero_button)
	_intro = _line(INTRO_SIMPLE, 13, 1.0)
	_intro.tooltip_text = INTRO
	_intro.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(_intro)
	_make_invite(column)

	var form := VBoxContainer.new()
	form.theme_type_variation = &"DialogColumn"
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(form)
	_form = form
	_scroll = _whole

	_name = LineEdit.new()
	_name.placeholder_text = "What is it called?"
	_name.max_length = 80
	_name.text_submitted.connect(func(_text: String) -> void: publish())
	_name.text_changed.connect(func(_text: String) -> void:
		_name_typed = true
		_guess_kind())
	_name_field = BwField.of("Name", _name)
	form.add_child(_name_field)
	# Whose model it is, when it is somebody else's from the Library (a
	# Library open, or a file from disk matched to one: Main._credit_from_disk),
	# in Simple and Full alike, above every way of listing it (_follow_theirs).
	_modelled = _line("", 12, 0.85)
	_modelled.name = "share_modelled_by"
	_modelled.visible = false
	form.add_child(_modelled)

	_credit = CheckBox.new()
	_credit.text = "Show who made it"
	_credit.focus_mode = Control.FOCUS_NONE
	_credit.toggled.connect(func(on: bool) -> void:
		_show(_author_field, on)
		if on and _author.text.is_empty():
			_suggest_author()
		_follow_unnamed())
	_credit.pressed.connect(func() -> void: _credit_chosen = true)
	form.add_child(_credit)
	_author = LineEdit.new()
	_author.placeholder_text = "The name to credit"
	_author.max_length = 60
	_author_field = BwField.of("Credit to", _author)
	form.add_child(_author_field)
	_show(_author_field, false)
	_thanks = LineEdit.new()
	_thanks.placeholder_text = "Thanks to its maker for… (optional)"
	_thanks.max_length = 140
	_thanks.tooltip_text = "Shown on both pages, under this remix's credit and in the original's Remixes, " \
		+ "and told to whoever made the original."
	_thanks_field = BwField.of("Thanks line", _thanks, "Shown on both pages")
	_show(_thanks_field, false)
	# Once its link is made (Share makes it in the press), the line goes by itself, with no new version.
	_thanks_send = Button.new()
	_thanks_send.text = "Send thanks"
	_thanks_send.theme_type_variation = &"SecondaryButton"
	_thanks_send.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_thanks_send.pressed.connect(send_thanks)
	_thanks.text_submitted.connect(func(_text: String) -> void:
		if _thanks_send.visible:
			send_thanks())
	_thanks.text_changed.connect(func(_text: String) -> void: _follow_thanks())
	_show(_thanks_send, false)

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
	_list.toggled.connect(func(_on: bool) -> void:
		_follow_prompt()
		_follow_unnamed()
		_follow_quiet())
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
		_listing_asked = ""
		_list_chosen_for = store.share_id if store != null else ""
		_credit_listed())
	form.add_child(_list)
	# Listed with Show who made it unticked, it is in the gallery with no
	# name: on no profile and in no follower's feed, which nothing said
	# (feedself, 2026-11-26). Said under the two while it is so.
	_unnamed = _line("Listed without your name, it will not be on your profile or in your followers' feeds.", 11, 0.7)
	_unnamed.visible = false
	form.add_child(_unnamed)
	# The ask at the first public act (commfixA): ticked, sent with Publish.
	_mail_ask = CheckBox.new()
	_mail_ask.name = "share_mail_ask"
	_mail_ask.text = MAIL_ASK
	_mail_ask.tooltip_text = MAIL_TIP
	_mail_ask.button_pressed = true
	_mail_ask.focus_mode = Control.FOCUS_NONE
	_mail_ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(_mail_ask)
	_show(_mail_ask, false)
	# Under it: an entry is a gallery model, so it is ticked only with it.
	_prompt_box = CheckBox.new()
	_prompt_box.tooltip_text = "Shown in the gallery, it enters this week's quick build"
	_prompt_box.focus_mode = Control.FOCUS_NONE
	_prompt_box.toggled.connect(func(on: bool) -> void: _prompt_in = on)
	form.add_child(_prompt_box)
	_show(_prompt_box, false)
	# Off unless ticked: how it was made is the builder's to say. After the
	# quick build's box, which belongs to List it in the gallery.
	_say_made = CheckBox.new()
	_say_made.tooltip_text = "Its page and the gallery say so. Unticked, nothing on the site says how it was made."
	_say_made.focus_mode = Control.FOCUS_NONE
	form.add_child(_say_made)
	_show(_say_made, false)
	_young = _line("The gallery and a name shown on a link are for people 13 and over. "
		+ "Anyone you send the link to can open it all the same.", 11, 0.7)
	_young.visible = false
	form.add_child(_young)

	_about = TextEdit.new()
	_about.placeholder_text = "What it is, how it goes together, what you would change."
	_about.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_about.custom_minimum_size = Vector2(0, ABOUT_TALL)
	_about.text_changed.connect(func() -> void:
		# Kept to what the server keeps, as it is typed.
		if _about.text.length() > MOST_ABOUT:
			_about.text = _about.text.left(MOST_ABOUT)
			_about.set_caret_column(_about.get_line(_about.get_line_count() - 1).length())
			_about.set_caret_line(_about.get_line_count() - 1)
		_guess_kind())
	var about_said: BwField = BwField.of("About it", _about, "Shown on its page")
	form.add_child(about_said)

	var pair := HBoxContainer.new()
	pair.theme_type_variation = &"ButtonRow"
	form.add_child(pair)
	_tags = LineEdit.new()
	_tags.placeholder_text = "castle, tower, wizard"
	_tags.max_length = 200
	_tags.tooltip_text = "Up to eight, between commas. Anyone can find it by them in the gallery."
	_tags.text_changed.connect(func(_text: String) -> void: _guess_kind())
	var tag_side: BwField = BwField.of("Tags", _tags)
	tag_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag_side.size_flags_stretch_ratio = 1.4
	pair.add_child(tag_side)
	_kind = OptionButton.new()
	_kind.focus_mode = Control.FOCUS_NONE
	_kind.add_item("Not said")
	for kind: Array in ModelKinds.KINDS:
		_kind.add_item(str(kind[1]))
	_kind.tooltip_text = "What the gallery files it under. A guess from its name and tags: change it if it is wrong."
	_kind.item_selected.connect(func(_at: int) -> void: _kind_chosen = true)
	var kind_side: BwField = BwField.of("Kind", _kind)
	kind_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair.add_child(kind_side)

	_licence = OptionButton.new()
	_licence.focus_mode = Control.FOCUS_NONE
	for licence: Array in LICENCES:
		_licence.add_item(str(licence[1]))
	_licence.item_selected.connect(func(_at: int) -> void: _say_licence())
	_licence_field = BwField.of("Licence", _licence)
	form.add_child(_licence_field)
	_say_licence()

	_note = LineEdit.new()
	_note.placeholder_text = "Fixed the roof; the door opens now"
	_note.max_length = MOST_NOTE
	_note.tooltip_text = "Publishing again keeps the version before. Anyone can see what you say here " \
		+ "beside what changed, part by part and step by step."
	_note.text_submitted.connect(func(_text: String) -> void: publish())
	_note_label = BwField.of("What changed?", _note, "Shown with the new version")
	form.add_child(_note_label)
	_show_note(false)

	# The foot, under the scroll: what publishing agrees to, then Share
	# progress (secondary, left) and Publish (the one primary, right); on a
	# phone stacked, Publish first (_lay_out).
	_foot = VBoxContainer.new()
	_foot.theme_type_variation = &"FieldColumn"
	outer.add_child(_foot)
	var acts := BoxContainer.new()
	acts.theme_type_variation = &"ButtonRow"
	_answers = acts
	_publish = Button.new()
	_publish.text = "Publish"
	_publish.theme_type_variation = &"PrimaryButton"
	_publish.pressed.connect(func() -> void: publish(false))
	_progress = Button.new()
	_progress.text = "Share progress"
	_progress.theme_type_variation = &"SecondaryButton"
	_progress.tooltip_text = "Publish this version as work in progress: listed with your name, in your " \
		+ "followers' feeds and in its own Talk thread, kept out of Top and the challenges until you " \
		+ "publish it as finished."
	_progress.pressed.connect(func() -> void: publish(true))
	_sign_in = Button.new()
	_sign_in.text = "Sign in to publish"
	_sign_in.name = "share_sign_in"
	_sign_in.theme_type_variation = &"PrimaryButton"
	_sign_in.tooltip_text = "Sign in or make an account with your email: a link needs one, a look at it does not"
	_sign_in.visible = false
	# The door is the app's (Account.ask), under this dialog: the panel goes
	# first, one surface at a time, and comes back once they are in, Publish
	# where Sign in to publish was.
	_sign_in.pressed.connect(func() -> void: _door("publish"))
	# Signed out: the link at once, from this browser, listed nowhere.
	_share_guest = Button.new()
	_share_guest.text = "Share it"
	_share_guest.name = "share_unlisted"
	_share_guest.theme_type_variation = &"PrimaryButton"
	# The desktop app is no browser (desktopback, 12-13).
	_share_guest.tooltip_text = "Makes a link anyone with it can open, from this browser, with no account. " \
		+ "It is listed nowhere." if OS.has_feature("web") else "Makes a link anyone with it can open, " \
		+ "from this computer, with no account. It is listed nowhere."
	_share_guest.visible = false
	_share_guest.pressed.connect(func() -> void: publish(false))
	# After the link, while it holds the model as it is: Send (Copy link at a
	# desk) the one primary and Done beside it (uxaudit11 #3, _follow_send).
	_send = Button.new()
	_send.name = "share_send"
	_send.text = "Copy link"
	_send.tooltip_text = "Put the link on the clipboard"
	_send.theme_type_variation = &"PrimaryButton"
	_send.visible = false
	_send.pressed.connect(_send_the_link)
	_done = Button.new()
	_done.name = "share_finish"
	_done.text = "Done"
	_done.tooltip_text = "Put the panel away: the link is kept with the model"
	_done.theme_type_variation = &"SecondaryButton"
	_done.visible = false
	_done.pressed.connect(func() -> void: visible = false)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_answers_gap = gap
	for act: Control in [_progress, gap, _sign_in, _done, _share_guest, _publish, _send]:
		acts.add_child(act)
	# What publishing agrees to, where it is agreed to: just over Publish,
	# the link inside its sentence. A label and a link side by side drew the
	# link a line above its words on a phone and a tablet, where the link
	# was made a finger tall and drew its word at its top (uxaudit3 #4). One
	# line of words now, in the field help's colour and size, its link
	# underlined; the whole line is the finger's target and opens them.
	_guidelines = RichTextLabel.new()
	_guidelines.name = "share_guidelines"
	_guidelines.bbcode_enabled = true
	_guidelines.fit_content = true
	_guidelines.scroll_active = false
	_guidelines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guidelines.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_guidelines.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_guidelines.accessibility_name = "The community guidelines"
	_guidelines.gui_input.connect(func(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press != null and press.button_index == MOUSE_BUTTON_LEFT and not press.pressed:
			_guidelines.accept_event()
			Outside.open_link(guidelines_url()))
	_guidelines.theme_changed.connect(_say_agree)
	_foot.add_child(_guidelines)
	_say_agree()
	_foot.add_child(acts)

	# Simple's: the rest of Full's form, the same controls, one tap away; a
	# quiet row across the sheet, its chevron saying which way it opens.
	_more_button = Button.new()
	_more_button.name = "share_more"
	_more_button.text = "More options"
	_more_button.theme_type_variation = &"QuietButton"
	_more_button.focus_mode = Control.FOCUS_NONE
	_more_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_more_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more_button.visible = false
	_more_button.pressed.connect(func() -> void: show_more(not _more))
	column.add_child(_more_button)

	# Enter the month's challenge: one press more than Publish, and only
	# while its rules pass on the model (_follow_enter). Under More options
	# with Ask the builders (uxaudit3 #4): Share is the picture, the name,
	# List it in the gallery and Publish, one job; in the foot beside Publish
	# the challenge made three jobs of it, and on a phone its foot ran out of
	# room. Opened, More options lays them under its button, in the scroll.
	_enter_row = HBoxContainer.new()
	_enter_row.theme_type_variation = &"ButtonRow"
	column.add_child(_enter_row)
	_show(_enter_row, false)
	_enter = Button.new()
	_enter.theme_type_variation = &"SecondaryButton"
	_enter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enter.focus_mode = Control.FOCUS_NONE
	_enter.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_enter.clip_text = true
	_enter.tooltip_text = "Lists it in the gallery with your name on it, publishes it and enters it"
	_enter.pressed.connect(publish_and_enter)
	_enter_row.add_child(_enter)
	_way = OptionButton.new()
	_way.theme_type_variation = &"FieldOption"
	_way.focus_mode = Control.FOCUS_NONE
	_way.add_item("Built by hand")
	_way.set_item_metadata(0, "hand")
	_way.add_item("Built with the assistant")
	_way.set_item_metadata(1, "assistant")
	_way.tooltip_text = "How it was built: the challenge judges the two apart"
	_enter_row.add_child(_way)
	_enter_said = _line("", 11, 0.75)
	column.add_child(_enter_said)
	_show(_enter_said, false)
	# Ask the builders: the open step, its question in Talk. Headed in the
	# one heading role, as every section of a panel is: it was the only
	# heading in the app in capitals.
	var ask_head: Label = Label.new()
	ask_head.text = "Ask the builders"
	ask_head.theme_type_variation = &"SectionHeader"
	column.add_child(ask_head)
	_ask_about = _line("", 11, 0.7)
	column.add_child(_ask_about)
	var ask_row := HBoxContainer.new()
	ask_row.theme_type_variation = &"ButtonRow"
	column.add_child(ask_row)
	_question = LineEdit.new()
	_question.placeholder_text = "What are you stuck on?"
	_question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_question.text_submitted.connect(func(_text: String) -> void: ask_builders())
	# Read from its start once let go: a box shows the end of what was typed,
	# and on a phone the question read "es the white 1 x 2 go at this step?"
	# all the while it was asked (APP_UX13).
	_question.focus_exited.connect(func() -> void: _question.caret_column = 0)
	ask_row.add_child(_question)
	_ask = Button.new()
	_ask.text = "Ask in Talk"
	_ask.theme_type_variation = &"SecondaryButton"
	_ask.focus_mode = Control.FOCUS_NONE
	_ask.tooltip_text = "Post the question in Talk's Help, with the model in 3D at this step and the " \
		+ "parts you picked lit. Builders answer on the parts, and the answers light them here."
	_ask.pressed.connect(ask_builders)
	ask_row.add_child(_ask)
	_ask_open = LinkButton.new()
	_ask_open.text = "Open the thread"
	_ask_open.tooltip_text = "Open the question's thread in Talk"
	column.add_child(_ask_open)
	_show(_ask_open, false)
	_ask_open.pressed.connect(func() -> void:
		if asked_thread.has("url"):
			Outside.open_link(str(asked_thread["url"])))

	# What Publish said and the link it made, under the model's picture:
	# what the one primary act gives, the first thing read once it is done.
	_status = _line("", 13, 0.85)
	column.add_child(_status)
	column.move_child(_status, _intro.get_index() + 1)

	_link_box = VBoxContainer.new()
	_link_box.theme_type_variation = &"FieldColumn"
	_link_box.visible = false
	column.add_child(_link_box)
	column.move_child(_link_box, _status.get_index() + 1)
	# A remix's thanks line and Send thanks under its link (hostdesk): read as
	# the link comes, on a phone's sheet too, not below the form's fold.
	column.add_child(_thanks_field)
	column.move_child(_thanks_field, _link_box.get_index() + 1)
	column.add_child(_thanks_send)
	column.move_child(_thanks_send, _thanks_field.get_index() + 1)
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	_link_box.add_child(row)
	_copy_row = row
	_link = LineEdit.new()
	_link.editable = false
	_link.selecting_enabled = true
	_link.accessibility_name = "The link"
	_link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_link)
	_copy_link = _small(row, "Copy link", "Put the link on the clipboard")
	_copy_link.theme_type_variation = &"SecondaryButton"
	_copy_link.pressed.connect(_copy_the_link)
	# Simple's: the link in words, Copy link under it across the sheet.
	_link_said = _line("", 13, 0.9)
	_link_said.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_link_said.visible = false
	_link_box.add_child(_link_said)
	_copy_simple = Button.new()
	_copy_simple.text = "Copy link"
	_copy_simple.tooltip_text = "Put the link on the clipboard"
	_copy_simple.theme_type_variation = &"SecondaryButton"
	_copy_simple.focus_mode = Control.FOCUS_NONE
	_copy_simple.visible = false
	_copy_simple.pressed.connect(_copy_the_link)
	_link_box.add_child(_copy_simple)
	# Still, or playing one of the model's motions: a model with none has
	# no choice to make.
	_opens = OptionButton.new()
	_opens.focus_mode = Control.FOCUS_NONE
	_opens.tooltip_text = "Open the link with one of the model's motions playing"
	_opens.item_selected.connect(func(index: int) -> void:
		playing = str(_opens.get_item_metadata(index))
		_say_link())
	_opens_row = BwField.of("Opens", _opens)
	_link_box.add_child(_opens_row)
	_show(_opens_row, false)
	var quiet := HBoxContainer.new()
	quiet.theme_type_variation = &"ButtonRow"
	_link_box.add_child(quiet)
	_copy_embed = _small(quiet, "Copy embed code", "An iframe of the model's card, for a blog or a forum")
	_copy_embed.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(embed)
		_status.text = "The embed code is on the clipboard: paste it into the page's HTML.")
	# See its page: the link's page in a new tab, as anyone with it sees it, a
	# link under the link's own line in every layout (firstshare: it was Open,
	# behind More options). Its designer's visit there also records the
	# turning clip the link's preview plays in a chat (web/model-page.js
	# clipOwn).
	var see := LinkButton.new()
	see.name = "share_see_page"
	see.text = "See its page"
	see.tooltip_text = "Open the model's page in a new tab, as anyone with the link sees it"
	see.focus_mode = Control.FOCUS_NONE
	see.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	see.pressed.connect(func() -> void: Outside.open_link(link()))
	_link_box.add_child(see)
	_link_box.move_child(see, _copy_simple.get_index() + 1)
	_open_link = see
	# The ask, the first line under the link and its Copy link (growthA).
	_make_watch()
	_link_box.move_child(_watch_box, _copy_simple.get_index() + 1)
	# What the ask's answer turned on, under the link's own mail (commfixA).
	_make_mail()
	_link_box.move_child(_mail_box, _watch_box.get_index() + 1)
	# A founding builder's number, said in the status, and the wall it is on.
	_founder_link = LinkButton.new()
	_founder_link.name = "share_founder"
	_founder_link.text = "See the founders' wall"
	_founder_link.tooltip_text = "The first 100 builders who make something public, on brickworks.diy/village"
	_founder_link.focus_mode = Control.FOCUS_NONE
	_founder_link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_founder_link.visible = false
	_founder_link.pressed.connect(func() -> void:
		Outside.open_link(Deployment.api_base() + "/village#founders-h"))
	_status.get_parent().add_child(_founder_link)
	_status.get_parent().move_child(_founder_link, _status.get_index() + 1)
	# The month offered where it was published (challengedoor): one tap, its
	# group asked beside it where the assistant is on.
	_month_row = HBoxContainer.new()
	_month_row.theme_type_variation = &"ButtonRow"
	_month_row.visible = false
	_month_enter = Button.new()
	_month_enter.theme_type_variation = &"SecondaryButton"
	_month_enter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_month_enter.focus_mode = Control.FOCUS_NONE
	_month_enter.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_month_enter.clip_text = true
	_month_enter.tooltip_text = "Enters it in this month's challenge with your name on it: its page shows it at once"
	_month_enter.pressed.connect(enter_month)
	_month_row.add_child(_month_enter)
	_month_way = OptionButton.new()
	_month_way.theme_type_variation = &"FieldOption"
	_month_way.focus_mode = Control.FOCUS_NONE
	_month_way.add_item("Built by hand")
	_month_way.set_item_metadata(0, "hand")
	_month_way.add_item("Built with the assistant")
	_month_way.set_item_metadata(1, "assistant")
	_month_way.tooltip_text = "How it was built: the challenge judges the two apart"
	_month_row.add_child(_month_way)
	_status.get_parent().add_child(_month_row)
	_status.get_parent().move_child(_month_row, _founder_link.get_index() + 1)
	# What the press does, said under it before it does it.
	_month_said = _line("", 11, 0.75)
	_month_said.visible = false
	_status.get_parent().add_child(_month_said)
	_status.get_parent().move_child(_month_said, _month_row.get_index() + 1)
	# Signed out, under the link: the gallery and a name on it ask for the
	# account and the age question, as ever, in one line that is its door.
	_list_sign_in = LinkButton.new()
	_list_sign_in.name = "share_list_sign_in"
	_list_sign_in.text = "List it in the gallery: sign in"
	_list_sign_in.tooltip_text = "Listing it, or showing who made it, needs an account. Signing in here keeps " \
		+ "this link as yours."
	_list_sign_in.focus_mode = Control.FOCUS_NONE
	_list_sign_in.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_list_sign_in.visible = false
	_list_sign_in.pressed.connect(_list_through_door)
	_link_box.add_child(_list_sign_in)
	_link_box.move_child(_list_sign_in, see.get_index() + 1)
	var quiet_gap := Control.new()
	quiet_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quiet_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quiet.add_child(quiet_gap)
	_unpublish = _small(quiet, "Unpublish", "Take the model down. The link then says it is no longer shared.")
	_unpublish.pressed.connect(unpublish)

	# Full's alone, behind Simple's More options.
	_full_only = [_credit, _author_field, _prompt_box, _say_made, about_said, pair, _licence_field,
		_note_label, _progress, _enter_row, _enter_said, ask_head, _ask_about, ask_row,
		_ask_open, _link, _opens_row, _copy_embed, _unpublish, quiet]
	# Full's few (sharefull, then uxaudit3 #4): the picture, the name, List it
	# in the gallery (and this week's quick build under it), Publish, and the
	# link with Copy link and See its page once there is one. The rest is
	# here, the month's challenge and Ask the builders with it; the embed's
	# and Unpublish's row too, put away whole, not left an empty band.
	_more_only = [_credit, _author_field, _say_made, about_said, pair, _licence_field,
		_note_label, _progress, _enter_row, _enter_said, ask_head, _ask_about, ask_row, _ask_open,
		_way, _opens_row, _copy_embed, _unpublish, quiet]
	# The dialog's height follows what it shows (a link come, More options
	# opened): Main asks for wanted_tall again.
	column.minimum_size_changed.connect(func() -> void: relaid.emit())
	_foot.minimum_size_changed.connect(func() -> void: relaid.emit())
	# The line about a question follows the model while the panel is open.
	visibility_changed.connect(func() -> void: set_process(visible))
	set_process(false)


## "Publishing means you agree to the guidelines.", in the field help's
## colour and size as the theme has them now (light or dark, a desk's or a
## finger's), its link underlined in the words.
func _say_agree() -> void:
	if _guidelines == null:
		return
	var colour: Color = get_theme_color(&"font_color", &"FieldHelp")
	var size: int = get_theme_font_size(&"font_size", &"FieldHelp")
	_guidelines.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_guidelines.text = "[color=#%s][font_size=%d]%s [u]%s[/u].[/font_size][/color]" % [colour.to_html(),
		size, tr("Publishing means you agree to the"), tr("guidelines")]
	# Its tooltip said here too: with the line's own translation off, the
	# tooltip was drawn in English in every language (sharer_probe (f)).
	_guidelines.tooltip_text = tr("What may be shared here, credit and licences, and what gets a model taken out")


## Said again in the language chosen.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_say_agree()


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
	# The ask goes with the listing (commfixA).
	_follow_mail()


## The quick build's box as the gallery's stands: shown for a copy of an
## open prompt's template, ticked as the person left it while the model is
## listed, and unticked and greyed while it is not, for it cannot enter.
func _follow_prompt() -> void:
	if _prompt_box == null:
		return
	_show(_prompt_box, not prompt.is_empty())
	if prompt.is_empty():
		return
	_prompt_box.text = "Enters this week's quick build: %s" % SharedModels.worded(prompt, "title")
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
		Language.keep_name(SharedModels.worded(prompt, "title"))
	_follow_prompt()


## What the status line adds of a publish's answer about the quick build
## ([param said], api/share.js "prompt"): that it was entered, and where
## every entry is; or the server's words why it was not; or nothing.
static func entry_words(said: Variant) -> String:
	if not said is Dictionary:
		return ""
	var entry: Dictionary = said
	var title: String = SharedModels.worded(entry, "title") if entry.get("title") is String else ""
	if entry.get("entered") == true and not title.is_empty():
		var page: String = str(entry["page"]) if entry.get("page") is String else ""
		if not page.begins_with("https://"):
			return "Entered in this week's quick build: %s." % title
		return "Entered in this week's quick build: %s. Every entry is at %s." % [title,
			page.trim_prefix("https://")]
	if entry.get("entered") == false and entry.get("said") is String:
		return str(entry["said"]).strip_edges()
	return ""


## A line of words in the role its size was: a dialog's words (13 and up),
## or a field's quiet help under it.
func _line(text: String, size: int, _alpha: float) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"DialogBody" if size >= 13 else &"FieldHelp"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## A quiet act in [param row]: the link's embed, Open, Unpublish.
func _small(row: Container, words: String, tip: String) -> Button:
	var button := Button.new()
	button.text = words
	button.tooltip_text = tip
	button.theme_type_variation = &"QuietButton"
	button.focus_mode = Control.FOCUS_NONE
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
	if _column == null:
		return
	for control: Control in _full_only + _more_only:
		control.visible = _wants(control) and not _put_away(control)
	var simple_few: bool = _compact and not _more
	_link_said.visible = simple_few
	_say_link()
	_more_button.visible = true
	_more_button.text = "Fewer options" if _more else "More options"
	_more_button.tooltip_text = ("Who made it, what it is, tags, licence, work in progress, "
		+ "the challenge and Ask the builders") if _compact else ("Who made it, what it is, tags, licence, "
		+ "what changed, work in progress, the challenge, Ask the builders, and the link's embed, "
		+ "Open and Unpublish")
	_more_button.icon = _more_button.get_theme_icon(&"chevron_up" if _more else &"chevron_down", &"BwIcons")
	# Simple's own Copy link, Full's in its row with the link.
	_copy_simple.visible = _compact
	_copy_link.visible = not _compact
	_copy_row.visible = not simple_few
	_offer_hero()
	_follow_quiet()
	_said_or_not()
	_dress()
	relaid.emit()


## Laid out for the dialog it is in: on a phone's sheet the acts stacked a
## finger tall, Publish first; at a desk in a row, Share progress left and
## Publish right. One primary always: Sign in while nobody is, else Publish.
func _dress() -> void:
	var phone: bool = _on_phone()
	_answers.vertical = phone
	_answers.theme_type_variation = &"ButtonStack" if phone else &"ButtonRow"
	_answers_gap.visible = not phone
	# The primary first on a phone, last at a desk; Done the other end.
	var order: Array = [_send, _publish, _share_guest, _sign_in, _done] if phone \
		else [_sign_in, _done, _share_guest, _publish, _send]
	for at: int in order.size():
		_answers.move_child(order[at] as Control, at if phone else _answers.get_child_count() - order.size() + at)
	_list_sign_in.custom_minimum_size.y = BwTokens.CONTROL_TOUCH if phone or BwTheme.touch or BwTheme.surface_touch else 0.0
	_shot_card.custom_minimum_size.y = SHOT_TALL_PHONE if phone else SHOT_TALL
	# Its links a finger's height wherever a finger works it, as the touch
	# theme sizes the buttons beside them: "guidelines" was a word 58 by 15
	# under the thumb on a phone's sheet (dialogs_430), and on a tablet's
	# dialog after the sheet's alone was fixed (dialogs_1024).
	var finger: bool = phone or BwTheme.touch or BwTheme.surface_touch
	_ask_open.custom_minimum_size.y = BwTokens.CONTROL_TOUCH if finger else 0.0
	_open_link.custom_minimum_size.y = BwTokens.CONTROL_TOUCH if finger else 0.0
	# The sentence a finger tall, its words in its middle: the whole line is
	# the guidelines' target.
	_guidelines.custom_minimum_size.y = BwTokens.CONTROL_TOUCH if finger else 0.0
	_say_agree()
	# One primary: Publish signed in, Sign in to publish signed out, never both
	# shown (_signed_out); after the link, Send or Update the link (_follow_send).
	_publish.theme_type_variation = &"PrimaryButton"
	_follow_send()


## The on-screen keyboard up over a field typed in, and the sheet still too
## tall for what it leaves (BwDialog._above_keyboard): the picture put away
## while it is, so the field and Publish stand above the keys (dialogs_430,
## sharesimple: the buttons under the keyboard), and shown again after.
func squeeze_for_keyboard(on: bool) -> void:
	if _shot_card == null:
		return
	if on:
		_shot_squeezed = _shot_card.visible
		_shot_card.visible = false
		_hero_button.visible = false
	elif _shot_squeezed:
		_shot_card.visible = true
		_shot_squeezed = false
		_offer_hero()


var _shot_squeezed: bool = false


## Whether it is in a phone's sheet (BwPanel), laid out for a finger.
func _on_phone() -> bool:
	var held: BwPanel = BwPanel.of(self)
	return held != null and held.on_phone()


## The model as the link will show it, at the top: drawn once the panel is
## up (a frame or two after, so it opens at once), and again when the model
## changed since. None where nothing can be drawn (a headless run).
func _show_picture() -> void:
	if picture == null or store == null or store.world == null or not Picture.possible():
		_shot_card.visible = false
		_hero_button.visible = false
		return
	_shot_card.visible = true
	# heroshot: the model's Hero, when it has one, is what the link shows.
	var kept: Image = hero_of.call() as Image if hero_of.is_valid() else null
	if kept != null:
		_show_hero(kept)
		return
	_hero_used = null
	_hero_button.disabled = false
	_hero_button.text = "Use a Hero picture"
	_offer_hero()
	var revision: int = store.world.revision
	if revision == _shot_for and _shot.texture != null:
		return
	# Its card breathes in its place while the picture is taken (it was an
	# empty card for those frames), and the picture fades in over it.
	if _shot.texture == null:
		BwSkeleton.cover(_shot_card)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_visible_in_tree() or store.world.revision != revision:
		BwSkeleton.clear(_shot_card)
		return
	_shot_for = revision
	# The link's own picture (_pictures), at the card's shape and as tall as
	# the card here: framed to fill it, on its warm ground. It was the model
	# cut out at the card's own shape here, a picture no link ever showed.
	var shot: Image = await picture.take(_preview_size())
	if not is_instance_valid(_shot):
		return
	BwSkeleton.clear(_shot_card)
	if shot != null and not shot.is_empty():
		var fresh: bool = _shot.texture == null
		_shot.texture = ImageTexture.create_from_image(Picture.card_of(shot))
		if fresh:
			BwSkeleton.reveal(_shot)


## The link's picture's shape (CARD), as tall as the card at the top is in
## pixels here.
func _preview_size() -> Vector2i:
	var tall: int = maxi(roundi(_shot_card.size.y * Icons.density(self)), 48)
	return Vector2i(roundi(tall * float(CARD.x) / CARD.y), tall)


const HERO_TIP := ("Render's Hero, drawn now for the link: the Product look from three quarters, "
	+ "lit soft, on a floor that mirrors it")


## Use a Hero picture offered while the model has none and its picture is
## shown, in Full and behind Simple's More options: Simple's few controls
## stay its few (sharesimple).
func _offer_hero() -> void:
	if _hero_button == null:
		return
	_hero_button.visible = _hero_used == null and draw_hero.is_valid() and _shot_card.visible \
		and not (_compact and not _more) and not (account != null and store != null and _listed_nowhere() and not _more)


## [param hero] as the link's picture, at the top in place of the window's:
## cut round the model as the link's is (_pictures).
func _show_hero(hero: Image) -> void:
	_hero_used = hero
	_hero_button.visible = false
	_shot_for = -1
	BwSkeleton.clear(_shot_card)
	var fresh: bool = _shot.texture == null
	_shot.texture = ImageTexture.create_from_image(Picture.cut_to_model(hero, _preview_size()))
	if fresh:
		BwSkeleton.reveal(_shot)


## Use a Hero picture: Render's Hero drawn now at the card's shape, without
## its panel, and the link's picture from then on (and the model's Hero).
func _use_hero() -> void:
	if not draw_hero.is_valid() or store == null or store.world == null:
		return
	var revision: int = store.world.revision
	_hero_button.disabled = true
	_hero_button.text = "Drawing a Hero picture…"
	BwSkeleton.cover(_shot_card)
	var size := Vector2i(roundi(CARD.x * HERO_OVER), roundi(CARD.y * HERO_OVER))
	var drawn: Image = await draw_hero.call(size) as Image
	if not is_instance_valid(_shot_card):
		return
	BwSkeleton.clear(_shot_card)
	if drawn == null or drawn.is_empty() or store.world.revision != revision:
		_hero_button.disabled = false
		_hero_button.text = "Use a Hero picture"
		_status.text = "The Hero picture could not be drawn: is a render being drawn?" \
			if drawn == null else "The model changed while its Hero was drawn: press again."
		_said_or_not()
		return
	_show_hero(drawn)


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


## Whether the link holds the model as it is now: "current" when this panel
## published it and nothing it sends has changed since (the model's parts,
## its name, what the form says of it), "changed" when something has,
## "unknown" for a link from before (another run, another model's turn in the
## panel), and "" with no link up or while one is made or taken down.
func _link_now() -> String:
	if store == null or store.share_id.is_empty() or state in ["unpublished", "publishing", "unpublishing"]:
		return ""
	if _published_for != store.share_id or _published_form.is_empty():
		return "unknown"
	if _model_now() != _published_model or _form_now() != _published_form:
		return "changed"
	return "current"


## The model as [method _link_now] compares it: its world, the world's
## generation (another model opened in it) and its parts' revision.
func _model_now() -> Array:
	if store == null or store.world == null:
		return []
	return [store.world.get_instance_id(), store.world.generation(), store.world.model_revision]


## What the form sends of the model now: a change to any of it is the link's
## next version (Update the link).
func _form_now() -> Array:
	return [_name.text.strip_edges(), _list.button_pressed and not _list.disabled, _credit.button_pressed,
		_author.text.strip_edges(), _about.text.strip_edges(), _tags.text.strip_edges(), _kind_id(),
		_licence_id(), _say_made.button_pressed, _note.text.strip_edges(), _prompt_in]


## The foot as the link stands (uxaudit11 #3). No link: Share it or Publish,
## as ever. The link holding the model as it is: Send (Copy link at a desk)
## the one primary and Done, the act that would publish it again put away; a
## link from before, which may not: Update the link beside them, a secondary;
## the model or the form changed since: Update the link the primary, Done
## beside it. At a desk Copy link moves into the foot, the one beside the link
## put away. Work in progress keeps Publish as finished, which ends it.
func _follow_send() -> void:
	if _send == null or store == null or account == null:
		return
	var now: String = _link_now()
	_send_for = now
	var guest_now: bool = guest()
	var act: Button = _share_guest if guest_now else _publish
	# Where the panel's logic shows an act at all: Share it signed out, Publish
	# signed in; Sign in to publish shows neither.
	var acting: bool = guest_now or (_wants(_publish) and not _sign_in.visible)
	var sends: bool = acting and now in ["current", "unknown"] and not wip
	_send.visible = sends
	_done.visible = acting and not now.is_empty()
	if guest_now:
		_share_guest.visible = now != "current"
	elif _wants(_publish):
		_publish.visible = now != "current" or wip
	act.theme_type_variation = &"SecondaryButton" if sends else &"PrimaryButton"
	var sheet: bool = sends and _sends_by_sheet()
	_send.text = "Send" if sheet else "Copy link"
	_send.tooltip_text = SEND_TIP if sheet else "Put the link on the clipboard"
	# Copy link in the foot is the link's own: the one beside the link put away.
	var in_foot: bool = sends and not sheet
	_copy_link.visible = not _compact and not in_foot
	_copy_simple.visible = _compact and not in_foot


## Whether Send opens the device's share sheet: on the web, where the browser
## has one (navigator.share) and a finger works the panel (a phone's sheet, a
## touch screen). At a desk the link is copied: a share sheet there lists the
## desktop's apps, not the chat the link is for.
func _sends_by_sheet() -> bool:
	if not OS.has_feature("web") or not (_on_phone() or BwTheme.touch or BwTheme.surface_touch):
		return false
	if _sheet_known < 0:
		_sheet_known = 1 if bool(JavaScriptBridge.eval("typeof navigator.share === 'function'", true)) else 0
	return _sheet_known == 1


## Send pressed: on a phone the device's own share sheet with the link, the
## chat the person came from one tap away (web/share-sheet.js offers the same
## on the site's pages); at a desk, or where the browser has none or refuses,
## the link on the clipboard. What the sheet did is said once it says.
func _send_the_link() -> void:
	if not _sends_by_sheet() or not bool(JavaScriptBridge.eval(SEND_JS % [JSON.stringify(_called()),
			JSON.stringify(link())], true)):
		_copy_the_link()
		return
	var since: int = Time.get_ticks_msec()
	var said: String = ""
	while said.is_empty() and is_visible_in_tree() and Time.get_ticks_msec() - since < 120000:
		await get_tree().create_timer(0.25).timeout
		said = str(JavaScriptBridge.eval("window.brickworksShareSent || ''", true))
	if said == "sent":
		_status.text = "Sent."
	elif said == "failed":
		_status.text = "The share sheet did not open just now: Copy link puts the link on the clipboard."
	_said_or_not()


## The height the panel asks for: the whole form's, or the few controls' as
## tall as what they show.
func wanted_tall() -> float:
	if _column == null:
		return TALL
	var gap: float = float((_foot.get_parent() as Control).get_theme_constant(&"separation"))
	return minf(TALL, _column.get_combined_minimum_size().y + gap + _foot.get_combined_minimum_size().y)


## While it is open, the line about a question says the model as it is now:
## a part painted, moved or taken off since is said so (the walk's recolour).
## At most every FRESH_MS: the revision moves with what is drawn as well as
## with edits, and with parts picked the line reads every part of the model
## (PinPlace.bricks_of), too much for each frame of a big one.
func _process(_delta: float) -> void:
	_said_or_not()
	# The foot follows the link: Update the link once the model or the form
	# changed since it was published (uxaudit11 #3).
	if _link_now() != _send_for:
		_follow_send()
		# And the month's row says what its press does now (challengedoor).
		_follow_month()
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
	var theirs: Dictionary = _theirs()
	if not theirs.is_empty():
		return str(THEIR_LICENCES.get(str(theirs.get("licence", "")), "cc-by-2.0"))
	return str(LICENCES[_licence_at()][0])


## The person's licence chosen: CC BY 4.0 when the menu's selection is none of
## theirs (the item a Library model's licence was shown as, gone or not):
## clamped, item 3 was All rights reserved, sent with no CREDIT line
## (creditreview).
func _licence_at() -> int:
	var at: int = _licence.selected
	return at if at >= 0 and at < LICENCES.size() else 0


func _set_licence(id: String) -> void:
	if not _theirs().is_empty() and _licence.item_count > LICENCES.size():
		_licence.select(LICENCES.size())
		_say_licence()
		return
	for at: int in LICENCES.size():
		if str(LICENCES[at][0]) == id:
			_licence.select(at)
	_say_licence()


func _say_licence() -> void:
	if _licence_field == null:
		return
	var theirs: Dictionary = _theirs()
	_licence_field.help = ("Its own licence: anyone may share it, change it and build on it, crediting %s."
		% str(theirs["by"])) if not theirs.is_empty() \
		else str(LICENCES[_licence_at()][2])


## A Library model's licence by the id the site keeps it under
## (api/_omr_credit.js SITE_LICENCE): somebody else's work stays under its own.
const THEIR_LICENCES: Dictionary = {"CCAL 2.0": "cc-by-2.0", "CC BY 4.0": "cc-by-4.0"}


## Who modelled the model, when it is somebody else's from the Library
## (ModelStore.credit, from ModelLibrary: a Library open, or a file from disk
## matched to one): {by, licence, page, from, name}; {} for the person's own,
## or a copy from the gallery, whose credit its remix line carries.
func _theirs() -> Dictionary:
	if _held_now == 0:
		return {}
	return _theirs_said()


## [method _theirs] as the credit says it, held or not.
func _theirs_said() -> Dictionary:
	if store == null or str(store.credit.get("from", "")) != ModelLibrary.FROM \
			or str(store.credit.get("by", "")).strip_edges().is_empty():
		return {}
	return store.credit


## Whether the model as it is now is still the Library model its credit names
## (ModelStore.credit_needs, held as the server holds it: LibraryCredit.held):
## 1 held, 0 not (Share is then the person's own form), -1 not asked yet.
## 21002-1.mpd from disk with 60% of its parts taken out still said "its page
## credits them", its licence locked, and went up as the person's own under
## CC BY 2.0, a licence nobody chose (creditreview).
var _held_now: int = -1
## Whether the person typed into the name since Share last showed the model.
var _name_typed: bool = false
## How many [method _check_hold]s are under way, for a check.
var holding: int = 0


## [method _held_now] worked out for the model as it is (its text as a publish
## sends it, counted on a worker), and the form following it.
func _check_hold() -> void:
	if _theirs_said().is_empty() or store.credit_needs.is_empty():
		_held_now = -1
		return
	var model: int = store.model_now()
	holding += 1
	var text: String = await store.text_for_rules()
	var ours: Dictionary = await LibraryCredit.needs_off_frame(text) if not text.is_empty() else {}
	holding -= 1
	if store.model_now() != model or text.is_empty():
		return
	_held_now = 1 if LibraryCredit.held(ours, store.credit_needs) else 0
	_follow_theirs()


## The credit changed (ModelStore.credit_changed: a check landing seconds after
## the open, or let go of): the form follows it while it is up.
func _on_credit_changed() -> void:
	_held_now = -1
	if visible:
		_follow_theirs()
		_check_hold()


## The form for somebody else's model ([method _theirs]): offered under the
## Library's name for it, its modeller and licence said under the name in
## the words the Library's open says them (ModelBar.credit_words), its licence
## its own and not to be chosen, and the box for the sharer's name saying
## that is who shared it; the person's own model's form as it was otherwise.
func _follow_theirs() -> void:
	var theirs: Dictionary = _theirs()
	var own: bool = theirs.is_empty()
	_modelled.visible = not own
	_credit.text = "Show who made it" if own else "Show who shared it"
	var extra: bool = _licence.item_count > LICENCES.size()
	if own:
		if extra:
			var was: int = _licence.selected
			_licence.remove_item(LICENCES.size())
			_licence.select(was if was >= 0 and was < LICENCES.size() else 0)
		_licence.disabled = false
		_say_licence()
		return
	_modelled.text = "%s: someone else's model. Shared or listed, its page credits them, and you as who shared it." \
		% ModelBar.credit_words(theirs)
	var named_so: String = str(theirs.get("name", "")).strip_edges()
	# Never over a name the person typed since Share opened: the credit can
	# land seconds later (_on_credit_changed).
	if not named_so.is_empty() and not _name_typed:
		_name.text = named_so
	if not extra:
		_licence.add_item(str(theirs.get("licence", "")))
	_licence.set_item_text(LICENCES.size(), str(theirs.get("licence", "")))
	_licence.select(LICENCES.size())
	_licence.disabled = true
	_say_licence()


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
	_mail_missed = ""
	# Simple's few controls, or Full's form, as the layer in use is.
	_compact = simple.is_valid() and bool(simple.call())
	_show_model()
	_show_picture()
	_say_invite()


## Invite to build: a row of its own under the link's line, the picture of
## people, what it does in a line, and the button.
func _make_invite(column: VBoxContainer) -> void:
	_invite_row = HBoxContainer.new()
	_invite_row.name = "share_invite_row"
	_invite_row.theme_type_variation = &"ButtonRow"
	_invite_row.visible = false
	column.add_child(_invite_row)
	var people := TextureRect.new()
	people.texture = get_theme_icon(&"users", &"BwLineIcons")
	people.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	people.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	people.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_invite_row.add_child(people)
	_invite_icon = people
	_invite_said = Label.new()
	_invite_said.theme_type_variation = &"FieldHelp"
	_invite_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_invite_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_invite_said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_invite_said.mouse_filter = Control.MOUSE_FILTER_PASS
	_invite_row.add_child(_invite_said)
	_invite = Button.new()
	_invite.name = "share_invite"
	_invite.theme_type_variation = &"SecondaryButton"
	_invite.text = "Invite to build"
	_invite.tooltip_text = "A link that lets someone signed in build this model with you, live, each in their own window"
	_invite.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_invite.focus_mode = Control.FOCUS_NONE
	_invite.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_invite.pressed.connect(func() -> void:
		visible = false
		invite_wanted.emit())
	_invite_row.add_child(_invite)


## What Invite to build says now: who you are building with, or what it is.
func _say_invite() -> void:
	if _invite_row == null:
		return
	var now: Dictionary = together_now.call() if together_now.is_valid() else {}
	_invite_row.visible = together_now.is_valid() and not (simple.is_valid() and bool(simple.call()))
	# The picture's ink as the theme is now (light or dark).
	_invite_icon.modulate = BwTokens.colour("ink_soft", BwTheme.dark)
	var others: int = int(now.get("others", 0))
	_invite_said.text = ("Build it with someone else, live." if not bool(now.get("live", false))
		else "Building together: you alone so far." if others == 0
		else "Building together with 1 other." if others == 1
		else "Building together with %d others." % others)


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
		_thanks.text = ""
		# A founding number and the ask's answer are said with the publish that told them.
		founder = 0
		if _founder_link != null:
			_founder_link.visible = false
		# The month offered is the publish's that told it, for its model alone.
		month_offer = {}
		_month_confirm = false
		_published_credited = false
		_follow_month()
		_mail_told = false
	# A thanks line is a remix's: copied from another model's link.
	_follow_thanks()
	var title: String = str(named.call())
	_name.text = "" if title == ModelStore.UNTITLED else title
	# A model never named that is one sub-assembly or figure is called what
	# it is: a minifigure named Nova, made and stood on the baseplate, was
	# shared under an empty name, and Publish said "Give the model a name
	# first" (ux13's walk, p10).
	if title == ModelStore.UNTITLED and store != null and store.world != null:
		_name.text = SharePanel.one_assembly(store.world, store.scenery)
	# Somebody else's from the Library: its name, modeller and licence theirs,
	# as long as the model as it is now holds to it (_check_hold), and
	# following the credit when it lands or goes (_on_credit_changed).
	if store != null and not store.credit_changed.is_connected(_on_credit_changed):
		store.credit_changed.connect(_on_credit_changed)
	_name_typed = false
	_held_now = -1
	_follow_theirs()
	_check_hold()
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
		_status.text = (GUEST_LINK if guest() else "This model has a link. Publish again to update what it shows.") \
			if said.is_empty() else said
		# Each open starts from the link as the account's list says it.
		_list_chosen_for = ""
		_check_link(store.share_id, fresh, said.is_empty())
		_signed_out(_wants_sign_in())
		if not account.changed.is_connected(_on_account):
			account.changed.connect(_on_account)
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
	var title: String = SharedModels.worded(c, "title")
	# Not twice: with the month offered under what Publish said, that is its Enter.
	var shown: bool = not c.is_empty() and bool(c.get("entering", true)) and prompt.is_empty() \
		and not _kept_private() and not _list.disabled and month_offer.is_empty()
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
	# Built with the assistant is a choice only where the assistant is on, or
	# laid these parts: off, the model is built by hand and nothing says AI
	# (12-06: AI quiet and opt-in).
	_way.visible = ShellPrefs.assistant_shown() or (store != null and store.made_with == "assistant")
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


## The month's row under what Publish said (challengedoor): shown while the
## publish offered a month (month_offer), the link is up and the model is not
## in it yet; Entering… while it is entered.
func _follow_month() -> void:
	if _month_row == null:
		return
	var shown: bool = not month_offer.is_empty() and entry.is_empty() and state == "published" \
		and store != null and not store.share_id.is_empty()
	_month_row.visible = shown
	_month_said.visible = shown
	if not shown:
		_month_confirm = false
		return
	var title: String = SharedModels.worded(month_offer, "title")
	# One press enters the link as published, under the name it carries; when
	# that would take a choice back or send what was never published (no name
	# on it, out of the gallery, changed since), the press says so and opens
	# what entering asks first (enter_month).
	var as_published: bool = _month_as_published()
	if not entering.is_empty():
		_month_enter.text = "Entering…"
	elif as_published or not _month_confirm:
		_month_enter.text = "Enter %s" % title
	else:
		_month_enter.text = "Publish and enter"
	if as_published:
		_month_said.text = "Enters it as published, with your name on it: %s." % _author.text.strip_edges()
	elif _month_confirm:
		_month_said.text = "Publish and enter publishes it again as it is now, in the gallery with your name on it, " \
			+ "then enters it."
	else:
		_month_said.text = "It changed since you published it, or it is not in the gallery with your name on it: " \
			+ "Enter shows what entering needs."
	_month_enter.disabled = not entering.is_empty() or state in ["publishing", "unpublishing"]
	# How it was built, asked only where the assistant is on or laid its
	# parts: else by hand, and nothing says AI (12-06), as Enter's own row.
	_month_way.visible = ShellPrefs.assistant_shown() or store.made_with == "assistant"
	if not _month_way.visible:
		_month_way.select(0)
	elif _month_way.selected < 0 or entering.is_empty():
		_month_way.select(1 if store.made_with == "assistant" else maxi(0, _month_way.selected))
	_month_way.disabled = _month_enter.disabled


## Whether the link as published can enter as it is, nothing taken back or
## sent anew: listed in the gallery with its designer's name on it, and
## nothing changed since it was published (_link_now "current").
func _month_as_published() -> bool:
	return _published_credited and _list.button_pressed and _credit.button_pressed \
		and not _author.text.strip_edges().is_empty() and _link_now() == "current"


## The month's one tap (challengedoor): the link as published enters the
## month it was offered (?op=enter with its number, every check of it the
## server's), and the status line says it is in, where, and what it earned
## as the server counted it. A link that cannot enter as it is (no name on
## it, out of the gallery, changed since it was published) is never changed
## by this press: the first press opens More options and says what entering
## needs; only the next, Publish and enter, lists it with the name and
## publishes it again as it is now, then enters it.
func enter_month() -> void:
	if month_offer.is_empty() or not entering.is_empty() or store.share_id.is_empty() or _month_enter.disabled:
		return
	if not _month_as_published() and not _month_confirm:
		_month_confirm = true
		show_more()
		_follow_month()
		return
	var press: int = _begin_act()
	var c: Dictionary = month_offer
	var way: String = str(_month_way.get_item_metadata(maxi(0, _month_way.selected))) if _month_way.visible else "hand"
	var name: String = _called()
	entering = way
	enter_said = ""
	_follow_month()
	await _enter_month_on(press, c, way, name)
	entering = ""
	_follow_month()
	_follow_enter()
	_end_act(press)


func _enter_month_on(press: int, c: Dictionary, way: String, name: String) -> void:
	if not _month_as_published():
		# Publish and enter, pressed after it said what it does: listed, the
		# name on it, published again as it is now.
		_list.button_pressed = true
		_credit.button_pressed = true
		if _author.text.strip_edges().is_empty():
			await _suggest_author()
			if store.model_now() != press:
				_fail(NOT_ENTERED % name)
				return
		if _author.text.strip_edges().is_empty():
			show_more()
			_author.grab_focus()
			_fail("Say the name to credit under Show who made it: an entry has its designer's name on it.")
			return
		var up: String = await publish()
		if store.model_now() != press:
			_fail(NOT_ENTERED % name if up.is_empty() else PUBLISHED_NOT_ENTERED % [name, up])
			return
		# Not published: its status says why, and nothing is entered.
		if up.is_empty() or state != "published" or store.share_id.is_empty():
			return
	_month_confirm = false
	var id: String = store.share_id
	var token: String = await account.access_token()
	if store.model_now() != press:
		_fail(NOT_ENTERED % name)
		return
	# The month it was offered, by its number: one that turned over meanwhile
	# is refused (moved), never entered in its place.
	var answer: Dictionary = await shared.enter(token, id, way, int(c.get("id", 0)))
	var said: Variant = answer.get("body")
	# The challenge the answer names: the offered one's words where it is the
	# same (in the studio's language), else the answer's own title.
	var title: String = SharedModels.worded(c, "title")
	if said is Dictionary and (said as Dictionary).get("title") is String \
			and int((said as Dictionary).get("challenge", 0)) not in [0, int(c.get("id", 0))]:
		title = str((said as Dictionary)["title"])
	# A month that turned over between the offer and the press: no longer
	# offered here, and the server's words say which is open now.
	if said is Dictionary and str((said as Dictionary).get("refused", "")) == "moved":
		month_offer = {}
	var page: String = str(c.get("page", "")).trim_prefix("https://").trim_prefix("http://")
	var how: String = "built with the assistant" if way == "assistant" else "built by hand"
	var entered: bool = int(answer.get("code", 0)) == 201
	var already: bool = not entered and said is Dictionary and str((said as Dictionary).get("refused", "")) == "entered"
	var here: bool = store.model_now() == press
	if (entered or already) and here:
		entry = {"way": way}
		_entry_for = id
	# What it earned, as the server counted it: a founding builder's number
	# when this entry is what gave it (api/_challenges.js enter).
	var earned: int = int((said as Dictionary).get("founder", 0)) if entered and said is Dictionary \
		and ((said as Dictionary).get("founder") is float or (said as Dictionary).get("founder") is int) else 0
	var why: String = "" if entered or already else SharedModels.trouble(answer,
		"Brickworks could not enter it just now. Press Enter again in a minute.")
	# In the words Enter under More options says them (_enter_on).
	if not here:
		if entered:
			enter_said = ("“%s” was entered in %s, %s. It is on the challenge's page: %s. Another model was opened meanwhile."
				% [name, title, how, page]) if not page.is_empty() \
				else "“%s” was entered in %s, %s. Another model was opened meanwhile." % [name, title, how]
		else:
			enter_said = "“%s” is in %s already. Another model was opened meanwhile." % [name, title] if already \
				else "“%s” was published but not entered: %s" % [name, why]
		_status.text = enter_said
		return
	if entered:
		enter_said = "Entered in %s, %s. It is on the challenge's page: %s." % [title, how, page] \
			if not page.is_empty() else "Entered in %s, %s. It is on the challenge's page." % [title, how]
	else:
		enter_said = "It is in %s already." % title if already else "Published, not entered: %s" % why
	_status.text = "%s %s" % [_status.text.strip_edges(), enter_said]
	if earned > 0:
		founder = earned
		_founder_link.visible = true
		_status.text = "%s %s" % [_status.text.strip_edges(), tr("You are founding builder no. %d.") % earned]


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
	# Not published: its status says why, and nothing is entered (challengedoor's review).
	if up.is_empty() or state != "published" or store.share_id.is_empty():
		return
	# Its link as published, entered whatever is opened while the server answers.
	var id: String = store.share_id
	var token: String = await account.access_token()
	if store.model_now() != press:
		_fail(PUBLISHED_NOT_ENTERED % [name, up])
		return
	# The challenge whose rules were ticked, by its number: refused if it turned over meanwhile.
	var answer: Dictionary = await shared.enter(token, id, way, int(c.get("id", 0)))
	var said: Variant = answer.get("body")
	var title: String = SharedModels.worded(c, "title")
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
			link_checks += 1
			if words:
				_words_from(one as Dictionary)
			var listed: bool = up and bool((one as Dictionary).get("listed", false)) and not barred
			# A listing the person signed in to make is theirs until it is sent,
			# and so is a tick or untick of theirs since the panel opened.
			if _list_chosen_for != id or barred:
				_list.button_pressed = (listed or _listing_asked == id) and not barred
			_list.disabled = barred
			# As its link says it: shown only where its owner chose.
			_say_made.button_pressed = bool((one as Dictionary).get("made_with_shown", false))
			_follow_age()
			_show_link(id)
			if not say:
				return
			_status.text = ("Shared at this link. Publish again to update what it shows."
				if up else "Taken down. Publish again to bring it back at the same link.")
			if listed:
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
	# A remix's Send thanks comes with its link (hostdesk).
	_follow_thanks()
	var up: bool = not id.is_empty() and state != "unpublished"
	_copy_link.disabled = not up
	_copy_simple.disabled = not up
	_copy_embed.disabled = not up
	_open_link.disabled = not up
	# Signed out, taking a link down needs the account that keeps it.
	_show(_unpublish, up and not guest())
	_publish.text = "Publish" if id.is_empty() else (
		"Publish as finished" if up and wip else "Update the link" if up else "Publish again")
	_share_guest.text = "Share it" if id.is_empty() else "Update the link"
	_list_sign_in.visible = guest() and not id.is_empty()
	_follow_send()
	_follow_quiet()
	_follow_watch()
	# Brought into sight as it comes: under the picture, it may be scrolled by.
	if not id.is_empty() and is_visible_in_tree():
		_whole.ensure_control_visible.call_deferred(_link_box)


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
	_signed_out(_wants_sign_in())
	if account.renewing:
		return Account.waiting_words("Publish goes on")
	# Signed out, the intro is the one sentence and Sign in to publish says
	# the rest (uxfixB, the lead 12-08): a second line saying it again stood
	# over two yellow-and-grey answers, Sign in beside Publish.
	return ""


## Whether nobody is signed in, nor being signed in again, on a deployment
## with accounts to sign in to.
func _wants_sign_in() -> bool:
	return not account.renewing and not account.signed_in() and account.state != Account.State.NOT_NEEDED


## The account asked for [param act] (Account.ask_for, the one door), the
## panel put away under it, one surface at a time, and back as it was once
## they are wholly in (the age question answered: Account.wholly_in) or say
## Not now. True signed in.
func _door(act: String, address: String = "") -> bool:
	if account.wholly_in():
		return true
	visible = false
	var yes: bool = await account.ask_for(act, address)
	if not visible:
		open()
	return yes


# -- the email under the link (growthA) ---------------------------------------

## The line under the link, made once in [method setup]: its words, the
## field and Email me signed out (one row; on a phone's sheet stacked, a
## finger tall), and Turn off once it is on.
func _make_watch() -> void:
	_watch_box = VBoxContainer.new()
	_watch_box.name = "share_watch"
	_watch_box.theme_type_variation = &"FieldColumn"
	_watch_box.visible = false
	_link_box.add_child(_watch_box)
	_watch_said = _line(WATCH_ASK, 13, 1.0)
	_watch_said.name = "share_watch_said"
	_watch_said.tooltip_text = WATCH_TIP
	_watch_said.mouse_filter = Control.MOUSE_FILTER_PASS
	_watch_box.add_child(_watch_said)
	_watch_row = HBoxContainer.new()
	_watch_row.theme_type_variation = &"ButtonRow"
	_watch_box.add_child(_watch_row)
	_watch_email = LineEdit.new()
	_watch_email.name = "share_watch_email"
	_watch_email.placeholder_text = "you@example.com"
	_watch_email.accessibility_name = "Your email address"
	_watch_email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	_watch_email.max_length = 254
	_watch_email.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_watch_email.text_submitted.connect(func(_text: String) -> void: _watch_press())
	_watch_email.text_changed.connect(func(_text: String) -> void:
		if not _watch_trouble.is_empty():
			_watch_trouble = ""
			_say_watch())
	_watch_row.add_child(_watch_email)
	_watch_go = Button.new()
	_watch_go.name = "share_watch_go"
	_watch_go.text = "Email me"
	_watch_go.tooltip_text = WATCH_TIP
	_watch_go.theme_type_variation = &"SecondaryButton"
	_watch_go.focus_mode = Control.FOCUS_NONE
	_watch_go.pressed.connect(_watch_press)
	_watch_row.add_child(_watch_go)
	_watch_off = LinkButton.new()
	_watch_off.name = "share_watch_off"
	_watch_off.text = "Turn off"
	_watch_off.tooltip_text = "No more email about this link"
	_watch_off.focus_mode = Control.FOCUS_NONE
	_watch_off.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_watch_off.pressed.connect(func() -> void: _turn_watch(store.share_id, false))
	_watch_box.add_child(_watch_off)


## Who the server's answer about the mail is for: the link and the account.
func _watch_key(id: String) -> String:
	return "%s|%s" % [id, account.user_id if account != null and account.signed_in() else ""]


## The line as the link and the account stand: shown for a link that is up,
## outside a Build together session, where the deployment has the mail;
## signed out its field, signed in (the server asked once a link and account,
## [method _look_watch]) one press, or what is on.
func _follow_watch() -> void:
	if _watch_box == null or store == null or account == null:
		return
	_say_watch()
	_follow_mail()
	var id: String = store.share_id
	if watch_state == "" and _watch_up(id) and not guest() and account.signed_in() and not _watch_busy \
			and _watch_for != _watch_key(id) and _watch_asking != _watch_key(id):
		_look_watch(id)


func _watch_up(id: String) -> bool:
	return not id.is_empty() and not (state in ["unpublished", "publishing", "unpublishing"]) \
		and not _watch_closed and not _in_session()


func _say_watch() -> void:
	if _watch_box == null or store == null or account == null:
		return
	var id: String = store.share_id
	var mode: String = ""
	if _watch_up(id):
		if guest():
			mode = "ask"
		elif account.signed_in() and _watch_for == _watch_key(id) and _watch_owned:
			mode = "on" if _watch_on else "offer"
	# The ask at the first public act answered here (commfixA): its line is
	# the one about mail under the link, never a second offer stacked on it.
	if mode == "offer" and _mail_told and mail_state in ["on", "off"]:
		mode = ""
	watch_state = mode
	_watch_box.visible = mode != ""
	_watch_said.text = _watch_trouble if not _watch_trouble.is_empty() else (
		tr(WATCH_ON) % _watch_address if mode == "on" else WATCH_ASK)
	_watch_said.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED if mode == "on" and _watch_trouble.is_empty() \
		else Node.AUTO_TRANSLATE_MODE_INHERIT
	# Signed in and off, the line and Email me alone, one press: the line's
	# words on the button ran past a phone's sheet.
	_watch_said.visible = mode != ""
	_watch_row.visible = mode in ["ask", "offer"]
	_watch_email.visible = mode == "ask"
	_watch_go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if mode == "offer" else Control.SIZE_FILL
	_watch_go.disabled = _watch_busy
	_watch_off.visible = mode == "on"
	_watch_off.disabled = _watch_busy
	var finger: bool = _on_phone() or BwTheme.touch or BwTheme.surface_touch
	_watch_off.custom_minimum_size.y = BwTokens.CONTROL_TOUCH if finger else 0.0


## Whether the mail is on for the account's link [param id], asked once a
## link and account: 403 (not its own) and any answer but the mail's leave
## the line away; 503 or ready false, the deployment has none.
func _look_watch(id: String) -> void:
	var key: String = _watch_key(id)
	_watch_asking = key
	var token: String = await account.access_token()
	if token.is_empty():
		_watch_asking = ""
		return
	var answer: Dictionary = await shared.watching(token, id)
	if _watch_asking == key:
		_watch_asking = ""
	# Pressed meanwhile, or another link or account now: that answer is newer.
	if _watch_busy or _watch_key(store.share_id) != key:
		return
	var body: Variant = answer.get("body")
	var code: int = int(answer.get("code", 0))
	if code == 0:
		return
	if code == 503 or (code == 200 and body is Dictionary and not bool((body as Dictionary).get("ready", true))):
		_watch_closed = true
	elif code == 200 and body is Dictionary:
		_watch_for = key
		_watch_owned = true
		_watch_on = bool((body as Dictionary).get("watching", false))
		_watch_address = str((body as Dictionary).get("email", account.email))
	else:
		_watch_for = key
		_watch_owned = false
	_say_watch()


## Email me pressed: signed in, the mail on in that press; signed out, the
## address typed goes through the app's one door with its code already sent,
## and once they are in, the link is theirs and the mail on.
func _watch_press() -> void:
	var id: String = store.share_id
	if id.is_empty() or _watch_busy or not (watch_state in ["ask", "offer"]):
		return
	if watch_state == "ask":
		var address: String = _watch_email.text.strip_edges()
		if address.is_empty() or not address.contains("@") or not address.contains(".") or address.contains(" "):
			_watch_trouble = tr("Enter your email address: we send it a code, and the emails go there.")
			_say_watch()
			_watch_email.grab_focus()
			return
		_watch_trouble = ""
		_watch_busy = true
		_say_watch()
		var yes: bool = await _door("watch", address)
		_watch_busy = false
		if not yes or store.share_id != id or not account.signed_in():
			_say_watch()
			return
	await _turn_watch(id, true)


## The mail on ([param on]) or off for the link [param id], as the account:
## with this browser's claim, so a link made here signed out is the account's
## first (SharedModels.watch).
func _turn_watch(id: String, on: bool) -> void:
	if id.is_empty() or _watch_busy:
		return
	_watch_busy = true
	if on:
		BwSpinner.busy(_watch_go, true)
	_say_watch()
	var token: String = await account.access_token()
	var answer: Dictionary = await shared.watch(token, id, on) if not token.is_empty() else {"code": 401, "body": null}
	BwSpinner.busy(_watch_go, false)
	_watch_busy = false
	if store.share_id != id:
		return
	var body: Variant = answer.get("body")
	var code: int = int(answer.get("code", 0))
	if code == 200 and body is Dictionary:
		_watch_for = _watch_key(id)
		_watch_owned = true
		_watch_on = bool((body as Dictionary).get("watching", on))
		_watch_address = str((body as Dictionary).get("email", account.email))
		if _watch_address.is_empty():
			_watch_address = account.email
		_watch_trouble = ""
	elif code == 503:
		# Signed in for it where the deployment has no such mail: said once.
		_watch_closed = true
		_status.text = SharedModels.trouble(answer, "Email about a link is not open here yet.")
		_said_or_not()
	else:
		_watch_trouble = SharedModels.trouble(answer, "That did not go just now. Try again.")
	_say_watch()


# -- the ask at the first public act (commfixA) --------------------------------

## The line under the link once the ask was answered here: what is on, and
## Turn off.
func _make_mail() -> void:
	_mail_box = VBoxContainer.new()
	_mail_box.name = "share_mail"
	_mail_box.theme_type_variation = &"FieldColumn"
	_mail_box.visible = false
	_link_box.add_child(_mail_box)
	_mail_said = _line(MAIL_OFF, 13, 1.0)
	_mail_said.name = "share_mail_said"
	_mail_said.tooltip_text = MAIL_TIP
	_mail_said.mouse_filter = Control.MOUSE_FILTER_PASS
	_mail_box.add_child(_mail_said)
	_mail_off = LinkButton.new()
	_mail_off.name = "share_mail_off"
	_mail_off.text = "Turn off"
	_mail_off.tooltip_text = "No more emails about comments, own versions and follows"
	_mail_off.focus_mode = Control.FOCUS_NONE
	_mail_off.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_mail_off.pressed.connect(_turn_mail_off)
	_mail_box.add_child(_mail_off)


## The account the ask is about: signed in, and not a guest's link.
func _mail_key() -> String:
	return account.user_id if account != null and account.signed_in() and not guest() else ""


## The box and the line as the account and List it in the gallery stand: the
## server asked once an account ([method _look_mail]); the box offered while
## the model is being listed, the line once the answer was given here.
func _follow_mail() -> void:
	if _mail_ask == null or _mail_box == null or account == null or store == null:
		return
	var key: String = _mail_key()
	if not key.is_empty() and _mail_for != key and _mail_asking != key and _mail_missed != key:
		_look_mail(key)
	var here: bool = not key.is_empty() and _mail_for == key
	var listing: bool = _list != null and _list.button_pressed and not _list.disabled and not _kept_private()
	_show(_mail_ask, here and mail_state == "ask" and listing and state != "publishing")
	var told: bool = here and _mail_told and mail_state in ["on", "off"] and not store.share_id.is_empty() \
		and not _in_session()
	_mail_box.visible = told
	if told:
		_mail_said.text = tr(MAIL_ON) % _mail_address if mail_state == "on" else MAIL_OFF
		_mail_said.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED if mail_state == "on" \
			else Node.AUTO_TRANSLATE_MODE_INHERIT
	_mail_off.visible = told and mail_state == "on"
	_mail_off.disabled = _mail_busy
	var finger: bool = _on_phone() or BwTheme.touch or BwTheme.surface_touch
	_mail_off.custom_minimum_size.y = BwTokens.CONTROL_TOUCH if finger else 0.0


## Whether the account was asked, and what is on (api/people.js
## ?op=responses_mail), once an account: ready false or 503, none here.
func _look_mail(key: String) -> void:
	_mail_asking = key
	var token: String = await account.access_token()
	if token.is_empty() or _mail_key() != key:
		_mail_asking = ""
		return
	var answer: Dictionary = await shared.responses_mail(token)
	_mail_asking = ""
	if _mail_key() != key or _mail_busy:
		return
	_mail_for = key
	var body: Variant = answer.get("body")
	var code: int = int(answer.get("code", 0))
	if code == 200 and body is Dictionary and bool((body as Dictionary).get("ready", false)):
		_mail_from(body as Dictionary)
	elif code == 503 or code == 200:
		mail_state = "closed"
	else:
		# Not known just now: not asked at this publish, asked again at the next open.
		_mail_for = ""
		mail_state = ""
		_mail_missed = key
	_follow_mail()


## What is on, as the server said it ({asked, on, email}).
func _mail_from(said: Dictionary) -> void:
	mail_state = "ask" if not bool(said.get("asked", false)) else ("on" if bool(said.get("on", false)) else "off")
	_mail_address = str(said.get("email", ""))
	if _mail_address.is_empty() and account != null:
		_mail_address = account.email


## Turn off under the line: the three off at once, as the mail's own Stop does.
func _turn_mail_off() -> void:
	if _mail_busy or _mail_key().is_empty():
		return
	_mail_busy = true
	_follow_mail()
	var token: String = await account.access_token()
	var answer: Dictionary = await shared.responses_mail(token, false) if not token.is_empty() else {"code": 401}
	_mail_busy = false
	var body: Variant = answer.get("body")
	if int(answer.get("code", 0)) == 200 and body is Dictionary:
		_mail_from(body as Dictionary)
	else:
		_status.text = SharedModels.trouble(answer, "That did not go just now. Try again.")
		_said_or_not()
	_follow_mail()


## Send it back's "Email me when someone opens it" (FirstActs, Main): the
## line brought into sight, its field given the keys.
func focus_watch() -> void:
	_follow_watch()
	if _watch_box == null or not _watch_box.visible:
		return
	_whole.ensure_control_visible.call_deferred(_watch_box)
	if _watch_email.visible:
		_watch_email.grab_focus.call_deferred()


## List it in the gallery: sign in, under a link made with no account.
## Signed in through it, the person came to list it: List it in the gallery
## is ticked for them as their own tick ticks it (Show who made it with it),
## so the one primary is Update the link, which lists it. With the link
## holding the model, Copy link was the primary and the reason for the door
## was lost (loopfixB2): a second press to find, then a third.
func _list_through_door() -> void:
	var id: String = store.share_id
	if not await _door("list") or id.is_empty() or store.share_id != id or _list.disabled:
		return
	_listing_asked = id
	_list.button_pressed = true
	_credit_listed()


## The week's quick build's Enter it (FirstActs.offer_week, Main._enter_week):
## the copy listed in the gallery with its maker's name, and in the week
## (the quick build's box ticked), so the panel's one primary, Publish,
## enters it. Signed out, the account first, as List it in the gallery asks.
func list_for_entry() -> void:
	_prompt_in = true
	if not account.wholly_in():
		await _door("list")
		if not account.wholly_in():
			return
	if _list.disabled:
		_follow_prompt()
		return
	_list.button_pressed = true
	_credit_listed()
	_follow_prompt()


## Listed, it shows who made it too, with the profile's name, unless the
## person chose otherwise (_list's press, the door's tick).
func _credit_listed() -> void:
	if _list.button_pressed and not _credit.disabled and not _credit.button_pressed and not _credit_chosen:
		_credit.button_pressed = true


## Signed out ([param out]): one act, Share it, the one primary (an unlisted
## link from this browser, uxfixW), or Sign in to publish where the
## deployment has no sharing without an account; no Publish, Share progress,
## List it in the gallery or Show who made it, which need the account, and
## under a link the line that asks for it. Signed in, Publish is the one
## primary.
func _signed_out(out: bool) -> void:
	var guest_now: bool = out and not _guest_closed and not _in_session()
	_sign_in.visible = out and not guest_now
	_share_guest.visible = guest_now
	_share_guest.text = "Share it" if store == null or store.share_id.is_empty() else "Update the link"
	_show(_publish, not out)
	_show(_progress, not out)
	_list.visible = not guest_now
	_show(_credit, not guest_now)
	if guest_now:
		_show(_author_field, false)
	_show(_unpublish, not guest_now and _link_box.visible and state != "unpublished")
	_list_sign_in.visible = guest_now and store != null and not store.share_id.is_empty()
	var intro: String = INTRO_GUEST if guest_now else INTRO_SIMPLE
	if _intro.text != intro:
		_intro.text = intro
	_follow_send()
	_follow_quiet()
	_follow_watch()


## A link listed nowhere (uxaudit14 #7): once a link is made the intro gives
## way to the status line, which says it once, signed out
## ([constant GUEST_LINK]) or in ("Shared at this link, 8 parts."); and Use a
## Hero picture and what publishing agrees to are under More options with the
## rest of the form. They were said for a link listed nowhere, in the room
## under the link that the ask for the account needs ([method _make_watch]).
## Signed out that is always; signed in, once the link is made with List it
## in the gallery unticked, both back up front when it is ticked: the gallery
## is where strangers meet the model, by its picture, under the guidelines.
## Signed in, the intro had stayed over "Shared at this link" (polishC).
func _follow_quiet() -> void:
	if _intro == null or _guidelines == null or store == null or account == null:
		return
	_intro.visible = store.share_id.is_empty()
	_guidelines.visible = not _listed_nowhere() or _more
	_offer_hero()


## Whether what Share makes or holds now is a link listed nowhere: signed
## out always (Share it makes one); signed in, a link made with List it in
## the gallery unticked.
func _listed_nowhere() -> bool:
	if guest():
		return true
	return account.signed_in() and not store.share_id.is_empty() and _list != null and not _list.button_pressed


## Whether Share it makes an unlisted link with no account now: nobody signed
## in nor being signed in again, on a deployment that has it, and not in a
## Build together session (whose model is its owner's: a guest there builds
## and never publishes; Sign in to publish is their door, as before).
func guest() -> bool:
	return _wants_sign_in() and not _guest_closed and not _in_session()


func _in_session() -> bool:
	if not together_now.is_valid():
		return false
	var now: Variant = together_now.call()
	return now is Dictionary and bool((now as Dictionary).get("live", false))


## The account's renewal answered while the panel said it waited on it.
func _on_account() -> void:
	if visible:
		_signed_out(_wants_sign_in())
		_follow_thanks()
		_follow_mail()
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
	BwSpinner.busy(_publish, false)
	_publish.disabled = false
	BwSpinner.busy(_share_guest, false)
	_share_guest.disabled = false
	_follow_age()
	_end_act(press)
	return up


## Send it back's link (FirstActs, Main._send_it_back): the model published
## as Share it publishes it, by this panel's own publish, the panel left
## closed: signed out an unlisted link from this browser, signed in the
## account's, unlisted. The link it went up at, as [method publish] gives it,
## or "" with [method trouble] saying why (Share then opens to say the rest).
func make_link() -> String:
	if not visible:
		_show_model()
	if not store.share_id.is_empty() and state == "published":
		return link()
	if not account.signed_in() and not guest():
		_fail("Sign in to Brickworks to share a model." if _wants_sign_in()
			else Account.waiting_words("Publish goes on"))
		return ""
	return await publish()


## What the panel's line says now: why the last publish made no link.
func trouble() -> String:
	return _status.text.strip_edges() if _status != null else ""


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
	# Signed out: an unlisted link from this browser, no account (uxfixW).
	var unlisted: bool = token.is_empty() and guest() and not as_wip
	if token.is_empty() and not unlisted:
		_fail("Sign in to Brickworks to share a model.")
		_signed_out(_wants_sign_in())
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
	# Busy with a ring before its word, and not pressable twice, while it publishes.
	BwSpinner.busy(_share_guest if unlisted else _publish, true)
	var revision: int = store.world.revision
	# The model as it goes up, for whether the link holds it later (_link_now).
	var model_at: Array = _model_now()
	_follow_enter()
	_progress.disabled = true
	# An ask's publish says the ask, as it was said at the press. A stranger's
	# first link (uxfixW) goes up as quickly too, with no steps carried and no
	# tests: the link in seconds is the point, its viewer works the steps out
	# as an old link's does, and Update the link carries and tests them.
	var quick: bool = _quick or (unlisted and store.share_id.is_empty())
	if not quick:
		_status.text = "Taking its picture…"
	_quick_pictures = quick
	var pictures: Dictionary = await _pictures()
	_quick_pictures = false
	if _not_on(press, name):
		return ""
	var png: PackedByteArray = pictures["png"]
	# Whose model it is, found by the open's check (Main._credit_from_disk):
	# waited for, so what goes up is what the form said, never a CREDIT line
	# and their licence under a form that said "crediting you" (creditreview).
	var waited_until: int = Time.get_ticks_msec() + 120000
	while (LibraryCredit.under_way > 0 or holding > 0) and Time.get_ticks_msec() < waited_until:
		_status.text = "Checking whose model it is…"
		await get_tree().process_frame
	if _not_on(press, name):
		return ""
	if not quick:
		_status.text = "Publishing…"
	# A big model's build order a slice at a time, said and counted.
	var model: String = await store.text_for_file(name, "Writing “%s” for its link…" % name, press)
	if _not_on(press, name):
		return ""
	if model.is_empty():
		_fail("Stopped before it was published.")
		return ""
	# Somebody else's from the Library only while what goes up holds to it, as
	# the server holds it: changed past that, it is the person's own, said
	# before anything is sent, and their licence is theirs to choose.
	var theirs: Dictionary = _theirs()
	if not theirs.is_empty() and not store.credit_needs.is_empty():
		var ours: Dictionary = await LibraryCredit.needs_off_frame(model)
		if _not_on(press, name):
			return ""
		if not LibraryCredit.held(ours, store.credit_needs):
			_held_now = 0
			_follow_theirs()
			show_more()
			_fail("Fewer than half of its parts are %s's model now, so it is yours to share: choose its licence and publish again."
				% str(theirs["by"]))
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
	var credited: Dictionary = theirs if str(store.credit.get("from", "")) == ModelLibrary.FROM \
		else store.credit
	if not credited.is_empty():
		model = ModelStore.with_share(model, "", "", 0, credited)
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
	# Said as somebody else's from the Library: the server refuses it unless it
	# holds the model to that page's model itself (api/share.js).
	if not theirs.is_empty():
		body["library_page"] = str(theirs.get("page", ""))
	if not link_id.is_empty():
		body["id"] = link_id
	body["listed"] = _list.button_pressed and not _list.disabled
	# The ask's answer, offered while it is listed (commfixA): kept with the
	# publish, ticked or not as the person left it.
	var mail_asked: bool = bool(body["listed"]) and not unlisted and _wants(_mail_ask) and mail_state == "ask"
	if mail_asked:
		body["responses_mail"] = _mail_ask.button_pressed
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
		# Its maker's thanks to the original's, kept with it and told to them.
		var thanks: String = _thanks.text.strip_edges()
		if not thanks.is_empty():
			body["thanks"] = thanks
	# What changed, for a link already up: its next version's words.
	var note: String = _note.text.strip_edges()
	if body.has("id") and _wants(_note) and not note.is_empty():
		body["note"] = note
	var answer: Dictionary = {}
	if unlisted:
		# Listed nowhere, credited to nobody; a link of this browser's own is
		# updated, any other (an account's, one adopted or taken down) gets a
		# link of its own from the server.
		answer = await shared.publish_unlisted(body)
		if int(answer["code"]) == 503:
			_guest_closed = true
			_signed_out(_wants_sign_in())
	else:
		answer = await shared.publish(token, body)
	# A link that is not this account's — the model came from somebody
	# else's link, or another account shared it on this device — or one
	# that has gone: the model gets a link of its own.
	if not unlisted and int(answer["code"]) in [403, 404] and body.has("id"):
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
	# Kept with the model, so the next Publish updates this link: written into
	# its saved file in the same act when that file held it as it stood, so a
	# saved model stays saved (uxaudit11 #4: the tab's dot came back at Share,
	# and the house was reopened unsaved the next day).
	store.keep_link(str(said.get("id", "")))
	# This browser's own record of the links it made (AskedCopy): its page
	# tells its maker it is theirs, and opens this model for them (by its
	# own name, where it has one: an untitled build's is nobody's file).
	AskedCopy.mark_shared(store.share_id, store.title if store.title != ModelStore.UNTITLED else "", name)
	# Its card a photograph, drawn now the publish has answered (_card_after):
	# not waited for. A Hero's card is its own photograph already (heroshot).
	if not bool(pictures.get("hero", false)) and not unlisted:
		_card_after(token, store.share_id, revision, Time.get_ticks_msec())
	# What was said stays in the boxes, as the link now has it: the credit
	# as the server kept it, which is the profile's name where there is one.
	_words_for = "%s|%s" % [store.share_id, str(named.call())]
	if said.get("author") is String and body.has("author"):
		_author.text = str(said["author"])
	state = "published"
	if not store.remixed_from.is_empty():
		Account.tell_act(COPY_SHARED)
	_published_for = store.share_id
	_published_revision = revision
	_checked_for = store.share_id
	# The listing asked for at the door is sent: the link says it now.
	_listing_asked = ""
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
	# Published: the box is the link's now, as the server answered.
	_list_chosen_for = ""
	version = int(said.get("version", 1))
	version_said = str(said.get("said", ""))
	# Each line a whole sentence of its own, Shared or Updated in it: put into
	# one ("%s at this link, …"), the word stayed English in every language,
	# "Shared unter diesem Link, 8 Teile" (uxaudit12 #5).
	var updated: bool = bool(said.get("updated", false))
	var parts: int = int(said.get("parts", 0))
	if unlisted:
		# Signed out: the link said once (uxaudit14 #7), the intro giving way to
		# it, and under the link the ask for the account (_make_watch).
		_status.text = GUEST_UPDATED if updated else GUEST_LINK
		_signed_out(_wants_sign_in())
	elif listed:
		_status.text = ("Updated at this link and listed in the gallery, %d parts. Anyone can find it "
			+ "at brickworks.diy/gallery — no account needed." if updated
			else "Shared at this link and listed in the gallery, %d parts. Anyone can find it "
			+ "at brickworks.diy/gallery — no account needed.") % parts
	else:
		_status.text = ("Updated at this link, %d parts. Anyone with it can look — no account needed." if updated
			else "Shared at this link, %d parts. Anyone with it can look — no account needed.") % parts
	# A new version: what changed, and that the one before is kept.
	if version > 1:
		_status.text = ("Version %d is up at this link and listed in the gallery, and version %d is kept at "
			+ "its own." if listed else "Version %d is up at this link, and version %d is kept at its own.") \
			% [version, version - 1]
		_status.text = ("%s %s" % [_status.text, version_said]).strip_edges()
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
	# Put in the gallery by this publish: a founding builder's number, said
	# as the village's house says it, with the way to the wall (uxaudit16 #3).
	founder = int(said.get("founder", 0)) if listed and not unlisted else 0
	if founder > 0:
		_status.text = "%s %s" % [_status.text.strip_edges(), tr("You are founding builder no. %d.") % founder]
	_founder_link.visible = founder > 0
	# In the gallery while the month takes entries and it keeps its rules:
	# the month offered here, one tap (challengedoor).
	_published_credited = said.get("author") is String and not str(said.get("author")).strip_edges().is_empty()
	month_offer = said.get("month") if listed and not unlisted and said.get("month") is Dictionary else {}
	_month_confirm = false
	if not month_offer.is_empty():
		Language.keep_name(SharedModels.worded(month_offer, "title"))
	# The ask's answer, kept with it: the line under the link says what is on.
	var mail: Variant = said.get("responses_mail")
	if mail is Dictionary and bool((mail as Dictionary).get("ready", false)):
		_mail_from(mail as Dictionary)
		_mail_for = _mail_key()
		_mail_told = mail_asked
	# Both lines about mail under the link, drawn again with the answer.
	_follow_watch()
	_note.text = ""
	_show_note(true)
	# What the link now holds: the foot offers Send until either changes.
	_published_model = model_at
	_published_form = _form_now()
	_follow_send()
	# Whether it is marked Tested, or which test it failed and why: a note
	# to its designer, which nobody else is shown.
	var kept: Variant = said.get("tested")
	tested_said = ("" if unlisted else "Not tested yet: Publish tests it.") if quick else Tested.words(tested)
	if kept is Dictionary and not bool((kept as Dictionary).get("kept", false)) and tested.has("tests"):
		tested_said = "Not tested: %s." % str((kept as Dictionary).get("why", "it could not be kept"))
	_status.text = ("%s %s" % [_status.text, tested_said]).strip_edges()
	# Entered in this week's quick build, or why not.
	var entry: Variant = said.get("prompt") if not unlisted else null
	if entry is Dictionary and (entry as Dictionary).get("title") is String:
		Language.keep_name(SharedModels.worded(entry as Dictionary, "title"))
	prompt_said = entry_words(entry)
	if not prompt_said.is_empty():
		_status.text = "%s %s" % [_status.text.strip_edges(), prompt_said]
	_follow_enter()
	_follow_month()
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
## with the 2×4 brick in red lit in 3D." One line for each count of parts
## named, each part in a place of its own: the locale's pattern then takes
## each part whole ("the %s in %s"), where one place holding the list ("the
## 2×4 brick in red and the 1×2 plate in blue") was read as one part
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
	# Signed out, the door first, saying what asking with an account gives;
	# the question typed is kept, and asked once they are in.
	if _wants_sign_in() and not await _door("ask"):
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


## The thanks line and Send thanks, as the model is: a remix's alone, signed
## in (a link made with no account credits nobody and keeps no line), and
## Send thanks once its link is made, with words typed.
func _follow_thanks() -> void:
	if _thanks_field == null:
		return
	var remix: bool = store != null and not store.remixed_from.is_empty() and account != null and account.signed_in()
	_show(_thanks_field, remix)
	_show(_thanks_send, remix and not store.share_id.is_empty())
	_thanks_send.disabled = _thanks_sending or _thanks.text.strip_edges().is_empty() or state in ["publishing", "unpublishing"]


## Send thanks pressed: the remix's line kept with its link, which both pages
## then say, and its original's maker is told with the remix.
func send_thanks() -> void:
	var words: String = _thanks.text.strip_edges()
	var id: String = store.share_id
	if _thanks_sending or words.is_empty() or id.is_empty() or store.remixed_from.is_empty():
		return
	var press: int = _begin_act()
	_thanks_sending = true
	_thanks_send.disabled = true
	var token: String = await account.access_token()
	if token.is_empty():
		_thanks_sending = false
		_fail("Sign in to Brickworks to send thanks.")
		_end_act(press)
		_follow_thanks()
		return
	var answer: Dictionary = await shared.thanks(token, id, words)
	_thanks_sending = false
	if store.model_now() != press:
		_end_act(press)
		return
	if int(answer["code"]) == 200:
		_status.text = "Thanks sent: it shows on both pages, and the original's maker hears of it."
	else:
		_fail(SharedModels.trouble(answer, "Brickworks could not send it just now."))
	_end_act(press)
	_follow_thanks()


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
## previews on other sites, a PNG framed to fill the card, a little room
## round the model, on the studio's warm ground with a soft shadow under it
## (Picture.card_of), whatever their theme. For the site's own pages
## (2026-10-24, docs/SOCIAL.md U15), the same with nothing behind it, so the
## model sits on the page's own ground in its light theme and its dark one
## alike, and a WebP four to three, drawn so, for the cards. {png, cutout,
## thumb}, each empty when there is none to be had (a run with nothing to
## draw with), or when it came out too large to send. The card goes as the
## cut-out, and is drawn as a photograph once the publish has answered
## (_card_after).
func _pictures() -> Dictionary:
	var none := {"png": PackedByteArray(), "cutout": PackedByteArray(), "thumb": PackedByteArray()}
	if picture == null:
		return none
	var shot: Image = await picture.take(CARD)
	if shot == null or shot.is_empty():
		return none
	shot.convert(Image.FORMAT_RGBA8)
	var card: Image = Picture.card_of(shot)
	# heroshot: the model's Hero is the link's picture and its card's: a
	# photograph already, opaque on its own sweep (a Clear one on the
	# ground), cut round the model to fill each as the window's picture does.
	var hero: Image = _hero_used if _hero_used != null and hero_of.is_valid() \
		and hero_of.call() == _hero_used else null
	if hero != null:
		var png_hero: PackedByteArray = _png_under(Picture.cut_to_model(hero, CARD))
		var thumb_hero: PackedByteArray = _card_bytes(Picture.cut_to_model(hero, THUMB * 2), true)
		return {"png": png_hero, "cutout": _png_under(shot), "thumb": thumb_hero, "hero": true}
	var png: PackedByteArray = _png_under(card)
	# And no cut-out: its page shows the picture in its place, as an app's
	# before cut-outs (api/share.js), and a PNG the card's size is a second
	# more to write on a browser's software renderer.
	var cutout: PackedByteArray = PackedByteArray() if _quick_pictures else _png_under(shot)
	# A quick publish (an ask's, a stranger's first link: uxfixW) cuts its card
	# from the picture it took, never drawing the model a second time: on a
	# browser's software renderer a take and its read-back are seconds. Cut
	# round the model, its ground kept clear (uxfixZ): cut round the middle, a
	# wide model lost its ends to four by three.
	var thumb: PackedByteArray = _card_bytes(Picture.cut_to_model(shot, THUMB * 2, Picture.CARD_ROOM, true),
		false) if _quick_pictures else _card_bytes(await picture.take(THUMB * 2), false)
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
		"share_guidelines": _guidelines, "share_question": _question, "share_ask": _ask}
	# heroshot: Use a Hero picture, while the model has none.
	if _hero_button != null and _hero_button.is_visible_in_tree():
		named_controls["share_hero"] = _hero_button
	# Its close is its dialog's ×, by the name a check pressed its Close by.
	var close: Control = _close_control()
	if close != null:
		named_controls["share_done"] = close
	if _ask_open.is_visible_in_tree():
		named_controls["share_ask_open"] = _ask_open
	if _invite != null and _invite.is_visible_in_tree():
		named_controls["together_invite"] = _invite
	if _prompt_box.is_visible_in_tree():
		named_controls["share_prompt"] = _prompt_box
	if _say_made.is_visible_in_tree():
		named_controls["share_say_made"] = _say_made
	if _enter_row.is_visible_in_tree():
		named_controls["share_enter"] = _enter
		named_controls["share_way"] = _way
	# The month offered under what Publish said (challengedoor).
	if _month_row != null and _month_row.is_visible_in_tree():
		named_controls["share_month_enter"] = _month_enter
		if _month_way.visible:
			named_controls["share_month_way"] = _month_way
	if _author.is_visible_in_tree():
		named_controls["share_author"] = _author
	# A remix's thanks line and its Send thanks (hostdesk).
	if _thanks.is_visible_in_tree():
		named_controls["share_thanks"] = _thanks
	if _thanks_send.is_visible_in_tree():
		named_controls["share_thanks_send"] = _thanks_send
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
	# Signed out, the door (trystudio): pressed by name as a person presses it.
	if _sign_in.is_visible_in_tree():
		named_controls["share_sign_in"] = _sign_in
	# Signed out (uxfixW): Share it, and under its link the door to the gallery.
	if _share_guest.is_visible_in_tree():
		named_controls["share_unlisted"] = _share_guest
	if _list_sign_in.is_visible_in_tree():
		named_controls["share_list_sign_in"] = _list_sign_in
	# Under the link, the email when someone opens it (growthA): its line, the
	# field and Email me signed out, the one press signed in, Turn off once on.
	if _watch_box != null and _watch_box.is_visible_in_tree():
		named_controls["share_watch_said"] = _watch_said
		named_controls["share_watch_email"] = _watch_email
		named_controls["share_watch_go"] = _watch_go
		named_controls["share_watch_off"] = _watch_off
	# The ask at the first public act, what it turned on, and a founder's wall (commfixA).
	if _mail_ask != null and _mail_ask.is_visible_in_tree():
		named_controls["share_mail_ask"] = _mail_ask
	if _mail_box != null and _mail_box.is_visible_in_tree():
		named_controls["share_mail_said"] = _mail_said
		named_controls["share_mail_off"] = _mail_off
	if _founder_link != null and _founder_link.is_visible_in_tree():
		named_controls["share_founder"] = _founder_link
	# After the link (uxaudit11 #3): Send, which at a desk is the link's Copy
	# link, and Done.
	if _send.is_visible_in_tree():
		named_controls["share_send"] = _send
		if _send.text == "Copy link":
			named_controls["share_copy_link"] = _send
	if _done.is_visible_in_tree():
		named_controls["share_finish"] = _done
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
	# One control once, by its first name: at a desk Send is the link's Copy link.
	var counted: Dictionary = {}
	for name: String in named_controls:
		var control: Control = named_controls[name]
		if control.is_visible_in_tree() and name != "share_more" and name != "share_guidelines" \
				and not control is LinkButton and not counted.has(control):
			counted[control] = true
			shown.append(name)
	return shown


## What a browser test cannot read off the canvas.
func page_state() -> Dictionary:
	return {"open": visible, "state": state, "id": store.share_id if store != null else "",
		"url": url, "embed": embed, "status": _status.text if _status != null else "",
		# Signed out (uxfixW): whether Share it makes an unlisted link, and the
		# first line the panel says.
		"guest": guest() if account != null else false,
		"intro": _intro.text if _intro != null and _intro.visible else "",
		# The email under the link (growthA): what it offers ("", ask, offer,
		# on), its words as drawn, and the address it goes to once on.
		"watch": {"state": watch_state, "said": _watch_said.text if _watch_said != null and _watch_said.visible else "",
			"busy": _watch_busy, "address": _watch_address if watch_state == "on" else "",
			"closed": _watch_closed},
		# The ask at the first public act (commfixA): its state ("", ask, on,
		# off, closed), whether the box is offered and ticked, the line said
		# once answered; and the founding number the publish told.
		"mail": {"state": mail_state, "offered": _wants(_mail_ask) if _mail_ask != null else false,
			"ticked": _mail_ask.button_pressed if _mail_ask != null else false,
			"said": _mail_said.text if _mail_box != null and _mail_box.visible else "", "busy": _mail_busy},
		"founder": founder, "link_checks": link_checks,
		# The month the publish offered (challengedoor): its title, whether its
		# row is shown, and the entry once made.
		"month": {"offered": SharedModels.worded(month_offer, "title") if not month_offer.is_empty() else "",
			"shown": _month_row.is_visible_in_tree() if _month_row != null else false,
			"entered": str(entry.get("way", "")), "said": enter_said,
			# What the press does, said before it does it, and whether it is
			# the second press of a link that could not enter as published.
			"does": _month_said.text if _month_said != null and _month_said.visible else "",
			"confirm": _month_confirm, "button": _month_enter.text if _month_enter != null else ""},
		"hero_shown": _hero_button.is_visible_in_tree() if _hero_button != null else false,
		"guidelines_shown": _guidelines.is_visible_in_tree() if _guidelines != null else false,
		"link": link(), "playing": playing,
		"opens": _wants(_opens_row) if _opens_row != null else false,
		"simple": _compact, "more": _more, "shown": Array(controls_shown()) if visible else [],
		"tall": wanted_tall() if _column != null else 0.0,
		"moves": Array(moves),
		"listed": _list.button_pressed if _list != null else false,
		"credit": _credit.button_pressed if _credit != null else false,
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
		# Somebody else's from the Library (filecredit): whose, as said under
		# the name, and the licence as shown and its words.
		"modelled_by": _modelled.text if _modelled != null and _modelled.visible else "",
		"licence_shown": _licence.text if _licence != null else "",
		"licence_said": _licence_field.help if _licence_field != null else "",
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
		# The foot after the link (uxaudit11 #3): the one primary's words, and
		# whether the link holds the model as it is (_link_now).
		"primary": _primary_words(), "link_now": _link_now() if _publish != null else "",
		"ask": {"state": ask_state, "said": ask_said, "thread": asked_thread.duplicate(),
			"question": _question.text if _question != null else "",
			"hint": _question.placeholder_text if _question != null else "",
			"about": _ask_about.text if _ask_about != null else "",
			"step": int(_asking.get("step", 0)), "parts": (_asking.get("parts", []) as Array).size()
				if _asking.get("parts") is Array else 0,
			"disabled": _ask.disabled if _ask != null else true},
		"progress_disabled": _progress.disabled if _progress != null else true}


## The words of the foot's one primary shown now ("" for none): "Send", "Copy
## link", "Update the link", "Share it"...
func _primary_words() -> String:
	if _answers == null:
		return ""
	for act: Node in _answers.get_children():
		var button := act as Button
		if button != null and button.is_visible_in_tree() and button.theme_type_variation == &"PrimaryButton":
			return button.text
	return ""


## Its dialog's ×, the one way it closes besides Escape (BwPanel).
func _close_control() -> Control:
	var held: BwPanel = BwPanel.of(self)
	return held.dialog.close_button() if held != null else null
