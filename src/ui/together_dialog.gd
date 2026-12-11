## File, Build together…: build the model on the baseplate with somebody
## else, live, each in their own browser or desktop app (Together).
##
## Before a session: Start, which gives a link to send, or a link someone
## sent pasted in to join theirs. In one: the link, who is in it, each in the
## colour their pointer and selection are drawn in, and whether each is
## here, with Follow beside each other person (this view goes where theirs
## goes until it is moved), and End the session (the owner's, with Remove
## beside each person) or Leave. The look of Versions, the panel beside it
## in the menu.
##
## A BwDialog's (DialogContent), a sheet on a phone: its acts are in it,
## End's row and the chat's field under what scrolls; the × closes it.
##
## At a desk it is never a dialog (uxfixJ, uxaudit5 item 7: a dialog over the
## dimmed model, so nobody could build while seeing who was there or reading
## the chat): docked ([method dock]) it is the right column's Together tab
## beside the Inspector (InspectorPanel.lend_together), as Figma keeps who is
## there beside the canvas: who is in it with their faces, here or away, the
## chat filling the column's height, its field and End always at the foot.
## Each person's face is their letter on the colour their pointer and
## selection are drawn in, as the app bar's faces beside Share are
## (TogetherFaces).
class_name TogetherDialog
extends DialogContent

var together: Together
## The right column's tab, not a dialog (dock), and what puts it away there:
## the Inspector's tab chosen (Main).
var docked: bool = false
var put_away: Callable = Callable()
## What stands for its × while docked: the Inspector's tab (Main).
var close_control: Control = null

var _note: Label
## Docked: how to point a part out, a quiet line under the note.
var _hint: Label
var _chat_rule: HSeparator
var _start: Button
var _join_row: HBoxContainer
var _join_field: LineEdit
var _join: Button
var _link_row: HBoxContainer
var _link: LineEdit
var _copy: Button
var _rows: VBoxContainer
var _end: Button
var _end_row: HBoxContainer
## The body that scrolls, and under it what never does: the chat's field
## and End's row (_foot).
var _frame: VBoxContainer
var _foot: VBoxContainer
var _removes: Array[Button] = []
var _follows: Array[Button] = []
var _chat_box: VBoxContainer
var _chat_lines: Label
var _chat_row: HBoxContainer
var _chat_field: LineEdit
var _chat_send: Button
var _chat_note: Label
var _chat_sign_in: Button
## Building now (buildlive): the owner's session opened to watchers, its page
## and how many watch it, and each watcher who asked to build with Give a seat.
var _watch_box: VBoxContainer
var _watch_open: Button
var _watch_row: HBoxContainer
var _watch_copy: Button
var _watch_count: Label
var _watch_close: Button
var _asks: VBoxContainer
var _seats: Array[Button] = []
var _counting: Timer
## How often the panel asks how many watch, while it is open on a watched session.
const COUNT_EVERY := 20.0
## The chat lines shown, the newest last.
const CHAT_SHOWN := 8
## Who is in it and the chat, each kept to a height of its own that does not
## change while the session goes on: the panel grew with every line said
## and with each person in it, and Close moved (walk256, BT1). As many
## people and lines as these show at once; more scroll.
const PEOPLE_TALL := 3
const CHAT_TALL := 4
## And as few as a short room leaves them (buildfit): a laptop's browser,
## 1024 x 600, or a tablet held sideways. Set by the room alone, never by
## what is said, so they still hold still while a session goes on.
const PEOPLE_LEAST := 1
const CHAT_LEAST := 2
## Docked, who is here shows this many rows at most; more scroll.
const DOCKED_PEOPLE := 5
## A person's face in their row.
const FACE := 24.0
## A chat line's height and a person's row's, as _hold_heights last read
## them, and the room the body had at the last _keep_to.
var _line_h: float = 0.0
var _row_h: float = 0.0
var _gap_h: float = 0.0
var _body_room: float = INF
var _people_scroll: ScrollContainer
var _chat_scroll: ScrollContainer
var _busy: bool = false
## All it says and holds, above Close, scrolled up and down when the window
## has less room than it wants (_fit): grown by a session (its link, who is
## in it, the chat, how to point a part out), it ran 44 points past a
## tablet's screen held sideways, its title and close button off the top
## (dialogs_1024 on rel-m299).
var _body: ScrollContainer
var _column: VBoxContainer

const WIDTH := 440
## pointat (APP_UX8 #17): how to point a part out to the others, in a session.
const POINT_WORDS := ("To show the others a part, put the pointer on it and press "
	+ "{together_point}, or right-click it: Point it out to the others.")
## And for a finger, which has no key or right-click: a part held opens its
## menu, Point it out to the others among it (PhoneShell.open_context). One
## line, so a tablet held sideways has Close and End the session in sight.
const POINT_BY_FINGER := "Hold a part to point it out to the others."


func _ready() -> void:
	title = "Build together"
	width = WIDTH + 48.0
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.custom_minimum_size = Vector2(WIDTH, 0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column = column
	_body = ScrollContainer.new()
	_body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Dragged by a finger with no bar drawn, as a phone's lists are: shown,
	# the bar made the sheet its width wider than a phone (together_fit).
	if Phone.on():
		_body.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# What scrolls, and under it the chat's field and End's row, which never
	# do (_ready's end).
	_frame = self
	_frame.add_child(_body)
	_foot = VBoxContainer.new()
	_foot.add_theme_constant_override("separation", 8)
	_body.add_child(column)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(WIDTH, 0)
	column.add_child(_note)
	_hint = Label.new()
	_hint.theme_type_variation = &"PanelNote"
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.visible = false
	column.add_child(_hint)
	_start = Button.new()
	_start.text = "Start a session"
	_start.focus_mode = Control.FOCUS_NONE
	_start.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_start.tooltip_text = "Make a link for this model: whoever opens it sees the build, and joins you once signed in"
	_start.pressed.connect(_on_start)
	column.add_child(_start)
	_join_row = HBoxContainer.new()
	_join_row.add_theme_constant_override("separation", 8)
	_join_field = LineEdit.new()
	_join_field.placeholder_text = "Or paste a link someone sent you"
	_join_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_join_field.text_submitted.connect(func(_text: String) -> void: _on_join())
	_join_row.add_child(_join_field)
	_join = Button.new()
	_join.text = "Join"
	_join.focus_mode = Control.FOCUS_NONE
	_join.pressed.connect(_on_join)
	_join_row.add_child(_join)
	column.add_child(_join_row)
	_link_row = HBoxContainer.new()
	_link_row.add_theme_constant_override("separation", 8)
	_link = LineEdit.new()
	_link.editable = false
	_link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_link_row.add_child(_link)
	_copy = Button.new()
	_copy.text = "Copy link"
	_copy.focus_mode = Control.FOCUS_NONE
	_copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(together.link)
		_copy.text = "Copied")
	_link_row.add_child(_copy)
	column.add_child(_link_row)
	_make_link_switch(column)
	_make_watch_box(column)
	_make_name_box(column)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 4)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_people_scroll = _scroll_for(_rows)
	column.add_child(_people_scroll)
	# A short chat, under who is here.
	_chat_box = VBoxContainer.new()
	_chat_box.add_theme_constant_override("separation", 6)
	# Docked, a line between who is here and what they said (dock).
	_chat_rule = HSeparator.new()
	_chat_rule.theme_type_variation = &"FrameLine"
	_chat_rule.visible = false
	_chat_box.add_child(_chat_rule)
	_chat_lines = Label.new()
	_chat_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chat_lines.custom_minimum_size = Vector2(WIDTH, 0)
	_chat_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_scroll = _scroll_for(_chat_lines)
	_chat_box.add_child(_chat_scroll)
	_chat_row = HBoxContainer.new()
	_chat_row.add_theme_constant_override("separation", 8)
	_chat_field = LineEdit.new()
	_chat_field.placeholder_text = "Say something to the others"
	_chat_field.max_length = 280
	_chat_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_field.text_submitted.connect(func(_text: String) -> void: _on_chat())
	# A chat goes on: Enter sends the line and the next is typed straight
	# after. Let go on Enter (FocusGuard), the next line's letters went to the
	# studio as keys: a line about a chimney typed after one sent opened the
	# Minifigure dialog over the owner's model (together_flow on rel-m417's
	# preview, reds7). Escape and a click outside still give the keys back.
	_chat_field.keep_editing_on_text_submit = true
	_chat_field.set_meta(FocusGuard.KEEP_ON_ENTER, true)
	_chat_field.focus_entered.connect(func() -> void: LaidOut.into_view(_body, _chat_box))
	_chat_row.add_child(_chat_field)
	_chat_send = Button.new()
	_chat_send.text = "Send"
	_chat_send.focus_mode = Control.FOCUS_NONE
	_chat_send.pressed.connect(_on_chat)
	_chat_row.add_child(_chat_send)
	_foot.add_child(_chat_row)
	_chat_note = Label.new()
	_chat_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chat_note.custom_minimum_size = Vector2(WIDTH, 0)
	_chat_box.add_child(_chat_note)
	# In as a guest (reds10): Sign in under why chat is off, the door that
	# keeps them in the build as themselves (Main._become_together_member).
	_chat_sign_in = Button.new()
	_chat_sign_in.name = "together_chat_sign_in"
	_chat_sign_in.text = "Sign in to chat"
	_chat_sign_in.tooltip_text = "You stay in this build, with every part you put down still yours"
	_chat_sign_in.focus_mode = Control.FOCUS_NONE
	_chat_sign_in.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_chat_sign_in.visible = false
	_chat_sign_in.pressed.connect(func() -> void:
		if together.account != null:
			together.account.ask_for("chat"))
	_chat_box.add_child(_chat_sign_in)
	column.add_child(_chat_box)
	_end = Button.new()
	_end.focus_mode = Control.FOCUS_NONE
	_end.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_end.pressed.connect(_on_end)
	# End on the left, and the owner's Open or Close to watchers at the
	# other end of the same row: one place to open and close, apart from
	# End. The row and the chat's field are under what scrolls, not in it:
	# however tall the session's words, people, chat and asks grow, and
	# however short the window (a laptop's browser at 1366 x 768 has about
	# 648 points), End, the field and Close stay in sight. In the column,
	# the watch row pushed End out of sight on a tablet held sideways, and
	# the field went at 1280 x 720 (together_fit, 2026-11-23).
	_end_row = HBoxContainer.new()
	_end_row.add_theme_constant_override("separation", 8)
	_end_row.add_child(_end)
	var apart := Control.new()
	apart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_row.add_child(apart)
	_end_row.add_child(_watch_open)
	_end_row.add_child(_watch_close)
	_foot.add_child(_end_row)
	_frame.add_child(_foot)
	together.changed.connect(func() -> void:
		if visible:
			fill())
	# Kept to the room whenever what it holds wants another height (a
	# session started or ended, its words grown for a finger) or the window
	# changes size.
	_column.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	_foot.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	get_tree().root.size_changed.connect(_fit, CONNECT_DEFERRED)


## Somebody in a session with no name of their own was shown to the others
## as "Builder 2" (uxaudit7; the lead's call, 12-10): asked once, here, over
## who is in it, in one quiet field. Main sets [member ask_name] and saves
## what [signal name_given] says as their profile's name (api/people.js, its
## rules); nothing of their email is shown or used.
signal name_given(name: String)
## "Not now": never asked again on this device.
signal name_declined
## Somebody signed out who opened a link (togetherguest): the same field
## asks their name, and Join the build lets them in with it alone
## ([signal guest_join_asked]); Sign in instead puts the door up
## ([signal guest_sign_in_asked]). Main sets [member guest_invite] to
## {secret, words}; {} for none. Set again for the same link (its words, once
## the server says whose build of what), what they typed and a join under way
## stay as they are.
signal guest_join_asked(name: String)
signal guest_sign_in_asked
var guest_invite: Dictionary = {}:
	set(value):
		var again: bool = not value.is_empty() and str(value.get("secret", "")) == str(guest_invite.get("secret", ""))
		guest_invite = value
		if _name_box != null:
			if not again:
				_name_save.disabled = false
				_name_said.text = GUEST_HELP
			if visible:
				fill()
const GUEST_HELP := "Shown only to the others in this build. Chat opens once you sign in."
var ask_name: bool = false:
	set(value):
		ask_name = value
		if _name_box != null:
			_name_save.disabled = false
			_name_said.text = NAME_HELP
			# In as a guest before signing in (reds10): the name they were
			# called by, theirs to keep with a press.
			if value and _name_field.text.strip_edges().is_empty() and together != null:
				_name_field.text = together.was_guest
			if visible:
				fill()
const NAME_HELP := "Saved as your profile's name. Change it any time in your account."
var _name_box: VBoxContainer
var _name_field: LineEdit
var _name_save: Button
var _name_later: Button
var _name_said: Label


func _make_name_box(column: VBoxContainer) -> void:
	_name_box = VBoxContainer.new()
	_name_box.name = "TogetherName"
	_name_box.theme_type_variation = &"FieldColumn"
	_name_box.visible = false
	var asked := Label.new()
	asked.text = "What should the others call you?"
	asked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_box.add_child(asked)
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	_name_field = LineEdit.new()
	_name_field.placeholder_text = "Your name"
	_name_field.accessibility_name = "What should the others call you?"
	_name_field.max_length = 40
	_name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_field.text_submitted.connect(func(_text: String) -> void: _on_name())
	row.add_child(_name_field)
	_name_save = Button.new()
	_name_save.text = "Save"
	_name_save.focus_mode = Control.FOCUS_NONE
	_name_save.pressed.connect(_on_name)
	row.add_child(_name_save)
	_name_box.add_child(row)
	var foot := HBoxContainer.new()
	foot.theme_type_variation = &"ButtonRow"
	_name_said = Label.new()
	_name_said.theme_type_variation = &"PanelNote"
	_name_said.text = NAME_HELP
	_name_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_name_said)
	_name_later = Button.new()
	_name_later.text = "Not now"
	_name_later.theme_type_variation = &"QuietButton"
	_name_later.focus_mode = Control.FOCUS_NONE
	_name_later.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_name_later.pressed.connect(func() -> void:
		if not guest_invite.is_empty() and not together.live:
			guest_sign_in_asked.emit()
			return
		ask_name = false
		name_declined.emit())
	foot.add_child(_name_later)
	_name_box.add_child(foot)
	column.add_child(_name_box)


## The owner's: the link turned off (nobody new joins by it) and on again; and
## once somebody is out, their parts' fate, a press away (togetherguest).
var _link_switch: Button
var _removed_row: HBoxContainer
var _removed_said: Label
var _take_away: Button
## Who was last taken out, whose parts Take their parts away takes.
var _removed_who: String = ""


func _make_link_switch(column: VBoxContainer) -> void:
	# Beside Copy link, in the link's own row: a row of its own grew the panel
	# past a tablet's window once it was open to watchers (together_fit).
	_link_switch = Button.new()
	_link_switch.name = "TogetherLinkSwitch"
	_link_switch.theme_type_variation = &"QuietButton"
	_link_switch.focus_mode = Control.FOCUS_NONE
	_link_switch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_link_switch.pressed.connect(func() -> void:
		_link_switch.disabled = true
		var trouble: String = await together.set_link_off(not together.link_off)
		_link_switch.disabled = false
		if not trouble.is_empty():
			together.said.emit(trouble)
		fill())
	_link_row.add_child(_link_switch)
	_removed_row = HBoxContainer.new()
	_removed_row.name = "TogetherRemoved"
	_removed_row.theme_type_variation = &"ButtonRow"
	_removed_row.visible = false
	_removed_said = Label.new()
	_removed_said.theme_type_variation = &"PanelNote"
	_removed_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_removed_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_removed_row.add_child(_removed_said)
	_take_away = Button.new()
	_take_away.text = "Take their parts away"
	_take_away.focus_mode = Control.FOCUS_NONE
	_take_away.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_take_away.pressed.connect(func() -> void:
		var gone: int = together.take_away(_removed_who)
		_removed_row.visible = false
		_removed_who = ""
		if gone > 0:
			together.said.emit(tr("Took away what they put down. Undo puts it back."))
		fill())
	_removed_row.add_child(_take_away)
	column.add_child(_removed_row)


## Somebody the owner took out (Together.removed): their parts stay, named as
## theirs, and Take their parts away is the owner's other choice.
func offer_take_away(who: String, name: String, parts: int) -> void:
	if _removed_row == null:
		return
	_removed_who = who
	_removed_said.text = tr("%s is out. What they put down stays, named as theirs.") % name
	# Nothing of theirs in the model: nothing to choose.
	_removed_row.visible = parts > 0


func _fill_link_switch(live: bool) -> void:
	var mine: bool = live and together.owns
	_link_switch.visible = mine
	if not mine:
		_removed_row.visible = false
		return
	_link_switch.text = "Turn on" if together.link_off else "Turn off"
	_link_switch.tooltip_text = ("Turn the link on: let people join by it again" if together.link_off
		else "Turn the link off: nobody new joins by it; whoever is in builds on")
	_link_switch.accessibility_name = "Turn the link on" if together.link_off else "Turn the link off"


## Asking a guest's name (togetherguest): the field's words and its buttons'.
func _guest_asking() -> bool:
	return not guest_invite.is_empty() and not together.live


func _on_name() -> void:
	var called: String = _name_field.text.strip_edges()
	if called.is_empty() or _name_save.disabled:
		return
	_name_save.disabled = true
	if _guest_asking():
		_name_said.text = "Joining…"
		guest_join_asked.emit(called)
		return
	_name_said.text = "Saving…"
	name_given.emit(called)


## The name could not be saved: [param words] say why, under the field, and
## it is theirs to change and save again.
func name_refused(words: String) -> void:
	if _name_box == null:
		return
	_name_save.disabled = false
	_name_said.text = words


## Open to watchers, how many watch and Copy watch link, Close, and the asks
## to build. Open and Close are placed at the end of End's row (_ready).
func _make_watch_box(column: VBoxContainer) -> void:
	_watch_box = VBoxContainer.new()
	_watch_box.add_theme_constant_override("separation", 6)
	_watch_open = Button.new()
	_watch_open.text = "Open to watchers"
	_watch_open.focus_mode = Control.FOCUS_NONE
	_watch_open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_watch_open.tooltip_text = ("Anyone may watch you build at a page of its own, listed first on the home "
		+ "page and your profile; signed in, they chat and can ask to build")
	_watch_open.pressed.connect(func() -> void: _watch_act(together.open_to_watchers))
	# Open, how many watch and Copy watch link on one row.
	_watch_row = HBoxContainer.new()
	_watch_row.add_theme_constant_override("separation", 8)
	_watch_count = Label.new()
	_watch_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_watch_count.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_watch_row.add_child(_watch_count)
	_watch_copy = Button.new()
	_watch_copy.text = "Copy watch link"
	_watch_copy.tooltip_text = "The page anyone may watch on. It never lets anyone change the model"
	_watch_copy.focus_mode = Control.FOCUS_NONE
	_watch_copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(str(together.watch.get("link", "")))
		_watch_copy.text = "Copied")
	_watch_row.add_child(_watch_copy)
	_watch_box.add_child(_watch_row)
	_watch_close = Button.new()
	_watch_close.text = "Close to watchers"
	_watch_close.focus_mode = Control.FOCUS_NONE
	_watch_close.tooltip_text = "Its page says it is closed, and it is listed no more; the session goes on"
	_watch_close.pressed.connect(func() -> void: _watch_act(together.close_to_watchers))
	_asks = VBoxContainer.new()
	_asks.add_theme_constant_override("separation", 4)
	_watch_box.add_child(_asks)
	column.add_child(_watch_box)
	_counting = Timer.new()
	_counting.wait_time = COUNT_EVERY
	_counting.timeout.connect(func() -> void:
		if visible and not together.watch.is_empty():
			together.count_watchers())
	add_child(_counting)
	visibility_changed.connect(func() -> void:
		if visible and together.owns and not together.watch.is_empty():
			together.count_watchers()
			_counting.start()
		else:
			_counting.stop())


## Open or close it to watchers, the buttons held while it is asked.
func _watch_act(act: Callable) -> void:
	_busy = true
	fill()
	var trouble: String = await act.call()
	_busy = false
	if not trouble.is_empty():
		together.said.emit(trouble)
	if visible and not together.watch.is_empty():
		_counting.start()
	fill()


## What the watch box shows: the owner's alone, in a session.
func _fill_watch() -> void:
	for child: Node in _asks.get_children():
		child.queue_free()
	_seats.clear()
	var shown: bool = together.live and together.owns
	var open: bool = shown and not together.watch.is_empty()
	_watch_box.visible = open
	_watch_open.visible = shown and not open
	_watch_open.disabled = _busy
	_watch_row.visible = open
	_watch_close.visible = open
	_watch_close.disabled = _busy
	if not open:
		return
	_watch_copy.text = "Copy watch link"
	var n: int = int(together.watch.get("watchers", 0))
	_watch_count.text = "Nobody watching yet" if n == 0 else "1 watching" if n == 1 else "%d watching" % n
	for item: Variant in together.asks:
		var ask: Dictionary = item
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var words := Label.new()
		words.text = "%s asks to build" % str(ask.get("name", ""))
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(words)
		var give := Button.new()
		give.text = "Give a seat"
		give.focus_mode = Control.FOCUS_NONE
		give.disabled = _busy
		give.tooltip_text = "They join the session and build with you; Remove takes them out again"
		var who: String = str(ask.get("who", ""))
		give.pressed.connect(func() -> void: _watch_act(func() -> String: return await together.give_seat(who)))
		row.add_child(give)
		_seats.append(give)
		_asks.add_child(row)


## A list kept to a height of its own (_hold_heights), scrolled up and down.
func _scroll_for(inside: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(inside)
	return scroll


## As tall as what it holds, and no taller than the room its dialog leaves
## it in the window: past that, what it holds scrolls, and End and the ×
## stay on the screen. Grown once open (a session started: its link, who is
## in it, how to point a part out), it ran off the foot of a 720-pixel
## window (pointat_flow, 2026-11-13); the dialog keeps itself centred.
func _fit() -> void:
	# Docked, the column's height is its room: nothing to keep to.
	if docked or not is_up() or not is_inside_tree():
		return
	# The window, less its dialog's title row and margins and an edge above
	# and below (DialogContent.room).
	_keep_to(room())


## The body as tall as the column wants, or as [param most] leaves it
## beside the foot, Close and the panel's margins, never under four lines;
## whether that changed it. Who is here and the chat are cut to the room
## first (_cut_lists).
func _keep_to(most: float) -> bool:
	var around: float = get_combined_minimum_size().y - _body.get_combined_minimum_size().y
	_body_room = most - around
	_cut_lists()
	var wants: float = _column.get_combined_minimum_size().y
	var least: float = minf(wants, 4.0 * float(_note.get_line_height()))
	var tall: float = roundf(clampf(most - around, least, wants))
	if absf(_body.custom_minimum_size.y - tall) < 0.5:
		return false
	_body.custom_minimum_size.y = tall
	# Typing (a finger's keyboard up, the body short): what was said in
	# sight above the field, which is in the foot, not the body.
	if _chat_field.has_focus():
		LaidOut.into_view(_body, _chat_box)
	return true


## Show the session, or how to start or join one: docked, shown in its
## column's tab (Main chose the tab); else in its dialog.
func open() -> void:
	fill()
	if docked:
		visible = true
		_hold_heights.call_deferred()
		return
	ask_in_dialog()
	# Its height once its dialog is up, the room known.
	_fit()
	_hold_heights.call_deferred()


## The right column's Together tab from now on: as wide as the column, the
## chat taking the height who is here leaves, the field and End under it.
func dock() -> void:
	docked = true
	for words: Control in [_note, _chat_lines, _chat_note, _column]:
		words.custom_minimum_size.x = 0.0
	_body.custom_minimum_size.y = 0.0
	_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL


## A dialog again (Simple, which has no right column): its widths and
## heights as _ready made them, out of sight until it is asked.
func undock() -> void:
	docked = false
	for words: Control in [_note, _chat_lines, _chat_note, _column]:
		words.custom_minimum_size.x = WIDTH
	_column.size_flags_vertical = Control.SIZE_FILL
	_chat_box.size_flags_vertical = Control.SIZE_FILL
	_chat_scroll.size_flags_vertical = Control.SIZE_FILL
	visible = false


## Put away: docked, the column given back to the Inspector (the session
## going on); else its dialog closed.
func close(answer: BwDialog.Result = BwDialog.Result.DISMISSED) -> void:
	if docked:
		if put_away.is_valid():
			put_away.call()
		return
	super.close(answer)


## Whether it shows now: up in its dialog, or its tab chosen.
func is_up() -> bool:
	return is_visible_in_tree() if docked else super.is_up()


## Its ×, or docked the Inspector's tab, which puts it away.
func close_button() -> Button:
	return close_control as Button if docked else super.close_button()


## Who is in it and the chat their heights, from the words and buttons as
## they are drawn now, and the chat on its newest line.
func _hold_heights() -> void:
	if not is_instance_valid(_rows):
		return
	var line: float = float(_chat_lines.get_line_height()) \
		+ _chat_lines.get_theme_constant("line_spacing")
	var row: float = maxf(line, _copy.get_combined_minimum_size().y)
	var gap: float = float(_rows.get_theme_constant("separation"))
	_line_h = line
	_row_h = row
	_gap_h = gap
	_even_rows()
	_cut_lists()
	# Deferred, it ran before the layout made room for the line just said,
	# and the chat stopped a line short of it (together_chat_probe).
	LaidOut.to_end(_chat_scroll)


## Who is in it PEOPLE_TALL rows and the chat CHAT_TALL lines, or, where
## the body has less room than the session wants, fewer: the chat a line
## at a time to CHAT_LEAST, then who is here a row at a time to
## PEOPLE_LEAST. Past that the body scrolls. Its foot holds the field and
## End in sight either way.
func _cut_lists() -> void:
	if _line_h <= 0.0:
		return
	if docked:
		# Who is here as many rows as there are people, up to DOCKED_PEOPLE,
		# more scrolled; the chat the column's height under them, never fewer
		# than CHAT_LEAST lines (it expands: dock).
		var people_rows: int = clampi(_rows.get_child_count(), 1, DOCKED_PEOPLE)
		var rows_tall: float = _people_tall(people_rows)
		if _people_scroll.custom_minimum_size.y != rows_tall:
			_people_scroll.custom_minimum_size.y = rows_tall
		var least: float = CHAT_LEAST * _line_h
		if _chat_scroll.custom_minimum_size.y != least:
			_chat_scroll.custom_minimum_size.y = least
		LaidOut.to_end(_chat_scroll)
		return
	var chat_n: int = CHAT_TALL
	var people_n: int = PEOPLE_TALL
	var chat_in: bool = _chat_box.visible and _chat_scroll.visible
	if _people_scroll.visible and is_finite(_body_room):
		var rest: float = _column.get_combined_minimum_size().y - _people_scroll.custom_minimum_size.y \
			- (_chat_scroll.custom_minimum_size.y if chat_in else 0.0)
		var over: float = rest + _people_tall(PEOPLE_TALL) + (CHAT_TALL * _line_h if chat_in else 0.0) - _body_room
		while chat_in and over > 0.5 and chat_n > CHAT_LEAST:
			chat_n -= 1
			over -= _line_h
		while over > 0.5 and people_n > PEOPLE_LEAST:
			people_n -= 1
			over -= _row_h + _gap_h
	var people: float = _people_tall(people_n)
	if _people_scroll.custom_minimum_size.y != people:
		_people_scroll.custom_minimum_size.y = people
	var chat: float = chat_n * _line_h
	if _chat_scroll.custom_minimum_size.y != chat:
		_chat_scroll.custom_minimum_size.y = chat
		LaidOut.to_end(_chat_scroll)


## Every person's row as tall as one with buttons, yours too, so the list's
## height is whole rows: cut to one, it showed your row and half of the
## next, its buttons cut through the middle (buildfit, 1024 x 600).
func _even_rows() -> void:
	if _row_h <= 0.0:
		return
	for row: Node in _rows.get_children():
		if row is Control and (row as Control).custom_minimum_size.y != _row_h:
			(row as Control).custom_minimum_size.y = _row_h


func _people_tall(rows: int) -> float:
	return rows * _row_h + (rows - 1) * _gap_h


## What it says and shows, for the session as it is now.
func fill() -> void:
	for child: Node in _rows.get_children():
		child.queue_free()
	_removes.clear()
	_follows.clear()
	var live: bool = together.live
	_start.visible = not live
	_join_row.visible = not live
	_link_row.visible = live
	_end.visible = live
	_end_row.visible = live
	_foot.visible = live
	_people_scroll.visible = live
	_chat_box.visible = live
	var guest_asked: bool = _guest_asking()
	_name_box.visible = (live and ask_name) or guest_asked
	_name_save.text = "Join the build" if guest_asked else "Save"
	_name_later.text = "Sign in instead" if guest_asked else "Not now"
	_start.disabled = _busy
	_join.disabled = _busy
	_fill_watch()
	_fill_link_switch(live)
	_hint.visible = false
	_chat_rule.visible = docked
	if guest_asked:
		# Somebody sent the link, signed out (togetherguest): a name is all it
		# takes; Start and the pasted link are not theirs to need.
		_start.visible = false
		_join_row.visible = false
		_note.text = str(guest_invite.get("words", ""))
		return
	if not live:
		_note.text = ("Build this model with someone else, live, each in your own browser or the "
			+ "app. Start a session and send them its link: it shows them the model, and they join "
			+ "with just a name, no account needed. Each of you sees the other's parts as they go "
			+ "down, and your Undo takes back only your own.")
		if not together.ended_words.is_empty():
			_note.text = together.ended_words + "\n\n" + _note.text
		return
	_link.text = together.link
	_copy.text = "Copy link"
	var others: int = 0
	for person: Variant in together.people:
		if not (person as Dictionary).get("me", false):
			others += 1
	if together.owns:
		# Docked, a line: the column is 300 wide, and no panel holds prose.
		# The link opens its own page (invitepage): the model and who invites,
		# and Join the build, which asks for a sign-in only then.
		_note.text = "Anyone with this link sees the build and can join you." if docked \
			else ("Send this link to whoever you are building with. It shows them the model and who "
			+ "invites them, and they join with just a name or signed in, until you end the session or "
			+ "turn the link off. The model stays yours and saves as usual.")
		# Turned off beside Copy link: said here, where the link is spoken of.
		if together.link_off:
			_note.text = "The link is off: nobody new can join until you turn it on."
		_end.text = "End the session"
	else:
		_note.text = ("You are building “%s” with %s. Your Undo takes back only your own changes.") \
			% [together.store.title, "the others" if others != 1 else "one other"]
		_end.text = "Leave"
	# pointat (APP_UX8 #17): how to show the others a part, its key as the
	# person's keymap has it, or by a finger.
	var point: String = POINT_BY_FINGER if Phone.on() else Keymap.filled(POINT_WORDS, true)
	# Docked, how to point a part out is a quiet line of its own under the
	# note; in a dialog, a paragraph of the note as before.
	_hint.visible = docked
	if docked:
		_hint.text = point
	else:
		_note.text += "\n\n" + point
	for item: Variant in together.people:
		var person: Dictionary = item
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		# Their face: their letter on the colour their pointer and selection
		# are drawn in (the app bar's faces are the same), dimmed while away.
		var here: bool = bool(person.get("here", false))
		var face: BwFace = TogetherFaces.face_of(person, together, FACE)
		face.tooltip_text = "Their pointer and the parts they select are drawn in this colour"
		face.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(face)
		var names := VBoxContainer.new()
		names.add_theme_constant_override("separation", 0)
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(names)
		var words := Label.new()
		var who: String = str(person.get("name", ""))
		if bool(person.get("me", false)):
			who += " (you)"
		elif bool(person.get("owner", false)) and who != "The owner":
			who += " (its owner)"
		elif bool(person.get("guest", false)):
			who = tr("%s (guest)") % who
		words.text = who
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		names.add_child(words)
		var where := Label.new()
		where.theme_type_variation = &"PanelNote"
		where.text = "here" if here else "away"
		# What they put down, named as theirs (togetherguest): counted for
		# the others, as the owner sees a guest's parts land.
		var made: int = together.parts_of(str(person.get("who", ""))).size() \
			if not bool(person.get("me", false)) else 0
		if made > 0:
			where.text = tr(where.text) + " · " + Counted.of(made, "part")
		names.add_child(where)
		if not bool(person.get("me", false)):
			var them: String = str(person.get("who", ""))
			# Follow and Remove as the row's pictures, their words in their
			# tooltips: a row of words cut the name in a 300-wide column.
			var follow := Button.new()
			follow.theme_type_variation = &"IconButton"
			follow.toggle_mode = true
			follow.button_pressed = together.following == them
			follow.icon = get_theme_icon(&"eye", &"BwLineIcons")
			follow.focus_mode = Control.FOCUS_NONE
			follow.disabled = not here
			follow.tooltip_text = ("Following %s: your view goes where theirs goes. Press to stop" if follow.button_pressed
				else "Follow %s: your view goes where theirs goes, until you move it yourself") % str(person.get("name", ""))
			follow.accessibility_name = "Following" if follow.button_pressed else "Follow"
			follow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			follow.custom_minimum_size = _icon_target()
			follow.pressed.connect(func() -> void:
				if together.following == them:
					together.unfollow()
				else:
					var trouble: String = together.follow(them)
					if not trouble.is_empty():
						together.said.emit(trouble))
			row.add_child(follow)
			_follows.append(follow)
		if together.owns and not bool(person.get("me", false)):
			var take_out := Button.new()
			take_out.theme_type_variation = &"IconButton"
			take_out.icon = get_theme_icon(&"close", &"BwLineIcons")
			take_out.focus_mode = Control.FOCUS_NONE
			take_out.tooltip_text = "Remove %s from the session: the link no longer lets them in" % str(person.get("name", ""))
			take_out.accessibility_name = "Remove"
			take_out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			take_out.custom_minimum_size = _icon_target()
			take_out.pressed.connect(func() -> void: together.remove(str(person.get("who", ""))))
			row.add_child(take_out)
			_removes.append(take_out)
		_rows.add_child(row)
	_even_rows()
	_fill_chat()
	_hold_heights()


## A row's Follow and Remove: a fingertip each way for a finger (44 points,
## as every target a finger presses), the theme's icon button at a desk.
func _icon_target() -> Vector2:
	return Vector2(44.0, 44.0) if Phone.on() or BwTheme.touch else Vector2.ZERO


## The last lines of the chat, and the field to say one; or why not.
func _fill_chat() -> void:
	var lines := PackedStringArray()
	var shown: Array = together.messages.slice(maxi(0, together.messages.size() - CHAT_SHOWN))
	for line: Variant in shown:
		lines.append("%s: %s" % [(line as Dictionary).get("name", ""), (line as Dictionary).get("text", "")])
	_chat_lines.text = "\n".join(lines)
	var allowed: bool = together.chat_words.is_empty()
	_chat_scroll.visible = allowed
	_chat_row.visible = allowed
	_chat_note.visible = not allowed
	_chat_note.text = together.chat_words
	_chat_sign_in.visible = not allowed and together.live and not together.guest.is_empty()


func _on_chat() -> void:
	if _chat_field.text.strip_edges().is_empty():
		return
	var trouble: String = together.chat(_chat_field.text)
	if trouble.is_empty():
		_chat_field.text = ""
	else:
		together.said.emit(trouble)


## Said when another model was opened while the door was up: the press was
## for the one open then, and nothing is started or joined on this one.
const LATE := "Another model was opened meanwhile: press it again on the model you want."


## Signed out, the door for [param act] first (Account.ask_for: what building
## together with an account gives), this panel put away under it, one
## surface at a time, and back once they are in or say Not now. True when
## somebody is signed in.
func _door(act: String) -> bool:
	var account: Account = together.account
	# Wholly in: the age question answered too (Account.wholly_in), or the
	# session went on over it (uxaudit7 #1).
	if account == null or account.wholly_in() or account.ask_wanted.get_connections().is_empty():
		return true
	var was_docked: bool = docked
	if not was_docked:
		close()
	var yes: bool = await account.ask_for(act)
	if not was_docked and not is_up():
		open()
	return yes


func _on_start() -> void:
	# The model the press was made on, carried past the door's wait: the
	# session starts on it or not at all (test_late_tickets).
	var by: Builder.Intent = Builder.carry()
	if not await _door("together"):
		return
	_busy = true
	fill()
	var said: Variant = await Builder.on_wait(by, together.start)
	var trouble: String = str(said) if said != null else LATE
	_busy = false
	if not trouble.is_empty():
		together.said.emit(trouble)
	fill()


## A session started and its link put on the clipboard (the first build's
## Build it with a friend, reds10): one press from the house to a link to
## send, said on the status line; Copy link beside it copies it again.
func start_and_copy() -> void:
	if not together.live:
		await _on_start()
	if not together.live or together.link.is_empty():
		return
	DisplayServer.clipboard_set(together.link)
	_copy.text = "Copied"
	together.said.emit(String(tr("The link is copied: send it to a friend, and you build this together, live.")))


func _on_join() -> void:
	# Enter in the field with nothing in it, or not a link, joins nothing
	# and keeps the panel up, saying so.
	if TogetherLink.secret_in(_join_field.text).is_empty():
		if not _join_field.text.strip_edges().is_empty():
			_note.text = "That is not a Build together link. Paste the whole link you were sent."
		return
	var by: Builder.Intent = Builder.carry()
	if not await _door("join"):
		return
	_busy = true
	fill()
	close()
	var said: Variant = await Builder.on_wait(by, together.join.bind(_join_field.text))
	var trouble: String = str(said) if said != null else LATE
	_busy = false
	if not trouble.is_empty():
		together.said.emit(trouble)
	else:
		_join_field.text = ""
		open()


func _on_end() -> void:
	if together.owns:
		await together.end()
	else:
		await together.leave()
	fill()


## What a browser check presses.
func controls_by_name() -> Dictionary:
	# Docked, it stays shown in its tab while the Inspector's page covers it.
	if not is_visible_in_tree():
		return {}
	var out: Dictionary = {"together_close": close_button()}
	if _start.is_visible_in_tree():
		out["together_start"] = _start
		out["together_join_field"] = _join_field
		out["together_join"] = _join
	if _link_row.is_visible_in_tree():
		out["together_copy"] = _copy
		out["together_end"] = _end
	if _watch_open.is_visible_in_tree():
		out["together_watch_open"] = _watch_open
	if _watch_row.is_visible_in_tree():
		out["together_watch_copy"] = _watch_copy
	if _watch_close.is_visible_in_tree():
		out["together_watch_close"] = _watch_close
	for n: int in _seats.size():
		out["together_seat_%d" % (n + 1)] = _seats[n]
	if _chat_row.is_visible_in_tree():
		out["together_chat_field"] = _chat_field
		out["together_chat_send"] = _chat_send
	if _chat_sign_in.is_visible_in_tree():
		out["together_chat_sign_in"] = _chat_sign_in
	if _name_box.is_visible_in_tree():
		out["together_name_field"] = _name_field
		out["together_name_save"] = _name_save
		out["together_name_later"] = _name_later
		# Asking a guest's name: the same field, its Save Join the build.
		if _guest_asking():
			out["together_guest_join"] = _name_save
			out["together_guest_sign_in"] = _name_later
	if _link_switch.is_visible_in_tree():
		out["together_link_switch"] = _link_switch
	if _take_away.is_visible_in_tree():
		out["together_take_away"] = _take_away
	for n: int in _removes.size():
		out["together_remove_%d" % (n + 1)] = _removes[n]
	for n: int in _follows.size():
		out["together_follow_%d" % (n + 1)] = _follows[n]
	return out


## What it says, for a probe.
func page_state() -> Dictionary:
	var people: Array = []
	if _rows != null:
		for row: Node in _rows.get_children():
			if row.is_queued_for_deletion():
				continue
			var words: Array = []
			for label: Node in row.find_children("*", "Label", true, false):
				words.append((label as Label).text)
			people.append(" · ".join(words))
	var note: String = _note.text if _note != null else ""
	if _hint != null and _hint.visible:
		note += "\n\n" + _hint.text
	return {"open": visible, "docked": docked, "note": note,
		"watch": _watch_count.text if _watch_count != null and _watch_row.visible else "",
		"asks": _seats.size(), "chat": _chat_lines.text if _chat_lines != null else "", "people": people}
