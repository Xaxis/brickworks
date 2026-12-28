## How the window was laid out last time: which panels were open, how
## tall the model tree and the properties were in their column, which
## column a narrow window showed, whether the key strip and the grid were
## showing, the snap and the turn step — and the floor a new model starts
## on, which is a preference of the person's rather than of any model.
##
## Kept on this machine, like ViewPrefs, and for the same reason: a layout
## is a fact about the screen in front of you. A probe neither reads nor
## writes it, so every check starts from the layout a first visit gets and
## nobody's own layout is touched by one.
class_name ShellPrefs
extends RefCounted

const WHERE := "user://shell.cfg"

## The file's form, its [meta] version: 2 holds only what differs from
## [constant DEFAULTS], so each value in it is the person's own. A file with
## none (1) was written whole by every put before tabfix (12-07): each default
## of its day with the person's choices, and a default changed since stayed
## at its old value there, read back as chosen.
const VERSION := 2

## Each default live has changed (main's history, the date the new one went
## live), with the values it had before: in a file written whole, one of
## those was the day's default, not a choice, and it is read as unset so
## today's default applies. A file of [constant VERSION] keeps them, chosen.
## doc_tabs (false until 12-07) is no setting now (DocumentManager.tabs_on).
const FORMER_DEFAULTS: Dictionary = {
	"outliner_open": [true],  # false since 10-12
	"assistant_open": [true],  # false since 10-13
	"narrow_side": ["assistant"],  # "parts" since 10-13
	"tree_height": [170.0],  # 210 since 10-17
	"properties_open": [true],  # false since 11-05
	"key_strip": [true],  # false since 12-06
}

## Every setting and what a first visit gets.
const DEFAULTS: Dictionary = {
	"parts_open": true,
	# The accounts on this device already asked what the others in a Build
	# together session should call them (Main._check_together_name): saved
	# or "Not now", never asked again.
	"together_name_asked": [],
	# This device's own random name for joining a session as a guest
	# (TogetherLink.guest_device), made the first time one is joined.
	"guest_device": "",
	# Folded to its rail until asked for: a first visit opens on the CAD
	# itself, the parts bin and the model.
	"assistant_open": false,
	# The right-hand column on its model tree and properties, where the
	# assistant is not showing in it (Main._arrange_columns). Folded to its
	# rail on a first visit, as where the columns take turns: the bin has
	# the room it gives back (Main._fit_bin), and a part selected shows its
	# place, turn and colour under the bin, More opening the column.
	"properties_open": false,
	# The studio frame's inspector, a fixed zone down the right (studio2):
	# shown until View hides it.
	"frame_inspector": true,
	"inspector_open": true,
	# Folded to its header: a model with no sub-assemblies has one row in
	# it. A phone's drawer keeps it so; the desktop opens it once, the first
	# time it has the right-hand column to itself ("right_column").
	"outliner_open": false,
	"right_column": false,
	# The model tree's and the properties' heights in their column
	# (PanelStack): down the right, the properties have what is left.
	"tree_height": 210.0,
	"properties_height": 230.0,
	# The colours' height under the parts bin, as their bar was dragged; 0
	# until it is, and they are as tall as the column says
	# (PartsBin._fit_palette). Whether they and the bin are open, or folded
	# to their header (PanelStack).
	"colour_height": 0.0,
	"colour_open": true,
	"bin_open": true,
	# Hide colours with no sales (Settings › Shops, with the builder's own
	# BrickLink keys): off until asked for. Without it here, ShellPrefs.value
	# gave null, and bool(null) stopped ColourPicker._part_colours.
	"hide_unsold_colours": false,
	# The shops' price guide (ShopPrices): the currency asked in and new or
	# used parts' prices.
	"shop_currency": "USD",
	"shop_condition": "N",
	# The studio's start screen on opening (StudioStart): "off" once the
	# builder unticks it.
	"studio_start": "on",
	# In a window with room for one column beside the model, the one
	# showing: "parts" (the bin), "properties" (the model tree and the
	# properties), "assistant", or "" for none (Main._fit_panels). A first
	# visit gets the parts: Brickworks is a CAD first, and the assistant one
	# choice in it.
	"narrow_side": "parts",
	# Settings, Assistant (AI): "on", "off", or "" until somebody chooses
	# ([method assistant_shown]).
	"assistant": "",
	# Whether the first visit's one line offering the assistant has been
	# shown (Main._offer_assistant): once, and never again.
	"assistant_offered": false,
	# How many times each first-use hint of the phone's and Simple's line
	# over the model has been shown, by its English words ([method
	# first_use]): twice, then the line keeps to what is so.
	"first_hints": {},
	# How many models Continue and how many rows What came back showed the
	# last time the studio's first screen had them (StudioStart._seen): its
	# skeletons hold that many places while the answer comes.
	"start_seen": {},
	# Who the account signed in was last told to be (AccountPanel.person),
	# {user_id, person: {handle, name, picture}}: the account button shows
	# their face at the next start before the deployment is asked; emptied
	# at sign-out.
	"account_face": {},
	# Build your first model (FirstBuild): "" until it is offered or taken,
	# then "offered", "skipped" or "done". Offered once on a device, on a
	# first visit, and never again unasked.
	"first_build": "",
	# The next guided build, the car (FirstBuild.next_offerable, nextbuild):
	# "" until it ends, then "skipped" or "done". Offered once the house is
	# done, until then.
	"next_build": "",
	# The house its Save card saved (its file's path, "" for none), and the
	# village's plot it went to from this device (0 while it is not in):
	# Welcome back offers the village for it until it is (uxaudit14 #2).
	"first_house": "",
	"first_house_village": 0,
	# The calendar days a part was put down on this device, oldest first, the
	# last two weeks of them (MadeHere.built_now): Welcome back's quiet "built
	# on 2 days this week" (returnnext). Never a streak, never sent anywhere.
	"built_days": [],
	# Who on this device was offered a copy's first acts (FirstActs.offer):
	# never again for them. Not read back while it was missing here, so a
	# reload or a second tab offered them again (fmfin, 2026-11-23).
	"first_acts": [],
	# A guest's first save on this device offered the account once
	# (Main._offer_keep, trystudio): never again unasked.
	"keep_offered": false,
	# A build the studio kept by a name (KeepByName, loop1) offered Share it
	# once on this device: never again at the next build it keeps.
	"kept_share_offered": false,
	# The builds a guest was asked once to keep with an account, by name
	# (KeepAsk, guestask): never asked again for them.
	"keep_asked": [],
	# Every saved model on this device so far is one the studio kept by a
	# name (Main.KEPT_ONLY): the browser is not asked to keep storage at start.
	"kept_only": false,
	# partplaces: the booklet's parts boxes say where each part is kept
	# ("from drawer 3"), from My collection's places. Turned off on Where
	# it's kept, for a booklet made for somebody else.
	"booklet_places": true,
	# sellerbook: the page style every booklet is laid out on until its own
	# page is set up (BookletSheet.of), a style kept by its name; "" for the
	# booklet's own page. Studio's Global Style Preset, chosen once.
	"booklet_style": "",
	# The parts list by where each part is kept, while there are places.
	"parts_by_place": false,
	# Whether the warning that this browser may clear the person's models
	# has been shown (StorageOffer): once on a device, and never again.
	"storage_warned": false,
	# Whether finding a part from a photo has said, once, that the photo goes
	# to Brickognize, a third party (PartsBin._ask_photo).
	"photo_told": false,
	# picklist: what the parts list's BrickLink wanted list asks of each item
	# (ShopLists.Wants): CONDITION "N", "U" or "" for either; WANTEDLISTID,
	# the ID of one of the person's wanted lists, or "" for the main one; and
	# NOTIFY, BrickLink's email when a lot of it is listed.
	"bricklink_condition": "",
	"bricklink_list": "",
	"bricklink_notify": false,
	# The strip of keys over the model's foot: shown when asked for, by the ?
	# among the view's tools or View, Key strip (studioshell, 12-06), not by
	# default over every model.
	"key_strip": false,
	# The parts' and the properties' columns as wide as the person dragged
	# them (SideDock.make_resizable); 0 for the width the window gives them.
	"parts_width": 0.0,
	"properties_width": 0.0,
	# A panel's stacked regions as the person split them (BwSplit, splitpanel):
	# the split's id -> [the lower region's height, -1 for its usual one;
	# folded to its header]. The parts' colours under the parts, the model's
	# facts under the selection.
	"splits": {},
	# The timeline's zone under the model folded to its bar of the step it is
	# on (panelfold, StepsBar.set_folded), as it was last left.
	"timeline_folded": false,
	"grid": false,
	# View, Connection points (JointMarks): where a part connects, marked
	# while one is in hand and on the part under the pointer.
	"joint_marks": true,
	# View, Weak joints (Main._tint_weak): the parts on a joint that is weak
	# right now, tinted a little as the model is built. On in Full out of the
	# box, off in Simple, each kept on its own.
	"weak_joints": true,
	"weak_joints_simple": false,
	# How many times a phone has told how a finger moves what is selected
	# (PhoneShell._tell_selected): twice, then never again.
	"phone_selected_told": 0,
	"snap": "stud",
	"turn_step": 90.0,
	# The inspector's Position in LDU, as the selected part's line of the file
	# writes it (SelectionCard, lduinspector): chosen on this device, kept
	# for it; studs and plates out of the box.
	"position_ldu": false,
	# What a new model stands on (ModelFloor, Settings): the words after
	# FLOOR in its meta line. The dark green 32 x 32 every model had
	# before there was a choice.
	"new_floor": "BASEPLATE 32 32 288",
	# The folder the last export or Save as went to on the desktop, where
	# the next one's dialog opens (SaveTo): "" for Documents.
	"save_folder": "",
	# The folder the person last saved a model in on the desktop, where the
	# next model's Save dialog opens (SaveTo.models_folder): "" for
	# Documents/Brickworks.
	"model_folder": "",
	# The folder the last file of each kind ("picture", "model", "mesh",
	# "list") was chosen from on the desktop, where the next chooser of
	# that kind opens (OpenFrom).
	"open_folders": {},
	# How many times each control on the strip along the model's foot has been
	# used in the model's room (ControlsHint.learn): a pill goes once learned.
	"hints_used": {},
	# The files whose renumbered parts the strip over the model has offered
	# (MovedOffer.said_key -> when), each said once.
	"moved_said": {},
	# The step each model's timeline was left at (StepsBar._kept_key -> how
	# far along it was), the latest few dozen: a model built from before
	# opens its steps where the person left them, kept here and never in the
	# model's file, whose bytes opening and closing them leave as they were.
	"steps_at": {},
	# Settings, Interface size: how much bigger or smaller than the window
	# would draw it the interface is, 0.85 to 1.5 (Main._match_screen_density).
	"interface_size": 1.0,
	# Settings, Reduce motion: no model going up brick by brick, no light
	# crossing a waiting picture, and the view goes where it is sent at once.
	"reduce_motion": false,
	# Settings, Look, Theme at a desk (ThemeChoice): "system", "light" or
	# "dark". A browser keeps it where the site does (brickworks.theme).
	"theme": "system",
	# Settings, Sound and touch (FeelAudio): sound as a part snaps on, is
	# lifted or refused, a turn's steps, undo and redo, a save; on out of the
	# box, quiet. Its volume, 0 to 1; the kinds turned off ("snap", "lift",
	# "refuse", "steps", "undo", "save"); and a phone's buzz, "on", "off" or ""
	# until somebody chooses (on, unless motion is to be kept down).
	"sound": true,
	"sound_volume": 0.3,
	"sounds_off": [],
	"haptics": "",
	# Settings, Say when a long job is done (DoneNote): a design, a Best
	# render, the render queue or a build video ending while the window is
	# not looked at asks for attention, or on the web notifies.
	"done_note": true,
	# The commands last run from Find a command (CommandPalette), the latest
	# first: they come first there.
	"palette_recent": [],
	# The keys (Keymap): the preset ("brickworks", "studio", "mecabricks",
	# "ldcad"), the keys set in the keys sheet over it (a command's name and
	# its key, 0 for none), and when either last changed, in seconds, so the
	# newer of this device's and the account's wins (KeymapSync).
	"key_preset": "brickworks",
	"keys": {},
	"keys_at": 0.0,
	# The ten favourite colours on keys (ColourKeys), set in the keys sheet;
	# empty, the ones out of the box.
	"favourite_colours": [],
	# View, Split: a straight-on view beside the model (SplitView), off out
	# of the box, the side it looks from, and its own zoom (LDU across its
	# height; 0 while it follows the main view's) and how far what it looks
	# at is from the main view's focus, [x, y, z].
	"split": false,
	"split_side": "front",
	"split_zoom": 0.0,
	"split_pan": [],
	# The parts bin's own (PartsBin): only the parts made in the colour in
	# hand, printed and stickered parts shown, and the bin as a list.
	"bin_only_made": false,
	"bin_prints": true,
	"bin_list": false,
	# Settings, Language (Language): "en", "de", "fr" or "es". English, as
	# the app is written, until somebody chooses.
	"language": "en",
	# Settings, Updates (Updater), on the desktop: "auto" downloads a new
	# version and puts it in as the app quits, "ask" says it is out, "off"
	# asks nothing until Help, Check for updates….
	"updates": "auto",
	# Settings, Updates, Send crash reports (CrashReport), on the desktop: a
	# crash told to the people who make Brickworks at the next start, with
	# nothing of the person in it. Off, nothing is sent.
	"crash_reports": true,
	# The AI app Connect your AI connects (Assistants' id), Claude until
	# another is chosen.
	"connect_with": "claude",
	# Whether this computer was told it runs the simpler graphics mode
	# (GraphicsMode.to_say): once, not at every start.
	"said_simpler_graphics": false,
	# The controls over the model (Main.use_controls): "full", the studio's
	# own, or "simple", Simple's: the header's Simple | Full, and ?controls=
	# in a browser's address or --controls= on the command line. Full until
	# somebody asks: nobody lands in Simple unasked.
	"controls": "full",
}

## Settings, Interface size: the choices, as shares of the size the window
## would draw it at.
const INTERFACE_SIZES: Array[float] = [0.85, 1.0, 1.15, 1.3, 1.5]

static var _values: Dictionary = {}
static var _loaded: bool = false


## Set for a model shared by link and opened to look at: the viewer's
## layout is its own, and the visitor's is neither read nor written.
static var frozen: bool = false


## Set by a check of what outlives a restart (keys_probe), in a data
## folder of its own: then a probe's settings are written and read too.
static var kept_by_a_check: bool = false


## False under --script, so a probe changes nothing on disk.
static func keeps() -> bool:
	return not frozen and (kept_by_a_check or not OS.get_cmdline_args().has("--script"))


## Whether the assistant is in the window at all (Settings, Assistant
## (AI)). Off, nothing of AI is anywhere in it: no column, no Ask Claude,
## no Design with Claude, no connector, no word of it in the tour or the
## help (a builder on Reddit, 2026-10-13: "a LOT of us… building freely and
## building things that are not AI designed").
##
## Until somebody chooses, a first visit builds by hand, and a device that
## has used Claude here keeps it as it had it: its key, its connector or
## its choice of model are kept on it. A probe is a first visit.
##
## In a browser the choice is one with the site's: kept in localStorage
## under [constant ASSISTANT_KEY] ("on" or "off"), which is read first when
## it is there, and written as it is made here ([method choose_assistant]).
static func assistant_shown() -> bool:
	var chosen: String = site_assistant()
	if chosen.is_empty():
		chosen = str(value("assistant"))
	if chosen.is_empty():
		return keeps() and used_claude_here()
	return chosen == "on"


## Where a browser keeps the assistant's choice, the site's key too.
const ASSISTANT_KEY := "brickworks.assistant"


## The browser's word on the assistant, as the site or this app left it:
## "on", "off", or "" where there is none (and off a browser).
static func site_assistant() -> String:
	if not OS.has_feature("web"):
		return ""
	var said: String = str(JavaScriptBridge.eval(
		"(() => { try { return localStorage.getItem('%s') || ''; } catch (e) { return ''; } })()"
		% ASSISTANT_KEY, true))
	return said if said in ["on", "off"] else ""


## The assistant "on" or "off", chosen: kept with the settings, and in a
## browser where the site reads it.
static func choose_assistant(on_or_off: String) -> void:
	put("assistant", on_or_off)
	if OS.has_feature("web") and on_or_off in ["on", "off"]:
		JavaScriptBridge.eval("try { localStorage.setItem('%s', '%s'); } catch (e) {}"
			% [ASSISTANT_KEY, on_or_off], true)


## Settings, Interface size, as a factor: one of [constant INTERFACE_SIZES].
static func interface_size() -> float:
	return clampf(float(value("interface_size")), INTERFACE_SIZES[0], INTERFACE_SIZES[-1])


## Settings, Reduce motion: whatever moves by itself keeps still.
static func reduce_motion() -> bool:
	return bool(value("reduce_motion"))


## Where a browser keeps Reduce motion for the loading page, which is drawn
## before any of this is read: "reduce" when on, nothing when off. The page
## then shows the mark still, breathing, and lays nothing in a loop through
## the start's holds (src/boot/shell.html bootWall; phonehold).
const MOTION_KEY := "brickworks.motion"


static func _tell_page_motion() -> void:
	if not OS.has_feature("web"):
		return
	if bool(_values.get("reduce_motion", false)):
		JavaScriptBridge.eval("try { localStorage.setItem('%s', 'reduce'); } catch (e) {}" % MOTION_KEY, true)
	else:
		JavaScriptBridge.eval("try { localStorage.removeItem('%s'); } catch (e) {}" % MOTION_KEY, true)


static func used_claude_here() -> bool:
	# The connector keeps its file in this tab's folder unless a probe points
	# it at one (ClaudeConnector.where), which only a loaded connector can be.
	var connector: String = Later.script(&"ClaudeConnector").where \
		if Later.loaded(&"ClaudeConnector") else ""
	# A key kept in a keychain has no file here (KeyStore).
	if OwnKey.has_key():
		return true
	for kept: String in [connector, Brain.where]:
		if FileAccess.file_exists(kept):
			return true
	return false


static func value(name: String) -> Variant:
	_load()
	return _values.get(name, DEFAULTS.get(name))


## A first-use hint (a gesture the phone's or Simple's line teaches: "drag
## to move · hold for actions") about to show: true, and counted, while it
## has been shown fewer than [param most] times on this device; false after.
## The line kept every hint up for good, on every selection, the way a
## manual reads; taught twice, the line says only what is so.
static func first_use(key: String, most: int = 2) -> bool:
	var shown: Dictionary = (value("first_hints") as Dictionary).duplicate()
	var count: int = int(shown.get(key, 0))
	if count >= most:
		return false
	shown[key] = count + 1
	put("first_hints", shown)
	return true


## A first-use hint's lesson done ([param key] as [method first_use] has it):
## never shown again on this device, however few times it was.
static func used(key: String, most: int = 2) -> void:
	var shown: Dictionary = (value("first_hints") as Dictionary).duplicate()
	if int(shown.get(key, 0)) >= most:
		return
	shown[key] = most
	put("first_hints", shown)


## Set one, and write the lot: each one not as [constant DEFAULTS] has it.
## A default is never written down, so a default changed later reaches every
## device. Written with the rest, a default of the day was read back as the
## person's own choice for good: doc_tabs=false, kept by every browser that
## used rel-m396 or rel-m397, left the tab strip's + and × doing New in place
## after tabs came on (tabfix, 12-07).
static func put(name: String, to: Variant) -> void:
	_load()
	if _values.get(name) == to:
		return
	_values[name] = to
	if not keeps():
		return
	# Told to the page only where it is kept: a shared model's visitor
	# (frozen) chooses for this view alone, and a key left by it would
	# outlive the choice on the page while Settings said otherwise.
	if name == "reduce_motion":
		_tell_page_motion()
	var file := ConfigFile.new()
	file.set_value("meta", "version", VERSION)
	for key: String in _values:
		if not DEFAULTS.has(key) or not _same(_values[key], DEFAULTS[key]):
			file.set_value("shell", key, _values[key])
	file.save(WHERE)


## Whether [param value] is [param default]: of the same kind (a float's 1 as
## 1.0) and equal, arrays and dictionaries by what they hold.
static func _same(value: Variant, default: Variant) -> bool:
	if default is float and (value is float or value is int):
		return is_equal_approx(float(value), float(default))
	return typeof(value) == typeof(default) and value == default


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_values = DEFAULTS.duplicate()
	_read()
	# What is kept, told to the page for its next start, on or off: a choice
	# made before the page read it, and never a key that outlived the choice
	# it stood for (a setting whose file was not written, an older build's).
	if keeps():
		_tell_page_motion()
	# The language chosen, applied before anything is drawn in it.
	Language.start()


static func _read() -> void:
	if not keeps():
		return
	var file := ConfigFile.new()
	if file.load(WHERE) != OK:
		return
	var whole: bool = int(file.get_value("meta", "version", 1)) < VERSION
	for key: String in DEFAULTS:
		var kept: Variant = file.get_value("shell", key, DEFAULTS[key])
		# A file written whole holding a default of its day: unset, so
		# today's default applies (FORMER_DEFAULTS).
		if whole and FORMER_DEFAULTS.has(key) \
				and (FORMER_DEFAULTS[key] as Array).any(func(was: Variant) -> bool: return _same(kept, was)):
			continue
		# Only a value of the kind expected: a file edited by hand, or
		# written by a later version, must not break the layout.
		if typeof(kept) == typeof(DEFAULTS[key]) \
				or (DEFAULTS[key] is float and kept is int):
			_values[key] = kept
