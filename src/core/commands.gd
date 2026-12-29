## Every command of the app, once, and every place it shows.
##
## The owner, 12-06: "Elements arent intuitive or easy to find... Feature
## implementation is scattered and non intuitive." The menus, the toolbar,
## the menu on a part, Find a command, the keys and the phone's bar each
## kept a list of their own, and names and places drifted: Same part in the
## menu was Select the same part on a part, the toolbar said Select for the
## Select tool, and a phone's More had tiles no menu knew of.
##
## Now a command is one record ([Commands.Command]): its id, its words (put
## through the interface's language where shown), its short help, its icon,
## its key (Keymap reads it from here, and a preset or the keys sheet moves
## it), its group, what it runs, whether it can run and whether it is on.
## Where it shows is read off the layout below, each list once: the menu bar
## and its submenus ([constant MENUS], [constant SUBMENUS]), the app's own
## menu ([constant APP_MENU]), the toolbar's labelled groups ([constant
## TOOLBAR]), the right-click menus for a part, a sub-assembly, a step and
## empty space ([constant CONTEXT]), the phone's bar and More's first tiles
## ([constant PHONE_BAR], [constant MORE_TILES]) and the Simple mode's
## buttons ([constant SIMPLE]). Every one of those is made from here: Shell
## makes the menus and the right-click menus, Toolbar the toolbar,
## CommandPalette Find a command, PhoneShell the phone's bar and its More.
## A name in a list that no command has is refused by [method faults], and
## tools/command_parity.py holds the places to what they were.
##
## The work itself stays where it was (EditVerbs, the builder, the model
## bar, the app): Shell binds each command to it as it adds the command
## ([method add]), and a record only names it.
class_name Commands
extends RefCounted


## One command: what it is called, what it does and where it shows.
class Command extends RefCounted:
	## Its id: "save", "mode_select".
	var name: String
	## Its words, in English; shown through tr() in the language chosen.
	var words: String
	## A key and its modifiers, as PopupMenu shows it; 0 for none. The key
	## out of the box: [method Keymap.key_of] gives the one in use.
	var accel: int = 0
	var run: Callable
	## Whether it can be used now, by its own test. Always, when not set.
	## The window's own rules go over it ([method Commands.enabled]).
	var can: Callable = Callable()
	## Whether it is on, for a setting that is on or off.
	var ticked: Callable = Callable()
	## One of several of which exactly one is on: the tools.
	var radio: bool = false
	## Its short help, any {command} in it named by its key now (Keymap.filled).
	var tip: String = "":
		get: return Keymap.filled(tip, true)
	## What it waits for while it cannot be used ([method Shell.why_not]).
	var needs: String = ""
	## The picture on its button, res://assets/ui/tools/<icon>.svg; "" for none.
	var icon: String = ""
	## The menu it lives in: "File", or the app's own menu's name.
	var group: String = ""
	## Its menu row, the submenus to it included: "File › Export".
	var menu: String = ""
	## The toolbar's group it is in, by its caption, and its place there.
	var bar: String = ""
	var bar_at: int = -1
	## The right-click menus it is on: "part", "group", "step", "empty".
	var on: PackedStringArray = PackedStringArray()
	## On a phone: "bar" on the row along the foot, "tile" among More's first
	## rows; any command of a menu is in More's menus too.
	var phone: String = ""
	## "full", "simple" or "both": the controls it shows under.
	var modes: String = "full"
	## Other words people look for it by: Find a command finds it by them.
	var synonyms: PackedStringArray = PackedStringArray()
	## Its words where a bar has a fingertip's room ([constant Commands.SHORT]).
	var short: String = ""
	## Its ways on the radial menu's rings, "part N", "empty SW" ([constant
	## Commands.RADIAL]; Simple's "simple part S").
	var radial: PackedStringArray = PackedStringArray()
	## The registry's answer to whether it may run now ([method enabled]).
	var allowed: Callable = Callable()

	## Its words as a button or a bar says them: without the "…" a menu row
	## has for one that asks something first.
	func label() -> String:
		return words.trim_suffix("…")

	## Its words on a bar with little room: its short word, or its label.
	func bar_label() -> String:
		return short if not short.is_empty() else label()

	## Whether it can be used now, all told: the window's rules over its own
	## test ([method Commands.enabled]), or its own test alone.
	func enabled() -> bool:
		if allowed.is_valid():
			return bool(allowed.call())
		return not can.is_valid() or bool(can.call())

	## Its key now, as the person's keymap has it (Keymap.key_of): a preset's
	## or one set in the keys sheet; [member accel] is its own out of the box.
	func key() -> int:
		return Keymap.key_of(name)

	## -1 for a command that is not a setting; 0 off, 1 on.
	func checked() -> int:
		if not ticked.is_valid():
			return -1
		return 1 if bool(ticked.call()) else 0

	## Every place it shows, as Find a command and the docs name them.
	func places() -> PackedStringArray:
		var out := PackedStringArray()
		if not menu.is_empty():
			out.append(menu)
		if not bar.is_empty():
			out.append("Toolbar" + Keymap.INTO + bar)
		for kind: String in on:
			out.append(str(Commands.CONTEXT_WORDS.get(kind, kind)))
		if phone == "bar":
			out.append("Phone bar")
		elif phone == "tile":
			out.append("More")
		return out


## Every command, by id, in the order added. Shell keeps this same
## Dictionary as its _commands, which the probes read.
var by_name: Dictionary = {}

## Whether a command may run now, all told: the window's rules (shared to
## look at, still opening, the assistant off) over the command's own test.
## Shell.can; the command's own test alone until it is set.
var gate: Callable = Callable()


## Add command [param name]: its words, its key, what runs it and whether it
## can; its places come from the layout. Two of one name is a fault: the
## second replaced the first, and its menu row ran the other one (Edit, Cut
## ran the cut-away).
func add(name: String, words: String, accel: int, run: Callable,
		can: Callable = Callable(), tip: String = "") -> Command:
	if by_name.has(name):
		push_error("two commands are named %s" % name)
	var command := Command.new()
	command.name = name
	command.words = words
	command.accel = accel
	command.run = run
	command.can = can
	command.tip = tip
	command.allowed = enabled.bind(name)
	_place(command)
	by_name[name] = command
	Keymap.learn(name, words, accel)
	return command


func find(name: String) -> Command:
	return by_name.get(name)


func has(name: String) -> bool:
	return by_name.has(name)


## Whether [param name] can be used now: [member gate]'s answer, or the
## command's own while there is none.
func enabled(name: String) -> bool:
	if gate.is_valid():
		return bool(gate.call(name))
	var found: Command = by_name.get(name)
	return found != null and (not found.can.is_valid() or bool(found.can.call()))


## Every command's id, in the order added.
func names() -> Array[String]:
	var out: Array[String] = []
	for name: String in by_name:
		out.append(name)
	return out


# -- The layout: where each command shows. ---------------------------------------

## The menus, in order. "-" is a line between groups; ">name" a submenu.
##
## Started over to one plan (menus2, 12-07; the owner: "inconsistent",
## "disorganized chaos"; the target is bench/results/lead-2026-11-05/studio2/
## LAYOUT.md and menu.png). Six menus, as Fusion's, Onshape's and Studio's
## bars have theirs: File the model as a file, Edit what is done to the
## selection, View how it is seen, Build the steps, the instructions and what
## makes parts, Tools the tools, the checks and the app's settings, Help
## finding things and the app itself. Every command of the registry is in
## exactly one of them (tests/test_commands.py, Commands.faults()), each
## under its one name; Make was folded into Build › Make, the app's own
## menu into Help.
##
## Each group is related commands, its main command first with its picture
## ([constant MENU_ICONS]); a family of more than a few rows that are used
## now and then is a submenu, so no menu passes 16 rows and each opens
## inside a 900-unit window at 30 units a row. "…" is only on a command that
## asks for more before it acts. Find a command (CommandPalette, Ctrl K)
## reaches any of them by name.
const MENUS: Array = [
	# As LAYOUT.md has it, with Quit last on the desktop. New window beside New,
	# as File has it in a browser, VS Code and the Mac's own apps: under View it
	# was View's 17th row once Theme came (polish4, 12-08), past the 16.
	["File", ["new", "new_window", "open", "open_link", ">recent", "-", "save", "save_as", "versions", "-",
		">import", ">export", "instructions", "-", "share", "-", "close_tab", ">tabs", "quit"]],
	# History is the timeline beside Undo and Redo (HistoryTimeline), where
	# Blender has its Undo History; it replaced the submenu of the same name.
	["Edit", ["undo", "redo", "history", "-", "cut_parts", "copy", "paste", "duplicate", "delete", "-",
		"select_all", "select_none", ">select_by", "-", ">show_hide", "-", "clear"]],
	["View", [">viewpoint", "fit_model", "fit_selection", "fit", "-", "ortho", ">floor",
		">edges_studs", "-", ">cut_away", "xray", ">overlays", "-",
		">panels", "show_properties", "split_view", ">theme", "full_screen", "simple_mode"]],
	# What changes the parts (Paint, Replace, Change parts) is building, beside
	# Mirror and Pattern (the lead, 12-07: Edit was 64% of a 720 window).
	["Build", ["timeline", "step_close", ">steps", ">booklet", "pose", "-",
		"paint", "replace", ">change", "-", "mirror", "pattern", ">assembly", ">sections", "explode",
		"-", "parts_list", ">collection", ">make"]],
	# The month's challenge and its entry one row of their own (reds4, 12-10):
	# as two rows they made Tools 17 (polish6's commands), past the 16.
	["Tools", [">tool", "-", "measure", "stability", "simulate", "hidden_colours", "reseat", "-",
		"render", "render_queue", ">compares", "-", "together", "together_point", "comments",
		">challenges", "-",
		"ask_claude", "brace", "connector", "-", "settings", "sound_settings", "sound"]],
	["Help", ["palette", "search_parts", "find_colour", "-", "keys", "whats_this", "tour", "-",
		"docs", "website", "beta_hub", "-",
		"feedback", "report_bug", "-", "check_updates", "reinstall", "restart", "-",
		"account", "back_to_site", "about"]],
]

## The picture on a menu row: the main command of a group, or a submenu
## (">name"), by its line picture (BwLineIcons). Every other row has none,
## and its words stay in line with the pictured rows'.
const MENU_ICONS: Dictionary = {
	"new": "file_new", "open": "folder_open", ">recent": "clock", "save": "save",
	">import": "upload", ">export": "download", "instructions": "printer", "share": "share",
	"undo": "undo", "cut_parts": "scissors", "select_all": "pointer", ">show_hide": "eye_off",
	"paint": "paint",
	">viewpoint": "cube", "ortho": "frame", ">cut_away": "slice", ">panels": "panel",
	"timeline": "steps", "parts_list": "list", "mirror": "mirror", ">make": "wand",
	">tool": "pointer", "measure": "ruler", "render": "camera", "together": "users",
	"ask_claude": "sparkle", "settings": "sliders",
	"palette": "search", "docs": "book", "feedback": "message", "check_updates": "refresh",
	"account": "user",
}

## The same for the right-click menus ([constant CONTEXT]): each group's
## main command.
const RIGHT_CLICK_ICONS: Dictionary = {
	"ask_claude": "sparkle", ">select_by": "pointer", ">steps": "steps", "enter_assembly": "boxes", "select_connected": "pointer",
	"select_submodel": "pointer", "hide": "eye_off", "copy": "copy", "paint": "paint",
	"step_prev": "steps", "make_submodel": "boxes", "show_properties": "info", "paste": "copy",
	"select_all": "pointer", "show_all": "eye_off", "fit_model": "frame", "step_name": "steps",
	"step_close": "steps", "instructions": "printer", "palette": "search", "comments": "message",
}

## The app's own menu, opened from the mark at the far left of the menu
## bar (ModelBar.mark), as Blender's logo and Figma's main menu open
## theirs: the app and a word to the people who make it, finding any
## command, its website and docs (and a tester's Beta hub), your account,
## and in a browser the way back to the site.
const APP_MENU: Array = ["about", "feedback", "-", "palette", "-", "website", "docs", "beta_hub",
	"-", "account", "-", "back_to_site"]

## The app's own menu's name, as a command's place says it (ModelBar.NAME).
const APP_MENU_NAME := "Brickworks"

const SUBMENUS: Dictionary = {
	# A model from somewhere else: the library's sets and shared models first,
	# then into this model, then a file of each kind.
	"import": ["library", "import_into", "-", "import_ldraw", "import_io", "import_lxf", "import_mesh"],
	# The window's tabs (documents step 5): along them, and the one closed last back.
	"tabs": ["new_tab", "-", "next_tab", "previous_tab", "-", "reopen_tab"],
	# The instructions are File's own row, Print instructions… (LAYOUT.md).
	"export": ["export_ldraw", "export_io", "export_3d", "export_picture",
		"-",
		# The parts as lists, in Buy or export's words (ShopMenu.WORDS).
		"export_csv",
		"export_bricklink",
		"export_rebrickable",
		"export_pickabrick",
		"-",
		# subexport (APP_UX7 #19): each sub-model as a file of its own.
		"export_submodels",
		"export_all"],
	"select_by": ["select_colour", "select_part", "select_alike", "select_find",
		"select_connected", "select_submodel", "select_inverse"],
	# Hide, Show only the selection and Show everything, folded as Blender's
	# Show/Hide is (smalls4, APP_UX9 #3), with locking beside them: each
	# keeps its key (Ctrl+H, Shift+H and Alt+H by default), which most use.
	"show_hide": ["hide", "isolate", "show_all", "-", "lock", "unlock"],
	# What changes the parts selected into others (menus2).
	"change": ["find_replace", "-", "split_parts", "merge_parts", "swing", "-", "finish_surfaces",
		"printed_versions"],
	# What is drawn over the model to check it.
	"overlays": ["stress", "weak_joints", "stud_map", "joint_marks"],
	# The sets a person owns, and the model against them; and what buying the
	# rest costs (buyparts): Make it cheaper and the keys that price it, which
	# no menu reached, so "shops" found three stickers (uxaudit8 #5).
	# And the person's own parts palettes, kept for every model (palettes).
	"collection": ["collection", "collection_build", "collection_need", "-", "make_cheaper", "shop_settings",
		"-", "palettes", "new_palette", "palette_keep"],
	# A sub-assembly: made, gone into, named, ungrouped.
	"assembly": ["make_submodel", "enter_assembly", "leave_assembly", "rename_assembly",
		"make_unique", "-", "leave_submodel"],
	"sections": ["suggest_sections", "evaluate_section", "break_out", "put_back"],
	# What makes something new: a figure, a mosaic, a brickified model, the
	# picture one is built over, a hose, a part, a print.
	"make": ["minifig", "mosaic", "brickify", "reference", "-", "flex", "reshape_flex", "-",
		"part_maker", "print_part", "sticker", "sticker_sheet"],
	# The tools the tool bar holds, by their keys, and the part in hand.
	"tool": ["mode_select", "mode_place", "mode_wall", "mode_roof", "mode_move", "mode_rotate", "mode_hinge",
		"mode_connect", "-", "mode_paint", "mode_clone", "mode_hide", "mode_delete", "-",
		"mode_orbit", "mode_pan", "mode_zoom", "-", "rotate_held", "tip_held"],
	"viewpoint": ["view_default", "view_front", "view_back", "view_left", "view_right",
		"view_top", "view_bottom", "view_iso", "-", "turn_left", "turn_right",
		# savedviews: the views kept with the model (SavedViews), each row
		# its view's name once there is one.
		"-", "save_view", "saved_view_1", "saved_view_2", "saved_view_3", "saved_view_4",
		"saved_view_5", "saved_view_6", "saved_view_7", "saved_view_8", "saved_view_9",
		"-", "render_views"],
	"cut_away": ["cut", "-", "cut_x", "cut_y", "cut_z", "-", "cut_box", "cut_sphere", "cut_cylinder",
		"cut_grow", "cut_shrink", "-", "cut_flip", "cut_ghosts"],
	# Next step (E) is in Build itself, over these.
	"steps": ["step_prev", "step_next", "step_to", "step_new", "-", "step_earlier", "step_later",
		"step_merge", "step_delete",
		# stepnames: the step the timeline is on, given a name.
		"-", "step_name"],
	# The step's picture first: its view, folded (menurows), and its size on
	# the page.
	# The Booklet's panel with all of these first (stepsbar; the tool bar's
	# Booklet): Build itself is at its 16 rows.
	"booklet": ["booklet_tools", "-", ">booklet_view", "booklet_bigger", "booklet_smaller", "-", "booklet_new_page",
		"booklet_alone", "booklet_parts", "booklet_callout", "booklet_per_page", "-",
		"booklet_lay_out", "booklet_highlight",
		"-", "booklet_pull", "booklet_colours", "booklet_actual_size", "booklet_preview",
		# pagesetup: the booklet's page, the person's way (BookletSheet).
		"-", "booklet_page_setup"],
	# The window's panels, each shown or put away: set once a session, so
	# folded beside Split view and Full screen (menurows).
	# Each side folded to its rail and back, and all at once (panelfold).
	"panels": ["focus_model", "-", "panel_left", "panel_right", "panel_timeline", "-",
		"panel_parts", "panel_assistant", "panel_properties", "panel_outliner",
		"panel_colour", "panel_keys", "-", "reset_panels"],
	# Light or dark: the computer's, or one chosen (ThemeChoice; Settings, Look).
	"theme": ["theme_system", "theme_light", "theme_dark"],
	# Where the step's picture is seen from: its turns, its tilts and its zoom.
	"booklet_view": ["booklet_turn_left", "booklet_turn_right", "booklet_tilt_up",
		"booklet_tilt_down", "booklet_this_view", "booklet_usual_view", "-", "booklet_zoom_in",
		"booklet_zoom_out"],
	"floor": ["grid", "-", "floor_16", "floor_32", "floor_48", "floor_custom", ">floor_colour", "-",
		"floor_grid", "floor_none", "-", "floor_part", "floor_default"],
	# edges (APP_UX6 #19): View › Edges and studs.
	"edges_studs": ["edges", "studs"],
	# subexport: File › Compare, a save's changes and two sets' parts;
	# setcheck (APP_UX10 #4): the model against its set's own steps.
	"compares": ["compare", "compare_sets", "compare_set"],
	# reds4: Tools › Challenge, the month's challenge and entering it.
	"challenges": ["challenge", "challenge_enter"],
	"floor_colour": ["floor_colour_2", "floor_colour_10", "floor_colour_288",
		"floor_colour_19", "floor_colour_28", "floor_colour_71", "floor_colour_72",
		"floor_colour_378", "floor_colour_1", "floor_colour_15", "floor_colour_0",
		"floor_colour_7"],
}

## A submenu's own words, as its row in the menu above says them. "recent"
## and "history" are filled as they open (Shell._fill_recent, _fill_history).
const SUBMENU_WORDS: Dictionary = {"recent": "Open recent", "import": "Import", "tabs": "Tabs",
	"export": "Export", "history": "History", "select_by": "Select by",
	"show_hide": "Show and hide",
	"viewpoint": "Viewpoint", "cut_away": "Cut away by", "panels": "Panels", "theme": "Theme",
	"steps": "Build steps", "booklet": "Booklet page", "booklet_view": "Step's view",
	"floor": "Floor", "floor_colour": "Baseplate colour",
	# edges (APP_UX6 #19).
	"edges_studs": "Edges and studs",
	# subexport.
	"compares": "Compare",
	# reds4.
	"challenges": "Challenge",
	# menus2.
	# One name with the dialog it opens and the site's Collection: the phone's
	# More said "My sets" where the desk's dialog said "My collection" (uxaudit7).
	"change": "Change parts", "overlays": "Overlays", "collection": "My collection",
	"assembly": "Sub-assembly", "sections": "Sections", "make": "Make", "tool": "Tool"}

## Commands for a browser alone, in no menu elsewhere.
const WEB_ONLY: Array[String] = ["back_to_site"]

## Commands for the desktop app alone: a browser's tab is updated by the
## site, and restarted by reloading it (Updater).
const DESKTOP_ONLY: Array[String] = ["check_updates", "reinstall", "restart", "quit", "open_link"]

## The assistant's commands: in no menu, and never run, while it is off
## (Settings, Assistant (AI): ShellPrefs.assistant_shown).
const ASSISTANT_COMMANDS: Array[String] = ["ask_claude", "brace", "panel_assistant", "connector"]

## Early features' commands, each by the key that turns it on (api/_early.js
## EARLY): in no menu, and never run, unless the account may use it, a beta
## tester's (Shell.set_early).
const EARLY_COMMANDS: Dictionary = {"beta_hub": "beta_hub"}

## Commands whose home is a control of the top bar, not a row of the six
## menus: the bell's list (Notices) is the bell at a desk, as
## GitHub's, Figma's and VS Code's are, and a phone's bar has no bell, so
## its Menu holds the row (Shell.app_rows). Find a command reaches it either
## way; a menu row at a desk would only say again what the bell does
## (275016a30 made Notices a command, and every menus check said "notices is
## in no menu" from then: radial_menu_phone, nightlyfix 12-26).
const BAR_HOMES: Array[String] = ["notices"]

## The toolbar: labelled groups, each [its caption, how long it stays when
## room runs short (higher stays), its items as [command, icon]]. An item
## that is no command: ">history" and ">select_by" open those menus, "@snap"
## and "@turn" are the two choosers (what a part snaps to, how far a turn
## goes). The tools are in the groups by what a click does with them, as
## Blender's and Fusion's toolbars group theirs: Select, Place, Transform,
## Colour; then the model, the view and the steps. On a screen too narrow
## for all of it the captions go first, then the groups least needed: the
## tools and the file stay (Toolbar._fit).
const TOOLBAR: Array = [
	["File", 9, [["new", "new"], ["open", "open"], ["save", "save"], ["share", "share"]]],
	["Edit", 7, [["undo", "undo"], ["redo", "redo"], [">history", "history"]]],
	# The tools in the order the hand reaches for them, which the studio's rail
	# reads (ToolRail): Select, Place, Move, Turn, Hinge, Connect, Paint,
	# Clone, then Hide and Delete (the lead, 12-06).
	["Select", 10, [["mode_select", "pointer"], [">select_by", "select"]]],
	# Wall and Roof put down many parts at once, as Place puts one (wallroof).
	["Place", 10, [["mode_place", "build"], ["mode_wall", "wall"], ["mode_roof", "roof"]]],
	["Transform", 10, [["mode_move", "move"], ["mode_rotate", "rotate"], ["mode_hinge", "swing"],
		["mode_connect", "connect"], ["mirror", "mirror"]]],
	# What a part snaps to and how far a turn goes: wide choosers, folded
	# before the tools and the file on a phone's 720 units (handbuild).
	["Snap", 6, [["@snap", "snap"], ["@turn", "angle"]]],
	["Colour", 10, [["mode_paint", "paint"]]],
	["Copy", 10, [["mode_clone", "clone"]]],
	["Remove", 10, [["mode_hide", "hide"], ["mode_delete", "delete"]]],
	# The view's own tools: a left drag with one of these on only moves the
	# view. Asked for by the owner, for a mouse or a trackpad with no middle
	# button. The straight-on views are the view cube's and View's.
	["View", 8, [["mode_orbit", "orbit"], ["mode_pan", "pan"], ["mode_zoom", "zoom"],
		["fit", "fit"], ["cut", "cut"], ["xray", "xray"]]],
	["Model", 5, [["make_submodel", "submodel"], ["measure", "measure"]]],
	["Steps", 4, [["timeline", "timeline"], ["instructions", "booklet"], ["parts_list", "parts_list"],
		["render", "render"]]],
]

## The toolbar's items that are no command: their words and help.
const BAR_ITEMS: Dictionary = {
	">history": ["History", "Every change so far, newest first: choose one to go back to before it"],
	">select_by": ["Select by", "Select by colour, by part, everything connected, or the opposite"],
	"@snap": ["Snap", "What a part snaps to as it is put down, and how far the arrow keys move a selection"],
	"@turn": ["Turn step", "How far {rotate_held} and the Rotate tool turn a selection"],
}

## The right-click menus, by what was clicked: a part, a sub-assembly taken
## whole (a group), a step of the timeline, or empty space round the model.
## "-" is a line; "-Words" a line with words over the rows after it.
##
## A part's: the verbs a person reaches for, each the command Edit or Build
## has, greyed where it would do nothing. A right click on a part did nothing
## (brickworks.diy, 2026-10-12). Duplicate, Replace, the same part or colour,
## the step moves and the swing on a hinge each needed a key or a menu
## (appux371 A8): here, with their keys, among what selects, hides, copies
## and changes the part. Every row says its command's own words: "Select the
## same part" on a part was "Same part" in Edit › Select by, one command
## under two names (cmdregistry).
## A group's: what is done to a sub-assembly as one, going inside it first.
## A step's: the step showing named, ended, moved, merged and taken out,
## and its booklet. Empty space's: the clipboard, the selection, what is
## hidden or locked, the view, and what is done to the whole model.
##
## In the one Menu look (menus2, 12-07): groups by plain lines in the order
## the top menus have them (select, the clipboard, hiding, changing, the
## steps, sub-assemblies, others), each group's main command pictured
## ([constant RIGHT_CLICK_ICONS]); a part's rarer changes in Change parts › as
## Edit has them, and what is done to the whole model (sections, the
## exploded view) on empty space, not on a part.
const CONTEXT: Dictionary = {
	# What applies to the part under the pointer, and no more (the lead,
	# 12-07): Properties is the inspector's, always open in the frame; Ask
	# Claude and its brace only while the assistant is on (Shell._shown).
	"part": [">select_by", "-", "copy", "duplicate", "delete", "-", "hide", "isolate", "lock", "-",
		"paint", "replace", ">change", "-", ">steps", "make_submodel", "-", "comments",
		"-", "ask_claude", "brace"],
	"group": ["enter_assembly", "rename_assembly", "make_unique", "leave_submodel", "-",
		"select_submodel", "select_connected", "-", "copy", "duplicate", "delete", "-", "hide", "isolate",
		"-", "paint", "-", "step_prev", "step_next", "step_to", "-", "comments", "together_point", "-",
		"show_properties"],
	# The timeline's and the Steps list's one menu on a step (uxaudit6 #3):
	# every edit Edit steps has, in its words.
	"step": ["step_name", "-", "step_close", "step_new", "step_to", "-", "step_earlier", "step_later",
		"step_merge", "step_delete", "-", "instructions", "booklet_preview", "parts_list"],
	"empty": ["paste", "-", "select_all", "select_none", "-", "show_all", "unlock", "-", "fit_model",
		"view_default", "grid", "-", "suggest_sections", "explode", "-", "palette"],
}

## The menus' names, as Find a command says where a command is.
const CONTEXT_WORDS: Dictionary = {"part": "Menu on a part", "group": "Menu on a sub-assembly",
	"step": "Menu on a step", "empty": "Menu on empty space"}

## A part's rows for a finger, the most used first (uprightfit): a finger
## held on a part on a phone or a tablet opens them as a sheet (This part),
## where at 1024 x 768 the list was 1006 points tall in a room of 538, and
## Delete and Paint stood at its foot behind Comment, Point and the three
## Selects (railfit's measure). Nothing in the app counts which row is chosen
## (docs/ANALYTICS.md: a menu's items are not counted yet), so the order is
## reasoned from what a part under a finger is held for: first the four
## edits of the part itself (Delete, Paint, Duplicate, Copy); then what
## changes it in place (Replace, Swing, its printed versions, split and
## merge); then what is seen (Hide, Isolate); then what is selected by it;
## then where it is built (the steps, a sub-assembly); then talk about it
## (Comment, Point, Ask Claude, Brace); its properties last. The desktop's
## right-click menu keeps CONTEXT's order. Holds exactly a part's commands
## (tests/test_part_sheet_order.py). The Select rows under a heading that
## says Select, as the desktop's line does: "Same part" alone on a phone's
## sheet said nothing of selecting.
## The desk's menu on a part folds its rarer changes into Change parts ›
## (menus2); a finger's sheet lists them whole, after Replace.
const PART_BY_USE: Array = ["delete", "paint", "duplicate", "copy", "replace", "swing", "printed_versions",
	"split_parts", "merge_parts", "find_replace", "finish_surfaces", "hide", "isolate", "lock", "-Select",
	"select_connected", "select_part", "select_colour", "-", "step_prev", "step_next", "step_to",
	"make_submodel", "comments", "together_point", "ask_claude", "brace", "show_properties"]

## The phone's row along the foot: [what, the command it stands for, icon].
## Each says its command's short word ([constant SHORT]) and runs the
## phone's own way of it (PhoneShell._chose): Parts and Colour open their
## sheets, Turn and Tip turn the selection or the part in hand, Delete
## takes the selection off, puts back what is in hand, or is the tool.
## More, every command of every menu, is no command. No Select, as phone.png
## draws it (phonefix): at rest a tap on a part selects it, Move and Delete
## pressed again go back to rest, and a hold's Select more adds to the
## selection (PhoneShell._fill_context).
const PHONE_BAR: Array = [
	["parts", "panel_parts", "parts"],
	["colour", "panel_colour", ""],
	# Move, as phone.png has it (docs/STUDIO_LAYOUT.md): Tip is More's.
	["move", "mode_move", "move"],
	["turn", "rotate_held", "rotate"],
	["delete", "delete", "delete"],
	# The icon set's three dots, in its square as every tool's picture
	# (lookrules3): drawn by hand they sat off the row's line.
	["more", "", "more"],
]

## More's tiles of one command each, two taps (More and the tile): Save,
## Search (Find a command), Fit, Parts list, Simple mode, Settings, Account.
## Open recent is a row of the Open tile's sheet since More became a grid
## (bd58e69a0): More, Open, Open recent and the save. Open recent and Search
## were once missing at 820 and 390, so the walk's "hide" by name did nothing
## and the newest save was reached only from the studio's first screen
## (phonechrome, docs/APP_UX12.md, rough edge 11).
## The rest of what was here (Render, Instructions, Check stability, Cut
## away, Simulate…) is a row of its menu, one tap more; Share is the top
## bar's. Each is in its menu too, and one the window does not offer
## (Shell._shown) is left out here as there; Fit only on a phone held
## upright, whose model has no Fit over it. "recent" is Open recent's saves,
## a sheet of them newest first (PhoneShell._show_recent), no command.
const MORE_TILES: Array[String] = ["save", "palette", "fit", "parts_list", "simple_mode", "settings", "account"]

## More on a touch screen (uxfixI, uxaudit5 item 4): a grid of the app's
## features, a picture over a word, as a phone's app shows its features, never
## the desktop's menu tree (File to Help as accordions: Build opened 69 rows,
## 23 of them booklet nudges, and Render, Booklet, Parts list, My sets and
## Build together were single rows somewhere in them). Each [key, word,
## picture (BwLineIcons), items]: a tile of one command runs it (MORE_TILES),
## the others open their own sheet in More's place, a back chevron to the
## grid, their items as rows ("-" a line, ">name" a submenu under its words).
## Every item a menu lists is in one tile, or [constant MORE_LEFT_OUT] says
## why not ([method faults], tests/test_commands.py). "recent" is Open recent's
## saves (PhoneShell._show_recent), no command.
const MORE_FEATURES: Array = [
	["save", "Save", "save", ["save"]],
	["open", "Open", "folder_open", ["new", "open", "open_link", ">recent", "-", "save_as", "versions", "-", ">import",
		"-", "new_window", "close_tab", ">tabs", "quit"]],
	["palette", "Find", "search", ["palette"]],
	# A phone held upright: its model has no Fit over it, nor on the bar.
	["fit", "Fit", "frame", ["fit"]],
	["steps", "Steps", "steps", ["timeline", "step_close", ">steps"]],
	["booklet", "Booklet", "book", ["instructions", ">booklet"]],
	["render", "Render", "camera", ["render", "render_queue", "render_views"]],
	["parts_list", "Parts list", "list", ["parts_list"]],
	["collection", "My collection", "boxes", [">collection"]],
	["together", "Build together", "users", ["together", "together_point", "comments"]],
	["export", "Share & export", "share", ["share", ">export"]],
	["edit", "Edit", "copy", ["undo", "redo", "history", "-", "cut_parts", "copy", "paste", "duplicate",
		"delete", "-", "select_all", "select_none", ">select_by", "-", ">show_hide", "-", "clear"]],
	["view", "View", "cube", [">viewpoint", "fit_model", "fit_selection", "-", "ortho", ">floor",
		">edges_studs", "-", ">cut_away", "xray", "-", ">panels", "show_properties", "split_view", ">theme",
		"full_screen"]],
	# The month's challenge where the menus have it, Tools › Challenge
	# (polish6, reds4).
	["tools", "Tools", "pointer", [">tool", "-", ">challenges"]],
	["change", "Change", "replace", ["paint", "replace", ">change", "-", "mirror", "pattern", "explode",
		"pose", "-", ">assembly", ">sections"]],
	["make", "Make", "wand", [">make"]],
	["check", "Check", "ruler", ["measure", "stability", "simulate", "hidden_colours", "reseat", "-",
		">compares", ">overlays"]],
	# Only while the assistant is on (Shell._shown leaves its commands out).
	["assistant", "Assistant", "sparkle", ["ask_claude", "brace", "connector"]],
	["simple_mode", "Simple", "panel", ["simple_mode"]],
	["settings", "Settings", "sliders", ["settings"]],
	["help", "Help", "info", ["search_parts", "find_colour", "-", "keys", "whats_this", "tour", "-", "docs",
		"website", "beta_hub", "-", "feedback", "report_bug", "-", "check_updates", "reinstall", "restart",
		"-", "back_to_site", "about"]],
	["account", "Account", "user", ["account"]],
]

## A menu's item More's tiles leave out, and why: each is reached another way
## on a touch screen. Settings is one tap, as a phone's app has it, and holds
## Sound and touch as a section of its own with the switch in it.
const MORE_LEFT_OUT: Dictionary = {
	"sound_settings": "Settings' own section, Sound and touch",
	"sound": "the switch in Settings, Sound and touch",
}


## What is wrong with More's tiles against the menus: an item of a touch
## screen's menus in no tile, or in two; a tile's item no menu has; a tile of
## one command that MORE_TILES does not name; a picture there is not.
static func more_faults() -> PackedStringArray:
	var out := PackedStringArray()
	var held: Dictionary = {}
	for tile: Array in MORE_FEATURES:
		var items: Array = tile[3]
		if not BwLineIcons.SHAPES.has(str(tile[2])):
			out.append("More's %s has no line picture %s" % [tile[0], tile[2]])
		var one: bool = not more_runs(tile).is_empty()
		if one != MORE_TILES.has(str(items[0])):
			out.append("More's %s is %s, and MORE_TILES %s it" % [tile[0],
				"one command" if one else "a sheet", "leaves out" if one else "names"])
		for item: String in items:
			if item == "-":
				continue
			if held.has(item):
				out.append("%s is in More's %s and %s" % [item, held[item], tile[0]])
			held[item] = str(tile[0])
	var menus: Dictionary = {}
	for menu: Array in touch_menus():
		for item: String in menu[1]:
			if item == "-":
				continue
			menus[item] = true
			if not held.has(item) and not MORE_LEFT_OUT.has(item):
				out.append("%s (%s) is in no tile of More" % [item, menu[0]])
	# A tile's own items are its menus' (nested ones: Render's render_views
	# is View's too), or the search, which a touch screen's Help leaves out.
	var reachable: Array[String] = named_in(menus.keys())
	for item: String in held:
		if item != "palette" and not menus.has(item) and not reachable.has(item.trim_prefix(">")) \
				and not (item.begins_with(">") and SUBMENUS.has(item.substr(1))):
			out.append("More's %s lists %s, which no menu does" % [held[item], item])
	return out


## More's tile [param key]: [key, word, picture, items], or [] for none.
static func more_feature(key: String) -> Array:
	for tile: Array in MORE_FEATURES:
		if str(tile[0]) == key:
			return tile
	return []


## The one command More's [param tile] runs as it is tapped, or "" for a tile
## that opens its own sheet (more than one item, or a submenu: My sets).
static func more_runs(tile: Array) -> String:
	var items: Array = tile[3]
	return str(items[0]) if items.size() == 1 and not str(items[0]).begins_with(">") else ""


## Every command More holds, by the tile it is under (more_tile_of), made
## once: a browser check reads it to tap its way to a row.
static func more_map() -> Dictionary:
	if _more_map.is_empty():
		for tile: Array in MORE_FEATURES:
			for command: String in named_in(tile[3] as Array):
				if not _more_map.has(command):
					_more_map[command] = more_tile_of(command)
	return _more_map


## Read on the main thread only (the page's state).
static var _more_map: Dictionary = {}


## The tile of More that holds [param command], walked into submenus: "" for
## none. The first that does, a tile of its own first ("fit" before View).
static func more_tile_of(command: String) -> String:
	for tile: Array in MORE_FEATURES:
		if (tile[3] as Array).has(command):
			return str(tile[0])
	for tile: Array in MORE_FEATURES:
		if named_in(tile[3] as Array).has(command):
			return str(tile[0])
	return ""

## Simple's commands, flagged "both" ([member Command.modes]): the ones its
## controls run (the top bar's Undo, Redo, Save and Share, Fit, and the
## selection's bar's Turn, colour, Copy and Delete: SimpleLayer.run_command)
## and the ones whose keys it keeps (Main._simple_keeps): the file's, the
## selected part's own, the part in hand's turn, the app's, and the empty
## plate's two offers. One list (simpleshell), so switching modes never
## changes a command's name or key; the rest are Full's, their keys
## refused in Simple, as they open or change Full's panels hidden behind it.
const SIMPLE: Array[String] = ["undo", "redo", "fit", "fit_model", "save", "save_as", "share", "new", "open",
	"quit", "copy", "paste", "duplicate", "delete", "rotate_held", "find_colour", "full_screen", "settings",
	"keys", "brickify", "ask_claude"]
## The keys of Keymap's that are no command and that Simple keeps: "/"
## finds a part, in Simple's sheet of every part (SimpleLayer.run_key).
const SIMPLE_KEYS: Array[String] = ["search"]

## The pictures of the commands no toolbar button shows, for the rows of the
## right-click menus that have one (assets/ui/tools/). A toolbar button's
## picture is its command's everywhere.
const ICONS: Dictionary = {"copy": "copy", "paste": "paste", "duplicate": "duplicate",
	"delete": "delete", "hide": "hide", "isolate": "isolate", "show_all": "show_all",
	"replace": "replace", "comments": "comment", "lock": "lock", "show_properties": "properties",
	"fit_model": "fit", "grid": "grid", "palette": "search", "select_connected": "select_more",
	"swing": "swing", "enter_assembly": "submodel"}

## A command's word where a bar has a fingertip's room: the phone's row,
## each of whose commands has one here. Rotate, as the tool bar names the
## act: the phone's dock said Turn for it (phonelook, 12-07).
const SHORT: Dictionary = {"panel_parts": "Parts", "panel_colour": "Colour", "rotate_held": "Rotate",
	"tip_held": "Tip", "mode_select": "Select", "delete": "Delete",
	# The studio's tool bar, a word under each picture (docs/STUDIO_LAYOUT.md).
	"mode_place": "Place", "timeline": "Steps", "stability": "Stability", "instructions": "Booklet",
	# The tool bar's Booklet opens its page tools (stepsbar); Print is in them.
	"booklet_tools": "Booklet",
	"mode_move": "Move"}

## The phone's row's last button, every menu's commands: no command.
const MORE := "More"

## The radial menu's rings (radialmenu; ui/components/bw_radial_menu.gd, rung by
## src/ui/radial_rings.gd): by ring, each of its ways (N, NE, E, SE, S, SW, W,
## NW) a command. Fixed: a command keeps its way, and a way with nothing is
## left empty, so the hand learns where each is (docs/NEXTGEN.md 3b and 3c).
## ">ring" opens a second ring of that name; "a|b" is b where it can run and a
## elsewhere (Swap, or Hinge on a part that hangs from one, in one place);
## "more" is the whole menu for what the ring is on. No AI on any ring.
const RADIAL: Dictionary = {
	"part": {"N": "rotate_held", "NE": ">colour", "E": "copy", "SE": "select_connected",
		"S": "delete", "SW": ">hide", "W": "replace|swing", "NW": "more"},
	"parts": {"N": "rotate_held", "NE": ">colour", "E": "copy", "SE": "select_connected",
		"S": "delete", "SW": ">hide", "W": "make_submodel", "NW": "more"},
	"empty": {"N": "mode_place", "NE": ">view", "E": "paste", "SE": "redo", "S": "search_parts",
		"SW": "undo", "W": "timeline", "NW": "more"},
	"hide": {"SW": "hide", "W": "isolate", "S": "show_all"},
	"view": {"NE": "fit", "N": "view_top", "E": "view_right", "S": "view_front", "W": "view_left"},
}

## Simple's rings: its own few verbs, each in the way Full has it, run as
## Simple runs them (SimpleLayer.run_key); its Copy is a copy beside the part.
const SIMPLE_RADIAL: Dictionary = {
	"part": {"N": "rotate_held", "NE": ">colour", "E": "duplicate", "S": "delete"},
	"parts": {"N": "rotate_held", "NE": ">colour", "E": "duplicate", "S": "delete"},
	"empty": {"NE": "fit", "SE": "redo", "S": "search_parts", "SW": "undo"},
}

## What a second ring's item chooses when let go on before its ring opens:
## Colour paints with the colour in hand, Hide hides, View fits.
const RADIAL_THEN: Dictionary = {"colour": "paint", "hide": "hide", "view": "fit"}

## A command's word on the ring, where its short word ([constant SHORT]) or its
## label is longer than a fingertip's room; a second ring's word and name.
const RADIAL_WORDS: Dictionary = {"select_connected": "Connected", "replace": "Swap",
	"swing": "Hinge", "make_submodel": "Group", "mode_place": "Last part", "search_parts": "Search",
	"timeline": "Steps", "show_all": "Show all", "isolate": "Only this", "view_top": "Top",
	"view_right": "Side", "view_front": "Front", "view_left": "Left", "find_colour": "All colours",
	">colour": "Colour", ">hide": "Hide", ">view": "View"}
const RADIAL_RING_NAMES: Dictionary = {"colour": "Colour", "hide": "Hide or show", "view": "View from"}

## The ring's pictures for the commands with none of their own ([member
## Command.icon]), and for its second rings.
const RADIAL_ICONS: Dictionary = {"rotate_held": "rotate", "make_submodel": "submodel",
	"mode_place": "build", "redo": "redo", "undo": "undo", "search_parts": "search",
	"timeline": "timeline", "fit": "fit", "view_top": "orbit", "view_right": "orbit",
	"view_front": "orbit", "view_left": "orbit", "find_colour": "paint", ">colour": "paint",
	">hide": "hide", ">view": "orbit"}

## The command names [param spec], a way of a ring: "a|b" both; none for a
## second ring or "more".
static func radial_names(spec: String) -> PackedStringArray:
	if spec.begins_with(">") or spec == "more":
		return PackedStringArray()
	return PackedStringArray(spec.split("|"))


## The phone's row as [what, word, icon]: PhoneShell's buttons.
static func phone_bar() -> Array:
	var out: Array = []
	for item: Array in PHONE_BAR:
		out.append([item[0], str(SHORT.get(item[1], MORE)), item[2]])
	return out

## The other words a person looks for a command by: another program's
## (Studio's, Blender's, Figma's), a US spelling, a file's kind. Find a
## command finds a command by these as by its own words.
const SYNONYMS: Dictionary = {
	"new": ["blank", "start"], "open": ["load"], "save": ["store", "keep"],
	"save_as": ["copy", "duplicate file", "rename"], "quit": ["exit", "close"],
	"undo": ["back", "revert"], "redo": ["again"], "delete": ["remove", "erase", "trash"],
	"cut_parts": ["clipboard"], "copy": ["clipboard"], "paste": ["clipboard", "insert"],
	"duplicate": ["clone", "copy beside"], "pattern": ["array", "repeat"],
	"select_none": ["deselect", "clear selection"], "select_inverse": ["invert"],
	"select_colour": ["color"], "select_alike": ["color"], "paint": ["color", "recolour", "recolor"],
	"panel_colour": ["color", "palette"], "hidden_colours": ["color"],
	"replace": ["swap", "exchange", "substitute"], "find_replace": ["swap all"],
	"mirror": ["flip", "reflect", "symmetry"], "hide": ["conceal"], "isolate": ["solo", "focus"],
	"show_all": ["unhide", "reveal"], "lock": ["freeze", "pin"], "unlock": ["unfreeze"],
	"make_submodel": ["group", "submodel", "sub-model", "component"],
	"leave_submodel": ["release", "explode group"], "enter_assembly": ["open group", "edit group"],
	"settings": ["preferences", "options", "prefs"], "keys": ["shortcuts", "hotkeys", "keyboard"],
	"sound": ["mute", "unmute", "audio", "sounds", "quiet", "silence"],
	"sound_settings": ["volume", "audio", "haptics", "vibration", "vibrate", "touch feedback"],
	"measure": ["ruler", "distance", "dimension"], "timeline": ["steps", "playback", "animation"],
	"instructions": ["booklet", "manual", "pdf", "print", "steps"],
	"booklet_tools": ["booklet", "instructions", "page", "layout", "callout"],
	"parts_list": ["bom", "bill of materials", "inventory", "price", "prices", "cost", "cheaper"],
	"make_cheaper": ["cheaper", "save money", "cost less", "budget"],
	"shop_settings": ["prices", "price", "bricklink keys", "api keys", "currency"],
	"render": ["photo", "photoreal", "raytrace", "image"], "export_picture": ["png", "screenshot", "image"],
	"export_ldraw": ["ldr", "mpd"], "export_io": ["studio", "io"],
	"export_3d": ["stl", "obj", "glb", "gltf", "3mf", "print"], "import_io": ["studio"],
	"import_ldraw": ["ldr", "mpd"], "import_lxf": ["ldd"],
	"export_bricklink": ["wanted list", "xml", "buy"], "export_rebrickable": ["csv", "buy"],
	"export_pickabrick": ["csv", "buy", "lego shop"],
	"export_csv": ["csv", "spreadsheet", "parts list", "buy"],
	"ortho": ["orthographic", "perspective", "projection"], "xray": ["transparent", "see through"],
	"full_screen": ["fullscreen", "maximise", "maximize"], "grid": ["snap grid"],
	"theme_system": ["theme", "appearance", "automatic", "auto"],
	"theme_light": ["theme", "appearance", "light mode", "day", "white"],
	"theme_dark": ["theme", "appearance", "dark mode", "night", "black"],
	"fit_model": ["zoom to fit", "frame all", "zoom extents"],
	"fit_selection": ["frame selection", "zoom to selection"], "fit": ["zoom to fit", "frame"],
	"minifig": ["figure", "minifigure", "character"], "brickify": ["voxel", "convert", "lego-ize"],
	"mosaic": ["picture", "pixel art"], "stability": ["physics", "strength", "weak", "collapse"],
	"simulate": ["gears", "mechanism", "physics"], "report_bug": ["issue", "problem", "crash"],
	"feedback": ["suggestion", "idea"], "clear": ["empty", "erase all"],
	"explode": ["exploded"], "share": ["link", "publish", "send"],
	"together": ["collaborate", "multiplayer", "live"], "comments": ["note", "annotate"],
	"challenge": ["contest", "competition", "monthly", "quick build"],
	"challenge_enter": ["contest", "competition", "submit", "entry"],
	"split_view": ["second view", "two views"], "palette": ["search", "command", "actions"],
	"mode_select": ["arrow", "pointer"], "mode_place": ["add", "build", "brick"],
	"mode_move": ["translate", "drag"], "mode_rotate": ["turn", "spin"],
	"mode_hinge": ["swing", "bend"], "mode_connect": ["snap", "attach"],
	"mode_wall": ["house", "room", "building", "draw wall", "window", "door"],
	"mode_roof": ["house", "gable", "pitched roof", "tiles", "pantile", "thatch", "slate"],
	"mode_clone": ["copy", "duplicate"], "mode_paint": ["color", "colour", "brush"],
	"mode_hide": ["conceal"], "mode_delete": ["remove", "erase"],
	"mode_orbit": ["turn view", "rotate view"], "mode_pan": ["slide view", "move view"],
	"mode_zoom": ["magnify"], "rotate_held": ["spin"], "tip_held": ["tilt"],
	"step_new": ["add step"], "step_close": ["end step", "add step"], "step_delete": ["remove step"],
	"booklet_page_setup": ["paper", "page size"], "versions": ["history", "backup"],
	"history": ["undo history", "timeline", "go back", "scrub"],
	"library": ["sets", "examples", "gallery"], "collection": ["owned", "inventory"],
	"account": ["sign in", "sign out", "log in", "log out", "profile"],
	"docs": ["help", "manual"], "tour": ["tutorial", "learn"], "whats_this": ["help"],
}

## The layout's every name by command: its menu row, its toolbar group and
## place, its right-click menus, its place on a phone. Read once.
static var _places: Dictionary = {}


static func _index() -> void:
	if not _places.is_empty():
		return
	for menu: Array in MENUS:
		_walk(menu[1], str(menu[0]), str(menu[0]))
	_walk(APP_MENU, APP_MENU_NAME, APP_MENU_NAME)
	for group: Array in TOOLBAR:
		var at: int = 0
		for item: Array in group[2]:
			var spot: Dictionary = _spot(str(item[0]))
			spot["bar"] = str(group[0])
			spot["bar_at"] = at
			spot["icon"] = str(item[1])
			at += 1
	for kind: String in CONTEXT:
		# A submenu's rows are on the menu too (a part's Change parts ›).
		for item: String in named_in(CONTEXT[kind]):
			var on: PackedStringArray = _spot(item).get("on", PackedStringArray())
			on.append(kind)
			_spot(item)["on"] = on
	for item: Array in PHONE_BAR:
		if not str(item[1]).is_empty():
			_spot(str(item[1]))["phone"] = "bar"
			if not str(item[2]).is_empty() and not _spot(str(item[1])).has("icon"):
				_spot(str(item[1]))["icon"] = str(item[2])
	for item: String in MORE_TILES:
		if not _spot(item).has("phone"):
			_spot(item)["phone"] = "tile"
	for rings: Array in [[RADIAL, ""], [SIMPLE_RADIAL, "simple "]]:
		for ring: String in rings[0]:
			var ways: Dictionary = rings[0][ring]
			for way: String in ways:
				for name: String in radial_names(str(ways[way])):
					var radial: PackedStringArray = _spot(name).get("radial", PackedStringArray())
					radial.append("%s%s %s" % [rings[1], ring, way])
					_spot(name)["radial"] = radial


static func _spot(name: String) -> Dictionary:
	if not _places.has(name):
		_places[name] = {}
	return _places[name]


static func _walk(items: Array, path: String, group: String) -> void:
	for item: String in items:
		if item == "-":
			continue
		if item.begins_with(">"):
			var kind: String = item.substr(1)
			if SUBMENUS.has(kind):
				_walk(SUBMENUS[kind], path + Keymap.INTO + str(SUBMENU_WORDS[kind]), group)
			continue
		var spot: Dictionary = _spot(item)
		# A command's home is the first menu that lists it.
		if not spot.has("menu"):
			spot["menu"] = path
			spot["group"] = group


func _place(command: Command) -> void:
	_index()
	var spot: Dictionary = _places.get(command.name, {})
	command.menu = str(spot.get("menu", ""))
	command.group = str(spot.get("group", ""))
	command.bar = str(spot.get("bar", ""))
	command.bar_at = int(spot.get("bar_at", -1))
	command.icon = str(spot.get("icon", ICONS.get(command.name, "")))
	command.on = spot.get("on", PackedStringArray())
	command.phone = str(spot.get("phone", ""))
	command.modes = "both" if command.name in SIMPLE else "full"
	command.short = str(SHORT.get(command.name, ""))
	command.radial = spot.get("radial", PackedStringArray())
	command.synonyms = PackedStringArray(SYNONYMS.get(command.name, []))


## Where [param name] lives: its menu row ("Edit › Select by"), the app's own
## menu's name, a right-click menu's, its toolbar group's, or "" for one
## only a key reaches.
static func home(name: String) -> String:
	_index()
	var spot: Dictionary = _places.get(name, {})
	if spot.has("menu"):
		return str(spot["menu"])
	for kind: String in spot.get("on", PackedStringArray()):
		return str(CONTEXT_WORDS[kind])
	if spot.has("bar"):
		return "Toolbar" + Keymap.INTO + str(spot["bar"])
	return ""


## The menus as a phone's More lists them (PhoneShell). The app's menu's
## rows go under Help too, where About and the docs were before the phone's
## bar had the mark; finding a command by typing is for a keyboard.
static func touch_menus() -> Array:
	var out: Array = []
	for menu: Array in MENUS:
		var items: Array = menu[1]
		if str(menu[0]) == "Help":
			items = items.filter(func(item: String) -> bool: return item != "palette")
		out.append([menu[0], items])
	return out


## The commands a list of places names, submenus walked: what a menu, a
## right-click menu or the toolbar can run.
static func named_in(items: Array) -> Array[String]:
	var out: Array[String] = []
	for item: Variant in items:
		var name: String = str(item[0]) if item is Array else str(item)
		if name.begins_with("-") or name.begins_with("@"):
			continue
		if name.begins_with(">"):
			if SUBMENUS.has(name.substr(1)):
				out.append_array(named_in(SUBMENUS[name.substr(1)]))
			continue
		out.append(name)
	return out


## What is wrong with the layout against the commands there are: a name no
## command has, a command in two menus, a submenu with no words, two
## commands of one place under one name, two commands anywhere that say the
## same words, or one that can be greyed and never says why. Empty when all
## is well; the registry probe and tests/test_commands.py hold it so.
func faults() -> PackedStringArray:
	var out := PackedStringArray()
	# One name a command (uxaudit4 item 8): Find a command listed two rows
	# of Parts list with two reasons, the step's and the model's.
	var said: Dictionary = {}
	for name: String in by_name:
		var command: Command = by_name[name]
		var words: String = command.label().to_lower()
		if said.has(words):
			out.append("%s and %s both say %s" % [said[words], name, command.label()])
		said[words] = name
		# What would let it run, said beside it greyed (Shell.why_not).
		if command.can.is_valid() and command.needs.is_empty():
			out.append("%s can be greyed and never says why" % name)
	var homes: Dictionary = {}
	var lists: Array = []
	for menu: Array in MENUS:
		lists.append([str(menu[0]), menu[1]])
	for kind: String in SUBMENUS:
		if not SUBMENU_WORDS.has(kind):
			out.append("the submenu %s has no words" % kind)
		lists.append([kind, SUBMENUS[kind]])
	for at: int in lists.size():
		for item: String in lists[at][1]:
			if item == "-" or item.begins_with(">"):
				continue
			if not by_name.has(item):
				out.append("%s lists %s, which no command is" % [lists[at][0], item])
			elif homes.has(item):
				out.append("%s is in %s and in %s" % [item, homes[item], lists[at][0]])
			else:
				homes[item] = lists[at][0]
	# Every command in exactly one of the six menus (menus2), or at a control
	# of the bar (BAR_HOMES): the app's own menu (the mark's, a phone's Menu)
	# shows some of Help's again.
	for name: String in by_name:
		if not homes.has(name) and not BAR_HOMES.has(name):
			out.append("%s is in no menu" % name)
	for name: String in BAR_HOMES:
		if not by_name.has(name):
			out.append("BAR_HOMES lists %s, which no command is" % name)
		elif homes.has(name):
			out.append("%s is in %s and has its home at the bar too" % [name, homes[name]])
	for item: String in APP_MENU:
		if item != "-" and not by_name.has(item):
			out.append("%s lists %s, which no command is" % [APP_MENU_NAME, item])
	for item: String in MENU_ICONS.keys() + RIGHT_CLICK_ICONS.keys():
		var named: String = item.trim_prefix(">")
		if not (by_name.has(named) or SUBMENUS.has(named) or named == "recent" or named == "history"):
			out.append("%s has a menu picture and is no command" % item)
	for icon: Variant in MENU_ICONS.values() + RIGHT_CLICK_ICONS.values():
		if not BwLineIcons.SHAPES.has(str(icon)):
			out.append("no line picture %s" % icon)
	for group: Array in TOOLBAR:
		for item: Array in group[2]:
			var name: String = str(item[0])
			if BAR_ITEMS.has(name):
				continue
			if not by_name.has(name):
				out.append("the toolbar's %s lists %s, which no command is" % [group[0], name])
			if not ResourceLoader.exists("res://assets/ui/tools/%s.svg" % item[1]):
				out.append("the toolbar's %s has no icon %s" % [name, item[1]])
	for kind: String in CONTEXT:
		var seen: Dictionary = {}
		for item: String in CONTEXT[kind]:
			if item.begins_with("-"):
				continue
			if item.begins_with(">"):
				if not SUBMENUS.has(item.substr(1)):
					out.append("the menu on a %s opens %s, which no submenu is" % [kind, item])
				continue
			if not by_name.has(item):
				out.append("the menu on a %s lists %s, which no command is" % [kind, item])
				continue
			var words: String = (by_name[item] as Command).words
			if seen.has(words):
				out.append("the menu on a %s has %s twice, for %s and %s" % [kind, words, seen[words], item])
			seen[words] = item
	for item: Array in PHONE_BAR:
		if not str(item[1]).is_empty() and not by_name.has(str(item[1])):
			out.append("the phone's bar lists %s, which no command is" % item[1])
		elif not str(item[1]).is_empty() and not SHORT.has(str(item[1])):
			out.append("the phone's bar's %s has no short word" % item[1])
	for item: String in MORE_TILES + SIMPLE + PART_BY_USE:
		if item != "recent" and not item.begins_with("-") and not by_name.has(item):
			out.append("%s is named for a phone or Simple, and no command is" % item)
	out.append_array(more_faults())
	for name: String in SHORT.keys() + SYNONYMS.keys() + ICONS.keys():
		if not by_name.has(name):
			out.append("%s has words or a picture of its own, and no command is" % name)
	for name: String in ICONS:
		if not ResourceLoader.exists("res://assets/ui/tools/%s.svg" % ICONS[name]):
			out.append("%s has no icon %s" % [name, ICONS[name]])
	# The radial menu's rings: each way a command, a second ring that is one, a
	# way named once; their words and pictures for commands there are.
	const WAYS: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	for rings: Dictionary in [RADIAL, SIMPLE_RADIAL]:
		for ring: String in rings:
			for way: String in rings[ring]:
				var spec: String = str(rings[ring][way])
				if not way in WAYS:
					out.append("the radial menu's %s ring has a way %s" % [ring, way])
				if spec.begins_with(">") and not RADIAL.has(spec.substr(1)) and spec != ">colour":
					out.append("the radial menu's %s ring opens %s, which no ring is" % [ring, spec])
				for name: String in radial_names(spec):
					if not by_name.has(name):
						out.append("the radial menu's %s ring lists %s, which no command is" % [ring, name])
	for name: String in RADIAL_WORDS.keys() + RADIAL_ICONS.keys():
		if not name.begins_with(">") and not by_name.has(name):
			out.append("%s has the radial menu's words or picture, and no command is" % name)
	for name: String in RADIAL_ICONS:
		if not ResourceLoader.exists("res://assets/ui/tools/%s.svg" % RADIAL_ICONS[name]):
			out.append("%s has no icon %s" % [name, RADIAL_ICONS[name]])
	return out
