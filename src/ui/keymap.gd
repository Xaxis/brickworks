## Which key does what: the app's own keys, a preset after the program a
## person comes from (Studio's, Mecabricks', LDCad's), and the keys they
## set themselves in the keys sheet (APP_UX A11).
##
## The app's keys are where they always were, in the handlers that answer
## them (EditVerbs, Shell, Main) and in the menus' table (Shell._define).
## This does not move them: it reads a key as the person's keymap has it
## and hands the handlers the key they know. Studio's C is the Clone tool;
## a press of C is taken here for the Clone tool and run. Studio's right
## arrow turns the part; it reaches the handlers as R, and so turns as R
## does, about a joint, in hand or on the model, with a number typed after
## it. And the key a preset took a command off does nothing, rather than
## what it did before: Studio's L is the Hide tool, never the lock.
##
## Every action is a command of the menus, by its name there, or one of
## [constant KEY_ACTIONS], what a key does that is in no menu (the other
## way of R, the arrows, the colours), or a colour key (ColourKeys). Each
## has the key that does it out of the box, which the handlers answer, or
## none, when it is only run.
##
## Kept on this device with the layout (ShellPrefs "key_preset" and
## "keys"), and with the account for somebody signed in (KeymapSync), so a
## new browser has their keys once they sign in.
class_name Keymap
extends RefCounted

const CTRL := KEY_MASK_CMD_OR_CTRL
const SHIFT := KEY_MASK_SHIFT
const ALT := KEY_MASK_ALT

## The presets, in the order Settings and the keys sheet offer them.
const PRESETS: Array[String] = ["brickworks", "studio", "mecabricks", "ldcad"]
const PRESET_NAMES: Dictionary = {"brickworks": "Brickworks", "studio": "BrickLink Studio",
	"mecabricks": "Mecabricks", "ldcad": "LDCad"}

## What a key does that no menu holds: [name, words, the key that does it].
## A key of 0 is an action no key does out of the box, which a preset or a
## person binds: Studio's arrows turn the part, as R does (Main reads the
## key as R), and Shift with them turns it by 45°, which Main does itself.
const KEY_ACTIONS: Array = [
	["turn_back", "turn the other way", SHIFT | KEY_R],
	["tip_back", "tip it back", SHIFT | KEY_T],
	["swing_back", "swing it back", SHIFT | KEY_J],
	["colour_back", "the colour before", KEY_BRACKETLEFT],
	["colour_on", "the colour after", KEY_BRACKETRIGHT],
	["pick", "take the part under the pointer into hand", KEY_G],
	["lift", "lift the part under the pointer, or the selection, to move it", KEY_X],
	["nudge_forward", "move the selection away; with none, slide the view", KEY_W],
	["nudge_left", "move the selection left; with none, slide the view", KEY_A],
	["nudge_back", "move the selection nearer; with none, slide the view", KEY_S],
	["nudge_right", "move the selection right; with none, slide the view", KEY_D],
	["arrow_up", "move the selection away; with none, tilt the view", KEY_UP],
	["arrow_down", "move the selection nearer; with none, tilt the view", KEY_DOWN],
	["arrow_left", "move the selection left; with none, turn the view", KEY_LEFT],
	["arrow_right", "move the selection right; with none, turn the view", KEY_RIGHT],
	["raise", "raise the selection; with none, zoom in", KEY_PAGEUP],
	["lower", "lower the selection; with none, zoom out", KEY_PAGEDOWN],
	["zoom_in", "zoom in", KEY_EQUAL],
	["zoom_out", "zoom out", KEY_MINUS],
	["search", "search the parts", KEY_SLASH],
	["part_left", "turn the part in hand, or the selection, left", 0],
	["part_right", "turn the part in hand, or the selection, right", 0],
	["part_forward", "tip the part in hand, or the selection, forward", 0],
	["part_back", "tip the part in hand, or the selection, back", 0],
	["part_left_45", "turn the selection 45° left", 0],
	["part_right_45", "turn the selection 45° right", 0],
	# Studio's Cycle Select Mode (Shell.cycle_select).
	["select_cycle", "select the same colour, the same part, both, or all joined, in turn", 0],
]

## A command with no key of its own that one of those keys does the same as:
## its menu row and Find a command say that key ([method shown_key]). Help ›
## Search the parts said none, while / did it (uxaudit5).
const SAME_AS: Dictionary = {"search_parts": "search"}


## The key that runs command [param name] now, as its row says it: its own,
## else the key of the action it is the same as ([constant SAME_AS]); 0 for
## none.
static func shown_key(name: String) -> int:
	var own_key: int = key_of(name)
	if own_key == 0 and SAME_AS.has(name):
		return key_of(str(SAME_AS[name]))
	return own_key


## The key each of those 0s is done by: a press of it reaches the handlers
## as this one.
const DONE_AS: Dictionary = {"part_left": SHIFT | KEY_R, "part_right": KEY_R,
	"part_forward": KEY_T, "part_back": SHIFT | KEY_T}

## Each preset's keys where they are not the app's own: an action and its
## key, or 0 for none. Anything a preset does not name keeps the app's key,
## unless the preset gave that key to something else.
##
## The app's own preset gives the tools that had none theirs: Shift and a
## letter, beside the key that does the same to a selection (X lifts,
## Shift-X the Move tool) or near it. And the selections a person makes
## most, Alt and the letter they start with (Alt-C the same colour, Alt-P
## the same part, Alt-J all joined, Alt-I the opposite): every letter alone
## is a tool or a verb, and Alt with these is no browser's. The colour keys
## are ColourKeys'.
##
## Studio's are its shortcut page's defaults (studiohelp 5706320095255):
## its tools V, H, C and L, Ctrl-L to hide, its arrows that turn, WASD that
## move, Ctrl-U to release a sub-model, Ctrl-T for a step and Shift-V to
## cycle the select modes. Studio leaves Paint, Connect, Frame selection and
## its favourite colours with no key, and so does this.
## Mecabricks': W selects, D clones, M moves, F reshapes a flexible part;
## its S, snap, is Connect's. LDCad's (melkert.net/LDCad/docs/keys): M the
## move pin, C centres on the selection, Z fits, V switches the projection,
## H hides, Ctrl-Shift-H shows all, Insert the part again; Find and replace,
## the app's Ctrl-Shift-H, is Ctrl-Shift-F there.
##
## Connect is the app's N; Studio's keep that, having none of their own.
## LDCad's Space swaps its split views for one large one, and Space is kept
## for itself here (FIXED): View › Split keeps its F8 in LDCad's keys, as
## in every preset, none of which gives F8 to anything else.
## A name no command has is passed over, so a line may go in before its
## command does.
const PRESET_KEYS: Dictionary = {
	"brickworks": {
		"mode_move": SHIFT | KEY_X, "mode_rotate": SHIFT | KEY_O, "mode_hinge": SHIFT | KEY_I,
		"mode_clone": SHIFT | KEY_V, "mode_paint": SHIFT | KEY_P, "mode_hide": SHIFT | KEY_G,
		"mode_delete": SHIFT | KEY_DELETE,
		# wallroof: Wall beside W, Roof on U (R and its Shift turn a part).
		"mode_wall": SHIFT | KEY_W, "mode_roof": SHIFT | KEY_U,
		"select_colour": ALT | KEY_C, "select_part": ALT | KEY_P,
		"select_connected": ALT | KEY_J, "select_inverse": ALT | KEY_I,
		# The step showing moved, merged and taken out, Alt beside the keys
		# that move the selection (Shift-[ and ]) and end a step (E); Alt-T
		# the selection to any step, its number typed (steps3).
		"step_earlier": ALT | KEY_BRACKETLEFT, "step_later": ALT | KEY_BRACKETRIGHT,
		"step_merge": ALT | KEY_E, "step_delete": ALT | KEY_DELETE, "step_to": ALT | KEY_T,
		# The commands a builder reaches for often that had no key
		# (docs/app_ux3/keys.md, 2026-11-05). The field's key where it has
		# one: LDCad's Ctrl-Shift-A selects nothing, LeoCAD's Ctrl-F finds a
		# part in the model. The rest Alt and a letter of the menu row, the
		# word's first that is free: Alt-A the same part And colour, Alt-R
		# Replace, Alt-G the stud Grid, Alt-K checK stability, Alt-U simUlate,
		# Alt-O mOtions and Alt-N the refereNce picture. Instructions was
		# Alt-B, the booklet beside B's timeline, until menus2.
		"select_none": CTRL | SHIFT | KEY_A, "select_alike": ALT | KEY_A,
		"select_find": CTRL | KEY_F, "replace": ALT | KEY_R, "grid": ALT | KEY_G,
		"stability": ALT | KEY_K, "simulate": ALT | KEY_U, "pose": ALT | KEY_O,
		# Print instructions… on every app's print key (menus2, menu.png).
		"reference": ALT | KEY_N, "instructions": CTRL | KEY_P,
		# keys2 (docs/app_ux3/keys.md, 2026-11-06): the rest a builder
		# reaches for once a model or more. Render on F9, the render key of
		# the wider 3D field (3ds Max, LightWave, Modo): no LEGO® CAD keys
		# it, and Blender's F12 is a browser's own. Its queue beside it, on
		# Shift-F9. The cut shapes Alt and a letter of their word, as above:
		# Alt-X the boX, Alt-Y the cYlinder, and the sphere, whose letters
		# all have keys, Alt-Z beside the box's. The booklet's Page setup
		# Ctrl-Shift-B, beside Alt-B, the booklet itself: the Mac's own
		# Page Setup key, Cmd-Shift-P, is a browser's, Firefox's private
		# window. The Pick a Brick list Alt-L, LEGO®'s L. The
		# Library Ctrl-Shift-O, beside Open's Ctrl-O, another way to open a
		# model (as a browser's own Library is).
		"render": KEY_F9, "render_queue": SHIFT | KEY_F9,
		"cut_box": ALT | KEY_X, "cut_sphere": ALT | KEY_Z, "cut_cylinder": ALT | KEY_Y,
		"booklet_page_setup": CTRL | SHIFT | KEY_B, "export_pickabrick": ALT | KEY_L,
		"library": CTRL | SHIFT | KEY_O,
		# savedviews (APP_UX5 #8): the views kept with the model (SavedViews),
		# Alt-Shift and a digit for each of the first nine, beside the digits
		# alone that are the views every model has, and Alt-V to keep the one
		# looked from, a letter of its row (Save this View). No browser keeps
		# Alt-Shift and a digit, as Firefox on Linux keeps Alt and a digit and
		# every browser Ctrl and one; Shift and Ctrl-Shift with them are the
		# colour keys (ColourKeys).
		"save_view": ALT | KEY_V,
		"saved_view_1": ALT | SHIFT | KEY_1, "saved_view_2": ALT | SHIFT | KEY_2,
		"saved_view_3": ALT | SHIFT | KEY_3, "saved_view_4": ALT | SHIFT | KEY_4,
		"saved_view_5": ALT | SHIFT | KEY_5, "saved_view_6": ALT | SHIFT | KEY_6,
		"saved_view_7": ALT | SHIFT | KEY_7, "saved_view_8": ALT | SHIFT | KEY_8,
		"saved_view_9": ALT | SHIFT | KEY_9,
		# bugreport (2026-11-09): Help, Report a bug…, Alt-Shift-R, Report
		# beside Alt-R's Replace. Chrome's own Report an issue is Alt-Shift-I,
		# which a browser keeps for itself; no browser keeps Alt-Shift-R.
		"report_bug": ALT | SHIFT | KEY_R,
		# stepnames (APP_UX6 #9): the step showing named, Shift-F2 beside F2,
		# which renames a sub-assembly as F2 renames in every program.
		"step_name": SHIFT | KEY_F2,
		# pointat (APP_UX8 #17): Point it out to the others, over the part
		# the pointer is on, as a game's ping is a key over the place. Every
		# letter of its row has an Alt key already; Alt-W has none here, and
		# no browser keeps it.
		"together_point": ALT | KEY_W,
	},
	"studio": {
		"mode_select": KEY_V, "mode_hinge": KEY_H, "mode_clone": KEY_C, "mode_hide": KEY_L,
		"hide": CTRL | KEY_L, "show_all": CTRL | SHIFT | KEY_L,
		"select_inverse": CTRL | SHIFT | KEY_V, "select_cycle": SHIFT | KEY_V,
		"make_submodel": CTRL | KEY_G, "leave_submodel": CTRL | KEY_U,
		"step_new": CTRL | KEY_T,
		"part_left": KEY_LEFT, "part_right": KEY_RIGHT,
		"part_forward": KEY_UP, "part_back": KEY_DOWN,
		"part_left_45": SHIFT | KEY_LEFT, "part_right_45": SHIFT | KEY_RIGHT,
		"fit_model": CTRL | KEY_0, "zoom_in": CTRL | KEY_EQUAL, "zoom_out": CTRL | KEY_MINUS,
		"search": CTRL | KEY_F,
		"paint": 0,
		# Studio's Ctrl-F searches its palette, so finding a part in the
		# model takes Shift with it.
		"select_find": CTRL | SHIFT | KEY_F,
	},
	"mecabricks": {
		"mode_select": KEY_W, "mode_clone": KEY_D, "mode_move": KEY_M, "reshape_flex": KEY_F,
		"mode_connect": KEY_S, "nudge_forward": 0, "nudge_left": 0, "nudge_back": 0, "nudge_right": 0,
	},
	"ldcad": {
		"mode_move": KEY_M, "fit_selection": KEY_C, "fit_model": KEY_Z, "ortho": KEY_V,
		"hide": KEY_H, "show_all": CTRL | SHIFT | KEY_H, "select_none": CTRL | SHIFT | KEY_A,
		"leave_assembly": SHIFT | KEY_N, "mode_place": KEY_INSERT,
		"step_close": CTRL | KEY_INSERT,
		# LDCad's Ctrl-Shift-H shows all and its Ctrl-H brings back the last
		# hidden, so Find and replace (the app's Ctrl-Shift-H) takes
		# Ctrl-Shift-F. LDCad has none of its own; its people write LDraw
		# in Notepad++ and VS Code, whose Ctrl-Shift-F finds across every
		# file with Replace beside it, as this does across every sub-model,
		# and Ctrl-F here finds a part in the model (smalls4).
		"find_replace": CTRL | SHIFT | KEY_F,
	},
}

## What a preset's keys do on the timeline, as its own step mode has them
## (steps3): Studio's step editor moves the selection a step with Ctrl-A
## and Ctrl-D (studiohelp 7123810151063), LDCad goes up and down the steps
## with Page Up and Page Down, to its end and start with Ctrl. A command
## by name, or the timeline's own key. Off the timeline they are what they
## always were: Studio's Ctrl-A selects all, LDCad's Page Up raises.
const TIMELINE_PRESET_KEYS: Dictionary = {
	"studio": {CTRL | KEY_A: "step_prev", CTRL | KEY_D: "step_next"},
	"ldcad": {KEY_PAGEUP: KEY_RIGHT, KEY_PAGEDOWN: KEY_LEFT, CTRL | KEY_PAGEUP: KEY_END,
		CTRL | KEY_PAGEDOWN: KEY_HOME},
}

## Keys that are never anybody's to set: out of whatever is open, put down,
## the panels and the keys' way round them, play, the ends of the
## timeline, and this sheet itself, so a person can always find their way
## back to it.
const FIXED: Array[int] = [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_TAB, KEY_F6, KEY_SPACE,
	KEY_HOME, KEY_END, KEY_F1, KEY_BACKSPACE]

## Keys a browser keeps for itself, which a page never hears: a preset's
## binding to one is passed over there, and a person cannot choose one.
const BROWSER_KEEPS: Array[int] = [CTRL | KEY_N, CTRL | KEY_T, CTRL | KEY_W,
	CTRL | SHIFT | KEY_N, CTRL | SHIFT | KEY_T, CTRL | SHIFT | KEY_W, CTRL | KEY_TAB,
	CTRL | SHIFT | KEY_TAB, CTRL | KEY_R, CTRL | SHIFT | KEY_R]

## The keys a timeline being played answers, whatever the keymap: its own.
const TIMELINE_KEYS: Array[int] = [KEY_LEFT, KEY_RIGHT, KEY_HOME, KEY_END, KEY_SPACE]

## Between a menu and its submenu, as the docs and Find a command write it.
const INTO := " › "
## What Shift makes of a key, as a browser names it: back to the key.
const UNSHIFTED: Dictionary = {KEY_BRACELEFT: KEY_BRACKETLEFT, KEY_BRACERIGHT: KEY_BRACKETRIGHT,
	KEY_PLUS: KEY_EQUAL, KEY_UNDERSCORE: KEY_MINUS, KEY_ASCIITILDE: KEY_QUOTELEFT,
	KEY_EXCLAM: KEY_1, KEY_AT: KEY_2, KEY_NUMBERSIGN: KEY_3, KEY_DOLLAR: KEY_4,
	KEY_PERCENT: KEY_5, KEY_ASCIICIRCUM: KEY_6, KEY_AMPERSAND: KEY_7, KEY_ASTERISK: KEY_8,
	KEY_PARENLEFT: KEY_9, KEY_PARENRIGHT: KEY_0, KEY_COLON: KEY_SEMICOLON,
	KEY_QUOTEDBL: KEY_APOSTROPHE, KEY_LESS: KEY_COMMA, KEY_GREATER: KEY_PERIOD,
	KEY_QUESTION: KEY_SLASH, KEY_BAR: KEY_BACKSLASH}

## Every action's key out of the box (the handlers' own) and its words.
static var _native: Dictionary = {}
static var _words: Dictionary = {}
## Now: each action's key (0 for none), and each key's action.
static var _bound: Dictionary = {}
static var _by_key: Dictionary = {}
## Each key's action out of the box.
static var _native_of: Dictionary = {}
static var _built: bool = false
## The web, where the browser keeps some keys: set by a check to try them.
static var web: bool = OS.has_feature("web")

## Shell (the menus' table and how a key is written), ColourKeys and
## ModelBar, reached by their paths and never by name. Through them this
## named Main, the bars and the panels, and nineteen of those name Keymap
## back: so forty scripts joined the first screen's largest cycle, which
## compiles in one load and holds the parse of every script of it until that
## load ends (BrickworksLoop): what an iPhone's Wasm memory grew to at the
## start (phonefit, 2026-11-29). Each of them is made before a key is read:
## the menus are what tell this the commands (Shell._add, learn).
const SHELL := "res://src/ui/shell.gd"
const COLOUR_KEYS := "res://src/ui/colour_keys.gd"
const MODEL_BAR := "res://src/ui/model_bar.gd"

## Each of those scripts, loaded the first time a key is read and kept, as
## naming them kept them: phonefit's load() at every lookup was a load each
## time a hint, a tooltip or the bar's line said a key (filled, said,
## written), several a line (phonefit2, 2026-11-29: keymap_cost_probe). Kept
## as [member _bound] and the rest are: Keymap's tables are the main
## thread's, made as the menus are (Shell._add, learn) and read by what
## shows keys.
static var _shell_script: GDScript = null
static var _colour_keys_script: GDScript = null
static var _model_bar_script: GDScript = null


static func _shell() -> GDScript:
	if _shell_script == null:
		_shell_script = load(SHELL)
	return _shell_script


static func _colour_keys() -> GDScript:
	if _colour_keys_script == null:
		_colour_keys_script = load(COLOUR_KEYS)
	return _colour_keys_script


static func _model_bar() -> GDScript:
	if _model_bar_script == null:
		_model_bar_script = load(MODEL_BAR)
	return _model_bar_script


## A command of the menus' table and its key (Shell._add).
static func learn(name: String, words: String, accel: int) -> void:
	_native[name] = accel
	_words[name] = words.trim_suffix("…")
	_built = false


static func _learn_own() -> void:
	if _words.has(KEY_ACTIONS[0][0]):
		return
	for action: Array in KEY_ACTIONS:
		_native[action[0]] = action[2]
		_words[action[0]] = action[1]
	var colour_keys: GDScript = _colour_keys()
	for action: String in colour_keys.ACTIONS:
		_native[action] = 0
		_words[action] = colour_keys.words(action)


## The preset chosen: one of [constant PRESETS].
static func preset() -> String:
	var chosen: String = str(ShellPrefs.value("key_preset"))
	return chosen if chosen in PRESETS else "brickworks"


## The keys a person set themselves: action -> key, 0 for none.
static func own() -> Dictionary:
	return ShellPrefs.value("keys")


static func use(chosen: String) -> void:
	if not chosen in PRESETS:
		return
	ShellPrefs.put("key_preset", chosen)
	_changed()


## Whether [param action] is one this knows: a command, or a key's own.
static func has(action: String) -> bool:
	_learn_own()
	return _words.has(action)


static func words(action: String) -> String:
	_learn_own()
	return str(_words.get(action, action))


## The key [param action] has now; 0 for none.
static func key_of(action: String) -> int:
	_build()
	return int(_bound.get(action, 0))


## The action [param accel] is the key of now, or "".
static func action_of(accel: int) -> String:
	_build()
	return str(_by_key.get(accel, ""))


## The action [param accel] is the key of out of the box, or "".
static func native_action(accel: int) -> String:
	_build()
	return str(_native_of.get(accel, ""))


## As the menus write it: "Ctrl+Z"; "" for none.
static func written(action: String) -> String:
	return _shell().key_text(key_of(action))


## As the keys list writes it: "Ctrl-shift-S", "shift-R", "F2"; "" for none.
static func listed(action: String) -> String:
	return listed_key(key_of(action))


const NAMED: Dictionary = {KEY_PAGEUP: "Page Up", KEY_PAGEDOWN: "Page Down",
	KEY_ESCAPE: "Esc", KEY_LEFT: "Left", KEY_RIGHT: "Right", KEY_UP: "Up", KEY_DOWN: "Down"}


static func listed_key(accel: int) -> String:
	if accel == 0:
		return ""
	var code: int = accel & KEY_CODE_MASK
	var shell: GDScript = _shell()
	var parts: PackedStringArray = str(shell.key_text(accel & ~KEY_CODE_MASK | KEY_A)).split("+")
	parts[parts.size() - 1] = str(NAMED[code]) if NAMED.has(code) else str(shell.key_text(code))
	for n: int in parts.size() - 1:
		if parts[n] != EditVerbs.held_key():
			parts[n] = parts[n].to_lower()
	return "-".join(parts)


## A key press as a key and its modifiers: Shift with a symbol is the key
## under it, as the desktop names it and a browser does not. Shift with a
## key of the digit row is that digit, wherever the layout has the symbol
## (the colour keys, ColourKeys): a UK keyboard's Shift-3 is £, and a French
## one's digits are all shifted.
static func accel_of(key: InputEventKey) -> int:
	var code: int = key.keycode
	if key.shift_pressed and UNSHIFTED.has(code):
		code = UNSHIFTED[code]
	if key.shift_pressed and key.physical_keycode >= KEY_0 and key.physical_keycode <= KEY_9:
		code = key.physical_keycode
	var accel: int = code
	if key.ctrl_pressed or key.meta_pressed:
		accel |= CTRL
	if key.shift_pressed:
		accel |= SHIFT
	if key.alt_pressed:
		accel |= ALT
	return accel


## What a key press is to the handlers, as the keymap has it:
## - the press itself, when it is the key it always was;
## - another press, the key that does what this one is bound to;
## - a String, an action to run that no key does out of the box;
## - null, a key this keymap took off what it did and gave to nothing.
## [param timeline]: a timeline is being played, which keeps its own keys.
static func read(key: InputEventKey, timeline: bool = false) -> Variant:
	_build()
	if key.keycode in [KEY_SHIFT, KEY_CTRL, KEY_META, KEY_ALT]:
		return key
	if key.keycode in FIXED or (timeline and key.keycode in TIMELINE_KEYS):
		return key
	var pressed: int = accel_of(key)
	_on_timeline = timeline
	var stepping: Variant = on_timeline(pressed) if timeline else null
	if stepping is String:
		return stepping
	if stepping != null:
		return press_of(int(stepping), key)
	var action: String = str(_by_key.get(pressed, ""))
	if action.is_empty():
		var was: String = str(_native_of.get(pressed, _native_of.get(pressed & KEY_CODE_MASK, "")))
		if not was.is_empty() and int(_bound.get(was, 0)) != int(_native[was]):
			return null
		return key
	var does: int = int(DONE_AS.get(action, _native.get(action, 0)))
	if does == 0:
		return action
	if does == pressed:
		return key
	return press_of(does, key)


## What [param accel] does on the timeline under the preset chosen
## ([constant TIMELINE_PRESET_KEYS]): a command, a key of the timeline's, or
## null where it does what it does anywhere.
static func on_timeline(accel: int) -> Variant:
	return (TIMELINE_PRESET_KEYS.get(preset(), {}) as Dictionary).get(accel)


## Whether the last key read was read on the timeline: a key the preset
## steps with there does not also zoom while it is held (held_as_ever).
static var _on_timeline: bool = false


## A press of [param accel], held as [param like] is (down or up, a repeat).
static func press_of(accel: int, like: InputEventKey = null) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = accel & KEY_CODE_MASK
	event.physical_keycode = event.keycode
	event.pressed = like == null or like.pressed
	event.echo = like != null and like.echo
	if accel & CTRL:
		if EditVerbs.on_mac():
			event.meta_pressed = true
		else:
			event.ctrl_pressed = true
	event.shift_pressed = accel & SHIFT != 0
	event.alt_pressed = accel & ALT != 0
	return event


## Whether a key held down still does what it always did: the view's keys
## held (Main._steer_from_keys) ask, and a key a preset gave to a tool
## does not slide the view while it is held.
static func held_as_ever(keycode: int) -> bool:
	_build()
	if _on_timeline and on_timeline(keycode) != null:
		return false
	var was: String = str(_native_of.get(keycode, ""))
	if _by_key.has(keycode) and str(_by_key[keycode]) != was:
		return false
	return was.is_empty() or int(_bound.get(was, 0)) == keycode


## Set [param action]'s key, or none with 0. "" when it is set, or why not
## in a few words: the key is another's, or the browser's, or not to be set.
static func bind(action: String, accel: int) -> String:
	_build()
	if not has(action):
		return "No such command"
	var trouble: String = why_not(action, accel)
	if not trouble.is_empty():
		return trouble
	var mine: Dictionary = own().duplicate()
	mine[action] = accel
	ShellPrefs.put("keys", mine)
	_changed()
	return ""


## Why [param accel] cannot be [param action]'s key; "" when it can.
static func why_not(action: String, accel: int) -> String:
	if accel == 0:
		return ""
	var code: int = accel & KEY_CODE_MASK
	if code in FIXED or code in [KEY_SHIFT, KEY_CTRL, KEY_META, KEY_ALT]:
		return "%s is kept for itself" % listed_key(accel)
	if not settable(action):
		return "%s stays %s" % [words(action), listed_key(int(_native[action]))]
	if web and accel in BROWSER_KEEPS:
		return "the browser keeps %s for itself" % listed_key(accel)
	var holder: String = action_of(accel)
	if not holder.is_empty() and holder != action:
		return "%s is already the key for %s" % [listed_key(accel), words(holder)]
	return ""


## Whether a person may set [param action]'s key: not one done by a key
## that is never anybody's (Enter into a sub-assembly, F1 for this sheet).
static func settable(action: String) -> bool:
	_learn_own()
	return has(action) and not (int(_native.get(action, 0)) & KEY_CODE_MASK) in FIXED


## Back to the preset's keys alone.
static func reset() -> void:
	ShellPrefs.put("keys", {})
	_changed()


## A change kept with the keys but made elsewhere (a favourite colour,
## ColourKeys): when, as for a key.
static func touched() -> void:
	_changed()


## A change made here: when, for the newer of this device's keys and the
## account's to win (KeymapSync).
static func _changed() -> void:
	ShellPrefs.put("keys_at", Time.get_unix_time_from_system())
	_built = false


## The keys as the account keeps them: the preset, the keys set over it,
## the favourite colours (ColourKeys) and when.
static func kept() -> Dictionary:
	return {"preset": preset(), "own": own(), "colours": _colour_keys().favourites(),
		"at": float(ShellPrefs.value("keys_at"))}


## The account's keys, taken here as they are (KeymapSync). False when
## what came is not keys.
static func take(theirs: Dictionary) -> bool:
	var chosen: String = str(theirs.get("preset", ""))
	var keys: Variant = theirs.get("own")
	if not chosen in PRESETS or not keys is Dictionary:
		return false
	var mine: Dictionary = {}
	for action: Variant in keys:
		var key: Variant = (keys as Dictionary)[action]
		if action is String and (key is int or key is float):
			mine[action] = int(key)
	ShellPrefs.put("key_preset", chosen)
	ShellPrefs.put("keys", mine)
	# An account kept before there were favourites has none to give.
	_colour_keys().take(theirs.get("colours"))
	ShellPrefs.put("keys_at", float(theirs.get("at", 0.0)))
	_built = false
	return true


## Who has which key: the person's own first, then the preset's, then the
## app's tools', then each action's own key. A key taken higher up is no
## longer what it was lower down: Studio's C is the Clone tool, and paint
## has none.
static func _build() -> void:
	if _built:
		return
	_learn_own()
	_built = true
	_bound.clear()
	_by_key.clear()
	_native_of.clear()
	for action: String in _native:
		var native: int = int(_native[action])
		if native != 0 and not _native_of.has(native):
			_native_of[native] = action
	var layers: Array = [own(), _preset_layer(preset())]
	if preset() != "brickworks":
		layers.append(_preset_layer("brickworks"))
	layers.append(_native)
	for at: int in layers.size():
		var layer: Dictionary = layers[at]
		for action: String in layer:
			if _bound.has(action) or not _native.has(action):
				continue
			var key: int = int(layer[action])
			# The app's own keys are what the browser lets it have already.
			if key != 0 and web and key in BROWSER_KEEPS and at < layers.size() - 1:
				continue
			if key != 0 and _by_key.has(key):
				key = 0
			_bound[action] = key
			if key != 0:
				_by_key[key] = action


## A preset's keys: its own lines, over its colour keys (ColourKeys).
static func _preset_layer(name: String) -> Dictionary:
	var keys: Dictionary = _colour_keys().preset_keys(name)
	return keys.merged(PRESET_KEYS[name], true)


## Every action, for the sheet and the checks: commands first, as the
## menus' table has them, then the keys' own.
static func actions() -> Array[String]:
	_learn_own()
	var out: Array[String] = []
	for action: String in _native:
		out.append(action)
	return out



## How a person does [param action] now, for words that name it: its key
## as the keys list writes it ("Ctrl-shift-L"), or as the menus and
## tooltips do with [param menus] ("Ctrl+Shift+L"). A message that spells
## a key out is wrong under Studio's keys or after a person sets their own
## (tests/test_keys_named.py). A command with no key under these keys is
## named by its row in the menus ("View › Show everything"), or, in none,
## by Find a command's key and its words; a key's own action
## ([constant KEY_ACTIONS]) with none is "", and the words leave it out.
static func said(action: String, menus: bool = false) -> String:
	if not has(action):
		return ""
	var key: String = written(action) if menus else listed(action)
	if not key.is_empty() or _is_own(action):
		return key
	var row: String = menu_row(action)
	if not row.is_empty() or action == "palette":
		return row if not row.is_empty() else words(action)
	return "%s, %s" % [said("palette", menus), words(action)]


## Where [param action] is in the menus: "View › Show everything"; "" for
## one in none.
static func menu_row(action: String) -> String:
	var shell: GDScript = _shell()
	var submenus: Dictionary = shell.SUBMENUS
	var submenu_words: Dictionary = shell.SUBMENU_WORDS
	var menus: Array = shell.MENUS
	for menu: Array in menus:
		var row: String = _row_in(menu[1], str(menu[0]), action, submenus, submenu_words)
		if not row.is_empty():
			return row
	return _row_in(shell.APP_MENU, str(_model_bar().NAME), action, submenus, submenu_words)


static func _row_in(items: Array, path: String, action: String, submenus: Dictionary,
		submenu_words: Dictionary) -> String:
	for item: String in items:
		if item == action:
			return path + INTO + words(action)
		var kind: String = item.substr(1)
		if item.begins_with(">") and submenus.has(kind):
			var row: String = _row_in(submenus[kind],
				path + INTO + str(submenu_words.get(kind, kind)), action, submenus, submenu_words)
			if not row.is_empty():
				return row
	return ""


static func _is_own(action: String) -> bool:
	if _colour_keys().owns(action):
		return true
	for own_action: Array in KEY_ACTIONS:
		if own_action[0] == action:
			return true
	return false


## [param text] with each {action} in it named as [method said] names it,
## and each {action|does} as "<key> <does>", or, for a command with no key,
## its row alone; one that comes to nothing is left out with the ", ", "; ",
## " · ", ": " or " and " before it. "hid 2 parts — {show_all|shows everything}" is
## "hid 2 parts — alt-H shows everything", and Ctrl-shift-L under Studio's.
static func filled(text: String, menus: bool = false) -> String:
	var out: String = ""
	var at: int = 0
	for found: RegExMatch in _token.search_all(text):
		out += text.substr(at, found.get_start() - at)
		at = found.get_end()
		var action: String = found.get_string(2)
		var key: String = said(action, menus)
		if key.is_empty():
			continue
		var does: String = found.get_string(3)
		var keyed: bool = not (written(action) if menus else listed(action)).is_empty()
		out += found.get_string(1) + (key + " " + does if keyed and not does.is_empty() else key)
	return out + text.substr(at)


static var _token: RegEx = RegEx.create_from_string(r"(, |; | · |: | and )?\{([a-z0-9_]+)(?:\|([^}]*))?\}")


## [param control]'s [param property] (its tooltip, or its name read out)
## from [param template], its keys filled as the menus write them
## ([method filled]), and filled again when the keys change ([method retell]).
## For words set once; words a control's own code sets again use [method filled].
static func tell(control: Control, template: String, property: StringName = &"tooltip_text") -> void:
	var told: Dictionary = control.get_meta(&"key_words", {})
	told[property] = template
	control.set_meta(&"key_words", told)
	control.set(property, _told(template, property))


## A template told as [param property] wants it: a name read out in the
## one grammar ([method spoken_of]), anything else as the menus write it.
static func _told(template: String, property: StringName) -> String:
	return spoken_of(template) if property == &"accessibility_name" else filled(template, true)


## What a screen reader says for a control with [param words] that does
## [param action]: "Undo, Ctrl+Z", its key as the menus write it, or the
## words alone where it has none. The one grammar a control says its key in
## (uxaudit6 #9): never "Undo   Ctrl+Z", "Hide the left panel (Ctrl+[)",
## "Undo: Ctrl-Z" or "turn the other way: shift-R".
static func spoken(words: String, action: String) -> String:
	var key: String = written(action) if has(action) else ""
	return words if key.is_empty() else "%s, %s" % [words, key]


## [param template]'s words said as [method spoken] says them: each
## {action} taken out of the words, with the brackets or the comma it stood
## in, and its key said after them ("Hide the left panel ({panel_left})" is
## "Hide the left panel, Ctrl+["). An action with no key says nothing, never
## its row in the menus, which is a tooltip's help, not a name.
static func spoken_of(template: String) -> String:
	var keys := PackedStringArray()
	for found: RegExMatch in _token.search_all(template):
		var action: String = found.get_string(2)
		var key: String = written(action) if has(action) else ""
		if not key.is_empty():
			keys.append(key)
	var words: String = _token.sub(template, "", true).replace("()", "").strip_edges()
	words = _spaces.sub(words, " ", true).trim_suffix(":").trim_suffix(",").strip_edges()
	return words if keys.is_empty() else "%s, %s" % [words, ", ".join(keys)]


static var _spaces: RegEx = RegEx.create_from_string(r"\s{2,}")


## Everything [method tell] said under [param root], with the keys as they
## are now: after a preset is chosen or a key set (Main).
static func retell(root: Node) -> void:
	for node: Node in root.find_children("*", "Control", true, false):
		if node.has_meta(&"key_words"):
			var told: Dictionary = node.get_meta(&"key_words")
			for property: StringName in told:
				node.set(property, _told(str(told[property]), property))
