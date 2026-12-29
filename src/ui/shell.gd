## The frame round the model: the menus along the top, the toolbar under
## them, the properties of the selection beside the model and the status
## bar along the bottom — the way Studio, Mecabricks and LDCad lay out a
## LEGO CAD program.
##
## Every command lives once, here, with its words, its key and whether it
## can be used now; the menus, the toolbar and the keys all run the same
## one, so they cannot come to do different things. The work itself is
## done where it always was (EditVerbs, the builder, the model bar, the
## app), and this only names it and puts it on screen. Kept out of
## main.gd, which everything else also lives in.
class_name Shell
extends Node

## A step edit or a step's look went through [method change_steps] or
## [method change_look], whether or not it changed anything: what shows a
## part's step (SelectionCard's "Step 3 of 21") asks again. A step edit
## moves no part, so nothing rebuilt said so, and the card kept the number
## from before the edit (uxfixM).
signal steps_edited

## The app (main.gd), for the things only it can do: turning the model,
## the timeline, the parts list, the minifigure builder.
var app: Node
var bar: ModelBar
var builder: Builder
var verbs: EditVerbs
var camera: CadCamera
var world: BrickWorld
var library: PartLibrary
var store: ModelStore

## The registry's old row of tools (Toolbar). No layout shows it: the studio's
## frame has a tool bar of its own and a phone its own row. So it is made the
## first time something asks for it (What's this reads its words), out of
## sight under the menus, never at the start: made there, it was 0.3 s of a
## browser's start, and its forty icons drawn at each new density besides
## (buildlazy, 12-08).
var toolbar: Toolbar:
	get:
		if _toolbar == null and _toolbar_column != null:
			_toolbar = Toolbar.new()
			_toolbar.shell = self
			_toolbar.visible = false
			_toolbar_column.add_child(_toolbar)
			_toolbar_column.move_child(_toolbar, bar.get_index() + 1)
		return _toolbar
## The toolbar if it has been made, else null; where it goes when it is.
var _toolbar: Toolbar = null
var _toolbar_column: Control = null
var status: StatusBar
## Where the keys go between the frame's controls (FocusGuard): Main gives it
## the studio frame's zones in the order Tab walks them.
var focus_guard: FocusGuard
var inspector: Inspector
var assemblies: Assemblies
var outliner: Outliner
var banner: AssemblyBanner
## Sections suggested, broken out, exploded and evaluated: src/ui/sections_ui.gd,
## made the first time something asks (Later): null in [member _sections] until then.
var sections: Node:
	get:
		if _sections == null and world != null:
			_make_sections()
		return _sections
var _sections: Node = null
var grid: StudGrid
## Build your first model, in the status line and on the controls it names:
## src/ui/first_build.gd.
var first_build: FirstBuild
## What the person owns, made with the window and fetched as they sign in,
## as it was when My collection's panel was made with the window: Bring in a
## 3D model's box, parts_list and the assistant read what is on hand here,
## and none of them makes the panel to. With the panel made on first use
## and fetching then, the first of them read nothing (leaves3, 2026-11-06).
var collection_store: CollectionStore
## My collection: src/ui/collection_dialog.gd, made the first time it is asked
## for (Later): null in [member _collection] until then.
var collection: Control:
	get:
		if _collection == null and app != null:
			_collection = Later.make(&"CollectionDialog")
			_collection.store = collection_store
			_collection.said.connect(func(text: String) -> void: bar.say(text))
			_collection.attach(app)
			place_dialogs()
		return _collection
var _collection: Control = null


## Undo while My collection is open: its last Built press taken back
## (CollectionDialog.undo_built), "" for the model's own Undo.
func _panel_undo() -> String:
	if _collection == null or not _collection.is_visible_in_tree():
		return ""
	return await _collection.call("undo_built")
## File, Library…: src/ui/library_dialog.gd, made as [member collection] is.
var library_dialog: Control:
	get:
		if _library_dialog == null and app != null:
			_library_dialog = Later.make(&"LibraryDialog")
			_library_dialog.said.connect(func(text: String) -> void: bar.say(text))
			_library_dialog.attach(app)
			place_dialogs()
		return _library_dialog
var _library_dialog: Control = null
## The cut-away and x-ray: src/ui/see_inside.gd.
var see_inside: SeeInside
## View, Stress: src/ui/stress_view.gd.
var stress: StressView
## View, Stud directions: src/ui/stud_map.gd (APP_UX5 seeing2), made the
## first time something asks (Later), as the dialogs below are: by the
## command, or a session's view_board studs. Null in [member _stud_map]
## until then, so the first screen never compiles it.
var stud_map: Node:
	get:
		if _stud_map == null and model_area != null:
			_make_stud_map()
		return _stud_map
var _stud_map: Node = null
## View, Connection points' marks (JointMarks), null till first needed.
var joint_marks: Node3D = null
# The dialogs below are each made the first time something asks for it
# (Later), and null in its _ field until then: their 0.1 MB of code was
# compiled before a first visit's window was drawn (leaves2, 2026-11-05).
## File, Versions…: src/ui/versions_dialog.gd.
var versions: Control:
	get:
		if _versions == null and store != null:
			_make_versions()
		return _versions
var _versions: Control = null
## Compare with a save, from Versions… or File, Compare, Compare with…:
## src/ui/compare_view.gd.
var compare: Control:
	get:
		if _compare == null and model_area != null:
			_make_compare()
		return _compare
var _compare: Control = null
## Edit, Pattern…: copies in a row, a grid, round, or along a hose (Pattern).
var pattern_dialog: Control:
	get:
		if _pattern_dialog == null and builder != null:
			_make_pattern_dialog()
		return _pattern_dialog
var _pattern_dialog: Control = null
## Help, Send feedback… (FeedbackDialog).
var feedback: Control:
	get:
		if _feedback == null and store != null:
			_feedback = Later.make(&"FeedbackDialog")
			_feedback.store = store
			_feedback.world = world
			_feedback.library = library
			add_child(_feedback)
		return _feedback
var _feedback: Control = null
## Find a command (Ctrl+/): src/ui/command_palette.gd.
var palette: Window:
	get:
		if _palette == null and model_area != null:
			_palette = Later.make(&"CommandPalette")
			_palette.shell = self
			add_child(_palette)
		return _palette
var _palette: Window = null
## The model's part of the window, which the palette opens over.
var model_area: Control

## Every command, its places and what runs it (src/core/commands.gd).
var commands := Commands.new()
## name -> Command: [member commands]' own Dictionary, the same one.
var _commands: Dictionary = commands.by_name
## Menu ids are indexes into this.
var _ids: Array[String] = []
var _menus: Array[MenuButton] = []
## Save as's name question (web) while it is up, null otherwise.
var _save_as: NameQuestion
## About (BwDialog: its words and a ×, nothing to answer) while it is up.
var _about: BwDialog
## About's words, beside the mark.
var _about_text: Label
## Its trademark notice, under the credits.
var _about_marks: Label
## About's words, where its credits go as it first shows (_show_about).
var _about_column: VBoxContainer
## Its words, credits and notice, scrolled where the window is short.
var _about_scroll: ScrollContainer
## A licence in full, opened from About, and its words, while it is up.
var _licence: BwDialog
var _licence_text: TextEdit


## A command's record (Commands.Command), by the name the probes know it by.
const Command := Commands.Command


const CTRL := KEY_MASK_CMD_OR_CTRL
const SHIFT := KEY_MASK_SHIFT
const ALT := KEY_MASK_ALT
## A Mac's full screen key, Control-Command-F (handle_key; its menu row shows it there).
const MAC_FULL_SCREEN := KEY_MASK_CTRL | KEY_MASK_META | KEY_F

## Where each command shows is Commands' (src/core/commands.gd), each list
## once. These name its lists for the probes written before they moved.
const MENUS := Commands.MENUS
const APP_MENU := Commands.APP_MENU
const SUBMENUS := Commands.SUBMENUS
const SUBMENU_WORDS := Commands.SUBMENU_WORDS
const WEB_ONLY := Commands.WEB_ONLY
const DESKTOP_ONLY := Commands.DESKTOP_ONLY
const ASSISTANT_COMMANDS := Commands.ASSISTANT_COMMANDS
const EARLY_COMMANDS := Commands.EARLY_COMMANDS
const ON_A_PART := Commands.CONTEXT["part"]
const ON_A_PART_BY_USE := Commands.PART_BY_USE

## Submenu rows are numbered from here, clear of the commands.
const SUBMENU_ID := 10000

## Whether the assistant is in the window: [method set_assistant].
var assistant_shown: bool = true

## The early features this account may use, as the deployment said
## (Account.early).
var early: Array[String] = []


## Everything put on screen: the menus into the bar, the toolbar under it,
## the status bar at the foot of ``column``, the model tree and the
## properties in the left-hand column ``stack``, under the parts bin, and
## the banner for a sub-assembly being edited in ``notices``, the strip
## along the top of the model. Nothing of it is laid over the model.
func build(column: Control, stack: PanelStack, notices: Control, over_model: Control) -> void:
	bar = app.get("_bar")
	builder = DocumentManager.active_doc(app).builder
	verbs = app.get("_verbs")
	if verbs != null:
		verbs.panel_undo = _panel_undo
	camera = app.get("_camera")
	world = DocumentManager.active_doc(app).world
	library = app.get("_library")
	store = DocumentManager.active_doc(app).store
	bar.attend = attend
	# The model's sub-assemblies, read off its bricks: src/assembly/assemblies.gd.
	assemblies = Assemblies.new()
	assemblies.world = world
	assemblies.builder = builder
	assemblies.library = library
	assemblies.scenery = store.scenery
	assemblies.lift = store.lift
	# A copy's words as the Model tab says them, for whichever model is shown.
	assemblies.said_as = func(path: String, alone: bool) -> String:
		return FileModels.copy_said(path, alone, assemblies, store)
	# And every other place a copy is named (Assemblies.label). A method, not a
	# lambda: a lambda kept in a static aborted the engine at quit.
	Assemblies.labelled = _copy_label
	verbs.assemblies = assemblies
	# An edit no copy of its sub-model could take, taken back: why, over
	# whatever the edit's own command says of it.
	assemblies.edit_refused.connect(bar.say_over)
	builder.unit_of = assemblies.unit_of
	builder.copy_group = assemblies.group_for_copy
	# ...and the ghost red where a copy has no room for its twin, why said as
	# it turns so, before the click it would refuse (wingplace).
	builder.copies_room = assemblies.room_in_copies
	# A part whose twin in another copy is locked is not lifted at all.
	builder.copies_lock = assemblies.locked_in_copies
	builder.copies_refused.connect(func(words: String) -> void:
		if bar.status_text() != words:
			bar.say(words))
	# A model put into this one comes in hand as a paste does (intomodel).
	bar.hold_parts = verbs.hold
	# Whatever replaces the model leaves no assembly being edited: a path is
	# a place in the model it was entered in. Heard from the world, which
	# every replacement clears first, not from the bar, which some never tell:
	# Main._open, _open_given, clear_model (a session's clear_model too), a
	# mosaic or a Brick Art picture laid. After those the app still edited
	# inside the last model's sub-assembly, and a part put down went into it.
	world.cleared.connect(func() -> void: assemblies.enter(""))
	see_inside = SeeInside.new()
	see_inside.world = world
	see_inside.builder = builder
	see_inside.assemblies = assemblies
	see_inside.camera = camera
	see_inside.scenery = store.scenery
	see_inside.say = bar.say
	see_inside.store = store
	see_inside.bounds_of_model = func() -> AABB: return app.call("_built_bounds")
	add_child(see_inside)
	stress = StressView.new()
	stress.world = world
	stress.library = library
	stress.scenery = store.scenery
	stress.say = bar.say
	stress.panel = StressPanel.new()
	stress.panel.view = stress
	add_child(stress)
	# loadtest: Stress's Lift reads the lattice, and lifts by the part chosen.
	stress.builder = builder
	builder.selection_changed.connect(stress.chosen)
	# A suggestion of sections is of the model it was made for.
	for replaced: Signal in [bar.started_new, bar.cleared]:
		replaced.connect(func() -> void:
			if _sections != null:
				_sections.sections.dismiss())
	bar.opened.connect(func(_n: int) -> void:
		if _sections != null:
			_sections.sections.dismiss())
	_define()
	commands.gate = can
	_warm_contexts(2.0)
	# Every move of the pointer reaches the menus with a speed (_pointer_moved).
	var window: Window = app.get_tree().root if app != null and app.is_inside_tree() else null
	if window != null and not window.window_input.is_connected(_pointer_moved):
		window.window_input.connect(_pointer_moved)
	# What Open recent lists, counted before it is asked for: after the start,
	# and after each save, removal, rename or putting back.
	if store != null:
		for changed: Signal in [store.saved, store.removed_save, store.put_back_save]:
			changed.connect(func(_name: String) -> void: _warm_recent(0.5))
		store.renamed_save.connect(func(_from: String, _to: String) -> void: _warm_recent(0.5))
		_warm_recent(3.0)

	for n: int in MENUS.size():
		_menus.append(_menu(str(MENUS[n][0]), menu_rows(n)))
	for button: MenuButton in _menus:
		bar.menus.add_child(button)
	_fold_into(bar.more)
	# The same menus in the Mac's own menu bar, a second into the start.
	if OS.has_feature("macos") and NativeMenu.has_feature(NativeMenu.FEATURE_GLOBAL_MENU) \
			and app != null and app.is_inside_tree():
		app.get_tree().create_timer(1.0).timeout.connect(_mac_menus)
	var app_menu: PopupMenu = bar.mark.get_popup()
	_fill(app_menu, app_rows(), {})
	app_menu.id_pressed.connect(_on_id)
	app_menu.about_to_popup.connect(func() -> void: _refresh(app_menu))
	var holds: String = ("About, feedback, finding a command, the website, the docs and your "
		+ "account") + (", and back to brickworks.diy" if OS.has_feature("web") else "")
	bar.mark.tooltip_text = "Brickworks\n" + holds
	bar.mark.accessibility_description = holds

	# Under the menus when something asks for it ([member toolbar]).
	_toolbar_column = column

	status = StatusBar.new()
	status.shell = self
	column.add_child(status)
	# The bar's own status line was along the top; what it says now goes
	# here, where every other program says it.
	bar.use_status(status.message)

	# Under the parts bin, the model tree over the properties: everything
	# for building by hand in one column, as Studio keeps its palettes down
	# the left and Blender stacks its outliner over its properties.
	outliner = Outliner.new()
	outliner.shell = self
	outliner.assemblies = assemblies
	stack.add_section(outliner, "tree_height")

	inspector = Inspector.new()
	inspector.shell = self
	stack.add_section(inspector, "properties_height")

	banner = AssemblyBanner.new()
	banner.assemblies = assemblies
	if bar != null:
		banner.model_name = bar.model_name
	notices.add_child(banner)
	# The cut-away's strip floats over the model's foot, above the key
	# strip and the timeline it keeps clear of.
	over_model.add_child(see_inside.bar)
	see_inside.below.append(app.get("_hint"))
	see_inside.below.append(app.get("_steps"))
	# Inside the model's room, clear of the columns beside it.
	if app.has_method("_model_rect"):
		see_inside.room_of_model = func() -> Rect2: return app.call("_model_rect")
	# View, Stress's legend, count and weakest joints: Main puts it in the
	# column beside the model, with the tools' panels.

	grid = StudGrid.new()
	grid.world = world
	grid.library = library
	grid.scenery = store.scenery
	grid.floor_layer = app.get("_floor")
	app.add_child(grid)

	# The first visit's welcome's first door, and Help, Take the tour: its
	# line in the status line's left, its ring on the control it names,
	# nothing over the model.
	first_build = FirstBuild.new()
	first_build.shell = self
	# The name on the village plot, saved as the profile's (uxaudit13 #3).
	if app.has_method("save_profile_name"):
		first_build.name_saver = Callable(app, "save_profile_name")
	add_child(first_build)

	# What the person owns, fetched as they sign in ([member collection_store]).
	collection_store = CollectionStore.new()
	collection_store.account = app.get("_account")
	collection_store.library = library
	add_child(collection_store)
	collection_store.follow_account()
	collection_store.changed.connect(func() -> void:
		# The assistant prefers what is owned, for a brief that asks it to:
		# told here once it is made, and told as it is made
		# (Main._make_assistant). Never made for it.
		var assistant: Variant = app.get("_assistant_made")
		if assistant != null:
			assistant.set("owned", collection_store.on_hand))
	# What this model needs of it, what they could build ([member
	# collection]); the parts list leads there too. Any of LDraw's models of
	# real sets, or the community's, opened in a tab of its own ([member
	# library_dialog]); File, Open leads there too.
	bar.library_wanted.connect(func() -> void: library_dialog.open())

	# Every text field gives the keys back, and Tab goes into the frame
	# from the model: src/ui/focus_guard.gd.
	var guard := FocusGuard.new()
	guard.interface_top = column
	add_child(guard)
	focus_guard = guard
	# And names for the parts of Godot's own dialogs it leaves unnamed.
	add_child(Access.new())
	# And the window's tree whole, as it is drawn, where the engine tells it
	# otherwise: src/ui/access_tree.gd.
	add_child(AccessTree.new())

	# Save as (web) is a NameQuestion, made as it is asked (_ask_save_as).

	# Versions…, Compare with…, Pattern…, Send feedback… and Find a command
	# are made as they are first asked for ([member versions] and the rest).
	# A save is of the model it was made of.
	for replaced: Signal in [bar.started_new, bar.cleared]:
		replaced.connect(func() -> void:
			if _compare != null:
				_compare.close(false))
	bar.opened.connect(func(_n: int) -> void:
		if _compare != null:
			_compare.close(false))
	# movedparts (APP_UX8 #15): a person's open offers its moved and alias
	# parts in the strip over the model, and asks about a part with no file
	# in the list; both are of the model they were shown for, and go with it.
	moved_offer = MovedOffer.new()
	moved_offer.store = store
	moved_offer.update = _replace_moved
	moved_offer.review = _review_moved
	moved_offer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	notices.add_child(moved_offer)
	store.moved_changed.connect(moved_offer.follow)
	bar.moved_found.connect(_show_moved)
	for replaced: Signal in [bar.started_new, bar.cleared]:
		replaced.connect(func() -> void:
			moved_offer.dismiss()
			if _moved != null:
				_moved.call("close"))
	bar.opened.connect(func(_n: int) -> void:
		moved_offer.dismiss()
		if _moved != null:
			_moved.call("close"))
	model_area = over_model

	# About is a BwDialog made as it is shown (_show_about).

	# The layout as it was left. Which columns show is the window's to
	# say as well as the person's: Main._fit_panels.
	verbs.set_snap(str(ShellPrefs.value("snap")), false)
	verbs.turn_step = float(ShellPrefs.value("turn_step"))
	set_key_strip(bool(ShellPrefs.value("key_strip")))
	grid.visible = bool(ShellPrefs.value("grid"))
	set_process(bool(ShellPrefs.value("joint_marks")))
	inspector.set_open(bool(ShellPrefs.value("inspector_open")))
	outliner.set_open(bool(ShellPrefs.value("outliner_open")))


## A section of a side column, from the View menu or the toolbar: with its
## column folded, the column opens with it open (a narrow window folds the
## other side to make room); else it folds or opens.
func _toggle_section(section: Control) -> void:
	if section == null:
		return
	var dock: SideDock = SideDock.of(section)
	if not dock.is_open():
		section.call("set_open", true)
		dock.set_open(true)
		return
	section.call("set_open", not bool(section.call("is_open")))


## Under the studio's frame of fixed zones on a desktop (studio2).
func _framed() -> bool:
	return app != null and app.get("_frame") != null and app.get("_phone") == null


func _section_shown(section: Control) -> bool:
	return section != null and SideDock.of(section) != null and SideDock.of(section).is_open() \
		and bool(section.call("is_open"))


## The colours under the parts bin, a section of its column (PanelStack).
func _colours() -> Control:
	var bin: PartsBin = app.get("_bin")
	return bin.colours if bin != null else null


## Every section of every column open again, at its first height (View,
## Panels, Reset panel layout); under the studio's frame, whose columns of
## sections are out of sight, every side open again at its first width, the
## left panel on Parts (Main.reset_frame): a reset there put back only those
## hidden sections, and nothing a person could see moved (apphunt3).
func reset_panels() -> void:
	for column: String in ["_stack", "_side"]:
		var stack: PanelStack = app.get(column)
		if stack != null:
			stack.reset()
	if _framed():
		app.call("reset_frame")


## Define one command: its words, key and help, bound to what does it. Its
## places are the registry's (Commands).
func _add(name: String, words: String, accel: int, run: Callable,
		can: Callable = Callable(), tip: String = "") -> Command:
	return commands.add(name, words, accel, run, can, tip)


func _ticked(name: String, ticked: Callable) -> void:
	(_commands[name] as Command).ticked = ticked


func command(name: String) -> Command:
	return _commands.get(name)


## Run a command by name, when it can be. True when it ran, or will in a
## frame: one known to be slow is said on the status bar first (Working).
##
## Handed on as this node's method and the command's name, never as a
## lambda of this script or its Command (whose [member Command.can] is one).
## Working.attend and the coroutine it runs the command in wait on objects of
## their own, which the scene tree does not free: a command still going as
## the app quits (Instructions or Save as… with its Save dialog up, a booklet
## being drawn) keeps what it was handed until the engine tears GDScript down,
## and a lambda of this node's script let go of then writes into memory
## already freed: "corrupted size vs. prev_size in fastbins", exit 250, every
## time (quitabort, 2026-11-06). A bound method holds nothing of GDScript.
func run(name: String) -> bool:
	var found: Command = _commands.get(name)
	if found == null or not can(name):
		return false
	attend(name, _run_now.bind(name))
	return true


## Command [param name], asked again: put off a frame, it may not be any more.
func _run_now(name: String) -> void:
	if can(name):
		await (_commands[name] as Command).run.call()


## What a key the keymap gives runs where no handler answers it
## (Main._key_action): a colour key (ColourKeys), Studio's Shift-V
## ([method cycle_select]), or a command as its menu runs it, and why not
## said when it cannot be: Alt-C with nothing selected says to select a
## part first, where it said nothing.
func run_key(action: String) -> void:
	if action == "report_bug":
		_report_from = "key"
	if action == "together_point":
		_point_from_key = true
	if ColourKeys.owns(action):
		ColourKeys.press(action, self)
	elif action == "select_cycle":
		await cycle_select()
	elif not run(action) and _commands.has(action):
		var why: String = why_not(action)
		if not why.is_empty():
			bar.say(why)


## Studio's Cycle Select Mode (Shift-V under its keys): from the parts
## selected, each press selects the same colour, the same part, the same
## part and colour, and everything joined to them, then the parts it began
## from again. A selection made any other way starts it again from there.
const CYCLE: Array = [["colour", "the same colour"], ["part", "the same part"],
	["alike", "the same part and colour"], ["connected", "everything joined"]]
var _cycle_from: Array = []
var _cycle_left: Dictionary = {}
var _cycle_at: int = -1


func cycle_select() -> void:
	if read_only:
		return
	if builder.selection != _cycle_left or _cycle_from.is_empty():
		_cycle_from = builder.selection.keys()
		_cycle_at = -1
	_cycle_from = _cycle_from.filter(func(id: int) -> bool: return world.get_brick(id) != null)
	if _cycle_from.is_empty():
		bar.say("Select a part first: each press then selects more like it")
		return
	_cycle_at = (_cycle_at + 1) % (CYCLE.size() + 1)
	verbs.select_found(_cycle_from)
	var words: String = "the parts it began from"
	if _cycle_at < CYCLE.size():
		var way: String = CYCLE[_cycle_at][0]
		if way == "connected":
			await verbs.select_connected()
		else:
			verbs.select_by(way)
		words = CYCLE[_cycle_at][1]
	_cycle_left = builder.selection.duplicate()
	bar.say("%s: %s selected" % [words, Counted.of(builder.selection.size(), "part")])


## Do [param work] as command [param name]: said first when it is slow,
## timed, and its words on the bar for as long as it goes on (Working.attend).
## The menus, the toolbar, the keys and the dialogs' buttons all come here.
## [param work] is awaited to its end, so a command awaits the coroutines
## it sets going: one called without await goes on unseen and untimed.
func attend(name: String, work: Callable) -> void:
	var size: int = work_size(name)
	var slow: bool = size >= int(SLOW_FROM.get(name,
		FLOOR_SLOW_FROM if name.begins_with("floor_") else 1 << 30))
	# A step edit is slow the first time, when the model is given the
	# worked-out steps (AuthorSteps.ensure); once it has steps of its own,
	# only on a big model: 22 to 50 ms at a thousand parts, and 1.4 to 2.6 s
	# on the Wizard's Tower's 10,105, taken for quick and never said once it
	# had its own (9d7c5ba3, command_probe).
	if name.begins_with("step_") and world != null and AuthorSteps.any(world, store.scenery):
		slow = size >= STEPPED_SLOW_FROM
	var asks: bool = name in ASKS_WHERE and SaveTo.asks()
	# A browser opens a page a tab only while it still answers the tap that
	# asked: said first, Instructions waited for its busy line to be drawn,
	# and on a slow phone the tap's leave to open the booklet's tab had gone.
	var tab: bool = name in OPENS_A_TAB and OS.has_feature("web")
	var first: bool = _makes_its_feature(name)
	Working.attend(name, doing(name), work, name in IN_THE_PRESS or name in TYPED_AFTER or asks
		or tab, slow or first, size, first)


## The commands that load their feature the first time they run (Later):
## its class, and the app's member that holds it when one does. That first
## run compiles it and builds it, which held Render's frame 400 ms on
## Orthanc unsaid and Simulate's 254 (command_probe, 2026-10-31), and a
## browser compiles several times slower: so it is said first.
const FIRST_USE: Dictionary = {
	"render": [&"RenderDialog", "_render"], "pose": [&"PosePanel", "_pose"],
	"share": [&"SharePanel", "_share_panel"], "simulate": [&"SimulatePanel", "_simulate"],
	"hidden_colours": [&"HiddenColoursPanel", "_hidden_colours"],
	"printed_versions": [&"PrintStudio", "_studio"], "print_part": [&"PrintStudio", "_studio"],
	"sticker": [&"PrintStudio", "_studio"], "sticker_sheet": [&"PrintStudio", "_studio"],
	"part_maker": [&"ElementDialog", "_elements"],
	"parts_list": [&"InventoryPanel", "_inventory"], "minifig": [&"MinifigDialog", "_figures"],
	"settings": [&"ControlsDialog", "_controls"], "keys": [&"ControlsDialog", "_controls"],
	"sound_settings": [&"ControlsDialog", "_controls"], "shop_settings": [&"ControlsDialog", "_controls"],
	"make_cheaper": [&"InventoryPanel", "_inventory"],
	"ask_claude": [&"Assistant", "_assistant"], "brace": [&"Assistant", "_assistant"],
	"panel_assistant": [&"ChatPanel", "_chat"], "connector": [&"ChatPanel", "_chat"],
	"instructions": [&"BookletMaker", ""], "together": [&"TogetherDialog", ""],
	"comments": [&"PinsPanel", ""],
}


## Whether running [param name] now loads or makes its feature (FIRST_USE).
func _makes_its_feature(name: String) -> bool:
	var first: Array = FIRST_USE.get(name, [])
	if first.is_empty():
		return false
	var member: String = first[1]
	return not Later.loaded(first[0]) or (not member.is_empty() and app != null
		and (member + "_made") in app and app.get(member + "_made") == null)


## How much a command has to do: the selection, for one that changes the
## selection; what is in hand, for Paste; otherwise the model. Its costs
## are kept by this (Working.attend): mirroring all of Orthanc is seconds,
## and three of its parts nothing, and the bar must not flash for the three.
func work_size(name: String) -> int:
	if world == null:
		return 0
	if name in ON_THE_SELECTION:
		return builder.selection.size()
	if name == "paste":
		return Carry.clipboard.size()
	return world.brick_count() - store.scenery.size()


## The commands whose work grows with the selection rather than the model.
const ON_THE_SELECTION: Array[String] = ["mirror", "replace", "duplicate", "pattern", "paint",
	"split_parts", "merge_parts",
	"cut_parts", "copy", "delete", "hide", "isolate", "lock", "make_submodel",
	"leave_submodel", "make_unique", "rotate_held", "tip_held"]


## What the bar says while a command works: "Saving…".
func doing(name: String) -> String:
	if DOING.has(name):
		return str(DOING[name])
	# One with no words here: never its name lowered into a template
	# ("Working on about brickworks…", uxaudit4 item 8). Every command
	# known to be slow or to load its feature has its own sentence
	# (test_bar_words).
	return "Working…"


## The commands a browser lets do what they do only inside the press
## itself — open a file dialog, go full screen, open a page — which are
## never put off a frame to say so first. (The clipboard is not among
## them: in a browser the app keeps its own, EditVerbs.copy.)
const IN_THE_PRESS: Array[String] = ["open", "import_ldraw", "import_io", "import_lxf",
	"import_mesh", "mosaic", "brickify", "full_screen", "docs", "website", "beta_hub", "quit", "new_window",
	"import_into"]

## The commands that open a field the person types into straight away:
## run in the press as well, never put off a frame or two to say so first,
## so the keys typed next go to the field (InventoryPanel._fill_finding).
## Said first on a big model, Find was a frame or two away after Ctrl-F,
## and the keys typed meanwhile were the app's own keys (clickfast2).
const TYPED_AFTER: Array[String] = ["select_find"]

## The commands that open a tab of their own in a browser (BookletMaker):
## run at once there, as those above are.
const OPENS_A_TAB: Array[String] = ["instructions"]

## The commands that on the desktop ask where their file goes (SaveTo)
## before any slow work: run at once like those above, never said first,
## so no "Exporting…" bar sits under the dialog while the person chooses.
## The shop lists are counted before they ask, and are said first as ever.
const ASKS_WHERE: Array[String] = ["save_as", "export_ldraw", "export_io", "export_picture",
	"export_all", "instructions",
	# subexport (APP_UX7 #19).
	"export_submodels"]

## Laying a floor again under a big model: its plates cover more ground.
const FLOOR_SLOW_FROM := 3000
## A step edit on a model with steps of its own (attend).
const STEPPED_SLOW_FROM := 2000

## Known to be slow from this much to do ([method work_size]), before they
## have ever been timed here. From src/dev/command_probe.gd on Orthanc
## (9,429 parts), where on the desktop these held one frame for one to four
## seconds (mirror, replace, a first step edit, turning the model, the
## collection, the stability check, a copy in hand) or a fifth of a second
## to one second (painting, the selections, hiding, the lists, Cut): a
## browser drawing in software takes several times longer. What can I
## build? reads the collection against every set, whatever is on the
## baseplate.
const SLOW_FROM: Dictionary = {
	"mirror": 200, "replace": 200, "duplicate": 300, "pattern": 300, "paste": 300,
	"split_parts": 300, "merge_parts": 300,
	"cut_parts": 600,
	"paint": 600, "hide": 3000, "isolate": 3000, "leave_submodel": 2000,
	"make_unique": 2000,
	"step_close": 300, "step_new": 300, "step_prev": 300, "step_next": 300, "step_earlier": 300,
	"step_later": 300, "step_merge": 300, "step_delete": 300, "step_to": 300,
	"turn_left": 300, "turn_right": 300, "collection_build": 0,
	# What do I need? reads the collection and lays its list out whatever the
	# model's size, and the minifigure builder fills its picker every time it
	# opens: on the example car on a loaded machine, 385 ms and 415 ms, and
	# unsaid the first time (command_probe).
	"collection_need": 0, "minifig": 0,
	# Everything connected walks the model from the part: 464 ms on the
	# 536-part station, unsaid on a device that had not timed it before.
	"stability": 300, "select_connected": 300, "select_all": 2000, "select_colour": 2000, "select_part": 2000,
	"select_alike": 2000, "select_inverse": 2000, "parts_list": 2000,
	"reseat": 2000,
	"export_bricklink": 3000, "export_rebrickable": 3000, "pose": 3000,
	"export_pickabrick": 3000, "export_csv": 3000,
	# New first asks whether the model on the baseplate is saved as it is.
	"new": 2000,
	# And the rest command_probe found holding a frame a fifth of a second or
	# more on Orthanc unsaid (2026-10-15, under load): its versions asked
	# whether the model is saved as it is (450 ms), the cut-away along an axis
	# (599), a sub-assembly made or the same sub-model selected of all of it
	# (620, 295), a copy of all of it (289), the controls panel over it (343,
	# and 247 by its keys), Print on a part (228), the tour (212) and its
	# picture (250).
	"versions": 2000, "cut": 3000, "cut_x": 3000, "cut_y": 3000, "cut_z": 3000,
	"cut_box": 3000, "cut_sphere": 3000, "cut_cylinder": 3000, "cut_grow": 3000, "cut_shrink": 3000,
	"make_submodel": 2000, "select_submodel": 2000, "copy": 2000, "settings": 3000,
	"keys": 3000, "print_part": 3000, "tour": 3000, "export_picture": 3000,
}

## What the bar says for the commands that can take a while.
const DOING: Dictionary = {
	"new": "Starting a new model…", "save": "Saving…", "save_as": "Saving…",
	"save_new": "Saving, then starting a new model…",
	"clear": "Clearing the baseplate…",
	"export_ldraw": "Exporting the model…", "export_io": "Exporting the Studio model…",
	"export_picture": "Taking a picture of the model…",
	"export_bricklink": "Exporting the BrickLink wanted list…",
	"export_rebrickable": "Exporting the parts list…",
	"export_pickabrick": "Exporting the Pick a Brick list…",
	"export_csv": "Exporting the parts list…",
	"render": "Opening Render…", "pose": "Opening Motions…",
	"instructions": "Making the instructions…", "share": "Opening Share…",
	"undo": "Undoing…", "redo": "Redoing…", "history": "Going back…",
	"cut_parts": "Cutting…", "copy": "Copying…", "paste": "Pasting…",
	"duplicate": "Duplicating…", "delete": "Deleting…",
	"select_all": "Selecting everything…", "select_none": "Selecting nothing…",
	"select_colour": "Selecting the same colour…", "select_part": "Selecting the same part…",
	"select_alike": "Selecting the same part and colour…",
	"select_find": "Listing the parts…",
	"select_connected": "Selecting everything connected…",
	"select_submodel": "Selecting the sub-model…", "select_inverse": "Selecting the opposite…",
	"hide": "Hiding…", "isolate": "Showing only the selection…", "show_all": "Showing everything…",
	"lock": "Locking…", "unlock": "Unlocking…", "paint": "Painting…",
	"replace": "Replacing…", "mirror": "Mirroring…",
	"split_parts": "Splitting…", "merge_parts": "Merging…",
	"make_submodel": "Making a sub-assembly…", "leave_submodel": "Ungrouping…",
	"make_unique": "Making the copy unique…",
	"timeline": "Opening the timeline…", "parts_list": "Listing the parts…",
	"collection": "Opening My collection…", "collection_need": "Working out what you need…",
	"make_cheaper": "Pricing the parts…", "shop_settings": "Opening Settings › Shops…",
	"minifig": "Opening the minifigure builder…", "versions": "Opening the versions…",
	"cut_x": "Cutting away…", "cut_y": "Cutting away…", "cut_z": "Cutting away…",
	"cut_box": "Cutting away…", "cut_sphere": "Cutting away…", "cut_cylinder": "Cutting away…",
	"cut_grow": "Cutting away…", "cut_shrink": "Cutting away…",
	"settings": "Opening Settings…", "keys": "Opening the keys and controls…",
	"print_part": "Opening Print on a part…", "tour": "Starting the tour…",
	"collection_build": "Working out what you can build…",
	"fit": "Fitting the view…", "fit_model": "Fitting the model…",
	"turn_left": "Turning the model…", "turn_right": "Turning the model…",
	"stability": "Checking stability…", "reseat": "Seating parts on their studs…",
	"simulate": "Reading the mechanism…",
	"cut": "Cutting away…", "xray": "Seeing through…", "grid": "Laying the stud grid…",
	"stress": "Weighing every joint…",
	"step_close": "Making a step…", "step_new": "Making a step…",
	"step_earlier": "Moving the step…",
	"step_later": "Moving the step…", "step_merge": "Merging the steps…",
	"step_delete": "Taking out the step…", "step_to": "Reading the steps…",
	"step_prev": "Moving to the previous step…", "step_next": "Moving to the next step…",
	"pattern": "Making the pattern…", "hidden_colours": "Opening Colour the hidden parts…",
	"printed_versions": "Opening Printed versions…", "sticker": "Opening stickers…",
	"sticker_sheet": "Opening the sticker sheet…",
	"part_maker": "Opening Make a part…", "sound_settings": "Opening Sound and touch…",
	"ask_claude": "Asking Claude…", "brace": "Asking Claude to brace it…",
	"panel_assistant": "Opening the assistant…", "connector": "Opening Connect your AI…",
	"together": "Opening Build together…", "comments": "Opening comments…",
}


## The command a key is the shortcut of, or "": for timing and saying a
## key the way the same command is from a menu.
func command_for_key(key: InputEventKey) -> String:
	if _by_key.is_empty():
		for name: String in _commands:
			var accel: int = (_commands[name] as Command).accel
			if accel != 0 and not _by_key.has(accel):
				_by_key[accel] = name
		# Two keys for one thing.
		_by_key[KEY_BACKSPACE] = "delete"
		if not _by_key.has(CTRL | KEY_Y):
			_by_key[CTRL | KEY_Y] = "redo"
	var accel: int = key.keycode
	if key.ctrl_pressed or key.meta_pressed:
		accel |= CTRL
	if key.shift_pressed:
		accel |= SHIFT
	if key.alt_pressed:
		accel |= ALT
	return str(_by_key.get(accel, ""))


var _by_key: Dictionary = {}


func can(name: String) -> bool:
	var found: Command = _commands.get(name)
	if found == null:
		return false
	if read_only and not name in LOOKING:
		return false
	# A model being laid over frames is not the model yet: the view of it
	# turns, and nothing reads it or changes it until it is all down.
	if store != null and store.laying and not name in WHILE_LAYING:
		return false
	if not assistant_shown and name in ASSISTANT_COMMANDS:
		return false
	if EARLY_COMMANDS.has(name) and not str(EARLY_COMMANDS[name]) in early:
		return false
	return not found.can.is_valid() or bool(found.can.call())


## Why the model may not be changed now, in why_not's words: it is shared
## to look at, or still being laid. "" when it may. The two refusals can()
## and why_not() give first for every command that changes the model,
## asked by the model tree's drag, which is no command (Outliner).
func why_frozen() -> String:
	if read_only:
		return "This model is shared to look at"
	if store != null and store.laying:
		return "The model is still opening"
	return ""


## Why a command cannot be used now, in a few words: "Select a part
## first". "" when it can. Find a command shows it beside a greyed row
## rather than leave the row out.
func why_not(name: String) -> String:
	var found: Command = _commands.get(name)
	if found == null:
		return "No such command"
	if read_only and not name in LOOKING:
		return "This model is shared to look at"
	if store != null and store.laying and not name in WHILE_LAYING:
		return "The model is still opening"
	if not assistant_shown and name in ASSISTANT_COMMANDS:
		return "The assistant is off in Settings"
	if EARLY_COMMANDS.has(name) and not str(EARLY_COMMANDS[name]) in early:
		return "For beta testers only"
	if not found.can.is_valid() or bool(found.can.call()):
		return ""
	# Every command that can be greyed says what would let it run (NEEDS,
	# Commands.faults): Not now, said here once, told nobody anything
	# (uxaudit4 item 8, History). Its keys as the person's keymap has them.
	return Keymap.filled(found.needs) if not found.needs.is_empty() else "Not in this window"


## What a command waits for, where its own test does not say
## (_define gives those that wait on a selection or a model theirs): what
## would let it run, never a Not now (tests/test_commands.py).
const NEEDS: Dictionary = {
	"undo": "Nothing to undo yet", "redo": "Nothing to redo",
	"history": "Nothing to undo or redo yet",
	# Tabs are always on, but for a check that turns them off (DocumentManager).
	"new_tab": "Tabs are off in this window", "next_tab": "Tabs are off in this window",
	"previous_tab": "Tabs are off in this window", "reopen_tab": "Tabs are off in this window",
	"stud_map": "Put a part on the baseplate first",
	# Where, too (uxaudit5 #2): the row above it in this menu keeps one.
	"render_views": "Save a view first with Save this view…",
	# The fold rails are the studio frame's, in a window with side panels.
	"panel_left": "Only in a window with side panels",
	"panel_right": "Only in a window with side panels",
	"focus_model": "Only in a window with side panels",
	"panel_timeline": "Open the timeline first: Build › Timeline",
	"simple_mode": "Open a model of your own first",
	"quit": "Close the browser's tab instead",
	"export_all": "No model saved here yet",
	"show_all": "Nothing is hidden", "unlock": "Nothing is locked",
	"printed_versions": "Select a part that was printed",
	"brace": "Select a part that View › Stress shows weak",
	"swing": "Select a part on a hinge, clip or turntable",
	"enter_assembly": "Select a sub-assembly first", "rename_assembly": "Select a sub-assembly first",
	"leave_assembly": "Go into a sub-assembly first",
	"make_unique": "Select a copy of a sub-assembly",
	"evaluate_section": "Select a section first", "break_out": "Select a section first",
	"put_back": "No section is broken out",
	"xray": "Select a part first", "cut_flip": "Turn on Cut away first",
	"cut_grow": "Cut away by a box, a sphere or a cylinder first",
	"cut_shrink": "Cut away by a box, a sphere or a cylinder first",
	"stress": "Put a part on the baseplate first",
	"split_view": "The window is too small for two views",
	"compare": "Save the model first: each save is kept to compare with",
	"reshape_flex": "Select a hose or chain",
	"floor_part": "Stand the model on a baseplate first",
	"back_to_site": "In a browser only",
	"check_updates": "In the desktop app only: the site updates itself",
	"reinstall": "In the desktop app only", "restart": "Reload the tab instead",
	# subexport (APP_UX7 #19).
	"export_submodels": "Make a sub-model first",
	# pointat (APP_UX8 #17).
	"together_point": "Start or join a session first: Tools › Build together",
	"challenge": "No challenge is open just now",
	"challenge_enter": "No challenge is open just now",
}


## Set for a model shared by link and opened to look at (/app?view=<id>):
## then only the commands in [constant LOOKING] can run, from the menus,
## the toolbar or a key — a command that is not here cannot change the
## model, save it or reach the account, whatever asks for it.
var read_only: bool = false

## What a visitor may do with somebody else's model: look at it from any
## side, step through it, read its booklet and its parts list.
const LOOKING: Array[String] = ["view_default", "view_front", "view_back",
	"view_left", "view_right", "view_top", "view_bottom", "view_iso", "fit",
	"fit_model", "ortho", "full_screen", "timeline", "parts_list", "instructions",
	"docs", "website", "beta_hub", "feedback", "report_bug", "about", "back_to_site", "palette",
	# The desktop viewer a link opens is a window like any: Ctrl+Q closes it
	# (desktopwalk2 L3: it did nothing there).
	"quit"]


## What may be done while a model is being laid (ModelStore.laying): look
## at what is down from another side, and nothing that reads the model.
const WHILE_LAYING: Array[String] = ["view_default", "view_front", "view_back",
	"view_left", "view_right", "view_top", "view_bottom", "view_iso", "fit",
	"ortho", "full_screen", "docs", "website", "beta_hub", "feedback", "report_bug", "about", "back_to_site",
	"palette"]


## -1 for a command that is not a setting; 0 off, 1 on.
func ticked(name: String) -> int:
	var found: Command = _commands.get(name)
	if found == null or not found.ticked.is_valid():
		return -1
	return 1 if bool(found.ticked.call()) else 0


## What a command's key reads as, for a tooltip: "Ctrl+Z". The key the
## person's keymap gives it (Keymap), which is the menus' own until a
## preset or the keys sheet says another.
func key_words(name: String) -> String:
	if not _commands.has(name):
		return ""
	return key_text(Keymap.shown_key(name))


## The keys the engine names by what its source calls them — "QuoteLeft",
## "Comma" — as a person writes them on a key or in a manual.
const WRITTEN: Dictionary = {KEY_QUOTELEFT: "`", KEY_COMMA: ",", KEY_PERIOD: ".",
	KEY_SLASH: "/", KEY_BACKSLASH: "\\", KEY_MINUS: "-", KEY_EQUAL: "=",
	KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_SEMICOLON: ";",
	KEY_APOSTROPHE: "'"}


## A key and its modifiers as a person writes them: "Ctrl+Z", "Shift+Q",
## "`". The menus showed the orthographic key as "QuoteLeft", and turning
## the model as Q when it is Shift-Q (brickworks.diy, 2026-10-12).
static func key_text(accel: int) -> String:
	if accel == 0:
		return ""
	var parts := PackedStringArray()
	if accel & KEY_MASK_CMD_OR_CTRL or accel & KEY_MASK_CTRL:
		parts.append(EditVerbs.held_key())
	if accel & KEY_MASK_ALT:
		parts.append("Alt")
	if accel & KEY_MASK_SHIFT:
		parts.append("Shift")
	var code: int = accel & KEY_CODE_MASK
	parts.append(str(WRITTEN[code]) if WRITTEN.has(code) else OS.get_keycode_string(code))
	return "+".join(parts)


## What a menu is given to show for a key. The menu writes a key with the
## engine's own name for it and has no way to be told other words; for a
## key it misnames, the character it would draw for itself. The menus never
## answer a key (Shell._menu), so this is only ever read, never pressed.
## The step keys, Shift-[ and Shift-], as Inter's ⁅ and ⁆ (menus2): written
## into the row's words they stood beside its name, not in the keys' column.
const SHOWN_AS: Dictionary = {KEY_QUOTELEFT: 0x201B, KEY_COMMA: 0x201A, KEY_SLASH: 0x2215,
	KEY_BRACKETLEFT: 0x2045, KEY_BRACKETRIGHT: 0x2046}


## Keys with no look-alike the menus' font has: none now, and the menu would
## write such a key into the line instead.
const UNDRAWN: Array[int] = []


static func menu_accel(accel: int) -> int:
	var code: int = accel & KEY_CODE_MASK
	if code in UNDRAWN:
		return 0
	if not SHOWN_AS.has(code):
		return accel
	return (accel & ~KEY_CODE_MASK) | int(SHOWN_AS[code])


func _define() -> void:
	var selected: Callable = func() -> bool: return not builder.selection.is_empty()
	var something: Callable = func() -> bool:
		return world.brick_count() > store.scenery.size()
	# File
	_add("new", "New model", CTRL | KEY_N, bar.ask_for_new, Callable(),
		"Start a new model on an empty baseplate")
	# src/parts/tab_session.gd. Ctrl+Shift+N is the browser's own there. In a
	# browser it opens the browser's tab: New tab is the app's own (new_tab).
	var web: bool = OS.has_feature("web")
	_add("new_window", "New browser tab" if web else "New window", 0 if web else CTRL | SHIFT | KEY_N,
		TabSession.open_another, Callable(),
		"Start a new model in a %s of its own" % ("browser tab" if web else "window"))
	_add("open", "Open…", CTRL | KEY_O, bar._on_open, Callable(),
		"Reopen a saved model, an example, or a file from this computer")
	# A link someone sent, pasted: on Linux a brickworks.diy link opens the
	# browser, never this app (uxaudit14 #3). The desktop's alone: a
	# browser's tab opens a link in its own address bar.
	_add("open_link", "Open a link…", 0, func() -> void: app.call("open_link_asked"), Callable(),
		"A model's link from brickworks.diy, or a brickworks:// one, opened in a tab here")
	_add("library", "Library…", 0, func() -> void: library_dialog.open(), Callable(),
		"Any of LDraw's models of real sets, or a model shared in the gallery, opened in a new %s"
		% ("tab" if web else "window"))
	_add("import_ldraw", "LDraw model (.ldr, .mpd)…", 0, bar._import)
	_add("import_io", "BrickLink Studio model (.io)…", 0, bar._import)
	_add("import_lxf", "LEGO® Digital Designer model (.lxf)…", 0, bar._import)
	_add("import_mesh", "3D model to brickify (.obj, .stl, .ply, .3mf, .vox, .fbx, .gltf, .glb)…", 0,
		func() -> void: bar.brickify_wanted.emit(), Callable(),
		"A sculpt, a scan or any 3D model, laid in bricks")
	# A model put into this one whole, as a sub-assembly with its own steps
	# (ModelBar.into_model, APP_UX4 intomodel).
	_add("import_into", "Into this model…", 0, bar.into_model, Callable(),
		"A saved model, an example, a file or one from the library, put in this model as a sub-assembly with its own steps: chosen, then a click where it goes")
	_add("save", "Save", CTRL | KEY_S, bar._on_save, something,
		"Keep this model under its name")
	_add("save_as", "Save as…", CTRL | SHIFT | KEY_S, _ask_save_as, something,
		"Keep a copy of this model under another name")
	# src/ui/versions_dialog.gd, src/parts/model_versions.gd.
	_add("versions", "Versions…", 0, func() -> void: versions.open(), Callable(),
		"The last %d saves of this model, to open one again or compare it with" % ModelVersions.KEPT)
	# src/ui/compare_view.gd, src/parts/model_diff.gd.
	_add("compare", "Compare with…", 0, func() -> void: versions.open(true),
		func() -> bool: return not store.versions().is_empty(),
		"What changed since one of this model's saves: added green, removed red, moved amber")
	# comparesets (APP_UX6 #7): Compare's parts sheet (src/ui/compare_view.gd,
	# src/parts/parts_compare.gd), as Rebrickable's set compare.
	_add("compare_sets", "Compare two sets or models…", 0, func() -> void: compare.open_parts(),
		Callable(), "The parts a set, a saved model or this one shares with another, the parts "
		+ "in only one, and what to buy to build one from the other")
	# setcheck (APP_UX10 #4): Compare's set mode (src/ui/compare_view.gd,
	# src/parts/set_check.gd), the model against the set's own steps.
	_add("compare_set", "Compare with the set…", 0, func() -> void: compare.open_set(),
		something, "Each part taken away, added, swapped, recoloured, moved or in another "
		+ "sub-model, by the set's own steps, and where it is in the model")
	_add("export_ldraw", "LDraw model (.ldr, or .mpd with its sub-models)", 0,
		func() -> void: await bar._on_export(), something)
	# Its steps said, as Export's LDraw row says its sub-models: Import's row
	# is "BrickLink Studio model (.io)…", and Find a command listed the two
	# under one name.
	_add("export_io", "BrickLink Studio model (.io, with its steps)", 0,
		func() -> void: await app.get("_exports").studio_io(true), something)
	# src/ui/exports.gd, src/parts/mesh_export.gd.
	_add("export_3d", "3D model (.glb, .gltf, .obj, .stl, .3mf)…", 0,
		func() -> void: app.get("_exports").ask_model_3d(), something,
		"The model as a 3D file for Blender, AR or a 3D printer")
	_add("export_picture", "Picture of the model (.png)", 0,
		func() -> void: await app.get("_exports").take_picture(true), something)
	# The lists a shop or a spreadsheet takes, in the words the parts list's
	# and What do I need?'s Buy or export use (ShopMenu.WORDS, uxaudit5 #6).
	_add("export_csv", ShopMenu.WORDS["csv"], 0,
		func() -> void: await app.get("_exports").shop_list("csv", {}, true),
		something, ShopMenu.TIPS["csv"])
	_add("export_bricklink", ShopMenu.WORDS["bricklink"], 0,
		func() -> void: await app.get("_exports").shop_list("bricklink", {}, true),
		something)
	_add("export_all", "All my models (.zip)", 0,
		func() -> void: await app.get("_exports").all_models(true),
		func() -> bool: return ModelStore.any_saved(),
		"Every model saved here, as LDraw files in one .zip: a copy of your own")
	_add("export_rebrickable", ShopMenu.WORDS["rebrickable"], 0,
		func() -> void: await app.get("_exports").shop_list("rebrickable", {}, true),
		something)
	# picklist: LEGO's own shop (src/ui/exports.gd, ShopLists.pick_a_brick).
	_add("export_pickabrick", ShopMenu.WORDS["pickabrick"], 0,
		func() -> void: await app.get("_exports").shop_list("pickabrick", {}, true),
		something, "LEGO® element numbers and how many of each, to upload at LEGO® Pick a "
			+ "Brick, 400 to a file; the parts with no number known are named")
	# subexport (APP_UX7 #19): each sub-model as a file of its own, in one
	# .zip (src/ui/exports.gd, src/parts/submodel_file.gd); one from the model
	# tree's menu (src/ui/outliner.gd).
	_add("export_submodels", "Each sub-model as its own file (.zip)", 0,
		func() -> void: await app.get("_exports").each_submodel(true),
		func() -> bool: return something.call() and not assemblies.paths().is_empty(),
		"Every sub-model as an LDraw file of its own, with its own sub-models and steps, in one .zip")
	_add("render", "Render…", 0, func() -> void: app.call("open_render"), something,
		"A photo-real picture or turntable of the model, on a backdrop, in studio light")
	# src/ui/render_queue.gd, loaded the first time it is asked for.
	_add("render_queue", "Render queue…", 0, func() -> void:
		(load("res://src/ui/render_queue.gd") as GDScript).call("of", app).call("open"),
		something, "Pictures lined up with Render's settings and drawn one after another "
			+ "while you go on building")
	# src/ui/pose_panel.gd.
	_add("pose", "Motions…", 0, func() -> void: app.call("open_pose"), something,
		"The model's own movements, Open the doors or Lift the boom: played, recorded by dragging the parts, and rendered")
	_add("instructions", "Print instructions…", CTRL | KEY_P, _instructions, something,
		"Building instructions for this model, step by step, to print or to save as a PDF")
	_add("share", "Share…", 0, func() -> void: app.call("_share_wanted"), something,
		"A link anyone can open to see this model, its steps and its parts list")
	# src/net/together.gd, src/ui/together_dialog.gd.
	_add("together", "Build together…", 0, func() -> void: app.call("open_together"), Callable(),
		"Build this model with someone else, live, each in their own browser or the app")
	# src/assembly/pinned_comments.gd, src/ui/pins_panel.gd.
	_add("comments", "Comments…", 0, func() -> void: app.call("open_pins"), Callable(),
		"Comments pinned to the model's parts, kept with it, and a new one on the part selected")
	# pointat (APP_UX8 #17): a part pointed out to everyone in a Build
	# together session (Together.point_at). Its key is the keymap's (Alt-W,
	# Keymap.PRESET_KEYS); on a part's right-click menu only in a session.
	_add("together_point", "Point it out to the others", 0, _point_out, _in_together,
		"Everyone in your Build together session sees the part under the pointer, or the parts "
		+ "selected, outlined in your colour with your name for 5 seconds; Esc takes it back")
	# The month's challenge (or this week's quick build) from the menus and
	# Find a command, as from the bell's line (ChallengeLine): searched for
	# "challenge", nothing came (uxaudit5). Greyed while none is open.
	var challenge_open: Callable = func() -> bool:
		return app.has_method(&"challenge_about") and not (app.call("challenge_about") as Dictionary).is_empty()
	_add("challenge", "This month's challenge…", 0, func() -> void: app.call("open_challenge"),
		challenge_open, "The challenge open now: its rules ticked on this model as you build, "
		+ "and Publish to enter")
	_add("challenge_enter", "Enter the challenge…", 0, func() -> void: app.call("_share_wanted"),
		func() -> bool: return challenge_open.call() and something.call(),
		"Open Share: Enter there publishes and enters it in one press")
	_add("clear", "Clear the baseplate…", 0, bar._ask_to_clear, something,
		"Empty the baseplate. Asks first: it cannot be undone")
	_add("account", "Account…", 0, func() -> void: bar.account_wanted.emit(),
		Callable(), "Who is signed in, and Sign out")
	# The bell's list by its name. A phone's top bar has no bell, so a save
	# failing or a model renamed elsewhere was said nowhere a phone could read
	# it: Menu holds it there (app_rows), the list opening under Menu
	# (ModelBar.notices_under; polish7). A press, as the bell's own is.
	_add("notices", "Notices", 0, bar.open_notices)
	# What is being typed kept first: the working model written as the app
	# goes has it (ModelBar.end_typing).
	_add("quit", "Quit", CTRL | KEY_Q, func() -> void:
		bar.end_typing()
		app.get_tree().quit(),
		func() -> bool: return not OS.has_feature("web"))
	# The model's tab closed, as its × does (DocTabs.close_wanted): File's
	# last row (LAYOUT.md). Ctrl+W is a browser's own in a tab.
	# A browser keeps Ctrl+W, Ctrl+Tab and Ctrl+Shift+T for its own tabs: in
	# one, Alt with W, Page Down and Page Up, and Alt+Shift+T (docmodel.md 3.4).
	_add("close_tab", "Close tab", ALT | SHIFT | KEY_W if web else CTRL | KEY_W, bar.close_tab,
		Callable(), "Close this model's tab; a model not saved asks first")
	# Documents step 5: the window's tabs (Main.tab_along, reopen_closed).
	var tabs_open: Callable = func() -> bool: return DocumentManager.tabs_on()
	# The strip's + (DocTabs.new_wanted): a new model in a tab of its own, the
	# one shown kept as it is. Ctrl+T on the desktop; a browser keeps Ctrl+T,
	# so Alt+Shift+N there, beside Close tab's Alt+Shift+W.
	_add("new_tab", "New tab", ALT | SHIFT | KEY_N if web else CTRL | KEY_T, bar.new_tab, tabs_open,
		"Start a new model in a tab of its own")
	_add("next_tab", "Next tab", ALT | KEY_PAGEDOWN if web else CTRL | KEY_TAB,
		func() -> void: app.call("tab_along", 1), tabs_open, "Show the model in the tab to the right")
	_add("previous_tab", "Previous tab", ALT | KEY_PAGEUP if web else CTRL | SHIFT | KEY_TAB,
		func() -> void: app.call("tab_along", -1), tabs_open, "Show the model in the tab to the left")
	_add("reopen_tab", "Reopen closed tab", ALT | SHIFT | KEY_T if web else CTRL | SHIFT | KEY_T,
		func() -> void: app.call("reopen_closed"), tabs_open,
		"Open the tab closed last again, as it was when it closed")
	# Edit
	# An open is the oldest step: Undo past every change since brings back
	# the model it took off (ModelStore.reopen).
	_add("undo", "Undo", CTRL | KEY_Z, func() -> void: await verbs.own_undo(),
		func() -> bool: return builder.history_depth() > 0 or store.can_reopen(),
		"Take back the last change")
	_add("redo", "Redo", CTRL | SHIFT | KEY_Z, func() -> void: await verbs.press("redo"),
		func() -> bool: return not builder._redo.is_empty() or store.can_reopen(true), "Put it back")
	# Every change on a line, hanging from the bar's Undo and Redo, to scrub
	# back and forward (HistoryTimeline). Ctrl+Alt+Z, Blender's Undo History
	# key beside Undo's own: no other command, preset or browser keeps it.
	_add("history", "History", CTRL | ALT | KEY_Z, func() -> void: app.call("toggle_history"),
		_has_history, "Every change so far on a line: drag through it and the model goes back and forward")
	# Not "cut": that is the cut-away (K), defined under View, and a second
	# command of one name replaced the first, so Edit, Cut sliced the model
	# open instead of taking the selection off it.
	_add("cut_parts", "Cut", CTRL | KEY_X, func() -> void: verbs.cut(), selected,
		"Take the selection off the model, to paste somewhere else")
	_add("copy", "Copy", CTRL | KEY_C, func() -> void: verbs.copy(), selected,
		"Copy the selection")
	_add("paste", "Paste", CTRL | KEY_V, func() -> void: verbs.paste(), Callable(),
		"Hold a copy of what was copied: click to put it down, {rotate_held|turns it}")
	# Clone, as the tool bar's tool and the drawn inspector (desk.png) say:
	# the act on the selection, as Hide is beside the Hide tool (uxaudit2 D3).
	_add("duplicate", "Clone", CTRL | KEY_D, func() -> void: verbs.duplicate_beside(),
		selected, "Put a copy of the selection down beside it, selected to move on")
	# src/assembly/pattern.gd, src/ui/pattern_dialog.gd.
	_add("pattern", "Pattern…", CTRL | SHIFT | KEY_D, func() -> void:
		if builder.is_carrying():
			verbs.put_away()
		pattern_dialog.open(builder.selection.keys()), selected,
		"Copies of the selection in a row, a grid, round, or along a hose, put down at once")
	_add("delete", "Delete", KEY_DELETE, func() -> void: await verbs.press("delete"),
		selected, "Take the selection off the model")
	_add("select_all", "Select all", CTRL | KEY_A, func() -> void: verbs.select_by("all"),
		something)
	_add("select_none", "Select nothing", 0, func() -> void: verbs.select_by("none"), selected)
	_add("select_colour", "Same colour", 0, func() -> void: verbs.select_by("colour"), selected)
	_add("select_part", "Same part", 0, func() -> void: verbs.select_by("part"), selected)
	_add("select_alike", "Same part and colour", 0, func() -> void: verbs.select_by("alike"),
		selected)
	# The parts list with its find: a part's number, name or colour, and
	# Enter selects every one of them.
	_add("select_find", "Part number or name…", 0, func() -> void: app.call("_find_parts"),
		something, "Find a part in the model by its number, its name or its colour")
	_add("select_connected", "Everything connected", 0,
		func() -> void: await verbs.select_connected(), selected)
	_add("select_submodel", "Same sub-model", 0, func() -> void: verbs.select_by("submodel"),
		selected)
	_add("select_inverse", "The opposite", 0, func() -> void: verbs.select_by("inverse"),
		something)
	_add("hide", "Hide", CTRL | KEY_H, func() -> void: verbs.hide_selection(), selected,
		"Hide the selection, to reach what is behind it")
	_add("isolate", "Show only the selection", SHIFT | KEY_H, func() -> void: verbs.isolate(),
		selected, "Hide everything else, to work on just this")
	_add("show_all", "Show everything", ALT | KEY_H, func() -> void: verbs.show_all(),
		func() -> bool: return not builder.lattice.unseen.is_empty(),
		"Bring back whatever is hidden")
	_add("lock", "Lock the selection", KEY_L, func() -> void: verbs.lock(true), selected,
		"Keep the selection from being picked out, moved, painted or taken off")
	_add("unlock", "Unlock everything", SHIFT | KEY_L, func() -> void: verbs.unlock_all(),
		func() -> bool: return not builder.locked.is_empty())
	# "/" as a command (Main.search_parts), for the radial menu's Search: a key
	# of the keymap alone had no command to be run by.
	_add("search_parts", "Search the parts", 0, func() -> void: app.call("search_parts"),
		Callable(), "Type a part's name or number to find it in the parts")
	# The person's own palettes in the parts browser (palettes, 12-22): under
	# the studio's frame nothing else reached them.
	_add("palettes", "Parts palettes", 0, func() -> void: app.call("palettes", "palettes"), Callable(),
		"Your own palettes: parts in their colours and sub-assemblies, named and kept for every model")
	_add("new_palette", "New parts palette", 0, func() -> void: app.call("palettes", "new_palette"),
		Callable(), "A palette of your own, named: fill it with the part in hand or the parts selected in the model, each in its colour or as one sub-assembly")
	_add("palette_keep", "Keep the selection in a palette", 0,
		func() -> void: app.call("palettes", "palette_keep"), selected,
		"The parts selected, each in its colour, kept in the palette open in the parts, or in a new one")
	# The column opened first, as / opens it for the search: typed into a
	# folded one, the name would go to the model as its keys.
	_add("find_colour", "A colour by name or number", SHIFT | KEY_C, func() -> void:
		app.call("_find_colour"), Callable(),
		"Type a colour's name or number; Enter takes the first")
	_add("paint", "Paint the selection", KEY_C, func() -> void: await verbs.press("paint"),
		selected, "Paint the selection the colour in hand")
	_add("replace", "Replace…", 0, func() -> void: await _replace(), selected,
		"Swap the selection for another part: the parts like it are listed, and a click on one puts it in its place, each in its own colour. With a part in hand, that part")
	# swapfind (APP_UX8 #9): a part, a colour or both found anywhere, inside
	# every sub-model, and replaced in one undo (FindReplaceBar). Ctrl-Shift-H,
	# beside Hide's Ctrl-H: editors' Replace in files, the whole of a project.
	_add("find_replace", "Find and replace…", CTRL | SHIFT | KEY_H,
		func() -> void: app.call("_find_replace"), something,
		"Find a part or a colour anywhere in the model, inside every sub-model too, and replace it")
	# finishpass (APP_UX10 #9): the surface pass for a person (FinishBar):
	# what a set designer would finish shown first, kinds left out by a
	# tick, laid in one undo.
	_add("finish_surfaces", "Finish the surfaces…", 0,
		func() -> void: app.call("_finish_surfaces"), something,
		"Tiles, slopes and rounded edges where a set would finish the model, shown before anything is laid")
	# src/prints/printed_versions.gd: the prints the LEGO Group made of it.
	_add("printed_versions", "Printed versions…", 0, func() -> void:
		var studio: Node = await app.call("_studio_ready")
		if studio != null:
			studio.open_versions(),
		func() -> bool:
			return app != null and PartPrints.offers_versions(library, world, builder.selection),
		"Swap the part for one of the prints or stickered versions the LEGO Group made of it")
	_add("mirror", "Mirror", SHIFT | KEY_M, func() -> void: verbs.mirror(), selected,
		"Make the selection its mirror image, left to right as you see it")
	# src/assembly/split_merge.gd: Studio's Split and Merge, on its keys.
	_add("split_parts", "Split into smaller parts", ALT | KEY_S,
		func() -> void: Later.script(&"SplitMerge").split(verbs), selected,
		"Plates, bricks and tiles into 1×1s, a 1×1 brick into three plates, slopes into 1-wide slopes, on the same studs")
	_add("merge_parts", "Merge into bigger parts", ALT | KEY_M,
		func() -> void: Later.script(&"SplitMerge").merge(verbs), selected,
		"The selected plates, bricks and tiles of a colour into the fewest real parts made in it: three plates high a brick")
	# J, which had no command: on the menu on a part, and found by name.
	# Asked at every selection by its bar: whether there is a joint, its angle
	# worked out only when it swings (Builder.hinge_offered).
	_add("swing", "Swing on its hinge", KEY_J, func() -> void: verbs.swing(EditVerbs.SWING),
		func() -> bool: return builder.hinge_offered(),
		"Swing the selection %d° about the hinge, clip or turntable it hangs from; {swing_back|swings it back}"
		% roundi(EditVerbs.SWING))
	# src/ai/selection_scope.gd: Claude changes these parts and the room round
	# them, and nothing else.
	_add("ask_claude", "Ask Claude about this…", CTRL | SHIFT | KEY_K,
		func() -> void: app.call("ask_about_selection"), selected,
		"Ask Claude to change the selected parts, and only them, or ask about them")
	# On a part View, Stress shows weak: the part and what holds it, asked
	# about with the joint's numbers.
	_add("brace", "Ask Claude to brace this…", 0, _brace,
		func() -> bool: return stress.weakest_of(builder.selection) != 0,
		"Ask Claude to make this joint hold: what it carries, on what, and its margin, asked for you")
	# The author's steps: src/assembly/author_steps.gd. The selection, then
	# the step the timeline is on.
	_add("step_prev", "Move to previous step", SHIFT | KEY_BRACKETLEFT,
		func() -> void: edit_steps("prev"), selected,
		"The selected parts a step earlier in the build steps")
	_add("step_next", "Move to next step", SHIFT | KEY_BRACKETRIGHT,
		func() -> void: edit_steps("next"), selected,
		"The selected parts a step later in the build steps, in a new step from the last")
	# Each step edit in the words Edit steps' buttons say (uxaudit6 #3): one
	# name an act on the timeline, the Steps list's menu and Build › Steps.
	_add("step_new", "New step", SHIFT | KEY_N,
		func() -> void: edit_steps("new"), selected,
		"The selected parts in a step of their own, after the step the timeline is on")
	# Studio's step button: the parts put down since the last step are a
	# step, and the next part starts another. Nothing to select first. With
	# the timeline up, as its New step with nothing selected (end_step).
	_add("step_close", "Next step", KEY_E, func() -> void:
		if not (app.get("_steps") as StepsBar).end_step():
			edit_steps("close"), something,
		"The parts put down since the last step make a step, and the next part starts another")
	var on_a_step: Callable = func() -> bool:
		return (app.get("_steps") as StepsBar).current_step() != null
	_add("step_earlier", "Step earlier", 0, func() -> void: edit_steps("earlier"), on_a_step,
		"The step the timeline is on, before the one ahead of it")
	_add("step_later", "Step later", 0, func() -> void: edit_steps("later"), on_a_step,
		"The step the timeline is on, after the one that follows it")
	_add("step_merge", "Merge with next", 0, func() -> void: edit_steps("merge"),
		on_a_step, "The step the timeline is on and the next made one")
	_add("step_delete", "Delete step", 0, func() -> void: edit_steps("delete"), on_a_step,
		"Take out the step the timeline is on; its parts join the step before")
	# Any step in one go (steps3), as Studio's Move To: the number typed, or
	# the selection dragged onto the timeline's row of steps (StepsBar).
	var timeline: StepsBar = app.get("_steps")
	if timeline != null:
		timeline.shell = self
	_add("step_to", "Move to step…", 0, func() -> void:
		if timeline != null:
			timeline.ask_step_to(), selected,
		"The selected parts into any step, its number typed")
	# stepnames (APP_UX6 #9): the step the timeline is on named, as Studio
	# names a step; said beside its number on the timeline, in Build it and
	# in the booklet, and kept in the file.
	_add("step_name", "Name the step…", 0, func() -> void:
		if timeline != null:
			timeline.ask_step_name(), on_a_step,
		"What the step the timeline is on is called (\"Build the cockpit\"): said beside its number on the timeline, in Build it and in the booklet")
	# How the booklet prints the step the timeline is on (BookletLooks), as
	# Studio's Instruction Maker sets each step's view and page.
	for look: Array in [
			["booklet_turn_left", "Turn the view left", "The model turned 45 degrees for this step's picture, and the steps after it"],
			["booklet_turn_right", "Turn the view right", "The model turned 45 degrees the other way for this step's picture"],
			["booklet_tilt_up", "Look from higher", "This step's picture from 15 degrees higher"],
			["booklet_tilt_down", "Look from lower", "This step's picture from 15 degrees lower"],
			["booklet_this_view", "Use this view for the step", "This step's picture drawn from the angle the window looks from now"],
			["booklet_usual_view", "Usual view", "This step drawn from the booklet's usual angle again"],
			["booklet_zoom_in", "Zoom in", "This step's picture closer in on what it adds"],
			["booklet_zoom_out", "Zoom out", "This step's picture further out"],
			["booklet_bigger", "Bigger on the page", "This step drawn larger, so fewer go on its page"],
			["booklet_smaller", "Smaller on the page", "This step drawn smaller"],
			["booklet_new_page", "Start a new page", "This step at the top of a new page"],
			["booklet_alone", "A page alone", "This step on a page of its own"],
			# Not "Parts list", the model's (Build › Parts list): one name a command.
			["booklet_parts", "Step parts list", "The box of parts this step adds, shown or left off"],
			["booklet_callout", "Callout", "The sub-assembly this step puts on built in a box beside it, or on pages of its own"],
			["booklet_per_page", "Steps a page", "At most this many steps on a page: as they fit, 1, 2 or 4"],
			["booklet_lay_out", "Lay out the page…", "This step's page by hand: drag its picture, parts list, callout and number where they go, and add words and pictures"],
			["booklet_highlight", "Outline new parts", "The parts each step adds outlined in orange in the booklet, or not"]]:
		var op: String = str(look[0]).trim_prefix("booklet_")
		_add(look[0], look[1], 0, func() -> void: edit_look(op), on_a_step, look[2])
	# Studio's booklet extras on the step the timeline is on (booklet3).
	for extra: Array in [
			["booklet_pull", "Pull out the selected parts", "The selected parts of this step (all of them, none selected) drawn pulled out along the way they go in, with an arrow in; again puts them back"],
			["booklet_colours", "Colour guide", "This step's colours listed under its number, or not"],
			["booklet_actual_size", "1:1 guide", "The selected parts of this step drawn at their real size, or no 1:1 guide where the booklet gives one; again as the booklet does it"],
			["booklet_preview", "Sub-model preview", "The sub-assembly this step puts on shown finished on the first of its own pages, or not"]]:
		var extra_op: String = str(extra[0]).trim_prefix("booklet_")
		_add(extra[0], extra[1], 0, func() -> void:
			var at: Instructions.Step = (app.get("_steps") as StepsBar).booklet_step()
			bar.say(change_look("set", at, BookletLooks.extra_fields(world, at, extra_op,
				builder.selection.keys().map(func(id: int) -> String:
					return world.get_brick(id).part_id if world.get_brick(id) != null else "")))),
			on_a_step, extra[2])
	# pagesetup: the booklet's paper, margins, colour and sizes (BookletSheet,
	# src/ui/page_setup_dialog.gd).
	_add("booklet_page_setup", "Page setup…", 0, open_page_setup, Callable(),
		"The booklet's paper (A4, US Letter, A5 or its own), either way up, its margins, a colour or a picture behind every page, its cover, header and footer, the step numbers' and parts boxes' sizes and colours; kept with the model, and as a style by a name for another")
	# src/ui/flex_tool.gd.
	_add("flex", "Cable, hose or chain…", 0, func() -> void: app.call("open_flex"), Callable(),
		"Lay a motor's cable or a wire, a hose, a tube, a string or a chain from one connector to another, along a curve")
	_add("reshape_flex", "Reshape the hose or chain", 0, func() -> void: app.call("reshape_flex"),
		func() -> bool: return bool(app.call("can_reshape_flex")),
		"Drag the selected hose's bend, or put its chain round other sprockets")
	# View
	for view: Array in [["view_default", "Default view", KEY_0, "default"],
			["view_front", "From the front", KEY_1, "front"],
			["view_back", "From the back", KEY_2, "back"],
			["view_left", "From the left", KEY_3, "left"],
			["view_right", "From the right", KEY_4, "right"],
			["view_top", "From above", KEY_5, "top"],
			["view_bottom", "From below", KEY_6, "bottom"],
			["view_iso", "Isometric", KEY_7, "isometric"]]:
		var named: String = view[3]
		var look: Callable = func() -> void: camera.set_view(named)
		# Turned and framed, so it finds the model again (Main.default_view).
		if named == "default":
			look = func() -> void: app.call("default_view")
		_add(view[0], view[1], view[2], look,
			Callable(), "Look at the model %s" % str(view[1]).to_lower())
	_add("fit_model", "Fit the model", SHIFT | KEY_F,
		func() -> void: camera.frame(app.call("_built_bounds")), Callable(),
		"Zoom to show the whole model")
	_add("fit_selection", "Fit the selection", 0,
		func() -> void: camera.frame(app.call("_selection_bounds")), selected)
	# F: the selection if there is one, else everything, as every tool with
	# both has it.
	_add("fit", "Fit", KEY_F, func() -> void:
		camera.frame(app.call("_selection_bounds") if not builder.selection.is_empty()
			else app.call("_built_bounds")), Callable(),
		"Zoom to show the selection, or the whole model")
	_add("ortho", "Orthographic", KEY_QUOTELEFT, func() -> void:
		camera.square_on(not camera.is_square_on()), Callable(),
		"Square on, with no perspective: how a CAD drawing is read")
	_ticked("ortho", camera.is_square_on)
	_add("grid", "Stud grid", 0, func() -> void: set_grid(not grid.visible), Callable(),
		"Lines between the studs of the baseplate, for counting them")
	_ticked("grid", func() -> bool: return grid.visible)
	_define_floor()
	# edges (APP_UX6 #19): View › Edges and studs.
	_define_edges()
	# A picture to build over (src/ui/reference_image.gd).
	_add("reference", "Reference picture…", 0, func() -> void:
		(app.get("_reference") as ReferenceImage).open(), Callable(),
		"A photo, plan or drawing laid on the floor or stood behind the model, to build over")
	_add("cut", "Cut away", KEY_K, func() -> void: see_inside.set_cut(not see_inside.cutting),
		something, "A plane through the model, dragged along X, Y or Z, or a box, a sphere or a cylinder, to see and work inside it")
	_ticked("cut", func() -> bool: return see_inside.cutting)
	for along: int in 3:
		var which: int = along
		_add("cut_" + SeeInside.AXES[along].to_lower(), "A plane along %s" % SeeInside.AXES[along], 0,
			func() -> void: see_inside.cut_along(which), something)
		_ticked("cut_" + SeeInside.AXES[along].to_lower(), func() -> bool:
			return see_inside.cutting and see_inside.axis == which)
	_add("cut_flip", "Cut away the other side", SHIFT | KEY_K, func() -> void: see_inside.flip(),
		func() -> bool: return see_inside.cutting)
	_add("cut_ghosts", "Leave a ghost of what is cut away", 0,
		func() -> void: see_inside.set_ghosts(not see_inside.leaves_ghosts), Callable())
	_ticked("cut_ghosts", func() -> bool: return see_inside.leaves_ghosts)
	# A box, a sphere or a cylinder cut away, as StudWorx cuts (APP_UX4 8):
	# its knobs push and pull its faces a plate at a time.
	_add("cut_box", "A box", 0, func() -> void: see_inside.cut_by(CutShape.BOX), something,
		"Cut away what is inside a box round the selection; drag its knobs to push or pull a face a plate at a time")
	_ticked("cut_box", func() -> bool: return see_inside.shape_on() and see_inside.shape == CutShape.BOX)
	_add("cut_sphere", "A sphere", 0, func() -> void: see_inside.cut_by(CutShape.SPHERE), something,
		"Cut away what is inside a sphere round the selection; drag its knobs to make it bigger or smaller a plate at a time")
	_ticked("cut_sphere", func() -> bool:
		return see_inside.shape_on() and see_inside.shape == CutShape.SPHERE)
	_add("cut_cylinder", "A cylinder", 0, func() -> void: see_inside.cut_by(CutShape.CYLINDER),
		something, "Cut away what is inside an upright cylinder round the selection; drag its knobs to push or pull a face a plate at a time")
	_ticked("cut_cylinder", func() -> bool:
		return see_inside.shape_on() and see_inside.shape == CutShape.CYLINDER)
	_add("cut_grow", "Grow it a plate", 0, func() -> void: see_inside.grow(1),
		func() -> bool: return see_inside.shape_on(), "Every face of the box, sphere or cylinder out a plate")
	_add("cut_shrink", "Shrink it a plate", 0, func() -> void: see_inside.grow(-1),
		func() -> bool: return see_inside.shape_on(), "Every face of the box, sphere or cylinder in a plate")
	_add("xray", "X-ray", KEY_I, func() -> void: see_inside.set_xray(not see_inside.seeing_through),
		func() -> bool: return (see_inside.seeing_through or not builder.selection.is_empty()
			or not assemblies.entered.is_empty()),
		"Everything but the selection, or the sub-assembly being edited, see-through")
	_ticked("xray", func() -> bool: return see_inside.seeing_through)
	_add("stress", "Stress", 0, func() -> void:
		# The two draw with one layer (BrickWorld.set_stress): Stress, asked
		# for while comparing, takes over where the comparison is.
		if _compare != null and _compare.is_open():
			_compare.close(false)
			stress.set_on(true)
			return
		stress.set_on(not stress.on),
		func() -> bool: return stress.on or world.brick_count() > store.scenery.size(),
		"Every part tinted by how near its weakest joint is to letting go: red past its "
		+ "studs' working load, amber within twice it")
	_ticked("stress", func() -> bool: return stress.on)
	# View, Weak joints (buildfeel): the stability view as the model is built,
	# not after: the parts on a joint weak right now tinted a little, after
	# each change. On in Full out of the box, off in Simple (Main.weak_joints_on).
	_add("weak_joints", "Weak joints", 0,
		func() -> void: app.call("set_weak_joints", not bool(app.call("weak_joints_on"))), Callable(),
		"Tint the parts on a joint that is weak right now, warm, as you build: amber within "
		+ "twice the studs' working load, red past it")
	_ticked("weak_joints", func() -> bool: return bool(app.call("weak_joints_on")))
	# View, Stud directions (APP_UX5 seeing2). It and Stress draw with one
	# layer, so turning it on turns Stress off, and Stress on turns it off.
	_add("stud_map", "Stud directions", 0, func() -> void:
		var map: Node = stud_map
		if not map.on and stress.on:
			stress.set_on(false)
		map.set_on(not map.on),
		func() -> bool: return _stud_map_on() or world.brick_count() > store.scenery.size(),
		"Every part coloured by where its studs point: up, down, or to the front, back, left or right")
	_ticked("stud_map", _stud_map_on)
	# View, Connection points (APP_UX9 jointmarks): where the part in hand
	# can connect, marked quietly near it (studmarks).
	_add("joint_marks", "Connection points", 0,
		func() -> void: set_joint_marks(not bool(ShellPrefs.value("joint_marks"))), Callable(),
		"Mark faintly where the part in hand can connect, on the parts near it: a small ring on "
		+ "each stud, hole, pin or axle it fits")
	_ticked("joint_marks", func() -> bool: return bool(ShellPrefs.value("joint_marks")))
	# Shift: Q alone takes the last part back into hand (Tools, Place).
	_add("turn_left", "Turn the model left", SHIFT | KEY_Q,
		func() -> void: app.call("_turn_model", -1), something)
	_add("turn_right", "Turn the model right", SHIFT | KEY_E,
		func() -> void: app.call("_turn_model", 1), something)
	# savedviews (APP_UX5 #8): views kept with the model (src/ui/saved_views.gd),
	# their keys Keymap's.
	_add("save_view", "Save this view…", 0, func() -> void: saved_views().ask(), something,
		"Keep where you are looking from with the model, by a name, to look from again with a key and to render")
	for place: int in SavedViews.KEYED:
		var index: int = place
		var saved: Command = _add(SavedViews.COMMAND + str(place + 1), "Saved view %d" % (place + 1), 0,
			func() -> void: saved_views().go(index),
			func() -> bool: return index < world.saved_views.size(),
			"Look from the model's saved view %d again, as it was saved" % (place + 1))
		saved.needs = "Save a view first" if place == 0 else "Save more views first"
	_add("render_views", "Render each saved view", 0, render_saved_views,
		func() -> bool: return not world.saved_views.is_empty() and bool(something.call()),
		"Queue a picture from each view saved with the model, with Render's settings")
	# panelfold (12-07): every side panel folds to a rail at its edge and back,
	# one pattern (Main.fold_side); Focus the model folds them all, as Figma's
	# Ctrl+\ shows and hides its panels. Under the studio's frame.
	var folds: Callable = func() -> bool: return app.get("_left_rail") != null
	_add("panel_left", "Left panel", CTRL | KEY_BRACKETLEFT, func() -> void: app.call("toggle_side", "left"),
		folds, "The parts, the model tree and the steps beside the model, or folded to a rail at the window's edge")
	_ticked("panel_left", func() -> bool: return bool(app.call("side_open", "left")))
	_add("panel_right", "Right panel", CTRL | KEY_BRACKETRIGHT, func() -> void: app.call("toggle_side", "right"),
		folds, _right_panel_tip())
	_ticked("panel_right", func() -> bool: return bool(app.call("side_open", "right")))
	_add("panel_timeline", "Timeline panel", 0, func() -> void: app.call("toggle_side", "timeline"),
		func() -> bool: return bool(folds.call()) and (app.get("_steps") as StepsBar).is_playing_back(),
		"The timeline under the model, or folded to a bar of the step it is on")
	_ticked("panel_timeline", func() -> bool: return bool(app.call("side_open", "timeline")))
	_add("focus_model", "Focus the model", CTRL | KEY_BACKSLASH, func() -> void: app.call("focus_model"),
		folds, "Every panel folded to its rail, the model in the whole window; again to bring them back")
	_ticked("focus_model", func() -> bool: return bool(folds.call()) and bool(app.call("focused")))
	# The parts browser, as the docs and Claude's tools call it (polish7).
	_add("panel_parts", "Parts browser", 0, func() -> void:
		(app.get("_bin_dock") as SideDock).toggle())
	_ticked("panel_parts", func() -> bool: return (app.get("_bin_dock") as SideDock).is_open())
	_add("panel_assistant", "Assistant", 0, func() -> void:
		(app.get("_chat_dock") as SideDock).toggle())
	_ticked("panel_assistant", func() -> bool:
		return (app.get("_chat_dock") as SideDock).is_open())
	# Under the studio's frame (studio2) the inspector is a zone of its own,
	# shown and hidden whole; the model tree is the left panel's Model tab.
	# "Properties panel", beside Left panel and Timeline panel: Properties is
	# the selection's (show_properties), on the menu on a part.
	_add("panel_properties", "Properties panel", 0, func() -> void:
		if _framed():
			(app.get("_props_dock") as SideDock).toggle()
		else:
			_toggle_section(inspector),
		Callable(),
		"What is selected: its part, colour, where it stands and what it is joined to")
	_ticked("panel_properties", func() -> bool:
		return (app.get("_props_dock") as SideDock).is_open() if _framed() else _section_shown(inspector))
	_add("show_properties", "Properties", 0, func() -> void:
		SideDock.of(inspector).set_open(true)
		inspector.set_open(true)
		inspector.show_place(), selected,
		"What it is, its colour by every name, where it stands and what it is joined to")
	_add("panel_keys", "Key strip", 0, func() -> void: set_key_strip(not key_strip_shown(), true))
	_ticked("panel_keys", key_strip_shown)
	# A straight-on view beside the model (SplitView). F8: LDCad's Space,
	# which swaps its split for one large view, is the app's to slide the
	# view and play the timeline, and F8 is no preset's.
	_add("split_view", "Split", KEY_F8, func() -> void:
		var split: SplitView = app.get("_split")
		split.set_on(not split.is_showing()),
		func() -> bool:
			var split: SplitView = app.get("_split")
			return split != null and (split.is_showing() or split.fits()),
		"A second view beside the model, square on from the front, top, side or back. "
			+ "Short of room, the right-hand column folds to its tab "
			+ "while the second view is on")
	_ticked("split_view", func() -> bool:
		var split: SplitView = app.get("_split")
		return split != null and split.is_showing())
	# Simple | Full's Simple where the header has no room for the switch: More
	# on a phone's Full, "…" on a narrow window's (simple2, simplereview2 A).
	_add("simple_mode", "Simple mode", 0, func() -> void: app.call("use_controls", &"simple"),
		func() -> bool: return str(app.get("_viewing")).is_empty(),
		"Big bricks and fingers: tray, colours, drag to build")
	# View › Theme: the one choice Settings, Look has (ThemeChoice), found by
	# "theme", "light" or "dark" in the command search.
	var theme_tips: PackedStringArray = ["Light or dark as your computer has it",
		"The app in light, whatever your computer says", "The app in dark, whatever your computer says"]
	for index: int in ThemeChoice.CHOICES.size():
		var choice: String = ThemeChoice.CHOICES[index]
		var made: Command = _add("theme_" + choice, ThemeChoice.WORDS[index],
			0, func() -> void: ThemeChoice.choose(choice), Callable(), theme_tips[index])
		made.ticked = func() -> bool: return ThemeChoice.chosen() == choice
		made.radio = true
	_add("full_screen", "Full screen", KEY_F11, _toggle_full_screen)
	_ticked("full_screen", func() -> bool:
		return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN \
			or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	# Build
	_add("timeline", "Timeline", KEY_B, func() -> void: await app.call("_toggle_steps"),
		something, "Play the build from an empty baseplate to the finished model and back")
	_ticked("timeline", func() -> bool:
		return (app.get("_steps") as StepsBar).is_playing_back())
	# The tool bar's Booklet (stepsbar, 12-07): how each step prints, its
	# page tools in a panel beside the model with the timeline. Print
	# instructions… (Ctrl+P) is in it and in File.
	_add("booklet_tools", "Booklet tools", 0, func() -> void: await app.call("toggle_booklet"),
		something, "How each step prints in the booklet: its view, its size and page, its parts list "
			+ "and callout, its page laid out by hand, the page setup and Print instructions…")
	_ticked("booklet_tools", func() -> bool:
		return (app.get("_steps") as StepsBar).booklet_open())
	_add("parts_list", "Parts list", KEY_P, func() -> void: bar.parts_wanted.emit(), something,
		"Every part this model needs, by colour and count")
	_add("collection", "My collection…", 0, func() -> void: collection.open("own"), Callable(),
		"The sets and parts you own: from Rebrickable, BrickLink, or typed in")
	_add("collection_need", "What do I need?", 0, func() -> void: collection.open("need"),
		something, "What this model uses that you do not own, and what could stand in")
	_add("collection_build", "What can I build?", 0, func() -> void: collection.open("build"),
		Callable(), "Models ranked by how much of each you already own")
	# What buying the parts costs (buyparts), by name in Find a command as in
	# Build › My collection: "shops", "prices" and "make it cheaper" found
	# nothing of it, and "shops" put a sticker in hand (uxaudit8 #5).
	_add("make_cheaper", "Make it cheaper…", 0, func() -> void: await app.call("make_cheaper"), something,
		"The lots that cost the most at BrickLink, each with a colour of the same finish or the plain part "
			+ "under a print that costs less: priced with your own BrickLink keys")
	_add("shop_settings", "Shops and prices…", 0, func() -> void:
		(app.get("_controls") as Control).call("open_at", "shops"), Callable(),
		"Settings › Shops: your own BrickLink keys, to see what a model's parts cost, in your currency, new or used")
	var assembly: Callable = func() -> bool:
		return not assemblies.selected_assembly().is_empty()
	_add("make_submodel", "Make a sub-assembly…", CTRL | KEY_G,
		func() -> void: verbs.make_submodel(), selected,
		"Name the selection as a sub-assembly: it moves as one, saves as a sub-model, and its copies follow it")
	_add("leave_submodel", "Ungroup", CTRL | SHIFT | KEY_G,
		func() -> void: verbs.leave_submodel(), selected,
		"Take the selected sub-assembly apart one level")
	_add("enter_assembly", "Edit inside the sub-assembly", KEY_ENTER,
		func() -> void: verbs.enter_assembly(), assembly,
		"Work on its parts one by one; what you put down goes into it (double-click does this too)")
	_add("leave_assembly", "Done editing the sub-assembly", 0,
		func() -> void: verbs.leave_assembly(),
		func() -> bool: return not assemblies.entered.is_empty())
	_add("rename_assembly", "Rename the sub-assembly…", KEY_F2,
		func() -> void: verbs.rename_assembly(), assembly)
	_add("make_unique", "Make this copy unique", 0, func() -> void: verbs.make_unique(),
		func() -> bool:
			var path: String = assemblies.selected_assembly()
			return not path.is_empty() and not assemblies.copies_of(path).is_empty(),
		"Cut this copy loose, so editing it changes no other")
	# Sections (SectionsUi): the model split as a builder builds it.
	_add("suggest_sections", "Suggest sections", 0, func() -> void: await sections.suggest(),
		something, "How a builder would split this into sections, as a set into bags: "
		+ "shown in the model tree to accept, rename, merge or split")
	var targets: Callable = func() -> bool: return not section_target().is_empty()
	_add("evaluate_section", "Evaluate the section…", 0,
		func() -> void: await sections.show_evaluation(), targets,
		"The selected section on its own: parts, weight, whether it holds together and "
		+ "stands, what joins it to the rest, its own steps")
	_add("break_out", "Break out the section", KEY_Y,
		func() -> void: sections.break_out_or_back(),
		func() -> bool: return targets.call() or not world.broken_out.is_empty(),
		"Pull the selected section away from the model to work on it, or put it back "
		+ "exactly where it was ({break_out} again)")
	_add("put_back", "Put every section back", 0, func() -> void: sections.put_back_all(),
		func() -> bool: return not world.broken_out.is_empty(),
		"Every section broken out back exactly where it was")
	_add("explode", "Exploded view", SHIFT | KEY_Y, func() -> void: sections.toggle_explode(),
		something, "Every section drawn apart, and back together ({explode} again)")
	_ticked("explode", func() -> bool: return _sections != null and _sections.is_exploded())
	_add("panel_outliner", "Model tree", 0, func() -> void:
		if _framed():
			(app.get("_bin_dock") as SideDock).set_open(true)
			app.get("_frame").get("left").call("choose", "Model")
		else:
			_toggle_section(outliner),
		Callable(), "The model's sub-assemblies by name, inside one another")
	_ticked("panel_outliner", func() -> bool:
		if _framed():
			return (app.get("_bin_dock") as SideDock).is_open() \
				and str(app.get("_frame").get("left").call("chosen")) == "Model"
		return _section_shown(outliner))
	# The colours under the parts bin fold and size as every section does
	# (PanelStack), and a reset puts every section back. Under the studio's
	# frame the colours are docked at the foot of the left panel's Parts
	# page, and the bin's column with its Colour section is out of sight:
	# Colour showed a tick and its press folded that hidden section, so
	# nothing a person could see changed (apphunt3).
	_add("panel_colour", "Colour", 0, func() -> void:
		if _framed():
			(app.get("_bin_dock") as SideDock).set_open(true)
			app.get("_frame").get("left").call("choose", "Parts")
		else:
			_toggle_section(_colours()),
		Callable(), "The colour in hand: for the part put down next, or to paint what is selected")
	_ticked("panel_colour", func() -> bool:
		if _framed():
			return (app.get("_bin_dock") as SideDock).is_open() \
				and str(app.get("_frame").get("left").call("chosen")) == "Parts"
		return _section_shown(_colours()))
	_add("reset_panels", "Reset panel layout", 0, reset_panels, Callable(),
		"Every panel open again and at its first size: the left panel on Parts, the inspector, "
		+ "the tool panel and the timeline")
	# No "…": it opens its panel and asks nothing first (the "…" rule,
	# docs/STUDIO_LAYOUT.md; uxaudit2 D4). Mosaic's asks for a picture.
	_add("minifig", "Minifigure builder", KEY_M, func() -> void: bar.minifig_wanted.emit(),
		Callable(), "Make a minifigure from real parts and stand it in the model")
	_add("mosaic", "Mosaic from a picture…", 0,
		func() -> void: bar.mosaic_wanted.emit(), Callable(),
		"Turn a picture into a wall of plates")
	_add("brickify", "Brickify a 3D model…", CTRL | KEY_I,
		func() -> void: bar.brickify_wanted.emit(), Callable(),
		"Bring in an OBJ, STL, PLY, 3MF, VOX, FBX or glTF model — a sculpt, a scan, anything — and lay it in bricks at the size you choose")
	# One name with the bin's button and the panel's title, "Make a part":
	# the menu called it "Part maker…", so a person who met it in the bin did
	# not know it again in Make (ux12).
	_add("part_maker", "Make a part…", 0, func() -> void:
		(app.get("_bin") as PartsBin).make_wanted.emit(), Callable(),
		"Make a part of your own from the part in hand")
	# The parts bin's Print… and its sticker sheet's Draw a sticker, in the
	# menus too: every command a session can match is one the menus have.
	_add("print_part", "Print on a part…", 0, func() -> void:
		var studio: Node = await app.call("_studio_ready")
		studio.print_part(builder.held_part), Callable(),
		"Draw a print on the part selected, printed where it stands, or on the part in hand")
	_add("sticker", "Put a sticker on…", 0, func() -> void:
		var studio: Node = await app.call("_studio_ready")
		studio.sticker(), Callable(),
		"Click a face of the model, then draw the sticker that goes on it")
	# The model's sticker sheet (StickerSheetDialog), which only the old
	# bin's Stickers… opened: under the studio's frame that bin is hidden, so
	# a person could put a sticker on and never print the sheet (stickerai).
	# No "…": it opens its panel and asks nothing first.
	_add("sticker_sheet", "Sticker sheet", 0, func() -> void:
		var studio: Node = await app.call("_studio_ready")
		studio.open_sheet(), Callable(),
		"The model's stickers on one sheet: stick one on again, move or peel it off, and save the sheet as a PDF or PNG at true size to print and cut")
	# What R does (EditVerbs' key, the phone's Turn): the part in hand, or the
	# selection where it stands by the turn step. Its menu row turned only the
	# hand, which with a part selected and none held turned nothing seen, so
	# the radial menu's Turn did nothing.
	_add("rotate_held", "Turn the part in hand", KEY_R, func() -> void:
		await verbs.press("rotate")
		app.call("_refresh_preview"))
	_add("tip_held", "Tip the part in hand on its side", KEY_T, func() -> void:
		builder.tip_held(1)
		app.call("_refresh_preview"))
	# Tools, each with what a click does with it: its tooltip on the toolbar,
	# its help in Find a command and the menus.
	for tool: Array in [["select", "Select", KEY_V,
				"Where the app rests. Click a part to select it, drag it to move it (Ctrl-drag copies it), drag anywhere else to turn the view, Ctrl-drag a box round several, Alt-click takes a part into hand"],
			["place", "Place the part in hand", KEY_Q,
				"The last part back in hand: a click puts one down, and the next; a drag turns the view and puts nothing down. Esc or a right click lets go"],
			["move", "Move", 0,
				"Click a part for its arrows and drag one to slide it along that axis; click it again to pick it up — the whole selection, if it is in it — and put it down elsewhere"],
			["rotate", "Rotate", 0,
				"Click a part for its rings and drag one to turn it about that axis, finer further out; click it again to turn it by the turn step, Shift-click back"],
			["hinge", "Hinge", 0, "Click a part on a hinge, clip or turntable to swing it about the joint"],
			["connect", "Connect", KEY_N,
				"A point on the part, then the point it goes on: with a part in hand, click the pin, hole or bar it goes on by, then the one it goes on. With nothing in hand, click a part of the model first"],
			# wallroof: a house drawn, not stacked a brick at a time (HouseTool).
			# Their keys are the app's own preset's, Shift-W and Shift-U (Keymap).
			["wall", "Wall", 0,
				"Drag on the plate to draw a wall, round a corner for an L, Shift-drag for a room; click a wall for a window, low down for a door"],
			["roof", "Roof", 0,
				"Click a room's wall to lay a roof over it, or drag a box over the tops of walls"],
			["clone", "Clone", 0, "Click a part to hold a copy of it, then click where the copy goes"],
			["paint", "Paint", 0, "Click a part to paint it the colour in hand"],
			["hide", "Hide", 0, "Click a part to hide it, to reach what is behind it"],
			["delete", "Delete", 0, "Click a part to take it off"],
			["orbit", "Orbit", KEY_O,
				"A left drag turns the view, wherever it starts. Esc or {mode_select} is back to Select"],
			["pan", "Pan", KEY_H,
				"A left drag slides the view, wherever it starts. Esc or {mode_select} is back to Select"],
			["zoom", "Zoom", KEY_Z,
				"A left drag up or down zooms; a click zooms in, Shift-click out. Esc or {mode_select} is back to Select"]]:
		var which: String = tool[0]
		var made: Command = _add("mode_" + which,
			str(tool[1]) + ("" if which == "place" else " tool"), tool[2],
			(func() -> void: verbs.take_last_part()) if which == "place"
				else (func() -> void: verbs.view_tool(which)) if EditVerbs.VIEW_TOOLS.has(which)
				else func() -> void: verbs.set_mode(which), Callable(), str(tool[3]))
		made.ticked = func() -> bool: return verbs.mode == which
		made.radio = true
	_add("measure", "Measure", KEY_U, func() -> void: verbs.ruler(), Callable(),
		"A ruler: click two points for the distance in studs, plates and millimetres")
	_ticked("measure", func() -> bool: return verbs.measure != null and verbs.measure.active)
	_add("stability", "Check stability", 0, _check_stability, something,
		"Find the joints that would give way, and select the parts on them")
	# src/ui/simulate_panel.gd. Beside Check stability rather than with Pose
	# under Build: both read the model as it is built and change none of it,
	# where every pose a slider sets is a step to undo.
	_add("simulate", "Simulate mechanism…", 0, func() -> void: await app.call("open_simulate"),
		something, "Turn a gear train from a crank or an axle: how fast each part goes, "
			+ "each arm's period, what locks it, and whether it stays standing as it turns")
	# src/ui/hidden_colours_panel.gd: the parts nobody sees, coloured by
	# section, stage or side as big sets are, after a preview.
	_add("hidden_colours", "Colour the hidden parts…", 0,
		func() -> void: await app.call("open_hidden_colours"), something,
		"Give the parts nobody sees in the finished model a colour for each section, stage "
			+ "or side, as big sets do, so you can find your place while building")
	_add("reseat", "Seat parts on their studs", 0, _reseat, something,
		"Find parts a fraction of a stud off their studs, and offer to seat them")
	_add("connector", "Connect your AI…", 0, func() -> void:
		(app.get("_chat_dock") as SideDock).set_open(true)
		var chat: Variant = app.get("_chat")
		if chat is Object and (chat as Object).has_method(&"show_connector"):
			(chat as Object).call(&"show_connector")
		bar.say("Connect your AI is at the foot of the assistant panel"), Callable(),
		"Let your AI app (Claude, ChatGPT, Gemini and others) build here, from your own account with it")
	# Ctrl+, (Cmd+, on a Mac), where every app keeps its settings: the bare
	# comma it was showed in the menu as a lone ",", which read as a slip
	# (the lead, loose410). A Mac's browser keeps Cmd+, for its own.
	_add("settings", "Settings…", 0 if OS.has_feature("web") and EditVerbs.on_mac() else CTRL | KEY_COMMA,
		func() -> void: bar.controls_wanted.emit(),
		Callable(), "Which way the wheel zooms, and what the middle button does")
	# Settings, Sound and touch (FeelAudio): every sound of building on or off
	# at once, as the status line's speaker does, and the page of them.
	_add("sound", "Sound", 0, func() -> void: FeelAudio.set_on(not FeelAudio.on()), Callable(),
		"Hear parts snap on, lift and turn, undo and save: all of it on or off at once")
	_ticked("sound", func() -> bool: return FeelAudio.on())
	_add("sound_settings", "Sound and touch…", 0, func() -> void:
		(app.get("_controls") as Control).call("open_sound"), Callable(),
		"Each sound of building on or off, how loud, and a phone's buzz as parts go on")
	# Help
	_add("keys", "Keys and controls", KEY_F1, func() -> void: (app.get("_controls") as Control).open_keys(),
		Callable(),
		"What every button and key does")
	_add("tour", "Take the tour", 0, func() -> void: first_build.start(), Callable(),
		"Build your first model: a small house, one part at a time, the next step in the status line")
	# src/ui/whats_this.gd (APP_UX4 whatsthis): the next click on any control
	# says what it does instead of doing it, as LeoCAD's, Qt's and Windows'
	# own. Shift+F1 there and here, kept for itself as F1 is (Keymap.FIXED).
	_add("whats_this", "What's This?", SHIFT | KEY_F1, func() -> void: WhatsThis.ask(self),
		Callable(), "Click any button, field or panel next to hear what it does, without doing it")
	# src/net/updater.gd, src/ui/update_dialog.gd: the desktop app's own.
	var desktop: Callable = func() -> bool: return not OS.has_feature("web")
	_add("check_updates", "Check for updates…", 0, func() -> void: app.call("check_updates"),
		desktop, "Whether a newer version of Brickworks is out, and what it changes")
	_add("reinstall", "Reinstall Brickworks…", 0, func() -> void: app.call("ask_reinstall"),
		desktop, "Download this version again and put it in place, to repair a damaged install")
	_add("restart", "Restart Brickworks", 0, func() -> void: app.call("restart_app"), desktop,
		"Quit and start again. The model on the baseplate comes back as it is.")
	# src/ui/command_palette.gd: Figma's key for its Actions. Ctrl+Shift+P
	# too on the desktop (handle_key); a browser keeps that one.
	_add("palette", "Search commands and parts", CTRL | KEY_K, func() -> void: palette.open(), Callable(),
		"Any command by its name or its menu: type a few letters, then Enter")
	# brickworks.diy/docs: every menu, tool and page of the site, written
	# out (docs-site/, tools/docs_site.py). The owner asked for it, 2026-10-29.
	# It opens at the page of the panel in front, where one is (docs_page).
	_add("docs", "Documentation", 0,
		func() -> void: Outside.open_link(DocsPages.SITE + docs_page()), Callable(),
		"How everything in Brickworks works, on brickworks.diy")
	_add("website", "Brickworks website", 0,
		func() -> void: Outside.open_link("https://brickworks.diy"))
	_add("beta_hub", "Beta hub", 0,
		func() -> void: Outside.open_link(DocsPages.SITE + "/beta-hub"), Callable(),
		"For beta testers: what to try, what we know is wrong, and how to tell us")
	_add("feedback", "Send feedback…", 0, _show_feedback, Callable(),
		"Something wrong, an idea or a question, to the people who make Brickworks")
	# bugreport (2026-11-09): a bug, with the window's picture to mark the
	# spot on. Its key is the keymap's (Alt-Shift-R, Keymap.PRESET_KEYS).
	_add("report_bug", "Report a bug…", 0, func() -> void: report_bug(_report_from_now()), Callable(),
		"Tell us what went wrong, with a picture of the window to mark the spot on")
	_add("about", "About Brickworks", 0, _show_about)
	# The web app had no way back to the site but the browser's own Back
	# (brand373). This tab, the site's own address: a preview's on a preview.
	# A model not yet written to the browser's storage holds the page
	# (src/boot/shell.html, beforeunload).
	_add("back_to_site", "Back to brickworks.diy", 0,
		func() -> void: JavaScriptBridge.eval("location.assign('/')", true),
		func() -> bool: return OS.has_feature("web"),
		"Leave the app for the website's home page, in this tab")
	# What a greyed command waits for, said beside it (why_not).
	for found: Command in _commands.values():
		if found.can == selected:
			found.needs = "Select a part first"
		elif found.can == something:
			found.needs = "Put a part on the baseplate first"
		elif found.can == on_a_step:
			found.needs = "Choose a step on the timeline first"
		elif found.name.begins_with("floor_colour_"):
			found.needs = "Stand the model on a baseplate first"
		elif NEEDS.has(found.name):
			found.needs = str(NEEDS[found.name])
		# Else what its add said (a saved view's), or "" for one never greyed.
	# New step's own words, as the timeline's New step says them: the parts
	# for it, and the key that ends a step with none (StepsBar._new_step).
	(_commands["step_new"] as Command).needs = StepsBar.NEW_STEP_WHY


## The right-click menus made so far, by what was clicked (Commands.CONTEXT:
## "part", "group", "step", "empty"), each made the first time it opens and
## again after the menus are ([method _fill_again]).
var _contexts: Dictionary = {}
## The menu on a part, once made: words_shown and the probes read it.
var context: PopupMenu:
	get: return _contexts.get("part")
var _brace_id: int = -1


## Replace…: with a part in hand (the Place tool's), the selection swapped
## for it at once, as Alt+R always has; with none, the parts like the
## selection listed in the bin's Like this, out where it is folded, where a
## click on one swaps it: Studio's Replace offers the parts of a similar size
## the same way, and LDCad's bin swaps the selection for the part chosen.
## It swapped for the last part held instead, a 2 x 4 in a session that had
## held none, under words that said "the part in hand" while the hand was
## empty: a right click, the only way to the part's menu, lets go of what
## is held (fullwalk).
func _replace() -> void:
	if verbs.mode == "place":
		await verbs.replace()
		return
	var bin: PartsBin = app.get("_bin")
	if bin == null or builder.selection.is_empty():
		return
	bin.show_category(PartsBin.LIKE)
	var phone: Node = app.get("_phone")
	if phone != null:
		phone.call("open_parts")
	else:
		app.call("_show_parts_page")
		app.call("_bring_out_bin")
	# Under the studio's frame, and in a phone's Parts sheet, the parts browser
	# stands where the bin was, the bin out of sight: Like this is shown there.
	var finder: Control = app.call("parts_finder")
	if finder != null and finder != bin:
		finder.call("show_place", "Like this")
	bar.say("Choose the part to put in its place: click one in Like this"
		if phone == null else "Choose the part to put in its place: tap one in Like this")


## The right-click menu for [param kind] at a point on the screen: on a part
## for the selection the click left (the part, or the selection it is in),
## on a sub-assembly taken whole ("group"), on a step of the timeline, or on
## empty space round the model. Every row is its command's own, under its own
## words, as Commands.CONTEXT lists it; the rows with a picture show it.
func open_context(at: Vector2, kind: String = "part") -> void:
	if not Commands.CONTEXT.has(kind):
		return
	var menu: PopupMenu = _context_of(kind)
	if kind == "part":
		# Ask Claude to brace this is on the menu only while View, Stress
		# shows the part weak, under Ask Claude about this….
		var bracing: int = item_index(menu, "brace")
		if can("brace") and bracing == -1 and _brace_id != -1:
			menu.add_item((_commands["brace"] as Command).words, _brace_id)
			menu.set_item_tooltip(menu.item_count - 1, (_commands["brace"] as Command).tip)
			menu.set_item_index(menu.item_count - 1, item_index(menu, "ask_claude") + 1)
		elif not can("brace") and bracing != -1:
			menu.remove_item(bracing)
		# pointat: Point it out to the others, only in a session, under Comments….
		_row_while(menu, "together_point", "comments", _in_together())
	_refresh(menu)
	# Painting is with the colour in hand: its swatch on the row, its name in
	# the row's tooltip, the row's words the command's own.
	var paint: int = item_index(menu, "paint")
	if paint != -1:
		var colour: PartLibrary.BrickColor = library.color(builder.held_color)
		menu.set_item_icon(paint, _swatch(colour, 16.0))
		menu.set_item_tooltip(paint, "%s. %s" % [tr("With %s") % tr(colour.name),
			tr((_commands["paint"] as Command).tip)])
	TouchSizing.popup_beside(menu, at, false)


## The right-click menu for [param kind], made from Commands.CONTEXT the
## first time it is wanted: its rows, their keys and their pictures.
func _context_of(kind: String) -> PopupMenu:
	var menu: PopupMenu = _contexts.get(kind)
	if menu != null:
		return menu
	menu = PopupMenu.new()
	menu.name = "context_" + kind
	_fill(menu, Commands.CONTEXT[kind], Commands.RIGHT_CLICK_ICONS)
	menu.id_pressed.connect(_on_id)
	menu.about_to_popup.connect(BwMenu.tint.bind(menu))
	if kind == "part":
		var brace_at: int = item_index(menu, "brace")
		_brace_id = menu.get_item_id(brace_at) if brace_at != -1 else -1
	add_child(menu)
	_contexts[kind] = menu
	return menu


## The right-click menus made ahead, one a frame, once the start has settled:
## the first right click then opens its menu at once, its pictures drawn
## (the part's took 61 ms the first time, 18 without them, cmdregistry).
## Made again after the menus are ([method _fill_again]), the same way.
func _warm_contexts(seconds: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	await tree.create_timer(seconds).timeout
	# Their pictures are the theme's line pictures (BwMenu.set_icon), drawn
	# with the theme: nothing to draw ahead.
	for kind: String in Commands.CONTEXT:
		if not is_inside_tree():
			return
		var started: int = Time.get_ticks_usec()
		_context_of(kind)
		contexts_made_ms = maxf(contexts_made_ms, (Time.get_ticks_usec() - started) / 1000.0)
		await tree.process_frame
	contexts_made = true


## Whether every right-click menu is made ([method _warm_contexts]), and the
## longest any took in its frame, in ms (command_parity_probe holds it to 16).
var contexts_made: bool = false
var contexts_made_ms: float = 0.0


## The command on a menu's row [param index], or "" for a line or a submenu.
func _row_name(popup: PopupMenu, index: int) -> String:
	var id: int = popup.get_item_id(index)
	return _ids[id] if not popup.is_item_separator(index) and id >= 0 and id < _ids.size() else ""


## A square of [param colour] [param tall] units across, for a menu row: its
## face as every colour grid draws it (ColourFace).
func _swatch(colour: PartLibrary.BrickColor, tall: float) -> ImageTexture:
	var pixels: int = maxi(roundi(tall * Icons.density(model_area)), 1)
	var texture := ImageTexture.create_from_image(ColourFace.picture(colour, pixels))
	texture.set_size_override(Vector2i(roundi(tall), roundi(tall)))
	# As it is, never in the menu's tint (BwMenu.tint): tinted, the light
	# theme's ink drew the colour in hand near black.
	ColourFace.marked(texture, colour.shown)
	return texture


## Where a command is in one menu: each menu that lists a command has an
## id of its own for it.
func item_index(popup: PopupMenu, name: String) -> int:
	for index: int in popup.item_count:
		var id: int = popup.get_item_id(index)
		if id >= 0 and id < _ids.size() and _ids[id] == name:
			return index
	return -1


## The menu bar's "…" (ModelBar.more): each menu the row has no room for,
## in its order, as a row opening the same commands, kept in step with the
## menus by [method _fill_again]. Dressed as the menus are.
func _fold_into(more: MenuButton) -> void:
	_dress_menu(more)
	var popup: PopupMenu = more.get_popup()
	_with_submenus.append(popup)
	for n: int in MENUS.size():
		var menu: Array = MENUS[n]
		var sub := PopupMenu.new()
		sub.name = "folded_" + str(menu[0]).to_lower()
		_fill(sub, menu_rows(n))
		sub.id_pressed.connect(_on_id)
		sub.about_to_popup.connect(func() -> void: _refresh(sub))
		sub.visibility_changed.connect(_show_row_point.bind(popup, sub))
		popup.add_child(sub)
		_folded.append(sub)
	popup.id_pressed.connect(_on_id)
	popup.about_to_popup.connect(func() -> void:
		popup.clear(false)
		for n: int in _menus.size():
			if not _menus[n].visible:
				popup.add_submenu_node_item(str(MENUS[n][0]), _folded[n], SUBMENU_ID + n)
		# Simple | Full put away by a row too narrow for it (ModelBar's
		# switch_folded): Simple here, so no menu folded for it.
		if bar.switch_folded:
			if popup.item_count > 0:
				popup.add_separator()
			if not _ids.has("simple_mode"):
				_ids.append("simple_mode")
			popup.add_item(command("simple_mode").words, _ids.find("simple_mode")))
	bar.menus_folded.connect(func() -> void:
		var held: PackedStringArray = []
		for button: MenuButton in _menus:
			if not button.visible:
				held.append(button.atr(button.text))
		more.tooltip_text = ", ".join(held))
	bar.refit()


## Each menu's rows in "…", for the menus it holds (_fold_into).
var _folded: Array[PopupMenu] = []


## A menu on the bar, from its list of commands.
func _menu(title: String, items: Array) -> MenuButton:
	var button := MenuButton.new()
	button.text = title
	_dress_menu(button)
	var popup: PopupMenu = button.get_popup()
	_fill(popup, items)
	popup.id_pressed.connect(_on_id)
	popup.about_to_popup.connect(func() -> void: _refresh(popup))
	return button


## A menu's title on the bar: the theme's MenuBarButton (BwMenu), its words
## muted, no face until pointed at or open; its menu in the one Menu look.
func _dress_menu(button: MenuButton) -> void:
	button.theme_type_variation = &"MenuBarButton"
	button.switch_on_hover = true
	# Tab and the arrows reach it, Return opens it; a click leaves the keys
	# with the model (toolcolumn), as the app's mark beside it.
	FocusGuard.by_keyboard(button)
	# The keys are the app's own (EditVerbs, main), and a menu that also
	# answered them would do everything twice. The menu only shows them.
	button.set_disable_shortcuts(true)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	BwMenu.dress(button.get_popup())


## How long the pointer rests on a submenu's row before the submenu opens.
## The engine's 0.2 s, and the frames on either side of it, read as a menu
## that would not answer (the owner, 2026-11-27: "they take forever to load");
## a tenth of a second less still lets a pointer cross a row on its way to
## another without opening it. Moving on into the submenu over the rows below
## keeps it open: the engine's own path towards it (popup_menu.cpp,
## _close_or_suspend), once every move reaches it with a speed (_pointer_moved).
const SUBMENU_DELAY := 0.08


## A pointer's move as the menus need it: with a speed. The engine's menus
## let a move with no speed go by unread (PopupMenu's mouse motion returns at
## once when its velocity is zero), and the speed a platform gives each move
## is the one measured over the tenth of a second before it
## (Input.get_last_mouse_velocity), which is zero for every move made in the
## first tenth of a second after the pointer stood still. So a hand resting
## on Open recent and then going down to Import within that tenth was never
## seen: Import was not lit and never opened until the pointer was wiggled,
## and the submenu still open was shut late, by the next move, or opened
## from the row the pointer had left (menufix, 2026-11-27). A move here with
## none is given its own: how far it went over the time since the last move.
## The root window hears a move before any menu does (Window._window_input).
func _pointer_moved(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	var now: int = Time.get_ticks_usec()
	var seconds: float = clampf(float(now - _moved_at_usec) / 1000000.0, 1.0 / 240.0, 0.1)
	_moved_at_usec = now
	_pointer_at = motion.position
	if motion.velocity.is_zero_approx() and motion.relative != Vector2.ZERO:
		motion.velocity = motion.relative / seconds
		motion.screen_velocity = motion.velocity
	if not _waking and not _with_submenus.is_empty():
		_waking = true
		_wake_submenus.call_deferred()


var _moved_at_usec: int = 0
## Where the root window last heard the pointer, in its own coordinates (as
## [method Viewport.push_input] takes a move): [method _show_row_point].
var _pointer_at := Vector2(-1.0, -1.0)
## The menus with rows that open submenus (_fill, _fold_into), each looked at
## after a move by [method _wake_submenus], once a frame.
var _with_submenus: Array[PopupMenu] = []
var _waking: bool = false


## A submenu whose row the pointer is on is opened even where the engine
## would leave it shut. The engine opens a row's submenu when a timer, started
## as the pointer comes onto the row, runs out; it starts that timer only for a
## row other than the one it timed last (PopupMenu._mouse_over_update's
## submenu_over), and forgets that row only when the pointer goes onto a row
## with no submenu or its submenu closes. A pointer that came onto Import and
## left the menu by its side before Import opened (the row under the pointer
## is cleared as it leaves, so the move outside is never read), or a menu shut
## in that time, left Import timed for good: back on it, the pointer could rest
## and nothing opened until it went to another row and back (menufix,
## 2026-11-27). After each move, a menu whose row under the pointer has a shut
## submenu, none of its submenus open and its timer not running, has the timer
## started again. When it runs out the engine opens the submenu only if that
## row is the one it timed (_submenu_timeout); on any other row it starts the
## timer itself, so this is never the reason a submenu opens there.
func _wake_submenus() -> void:
	_waking = false
	for popup: PopupMenu in _with_submenus:
		if not is_instance_valid(popup) or not popup.visible:
			continue
		var row: int = popup.get_focused_item()
		if row < 0 or row >= popup.item_count or popup.is_item_disabled(row):
			continue
		var sub: PopupMenu = popup.get_item_submenu_node(row)
		if sub == null or sub.visible or _a_submenu_open(popup):
			continue
		var timer: Timer = submenu_timer(popup)
		if timer != null and timer.is_stopped():
			timer.start(popup.submenu_popup_delay)


## [param sub], a submenu of [param popup], is told where the pointer is on
## its row as it opens. The engine keeps a submenu open while the pointer
## crosses the rows below its row on the way into it only when the pointer
## heads for it from the place it left the row (PopupMenu._close_or_suspend
## measures the way from last_submenu_mouse_position). That place is written
## only by a move on the row with the submenu already open. A hand rests on
## Open recent, the submenu opens, and the hand's first move (a frame's
## worth of moves, gathered into one) is already on Import or below: the
## place is then the one left on the row of some submenu opened before, and
## a pointer going on a slant straight into the submenu was read as going
## away from it, and the submenu shut (the owner: it flashes away; menufix2, 2026-11-27:
## File › Open recent on a slant to its third row shut on live and menufix
## alike). The submenu, open and holding the pointer's moves, hears one now,
## where the pointer is, and keeps that place.
func _show_row_point(popup: PopupMenu, sub: PopupMenu) -> void:
	if not sub.visible:
		return
	_tell_row_point.call_deferred(popup, sub)


func _tell_row_point(popup: PopupMenu, sub: PopupMenu) -> void:
	# Opened by keys (its first row lit), or not from its row: nothing to keep.
	if not is_instance_valid(sub) or not sub.visible or sub.get_focused_item() >= 0 or _pointer_at.x < 0.0:
		return
	var row: int = popup.get_focused_item()
	if row < 0 or row >= popup.item_count or popup.get_item_submenu_node(row) != sub:
		return
	var tree := sub.get_tree()
	if tree == null:
		return
	var here := InputEventMouseMotion.new()
	here.position = _pointer_at
	here.global_position = _pointer_at
	# The engine reads only a move that went somewhere, with a speed.
	here.relative = Vector2(0.0, 0.001)
	here.screen_relative = here.relative
	here.velocity = Vector2(0.0, 0.01)
	here.screen_velocity = here.velocity
	tree.root.push_input(here)


static func _a_submenu_open(popup: PopupMenu) -> bool:
	for row: int in popup.item_count:
		var sub: PopupMenu = popup.get_item_submenu_node(row)
		if sub != null and sub.visible:
			return true
	return false


## The engine's timer that opens a menu's submenus: one of the menu's own
## children (PopupMenu adds two timers; this one waits the menu's
## submenu_popup_delay, the other close_suspended_timer's half second).
static func submenu_timer(popup: PopupMenu) -> Timer:
	for child: Node in popup.get_children(true):
		var timer := child as Timer
		if timer != null and timer.is_one_shot() and is_equal_approx(timer.wait_time, popup.submenu_popup_delay):
			return timer
	return null


## [param popup]'s rows from [param items] (Commands' layout), a picture on
## each row [param icons] names (Commands.MENU_ICONS, RIGHT_CLICK_ICONS).
func _fill(popup: PopupMenu, items: Array, icons: Dictionary = Commands.MENU_ICONS) -> void:
	# The one Menu look (BwMenu): no menu sets a look of its own.
	BwMenu.dress(popup)
	for item: String in _shown(items):
		if item.begins_with("-"):
			# "-Select": a line with words over the rows after it.
			popup.add_separator(item.substr(1))
		elif item.begins_with(">"):
			var sub := PopupMenu.new()
			var kind: String = item.substr(1)
			sub.name = kind
			BwMenu.dress(sub)
			# An id no command has, so the row is never taken for one.
			popup.add_submenu_node_item(SUBMENU_WORDS[kind], sub, SUBMENU_ID + popup.item_count)
			if icons.has(item):
				BwMenu.set_icon(popup, popup.item_count - 1, str(icons[item]))
			sub.visibility_changed.connect(_show_row_point.bind(popup, sub))
			if not _with_submenus.has(popup):
				_with_submenus.append(popup)
			if SUBMENUS.has(kind):
				_fill(sub, SUBMENUS[kind])
				sub.id_pressed.connect(_on_id)
				sub.about_to_popup.connect(func() -> void: _refresh(sub))
			elif kind == "recent":
				sub.about_to_popup.connect(func() -> void: _fill_recent(sub))
				sub.id_pressed.connect(func(id: int) -> void: _open_recent(sub, id))
			elif kind == "history":
				sub.about_to_popup.connect(func() -> void: _fill_history(sub))
				sub.id_pressed.connect(func(id: int) -> void:
					attend("history", verbs.go_back.bind(id + 1)))
		else:
			var found: Command = _commands.get(item)
			if found == null:
				push_error("no command %s" % item)
				continue
			# One id a command, in every menu it is in, for good: menus made
			# again (set_assistant) keep the ids those made once hold.
			var id: int = _ids.find(item)
			if id < 0:
				id = _ids.size()
				_ids.append(item)
			if found.radio:
				popup.add_radio_check_item(found.words, id)
			elif found.ticked.is_valid():
				popup.add_check_item(found.words, id)
			else:
				popup.add_item(found.words, id)
			_show_key(popup, popup.get_item_index(id), found)
			if not found.tip.is_empty():
				popup.set_item_tooltip(popup.get_item_index(id), found.tip)
			# A picture on the main command of its group alone (menu.png).
			if icons.has(item):
				BwMenu.set_icon(popup, popup.get_item_index(id), str(icons[item]))


## A menu's rows as the window shows them: without the assistant's while
## it is off, and without the line that set them apart from the rest.
func _shown(items: Array) -> Array:
	var out: Array = []
	for item: String in items:
		if not assistant_shown and item in ASSISTANT_COMMANDS:
			continue
		if item in WEB_ONLY and not OS.has_feature("web"):
			continue
		if item in DESKTOP_ONLY and OS.has_feature("web"):
			continue
		if EARLY_COMMANDS.has(item) and not str(EARLY_COMMANDS[item]) in early:
			continue
		if item.begins_with("-") and (out.is_empty() or str(out.back()).begins_with("-")):
			continue
		out.append(item)
	while not out.is_empty() and str(out.back()).begins_with("-"):
		out.pop_back()
	return out


## The app's menu's rows as this window shows them: with the phone's
## controls (PhoneShell) Settings… too, after Send feedback…, as a Mac's app
## menu has it after About. A phone has no menu bar, and in Simple no More,
## so its Menu is the one way to the rest, and Interface size, Language and
## the rest were out of reach while building in Simple (phonewalk,
## 2026-12-04). The desktop's is Tools › Settings…, its one home there.
func app_rows() -> Array:
	if app == null or app.get("_phone") == null:
		return APP_MENU
	var out: Array = APP_MENU.duplicate()
	out.insert(out.find("feedback") + 1, "settings")
	# Save first (the lead, 12-06): a phone's bar has no tab with the unsaved
	# dot that is the desk's Save, and More's Save was two taps down. Then
	# the bell's list, which its bar has no bell for (polish7).
	out.insert(0, "-")
	out.insert(0, "notices")
	out.insert(0, "save")
	return out


## The menu bar's menu called [param title] ("Help"), or null before it is made.
func menu_popup(title: String) -> PopupMenu:
	for n: int in mini(_menus.size(), MENUS.size()):
		if str(MENUS[n][0]) == title:
			return _menus[n].get_popup()
	return null


## Menu [param n]'s rows: Commands.MENUS'. Help holds the app's own menu's
## rows itself (menus2): every command is in one of the six.
func menu_rows(n: int) -> Array:
	return MENUS[n][1]


## The Mac's menu bar, at the top of the screen where a Mac keeps an app's
## menus: File, Edit, View, Build and Tools before the system's Window, and
## Help's rows in the system's Help (beside its search). Each row's key is
## shown with Cmd. Godot's MenuBar binds these menus to it
## (prefer_global_menu): a row chosen there runs as the window's does
## (_on_id), greyed and ticked as it opens (_refresh, on about_to_popup),
## and a key that a row shows goes on to the window as a key press, the app's
## own, so nothing runs twice. Quit and About are the app menu's own
## (Brickworks > Quit Brickworks, About Brickworks: Main, WM_ABOUT). The
## window keeps its own menus as well.
var _mac_popups: Array[PopupMenu] = []
const _MAC_APP_MENU_ROWS: Array[String] = ["quit", "about"]


func _mac_menus() -> void:
	if not _mac_popups.is_empty() or app == null or not app.is_inside_tree():
		return
	var menu_bar := MenuBar.new()
	menu_bar.name = "MacMenuBar"
	menu_bar.prefer_global_menu = true
	menu_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The keys are the app's own (Main's unhandled keys, the Keymap, a
	# viewer's few), as the window's menus leave them (_dress_menu): a bar
	# that also matched them would take Cmd+S before Main saw it.
	menu_bar.set_disable_shortcuts(true)
	for n: int in MENUS.size():
		var popup := PopupMenu.new()
		popup.title = tr(str(MENUS[n][0]))
		if str(MENUS[n][0]) == "Help":
			popup.system_menu_id = NativeMenu.HELP_MENU_ID
		_fill(popup, _mac_rows(n))
		popup.id_pressed.connect(_on_id)
		popup.about_to_popup.connect(_refresh.bind(popup))
		menu_bar.add_child(popup)
		_mac_popups.append(popup)
	app.add_child(menu_bar)
	_say_mac_menus.call_deferred()


## The window's log says what the Mac's menu bar holds, read back from the
## system's menus: "the Mac's menu bar: File 21 (Save Command+S), Edit 14,
## ..., Window 6, Help 9" (release.yml looks for it).
func _say_mac_menus() -> void:
	var top: RID = NativeMenu.get_system_menu(NativeMenu.MAIN_MENU_ID)
	var said: PackedStringArray = []
	for at: int in NativeMenu.get_item_count(top):
		var menu: RID = NativeMenu.get_item_submenu(top, at)
		var words: String = NativeMenu.get_item_text(top, at)
		if not menu.is_valid() or words.is_empty():
			continue
		var line: String = "%s %d" % [words, NativeMenu.get_item_count(menu)]
		for row: int in NativeMenu.get_item_count(menu):
			var key: Key = NativeMenu.get_item_accelerator(menu, row)
			if key != KEY_NONE and said.is_empty():
				line += " (%s %s)" % [NativeMenu.get_item_text(menu, row).get_slice(KEY_AFTER, 0),
					OS.get_keycode_string(key)]
				break
		said.append(line)
	print("the Mac's menu bar: %s" % ", ".join(said))


## Menu [param n]'s rows without those the Mac's app menu holds.
func _mac_rows(n: int) -> Array:
	var rows: Array = []
	for row: String in menu_rows(n):
		if not row in _MAC_APP_MENU_ROWS:
			rows.append(row)
	return rows


## The menus as a phone's More lists them: Commands.touch_menus.
static func touch_menus() -> Array:
	return Commands.touch_menus()


## Settings, Assistant (AI): the menus and the menu on a part made again,
## with the assistant's commands or without them, and the words of those
## that stay saying the assistant only while it is on.
func set_assistant(on: bool) -> void:
	if on == assistant_shown:
		return
	assistant_shown = on
	(_commands["panel_right"] as Command).tip = _right_panel_tip()
	_fill_again()


## View › Panels › Right panel's tooltip: "or the assistant" only while the
## assistant is on. Said always, a person who turned AI off read it in the
## View menu (noai_flow, stale3 12-21).
func _right_panel_tip() -> String:
	if assistant_shown:
		return "The inspector or the assistant beside the model, or folded to a rail at the window's edge"
	return "The inspector beside the model, or folded to a rail at the window's edge"


## Who designs (Settings, AI), named in the commands that ask it: Ask Claude
## about this…, or Ask GPT-6.1 Sol about this… while a model on the person's
## key designs (ProviderSettings.designer_name).
func name_designer(who: String) -> void:
	var ask: Command = _commands.get("ask_claude")
	if ask == null or ask.words == "Ask %s about this…" % who:
		return
	ask.words = "Ask %s about this…" % who
	ask.tip = "Ask %s to change the selected parts, and only them, or ask about them" % who
	var brace: Command = _commands["brace"]
	brace.words = "Ask %s to brace this…" % who
	brace.tip = ("Ask %s to make this joint hold: what it carries, on what, and its margin, "
		% who + "asked for you")
	_fill_again()


## The account's early features (Account.early): the menus made again with
## the commands of those it may use, and without the others'.
func set_early(keys: Array[String]) -> void:
	if keys == early:
		return
	early = keys.duplicate()
	_fill_again()


## The menus and the menu on a part made again from the commands.
func _fill_again() -> void:
	if _menus.is_empty():
		return
	# The ids stay: the toolbar's Select by and the app's menu, made once,
	# hold them. Cleared, a command's id went to another command: started
	# with the assistant off and then turned on, Select by colour on the
	# toolbar ran Help's Documentation and the rest of it nothing (brand373).
	for n: int in _menus.size():
		var popup: PopupMenu = _menus[n].get_popup()
		popup.clear(true)
		_fill(popup, menu_rows(n))
	# And each menu's rows in "…", folded where the menu bar is narrow.
	for n: int in _folded.size():
		_folded[n].clear(true)
		_fill(_folded[n], menu_rows(n))
	# And the Mac's menu bar.
	for n: int in _mac_popups.size():
		_mac_popups[n].clear(true)
		_fill(_mac_popups[n], _mac_rows(n))
	# The app's menu too: Beta hub is in it for a tester alone.
	var app_menu: PopupMenu = bar.mark.get_popup()
	app_menu.clear(true)
	_fill(app_menu, app_rows(), {})
	for kind: String in _contexts:
		(_contexts[kind] as PopupMenu).queue_free()
	_contexts.clear()
	contexts_made = false
	_warm_contexts(0.5)


## A row's key, as the keymap has it now (Keymap): a key the menu can
## neither name nor draw goes after the row's words, whatever they are.
func _show_key(popup: PopupMenu, index: int, found: Command) -> void:
	# Laid out for a finger there is no keyboard to press them on: a phone's
	# menus said Ctrl+S, Ctrl+K and a lone comma (the lead, loose410). The
	# keys still work where a keyboard is plugged in.
	var accel: int = 0 if Phone.on() else Keymap.shown_key(found.name)
	if found.name == "full_screen" and OS.has_feature("macos") and accel == KEY_F11:
		accel = MAC_FULL_SCREEN
	var shown: int = menu_accel(accel)
	# A Mac's menu bar knows Command, not Godot's Cmd-or-Ctrl: given that, it
	# showed New model's Cmd+N as a plain "N" (0.20.90 on real Macs). Command it is there.
	if OS.has_feature("macos") and shown & KEY_MASK_CMD_OR_CTRL:
		shown = (shown & ~KEY_MASK_CMD_OR_CTRL) | KEY_MASK_META
	var words: String = popup.get_item_text(index).get_slice(KEY_AFTER, 0)
	popup.set_item_text(index, words + (KEY_AFTER + key_text(accel)
		if shown == 0 and accel != 0 else ""))
	popup.set_item_accelerator(index, shown)


const KEY_AFTER := "    "


## Greyed where it would do nothing, ticked where it is on, and its key the
## one the keymap gives it now.
func _refresh(popup: PopupMenu) -> void:
	BwMenu.tint(popup)
	for index: int in popup.item_count:
		var id: int = popup.get_item_id(index)
		if popup.is_item_separator(index) or id < 0 or id >= _ids.size():
			continue
		var name: String = _ids[id]
		_show_key(popup, index, _commands[name])
		if name.begins_with(SavedViews.COMMAND):
			_name_saved_view(popup, index, name)
		popup.set_item_disabled(index, not can(name))
		var on: int = ticked(name)
		if on >= 0:
			popup.set_item_checked(index, on == 1)


func _on_id(id: int) -> void:
	if id >= 0 and id < _ids.size():
		run(_ids[id])


# -- savedviews (APP_UX5 #8): the views kept with the model -----------------------

## View › Viewpoint › Save this view…, and what looks from a saved view
## (SavedViews), made the first time one is asked for.
var _views: SavedViews = null


func saved_views() -> SavedViews:
	if _views == null:
		_views = SavedViews.new()
		_views.world = world
		_views.camera = camera
		_views.say = bar.say
		_views.changed = func() -> void: store.touch()
		add_child(_views)
	return _views


## A saved view's row: its view's name, drawn as the person wrote it, or
## "Saved view 4" while the model keeps no view there.
func _name_saved_view(popup: PopupMenu, index: int, name: String) -> void:
	var place: int = int(name.trim_prefix(SavedViews.COMMAND)) - 1
	var views: Array = world.saved_views if world != null else []
	var named: bool = place >= 0 and place < views.size()
	popup.set_item_text(index, str((views[place] as Dictionary)["name"]) if named
		else (_commands[name] as Command).words)
	popup.set_item_auto_translate_mode(index, Node.AUTO_TRANSLATE_MODE_DISABLED if named
		else Node.AUTO_TRANSLATE_MODE_INHERIT)


## View › Viewpoint › Render each saved view: a picture from each queued in
## File › Render queue…, with Render's settings, and the queue opened.
func render_saved_views() -> void:
	var queue: Node = (load("res://src/ui/render_queue.gd") as GDScript).call("of", app)
	var added: Array = queue.call("add_views")
	queue.call("open")
	bar.say(("Queued a picture from each of the %d saved views" % added.size()) if not added.is_empty()
		else str(queue.get("last_refusal")).trim_suffix("."))


var _recent: Array[ModelStore.Entry] = []
## The rows Open recent shows, as last written into it.
var _recent_rows: PackedStringArray = []
const RECENT_ROWS := 8


## As Open recent opens: the models saved last, each counted already
## (ModelStore.recent_saved, counted ahead by [method _warm_recent]), and the
## rows written again only when they changed. It read and counted every
## saved model here, each time.
func _fill_recent(menu: PopupMenu) -> void:
	_recent = store.recent_saved(RECENT_ROWS)
	var rows := PackedStringArray()
	for entry: ModelStore.Entry in _recent:
		rows.append(entry.describe())
	if rows == _recent_rows and menu.item_count > 0:
		return
	_recent_rows = rows
	menu.clear()
	if _recent.is_empty():
		menu.add_item("nothing saved yet")
		menu.set_item_disabled(0, true)
	for n: int in _recent.size():
		menu.add_item(rows[n], n)


## The models Open recent will list, counted [param seconds] from now, not
## when it is opened: a model saved, removed, renamed or put back is read
## then, and the menu finds its count kept.
func _warm_recent(seconds: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	tree.create_timer(seconds).timeout.connect(func() -> void:
		if store != null:
			store.warm_recent(RECENT_ROWS))


func _open_recent(_menu_of: PopupMenu, id: int) -> void:
	if id < 0 or id >= _recent.size():
		return
	# Open in a tab already: that tab, never a second (ModelBar.shown_if_open).
	if bar.shown_if_open(_recent[id].path):
		return
	# The person's open, of the model open as they chose it (ModelBar._on_pick).
	var by: Builder.Intent = Builder.carry()
	if not await bar.ask_to_replace("“%s”" % _recent[id].name, by, true, _recent[id].path):
		return
	var opened: Variant = await Builder.on_wait(by, bar.open_with_progress.bind(_recent[id].path))
	var placed: int = opened if opened is int else -1
	if placed >= 0:
		bar.opened.emit(placed)
		bar.offer_moved(not _recent[id].example, _recent[id].path)


## Whether the model in front has a step to go back or forward to: the
## History's (HistoryTimeline) to open.
func _has_history() -> bool:
	var docs: DocumentManager = app.get("_docs") if app != null else null
	var shown: Builder = docs.active().doc.builder if docs != null and docs.active() != null else builder
	return shown != null and (shown.history_depth() > 0 or not shown._redo.is_empty())


func _fill_history(menu: PopupMenu) -> void:
	menu.clear()
	var said: PackedStringArray = builder.history_words(25)
	# And under them the open they followed, the step before the oldest:
	# going back to before it brings back the model it took off.
	var opened: String = store.reopen_words() if store != null else ""
	if said.is_empty() and opened.is_empty():
		menu.add_item("nothing to go back to yet")
		menu.set_item_disabled(0, true)
	for n: int in said.size():
		menu.add_item("Undo %s" % said[n] if n == 0 else "Back to before: %s" % said[n], n)
	if not opened.is_empty():
		menu.add_item(("Undo %s" if said.is_empty() else "Back to before: %s") % opened,
			builder.history_depth())


# -- what only the shell does ---------------------------------------------------


func _ask_save_as() -> void:
	# The desktop's is the platform's Save dialog, and a file where it says.
	if not OS.has_feature("web"):
		# The model the press was made on: one opened while the dialog is up
		# is not saved under the name chosen for this one (ModelStore.model_now).
		var model: int = bar.store.model_now() if bar.store != null else -1
		var path: String = await SaveTo.ask(SubmodelFile.named(bar.model_name(),
			bar.ldraw_extension()), "", "Save as", PackedStringArray(),
			bar.disk.path.get_base_dir() if bar.disk != null else SaveTo.models_folder())
		if not path.is_empty():
			await bar.save_to_file(path, model)
		return
	await _ask_save_as_named()


## The web's Save as: the copy's name asked in the app. The name all
## chosen; a saved model's name is said taken under the field as it is
## typed, with a free one offered, and Replace it in the danger role over
## that very file (NameQuestion). This model's own file is never taken
## from it.
func _ask_save_as_named() -> void:
	if _save_as != null:
		return
	# The model the press was made on: one opened while the question is up
	# (a session's open, a dropped file, Build together) is never renamed,
	# nor written over the model Replace it named (saverev, P5 F1).
	var model: int = store.model_now() if store != null else -1
	_save_as = NameQuestion.for_saved_models(store.known_path() if store != null else "", tr("Replace it"))
	_save_as.label = "Name of the copy"
	# An untitled model offers no name: "Untitled" is no name to save under,
	# and offered, it opened refused (uxaudit3 item 7).
	var offered: String = "" if bar.model_name() == ModelStore.UNTITLED else bar.model_name()
	var called: String = await _save_as.ask(self, tr("Save as"),
		tr("What should this copy of the model be called?"), offered, tr("Save"))
	var replace: bool = _save_as.replaced
	_save_as = null
	if not called.is_empty():
		attend("save", _save_named.bind(called, replace, model))


## Save under [param name]; [param replace]: over the saved model of that
## name, as the person chose in Save as's question; [param model]: the
## model it was asked for (ModelStore.model_now), -1 for the one up now.
func _save_named(name: String, replace: bool = false, model: int = -1) -> void:
	var called: String = name.strip_edges()
	if called.is_empty():
		return
	if model >= 0 and store != null and store.model_now() != model:
		bar.say(ModelStore.ANOTHER_OPENED)
		return
	bar._name.text = called
	bar._name.text_changed.emit(called)
	await bar._on_save(model, replace)


## The booklet, where the app has one of its own to open; the timeline,
## where the booklet is made from, where it does not.
func _instructions() -> void:
	if app.has_method("_booklet_wanted"):
		await app.call("_booklet_wanted")
	else:
		await app.call("_toggle_steps")


## Tools, Check stability: the joints that would give way, selected, and
## then the balance (Balance) — the margin said here in the status bar, the
## support polygon and the centre of mass drawn on the floor (BalanceMark),
## and the stud joints carrying most against their studs tinted — over every
## pose the Pose panel's animation or its sliders reach.
func _check_stability() -> void:
	var stability: Stability = app.get("_stability")
	stability.floor_ids = store.scenery
	# The status bar's weighing of the model as it is: the same check, done
	# or under way already (Main.weighed_now). Else on a worker for a big
	# model (Stability.check_paced). The poses are found meanwhile.
	var poses: Array = []
	var posed: Array = [false]
	var find_poses: Callable = func() -> void:
		poses.assign(_poses_to_weigh())
		posed[0] = true
	var report: Stability.Report = null
	var generation: int = world.generation()
	if app.has_method("weighed_now"):
		var job: Working.Job = Working.begin("Weighing the model…")
		await job.shown()
		report = await app.call("weighed_now", find_poses)
		job.end()
	if report == null:
		report = await stability.check_paced(world, Callable() if posed[0] else find_poses)
	# Another model opened meanwhile: the weak joints are not its parts.
	if world.generation() != generation:
		return
	if report == null:
		report = stability.check(world)
	var said: String = "it stands up — no joint is carrying more than it can hold"
	# The joints Stability finds weak, apart from the balance of the whole
	# (a tip, a lean, top-heavy), which is no joint and no part to select:
	# the walk's tower on one corner stud, which tips whole, read "1 weak
	# joint, selected" of its lean, with nothing selected (smalls4). A lean
	# is said as itself, and a tip as the balance says it.
	var weak: Array = report.risks.filter(func(risk: Stability.Risk) -> bool:
		return not risk.kind in Stability.BALANCE_KINDS and risk.kind != Stability.FLOATS)
	var leans: Array = report.risks.filter(func(risk: Stability.Risk) -> bool:
		return risk.kind in ["leaning", "top-heavy"])
	# A part in the air, touching nothing: selected and said first, as no
	# joint (Stability.FLOATS).
	var floating: Array = report.risks.filter(func(risk: Stability.Risk) -> bool:
		return risk.kind == Stability.FLOATS)
	if weak.is_empty() and not leans.is_empty():
		said = (leans[0] as Stability.Risk).message
	if not weak.is_empty() or not floating.is_empty():
		builder.selection.clear()
		for risk: Stability.Risk in floating + weak:
			if not store.scenery.has(risk.brick_id) and world.get_brick(risk.brick_id) != null:
				builder.selection[risk.brick_id] = true
		builder.selection_changed.emit(builder.selection.size())
		var parts := PackedStringArray()
		if not floating.is_empty():
			parts.append(Stability.floating_words(floating) + ", selected")
		if not weak.is_empty():
			parts.append(Language.count(weak.size(), "%d weak joint, selected: %s", "%d weak joints, selected: %s")
				% [weak.size(), (weak[0] as Stability.Risk).message])
		said = "; ".join(parts)
	bar.say(said)
	# Fix it: the fix of the weakest place, or a foot for a model that tips
	# whole, looked for while the balance is weighed and offered in one line
	# with its ghost (Main.offer_fix, src/ui/fix_offer.gd). Studio's check
	# stops at the colours.
	if app.has_method("offer_fix"):
		app.call("offer_fix", report)
	# With no pose to weigh, the balance as it stands is what the check read
	# its margins from.
	var balance: Balance.Report = await weigh_balance(poses, true, true,
		report.balance if poses.is_empty() else null)
	if balance == null or balance.empty:
		return
	# Nothing to fix: the verdict in Fix it's place, where the eye goes after
	# asking, with its weakest joint's margin and what the colours drawn mean,
	# and Done to put them away (uxaudit8 #7). It was "Stands." in the status
	# bar's foot and a green plinth nobody explained. The status bar says the
	# balance's figures for a while, as it says what every command did, and
	# then nothing of it while the line stays (balance_line).
	if report.risks.is_empty() and generation == world.generation() and app.has_method("offer_verdict") \
			and bool(app.call("offer_verdict", balance.verdict(), balance.words())):
		_verdict_of = balance
	bar.say(balance.words() if weak.is_empty() and leans.is_empty() and floating.is_empty()
		else "%s. %s" % [said, balance.words()])


var _balance_mark: BalanceMark = null
## The last balance weighed, for a probe.
var balance_shown: Balance.Report = null
## The balance a verdict line says (Main.offer_verdict): while its marks are
## up the line says it, and the status bar not again.
var _verdict_of: Balance.Report = null


## Check stability's marks put away: the floor's shape and ring, the parts
## tinted (a verdict's Done, FixOffer).
func clear_balance() -> void:
	if _balance_mark != null:
		_balance_mark.clear()
	_verdict_of = null


## The balance readout while its marks are on the floor: what the status
## bar's line says once the message has gone (StatusBar), so the words stay
## as long as the picture of them does; nothing while a verdict line says
## them (Main.offer_verdict).
func balance_line() -> String:
	if _balance_mark == null or _balance_mark.report == null or _balance_mark.report == _verdict_of:
		return ""
	# In a builder's words (uxfixK); the studs and the tilt are Balance's.
	return _balance_mark.report.plain()


## Whether the model stands on what it stands on (Balance), over the poses
## [method _poses_to_weigh] gives, and shown: on the floor, and as tints. On
## a worker for a big model, and Working shown either way, since the sweep
## alone can take more than a frame. A mechanism's cycle (SimulatePanel)
## gives its own, [param given]; [param show] false weighs without drawing,
## and [param tint] false leaves the parts' tints to the caller.
## [param weighed_already], with no pose given, is the model weighed as it
## stands already (Stability.Report.balance): shown, not weighed again.
func weigh_balance(given: Variant = null, show: bool = true, tint: bool = true,
		weighed_already: Balance.Report = null) -> Balance.Report:
	if weighed_already != null and given is Array and (given as Array).is_empty():
		return _show_balance(weighed_already, show, tint)
	var job: Working.Job = Working.begin("Weighing the model…")
	await job.shown()
	var poses: Array = given if given is Array else _poses_to_weigh()
	var judge := Balance.new()
	judge.library = library
	# A copy: an open clears the store's while a worker reads it.
	judge.floor_ids = store.scenery.duplicate()
	var weighed: Array = [null]
	var generation: int = world.generation()
	# The work is the parts times the poses: Simulate's 72 poses of the
	# orrery's 502 parts held its frame 0.9 s on the desktop (simopen).
	if world.brick_count() * maxi(1, poses.size()) < WEIGH_OFF_THREAD_FROM \
			or OS.has_feature("nothreads"):
		judge.lattice = builder.lattice
		weighed[0] = judge.measure(world.bricks(), poses)
	else:
		judge.lattice = builder.lattice.copy_for_reading()
		var still: BrickWorld = world.copy_for_reading()
		# A version of the library (begin_reading): a part made meanwhile
		# waits for nothing.
		judge.library = library.begin_reading()
		still.library = judge.library
		var task: int = WorkerTasks.add(func() -> void:
			weighed[0] = judge.measure(still.bricks(), poses), false, "weigh the balance")
		library.reading_in(task)
		while not WorkerThreadPool.is_task_completed(task):
			await get_tree().process_frame
		WorkerTasks.collect(task)
		library.end_reading(task)
		still.free()
	job.end()
	# Another model opened meanwhile: its parts are not the ones weighed.
	if world.generation() != generation:
		return null
	return _show_balance(weighed[0], show, tint)


## [param report] drawn on the floor and as tints (see [method weigh_balance]).
func _show_balance(report: Balance.Report, show: bool, tint: bool) -> Balance.Report:
	if report == null or not show:
		return report
	if _balance_mark == null:
		_balance_mark = BalanceMark.new()
		_balance_mark.world = world
		app.add_child(_balance_mark)
	_balance_mark.show_report(report, _tints(report) if tint else {})
	balance_shown = report
	return report


## From this many parts weighed in all (the parts times the poses) the
## weighing goes to a worker: it is asked for, and Working shows while it
## runs. The status bar's is on a worker at any size (Main._weigh), since it
## runs after every change.
const WEIGH_OFF_THREAD_FROM := 600


## The poses to weigh: the Pose panel's, while its joints still stand as it
## set them — its animation's frames when it has keys, otherwise every joint
## swung through its reach (Poser.sweep) — or the joints found afresh.
func _poses_to_weigh() -> Array:
	var panel: Control = app.get("_pose_made")
	var poser: Poser = panel.poser if panel != null else null
	if poser != null and poser.world != null and not poser.joints.is_empty() and not poser.outdated() \
			and poser.holds():
		return poser.sweep(panel.animation)
	poser = Poser.new()
	poser.world = world
	poser.builder = builder
	poser.library = library
	poser.assemblies = assemblies
	poser.find()
	return poser.sweep()


## The part past each stud joint carrying half its working load or more —
## the one that would come off — amber at half and red at all of it.
func _tints(report: Balance.Report) -> Dictionary:
	var tints: Dictionary = {}
	for one: Balance.JointLoad in report.joints:
		if one.ratio < 0.5 or store.scenery.has(one.beyond):
			continue
		tints[one.beyond] = BalanceMark.CLOSE.lerp(BalanceMark.TIPS,
			clampf((one.ratio - 0.5) * 2.0, 0.0, 1.0))
	return tints


## Ask Claude to brace this: the part on the weakest joint selected with
## what holds it, and the assistant asked about them with the joint's
## numbers.
func _brace() -> void:
	var weakest: int = stress.weakest_of(builder.selection)
	var one: Balance.JointLoad = stress.report.margins.get(weakest) if weakest != 0 else null
	if one == null:
		return
	builder.selection.clear()
	for id: int in [one.beyond, one.held_by]:
		if world.get_brick(id) != null and not store.scenery.has(id):
			builder.selection[id] = true
	builder.selection_changed.emit(builder.selection.size())
	app.call("ask_about_selection", stress.brace_words(weakest))


func _reseat() -> void:
	var offer: SeatOffer = app.get("_seat_offer")
	if offer.check() != 0:
		return
	# Nothing near its studs to seat; a part in the air is not near any, and
	# "every part is on its studs" was said over a tile floating off its
	# chimney (ux13's walk, p8): it is said, and selected, to move by hand.
	var report: Variant = await app.call("weighed_now") if app.has_method("weighed_now") else null
	var floating: Array = []
	if report is Stability.Report:
		for risk: Stability.Risk in (report as Stability.Report).risks:
			if risk.kind == Stability.FLOATS and world.get_brick(risk.brick_id) != null:
				floating.append(risk)
	if floating.is_empty():
		bar.say("Every part is on its studs")
		return
	builder.selection.clear()
	for risk: Stability.Risk in floating:
		builder.selection[risk.brick_id] = true
	builder.selection_changed.emit(builder.selection.size())
	bar.say(("Every part near its studs is on them; %s, selected: move it by hand" if floating.size() == 1
		else "Every part near its studs is on them; %s, selected: move them by hand")
		% Stability.floating_words(floating))


func _toggle_full_screen() -> void:
	var full: bool = ticked("full_screen") == 1
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full
		else DisplayServer.WINDOW_MODE_FULLSCREEN)


## About's width, as it was with the mark beside its words.
const ABOUT_WIDE := 600


## The docs page of the panel open in front, as the docs' own heads name
## it (DocsPages, from their `panels:`), or the docs' start with none open.
## The last one open is the one drawn over the others: the app's own panels
## first, then the dialogs up over them, the newest last. A panel held in a
## dialog (BwPanel: Settings, Brickify, Share, Account...) stands in the
## window, not under the app, so a walk of the app alone never found one, and
## Help, Documentation over Settings opened the docs' start (docs_pages, since
## e6d867789 moved Settings into a dialog on 12-06).
func docs_page() -> String:
	var found := "/docs"
	if app == null:
		return found
	var over: Array[Node] = [app]
	for dialog: BwDialog in BwDialog.open_now():
		if not app.is_ancestor_of(dialog):
			over.append(dialog)
	for under: Node in over:
		for node: Node in under.find_children("*", "", true, false):
			var script: Script = node.get_script() as Script
			var name: StringName = script.get_global_name() if script != null else &""
			if not DocsPages.PANELS.has(name):
				continue
			var shown: bool = (node as CanvasItem).is_visible_in_tree() if node is CanvasItem \
				else node is Window and (node as Window).visible
			# A panel shown in a BwDialog says so itself (PageSetupDialog).
			if not shown and node.has_method(&"showing"):
				shown = bool(node.call(&"showing"))
			if shown:
				found = DocsPages.PANELS[name]
	return found


## Help, Send feedback…: the window pictured as it is, once the menu has
## gone from it and before the dialog covers it, offered with the report.
func _show_feedback() -> void:
	for _n: int in 2:
		await get_tree().process_frame
	var window: Image = get_viewport().get_texture().get_image()
	feedback.account = app.get("_account")
	feedback.recent = app.get("_log")
	feedback.open(window)


# -- bugreport (2026-11-09): reporting a bug is one press from anywhere -------

## Report a bug, in the top bar beside Account, while the beta is open
## ([method set_beta_open]): as Linear's and Figma's betas keep theirs in
## sight, the one place a tester looks. Help, Report a bug… and its key are
## there whatever the beta.
var report_button: Button = null
## Whether the beta is open for the account signed in (Account.beta_open).
var beta_open: bool = false
## Where the next Report a bug… was asked from: the key says so, and the
## top bar's button; the menus are "menu".
var _report_from: String = "menu"


# -- pointat (APP_UX8 #17): a part pointed out to everyone in a session -----------

## Whether the command came from its key: then the part under the pointer,
## else (the menus, a part's right-click, Find a command) the selection,
## which a right-click on a part makes it.
var _point_from_key: bool = false


## Build together's session while the person is in one, else null. Its
## script (Together) is the app's to load, when first needed (Later).
func _together_live() -> Node:
	var made: Node = app.get("_together_made") if app != null else null
	return made if made != null and bool(made.get("live")) else null


func _in_together() -> bool:
	return _together_live() != null


## Point it out to the others: the part under the pointer from the key,
## or the parts selected, outlined on every screen in the session.
func _point_out() -> void:
	var together: Node = _together_live()
	var from_key: bool = _point_from_key
	_point_from_key = false
	if together == null:
		return
	var parts: Array = []
	if from_key and verbs != null:
		# Where the app last saw the pointer (Main._pointer), as a click's place is.
		var mouse: Vector2 = app.call("_pointer")
		var under: int = 0 if bool(app.call("_over_panel_at", mouse)) else verbs.brick_at(mouse)
		if under != 0:
			parts = [under]
	if parts.is_empty():
		parts = builder.selection.keys()
	var trouble: String = together.call("point_at", parts)
	bar.say(trouble if not trouble.is_empty() else str(together.call("pointed_words")))


## A command's row in [param popup] only while [param wanted], under
## [param after]'s: as Ask Claude to brace this is (open_context).
func _row_while(popup: PopupMenu, name: String, after: String, wanted: bool) -> void:
	var at: int = item_index(popup, name)
	if wanted and at == -1:
		var id: int = _ids.find(name)
		if id < 0:
			id = _ids.size()
			_ids.append(name)
		var found: Command = _commands[name]
		popup.add_item(found.words, id)
		_show_key(popup, popup.get_item_index(id), found)
		popup.set_item_tooltip(popup.get_item_index(id), found.tip)
		popup.set_item_index(popup.get_item_index(id), item_index(popup, after) + 1)
	elif not wanted and at != -1:
		popup.remove_item(at)


## The top bar's Report a bug, beside Account, hidden until the beta is open.
func _make_report_button() -> void:
	var account: Control = bar.controls_by_name().get("account")
	if account == null:
		return
	var row: Container = account.get_parent()
	report_button = bar._button(row, "Report a bug", func() -> void:
		_report_from = "bar"
		run("report_bug"),
		"Tell us what went wrong, with a picture of the window to mark the spot on (%s)"
		% Keymap.written("report_bug"))
	report_button.name = "report_bug"
	report_button.accessibility_name = "Report a bug"
	row.move_child(report_button, account.get_index())
	report_button.visible = _report_shown()


## The beta open, or not, for the account signed in: the top bar's Report a
## bug and the error notices' Report this are there while it is (Main).
func set_beta_open(on: bool) -> void:
	beta_open = on
	if report_button == null and bar != null:
		_make_report_button()
	if report_button != null:
		report_button.visible = _report_shown()


## In the top bar while the beta is open; a phone's bar has no room for it,
## and More holds Help's Report a bug… there.
func _report_shown() -> bool:
	# Not under the studio's frame (no phone): its right side is Simple | Full,
	# Share and Account, and Report a bug… is Help's (the lead, 12-06).
	return beta_open and not Phone.on() and app != null and app.get("_phone") != null


func _report_from_now() -> String:
	var where: String = _report_from
	_report_from = "menu"
	return where


## Report a bug…: the window pictured as it is, once a menu has gone from
## it and before the dialog covers it, and the report opened over the model.
## From an error notice ([param where] "notice"), [param error] is what it
## said and [param lines] the log up to it.
func report_bug(where: String, lines: PackedStringArray = PackedStringArray(), error: String = "") -> void:
	# A report already open keeps what was written in it; Send feedback open
	# goes, so the picture is of the window and not of it.
	if _feedback != null and _feedback.visible:
		# Up already, it holds the window: nothing to bring forward.
		if bool(_feedback.get("reporting")):
			return
		_feedback.hide()
	for _n: int in 2:
		await get_tree().process_frame
	var window: Image = get_viewport().get_texture().get_image()
	feedback.account = app.get("_account")
	feedback.recent = app.get("_log")
	feedback.open_report(window, where, lines, error)


## Help, About Brickworks: a BwDialog that only shows something, so it has
## no answers, only its × (and Escape). Its words, whose work is in it and
## on what terms (Credits), and the trademark notice, scrolled where the
## window is short; the mark beside them where there is room.
func _show_about() -> void:
	if _about != null:
		return
	_about = BwDialog.create(self, tr("About Brickworks"), "", "")
	_about.width = ABOUT_WIDE
	# The mark beside the words but in a phone's sheet, asked in its points:
	# in the window's units (735 across a 390-point phone's browser) a phone
	# read as wide and its 72-point mark took the words' room (sheetsibs).
	_about.body().add_child(_about_page(not BwDialog.sheet_for(self)))
	_about_text.text = ("Brickworks %s\n\nA complete CAD for LEGO® models, built by hand"
		+ (" or with the assistant" if assistant_shown else "")
		+ ", on the web or on your own computer.\n\n%s") % [
		BuildInfo.version(), BuildInfo.describe()]
	_about_marks.text = ("LEGO® is a trademark of the LEGO Group of companies which does not sponsor, authorize or endorse this app. "
		+ "LEGO® Art, Technic, the Minifigure and the Brick and Knob configurations are also trademarks of the LEGO Group.")
	_about_scroll.scroll_vertical = 0
	_about_scroll.custom_minimum_size.y = _about_room()
	var shown: BwDialog = _about
	if not Phone.on():
		_fit_about.call_deferred()
	await shown.ask()
	if _about == shown:
		_about = null


## About's page: the mark ([param mark_shown]) beside its words, the
## credits and the notice in a scroll.
func _about_page(mark_shown: bool) -> HBoxContainer:
	var about_row := HBoxContainer.new()
	about_row.name = "about"
	# The mark beside the words, as an About box has it: the app's own icon
	# (assets/icon.png, drawn from web/icon.svg by tools/web/make_icons.mjs).
	var mark := TextureRect.new()
	mark.name = "mark"
	mark.texture = load("res://assets/icon.png")
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(72, 72)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mark.visible = mark_shown
	about_row.add_child(mark)
	_about_scroll = BwScroll.new()
	_about_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_about_scroll.follow_focus = true
	_about_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about_row.add_child(_about_scroll)
	_about_column = VBoxContainer.new()
	_about_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_about_column.theme_type_variation = &"DialogColumn"
	_about_scroll.add_child(_about_column)
	_about_text = Label.new()
	_about_text.theme_type_variation = &"DialogBody"
	_about_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about_text.custom_minimum_size = Vector2(120, 0)
	_about_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_about_column.add_child(_about_text)
	_about_column.add_child(_credits())
	_about_marks = Label.new()
	_about_marks.theme_type_variation = &"FieldHelp"
	_about_marks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about_column.add_child(_about_marks)
	return about_row


## What About's words have room for: most of the window's height, the
## rest of them scrolled.
func _about_room() -> float:
	# In the surfaces' own units (a dialog is drawn at BwTheme.surface_scale):
	# in the window's, a phone's sheet at 1.85 units a unit ran past the foot,
	# About's × out of reach (app_menu_flow at 390, launchfix).
	return BwDialog.room_of(self).y * 0.6


## On a desktop, About only as tall as what it says once that is laid out
## at its width, where the window has room for it all. A phone's sheet
## keeps its room: what it says is always taller there.
func _fit_about() -> void:
	await get_tree().process_frame
	if _about == null or _about_scroll == null or not _about_scroll.is_inside_tree():
		return
	var said: Control = _about_scroll.get_child(0)
	var tall: float = minf(said.get_combined_minimum_size().y, _about_room())
	if absf(tall - _about_scroll.custom_minimum_size.y) < 1.0:
		return
	# The dialog is laid out round what it holds: it shrinks with it.
	_about_scroll.custom_minimum_size.y = tall


## Help, About's list of whose work is in Brickworks (Credits): each one's
## name, its licence to read in full or its links, and what of it is here
## on what terms. Each link is a button, so Tab reaches it (Access) and a
## screen reader says its words.
func _credits() -> VBoxContainer:
	var list := VBoxContainer.new()
	list.name = "credits"
	list.theme_type_variation = &"DialogColumn"
	var head := Label.new()
	head.text = "Made with"
	head.theme_type_variation = &"SectionHeader"
	list.add_child(head)
	for one: Dictionary in Later.script(&"Credits").LIST:
		var id: String = one["id"]
		var entry := VBoxContainer.new()
		entry.name = "credit_" + id
		entry.theme_type_variation = &"FieldColumn"
		var top := HFlowContainer.new()
		top.add_theme_constant_override("h_separation", 14)
		var named := Label.new()
		named.text = one["name"]
		top.add_child(named)
		if not str(one["full"]).is_empty():
			var read: LinkButton = Look.link(one["full"])
			read.name = "read_" + id
			read.pressed.connect(_read_licence.bind(id))
			top.add_child(read)
		for link: Array in one["links"]:
			var address: String = link[1]
			var away: LinkButton = Look.link(str(link[0]))
			away.tooltip_text = address
			away.pressed.connect(func() -> void: Outside.open_link(address))
			top.add_child(away)
		entry.add_child(top)
		var words := Label.new()
		words.text = "%s %s" % [one["what"], one["terms"]]
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.theme_type_variation = &"FieldHelp"
		entry.add_child(words)
		list.add_child(entry)
	return list


## A licence in full, over About (Credits.full_text): a page the keys
## scroll and a screen reader reads, the same on the web, where there is
## no file beside the app to open. Its words and a × (and Escape), which
## put it away and leave About up under it, the keys back on the link.
func _read_licence(id: String) -> void:
	if _licence != null:
		return
	var credits: GDScript = Later.script(&"Credits")
	var one: Dictionary = credits.find(id)
	_licence = BwDialog.create(self, str(one["full"]), "", "")
	_licence.width = ABOUT_WIDE
	_licence_text = TextEdit.new()
	_licence_text.editable = false
	_licence_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_licence_text.custom_minimum_size = Vector2(0, minf(420.0, _about_room()))
	_licence_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Read only, not greyed: it is there to be read. In the dialog's theme,
	# once it is in it.
	var text: TextEdit = _licence_text
	_licence.ready.connect(func() -> void:
		text.add_theme_color_override("font_readonly_color", text.get_theme_color("font_color")))
	_licence_text.accessibility_name = str(one["full"])
	_licence_text.text = credits.full_text(id)
	_licence.body().add_child(_licence_text)
	_licence_text.set_caret_line(0)
	_licence_text.scroll_vertical = 0
	# Its first stop takes the keys as it opens (BwDialog): the text. About
	# put away under it, back as it goes: one surface at a time.
	var shown: BwDialog = _licence
	var about: BwDialog = _about
	if about != null and is_instance_valid(about):
		about.visible = false
	await shown.ask()
	if about != null and is_instance_valid(about):
		about.visible = true
	if _licence == shown:
		_licence = null


## View › Edges and studs (APP_UX6 #19): the seam along every part's edges
## and the studs, each drawn in the window or not (BrickWorld.edges_shown,
## studs_shown), as kept on this machine (ViewPrefs), and set on the window's
## world here, before its first part is drawn.
func _define_edges() -> void:
	world.set_edges_shown(ViewPrefs.edges)
	world.set_studs_shown(ViewPrefs.studs)
	_add("edges", "Edges", 0, func() -> void:
		ViewPrefs.edges = not world.edges_shown
		world.set_edges_shown(ViewPrefs.edges)
		ViewPrefs.keep(), Callable(),
		"A fine line where each part meets the next, so courses and bonds read in a wall")
	_ticked("edges", func() -> bool: return world.edges_shown)
	_add("studs", "Studs", 0, func() -> void:
		ViewPrefs.studs = not world.studs_shown
		world.set_studs_shown(ViewPrefs.studs)
		ViewPrefs.keep(), Callable(),
		"Off, the parts are drawn without their studs, each in its place: the shapes alone, and a big model drawn faster")
	_ticked("studs", func() -> bool: return world.studs_shown)


## View, Floor: what the model stands on (ModelFloor, FloorLayer). Each a
## step of the history, and none of them moves what is built.
func _define_floor() -> void:
	var floor_layer: FloorLayer = app.get("_floor")
	var plate: Callable = func() -> bool: return store.model_floor.is_plate()
	for studs: int in ModelFloor.SIZES:
		var side: int = studs
		var made: Command = _add("floor_%d" % side, "Baseplate %d × %d" % [side, side], 0,
			func() -> void:
				var chosen: ModelFloor = store.model_floor.copy()
				chosen.kind = ModelFloor.BASEPLATE
				chosen.across = side
				chosen.deep = side
				app.call("choose_floor", chosen), Callable(),
			"Stand the model on a %d by %d baseplate" % [side, side])
		made.ticked = func() -> bool:
			return store.model_floor.is_plate() and store.model_floor.across == side \
				and store.model_floor.deep == side
		made.radio = true
	var custom: Command = _add("floor_custom", "Baseplate, other size…", 0, _ask_floor_size,
		Callable(), "A baseplate of any size in eights of studs, cut from the ones the LEGO Group sells")
	custom.ticked = func() -> bool:
		return store.model_floor.is_plate() and not (store.model_floor.across == store.model_floor.deep
			and ModelFloor.SIZES.has(store.model_floor.across))
	custom.radio = true
	for kind: Array in [[ModelFloor.GRID, "Grid floor",
			"No baseplate: a faint ground with a line between the studs, as Studio has"],
			[ModelFloor.NONE, "No floor",
			"Nothing under the model, as a car or a ship stands on a table"]]:
		var which: String = kind[0]
		var made: Command = _add("floor_" + which, str(kind[1]), 0, func() -> void:
			var chosen: ModelFloor = store.model_floor.copy()
			chosen.kind = which
			app.call("choose_floor", chosen), Callable(), str(kind[2]))
		made.ticked = func() -> bool: return store.model_floor.kind == which
		made.radio = true
	for pair: Array in ModelFloor.COLOURS:
		var code: int = pair[0]
		var made: Command = _add("floor_colour_%d" % code, str(pair[1]), 0, func() -> void:
			var chosen: ModelFloor = store.model_floor.copy()
			chosen.colour = code
			app.call("choose_floor", chosen), plate)
		made.ticked = func() -> bool:
			return store.model_floor.is_plate() and store.model_floor.colour == code
		made.radio = true
	_add("floor_part", "The baseplate is part of the model", 0, func() -> void:
		app.call("floor_part_of_model", not floor_layer.has_own_plate()),
		func() -> bool: return store.model_floor.is_plate() or floor_layer.has_own_plate(),
		"Counted in the parts list and the shop lists, saved with the model and the first step of the booklet")
	_ticked("floor_part", floor_layer.has_own_plate)
	_add("floor_default", "Start new models on this floor", 0, func() -> void:
		ModelFloor.prefer(store.model_floor)
		bar.say("New models start on %s." % store.model_floor.words().to_lower()),
		Callable(), "What New, and a model opened from a file that does not say, stand on")
	_ticked("floor_default", func() -> bool:
		return store.model_floor.same_as(ModelFloor.preferred()))


## Baseplate size's question while it is up, and its two numbers.
var _floor_size: BwDialog
var _floor_wide: SpinBox
var _floor_deep: SpinBox


## View, Floor, Baseplate, other size: across and deep, in studs, side by
## side (BwField.number), Set size the primary.
func _ask_floor_size() -> void:
	if _floor_size != null:
		return
	_floor_size = BwDialog.create(self, tr("Baseplate size"),
		tr("How big, in studs? Baseplates are cut in eights."), tr("Set size"), tr("Cancel"))
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	var wide: BwField = BwField.number(tr("Studs across"), ModelFloor.LEAST, ModelFloor.MOST, 8)
	var deep: BwField = BwField.number(tr("Studs deep"), ModelFloor.LEAST, ModelFloor.MOST, 8)
	for field: BwField in [wide, deep]:
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(field)
	_floor_wide = wide.control as SpinBox
	_floor_deep = deep.control as SpinBox
	_floor_wide.value = store.model_floor.across
	_floor_deep.value = store.model_floor.deep
	_floor_size.body().add_child(row)
	var answer: BwDialog.Result = await _floor_size.ask()
	_floor_size = null
	if answer != BwDialog.Result.PRIMARY:
		return
	var chosen: ModelFloor = store.model_floor.copy()
	chosen.kind = ModelFloor.BASEPLATE
	chosen.across = int(_floor_wide.value)
	chosen.deep = int(_floor_deep.value)
	app.call("choose_floor", chosen)


func set_grid(on: bool) -> void:
	grid.visible = on
	if on:
		grid.redraw()
	ShellPrefs.put("grid", on)


## Whether the key strip shows: on, and not every control on it learned
## (ControlsHint.learn).
func key_strip_shown() -> bool:
	var hint: ControlsHint = app.get("_hint")
	return hint != null and hint.get_parent() != null and (hint.get_parent() as Control).visible \
		and not hint.is_empty()


## The key strip on or off. Turned on by [param asked] (View, Panels, Key
## strip), whole again: what it had left as learned comes back.
func set_key_strip(on: bool, asked: bool = false) -> void:
	var hint: ControlsHint = app.get("_hint")
	if hint == null or hint.get_parent() == null:
		return
	if on and asked:
		ShellPrefs.put("hints_used", {})
		hint.rebuild()
	# On a phone its room is the room the row of tools along the foot keeps
	# (Main._phone_bars_room), the strip itself never shown there: put away
	# with the strip, now off at first (studioshell), the model ran under the
	# row and its buttons over the model (fit_check at 390 x 844, ngint).
	(hint.get_parent() as Control).visible = on or app.get("_phone") != null
	ShellPrefs.put("key_strip", on)


func set_snap(to: String) -> void:
	verbs.set_snap(to)
	ShellPrefs.put("snap", to)


func set_turn_step(degrees: float) -> void:
	verbs.turn_step = degrees
	ShellPrefs.put("turn_step", degrees)


## The keys only the shell answers: full screen, and the controls sheet on F1.
func handle_key(key: InputEventKey) -> bool:
	if key.echo:
		return false
	# A Mac's own full screen key, Control-Command-F: F11 is the Mac's Show
	# Desktop. Read before Command-F, Find, which it holds.
	if MAC_FULL_SCREEN == key.get_keycode_with_modifiers() and OS.has_feature("macos"):
		run("full_screen")
		return true
	var held: bool = key.ctrl_pressed or key.meta_pressed
	# Open and Save as, which O (square on) and S alone do not mean.
	if held and key.keycode == KEY_O and not key.shift_pressed:
		run("open")
		return true
	if held and key.shift_pressed and key.keycode == KEY_S:
		run("save_as")
		return true
	if held and key.shift_pressed and key.keycode == KEY_N and not OS.has_feature("web"):
		run("new_window")
		return true
	# The side panels to their rails and back, and all at once (panelfold):
	# Ctrl+[ and Ctrl+], Ctrl+\. Where there is no frame to fold, [ and ]
	# are the colour keys still.
	if held and not key.shift_pressed and not key.alt_pressed:
		var side: String = {KEY_BRACKETLEFT: "panel_left", KEY_BRACKETRIGHT: "panel_right",
			KEY_BACKSLASH: "focus_model"}.get(key.keycode, "")
		if not side.is_empty() and run(side):
			return true
	match key.keycode:
		KEY_F11:
			run("full_screen")
			return true
		KEY_F8:
			if not held and not key.shift_pressed and not key.alt_pressed:
				return run("split_view")
		KEY_F1:
			# Shift+F1, What's This, as every desktop has it.
			run("whats_this" if key.shift_pressed else "keys")
			return true
		KEY_K:
			if not held:
				return run("cut_flip" if key.shift_pressed else "cut")
			# Ctrl+K: Search commands and parts, the app bar's search (Figma's
			# and Linear's key for theirs; docs/STUDIO_LAYOUT.md). Ctrl+Shift+K
			# asks Claude about the selection, as the menus say. Ctrl+K asked
			# Claude here after the menus gave it the search (menus2), so with
			# the assistant on the box opened and the keys went to the
			# assistant (palette_probe, redprobes 12-07).
			return run("ask_claude" if key.shift_pressed else "palette")
		KEY_I:
			# Straight to it rather than through the command, which is
			# greyed with nothing selected: the key says what to select.
			if not held and not key.shift_pressed:
				see_inside.set_xray(not see_inside.seeing_through)
				return true
		KEY_SLASH:
			if held and not key.shift_pressed and not key.alt_pressed:
				return run("palette")
		KEY_P:
			# VS Code's key for its palette, on the desktop: Firefox keeps
			# Ctrl+Shift+P for a private window.
			if held and key.shift_pressed and not key.alt_pressed and not OS.has_feature("web"):
				return run("palette")
		KEY_H:
			# Find and replace (EditVerbs leaves Ctrl-Shift-H here): Shift-H
			# alone shows only the selection, Ctrl-H hides.
			if held and key.shift_pressed and not key.alt_pressed:
				return run("find_replace")
		KEY_F2:
			if can("rename_assembly"):
				run("rename_assembly")
				return true
		KEY_ENTER, KEY_KP_ENTER:
			if can("enter_assembly") and not held:
				run("enter_assembly")
				return true
		# Shift with the colour keys, as Studio's step keys: with nothing
		# selected [ and ] still change the colour in hand. A browser names
		# the key by what Shift makes of it, { and }.
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_BRACELEFT, KEY_BRACERIGHT:
			if key.shift_pressed and not held and can("step_prev"):
				return run("step_prev" if key.keycode in [KEY_BRACKETLEFT, KEY_BRACELEFT]
					else "step_next")
		KEY_N:
			# Shift+N is New step's alone: with nothing selected it says what
			# it needs, where it did nothing and said nothing (uxaudit14 #6).
			if key.shift_pressed and not held and not key.alt_pressed:
				if run("step_new"):
					return true
				var why: String = why_not("step_new")
				if not why.is_empty():
					bar.say(why)
				return true
		KEY_Y:
			# Y breaks the selected section out or puts it back; Shift+Y
			# draws every section apart (SectionsUi).
			if not held and not key.alt_pressed:
				return run("explode" if key.shift_pressed else "break_out")
			# Ctrl+Y redoes, as Windows' own programs, Studio and Mecabricks
			# have it, beside Ctrl+Shift+Z: a first-time builder's Ctrl+Y did
			# nothing (ux16). A key a person gave Ctrl+Y never reaches here.
			if held and not key.shift_pressed and not key.alt_pressed:
				return run("redo")
		KEY_C:
			# C alone paints (main); Shift-C asks for a colour by name.
			if key.shift_pressed and not held and not key.alt_pressed:
				return run("find_colour")
		KEY_E:
			# Shift-E turns the model (main); E alone ends the step.
			if not key.shift_pressed and not held and not key.alt_pressed \
					and can("step_close"):
				return run("step_close")
		KEY_D:
			# Ctrl+D alone is Duplicate (EditVerbs); with Shift, its copies
			# laid out at once.
			if held and key.shift_pressed and not key.alt_pressed:
				return run("pattern")
		# Studio's Alt+S and Alt+M (SplitMerge).
		KEY_S, KEY_M:
			if key.alt_pressed and not held and not key.shift_pressed:
				return run("split_parts" if key.keycode == KEY_S else "merge_parts")
	return false


## A step edit: the selection moved a step or into a new one, or the step
## the timeline is on moved, merged or taken out. One undo, and the first
## edit of a model with no steps of its own gives it the worked-out ones
## first, in the same undo (AuthorSteps.ensure).
func edit_steps(op: String) -> void:
	# The bar's buttons come here without asking can(): a model shared to
	# look at is not to be changed, and the selection's edits need one.
	if read_only:
		return
	var steps: StepsBar = app.get("_steps")
	var said: String = change_steps(op, Array(builder.selection.keys()), steps.current_step(), true)
	if not said.is_empty():
		bar.say(said)


## What a step edit that changed nothing says: a session over MCP
## (AppTools._steps_why) tells why after it.
const AS_THEY_WERE := "The steps are as they were"


## The same edit for [param ids], or the step [param at]: what the
## selection and the timeline give, or what a session over MCP names by
## number (AppTools). Returns what was done, or why nothing was. With
## [param ask], the person's own press: Plan steps asks first where it
## cannot keep every step's look ([method _plan_again]), and says nothing
## here.
func change_steps(op: String, ids: Array, at: Instructions.Step, ask: bool = false) -> String:
	# One edit of the model (ModelDocument.edit), its steps' door as the
	# builder's verbs are its parts': the keys, the timeline, the menu and a
	# session's edit_steps alike.
	var said: Variant = ModelDocument.edit_world(world, "steps", _change_steps_now.bind(op, ids, at, ask))
	steps_edited.emit()
	return str(said) if said != null else ModelDocument.last_refusal


func _change_steps_now(op: String, ids: Array, at: Instructions.Step, ask: bool) -> String:
	if read_only:
		return "This model is open to look at, not to change"
	var waits: String = _steps_wait()
	if not waits.is_empty():
		return waits
	if op in ["prev", "next", "new", "to"] and ids.is_empty():
		return "Select the parts first"
	if not op in ["prev", "next", "new", "close", "end", "plan"] and at == null:
		return "Go to a step on the timeline first"
	var steps: StepsBar = app.get("_steps")
	var number: int = at.number if at != null else -1
	var skip: Dictionary = store.scenery
	var level: String = assemblies.entered if assemblies != null else ""
	if op == "close" or op == "end":
		return _close_step(level, skip, op == "end")
	if op == "plan":
		return _plan_again(skip, ask)
	# Parts of the sub-model whose step the timeline shows are its parts to
	# move, as they are once it is entered: a booklet's steps are a
	# sub-model's steps as often as the model's own.
	if not ids.is_empty() and at != null and at.authored_step >= 0 \
			and at.authored_in != level and Assemblies.within(at.authored_in, level):
		var all_in: bool = true
		for brick_id: Variant in ids:
			var brick: BrickWorld.Brick = world.get_brick(int(brick_id))
			if brick == null or AuthorSteps.home(world, Assemblies.path_of(brick)) != at.authored_in:
				all_in = false
				break
		if all_in:
			level = at.authored_in
	# Each step's look goes with its parts (BookletLooks.follow): read before
	# ensure, which numbers the steps again when it gives a part put on since
	# a step, and a step whose parts were all taken off is a number with
	# nothing in it until then. Read after, the next step's parts had that
	# step's look (mcpwalk t2). A model given the plan's steps just now has
	# no look from before, and the plan's sections marked on its new steps
	# (AuthorSteps.adopt_plan): those are read after.
	var looked: Dictionary = BookletLooks.items_by_step(world, skip)
	var undo: Array = AuthorSteps.ensure(world, library, skip)
	var ensured: Dictionary = Assemblies.ensured(world, undo)
	if looked.is_empty():
		looked = BookletLooks.items_by_step(world, skip)
	var where: Array = _step_at(at)
	if op in ["earlier", "later"] and int(where[1]) >= 0:
		var blocked: String = AuthorSteps.blocked_swap(world, str(where[0]), int(where[1]),
			-1 if op == "earlier" else 1, skip)
		if not blocked.is_empty():
			_take_back(undo)
			return blocked
	# Two steps an MLCad buffer's RETRIEVE starts the later of stay two: in
	# one step LPub3D shows the stored model where the RETRIEVE stands, and
	# what the earlier put on is never seen (s5review F5, mergekeep).
	if op in ["merge", "delete"] and int(where[1]) >= 0:
		var held: String = _held_apart(op, number, str(where[0]), int(where[1]), skip)
		if not held.is_empty():
			_take_back(undo)
			return held
	# Any step, for the selection (steps3): one of the section they are in.
	if op == "to" and int(where[1]) < 0:
		_take_back(undo)
		return "Step %d has no step of the model's own to put them in" % number
	if op == "to" and AuthorSteps.outside(world, ids, level, str(where[0]), skip) > 0:
		_take_back(undo)
		return _not_in_step(number, str(where[0]), ids, level, skip)
	# What the edit takes out of its step: a step keeps its look with the
	# parts it keeps. In every copy of a sub-model, as the edit moves them.
	var taken: Dictionary = {}
	var moving: Dictionary = {}
	if op in ["prev", "next", "new", "to"]:
		moving = AuthorSteps._moved(world, ids, level, skip)
		for items: Variant in moving.values():
			for item: Dictionary in items:
				taken[BookletLooks.item_name(item)] = true
	elif op == "delete" and int(where[1]) >= 0:
		for item: Dictionary in AuthorSteps.items_of(world, str(where[0]), skip):
			if int(item["step"]) == int(where[1]):
				taken[BookletLooks.item_name(item)] = true
	var count: int = ids.size()
	# What the step edit moves, to find again after it: the parts given, or
	# the step's own.
	var moved: Array = ids if not ids.is_empty() else _parts_of(at)
	match op:
		"prev", "next":
			undo.append_array(AuthorSteps.move(world, ids, -1 if op == "prev" else 1, level, skip))
		"to":
			undo.append_array(AuthorSteps.move_to(world, ids, level, str(where[0]),
				int(where[1]), skip))
		"new":
			undo.append_array(AuthorSteps.new_step(world, ids, level, str(where[0]),
				int(where[1]), skip))
		"earlier", "later":
			if int(where[1]) >= 0:
				undo.append_array(AuthorSteps.swap(world, str(where[0]), int(where[1]),
					-1 if op == "earlier" else 1, skip))
		"merge":
			if int(where[1]) >= 0:
				undo.append_array(AuthorSteps.merge(world, str(where[0]), int(where[1]), skip))
		"delete":
			if int(where[1]) >= 0:
				undo.append_array(AuthorSteps.remove(world, str(where[0]), int(where[1]), skip))
	# Two of the file's steps an MLCad buffer's RETRIEVE stands between stay
	# two when parts move too: every part of the step after it moved to the
	# step before, or of the step before into the one after, made them one
	# as a merge does, and the file had the RETRIEVE in the middle of a step
	# (mkreview M1). Read off the model as the edit left it, so the keys, the
	# bar and a session over MCP are refused alike; only the sections the
	# parts moved in, which on 8063-1 cost a step move 10 ms read whole.
	var joined: Array = store.retrieve_joined(moving.keys()) \
		if op in ["prev", "next", "to"] and not undo.is_empty() else []
	if not joined.is_empty():
		_take_back(undo)
		return _joined_words(joined, ids, skip, number)
	undo.append_array(BookletLooks.follow(world, looked, skip, taken))
	undo = AuthorSteps.squash(undo, world)
	if undo.is_empty():
		return AS_THEY_WERE
	# Where they are now, read off the booklet's plan, as the timeline and
	# edit_steps's list number them. Worked out from the edit instead, "moved
	# 236 parts to step 1" was said of parts the booklet had put in steps 1
	# to 52, with the baseplates of step 1 at 53 (stepsto).
	var planned: Array[Instructions.Step] = Instructions.plan(world, library, skip, {}, true)
	var now: Array = numbers_of(planned, moved)
	if now.is_empty():
		now = [number, number]
	# Each a line of its own for the languages (locale/*.po), joined by "; ".
	# A sentence, as the status line says it (test_bar_words); the history
	# keeps it as its other lines are, "Undid: moved 1 part..." (_history_words).
	var first: int = int(now[0])
	var last: int = int(now[1])
	var words: String = ""
	match op:
		"prev", "next":
			words = ("Moved %s to the previous step" if op == "prev"
				else "Moved %s to the next step") % _parts(count) + "; " + _now_in(now)
		"to":
			if at.callout_step > 0:
				words = "Moved %s to the %s's step %d, in step %d" % [_parts(count), at.assembly,
					at.callout_step, first]
			elif first == last:
				words = "Moved %s to step %d" % [_parts(count), first]
			else:
				words = "Moved %s to steps %d to %d" % [_parts(count), first, last]
			words += _built_before(planned, now, ids, level, str(where[0]), skip)
		"new":
			words = "Made a new step of %s" % _parts(count) + "; " + _now_in(now)
		"earlier", "later":
			words = ("Put step %d earlier" if op == "earlier" else "Put step %d later") % number \
				+ "; " + "it is step %d now" % first
		"merge":
			words = "Merged step %d with the next" % number
			if first != number:
				words += "; " + "it is step %d now" % first
		"delete":
			words = "Took out step %d; its parts are in step %d" % [number, first]
	if not now.is_empty():
		number = int(now[0])
	builder.record(undo, _history_words(words))
	if not ensured.is_empty():
		builder.last_step()["ensured"] = ensured
	# The other copies of a sub-model built in steps of its own take the edit
	# too, in the same undo (Assemblies.copies_follow), as a file writes the
	# sub-model once: a part of one wing moved to the wing's other step showed
	# on that wing alone, and opened again on both, or on neither (copyfaults).
	if assemblies != null:
		var made: int = (builder.last_step().get("steps", []) as Array).size()
		assemblies.after_edit()
		if (builder.last_step().get("steps", []) as Array).size() != made:
			planned = Instructions.plan(world, library, skip, {}, true)
	# Saved with the model, as any edit is (not _on_model_edited, which
	# would work the timeline out a second time).
	store.adopt()
	store.touch()
	steps.refresh(number, 0, planned)
	return words


## Why step [param step] of [param section] (booklet step [param number])
## is not merged with the next or taken out ([param op]): the file starts the
## later of the two steps that would be one with a buffer's RETRIEVE
## (ModelStore.retrieve_between); "" when it can be. Taken out, a step's
## parts join the step before it, the first's the one after
## (AuthorSteps.remove).
func _held_apart(op: String, number: int, section: String, step: int, skip: Dictionary) -> String:
	var seen: Array = AuthorSteps.steps_in(world, section, skip)
	var after: int = AuthorSteps.neighbour(seen, step, 1)
	if op == "merge":
		var line: String = store.retrieve_between(section, step, after) if after >= 0 else ""
		return "" if line.is_empty() else _apart(number, line)
	var before: int = AuthorSteps.neighbour(seen, step, -1)
	if before >= 0:
		var line: String = store.retrieve_between(section, before, step)
		return "" if line.is_empty() else _stays(number, line)
	var line: String = store.retrieve_between(section, step, after) if after >= 0 else ""
	return "" if line.is_empty() else ("Step %d stays: the next begins with “%s”, so in LPub3D "
		+ "and MLCad, put in it, this step's parts would never be shown") % [number, line]


## Why step [param number] and the next, which begins with [param line] (a
## buffer's RETRIEVE), are not made one ([method _held_apart]).
static func _apart(number: int, line: String) -> String:
	return ("Step %d and the next stay apart: the next begins with “%s”, so in LPub3D and "
		+ "MLCad, as one step, step %d's parts would never be shown") % [number, line, number]


## Why step [param number], which begins with [param line] (a buffer's
## RETRIEVE), is not put in the step before it ([method _held_apart]).
static func _stays(number: int, line: String) -> String:
	return ("Step %d stays: it begins with “%s”, so in LPub3D and MLCad, put in the step "
		+ "before, that step's parts would never be shown") % [number, line]


## A step edit's sentence as the history keeps it, with the history's other
## lines: "Undid: moved 1 part to step 3", never "Undid: Moved".
static func _history_words(words: String) -> String:
	return words.left(1).to_lower() + words.substr(1)


## Why an edit that made two steps a RETRIEVE stands between one is not
## made ([param joined], ModelStore.retrieve_joined), in the words a merge or
## a step taken out is refused in ([method _held_apart]): parts of the step
## it begins moved ([param ids]), it is put in the step before, as a step
## taken out; else the step before is put in it, as a merge. Read once the
## edit is taken back, so the steps are numbered as the person sees them.
func _joined_words(joined: Array, ids: Array, skip: Dictionary, number: int) -> String:
	var planned: Array[Instructions.Step] = Instructions.plan(world, library, skip, {}, true)
	var early: Array = numbers_of(planned, joined[1])
	var late: Array = numbers_of(planned, joined[2])
	var later_moved: bool = false
	for brick_id: Variant in ids:
		if (joined[2] as Array).has(int(brick_id)):
			later_moved = true
			break
	if later_moved:
		return _stays(int(late[0]) if not late.is_empty() else number, str(joined[0]))
	return _apart(int(early[0]) if not early.is_empty() else number, str(joined[0]))


## The booklet's numbers the steps holding [param ids] have in
## [param steps]: [first, last], or [] when none of them is in one.
static func numbers_of(steps: Array[Instructions.Step], ids: Array) -> Array:
	var wanted: Dictionary = {}
	for brick_id: Variant in ids:
		wanted[int(brick_id)] = true
	var first: int = 0
	var last: int = 0
	for step: Instructions.Step in steps:
		for brick_id: int in step.brick_ids:
			if wanted.has(brick_id):
				first = step.number if first == 0 else mini(first, step.number)
				last = maxi(last, step.number)
				break
	return [] if first == 0 else [first, last]


## Where parts are now, [method numbers_of]'s [first, last] said.
static func _now_in(numbers: Array) -> String:
	if int(numbers[0]) == int(numbers[1]):
		return "now in step %d" % int(numbers[0])
	return "now in steps %d to %d" % [int(numbers[0]), int(numbers[1])]


## The parts step [param at] puts on: its own, or the copies it puts on.
static func _parts_of(at: Instructions.Step) -> Array:
	var out: Array = Array(at.brick_ids)
	for copy: PackedInt64Array in at.copies:
		out.append_array(Array(copy))
	return out


## After "to": a sub-model moved whole and built in its own steps is built
## before the step it goes on in, whose number is then after theirs; said,
## so that step's own parts are not lost from sight (stepsto). "" when
## nothing was moved so.
func _built_before(planned: Array[Instructions.Step], now: Array, ids: Array, level: String,
		section: String, skip: Dictionary) -> String:
	var items: Array = AuthorSteps._selected(world, ids, level, skip).get(section, [])
	var names := PackedStringArray()
	var step: int = -1
	for item: Dictionary in items:
		step = int(item["step"])
		if item.has("unit"):
			names.append(Instructions._name_of(str(item["unit"])))
	if names.is_empty():
		return ""
	for planned_step: Instructions.Step in planned:
		if planned_step.authored_in == section and planned_step.authored_step == step \
				and not planned_step.in_callout() and planned_step.number > int(now[1]):
			return "; " + ("the %s is built in its own steps before step %d, which puts it on"
				if names.size() == 1
				else "the %s are built in their own steps before step %d, which puts them on") \
				% [" and the ".join(names), planned_step.number]
	return ""


## Why [param ids] cannot go in step [param number], one of the steps of
## [param section] (the sub-model's path, "" for the model): which of them
## are another sub-model's, and the steps that one is built in, so a
## session can name one of those instead. Told "step 1 builds another
## sub-model, and the selection is not in it", a session did not know which,
## nor that the parts it named were in the island (stepsto). Each a line of
## its own for the languages, joined by "; " and ". ".
func _not_in_step(number: int, section: String, ids: Array, level: String,
		skip: Dictionary) -> String:
	var planned: Array[Instructions.Step] = Instructions.plan(world, library, skip, {}, true)
	var picked: Dictionary = AuthorSteps._selected(world, ids, level, skip)
	var said := PackedStringArray([("Step %d is one of the model's own steps" % number)
		if section.is_empty()
		else "Step %d is one of the %s's steps" % [number, Instructions._name_of(section)]])
	for other: String in picked:
		if other == section:
			continue
		var parts: int = 0
		for item: Dictionary in picked[other]:
			if not item.has("unit"):
				parts += 1
			elif other.is_empty():
				said.append("the %s whole, which goes in a step of the model's own"
					% Instructions._name_of(str(item["unit"])))
			else:
				said.append("the %s whole, which goes in a step of the %s" % [
					Instructions._name_of(str(item["unit"])), Instructions._name_of(other)])
		if parts == 0:
			continue
		# Numbered by their parts, as the list numbers them: in steps the app
		# works out no step is a sub-model's, and the lighthouse's tower was
		# said to be "in step 0".
		var built: Array = numbers_of(planned, _parts_in(other, skip))
		var one: bool = int(built[0]) == int(built[1])
		if other.is_empty():
			said.append(("%s of the model's own, in step %d" % [_parts(parts), int(built[0])])
				if one else "%s of the model's own, in steps %d to %d" % [_parts(parts),
					int(built[0]), int(built[1])])
		else:
			var named: String = Instructions._name_of(other)
			said.append(("%s of the %s, in step %d" % [_parts(parts), named, int(built[0])])
				if one else "%s of the %s, in steps %d to %d" % [_parts(parts), named,
					int(built[0]), int(built[1])])
	return "; ".join(said) + ". " + ("A step takes only the parts of its own sub-model, or a "
		+ "sub-model whole, all its parts given together")


## The parts of [param section], a sub-model's path at any depth below it,
## or the model's own alone for "", with those of the copies built in its
## steps (AuthorSteps.IN_PARENT).
func _parts_in(section: String, skip: Dictionary) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		var path: String = Assemblies.path_of(brick)
		if not skip.has(brick.id) and (AuthorSteps.home(world, path) == section
				or (not section.is_empty() and Assemblies.within(path, section))):
			out.append(brick.id)
	return out


## The booklet's numbers of the steps that build [param section], within
## it at any depth: [first, last], or [].
static func _section_numbers(steps: Array[Instructions.Step], section: String) -> Array:
	var first: int = 0
	var last: int = 0
	for step: Instructions.Step in steps:
		if step.authored_step >= 0 and Assemblies.within(step.authored_in, section) \
				and (not section.is_empty() or step.authored_in.is_empty()):
			first = step.number if first == 0 else mini(first, step.number)
			last = maxi(last, step.number)
	return [] if first == 0 else [first, last]


## A Booklet page command on the step the timeline is on.
func edit_look(op: String) -> void:
	if read_only:
		return
	if op == "lay_out":
		var editor: Control = app.get("_page_editor")
		if editor != null:
			editor.open()
		return
	var steps: StepsBar = app.get("_steps")
	# A view turned on a callout's step poses that step apart from the
	# callout (BookletMaker._callout); the rest is for the page it is on.
	var view: bool = op.begins_with("turn") or op.begins_with("tilt") or op.ends_with("_view")
	bar.say(change_look(op, steps.current_step() if view else steps.booklet_step()))


## The edits of what is on a step's page (the page laid out by hand), which
## keep it with the step's room on the page (change_look's room=).
const PAGE_OPS: Array[String] = ["place", "text", "image", "note", "arrow", "arrow_edit"]
## What a locked page refuses (pagetools, ptreview F1): the edits of what is
## on a step's page, those that lay it out again (its view, zoom, size,
## page break, parts list, turn sign, callout), and a lock or a freeze
## inside it; of "set", the fields that do (HELD_FIELDS). The booklet's own
## settings (steps a page, the outline, guides, colour guides for all) and
## a step's name are not the page's, and go through.
const HELD_OPS: Array[String] = ["place", "text", "image", "note", "arrow", "arrow_edit",
	"turn_left", "turn_right", "tilt_up", "tilt_down", "this_view", "usual_view", "zoom_in",
	"zoom_out", "bigger", "smaller", "new_page", "alone", "parts", "sign", "callout", "page_lock",
	"page_freeze"]
const HELD_FIELDS: Array[String] = ["turn", "how", "zoom", "size", "page", "parts", "sign",
	"callout", "pull", "colours", "actual_size", "place", "notes", "arrows", "panel", "lock", "freeze"]


## How the booklet prints step [param at]: [param op] one of the Booklet
## page commands' (turn_left, zoom_in, new_page, ...), or "set" with
## [param fields] as BookletLooks keeps them (a session's edit_booklet).
## One undo, saved with the model; the first on a model with no steps of
## its own gives it the worked-out ones first, as a step edit does.
## Returns what was done, or why nothing was.
func change_look(op: String, at: Instructions.Step, fields: Dictionary = {}) -> String:
	# One edit of the model (ModelDocument.edit): the first look on a model
	# with no steps of its own gives it its steps.
	var said: Variant = ModelDocument.edit_world(world, "steps", _change_look_now.bind(op, at, fields))
	steps_edited.emit()
	return str(said) if said != null else ModelDocument.last_refusal


func _change_look_now(op: String, at: Instructions.Step, fields: Dictionary) -> String:
	if read_only:
		return "This model is open to look at, not to change"
	var waits: String = _steps_wait()
	if not waits.is_empty():
		return waits
	if at == null:
		return "Go to a step on the timeline first"
	# A name of only what draws nothing is refused, before the model is
	# given steps for it (sncheck N2).
	var refused: String = BookletLooks.name_refused(fields.get("name", "")) if op == "name" else ""
	if not refused.is_empty():
		return refused
	var steps: StepsBar = app.get("_steps")
	var number: int = at.number
	var skip: Dictionary = store.scenery
	# Giving the model's new parts their steps may number the steps again:
	# every step's look goes with its parts first, as a step edit's does.
	# With none from before, there is none to carry: the plan's sections,
	# marked as its steps are given (AuthorSteps.adopt_plan), are where
	# they go already.
	var looked: Dictionary = BookletLooks.items_by_step(world, skip)
	var undo: Array = AuthorSteps.ensure(world, library, skip)
	if not undo.is_empty() and not looked.is_empty():
		undo.append_array(BookletLooks.follow(world, looked, skip))
	var where: Array = _step_at(at)
	var section: String = str(where[0])
	var step: int = int(where[1])
	if step < 0:
		_take_back(undo)
		return "This step has no parts of its own to set"
	var name: String = BookletLooks.key(BookletLooks.definition_of(section), step)
	var own: Dictionary = BookletLooks.of(world, section, step)
	# A page a lock holds is changed by nothing until it is unlocked: the
	# page editor, a session, a Together peer, every writer through here,
	# before anything is written (ptreview F1, F2).
	var held: String = _held_refusal(op, name, number, fields)
	if not held.is_empty():
		_take_back(undo)
		return held
	# The page by hand: what is on the step's page is kept with the room the
	# step has on it now (room=, from the page as laid out), so it goes with
	# the step when its page changes. What was placed in another room is
	# moved into this one first, where the page showed it.
	var room: Rect2 = BookletLooks.rect_of(fields["room"]) \
		if fields.get("room") is Array and op in PAGE_OPS else Rect2()
	if room.size.x > 0.0:
		own = BookletLooks.rebased(own, room)
	var turn: Dictionary = BookletLooks.turn_at(world, section, step)
	var by: Vector3 = BookletLooks._vector(turn.get("turn", [0, 0, 0]))
	var change: Dictionary = {}
	var words: String = ""
	var target: String = name
	match op:
		"set":
			if str(fields.get("turn", "")) == "usual":
				fields = fields.duplicate()
				var before: Dictionary = BookletLooks.turn_at(world, section, step - 1) \
					if step > 0 else {}
				fields["turn"] = "end" if not before.is_empty() else null
			if fields.has("callout"):
				var unit: String = _attached(at, section)
				if unit.is_empty():
					_take_back(undo)
					return "Step %d puts no sub-assembly on" % number
				undo.append_array(BookletLooks.change(world,
					BookletLooks.definition_of(unit) + "|*", {"callout": fields["callout"]}))
				fields = fields.duplicate()
				fields.erase("callout")
			if fields.has("per_page"):
				undo.append_array(BookletLooks.change(world, BookletLooks.BOOKLET,
					{"per_page": fields["per_page"]}))
				fields = fields.duplicate()
				fields.erase("per_page")
			if fields.has("colours_all"):
				undo.append_array(BookletLooks.change(world, BookletLooks.BOOKLET,
					{"colours_all": fields["colours_all"]}))
				fields = fields.duplicate()
				fields.erase("colours_all")
			change = fields
			words = "set how step %d is printed" % number
		"turn_left", "turn_right":
			by.y = fposmod(by.y + (-45.0 if op == "turn_left" else 45.0) + 180.0, 360.0) - 180.0
			change = {"turn": [by.x, by.y, by.z], "how": str(turn.get("how", "REL"))}
			words = "step %d turned to %d°" % [number, roundi(by.y)]
		"tilt_up", "tilt_down":
			by.x = clampf(by.x + (15.0 if op == "tilt_up" else -15.0), -60.0, 45.0)
			change = {"turn": [by.x, by.y, by.z], "how": str(turn.get("how", "REL"))}
			words = "step %d seen from %d° %s" % [number, absi(roundi(by.x)),
				"higher" if by.x >= 0.0 else "lower"]
		"this_view":
			var seen: Array = BookletLooks.turn_for(camera.global_transform.basis.z) \
				if camera != null else [0.0, 0.0, 0.0]
			change = {"turn": seen, "how": "REL"}
			words = "step %d drawn from this view" % number
		"usual_view":
			var before: Dictionary = BookletLooks.turn_at(world, section, step - 1) \
				if step > 0 else {}
			change = {"turn": "end" if not before.is_empty() else null}
			words = "step %d from the usual angle" % number
		"zoom_in", "zoom_out":
			change = {"zoom": _next_of(BookletLooks.ZOOMS, float(own.get("zoom", 1.0)),
				1 if op == "zoom_in" else -1)}
			words = "step %d zoomed to %sx" % [number, BookletLooks._number(float(change["zoom"]))]
		"bigger", "smaller":
			change = {"size": _next_of(BookletLooks.SIZES, float(own.get("size", 1.0)),
				1 if op == "bigger" else -1)}
			words = "step %d drawn at %sx" % [number, BookletLooks._number(float(change["size"]))]
		"new_page", "alone":
			var page: String = "new" if op == "new_page" else "alone"
			var off: bool = str(own.get("page", "")) == page
			change = {"page": null if off else page}
			words = ("step %d " % number) + ("back with the steps before it" if off
				else ("starts a new page" if page == "new" else "on a page alone"))
		# pagetools: the page this step starts locked (steps= how many it
		# holds; placed= where each item of it is, Booklet.held_places, as
		# place_pages takes them, kept so a page setup changed after moves
		# nothing on it), or frozen with the page set up as it is now; again
		# undoes it. Unlocked, what was placed stays placed.
		"page_lock":
			var locked: bool = int(own.get("lock", 0)) > 0
			var holds: int = clampi(int(fields.get("steps", 1)), 1, BookletLooks.LOCK_MOST)
			change = {"lock": null if locked else holds}
			if not locked and fields.get("placed") is Array:
				undo.append_array(_placed_undo(fields["placed"]))
			words = ("the page step %d starts unlocked" % number) if locked \
				else Language.count(holds, "the page step %d starts locked: nothing on it moves, and it holds "
					+ "%d step by count (a step put in or taken out among them changes which)",
					"the page step %d starts locked: nothing on it moves, and it holds %d steps by "
					+ "count (a step put in or taken out among them changes which)") % [number, holds]
		"page_freeze":
			var frozen: bool = own.get("freeze") is Dictionary
			change = {"freeze": null if frozen else {"sheet": BookletLooks.frozen_of(BookletSheet.of(world))}}
			words = "the page step %d starts %s" % [number, "no longer frozen: it takes the booklet's page setup"
				if frozen else "frozen: it keeps its margins, colours, header, footer and step numbers as they are now"]
		"parts":
			var shown: bool = bool(own.get("parts", true))
			change = {"parts": not shown}
			# Said as what was done, as the history's other words are ("laid 3
			# bricks"): "Undid: step 1's parts list left off" read as nothing a
			# person says (uxaudit5).
			words = "%s step %d's parts list" % ["hid" if shown else "showed", number]
		"callout":
			var unit: String = _attached(at, section)
			if unit.is_empty():
				_take_back(undo)
				return "Step %d puts no sub-assembly on" % number
			var on: bool = BookletLooks.callout_on(world, unit)
			target = BookletLooks.definition_of(unit) + "|*"
			change = {"callout": not on}
			words = "the %s built %s" % [BookletLooks.definition_of(unit),
				"on pages of its own" if on else "in a callout box"]
		"guide":
			# A guide on every page of the booklet (BookletLooks "guides"),
			# dragged from the page editor's ruler: axis= "x" (upright, at x
			# mm) or "y"; at= where it goes, null to take it off; was= where
			# it was, to move one.
			var axis: String = str(fields.get("axis", ""))
			if not axis in ["x", "y"]:
				_take_back(undo)
				return "A guide is upright (axis x) or across (axis y)"
			var kept: Dictionary = BookletLooks.guides(world)
			var lines: Array = kept[axis]
			if fields.get("was") != null:
				var nearest: int = -1
				for index: int in lines.size():
					if absf(float(lines[index]) - float(fields["was"])) < 0.6 and (nearest < 0
							or absf(float(lines[index]) - float(fields["was"]))
							< absf(float(lines[nearest]) - float(fields["was"]))):
						nearest = index
				if nearest >= 0:
					lines.remove_at(nearest)
			var page: Vector2 = BookletSheet.of(world).size()
			var most: float = page.x if axis == "x" else page.y
			if fields.get("at") != null and float(fields["at"]) >= 0.0 and float(fields["at"]) <= most:
				lines.append(snappedf(float(fields["at"]), 0.1))
				words = "a guide %s at %s mm" % ["upright" if axis == "x" else "across",
					BookletLooks._number(snappedf(float(fields["at"]), 0.1))]
			else:
				words = "a guide taken off"
			target = BookletLooks.BOOKLET
			change = {"guides": kept}
		"per_page":
			var most: int = int(BookletLooks.booklet(world).get("per_page", 0))
			var next: int = int({0: 1, 1: 2, 2: 4, 4: 0}.get(most, 0))
			target = BookletLooks.BOOKLET
			change = {"per_page": next}
			words = "steps a page: %s" % ("as they fit" if next == 0 else str(next))
		"highlight":
			var on: bool = BookletLooks.highlight_on(world)
			if fields.has("highlight"):
				on = not bool(fields["highlight"])
			target = BookletLooks.BOOKLET
			change = {"highlight": not on}
			words = "the parts each step adds %s" % ("not outlined" if on else "outlined")
		"place":
			# An item of the step's page where it was dragged, in page mm
			# (BookletLooks "place"); at= null puts it back as laid out.
			var item: String = str(fields.get("item", ""))
			if not BookletLooks.ITEMS.has(item):
				_take_back(undo)
				return "The items of a step's page are %s" % ", ".join(BookletLooks.ITEMS.keys())
			var place: Dictionary = (own.get("place", {}) as Dictionary).duplicate(true)
			var spot: Variant = fields.get("at")
			if spot is Array and (spot as Array).size() >= int(BookletLooks.ITEMS[item]):
				var kept: Array = []
				for n: int in int(BookletLooks.ITEMS[item]):
					kept.append(snappedf(float(spot[n]), 0.1))
				place[item] = kept
				words = "step %d's %s at %s, %s mm" % [number, item,
					BookletLooks._number(kept[0]), BookletLooks._number(kept[1])]
			else:
				place.erase(item)
				words = "step %d's %s laid out by the booklet again" % [number, item]
			change = {"place": place}
		"text", "image":
			# Words, or a picture, put on the step's page (BookletLooks "notes").
			var notes: Array = (own.get("notes", []) as Array).duplicate(true)
			var given: Array = fields.get("at", []) if fields.get("at") is Array else []
			var spot: Array = []
			for n: int in 4:
				spot.append(snappedf(float(given[n]), 0.1) if n < given.size()
					else [20.0, 150.0, 80.0, 12.0][n])
			if op == "text":
				var said: String = str(fields.get("text", "")).strip_edges()
				if said.is_empty():
					_take_back(undo)
					return "Say the words to put on the page"
				notes.append({"text": said, "at": spot,
					"size": clampf(float(fields.get("size", 4.0)), 1.5, 40.0)})
				words = "words put on step %d's page" % number
			else:
				var data: String = str(fields.get("data", ""))
				if data.is_empty():
					_take_back(undo)
					return "A picture to put on the page"
				# Into the booklet's HTML as it is: a PNG or a JPEG in base64 only.
				var kind: String = BookletLooks.picture_kind(data)
				if kind.is_empty():
					_take_back(undo)
					return "A page's picture is a PNG or a JPEG, in base64"
				var pictures: Dictionary = BookletLooks.images(world).duplicate()
				var made: int = pictures.size() + 1
				var file: String = ""
				while file.is_empty() or pictures.has(file):
					file = "%s%d.%s" % [BookletLooks.IMAGE_PREFIX, made,
						"png" if kind == "png" else "jpg"]
					made += 1
				pictures[file] = data
				undo.append_array(BookletLooks.set_images(world, pictures))
				notes.append({"image": file, "at": spot})
				words = "a picture put on step %d's page" % number
			change = {"notes": notes}
		"name":
			# stepnames: what the step is called, beside its number on the
			# timeline, in Build it and in the booklet (BookletLooks "name");
			# name= the words, "" to take it off.
			var named: String = BookletLooks.name_of(fields.get("name", ""))
			change = {"name": named if not named.is_empty() else null}
			# Quoted as a motion's name is (Motions.quoted), kept as written in
			# every language. A callout's step is said as the timeline numbers
			# it, and a sub-model placed more than once has one set of steps,
			# so its name is every copy's: said, with how many (snreview F4,
			# F5, F8).
			var quoted: String = Motions.quoted(named)
			var copies: int = BookletLooks.copies_of(world, section, skip)
			var whose: String = Instructions._name_of(section)
			if at.in_callout():
				words = ("step %d's callout step %d named %s" % [number, at.callout_step, quoted]) \
					if not named.is_empty() \
					else "step %d's callout step %d's name taken off" % [number, at.callout_step]
			else:
				words = ("step %d named %s" % [number, quoted]) if not named.is_empty() \
					else "step %d's name taken off" % number
			if copies > 1:
				words += ", in each of the %d copies of the %s" % [copies, whose]
				Language.keep_name(whose)
			if not named.is_empty():
				Language.keep_name(quoted)
		"sign":
			# The turn sign taken off the step, or put back (BookletLooks
			# "sign"); sign= says which, else it turns over.
			var shown: bool = bool(own.get("sign", true))
			if fields.has("sign"):
				shown = not bool(fields["sign"])
			change = {"sign": not shown}
			words = "step %d's turn sign %s" % [number, "taken off" if shown else "put back"]
		"arrow":
			# An arrow drawn on the step's page (BookletLooks "arrows"): at= [x1,
			# y1, x2, y2] or with a bend [..., bx, by], colour=, width=.
			var given: Array = fields.get("at", []) if fields.get("at") is Array else []
			if given.size() < 4:
				_take_back(undo)
				return "An arrow needs where it starts and where it points: x1, y1, x2, y2 in mm"
			var arrows: Array = (own.get("arrows", []) as Array).duplicate(true)
			var arrow: Dictionary = _arrow_of(given, str(fields.get("colour", "red")),
				float(fields.get("width", 0.9)))
			arrows.append(arrow)
			change = {"arrows": arrows}
			words = "%s drawn on step %d's page" % [BookletLooks.arrow_said(arrow), number]
		"arrow_edit":
			# One of the arrows on the step's page moved, bent, straightened,
			# recoloured, made wider or narrower, or taken off: index= which.
			var arrows: Array = (own.get("arrows", []) as Array).duplicate(true)
			var index: int = int(fields.get("index", -1))
			if index < 0 or index >= arrows.size():
				_take_back(undo)
				return "Step %d's page has %d arrows of its own" % [number, arrows.size()]
			var arrow: Dictionary = arrows[index]
			if bool(fields.get("remove", false)):
				arrows.remove_at(index)
				words = "an arrow taken off step %d's page" % number
			else:
				var points: Array = fields["at"] if fields.get("at") is Array \
					and (fields["at"] as Array).size() >= 4 else arrow["at"]
				arrow = _arrow_of(points, str(fields.get("colour", arrow.get("colour", "red"))),
					float(fields.get("width", arrow.get("width", 0.9))))
				arrows[index] = arrow
				words = "step %d's arrow now %s" % [number, BookletLooks.arrow_said(arrow)]
			change = {"arrows": arrows}
		"note":
			# One of the words or pictures on the step's page moved, resized,
			# reworded or taken off: index= which.
			var notes: Array = (own.get("notes", []) as Array).duplicate(true)
			var index: int = int(fields.get("index", -1))
			if index < 0 or index >= notes.size():
				_take_back(undo)
				return "Step %d's page has %d of its own words and pictures" % [number, notes.size()]
			var note: Dictionary = notes[index]
			if bool(fields.get("remove", false)):
				notes.remove_at(index)
				words = "%s taken off step %d's page" % ["words" if note.has("text") else "a picture",
					number]
				if note.has("image"):
					var pictures: Dictionary = BookletLooks.images(world).duplicate()
					pictures.erase(str(note["image"]))
					undo.append_array(BookletLooks.set_images(world, pictures))
			else:
				if fields.get("at") is Array and (fields["at"] as Array).size() >= 4:
					note["at"] = (fields["at"] as Array).slice(0, 4).map(
						func(value: Variant) -> float: return snappedf(float(value), 0.1))
				if fields.has("text") and note.has("text"):
					note["text"] = str(fields["text"]).strip_edges()
				if fields.has("size") and note.has("text"):
					note["size"] = clampf(float(fields["size"]), 1.5, 40.0)
				# Turned about its middle and faded, as Studio's page objects are.
				for field: String in ["turn", "opacity"]:
					if fields.has(field):
						note[field] = snappedf(BookletLooks.turn_of({"turn": fields[field]}), 0.1) \
							if field == "turn" else snappedf(BookletLooks.opacity_of(
								{"opacity": fields[field]}), 0.01)
						if note[field] == (0.0 if field == "turn" else 1.0):
							note.erase(field)
				words = "step %d's %s changed" % [number, "words" if note.has("text") else "picture"]
				if fields.has("turn"):
					words = "step %d's %s turned to %s°" % [number, "words" if note.has("text")
						else "picture", BookletLooks._number(BookletLooks.turn_of(note))]
				elif fields.has("opacity"):
					words = "step %d's %s at %d%% opacity" % [number, "words" if note.has("text")
						else "picture", roundi(BookletLooks.opacity_of(note) * 100.0)]
			change = {"notes": notes}
		_:
			_take_back(undo)
			return "No booklet edit called %s" % op
	if room.size.x > 0.0:
		var any: bool = false
		for field: String in ["place", "notes", "arrows"]:
			if not change.has(field) and own.has(field):
				change[field] = own[field]
			var now: Variant = change.get(field)
			if (now is Dictionary or now is Array) and not now.is_empty():
				any = true
		change["panel"] = own.get("panel", BookletLooks.said_rect(room)) if any else null
	if not change.is_empty():
		undo.append_array(BookletLooks.change(world, target, change))
	undo = AuthorSteps.squash(undo)
	if undo.is_empty():
		return "Step %d is printed as it was" % number
	builder.record(undo, words)
	store.adopt()
	store.touch()
	steps.refresh(number, at.callout_step)
	# Seen as the booklet will draw it.
	if camera != null and (op.begins_with("turn") or op.begins_with("tilt")
			or op == "usual_view" or op == "set" and fields.has("turn")):
		var now: Dictionary = BookletLooks.turn_at(world, section, step)
		camera.look_from(BookletLooks.direction(now) if not now.is_empty()
			else BookletStudio.FRONT)
	# The history keeps the words as Undo says them after its own ("Undid:
	# hid step 1's parts list", polish6); the status line, the page editor
	# and a session hear them as a sentence ("Hid step 1's parts list"),
	# found in every language under the history's entry (Language).
	return _as_sentence(words)


## [param words] as the status line says a line: its first letter raised. A
## booklet look's words are written as the history keeps them and raised here,
## where a step edit's are written as sentences and lowered for the history
## ([method _history_words]): a look's words often start with a value ("hid
## step 1's parts list", an arrow's colour), which only a raise at the end
## reaches.
static func _as_sentence(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


# -- pagesetup: the booklet's page set up ----------------------------------

## Build, Booklet page, Page setup…: the dialog, made the first time.
var _page_setup_dialog: Node = null


func open_page_setup() -> void:
	if read_only:
		bar.say("This model is open to look at, not to change")
		return
	_page_setup().call("open")


## The page setup, made the first time: under the studio's frame it is the
## Booklet panel's Page setup section, the booklet's page big beside it
## (uxaudit5 #1); on a phone, and in a window with no Booklet panel, a dialog.
func _page_setup() -> Node:
	if _page_setup_dialog == null:
		_page_setup_dialog = Later.make(&"PageSetupDialog")
		_page_setup_dialog.set("shell", self)
		add_child(_page_setup_dialog)
		var steps: StepsBar = app.get("_steps") as StepsBar
		if steps != null and steps.setup_section != null and app.has_method(&"open_booklet_on"):
			_page_setup_dialog.set("section", steps.setup_section)
			_page_setup_dialog.set("show_section", func() -> void: app.call("open_booklet_on", "setup"))
			_page_setup_dialog.set("leave_section", func() -> void: steps.show_section("step"))
	return _page_setup_dialog


## The Booklet panel's Page setup section chosen ([param shown]) or left
## (StepsBar.show_section): its fields made in it and filled, or the words
## typed there and not yet entered set.
func page_setup_shown(shown: bool) -> void:
	if shown:
		_page_setup().call("embed")
	elif _page_setup_dialog != null:
		_page_setup_dialog.call("section_left")


## The booklet's page set up (Page setup…, or page_setup over MCP):
## [param fields] as BookletSheet.change takes them; "usual" true for the
## booklet's own page; "style" a style kept by that name, its page given
## whole; "picture_data" (base64) a picture behind every page, "picture"
## its name, or "picture" "" to take it off; "save_as" a name to keep the
## page as a style for another model; "remove_style" a style's name, taken
## away (the models given it keep their page). One undo, saved with the
## model. Returns what was done, or why nothing was. (booklook) The cover's
## picture of the person's own the same: "cover_picture_data", its name
## "cover_picture", "" for the model drawn; and the words and colours
## BookletSheet.change takes.
func page_setup(fields: Dictionary) -> String:
	if read_only:
		return "This model is open to look at, not to change"
	# The whole call is checked before anything is done: a style taken away
	# by a call refused for another field stayed gone (ps2review).
	var gone: String = str(fields.get("remove_style", "")).strip_edges()
	if fields.has("remove_style") and not BookletSheet.styles().has(gone):
		var left: Array = BookletSheet.styles().keys()
		left.sort()
		return "no page style is called \"%s\"" % gone \
			+ ("; kept: %s" % ", ".join(left) if not left.is_empty() else "")
	if fields.has("save_as") and str(fields["save_as"]).strip_edges().is_empty():
		return "a style needs a name"
	if fields.has("remove_style") and fields.size() == 1:
		var failed: String = BookletSheet.remove_style(gone)
		return failed if not failed.is_empty() else "the page style \"%s\" removed" % gone
	var was: BookletSheet = BookletSheet.of(world)
	var sheet: BookletSheet = BookletSheet.of(world)
	var pictures: Dictionary = BookletLooks.images(world).duplicate()
	var given: Dictionary = fields.duplicate()
	# Never set up, it shows the style chosen for new booklets
	# (BookletSheet.for_new): that style is given first, its pictures with
	# it, so what changes is the page it showed and the model keeps it.
	var own_page: Variant = BookletLooks.booklet(world).get("sheet")
	if not bool(given.get("usual", false)) and not given.has("style") \
			and not (own_page is Dictionary and not (own_page as Dictionary).is_empty()) \
			and BookletSheet.for_new() != null:
		given["style"] = BookletSheet.for_new_name()
	var words: String = ""
	if bool(given.get("usual", false)):
		# The booklet's own look; the model's own title and the line under
		# it stay, as they do when a style is given (BookletSheet.OWN).
		sheet = BookletSheet.new()
		for field: String in BookletSheet.OWN:
			sheet.set(field, was.get(field))
		words = "the booklet's own page"
	var style_lost: bool = false
	if given.has("style"):
		var name: String = str(given["style"])
		var style: Dictionary = BookletSheet.style(name)
		if style.is_empty():
			var styles: Array = BookletSheet.styles().keys()
			styles.sort()
			return ("no page style is called \"%s\"; kept: %s" % [name, ", ".join(styles)]) \
				if not styles.is_empty() else "no page style is kept yet: save_as= keeps this page as one"
		sheet = BookletSheet.new()
		# A style is a look: the model's own title and the line under it stay.
		for field: String in BookletSheet.OWN:
			sheet.set(field, was.get(field))
		style_lost = bool(style.get("picture_lost", false)) or bool(style.get("cover_lost", false))
		for kept: Array in [["picture", "picture_data"], ["cover_picture", "cover_picture_data"]]:
			if style.has(kept[1]) and style.has(kept[0]):
				pictures[str(style[kept[0]])] = str(style[kept[1]])
			else:
				style.erase(kept[0])
			style.erase(kept[1])
		style.erase("picture_lost")
		style.erase("cover_lost")
		sheet.change(style)
		words = "the page style \"%s\"" % name
	# A picture given under a name the file has another page's picture by
	# (a sub-model's page, a later build's words kept as written): one of its
	# own. Up to metalines the model's new picture behind its pages took the
	# name, and the sub-model's pages showed it at the next open, their own
	# lost (booklook2).
	var others: PackedStringArray = store.pictures_in_file() if store != null else PackedStringArray()
	if given.has("picture_data"):
		var named: String = str(given.get("picture", BookletSheet.PICTURE_NAME + ".jpg")).to_lower()
		if not named.begins_with(BookletLooks.IMAGE_PREFIX):
			named = BookletSheet.PICTURE_NAME + "." + named.get_extension()
		named = BookletSheet.free_name(named, others, [was.picture, was.cover_picture])
		pictures[named] = str(given["picture_data"])
		given["picture"] = named
	# booklook: the cover's picture of the person's own, named as it is.
	if given.has("cover_picture_data"):
		var named: String = str(given.get("cover_picture", BookletSheet.COVER_NAME + ".jpg")).to_lower()
		named = BookletSheet.COVER_NAME + "." + ("png" if named.get_extension() == "png" else "jpg")
		named = BookletSheet.free_name(named, others, [was.picture, was.cover_picture])
		pictures[named] = str(given["cover_picture_data"])
		given["cover_picture"] = named
	for field: String in ["usual", "style", "save_as", "picture_data", "remove_style",
			"cover_picture_data"]:
		given.erase(field)
	var wrong: String = sheet.change(given)
	if not wrong.is_empty():
		return wrong
	# The picture its file names and does not carry stays named, as the file
	# had it, until another is chosen or it is taken off (BookletSheet.of).
	var still_missing: bool = was.missing and sheet.picture == was.picture \
		and not pictures.has(sheet.picture)
	if not sheet.picture.is_empty() and not pictures.has(sheet.picture) and not still_missing:
		return "there is no picture called %s: picture_data= gives one" % sheet.picture
	# Behind every page of the booklet's HTML as it is: a PNG or a JPEG in base64 only.
	if pictures.has(sheet.picture) and BookletLooks.picture_kind(str(pictures[sheet.picture])).is_empty():
		return "the picture behind the pages is a PNG or a JPEG, in base64"
	# The cover's the same (booklook).
	var cover_missing: bool = was.cover_missing and sheet.cover_picture == was.cover_picture \
		and not pictures.has(sheet.cover_picture)
	if not sheet.cover_picture.is_empty() and not pictures.has(sheet.cover_picture) \
			and not cover_missing:
		return "there is no picture called %s: cover_picture_data= gives one" % sheet.cover_picture
	if pictures.has(sheet.cover_picture) \
			and BookletLooks.picture_kind(str(pictures[sheet.cover_picture])).is_empty():
		return "the cover's picture is a PNG or a JPEG, in base64"
	# The picture that was behind the pages, gone with them; the cover's too.
	# One the page still names (a later build's words kept unread name it)
	# stays: up to 2026-11-07 any but the page's own two went (blreview).
	var named: Array[String] = BookletSheet.pictures_named(sheet.said())
	for name: String in [was.picture, was.cover_picture]:
		if not name.is_empty() and not name in named:
			pictures.erase(name)
	for name: String in pictures.keys():
		if (name.begins_with(BookletSheet.PICTURE_NAME) or name.begins_with(BookletSheet.COVER_NAME)) \
				and not name in named:
			pictures.erase(name)
	var also := PackedStringArray()
	# Words longer than a line holds, said: cut in silence, a footer lost its
	# end unseen (blreview, 2026-11-07).
	for field: String in BookletSheet.TEXTS:
		if given.has(field) and BookletSheet.cut(given[field]):
			also.append("the %s cut to %d letters" % [field.replace("_", " "), BookletSheet.TEXT_MOST])
	if fields.has("remove_style"):
		var failed: String = BookletSheet.remove_style(gone)
		if not failed.is_empty():
			return failed
		also.append("the page style \"%s\" removed" % gone)
	var undo: Array = BookletLooks.set_images(world, pictures)
	undo.append_array(BookletLooks.change(world, BookletLooks.BOOKLET, {"sheet": sheet.said()}))
	undo = AuthorSteps.squash(undo)
	if style_lost:
		also.append("the style's picture could not be read, so the page has none")
	if fields.has("save_as"):
		var keeping: String = str(fields["save_as"]).strip_edges()
		var replaced: bool = BookletSheet.styles().has(keeping)
		var failed: String = BookletSheet.save_style(keeping, sheet, str(pictures.get(sheet.picture, "")),
			str(pictures.get(sheet.cover_picture, "")))
		also.append(failed if not failed.is_empty() else "kept as the page style \"%s\"%s"
			% [keeping, " in place of the one kept by that name" if replaced else ""])
	# Frozen pages keep their own (pagetools): said, so a session knows why
	# a page did not change with the rest (ptreview N6).
	var frozen: int = world.step_looks.values().filter(func(look: Variant) -> bool:
		return look is Dictionary and (look as Dictionary).get("freeze") is Dictionary).size()
	if frozen > 0:
		also.append(Language.count(frozen, "%d frozen page keeps its own", "%d frozen pages keep their own")
			% frozen)
	var tail: String = ("; " + "; ".join(also)) if not also.is_empty() else ""
	if undo.is_empty():
		return "the page is as it was: %s%s" % [BookletSheet.of(world).words(), tail]
	var said: String = "page set up%s: %s" % [(" as " + words) if not words.is_empty() else "",
		BookletSheet.of(world).words()]
	builder.record(undo, said)
	store.touch()
	if tail.contains(" cut to "):
		bar.say(said + tail)
	return said + tail


## Many steps' pages laid out at once, as one undo: the page editor's
## Apply to later pages and edit_booklet's follow= (PageEditor
## .later_layout). [param placed] is [[step, place, room]]: what the step
## has placed, {item: [x, y, ...]} as "place" keeps it, in place of what it
## had, in its room on its page now ([x, y, w, h]), where its own words,
## pictures and arrows are moved to first, as change_look moves them.
func place_pages(placed: Array, words: String) -> String:
	if read_only:
		return "This model is open to look at, not to change"
	# A step a lock holds is passed by, as change_look refuses it (ptfix).
	var free: Array = []
	var passed: Array = []
	# Typed on both sides: an untyped [] for none stopped Apply to later pages
	# with a script error whenever no page was locked (booklet_later, 12-07).
	var plan: Array[Instructions.Step] = Instructions.plan(world, library, store.scenery, {}, true) \
		if BookletLooks.any_lock(world) else ([] as Array[Instructions.Step])
	for one: Array in placed:
		var where: Array = _step_at(one[0])
		var start: int = BookletLooks.held_by(world, plan, BookletLooks.key(BookletLooks.definition_of(
			str(where[0])), int(where[1]))) if not plan.is_empty() and int(where[1]) >= 0 else 0
		if start > 0:
			if not start in passed:
				passed.append(start)
			continue
		free.append(one)
	var undo: Array = _placed_undo(free)
	var first: int = (free[0][0] as Instructions.Step).number if not free.is_empty() else -1
	undo = AuthorSteps.squash(undo)
	# Steps listed, not counted: each sentence its own entry.
	var tail: String = (Language.count(passed.size(), "; the locked page of step %s passed by",
		"; the locked pages of steps %s passed by") % ", ".join(PackedStringArray(passed.map(
			func(start: int) -> String: return str(start))))) if not passed.is_empty() else ""
	if undo.is_empty():
		return "the pages were laid out so already" + tail
	builder.record(undo, words)
	store.adopt()
	store.touch()
	(app.get("_steps") as StepsBar).refresh(first)
	return words + tail


## [param placed] ([[step, place, room]], as [method place_pages] takes
## it) as the looks' changes, each step's own words, pictures and arrows
## moved into its room first: their undo.
func _placed_undo(placed: Array) -> Array:
	var undo: Array = []
	for one: Array in placed:
		var where: Array = _step_at(one[0])
		if int(where[1]) < 0:
			continue
		var section: String = str(where[0])
		var step: int = int(where[1])
		var room: Rect2 = BookletLooks.rect_of(one[2])
		var own: Dictionary = BookletLooks.rebased(BookletLooks.of(world, section, step), room)
		var change: Dictionary = {"place": one[1], "notes": own.get("notes"),
			"arrows": own.get("arrows")}
		var any: bool = not (one[1] as Dictionary).is_empty() or own.has("notes") or own.has("arrows")
		change["panel"] = BookletLooks.said_rect(room) if any else null
		undo.append_array(BookletLooks.change(world,
			BookletLooks.key(BookletLooks.definition_of(section), step), change))
	return undo


## Why [param op] (change_look's) may not change the step whose look is
## [param name] (step [param number]), "" when it may: a lock holds its
## page (BookletLooks.held_by) and the edit is one HELD_OPS names, or a
## "set" of any HELD_FIELDS. Unlocking and freezing are the first step's
## own. Planned only when a page of the model is locked.
func _held_refusal(op: String, name: String, number: int, fields: Dictionary) -> String:
	var changes: bool = op in HELD_OPS or op == "set" and fields.keys().any(
		func(field: Variant) -> bool: return str(field) in HELD_FIELDS)
	if not changes or not BookletLooks.any_lock(world):
		return ""
	var start: int = BookletLooks.held_by(world, Instructions.plan(world, library, store.scenery, {},
		true), name)
	if start <= 0 or op in ["page_lock", "page_freeze"] and start == number:
		return ""
	return "The page step %d starts is locked: unlock it first" % start


## An arrow as a look keeps it: its points to a tenth of a mm (a bend kept
## only where it bends the line by a millimetre or more), its colour one a
## booklet uses and its width the nearest it comes in.
static func _arrow_of(at: Array, colour: String, width: float) -> Dictionary:
	var numbers: Array = []
	for n: int in mini(at.size() - at.size() % 2, (BookletLooks.MOST_BENDS + 2) * 2):
		numbers.append(snappedf(float(at[n]), 0.1))
	var points: Array = BookletLooks.arrow_points({"at": numbers})
	if not points.is_empty():
		# A bend within a millimetre of the line between its neighbours bends
		# nothing: dragged back straight, it is gone.
		var bends: Array = []
		var through: Array = [points[0]] + (points[2] as Array) + [points[1]]
		for index: int in range(1, through.size() - 1):
			var before: Vector2 = bends[-1] if not bends.is_empty() else through[0]
			var bend: Vector2 = through[index]
			if bend.distance_to(Geometry2D.get_closest_point_to_segment(bend, before,
					through[index + 1])) >= 1.0:
				bends.append(bend)
		numbers = BookletLooks.arrow_at([points[0], points[1], bends])
	return {"at": numbers, "colour": colour.to_lower() if BookletLooks.ARROW_COLOURS.has(colour.to_lower())
		else "red", "width": BookletLooks.arrow_width(width)}


## An edit's first half put back when its second is refused: a model given
## the worked-out steps to be edited, and then not edited, keeps none.
func _take_back(undo: Array) -> void:
	for index: int in range(undo.size() - 1, -1, -1):
		builder._apply(undo[index])


## The next of [param values] after [param now], up or down, kept at the ends.
static func _next_of(values: Array[float], now: float, by: int) -> float:
	var at: int = 0
	for index: int in values.size():
		if values[index] <= now + 0.001:
			at = index
	if by < 0 and values[at] < now - 0.001:
		return values[at]
	return values[clampi(at + by, 0, values.size() - 1)]


## The sub-assembly step [param at] puts on, as a path inside [param
## section], or "".
func _attached(at: Instructions.Step, section: String) -> String:
	return BookletLooks.attached(world, at, section)


static func _parts(count: int) -> String:
	return "1 part" if count == 1 else "%d parts" % count


## Edit, Next step: what was put down in [param level] since its last step
## made a step, one undo, said with its number as the timeline counts it.
## [param as_shown], the timeline's New step with nothing selected ("end"):
## a model with no steps of its own keeps the worked-out ones the timeline
## shows, made its own first in the same undo as any step edit does
## (AuthorSteps.ensure); Next step's E made every part of it one step.
func _close_step(level: String, skip: Dictionary, as_shown: bool = false) -> String:
	var undo: Array = AuthorSteps.ensure(world, library, skip) \
		if as_shown and not AuthorSteps.any(world, skip) else []
	var ensured: Dictionary = Assemblies.ensured(world, undo)
	undo.append_array(AuthorSteps.close_step(world, level, skip))
	# Numbered as the timeline numbers it, read off the plan: the count of
	# the level's own steps is another list's number once a sub-model is
	# built in steps of its own among them (stepsto).
	var planned: Array[Instructions.Step] = Instructions.plan(world, library, skip, {}, true)
	var closed: Array = []
	for entry: Dictionary in undo:
		if entry.has("brick"):
			closed.append(int(entry["brick"]))
	var now: Array = numbers_of(planned, closed) if not closed.is_empty() and ensured.is_empty() \
		else _section_numbers(planned, level)
	var made: int = int(now[1]) if not now.is_empty() else 0
	if undo.is_empty():
		return ("Step %d is done: the next part starts step %d" % [made, made + 1]) \
			if made > 0 else "Put a part down first: a step is the parts put down since the last"
	var words: String = "Step %d: %s; the next part starts step %d" % [made,
		_parts(closed.size()), made + 1] if ensured.is_empty() \
		else "Step %d is done: the next part starts step %d" % [made, made + 1]
	builder.record(undo, _history_words(words))
	# A step done: a quiet chime (FeelEvents).
	FeelEvents.fire(FeelEvents.DONE, {"step": made})
	# The worked-out steps made the model's own, its copies' with them, as
	# change_steps keeps them.
	if not ensured.is_empty():
		builder.last_step()["ensured"] = ensured
		if assemblies != null:
			var count: int = (builder.last_step().get("steps", []) as Array).size()
			assemblies.after_edit()
			if (builder.last_step().get("steps", []) as Array).size() != count:
				planned = Instructions.plan(world, library, skip, {}, true)
	store.adopt()
	store.touch()
	(app.get("_steps") as StepsBar).refresh(-1, 0, planned)
	return words


## Why a step edit, or a step's look, waits: parts in hand. Picked up off the
## model they are in no step, and put down they take the step they were
## lifted from, which an edit made meanwhile has numbered again or taken
## off; and any edit kept while they are held leaves Escape nothing to put
## back. Plan steps asked over MCP while the person held a part put it down
## alone in a step, every other part planned after it, and marked the steps
## as the person's (sk2review F2). The same for the timeline, the keys and
## every session's tool, as all come here. "" when nothing is held.
func _steps_wait() -> String:
	# Parts lifted off the model into hand (X over a figure, a selection
	# picked up) are the model's, each in its step where it stood
	# (Builder._take_into_hand), but are being moved: steps planned now would
	# be planned with them where they stood, not where they go. So a step
	# edit waits for the move, as it waits for a copy in hand.
	if builder != null and (builder.is_carrying() or builder.holds_lifted_figure()):
		return "The parts in hand are in no step: put them down, or press Escape, first"
	return ""


## The model's steps worked out afresh from the model as it is, its own taken
## off, as a model nobody gave steps has them: the timeline's Plan steps and
## edit_steps "plan", one undo (AuthorSteps.cleared). A model opens in the
## steps its file was saved in, and is planned again only when asked, here
## (stepkeep2); a save writes the steps worked out then. Not someone else's
## file, whose author's steps are kept as they made them.
##
## A step with a look of its own (a name, notes, a page, a zoom, a turn) keeps
## it with its parts: the worked-out steps are given to the model in place of
## its own (AuthorSteps.adopt_plan), still whoever's they were
## (BrickWorld.steps_own: a step named made them the person's, saved with
## AUTHORED_STEPS, so another program, an older build and Into this model
## keep each name on its step), and each look goes to the step most of its
## parts went to (BookletLooks.carried). Up to sk2fix every one went without a word, and
## after a save was lost (sk2review F5). Where two such steps' parts come to
## share one step, one name and page stand: with [param ask] (the person's
## press) that is asked first, how many said, and else said after.
func _plan_again(skip: Dictionary, ask: bool = false) -> String:
	if store._live_source() != null:
		return "These are the steps of the file's author, kept as they made them"
	if not AuthorSteps.any(world, skip):
		return "The steps are worked out already, from the model as it is"
	var was: Dictionary = world.step_looks.duplicate(true)
	var whose: bool = world.steps_own
	var own: int = BookletLooks.own_count(was)
	# Every step's look, a turn too: nothing where no step has one.
	var looked: Dictionary = BookletLooks.items_by_step(world, skip)
	var undo: Array = AuthorSteps.cleared(world, skip)
	if not looked.is_empty():
		undo.append_array(AuthorSteps.adopt_plan(world, library, skip))
		undo.append_array(BookletLooks.carried(world, was, looked, skip))
		if world.steps_own != whose:
			undo.append({"undo": "stepsown", "own": world.steps_own})
			world.steps_own = whose
		# Applied in the order kept, each part's first entry is its step
		# before the press (AuthorSteps.squash); and none where the press
		# changed nothing, as a second press does.
		undo = AuthorSteps.squash(undo, world).filter(func(entry: Dictionary) -> bool:
			match str(entry["undo"]):
				"stepsown":
					return bool(entry["own"]) != world.steps_own
				"steplooks":
					return entry["looks"] != world.step_looks
			return true)
	if undo.is_empty():
		return AS_THEY_WERE
	var shared: int = own - BookletLooks.own_count(world.step_looks)
	if shared > 0 and ask:
		_take_back(undo)
		_ask_plan(shared, own)
		return ""
	var words: String = "Worked the steps out again from the model as it is"
	if shared > 0:
		words = ("Worked the steps out again from the model as it is: %d of the %d steps with "
			+ "a name, notes or a page of their own share a step with another now, where one "
			+ "name and page stand") % [shared, own]
	elif own > 0:
		words = "Worked the steps out again from the model as it is, each step's name, notes and page with its parts"
	builder.record(undo, _history_words(words))
	store.adopt()
	store.touch()
	(app.get("_steps") as StepsBar).replan()
	return words


## Plan steps' question while it is up.
var _plan_asked: BwDialog


## Plan steps, pressed where [param shared] of the [param own] steps with a
## look of their own would share a step with another: asked first, and done
## only on Plan steps (Cancel changes nothing). One undo takes it back, so
## it is the primary, not a danger answer.
func _ask_plan(shared: int, own: int) -> void:
	if _plan_asked != null:
		return
	_plan_asked = BwDialog.create(self, tr("Plan steps"),
		tr("%d of the %d steps with a name, notes or a page of their own "
		+ "would share a step with another, where one name and page stand: their notes are "
		+ "kept. One undo brings them back.") % [shared, own], tr("Plan steps"), tr("Cancel"))
	var answer: BwDialog.Result = await _plan_asked.ask()
	_plan_asked = null
	if answer == BwDialog.Result.PRIMARY:
		bar.say(change_steps("plan", [], null))


## Where the timeline's step is among the author's: [section, step], or
## ["", -1]. Read off its first part when it was a worked-out step, which
## giving the model its steps has just made one of the author's.
func _step_at(at: Instructions.Step) -> Array:
	if at == null:
		return ["", -1]
	# Read off its parts as they are now: giving the model's new parts their
	# steps (AuthorSteps.ensure) numbers the steps again where a step's parts
	# were all taken off, and the number the timeline had was the next step's.
	if at.authored_step >= 0 and not at.brick_ids.is_empty():
		var own: BrickWorld.Brick = world.get_brick(at.brick_ids[0])
		if own != null and own.step >= 0 \
				and AuthorSteps.home(world, Assemblies.path_of(own)) == at.authored_in:
			return [at.authored_in, own.step]
	if at.authored_step >= 0:
		var unit: String = BookletLooks.attached(world, at, at.authored_in)
		if not unit.is_empty() and world.unit_steps.has(unit):
			return [at.authored_in, int(world.unit_steps[unit])]
		return [at.authored_in, at.authored_step]
	var ids: PackedInt64Array = at.brick_ids if not at.brick_ids.is_empty() \
		else (at.copies[0] if not at.copies.is_empty() else PackedInt64Array())
	if ids.is_empty():
		return ["", -1]
	var brick: BrickWorld.Brick = world.get_brick(ids[0])
	if brick == null or brick.step < 0:
		return ["", -1]
	# A step that puts a sub-assembly on is a step of the model, where the
	# copy goes on.
	if at.attaches() and at.brick_ids.is_empty():
		var top: String = Assemblies.segments(Assemblies.path_of(brick))[0]
		return ["", int(world.unit_steps.get(top, 0))]
	return [AuthorSteps.home(world, Assemblies.path_of(brick)), brick.step]


## Whether a point is over the shell's own panels rather than the model.
func covers(point: Vector2) -> bool:
	for panel: Control in [_toolbar, inspector, status, outliner, banner, see_inside.bar]:
		if panel != null and panel.is_visible_in_tree() \
				and panel.get_global_rect().has_point(point):
			return true
	return false


## View, Stud directions (StudMap), made the first time something asks for
## it: the command, or a session's view_board studs. Its legend goes over
## the model's top left corner ([member model_area]), shown while it is on.
func _make_stud_map() -> void:
	var map: Node = Later.make(&"StudMap")
	map.world = world
	map.library = library
	map.scenery = store.scenery
	map.say = bar.say
	_stud_map = map
	add_child(map)
	model_area.add_child(map.legend)


## Whether Stud directions is on, asked by the menu without making it.
func _stud_map_on() -> bool:
	return _stud_map != null and _stud_map.on


## View, Connection points: on or off, kept for the next time (ShellPrefs).
func set_joint_marks(on: bool) -> void:
	ShellPrefs.put("joint_marks", on)
	if joint_marks != null:
		joint_marks.set_on(on)
	set_process(on and joint_marks == null)


## The marks (JointMarks) are made the first time a part is in hand with
## them on: their code is not compiled for the first screen (Later), and
## nothing here runs once they are made or while they are off.
func _process(_delta: float) -> void:
	if builder == null or library == null or store == null:
		return
	if builder.has_preview():
		set_process(false)
		var marks: Node3D = Later.make(&"JointMarks")
		marks.builder = builder
		marks.world = world
		marks.library = library
		marks.scenery = store.scenery
		joint_marks = marks
		# In the builder, which a picture puts aside (Picture.aside).
		builder.add_child(marks)


## Sections (SectionsUi over Sections), made the first time something asks
## for them: Suggest sections, Break out, Exploded view, the model tree's
## buttons, a session's suggest_sections. Their 0.1 MB of code was compiled
## before a first visit's window was drawn (leaves, 2026-11-05).
func _make_sections() -> void:
	var found: RefCounted = Later.make(&"Sections")
	found.world = world
	found.library = library
	found.builder = builder
	found.assemblies = assemblies
	found.scenery = store.scenery
	var ui: Node = Later.make(&"SectionsUi")
	ui.shell = self
	ui.sections = found
	_sections = ui
	add_child(ui)
	verbs.drawn_pick = ui.pick_drawn
	outliner.use_sections(ui)


## The section a section's command works on: the sub-assembly chosen in the
## model tree, or the one directly inside the assembly entered that all the
## selected parts are in; "" for none. Asked by the menus and the model
## tree's buttons without making [member sections].
func section_target() -> String:
	var chosen: String = assemblies.selected_assembly()
	if not chosen.is_empty():
		return chosen
	var found: String = ""
	for brick_id: int in builder.selection:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null:
			continue
		var child: String = Assemblies.child_of(assemblies.entered, Assemblies.path_of(brick))
		if child.is_empty() or (not found.is_empty() and child != found):
			return ""
		found = child
	return found


## Missing and moved parts (src/ui/moved_parts_dialog.gd), made the first
## time it is asked for; and the strip over the model that offers the moved
## and alias ones (src/ui/moved_offer.gd).
var _moved: Node = null
var moved_offer: MovedOffer


## An open found parts its file names by a moved or alias number, or has no
## file for (ModelBar.moved_found): the moved and alias ones of a person's
## [param own] file offered in the strip over the model, once for the file
## [param of] (MovedOffer), in nobody's way; a part with no file at all asked
## about in the list, as an open always asked.
func _show_moved(own: bool, of: String) -> void:
	if own:
		moved_offer.offer(of)
	for row: Dictionary in store.moved.values():
		if str(row["kind"]) == MovedParts.MISSING:
			# Asked by the open once its file is read, not by a press.
			_review_moved(true)
			return


## The list of them all: Review… in the strip, and an open with a part
## that has no file ([param unasked]: BwDialog.unasked).
func _review_moved(unasked: bool = false) -> void:
	if _moved == null:
		_moved = Later.make(&"MovedPartsDialog")
		_moved.store = store
		_moved.replace = _replace_moved
		_moved.search = func(number: String) -> void:
			var dock: Node = app.get("_bin_dock") if app != null else null
			if dock != null:
				dock.call("set_open", true)
			# The search the person sees: under the studio's frame the
			# browser's, the bin's being out of sight (Main.parts_finder).
			var finder: Control = app.call("parts_finder") if app != null else null
			if finder != null:
				finder.call(&"search_for", number)
				finder.call(&"focus_search")
		add_child(_moved)
	_moved.call("open", unasked)


## Update all and Replace checked: [param numbers] written as the parts they
## point to (ModelBar.replace_moved). Not in a Build together session, whose
## others' copies are not changed with it.
func _replace_moved(numbers: Array) -> void:
	if _in_together():
		bar.say("Leave Build together first to update their numbers")
		return
	bar.replace_moved(numbers)


## File, Versions…, made the first time it is asked for ([member versions]).
func _make_versions() -> void:
	_versions = Later.make(&"VersionsDialog")
	_versions.store = store
	_versions.bar = bar
	_versions.compare = func(version: ModelVersions.Version) -> void: compare.open_with(version)
	add_child(_versions)


## Compare with a save: its panel where View, Stress's is, the two never open
## at once (_define's stress). Made the first time it is asked for.
func _make_compare() -> void:
	var view: GDScript = Later.script(&"CompareView")
	_compare = view.new()
	_compare.world = world
	_compare.library = library
	_compare.store = store
	_compare.camera = camera
	_compare.assemblies = assemblies
	_compare.stress = stress
	_compare.say = bar.say
	# comparesets: its parts sheet's sets, pictures and shops.
	_compare.inventories = collection_store.inventories if collection_store != null else null
	_compare.thumbnails = app.get("_thumbnails") if app != null else null
	_compare.write_list = func(shop: String, stock: Inventory, named: String) -> String:
		return await app.get("_exports").stock_list(shop, stock, named, true)
	# setcheck: the set's file from the library, and the selection a row sets.
	_compare.models = app.get("_model_library") if app != null else null
	_compare.builder = builder
	# For a finger, with Main's panels over the model, placed and sized as
	# they are (place_dialogs): beside the view cube at the desktop's size,
	# its fields were 14 points tall on a phone and its words 10.
	if app != null and app.get("_touch") != null:
		app.call("_add_to_hud", _compare)
		place_dialogs()
		return
	_compare.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_compare.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_compare.offset_right = -14.0
	_compare.offset_left = -14.0 - view.WIDE
	_compare.offset_top = ViewCube.size_for().y + 26.0
	model_area.add_child(_compare)


## Edit, Pattern…, made the first time it is asked for, with the copies it
## draws in the model's world rather than the dialog's window.
func _make_pattern_dialog() -> void:
	_pattern_dialog = Later.make(&"PatternDialog")
	_pattern_dialog.builder = builder
	_pattern_dialog.world = world
	_pattern_dialog.library = library
	_pattern_dialog.say = bar.say
	_pattern_dialog.edited = func() -> void: verbs.edited.call()
	_pattern_dialog.pattern.builder = builder
	_pattern_dialog.pattern.world = world
	_pattern_dialog.pattern.library = library
	add_child(_pattern_dialog.pattern)
	add_child(_pattern_dialog)


## The library and My collection placed for a finger as Main's panels are,
## once the app is dressed for one (Main._dress_for_phone) and as each is made.
func place_dialogs() -> void:
	var touch: Object = app.get("_touch") if app != null else null
	if touch == null:
		return
	# The Library and My collection are dialogs, sheets on a phone (BwPanel).
	if _compare != null and _compare.get_parent() != model_area:
		var view: GDScript = Later.script(&"CompareView")
		touch.place_panel(_compare, view.PARTS_SIZE)


## Where each control is, for a browser test to press it as a person does.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	for button: MenuButton in _menus:
		out["menu_" + button.text.to_lower()] = button
	if bar != null and bar.more.visible:
		out["more_menus"] = bar.more
	if _toolbar != null:
		out.merge(_toolbar.controls_by_name())
	if inspector != null:
		out.merge(inspector.controls_by_name())
	if outliner != null:
		out.merge(outliner.controls_by_name())
	if banner != null:
		out.merge(banner.controls_by_name())
	if _collection != null:
		out.merge(_collection.controls_by_name())
	if _library_dialog != null:
		out.merge(_library_dialog.controls_by_name())
	var parts_list: Control = app.get("_inventory_made") if app != null else null
	if parts_list != null:
		out.merge(parts_list.controls_by_name())
	if see_inside != null:
		out.merge(see_inside.controls_by_name())
	if stress != null and stress.panel != null:
		out.merge(stress.panel.controls_by_name())
	if _versions != null:
		out.merge(_versions.controls_by_name())
	if _moved != null:
		out.merge(_moved.controls_by_name())
	if moved_offer != null:
		out.merge(moved_offer.controls_by_name())
	if _compare != null:
		out.merge(_compare.controls_by_name())
	if _palette != null:
		out.merge(_palette.controls_by_name())
	if first_build != null:
		out.merge(first_build.controls_by_name())
	# Save as's question, for tools/web/dialogs_flow.mjs.
	if _save_as != null and _save_as.dialog != null:
		out["save_as_name"] = _save_as.field.text_box()
		out["save_as_ok"] = _save_as.dialog.primary_button()
		out["save_as_cancel"] = _save_as.dialog.secondary_button()
		if _save_as.dialog.extra_button().visible:
			out["save_as_replace"] = _save_as.dialog.extra_button()
	if _feedback != null:
		out.merge(_feedback.controls_by_name())
	if report_button != null and report_button.is_visible_in_tree():
		out["report_bug"] = report_button
	# About's links to the licences in full, and the licence open.
	# About has no answers: its × puts it away (about_ok, as the flows name it).
	if _about != null and _about.is_inside_tree():
		out["about_ok"] = _about.get_node(^"%Close")
		for one: Dictionary in Later.script(&"Credits").LIST:
			var read: Node = _about.find_child("read_" + str(one["id"]), true, false)
			if read != null:
				out["about_" + read.name] = read
	if _licence != null and _licence.is_inside_tree():
		out["licence_text"] = _licence_text
		out["licence_close"] = _licence.get_node(^"%Close")
	return out


## A menu on the bar by its title, for a probe to open.
func menu(title: String) -> MenuButton:
	for button: MenuButton in _menus:
		if button.text == title:
			return button
	return null


## The id a command has in the menus, for a probe to press it there; -1 while
## it is in none. Its id stays when the assistant is turned off (set_assistant),
## so the id alone does not say it is there.
func menu_id(name: String) -> int:
	return _ids.find(name) if not _shown([name]).is_empty() else -1


## [member Assemblies.labelled]: the Model tab's words for a copy of the model
## shown, "" for anything else, so another document's paths keep their own.
func _copy_label(path: String) -> String:
	if store == null or assemblies == null or store.opened_source() == null \
			or not assemblies.paths().has(path):
		return ""
	return FileModels.copy_said(path, false, assemblies, store)


func _exit_tree() -> void:
	if Assemblies.labelled.is_valid() and Assemblies.labelled.get_object() == self:
		Assemblies.labelled = Callable()
