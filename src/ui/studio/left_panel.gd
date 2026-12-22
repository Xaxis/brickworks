## The studio's left panel (studio2, 12-07; docs/STUDIO_LAYOUT.md): one fixed
## column beside the model, 288 wide (240 to 420 by dragging its edge), with
## three tabs along its top: Parts (the parts browser, PartsDock, with the
## colours at its foot), Model (the model tree, Outliner) and Steps (the
## model's steps, StepsList: a row each with its picture and its parts, a press
## shows the timeline on that step).
## Simple keeps Parts alone (set_simple).
##
## Its pages are the app's own controls lent to it: the parts browser, the
## tree. It lays them out and nothing more; what they do is theirs.
extends PanelContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")
const StepsListScript := preload("res://src/ui/studio/steps_list.gd")

const PAGES: Array[String] = ["Parts", "Model", "Steps"]

## Whose model the Steps page lists (StepsList): set before it enters the tree.
var shell: Shell
## The timeline (StepsBar), or null: its steps while it is up, the step it
## shows lit.
var timeline: Callable
## The parts' pictures (Main's), for the steps' parts.
var thumbnails: PartThumbnails
## A step's row pressed: the timeline shown on [param number] (and a
## callout's step [param inside]).
var show_step: Callable

var tabs: Dictionary = {}
var pages: Dictionary = {}
var _chosen: String = "Parts"
## The Steps page: a row a step, with its picture and its parts (uxfixG).
var steps_list: ScrollContainer
var _simple: bool = false
var _head: Control
var _head_line: Control
## The head's fold (FoldRail.fold_button) and what it does: the frame folds
## the panel to its rail (Main.fold_side).
var fold: Callable
var _fold: Button
var _simple_title: Label

const FoldRailScript := preload("res://src/ui/studio/fold_rail.gd")


func _init() -> void:
	name = "LeftPanel"


func _ready() -> void:
	StudioLook.dress(self, &"FrameLeft")
	mouse_filter = Control.MOUSE_FILTER_STOP
	var column := VBoxContainer.new()
	column.name = "Column"
	column.theme_type_variation = &"FrameColumn"
	add_child(column)
	# Its fold at the head's outer corner (panelfold, FoldRail): every side
	# panel's, the same control in the same place, toward the edge it folds
	# to, and where the folded rail has its unfold (FoldRail.at_edge).
	var top := HBoxContainer.new()
	top.name = "Head"
	top.theme_type_variation = &"FrameRow"
	column.add_child(top)
	_fold = FoldRailScript.fold_button("left", "Hide the left panel ({panel_left})", func() -> void:
		if fold.is_valid():
			fold.call())
	top.add_child(FoldRailScript.at_edge(_fold, true))
	var head := MarginContainer.new()
	head.name = "Tabs"
	head.theme_type_variation = &"PanelHeadPad"
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	_head = head
	var row := HBoxContainer.new()
	row.theme_type_variation = &"PanelTabRow"
	head.add_child(row)
	# Simple's panel has no tabs: its name, beside the same fold.
	_simple_title = Label.new()
	_simple_title.name = "SimpleTitle"
	_simple_title.theme_type_variation = &"PanelTitle"
	# In English, said as drawn: said once here the tabs kept the language
	# the studio started in after another was chosen (polish7: "Teile" in
	# French, unseen while english_left's walk lost the column).
	_simple_title.text = "Parts"
	_simple_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_simple_title.size_flags_vertical = Control.SIZE_FILL
	_simple_title.visible = false
	row.add_child(_simple_title)
	for page: String in PAGES:
		var tab := Button.new()
		tab.name = "panel_tab_" + page.to_lower()
		StudioLook.dress(tab, &"PanelTab")
		tab.text = page
		tab.toggle_mode = true
		# Tab and the arrows reach it, not a screen reader's alone
		# (toolcolumn); a click leaves the keys with the model.
		FocusGuard.by_keyboard(tab)
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab.pressed.connect(choose.bind(page))
		row.add_child(tab)
		tabs[page] = tab
	var line := HSeparator.new()
	line.theme_type_variation = &"FrameLine"
	column.add_child(line)
	_head_line = line
	var body := Control.new()
	body.name = "Pages"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.clip_contents = true
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(body)
	for page: String in PAGES + ["Simple"]:
		var holder := PanelContainer.new()
		holder.name = page + "Page"
		StudioLook.dress(holder, &"FramePage")
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.mouse_filter = Control.MOUSE_FILTER_PASS
		body.add_child(holder)
		pages[page] = holder
	_make_steps_page()
	choose("Parts")


## [param control] as the page [param page] ("Parts", "Model"), filling it.
func lend(page: String, control: Control) -> void:
	var holder: PanelContainer = pages[page]
	if control.get_parent() != null:
		control.get_parent().remove_child(control)
	holder.add_child(control)
	control.size_flags_vertical = Control.SIZE_EXPAND_FILL
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.visible = true


## The page shown: Parts, Model or Steps.
func choose(page: String) -> void:
	if not pages.has(page) or page == "Simple":
		page = "Parts"
	if _simple:
		page = "Simple"
	_chosen = page
	for name_of: String in pages:
		(pages[name_of] as Control).visible = name_of == page
		if tabs.has(name_of):
			(tabs[name_of] as Button).set_pressed_no_signal(name_of == page)
	if page == "Steps" and steps_list != null:
		steps_list.call("open")


func chosen() -> String:
	return _chosen


## Simple's panel: its tray (SimpleLayer's colours, kinds and parts, lent
## as the page "Simple"), no tabs to the tree or the steps.
func set_simple(yes: bool) -> void:
	_simple = yes
	# The head stays for its fold (panelfold): Simple's panel folds as Full's.
	for tab: Button in tabs.values():
		tab.visible = not yes
	_simple_title.visible = yes
	choose("Simple" if yes else "Parts")


## The Steps page (StepsList): a row a step, its picture as the booklet draws
## it and its parts as the parts browser's pictures, a press going there.
func _make_steps_page() -> void:
	if shell == null:
		return
	steps_list = StepsListScript.new()
	steps_list.shell = shell
	steps_list.thumbnails = thumbnails
	steps_list.timeline = timeline
	# Awaited: a row's menu opens once the timeline is on its step.
	steps_list.show_step = func(number: int, inside: int) -> void:
		if show_step.is_valid():
			await show_step.call(number, inside)
	(pages["Steps"] as Control).add_child(steps_list)


## Every control of the panel by the name a check presses it by.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	for page: String in tabs:
		out["panel_tab_" + page.to_lower()] = tabs[page]
	out["fold_left"] = _fold
	if _chosen == "Steps" and steps_list != null:
		out.merge(steps_list.call("rows_by_name"))
	return out
