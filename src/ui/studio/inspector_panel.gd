## The inspector (studio2, 12-07; docs/STUDIO_LAYOUT.md): one fixed panel down
## the right, 300 wide (260 to 420 by dragging its edge), there whether or not
## anything is selected, so the model never slides as a click selects.
##
## Nothing selected: the model's facts (its parts, size, weight, whether it
## stands). One part: its card (SelectionCard: picture, name, number, colour,
## place, turn, step; its size on the number line), then Duplicate, Hide and
## Delete, then the model's facts under a line. Several: their count, their
## colour, their size together, the same actions. The sizes are the status
## line's (StatusBar, ModelSize), which shows them no more under the frame:
## said here the frame they change (modelinfo_probe).
## What the bar floating beside the selection did is here and in the
## right-click menu.
##
## A Build together session is the column's second tab (uxfixJ, uxaudit5 item
## 7: it was a dialog over the dimmed model, so nobody could build while seeing
## who was there or reading the chat): Inspector | Together along its head, as
## the left panel's tabs, while the session's panel is lent here ([method
## lend_together]); the Inspector's tab takes the column back, the session
## going on, and the faces in the app bar bring its tab again.
##
## A tool's panel is a tab the same way (uxfixK, uxaudit6 item 1): Simulate,
## Motions, Stress, Comments and the rest opened as a third column between the
## parts and the inspector, each its own width and head, and left the model
## about 490 of 1440. The tools' column is lent here ([method lend_tools]), its
## tab the tool's name with its × ([method show_tool]); the Inspector's tab
## shows the selection while the tool goes on, and the × closes the tool.
extends PanelContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

## The selection's actions, by command, in the layout's order.
const ACTIONS: Array[String] = ["duplicate", "hide", "delete"]

var shell: Shell
## The selection card (SelectionCard), made by Main and lent here.
var card: Control
var _count: Label
var _actions: HBoxContainer
var _buttons: Dictionary = {}
var _facts: GridContainer
var _fact_values: Dictionary = {}
var _looked_at: int = 0
## The selection over the model's facts, split by one handle (BwSplit,
## splitpanel): the facts keep their height at the foot, or fold to their
## title, and the card has the rest. Nothing selected, the facts alone.
var _split: BwSplit
var _facts_head: HBoxContainer
var _facts_pad: MarginContainer
## The selection's region's whole: its card and actions, padded.
var _card_pad: MarginContainer
## Whether the facts stand under the selection, and what it was decided for
## (_size_split).
var _facts_fit: bool = true
var _fit_decided_for: Array = []
## The selection's size, under its card: shown while parts are selected.
var _picked: GridContainer
var _picked_size: Label
var _hears_size: bool = false
## The facts block's head: "Model", or the sub-assembly being edited.
var _model_head: Label
## The model's credit, a row of its facts ([method _show_credit]): who made
## it and its licence, and a link to its page.
var _credit: VBoxContainer
var _credit_words: Label
var _credit_link: LinkButton
var _credit_page: String = ""
## The sub-assembly the facts were last worked out for and the model's
## generation then, and what they said ([method _inside_facts]).
var _inside_for: Array = []
var _inside_said: PackedStringArray = []
## The sub-assembly whose facts are being worked out over frames, as
## [member _inside_for] keys them ([method _walk_inside]).
var _inside_walking: Array = []
## The head's fold (FoldRail.fold_button) and what it does: the frame folds
## the right column to its rail (Main.fold_side).
var fold: Callable
var _fold: Button
## The head's title, and in its place while a session's panel is lent the
## tabs Inspector and Together (lend_together).
var _title: Label
var _tabs_row: HBoxContainer
var tabs: Dictionary = {}
## The tabs' room in the head, which asks for no width (gdscript-traps, a bar
## in a column): the tabs' words made the column 309 wide at 1280, 9 past the
## window, with Build together and a tool open (scrollgutter, uifit1229).
## Short of room they give way as the app's bars do (the tool bar's words,
## Share), each to its picture alone, its name in its tooltip and its
## accessible name ([method _fit_tabs]).
var _tab_room: ScrollContainer
## Each tab's name (its words, in English), its tooltip and its picture: the
## right rail's (Main._show_rails), the tool's as Main names it (show_tool).
var _tab_words: Dictionary = {"Inspector": "Inspector", "Together": "Together", "Tool": ""}
var _tab_tips: Dictionary = {"Inspector": "What is selected, or the model's facts",
	"Together": "Who is building with you, and the chat", "Tool": ""}
var _tab_pictures: Dictionary = {"Inspector": &"sliders", "Together": &"users", "Tool": &"wand"}
## The tabs given way to their pictures now ({page: true}).
var _tabs_folded: Dictionary = {}
var _tabs_fit_queued: bool = false
## The order the tabs give way in, one at a time until the row fits: the
## Inspector's first (its picture is the rail's, there whenever the column
## is), the tool's name last (which tool is open). The open tab never gives
## way: its words say which page is shown, and the next in the order goes
## instead (the lead's look, uifit1229). If the open tab and the others'
## pictures still do not fit, the room clips the row; the column never grows.
const TAB_FOLDS: Array[String] = ["Inspector", "Together", "Tool"]
## Build together's page, shown in place of the Inspector's (the split).
var _together_page: PanelContainer
var _together_pad: MarginContainer
var _together_lent: bool = false
## The tools' column's page (lend_tools), its tab named for the tool open
## (show_tool) and the tab's ×.
var _tool_page: PanelContainer
var _tool_close: Button
var _chosen: String = "Inspector"
## Told when a tab is pressed: the page chosen ("Inspector", "Together",
## "Tool").
signal page_chosen(page: String)
## The tool's tab's × pressed: the tool open is to close.
signal tool_closed

const FoldRailScript := preload("res://src/ui/studio/fold_rail.gd")


func _init() -> void:
	name = "InspectorPanel"


func _ready() -> void:
	StudioLook.dress(self, &"FrameRight")
	mouse_filter = Control.MOUSE_FILTER_STOP
	var column := VBoxContainer.new()
	column.name = "Column"
	column.theme_type_variation = &"FrameColumn"
	add_child(column)
	var top := HBoxContainer.new()
	top.name = "HeadRow"
	top.theme_type_variation = &"FrameRow"
	column.add_child(top)
	var head := MarginContainer.new()
	head.name = "Head"
	head.custom_minimum_size = Vector2(0, FoldRailScript.HEAD_TALL)
	head.theme_type_variation = &"PanelHeadPad"
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	var head_row := HBoxContainer.new()
	head.add_child(head_row)
	var title := Label.new()
	title.name = "Title"
	title.theme_type_variation = &"PanelTitle"
	# In English, drawn in the language, as the Model head (reds5): its tabs
	# and their tips said once here stayed German after French was chosen
	# (polish7, english_left's walk once the left column came back).
	title.text = "Inspector"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head_row.add_child(title)
	_title = title
	# Inspector | Together, as the left panel's tabs (PanelTab), in the
	# title's place while a session's panel is lent (lend_together).
	_tab_room = ScrollContainer.new()
	_tab_room.name = "TabRoom"
	_tab_room.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_tab_room.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_room.mouse_filter = Control.MOUSE_FILTER_PASS
	_tab_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_room.visible = false
	_tab_room.resized.connect(_fit_tabs_soon)
	head_row.add_child(_tab_room)
	_tabs_row = HBoxContainer.new()
	_tabs_row.name = "Tabs"
	_tabs_row.theme_type_variation = &"PanelTabRow"
	_tabs_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tab_room.add_child(_tabs_row)
	for page: String in ["Inspector", "Together", "Tool"]:
		var tab := Button.new()
		tab.name = "panel_tab_" + page.to_lower()
		StudioLook.dress(tab, &"PanelTab")
		tab.text = page
		tab.toggle_mode = true
		tab.tooltip_text = _tab_tips[page]
		tab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		FocusGuard.by_keyboard(tab)
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab.pressed.connect(func() -> void:
			choose(page)
			page_chosen.emit(page))
		tab.visible = page == "Inspector"
		if page == "Tool":
			# The tool's name and its ×, as a document's tab has them: one
			# pair, the × close against the words.
			var pair := HBoxContainer.new()
			pair.name = "ToolTab"
			pair.theme_type_variation = &"FrameRow"
			_tabs_row.add_child(pair)
			pair.add_child(tab)
			tab.visible = true
			_tool_close = BwDialog.close_control(func() -> void: tool_closed.emit(), tr("Close the tool"))
			_tool_close.name = "panel_tab_tool_close"
			pair.add_child(_tool_close)
			pair.visible = false
		else:
			_tabs_row.add_child(tab)
		tabs[page] = tab
	_count = Label.new()
	_count.name = "Count"
	_count.theme_type_variation = &"PanelNote"
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head_row.add_child(_count)
	# Its fold at the head's outer corner, as every side panel's (panelfold),
	# where the folded rail has its unfold (FoldRail.at_edge).
	_fold = FoldRailScript.fold_button("right", "Hide the inspector ({panel_right})", func() -> void:
		if fold.is_valid():
			fold.call())
	top.add_child(FoldRailScript.at_edge(_fold, false))
	var line := HSeparator.new()
	line.theme_type_variation = &"FrameLine"
	column.add_child(line)
	var scroll := BwScroll.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.theme_type_variation = &"PanelPadScrolled"
	# The bar's kept room and its gutter are the card's right margin, the
	# bar at the panel's edge (BwScroll), as the facts' below.
	scroll.add_child(pad)
	_card_pad = pad
	var body := VBoxContainer.new()
	body.name = "Body"
	body.theme_type_variation = &"InspectColumn"
	pad.add_child(body)
	if card != null:
		if card.get_parent() != null:
			card.get_parent().remove_child(card)
		body.add_child(card)
		card.set("fit_tall", false)
		card.size_flags_vertical = Control.SIZE_FILL
		# Its own scroll is this panel's: it stands as tall as it is.
		(card as ScrollContainer).vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# How big several selected parts are together, as the model's facts say
	# the model's, to see whether a wing will fit (APP_UX5).
	_picked = GridContainer.new()
	_picked.name = "SelectionFacts"
	_picked.columns = 2
	_picked.theme_type_variation = &"FactGrid"
	_picked.visible = false
	body.add_child(_picked)
	var picked_label := Label.new()
	picked_label.theme_type_variation = &"PanelNote"
	picked_label.text = "Size"
	_picked.add_child(picked_label)
	_picked_size = Label.new()
	_picked_size.name = "selection_size"
	_picked_size.theme_type_variation = &"StatusText"
	_picked_size.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picked_size.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_picked.add_child(_picked_size)
	_actions = HBoxContainer.new()
	_actions.name = "Actions"
	_actions.theme_type_variation = &"ActionRow"
	body.add_child(_actions)
	for command: String in ACTIONS:
		var button := Button.new()
		button.name = "inspect_" + command
		button.theme_type_variation = &"SecondaryButton"
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text = shell.commands.by_name[command].label() if shell.commands.by_name.has(command) \
			else command.capitalize()
		button.tooltip_text = button.text
		var keys: String = shell.key_words(command)
		if not keys.is_empty():
			button.tooltip_text += "   " + keys
		FocusGuard.by_keyboard(button)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(func() -> void: shell.run(command))
		_actions.add_child(button)
		_buttons[command] = button
	# The model's facts, the split's second region: their own scroll, their
	# title with its fold, the split's line the one line over them.
	var facts_scroll := BwScroll.new()
	facts_scroll.name = "FactsScroll"
	facts_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_facts_pad = MarginContainer.new()
	_facts_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_facts_pad.theme_type_variation = &"PanelPadScrolled"
	facts_scroll.add_child(_facts_pad)
	var facts_column := VBoxContainer.new()
	facts_column.name = "ModelFacts"
	facts_column.theme_type_variation = &"InspectColumn"
	_facts_pad.add_child(facts_column)
	_facts_head = HBoxContainer.new()
	_facts_head.name = "ModelHeadRow"
	facts_column.add_child(_facts_head)
	var model_head := Label.new()
	model_head.name = "ModelHead"
	model_head.theme_type_variation = &"PanelTitle"
	# In English, drawn in the language: given tr()'s "Modell" it had no entry
	# and stayed German after the language changed (studio_words, reds5).
	model_head.text = "Model"
	model_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	model_head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	model_head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_facts_head.add_child(model_head)
	_model_head = model_head
	_facts = GridContainer.new()
	_facts.name = "Facts"
	_facts.columns = 2
	_facts.theme_type_variation = &"FactGrid"
	facts_column.add_child(_facts)
	_split = BwSplit.make("inspector_model", scroll, facts_scroll, 160.0, "Model")
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_split)
	# Build together's page in the split's place, the column's height under the
	# same head; the split, the Inspector's page, kept whole beside it.
	_together_page = PanelContainer.new()
	_together_page.name = "TogetherPage"
	StudioLook.dress(_together_page, &"FramePage")
	_together_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_together_page.visible = false
	column.add_child(_together_page)
	_together_pad = MarginContainer.new()
	_together_pad.name = "Pad"
	# Build together's body is a BwScroll at the pad's right: its bar's kept
	# room and gutter are the pad's right room (as the card's and the facts').
	_together_pad.theme_type_variation = &"PanelPadScrolled"
	_together_page.add_child(_together_pad)
	# The tools' column's page, the same way: the column scrolls itself.
	_tool_page = PanelContainer.new()
	_tool_page.name = "ToolPage"
	StudioLook.dress(_tool_page, &"FramePage")
	_tool_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tool_page.visible = false
	column.add_child(_tool_page)
	_facts_head.add_child(_split.fold_button())
	_split.folded.connect(func(is_folded: bool) -> void: _facts.visible = not is_folded)
	_facts.visible = not _split.is_folded()
	for fact: String in ["Parts", "Size", "Weight", "Stands"]:
		var label := Label.new()
		label.theme_type_variation = &"PanelNote"
		label.text = fact
		_facts.add_child(label)
		var value := Label.new()
		value.name = "fact_" + fact.to_lower()
		value.theme_type_variation = &"StatusText"
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_facts.add_child(value)
		_fact_values[fact] = value
	# Whose the model is, when it is someone else's (a set from the LDraw
	# library, a model from the gallery): "LDraw model by Roland Dahl, CCAL
	# 2.0" and a link to its page, a row of the facts while nothing is
	# selected (ModelStore.credit). Its licence asks that it be said; under
	# the frame it was said nowhere but the status line at open, the old
	# inspector's row having no place here (stale3, library_flow).
	var credit_label := Label.new()
	credit_label.theme_type_variation = &"PanelNote"
	credit_label.text = "Credit"
	credit_label.visible = false
	_facts.add_child(credit_label)
	_credit = VBoxContainer.new()
	_credit.name = "fact_credit"
	_credit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credit.visible = false
	_facts.add_child(_credit)
	_credit_words = Label.new()
	_credit_words.name = "credit_words"
	_credit_words.theme_type_variation = &"StatusText"
	_credit_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credit.add_child(_credit_words)
	_credit_link = LinkButton.new()
	_credit_link.name = "credit_page"
	_credit_link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_credit_link.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	FocusGuard.by_keyboard(_credit_link)
	_credit_link.pressed.connect(func() -> void:
		if not _credit_page.is_empty():
			Outside.open_link(_credit_page))
	_credit.add_child(_credit_link)
	shell.builder.selection_changed.connect(func(_count_now: int) -> void: show_state())
	show_state()
	_size_split.call_deferred()
	# The facts' own height changes as they are said and laid out (Size wraps
	# to two lines once the column has its width): the split's height out of
	# the box follows it. Their minimum alone was not heard at the start
	# (studio3: Stands 16 under the fold at 1440 x 900); the pad is laid out
	# at its new height either way. A function of the facts' own height, never
	# of the region's, so it cannot move the line again.
	_facts.minimum_size_changed.connect(_size_split, CONNECT_DEFERRED)
	_facts_pad.resized.connect(_size_split, CONNECT_DEFERRED)
	# And of the room the split has and the card's whole: neither moves as
	# the line does, so they cannot move it again either.
	_split.resized.connect(_size_split, CONNECT_DEFERRED)
	_card_pad.minimum_size_changed.connect(_size_split, CONNECT_DEFERRED)


## The split's sizes from the facts' own: folded, their title; at the least,
## its first row; out of the box, all four where the selection's whole leaves
## the room, else the room it leaves, or none.
func _size_split() -> void:
	var pads: float = float(_facts_pad.get_theme_constant(&"margin_top") + _facts_pad.get_theme_constant(&"margin_bottom"))
	var head: float = _facts_head.get_combined_minimum_size().y
	var gap: float = float((_facts.get_parent() as VBoxContainer).get_theme_constant(&"separation"))
	var line: float = (_facts.get_child(1) as Control).get_combined_minimum_size().y if _facts.get_child_count() > 1 \
		else 18.0
	var row_gap: float = float(_facts.get_theme_constant(&"v_separation"))
	_split.fold_tall = ceilf(pads + head)
	_split.least_second = ceilf(pads + head + gap + line)
	# Out of the box as tall as the facts are (Size wraps to two lines in
	# 300), so none is under the fold; four rows of one line before they show.
	var whole: float = _facts_pad.get_combined_minimum_size().y if _facts.visible else 0.0
	var wanted: float = ceilf(maxf(whole, pads + head + gap + line * 4.0 + row_gap * 3.0))
	# Out of the box the selection comes whole first: its boxes and its
	# actions in sight, the facts under them as tall as the room left, the
	# rest in their own scroll; with not even their first row's room, the
	# selection alone (the facts stay on the status line). At 1280 x 720 the
	# facts' whole height put Notes, Clone, Hide and Delete behind the card's
	# scroller, what columns_probe guards (appux371: only X and Y in sight).
	# A height dragged to, or the facts folded, is the person's and is kept.
	# The room rounded down, so the card is never a unit short of its whole
	# and its scroller never shows for it. Whether the facts stand under it at
	# all is decided once a selection, a height and a language, never as the
	# facts' or the card's words are laid out again: decided on every change,
	# the region put away and brought back made the facts' wrapped words
	# measure again, and the layout never settled (languages_probe, 12-09).
	var own: bool = _split.is_folded() or not is_equal_approx(_split.asked_tall(), _split.default_tall)
	var room: float = floorf(_split.size.y - BwSplit.LINE - _card_pad.get_combined_minimum_size().y)
	var selecting: bool = _split.first().visible and _split.size.y > 0.0 and not own
	var key: Array = [selecting, shell.builder.selection_revision, roundi(_split.size.y),
		TranslationServer.get_locale()]
	# Put away only as a selection, a height or a language comes; brought back
	# whenever the room is there. Measured with the card's scroller showing,
	# its words wrap narrower and the card reads taller than it is: once the
	# facts go the bar goes, the card measures its own, and the facts come
	# back in the room it leaves. One way within a key, so it cannot swing.
	var fits: bool = not selecting or room >= minf(wanted, _split.least_second)
	if key != _fit_decided_for:
		_fit_decided_for = key
		_facts_fit = fits
	elif fits:
		_facts_fit = true
	if selecting and _facts_fit and room < wanted:
		wanted = maxf(room, _split.least_second)
	_split.default_tall = wanted
	_split.least_first = 120.0
	if _split.second().visible != _facts_fit:
		_split.second().visible = _facts_fit
	_split.queue_sort()


## As the selection and the model are now: its count in the header, the
## actions shown while there is a selection and greyed where they cannot run,
## the model's facts from the status line's own (StatusBar.fields).
func show_state() -> void:
	if shell == null or _count == null:
		return
	var selected: int = shell.builder.selection.size()
	# In English, drawn in the language (Language): a control keeps the
	# English it was given, so it follows a language chosen while it shows.
	_count.text = "%d selected" % selected if selected > 0 else "Nothing selected"
	_actions.visible = selected > 0
	# Nothing selected: the facts alone, whole, the split's handle away.
	var scroll: Control = _split.first()
	if scroll.visible != (selected > 0):
		scroll.visible = selected > 0
		_size_split.call_deferred()
	var facts_shown: bool = selected == 0 or not _split.is_folded()
	if _facts.visible != facts_shown:
		_facts.visible = facts_shown
	for command: String in _buttons:
		var button: Button = _buttons[command]
		var usable: bool = shell.can(command)
		if button.disabled == usable:
			button.disabled = not usable
	if shell.status == null:
		return
	var said: Dictionary = shell.status.fields()
	var counts: PackedStringArray = str(said.get("counts", "")).split(" · ", false)
	# An empty model's facts plain (uxfixG): Parts 0 and nothing else. What
	# to do with it is said once, by the Model tab or the status line.
	var empty: bool = shell.world.brick_count() - shell.store.scenery.size() <= 0
	# Inside a sub-assembly (its path at the head of the model, AssemblyBanner):
	# its own name, count, size and weight. The block said the whole file's,
	# the orrery's 502 bricks while the path said Gear trains (uxaudit6 item
	# 5). Whether it stands is the whole model's question.
	var inside: PackedStringArray = _inside_facts()
	for row: String in ["Size", "Weight", "Stands"]:
		var hidden: bool = empty or (row == "Stands" and not inside.is_empty())
		var value: Label = _fact_values.get(row)
		if value != null and value.visible == hidden:
			value.visible = not hidden
			_facts.get_child(value.get_index() - 1).visible = not hidden
	_show_credit(selected == 0)
	_fact(&"Parts", Language.count(0, "%s part", "%s parts") % "0" if empty
		else counts[0] if counts.size() > 0 else "")
	var stands: String = counts[1] if counts.size() > 1 and not counts[1].ends_with(" g") else ""
	# The status line's verdict ("stands up") raised to stand alone, kept in
	# English as every control's words are and drawn in the language by its
	# label: the entry is found with the first letter lowered and raised
	# again (Language). Said in the language here instead, the label held
	# German words, a check reading it read no English, and a language chosen
	# while the panel rested (Wake) left the last one's words (reds4).
	_fact(&"Stands", stands.left(1).to_upper() + stands.substr(1))
	_fact(&"Weight", str(said.get("weight", "")))
	# The sizes, worked out by the status line though it shows them no more
	# under the frame (StatusBar.framed), and said here the frame they change
	# (StatusBar.size_said): the model's while that is what it last measured,
	# the selection's under its card while it is theirs. A big selection's,
	# worked out over frames, shows once it is whole.
	if not _hears_size:
		_hears_size = true
		shell.status.size_said.connect(func(_words: String) -> void: show_state())
	var size: Label = shell.status.get("_size") as Label
	var words: String = size.text if size != null else ""
	var theirs: bool = str(said.get("size_after", "")) == "selected"
	if not theirs:
		_fact(&"Size", words)
	# One part's card says its size on its number line (SelectionCard); this
	# row is for several, whose card is their count alone.
	var picked: bool = selected > 1 and theirs and not words.is_empty()
	if _picked.visible != picked:
		_picked.visible = picked
	if picked and _picked_size.text != words:
		_picked_size.text = words
	if not inside.is_empty():
		_fact(&"Parts", inside[0])
		_fact(&"Size", inside[1])
		_fact(&"Weight", inside[2])


## The facts of the sub-assembly being edited, [count, size, weight], and
## its name on the block's head; empty, and "Model" on it, outside one.
## Worked out once a sub-assembly and change of the model, not every look,
## and never in the frame that asks or the one after: a slice a frame from
## then ([method _walk_inside]), each row "…" until then. Walked and measured
## where it was asked, it was 25 to 30 ms of the first click inside a
## sub-assembly of Orthanc or 10030-1 (clickfast, reds17).
func _inside_facts() -> PackedStringArray:
	var tree: Assemblies = shell.assemblies
	var path: String = tree.entered if tree != null else ""
	var head: String = "Model" if path.is_empty() else Assemblies.label(path)
	if _model_head != null and _model_head.text != head:
		_model_head.text = head
		# "Model" in English, drawn in the language; a sub-assembly's name as
		# it is (a "Wing" is no part's wing), its tooltip said in the language
		# here, as a name's control draws nothing in it itself.
		_model_head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT if path.is_empty() \
			else Node.AUTO_TRANSLATE_MODE_DISABLED
		_model_head.tooltip_text = "" if path.is_empty() else tr("Editing %s") % head
	if path.is_empty():
		_inside_for = []
		_inside_walking = []
		return PackedStringArray()
	var key: Array = [path, shell.world.generation()]
	if key == _inside_for:
		return _inside_said
	if key != _inside_walking:
		_inside_walking = key
		_walk_inside(key)
	return PackedStringArray(["…", "…", "…"])


## The parts of the sub-assembly [param key] names walked and measured light
## slices a frame (FramePace.light, as SelectionFacts walks a big selection),
## from the second frame after the one that asked; then said. Left when another
## sub-assembly or model is asked for meanwhile.
func _walk_inside(key: Array) -> void:
	var world: BrickWorld = shell.world
	var path: String = key[0]
	var all: Array = world.bricks()
	var bricks: Array = []
	var tally := ModelSize.Tally.new(shell.library)
	var next: int = 0
	# Not in the frame after the one that asked either, which is a click's
	# own to a person (it outlines the part): from the one after that, as
	# SelectionFacts starts.
	var from_frame: int = Engine.get_process_frames() + 2
	while next < all.size():
		IdleDraw.keep_awake()
		await get_tree().process_frame
		if key != _inside_walking or not is_inside_tree() or shell.world != world \
				or world.generation() != int(key[1]):
			return
		if Engine.get_process_frames() < from_frame:
			continue
		var pace: FramePace = FramePace.light()
		while next < all.size() and not pace.due():
			var until: int = mini(next + 64, all.size())
			var from: int = bricks.size()
			for n: int in range(next, until):
				var brick: BrickWorld.Brick = all[n]
				if is_instance_valid(brick) and not shell.store.scenery.has(brick.id) \
						and Assemblies.within(Assemblies.path_of(brick), path):
					bricks.append(brick)
			tally.add_many(bricks, from, bricks.size())
			next = until
	if key != _inside_walking:
		return
	var size: ModelSize = tally.result()
	_inside_said = PackedStringArray([
		Language.count(bricks.size(), "%s brick", "%s bricks") % PartsBin._comma(bricks.size()),
		size.words(), size.grams_words() if not size.is_empty() else ""])
	_inside_for = key
	_inside_walking = []
	show_state()


## Whose the model is, while [param idle] (nothing selected): its credit row
## for a model from the library or the gallery, "Its LDraw page" or "Its
## page" under the words; no row for the person's own.
func _show_credit(idle: bool) -> void:
	var credit: Dictionary = shell.store.credit if idle and shell.store != null else {}
	var words: String = ModelBar.credit_words(credit)
	var shown: bool = not words.is_empty()
	if _credit.visible != shown:
		_credit.visible = shown
		_facts.get_child(_credit.get_index() - 1).visible = shown
	if not shown:
		return
	var page: String = str(credit.get("page", ""))
	if _credit_words.text == words and _credit_page == page:
		return
	_credit_words.text = words
	_credit_page = page
	_credit_link.visible = not page.is_empty()
	_credit_link.text = "Its LDraw page" if str(credit.get("from", "")) == ModelLibrary.FROM else "Its page"
	_credit_link.tooltip_text = page


func _fact(fact: StringName, words: String) -> void:
	var value: Label = _fact_values.get(str(fact))
	if value != null and value.text != words:
		value.text = words


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _looked_at < 250:
		return
	_looked_at = now
	show_state()
	if not Wake.owed(_looked_at):
		Wake.rest(self)


## Build together's panel lent as the column's Together page, its tab beside
## the Inspector's ([param panel] null: given back, the tabs gone, the
## title again). The panel stays where it is put; only what shows changes.
func lend_together(panel: Control) -> void:
	if panel != null and panel.get_parent() != _together_pad:
		if panel.get_parent() != null:
			panel.get_parent().remove_child(panel)
		_together_pad.add_child(panel)
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_together_lent = panel != null
	(tabs["Together"] as Button).visible = _together_lent
	_show_tabs()
	if not _together_lent and _chosen == "Together":
		choose("Inspector")


## Whether Build together's tab is beside the Inspector's.
func together_lent() -> bool:
	return _together_lent


## The tools' column lent as the Tool page, kept here whether or not a tool
## is open ([param column] null: given back, out of the tree).
func lend_tools(column: Control) -> void:
	if column == null:
		for child: Node in _tool_page.get_children():
			_tool_page.remove_child(child)
		show_tool("")
		return
	if column.get_parent() != _tool_page:
		if column.get_parent() != null:
			column.get_parent().remove_child(column)
		_tool_page.add_child(column)
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## The tool's tab named [param words] ("Simulate", "Motions", "Stress"...),
## its tooltip [param tip], its picture [param picture] (the rail's for it)
## where the row gives way; empty, the tab gone and the Inspector shown. In
## English: the tab says them in the language of the moment.
func show_tool(words: String, tip: String = "", picture: StringName = &"wand") -> void:
	var tab: Button = tabs["Tool"]
	var pair: Control = tab.get_parent() as Control
	_tab_words["Tool"] = words
	_tab_tips["Tool"] = tip
	_tab_pictures["Tool"] = picture
	_dress_tab("Tool")
	if _tool_close != null:
		_tool_close.tooltip_text = tr("Close %s") % tr(words) if not words.is_empty() else ""
	pair.visible = not words.is_empty()
	_show_tabs()
	if words.is_empty() and _chosen == "Tool":
		choose("Inspector")


## The tool's tab's words, empty while no tool is open.
func tool_shown() -> String:
	var tab: Button = tabs["Tool"]
	return str(_tab_words["Tool"]) if (tab.get_parent() as Control).visible else ""


## The tabs in the title's place while another page than the Inspector's is
## there to choose.
func _show_tabs() -> void:
	var tool: bool = (tabs["Tool"].get_parent() as Control).visible
	var any: bool = _together_lent or tool
	_tab_room.visible = any
	_title.visible = not any
	_count.visible = not any
	_fit_tabs_soon()


func _notification(what: int) -> void:
	# Other words (another language) or another size of them (Interface
	# size, the theme): the row fitted again.
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_THEME_CHANGED:
		_fit_tabs_soon()


## The row fitted once what changed it has settled: one fit however many ask.
func _fit_tabs_soon() -> void:
	if _tabs_fit_queued or _tab_room == null:
		return
	_tabs_fit_queued = true
	_fit_tabs.call_deferred()


## The tabs fitted to their room: their words where all of them fit, else
## each in TAB_FOLDS' order but the open one given way to its picture until
## they do. Worked
## out from each tab's widths, never set to measure them, so a fit never
## sorts the row into another (a bar's folds, gdscript-traps).
func _fit_tabs() -> void:
	_tabs_fit_queued = false
	if not is_inside_tree() or not _tab_room.visible or _tab_room.size.x < 1.0:
		return
	var room: float = _tab_room.size.x
	var held: Dictionary = {}
	for page: String in TAB_FOLDS:
		if _tabs_need(held) <= room:
			break
		if _tab_shown(page) and page != _chosen:
			held[page] = true
	_tabs_folded = held
	# Each dressed again whether or not the folds moved: a folded tab's
	# tooltip and name are words of the language of the moment.
	for page: String in tabs:
		_dress_tab(page)
	if _tool_close != null and not str(_tab_words["Tool"]).is_empty():
		_tool_close.tooltip_text = tr("Close %s") % tr(str(_tab_words["Tool"]))


## Whether [param page]'s tab is in the row now.
func _tab_shown(page: String) -> bool:
	var tab: Button = tabs[page]
	return (tab.get_parent() as Control).visible if page == "Tool" else tab.visible


## The row's least width with the tabs in [param held] given way to their
## pictures: each tab's, the tool's ×, and the gaps between them.
func _tabs_need(held: Dictionary) -> float:
	var need: float = 0.0
	var shown: int = 0
	for page: String in tabs:
		if not _tab_shown(page):
			continue
		shown += 1
		var tab: Button = tabs[page]
		need += _tab_wide(tab, held.has(page), str(_tab_words[page]), _tab_picture(page))
		if page == "Tool" and _tool_close != null:
			var pair: Control = tab.get_parent() as Control
			need += _tool_close.get_combined_minimum_size().x + float(pair.get_theme_constant(&"separation"))
	return need + float(maxi(shown - 1, 0) * _tabs_row.get_theme_constant(&"separation"))


## [param tab]'s least width with its [param words] on it, or its picture
## alone ([param folded]), as a Button works its own out (ModelBar._wide_with).
func _tab_wide(tab: Button, folded: bool, words: String, picture: Texture2D) -> float:
	var style: StyleBox = tab.get_theme_stylebox(&"normal")
	var across: float = style.get_minimum_size().x if style != null else 0.0
	if folded:
		var wide: float = float(picture.get_width()) if picture != null else 0.0
		var most: int = tab.get_theme_constant(&"icon_max_width")
		return ceilf(across + (minf(wide, float(most)) if most > 0 else wide))
	return ceilf(across + tab.get_theme_font(&"font").get_string_size(tab.atr(words), HORIZONTAL_ALIGNMENT_LEFT,
		-1, tab.get_theme_font_size(&"font_size")).x)


func _tab_picture(page: String) -> Texture2D:
	var named: StringName = _tab_pictures[page]
	return get_theme_icon(named, &"BwLineIcons") if has_theme_icon(named, &"BwLineIcons") else null


## [param page]'s tab as the fit has it: its words and its tooltip, or its
## picture alone, its name first in its tooltip and as its accessible name.
func _dress_tab(page: String) -> void:
	var tab: Button = tabs[page]
	var words: String = str(_tab_words[page])
	var tip: String = str(_tab_tips[page])
	if _tabs_folded.has(page):
		var picture: Texture2D = _tab_picture(page)
		if tab.icon != picture:
			tab.icon = picture
		if not tab.text.is_empty():
			tab.text = ""
		tab.tooltip_text = tr(words) if tip.is_empty() else "%s\n%s" % [tr(words), tr(tip)]
		tab.accessibility_name = tr(words)
		return
	if tab.icon != null:
		tab.icon = null
	if tab.text != words:
		tab.text = words
	tab.tooltip_text = tip
	tab.accessibility_name = ""


## The page shown: "Inspector", "Together" or "Tool" (each only while lent).
## The count of what is selected gives the tabs its room in the 300-wide
## head: the selection's card says it under them.
func choose(page: String) -> void:
	if page == "Together" and not _together_lent or page == "Tool" and tool_shown().is_empty() \
			or page not in ["Together", "Tool"]:
		page = "Inspector"
	_chosen = page
	_split.visible = page == "Inspector"
	_together_page.visible = page == "Together"
	_tool_page.visible = page == "Tool"
	_count.visible = not _tab_room.visible
	for name_of: String in tabs:
		(tabs[name_of] as Button).set_pressed_no_signal(name_of == page)
	# The open tab keeps its words: the next in TAB_FOLDS gives way instead.
	_fit_tabs_soon()


func chosen() -> String:
	return _chosen


## Every control of the panel by the name a check presses it by.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	for command: String in _buttons:
		out["inspect_" + command] = _buttons[command]
	out["fold_right"] = _fold
	# The old inspector's name for it, which library_flow presses.
	if _credit_link.is_visible_in_tree():
		out["prop_credit_page"] = _credit_link
	if _tab_room.visible:
		for page: String in tabs:
			if (tabs[page] as Button).is_visible_in_tree():
				out["panel_tab_" + page.to_lower()] = tabs[page]
		if _tool_close != null and _tool_close.is_visible_in_tree():
			out["panel_tab_tool_close"] = _tool_close
	if _split.handle().is_visible_in_tree():
		out["split_inspector_model"] = _split.handle()
		out["fold_inspector_model"] = _split.fold_button()
	return out


## The selection over the model's facts (BwSplit): for a check.
func model_split() -> BwSplit:
	return _split
