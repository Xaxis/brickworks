## The conversation with the design assistant.
##
## Describe what you want, watch it get built, ask for a change. The
## panel shows what the assistant is doing while it works — which part it
## is looking up, what a check came back with, which repair attempt it is
## on — because a design takes minutes and a spinner for that long is
## indistinguishable from a hang.
##
## Its look (assistantui, 12-25; the owner: "the 'assistant' panel is just
## ugly ui/ux and needs to be fully improved"), drawn first in
## bench/results/assistantui-2026-12-25/layout.png and built to it from the
## theme's roles alone: a header, the conversation, and the composer pinned
## at the foot. The person's words in a soft bubble at the right, the
## assistant's as plain words; a run as a status line, its current step and
## its earlier steps folded into one quiet line that opens; a failure in one
## card that says what to do, with Try again; the composer one rounded field
## (Enter sends, Shift+Enter breaks a line, Esc leaves) whose send is Stop
## while a run works. New words are followed only while the reader is at the
## foot; scrolled up, Latest waits over it.
class_name ChatPanel
extends PanelContainer

const PLACEHOLDER := "Describe something to build…"
## The brief's box once there is a conversation: what comes next is a change.
const CHANGE_PLACEHOLDER := "Ask for a change…"

## Openers offered on an empty conversation, three, filled into the box for
## the person to send or change (nothing is sent by a press: a design costs
## the person money). Concrete rather than clever: the kind of thing that
## works, with the two levers that matter most, size and subject. With a
## model of the person's own on the baseplate, about that model instead.
const SUGGESTIONS: Array[String] = [
	"a small lighthouse on a rocky base",
	"a red sports car, about 60 pieces",
	"a park bench and a tree",
]
const MODEL_SUGGESTIONS: Array[String] = [
	"Add details to this model",
	"Make this model sturdier where it is weak",
	"Give this model a small scene to stand in",
]
## Main's: whether the next design starts from nothing (a bare baseplate, or
## the example car a first visit opens on, which a design takes off). Its
## openers are then new models; otherwise they are about the model there.
var starts_fresh: Callable = func() -> bool:
	return assistant == null or assistant.world == null \
		or assistant.world.brick_count() <= assistant.scenery.size()

var assistant: Assistant
## What the head's fold does, under the studio's frame: the right column to
## its rail (panelfold, Main.fold_side). Not set elsewhere, and no fold shows.
var fold: Callable

var _log: VBoxContainer
var _scroll: ScrollContainer
## The conversation's place: the scroll and, over its foot, Latest.
var _stage: Control
## Latest: back to the newest words, shown while the reader is scrolled up and
## something new has come below.
var _jump: Button
## Whether new words are followed: true while the reader is at the foot, and
## again whenever they send something themselves.
var _follow: bool = true
## The composer's rounded field, ringed while its box is typed in.
var _field: PanelContainer
## Stop, in the send's place while a run asked here works.
var _halt: Button
## New chat, in the head once there is a conversation.
var _new: Button
## What was last asked, for Try again: [words, about a selection].
var _last_ask: Array = []
## The panel's whole, scrolled where its column is shorter than it.
var _whole: ScrollContainer
var _input: TextEdit
## Add a picture of it: a picture alone in the composer's row, its count beside
## it once there is one.
var _reference: Button

## Somebody wants to hand in a picture of what they are asking for.
signal reference_wanted

## How many references are in hand, so the button can say so.
func references_are(count: int) -> void:
	if _reference == null:
		return
	_reference.text = ("" if count == 0
		else Language.count(count, "%d picture of it", "%d pictures of it") % count)
	_reference.tooltip_text = ("Add a picture of it: a photo or drawing of the thing you want built. "
		+ "Its proportions get measured off this rather than remembered.")
var _send: Button
var _status: Label
var _suggestions: VBoxContainer
var _composer: VBoxContainer
var _key_form: KeyForm
var _footer: HBoxContainer
## Which key is in use, by its fingerprint, never the key itself.
var _which_key: Label
## "Change key". It once said "Sign out", which is not what anyone looks
## for to replace a key.
var _out: LinkButton
## Design on a Claude plan instead of a key: see [ConnectorForm].
var _connector_form: ConnectorForm
var _spinner_at: int = 0
## A run asked here is going: the send gives its place to Stop.
var _working: bool = false:
	set(on):
		_working = on
		if _halt != null:
			_halt.visible = on
			_send.visible = not on
var _settings: HFlowContainer
var _which: OptionButton
var _how_hard: OptionButton
## What the last design cost, kept so it survives the status line being
## overwritten by whatever happens next.
var _bill: String = ""

## The finished model's build steps, or its parts list, asked for from
## the card that says it is done — the two things a set is besides the
## model, one button away at the moment someone has one.
signal steps_wanted
signal parts_list_wanted
## The offer on the card of a big model built in sections: its hidden parts
## coloured by section, as big sets are inside. Only offered: pressing it
## opens the preview (HiddenColoursPanel), and nothing changes until the
## person applies it there.
signal hidden_colours_wanted
## Whether the model just built is one to offer that for: Main's.
var offers_hidden_colours: Callable = func() -> bool: return false

## A design is about to start from nothing, rather than revise one.
## Emitted before the assistant is asked, so whatever owns the baseplate
## can make room first.
signal designing(brief: String)
## Something was asked of the panel, a design or a change to one, before
## [signal designing]: Main notes where the view is, to frame what comes.
signal asked
## The person's own run from this panel ended by itself, not stopped:
## [param what] is "design" (a design or a change to one) or "sketches"
## (three to choose from), [param ok] whether it made what was asked. Main's
## done note says so when nobody is looking (DoneNote). A session's from
## outside is said in its own chat, and not here.
signal run_ended(ok: bool, what: String)

## The card a running design is shown on, while it runs.
##
## A design takes minutes. Before this it showed one line of 11-point
## grey text at the foot of the panel, each step replacing the last, and
## nothing on the baseplate until the first brick was written — which on
## Opus at high effort is a minute and a half of thinking and looking
## things up. Watched in the browser, that is a page that has done
## nothing, and it was reported as "the assistant doesn't work at all".
var _run: PanelContainer = null
var _run_icon: TextureRect
## The run's earlier steps, folded into this one quiet line until opened.
var _run_fold: Button
var _run_title: Label
var _run_clock: Label
var _run_now: Label
var _run_past: VBoxContainer
var _run_stop: Button
var _run_hint: Label
var _run_started: int = 0
## How many past steps a card keeps. The app's own design shows the last
## few; Claude's every one, since the card is the only record of what it did.
var _run_keep: int = RUN_STEPS
## Steps kept on the card, oldest dropped first.
const RUN_STEPS := 6


func _ready() -> void:
	# As wide as its column (Main.SIDE_WIDE, 260 under 1200), never wider:
	# a width of its own here, 340 with rows that did not wrap, held it past
	# the column, which cut its words at every desktop size (uxaudit2).
	_build()
	set_process(true)


func _build() -> void:
	# A side panel of the frame's: its ground and the line on the model's
	# side, the panel's room inside (PanelPad), as the inspector is. It was a
	# translucent dark drawn here.
	theme_type_variation = &"FrameRight"
	var pad := MarginContainer.new()
	pad.theme_type_variation = &"PanelPad"
	add_child(pad)

	# Scrolled as a whole where the panel is shorter than what it holds: on a
	# phone on its side the key's form and Connect Claude ran off the foot
	# (phone, 2026-10-30). Where it fits, the conversation takes the height.
	var whole := ScrollContainer.new()
	whole.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pad.add_child(whole)
	_whole = whole
	var root := VBoxContainer.new()
	root.theme_type_variation = &"ChatColumn"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	whole.add_child(root)

	# The head: the title, New chat once there is something to start afresh
	# from, and the fold.
	var header := HBoxContainer.new()
	header.theme_type_variation = &"ChatRow"
	root.add_child(header)
	var title := Label.new()
	title.text = "Assistant"
	# A side panel's title, as the inspector's (PanelTitle, uxaudit): it was
	# 16, off the type scale and larger than every other panel's.
	title.theme_type_variation = &"PanelTitle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(title)
	_new = Button.new()
	_new.theme_type_variation = &"IconButton"
	_new.focus_mode = Control.FOCUS_NONE
	_new.tooltip_text = "New chat: start a fresh conversation. The model stays."
	_new.accessibility_name = "New chat"
	_new.visible = false
	_new.pressed.connect(new_chat)
	header.add_child(_new)
	# Its fold at the head's outer corner, as every side panel's (panelfold):
	# under the studio's frame alone, which hands it [member fold].
	if fold.is_valid():
		var folds: Button = (load("res://src/ui/studio/fold_rail.gd") as GDScript).call("fold_button", "right",
			"Hide the assistant ({panel_right})", func() -> void: fold.call())
		header.add_child(folds)

	# The conversation, and Latest over its foot.
	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	root.add_child(_stage)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_stage.add_child(_scroll)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void:
		_follow = _at_foot()
		if _follow:
			_jump.visible = false)

	_log = VBoxContainer.new()
	_log.theme_type_variation = &"ChatLog"
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_log)
	# The bubbles' widths follow the column's (a phone turned, the column
	# folded narrower under 1200).
	_log.resized.connect(func() -> void:
		for row: Node in _log.get_children():
			if row.get_child_count() > 0 and row.get_child(0).has_meta(&"chat_you"):
				_hold_bubble(row.get_child(0) as PanelContainer, row.get_child(0).get_meta(&"chat_you") as Label))

	_jump = Button.new()
	_jump.theme_type_variation = &"ChatJump"
	_jump.text = "Latest"
	_jump.tooltip_text = "Back to the newest words"
	_jump.focus_mode = Control.FOCUS_NONE
	_jump.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_jump.visible = false
	_stage.resized.connect(_place_jump)
	_jump.pressed.connect(func() -> void:
		_follow = true
		_jump.visible = false
		LaidOut.to_end(_scroll))
	_stage.add_child(_jump)

	_suggestions = VBoxContainer.new()
	_suggestions.theme_type_variation = &"ChatColumn"
	_log.add_child(_suggestions)
	_show_suggestions()

	_status = Label.new()
	_status.theme_type_variation = &"StatusText"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status)

	# The composer and the key form occupy the same place and only one is
	# ever shown. Siblings rather than a rebuilt bottom half, so a
	# half-typed brief survives the key being changed.
	_composer = VBoxContainer.new()
	_composer.theme_type_variation = &"ChatRun"
	root.add_child(_composer)

	# One rounded field: what the request is about, the words, and a row of
	# what goes with them (a picture, Sketch first) and the send.
	_field = PanelContainer.new()
	_field.theme_type_variation = &"Composer"
	_composer.add_child(_field)
	var inside := VBoxContainer.new()
	inside.theme_type_variation = &"FieldColumn"
	_field.add_child(inside)

	# What the next request is about, when it is about a selection: a chip
	# over the brief, taken off with its cross.
	_chip = PanelContainer.new()
	_chip.theme_type_variation = &"ChatChip"
	_chip.visible = false
	_chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var chip_row := HBoxContainer.new()
	chip_row.theme_type_variation = &"ChatRow"
	_chip.add_child(chip_row)
	_chip_words = Label.new()
	_chip_words.theme_type_variation = &"ChatChipText"
	_chip_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# One line, as short as "About 3 selected parts": wrapping, it stood three
	# lines tall in a narrow pill.
	chip_row.add_child(_chip_words)
	_chip_clear = Button.new()
	_chip_clear.theme_type_variation = &"ChatFold"
	_chip_clear.focus_mode = Control.FOCUS_NONE
	_chip_clear.tooltip_text = "Ask about the whole model instead"
	Icons.glyph_button(_chip_clear, "close", _chip_clear.tooltip_text)
	_chip_clear.pressed.connect(stop_asking_about)
	chip_row.add_child(_chip_clear)
	inside.add_child(_chip)

	_input = TextEdit.new()
	_input.theme_type_variation = &"ComposerText"
	_input.placeholder_text = PLACEHOLDER
	_input.custom_minimum_size = Vector2(0, 44)
	_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_input.scroll_fit_content_height = true
	_input.accessibility_name = "What to build, or what to change"
	_input.gui_input.connect(_on_input_key)
	_input.focus_entered.connect(func() -> void: _field.theme_type_variation = &"ComposerFocus")
	_input.focus_exited.connect(func() -> void: _field.theme_type_variation = &"Composer")
	_input.text_changed.connect(_fit_input)
	inside.add_child(_input)

	var send_row := HBoxContainer.new()
	send_row.theme_type_variation = &"ChatRow"
	inside.add_child(send_row)

	# A picture of what is wanted, before a word of the brief.
	#
	# Asked for a named real thing, the assistant works from its own
	# memory of what that thing looks like and nothing in the loop can
	# disagree. A photograph is the one input that can.
	_reference = Button.new()
	_reference.theme_type_variation = &"ChatFold"
	_reference.focus_mode = Control.FOCUS_NONE
	_reference.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_reference.tooltip_text = ("Add a picture of it: a photo or drawing of the thing you want built. "
		+ "Its proportions get measured off this rather than remembered.")
	_reference.accessibility_name = "Add a picture of it"
	_reference.pressed.connect(func() -> void: reference_wanted.emit())
	send_row.add_child(_reference)

	# Three quick massings to choose from before a full design is paid for
	# (Assistant.sketch): on by default for a first design, and not there
	# for a change to one, which has a model to work from already.
	_sketch_first = CheckBox.new()
	_sketch_first.text = "Sketch first"
	_sketch_first.button_pressed = true
	_sketch_first.focus_mode = Control.FOCUS_NONE
	_sketch_first.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sketch_first.tooltip_text = ("Three quick massing sketches to choose from, "
		+ "on a cheaper Claude, before the full design is begun.")
	send_row.add_child(_sketch_first)

	var room := Control.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	send_row.add_child(room)

	_send = Button.new()
	_send.theme_type_variation = &"ChatSend"
	_send.text = "Build it"
	_send.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_send.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_send.tooltip_text = "Send (Enter). Shift+Enter starts a new line."
	# Read out by a screen reader, and said by Help, What's This?.
	_send.accessibility_description = ("Sends what is written above to the assistant, which "
		+ "designs it and builds it in the model; with parts chosen over the box, it works on those")
	_send.pressed.connect(_on_send)
	send_row.add_child(_send)

	_halt = Button.new()
	_halt.theme_type_variation = &"ChatSend"
	_halt.text = "Stop"
	_halt.tooltip_text = "Stop, and put back what was there before"
	_halt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_halt.visible = false
	_halt.pressed.connect(func() -> void: stop_run())
	send_row.add_child(_halt)

	_build_settings()

	_footer = HBoxContainer.new()
	_footer.theme_type_variation = &"ChatRow"
	_composer.add_child(_footer)

	_which_key = Label.new()
	_which_key.theme_type_variation = &"PanelNote"
	_which_key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_which_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Another AI's line names its provider and model, longer than the column.
	_which_key.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer.add_child(_which_key)

	_out = Look.link("Change key", 12)
	_out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_out.tooltip_text = "Forget this key and paste another"
	_out.pressed.connect(func() -> void:
		if designing_elsewhere():
			ai_settings_wanted.emit()
			return
		OwnKey.forget()
		_show_for_key(OwnKey.has_key()))
	_footer.add_child(_out)

	_key_form = KeyForm.new()
	_key_form.setup()
	_key_form.accepted.connect(func() -> void:
		_show_for_key(OwnKey.has_key())
		_input.grab_focus())
	root.add_child(_key_form)

	_dress_pictures()
	_show_for_key(OwnKey.has_key())


## The pictures the panel's buttons and lines show, from the theme's line
## set, again whenever the theme changes (light, dark, a finger's): white, each
## tinted by its button's own colours or by its words' role.
func _dress_pictures() -> void:
	if _send == null:
		return
	_new.icon = _line_picture(&"pencil")
	_send.icon = _line_picture(&"arrow_up")
	_halt.icon = _line_picture(&"stop")
	_reference.icon = _line_picture(&"camera")
	_jump.icon = get_theme_icon(&"chevron_down", &"BwIcons")
	for picture: Node in find_children("*", "TextureRect", true, false):
		if picture.has_meta(&"chat_role"):
			_tint(picture as TextureRect)
	for fold_line: Node in find_children("*", "Button", true, false):
		if fold_line.has_meta(&"chat_fold"):
			(fold_line as Button).icon = get_theme_icon(
				&"chevron_down" if bool(fold_line.get_meta(&"chat_fold")) else &"chevron_right", &"BwIcons")


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_dress_pictures.call_deferred()


func _line_picture(name: StringName) -> Texture2D:
	return get_theme_icon(name, &"BwLineIcons") if has_theme_icon(name, &"BwLineIcons") else null


## A line picture beside words, tinted as the words of [param role] are.
func _picture_of(name: StringName, role: StringName) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = _line_picture(name)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(16, 16)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_meta(&"chat_role", role)
	picture.ready.connect(func() -> void: _tint(picture))
	return picture


func _tint(picture: TextureRect) -> void:
	if picture == null or not picture.is_inside_tree():
		return
	picture.self_modulate = picture.get_theme_color(&"font_color", StringName(picture.get_meta(&"chat_role")))


## The brief's box as tall as its words, from two lines to eight, then it
## scrolls.
func _fit_input() -> void:
	var many: bool = _input.get_total_visible_line_count() > 8
	_input.scroll_fit_content_height = not many
	_input.custom_minimum_size.y = _input.get_line_height() * 8 + 8 if many else 44.0


## Latest at the middle of the conversation's foot, over it.
func _place_jump() -> void:
	if _jump == null or _stage == null:
		return
	_jump.reset_size()
	_jump.position = Vector2(roundf((_stage.size.x - _jump.size.x) / 2.0),
		_stage.size.y - _jump.size.y - 8.0)


## Whether the reader is at the conversation's foot (a line's room spare).
func _at_foot() -> bool:
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	return bar.value >= bar.max_value - bar.page - 24.0


## Something new came into the conversation: followed while the reader is at
## its foot; scrolled up, Latest says it is there and the view stays.
func _keep_up() -> void:
	if _follow:
		LaidOut.to_end(_scroll)
		return
	if not _jump.visible:
		_jump.visible = true
		_place_jump.call_deferred()


## Which Claude, and how hard it thinks.
##
## A row rather than a menu behind a gear, because both settings change
## what a design costs by a factor of ten and a setting that changes the
## bill should not be hidden.
##
## Effort disappears entirely on a model that does not take it. Showing
## it greyed out would be showing a control that does nothing, and
## Haiku refuses the parameter outright — so the honest thing is for
## there to be no control to reach for.
func _build_settings() -> void:
	# Onto a second line where the column is short: the two lists, each as
	# wide as its longest choice, and My Claude and My Copilot stood about
	# 410 wide in one row of a 340 column (uxaudit2).
	_settings = HFlowContainer.new()
	_settings.theme_type_variation = &"ButtonFlow"
	_composer.add_child(_settings)

	# Quiet choices in words, under the box, as the model and effort sit by
	# the send in Claude's and ChatGPT's own (assistantui): a row of two
	# field-faced lists stood heavier than the brief above them.
	_which = OptionButton.new()
	_which.theme_type_variation = &"ChatOption"
	_which.fit_to_longest_item = false
	_which.tooltip_text = "Which Claude designs for you"
	_which.accessibility_name = "Which Claude designs for you"
	for choice: Brain.Choice in Brain.all():
		_which.add_item(choice.name)
		_which.set_item_metadata(_which.item_count - 1, choice.id)
		_which.set_item_tooltip(_which.item_count - 1, choice.blurb)
	_which.item_selected.connect(func(at: int) -> void:
		Brain.choose(str(_which.get_item_metadata(at)))
		_show_settings())
	_settings.add_child(_which)

	_how_hard = OptionButton.new()
	_how_hard.theme_type_variation = &"ChatOption"
	_how_hard.fit_to_longest_item = false
	_how_hard.accessibility_name = "How hard it thinks"
	_how_hard.tooltip_text = ("How long it thinks before answering. "
		+ "More is better and slower and dearer.")
	for level: String in Brain.EFFORTS:
		# Said with what it is: "high" alone under the box read as nothing.
		# Each whole, in English, so a language turned later reads it again.
		_how_hard.add_item(EFFORT_WORDS.get(level, level))
		_how_hard.set_item_tooltip(_how_hard.item_count - 1,
			str(Brain.EFFORT_BLURBS.get(level, "")))
	_how_hard.item_selected.connect(func(at: int) -> void:
		Brain.set_effort(Brain.EFFORTS[at]))
	_settings.add_child(_how_hard)

	# Only where it would work. An option that needs a program the
	# person has not got is worse than no option: it reads as the app
	# being broken rather than as something they could install.
	if claude_code_here:
		_use_claude_code = CheckBox.new()
		_use_claude_code.text = "My Claude"
		_use_claude_code.tooltip_text = ("Design with the Claude Code on "
			+ "this machine, on your own Claude subscription. No key, no "
			+ "account, nothing billed here — and the session can reach "
			+ "this app's bricks and nothing else on your computer.")
		_use_claude_code.toggled.connect(_on_local_toggled.bind(_use_claude_code))
		_settings.add_child(_use_claude_code)
	# The same on a GitHub Copilot plan, where this machine has its CLI
	# (CopilotCli): one or the other designs, never both.
	if copilot_here:
		_use_copilot = CheckBox.new()
		_use_copilot.text = "My Copilot"
		_use_copilot.tooltip_text = ("Design with the GitHub Copilot CLI on "
			+ "this machine, on your own Copilot plan. No key, no account, "
			+ "nothing billed here — and the session can reach this app's "
			+ "bricks and nothing else on your computer.")
		_use_copilot.toggled.connect(_on_local_toggled.bind(_use_copilot))
		_settings.add_child(_use_copilot)

	_show_settings()


## My Claude or My Copilot ticked or unticked.
func _on_local_toggled(on: bool, box: CheckBox) -> void:
	for other: CheckBox in [_use_claude_code, _use_copilot]:
		if on and other != null and other != box:
			other.button_pressed = false
	# The model and effort pickers belong to the loop inside the
	# app; the Claude or Copilot on this machine brings its own.
	_show_settings()
	_status.text = ("Your own Copilot will design it." if designing_with_copilot()
		else "Your own Claude will design it." if designing_locally() else "")
	# With no key, ticked is what makes the button usable at all.
	_send.disabled = _working or not (OwnKey.has_key() or designing_locally())
	_place_composer()


## Put the row in step with what is saved. Called after a change as
## well as at the start, because choosing a model can take the effort
## control away.
func _show_settings() -> void:
	# Claude's model, effort and My Claude are Claude's: another AI has its
	# own, in Settings, AI.
	if _settings != null:
		_settings.visible = not designing_elsewhere()
	# The model and effort belong to the loop inside the app. When the
	# person's own Claude is doing the designing, it chooses its own.
	if _which != null and (_use_claude_code != null or _use_copilot != null):
		var mine: bool = designing_locally()
		_which.disabled = mine
		_how_hard.disabled = mine
		_send.disabled = _why_not() != ""
	if _which == null:
		return
	var chosen: String = Brain.chosen()
	for n: int in _which.item_count:
		if str(_which.get_item_metadata(n)) == chosen:
			_which.selected = n
	var choice: Brain.Choice = Brain.find(chosen)
	_how_hard.visible = choice.effort
	if choice.effort:
		_how_hard.selected = maxi(Brain.EFFORTS.find(Brain.effort()), 0)


## Designing on the person's own Claude subscription instead of on a
## key. Set by the app when this machine has Claude Code; the
## panel shows the choice only then, because offering something that is
## not installed is worse than not offering it.
var claude_code_here: bool = false
## The same for the GitHub Copilot CLI (CopilotCli).
var copilot_here: bool = false
signal design_locally(brief: String)
var _use_claude_code: CheckBox = null
var _use_copilot: CheckBox = null


## True when this machine has a CLI of the person's own to design with.
func _local_here() -> bool:
	return claude_code_here or copilot_here

## Designing with another AI on the person's own key, chosen in Settings, AI
## (ProviderSettings.who): the brief goes to Main's DesignerLoop, as a brief
## goes to Claude Code, and the run is followed the same way.
signal design_elsewhere(brief: String)
## Stop pressed on such a run's card.
signal stop_elsewhere
## The way to Settings, AI, from the foot of the column.
signal ai_settings_wanted


## True when another AI on the person's own key designs.
func designing_elsewhere() -> bool:
	return ProviderSettings.who() == ProviderSettings.WHO_KEY


## Who designs changed in Settings, AI: the column follows.
func refresh_designer() -> void:
	_show_settings()
	_show_for_key(OwnKey.has_key())
	# The words that ask it name it.
	if not _working:
		_send.text = _send_words()
	if _chip != null and _chip.visible:
		_input.placeholder_text = ABOUT_PLACEHOLDER.replace("Claude", ProviderSettings.designer_name())


## Words put in the brief's box for the person to send or change, never
## sent here (/app?brief=, a set's page's Design with these parts).
func draft(text: String) -> void:
	_input.text = text
	focus_brief()


## What the brief's box holds.
func drafted() -> String:
	return _input.text


## The brief's box, ready to type in.
func focus_brief() -> void:
	if _composer.visible:
		# After the column has opened round it.
		_input.grab_focus.call_deferred()


## True when the person has asked for their own Claude, or Copilot, to do it.
func designing_locally() -> bool:
	return (_use_claude_code != null and _use_claude_code.button_pressed) \
		or designing_with_copilot()


## True when it is their own Copilot.
func designing_with_copilot() -> bool:
	return _use_copilot != null and _use_copilot.button_pressed


## A run that never started, said in the panel rather than swallowed.
func gave_up(why: String) -> void:
	_status.text = why
	_working = false
	_send.disabled = false
	_send.text = _send_words()


## The same three handlers the assistant's signals use, so a design run
## looks the same in the panel whichever side of the window it is on.
## [param ends] says the run's end in place of the session's own: a design
## made twice ends when the better of the two stands (BestOfTwo). The
## session is Claude Code's, or another AI's (DesignerLoop): both say the
## same three things.
func follow(session: Node, ends: Signal = Signal()) -> void:
	var progress := Signal(session, &"progress")
	var finished := Signal(session, &"finished")
	if not progress.is_connected(_on_progress):
		progress.connect(_on_progress)
		Signal(session, &"said").connect(_on_said)
	var end: Signal = finished if ends.is_null() else ends
	if not ends.is_null() and finished.is_connected(_on_finished):
		finished.disconnect(_on_finished)
	if not end.is_connected(_on_finished):
		end.connect(_on_finished)


func bind(to: Assistant) -> void:
	assistant = to
	assistant.said.connect(_on_said)
	assistant.progress.connect(_on_progress)
	assistant.finished.connect(_on_finished)
	assistant.built.connect(_on_built)
	assistant.spent.connect(_on_spent)
	assistant.focus_edited.connect(_on_focus_edited)
	assistant.room_asked.connect(_on_room_asked)
	assistant.sketches_ready.connect(_on_sketches)
	assistant.sketch_chosen.connect(_on_sketch_chosen)


# -- asking about the selection ----------------------------------------------


## The effort picker's words for each level (Brain.EFFORTS).
const EFFORT_WORDS: Dictionary = {"low": "Effort: low", "medium": "Effort: medium", "high": "Effort: high",
	"xhigh": "Effort: extra high", "max": "Effort: max"}


const ABOUT_PLACEHOLDER := ("What should Claude do with them? \"Make this curved\", "
	+ "\"add detail\", \"recolour it in tan\", \"why is this not stable?\"")
var _chip: PanelContainer
var _chip_words: Label
var _chip_clear: Button
## The card asking the person for more room, while it waits.
var _room_card: PanelContainer = null


## Ask about these parts (Edit, Ask Claude about this…, or the menu on a
## part): the next request is about them, and Claude may change only them
## and the room round them. [param words] are the request, written in for
## the person to send (Ask Claude to brace this).
func ask_about(selected: Array, words: String = "") -> void:
	if assistant == null:
		return
	# Not the room of a request still being worked on.
	if _working:
		_status.text = "Still working on the last one."
		return
	if not assistant.focus_on(selected, true).is_empty():
		_status.text = "Select the parts to ask about first."
		return
	_show_chip()
	_input.placeholder_text = ABOUT_PLACEHOLDER.replace("Claude", ProviderSettings.designer_name())
	if not words.is_empty():
		_input.text = words
	# With no key, the Claude (or Copilot) on this machine is the way to ask
	# that works.
	if not OwnKey.has_key() and not designing_locally():
		for box: CheckBox in [_use_claude_code, _use_copilot]:
			if box != null:
				box.button_pressed = true
				break
	if OwnKey.has_key() or _local_here():
		_input.grab_focus()
	elif _connector_form != null and _connector_form.is_on():
		note(Language.count(assistant.focus.ids.size(),
			"Ask Claude in your chat about the %d selected part. It sees what is selected here and changes only that.",
			"Ask Claude in your chat about the %d selected parts. It sees what is selected here and changes only that.")
			% assistant.focus.ids.size())
	else:
		_status.text = ("Paste a key of your own, or connect Claude, to ask about "
			+ "the selection.")


## Back to asking about the whole model.
func stop_asking_about() -> void:
	if assistant != null and not _working:
		assistant.unfocus()
	_chip.visible = false
	_place_composer()
	_input.placeholder_text = CHANGE_PLACEHOLDER if _logged() else PLACEHOLDER
	if not _working:
		_send.text = _send_words()
	_show_sketch_first()


## Whether the next request is about a selection.
func asking_about() -> bool:
	return _chip != null and _chip.visible and assistant != null \
		and assistant._focus_alive()


func _show_chip() -> void:
	var count: int = assistant.focus.ids.size() if assistant.focus != null else 0
	_chip_words.text = Language.count(count, "About %d selected part", "About %d selected parts") % count
	_chip.visible = count > 0
	if not _working:
		_send.text = _send_words()
	_show_sketch_first()
	_place_composer()


## What the button says: a request about a selection asks whoever designs
## (Claude, or the model on the person's key), a brief builds.
func _send_words() -> String:
	return "Ask %s" % ProviderSettings.designer_name() if _chip != null and _chip.visible \
		else "Build it"


# -- sketch first ---------------------------------------------------------------


var _sketch_first: CheckBox
## The three cards on show, and what the sketches cost, for the bill of the
## design chosen from them.
var _sketch_cards: VBoxContainer = null
var _sketch_buttons: Array[Button] = []
var _sketch_bill: String = ""


## Sketch first is offered where a request would start a design from
## nothing: not for a change to one, nor about a selection.
func _show_sketch_first() -> void:
	if _sketch_first == null:
		return
	_sketch_first.visible = not _working and not (_chip != null and _chip.visible) \
		and (assistant == null or not assistant.has_conversation())


## How long sketching takes, said on its card.
func _sketch_expect() -> String:
	var model: Brain.Choice = Brain.find(Brain.sketch_model())
	var effort: String = Brain.sketch_effort()
	return ("Three quick massing sketches on %s%s, to choose from before the full "
		% [model.name, " at %s effort" % effort if not effort.is_empty() else ""]
		+ "design. Nothing is built until you choose one.")


## The sketches are in. The app's own: its card says what they cost, and
## each sketch is a card to choose from. A session's from outside: the same
## cards, without the buttons, while it chooses.
func _on_sketches(sketches: Array, model_id: String, tokens: Brain.Spend, ours: bool) -> void:
	if ours:
		_working = false
		var cost: String = ""
		if not tokens.is_empty():
			_sketch_bill = Brain.in_money(Brain.cost(model_id, tokens))
			cost = " The sketches cost %s: %s · %s in, %s out." % [_sketch_bill,
				Brain.find(model_id).name, Brain.in_tokens(tokens.total_in()),
				Brain.in_tokens(tokens.made)]
		_close_run(Language.count(sketches.size(), "%d sketch", "%d sketches") % sketches.size(),
			"Choose one below to design in full.%s" % cost)
		_send.disabled = not _why_not().is_empty()
		_send.text = _send_words()
		_show_sketch_first()
		_status.text = ""
		run_ended.emit(true, "sketches")
	if _sketch_cards != null and is_instance_valid(_sketch_cards):
		_sketch_cards.name = "sketches_before"
	_sketch_cards = VBoxContainer.new()
	_sketch_cards.name = "sketches"
	_sketch_cards.theme_type_variation = &"ChatColumn"
	var head := Label.new()
	head.text = ("Choose the one that is closest to what you want:" if ours
		else Language.count(sketches.size(), "Claude sketched %d idea:",
			"Claude sketched %d ideas and is choosing one:") % sketches.size())
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.theme_type_variation = &"ChatSoft"
	_sketch_cards.add_child(head)
	_sketch_buttons = []
	for one: Sketches.Sketch in sketches:
		_sketch_cards.add_child(_sketch_card(one, ours))
	_log.add_child(_sketch_cards, true)
	if _run != null and is_instance_valid(_run):
		_log.move_child(_run, _log.get_child_count() - 1)
	_keep_up()


func _sketch_card(one: Sketches.Sketch, choosable: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "sketch_%d" % one.number
	card.theme_type_variation = &"Card"
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ChatRow"
	card.add_child(row)
	if one.picture != null:
		var picture := TextureRect.new()
		picture.name = "picture"
		picture.texture = ImageTexture.create_from_image(one.picture)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(96, 96)
		row.add_child(picture)
	var column := VBoxContainer.new()
	column.name = "words"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.theme_type_variation = &"ChatRun"
	row.add_child(column)
	var named := Label.new()
	named.text = "%d. %s" % [one.number, one.name]
	named.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	named.theme_type_variation = &"PanelTitle"
	column.add_child(named)
	var measured := Label.new()
	measured.text = Language.count(one.parts, "%d part · %s%s", "%d parts · %s%s") % [one.parts, one.measures(),
		"" if one.holds() else " · does not hold yet"]
	measured.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	measured.theme_type_variation = &"PanelNote"
	column.add_child(measured)
	if not one.description.is_empty():
		var said := Label.new()
		said.text = one.description
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.theme_type_variation = &"ChatSoft"
		column.add_child(said)
	if choosable:
		var choose := Button.new()
		choose.name = "choose"
		choose.theme_type_variation = &"SecondaryButton"
		choose.text = "Design this one"
		choose.focus_mode = Control.FOCUS_NONE
		var number: int = one.number
		choose.pressed.connect(func() -> void: _choose_sketch(number))
		column.add_child(choose)
		_sketch_buttons.append(choose)
	return card


## A card's button: that sketch goes down, and the full design begins from it
## at the model and effort chosen in the row below.
func _choose_sketch(number: int) -> void:
	if _working or assistant == null:
		return
	for button: Button in _sketch_buttons:
		button.disabled = true
	_working = true
	_send.disabled = true
	_send.text = "Working…"
	_show_sketch_first()
	_open_run(true)
	_run_title.text = "Designing from sketch %d" % number
	var why: String = await assistant.choose_sketch(number)
	if not why.is_empty():
		_working = false
		_send.disabled = not _why_not().is_empty()
		_send.text = _send_words()
		_close_run("Did not start", why)
		_show_sketch_first()


## One was chosen (0: none, the sketches dropped for a whole design): said
## on its card, and the rest faded.
func _on_sketch_chosen(number: int) -> void:
	if _sketch_cards == null or not is_instance_valid(_sketch_cards):
		return
	for button: Button in _sketch_buttons:
		button.disabled = true
	for child: Node in _sketch_cards.get_children():
		if not child is PanelContainer:
			continue
		var chosen: bool = child.name == "sketch_%d" % number
		(child as Control).modulate.a = 1.0 if chosen else 0.45
		if chosen:
			var mark := Label.new()
			mark.name = "chosen"
			mark.text = "Chosen"
			mark.theme_type_variation = &"FieldLabel"
			child.find_child("words", true, false).add_child(mark)


## A change to the selection landed: what it did, and the room before and
## after, side by side.
func _on_focus_edited(words: String, before: Image, after: Image) -> void:
	if _chip.visible:
		_show_chip()
	var card := VBoxContainer.new()
	card.theme_type_variation = &"ChatRun"
	var said := Label.new()
	said.text = "Changed the selection: %s. Edit, Undo takes the request back." % words
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.theme_type_variation = &"ChatText"
	card.add_child(said)
	if before != null or after != null:
		var row := HBoxContainer.new()
		row.theme_type_variation = &"ChatRow"
		for pair: Array in [["Before", before], ["After", after]]:
			if pair[1] == null:
				continue
			var column := VBoxContainer.new()
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var named := Label.new()
			named.text = pair[0]
			named.theme_type_variation = &"PanelNote"
			column.add_child(named)
			var picture := TextureRect.new()
			picture.name = pair[0]
			picture.texture = ImageTexture.create_from_image(pair[1])
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.custom_minimum_size = Vector2(0, 120)
			column.add_child(picture)
			row.add_child(column)
		card.add_child(row)
	# Named for a probe to find it, "changed2" and on after the first.
	card.name = "changed"
	_log.add_child(card, true)
	if _run != null and is_instance_valid(_run):
		_log.move_child(_run, _log.get_child_count() - 1)
	_keep_up()


## Claude asks to change more than the selection's room: the person says.
func _on_room_asked(why: String, where: String) -> void:
	if _room_card != null and is_instance_valid(_room_card):
		_room_card.queue_free()
	_room_card = PanelContainer.new()
	_room_card.theme_type_variation = &"Card"
	var column := VBoxContainer.new()
	column.theme_type_variation = &"ChatColumn"
	_room_card.add_child(column)
	var said := Label.new()
	said.text = ("Claude asks to change more than the selection: %s.
It would work in %s."
		% [why.rstrip("."), where])
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.theme_type_variation = &"ChatText"
	column.add_child(said)
	var row := HFlowContainer.new()
	row.theme_type_variation = &"ButtonFlow"
	column.add_child(row)
	var card: PanelContainer = _room_card
	for pair: Array in [["Allow", true], ["Keep to the selection", false]]:
		var button := Button.new()
		button.theme_type_variation = &"SecondaryButton" if pair[1] else &"QuietButton"
		button.text = pair[0]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var yes: bool = pair[1]
		button.pressed.connect(func() -> void:
			assistant.answer_room(yes)
			row.queue_free()
			said.text += "\n" + ("Allowed." if yes else "Kept to the selection.")
			if _room_card == card:
				_room_card = null)
		row.add_child(button)
	_log.add_child(_room_card)
	if _run != null and is_instance_valid(_run):
		_log.move_child(_run, _log.get_child_count() - 1)
	_keep_up()


## Why this cannot be sent, or empty when it can.
##
## One place, so the button, the Enter key and the opening suggestions
## all get the same answer. They used to disagree, and a suggestion
## clicked at the wrong moment started a conversation that could not
## run and spent an opener on it.
func _why_not() -> String:
	# Nothing to pay for: the thinking is being done by the Claude the
	# person already has, on their own machine.
	if designing_elsewhere():
		return ProviderSettings.not_ready()
	if designing_locally():
		return ""
	if OwnKey.has_key():
		return ""
	return "Paste a key of your own to use the assistant."


## What the design that just ran cost.
##
## Tokens and money both. The tokens are what was actually spent and
## are true for ever; the money is this app's arithmetic on published
## prices, which go out of date. Showing only the money would be
## claiming more precision than there is, and showing only the tokens
## would be answering a question nobody asked.
##
## Arrives before [signal finished], so it is stored rather than
## written straight to the status line — the line is about to be
## overwritten by whatever happened.
func _on_spent(model_id: String, tokens: Brain.Spend) -> void:
	var choice: Brain.Choice = Brain.find(model_id)
	var cached: String = (" · %s of it cached"
		% Brain.in_tokens(tokens.cached) if tokens.cached > 0 else "")
	_bill = "%s · %s in, %s out%s · about %s" % [
		choice.name,
		Brain.in_tokens(tokens.total_in()),
		Brain.in_tokens(tokens.made),
		cached,
		Brain.in_money(Brain.cost(model_id, tokens)),
	]


## The composer when there is a key to design with, the key form when
## there is not. The assistant runs on a key of the person's own (their
## Brickworks account pays for nothing), so the form is shown straight
## away rather than after anything is asked of a server.
##
## Told whether there is a key rather than asking, so a probe can see
## both layouts without touching the key this machine holds.
func _show_for_key(has_key: bool) -> void:
	# Another AI chosen in Settings, AI, designs with its own key: the brief
	# box is for it, and Claude's key form stands aside. Connect your AI does
	# not: the AI app a person connects (ChatGPT's way in among them) and a
	# model on a key are two different things, and choosing the second hid
	# the first (docs/ANY_ASSISTANT.md, C).
	var elsewhere: bool = designing_elsewhere()
	has_key = has_key or elsewhere
	# On a desktop with Claude Code the brief box stays: "My Claude" sits
	# in it, and is a way to design that needs no key.
	_composer.visible = has_key or _local_here()
	_footer.visible = has_key
	_show_sketch_first()
	# While Claude is connected on the person's plan, the key's form is a
	# way they are not using; it folds to one line rather than sitting
	# under Claude's card for the whole build.
	var plan_on: bool = _connector_form != null and _connector_form.is_on()
	_key_form.visible = not has_key and (not plan_on or _key_wanted)
	if _key_instead != null:
		_key_instead.visible = not has_key and plan_on and not _key_wanted
	if _connector_form != null:
		_connector_form.alone(not _key_form.visible)
	# The other way in, offered beside the key, and kept on screen while it
	# is on so the address and what your AI is doing stay in view; beside
	# another AI's brief box too, which is not a way to connect one.
	if _connector_form != null:
		_connector_form.visible = not has_key or elsewhere or _connector_form.is_on()
		_connector_card.visible = _connector_form.visible
	# With nothing to show, the conversation took the panel's height and
	# pushed the key form to its foot under an empty dark field. Folded
	# away, the form is the first thing under the title.
	# The same with the connector on: it kept the empty field open for
	# Claude's card, and the steps to connect sat at the panel's foot under
	# a blank space two-thirds of its height. The card opens it when Claude
	# first calls (_on_claude_called).
	var talking: bool = assistant != null and assistant.has_conversation()
	_scroll.visible = has_key or _local_here() or talking or _logged() \
		or _claude_card()
	# With no key and the desktop's own Claude here, both ways show: the two
	# ways in first, under the head, and the brief's box after them, where My
	# Claude sits (it stood over "Design with Claude", the form's head in the
	# middle of the column). An empty conversation is not shown over them.
	_place_composer()
	_new.visible = talking or _logged()
	# The openers only mean anything if pressing one would do something.
	# They used to run a design for a visitor with no key, which spent
	# the panel's one explanation of what the assistant is for on a
	# request that was never going to run.
	_suggestions.visible = (has_key or _local_here()) and not talking and not _logged()
	if _suggestions.visible:
		_show_suggestions()
	_status.text = ""
	_send.disabled = _working or not (has_key or designing_locally())
	_out.text = "Change" if elsewhere else "Change key"
	_out.tooltip_text = ("Settings, AI: who designs, the provider, model and key" if elsewhere
		else "Forget this key and paste another")
	if elsewhere:
		var kept: Dictionary = ProviderSettings.chosen()
		var id: String = str(kept["provider"])
		var key: String = ProviderSettings.load_key(id)
		# A server on this computer before its model is chosen has none: no
		# " ·" left at the line's end ("Ollama (this computer) ·").
		var said := PackedStringArray([str(ProviderSettings.PRESETS[id]["name"])])
		if not str(kept["model"]).is_empty():
			said.append(str(kept["model"]))
		if not key.is_empty():
			said.append("your key %s" % ProviderSettings.fingerprint(key))
		_which_key.text = " · ".join(said)
		var why: String = ProviderSettings.not_ready()
		_send.disabled = _working or not why.is_empty()
		_status.text = why
	elif has_key:
		# No count to show: Anthropic is billing them directly and we
		# could not count it if we wanted to.
		_which_key.text = "your own key · %s" % OwnKey.fingerprint()


## The brief's box under the two ways in while they are the way on (no key,
## the desktop's own Claude offered but not chosen), else in its place over
## them: once My Claude is ticked, or a request about a selection waits, the
## box is what is used, and under the cards it stood below the panel's foot
## with the chip out of sight (palette_probe). True when it went under them.
func _place_composer() -> bool:
	var root: Node = _composer.get_parent()
	var under: bool = _key_form.visible and _composer.visible and not designing_locally() \
		and not (_chip != null and _chip.visible)
	root.move_child(_composer, root.get_child_count() - 1 if under else _status.get_index() + 1)
	# An empty conversation is not shown over the two ways in.
	var talking: bool = assistant != null and assistant.has_conversation()
	_stage.visible = _scroll.visible and not (under and not talking and not _logged())
	return under


## Whether the conversation holds anything yet: a card, a note, a line.
func _logged() -> bool:
	for child: Node in _log.get_children():
		if child != _suggestions and not child.is_queued_for_deletion():
			return true
	return false


func _show_suggestions() -> void:
	for child: Node in _suggestions.get_children():
		_suggestions.remove_child(child)
		child.queue_free()
	# What it does in a line, and three ways to start: the empty conversation
	# says what the panel is for once, then gets out of the way.
	var head := VBoxContainer.new()
	head.theme_type_variation = &"ChatRun"
	_suggestions.add_child(head)
	head.add_child(_picture_of(&"sparkle", &"PanelNote"))
	var named := Label.new()
	named.text = "What shall we build?"
	named.theme_type_variation = &"ChatTitle"
	named.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(named)
	var what := Label.new()
	what.text = ("Describe a model and %s designs it on the baseplate, brick by brick. "
		% ProviderSettings.designer_name() + "Each answer is one step you can undo.")
	what.theme_type_variation = &"ChatSoft"
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(what)

	var start := VBoxContainer.new()
	start.theme_type_variation = &"ChatRun"
	_suggestions.add_child(start)
	var hint := Label.new()
	hint.text = "Start from"
	hint.theme_type_variation = &"SectionHeader"
	start.add_child(hint)
	var fresh: bool = starts_fresh.call() if starts_fresh.is_valid() else true
	for text: String in (SUGGESTIONS if fresh else MODEL_SUGGESTIONS):
		var button := Button.new()
		button.theme_type_variation = &"SecondaryButton"
		button.text = text
		button.tooltip_text = text
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.clip_text = true
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_suggestion.bind(text))
		start.add_child(button)


## A starting prompt pressed: its words in the box, to send or change. Nothing
## is sent by a press: a design is paid for (it ran at once until 12-25, and a
## look at the openers could start one).
func _on_suggestion(text: String) -> void:
	_input.text = tr(text)
	_input.set_caret_line(_input.get_line_count() - 1)
	_input.set_caret_column(_input.get_line(_input.get_line_count() - 1).length())
	_fit_input()
	_input.grab_focus()


## Keyboard first, as in every chat box: Enter sends, Shift+Enter breaks the
## line, and Escape leaves the box for the model (the keys go back to it).
func _on_input_key(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key: InputEventKey = event
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		_input.accept_event()
		_input.release_focus()
		return
	if key.keycode != KEY_ENTER and key.keycode != KEY_KP_ENTER:
		return
	if key.shift_pressed:
		return
	_input.accept_event()
	_on_send()


func _on_send() -> void:
	if assistant == null or _working:
		return
	var text: String = _input.text.strip_edges()
	if text.is_empty():
		return
	# Asked here rather than trusted to the button, which Enter in the
	# brief box goes nowhere near.
	var why: String = _why_not()
	if not why.is_empty():
		_status.text = why
		return

	# About a selection: the chip says so, and the parts must still be there.
	var about: bool = asking_about()
	if _chip.visible and not about:
		stop_asking_about()
		_status.text = "The parts asked about are gone. Select them and ask again."
		return
	var count: int = assistant.focus.ids.size() if about else 0
	# Three massings first, if this starts a design and the box is ticked.
	var sketching: bool = not about and _sketch_first.visible \
		and _sketch_first.button_pressed

	_suggestions.visible = false
	_input.text = ""
	_fit_input()
	_last_ask = [text, about]
	_last_said = ""
	# Their own words: the conversation goes to them, from wherever it was.
	_follow = true
	_jump.visible = false
	_new.visible = true
	_add((Language.count(count, "About %d selected part: %s", "About %d selected parts: %s") % [count, text])
		if about else text, _Role.PERSON)
	_working = true
	_send.disabled = true
	_send.text = "Working…"
	_status.text = ""
	# Never a fresh design about a selection: the model round it stays.
	var fresh: bool = not about and (assistant == null or not assistant.has_conversation())
	asked.emit()
	if fresh:
		designing.emit(text)
	_open_run(fresh, (func() -> void: stop_elsewhere.emit()) if designing_elsewhere()
		else Callable())
	_show_sketch_first()
	# A brief typed instead of choosing: the cards still showing are past.
	for button: Button in _sketch_buttons:
		button.disabled = true
	if about:
		_run_title.text = "Changing the selection"
	if sketching:
		_run_title.text = "Sketching three ideas"
		_run_hint.text = _sketch_expect()

	if designing_elsewhere():
		design_elsewhere.emit(Assistant.selection_brief(text, count) if about
			else Assistant.sketch_brief(text) if sketching else text)
		return
	if designing_locally():
		design_locally.emit(Assistant.selection_brief(text, count) if about
			else Assistant.sketch_brief(text) if sketching else text)
		return

	if about:
		if not assistant.about_selection(text):
			_status.text = "Still working on the last one."
			_working = false
			_send.disabled = false
			_send.text = _send_words()
			_close_run("Did not start", "")
		return

	# A first request designs; a later one revises what is already there.
	# Asked of the assistant rather than counted off the transcript: the
	# old test was whether the log had more than two children, which was
	# true only by an accident of how many rows a message adds, and the
	# way it fails is to throw the conversation away mid-build.
	var started: bool = (assistant.sketch(text) if sketching
		else assistant.revise(text) if assistant.has_conversation()
		else assistant.design(text))
	if not started:
		# Refused because one is already running. The composer is meant
		# to be disabled then, so this is the belt to that braces — but
		# saying nothing would leave a brief typed, sent and vanished.
		_status.text = "Still working on the last one."
		_working = false
		_send.disabled = false
		_send.text = _send_words()
		_close_run("Did not start", "")


## Send [param text] as though it had been typed: how the mosaic dialog's
## Design with Claude starts a run, the same run whichever way the person
## designs. Empty when it went, otherwise why it could not.
func ask(text: String) -> String:
	if _working:
		return "Still working on the last one."
	var why: String = _why_not()
	if not why.is_empty():
		_status.text = why
		return why
	_input.text = text
	_on_send()
	return ""


## Send [param text] as [method ask] does, as one whole design and never
## three sketches to choose from first: how Simple's Describe it starts a run
## (SimpleStart), which has nowhere to show sketches. The person's own
## choice of sketches is left as it was for the panel.
func ask_design(text: String) -> String:
	last_run = {}
	var kept: bool = _sketch_first != null and _sketch_first.button_pressed
	if _sketch_first != null:
		_sketch_first.set_pressed_no_signal(false)
	var why: String = ask(text)
	if _sketch_first != null:
		_sketch_first.set_pressed_no_signal(kept)
	return why


## Whether a run asked here is going (a design, a change or sketches).
func working() -> bool:
	return _working


## What the run is doing now, as its card says it large; the status line's
## words while there is no card.
func run_line() -> String:
	if _run != null and is_instance_valid(_run) and _run_now != null:
		return _run_now.text
	return _status.text if _status != null else ""


## The status line's words: why a run did not start.
func status_words() -> String:
	return _status.text if _status != null else ""


## The run's own Stop pressed, as the person presses it on its card: the
## app's own design puts back what was there, another AI's keeps what it
## built. False when there is no run to stop.
func stop_run() -> bool:
	if _run_stop == null or not is_instance_valid(_run_stop) or not _run_stop.visible:
		return false
	_run_stop.pressed.emit()
	return true


func new_chat() -> void:
	# Ends the conversation, not the model. This used to call
	# clear_built(), so a button labelled "New" with the tooltip "Start
	# a fresh conversation" silently deleted every brick the assistant
	# had placed — somebody's evening, gone, with nothing said and
	# nothing to undo.
	#
	# The assistant still remembers which bricks were its own, so asking
	# for something else afterwards replaces them as it always did.
	if assistant:
		assistant.cancel()
		assistant.forget_conversation()
		assistant.unfocus()
	stop_asking_about()
	_bill = ""
	_sketch_bill = ""
	_sketch_cards = null
	_sketch_buttons = []
	_run = null
	_last_ask = []
	_last_said = ""
	_follow = true
	_jump.visible = false
	for child: Node in _log.get_children():
		if child != _suggestions:
			_log.remove_child(child)
			child.queue_free()
	_input.placeholder_text = PLACEHOLDER
	_show_suggestions()
	_status.text = ""
	_working = false
	_send.disabled = false
	_send.text = _send_words()
	_show_sketch_first()
	# Whether the openers belong on screen is the same question as
	# whether the composer does, so it is asked in one place rather than
	# set true here and decided there.
	_show_for_key(OwnKey.has_key())


enum _Role { PERSON, ASSISTANT, NOTE }


func _add(text: String, role: int) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	match role:
		_Role.PERSON:
			# Their words in a soft bubble at the right, no wider than most of
			# the column, as every chat sets the two voices apart.
			label.theme_type_variation = &"ChatText"
			var bubble := PanelContainer.new()
			bubble.theme_type_variation = &"ChatYou"
			bubble.size_flags_horizontal = Control.SIZE_SHRINK_END
			bubble.add_child(label)
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_END
			row.add_child(bubble)
			_log.add_child(row)
			bubble.set_meta(&"chat_you", label)
			_hold_bubble(bubble, label)
		_Role.NOTE:
			label.theme_type_variation = &"PanelNote"
			_log.add_child(label)
		_:
			label.theme_type_variation = &"ChatText"
			_log.add_child(label)

	# What the assistant says while it works goes above its card, so the
	# card stays where the eye already is.
	if _run != null and is_instance_valid(_run) and role != _Role.PERSON:
		_log.move_child(_run, _log.get_child_count() - 1)

	_keep_up()


## A bubble as wide as its words, up to 85% of the conversation, wrapping past
## that: a Label that wraps asks no width, so its width is set here.
func _hold_bubble(bubble: PanelContainer, label: Label) -> void:
	if not is_instance_valid(bubble) or _log == null or not label.is_inside_tree():
		return
	var most: float = maxf(_log.size.x * 0.85 - 24.0, 80.0)
	var font: Font = label.get_theme_font(&"font")
	var words: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		label.get_theme_font_size(&"font_size")).x + 2.0
	label.custom_minimum_size.x = minf(words, most)


## A line from the app rather than from either side of the conversation.
func note(text: String) -> void:
	_add(text, _Role.NOTE)


## The assistant's last words, to say a repeat once: the loop's passes after a
## design (the surface pass, the creative pass) each ask again, and a pass with
## nothing to add answered as the last did ("Done.", then "Done.").
var _last_said: String = ""


func _on_said(text: String) -> void:
	if text == _last_said:
		return
	_last_said = text
	_add(text, _Role.ASSISTANT)


func _on_progress(note: String) -> void:
	# A call from Claude runs through the same tools, which say what they
	# are doing; its card already has that step, said once.
	if _claude_busy and _claude_card():
		return
	_step(note)


func _step(note: String) -> void:
	if _run == null or not is_instance_valid(_run):
		_status.text = note
		return
	# The step that was current becomes history, folded into one quiet line,
	# and the newest is the one said.
	var was: String = _run_now.text
	if not was.is_empty() and was != _starting_line():
		var line := Label.new()
		line.text = "· " + was
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.theme_type_variation = &"PanelNote"
		_run_past.add_child(line)
		while _run_past.get_child_count() > _run_keep:
			var oldest: Node = _run_past.get_child(0)
			_run_past.remove_child(oldest)
			oldest.queue_free()
		_name_fold(_run_fold, _run_past, false)
	_run_now.text = _sentence(note)


## Why a run did not finish, in sentences: the loop's words run its reasons
## together with dashes ("…try again shortly. — the last version that held
## together is still there"), each said here as a sentence of its own.
static func _plain(summary: String) -> String:
	var said := PackedStringArray()
	for part: String in summary.split(" — "):
		var one: String = _sentence(part)
		if not one.is_empty():
			said.append(one)
	return ". ".join(said)


## A progress note as it reads on the card: capitalised, no trailing dots.
static func _sentence(note: String) -> String:
	var text: String = note.strip_edges().rstrip(".…")
	if text.is_empty():
		return text
	return text.substr(0, 1).to_upper() + text.substr(1)


func _starting_line() -> String:
	return "Reading the brief"


## Put this run at the foot of the conversation: a status line (a picture,
## what it is doing, its clock, Stop), the step it is on, its earlier steps
## folded into one quiet line that opens, and what to expect. Stop cancels the
## app's own design unless something else is given to do. It was a blue card,
## every step written out under it (assistantui).
func _open_run(fresh: bool, stop: Callable = Callable()) -> void:
	_run_keep = RUN_STEPS
	_run = PanelContainer.new()
	_run.theme_type_variation = &"ChatTurn"

	var column := VBoxContainer.new()
	column.theme_type_variation = &"ChatRun"
	_run.add_child(column)

	var top := HBoxContainer.new()
	top.theme_type_variation = &"ChatRow"
	column.add_child(top)
	_run_icon = _picture_of(&"sparkle", &"PanelNote")
	top.add_child(_run_icon)
	_run_title = Label.new()
	_run_title.text = "Designing" if fresh else "Changing it"
	_run_title.theme_type_variation = &"PanelTitle"
	_run_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_run_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_run_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(_run_title)
	_run_clock = Label.new()
	_run_clock.text = "0:00"
	_run_clock.theme_type_variation = &"PanelNote"
	_run_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_run_clock)
	_run_stop = Button.new()
	_run_stop.text = "Stop"
	_run_stop.theme_type_variation = &"QuietButton"
	_run_stop.tooltip_text = "Stop, and put back what was there before"
	_run_stop.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_run_stop.pressed.connect(func() -> void:
		if stop.is_valid():
			stop.call()
		elif assistant != null:
			assistant.cancel())
	top.add_child(_run_stop)

	_run_now = Label.new()
	_run_now.text = _starting_line()
	_run_now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_run_now.theme_type_variation = &"ChatSoft"
	column.add_child(_run_now)

	_run_past = VBoxContainer.new()
	_run_past.theme_type_variation = &"ChatRun"
	_run_past.visible = false
	_run_fold = _fold_for(_run_past)
	column.add_child(_run_fold)
	column.add_child(_run_past)

	# What to expect, said once, because the honest answer to "is it
	# doing anything" is that it takes a while.
	_run_hint = Label.new()
	_run_hint.text = _expect()
	_run_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_run_hint.theme_type_variation = &"PanelNote"
	column.add_child(_run_hint)

	_log.add_child(_run)
	_run_started = Time.get_ticks_msec()
	if not _chip.visible:
		_input.placeholder_text = CHANGE_PLACEHOLDER
	_keep_up()


## The one quiet line a run's earlier steps fold into: pressed, they open
## under it; again, they fold. Hidden while there are none.
func _fold_for(steps: VBoxContainer) -> Button:
	var line := Button.new()
	line.theme_type_variation = &"ChatFold"
	line.alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	line.focus_mode = Control.FOCUS_ALL
	line.set_meta(&"chat_fold", false)
	line.toggle_mode = true
	line.toggled.connect(func(on: bool) -> void:
		steps.visible = on
		line.set_meta(&"chat_fold", on)
		_name_fold(line, steps, false)
		line.icon = get_theme_icon(&"chevron_down" if on else &"chevron_right", &"BwIcons"))
	line.icon = get_theme_icon(&"chevron_right", &"BwIcons")
	_name_fold(line, steps, false)
	return line


## What a fold says: how many steps are under it; earlier ones while the run
## goes, all of them once it has ended.
func _name_fold(line: Button, steps: VBoxContainer, ended: bool) -> void:
	if line == null or not is_instance_valid(line):
		return
	var count: int = steps.get_child_count()
	line.visible = count > 0
	if ended or line.has_meta(&"chat_ended"):
		line.text = Language.count(count, "%d step", "%d steps") % count
	else:
		line.text = Language.count(count, "%d earlier step", "%d earlier steps") % count
	line.accessibility_name = line.text


## How long a design takes at the chosen setting, said plainly.
func _expect() -> String:
	if designing_elsewhere():
		return ("A design is 70 to 200 tool calls; how long that takes is the model's and "
			+ "the provider's. You can keep building, or look around, while it works.")
	var effort: String = "high"
	if _how_hard != null and _how_hard.visible and _how_hard.selected >= 0:
		effort = Brain.EFFORTS[_how_hard.selected]
	# Measured on Opus 5.5, "a small red house": high took 4 minutes to its
	# first check and 11 to finish; medium 2 and 4. Castles at high, 30-46.
	var span: String = ("At this setting a small house took about 4 minutes "
		+ "to its first bricks and 11 to finish; a castle, 45")
	if effort.begins_with("medium"):
		span = ("At this setting a small house took about 2 minutes to its "
			+ "first bricks and 4 to finish")
	elif effort.begins_with("low"):
		span = "This setting is the quickest, and the plainest"
	return ("Nothing is built until it has planned the model. %s. You can "
		% span + "keep building, or look around, while it works.")


## The run is over: say how it ended and how long it took. Done ends with its
## check, what can be done with it now and the bill; a run that did not finish
## is one card that says why and what to do, with Try again.
func _close_run(how: String, summary: String, built: bool = false,
		then: String = "Ask for a change below, or carry on building it by hand.") -> void:
	if _run == null or not is_instance_valid(_run):
		_run = null
		return
	_run_title.text = how
	_run_clock.text = _elapsed()
	if not summary.is_empty():
		_run_now.text = summary
	_run_stop.visible = false
	_run_hint.visible = false
	if _run_fold != null and is_instance_valid(_run_fold):
		_run_fold.set_meta(&"chat_ended", true)
		_name_fold(_run_fold, _run_past, true)
	var column: Node = _run_stop.get_parent().get_parent()
	var failed: bool = how == "Did not finish" or how == "Did not start"
	if _run_icon != null and is_instance_valid(_run_icon):
		var picture: StringName = &"info" if failed else (&"stop" if how.begins_with("Stopped")
			else &"check" if how == "Done" else &"sparkle")
		_run_icon.texture = _line_picture(picture)
		_run_icon.set_meta(&"chat_role", &"FieldError" if failed else &"PanelNote")
		_tint(_run_icon)
	if failed:
		# One card that says it, in the bad colour's soft ground: what
		# happened, in plain words (Assistant._what_went_wrong), then the way
		# on. Try again asks the same again.
		_run.theme_type_variation = &"ChatAlert"
		_run_now.theme_type_variation = &"ChatText"
		if not _last_ask.is_empty() and how == "Did not finish":
			var again := Button.new()
			again.name = "try_again"
			again.text = "Try again"
			again.theme_type_variation = &"SecondaryButton"
			again.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			again.tooltip_text = "Ask the same again"
			var asked_was: Array = _last_ask.duplicate()
			again.pressed.connect(func() -> void: _try_again(asked_was, again))
			column.add_child(again)
	if built:
		# What can be done with it now, said where the eye already is.
		var next := Label.new()
		next.text = then
		next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		next.theme_type_variation = &"ChatSoft"
		column.add_child(next)
		var row := HFlowContainer.new()
		row.theme_type_variation = &"ButtonFlow"
		for pair: Array in [["Build steps", steps_wanted],
				["Parts list", parts_list_wanted]]:
			var button := Button.new()
			button.text = pair[0]
			button.theme_type_variation = &"SecondaryButton"
			button.focus_mode = Control.FOCUS_NONE
			var wanted: Signal = pair[1]
			button.pressed.connect(func() -> void: wanted.emit())
			row.add_child(button)
		column.add_child(row)
		if offers_hidden_colours.call():
			var offer := Button.new()
			offer.text = "Colour the hidden parts by section…"
			offer.theme_type_variation = &"QuietButton"
			offer.alignment = HORIZONTAL_ALIGNMENT_LEFT
			offer.tooltip_text = ("As big sets do: the parts nobody sees once it is finished, "
				+ "a colour for each section, so you can find your place while building. "
				+ "A preview first; nothing changes until you say so.")
			offer.focus_mode = Control.FOCUS_NONE
			offer.pressed.connect(func() -> void: hidden_colours_wanted.emit())
			column.add_child(offer)
	_run_closed = column
	_run = null
	_keep_up()


## The column of the run that ended last, for its bill.
var _run_closed: Node = null


## Try again on a card that did not finish: the same words, about the same
## parts if they are still there, sent as if typed.
func _try_again(asked_was: Array, button: Button) -> void:
	if _working or asked_was.is_empty():
		return
	if bool(asked_was[1]) and not asking_about():
		_status.text = "The parts asked about are gone. Select them and ask again."
		return
	button.disabled = true
	_input.text = str(asked_was[0])
	_on_send()


## The controls a person uses to design, by name, for whatever drives the
## app from outside to find them as a person would: by where they are.
## Offer the Claude connector, below the key form.
func use_connector(connector: ClaudeConnector) -> void:
	_connector_form = ConnectorForm.new()
	_connector_form.setup(connector)
	# In a card of its own under the key's, the second way in (assistantui).
	_connector_card = PanelContainer.new()
	_connector_card.theme_type_variation = &"Card"
	_connector_card.add_child(_connector_form)
	_key_form.get_parent().add_child(_connector_card)
	_key_form.get_parent().move_child(_connector_card, _key_form.get_index() + 1)
	_key_instead = Look.link("Use your own API key instead", 12)
	_key_instead.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_key_instead.pressed.connect(func() -> void:
		_key_wanted = true
		_show_for_key(OwnKey.has_key()))
	_key_form.get_parent().add_child(_key_instead)
	_key_form.get_parent().move_child(_key_instead, _connector_card.get_index() + 1)
	connector.listening.connect(func(on: bool, _address: String) -> void:
		if not on and _claude_card():
			_close_claude("Connector off", "Switched off. %s cannot reach " % _claude_who
				+ "this tab until it is switched on again.")
		_show_for_key(OwnKey.has_key()))
	connector.called.connect(_on_claude_called)
	connector.answered.connect(_on_claude_answered)
	# Claude connected to the account, or disconnected: the plan is, or is
	# no longer, the way in use.
	connector.connections_changed.connect(func(_now: Array) -> void:
		_show_for_key(OwnKey.has_key()))
	_connector = connector
	_show_for_key(OwnKey.has_key())


## Tools › Connect your AI…: its form at the panel's foot brought into sight,
## whole, once the column has opened and laid it out. The panel scrolls as a
## whole where its column is shorter than it, and the form stood past the
## scroll's foot, under the status bar, Connect Claude unseen (siteshots2's
## connect-your-ai, at 1400 x 900 and 1280 x 720 alike).
func show_connector() -> void:
	if _connector_form == null or _whole == null:
		return
	for _n: int in 2:
		await get_tree().process_frame
	if is_instance_valid(_connector_form) and _connector_form.is_visible_in_tree():
		_whole.ensure_control_visible(_connector_form)


## The connector's line about where Claude stands, as the panel shows it.
func connector_status() -> String:
	return _connector_form._status.text if _connector_form != null \
		and _connector_form._state_row.visible else ""


## Claude on the person's plan, building through the connector: its calls
## on a card like the app's own designs get, every step kept with what came
## of it, so the panel says what Claude is doing and scrolls back through
## all it did. Before, the only sign was a count in small type under the
## connector, and nothing on the panel moved when Claude connected.
var _connector: ClaudeConnector = null
## The card the connector's form stands in, shown with it.
var _connector_card: PanelContainer = null
var _key_instead: LinkButton = null
var _key_wanted: bool = false
var _claude_on: bool = false
var _claude_busy: bool = false
var _claude_built: bool = false
var _claude_last: int = 0
## Whose card is open: the caller's name.
var _claude_who: String = "Claude"
## How long Claude can be quiet before its card says it is done. It thinks
## between calls, sometimes for a minute; a probe shortens this.
var claude_quiet_ms: int = 90000


func _claude_card() -> bool:
	return _claude_on and _run != null and is_instance_valid(_run)


func _on_claude_called(tool: String, arguments: Dictionary, _chat: String = "") -> void:
	if tool.is_empty():
		return
	_claude_last = Time.get_ticks_msec()
	var step: String = ConnectorForm.said(tool, arguments)
	# Who is calling, as the relay names it: Claude when no one is named.
	var who: String = _connector.caller if _connector != null else "Claude"
	# The app's own design has the card; say it alongside instead.
	if _working:
		note("%s: %s" % [who, step])
		return
	if not _claude_card():
		_claude_on = true
		_claude_built = false
		_claude_who = who
		_open_run(true, func() -> void:
			if _connector != null:
				_connector.stop(true))
		_run_keep = 500
		_run_title.text = "%s is building" % who
		_run_now.text = ""
		_run_hint.text = ("%s is calling Brickworks from your chat. Each step "
			+ "shows here and the model appears on the baseplate, in view or not.") % who
		_run_stop.text = "Stop %s in this tab" % who
		_run_stop.tooltip_text = "%s's next call is refused. What it has built stays." % who
		_show_for_key(OwnKey.has_key())
	_claude_busy = true
	_run_clock.text = _elapsed()
	_step(step)
	_follow_the_card()


func _on_claude_answered(tool: String, ok: bool, text: String) -> void:
	if tool.is_empty() or not _claude_card():
		return
	_claude_busy = false
	_claude_last = Time.get_ticks_msec()
	_run_clock.text = _elapsed()
	if ok and tool in ["submit_design", "edit_model"]:
		_claude_built = true
	# What came of it, in its first line: a part number, a scale, a count
	# of bricks placed, or why it was refused.
	var first: String = text.strip_edges().split("\n")[0].strip_edges()
	if first.length() > 150:
		first = first.substr(0, 147) + "..."
	if not first.is_empty():
		_run_now.text = "%s — %s%s" % [_run_now.text, "" if ok else "refused: ", first]
	_follow_the_card()


func _close_claude(how: String, summary: String) -> void:
	var built: bool = _claude_built
	_claude_on = false
	_claude_busy = false
	_close_run(how, summary, built,
		"Ask %s for a change in your chat, or carry on building it by hand." % _claude_who)


## Keep the newest step in view as the card grows, while the reader is at
## the foot.
func _follow_the_card() -> void:
	_keep_up()


func controls_by_name() -> Dictionary:
	var named: Dictionary = {"brief": _input, "build": _send,
		"change_key": _out, "sketch_first": _sketch_first, "chat_stop": _halt, "chat_new": _new,
		"chat_latest": _jump, "chat_picture": _reference}
	if _run_fold != null and is_instance_valid(_run_fold):
		named["chat_steps"] = _run_fold
	if designing_elsewhere():
		named["ai_change"] = _out
	# Each sketch's button, by its card: sketch_1 to sketch_3.
	# Untyped until checked: sketches shown afresh have freed the old buttons.
	for item: Variant in _sketch_buttons:
		if not is_instance_valid(item):
			continue
		var button: Button = item
		if not button.disabled:
			var card: Node = button.get_parent()
			while card != null and not str(card.name).begins_with("sketch_"):
				card = card.get_parent()
			if card != null:
				named[str(card.name)] = button
	if _key_form != null:
		named.merge(_key_form.controls_by_name())
	if _connector_form != null:
		named.merge(_connector_form.controls_by_name())
	if _run != null and is_instance_valid(_run):
		named["stop"] = _run_stop
	named["about"] = _chip_clear
	if _room_card != null and is_instance_valid(_room_card):
		for button: Button in _room_card.find_children("*", "Button", true, false):
			named["room_allow" if button.text == "Allow" else "room_refuse"] = button
	return named


## Whether a closed card's Stop button is still showing. For the probe.
func _run_stop_was(card: PanelContainer) -> bool:
	for button: Button in card.find_children("*", "Button", true, false):
		if button.text == "Stop" and button.visible:
			return true
	return false


func _elapsed() -> String:
	var seconds: int = (Time.get_ticks_msec() - _run_started) / 1000
	return "%d:%02d" % [seconds / 60, seconds % 60]


## How the last run ended: {"ok", "summary"} as it finished ("cancelled",
## "stopped" or what it built); empty from an ask until it ends.
var last_run: Dictionary = {}


func _on_built(brick_count: int) -> void:
	_add(Language.count(brick_count, "Built %d brick.", "Built %d bricks.") % brick_count, _Role.NOTE)


func _on_finished(ok: bool, summary: String) -> void:
	var ours: bool = _working
	last_run = {"ok": ok, "summary": summary}
	_working = false
	# The chip taken off while it ran: the next request is about the model.
	if not _chip.visible and assistant != null:
		assistant.unfocus()
	var on_card: bool = _run != null and is_instance_valid(_run)
	_run_closed = null
	# Stopped said once, in the title; the line under it says what is left.
	if summary == "cancelled":
		_close_run("Stopped", "What was there before is back.")
	elif summary == "stopped":
		# Another AI's run: each call it made is a step of its own in the
		# history, so what it built stays, and undo takes it back.
		_close_run("Stopped", "What it built so far stays; undo takes it back.")
	else:
		_close_run("Done" if ok else "Did not finish", _sentence(summary) if ok else _plain(summary), ok)
		if ours:
			run_ended.emit(ok, "design")
	# A refused key will be refused again. Forget it and ask for another,
	# rather than leave it in place to fail the next brief the same way.
	if not ok and summary.begins_with(Assistant.KEY_REFUSED) \
			and OwnKey.has_key():
		OwnKey.forget()
		_show_for_key(OwnKey.has_key())
		_status.text = "Paste a working key to carry on."
		_send.text = _send_words()
		return
	# Not unconditionally: the key may have been changed while it ran.
	_send.disabled = not _why_not().is_empty()
	_send.text = _send_words()
	_show_sketch_first()
	# The bill goes in either way. A design that failed after three
	# repairs is the one you most want the cost of, and leaving it off
	# would mean the only runs anyone is billed for silently are the
	# ones that went wrong.
	var line: String = summary
	if not _bill.is_empty():
		# And the sketches it was chosen from, which were paid for too.
		if not _sketch_bill.is_empty():
			_bill += " · the sketches before it, %s" % _sketch_bill
			_sketch_bill = ""
		line = "%s\n%s" % [summary, _bill] if ok else _bill
		# On the run's own foot, a quiet note, where it was paid for; it was
		# the status line under the conversation, apart from the run.
		if _run_closed != null and is_instance_valid(_run_closed):
			var bill := Label.new()
			bill.name = "bill"
			bill.text = _bill
			bill.theme_type_variation = &"PanelNote"
			bill.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_run_closed.add_child(bill)
			line = ""
		_bill = ""
	if ok:
		_status.text = line if line != summary else ""
	else:
		# On the card when there is one, in the size the rest of the run
		# was told in; a line of its own only when there was no card.
		if not on_card:
			_add(summary, _Role.NOTE)
		_status.text = line if line != summary else ""


func _process(_delta: float) -> void:
	# Claude's card has its clock set as each call comes and goes, not every
	# second: a label changed is the whole window drawn again, and in a
	# browser drawing in software that was a frame of 12 to 15 CPU-seconds a
	# second, the drawing never at rest while Claude worked, and every
	# picture Claude asked for waiting behind it (2026-10-16).
	if _claude_card():
		# Quiet for long enough, with nothing in hand: Claude has finished,
		# or stopped to talk to the person.
		if not _claude_busy and Time.get_ticks_msec() - _claude_last > claude_quiet_ms:
			_close_claude("Done" if _claude_built else "%s stopped" % _claude_who,
				"%s has stopped calling for now." % _claude_who if _claude_built
				else "%s has stopped calling. Ask it to build in your chat." % _claude_who)
	if not _working:
		# No card of Claude's and nothing designing, asleep (Wake).
		if not _claude_card():
			Wake.rest(self)
		return
	if _run != null and is_instance_valid(_run):
		_run_clock.text = _elapsed()
	# A design runs for minutes. Something has to move, or it reads as a
	# hang; a dot cycle on the status line is enough and costs nothing.
	var now: int = Time.get_ticks_msec()
	if now - _spinner_at < 420:
		return
	_spinner_at = now
	var base: String = _status.text.rstrip(".")
	if base.is_empty():
		return
	var dots: int = (now / 420) % 4
	_status.text = base + ".".repeat(dots)
