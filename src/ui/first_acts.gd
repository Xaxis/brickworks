## A copy just made by Open in Brickworks (Main._maybe_copy): three first
## things to do with it, offered once: Recolour a part, Add a part and
## Build it, and × to put it away (firstminute, 2026-11-23).
##
## The walk behind docs/MASTERPLAN.md's row 11 found a stranger who pressed
## Open in Brickworks on a model, signed in, and was left in a full CAD with
## nothing to say what to do with the copy: of six visits, one put a part
## down and none saved. Each act is one press to the tool a first change
## takes, and does what the app's own commands do (EditVerbs, the parts,
## the timeline), so nothing here is a second way of doing anything.
##
## Where it stands: at a desk, a bar of the studio's frame at the head of the
## model's column, as a sub-assembly's path is ([method as_bar]): its words,
## the three acts beside them and × at the row's end, one row in the strip's
## FrameNotices role, quiet (no accent: Share is the one yellow button), above
## the model's room and never over the model. It was a line of the notices'
## strip, which the frame keeps down, its notes the bell's (studio2), so a
## stranger at 1280 saw nothing to do with the copy unless they opened the
## bell (trystudio's walk, firstminute_probe red on pre261; firstacts,
## 12-10). On a phone and a tablet it is a line of the strip, in the theme's
## Notice role, as every line there is (themefaces).
##
## Gone at the person's first change to the model, however it was made (Main
## ._on_model_edited), at Escape, at ×, and when another model is opened. It
## is offered to a person once ever on this device ([method offer] keeps who
## was offered, ShellPrefs "first_acts"), so a reload, a second copy or a
## second tab does not offer it again.
##
## And its second offer, Send it back ([method offer_back]; uxaudit11's
## eleventh, loopfixA): once that first change to a copy of a link somebody
## sent them is kept, the same bar says "Your version of “My first house”"
## with one primary, Send it back. One press makes their link (no account
## needed: Main._send_it_back, the Share panel's own publish, counted as
## studio.copy_shared) and sends it: the phone's own share sheet, where the
## chat they came from is one tap away, or the link copied at a desk. Then it
## says the link, with Send (or Copy link) to send it again. Before, the bar
## went at the first change and nothing invited the second turn. Beside Send
## then, quiet, "Email me when someone opens it" (growthA, uxaudit14 #1): the
## friend who sent a version back was never told when it was opened. It opens
## Share on that link, whose line under the link asks for the address
## (SharePanel.focus_watch, Main._watch_sent_link): one ask, the panel's.
##
## And its third, for a copy of this week's quick build's template
## ([method offer_week]; uxaudit13 #7): the week's title, the day to publish
## by and its brief, with one primary, Enter it, which opens Share with the
## copy listed in the gallery so its Publish enters it. It stays through the
## person's changes: the building is what it is about.
class_name FirstActs
extends PanelContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

## The acts, in order, and their words.
const ACTS: Array[String] = ["recolour", "add", "build"]
const WORDS: Dictionary = {"recolour": "Recolour a part", "add": "Add a part", "build": "Build it"}
## What each says it does, for the pointer and a screen reader.
const TIPS: Dictionary = {
	"recolour": "The Paint tool: pick a colour, then click a part to paint it",
	"add": "The parts: pick one, then click where it goes",
	"build": "The timeline: the model step by step, as its booklet builds it"}
## Each act's picture at a desk: the tool bar's own for the tool it takes
## (Paint, Place, Steps), so the press is seen to lead there.
const PICTURES: Dictionary = {"recolour": "paint", "add": "build", "build": "timeline"}
## Under this much room across, a strip's line goes without its words.
const NARROW := 560.0
## Its words at a desk give way (an ellipsis, then none) before the acts do:
## under this many units of room they are not shown.
const LEAST_WORDS := 96.0
## How many people this device remembers were offered it.
const KEPT := 40

## What each act does: a Callable of no arguments, set by Main; "back" is
## Send it back's, "watch" its link's "Email me when someone opens it".
var acts: Dictionary = {}
## Whether Send it back shows now, the screen's one primary: the studio's
## Share steps down to secondary meanwhile and is yellow again once it goes
## (one yellow on screen, the lead 12-12; Main._share_steps_down).
signal sends_back(on: bool)
var _sends: bool = false

var _words: Label
var _buttons: Dictionary = {}
var _close: Button
var _row: HBoxContainer
## The room between the acts and × in a bar ([method as_bar]).
var _gap: Control
var _bar: bool = false
## Which offer it shows: "acts" (the three first acts) or "back" (Send it
## back, and the link it made).
var _mode: String = "acts"
## Send it back's one button, and where it stands: "offer", "making",
## "made" (the link sent, or to send again: [member _url]) or "failed".
var _back: Button
## Its link made: "Email me when someone opens it" beside Send (growthA).
var _watch: Button
var _back_state: String = ""
var _url: String = ""
## The week's quick build's Enter it, and the week it shows (offer_week).
var _enter: Button
var _week: Dictionary = {}


func _ready() -> void:
	# Its folded line's words in Simple on a phone (SimpleLayer.NOTICE_TITLE).
	set_meta(&"notice_title", "Your copy")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A line of the strip in the theme's Notice role, light or dark as the
	# app is (themefaces): it drew a dark face of its own and a blue first
	# button, dark in a light studio.
	theme = BwTheme.theme()
	theme_type_variation = &"FrameNotices" if _bar else &"Notice"
	_row = HBoxContainer.new()
	_row.theme_type_variation = &"ButtonRow"
	add_child(_row)
	_words = Label.new()
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Said with the copy's name in it, in the person's language.
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_words.mouse_filter = Control.MOUSE_FILTER_PASS
	_row.add_child(_words)
	for act: String in ACTS:
		var button: Button = Look.strip_button(str(WORDS[act]), false)
		button.name = "first_" + act
		button.tooltip_text = str(TIPS[act])
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(_do.bind(act))
		_row.add_child(button)
		_buttons[act] = button
	# Send it back, the one primary of the second offer (the accent, as a
	# panel's one way on is): hidden while the three acts show.
	_back = Look.strip_button("Send it back", true)
	_back.name = "first_back"
	_back.tooltip_text = "Makes your version's own link, which anyone can open with no account, and sends it"
	_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back.visible = false
	_back.pressed.connect(_send)
	_row.add_child(_back)
	# Once its link is made, the ask for the account where the link is
	# (growthA, uxaudit14 #1): quiet beside Send, it opens Share on that link
	# with its email line's field ready (SharePanel.focus_watch), the one ask.
	_watch = Look.strip_button("Email me when someone opens it", false)
	_watch.name = "first_back_watch"
	_watch.tooltip_text = "We email you when someone opens your link or makes their own version, at most once a day"
	_watch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_watch.visible = false
	_watch.pressed.connect(func() -> void:
		var done: Variant = acts.get("watch")
		if done is Callable and (done as Callable).is_valid():
			(done as Callable).call())
	_row.add_child(_watch)
	# The week's quick build's one primary (offer_week): Share opened with
	# the copy listed in the gallery, so its Publish enters it.
	_enter = Look.strip_button("Enter it", true)
	_enter.name = "first_enter"
	_enter.tooltip_text = "Opens Share with your version listed in the gallery: publishing it enters this week's quick build"
	_enter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_enter.visible = false
	_enter.pressed.connect(_do_enter)
	_row.add_child(_enter)
	_gap = Control.new()
	_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_child(_gap)
	# The system's one close, the × in its IconButton role (uxaudit).
	_close = BwDialog.close_control(dismiss, "Not now")
	_row.add_child(_close)
	_lay()
	get_viewport().size_changed.connect(_fit)


## A bar of the studio's frame at the head of the model's column, in the
## notices strip's own role (FrameNotices), not a card in it: its words and
## the acts at the left, each act with its tool's picture, × at the row's end.
func as_bar() -> void:
	_bar = true
	if _row != null:
		theme_type_variation = &"FrameNotices"
		_lay()


func _lay() -> void:
	# In a strip's card the words take the room and the buttons stand at the
	# card's right, as every line of the strip lays them (NoticeRows); in a
	# bar the acts follow the words, as the sentence goes on into them.
	_words.autowrap_mode = TextServer.AUTOWRAP_OFF if _bar else TextServer.AUTOWRAP_WORD_SMART
	_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if _bar else TextServer.OVERRUN_NO_TRIMMING
	_words.clip_text = _bar
	_words.size_flags_horizontal = Control.SIZE_FILL if _bar else Control.SIZE_EXPAND_FILL
	_words.custom_minimum_size = Vector2.ZERO if _bar else Vector2(120, 0)
	_gap.visible = _bar
	# A phone held upright has the three acts and × on one line only with a
	# tool row's room between them (4, where a desk's buttons have 8): with
	# 8 its × went alone onto a second line at 390 (Main._words_over_buttons
	# takes this room for the row it wraps).
	_row.theme_type_variation = &"ButtonRow" if _bar else &"ToolRow"
	for act: String in ACTS:
		var button: Button = _buttons[act]
		button.icon = StudioLook.icon(str(PICTURES[act]), 16.0, self) if _bar else null
	_back.icon = StudioLook.icon("share", 16.0, self) if _bar else null
	_enter.icon = StudioLook.icon("share", 16.0, self) if _bar else null
	_fit()


## Offered for the copy [param name] to [param person] (the account's id, or
## its address), unless they were offered it before on this device. True
## when it shows.
func offer(name: String, person: String) -> bool:
	if person.is_empty() or offered_before(person):
		return false
	_keep(person)
	_show_mode("acts")
	_words.text = tr("“%s” is yours to change:") % name
	visible = true
	_fit()
	return true


## Send it back, offered for the person's version of the link named
## [param of] once its first change is kept: "Your version of “of”", and the
## one primary that makes its link and sends it.
func offer_back(of: String) -> void:
	_show_mode("back")
	# A press left making a link for a model another open took away.
	BwSpinner.busy(_back, false)
	_back_state = "offer"
	_url = ""
	_words.text = tr("Your version of “%s”") % of if not of.is_empty() else tr("Your version")
	_back.text = "Send it back"
	_back.tooltip_text = "Makes your version's own link, which anyone can open with no account, and sends it"
	visible = true
	_fit()


## This week's quick build's own bar, for a copy of its template (Welcome
## back's Start, the first build's end, the site's): its title, the day to
## publish by and its brief, and Enter it, the one primary. uxaudit13 #7: the
## copy opened under "is yours to change: Recolour a part · Add a part",
## and nothing on screen gave the brief, the day, or that publishing it in
## the gallery enters it. Offered every time such a copy opens; gone at ×,
## Escape, Enter it, or another model.
func offer_week(prompt: Dictionary) -> void:
	_week = prompt
	_show_mode("week")
	# On a phone and a tablet a line of the strip, over the model's room: the
	# brief cut as every touch screen's is (SharedModels.BRIEF_ON_A_PHONE),
	# the whole in its tooltip.
	var line: String = week_words(prompt, -1 if _bar else SharedModels.BRIEF_ON_A_PHONE)
	_words.text = line
	_words.tooltip_text = week_words(prompt)
	visible = true
	# Fitted, never laid out again: on a phone Main has moved the row's
	# children into a column of its own (_words_over_buttons) and freed it.
	_fit()


## The bar's words for [param prompt]: "This week's quick build, Tiny
## workshop · publish by 13 December: “its brief”", in the person's language
## (its title and brief as the console gave them in it, else as written),
## the brief cut to [param most] characters (SharedModels.brief_cut).
func week_words(prompt: Dictionary, most: int = -1) -> String:
	var title: String = SharedModels.worded(prompt, "title")
	var brief: String = SharedModels.brief_cut(SharedModels.worded(prompt, "brief"), most)
	var day: String = SharedModels.day_words(str(prompt.get("ends_on", "")))
	var head: String = tr("This week's quick build, %s · publish by %s") % [title, day] if not day.is_empty() \
		else tr("This week's quick build, %s") % title
	return head + (": “%s”" % brief if not brief.is_empty() else "")


## The week it shows ({} for none).
func week() -> Dictionary:
	return _week if visible and _mode == "week" else {}


func _do_enter() -> void:
	dismiss()
	var done: Variant = acts.get("enter")
	if done is Callable and (done as Callable).is_valid():
		(done as Callable).call()


## Send it back pressed: its link on its way.
func sending() -> void:
	_back_state = "making"
	_words.text = tr("Making your version's link…")
	BwSpinner.busy(_back, true)
	_fit()


## Its link [param url] made: sent by the phone's own share sheet when
## [param sheet], else copied; said, with the button to send it again.
func sent(url: String, sheet: bool) -> void:
	BwSpinner.busy(_back, false)
	_back_state = "made"
	_url = url
	_words.text = (tr("Your link: %s") if sheet else tr("Link copied: %s. Paste it to them.")) \
		% url.trim_prefix("https://").trim_prefix("http://")
	_back.text = "Send" if sheet else "Copy link"
	_back.tooltip_text = "Opens your phone's share sheet with your link" if sheet \
		else "Puts your link on the clipboard again"
	_watch.visible = acts.has("watch")
	_fit()


## Its link not made: [param why] said, and the button opens Share, whose
## panel says what to do (sign in, try again).
func send_failed(why: String) -> void:
	BwSpinner.busy(_back, false)
	_back_state = "failed"
	_watch.visible = false
	_words.text = why
	_back.text = "Share…"
	_back.tooltip_text = "Opens Share, which says what it needs"
	_fit()


func _show_mode(mode: String) -> void:
	_mode = mode
	for act: String in ACTS:
		(_buttons[act] as Control).visible = mode == "acts"
	_back.visible = mode == "back"
	_watch.visible = false
	_enter.visible = mode == "week"
	if mode != "week":
		_words.tooltip_text = ""
	if mode != "back":
		BwSpinner.busy(_back, false)
		_back_state = ""
	_tell_sends()


func _tell_sends() -> void:
	var on: bool = visible and _mode in ["back", "week"]
	if on != _sends:
		_sends = on
		sends_back.emit(on)


func _send() -> void:
	var done: Variant = acts.get("back")
	if done is Callable and (done as Callable).is_valid():
		(done as Callable).call()


## The model was changed: the three first acts have done their work, and go;
## or, where Send it back comes in their place once the change is kept
## ([param back_coming]), stay till it does, so the bar is not taken away
## from over the model and put back a moment later. Send it back stays: it
## comes after a change.
func changed(back_coming: bool = false) -> void:
	if _mode == "acts" and not back_coming:
		dismiss()


## Which offer shows ("acts" or "back"), and Send it back's state and link.
func mode() -> String:
	return _mode if visible else ""


func back_state() -> String:
	return _back_state if visible and _mode == "back" else ""


func link() -> String:
	return _url


## Whether [param person] was offered it before on this device.
static func offered_before(person: String) -> bool:
	var kept: Variant = ShellPrefs.value("first_acts")
	return kept is Array and (kept as Array).has(person)


static func _keep(person: String) -> void:
	var kept: Variant = ShellPrefs.value("first_acts")
	var people: Array = (kept as Array).duplicate() if kept is Array else []
	people.erase(person)
	people.append(person)
	ShellPrefs.put("first_acts", people.slice(maxi(people.size() - KEPT, 0)))


func dismiss() -> void:
	visible = false


func _do(act: String) -> void:
	dismiss()
	var done: Variant = acts.get(act)
	if done is Callable and (done as Callable).is_valid():
		(done as Callable).call()


## Escape, wherever the focus is, puts it away; and goes on to do what it
## does there (puts back what is in hand, lets go of the selection).
func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and (event as InputEventKey).pressed \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		dismiss()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _bar:
		_fit_words.call_deferred()
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_tell_sends()


func _fit() -> void:
	if _words == null:
		return
	if _bar:
		_fit_words.call_deferred()
		return
	# A phone held upright has room for the three acts and × alone; Send it
	# back's and Enter it's one button leave their words the room, which they
	# wrap in. The week's bar is the one line of the week on every screen
	# (Main._ask_prompt tells the strip's notice nothing while it shows): on a
	# phone it stood as Enter it and × alone over the notice's brief, the two
	# a strip over the model's top (prompt_probe at 390, polish2).
	_words.visible = _mode in ["back", "week"] or (get_viewport_rect().size.x >= NARROW
		and not (Phone.on() and not Phone.wide()))


## In a bar, the words as wide as they are where the column has the room,
## trimmed to it where not, and gone under [constant LEAST_WORDS]: never what
## holds the model's column wide (a clipped label asks for no width of its
## own, so its width is given here, from the room the rest of the row leaves).
func _fit_words() -> void:
	if _words == null or not _bar or not is_inside_tree() or not is_instance_valid(_row):
		return
	var room: float = size.x
	var box: StyleBox = get_theme_stylebox(&"panel")
	if box != null:
		room -= box.get_minimum_size().x
	var gap: float = float(_row.get_theme_constant(&"separation"))
	for button: Control in [_buttons["recolour"], _buttons["add"], _buttons["build"], _back, _watch, _enter]:
		if button.visible:
			room -= button.get_combined_minimum_size().x + gap
	room -= _close.get_combined_minimum_size().x + gap
	var font: Font = _words.get_theme_font(&"font")
	var wide: float = ceilf(font.get_string_size(_words.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		_words.get_theme_font_size(&"font_size")).x) + 2.0
	var given: float = minf(wide, room - gap)
	_words.visible = given >= LEAST_WORDS
	var least := Vector2(maxf(given, 0.0) if _words.visible else 0.0, 0.0)
	if not _words.custom_minimum_size.is_equal_approx(least):
		_words.custom_minimum_size = least


## Whether it is a bar of the frame ([method as_bar]) rather than a strip's line.
func is_bar() -> bool:
	return _bar


## Each act's button while it shows, for the page to find
## (tools/web/firstminute_flow.mjs).
func controls_by_name() -> Dictionary:
	if not is_visible_in_tree():
		return {}
	var named: Dictionary = {"first_close": _close}
	if _mode == "back":
		named["first_back"] = _back
		if _watch.is_visible_in_tree():
			named["first_back_watch"] = _watch
		return named
	if _mode == "week":
		named["first_enter"] = _enter
		return named
	for act: String in ACTS:
		named["first_" + act] = _buttons[act]
	return named


## Offered ([code]shown[/code]); in sight ([code]in_sight[/code]: a line of a
## strip held down is offered and seen by nobody); and where: "bar" at a
## desk, "strip" on a phone or a tablet. Which offer ([code]mode[/code]:
## "acts" or "back"); Send it back's state ([code]back[/code]: offer,
## making, made, failed), its button's words and the link it made.
func page_state() -> Dictionary:
	return {"shown": visible, "in_sight": is_visible_in_tree(), "where": "bar" if _bar else "strip",
		"acts": ACTS.duplicate() if visible and _mode == "acts" else [],
		"words": _words.text if _words != null else "", "mode": mode(), "back": back_state(),
		"button": _back.text if _back != null and _mode == "back" else "", "link": _url,
		# Its link made: the ask for the account beside Send (growthA).
		"watch": _watch != null and _watch.visible and visible and _mode == "back",
		# The week's quick build's bar: its title ("" for none).
		"week": SharedModels.worded(_week, "title") if visible and _mode == "week" else ""}
