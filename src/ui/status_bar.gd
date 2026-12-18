## The line along the foot of the window.
##
## On the left, what just happened — or, when nothing has, what the tool
## in use does. On the right, while a part is in hand, where it goes if put
## down now, in studs and plates, as LeoCAD's says where its preview stands;
## then the model: how many parts and whether it stands up, what it weighs,
## how big it is (ModelSize: studs and plates, and centimetres), how many are
## selected and,
## while some are, how big they are; what a part snaps to and how far a turn
## goes, and how big a stud is on screen. The counts were a pill over
## the top of the model and the messages a line in the bar beside the
## buttons; every other program keeps both down here.
class_name StatusBar
extends PanelContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

var shell: Shell

## What the model bar says (ModelBar.say): written there, shown here.
var message: Label
## The parts count and the stability, written by the app (main.gd).
var counts: Label
## What the model weighs, after its counts as one line with them ("61 bricks
## · stands up · 52 g"): the model as it is in this frame (ModelSize), every
## part in it, those on their way too. It was the stability check's sum, made
## at most once a second on a worker, so for a second after each change it
## was an earlier model's: the walk's eight 1 x 4s read 8 g just built, 13 g
## with the next part in hand, 12 g after one was turned and put back, then
## 13 g again (docs/APP_UX6.md, weighsure).
var _weight: Label
## The " · " before it.
var _weight_join: Label
## The world's generation it was said for: while a model is laid, the last
## weight said of it stays; a model just opened says none until it is down.
var _weighed_in: int = -1
var _hint: Label
## Where the part in hand goes, while one is (place_words).
var _place: Label
## Whether there is a place to say: shown where it fits (_fit).
var _place_wanted: bool = false
## Beside a line naming a file just written for the person (SaveTo): the
## file manager open on it.
var show_folder: Button
var _selected: Label
## How big the model is, after its counts; while parts are selected, how big
## they are, after "3 selected" (ModelSize).
var _size: Label
## The size's words changed (the model's, or the selection's while parts
## are selected), the frame they did: the frame's inspector says them, the
## bar itself not showing them under the frame.
signal size_said(words: String)
## What the size was worked out for: the model's revision and the selection.
var _size_key: Array = []
## The selection moved on from [member _size_key], and its measure is still
## being worked out (SelectionFacts.is_whole): the bar stays awake to ask.
var _size_owed: bool = false
## How many times the selection changed, heard from the builder.
var _selection_moves: int = 0
var _hears_selection: bool = false
var _settings: Label
var _zoom: Label
var _looked_at: int = 0
## What the app is busy with, when it is: Working, in place of the line on
## the left while it lasts.
var working: Working
## Only the work, and only while there is some: the shared model's viewer,
## which hides the builder's bar but still has slow things to say.
var work_only: bool = false
## Facts only, the studio frame's line (StudioFrame): the count, whether it
## stands and its weight, where the part in hand goes, the size, the
## selection and the snap. What the app says after an act is a note over the
## model's foot there, and no sentence stands in the line.
var facts_only: bool = false
## Under the studio's frame (studio2): the inspector says what is selected.
var framed: bool = false
## The hint on the left when nothing is said and no tool gives one: Simple's
## empty plate, "pick a part, then click the baseplate" (Main, studio3).
var idle_words: String = ""
## While Build your first model runs, its card beside the glow says the one
## thing to do (FirstBuild), and the left says no hint of its own: one
## instruction at a time (uxaudit5 item 3: the guide's line and the tool's
## hint stood one over the other on a phone).
func _guiding() -> bool:
	return shell != null and shell.first_build != null and shell.first_build.guiding()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# The design system's status bar and its words (studioshell): the site's
	# ground, a line along its top, 12-point facts.
	theme = StudioLook.theme()
	theme_type_variation = &"StatusBar"
	# A phone's busy line is one of these with no frame to redress it: it
	# stood as a dark band at a light phone's foot (themefaces).
	BwTheme.follows(self)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	add_child(row)
	# One line on the left for both: what was just said, in full white, or
	# the tool's hint, dimmed, when nothing has been. The bar writes into
	# ``message``, which is held here and never drawn itself.
	message = Label.new()
	message.visible = false
	add_child(message)
	working = Working.new()
	working.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(working)
	# It takes the hint's place, and the fields give way, the moment it
	# shows, before the row is laid out: done in this bar's next frame, the
	# row held Working and the hint's 80 units together for a frame, 7 units
	# wider than a 1280 window at 150% (wide150b, "Laying out 5 parts").
	working.visibility_changed.connect(func() -> void:
		if _hint == null or shell == null:
			return
		_hint.visible = not working.visible
		if not work_only:
			_fit()
		elif working.visible:
			# A phone's busy line has no fields to fit, and its bar kept its
			# 150 beside Cancel: 248 units in a window of 232 at 150%.
			working.give_way(LaidOut.offered(working)))
	_hint = _label(row, 1.0)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.clip_text = true
	# Cut short at a word, never inside one: "Placing Moved to…" was the
	# line at 390 points.
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_hint.custom_minimum_size = Vector2(80, 0)
	# A live region: what the app says here is read out as it is said, by a
	# screen reader that is running, without the keys leaving the model.
	_hint.accessibility_name = "Status"
	_hint.accessibility_live = AccessibilityServer.LIVE_POLITE
	show_folder = Button.new()
	show_folder.text = "Show in folder"
	show_folder.tooltip_text = "Open the folder the file was saved in"
	show_folder.focus_mode = Control.FOCUS_NONE
	show_folder.visible = false
	# The theme's quiet button, as the line's other controls take theirs
	# (studio2: its own hand-drawn faces and an 11-unit word went).
	show_folder.theme_type_variation = &"QuietButton"
	show_folder.pressed.connect(func() -> void: SaveTo.show_in_folder(SaveTo.shown))
	row.add_child(show_folder)
	_make_ask(row)
	_place = _cell(row, "Where the part in hand goes if put down now: studs across (x) and back (z) "
		+ "from the middle of the floor, and plates up from the ground")
	_show_place("")
	counts = _cell(row, "How many parts the model has, and whether it would stand up as built")
	# Part of the counts' field: no line between, the join drawn as the
	# counts' own are.
	_weight_join = _label(row, 0.82)
	_weight_join.text = " · "
	_weight_join.visible = false
	_weight = _label(row, 0.82)
	_weight.tooltip_text = "What the model weighs, each part by its shape: within about 6% of " \
		+ "real bricks on a scale. The baseplate is left out"
	_weight.mouse_filter = Control.MOUSE_FILTER_PASS
	_weight.visible = false
	_size = _cell(row, "How big the model is, or the parts selected: studs across and deep, "
		+ "plates high without the studs on top, and centimetres each way with them")
	_selected = _cell(row, "How many parts are selected")
	_settings = _cell(row, "What a part snaps to, and how far a turn goes: both on the toolbar")
	_zoom = _cell(row, "How big one stud is on the screen at the middle of the view")
	_speaker(row)


## The line's one ask (KeepAsk, guestask): a few words, the act they offer
## and Not now, after what was said and before the facts, standing until it
## is answered or taken away. Where a builder looks while building, never a
## dialog nor anything over the model; the facts give way to it ([method
## _fit]), as they do to Show in folder.
var ask_row: HBoxContainer
var ask_words: Label
## The act, in the theme's link colour (the one thing on the line to press),
## and Not now, the line's quiet flat button: both inside the line's 28, so
## the model's room keeps its height while the ask stands (a 32 button grew
## the line by 4).
var ask_button: LinkButton
var ask_not_now: Button
var _ask_act: Callable = Callable()
var _ask_no: Callable = Callable()


func _make_ask(row: Container) -> void:
	ask_row = HBoxContainer.new()
	ask_row.name = "StatusAsk"
	ask_row.visible = false
	row.add_child(ask_row)
	ask_words = _label(ask_row, 0.82)
	ask_words.mouse_filter = Control.MOUSE_FILTER_PASS
	ask_button = LinkButton.new()
	ask_button.focus_mode = Control.FOCUS_NONE
	ask_button.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	ask_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ask_button.pressed.connect(func() -> void: _ask_answered(true))
	ask_row.add_child(ask_button)
	ask_not_now = Button.new()
	ask_not_now.text = "Not now"
	ask_not_now.focus_mode = Control.FOCUS_NONE
	ask_not_now.theme_type_variation = &"FlatButton"
	ask_not_now.pressed.connect(func() -> void: _ask_answered(false))
	ask_row.add_child(ask_not_now)


## [param words] on the line, [param act_words] the press that does [param act],
## [param tip] what it gives, said under the pointer; Not now [param not_now].
## Either press takes it away.
func show_ask(words: String, act_words: String, tip: String, act: Callable, not_now: Callable) -> void:
	ask_words.text = words
	ask_words.tooltip_text = tip
	ask_button.text = act_words
	ask_button.tooltip_text = tip
	ask_not_now.tooltip_text = "Not for this model: it stays kept in this browser"
	_ask_act = act
	_ask_no = not_now
	ask_row.visible = true
	if is_inside_tree():
		_fit()


## The ask taken away unanswered (another model open, an account signed in).
func drop_ask() -> void:
	_ask_act = Callable()
	_ask_no = Callable()
	if ask_row != null and ask_row.visible:
		ask_row.visible = false
		if is_inside_tree():
			_fit()


## Whether the ask stands on the line now.
func asking() -> bool:
	return ask_row != null and ask_row.visible


func _ask_answered(yes: bool) -> void:
	var then: Callable = _ask_act if yes else _ask_no
	drop_ask()
	if then.is_valid():
		then.call()


## The quick mute at the line's far end (Settings, Sound and touch): the
## speaker, crossed while sound is off. A click turns every sound of
## building on or off; a right click opens Sound and touch.
var mute: Button


func _speaker(row: Container) -> void:
	# The design system's flat picture button (FlatButton: 28 tall, its 16
	# picture in the muted ink, the ink under the pointer). A bare Button took
	# the secondary's 14 either side, and with its picture made to fit what
	# was left, 28 across less 28 of padding, the speaker was drawn nowhere
	# (contrast2: 1.0:1, nothing at the line's end).
	mute = Button.new()
	mute.theme_type_variation = &"FlatButton"
	mute.focus_mode = Control.FOCUS_NONE
	mute.accessibility_name = "Sound"
	mute.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mute.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT \
				and shell != null:
			shell.run("sound_settings")
			mute.accept_event())
	mute.pressed.connect(func() -> void: FeelAudio.set_on(not FeelAudio.on()))
	row.add_child(mute)
	_show_speaker()
	FeelEvents.hub().changed.connect(_show_speaker)


func _show_speaker() -> void:
	var on: bool = FeelAudio.on()
	mute.icon = Icons.icon_for("res://assets/ui/tools/%s.svg" % ("sound" if on else "sound_off"), 16.0,
		Icons.density(self) if is_inside_tree() else 1.0)
	mute.tooltip_text = ("Sound is on: click to mute it. Right-click for Sound and touch." if on
		else "Sound is off: click to hear parts snap on again. Right-click for Sound and touch.")


func _label(row: Container, alpha: float) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"StatusText"
	label.self_modulate.a = alpha
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	return label


## For the shared model's viewer: nothing but the work, and only while
## there is some.
func only_the_work() -> void:
	work_only = true
	for label: Label in [_place, counts, _size, _selected, _settings, _zoom]:
		label.visible = false
		(label.get_meta("line") as Control).visible = false
	_weight.visible = false
	_weight_join.visible = false
	mute.visible = false
	visible = Working.is_busy()


## A field on the right, with a line before it and a tooltip saying what
## it is.
func _cell(row: Container, says: String) -> Label:
	var line := VSeparator.new()
	line.add_theme_constant_override("separation", 16)
	line.modulate = Color(1, 1, 1, 0.4)
	row.add_child(line)
	var label: Label = _label(row, 0.82)
	label.tooltip_text = says
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.set_meta("line", line)
	return label


## When the hint shown first differed from the one wanted, in microseconds.
var _hint_asked_us: int = -1


func _process(_delta: float) -> void:
	if shell == null:
		return
	# While something is being worked on, that is what the left says.
	var busy: bool = Working.is_busy()
	# No hint while Build your first model's card says the step.
	var guiding: bool = _guiding()
	if _hint.visible == (busy or facts_only or guiding):
		_hint.visible = not busy and not facts_only and not guiding
	if work_only:
		if visible != busy:
			visible = busy
		if busy and working.visible:
			working.give_way(LaidOut.offered(working))
		Wake.rest(self)
		return
	# The line on the left at once, every frame: what was said, or the hint.
	var said: String = message.text
	# Or, while Check stability's marks are on the floor, its readout; or,
	# while View, Stress is on, what the part pointed at carries.
	if said.is_empty():
		said = shell.balance_line()
	if said.is_empty() and shell.stress != null:
		said = shell.stress.line()
	# Help, What's This?: the next click is a question.
	if WhatsThis.is_asking():
		said = WhatsThis.ASKING
	var line: String = said if not said.is_empty() else (idle_words if not idle_words.is_empty() \
		else shell.verbs.hint_phrase())
	_wants_room = not said.is_empty() or shell.verbs.hint_wants_room()
	var showable: bool = not busy and SaveTo.names(said)
	if show_folder.visible != showable:
		show_folder.visible = showable
	# The hint says what a click does on what the pointer is over, so a step
	# onto a part or off one changes it: drawn at the pace the device draws,
	# as the outline round that part is (PointerPace). Anything said, at once.
	if _hint.text != line:
		if _hint_asked_us < 0:
			_hint_asked_us = Time.get_ticks_usec()
		if not said.is_empty() or PointerPace.now((Time.get_ticks_usec() - _hint_asked_us) / 1000.0):
			_hint.text = line
			# The whole line under the pointer, the tool's whole hint too: cut
			# at a word where the bar is narrow, the rest was nowhere (ux16);
			# a tool's hint is shown as its phrase (EditVerbs.hint_phrase).
			_hint.tooltip_text = line if not said.is_empty() or not idle_words.is_empty() \
				else shell.verbs.hint()
			_hint.modulate.a = 1.0 if not said.is_empty() else 0.62
			_hint_asked_us = -1
	else:
		_hint_asked_us = -1
	# Where the part in hand goes, as it moves: every frame, as the ghost is.
	_show_place(place_words())
	# How big, and how many selected, in the frame the model or the
	# selection changed: the two stand side by side and say one selection.
	var count: int = shell.builder.selection.size()
	_selected.text = "%d selected" % count if count > 0 else "nothing selected"
	_show_weight()
	_show_size()
	var now: int = Time.get_ticks_msec()
	if now - _looked_at >= 150:
		_looked_at = now
		var snap: String = {"stud": "stud", "half": "½ stud", "half_plate": "½ plate",
			"free": "free"}.get(shell.verbs.snap, shell.verbs.snap)
		_settings.text = "snap %s · turn %d°" % [snap, roundi(shell.verbs.turn_step)]
		_zoom.text = "1 stud ≈ %d px" % roundi(_stud_on_screen())
	_fit()
	# At rest, asleep (Wake), unless a step of the pointer's hint is
	# waiting for the device's pace, or a big selection's size is still
	# being worked out: anything said, an edit, the camera, the pointer and
	# a drawn frame wake it.
	if _hint_asked_us < 0 and not _size_owed:
		Wake.rest(self)


## Room the line on the left keeps, px, before a field on the right goes.
const HINT_ROOM := 160.0

## Whether the line on the left is something said (white, gone after a few
## seconds), or the hint of a part in hand on a joint, which says what the
## keys do there (EditVerbs.hint_wants_room): not the tool's standing hint.
var _wants_room: bool = false


## The fields on the right fitted to the bar, every frame, as what they say
## changes: where they would not all fit beside the line on the left, the
## least wanted goes first (how big a stud is on screen, then the snap and
## turn, then the size, the weight and the selection; then where the part in
## hand goes, and last the counts), so none runs past the window's edge. On a
## narrow screen the first two go whatever room is left, as before. The left
## keeps the room of what stands there: Working's bar and Cancel while the
## app works, wider than the hint's room, pushed a Studio file's long
## stability line, and Account and the Properties tab with it, past a 1280
## window's right edge (ux13's walk, p6_05).
##
## The place and the counts go too, last: kept whatever the room, in a window
## 390 points across they made the bar up to 778 units wide in a window of
## 424, and the window's whole column with it, the header included. Its row,
## given 623 units or more, came onto one line from two, and the model's room
## grew 22 units at its top; as what the bar said changed after a part was
## put down or taken back, the room flipped between 748 and 770 units tall,
## and the view glided 11 px after every brick (room390).
func _fit() -> void:
	var window: float = get_viewport().get_visible_rect().size.x
	var narrow: bool = window < 900.0
	# The bar's own width, or the window's past where it starts when the
	# fields have already pushed the bar wider than that.
	var room: float = minf(size.x, window - global_position.x)
	# Under the studio's frame the selection's count and size are the
	# inspector's, and the stud's size on the screen no fact a builder reads
	# (docs/STUDIO_LAYOUT.md: the parts and weight, snap and turn).
	var shown: Dictionary = {_place: _place_wanted, counts: true,
		_zoom: not narrow and not facts_only and not framed, _settings: not narrow,
		_size: not _size.text.is_empty() and not framed, _selected: not framed}
	var left: float = HINT_ROOM if not facts_only else 0.0
	# What the app says after an act keeps the room its words take, for the
	# few seconds it stands: the fields give way and come back once it goes.
	# Cut at HINT_ROOM's share, "no room to turn it there (what it would hit
	# is lit up): it is in…" lost "Esc puts it back" at 1280, and Connect's
	# "— 2 points, Esc stops" (ux16's walks). A part in hand on a joint's
	# hint too, while it is there: what R, T and N do on the joint.
	# A phone's bar, narrow, stays as it was.
	if _wants_room and _hint.visible and not narrow:
		left = maxf(left, _words_wide(_hint) + 8.0)
	if working.visible:
		# Its bar gives way first, inside the room the bar has (Working).
		working.give_way(room - get_theme_stylebox("panel").get_minimum_size().x)
		left = maxf(left, working.get_combined_minimum_size().x)
	var needed: float = get_theme_stylebox("panel").get_minimum_size().x + left
	for label: Label in shown:
		if bool(shown[label]):
			needed += _width(label)
	# The weight, said beside the counts whenever there is one (_show_weight).
	var weighed: bool = not _weight.text.is_empty()
	var weight_wide: float = _weight_join.get_minimum_size().x + _weight.get_minimum_size().x
	if weighed:
		needed += weight_wide
	if show_folder.visible:
		needed += show_folder.get_combined_minimum_size().x
	if ask_row != null and ask_row.visible:
		needed += ask_row.get_combined_minimum_size().x
	# The speaker at the far end stays, whatever the room.
	if mute.visible:
		needed += mute.get_combined_minimum_size().x
	for least: Label in [_zoom, _settings, _size, _weight, _selected, _place, counts]:
		if needed <= room:
			break
		if least == _weight:
			if weighed:
				weighed = false
				needed -= weight_wide
		elif bool(shown[least]):
			shown[least] = false
			needed -= _width(least)
	# The weight is one line with the counts: it goes with them.
	weighed = weighed and bool(shown[counts])
	for label: Label in shown:
		if label.visible != bool(shown[label]):
			label.visible = shown[label]
			(label.get_meta("line") as Control).visible = shown[label]
	if _weight.visible != weighed:
		_weight.visible = weighed
		_weight_join.visible = weighed


## How wide [param label]'s words are drawn on one line, uncut, in the
## language they are drawn in.
static func _words_wide(label: Label) -> float:
	var font: Font = label.get_theme_font("font")
	return font.get_string_size(label.atr(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1,
		label.get_theme_font_size("font_size")).x


## A field's width and the line before it.
static func _width(label: Label) -> float:
	return label.get_minimum_size().x + (label.get_meta("line") as Control).get_minimum_size().x


## What the model weighs, beside its counts, every frame: worked out again
## in the frame the model changes (ModelSize.of_model keeps it for the
## revision), the parts on their way in. Not while a model is laid, part of
## it down: the weight said before stays, and a model just opened says none
## until it is all down, so its first number is its weight. Shown by _fit,
## where it fits.
func _show_weight() -> void:
	var world: BrickWorld = shell.world
	var words: String = ""
	if world != null and shell.library != null and not counts.text.is_empty():
		if world.is_being_laid():
			if world.generation() == _weighed_in:
				return
		else:
			var store: ModelStore = shell.store
			var model: ModelSize = ModelSize.of_model(world, shell.library,
				store.scenery if store != null else {}, ModelSize.coming(store))
			if not model.is_empty():
				words = model.grams_words()
				_weighed_in = world.generation()
	if _weight.text != words:
		_weight.text = words


## The model's size beside its counts, or the selection's beside "3
## selected": worked out again in the frame either changes, and only then.
func _show_size() -> void:
	var builder: Builder = shell.builder
	var world: BrickWorld = shell.world
	if builder == null or world == null or shell.library == null:
		return
	if not _hears_selection:
		_hears_selection = true
		builder.selection_changed.connect(func(_count: int) -> void: _selection_moves += 1)
	var scenery: Dictionary = shell.store.scenery if shell.store != null else {}
	var picked: bool = not builder.selection.is_empty()
	var key: Array = [world.get_instance_id(), world.shape_revision, world.generation(),
		scenery.size(), _selection_moves if picked else -1, builder.selection.size(),
		ModelSize.coming(shell.store).size()]
	# The words shown are always [member _size_key]'s: back to it (a select
	# all let go before it was measured), nothing is owed.
	if key == _size_key:
		_size_owed = false
		return
	var measured: ModelSize
	if picked:
		# Measured once a change for every panel (SelectionFacts): Properties
		# measured the same parts in the frame before, all of Orthanc's on
		# Ctrl-A. A big selection's measure once it is worked out, over the
		# frames after it is made (perfbulk): until then the words before
		# stay, beside what they measured, and the latest facts are asked
		# again every frame, the bar awake meanwhile (_process). Never a
		# blank waiting on one facts object: facts the model or the
		# selection moved on from never finish, and the key, back to the one
		# last measured, kept the blank for good (bulkrev F1).
		var facts: SelectionFacts = SelectionFacts.of(builder, world, shell.library)
		if not facts.is_whole():
			_size_owed = true
			return
		measured = facts.size()
	else:
		measured = ModelSize.of_model(world, shell.library, scenery, ModelSize.coming(shell.store))
	_size_owed = false
	_size_key = key
	var words: String = measured.words()
	var changed: bool = _size.text != words
	_size.text = words
	# Beside what it measures: the model's after its counts and weight.
	var after: Label = _selected if picked else _weight
	var row: Node = _size.get_parent()
	var line: Control = _size.get_meta("line")
	if line.get_index() != after.get_index() + 1:
		changed = true
		row.remove_child(line)
		row.remove_child(_size)
		var at: int = after.get_index() + 1
		row.add_child(line)
		row.move_child(line, at)
		row.add_child(_size)
		row.move_child(_size, at + 1)
	# Said once it stands beside what it measures (fields' size_after).
	if changed:
		size_said.emit(words)


## Where the part in hand goes if put down now: "x 2½, z −1 studs · 3 plates
## up", its middle across and back from the middle of the floor, to the
## half stud, and its foot over the ground, to the quarter plate (a 2 LDU
## cell); a finer snap's places to the hundredth, the line's every number
## then (amounts). "" with nothing in hand, or in hand and aimed nowhere.
func place_words() -> String:
	var box: Variant = landing()
	if box == null:
		return ""
	var at: AABB = box
	var middle: Vector3 = at.get_center()
	var up: float = at.position.y / BrickLattice.PLATE
	var said: PackedStringArray = amounts([middle.x / BrickLattice.STUD,
		middle.z / BrickLattice.STUD, absf(up)])
	var height: String = "on the ground"
	if absf(up) >= 0.005:
		var plates: String = said[2]
		height = ("1 plate up" if plates == "1" else "%s plates up" % plates) if up > 0.0 \
			else ("1 plate down" if plates == "1" else "%s plates down" % plates)
	return "x %s, z %s studs · %s" % [said[0], said[1], height]


## Where what is in hand lands, in LDU: the box round it, its foot where
## the part's lowest point is; null with nothing in hand or aimed nowhere.
## Several parts in hand (Carry): the box round them all, worked out once
## for what is held and moved with the group's frame.
func landing() -> Variant:
	var builder: Builder = shell.builder if shell != null else null
	if builder == null:
		return null
	if builder.is_carrying():
		var carry: Carry = builder.carrying
		if not carry.is_aimed():
			return null
		var held: Variant = _carried_bounds(carry)
		if held == null:
			return null
		return Transform3D(Basis(Vector3.UP, carry.turns * PI * 0.5), carry.pivot()) * (held as AABB)
	if builder.ghost_place() == null:
		return null
	var part: Lbm.PartMesh = shell.library.mesh_for(builder.held_part)
	if part == null:
		return null
	var pose: Transform3D = builder.ghost_transform()
	var box: AABB = pose * part.bounds
	var low: float = part.lowest_at(pose)
	return AABB(Vector3(box.position.x, low, box.position.z),
		Vector3(box.size.x, box.end.y - low, box.size.z))


## The parts held, in the group's own frame: one box, kept while the same
## parts are in hand.
var _carried: Array = []
var _carried_box: AABB = AABB()


func _carried_bounds(carry: Carry) -> Variant:
	if is_same(carry.items, _carried) and not _carried.is_empty():
		return _carried_box
	var box := AABB()
	var first: bool = true
	for item: Dictionary in carry.items:
		var part: Lbm.PartMesh = shell.library.mesh_for(str(item["part"]))
		# A part still on its way has no shape yet: asked again next frame.
		if part == null:
			return null
		var here: AABB = (item["at"] as Transform3D) * part.bounds
		box = here if first else box.merge(here)
		first = false
	if first:
		return null
	_carried = carry.items
	_carried_box = box
	return box


## A number of studs or plates as the bar writes it: whole, or with ¼, ½
## or ¾, or to the hundredth; "−" before one below.
static func amount(value: float) -> String:
	return amounts([value])[0]


## Numbers of studs or plates said on one line, in one style: in quarters
## ("4½ × 8 studs") when every one is a whole quarter, and otherwise each to
## the hundredth ("4.5 × 10.8 studs, 15 plates high"). Each said alone, the
## car's size put a fraction beside a decimal: "4½ × 10.8 studs"
## (docs/APP_UX6.md, weighsure). "−" before one below.
static func amounts(values: Array) -> PackedStringArray:
	var quarters: bool = true
	for value: float in values:
		var size: float = absf(value)
		var part: float = size - floori(size + 0.005)
		quarters = quarters and (part < 0.005 or absf(part - 0.25) < 0.005
			or absf(part - 0.5) < 0.005 or absf(part - 0.75) < 0.005)
	var out := PackedStringArray()
	for value: float in values:
		var sign: String = "−" if value <= -0.005 else ""
		var size: float = absf(value)
		var whole: int = floori(size + 0.005)
		var part: float = size - whole
		if not quarters:
			# Bare when whole: String.num keeps a whole number's ".0",
			# and the car was "15.0 plates high".
			var cents: int = roundi(size * 100.0)
			out.append(sign + (str(cents / 100) if cents % 100 == 0 else String.num(cents / 100.0, 2)))
		elif part < 0.005:
			out.append(sign + str(whole))
		else:
			var mark: String = "¼" if part < 0.375 else ("½" if part < 0.625 else "¾")
			out.append(sign + ("" if whole == 0 else str(whole)) + mark)
	return out


## Where the part in hand goes, said: shown while there is a place, where
## _fit finds it room.
func _show_place(words: String) -> void:
	_place_wanted = not words.is_empty() and not work_only
	if _place.text != words:
		_place.text = words
	if not _place_wanted and _place.visible:
		_place.visible = false
		(_place.get_meta("line") as Control).visible = false


## A stud's width in interface units, at the distance the view turns about.
func _stud_on_screen() -> float:
	var camera: CadCamera = shell.camera
	if camera == null:
		return 0.0
	var per: float = camera._ldu_per_pixel()
	return BrickLattice.STUD / per if per > 0.0 else 0.0


## The fields, for a check to read.
func fields() -> Dictionary:
	return {"message": message.text, "hint": shell.verbs.hint(), "line": _hint.text,
		"place": _place.text if _place.visible else "",
		# As read: the weight is one line with them.
		"counts": counts.text + (_weight_join.text + _weight.text if _weight.visible else ""),
		"weight": _weight.text if _weight.visible else "",
		"size": _size.text if _size.visible else "",
		"size_after": "selected" if _size.get_index() > _selected.get_index() else "counts",
		"selected": _selected.text, "settings": _settings.text,
		"zoom": _zoom.text, "show_folder": show_folder.visible}
