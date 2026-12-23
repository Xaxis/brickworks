## The model's timeline: the whole build, from an empty baseplate to the
## finished model and back, brick by brick, to scrub through or play.
##
## It was a booklet stepper — Back, Play, Next and a slider over the
## steps, forward only, behind the B key — and the owner asked for what
## every CAD and animation tool has: a timeline to drag along and to play
## either way, "the entire history of the build from start to finish and
## back to start". So the slider is over bricks, not steps; it plays
## forwards and backwards at four speeds; and it shows either order the
## model has:
##
##   Build order   how you would put it together on a table — the order
##                 the printable booklet uses, bottom up, each brick on
##                 something already there (Instructions.plan)
##   As made       the order the bricks still standing were placed: by
##                 hand, the order you placed them; by Claude, the order it
##                 thought of them, base first and detail last
##   History       every change since the baseplate was last cleared,
##                 removals included: a design's first draft going up and
##                 being replaced, a wall taken down and built again. What
##                 is no longer there is put back for the timeline to show
##                 (BrickWorld.history) and taken away again after
##   Author's steps  the steps the model's author gave it, in Studio, LDCad
##                 or here (AuthorSteps): the order a model that has them
##                 opens in. Its own row of buttons changes them — a step
##                 earlier or later, merged with the next, taken out — and
##                 Edit's Move to previous/next step and New step from
##                 selection put the selected parts in another
##
## Under the slider, a row of the steps themselves, one cell a step: the
## step showing lit, the steps the selection is in marked in the selection's
## yellow. The selection dragged from its mark onto any other step goes
## there in one drag, as in Studio's step list, and a click on a step shows
## it (steps3). Edit's Move to step… does the same with the number typed.
##
## Shown only while it is on, because it is a mode: while it is up the
## model on screen is not the whole model, and something has to say so
## plainly or the missing bricks read as a bug.
##
## The parts for the current step are named rather than only counted. A
## step that says "3 pieces" tells you nothing you cannot see; one that
## says "2 × Brick 2 x 4" is the line a real booklet prints beside the
## picture, and it is what lets someone follow along with bricks in front
## of them.
##
## A person following steps (follower, APP_UX12 #3) — a set from the
## library or its Build it, a copy of someone's model, a shared link — sees
## a follower's bar at a desk or a tablet: Back, the step ("Step 5 of 11",
## pressed: every step, to jump to one), Next, the step's parts as pictures,
## Edit steps and Done, over the row of steps. Build it at 1280 put the
## author's nineteen controls and the booklet's rows under a follower's view
## (appwalk P3, appwalk2 P4), and at 820 they took a third of the screen.
## Edit steps brings back the whole bar as an author has it, one press, and
## is kept for the next time; the person's own model opens with it on, as
## the bar always was. In a shared link's viewer, which changes nothing, it
## is More. A phone's bar is its own five (ux15).
class_name StepsBar
extends PanelContainer

## How long the whole build takes to play at 1x, in seconds, kept within
## these whatever its size: a six-brick model is not over before the eye
## finds it, and a four-thousand-brick one does not take a quarter hour.
const SHORTEST := 6.0
const LONGEST := 40.0
const PER_BRICK := 0.04
const SPEEDS: Array[float] = [0.5, 1.0, 2.0, 4.0]

var _slider: HSlider
var _caption: Label
var _pieces: Label
## What the step adds in words ("8 × Brick 1 x 2, ..."), all _pieces says
## where no pictures show the parts; where they do, the pictures' tip and
## accessible name, and the line says only _pieces_aside. A follower's bar
## said each part twice, a picture with its count and then its words.
var _pieces_said: String = ""
## What the line says beside the parts' pictures: what they cannot show (the
## step's name, "then put it on", "(hold this one in place)"), or the words
## whole where they are not a step's parts.
var _pieces_aside: String = ""
var _play: Button
var _reverse: Button
var _speed: Button
var _order_button: Button
var _steps: Array[Instructions.Step] = []
var _library: PartLibrary
var _world: BrickWorld
var _scenery: Dictionary = {}
## Every brick, in the order being shown.
var _order: Array[int] = []
## [member _order] as reveal_upto hands it out, and its key.
var _order_packed := PackedInt64Array()
var _order_key: int = 0
var _reshowing: bool = false
## For the build order: where each step ends, as a count of bricks.
var _step_ends: Array[int] = []
## Bricks on screen, from 0 (an empty baseplate) to all of them.
var _shown: int = 0
## +1 playing forward, -1 backward, 0 stopped.
var _playing: int = 0
## Fractional bricks owed by the clock, so a slow speed still moves.
var _owed: float = 0.0
var _speed_at: int = 1
## 0 the build order, 1 as made, 2 the history, 3 the author's steps.
var _mode: int = 0
const MODES: Array[String] = ["Build order", "As made", "History", "Author's steps"]
const AUTHORS := 3
## The model has steps its author gave it, so the fourth order is offered.
var _authored: bool = false
## The row of step edits, shown in the author's steps (_line).
var _edits: Container
## The slider's least width, beside the step's words: narrower, the words
## go under it rather than the slider to a sliver.
const SLIDER_LEAST := 120.0
## Go to a step's chips on a long model come this many at a time.
const GO_RUN := 50
## The room between its chips, in the sheet's points.
const GO_GAP := 6
## The most of a step's name its words say, on one line beside the slider
## (stepnames): a longer one is cut with an ellipsis, and Name… shows it whole.
const NAME_SHOWN := 40
## How the booklet prints the step showing (BookletLooks): its own row
## (_line).
var _looks: Container
var _look_said: Label
var _look_toggles: Dictionary = {}
var _per_page: Button
## Whether the steps may be changed here: not for a model shared by link
## and opened to look at.
var editable: bool = true
## History: the changes, each [add or remove, key], or ["clear", ""].
var _events: Array = []
## History: which brick in the world shows a key — the brick itself while
## it stands, or one put back for the timeline when it does not.
var _drawn_as: Dictionary = {}
var _ghosts: Array[int] = []
var _ghost_set: Dictionary = {}

## Which bricks should be on screen. Empty means the whole model.
signal reveal(brick_ids: Dictionary)
## In the orders that are a list of the bricks (the build order, as made,
## the author's steps): the first [param count] of [param order] on screen
## and the rest of it not, everything else as it is; [param key] is new
## each time the order is worked out (Main shows it by
## BrickWorld.reveal_upto, a count a batch). [signal reveal] says the
## history's and the end's.
signal reveal_upto(order: PackedInt64Array, count: int, key: int)
## Someone wants the booklet as a file. The bar does not write it: the
## pictures come from the main viewport, which the bar is sitting on.
signal export_wanted()
## A step edit pressed on the bar: "earlier", "later", "merge", "delete" or
## "new" (Shell.edit_steps does it, on the step showing).
signal edit_wanted(op: String)
## A Booklet page command for the step showing: "turn_left", "zoom_in",
## "new_page" ... (Shell.edit_look does it).
signal look_wanted(op: String)
signal closed
## Stepped forward onto the last step from the step before it (step_forward).
signal stepped_to_end
## Stepped forward or back, by Next, Back or the arrow keys.
signal stepped

## Its buttons and the slider by name, for the page to find (controls_by_name).
var _named: Dictionary = {}
## The shell, for the selection and the step edits a drop and Move to step…
## make (Shell._define sets it).
var shell: Shell:
	set(value):
		shell = value
		if shell != null and shell.builder != null \
				and not shell.builder.selection_changed.is_connected(_on_selection_changed):
			shell.builder.selection_changed.connect(_on_selection_changed)
## The row of steps, and which of [member _steps] each part is in, by id.
var _row: StepRow
var _step_of: Dictionary = {}
## The steps the selection is in, by their place in [member _steps].
var _marked: Dictionary = {}
## The step the row was last pressed on.
var _row_from: int = -1
## Move to step… (a BwDialog) while it is up, and its parts.
var _ask: BwDialog
var _ask_number: SpinBox
var _ask_ids: Array = []
var _ask_steps: Array[Instructions.Step] = []
## The steps being worked out (start), until they are.
var _job: Working.Job = null
## Find a step (stepsearch): the field, the line under it that lists the
## steps found, its words and its buttons, one a step (made as wanted and
## kept for the next find). On a phone or a tablet the field and the list
## are in a sheet Find… opens (_find_sheet).
var _find: LineEdit
## What of the find stands in the row of buttons: the field's FindSlot, or
## on a phone or a tablet Find…; shown in the orders that have steps.
var _find_in_row: Control
var _found_line: Container
var _found_said: Label
var _found_chips: Array[Button] = []
var _find_box: VBoxContainer
var _find_sheet: BwDialog
## What the find found: each step that places it, [its place in [member
## _steps], how many, part id -> how many], in step order; and by place.
var _hits: Array = []
var _hit_set: Dictionary = {}
## Each step's parts by part and colour (step_lots), made at the first find
## after the steps are worked out.
var _lots: Array[Dictionary] = []
## A find waiting for the parts' search to be made (PartLibrary.search_ready).
var _find_waiting: bool = false
## The most steps listed, the rest marked on the row and gone to by Enter:
## a word every step answers lists hundreds on a big model, a wall of
## numbers that says less than the row.
const FOUND_MOST := 40
const FOUND_MOST_PHONE := 12

# -- a phone's bar (ux15) -----------------------------------------------------------
#
# On a phone, held either way (not a tablet), the bar is what a person
# following a build reaches with one thumb: the step, the next step and the
# parts for this one. At 390 points the desktop's bar was 14 buttons in three
# rows and two rows that slid sideways, Turn right cut off at the edge, and in
# a shared model's viewer 11 buttons 28 by 12 points over most of the foot
# (bench/results/ux15-2026-11-23/WALK.md). LEGO Builder's 3D instructions put
# a step forward under the thumb and leave the rest a tap away; reviews of it
# ask for a swipe and a quick jump to a step, which it lacks.
#
# So the bar is one row of five, each a fingertip: Back, the step's number
# ("Step 12 of 35", tapped: every step, to go to any), Next, Parts (the
# step's parts as pictures with how many, over the row, on or off) and More,
# a sheet with the rest: the timeline's slider, Start, Play, End, the orders,
# Find, Instructions, Done, the step edits and the booklet's look. Over the
# row, the row of steps drawn as a strip a finger drags along, and the step's
# words. A thumb swiped along the bar turns the page, left for Next, as Build
# it's bars do. Sized in points here, as Build it is, so the bar is the same
# in the studio and in a shared model's viewer, which has no TouchSizing.

## A phone held either way: the bar laid out for a thumb.
var _compact: bool = false
var _at_button: Button
var _parts_button: Button
var _more_button: Button
## What More opens: everything but the five, made into a sheet the first
## time it is asked for.
var _more_box: VBoxContainer
var _more_sheet: BwDialog
## Go to a step: the step's number tapped. Each a BwDialog while it is up
## (a BwSheet on a phone), closed by its × or a drag down, no OK.
var _go_sheet: BwDialog
var _go_grid: HFlowContainer
## Step number -> its chip, for the steps shown.
var _go_chips: Dictionary = {}
## On a long model, the runs of GO_RUN steps, a chip each, over the grid.
var _go_runs: HFlowContainer
## Step number -> the index of its first step, and the numbers in order.
var _go_first: Dictionary = {}
var _go_numbers: PackedInt32Array = []
## Where in _go_numbers the run shown starts.
var _go_from: int = 0
## The step's parts as pictures, each with how many.
var _strip_slide: ScrollContainer
var _strip: HBoxContainer
var _tiles: Array[ThumbTile] = []
## The parts' pictures (Main's), for the strip.
var thumbnails: PartThumbnails
## Whether the strip shows, kept for the next time the bar opens.
static var _parts_on: bool = true

# -- a short window's bar (simpleshort) ----------------------------------------------
#
# On a phone on its side the bar's four rows (the row of steps, the step's
# parts, its words and the five) were 170 of the 330 points under the
# header, and with Simple's line under them a sliver of the model showed
# (sharetap2's picture at 844 x 390). In a window under SHORT_DOWN points the
# row of steps stands on the five's line, the rest of it beside them, and the
# step's parts and words fold into Parts: on, they come under the line; off,
# the bar is one line, and it starts off. The row keeps ROW_LEAST points at
# the least; where it and the five would not share one line a fingertip each,
# it folds into the step's number, which opens every step (Go to a step).

## A window shorter than this, in points, is a short one: a phone on its
## side at any interface size (Simple's own row reads the same).
const SHORT_DOWN := 500.0
## The least the row of steps keeps beside the five on one line, points.
const ROW_LEAST := 96.0
## The bar's panel's own room each side of what it holds, units.
const SIDES := 12.0
## The row of steps on the five's line (a short window's).
var _one_line: bool = false
## The row of steps folded into the step's number: a short window too
## narrow for it beside the five (_fit_thumbs).
var _row_folded: bool = false
## Whether the bar's order and mode show the row of steps (_lay_rows).
var _row_wanted: bool = true
## Parts on a short window's one line, kept apart: off there unless the
## person turns it on, as the line is the model's room.
static var _parts_on_short: bool = false
## Parts folded into More's sheet ([member _parts_in_more]): a short window's
## line with no room for four signs a fingertip each beside the step's number
## (667 x 375 at 150%: 213 points beside the tray, More went under it).
var _parts_folded: bool = false
## Parts in More's sheet, shown while it is folded there.
var _parts_in_more: Button
## A swipe along the bar: where the finger came down, or x < 0.
var _swipe_from := Vector2(-1, -1)
## What a press at a point of the window lands on, as the window finds it
## (Main._front_at): func(at: Vector2) -> Control. The bar hears presses in
## _input, before the window gives them out, so it asks this whether one is
## its own (_lands_here). Unset in a check's bare bar: its rectangle alone.
var front_at: Callable
## Points, as Build it's: how far a thumb goes for a swipe, and a picture.
const SWIPE := 56.0
const PICTURE := 40.0
## The step each model was left at, by what its steps are (_kept_key), for
## the timeline opened again on it to come back there, as a booklet stays
## open at its page: kept in the app's settings (ShellPrefs "steps_at"), so a
## set a person built half of opens again at their step after a restart or
## another visit, and never in the model's file, whose bytes an open and a
## close leave as they were (stepstart). The latest KEPT_MODELS models.
const KEPT_MODELS := 60
## The key of the steps showing ([method _kept_key]), worked out once a
## laying out: on Orthanc it reads every step's parts.
var _key_now: String = ""
## Whether the place showing is to be written to the settings: written once
## a second at most, as a slider drag or a playback moves it every frame.
var _keep_due: bool = false
## New step pressed with nothing selected, at the end: the next part put down
## starts a step after the last (place_where), as Studio's step button has
## it, until the timeline is moved off the end.
var _open_end: bool = false

# -- a follower's bar (follower) ----------------------------------------------------

## Whether the steps are someone else's being followed (a set, a copy of
## someone's model, a shared link), worked out as the bar opens (start).
var _following: bool = false
## Edit steps on: the author's whole bar; off, the follower's. Kept for the
## next opening, apart for a person's own models and for those followed.
var _editing: bool = true
static var _editing_kept: Dictionary = {"own": true, "followed": false}
## The follower's line: Back, the step, Next, the step's parts, Edit steps
## and Done (Back, Next and Done are the author's row's own, moved here).
var _follow_line: HFlowContainer
var _where: Label
var _edit_button: Button
## The author's rows the follower's bar puts away: the slider's line, the
## row of buttons and the end of it Instructions and Done stand at.
var _slider_line: Container
var _buttons_row: Container
var _ends: Container
## Back, Next and Done: in the follower's line or the author's row.
var _back: Button
var _forward: Button
var _close: Button
## New step, on the author's row beside the steps (_new_step).
var _new_button: Button
## Which of the two the four are laid in now: "" before either.
var _laid_as: String = ""
## Each step's cell on the row: the first of [member _steps] of each step
## number (a callout's steps and the step that puts it on share one), and
## each of [member _steps]'s cell.
var _cell_first: PackedInt32Array = []
var _cell_of: PackedInt32Array = []


func _ready() -> void:
	visible = false
	set_process(true)
	# A shared model's lot pictures asked for once someone takes a step:
	# a phone shows the bar, at the last step, to everyone who only looks at
	# the model, and that look fetches nothing (LotPictures.want).
	stepped.connect(func() -> void: LotPictures.want())
	_build()
	if _compact:
		get_viewport().size_changed.connect(_fit_compact, CONNECT_DEFERRED)
		_fit_compact.call_deferred()
		# The five and the row of steps fitted to the bar's own width: in
		# Simple on a phone on its side the bar is the model's, beside the
		# tray, and it is laid there after the window changes.
		resized.connect(func() -> void:
			if absf(size.x - _fitted_across) > 0.5:
				_fit_compact.call_deferred())


func _notification(what: int) -> void:
	# Other words, other widths: the five fitted again to them.
	if what == NOTIFICATION_TRANSLATION_CHANGED and _compact and _at_button != null:
		_fit_compact.call_deferred()
	# Another holder, another room (_bar_across): into Simple's slot beside
	# the tray, or back.
	if what == NOTIFICATION_PARENTED and _compact and _at_button != null:
		_fit_compact.call_deferred()
	if what == NOTIFICATION_TRANSLATION_CHANGED and _ends != null:
		_fit_ends.call_deferred()
	# The step's parts said by name in the last language (its caption's and
	# the row's tooltip, a phone's strip of their pictures, "4 × Felge 6.4×8,
	# Hellgrau" under French): said again in this one (langsweep2).
	if what == NOTIFICATION_TRANSLATION_CHANGED and _caption != null and is_inside_tree():
		_strip_key = ""
		if is_visible_in_tree() and not _steps.is_empty() and _mode != 2:
			_show.call_deferred(_shown)
		_lay_strip.call_deferred()


## The most of the window's height the desktop's bar takes (_cap_height).
const MOST_OF_WINDOW := 0.55
## The desktop's rows, scrolled inside the bar where they are taller than
## MOST_OF_WINDOW of the window; null on a phone, whose bar is the five.
var _held: ScrollContainer


## The zone folded to a bar of its step (panelfold): the fold's chevron, and
## the bar a press brings it back by.
var _fold: Button
var _folded_bar: Button
var _folded: bool = false
## Told as the zone folds or opens, for the menus' tick and the pref (Main).
signal folded_changed(folded: bool)


## The desktop's zone folded to a thin bar, "Step 3 of 12", or open. A
## phone's bar is its five, and never folds.
func set_folded(fold: bool) -> void:
	if _held == null or _folded_bar == null:
		return
	_folded = fold
	_held.visible = not fold
	_folded_bar.visible = fold
	# Folded, a thin bar on the status line's look (FrameStatus), its words
	# the step; open, its zone (FrameTimeline).
	theme_type_variation = &"FrameStatus" if fold else &"FrameTimeline"
	_fold.set("picture", &"fold_up" if fold else &"fold_down")
	_fold.notification(NOTIFICATION_THEME_CHANGED)
	# Its key, or with none where the menus have it, on a line of its own:
	# "(View › Panels › Timeline panel)" in brackets was one sentence no
	# language could say, its path a line's parts in a place (Language).
	var told: String = "Show the timeline\n{panel_timeline}" if fold else "Hide the timeline\n{panel_timeline}"
	Keymap.tell(_fold, told)
	# Its name follows too: folded, it was still "Hide the timeline".
	Keymap.tell(_fold, told, &"accessibility_name")
	_say_folded()
	folded_changed.emit(fold)


func is_folded() -> bool:
	return _folded


## The folded bar's words: the step it is on, of how many.
func _say_folded() -> void:
	if _folded_bar == null or not _folded:
		return
	var at: Instructions.Step = current_step()
	# In English, drawn in the language: given through tr() it had no entry
	# ("Schritt 6 von 6") and stayed in the language it was set in (reds5).
	if at != null and not _steps.is_empty():
		_folded_bar.text = "Step %d of %d" % [at.number, _steps[-1].number]
	else:
		_folded_bar.text = "%d of %d" % [_shown, _length()]


## The bar as tall as its rows, or MOST_OF_WINDOW of the window where they
## are taller.
func _cap_height() -> void:
	if _held == null or not is_inside_tree():
		return
	var rows: float = (_held.get_child(0) as Control).get_combined_minimum_size().y
	_held.custom_minimum_size.y = minf(rows, floorf(get_viewport().get_visible_rect().size.y * MOST_OF_WINDOW))


func _build() -> void:
	_compact = Phone.on() and not Phone.wide()
	# Its own zone under the model (FrameTimeline; uxaudit C3): the frame's
	# ground edge to edge, where it was a translucent dark of its own with
	# the model's foot showing round it. A desk's and a tablet's in the theme
	# of the moment, light or dark (stepsbar): it fell back to the window's
	# dark one, dark in light. A phone's too, its five in the theme's faces
	# (_fit_compact): it stayed dark in the light theme (uxaudit6 #3).
	theme = BwTheme.theme()
	add_to_group(BwTheme.FOLLOWS)
	theme_type_variation = &"FrameTimeline"
	# A phone's bar slims its room as its window asks (_fit_compact): a copy
	# of the zone's box of its own, so the theme's is never changed.
	if _compact:
		_own_ground()

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	if _compact:
		add_child(column)
	else:
		# Never taller than MOST_OF_WINDOW of the window: past that its rows
		# scroll inside it, the slider and the steps first. At 150% in
		# French or Spanish a 390 window's bar was every unit of the
		# model's room and more, the status bar pushed off the window's
		# foot (wide150b).
		_held = ScrollContainer.new()
		# Never wider than the model's room either (stepsbar): the strip's
		# row gives way to fit it (_fit_strip), and what still would not fit
		# a window far too narrow is cut at the zone's edge rather than
		# holding the window wider than it is.
		_held.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		_held.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_held.add_child(column)
		# Its fold at the zone's outer corner, a chevron down, as every side
		# panel's toward its edge (panelfold, FoldRail.fold_button); folded,
		# the zone is a bar of the step it is on, a press bringing it back.
		var zone := HBoxContainer.new()
		zone.name = "Zone"
		zone.theme_type_variation = &"FrameRow"
		add_child(zone)
		zone.add_child(_held)
		_folded_bar = Button.new()
		_folded_bar.name = "timeline_unfold"
		_folded_bar.theme_type_variation = &"ListRow"
		_folded_bar.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_folded_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_folded_bar.focus_mode = Control.FOCUS_ACCESSIBILITY
		_folded_bar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_folded_bar.tooltip_text = "Show the timeline"
		_folded_bar.visible = false
		_folded_bar.pressed.connect(set_folded.bind(false))
		zone.add_child(_folded_bar)
		var rail: GDScript = load("res://src/ui/studio/fold_rail.gd")
		_fold = rail.call("fold_button", "down", "Hide the timeline\n{panel_timeline}",
			func() -> void: set_folded(not _folded)) as Button
		_fold.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		zone.add_child(_fold)
		column.minimum_size_changed.connect(_cap_height)
		get_viewport().size_changed.connect(_cap_height)
		# A desk's and a tablet's: one strip (stepsbar). A phone's bar below.
		_build_strip(column)
		_build_booklet()
		_lay_follow(column)
		_watch_ends()
		return

	# The timeline itself, the width of the window: what is being dragged
	# is the whole build, and a short slider makes a brick a pixel.
	#
	# Every row of the bar wraps where the model's room is narrower than
	# the row, as its booklet row does: in one line each, the bar's least
	# width was the whole row of buttons, and with the bin, Stress and the
	# assistant beside the model it held the layout wider than a laptop's
	# window, Done and Instructions past its right edge (APP_UX6
	# timelinefit). Here the step's words go under the slider.
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", 10)
	line.add_theme_constant_override("v_separation", 2)
	column.add_child(line)
	_slider_line = line
	_slider = HSlider.new()
	_slider.accessibility_name = "Timeline: the step shown"
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Its line's height, its track drawn down the middle of it: a flow lays
	# a child that does not fill at the top of its line.
	_slider.size_flags_vertical = Control.SIZE_FILL
	_slider.custom_minimum_size = Vector2(SLIDER_LEAST, 0)
	_slider.min_value = 0
	_slider.step = 1
	_slider.focus_mode = Control.FOCUS_NONE
	# Dragging is a deliberate move; it stops the playback rather than
	# fighting it for the next frame.
	_slider.value_changed.connect(func(value: float) -> void:
		if int(value) != _shown:
			_stop_play()
			_show(int(value)))
	line.add_child(_slider)
	_caption = Label.new()
	_caption.add_theme_font_size_override("font_size", 12)
	_caption.custom_minimum_size = Vector2(190, 0)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(_caption)

	_row = StepRow.new()
	_row.bar = self
	_row.custom_minimum_size = Vector2(0, StepRow.TALL)
	_row.mouse_filter = Control.MOUSE_FILTER_STOP
	_row.accessibility_name = "Steps: drag the selection onto one to move it there"
	_row.tooltip_text = " "
	column.add_child(_row)

	# What the step adds, on a line of its own the width of the bar. It
	# sat between the buttons, where at 1600 wide it was cut off after
	# three parts ("1 × Plate 6 x 6, 1 × Brick 1 x 3, 1").
	_pieces = Label.new()
	_pieces.add_theme_font_size_override("font_size", 12)
	_pieces.modulate = Color(1, 1, 1, 0.72)
	_pieces.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pieces.clip_text = true
	_pieces.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_pieces.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(_pieces)

	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	column.add_child(row)
	_buttons_row = row

	var start := _button("Start", "An empty baseplate (Home)")
	start.pressed.connect(to_start)
	row.add_child(start)
	_named["steps_start"] = start
	var back := _button("Back", "The step before (left arrow)")
	back.pressed.connect(step_back)
	row.add_child(back)
	_named["steps_back"] = back
	_reverse = _button("Reverse", "Play it coming apart, back to the start")
	_reverse.pressed.connect(func() -> void: _toggle(-1))
	row.add_child(_reverse)
	_play = _button("Play", "Play the build (space)")
	_play.pressed.connect(func() -> void: _toggle(1))
	row.add_child(_play)
	_named["steps_play"] = _play
	var forward := _button("Next", "The step after (right arrow)")
	forward.pressed.connect(step_forward)
	row.add_child(forward)
	_named["steps_next"] = forward
	var end := _button("End", "The finished model (End)")
	end.pressed.connect(to_end)
	row.add_child(end)
	_named["steps_end"] = end
	# New step beside the steps (fullwalk: a newcomer building a house in
	# Full looked among the step controls for it and found none, as it was
	# in the row of the author's steps only, and as "from selection"): the
	# selection in a step of its own after this one; nothing selected, the
	# next part put down starts a step after the last, as Studio's step
	# button and Next step (E) do. One undo either way (_new_step).
	_new_button = _button("New step", "")
	Keymap.tell(_new_button, NEW_STEP_TIP)
	_new_button.pressed.connect(_new_step)
	row.add_child(_new_button)
	_named["steps_new"] = _new_button
	_speed = _button("1x", "How fast it plays")
	_speed.pressed.connect(func() -> void:
		_speed_at = (_speed_at + 1) % SPEEDS.size()
		_speed.text = _speed_name())
	row.add_child(_speed)
	_order_button = _button("Build order", "Build order: how you would put it "
		+ "together. As made: the order what stands was placed in. History: "
		+ "every change, removals included — how it was really made. Author's "
		+ "steps: the steps the model came with, or that you gave it")
	_order_button.custom_minimum_size = Vector2(92, 0)
	_order_button.pressed.connect(func() -> void: set_mode(_next_mode()))
	row.add_child(_order_button)
	_named["steps_order"] = _order_button
	_build_find(row, column)

	# Instructions and Done together at the right-hand end of whichever line
	# they fall on: the rest of that line is theirs to stand at the end of.
	# One line where the window leaves the bar that much, wrapped at the
	# end where it does not (_fit_ends).
	var ends := HFlowContainer.new()
	ends.add_theme_constant_override("h_separation", 6)
	ends.add_theme_constant_override("v_separation", 4)
	ends.alignment = FlowContainer.ALIGNMENT_END
	ends.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ends)

	var save := _button("Instructions",
		"These steps as a printable booklet, pictures and parts included")
	save.pressed.connect(func() -> void: export_wanted.emit())
	ends.add_child(save)
	_named["steps_booklet"] = save

	var close := _button("Done", "Back to the whole model")
	close.pressed.connect(stop)
	ends.add_child(close)
	_named["steps_done"] = close
	_named["steps_slider"] = _slider
	_back = back
	_forward = forward
	_close = close
	_ends = ends

	# Changing the author's steps, on the step showing: as LeoCAD and Studio
	# keep theirs beside the step list. Shown in the author's steps only.
	_edits = _line(column)
	_edits.visible = false
	for edit: Array in [
			["earlier", "Earlier", "This step before the one ahead of it ({step_earlier})"],
			["later", "Later", "This step after the one that follows it ({step_later})"],
			["merge", "Merge with next", "This step and the next made one ({step_merge})"],
			["delete", "Delete step", "Take this step out; its parts join the step before. "
				+ "No part is taken off ({step_delete})"],
			["to", "Move to step…", "The selected parts into any step, its number typed "
				+ "({step_to}), or dragged from their yellow mark above onto the step"],
			# stepkeep2: a model opens in the steps it was saved in, and they
			# are worked out again only when the person asks.
			["plan", "Plan steps", "Work the steps out again from the model as it is, "
				+ "in place of these. One undo"]]:
		var op: String = edit[0]
		var made: Button = _button(edit[1], "")
		Keymap.tell(made, edit[2])
		if op == "to":
			made.pressed.connect(ask_step_to)
		else:
			made.pressed.connect(func() -> void: edit_wanted.emit(op))
		_edits.add_child(made)
		_named["steps_" + op] = made
	_named["steps_row"] = _row

	# How the booklet prints the step showing, as Studio's Instruction Maker
	# sets a step's view and page beside its step list: the step showing is
	# the one changed, and the line at the end says how it is set.
	# Wrapping onto a second line where the window is narrow: in one line it
	# was wider than the timeline at 1280 x 800, and pushed the bar's own
	# Instructions and Done off the window.
	_looks = _line(column)
	_looks.visible = false
	var title := Label.new()
	title.text = "Booklet:"
	title.add_theme_font_size_override("font_size", 11)
	title.modulate = Color(1, 1, 1, 0.72)
	_looks.add_child(title)
	for look: Array in [
			["turn_left", "Turn left", "This step's picture with the model turned 45 degrees, and the steps after it until turned again"],
			["turn_right", "Turn right", "Turned 45 degrees the other way"],
			["tilt_up", "Higher", "Seen from 15 degrees higher"],
			["tilt_down", "Lower", "Seen from 15 degrees lower"],
			["this_view", "This view", "This step drawn from the angle the window looks from now"],
			["usual_view", "Usual view", "Back to the booklet's usual angle from this step"],
			["zoom_in", "Zoom in", "Closer in on what this step adds"],
			["zoom_out", "Zoom out", "Further out"],
			["bigger", "Bigger", "Drawn larger on the page, so fewer steps share it"],
			["smaller", "Smaller", "Drawn smaller on the page"],
			["new_page", "New page", "This step at the top of a new page"],
			["alone", "Alone", "This step on a page of its own"],
			["parts", "Parts list", "The box of the parts this step adds"],
			["callout", "Callout", "The sub-assembly this step puts on built in a box beside it; "
				+ "off, on pages of its own"],
			["highlight", "Outline new", "The parts each step adds outlined in orange, in the "
				+ "whole booklet"],
			["lay_out", "Lay out page…", "This step's page by hand: drag its picture, parts list, "
				+ "callout and number, and add words and pictures"]]:
		var op: String = look[0]
		var made: Button = _button(look[1], look[2])
		if op in ["new_page", "alone", "parts", "callout", "highlight"]:
			made.toggle_mode = true
			_look_toggles[op] = made
			made.toggled.connect(func(_on: bool) -> void: look_wanted.emit(op))
		else:
			made.pressed.connect(func() -> void: look_wanted.emit(op))
		_looks.add_child(made)
		_named["booklet_" + op] = made
	_per_page = _button("Per page: as fit", "At most this many steps on a page: as they fit, 1, 2 or 4")
	_per_page.pressed.connect(func() -> void: look_wanted.emit("per_page"))
	_looks.add_child(_per_page)
	_named["booklet_per_page"] = _per_page
	# stepnames (APP_UX6 #9): the step showing named, as Studio names a step,
	# said beside its number here, in Build it and in the booklet. First in
	# the row, before how its picture is drawn: what a step is comes first.
	var naming: Button = _button("Name…", "")
	Keymap.tell(naming, "What this step is called (\"Build the cockpit\"): said beside its "
		+ "number here, in Build it and in the booklet ({step_name})")
	naming.pressed.connect(ask_step_name)
	_looks.add_child(naming)
	_looks.move_child(naming, 1)
	_named["steps_name"] = naming
	# On a phone the row slides, and what is in sight without a slide is
	# what a finger reaches first: the page laid out by hand, where each of
	# the rest is done by dragging, after the step's name.
	if _looks.get_parent() is ScrollContainer:
		_looks.move_child(_named["booklet_lay_out"], 2)
	_look_said = Label.new()
	_look_said.add_theme_font_size_override("font_size", 11)
	_look_said.modulate = Color(1, 1, 1, 0.72)
	_look_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_look_said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_look_said.custom_minimum_size = Vector2(160, 0)
	_look_said.clip_text = true
	_look_said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_looks.add_child(_look_said)
	_named["booklet_said"] = _look_said
	if _compact:
		_lay_compact(column, line, row, back, forward)
	else:
		_lay_follow(column)
	_watch_ends()


## Instructions and Done, and Edit steps before them, on one line where the
## window leaves the bar that much (LaidOut.offered), and wrapped, still at
## the end, where it does not. In a box of their own their least width was
## the three side by side, and at 150% in German, French or Spanish that held
## the bar, and the window's column with it, 322 to 360 units wide in a
## window of 300: "Schritte bearbeiten", "Bauanleitung" and "Fertig" (wide366).
## A flow alone asks only its widest button's width, and the row then laid
## the three under each other beside its other buttons at any width.
func _fit_ends() -> void:
	if _ends == null or not _ends.is_inside_tree():
		return
	var whole: float = 0.0
	var shown: int = 0
	for child: Node in _ends.get_children():
		var button: Control = child as Control
		if button != null and button.visible:
			whole += button.get_combined_minimum_size().x
			shown += 1
	whole = ceilf(whole + float(_ends.get_theme_constant("h_separation") * maxi(shown - 1, 0)))
	var room: float = floorf(LaidOut.offered(_ends))
	# Nothing offered out of a window: as wide as the three, until it is in one.
	var least: float = minf(whole, room) if room > 0.0 else whole
	if absf(_ends.custom_minimum_size.x - least) > 0.5:
		_ends.custom_minimum_size.x = least


## _fit_ends again whenever what the window leaves the bar, or the three's
## words, may change: the window, the bar's scroll bar, a column beside it
## (a row the bar sits in sorted again), the bar shown, another language.
func _watch_ends() -> void:
	_ends.minimum_size_changed.connect(_fit_ends)
	visibility_changed.connect(_fit_ends)
	get_viewport().size_changed.connect(_fit_ends, CONNECT_DEFERRED)
	if _held != null:
		_held.get_v_scroll_bar().visibility_changed.connect(_fit_ends)
	var holder: Node = get_parent()
	while holder is Container:
		if holder is HBoxContainer:
			(holder as Container).sort_children.connect(_fit_ends, CONNECT_DEFERRED)
		holder = holder.get_parent()
	_fit_ends()


## A row of choices, wrapped onto as many lines as it needs. On a phone held
## upright these rows are in More's sheet, which scrolls down (_lay_compact):
## there they slid sideways in one line before ux15, under the five.
func _line(column: Container) -> Container:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 4)
	column.add_child(flow)
	return flow


## The bar for a thumb (_compact): the desktop's rows of buttons, the slider
## and the rows of step edits and booklet looks go in More's sheet, and the
## five go along the foot, under the row of steps, the step's parts and its
## words.
func _lay_compact(column: VBoxContainer, line: Container, row: Container, back: Button,
		forward: Button) -> void:
	_more_box = VBoxContainer.new()
	_more_box.add_theme_constant_override("separation", 10)
	row.remove_child(back)
	row.remove_child(forward)
	for moved: Control in [line, row, _edits, _looks]:
		column.remove_child(moved)
		_more_box.add_child(moved)
	# The step's words over the slider, the sheet's width, wrapped: beside it,
	# 190 wide, they ran past the sheet's edge.
	line.remove_child(_caption)
	_more_box.add_child(_caption)
	_more_box.move_child(_caption, 0)
	_caption.custom_minimum_size = Vector2.ZERO
	_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# A fingertip tall, in the sheet's points, its track down the middle of
	# that: it was 24 points, under a finger's 44 (stepsheet).
	_slider.custom_minimum_size.y = Phone.TARGET
	# How the step is laid out in the booklet said whole, wrapped in the room
	# its line leaves it: cut with an ellipsis, German's "So angelegt, wie die
	# Anleitung es wählt" lost its end on a 390 phone (stepsheet).
	_look_said.clip_text = false
	_look_said.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_look_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# A step chosen in the sheet puts it away, as a menu goes once a row is
	# chosen; how the booklet looks, the order and the speed leave it open,
	# to be set and seen.
	for name: String in ["steps_start", "steps_play", "steps_end", "steps_find", "steps_booklet",
			"steps_done", "steps_earlier", "steps_later", "steps_merge", "steps_delete", "steps_new",
			"steps_to", "steps_plan", "steps_name", "booklet_lay_out"]:
		var button: BaseButton = _named.get(name) as BaseButton
		if button != null:
			button.pressed.connect(_close_more)
	_reverse.pressed.connect(_close_more)
	# The row of steps first, a strip the width of the bar a finger drags
	# along; the parts' pictures; the step's words; then the five.
	_strip_slide = ScrollContainer.new()
	_strip_slide.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_strip_slide.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_strip_slide.mouse_filter = Control.MOUSE_FILTER_PASS
	_strip = HBoxContainer.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	_strip_slide.add_child(_strip)
	column.add_child(_strip_slide)
	column.move_child(_strip_slide, _pieces.get_index())
	_named["steps_strip"] = _strip_slide
	var thumb := HBoxContainer.new()
	thumb.add_theme_constant_override("separation", 6)
	column.add_child(thumb)
	thumb.add_child(back)
	_at_button = _button("Step 1 of 1", "Go to a step: every step, to tap one")
	_at_button.accessibility_name = "Go to a step"
	_at_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_at_button.clip_text = true
	_at_button.pressed.connect(open_go_to)
	_at_button.resized.connect(_fit_at_words)
	thumb.add_child(_at_button)
	thumb.add_child(forward)
	_parts_button = _button("Parts", "This step's parts as pictures, how many of each beside them")
	_parts_button.toggle_mode = true
	_parts_button.set_pressed_no_signal(_parts_on)
	_parts_button.toggled.connect(_parts_toggled)
	thumb.add_child(_parts_button)
	# The same switch in More's sheet, for a line with no room for it.
	_parts_in_more = _button("Parts", "This step's parts as pictures, how many of each beside them")
	_parts_in_more.toggle_mode = true
	_parts_in_more.visible = false
	_parts_in_more.toggled.connect(func(on: bool) -> void:
		_parts_toggled(on)
		_close_more())
	_more_box.add_child(_parts_in_more)
	_more_box.move_child(_parts_in_more, 0)
	_named["steps_parts_in_more"] = _parts_in_more
	# Each of the sheet's buttons on one line where the sheet has room for
	# its words, and wrapped at a word where it has not (LaidOut.hold_a_word):
	# German's "Mit dem nächsten zusammenführen" is 252 of the sheet's units,
	# more than a 390 phone's sheet leaves it at 150% (228), and held the
	# sheet past both of the window's sides (stepsheet).
	for found: Node in _more_box.find_children("*", "Button", true, false):
		var wraps: Button = found as Button
		wraps.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# No narrower than it was held (the order's 92, its words changing).
		LaidOut.hold_a_word(wraps, wraps.custom_minimum_size.x, true)
	_more_button = _button("More", "Play, Start and End, the order, Find, Instructions, "
		+ "Done and how the booklet prints the step")
	_more_button.pressed.connect(open_more)
	thumb.add_child(_more_button)
	_named["steps_at"] = _at_button
	_named["steps_parts"] = _parts_button
	_named["steps_more"] = _more_button
	_named["steps_thumb_row"] = thumb
	# Sized by the bar itself, in points (_fit_compact): TouchSizing grows
	# what it is handed from the desktop's sizes, and the viewer has none.
	for control: Control in [back, forward, _at_button, _parts_button, _more_button, _row, _pieces,
			_strip_slide]:
		control.set_meta(&"for_a_finger", true)


# -- stepsbar (12-07): one calm strip, Edit steps a mode, the Booklet's own panel --
#
# The owner called the studio "disorganized chaos" beside the other CAD
# programs, and the timeline was the worst of it: about 30 buttons drawn by
# hand in three rows, dark in the light theme (uxaudit2). A desk's and a
# tablet's timeline is now one strip in its zone under the model, every face
# the theme's: the steps a tick each to click and drag along, what it shows,
# and one row of controls, First, Back, Play, Next and Last, the speed and a
# find. Editing the steps is a mode: Edit steps shows its four on the
# strip's right and the rest in a "…" menu in the menu look, and Done ends
# it. How the booklet prints a step is the Booklet's, the tool bar's: a
# panel of the tool column beside the model, its page tools in groups with
# their pictures. Every command keeps its registry entry, its key and its
# menu row (Build › Steps, Build › Booklet, the step's right-click menu).

const FoldRailScript := preload("res://src/ui/studio/fold_rail.gd")
## Edit steps on: its edits on the strip's right, its "…" (_lay_rows).
var _step_edit: bool = false
var _edit_tag: Label
var _edit_more: Button
var _edit_menu: PopupMenu
var _edit_done: Button
var _speed_menu: PopupMenu
var _transport: Array[Button] = []
## The step edits' buttons that say their words where the strip has room
## (_fit_strip), else their pictures alone, as the tool bar under 1200.
var _edit_worded: Array[Button] = []
## The Booklet's panel (Main seats it in the tool column), its head's words,
## and what Print in it does.
var booklet_panel: PanelContainer
var _booklet_note: Label
var _booklet_step_name: Label
## Told as the Booklet's panel opens or closes (the tool bar's tick, Main).
signal booklet_toggled(open: bool)
## The Booklet's foot: Save as PDF, or another of the booklet's files
## ("pdf", "png", "html-long-light", "html-steps-light", "tab"), wanted
## (Main.booklet_to); Print is [signal export_wanted], as it always was.
signal booklet_file_wanted(kind: String)
## The Booklet's two sections at its head: the step the timeline is on, and
## the booklet's page setup (PageSetupDialog's fields, made in
## [member setup_section] the first time it is chosen, Shell.page_setup_shown).
var setup_section: VBoxContainer
var _step_section: VBoxContainer
var _sections: Array[Button] = []
var _section: String = "step"
## Whether [signal booklet_toggled] last said it was open.
var _booklet_told: bool = false
## What the Booklet found as it opened, for its close to put back
## ([method close_booklet]): whether it opened the timeline itself, and how
## many parts the timeline stood at (-1: none kept). Its close left the
## timeline it had opened at step 16, 226 of the corner shop's 797 parts up,
## with nothing saying the rest was only hidden (uxaudit7 #3).
var _booklet_opened_timeline: bool = false
var _booklet_from: int = -1
## The step's look in words as they were (page_state's "look"), its label a sentence.
var _look_words: String = ""
## The order chosen from the "…" menu's Order rows: its ids from here.
const ORDER_IDS := 100


## Light or dark as the app is now (BwTheme.set_dark): the strip in the
## theme of the moment.
func retheme() -> void:
	theme = BwTheme.theme()
	_row.queue_redraw()
	# A phone's ground is a copy of the theme's, slimmed as its line asks,
	# taken again in the new theme with the room it had; its five are the
	# theme's faces made a fingertip, made again.
	if _compact:
		_own_ground()
		_fit_compact()


## A phone's own copy of the zone's box (_fit_compact slims its room as the
## window asks), taken from the theme of the moment with the room the last
## copy had: the theme's own box is never changed.
func _own_ground() -> void:
	var was: StyleBox = get_theme_stylebox(&"panel") if has_theme_stylebox_override(&"panel") else null
	remove_theme_stylebox_override("panel")
	var fresh: StyleBox = get_theme_stylebox(&"panel").duplicate()
	if was != null:
		for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			fresh.set_content_margin(side, was.get_content_margin(side))
	add_theme_stylebox_override("panel", fresh)


## A picture alone on the theme's icon button (FoldRail.RailIcon): its
## [param tip] its tooltip and its words to a screen reader as [param said].
func _strip_icon(picture: String, name_as: String, said: String, tip: String) -> Button:
	var button: Button = FoldRailScript.RailIcon.new()
	button.picture = StringName(picture)
	button.custom_minimum_size = Vector2(32, 32)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Tab reaches the timeline's buttons too, the frame's last zone
	# (toolcolumn); a click leaves the keys with the model.
	FocusGuard.by_keyboard(button)
	button.tooltip_text = tip
	button.accessibility_name = said
	button.set_meta(&"words", said)
	if not name_as.is_empty():
		_named[name_as] = button
	return button


## A button of the strip in the theme's [param role], its picture before its
## words where it has one.
func _strip_button(words: String, role: StringName, picture: String = "") -> Button:
	var button := Button.new()
	button.text = words
	button.theme_type_variation = role
	FocusGuard.by_keyboard(button)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.set_meta(&"words", words)
	if not picture.is_empty():
		button.set_meta(&"picture", StringName(picture))
		_picture_on(button)
		button.theme_changed.connect(_picture_on.bind(button))
	return button


## [param button]'s line picture from the theme of the moment.
func _picture_on(button: Button) -> void:
	var picture: StringName = button.get_meta(&"picture", &"")
	if not picture.is_empty() and button.has_theme_icon(picture, &"BwLineIcons"):
		button.icon = button.get_theme_icon(picture, &"BwLineIcons")


func _build_strip(column: VBoxContainer) -> void:
	# The steps, a tick each, the step showing banded and what is built up to
	# it filled: a click shows a step, a drag goes along it brick by brick,
	# and the selection dragged from its yellow mark goes into another step
	# (_draw_row). In the orders that have no steps (as made, the history)
	# the slider over the bricks in its place. What it shows at its end; the
	# fold's chevron beside it at the zone's corner.
	var line := HBoxContainer.new()
	line.name = "ScrubLine"
	line.theme_type_variation = &"TitleRow"
	column.add_child(line)
	_slider_line = line
	_row = StepRow.new()
	_row.bar = self
	_row.custom_minimum_size = Vector2(SLIDER_LEAST, FoldRailScript.FOLD_SIZE)
	_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.mouse_filter = Control.MOUSE_FILTER_STOP
	_row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_row.accessibility_name = "Steps: drag the selection onto one to move it there"
	_row.tooltip_text = " "
	line.add_child(_row)
	_named["steps_row"] = _row
	_slider = HSlider.new()
	_slider.accessibility_name = "Timeline: the step shown"
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.custom_minimum_size = Vector2(SLIDER_LEAST, 0)
	_slider.min_value = 0
	_slider.step = 1
	_slider.focus_mode = Control.FOCUS_NONE
	_slider.value_changed.connect(func(value: float) -> void:
		if int(value) != _shown:
			_stop_play()
			_show(int(value)))
	line.add_child(_slider)
	_named["steps_slider"] = _slider
	_caption = Label.new()
	_caption.theme_type_variation = &"PanelNote"
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.mouse_filter = Control.MOUSE_FILTER_PASS
	line.add_child(_caption)
	# What the step adds, said by the caption's and the row's tooltip; its
	# line under the row is the follower's (_say_pieces).
	_pieces = Label.new()
	_pieces.theme_type_variation = &"PanelNote"
	_pieces.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pieces.clip_text = true
	_pieces.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_pieces.mouse_filter = Control.MOUSE_FILTER_PASS
	_pieces.visible = false
	column.add_child(_pieces)

	# The one row of controls.
	var row := HBoxContainer.new()
	row.name = "Controls"
	row.theme_type_variation = &"ActionRow"
	column.add_child(row)
	_buttons_row = row
	var transport := HBoxContainer.new()
	transport.name = "Transport"
	transport.theme_type_variation = &"ToolGroupRow"
	row.add_child(transport)
	var start: Button = _strip_icon("first", "steps_start", "Start", "Start: an empty baseplate (Home)")
	start.pressed.connect(to_start)
	var back: Button = _strip_icon("fold_left", "steps_back", "Back", "Back: the step before (left arrow)")
	back.pressed.connect(step_back)
	_play = _strip_icon("play", "steps_play", "Play", "Play the build (space)")
	_play.theme_type_variation = &"SecondaryButton"
	_play.pressed.connect(func() -> void: _toggle(1))
	var forward: Button = _strip_icon("fold_right", "steps_next", "Next", "Next: the step after (right arrow)")
	forward.pressed.connect(step_forward)
	var end: Button = _strip_icon("last", "steps_end", "End", "End: the finished model (End)")
	end.pressed.connect(to_end)
	for button: Button in [start, back, _play, forward, end]:
		transport.add_child(button)
		_transport.append(button)
	_back = back
	_forward = forward
	var gap := VSeparator.new()
	gap.theme_type_variation = &"FrameLineV"
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	# How fast it plays, and Reverse's home: a picker, its menu the speeds and
	# Play backwards.
	_speed = _strip_button("1x", &"FramePicker", "fold_down")
	_speed.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed.tooltip_text = "How fast it plays, or play it backwards"
	_speed.accessibility_name = "Speed"
	_speed.pressed.connect(_open_speed)
	row.add_child(_speed)
	_named["steps_speed"] = _speed
	_reverse = Button.new()
	_reverse.text = "Reverse"
	_reverse.tooltip_text = "Play it coming apart, back to the start"
	_reverse.visible = false
	_reverse.pressed.connect(func() -> void: _toggle(-1))
	row.add_child(_reverse)
	_named["steps_reverse"] = _reverse
	_build_find(row, column)
	_find.theme_type_variation = &"Field"
	# The order the steps play in, chosen in Edit steps' "…" (Order): kept
	# as a control, unseen, for what presses it by name.
	_order_button = Button.new()
	_order_button.text = MODES[0]
	_order_button.visible = false
	_order_button.tooltip_text = "Build order: how you would put it together. As made: the order what " \
		+ "stands was placed in. History: every change, removals included. Author's steps: the steps " \
		+ "the model came with, or that you gave it"
	_order_button.pressed.connect(func() -> void: set_mode(_next_mode()))
	row.add_child(_order_button)
	_named["steps_order"] = _order_button

	# The strip's right: at rest Edit steps and Done; editing, its edits, its
	# "…" and its Done.
	_ends = HBoxContainer.new()
	_ends.name = "Ends"
	_ends.theme_type_variation = &"ActionRow"
	_ends.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ends.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(_ends)
	_edit_tag = Label.new()
	_edit_tag.text = "Editing steps"
	_edit_tag.theme_type_variation = &"PanelNote"
	_edit_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_edit_tag.visible = false
	_ends.add_child(_edit_tag)
	_edits = HBoxContainer.new()
	_edits.name = "Edits"
	_edits.theme_type_variation = &"ToolGroupRow"
	_edits.visible = false
	_ends.add_child(_edits)
	# New step: the selection in a step of its own after this one; off, with
	# its reason, while nothing is selected (_new_step_state).
	_new_button = _strip_button("New step", &"QuietButton", "plus")
	Keymap.tell(_new_button, NEW_STEP_TIP)
	_new_button.pressed.connect(_new_step)
	_edits.add_child(_new_button)
	_named["steps_new"] = _new_button
	_edit_worded.append(_new_button)
	for edit: Array in [
			["merge", "Merge with next", "merge", "This step and the next made one ({step_merge})"],
			["to", "Move to step…", "move_to", "The selected parts into any step, its number typed "
				+ "({step_to}), or dragged from their yellow mark above onto the step"],
			["delete", "Delete step", "trash", "Take this step out; its parts join the step before. "
				+ "No part is taken off ({step_delete})"]]:
		var op: String = edit[0]
		var made: Button = _strip_button(edit[1], &"QuietButton", edit[2])
		Keymap.tell(made, edit[3])
		if op == "to":
			made.pressed.connect(ask_step_to)
		else:
			made.pressed.connect(func() -> void: edit_wanted.emit(op))
		_edits.add_child(made)
		_named["steps_" + op] = made
		_edit_worded.append(made)
	# The rest of the edits in "…": earlier, later, the step's name, the
	# steps worked out again, and the order. Each also kept as a control,
	# unseen, for what presses it by name.
	for edit: Array in [
			["earlier", "Earlier", "This step before the one ahead of it ({step_earlier})"],
			["later", "Later", "This step after the one that follows it ({step_later})"],
			["plan", "Plan steps", "Work the steps out again from the model as it is, "
				+ "in place of these. One undo"]]:
		var op: String = edit[0]
		var kept := Button.new()
		kept.text = edit[1]
		kept.visible = false
		Keymap.tell(kept, edit[2])
		kept.pressed.connect(func() -> void: edit_wanted.emit(op))
		_edits.add_child(kept)
		_named["steps_" + op] = kept
	_edit_more = _strip_icon("dots", "steps_edit_more", "More step edits",
		"Step earlier, Step later, Name the step…, Plan steps, and the order the steps play in")
	_edit_more.pressed.connect(_open_edit_menu)
	_edit_more.visible = false
	_ends.add_child(_edit_more)
	_edit_done = _strip_button("Done", &"SecondaryButton")
	_edit_done.tooltip_text = "Done editing the steps"
	_edit_done.visible = false
	_edit_done.pressed.connect(func() -> void: _set_editing(false))
	_ends.add_child(_edit_done)
	_named["steps_edit_done"] = _edit_done
	# At rest: Edit steps (the follower's line holds it while it shows) and Done.
	_close = _strip_button("Done", &"SecondaryButton")
	_close.tooltip_text = "Back to the whole model"
	_close.pressed.connect(stop)
	_ends.add_child(_close)
	_named["steps_done"] = _close
	# Its print, Instructions, is the Booklet's (Print instructions…, in its
	# panel: _build_booklet names it steps_booklet as it was).
	_row.resized.connect(_fit_strip, CONNECT_DEFERRED)
	resized.connect(_fit_strip, CONNECT_DEFERRED)
	if _held != null:
		_held.resized.connect(_fit_strip, CONNECT_DEFERRED)


## The step edits' words where the strip has the room for them beside the
## transport, else their pictures alone, each its words in its tooltip.
## Where the strip is narrower than its row (a tool's panel open beside the
## model, a small window) it gives way a step at a time, as the tool bar
## drops its words under 1200, until the row fits: editing, the "Editing
## steps" words, then the edits' words (their pictures stay, their names in
## their tooltips); at rest, Edit steps' word (its pencil stays), then the
## find. The row never holds the window wider than it is (the Booklet's panel
## open at 1440 pushed Share off the window's edge).
func _fit_strip() -> void:
	if _buttons_row == null or _compact or not is_inside_tree() or _held == null:
		return
	var room: float = _held.size.x
	if room <= 1.0:
		return
	var editing: bool = _step_edit and not _follow_shown()
	_edit_tag.visible = editing
	for button: Button in _edit_worded:
		button.text = tr(str(button.get_meta(&"words", "")))
	_edit_button.text = tr("Edit steps") if editable else tr("More")
	_find_in_row.visible = _find_wanted()
	# The follower's line flows onto a second line where it must: its own.
	if _follow_shown():
		return
	_gave = 0
	while _gave < 2 and _row_need() > room:
		_give_way(editing)
	# Then by the row as it is laid out, a frame on: what it measures here
	# can be a frame behind a row just shown.
	_fit_laid()


## How many of the strip's ways of giving way are taken now (_give_way).
var _gave: int = 0
var _fitting: bool = false


## The next way the row gives way: editing, "Editing steps" and then the
## edits' words; at rest, Edit steps' word and then the find.
func _give_way(editing: bool) -> void:
	if editing:
		if _gave == 0:
			_edit_tag.visible = false
		else:
			for button: Button in _edit_worded:
				button.text = ""
	elif _gave == 0:
		_edit_button.text = ""
	else:
		_find_in_row.visible = false
	_gave += 1


## The row laid out wider than the strip shows: the next way given, until it
## fits or there is none.
func _fit_laid() -> void:
	if _fitting or not is_inside_tree():
		return
	_fitting = true
	for _n: int in 3:
		await get_tree().process_frame
		await get_tree().process_frame
		if _held == null or _buttons_row == null or not _buttons_row.is_visible_in_tree() or _follow_shown() \
				or _gave >= 2 or _buttons_row.size.x <= _held.size.x + 0.5:
			break
		_give_way(_step_edit and editable)
	_fitting = false


## The find on the strip's row: in the orders with steps, at rest.
func _find_wanted() -> bool:
	return (_mode == AUTHORS or _mode == 0) and not _follow_shown() and not (_step_edit and editable)


## How wide the strip's row is at the least, as it is now.
func _row_need() -> float:
	var gap: float = float(_buttons_row.get_theme_constant(&"separation"))
	var need: float = 0.0
	for row: Container in [_buttons_row, _ends]:
		for child: Node in row.get_children():
			var control := child as Control
			if control != null and control.visible and control != _ends:
				need += control.get_combined_minimum_size().x + gap
	return need


## The speeds, and Play backwards (Reverse), under the speed's picker.
func _open_speed() -> void:
	if _speed_menu == null:
		_speed_menu = PopupMenu.new()
		_speed_menu.name = "speed_menu"
		add_child(_speed_menu)
		_speed_menu.id_pressed.connect(func(id: int) -> void:
			if id < SPEEDS.size():
				_speed_at = id
				_speed.text = _speed_name()
			else:
				_toggle(-1))
	_speed_menu.clear()
	for n: int in SPEEDS.size():
		var speed: float = SPEEDS[n]
		_speed_menu.add_radio_check_item(("%dx" % int(speed)) if speed >= 1.0 else "%sx" % str(speed), n)
		_speed_menu.set_item_checked(_speed_menu.item_count - 1, n == _speed_at)
	_speed_menu.add_separator()
	_speed_menu.add_item(tr("Pause") if _playing < 0 else tr("Play backwards"), SPEEDS.size())
	_popup_under(_speed_menu, _speed)


## Edit steps' "…": the step earlier or later, its name, the steps worked out
## again, and the order the timeline plays in, in the menu look.
func _open_edit_menu() -> void:
	if _edit_menu == null:
		_edit_menu = PopupMenu.new()
		_edit_menu.name = "edit_menu"
		add_child(_edit_menu)
		_edit_menu.id_pressed.connect(_edit_chosen)
	_edit_menu.clear()
	var has_step: bool = current_step() != null
	_edit_menu.add_item(tr("Step earlier"), 0)
	_edit_menu.set_item_disabled(_edit_menu.item_count - 1, not has_step)
	_edit_menu.add_item(tr("Step later"), 1)
	_edit_menu.set_item_disabled(_edit_menu.item_count - 1, not has_step)
	_edit_menu.add_separator()
	_edit_menu.add_item(tr("Name the step…"), 2)
	_edit_menu.set_item_disabled(_edit_menu.item_count - 1, not has_step)
	_edit_menu.add_item(tr("Plan steps"), 3)
	_edit_menu.add_separator(tr("Order"))
	for mode_at: int in MODES.size():
		if mode_at == AUTHORS and not _authored:
			continue
		_edit_menu.add_radio_check_item(tr(MODES[mode_at]), ORDER_IDS + mode_at)
		_edit_menu.set_item_checked(_edit_menu.item_count - 1, mode_at == _mode)
	_popup_under(_edit_menu, _edit_more)


## A row of Edit steps' "…" chosen.
func _edit_chosen(id: int) -> void:
	if id >= ORDER_IDS:
		set_mode(id - ORDER_IDS)
		return
	match id:
		0:
			edit_wanted.emit("earlier")
		1:
			edit_wanted.emit("later")
		2:
			ask_step_name()
		3:
			edit_wanted.emit("plan")


## [param menu] opened against [param under], above it where the window has
## no room below (the strip is at the window's foot).
func _popup_under(menu: PopupMenu, under: Control) -> void:
	menu.reset_size()
	var at: Rect2 = under.get_global_rect()
	var tall: float = menu.get_contents_minimum_size().y
	var y: float = at.end.y + 4.0
	if y + tall > get_viewport().get_visible_rect().size.y:
		y = at.position.y - tall - 4.0
	# Opened from the strip's right (Edit steps' "…") it hangs to the left of
	# its button's right edge, over the model, not under the inspector.
	var across: float = get_viewport().get_visible_rect().size.x
	var x: float = at.end.x - menu.size.x if at.get_center().x > across / 2.0 else at.position.x
	x = clampf(x, 4.0, maxf(across - menu.size.x - 4.0, 4.0))
	menu.popup(Rect2i(Vector2i(roundi(x), roundi(y)), Vector2i.ZERO))


## The Booklet's panel: how the booklet prints the step the timeline is on,
## as Studio's Instruction Maker sets each step's view and page, its page
## tools in groups with their pictures in the tool bar's look; the step's
## name; the booklet's page setup and its print. A panel of the tool column
## beside the model (Main seats it), opened by the tool bar's Booklet.
func _build_booklet() -> void:
	booklet_panel = PanelContainer.new()
	booklet_panel.name = "BookletPanel"
	# In the tool column's theme, as Stress's and Simulate's panels beside it
	# are: in its own light one it was dark words on the column's dark ground.
	booklet_panel.theme_type_variation = &"ToolPanel"
	booklet_panel.visible = false
	booklet_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	booklet_panel.visibility_changed.connect(func() -> void:
		if booklet_panel.visible:
			_show_look()
			_say_booklet()
		# Told once a change of its own: the tool column it stands in coming
		# into sight changes its visibility in the tree too, and the Booklet
		# was told it opened twice (the workspace's folds, Main).
		if booklet_panel.visible == _booklet_told:
			return
		_booklet_told = booklet_panel.visible
		if not booklet_panel.visible and _section == "setup" and shell != null:
			# Words typed in Page setup and not entered are set as it goes.
			shell.page_setup_shown(false)
		booklet_toggled.emit(booklet_panel.visible))
	# As tall as the tool column, its foot at the bottom: the sections
	# scroll between its head and its foot (uxaudit5 #1).
	booklet_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var outer := VBoxContainer.new()
	outer.theme_type_variation = &"DialogColumn"
	booklet_panel.add_child(outer)
	var column: VBoxContainer = outer
	# Its head: Booklet, the step and its page, and its ×. Main gives it the
	# side panels' fold at its outer corner (_give_fold): its first row.
	var head := HBoxContainer.new()
	head.theme_type_variation = &"TitleRow"
	column.add_child(head)
	var title := Label.new()
	title.text = "Booklet"
	title.theme_type_variation = &"PanelTitle"
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(title)
	# The page the view shows names its page and steps over it (PageEditor):
	# a second count here, "Step 1 of 19" over "Page 2 (steps 1, 2)", said
	# the same thing two ways (uxaudit5 #1). Kept for its tooltip's words.
	_booklet_note = Label.new()
	_booklet_note.theme_type_variation = &"PanelNote"
	_booklet_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_booklet_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_booklet_note.clip_text = true
	_booklet_note.self_modulate.a = 0.0
	head.add_child(_booklet_note)
	var shut: Button = _strip_icon("close", "booklet_close", "Close the Booklet",
		"Close the Booklet: the timeline goes back to the step it was on, or shuts if the Booklet opened it")
	shut.custom_minimum_size = Vector2(FoldRailScript.FOLD_SIZE, FoldRailScript.FOLD_SIZE)
	shut.pressed.connect(close_booklet)
	head.add_child(shut)
	# Its sections at its head, as Render's kinds are: the step the timeline
	# is on, and the booklet's page setup, here in the workspace rather than
	# a dialog over it (uxaudit5 #1).
	var kinds := HBoxContainer.new()
	kinds.name = "BookletSections"
	column.add_child(kinds)
	_sections = BwSegmented.row_of(kinds, ["This step", "Page setup"], 0)
	_sections[0].name = "booklet_section_step"
	_sections[0].tooltip_text = "How the step the timeline is on prints: its view, its page, its parts list"
	_sections[0].pressed.connect(show_section.bind("step"))
	_sections[1].name = "booklet_section_setup"
	_sections[1].tooltip_text = "The booklet's paper, margins, colours, cover, header and footer"
	_sections[1].pressed.connect(show_section.bind("setup"))
	_named["booklet_section_step"] = _sections[0]
	_named["booklet_page_setup"] = _sections[1]
	# The track the panel's width, the two side by side: as narrow as its
	# words, the two stood one over the other.
	(kinds.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.name = "BookletBody"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	outer.add_child(scroll)
	var sections := VBoxContainer.new()
	sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(sections)
	_step_section = VBoxContainer.new()
	_step_section.name = "StepSection"
	_step_section.theme_type_variation = &"DialogColumn"
	_step_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sections.add_child(_step_section)
	setup_section = VBoxContainer.new()
	setup_section.name = "SetupSection"
	setup_section.theme_type_variation = &"DialogColumn"
	setup_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	setup_section.visible = false
	sections.add_child(setup_section)
	column = _step_section
	# The step's name, and Name… (stepnames): what a step is comes first.
	var naming_row := HBoxContainer.new()
	naming_row.theme_type_variation = &"ActionRow"
	column.add_child(naming_row)
	_booklet_step_name = Label.new()
	_booklet_step_name.theme_type_variation = &"PanelTitle"
	_booklet_step_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_booklet_step_name.clip_text = true
	_booklet_step_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_booklet_step_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	naming_row.add_child(_booklet_step_name)
	var naming: Button = _strip_button("Name…", &"SecondaryButton", "tag")
	Keymap.tell(naming, "What this step is called (\"Build the cockpit\"): said beside its "
		+ "number here, in Build it and in the booklet ({step_name})")
	naming.pressed.connect(ask_step_name)
	naming_row.add_child(naming)
	_named["steps_name"] = naming
	# What is set for this step, under its name: it stood alone under Show
	# ("as the booklet chooses"), read as a caption of nothing (uxaudit5 #1).
	_look_said = Label.new()
	_look_said.theme_type_variation = &"FieldHelp"
	_look_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_look_said.custom_minimum_size = Vector2(160, 0)
	column.add_child(_look_said)
	_named["booklet_said"] = _look_said
	_looks = column
	_booklet_group(column, "View", [
		["turn_left", "Turn left", "turn_left", "This step's picture with the model turned 45 degrees, and the steps after it until turned again"],
		["turn_right", "Turn right", "rotate", "Turned 45 degrees the other way"],
		["tilt_up", "Higher", "higher", "Seen from 15 degrees higher"],
		["tilt_down", "Lower", "lower", "Seen from 15 degrees lower"],
		["this_view", "This view", "eye", "This step drawn from the angle the window looks from now"],
		["usual_view", "Usual view", "home", "Back to the booklet's usual angle from this step"],
		["zoom_in", "Zoom in", "zoom_in", "Closer in on what this step adds"],
		["zoom_out", "Zoom out", "zoom_out", "Further out"]])
	_booklet_group(column, "Page", [
		["bigger", "Bigger", "bigger", "Drawn larger on the page, so fewer steps share it"],
		["smaller", "Smaller", "smaller", "Drawn smaller on the page"],
		["new_page", "New page", "file_new", "This step at the top of a new page"],
		["alone", "Alone", "page_alone", "This step on a page of its own"]])
	var per := HBoxContainer.new()
	per.theme_type_variation = &"ActionRow"
	column.add_child(per)
	var per_words := Label.new()
	per_words.text = "Steps on a page"
	per_words.theme_type_variation = &"PanelNote"
	per_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	per_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	per.add_child(per_words)
	_per_page = _strip_button("Per page: as fit", &"FramePicker")
	_per_page.tooltip_text = "At most this many steps on a page: as they fit, 1, 2 or 4"
	_per_page.pressed.connect(func() -> void: look_wanted.emit("per_page"))
	per.add_child(_per_page)
	_named["booklet_per_page"] = _per_page
	_booklet_group(column, "Show", [
		["parts", "Parts list", "list", "The box of the parts this step adds"],
		["callout", "Callout", "callout", "The sub-assembly this step puts on built in a box beside it; "
			+ "off, on pages of its own"],
		["highlight", "Outline new", "outline", "The parts each step adds outlined in orange, in the "
			+ "whole booklet"]])
	# Laying the page out by hand is an act, not a thing shown: a button of
	# its own under the toggles, not a fourth among them (uxaudit5 #1).
	var lay_out: Button = _strip_button("Lay out this page…", &"SecondaryButton", "lay_out")
	lay_out.name = "booklet_lay_out"
	lay_out.tooltip_text = ("This step's page by hand: drag its picture, parts list, callout and "
		+ "number, and add words and pictures")
	lay_out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lay_out.pressed.connect(func() -> void: look_wanted.emit("lay_out"))
	column.add_child(lay_out)
	_named["booklet_lay_out"] = lay_out
	# Its foot, under the sections as they scroll, as a dialog's is: Print the
	# one primary, Save as PDF beside it, the booklet's other files under
	# More. Print left the app for a browser tab of its own (uxaudit5 #1);
	# on the web it is printed from the window now (Main.booklet_to).
	var more := MenuButton.new()
	more.name = "booklet_more"
	more.text = "More"
	more.flat = false
	more.theme_type_variation = &"SecondaryButton"
	more.tooltip_text = "The booklet as pictures or a web page, or open to read in a tab of its own"
	var menu: PopupMenu = more.get_popup()
	# Seller's pack: what Rebrickable's MOC sales ask of instructions, in one
	# zip from one press (sellerbook, 12-10; Main._save_seller_pack).
	for item: Array in [["Save pages as PNG", "png"], ["Save as a web page", "html-long-light"],
			["Save as a web page, a step a page", "html-steps-light"], ["Open in a new tab", "tab"],
			["Seller's pack for Rebrickable…", "seller",
				"One zip: the instructions as a PDF, the parts list Rebrickable imports, and a cover picture"]]:
		menu.add_item(tr(str(item[0])))
		menu.set_item_metadata(menu.item_count - 1, item[1])
		if item.size() > 2:
			menu.set_item_tooltip(menu.item_count - 1, tr(str(item[2])))
	menu.index_pressed.connect(func(index: int) -> void:
		booklet_file_wanted.emit(str(menu.get_item_metadata(index))))
	_named["booklet_more"] = more
	var pdf: Button = _strip_button("Save as PDF", &"SecondaryButton", "download")
	pdf.name = "booklet_pdf"
	pdf.tooltip_text = "The booklet as a PDF, every page as it prints, to keep or send"
	pdf.pressed.connect(func() -> void: booklet_file_wanted.emit("pdf"))
	_named["booklet_pdf"] = pdf
	var print_it: Button = _strip_button("Print", &"PrimaryButton", "printer")
	print_it.name = "booklet_print"
	print_it.tooltip_text = "These steps as a printed booklet, pictures and parts included"
	print_it.pressed.connect(func() -> void: export_wanted.emit())
	_named["steps_booklet"] = print_it
	_named["booklet_print"] = print_it
	var foot: BoxContainer = BwDialog.foot([pdf, print_it], more)
	outer.add_child(foot)


## The Booklet's section at its head: "step" (how the step the timeline is
## on prints) or "setup" (the booklet's page setup, its fields made there
## the first time, Shell.page_setup_shown). Leaving Page setup sets the words
## typed there and not yet entered.
func show_section(which: String) -> void:
	if booklet_panel == null:
		return
	var was: String = _section
	_section = which if which in ["step", "setup"] else "step"
	BwSegmented.press_only(_sections[0 if _section == "step" else 1])
	_step_section.visible = _section == "step"
	setup_section.visible = _section == "setup"
	if shell != null and was != _section:
		shell.page_setup_shown(_section == "setup")
	if _section == "step":
		_show_look()


## The Booklet's section shown: "step" or "setup".
func section() -> String:
	return _section


## A group of the Booklet's page tools: its name, then a tool each, its
## picture over its word, four to a row in the tool bar's look (FrameTool).
func _booklet_group(column: VBoxContainer, words: String, tools: Array) -> void:
	var name_label := Label.new()
	name_label.text = words
	name_label.theme_type_variation = &"SectionHeader"
	column.add_child(name_label)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.theme_type_variation = &"FactGrid"
	column.add_child(grid)
	for tool: Array in tools:
		var op: String = tool[0]
		var made := Button.new()
		made.name = "booklet_" + op
		made.theme_type_variation = &"FrameTool"
		made.text = tool[1]
		made.tooltip_text = tool[3]
		made.focus_mode = Control.FOCUS_NONE
		made.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		made.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		made.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		made.expand_icon = false
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		made.custom_minimum_size = Vector2(0, 50)
		made.set_meta(&"picture", StringName(tool[2]))
		_picture_on(made)
		made.theme_changed.connect(_picture_on.bind(made))
		if op in ["new_page", "alone", "parts", "callout", "highlight"]:
			made.toggle_mode = true
			_look_toggles[op] = made
			made.toggled.connect(func(_on: bool) -> void: look_wanted.emit(op))
		else:
			made.pressed.connect(func() -> void: look_wanted.emit(op))
		grid.add_child(made)
		_named["booklet_" + op] = made


## The Booklet's panel open or shut. Open, the timeline comes up with it:
## its tools are for the step the timeline is on. [param opened_timeline]:
## the Booklet opened the timeline to open (Main.toggle_booklet), so its
## close shuts it again ([method close_booklet]).
func show_booklet(open: bool, opened_timeline: bool = false) -> void:
	if booklet_panel == null:
		return
	if open != booklet_panel.visible:
		_booklet_opened_timeline = open and opened_timeline
		_booklet_from = _shown if open else -1
	booklet_panel.visible = open


## The Booklet put away by its × or the tool bar's Booklet: the timeline
## back at the step it stood at as the Booklet opened, and shut again when
## the Booklet opened it, the whole model up as it was (uxaudit7 #3). The
## timeline's own Done shuts both, as it always did ([method stop]).
func close_booklet() -> void:
	if not booklet_open():
		return
	var opened: bool = _booklet_opened_timeline
	var from: int = _booklet_from
	show_booklet(false)
	if not visible:
		return
	_stop_play()
	if from >= 0 and from <= _length() and from != _shown:
		_show(from)
		if not opened:
			stepped.emit()
	if opened:
		stop()


func booklet_open() -> bool:
	return booklet_panel != null and booklet_panel.visible


## The Booklet's head: the step and its page; the step's name.
func _say_booklet() -> void:
	if booklet_panel == null or not booklet_panel.visible:
		return
	var at: Instructions.Step = booklet_step()
	if at == null or _steps.is_empty():
		_booklet_note.text = tr("go to a step on the timeline")
		_booklet_step_name.text = ""
		return
	_booklet_note.text = "Step %d of %d" % [at.number, _steps[-1].number]
	var called: String = at.called()
	_booklet_step_name.text = called if not called.is_empty() else "Step %d" % at.number
	_booklet_step_name.tooltip_text = _booklet_step_name.text


## The follower's line of a desk's or a tablet's bar (a phone's is its five),
## under the row of steps and the step's words: Back, where the build is
## ("Step 5 of 11", words), Next, the step's parts as pictures, Edit steps
## and Done. The row of steps above is the jump: a cell a step, numbered, a
## click on one shows it. Back, Next and Done are the author's row's own,
## moved between the two (_lay_rows): a check or a key pressing one presses
## the one on screen, and nothing an author has is made twice.
func _lay_follow(column: VBoxContainer) -> void:
	_follow_line = HFlowContainer.new()
	_follow_line.add_theme_constant_override("h_separation", 8)
	_follow_line.add_theme_constant_override("v_separation", 4)
	_follow_line.visible = false
	column.add_child(_follow_line)
	column.move_child(_follow_line, _buttons_row.get_index())
	_where = Label.new()
	_where.add_theme_font_size_override("font_size", 14)
	_where.custom_minimum_size = Vector2(96, 0)
	_where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_where.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_where.size_flags_vertical = Control.SIZE_FILL
	# The step's parts as a booklet's callout has them, as a phone's strip:
	# what to find in the pile before Next, the rest of the line theirs.
	_strip_slide = ScrollContainer.new()
	_strip_slide.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_strip_slide.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_strip_slide.mouse_filter = Control.MOUSE_FILTER_PASS
	_strip_slide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip_slide.size_flags_stretch_ratio = 100.0
	_strip = HBoxContainer.new()
	_strip.add_theme_constant_override("separation", 10)
	_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	_strip_slide.add_child(_strip)
	_strip_slide.set_meta(&"for_a_finger", true)
	_named["steps_strip"] = _strip_slide
	# Edit steps, the strip's quiet button with its pencil: the step edits on
	# the strip's right (stepsbar); on a follower's line the author's strip
	# with them, one press.
	_edit_button = _strip_button("Edit steps", &"QuietButton", "pencil")
	_edit_button.toggle_mode = true
	_edit_button.set_pressed_no_signal(_step_edit)
	_edit_button.toggled.connect(_set_editing)
	_named["steps_edit"] = _edit_button
	_ends.add_child(_edit_button)
	_ends.move_child(_edit_button, _close.get_index())
	_laid_as = "author"


## Whether the follower's line is the bar now, not the author's rows.
func _follow_shown() -> bool:
	return _follow_line != null and not _editing


## Whether the model is someone else's, followed: a set from the library
## (its Build it, Make your own version), a copy of a shared or gallery model,
## each credited to whoever made it (ModelStore.credit). A file the person
## opened from their own disk, a set's among them, is theirs to change.
func _someone_elses() -> bool:
	return shell != null and shell.store != null and not shell.store.credit.is_empty()


## Edit steps pressed: the step edits on the strip's right, or Done and back
## to the strip at rest (stepsbar). On a model followed, the follower's line
## and the author's strip with its edits, kept for the next time the bar
## opens on a model of the same kind; where the steps may not be changed (a
## shared model looked at) its More is the author's strip with no edits. A
## follower follows steps, so the follower's line is in the build order or
## the author's, never as made or the history; the find goes with the rows
## it is in. Editing is in an order with steps.
func _set_editing(on: bool) -> void:
	if _following or _compact:
		_editing = on
		_editing_kept["followed" if _following else "own"] = on
	else:
		_editing = true
	_step_edit = on and editable and not _compact
	if not on and _following:
		clear_find()
	if (_step_edit or (not on and _following)) and _mode != 0 and _mode != AUTHORS:
		set_mode(AUTHORS if _authored else 0)
	_lay_rows()
	_fit_strip.call_deferred()
	if visible and not _order.is_empty():
		_show(_shown)


## Whether Edit steps is on: its edits on the strip.
func is_editing_steps() -> bool:
	return _step_edit and not _follow_shown()


## The rows for the bar as it is now: the follower's line, or the author's
## strip at rest or editing (a desk's and a tablet's); a phone's five and
## its More, each as the order showing has it.
func _lay_rows() -> void:
	var stepped: bool = _mode == AUTHORS or _mode == 0
	if _compact:
		_edits.visible = _mode == AUTHORS and editable
		# New step in either order with steps: in the worked-out ones, the
		# first press gives the model them as its own (Shell.change_steps).
		_new_button.visible = stepped and editable
		_new_step_state()
		# The row of steps for the steps a drop changes: the author's, or the
		# worked-out ones of a model that has none of its own yet.
		_row_wanted = editable and (_mode == AUTHORS or (_mode == 0 and not _authored))
		_row.visible = _row_wanted and not _row_folded
		# The booklet follows the build order or the author's steps.
		_looks.visible = stepped and editable
		_find_in_row.visible = stepped
		if not stepped:
			_found_line.visible = false
			if _find_sheet != null:
				_find_sheet.close(BwDialog.Result.DISMISSED)
		return
	var follower: bool = _follow_shown()
	var editing: bool = _step_edit and not follower and editable
	_edit_button.text = tr("Edit steps") if editable else tr("More")
	_edit_button.tooltip_text = ("The step edits on the strip: New step, Merge with next, Move to step…, "
		+ "Delete step, and Earlier, Later, Name the step…, Plan steps and the order in its …") \
		if editable else "Play the build, Start and End, the order and Find a step"
	_edit_button.set_pressed_no_signal(editing if editable else _editing)
	var laid: String = "follower" if follower else "author"
	if laid != _laid_as:
		_laid_as = laid
		_move_shared(follower)
	_follow_line.visible = follower
	_buttons_row.visible = not follower
	# The steps a fingertip tall on a tablet's follower's line, where they are
	# what a finger jumps along; the strip's, its line's height.
	_row.custom_minimum_size.y = (Phone.TARGET * Phone.per_point(get_viewport())
		if Phone.on() and is_inside_tree() else 22.0) if follower else FoldRailScript.FOLD_SIZE
	# The strip at rest, or editing: its edits, its "…" and its Done in place
	# of Edit steps and the timeline's Done; the speed and the find put away
	# while the steps are changed.
	_edit_tag.visible = editing
	_edits.visible = editing
	_new_button.visible = editing and stepped
	# Editing, the transport is Back, Play and Next: Start and End (Home,
	# End) give their room to the edits' words, which at 1440 beside the
	# inspector otherwise went to their pictures alone.
	for name: String in ["steps_start", "steps_end"]:
		(_named[name] as Control).visible = not editing
	_edit_more.visible = editing
	_edit_done.visible = editing
	_edit_button.visible = follower or not editing and (editable or _following)
	_close.visible = follower or not editing
	_speed.visible = not follower and not editing
	# The steps, a tick each, are the strip's scrubber in the orders with
	# steps (and a follower's to jump along); the slider over the bricks in
	# the others.
	_row_wanted = stepped
	_row.visible = _row_wanted and not _row_folded
	_slider_line.visible = not follower or _row_wanted
	_slider.visible = not follower and not stepped
	_caption.visible = not follower
	# A step found by what it places: in the orders that have steps.
	_find_in_row.visible = stepped and not follower and not editing
	if not stepped or follower or editing:
		_found_line.visible = false
	_new_step_state()
	# The edits' words decided before they are laid out, so the row is never
	# wider than the strip for a frame.
	_fit_strip()


## Back, Next, Done and Edit steps into the follower's line, or back where
## the author's strip has them.
func _move_shared(follower: bool) -> void:
	for moved: Control in [_back, _forward, _close, _edit_button, _where, _strip_slide]:
		if moved.get_parent() != null:
			moved.get_parent().remove_child(moved)
	if follower:
		for placed: Control in [_back, _where, _forward, _strip_slide, _edit_button, _close]:
			_follow_line.add_child(placed)
		return
	var transport: Node = _transport[0].get_parent()
	transport.add_child(_back)
	transport.move_child(_back, 1)
	transport.add_child(_forward)
	transport.move_child(_forward, 3)
	_ends.add_child(_edit_button)
	_ends.add_child(_close)
	# Kept in the line, put away with it.
	_follow_line.add_child(_where)
	_follow_line.add_child(_strip_slide)


## The follower's line for the step showing: where the build is, the step's
## name before its parts' words, and its parts' pictures.
func _show_follow() -> void:
	var at: Instructions.Step = current_step()
	if at != null:
		_where.text = "Step %d of %d" % [at.number, _steps[-1].number]
		_name_pieces(at)
	elif not _steps.is_empty():
		_where.text = tr("%d steps") % _steps[-1].number
	_lay_strip()


## The step's name first, where it has one, in the words and beside the
## pictures alike.
func _name_pieces(at: Instructions.Step) -> void:
	if at.called().is_empty():
		return
	var name: String = at.shortened_name(NAME_SHOWN)
	_pieces_said = name + " · " + _pieces_said
	_pieces_aside = name + (" · " + _pieces_aside if not _pieces_aside.is_empty() else "")


## The step's parts said once: where the pictures show them, the line says
## only what they cannot and the words are the pictures' tip and accessible
## name; elsewhere the line says the words. Hidden when it has nothing to say
## beside the pictures, the room the model's.
func _say_pieces() -> void:
	if _pieces == null:
		return
	var pictured: bool = _strip != null and _strip_slide.visible and _strip.get_child_count() > 0
	_pieces.text = _pieces_aside if pictured else _pieces_said
	_pieces.tooltip_text = _pieces_said
	# On a short window's one line, folded into Parts with the pictures: the
	# words are the step's number's tip and the row's name then.
	var folded: bool = _one_line and not _parts_on_short
	_pieces.visible = not (pictured and _pieces_aside.is_empty()) and not folded
	# The strip says them in its caption's and its steps' tooltips, its one
	# row of controls under its scrubber (stepsbar); the follower's line under
	# its steps, as before.
	if not _compact:
		_caption.tooltip_text = _pieces_said
		if not _follow_shown():
			_pieces.visible = false
	if _strip_slide != null:
		_strip_slide.tooltip_text = _pieces_said if pictured else ""
		_strip_slide.accessibility_name = _pieces_said if pictured else ""
	if _row != null and _compact:
		_row.accessibility_description = _pieces_said if folded else ""


## The five a fingertip each and their words in points, the row of steps a
## finger's height, the parts' pictures a size to pick from: as the window's
## points to the unit are now (a phone turned, a browser's zoom).
func _fit_compact() -> void:
	if not _compact or not is_inside_tree():
		return
	var pt: float = Phone.per_point(get_viewport())
	var least: float = Phone.TARGET * pt
	for name: String in ["steps_back", "steps_at", "steps_next", "steps_parts", "steps_more"]:
		var button: Button = _named[name]
		button.custom_minimum_size = Vector2(0.0 if button == _at_button else least, least)
		button.add_theme_font_size_override("font_size", roundi(15.0 * pt))
		# The theme's faces, light or dark: Next the app's primary (its one
		# yellow, what a follower presses most), the rest secondary. They
		# were drawn by hand, white on a dark the bar kept in the light theme,
		# Next the only blue button in the app (uxaudit6 #3). Off at the last
		# step, Next is as faint as any off (APP_UX13 #1). Made a fingertip:
		# the theme's box with its corners and sides in the phone's points.
		button.theme_type_variation = &"PrimaryButton" if button == _named["steps_next"] \
			else &"SecondaryButton"
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			button.remove_theme_stylebox_override(state)
			var made: StyleBox = button.get_theme_stylebox(state)
			var face: StyleBox = made.duplicate() if made != null else StyleBoxEmpty.new()
			var flat := face as StyleBoxFlat
			if flat != null:
				flat.set_corner_radius_all(roundi(8.0 * pt))
				if flat.border_width_left > 0:
					flat.set_border_width_all(maxi(1, roundi(pt)))
			face.content_margin_left = 10.0 * pt
			face.content_margin_right = 10.0 * pt
			button.add_theme_stylebox_override(state, face)
	_pieces.add_theme_font_size_override("font_size", roundi(13.0 * pt))
	# The row of steps a selection is dropped on, where the studio shows it:
	# a fingertip tall, to drop on and to scrub along.
	_row.custom_minimum_size = Vector2(0, least)
	_fitted_across = size.x
	_fit_thumbs(pt)
	_lay_strip()
	_fit_at_words.call_deferred()


## The bar's width when the five were last fitted, for its own resizing to
## fit them again only when it is another width.
var _fitted_across: float = -1.0


## The bar's width inside its margins, in units: what it is laid in (Simple's
## room for it beside the tray on a phone on its side, its holder's "across":
## a container grows to the bar's least width, so its size cannot say the
## room once the bar is wider than it), at most the window's. A holder in a
## row (the studio's model column) is offered the row's width less what the
## others in it take at the least, whatever it has grown to: at 844 x 390,
## 150%, German, the five in words grew the model column under the phone's
## rail, its size then said they fitted, and More was half under the rail.
func _bar_across() -> float:
	var wide: float = get_viewport().get_visible_rect().size.x
	var holder: Control = get_parent() as Control
	if holder != null and holder.has_meta("across"):
		wide = minf(wide, float(holder.get_meta("across")))
	elif holder != null and holder.size.x > 0.0:
		wide = minf(wide, minf(holder.size.x, _offered_in_row(holder)))
	return wide - get_theme_stylebox("panel").get_minimum_size().x


## The width [param holder]'s row offers it: the row's (at most the
## window's) less the least of each other one shown in it and the gaps; no
## less than nothing. Its own width where it is in no row.
static func _offered_in_row(holder: Control) -> float:
	var row := holder.get_parent() as HBoxContainer
	if row == null:
		return holder.size.x
	var left: float = minf(row.size.x, row.get_viewport_rect().size.x)
	var shown: int = 0
	for child: Node in row.get_children():
		var other := child as Control
		if other == null or not other.visible or other.top_level:
			continue
		shown += 1
		if other != holder:
			left -= other.get_combined_minimum_size().x
	left -= float(row.get_theme_constant("separation")) * maxf(shown - 1, 0)
	return maxf(left, 0.0)


## The five fitted again to the room the bar's holder gives it (Simple's,
## when the tray or the window moves it).
func fit_room() -> void:
	_fit_compact()


## Whether the window is a short one (SHORT_DOWN), [param pt] units to the point.
func _short(pt: float) -> bool:
	return get_viewport().get_visible_rect().size.y / maxf(pt, 0.001) < SHORT_DOWN


## Whether the bar's holder wants it a line whatever the window's height:
## Simple's slot on a phone held upright (uprightfit). Its rows of strip,
## parts, words and five were 161 of the 218 to 547 points a set's steps
## left the model at 390 x 844; as a line, the step's parts and words under
## Parts, it is 50.
func _held_as_line() -> bool:
	var holder: Node = get_parent()
	return holder != null and bool(holder.get_meta(&"one_line", false))


## The row of steps on the five's line, first on it ([param with_row]; else
## folded into the step's number), and that line over the step's parts and
## words; or, [param on] false, the row over them all as a phone held
## upright has it. Parts reads the switch kept for each.
func _lay_one_line(on: bool, pt: float, with_row: bool) -> void:
	var thumb: HBoxContainer = _named.get("steps_thumb_row")
	if thumb == null or _row == null:
		return
	_row.custom_minimum_size.x = ROW_LEAST * pt if with_row else 0.0
	_row_folded = on and not with_row
	_row.visible = _row_wanted and not _row_folded
	# The row takes what the five leave; upright, or with no row on the line,
	# the step's number does.
	_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL if on else Control.SIZE_FILL
	_at_button.size_flags_horizontal = Control.SIZE_FILL if on and not _row_folded \
		else Control.SIZE_EXPAND_FILL
	# A line's panel slimmer: 7 units over and under the five were 9 points of
	# 189 at 667 x 375 and 150%.
	var backing := get_theme_stylebox("panel") as StyleBoxFlat
	if backing != null:
		BwTheme.room(backing, SIDE_TOP, 3 if on else 7, SIDE_BOTTOM, 3 if on else 7)
	if on == _one_line:
		return
	_one_line = on
	var column: Container = thumb.get_parent() as Container
	_row.get_parent().remove_child(_row)
	if on:
		thumb.add_child(_row)
		thumb.move_child(_row, 0)
		column.move_child(thumb, 0)
	else:
		column.add_child(_row)
		column.move_child(_row, 0)
		column.move_child(thumb, -1)
	_parts_button.set_pressed_no_signal(_parts_on_short if on else _parts_on)
	_parts_in_more.set_pressed_no_signal(_parts_on_short if on else _parts_on)
	_strip_key = ""
	_lay_strip()


## What Back, Next and More say where their words do not fit: Parts shows
## its picture then.
const THUMB_SIGNS := {"steps_back": "‹", "steps_next": "›", "steps_more": "…"}
const THUMB_WORDS := {"steps_back": "Back", "steps_next": "Next", "steps_parts": "Parts",
	"steps_more": "More"}


## The five in the window's width, never wider: each a fingertip, or wider
## for its words, where all five fit so with the step's number at its
## shortest; else Back, Next, Parts and More by their signs (‹ › … and the
## parts' picture), each an equal share of what the number leaves at its
## shortest, at most a fingertip, their words kept as each one's name and
## tip. All four change together, so the row never reads half in words, and
## the number is never cut. At 150% on a 320 phone, or in French on one, the
## row was up to 353 units in a window of 232 to 348, and the window's
## column as wide with it (wide150); in five equal shares "1/5" was cut to
## "1/" (wide150b).
func _fit_thumbs(pt: float) -> void:
	var thumb: HBoxContainer = _named.get("steps_thumb_row")
	if thumb == null:
		return
	var least: float = Phone.TARGET * pt
	# What a fingertip takes on the line: the row lays each button out to
	# whole units (three of 56.3 took 171 at 667 x 375 and 150%).
	var whole: float = ceilf(least)
	var gap: float = float(thumb.get_theme_constant("separation"))
	# The line's room as at the panel's own sides, 12 units each (they may
	# have given way below on a tight line).
	var backing := get_theme_stylebox("panel") as StyleBoxFlat
	var across: float = _bar_across()
	if backing != null:
		across += backing.content_margin_left + backing.content_margin_right - SIDES * 2.0
	var line_room: float = across
	var font: Font = _at_button.get_theme_font("font")
	var font_size: int = _at_button.get_theme_font_size("font_size")
	# Back's margins: the step's number's own are taken in on a tight line.
	var margins: float = (_named["steps_back"] as Button).get_theme_stylebox("normal").get_minimum_size().x
	var one_line: bool = _short(pt) or _held_as_line()
	# On a short window's line the step's number is a fingertip at the least
	# too: beside the row it took no width and read nothing (20 points).
	var number: float = ceilf(margins + font.get_string_size(_at_button.atr(_at_words[-1]),
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	if one_line:
		number = maxf(number, least)
	var wanted: float = gap * 4.0 + number
	for name: String in THUMB_WORDS:
		var said: String = _at_button.atr(str(THUMB_WORDS[name]))
		wanted += maxf(least, ceilf(margins + font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size).x))
	# A short window's: the row of steps on the five's line, ROW_LEAST at the
	# least, where the five fit beside it in words or by their signs, each a
	# fingertip; the rest of the line the five's to share as before.
	# Where even the five by their signs leave the row less, it folds into the
	# step's number (Go to a step: every step, to tap one) and the five are
	# the line.
	var row_room: float = ROW_LEAST * pt + gap
	var with_row: bool = one_line and (wanted + row_room <= across
		or gap * 4.0 + number + whole * 4.0 + row_room <= across)
	if with_row:
		across -= row_room
	_lay_one_line(one_line, pt, with_row)
	# Where even four signs a fingertip each leave the line too little for
	# the step's number, Parts goes into More's sheet: every target a
	# fingertip, none under the tray.
	_parts_folded = one_line and gap * 4.0 + number + whole * 4.0 > across
	_parts_button.visible = not _parts_folded
	_parts_in_more.visible = _parts_folded
	var buttons: int = 3 if _parts_folded else 4
	var words: bool = wanted <= across
	var each: float = least if words \
		else minf(least, floorf((across - gap * buttons - number) / buttons))
	if not words:
		# A sign wider than its share ("…" at 150%) keeps its own width, and
		# the rest share what it leaves: in equal shares the row was a unit
		# wider than the window (wide150b).
		var held: float = 0.0
		var sharing: int = buttons
		for name: String in THUMB_SIGNS:
			var sign: float = ceilf(margins + font.get_string_size(str(THUMB_SIGNS[name]),
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
			if sign > each:
				held += sign
				sharing -= 1
		if sharing < buttons:
			each = minf(least, floorf((across - gap * buttons - number - held) / sharing))
	if one_line:
		# A fingertip each on a short window's line; the step's number takes
		# what the line has over (clipped to its shortest words, still a
		# fingertip: Go to a step).
		each = least
	for name: String in THUMB_WORDS:
		var button: Button = _named[name]
		button.custom_minimum_size.x = each
		button.accessibility_name = str(THUMB_WORDS[name])
		if name == "steps_parts":
			# The picture the phone's own Parts has, as tall as the share
			# leaves inside the button's margins.
			button.text = str(THUMB_WORDS[name]) if words else ""
			button.icon = null if words else Icons.icon_for(Toolbar.TOOLS + "build.svg",
				clampf(each - margins - 2.0, 8.0, 20.0 * pt), Icons.density(self))
			button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			button.text = str(THUMB_WORDS[name]) if words else str(THUMB_SIGNS[name])
	var side: float = margins * 0.5
	if one_line:
		_at_button.custom_minimum_size.x = maxf(least, floorf(minf(number, across - gap * buttons - whole * buttons)))
		# Its margins taken in where its shortest words would be cut: "11/11"
		# read "11/" at 667 x 375 and 150%.
		var said: float = font.get_string_size(_at_button.atr(_at_words[-1]), HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size).x
		side = clampf(floorf((_at_button.custom_minimum_size.x - said) * 0.5), 2.0 * pt, side)
	else:
		_at_button.custom_minimum_size.x = 0.0 if words else number
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var face := _at_button.get_theme_stylebox(state) as StyleBoxFlat
		if face != null:
			BwTheme.room(face, SIDE_LEFT, side, SIDE_RIGHT, side)
	# What the panel holds, as laid, still wider than its line (a fingertip
	# each and their gaps more than a narrow window's room): its sides give
	# way, to 2 units at the least, and nothing goes under the tray.
	if backing == null:
		return
	var sides: float = SIDES
	if one_line:
		var held: float = 0.0
		for child: Node in get_children():
			var inside := child as Control
			if inside != null and inside.visible and not inside.top_level:
				held = maxf(held, inside.get_combined_minimum_size().x)
		if held > line_room:
			sides = maxf(2.0, floorf(SIDES - (held - line_room) * 0.5))
	BwTheme.room(backing, SIDE_LEFT, sides, SIDE_RIGHT, sides)


## What the step's number button says: the whole of it where it fits, else
## shorter ("Step 12 of 35", "12 of 35", "12/35").
var _at_words: Array[String] = ["", "", ""]


func _fit_at_words() -> void:
	if _at_button == null:
		return
	var font: Font = _at_button.get_theme_font("font")
	var font_size: int = _at_button.get_theme_font_size("font_size")
	var room: float = _at_button.size.x - _at_button.get_theme_stylebox("normal").get_minimum_size().x
	for words: String in _at_words:
		if font.get_string_size(_at_button.tr(words), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= room:
			_at_button.text = words
			return
	_at_button.text = _at_words[-1]


## The five's words for the place showing.
func _show_compact() -> void:
	var at: Instructions.Step = current_step()
	if at != null:
		var last: int = _steps[-1].number
		_at_words = ["Step %d of %d" % [at.number, last], "%d of %d" % [at.number, last],
			"%d/%d" % [at.number, last]]
		# The build done, said where Next goes off: Done itself is in More.
		if _shown >= _length():
			_at_words = ["Done · step %d of %d" % [at.number, last], "Done · %d of %d" % [at.number, last],
				"%d/%d" % [at.number, last]]
		_name_pieces(at)
	elif (_mode == 0 or _mode == AUTHORS) and not _steps.is_empty():
		var steps: int = _steps[-1].number
		_at_words = ["%d steps" % steps, "%d steps" % steps, str(steps)]
	else:
		_at_words = ["%d of %d" % [_shown, _length()], "%d of %d" % [_shown, _length()],
			"%d/%d" % [_shown, _length()]]
	_at_button.tooltip_text = _caption.text
	# The number's shortest words are what the four signs leave room for.
	_fit_thumbs(Phone.per_point(get_viewport()))
	_fit_at_words()
	_lay_strip()


## The step's parts as a booklet's callout has them: a picture of each part
## in its colour, how many beside it, the most first. None at the start, in
## the orders with no steps, or with Parts off; a step that puts on a
## finished sub-assembly shows the parts that go on beside it. The words then
## said once (_say_pieces).
func _lay_strip() -> void:
	_lay_pictures()
	_say_pieces()


func _lay_pictures() -> void:
	if _strip == null:
		return
	# Laid again only for another step: playback shows a brick a frame.
	var at: Instructions.Step = _said_step()
	# A phone's Parts switch; a desk's or a tablet's pictures are the
	# follower's line's own, shown with it.
	var wanted: bool = _parts_switch() if _compact else _follow_shown()
	var key: String = "%s|%s|%s|%.3f" % [at.get_instance_id() if at != null else 0, wanted, visible,
		Phone.per_point(get_viewport()) if is_inside_tree() else 1.0]
	if key == _strip_key:
		return
	_strip_key = key
	for child: Node in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()
	_tiles.clear()
	var lots: Array[Dictionary] = []
	if wanted and at != null and visible:
		lots = step_lots_of(at)
	_strip_slide.visible = not lots.is_empty()
	if lots.is_empty():
		if thumbnails != null:
			thumbnails.watch(self, [] as Array[ThumbTile])
		return
	var pt: float = Phone.per_point(get_viewport()) if is_inside_tree() else 1.0
	for lot: Dictionary in lots:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", roundi(2.0 * pt))
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.tooltip_text = "%d × %s, %s" % [int(lot["count"]), lot["name"], lot["colour_name"]]
		var tile := ThumbTile.new(str(lot["part"]), int(lot["colour"]))
		# The picture and its ground (_picture_ground) PICTURE points square.
		tile.custom_minimum_size = Vector2.ONE * (PICTURE - 6.0) * pt
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		var ready: Texture2D = thumbnails.peek(tile.part_id, tile.color_code) if thumbnails != null else null
		if ready != null:
			tile.show_picture(ready, false)
		else:
			ThumbTile.sketch_for(tile, thumbnails)
		# Each picture on a booklet callout's pale card, as Build it's parts
		# are: on the bar's near-black a black part was not seen at all
		# (instructions-follow, captions 12-08), in the light theme a white one.
		var well := PanelContainer.new()
		well.mouse_filter = Control.MOUSE_FILTER_PASS
		well.add_theme_stylebox_override("panel", _picture_ground(pt))
		well.add_child(tile)
		cell.add_child(well)
		var count := Label.new()
		count.text = "%dx" % int(lot["count"])
		count.add_theme_font_size_override("font_size", roundi(15.0 * pt))
		count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.add_child(count)
		# Sized here in points, not grown again as the bar's desktop sizes are.
		for sized: Control in [cell, well, tile, count]:
			sized.set_meta(&"for_a_finger", true)
		_strip.add_child(cell)
		_tiles.append(tile)
	# One whole part and its count at the least, where the window leaves that
	# much: the follower's line is a flow, and the strip, asking for nothing,
	# was given what the buttons before it left: at 150% in Spanish a brick
	# and the "1" of its "1x" (wide366). A phone's strip has a row of its own.
	if not _compact:
		var cell_wide: float = 0.0
		for cell: Node in _strip.get_children():
			cell_wide = maxf(cell_wide, ceilf((cell as Control).get_combined_minimum_size().x))
		var room: float = floorf(LaidOut.offered(_strip_slide))
		_strip_slide.custom_minimum_size.x = minf(cell_wide, room) if room > 0.0 else cell_wide
	if thumbnails != null:
		_watch_tiles()


## A part picture's ground on the bar, [param pt] window units to the point:
## Build it's callout card (BwTheme.CALLOUT_GROUND), round each picture.
static func _picture_ground(pt: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = BwTheme.CALLOUT_GROUND
	box.border_color = BwTheme.CALLOUT_EDGE
	box.set_border_width_all(maxi(1, roundi(pt)))
	box.set_corner_radius_all(roundi(6.0 * pt))
	# Its line inside the room round the picture: 3 points each side.
	box.set_content_margin_all(roundi(3.0 * pt))
	return box


## The pictures asked for once the step itself is drawn, as Build it's are.
func _watch_tiles() -> void:
	_tiles_laid += 1
	var laid: int = _tiles_laid
	await RenderingServer.frame_post_draw
	if laid == _tiles_laid and thumbnails != null and is_instance_valid(self):
		thumbnails.watch(self, _tiles if visible else ([] as Array[ThumbTile]))


var _tiles_laid: int = 0
## The step, the switch and the size the strip was last laid for.
var _strip_key: String = ""


## [param at]'s parts, one entry a part in a colour, the most first, as Build
## it's callout lists them: {"part", "colour", "count", "name", "colour_name"}.
func step_lots_of(at: Instructions.Step) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if at == null or _world == null or _library == null:
		return out
	var counts: Dictionary = {}
	for brick_id: int in at.brick_ids:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		if brick == null or _scenery.has(brick_id):
			continue
		var key: String = "%s|%d" % [brick.part_id, brick.color_code]
		if not counts.has(key):
			var info: PartLibrary.PartInfo = _library.parts.get(brick.part_id)
			var name: String = PartWords.shown(info.name, brick.part_id) if info != null else brick.part_id
			counts[key] = {"part": brick.part_id, "colour": brick.color_code, "count": 0,
				"name": name, "colour_name": PartWords.colour_shown(_library.color(brick.color_code))}
		counts[key]["count"] = int(counts[key]["count"]) + 1
	for lot: Dictionary in counts.values():
		out.append(lot)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["count"]) != int(b["count"]):
			return int(a["count"]) > int(b["count"])
		return str(a["name"]) < str(b["name"]))
	return out


## What the strip shows, for a check: its pictures, and how many are drawn.
func parts_state() -> Dictionary:
	var drawn: int = 0
	for tile: ThumbTile in _tiles:
		if is_instance_valid(tile) and tile.state == ThumbTile.State.READY:
			drawn += 1
	return {"on": _parts_switch(), "pictures": _tiles.size() if _strip_slide != null and _strip_slide.visible else 0,
		"drawn": drawn}


## More: the rest of the bar, in a sheet from the foot.
func open_more() -> void:
	if _more_sheet != null:
		return
	var slide: ScrollContainer = _more_box.get_parent() as ScrollContainer
	if slide == null:
		slide = ScrollContainer.new()
		slide.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		slide.add_child(_more_box)
		_more_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Half the screen, the model above it: sized by what the box asked for,
	# the sheet was 40 points tall the first time, its rows laid out only
	# once shown, and held the slider alone (ux15's walk, p18). No width: the
	# sheet's rows wrap at the width the sheet is. Asked 90% of the window
	# in its units, in a sheet that draws by the point (735 units across 390
	# points), the sheet stood about 680 points wide on a 390 phone, Start
	# off its left and Instructions off its right (stepsheet).
	slide.custom_minimum_size = Vector2(0.0, floorf(_sheet_room().y * 0.5))
	_more_sheet = _sheet_of(slide, "Steps", 560.0)
	_more_sheet.answered.connect(func(_said: BwDialog.Result) -> void: _more_sheet = null)


func _close_more() -> void:
	if _more_sheet != null:
		_more_sheet.close(BwDialog.Result.DISMISSED)


## The window's room in the units of a sheet made now (BwDialog.room_size):
## a sheet draws by the point (BwTheme.surface_scale), so what is put in it
## is sized in points, never in this bar's units (Phone.per_point).
func _sheet_room() -> Vector2:
	return get_viewport().get_visible_rect().size / BwTheme.surface_scale_now()


## [param content], a part of this bar kept between showings, shown in a
## BwDialog titled [param title] (a BwSheet on a phone) with no answers but
## its ×, Escape and a drag down; taken back out as the dialog goes, so the
## next showing has it again. The engine's grey dialog held it before, with
## a Close at its foot beside the window's own ×. [param wide]: its width at
## most where it stands as a dialog (a phone on its side), in its units; a
## sheet is the window's width.
func _sheet_of(content: Control, title: String, wide: float = 440.0) -> BwDialog:
	var sheet: BwDialog = BwDialog.create(shell if shell != null else self as Node, title, "", "")
	sheet.width = wide
	if content.get_parent() != null:
		content.get_parent().remove_child(content)
	var body: VBoxContainer = sheet.body()
	body.add_child(content)
	# Its children have left the tree by now, and the dialog is about to be
	# freed with whatever it still holds.
	sheet.tree_exiting.connect(func() -> void:
		if content.get_parent() == body:
			body.remove_child(content))
	sheet.ask()
	return sheet


## Go to a step: every step's number, a tap each, the one showing lit. A
## step built in a callout is gone to at the first of its own steps. A long
## model's steps come GO_RUN at a time, its runs chips over them ("51-100"),
## the run with the step showing first: Orthanc's thousand chips made at once
## took a phone's frame for themselves.
func open_go_to() -> void:
	if _steps.is_empty() or _step_ends.is_empty():
		if _compact:
			open_more()
		return
	if _go_sheet != null:
		return
	if _go_grid == null:
		var column := VBoxContainer.new()
		_go_runs = HFlowContainer.new()
		column.add_child(_go_runs)
		var slide := ScrollContainer.new()
		slide.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		# The chips wrap at the width the sheet is, and the list is as tall
		# as they are laid out, up to half the window (_fit_go_slide). A grid
		# of columns worked out of the window in this bar's units stood about
		# 680 points wide on a 390 phone, and four of its 96-point chips a row
		# off the screen (stepsheet).
		_go_grid = HFlowContainer.new()
		_go_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_go_grid.minimum_size_changed.connect(_fit_go_slide)
		slide.add_child(_go_grid)
		column.add_child(slide)
	_go_first.clear()
	_go_numbers.clear()
	for index: int in _steps.size():
		var number: int = _steps[index].number
		if not _go_first.has(number):
			_go_first[number] = index
			_go_numbers.append(number)
	var lit: Instructions.Step = current_step()
	var at: int = maxi(0, _go_numbers.find(lit.number)) if lit != null else 0
	_go_from = at - at % GO_RUN if _go_numbers.size() > GO_RUN + GO_RUN / 5 else 0
	_lay_go_runs()
	_lay_go_chips()
	_go_sheet = _sheet_of(_go_runs.get_parent() as Control, "Go to a step")
	_go_sheet.answered.connect(func(_said: BwDialog.Result) -> void: _go_sheet = null)


## The runs' chips, the one shown lit; none on a model short enough for one.
func _lay_go_runs() -> void:
	for child: Node in _go_runs.get_children():
		_go_runs.remove_child(child)
		child.queue_free()
	# In the sheet's units, a point each (_sheet_room).
	_go_runs.add_theme_constant_override("h_separation", GO_GAP)
	_go_runs.add_theme_constant_override("v_separation", GO_GAP)
	_go_runs.visible = _go_numbers.size() > GO_RUN + GO_RUN / 5
	if not _go_runs.visible:
		return
	for from: int in range(0, _go_numbers.size(), GO_RUN):
		var to: int = mini(from + GO_RUN, _go_numbers.size()) - 1
		var run := Button.new()
		run.text = "%d-%d" % [_go_numbers[from], _go_numbers[to]]
		run.focus_mode = Control.FOCUS_NONE
		run.toggle_mode = true
		run.set_pressed_no_signal(from == _go_from)
		run.custom_minimum_size = Vector2(0, Phone.TARGET)
		run.add_theme_font_size_override("font_size", 15)
		run.set_meta(&"for_a_finger", true)
		var first: int = from
		run.pressed.connect(func() -> void:
			_go_from = first
			_lay_go_runs.call_deferred()
			_lay_go_chips.call_deferred())
		_go_runs.add_child(run)


## The steps of the run shown, a chip each, the one showing lit.
func _lay_go_chips() -> void:
	for child: Node in _go_grid.get_children():
		_go_grid.remove_child(child)
		child.queue_free()
	_go_chips.clear()
	# In the sheet's units, a point each (_sheet_room).
	var chip_size: float = Phone.TARGET + 8.0
	_go_grid.add_theme_constant_override("h_separation", GO_GAP)
	_go_grid.add_theme_constant_override("v_separation", GO_GAP)
	var lit: Instructions.Step = current_step()
	var last: int = _steps[-1].number
	var upto: int = mini(_go_from + GO_RUN, _go_numbers.size()) if _go_runs.visible else _go_numbers.size()
	for k: int in range(_go_from, upto):
		var number: int = _go_numbers[k]
		var index: int = _go_first[number]
		var chip := Button.new()
		chip.text = str(number)
		chip.focus_mode = Control.FOCUS_NONE
		chip.toggle_mode = true
		chip.set_pressed_no_signal(lit != null and lit.number == number)
		chip.custom_minimum_size = Vector2(chip_size, chip_size)
		chip.add_theme_font_size_override("font_size", 16)
		chip.tooltip_text = _steps[index].caption(last)
		chip.set_meta(&"for_a_finger", true)
		chip.pressed.connect(func() -> void:
			_show_cell(index)
			stepped.emit()
			if _go_sheet != null:
				_go_sheet.close(BwDialog.Result.PRIMARY))
		_go_grid.add_child(chip)
		_go_chips[number] = chip
	_fit_go_slide()
	# The step showing in sight.
	var shown: Variant = _go_chips.get(lit.number if lit != null else -1)
	if shown is Control:
		(_go_grid.get_parent() as ScrollContainer).ensure_control_visible.call_deferred(shown)


## The go-to list as tall as its chips are laid out at the sheet's width, up
## to half the window, where it scrolls. Asked again as they wrap anew.
func _fit_go_slide() -> void:
	var slide: ScrollContainer = _go_grid.get_parent() as ScrollContainer
	if slide == null:
		return
	var tall: float = minf(_go_grid.get_combined_minimum_size().y, floorf(_sheet_room().y * 0.5))
	if absf(slide.custom_minimum_size.y - tall) > 0.5:
		slide.custom_minimum_size = Vector2(0.0, tall)


## The go-to sheet's button for step [param number], while it is open.
func go_to_step_control(number: int) -> Control:
	if _go_sheet == null:
		return null
	return _go_chips.get(number) as Control


## A thumb drawn along the bar turns the page, left for Next and right for
## Back, as Build it's bars do; across, and far enough, so a tap that wobbles
## is still a tap. Not on the row of steps, which a drag scrubs, nor on the
## parts' pictures, which slide. Read before the buttons have it: a swipe
## that ends on the button it began on is no press of it.
func _input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	# A right click anywhere on the bar: the menu on a step, for the step
	# showing (Commands.CONTEXT's "step"), as the timeline of every video
	# and animation program has one. Not in Simple, whose bar is its own.
	if button != null and button.button_index == MOUSE_BUTTON_RIGHT and not button.pressed \
			and shell != null and is_visible_in_tree() and not Phone.on() \
			and _lands_here(button.position):
		get_viewport().set_input_as_handled()
		shell.open_context(button.position, "step")
		return
	if not _compact or not visible:
		return
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_swipe_from = button.position if _swipes_at(button.position) else Vector2(-1, -1)
			return
		if _swipe_from.x < 0.0:
			return
		var moved: Vector2 = button.position - _swipe_from
		_swipe_from = Vector2(-1, -1)
		var reach: float = SWIPE * Phone.per_point(get_viewport())
		if absf(moved.x) < reach or absf(moved.x) < absf(moved.y) * 1.5:
			return
		get_viewport().set_input_as_handled()
		_let_go_of_presses()
		if moved.x < 0.0:
			step_forward()
		else:
			step_back()


## Whether a press at [param point] lands on the bar: in it, with nothing
## drawn over it there. Over the bar's foot, a phone's page laid out by hand
## (PageEditor, the whole window) took a drag that ran a little more across
## than down as the bar's swipe: the timeline stepped and the page never
## heard the finger lift, so no arrow was drawn (uxaudit J3).
func _lands_here(point: Vector2) -> bool:
	if not get_global_rect().has_point(point):
		return false
	if not front_at.is_valid():
		return true
	var hit: Control = front_at.call(point)
	return hit != null and (hit == self or is_ancestor_of(hit))


func _swipes_at(point: Vector2) -> bool:
	if not _lands_here(point):
		return false
	for away: Control in [_row, _strip_slide]:
		if away != null and away.is_visible_in_tree() and away.get_global_rect().has_point(point):
			return false
	return true


## The press a swipe began on a button let go of, unpressed: the release that
## would have pressed it was the swipe's.
func _let_go_of_presses() -> void:
	var row: Control = _named.get("steps_thumb_row")
	if row == null:
		return
	for child: Node in row.get_children():
		var pressed := child as BaseButton
		if pressed != null and not pressed.disabled:
			pressed.disabled = true
			pressed.disabled = false


## What a model's steps are, as a key to keep the step it was left at by:
## the same model opened again lays out the same steps (Instructions.plan),
## in this run or the next (hash of strings and numbers, the same each run).
func _kept_key() -> String:
	if _key_now.is_empty():
		var parts: Array = []
		for step: Instructions.Step in _steps:
			parts.append(step.parts)
		_key_now = "%d|%d|%d|%d" % [_mode, _steps.size(), _order.size(), hash(parts)]
	return _key_now


## The place the steps of the model showing were left at, 0 for none kept.
func _kept_place() -> int:
	return int((ShellPrefs.value("steps_at") as Dictionary).get(_kept_key(), 0))


## The place showing written to the settings, for the same model's steps
## opened again to come back there ([method start]); the oldest let go past
## [constant KEPT_MODELS]. Only in the orders that have steps, as before.
## A step between the first and the last: at the first the steps open there
## anyway, and a build left at its end is done, opened again at step 1 as a
## booklet is. Nor is the end a place the person chose as often as not: a
## shared model to look at, and back from Build, the bar is put there
## (Main._view_shared, _build_left), and a set looked at and then made one's
## own opened at "Step 11 of 11" (APP_UX13 #1). A model opened to look at
## keeps it for the visit alone: the visitor's settings are neither read nor
## written (ShellPrefs.frozen), and the steps put away and opened again came
## back at step 1 (ux15_phone's p15_11).
func _keep_place() -> void:
	_keep_due = false
	if _steps.is_empty() or _order.is_empty() \
			or _step_ends.is_empty() or not (_mode == 0 or _mode == AUTHORS):
		return
	var key: String = _kept_key()
	var kept: Dictionary = (ShellPrefs.value("steps_at") as Dictionary).duplicate()
	var middle: bool = _shown > _step_ends[0] and _shown < _length()
	if int(kept.get(key, -1)) == _shown or (not middle and not kept.has(key)):
		return
	# Moved to the end, as the latest: the oldest are the first let go.
	kept.erase(key)
	if middle:
		kept[key] = _shown
	while kept.size() > KEPT_MODELS:
		kept.erase(kept.keys()[0])
	ShellPrefs.put("steps_at", kept)


## [method _keep_place] once a second at most while the timeline moves.
func _keep_soon() -> void:
	if _keep_due or not is_inside_tree():
		return
	_keep_due = true
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		var due: bool = _keep_due
		_keep_due = false
		if due and visible:
			_keep_place())


## Words, not symbols.
##
## These were ❮ ▶ ❚❚ ✕, which the desktop found in a system font and the
## browser did not — there is no fallback there, so every one of them
## rendered as a missing-glyph box. A box reads as something broken; a
## word reads as what it does, and "Play" is not less clear than a
## triangle.
func _button(label: String, tip: String) -> Button:
	var button := Button.new()
	button.text = label
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(52, 0)
	# The theme's secondary button, light or dark (stepsbar): each had a
	# face drawn by hand, white on the dark it assumed, and read dark in the
	# light theme. Off (Next at the last step) the theme's disabled face.
	button.theme_type_variation = &"SecondaryButton"
	return button


## Work out the build order for what is in the world and show the first
## step. Returns false when there is nothing to step through, or when it
## was cancelled or stopped before it was worked out.
##
## A slice at a time, with the status bar saying how far it has got
## (Working): on Orthanc the order is seconds of work in a browser, and it
## held the page on one frame with nothing on screen to say so.
func start(world: BrickWorld, library: PartLibrary,
		scenery: Dictionary = {}, resume: bool = false) -> bool:
	if _job != null:
		return false
	_library = library
	_world = world
	_scenery = scenery
	if not world.reveal_ended.is_connected(_on_reveal_ended):
		world.reveal_ended.connect(_on_reveal_ended)
	# A model with its author's steps opens in them; one without has none
	# to show.
	_authored = AuthorSteps.any(world, scenery)
	# Set every time, not only on a change of order: the rows it shows
	# follow whether the model has steps too, and a fresh model's build
	# order kept the row of steps and the Booklet row (Lay out the page…)
	# hidden from the bar's making until another order was chosen
	# (phonepanels, smalls2).
	var mode: int = _mode
	if _authored and mode == 0:
		mode = AUTHORS
	elif not _authored and mode == AUTHORS:
		mode = 0
	mode = _bar_for(mode, not editable or _someone_elses())
	_set_mode_quietly(mode)
	var job: Working.Job = Working.begin("Laying out %s parts in steps…"
		% Working.comma(Inventory.pieces_in(world, library, scenery)), 0, true)
	_job = job
	await job.shown()
	var steps: Array[Instructions.Step] = await Instructions.plan_paced(
		world, library, scenery, {}, job, _mode == AUTHORS)
	if not job.cancelled and not steps.is_empty():
		job.say("Showing the first step…")
		job.count(0, 0)
		# In a frame of its own: the last of the laying out and the first
		# step shown were one frame, 263 ms of a browser's on Orthanc, over
		# the 250 the progress check allows (2026-10-15).
		await job.next()
	_job = null
	if job.cancelled or steps.is_empty():
		job.end()
		return false
	_steps = steps
	visible = true
	_open_end = false
	_reorder()
	# The first step, as the booklet opens: an empty baseplate is a page
	# with nothing on it. Opened again by the person on the same model, the
	# step they left it at (ux15: a phone's thumb put the steps away to
	# build, and came back to step 1 of 35), this visit or an earlier one.
	var kept: int = _kept_place() if resume else -1
	if resume and _edited_last(world):
		_show(_length())
	elif kept > 0 and kept <= _length():
		_show(kept)
	else:
		_show(_step_ends[0] if (_mode == 0 or _mode == AUTHORS) and not _step_ends.is_empty()
			else 1)
	job.end()
	return true


## [param world] changed by hand with the timeline put away (Main's
## _on_model_edited): opened by the person while it is the model's last
## change, the timeline shows its last step, the model as they left it with
## the parts they just put down, never the first. After twenty minutes of
## edits B showed "Step 1 of 117", the model shrunk to its base plate
## (uxaudit14 #6). Kept by the world and its revision then, so another model
## opened since, or a change of the app's own after it, is not this.
func edited(world: BrickWorld) -> void:
	_edited = [world.get_instance_id(), world.model_revision]


var _edited: Array = []


func _edited_last(world: BrickWorld) -> bool:
	return _edited.size() == 2 and int(_edited[0]) == world.get_instance_id() \
		and int(_edited[1]) == world.model_revision


## The steps laid out again a slice at a time, from the first step, as the
## timeline opens: after Plan steps took the model's own off, they are
## worked out afresh from the model as it is, and in one go Orthanc's were a
## frame of seconds (stepkeep2). Nothing while the timeline is put away.
func replan() -> void:
	if not visible or _world == null:
		return
	await start(_world, _library, _scenery)


## Which bar the opening shows: the follower's for steps followed, unless
## Edit steps was left on for that kind of model; and the order it opens in,
## [param mode], a stepped one for a follower.
func _bar_for(mode: int, following: bool) -> int:
	_following = following
	_editing = bool(_editing_kept["followed" if following else "own"])
	# A desk's own model opens on the author's strip, at rest unless Edit
	# steps is on (stepsbar); a follower's Edit steps left on is its edits.
	if not _compact and not following:
		_editing = true
	elif not _compact:
		_step_edit = _editing and editable
	if _follow_shown() and mode != 0 and mode != AUTHORS:
		return AUTHORS if _authored else 0
	return mode


## [method start] with the steps already worked out, by whoever shared the
## model (SharedPages): nothing worked out here, in [param mode].
func start_from(steps: Array[Instructions.Step], mode: int, world: BrickWorld,
		library: PartLibrary, scenery: Dictionary = {}) -> bool:
	if _job != null or steps.is_empty():
		return false
	_library = library
	_world = world
	_scenery = scenery
	if not world.reveal_ended.is_connected(_on_reveal_ended):
		world.reveal_ended.connect(_on_reveal_ended)
	_authored = mode == AUTHORS
	_set_mode_quietly(_bar_for(mode, not editable or _someone_elses()))
	_steps = steps
	visible = true
	_reorder()
	_show(_step_ends[0] if not _step_ends.is_empty() else 1)
	return true


## New step, beside the steps: the selected parts in a step of their own
## after the one showing (Shell's step_new, "new"), one undo. With nothing
## selected it is off and says why: it closed the step and jumped the
## timeline to its end without a word (uxaudit6 #3). Next step (E) is the
## act that ends a step where it is.
func _new_step() -> void:
	if shell != null and shell.builder != null and not shell.builder.selection.is_empty():
		edit_wanted.emit("new")
		return
	if shell != null:
		shell.bar.say(Keymap.filled(NEW_STEP_WHY))


## Why New step is off with nothing selected, as its tooltip and the status
## line say it.
const NEW_STEP_WHY := "Select the parts for the new step first; Next step ({step_close}) ends this step here"
## New step's tooltip while it is on.
const NEW_STEP_TIP := "The selected parts in a step of their own, after this one ({step_new})"


## New step on with a selection, off with its reason without one: the strip's,
## a phone's row's and the Build menu's alike (Shell's step_new needs one).
func _new_step_state(_count: int = 0) -> void:
	if _new_button == null or shell == null or shell.builder == null:
		return
	if not shell.builder.selection_changed.is_connected(_new_step_state):
		shell.builder.selection_changed.connect(_new_step_state)
	var none: bool = shell.builder.selection.is_empty()
	_new_button.disabled = none
	Keymap.tell(_new_button, NEW_STEP_WHY if none else NEW_STEP_TIP)


## New step with nothing selected, and Next step's E while the timeline is
## up (Shell's step_close): the parts put down since the last step made one,
## the steps the timeline worked out kept as they show ("end"), and the
## timeline at its end with the next part put down starting a step after it
## (place_where, refresh). E closed the step alone before: on a model with
## no steps of its own every worked-out step became one. False where the bar
## shows no steps to keep (put away, or As made or History), for E to close
## the step itself.
func end_step() -> bool:
	if not visible or _order.is_empty() or not (_mode == 0 or _mode == AUTHORS):
		return false
	edit_wanted.emit("end")
	_show(_length())
	_open_end = true
	return true


## Whether the steps are being worked out: pressing Timeline again then
## cancels it.
func is_starting() -> bool:
	return _job != null


func cancel_start() -> void:
	if _job != null:
		_job.cancelled = true


func stop() -> void:
	cancel_start()
	_stop_play()
	_open_end = false
	# Where it was left, for the same model's steps opened again.
	if visible and _shown > 0:
		_keep_place()
	_close_more()
	if _go_sheet != null:
		_go_sheet.close(BwDialog.Result.DISMISSED)
	_forget_ghosts()
	# The find goes with the timeline: opened again, on this model or the
	# next, it starts empty rather than with a list for steps no longer up.
	clear_find()
	# Edit steps and the Booklet's panel go with it: opened again, the strip
	# is at rest (stepsbar).
	if not _compact and not _following and _step_edit:
		_step_edit = false
		_lay_rows()
	show_booklet(false)
	visible = false
	if _strip != null:
		_lay_strip()
	# An empty set means "all of it" — leaving playback has to put the
	# model back, or the bricks after the current step stay missing.
	reveal.emit({})
	closed.emit()


func is_playing_back() -> bool:
	return visible


## The steps worked out at [method start], in the build order: the step
## player (BuildSteps) builds from these, so it numbers them as this does.
func steps() -> Array[Instructions.Step]:
	return _steps


## Its controls, for the page to find, while it is up.
func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	var named: Dictionary = _named.duplicate()
	# Go to a step's chips while it is open: steps_go_<number>.
	if _go_sheet != null:
		for number: int in _go_chips:
			named["steps_go_%d" % number] = _go_chips[number]
		if _go_runs.visible:
			for run: Node in _go_runs.get_children():
				named["steps_go_run_%s" % (run as Button).text.get_slice("-", 0)] = run
	return named


## What a person reads on it, for a browser check; nothing while it is down.
func page_state() -> Dictionary:
	if not visible:
		return {}
	return {"order": MODES[_mode], "caption": _caption.text, "pieces": _pieces_said,
		"at": [_shown, _length()],
		# How the booklet prints the step showing, as the Booklet row says.
		"look": _look_words if _looks != null and _looks.visible
			and (booklet_panel == null or booklet_panel.visible) else "",
		# Edit steps on, and the Booklet's panel open (stepsbar).
		"editing_steps": is_editing_steps(), "booklet": booklet_open(),
		# What the find says, and each step it lists (stepsearch).
		"find": _find.text, "found": _found_said.text if _found_said.is_visible_in_tree() else "",
		"found_steps": found_steps()}


## How many places along the timeline there are, and which is showing.
func timeline_at() -> Vector2i:
	return Vector2i(_shown, _length())


## Which order the timeline runs in: as made, or the build order.
func set_as_made(yes: bool) -> void:
	set_mode(1 if yes else 0)


## 0 the build order, 1 as made, 2 the history, 3 the author's steps.
func set_mode(mode: int) -> void:
	if mode == _mode:
		return
	var planned_by: bool = _mode == AUTHORS
	_set_mode_quietly(mode)
	if visible:
		_stop_play()
		var share: float = float(_shown) / maxf(_length(), 1.0)
		if planned_by != (mode == AUTHORS):
			_steps = _plan()
		_reorder()
		_show(int(round(share * _length())))


func _set_mode_quietly(mode: int) -> void:
	_mode = mode
	_order_button.text = MODES[mode]
	_lay_rows()


## The order after this one, the author's steps only for a model that has them.
func _next_mode() -> int:
	var next: int = (_mode + 1) % MODES.size()
	if next == AUTHORS and not _authored:
		next = 0
	return next


func mode() -> int:
	return _mode


## The steps for the order showing.
func _plan() -> Array[Instructions.Step]:
	return Instructions.plan(_world, _library, _scenery, {}, _mode == AUTHORS)


## The step the timeline is on, in the build order or the author's steps:
## the one whose end it shows, or is past the start of. Null in the other
## orders, and at an empty baseplate.
func current_step() -> Instructions.Step:
	var step: int = _current_index()
	return _steps[step] if step >= 0 else null


## The step whose parts the bar says (_show) and pictures (_lay_pictures): the
## first whose end the timeline shows or is short of. At a callout's last step
## that is the callout's, where [method current_step] is the step putting the
## callout on, which adds nothing of its own: the last step of 346-2 said its
## parts in words and drew no picture of them.
func _said_step() -> Instructions.Step:
	if _current_index() < 0:
		return null
	var step: int = 0
	while step < _step_ends.size() - 1 and _step_ends[step] < _shown:
		step += 1
	return _steps[step]


## Where [method current_step] is in [member _steps], or -1.
func _current_index() -> int:
	if not visible or _shown == 0 or _step_ends.is_empty() or not (_mode == 0 or _mode == AUTHORS):
		return -1
	var step: int = 0
	while step < _step_ends.size() - 1 and _step_ends[step] < _shown:
		step += 1
	# A callout's last step and the step that puts it on end together when
	# that step has no parts of its own: it is the step of the model that an
	# edit of "this step" means.
	while step < _step_ends.size() - 1 and _step_ends[step + 1] == _step_ends[step]:
		step += 1
	return step


## The step of the booklet's pages the timeline is on: the current step,
## or, inside a callout, the step that puts it on, whose page shows the
## callout and is the page a page break or a view is for.
func booklet_step() -> Instructions.Step:
	var at: Instructions.Step = current_step()
	if at == null or not at.in_callout():
		return at
	for step: Instructions.Step in _steps:
		if step.number == at.number and step.callout_step == 0:
			return step
	return at


## The step a part put down by hand goes in (Builder.place_step): the one
## showing, in the author's steps, when the part goes where that step is.
func place_step(path: String) -> int:
	return step_for(place_where(), _world, path)


## Where a part put down by hand goes while the step showing is the one it
## is on now: [that step in its author's numbering, the model whose steps
## they are], or [] in no author's step. Kept by Main for Simple, which puts
## the timeline away (Main._timeline_left).
func place_where() -> Array:
	if _mode != AUTHORS:
		return []
	# New step pressed with nothing selected: after the last step, in a step
	# of its own (_new_step).
	if _open_end and _shown >= _length():
		return []
	var at: Instructions.Step = current_step()
	if at == null or at.authored_step < 0:
		return []
	return [at.authored_step, at.authored_in]


## The step [param where] ([method place_where]) gives a part put down by
## hand in the tree at [param path]: -1 where the part goes into another
## model's steps than the step's own, or there is no step.
static func step_for(where: Array, world: BrickWorld, path: String) -> int:
	if where.is_empty() or str(where[1]) != AuthorSteps.home(world, path):
		return -1
	return int(where[0])


## The steps worked out again after the model or its steps changed, in the
## author's steps when it now has them, showing the end of the main step
## numbered [param number] (the one showing, when -1), or of its callout's
## step [param inside]. [param planned] is the author's steps planned
## already, as a step edit plans them to say where its parts went.
func refresh(number: int = -1, inside: int = 0,
		planned: Array[Instructions.Step] = []) -> void:
	if not visible:
		return
	var at: Instructions.Step = current_step()
	if number < 0:
		number = at.number if at != null else -1
	# After New step with nothing selected, at the end: the part just put
	# down is in a step of its own after the last, shown (_new_step).
	var to_end: bool = _open_end and _shown >= _length()
	_authored = AuthorSteps.any(_world, _scenery)
	if _authored and _mode == 0:
		_set_mode_quietly(AUTHORS)
	_steps = planned if not planned.is_empty() and _mode == AUTHORS else _plan()
	if _steps.is_empty():
		stop()
		return
	_reorder()
	if _mode != 0 and _mode != AUTHORS:
		_show(_shown)
		return
	if to_end:
		_show(_length())
		return
	_show_step(number, inside)


## The timeline on the end of the main step numbered [param number], or of
## its callout's step [param inside]; in an order with no steps, [param
## shown] of its places (Main._timeline_back: back from Simple on the step
## it was left at, whatever was put down or taken off meanwhile). A number
## or a count under nought leaves it where it opened.
func show_step(number: int, inside: int = 0, shown: int = -1) -> void:
	if not visible or _steps.is_empty():
		return
	if _mode != 0 and _mode != AUTHORS:
		if shown >= 0:
			_show(mini(shown, _length()))
		return
	if number >= 0:
		_show_step(number, inside)


func _show_step(number: int, inside: int) -> void:
	var end: int = -1
	for index: int in _steps.size():
		if _steps[index].number <= number:
			end = _step_ends[index]
		if inside > 0 and _steps[index].number == number and _steps[index].callout_step == inside:
			break
	_show(end if end >= 0 else (_step_ends[0] if not _step_ends.is_empty() else 0))


## How many places there are along the timeline.
## The order the world is shown it in, a count at a time, and the key
## it is shown by (BrickWorld.reveal_upto): the step player turns its pages
## by the same order, so the world the timeline laid out is laid out for it.
func reveal_order() -> Array:
	return [_order_packed, _order_key]


func _length() -> int:
	return _events.size() if _mode == 2 else _order.size()


func _reorder() -> void:
	# The steps' key goes with what they are now (_kept_key).
	_key_now = ""
	_order.clear()
	_step_ends.clear()
	_step_of.clear()
	_events.clear()
	_forget_ghosts()
	if _mode == 2:
		_read_history()
	elif _mode == 1:
		# Brick numbers are handed out as bricks are placed, so in
		# number order is in the order they were placed.
		for step: Instructions.Step in _steps:
			for brick_id: int in step.brick_ids:
				_order.append(brick_id)
		_order.sort()
	else:
		# The build order, or the author's steps.
		for index: int in _steps.size():
			for brick_id: int in _steps[index].brick_ids:
				_order.append(brick_id)
				_step_of[brick_id] = index
			_step_ends.append(_order.size())
	_order_packed = PackedInt64Array(_order)
	_order_key += 1
	_slider.max_value = _length()
	_lay_cells()
	_mark()
	# Found again in the steps as they are now: an edit moves what a step
	# places, and another order has other steps.
	_lots.clear()
	if _find != null and not _find.text.strip_edges().is_empty():
		_find_now()


## The changes since the baseplate was last cleared, and a brick for every
## one no longer standing, put back unseen for the timeline to show.
func _read_history() -> void:
	if _world == null:
		return
	var log: Array = _world.history
	var from: int = 0
	for n: int in log.size():
		if str((log[n] as Dictionary).get("op", "")) == "clear":
			from = n + 1
	# The baseplate is the ground, not part of the story.
	var ground_parts: Dictionary = {}
	for brick_id: int in _scenery:
		var one: BrickWorld.Brick = _world.get_brick(brick_id)
		if one != null:
			ground_parts[one.part_id] = true
	var standing: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		standing[_world.key_of(brick.id)] = brick.id
	var added: Dictionary = {}
	for n: int in range(from, log.size()):
		var event: Dictionary = log[n]
		var op: String = str(event.get("op", ""))
		if op == "add":
			if ground_parts.has(str(event["part"])):
				continue
			added[event["key"]] = event
			_events.append(["add", event["key"]])
		elif op == "remove" and added.has(event.get("key", "")):
			_events.append(["remove", event["key"]])
	for key: Variant in added:
		if standing.has(key):
			_drawn_as[key] = standing[key]
			continue
		var event: Dictionary = added[key]
		var ghost: int = _world.add_ghost(str(event["part"]), int(event["colour"]),
			event["at"])
		if ghost != 0:
			_ghosts.append(ghost)
			_ghost_set[ghost] = true
			_drawn_as[key] = ghost


## Take away the bricks put back for the history, and stop drawing them.
func _forget_ghosts() -> void:
	if _world != null:
		_world.clear_ghosts()
	_ghosts.clear()
	_ghost_set.clear()
	_drawn_as.clear()


## The next step's end in the build order; ten bricks on, as made.
func step_forward() -> void:
	_stop_play()
	var from: int = _shown
	_show(_next_stop(1))
	# The last step put on, a step forward from the step before it: the
	# model built to its end along its steps (Main counts it, for a link).
	# Never the timeline opening on the finished model, a jump to the end,
	# a drag or playback: those are looking, not building.
	if (_mode == 0 or _mode == AUTHORS) and not _step_ends.is_empty() \
			and _shown >= _length() and from < _length() \
			and from >= (_step_ends[-2] if _step_ends.size() >= 2 else 0):
		stepped_to_end.emit()
	stepped.emit()


func step_back() -> void:
	_stop_play()
	_show(_next_stop(-1))
	stepped.emit()


func to_start() -> void:
	_stop_play()
	_show(0)


func to_end() -> void:
	_stop_play()
	_show(_length())


## Play, or pause if already playing.
func toggle_play() -> void:
	_toggle(1)


func _next_stop(direction: int) -> int:
	if (_mode != 0 and _mode != AUTHORS) or _step_ends.is_empty():
		return _shown + 10 * direction
	if direction > 0:
		for end: int in _step_ends:
			if end > _shown:
				return end
		return _order.size()
	var stop_at: int = 0
	for end: int in _step_ends:
		if end >= _shown:
			break
		stop_at = end
	return stop_at


func _toggle(direction: int) -> void:
	if _playing == direction:
		_stop_play()
		return
	# Played from where it would have nothing to do, it starts from the
	# other end: forward from finished means from the start.
	if direction > 0 and _shown >= _length():
		_show(0)
	elif direction < 0 and _shown <= 0:
		_show(_length())
	_playing = direction
	set_process(true)
	_owed = 0.0
	_say_play()


func _stop_play() -> void:
	_playing = 0
	_say_play()


## Play and Reverse as the playback is: Pause while each plays. On the
## strip, Play's picture and its name (stepsbar); on a phone, their words.
func _say_play() -> void:
	if _play == null:
		return
	_reverse.text = "Pause" if _playing < 0 else "Reverse"
	if _compact:
		_play.text = "Pause" if _playing > 0 else "Play"
		return
	var pausing: bool = _playing != 0
	_play.set("picture", &"pause" if pausing else &"play")
	_play.notification(NOTIFICATION_THEME_CHANGED)
	_play.accessibility_name = "Pause" if pausing else "Play"
	_play.tooltip_text = "Pause (space)" if pausing else "Play the build (space)"


func is_playing() -> bool:
	return _playing != 0


func _speed_name() -> String:
	var speed: float = SPEEDS[_speed_at]
	return ("%dx" % int(speed)) if speed >= 1.0 else "%sx" % str(speed)


## Bricks a second at this speed.
func rate() -> float:
	var seconds: float = clampf(_length() * PER_BRICK, SHORTEST, LONGEST)
	return _length() / seconds * SPEEDS[_speed_at]


func _process(delta: float) -> void:
	# A find typed before the parts' search was made, made now.
	if _find_waiting and visible and _library != null and _library.search_ready():
		_find_now()
	if _playing == 0 or not visible:
		# Asleep unless playing or a find waits for the search (Wake).
		if not _find_waiting:
			Wake.rest(self)
		return
	_owed += delta * rate()
	var whole: int = int(_owed)
	if whole == 0:
		return
	_owed -= whole
	var to: int = _shown + whole * _playing
	if to >= _length() or to <= 0:
		_show(clampi(to, 0, _length()))
		_stop_play()
		return
	_show(to)


func shown() -> int:
	return _shown


## Whether the timeline shows less than the whole model: a step on the way.
func short_of_end() -> bool:
	return visible and _shown < _length()


func _show(count: int) -> void:
	if _mode == 2:
		_show_history(count)
		return
	if _order.is_empty():
		return
	_shown = clampi(count, 0, _order.size())
	_slider.set_value_no_signal(_shown)
	_say_folded.call_deferred()

	var of: String = "%d of %d parts" % [_shown, _order.size()]
	if _mode == 1 or _step_ends.is_empty():
		_caption.text = of
		_pieces_said = "As made: the order the parts standing were placed in" \
			if _mode == 1 else ""
		_pieces_aside = _pieces_said
	else:
		var step: int = 0
		while step < _step_ends.size() - 1 and _step_ends[step] < _shown:
			step += 1
		# Numbered as the booklet numbers them, so "step 12" here is step
		# 12 on the page: a callout's steps carry the number of the step
		# its assembly goes on in, and are counted inside it.
		var at: Instructions.Step = _steps[step]
		# A person's words, as they wrote them in every language: each name
		# said, the step's own and the one it starts (Step.called).
		for name: String in at.shortened_name(NAME_SHOWN).split(" · ", false):
			Language.keep_name(name)
		_caption.text = "%s · %s" % [at.caption(_steps[-1].number, " · ", NAME_SHOWN), of]
		if _shown == 0:
			_pieces_said = "An empty baseplate" + (": the steps are the author's"
				if _mode == AUTHORS else "")
			_pieces_aside = _pieces_said
		else:
			_pieces_said = at.summary(_library)
			var aside: PackedStringArray = []
			# Inside a callout, which of its steps, as the row's lit cell
			# shows them along its foot ("Car, 3 of 6").
			if at.in_callout() and not at.assembly.is_empty():
				aside.append("%s, %d of %d" % [at.assembly + (" (%dx)" % at.times if at.times > 1 else ""),
					at.callout_step, at.callout_steps])
			# A callout is built on the side in the booklet; here it goes
			# up where it will stand, the only place the world can show it.
			if at.in_callout() and at.callout_step == at.callout_steps:
				var then: String = "then put %s on" % ("them" if at.times > 1 else "it")
				_pieces_said += " — " + then
				aside.append(then)
			if at.unsupported:
				# Worth saying. The alternative is a step that looks wrong
				# to anyone following it with real bricks in their hands.
				_pieces_said += "  (hold this one in place)"
				aside.append("(hold this one in place)")
			_pieces_aside = " · ".join(aside)
	# Moved off the end, the next part put down goes in the step showing.
	if _shown < _order.size():
		_open_end = false
	_show_ends()
	if _compact:
		_show_compact()
	elif _follow_shown():
		_show_follow()
	_say_pieces()
	_row.queue_redraw()
	_light_found()
	_show_look()
	_keep_soon()
	# Everything up to here, as a count of the order: going backwards is the
	# same path as forwards. It was every brick up to here gathered again,
	# and every brick in the model asked whether it was among them.
	reveal_upto.emit(_order_packed, _shown, _order_key)


## Next and End off at the last step, Back and Start at the empty baseplate:
## pressed there they did nothing, and on a phone Next stayed lit blue at
## "11/11" (APP_UX13 #1, 346-2's own version opened at its last step). A
## phone's five say the end beside the step's number (_show_compact). The
## strip's Done is no longer lit blue at the last step (stepsbar): one
## accent, and the theme's faces only.
func _show_ends() -> void:
	var at_end: bool = _shown >= _length()
	var at_start: bool = _shown <= 0
	for name: String in ["steps_next", "steps_end"]:
		(_named[name] as BaseButton).disabled = at_end
	for name: String in ["steps_back", "steps_start"]:
		(_named[name] as BaseButton).disabled = at_start
	_say_booklet()


## How the booklet prints the step showing: the toggles as it is set, and
## a line saying so. On a desk, while the Booklet's panel is open.
func _show_look() -> void:
	if _looks == null or not _looks.visible or (booklet_panel != null and not booklet_panel.visible):
		return
	var at: Instructions.Step = booklet_step()
	var section: String = at.authored_in if at != null else ""
	var step: int = at.authored_step if at != null else -1
	var own: Dictionary = BookletLooks.of(_world, section, step) if step >= 0 else {}
	(_look_toggles["new_page"] as Button).set_pressed_no_signal(str(own.get("page", "")) == "new")
	(_look_toggles["alone"] as Button).set_pressed_no_signal(str(own.get("page", "")) == "alone")
	(_look_toggles["parts"] as Button).set_pressed_no_signal(bool(own.get("parts", true)))
	var unit: String = BookletLooks.attached(_world, at, section) if at != null else ""
	var callout: Button = _look_toggles["callout"]
	callout.disabled = unit.is_empty()
	callout.set_pressed_no_signal(not unit.is_empty() and BookletLooks.callout_on(_world, unit))
	(_look_toggles["highlight"] as Button).set_pressed_no_signal(BookletLooks.highlight_on(_world))
	var most: int = int(BookletLooks.booklet(_world).get("per_page", 0))
	# In the Booklet's panel beside its words, "Steps on a page", its value
	# alone (stepsbar); a phone's row says both.
	_per_page.text = ("Per page: %s" % ("as fit" if most == 0 else str(most))) if _compact \
		else (tr("As they fit") if most == 0 else str(most))
	var said: String = BookletLooks.said(_world, section, step) if step >= 0 else ""
	# A sentence under the step's name (uxaudit5 #1): what is set for it, or
	# that nothing is.
	said = tr(said) if not said.is_empty() else tr("laid out as the booklet chooses")
	# A callout's step: its own view first, which the view buttons turn.
	var inside: Instructions.Step = current_step()
	if inside != null and inside.in_callout():
		var turned: String = BookletLooks.turn_said(_world, inside.authored_in, inside.authored_step) \
			if inside.authored_step >= 0 else ""
		said = "%s step %d %s; step %d %s" % [inside.assembly, inside.callout_step,
			turned if not turned.is_empty() else "as the callout faces", at.number, said]
	# Said as a sentence; told to a check or a session as the words were
	# (page_state's "look": "turned 45°", "a page alone").
	_look_words = said
	_look_said.text = said.left(1).to_upper() + said.substr(1)
	_look_said.tooltip_text = _look_said.text


## The world stopped showing the order a count at a time: something changed
## a batch of it, or a cut or x-ray went on. Shown again as it was, once
## whatever changed it has finished.
func _on_reveal_ended() -> void:
	if visible and _mode != 2 and not _order.is_empty() and not _reshowing:
		_reshowing = true
		_reshow.call_deferred()


func _reshow() -> void:
	_reshowing = false
	if visible and _mode != 2 and not _order.is_empty():
		_show(_shown)


## The history up to the [param count]th change: what was standing then,
## including what has since been taken away.
func _show_history(count: int) -> void:
	if _events.is_empty():
		return
	_shown = clampi(count, 0, _events.size())
	_slider.set_value_no_signal(_shown)
	var alive: Dictionary = {}
	for n: int in _shown:
		var event: Array = _events[n]
		if event[0] == "add":
			alive[event[1]] = true
		else:
			alive.erase(event[1])
	var showing: Dictionary = _scenery.duplicate()
	var gone: int = 0
	for key: Variant in alive:
		if _drawn_as.has(key):
			showing[_drawn_as[key]] = true
			if _ghost_set.has(int(_drawn_as[key])):
				gone += 1
	_caption.text = "Change %d of %d · %d standing" % [_shown, _events.size(), alive.size()]
	_pieces_said = ("History: every change, removals included" + (
		" — %d of these were taken out later" % gone if gone > 0 else ""))
	_pieces_aside = _pieces_said
	_show_ends()
	if _compact:
		_show_compact()
	_say_pieces()
	reveal.emit(showing)


# -- any step in one go (steps3) ----------------------------------------------


## The row of steps under the slider, one cell a step: drawn here, and its
## clicks, drags and drops answered here.
class StepRow extends Control:
	const TALL := 16.0
	var bar: StepsBar
	## The step the selection is being dragged over, or -1.
	var over: int = -1

	func _draw() -> void:
		bar._draw_row(self)

	func _gui_input(event: InputEvent) -> void:
		bar._row_input(self, event)

	func _get_drag_data(at: Vector2) -> Variant:
		return bar._row_drag(self, at)

	func _can_drop_data(at: Vector2, data: Variant) -> bool:
		return bar._row_can_drop(self, at, data)

	func _drop_data(at: Vector2, data: Variant) -> void:
		bar._row_drop(self, at, data)

	func _get_tooltip(at: Vector2) -> String:
		return bar._row_tip(self, at)

	func _notification(what: int) -> void:
		if what in [NOTIFICATION_DRAG_END, NOTIFICATION_MOUSE_EXIT] and over >= 0:
			over = -1
			queue_redraw()


func _on_selection_changed(_count: int) -> void:
	if visible:
		_mark()


## The steps the selection is in, marked on the row.
func _mark() -> void:
	_marked.clear()
	if shell != null and visible:
		for brick_id: Variant in shell.builder.selection:
			if _step_of.has(brick_id):
				_marked[_step_of[brick_id]] = true
	_row.queue_redraw()


## One cell a step, as the booklet numbers them (follower): a callout's steps
## and the step that puts it on carry one number and share its cell, each a
## part of it. A cell for each of them drew 16 cells for 346-2's 11 steps,
## the last five unnumbered, and a phone's strip read as steps that were not
## there (APP_UX12, rough edge 3).
func _lay_cells() -> void:
	_cell_first.clear()
	_cell_of.resize(_steps.size())
	for index: int in _steps.size():
		if index == 0 or _steps[index - 1].number != _steps[index].number:
			_cell_first.append(index)
		_cell_of[index] = _cell_first.size() - 1


## How many of [member _steps] cell [param cell] holds.
func _cell_steps(cell: int) -> int:
	var next: int = _cell_first[cell + 1] if cell + 1 < _cell_first.size() else _steps.size()
	return next - _cell_first[cell]


## The step under [param at] on the row, by its place in [member _steps]: its
## cell's first, or, in the cell of the step showing, the callout step under
## it (_entered_cell).
func _cell_at(row: StepRow, at: Vector2) -> int:
	if _cell_first.is_empty():
		return clampi(int(at.x / maxf(row.size.x, 1.0) * _steps.size()), 0, _steps.size() - 1)
	var wide: float = maxf(row.size.x, 1.0) / _cell_first.size()
	var cell: int = clampi(int(at.x / wide), 0, _cell_first.size() - 1)
	if cell != _entered_cell():
		return _cell_first[cell]
	var inside: int = _cell_steps(cell)
	var part: int = clampi(int((at.x - cell * wide) / (wide / inside)), 0, inside - 1)
	return _cell_first[cell] + part


## The cell whose callout steps the row shows, a step at a time: the one the
## step showing is in, where it holds more than one; else -1. Every other cell
## is one, as long as the rest, its number whole: step 11 of 346-2 drew as six
## slivers a few pixels each, shorter than 10, "11" across their seams.
func _entered_cell() -> int:
	var lit: int = _current_index()
	if lit < 0 or lit >= _cell_of.size():
		return -1
	var cell: int = _cell_of[lit]
	return cell if _cell_steps(cell) > 1 else -1


func _draw_row(row: StepRow) -> void:
	if _steps.is_empty() or _step_ends.is_empty() or _cell_first.is_empty():
		return
	if not _compact and not _follow_shown():
		_draw_scrubber(row)
		return
	var cells: int = _cell_first.size()
	var wide: float = row.size.x / cells
	var tall: float = row.size.y
	var lit: int = _current_index()
	var font: Font = row.get_theme_default_font()
	# The numbers as big as the row lets them be: a follower's row is taller.
	var font_size: int = clampi(roundi(tall * 0.5), 10, 15)
	# A pixel of the screen in the row's units, and each edge on one: a
	# phone's canvas is drawn smaller than its units, and a gap of one unit
	# at a fraction fell between pixels, 3 and 4 read as one cell at 390.
	var pixel: float = 1.0 / maxf(row.get_viewport().get_final_transform().get_scale().x, 0.01)
	var gap: float = pixel if wide >= 4.0 * pixel else 0.0
	var words_room: float = 0.0
	var entered: int = _entered_cell()
	_row_drawn.resize(cells)
	for cell: int in cells:
		var first: int = _cell_first[cell]
		var inside: int = _cell_steps(cell)
		var last: int = first + inside - 1
		var left: float = floorf(cell * wide / pixel) * pixel
		var inner: float = maxf(floorf((cell + 1) * wide / pixel) * pixel - gap - left, pixel)
		var box := Rect2(left, 0.0, inner, tall)
		var over: bool = row.over >= first and row.over <= last
		# One cell a step, the row's height: done, the step showing, or to come,
		# in the theme's ink and accent (light or dark), as the desk's
		# scrubber: a phone's was dark in the light theme, the step showing
		# a blue of its own (uxaudit6 #3).
		var ink: Color = BwTokens.colour("ink", BwTheme.dark)
		var fill: Color = Color(ink, 0.16) if lit > last else Color(ink, 0.07)
		if lit >= first and lit <= last:
			fill = BwTokens.colour("accent", BwTheme.dark)
		if over and cell != entered:
			fill = BwTokens.colour("accent_soft", BwTheme.dark)
		row.draw_rect(box, fill)
		# Its callout's steps only once the build is in it: a short bar each
		# along the cell's foot, the one showing lit, each its own click.
		# Elsewhere the cell is the step, and a click on it starts it.
		var parts: int = inside if cell == entered else 1
		_row_drawn[cell] = parts
		for part: int in parts:
			var from: float = left + floorf(inner * part / parts / pixel) * pixel
			var to: float = left + floorf(inner * (part + 1) / parts / pixel) * pixel
			var span := Rect2(from, 0.0, maxf(to - from - (pixel if part < parts - 1 else 0.0), pixel), tall)
			var from_step: int = first + part if cell == entered else first
			var to_step: int = first + part if cell == entered else last
			if cell == entered:
				var shade: float = 0.95 if from_step == lit or from_step == row.over \
					else (0.55 if from_step < lit else 0.25)
				row.draw_rect(Rect2(span.position.x, tall - 4.0, span.size.x, 4.0), Color(ink, shade))
			# A step the find found, marked along its top, as the selection's
			# steps are along their foot.
			if _holds_any(_hit_set, from_step, to_step):
				row.draw_rect(Rect2(span.position.x, 0.0, span.size.x, 3.0), Look.ACCENT)
			if _holds_any(_marked, from_step, to_step):
				row.draw_rect(Rect2(span.position.x, tall - 4.0, span.size.x, 4.0), SelectionOutline.SELECTED)
		if over:
			row.draw_rect(box, BwTokens.colour("accent_edge", BwTheme.dark), false, 1.0)
		# Its number at the start of its cell, where there is room for it
		# before the next number's. Measured only where a number could fit: a
		# big model's hundreds of steps a pixel or two wide are drawn a frame at
		# a time in playback.
		words_room -= wide
		if words_room > 0.0 or wide < 10.0:
			continue
		var text: String = str(_steps[first].number)
		var size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		if size.x + 4.0 > wide:
			continue
		var baseline: float = (tall - 4.0 + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
		# A follower's numbers in the middle of their cells, a booklet's
		# page of steps; an author's at the start, where a callout's begin.
		var inset: float = (inner - size.x) / 2.0 if _follow_shown() else 2.0
		# On the step showing's accent, the accent's own ink.
		var number_ink: Color = BwTokens.colour("on_accent", BwTheme.dark) if lit >= first and lit <= last \
			else Color(ink, 0.82)
		row.draw_string(font, Vector2(left + inset, baseline), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, number_ink)
		words_room = size.x + 4.0


## The strip's scrubber (stepsbar): a track the row's width, a tick where
## each step begins, what is built up to now filled in the accent, the step
## showing banded, a step the find found marked along its top and the
## selection's steps with a dot under them, and the thumb where it is, brick
## by brick inside its step. In the theme's roles, light or dark.
func _draw_scrubber(row: StepRow) -> void:
	var dark: bool = BwTheme.dark
	var accent: Color = BwTokens.colour("accent", dark)
	var cells: int = _cell_first.size()
	var wide: float = row.size.x / cells
	var mid: float = floorf(row.size.y / 2.0)
	var lit: int = _current_index()
	row.draw_rect(Rect2(0.0, mid - 2.0, row.size.x, 4.0), BwTokens.colour("line_strong", dark))
	var now_x: float = _scrub_x(row)
	if now_x > 0.0:
		row.draw_rect(Rect2(0.0, mid - 2.0, now_x, 4.0), accent)
	var tick: Color = Color(BwTokens.colour("ink_faint", dark), 0.55)
	var _drawn: PackedInt32Array = []
	_drawn.resize(cells)
	for cell: int in cells:
		_drawn[cell] = 1
		var first: int = _cell_first[cell]
		var last: int = first + _cell_steps(cell) - 1
		var left: float = roundf(cell * wide)
		if cell > 0 and wide >= 3.0:
			row.draw_rect(Rect2(left, mid - 6.0, 1.0, 12.0), tick)
		if lit >= first and lit <= last:
			var band := Rect2(left, mid - 8.0, maxf(roundf((cell + 1) * wide) - left, 2.0), 16.0)
			row.draw_rect(band, BwTokens.colour("accent_soft", dark))
			row.draw_rect(band, BwTokens.colour("accent_edge", dark), false, 1.0)
		if row.over >= first and row.over <= last:
			row.draw_rect(Rect2(left, mid - 8.0, maxf(roundf((cell + 1) * wide) - left, 2.0), 16.0),
				accent, false, 1.0)
		if _holds_any(_hit_set, first, last):
			row.draw_rect(Rect2(left + 1.0, 0.0, maxf(wide - 2.0, 1.0), 2.0), accent)
		if _holds_any(_marked, first, last):
			row.draw_circle(Vector2(left + wide / 2.0, row.size.y - 3.0), 3.0, SelectionOutline.SELECTED)
	_row_drawn = _drawn
	var thumb := Vector2(clampf(now_x, 7.0, row.size.x - 7.0), mid)
	row.draw_circle(thumb, 7.0, BwTokens.colour("line_strong", dark))
	row.draw_circle(thumb, 6.0, Color.WHITE)


## Where the strip's thumb is along [param row]: the step showing's cell, as
## far into it as the bricks up to now are into the step.
func _scrub_x(row: StepRow) -> float:
	if _cell_first.is_empty() or _shown <= 0:
		return 0.0
	var wide: float = row.size.x / _cell_first.size()
	var lit: int = clampi(_current_index(), 0, _steps.size() - 1)
	var cell: int = _cell_of[lit]
	var first: int = _cell_first[cell]
	var last: int = first + _cell_steps(cell) - 1
	var from: int = _step_ends[first - 1] if first > 0 else 0
	var to: int = _step_ends[last]
	var into: float = clampf(float(_shown - from) / maxf(float(to - from), 1.0), 0.0, 1.0)
	return (cell + into) * wide


## The bricks at [param x] along the strip's scrubber: the cell under it, as
## far into its step's bricks as [param x] is into the cell (a drag along the
## strip goes brick by brick).
func _scrub_to(row: StepRow, x: float) -> int:
	if _cell_first.is_empty():
		return _shown
	var wide: float = maxf(row.size.x / _cell_first.size(), 1.0)
	var cell: int = clampi(int(x / wide), 0, _cell_first.size() - 1)
	var first: int = _cell_first[cell]
	var last: int = first + _cell_steps(cell) - 1
	var from: int = _step_ends[first - 1] if first > 0 else 0
	var to: int = _step_ends[last]
	var into: float = clampf((x - cell * wide) / wide, 0.0, 1.0)
	return clampi(from + roundi(into * (to - from)), 0, _length())


## Whether [param marks] holds any of the steps [param from] to [param to].
static func _holds_any(marks: Dictionary, from: int, to: int) -> bool:
	if marks.is_empty():
		return false
	for index: int in range(from, to + 1):
		if marks.has(index):
			return true
	return false


## A click on a step shows it; dragged along with nothing taken, the row
## scrubs as the slider does.
func _row_input(row: StepRow, event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if button != null and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		_row_from = _cell_at(row, button.position)
		_show_cell(_row_from)
		row.accept_event()
	# Not from the selection's mark, which is the start of a drag of it.
	elif motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT != 0 \
			and not _marked.has(_row_from) and not row.get_viewport().gui_is_dragging():
		# The strip's scrubber goes brick by brick, as the slider it replaced
		# did (stepsbar); a follower's and a phone's row, a step at a time.
		if not _compact and not _follow_shown():
			var to: int = _scrub_to(row, motion.position.x)
			if to != _shown:
				_stop_play()
				_show(to)
		else:
			_show_cell(_cell_at(row, motion.position))
		row.accept_event()


func _show_cell(index: int) -> void:
	if index < 0 or index >= _step_ends.size():
		return
	if _step_ends[index] != _shown:
		_stop_play()
		_show(_step_ends[index])


## The selection taken from its mark: what a drop moves. An author's edit,
## made with Edit steps on: a follower's row only jumps.
func _row_drag(row: StepRow, at: Vector2) -> Variant:
	if not editable or _follow_shown() or shell == null or shell.read_only \
			or shell.builder.selection.is_empty():
		return null
	if not _marked.has(_cell_at(row, at)):
		return null
	_stop_play()
	var ids: Array = shell.builder.selection.keys()
	var tag := Label.new()
	tag.add_theme_font_size_override("font_size", 12)
	var face := StyleBoxFlat.new()
	face.bg_color = Look.FACE
	face.border_color = SelectionOutline.SELECTED
	face.set_border_width_all(1)
	face.set_corner_radius_all(4)
	face.content_margin_left = 8
	face.content_margin_right = 8
	face.content_margin_top = 3
	face.content_margin_bottom = 3
	tag.add_theme_stylebox_override("normal", face)
	tag.text = "Move %s to a step" % _parts_words(ids.size())
	tag.position = Vector2(14, -30)
	var holder := Control.new()
	holder.add_child(tag)
	row.set_drag_preview(holder)
	return {"steps_to": ids, "tag": tag}


func _row_can_drop(row: StepRow, at: Vector2, data: Variant) -> bool:
	if not (data is Dictionary and (data as Dictionary).has("steps_to")):
		return false
	var index: int = _cell_at(row, at)
	if row.over != index:
		row.over = index
		row.queue_redraw()
		var tag: Variant = data.get("tag")
		if is_instance_valid(tag):
			(tag as Label).text = "Move %s to %s" % [_parts_words((data["steps_to"] as Array).size()),
				_step_words(_steps[index])]
	return true


## The selection put in the step it was dropped on: one undo, the booklet's
## plan and each step's look following (Shell.change_steps).
func _row_drop(row: StepRow, at: Vector2, data: Variant) -> void:
	row.over = -1
	var said: String = shell.change_steps("to", data["steps_to"], _steps[_cell_at(row, at)])
	shell.bar.say(said)


func _row_tip(row: StepRow, at: Vector2) -> String:
	if _steps.is_empty():
		return ""
	var index: int = _cell_at(row, at)
	var step: Instructions.Step = _steps[index]
	var said: String = step.caption(_steps[-1].number)
	if _marked.has(index) and not _follow_shown():
		return said + ": the selection is in it. Drag it from here onto another step to move it there"
	var adds: String = step.summary(_library) if _library != null else ""
	return said + (": " + adds if not adds.is_empty() else "") + ". Click to show it"


static func _parts_words(count: int) -> String:
	return "1 part" if count == 1 else "%d parts" % count


static func _step_words(step: Instructions.Step) -> String:
	if step.in_callout():
		return "the %s's step %d, in step %d" % [step.assembly, step.callout_step, step.number]
	return "step %d" % step.number


## Move to step…: the selection into the step whose number is typed,
## however far it is, as Studio's Move To. The number starts as the step
## they are in, chosen, so a number typed replaces it; Return moves them.
func ask_step_to() -> void:
	if shell == null or shell.read_only:
		return
	var ids: Array = shell.builder.selection.keys()
	if ids.is_empty():
		shell.bar.say("Select the parts first")
		return
	var steps: Array[Instructions.Step] = _steps if visible and _row.visible \
		else Instructions.plan(shell.world, shell.library, shell.store.scenery, {}, true)
	if steps.is_empty():
		shell.bar.say("There is nothing built to have steps")
		return
	if _ask != null:
		return
	_ask_ids = ids
	_ask_steps = steps
	var from: int = steps[0].number
	for step: Instructions.Step in steps:
		if step.brick_ids.has(int(ids[0])):
			from = step.number
			break
	# A BwDialog (a BwSheet on a phone): the number its one field, Return in
	# it answering Move.
	var asked: BwDialog = BwDialog.create(shell, "Move to step",
		"Move %s to step" % _parts_words(ids.size()), "Move", "Cancel")
	var field: BwField = BwField.number("Step", 1, steps[-1].number, 1, "of %d" % steps[-1].number)
	_ask_number = field.control as SpinBox
	_ask_number.rounded = true
	_ask_number.update_on_text_changed = true
	_ask_number.value = from
	asked.body().add_child(field)
	# The number chosen whole once the dialog has given it the keys, so a
	# number typed replaces it.
	var typed: LineEdit = _ask_number.get_line_edit()
	typed.select_all_on_focus = true
	asked.ready.connect(func() -> void: typed.select_all.call_deferred())
	_ask = asked
	var said: BwDialog.Result = await asked.ask()
	if _ask == asked:
		_ask = null
	if said == BwDialog.Result.PRIMARY:
		_move_asked()


func _move_asked() -> void:
	var number: int = int(_ask_number.value)
	var at: Instructions.Step = null
	for step: Instructions.Step in _ask_steps:
		if step.number == number and (at == null or step.callout_step == 0):
			at = step
	if at == null:
		shell.bar.say("There is no step %d: the steps run 1 to %d" % [number, _ask_steps[-1].number])
		return
	shell.bar.say(shell.change_steps("to", _ask_ids, at))


## Name the step… (stepnames, APP_UX6 #9): the step the timeline is on given
## a name, typed, as Studio names a step; said beside its number here, in
## Build it and in the booklet, and kept in the file. The words start as its
## name, chosen, so what is typed replaces it; Return names it, and an empty
## name takes it off. One of only what draws nothing is refused as it is
## typed, under the field, Save off until it will do (sncheck N2): the app's
## one name question (NameQuestion).
var _naming_question: NameQuestion
## Its dialog and field while it is up, for a probe or a flow.
var _naming: BwDialog:
	get:
		return _naming_question.dialog if _naming_question != null else null
var _naming_field: LineEdit:
	get:
		return _naming_question.field.text_box() \
			if _naming_question != null and _naming_question.field != null else null
var _naming_step: Instructions.Step


## [param at], or the step the timeline is on, named.
func ask_step_name(at: Instructions.Step = null) -> void:
	if shell == null or shell.read_only or not editable:
		return
	if at == null:
		at = current_step()
	if at == null:
		shell.bar.say("Go to a step on the timeline first")
		return
	if _naming_question != null:
		return
	_naming_step = at
	# Answered after another model was opened, its step is not that model's:
	# the question dismisses the answer (BwDialog.asked_over).
	var asking := NameQuestion.new()
	asking.label = "The step's name"
	# An empty name is an answer here: it takes the name off.
	asking.empty_words = ""
	asking.help = "Leave it empty to take the name off."
	asking.refuse = func(name: String) -> String: return BookletLooks.name_refused(name)
	_naming_question = asking
	# Not awaited: up now, its field there to be shaped. Its answer is the
	# dialog's, as an empty name saved is one (NameQuestion.ask says ""
	# for it, as for Cancel).
	asking.ask(shell, "Name the step", ("Step %d, %s %d of %d, is called" % [at.number, at.assembly,
		at.callout_step, at.callout_steps]) if at.in_callout() else "Step %d is called" % at.number,
		at.name, "Save")
	var dialog: BwDialog = asking.dialog
	var box: LineEdit = asking.field.text_box()
	box.placeholder_text = "Build the cockpit"
	box.max_length = BookletLooks.NAME_MOST
	var said: BwDialog.Result = await dialog.answered
	if _naming_question == asking:
		_naming_question = null
	var typed: String = box.text
	if said != BwDialog.Result.PRIMARY or _naming_step == null:
		return
	name_step(_naming_step, typed)


## Step [param at] named [param typed] ("" takes the name off), one undo:
## Name the step…'s answer and the Steps list's name typed in place alike,
## said on the status line as a sentence. A name refused is said, and kept
## off.
func name_step(at: Instructions.Step, typed: String) -> void:
	if shell == null or at == null:
		return
	var refused: String = BookletLooks.name_refused(typed)
	var said: String = refused if not refused.is_empty() \
		else shell.change_look("name", at, {"name": typed})
	if not said.is_empty():
		shell.bar.say(said.left(1).to_upper() + said.substr(1))


## Its row of steps, for a check: how many cells it draws (one a step number)
## for how many of [member _steps], its place, and which are marked.
func row_state() -> Dictionary:
	return {"shown": _row.visible and visible, "cells": _cell_first.size(), "steps": _steps.size(),
		"numbers": _steps[-1].number if not _steps.is_empty() else 0, "rect": _row.get_global_rect(),
		"marked": _marked.keys(), "lit": _current_index(), "found": _hit_set.keys(),
		# The parts each cell was last drawn in: 1, but for the callout's steps
		# of the cell the build is in.
		"drawn": Array(_row_drawn)}


## What the row last drew in each cell (row_state).
var _row_drawn: PackedInt32Array = []


## Which bar is up, for a check: "follower" (Back, the step, Next, the parts,
## Edit steps, Done), "author" (the whole bar), or "phone" (a phone's five).
func bar_state() -> Dictionary:
	var laid: String = "phone" if _compact else ("follower" if _follow_shown() else "author")
	return {"bar": laid, "following": _following, "editing": _editing,
		"edit_words": _edit_button.text if _edit_button != null else "",
		# The line under the row as it reads, and the parts' pictures' name.
		"line": _pieces.text if _pieces.is_visible_in_tree() else "",
		"pictures_named": _strip_slide.accessibility_name if _strip_slide != null else "",
		# A short window's bar: the row of steps on the five's line, and Parts
		# in More's sheet where the line has no room for it.
		"one_line": _one_line, "parts_in_more": _parts_folded}


## Parts on or off for the bar as it is laid: a short window's one line
## keeps its own switch (_parts_on_short).
func _parts_switch() -> bool:
	return _parts_on_short if _one_line else _parts_on


## Parts turned on or off, from the line or from More's sheet: the switch
## of the bar as it is laid, both buttons showing it.
func _parts_toggled(on: bool) -> void:
	if _one_line:
		_parts_on_short = on
	else:
		_parts_on = on
	_parts_button.set_pressed_no_signal(on)
	_parts_in_more.set_pressed_no_signal(on)
	_lay_strip()


# -- find a step by what it places (stepsearch, APP_UX9 #13) -------------------
#
# A builder hunting the step that put on a red 2 x 4 paged through every
# step; LPub3D and Studio's instructions editor find no step by its parts
# either. Here a part's number, its name or its colour typed in the bar lists
# every step that places one, as it is typed, each a button that goes there
# as Next goes to a step (on a shared link's timeline its new parts outlined
# and in view, Main._light_step). The row of steps
# marks them along their top, and Enter goes to each in turn (Shift+Enter
# back), Escape clears it.
#
# The words are read as Edit, Select by, Part number or name and the parts
# list's find read them (SelectBy.wanted): a number ("3001", 3023 for 3023b
# too), a name in the catalogue's words or a builder's ("brick 2 x 4", "2x4
# brick"), a colour the model has by LDraw's or LEGO's name ("red", "dark
# bluish grey"), or a colour and a part together ("red 3001"), every word
# needed. A part in a sub-model is found in the sub-model's own step that
# puts it on, in the callout ("12 · Wing 2/3") or built where it stands ("12 ·
# Wing"), counted for every copy, never in the step that puts the finished
# sub-model on, which places the sub-model and not the part. Nothing found
# says so, and where the part is in the model in another colour, which.
#
# On a phone or a tablet the on-screen keyboard covers the foot of the
# screen, where the bar is: there Find… opens the field and its list in a
# sheet, which the layout for a finger keeps above the keyboard
# (TouchSizing), as it does Move to step… and Name….
#
# In the row of buttons the field is as wide as the row has room for, from
# FindSlot.LEAST to FindSlot.MOST, its words cut to "Find a step" where the
# whole of them would not show. At a fixed 200 it wrapped Instructions and
# Done onto a second line at 1280 x 720 with the bin open, the window a
# first visit gets (smalls6; the row's least was 859 units of its 817).


## The find's field in the row of buttons: no less than LEAST wide, so the
## row's least width (where the flow wraps it) has it at LEAST; as wide as
## the row leaves it, up to MOST, with the rest of the line beyond it, so
## Instructions and Done stay at the line's right-hand end. Its placeholder
## the whole of its words where they show whole, else the short ones.
class FindSlot extends Container:
	const LEAST := 120.0
	const MOST := 240.0
	var field: LineEdit
	var words: String = ""
	var short: String = ""

	func _get_minimum_size() -> Vector2:
		return Vector2(LEAST, field.get_combined_minimum_size().y if field != null else 0.0)

	func _notification(what: int) -> void:
		# Another language's words, or another size of them, need their own
		# width: laid out again.
		if what in [NOTIFICATION_TRANSLATION_CHANGED, NOTIFICATION_THEME_CHANGED]:
			queue_sort()
			return
		if what != NOTIFICATION_SORT_CHILDREN or field == null:
			return
		var wide: float = clampf(size.x, LEAST, MOST)
		fit_child_in_rect(field, Rect2(0.0, 0.0, wide, size.y))
		var font: Font = field.get_theme_font("font")
		var needs: float = font.get_string_size(field.tr(words), HORIZONTAL_ALIGNMENT_LEFT, -1,
			field.get_theme_font_size("font_size")).x \
			+ field.get_theme_stylebox("normal").get_minimum_size().x
		field.placeholder_text = words if wide >= needs else short


func _build_find(row: Container, column: Container) -> void:
	_find = LineEdit.new()
	_find.placeholder_text = "Find a step by part or colour"
	_find.accessibility_name = "Find a step by part or colour"
	_find.tooltip_text = ("The steps that place a part, found by its number (3001), its name "
		+ "(brick 2x4), its colour (red) or both (red 3001). Enter goes to each in turn, "
		+ "Escape clears it")
	_find.clear_button_enabled = true
	# Enter again goes to the next, so the field stays being typed in (and
	# keeps the keys: FocusGuard lets a field go on Enter).
	_find.keep_editing_on_text_submit = true
	_find.set_meta(FocusGuard.KEEP_ON_ENTER, true)
	# Escape empties it and keeps the keys for the next words, as the
	# library's search does, and empty is any field's Escape (FocusGuard:
	# given on, the first Escape had put the timeline away with the find).
	_find.set_meta(FocusGuard.CLEAR_ON_ESCAPE, true)
	_find.text_changed.connect(func(_text: String) -> void: _find_now())
	_find.text_submitted.connect(func(_text: String) -> void: find_next(1))
	_find.gui_input.connect(_find_key)
	_found_line = HFlowContainer.new()
	_found_line.add_theme_constant_override("h_separation", 4)
	_found_line.add_theme_constant_override("v_separation", 4)
	_found_line.visible = false
	_found_said = Label.new()
	_found_said.add_theme_font_size_override("font_size", 11)
	_found_said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_found_line.add_child(_found_said)
	_named["steps_found"] = _found_line
	if not Phone.on():
		var slot := FindSlot.new()
		slot.field = _find
		slot.words = _find.placeholder_text
		slot.short = "Find a step"
		# The line's room beyond the buttons is the field's, as far as MOST,
		# before Instructions and Done take what is left at its end.
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.size_flags_stretch_ratio = 100.0
		slot.add_child(_find)
		row.add_child(slot)
		_find_in_row = slot
		_named["steps_find"] = _find
		column.add_child(_found_line)
		return
	var open: Button = _button("Find…", "Find the steps that place a part, by its number, "
		+ "its name or its colour")
	open.pressed.connect(open_find)
	row.add_child(open)
	_find_in_row = open
	_named["steps_find"] = open
	# The sheet's width, whatever it is: held 260 points wide at the least, it
	# stood past a 375 phone's sides at Interface size 150% (stepsheet).
	_find_box = VBoxContainer.new()
	_find_box.add_theme_constant_override("separation", 6)
	_find_box.add_child(_find)
	_find_box.add_child(_found_line)


## On a phone or a tablet, Find…: the field and its list in a sheet above the
## keyboard, the field ready to type in (BwDialog gives the first field the
## keys). Its ×, Escape or a drag down puts it away, and the steps it found
## stay marked on the row; Return in the field goes to the next found.
func open_find() -> void:
	if _find_sheet != null:
		return
	_find_sheet = _sheet_of(_find_box, "Find a step")
	_find_sheet.answered.connect(func(_said: BwDialog.Result) -> void: _find_sheet = null)


## The field emptied, and with it the list and the row's marks.
func clear_find() -> void:
	if _find == null:
		return
	_find.text = ""
	_find_now()


## Shift+Enter goes back to the step found before (Escape is FocusGuard's).
func _find_key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.shift_pressed \
			and key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		find_next(-1)
		_find.accept_event()


## The steps that place what the field says, listed and marked: at every key,
## within the frame it was typed in.
func _find_now() -> void:
	_find_waiting = false
	var said: String = _find.text.strip_edges()
	if said.is_empty() or _steps.is_empty() or _step_ends.is_empty() or _world == null \
			or _library == null:
		_hits = []
		_hit_set = {}
		_found_line.visible = false
		_row.queue_redraw()
		return
	# Names are found by the parts' search, made ahead as the app starts (the
	# bin asks for it); one typed before it is made waits for it, a frame at a
	# time, rather than hold the window while it is made (_process).
	if not _library.search_ready():
		_library.prepare_search(true)
		_find_waiting = true
		set_process(true)
		_hits = []
		_hit_set = {}
		_say_found("Reading the parts…", false)
		for chip: Button in _found_chips:
			chip.visible = false
		_row.queue_redraw()
		return
	if _lots.is_empty():
		_lots = step_lots(_steps, _world)
	var found: Dictionary = find_in(_lots, _library, said)
	_hits = found["hits"]
	_hit_set = {}
	for hit: Array in _hits:
		_hit_set[int(hit[0])] = true
	var most: int = FOUND_MOST_PHONE if Phone.on() and not Phone.wide() else FOUND_MOST
	var words: String = ""
	if _hits.is_empty():
		words = none_words(_library, said, found["other"])
	elif _hits.size() == 1:
		words = "“%s” is placed in 1 step" % said
	elif _hits.size() <= most:
		words = "“%s” is placed in %d steps: Enter goes to each in turn" % [said, _hits.size()]
	else:
		words = "“%s” is placed in %d steps, the first %d here: Enter goes to each in turn" % [
			said, _hits.size(), most]
	_say_found(words, _hits.is_empty())
	var last: int = _steps[-1].number
	var listed: int = mini(_hits.size(), most)
	for n: int in listed:
		var hit: Array = _hits[n]
		var step: Instructions.Step = _steps[int(hit[0])]
		var chip: Button = _chip(n)
		chip.text = found_words(step, int(hit[1]))
		var placed := Instructions.Step.new()
		placed.parts = hit[2]
		chip.tooltip_text = "%s: %s. Click to show it" % [step.caption(last), placed.summary(_library)]
		chip.set_meta("step", int(hit[0]))
		chip.visible = true
	for n: int in range(listed, _found_chips.size()):
		_found_chips[n].visible = false
	_light_found()
	_row.queue_redraw()


## Nothing found: said so, and where what was asked is in the model in
## another colour, in which ("red 3001" where the 3001s are blue); [param
## other] is find_in's.
static func none_words(library: PartLibrary, said: String, other: Dictionary) -> String:
	if other.size() == 1:
		var colour: PartLibrary.BrickColor = library.color(int(other.keys()[0]))
		if colour != null:
			return "No step places “%s”: the model has it in %s" % [said,
				colour.name.replace("_", " ")]
	if other.size() > 1:
		return "No step places “%s”: the model has it in %d other colours" % [said, other.size()]
	return "No step places “%s”" % said


func _say_found(words: String, none: bool) -> void:
	_found_said.text = words
	_found_said.modulate = Color(1.0, 0.78, 0.6) if none else Color(1, 1, 1, 0.82)
	_found_line.visible = true
	if none:
		for chip: Button in _found_chips:
			chip.visible = false


## The [param n]th of the list's buttons, made the first time it is wanted.
func _chip(n: int) -> Button:
	while _found_chips.size() <= n:
		var chip: Button = _button("", "")
		chip.toggle_mode = true
		chip.custom_minimum_size = Vector2(28, 0)
		chip.pressed.connect(func() -> void: go_to_found(int(chip.get_meta("step", -1))))
		_found_line.add_child(chip)
		_found_chips.append(chip)
	return _found_chips[n]


## How the list names a step found: its number as the booklet prints it, a
## sub-model's step with the sub-model and its place in its own steps, and
## how many it places where that is more than one: "12 · Wing 2/3 ×4".
static func found_words(step: Instructions.Step, count: int) -> String:
	var said: String = str(step.number)
	if step.in_callout():
		Language.keep_name(step.assembly)
		said += " · %s %d/%d" % [step.assembly, step.callout_step, step.callout_steps]
	elif step.callout == 0 and step.authored_step >= 0 and not step.authored_in.is_empty():
		var named: String = Instructions._name_of(step.authored_in)
		Language.keep_name(named)
		said += " · %s" % named
	if count > 1:
		said += " ×%d" % count
	return said


## The found step at [param index] in [member _steps] shown, as Next shows a
## step: the model built to its end ([signal stepped]: a shared link's
## viewer outlines its new parts and frames them).
func go_to_found(index: int) -> void:
	if index < 0 or index >= _step_ends.size():
		return
	_stop_play()
	_show(_step_ends[index])
	stepped.emit()


## Enter: the next step found after the one showing, round to the first;
## Shift+Enter ([param direction] -1) the one before it.
func find_next(direction: int) -> void:
	if _hits.is_empty():
		return
	var at: int = _current_index()
	var pick: int = int(_hits[0][0]) if direction > 0 else int(_hits[-1][0])
	if direction > 0:
		for hit: Array in _hits:
			if int(hit[0]) > at:
				pick = int(hit[0])
				break
	else:
		for n: int in range(_hits.size() - 1, -1, -1):
			if int(_hits[n][0]) < at:
				pick = int(_hits[n][0])
				break
	go_to_found(pick)


## The list's button for the step showing pressed in, the rest not.
func _light_found() -> void:
	if _found_chips.is_empty():
		return
	var lit: int = _current_index()
	for chip: Button in _found_chips:
		if chip.visible:
			chip.set_pressed_no_signal(int(chip.get_meta("step", -1)) == lit)


## What the find lists, for a check: each step found, in step order, with
## its place in the steps, its number, its place in a callout (0 for none),
## how many it places, and its button's words ("" past those listed).
func found_steps() -> Array:
	var out: Array = []
	for n: int in _hits.size():
		var hit: Array = _hits[n]
		var step: Instructions.Step = _steps[int(hit[0])]
		var chip: Button = _found_chips[n] if n < _found_chips.size() else null
		out.append({"index": int(hit[0]), "step": step.number, "inside": step.callout_step,
			"count": int(hit[1]), "words": chip.text if chip != null and chip.visible else ""})
	return out


## The field, or on a phone the sheet's, for a check to type in.
func find_field() -> LineEdit:
	return _find


## Each of [param steps]' parts by part and colour, a Dictionary a step in
## their order: part id -> {LDraw colour -> how many}. A callout's step has
## every copy's (Step.brick_ids); the step that puts a sub-model on, only
## the parts it puts on beside it.
static func step_lots(steps: Array[Instructions.Step], world: BrickWorld) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for step: Instructions.Step in steps:
		var lots: Dictionary = {}
		for brick_id: int in step.brick_ids:
			var brick: BrickWorld.Brick = world.get_brick(brick_id)
			if brick == null:
				continue
			if not lots.has(brick.part_id):
				lots[brick.part_id] = {}
			var colours: Dictionary = lots[brick.part_id]
			colours[brick.color_code] = int(colours.get(brick.color_code, 0)) + 1
		out.append(lots)
	return out


## The steps of [param lots] (step_lots) that place what [param said] asks
## for, read as SelectBy.wanted reads it with the model's colours: {"hits":
## each such step, [its place, how many it places, part id -> how many], in
## their order; "other": where a part was asked in a colour and no step
## places it in that one, each other colour the model has it in -> how many;
## "parts": the model's part ids that answer -> true; "colour": the LDraw
## colour asked, or -1 for any}.
static func find_in(lots: Array[Dictionary], library: PartLibrary, said: String) -> Dictionary:
	var colours: Dictionary = {}
	var ids: Dictionary = {}
	for step_lots: Dictionary in lots:
		for part_id: String in step_lots:
			ids[part_id] = true
			for code: int in step_lots[part_id]:
				colours[code] = true
	# SelectBy is compiled at its first use, not with the window (Later): the
	# timeline is on the first screen. Its Wanted read by name.
	var wanted: RefCounted = Later.script(&"SelectBy").wanted(library, said, colours)
	var any_part: bool = bool(wanted.get("any_part"))
	var wanted_parts: Dictionary = wanted.get("parts")
	var wanted_colour: int = int(wanted.get("colour"))
	# The model's numbers that answer: as they are, or as the number a part
	# moved to (a file's 3794 is 15573).
	var takes: Dictionary = {}
	for part_id: String in ids:
		if any_part or wanted_parts.has(part_id) or wanted_parts.has(library.resolve(part_id)):
			takes[part_id] = true
	var hits: Array = []
	var other: Dictionary = {}
	for index: int in lots.size():
		var count: int = 0
		var parts: Dictionary = {}
		for part_id: String in lots[index]:
			if not takes.has(part_id):
				continue
			var by_colour: Dictionary = lots[index][part_id]
			for code: int in by_colour:
				if wanted_colour < 0 or code == wanted_colour:
					count += int(by_colour[code])
					parts[part_id] = int(parts.get(part_id, 0)) + int(by_colour[code])
				elif not any_part:
					other[code] = int(other.get(code, 0)) + int(by_colour[code])
		if count > 0:
			hits.append([index, count, parts])
	return {"hits": hits, "other": other if hits.is_empty() else {}, "parts": takes,
		"colour": wanted_colour}
