## A question or a short task over the app: its title row with a close
## button, its words or its fields, then its answers together at the right,
## the secondary then the primary. One way to ask, everywhere: the app had
## 222 places building the engine's AcceptDialog and ConfirmationDialog,
## grey windows from another program beside its own panels.
##
##   var dialog: BwDialog = BwDialog.create(self, "Delete this model?",
##       "It goes from this computer for good.", "Delete", "Cancel")
##   dialog.danger = true
##   if await dialog.ask() == BwDialog.Result.PRIMARY:
##       ...
##
## [method create] gives a BwSheet instead, the same in every way, where
## the window is a phone's (narrower than BwTokens.PHONE_WIDTH).
##
## The rules, the same for every dialog (docs/APP_DESIGN_SYSTEM.md):
## - It holds the window: nothing behind it takes a click, a key or the
##   wheel, and the keyboard's Tab goes round inside it.
## - Escape and the close button answer DISMISSED, which is never the
##   primary act. A click on the dim beside it does too, unless
##   [member close_on_outside] is off, or the dialog has a field to type in
##   or a danger answer: those keep it, whatever close_on_outside says, so
##   a stray click never throws away words or the way back.
## - The primary button has the focus as it opens (the first field, if it
##   has fields), and the focus goes back where it was when it closes.
## - It rises and fades in over BwTokens.MOTION.open and out over close;
##   with reduced motion it is simply there. Its first frame is the next
##   frame drawn after [method ask]: nothing is loaded or built late.
## - A screen reader hears a modal dialog named by its title, its words as
##   its description (BwSurface).
## - It answers for the model it was asked over: given once another model is
##   open, an answer is DISMISSED and the person told ([member asked_over]).
##
## A panel over the model (Share, Settings, Account, the Library) is the
## same dialog holding a body of its own that outlives it closing: made
## with [method panel], [member kept] on, so closing hides it and the next
## [method ask] shows it again with what was typed and chosen still there.
## Its answers are its body's (a panel's one primary is in its own foot), so
## the dialog's own buttons are hidden; it is [member height] tall where the
## window has room, its body scrolling inside. BwPanel keeps one for a
## Control and shows it as that Control is shown.
class_name BwDialog
extends CanvasLayer

enum Result { DISMISSED, PRIMARY, SECONDARY, EXTRA }

## Answered once, as the dialog starts to close.
signal answered(result: Result)

const SCENE_PATH := "res://ui/components/bw_dialog.tscn"
const SHEET_PATH := "res://ui/components/bw_sheet.tscn"

@export var title: String = ""
@export_multiline var message: String = ""
## Empty: no primary button, for a dialog that only shows something and
## closes by its × (About, a licence's text).
@export var primary_text: String = "OK"
## Empty: no secondary button.
@export var secondary_text: String = ""
## A third answer, apart from the other two at the row's far left (a phone
## stacks it under the primary): "Don't save" beside Cancel and Save, as
## the desktops' own save questions place it. Answers EXTRA. Empty: none.
@export var extra_text: String = ""
## The third answer cannot be taken back ("Don't save", "Start new without
## saving"): drawn as a DangerButton, never the primary's colour.
@export var extra_danger: bool = false
## The primary act cannot be taken back: drawn as a DangerButton.
@export var danger: bool = false
@export var close_on_outside: bool = true
## Its width at most, in units; a narrower window gets 16 units each side.
@export var width: float = 440.0:
	set(value):
		width = value
		if is_node_ready():
			_lay_out()
## Its height, in units, for a body that scrolls inside it (0: as tall as
## what it holds); a shorter window gets 16 units above and below.
@export var height: float = 0.0:
	set(value):
		height = value
		if is_node_ready():
			_lay_out()
## Closing hides it, and [method ask] shows it again: a panel kept with its
## body (Share, Settings), rather than a question freed once answered.
@export var kept: bool = false
## The window behind it dimmed. Off for a sheet whose point is the model
## above it (the History, scrubbed with the model moving in plain view); it
## holds the window all the same.
@export var dim: bool = true
## A menu off the app bar (Your account): set, it stands under this control,
## its right edge at the control's, the dialog's own face with no dim, and a
## click beside it closes it whatever it holds, as the bell's list beside it
## does. It was a centred modal beside the bell's anchored list (uxaudit4
## #5). Null, or the control not shown, or a phone's sheet: centred.
var anchor: Control = null
## Where an anchored one rests, its frame's top (_animate moves from it).
var _rest_y: float = 0.0
## The model it is asked over (Builder.carry as [method ask] puts it up). An
## answer given once that model is no longer open is DISMISSED as it closes,
## and the person told the change was refused, so no answer acts on another
## model, whatever its asker calls next: Move to step's, the baseplate's size
## and Save this view's answers, given after a session opened another model,
## landed in that one (editrev4 F1). Null until asked.
var asked_over: Builder.Intent = null
## Raised by the app, not by a press: an offer made as a model opens, a save
## made in another tab, a list found wanting after a load. For
## [constant UNASKED_GRACE_MS] after it shows, a press beside it goes on to
## what lies under it, the question staying up to be answered, and a field
## being typed in as it comes keeps the keys. A press aimed at the app as it
## came up was its own: it only closed the question, and did nothing of what
## was meant (sharefix, 12-11: Simple's "can't change this model", up 1-2 s
## after an open, took the next press on Share). A question nobody needs to
## answer is a BwToast, never this (docs/APP_DESIGN_SYSTEM.md, Unasked).
var unasked: bool = false
## How long, from the frame it shows, an unasked one lets a press beside it
## go to what is under it, in ms; held on while a press that went through is
## still down.
const UNASKED_GRACE_MS := 1000
## When it last showed (Time.get_ticks_msec), and whether a press beside it
## goes to what is under it now (an unasked one's first moment).
var _shown_ms: int = 0
var _letting_through: bool = false
## Which showing the grace's timer was set for: a kept panel shown again
## starts its own.
var _grace_n: int = 0

static var _scenes: Dictionary = {}
static var _open: Array[BwDialog] = []

var result: Result = Result.DISMISSED
var _host: Node
var _focus_before: Control
var _closing: bool = false
## What was put away to fit over the keyboard (_above_keyboard).
var _squeezed: Array[Control] = []
## What it holds that put something away for the keyboard (squeeze_for_keyboard).
var _squeezers: Array[Node] = []
## One of those gave up its list's height and asks for the room above the
## keyboard filled (_fit_height).
var _fills_for_keyboard: bool = false
## How much of the window, in the surface's units, the on-screen keyboard
## covers while a field in it is typed in: no part of its height (_fit_height).
var _under: float = 0.0
## The frame it came up in, and how many after it Escape closes it.
var _up_frame: int = 0
const ESCAPE_AFTER_FRAMES := 2
## It has a field to type in: a click beside it never closes it.
var _typed_in: bool = false
var _tween: Tween
## Put in the window by [method ask], not by [method panel].
var _asking: bool = false
## A panel's content scrolls in this ([method panel]), its title row and its
## answers never: so it fits the window at any interface size.
var _scroll: ScrollContainer = null

@onready var _root: Control = %Root
@onready var _scrim: Control = %Scrim
@onready var _frame: Control = %Frame
@onready var _panel: BwSurface = %Panel
@onready var _title: Label = %Title
@onready var _close: Button = %Close
@onready var _body: VBoxContainer = %Body
@onready var _message: Label = %Message
@onready var _primary: Button = %Primary
@onready var _secondary: Button = %Secondary
@onready var _extra: Button = %Extra
@onready var _buttons: Container = %Buttons


## [param host]'s window's room in the units of a dialog or sheet made now:
## its points, where the app draws the floating surfaces larger
## (BwTheme.surface_scale). What is put in one is sized in these, never in
## the window's own units: a phone's browser has 735 of those across 390
## points, and content sized in them stood 1.9 times too wide (stepsheet).
static func room_of(host: Node) -> Vector2:
	return host.get_viewport().get_visible_rect().size / BwTheme.surface_scale_now()


## Whether a dialog made now for [param host]'s window is a phone's sheet
## ([method create]): what lays itself out for a sheet asks this, not
## BwTheme.narrow of the window's units, which read a 390 phone as wide.
static func sheet_for(host: Node) -> bool:
	return BwTheme.narrow(room_of(host).x)


## A dialog for [param host]'s window, or a sheet where that window is a
## phone's. Not yet shown: set it up, then [method ask].
static func create(host: Node, title_words: String, message_words: String = "",
		primary_words: String = "OK", secondary_words: String = "") -> BwDialog:
	var made: BwDialog = scene(SHEET_PATH if sheet_for(host) else SCENE_PATH).instantiate() as BwDialog
	made._host = host
	made.title = title_words
	made.message = message_words
	made.primary_text = primary_words
	made.secondary_text = secondary_words
	return made


## A panel over [param host]'s window holding [param content] (a sheet on a
## phone): kept, with no answers of its own, [param wide] wide at most and
## [param tall] tall (0: as tall as content). In the window at once and
## hidden, so its content is in the tree before it is first shown, as the
## panels it replaces were; [method ask] shows it.
static func panel(host: Node, title_words: String, content: Control, wide: float = 520.0,
		tall: float = 0.0) -> BwDialog:
	var made: BwDialog = create(host, title_words, "", "", "")
	made.kept = true
	# It stands in the window, not under its host, so it goes when its host
	# is freed ([method _host_freed]).
	host.tree_exiting.connect(made._host_freed.bind(host))
	made.width = wide
	made.height = tall
	# A panel is a form or a list a person works in: a stray click beside it
	# never throws that away. Escape and its × close it.
	made.close_on_outside = false
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# In a scroll of its own, the title row and the answers outside it: a
	# panel taller than the window scrolls its body. Settings at 130% and 150%
	# grew past the window and stood centred with its × above the top
	# (app_a11y, launchfix).
	# Under a finger (a sheet, or the touch layout) as before: there a panel's
	# own lists scroll by a drag (TouchSizing), and a scroll of the body's own
	# took the drag nowhere, Settings' rows out of reach at 390 and 844 x 390.
	# A panel that is one form with no list of its own (Brickify's choices,
	# scrolls_whole) scrolls in the body's under a finger too, its foot
	# pinned under it: held in a sheet as it was, it stood taller than a
	# phone, its title above the screen and Brickify below it (searchpages).
	# Said by its method, or by its meta where it is a plain container (Page
	# setup's tabs, a section's report: taller than a phone on its side at
	# 150%, their titles above the window; sheetsibs).
	var whole: bool = content.has_method(&"scrolls_whole") and bool(content.call(&"scrolls_whole")) \
		or bool(content.get_meta(&"scrolls_whole", false))
	if (made is BwSheet or BwTheme.touch or BwTheme.surface_touch) and not whole:
		made.body().add_child(content)
		host.get_viewport().add_child(made)
		return made
	var scroll := BwScroll.new()
	scroll.name = "BodyScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	scroll.add_child(content)
	made.body().add_child(scroll)
	made._scroll = scroll
	# As tall as what it holds now, not as it opened: Account's Your AI and
	# its connections come seconds after it opens, and a body fitted only
	# then kept that height and scrolled, Sign out cut off at its foot.
	content.minimum_size_changed.connect(made._content_grew)
	host.get_viewport().add_child(made)
	return made


## A kept panel's [param host] leaving the tree to be freed (it, or a node
## over it, queued for deletion): the panel goes in the same frame, with all
## it holds. Added to the window, never to its host, a panel outlived it: the
## challenge's rules, held over Main's window, read Main's freed world four
## times a second after a check freed Main (shots438, reds18). A host only
## moved in the tree keeps its panel.
func _host_freed(host: Node) -> void:
	var at: Node = host
	while at != null:
		if at.is_queued_for_deletion():
			queue_free()
			return
		at = at.get_parent()


## The scene at [param path], loaded once: opening a dialog loads nothing.
static func scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path] as PackedScene


## Every dialog and sheet up now, the newest last.
static func open_now() -> Array[BwDialog]:
	return _open.duplicate()


## The dialog up now that hears Escape (the newest), or null.
static func newest() -> BwDialog:
	return null if _open.is_empty() else _open.back()


## A yes-or-no question, asked: true for [param yes]; false for
## [param no], Escape, the × or a click beside it. [param danger] when
## [param yes] cannot be taken back (Delete, Clear it): the keys start on
## [param no], and a stray click beside it does nothing.
static func confirm(host: Node, title_words: String, message_words: String, yes: String,
		no: String = "Cancel", is_danger: bool = false) -> bool:
	var dialog: BwDialog = create(host, title_words, message_words, yes, no)
	dialog.danger = is_danger
	return await dialog.ask() == Result.PRIMARY


## Words and a × only, nothing to answer: About, a section's report.
static func show_words(host: Node, title_words: String, message_words: String) -> BwDialog:
	var dialog: BwDialog = create(host, title_words, message_words, "")
	dialog.ask()
	return dialog


## How many times any dialog has been asked: a command that put one up
## (About, a question it asks) waited on the person, not on its own work,
## and is neither said as working nor timed by that wait (Working.attend).
static var asked_count: int = 0


## Show it over [param host]'s window (the one given to [method create] if
## none), and wait for the answer.
func ask(host: Node = null) -> Result:
	asked_count += 1
	if host != null:
		_host = host
	assert(_host != null and _host.is_inside_tree(), "BwDialog.ask: no host in the tree")
	_focus_before = _host.get_viewport().gui_get_focus_owner()
	# One surface at a time: a popover open beside a control goes first.
	BwPopover.close_any()
	if is_inside_tree():
		# A kept panel shown again: as it opened the first time.
		if is_shown():
			return await answered
	asked_over = Builder.carry()
	if is_inside_tree():
		_open.erase(self)
		layer = BwTheme.OVERLAY_LAYER + _open.size()
		_open.append(self)
		_closing = false
		_up_frame = Engine.get_process_frames()
		result = Result.DISMISSED
		visible = true
		_root.visible = true
		_root.mouse_filter = Control.MOUSE_FILTER_STOP
		_scrim.visible = dim and not anchored()
		# Over the frame while it shows (FocusGuard.OVER): Tab in one of its
		# fields goes on to its next control, and Tab with nothing focused
		# goes into it, never to the panels behind it (stepsbar, 12-07: Tab
		# in Page setup's first field gave the keys back to the model behind
		# it). Only while shown: a dialog made and not yet opened is not over
		# anything (a11y_keys: F6 went into one).
		_root.add_to_group(&"over_the_frame")
		_root.theme = _theme()
		# Kept hidden since the window was last resized or rescaled, its
		# ground and frame kept the size they had (a hidden layer's controls
		# follow nothing): made the window's again, then laid out and placed
		# for it before its first frame. Account, made as the app starts,
		# stood 2,200 units down a 870-unit window, the Library 360 low.
		_lay_out()
		_refit()
		# And again once its body is laid out at its width: words that wrap
		# were a letter a line while hidden, and the frame stayed that tall.
		_refit_soon()
		_trap_focus.call_deferred()
		_for_a_finger.call_deferred()
		_animate(true)
		_begin_grace()
	else:
		layer = BwTheme.OVERLAY_LAYER + _open.size()
		_asking = true
		_host.get_viewport().add_child(self)
	var said: Result = await answered
	return said


## Whether it is up: asked and not yet closing.
func is_shown() -> bool:
	return is_inside_tree() and visible and not _closing


## The title row's words, while it shows as well as before.
func set_title(words: String) -> void:
	title = words
	if is_node_ready():
		_title.text = words
		_panel.accessibility_name = words


## The column under the words, for fields and anything else the dialog
## asks for: before [method ask] as well as after.
func body() -> VBoxContainer:
	return _body if _body != null else get_node(^"%Body") as VBoxContainer


## The primary button, to disable while a field is not filled in, say.
func primary_button() -> Button:
	return _primary if _primary != null else get_node(^"%Primary") as Button


## The secondary button (Cancel, as a rule).
func secondary_button() -> Button:
	return _secondary if _secondary != null else get_node(^"%Secondary") as Button


## The third answer's button ([member extra_text]).
func extra_button() -> Button:
	return _extra if _extra != null else get_node(^"%Extra") as Button


## Its title and words changed while it is up: a question whose state moves
## on as it waits (an update's "Keeping this tab's model first…").
func reword(title_words: String, message_words: String) -> void:
	title = title_words
	message = message_words
	if not is_node_ready():
		return
	_title.text = title
	_panel.accessibility_name = title
	_panel.accessibility_description = message
	_message.text = message
	_message.visible = not message.is_empty()


## Its × in the title row: what a check presses to close it as a person would.
func close_button() -> Button:
	return _close if _close != null else get_node(^"%Close") as Button


## The one close control, for a panel or a bar that is not a dialog (the
## tool column's panels, the find and finish bars, the render queue, the
## print and mould editors): the × at the right of its title row, in the
## IconButton role, named "Close" to a screen reader, [param tip] saying
## where it goes back to (docs/APP_DESIGN_SYSTEM.md, Closing). Each drew a
## Close in words of its own at its top right, beside dialogs whose close
## is the × (uxaudit, 12-07). Its picture is the theme's where it stands,
## drawn again as light and dark turn.
static func close_control(on_press: Callable, tip: String = "Close") -> Button:
	var made := Button.new()
	made.theme_type_variation = &"IconButton"
	made.accessibility_name = "Close"
	made.tooltip_text = tip
	made.focus_mode = Control.FOCUS_NONE
	made.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.theme_changed.connect(func() -> void:
		made.icon = made.get_theme_icon(&"close", &"BwIcons"))
	made.pressed.connect(on_press)
	return made


## A panel's own answers, as the one foot every dialog has (the question's
## own Buttons row): [param acts] together at the right in the order given,
## the secondary first and the one primary last, and [param lead] (a choice
## the answers act on: Render's what to make) alone at the left. A BoxContainer,
## so a phone's sheet can stand it upright ([member BoxContainer.vertical]).
## Hand it to [method hold_foot], or BwPanel does for a panel with a
## dialog_foot(), and it stays under the body as that scrolls.
static func foot(acts: Array, lead: Control = null) -> BoxContainer:
	var row := BoxContainer.new()
	row.name = "Foot"
	row.theme_type_variation = &"ButtonRow"
	if lead != null:
		lead.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lead)
	var answers := HBoxContainer.new()
	answers.name = "Answers"
	answers.theme_type_variation = &"ButtonRow"
	answers.alignment = BoxContainer.ALIGNMENT_END
	answers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Its buttons as tall as a button, whatever stands beside them.
	answers.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(answers)
	for act: Variant in acts:
		answers.add_child(act as Control)
	return row


## [param control] as its foot: under the body (and whatever scrolls in it),
## over the question's own answers, never scrolled away. Taken from where it
## was (a panel moved between a dialog and a sheet takes its foot along).
func hold_foot(control: Control) -> void:
	if control == null:
		return
	if control.get_parent() != null:
		control.get_parent().remove_child(control)
	var column: Node = (get_node(^"%Body") as Control).get_parent()
	column.add_child(control)
	column.move_child(control, (get_node(^"%Buttons") as Control).get_index())
	_held_foot = control


## Stand under [param control] while it is up, as [member anchor] puts it
## (no dim, a click beside it puts it away), or centred over the dim again
## with null: a task whose result is looked at beside it once it is done
## (Brickify, its build framed in plain view).
func stand_under(control: Control) -> void:
	anchor = control
	if not is_node_ready() or not is_shown():
		return
	_scrim.visible = dim and not anchored()
	_refit()


## The foot [method hold_foot] gave it, or null.
func held_foot() -> Control:
	return _held_foot if is_instance_valid(_held_foot) else null


var _held_foot: Control = null


## [param control] laid over the dialog, in its layer: the next step a panel
## opens over itself (the minifigure builder's mould and print editors,
## Make a part's part from a 3D file), never a second dialog. It keeps
## to the dialog's room, goes and comes with it, and is carried into the
## sheet or the dialog the panel moves to (BwPanel).
func cover(control: Control) -> void:
	if control.get_parent() != null:
		control.get_parent().remove_child(control)
	(get_node(^"%Root") as Control).add_child(control)
	if not _covers.has(control):
		_covers.append(control)


## What [method cover] laid over it.
func covers() -> Array[Control]:
	return _covers.filter(func(control: Control) -> bool: return is_instance_valid(control))


var _covers: Array[Control] = []


## The height of everything but its body: the title row, the room between,
## its face's margins. A panel's body that wants [code]n[/code] units asks
## for a dialog n + this tall.
func chrome_height() -> float:
	var face: StyleBox = _panel.get_theme_stylebox(&"panel")
	var row: Control = _title.get_parent() as Control
	var gap: int = (_body.get_parent() as Control).get_theme_constant(&"separation")
	var rows: float = row.get_combined_minimum_size().y + gap
	if _grip_height() > 0.0:
		rows += _grip_height() + gap
	if held_foot() != null and held_foot().visible:
		rows += held_foot().get_combined_minimum_size().y + gap
	return (face.get_minimum_size().y if face != null else 0.0) + rows


## A sheet's handle row above its title (none on a dialog).
func _grip_height() -> float:
	return 0.0


## Close it with [param answer], as a press of that button would; DISMISSED
## once the model it was asked over is no longer open ([member asked_over]).
func close(answer: Result) -> void:
	if _closing:
		return
	if answer != Result.DISMISSED and asked_over != null and not asked_over.admitted():
		answer = Result.DISMISSED
	_closing = true
	result = answer
	_open.erase(self)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	answered.emit(answer)
	if is_instance_valid(_focus_before) and _focus_before.is_inside_tree() and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus(true)
	_animate(false)


## Drawn at the surfaces' scale as it enters the window, before what it
## holds enters with it ([method refit] sizes the rest at _ready): what a
## row measures as it comes in (LaidOut.offered, LaidOut.hold_a_word) is
## then the window in this layer's units. Read at the layer's first scale
## of 1, the timeline's More, opened again at 150% after 100%, kept a German
## button 252 units wide in a phone's sheet of 228, and the sheet stood past
## both of the window's sides (stepsheet).
func _enter_tree() -> void:
	var k: float = BwTheme.surface_scale_now()
	scale = Vector2(k, k)


func _ready() -> void:
	_up_frame = Engine.get_process_frames()
	_root.theme = _theme()
	_scrim.visible = dim and not anchored()
	_title.text = title
	_panel.accessibility_name = title
	_panel.accessibility_description = message
	_message.text = message
	_message.visible = not message.is_empty()
	_primary.text = primary_text
	_primary.visible = not primary_text.is_empty()
	_primary.theme_type_variation = &"DangerButton" if danger else &"PrimaryButton"
	_secondary.text = secondary_text
	_secondary.visible = not secondary_text.is_empty()
	_extra.text = extra_text
	_extra.visible = not extra_text.is_empty()
	_extra.theme_type_variation = &"DangerButton" if extra_danger else &"SecondaryButton"
	# The answers stand together at the right, Cancel beside the primary; a
	# third alone at the far left (a sheet stacks them: primary, third, Cancel).
	if _extra.visible:
		_place_extra()
	# A panel's answers are its body's own: no empty row at its foot.
	_buttons.visible = _primary.visible or _secondary.visible or _extra.visible
	_close.icon = _close.get_theme_icon(&"close", &"BwIcons")
	# For a finger the × is a fingertip square: the touch theme pads its
	# height to 44, and it stood 30 wide (dialogs_flow at 390).
	if BwTheme.touch or BwTheme.surface_touch:
		_close.custom_minimum_size = Vector2.ONE * BwTokens.CONTROL_TOUCH
	_primary.pressed.connect(close.bind(Result.PRIMARY))
	_secondary.pressed.connect(close.bind(Result.SECONDARY))
	_extra.pressed.connect(close.bind(Result.EXTRA))
	_close.pressed.connect(close.bind(Result.DISMISSED))
	_root.gui_input.connect(_on_outside)
	add_to_group(BwTheme.FOLLOWS)
	refit()
	get_viewport().size_changed.connect(refit)
	# Above the on-screen keyboard while a field in it is typed in: the
	# app's TouchSizing (found by its group, so the component needs none of
	# the app) says how much of the window the keyboard covers. Under it, a
	# name typed into Save on a phone went on out of sight (phonewalk2).
	# Hooked before a kept panel's return: its fields are typed in too.
	var sizing: Node = get_tree().get_first_node_in_group(&"touch_sizing")
	if sizing != null and sizing.has_signal(&"keyboard_moved"):
		sizing.connect(&"keyboard_moved", _above_keyboard.bind(sizing))
	if kept and not _asking:
		# Made by [method panel]: in the window, hidden, until asked; never
		# in the list of those up, or no other dialog's Escape would work.
		_closing = true
		_hide_kept()
		return
	_open.append(self)
	# Over the frame while it shows (FocusGuard.OVER; ask() says why).
	_root.add_to_group(&"over_the_frame")
	_trap_focus.call_deferred()
	_for_a_finger.call_deferred()
	_animate(true)
	_begin_grace()
	if sizing != null and sizing.has_signal(&"keyboard_moved"):
		_above_keyboard.call_deferred(sizing)


## Shown now: an unasked one lets a press beside it go to what is under it
## for its first moment ([member unasked]). Its ground takes no press then,
## so the pointer's hover stays with the control under it too: a button
## counts a press only while it is hovered, and one taken from the ground at
## the press would have been heard and done nothing.
func _begin_grace() -> void:
	_shown_ms = Time.get_ticks_msec()
	_grace_n += 1
	if not unasked:
		return
	_letting_through = true
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().create_timer(UNASKED_GRACE_MS / 1000.0, true, false, true).timeout.connect(
		_end_grace.bind(_grace_n))


## Its first moment over: it holds the window again, once no press that went
## through is still down (a drag begun on the model goes on to its end).
func _end_grace(showing: int) -> void:
	while is_inside_tree() and showing == _grace_n and not _closing \
			and Input.get_mouse_button_mask() != 0:
		await get_tree().process_frame
	if not is_inside_tree() or showing != _grace_n or not _letting_through:
		return
	_letting_through = false
	if not _closing:
		_root.mouse_filter = Control.MOUSE_FILTER_STOP


## Whether a press beside it goes to what is under it now: an unasked one,
## in its first moment ([member unasked]).
func lets_presses_through() -> bool:
	return _letting_through and not _closing


## When it showed, in Time.get_ticks_msec's clock (0 before).
func shown_ms() -> int:
	return _shown_ms


## The row with a third answer: it at the far left, then the room, then
## the secondary and the primary.
func _place_extra() -> void:
	_buttons.move_child(_extra, 0)
	_buttons.move_child(_secondary, -1)
	_buttons.move_child(_primary, -1)


## Laid out in the room above the keyboard ([param sizing]'s keyboard_over:
## 0 while it is down or typed in elsewhere): a dialog centred there, a
## sheet standing on it. Where that room is shorter than the dialog (a
## phone on its side, its keyboard half the screen), the words over the
## fields go, then the fields' labels, so the title, the field typed in and
## the answers stay in sight; all back once the keyboard goes.
func _above_keyboard(sizing: Node) -> void:
	if not is_instance_valid(sizing) or _closing:
		return
	var under: float = float(sizing.call(&"keyboard_over", self)) / maxf(BwTheme.surface_scale, 0.01)
	_frame.offset_bottom = _frame.offset_top - under
	# Its height fitted to the room the keyboard leaves, what scrolls in it
	# scrolling there: lifted whole, Share stood taller than that room, its
	# title and Close above the window and Publish under the keys
	# (dialogs_430, dialogs_1024).
	if not is_equal_approx(_under, maxf(under, 0.0)):
		_under = maxf(under, 0.0)
		_fit_height(room_size())
		_show_typed.call_deferred()
	if under <= 0.0:
		for put_away: Control in _squeezed:
			if is_instance_valid(put_away):
				put_away.visible = true
		_squeezed.clear()
		for content: Node in _squeezers:
			if is_instance_valid(content):
				content.call(&"squeeze_for_keyboard", false)
		_squeezers.clear()
		_fills_for_keyboard = false
		return
	# Measured once as the keyboard comes; kept so while it stays up.
	if not _squeezed.is_empty():
		return
	var room: float = room_size().y - under - 16.0
	var tall: float = _panel.get_combined_minimum_size().y
	if tall <= room:
		return
	if _message.visible:
		_message.visible = false
		_squeezed.append(_message)
		tall -= _message.size.y + float(_body.get_theme_constant(&"separation"))
	if tall <= room:
		return
	var walk: Array[Node] = [_body]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		walk.append_array(node.get_children())
		var label := node as Label
		if label != null and label.visible and label.theme_type_variation == &"FieldLabel":
			label.visible = false
			_squeezed.append(label)
	# Still taller than what the keyboard leaves: what the dialog holds puts
	# away what it can spare while a field is typed in (squeeze_for_keyboard),
	# as Share does its picture; its answers then stand above the keyboard
	# (dialogs_430: Publish and Done under it).
	tall = _panel.get_combined_minimum_size().y
	if tall <= room:
		return
	var holders: Array[Node] = [_body]
	while not holders.is_empty():
		var held: Node = holders.pop_back()
		if held.has_method(&"squeeze_for_keyboard"):
			# True from one whose list gave up the height it hugs its rows
			# by (the Parts list): the dialog fills the room, the list
			# taking what the rest leaves it (_fit_height).
			if held.call(&"squeeze_for_keyboard", true) == true:
				_fills_for_keyboard = true
			_squeezers.append(held)
			continue
		holders.append_array(held.get_children())
	if _fills_for_keyboard:
		_fit_height(room_size())


## Laid out for a finger, what the touch theme cannot carry, by the app's
## TouchSizing (found by its group, as for the keyboard): a drag anywhere
## over what scrolls in it scrolls it, and every link is a fingertip tall.
## A finger stopped on Share's first checkbox on a phone, its question box
## below the fold out of reach (sharesimple at webkit_390); About's, Share's
## and Account's links were words 15 units tall (dialogs at 430 and 1024).
func _for_a_finger() -> void:
	if _panel == null or not (BwTheme.touch or BwTheme.surface_touch):
		return
	var sizing: Node = get_tree().get_first_node_in_group(&"touch_sizing")
	if sizing != null and sizing.has_method(&"for_a_finger"):
		sizing.call(&"for_a_finger", _panel)


## The field typed in brought into sight in whatever scrolls round it, once
## the panel is laid out in the room the keyboard leaves: measured at once,
## the list was as tall as before the keyboard came.
func _show_typed() -> void:
	await get_tree().process_frame
	if _closing or _panel == null:
		return
	var field: Control = get_viewport().gui_get_focus_owner()
	if field == null or not _panel.is_ancestor_of(field):
		return
	var up: Node = field.get_parent()
	while up != null and up != _panel:
		if up is ScrollContainer:
			(up as ScrollContainer).ensure_control_visible(field)
		up = up.get_parent()


## The window's room in the surface's own units: its points where the app
## draws the floating surfaces larger (BwTheme.surface_scale).
func room_size() -> Vector2:
	return get_viewport().get_visible_rect().size / maxf(BwTheme.surface_scale, 0.01)


## The window came or changed: the layer drawn at the surfaces' scale, its
## root the window's room in those units (a layer's scale does not reach a
## control's anchors, so the root is sized here, not anchored), then laid
## out. Public for the app, which calls it when BwTheme.surface_scale moves.
func refit() -> void:
	var k: float = BwTheme.surface_scale_now()
	scale = Vector2(k, k)
	_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_root.position = Vector2.ZERO
	_root.size = room_size()
	_lay_out()


## Light or dark changed for every surface (BwTheme.set_dark).
func retheme() -> void:
	_root.theme = _theme()


## The theme of the moment: a desk's, a finger's where the app is laid out
## for one (BwTheme.surface_theme; a sheet's is always a finger's).
func _theme() -> Theme:
	return BwTheme.surface_theme()


## Its width for the window it is in, and a panel's height.
func _lay_out() -> void:
	var room: Vector2 = room_size()
	_panel.custom_minimum_size.x = minf(width, room.x - 32.0)
	if anchored():
		# Its height out of the room under its control, not the window's.
		room.y -= _anchor_rect().end.y + BwPopover.GAP + BwPopover.EDGE - 32.0
	_fit_height(room)
	_place_under_anchor()


## Whether it stands under [member anchor] now: the control shown, and the
## window not a phone's (a sheet comes from the foot whatever).
func anchored() -> bool:
	return anchor != null and is_instance_valid(anchor) and anchor.is_visible_in_tree() \
		and not (self is BwSheet)


## [member anchor]'s rect in this layer's units (the app's HUD and this
## layer may be drawn at other scales).
func _anchor_rect() -> Rect2:
	var k: float = maxf(BwTheme.surface_scale_now(), 0.01)
	var screen: Transform2D = anchor.get_global_transform_with_canvas()
	return Rect2(screen.origin / k, anchor.size * screen.get_scale() / k)


## Under its control, its right edge at the control's (the account at the
## bar's right end), inside the window by BwPopover.EDGE: the frame made the
## panel's size there, so the frame's centring puts the panel just there.
func _place_under_anchor() -> void:
	if not anchored() or _frame == null:
		_rest_y = 0.0
		return
	var at: Rect2 = _anchor_rect()
	var room: Vector2 = room_size()
	var want: Vector2 = _panel.get_combined_minimum_size()
	var x: float = clampf(at.end.x - want.x, BwPopover.EDGE,
		maxf(room.x - want.x - BwPopover.EDGE, BwPopover.EDGE))
	_frame.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_frame.size = want
	_rest_y = at.end.y + BwPopover.GAP
	_frame.position = Vector2(x, _rest_y)


## Its ground and frame the window's size again (refit), the frame no
## taller than what it holds, and the face placed in it: a frame kept
## hidden stays as tall as it once grew (Account stood 2,200 units down).
func _refit() -> void:
	refit()
	_frame.reset_size()
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_place_under_anchor()
	(_frame as Container).queue_sort()


func _refit_soon() -> void:
	for _n: int in 2:
		await get_tree().process_frame
		if not is_shown():
			return
		_refit()
	# The field given the keys as it opened, back in sight in whatever scrolls
	# round it once that has its real height: focused while the scroll was
	# still a line tall, its follow_focus scrolled the field's row up out of
	# sight, and Make a part opened on a blue underline under its preview
	# where "Start from a part" was (uxaudit4 #5, read as a tab strip).
	_show_typed()


## A panel's content wants another height while it is up: fitted again at
## the next frame, once however many things changed in this one.
var _refit_owed: bool = false


func _content_grew() -> void:
	if _refit_owed or not is_shown():
		return
	_refit_owed = true
	await get_tree().process_frame
	_refit_owed = false
	if is_shown():
		# Where its top rests now, as drawn, before the fit: the frame (a
		# CenterContainer) floors where it centres, so a panel of a fractional
		# height sat half a unit off the formula's centre, and kept there its
		# rows moved by that half (picklist, after uxfixJ's parts table).
		var room: float = (_frame.get_parent() as Control).size.y
		var top: float = _frame.position.y + _panel.position.y
		_refit()
		_keep_top(top, room)


## A panel up for a moment whose content grows or shrinks keeps its top where
## the person saw it, growing down, as far as the window lets it. Centred
## again, the title and every row in it moved by half the change: the parts
## list's rows jumped 25 units up when its note about the lots left off came
## at its foot (picklist_probe, redprobes3). Not as it opens (its first fits),
## nor under its control, nor a sheet, nor over a phone's keyboard: those
## place it their own way.
func _keep_top(top: float, room: float) -> void:
	if anchored() or self is BwSheet or _under > 0.0 or room <= 0.0 \
			or Engine.get_process_frames() - _up_frame < KEEP_TOP_AFTER_FRAMES:
		return
	var tall: float = _panel.get_combined_minimum_size().y
	# Past the window's foot from where it stands: its scrolled body gives up
	# the difference, and scrolls, rather than the whole moving up (the parts
	# list at 1280 x 720 moved 5 when its note came, at the foot's limit).
	var over: float = top + tall - (room - KEEP_TOP_FOOT)
	if over > 0.0 and _scroll != null and _scroll.custom_minimum_size.y > 0.0:
		var given: float = minf(over, _scroll.custom_minimum_size.y)
		_scroll.custom_minimum_size.y -= given
		tall -= given
	# The frame centres what it holds between its top and the window's foot,
	# flooring its offset: its top set so the panel's top falls at [param at]
	# to the unit, whatever fraction the panel's height has.
	var slack: float = floorf(room - tall)
	var at: float = clampf(roundf(top), 0.0, maxf(slack, 0.0))
	_frame.offset_top = 2.0 * at - slack


## The frames a dialog is up before a change of its content keeps its top:
## its first fits (_refit_soon's two) place it.
const KEEP_TOP_AFTER_FRAMES := 4
## The room a kept-top panel leaves under its foot: half the 32 a panel's
## height leaves the window (_fit_height).
const KEEP_TOP_FOOT := 16.0


## A panel's height: [member height] where the window has it, its body
## taking what the title row leaves (a sheet overrides this).
func _fit_height(room: Vector2) -> void:
	room.y -= _under
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL if height > 0.0 else Control.SIZE_FILL
	_panel.custom_minimum_size.y = minf(height, room.y - 32.0) if height > 0.0 else 0.0
	# A panel's scrolled body as tall as its content wants, up to what the
	# window leaves beside the title row and the answers: never taller.
	if _scroll != null and _scroll.get_child_count() > 0:
		var inner: Control = _scroll.get_child(0) as Control
		var chrome: float = _panel.get_combined_minimum_size().y - _scroll.custom_minimum_size.y
		var most: float = maxf(room.y - 32.0 - chrome, 0.0)
		var natural: float = inner.get_combined_minimum_size().y if inner != null else 0.0
		_scroll.custom_minimum_size.y = minf(natural, most) if height <= 0.0 else 0.0
		if height > 0.0:
			_panel.custom_minimum_size.y = minf(height, room.y - 32.0)
	# A panel that hugs what it holds, whose list gave up its height for the
	# keyboard (squeeze_for_keyboard): as tall as the room above the keys,
	# the list taking what the rest leaves it, so what a find finds shows
	# under its field. Laid out again for the window once the keyboard goes.
	if _fills_for_keyboard and _under > 0.0 and height <= 0.0:
		_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_panel.custom_minimum_size.y = maxf(room.y - 32.0, 0.0)


## The first field, else the primary button, takes the keys; Tab and
## Shift+Tab go round the dialog's own controls and no further.
func _trap_focus() -> void:
	var stops: Array[Control] = []
	_focusable(_panel, stops)
	if stops.is_empty():
		return
	var first: Control = stops[0]
	var last: Control = stops[stops.size() - 1]
	last.focus_next = last.get_path_to(first)
	first.focus_previous = first.get_path_to(last)
	# The keys go into it only while it is the panel on top: opened under the
	# sign-in screen (its own layer, over every dialog), it took them from the
	# screen, and Tab and F6 walked the first visit's Welcome under the door
	# an invite link had put up (reds8, uxfixN).
	if not _on_top():
		return
	var field: Control = null
	for stop: Control in stops:
		if (stop is LineEdit or stop is TextEdit) and field == null:
			field = stop
	# Return in a one-line field answers as the primary button would, once:
	# the dialog is closing after the first. Every field, shown now or later:
	# Pattern's grid, Round and hose fields come out as a kind is chosen, and
	# Return in them did nothing since Pattern became a BwDialog (reds19).
	var lines: Array[LineEdit] = []
	_one_line_fields(_panel, lines)
	for line: LineEdit in lines:
		if not line.text_submitted.is_connected(_submitted):
			line.text_submitted.connect(_submitted)
	_typed_in = field != null
	# Unasked, it leaves the keys with a field being typed in as it came: the
	# Return or space typed next was the field's, and it reloaded a page or
	# answered a question nobody had read. Tab, or a press, goes into it.
	if unasked and _typing_elsewhere():
		return
	if field != null:
		field.grab_focus()
	elif danger and _secondary.visible:
		# What cannot be taken back is never what Return does first.
		_secondary.grab_focus(true)
	elif _primary.visible:
		_primary.grab_focus(true)


## Whether it is the panel drawn on top of all that lies over the frame
## (FocusGuard.top_over): nothing on a higher layer, the sign-in screen's,
## shows over it.
func _on_top() -> bool:
	if not is_inside_tree():
		return false
	var top: Control = FocusGuard.top_over(get_tree())
	return top == null or top == _root or is_ancestor_of(top)


## Whether a field outside it has the keys, being typed in, as it opened.
func _typing_elsewhere() -> bool:
	var had: Control = _focus_before
	if not is_instance_valid(had) or is_ancestor_of(had) or not had.is_visible_in_tree() or not had.has_focus():
		return false
	return (had is LineEdit and (had as LineEdit).editable) or (had is TextEdit and (had as TextEdit).editable)


func _submitted(_text: String) -> void:
	if _primary.visible and not _primary.disabled:
		close(Result.PRIMARY)


## Every one-line field under [param node], hidden ones too (a number box's
## own field among them).
static func _one_line_fields(node: Node, into: Array[LineEdit]) -> void:
	for child: Node in node.get_children():
		if child is SpinBox:
			into.append((child as SpinBox).get_line_edit())
		elif child is LineEdit:
			into.append(child as LineEdit)
		else:
			_one_line_fields(child, into)


static func _focusable(node: Node, into: Array[Control]) -> void:
	for child: Node in node.get_children():
		var control := child as Control
		if control == null or not control.visible:
			continue
		if control is SpinBox:
			into.append((control as SpinBox).get_line_edit())
			continue
		if control.focus_mode == Control.FOCUS_ALL and not (control is BaseButton and (control as BaseButton).disabled):
			into.append(control)
		_focusable(control, into)


func _exit_tree() -> void:
	_open.erase(self)


func _on_outside(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	# A danger answer of either kind keeps it: "Don't save" beside Save is
	# as final as a red primary (the stock dialogs ignored a click beside).
	# The press where the root (at the layer's origin) has it: the panel's
	# rect is in the layer's units, which a phone draws larger.
	if _panel.get_global_rect().has_point(press.position):
		return
	# Unasked, a press in its first moment never closes it, whatever it lets
	# through: it was aimed at the app as the question came.
	if unasked and Time.get_ticks_msec() - _shown_ms < UNASKED_GRACE_MS:
		return
	# Anchored (a menu off the bar, as the bell's list): a click beside it
	# always puts it away; what was typed in it is kept with it.
	if anchored() or (close_on_outside and not danger and not extra_danger and not _typed_in):
		close(Result.DISMISSED)


## Escape answers DISMISSED. Only the newest dialog hears it.
## Not in its first frames: the Escape that put a menu away, read again
## the frame the question that menu opened came up, closed the question
## before it was seen (the stock dialogs waited two frames, m164).
func _input(event: InputEvent) -> void:
	if _closing or _open.is_empty() or _open.back() != self:
		return
	# Escape is the panel's on top: under the sign-in screen it put this
	# dialog away unseen.
	if event.is_action_pressed(&"ui_cancel", false, true) and _on_top():
		# A search in it with words in it that Escape empties takes this one
		# (FocusGuard); the next, the search empty, puts the dialog away.
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null and is_ancestor_of(focused) and FocusGuard.clears_on_escape(focused):
			return
		get_viewport().set_input_as_handled()
		if Engine.get_process_frames() - _up_frame >= ESCAPE_AFTER_FRAMES:
			close(Result.DISMISSED)


## Nothing behind it takes a key the dialog's controls did not, unless it
## stands aside under its control ([method holds_keys]).
func _shortcut_input(event: InputEvent) -> void:
	if not _closing and event is InputEventKey and holds_keys():
		get_viewport().set_input_as_handled()


## Whether a key its controls did not take stops here. Not for one standing
## aside under its control ([method anchored]): a menu off the bar with no
## dim, as the bell's list beside it (BwPopover), which keeps no key from
## the app. Brickify's panel stands so once its build is down, the build in
## plain view beside it, and held every key: the person's Ctrl+Z, and C to
## paint, did nothing and nothing said why until Done was pressed
## (livereds, undokeep B1 red since b8596b238).
func holds_keys() -> bool:
	return not anchored()


func _unhandled_input(event: InputEvent) -> void:
	# An unasked one's first moment: a press beside it, and the pointer's
	# moves while it is down, are the app's (the model's, under it).
	if lets_presses_through() and (event is InputEventMouse or event is InputEventGesture):
		return
	if event is InputEventKey and not holds_keys():
		return
	if not _closing and (event is InputEventKey or event is InputEventMouse or event is InputEventGesture):
		get_viewport().set_input_as_handled()


## In: the dim fades in and the panel rises into place; out: both fade and
## it is freed. The first step is taken at once, so the first frame drawn
## after ask() already shows it.
func _animate(opening: bool) -> void:
	if _tween != null:
		_tween.kill()
	var seconds: float = BwTheme.duration("open" if opening else "close")
	var rise: float = _rise()
	if opening:
		_scrim.modulate.a = 0.0
		_frame.modulate.a = 0.0
		_frame.position.y = _rest_y + rise
	_tween = BwTheme.tween(self)
	BwTheme.eased(_tween, _scrim, ^"modulate:a", 1.0 if opening else 0.0, seconds)
	if opening or not kept:
		BwTheme.eased(_tween, _frame, ^"modulate:a", 1.0 if opening else 0.0, seconds)
		BwTheme.eased(_tween, _frame, ^"position:y", _rest_y if opening else _rest_y + rise * 0.5,
			seconds)
	else:
		# A kept panel's body is hidden the moment it closes (what is shown
		# is what is open, to the app and its checks): its face goes with
		# it, and only the dim lifts.
		_frame.modulate.a = 0.0
	if not opening:
		_tween.chain().tween_callback(_put_away)
	_tween.custom_step(1.0 / 60.0 if seconds > 0.0 else 1.0)


## Gone once closed: freed, or a kept panel hidden until asked again.
func _put_away() -> void:
	if not kept:
		queue_free()
		return
	_hide_kept()
	_frame.position.y = _rest_y


## A kept panel out of sight, its controls with it: the layer hidden, and its
## root too, so every control in it says it is not shown, whoever asks (the
## page's map, Main._tell_page; the touch audit; a check walking the tree). A
## hidden layer alone left its controls "shown": Account's and Settings' ×
## were counted on a phone as 16 units square and off the screen while
## nothing was open (phone, tablet, devicewalk; launchfix).
func _hide_kept() -> void:
	visible = false
	_root.visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.remove_from_group(&"over_the_frame")


## How far it rises as it opens: a sheet overrides this.
func _rise() -> float:
	# Anchored: it drops 4 from its control, as a popover does.
	return -4.0 if anchored() else BwTokens.RISE
