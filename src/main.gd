## The workbench: the scene you build in.
##
## For now this is the proof that the pipeline holds end to end — LDraw
## source converted offline, loaded as quantised geometry, batched by shape
## and drawn with per-instance colour — with a real published model opened
## as the test. Everything it does by hand here becomes a tool later.
extends Node3D

## Shipped with the build. It used to be read out of vendor/, which the
## export excludes, so the web build silently fell back to the demo wall.
const SAMPLE_MODEL := "res://models/car.ldr"

@onready var _camera: CadCamera = $CadCamera
@onready var _world: BrickWorld = $BrickWorld
@onready var _builder: Builder = $Builder
## The window's documents and its tabs onto them (src/parts/document_manager.gd):
## its one model, [member _world], [member _builder] and [member _store], held as
## one document from the start. What reads the model from outside reads it there.
var _docs: DocumentManager
@onready var _status: Label = $HUD/Status
@onready var _title: Label = $HUD/Title

var _catalogue_ms: int = 0
var _stability: Stability
var _stability_text: String = ""
var _counts_base: String = ""
var _stability_at: int = 0
## The world's revision the stability line was worked out for.
var _stability_revision: int = -1
## The world's generation (BrickWorld.generation) the stability line is of:
## another model's is not shown.
var _stability_generation: int = -1
## Whether a worker is weighing the model now.
var _weighing: bool = false
## The status bar's last weighing with every margin, and the revision it is
## of ([method weighed_now]).
var _weighed: Stability.Report = null
var _weighed_revision: int = -1
var _counts: Label
var _bin_dock: SideDock
var _chat_dock: SideDock
## Beside the assistant's column, the room a phone on its side keeps for its
## rail of tools (_phone_bars_room).
var _rail_room: Control
## The right-hand column of the model tree and the properties, which the
## assistant shares as a tab beside them (SideDock.share_edge). Null on a
## phone or a tablet, whose drawer down the left has them.
var _props_dock: SideDock
## The left-hand column's sections (src/ui/panel_stack.gd): the parts bin
## and the colours; on a phone, the model tree, the properties and the
## colours.
var _stack: PanelStack
## The right-hand column's: the model tree over the properties.
var _side: PanelStack
## Where the columns take turns, the selection's place, turn and colour under
## the parts bin as well (Inspector.compact). Null on a phone or a tablet,
## and under the studio's frame, whose parts column is the parts alone.
var _bin_props: Inspector
## The studio's frame of fixed zones on a desktop's width (src/ui/studio/
## studio_frame.gd, docs/STUDIO_LAYOUT.md): the tool bar, the left panel and
## the inspector beside the model. Null on a phone, whose frame is PhoneShell.
const StudioFrameScript := preload("res://src/ui/studio/studio_frame.gd")
var _frame: Node = null
const SelectionCardScript := preload("res://src/ui/studio/selection_card.gd")
## A phone's sheet of the open models (open_tab_sheet).
const TabSheet := preload("res://src/ui/studio/tab_sheet.gd")
## Under the frame, what is selected, down the right (_mount_selection_card).
var _selection_card: ScrollContainer = null
## The properties' column opened by a selection, not by the person: folded
## again as the selection empties (_inspector_follows).
var _props_for_selection: bool = false
## The left column's mount for the parts browser (PartsDock, partsdock) on a
## desktop's width: the frame puts parts_dock() in it, over the bin's column.
var _parts_slot: Control = null
## The strip along the top of the model for what is said about it for a
## while: the sub-assembly being edited, the offer to seat old parts.
var _notices: PanelContainer
## The part of the middle column the model shows through: what floats over
## the model (the cut-away's strip) is laid in it.
var _over_model: Control
## View, Split: the model straight on beside the main view (SplitView).
var _split: SplitView
## The picture to build over (Make, Reference picture…).
var _reference: ReferenceImage
var _store: ModelStore
## The baseplate, the grid floor or nothing under the model.
var _floor: FloorLayer
var _bar: ModelBar
var _bin: PartsBin
## The parts browser, once asked for (parts_dock).
var _parts_dock: Control
## The assistant's panel (a Later class), made with the connector the first
## time either is asked for (_make_chat): at the start only when the
## assistant is shown. Its dock is always there, holding [member _chat_seat].
var _chat: PanelContainer:
	get:
		if _chat_made == null and _built:
			_make_chat()
		return _chat_made
## The panel if it has been made, else null.
var _chat_made: PanelContainer = null
## What the assistant's dock holds: the panel, once it is made.
var _chat_seat: Control
## The baseplate holds the example car of a first visit, opened by the app
## itself (_ready, _maybe_start) and not replaced since: whatever clears the
## world for another model takes it with it (_build_ui). Whether anything has
## been done to the car is [method car_untouched]'s to say, the one rule. A
## design started over it is built on a clear baseplate: it used to be built
## into the car, so a first-time visitor asking for a house got a house
## around a car they never asked for.
var _sample_untouched: bool = false
## What the model was named for the work going down on it (see
## [method _make_room]), until somebody saves it or opens another: the
## design's own title, when it stands, is a better name than its brief.
var _named_for_work: String = ""
## What the model was before the work going down on it named it ([method
## _make_room], [method _on_titled]), in what the naming changed
## (ModelStore.name_for_work), for the step that work keeps to put back
## ([method named_in]); {} when nothing named it since. Of the model
## [member _named_in_world] numbers, and only that one.
var _named_room: Dictionary = {}
var _named_in_world: int = -1
## The name and share the work gave the model, as it named it: put back by its
## step only while the model still has them ([method named_in]).
var _named_as: Array = []
## Driven from the command line, off-screen: nobody is watching the window.
## Set by [method _unthrottle_if_nobody_is_watching].
var _driven: bool = false
## Renderer numbers on the status line, for --stats only.
var _stats_shown: bool = _has_argument("--stats")
## Claude connected to this tab (a Later class), with what answers it, made
## with the assistant's panel (_make_chat).
var _connector: Node:
	get:
		if _chat_made == null and _built:
			_make_chat()
		return _connector_made
## The ClaudeConnector if it has been made, else null: as the window is
## built when the assistant is shown (_make_connector), what answers it
## with the panel.
var _connector_made: Node = null
## File, Build together…: this model built with somebody else, live
## (src/net/together.gd, src/ui/together_dialog.gd). Made the first time it
## is needed (Later): a link or a session to go back into, Build together…,
## Comments…, a pin resolved. Null in [member _together_made] until then.
var _together: Node:
	get:
		if _together_made == null and _built:
			_make_together()
		return _together_made
var _together_made: Node = null
var _together_dialog: Control
## Comments pinned to parts (src/assembly/pinned_comments.gd): drawn on the
## model, and File, Comments….
var _pins_view: PinsView
## A Build together link's secret from the page's address (?together=).
var _together_wanted: String = ""
## Whether the session this tab was in before a reload has been gone back to.
var _together_tried: bool = false
## Where the pointer was last looked for (mouse, view, model) and what it found.
var _pointer_key: Array = []
var _pointer_found: Variant = null
## When the controls were last told to the page. See [method _tell_page].
var _told_page_at: int = 0
## How long the page may go untold while the view turns (_tell_page).
const TELL_MOVING_MS := 2000
## ...and while nothing happens (Wake), once it has been told what the last
## thing that happened left.
const TELL_RESTING_MS := 2000
## ...and what a key or a click changes, as it was then ([method _page_moment]).
var _told_moment: Array = []
## ...and how long telling it took the last time, which is a frame's work
## twice a second: a check reads it beside the slow frames.
var _told_page_us: int = 0
var _told_page_most_us: int = 0
var _deployment: Deployment
## Who is signed in. Everyone using Brickworks is (src/account/account.gd).
var _account: Account
## The keys with the account: src/account/keymap_sync.gd.
var _keymap_sync: KeymapSync
## Over everything until someone is signed in, when a person is in front
## of the window to sign in (see [method _gate_wanted]).
var _gate: SignInGate
var _account_panel: AccountPanel
## Whether the connector has been put back as it was for this sign-in.
var _connector_resumed: bool = false
## A probe about the sign-in screen puts it up for itself (set before the
## scene enters the tree). The session it signs in with is never kept.
var gate_for_probe: bool = false
## The first visit's one line offering the assistant, along the top of the
## model ([method _offer_assistant]). A probe about it puts it up for itself,
## as one about the sign-in screen does; any other sees the model as it was.
var offer_for_probe: bool = false
## The studio's first screen for somebody signed in (src/ui/studio_start.gd):
## a probe about it puts it up for itself, as one about the sign-in screen
## does; made when it is first due.
var start_for_probe: bool = false
## The first visit's welcome while it is up (FirstWelcome, a RefCounted
## holding its dialog), so a second start never puts up a second.
var _welcome_shown: RefCounted = null
## A first part in hand with its card, once the welcome is put away without
## the door that builds (FirstPart, made then); and when it was answered so.
var _first_part: Node = null
var _first_part_asked_ms: int = -1
## A person's unnamed build kept by a name of its own at a pause (KeepByName,
## loop1), made with the studio; and for a probe, kept though it is a run of
## the command line ([method keep_wanted]).
var _keep_by_name: Node = null
## A guest's one ask to keep their build with an account (KeepAsk).
var _keep_ask: Node = null
var keep_for_probe: bool = false
## /app?tour began Build your first model already (_maybe_start).
var _tour_begun: bool = false
var _studio_start: Control
## Whether this start has decided on it: shown once a tab, never by itself again.
var _start_decided: bool = false
## The baseplate left bare at start for it, in place of the example car:
## somebody signed in, nothing of theirs back yet (_open_theirs opens the
## model they saved last there, as it does over the car).
var _start_bare: bool = false
## When the studio was first up to use, in ticks: what the first screen's
## time is counted from.
var _first_open_ms: int = -1
## A row of what came back pressed (_open_came): when, and how long until its
## part was lit, in ms of the app's own clock (-1 while it is not).
var _came_pressed_ms: int = -1
var _came_lit_ms: int = -1
## And where that time went, in ms from the press: {opened, pins, lit}, the
## model laid, its pins answered, the part lit (studiostart_flow says it).
var _came_phases: Dictionary = {}
## The pins of the models the first screen lists a comment on a part of,
## asked for as it lists them (_ask_pins_ahead), by link: a press on one
## lights its part from that answer as the model is laid (_light_comment).
## Asked only after the open, op=comments took a second and more of a press
## that laid the model in 40-70 ms (pinopen, 2026-12-06: 1.1-1.6 s in a
## browser over a relay). The open's own ask asks afresh all the same, so
## what is shown once it is answered is as it was.
var _pins_ahead: Dictionary = {}
const PINS_AHEAD_MOST := 4
## The comments on parts of the model open asked again this often while the
## studio is open, so one written meanwhile shows within a minute (partpins'
## gap, docs/PLAN.md row 1).
const PINS_EVERY := 30.0
## Its words and its × in a row; on touch that row in one bordered chip.
var _offer: Container
var _offer_show: Button
var _offer_close: Button
## On touch, the notices that are one line each (the offer above, the
## challenge's line) side by side in one row of the strip over the model
## (phonechrome, [method _lay_chips]): stacked, they took 95 of an
## iPhone's 664 points, and the challenge's was cut to "Microscale · …".
## [member _chips] holds the row and the chip that stands for them all
## where even two lines each leave no room.
var _chips: VBoxContainer
var _chips_row: BoxContainer
var _chips_count: Button
## Whether the count's chip is opened, its notices under it.
var _chips_open: bool = false
## What the row was laid out for last: laid out again only when it changes.
var _chips_key: Array = []
## How the row was laid out: "row" (each in full in one row), "count" or "".
var _chips_how: String = ""
var _chips_lines: int = 0
## A model shared by link (api/share.js). [member _viewing] is the link's id
## when this run is its read-only viewer (/app?view=<id>, as --view=<id>):
## no sign-in, nothing that edits, nothing written (_enter_view).
## [member _copying] is one to copy into this person's own models once
## they are signed in (/app?copy=<id>, Open in Brickworks). A probe sets
## either before the scene enters the tree.
var _viewing: String = ""
var _copying: String = ""
## A copy a desktop start was asked for, opened in a tab beside what the start
## brings back, as a window up takes one (_open_shared_in_tab); "" for none.
var _copy_beside: String = ""
## Whether the account was signed in at its last change: signing out puts
## what is in hand back (_on_account_changed).
var _was_signed_in: bool = false
## Which version of the link was asked for (/m/<id>/v/<n>: ?v=<n>, as
## --v=<n>), 0 for the newest; and, once it is open, which it is, how many
## the link has and what each changed (api/share.js), which is what keeps a
## builder's place (BuildSteps.changed_since).
var _viewing_version: int = 0
## The step a link asked to be opened at (?step=<n>, as --step=<n>: a
## comment's step on the model's page), 0 for none: Build it, at that page.
var _viewing_step: int = 0
## Build it on the model's page (?build, as --build): the step player at
## step 1, or where this device was building it.
var _viewing_build: bool = false
## A link that opens playing one of the model's motions (?motion=<name>, as
## --motion=<name>; the share panel's Opens): the name as the link gives it,
## "" for none. Played over and over as soon as it can be (_open_playing),
## or, when the model has no motion by that name, opened still and said so.
var _viewing_motion: String = ""
var _view_version: int = 1
var _view_newest: int = 1
var _view_versions: Array = []
var _copy_started: bool = false
## Share a build, from the home page's feed (/app?share; homefeed,
## 2026-11-23): the share panel opens for the model the app comes back
## with, their last, once it is back and somebody is signed in
## (_maybe_share). Once a visit.
var _share_asked: bool = false
## The model a copy link asked for is on the baseplate, opened at start in
## place of the example car (_open_asked), and not the person's yet: it is
## made theirs, saved under its own name, once they are signed in.
var _asked_open: bool = false
## And it was opened from the link this run, not brought back by this tab's
## autosave: written to that autosave once the store listens (_ready).
var _asked_opened_now: bool = false
## The name the copy was saved under in their models, once it is.
var _copy_made: String = ""
## The link's own name ("My first house": the copy is "My first house, my
## version"), and whether the link was somebody's sent by link only, not a
## gallery model nor one begun from Welcome back: Send it back is offered
## for that one (FirstActs.offer_back).
var _copy_of: String = ""
var _copy_listed: bool = false
var _copy_sent_to_them: bool = false
## A copy begun from Welcome back (a gallery model, the week's template:
## _start_copy), which nobody sent them.
var _copy_from_start: bool = false
## Three first things to do with a copy just made (src/ui/first_acts.gd).
var _first_acts: FirstActs
## Fix it: the fix for a model that would not stand, offered in one quiet
## line (src/ui/fix_offer.gd, one of Later's: [method _fix_offer_now]).
var _fix_offer: PanelContainer = null
## How long a copy another tab made is waited for, its file on its way here.
const MADE_ELSEWHERE_S := 6.0
var _first_open_done: bool = false
var _shared: SharedModels
## LDraw's models of real sets (src/net/model_library.gd): the library File,
## Open, Library… shows, and open_model library= over MCP. [member
## _from_library] is one to open in this tab once it is up (?library=<id>,
## as --library=<id>): LibraryDialog opens it in a new tab so
## (TabSession.open_another), and the tab it was chosen in keeps its model.
var _model_library: ModelLibrary
var _from_library: String = ""
## Opened at its first step (?library=<id>&build, a set's page's Build it,
## sethub): the timeline, as Timeline (B) starts it, once its parts are in.
var _from_library_build: bool = false
## A set whose parts the bin opens on (/app?parts=10497-1, a set's page on
## the site, sets364), and words to start the assistant's brief with
## (&brief=), put in its box for the person to send or change.
var _bin_set: String = ""
var _brief_draft: String = ""
## The world's generation the view was framed in as a big model was first
## drawn (ModelStore.shown), -1 for none: not framed again once it is whole.
var _framed_in: int = -1
## The comments on the link open in the viewer (api/people.js ?op=comments,
## StepComments): the server's last answer, shown by the viewer and the
## step player alike. The viewer reads nobody's account, so who is here is
## found out only when somebody opens a step's comments on a device that
## keeps a session: an account of its own for that ([member
## _comment_account], kept as the site's pages keep the same one), and the
## comments asked again as them. A probe hands in a token instead.
var _comments_answer: Dictionary = {}
var _comment_account: Account
var _comments_waking: bool = false
var comment_token_for_probe: String = ""
## Comments on a part (partpins): where each is, the dots on the parts, the
## viewer's menu on a part and the studio's notice and list (PartPins, made
## the first time an answer has them); and a finger held still on the
## viewer's model, to offer that menu.
var _part_pins: Control = null
var _pin_hold: Timer = null
var _pin_finger: int = -1
var _pin_finger_at: Vector2 = Vector2.ZERO
## Show your build (makes, 2026-11-23): a photo of the real build, posted
## from the step player's last step or the viewer's timeline at its end
## (MakeCard, one in each), through the build photos' own path. Nobody
## signed in, Post asks for the sign-in in place: the sign-in screen of the
## way in, over the viewer for this one act ([member _make_gate]), with the
## account of [member _comment_account], which keeps the session as the
## site's pages keep it. A probe hands in an account of its own
## ([member make_account_for_probe]) to sign in and out at will.
var make_account_for_probe: Account = null
var _make_gate: SignInGate
## The card that asked for the sign-in, put back to once it is done.
var _make_for: Control
var _make_posting: bool = false
## Whether the account's standing on the model is known (its own; photos
## left), and is being asked.
var _make_known: bool = false
var _make_asking: bool = false
## What was asked and sent, for a check to count.
var _make_said: Dictionary = {"posts": 0, "sign_in": 0, "let_in": 0, "starts": 0, "sends": 0,
	"keeps": 0, "refused": ""}
## Where a tab keeps the photo while the sign-in may take the page away
## (orangecheck), by link.
const MAKE_KEPT := "brickworks.make."
var _share_panel: PanelContainer:
	get:
		if _share_panel_made == null and _built:
			_make_share_panel()
		return _share_panel_made
## The SharePanel if it has been made, else null (_make_share_panel).
var _share_panel_made: PanelContainer = null
## The app's last log lines (RecentLog), for Help, Send feedback….
var _log: RecentLog
var _share_view: Control
## Build it, in the viewer: the step player, the pages it shows, the line
## round each page's new parts, and the page it is on (_enter_build).
## A BuildMode (src/ui/build_mode.gd), a Later class: made as a shared
## model's viewer opens, which the editor's first screen never is.
var _build_mode: Control
## The booklet's page laid out by hand (Build, Booklet page, Lay out the page).
var _page_editor: Control:
	get:
		if _page_editor_made == null and _built:
			_make_page_editor()
		return _page_editor_made
## The PageEditor if it has been made, else null (_make_page_editor).
var _page_editor_made: Control = null
## The Booklet's page in the view's zone (a PageEditor in_view) once made
## (_show_booklet_page).
var _booklet_page: Control = null
## File › Open's dialog of model cards (OpenDialog) once made, and what its
## choice is handed to (_open_models).
var _open_dialog: Control = null
var _open_pick: Callable = Callable()
var _build_pages: BuildSteps
var _build_outline: SelectionOutline
var _build_page: int = 0
## The page whose fading the world is drawing (0: none faded), and the key
## of the order it shows the pages by (BrickWorld.reveal_upto): the
## timeline's when the pages are its steps, so the world laid out for the
## timeline is laid out for the player.
var _build_faded: int = 0
var _build_key: int = 0
## Building a part at a time (BuildMode.by_part): the part of the page on
## screen (BuildSteps.parts, from 1), and the part whose fading the world
## draws; 0 for the page whole. The page the view was last framed on (-1:
## none since Build it), so a part put down leaves a view turned by hand.
var _build_part: int = 0
var _build_faded_part: int = 0
var _build_framed: int = -1
## Build it tapped while the steps were being worked out: the page it asked
## for (-1, where this device left it), taken up when they are.
const NO_BUILD_WANTED := -2
var _build_wanted: int = NO_BUILD_WANTED
## Whether the link's steps came with it (SharedPages), not worked out here.
var _steps_carried: bool = false
## The viewer's way to its first look, phase by phase, in ms since it began:
## the link fetched, the model opened (with ModelStore's own phases), the
## steps in.
var _view_phases: Dictionary = {}
## When the viewer began fetching the link, ms (Time.get_ticks_msec): its
## phases are counted from it, and a link's motion's first frame ("moving").
var _view_began: int = 0
## What was in sight before the player took the window, put back after.
var _build_left: Dictionary = {}
## How long turning to the last page took, and the longest, in microseconds:
## the page's own work, before the batches are written at the frame's end.
var _build_turned_us: int = 0
var _build_turned_most_us: int = 0
## ...and where the longest one's time went, ms by what it did.
var _build_turned_most: Dictionary = {}
var _build_turned_last: Dictionary = {}
## The rest of the frame a page was turned in, in ms: from the turn to the
## frame's processing, the processing (every node's, the page told all
## included), the drawing on this side, and of the processing how long
## telling the page took. What a turn's frame cost besides the turn.
var _turn_frames: Array = []
var _turn_marks := PackedInt64Array()
var _told_this_frame_us: int = 0


const TURN_MARKS: Array[String] = ["turned", "process_frame", "pre_draw", "post_draw"]


func _turn_mark() -> void:
	_turn_marks.append(Time.get_ticks_usec())
	# Named in a browser's trace too (tools/web/share_steps_flow.mjs --trace).
	if OS.has_feature("web"):
		JavaScriptBridge.eval("console.timeStamp('bw:%s')" % TURN_MARKS[_turn_marks.size() - 1], true)
	if _turn_marks.size() == 4:
		var ms := func(from: int, to: int) -> float:
			return snappedf((to - from) / 1000.0, 0.1) if from > 0 and to > 0 else -1.0
		_turn_frames = [ms.call(_turn_marks[0], _turn_marks[1]),
			ms.call(_turn_marks[1], _turn_marks[2]), ms.call(_turn_marks[2], _turn_marks[3]),
			snappedf(_told_this_frame_us / 1000.0, 0.1),
			snappedf(_main_process_us / 1000.0, 0.1), snappedf(_weighed_us / 1000.0, 0.1),
			ms.call(_turn_marks[1], _probe_first), ms.call(_probe_first, _probe_last),
			ms.call(_probe_last, _turn_marks[2])]


## The first and the last node to process in a frame (FrameProbe): in the
## frame a page is turned, when every node's processing began and ended.
var _probe_first: int = 0
var _probe_last: int = 0


class FrameProbe extends Node:
	var seen: Callable

	func _process(_delta: float) -> void:
		seen.call()


func _add_frame_probes() -> void:
	for first: bool in [true, false]:
		var probe := FrameProbe.new()
		probe.name = "FirstToProcess" if first else "LastToProcess"
		probe.process_priority = -1000000 if first else 1000000
		probe.seen = func() -> void:
			if _turn_marks.size() != 2:
				return
			if first:
				_probe_first = Time.get_ticks_usec()
				JavaScriptBridge.eval("console.timeStamp('bw:first_node')", true)
			else:
				_probe_last = Time.get_ticks_usec()
				JavaScriptBridge.eval("console.timeStamp('bw:last_node')", true)
		add_child(probe)
## The part under the pointer, outlined: in the viewer, and named beside
## it; with Select in hand, what a click would take. -1 is not yet looked
## at: what is under a still pointer may have changed.
var _hover_outline: SelectionOutline
## What _select_hover last looked under the pointer for.
var _hover_asked: Array = []
var _hovered: int = 0
var _hovered_from: Vector2 = Vector2(-1, -1)
var _view_pointer: Vector2 = Vector2(-1, -1)
## The last part put down from the hand (Builder.placed), for the page.
var _last_put: int = 0
## Where the last move of the pointer left it (_input), to the fraction of
## a pixel: what the ghost was aimed by (_true_point).
var _pointer_at: Vector2 = Vector2(-INF, -INF)
## Where the system said the pointer was at that move (_pointer), and when.
var _system_at: Vector2 = Vector2(-INF, -INF)
var _pointer_seen_ms: int = 0
var _steps: StepsBar
var _inventory: PanelContainer:
	get:
		if _inventory_made == null and _built:
			_make_inventory()
		return _inventory_made
## The InventoryPanel if it has been made, else null (_make_inventory).
var _inventory_made: PanelContainer = null
var _mosaic: PanelContainer:
	get:
		if _mosaic_made == null and _built:
			_make_mosaic()
		return _mosaic_made
## The MosaicDialog if it has been made, else null (_make_mosaic).
var _mosaic_made: PanelContainer = null
var _brickify: PanelContainer:
	get:
		if _brickify_made == null and _built:
			_make_brickify()
		return _brickify_made
## The BrickifyDialog if it has been made, else null (_make_brickify).
var _brickify_made: PanelContainer = null
## The element maker: a part that is not in the library, made.
var _elements: PanelContainer:
	get:
		if _elements_made == null and _built:
			_make_elements()
		return _elements_made
## The ElementDialog if it has been made, else null (_make_elements).
var _elements_made: PanelContainer = null
## Prints and stickers for any part (src/prints/print_studio.gd).
var _studio: Node:
	get:
		if _studio_made == null and _built:
			_make_studio()
		return _studio_made
## The PrintStudio if it has been made, else null (_make_studio).
var _studio_made: Node = null
var _controls: PanelContainer:
	get:
		if _controls_made == null and _built:
			_make_controls()
		return _controls_made
## The ControlsDialog if it has been made, else null (_make_controls).
var _controls_made: PanelContainer = null
var _figures: PanelContainer:
	get:
		if _figures_made == null and _built:
			_make_figures()
		return _figures_made
## The MinifigDialog if it has been made, else null (_make_figures).
var _figures_made: PanelContainer = null
## File, Render… (src/ui/render_dialog.gd).
var _render: PanelContainer:
	get:
		if _render_made == null and _built:
			_make_render()
		return _render_made
## The RenderDialog if it has been made, else null (_make_render).
var _render_made: PanelContainer = null
## Build, Motions…: the model's own motions, played, recorded and
## rendered (src/ui/pose_panel.gd).
var _pose: PanelContainer:
	get:
		if _pose_made == null and _built:
			_make_pose()
		return _pose_made
## The PosePanel if it has been made, else null (_make_pose).
var _pose_made: PanelContainer = null
## The model's own motions, played through Grab (MotionPlayer, Motions).
var _motions: RefCounted:
	get:
		if _motions_made == null and _built:
			_make_motions()
		return _motions_made
## The MotionPlayer if it has been made, else null (_make_motions).
var _motions_made: RefCounted = null
## Tools, Simulate mechanism… (src/ui/simulate_panel.gd).
var _simulate: PanelContainer:
	get:
		if _simulate_made == null and _built:
			_make_simulate()
		return _simulate_made
## The SimulatePanel if it has been made, else null (_make_simulate).
var _simulate_made: PanelContainer = null
## Tools, Colour the hidden parts… (src/ui/hidden_colours_panel.gd).
var _hidden_colours: PanelContainer:
	get:
		if _hidden_colours_made == null and _built:
			_make_hidden_colours()
		return _hidden_colours_made
## The HiddenColoursPanel if it has been made, else null (_make_hidden_colours).
var _hidden_colours_made: PanelContainer = null
## Simulate's column, docked beside the model's, and the other panels'
## that work on the model as it is seen (Motions, Cable, hose or chain…,
## Colour the hidden parts, Stress's legend): shown while any is open, so
## the model's column (and the lens centred on it) is what is left of the
## window. Over the model's left edge Simulate's covered half a gear train
## in a window 1600 across, and a click meant for an axle landed on the
## panel; the hose tool's covered the left one of two gears a chain was to
## go round, at 1400 x 900 (keys3). On a touch screen held upright it is a
## sheet under the model instead (_place_tool_column).
var _tool_column: ScrollContainer
## Whether it is that sheet, for the phone's hint pill to stand above.
var _tool_sheet: bool = false
## The frame the column last moved in: it moves at most once a frame
## (_place_tool_column).
var _tool_moved_frame: int = -1
## What the column holds, one above the other.
var _tool_panels: VBoxContainer
## Whether opening the column folded the parts column, to put it back.
var _tool_folded_parts: bool = false
## The right-hand column opening it folded to keep the bin, to put back.
var _tool_folded_right: SideDock = null
## Whether a tool opened in the right column brought that column out from its
## rail, to fold it again as the tool closes (_show_docked_tools).
var _tool_opened_right: bool = false
## The right column's width as it stood before a tool opened in it: the width
## every tool's panel is fitted to (_fit_docked_tools).
var _tool_rest: float = 0.0
## File, Comments…: the comments pinned to the model's parts, a panel of the
## tools' column (src/ui/pins_panel.gd), made the first time it is asked for.
var _pins_panel: Control = null
## Whether --ask finished with a design rather than an apology. Read by
## the exit status, so a script can tell.
var _ask_went_well: bool = true
## Whether a left press this handler saw started the box being drawn.
## The watchdog below will not finish one it never saw begin.
var _box_began: bool = false
## The view the box is drawn in (CadCamera.MAIN, or SECOND for the second
## view beside the model): what it takes is what that view shows inside it.
var _box_view: int = CadCamera.MAIN
## A box Escape threw away while the button was still down. Its release
## is not a click, and the rest of the drag does not start another box.
var _box_dropped: bool = false
## What the pointer says. See src/ui/cursors.gd.
var _cursors: Cursors
## Which of the two things that want a picture opened the file dialog.
var _picking_reference: bool = false
var _hint: ControlsHint
var _picker: PickImage
var _mosaic_source: Image
var _playback: BuildPlayback
## Building heard and felt (FeelAudio): Settings, Sound and touch.
var _feel_audio: FeelAudio
var _outline: SelectionOutline
var _gizmo: ViewCube
var _turning: PivotMark
var _tools: TouchTools
## The phone's own bars and sheets, on a phone only (Phone.on).
var _phone: Control
## The controls over the model (use_controls): &"full", the studio's own,
## the phone's or the desktop's as the device was found at the start, or
## &"simple", Simple's (SimpleLayer), made the first time it is asked for.
var _layer: StringName = &"full"
var _simple: Control
## What going into Simple put away to come back as it was, back in Full:
## the timeline, open on a step ({} when it was not open), and where the
## notices strip stood in its column.
var _simple_left: Dictionary = {}
## The world's generation as Simple was gone into: another model opened in
## Simple meanwhile is a later one ([method _frame_after_simple]).
var _simple_gen: int = -1
## Every dialog and panel over the model sized and placed for a finger,
## where the phone's layout is (TouchSizing).
var _touch: TouchSizing
## The room kept under the model for the key strip, or the phone's row.
var _hint_area: Control
## A finger held still on the model, on a phone: its part's actions.
var _phone_hold: Timer
var _phone_hold_at: Vector2 = Vector2.ZERO
var _marquee: Marquee
var _thumbnails: PartThumbnails
## Copy, paste, duplicate, moving and turning a selection: src/ui/edit_verbs.gd.
var _verbs: EditVerbs
## Those verbs as buttons down the left of the model.
var _shell: Shell
## The offer to seat an old model's parts on their studs.
var _seat_offer: SeatOffer
var _reload_offer: ReloadOffer
## "Brickworks has been updated", with Reload (NewerBuild).
var _update_offer: UpdateOffer
## The desktop app keeping itself up to date (Updater): the check, the
## notice above the model, and Help's Check for updates… and Reinstall….
## Made at the start on the desktop only (Later): the web has none.
var _updater: Node
var _update_notice: Control
var _update_dialog: Node
## Once, where this browser may clear the person's models (StorageKeep).
var _storage_offer: StorageOffer
## The person's models kept with their account too, signed in on the web.
var _cloud: CloudModels
var _saved_models: Node:
	get:
		if _saved_models_made == null and _built:
			_make_saved_models()
		return _saved_models_made
## The SavedModelsDialog if it has been made, else null (_make_saved_models).
## A Node here: its script is loaded only when first asked for (Later).
var _saved_models_made: Node = null
var _full_offer: AccountFullOffer
## The working model could not be opened at start-up: where it is kept.
var _restore_notice: RestoreNotice
## This computer runs the simpler graphics mode, said once (GraphicsMode).
var _graphics_notice: RestoreNotice
## This week's quick build, said above the model once a copy of its template
## is open (_ask_prompt): made the first time there is one to say.
var _prompt_notice: RestoreNotice
## The month's challenge open now, or this week's quick build the copy is
## of, in one line with the other notices, its rules ticked on the model as
## it is built (ChallengeLine, a Later class): made once the first screen is
## up (_make_challenge_line), never in the viewer.
var _challenge_line: Control
## A probe's own day for the line ("2026-11-23"), else today in UTC.
var challenge_today_for_probe: String = ""
## The challenge's line standing over the model (ChallengeLine.stands): off
## in the app, said once as a note; a probe of the line itself turns it on.
var challenge_line_stands: bool = false
## Something went wrong in the app's own scripts, said above the model with
## Report this while the beta is open (bugreport, _on_script_error); made
## the first time.
var _error_notice: RestoreNotice
## Each error said so this run, by its line: once each, and at most
## ERRORS_SAID, so a fault that repeats every frame says it once.
var _errors_said: Dictionary = {}
const ERRORS_SAID := 5
## When the files other tabs and windows share with this one were last
## looked at (_watch_other_tabs), in ticks.
var _tabs_looked: int = 0
var _tabs_said_here: int = 0
## A picture of the model, and its parts list for a shop (src/ui/exports.gd):
## made the first time something asks (Later), null in [member
## _exports_made] until then.
var _exports: Node:
	get:
		if _exports_made == null and _built:
			_make_exports()
		return _exports_made
var _exports_made: Node = null
## The ruler: src/ui/measure.gd, a Later class, made as it is first taken
## out (_make_measure); null until then.
var _measure: Node3D = null
## Laying a hose, a tube or a chain: src/ui/flex_tool.gd.
var _flex: FlexTool
## The Wall and Roof tools (wallroof).
var _house: HouseTool
## The assistant (src/ai/assistant.gd, a Later class): made the first time
## anything asks for it once the window is built, wired as it is made
## (_make_assistant). A first screen never asks.
var _assistant: Node:
	get:
		if _assistant_made == null and _built:
			_make_assistant()
		return _assistant_made
## The assistant if anything has made it, else null: for what has nothing
## to tell one that was never made (forgetting what it built, say).
var _assistant_made: Node = null
## A long job says when it is done (src/ui/done_note.gd, a Later class): made
## with the first job that tells it, or Render's dialog (_done_note); null
## until then.
var _done_note_made: Node = null
## Set as _build_ui ends: what is made on first use is wired to what the
## window has, so it is made only once all of that is there.
var _built: bool = false
## Open only when --mcp asked for it. See src/net/command_socket.gd.
var _commands: Node = null
## Designing on the person's own Claude subscription, by starting the
## Claude Code they already have and pointing it back at this app.
var _claude_code: ClaudeCode = null
## Designing with another provider's model on the person's own key
## (DesignerLoop), and the in-process MCP server it is a client of when no
## port or connector has one.
var _designer: Node = null
var _designer_rpc: Node = null

var _library: PartLibrary


## Screen-space antialiasing, where there is any.
##
## It was a project setting, which the web build could not honour:
## FXAA exists only on Forward+ and Mobile, and the browser runs
## Compatibility. Godot does not fall back quietly — it warns on every
## load, which is a line in everyone's console about a setting they
## cannot change.
## Make a pixel of interface the size a person expects.
##
## The project stretches its 1600 x 900 layout to the canvas
## (canvas_items, expand), device pixels and all, so a high-density
## screen is already accounted for: a 1400 point window shows 1600 units
## of interface at any ratio. This multiplied that by the device ratio as
## well, so at two to one the same window had 800 units for a toolbar and
## two panels that need about 1270, and the toolbar ran off at "He…"
## with the assistant off the page — on every Retina screen.
##
## A narrow screen is the case that wants more: there the panels are
## drawers (ROOMY), and a phone given the full 1600 units shows them a
## few millimetres tall. So below that width the factor is worked out
## from the window's size in points, giving about 720 units across and
## 480 down, whatever the ratio. The 3D is unaffected either way; it
## renders at full device resolution.
##
## And a laptop's window is the case between: wide enough for both panels,
## narrower than the layout. At 1280 x 720 the stretch alone drew all of it
## at 0.8, so text set at eleven units was under nine pixels — part
## numbers, notes, the key strip — on exactly the screens most people
## have. So no window that keeps its panels was drawn below 1.0, on the
## desktop as in a browser; the model's column gives up the room.
## Since the frame of fixed zones (studio2, docs/STUDIO_LAYOUT.md) a unit is a
## point at every desktop size: its sizes are a window's (app bar 44, tool bar
## 56, status 28, words 12 and 13). A window under 768 tall (a laptop's 1280 x
## 720, a browser on a 1366 x 768 screen) was drawn at 0.92 so Edit's menu kept
## to 63% of it: every word of 12 came out 11 px, the tool bar 51. One over
## 1600 x 900 was drawn larger, a 1920 x 1080 one at 1.2: the tool bar 67, the
## words of 13 at 16. Now a short window gives the model less height and a
## long panel scrolls (Edit stands whole in 720, to y 530), and a big one gives
## the model the room, as every CAD program does; Settings, Interface size is
## for eyes that want it larger.


## The content scale for a window this many points across and down: a
## pure function of the window, so a check can ask it about any size.
## About 720 units across for the phone's layout alone ([param phone]): a
## desktop browser window under ROOMY was given it too, so a 933 x 600 window
## laid the studio out 746 units across, every bar and word 1.25 points to the
## unit, and the app bar and the tool bar ran off its right edge (startfix,
## narrowfit). A desktop window is a unit to the point at every size, as the
## desktop app's always was; what does not fit folds (Folds).
static func screen_factor(across: float, down: float, web: bool, phone: bool = false) -> float:
	var stretched: float = minf(across / 1600.0, down / 900.0)
	if across < ROOMY and web and phone:
		var wanted: float = minf(across / 720.0, down / 480.0)
		return clampf(wanted / stretched, 1.0, 3.0)
	return 1.0 / stretched


## The interface's height, in its own units, below which the studio's frame
## runs off the window (studio2, measured by apphunt 12-07): the app bar, the
## tool bar and the status bar (129), the left panel's tabs (41), the parts
## search, kinds and count (158), one row of tiles (123) and the colours
## (104), one under another; the inspector and the tiles scroll. It was 650,
## the old frame's (the site's 61-point header over the bin, appchrome), and
## held 150% to 138% in a 1400 x 900 window the new frame fills at 150%.
const LEAST_DOWN := 560.0
## And its width: the tool bar with its labels dropped (898), the narrowest
## the frame lays out; the side panels take turns below 1350.
const LEAST_WIDE := 900.0


## [method screen_factor], times Settings, Interface size: bigger or smaller
## than the window would draw it, for eyes that want it so. Bigger only as
## far as the frame still fits the window: on a laptop's 1280 x 800 150%
## draws at 142%, and a 1400 x 900 window or bigger gets all of it. A
## phone's frame is its own (PhoneShell), laid out in points, and gets all
## of it too.
static func sized_factor(across: float, down: float, web: bool, size: float,
		phone: bool = false) -> float:
	var screen: float = screen_factor(across, down, web, phone)
	var factor: float = screen * size
	if factor > screen and not phone:
		var stretched: float = minf(across / 1600.0, down / 900.0)
		var fits: float = minf(down / (stretched * LEAST_DOWN), across / (stretched * LEAST_WIDE))
		factor = maxf(screen, minf(factor, fits))
	return factor


## Scaled as a browser scales it: on the web, and for a check that lays a
## window out as a phone's browser does from its first frame (sizes_probe).
## Scaled as a desktop at first, what is sized once as it is made (the parts
## bin's zoom) was the desktop's when the check set a browser's scale after.
static var scaled_as_web: bool = OS.has_feature("web")


func _match_screen_density() -> void:
	var across: float = Room.across()
	var down: float = Room.down()
	if across <= 0.0 or down <= 0.0:
		return
	var factor: float = sized_factor(across, down, scaled_as_web,
		ShellPrefs.interface_size(), Phone.on())
	# A tablet's layout for a finger is in points, and turned it keeps them;
	# the person's interface size scales it as it scales the phone's.
	if Phone.wide():
		factor = Phone.tablet_factor(across, down) * ShellPrefs.interface_size()
	# Only when it changes: setting it resizes the visible rect, which is
	# what calls this again, and the factor (of the window alone) is then the
	# same. Changed by any amount, not 0.01 or more: under 1600 across a
	# point is 1600 / width of the factor, so a window narrowed or widened by
	# less than about 1% (8 units at 1300) kept the factor, and the window's
	# units with it, it was last set at: 1307 and 1303 wide were laid out
	# 1311 units across, scaled down, and the app bar folded as for 1311.
	# The frame was laid out to the width the window had come from, its
	# folds different at one width going narrower and wider (foldsfix,
	# tabfit's sweep at 1173, 1298, 1299 and 1307).
	if not is_equal_approx(get_window().content_scale_factor, factor):
		var began: int = Time.get_ticks_usec()
		get_window().content_scale_factor = factor
		FrameLaps.add(&"main.density", began)


## Where the ghost stands, in whole LDU, or null while there is none.
func _ghost_on_page() -> Variant:
	var at: Variant = _builder.ghost_place() if _builder != null else null
	if at == null:
		return null
	var place: Vector3 = at
	return [roundi(place.x), roundi(place.y), roundi(place.z)]


## The sub-assemblies as the page is told of them twice a second: [their
## own parts by path (Assemblies.parts_by_path), the box round each one's
## own parts (Assemblies.own_bounds)], worked out again only when the model
## or its history moved on. Worked out at every telling, they walked every
## part of the model three times twice a second, in a browser, whatever
## the model was doing: on a set of thousands of parts, frames of an
## orbit and of a step of the timeline.
func _page_assemblies() -> Array:
	if _shell == null:
		return [{}, {}]
	var now: Array = [_world.revision, _store.scenery.size(), _builder.history_depth()]
	# The newest step by itself, not by what it holds: an undo and a redo
	# leave as many steps, the newest another. No history is no step (an
	# empty one is made afresh at every asking, and is never the same).
	var step: Variant = _builder.last_step() if _builder.history_depth() > 0 else null
	if _page_tree.is_empty() or _page_tree[0] != now or not is_same(_page_tree[1], step):
		_page_tree = [now, step, _shell.assemblies.parts_by_path(),
			_shell.assemblies.own_bounds()]
	return [_page_tree[2], _page_tree[3]]


var _page_tree: Array = []


## The kinds of end the part in hand joins by, each once, or [] when nothing
## is in hand (JointSnap.ends_of, worked out once a part).
func _held_ends() -> Array:
	var out: Array = []
	if _builder == null or _builder.held_part.is_empty():
		return out
	for end: JointSnap.End in JointSnap.ends_of(_library.mesh_for(_builder.held_part)):
		if not out.has(end.kind):
			out.append(end.kind)
	return out


## The ghost's whole pose, place and turn, or null while there is none:
## twelve numbers, the place then the basis by columns, to a thousandth.
## tools/web/placing_flow.mjs compares it with where a click put the part.
func _ghost_pose_on_page() -> Variant:
	if _builder == null or _builder.ghost_place() == null:
		return null
	return _pose_numbers(_builder.ghost_transform())


## The last part put down from the hand, and its pose as the ghost's is
## told: {part, pose}, or null.
func _put_on_page() -> Variant:
	var brick: BrickWorld.Brick = _world.get_brick(_last_put) if _last_put != 0 else null
	if brick == null:
		return null
	return {"part": brick.part_id, "id": brick.id, "pose": _pose_numbers(brick.transform)}


## The one part selected, where it stands: {part, id, pose}; null for none or
## more than one.
func _chosen_on_page() -> Variant:
	if _builder.selection.size() != 1:
		return null
	var brick: BrickWorld.Brick = _world.get_brick(int(_builder.selection.keys()[0]))
	if brick == null:
		return null
	return {"part": brick.part_id, "id": brick.id, "pose": _pose_numbers(brick.transform)}


static func _pose_numbers(at: Transform3D) -> Array:
	var out: Array = []
	for v: Vector3 in [at.origin, at.basis.x, at.basis.y, at.basis.z]:
		for n: int in 3:
			out.append(snappedf(v[n], 0.001))
	return out


## Each sub-assembly's own parts, where they are on the page: path ->
## {x, y} in CSS pixels, the top middle of their bounds.
func _assembly_places(to_window: Transform2D, per_css: float) -> Dictionary:
	var out: Dictionary = {}
	if _shell == null or _camera == null:
		return out
	var boxes: Dictionary = _page_assemblies()[1]
	for path: String in boxes:
		var box: AABB = boxes[path]
		var top := Vector3(box.get_center().x, box.end.y, box.get_center().z)
		if _camera.is_position_behind(top):
			continue
		var at: Vector2 = to_window * _camera.unproject_position(top) / per_css
		out[path] = {"x": roundi(at.x), "y": roundi(at.y)}
	return out


## Sections (SectionsUi) for tools/web/sections_flow.mjs: what was
## suggested, what is broken out, the exploded view, the last evaluation, and
## where each suggestion's row and each sub-assembly's row is in the model
## tree, to be clicked.
func _sections_on_page(to_window: Transform2D, per_css: float) -> Dictionary:
	if _shell == null or _shell._sections == null:
		return {}
	var said: Dictionary = _shell.sections.page_state()
	var rows: Dictionary = {}
	var rects: Dictionary = _shell.outliner.row_rects()
	for meta: String in rects:
		if meta.is_empty() or meta == Outliner.SUGGESTED:
			continue
		var centre: Vector2 = to_window * (rects[meta] as Rect2).get_center() / per_css
		rows[meta.trim_prefix(Outliner.SUGGESTION)] = {"x": roundi(centre.x),
			"y": roundi(centre.y)}
	said["rows"] = rows
	# ...and, drawn apart, where on the page each section is drawn: its box's
	# middle, for a check to click a section where it is seen.
	var drawn: Dictionary = {}
	if _shell.sections.is_exploded() and _camera != null:
		for one: Dictionary in _shell.sections.sections.sections():
			var box: AABB = _shell.sections.drawn_bounds(str(one["path"]))
			if box.size == Vector3.ZERO or _camera.is_position_behind(box.get_center()):
				continue
			var at: Vector2 = to_window * _camera.unproject_position(box.get_center()) / per_css
			drawn[str(one["path"])] = {"x": roundi(at.x), "y": roundi(at.y)}
	said["drawn"] = drawn
	return said


## Each sub-assembly's own parts, how high: path -> [lowest, highest], the
## heights of their origins in LDU.
func _assembly_heights() -> Dictionary:
	var out: Dictionary = {}
	if _shell == null:
		return out
	var boxes: Dictionary = _page_assemblies()[1]
	for path: String in boxes:
		var box: AABB = boxes[path]
		out[path] = [box.position.y, box.end.y]
	return out


## Where on the page each connector a part could be put onto is: a hole's
## middle, the middle of what a pin or an axle has free, a bar's or a
## clip's middle (JointSnap.End.middle). At most 160, in front of the view.
func _joint_places(to_window: Transform2D, per_css: float) -> Array:
	var out: Array = []
	# Only with a part in hand, which is when one is put onto them
	# (tools/web/technic_flow.mjs reads them so). Every connector of every
	# part is worked out again after any change to the model, and on a
	# Technic set of thousands of parts that was at every telling after
	# each edit, a part in hand or not.
	if _builder == null or _camera == null or _verbs == null or not _verbs.shows_ghost():
		return out
	for site: JointSnap.End in _builder.joint_sites():
		if out.size() >= 160:
			break
		var point: Vector3 = site.middle()
		if _camera.is_position_behind(point):
			continue
		var brick: BrickWorld.Brick = _world.get_brick(site.brick)
		var at: Vector2 = to_window * _camera.unproject_position(point) / per_css
		out.append({"brick": site.brick, "part": brick.part_id if brick != null else "",
			"kind": site.kind, "x": roundi(at.x), "y": roundi(at.y)})
	return out


## Where the assistant's controls are on screen, put where the page can
## read it: window.brickworksControls, centres in CSS pixels, visible ones
## only. Web builds only, twice a second.
##
## tools/web/assistant_flow.mjs drives the panel as a person does, by
## clicking, and clicked at fixed positions — until a longer paragraph in
## the key form moved the field down seventeen pixels, the click landed on
## the text, and the key was typed into the app as keyboard shortcuts.
## A person finds the field by looking; this is how the test looks.
##
## What a key or a click changes is told in the frame it changed
## ([method _page_moment]), not at the next half second. The app left a
## sub-assembly in the frame after Escape, but the page heard at its next
## half second, and the frames that lit the rest of the model again took
## 0.4 to 4 seconds in a browser's software renderer: a check that read
## the page 600 ms after the key found the wing still being edited, as
## often as not (assembly_flow.mjs on the m37 preview, 2026-10-16).
func _tell_page() -> void:
	if not OS.has_feature("web") or not _built:
		return
	var now: int = Time.get_ticks_msec()
	var moment: Array = _page_moment()
	if now - _told_page_at < 500 and moment == _told_moment:
		return
	# While the view turns, told when it rests, or every TELL_MOVING_MS: on
	# a phone at a quarter speed the telling was 13 ms of a car's frame and
	# 30 of Orthanc's, and a frame there takes 400 ms, so twice a second was
	# every frame of the turn. Nothing told is drawn.
	if moment == _told_moment and _camera != null and _camera.is_moving() \
			and now - _told_page_at < TELL_MOVING_MS:
		return
	# At rest, told once after the last thing that happened (an input, an
	# edit, a frame drawn, an answer, a check's question: Wake), then every
	# TELL_RESTING_MS: twice a second, a still phone at a quarter speed
	# spent 5 to 13 ms of a frame on it for nobody (idlesleep).
	# A control left out because it had moved or come since the telling
	# before (_page_places) is owed the next half second's, a few times:
	# held to TELL_RESTING_MS, Sign in's address and Disconnect came two
	# seconds after they stood still, and the checks that read them first
	# found nothing (account, oauth; nightly 2026-11-24).
	var settling: bool = _places_unsettled and _places_settling < PLACES_SETTLING
	if moment == _told_moment and not Wake.owed(_told_page_at) and not settling and Wake.on \
			and now - _told_page_at < TELL_RESTING_MS:
		return
	# Never in a frame that answers the person (_answering: a touch, click or
	# key heard this frame). Telling the page is 10 to 35 ms of a phone's or
	# this box's main thread (share_steps' laps: the state 5 to 22, the
	# controls 1 to 10, the share 3 to 7), and the page shows nothing until
	# the frame's callback returns, so a tap's outline waited for it: a
	# selection changes the moment, which was told in the frame it changed.
	# Told instead in a task of its own straight after the frame is handed
	# over (_tell_after_frame), before the next frame, so a check reading the
	# page after the act finds it as it did. And while input comes frame
	# after frame (a finger carrying a part, the pointer sweeping), told every
	# TELL_MOVING_MS as a turn is, not every half second: each telling was a
	# frame the finger's part stood still (phonespeed, 2026-11-30).
	if _tell_after_due:
		return
	if _answering:
		if moment == _told_moment and now - _told_page_at < TELL_MOVING_MS:
			return
		_hear_look_ask()
		_hear_controls_ask()
		_tell_after_frame()
		return
	_hear_look_ask()
	_hear_controls_ask()
	_tell_page_now()


## Whether this frame answers an input (Wake.take_heard, each frame): the
## page is told after it, not in it (_tell_page).
var _answering: bool = false
## Whether a telling waits for the task after this frame.
var _tell_after_due: bool = false
var _tell_after: JavaScriptObject = null


## The page told in a task of its own once this frame's callback has
## returned, so the frame is handed over first: a timeout of 0 runs after
## the browser's rendering step that took the frame, and before the next
## frame's callback.
func _tell_after_frame() -> void:
	_tell_after_due = true
	if _tell_after == null:
		_tell_after = JavaScriptBridge.create_callback(_told_after_frame)
		JavaScriptBridge.get_interface("window").set(&"brickworksTellAfter", _tell_after)
	JavaScriptBridge.eval("setTimeout(function () { window.brickworksTellAfter(); }, 0)", true)


func _told_after_frame(_args: Array) -> void:
	if not _tell_after_due:
		return
	_tell_after_due = false
	if _built and is_inside_tree():
		_tell_page_now()


## Everything the page is told (_tell_page says when).
func _tell_page_now() -> void:
	var now: int = Time.get_ticks_msec()
	var moment: Array = _page_moment()
	if _places_unsettled and _places_settling < PLACES_SETTLING:
		_places_settling += 1
	_told_page_at = now
	_told_moment = moment
	var telling: int = Time.get_ticks_usec()
	var ratio: Variant = JavaScriptBridge.eval("window.devicePixelRatio", true)
	var per_css: float = float(ratio) if ratio != null and float(ratio) > 0.0 else 1.0
	var to_window: Transform2D = get_viewport().get_final_transform()
	var lap: int = Time.get_ticks_usec()
	var laps: Dictionary = {}
	var where: Dictionary = _page_places(_page_controls(), to_window, per_css)
	if _gizmo != null and _gizmo.is_visible_in_tree() and not _gated():
		var faces: Dictionary = _gizmo.face_points()
		for face: String in faces:
			var at: Vector2 = to_window * (faces[face] as Vector2) / per_css
			where[face] = {"x": roundi(at.x), "y": roundi(at.y)}
	JavaScriptBridge.eval("window.brickworksControls = %s" % JSON.stringify(where), true)
	lap = _lap(laps, "controls", lap)
	# And, when a check asks for it, the model's part of the window and
	# what covers it (model_cover): a grid of points over it walked
	# through the interface is too much work to do twice a second.
	if not _gated() and bool(JavaScriptBridge.eval("window.brickworksAskLayout === true", true)):
		JavaScriptBridge.eval("window.brickworksAskLayout = false", true)
		JavaScriptBridge.eval("window.brickworksLayout = %s"
			% JSON.stringify(_layout_for_page(to_window, per_css)), true)
	# And, on a phone, every target a finger has and every line of text,
	# by its size in points, when a check asks (tools/web/phone_flow.mjs).
	if _phone != null and bool(JavaScriptBridge.eval("window.brickworksAskPhone === true", true)):
		JavaScriptBridge.eval("window.brickworksAskPhone = false", true)
		JavaScriptBridge.eval("window.brickworksPhone = %s"
			% JSON.stringify(_phone_audit(to_window, per_css)), true)
	# And every word the window shows, when a check asks: the canvas has no
	# text a page can read (tools/web/noai_flow.mjs searches it for AI).
	if bool(JavaScriptBridge.eval("window.brickworksAskWords === true", true)):
		JavaScriptBridge.eval("window.brickworksAskWords = false", true)
		JavaScriptBridge.eval("window.brickworksWords = %s" % JSON.stringify(words_shown()), true)
	# And a guest's keep ask's pill put up, for a check that asks (fit_check:
	# filled, 28 px tall or more, in the top bar, at every size): a check's
	# quiet start only, nothing counted or kept (KeepAsk.show_for_check).
	if _keep_ask != null and quiet_check() and bool(JavaScriptBridge.eval("window.brickworksAskKeep === true", true)):
		JavaScriptBridge.eval("window.brickworksAskKeep = false", true)
		_keep_ask.call("show_for_check")
		JavaScriptBridge.eval("window.brickworksKeep = true", true)
	# And where on the plate and on a wall the Wall and Roof tools' pointer
	# goes, when a check asks (tools/web/house_flow.mjs): the canvas has no
	# cells a page can find.
	if _house != null and bool(JavaScriptBridge.eval("!!window.brickworksAskHouse", true)):
		var asked: Variant = JSON.parse_string(str(JavaScriptBridge.eval(
			"JSON.stringify(window.brickworksAskHouse)", true)))
		JavaScriptBridge.eval("window.brickworksAskHouse = null", true)
		if asked is Dictionary:
			JavaScriptBridge.eval("window.brickworksHouse = %s"
				% JSON.stringify(_house.page_spots(asked, to_window, per_css)), true)
	if not _page_title.is_empty():
		# "Done · " before it while a long job's end waits to be seen (DoneNote).
		var titled: String = _page_title if _done_note_made == null \
			else str(_done_note_made.call("titled", _page_title))
		JavaScriptBridge.eval("if (document.title !== %s) document.title = %s"
			% [JSON.stringify(titled), JSON.stringify(titled)], true)
	# And how many parts are standing, so a browser check can tell that a
	# click put something down rather than guess it from the pixels.
	if _world != null:
		JavaScriptBridge.eval("window.brickworksBricks = %d" % _world.brick_count(), true)
	# And what a test cannot see in the canvas: how many bricks there are,
	# what is in hand, which parts were made here.
	lap = _lap(laps, "before_state", lap)
	JavaScriptBridge.eval("window.brickworksState = %s" % JSON.stringify({
		"bricks": _world.brick_count() - _store.scenery.size(),
		# The model's revision now and when it changed to it, and the one
		# the status bar's weighing last answered for and when (ticks, ms):
		# a browser check times the weigh's answer after an edit
		# (cad_frames, paceweigh).
		"weigh": [_world.revision, _changed_at, _said_revision, _said_at],
		# The controls over the model, "full" or "simple" (use_controls).
		"controls": String(_layer),
		# Parts of a model just opened still on their way over the network
		# (ModelStore.awaited): a browser check waits for none, rather than
		# for the count to hold still between two looks, which it does
		# between two arrivals (booklet_flow.mjs on 7636, 2026-10-16).
		# And those of one being laid, not down yet (ModelStore.laying).
		"awaited": _store.awaited.size() + (_store.still_to_lay if _store.laying else 0),
		# What the last open cost, phase by phase, in ms (ModelStore.open_phases):
		# tools/web/library_flow.mjs says it.
		"open_phases": _store.open_phases,
		# The rows of the app's menu while it is open (ModelBar.mark), for
		# tools/web/app_menu_flow.mjs: [] while it is shut.
		"app_menu": _open_rows(_bar.mark.get_popup()) if _bar != null and _bar.mark != null else [],
		# Help's rows while it is open: in a browser under the studio's frame
		# the app's own menu's rows are its (Shell.menu_rows, app_menu_flow).
		"help_menu": _open_rows(_shell.menu_popup("Help")) if _shell != null and _shell.menu_popup("Help") != null else [],
		# Find a command, open or not, what is typed and its rows
		# (tools/web/palette_flow.mjs).
		"palette": _shell._palette.page_state() if _shell != null and _shell._palette != null else {},
		# Who made the model and on what terms, when it is someone else's
		# (ModelStore.credit): tools/web/library_flow.mjs reads it.
		"credit": _store.credit,
		# What it stands on, and the plates laid as scenery, for
		# tools/web/floor_flow.mjs.
		"floor": _store.model_floor.to_meta().trim_prefix(ModelFloor.META),
		"scenery": _store.scenery.size(),
		"own_plate": _floor != null and _floor.has_own_plate(),
		# Whether what is laid is what the floor says (FloorLayer.is_stale):
		# a tab brought back stood on nothing (uxaudit10 #3, tabsfloor_flow).
		"floor_laid": _floor != null and not _floor.is_stale(),
		"held": _builder.held_part,
		# The window's tabs (documents step 5, tools/web/doctabs_flow.mjs):
		# each one's title, dot and camera, the one shown, the close question
		# while it is up, and each open or closed tab's saved file by its bytes.
		"tabs": tabs_state(),
		# Build your first model: its step, its card's words and where its
		# glow is (tools/web/first_build_flow.mjs puts each part on the glow).
		"guide": _shell.first_build.page_state(to_window, per_css) \
			if _shell != null and _shell.first_build != null else {},
		# ...or a minifigure, and the one on the Minifigure builder's bench
		# while it is open, part by slot (tools/web/dialogs_flow.mjs builds
		# one by finger and stands it in the model).
		"figure_held": not _builder.held_figure.is_empty(),
		"bench": _figures_made.figure.parts if _figures_made != null and _figures_made.visible else {},
		# ...the kinds of end it joins by (JointSnap.ends_of: pin, pin_hole,
		# tyre...), so tools/web/cad_task_flow.mjs aims a pin at a hole and a
		# tyre at a rim, as a person aims a part by what it goes on...
		"held_ends": _held_ends(),
		# ...and its colour, as the note under the palette names it
		# (tools/web/cad_task_flow.mjs reads which swatch a click took).
		"colour": _builder.held_color,
		# ...and the parts the search in sight lists first, as its tiles read
		# (the parts browser's under the studio's frame: parts_finder).
		"found": parts_finder().call(&"first_found") if _bin != null else [],
		# ...and the names on those tiles (tools/web/bin_tiles_flow.mjs), the
		# browser's under the studio's frame (Techniques' too: bin_flow).
		"tile_names": parts_finder().call(&"tile_names") if _bin != null else [],
		# ...and which set's parts they are (/app?parts=, sets364).
		"bin_set": _bin.set_showing() if _bin != null else "",
		# ...and what its first tiles count, [[part/colour, left], ...] (SetBin).
		"bin_left": _bin.counts_shown() if _bin != null else [],
		# ...and what its last count cost the frame, in ms (From my bricks).
		"bin_recount_ms": _bin.recount_ms if _bin != null else 0.0,
		# ...and the colour Enter in the colour's name would take.
		"colour_first": _bin.colour_first() if _bin != null else -1,
		"custom": _library.custom.keys(),
		# The parts the model is made of, by number: a printed version swapped
		# in (tools/web/decor_flow.mjs) is one the canvas cannot name.
		"parts": _part_ids_now(),
		# ...and the pieces of LDCad skin among them, a file's flexible
		# parts drawn (tools/web/flex_skin_flow.mjs), however many parts.
		"skins": _skins_now(),
		# The tool in use and what is selected, so a browser check can
		# tell a click that selected from one that put a part down.
		"mode": _verbs.mode if _verbs != null else "",
		"selected": _builder.selection.size(),
		# View, Split: whether the second view shows.
		"split": _split != null and _split.is_showing(),
		# Make, Reference picture…: the picture to build over, as the model
		# keeps it (ReferenceImage.page_state).
		"reference": _reference.page_state() if _reference != null else {},
		# ...and which, the first few: tools/web/centre_check.mjs clicks a
		# part and asks whether that one was taken.
		"selection": _builder.selection.keys().slice(0, 12),
		# ...and their colours, the first few (tools/web/phone_flow.mjs
		# paints one by a swatch and undoes it).
		"selected_colours": _selected_colours(),
		"carrying": _builder.is_carrying(),
		# ...and the one part selected where it stands, its part and pose,
		# how many parts are tinted (a drag's balance marks, a refusal's
		# red) and what the Hinge tool outlines (tools/web/cadhand_flow.mjs).
		"chosen": _chosen_on_page(),
		"tinted": _world.tinted_ids().size(),
		"swings": _swing_lit.size(),
		# ...and whether the model is drawn as a picture under the hand while
		# it is dragged, and how many times it has been (HandFreeze).
		"freeze": _hand_freeze.page_state() if _hand_freeze != null else {},
		# The taps of two and three fingers and the double taps the camera
		# has said, and the steps there are to undo and redo: a browser
		# check counts an undo no gesture asked for (phonefingers).
		"fingers": _camera.taps_said,
		"history": [_builder.history_depth(), _builder._redo.size()],
		# The timeline, while it is up: its order, caption and step's parts
		# (tools/web/steps_flow.mjs).
		"timeline": _steps.page_state() if _steps != null else {},
		# The booklet's page being laid out by hand, its items in page mm
		# (tools/web/booklet_edit_flow.mjs).
		"page_editor": _page_editor_made.page_state() if _page_editor_made != null else {},
		# The page the Booklet shows in the view's zone (uxaudit3 #3).
		"booklet_page": _booklet_page.page_state() if _booklet_page != null else {},
		# What the renderer is drawing it with, and the frames this app's own
		# work made slow, for tools/web/freeze_check.mjs: a browser's long
		# tasks include drawing, which in software is most of a second a
		# frame and says nothing about this code.
		"batches": _drawn[0],
		"triangles": _drawn[1],
		"now": Time.get_ticks_msec(),
		"slow": _slow_frames,
		# What a frame draws and costs (FrameBudget): the cuts made on a
		# slow device, the frames timed and each judgment.
		"look": _budget.page_state() if _budget != null else {},
		# ...and the looks drawn ahead of their first use (LookWarm).
		"looks_warm": _looks_warm.page_state() if _looks_warm != null else {},
		"busy": _busy_frames,
		# Whether Render's renderer was made ready while the window sat idle
		# (RenderDialog._warm_when_idle), for tools/web/render_open_check.mjs,
		# which presses Render after it, as a person opening it later does.
		"render_ready": bool(_render_made.call("renderer_ready")) if _render_made != null else false,
		"told_ms": roundi(_told_page_us / 1000.0),
		"told_most_ms": roundi(_told_page_most_us / 1000.0),
		"playing": _playback != null and _playback.is_playing(),
		# The sub-assemblies, path -> their own parts, and the one being
		# edited: what tools/web/assembly_flow.mjs reads the tree by.
		"tree": _page_assemblies()[0],
		"editing": _shell.assemblies.entered if _shell != null else "",
		# ...and where on the page each one's own parts are, since opening
		# a model frames the view on it afresh.
		"places": _assembly_places(to_window, per_css),
		# ...and how high, lowest and highest part, in LDU: where to put a
		# cut that opens the room one stands in (see_inside_flow.mjs).
		"heights": _assembly_heights(),
		# Where the connectors a part can be put onto are on the page, and
		# whether the ghost is on one and may go down there, for
		# tools/web/technic_flow.mjs to aim a pin at a hole as a person does.
		"joints": _joint_places(to_window, per_css),
		# ...and Connect's stage, the points of the part in hand it offers on
		# the page and the one picked (ConnectTool).
		"connect": _verbs._connect_tool.page_state(to_window, per_css)
			if _verbs != null and _verbs._connect_tool != null
			else {"stage": "", "points": [], "chosen": ""},
		"on_joint": _builder.is_on_joint(),
		"can_place": _builder.can_place(),
		# Where the ghost stands, for tools/web/idle_check.mjs to know the
		# pointer moved it before asking that the move was drawn.
		"ghost": _ghost_on_page(),
		# ...its whole pose, and the pose of the part last put down from
		# the hand: what the ghost showed and where the part went, for
		# tools/web/placing_flow.mjs.
		"ghost_pose": _ghost_pose_on_page(),
		"put": _put_on_page(),
		# ...and where the app last saw the pointer move, and where the
		# system says it is, in the window's pixels.
		"pointer": {"moved": [snappedf(_pointer_at.x, 0.01), snappedf(_pointer_at.y, 0.01)]
			if _pointer_at.x > -INF else null,
			"system": [snappedf(get_viewport().get_mouse_position().x, 0.01),
				snappedf(get_viewport().get_mouse_position().y, 0.01)]},
		# Where the view is: how far it has turned in all (not wrapped),
		# its tilt, its distance and what it looks at, for
		# tools/web/nav_flow.mjs to see a drag turn it all the way round.
		"view": {"yaw": _camera.yaw_turned(), "pitch": _camera.pitch_now(),
			"distance": _camera.distance_now(),
			"focus": [_camera.focus_now().x, _camera.focus_now().y, _camera.focus_now().z],
			"tool": _verbs.mode if _verbs != null else ""},
		# The status bar's line: what the mouse will do now.
		"hint": _verbs.hint() if _verbs != null else "",
		# The Wall and Roof tools: what stands, and why the last act laid
		# nothing (tools/web/house_flow.mjs).
		"house": _house.page_state() if _house != null else {},
		# Whether the browser agreed to keep the models, what Account says of
		# it and the warning above the model, and File, Versions… (StorageKeep,
		# tools/web/keep_flow.mjs).
		"storage": {"state": StorageKeep.state(), "words": StorageKeep.words(),
			"account": _account_panel.storage_words() if _account_panel != null else "",
			"warning": _storage_offer.words() if _storage_offer != null else "",
			# What share of the window the notices strip over the model takes, 0 to 1
			# (phone_flow, recipient_flow: the warning stood seven lines and three
			# buttons over half a phone on a return, uxaudit11 #10).
			"strip": _strip_share(),
			"versions": _shell._versions.page_state() if _shell != null and _shell._versions != null else {},
			"title": _store.title},
		# The models kept with the account, as the last look found them
		# (CloudModels, tools/web/cloud_library_flow.mjs).
		"cloud": _cloud.page_state() if _cloud != null else {},
		# File, Open, Rename or delete saved models…, and the full account's
		# offer of it (tools/web/cloud_library_flow.mjs).
		"saved_models": _saved_models_made.page_state() if _saved_models_made != null else {},
		"room_offer": _full_offer.words() if _full_offer != null else "",
		# Help, Send feedback…: what is chosen, ticked and said
		# (FeedbackDialog, tools/web/feedback_flow.mjs).
		"feedback": _shell._feedback.page_state() if _shell != null and _shell._feedback != null else {},
		# What came into the feed since it was last opened: the count on
		# the bell, Account's words and what its panel says
		# (tools/web/follows_flow.mjs).
		"feed": {"count": _account_panel.feed_count if _account_panel != null else 0,
			"account": _bar.account_words() if _bar != null else "",
			"bell": _bar.bell_words() if _bar != null else "",
			"panel": _account_panel.feed_words() if _account_panel != null else ""},
		# The bell's notices, newest first, by their words (personstart_flow
		# reads a safe start's word of the tabs it left).
		"notices": Notices.items().map(func(item: Dictionary) -> String: return str(item["words"])),
		# The face Account wears (BwFace, tools/web/app_face_flow.mjs).
		"face": _bar.face_state() if _bar != null else {},
		# Which columns are open, and how the window shares them out: a
		# narrow window shows one at a time, so a browser flow knows which
		# rail to click for a control in the other (openColumnFor in
		# tools/web/browser.mjs).
		"columns": {"parts": _bin_dock.is_open(), "assistant": _chat_dock.is_open(),
			"properties": _props_dock.is_open() if _props_dock != null else _bin_dock.is_open(),
			"share": _columns,
			# Build together's tab in the right column, and on its rail while
			# that is folded (tools/web/invite_flow.mjs, uxaudit7 #6).
			"together": _frame != null and _frame.inspector != null \
				and bool(_frame.inspector.call("together_lent")),
			"rail_right": _right_rail != null and _right_rail.visible},
		# Settings, Assistant (AI): whether the assistant is in the window at
		# all (tools/web/noai_flow.mjs), and the first visit's line offering it.
		"assistant": _shell.assistant_shown if _shell != null else false,
		"offer": _offer != null and _offer.visible,
		# On touch, the notices' row of chips (phonechrome).
		"chips": chips_state(),
		# The studio's first screen (tools/web/studiostart_flow.mjs): what it
		# shows, and when it held three real things after the studio was up.
		"studio_start": _start_state(),
		# The first part's card up (FirstPart): web/tally.js counts it as the
		# panel first_part, the step before a first part put down.
		"first_part": _first_part != null and bool(_first_part.call("is_shown")),
		# What the last 3D model brickified came to, for brickify_flow.mjs.
		"brickified": _brickify_made.last_summary if _brickify_made != null else "",
		# The size the panel will lay it at, so a flow knows what it typed was taken.
		"brickify_studs": _brickify_made.studs() if _brickify_made != null else 0,
		# The model the panel holds, as it was read (mesh_formats_flow.mjs).
		"brickify_read": {"name": _brickify_made.model().name,
			"triangles": _brickify_made.model().triangle_count(),
			"coloured": _brickify_made.model().coloured, "up": _brickify_made.model().up,
			"textures": _brickify_made.model().textures.size()}
			if _brickify_made != null and _brickify_made.model() != null else {},
		# What a page of the site handed over for a tool, and whether its
		# panel shows it (_open_handed; tools/web/open_file_flow.mjs).
		"handed": _handed_state(),
		# And the last picture laid in LEGO Art, for art_flow.mjs.
		"art": _art_said,
		# Sections suggested, broken out and evaluated, for sections_flow.mjs.
		"sections": _sections_on_page(to_window, per_css),
		# The cut-away and x-ray (SeeInside), for tools/web/see_inside_flow.mjs:
		# where the plane is, and how many parts are drawn see-through.
		"cut": {"on": _world.is_cut(), "axis": _shell.see_inside.axis,
			"at": _shell.see_inside.at} if _shell != null else {},
		"xray": _world.xray_ids().size(),
		# What the status bar says just now (it clears after a few seconds).
		"said": _shell.status.message.text if _shell != null else "",
		# And its facts at the right: the parts, or over a bare plate what a
		# click does with the part in hand (uxaudit9 #7).
		"counts": _counts.text if _counts != null else "",
		# The left panel's Steps list while it shows: its count beside the
		# timeline's (uxaudit9 #6; steps_flow).
		"steps_list": _steps_list_state(),
		# And what the app is busy with, if anything (Working): its words,
		# how far along, and how long it has been going.
		"working": Working.page_state(),
		# Simulate's mechanism read ahead for the model as it stands
		# (_read_simulate_ahead; tools/web/simopen_flow.mjs).
		"simulate_ahead": Later.loaded(&"SimulatePanel") and bool(Later.script(&"SimulatePanel").call(
			"is_read_ahead", _world, _store.scenery)),
	}), true)
	# And a model shared by link: the owner's panel, what the viewer is
	# showing, how far along its timeline, and whether this run can write
	# anything at all (tools/web/share_flow.mjs).
	lap = _lap(laps, "state", lap)
	JavaScriptBridge.eval("window.brickworksShare = %s" % JSON.stringify({
		"viewing": _viewing,
		"copying": _copying,
		# This week's quick build the copy is of, and what the studio says of it.
		"prompt": _store.prompt_now(),
		# Said by the week's bar where it shows, else by the strip's line.
		"prompt_line": str(_first_acts.page_state()["words"]) if _week_bar_shown()
			else (_prompt_notice.words() if _prompt_notice != null else ""),
		"read_only": _store.read_only,
		"keeps": _store.keeps,
		"panel": _share_panel_made.page_state() if _share_panel_made != null else {},
		"view": _share_view.page_state() if _share_view != null else {},
		# What the last finger on the model was taken as (_play_touch).
		"finger": _finger_said,
		# What the last motion's button played (_play_motion), and the one a
		# link plays over and over with the frame it is at.
		"motion": _motion_last,
		"looping": _motion_loop,
		"looping_at": snappedf(_motion_at(), 0.01) if not _motion_loop.is_empty() else -1.0,
		"steps": [_steps.timeline_at().x, _steps.timeline_at().y] if _steps.is_playing_back() else [],
		"build": build_state(),
		# Comments on parts (PartPins): where each is, the dots, the menu,
		# the studio's notice and list (tools/web flows, partpins_probe).
		"pins": _part_pins.page_state() if _part_pins != null else {},
		"carried": _steps_carried,
		# What opening the link's model cost, phase by phase, in ms
		# (ModelStore.open_phases), and the viewer's own steps around it.
		"opened": _view_phases,
		"parts_open": _inventory_made != null and _inventory_made.is_showing(),
		"title": _store.title,
		# Open in Brickworks: the link it came from, the copy made of it, and
		# its first acts while they are offered
		# (tools/web/firstminute_flow.mjs).
		"copied": {"from": _store.remixed_from, "made": _copy_made, "asked_open": _asked_open},
		"acts": _first_acts.page_state() if _first_acts != null else {},
	}), true)
	_lap(laps, "share", lap)
	_told_laps = laps
	# And who is signed in, and whether the sign-in screen is up, so a
	# browser test can wait for the way in rather than guess it.
	if _account != null:
		JavaScriptBridge.eval("window.brickworksAccount = %s" % JSON.stringify({
			"state": ["checking", "signed_out", "signed_in", "unreachable",
				"not_needed"][_account.state],
			"email": _account.email,
			"offline": _account.offline,
			# Let in from what this browser kept, the renewal still out.
			"renewing": _account.renewing,
			"gated": _gated(),
			# What the door is up for (Account.ask, trystudio), "" while it is
			# not: the studio is anybody's, and a sign-in screen up means an
			# act asked for the account.
			"asked": _account.asked_for,
			# What the door says while it is up: its title and the line
			# under it ("Sign in to join Ann’s build of “…”", invitepage).
			"door": _gate.said() if _gate != null and _gate.visible else {},
			# The age question (supabase/trust.sql): whether it is asked,
			# and the answer as the deployment keeps it.
			"age_ask": _account.age_ask,
			"over_13": _account.over_13,
			# Told accounts are for 13 and over (Account.refused), and the
			# account deleted for it just now.
			"refused": _account.refused,
			"refused_now": _account.refused_now,
			# The beta's early features this account has (Account.early_on).
			"early": _account.early,
		}), true)
	# And where Claude stands: listening here, which of its apps are
	# connected to the account, and the panel's line about it — what a
	# person reads, which a test cannot read off the canvas.
	if _connector_made != null:
		var clients: Array = []
		for one: Variant in _connector_made.connections:
			clients.append(str((one as Dictionary).get("client", "")))
		JavaScriptBridge.eval("window.brickworksClaude = %s" % JSON.stringify({
			"on": _connector_made.is_on(),
			"connected": clients,
			"status": _chat_made.connector_status(),
			# This tab as Claude knows it, the chats working in it, and what
			# the toolbar and Account say of them (ClaudeTabView).
			"tab": _connector_made.tab(),
			"chats": _connector_made.working(),
			"badge": _bar.claude_tab_words() if _bar != null else "",
			"account_says": _account_panel.tab_words() if _account_panel != null else "",
			"first_message": _connector_made.first_message(),
			"opened": _connector_made.last_opened,
		}), true)
	_told_page_us = Time.get_ticks_usec() - telling
	_told_page_most_us = maxi(_told_page_most_us, _told_page_us)


## What a key or a click changes that a check reads straight after it: the
## tool, the selection, the sub-assembly being edited and what is in hand.
## Asked every frame, so only what is cheap; not the count of parts, which
## changes every frame a big model is opening.
func _page_moment() -> Array:
	return [_verbs.mode if _verbs != null else "", _builder.selection.size(),
		_shell.assemblies.entered if _shell != null else "", _builder.held_part]


## The phone's layout (PhoneShell), for building: a shared model's viewer
## has its own, made for a finger already.
func _phone_wanted() -> bool:
	return Phone.on() and _viewing.is_empty()


## The controls over the model: &"full" or &"simple".
func controls_layer() -> StringName:
	return _layer


## The commands whose keys Simple keeps: the registry's Simple flag
## (Commands.SIMPLE, simpleshell), the one list its controls run too. The
## file's, undo and redo, the selected part's own (Delete, copy, paste,
## Duplicate), the part in hand's turn, Fit, and the app's, and finding a
## part ("/", Commands.SIMPLE_KEYS) or a colour (Shift+C), which open
## Simple's own sheets of every part and every colour (simplemore). The rest
## open or change Full's panels hidden behind Simple, or act where nobody can
## see: Shift+C opened the parts column, "/" put the keys in its hidden
## search (simplereview F2).
const SIMPLE_KEEPS: Array[String] = Commands.SIMPLE


## Whether Simple keeps the key of [param command] (a command, or a key of
## Keymap's that is none).
static func _simple_has(command: String) -> bool:
	return command in Commands.SIMPLE or command in Commands.SIMPLE_KEYS


## Whether Simple keeps [param key] ([param command] its command, or none):
## a command it keeps, or the view's keys and Escape, and undo by Ctrl+Z.
func _simple_keeps(key: InputEventKey, command: String) -> bool:
	if not command.is_empty():
		return _simple_has(command)
	if key.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_ESCAPE] or _zoom_key(key) != 0:
		return true
	return key.keycode in [KEY_Z, KEY_Y] and (key.ctrl_pressed or key.meta_pressed)


## The controls over the model swapped while the model is open (Simple's
## plan, bench/results/simplemode-2026-11-24/PLAN.md): &"simple" puts
## Simple's layer (SimpleLayer) in place of the studio's own, the phone's
## or the desktop's, and &"full" brings those back. The model, its undo,
## what is in hand (a part, a figure, a lift), a drag under way and the save
## are the same objects either side, so nothing is converted and nothing can
## be lost by it. What Simple acts on and where it places are its own: Full's
## selection, the sub-assembly it is editing inside, its snap, turn and tool
## are set aside going in and put back coming out (SimpleLayer.entered and
## left; simplereview3 T1, T4: each carried in put Simple's bricks where
## Simple says they do not go). The words being typed in a field
## are its own first, as a field left is. The timeline is put away going in,
## the whole model shown, as Simple shows it, and comes back on the step it
## was on. Remembered on the device (ShellPrefs "controls"). Not in a
## shared model's viewer, whose controls are its own. False when it is not.
func use_controls(layer: StringName) -> bool:
	if layer != &"full" and layer != &"simple":
		return false
	if not _viewing.is_empty() or _bar == null:
		return false
	ShellPrefs.put("controls", String(layer))
	if layer == _layer:
		return true
	# A field put away lets go of the keyboard by itself as it is hidden
	# (Viewport._gui_hide_control), its words its own first. One still on
	# screen keeps it: let go of here, the next keys went to the studio and
	# Delete deleted the selected part (simplereview F1).
	var column: Control = _bar.get_parent()
	if layer == &"simple":
		if _simple == null:
			_simple = Later.make(&"SimpleLayer")
			_simple.app = self
			$HUD.add_child(_simple)
		# Over the studio's own controls and under every panel and dialog
		# made since, the sign-in screen last.
		var under: int = column.get_index()
		if _phone != null:
			under = maxi(under, _phone.get_index())
		$HUD.move_child(_simple, under + 1 if _simple.get_index() > under else under)
		# The header stays, as it is in every mode (AppHeader): everything
		# else in the studio's column is put away, each as it was. Under the
		# studio's frame on a desktop, the same frame (studio2): the tool bar
		# Simple's few tools, the left panel Simple's tray, no inspector.
		var put_away: Dictionary = {}
		if _frame != null and _phone == null:
			for dock: Control in [_props_dock, _chat_dock, _tool_column]:
				if dock != null:
					put_away[dock] = dock.visible
					dock.visible = false
			_frame.call("set_simple", true)
		else:
			for child: Node in column.get_children():
				if child != _bar and child is Control:
					put_away[child] = (child as Control).visible
					(child as Control).visible = false
		# A set's version keeps its steps up, on the step they are on, its
		# bar moved over to Simple (_steps_in_simple).
		var steps_left: Dictionary = {} if _follows_steps() else _timeline_left()
		_simple_left = {"steps": steps_left, "notices_at": _notices.get_index(), "put_away": put_away}
		# The strip goes over Simple's model while a note in it shows, now or
		# once one does (_show_notices); with none it stays put away with the
		# column. Moving it took 3-8 ms each way, every note in it leaving the
		# tree and coming back, and the switch is a frame's work.
		if _a_notice_shown() and _frame == null:
			_notices.reparent(_simple.get("notices_slot"), false)
		if _phone != null:
			_phone.call("set_simple", true)
		else:
			_bar.set_simple(true)
		_simple.visible = true
		_layer = layer
		_properties_put_away(true)
		_simple_gen = _world.generation()
		_simple.call("entered")
		_simple_over_example()
		_steps_in_simple()
	else:
		_layer = layer
		var aim_in_simple: String = _view_aim()
		_simple.call("left")
		_frame_after_simple(aim_in_simple)
		_simple.visible = false
		var middle: Control = _over_model.get_parent()
		if _notices.get_parent() != middle:
			_notices.reparent(middle, false)
			middle.move_child(_notices, int(_simple_left.get("notices_at", 0)))
		var put_away: Dictionary = _simple_left.get("put_away", {})
		for child: Control in put_away:
			if is_instance_valid(child):
				child.visible = bool(put_away[child])
		_properties_put_away(false)
		if _frame != null and _phone == null:
			_frame.call("set_simple", false)
		if _phone != null:
			_phone.call("set_simple", false)
		else:
			_bar.set_simple(false)
		# A set's version's bar, up or put away, back in Full's column.
		_steps_out_of_simple()
		var steps: Dictionary = _simple_left.get("steps", {})
		_simple_left = {}
		if not steps.is_empty():
			_timeline_back(steps)
	_show_notices()
	# Simple's panel folds as Full's; it has no right column, nor its rail.
	_show_rails()
	_hover_again()
	# View, Weak joints as the layer has it: off in Simple out of the box.
	_tint_weak(weighed_if_current())
	# Share open across the change: its controls are the new layer's.
	if _share_panel_made != null:
		_share_panel_made.call("follow_layer")
	return true


## Where the view is headed (CadCamera's targets): what leaving Simple may
## put back.
func _view_aim() -> String:
	return str([_camera.get("_target_yaw"), _camera.get("_target_pitch"), _camera.get("_target_distance"),
		_camera.get("_target_focus"), _camera.get("_target_frame")])


## Full's view after Simple, where Simple put back a view of another model.
## Simple keeps the view Full had on the way in and puts it back on the way
## out when its own was not moved (SimpleLayer.left). A model opened in
## Simple meanwhile is another one: the view put back was Full's of the model
## before, the example car's, close enough on 346-2 that one window filled a
## phone's view and its steps stayed there (APP_UX12, rough edge 13). That
## model is framed whole here instead, as an open in Full frames it. A view
## turned in Simple is the person's, and stays.
func _frame_after_simple(aim_in_simple: String) -> void:
	if _world.generation() == _simple_gen or _view_aim() == aim_in_simple:
		return
	_camera.frame(_built_bounds())


## Simple chosen over the example car of a first visit, untouched: the car
## is the app's demo and nobody's model, so Simple starts on its own empty
## plate, as Start in Simple does on a phone. At 1280 a newcomer who picked
## Simple in the header got the car on its wide grey plate, a click on the
## plate put nothing down (off Simple's world), and Simple has no New
## (appwalk2, 2026-11-28, before2/1280/1_08_walls_put.png). A model of the
## person's, or the car once anybody has touched it, stays, and nothing is
## asked: a plain switch of controls never offers to throw anything away.
func _simple_over_example() -> void:
	if not car_untouched():
		return
	_bar.ask_for_new()


## Whether the model on the baseplate is the example car a first visit is
## shown, untouched: the one rule, read here by everything that treats the
## car as nobody's. The app opened it itself and nothing has replaced it
## ([member _sample_untouched]); it is the car as it ships, by what Save
## would write of it (ModelStore.as_shipped: the car's file byte for byte,
## so no part, step, cut, light, view, program or name changed by anyone,
## and nothing to undo or redo, nothing in hand); and no shared model is
## being looked at. Never by counting what happened to it: a guest's parts
## left nothing to undo, and a part lifted and put back marked a change
## that changed nothing (carreview, carrev2). Its readers: Simple's own plate
## over it, Start in Simple offered over it alone, the autosave never
## writing it, a design or a copy taking its place, the account's newest
## model opened in its place, Claude's tab holding no work, Build your first
## model's room. Each reader asked its own half of this, so a view kept, a
## name typed or an undone paint was the car to some and the person's to
## others (simplesave F2-F4, 2026-11-28).
func car_untouched() -> bool:
	return _sample_untouched and _viewing.is_empty() and _store.as_shipped()


## How far a part put down reaches below the floor, [param ldu], in the
## builder's own measures: plates (8 LDU) under a brick's height, bricks (24)
## from there, rounded. The line said as it goes down (appwalk3 F3: "it
## reaches 110 LDU below the floor" said nothing to a first-timer).
func below_words(ldu: float) -> String:
	if ldu < 12.0:
		return tr("it reaches about a plate below the floor; the model stays where it stands")
	if ldu < 20.0:
		return tr("it reaches about %d plates below the floor; the model stays where it stands") \
			% maxi(2, roundi(ldu / 8.0))
	var bricks: int = roundi(ldu / 24.0)
	if bricks <= 1:
		return tr("it reaches about a brick below the floor; the model stays where it stands")
	return tr("it reaches about %d bricks below the floor; the model stays where it stands") % bricks


## Both properties panels, down the right and under the bin, put away with
## the studio while Simple is shown (Inspector.put_away): the selection Simple
## sets aside going in and puts back coming out is then no work for them.
func _properties_put_away(away: bool) -> void:
	for panel: Variant in [_shell.inspector if _shell != null else null, _bin_props]:
		if panel != null:
			(panel as Inspector).put_away = away


## Simple wanted from the start: this device was left in it (the header's
## Simple | Full), or the address (?controls=simple in a browser) or the
## command line (--controls=simple) asks for it, which is remembered.
## Nobody lands in Simple unasked: Full until somebody picks it.
func _controls_wanted() -> StringName:
	var asked: String = _argument("--controls")
	if OS.has_feature("web"):
		var said: Variant = JavaScriptBridge.eval(
			"new URLSearchParams(location.search).get('controls') || ''", true)
		asked = str(said) if said != null else ""
	if asked == "simple" or asked == "full":
		ShellPrefs.put("controls", asked)
	return &"simple" if str(ShellPrefs.value("controls")) == "simple" else &"full"


## The timeline put away for Simple, the whole model shown: where it was,
## to open it there again ({} when it was not open). Being worked out, it is
## opened again from the start of its work.
func _timeline_left() -> Dictionary:
	if _steps == null:
		return {}
	if _steps.is_starting():
		_steps.cancel_start()
		return {"mode": _steps.mode(), "number": -1, "inside": 0, "shown": -1, "from": _world.next_id()}
	if not _steps.is_playing_back():
		return {}
	var at: Instructions.Step = _steps.current_step()
	# "place": the step a part put down in Simple goes in (_place_step);
	# "from": the first number a part made in Simple has.
	var left: Dictionary = {"mode": _steps.mode(), "number": at.number if at != null else -1,
		"inside": at.callout_step if at != null else 0, "shown": _steps.shown(),
		"place": _steps.place_where(), "from": _world.next_id()}
	_steps.stop()
	return left


## Whether the model open is a set's version: steps its author made, and
## someone else's (its credit, as StepsBar's follower bar reads it). Simple
## keeps its step bar up for one (_steps_in_simple).
func _follows_steps() -> bool:
	return _store != null and not _store.credit.is_empty() and _world.brick_count() > 0 \
		and AuthorSteps.any(_world, _store.scenery)


## Where the step bar stands in Full, for it to go back to from Simple.
var _steps_home: Control = null
var _steps_home_at: int = -1


## A set's version in Simple: the step bar Full shows, its five on a phone
## and its line on a tablet or a desktop, under Simple's header, at step 1
## or at the step it was left at, with nothing asked and no menu to find.
## At the whole model, it opened at "Step 11 of 11", Next doing nothing
## (APP_UX13 #1).
## A set fan opened one in Simple and saw no steps: following them took
## Full, then More, then the timeline (appwalk3 F7). Any other model, or none,
## its bar put away and back where Full has it.
func _steps_in_simple() -> void:
	if _layer != &"simple" or _simple == null or _steps == null:
		return
	var slot: Control = _simple.get("steps_slot")
	if not _follows_steps():
		if _steps.get_parent() == slot:
			_steps.stop()
			_steps_out_of_simple()
		return
	if _steps.get_parent() != slot:
		_steps_home = _steps.get_parent()
		_steps_home_at = _steps.get_index()
		_steps.reparent(slot, false)
	if _steps.is_playing_back() or _steps.is_starting():
		return
	var model: int = _world.generation()
	_steps_put_off = false
	var began: bool = await _steps.start(_world, _library, _store.scenery, true)
	if _world.generation() != model:
		return
	if not began and _steps_put_off:
		# A part put down or taken off while they were worked out cancelled
		# them (_on_model_changed): worked out again for the model as it is
		# now. The bar was gone for that model until it was opened again
		# (w4rev F4).
		_steps_in_simple.call_deferred()


## Whether an edit cancelled the steps being worked out (_on_model_changed),
## for Simple's bar to work them out again (_steps_in_simple).
var _steps_put_off: bool = false


## The step bar of a model gone, as another is opened in its place, begun
## or laid out by a design (BrickWorld.cleared): put away in Simple and Full
## alike, its working out stopped, and the step Simple's parts went in
## forgotten. Opening set Y over set X's bar kept X's, and a part put in Y
## went into X's step 4 of Y's 2 (w4rev F3); Simple puts Y's up once its
## credit is known (_steps_in_simple).
func _steps_gone() -> void:
	_simple_left.erase("steps")
	if _steps == null:
		return
	if _steps.is_starting():
		_steps.cancel_start()
	if _steps.is_playing_back():
		_steps.stop()


## The step bar back where Full has it, up or put away as it is.
func _steps_out_of_simple() -> void:
	if _steps_home == null or not is_instance_valid(_steps_home) or _steps.get_parent() == _steps_home:
		return
	_steps.reparent(_steps_home, false)
	_steps_home.move_child(_steps, mini(_steps_home_at, _steps_home.get_child_count() - 1))


## The step a part put down by hand goes in (Builder.place_step): the one
## the timeline shows, in the author's steps; while Simple is up, the one
## Full's timeline was left on (_timeline_left), as Full's own put would
## have gone in it. A brick put in Simple went after the last step, and
## Full came back on its step with the brick ahead of it, out of sight
## (simplereview4 F1).
func _place_step(path: String) -> int:
	# A set's version's steps up in Simple (_steps_in_simple): the step its
	# bar shows, as in Full.
	if _layer == &"simple" and _steps.is_playing_back():
		return _steps.place_step(path)
	if _layer == &"simple":
		var left: Dictionary = _simple_left.get("steps", {})
		return StepsBar.step_for(left.get("place", []), _world, path)
	return _steps.place_step(path)


## The timeline open again on the step [param left] says (_timeline_left),
## whatever was put down or taken off in Simple meanwhile; a part made in
## Simple that step does not show (one in another model's steps, an order
## worked out afresh) brought on to, as Full's own put is (_show_put_unseen).
func _timeline_back(left: Dictionary) -> void:
	if _world.brick_count() == 0 or _steps.is_playing_back() or _steps.is_starting():
		return
	if not await _steps.start(_world, _library, _store.scenery, true):
		return
	# Back in Simple before the steps were worked out: put away again.
	if _layer == &"simple":
		var again: Dictionary = _timeline_left()
		if left.has("from"):
			again["from"] = left["from"]
		_simple_left["steps"] = again
		return
	_steps.show_step(int(left["number"]), int(left["inside"]), int(left["shown"]))
	var from: int = int(left.get("from", 0))
	if from <= 0:
		return
	var made := PackedInt64Array()
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.id >= from and not _store.scenery.has(brick.id):
			made.append(brick.id)
	# Worked out afresh just now (start): stepped to, not planned again.
	var last: Instructions.Step = _last_step_of(made) if not made.is_empty() else null
	if last != null:
		_steps.show_step(last.number, last.callout_step if last.callout > 0 else 0)


## The colours of the first few parts selected, for the page.
func _selected_colours() -> Array:
	var out: Array = []
	for id: Variant in _builder.selection.keys().slice(0, 12):
		var brick: BrickWorld.Brick = _world.get_brick(int(id))
		out.append(brick.color_code if brick != null else -1)
	return out


## Every control the page may press, by the name a browser check knows it by.
func _page_controls() -> Dictionary:
	var named: Dictionary = _chat_made.controls_by_name() if _chat_made != null else {}
	if _bar != null:
		named.merge(_bar.controls_by_name())
	# The bell's list while it is open: each notice's action (menus2).
	named.merge(Notices.controls_by_name())
	# A phone's sheet of the open models while it is up (open_tab_sheet).
	if _tab_sheet != null and is_instance_valid(_tab_sheet):
		named.merge(_tab_sheet.call("controls_by_name"))
	if _figures_made != null and _figures_made.visible:
		named.merge(_figures.controls_by_name())
	if _render_made != null and _render_made.visible:
		named.merge(_render.controls_by_name())
	if _pose_made != null:
		named.merge(_pose.controls_by_name())
	if _simulate_made != null:
		named.merge(_simulate.controls_by_name())
	if _hidden_colours_made != null:
		named.merge(_hidden_colours.controls_by_name())
	# The studio's first screen (StudioStart): its choices while it is up.
	if _studio_start != null:
		named.merge(_studio_start.call("controls_by_name"))
	# A first visit's welcome: its doors while it is up.
	if _welcome_shown != null:
		named.merge(_welcome_shown.call("controls_by_name"))
	# The first part's card, after it: its ×.
	if _first_part != null:
		named.merge(_first_part.call("controls_by_name"))
	if _bin != null:
		named.merge(_bin.controls_by_name())
	# The parts' search a person sees, over the bin's names where the studio's
	# frame holds the browser: the bin's are out of sight, and a hidden control
	# is not told (_page_places), so "part search" was not there at all.
	if _parts_dock != null and parts_finder() == _parts_dock:
		named.merge(_parts_dock.controls_by_name(), true)
	if _first_acts != null:
		named.merge(_first_acts.controls_by_name())
	if _elements_made != null:
		named.merge(_elements.controls_by_name())
	if _studio_made != null:
		named.merge(_studio.controls_by_name())
	if _account_panel != null:
		named.merge(_account_panel.controls_by_name())
	if _shell != null:
		named.merge(_shell.controls_by_name())
	if _bin_props != null:
		named.merge(_bin_props.controls_by_name())
	if _seat_offer != null:
		named.merge(_seat_offer.controls_by_name())
	if _reload_offer != null:
		named.merge(_reload_offer.controls_by_name())
	if _update_offer != null:
		named.merge(_update_offer.controls_by_name())
	if _update_notice != null:
		named.merge(_update_notice.controls_by_name())
	if _update_dialog != null:
		named.merge(_update_dialog.controls_by_name())
	if _storage_offer != null:
		named.merge(_storage_offer.controls_by_name())
	if _saved_models_made != null:
		named.merge(_saved_models.controls_by_name())
	if _open_dialog != null:
		named.merge(_open_dialog.call("controls_by_name"))
	if _full_offer != null:
		named.merge(_full_offer.controls_by_name())
	if _restore_notice != null:
		named.merge(_restore_notice.controls_by_name())
	if _error_notice != null:
		named.merge(_error_notice.controls_by_name())
	if _graphics_notice != null:
		named.merge(_graphics_notice.controls_by_name())
	if _prompt_notice != null:
		named.merge(_prompt_notice.controls_by_name())
	if _challenge_line != null:
		named.merge(_challenge_line.call("controls_by_name"))
	if _brickify_made != null:
		named.merge(_brickify.controls_by_name())
	if _shell != null:
		named.merge(_shell.status.working.controls_by_name())
	# The studio's frame over the old toolbar's names (studioshell).
	if _frame != null:
		named.merge(_frame.controls_by_name(), true)
	if _selection_card != null:
		named.merge(_selection_card.controls_by_name(), true)
	if _split != null:
		named.merge(_split.controls_by_name())
	if _phone != null:
		# Over the bar's: its mark is hidden, and the phone's is the app's menu.
		named.merge(_phone.controls_by_name(), true)
	if _simple != null:
		named.merge(_simple.call("controls_by_name"))
	if _mosaic_made != null and _mosaic_made.visible:
		named.merge(_mosaic.controls_by_name())
	if _controls_made != null:
		named.merge(_controls.controls_by_name())
	if _offer != null and _offer.visible:
		named["offer_show"] = _offer_show
		named["offer_close"] = _offer_close
	if _chips_count != null and _chips_count.is_visible_in_tree():
		named["notices_count"] = _chips_count
	# Sharing: the owner's panel, the viewer's bar, and the two things the
	# viewer opens — the timeline and the parts list.
	if _share_panel_made != null:
		named.merge(_share_panel.controls_by_name())
	if _together_dialog != null:
		named.merge(_together_dialog.controls_by_name())
	if _pins_panel != null:
		named.merge(_pins_panel.controls_by_name())
	if _pins_view != null:
		named.merge(_pins_view.controls_by_name())
	if _part_pins != null:
		named.merge(_part_pins.controls_by_name())
	if _together_made != null and _together_made.stop_button() != null:
		named["together_stop_following"] = _together_made.stop_button()
	if _share_view != null:
		named.merge(_share_view.controls_by_name())
	if _build_mode != null:
		named.merge(_build_mode.controls_by_name())
	if _inventory_made != null:
		named.merge(_inventory.controls_by_name())
	if _steps != null:
		named.merge(_steps.controls_by_name())
	if _page_editor_made != null:
		named.merge(_page_editor.controls_by_name())
	if _booklet_page != null and not (_page_editor_made != null and _page_editor_made.visible):
		named.merge(_booklet_page.call("controls_by_name"))
	if _flex != null:
		named.merge(_flex.controls_by_name())
	if _house != null:
		named.merge(_house.controls_by_name())
	# And the model's own part of the window, the column the box select
	# is laid over (the box itself is hidden until one is drawn): a
	# browser test aiming at the model found a panel there at a device
	# ratio of two, where the panels take more of the page.
	if _marquee != null:
		named["view"] = _marquee.get_parent()
	# And a tooltip that is up, by its panel, which fills its little window.
	# It is the interface's, though it stands over the view: a tile's in the
	# bin reached 125 px over the view's edge, and the browser check of the
	# wheel read the list scrolling another tile's under the pointer as the
	# view moving (tools/web/cursor_check.mjs, rel-m255).
	for sub: Window in get_window().get_embedded_subwindows():
		if sub.visible and Tooltips.is_tooltip(sub) and sub.get_child(0, true) is Control:
			named["tooltip"] = sub.get_child(0, true)
	# The view cube's arrows and buttons, and below its visible faces.
	if _gizmo != null:
		named.merge(_gizmo.controls_by_name())
	# The ring while it is drawn: a finger held on a part opens it.
	if radial_up():
		named.merge(_radial.call("controls_by_name"), true)
	# And the two rails, which on a phone are the only way to either panel:
	# the toolbar once ran wider than a phone and took the assistant's off
	# the page.
	if _bin_dock != null:
		named["parts_rail"] = _bin_dock.rail()
		named["assistant_rail"] = _chat_dock.rail()
		# The model tree and the properties: down the right, or on a phone
		# in the parts bin's drawer.
		named["properties_rail"] = (_props_dock if _props_dock != null else _bin_dock).rail()
	# The frame's rails (FoldRail), each icon by the name a check presses it
	# by ("rail_right_together"): a session's tab folded where the columns
	# take turns is reached by its icon there, as a person reaches it.
	for rail: Control in [_left_rail, _right_rail]:
		if rail != null and rail.is_visible_in_tree():
			named.merge(rail.call("controls_by_name"))
	# The way in. While the sign-in screen is up nothing else can be
	# pressed, so nothing else is said to be there.
	if _gate != null and _gate.visible:
		named = _gate.controls_by_name()
	elif _make_gate != null and _make_gate.visible:
		named = _make_gate.controls_by_name()
	elif _comment_gate != null and _comment_gate.visible:
		named = _comment_gate.controls_by_name()
	return named


## Where the page sees each of [param named]'s controls, by name, in its own
## pixels: told only once a control is where it was at the last telling.
##
## A control shown this frame has not been laid out yet: its containers sort
## their children at the end of the frame. The warning that the browser may
## clear the models is offered in the same frame the page is told, every
## second (_watch_other_tabs), so its Download my models was told at its
## place before layout, 440 px from where it is drawn, for half a second; a
## check that pressed it there pressed nothing (keep_flow, 2026-10-14).
func _page_places(named: Dictionary, to_window: Transform2D, per_css: float) -> Dictionary:
	var seen: Dictionary = {}
	var where: Dictionary = {}
	var withheld: bool = false
	for name: String in named:
		var control: Control = named[name]
		if control == null or not control.is_visible_in_tree():
			continue
		# A dialog's button is placed in the dialog, which is placed in the
		# window (New's question: tools/web/progress_check.mjs).
		var rect: Rect2 = drawn_rect(control)
		var holder: Viewport = control.get_viewport()
		if holder is Window and holder != get_window():
			rect.position += Vector2((holder as Window).position)
		var shown: Rect2 = to_window * rect
		var centre: Vector2 = shown.get_center() / per_css
		# And how big, for a check that reads what is inside it by its look
		# (the palette: tools/web/cad_task_flow.mjs).
		var at: Dictionary = {"x": roundi(centre.x), "y": roundi(centre.y),
			"w": roundi(shown.size.x / per_css), "h": roundi(shown.size.y / per_css)}
		# Cut off by a list it is in, scrolled past it: on a phone held
		# sideways at 130% Settings' Interface size stood under the list's
		# foot, behind Done, inside the window, and a tap meant for it
		# pressed Done (app_a11y, uifix). Said, so a check scrolls to it,
		# with the part of the list that shows, where a wheel turned scrolls
		# it: the Share form's List it in the gallery lay wholly under the
		# form's foot, and every place a check could guess beside it was the
		# foot, a field or the view (nightreds, 2026-11-24).
		var cut_by: Control = _cut_off(control)
		if cut_by != null:
			at["clipped"] = true
			# Where it is drawn, as the control is: a phone's sheet is on a
			# layer scaled by the point, and its rect alone put Settings'
			# Look list 50 points above it at 150% on a phone on its side,
			# over the Back row, so a finger dragged there and the list
			# never moved to show Interface size (app_a11y, rel-m408).
			var list: Rect2 = to_window * drawn_rect(cut_by)
			at["list"] = {"x": roundi(list.get_center().x / per_css), "y": roundi(list.get_center().y / per_css),
				"w": roundi(list.size.x / per_css), "h": roundi(list.size.y / per_css)}
		seen[name] = at
		if _told_places.get(name, {}) == at:
			where[name] = at
		else:
			withheld = true
	_told_places = seen
	_places_unsettled = withheld
	if not withheld:
		_places_settling = 0
	return where


## Where each control was at the last telling (_page_places).
var _told_places: Dictionary = {}
## Whether the last telling left a control out for having moved or come
## since the one before, and how many tellings since have been owed for it
## (_tell_page): at most PLACES_SETTLING, so a control that never stands
## still (a bar filling) costs a resting phone no telling more than that.
var _places_unsettled: bool = false
var _places_settling: int = 0
const PLACES_SETTLING := 3


## Where [param control] is drawn in its window: its global rect, through
## the transform of the layer it is on. A question drawn by the point on a
## phone's browser (BwTheme.surface_scale) is on a layer scaled 1.9 times,
## and its rect alone put Save as's Save 183 units above where it was drawn,
## so a flow's tap pressed nothing (dialogs_flow at 390, questions).
## Only theirs: the HUD's layer is placed in the window by the transform a
## caller already applies (to_window), and read twice it put the phone's
## Menu past the screen's edge (dialogs_flow at 390, questions).
static func drawn_rect(control: Control) -> Rect2:
	var rect: Rect2 = control.get_global_rect()
	return floating_transform(control) * rect


## The scale a floating surface (BwDialog, BwToast) draws [param control]
## at, as a transform: identity for everything else.
static func floating_transform(control: Control) -> Transform2D:
	var layer: CanvasLayer = control.get_canvas_layer_node()
	if layer is BwDialog or layer is BwToast:
		return layer.transform
	return Transform2D.IDENTITY


## What [param control] is in that clips what it holds (a list that
## scrolls, a drawer) and shows less than all of it, or null. By more than
## two units: a list scrolls by whole units, and one 455.7 tall scrolled to
## its end left its last row 1.1 under its foot (the assistant's at 150%).
static func _cut_off(control: Control) -> Control:
	var rect: Rect2 = control.get_global_rect()
	var up: Control = control.get_parent() as Control
	while up != null:
		if up.clip_contents and not up.get_global_rect().grow(2.0).encloses(rect):
			return up
		up = up.get_parent() as Control
	return null


## The model's parts by number, each once, the first 300: worked out again
## only when the model has changed.
func _part_ids_now() -> Array:
	if _world.revision != _part_ids_at:
		_part_ids_at = _world.revision
		var seen: Dictionary = {}
		for item: Variant in _world.bricks():
			var brick: BrickWorld.Brick = item
			if not _store.scenery.has(brick.id):
				seen[brick.part_id] = true
				if seen.size() >= 300:
					break
		_part_ids = seen.keys()
	return _part_ids


var _part_ids: Array = []
var _part_ids_at: int = -1


## The flexible parts' skins on the baseplate (CustomParts.begin_skins), by
## part number, once each.
func _skins_now() -> Array:
	if _world.revision != _skins_at:
		_skins_at = _world.revision
		# The few made parts first: a model with no skin walks no bricks.
		var made: Dictionary = {}
		for id: String in _library.custom:
			if (_library.parts[id] as PartLibrary.PartInfo).category == CustomParts.SKIN_CATEGORY:
				made[id] = true
		var seen: Dictionary = {}
		if not made.is_empty():
			for item: Variant in _world.bricks():
				if made.has((item as BrickWorld.Brick).part_id):
					seen[(item as BrickWorld.Brick).part_id] = true
		_skins = seen.keys()
	return _skins


var _skins: Array = []
var _skins_at: int = -1


## Every word the window shows a person: each control's text, its
## placeholder and its tooltip, for every control on screen, and every row
## of every menu and of the menu on a part, open or not, with its tooltip.
## Read by tools/web/noai_flow.mjs through the page, to search for AI.
func words_shown() -> PackedStringArray:
	var out := PackedStringArray()
	_words_in(get_tree().root, out)
	if _shell != null:
		for menu: Array in Shell.MENUS:
			var button: MenuButton = _shell.menu(str(menu[0]))
			if button != null:
				_rows_in(button.get_popup(), out)
		_rows_in(_shell.context, out)
	if _bar != null and _bar.mark != null:
		_rows_in(_bar.mark.get_popup(), out)
	return out


func _words_in(node: Node, out: PackedStringArray) -> void:
	if node is Control:
		if not (node as Control).is_visible_in_tree():
			return
		for property: String in ["text", "placeholder_text", "tooltip_text"]:
			var value: Variant = node.get(property)
			if typeof(value) == TYPE_STRING and not str(value).is_empty():
				out.append(str(value))
	elif node is Window and not (node as Window).visible:
		return
	elif node is FileDialog:
		out.append((node as FileDialog).dialog_text)
	for child: Node in node.get_children():
		_words_in(child, out)


## A menu's rows as it shows them, a line as "-", while it is open.
func _open_rows(popup: PopupMenu) -> Array:
	var out: Array = []
	if popup.visible:
		for index: int in popup.item_count:
			out.append("-" if popup.is_item_separator(index) else popup.get_item_text(index))
	return out


func _rows_in(popup: PopupMenu, out: PackedStringArray) -> void:
	if popup == null:
		return
	for index: int in popup.item_count:
		out.append(popup.get_item_text(index))
		if not popup.get_item_tooltip(index).is_empty():
			out.append(popup.get_item_tooltip(index))
	for child: Node in popup.get_children():
		if child is PopupMenu:
			_rows_in(child, out)


## The model's part of the window and every panel's, in CSS pixels, and
## the points over the model a click would not reach it at.
## tools/web/fit_check.mjs samples the model's rectangle by this and fails
## on anything over it but the view cube.
func _layout_for_page(to_window: Transform2D, per_css: float) -> Dictionary:
	var css := func(rect: Rect2) -> Array:
		var on_page: Rect2 = to_window * rect
		return [roundi(on_page.position.x / per_css), roundi(on_page.position.y / per_css),
			roundi(on_page.size.x / per_css), roundi(on_page.size.y / per_css)]
	var cover: Dictionary = model_cover()
	var covered: Array = []
	for one: Dictionary in cover["covered"]:
		var at: Vector2 = to_window * (one["at"] as Vector2) / per_css
		covered.append({"x": roundi(at.x), "y": roundi(at.y), "by": one["by"]})
	var panels: Dictionary = {}
	var named: Dictionary = _panels_by_name()
	for name: String in named:
		var panel: Control = named[name]
		if panel != null and panel.is_visible_in_tree():
			panels[name] = css.call(floating_transform(panel) * panel.get_global_rect())
	# How far right a tool panel's own controls reach while it is open: past
	# the window's edge is a control cut off. Simulate's ran off a 1024
	# window's right column (uxaudit10 #7; tools/web/fit_check.mjs).
	var reach: Dictionary = {}
	if _simulate_made != null and _simulate_made.is_visible_in_tree():
		var furthest: float = 0.0
		var walk: Array[Node] = [_simulate_made]
		while not walk.is_empty():
			var node: Node = walk.pop_back()
			var control := node as Control
			if control == null or not control.is_visible_in_tree():
				continue
			furthest = maxf(furthest, (floating_transform(control) * control.get_global_rect()).end.x)
			walk.append_array(node.get_children())
		reach["simulate"] = roundi((to_window * Vector2(furthest, 0.0)).x / per_css)
	# Where the middle of the model is drawn, and parts a click should
	# find: tools/web/centre_check.mjs checks the first is the middle of
	# the view and clicks the others.
	var point := func(at: Vector2) -> Dictionary:
		var on_page: Vector2 = to_window * at / per_css
		return {"x": snappedf(on_page.x, 0.1), "y": snappedf(on_page.y, 0.1)}
	var targets: Array = []
	for one: Dictionary in _parts_to_click():
		# And its colour: a check that paints one picks a part the colour in
		# hand would change (recipient_flow painted red on a red roof).
		var brick: BrickWorld.Brick = _world.get_brick(int(one["brick"]))
		targets.append((point.call(one["at"]) as Dictionary).merged({"brick": one["brick"],
			"part": brick.part_id, "colour": brick.color_code}))
	return {"view": css.call(cover["view"]), "samples": cover["samples"],
		"covered": covered, "panels": panels, "reach": reach, "columns": _columns,
		# The second view's picture, while View, Split shows it.
		"split": css.call(_split.picture_rect()) if _split != null and _split.is_showing() else [],
		"centre": point.call(_camera.unproject_position(_built_bounds().get_center())),
		"targets": targets,
		# Where the eye is, in the world, and how much of the model it sees:
		# under the floor or lost (phonewalk_flow.mjs's view_floor).
		"eye": [_camera.global_position.x, _camera.global_position.y, _camera.global_position.z],
		"turned": _camera.is_turned(), "parts_seen": parts_seen()}


## How many of up to [param most] of the model's parts, spread through it,
## are drawn at least in part in the model's part of the window: the
## corners of the part's box in front of the eye cover some of it. None is
## a view that has lost the model (src/dev/viewfloor_probe.gd,
## phonewalk_flow.mjs's view_floor). Zoomed in close on the car's edge a
## part's middle can be off the screen with its side filling it, so the
## middles alone said lost of a view half full of bumper.
func parts_seen(most: int = 400) -> int:
	var bricks: Array = _world.bricks().filter(func(b: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(b.id) and not b.hidden)
	var room: Rect2 = _camera.seen_rect()
	var seen: int = 0
	for n: int in range(0, bricks.size(), maxi(1, bricks.size() / most)):
		var brick: BrickWorld.Brick = bricks[n]
		var part: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		var box: AABB = (brick.transform * part.bounds) if part != null \
			else AABB(brick.transform.origin, Vector3.ZERO)
		var drawn := Rect2()
		var any: bool = false
		for corner: int in 8:
			var at: Vector3 = box.get_endpoint(corner)
			if _camera.is_position_behind(at):
				continue
			var on_screen: Vector2 = _camera.unproject_position(at)
			drawn = drawn.expand(on_screen) if any else Rect2(on_screen, Vector2.ZERO)
			any = true
		if any and (room.intersects(drawn, true) or room.has_point(drawn.position)):
			seen += 1
	return seen


## Up to five parts and a point on each a click would find them at, spread
## over the model, chosen without asking the screen: a point on a part's
## top that a straight line from the eye meets before anything else, and
## where that point is drawn. Only the clicking goes through the screen.
## For tools/web/centre_check.mjs, through the page.
func _parts_to_click(most: int = 5) -> Array:
	var bricks: Array = _world.bricks().filter(func(b: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(b.id) and not b.hidden)
	var every: int = maxi(1, bricks.size() / 200)
	var view: Rect2 = _over_model.get_global_rect().grow(-8.0)
	var forward: Vector3 = -_camera.global_transform.basis.z
	var found: Array = []
	for n: int in range(0, bricks.size(), every):
		var brick: BrickWorld.Brick = bricks[n]
		var part: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if part == null:
			continue
		var box: AABB = (brick.transform * part.bounds).abs()
		var top := Vector3(box.get_center().x, box.end.y - 4.0, box.get_center().z)
		var eye: Vector3 = top - forward * 100000.0 if _camera.is_square_on() \
			else _camera.global_position
		var hit: BrickLattice.Hit = _builder.lattice.raycast(eye, (top - eye).normalized())
		if not hit.is_valid() or hit.brick_id != brick.id \
				or absf(hit.distance - eye.distance_to(top)) > 6.0:
			continue
		var at: Vector2 = _camera.unproject_position(top)
		if view.has_point(at) and not _over_panel_at(at):
			found.append({"brick": brick.id, "at": at})
	# Spread out: the one nearest the middle, then each next the farthest
	# from those already taken.
	var middle: Vector2 = view.get_center()
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["at"] as Vector2).distance_to(middle) < (b["at"] as Vector2).distance_to(middle))
	var chosen: Array = []
	while chosen.size() < most and not found.is_empty():
		var best: int = 0
		var far: float = -1.0
		for n: int in found.size():
			if chosen.is_empty():
				break
			var nearest: float = INF
			for taken: Dictionary in chosen:
				nearest = minf(nearest, (found[n]["at"] as Vector2).distance_to(taken["at"]))
			if nearest > far:
				far = nearest
				best = n
		chosen.append(found[best])
		found.remove_at(best)
	return chosen


## Everything laid out round the model, by name.
func _panels_by_name() -> Dictionary:
	var out: Dictionary = {"parts": _bin_dock, "right_column": _props_dock if _props_dock != null
		else _chat_dock, "assistant_column": _chat_dock, "assistant": _chat_made,
		"menus": _bar, "notices": _notices, "steps": _steps, "keys": _hint, "cube": _gizmo,
		"touch_tools": _tools}
	if _shell != null:
		out.merge({"toolbar": _shell._toolbar, "status": _shell.status,
			"model_tree": _shell.outliner, "properties": _shell.inspector})
	# The frame's tool bar under the app bar (studio2): tools/web/fit_check.mjs
	# holds it, the app bar and the status line to the layout's heights.
	if _frame != null:
		out["tool_bar"] = _frame.get("tool_bar")
	# What was just said, now a toast that fades (questions) where the
	# notices strip stood: the newest up, by its face.
	var toasts: Array[BwToast] = BwToast.shown()
	if not toasts.is_empty():
		out["toast"] = toasts.back().get_node_or_null(^"%Panel") as Control
	return out


## The model's part of the window, sampled: the points of a grid over it
## that a click would not reach the model at, and what it would reach
## instead. The view cube is the one thing kept over the model, so the
## points under it are not asked about; on a phone, which has no cube, the
## round Fit in its corner (PhoneShell). Read by tools/web/fit_check.mjs
## through the page, and by probes directly.
func model_cover(across: int = 12, down: int = 8) -> Dictionary:
	var view: Control = _marquee.get_parent()
	var rect: Rect2 = view.get_global_rect()
	# The second view beside it is the model's room too (View, Split), all
	# but its header, as the cube is.
	if _split != null and _split.is_showing():
		rect.end = Vector2(_split.picture_rect().end.x, rect.end.y)
	var covered: Array = []
	var fit: Control = _phone.controls_by_name().get("phone_fit") if _phone != null else null
	# Nothing of the desktop's frame floats over the model (studio2): its
	# zones stand beside it. The phone's bar beside the selection does.
	var floating: Array[Control] = []
	# Where the interface is drawn, found once: every canvas layer, the
	# topmost first, and any control drawn straight onto the window.
	var canvases: Array[Node] = _canvases()
	for i: int in across:
		for j: int in down:
			var at: Vector2 = rect.position + Vector2((i + 0.5) / across * rect.size.x,
				(j + 0.5) / down * rect.size.y)
			if _gizmo != null and _gizmo.is_visible_in_tree() and _gizmo.get_global_rect().has_point(at):
				continue
			if _split != null and _split.header_has(at):
				continue
			if fit != null and fit.is_visible_in_tree() and fit.get_global_rect().has_point(at):
				continue
			if floating.any(func(tool: Control) -> bool: return tool.get_global_rect().has_point(at)):
				continue
			var by: String = _covering(at, canvases)
			if not by.is_empty():
				covered.append({"at": at, "by": by})
	return {"view": rect, "samples": across * down, "covered": covered}


## The canvas layers and the controls drawn straight onto the window, under
## ``node``: not inside another viewport, which finds its own.
func _canvas_roots(node: Node, into: Array[Node]) -> void:
	for child: Node in node.get_children():
		if child is Viewport:
			continue
		if child is CanvasLayer or child is Control:
			into.append(child)
		elif not child is CanvasItem:
			_canvas_roots(child, into)


static func _layer_of(node: Node) -> int:
	return (node as CanvasLayer).layer if node is CanvasLayer else 0


## What is at a point over the model instead of the model, by name, or
## nothing. Both ways a click is kept from the model are asked: the list
## the app keeps of its panels, and any control there that takes the
## mouse, so a panel added later and laid over the model is found too.
func _covering(at: Vector2, canvases: Array[Node]) -> String:
	var control: Control = _front_at(at, canvases)
	var cube: bool = control != null and _gizmo != null \
		and (control == _gizmo or _gizmo.is_ancestor_of(control))
	if control != null and not cube:
		return _name_of(control)
	if _over_panel_at(at):
		var named: Dictionary = _panels_by_name()
		for name: String in named:
			var panel: Control = named[name]
			if panel != null and panel.is_visible_in_tree() and panel.get_global_rect().has_point(at):
				return name
		return "a panel"
	return ""


## Where the interface is drawn: every canvas layer, the topmost first, and
## any control drawn straight onto the window.
func _canvases() -> Array[Node]:
	var canvases: Array[Node] = []
	_canvas_roots(get_tree().root, canvases)
	canvases.sort_custom(func(a: Node, b: Node) -> bool: return _layer_of(a) > _layer_of(b))
	return canvases


## What a press at a point of the window lands on: the topmost shown control
## there that takes the mouse, over every canvas layer ([param canvases], as
## [method _canvases] finds them if not given). The drag sheet, under the
## pointer over everything during a drag and no panel, is passed over for
## what is under it.
func _front_at(at: Vector2, canvases: Array[Node] = []) -> Control:
	for canvas: Node in canvases if not canvases.is_empty() else _canvases():
		if canvas is CanvasLayer and not (canvas as CanvasLayer).visible:
			continue
		var found: Control = _control_at(canvas, at) if canvas is CanvasLayer \
			else _control_in(canvas, at)
		if found != null and not (_cursors != null and _cursors.is_shield(found)):
			return found
	return null


## The topmost shown control at a point that takes the mouse there, found
## the way the window finds one: last drawn first, inside whatever clips.
func _control_at(node: Node, at: Vector2) -> Control:
	for n: int in range(node.get_child_count() - 1, -1, -1):
		var found: Control = _control_in(node.get_child(n), at)
		if found != null:
			return found
	return null


## The topmost control at a point within ``node`` and its children that
## takes the mouse there, or null.
func _control_in(node: Node, at: Vector2) -> Control:
	# Windows and viewports find their own.
	if node is Viewport:
		return null
	if node is CanvasItem and not (node as CanvasItem).visible:
		return null
	var control := node as Control
	if control != null and control.clip_contents and not control.get_global_rect().has_point(at):
		return null
	var inner: Control = _control_at(node, at)
	if inner != null:
		return inner
	if control != null and control.mouse_filter != Control.MOUSE_FILTER_IGNORE \
			and control.get_global_rect().has_point(at):
		return control
	return null


## A control by the panel it belongs to: its nearest scripted ancestor's
## class, and its own.
static func _name_of(control: Control) -> String:
	var node: Node = control
	while node != null:
		var script: Script = node.get_script()
		if script != null and not script.get_global_name().is_empty():
			var found: String = script.get_global_name()
			return found if node == control else "%s (%s)" % [found, control.get_class()]
		node = node.get_parent()
	return control.get_class()


## The model's name where a window shows one: the browser tab, or the
## title bar. "Untitled" on a model saved as something else was the
## owner's complaint; the tab says the same name the bar does.
var _page_title: String = ""


func _show_name(name: String) -> void:
	if OS.has_feature("web"):
		var text: String = "%s — Brickworks" % name
		# Kept and put back by _tell_page as well: the engine titles the
		# page itself as it starts, after the model it restored had been
		# named, and the tab said "Brickworks" over a model called Flow Tower.
		_page_title = text
		JavaScriptBridge.eval("document.title = %s" % JSON.stringify(text), true)
		# And the model's name alone, which the page tells the connector's
		# relay with each word that it is alive (ClaudeConnector).
		JavaScriptBridge.eval("window.brickworksModelName = %s" % JSON.stringify(name), true)
	else:
		# With the version, as the title said before it had a name to say.
		get_window().title = "%s%sBrickworks %s" % [name, title_joint(), BuildInfo.version()]


## What joins a model's name to "Brickworks" in the window's title bar: " — ",
## and on X11 an ASCII " - ". The engine gives X11 one title for two
## properties (display_server_x11.cpp window_set_title): _NET_WM_NAME as
## UTF-8, which window managers show, and the legacy WM_NAME through
## XStoreName, a Latin-1 STRING it fills with the same UTF-8 bytes. So the
## dash read "Untitled â€” Brickworks" in WM_NAME, to xprop, xdotool and
## the window managers that read only it (desktopwalk2 L6). ASCII reads the
## same in both; a model's own name is written as the person gave it, right
## in _NET_WM_NAME, and in WM_NAME only when it is ASCII.
static func title_joint() -> String:
	return " - " if DisplayServer.get_name() == "X11" else " — "


func _enable_antialiasing() -> void:
	var method: String = RenderingServer.get_current_rendering_method()
	if method == "forward_plus" or method == "mobile":
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA


## When each stage of the start was reached, on the page's clock (ms):
## window.brickworksBoot, read by tools/web/load_check.mjs to say where a
## first visit's wait goes. Web builds only.
static func _boot_mark(stage: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(window.brickworksBoot = window.brickworksBoot || {})[%s] = performance.now()"
			% JSON.stringify(stage), true)


## Frames drawn since the window's start, counted for its log's steps
## (WindowLog.step): the first few, then 10, 20, 50, 100 and on, until the
## model is back and [constant STEP_FRAMES_AFTER] more are drawn. A first
## start's first frames compile the shaders; on a runner with no graphics
## card that was most of a 180 s start.
var _steps_drawn: int = 0
var _steps_drawn_at_done: int = -1
const STEP_FRAMES_AFTER := 10


func _step_drawn() -> void:
	_steps_drawn += 1
	if _steps_drawn <= 3 or _steps_drawn in [10, 20, 50] or _steps_drawn % 100 == 0:
		WindowLog.step("frame %d drawn" % _steps_drawn)
	if _first_open_done and _steps_drawn_at_done < 0:
		_steps_drawn_at_done = _steps_drawn
	# A viewer's start never gets the model back here: let go at a thousand.
	if _steps_drawn_at_done >= 0 and _steps_drawn - _steps_drawn_at_done >= STEP_FRAMES_AFTER \
			or _steps_drawn >= 1000:
		WindowLog.step("started: frame %d drawn" % _steps_drawn)
		WindowLog.steps_end()
		GraphicsMode.note_shaders_compiled()
		RenderingServer.frame_post_draw.disconnect(_step_drawn)


## The search's index let be made ahead of need (PartLibrary.let_search_ahead)
## once the start's model is laid and every part of it is here, or once
## [constant SEARCH_AHEAD_AFTER_MS] have gone by whatever the start is doing
## (a shared model's viewer never lays one here). Made on a worker as the
## bin first filled, it ran beside the start's last seconds (webstart13).
func _search_ahead_after_start() -> void:
	var since: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < SEARCH_AHEAD_AFTER_MS:
		await get_tree().process_frame
		if _first_open_done and _store.awaited.is_empty() and not _store.laying:
			break
	if _library != null:
		WindowLog.step("the search's index, ahead")
		_library.let_search_ahead()


const SEARCH_AHEAD_AFTER_MS := 20000


## Loading this script compiles every script it names, and theirs, in one
## go, before this runs ("compiled"). Then the scene is made ("made") and
## its nodes readied ("ready"). That was all 308 of the app's, 3.6 s of a
## warm start's 8.2 on the box (webstart, 2026-10-30); what the first
## screen does not need is reached through Later since, and loaded when
## asked for.
static func _static_init() -> void:
	_boot_mark("compiled")


func _init() -> void:
	_boot_mark("made")


func _ready() -> void:
	# The app's main scene is readied inside the window's own ready pass
	# (SceneTree.initialize), and until that pass ends the window refuses a
	# child: "Parent node is busy setting up children". A start that made the
	# studio before its first await (every desktop start; a person's return
	# on the web, the data pack cached and no wait for the late code) dropped
	# the window's smoother and Account's sheet, and a signed-in face pressed
	# then read a null viewport (startdrops, 12-12). The window's pass ends in
	# this same call, before any frame: the start begins as it does.
	var window: Window = get_tree().root
	if not window.is_node_ready():
		await window.ready
	# What this build is, said before the catalogue costs fifteen seconds:
	# how a person reporting a bug, and the release smoke test, ask a
	# downloaded build which one it is.
	if _has_argument("--about"):
		# In the language chosen in Settings (or by --lang=), as Settings and
		# About say it.
		Language.start()
		print(tr(BuildInfo.describe()))
		# quit() ends the run after this frame, not now, and _process
		# would steer a camera through a UI that was never built.
		set_process(false)
		get_tree().quit()
		return
	# A second start given a file or a link, with a studio window of the app
	# up: handed to that window, which opens it in a tab in a moment, and this
	# start ends here, before it holds a session or marks itself running
	# (DeskHandoff). Each was a whole new copy of the app, 25 to 30 s on its
	# splash (desktopwalk 5).
	if DeskHandoff.hand(get_tree(), DeskHandoff.given(_given_any(DRIVEN_ARGUMENTS)
			or not _argument("--model").is_empty())):
		WindowLog.drop()
		set_process(false)
		get_tree().quit()
		return
	# This start stays: its log is a file of its own from here on, the lines
	# since the main loop began first. One that handed over wrote none, so it
	# never touches the window's (WindowLog).
	WindowLog.keep()
	# From here each step of the start is named in that log before it runs,
	# and each of the first frames once drawn, so a start that dies says
	# where (WindowLog.step; winstart: Windows' first double-click died with
	# heap corruption, its log ending at the graphics line).
	if WindowLog.stepping():
		RenderingServer.frame_post_draw.connect(_step_drawn)
	# A debug run's layouts counted frame by frame, and one that never settles
	# named (SettleGuard): three such loops reached releases in a day.
	SettleGuard.watch(get_tree())
	# A person's desktop window marks itself running from here on, so a crash
	# reaches /admin from the next start (CrashReport). Not a run driven
	# from the command line, a headless one or a probe's: nobody's window.
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless" \
			and not OS.get_cmdline_args().has("--script") and not _given_any(DRIVEN_ARGUMENTS):
		CrashReport.begin()
	_docs = DocumentManager.new()
	_docs.name = "Documents"
	add_child(_docs)
	_docs.hold(_world, _builder)
	# A tab shown: the window follows its document (documents step 4).
	_docs.leaving.connect(_leave_document)
	_docs.active_changed.connect(_show_document)
	# Every document written as the window goes: its tabs with them.
	_docs.wrote_all.connect(_keep_tabs)
	if not OS.has_feature("web"):
		get_window().title = "Brickworks %s" % BuildInfo.version()
	# The last log lines, for Help, Send feedback… to offer (RecentLog).
	_log = RecentLog.new()
	_log.on_error = _on_script_error
	WindowLog.step("the recent lines' logger (OS.add_logger)")
	OS.add_logger(_log)
	_boot_mark("ready")
	# Which graphics mode this window draws in, and why, in every log
	# (GraphicsMode): a report from a Mac that started simpler says so.
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		print(GraphicsMode.describe())
	# Before any window or button is made, so every dialog, menu and button
	# is made in the app's look, the engine's own among them (Look.dialogs,
	# Look.buttons).
	WindowLog.step("the app's look: themes and fonts")
	Look.dialogs()
	Look.buttons()
	WindowLog.step("the window's hooks: idle drawing, tooltips, dialogs")
	IdleDraw.for_the_app()
	# Panels asleep at rest, woken by what gives them work (Wake).
	Wake.for_the_app()
	Tooltips.let_clicks_through(get_window())
	Tooltips.keep_inside(get_window())
	# The window's close button closes it with a dialog up too.
	ModalDialogs.for_the_app(get_window())
	# Before anything draws: the controls strip reads these to say what
	# the middle button does, and a strip built from the defaults and
	# never rebuilt would be wrong for everyone who has changed them.
	WindowLog.step("the view's settings")
	ViewPrefs.load_them()
	WindowLog.step("the renderer: light, antialiasing, screen density, frame cost")
	_light_for_this_renderer()
	_enable_antialiasing()
	_match_screen_density()
	_watch_frame_cost()
	# On the web the catalogue, the models and LDraw's tables come in a pack
	# of their own, fetched while the scripts were made (WebPacks): written
	# in once this first frame ends, and waited for until then, nothing
	# moving and the page's own screen still up. Nothing drawn either
	# (GpuFence.hold): a frame drawn in software under that screen was most
	# of the wait.
	if not WebPacks.here(WebPacks.DATA):
		get_tree().paused = true
		GpuFence.hold()
		await WebPacks.need(WebPacks.DATA)
		GpuFence.let_go()
		get_tree().paused = false
		_boot_mark("data")
	# And the code no first visit runs before its Welcome (WebPacks.CODE),
	# fetched after the data pack: waited for the same way unless this is a
	# person's plain start, whose Welcome needs none of it (speed1).
	if not WebPacks.here(WebPacks.CODE) and _start_needs_code():
		get_tree().paused = true
		GpuFence.hold()
		await WebPacks.need(WebPacks.CODE)
		GpuFence.let_go()
		get_tree().paused = false
		_boot_mark("code")
	WindowLog.step("the catalogue")
	_library = PartLibrary.new()
	# The search's index is made ahead of need once the start's model is laid
	# (_search_ahead_after_start), not as the bin first fills.
	_library.search_ahead_held = true
	var started: int = Time.get_ticks_msec()
	if not _library.load_catalogue():
		_boot_mark("stopped")
		_title.text = "No catalogue"
		_status.text = "Run tools/build_meshes.py to generate assets/generated/."
		# Nothing below was built, so there is nothing for _process to
		# steer: it called into a playback bar that does not exist.
		set_process(false)
		return
	_catalogue_ms = Time.get_ticks_msec() - started
	_boot_mark("catalogue")
	# Parts made here before, built again from their LDraw files, so they
	# are in the bin and so a model that uses them reopens.
	WindowLog.step("parts made here before")
	CustomParts.load_all(_library)
	# Which parts are a figure's, sorted a slice at a time once the window
	# is up: the first question about a figure built it in one frame, the
	# autosave's after Brickify among them.
	# Not in the viewer, which puts no figure down: there it took the
	# frames a shared model opens and works its steps out in, and the
	# steps ask for it themselves when a sub-model needs it.
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if _viewing.is_empty():
			WindowLog.step("the figures' index, paced")
			Minifig.index_paced(_library))

	_world.library = _library
	_world.rebuilt.connect(_on_rebuilt)
	_builder.world = _world
	_builder.library = _library
	# A brickworks.diy link the desktop app was started with, to a page it has
	# nothing of its own for (a challenge's, the village): that page, in the
	# browser, as the web would show it (AppLink). What the app does open
	# comes as the arguments below.
	if not AppLink.page().is_empty():
		Outside.open_link(AppLink.page())
	elif not AppLink.given().is_empty():
		print("opened by a link: %s" % " ".join(AppLink.arguments()))
	# A link's id from the page's address, checked here at the edge: a
	# shared model to look at, or one to copy.
	if _viewing.is_empty() and SharedModels.is_id(_argument("--view")):
		_viewing = _argument("--view")
	if _copying.is_empty() and SharedModels.is_id(_argument("--copy")):
		_copying = _argument("--copy")
	# On the desktop a copy asked for at the start (the viewer's Open in
	# Brickworks, a /app?copy= link) opens as a window that is up takes one
	# (_take_handed): in a tab beside the work the start brings back, every
	# tab of it. Taken as the web's copy start, it opened over that work's
	# session and left the window's other tabs out of its list (deskreopen).
	if not OS.has_feature("web") and not _copying.is_empty():
		_copy_beside = _copying
		_copying = ""
	if _from_library.is_empty() and ModelLibrary.is_id(_argument("--library")):
		_from_library = _argument("--library")
		_from_library_build = _has_argument("--build")
	if _bin_set.is_empty() and RegEx.create_from_string("^[A-Za-z0-9][A-Za-z0-9.-]{0,29}$").search(_argument("--parts")) != null:
		_bin_set = _argument("--parts")
	if _brief_draft.is_empty():
		_brief_draft = _argument("--brief").strip_edges().left(BRIEF_MOST)
	if _together_wanted.is_empty():
		_together_wanted = TogetherLink.secret_in(_argument("--together"))
	# And which version of it, a number or nothing.
	if _viewing_version == 0 and RegEx.create_from_string("^[1-9][0-9]{0,5}$").search(_argument("--v")) != null:
		_viewing_version = _argument("--v").to_int()
	# And a step to open it at: taken up once the steps are worked out, as
	# Build it tapped before then is.
	if _viewing_step == 0 and RegEx.create_from_string("^[1-9][0-9]{0,5}$").search(_argument("--step")) != null:
		_viewing_step = _argument("--step").to_int()
	if not _viewing.is_empty() and _viewing_step > 0:
		_build_wanted = _viewing_step
	_viewing_build = _viewing_build or (not _viewing.is_empty() and _has_argument("--build"))
	# And a motion to open playing (?motion=boom): words as a person may type
	# them, cut short; which motion they name is the model's to say.
	if _viewing_motion.is_empty() and not _viewing.is_empty():
		_viewing_motion = Motions.link_words(_argument("--motion"))
	# A build party's code from the link (?party=CODE): its card opens with it.
	if _party_code_wanted.is_empty() and RegEx.create_from_string("^[A-Za-z0-9]{4}$").search(_argument("--party")) != null:
		_party_code_wanted = _argument("--party").to_upper()
	_share_asked = _viewing.is_empty() and _copying.is_empty() and _has_argument("--share")
	if not _viewing.is_empty():
		# Before anything reads or writes the visitor's own layout, or a
		# part the model carries is kept for next time.
		ShellPrefs.frozen = true
		CustomParts.keeps = false
	# The model the address opens, its parts asked for before the studio is
	# made, and so before its parts bin asks for any of its own.
	_ask_early_model()
	WindowLog.step("the studio")
	_build_ui()
	WindowLog.step("the studio made")
	# Offline heard from the page as it happens (Online: the app bar's mark).
	Online.watch_page()
	# Told their keys before the menus' commands were learned (the view
	# cube's Fit), told them again (Keymap.tell).
	Keymap.retell(self)
	_boot_mark("ui")
	_ui_at = Time.get_ticks_msec()
	# The page's fetch of it come since, if it had not then.
	_ask_early_model()
	_search_ahead_after_start()

	if not _viewing.is_empty():
		# A viewer on the desktop says it is up, so a studio a model's
		# double-click starts can ask it to give way (DeskHandoff
		# .mark_viewer); not a headless or a driven run.
		if not OS.has_feature("web") and DisplayServer.get_name() != "headless" \
				and not _given_any(DRIVEN_ARGUMENTS):
			DeskHandoff.mark_viewer()
		_enter_view()
		_lay_baseplate()
		await _await_early_link()
		if _early_asked:
			# Its parts waited for under the page's screen, then the model
			# opened and drawn whole before that screen lifts (_view_shared,
			# _show_whole), as a set's own version is: shown at once, the
			# studio stood empty under "Loading…" while the model was read,
			# and its last 38 parts filled in 4.7 s after it opened (setopen,
			# 2026-11-23). Unless that took too long: then the studio first.
			await _await_early_model()
			await _lift_if_late()
		else:
			await get_tree().process_frame
			_camera.frame(_built_bounds())
			_mark_shown()
		_unthrottle_if_nobody_is_watching()
		# Nothing below is for a viewer: no autosave to restore, no port,
		# no design, nothing written out.
		await _view_shared()
		# Whatever it ended on (gone, failed, the model), on the screen.
		_mark_shown()
		return

	# A studio window takes the files and links later starts hand over
	# (DeskHandoff); a viewer, a headless or a driven run takes none.
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless" \
			and not _given_any(DRIVEN_ARGUMENTS):
		WindowLog.step("the hand-off inbox")
		DeskHandoff.listen()
	var stress: String = _argument("--stress")
	var wanted: String = _argument("--model")
	var given: String = TabSession.given_file()
	# A model double-clicked with only a link's viewer up: this studio opens
	# it, and the viewer gives way now it is up, as its Open in Brickworks
	# leaves for the studio; it took no hand-off (DeskHandoff.viewers_leave).
	if not given.is_empty() and DeskHandoff.listening():
		DeskHandoff.viewers_leave()
	var placed: int = 0
	var link_missed: bool = false
	# A model the account keeps, not in this browser yet (/profile's Your
	# models pressed on another device): a plain plate under it until the
	# account's look has brought it, then opened (_open_saved_coming), never
	# "There is no model at this link" first (toolsB, 2026-12-18).
	if stress.is_empty() and _saved_comes(wanted):
		_saved_coming = wanted
		wanted = ""
		link_missed = true
		get_tree().create_timer(SAVED_COMING_S).timeout.connect(_saved_coming_unbrought.bind(true))
		# Nobody signed in already, as the start knows it: said once the
		# studio is up, as a link that leads nowhere is.
		call_deferred("_saved_coming_unbrought", false)
	if stress.is_empty() and not wanted.is_empty():
		placed = _open(wanted)
		if _store.not_opened.is_empty():
			_name_as_saved(wanted, placed)
		if not _store.not_opened.is_empty():
			push_error("could not open %s: %s" % [wanted, _store.not_opened])
			# Said, never a blank Untitled with no word (uxaudit4 item 4); and
			# no tab made for a model that is not there: what was open comes
			# back, or a first visit's plain new model, as with no link at all
			# (polish5). It opened a tab named "No model at this link" over an
			# empty plate, and the window's other tabs were not brought back.
			_link_led_nowhere(wanted, _store.not_opened)
			wanted = ""
			placed = 0
			link_missed = true
	if not stress.is_empty():
		placed = _build_stress(stress.to_int())
	elif not wanted.is_empty():
		pass
	else:
		# Whatever was on screen last time comes back first; the sample
		# model is only for a first visit. Not for a probe, which starts
		# where a first visit does: it restored this machine's autosave,
		# so a probe saw whatever the last test or agent had left — a
		# minifigure once, and X lifted the whole figure where the probe
		# meant to lift a brick. One that cannot be opened is kept, and said
		# to be, before the sample's autosave can go over it (ModelStore.restore).
		# The first screen asks what came back, the week's build and the
		# gallery now, beside the model's open, so they are there when it
		# shows (StudioStart.prepare).
		if _start_wanted():
			_studio_start_now().call("prepare")
		# Open in Brickworks (?copy=), its parts waited for under the page's
		# screen before anything opens: the model the tab kept, which is this
		# copy after a reload, or the copy itself (_open_asked), opened whole
		# and drawn so before the screen lifts (_show_whole).
		if not _copying.is_empty():
			await _await_early_link()
		if not _copying.is_empty() and _early_asked:
			await _await_early_model()
		# Waited for too long to open and draw it whole under the screen
		# within its bound: the studio first, the copy coming in on it. So too
		# when its link had not come in the wait: fetched again and opened
		# under the screen, a link 4 s late held it 10 s after "ui" (slow4).
		if not _copying.is_empty():
			await _lift_if_late()
		if not OS.get_cmdline_args().has("--script"):
			WindowLog.step("the work left here")
			placed = await _store.restore_fetched()
		# Open in Brickworks (/app?copy=<id>): the model asked for, from the
		# first frame, never the example car or the model saved last; behind
		# the sign-in screen for somebody signed out, and made theirs the
		# moment they are in (_maybe_copy).
		if not _copying.is_empty():
			placed = await _open_asked(placed)
		# A tab or window opened by New tab begins on an empty baseplate,
		# written at once, so a reload brings it back empty; as does one
		# the person left empty (ModelStore.left_empty), and a start given a
		# file that found no work here, which the file then opens over
		# (_open_given), never the sample's tab beside it.
		var empty: bool = placed == 0 and (_store.left_empty or TabSession.opened_new()
			or not given.is_empty())
		if empty and not _store.left_empty:
			WindowLog.step("an empty tab, written")
			_store.begin(ModelStore.UNTITLED)
			_store.touch()
			_store.write_now()
		# No working model here, but models saved here: the one saved last,
		# not the example car (walk239's A16). Not for a probe, as above.
		if placed == 0 and not empty and not OS.get_cmdline_args().has("--script"):
			var saved: Array[ModelStore.Entry] = _store.list_saved()
			if not saved.is_empty():
				placed = _open(saved[0].path)
		# Somebody signed in with nothing of theirs here yet: a bare baseplate
		# under the studio's first screen, never the example car, and the
		# model they saved last opened on it once the account says which
		# (_open_theirs); the car only for an account with none (_maybe_start).
		_start_bare = placed == 0 and not empty and _start_wanted()
		if _start_bare:
			_store.begin(ModelStore.UNTITLED)
		# A link to a model that is not there, with nothing of theirs here:
		# the plain new model under its notice, never the example car.
		if placed == 0 and not empty and not _start_bare and link_missed:
			_store.begin(ModelStore.UNTITLED)
			empty = true
		# A Build together link (?together=), nothing of theirs here: an empty
		# plate under the session's question, which says whose build of what
		# they are asked to (_together_guest_ask), never a model of the
		# studio's own. The example car stood there, "Opened Car · 61 parts",
		# for somebody the link's page had just shown a house (uxaudit8 #3).
		# Joining lays the session's model on it, as on any untouched tab.
		if placed == 0 and not empty and not _start_bare and not _together_wanted.is_empty():
			_store.begin(ModelStore.UNTITLED)
			empty = true
		if placed == 0 and not empty and not _start_bare:
			placed = _open(SAMPLE_MODEL)
			_sample_untouched = placed > 0
			# A device left in Simple: its own plate, never the car.
			if _sample_untouched and _layer == &"simple":
				call_deferred("_simple_over_example")
		if placed == 0 and not empty and not _start_bare:
			placed = _build_demo()
	WindowLog.step("the baseplate")
	_lay_baseplate()
	# Whatever changes the model from here on is kept, by whatever path.
	_store.listen()
	# Open in Brickworks' copy (?copy=), opened above with every part here:
	# laid whole before the store listened, nothing it heard changed it, so
	# nothing wrote it to this tab's autosave, and the address let go of the
	# link on an autosave never written (ModelStore.written and stored hold
	# for a file not written): a reload then opened the example car, the
	# copy only in the person's models (viewopen's copyreloadkept). Laid
	# while its parts came, as before, the store heard it and wrote it.
	# Not one this tab's autosave brought back, which holds it already.
	if _asked_opened_now:
		_store.touch()
	_boot_mark("model")
	# A set's Make your own version (?library=), its file and its entry
	# fetched by the page as it opened (ModelLibrary.early_here): opened now,
	# so the studio's first frame draws it and compiles its shaders with the
	# studio's own. Opened after that frame, it waited on the studio's first
	# frames drawn in software, 1.5 to 3.5 s, and its first frame compiled
	# the bricks' shaders after them, 0.9 to 1.7 s more (setopen, 2026-11-23).
	# Its parts' geometry was asked for before the studio was made
	# (_ask_early_model) and is waited for under the page's own screen, which
	# says how much has come, so every part is down in that frame; that screen
	# comes down once the set is drawn whole ("shown", _show_whole). Waited for
	# with the studio on the screen, it was a frozen studio; not waited for,
	# the last parts came 3 to 4 s later, frames of a browser drawing in
	# software.
	if not _from_library.is_empty() and ModelLibrary.early_here(_from_library):
		await _await_early_model()
		_maybe_open_library()
		_boot_mark("library")
		await _show_whole()
	elif not _copying.is_empty() and _early_asked:
		# Open in Brickworks' copy, opened above with its parts here; its open
		# having taken it past the bound, the studio first, then its parts.
		await _lift_if_late()
		await _show_whole()
	# Every other address's page lifts its screen once the studio is made
	# ("ui"); one that opens a model waits for this (src/boot/shell.html,
	# whenUp). The model it opened framed in the frame that screen lifts on,
	# as "Opened" is said: framed only a frame on, a browser drawing in
	# software showed a second of the last view's close-up under "Opened"
	# (uxaudit5 item 8).
	if placed > 0:
		_frame_opened()
	_together_invite_early()
	WindowLog.step("shown: the crash mark up, the session started")
	_mark_shown()

	# Wait a frame so the deferred batch rebuild has run and the bounds are
	# real before framing them.
	await get_tree().process_frame
	WindowLog.step("a frame on")
	_frame_opened()
	# The window's other tabs as it left them (tabs.json), after its own
	# model: only on a start that brought that back, not one that opened a
	# model it was named (--model, a link). Until then tabs.json is not
	# written (_keep_tabs). A probe's run (--script) does neither: it calls
	# restore_tabs itself when it wants the window's tabs kept, and a second
	# run reading the first's list found it written over by its own first two
	# seconds.
	if not OS.get_cmdline_args().has("--script"):
		if stress.is_empty() and wanted.is_empty() and _copying.is_empty():
			WindowLog.step("the tabs left here")
			restore_tabs()
		else:
			_tabs_ready = true
	# A file the system gave this start (a double-click with Brickworks
	# closed): opened once the work left here is back, in a tab beside it, as
	# a window that is up takes one (_take_handed).
	if not given.is_empty():
		await _open_given(given)
	# What a page of the site handed over for one of the studio's tools.
	var handed: Dictionary = TabSession.handed_tool()
	if not handed.is_empty():
		await _open_handed(handed)
	if not _copy_beside.is_empty():
		await _open_shared_in_tab(_copy_beside, _viewing_version)
	# What the window's first switch of tabs needs read, read now a little a
	# frame (warm_rebind).
	warm_rebind()
	# The model that came back may be one saved before parts were seated
	# by their footprint.
	if _seat_offer != null:
		_seat_offer.check()
	# Open in Brickworks, from a shared model's viewer: once whatever was
	# here is back, and once somebody is signed in (_on_account_changed).
	_first_open_done = true
	_first_open_ms = Time.get_ticks_msec()
	WindowLog.step("the model back: warm-ups next")
	# The stop screen's Start without reopening: what it left said, and how
	# to have it back (_tell_left_behind).
	_left_behind = TabSession.left_behind()
	if not _left_behind.is_empty():
		_tell_left_behind()
	# The first part picked finds its ghost's and its marks' shaders made.
	if OS.has_feature("web") and _renders_when_idle:
		_warm_first_pick()
	elif not OS.has_feature("web"):
		# On the desktop too, what the first part lifted runs, compiled on a
		# worker now rather than in that frame: the marks round the hand, and
		# Select by's reading of what rests on a section dragged (Carry.riders).
		# They were 0.32 and 0.26 s of the first drag's frame on the corner
		# shop (bigdrag). Never on the web, where _warm_first_pick does it a
		# frame at a time and there may be no threads.
		Later.script_in_background(&"JointMarks", null)
		Later.script_in_background(&"SelectBy", null)
	_warm_panels()
	# The window is up and the model back: a copy just updated says so to the
	# helper waiting on it, and the day's check is made (Updater).
	if _updater != null:
		_updater.begin()
	_maybe_copy()
	_maybe_share()
	_maybe_open_settings()
	_maybe_open_library()
	_maybe_fill_bin()
	_maybe_join_together()
	_maybe_start()
	# Somebody with saved models: the browser is asked to keep them, as it
	# is at a first save (StorageKeep, ModelStore._write). Not while the only
	# ones are what the studio kept by a name (KeepByName): Firefox would ask
	# a guest who never saved anything at their next visit.
	if ModelStore.any_saved() and not bool(ShellPrefs.value(KEPT_ONLY)):
		StorageKeep.ask()

	_unthrottle_if_nobody_is_watching()

	var mcp: String = _argument("--mcp")
	# Present with no value is the common case: --mcp, not --mcp=8787.
	if not mcp.is_empty() or _has_argument("--mcp"):
		_open_commands(Later.script(&"CommandSocket").PORT if mcp.is_empty() else mcp.to_int())

	var autobuild: String = _argument("--autobuild")
	if not autobuild.is_empty():
		_autobuild(autobuild.to_int())

	# Keep the model on disk as it is built, not only at the end.
	#
	# Measured the hard way: a ninety-minute Voyager run reached 371
	# bricks, lost its connection twice to a TLS fault, and was still
	# retrying when the clock ran out — so the file was never written
	# and an hour and a half of design went in the bin. Nothing about
	# that was the design's fault, and nothing about it needed to cost
	# anything: the model stands on the baseplate the whole time.
	_keep_as_it_builds(_argument("--out"))

	# The same brief, designed by the Claude Code on this machine rather
	# than by the loop inside the app. No API key: it is the person's own
	# subscription doing the thinking.
	var local: String = _argument("--ask-claude-code")
	if not local.is_empty():
		await _ask_claude_code(local)
	# Or by the GitHub Copilot CLI on this machine, on the person's Copilot plan.
	var copilot: String = _argument("--ask-copilot")
	if not copilot.is_empty():
		await _ask_claude_code(copilot, true)

	# The same brief, designed by another provider's model on the person's
	# own key (DesignerLoop): --provider, --provider-model, --provider-base.
	var elsewhere: String = _argument("--ask-provider")
	if not elsewhere.is_empty():
		await _ask_provider(elsewhere)

	var ask: String = _argument("--ask")
	if not ask.is_empty():
		# For this run, not for the person's settings.
		Brain.use_model(_argument("--model"))
		Brain.use_effort(_argument("--effort"))
		await _ask(ask)

	if not _argument("--showcase").is_empty():
		_showcase()

	var bench: String = _argument("--bench")
	if not bench.is_empty():
		await _benchmark(bench.to_int())

	# Whatever ended up on the baseplate, written out and done.
	#
	# --ask runs the assistant the application itself uses: the one that
	# can turn a part on its side, look at what it built and revise it.
	# Until now it could only print, so anything wanting a file went
	# through the second designer in brain/, which has no notion of a
	# face at all — its rot is quarter turns about the vertical axis and
	# nothing else. A sail, a tiled wall, lettering, a grille: all of it
	# is out of reach there, and a brief asking for one comes back as a
	# stack of bricks with no way to tell why.
	var out: String = _argument("--out")
	if not out.is_empty():
		var written: int = _world.brick_count() - _store.scenery.size()
		if not _store.export_to(out, "Model"):
			get_tree().quit(1)
			return
		print("wrote %s (%d parts)" % [out, written])
		# The file is written either way — a design that failed at the
		# last revision still leaves the last version that held
		# together, and throwing it away would be the worse answer. The
		# status is how a script finds out.
		get_tree().quit(0 if _ask_went_well else 1)
		return

	var shot: String = _argument("--shot")
	if not shot.is_empty():
		await _capture(shot)

	# The booklet for whatever --model opened, then quit: how a booklet is
	# checked without a person pressing the button, and how one is made
	# for the site.
	var booklet: String = _argument("--booklet")
	if not booklet.is_empty():
		var said: String = await _export_booklet(booklet)
		print("booklet %s" % said)
		get_tree().quit(0 if said.begins_with("Wrote") else 1)


## Write the baseplate out every time something is stood up on it.
##
## Only when a file was asked for, and only in a run that is being
## driven: an interactive session saves itself already, and writing
## somebody's working file on every brick would be a surprise.
##
## The last write wins, which is what is wanted — each one is the whole
## model as it then stood, and a model that got better has a better
## file. A run that is killed, times out, or gives up still leaves the
## best thing it had.
func _keep_as_it_builds(keeping_to: String) -> void:
	if keeping_to.is_empty() or not _built:
		return
	_assistant.built.connect(func(_count: int) -> void:
		if not _store.export_to(keeping_to, "Model"):
			# Said once and not once a brick: a path that cannot be
			# written will not start working later in the run.
			push_warning("could not keep the model at %s" % keeping_to)
			return
		print("  kept %d parts at %s" % [
			_world.brick_count() - _store.scenery.size(), keeping_to]))


## [param work] run as one edit of the window's model (ModelDocument.edit, its
## one door), called [param label]; what it returns. [param work] runs to its
## end without waiting.
func _edit(label: String, work: Callable) -> Variant:
	return ModelDocument.edit_world(_world, label, work)


## A few parts, close up, for judging how they look rather than whether
## they are in the right place.
func _showcase() -> void:
	_edit("clear", _world.clear)
	_builder.lattice.clear()
	_builder.forget_history()
	var wanted: String = _argument("--showcase")
	var row: Array = [
		["3001", 4], ["3003", 14], ["3024", 15], ["3062b", 1],
		["3040b", 2], ["3941", 25], ["4073", 47], ["3005", 0],
	]
	if wanted != "1" and not wanted.is_empty():
		row = [[wanted, 4]]
	_edit("showcase", func() -> void:
		var x: float = 0.0
		for entry: Array in row:
			var at := Transform3D(Basis.IDENTITY, Vector3(x, 24.0, 0.0))
			var id: int = _world.add_brick(entry[0], entry[1], at)
			if id != 0:
				_builder.register(id, entry[0], at)
			x += 60.0)
	await get_tree().process_frame
	_camera.frame(_built_bounds(), 1.05)
	_camera.set_view("default")


## Run one design through the assistant and report, for checking the
## whole loop without a person having to type into the panel.
func _ask(brief: String) -> void:
	# Start from a bare baseplate, so what appears is what was asked for
	# and not a sample model with something new beside it.
	_edit("clear", _world.clear)
	_builder.lattice.clear()
	_builder.forget_history()
	_lay_baseplate()

	var started: int = Time.get_ticks_msec()
	_assistant.progress.connect(func(note: String) -> void:
		print("  [%5.1fs] %s" % [(Time.get_ticks_msec() - started) / 1000.0, note]))
	_assistant.said.connect(func(text: String) -> void:
		print("  said: %s" % text.substr(0, 300)))
	# What it cost, because a run from here is a measurement somebody
	# paid for and the bill was being counted and never printed.
	_assistant.spent.connect(func(model_id: String, tokens: Brain.Spend) -> void:
		print("spent %s on %s: %s fresh, %s cached, %s written, %s made" % [
			Brain.in_money(Brain.cost(model_id, tokens)), model_id,
			Brain.in_tokens(tokens.fresh), Brain.in_tokens(tokens.cached),
			Brain.in_tokens(tokens.written), Brain.in_tokens(tokens.made)]))

	_assistant.design(brief)
	var outcome: Array = await _assistant.finished
	_ask_went_well = bool(outcome[0])
	print("ask ok=%s bricks=%d  %s  (%.0fs)" % [
		outcome[0], _assistant._placed_ids.size(), outcome[1],
		(Time.get_ticks_msec() - started) / 1000.0])
	_camera.frame(_built_bounds())
	await get_tree().process_frame


## Drive a local Claude Code session and print what it does: a Copilot one
## with [param copilot] (CopilotCli), which prints the same.
##
## With --ask-about=x0,x1,y0,y1,z0,z1 (studs and plates, as view_model's
## where) the brief is about the parts of the open model (--model) inside
## that box, as Ask Claude about this… asks: they are selected, and the
## session changes them and nothing else.
func _ask_claude_code(brief: String, copilot: bool = false) -> void:
	var about: String = _argument("--ask-about")
	if about.is_empty():
		_edit("clear", _world.clear)
		_builder.lattice.clear()
		_builder.forget_history()
		_lay_baseplate()
		# A new model named for its brief, as the panel begins one
		# (_make_room), so the design's own name goes over it: it kept the
		# name of whatever this run opened on, and a second design of a pair
		# handed the person's model back called "Car".
		_store.begin(ModelStore.name_for(brief))
		_named_for_work = _store.title
	else:
		var picked: int = _select_inside(about)
		if picked == 0 or not _assistant.focus_on(_builder.selection.keys(), true).is_empty():
			print("claude code: nothing to ask about inside %s" % about)
			_ask_went_well = false
			return
		print("asking about %d parts inside %s, room %s" % [picked, about,
			Later.script(&"Assistant")._box_words(_assistant.focus.region)])
		brief = Later.script(&"Assistant").selection_brief(brief, picked)
	# Three massings first, the session choosing among them (Sketch first).
	if about.is_empty() and _has_argument("--sketch-first"):
		brief = Later.script(&"Assistant").sketch_brief(brief)
	if not design_with_claude_code(brief, copilot):
		print("%s: could not start" % ("copilot" if copilot else "claude code"))
		_ask_went_well = false
		return
	var started: int = Time.get_ticks_msec()
	var session: ClaudeCode = claude_code()
	session.progress.connect(func(note: String) -> void:
		print("  [%5.1fs] %s" % [
			(Time.get_ticks_msec() - started) / 1000.0, note]))
	session.said.connect(func(text: String) -> void:
		print("  said: %s" % text.substr(0, 300)))
	# What the app made of each call too: a change kept to the room or
	# refused and why, a feature worked and with what. The session's own
	# lines name only the tool.
	_assistant.progress.connect(func(note: String) -> void:
		print("  [%5.1fs]   app: %s" % [(Time.get_ticks_msec() - started) / 1000.0,
			note.replace("\n", "\n             ")]))
	_watch_sketches(session, started)
	var best_of_two: GDScript = Later.script(&"BestOfTwo")
	if not best_of_two.second_of().is_empty():
		best_of_two.watch_from_second(self, session)
	if not about.is_empty():
		_assistant.focus_edited.connect(func(words: String, _b: Image, _a: Image) -> void:
			print("  [%5.1fs]   changed the selection: %s (history %d)" % [
				(Time.get_ticks_msec() - started) / 1000.0, words, _builder.history_depth()]))
	var outcome: Array = await session.finished
	_ask_went_well = bool(outcome[0])
	if not best_of_two.second_of().is_empty():
		best_of_two.say_how_it_went(bool(outcome[0]), str(outcome[1]),
			_world.brick_count() - _store.scenery.size(), _store.title)
	print("%s ok=%s bricks=%d  (%.0fs)\n  %s" % [
		"copilot" if copilot else "claude code", outcome[0], _world.brick_count() - _store.scenery.size(),
		(Time.get_ticks_msec() - started) / 1000.0,
		str(outcome[1]).substr(0, 600)])
	print("  the session spent %s over %d replies" % [_tokens_said(session.spent()),
		session.replies()])
	# Each kind apart and Claude Code's own price for them, for a script to
	# read (tools/bench/brickbench.py): nothing is billed on the subscription.
	var spend: Brain.Spend = session.spent()
	print("  tokens fresh=%d written=%d cached=%d out=%d api_usd=%.4f" % [spend.fresh,
		spend.written, spend.cached, spend.made, session.cost_usd()])
	_camera.frame(_built_bounds())
	await get_tree().process_frame


## Sketch first, from the command line: each sketch said, its picture kept
## beside --out as NAME_sketchN.png, and when one is chosen how long the
## sketches took and what they spent, against the design after them.
func _watch_sketches(session: ClaudeCode, started: int) -> void:
	var out: String = _argument("--out")
	_assistant.sketches_ready.connect(func(sketches: Array, _model: String,
			_tokens: Brain.Spend, _ours: bool) -> void:
		for one: RefCounted in sketches:
			var kept: String = ""
			if one.picture != null and not out.is_empty():
				var path: String = "%s_sketch%d.png" % [out.get_basename(), one.number]
				if one.picture.save_png(path) == OK:
					kept = ", pictured at " + path
			print("  [%5.1fs]   sketch %d, \"%s\": %d parts, %s, %s%s" % [
				(Time.get_ticks_msec() - started) / 1000.0, one.number, one.name, one.parts,
				one.measures(), "holds" if one.holds() else "does not hold", kept]))
	_assistant.sketch_chosen.connect(func(number: int) -> void:
		var so_far: Brain.Spend = session.spent()
		print("  [%5.1fs]   chose sketch %d; the sketches took %.0fs, %d replies, %s in (%s of it cached)" % [
			(Time.get_ticks_msec() - started) / 1000.0, number,
			(Time.get_ticks_msec() - started) / 1000.0, session.replies(),
			Brain.in_tokens(so_far.total_in()), Brain.in_tokens(so_far.cached)]))


static func _tokens_said(tokens: Brain.Spend) -> String:
	return "%s in (%s of it cached), %s out" % [Brain.in_tokens(tokens.total_in()),
		Brain.in_tokens(tokens.cached), Brain.in_tokens(tokens.made)]


## Run at full speed when the window is a formality.
##
## A window nothing is looking at gets one frame a second on this
## machine — measured, 989 ms a frame — because that is how long the
## compositor takes to accept one. For somebody using the app that is
## correct and invisible: their window is in front of them at sixty.
## For a run driven from the command line it is a disaster, because
## everything the app does between calls is measured in frames. The
## command socket polls in _process, so a tool call waits up to a second
## each way; a picture is six frames, so it took six seconds at every
## model size; and a design makes hundreds of calls. A real Voyager run
## spent its last ten minutes reporting "the renderer keeps timing out".
##
## So: if the app was started to be driven rather than used, vsync comes
## off for the whole run. Nothing else changes, and an interactive
## window is left exactly as it was — a CAD program spinning at four
## hundred frames a second is a laptop fan and nothing else.
func _unthrottle_if_nobody_is_watching() -> void:
	# A page has no command line to be driven from, and a DisplayServer
	# call the web platform does not implement is an engine error, which
	# this project treats as a failed deploy.
	if OS.has_feature("web"):
		return
	if not _given_any(["--mcp", "--ask", "--ask-claude-code", "--ask-provider", "--bench",
			"--shot", "--booklet", "--autobuild", "--showcase", "--out"]):
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_driven = true
	print("driven from the command line, so vsync is off for this run")


## What a run driven from the command line is started with: it keeps no
## working model, holds no session and marks no crash (CrashReport).
const DRIVEN_ARGUMENTS: Array[String] = ["--ask", "--ask-claude-code", "--ask-provider", "--bench",
	"--shot", "--booklet", "--autobuild", "--showcase", "--out"]


func _given_any(flags: Array[String]) -> bool:
	for flag: String in flags:
		if _has_argument(flag) or not _argument(flag).is_empty():
			return true
	return false


## Measure a settled frame rate and print it, then quit.
func _benchmark(frames: int) -> void:
	# Without this the number is the monitor's refresh rate, not the
	# renderer's: a 120 Hz panel reports 120 fps however little work it is.
	# And every frame drawn, or it measures frames that drew nothing.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	IdleDraw.end()

	# Discard the first second: shader compilation, the shadow atlas and
	# the camera easing all land in it and none of them recur.
	for _warm: int in 60:
		await get_tree().process_frame

	var started: int = Time.get_ticks_usec()
	for _n: int in frames:
		await get_tree().process_frame
	var elapsed: float = float(Time.get_ticks_usec() - started) / 1_000_000.0

	# The engine's own counters, so the claim can be checked rather than
	# inferred from a frame time that might be capped by something else.
	var draw_calls: int = int(Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var primitives: int = int(Performance.get_monitor(
		Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var video_mb: float = Performance.get_monitor(
		Performance.RENDER_VIDEO_MEM_USED) / 1048576.0

	print("bench bricks=%d batches=%d  %.2f ms/frame  %.0f fps  draws=%d  prims=%d  vram=%.0fMB" % [
		_world.brick_count(), _world.get_child_count(),
		elapsed / float(frames) * 1000.0, float(frames) / elapsed,
		draw_calls, primitives, video_mb])
	get_tree().quit()


## Save a frame and quit. Used by tools/shot.sh so a change to how parts
## look can be checked without a person having to look at it.
func _capture(path: String) -> void:
	# Several frames, not one: the camera eases towards its framing and the
	# shadow atlas fills over a few frames, so the first frame is neither
	# framed nor lit the way a real one is.
	#
	# The frames are forced, not awaited. A process frame is not a drawn
	# frame: when the window is in the background — which it is whenever
	# this runs unattended — the OS stops asking for redraws entirely, so
	# awaiting frame_post_draw waits forever and the captured texture is
	# whatever was last drawn.
	#
	# That cost most of an afternoon. Bricks added after a long wait were
	# absent from every screenshot while the scene tree, the batches, the
	# instance transforms and the instance colours all insisted they were
	# there. They were. The picture was old.
	# Anything that has to come off the network before the picture is
	# worth taking — where the parts are served from, for one — needs
	# longer than a dozen frames. --settle buys that time in frames
	# rather than in a sleep, so the scene keeps drawing while it waits.
	var settle: float = maxf(_argument("--settle").to_float(), 0.0)
	for _n: int in 12 + int(settle * 60.0):
		await get_tree().process_frame
		RenderingServer.force_draw(false)
	var image: Image = get_viewport().get_texture().get_image()
	var error: int = image.save_png(path)
	if error != OK:
		push_error("shot: could not write %s (%d)" % [path, error])
	else:
		print("shot %s  %dx%d" % [path, image.get_width(), image.get_height()])
	get_tree().quit(0 if error == OK else 1)


## The scene's lights are set for Forward+; the web build's renderer
## needs them weaker to show the same colours (BrickWorld.light_energy).
func _light_for_this_renderer() -> void:
	var sun: DirectionalLight3D = $Sun
	_sun_unshadowed = BrickWorld.light_energy(sun.light_energy, false)
	for light_name: String in ["Sun", "Fill", "Rim"]:
		var light: DirectionalLight3D = get_node(light_name)
		light.light_energy = BrickWorld.light_energy(light.light_energy,
			light.shadow_enabled)
		light.light_specular = BrickWorld.light_specular(light.light_specular)
	var environment: Environment = ($WorldEnvironment as WorldEnvironment).environment
	environment.ambient_light_energy = BrickWorld.light_energy(
		environment.ambient_light_energy)


## The sun's energy for this renderer were it to cast no shadow, which on
## the web is not its energy when it does (BrickWorld.light_energy).
var _sun_unshadowed: float = 0.0
## What a frame draws, lowered where frames are slow (FrameBudget).
var _budget: FrameBudget = null


## A finger on the model moving the view (one turning, two turning or
## pinching) or carrying a part: the 3D drawn lighter meanwhile on a dense
## phone screen (FrameBudget.lighten). A finger only down, as a tap's is,
## is not: a tap's outline is drawn at the full size.
func _finger_moving() -> bool:
	if _camera == null or _camera.fingers() == 0:
		return false
	return _camera.is_moving() or _dragging_part or _grabbing \
		or (_builder != null and _builder.is_carrying())


func _watch_frame_cost() -> void:
	_budget = FrameBudget.new()
	_budget.name = "FrameBudget"
	add_child(_budget)
	_budget.setup(get_viewport(), ($WorldEnvironment as WorldEnvironment).environment,
		$Sun as DirectionalLight3D, _sun_unshadowed)
	_budget.for_the_app()
	# A section dragged on a device the budget judged slow: the model drawn
	# once and only the hand each frame (bigdrag).
	_hand_freeze = HandFreeze.new()
	_hand_freeze.name = "HandFreeze"
	_hand_freeze.camera = _camera
	_hand_freeze.world = _world
	_hand_freeze.builder = _builder
	_hand_freeze.budget = _budget
	# And the turning point drawn with it (the pivot mark, the main view's own).
	_hand_freeze.hand_layers = HandFreeze.HAND_LAYER | SplitView.MAIN_ONLY
	add_child(_hand_freeze)


var _hand_freeze: HandFreeze = null


## A check's word to the frame budget (tools/web/look_cost.mjs):
## window.brickworksLookAsk = {cuts: [...] or null, look: frames}. Cuts
## pinned until asked with null, which lets them go; look draws that many
## frames on purpose and times them.
func _hear_look_ask() -> void:
	if _budget == null:
		return
	var said: Variant = JavaScriptBridge.eval("(function () { var a = window.brickworksLookAsk;"
		+ " window.brickworksLookAsk = undefined;"
		+ " return a === undefined ? '' : JSON.stringify(a); })()", true)
	if said == null or str(said).is_empty():
		return
	var ask: Variant = JSON.parse_string(str(said))
	if not ask is Dictionary:
		return
	var asked: Dictionary = ask
	if asked.has("cuts"):
		if asked["cuts"] is Array:
			var wanted: Array[String] = []
			for cut: Variant in asked["cuts"]:
				if FrameBudget.CUTS.has(str(cut)) or FrameBudget.MEASURE_ONLY.has(str(cut)):
					wanted.append(str(cut))
			_budget.pin(wanted)
		else:
			_budget.unpin()
	# {lighten: false}: the 3D whole while a finger moves too, for a check
	# to time the same build both ways (tools/web/phonespeed_flow.mjs).
	if asked.has("lighten"):
		_budget.lightens = bool(asked["lighten"])
	if int(asked.get("look", 0)) > 0:
		_budget.look(clampi(int(asked["look"]), 1, 60))


## The page's word to swap the controls (a check's, or somebody trying it
## from the browser's console), as the header's Simple | Full does:
## window.brickworksUseControls = "simple" or "full", heard as the page is
## told and cleared (use_controls).
func _hear_controls_ask() -> void:
	var said: Variant = JavaScriptBridge.eval("(function () { var a = window.brickworksUseControls;"
		+ " window.brickworksUseControls = undefined; return a === undefined ? '' : String(a); })()", true)
	if said != null and not str(said).is_empty():
		use_controls(StringName(str(said)))


static func _argument(prefix: String) -> String:
	for argument: String in _user_arguments():
		if argument.begins_with(prefix + "="):
			return argument.substr(prefix.length() + 1)
	return ""


## A switch with no value, which _argument cannot report: it returns the
## empty string both for --mcp and for no --mcp at all.
static func _has_argument(name: String) -> bool:
	return _user_arguments().has(name)


## What this run was asked: its arguments after "--" (on the web, the page's
## address as arguments), then on the desktop what a brickworks.diy link it
## was started with asks for, as the web's page would pass it (AppLink).
static func _user_arguments() -> PackedStringArray:
	var given: PackedStringArray = OS.get_cmdline_user_args()
	given.append_array(AppLink.arguments())
	return given


## A check about something other than the start, which asked for the quiet
## one by name (?check=quiet, or tools/web/browser.mjs's launch({ quiet:
## true }), which the page turns into the same argument): the studio opens on
## the example car with no first screen, waits for the late code, keeps
## nothing by a name, and stays dark under System (ThemeChoice). Nothing else
## tells a check from a person: the app read navigator.webdriver, so every
## driven browser got this start unasked and the owner's crash, in a
## person's start, was a state no check had (personmode, 12-12).
static func quiet_check() -> bool:
	return _has_argument(ThemeChoice.QUIET)


## Design on the person's Claude subscription instead of ours, or with
## [param copilot] on their GitHub Copilot plan (CopilotCli).
##
## Opens the port if it is not already open, so this works from a plain
## double-click and not only from a command line that remembered --mcp.
## Returns false, having said why, when it cannot start.
func design_with_claude_code(brief: String, copilot: bool = false) -> bool:
	if (CopilotCli.found() if copilot else ClaudeCode.found()).is_empty():
		push_warning("%s: not installed on this machine" % ("copilot" if copilot else "claude code"))
		return false
	if _commands == null:
		_open_commands(Later.script(&"CommandSocket").PORT)
	if _commands == null:
		push_warning("claude code: no port to talk to the app on")
		return false
	if _claude_code != null and _claude_code.busy():
		return false
	# One session of the person's own at a time, of whichever kind they chose
	# (My Claude, My Copilot): the other kind's goes.
	if _claude_code != null and (_claude_code is CopilotCli) != copilot:
		_claude_code.queue_free()
		_claude_code = null
	if _claude_code == null:
		_claude_code = CopilotCli.new() if copilot else ClaudeCode.new()
		add_child(_claude_code)
	# What it was asked for, for the checks to read the subject by: a check
	# carries no name, and a figure checked before its first submit was read
	# as a subject of no kind. The fresh eyes judge by the words whole.
	if _assistant != null:
		_assistant.asked(brief)
	_claude_code.design(brief, _commands.port(), _commands.tool_names())
	return true


## The one running, if one is.
func claude_code() -> ClaudeCode:
	return _claude_code


## Design with [param provider]'s model on the person's own key: the app's
## MCP tools, served in process, to a loop in the app (DesignerLoop). False
## when it cannot start: no provider, or a design of Claude Code's or the
## loop's already running.
func design_with_provider(brief: String, provider: Provider) -> bool:
	if provider == null or (_claude_code != null and _claude_code.busy()) \
			or (_designer != null and _designer.busy()):
		return false
	if _designer == null:
		_designer = Later.make(&"DesignerLoop")
		add_child(_designer)
		_designer.finished.connect(func(_ok: bool, _summary: String) -> void: _show_badge())
	# The one MCP server this app already answers with, so a call from the
	# loop and one from Claude wait their turns in one queue.
	var rpc: Node = _commands
	if rpc == null and _connector_made != null:
		rpc = _connector_made.get("rpc")
	if rpc == null:
		if _designer_rpc == null:
			_designer_rpc = Later.make(&"CommandSocket")
			_designer_rpc.assistant = _assistant
			_designer_rpc.app = self
			add_child(_designer_rpc)
		rpc = _designer_rpc
	_designer.set("rpc", rpc)
	_designer.provider = provider
	# The subject, whole, for the checks and the fresh look, as Claude Code's.
	if _assistant != null:
		_assistant.asked(brief)
	_designer.design(brief)
	_show_badge()
	return true


## The toolbar's quiet line: the model on the person's key while it designs
## (DesignerLoop.badge), else this tab and Claude (ClaudeTabView.badge).
func _show_badge() -> void:
	if _bar == null:
		return
	_bar.show_claude_tab(_designer.badge() if _designer != null and _designer.busy()
		else ClaudeTabView.badge(_connector_made))


## The loop designing with another provider, if one has started.
func designer() -> Node:
	return _designer


## Drive another provider's model on the person's own key and print what it
## does, as _ask_claude_code does Claude Code: --provider (a preset of
## ProviderSettings, openai when not given), --provider-model, --provider-base
## (another address for it: a server of the person's, or a stub), and
## --provider-effort. The key is the one kept for that provider, else its
## environment variable (OPENAI_API_KEY, …), and is never printed.
func _ask_provider(brief: String) -> void:
	var id: String = _argument("--provider")
	if id.is_empty():
		id = ProviderSettings.DEFAULT_PROVIDER
	var kept: Dictionary = ProviderSettings.chosen()
	var model: String = _argument("--provider-model")
	if model.is_empty():
		model = str(kept["model"]) if str(kept["provider"]) == id \
			else str((ProviderSettings.PRESETS.get(id, {}).get("models", [""]) as Array).front())
	var params: Dictionary = {}
	if not _argument("--provider-effort").is_empty():
		params["reasoning_effort"] = _argument("--provider-effort")
	var key: String = ProviderSettings.load_key(id)
	var provider: Provider = ProviderSettings.provider_for(id, model, key,
		_argument("--provider-base"), params)
	var problem: String = ProviderSettings.problem_with(id, key)
	if provider == null or not problem.is_empty():
		print("provider: %s" % (problem if provider != null else "no provider called %s" % id))
		_ask_went_well = false
		return
	_edit("clear", _world.clear)
	_builder.lattice.clear()
	_builder.forget_history()
	_lay_baseplate()
	_store.begin(ModelStore.name_for(brief))
	_named_for_work = _store.title
	print("provider %s, model %s at %s, key %s" % [id, provider.model, provider.base_url,
		ProviderSettings.fingerprint(key)])
	if not design_with_provider(brief, provider):
		print("provider: could not start")
		_ask_went_well = false
		return
	var started: int = Time.get_ticks_msec()
	var at: Callable = func() -> float: return (Time.get_ticks_msec() - started) / 1000.0
	_designer.progress.connect(func(note: String) -> void:
		print("  [%5.1fs] %s" % [at.call(), note]))
	_designer.said.connect(func(text: String) -> void:
		print("  said: %s" % text.substr(0, 300)))
	_assistant.progress.connect(func(note: String) -> void:
		print("  [%5.1fs]   app: %s" % [at.call(), note.replace("\n", "\n             ")]))
	var outcome: Array = await _designer.finished
	_ask_went_well = bool(outcome[0])
	var spend: Brain.Spend = _designer.spent()
	print("provider ok=%s bricks=%d replies=%d calls=%d  (%.0fs)\n  %s" % [outcome[0],
		_world.brick_count() - _store.scenery.size(), _designer.replies(), _designer.calls(),
		at.call(), str(outcome[1]).substr(0, 600)])
	print("  tokens fresh=%d cached=%d out=%d" % [spend.fresh, spend.cached, spend.made])
	_camera.frame(_built_bounds())
	await get_tree().process_frame


## The brief the panel last began a new design with, until it is sent.
var _fresh_brief: String = ""
## The second design of the brief being designed twice, while it runs.
var _best_of_two: Node = null


## A second design of [param brief] beside the session just started, the
## better of the two kept as the person's model (BestOfTwo); null when
## Assistant.BEST_OF is 1 or a second cannot start, and the first is alone.
func _second_design(brief: String) -> Node:
	if Later.script(&"Assistant").BEST_OF < 2 or _commands == null:
		return null
	var second: Node = Later.make(&"BestOfTwo")
	second.world = _world
	second.builder = _builder
	second.library = _library
	second.store = _store
	add_child(second)
	if not second.start(brief, _claude_code, _commands.port()):
		second.queue_free()
		return null
	_best_of_two = second
	second.titled.connect(_on_titled)
	second.finished.connect(func(_ok: bool, _summary: String) -> void:
		# Its name in no step: kept as it is, never put into the next work's.
		_named_room = {}
		# Made, preferred and not put over what changed meanwhile (BestOfTwo
		# ._first_only): said, so the person knows a second exists.
		if not str(second.get("held")).is_empty() and _chat_made != null:
			_chat_made.note("A second design was made as well, and not put over your model: %s."
				% str(second.get("held")))
		if second.record.get("kept", "") == "second":
			# The first's parts are gone, and what the assistant kept of them;
			# the subject is the same brief.
			_assistant.forget_built()
			_assistant.asked(brief)
			_on_model_edited()
			_camera.frame(_built_bounds())
		_best_of_two = null)
	return second


## The design's own name, once it stands, over the one its brief gave the
## model, or over none; never over a name somebody gave it.
func _on_titled(name: String) -> void:
	if name != _store.title and _store.title in [ModelStore.UNTITLED, _named_for_work]:
		_name_for_work(name)


## The model named [param name] for the work going down on it, what it was
## kept for that work's step ([method named_in]): undone, the panel's design
## left a bare baseplate called "Wall", and a Brickify one called after the
## mesh (undokeep, undokeep2). Named, not begun: what the person put on it
## stays (ModelStore.name_for_work), and the step gives back the name alone.
func _name_for_work(name: String) -> void:
	var disk: Variant = _bar.disk_said() if _bar != null else null
	var was: Dictionary = _store.name_for_work(name)
	if _named_room.is_empty() or _named_in_world != _world.generation():
		_named_room = was
		_named_room["disk"] = disk
		_named_in_world = _world.generation()
	_named_for_work = _store.title
	_named_as = [_store.title, _store.share_id]


## The name the work going down gave the model ([method _name_for_work]) put
## into [param step], the step that work kept: its undo gives the model back
## its name as it was. Once; nothing when nothing named it, it named another
## model, or the person renamed or published it since: judged by the world's
## generation alone, a rename or a Publish while the work went down moved
## neither, and Undo of the work took the person's name and share back off the
## model (tfq4, the sibling of tfq3's room).
func named_in(step: Dictionary) -> void:
	if _named_room.is_empty():
		return
	if _named_in_world == _world.generation() and _named_as == [_store.title, _store.share_id]:
		_builder.add_to(step, [{"undo": "store", "store": _named_room}])
	_named_room = {}


## Select the parts whose middles are inside a box given as
## "x0,x1,y0,y1,z0,z1" in studs and plates. How many.
func _select_inside(box: String) -> int:
	var sides: PackedFloat64Array = box.split_floats(",")
	if sides.size() != 6:
		return 0
	var inside: AABB = Later.script(&"Assistant")._box_from({"x_from": sides[0], "x_to": sides[1],
		"y_from": sides[2], "y_to": sides[3], "z_from": sides[4], "z_to": sides[5]})
	_builder.selection.clear()
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var at: AABB = Later.script(&"SelectionScope").box_of(brick.part_id, brick.transform, _library)
		if at.has_volume() and inside.has_point(at.get_center()):
			_builder.selection[brick.id] = true
	_builder.selection_changed.emit(_builder.selection.size())
	return _builder.selection.size()


## Edit, Ask Claude about this… (and the menu on a part): the assistant's
## panel, its next request about what is selected, with [param words]
## written in for it when they are given (Ask Claude to brace this).
func ask_about_selection(words: String = "") -> void:
	if not _shell.assistant_shown:
		return
	_builder.hide_preview()
	_chat_dock.set_open(true)
	_chat.ask_about(_builder.selection.keys(), words)


## Empty the baseplate, as starting a design does, and begin a new model.
##
## Public for the command socket. A session driving from outside has no
## moment of its own where the board is cleared — asked for a lighthouse
## it would build one into whatever was standing — and the design loop
## clears the board itself, so it never needed this.
##
## Untitled, because what goes down next is something new: it kept the
## name of what was taken off, and Save would have written the lighthouse
## over the model it replaced. The design names it when it stands.
##
## [param kept] makes it the one step of the history, named [param words]: a
## session's clear (CommandSocket), which undo takes back whole. Kept as the
## difference of what was on the baseplate, its undo gave back the parts and
## nothing else of the model, under new numbers: its build steps' looks, its
## name and its file's lines lost, and the redo after it left a part of the
## model behind (copyfaults).
func clear_model(kept: bool = false, words: String = "") -> void:
	var back: Array = _clear_undone() if kept else []
	_edit("clear", _world.clear.bind(kept))
	_builder.lattice.clear()
	_builder.clear_selection()
	_builder.forget_history()
	if _assistant_made != null:
		_assistant_made.forget_built()
	_store.model_floor = ModelFloor.preferred()
	_lay_baseplate()
	_sample_untouched = false
	_store.begin(ModelStore.UNTITLED)
	if kept:
		_builder.record(back, words)


## The step that undoes a clear, kept before it: every part as it stood, the
## world's tables and the model's name and file (ModelStore.identity). The
## floor goes before the parts and comes back after them, so a baseplate of
## the model's own is back before the floor is laid again round it.
func _clear_undone() -> Array:
	var back: Array = [{"undo": "floor", "floor": ModelFloor.NONE}]
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		back.append({"undo": "add", "part": brick.part_id, "color": brick.color_code,
			"transform": brick.transform, "group": brick.group, "unit": brick.unit,
			"step": brick.step, "was": brick.id,
			"cover": _builder.lattice.cover_of(brick.id), "maker": brick.maker})
	if _floor != null:
		back.append({"undo": "floor", "floor": _floor.held()})
	back.append({"undo": "steplooks", "looks": _world.step_looks.duplicate(true)})
	# Each sub-model's own lights and views (BrickWorld.section_lines): undone,
	# a clear gave back the sub-model without them, and its save left them out.
	# And where each copy's frame of them stands (section_frames), and where
	# each part not on the baseplate is in the tree (held_paths): undone
	# without them, a copy moved after was moved without its lights, and a
	# part on its way after a rename landed in a copy under the old name.
	back.append({"undo": "sectionlines", "lines": _world.section_lines.duplicate(true),
		"frames": _world.section_frames.duplicate(true)})
	back.append({"undo": "heldpaths", "paths": _world.held_paths.duplicate()})
	# And the name each section was read under (BrickWorld.section_files):
	# undone, a clear named the model's own after its title, and Save wrote
	# "0 FILE cf_2_saved_as.ldr" over the file's "0 FILE model.ldr".
	back.append({"undo": "sectionfiles", "files": _world.section_files.duplicate()})
	# And the lines its file carried that it does not read (BrickWorld
	# .kept_lines): undone without them, the next whole write lost them.
	back.append({"undo": "keptlines", "lines": _world.kept_lines})
	back.append({"undo": "unitchains", "chains": _world.unit_chains.duplicate()})
	# And whether its steps are the app's own saved ones (BrickWorld.steps_own):
	# undone without it, the steps came back the person's, and Save wrote
	# AUTHORED_STEPS into a file that had none (copyfaults clear_lit).
	back.append({"undo": "stepsown", "own": _world.steps_own})
	for unit: String in _world.unit_steps:
		var step: int = int(_world.unit_steps[unit])
		back.append({"undo": "unitstep", "unit": unit, "step": step, "kept": step == -1})
	if _world.motions != null:
		back.append({"undo": "motions", "motions": _world.motions.copy()})
	# And the program for its motors (HubProgram).
	if not _world.program.is_empty():
		back.append({"undo": "program", "program": _world.program})
	for section: String in _world.broken_out:
		back.append({"undo": "sectionout", "path": section,
			"record": (_world.broken_out[section] as Dictionary).duplicate(true)})
	var kept: Dictionary = _store.identity()
	kept["disk"] = _bar.disk_said() if _bar != null else null
	# Who made it, all of it, as the model before the next one (ModelStore
	# .made_with): what the history said of it goes with the history, and
	# the parts this puts back say who laid them again. Last, so the step is
	# read as a clear's (ModelStore._begins_model).
	kept["made_with"] = _store.made_with
	back.append({"undo": "store", "store": kept})
	return back


## The model made what a clear kept of it ([method _clear_undone],
## ModelStore.put_identity), and the file Save as wrote it to with it
## (ModelBar.disk), which a model begun lets go: undone, a clear gave the
## model its name back, and Save then wrote it only here, not to its file
## (cfcheck). Put back as it was known then, by the bytes chosen or written
## there: put back by its path alone, Save found nothing known of it and wrote
## over another program's change to it (bindrev F1). Returns what it was, for
## the step that puts that back.
func _put_identity(kept: Dictionary) -> Dictionary:
	var disk: Variant = _bar.disk_said() if _bar != null else null
	var was: Dictionary = _store.put_identity(kept)
	was["disk"] = disk
	if _bar != null:
		_bar.disk = FileBinding.of_said(kept.get("disk"))
	return was


## Work is about to go down on the baseplate, and [param name] is what it is.
##
## The example car of a first visit, untouched, comes off first, and the
## model is a new one named after the work: it kept the example's name, so
## the tower built in its place was "Example Car for Demonstration of LDRAW
## Library" and Save saved it as that. A bare baseplate nobody has named is named the
## same way. Anything else is somebody's model, and keeps its name.
## Untouched means nothing done to it since it opened, by anyone
## ([method car_untouched]): a session's edit to the car is a step of the
## history and puts down no part the builder hears as placed, and a design
## after it goes in beside the car.
##
## What it was before it was named goes back with the step the work keeps
## ([method named_in]).
func _make_room(name: String) -> void:
	if car_untouched():
		clear_model()
		if _chat_made != null:
			_chat_made.note("Took the example car off the baseplate to make room.")
	elif _world.brick_count() > _store.scenery.size() or _store.title != ModelStore.UNTITLED:
		return
	_name_for_work(name)


## Room for a design called [param name] (Assistant.room_maker), made as
## [method _make_room] makes it. Returns what it did, {} when it did nothing:
## {car: the untouched example car came off, identity: the model's (as
## [method _put_identity] takes it) before, named: [member _named_for_work]
## before, title: what it was named, moment: [method _room_moment] once made}.
##
## The one rule for a room: it belongs to the submit_design call that made
## it, and to the model it was made on at the moment it was made. Nobody
## keeps it here. The call holds it (CommandSocket._run) and lets it go as it
## ends: a design that stands, or is held as sketches, keeps the room; one
## refused gives it back ([method _give_room_back]), only while the model is
## the one it was made on (an Open, New or Clear makes another), at that
## moment (an Undo, a Redo, or anybody's edit moves it), with nothing on the
## baseplate. Kept here for the next refusal, a design that stood and was
## undone had its room given back by a later refused call: the example car
## reopened over the person's model and its Redo, or an untitled start's
## saved name and file were dropped (tfrev F1).
func _room_for(name: String) -> Dictionary:
	var kept: Dictionary = _store.identity()
	kept["disk"] = _bar.disk_said() if _bar != null else null
	var car: bool = car_untouched()
	var named: String = _named_for_work
	_make_room(ModelStore.name_for(name) if not name.strip_edges().is_empty() \
		else ModelStore.UNTITLED)
	if not car and _store.title == str(kept["title"]):
		return {}
	return {"car": car, "identity": kept, "named": named, "title": _store.title,
		"moment": _room_moment()}


## Which model is on the baseplate and where its history stands: the world's
## generation (an Open, New or Clear moves it), and the history's depth, its
## newest step by identity and the redo's depth (any step, Undo or Redo
## moves one of them); what the model is as the store keeps it (its name, the
## file it is known as and how it was last read or saved, its share, views,
## lights and floor: a Save, a rename or a Publish moves it, none of which
## puts a part down or keeps a step); and the Build together session it is
## shared in. Started over an empty room, a session kept no step and moved no
## generation, so a refusal gave the example car back under it and the
## session saw the model replaced and ended (tfq3). And whether the person
## holds anything (Builder.holds_anything), which keeps no step either: the
## car reopened under a paste in hand left it holding 1 of its 3 parts
## (tfqrev2 F4).
func _room_moment() -> Array:
	var steps: Array = _builder.steps_now()
	var done: Array = steps[0]
	var kept: Dictionary = _store.identity()
	kept["disk"] = _bar.disk_said() if _bar != null else null
	var shared: String = str(_together_made.get("link")) \
		if _together_made != null and bool(_together_made.get("live")) else ""
	return [_world.generation(), done.size(), done.back() if not done.is_empty() else null,
		(steps[1] as Array).size(), kept, shared, _builder.holds_anything()]


## A refused design's room ([method _room_for]) given back
## (Assistant.room_giver): the example car back untouched, or the bare model
## under its name and file before, so the refusal changes nothing. Only on
## the model the room was made on, at the moment it was made, and with
## nothing but the scenery on the baseplate and nothing in the person's hand;
## otherwise the room stays as the person or the session left it, and what
## they hold stays whole. Returns whether it was given back.
func _give_room_back(made: Dictionary) -> bool:
	var moment: Array = _room_moment()
	var then: Array = made["moment"]
	if _store.title != str(made["title"]) or _world.brick_count() > _store.scenery.size() \
			or moment[0] != then[0] or moment[1] != then[1] or not is_same(moment[2], then[2]) \
			or moment[3] != then[3] or moment[4] != then[4] or moment[5] != then[5] \
			or bool(moment[6]) or bool(then[6]):
		return false
	if bool(made["car"]):
		_sample_untouched = _open(SAMPLE_MODEL) > 0
		_lay_baseplate()
		if _chat_made != null:
			_chat_made.note("The design did not stand: the example car is back.")
	else:
		_put_identity(made["identity"])
	_named_for_work = str(made["named"])
	return true


## Write what is on the baseplate to a file. Returns false if it could not.
##
## Into the person's models (save_model over MCP) as Save writes them, so it
## is kept as a version and never empty over a model with parts. It went out
## as an export, and an export on the web is a download: a session's save
## there never reached the models at all.
func save_model(path: String) -> bool:
	# A second design's saves stay with it, out of the person's models: the
	# one kept is theirs once it is put down (BestOfTwo).
	var second_of: String = Later.script(&"BestOfTwo").second_of()
	# Under the model's own name: up to metalines "Model", which is not
	# someone else's file's name, so each save wrote "0 !BRICKWORKS TITLE
	# Model" into it (hscheck).
	if not second_of.is_empty():
		return _store.export_to(second_of.path_join(path.get_file()), _store.title)
	if path.begins_with(ModelStore.SAVE_DIR):
		return _store.save_file(path, _store.title)
	return _store.export_to(path, _store.title)


## Open the local port that lets a session outside the app drive it.
##
## Off unless asked for, and 127.0.0.1 only. See
## src/net/command_socket.gd for why this exists at all.
func _open_commands(port: int) -> void:
	_commands = Later.make(&"CommandSocket")
	_commands.assistant = _assistant
	_commands.app = self
	add_child(_commands)
	if not _commands.listen(port):
		_commands.queue_free()
		_commands = null
		return
	# What it does is narrated already: every tool emits the assistant's
	# own progress signal, which the chat panel is bound to, so the
	# window says "looking up \"wedge\"" while an outside session works.
	# Only who is connected needs saying here.
	_commands.attached.connect(func(how_many: int) -> void:
		print("command socket: %d session(s) attached" % how_many))


## Whether a person is in front of this window to sign in, so the sign-in
## screen goes over it. Not in a probe, a headless run, or a command line
## that renders, exports or designs and then quits: those are tools and
## tests driving a checkout, and nobody could answer the screen. Everyone
## who opens the app to use it is asked.
func _gate_wanted() -> bool:
	if gate_for_probe:
		return true
	# Headless, standing in for a person's tab as Claude's connector reaches
	# one (tools/bench/realset.py --via relay): signed in from the session kept
	# in its data folder, which the run has to itself.
	if _has_argument("--signed-in"):
		return true
	if DisplayServer.get_name() == "headless":
		return false
	if OS.get_cmdline_args().has("--script"):
		return false
	return not _given_any(["--ask", "--ask-claude-code", "--ask-provider", "--bench", "--shot",
		"--booklet", "--autobuild", "--showcase", "--out", "--stress", "--about"])


## Whether the sign-in screen is up, so nothing behind it moves.
func _gated() -> bool:
	return (_gate != null and _gate.visible) or (_make_gate != null and _make_gate.visible) \
		or (_comment_gate != null and _comment_gate.visible)


## Somebody signed in, or out. The connector belongs to an account: put
## back as it was once somebody is in, and off when they leave.
func _on_account_changed() -> void:
	if _bar != null:
		_bar.show_account(_account.email if _account.signed_in() else "")
	# A beta tester's early features in the menus (Account.early_on).
	if _shell != null:
		_shell.set_early(_account.early if _account.signed_in() else ([] as Array[String]))
	_offer_reports()
	# Signed out, or in as somebody else: the copy made before goes.
	if _verbs != null:
		_verbs.account_changed()
	# Signed out (Account's Sign out, or the session ended): what was in hand
	# goes back where it stood, as Esc puts it, and a figure in hand is let
	# go of, as a hold's actions do. Lifted parts are the model's where they
	# stood (Builder._take_into_hand), so none is lost; but left in hand they
	# hung over the model under the sign-in screen, and the next to sign in
	# found someone else's move half made (uprightfit). Only on the way from
	# signed in to not: a renewal's changes keep the hand, and so does a
	# deployment with no accounts. Signed out with no accounts server known
	# the state is UNREACHABLE, not SIGNED_OUT, and a test of SIGNED_OUT
	# alone left the part in hand there (uprightfit_probe).
	var signed_in_now: bool = _account.signed_in()
	var signed_out_now: bool = _was_signed_in and not signed_in_now
	if signed_out_now and _verbs != null and _builder != null:
		if _builder.is_carrying():
			_verbs.put_away()
		_builder.drop_figure()
	_was_signed_in = signed_in_now
	# Signed in, the guest's offer of the account is answered.
	if signed_in_now:
		Notices.drop("keep_offer")
	# On a tablet and a phone, Sign in on the top bar while it applies.
	if _phone != null:
		_phone.call("show_sign_in", _guest())
	# A viewer is nobody's session: no connector, ever.
	if not _viewing.is_empty():
		return
	_look_for_pins()
	_maybe_copy()
	_maybe_share()
	_maybe_open_settings()
	_maybe_join_together()
	_become_together_member()
	# Signed out: what the first screen asked as them goes with it, the pins
	# asked ahead of its rows too. Only on the way out: the first screen opens
	# for a guest too (the studio is anybody's), and the account telling it is
	# signed out, as it comes to be known, closed a guest's Welcome back.
	if not signed_in_now:
		_pins_ahead.clear()
		if signed_out_now and _studio_start != null:
			_studio_start.call("forget")
	# Signed in while it is up, opened before the account was known: what came
	# back, the week's build and the pins asked again, as them.
	elif _studio_start != null:
		_studio_start.call("signed_in")
	_maybe_start()
	_tell_connector_who()


## While the beta is open (Account.beta_open), reporting a bug is one press
## from anywhere (bugreport, 2026-11-09): Report a bug in the top bar beside
## Account, and Report this on a notice of something gone wrong (the model
## not opened at start-up, an error in the app's scripts), whose report
## carries what the notice said. Help, Report a bug… is there whatever the
## beta.
func _offer_reports() -> void:
	var open: bool = _account != null and _account.signed_in() and _account.beta_open \
		and _viewing.is_empty()
	if _shell != null:
		_shell.set_beta_open(open)
	if _restore_notice != null:
		_restore_notice.offer_report(func() -> void:
			_shell.report_bug("notice", _log.last() if _log != null else PackedStringArray(),
				_restore_notice.words().left(RecentLog.WIDEST)) if open else Callable())
	if _error_notice != null and not open:
		_error_notice.dismiss()


## An error in the app's own scripts (RecentLog.on_error): said above the
## model while the beta is open, with Report this, which carries [param
## said] and the log [param lines] up to it. Each error once a run, and at
## most ERRORS_SAID.
func _on_script_error(said: String, lines: PackedStringArray) -> void:
	if not _built or _shell == null or _notices == null or _account == null \
			or not (_account.signed_in() and _account.beta_open) or not _viewing.is_empty():
		return
	if _errors_said.has(said) or _errors_said.size() >= ERRORS_SAID:
		return
	_errors_said[said] = true
	if _error_notice == null:
		_error_notice = RestoreNotice.new()
		_error_notice.key = "error_got_it"
		_error_notice.title = "Error"
		_notices.get_child(0).add_child(_error_notice)
	_error_notice.offer_report(func() -> void: _shell.report_bug("notice", lines, said))
	_error_notice.tell("Something went wrong in Brickworks. Report this, and what it was doing goes with it.")


## The connector, if made, put back as it was once somebody is in, and off
## when they leave: at every change of account, and once as it is made.
func _tell_connector_who() -> void:
	if _connector_made == null or not _viewing.is_empty():
		return
	if _account.signed_in() and not _connector_resumed:
		_connector_resumed = true
		_connector_made.resume()
	elif not _account.signed_in() and _account.state != Account.State.CHECKING:
		_connector_resumed = false
		if _connector_made.is_on():
			_connector_made.stop()
		# Whose connections they were is nobody's business here now.
		_connector_made.refresh_connections()


## How long after start the challenge's line is made and asked for.
const CHALLENGE_LINE_AFTER := 2.5


## Whether the challenge's line is still to be made here.
func _challenge_line_wanted() -> bool:
	if _challenge_line != null or not _viewing.is_empty() or _notices == null or not _built:
		return false
	# A probe's or a check's run (Outside.held) is never told the real
	# month's challenge, which would be over the model in every one of its
	# pictures while one is open: only a probe's own SharedModels is asked.
	return not (Outside.held() and _shared.get_script() == SharedModels)


## The challenge's line made a moment after the start, its script compiled
## on a worker first while the frames go on (Later.script_in_background):
## compiled in the frame it was made in, it held that frame 0.1 to 0.4 s in a
## browser at 2x, two seconds after the studio showed (startcost, 12-08).
func _make_challenge_line_soon() -> void:
	if not _challenge_line_wanted():
		return
	await _after_pick_warm()
	await Later.script_in_background(&"ChallengeLine", null)
	_make_challenge_line()


## Whether the first pick's warm-up is still to compile here what it compiles
## here (the marks' script: _warm_first_pick): set as the studio is built on
## the web, where it runs.
var _pick_warm_due: bool = false
## The most a compile on a worker waits for it ([method _after_pick_warm]).
const PICK_WARM_WAIT_MS := 20000


## Until the first pick's warm-up has compiled its scripts here, at most
## PICK_WARM_WAIT_MS: a worker's compile holds the scripts' cache while it
## runs, and a compile here waits for it whole. Render's on a worker, begun
## first, made the marks' 0.3 s compile a frame of 1.0 to 1.1 s at 2x in a
## browser (startcost, 12-08). Whatever is compiled on a worker after the
## start waits for this first.
func _after_pick_warm() -> void:
	var since: int = Time.get_ticks_msec()
	while _pick_warm_due and Time.get_ticks_msec() - since < PICK_WARM_WAIT_MS:
		await get_tree().process_frame


## The challenge's line (ChallengeLine), with the model's other notices: the
## month's challenge open now or this week's quick build, its rules ticked
## on the model; Publish to enter on it opens Share. Not in the viewer,
## which has no model of its own to enter.
func _make_challenge_line() -> void:
	if not _challenge_line_wanted():
		return
	_challenge_line = Later.make(&"ChallengeLine")
	_challenge_line.set("store", _store)
	_challenge_line.set("library", _library)
	_challenge_line.set("shared", _shared)
	_challenge_line.set("account", _account)
	_challenge_line.set("open_share", _share_wanted)
	_challenge_line.set("prompt_notice", _prompt_notice)
	_challenge_line.set("week_bar", _first_acts)
	_challenge_line.set("today_for_probe", challenge_today_for_probe)
	_challenge_line.set("stands", challenge_line_stands)
	if _phone != null:
		_challenge_line.set("for_a_finger", _for_a_finger)
	_challenge_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if _frame != null:
		# The studio's frame keeps the strip down (studio2, _show_notices), so
		# the line in it was a line of the bell's again, and pressed, in no
		# place shown: a line of the bell's list, its Rules a dialog over the
		# model as Account's and Share's are, in Full and in Simple (apphunt).
		# 440 is ChallengeLine.WIDE, a Later class this script never names.
		BwPanel.hold(self, tr("This month's challenge"), _challenge_line, 440.0)
	elif _chips_row != null:
		# On touch a chip of the row (_lay_chips), its words never cut.
		_challenge_line.set("lines", 1)
		_challenge_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_chips_row.add_child(_challenge_line)
		_challenge_line.visibility_changed.connect(_lay_chips_soon)
		_challenge_line.connect(&"words_changed", _lay_chips_soon)
	else:
		_notices.get_child(0).add_child(_challenge_line)
	if _share_panel_made != null:
		_share_panel_made.set("challenge_line", _challenge_line)
	_challenge_line.call("ask")


## What the challenge's line is about (ChallengeLine.about): the month's
## challenge open now or this week's quick build, {} for none or before the
## line is made. Its commands ask it (Shell: challenge, challenge_enter).
func challenge_about() -> Dictionary:
	if _challenge_line == null or not is_instance_valid(_challenge_line):
		return {}
	return _challenge_line.call("about")


## Tools › Challenge › This month's challenge…: its rules over the model, ticked on it,
## with Test it, Publish to enter and See the challenge (ChallengeLine). The
## command search had nothing for "challenge" (uxaudit5): it was only a line
## of the bell's, gone once read.
func open_challenge() -> void:
	if not challenge_about().is_empty():
		_challenge_line.call("open_now")


## A build watched live has ended (Together.watched_ended): where it got to
## kept as a version in the model's log, Share progress in the Share panel,
## when the model is shared; else said how to (PLAN row 6, buildlive).
func _keep_watched(watched: Dictionary) -> void:
	var peak: int = int(watched.get("peak", 0))
	var seen: String = "Nobody watched it" if peak == 0 else "1 person watched it" if peak == 1 \
		else "%d people watched it" % peak
	if _store.share_id.is_empty() or not _viewing.is_empty() or not _built:
		_bar.say("%s. Share progress keeps it as a version in the model's log." % seen)
		return
	_share_panel.open()
	_bar.say("%s. Sharing its progress as a version in the model's log." % seen)
	_share_panel.call("publish", true)


## File › Share…: the panel that publishes this model as the signed-in
## account and hands back its link.
func _share_wanted() -> void:
	if not (_viewing.is_empty() and _built):
		return
	# Signed out, Share is Share it: the link at once, listed nowhere, for a
	# model with parts and no link yet (uxfixW). Signed in, the panel's form.
	if _account != null and not _account.signed_in() and _store.share_id.is_empty() and _store.has_parts() \
			and not _share_panel.visible and bool(_share_panel.call("guest")):
		share_it()
		return
	_share_panel.open()


## Share it (the first build's end, the bell's offer at a model's first
## save; firstshare, growth1's PLAN § 2: not one of 40 people had ever shared
## a model): the Share panel opened on the model and, while it has no link,
## published by link in the same press, not listed (the gallery is the
## person's to choose in the panel), so the link stands with Copy link and
## See its page as soon as it answers. Signed out, the panel's own door asks
## for the account, saying what for (SharePanel: Sign in to publish).
func share_it() -> void:
	if not _viewing.is_empty() or not _built:
		return
	if not _share_panel.visible:
		_share_panel.open()
	# Signed out, an unlisted link from this browser in the same press
	# (uxfixW: SharePanel.guest); the deployment without it asks for the account.
	if _store.share_id.is_empty() and _account != null \
			and (_account.signed_in() or bool(_share_panel.call("guest"))):
		_share_panel.call("publish")


## Put it in the village (the first build's end; village, community1's item
## 1): the house published by link to the person's account, as Share it
## publishes it (SharePanel.make_link, the panel left closed), then placed on
## the next plot of the one shared village (api/_village.js). Signed out, the
## door first, saying what for (Account.ask_for "village"); once they are in,
## the house goes up and is placed in the same press. {ok, plot, page,
## founder} once it is in; {ok: false, why} with the words why not, why ""
## for Not now at the door.
func village_it() -> Dictionary:
	if not _viewing.is_empty() or not _built or _account == null or _shared == null:
		return {"ok": false, "why": tr("Brickworks cannot put it in the village just now.")}
	if not await _account.ask_for("village"):
		return {"ok": false, "why": ""}
	var model: int = _store.model_now()
	var link: String = str(await _share_panel.call("make_link"))
	if _store.model_now() != model:
		return {"ok": false, "why": tr("Another model was opened meanwhile: open your house, then press it again.")}
	if link.is_empty() or _store.share_id.is_empty():
		var trouble: String = str(_share_panel.call("trouble"))
		return {"ok": false, "why": trouble if not trouble.is_empty()
			else tr("It could not be published just now. Press Put it in the village again in a minute.")}
	var token: String = await _account.access_token()
	var answer: Dictionary = await _shared.village_place(token, _store.share_id)
	var body: Variant = answer.get("body")
	if int(answer.get("code", 0)) in [200, 201] and body is Dictionary and int((body as Dictionary).get("plot", 0)) > 0:
		var said: Dictionary = body
		# The name the plot shows (the profile's), "" for none: a new account
		# has none, and the card asks it then (FirstBuild, uxaudit13 #3).
		return {"ok": true, "plot": int(said["plot"]), "page": str(said.get("page", "")),
			"founder": int(said["founder"]) if said.get("founder") is float or said.get("founder") is int else 0,
			"again": bool(said.get("again", false)), "by": str(said["by"]) if said.get("by") is String else ""}
	return {"ok": false, "why": SharedModels.trouble(answer,
		tr("Brickworks could not put it in the village just now. Press it again in a minute."))}


## A model's first save, offered Share it once, in the bell's list: never
## over the model (docs/STUDIO_LAYOUT.md) and never in the way. Not for a
## model with a link already, nor while Build your first model runs, whose
## end card offers it in place. Signed out, the account instead, once on
## this device ([method _offer_keep]).
func _offer_share(name: String) -> void:
	# A person's own Save: their models are theirs to have the browser keep.
	if not _store.keeping_by_name and bool(ShellPrefs.value(KEPT_ONLY)):
		ShellPrefs.put(KEPT_ONLY, false)
	if not _viewing.is_empty() or (_shell.first_build != null and _shell.first_build.guiding()):
		return
	if _offer_keep():
		return
	if not _store.first_save or not _store.share_id.is_empty():
		return
	# A build the studio kept by a name (KeepByName) is offered Share it once
	# on this device, as a guest's keep offer is: the second and third builds
	# it keeps bring nothing to the bell (the lead, 12-11: once a person).
	if _store.keeping_by_name:
		if bool(ShellPrefs.value(KEPT_SHARE_OFFERED)):
			return
		ShellPrefs.put(KEPT_SHARE_OFFERED, true)
	# The model it names, kept with it: pressed once another model is open
	# (another tab, File, Open), it shares nothing and says so, never the
	# model open then under this one's offer.
	var offered: int = _store.model_now()
	var share_act: Callable = func() -> void:
		if _store.model_now() != offered:
			_bar.say(tr("“%s” is not the model open now: open it, then Share.") % name)
			return
		share_it()
	Notices.post("share_offer", tr("“%s” is saved. Share it with a link?") % name, tr("Share it"),
		share_act, tr("Anyone can open the link, with no account."), "share")
	_phone_offer("share_offer", tr("Saved. Tap to share it with a link"), share_act)


## Whether the studio may keep the person's unnamed build by a name now
## (KeepByName): a person's own run (never a command line's or a probe's,
## whose store keeps nothing, nor a check's that asked for the quiet start,
## quiet_check), their own model and not an example, a
## shared model's viewer, Build your first model (which names its own), a
## Build together session (the model is everybody's there), a sign-in
## screen, a question up or parts held in hand. [param left]: the window is
## being left (KeepByName's look at a focus out), the one time the guide's
## house is kept while its Save card is up: a stranger who leaves there keeps
## it (uxaudit10 #1), and one who stays is asked by the card alone, which a
## keep at a pause turned into the end card under their hand (uxaudit11 #8).
func keep_wanted(left: bool = false) -> bool:
	if not keep_for_probe and (not _store.keeps or quiet_check()):
		return false
	if not _built or not _viewing.is_empty() or _store.read_only or _store.example or _gated():
		return false
	# A model that is a file of the person's (ModelBar.disk) is theirs, and its
	# Save writes that file: never kept by a name of the studio's beside it.
	# "My first house.ldr" opened from Files is the guide's house by its name,
	# so it was kept as "My first house 2", and its tab came back so called
	# (desktopwalk2 L2).
	if _bar != null and _bar.disk != null:
		return false
	# The guide's house is kept once the guide is left or ended, or on its Save
	# card as the window is left (uxaudit10 #1); never under the guide's hands
	# before, and never at a pause on the Save card, whose own Save keeps it.
	if _shell == null or (_shell.first_build != null and _shell.first_build.is_running()
			and (_shell.first_build.lesson != "save" or not left)):
		return false
	if _together_made != null and bool(_together_made.get("live")):
		return false
	return Working.asking == 0 and (_builder == null or not _builder.holds_lift())


## Said once the studio kept the build by a name: where, in the status line,
## quietly. The first save's one offer follows in the bell (_offer_share).
func say_kept(name: String) -> void:
	_bar.say((tr("Kept as “%s” on this device") if OS.has_feature("web")
		else tr("Kept as “%s” on this computer")) % name)
	# The device's first saved model, and the studio's: the browser is not
	# asked to keep storage at the next start for it (KEPT_ONLY).
	if _store.list_saved().size() == 1:
		ShellPrefs.put(KEPT_ONLY, true)


## Whether every saved model on this device so far is one the studio kept
## by a name; a person's own Save makes it false ([method _offer_share]).
const KEPT_ONLY := "kept_only"


## The preference that keeps that a guest was offered the account once.
const KEEP_OFFERED := "keep_offered"
## And that a build the studio kept was offered Share it once.
const KEPT_SHARE_OFFERED := "kept_share_offered"


## Whether somebody is building with no account on a deployment that has
## accounts, in front of the window (the door is made): a guest
## (trystudio), whose first save is offered the account, and who is never
## shown the storage warning before it (StorageOffer: signed in only).
func _guest() -> bool:
	return _gate != null and _account != null and _account.known() and not _account.signed_in() \
		and _account.state != Account.State.NOT_NEEDED


## A guest's first save on this device (the studio is anybody's,
## trystudio): offered the account once, in the bell's list, an offer and
## never a block ("Saved on this device. Sign in to keep it on every device"),
## its Sign in the door (Account.ask_for "keep"). The storage warning's
## place for a guest too: nothing before the first save, then this one line,
## with Download a copy only where the browser would not agree to keep the
## models ([method _post_keep_offer]). Signed in, what was saved here goes up
## by the account's own sync (CloudModels). True when it was offered, or is
## for a guest offered before: Share it is not offered to somebody with no
## account to publish with.
func _offer_keep() -> bool:
	if not _guest():
		return false
	if bool(ShellPrefs.value(KEEP_OFFERED)):
		return true
	ShellPrefs.put(KEEP_OFFERED, true)
	_post_keep_offer()
	return true


## Whether the offer was last posted with Download a copy (the browser said
## it would not keep the models): posted again once when that comes to be.
var _keep_offer_risk: bool = false


## The guest's offer, in the bell: Sign in, and Download a copy where the
## browser may clear the models (StorageKeep.at_risk), said in the line
## under it.
func _post_keep_offer() -> void:
	_keep_offer_risk = StorageKeep.at_risk()
	Notices.post("keep_offer", tr("Saved on this device. Sign in to keep it on every device"),
		tr("Sign in"), func() -> void: _account.ask_for("keep"),
		tr("This browser may clear it when it runs short of space.") if _keep_offer_risk
		else tr("Building needs no account: nothing here is lost if you never do."), "share",
		false, false, tr("Download a copy") if _keep_offer_risk else "",
		(func() -> void: await _exports.all_models()) if _keep_offer_risk else Callable())
	# Posted again when the browser's answer changes (the Download a copy
	# line): on a phone's status line only the first time.
	if not _phone_kept_offered:
		_phone_kept_offered = true
		_phone_offer("keep_offer", tr("Saved here. Tap to sign in and keep it everywhere"),
			func() -> void: _account.ask_for("keep"))


var _phone_kept_offered: bool = false


## On a phone or a tablet, the warning that this browser may clear the
## models is one short line, never the strip's seven lines and three buttons
## over the model, under every sheet opened after it (uxaudit11 #10): the
## bell's line with both downloads and, the first time on this device, the
## phone's status line a while, a tap downloading them. At a later start the
## bell's line alone, read.
func _storage_to_bell() -> void:
	if _storage_belled or not ModelStore.any_saved() or StorageKeep.short_warning().is_empty():
		return
	_storage_belled = true
	var first: bool = not bool(ShellPrefs.value("storage_warned"))
	ShellPrefs.put("storage_warned", true)
	var said: String = tr(StorageKeep.short_warning())
	var download: Callable = func() -> void: await _exports.all_models()
	Notices.post("storage", said, tr("Download my models"), download, "", "", not first, false, "", Callable(),
		[[tr("This one for Studio"), func() -> void: await _exports.studio_io()]])
	if first:
		_phone_offer("storage", said, download)


## Whether this run has said the storage warning in the bell (_storage_to_bell).
var _storage_belled: bool = false


## The browser's copy of the person's files failing to save, [param why]
## (the engine's error after it saved again; empty once a save went
## through): a line in the bell with both downloads while it stands, the
## error in the log for Send feedback, and the line taken away after.
func _say_save_failing(why: String) -> void:
	if why == _save_failing_said:
		return
	_save_failing_said = why
	if why.is_empty():
		Notices.drop("save_failing")
		return
	push_warning("The browser did not save this tab's files: %s" % why)
	Notices.post("save_failing", tr("Your browser is not keeping your latest changes. Brickworks keeps trying."),
		tr("Download my models"), func() -> void: await _exports.all_models(), "", "", false, false, "", Callable(),
		[[tr("This one for Studio"), func() -> void: await _exports.studio_io()]])


## What _say_save_failing last said: empty while saves go through.
var _save_failing_said: String = ""


## The share of the window the notices strip over the model covers now, 0
## to 1: 0 while it is down (under the studio's frame, always).
func _strip_share() -> float:
	if _notices == null or not _notices.is_visible_in_tree():
		return 0.0
	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	var covered: Rect2 = _notices.get_global_rect().intersection(screen)
	return snappedf(covered.get_area() / maxf(screen.get_area(), 1.0), 0.001)


## The bell's line where there is no bell: a phone's top bar has none, so
## the offer stands on its status line a while and a tap does it
## (PhoneShell.offer, loop1). Posted where the bell's line is, so once as
## that is. On a desk the bell is the place, and nothing more. Done from
## the line, the bell's line [param id] goes with it.
func _phone_offer(id: String, words: String, act: Callable) -> void:
	if _phone != null and Phone.on() and _phone.has_method("offer"):
		_phone.call("offer", words, func() -> void:
			Notices.drop(id)
			act.call())

## Turn this run into a shared model's viewer (/app?view=<id>).
##
## The builder's bars, panels and tools go out of sight, the viewer's own
## bar takes their place. What keeps it read-only is not what is hidden but
## what refuses: Shell.can runs only the commands in Shell.LOOKING, from a
## menu, a button or a key; the mouse and the keys go to _view_input and
## _looking_key, which only look; the store writes nothing
## (ModelStore.read_only, the autosave and every save); parts the model
## carries are built for this visit only (CustomParts.keeps); the layout
## is neither read nor written (ShellPrefs.frozen); the account is never
## read, renewed or written (Account.keeps), and the connector never starts.
func _enter_view() -> void:
	_shell.read_only = true
	# Somebody else's steps, to step through and not to change.
	_steps.editable = false
	# What moves is taken hold of and played with (_play_press), but only
	# once the model is up, its steps worked out and its lattice told of its
	# parts: the grab's reading of the joints waits till then (_ready_play),
	# off this thread where there are threads. Read as the model opened, on
	# 4,000 parts of a slowed phone it was 260 to 460 ms of a frame every
	# half second with the handles (now found only when a page asks), and a
	# page turned in such a frame waited for it (share_steps_flow --trace).
	# What a drag says goes in the viewer's own pill, and what it changes is
	# this visit's alone: the store writes nothing, and Reset undoes it.
	if _grab_drag != null:
		Wake.off(_grab_drag)
		_grab_drag.say = _play_says
		_grab_drag.edited = _played
		_grab_drag.show_marks = false
	# The lattice is told of the parts once the model is up (what is under
	# a pointer is all it is for here): over a second of a slowed phone's
	# way to the first step on 4,000 parts.
	_store.lattice_later = true
	var column: Control = _bar.get_parent()
	# The header stays, as it is in every mode (AppHeader, the owner
	# 2026-11-23: Build it "opens the view of the app that doesnt have the
	# brickworks logo in the header"): plain, the mark, Menu and Account,
	# Account the site's settings since nobody's account is read here. The
	# viewer's own bar goes under it.
	_bar.set_plain(true)
	_bar.visiting = true
	# The status bar too: what it holds is the builder's (the tool's hint,
	# the snap, the selection), and the viewer says its own things.
	# The viewer never asks to seat parts: it changes nothing of the model.
	if _seat_offer != null:
		_seat_offer.asks = false
		_seat_offer.dismiss()
	for hidden: Control in [_shell._toolbar, _shell.inspector, _shell.outliner,
			_shell.banner, _bin_dock, _props_dock, _chat_dock, _tools]:
		if hidden != null:
			hidden.visible = false
	# The studio's frame, mounted before this: its rail and tool bars too.
	if _frame != null:
		_frame.set("viewing", true)
	# ...but not what the app is busy with (Working): the timeline of a big
	# model takes a while to work out here too.
	_shell.status.only_the_work()
	# On a phone, two fingers turn and pinch the model, as in the studio
	# (_dress_for_phone): the view cube's buttons were 13 points across in
	# a corner of the model (ux15).
	if Phone.on() and not Phone.wide():
		_gizmo.visible = false
	# The strip of editing keys, and the room kept for it.
	if _hint != null:
		(_hint.get_parent() as Control).visible = false
	_share_view = Later.make(&"ShareView")
	$HUD.add_child(_share_view)
	_share_view.put_bar_in(column, _bar)
	_share_view.steps_wanted.connect(_toggle_steps)
	# The viewer's Booklet is "to read or print", and the viewer has no
	# Booklet workspace to read it in: in a browser it opens the booklet in a
	# tab of its own, as it did. The studio's Print draws it into a hidden
	# frame and prints (uxfixH), which here gave a visitor a printer's dialog
	# and nothing to read, on a phone too (share_flow, reds7).
	_share_view.booklet_wanted.connect(booklet_to.bind("tab"))
	_share_view.parts_wanted.connect(_toggle_parts)
	_share_view.copy_wanted.connect(_open_copy)
	_share_view.build_wanted.connect(func() -> void:
		if _party_dealt():
			_party_build()
		else:
			_enter_build())
	# A changed model's step, offered to a builder who had got past it.
	_share_view.build_from.connect(func(page: int) -> void: _enter_build(page))
	_share_view.newest_wanted.connect(_open_newest)
	_share_view.reset_wanted.connect(_play_reset)
	_share_view.motion_wanted.connect(_play_motion)
	_party_connect()
	# The big Build it of a phone sits above the timeline, from its first
	# frame. The timeline comes once the steps are worked out, after Build
	# it is up, and Build it rose the timeline's height then, under a finger
	# meant for it (builds_flow on m177's preview, 2026-10-26). So the floor
	# is where the timeline's top is or will be, worked out from the foot of
	# the window: the status bar, which says only the work here, is up while
	# the steps are worked out and goes as the timeline comes, and the
	# timeline's own rectangle is laid out only the frame after it is shown.
	# In whole units, as the columns lay out what they hold: in fractions,
	# a tablet's was a point higher than the timeline put it.
	_share_view.floor_at = func() -> float:
		var coming: bool = not _view_phases.has("steps") or _steps.is_starting()
		if not coming and not _steps.is_visible_in_tree():
			return _share_view.size.y
		var middle: Control = _steps.get_parent_control()
		var bottom: float = floorf(_share_view.size.y)
		for n: int in range(_steps.get_index() + 1, middle.get_child_count()):
			var below: Control = middle.get_child(n) as Control
			if below != null and below.visible:
				bottom -= floorf(below.get_combined_minimum_size().y)
		return bottom - floorf(_steps.get_combined_minimum_size().y)
	_share_view.loading()
	_build_mode = Later.make(&"BuildMode")
	_build_mode.thumbnails = _thumbnails
	_add_to_hud(_build_mode)
	# Under the header, which stays over the step player as over every mode.
	_under_header(_build_mode)
	_build_mode.next_wanted.connect(_build_next)
	_build_mode.back_wanted.connect(_build_back)
	# A part at a time or the step whole, chosen on the page: the step it is
	# on, from its first part.
	_build_mode.by_part_changed.connect(func(_on: bool) -> void: _build_go(_build_page))
	_build_mode.close_wanted.connect(_leave_build)
	_build_mode.page_wanted.connect(_build_go)
	# "Where does this go?" (partstep): what it reads a photo's part against,
	# and the page it goes to with the part's place lit.
	_build_mode.set("world", _world)
	_build_mode.set("library", _library)
	_build_mode.place_wanted.connect(_build_place)
	# Build along: the next part still to find, lit where it goes on.
	_build_mode.connect(&"light_wanted", _build_light)
	# Show your build (makes): the step player's last step and the viewer's
	# timeline at its end, a card each, sent from here.
	for card: Control in _make_cards():
		card.connect(&"post_wanted", _post_make.bind(card))
		card.connect(&"page_wanted", func(url: String) -> void: Outside.open_link(url))
	for view: StepComments in [_share_view.comments, _build_mode.comments]:
		view.opened.connect(_comments_opened)
		view.send_wanted.connect(_send_comment.bind(view))
		view.page_wanted.connect(func() -> void:
			Outside.open_link(SharedModels.link_for(_viewing) + "#comments"))
	# A comment on a part's line turns the viewer to its part, lit until
	# the timeline moves (the step player's pages show their own).
	_share_view.comments.pin_pressed.connect(func(one: Dictionary) -> void:
		if _part_pins != null:
			_part_pins.show_pin(one))
	# The viewer's count is for the step the timeline is on.
	_steps.reveal_upto.connect(func(_order: PackedInt64Array, _count: int, _key: int) -> void:
		_share_view.comments.set_step(_timeline_page()))
	_steps.closed.connect(func() -> void: _share_view.comments.set_step(0))
	# Stepped, the step's new parts outlined and in view, as the step player
	# shows its page; moved any other way, they are let go.
	_steps.stepped.connect(_light_step)
	_camera.frame_turned.connect(_turn_with_view)
	_steps.reveal_upto.connect(func(_order: PackedInt64Array, _count: int, _key: int) -> void:
		_unlight_step())
	_steps.reveal.connect(func(_ids: Dictionary) -> void: _unlight_step())
	_steps.closed.connect(_unlight_step)
	if OS.has_feature("web"):
		_add_frame_probes()
	_build_outline = SelectionOutline.new()
	_build_outline.world = _world
	_build_outline.library = _library
	_build_outline.width = 3.0
	add_child(_build_outline)
	# A step scrubbed shows and hides parts under a pointer that has not moved.
	_steps.reveal.connect(func(_ids: Dictionary) -> void:
		_hovered_from = Vector2(-1, -1))
	# The viewer's timeline stepped onto its last step: built, along it.
	_steps.stepped_to_end.connect(_count_built)
	# ...and Show your build's card just above it; moved back off the end,
	# put away (makes).
	_steps.stepped_to_end.connect(func() -> void:
		_share_view.call("show_end", true)
		_offer_make())
	_steps.reveal_upto.connect(func(_order: PackedInt64Array, _count: int, _key: int) -> void:
		_viewer_left_end())
	_steps.reveal.connect(func(_ids: Dictionary) -> void: _viewer_left_end())
	_steps.closed.connect(func() -> void: _share_view.call("show_end", false))


## Whether the viewer's timeline has a step's new parts outlined.
var _step_lit: bool = false


## The viewer's timeline stepped (Next, Back, the arrow keys): the step's new
## parts outlined, and the view turned and framed on them, as the step player
## shows that page (_build_go). The timeline only showed more or less of the
## model as it stood in the view, and step 248 of a castle, six plates in its
## courtyard, was behind its walls (walk180 W4). Studio and LEGO Builder
## frame and highlight each step.
func _light_step() -> void:
	_unlight_step()
	var at: Instructions.Step = _steps.current_step()
	if at == null or (_build_mode != null and _build_mode.is_open()) or _steps.steps().is_empty():
		return
	# The pages of the steps showing: the timeline's own, unless it has
	# worked them out again since (the author's steps, or the build order).
	if _build_pages == null or _build_pages.steps != _steps.steps():
		_make_build_pages(_steps.steps())
	var page: int = _build_pages.steps.find(at) + 1
	if page < 1:
		return
	_build_outline.show_selection(_build_pages.fresh(page))
	_step_lit = true
	var view: Dictionary = _build_pages.view(page)
	_camera.look_from(view["from"], view["up"])
	_camera.frame(view["box"], 1.0)


func _unlight_step() -> void:
	if not _step_lit:
		return
	_step_lit = false
	# A step its booklet page turns over let go: the model the right way up
	# again, seen from the same side.
	if _camera.is_turned() and not (_build_mode != null and _build_mode.is_open()):
		_camera.upright()
	if _build_mode == null or not _build_mode.is_open():
		_build_outline.show_selection({})


## The lights and the sky turned with the view where Build it turns the
## model (CadCamera.frame_turned), as the booklet turns its lights with a
## model it draws turned over (BookletStudio._aim): the underside, up on the
## screen, lit as a top is. And the floor put aside while it is turned,
## its grid, its shadow and its plates: the model is lifted off it to be
## turned over, and the booklet draws none. Seen from under the model, a
## baseplate covered all of it.
func _turn_with_view(frame: Basis) -> void:
	if _upright_lights.is_empty():
		for light: DirectionalLight3D in _rig_lights():
			_upright_lights[light] = light.basis
	for light: DirectionalLight3D in _upright_lights:
		light.basis = frame * (_upright_lights[light] as Basis)
	_look().sky_rotation = frame.get_euler()
	var turned: bool = frame != Basis.IDENTITY
	if turned != _floor_aside:
		_floor_aside = turned
		if _floor != null:
			_floor.visible = not turned
		for drawn: Node3D in _world.batches_only_of(_store.scenery):
			drawn.visible = not turned
	if not turned:
		_upright_lights.clear()


## The rig's lights as they stand for the model upright, while the view is
## turned ([method _turn_with_view]); and whether the floor is put aside.
var _upright_lights: Dictionary = {}
var _floor_aside: bool = false


## The timeline's bricks on screen, as a set: the history's, and the end's
## ({}, the whole model as it was, hidden parts hidden).
func _steps_revealed(ids: Dictionary) -> void:
	# What the timeline has not put on yet is passed through by the
	# pointer, as it is by the eye: a click on the step showing took
	# the invisible part above it, and moving that a step moved the
	# wrong one.
	var ahead: Dictionary = {}
	if not ids.is_empty():
		for brick: BrickWorld.Brick in _world.bricks():
			if not ids.has(brick.id):
				ahead[brick.id] = true
	_ahead_key = -1
	_builder.lattice.ahead = ahead
	# ...nor is it selected: a step back lets go of what it takes off.
	if _builder.keep_shown() > 0:
		_say_selected(_builder.selection.size(), _said_whole)
	if ids.is_empty() and _verbs != null:
		_verbs.apply_hidden()
	else:
		_world.show_only(ids)


## The studio's timeline stepped (Next, Back, a step's cell, a step found):
## the view framed on what the step adds and what it stands on, from the way
## it looks now. Step 1 of the corner shop was one 1×1 on a 32×32 plate seen
## from across the room, as the whole model had been framed (uxaudit7 #7).
## Play and a drag along the timeline leave the view be: they look at the
## whole. The viewer turns as the booklet does (_light_step), the studio keeps
## the builder's way round.
func _frame_step() -> void:
	if not _viewing.is_empty() or _layer == &"simple" or _camera.is_held():
		return
	var box: AABB = step_box(_steps.current_step())
	if box.size.length_squared() <= 0.0:
		return
	_camera.frame(box)
	_step_framed = true


## The view framed on a step ([method _frame_step]) and the timeline shut: the
## whole model back in view, from the same way round.
func _frame_whole_after_steps() -> void:
	if not _step_framed:
		return
	_step_framed = false
	if _viewing.is_empty() and not _camera.is_held():
		_camera.frame(_built_bounds())


## The view is on a step of the timeline's, not the whole model.
var _step_framed: bool = false


## What [param at] adds and what it stands on and goes beside: the parts up
## on the timeline (the plate under them too) within a fifth of the whole
## model across of the new ones, as the step player frames a page
## (BuildSteps.view), never less than the new parts. Empty for no step.
func step_box(at: Instructions.Step) -> AABB:
	if at == null:
		return AABB()
	var ids: Array = Array(at.brick_ids)
	for copy: PackedInt64Array in at.copies:
		ids.append_array(Array(copy))
	var fresh := AABB()
	var any: bool = false
	for brick_id: Variant in ids:
		var brick: BrickWorld.Brick = _world.get_brick(int(brick_id))
		var part: Lbm.PartMesh = _library.mesh_for(brick.part_id) if brick != null else null
		if part == null:
			continue
		var one: AABB = (brick.transform * part.bounds).abs()
		fresh = one if not any else fresh.merge(one)
		any = true
	if not any:
		return AABB()
	var whole: AABB = _camera_box()
	for brick_id: Variant in _store.scenery:
		var plate: BrickWorld.Brick = _world.get_brick(int(brick_id))
		var mesh: Lbm.PartMesh = _library.mesh_for(plate.part_id) if plate != null else null
		if mesh != null:
			whole = whole.merge((plate.transform * mesh.bounds).abs())
	# A fifth of the model across, and never less than the new parts' own
	# size again on each side: framed on them alone, step 1 was its 1×1
	# filling the view with nothing round it to say where it goes.
	var reach: float = maxf(whole.size.length() * BuildSteps.CLOSE_BELOW,
		fresh.size.length() * STEP_ROOM)
	var near: AABB = fresh.grow(maxf(reach - fresh.size.length(), 0.0) * 0.5)
	# What is up on the timeline inside that reach: what the step stands on
	# and beside, not the empty air where later steps go.
	var box: AABB = fresh
	for brick: BrickWorld.Brick in _world.bricks():
		if _ahead.has(brick.id) or brick.hidden:
			continue
		var part: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if part == null:
			continue
		var cut: AABB = (brick.transform * part.bounds).abs().intersection(near)
		if cut.has_volume():
			box = box.merge(cut)
	# Never tighter across than that reach, at the step's foot: what it stands
	# on may not be up yet (the corner shop's first step is a 1×1 that comes
	# before its plate), and the ground round it says where it goes. Low on
	# the model, down to the floor.
	# Never past the whole model's own footprint: a big step's reach is three
	# times its size, and 346-2's step 5 came out a ninth of the view.
	var foot: float = whole.position.y if fresh.position.y - whole.position.y <= ON_THE_FLOOR \
		else box.position.y
	var low := Vector2(maxf(near.position.x, whole.position.x), maxf(near.position.z, whole.position.z))
	var high := Vector2(minf(near.end.x, whole.end.x), minf(near.end.z, whole.end.z))
	if high.x > low.x and high.y > low.y:
		box = box.merge(AABB(Vector3(low.x, foot, low.y), Vector3(high.x - low.x, 0.0, high.y - low.y)))
	return box


## How far across a step's frame reaches at least, as a share of its new
## parts' own size ([method step_box]).
const STEP_ROOM := 3.0
## How far over the model's foot a step's new parts may begin and still stand
## on its floor, in LDU: two bricks' height.
const ON_THE_FLOOR := 48.0


## The timeline's bricks on screen as a count of its order (StepsBar.
## reveal_upto): a count raised or lowered in each batch, and the parts
## not yet put on, which the pointer passes through, changed by the step's
## own parts rather than gathered again from the whole model.
func _steps_revealed_upto(order: PackedInt64Array, count: int, key: int) -> void:
	_hovered_from = Vector2(-1, -1)
	if not _world.reveal_upto(order, count, key):
		# Under a cut or x-ray, which the world draws only from a set.
		var showing: Dictionary = _store.scenery.duplicate()
		for n: int in count:
			showing[order[n]] = true
		_steps_revealed(showing)
		return
	# The parts this step put on or took off, when the order is the one the
	# last step had: all keep_shown looks at (stepreview F3). Another order,
	# the whole selection.
	var changed: Variant = null
	if key != _ahead_key:
		_ahead_key = key
		_ahead = {}
		for n: int in range(count, order.size()):
			_ahead[order[n]] = true
	else:
		var flipped := PackedInt64Array()
		for n: int in range(mini(count, _ahead_count), maxi(count, _ahead_count)):
			flipped.append(order[n])
			if n >= count:
				_ahead[order[n]] = true
			else:
				_ahead.erase(order[n])
		changed = flipped
	_ahead_count = count
	_builder.lattice.ahead = _ahead
	# A selection holds only what the step shows (Builder.shown_only): a step
	# back lets go of the parts it takes off, and the line says what is
	# selected now (stepreview F7).
	if _builder.keep_shown(changed) > 0:
		_say_selected(_builder.selection.size(), _said_whole)
	# What the world's rebuild said before, when a step was a rebuild: a
	# selection's outline round what is on show, and what is under a still
	# pointer.
	if not _builder.selection.is_empty():
		_outline.show_selection(_builder.selection)
	_look_under_again()


## The parts the timeline has not put on yet, kept from step to step: the
## order's key they are for, and the count they start at.
var _ahead: Dictionary = {}
var _ahead_key: int = -1
var _ahead_count: int = 0
## The sub-assembly the selection was all of when it last changed (""
## for none), which a step's line names again ([method _say_selected]).
var _said_whole: String = ""


## The line for [param count] selected, all of [param whole] at this level
## ("" for no one sub-assembly): its name, and at a step of the timeline how
## many of its parts are on. Said again at a step that changes the
## selection, counted from the kept index, so a step never reads the whole
## selection again: "72 of its 149 parts on" stayed after a step on put 86
## on (stepreview F7).
func _say_selected(count: int, whole: String) -> void:
	var of_all: int = _verbs.assemblies.bricks_under(whole).size() \
		if not whole.is_empty() and _builder.at_a_step() and _verbs != null \
			and _verbs.assemblies != null else 0
	if count == 0:
		_bar.say_fact("")
	elif of_all > count:
		_bar.say_hint("%s selected, %d of its %d parts on at this step"
			% [Assemblies.label(whole), count, of_all])
	elif not whole.is_empty():
		# A click took a sub-assembly whole: which, and the way to one
		# of its parts, as a phone's line says (PhoneShell.hint, in a
		# finger's words: hold, then Edit inside; a phone's double tap
		# turns, so it is left to say it, never "double-tap"). "149
		# selected — … C paints" at a set's fifth step, its house taken
		# whole, said neither, and a colour then painted 149 parts
		# (appwalk).
		_bar.say_hint("%s selected, %d parts — double-click edits inside a sub-assembly"
			% [Assemblies.label(whole), count])
	else:
		# A fact, no news: the line along the foot shows the count, and the
		# keys are the ? sheet's and the tooltips'. A toast at every click
		# said "1 selected — Ctrl-C copies, X moves, R turns, C paints,
		# Delete removes" over the model (owner 12-06: panels and notices
		# "inconsistent and ugly"; step 6 of docs/APP_DESIGN_SYSTEM.md).
		_bar.say_fact("%d selected" % count)


## The longest a frame took, ms (Performance.TIME_PROCESS, the most of the
## last second's frames, their drawing too), from the frame after the one the
## model's parts were all here in (which opened it again) until 3 s after a
## link's motion moves, and the last phase before it: the phases' "longest".
func _view_longest() -> void:
	if not _view_phases.has("parts") or Engine.get_process_frames() <= int(_view_phases["frames"]["parts"][0]) + 1 \
			or (_view_phases.has("moving") and Time.get_ticks_msec() - _view_began > int(_view_phases["moving"]) + 3000):
		return
	var took: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var was: Array = _view_phases.get("longest", [0.0, ""])
	if took > float(was[0]):
		var last: String = ""
		for phase: String in ["parts", "registered", "read", "shapes", "pressed", "moving"]:
			if _view_phases.has(phase):
				last = phase
		_view_phases["longest"] = [snappedf(took, 0.1), last]


## The frame a viewer's phase came in, and the frames drawn by then: its
## phases' "frames", so a page can tell work paced a frame at a time. On the
## web, and when by the page's own clock (performance.now), its "page": a
## check times the page's own work between two phases by the frames it ran
## then (tools/web/play_flow.mjs), not by a clock a loaded box stretches.
func _view_frame(phase: String) -> void:
	if not _view_phases.has("frames"):
		_view_phases["frames"] = {}
	_view_phases["frames"][phase] = [Engine.get_process_frames(), Engine.get_frames_drawn()]
	if OS.has_feature("web"):
		if not _view_phases.has("page"):
			_view_phases["page"] = {}
		_view_phases["page"][phase] = snappedf(float(JavaScriptBridge.eval("performance.now()", true)), 0.1)


## Fetch the shared model and open it, read-only.
func _view_shared() -> void:
	# The viewer's open, carried past the fetch (open_text_fetched).
	var by: Builder.Intent = Builder.carry()
	_share_view.loading()
	# Opened again (the newest version, Try again): nothing is played with
	# until its joints are read for it.
	_play_stop()
	var began: int = Time.get_ticks_msec()
	_view_began = began
	_view_phases = {}
	var answer: Dictionary = await _shared.fetch(_viewing, _viewing_version)
	_view_phases["fetched"] = Time.get_ticks_msec() - began
	var code: int = int(answer["code"])
	if code == 404 and _viewing_version > 0 and answer["body"] is Dictionary \
			and int((answer["body"] as Dictionary).get("newest", 0)) > 0:
		_share_view.gone("There is no version %d of this model" % _viewing_version,
			str((answer["body"] as Dictionary).get("error", "")))
		_show_name("There is no version %d of this model" % _viewing_version)
		_set_address("/m/%s/v/%d" % [_viewing, _viewing_version])
		return
	if code == 410 or code == 404:
		var title: String = ("This model is no longer shared" if code == 410
			else "There is no model at this link")
		_share_view.gone(title, ("Whoever shared it has taken it down. If they share "
			+ "it again, this link will work again.") if code == 410
			else "The link may be mistyped, or cut short.")
		_show_name(title)
		_set_address("/m/" + _viewing)
		return
	if code != 200 or not answer["body"] is Dictionary:
		_share_view.failed(SharedModels.trouble(answer,
			"Brickworks did not answer as it should. Try again in a minute."), _view_shared)
		return
	var shared: Dictionary = answer["body"]
	# Every lot's picture of it, drawn once by the server: asked for when
	# Build it or the steps first lay its parts (LotPictures.want), at once
	# where the page fetched it for a link that opens Build it.
	LotPictures.offer(shared, _thumbnails)
	var name: String = str(shared.get("name", "A shared model"))
	var author: String = str(shared["author"]) if shared.get("author") is String else ""
	var result: Dictionary = await _store.open_text_fetched(by, str(shared.get("model", "")), name)
	if not str(result["error"]).is_empty():
		_share_view.failed("It could not be opened here: %s." % result["error"], _view_shared)
		return
	_view_phases["opened"] = Time.get_ticks_msec() - began
	_view_phases["open"] = _store.open_phases.duplicate()
	_store.title = name
	_store.share_id = ""
	_share_view.show_model(name, author, int(shared.get("parts", 0)), str(shared.get("url", "")),
		shared["remixed_from"] if shared.get("remixed_from") is Dictionary else {})
	# Which version it is, and what changed in it; an older one keeps its
	# own address.
	_view_version = maxi(int(shared.get("version", 1)), 1)
	_view_newest = maxi(int(shared.get("newest", _view_version)), _view_version)
	_view_versions = shared["versions"] if shared.get("versions") is Array else []
	var said: String = ""
	for one: Variant in _view_versions:
		if one is Dictionary and int((one as Dictionary).get("n", 0)) == _view_version:
			said = str((one as Dictionary).get("said", ""))
	_share_view.show_version(_view_version, _view_newest, said)
	# Marked Tested, when this version passed the app's four tests.
	_share_view.show_tested(shared["tested"] if shared.get("tested") is Dictionary else {})
	# How many have built it, and whether this device is one of them.
	var builds: Variant = shared.get("builds")
	_built_said = {"sent": 0, "counted": SharedModels.built_counted(_viewing),
		"builds": int(builds) if builds is float or builds is int else -1}
	_share_view.built = _built_said
	_share_view.show_builds(int(_built_said["builds"]))
	_show_name(name)
	_set_address(_view_address())
	_lay_baseplate()
	_shell.assemblies.enter("")
	if not _shown_marked:
		# Opened under the page's screen (_ready): drawn whole and framed in
		# the frame that screen lifts on, under no card when every part is
		# here, or the one saying how many are still coming. "Opening the
		# shared model…" stayed over the whole train on that frame.
		if _store.awaited.is_empty():
			_share_view.drawn()
		else:
			_share_view.arriving(_store.awaited.size())
		await _lift_if_late()
		await _show_whole()
	else:
		await get_tree().process_frame
		_camera.frame(_built_bounds())
	_view_phases["drawn"] = Time.get_ticks_msec() - began
	# In the frame after: finding them makes the motion player, whose script
	# a browser compiles then, and the first picture is not held for it.
	get_tree().process_frame.connect(_ask_link_shapes, CONNECT_ONE_SHOT)
	# On the web most parts are fetched as they are wanted; the steps are
	# worked out from all of them, so they wait for the last.
	var since: int = Time.get_ticks_msec()
	var waited: bool = not _store.awaited.is_empty()
	while not _store.awaited.is_empty() and Time.get_ticks_msec() - since < 120000:
		_share_view.arriving(_store.awaited.size())
		await get_tree().create_timer(0.3).timeout
	if waited and _store.awaited.is_empty():
		# Opened again now every part is here, so the parts stand in the
		# file's order and not the order they happened to arrive in. The
		# steps break ties by that order: worked out from an arrival order,
		# a reload could make step 12 a different step 12, and someone
		# coming back to the page they left would be on another one. Over
		# the shared model alone, as its first open left it (its intent).
		if Builder.on(by, _store.open_text.bind(str(shared.get("model", "")), name)) == null:
			return
		_store.title = name
		_store.share_id = ""
		# Laid and framed again for the model opened again; with nothing
		# waited for the world is as it was a frame ago, and that frame
		# (a whole model drawn, in software most of a second) is not
		# spent twice.
		_lay_baseplate()
		await get_tree().process_frame
		_camera.frame(_built_bounds())
	_view_phases["parts"] = Time.get_ticks_msec() - began
	_view_frame("parts")
	_ask_shapes()
	# The steps whoever shared it worked out, when they came with it and
	# match what opened (SharedPages): a phone does not work them out. An
	# old link, or one that does not match, has them worked out here.
	var carried: Dictionary = SharedPages.read(str(shared.get("model", "")), _world, _store.scenery)
	_steps_carried = not carried.is_empty()
	_share_view.ready_to_look()
	_open_playing()
	_party_on_ready()
	# Its comments, asked for beside the steps being worked out: nothing
	# waits for them.
	_load_comments()
	# The finished model, on a timeline to drag back through.
	if _steps_carried and _steps.start_from(carried["steps"], int(carried["mode"]), _world,
			_library, _store.scenery):
		_steps.to_end()
	elif await _steps.start(_world, _library, _store.scenery):
		_steps.to_end()
	_view_phases["steps"] = Time.get_ticks_msec() - began
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.brickworksStepsReady = performance.now()", true)
	# Back where this device left it: a phone that slept mid-build opens on
	# the page it was on.
	if _build_pages != null:
		_build_pages.stop()
	_build_pages = null
	var kept: Dictionary = BuildSteps.recall(_viewing)
	# Kept on another version of the link: still right if nothing up to the
	# step reached changed, and then kept on this one. If something did, the
	# builder is told from which step, and offered it, where they are.
	var changed: int = 0
	if not kept.is_empty():
		changed = BuildSteps.changed_since(_view_versions, int(kept["version"]), _view_version,
			int(kept["page"]))
		if changed == 0 and int(kept["version"]) != _view_version:
			BuildSteps.remember(_viewing, int(kept["page"]), bool(kept["building"]), _view_version)
	# Build it on the model's page: its first step, in one press. It was the
	# viewer on the finished model, a Build it there and Start on a cover
	# (walk180 W3). A device that was building it goes back there, below.
	if _viewing_build and _build_wanted == NO_BUILD_WANTED and not bool(kept.get("building", false)):
		_build_wanted = 1
	if _build_wanted == NO_BUILD_WANTED and not bool(kept.get("building", false)):
		_ready_the_pages()
	# The lattice, for what is under a pointer, a slice a frame, once the
	# first taps have had their frames; then what moves is read, to play.
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		await _store.register_later()
		# Begun already for a link that plays a motion (_open_playing).
		if _play_depth < 0 and not _play_reading:
			_ready_play())
	if changed > 0:
		_share_view.tell_changed(changed, int(kept["page"]))
	if _build_wanted != NO_BUILD_WANTED:
		var wanted: int = _build_wanted
		_build_wanted = NO_BUILD_WANTED
		_enter_build(wanted)
	elif bool(kept.get("building", false)):
		_enter_build(int(kept["page"]))
	# A photo of the build kept while the sign-in took the page away.
	_bring_back_make()


## The comments on the link, as anybody reads them, or as the person here
## once they are known ([param token]); shown by the viewer and the step
## player. No answer, or a deployment without comments, and neither shows a
## count at all.
func _load_comments(token: String = "") -> void:
	var answer: Dictionary = await _shared.comments(_viewing, _view_version, token)
	if int(answer.get("code", 0)) != 200 or not answer.get("body") is Dictionary:
		# Asked again as somebody and not answered: what was shown stays.
		if _comments_answer.is_empty():
			_show_comments({})
		return
	_comments_answer = answer["body"]
	if not _comments_answer.get("comments") is Array:
		_comments_answer["comments"] = []
	_show_comments(_comments_answer)


func _show_comments(answer: Dictionary) -> void:
	# Comments on parts placed first, so each list says where they are.
	if _part_pins != null or (answer.get("pins") is bool and bool(answer["pins"])):
		_part_pins_now().set_answer(answer)
	for view: StepComments in [_share_view.comments, _build_mode.comments]:
		view.show_answer(answer)


## The step of the timeline's for the viewer's comments: the step it is on,
## numbered as the step player's pages are (StepsBar.steps), or 0, the
## whole model, with the timeline away, at the empty baseplate, at the
## finished model, or in an order that is not a booklet's.
func _timeline_page() -> int:
	if _steps == null or not _steps.is_playing_back():
		return 0
	var at: Vector2i = _steps.timeline_at()
	if at.x <= 0 or at.x >= at.y:
		return 0
	var current: Instructions.Step = _steps.current_step()
	return _steps.steps().find(current) + 1 if current != null else 0


## A step's comments opened: on a device that keeps a session, who is here
## is found out now, once, and the comments asked for again as them, so the
## box is there for somebody who may write and their reason for somebody who
## may not.
func _comments_opened() -> void:
	if _comments_waking or _comment_account != null or not comment_token_for_probe.is_empty() \
			or not _session_kept():
		return
	_comments_waking = true
	for view: StepComments in [_share_view.comments, _build_mode.comments]:
		view.asking = true
		view.show_answer(_comments_answer)
	var token: String = await _comment_token()
	if not token.is_empty():
		await _load_comments(token)
	_comments_waking = false
	for view: StepComments in [_share_view.comments, _build_mode.comments]:
		view.asking = false
		view.show_answer(_comments_answer)


## Whether this device keeps somebody's session to comment as: never for a
## probe or a run nobody sits at, which leave the person's own alone.
func _session_kept() -> bool:
	if not _gate_wanted() or gate_for_probe:
		return false
	return not str(Account._read().get("refresh_token", "")).is_empty()


## The token to comment with: the probe's, or the kept session's, renewed by
## an account of the comments' own. Empty when nobody is signed in here.
func _comment_token() -> String:
	if not comment_token_for_probe.is_empty():
		return comment_token_for_probe
	var account: Account = make_account_for_probe
	if account == null:
		if _comment_account == null:
			if not _session_kept():
				return ""
			_make_visitor_account()
		account = _comment_account
	while account.state == Account.State.CHECKING:
		await account.changed
	if not account.signed_in():
		return ""
	return await account.access_token()


## The visitor's account, to sign in with in place (Show your build): the
## comments' own, made now if no session was kept for it; null for a run
## nobody sits at, which leaves the person's own session alone.
func _visitor_account() -> Account:
	if make_account_for_probe != null:
		return make_account_for_probe
	if _comment_account == null and _gate_wanted() and not gate_for_probe:
		_make_visitor_account()
	return _comment_account


## The viewer's door for a comment: the visitor's own account (the viewer's,
## as Show your build's) asked in place through the one door
## (Account.ask_for "comment"), its screen made the first time. True once
## somebody is signed in; false at Not now, or for a run nobody sits at.
func _comment_door() -> bool:
	var account: Account = _visitor_account()
	if account == null or account.state == Account.State.NOT_NEEDED:
		return false
	if account.wholly_in():
		return true
	if _comment_gate == null:
		_comment_gate = SignInGate.new()
		_comment_gate.setup(account)
		_over_dialogs(_comment_gate)
		account.ask_wanted.connect(func(purpose: String, gives: String) -> void:
			# Over every panel, the step player's too.
			_comment_gate.move_to_front()
			_comment_gate.ask(purpose, gives))
		_comment_gate.let_in.connect(account.answer.bind(true))
		_comment_gate.dismissed.connect(account.answer.bind(false))
	return await account.ask_for("comment")


## The viewer's door for comments (_comment_door), made when first asked.
var _comment_gate: SignInGate
## The layer the sign-in screens are in (_over_dialogs), made with the first.
var _gate_layer: CanvasLayer


## [param gate] put over every dialog (BwTheme.GATE_LAYER), not in the HUD:
## a dialog is a layer of its own over the HUD, so the screen in the HUD was
## drawn under any dialog up, and a new account's age question came up
## behind Share, every press going to the question nobody could see
## (uxaudit7 #1). Each move_to_front then orders the screens among themselves.
func _over_dialogs(gate: SignInGate) -> void:
	if _gate_layer == null:
		_gate_layer = CanvasLayer.new()
		_gate_layer.name = "SignInLayer"
		_gate_layer.layer = BwTheme.GATE_LAYER
		add_child(_gate_layer)
	_gate_layer.add_child(gate)


func _make_visitor_account() -> void:
	_comment_account = Account.new()
	_comment_account.deployment = _deployment
	_comment_account.keeps = true
	add_child(_comment_account)


## Send a comment on [param step] (0: the whole model) of the version open,
## and put it in the list both places show.
func _send_comment(step: int, body: String, view: StepComments) -> void:
	var token: String = await _comment_token()
	# Nobody signed in, and nothing that says why not (an account under 13
	# says its own): the door in place (Account.ask_for, trystudio), and the
	# comment sent once they are in, the words as they typed them.
	if token.is_empty() and not (_comments_answer.get("you") is Dictionary
			and not str((_comments_answer["you"] as Dictionary).get("why_not", "")).is_empty()):
		if await _comment_door():
			token = await _comment_token()
	if token.is_empty():
		var you: Dictionary = _comments_answer["you"] if _comments_answer.get("you") is Dictionary else {}
		view.refused(str(you.get("why_not", "")) if not str(you.get("why_not", "")).is_empty()
			else "Sign in to add a comment: we email you a code, no password.")
		return
	var sending: Dictionary = {"model": _viewing, "version": _view_version,
		"step": step if step > 0 else null, "body": body}
	# On a part (partpins): the part as the viewer picked it.
	var aim: Dictionary = view.aiming
	var answer: Dictionary = {}
	if aim.is_empty():
		answer = await _shared.comment(token, sending)
	else:
		sending["part"] = {"part": aim["part"], "colour": aim["colour"], "at": aim["at"], "turn": aim.get("turn")}
		answer = await _shared.pin(token, sending)
	var said: Variant = answer.get("body")
	var code: int = int(answer.get("code", 0))
	if (code == 200 or code == 201) and said is Dictionary and (said as Dictionary).get("comment") is Dictionary:
		var made: Dictionary = (said as Dictionary)["comment"]
		if not made.has("on_step"):
			made["on_step"] = step if step > 0 else null
		if not aim.is_empty() and not made.get("pin") is Dictionary:
			made["pin"] = (sending["part"] as Dictionary).duplicate(true)
		if not _comments_answer.get("comments") is Array:
			_comments_answer["comments"] = []
		(_comments_answer["comments"] as Array).append(made)
		_show_comments(_comments_answer)
		view.sent()
		return
	view.refused(SharedModels.trouble(answer, "Brickworks could not take that just now. Try again in a minute."))


# -- comments on a part (partpins) ------------------------------------------------

## PartPins, made the first time: over the model, with what it shows and
## sends through.
func _part_pins_now() -> Control:
	if _part_pins != null:
		return _part_pins
	_part_pins = Later.make(&"PartPins")
	_part_pins.studio = _viewing.is_empty()
	_part_pins.world = _world
	_part_pins.store = _store
	_part_pins.camera = _camera
	_part_pins.library = _library
	_part_pins.outline = _build_outline
	_part_pins.builder = _builder
	_part_pins.menu_host = $HUD
	_part_pins.shared = _shared
	_part_pins.notices = _notices.get_child(0) if _notices != null else null
	_part_pins.seat = _seat_tool_panel
	_part_pins.token_for = func() -> String: return await _account.access_token()
	_part_pins.look_again = _look_for_pins
	_part_pins.look_asks_again = _look_for_asks
	_part_pins.comment_wanted.connect(func(part: Dictionary) -> void:
		_share_view.comments.aim(part, str(part.get("said", ""))))
	# A pin's part lit in the viewer, from its line or its dot, is let go
	# as the timeline moves, as a step's are.
	_part_pins.shown.connect(func(_brick_id: int) -> void:
		if not _viewing.is_empty():
			_step_lit = true)
	_over_model.add_child(_part_pins)
	if _share_view != null:
		for view: StepComments in [_share_view.comments, _build_mode.comments]:
			view.pin_line = Callable(_part_pins, "line_of")
	return _part_pins


## Comment on this part offered for the part at [param at], in a viewer
## whose server keeps comments on parts. False for none there.
func _pin_offer(at: Vector2, by_finger: bool) -> bool:
	if _part_pins == null or not _part_pins.pins_on() or _share_view == null \
			or _share_view.state != "ready" or (_build_mode != null and _build_mode.is_open()) \
			or _over_panel_at(at) or _share_view.covers(at) \
			or (_steps.is_visible_in_tree() and _steps.get_global_rect().has_point(at)):
		return false
	# The viewer's own pick: the part it outlines and names under the pointer.
	var brick_id: int = _verbs.brick_at(at)
	var brick: BrickWorld.Brick = _world.get_brick(brick_id) if brick_id != 0 else null
	if brick == null or brick.hidden or _store.scenery.has(brick_id):
		return false
	return _part_pins.offer(brick_id, at, by_finger)


## The menu key's: the part in the middle of the model's room, or the
## nearest one round it.
func _pin_offer_by_keys() -> bool:
	var middle: Vector2 = _model_rect().get_center()
	for ring: float in [0.0, 12.0, 24.0, 48.0, 96.0]:
		for turn: int in (1 if ring == 0.0 else 8):
			if _pin_offer(middle + Vector2.from_angle(TAU * turn / 8.0) * ring, false):
				return true
	return false


## A finger held still on the viewer's model for [constant HOLD_MS] offers
## the menu, beside it; one that moves, lifts, or is joined by another
## does not.
func _pin_touch(event: InputEvent) -> void:
	if _part_pins == null:
		return
	if _pin_hold == null:
		_pin_hold = Timer.new()
		_pin_hold.one_shot = true
		_pin_hold.wait_time = HOLD_MS / 1000.0
		_pin_hold.timeout.connect(func() -> void:
			if _pin_finger != -1 and _camera_fingers() <= 1:
				_pin_finger = -1
				_pin_offer(_pin_finger_at, true))
		add_child(_pin_hold)
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		if touch.pressed and _pin_finger == -1 and _camera_fingers() == 0:
			_pin_finger = touch.index
			_pin_finger_at = touch.position
			_pin_hold.start()
		else:
			_pin_finger = -1
			_pin_hold.stop()
		return
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag != null and drag.index == _pin_finger \
			and drag.position.distance_to(_pin_finger_at) > CadCamera.TAP_SLOP:
		_pin_finger = -1
		_pin_hold.stop()


## The comments on parts of the model open, for its builder in the studio:
## with a link and somebody signed in, asked for as them (the newest
## version), told with the model's notices and listed (PartPins).
func _look_for_pins(again: bool = false) -> void:
	if not _viewing.is_empty() or _shared == null or _account == null:
		return
	var id: String = _store.share_id
	if id.is_empty() or not _account.signed_in():
		if _part_pins != null:
			_part_pins.forget()
		return
	var token: String = await _account.access_token()
	if token.is_empty() or id != _store.share_id:
		return
	_look_for_asks()
	var answer: Dictionary = await _shared.comments(id, 0, token)
	var body: Variant = answer.get("body")
	if id != _store.share_id or int(answer.get("code", 0)) != 200 or not body is Dictionary:
		return
	# Asked again while the studio is open (_pins_again) and nothing new: the
	# pins are not placed again, which reads every part of the model.
	if again and _part_pins != null and _part_pins.answer == body:
		return
	# Made only for a model somebody has commented on a part of.
	var any: bool = false
	for one: Variant in (body as Dictionary).get("comments", []):
		any = any or (one is Dictionary and (one as Dictionary).get("pin") is Dictionary)
	if _part_pins != null or any:
		_part_pins_now().set_answer(body)


## The first screen's rows on parts (StudioStart.came_listed): each model's
## pins asked for as they are listed, at most [constant PINS_AHEAD_MOST]
## models, not the one open (its own are asked as it opens).
func _ask_pins_ahead(items: Array) -> void:
	_pins_ahead.clear()
	if _shared == null or _account == null or not _account.signed_in() or not _viewing.is_empty():
		return
	for one: Variant in items:
		if not one is Dictionary or not bool((one as Dictionary).get("pinned", false)):
			continue
		var id: String = str((one as Dictionary).get("model", ""))
		if SharedModels.is_id(id) and id != _store.share_id and not _pins_ahead.has(id) \
				and _pins_ahead.size() < PINS_AHEAD_MOST:
			_pins_ahead[id] = _ask_pins(id)


func _ask_pins(id: String) -> PinsAsk:
	var asked := PinsAsk.new()
	asked.id = id
	asked.ask(_shared, _account)
	return asked


## One ask for a model's comments on parts (SharedModels.comments, as its
## builder), its answer waited for by whoever wants it ([method result]).
class PinsAsk extends RefCounted:
	signal answered
	## The model's link.
	var id: String = ""
	## {code, body} once answered; null while out.
	var answer: Variant = null
	## When it was answered, in ticks.
	var at_ms: int = -1

	func ask(shared: SharedModels, account: Account) -> void:
		var token: String = await account.access_token()
		answer = await shared.comments(id, 0, token) if not token.is_empty() else {}
		at_ms = Time.get_ticks_msec()
		answered.emit()

	func result() -> Dictionary:
		if answer == null:
			await answered
		return answer


## The open model's questions in Talk (askhelp) and their answers on parts,
## asked as its builder: handed to PartPins, which lights each new one and,
## while there are any, asks again every few seconds (set_asks). None for a
## model with no link, or with nobody signed in.
func _look_for_asks() -> void:
	if not _viewing.is_empty() or _shared == null or _account == null:
		return
	var id: String = _store.share_id
	if id.is_empty() or not _account.signed_in():
		if _part_pins != null:
			_part_pins.set_asks([], 0.0)
		return
	if _part_pins != null and not _part_pins.asks_of.is_empty() and _part_pins.asks_of != id:
		_part_pins.set_asks([], 0.0)
	var token: String = await _account.access_token()
	if token.is_empty() or id != _store.share_id:
		return
	var answer: Dictionary = await _shared.talk_asks(token, id)
	var body: Variant = answer.get("body")
	if id != _store.share_id or int(answer.get("code", 0)) != 200 or not body is Dictionary:
		return
	var asks: Variant = (body as Dictionary).get("asks")
	if _part_pins != null or (asks is Array and not (asks as Array).is_empty()):
		_part_pins_now().set_asks(asks if asks is Array else [], float((body as Dictionary).get("every", 20)), id)


## What Ask the builders asks about (SharePanel): the step the timeline is
## on (0, the whole model) and the parts picked, each as a pin sends its part
## (PinPlace, in the file's coordinates) with its words.
func _ask_context() -> Dictionary:
	var parts: Array = []
	if not _builder.selection.is_empty():
		# A Later class, reached as one: named here, main.gd could not
		# compile before the data pack holding it was mounted, and the web
		# start stopped at "Could not find script for class PinPlace".
		var pins: GDScript = Later.script(&"PinPlace")
		for one: Dictionary in pins.bricks_of(_world, _store.lift(), _store.scenery):
			if not _builder.selection.has(int(one["id"])):
				continue
			var info: PartLibrary.PartInfo = _library.parts.get(str(one["part"]))
			var colour: PartLibrary.BrickColor = _library.colors.get(int(one["colour"]))
			var said: String = pins.part_said(PartWords.english(info.name) if info != null else "")
			# Each its own pattern of the locale's, "the %s in %s", its two
			# places a part's name and a colour's, which PartWords says: with a
			# comma for the colour ("the 2×4 brick, red"), a list of two
			# parts could not be told from one, and stayed English (greenreds).
			var hue: String = colour.name.replace("_", " ").to_lower() if colour != null else ""
			one["words"] = ("the %s in %s" % [said, hue] if not hue.is_empty() else "the %s in its own colour" % said) \
				if not said.is_empty() else ("a part in %s" % hue if not hue.is_empty() else "a part in its own colour")
			parts.append(one)
	return {"step": _timeline_page(), "parts": parts}


## The page's address for what the viewer has open: the link, or an older
## version's own.
func _view_address() -> String:
	return "/m/" + _viewing + ("/v/%d" % _view_version if _view_version < _view_newest else "") \
		+ ("?motion=" + _viewing_motion.uri_encode() if not _viewing_motion.is_empty() else "")


## Where the viewer's ways out go: the whole window, also when the viewer
## is the studio in a post of the home page's feed (web/landing.js tryHere),
## a frame that only the site's own pages may make (deploy.sh app_closed).
const WHOLE_WINDOW := "(window.top || window).location.assign(%s)"


## The newest version, from an older one: the link's own viewer.
func _open_newest() -> void:
	var address: String = "/app?view=" + _viewing
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WHOLE_WINDOW % JSON.stringify(address), true)
	else:
		Outside.open_link(SharedModels.link_for(_viewing))


## Open in Brickworks, from the viewer: the app as everybody else gets
## it, which signs the visitor in and then copies the model (_maybe_copy).
## On the desktop the full app, started again with the copy asked for
## (--copy=, as the web's /app?copy=), in place of this viewer, as the web's
## page goes to the studio in place of its own. It opened the web app in the
## browser (desktopparity, 12-14).
func _open_copy() -> void:
	# The version being looked at: an older one copied is that one.
	var older: bool = _view_version < _view_newest
	var address: String = "/app?copy=" + _viewing + ("&v=%d" % _view_version if older else "")
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WHOLE_WINDOW % JSON.stringify(address), true)
		return
	# A studio window up takes the copy in a tab of its own (DeskHandoff),
	# in a moment: starting the app again took 26 s on its splash
	# (desktopwalk 5).
	if DeskHandoff.hand(get_tree(), {"link": "brickworks://" + AppLink.HOSTS[0] + address}):
		if viewer_leaves_on_copy:
			get_tree().quit()
		return
	var then: Dictionary = {"copy": _viewing}
	if older:
		then["v"] = _view_version
	# On the session the person left, the copy in a tab beside its work, as
	# the web's /app?copy= in a tab of theirs: a session of its own left that
	# work behind for good (TabSession.open_another).
	TabSession.open_another(then, false)
	if TabSession.started_pid > 0 and viewer_leaves_on_copy:
		get_tree().quit()


## Whether the desktop viewer closes once Open in Brickworks has started the
## app: a probe keeps it, to read what was started.
var viewer_leaves_on_copy: bool = true
## Whether this viewer gave way to a studio a double-clicked model opened in
## (DeskHandoff.viewers_leave): it goes then, unless a probe keeps it.
var gave_way: bool = false


## Build it: the viewer as a step player, full screen, at [param page] —
## where this device left the link when none is given (BuildSteps.recall).
func _enter_build(page: int = -1) -> void:
	if _share_view == null or _share_view.state != "ready" or _build_mode.is_open():
		return
	if _steps.is_starting():
		# Tapped while the steps are still being worked out (the bar says
		# so): taken up the moment they are. It did nothing at all, and a
		# person on a phone tapped Build it again or gave up.
		_build_wanted = page
		return
	if _inventory_made != null and _inventory_made.is_showing():
		_inventory_made.hide_list()
	# Built from the model as it was built, not as it was played with.
	if _share_view.played:
		_play_reset()
	var made: Array[Instructions.Step] = _steps.steps()
	# start() works the steps out a slice at a time with the progress bar,
	# so it has to be waited for.
	if made.is_empty() and not await _steps.start(_world, _library, _store.scenery):
		return
	made = _steps.steps()
	_build_left = {"timeline": _steps.is_playing_back(), "cube": _gizmo.visible}
	# Put out of sight, not stopped: stopping forgets nothing, but starting
	# it again afterwards works the steps out again, and on a castle that
	# is seconds of a phone's time for the press of Close.
	if _steps.is_playing_back():
		_steps.to_end()
		_steps.visible = false
	if _build_pages == null:
		_make_build_pages(made)
	# A builder told on the viewer that the model changed, who pressed Build
	# it and not the step offered, is told again on the page they go to.
	var changed: int = _share_view.changed_from
	_share_view.hide_place()
	_share_view.show_bar(false)
	_share_view.hover("", Vector2.ZERO)
	_hovered = 0
	_hover_outline.show_selection({})
	_gizmo.visible = false
	# A photo chosen at the viewer's end goes on with the step player's card.
	var viewer_card: Control = _share_view.get("make")
	if not (viewer_card.get("photo") as PackedByteArray).is_empty() or str(viewer_card.get("state")) == "posted":
		(_build_mode.get("make") as Control).call("adopt", viewer_card)
	_build_mode.open()
	# The line round the part under the pointer is the step player's own while
	# it is up (no part is named under the pointer here, _view_hover): the
	# next part to find, in its blue, over the step's yellow.
	_hover_outline.show_selection({})
	_hover_outline.colour = SelectionOutline.LIT
	_hover_outline.width = SelectionOutline.LIT_WIDTH
	_hover_outline.paced = false
	move_child(_hover_outline, -1)
	_camera.seen = _build_mode.free_rect
	_camera.over = Callable()
	_camera.floats = Callable()
	if page < 0:
		page = int(BuildSteps.recall(_viewing).get("page", 0))
	# A frame for the bars to be laid out, so the view is framed between them.
	await get_tree().process_frame
	_build_framed = -1
	_build_go(page)
	if changed > 0 and page >= changed:
		_build_mode.tell_changed(changed)


## The pages of [param made], and the order and key the world shows them by.
func _make_build_pages(made: Array[Instructions.Step]) -> void:
	if _build_pages != null:
		_build_pages.stop()
	_build_pages = BuildSteps.of(_world, _library, made, _store.scenery)
	_build_mode.set("pages", _build_pages)
	_build_pages.turned_over.connect(_page_turned_over)
	_turn_pages_over(_build_pages)
	# The timeline's order, when the pages are its steps (they are, unless
	# it is showing the order parts were put down in): the world is laid
	# out in it already, and the cover costs nothing.
	var timeline: Array = _steps.reveal_order()
	_build_key = int(timeline[1]) if timeline[0] == _build_pages.order \
		else -1000 - Time.get_ticks_msec()


## Which of [param pages] the booklet turns over for their parts, worked out
## a little a frame while the model is looked at (BuildSteps.work_out_turns):
## a castle's is two seconds, which no page turn can spend. Its script
## compiled on a worker first, as the first screen leaves it.
func _turn_pages_over(pages: BuildSteps) -> void:
	if not pages.asks_the_booklet() or pages.turns_known():
		return
	await Later.script_in_background(&"BookletMaker", null)
	await _shapes_off_frame()
	if pages == _build_pages:
		pages.work_out_turns()


## Every part's exact shape not read yet, read on a worker and waited for
## over frames. The booklet asks a step's bricks for theirs (_stud_way), and
## asked on the frames it read 30 of 8808-1's in the viewer as it came up,
## a first read 25-60 ms of one (watched_frames_probe). Not in a browser,
## whose shapes are fetched and which reads none on a worker
## (Exact.shape_for), nor without threads.
func _shapes_off_frame() -> void:
	if OS.has_feature("web") or OS.has_feature("nothreads"):
		return
	var unread: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if not unread.has(brick.part_id) and not Exact.known(_library, brick.part_id):
			unread[brick.part_id] = true
	if unread.is_empty():
		return
	# A version of the library (begin_reading): a part made meanwhile waits
	# for nothing, where it waited for these 825 ms (twofix2 N1).
	var parts: PartLibrary = _library.begin_reading()
	var ids: Array = unread.keys()
	var task: int = WorkerTasks.add(func() -> void:
		for id: Variant in ids:
			Exact.shape_for(parts, str(id)), false, "read the parts' exact shapes for the booklet's turns")
	_library.reading_in(task)
	while not WorkerThreadPool.is_task_completed(task) and is_inside_tree():
		await get_tree().process_frame
	WorkerTasks.collect(task)
	_library.end_reading(task)


## A page found to be turned over while it is on screen, in Build it or lit
## on the timeline, turns over now: until then it was the right way up.
## Pages done with are stopped (BuildSteps.stop) and say nothing more.
func _page_turned_over(page: int) -> void:
	var pages: BuildSteps = _build_pages
	if pages == null:
		return
	var showing: bool = _build_page == page and _build_framed == page \
		if _build_mode != null and _build_mode.is_open() \
		else _step_lit and pages.steps.find(_steps.current_step()) + 1 == page
	if not showing:
		return
	var view: Dictionary = pages.view(page)
	_camera.look_from(view["from"], view["up"])
	_camera.frame(view["box"], 1.0)


## The pages made, and the first page's view worked out, in a frame of
## their own once the steps are in: Build it and Start then cost their own
## frames and no more. Every part's box goes on the view plane for the first
## page's view, which on 4,000 parts of a slowed phone was a turn's worth.
func _ready_the_pages() -> void:
	await get_tree().process_frame
	if _build_pages != null or _steps.steps().is_empty() or _build_mode.is_open():
		return
	_make_build_pages(_steps.steps())
	await get_tree().process_frame
	# The booklet says which way a figure's callout faces, and which pages
	# are turned over (_turn_pages_over): its script compiled on a worker
	# while the frames go on, not in a page's frame.
	if _build_pages != null and _build_pages.asks_the_booklet():
		await Later.script_in_background(&"BookletMaker", null)
	if _build_pages != null and _build_pages.last() >= 1:
		_build_pages.view(1)
		# And the line round a page's new parts, made once unseen.
		await get_tree().process_frame
		if _build_pages != null and not _build_mode.is_open():
			_build_outline.warm(_build_pages.fresh(1))


## Put [param page] on screen: what is built by then, the rest out of
## sight; what was built before it faded; its new parts outlined; its
## parts along the bottom; the view the booklet would draw it from. And
## kept as where this device is on the link. [param stepped]: turned to
## by Next (the button, a swipe, the keys) from the page before, which on
## the last page is the model built (_count_built). Building a part at a
## time, the page at its [param part] (a negative, its last): the parts
## before it faded with what was built, it alone in its colours.
func _build_go(page: int, stepped: bool = false, part: int = 1) -> void:
	if _build_pages == null or not _build_mode.is_open():
		return
	if page > _build_pages.last():
		# Finish, on the last page: the whole model, as it is now built.
		_leave_build()
		return
	var started: int = Time.get_ticks_usec()
	var took: Dictionary = {}
	var lap: int = started
	page = _build_pages.clamped(page)
	# A build party's last page joins everyone's shares: until every phone
	# is done, this one waits on its own last page, built (_party_show).
	var party_wait: bool = _party_pages and page >= 1 and page == _build_pages.last() \
		and not bool(_party.call("all_finished"))
	if party_wait:
		page -= 1
	var from: int = _build_page
	_build_page = page
	part = _build_pages.clamped_part(page, part) if _build_mode.by_part else 0
	if _party_pages and (party_wait or page == _build_pages.last()):
		part = 0
	# A part put down, or the way of building changed, on the page the view
	# was framed on: the view as the builder left it.
	var keep_view: bool = page == from and page == _build_framed and (part > 0 or _build_part > 0)
	_build_part = part
	# Read aloud as the page is asked for, before the world is laid out for
	# it (BuildVoice, buildalong): the words start with the turn, not after.
	_build_mode.call("speak_page", page, _build_pages.caption(page), _build_pages.note(page),
		_build_pages.lots(page, part), part)
	# The build's end: Show your build's card up before the view is framed,
	# so the finished model is framed below it (makes).
	var ending: bool = page >= 1 and page >= _build_pages.last() \
		and (part == 0 or part >= _build_pages.parts(page))
	if ending != bool(_build_mode.get("ending")):
		keep_view = false
		_build_mode.call("show_end", ending)
		if ending:
			_offer_make()
	# The last step reached from the one before it: built. Not a jump on
	# the progress bar, nor coming back to a place kept on it.
	if stepped and page >= 1 and page == _build_pages.last() and from == page - 1 and not _party_pages:
		_count_built()
	# A page is a count of the order the pages add bricks in, as a step of
	# the timeline is, and its fading the page before's parts faded and
	# its own not: the step's parts changed, never the whole model. It was
	# every brick asked whether it was shown and faded, and every batch
	# holding one that changed written again whole — on 4,000 parts most
	# of a slowed phone's page turn.
	if _world.reveal_upto(_build_pages.order, _build_pages.count(page, part), _build_key) \
			and _world.set_faded_in_order(_build_pages.fading(_build_faded, page,
				_build_faded_part, part)):
		_build_faded = page
	else:
		# Under a cut or x-ray, which the world draws only from a set.
		# Faded first: it only marks the batches, and showing them writes
		# each once, faded and shown together, rather than once each.
		_world.set_faded(_build_pages.faded(page, part))
		_world.show_only(_build_pages.shown(page, part))
		_build_faded = page
	_build_faded_part = part
	lap = _lap(took, "world", lap)
	_build_outline.show_selection(_build_pages.fresh(page, part))
	lap = _lap(took, "outline", lap)
	if not keep_view:
		var view: Dictionary = _build_pages.view(page)
		# Turned as its booklet page turns the model: over, where its parts go
		# on from below, the eye under it and its underside up on the screen.
		_camera.look_from(view["from"], view["up"])
		# The ball round a flat box is roomy already: a step on a baseplate
		# framed at the usual 1.25 sat in the middle third of a phone.
		_camera.frame(view["box"], 1.0)
		_build_framed = page
	lap = _lap(took, "view", lap)
	_build_mode.show_page(page, _build_pages.last(), _build_pages.caption(page),
		_build_pages.note(page), _build_pages.lots(page, part), part, _build_pages.parts(page))
	lap = _lap(took, "page", lap)
	if _party_pages:
		# Its place is the party's, not this link's own.
		if party_wait:
			_build_page = page + 1
		_party_waiting = party_wait
		_party_show(true)
	else:
		BuildSteps.remember(_viewing, page, true, _view_version)
	_lap(took, "kept", lap)
	_draw_ahead(page)
	_build_turned_us = Time.get_ticks_usec() - started
	if _build_turned_us > _build_turned_most_us:
		_build_turned_most_us = _build_turned_us
		_build_turned_most = took
	_build_turned_last = took
	_turn_frames = []
	_turn_marks = PackedInt64Array([Time.get_ticks_usec()])
	_probe_first = 0
	_probe_last = 0
	if OS.has_feature("web"):
		JavaScriptBridge.eval("console.timeStamp('bw:turned')", true)
	_told_this_frame_us = 0
	for done: Signal in [get_tree().process_frame, RenderingServer.frame_pre_draw,
			RenderingServer.frame_post_draw]:
		if not done.is_connected(_turn_mark):
			done.connect(_turn_mark, CONNECT_ONE_SHOT)
	# And the page told which frame drew it, for a check to time a turn from
	# the tap to the frame (tools/web/share_steps_flow.mjs).
	if OS.has_feature("web") and not RenderingServer.frame_post_draw.is_connected(_build_drawn):
		RenderingServer.frame_post_draw.connect(_build_drawn, CONNECT_ONE_SHOT)


## Next, by the button, a swipe or a key: the page's next part, building a
## part at a time, and from its last part the next page's first.
func _build_next() -> void:
	# Waiting on the others: nothing past this phone's last page yet.
	if _party_waiting:
		return
	if _build_pages != null and _build_part > 0 and _build_part < _build_pages.parts(_build_page):
		_build_go(_build_page, true, _build_part + 1)
	else:
		_build_go(_build_page + 1, true)


## "Where does this go?" answered, or a step chosen on its card (partstep):
## [param page] shown with [param bricks], the part's place, lit. Building a
## part at a time, at that part itself, which lights it alone; the step whole,
## only the part's place outlined of the step's new parts.
func _build_place(page: int, bricks: Dictionary) -> void:
	if _build_pages == null or not _build_mode.is_open() or _party_pages:
		return
	var part: int = 1
	if _build_mode.by_part:
		for brick_id: int in bricks:
			var at: int = _build_pages.part_of(page, brick_id)
			if at > 0:
				part = at if part <= 1 else mini(part, at)
	_build_go(page, false, part)
	if not _build_mode.by_part and not bricks.is_empty():
		_build_outline.show_selection(bricks)


## Build along: [param bricks], the next part to find, lit in the step
## player's blue over the step's outline; none, nothing lit.
func _build_light(bricks: Dictionary) -> void:
	if _build_mode == null or not _build_mode.is_open():
		bricks = {}
	_hover_outline.show_selection(bricks)


## A tap on the model while the step player is up, a finger's or the
## mouse's, still and short: Next, as a hand full of bricks has it. Not on
## the build's end, where Next is Finish and the card asks for a photo.
func _build_view_tapped() -> void:
	if _build_mode == null or not _build_mode.is_open() or bool(_build_mode.get("ending")):
		return
	_build_tapped_at = Time.get_ticks_msec()
	_build_next()


var _build_tapped_at: int = -1


## Back: one part taken off, building a part at a time, and from a page's
## first part the page before as finished, at its last.
func _build_back() -> void:
	if _build_part > 1:
		_build_go(_build_page, false, _build_part - 1)
	else:
		_build_go(_build_page - 1, false, -1)


func _build_drawn() -> void:
	JavaScriptBridge.eval("window.brickworksBuildDrawn = [%d, performance.now()]" % _build_page, true)


## The parts' pictures of the pages to come, drawn while the page is idle:
## once this page's own are in, the next few pages' and then every other
## page's, a few at a time, each part in a colour once (PartThumbnails keeps
## them by part and colour), so a page turned to has its pictures to hand.
## Drawn only when a page asked, they came a picture at a time behind the
## turn, and on a slowed phone in software a page's parts list was blank
## tiles for seconds. A turn starts it again from the page turned to.
func _draw_ahead(page: int) -> void:
	_ahead_turn += 1
	var turn: int = _ahead_turn
	var still := func() -> bool:
		return turn == _ahead_turn and _build_mode != null and _build_mode.is_open() \
			and _build_pages != null and _thumbnails != null
	# This page's own first: what is in sight is drawn before anything asked.
	var since: int = Time.get_ticks_msec()
	while still.call() and not _build_mode.pictures_done() and Time.get_ticks_msec() - since < 10000:
		await get_tree().process_frame
	# ...and the page left alone a moment: a batch of pictures is a frame of
	# the whole window and a wait on the card, and begun at once it made the
	# cover and Start wait seconds behind it on a slowed phone in software.
	# On the cover longer: Start comes soon after it, and its frame waited
	# seconds behind a batch begun a second after the cover went up.
	since = Time.get_ticks_msec()
	var quiet: int = AHEAD_AFTER_MS if page > 0 else AHEAD_ON_COVER_MS
	while still.call() and Time.get_ticks_msec() - since < quiet:
		await get_tree().process_frame
	if not still.call():
		return
	var asked: Dictionary = {}
	var pages: Array[int] = []
	for n: int in range(page + 1, mini(page + AHEAD_FIRST, _build_pages.last()) + 1):
		pages.append(n)
	for n: int in range(1, _build_pages.last() + 1):
		if n <= page or n > page + AHEAD_FIRST:
			pages.append(n)
	var waiting: Array = []
	var pace := FramePace.new()
	for n: int in pages:
		if not still.call():
			return
		# A slice a frame: every page's parts asked after is the whole model.
		if pace.due():
			await pace.next()
			if not still.call():
				return
		for lot: Dictionary in _build_pages.lots(n):
			var key: String = PartThumbnails.key_for(str(lot["part"]), int(lot["colour"]))
			if asked.has(key):
				continue
			asked[key] = true
			if _thumbnails.request(str(lot["part"]), int(lot["colour"])) == null:
				waiting.append([str(lot["part"]), int(lot["colour"])])
		if waiting.size() < AHEAD_AT_ONCE:
			continue
		# A handful drawn, then the next: each is a frame of the whole
		# window drawn, and a tap in the meantime has its frame.
		since = Time.get_ticks_msec()
		while still.call() and Time.get_ticks_msec() - since < 10000 and waiting.any(
				func(one: Array) -> bool: return _thumbnails.peek(one[0], one[1]) == null):
			await get_tree().process_frame
		waiting.clear()


var _ahead_turn: int = 0
## Pages drawn ahead first, and pictures asked for at a time: as many as there
## are stages, drawn in one frame of the whole window and one wait on the card,
## where eight a time on a busy box left a jump to step 30 of 1,000 parts 25 s
## without its pictures.
const AHEAD_FIRST := 3
## How long a page is left alone before the pictures of others are drawn.
const AHEAD_AFTER_MS := 1000
const AHEAD_ON_COVER_MS := 4000
const AHEAD_AT_ONCE := PartThumbnails.STAGES


## Milliseconds since [param since], under [param name]; now.
static func _lap(took: Dictionary, name: String, since: int) -> int:
	var now: int = Time.get_ticks_usec()
	took[name] = snappedf((now - since) / 1000.0, 0.1)
	return now


## Back to the whole model, as the viewer opened it: the timeline at the
## end, the bar along the top. The page reached is kept, for Build it to
## come back to.
func _leave_build() -> void:
	if _build_mode == null or not _build_mode.is_open():
		return
	# Left at the build's end, Finish or Close: the viewer's own card says
	# Show your build, with what the step player's held (makes).
	var ended: bool = bool(_build_mode.get("ending"))
	_build_mode.close()
	if ended:
		(_share_view.get("make") as Control).call("adopt", _build_mode.get("make"))
		_share_view.call("show_end", true)
	_ahead_turn += 1
	if not (_build_pages != null and _world.set_faded_in_order(_build_pages.fading(_build_faded, 0,
			_build_faded_part, 0))):
		_world.set_faded({})
	_build_faded = 0
	_build_faded_part = 0
	_build_outline.show_selection({})
	# The line round the part under the pointer, the viewer's again.
	_hover_outline.show_selection({})
	_hover_outline.colour = SelectionOutline.HOVER
	_hover_outline.width = SelectionOutline.HOVER_WIDTH
	_hover_outline.paced = true
	_hovered = 0
	_camera.seen = _model_rect
	_camera.over = _model_over
	_camera.floats = _model_floats
	_share_view.show_bar(true)
	_gizmo.visible = bool(_build_left.get("cube", true))
	if not _party_pages:
		BuildSteps.remember(_viewing, _build_page, false, _view_version)
	if bool(_build_left.get("timeline", false)):
		_steps.visible = true
		_steps.to_end()
	else:
		_world.show_only({})
	_camera.look_from(BookletStudio.FRONT)
	_camera.frame(_built_bounds())
	if _party_pages:
		_party_left_build()


## A model shared by link built to its last step on this device, in the
## step player or on the viewer's timeline: counted once per device, ever
## (api/share.js ?op=built), with no account and nothing about who. Sent
## unless this device's finish of the link was counted already; any answer
## from the server marks it so, and one that never came does not, so a
## later finish tries again. Never waited on by a page turn.
## [member _built_said] is what a check reads of it.
var _built_said: Dictionary = {"sent": 0, "counted": false, "builds": -1}
var _built_asking: bool = false


func _count_built() -> void:
	if _viewing.is_empty() or _built_asking:
		return
	if SharedModels.built_counted(_viewing):
		_built_said["counted"] = true
		_share_view.built = _built_said
		return
	_built_asking = true
	_built_said["sent"] = int(_built_said["sent"]) + 1
	var answer: Dictionary = await _shared.built(_viewing, SharedModels.device_key(), _view_version)
	_built_asking = false
	if int(answer.get("code", 0)) != 200:
		return
	SharedModels.mark_built(_viewing)
	_built_said["counted"] = true
	var body: Variant = answer.get("body")
	if body is Dictionary and ((body as Dictionary).get("builds") is float
			or (body as Dictionary).get("builds") is int):
		_built_said["builds"] = int((body as Dictionary)["builds"])
		_share_view.show_builds(int(_built_said["builds"]))
		_make_count()
	_share_view.built = _built_said


# -- Show your build (makes, 2026-11-23) ----------------------------------------
#
# The step player's last step and the viewer's timeline at its end each show a
# MakeCard (BuildMode.make, ShareView.make): how many have built the model, and
# Show your build. Its photo goes up as the model's page sends one
# (web/model-page.js): ?op=photo_start signs an upload URL for it, the photo
# goes there straight, and ?op=photo keeps a new JPEG made of its pixels alone
# with its 480 px card copy (api/_builds.js), the designer told by the photo
# notification. Refused at the start (13 and over, may_act's limit, three on
# a model), nothing of the photo is sent.


## The two cards, the step player's and the viewer's.
func _make_cards() -> Array[Control]:
	var cards: Array[Control] = []
	for card: Variant in [_build_mode.get("make") if _build_mode != null else null,
			_share_view.get("make") if _share_view != null else null]:
		if card is Control:
			cards.append(card)
	return cards


## What the cards say: how many have built it and, the first time a session
## kept here can say so, whether the model is the account's own (Add a photo
## of your build) and how many more photos it may add.
func _offer_make() -> void:
	_make_count()
	if _make_known or _make_asking or _viewing.is_empty():
		return
	if comment_token_for_probe.is_empty() and make_account_for_probe == null and not _session_kept() \
			and (_comment_account == null or not _comment_account.signed_in()):
		return
	_make_asking = true
	var token: String = await _comment_token()
	var answer: Dictionary = {}
	if not token.is_empty():
		answer = await _shared.photos(_viewing, token)
	_make_asking = false
	var body: Variant = answer.get("body")
	if int(answer.get("code", 0)) != 200 or not body is Dictionary:
		return
	_make_known = true
	var left: Variant = (body as Dictionary).get("left")
	for card: Control in _make_cards():
		card.call("know", (body as Dictionary).get("owner") == true,
			int(left) if left is float or left is int else -1)


## How many have built it, on both cards: the finish's answer, or the count
## the link came with.
func _make_count() -> void:
	var builds: int = int(_built_said.get("builds", -1))
	if builds < 0 and _share_view != null:
		builds = _share_view.builds
	for card: Control in _make_cards():
		card.set("link", _viewing)
		card.call("offer", builds)


## The viewer's timeline moved: off its end, the card is put away.
func _viewer_left_end() -> void:
	if _share_view == null or not bool(_share_view.get("ending")):
		return
	var at: Vector2i = _steps.timeline_at()
	if _steps.is_playing_back() and at.x < at.y:
		_share_view.call("show_end", false)


## Post pressed on [param card]: its photo sent and kept, or the sign-in
## asked for in place when nobody is signed in.
func _post_make(card: Control) -> void:
	if _make_posting:
		return
	# Chosen for another link than the one open now: never sent to this one.
	if str(card.get("link")) != _viewing:
		card.call("clear")
		return
	var token: String = await _comment_token()
	if token.is_empty():
		_ask_make_sign_in(card)
		return
	_make_posting = true
	var bytes: PackedByteArray = card.get("photo")
	var type: String = str(card.get("photo_type"))
	var words: String = str(card.call("words"))
	_make_said["posts"] = int(_make_said["posts"]) + 1
	card.call("sending", "Sending the photo…")
	var start: Dictionary = await _shared.photo_start(token, {"model": _viewing, "type": type,
		"size": bytes.size()})
	var given: Variant = start.get("body")
	if int(start.get("code", 0)) != 200 or not given is Dictionary \
			or str((given as Dictionary).get("upload", "")).is_empty() \
			or str((given as Dictionary).get("ticket", "")).is_empty():
		_make_posting = false
		_make_said["refused"] = SharedModels.trouble(start, "That did not work just now.")
		card.call("refused", _make_said["refused"])
		return
	_make_said["starts"] = int(_make_said["starts"]) + 1
	var ticket: Dictionary = given
	var sent: Dictionary = await _shared.photo_send(str(ticket["upload"]), str(ticket.get("key", "")),
		type, bytes)
	if int(sent.get("code", 0)) < 200 or int(sent.get("code", 0)) >= 300:
		_make_posting = false
		_make_said["refused"] = "The photo did not go: try again in a minute."
		card.call("refused", _make_said["refused"])
		return
	_make_said["sends"] = int(_make_said["sends"]) + 1
	card.call("sending", "Making it safe to show: taking out where and when it was taken…")
	var kept: Dictionary = await _shared.photo_keep(token, {"model": _viewing,
		"ticket": str(ticket["ticket"]), "words": words})
	_make_posting = false
	var said: Variant = kept.get("body")
	if int(kept.get("code", 0)) == 0:
		# Kept or not, nobody here can tell: looked for before it is sent again.
		_make_said["refused"] = "No answer came. Your photo may be on the model's page already: " \
			+ "look there before you post it again."
		card.call("refused", _make_said["refused"], SharedModels.link_for(_viewing) + "#builds")
		return
	if int(kept.get("code", 0)) != 201 or not said is Dictionary:
		_make_said["refused"] = SharedModels.trouble(kept, "That did not work just now.")
		card.call("refused", _make_said["refused"])
		return
	_make_said["keeps"] = int(_make_said["keeps"]) + 1
	_make_said["refused"] = ""
	var photo: Dictionary = said
	var url: String = str(photo.get("page", ""))
	if url.is_empty():
		url = SharedModels.link_for(_viewing) + "#photo-" + str(photo.get("id", ""))
	for one: Control in _make_cards():
		one.call("posted", url)
	# One fewer it may add: asked again at the next end.
	_make_known = false
	_forget_make()


## Nobody signed in: the sign-in in place, over the step player or the
## viewer, the photo and the words kept on [param card] meanwhile.
func _ask_make_sign_in(card: Control) -> void:
	var account: Account = _visitor_account()
	if account == null or account.state == Account.State.NOT_NEEDED:
		card.call("refused", "Sign in to add a photo of your build: we email you a code, no password.")
		return
	if _make_gate == null:
		_make_gate = SignInGate.new()
		_make_gate.purpose = "Sign in to post your build"
		_make_gate.setup(account)
		_over_dialogs(_make_gate)
		_make_gate.let_in.connect(_make_let_in)
		_make_gate.dismissed.connect(_make_dismissed)
	_make_for = card
	_make_said["sign_in"] = int(_make_said["sign_in"]) + 1
	_keep_make(card)
	# Over every panel, the step player's too.
	_make_gate.move_to_front()
	_make_gate.ask()


## Signed in from the card: back to it as it was, the photo there, ready to
## Post.
func _make_let_in() -> void:
	_make_said["let_in"] = int(_make_said["let_in"]) + 1
	_forget_make()
	_make_known = false
	if is_instance_valid(_make_for):
		_make_for.call("say", "Signed in: press Post to post your photo.", true)
	_offer_make()


func _make_dismissed() -> void:
	_forget_make()
	if is_instance_valid(_make_for):
		_make_for.call("say", "")


## The photo and the words on [param card] kept for this tab while the
## sign-in is up: orangecheck's goes by the site's own sign-in and comes back
## to this address (SignInForm._to_orangecheck), and the photo is there again
## (_bring_back_make). The card's copy at most 1,600 px, handed to the page
## as an argument, never written into a script for it to parse.
func _keep_make(card: Control) -> void:
	if not OS.has_feature("web"):
		return
	var storage: JavaScriptObject = JavaScriptBridge.get_interface("sessionStorage")
	var small: PackedByteArray = card.get("small")
	if storage == null or small.is_empty():
		return
	storage.setItem(MAKE_KEPT + _viewing, JSON.stringify({"link": _viewing, "words": card.call("words"),
		"where": "build" if _build_mode.is_open() else "view", "photo": Marshalls.raw_to_base64(small)}))


func _forget_make() -> void:
	if not OS.has_feature("web") or _viewing.is_empty():
		return
	var storage: JavaScriptObject = JavaScriptBridge.get_interface("sessionStorage")
	if storage != null:
		storage.removeItem(MAKE_KEPT + _viewing)


## The photo kept for this link while the sign-in took the page away, back
## on the cards, at the end it was chosen at; the page kept by
## BuildSteps.remember takes the step player there.
func _bring_back_make() -> void:
	if not OS.has_feature("web"):
		return
	var storage: JavaScriptObject = JavaScriptBridge.get_interface("sessionStorage")
	if storage == null:
		return
	var text: Variant = storage.getItem(MAKE_KEPT + _viewing)
	if not text is String or (text as String).is_empty():
		return
	storage.removeItem(MAKE_KEPT + _viewing)
	var reading := JSON.new()
	if reading.parse(text) != OK or not reading.data is Dictionary:
		return
	var kept: Dictionary = reading.data
	var bytes: PackedByteArray = Marshalls.base64_to_raw(str(kept.get("photo", "")))
	if str(kept.get("link", "")) != _viewing or bytes.is_empty():
		return
	_make_count()
	for card: Control in _make_cards():
		card.call("set_words", str(kept.get("words", "")))
		card.call("take", bytes)
	if str(kept.get("where", "")) == "view":
		_share_view.call("show_end", true)
	_offer_make()


## The step player as a check reads it (tools/web/build_flow.mjs,
## share_view_probe): the page and what it says, and what the world draws.
func build_state() -> Dictionary:
	if _build_mode == null:
		return {}
	var said: Dictionary = _build_mode.page_state()
	said["built"] = _built_said.duplicate()
	said["make_said"] = _make_said.duplicate()
	said["make_gate"] = _make_gate != null and _make_gate.visible
	said["party_state"] = _party.call("page_state") if _party != null else {}
	# The bricks this phone was dealt, for a check across two phones.
	said["party_share"] = _party_share.keys() if _party_pages else []
	if not _build_mode.is_open():
		return said
	said["faded"] = _world.faded_ids().size()
	said["fresh"] = _build_pages.fresh(_build_page, _build_part).size() if _build_pages != null else 0
	said["turn_ms"] = roundi(_build_turned_us / 1000.0)
	said["turn_most_ms"] = roundi(_build_turned_most_us / 1000.0)
	said["turn_most"] = _build_turned_most
	said["turn_last"] = _build_turned_last
	said["turn_frames"] = _turn_frames
	said["told_laps"] = _told_laps
	# Counted by the pages, not by asking every brick twice a second.
	said["shown"] = _build_pages.standing(_build_page, _build_part) if _build_pages != null else 0
	# ...and "turned" where the step's designer turned it (BuildSteps.view).
	var from: Vector3 = _build_pages.view(_build_page)["from"] if _build_pages != null \
		else BookletStudio.FRONT
	said["from"] = "back" if from == BookletStudio.BACK \
		else ("front" if from == BookletStudio.FRONT else "turned")
	return said


## The page's address, put right without a reload: the link itself while
## its model is being looked at, and the app's own address once a copy is
## made, so a reload does not make another. Empty is this page with no query.
##
## The link is the model's own page (/m/<id>) since the directory
## (2026-10-13), so the place in the history is marked as the viewer's: a
## reload lands on that page, whose script (web/share-page.js) sees the mark
## and comes straight back here, and someone building from a phone whose tab
## reloaded is not left on the page.
func _set_address(path: String) -> void:
	if not OS.has_feature("web"):
		return
	var to: String = JSON.stringify(path) if not path.is_empty() else "location.pathname"
	var mark: String = "null"
	# A link that plays a motion keeps it (?motion=), which the page sends
	# on to the viewer again.
	var bare: String = path.get_slice("?", 0)
	if bare.begins_with("/m/") and SharedModels.is_id(bare.trim_prefix("/m/")):
		mark = JSON.stringify({"brickworksViewer": bare.trim_prefix("/m/")})
	JavaScriptBridge.eval("history.replaceState(%s, '', %s)" % [mark, to], true)


## The longest [method _address_once_kept] waits for the browser to store the
## working model, in ms: past it the address is put as asked all the same.
const KEPT_WAIT_MS := 120000


## [param path] put in the address once the model just opened from it
## (?library=, ?copy=) is in this tab's storage: the working model written
## at the next frame (ModelStore.write_soon, written) and the browser's word
## that it landed (ModelStore.stored, which follows the newest write of it).
## Till then the address goes on asking for that model, so a reload opens it
## again. Taken off at once, a reload before the autosave was written (2.5 s
## after the open) or stored landed on an empty "Untitled", the set gone and
## nothing to say so; with a set's loading screen still up (openreview F1,
## 2026-11-24). Never awaited by an open: the open goes on meanwhile.
func _address_once_kept(path: String) -> void:
	var since: int = Time.get_ticks_msec()
	_store.write_soon()
	while not _store.written() and Time.get_ticks_msec() - since < KEPT_WAIT_MS:
		await get_tree().process_frame
	while not ModelStore.stored(ModelStore.autosave()) and Time.get_ticks_msec() - since < KEPT_WAIT_MS:
		await get_tree().create_timer(0.2).timeout
	_set_address(path)


## The share panel, asked for by the address (/app?share, _share_asked):
## once the model is back and who is here is known (signed out, the panel
## is the door: Sign in to publish), and the address put back to /app, so a
## reload does not ask again.
func _maybe_share() -> void:
	if not _share_asked or not _first_open_done or _account == null or not _account.known():
		return
	_share_asked = false
	_set_address("")
	if _share_panel_made == null or not _share_panel_made.visible:
		_share_wanted()


## Copy a shared model into this person's own models (/app?copy=<id>): once
## who is here is known, signed in or not (the studio is anybody's,
## trystudio: a stranger's copy is saved on this device and goes up to the
## account at a sign-in, CloudModels), and whatever was on the baseplate is
## back. That is kept first if it was not saved, so following a link never
## loses work.
## The copy is saved under its own name, never over one of theirs, and has
## no link: it is theirs to change and to share as their own. It does know
## which link it came from (ModelStore.remixed_from), so when they share
## it, its page says what it was remixed from.
##
## The model asked for is on the baseplate already when this tab opened it
## at start (_open_asked): a stranger saw it behind the sign-in screen, and
## it is saved as theirs the moment they are in, nothing fetched again. A
## copy of the same link made before on this device (a reload after it, a
## second tab, the button pressed twice, the link again a day on) is opened,
## never made again (AskedCopy), and so is the model this browser shared at
## the link (its page's Open in the studio, for its maker). Saved, it is
## framed, and three first things to do with it are offered once
## (FirstActs).
##
## The copy is named as theirs, "<the link's name>, my version" in the
## person's language ([method _my_version]): it was "My first house", the
## original's name, in its tab, Welcome back and the link they sent back to
## the person who made My first house (uxaudit11 #5).
func _maybe_copy() -> void:
	if _copying.is_empty() or _copy_started or not _first_open_done \
			or _account == null or not _account.known():
		return
	_copy_started = true
	# The copy's open, carried from here past the fetch: it lands only over the
	# model open now, which its own open moves on (open_text_fetched).
	var by: Builder.Intent = Builder.carry()
	var person: String = _person()
	if await _open_made(person, by):
		return
	# A link this browser made, its model no longer here: fetched as theirs,
	# at its link (as Welcome back's Shared by you opens one), not a copy
	# credited to itself.
	if not AskedCopy.shared(_copying).is_empty():
		_copy_own = true
	var name: String = _store.title if not _asked_open or _copy_of.is_empty() else _copy_of
	if not _asked_open:
		_bar.say("Copying the shared model…")
		var answer: Dictionary = await _shared.fetch(_copying, _viewing_version)
		if int(answer["code"]) != 200 or not answer["body"] is Dictionary:
			_set_address("")
			# The error pattern (ModelBar.trouble): a link to nothing says so
			# with See the gallery; Brickworks not answering, with Retry.
			var code: int = int(answer["code"])
			if code == 404 or code == 410:
				_link_led_nowhere(_copying)
			else:
				_bar.trouble("copy_link", "%s %s" % [tr("The shared model could not be copied."),
					SharedModels.trouble(answer, tr("Brickworks did not answer as it should."))],
					tr("Retry"), func() -> void:
						_copy_started = false
						_maybe_copy(), "", true)
			return
		var shared: Dictionary = answer["body"]
		# Its lots' pictures for the studio's step bar, as the viewer's
		# (_view_shared).
		LotPictures.offer(shared, _thumbnails)
		name = str(shared.get("name", "Shared model"))
		_copy_of = name
		_copy_listed = bool(shared.get("listed", false))
		# The person's work kept first; the car untouched is none of it
		# (car_untouched), the car with a view kept on it is.
		if _store.has_unsaved_work():
			_store.save_as(_store.unused_name(_store.title if _store.title != ModelStore.UNTITLED
				else "Untitled"))
		var result: Dictionary = await _store.open_text_fetched(by, str(shared.get("model", "")), name)
		if not str(result["error"]).is_empty():
			_set_address("")
			_not_copied(shared, name, result)
			return
		_credit_copy(shared)
		AskedCopy.mark_shown(_copying)
		_bar.opened.emit(int(result["placed"]))
	if _copy_own:
		_store.share_id = _copying
		_store.remixed_from = ""
		_store.remixed_from_version = 0
		_store.credit = {}
	# This week's quick build, when the link is its template: asked once the
	# copy is open and never waited on, so the copy opens as quickly as any.
	_ask_prompt(_copying)
	# The copy on the baseplate: another model opened while its parts arrive
	# is never saved into their models under the link's name, nor marked as
	# the link's copy (pubbind). The address is kept: a reload makes it.
	var copy: int = _store.model_now()
	var since: int = Time.get_ticks_msec()
	while not _store.awaited.is_empty() and Time.get_ticks_msec() - since < 120000 \
			and _store.model_now() == copy:
		_bar.say("Copying “%s” — %d parts on their way…" % [name, _store.awaited.size()])
		await get_tree().create_timer(0.3).timeout
	if _store.model_now() != copy:
		_bar.say("“%s” was not copied into your models: another model was opened" % name)
		return
	if not _store.awaited.is_empty():
		# The address and this tab's mark are kept: a reload finishes it.
		_bar.say("“%s” is open, but %d parts did not arrive: save it once they have" % [
			name, _store.awaited.size()])
		return
	# Made meanwhile in another tab on the same link (two tabs let in by one
	# sign-in): that one, not a second.
	if await _open_made(person, by):
		return
	if _store.model_now() != copy:
		_bar.say("“%s” was not copied into your models: another model was opened" % name)
		return
	# A copy of this week's quick build's template is named for the week, in
	# the person's language ("Kleine Werkstatt, my entry"), never the
	# template's English name with "meine Version" after it (uxaudit13 #7).
	var week: Dictionary = {} if _copy_own else _week_of(_copying)
	var kept: String = _store.unused_name(name if _copy_own else (_my_version(name) if week.is_empty()
		else tr("%s, my entry") % SharedModels.worded(week, "title")))
	if not _store.save_as(kept):
		_bar.say("Could not save “%s” into your models: File › Save as… keeps it" % kept)
		return
	_asked_open = false
	_copy_made = kept
	# Framed whole now that every part is down: framed at the start, a model
	# whose parts were still on their way was framed small.
	_camera.frame(_built_bounds())
	if _offer != null:
		_offer.visible = false
	if _copy_own:
		_copy_own = false
		AskedCopy.mark_shared(_copying, kept)
		_bar.say(tr("“%s” is on this device now: Publish updates its link") % kept)
		return
	AskedCopy.mark_made(_copying, person, kept, name, _copy_listed)
	_copy_sent_to_them = not _copy_listed and not _copy_from_start
	_copy_is_theirs(kept)
	_bar.say("“%s” is in your models now, yours to change — %s"
		% [kept, ModelBar.credit_words(_store.credit)])
	await _offer_first_acts(kept, person)


## The link's copy [param kept], on the plate as the person's own (made now,
## or made a moment ago and opened again): the studio saved it, so the
## studio keeps it at each pause after a change, as a build it kept by a
## name (KeepByName.adopt); and the page is told, step by step from here
## (web/tally.js STUDIO_ACTS, loop2): opened, its first change, that change
## kept, and their own version shared. Before, a changed copy kept only at a
## Save nobody pressed, and nothing counted a link's way to a copy.
func _copy_is_theirs(kept: String) -> void:
	_copy_changed = false
	if _keep_by_name != null:
		_keep_by_name.call("adopt", _store.model_now(), kept)
	Account.tell_act(COPY_OPENED)


## What the page's counter is told of a link's copy (web/tally.js STUDIO_ACTS; its
## share, SharePanel.COPY_SHARED).
const COPY_OPENED := "studio.copy_opened"
const COPY_CHANGED := "studio.copy_changed"
const COPY_KEPT := "studio.copy_kept"
## Whether the copy on the plate was changed since it was made or opened.
var _copy_changed: bool = false


## Whether the model on the plate is the link's copy this run made or opened.
func _on_copy() -> bool:
	return not _copy_made.is_empty() and _store != null and _store.title == _copy_made \
		and not _store.remixed_from.is_empty()


## Send it back (FirstActs.offer_back; uxaudit11's eleventh, loopfixA): the
## copy on the plate is of a link somebody sent them (by link only, not a
## gallery model nor one begun from Welcome back), has no link of its own yet
## and was not offered it this run.
func _send_back_wanted() -> bool:
	return _copy_sent_to_them and _on_copy() and _store.share_id.is_empty() \
		and _send_back_for != _copy_made and _viewing.is_empty()


## The copy's first change kept: Send it back in the bar, in the three first
## acts' place (or where they were), once a copy.
func _offer_send_back() -> void:
	# The week's quick build's bar stays: its Enter it is the copy's way on.
	if _first_acts == null or not _send_back_wanted() or not _first_acts.week().is_empty():
		return
	_send_back_for = _copy_made
	_first_acts.offer_back(_copy_of if not _copy_of.is_empty() else _store.title)


## The copy Send it back was offered for this run.
var _send_back_for: String = ""


## While Send it back shows ([param on]), the studio's Share (the bar's, a
## phone's top bar's) steps down to secondary: one yellow on screen, the
## act of the moment's (the lead, 12-12); yellow again once the bar goes.
func _share_steps_down(on: bool) -> void:
	var role: StringName = &"SecondaryButton" if on else &"PrimaryButton"
	if _bar != null and _bar.share_button != null:
		_bar.share_button.theme_type_variation = role
	if _phone != null:
		_phone.call("share_as", role)


## Send it back pressed: the copy's own link made in the same press, with no
## account (the Share panel's own publish, its panel left closed: counted as
## studio.copy_shared, named as the copy is), then sent: on a phone the
## device's own share sheet (navigator.share), where the chat the link came
## from is a tap away; at a desk, copied. Pressed again once it is made, it
## sends (or copies) the same link again. Where no link can be made here
## (Share needs the account on this deployment, or Brickworks did not answer),
## the bar says why and its button opens Share.
func _send_it_back() -> void:
	if _first_acts == null or _share_panel == null:
		return
	var state: String = _first_acts.back_state()
	if state == "made":
		_send_link(_first_acts.link())
		return
	if state == "failed":
		if not _share_panel.visible:
			_share_panel.open()
		return
	if state != "offer" or not _on_copy():
		return
	var press: int = _store.model_now()
	_first_acts.sending()
	var up: String = str(await _share_panel.call("make_link"))
	if _store.model_now() != press or _first_acts.back_state() != "making":
		return
	if up.is_empty():
		var why: String = str(_share_panel.call("trouble"))
		_first_acts.send_failed(why if not why.is_empty() else tr("No link was made just now."))
		return
	var url: String = str(_share_panel.call("link"))
	var sheet: bool = _sends_by_sheet()
	_first_acts.sent(url, sheet)
	_send_link(url)


## Send it back's link made, its "Email me when someone opens it" pressed
## (FirstActs, growthA): Share opened on that link, the line under it with
## its field ready (SharePanel.focus_watch), the one place the ask is.
func _watch_sent_link() -> void:
	if _share_panel == null:
		return
	if not _share_panel.visible:
		_share_panel.open()
	_share_panel.call("focus_watch")


## Whether this device sends a link by its own share sheet (a phone or a
## tablet's browser, as the site's pages decide: navigator.share and a
## coarse pointer), rather than by the clipboard.
static func _sends_by_sheet() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval(
		"typeof navigator.share === 'function' && matchMedia('(pointer: coarse)').matches", true))


## [param url] sent: the device's share sheet with it where it has one (a
## browser lets a page open it only just after a press: past that, the bar's
## Send is the press that opens it), else on the clipboard.
func _send_link(url: String) -> void:
	if url.is_empty():
		return
	if not _sends_by_sheet():
		DisplayServer.clipboard_set(url)
		return
	JavaScriptBridge.eval(("(function(){try{navigator.share({title:%s,url:%s}).then(function(){"
		+ "window.brickworksSent='shared'},function(e){window.brickworksSent=(e&&e.name)||'failed'})}"
		+ "catch(e){window.brickworksSent=(e&&e.name)||'failed'}})()") % [
		JSON.stringify(_store.title), JSON.stringify(url)], true)


## A link's model [param name] that did not open here ([param result], its
## answer [param shared]), said above the model until the person has read
## it, not in a status line gone in seconds over whatever the baseplate had.
## One none of whose parts this build can show is kept in their models as it
## was shared, credited to the link (ModelStore.keep_unopened_copy), as a
## working model none of whose parts came back is kept: a later build that
## has them opens it. Nothing on the baseplate is saved as the copy.
## Before, the example car stood where the copy would be, and the next Save
## put "Car" among their models while the link's parts were in no file
## (viewreview F2, 2026-11-24).
func _not_copied(shared: Dictionary, name: String, result: Dictionary) -> void:
	var why: String = str(result["error"])
	var missing: Dictionary = result.get("missing_ids", {})
	var kept: String = ""
	if not missing.is_empty() and int(result.get("placed", 0)) == 0:
		kept = _store.keep_unopened_copy(str(shared.get("model", "")), name, _copying,
			maxi(int(shared.get("version", 0)), 0), SharedModels.credit_of(shared, _copying))
	var said: String = ("“%s” could not be copied: %s. It is kept as it was shared, as “%s” in "
		+ "File › Open, for a later version of Brickworks to open; nothing else was saved.") % [
			name, why, kept] if not kept.is_empty() \
		else "“%s” could not be copied: %s. Nothing was saved." % [name, why]
	# Nor is the example car the copy was to replace left in its place: Save
	# put "Car" among their models as if it were the copy (F2). The person's
	# own work on the baseplate stays as it was.
	if car_untouched():
		clear_model()
	_bar.say("“%s” could not be copied." % name)
	if _restore_notice != null:
		_restore_notice.tell(said)


## The first acts on [param person]'s copy [param kept], offered once the
## sign-in screen has gone (a new account's age question and welcome come
## after the code), so nothing pressed there puts it away. The link stays in
## the address till then: a reload behind the age question opens the copy
## made (_open_made) and still offers them, where with the address gone it
## came back as a model with nothing to say what to do with it, the
## assistant's offer in their place (fmfin, 2026-11-23). Offered to a person
## once ever on this device (FirstActs.offer).
func _offer_first_acts(kept: String, person: String) -> void:
	while _gated():
		await get_tree().create_timer(0.25).timeout
	# Let go once the copy is in this tab's storage, the offer not waiting.
	_address_once_kept("")
	# A copy of this week's quick build's template: the week's own bar, its
	# brief and Enter it, every time (uxaudit13 #7), not the remix's acts.
	var week: Dictionary = _week_of(_store.remixed_from)
	var shown: bool = false
	if _store.title == kept:
		if not week.is_empty():
			_first_acts.offer_week(week)
			shown = true
			# Its line, told already where the answer came first: the bar says it.
			if _prompt_notice != null:
				_prompt_notice.dismiss()
		else:
			shown = _first_acts.offer(kept, person)
	if shown and _first_acts.is_bar():
		# At a desk it takes the head of the model's column, and the copy was
		# framed before it did: framed again once it is laid, so the model
		# stands clear of it (_model_over), never under it.
		await get_tree().process_frame
		await get_tree().process_frame
		if _store.title == kept and _first_acts.visible:
			_camera.frame(_built_bounds())


## This device's own version of the link, opened in place of making another:
## the copy [param person] made of it before (a minute or a month ago: the
## one they changed), or the model this browser shared at it (its maker's,
## from its page's Open in the studio). True when there is one. The working
## model is kept first if it is work of the person's own, as a copy's open
## keeps it.
func _open_made(person: String, by: Builder.Intent) -> bool:
	var made: String = _shared_here()
	var own: bool = not made.is_empty()
	if not own:
		made = _made_here(person)
	if made.is_empty():
		return false
	# Made in another tab, its file reaches this tab's user:// a moment after
	# that tab stored it (src/boot/shell.html copies other tabs' writes in).
	var waited: float = 0.0
	while not FileAccess.file_exists(ModelStore.saved_path(made)) and waited < MADE_ELSEWHERE_S:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	if not FileAccess.file_exists(ModelStore.saved_path(made)):
		return false
	if not own:
		_copy_made = made
		var known: Dictionary = AskedCopy.copy_of(_copying, person)
		if known.is_empty():
			known = AskedCopy.copy_of(_copying, "here")
		_copy_of = str(known.get("of", ""))
		_copy_sent_to_them = not bool(known.get("listed", false)) and not _copy_from_start
	# Open in a tab already (by its file: a "…, my version" copy's title keeps
	# the comma its file name loses): that tab, never a second.
	var there: DocView = _view_holding(ModelStore.saved_path(made))
	if there != null:
		if there != _docs.active():
			show_tab(there)
	else:
		if not _asked_open and _store.has_unsaved_work():
			_store.save_as(_store.unused_name(_store.title if _store.title != ModelStore.UNTITLED
				else "Untitled"))
		var opened: Variant = await Builder.on_wait(by, _bar.open_with_progress.bind(ModelStore.saved_path(made)))
		if opened is int and int(opened) >= 0:
			_bar.opened.emit(int(opened))
	_asked_open = false
	if own:
		_copy_own = false
		_address_once_kept("")
		_bar.say(tr("“%s” is yours, shared at this link: Share updates it") % made)
		return true
	if _store.known_path() == ModelStore.saved_path(made) and not _copy_own:
		_copy_is_theirs(made)
	_bar.say(tr("“%s” is your version of it: opened, not copied again") % made)
	await _offer_first_acts(made, person)
	return true


## The copy of the link [param person] made on this device, or that this
## device made before anybody signed in ("here", a stranger's copy:
## trystudio), which is theirs once they are in, their models going up to the
## account (CloudModels); "" for none. Signed in after a guest's copy, the
## same link again opened that copy, never a second.
func _made_here(person: String) -> String:
	var made: String = AskedCopy.made(_copying, person)
	if made.is_empty() and person != "here":
		made = AskedCopy.made(_copying, "here")
	return made


## The model this browser shared at the link being opened, while it is still
## among their models here; "" for none.
func _shared_here() -> String:
	var name: String = AskedCopy.shared(_copying)
	return name if not name.is_empty() and FileAccess.file_exists(ModelStore.saved_path(name)) else ""


## A copy of the model named [param name], as theirs: "<name>, my version" in
## the person's language, and a copy of a copy that is so named already
## keeps its name (the person who made it, sent their version back, copies
## that), never "…, my version, my version".
func _my_version(name: String) -> String:
	var pattern: String = tr("%s, my version")
	var suffix: String = pattern.replace("%s", "")
	if pattern.begins_with("%s") and name.ends_with(suffix):
		return name
	return pattern % name


## Who is signed in, as this device keeps what was offered to whom: the
## account's id, its address while the id is not known, or "here" for
## nobody signed in (a guest) or a deployment with no accounts.
func _person() -> String:
	if _account == null:
		return "here"
	if not _account.user_id.is_empty():
		return _account.user_id
	return _account.email if not _account.email.is_empty() else "here"


## The copy credited to the link it came from: which link and version, its
## designer and licence (shown in Properties, Inspector); no link of its own.
func _credit_copy(shared: Dictionary) -> void:
	_store.share_id = ""
	_store.remixed_from = _copying
	# And which version of it: what its page says the copy was made of.
	_store.remixed_from_version = maxi(int(shared.get("version", 0)), 0)
	_store.credit = SharedModels.credit_of(shared, _copying)
	# A set's version: its step bar up in Simple, now its credit says so.
	_steps_in_simple.call_deferred()


## Open in Brickworks (/app?copy=<id>), at start: the model asked for on the
## baseplate in place of the example car, or of the model saved last, with
## [param placed] the parts the working model brought back. _maybe_copy
## saves it into their models once who is here is known, a stranger's too
## (trystudio). The working model brought back is left alone: it is this tab's
## asked-for model from before a reload (AskedCopy.shown_here, and it says
## it came from this link), or work of the person's own, which _maybe_copy
## keeps first. Signed in already with a copy of it made a moment ago, that
## copy (a second tab). The parts on the baseplate or on their way, or 0
## when it could not be fetched, and the example car opens as ever.
func _open_asked(placed: int) -> int:
	# The open asked for, carried past the link's fetch (open_text_fetched).
	var by: Builder.Intent = Builder.carry()
	if placed > 0:
		_asked_open = AskedCopy.shown_here(_copying) and _store.remixed_from == _copying
		# The example car as it shipped, back from a first visit's autosave,
		# is nobody's work: the model asked for goes in its place.
		if _asked_open or not _store.example or _store.has_unsaved_work():
			return placed
	# The model this browser shared at the link: theirs, opened as it is here,
	# whoever is signed in (its maker's Open in the studio on its page).
	if not _shared_here().is_empty():
		return _open(ModelStore.saved_path(_shared_here()))
	# Their copy made here before, opened as it is, the account known or not
	# yet (who is here as far as this device says: _person, else a guest's
	# "here"). Asked only once the account was known, the link's model was
	# fetched and opened at start meanwhile, and its open landed over their
	# version a moment after _open_made had opened it: at a desk, a day on,
	# Open your version left the original on the plate ("Opened Car · 61
	# parts"), its tab the original's (loopfixA's recipient_flow --back).
	var made: String = _made_here(_person())
	if not made.is_empty() and FileAccess.file_exists(ModelStore.saved_path(made)):
		return _open(ModelStore.saved_path(made))
	var answer: Dictionary = await _shared.fetch(_copying, _viewing_version)
	if int(answer["code"]) != 200 or not answer["body"] is Dictionary:
		return 0
	var shared: Dictionary = answer["body"]
	LotPictures.offer(shared, _thumbnails)
	var name: String = str(shared.get("name", "Shared model"))
	_copy_of = name
	_copy_listed = bool(shared.get("listed", false))
	var result: Dictionary = await _store.open_text_fetched(by, str(shared.get("model", "")), name)
	if not str(result["error"]).is_empty():
		return 0
	# Called by the name its page gave it, as the viewer calls a shared model
	# (_view_shared): the file's own first line can say another ("House"
	# for the gallery's "First Minute Probe House"), and the copy was saved
	# under that while the sign-in screen promised the page's.
	_store.title = name
	_credit_copy(shared)
	_asked_open = true
	_asked_opened_now = true
	AskedCopy.mark_shown(_copying)
	return int(result["placed"]) + _store.awaited.size()


## The first acts on a copy just made (FirstActs), each the app's own way:
## the Paint tool with the colours out; the parts, their search ready; the
## timeline from its first step.
func _first_recolour() -> void:
	_verbs.set_mode("paint")
	if _phone != null:
		_phone.call("_chose", "colour")
	elif _bin_dock != null and not _bin_dock.is_open():
		_bin_dock.set_open(true)
	_bar.say("Paint: pick a colour, then a part to paint it that colour")


func _first_add() -> void:
	# Simple's tray is its parts, on screen already: Full's hidden bin is
	# not opened nor its search given the keys (simplereview F2).
	if _layer == &"simple":
		return
	if _phone != null:
		_phone.call("_chose", "parts")
	else:
		if _bin_dock != null and not _bin_dock.is_open():
			_bin_dock.set_open(true)
		parts_finder().call(&"focus_search")
	_bar.say("Pick a part, then where it goes on the model")


func _first_build_it() -> void:
	if not _steps.is_playing_back() and not _steps.is_starting():
		await _toggle_steps()
	if _steps.is_playing_back():
		_steps.to_start()


## This week's quick build, when [param template] is the model it starts
## from (SharedModels.prompt_of): its title, its brief and the day to publish
## it by, said above the model with Got it, and kept with the copy in memory
## (ModelStore.prompt) for Share. Nothing is said when it is not one, or
## nothing answers, nor when the copy has gone by the time it answers.
##
## Above the model as every notice is (_notices), not over it: on a phone
## its words over its button, as wide as the phone, and only so much of a
## long brief that the strip stays clear of the model (prompt_probe).
func _ask_prompt(template: String) -> void:
	var prompt: Dictionary = await _shared.prompt_of(template)
	if prompt.is_empty() or _store.remixed_from != template:
		return
	_store.prompt = prompt
	if _prompt_notice == null:
		_prompt_notice = RestoreNotice.new()
		_prompt_notice.key = "prompt_got_it"
		_prompt_notice.title = "Challenge"
		_notices.get_child(0).add_child(_prompt_notice)
		# About the copy, not whatever is opened or begun after it.
		_bar.opened.connect(func(_bricks: int) -> void: _prompt_notice.dismiss())
		_bar.started_new.connect(_prompt_notice.dismiss)
		_bar.cleared.connect(_prompt_notice.dismiss)
		if _challenge_line != null:
			_challenge_line.set("prompt_notice", _prompt_notice)
	# Its name drawn as written, in the language where the console gave it
	# its words (SharedModels.worded), else as it was set.
	Language.keep_name(SharedModels.worded(prompt, "title"))
	# The copy's remix acts up already (the answer came after them): the
	# week's own bar in their place (uxaudit13 #7).
	if _first_acts != null and _first_acts.mode() == "acts" and _on_copy():
		_first_acts.offer_week(prompt)
	# The week said once: by its bar where it shows (Enter it with it), else
	# by this line. Both on a phone stood a strip over the model's top
	# (prompt_probe at 390, polish2).
	if _week_bar_shown():
		_prompt_notice.dismiss()
	else:
		_prompt_notice.tell(SharedModels.prompt_line(prompt,
			SharedModels.BRIEF_ON_A_PHONE if _phone != null else -1))


## Whether the week's quick build's bar (FirstActs.offer_week) says the week.
func _week_bar_shown() -> bool:
	return _first_acts != null and not _first_acts.week().is_empty()


## The longest brief an address may draft.
const BRIEF_MOST := 2000


## /app?parts=<set>: the bin shows that set's parts, from its inventory
## (SetInventories, the shards My collection reads), and &brief= is put in
## the assistant's box, not sent. Once, at the first open.
func _maybe_fill_bin() -> void:
	if not _brief_draft.is_empty() and _chat_made != null:
		_chat_made.draft(_brief_draft)
		_brief_draft = ""
	if _bin_set.is_empty() or _bin == null:
		return
	var number: String = SetInventories.normal(_bin_set)
	_bin_set = ""
	# Taken off the address, so a reload is the app's own.
	_set_address("")
	var shown: int = await _bin.build_from(PackedStringArray([number]))
	if shown == 0:
		_bar.say("Could not find set %s's parts: %s" % [number, _bin.trouble])
		return
	if _bin_dock != null and not _bin_dock.is_open():
		_bin_dock.set_open(true)
	_bar.say("Building from the parts of %s: %d kinds of part" % [_bin.set_showing(), shown])


## A model of the library opened in this tab (?library=<id>, from
## LibraryDialog's Open): fetched, opened on the empty baseplate a new tab
## begins on, and credited to whoever made it ([member ModelStore.credit]).
## The status bar says it is coming, and why when it cannot. Over work not
## saved (the address typed into a tab that had some, whose reload brought
## it back) the person is asked first, as every other open asks
## (ModelBar.ask_to_replace): it was left on the baseplate with only a line
## in the status bar to say the set had not opened (walk180, A8).
func _maybe_open_library() -> void:
	if _from_library.is_empty():
		return
	var id: String = _from_library
	_from_library = ""
	var build: bool = _from_library_build
	_from_library_build = false
	# The open, carried past the fetch and the question to the open itself
	# (open_text_with_progress).
	var by: Builder.Intent = Builder.carry()
	# Asked for at once, not once the bar is drawn: the network holds no
	# frame, and a browser drawing in software drew it a second later.
	var job: Working.Job = Working.begin("Fetching %s from the library…" % id)
	var got: Dictionary = await _model_library.fetch_model(id, job)
	var entry: Dictionary = got["entry"]
	job.end()
	# Not opened, the address asks for it no more: a reload would only fail
	# again, or ask again what the person said no to.
	if entry.is_empty():
		_set_address("")
		_bar.say("Could not open it: %s" % _model_library.trouble)
		return
	var title: String = ModelLibrary.title_of(entry)
	if not str(got["error"]).is_empty():
		_set_address("")
		_bar.say("Could not open %s: %s" % [title, got["error"]])
		return
	if not await _bar.ask_to_replace("“%s”" % title, by):
		_set_address("")
		return
	if _assistant_made != null:
		_assistant_made.forget_built()
	var result: Dictionary = ModelBar.refused_open(await Builder.on_wait(by,
		_bar.open_text_with_progress.bind(str(got["text"]), title)))
	var placed: int = int(result["placed"])
	# Not by the parts placed or on their way: a model of none opens, and
	# those on their way may be the last model's.
	if not str(result["error"]).is_empty():
		_set_address("")
		_bar.say("Could not open %s: %s" % [title, result["error"]])
		return
	_store.credit = ModelLibrary.credit_of(entry)
	_store.touch()
	# Opened, the address lets it go only once this tab's storage holds it.
	_address_once_kept("")
	_bar.opened.emit(placed)
	_bar.say("Opened %s — %s%s%s" % [title, ModelBar.credit_words(_store.credit),
		ModelBar.left_out_words(result, false), ModelBar.looks_words(_store)])
	# An official set, as it is: only a part with no file is asked about.
	_bar.offer_moved(false)
	if build:
		await _build_from_step_one()


## The parts of the model the page's address opens (?library=, ?view=,
## ?copy=) whose geometry [method _ask_early_model] asked for, by the name
## each is laid under.
var _early_parts: Array = []
## Whether [method _ask_early_model] has asked for them: the model's text was
## here, from the page, as the app was made. A shared model's (?view=,
## ?copy=) is then opened under the page's screen ([method _await_early_model],
## [method _show_whole]); a set's when its entry is here too
## (ModelLibrary.early_here).
var _early_asked: bool = false
## The longest the page's screen waits for them, in ms: past it the model
## opens and the rest are put down as they come.
const EARLY_SET_WAIT_MS := 2000
## The longest the page's screen waits for a shared link's answer that had
## not come when the studio was made, in ms ([method _await_early_link]):
## with the parts' wait it stays inside the screen's own bound (shell.html's
## SET_SHOWN_MOST, 6 s after "ui").
const EARLY_LINK_WAIT_MS := 3000


## A shared link's answer (?view=, ?copy=), asked for by the page as it
## loaded and not come when the studio was made, waited for under the page's
## screen, which says the model is being fetched, with nothing drawn and
## nothing moving, [constant EARLY_LINK_WAIT_MS] at most; its parts asked for
## the frame it comes ([method _ask_early_model]). The page takes the reply
## in on its own thread, which the engine's start held for 10 s in one go:
## a reply that came meanwhile was not seen at "ui", the studio was shown
## empty, and the model opened in it 2.2 s later with 38 of its parts still
## to come (diag_v2, 2026-11-24). Not come by then, or not the model (a link
## that is gone), it goes on as before: the screen lifts on the studio and
## the viewer or the copy says what it waits for.
func _await_early_link() -> void:
	var id: String = _viewing if not _viewing.is_empty() else _copying
	if _early_asked or not SharedModels.early_coming(id, _viewing_version):
		return
	get_tree().paused = true
	GpuFence.hold()
	_tell_boot("window.brickworksBootFetching && window.brickworksBootFetching()")
	var until: int = Time.get_ticks_msec() + EARLY_LINK_WAIT_MS
	while Time.get_ticks_msec() < until and SharedModels.early_coming(id, _viewing_version):
		await get_tree().process_frame
	_ask_early_model()
	if _early_asked:
		_boot_mark("link")
	GpuFence.let_go()
	get_tree().paused = false


## The model the page's address opens, its text fetched by the page as it
## opened: a set's Make your own version (?library=, ModelLibrary.early_text),
## a shared model's Open in the app or Build it (?view=) and its Open in
## Brickworks (?copy=, both SharedModels.early_model). The geometry of its
## parts this build does not carry asked for now, from where the page heard
## the parts live (ModelLibrary.early_parts_url), and read before anything
## read ahead (PartLibrary.want), so the open in the studio's first frame
## puts every part down ([method _await_early_model]).
##
## Called as soon as the catalogue is read, before the studio is made, and
## again once it is made if the page's fetch had not come by then. Asked as
## the studio was made, the parts bin's read-ahead was asked first and held
## the connection: at a load of 130, 0 of 346-2's 27 came in the 2 s waited,
## and its baseplate, fence and tree came 5 s after the studio showed, the
## grid floor grey where the green baseplate goes (setopen3's strip,
## 2026-11-24). Asked once the studio was up, a shared model's 38 parts came
## 4.7 s after it opened, 8.3 s after the studio (setopen, 2026-11-23). A
## set's only for a file the bar opens in one frame
## (ModelBar.OPENED_AT_ONCE_MOST); a shared model's always opens in one.
func _ask_early_model() -> void:
	if _early_asked or _library == null:
		return
	var text: String = ""
	var name: String = ""
	# The viewer opens its link and nothing else the address asks for.
	if not _viewing.is_empty():
		name = _viewing
		text = SharedModels.early_model(name, _viewing_version)
	elif not _from_library.is_empty():
		text = ModelLibrary.early_text(_from_library)
		name = _from_library
		if text.length() >= ModelBar.OPENED_AT_ONCE_MOST:
			return
	elif not _copying.is_empty():
		name = _copying
		text = SharedModels.early_model(name, _viewing_version)
	if text.is_empty():
		return
	var parsed: LdrModel = LdrModel.parse(text, name)
	if parsed == null:
		return
	if _library.remote_parts.is_empty():
		_library.remote_parts = ModelLibrary.early_parts_url()
	# Fetched for, and read in the frames of, this node's tree: the same
	# host the studio gives it (_build_ui), given now.
	_library.set_fetch_host(self)
	# Quick: a part LDraw keeps for old files by its own number until the
	# index of the ones made now is here (_ask_early_current).
	_early_parts = ModelStore.ask_geometry_in(_library, parsed, true)
	_early_model = parsed
	_early_asked = true
	_ask_early_current()


## The model [method _ask_early_model] asked for quickly, until its parts
## are asked again by the names the open lays them under.
var _early_model: LdrModel = null


## [member _early_model]'s parts asked for again by the names its open lays
## them under, once the index of the parts LDraw makes now is made
## (PartLibrary.current_here), by the parts bin's search on a worker; asked
## for with it before, on the page's thread, the app's start was held 1.4 s
## while that index was made or waited for (viewopen, 2026-11-24). Asked
## twice, nothing is fetched twice.
func _ask_early_current() -> void:
	if _early_model == null or not _library.current_here():
		return
	_early_parts = ModelStore.ask_geometry_in(_library, _early_model)
	_early_model = null


## Until none of [member _early_parts] is on its way, [constant
## EARLY_SET_WAIT_MS] at most, nothing drawn and nothing moving, under the
## page's own screen, still up for a model the address opens (shell.html's
## whenUp), which says how many have come (window.brickworksBootParts). Each
## frame then costs milliseconds, not a studio drawn in software, and each
## part is read here as its bytes come (PartLibrary.read_first_here), this
## thread idle meanwhile.
##
## Then the screen says "Opening the set…" (or the model), and is drawn so, a
## frame before the open: the open and the studio's first frame, drawn with
## the model, hold the page's thread in one go, 5.4 s in a browser drawing in
## software, and nothing on the page can change meanwhile. Whatever it said
## then is what the person read all that while: "0 of 12" though all 12 had
## been read in the first 170 ms (openreview F3, 2026-11-24).
func _await_early_model() -> void:
	var coming: Callable = func() -> int:
		return _early_parts.filter(func(part_id: String) -> bool: return _library.is_on_its_way(part_id)).size()
	_ask_early_current()
	var total: int = coming.call()
	get_tree().paused = true
	GpuFence.hold()
	if total > 0:
		var until: int = Time.get_ticks_msec() + EARLY_SET_WAIT_MS
		var left: int = total
		var told: int = -1
		var here: int = 0
		while left > 0 and Time.get_ticks_msec() < until:
			if left != told:
				_tell_set_parts(total - left, total)
				told = left
			await get_tree().process_frame
			here += _library.read_first_here()
			_ask_early_current()
			left = coming.call()
			total = maxi(total, left)
		_boot_mark("model geometry: %d of %d, %d read here" % [total - left, total, here])
	_tell_boot("window.brickworksBootOpening && window.brickworksBootOpening()")
	await get_tree().process_frame
	GpuFence.let_go()
	get_tree().paused = false


## The model just opened under the page's screen drawn whole in the next
## frame, framed, and then the screen let go ("shown", shell.html's whenUp):
## every batch written at once (BrickWorld.flush_now), not a slice a frame,
## and the view framed on it before that frame, not after. The person's first
## sight of the studio is the whole model, as it stays. Not a model of more
## than [constant SHOWN_WHOLE_MOST] parts, whose batches written in one frame
## would hold the page for seconds: it goes on a slice a frame, as ever.
func _show_whole() -> void:
	if _shown_marked:
		# The studio was shown first (_lift_if_late): framed, and laid a slice
		# a frame on it, the person able to look meanwhile.
		_camera.frame(_built_bounds())
		return
	if _world.brick_count() <= SHOWN_WHOLE_MOST:
		_world.flush_now()
	_camera.frame(_built_bounds())
	await RenderingServer.frame_post_draw
	_mark_shown()


## The most parts [method _show_whole] writes in one frame.
const SHOWN_WHOLE_MOST := 1000
## When the studio was made ("ui"), in this run's ms: the page's screen is
## let go of [constant SHOWN_WHOLE_BY_MS] after it at the latest before a
## shared model's open ([method _lift_if_late]).
var _ui_at: int = 0
## The longest after "ui" a shared model (?view=, ?copy=) may still be opened
## and drawn whole under the page's screen, in ms. The open and the whole
## model's first frame hold the page's thread in one go, 4 to 10 s in a
## browser drawing in software at a load of 35 to 100 (viewopen's diag_v5,
## viewreview's g1 copy), and while they do the screen's own bound
## (shell.html's SET_SHOWN_MOST, 6 s after "ui") cannot lift it: a copy whose
## link answered 2.5 s late was under the screen 14.3 s after the studio was
## made (viewreview F3, 2026-11-24). Its link and parts waited for past this,
## the studio is shown first and the model comes in on it, as before viewopen;
## its open past this, the model is not drawn whole in one frame under the
## screen but a slice a frame on the studio.
const SHOWN_WHOLE_BY_MS := 2000


## The page's screen let go of now, in a frame that draws the studio and no
## model, when a shared model's link and parts took longer than
## [constant SHOWN_WHOLE_BY_MS] after "ui": the model is opened after it, and
## laid a slice a frame on the studio, its parts still coming as they come
## ([method _show_whole] then only frames it). Lifted in the frame the open
## lays it in, the screen came down only once that frame was drawn.
func _lift_if_late() -> void:
	if _shown_marked or Time.get_ticks_msec() - _ui_at <= SHOWN_WHOLE_BY_MS:
		return
	_boot_mark("lifted late")
	_mark_shown()
	await RenderingServer.frame_post_draw


## The page's loading screen let go of, once ("shown"): for an address that
## opens a model it waits for this (shell.html's whenUp), every other lifts
## once the studio is made ("ui").
var _shown_marked: bool = false


## How long after the start is on the screen the last run's crash is told.
const CRASH_SEND_AFTER_S := 4.0


func _mark_shown() -> void:
	if not _shown_marked:
		_shown_marked = true
		_boot_mark("shown")
		# The start is on the screen: a crash from here is not one while
		# starting, and the last run's crash, if it left one, is told now
		# that the start is the person's no longer (CrashReport).
		CrashReport.up()
		get_tree().create_timer(CRASH_SEND_AFTER_S).timeout.connect(_tell_crash)
		# Lifted now, in the frame that drew it, not after the next one.
		_tell_boot("window.brickworksBootShown && window.brickworksBootShown()")
		# Started: a stop from here on holds the session back from no one.
		TabSession.started()
		_say_passed_over()
		_offer_menu()


## The last run's crash told to /admin (CrashReport), and to the person in
## one bell line: after GNOME's Force Quit the next start sent a report and
## said nothing, and nobody learnt that Settings, Updates turns it off
## (desktopwalk, 12-15).
func _tell_crash() -> void:
	await CrashReport.send(self, bool(ShellPrefs.value("crash_reports")))
	CrashReport.tell(func() -> void: _controls.open_at("updates"))


## An AppImage or unpacked .tar.xz offers, quietly in the bell, to add
## itself to the desktop's apps menu (DesktopEntry): its model files and
## brickworks: links then open in it. 0.20.0's AppImage, the download page's
## main button, registered nothing (desktopwalk, 12-15). Offered at each start
## until it is answered, Add it or Not now: 0.20.0 counted it offered as it
## was posted, a dot on the bell behind Welcome, and nothing offered it again
## (desktopwalk2 L4); Settings › General's Add to apps menu always can. An
## entry made before that names a copy moved since is this copy's first
## (DesktopEntry.follow).
func _offer_menu() -> void:
	if OS.has_feature("web") or not DesktopEntry.can_add():
		return
	DesktopEntry.follow()
	if not DesktopEntry.offer_wanted():
		return
	Notices.post("apps_menu", tr("Add Brickworks to your apps menu?"), tr("Add it"), _add_to_apps_menu,
		tr("Your .ldr, .mpd and .io files and brickworks links then open in Brickworks"), "", false, false,
		"", Callable(), [[tr("Not now"), DesktopEntry.offered]])


## The bell's Add it: this copy in the desktop's apps menu (DesktopEntry
## .install), the offer answered, and the bell says how it went.
func _add_to_apps_menu() -> void:
	DesktopEntry.offered()
	var why: String = DesktopEntry.install()
	Notices.post("apps_menu_added", tr("Brickworks is in your apps menu") if why.is_empty()
		else tr("Couldn't add Brickworks to your apps menu"), "", Callable(), why, "", true)


## The desktop window began on a new model because the one before it stopped
## while opening its last (TabSession.passed_over, a model that may crash the
## app as it opens): said in the bell, that model kept, and offered again in
## a window of its own. The web's stop screen says it and offers its Start
## without reopening; the desktop had no word, and reopened it every time.
func _say_passed_over() -> void:
	var left: String = TabSession.passed_over
	if left.is_empty():
		return
	Notices.post("stopped_starting", TabSession.passed_over_words(TabSession.tabs_left(left)),
		tr("Try again"), func() -> void: TabSession.open_another({"session": left}))


## How many of the model's parts have come, said on the page's screen while
## [method _await_early_model] waits for them.
static func _tell_set_parts(done: int, total: int) -> void:
	_tell_boot("window.brickworksBootParts && window.brickworksBootParts(%d, %d)" % [done, total])


## [param call] run on the page, whose loading screen it changes.
static func _tell_boot(call: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(call, true)


## Build it from a set's page (sethub): the model just opened, at its first
## step in the timeline. On the web its parts come as they are wanted, and
## the steps are worked out from all of them (as a viewer's are,
## _view_shared), so this waits for the last, two minutes at most.
func _build_from_step_one() -> void:
	var since: int = Time.get_ticks_msec()
	while not _store.awaited.is_empty() and Time.get_ticks_msec() - since < 120000:
		await get_tree().create_timer(0.3).timeout
	if _steps.is_playing_back() or _steps.is_starting():
		return
	await _toggle_steps(false)


## The mouse in the viewer: a left drag on a part that moves moves it on its
## joint (_play_press); any other left drag turns the view (Shift slides
## it). The right and middle buttons and the wheel are the camera's own
## (CadCamera), as they are in the builder.
func _view_input(event: InputEvent) -> void:
	# A finger's, emulated: the camera turns the view with the finger itself
	# already (CadCamera), and the two together turned it twice; a finger
	# plays by its own events (_play_touch).
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	# Build along: one finger lifted from the model where it came down, the
	# step player up, is Next (a turn or a pinch is the camera's). The camera
	# has seen the lift first and knows whether it travelled.
	if event is InputEventScreenTouch and _build_mode != null and _build_mode.is_open():
		var touch: InputEventScreenTouch = event
		if not touch.pressed and _camera.last_touch_was_a_tap() and _camera.fingers() == 0 \
				and not _over_panel_at(touch.position):
			_build_view_tapped()
		return
	var moved: InputEventMouseMotion = event as InputEventMouseMotion
	if moved != null:
		# Past a few pixels a press on a part is a drag: of the part on its
		# joint if it moves there, else of the view from where it began.
		if _press_brick != 0 and (moved.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 \
				and moved.position.distance_to(_press_at) > DRAG_SLOP:
			var brick: int = _press_brick
			_press_brick = 0
			_grabbing = _play_press(brick, _press_at, _press_hold.held_ms())
			if _grabbing:
				_grab_drag.motion(moved.position)
			else:
				_start_left_nav("turn", _press_at)
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	# A right click on a part, not a turn: Comment on this part (partpins).
	if button != null and button.button_index == MOUSE_BUTTON_RIGHT and not button.pressed \
			and not _camera.turned_rather_than_clicked():
		_pin_offer(button.position, false)
		return
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		if _over_panel_at(button.position):
			return
		_press_at = button.position
		# A section swinging is caught where it is, as a hand would.
		if _grab_drag != null and _grab_drag.is_swinging():
			_grab_drag.catch()
		var brick: int = _play_brick_at(button.position) if not button.shift_pressed else 0
		if brick != 0:
			_press_brick = brick
			_press_hold.start()
			return
		_start_left_nav("slide" if button.shift_pressed else "turn", button.position)
	elif _grabbing:
		_grabbing = false
		_grab_drag.release()
	elif _press_brick != 0:
		# A click on a part, not a drag: nothing to do.
		_press_brick = 0
	elif not _left_nav.is_empty():
		_left_nav = ""
		_camera.end_drag(MOUSE_BUTTON_LEFT)
		# A click on the model, not a turn, while the step player is up: Next
		# (buildalong).
		if _build_mode != null and _build_mode.is_open() \
				and button.position.distance_to(_press_at) <= DRAG_SLOP:
			_build_view_tapped()


# -- play: what moves, moved as built, nothing kept --------------------------------

## The history's depth when the model was ready to play: Reset undoes back to
## it. -1 before then.
var _play_depth: int = -1
## Waiting for the grab to read the model's joints, to say what moves.
var _play_reading: bool = false
## A Reset asked for while a section was still being checked or falling:
## done once it has come to rest.
var _play_reset_due: bool = false
## What moves, as Playable read it: {kind: [brick ids]}, the parts a person
## would take hold of first.
var play_found: Dictionary = {}
## A motion played from its button (_play_motion): its frames, 12 a second,
## drawn over the model (and between, every frame the screen draws) while
## the model already stands where it ends; when it began, and what is said
## once it has played.
var _motion_frames: Array = []
var _motion_began: int = 0
var _motion_said: String = ""
## The link's motion (?motion=), by its name in the model, until it is
## pressed: once the joints are read (_play_frame, _link_draws_only).
## Dropped by anything the visitor presses first.
var _motion_link: String = ""
## The motion played over and over, there and back with a rest at each end
## (_looped), until its button stops it: its name, "" for none, and the
## history's depth before its press, which stopping it goes back to. A drag,
## Reset, another motion or Build it stop it too, as they stop a press.
var _motion_loop: String = ""
var _motion_loop_depth: int = -1
## Whether it stands where it ends, a step kept: a sequence's (each of its
## motions begins where the one before left the model). One motion is
## drawn only, the model left as built, so it need not wait for the steps.
var _motion_loop_kept: bool = false
## How long a motion played over and over rests at each end, ms.
const LOOP_REST_MS := 700
## A press that came while the grab was busy, or the shapes it is judged by
## were on their way: played once they are here (or [constant
## SHAPES_WAIT_MS] after it), not dropped. The parts whose exact shapes it
## waits for (_motion_parts, and any its working out asked for that were
## still on their way), and the motion they are for. And the parts whose
## exact shapes are still to be asked for, a few a frame, from the moment
## the model's parts are all here (_ask_shapes).
var _motion_due: String = ""
var _motion_due_at: int = 0
var _motion_due_loop: bool = false
var _motion_needs: Array = []
var _motion_needs_for: String = ""
## How often the press was worked out again for a shape it found missing.
var _motion_again: int = 0
## A press being worked out a slice a frame (MotionPlayer.pace_on): on a
## phone with the CPU slowed four times two gates' 25 frames took 713 ms of
## one frame. What was pressed, which way, and how long it waited first.
var _motion_paced: RefCounted = null
var _motion_pressed: Dictionary = {}
var _shapes_to_ask: Array = []
## How much of a frame a press works for, ms: the rest of it is the page's.
const MOTION_SLICE_MS := 40.0
## How long a press waits at most for the shapes it is judged by: judged by
## the parts' covers, a motion's first press on the web stopped a gate at
## 6° of 90°, where the shapes let it open (play_flow, on the local relay).
## Its own come first (PartLibrary.prefer_exact), so only a connection that
## has stopped answering waits this long.
const SHAPES_WAIT_MS := 10000
## What the last press played, for a page that checks it (play_flow.mjs):
## its name, which way, each joint from where to where, whether one
## stopped, its frames and what working them out cost, ms.
var _motion_last: Dictionary = {}
## The finger on a part that may move (_play_touch): its index, the part,
## where it came down, and whether it has taken hold.
var _finger: int = -1
var _finger_brick: int = 0
var _finger_at := Vector2.ZERO
## Where the play's finger came down, before [method _play_brick_near] moved it
## onto a part that moves.
var _finger_down := Vector2.ZERO
var _finger_grabbing: bool = false
## What the last finger's coming down and its drag were taken as, for a
## check reading the page: "part", "chain", "not a part", "over a panel",
## "a second finger", "turns the view" (pressed, nothing moved there).
var _finger_said: String = ""
## What the press took hold of, by Playable's word for it ("steering"), or
## "" for a part with no such name; and where the drag last had it.
var _play_kind: String = ""
var _play_at: String = ""
## How the pill names each, at the start of a sentence.
const PLAY_NAMES: Dictionary = {"steering": "The steering", "turntable": "The turntable",
	"boom": "The boom", "doors": "The door", "gears": "The gears", "pneumatics": "The cylinder",
	"actuator": "The actuator", "rack": "The rack"}


## The model is up and its lattice told of every part: the grab reads its
## joints (a worker's work from 300 parts where there are threads), and once
## they are read the viewer says what moves (_play_found).
func _ready_play() -> void:
	if _grab_drag == null or _share_view == null or _share_view.state != "ready":
		return
	_play_depth = _builder.history_depth()
	_play_reading = true
	_grab_drag.set_process(true)


## A link that plays a motion (?motion=), as the model is shown: the
## motion it names found, and the joints read now, beside the steps, not 2 s
## after them, so it opens playing (_play_frame presses it); or, for a name
## the model has no motion of, opened still and said so at once.
func _open_playing() -> void:
	if _viewing_motion.is_empty():
		return
	var motion: Motions.Motion = _world.motions.for_link(_viewing_motion) if _world.motions != null else null
	if motion == null:
		_share_view.link_missing(_viewing_motion)
		return
	_motion_link = motion.name
	var began: int = _view_began
	# The shapes it is judged by (asked for as the model was first shown,
	# _ask_link_shapes), found again for the model as it stands now.
	_motion_needs_for = motion.name
	_motion_needs = _motion_parts(motion)
	_motion_again = 0
	_library.prefer_exact(_motion_needs)
	# How many of them were here as every part was, of how many.
	_view_phases["shapes_here"] = [_motion_needs.filter(func(part_id: String) -> bool:
		return Exact.known(_library, part_id)).size(), _motion_needs.size()]
	# In a browser in one slice where it can be, not a slice a frame: the
	# joints are read from them, and a frame given back was a frame of the
	# house just opened again, 0.8 s and more drawn in software (playweb,
	# 2026-11-07), as ModelStore.SHOWN_SLICE_US's are. A big model's still a
	# slice at a time. Elsewhere a frame is a frame, as before.
	await _store.register_later(LINK_REGISTER_US if OS.has_feature("web") else FramePace.LEAST_US)
	_view_phases["registered"] = Time.get_ticks_msec() - _view_began
	_view_frame("registered")
	# The joints read once those shapes are here, or have been waited for as
	# long as a press waits: read without them, they were read again for
	# them at the press, which waited for that (playweb, 2026-11-07).
	var since: int = Time.get_ticks_msec()
	while _motion_link == motion.name and _shapes_coming(_motion_needs) \
			and Time.get_ticks_msec() - since < SHAPES_WAIT_MS:
		await get_tree().process_frame
	if _view_began != began:
		return
	if _play_depth < 0 and not _play_reading:
		_ready_play()
		# At once: the model stands still, and nothing need wait for a paste
		# to end (GrabDrag.READY_AFTER_MS).
		_grab_drag.read_soon()


## What moves in the model as it stands, from the joints a drag uses
## (Playable): sent with it when it is published, for its gallery card. Read
## now if the grab has not read them yet.
func _moves_now() -> PackedStringArray:
	if _grab_drag == null:
		return PackedStringArray()
	_grab_drag.read_now()
	return Playable.kinds(Playable.read(_grab_drag.read_bodies(), _world, _library,
		_grab_drag.read_mechanism()))


## Nothing played with: the model opened again, or not yet read.
func _play_stop() -> void:
	_play_reading = false
	_play_depth = -1
	_play_reset_due = false
	play_found = {}
	_finger = -1
	_finger_grabbing = false
	if _grab_drag != null:
		if _grab_drag.is_grabbing() or _grab_drag.is_settling():
			_grab_drag.cancel()
		Wake.off(_grab_drag)
	_grabbing = false
	_motion_stop()
	_motion_link = ""
	_motion_due = ""
	_motion_due_at = 0
	_motion_needs = []
	_motion_needs_for = ""
	_shapes_to_ask = []
	if _share_view != null:
		_share_view.show_played(false)
		_share_view.play_said("")
		_share_view.show_play(PackedStringArray(), false, _touch_screen())
		_share_view.show_motions(PackedStringArray())


## Each frame of the viewer: the joints read, said; a Reset asked for during
## a fall, done once it lands.
func _play_frame() -> void:
	if _grab_drag == null:
		return
	_view_longest()
	if _finger != -1:
		_touch_hold.saw()
	# The joints read on a worker taken in here, as soon as they are, not at
	# the grab's own turn after this in the frame: a frame later, most of a
	# second in a browser drawing in software.
	if _play_reading:
		_grab_drag.take_reading()
	if _play_reading and _grab_drag.is_ready():
		_play_reading = false
		if not _view_phases.has("read"):
			_view_phases["read"] = Time.get_ticks_msec() - _view_began
			_view_frame("read")
			_view_phases["reading"] = {"began": _grab_drag.read_began - _view_began, "ms": _grab_drag.ready_ms,
				"took": _grab_drag.ready_took, "unread": _grab_drag.unread_shapes.size()}
		_play_found()
	if _play_reset_due and not _grab_drag.is_settling() and not _grab_drag.is_grabbing():
		_play_reset_due = false
		_play_reset()
	if not _motion_frames.is_empty():
		_motion_frame()
	# A few shapes asked for a frame: a look in the browser's pack costs a
	# couple of milliseconds a part.
	for _n: int in mini(8, _shapes_to_ask.size()):
		var part_id: String = _shapes_to_ask.pop_back()
		if not Exact.known(_library, part_id):
			Exact.shape_for(_library, part_id)
	_pace_motion()
	if not _motion_due.is_empty() and not _grab_drag.is_settling() and not _grab_drag.is_grabbing() \
			and (not _shapes_coming(_motion_needs) or Time.get_ticks_msec() > _motion_due_at + SHAPES_WAIT_MS):
		var name: String = _motion_due
		_motion_due = ""
		if not _view_phases.has("shapes"):
			_view_phases["shapes"] = Time.get_ticks_msec() - _view_began
		_play_motion(name, _motion_due_loop)
	# The link's motion, once what moves is read: played over and over, drawn
	# only, while the steps are worked out; or once, kept, after them, for a
	# visitor who asked for less motion (Settings, Reduce motion).
	if not _motion_link.is_empty() and _play_depth >= 0 and not _play_reading \
			and not _build_mode.is_open() and (not _steps.is_starting() or _link_draws_only()):
		_play_motion(_motion_link, not ShellPrefs.reduce_motion())


## Whether the link's motion, played now, is only drawn: over and over, and
## one motion. Then nothing the steps are worked out from changes, and it
## plays while they are (on the web they took 8 s after the house was
## shown, 2026-11-06). Kept, as a press is, it waits for them: once, for a
## visitor who asked for less motion, or a sequence.
func _link_draws_only() -> bool:
	if ShellPrefs.reduce_motion() or _world.motions == null:
		return false
	var motion: Motions.Motion = _world.motions.named(_motion_link)
	return motion != null and _world.motions.played_by(motion, false).size() == 1


## What moves, read from the joints the grab found: said on the viewer.
func _play_found() -> void:
	play_found = Playable.read(_grab_drag.read_bodies(), _world, _library, _grab_drag.read_mechanism())
	# Where a page that asks is told to take hold of each (a browser check).
	var parts: Array = []
	for kind: String in play_found:
		parts.append([kind, int((play_found[kind] as Array)[0])])
	_grab_drag.handle_parts = parts
	_share_view.show_play(Playable.kinds(play_found), _grab_drag.anything_moves() or not play_found.is_empty(),
		_touch_screen())
	# The model's own motions, a button each, in place of what Playable names.
	var names := PackedStringArray()
	if _world.motions != null:
		for motion: Motions.Motion in _world.motions.list:
			names.append(motion.name)
	_share_view.show_motions(names)


func _touch_screen() -> bool:
	return DisplayServer.is_touchscreen_available()


## The part under [param at] that a press may take hold of, or 0: only once
## what moves is read, with the whole model on show (a step's parts ahead
## of it are not there to the eye, and are in a move's way), and not while
## the step player has the window.
func _play_brick_at(at: Vector2) -> int:
	if _grab_drag == null or _share_view == null or not _share_view.play_ready \
			or (_build_mode != null and _build_mode.is_open()):
		return 0
	if _steps.is_playing_back():
		var shown: Vector2i = _steps.timeline_at()
		if shown.x < shown.y:
			return 0
	var brick_id: int = _verbs.brick_at(at)
	if brick_id == 0 or _store.scenery.has(brick_id):
		return 0
	return brick_id


## The part a fingertip means at [param at], and where on the screen it is:
## the one under it if that moves, else one that moves within a fingertip
## of it (about 10 points), nearest first; else the one under it, which
## turns the view. A steering wheel on a phone is a few points across, its
## rim thinner than a fingertip: play_flow's finger, on the wheel's handle
## to the CSS pixel, came down on the plate behind it. [brick id, point].
func _play_brick_near(at: Vector2, but_body: int = -1) -> Array:
	var under: int = _play_brick_at(at)
	if under == 0 or (_moves_on_a_joint(under) and _body_of(under) != but_body):
		return [under, at]
	var across: float = Room.across()
	var pt: float = get_viewport().get_visible_rect().size.x / across if across > 0.0 else 1.0
	for reach: float in [4.0, 7.0, 10.0]:
		for step: int in 12:
			var spot: Vector2 = at + Vector2.from_angle(TAU * float(step) / 12.0) * reach * pt
			var brick_id: int = _play_brick_at(spot)
			if brick_id != 0 and _moves_on_a_joint(brick_id) and _body_of(brick_id) != but_body:
				return [brick_id, spot]
	return [under, at]


## [param brick_id]'s body as the grab read them, -1 for none.
func _body_of(brick_id: int) -> int:
	var bodies: Bodies = _grab_drag.read_bodies() if _grab_drag != null else null
	return int(bodies.body_of.get(brick_id, -1)) if bodies != null else -1


## Whether [param brick_id] hangs on a joint, as the grab read them.
func _moves_on_a_joint(brick_id: int) -> bool:
	var bodies: Bodies = _grab_drag.read_bodies() if _grab_drag != null else null
	if bodies == null or not bodies.body_of.has(brick_id):
		return false
	var body: int = int(bodies.body_of[brick_id])
	return bodies.parent_link.has(body) and not bodies.flexible.has(body)


## A drag on [param brick_id], pressed at [param at] and held still
## [param held_ms] first: taken hold of on its joint, as the builder's Select
## does (GrabDrag), when it moves there. Held still a moment first, by the
## end of its chain of joints. False when it does not move, said in the
## viewer's pill: the drag turns the view instead.
func _play_press(brick_id: int, at: Vector2, held_ms: int) -> bool:
	if not _grab_drag.press(brick_id, at, {}, held_ms >= CHAIN_HOLD_MS):
		return false
	if not _grab_drag.is_moving():
		_grab_drag.let_be()
		return false
	# A part taken hold of first: the link's motion is not played after it.
	_motion_link = ""
	_share_view.hover("", at)
	_play_kind = _kind_of(brick_id)
	_play_says(_grab_drag.last_words if _play_kind.is_empty() else "")
	_hover_outline.show_selection({})
	_hovered = 0
	return true


## Which of what moves [param brick_id] is part of, by its body: "" for none.
func _kind_of(brick_id: int) -> String:
	var bodies: Bodies = _grab_drag.read_bodies()
	if bodies == null or not bodies.body_of.has(brick_id):
		return ""
	var body: int = int(bodies.body_of[brick_id])
	for kind: String in play_found:
		for key: Variant in play_found[kind]:
			if int(bodies.body_of.get(int(key), -1)) == body:
				return kind
	return ""


## What a drag says, as the viewer's pill says it: what moves by the name a
## visitor gives it and how far it has gone, and why it stopped ("The
## steering, 30° — stopped: it meets the model"). The builder's own words
## name parts and joints and weigh the model as they go; for a part with no
## such name they are said, without the weighing.
func _play_says(words: String) -> void:
	if _share_view == null:
		return
	if _play_kind.is_empty() or not PLAY_NAMES.has(_play_kind) \
			or (_grab_drag != null and _grab_drag.chain != null):
		_share_view.play_said(words.get_slice(" · ", 0))
		return
	var held: Grab = _grab_drag.grab if _grab_drag != null else null
	if held != null and held.state == "moves":
		_play_at = held.position_words()
	var name: String = PLAY_NAMES[_play_kind]
	var why: String = words.get_slice(" · ", 0)
	var stop: String = why.substr(why.find(" — ")) if why.find(" — stopped") >= 0 else ""
	if held != null:
		_share_view.play_said("%s, %s%s" % [name, _play_at, stop])
	elif why.contains("swinging") or why.contains("coasting") or why.contains("checking"):
		_share_view.play_said("%s — %s" % [name, why.get_slice(" — ", 1)])
	elif why.contains("put back") or words.is_empty():
		_share_view.play_said(words)
	else:
		var then: String = why.get_slice("; then it ", 1) if why.contains("; then it ") else ""
		_share_view.play_said("%s, %s%s. Reset puts it back." % [name, _play_at,
			("; then it " + then) if not then.is_empty() else ""])


## A finger in the viewer, before the camera sees it: true when it is the
## play's (the camera must not turn the view with it). One finger down on a
## part that moves and dragged past a tap takes hold of it; a second finger
## lets go of it and is the camera's pinch. Every finger's coming down and
## lifting goes on to the camera, which counts the fingers. The first finger
## is the one that comes down with none other down, whatever its index: a
## browser numbers them as the page's touches do, and Chrome counts on from
## the last gesture's (play_flow's finger was index 1).
func _play_touch(event: InputEvent) -> bool:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			if _finger_grabbing:
				_finger_grabbing = false
				_grab_drag.release()
				_finger = -1
			elif _finger == -1 and _camera_fingers() == 0:
				if _over_panel_at(touch.position) or _share_view.covers(touch.position) \
						or (_steps.is_visible_in_tree() and _steps.get_global_rect().has_point(touch.position)):
					_finger_said = "over a panel"
					return false
				if _grab_drag != null and _grab_drag.is_swinging():
					_grab_drag.catch()
				var near: Array = _play_brick_near(touch.position)
				var brick_id: int = int(near[0])
				_finger_said = "a part (%d, at %d, %d)" % [touch.index, roundi(touch.position.x),
					roundi(touch.position.y)] if brick_id != 0 else "not a part"
				if brick_id != 0:
					_finger = touch.index
					_finger_brick = brick_id
					_finger_at = near[1]
					_finger_down = touch.position
					_touch_hold.start()
			else:
				_finger = -1
				_finger_said = "a second finger"
			return false
		if touch.index == _finger:
			_finger = -1
			if _finger_grabbing:
				_finger_grabbing = false
				_grab_drag.release()
		return false
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag == null or drag.index != _finger:
		return false
	if _finger_grabbing:
		_grab_drag.motion(drag.position)
		return true
	# Still a tap: the camera does not turn the view for it yet.
	if drag.position.distance_to(_finger_at) <= CadCamera.TAP_SLOP:
		return true
	_finger_grabbing = _play_press(_finger_brick, _finger_at, _touch_hold.held_ms())
	var refused: String = _grab_drag.last_words
	if not _finger_grabbing and _moves_on_a_joint(_finger_brick):
		# A fingertip is wide. The part it came down on hangs on a joint but
		# does not move (its loop is locked): a part within the fingertip that
		# moves is meant (a steering wheel's rim in front of a locked plate).
		var beside: Array = _play_brick_near(_finger_down, _body_of(_finger_brick))
		if int(beside[0]) != 0 and _moves_on_a_joint(int(beside[0])) \
				and _body_of(int(beside[0])) != _body_of(_finger_brick) \
				and _play_press(int(beside[0]), beside[1], _touch_hold.held_ms()):
			_finger_brick = int(beside[0])
			_finger_at = beside[1]
			_finger_grabbing = true
	_finger_said = ("chain" if _grab_drag.chain != null else "part") if _finger_grabbing \
		else "turns the view from #%d %s: %s" % [_finger_brick, _world.get_brick(_finger_brick).part_id
			if _world.get_brick(_finger_brick) != null else "?", refused]
	if not _finger_grabbing:
		_finger = -1
		return false
	_grab_drag.motion(drag.position)
	return true


## How many fingers the camera has down.
func _camera_fingers() -> int:
	return _camera.fingers() if _camera != null else 0


## Something moved and was let go (GrabDrag.edited, in the viewer): the
## other copies of a sub-assembly follow as in the builder, and Reset is
## offered. Nothing is written: the store is read-only.
func _played() -> void:
	if _verbs != null and _verbs.assemblies != null:
		_verbs.assemblies.after_edit()
	if _share_view != null:
		_share_view.show_played(_play_depth >= 0 and _builder.history_depth() > _play_depth)


## Reset: everything moved since the model was ready put back as it was
## built, by undoing every play's step. A swing is stopped where it is
## first; a section still being checked, or falling, comes to rest first.
func _play_reset() -> void:
	if _grab_drag == null or _play_depth < 0:
		return
	if _grab_drag.is_swinging():
		_grab_drag.cancel()
	if _grab_drag.is_settling() or _grab_drag.is_grabbing():
		_play_reset_due = true
		return
	_motion_stop()
	_motion_link = ""
	_motion_due = ""
	_motion_due_at = 0
	_builder.undo_steps(_builder.history_depth() - _play_depth)
	_grab_drag.clear_marks()
	_world.set_drawn({})
	_share_view.show_played(false)
	_share_view.motions_home()
	_share_view.play_said("Put back as it was built.")


## A motion's button on the viewer: [param name] played through Grab as the
## builder's Motions panel plays it (MotionPlayer), so a joint stops where it
## meets the model and gears and racks follow, kept for this visit only: one
## step that Reset undoes, and the store writes nothing. Pressed while it
## stands where it ends, it plays backwards, which takes it back. Its frames
## are drawn as it goes (_motion_frame). With [param loop] (a link's motion)
## they are drawn over and over, there and back, until its button is
## pressed again, which takes it back from where it is.
func _play_motion(name: String, loop: bool = false) -> void:
	if not _built or _grab_drag == null or _play_depth < 0 or _world.motions == null:
		return
	var motion: Motions.Motion = _world.motions.named(name)
	if motion == null:
		return
	# Whatever the visitor presses first is theirs: the link's is not played
	# after it.
	_motion_link = ""
	if not _motion_loop.is_empty() and _motion_loop == motion.name:
		_loop_home()
		return
	if _grab_drag.is_swinging():
		_grab_drag.cancel()
	var busy: bool = _grab_drag.is_grabbing() or _grab_drag.is_settling()
	# The shapes it is judged by, fetched ahead of the rest. Found once the
	# grab is at rest: a link's motion worked out on a worker meanwhile reads
	# the joints that finding them sets (MotionPlayer.parts_of).
	if _motion_needs_for != motion.name and not busy:
		_motion_needs_for = motion.name
		_motion_needs = _motion_parts(motion)
		_motion_again = 0
	_library.prefer_exact(_motion_needs)
	# Played as soon as it can be, not dropped: once the grab is at rest and
	# those shapes are here, or have been waited for long enough.
	var now: int = Time.get_ticks_msec()
	var waiting: bool = busy or (_shapes_coming(_motion_needs)
		and now < (_motion_due_at if _motion_due_at > 0 else now) + SHAPES_WAIT_MS)
	if waiting:
		if _motion_due_at == 0:
			_motion_due_at = now
		_motion_due = motion.name
		_motion_due_loop = loop
		_share_view.play_said("Getting “%s” ready…" % motion.name)
		return
	var first: int = _motion_due_at if _motion_due_at > 0 else now
	_motion_due = ""
	_motion_due_at = 0
	if not _view_phases.has("pressed"):
		_view_phases["pressed"] = now - _view_began
		_view_frame("pressed")
		_view_phases["reread"] = _read_without(_motion_needs)
		_view_phases["needs"] = _motion_needs.size()
	_motion_stop()
	# Its joints read again where they were read without those shapes: the
	# house's mailbox door, its hinge named only by its shape, was held
	# rigidly (MotionPlayer.pace_on waits for the reading).
	if _read_without(_motion_needs):
		_grab_drag.read_again()
	# What its working out asks for still on its way is noted from here.
	Exact.missed_taken()
	var back: bool = _share_view.motions_out.has(name.to_lower())
	# A sequence plays each of its motions from where the one before left
	# the model, and backwards in reverse order: one step, as one motion.
	# Worked out a slice a frame, so the page never waits long for it.
	var order: Array = _world.motions.played_by(motion, back)
	_motion_paced = _motions.pace(order, back,
		"played %s%s" % [Motions.quoted(motion.name), " backwards" if back else ""])
	# A link's one motion over and over is drawn only (_link_draws_only).
	_motion_paced.keep = not (loop and not back and order.size() == 1)
	_motion_pressed = {"motion": motion, "back": back, "first": first, "waited": now - first,
		"loop": loop and not back}
	_share_view.play_said(("Putting “%s” back…" if back else "Playing “%s”…") % motion.name)
	_pace_motion()


## The press being worked out, worked on for a slice of this frame; once it
## is all worked out its frames are drawn. A drag taken up meanwhile drops
## it, and what it had kept is taken back.
func _pace_motion() -> void:
	if _motion_paced == null:
		return
	if _grab_drag.is_grabbing():
		_motion_drop()
		return
	# A link's motion, drawn only, on a worker; a press that keeps it, a
	# slice a frame.
	Exact.noting = true
	var done: bool = _motions.pace_off_frame(_motion_paced, MOTION_SLICE_MS)
	Exact.noting = false
	if not done:
		return
	var paced: RefCounted = _motion_paced
	_motion_paced = null
	var run: RefCounted = paced.run
	var motion: Motions.Motion = _motion_pressed["motion"]
	var back: bool = _motion_pressed["back"]
	# Worked out with a part judged by its cover, its shape still on its
	# way: taken back before it is drawn, and pressed again once that shape
	# is here too. A part beyond what _motion_parts reaches.
	var missed: Array = Exact.missed_taken()
	# Noted on a worker, which asks for none: asked for here.
	for part_id: String in missed:
		if not Exact.known(_library, part_id):
			Exact.shape_for(_library, part_id)
	missed = missed.filter(func(part_id: String) -> bool: return _library.is_exact_on_its_way(part_id))
	var first: int = _motion_pressed["first"]
	if not missed.is_empty() and Time.get_ticks_msec() < first + SHAPES_WAIT_MS:
		if _builder.history_depth() > paced.depth:
			_builder.undo_steps(_builder.history_depth() - paced.depth)
		for part_id: String in missed:
			if not _motion_needs.has(part_id):
				_motion_needs.append(part_id)
		_library.prefer_exact(missed)
		_motion_again += 1
		_motion_due = motion.name
		_motion_due_loop = bool(_motion_pressed["loop"])
		_motion_due_at = first
		_share_view.play_said("Getting “%s” ready…" % motion.name)
		return
	var items: Array = []
	var refused := PackedStringArray()
	for played: RefCounted in run.played:
		items.append_array(played.items)
		refused.append_array(played.refused)
	_motion_last = {"name": motion.name, "backwards": back, "frames": run.frames.size(),
		"ms": snappedf(float(paced.total_ms), 0.1), "longest_ms": snappedf(float(paced.longest_ms), 0.1),
		"slices": paced.slices, "hold_ms": snappedf(float(paced.hold_ms), 0.1),
		"frame_ms": snappedf(float(paced.frame_ms), 0.1), "keep_ms": snappedf(float(paced.keep_ms), 0.1), "stopped": run.stopped(), "waited_ms": int(_motion_pressed["waited"]),
		# Worked out whole on a worker (MotionPlayer.pace_off_frame): its
		# slices are not a frame's.
		"off_frame": paced.off_frame,
		"shapes_waited": _motion_needs.size(), "worked_again": _motion_again,
		"motions": run.played.size(),
		"joints": items.map(func(item: RefCounted) -> Array:
			return [item.name, snappedf(float(item.from), 0.1), snappedf(float(item.to), 0.1)])}
	# The next press finds its shapes from where the model stands then.
	_motion_needs_for = ""
	if items.is_empty():
		_share_view.play_said(_visitor_words("“%s” does not play: %s." % [motion.name,
			"; ".join(refused) if not refused.is_empty() else "nothing in it moves here"]))
		return
	_share_view.show_motion_out(motion.name, not back)
	var stops := PackedStringArray()
	for item: RefCounted in items:
		if not item.stop_words.is_empty():
			stops.append(item.stop_words)
	_motion_said = _visitor_words(("“%s” stopped short: %s." % [motion.name, "; ".join(stops)])
		if not stops.is_empty() else ("“%s” put back." % motion.name) if back
		else "“%s” played. Press it again to put it back." % motion.name)
	_motion_frames = run.frames
	_motion_began = Time.get_ticks_msec()
	# A link's motion, played over and over until its button is pressed.
	if bool(_motion_pressed["loop"]):
		_motion_loop = motion.name
		_motion_loop_depth = paced.depth
		_motion_loop_kept = paced.keep
		if not _view_phases.has("moving"):
			_view_phases["moving"] = Time.get_ticks_msec() - _view_began
			_view_frame("moving")
		_share_view.show_looping(motion.name)
		_share_view.play_said("")
	# unit drive: a path's whole way in sight and on the floor.
	_show_drive(run)
	# The model stands where it ends already: its first frame drawn at once.
	_world.set_drawn(_motion_frames[0])


## A press being worked out dropped, and what it had kept taken back.
func _motion_drop() -> void:
	if _motion_paced == null:
		return
	# One worked out on a worker, waited for: what it reads may change now.
	_motions.drop(_motion_paced)
	var depth: int = _motion_paced.depth
	_motion_paced = null
	if _builder.history_depth() > depth:
		_builder.undo_steps(_builder.history_depth() - depth)
	_share_view.play_said("")


## Whether the exact shape of any of [param parts] is still to be asked for
## or on its way. One here already is not, though it is still in the list
## to ask (asked from as the model was first shown, _ask_link_shapes): the
## list goes 8 a frame, and the frames after a link's model opened again
## are each most of a second in a browser drawing in software.
func _shapes_coming(parts: Array) -> bool:
	for part_id: String in parts:
		if Exact.known(_library, part_id):
			continue
		if _shapes_to_ask.has(part_id) or _library.is_exact_on_its_way(part_id):
			return true
	return false


## Whether the joints were last read without the shape of any of [param
## parts] that is here now.
func _read_without(parts: Array) -> bool:
	for part_id: String in parts:
		if _grab_drag.unread_shapes.has(part_id) and Exact.known(_library, part_id):
			return true
	return false


## Every part's exact shape asked for, a few a frame (_play_frame), once the
## shared model's parts are all here, so a motion and a drag are judged by
## them and not by the parts' covers (Exact.shape_for fetches them on the
## web). Those [method _motion_parts] names for its motions first, the rest
## nearest them first. Asked only once the joints were read, in the file's
## order, the house's gates' came 10 s after the first, 38 s into a slow
## connection: the press waited its 10 s and stopped a gate at 6° (shapes96).
## Only where they are fetched: elsewhere the grab reads every part's on a
## worker before it reads the joints (GrabDrag._read_off_thread), and asked
## here too they were read on the viewer's frames, 8 a frame, 42 ms of one of
## 8808-1's against 13 once read (watched_frames_probe).
func _ask_shapes() -> void:
	if not OS.has_feature("web"):
		return
	var first: Dictionary = {}
	var near: Array = []
	if _world.motions != null:
		for motion: Motions.Motion in _world.motions.list:
			for part_id: String in _motion_parts(motion):
				first[part_id] = true
			near.append_array(_motion_boxes(motion))
	var order: Array = []
	var seen: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if seen.has(brick.part_id):
			continue
		seen[brick.part_id] = true
		var far: float = 0.0 if first.has(brick.part_id) else INF
		if far > 0.0 and not near.is_empty():
			var mid: Vector3 = _box_of(brick).get_center()
			for box: AABB in near:
				far = minf(far, mid.distance_to(box.get_center()))
		order.append([far, order.size(), brick.part_id])
	order.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
	# Asked from the back.
	order.reverse()
	_shapes_to_ask = order.map(func(one: Array) -> String: return one[2])


## The exact shapes a link's motion is judged by (?motion=), asked for as the
## model is first shown, among the parts still on their way as well as those
## here (the house's gates were not here yet). In a browser shapes are
## fetched, and asked for only once every part was here (_ask_shapes) the
## house's gates' came 4 to 8 s after it, and the joints were read again for
## them before the gates could move (playweb, 2026-11-07). All asked at once:
## a fetched shape is not looked for in the pack (Exact._carried). The
## joints are read once they are here (_open_playing).
func _ask_link_shapes() -> void:
	# Not once every part is here: then all of them are asked (_ask_shapes).
	if _viewing_motion.is_empty() or not OS.has_feature("web") or _world.motions == null \
			or _view_phases.has("parts"):
		return
	var motion: Motions.Motion = _world.motions.for_link(_viewing_motion)
	if motion == null:
		return
	var wanted: Array = _motion_parts(motion, true).filter(func(part_id: String) -> bool:
		return not Exact.known(_library, part_id))
	for part_id: String in wanted:
		Exact.shape_for(_library, part_id)
	_view_phases["asked"] = [Time.get_ticks_msec() - _view_began, wanted.size()]


## The parts whose exact shapes [param motion] is judged by, as far as can
## be told before it is played: each part on its joints, and every part
## within reach of them, as far again as they are long (a gate swung on its
## hinge sweeps its own length). A press waits for these; any further that
## its working out asks for it waits for too (_pace_motion). With [param
## coming], among the parts still on their way too (ModelStore.awaited).
func _motion_parts(motion: Motions.Motion, coming: bool = false) -> Array:
	var placed: Array = _placed(coming)
	var boxes: Array = _motion_boxes(motion, placed if coming else [])
	var out: Array = []
	if boxes.is_empty():
		return out
	for one: Array in placed:
		if out.has(one[0]):
			continue
		var box: AABB = _box_at(one[0], one[1])
		for reach: AABB in boxes:
			if reach.intersects(box):
				out.append(one[0])
				break
	return out


## Where [param motion]'s joints' parts reach: for each joint, the box round
## its parts grown by its longest side. A sequence, its motions'. A joint's
## part still on its way is found among [param coming] ([method _placed]) by
## its number, colour and place, as MotionPlayer.parts_of finds one here; a
## sub-assembly's only among those here.
func _motion_boxes(motion: Motions.Motion, coming: Array = []) -> Array:
	var out: Array = []
	for one: Motions.Motion in _world.motions.played_by(motion):
		for joint: Motions.Joint in one.joints():
			var box := AABB()
			var any: bool = false
			for id: Variant in _motions.parts_of(joint):
				var brick: BrickWorld.Brick = _world.get_brick(int(id))
				if brick == null:
					continue
				box = box.merge(_box_of(brick)) if any else _box_of(brick)
				any = true
			if not any and joint.by == "part" and not coming.is_empty():
				var want: Vector3 = joint.place * LdrModel.FLIP + _store.lift()
				var nearest: float = LINK_PLACE_SLACK
				for placed: Array in coming:
					var off: float = (placed[1] as Transform3D).origin.distance_to(want)
					if placed[0] == joint.part and placed[2] == joint.colour and off < nearest:
						nearest = off
						box = _box_at(placed[0], placed[1])
						any = true
			if any:
				out.append(box.grow(box.get_longest_axis_size() + (EARLY_REACH if not coming.is_empty() else 0.0)))
	return out


## The least slice a link's model's parts are told to its lattice in, in a
## browser, us (_open_playing).
const LINK_REGISTER_US := 200000


## How much further, LDU, the parts a link's motion is judged by are looked
## for as its model is first shown (_ask_link_shapes), by the catalogue's
## boxes: a part that only touches the reach is in or out of it by a hair
## (the gates' reach began at 99.99974 by their geometry, 100 by the
## catalogue), and four of the house's 27 were asked only once every part
## was here (playweb, 2026-11-07).
const EARLY_REACH := 1.0


## How far from where a joint's file says its part is a part on its way may
## stand and be taken for it: MotionPlayer.PLACE_SLACK, LDU.
const LINK_PLACE_SLACK := 4.0


## Each part of the model as [part id, transform, colour]: those here, and
## with [param coming] those still on their way (ModelStore.awaited).
func _placed(coming: bool) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		out.append([brick.part_id, brick.transform, brick.color_code])
	if coming:
		for placement: LdrModel.Placement in _store.awaited:
			out.append([placement.part_id, _store.awaited_at(placement), placement.color_code])
	return out


## The box [param brick] takes where it stands ([method _box_at]).
func _box_of(brick: BrickWorld.Brick) -> AABB:
	return _box_at(brick.part_id, brick.transform)


## The box part [param part_id] takes at [param where], by its geometry's
## bounds, or the catalogue's while its geometry is on its way (a browser's,
## as a link's model is first shown: _ask_link_shapes).
func _box_at(part_id: String, where: Transform3D) -> AABB:
	var mesh: Lbm.PartMesh = _library.mesh_here(part_id)
	if mesh == null:
		mesh = _library.mesh_for(part_id) if not OS.has_feature("web") else null
	if mesh != null:
		return where * mesh.bounds
	var info: PartLibrary.PartInfo = _library.parts.get(part_id)
	return where * info.bounds if info != null else AABB(where.origin, Vector3.ZERO)


## The playing motion's frame for now, drawn; its words said once it ends. A
## drag taken up stops it where it is: the model stands where it ends.
func _motion_frame() -> void:
	if _grab_drag != null and _grab_drag.is_grabbing():
		_motion_stop()
		return
	var at: float = _motion_at()
	if _motion_loop.is_empty() and at >= _motion_frames.size() - 1:
		_motion_stop()
		_share_view.play_said(_motion_said)
		return
	_world.set_drawn(_pose_at(at))


## The playing motion's parts [param at] frames in: between two frames, so
## it moves every frame the screen draws and not 12 times a second.
func _pose_at(at: float) -> Dictionary:
	var k: int = clampi(floori(at), 0, _motion_frames.size() - 1)
	var part: float = at - k
	if k + 1 >= _motion_frames.size() or part <= 0.0:
		return _motion_frames[k]
	var from: Dictionary = _motion_frames[k]
	var to: Dictionary = _motion_frames[k + 1]
	var between: Dictionary = {}
	for brick_id: int in from:
		between[brick_id] = (from[brick_id] as Transform3D).interpolate_with(to.get(brick_id, from[brick_id]), part)
	return between


## Which frame the playing motion is at, between two: one played over and
## over goes there, rests, comes back and rests (_looped).
func _motion_at() -> float:
	var fps: int = Later.script(&"MotionPlayer").PLAY_FPS
	var at: float = (Time.get_ticks_msec() - _motion_began) * fps / 1000.0
	if _motion_loop.is_empty():
		return at
	return _looped(at, _motion_frames.size(), LOOP_REST_MS * fps / 1000.0)


## [param at] frames into a motion of [param count] frames played over and
## over: there, a rest of [param rest] frames, back, a rest, and again.
static func _looped(at: float, count: int, rest: float) -> float:
	var last: float = maxf(count - 1, 0.0)
	var round_trip: float = 2.0 * (last + rest)
	var t: float = fmod(at, round_trip) if round_trip > 0.0 else 0.0
	if t < last:
		return t
	if t < last + rest:
		return last
	if t < 2.0 * last + rest:
		return last - (t - last - rest)
	return 0.0


## The motion played over and over, stopped by its button: put back as it
## was built, from the frame it is at, and no longer lit.
func _loop_home() -> void:
	var name: String = _motion_loop
	var at: float = _motion_at()
	_motion_loop = ""
	_share_view.show_looping("")
	if _builder.history_depth() > _motion_loop_depth:
		_builder.undo_steps(_builder.history_depth() - _motion_loop_depth)
	_share_view.show_motion_out(name, false)
	_played()
	# From where it is drawn now, back through the frames before it.
	var back: Array = _motion_frames.slice(0, ceili(at))
	back.reverse()
	back.push_front(_pose_at(at))
	_motion_frames = back
	_motion_began = Time.get_ticks_msec()
	_motion_said = _visitor_words("“%s” put back." % name)
	_share_view.play_said("Putting “%s” back…" % name)
	if _motion_frames.size() < 2:
		_motion_stop()
		_share_view.play_said(_motion_said)


## The playing motion's frames put away: the model drawn where it stands.
## A press still being worked out is dropped. One played over and over
## stops where the model stands, at its end, its button lit.
func _motion_stop() -> void:
	_motion_drop()
	if not _motion_loop.is_empty():
		# Drawn only, it never stood where it ends: its button goes out.
		if not _motion_loop_kept:
			_share_view.show_motion_out(_motion_loop, false)
		_motion_loop = ""
		_share_view.show_looping("")
	if _motion_frames.is_empty():
		return
	_motion_frames = []
	_world.set_drawn({})


## A motion's words as a visitor reads them: each part by its name, not its
## number in the model ("#143 stops at 62°" is "the Fence Gate 1 x 4 x 2
## stops at 62°").
func _visitor_words(words: String) -> String:
	var said: String = RegEx.create_from_string("\\s*\\(#\\d+\\)").sub(words, "", true)
	var found: Array[RegExMatch] = RegEx.create_from_string("#(\\d+)").search_all(said)
	found.reverse()
	for one: RegExMatch in found:
		var brick: BrickWorld.Brick = _world.get_brick(one.get_string(1).to_int())
		var info: PartLibrary.PartInfo = _library.parts.get(brick.part_id) if brick != null else null
		if info != null:
			said = said.left(one.get_start()) + "the " + PartWords.english(info.name) + said.substr(one.get_end())
	return said


## The keys a viewer answers to. True for one the builder's own handling
## may go on to — it only looks: fit, the named views, the timeline's keys
## and the arrows, which turn the view with nothing selected. B and P open
## the steps and the parts list here; everything else does nothing.
func _looking_key(key: InputEventKey) -> bool:
	if key.ctrl_pressed or key.meta_pressed:
		return false
	# The step player: pages and closing, and the views; nothing of the
	# timeline's, which is put away while it is up.
	if _build_mode != null and _build_mode.is_open():
		match key.keycode:
			KEY_RIGHT, KEY_SPACE, KEY_PAGEDOWN, KEY_ENTER:
				_build_next()
			KEY_LEFT, KEY_PAGEUP, KEY_BACKSPACE:
				_build_back()
			KEY_HOME:
				_build_go(0)
			KEY_END:
				_build_go(_build_pages.last() if _build_pages != null else 0, false, -1)
			KEY_ESCAPE:
				_leave_build()
			KEY_F, KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, \
					KEY_KP_0, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, \
					KEY_KP_6, KEY_KP_7:
				return true
		return false
	match key.keycode:
		KEY_B:
			_toggle_steps()
			return false
		KEY_P:
			_toggle_parts()
			return false
		KEY_ESCAPE:
			# The list, then the parts a row of it picked out: a viewer
			# selects nothing else, and has nothing else to let go of them.
			if _inventory_made != null and _inventory_made.is_showing():
				_inventory_made.hide_list()
			elif not _builder.selection.is_empty():
				_builder.clear_selection()
			return false
		KEY_F, KEY_HOME, KEY_END, KEY_SPACE, KEY_LEFT, KEY_RIGHT, \
				KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, \
				KEY_KP_0, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, \
				KEY_KP_6, KEY_KP_7:
			return true
	return false


## With Select in hand, what a click would take, outlined faintly while the
## pointer is on it, as Studio and Fusion do: what the click will pick, seen
## before it is made. Not over a panel, not while a button is held, and not
## round what is already selected, which has its own line.
func _select_hover() -> void:
	if _hover_outline == null or _verbs == null:
		return
	# While parts go down with the drawing held, what is under the pointer
	# as drawn has not changed, and every slice changed the lattice, so the
	# pointer resting on the model asked it again each frame of the work.
	# So while a model drawn before it is whole is still being laid.
	if _world.is_being_laid():
		return
	# None of Full's under Simple, which says what a tap does in its own way
	# (SimpleLayer). Full's outline went round all a click takes, and with
	# Simple at the model's top that was a part's whole sub-assembly, one
	# Simple leaves alone: 2,927 parts of 10030 outlined again in each frame
	# of the lens easing in after the switch, under a pointer a click left
	# on the model, 11-15 ms of each in a 1280 window (simple3 T6). Asked
	# again from nothing once Full is back.
	if _layer == &"simple":
		_hover_asked = []
		if _hovered != 0:
			_hovered = 0
			_hover_outline.show_selection({})
		return
	# Looked at again only when what it is decided by moved: the pointer,
	# whether a panel or a control is over it (one can open under a still
	# pointer), the view, the model, the tool, the buttons. Looked at every
	# frame of a model standing still, it cast a line through the model
	# from the camera (idleframes).
	var at: Vector2 = _pointer()
	var asked: Array = [at, _over_interface(at), _camera.global_transform, _camera.h_offset,
		_camera.v_offset, _camera.fov, _camera.size, get_viewport().get_visible_rect().size,
		_builder.lattice.revision, _verbs.mode,
		_verbs.shows_ghost(), _verbs.is_view_tool(), _dragging_part, Input.get_mouse_button_mask(),
		get_viewport().gui_get_hovered_control(), _hovered,
		_measure != null and _measure.active, _flex != null and _flex.active]
	if asked == _hover_asked:
		return
	_hover_asked = asked
	var under: int = 0
	if _verbs.mode == "select" and not _verbs.shows_ghost() and not _verbs.is_view_tool() \
			and not _dragging_part and Input.get_mouse_button_mask() == 0 \
			and not (_measure != null and _measure.active) and not (_flex != null and _flex.active):
		under = _brick_under_pointer()
	if under == _hovered:
		return
	_hovered = under
	var taken: Dictionary = {}
	if under != 0 and not _builder.selection.has(under):
		for brick_id: int in _builder.takes(under):
			taken[brick_id] = true
	_hover_outline.show_selection(taken)


## What is under a still pointer may have changed: the selection did, or
## the model. Looked at again next frame.
func _look_under_again() -> void:
	if _viewing.is_empty():
		_hovered = -1


## The part under the pointer in the viewer: outlined, and named beside it.
func _view_hover() -> void:
	if _share_view == null or _share_view.state != "ready":
		return
	# Building, every part on show is one to look at, not one to name.
	if _build_mode != null and _build_mode.is_open():
		return
	var at: Vector2 = _view_pointer
	if at == _hovered_from:
		return
	_hovered_from = at
	var under: int = 0
	var over_panel: bool = _over_panel_at(at) or _share_view.covers(at) \
		or (_steps.is_visible_in_tree() and _steps.get_global_rect().has_point(at))
	if not over_panel and Input.get_mouse_button_mask() == 0:
		under = _verbs.brick_at(at)
		var brick: BrickWorld.Brick = _world.get_brick(under) if under != 0 else null
		if brick == null or brick.hidden:
			under = 0
	if under != _hovered:
		_hovered = under
		_hover_outline.show_selection({under: true} if under != 0 else {})
	if under == 0:
		_share_view.hover("", at)
		return
	var shown: BrickWorld.Brick = _world.get_brick(under)
	var info: PartLibrary.PartInfo = _library.parts.get(shown.part_id)
	var colour: PartLibrary.BrickColor = _library.color(shown.color_code)
	_share_view.hover("%s · %s" % [PartWords.english(info.name) if info != null else shown.part_id,
		colour.name if colour != null else "colour %d" % shown.color_code], at)


## The panels either side of the viewport: the parts bin on the left, the
## design assistant on the right. Both are built in code rather than in
## the scene because they are data-driven — 24,731 parts and 322 colours
## are not things to lay out by hand.
## The saved model called [param from] is called [param to] now (renamed,
## here or elsewhere, or kept beside the account's as "Castle 2"): so is
## the model on the baseplate, when it is that one.
func _called_now(from: String, to: String) -> void:
	# That saved model, not one only called as it is: taken by its name, a
	# link's copy called by the link's name took the person's renamed model
	# for its own file, and Save wrote over it (ModelStore._known_path).
	# The model's own file, whatever its title: the file goes on being its own
	# under the new name (a rename is one of the three things that say the
	# bound name). The title follows only where it was the file's name: a name
	# typed in the field since stays, a Save as still.
	if _store.example or not _store.is_own_file(ModelStore.SAVE_DIR + from + ".ldr"):
		return
	var follows: bool = ModelStore.names_file(_store.title, from)
	_store.know_renamed(ModelStore.SAVE_DIR + to + ".ldr", to)
	if not follows:
		return
	_store.title = to
	_store.touch()
	_bar._name.text = to
	_bar.model_named.emit(to)


## A saved model renamed in this window (File › Open, Rename or delete…,
## ModelStore.rename_saved, from the tab shown): the tab shown follows
## ([method _called_now]), and so does every other tab bound to that file
## (ModelStore.follow_rename): its title, and its next Save into the new file.
## A tab brought back at the start and not read yet (DocView.pending) is
## left as it is: its work is read when it is first shown. The other tab of
## "My build" renamed
## "Robin tower" said "My build ●" after (uxaudit15 #8, acct_05).
func _renamed_now(from: String, to: String) -> void:
	_called_now(from, to)
	if _docs == null:
		return
	var moved: Dictionary = _store.last_rename
	var followed: bool = false
	for view: DocView in _docs.views:
		if view == _docs.active() or not view.pending.is_empty():
			continue
		if view.doc.store != null and view.doc.store.follow_rename(moved, from, to):
			followed = true
	if followed:
		_show_tabs()


## A saved model deleted in this window (Rename or delete…, ModelStore
## .delete_saved, by its file's name [param stem]): every tab bound to that
## file says it is not saved (ModelStore.lost_file), the one shown and the
## others; and the studio no longer keeps it again by its name at a pause
## (KeepByName), which would have written the deleted model back unasked.
func _deleted_now(stem: String) -> void:
	if _docs == null:
		return
	var path: String = ModelStore.SAVE_DIR + stem + ".ldr"
	for view: DocView in _docs.views:
		if not view.pending.is_empty() or view.doc.store == null or not view.doc.store.lost_file(path):
			continue
		if _keep_by_name != null and str(_keep_by_name.get("kept_name")) == view.doc.store.title:
			_keep_by_name.set("kept_model", -1)
		if view != _docs.active():
			view.dirty = true
	_bar.show_unsaved()
	_show_tabs()


## How many documents this window has made beside its first: what numbers each
## new one's world apart from every other's (BrickWorld.number_from).
var _documents_made: int = 0
## How long the last switch of tabs held its frame, ms (_show_document): read
## by docs_probe against its bar.
var last_switch_ms: float = 0.0
## What the last switch moved (DocRebind.move's counts).
var last_switch_moved: Dictionary = {}


## A new document of its own, shown in a new tab to the right of the one shown
## (documents step 4: DocumentManager.tabs_on). Its tab.
func open_document() -> DocView:
	var view: DocView = _docs.add(_make_document())
	_docs.show_view(view)
	_show_tabs()
	return view


## What an open or New goes into with document tabs on (ModelBar.new_document):
## a new document, shown, for a model to go into beside the one shown; null to
## go into the one shown in place, when it is nobody's work yet
## (DocumentManager.untouched): an untouched Untitled tab is replaced. With
## [param always] (the strip's +, ModelBar.new_tab), a new document whatever
## the one shown holds.
func _document_for_open(always: bool = false) -> ModelDocument:
	if not always and DocumentManager.untouched(_docs.active().doc):
		return null
	var from: DocView = _docs.active()
	# The window's first document, its tab closed and its model emptied
	# (_drop_view): the new tab's, rather than a world more.
	var spare: ModelDocument = _docs.parked()
	var doc: ModelDocument = null
	if spare != null:
		var view: DocView = _docs.unpark(spare)
		view.camera = {}
		# What its last open said is not this one's (_give_back_tab).
		spare.store.not_opened = ""
		_docs.show_view(view)
		_show_tabs()
		doc = spare
	else:
		doc = open_document().doc
	_fresh_tab = {"doc": doc, "from": from, "born": doc.world.generation()}
	return doc


## The tab bound to the person's file at [param path] (ModelBar.disk, a tab's
## FileBinding), brought back or open; null for none.
func _view_bound_to(path: String) -> DocView:
	if path.is_empty() or _docs == null or OS.has_feature("web"):
		return null
	for view: DocView in _docs.views:
		var bound: FileBinding = _bar.disk if view == _docs.active() and _bar != null else view.disk
		if bound != null and FileBinding.same_path(bound.path, path):
			return view
	return null


## The tab that holds the saved model at [param path]: bound to that file, an
## open of it under way, or brought back at the start and reading it when
## first shown (its tabs.json entry's file); null for none. By the file,
## never the title, which is the file's own first line ("A small modular
## corner shop" in Corner shop.ldr) or a name typed since.
func _view_holding(path: String) -> DocView:
	if path.is_empty() or _docs == null:
		return null
	var wanted: String = path.simplify_path()
	for view: DocView in _docs.views:
		if not view.pending.is_empty():
			var file: String = str(_as_dict(view.pending.get("said")).get("file", ""))
			if not file.is_empty() and (ModelStore.SAVE_DIR + file).simplify_path() == wanted:
				return view
			continue
		var store: ModelStore = view.doc.store
		if store == null or not is_instance_valid(store):
			continue
		for held: String in [store.known_path(), _bar.opening_file(store) if _bar != null else ""]:
			if not held.is_empty() and held.simplify_path() == wanted:
				return view
	return null


## A person's open of the saved model at [param path] when a tab holds it
## already (_view_holding): that tab shown, and true. Every way a person opens
## a saved model asks first (File › Open, Open recent, Welcome back's Continue,
## a link's own version, a comment that came back): opened again, Continue on
## the corner shop open under Welcome back made "A small modular corner shop
## 2", the return's Continue "… 3", 797 parts each with nothing to say which
## held a change (uxaudit12 #1).
func _show_open(path: String) -> bool:
	var view: DocView = _view_holding(path)
	if view == null:
		return false
	if view != _docs.active():
		show_tab(view)
	elif not _bar.is_opening():
		_bar.say(tr("“%s” is open already") % _title_of(view))
	return true


## The tab an open or New made for itself (_document_for_open) until something
## lands in it: its document, the tab shown before it, and its world's
## generation then ({} for none). An open that did not open leaves nothing in
## it, and the tab goes again (_give_back_tab).
var _fresh_tab: Dictionary = {}


## An open that made a tab of its own and did not open (its store's
## not_opened said, nothing laid or begun in it since it was made): that empty
## Untitled tab taken off the strip, quietly, and the tab it was asked from
## shown again, the open's words left as they were said. Left, a file that
## was not LDraw opened an empty Untitled tab over the person's model, the
## status line saying the model was not opened (redprobes3, empty_open: as
## File › Open did before tabs, the model stays as it was). Once the open is
## over (ModelBar.is_opening); kept waiting while it has not begun.
func _give_back_tab() -> void:
	if _fresh_tab.is_empty() or (_bar != null and _bar.is_opening()):
		return
	var doc: ModelDocument = _fresh_tab["doc"]
	var from: DocView = _fresh_tab["from"]
	var view: DocView = _docs.view_of(doc) if doc != null and doc.is_open else null
	if view == null or view != _docs.active() or doc.world.generation() != int(_fresh_tab["born"]):
		_fresh_tab = {}
		return
	if doc.store.not_opened.is_empty() or not DocumentManager.untouched(doc):
		return
	_fresh_tab = {}
	if from == null or not _docs.views.has(from):
		return
	# Why it did not open, as the open said it: showing the tab again put
	# the status line back to nothing (From a file's sentence was gone).
	var said: String = _bar.status_text()
	_docs.show_view(from)
	_docs.remove(view, doc.store.journal.is_empty())
	_show_tabs()
	if not said.is_empty() and _bar.status_text() != said:
		_bar.say_again(said)


## A document of its own: its world and builder under Documents, hidden until
## shown, and its store, made and set as the window's first were (_ready,
## _build_ui), its work written to its own journal (ModelStore.journal).
func _make_document() -> ModelDocument:
	_documents_made += 1
	var world := BrickWorld.new()
	world.name = "BrickWorld%d" % _documents_made
	world.library = _library
	world.rebuilds_in_slices = _world.rebuilds_in_slices
	world.rebuild_slice_us = _world.rebuild_slice_us
	world.edges_shown = _world.edges_shown
	world.studs_shown = _world.studs_shown
	world.number_from(_documents_made * BrickWorld.NUMBERED_APART)
	world.visible = false
	_docs.add_child(world)
	var builder := Builder.new()
	builder.name = "Builder%d" % _documents_made
	builder.visible = false
	_docs.add_child(builder)
	builder.process_mode = Node.PROCESS_MODE_DISABLED
	builder.world = world
	builder.library = _library
	var store := ModelStore.new()
	store.keeps = _store.keeps
	store.world = world
	store.library = _library
	store.builder = builder
	store.motion_rebase = _store.motion_rebase
	store.journal = ModelStore.journals() + store.doc_id + ".ldr"
	DirAccess.make_dir_recursive_absolute(ModelStore.journals())
	var doc := ModelDocument.new(world, builder, store)
	# Its builder's hooks as the window set the first one's (the steps bar's,
	# the assemblies', the floor's), each made on this document's own parts
	# where it was on the first's.
	DocRebind.copy_hooks(_builder, builder, DocRebind.pairs(_docs.active().doc, doc))
	# But Build your first model's pull to its glow and its say on where a
	# part may go, which are its own tab's (FirstBuild._on_tab): copied, a new
	# tab refused every part put off a house that was not there (uxaudit7 #2).
	builder.magnet = Callable()
	builder.may_put = Callable()
	builder.forgot_hook = store.forgot
	builder.motions_hook = store._follow_motions
	builder.scenery = store.scenery
	doc.refused.connect(_bar.say_over)
	# Its changes heard from now, as the first document's are once the start
	# has its model (_ready: _store.listen): each written to its journal, so a
	# window closed with it open brings it back (documents step 5, tabs.json).
	store.listen()
	return doc


## Whether the window was in Simple as it left a document (_leave_document):
## Simple comes back over the one shown (_show_document).
var _simple_across: bool = false
## When the window began leaving a document, usec: the switch's time counts it.
var _leaving_at: int = 0
## The document left had a part lifted out of it in hand (_leave_document):
## put back there, and nothing of it handed to the one shown.
var _lifted_across: bool = false


## [param was], still the model shown, about to be left
## (DocumentManager.leaving): what the window holds of it put away while it
## is. Simple left (it puts the studio's selection and placing back into the
## model it set them aside from: SimpleLayer reads the shown one), words being
## typed kept as its name (ModelBar.end_typing), a part in hand put back where
## it stood, an assembly being edited left, and its view kept with its tab.
func _leave_document(was: DocView) -> void:
	_leaving_at = Time.get_ticks_usec()
	_simple_across = _layer == &"simple"
	if _simple_across:
		use_controls(&"full")
	if _bar != null:
		_bar.end_typing()
	was.camera = _camera.state()
	# Its dot on the strip while another tab is shown (DocView.dirty).
	if _bar != null and _bar.tabs != null:
		was.dirty = _bar.tabs.is_unsaved_shown()
	# Its file on the computer, the bar's while it is shown (ModelBar.disk).
	if _bar != null:
		was.disk = _bar.disk
	# A part lifted out of the model goes back where it stood, and the hand
	# that lifted it is let go: it was this model's part, never one to carry
	# into the next (editrev5 F7: Alpha's builder still carried, and First's
	# was handed the lifted part's number). A part picked from the bin goes
	# with the person, as a chosen tool does.
	var hand: Builder = was.doc.builder
	_lifted_across = hand.holds_lift() or (hand.is_carrying() and hand.carrying.lifted)
	if _lifted_across:
		# A move's carry (M, a drag) put back as Esc puts it back; then
		# whatever X lifted.
		if hand.is_carrying():
			hand.cancel_carry()
		hand.put_hand_back()
	if _shell != null and _shell.assemblies != null:
		_shell.assemblies.enter("")


## The window moved to [param view]'s document from [param was]'s
## (DocumentManager.active_changed, after _leave_document): the one left
## hidden as it stands; Main's model fields, every panel's and the connections
## to the model moved to the one shown (DocRebind.move); its view put back, or
## framed the first time; what the panels show of the model said again; and
## Simple back if the window was in it.
func _show_document(view: DocView, was: DocView) -> void:
	var began: int = _leaving_at if was != null and _leaving_at > 0 else Time.get_ticks_usec()
	_leaving_at = 0
	if was != null:
		was.doc.world.visible = false
		was.doc.builder.visible = false
		was.doc.builder.process_mode = Node.PROCESS_MODE_DISABLED
		var moving: int = Time.get_ticks_usec()
		last_switch_moved = DocRebind.move(get_tree().root, was.doc, view.doc, _docs.docs)
		last_switch_moved["ms"] = snappedf((Time.get_ticks_usec() - moving) / 1000.0, 0.1)
		# The part in the person's hand goes with them: one picked, never one
		# lifted out of the model left (_leave_document).
		if not _lifted_across:
			view.doc.builder.held_part = was.doc.builder.held_part
			view.doc.builder.held_color = was.doc.builder.held_color
			view.doc.builder.held_rotation = was.doc.builder.held_rotation
		_lifted_across = false
	view.doc.world.visible = true
	view.doc.builder.visible = true
	view.doc.builder.process_mode = Node.PROCESS_MODE_INHERIT
	if view.camera.is_empty():
		_camera.frame(_built_bounds())
	else:
		_camera.put_state(view.camera)
	# A tab brought back at the start: its work read now, the first time it
	# is shown (documents step 5), and its floor laid once it has landed
	# (uxaudit10 #3: a house brought back in its tab stood on a grey void,
	# its model still saying BASEPLATE 32 32). A new tab lays its own (New).
	if not view.pending.is_empty():
		_load_journal(view, view.pending)
	# What the panels show of the model: drawn again, its selection, its name.
	view.doc.world.rebuilt.emit(view.doc.world.brick_count(), _drawn[0], _drawn[1])
	view.doc.builder.selection_changed.emit(view.doc.builder.selection.size())
	if _bar != null and _store != null:
		_bar._name.text = _store.title
		_bar.model_named.emit(_store.title)
		_bar.show_unsaved()
		if was != null:
			_bar.disk = view.disk
	if _simple_across:
		_simple_across = false
		use_controls(&"simple")
	last_switch_ms = (Time.get_ticks_usec() - began) / 1000.0
	_show_tabs()


## An actor that held a document while it worked (a design run, a Build
## together session: DocRebind.holding) and has let go of one the window no
## longer shows: it follows the window's model again (DocRebind.rejoin), so
## its next run or session begins on the one shown.
func _follow_released() -> void:
	for actor: Node in [_assistant_made, _together_made]:
		if actor == null or not is_instance_valid(actor) or DocRebind.holding(actor) != null:
			continue
		var held: BrickWorld = actor.get("world") as BrickWorld
		if held == null or held == _world:
			continue
		var was: ModelDocument = _docs.doc_of_world(held)
		if was != null:
			DocRebind.rejoin(actor, was, _docs.active().doc, _docs.docs)


## The tab strip as the window's documents stand: each tab's title and its
## dot, the one shown marked (DocTabs.show_tabs), a phone's sheet of them if
## it is up; and the next start told (tabs.json). Only with document tabs on.
func _show_tabs() -> void:
	if _bar == null or _bar.tabs == null or not DocumentManager.tabs_on():
		return
	var titles: PackedStringArray = PackedStringArray()
	var dirty: Array = []
	var shown: DocView = _docs.active()
	for each: DocView in _docs.views:
		titles.append(_title_of(each))
		dirty.append(_bar.tabs.is_unsaved_shown() if each == shown else each.dirty)
	_bar.tabs.show_tabs(titles, _docs.views.find(shown), dirty)
	_bar.refit_tabs()
	if _phone != null and _phone.has_method(&"show_tabs"):
		_phone.call("show_tabs", titles.size())
	if _tab_sheet != null and is_instance_valid(_tab_sheet):
		_tab_sheet.call("fill", titles, _docs.views.find(shown), dirty)
	_keep_tabs()


## Each hidden tab's dot as its model is now, the strip drawn again when one
## changed: a Save that finished in a tab left while it wrote (ModelBar
## ._on_save keeps to its model) took its changes away, and its dot stayed.
func _redot_hidden() -> void:
	if _docs == null or _docs.views.size() < 2 or _bar == null or _bar.tabs == null:
		return
	var changed: bool = false
	for view: DocView in _docs.views:
		if view == _docs.active() or not view.pending.is_empty() or view.doc.restoring or view.doc.store == null:
			continue
		var now: bool = view.doc.store.has_unsaved_work()
		if now != view.dirty:
			view.dirty = now
			changed = true
	if changed:
		_show_tabs()


## The window's tabs as a check reads them: {"titles", "dirty", "shown",
## "cameras" (each tab's focus, yaw, pitch and distance), "asking" (the close
## question's title while it is up), "files" (each saved model a tab of this
## window is or was bound to: its SHA-256 now), "closed" (titles, newest last)}.
func tabs_state() -> Dictionary:
	if _docs == null or _docs.active() == null or _bar == null or _bar.tabs == null:
		return {}
	var tabs: Dictionary = _tabs_now()
	var titles: Array = []
	var dirty: Array = []
	var cameras: Array = []
	for entry: Dictionary in tabs["tabs"]:
		dirty.append(bool(entry.get("dirty", false)))
		cameras.append(entry.get("camera", {}))
	for view: DocView in _docs.views:
		# As the strip draws them: "Untitled 2" (_title_of).
		titles.append(_title_of(view))
		var binding: FileBinding = view.doc.store.binding if view.doc.store != null else null
		if binding != null:
			_tab_files[binding.path] = true
	var files: Dictionary = {}
	# Hashed only for a check that asks (window.brickworksTabFiles): not twice
	# a second for everybody.
	var asked: bool = OS.has_feature("web") \
		and bool(JavaScriptBridge.eval("window.brickworksTabFiles === true", true))
	for path: String in _tab_files if asked else {}:
		files[path.get_file()] = FileBinding.sha_of(FileAccess.get_file_as_bytes(path)) \
			if FileAccess.file_exists(path) else ""
	var asking: BwDialog = _bar.close_question()
	return {"titles": titles, "dirty": dirty, "shown": int(tabs["active"]), "cameras": cameras,
		"asking": asking.title if asking != null else "", "files": files,
		"closed": _closed.map(func(said: Dictionary) -> String: return str(said.get("title", "")))}


## Every file a tab of this window has been bound to (tabs_state).
var _tab_files: Dictionary = {}


## The file the model of [param store] opened from, bound to its tab while
## another tab is shown (ModelBar.bind_file): the bar's again when it is.
func _bind_file_of(store: ModelStore, bound: FileBinding) -> void:
	for view: DocView in _docs.views:
		if view.doc.store == store:
			view.disk = bound


## A tab's title: its model's, or what tabs.json said of one not read yet.
func _title_of(view: DocView) -> String:
	var title: String = _named(view)
	# Numbered as every editor numbers its files of one name, the lowest number
	# no other open tab of that name has: two tabs both "Untitled" could not be
	# told apart (the lead, 12-07), nor "House" and "House" after one file was
	# imported twice (uxaudit5). The tab's words only: the model's name, and
	# what a Save writes, stay its own until the builder names it (polish6:
	# "House 2" was written into an untouched copy's file), and an untouched
	# Untitled is still nobody's work (DocumentManager.untouched).
	var key: String = Names.key(title)
	if view.numbered_as != key:
		view.numbered_as = key
		view.untitled = 0
	if view.untitled <= 0:
		var taken: Dictionary = {}
		for other: DocView in _docs.views:
			if other != view and other.untitled > 0 and other.numbered_as == key \
					and Names.key(_named(other)) == key:
				taken[other.untitled] = true
		view.untitled = 1
		while taken.has(view.untitled):
			view.untitled += 1
	return title if view.untitled == 1 else "%s %d" % [title, view.untitled]


## [param view]'s model's own name, no number given: its title, or as tabs.json
## said it while its work is not read yet.
func _named(view: DocView) -> String:
	if not view.pending.is_empty():
		return str(view.pending.get("title", ModelStore.UNTITLED))
	return view.doc.store.title if view.doc.store != null else ModelStore.UNTITLED


## Where the next start finds the window's tabs, beside the tab's autosave.
const TABS_FILE := "tabs.json"
## The commands whose own key (Shell._add) runs them as their menu rows do
## (_unhandled_key_input): no verb or shortcut of the key's answers them, and
## the key's letter alone does something else in _key_pressed. The window's
## tabs' Ctrl+W, Ctrl+Shift+T and a browser's Alt+Shift+T did nothing, and
## New tab's Ctrl+T went to T's tip; Print instructions' Ctrl+P opened the
## Parts list, P's, and History's Ctrl+Alt+Z undid, Ctrl+Z's (keys4fix).
const ROW_KEYS: Array[String] = ["close_tab", "new_tab", "next_tab", "previous_tab", "reopen_tab",
	"instructions", "history"]
## Closed tabs kept for Reopen closed tab, newest last.
const CLOSED_KEPT := 20
## How long a closed tab's journal is kept, s (docmodel.md 3.4: a week).
const CLOSED_FOR_S := 7 * 24 * 3600
## Closed tabs, newest last: {"journal", "said", "title", "camera", "at"}.
var _closed: Array = []
## What tabs.json holds now (_keep_tabs), not written again the same.
var _tabs_said: String = ""
## The tab being closed while its question is up (close_view).
var _closing_view: DocView = null
## When tabs.json was last looked at against the window, ms.
var _tabs_looked_at: int = 0
## The start has brought the tabs back (restore_tabs) or opened what it was
## given: tabs.json is written from then on, never over the list it reads.
var _tabs_ready: bool = false
## A phone's sheet of the open models while it is up (open_tab_sheet).
var _tab_sheet: Node = null


## What the next start brings back (hot exit, docmodel.md 3.4: as VS Code
## does): the tabs in their order, the one shown, each one's camera and dot,
## and for each of the window's other documents its journal and what bound it
## (ModelStore.journal_said); the first document's work is the tab's own
## autosave, as it always was ("home"). The closed ones too, for Reopen
## closed tab.
func _tabs_now() -> Dictionary:
	var shown: DocView = _docs.active()
	var out: Array = []
	for view: DocView in _docs.views:
		var camera: Dictionary = _camera.state() if view == shown and _camera != null else view.camera
		var dirty: bool = _bar.tabs.is_unsaved_shown() if view == shown else view.dirty
		if not view.pending.is_empty():
			var waiting: Dictionary = view.pending.duplicate()
			waiting["camera"] = camera
			out.append(waiting)
			continue
		var store: ModelStore = view.doc.store
		var entry: Dictionary = {"title": store.title, "camera": camera, "dirty": dirty}
		# The file on the computer its Save writes (ModelBar.disk), known as it
		# was: brought back unbound, Red car.ldr's Ctrl+S after a restart went
		# to the app's own folder again, never the file (desktopwalk 1).
		var bound: FileBinding = _bar.disk if view == shown else view.disk
		if bound != null:
			entry["disk"] = bound.said()
		if store.journal.is_empty():
			entry["home"] = true
		else:
			entry["journal"] = store.journal
			entry["said"] = store.journal_said(store.title)
		out.append(entry)
	return {"version": 1, "active": _docs.views.find(shown), "tabs": out, "closed": _closed}


## A safe start's (the stop screen's Start without reopening your last model,
## src/boot/shell.html safeStart): the session the stop left, "" for none, and
## whether this start has held work of the person's since (TabSession
## .keep_here). Untouched, the next plain start of this tab, or of a tab with
## none of its own, takes the session the stop left back: the safe start had
## been the most recently used, and its empty Untitled was what /app opened
## next, the four tabs left at the stop never brought back (uxaudit12 #2).
var _left_behind: String = ""
var _left_kept: bool = false


## The tabs the stop left said over the safe start's empty plate, kept and not
## reopened, with Open them again (TabSession.go_back): before, the plate said
## nothing of them, nor where they were.
func _tell_left_behind() -> void:
	var titles: PackedStringArray = TabSession.tabs_left(_left_behind)
	if titles.is_empty():
		return
	var words: String = tr("Your %d tabs from before Brickworks stopped are kept, not reopened") % titles.size()
	if titles.size() == 1:
		words = (tr("“%s”, open when Brickworks stopped, is kept, not reopened") % titles[0]
			if not titles[0].is_empty() else tr("Your model from before Brickworks stopped is kept, not reopened"))
	_bar.trouble("left_behind", words, tr("Open them again") if titles.size() > 1 else tr("Open it again"),
		TabSession.go_back)


## A safe start's session made this tab's once it holds work of the person's
## (_left_behind): a part put down, a model opened or a tab of its own.
func _keep_if_worked() -> void:
	if _left_behind.is_empty() or _left_kept:
		return
	for view: DocView in _docs.views:
		if not view.pending.is_empty() or not DocumentManager.untouched(view.doc):
			_left_kept = true
			TabSession.keep_here()
			return


## tabs.json written as the window's tabs stand, when that has changed: at
## every open, close, move and switch, and every two seconds for a camera
## moved or a model saved or renamed (_process_main).
func _keep_tabs() -> void:
	if not _tabs_ready or not DocumentManager.tabs_on() or not _viewing.is_empty() \
			or _docs.active() == null or _bar == null or _bar.tabs == null or _camera == null:
		return
	_keep_if_worked()
	var said: String = JSON.stringify(_tabs_now())
	if said == _tabs_said:
		return
	_tabs_said = said
	var file: FileAccess = FileAccess.open(TabSession.path(TABS_FILE), FileAccess.WRITE)
	if file != null:
		file.store_string(said)


## What tabs.json says, or {}.
func _read_tabs() -> Dictionary:
	var path: String = TabSession.path(TABS_FILE)
	if not FileAccess.file_exists(path):
		return {}
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return read if read is Dictionary else {}


## [param path] is one of this window's journals: in its own folder
## (ModelStore.journals), an .ldr, there now. Nothing tabs.json names outside
## it is read.
static func _journal_ours(path: String) -> bool:
	return path.begins_with(ModelStore.journals()) and path.get_base_dir() + "/" == ModelStore.journals() \
		and path.get_extension() == "ldr" and not path.get_file().begins_with(".") \
		and FileAccess.file_exists(path)


static func _as_dict(said: Variant) -> Dictionary:
	return said if said is Dictionary else {}


## The window's tabs as tabs.json left them (hot exit): their order, the one
## shown and each one's camera. Each other document is made now and its work
## read from its journal the first time it is shown (_load_journal), so only
## the tab shown costs the start a model's open. The tab's own model, the
## first document's, came back as it always did, from the tab's autosave; a
## list that leaves it out had it closed, and it stays off the strip, empty,
## for the next new tab. Main's start calls it once the model is back; a
## probe, as it likes.
func restore_tabs() -> void:
	_tabs_ready = true
	if not DocumentManager.tabs_on() or _docs.views.size() != 1:
		return
	var kept: Dictionary = _read_tabs()
	var home: DocView = _docs.views[0]
	var order: Array[DocView] = []
	for entry: Variant in kept.get("tabs", []):
		var said: Dictionary = _as_dict(entry)
		var bound: FileBinding = FileBinding.of_said(said.get("disk"))
		var title: String = str(said.get("title", ""))
		# The tab's own model came back as this tab said it: by its title, or,
		# a file of the person's, from the tab's own autosave (work there, not a
		# saved model of the app's the start opened in its place) under the
		# name the file's text gives it: its first line's ("Car" for Red
		# car.ldr), or none (a Studio .io's "Untitled Model").
		var held: bool = not DocumentManager.untouched(home.doc)
		var came_back: bool = _store.title == title or (bound != null and held
			and not _store.has_own_file() and (_store.title == ModelStore.UNTITLED
				or (FileAccess.file_exists(bound.path) and _store.title == ModelStore.title_in(
					FileAccess.get_file_as_string(bound.path), bound.path.get_file()))))
		# A file of the person's whose work did not come back (opened and never
		# changed, so never kept) while the tab holds nobody's work: a tab of
		# its own read from the file (_load_journal), below. It came back an
		# empty Untitled (desktopwalk2 L2). Never in place of work that came
		# back: the tab is the window's first, and dropped from the list its
		# work went off the strip, for the next open to take.
		if bool(said.get("home", false)) and (came_back or bound == null or held or order.has(home)):
			if not order.has(home):
				home.camera = _as_dict(said.get("camera"))
				# Shown now: its file is the bar's (ModelBar.disk), and the
				# tab's once another is shown (_leave_document); called as the
				# tab was, the file's name, not its first line's.
				if _bar.disk == null and came_back and bound != null:
					_bar.disk = bound
					if not title.is_empty() and _store.title != title:
						_store.title = title
						_store.heading_kept = true
					# Its autosave that file byte for byte: as opened from it
					# again, no dot (ModelStore.opened_again_from).
					if _store.opened_again_from(bound.path, ModelStore.read_kept(_store.own_autosave()).model):
						_bar.show_unsaved()
						_bar._name.text = title
						_bar.model_named.emit(title)
				order.append(home)
			continue
		var journal: String = str(said.get("journal", ""))
		# A tab of a file of the person's whose work was never written (opened
		# and not changed) comes back from that file (_load_journal).
		if not _journal_ours(journal) and FileBinding.of_said(said.get("disk")) == null:
			continue
		var doc: ModelDocument = _make_document()
		if _journal_ours(journal):
			doc.store.journal = journal
		doc.restoring = true
		var view: DocView = _docs.add(doc)
		view.pending = said.duplicate()
		# A home tab's file read into a tab of its own is not the home's.
		view.pending.erase("home")
		view.camera = _as_dict(said.get("camera"))
		view.dirty = bool(said.get("dirty", false))
		view.disk = FileBinding.of_said(said.get("disk"))
		order.append(view)
	_closed = []
	for entry: Variant in kept.get("closed", []):
		var said: Dictionary = _as_dict(entry)
		if _journal_ours(str(said.get("journal", ""))):
			_closed.append(said)
	_sweep_journals(order)
	if order.is_empty():
		return
	_docs.views.assign(order)
	var shown: int = clampi(int(kept.get("active", 0)), 0, order.size() - 1)
	if order[shown] == home:
		if not home.camera.is_empty():
			_camera.put_state(home.camera)
	else:
		# Left for the tab shown, the first keeps the camera it was left with,
		# not the start's framing (_leave_document keeps the window's).
		var home_camera: Dictionary = home.camera
		_docs.show_view(order[shown])
		if not home_camera.is_empty():
			home.camera = home_camera
	_show_tabs()


## The journals of documents neither open nor closed in the last week taken
## away: a window's other documents leave theirs when the tab goes.
func _sweep_journals(open: Array[DocView]) -> void:
	var kept: Dictionary = {}
	for view: DocView in open:
		kept[view.doc.store.journal] = true
	for said: Dictionary in _closed:
		kept[str(said.get("journal", ""))] = true
	# The copies an open took off in a document no tab holds now: its Undo
	# went with it (ModelStore.aside_folder).
	var asides: String = TabSession.path(ModelStore.SET_ASIDE)
	if DirAccess.dir_exists_absolute(asides):
		for name: String in DirAccess.get_directories_at(asides):
			if kept.has(ModelStore.journals() + name + ".ldr"):
				continue
			for file: String in DirAccess.get_files_at(asides + name):
				DirAccess.remove_absolute(asides + name + "/" + file)
			DirAccess.remove_absolute(asides + name)
	var folder: String = ModelStore.journals()
	if not DirAccess.dir_exists_absolute(folder):
		return
	var now: int = int(Time.get_unix_time_from_system())
	for name: String in DirAccess.get_files_at(folder):
		var path: String = folder + name
		if kept.has(path) or not name.ends_with(".ldr"):
			continue
		if now - FileAccess.get_modified_time(path) > CLOSED_FOR_S:
			DirAccess.remove_absolute(path)


## [param view]'s work read from the journal [param entry] names (a tab
## brought back at the start, the first time it is shown; a closed tab
## reopened): bound to its file as the journal said (ModelStore
## .restore_journal), its camera put back, and its changes heard from then on.
func _load_journal(view: DocView, entry: Dictionary) -> int:
	view.pending = {}
	var doc: ModelDocument = view.doc
	doc.restoring = true
	var kept: ModelStore.Kept = ModelStore.read_kept(str(entry.get("journal", "")))
	var text: String = LdrModel.text_of(kept.model) if kept.found else ""
	# The bytes the work is read from, held to the person's file below.
	var restored: PackedByteArray = kept.model if kept.found else PackedByteArray()
	# A file of the person's opened and never changed has no work kept: the
	# file itself, as it opened (desktopwalk2 L2: it came back an empty
	# Untitled).
	if text.is_empty() and view.disk != null and FileAccess.file_exists(view.disk.path):
		restored = FileAccess.get_file_as_bytes(view.disk.path)
		var read: Dictionary = ModelFilePicker.read(restored, view.disk.path.get_file(), doc.store.library)
		text = str(read["text"]) if str(read["error"]).is_empty() else ""
		# Known as the bytes just read: the work is the file as it is now, never
		# "changed elsewhere" against what the last start knew of it.
		if not text.is_empty():
			view.disk = FileBinding.read(view.disk.path)
			if view == _docs.active() and _bar != null:
				_bar.disk = view.disk
	var placed: int = 0
	if not text.is_empty():
		# For this tab's document, whoever asked: Reopen closed tab's key runs
		# under the intent of the tab shown when it was pressed, and the open
		# planned there was refused as a write into the wrong document.
		var by := Builder.Intent.new("", doc.ticket())
		var landed: Variant = await Builder.on_wait(by, doc.store.restore_journal.bind(text,
			_as_dict(entry.get("said"))))
		placed = landed if landed is int else 0
	# A file of the person's keeps the name its tab had (the file's, ModelBar
	# .file_title, or one typed since), never its first line's nor the
	# journal's id: an .io came back as "26 Fb 1c 9d 5a…" (desktopwalk2 L2).
	var title: String = str(entry.get("title", ""))
	if view.disk != null and not text.is_empty() and not title.is_empty() and title != ModelStore.UNTITLED:
		if doc.store.title != title:
			doc.store.title = title
			doc.store.heading_kept = true
	doc.restoring = false
	doc.store.listen()
	# Read from another file than its own (a closed tab reopened into a new
	# tab, or into the first's, whose work is the tab's autosave): written
	# there now, or the next start found its tab gone or empty.
	if not text.is_empty() and doc.store.own_autosave() != str(entry.get("journal", "")):
		doc.store.touch()
	if view == _docs.active() and _bar != null:
		_bar._name.text = doc.store.title
		_bar.model_named.emit(doc.store.title)
		_bar.show_unsaved()
		# What it stands on, as its model says, under what landed (uxaudit10
		# #3): the floor is laid on open, New and the first show, and a tab
		# brought back was none of those.
		# Laid as this tab's own edit, whoever pressed what showed it.
		if _floor != null and _floor.store == doc.store and _floor.is_stale():
			Builder.on(Builder.Intent.new("", doc.ticket()), _lay_baseplate)
		await get_tree().process_frame
		if view.camera.is_empty():
			_camera.frame(_built_bounds())
		else:
			_camera.put_state(view.camera)
	if text.is_empty() and _bar != null:
		_bar.say("Could not bring back “%s”: its work was not kept" % str(entry.get("title", ModelStore.UNTITLED)))
	# Brought back as the person's file it is bound to holds it, byte for byte:
	# that file as it opened, again, with no dot; unsaved changes keep theirs
	# (ModelStore.opened_again_from). Once its floor is down, which is the
	# open's own.
	if view.disk != null and placed > 0 and doc.store.opened_again_from(view.disk.path, restored):
		view.dirty = false
		if view == _docs.active() and _bar != null:
			_bar.show_unsaved()
	_show_tabs()
	return placed


## Who is working in [param doc] so that its tab cannot close under them: a
## design run, a Build together session (DocRebind.holding); "" for nobody.
func _working_in(doc: ModelDocument) -> String:
	if DocRebind.holding(_assistant_made) == doc:
		return "Claude"
	if DocRebind.holding(_together_made) == doc:
		return "Build together"
	return ""


## The tab [param view] closed (its ×, the middle button on it, File › Close
## tab and its key): shown first, then asked once if its model has changes
## not saved (ModelBar.ask_to_close: Save, Don't save, Cancel), and taken off
## the strip, its work kept a week for Reopen closed tab. Closing the last tab
## leaves a new Untitled one. Not while somebody works in it (_working_in).
func close_view(view: DocView) -> void:
	if _closing_view != null or view == null or not _docs.views.has(view):
		return
	var actor: String = _working_in(view.doc)
	if not actor.is_empty():
		_bar.say("%s is working in “%s”: stop it first, then close its tab" % [actor, _title_of(view)])
		return
	_closing_view = view
	# An open under way in the tab shown lands first (show_tab): the close's
	# question is then asked of the tab it is for, and nothing lands in a
	# model being closed.
	await _bar.until_landed()
	if view != _docs.active() and _docs.views.has(view):
		_docs.show_view(view)
		while view.doc.restoring:
			await get_tree().process_frame
	var closing: bool = false
	if view == _docs.active():
		closing = await _bar.ask_to_close()
	if closing and _docs.views.has(view) and view == _docs.active():
		await _drop_view(view)
	_closing_view = null


## The tab shown, [param view], off the strip once its question is answered:
## the tab beside it shown (the one to its right, else its left), and its
## document closed (DocumentManager.remove), or, for the window's first, its
## model emptied in place and kept off the strip for the next new tab. The
## last tab closed is emptied in place, or gives way to that one.
func _drop_view(view: DocView) -> void:
	var doc: ModelDocument = view.doc
	var title: String = _title_of(view)
	var home: bool = doc.store.journal.is_empty()
	_remember_closed(view)
	if home:
		# Main's own, the tab's autosave: a new model in its place, as New makes one.
		await _bar._start_new()
		_store.write_now()
	var next: DocView = null
	if _docs.views.size() > 1:
		var at: int = _docs.views.find(view)
		next = _docs.views[at + 1] if at + 1 < _docs.views.size() else _docs.views[at - 1]
	elif not home and _docs.parked() != null:
		next = _docs.unpark(_docs.parked())
	if next != null:
		_docs.show_view(next)
		_docs.remove(view, home)
	_show_tabs()
	_bar.say("Closed “%s”" % title)


## [param view], shown, about to close: its work as it stands written to a
## journal kept for Reopen closed tab, with what bound it and its camera. The
## first document's work is the tab's autosave, which the next model takes:
## copied to a journal of its own first.
func _remember_closed(view: DocView) -> void:
	var store: ModelStore = view.doc.store
	store.write_now()
	var journal: String = store.journal
	if journal.is_empty():
		DirAccess.make_dir_recursive_absolute(ModelStore.journals())
		journal = ModelStore.journals() + (store.doc_id if ModelDocument.is_id(store.doc_id)
			else ModelDocument.new_id()) + ".ldr"
		if DirAccess.copy_absolute(ModelStore.autosave(), journal) != OK:
			return
	_closed.append({"journal": journal, "said": store.journal_said(store.title), "title": store.title,
		"camera": _camera.state(), "at": int(Time.get_unix_time_from_system())})
	while _closed.size() > CLOSED_KEPT:
		_closed.pop_front()


## The tab closed last back (Ctrl+Shift+T), to the right of the one shown or
## in place of an untouched Untitled one, as it was when it closed: its work,
## its file, its camera.
func reopen_closed() -> void:
	if _closed.is_empty():
		_bar.say("No closed tab to reopen")
		return
	# Once an open under way in the tab shown has landed (show_tab).
	await _bar.until_landed()
	if _closed.is_empty():
		return
	var entry: Dictionary = _closed.pop_back()
	if not _journal_ours(str(entry.get("journal", ""))):
		_bar.say("Could not reopen “%s”: its work was not kept" % str(entry.get("title", "")))
		_keep_tabs()
		return
	_document_for_open()
	var view: DocView = _docs.active()
	view.camera = _as_dict(entry.get("camera"))
	view.doc.restoring = true
	_show_tabs()
	await _load_journal(view, entry)
	_bar.say("Reopened “%s”" % _title_of(view))


## The tab [param step] along from the one shown (1 the next, -1 the one
## before, round the ends) shown: Ctrl+Tab and Ctrl+Shift+Tab.
func tab_along(step: int) -> void:
	var view: DocView = _docs.view_along(step)
	if view != null:
		show_tab(view)


## A tab the person pressed (the strip, its keys, a phone's sheet) shown: at
## once, or, while the model shown is being opened (ModelBar.is_opening), as
## soon as it is in and what follows an open has been done to it
## (_process_main). Shown in the middle of it, the open went on into a model
## no longer shown and its floor, its view and the panels' word of it went to
## the one shown (editrev5 F5). The newest press wins.
func show_tab(view: DocView) -> void:
	if view == null or not _docs.views.has(view):
		return
	if _bar != null and _bar.is_opening() and view != _docs.active():
		if _tab_wanted == null:
			_tab_wanted_at = Time.get_ticks_msec()
		_tab_wanted = view
		_bar.say("Showing “%s” once this model is open" % _title_of(view))
		return
	_tab_wanted = null
	_docs.show_view(view)


## A tab pressed while the model shown was being opened (show_tab), and when.
var _tab_wanted: DocView = null
var _tab_wanted_at: int = 0


## DocRebind's warming while it goes ({} when done or not begun): what the
## window's first switch needs read of its scripts and their fields, read
## [constant WARM_US] a frame from the start, with document tabs on. Read
## in the switch's own frame, the first switch held the window 1.7 to 2.8 s
## (editrev5 F8).
var _rebind_warm: Dictionary = {}
const WARM_US := 3000


func warm_rebind() -> void:
	if DocumentManager.tabs_on() and _docs != null:
		_rebind_warm = DocRebind.warm_begin(get_tree().root, _docs.docs)


func _warm_rebind_step() -> void:
	if DocRebind.warm_step(_rebind_warm, WARM_US):
		_rebind_warm = {}


## The tab at [param from] put at [param to] (a drag along the strip).
func move_tab(from: int, to: int) -> void:
	_docs.move_view(from, to)
	_show_tabs()


## A phone's sheet of the open models (the name's ⌄ in its top bar): each
## with its dot, a tap shows it, × closes it, and New.
func open_tab_sheet() -> void:
	if _tab_sheet != null and is_instance_valid(_tab_sheet):
		return
	_tab_sheet = TabSheet.new()
	add_child(_tab_sheet)
	_tab_sheet.connect("picked", func(n: int) -> void:
		if n >= 0 and n < _docs.views.size():
			show_tab(_docs.views[n]))
	_tab_sheet.connect("closing", func(n: int) -> void:
		if n >= 0 and n < _docs.views.size():
			close_view(_docs.views[n]))
	# New model at its foot: a tab of its own, as the strip's + (ModelBar.new_tab).
	_tab_sheet.connect("new_wanted", func() -> void: _bar.new_tab())
	_tab_sheet.connect("moved", move_tab)
	_show_tabs()
	await _tab_sheet.call("ask", self)
	if is_instance_valid(_tab_sheet):
		_tab_sheet.queue_free()
	_tab_sheet = null


func _build_ui() -> void:
	# Before anything reads it: /app?assistant=on. And /app?settings=general,
	# for once the window is up.
	_assistant_from_address()
	_settings_from_address()
	# What is compiled on a worker after the start waits for the first pick's
	# warm-up, which the web's studio runs once it is up (_after_pick_warm).
	_pick_warm_due = OS.has_feature("web") and _renders_when_idle and _viewing.is_empty()
	# The library has no scene tree of its own, so it borrows this one to
	# park its HTTP requests on.
	_library.set_fetch_host(self)
	_library.fetched.connect(_on_part_fetched)
	_library.fetch_failed.connect(_on_part_failed)

	_store = ModelStore.new()
	_docs.active().doc.store = _store
	# A run driven from the command line is not somebody's session, so it
	# leaves their working model alone. Set before anything opens, or the
	# open's own autosave gets in first. A session over MCP is somebody's:
	# it builds in front of them.
	_store.keeps = not _given_any(DRIVEN_ARGUMENTS)
	# Nor a probe: every one that opened the app wrote this machine's own
	# autosave, so the desktop app reopened whatever the last test left.
	# A probe about the autosave turns it on for itself.
	if OS.get_cmdline_args().has("--script"):
		_store.keeps = false
	# Nor somebody else's model, shared by link and opened to look at:
	# nothing about it is written anywhere, Save included.
	if not _viewing.is_empty():
		_store.keeps = false
		_store.read_only = true
	# Nor does any of those hold a tab's session (TabSession): a design
	# run had taken the one the person's next window would have opened.
	TabSession.driven = not _store.keeps
	TabSession.viewing = not _viewing.is_empty() and not OS.get_cmdline_args().has("--script")
	_store.world = _world
	_store.library = _library
	_store.builder = _builder
	# The first visit's car, untouched, is nobody's: never the working model
	# a later start brings back (simplesave F1).
	_store.unkept = car_untouched
	_store.first_visit_example = SAMPLE_MODEL
	# Whatever puts another model in the car's place takes the car's flag as
	# it begins, not once it says so: every open clears the world before its
	# first part goes down, as do Clear, a mosaic, Brick Art and an undone
	# open. Together's join opens the session's model, then waits up to 90 s
	# for its parts on their way before bar.opened, and Simple picked
	# meanwhile put the session's model away for an empty plate (F6). An
	# open refused before anything is destroyed leaves the car, flag and all.
	_world.cleared.connect(func() -> void: _sample_untouched = false)
	# Steps forgotten over the model as it stands, whoever forgets them (a
	# Build together session as it starts and ends), leave what they did in
	# it with nothing to undo: the model is changed (ModelStore.forgot).
	_builder.forgot_hook = _store.forgot
	# A drive undone or redone takes what landed after it was kept with it.
	_builder.motions_hook = _store._follow_motions
	# And what landed once a sequence played as one step let it.
	_store.held_landed.connect(func(_count: int) -> void: _on_landed())

	# What the model stands on: src/render/floor_layer.gd.
	_floor = FloorLayer.new()
	_floor.name = "Floor"
	_floor.world = _world
	_floor.builder = _builder
	_floor.store = _store
	_floor.library = _library
	_floor.model_bounds = _model_bounds
	add_child(_floor)
	# The ground's shadow is the sun's alone: lit by the fill or the rim,
	# which cast none, it is clear everywhere (FloorLayer.SHADOW_LAYER).
	for light_name: String in ["Fill", "Rim"]:
		var light: DirectionalLight3D = get_node(light_name)
		light.light_cull_mask &= ~FloorLayer.SHADOW_LAYER
	# A plate made part of the model, or the floor again, changes what is
	# counted and weighed without changing a brick: counted again now.
	_floor.changed.connect(func() -> void:
		_stability_revision = -1
		_stability_at = 0
		_on_rebuilt(_world.brick_count(), _drawn[0], _drawn[1]))
	_builder.scenery = _store.scenery
	_builder.floor_hook = _floor.put
	_builder.store_hook = _put_identity

	_stability = Stability.new()
	_stability.library = _library
	_stability.lattice = _builder.lattice
	# Its verdict weighs the joints as View, Stress does, so the two agree.
	_stability.with_margins = true

	_thumbnails = PartThumbnails.new()
	_thumbnails.library = _library
	add_child(_thumbnails)

	# The geometry this build did not ship may not live beside it, and
	# only the deployment knows where it does. Everything the builder
	# does is already running by the time it answers, and none of it
	# waits on the answer except a part this build does not carry:
	# requests for those are held until it says, and a deployment that
	# serves its own parts would otherwise hold them for ever waiting
	# on a URL that was never going to come.
	_deployment = Deployment.new()
	_deployment.settled.connect(func() -> void:
		if not _deployment.parts_url.is_empty():
			# The real answer, which replaces anything guessed before
			# it arrived. A probe that fails — offline for a moment at
			# startup — used to pin the guess for the rest of the
			# session, and the guess is this deployment, which carries
			# only the parts it shipped with. Every other part then
			# fetched a web page and was reported as broken geometry.
			_library.remote_parts = _deployment.parts_url
		elif _deployment.answered and _library.remote_parts.is_empty():
			# Only once the deployment has actually said so.
			#
			# This fired whenever the probe finished, including when it
			# failed — pinning "next to the app" for the rest of the
			# session. This deployment serves no geometry at all, so
			# every part outside the pack it ships with was then
			# fetched from somewhere that 404s, and the browser console
			# filled up with parts that do exist, at an address that
			# was never going to have them.
			_library.remote_parts = Origin.here() + "/parts/")
	add_child(_deployment)

	# Who is here. It waits on the deployment to learn where to sign in,
	# then renews any session this device kept.
	_account = Account.new()
	_account.deployment = _deployment
	# A probe or a command-line run starts signed out and leaves the
	# person's kept session alone. So does a shared model's viewer: it
	# needs nobody signed in, and a session renewed here and in the
	# visitor's own tab at once would end it.
	_account.keeps = _gate_wanted() and not gate_for_probe and _viewing.is_empty()
	add_child(_account)

	# Models shared by link: publishing this one, and opening somebody's.
	# A probe hands in its own, which answers without a network.
	if _shared == null:
		_shared = SharedModels.new()
	add_child(_shared)
	_model_library = ModelLibrary.new()
	_model_library.parts = _library
	_model_library.deployment = _deployment
	add_child(_model_library)
	# People's pictures, on Account and in Welcome back (BwFace).
	BwFace.source = _model_library

	# The assistant is made the first time it is asked for (_make_assistant).

	# Before the first panel, so every tick box and switch is made with
	# pictures that show on a dark panel; redrawn when the density changes.
	Look.apply(get_viewport())
	# Then the system's theme over the engine's, Look's own above among it:
	# what has no theme of its own takes the system's type, controls, marks
	# and roles, not the engine's (BwTheme.dress_window, uxaudit).
	BwTheme.dress_window()
	# Light or dark as the person chose (the site's choice in a browser),
	# else as the computer is, before the first panel is made, and followed
	# as either changes (ThemeChoice; uxaudit3: light was unreachable).
	ThemeChoice.start()
	# Every rounded box drawn smooth at the window's density, again as it
	# changes (lookrules: the owner saw every corner jagged).
	BwTheme.follow(get_tree().root)
	get_tree().root.size_changed.connect(func() -> void:
		Look.apply.call_deferred(get_viewport()))

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUD.add_child(column)

	_bar = ModelBar.new()
	_bar.world = _world
	_bar.builder = _builder
	column.add_child(_bar)
	_bar.bind(_store)
	# A model file dropped on the window opens as From a file opens one
	# (ModelBar.open_dropped); anything else dropped is left to its taker.
	get_window().files_dropped.connect(func(paths: PackedStringArray) -> void:
		_bar.open_dropped(paths))
	# A change planned in a model no longer open, refused (ModelDocument
	# .admits): said over the model, over whatever else is said this frame.
	_docs.active().doc.refused.connect(_bar.say_over)
	# Document tabs (DocumentManager.tabs_on, off only for a check): an open or
	# New over a model of somebody's goes to a tab of its own, the strip's +
	# opens one (ModelBar.new_tab), and its tabs switch between them.
	if DocumentManager.tabs_on():
		_bar.new_document = _document_for_open
		_bar.show_open = _show_open
		_bar.bind_elsewhere = _bind_file_of
		_bar.tabs.tab_picked.connect(func(n: int) -> void:
			if n >= 0 and n < _docs.views.size():
				show_tab(_docs.views[n]))
		_bar.model_named.connect(func(_named: String) -> void: _show_tabs())
		# Closing a tab asks what a dirty one asks (close_view); a drag moves it.
		_bar.close_document = func() -> void: close_view(_docs.active())
		_bar.tabs.tab_close_wanted.connect(func(n: int) -> void:
			if n >= 0 and n < _docs.views.size():
				close_view(_docs.views[n]))
		_bar.tabs.tab_moved.connect(move_tab)
		_show_tabs()
	# The header's Simple | Full (AppHeader.controls_switch).
	_bar.controls_picked.connect(func(layer: StringName) -> void: use_controls(layer))
	# The assistant remembers which bricks were its own by id, and
	# BrickWorld numbers from one again after a clear — so without this
	# those ids name the new model's bricks and the next design deletes
	# them. Same family as the undo bug, through a different door.
	# Forget, not clear. By the time either of these fires the world has
	# already been replaced, and the ids the assistant is holding name
	# bricks of the new model — so clearing removes the first few bricks
	# of whatever was just opened.
	_bar.cleared.connect(func() -> void:
		# Clear keeps a model's name, but an example's is not the person's
		# to keep: what they build next is not the example. A picture they
		# laid on it to build over is theirs, and stays where it lies, as
		# Clear leaves it on a model of their own: said where it is now, the
		# example's file gone and its lift with it (ModelStore.lift).
		if _store.example:
			_store.begin(ModelStore.UNTITLED, _reference.said() if _reference != null else {})
		_sample_untouched = false
		if _assistant_made != null:
			_assistant_made.forget_built()
		_lay_baseplate()
		_on_model_changed())
	_bar.model_named.connect(_show_name)
	_bar.started_new.connect(func() -> void:
		_sample_untouched = false
		if _assistant_made != null:
			_assistant_made.forget_built()
		if _chat_made != null:
			_chat_made.new_chat()
		# A new model stands on what the person chose for new ones.
		_store.model_floor = ModelFloor.preferred()
		_lay_baseplate()
		_on_model_changed()
		_camera.frame(_built_bounds()))
	_bar.opened.connect(func(_bricks: int) -> void:
		_sample_untouched = false
		if _assistant_made != null:
			_assistant_made.forget_built()
		# The open's own: its floor under it is no edit, and an unedited save
		# still writes its file (ModelStore.as_opened).
		_store.as_opened(func() -> void:
			_lay_baseplate()
			_on_model_changed())
		# Not again for a big model framed as it was first drawn: the
		# person may have turned the view since.
		if _framed_in != _world.generation():
			_frame_opened())
	# A big model on the screen before it is whole (ModelStore.shown): its
	# floor laid and the view framed on it then.
	_store.shown.connect(func() -> void:
		_lay_baseplate()
		_frame_opened()
		_framed_in = _world.generation())

	var layout := HBoxContainer.new()
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 0)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(layout)

	_bin = PartsBin.new()
	_bin.library = _library
	_bin.thumbnails = _thumbnails
	_bin.builder = _builder
	_bin.store = _store
	# On a phone the bin is the parts sheet's, drawn in points (PhoneShell),
	# and drawn again when a turn changes them (PartsBin.draw_at).
	if _phone_wanted():
		var per_point: float = Phone.per_point(get_viewport())
		_bin.zoom = per_point * PartsBin.FINGER_ZOOM
		_bin.least = per_point * Phone.TARGET
		_bin.by_finger = true
	# The eyedropper changes what is held, so the bin and the palette have
	# to follow — a swatch that still shows red after picking up a blue
	# brick is a swatch that is lying.
	# The parts dock follows the builder's part and colour itself.
	_builder.picked.connect(func(part_id: String, color_code: int) -> void:
		_bin.show_held(part_id, color_code)
		_refresh_preview()
		_bar.say("Picked %s" % _part_said(part_id)))

	_bin.part_chosen.connect(_on_part_chosen)
	_bin.chose_by_keyboard.connect(_on_part_chosen_by_keys)
	_bin.construction_chosen.connect(func(parts: Array, what: String) -> void:
		_verbs.hold(parts, what))
	_bin.own_assembly_chosen.connect(_hold_own_assembly)
	_bin.color_chosen.connect(_on_color_chosen)
	_bin.swatch_pressed.connect(_on_swatch_pressed)
	_bin.part_drag_moved.connect(_on_part_drag_moved)
	_bin.part_dropped.connect(_on_part_dropped)

	# The parts bin at the top of the left-hand column, its colours under it.
	# The model tree and the properties are down the right (_side), so the
	# bin has the column's height for its parts. A phone's parts are a sheet
	# of its own (PhoneShell), and its drawer down the left has the tree and
	# the properties over the colours (Shell.build).
	_stack = PanelStack.new()
	# A list thrown by a finger glides as a phone's does (FlingScroll): every
	# list and panel that scrolls, a shared model's viewer's too. The desktop's
	# wheel is its own.
	if Phone.on():
		add_child(FlingScroll.new())
	# A phone's or a tablet's keyboard for the studio's fields, in a browser:
	# without it a tap in a field brought none up (WebKeyboard). Made only
	# where the page wants it (a finger is the pointer): one made on a
	# desktop and freed in its own _ready ran its _process once in that
	# frame, page unset, and a release build's call on null trapped
	# ("RuntimeError: null function": a desktop viewer of a taken-down
	# link, pffix 2026-12-01).
	if WebKeyboard.wanted():
		add_child(WebKeyboard.new())
	if OS.has_feature("web"):
		# One write of the browser's storage after another, never one
		# dropped (_store_in_browser).
		JavaScriptBridge.eval(_SYNCS_IN_TURN, false)
		# The page asks this tab's files whether a write it waits on is still
		# this tab's to store (_PAGE_READS_FILES).
		JavaScriptBridge.eval(_PAGE_READS_FILES, false)
		# The page's way to have the working model written at once: before
		# the loading screen opens the studio again after the browser took
		# its drawing back (src/boot/shell.html, webglcontextlost).
		_keep_now = JavaScriptBridge.create_callback(func(_args: Array) -> void:
			if _store != null:
				_docs.write_all()
				_store_in_browser())
		JavaScriptBridge.get_interface("window").brickworksKeepNow = _keep_now
	if _phone_wanted():
		_phone = Later.make(&"PhoneShell")
		_phone.app = self
		_phone.bin = _bin
		$HUD.add_child(_phone)
		# Fit, an open and New fill the phone's room by the model's corners,
		# as Simple frames it, in Full too (CadCamera.fits_by_corners).
		_camera.fits_by_corners = true
		_touch = TouchSizing.new()
		add_child(_touch)
		# A sheet holding the field typed in lays itself out above the
		# keyboard as it comes and goes (PhoneShell.Sheet._room).
		_touch.keyboard_moved.connect(Callable(_phone, &"keyboard_moved"))
	else:
		_stack.add_section(_bin)
		# A shared model's viewer on a phone: its dialogs and sheets (the
		# timeline's More, Go to a step, the parts list) sized for a finger
		# as the studio's are. They were the desktop's, 28 by 12 points (ux15).
		if Phone.on():
			_touch = TouchSizing.new()
			add_child(_touch)
	_bin_dock = SideDock.new()
	_bin_dock.title = "Parts"
	_bin_dock.icon = "parts"
	_bin_dock.holds = "the model tree, the properties and the colours" if _phone != null \
		else "the parts bin and the colours"
	# On a desktop's width the studio's frame holds the parts browser
	# (PartsDock, partsdock) in the left column, in the parts slot; the bin's
	# column stays made under it, out of sight, for what still reads the bin.
	if _phone == null:
		_parts_slot = Control.new()
		_parts_slot.name = "PartsSlot"
		_parts_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_parts_slot.add_child(_stack)
		_stack.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bin_dock.setup(_parts_slot, SideDock.Edge.LEFT, _parts_wide(LEAST_ACROSS))
	else:
		_bin_dock.setup(_stack, SideDock.Edge.LEFT, _parts_wide(LEAST_ACROSS))
	layout.add_child(_bin_dock)

	# The column of the panels that work on the model as it is seen:
	# Motions, Simulate, the hose tool, Colour the hidden parts and Stress's
	# legend, beside the model's rather than over it, shown only while one
	# is open (the panels go in it below). It scrolls when the window is
	# shorter than they are.
	_tool_column = ScrollContainer.new()
	_tool_column.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tool_column.custom_minimum_size = Vector2(SIMULATE_WIDTH, 0)
	_tool_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tool_column.visible = false
	# Backed all the way down: below a short panel the model was drawn
	# where a click does not reach it. A side panel of the frame's, its
	# ground and the line on the model's side (FrameLeft, uxaudit), its
	# panels flat on it (ToolPanel); it was a dark of its own.
	# In the frame's theme, light or dark as every zone is (StudioFrame
	# .retheme redresses it with them): with none of its own it took the
	# engine's default, which is the dark one (BwTheme.dress_window), and
	# Booklet, Stress, Simulate and Motions stood dark beside a light left
	# panel (toolcolumn, 12-07).
	_tool_column.theme = BwTheme.theme()
	_tool_column.theme_type_variation = &"FrameLeft"
	layout.add_child(_tool_column)
	_tool_panels = VBoxContainer.new()
	_tool_panels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tool_panels.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tool_column.add_child(_tool_panels)

	# The middle column is the viewport. Nothing is drawn into it, but the
	# counters and the key list live at its top and bottom so they cannot
	# end up underneath a panel.
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_theme_constant_override("separation", 0)
	layout.add_child(middle)

	# Above the model, not over it: what is said about the model for a
	# while. The banner for a sub-assembly being edited and the offer to
	# seat old parts lay over its top middle, where a click meant for a
	# part landed on them. Shown only while something in it is.
	# In the theme of the moment as the frame's bars are (the frame's
	# retheme redresses it with the app): it drew a dark ground of its own,
	# which crossed the top of a light studio (themefaces).
	_notices = PanelContainer.new()
	_notices.theme = BwTheme.theme()
	_notices.theme_type_variation = &"FrameNotices"
	# A tablet's and a phone's layout has no frame to redress it: it follows
	# a turn itself, its lines with it.
	BwTheme.follows(_notices)
	_notices.visible = false
	# Every line of the strip one width, centred: the strip's room, up to
	# NoticeLines.WIDE. Each was as wide as its words made it, the update's
	# wider than the rest (the lead, 12-09); then the width given held the
	# strip, and the layout, past a tablet's edge (phone390).
	var notes := NoticeLines.new()
	_notices.add_child(notes)
	# A note enters the tree again when the strip is lent to Simple's layer
	# and back (use_controls): connected once.
	# The offers that ask (Reload, an update, seating parts) are plain nodes
	# kept here for their place in the tree: they ask in a BwDialog and are
	# never a line of the strip.
	notes.child_entered_tree.connect(func(note: Node) -> void:
		var line := note as Control
		if line != null and not line.visibility_changed.is_connected(_show_notices):
			line.visibility_changed.connect(_show_notices))
	middle.add_child(_notices)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(spacer)
	_over_model = spacer
	# The view is centred on this column and framed to it, rather than to
	# the window behind the columns (CadCamera.seen): with one column open
	# the model sat 168 units to the side of the room it had.
	_camera.seen = _model_rect
	_camera.over = _model_over
	_camera.floats = _model_floats
	_camera.lens_moved.connect(_hover_again)

	# View, Split: the model straight on beside this column, in the model's
	# own room and none of the columns' (SplitView). A ray from the screen
	# over it is its camera's, so a click there places and picks through it.
	_split = SplitView.new()
	_split.camera = _camera
	_split.beside_of = middle
	_split.world = _world
	_split.bounds = _built_bounds
	layout.add_child(_split)
	_camera.second = _split
	middle.resized.connect(_split.fit)
	_split.shown_changed.connect(_hover_again)

	# In the viewport column, at the top, which is where every other 3D
	# tool puts a view cube.
	#
	# It was anchored to the bottom right of the whole window, which
	# meant two collisions rather than none: its square lay over the
	# assistant panel and swallowed clicks meant for the buttons
	# underneath, and on a tall screen it sat on top of the key strip.
	# Anchoring it inside this column makes both impossible rather than
	# unlikely. A view cube now, with arrows to turn, slide and zoom the
	# view by clicking (ViewCube): navigating with a left button alone.
	_gizmo = ViewCube.new()
	_gizmo.camera = _camera
	_gizmo.fit = func() -> void:
		_camera.frame(_selection_bounds() if not _builder.selection.is_empty()
			else _built_bounds())
	var cube: Vector2 = ViewCube.size_for()
	_gizmo.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_gizmo.offset_left = -cube.x - 14.0
	_gizmo.offset_top = 14.0
	_gizmo.offset_right = -14.0
	_gizmo.offset_bottom = cube.y + 14.0
	spacer.add_child(_gizmo)

	# The hint is wide, and a container asks its children how narrow they
	# can get. Left to itself the strip set the middle column's minimum
	# width and squeezed the assistant off the right edge, so it lives in
	# a clipping wrapper that claims no width of its own.
	# Above the key strip, so the strip stays where it always is rather
	# than jumping down the screen when playback starts.
	_steps = StepsBar.new()
	# A phone's bar shows the step's parts as pictures (StepsBar._lay_strip).
	_steps.thumbnails = _thumbnails
	# The end of the timeline shows the model again as it was, which is
	# with whatever was hidden by hand still hidden.
	_steps.front_at = _front_at
	_steps.reveal.connect(_steps_revealed)
	_steps.reveal_upto.connect(_steps_revealed_upto)
	_steps.stepped.connect(_frame_step)
	_steps.closed.connect(_frame_whole_after_steps)
	_steps.export_wanted.connect(_booklet_wanted)
	_steps.edit_wanted.connect(func(op: String) -> void: _shell.edit_steps(op))
	_steps.look_wanted.connect(func(op: String) -> void: _shell.edit_look(op))
	# A part put down while the timeline shows the author's steps goes in
	# the step it is on.
	_builder.place_step = _place_step
	# The step an edit reaches no further than, for what an edit says.
	_builder.step_showing = func() -> int:
		var at: Instructions.Step = _steps.current_step()
		return at.number if at != null else -1
	middle.add_child(_steps)
	_keep_timeline_fold()
	# The line over a phone's model kept above the bar as it opens, grows
	# with a step's parts and goes: it was placed once, over the bar's five
	# when they came after it (ux15's docs picture, "opened Car" over Next).
	if _phone != null:
		_steps.item_rect_changed.connect(Callable(_phone, &"_lay_pill"))
		_steps.visibility_changed.connect(Callable(_phone, &"_lay_pill"))
	# The booklet's page laid out by hand, over the whole window, is made the
	# first time it is asked for (_make_page_editor).

	# Room for two lines. The strip wraps rather than truncating when the
	# window is narrow, and a clipped area would put the wrapped line
	# behind the viewport edge instead of showing it.
	# Tall enough for the rows it actually needs.
	#
	# It was a fixed 48 pixels with clipping on, and twenty bindings
	# wrap to three rows at this app's own default window size — so the
	# strip that exists precisely so the controls cannot go unsaid cut
	# its own last row off.
	var hint_area := Control.new()
	_hint_area = hint_area
	hint_area.custom_minimum_size = Vector2(0, 48)
	hint_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(hint_area)

	# Bottom right, above the hint strip: out of the way of the model,
	# and where every other 3D tool puts it.
	_marquee = Marquee.new()
	spacer.add_child(_marquee)

	_turning = PivotMark.new()
	_turning.camera = _camera
	# The main view's turn, drawn in it alone.
	_turning.layers = SplitView.MAIN_ONLY
	add_child(_turning)


	# The editing verbs, for a screen with no keyboard to press: a phone's
	# are its own row (PhoneShell).
	if TouchTools.wanted() and not _phone_wanted():
		_tools = TouchTools.new()
		_tools.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		_tools.anchor_top = 0.5
		_tools.anchor_bottom = 0.5
		_tools.offset_left = 12.0
		_tools.offset_top = -TouchTools.TARGET * 2.2
		_tools.offset_bottom = TouchTools.TARGET * 2.2
		spacer.add_child(_tools)
		_tools.chose.connect(_on_touch_tool)

	var hint := ControlsHint.new()
	_hint = hint
	hint.view = spacer
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -46.0
	hint.offset_bottom = 0.0
	hint.alignment = FlowContainer.ALIGNMENT_CENTER
	hint_area.add_child(hint)
	# The box grows to whatever the strip needs, however it wraps, and gives
	# it back as it unwraps. A flow knows its rows only once it has sorted at
	# its new width, after it is resized: heard on resized alone, the strip
	# kept the rows a narrow column had wrapped it to (a tool's panel opened
	# beside the bin, binstay) once the column was wide again, and the
	# model's room stayed 26 units short (flex_room at 1400 x 900).
	var fit_hint := func() -> void:
		if _phone != null:
			return
		# Every control on it learned: the strip, and the room it kept, go.
		if hint.is_empty():
			hint_area.custom_minimum_size = Vector2.ZERO
			return
		var wants: float = maxf(hint.get_combined_minimum_size().y, 46.0)
		hint_area.custom_minimum_size = Vector2(0, wants + 4.0)
		hint.offset_top = -wants
	hint.resized.connect(fit_hint)
	hint.minimum_size_changed.connect(fit_hint)
	# No pad at the column's foot: a 6-unit gap left from the first floating
	# HUD showed the model between the timeline's zone and the status bar
	# (uxaudit2, C3).

	# The model tree and the properties down the right, as Figma, Blender and
	# Onshape keep the inspector there and Studio what is selected: the bin
	# has the left to itself, and a part's every field is in sight to type a
	# number into (docs/APP_UX.md A10). Shell.build puts them in it.
	if _phone == null:
		_side = PanelStack.new()
		_props_dock = SideDock.new()
		_props_dock.title = "Properties"
		_props_dock.icon = "properties"
		_props_dock.holds = "the model tree and the properties"
		_props_dock.setup(_side, SideDock.Edge.RIGHT, SIDE_WIDE)
		layout.add_child(_props_dock)

	# The assistant's column: its panel is put in the seat when it is made
	# (_make_chat), at the end of this when the assistant is shown.
	_chat_seat = Control.new()
	_chat_dock = SideDock.new()
	_chat_dock.title = "Assistant"
	_chat_dock.icon = "assistant"
	_chat_dock.holds = "the assistant"
	_chat_dock.setup(_chat_seat, SideDock.Edge.RIGHT, SIDE_WIDE)
	layout.add_child(_chat_dock)
	# The room a phone's rail of tools takes down the right edge while it is
	# on its side (PhoneShell.rail_width, _phone_bars_room): none otherwise.
	_rail_room = Control.new()
	_rail_room.name = "PhoneRailRoom"
	_rail_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(_rail_room)
	# A tab beside the properties: its rail under theirs, one of the two
	# showing, so the assistant opens beside the parts bin rather than
	# folding it.
	if _props_dock != null:
		_chat_dock.share_edge(_props_dock)
	# Rail and column, or neither: Settings, Assistant (AI) (set_assistant).
	_chat_dock.visible = ShellPrefs.assistant_shown()
	# Opened, it has its panel.
	_chat_dock.opening.connect(func() -> void:
		if _chat_made == null:
			_make_chat())
	# Comments pinned to parts: drawn over the model, undone as one step.
	_builder.pins_hook = func(words: String) -> String:
		var had: String = _store.pins.words(_world, _store.lift())
		_store.pins.set_words(words)
		_store.touch()
		return had
	_pins_view = PinsView.new()
	_pins_view.store = _store
	_pins_view.world = _world
	_pins_view.camera = _camera
	_pins_view.make_together = func() -> Node: return _together
	_pins_view.list_wanted.connect(open_pins)
	_over_model.add_child(_pins_view)
	# The toolbar's quiet line about this tab and Claude (ClaudeTabView.badge),
	# twice a minute for its "2 min ago"; and as the chats in it change, once
	# the connector is made (_make_chat).
	var badge_clock := Timer.new()
	badge_clock.wait_time = 30.0
	badge_clock.autostart = true
	badge_clock.timeout.connect(_show_badge)
	add_child(badge_clock)
	# On again with the same address if it was on last time, so the
	# connector added to Claude keeps working from one visit to the next —
	# once somebody is signed in, because a connector belongs to an
	# account. Signing out switches it off.
	_account.changed.connect(_on_account_changed)
	_on_account_changed()
	# Saved, opened or begun again, it is not named for that work any more.
	_store.saved.connect(func(_name: String) -> void: _named_for_work = "")
	_store.loaded.connect(func(_name: String, _bricks: int) -> void: _named_for_work = "")
	_store.begun.connect(func(_name: String) -> void: _named_for_work = "")
	# The comments on parts of a model with a link, for its builder.
	_store.loaded.connect(func(_name: String, _bricks: int) -> void: _look_for_pins())
	_store.begun.connect(func(_name: String) -> void: _look_for_pins())
	# A timeline put away for Simple opens again on its step for that model
	# only, not for one opened or begun in Simple (use_controls).
	_store.loaded.connect(func(_name: String, _bricks: int) -> void: _simple_left.erase("steps"))
	_store.begun.connect(func(_name: String) -> void: _simple_left.erase("steps"))
	# A set's version opened in Simple shows its steps once its credit is
	# known (after the parts, ModelBar.opened; with the file's own, as it is
	# read; a start-up copy's, as _credit_copy sets it); another model, or a
	# new one, puts them away there (_steps_in_simple). A start-up copy
	# opened with no ModelBar.opened, and its bar could stay down (w4rev F6).
	_bar.opened.connect(func(_bricks: int) -> void: _steps_in_simple.call_deferred())
	_store.begun.connect(func(_name: String) -> void: _steps_in_simple.call_deferred())
	_store.loaded.connect(func(_name: String, _bricks: int) -> void: _steps_in_simple.call_deferred())
	# The model before's bar goes with it, whatever replaces it (_steps_gone).
	_world.cleared.connect(_steps_gone)
	# And again while the studio is open, for a pin written meanwhile.
	var pins_clock := Timer.new()
	pins_clock.name = "PinsAgain"
	pins_clock.wait_time = PINS_EVERY
	pins_clock.timeout.connect(_pins_again)
	add_child(pins_clock)
	pins_clock.start()
	_builder.placed.connect(func(id: int, part: String) -> void:
		_last_put = id
		_sample_untouched = false
		# Seated, for the hand to hear and feel (FeelEvents, FeelAudio), and
		# its picture settling onto its studs in the same frame (_settle_on_seat).
		var seated: BrickWorld.Brick = _builder.world.get_brick(id)
		FeelEvents.fire(FeelEvents.SEAT, {"brick": id, "part": part,
			"colour": seated.color_code if seated != null else -1})
		# A part the model holds below the ground goes through the floor,
		# and the model stays where it stands: said, as the reason it looks
		# sunk into the baseplate. In plates and bricks, never LDU: "110 LDU
		# below the floor" meant nothing to a first-timer (appwalk3 F3).
		if _builder.below >= 1.0:
			_bar.say(below_words(_builder.below)))
	_builder.removed.connect(func(_id: int) -> void:
		_sample_untouched = false)

	# Across the window rather than inside a column: a parts list is
	# consulted and dismissed, and at four hundred pieces it wants the
	# room. Added to the HUD directly so no dock resizes around it.
	# Inset from the edges rather than a fixed 860 by 600.
	#
	# A fixed size centred on the screen is off the screen as soon as
	# the screen is smaller than the size: on a phone held sideways the
	# list overflowed top and bottom, taking its header with it — and
	# the header holds the only Done button, so the way out was a key
	# nobody has. It is now as big as there is room for, up to the size
	# it used to be.
	# Made the first time it is asked for (_make_inventory).
	_bar.parts_wanted.connect(_toggle_parts)
	# The booklet is File, Export, Instructions and the toolbar's Instructions
	# button (Shell._instructions, which calls _booklet_wanted).

	# Over the model rather than beside it, like the parts list: making
	# a figure wants the room, and is done before going back to build.
	# Over the model rather than beside it, like the parts list: making
	# a figure wants the room, and is done before going back to build.
	_bar.minifig_wanted.connect(_open_figures)

	_bar.controls_wanted.connect(func() -> void: _controls.open())
	# The keys with the account (KeymapSync): set here, sent there; signed
	# in somewhere new, the account's are taken if they are the newer.
	_keymap_sync = KeymapSync.new()
	_keymap_sync.account = _account
	add_child(_keymap_sync)
	_keymap_sync.taken.connect(_keys_changed)
	_account.changed.connect(_keymap_sync.account_changed)
	_keymap_sync.account_changed()
	# A theme chosen here kept on the account as the site keeps its own.
	ThemeChoice.kept().keep = _keep_theme

	_picker = PickImage.new()
	add_child(_picker)

	# Straight from the button press into the file dialog, with nothing
	# awaited between. A browser only opens a file picker while it is
	# still handling a real click, so anything deferred here would be
	# silently ignored on the web and work perfectly on the desktop.
	# One picker, two things that want a picture, so which one asked has
	# to be remembered — the file dialog answers long after the click
	# that opened it.
	_bar.mosaic_wanted.connect(func() -> void:
		_picking_reference = false
		_picker.ask())
	_picker.failed.connect(func(why: String) -> void: _bar.say(why))
	_picker.picked.connect(func(image: Image) -> void:
		if _picking_reference:
			if _assistant.remember_reference(image):
				_chat.references_are(_assistant.references.size())
				_bar.say("Kept — the proportions will be measured off it")
			else:
				_bar.say("Could not read that picture")
			return
		_mosaic_source = image
		# make_art's picture: the assistant is given it as it is made.
		if _assistant_made != null:
			_assistant_made.art_source = image
		_mosaic.show_for(image))

	# A 3D model laid in bricks, as a sub-assembly beside what is built.
	# Straight from the press into the file chooser, as the mosaic's.
	_bar.brickify_wanted.connect(func() -> void: _brickify.ask())

	_bin.make_wanted.connect(func() -> void:
		_elements.color_code = _builder.held_color
		_elements.open(_builder.held_part))

	# Prints and stickers for any part of the model (src/prints).
	_bin.print_wanted.connect(func() -> void: (await _studio_ready()).print_part(_builder.held_part))
	_bin.stickers_wanted.connect(func() -> void: (await _studio_ready()).open_sheet())

	# Panels sized to the window, and folded away when there is no room
	# for them beside the model. On a phone a panel that takes its
	# design width would leave about fifty pixels of viewport, so it
	# becomes a drawer: most of the screen while you are using it, gone
	# the moment you are not.
	get_tree().root.size_changed.connect(_match_screen_density)
	get_tree().root.size_changed.connect(_fit_panels)
	for dock: SideDock in _docks():
		dock.opening.connect(_column_opening.bind(dock))
		dock.toggled.connect(func(_open: bool) -> void: _column_toggled())
	_fit_panels()

	_bin.populate()
	_builder.held_color = _bin.selected_color()

	# Anything that changes the model marks it for saving. Placing and
	# removing are somebody's own doing, so they also settle the
	# question of whether the model on screen is the one to keep.
	# Once a frame, not once a part (_edited_soon).
	_builder.placed.connect(func(_id: int, _part: String) -> void: _edited_soon())
	_builder.removed.connect(func(_id: int) -> void: _edited_soon())
	# What was in hand back where it stood, let go of by something else (a
	# session's edit to one of its parts, another lift, an Open): drawn again
	# there, the ghost gone.
	_builder.hand_put_back.connect(func(_count: int) -> void:
		_edited_soon()
		_refresh_preview.call_deferred())
	# A place refused, whoever asked it (a drop, a move let go, a copy or a
	# paste tapped down, a key, a session's open_model): one outcome, the
	# Builder's (refuse), said where the person is looking: on Simple's line
	# in its own words, or on the status line.
	_builder.place_refused.connect(func(outcome: Dictionary) -> void:
		if _layer == &"simple" and _simple != null:
			_simple.call("refused", outcome)
		else:
			var said: PackedStringArray = []
			for piece: String in Builder.refusal_pieces(str(outcome["why"]), str(outcome["held"])):
				said.append(tr(piece))
			_bar.say(" — ".join(said)))
	# Building heard and felt (Settings, Sound and touch): a snap as a part
	# seats, a lift, a refusal, a turn's notches, undo, a save; on a phone a
	# buzz. It answers FeelEvents, said where each happens.
	_feel_audio = FeelAudio.new()
	_feel_audio.name = "FeelAudio"
	_feel_audio.library = _library
	add_child(_feel_audio)
	# The settle (BuildFeel) hears the same seat the snap does.
	FeelEvents.hub().fired.connect(_settle_on_seat)
	# Watch it go up, in the order it would be built, rather than find
	# it already there.
	_playback = BuildPlayback.new()
	_playback.world = _world
	_playback.library = _library
	add_child(_playback)
	_watch_own_frames()
	_world.rebuilds_in_slices = true

	# What the camera turns around. Without this it orbits the middle of
	# whatever was last framed, so grabbing a chimney and dragging swings
	# the chimney out of shot.
	_camera.pick = func(at: Vector2) -> Variant:
		var from: Vector3 = _camera.ray_origin(at)
		var towards: Vector3 = _camera.ray_normal(at)
		var hit: BrickLattice.Hit = _builder.lattice.raycast(from, towards)
		if hit.is_valid():
			return from + towards * hit.distance
		# Nothing under the pointer, but there is still a baseplate to
		# turn around: where the ray meets the ground reads as the place
		# you pointed at far better than the middle of the model does.
		var ground := Plane(Vector3.UP, 0.0)
		var landing: Variant = ground.intersects_ray(from, towards)
		return landing if landing != null else null
	# And what it keeps its eye over: the ground the model stands on, at
	# y = 0 whatever the floor is (FloorLayer), so no turn, pinch or Fit
	# leaves the view under it (CadCamera.floor_at); and what it keeps on
	# the screen, so no slide or turn loses the model (CadCamera.bounds).
	_camera.floor_at = 0.0
	_camera.bounds = _camera_box

	_outline = SelectionOutline.new()
	_outline.world = _world
	_outline.library = _library
	add_child(_outline)
	_hover_outline = SelectionOutline.new()
	_hover_outline.world = _world
	_hover_outline.library = _library
	_hover_outline.colour = SelectionOutline.HOVER
	_hover_outline.width = SelectionOutline.HOVER_WIDTH
	_hover_outline.paced = true
	add_child(_hover_outline)

	_verbs = EditVerbs.new()
	_verbs.builder = _builder
	# A refused place lets go of a carry as Escape does (Builder.empty_hand).
	_builder.puts_away = _verbs.put_away_unsaid
	_verbs.world = _world
	_verbs.library = _library
	_verbs.say = _bar.say
	_verbs.edited = _on_model_edited
	_verbs.aim_again = _hover_again
	_verbs.reopen = _bar.reopen
	_verbs.reopen_words = _store.reopen_words
	_verbs.open_colours = _paint_picker
	_verbs.scenery = _store.scenery
	_verbs.camera = _camera
	# Select all asked again at a step: the timeline to its end, every step.
	_verbs.every_step = _steps.to_end
	# A copy is the account's that made it (EditVerbs.account_changed).
	_verbs.account = func() -> String: return _account.user_id if _account != null else ""
	add_child(_verbs)
	# A double-click in the bin replaces the selection, or puts a fit on it.
	_bin.verbs = _verbs
	# A set's booklet, where this build has no copy of LDraw's model of it.
	_bin.models = _model_library
	# A part in hand (Q, the bin, the eyedropper) brings the parts bin out
	# if it was folded: a laptop's window starts with the assistant
	# showing, and the part in hand and its colours are in the bin.
	_verbs.mode_changed.connect(func(mode: String) -> void:
		# A part in hand: the palette's colour is for it now, not the
		# selection's.
		_tell_bin_selection()
		if mode == "place":
			_bring_out_bin())
	# The menus, the toolbar, the properties and the status bar:
	# src/ui/shell.gd. The parts count is the status bar's.
	_shell = Shell.new()
	_shell.app = self
	_shell.assistant_shown = ShellPrefs.assistant_shown()
	add_child(_shell)
	_shell.build(column, _side if _side != null else _stack, _notices.get_child(0) as Control,
		_over_model)
	# The radial menu made once the start has settled, not in its frames: its
	# first right button then finds it ready (_radial_press makes it if not).
	get_tree().create_timer(2.0).timeout.connect(_make_radial_soon)
	# A bin built from a set follows the person's marks as they change
	# (lbfix): what is marked missing is out of it at once.
	if _shell.collection_store != null:
		_shell.collection_store.changed.connect(_bin.follow_marks)
		# And From my bricks is what they own (OwnCounts), saying the last of
		# a part as it goes down.
		_bin.owned = func() -> Dictionary: return _shell.collection_store.on_hand
	_bin.said.connect(func(line: String) -> void: _bar.say(line))
	# Who designs, named in the commands that ask it (Settings, AI).
	_shell.name_designer(ProviderSettings.designer_name())
	if _side != null:
		_side.keep_whole(_shell.inspector)
		# The model tree out of its fold once, the first time this device has
		# the right column: folded, it was room given to the parts bin they
		# shared, and the column would be an empty Properties with nothing
		# selected. Its height is kept as it was dragged.
		if not bool(ShellPrefs.value("right_column")):
			ShellPrefs.put("right_column", true)
			_shell.outliner.set_open(true)
		# The studio's frame (studio2): the left panel, the inspector down the
		# right with what is selected and what can be done to it. The compact
		# properties under the bin, made for columns that took turns, would
		# say it twice.
		_frame = StudioFrameScript.new()
		_frame.app = self
		_frame.shell = _shell
		add_child(_frame)
		_frame.mount(column)
		# A sub-assembly being edited: its path at the head of the model's
		# column, each level a way back, and Done (AssemblyBanner). Under the
		# frame the notices' strip stays down, its notes the bell's, so inside
		# a sub-model only the status line's 12 px said so (uxaudit6 item 5).
		# Above the model's room, in its column: the room's top is the
		# column's (_model_rect), so the view does not slide as it shows.
		if _phone == null and _shell.banner != null:
			var head: Control = _notices.get_parent_control()
			_shell.banner.reparent(head, false)
			head.move_child(_shell.banner, _notices.get_index() + 1)
			_shell.banner.as_bar()
		# In Simple too (simpleshell): the top bar is the same, and what a
		# command does there is Simple's own (SimpleLayer.run_command).
		_bar.framed = true
		_bar.command_wanted.connect(func(command: String) -> void:
			if _layer == &"simple" and _simple != null and bool(_simple.call("run_command", command)):
				return
			_shell.run(command))
		_bar.tell_tips(_frame.commands.tip)
		_bar.can_command = _shell.can
		_bar.show_unsaved()
		# The left panel and the inspector are fixed zones (studio2): no strip
		# at their edges, no slide; each sized by a drag of its inner edge
		# within the layout's bounds, the width kept.
		for pair: Array in [[_bin_dock, "parts_width", LEFT_LEAST], [_props_dock, "properties_width",
				RIGHT_LEAST]]:
			var dock: SideDock = pair[0]
			var key: String = pair[1]
			dock.fix_in_place()
			dock.least_width = float(pair[2])
			dock.most_width = SIDE_MOST
			dock.make_resizable()
			dock.sized_by_hand.connect(func(width: float) -> void: ShellPrefs.put(key, width))
		_chat_dock.fix_in_place()
		# A touch screen's tools down the model's left are the tool bar's now.
		if _tools != null:
			_tools.visible = false
		# The left panel in the left column's slot, the parts browser (partsdock)
		# its Parts page, the model tree its Model page; the bin's column stays
		# made under it, out of sight.
		var browser: Control = parts_dock()
		var left: Control = _frame.left
		_parts_slot.add_child(left)
		left.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		left.call("lend", "Parts", browser)
		browser.theme_type_variation = &"FramePage"
		var browser_head: Control = browser.find_child("Head", true, false) as Control
		if browser_head != null:
			browser_head.visible = false
		_stack.visible = false
		browser.connect("colours_wanted", _colours_for_parts)
		_side.sections().erase(_shell.outliner)
		left.call("lend", "Model", _shell.outliner)
		_shell.outliner.section_head.visible = false
		_shell.outliner.set_open(true)
		# The columns arranged again by the frame's shares: they were first
		# arranged before it was made, by the old ones, and at 1280 that left
		# them taking turns until the window was resized.
		_columns = ""
		_fit_panels()
	if _phone != null:
		_phone.shell = _shell
		_dress_for_phone()
		# No bar floats beside the selection on a phone either (studio2,
		# docs/STUDIO_LAYOUT.md): Duplicate, Hinge, Properties and the rest are
		# the part's own sheet, a finger held on it, and More.
	# Simple's controls from the start, where the device was left in it or
	# the address asks (use_controls).
	if _viewing.is_empty() and _controls_wanted() == &"simple":
		call_deferred("use_controls", &"simple")
	# The keys sheet lists the keys the menus show, and the strip reads the
	# keymap, which knows the menus' keys now.
	if _hint != null:
		_hint.rebuild()
	# View, Stress: weighed with the status bar's check, at once when it is
	# turned on, and the part under the pointer said.
	_shell.stress.hovered = func() -> int: return _hovered
	_shell.stress.panel.show_part = _show_weak
	# Its Strengthen: the fewest parts that make a weak joint hold, found and
	# put down as one step, from the person's own parts when asked.
	# Made the first time a fix is looked for, as Later's classes are.
	_shell.stress.panel.make_fixer = func() -> RefCounted:
		var fixer: RefCounted = Later.make(&"Strengthen") as RefCounted
		fixer.world = _world
		fixer.library = _library
		fixer.builder = _builder
		return fixer
	_shell.stress.panel.edited = _on_model_edited
	_shell.stress.panel.owned = func() -> Dictionary:
		return _shell.collection_store.on_hand if _shell.collection_store != null else {}
	_shell.stress.wanted.connect(func() -> void:
		_stability_revision = -1
		_stability_at = 0)
	# The colours at the foot of the column, under the model tree and the
	# properties: what those do moves the parts grid's foot, never them.
	# Folded to their header at the foot, or dragged up over the bin
	# (PanelStack): their height kept under "colour_height", never the
	# tree's and the properties' split.
	# Under the studio's frame, down the right under the properties: the
	# selection's colour with the rest of what is selected, and the parts
	# column the parts alone (studioshell).
	var colours_column: PanelStack = _side if _frame != null else _stack
	colours_column.never_fills(_bin.colours)
	colours_column.add_section(_bin.colours, "colour_height")
	_bin.column = colours_column
	if _frame != null:
		_mount_selection_card()
		# The tools' column lent to the right column now, while it is empty:
		# lent at a tool's first open, it took Stress's, the Wall tool's and
		# the hose tool's panels out of the tree and back with it, 40 ms of
		# the press that opened Simulate (simopen's 50 ms limit; reds21).
		_seat_tools()
		_make_fold_rails()
		# Tab along the frame in its drawn order, the arrows along its bars
		# (toolcolumn, 12-07: no tool could be reached by keys).
		_shell.focus_guard.zones = _keyboard_zones
		_shell.focus_guard.bars = func() -> Array: return [_shell.bar, _frame.tool_bar]
		# F6 from region to region, and the model's room one of Tab's stops,
		# ringed while it has the keys by Tab or F6 (uxaudit6 #4).
		_shell.focus_guard.regions = _keyboard_regions
		_shell.focus_guard.model_rect = _model_rect
		_over_model.set_meta(FocusGuard.MODEL_STOP, true)
	_counts = _shell.status.counts

	# The ruler, made as it is first taken out.
	_verbs.make_measure = _make_measure
	_verbs.aimed_by_keys = func() -> bool: return _aim_by_keys

	# Make, Cable, hose or chain…: src/ui/flex_tool.gd, its panel in the
	# column beside the model's, as Simulate's is.
	_flex = FlexTool.new()
	_flex.world = _world
	_flex.builder = _builder
	_flex.library = _library
	_flex.assemblies = _shell.assemblies
	_flex.camera = _camera
	_flex.say = _bar.say
	add_child(_flex)
	_tool_panels.add_child(_flex.panel)
	_give_fold(_flex.panel)
	_flex.panel.visibility_changed.connect(_tool_column_shown)
	_flex.changed.connect(_on_model_edited)
	# The Wall and Roof tools (wallroof): on while their mode is.
	_house = HouseTool.new()
	_house.world = _world
	_house.builder = _builder
	_house.library = _library
	_house.camera = _camera
	_house.verbs = _verbs
	_house.say = _bar.say
	add_child(_house)
	_tool_panels.add_child(_house.panel)
	_give_fold(_house.panel)
	# A few choices and a line: under the model on a phone, a sheet only as
	# tall as that (_size_tool_sheet).
	_house.panel.set_meta(SHEET_FITS, true)
	_house.panel.visibility_changed.connect(_tool_column_shown)
	_house.changed.connect(_on_model_edited)
	_verbs.mode_changed.connect(_house.set_tool)
	_make_grab_drag()

	# Asked (a BwDialog) when a model opened with parts a fraction of a stud
	# off their studs: src/ui/seat_offer.gd.
	_seat_offer = SeatOffer.new()
	_seat_offer.builder = _builder
	_seat_offer.world = _world
	_seat_offer.scenery = _store.scenery
	_seat_offer.say = _bar.say
	_seat_offer.edited = _on_model_edited
	_notices.get_child(0).add_child(_seat_offer)
	_bar.opened.connect(func(_bricks: int) -> void: _seat_offer.check())
	_offer_assistant(_notices.get_child(0))
	# A copy just made by Open in Brickworks: three first things to do with
	# it, once (src/ui/first_acts.gd, _maybe_copy). Gone at the first edit
	# (_on_model_edited) and when another model is opened or begun.
	_first_acts = FirstActs.new()
	_first_acts.acts = {"recolour": _first_recolour, "add": _first_add, "build": _first_build_it,
		"back": _send_it_back, "watch": _watch_sent_link, "enter": _enter_week}
	_first_acts.sends_back.connect(_share_steps_down)
	if _frame != null and _phone == null:
		# At a desk, a bar of the frame at the head of the model's column,
		# under a sub-assembly's path, as that path is: the strip it was a
		# line of stays down under the frame, its notes the bell's, so a
		# stranger saw nothing to do with their copy (firstacts, 12-10).
		var head: Control = _notices.get_parent_control()
		head.add_child(_first_acts)
		var after: Control = _shell.banner if _shell.banner != null \
			and _shell.banner.get_parent() == head else _notices
		head.move_child(_first_acts, after.get_index() + 1)
		_first_acts.as_bar()
	else:
		_notices.get_child(0).add_child(_first_acts)
	_bar.opened.connect(func(_bricks: int) -> void:
		if _store.title != _copy_made:
			_first_acts.dismiss())
	_bar.started_new.connect(_first_acts.dismiss)
	_bar.cleared.connect(_first_acts.dismiss)
	# Fix it's line goes when another model is opened or begun (made the
	# first time a fix is offered: _fix_offer_now).
	for gone: Signal in [_bar.started_new, _bar.cleared]:
		gone.connect(func() -> void:
			if _fix_offer != null:
				_fix_offer.call("dismiss"))
	_bar.opened.connect(func(_bricks: int) -> void:
		if _fix_offer != null:
			_fix_offer.call("dismiss"))
	_bar.started_new.connect(_seat_offer.dismiss)
	_bar.cleared.connect(_seat_offer.dismiss)
	# Another tab (or window) saved the model this one has open: asked,
	# never saved over in silence (ModelStore.saved_elsewhere).
	_reload_offer = ReloadOffer.new()
	_reload_offer.store = _store
	_reload_offer.say = _bar.say
	_reload_offer.reopen = func(path: String) -> void:
		var placed: int = await _bar.open_with_progress(path)
		if placed >= 0:
			_bar.opened.emit(placed)
	_notices.get_child(0).add_child(_reload_offer)
	_bar.opened.connect(func(_bricks: int) -> void: _reload_offer.dismiss())
	_bar.started_new.connect(_reload_offer.dismiss)
	_bar.cleared.connect(_reload_offer.dismiss)
	# And at any Save: the model is then the file it wrote, and Keep mine acts
	# only on the file the offer was raised for (rfrev3 L2).
	_store.saved.connect(func(_name: String) -> void: _reload_offer.dismiss())
	_store.saved.connect(_offer_share)
	# A link's copy saved after its change, by the studio's keeping at a
	# pause or by a Save: told to the page (loop2).
	_store.saved.connect(func(_name: String) -> void:
		if _copy_changed and _on_copy():
			Account.tell_act(COPY_KEPT)
			_offer_send_back())
	# A person's unnamed build kept by a name at its first pause, and kept
	# since at each pause after a change (KeepByName): the first save's
	# offer above then comes without a Save nobody presses.
	_keep_by_name = Later.make(&"KeepByName") as Node
	_keep_by_name.set("app", self)
	add_child(_keep_by_name)
	# And a guest's one ask to keep that build with an account, on the status
	# line once it is real work (KeepAsk, guestask): KeepByName asks it at a
	# pause it keeps the build again.
	_keep_ask = Later.make(&"KeepAsk") as Node
	_keep_ask.set("app", self)
	add_child(_keep_ask)
	_store.saved_by_another.connect(_reload_offer.offer)
	# The working model could not be opened at start-up and was kept, not
	# written over: said, with where it is (ModelStore.restore).
	_restore_notice = RestoreNotice.new()
	_notices.get_child(0).add_child(_restore_notice)
	_store.not_restored.connect(_restore_notice.tell)
	# Report this on it while the beta is open, should the account be known
	# already (bugreport).
	_offer_reports()
	# The challenge open now, in one line over the model: made once the first
	# screen is up, so none of its code is in the first compile (Later), and
	# asked of the server then.
	get_tree().create_timer(CHALLENGE_LINE_AFTER).timeout.connect(_make_challenge_line_soon)
	# Someone else's file an edit has written whole: how many of its own
	# lines that leaves out, said once as it is edited (ModelStore).
	_store.lines_left_out.connect(_bar.say)
	# Graphics that cannot run the full mode started the simpler one by
	# themselves: said once, above the model (GraphicsMode).
	var graphics: String = GraphicsMode.to_say()
	if not graphics.is_empty():
		_graphics_notice = RestoreNotice.new()
		_graphics_notice.key = "graphics_got_it"
		_graphics_notice.title = "Graphics"
		_notices.get_child(0).add_child(_graphics_notice)
		_graphics_notice.tell(graphics)
		print(graphics)
	# A newer build is live: asked (a BwDialog), with Reload, which keeps the
	# model on the baseplate first (_watch_other_tabs asks).
	_update_offer = UpdateOffer.new()
	_update_offer.store = _store
	_update_offer.documents = _docs
	_notices.get_child(0).add_child(_update_offer)
	# The desktop app's own: a newer version out, said the same way, with
	# Update and restart (src/net/updater.gd).
	if not OS.has_feature("web"):
		_updater = Later.make(&"Updater")
		_updater.name = "Updater"
		_updater.store = _store
		_updater.documents = _docs
		_updater.say = _bar.say
		add_child(_updater)
		_update_notice = Later.make(&"UpdateNotice")
		_update_notice.updater = _updater
		_notices.get_child(0).add_child(_update_notice)
		_update_dialog = Later.make(&"UpdateDialog")
		_update_dialog.updater = _updater
		add_child(_update_dialog)

	# Make, Reference picture…: a picture to build over, kept in the model's
	# file and never in a picture of it (src/ui/reference_image.gd).
	_reference = ReferenceImage.new()
	_reference.name = "ReferenceImage"
	_reference.store = _store
	_reference.camera = _camera
	_reference.builder = _builder
	_reference.verbs = _verbs
	_reference.bounds = _built_bounds
	_reference.over_panel = _over_panel_at
	_reference.say = _bar.say
	add_child(_reference)
	# Each change to it one step of Undo.
	_builder.reference_hook = _reference.put


	# This browser may clear the models, which are only in it: said once,
	# above the model, with the ways to keep a copy (_watch_other_tabs asks).
	_storage_offer = StorageOffer.new()
	# Named, as its line in the bell's list is by it (_notes_to_bell): at a
	# desk keep_flow presses that line's Download my models.
	_storage_offer.name = "storage_offer"
	_storage_offer.download_all = func() -> void: await _exports.all_models()
	_storage_offer.download_io = func() -> void: await _exports.studio_io()
	_notices.get_child(0).add_child(_storage_offer)

	# Signed in on the web, each save is kept with the account too, and the
	# account's models come to every browser it signs in to
	# (src/account/cloud_models.gd).
	_cloud = CloudModels.new()
	_cloud.account = _account
	_cloud.store = _store
	_cloud.keeps = _account.keeps
	_cloud.said.connect(_bar.say)
	# A save made from an older version than the account's is kept beside it
	# under a name of its own, or a saved model was renamed, here or
	# elsewhere: the model on the baseplate takes that name when it is that
	# one.
	_cloud.kept_as.connect(_called_now)
	_store.renamed_save.connect(_renamed_now)
	_store.removed_save.connect(_deleted_now)
	_cloud.deleted_elsewhere.connect(func(name: String) -> void:
		if _store.title == name and not _store.example:
			_bar.say("“%s” was deleted elsewhere. Save keeps the one here." % name))
	add_child(_cloud)
	# File, Open, Rename or delete saved models… (src/ui/saved_models_dialog.gd),
	# and the offer of it when the account is full (src/ui/account_full_offer.gd).
	_bar.saved_models_wanted.connect(func() -> void: _saved_models.open())
	_bar.open_dialog = _open_models
	_full_offer = AccountFullOffer.new()
	# Named for its line in the bell's list, as the storage warning is.
	_full_offer.name = "full_offer"
	_full_offer.make_room = func() -> void: _saved_models.open(true)
	_notices.get_child(0).add_child(_full_offer)
	_cloud.short_of_room.connect(_full_offer.tell)
	# A saved model the address asked for that was not here yet: opened
	# first, before the model saved last could be (_open_theirs).
	_cloud.looked.connect(_open_saved_coming)
	_account.changed.connect(_saved_coming_unbrought.bind(false))
	_cloud.looked.connect(_open_theirs)
	_cloud.looked.connect(_maybe_start)
	# The account's list is enough to know it keeps a model: the first screen
	# goes up then, and its Continue is filled once they are all here.
	_cloud.list_answered.connect(func() -> void:
		_maybe_start()
		if _studio_start != null and _studio_start.visible:
			_studio_start.call("set_listed", _cloud.account_list))
	_cloud.looked.connect(func() -> void:
		if _studio_start != null and _studio_start.visible:
			_studio_start.set("left_as", _work_left())
			_studio_start.call("set_models", _store.list_saved()))

	# File, Render…: a photo-real picture or turntable, drawn off screen
	# in the window's own light (src/ui/render_dialog.gd, src/render/studio_render.gd).
	# File, Render… (_make_render); Build, Motions… (_make_pose); Tools,
	# Colour the hidden parts… (_make_hidden_colours); Tools, Simulate
	# mechanism… (_make_simulate): each made the first time it is asked for.
	# Each motion's joint written where it stands (Motions.Joint.at).
	_store.motion_rebase = func(joint: Motions.Joint) -> void: _motions.rebase(joint)
	# Render's renderer was made ready the first time the window was left
	# alone (RenderDialog._warm_when_idle): its dialog is made then.
	get_tree().root.window_input.connect(func(_event: InputEvent) -> void:
		_touched_ms = Time.get_ticks_msec())
	# View, Stress's legend under them: at the model's right edge under the
	# view cube it covered the parts there, and a click on one landed on it.
	_tool_panels.add_child(_shell.stress.panel)
	_give_fold(_shell.stress.panel)
	_shell.stress.panel.visibility_changed.connect(_tool_column_shown)
	# The Booklet's panel (stepsbar): how each step prints, beside the model
	# with the timeline, a tool's panel like Stress's; a phone keeps them in
	# its bar's More.
	if _steps.booklet_panel != null:
		_tool_panels.add_child(_steps.booklet_panel)
		_give_fold(_steps.booklet_panel)
		_steps.booklet_panel.visibility_changed.connect(_tool_column_shown)
		_steps.booklet_toggled.connect(func(_open: bool) -> void:
			var bar: Node = _frame.get("tool_bar") if _frame != null else null
			if bar != null:
				bar.call("show_state"))
		_steps.booklet_toggled.connect(_show_booklet_page)
		_steps.booklet_toggled.connect(_booklet_workspace)
		_steps.booklet_file_wanted.connect(booklet_to)
	_builder.selection_changed.connect(func(count: int) -> void:
		_outline.show_selection(_builder.selection)
		_tell_bin_selection()
		_look_under_again()
		var whole: String = _verbs.assemblies.selected_assembly() \
			if count > 1 and _phone == null and _verbs != null and _verbs.assemblies != null else ""
		# Kept for a step's saying it again (_steps_revealed_upto): a step
		# changes a sub-assembly's parts on show, never which it is.
		_said_whole = whole
		_say_selected(count, whole))
	# The world is redrawn whenever anything in it changes, which
	# includes a selected brick being removed by undo or replaced by the
	# assistant. Without redrawing the outline then, it is a box round
	# nothing.
	_world.rebuilt.connect(func(_bricks: int, _batches: int, _tris: int) -> void:
		# Painted, or taken off by undo: what the palette's note says too.
		_tell_bin_selection()
		if not _builder.selection.is_empty():
			_outline.show_selection(_builder.selection)
		_look_under_again())
	# Who is signed in, and the way out: from Account on the bar.
	_account_panel = AccountPanel.new()
	_account_panel.setup(_account)
	_account_panel.show_claude(ShellPrefs.assistant_shown())
	if _connector_made != null:
		_account_panel.use_connector(_connector_made)
	# A menu on the face (BwPopover), or More's sheet on a phone (BwPanel),
	# closed by its × and Escape; its rows run the app's own commands.
	BwPanel.hold(self, "Your account", _account_panel, AccountPanel.WIDE)
	_account_panel.anchor = _bar.account_button()
	_account_panel.command_wanted.connect(func(command: String) -> void:
		if _layer == &"simple" and _simple != null and bool(_simple.call("run_command", command)):
			return
		_shell.run(command))
	# Signed out, Account is the door itself (Account.ask): what an account
	# gives, then the form; signed in, its menu.
	_bar.account_wanted.connect(func() -> void:
		if _account.signed_in() or _account.state == Account.State.NOT_NEEDED or _gate == null:
			_account_panel.open()
		else:
			_account.ask_for("account"))
	_account_panel.feed_counted.connect(_bar.show_feed_count)
	# Account wears the face of whoever is signed in, as the deployment says.
	_account_panel.person_told.connect(_bar.show_person)
	_bar.show_person(_account_panel.person)
	_account_panel.sign_out_wanted.connect(func() -> void:
		if _connector_made != null:
			_connector_made.stop()
		_account.sign_out())

	# Share this model: File › Share… and the toolbar's Share
	# (_make_share_panel).

	# The door to an account (Account.ask, the one way any act asks for it:
	# trystudio), over everything else when it is up, so it is added last.
	# The studio is anybody's: it is up only for an act that needs an
	# account, and for the steps of a sign-in just made (the age question,
	# the beta's welcome). Not over a shared model's viewer, whose visitor
	# signs in with an account of the viewer's own (_ask_make_sign_in).
	if _gate_wanted() and _viewing.is_empty():
		_gate = SignInGate.new()
		_gate.steps_owed = true
		_gate.setup(_account)
		_over_dialogs(_gate)
		_account.ask_wanted.connect(func(purpose: String, gives: String) -> void:
			# Over every panel made since, one surface at a time.
			_gate.move_to_front()
			_gate.ask(purpose, gives))
		_gate.let_in.connect(_account.answer.bind(true))
		_gate.dismissed.connect(_account.answer.bind(false))
		# Signed in by its code, and the screen gone: the first screen, if due.
		_gate.visibility_changed.connect(func() -> void:
			if not _gate.visible:
				_maybe_start())
		if _phone != null:
			_phone.call("show_sign_in", _guest())

	# Last, so the buttons above are all there for it to give a
	# pointing hand to; any made later are caught as they arrive.
	_cursors = Cursors.new()
	add_child(_cursors)
	_cursors.looked_again.connect(_hover_again)
	# A wheel, a swipe or a button over a panel is the panel's. See
	# CadCamera._begins_over_interface.
	_camera.over_interface = _over_interface
	_camera.wheel_kept = _wheel_kept
	_built = true
	# Shown, the assistant's panel comes as the window's first frame is drawn:
	# its code is the biggest the app has, and before that frame it held
	# the window back for everybody (Later). Claude's connector is made now,
	# without it, so it asks whether to listen, and the page runs its frames
	# out of view meanwhile (ClaudeConnector.resume), before that frame:
	# made at it, a new tab out of view as its window was built was heard
	# only some of the times (hidden_start_flow).
	# Headless no frame is ever drawn: the relay bench's tab never made its
	# connector, and never switched it on (shown_assistant_probe).
	if ShellPrefs.assistant_shown() and _viewing.is_empty():
		_make_connector()
		if DisplayServer.get_name() == "headless":
			_make_chat.call_deferred()
		else:
			RenderingServer.frame_post_draw.connect(func() -> void:
				if _chat_made == null:
					_make_chat(), CONNECT_ONE_SHOT)


## The assistant (src/ai/assistant.gd), made and wired the first time
## anything asks for [member _assistant] once the window is built: a
## design, the panel, a session's call, a probe.
func _make_assistant() -> void:
	_assistant_made = Later.make(&"Assistant")
	_assistant_made.library = _library
	_assistant_made.world = _world
	_assistant_made.builder = _builder
	# Every request goes straight to Anthropic on a key of the person's
	# own. One from the environment is a developer running with theirs;
	# one pasted into the panel is handled by the assistant itself, and
	# wins when there are both.
	var key: String = "" if OS.has_feature("web") else _anthropic_key()
	if not key.is_empty():
		_assistant_made.direct_key = key
	# The picture a mosaic was asked of, for make_art.
	if _mosaic_source != null:
		_assistant_made.art_source = _mosaic_source
	# What is owned, which a brief can ask it to prefer (Shell.collection_store).
	if _shell != null and _shell.collection_store != null:
		_assistant_made.owned = _shell.collection_store.on_hand
	add_child(_assistant_made)
	# Claude asking for more room than the selection waits on the person: the
	# panel the question is in comes into view.
	_assistant_made.room_asked.connect(func(_why: String, _where: String) -> void:
		if _chat_dock.visible:
			_chat_dock.set_open(true))
	_assistant_made.titled.connect(_on_titled)
	# A design over MCP, or the assistant's, going down on the example a
	# first visit opens on: a model of its own (walk256's M15). What that
	# did goes back to the call that asked, for it alone to give back.
	_assistant_made.room_maker = _room_for
	_assistant_made.room_giver = _give_room_back
	_assistant_made.model_named = func() -> String: return _store.title
	# What the design said it stands on, laid when it stands.
	_assistant_made.floor_chosen.connect(_on_floor_chosen)
	_assistant_made.finished.connect(func(ok: bool, _summary: String) -> void:
		# A name its run kept no step for stays as it is (named_in).
		_named_room = {}
		# Whoever's floor it was, whoever acts as the design ends: the
		# person's own design in the panel, a chat's at work beside it.
		if not _plate_after_design.is_empty() and ok:
			Builder.by(_plate_after_design["by"] as Builder.Intent, floor_part_of_model.bind(true))
		_plate_after_design = {}
		# Framed again as it ends: the loop's own passes lay parts of their
		# own after the design.
		if ok and not _out_of_view and _frame_for_design():
			_ground_for_the_model.call_deferred(true))
	_assistant_made.art_laid.connect(_art_laid)
	# Claude's change to a selection made in one copy of a sub-assembly is
	# followed by the others, as a change by hand is.
	_assistant_made.assemblies = _shell.assemblies
	# And a step it took the last part off goes with its booklet look, in the
	# same undo, as one by hand does (pullkept).
	_assistant_made.focus_edited.connect(func(_words: String, _before: Image,
			_after: Image) -> void: _store.looks_follow_edit())
	# And a request's run, kept as one step, as the one by hand does.
	_assistant_made.run_kept.connect(_store.looks_follow_edit)
	# With the name its design gave a bare model: undone, the name goes back
	# as well.
	_assistant_made.run_kept.connect(func() -> void: named_in(_builder.last_step()))
	# So a snapshot does not carry the baseplate off with it.
	_assistant_made.scenery = _store.scenery
	# And what the model stands on, read when asked: on a bare floor what only
	# the floor holds must balance, as BrickBench stands every build.
	_assistant_made.floor_kind = func() -> String:
		return _store.model_floor.kind if _store.model_floor != null else ""

	# What Claude lays makes the model one made with the assistant, said as
	# it is published (ModelStore.made_with, SharePanel): each part it lays
	# says so (Assistant.MAKER), and the model says it while one stands or a
	# step still holds one taken off.
	_assistant_made.built.connect(func(_n: int) -> void:
		# A design can be bigger than the ground it was given.
		#
		# The baseplate is laid when a model is opened and when the
		# board is cleared, and never after something is built on it —
		# so a ship the assistant designs larger than thirty-two studs
		# hangs off the edge into nothing, which reads as the model
		# being broken rather than the ground being small.
		# Next frame, not inside the signal.
		#
		# built is emitted from the middle of applying a design, and
		# laying fresh ground removes the old plates from the world and
		# the lattice. Doing that while the apply is still walking its
		# own placements is how a run reaches the last critique and
		# then simply stops, with no error and nothing written.
		#
		# And framed, when nobody can see it: whoever comes back to the tab
		# finds the model in view rather than wherever the camera was left.
		# In view too, unless the person turned the view since asking: the
		# camera stayed on the example car of a first visit, and a tower
		# built in its place went up out of the top of the window.
		_watch_view()
		_ground_for_the_model.call_deferred(_out_of_view or _frame_for_design())
		_on_model_changed()
		# Not when nobody is watching. Every edit emits this, and the
		# assembly planned build steps for the whole model and then showed
		# it a step at a time, each step walking every brick: on a
		# 3,000-part Orthanc driven over MCP a frame took 13 s while it
		# played, so a look took two to three minutes, add_rooms nearly
		# three and a restyle four, waiting on an animation in a window
		# nobody could see. Without it a look is 0.3 s and each of those
		# 12 s. And only what the change put down: what was standing
		# already does not vanish to be built again.
		# Nor when nobody can see it: a design made from claude.ai with the
		# tab out of view is there, whole, when the tab is looked at.
		# Nor for a session's call (CommandSocket.at_work): Claude is told
		# what is built as the call answers, and in view the model went on
		# going up for 2.5 s after that. Since a check from outside stopped
		# putting the design down first (a8e1aa5), every design submitted
		# over the connector did. Only the app's own designs go up.
		if not _driven and not _out_of_view and not _session_at_work() \
				and _playback.play_new(_assistant.fresh_ids):
			_bar.say("Building…"))
	# A draft appears as it is; it is about to be replaced, so animating
	# it would be an assembly that never finishes.
	_assistant_made.sketched.connect(func(count: int) -> void:
		if _playback.is_playing():
			_playback.stop()
		_on_model_changed()
		# A check puts the design down too: framed the same, out of view.
		_watch_view()
		if _out_of_view:
			_camera.frame(_built_bounds())
		_bar.say("Working — %d parts so far" % count))
	# What the slow frames were busy with, on the web (_watch_own_frames).
	if OS.has_feature("web"):
		_assistant_made.progress.connect(func(note: String) -> void:
			_doing = note)


## Whether a session's call is being answered now (CommandSocket.at_work):
## never, while nothing has loaded the socket.
static func _session_at_work() -> bool:
	return Later.loaded(&"CommandSocket") and Later.script(&"CommandSocket").at_work()


## The assistant's panel and Claude connected to this tab, made and wired
## the first time either is asked for once the window is built: at the end
## of _build_ui when the assistant is shown, else when it is turned on, its
## column opened, or a probe or a check asks for either.
func _make_chat() -> void:
	var chat: PanelContainer = Later.make(&"ChatPanel")
	_chat_made = chat
	# Decided before the panel is built, because it decides whether the
	# choice appears in the composer at all.
	chat.claude_code_here = not ClaudeCode.found().is_empty()
	chat.copilot_here = not CopilotCli.found().is_empty()
	chat.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Its head's fold, as every side panel's under the frame (panelfold).
	if _left_rail != null:
		chat.set("fold", fold_side.bind("right"))
	_chat_seat.add_child(chat)
	chat.bind(_assistant)
	# Claude as the client, on the person's own plan: this tab offered as
	# a connector. Its requests are answered by a CommandSocket that never
	# listens on a port — only its answer_rpc is used, the same code the
	# desktop's MCP port answers with.
	var answering: Node = Later.make(&"CommandSocket")
	answering.assistant = _assistant
	answering.app = self
	add_child(answering)
	if _connector_made == null:
		_make_connector()
	var connector: Node = _connector_made
	connector.set("rpc", answering)
	chat.use_connector(connector)
	chat.steps_wanted.connect(_toggle_steps)
	chat.parts_list_wanted.connect(_toggle_parts)
	chat.offers_hidden_colours = _offers_hidden_colours
	chat.hidden_colours_wanted.connect(func() -> void: open_hidden_colours("sections"))
	chat.asked.connect(_note_design_asked)
	# A design, a change or sketches the person asked for here says when it
	# is done, while nobody is looking (DoneNote): the ask is where the web
	# asks whether it may notify, the press still fresh.
	chat.asked.connect(func() -> void: _done_note().started("design"))
	chat.run_ended.connect(func(ok: bool, what: String) -> void:
		_done_note().finished(what, ok))
	chat.designing.connect(func(brief: String) -> void:
		_fresh_brief = brief
		_make_room(ModelStore.name_for(brief))
		# The example car taken off: a design from nothing after all.
		_design_from_nothing = _model_bounds().size.length_squared() <= 0.0)
	# Designing on the person's own Claude subscription, when this
	# machine has the Claude Code to do it with. The panel offers the
	# choice only then.
	chat.design_locally.connect(func(brief: String) -> void:
		# A new design of a whole model on a bare baseplate is made twice,
		# side by side, and the better kept (BestOfTwo); a change to a model,
		# a selection or a sketch is one session.
		# Twice is Claude Code's (BestOfTwo starts its second); on a Copilot
		# plan, where each prompt is counted, a brief is designed once.
		var copilot: bool = chat.designing_with_copilot()
		var twice: bool = not copilot and brief == _fresh_brief \
			and _world.brick_count() == _store.scenery.size()
		_fresh_brief = ""
		if not design_with_claude_code(brief, copilot):
			chat.gave_up("Could not start %s." % ("Copilot" if copilot else "Claude Code"))
			return
		var second: Node = _second_design(brief) if twice else null
		chat.follow(claude_code(), second.finished if second != null else Signal()))
	# Or another AI on the person's own key, chosen in Settings, AI: the same
	# brief to the app's own loop (DesignerLoop), followed the same way.
	chat.design_elsewhere.connect(func(brief: String) -> void:
		_fresh_brief = ""
		if not design_with_provider(brief, ProviderSettings.current()):
			chat.gave_up("Could not start: %s" % ("another design is running"
				if ProviderSettings.current() != null else "this provider has no adapter"))
			return
		chat.follow(_designer))
	chat.stop_elsewhere.connect(func() -> void:
		if _designer != null:
			_designer.stop())
	chat.ai_settings_wanted.connect(func() -> void: _controls.open_ai())
	chat.reference_wanted.connect(func() -> void:
		_picking_reference = true
		_picker.ask())
	# What the slow frames were busy with, on the web (_watch_own_frames).
	if OS.has_feature("web"):
		answering.asked.connect(func(tool: String) -> void:
			_doing = tool)
	# And on a phone, sized for a finger in its drawer (_phone_layout).
	if _touch != null:
		_touch.size_panel(chat)
	if not _brief_draft.is_empty():
		chat.draft(_brief_draft)
		_brief_draft = ""


## Claude connected to this tab: made as the window is built when the
## assistant is shown, else with its panel (_make_chat), which gives it what
## answers it (rpc). Its own code is small; what answers it is the
## assistant's, and is not loaded here.
func _make_connector() -> void:
	var connector: Node = Later.make(&"ClaudeConnector")
	_connector_made = connector
	connector.account = _account
	connector.model_name = func() -> String: return _store.title
	connector.has_work = func() -> bool: return _world.brick_count() > _store.scenery.size() \
		and not car_untouched()
	# Off with the assistant, before a sign-in can switch it on.
	connector.held = not ShellPrefs.assistant_shown()
	add_child(connector)
	# The toolbar's quiet line about this tab and Claude, as the chats in it
	# change.
	connector.listening.connect(func(_on: bool, _address: String) -> void: _show_badge())
	connector.chats_changed.connect(func(_now: Array) -> void: _show_badge())
	_show_badge()
	if _account_panel != null:
		_account_panel.use_connector(connector)
	# Put back as it was for whoever is signed in, as at every change of
	# account since: a tab that was on switches on again here.
	_tell_connector_who()


## The panels and dialogs below are made the first time something asks for
## one once the window is built (their members' getters), not by _build_ui:
## loading their scripts at the start compiled the whole app before the
## first frame (Later).


## Whether [param panel] has been made and is showing.
static func _shown(panel: CanvasItem) -> bool:
	return panel != null and panel.visible


## [param panel] over the window, under the sign-in screen, which _build_ui
## adds last so that it is over everything; and in front of the other panels
## whenever it is shown, clicked or given the keys (HudFront).
func _add_to_hud(panel: Control) -> void:
	$HUD.add_child(panel)
	_hud_front.take(panel)


# -- the panel asked for last in front (hudfront) --------------------------------

## Keeps the HUD's panels in the order they were last shown, clicked or given
## the keys in, under the sign-in screen (src/ui/hud_front.gd): made with the
## first panel added to the HUD.
var _hud_front: HudFront:
	get:
		if _hud_front_made == null:
			_hud_front_made = HudFront.new()
			_hud_front_made.name = "HudFront"
			_hud_front_made.hud = $HUD
			_hud_front_made.control_at = _control_at
			add_child(_hud_front_made)
		return _hud_front_made
var _hud_front_made: HudFront = null

# -- end hudfront ------------------------------------------------------------------


## Whether the phone's layout has sized the tools' column's panels
## (_size_for_a_finger): one made after it is sized as it is seated.
var _fingered: bool = false


## [param panel] in the tools' column, above Stress's legend, as the panels
## made with the window were.
func _seat_tool_panel(panel: Control) -> void:
	_tool_panels.add_child(panel)
	_tool_panels.move_child(panel, _shell.stress.panel.get_index())
	_give_fold(panel)
	panel.visibility_changed.connect(_tool_column_shown)
	if _fingered:
		_touch.size_panel(panel)
		_finger_closes()
		panel.minimum_size_changed.connect(_fit_tool_panel.bind(panel))
		panel.visibility_changed.connect(_fit_tool_panel.bind(panel))
		panel.minimum_size_changed.connect(_size_tool_sheet, CONNECT_DEFERRED)
		panel.visibility_changed.connect(_size_tool_sheet, CONNECT_DEFERRED)


## The window's sky and its three lights, which Render, Motions and
## Simulate draw in.
func _look() -> Environment:
	return ($WorldEnvironment as WorldEnvironment).environment


func _rig_lights() -> Array[DirectionalLight3D]:
	var lights: Array[DirectionalLight3D] = []
	for light_name: String in ["Sun", "Fill", "Rim"]:
		lights.append(get_node(light_name) as DirectionalLight3D)
	return lights


## Across the window rather than inside a column: a parts list is
## consulted and dismissed, and at four hundred pieces it wants the
## room. Added to the HUD directly so no dock resizes around it.
## Inset from the edges rather than a fixed 860 by 600.
##
## A fixed size centred on the screen is off the screen as soon as
## the screen is smaller than the size: on a phone held sideways the
## list overflowed top and bottom, taking its header with it — and
## the header holds the only Done button, so the way out was a key
## nobody has. It is now as big as there is room for, up to the size
## it used to be.
func _make_inventory() -> void:
	var list: PanelContainer = Later.make(&"InventoryPanel")
	_inventory_made = list
	# A dialog over the model (a sheet on a phone), its title and x the
	# dialog's (uxaudit): it had a face, a title and a Close of its own.
	# As tall as its rows (InventoryPanel.LIST_MOST), never a fixed height.
	BwPanel.hold(self, "Parts list", list, 860.0)
	# Its own BrickLink and Rebrickable buttons.
	list.shop_wanted.connect(func(shop: String, skip: Dictionary) -> void:
		list.tell(await _exports.shop_list(shop, skip, true)))
	list.said.connect(_bar.say)
	# Its rows' pictures, and a row clicked: those parts, in the model.
	list.thumbnails = _thumbnails
	list.chosen.connect(_show_found)
	# Its rare lots swapped through Find and Replace (rareswap).
	list.set("app", self)
	# And what the collection lacks of it (Shell's collection).
	list.need_wanted.connect(func() -> void:
		if _shell != null and _shell.collection != null:
			_shell.collection.open("need"))


func _make_figures() -> void:
	var figures: PanelContainer = Later.make(&"MinifigDialog")
	_figures_made = figures
	figures.library = _library
	figures.thumbnails = _thumbnails
	# A mould saved signed in is kept on the account too (MouldsOnAccount).
	figures.set("account", _account)
	# A dialog over the model (a sheet on a phone), its title and x the
	# dialog's (uxaudit); its mould and print editors laid over it.
	BwPanel.hold(self, "Minifigure", figures, 1040.0, 660.0)
	figures.place_wanted.connect(_hold_figure)


## Settings, and the keys sheet, which is wider and taller.
func _make_controls() -> void:
	var controls: PanelContainer = Later.make(&"ControlsDialog")
	_controls_made = controls
	controls.shell = _shell
	# Settings and the keys sheet: one dialog over the model (a sheet on a
	# phone), closed by its × and Escape (BwPanel), as big as the face it
	# shows wants.
	var held: BwPanel = BwPanel.hold(self, "Settings", controls, float(controls.wide()), float(controls.tall()))
	var fit: Callable = func() -> void:
		held.set_size(float(controls.wide()), float(controls.tall()))
	controls.face_changed.connect(fit)
	controls.assistant_chosen.connect(set_assistant)
	controls.ai_changed.connect(func() -> void:
		if _chat_made != null:
			_chat_made.refresh_designer())
	controls.ai_changed.connect(func() -> void:
		if _shell != null:
			_shell.name_designer(ProviderSettings.designer_name()))
	# Design with it: the assistant's column, open, its brief to type in.
	controls.ai_design_wanted.connect(func() -> void:
		if not ShellPrefs.assistant_shown():
			set_assistant(true)
		_chat_dock.set_open(true)
		_chat.refresh_designer()
		_chat.focus_brief())
	controls.changed.connect(_keys_changed)
	controls.interface_sized.connect(_match_screen_density)
	controls.keys_set.connect(_keymap_sync.send)


## A theme chosen here (ThemeChoice.choose) kept on the account, as the
## site's web/theme-account.js keeps one chosen there: the site takes the
## account's at a sign-in, and one it never heard would put the older back.
## Signed out, or before supabase/theme.sql, the browser keeps it alone.
func _keep_theme(choice: String) -> void:
	if _account == null or not _account.signed_in():
		return
	var token: String = await _account.access_token()
	if token.is_empty():
		return
	await _account._fetch(Deployment.api_base() + "/api/account?op=theme",
		PackedStringArray(["content-type: application/json", "authorization: Bearer " + token]),
		HTTPClient.METHOD_POST, JSON.stringify({"theme": choice}))


## The strip along the bottom names what the middle button does, so it is
## wrong the moment somebody changes it: Settings changed, or the keys
## taken from the account (KeymapSync).
func _keys_changed() -> void:
	if _hint != null:
		_hint.rebuild()
	# And the keys a preset or the keys sheet set, in the toolbar's
	# tooltips and every other a key is named in (Keymap.tell); the
	# menus read theirs as they open.
	if _shell != null and _shell._toolbar != null:
		_shell._toolbar.tell_keys()
	Keymap.retell(get_tree().root)


func _make_mosaic() -> void:
	var mosaic: PanelContainer = Later.make(&"MosaicDialog")
	_mosaic_made = mosaic
	mosaic.library = _library
	mosaic.claude_shown = ShellPrefs.assistant_shown()
	# A dialog over the model (a sheet on a phone), its title and x the
	# dialog's (uxaudit): it had a face and a title of its own.
	BwPanel.hold(self, "Build this picture", mosaic, MOSAIC_WIDE, MOSAIC_TALL)
	mosaic.build_wanted.connect(_build_mosaic)
	mosaic.art_wanted.connect(_build_art)
	mosaic.claude_wanted.connect(_design_art_with_claude)
	# Its colours from what the person owns (My collection), told again as
	# the collection arrives once they sign in.
	mosaic.owned = func() -> Dictionary:
		return _shell.collection_store.on_hand if _shell != null and _shell.collection_store != null \
			else {}
	if _shell != null and _shell.collection_store != null:
		_shell.collection_store.changed.connect(mosaic.tell_owned)


## What a build Brickify lays changes beside its parts, done as it lands, in
## [param step], its one step, just kept (BrickifyDialog.landing): the floor
## laid again under what is built now, and the name a bare baseplate was
## given for it ([method _make_room]). Done after it, outside its step, one
## undo left the floor laid round the bunny (2 parts off, savereview4 F5).
## Undone in order, after its parts are off: the floor laid round what is
## left. Who laid its parts each part says (BrickifyDialog._put_down).
func _brickify_lands(step: Dictionary) -> void:
	var floor_was: Array = _floor.held() if _floor != null else []
	_ground_for_the_model()
	if _floor != null and _floor.held() != floor_was:
		_builder.add_to(step, [{"undo": "floor", "floor": floor_was}])
	named_in(step)


## A 3D model laid in bricks, as a sub-assembly beside what is built.
func _make_brickify() -> void:
	var brickify: PanelContainer = Later.make(&"BrickifyDialog")
	_brickify_made = brickify
	brickify.library = _library
	brickify.world = _world
	brickify.builder = _builder
	brickify.scenery = _store.scenery
	# A dialog over the model (a sheet on a phone): the dim, its title and ×,
	# its choices scrolling and Cancel and Brickify in its foot (uxaudit5 #9).
	# Once the build is down it stands aside under the bar's right end.
	BwPanel.hold(self, "Brickify", brickify, 460.0)
	brickify.stand_beside = func() -> Control: return _bar.account_button() if _bar != null else null
	brickify.said.connect(func(text: String) -> void: _bar.say(text))
	brickify.placing.connect(func(name: String) -> void:
		if _shell != null:
			brickify.assemblies = _shell.assemblies
		_make_room(name))
	# Its name, floor and who laid it are in its step (_brickify_lands).
	brickify.landing = _brickify_lands
	brickify.brickified.connect(func(ids: PackedInt64Array, summary: String) -> void:
		_camera.frame(_selection_bounds(ids), 1.4)
		_on_model_edited()
		_bar.say(summary))
	# Once it is down, its booklet and its lists from the panel, a press each,
	# through the app's own exporters, of the build alone; and laid from the
	# person's collection when they ask.
	brickify.owned = func() -> Dictionary:
		return _shell.collection_store.on_hand if _shell != null and _shell.collection_store != null \
			else {}
	# And told again as it arrives, once the person signs in.
	if _shell != null and _shell.collection_store != null:
		_shell.collection_store.changed.connect(brickify.tell_owned)
	brickify.booklet_wanted.connect(_brickify_booklet)
	brickify.shop_wanted.connect(func(shop: String, path: String) -> void:
		brickify.tell(await _exports.shop_list(shop, _outside_of(path), true)))
	brickify.need_wanted.connect(func() -> void:
		if _shell != null and _shell.collection != null:
			_shell.collection.open("need"))


func _make_elements() -> void:
	var elements: PanelContainer = Later.make(&"ElementDialog")
	_elements_made = elements
	elements.library = _library
	# A dialog over the model (a sheet on a phone), its title and x the
	# dialog's (uxaudit); a part from a 3D file is laid over it (BwDialog.cover).
	BwPanel.hold(self, "Make a part", elements, 440.0, 760.0)
	elements.made.connect(func(part_id: String) -> void:
		_bin.populate()
		_bin.show_category("Custom")
		_bin.show_held(part_id, _builder.held_color)
		# Under the studio's frame the browser shows it, under its kind.
		if parts_finder() == _parts_dock:
			_parts_dock.call("show_made", part_id)
		_on_part_chosen(part_id)
		var info: PartLibrary.PartInfo = _library.parts.get(part_id)
		_bar.say("Made %s — it is in the parts bin under Custom" % (
			PartWords.english(info.name) if info != null else part_id)))


## [member _studio], its scripts compiled a few frames apart the first time
## (Later.warm), for a person's Print…, sticker or Printed versions. In one
## frame they held a browser's 331-414 ms at load 24-35 (leaves3,
## 2026-11-06): the picture reader and the stickers left the first screen
## (leaves), so the studio's first use compiled 189 KB, not 137.
func _studio_ready() -> Node:
	if _studio_made == null:
		await Later.warm(STUDIO_FIRST)
	return _studio


## What the studio names, deepest first, a frame each (_studio_ready).
const STUDIO_FIRST: Array[StringName] = [&"PictureFile", &"Stickers", &"PrintPaint", &"PrintEditor"]


## Prints and stickers for any part of the model (src/prints).
func _make_studio() -> void:
	var studio: Node = Later.make(&"PrintStudio")
	_studio_made = studio
	studio.library = _library
	studio.world = _world
	studio.builder = _builder
	studio.camera = _camera
	studio.thumbnails = _thumbnails
	add_child(studio)
	var first: int = $HUD.get_child_count()
	studio.setup($HUD)
	for made: Node in $HUD.get_children().slice(first):
		_hud_front.take(made as Control)
	studio.said.connect(func(words: String) -> void: _bar.say(words))
	studio.made.connect(func(part_id: String) -> void:
		_bin.populate()
		if not Later.script(&"Stickers").is_sticker(_library, part_id):
			_bin.show_category(PartPrints.MY_PRINTS)
			_bin.show_held(part_id, _builder.held_color)
			if parts_finder() == _parts_dock:
				_parts_dock.call("show_made", part_id)
			_on_part_chosen(part_id))


## File, Open, Rename or delete saved models… (src/ui/saved_models_dialog.gd).
func _make_saved_models() -> void:
	var saved: Node = Later.make(&"SavedModelsDialog")
	_saved_models_made = saved
	saved.store = _store
	saved.cloud = _cloud
	saved.say = _bar.say
	add_child(saved)


## File, Render…: a photo-real picture or turntable, drawn off screen in the
## window's own light (src/ui/render_dialog.gd, src/render/studio_render.gd).
func _make_render() -> void:
	var render: PanelContainer = Later.make(&"RenderDialog")
	_render_made = render
	render.world = _world
	render.library = _library
	render.scenery = _store.scenery
	render.eye = _camera
	render.look = _look()
	for light: DirectionalLight3D in _rig_lights():
		render.rig_lights.append(light)
	render.named = _bar.model_name
	render.player = _motions
	# Its Queue tab shows this window's queue (RenderQueue.of).
	render.queue_app = self
	# lights (APP_UX5 #7): Render's Lights in the model change the model,
	# kept as any change is, never one shared to look at; a new light is set
	# over the selection, or over what is built.
	render.lights_changed = _store.touch
	render.may_change = func() -> bool: return _shell == null or not _shell.read_only
	render.chosen_box = func() -> AABB:
		var box := AABB()
		var any: bool = false
		for id: int in _builder.selection:
			var brick: BrickWorld.Brick = _world.get_brick(id)
			if brick != null:
				box = box.merge(_box_of(brick)) if any else _box_of(brick)
				any = true
		return box if any else _built_bounds()
	# A dialog over the model (a sheet on a phone), its title and x the
	# dialog's, as Share, Settings and the Library are (uxaudit): it had a
	# face, a Close and a veil of its own.
	var kind: GDScript = Later.script(&"RenderDialog")
	BwPanel.hold(self, "Render", render, float(kind.WIDE), float(kind.TALL))
	# A Best render, a turntable, an animation or a build video says when it
	# is done, while nobody is looking (DoneNote).
	_done_note().follow_render(render)
	# heroshot: a Hero drawn is the model's picture worth posting, which
	# Share's card uses until the model changes.
	render.connect(&"hero_drawn", _keep_hero)


## heroshot: the last Hero picture drawn of the model open (RenderDialog
## hero_drawn), with which model and which of its edits it was drawn of.
var _hero: Dictionary = {}


func _keep_hero(picture: Image) -> void:
	_hero = {"image": picture, "generation": _world.generation(),
		"revision": _world.model_revision}


## The model's Hero picture as it is now, or null: none drawn, or drawn of
## another model or before its last change.
func hero_of_model() -> Image:
	if _hero.is_empty() or int(_hero["generation"]) != _world.generation() \
			or int(_hero["revision"]) != _world.model_revision:
		return null
	return _hero["image"] as Image


## A Hero picture of the model open at [param size], drawn now without
## Render's panel (Share's Use a Hero picture), or null.
func draw_hero(size: Vector2i) -> Image:
	var render: PanelContainer = _render
	if render == null:
		return null
	return await render.call("hero_picture", size)


## The done note (DoneNote), made the first time a job tells it something:
## a long job says when it is done while nobody is looking.
func _done_note() -> Node:
	if _done_note_made == null:
		_done_note_made = Later.make(&"DoneNote")
		_done_note_made.name = "DoneNote"
		_done_note_made.set("named", func() -> String:
			return _bar.model_name() if _bar != null else "Model")
		# What a session from outside asked for is said in its own chat.
		_done_note_made.set("driven", func() -> bool: return _session_at_work())
		add_child(_done_note_made)
	return _done_note_made


## File, Render queue…'s queue, as it is made (RenderQueue.of): its end said
## by the done note while nobody is looking, whoever filled it.
func follow_render_queue(queue: Node) -> void:
	queue.connect(&"began", func() -> void: _done_note().started("queue"))
	queue.connect(&"emptied", func(drawn: int, _failed: int) -> void:
		_done_note().finished("queue", drawn > 0))


## When anything last reached the window, and when it last drew a frame:
## Render's dialog is made once both are RENDER_IDLE_MS ago, as the app
## runs, and it then makes its renderer ready (RenderDialog._warm_when_idle)
## as it did when the dialog was made with the window.
var _touched_ms: int = 0
var _drawn_ms: int = 0
var _drawn_frames: int = -1
const RENDER_IDLE_MS := 3000
static var _renders_when_idle: bool = not OS.get_cmdline_args().has("--script")


func _render_when_idle() -> void:
	if _render_made != null or not _built or not _renders_when_idle or _render_compiling:
		return
	var now: int = Time.get_ticks_msec()
	if Engine.get_frames_drawn() != _drawn_frames:
		_drawn_frames = Engine.get_frames_drawn()
		_drawn_ms = now
	if now - _drawn_ms < RENDER_IDLE_MS or now - _touched_ms < RENDER_IDLE_MS:
		return
	# Its scripts compiled on a worker first, the frames going on, and made at
	# the next idle frame after: compiled in the frame it was made in, that
	# frame was the longest of the first ten seconds in every browser start at
	# 2x, 0.7 to 3.4 s (startcost, 12-08). A first person's click three seconds
	# in waited for all of it.
	if not Later.loaded(&"RenderDialog") or not Later.loaded(&"DoneNote"):
		_render_compiling = true
		await _after_pick_warm()
		await Later.script_in_background(&"RenderDialog", null)
		# And the done note it is followed by (_done_note).
		await Later.script_in_background(&"DoneNote", null)
		_render_compiling = false
		return
	_make_render()


## Whether Render's scripts are being compiled on a worker (_render_when_idle).
var _render_compiling: bool = false


## What the first part picked from the bin draws and the first screen does
## not, drawn once out of sight: the ghost (Builder.warm_ghost) and both
## batches of the connection points' marks (JointMarks.warm), at once, then
## every other look in idle frames (LookWarm).
## Drawn in software (a browser on SwiftShader), the first pick compiled
## their fifteen programs in the frames it was waited for: 807 ms on live at
## load, 1.2 to 2.2 s traced, where nothing was fetched (smalls8). Begun as
## soon as the model is back: on a first visit the bin is usable 5 s before
## the model is drawn, and this, waiting a second more and then a frame for
## the ghost and another for the marks, was still being drawn when the first
## part was picked. Its frame comes after the page has been told the bin is
## usable (_tell_page), so it is never one that makes it so. The marks'
## script is compiled in that frame too, as the pick would (34 to 93 ms at
## load). Read on a worker it waited 5 to 25 s behind the start's own reads,
## and a pick meanwhile, whose own load of it (Shell) waits for that worker,
## was held 10.8 and 22 s. Not for a probe (--script), whose window starts
## as it did.
func _warm_first_pick() -> void:
	var drawn: int = Engine.get_frames_drawn()
	var told: int = -1
	for _n: int in 600:
		# The parts a person picks from: the browser's (parts_finder). The bin
		# lists nothing until something asks it to (PartsBin.populate).
		var finder: Control = parts_finder()
		if Engine.get_frames_drawn() >= drawn + 2 and finder != null \
				and (finder == _bin or not (finder.call(&"first_found") as PackedStringArray).is_empty()):
			if not OS.has_feature("web") or (told >= 0 and _told_page_at != told):
				break
			if told < 0:
				told = _told_page_at
		await get_tree().process_frame
	# The marks' script compiled here, a frame of its own, before anything
	# after the start is compiled on a worker (_after_pick_warm): a compile
	# here waits for a worker's whole.
	if bool(ShellPrefs.value("joint_marks")):
		Later.script(&"JointMarks")
		await get_tree().process_frame
	_pick_warm_due = false
	# Then every other look, in idle frames (LookWarm): the outline, the
	# pivot's cross, a grab's ghost and each kind of plastic.
	_looks_warm = LookWarm.new()
	_looks_warm.name = "LookWarm"
	_looks_warm.world = _world
	_looks_warm.builder = _builder
	_looks_warm.outline = _outline
	_looks_warm.pivot = _turning
	_looks_warm.camera = _camera
	_looks_warm.library = _library
	_looks_warm.marks_shown = func() -> bool: return bool(ShellPrefs.value("joint_marks"))
	_looks_warm.cuts_now = func() -> Array: return _budget.cuts.duplicate() if _budget != null else []
	_looks_warm.marks_warm = func(builder: Builder, at: Vector3) -> void:
		Later.script(&"JointMarks").warm(builder, at)
	if _shell != null and _shell.first_build != null:
		_looks_warm.guide_warm = _shell.first_build.warm
	add_child(_looks_warm)
	_looks_warm.run()
	# And what Select all and Select by run, compiled on a worker: compiled by
	# the first Ctrl-A, it was 27 ms of that frame on 10218-1 (perfbulk).
	Later.script_in_background(&"SelectBy", null)


## Every look drawn once before it is needed ([method _warm_first_pick]).
var _looks_warm: LookWarm = null


## The panels a person opens first, compiled on a worker a few seconds after
## the model is back, so the first open only shows them (panels, 12-06):
## Share's first open held one frame 5.0 s at a desk (the assistant's Style,
## which ModelKinds no longer compiles, and its own 0.9 s), Settings' 250 ms,
## and the Library's 300 ms of its own script (compiled before only because
## Share's chain named it).
func _warm_panels() -> void:
	await get_tree().create_timer(PANELS_WARM_AFTER).timeout
	await _after_pick_warm()
	# The selection card's row of colours and its words, which the first
	# click on a part paid for (SelectionCard.warm, reds18).
	if _selection_card != null:
		_selection_card.call(&"warm")
	for name: StringName in PANELS_FIRST:
		await Later.script_in_background(name, null)
	# Their look: the theme, the dialog's and the sheet's scenes and the
	# type's everyday glyphs, a step a frame (BwTheme.warm); and on a phone
	# the sheet's finger-sized theme, read on a worker.
	BwTheme.warm(self)
	if BwTheme.narrow(get_viewport().get_visible_rect().size.x):
		ResourceLoader.load_threaded_request(BwTheme.path(BwTheme.dark, true))


## What [method _warm_panels] compiles, in order, and how long after the
## model is back it begins.
const PANELS_FIRST: Array[StringName] = [&"SharePanel", &"ControlsDialog", &"LibraryDialog"]
const PANELS_WARM_AFTER := 3.0


## Build, Motions…: the model's own motions, played, recorded by a drag, set
## joint by joint and rendered (src/ui/pose_panel.gd), in the column beside
## the model, so what moves is seen as it moves and no part to be dragged is
## under the panel.
func _make_pose() -> void:
	var pose: PanelContainer = Later.make(&"PosePanel")
	_pose_made = pose
	pose.world = _world
	pose.builder = _builder
	pose.library = _library
	pose.assemblies = _shell.assemblies
	pose.scenery = _store.scenery
	pose.eye = _camera
	pose.look = _look()
	pose.rig_lights = _rig_lights()
	pose.named = _bar.model_name
	pose.player = _motions
	pose.grabbing = _grab_drag
	pose.select_tool = func() -> void:
		if _builder.is_carrying():
			_verbs.put_away()
		_verbs.set_mode("select")
	_seat_tool_panel(pose)
	pose.changed.connect(_on_model_edited)
	# By finger its status scrolls with its list: what a press says is said
	# over the model as well, where it is always in sight (smalls7).
	pose.said.connect(func(words: String) -> void:
		if _phone != null:
			_phone.say(words))


## What plays the model's motions, for Motions…, Render… and the viewer.
func _make_motions() -> void:
	var motions: RefCounted = Later.make(&"MotionPlayer")
	_motions_made = motions
	motions.world = _world
	motions.builder = _builder
	motions.library = _library
	motions.store = _store
	motions.grabbing = _grab_drag
	# unit drive: a path kept where it ends keeps the model on its floor,
	# laid under all it went over, so neither the drive nor its undo
	# leaves it hanging off the edge.
	motions.driven = _floor_under
	# end unit drive


# unit drive
## The floor laid under [param box] where it does not cover it already.
func _floor_under(box: AABB) -> void:
	if _floor != null and box.has_volume() and not _floor.covers(box):
		_floor.lay(box)


## A motion that drives the model along a path, about to be drawn on the
## viewer: its floor laid under all the path goes over, and the view framed
## on it where any of it is out of sight, so the model is seen driving all
## the way rather than off the page.
func _show_drive(run: RefCounted) -> void:
	var box := AABB()
	for played: RefCounted in run.played:
		var one: AABB = _motions.drive_box(played)
		if one.has_volume():
			box = one if not box.has_volume() else box.merge(one)
	if not box.has_volume():
		return
	_floor_under(box)
	# Not MotionPlayer.box_in_view: main names no class it loads later.
	for n: int in 8:
		if not _camera.is_position_in_frustum(box.get_endpoint(n)):
			_camera.frame(box)
			return
# end unit drive


## Tools, Colour the hidden parts…: the inside, cut open and coloured, in
## the column too (src/ui/hidden_colours_panel.gd).
func _make_hidden_colours() -> void:
	var hidden: PanelContainer = Later.make(&"HiddenColoursPanel")
	_hidden_colours_made = hidden
	hidden.world = _world
	hidden.builder = _builder
	hidden.library = _library
	hidden.store = _store
	hidden.assemblies = _shell.assemblies
	hidden.scenery = _store.scenery
	hidden.edited = _on_model_edited
	hidden.say = func(line: String) -> void: _bar.say(line)
	_seat_tool_panel(hidden)


## Tools, Simulate mechanism…: a gear train turned from its driver, in the
## column too (src/ui/simulate_panel.gd). It changes nothing, so it has no
## changed signal: what turns is drawn.
func _make_simulate() -> void:
	var simulate: PanelContainer = Later.make(&"SimulatePanel")
	_simulate_made = simulate
	simulate.world = _world
	simulate.builder = _builder
	simulate.library = _library
	simulate.shell = _shell
	simulate.scenery = _store.scenery
	simulate.eye = _camera
	simulate.look = _look()
	simulate.rig_lights = _rig_lights()
	simulate.named = _bar.model_name
	simulate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	simulate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_seat_tool_panel(simulate)
	simulate.held_by_hand = func() -> bool: return _grab_drag != null and _grab_drag.is_grabbing()
	# The joints the drag reads ahead on a worker, which the panel takes
	# rather than read them again on the frame. Set only in
	# _make_grab_drag, a panel made after the drag (made at the first open
	# since 937fd5278) had none, and read the orrery's joints itself on the
	# frame Simulate opened on: 15.6 s of one frame in a browser (simopen).
	simulate.grabbing = _grab_drag
	_builder.selection_changed.connect(Callable(simulate, &"_on_selection"))
	# A click on a battery box, a receiver or a hub works its switch, the
	# part under the pointer, wherever it is in the model (F3).
	if _verbs != null:
		_verbs.part_click = Callable(simulate, &"take_click")


## Share this model: File › Share… and the toolbar's Share.
func _make_share_panel() -> void:
	var share: PanelContainer = Later.make(&"SharePanel")
	_share_panel_made = share
	share.account = _account
	share.store = _store
	share.shared = _shared
	share.moves_of = _moves_now
	share.picture = _exports.picture
	# heroshot: the model's Hero is the link's picture; with none, Share
	# offers one, drawn there.
	share.hero_of = hero_of_model
	share.draw_hero = draw_hero
	share.look = _look()
	share.rig_lights = _rig_lights()
	share.named = _bar.model_name
	share.challenge_line = _challenge_line
	# Invite to build (uxfixJ): Build together from Share, its session shown
	# in its tab, started first when none is live.
	share.together_now = func() -> Dictionary:
		var others: int = 0
		var live: bool = _together_made != null and bool(_together_made.get("live"))
		if live:
			for person: Variant in _together_made.get("people") as Array:
				if not bool((person as Dictionary).get("me", false)):
					others += 1
		return {"live": live, "others": others}
	share.invite_wanted.connect(_invite_to_build)
	# Ask the builders (askhelp): the step and parts asked about, and the
	# answers watched for once it is asked.
	share.ask_context = _ask_context
	share.asked.connect(func(_said: Dictionary) -> void: _look_for_asks())
	var follow := func(_given: Variant = null) -> void:
		if share.visible:
			share.call("_fresh_ask")
	_builder.selection_changed.connect(follow)
	_steps.stepped.connect(follow)
	# Simple's few controls in Simple, Full's whole form behind More options
	# (APP_UX12 unit 5).
	share.simple = func() -> bool: return _layer == &"simple"
	share.setup()
	# A dialog over the model (a sheet on a phone), closed by its × and
	# Escape (BwPanel): as tall as what it shows, Simple's few controls or
	# Full's form, the form scrolling where the window is shorter.
	var kind: GDScript = Later.script(&"SharePanel")
	var held: BwPanel = BwPanel.hold(self, "Share this model", share, float(kind.WIDE))
	var fit: Callable = func() -> void:
		held.set_size(float(kind.WIDE), float(share.call("wanted_tall")) + held.dialog.chrome_height())
	share.relaid.connect(fit)
	fit.call()


## File › Open… (Ctrl+O): the models to open as cards (OpenDialog), held by a
## BwPanel over the model (a sheet on a phone) that its × and one Escape
## close; made the first time it is asked for. [param entries] is ModelBar's
## list (the saved models, then the examples), [param manage] whether any is
## saved, and [param pick] what a card or its head buttons choose by id
## (ModelBar._on_pick).
func _open_models(entries: Array, manage: bool, pick: Callable) -> void:
	if _open_dialog == null:
		_open_dialog = Later.make(&"OpenDialog")
		# Each card's picture by the start screen's drawer, kept in its cache.
		_open_dialog.set("draw_picture", func(rect: TextureRect, path: String) -> void:
			_studio_start_now().call("picture_into", rect, path))
		var kind: GDScript = Later.script(&"OpenDialog")
		BwPanel.hold(self, "Open", _open_dialog, float(kind.WIDE), float(kind.TALL))
	_open_pick = pick
	if not _open_dialog.is_connected(&"chose", _open_chose):
		_open_dialog.connect(&"chose", _open_chose)
	_open_dialog.call("fill", entries, manage)
	_open_dialog.visible = true


## A card or a head button of Open chosen: the dialog goes first, one surface
## at a time, then the choice is made as the menu's row was.
func _open_chose(id: int) -> void:
	_open_dialog.visible = false
	if _open_pick.is_valid():
		_open_pick.call(id)


## The Booklet's panel opened or shut ([param open]): the page the timeline's
## step is on shown in the view's zone in place of the model, the panel's
## tools beside it, or the model back (uxaudit3 #3: the panel's sixteen tools
## changed a page nobody could see). A click on the page lays it out by hand,
## as the panel's Lay out… does. Made the first time.
func _show_booklet_page(open: bool) -> void:
	if not open:
		if _booklet_page != null:
			_booklet_page.call("close")
		return
	if _booklet_page == null:
		_booklet_page = Later.make(&"PageEditor")
		_booklet_page.name = "BookletPage"
		_booklet_page.set("in_view", true)
		_booklet_page.set("app", self)
		_booklet_page.connect(&"lay_out_wanted", func() -> void: _shell.edit_look("lay_out"))
		# Over the view cube and anything else in the zone: nothing floats
		# over the page.
		_over_model.add_child(_booklet_page)
	_booklet_page.call("open")


## The Booklet as one workspace (uxaudit5 #1): as it opens, the parts on the
## left and the inspector on the right fold to their rails, so the page is
## drawn big in the middle, the Booklet's panel beside it and the timeline's
## steps under it, as Studio's Instruction Maker is one mode; as it closes,
## the sides that were open come back. A side opened meanwhile stays open.
## Under the studio's frame only: a phone's Booklet is its timeline's More.
func _booklet_workspace(open: bool) -> void:
	if _frame == null or _phone != null:
		return
	# Told again as the tool column it stands in comes into sight (its
	# visibility in the tree changes, not its own): folded already, the second
	# telling found both sides shut and kept none to bring back.
	if open == _booklet_working:
		return
	_booklet_working = open
	if open:
		_booklet_folded.clear()
		for side: String in ["left", "right"]:
			if side_open(side):
				_booklet_folded.append(side)
		# Under 1350 across the sides take turns, and the inspector folded
		# brings back the parts it took the place of (_column_toggled, once
		# its slide ends): the Booklet folds both, so nothing is owed back,
		# and at 1180 the page was 452 wide with the parts out again.
		_frame_folded_left = false
		for _pass: int in 2:
			for side: String in ["right", "left"]:
				if side_open(side):
					fold_side(side)
		return
	for side: String in _booklet_folded:
		unfold_side(side)
	_booklet_folded.clear()


## The sides the Booklet folded as it opened, to bring back as it closes.
var _booklet_folded: Array[String] = []
## The Booklet is the workspace now ([method _booklet_workspace]).
var _booklet_working: bool = false


## The Booklet open on its [param section] ("step" or "setup"): Page setup…
## under the studio's frame (PageSetupDialog.show_section).
func open_booklet_on(section: String) -> void:
	if not _steps.booklet_open():
		await toggle_booklet()
	if _steps.booklet_open():
		_steps.show_section(section)


## A file of the booklet from its panel's foot or its More ([param kind]
## "pdf", "png", "html-long-light", "html-steps-light", or "tab" to read it
## in a tab of its own). In a browser it is drawn into the window's own
## frame (BookletTab.open_frame), never a tab it leaves for, then saved; on
## the desktop, where the person chooses (SaveTo), as Print instructions…
## asks, a PDF first.
func booklet_to(kind: String) -> void:
	if _booklet_busy():
		_bar.say("Already drawing the booklet…")
		return
	if _share_view != null and _share_view.played:
		_play_reset()
	if kind == "seller" and not OS.has_feature("web"):
		await seller_pack()
		return
	if not OS.has_feature("web"):
		await _export_booklet()
		return
	if kind == "tab":
		BookletTab.open()
		await _export_booklet()
		return
	BookletTab.open_frame()
	var made: String = await _export_booklet()
	if not is_instance_valid(_booklet_out) or not _booklet_out.shown or made == BOOKLET_CHANGED:
		return
	await save_booklet_as(kind)


## The booklet's page laid out by hand, over the whole window.
func _make_page_editor() -> void:
	var editor: Control = Later.make(&"PageEditor")
	_page_editor_made = editor
	editor.app = self
	_add_to_hud(editor)
	# Under the header, plain while the page is up: the menus and the name are
	# the model's, and the page's own tools are along its top.
	_under_header(editor)
	editor.visibility_changed.connect(func() -> void:
		_bar.set_plain(editor.visible or not _viewing.is_empty()))


## [param mode], a part of the app over the whole window (Build it's step
## player, the page laid out by hand), kept under the header: from its foot
## down, as the header is laid out again (AppHeader).
func _under_header(mode: Control) -> void:
	var fit: Callable = func() -> void:
		mode.offset_top = _bar.get_global_rect().end.y if _bar.is_visible_in_tree() else 0.0
	_bar.resized.connect(fit)
	_bar.visibility_changed.connect(fit)
	fit.call()


## The ruler, and what it says, under the counts: made the first time it is
## taken out (EditVerbs.ruler).
func _make_measure() -> Node3D:
	if _measure == null:
		_measure = Later.make(&"Measure")
		_measure.lattice = _builder.lattice
		_measure.camera = _camera
		_measure.world = _world
		_measure.library = _library
		# What it measures is said on the status line (EditVerbs.hint, a
		# touch screen's PhoneShell.hint), nothing over the model: it was a
		# pill at the model's top (uxaudit3, item 1).
		_measure.say_line = func(line: String) -> void: _bar.say(line)
		add_child(_measure)
		_verbs.measure = _measure
	return _measure


## The key for a direct desktop call. Brain holds the one copy of this,
## because five probes had their own and all five read only the
## environment — so a key in .env made every one of them skip.
static func _anthropic_key() -> String:
	return Brain.api_key()


## The working model is written a couple of seconds after the last
## change, so closing the tab costs seconds rather than an afternoon.
## Turn the whole build on the baseplate, keeping the lattice exact.
func _turn_model(quarter_turns: int) -> void:
	var moved: Array = _edit("turn", _world.rotate_model.bind(quarter_turns, _store.scenery))
	if moved.is_empty():
		return
	for entry: Dictionary in moved:
		_builder.lattice.release(entry["id"])
	for entry: Dictionary in moved:
		_builder.register(entry["id"], entry["part"], entry["at"])
	_on_model_changed()


## The booklet: drawn off screen by BookletMaker, then handed over.
##
## [param to] writes it to a file and says so, which is how the command
## line, a session and the checks ask for one. Otherwise it goes where
## people are: on the web into the tab [method _booklet_wanted] opened as the
## button was pressed (a browser only lets a page open a tab in answer to a
## click, and the pictures take longer than that); on the desktop where the
## person chooses, asked before the pictures are drawn (SaveTo), and then
## open in their browser, ready to print. The app has no page viewer of its
## own (the booklet is a web page, and Godot draws none), so the browser it
## is, and the line says where the file is whether or not one opened.
func _export_booklet(to: String = "", job: Working.Job = null, skip: Variant = null,
		called: String = "") -> String:
	var title: String = called if not called.is_empty() else _bar.model_name()
	# The model pressed on, whose name it is (ModelStore.model_now): one opened
	# while the Save dialog is up or the booklet is drawn is never drawn under
	# this one's name (tworev3 plainswitch).
	var model: int = _store.model_now()
	var given: bool = not to.is_empty()
	# Where the PDF the person asked for goes, when it was a PDF ("" for a page).
	var pdf_to: String = ""
	if not given and not OS.has_feature("web"):
		var leave: Dictionary = skip if skip is Dictionary else _store.scenery
		if not _world.bricks().any(func(brick: BrickWorld.Brick) -> bool:
				return not leave.has(brick.id)):
			_bar.say("Nothing to write instructions for")
			return "Nothing to write instructions for"
		# How the booklet draws the model's plastic, built while the dialog
		# is up (BookletMaker.warm): built in its first picture, it was a
		# second of a frame on a first start.
		_warm_booklet()
		# What happens next said in the title: a parent who asked for
		# instructions to print was asked where to put a web page, and could
		# not tell it opens in their browser with Print there (ux12). Then
		# someone who wanted a PDF was still asked for a web page, and the PDF
		# was a file beside it said only after (ux13's walk, p9). So the
		# dialog asks for a PDF, with a web page the other kind in its list,
		# and what is chosen is what is written (ux14). Where no dialog asks
		# (a probe's or a session's folder), the page and its PDF, as before.
		if SaveTo.asks():
			to = await SaveTo.ask(SubmodelFile.titled(title, "_instructions.pdf"), "",
				"Save the instructions as a PDF, or as a web page to read and print in your browser",
				PackedStringArray(["html"]))
		else:
			to = await SaveTo.ask(SubmodelFile.titled(title, "_instructions.html"), "",
				"Save the instructions: they open in your browser, to print or save as a PDF")
		if to.is_empty():
			return ""
		if not to.get_extension().to_lower() in ["html", "htm"]:
			pdf_to = to if to.get_extension().to_lower() == "pdf" else to + ".pdf"
			# The page the PDF is read from, kept where the app keeps its own.
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BOOKLET_PAGES))
			to = ProjectSettings.globalize_path(BOOKLET_PAGES).path_join(
				pdf_to.get_file().get_basename() + ".html")
	# Said in the status bar while it works (Working), and in the tab it is
	# going to on the web, which is the one in front while it draws. A
	# session's job (ToolJobs) is the same bar, handed in.
	if job == null:
		job = Working.begin("Planning the booklet…", 0, true)
	else:
		job.say("Planning the booklet…")
		job.can_cancel = true
	# Busy from here (_booklet_busy): what draws it is made frames later.
	_booklet_starting = true
	await job.shown()
	# What draws it, compiled on a worker with the bar up the first time
	# (Later.script_in_background): in the press it held the bar back.
	var maker: Node = (await Later.script_in_background(&"BookletMaker", job)).new()
	maker.library = _library
	maker.job = job
	# The hidden parts' colours, shown where each group starts.
	maker.marks = HiddenColours.live_marks(_store.hidden_scheme, _world, _library,
		_store.scenery)
	add_child(maker)
	maker.progress.connect(func(_said: String) -> void: BookletTab.tell(job.line()))
	var file_name: String = SubmodelFile.titled(title, "_instructions.html")
	# Into its file and in front of the reader as it is drawn (BookletOut):
	# the last booklet's pages, kept for its tab, go.
	if is_instance_valid(_booklet_out):
		_booklet_out.queue_free()
	_booklet_out = (await Later.script_in_background(&"BookletOut", job)).new()
	add_child(_booklet_out)
	var show: bool = not given and Later.script(&"BookletMaker").open_when_written and pdf_to.is_empty()
	_booklet_out.begin(to, show, to.get_file() if not to.is_empty() else file_name)
	maker.keep_html = false
	maker.wrote.connect(Callable(_booklet_out, &"take"))
	_booklet_out.save_wanted.connect(_save_booklet)
	# A section's own booklet (SectionsUi) leaves the rest of the model out.
	_booklet_starting = false
	# Drawn of the model as it is from here, and only while it stays so
	# (BookletMaker.bound): an edit before this is in the booklet, another
	# model opened since the press is not.
	maker.bound = _store.still_as_now()
	var made: String = ""
	if _store.model_now() == model:
		made = await maker.make(_world, skip if skip is Dictionary else _store.scenery, title)
	var changed: bool = maker.changed or _store.model_now() != model
	var steps: int = maker.document.steps if maker.document != null else 0
	if given:
		print("booklet took %s" % ", ".join(maker.laps.map(func(lap: Array) -> String:
			return "%s %.1f s" % [lap[0], float(lap[1]) / 1000.0])))
	maker.queue_free()
	if changed:
		# What it made goes: the pages written so far, the tab they went to,
		# and the booklet's Save buttons, which would save another one.
		_booklet_out.finish(false)
		_booklet_out.queue_free()
		_booklet_out = null
		job.end()
		_bar.say(BOOKLET_CHANGED)
		return BOOKLET_CHANGED
	if job.cancelled or made.is_empty():
		_booklet_out.finish(false)
		job.end()
		var why: String = "Stopped drawing the booklet" if job.cancelled \
			else "Nothing to write instructions for"
		_bar.say(why)
		return why
	job.say("Opening the booklet…")
	job.count(0, 0)
	job.can_cancel = false
	var written: bool = _booklet_out.finish(true)
	var note: String
	if not to.is_empty():
		if not written:
			note = Download.NOT_WRITTEN % to
		else:
			SaveTo.wrote(to)
			note = "Wrote %s, %d steps" % [to, steps]
			# And a PDF of it beside it, which Show in folder then shows: the
			# web's booklet saves one, and the desktop saved only the page
			# (walk256 D9, 2026-10-25). A session's or a command line's
			# booklet, written where it was told, is the page alone.
			var pdf: String = ""
			var beside: String = to.get_basename() + ".pdf" if pdf_to.is_empty() else pdf_to
			if not given and not _booklet_writing and beside != to:
				job.say("Writing the PDF…")
				_booklet_writing = true
				var pages: int = await _pdf_file(to, beside)
				_booklet_writing = false
				if pages > 0:
					pdf = beside
					SaveTo.wrote(pdf)
					note += ", and as a PDF in %s%s" % [pdf, _pdf_missed]
			if show:
				note = _open_booklet(to, steps, _booklet_out, pdf)
			elif not pdf_to.is_empty():
				note = _booklet_pdf_said(pdf, pdf_to, steps)
	elif _booklet_out.shown and BookletTab.in_frame():
		note = Language.count(steps, "The booklet is ready, %d step", "The booklet is ready, %d steps") % steps
	elif _booklet_out.shown:
		note = "The booklet is open in a new tab, %d steps" % steps
	else:
		note = Download.give(_booklet_out.kept(), file_name, "text/html")
	# A picture behind the pages the model's file names and does not carry
	# is drawn as the page's colour, and said (BookletSheet.missing).
	if BookletSheet.of(_world).missing:
		note += "; the picture behind its pages is missing from the model's file: Page setup… chooses it again"
	job.end()
	_bar.say(note)
	return note


## The last booklet drawn, still there to be read (BookletOut).
var _booklet_out: Node = null
## Said when the model a booklet was drawn of changed while it drew: another
## opened over it, or an edit, an undo, a session's or a friend's change.
## Nothing of it is written.
const BOOKLET_CHANGED := "Instructions stopped: the model changed"
## Where the page a PDF the person asked for is read from is kept: theirs is
## the PDF, so the page is not put beside it (ux14).
const BOOKLET_PAGES := "user://booklets"


## What is said once the instructions asked for as a PDF are written: the
## PDF, opened in the reader the system has for one, or where it is.
func _booklet_pdf_said(pdf: String, wanted: String, steps: int) -> String:
	if pdf.is_empty():
		return "Could not write the PDF %s" % wanted
	if Later.script(&"BookletMaker").open_when_written and SaveTo.open(pdf):
		return "The instructions are saved as a PDF and open in your PDF reader, %d steps: %s%s" % [
			steps, pdf, _pdf_missed]
	return "The instructions are saved as a PDF, %d steps: %s%s" % [steps, pdf, _pdf_missed]


## BookletMaker.warm, its script compiled on a worker first, the frames
## going on.
func _warm_booklet() -> void:
	var maker: GDScript = await Later.script_in_background(&"BookletMaker", null)
	maker.warm(_world, _library, self)


## Save as PDF or Save pages as PNG, pressed in the booklet ([param kind]
## "pdf" or "png"): the booklet read again from itself, a page at a time,
## into a PDF (BookletPdf) or a zip of a PNG a page (BookletPng); Save as
## web page ("html-..."), [method _save_booklet_html]. On the
## desktop where the person chooses, asked as every export asks (SaveTo);
## on the web, a download. [param reply] is said back in the booklet.
func _save_booklet(kind: String, reply: Callable) -> void:
	reply.call(await save_booklet_as(kind))


func save_booklet_as(kind: String, to: String = "") -> String:
	if not is_instance_valid(_booklet_out) or _booklet_out.source() == null:
		return "The booklet is not there to save: make the instructions again"
	if _booklet_writing:
		return "Already saving the booklet…"
	if kind.begins_with("html"):
		return await _save_booklet_html(kind, to)
	if kind == "seller":
		return await _save_seller_pack(to)
	var pdf: bool = kind != "png"
	var name: String = _booklet_out.base_name() + (".pdf" if pdf else "_pages.zip")
	var web: bool = OS.has_feature("web")
	if to.is_empty() and not web:
		# The booklet is in the browser, in front of the window that asks.
		DisplayServer.window_move_to_foreground()
		to = await SaveTo.ask(name, "", "Save the instructions as a PDF" if pdf
			else "Save the instructions' pages as pictures")
		if to.is_empty():
			return "Not saved"
	_booklet_writing = true
	var started: int = Time.get_ticks_msec()
	var job: Working.Job = Working.begin("Writing the PDF…" if pdf else "Drawing the pages…")
	var written: String = to if not web else "user://" + name
	var part: String = written + ".part"
	var pages: int = -1
	var ok: bool = false
	# A frame for the window every few pages on the desktop; none on the
	# web, where the app's tab is out of view (BookletRead.read_all).
	var pace: int = 0 if web else 8
	_pdf_missed = ""
	# The type it is set in, fetched the first time on the web (WebPacks.FONTS).
	if web and not WebPacks.here(WebPacks.FONTS):
		job.say("Fetching the booklet's type…")
		await WebPacks.need(WebPacks.FONTS)
		job.say("Writing the PDF…" if pdf else "Drawing the pages…")
	if pdf and not web:
		pages = await _pdf_file(_booklet_out.source(), written)
		ok = pages > 0
	elif pdf:
		var read: RefCounted = Later.make(&"BookletRead")
		var out: RefCounted = Later.make(&"BookletPdf")
		if out.begin("", read):
			pages = await read.read_all(_booklet_out.source(), out.page, pace)
			var bytes: PackedByteArray = out.finish(read.title)
			ok = pages > 0 and out.ok()
			_pdf_missed = out.missed_said()
			if ok:
				JavaScriptBridge.download_buffer(bytes, name, "application/pdf")
	else:
		var drawer: Node = Later.make(&"BookletPng")
		add_child(drawer)
		pages = await drawer.write(_booklet_out.source(), part, _booklet_out.base_name(), pace)
		ok = pages > 0 and drawer.pages == pages
		drawer.queue_free()
		if web and ok:
			JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(part), name,
				"application/zip")
		elif not web:
			ok = _into_place(part, written, ok)
	job.end()
	_booklet_writing = false
	var seconds: float = (Time.get_ticks_msec() - started) / 1000.0
	if web:
		DirAccess.remove_absolute(part)
		var said: String = ("Downloaded %s, %d pages%s" % [name, pages, _pdf_missed]) if ok \
			else "Could not save the booklet"
		_bar.say(said)
		return said
	if not ok:
		_bar.say(Download.NOT_WRITTEN % written)
		return Download.NOT_WRITTEN % written
	SaveTo.wrote(written)
	var line: String = "Wrote %s, %d pages in %.1f s: %s%s" % [written.get_file(), pages, seconds,
		written, _pdf_missed]
	_bar.say(line)
	return line


## Save as web page, pressed in the booklet ([param kind] "html-" its layout,
## long or steps, and its look, light or dark): the booklet read again from
## itself into one long page, NAME_web.html, or a page a step in
## NAME_web.zip (BookletHtml). "_web" so the page is never saved over the
## booklet it was read from, whose name it would otherwise have.
func _save_booklet_html(kind: String, to: String) -> String:
	var words: PackedStringArray = kind.split("-")
	var layout: String = words[1] if words.size() > 1 and words[1] in ["long", "steps"] else "long"
	var theme: String = words[2] if words.size() > 2 and words[2] in ["light", "dark"] else "light"
	var long: bool = layout == "long"
	var name: String = _booklet_out.base_name() + ("_web.html" if long else "_web.zip")
	var web: bool = OS.has_feature("web")
	if to.is_empty() and not web:
		DisplayServer.window_move_to_foreground()
		to = await SaveTo.ask(name, "", "Save the instructions as a web page" if long
			else "Save the instructions as a web page a step")
		if to.is_empty():
			return "Not saved"
	_booklet_writing = true
	var job: Working.Job = Working.begin("Writing the web page…")
	var written: String = to if not web else "user://" + name
	var part: String = written + ".part"
	var writer: RefCounted = Later.make(&"BookletHtml")
	var steps: int = await writer.write(_booklet_out.source(), part, layout, theme, 0 if web else 8)
	var ok: bool = steps > 0
	if web:
		if ok:
			JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(part), name,
				"text/html" if long else "application/zip")
		DirAccess.remove_absolute(part)
	else:
		ok = _into_place(part, written, ok)
	job.end()
	_booklet_writing = false
	var said: String
	if not ok:
		said = "Could not save the booklet as a web page" if web else Download.NOT_WRITTEN % written
	elif web:
		said = "Downloaded %s, %d steps" % [name, steps]
	else:
		SaveTo.wrote(written)
		said = "Wrote %s, %d steps: %s" % [written.get_file(), steps, written]
	_bar.say(said)
	return said


var _booklet_writing: bool = false
## What the last PDF written said of the letters its type could not print
## (BookletPdf.missed_said), "" when none.
var _pdf_missed: String = ""


## The booklet's file [param from] read again a page at a time into a PDF
## at [param to] (BookletPdf), as NAME.part until it is whole, on a worker
## while the window goes on, its type and its scripts loaded there too. Here,
## with a frame every eight pages, the car's held one for 155 to 215 ms of
## its own in the 0.15.0 download (bookletwarm, 2026-11-04). Its pages; -1
## when it could not be written, and then nothing of it is left.
## Seller's pack for Rebrickable…, pressed in the Booklet's More on the
## desktop (booklet_to "seller"): where the pack goes asked first (SaveTo),
## then the booklet drawn into the app's own folder (BOOKLET_PAGES), no
## browser opened, and the pack written from it ([method _save_seller_pack]).
## One press for what Studio takes three exports and a screenshot to make.
## [param to] for a probe or a session, where no dialog asks.
func seller_pack(to: String = "") -> String:
	if to.is_empty():
		to = await SaveTo.ask(SubmodelFile.titled(_bar.model_name(), "_rebrickable.zip"), "",
			"Save the seller's pack: the instructions as a PDF, the Rebrickable parts list and a cover")
		if to.is_empty():
			return "Not saved"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BOOKLET_PAGES))
	var page: String = ProjectSettings.globalize_path(BOOKLET_PAGES).path_join(
		to.get_file().get_basename() + ".html")
	var made: String = await _export_booklet(page)
	if not made.begins_with("Wrote ") or not is_instance_valid(_booklet_out) \
			or _booklet_out.source() == null:
		return made
	return await save_booklet_as("seller", to)


## The cover picture's dots an inch in the seller's pack: a listing's picture,
## not a print (1,589 x 1,175 px for the booklet's own page).
const SELLER_COVER_DPI := 150.0


## The seller's pack, from the booklet as drawn: one zip of what Rebrickable
## asks of instructions sold there (its MOC upload: a PDF of the
## instructions, a parts list its import reads, a picture). NAME.pdf, read
## from the booklet page by page as Save as PDF reads it (BookletPdf); its
## first page, the cover, drawn as Save pages as PNG draws a page
## (BookletPng) into NAME_cover.png in the same pass; NAME_rebrickable.csv,
## the model's parts as Rebrickable's import reads them (ShopLists
## .rebrickable_csv); and NAME_check.txt, when there is anything to check
## before the list is uploaded: a lot left off it, one listed in the colour
## it stands in as, a printed part numbered as LDraw numbers it. On the
## desktop where the person chose ([param to]); on the web, a download.
func _save_seller_pack(to: String) -> String:
	var stem: String = _booklet_out.base_name().trim_suffix("_rebrickable").trim_suffix("_instructions")
	var name: String = stem + "_rebrickable.zip"
	var web: bool = OS.has_feature("web")
	if to.is_empty() and not web:
		to = await SaveTo.ask(name, "", "Save the seller's pack for Rebrickable")
		if to.is_empty():
			return "Not saved"
	_booklet_writing = true
	var started: int = Time.get_ticks_msec()
	var job: Working.Job = Working.begin("Writing the seller's pack…")
	var written: String = to if not web else "user://" + name
	var part: String = written + ".part"
	if web and not WebPacks.here(WebPacks.FONTS):
		job.say("Fetching the booklet's type…")
		await WebPacks.need(WebPacks.FONTS)
		job.say("Writing the seller's pack…")
	var read: RefCounted = Later.make(&"BookletRead")
	var pdf: RefCounted = Later.make(&"BookletPdf")
	var drawer: Node = Later.make(&"BookletPng")
	add_child(drawer)
	# Each page into the PDF, and the first drawn as the cover as it goes by.
	var cover: Array = [null]
	var pages: int = -1
	if pdf.begin("", read):
		pages = await read.read_all(_booklet_out.source(), func(page: RefCounted) -> void:
			if cover[0] == null:
				cover[0] = drawer.one_page_png(page, SELLER_COVER_DPI / 25.4)
			pdf.page(page), 0 if web else 8)
	var bytes: PackedByteArray = pdf.finish(read.title) if pages > 0 else PackedByteArray()
	_pdf_missed = pdf.missed_said()
	drawer.done()
	drawer.queue_free()
	var stock: Inventory = Inventory.of(_world, _library, _store.scenery)
	var listed: Dictionary = ShopLists.rebrickable_csv(stock)
	var check: String = ShopLists.rebrickable_check(stock)
	var drawn: bool = cover[0] is PackedByteArray and not (cover[0] as PackedByteArray).is_empty()
	var files: Array = [[stem + ".pdf", bytes]]
	if drawn:
		files.append([stem + "_cover.png", cover[0]])
	files.append([stem + "_rebrickable.csv", str(listed["text"]).to_utf8_buffer()])
	if not check.is_empty():
		files.append([stem + "_check.txt", check.to_utf8_buffer()])
	var ok: bool = pages > 0 and pdf.ok() and drawn
	var zip := ZIPPacker.new()
	if ok and zip.open(part) == OK:
		for file: Array in files:
			zip.start_file(str(file[0]))
			zip.write_file(file[1])
			zip.close_file()
		zip.close()
	else:
		ok = false
	if web and ok:
		JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(part), name, "application/zip")
		DirAccess.remove_absolute(part)
	elif not web:
		ok = _into_place(part, written, ok)
	job.end()
	_booklet_writing = false
	if not ok:
		var failed: String = "Could not write the seller's pack" if web else Download.NOT_WRITTEN % written
		_bar.say(failed)
		return failed
	var lots: int = int(listed["lots"])
	var said: String = "%s: the instructions as a PDF, %d pages; the Rebrickable parts list, %s; and a cover picture" % [
		("Downloaded " + name) if web else ("Wrote " + written.get_file()), pages,
		Language.count(lots, "%d lot", "%d lots") % lots]
	if not check.is_empty():
		said += "; %s_check.txt says what to look at before uploading the list" % stem
	if not web:
		SaveTo.wrote(written)
		said += " (%.1f s): %s" % [(Time.get_ticks_msec() - started) / 1000.0, written]
	said += _pdf_missed
	_bar.say(said)
	return said


func _pdf_file(from: String, to: String) -> int:
	# The type, fetched the first time on the web, before a worker reads it.
	await WebPacks.need(WebPacks.FONTS)
	var read: RefCounted = (await Later.script_in_background(&"BookletRead", null)).new()
	var out: RefCounted = (await Later.script_in_background(&"BookletPdf", null)).new()
	var part: String = to + ".part"
	var task: int = WorkerTasks.add(func() -> void:
		if out.begin(part, read):
			read.read_file(from, out.page)
			out.finish(read.title), false, "booklet pdf")
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerTasks.collect(task)
	var pages: int = out.pages
	_pdf_missed = out.missed_said()
	return pages if _into_place(part, to, pages > 0 and out.ok()) else -1


## [param part] made [param to], over any file there, when it is whole
## ([param whole]); taken away when it is not. Whether [param to] is it.
static func _into_place(part: String, to: String, whole: bool) -> bool:
	if whole:
		if FileAccess.file_exists(to):
			DirAccess.remove_absolute(to)
		if DirAccess.rename_absolute(part, to) == OK:
			return true
	DirAccess.remove_absolute(part)
	return false


## The line to say once the booklet written to [param path] is whole: that
## it is open in the person's browser (it was opened on its first page,
## [param out], or is now, from the file), first, as a long path can run
## off the bar's end; then the file, or the PDF beside it ([param pdf],
## when it was written), with Show in folder beside it (StatusBar). walk180
## pressed Instructions three times on a desktop with no browser, and
## nothing happened (2026-10-23).
func _open_booklet(path: String, steps: int, out: Node, pdf: String = "") -> String:
	if out.shown or out.url().is_empty() and SaveTo.open(path):
		if not pdf.is_empty():
			return "The booklet is open in your browser, %d steps, and saved beside it as a PDF: %s" \
				% [steps, pdf]
		return "The booklet is open in your browser, %d steps: %s" % [steps, path]
	return "No browser could open the booklet: it is saved in %s, %d steps%s" % [path, steps,
		(", and as a PDF in %s" % pdf) if not pdf.is_empty() else ""]


## Every brick but those in the sub-assembly at [param path]: what a list or a
## booklet of it alone leaves out.
func _outside_of(path: String) -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if path.is_empty() or not Assemblies.within(Assemblies.path_of(brick), path):
			out[brick.id] = true
	return out


## The Brickify panel's Booklet: the build's own booklet, its steps a course
## at a time (BrickifySteps), whatever else is on the baseplate.
func _brickify_booklet(path: String, title: String) -> void:
	if _booklet_busy():
		_brickify.tell("already drawing the booklet…")
		return
	if OS.has_feature("web"):
		BookletTab.open()
	var skip: Dictionary = _outside_of(path)
	skip.merge(_store.scenery)
	_brickify.tell(await _export_booklet("", null, skip, title))


## The Instructions button, on the toolbar and on the timeline.
func _booklet_wanted() -> void:
	if _booklet_busy():
		_bar.say("Already drawing the booklet…")
		return
	# A shared model's booklet is of the model as it was built.
	if _share_view != null and _share_view.played:
		_play_reset()
	if not OS.has_feature("web"):
		await _export_booklet()
		return
	if BookletTab.tab_asked():
		await booklet_to("tab")
		return
	# Printed from a tab opened at once, in the press (a browser opens one only
	# in answer to a click), its pages put in as each is drawn: the cover first,
	# read while the rest come, and the browser's print asked for once it is
	# whole. Drawn out of sight into a frame of the window's page, the corner
	# shop's Print showed a 12 px bar for minutes and no tab (uxaudit7 #5). The
	# tab is the booklet's own pages, the app's mark on them (uxaudit5 #1).
	# A browser that blocks the tab has it drawn into the frame, as before.
	BookletTab.open()
	var in_tab: bool = BookletTab.is_open()
	if not in_tab:
		BookletTab.open_frame()
	var made: String = await _export_booklet()
	if is_instance_valid(_booklet_out) and _booklet_out.shown and made != BOOKLET_CHANGED:
		if in_tab:
			BookletTab.print_tab()
		else:
			BookletTab.print_frame()


## Whether a booklet is being drawn (BookletMaker.busy), or its bar is up
## and what draws it is being made, without loading what draws one.
static func _booklet_busy() -> bool:
	return _booklet_starting or Later.loaded(&"BookletMaker") and Later.script(&"BookletMaker").busy


static var _booklet_starting: bool = false


## What was built, without the baseplate it was built on. Falls back to
## everything when the model *is* scenery, so a picture of a bare plate
## still gets framed rather than pointing at nothing.
## What the camera keeps in view (CadCamera.bounds): [method _built_bounds],
## worked out again only when the world has changed since. It reads every
## part, and the camera asks at each gesture's start: on Orthanc a turn's
## first frame paid all 10,101 parts each time.
var _camera_box_was: Array = []
var _camera_box_kept: AABB = AABB()


func _camera_box() -> AABB:
	var now: Array = [_world.revision, _world.brick_count(), _store.scenery.size()]
	if now != _camera_box_was:
		_camera_box_was = now
		_camera_box_kept = _built_bounds()
	return _camera_box_kept


func _built_bounds() -> AABB:
	var bounds: AABB = _model_bounds()
	# And where the parts on their way go (a browser fetches them as the model
	# opens): framed on those landed alone, the corner shop opened on a
	# close-up of the one wall whose parts had come (uxaudit5 item 8).
	var coming: AABB = _store.awaited_box() if _store != null else AABB()
	if coming.size.length_squared() > 0.0:
		bounds = coming if bounds.size.length_squared() <= 0.0 else bounds.merge(coming)
	if bounds.size.length_squared() > 0.0:
		return bounds
	# Everything, including the scenery, when nothing has been built —
	# a box round nothing frames nothing, and the baseplate is at least
	# somewhere to stand. Not _built_bounds(), which is this function.
	# With no baseplate, the ground the floor covers.
	var everything: AABB = _world.model_bounds()
	if everything.size.length_squared() <= 0.0 and _floor != null \
			and _floor.area.size.length_squared() > 0.0:
		return AABB(_floor.area.position, _floor.area.size + Vector3(0.0, BrickLattice.BRICK, 0.0))
	return everything


## View > Viewpoint > Default view (0): the view the app opens on, turned to its usual
## angle and framed on what is built, the baseplate when nothing is. It
## turned the camera alone and kept the focus and the zoom, so a view lost
## in empty space stayed lost and only Fit found the model (walk180 A2);
## Studio's Home frames the build area.
func default_view() -> void:
	_camera.set_view("default")
	_camera.frame(_built_bounds())


## Lay the chosen picture out in plates: the crop drawn, in the colours
## chosen, each run of a colour in the largest plate it fills unless the
## person asked for a 1 x 1 a stud (Mosaic.make).
##
## The mosaic replaces whatever was there, because a picture is a whole
## model rather than an addition to one — and it goes through the
## ordinary placement path, so it is undoable, saveable, counted by the
## parts list and walked by the booklet like anything else.
func _build_mosaic(options: Mosaic.Options) -> void:
	if _mosaic_source == null:
		return
	# Laid as the intent that asked for it, past its waits (Builder.carry):
	# in another model opened meanwhile nothing of it runs.
	var by: Builder.Intent = Builder.carry()
	_bar.say("Laying it out…")
	await get_tree().process_frame

	# What the dialog worked out for these choices, rather than the same
	# picture worked out again.
	var laid: Mosaic.Laid = _mosaic_made.current_classic() if _mosaic_made != null else null
	if laid == null:
		laid = Mosaic.make(_mosaic_source, options, _library)
	if laid.plates.is_empty():
		_bar.say("Nothing to lay out")
		return
	# On the web the larger plates may be fetched rather than shipped.
	await Mosaic.fetch(laid, _library)
	Builder.by(by, _lay_mosaic.bind(laid))


## [param laid] put down in place of the model.
func _lay_mosaic(laid: Mosaic.Laid) -> void:
	_edit("clear", _world.clear)
	_builder.lattice.clear()
	_builder.forget_history()
	if _assistant_made != null:
		_assistant_made.forget_built()
	_store.scenery.clear()

	var placed: PackedInt64Array = Mosaic.put_down(laid, _world, _builder, _library)

	_on_a_floor_of_its_own()
	_camera.frame(_built_bounds(), 1.1)
	_camera.set_view("top")
	_on_model_changed()
	_bar.say(Keymap.filled("%d plates — press {parts_list} for what to buy") % placed.size())


## A picture laid in plates is a whole model on its own panels, with nothing
## under it: its floor is none, or the next edit would lay a baseplate under
## the picture (FloorLayer.is_stale). Not a step of the history, which the
## picture replaced.
func _on_a_floor_of_its_own() -> void:
	var none: ModelFloor = _store.model_floor.copy()
	none.kind = ModelFloor.NONE
	_store.model_floor = none
	_lay_baseplate()


## The picture dialog's size: room for the Art mode's picture, its
## switches and what it comes to.
const MOSAIC_WIDE := 440.0
const MOSAIC_TALL := 720.0


## Lay the chosen picture out as a LEGO Art set lays one (MosaicArt): its
## panels joined underneath, its elements chosen region by region. Like the
## classic mosaic it replaces what was there, through the ordinary placement
## path, each panel its own sub-assembly so the booklet builds a panel at a
## time.
func _build_art(options: RefCounted) -> void:
	if _mosaic_source == null:
		return
	# Laid as the intent that asked for it, past its waits (Builder.carry):
	# in another model opened meanwhile nothing of it runs.
	var by: Builder.Intent = Builder.carry()
	var job: Working.Job = Working.begin("Laying the picture out as Brick Art…")
	await job.shown()
	var art: RefCounted = _mosaic_made.current_art() if _mosaic_made != null else null
	if art == null:
		art = Later.script(&"MosaicArt").make(_mosaic_source, options, _library)
	if art.placements.is_empty():
		job.end()
		_bar.say("Nothing to lay out")
		return
	# On the web most of these parts are fetched rather than shipped. Those
	# shipped are read a kind at a time first, the frame given back between:
	# read in one go they and the first parts put down were one frame of
	# 377 ms in a browser (progress_check, 2026-10-15).
	job.say("Fetching the parts…")
	var kinds: Dictionary = {}
	for placement: RefCounted in art.placements:
		kinds[placement.part] = true
	for part_id: String in kinds:
		if job.due():
			await job.next()
		_library.mesh_for(part_id)
	await _assistant._ensure_parts(art.model())
	await job.next()
	# Its own clear moves its model on with it, and the slices land as it
	# (MosaicArt.put_down_paced carries it). Another model opened meanwhile:
	# nothing of it lands, and nothing is checked or kept on that one.
	await Builder.by_wait(by, _lay_art.bind(art, job))
	job.say("Checking it holds together…")
	job.count(0, 0)
	# Looked at and checked in a frame of its own, not the last slice's.
	await job.next()
	await Builder.by_wait(by, _art_laid.bind(art))
	job.end()


## [param art] put down in place of the model, a slice a frame, counted on
## [param job].
func _lay_art(art: RefCounted, job: Working.Job) -> void:
	_edit("clear", _world.clear)
	_builder.lattice.clear()
	_builder.forget_history()
	_assistant.forget_built()
	_store.scenery.clear()
	job.say("Putting down %s parts…" % Working.comma(art.placements.size()))
	await Later.script(&"MosaicArt").put_down_paced(art, _world, _builder, _assistant, job)


## The mosaic dialog's Design with Claude: the picture handed to the
## assistant, which plans it with make_art in whichever way the person
## designs — their key, or their own Claude on this machine.
func _design_art_with_claude(said: String) -> void:
	if _mosaic_source == null or not _shell.assistant_shown:
		return
	_assistant.art_source = _mosaic_source
	_chat_dock.set_open(true)
	var why: String = _chat.ask(Later.script(&"MosaicDialog").art_brief(said,
		_mosaic.chosen_panels()))
	if not why.is_empty():
		_bar.say(why)


## What the last picture laid in LEGO Art came to, checked: its parts, its
## panels and how many pieces it is, for the status line and for
## tools/web/art_flow.mjs (window.brickworksState.art).
var _art_said: Dictionary = {}


## A picture laid in LEGO Art, by the dialog's Build or by make_art: looked
## at, then checked as a design is, so the line says whether it is one piece.
func _art_laid(art: RefCounted) -> void:
	_on_a_floor_of_its_own()
	if _shell != null:
		_shell.assemblies.changed.emit()
	_camera.frame(_built_bounds(), 1.1)
	var raised: bool = false
	for plates: int in art.plan.relief:
		raised = raised or plates > 0
	_camera.set_view("isometric" if raised else "top")
	_on_model_changed()
	_art_said = {"parts": art.placements.size(), "panels": [art.panels.x, art.panels.y],
		"pieces": 0, "ok": false}
	_bar.say("%s parts on %d × %d panels — checking it holds together…" % [
		Working.comma(art.placements.size()), art.panels.x, art.panels.y])
	# Looked at, then checked, a frame each: together they were one of
	# 171 ms on the desktop.
	await get_tree().process_frame
	var report: Dictionary = await _assistant._checked(art.model(), true)
	_art_said["pieces"] = int(report.get("pieces", 0))
	_art_said["ok"] = bool(report.get("ok", false))
	_bar.say(Keymap.filled("%s parts on %d × %d panels, %s — press {parts_list} for what to buy") % [
		Working.comma(art.placements.size()), art.panels.x, art.panels.y,
		"one piece" if _art_said["pieces"] == 1 and _art_said["ok"]
		else str(report.get("summary", ""))])


## Width below which the two panels cannot both sit beside the model.
## Their design widths plus something worth looking at between them. The
## frame's fixed zones hold from a window 1024 across (docs/STUDIO_LAYOUT.md):
## at 1040 a browser's 1024 x 768 was drawn at a phone's scale, 720 units
## across, and the tool bar and the panels ran off the page (uxaudit2).
const ROOMY := 1024.0
## The share of the window's width the model keeps beside one column where
## the columns take turns, one beside the model at a time
## (tools/web/fit_check.mjs asks it of a laptop's window: at 1100 x 700 the
## panels once left no room to build).
const MODEL_SHARE := 0.6
## Both columns, the bin and the right-hand one, show at once where both fit
## with the model keeping half the window: from about 1350 points across at
## the interface's own size, a 1366 x 768 laptop's. Studio keeps its parts down the left and what is
## selected on the right at once; held to 60% instead, the columns took
## turns up to a window about twice as wide as it is tall, and the assistant
## folded the bin at 1920 x 1080 (docs/APP_UX.md A10). With the bin 6
## across beside the right-hand column the model had 41% of 1400 x 900, so
## the bin gives the right-hand column its room: four across at 1400 x 900
## while it is open, back when it folds.
const BOTH_SHARE := 0.5
## And where both fit, the share the model keeps while the right-hand column
## is folded: the bin seven across at 1400 x 900, 42 parts in sight.
const WIDE_SHARE := 0.55
## A tile in the parts bin and the gap after it, in the interface's units
## (PartsBin._make_cell, _tiles_across), and what the bin's column takes
## round its tiles: its margins and the scroll bar.
const TILE_PITCH := 78.0
const BIN_EDGES := 30.0
## The fewest tiles across the bin's column is given, as it had at 336.
const LEAST_ACROSS := 4
## The right-hand column's width, which the assistant's panel needs.
const SIDE_WIDE := 340.0

## How the window shares its width out: "wide" (both columns, as they
## were left), "turns" (one column at a time: opening one folds the
## other) or "drawers" (a phone: both start folded, and each opens over
## most of the screen).
var _columns: String = ""
## Set while the window, not a person, opens and folds the columns: what
## it does is not the person's layout to keep.
var _arranging: bool = false
## Under the frame where the columns take turns: the left panel folded for
## the inspector or the assistant, to come back when that folds.
var _frame_folded_left: bool = false


## Settings, Assistant (AI): the assistant in the window, or nothing of it
## anywhere: its rail and column, Ask Claude in Edit and on a part, View,
## Assistant and Tools, Claude connector, Design with Claude in Brick Art,
## Claude in Account, its card in the tour. The connector goes off with it
## and nothing switches it on again until the assistant is back, which
## puts it back as it was. Kept on this device (ShellPrefs.assistant_shown).
## Turned on, its column opens: it was asked for.
func set_assistant(on: bool) -> void:
	# In a browser, the site's choice too (ShellPrefs.choose_assistant).
	ShellPrefs.choose_assistant("on" if on else "off")
	ShellPrefs.put("assistant_offered", true)
	if _offer != null:
		_offer.visible = false
	_shell.set_assistant(on)
	if _mosaic_made != null:
		_mosaic_made.show_claude(on)
	_account_panel.show_claude(on)
	# Off, the connector made as the window was built is held without
	# making the panel for it.
	if on or _connector_made != null:
		(_connector if on else _connector_made).hold(not on)
	if on and _account.signed_in():
		_connector.resume()
	_chat_dock.visible = on
	if not on:
		_arranging = true
		_chat_dock.set_open(false, false)
		_arranging = false
	_columns = ""
	_fit_panels()
	if on and _columns != "drawers":
		_chat_dock.set_open(true)


## The first visit, which builds by hand: one button along the top of the
## model, "Show the assistant", once and never again. One press does what
## Settings, Assistant does: on, remembered, its column open. Someone who
## came for the assistant or the connector reaches it in one step, and the
## × closes it for someone who did not.
func _offer_assistant(notes: Control) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_offer_show = Button.new()
	_offer_show.text = "Show the assistant"
	_offer_show.focus_mode = Control.FOCUS_NONE
	_offer_show.add_theme_font_size_override("font_size", 12)
	_offer_show.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# Shown, as it says: where the columns are drawers (a phone), turning it
	# on leaves its drawer folded, and the button did nothing to be seen.
	_offer_show.pressed.connect(func() -> void:
		set_assistant(true)
		_chat_dock.set_open(true))
	row.add_child(_offer_show)
	_offer_close = Button.new()
	_offer_close.text = "×"
	_offer_close.flat = true
	_offer_close.tooltip_text = "Not now"
	_offer_close.focus_mode = Control.FOCUS_NONE
	_offer_close.add_theme_font_size_override("font_size", 14)
	_offer_close.pressed.connect(func() -> void: _offer.visible = false)
	row.add_child(_offer_close)
	if _phone == null:
		# Drawn as a button: the engine's own on this strip read as a label.
		for state: String in ["normal", "hover", "pressed"]:
			var face := StyleBoxFlat.new()
			face.bg_color = Color(Look.ACCENT, {"normal": 0.16, "hover": 0.3, "pressed": 0.4}[state])
			face.border_color = Color(Look.ACCENT, 0.7)
			face.set_border_width_all(1)
			face.set_corner_radius_all(4)
			face.content_margin_left = 12
			face.content_margin_right = 12
			face.content_margin_top = 2
			face.content_margin_bottom = 3
			_offer_show.add_theme_stylebox_override(state, face)
		row.add_theme_constant_override("separation", 8)
		_offer = row
		_offer.set_meta(&"notice_title", "Assistant")
		_offer.visible = false
		notes.add_child(_offer)
	else:
		# On touch one chip, its border round its words and its ×, as the
		# challenge's line holds its own: a border round the words alone
		# left the × outside it, loose beside the next chip (the lead's look
		# at 390, phonechrome after2). Fingertip tall, as that line is.
		var chip := PanelContainer.new()
		var face := StyleBoxFlat.new()
		face.bg_color = Color(Look.ACCENT, 0.16)
		face.border_color = Color(Look.ACCENT, 0.7)
		face.set_border_width_all(1)
		face.set_corner_radius_all(8)
		face.content_margin_left = 6
		face.content_margin_right = 6
		face.content_margin_top = 0
		face.content_margin_bottom = 0
		chip.add_theme_stylebox_override("panel", face)
		_offer_show.flat = true
		row.add_theme_constant_override("separation", 4)
		chip.add_child(row)
		_offer = chip
		# Its folded line's words in Simple on a phone (SimpleLayer.NOTICE_TITLE).
		_offer.set_meta(&"notice_title", "Assistant")
		_offer.visible = false
		_make_chips(notes)
		_chips_row.add_child(_offer)
		_offer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_offer.visibility_changed.connect(_lay_chips_soon)
	var first_visit: bool = str(ShellPrefs.value("assistant")).is_empty() \
		and not ShellPrefs.assistant_shown() \
		and not bool(ShellPrefs.value("assistant_offered"))
	# Never put up for a person (docs/NEXTGEN.md 6: AI is opt-in and quiet,
	# no AI button in the person's face; the lead, 12-06): the assistant is
	# turned on in Settings or Tools, and once on it has its column. The line
	# stays made for the notice strip's chip layout checks (phonechrome),
	# which put it up for themselves, until the notices move to toasts.
	if first_visit and _viewing.is_empty() and _copying.is_empty() and offer_for_probe:
		_offer.visible = true
		ShellPrefs.put("assistant_offered", true)


## On touch, the strip's chips in one row (phonechrome): the first visit's
## offer and the challenge's line, each a few words and a ×. Stacked, the
## two took 95 of an iPhone's 664 points over the model, and at 390 the
## challenge's was cut to "Microscale · …", which could not be read. So
## they share a row, each said in full on one line, or on two where one
## leaves no room; where even two leave none, one chip says how many there
## are and opens them under it. The strip is a fingertip and a hair tall:
## a chip is Phone.TARGET, and the strip's margins 1.5 points a side.
func _make_chips(notes: Control) -> void:
	_chips = VBoxContainer.new()
	_chips.name = "notice_chips"
	_chips.visible = false
	_chips.add_theme_constant_override("separation", 0)
	notes.add_child(_chips)
	_chips_count = Button.new()
	_chips_count.name = "notices_count"
	_chips_count.focus_mode = Control.FOCUS_NONE
	_chips_count.visible = false
	_chips_count.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# The theme's Chip, from the strip's theme of the moment: it was white
	# at 8% on the strip, which a light strip did not show (themefaces).
	_chips_count.theme_type_variation = &"Chip"
	_chips_count.pressed.connect(func() -> void:
		_chips_open = not _chips_open
		_lay_chips())
	_chips.add_child(_chips_count)
	# A plain box: stacked (a chip opened, the count's list) it turns
	# upright, which an HBoxContainer refuses.
	_chips_row = BoxContainer.new()
	_chips_row.name = "notice_chips_row"
	_chips_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var holder := ChipsRoom.new()
	holder.name = "notice_chips_room"
	holder.add_child(_chips_row)
	_chips.add_child(holder)
	get_viewport().size_changed.connect(_lay_chips_soon)
	# A tablet's strip is kept in the model's room by its margins
	# (PhoneShell._lay_beside), and is as wide as the column the model is in,
	# which a tablet's drawer down the left takes from: the row's room
	# changes with both.
	_notices.minimum_size_changed.connect(_lay_chips_soon)
	_notices.resized.connect(_lay_chips_soon)


## The row of chips' holder: as wide as the strip it is in, never wider for
## what it holds, so the strip is the width its column gives it and the row
## is laid out to that ([method _lay_chips]). A row too wide for its strip
## widened the strip, the model's column and the window's layout with it, and
## put its last chip's × past the window's edge (challenge768: at 768 points
## with the model tree open, 746 to 791).
class ChipsRoom extends Container:
	func _get_minimum_size() -> Vector2:
		var tall: float = 0.0
		for child: Node in get_children():
			var held := child as Control
			if held != null and held.visible:
				tall = maxf(tall, held.get_combined_minimum_size().y)
		return Vector2(0.0, tall)

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		for child: Node in get_children():
			var held := child as Control
			if held != null and held.visible:
				fit_child_in_rect(held, Rect2(Vector2.ZERO, size))


var _chips_soon: bool = false


func _lay_chips_soon() -> void:
	if _chips != null and not _chips_soon:
		_chips_soon = true
		_lay_chips.call_deferred()


## Whether the model is framed clear of a chip opened over it (the challenge's
## rules), to be framed back into the whole room when it shuts.
var _chip_framed: bool = false


## On touch the challenge's line opens its rules in place, down over the
## model's top: at 390 x 844 the house framed as it opened lay 80 points under
## them, its roof hidden while its rules were ticked on it (apphunt3). The
## framing keeps clear of the strip as it stood (CadCamera.over), and a strip
## grown afterwards was never heard. So, laid out with a chip open, the model
## is framed again into the room under the strip, when the strip lies over
## it; shut, framed back into the whole room. Once the strip has its height.
func _frame_for_chips_soon(open: bool) -> void:
	if open == _chip_framed and not open:
		return
	await get_tree().process_frame
	if not is_instance_valid(_chips) or _camera == null or _world == null:
		return
	open = open and _chips.visible
	var box: AABB = _built_bounds()
	if box.size.length_squared() <= 0.0:
		_chip_framed = false
		return
	if not open:
		if _chip_framed:
			_chip_framed = false
			_camera.frame(box)
		return
	var room: Rect2 = _model_rect()
	var strip := Rect2(room.position, Vector2(room.size.x, _chips.get_global_rect().end.y - room.position.y))
	if strip.size.y <= 0.0 or strip.size.y >= room.size.y * 0.6:
		return
	var drawn := Rect2(_camera.unproject_position(box.get_endpoint(0)), Vector2.ZERO)
	for n: int in range(1, 8):
		drawn = drawn.expand(_camera.unproject_position(box.get_endpoint(n)))
	if not strip.intersects(drawn):
		return
	var was: Callable = _camera.over
	_camera.over = func() -> Array: return [strip]
	_camera.frame(box)
	_camera.over = was
	_chip_framed = true


## The chips laid out for the room the strip has: each in full in one row
## on one line, else on two, else one chip with a count. Laid out again only
## when what they say, which show, the room or the language changes.
func _lay_chips() -> void:
	_chips_soon = false
	if _chips == null or not is_instance_valid(_chips):
		return
	var shown: Array[Control] = []
	for chip: Node in _chips_row.get_children():
		if (chip as Control).visible:
			shown.append(chip as Control)
	var per_point: float = Phone.per_point(get_viewport())
	var room: float = _chips_room()
	var key: Array = [roundf(room), _chips_open, TranslationServer.get_locale(), per_point]
	for chip: Control in shown:
		key.append(_chip_words(chip))
		key.append(_chip_open(chip))
	if key == _chips_key and _chips.visible == not shown.is_empty():
		return
	_chips_key = key
	# The strip's room above and below is its theme role's (FrameNotices),
	# never set here: its box is the theme's, shared, and a change to it
	# would be every theme's.
	_chips.visible = not shown.is_empty()
	_chips_how = ""
	# The model framed clear of a chip opened over it, and back as it shuts.
	_frame_for_chips_soon(shown.any(_chip_open))
	if shown.is_empty():
		return
	_for_a_finger(_chips)
	_chips_row.add_theme_constant_override("separation", roundi(8.0 * per_point))
	_chips_count.visible = false
	_chips_row.visible = true
	_chips_how = "row"
	# A chip opened (the challenge's rules) is as wide as the strip: the
	# others go over and under it.
	var stacked: bool = shown.any(_chip_open)
	_chips_row.vertical = stacked
	if not stacked:
		for lines: int in [1, 2]:
			for chip: Control in shown:
				_chip_lines(chip, lines)
			_chips_lines = lines
			if _chips_row.get_combined_minimum_size().x <= room:
				return
		if shown.size() > 1:
			_chips_how = "count"
			_chips_count.text = "%d notices" % shown.size()
			_chips_count.accessibility_description = "open" if _chips_open else "folded"
			_chips_count.visible = true
			_chips_row.visible = _chips_open
			_chips_row.vertical = true
	# One under another, or the one alone: each on as few lines as its room
	# takes. One alone was left on two lines however wide they were: the
	# longest title a challenge can have ran past a phone's edge.
	_chips_lines = 1
	for chip: Control in shown:
		_chips_lines = maxi(_chips_lines, _fit_chip(chip, room))


## [param chip] on as few lines as leave it no wider than [param room], up to
## three; on three, wider still (one word longer than the room), its words
## cut to the room: the challenge's name, never its days left. Gives the
## lines it took.
func _fit_chip(chip: Control, room: float) -> int:
	for lines: int in [1, 2, 3]:
		_chip_lines(chip, lines)
		if chip.get_combined_minimum_size().x <= room:
			return lines
	_chip_lines(chip, 3, room)
	return 3


## The strip's own width inside its margins, less a gutter. The strip is in
## the model's column, so a tablet's drawer down the left (the model tree's,
## the properties') takes from it, and its margins keep it in the model's
## room beside a panel over it (PhoneShell._lay_beside). It was the window's
## width less the margins: at 768 beside the drawer the strip began at 407
## and the line's x ended at 791, past the window (challenge768, rel-m369's
## dialogs_768). The row never widens the strip
## (ChipsRoom), so this is the room the column gives it; hidden, the
## column's own.
func _chips_room() -> float:
	var across: float = _notices.size.x
	var column: Control = _notices.get_parent() as Control
	if not _notices.visible and column != null:
		across = column.size.x
	var strip: StyleBox = _notices.get_theme_stylebox("panel")
	if strip != null:
		across -= strip.get_margin(SIDE_LEFT) + strip.get_margin(SIDE_RIGHT)
	return across - Phone.px(get_viewport(), 16.0)


## What a chip says, whole, in English.
func _chip_words(chip: Control) -> String:
	if chip == _offer:
		return "Show the assistant"
	return str(chip.call("full_words")) if chip.has_method("full_words") else ""


## Whether a chip is opened past its line (the challenge's rules).
func _chip_open(chip: Control) -> bool:
	return chip != _offer and bool(chip.get("open_rules"))


## A chip's words on [param lines] lines, said in full, or, given [param most],
## cut until the chip is no wider than that (the challenge's line's name).
func _chip_lines(chip: Control, lines: int, most: float = 0.0) -> void:
	if chip != _offer:
		if chip.has_method("set_lines"):
			chip.call("set_lines", lines, most)
		return
	var english: String = _chip_words(chip)
	if lines <= 1:
		_offer_show.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
		_offer_show.text = english
	else:
		# Folded in the language it is drawn in, and drawn as it is.
		_offer_show.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_offer_show.text = Phone.fold_words(String(TranslationServer.translate(english)),
			_offer_show.get_theme_font("font"), _offer_show.get_theme_font_size("font_size"), lines)
	# As wide as its words now are: folded to two lines at 390, the button
	# kept its one-line width (242 units in a chip of 222) and its border
	# ran under the ×, which then sat on "Show the".
	_offer_show.reset_size()


## What the row of chips came to (phonechrome_probe, tools/web/phonechrome_flow.mjs).
func chips_state() -> Dictionary:
	if _chips == null:
		return {}
	var per_point: float = Phone.per_point(get_viewport())
	var said: Array = []
	for chip: Node in _chips_row.get_children():
		if (chip as Control).is_visible_in_tree():
			var words: Button = _offer_show if chip == _offer else chip.get("_toggle") as Button
			said.append(words.text if words != null else "")
	return {"how": _chips_how, "lines": _chips_lines, "open": _chips_open,
		"count": _chips_count.text if _chips_count.visible else "",
		"said": said, "strip_points": _notices.size.y / per_point if _notices.is_visible_in_tree() else 0.0}


func _notification(what: int) -> void:
	# Another language: the chips' words folded again in it.
	if what == NOTIFICATION_TRANSLATION_CHANGED and _chips != null:
		_chips_key = []
		_lay_chips_soon()
	# The window in front last is the one a second start hands its file to.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		DeskHandoff.in_front()


## /app?assistant=on (or =off): the assistant turned on, and remembered,
## before anything is built, so a link from the site or the connector's
## words reaches it in one step; on, its column is open in a window of any
## width but a phone's. The parameter is then taken off the address, so a
## reload or a bookmark is the app's own address. --assistant=on on the
## desktop.
func _assistant_from_address() -> void:
	var asked: String = _argument("--assistant")
	if not asked in ["on", "off"]:
		return
	ShellPrefs.choose_assistant(asked)
	ShellPrefs.put("assistant_offered", true)
	if asked == "on":
		ShellPrefs.put("assistant_open", true)
		ShellPrefs.put("narrow_side", "assistant")
	if OS.has_feature("web"):
		JavaScriptBridge.eval("""(function () {
			var here = new URL(location.href);
			here.searchParams.delete("assistant");
			history.replaceState(history.state, "", here.pathname + here.search + here.hash);
		})()""", true)


## The Settings page the address asks for (/app?settings=general), to open
## once the window is up ([method _maybe_open_settings]); "" for none.
var _settings_asked: String = ""


## /app?settings=general (navigation, appearance, sound, assistant, updates):
## the site's Settings links each page of the studio's, which opens at it
## once the window is up and the person in, as /app?share opens Share. The
## parameter is taken off the address as [method _assistant_from_address]
## takes its own. --settings=sound on the desktop.
func _settings_from_address() -> void:
	var asked: String = _argument("--settings").to_lower()
	if RegEx.create_from_string("^[a-z-]{1,24}$").search(asked) == null:
		return
	_settings_asked = asked
	if OS.has_feature("web"):
		JavaScriptBridge.eval("""(function () {
			var here = new URL(location.href);
			here.searchParams.delete("settings");
			history.replaceState(history.state, "", here.pathname + here.search + here.hash);
		})()""", true)


## Settings opened at the page the address asked for: once the window's
## model is back and who is here is known (ControlsDialog.open_at, which
## takes General for a page it does not have).
func _maybe_open_settings() -> void:
	if _settings_asked.is_empty() or not _first_open_done or not _viewing.is_empty() \
			or _account == null or not _account.known():
		return
	var asked: String = _settings_asked
	_settings_asked = ""
	_controls.open_at(asked)


## Fit the panels to the window, and decide how it shares them out.
func _fit_panels() -> void:
	if _bin_dock == null or _chat_dock == null or not _viewing.is_empty():
		return
	if _frame != null and _phone == null:
		_fit_frame_sides()
		return
	# The real window, in points, not the viewport and not in pixels.
	#
	# With canvas_items stretch the visible rect is the design size —
	# 1600 wide whatever the window is — so asking it how much room
	# there is always answers "plenty". Dividing the canvas by the
	# app's own content scale was the next attempt and is wrong above
	# two device pixels to the point, which is every modern phone: an
	# eight-hundred-point phone held sideways measured as roomier than
	# the threshold and kept both panels open across a screen with room
	# for neither.
	var across: float = Room.across()
	# A tablet's layout for a finger has drawers too, however wide it is.
	var phone: bool = across < ROOMY or _phone != null

	# A drawer leaves the far rail showing, so the way out is visible
	# from inside it. Measured in the interface's own units, which a
	# panel's width is: in points a phone is 390 across where it shows
	# about 720 units, and the drawers came out 322 wide round panels
	# that need 340, cut off down their right edge.
	var units: float = get_viewport().get_visible_rect().size.x
	# The right-hand column's rails share one strip.
	var right: bool = _props_dock != null or _chat_dock.visible
	var rails: float = 2.0 if right else 1.0
	var drawer: float = maxf(units - SideDock.RAIL_WIDTH * rails - 16.0, 220.0)
	# Both columns where both fit with the bin at its narrowest and the model
	# keeping half the window (BOTH_SHARE); else one at a time, the model
	# keeping its 60%, and the bin as many tiles across as the room allows:
	# six in a laptop's 1280 x 720, five at 1100 x 700. The rails show
	# whether their columns are open or not.
	var both: bool = right and units * (1.0 - BOTH_SHARE) - SideDock.RAIL_WIDTH * rails \
		>= _parts_wide(_least_across()) + _right_wide()
	# A drawer is as wide as it was before the bin had a column to itself.
	if phone:
		_bin_dock.set_open_width(minf(SIDE_WIDE, drawer))
	# A phone's drawer of the model tree and the properties, sized for a
	# finger (TouchSizing), is the screen beside its rail: at the desktop's
	# 336 units then, half a phone, its rows ran off its edge.
	if _phone != null and not Phone.wide():
		_bin_dock.set_open_width(units - Phone.px(get_viewport(), Phone.TARGET + 4.0))
	for dock: SideDock in [_props_dock, _chat_dock]:
		if dock != null:
			dock.set_open_width(minf(SIDE_WIDE, drawer) if phone else _side_wide(dock))
	# And the assistant's, likewise: at 340 units it was half a phone, its
	# words six points tall.
	if _phone != null and not Phone.wide():
		_chat_dock.set_open_width(units - Phone.px(get_viewport(), Phone.TARGET + 4.0))

	var share: String = "drawers" if phone else ("wide" if both else "turns")
	# Only when it changes. Arranging them on every resize would fight
	# anyone dragging a window edge with a panel deliberately open.
	if share == _columns:
		_fit_bin()
		return
	_columns = share
	_arrange_columns()
	_fit_bin()


## The bin's column as many tiles across as the room the model leaves it:
## where the columns take turns, beside the model's 60%; where both show,
## beside its half and the right-hand column while that is open, and its
## 55% while it is folded. [param opening]: a column about to open, as if it
## were. And the selected part's place, turn and colour under the bin
## wherever the properties down the right are not in sight
## (Inspector.compact): where the columns take turns, and beside the
## assistant or the right-hand column folded where both show.
func _fit_bin(opening: SideDock = null) -> void:
	if _columns == "drawers" or _columns.is_empty():
		return
	if _frame != null and _phone == null:
		_fit_frame_sides()
		return
	var props: bool = opening == _props_dock if opening != null and opening != _bin_dock \
		else _props_dock != null and _props_dock.is_open()
	var right_open: bool = props or opening == _chat_dock or _chat_dock.is_open()
	# Under the studio's frame the parts column keeps one width whether what
	# is selected is in sight or not: it comes and goes with each selection,
	# and the parts would jump under the pointer each time.
	if _frame != null and _columns == "wide":
		right_open = true
	var units: float = get_viewport().get_visible_rect().size.x
	var rails: float = 2.0 if _props_dock != null or _chat_dock.visible else 1.0
	var share: float = MODEL_SHARE
	if _columns == "wide":
		share = BOTH_SHARE if right_open else WIDE_SHARE
	# And the tools' column's room out of the bin's, not the model's: beside
	# Stress's panel the bin kept six across at 1280 x 720, and the row was
	# wider than the window (APP_UX6 timelinefit).
	var room: float = units * (1.0 - share) - SideDock.RAIL_WIDTH * rails \
		- (_right_wide() if _columns == "wide" and right_open else 0.0) - _tool_room() \
		- (SideDock.DockGrip.WIDE * 2.0 if _frame != null else 0.0)
	var across: int = maxi(_least_across(), floori((room - BIN_EDGES) / TILE_PITCH))
	# Under the studio's frame the parts column is a column, not half the
	# window: the model keeps what more tiles would take (studioshell).
	if _frame != null:
		across = mini(across, FRAME_MOST_ACROSS)
	var wide: float = _parts_wide(across)
	# As wide as the person dragged it, where they did.
	var chosen: float = float(ShellPrefs.value("parts_width")) if _frame != null else 0.0
	if chosen > 0.0:
		wide = clampf(chosen, _bin_dock.least_width, _bin_dock.most_width)
	_bin_dock.set_open_width(wide)
	if _bin_props != null:
		_bin_props.wanted = _columns == "turns" or not props



## The studio's frame in fixed zones (studio2): the left panel and the
## inspector at the layout's widths, or as dragged. Both beside the model from
## SIDES_BOTH_FROM across; narrower, they take turns, so the model keeps its
## 60% (MODEL_SHARE): the left panel, or the inspector or the assistant once
## asked for. Both at once at 1100 x 700 left the model 55% of the window
## (tools/web/fit_check.mjs stopped rel-m389), as Fusion and Onshape show one
## panel beside the model in a small window.
func _fit_frame_sides() -> void:
	var units: float = get_viewport().get_visible_rect().size.x
	# The frame's one table of folds (narrowfit): narrower, then the right
	# column on its rail (turns), then the left panel on its rail too.
	var sides: Dictionary = StudioFolds.forced(&"sides", units)
	StudioFolds.hold(&"sides", sides)
	var narrow: bool = sides.has(&"sides_narrow")
	for side: Array in [[_bin_dock, "parts_width", LEFT_WIDE, LEFT_LEAST],
			[_props_dock, "properties_width", RIGHT_WIDE, RIGHT_LEAST]]:
		var dock: SideDock = side[0]
		if dock == null:
			continue
		var chosen: float = float(ShellPrefs.value(str(side[1])))
		var wide: float = SIDES_NARROW if narrow else float(side[2])
		if chosen > 0.0 and not narrow:
			wide = clampf(chosen, float(side[3]), SIDE_MOST)
		dock.set_open_width(wide)
	_chat_dock.set_open_width(SIDES_NARROW if narrow else SIDE_WIDE)
	# In the window's units, a point each at every desktop size since the
	# frame (a short screen's 1280 x 720 was once 1365 units, both columns, the
	# model 57% of it); fewer at a larger Interface size, which takes turns
	# sooner.
	var share: String = "turns" if sides.has(&"right_rail") else "wide"
	if _columns != share:
		_columns = share
		_arrange_columns()
		# A narrow window opened with the inspector or the assistant in the
		# left panel's place (as last left) brings the left panel back when
		# that closes, as one opened then does.
		_frame_folded_left = share == "turns" and not _bin_dock.is_open() \
			and ((_props_dock != null and _props_dock.is_open()) or _chat_dock.is_open())
	# The narrowest windows: the left panel on its rail as well, as the window
	# crosses into them, and out again as it crosses back if the fold put it
	# there; a person's own fold or unfold in between stands (narrowfit).
	var left_rail: bool = sides.has(&"left_rail")
	if left_rail != _left_railed and _bin_dock != null:
		_left_railed = left_rail
		if left_rail and _bin_dock.is_open():
			_rail_folded_left = true
			_bin_dock.set_open(false)
		elif not left_rail and _rail_folded_left:
			_rail_folded_left = false
			if not _bin_dock.is_open():
				_bin_dock.set_open(true)


## The studio's frame in fixed zones (studio2, docs/STUDIO_LAYOUT.md): the left
## panel 288 and the inspector 300 wide, both 260 under 1200 units across;
## dragged, each between its least and SIDE_MOST.
const LEFT_WIDE := 288.0
const RIGHT_WIDE := 300.0
const SIDES_NARROW := 260.0
## What the frame folds as the window narrows: one table (narrowfit).
const StudioFolds := preload("res://src/ui/studio/folds.gd")
const SIDES_NARROW_BELOW: float = StudioFolds.NARROW_BELOW
## Where the left panel and the inspector stand beside the model together:
## from here across the model keeps over half the window beside both
## (BOTH_SHARE); narrower they take turns (_fit_frame_sides, the folds' table).
const SIDES_BOTH_FROM: float = StudioFolds.BOTH_FROM
## The left panel put on its rail by the narrowest windows' fold, to bring
## back as the window widens again; and whether that fold holds now.
var _rail_folded_left: bool = false
var _left_railed: bool = false
const LEFT_LEAST := 240.0
const RIGHT_LEAST := 260.0
const SIDE_MOST := 420.0


## Under the studio's frame (studioshell): the parts column is three tiles
## across at the least and five at the most, and the properties' 312 wide,
## so a laptop's 1280 shows the parts, the model (its half, BOTH_SHARE) and
## what is selected together, as Figma and Blender show theirs.
const FRAME_LEAST_ACROSS := 3
const FRAME_MOST_ACROSS := 5
## The properties' column under the frame: 312, so at 1280 the model keeps
## over half (at 300 the card's rows of three fields ran a few units past
## its edge and cut "of 16" and "LDraw 0").
const FRAME_SIDE_WIDE := 312.0


## A right-hand column's width on a desktop: the properties' as the person
## dragged it under the studio's frame, else SIDE_WIDE.
func _side_wide(dock: SideDock) -> float:
	if _frame == null or dock != _props_dock:
		return SIDE_WIDE
	var chosen: float = float(ShellPrefs.value("properties_width"))
	return clampf(chosen, dock.least_width, dock.most_width) if chosen > 0.0 else FRAME_SIDE_WIDE


## The right-hand column's width where it is open beside the model: the
## properties' (_side_wide), or SIDE_WIDE on a phone's layout.
func _right_wide() -> float:
	return _side_wide(_props_dock) if _props_dock != null else SIDE_WIDE


## The fewest tiles across the parts column is made.
func _least_across() -> int:
	return FRAME_LEAST_ACROSS if _frame != null else LEAST_ACROSS


## The bin's column wide enough for this many tiles across.
static func _parts_wide(across: int) -> float:
	return across * TILE_PITCH + BIN_EDGES


## The least the model's room is left beside the columns, in the interface's
## units: 440 px on a desktop, a unit a point (screen_factor). Where
## both columns show, one opened beside the other and the tools' column that
## would leave the model less folds the other, as where they take turns: at
## 1400 x 900 the bin, Stress and the assistant together left it 393 px.
const MODEL_LEAST := 440.0


## How much of the row beside the model the tools' column takes: its width
## while it stands beside the model, and none while it is folded or is a
## sheet under the model (a touch screen held upright).
func _tool_room() -> float:
	if _tool_column == null or not _tool_column.visible or _tool_sheet or _tools_lent():
		return 0.0
	return maxf(SIMULATE_WIDTH, _tool_column.get_combined_minimum_size().x)


## The model's room, in units, were [param opening] open beside what is open
## now: the bin at its narrowest, the right-hand column, the tools' column
## and the rails.
func _room_beside(opening: SideDock) -> float:
	var units: float = get_viewport().get_visible_rect().size.x
	var rails: float = 2.0 if _props_dock != null or _chat_dock.visible else 1.0
	var bin: bool = opening == _bin_dock or _bin_dock.is_open()
	var right: bool = opening != _bin_dock or _chat_dock.is_open() \
		or _props_dock != null and _props_dock.is_open()
	return units - SideDock.RAIL_WIDTH * rails - _tool_room() \
		- (_parts_wide(_least_across()) if bin else 0.0) - (_right_wide() if right else 0.0)


## The part of the window the model is seen in, for the camera to centre
## the view on and frame to: the model's column, between the bars
## (model_cover samples the part of it under the notices strip). A phone's drawer opens over most of the screen
## and is put away again to build, so there the column is taken as both
## drawers folded, and the model does not leap to the sliver beside one.
##
## And from the top of the column, where the notices strip shows when there
## is something to say. A notice comes and goes by itself, and the banner
## for a sub-assembly with a double-click on the model: the view centred
## under the strip slid the model 22 px down from under the pointer as the
## banner showed, and the next double-click, meant for the wing inside the
## plane, found the plane's body there (assembly_probe).
func _model_rect() -> Rect2:
	# In Simple, the window Simple's layer leaves it (use_controls).
	if _layer == &"simple":
		return _simple.model_room(get_viewport().get_visible_rect())
	var rect: Rect2 = _over_model.get_global_rect()
	var top: float = (_over_model.get_parent() as Control).get_global_rect().position.y
	rect = Rect2(rect.position.x, top, rect.size.x, rect.end.y - top)
	if _columns == "drawers" and _phone == null:
		var across: float = get_viewport().get_visible_rect().size.x
		rect.position.x = SideDock.RAIL_WIDTH
		# The tool column is not a drawer: it stays open beside the model.
		if _tool_column != null and _tool_column.visible and not _tools_lent():
			rect.position.x = maxf(rect.position.x, _tool_column.get_global_rect().end.x)
		rect.size.x = across - SideDock.RAIL_WIDTH - rect.position.x
	# The frame's inspector no longer comes and goes with the selection
	# (studio2): folded to its rail (panelfold), the model has its room.
	# A tablet's panels stand beside the model, as the desktop's columns do.
	if _phone != null:
		rect = _phone.model_room(rect)
	return rect


## What lies over the model's room (CadCamera.over): framed, the model is
## kept clear of it, while the view stays centred on the whole room. In
## Simple, the bars its layer lays across the model (SimpleLayer.over_view);
## its round buttons and lines float ([method _model_floats]).
## In Full, the notices strip over the room's top, and as much again at its
## foot: a notice comes and goes by itself there and Full never frames again
## for it, so the model is kept in the middle of its column, clear of the
## strip, at most a quarter of the room each end, as it always was.
func _model_over() -> Array:
	if _over_model == null or not _over_model.is_inside_tree():
		return []
	if _layer == &"simple":
		return _simple.over_view()
	var room: Rect2 = _model_rect()
	var strip: float = minf(_over_model.get_global_rect().position.y - room.position.y, room.size.y * 0.25)
	if strip <= 0.0:
		return []
	return [Rect2(room.position, Vector2(room.size.x, strip)),
		Rect2(room.position.x, room.end.y - strip, room.size.x, strip)]


## What floats over the model's room (CadCamera.floats): in Simple, its round
## buttons, its line of what a finger does next and the empty plate's offers
## (SimpleLayer.floats_view), kept clear of only while the model keeps its
## size. None in Full.
func _model_floats() -> Array:
	if _layer != &"simple" or _over_model == null or not _over_model.is_inside_tree():
		return []
	return _simple.floats_view()


## How wide Simulate's column is: the panel's own width, its words wrapped
## at 320, with its margins.
const SIMULATE_WIDTH := 360.0
## On a touch screen held upright, the tools' sheet's share of the height
## under the model to the model's 1: the model keeps a little over half.
## 0.9 since the column keeps clear of the phone's bars at a browser's scale
## (Main._phone_bars_room): at 0.8 Motions' sheet came out 20 points shorter
## than it was laid out for, when its foot lay under the row of tools, and a
## suggestion's Keep went under the list's edge as it opened (smalls2).
const PHONE_SHEET := 0.9
## The most of that room the sheet takes for its panel's least
## (Main._size_tool_sheet): the model keeps at least the rest.
const SHEET_MOST := 0.6
## Meta on a tool panel of a few choices and a line of words (the Wall and
## Roof tools'): under the model its sheet is only as tall as it is, and the
## model keeps the rest. At the share, the Wall's sheet stood half the phone
## high with two thirds of it empty, and the plate the walls are drawn on was
## pushed into the top third (uxaudit9 #1).
const SHEET_FITS := &"sheet_fits_its_content"


## A panel in the column opened or closed: the column shown while any is.
## The parts bin stays where it is beside it, narrowed to the room left,
## while the model keeps its least (MODEL_LEAST); the right-hand column
## folds first where that keeps it, as the bin's rail would fold it; the
## bin folds only where even then the model would have too little. Closing
## the last puts back what it folded. Where nothing folds, the column's
## room comes out of the model's, and the view steps back so what was in
## sight stays in sight.
##
## It folded the bin whenever it opened, there being a rail to bring it
## back by: round eight's walk, with Stress open, lost the bin it was
## picking from at 1280 x 720 and 1400 x 900, and its rail brought it back
## beside Stress with every shelf in sight (binstay, APP_UX9 #2).
func _tool_column_shown() -> void:
	# The list of comments and answers on parts too (PartPins): seated here
	# and left out, it opened in a column never shown, so nothing in it could
	# be pressed (partpins' own probe, 0 of 10, 2026-11-23).
	# The Wall and Roof tools' panel too: left out, Wall and Roof were on with
	# nothing on screen saying so at a desk, no style, height, tiles, pitch or
	# how to draw (uxaudit8 #2; the phone's sheet showed it).
	var open: bool = _shown(_simulate_made) or _flex.panel.visible or _shown(_pose_made) \
		or _house != null and _house.panel.visible \
		or _shown(_hidden_colours_made) or _shell.stress.panel.visible \
		or _shown(_finish_made) and _finish_made.get_parent() == _tool_panels \
		or _part_pins != null and _part_pins.list_open() \
		or _shown(_pins_panel) \
		or _steps.booklet_open() and _steps.booklet_panel.get_parent() == _tool_panels
	# Folded to the left rail (panelfold) while a panel stays open; the last
	# one closed, the column unfolds for the next.
	if not open:
		_tools_folded = false
	# At a desk, the right column's tab (uxfixK): nothing beside the model.
	if _seat_tools():
		_tools_folded = false
		_show_docked_tools(open)
		return
	_show_rails()
	if open:
		open = not _tools_folded
	if open == _tool_column.visible:
		return
	var room: Rect2 = _model_rect()
	_tool_column.visible = open
	if open and _bin_dock.is_open() and _columns != "drawers":
		var right: SideDock = _right_column_open()
		if _room_with_bin(right != null) < MODEL_LEAST:
			_arranging = true
			if right != null and _room_with_bin(false) >= MODEL_LEAST:
				_tool_folded_right = right
				right.set_open(false, false)
			else:
				_tool_folded_parts = true
				_bin_dock.set_open(false, false)
			_arranging = false
	elif not open:
		_give_back_tool_room()
	# The bin's width beside it, or back without it.
	_fit_bin()
	if open:
		_keep_in_sight.call_deferred(room)


## What the column folded for its room beside the model, put back.
func _give_back_tool_room() -> void:
	_arranging = true
	if _tool_folded_parts and not _bin_dock.is_open():
		_bin_dock.set_open(true, false)
	if _tool_folded_right != null and not _tool_folded_right.is_open() \
			and (_columns == "wide" or not _bin_dock.is_open()):
		_tool_folded_right.set_open(true, false)
	_arranging = false
	_tool_folded_parts = false
	_tool_folded_right = null


## Whether the tools' column is the right column's Tool page (uxfixK,
## uxaudit6 item 1): under the studio's frame at a desk, in Full, the
## inspector made, the studio's own model, and the Booklet not the workspace
## (it keeps its column beside the page, both sides folded). Simulate,
## Motions and Stress each opened a third column between the parts and the
## inspector, 360 to 435 wide, and left the model about 490 of 1440.
func _tools_dock() -> bool:
	return _frame != null and _phone == null and _layer == &"full" and _props_dock != null \
		and _frame.inspector != null and _viewing.is_empty() \
		and not (_steps != null and _steps.booklet_open())


## Whether the tools' column stands in the right column now.
func _tools_lent() -> bool:
	return _tool_column != null and _frame != null and _frame.inspector != null \
		and (_frame.inspector as Node).is_ancestor_of(_tool_column)


## The tools' column moved to where it belongs now ([method _tools_dock]):
## lent to the right column, or back in the row beside the parts. Whether it
## is the right column's.
func _seat_tools() -> bool:
	if _tool_column == null or _phone != null:
		return false
	var docks: bool = _tools_dock()
	if docks == _tools_lent():
		return docks
	var inspector: Control = _frame.inspector
	if docks:
		# Beside the model, what it folded for its room is given back first.
		if _tool_column.visible and _tool_column.get_parent() == _bin_dock.get_parent():
			_tool_column.visible = false
			_give_back_tool_room()
		_tool_column.get_parent().remove_child(_tool_column)
		inspector.call("lend_tools", _tool_column)
		# The column's own ground and line are the right column's now, and its
		# width the right column's (one width for every tool).
		_tool_column.theme_type_variation = &"FramePage"
		_tool_column.custom_minimum_size.x = 0.0
		if not inspector.is_connected("tool_closed", _close_tools):
			inspector.connect("tool_closed", _close_tools)
		if not inspector.is_connected("page_chosen", _tools_page_chosen):
			inspector.connect("page_chosen", _tools_page_chosen)
	else:
		inspector.call("lend_tools", null)
		_tool_column.visible = false
		_tool_column.theme_type_variation = &"FrameLeft"
		_tool_column.custom_minimum_size.x = SIMULATE_WIDTH
		# Its own width again, as it was made: the right column's lend gives
		# it the column's whole width (EXPAND_FILL), and kept beside the model
		# it took half the row from the model's room, so the Booklet's page
		# was drawn 612 of 1440 wide where it had been 826 (reds9, bookletws).
		_tool_column.size_flags_horizontal = Control.SIZE_FILL
		var beside: Control = _bin_dock.get_parent() as Control
		beside.add_child(_tool_column)
		beside.move_child(_tool_column, _bin_dock.get_index() + 1)
		if _tool_opened_right:
			_tool_opened_right = false
	for panel: Node in _tool_panels.get_children():
		if panel is Control:
			_dress_tool_head(panel as Control, docks)
	_fit_bin()
	return docks


## The tools' column in the right column as its panels stand: the tool's tab
## named for the one open, chosen as it opens, the right column brought out
## for it (and folded again as it closes, where the tool brought it).
func _show_docked_tools(open: bool) -> void:
	var inspector: Control = _frame.inspector
	var was: String = str(inspector.call("tool_shown"))
	var tab: Array = _tool_tab() if open else ["", ""]
	# The column's width before any tool holds it: what the tools fit in.
	if open and was.is_empty() and inspector.is_visible_in_tree() and inspector.size.x >= 200.0:
		_tool_rest = inspector.size.x
	if _tool_column.visible != open:
		_tool_column.visible = open
	inspector.call("show_tool", str(tab[0]), str(tab[1]))
	if open and str(tab[0]) != was:
		inspector.call("choose", "Tool")
		if not _props_dock.is_open():
			_tool_opened_right = true
			# Out at once, and the view stepped back where the column's room
			# would leave part of the model out of sight, as the column beside
			# the model did (_keep_in_sight): with a slide, the room a frame
			# later was still the wide one, and nothing was kept.
			var room: Rect2 = _model_rect()
			_props_dock.set_open(true, false)
			_keep_in_sight.call_deferred(room)
	elif not open and not was.is_empty():
		if _tool_opened_right and _props_dock.is_open():
			_props_dock.set_open(false)
		_tool_opened_right = false
	_show_rails()
	if open:
		_fit_docked_tools.call_deferred()


## The tools' panels inside the right column's width (one width for every
## tool): their words wrapped and no least width past it, each time what they
## hold grows wider than the column (a list filled, a motion made). Only ever
## narrows a least, so a pass never undoes another.
func _fit_docked_tools() -> void:
	if not _tools_lent() or not _tool_column.is_visible_in_tree():
		return
	var frame: StyleBox = _tool_column.get_theme_stylebox(&"panel")
	# The right column's width as it stood before the tool came (a panel held
	# wide makes it wider), less its own edge, the scroll bar and the frame.
	var inspector: Control = _frame.inspector
	var edge: StyleBox = inspector.get_theme_stylebox(&"panel")
	var across: float = (_tool_rest if _tool_rest > 0.0 else _right_wide()) \
		- (edge.get_minimum_size().x if edge != null else 0.0) \
		- _tool_column.get_v_scroll_bar().get_combined_minimum_size().x \
		- (frame.get_minimum_size().x if frame != null else 0.0)
	for panel: Node in _tool_panels.get_children():
		if panel is Control and (panel as Control).is_visible_in_tree():
			var face: StyleBox = (panel as Control).get_theme_stylebox(&"panel")
			var inside: float = across - (face.get_minimum_size().x if face != null else 0.0)
			if (panel as Control).get_combined_minimum_size().x > across:
				TouchSizing.fit_within(panel as Control, inside)
	if not _tool_panels.minimum_size_changed.is_connected(_fit_docked_soon):
		_tool_panels.minimum_size_changed.connect(_fit_docked_soon)


## Fitted again at the frame's end, at most once a frame.
func _fit_docked_soon() -> void:
	if not get_tree().process_frame.is_connected(_fit_docked_tools):
		get_tree().process_frame.connect(_fit_docked_tools, CONNECT_ONE_SHOT)


## The tool open's tab: its short name and what it is, the first open in the
## column's order.
func _tool_tab() -> Array:
	var known: Array = [[_simulate_made, "Simulate", "Simulate mechanism"],
		[_pose_made, "Motions", "The model's motions"],
		[_flex.panel if _flex != null else null, "Hose", "Hose, cable or chain"],
		[_house.panel if _house != null else null, "Wall and roof", "Draw walls and lay roofs"],
		[_hidden_colours_made, "Hidden colours", "Colour the hidden parts"],
		[_shell.stress.panel if _shell != null else null, "Stress", "How much each joint carries"],
		[_finish_made, "Finish", "Finish surfaces"],
		[_part_pins, "Comments", "Comments on parts"],
		[_pins_panel, "Comments", "Comments on the model's parts"]]
	for one: Array in known:
		var panel: Control = one[0] as Control
		if panel != null and panel.visible and _tool_panels.is_ancestor_of(panel):
			return [tr(str(one[1])), tr(str(one[2]))]
	return [tr("Tool"), ""]


## The tool's tab's × pressed: each tool open closed as its own × closes it.
func _close_tools() -> void:
	for panel: Node in _tool_panels.get_children():
		if not (panel is Control and (panel as Control).visible):
			continue
		if _flex != null and panel == _flex.panel:
			_flex.leave()
			continue
		if _house != null and panel == _house.panel:
			_verbs.set_mode("select")
			continue
		var close: Button = _tool_close_of(panel as Control)
		if close != null:
			close.pressed.emit()
		else:
			(panel as Control).visible = false


## The right column's tab chosen while a tool is open there: the tool goes on.
func _tools_page_chosen(_page: String) -> void:
	_show_rails()


## A tool panel's × in its head (BwDialog.close_control), or null.
func _tool_close_of(panel: Control) -> Button:
	var title: Label = _first_words(panel)
	if title == null or title.get_parent() == null:
		return null
	for child: Node in title.get_parent().get_children():
		if child is Button and (child as Button).accessibility_name == "Close":
			return child as Button
	return null


## A tool panel's head as where it stands asks: in the right column its tab
## says its name and has its ×, and the column folds by its own chevron, so the
## panel's title, × and fold chevron stand down (a row with nothing else in it
## goes); beside the model, all three again.
func _dress_tool_head(panel: Control, docked: bool) -> void:
	if _frame == null:
		return
	var title: Label = _first_words(panel)
	if title == null or not (title.get_parent() is HBoxContainer):
		return
	var head: HBoxContainer = title.get_parent() as HBoxContainer
	var left: int = 0
	for child: Node in head.get_children():
		if not child is Control:
			continue
		var bit: Control = child as Control
		var heads: bool = bit == title or bit.has_meta(&"tool_fold") \
			or bit is Button and (bit as Button).accessibility_name == "Close"
		if heads:
			bit.visible = not docked
		else:
			left += 1
	head.visible = not docked or left > 0


## The right-hand column's tab that is open, the properties or the
## assistant; null while it is folded.
func _right_column_open() -> SideDock:
	if _props_dock != null and _props_dock.is_open():
		return _props_dock
	if _chat_dock.visible and _chat_dock.is_open():
		return _chat_dock
	return null


## The model's room, in units, with the bin open at its narrowest beside
## the tools' column as it stands, and the right-hand column open beside
## them too when [param right].
func _room_with_bin(right: bool) -> float:
	var units: float = get_viewport().get_visible_rect().size.x
	var rails: float = 2.0 if _props_dock != null or _chat_dock.visible else 1.0
	return units - SideDock.RAIL_WIDTH * rails - _tool_room() - _parts_wide(_least_across()) \
		- (_right_wide() if right else 0.0)


## After the column opened, once the columns are laid out: if a part of
## the model that was in [param before], the model's room, would be out of
## the room left (the lens slides the picture to its middle), the view
## steps back by as much as the room narrowed, or on a phone shortened,
## about the same middle, so what was in sight is in sight still. A model
## framed whole has room to spare and nothing moves; nothing moves either
## when the room grew, as it does when the parts column folds.
func _keep_in_sight(before: Rect2) -> void:
	await get_tree().process_frame
	var after: Rect2 = _model_rect()
	if after.size.x >= before.size.x - 1.0 and after.size.y >= before.size.y - 1.0:
		return
	var slide: Vector2 = after.get_center() - before.get_center()
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id) or _camera.is_position_behind(brick.transform.origin):
			continue
		var at: Vector2 = _camera.unproject_position(brick.transform.origin)
		if before.has_point(at) and not after.has_point(at + slide):
			var view: Dictionary = _camera.aim()
			var back: float = maxf(before.size.x / maxf(after.size.x, 1.0),
				before.size.y / maxf(after.size.y, 1.0))
			view["distance"] = float(view["distance"]) * back
			view["size"] = float(view["size"]) * back
			_camera.aim_at(view)
			return


## Open and fold the columns as the window's share says, from what the
## person left for a window of this kind: the parts bin's column, and which
## of the right-hand column's tabs shows, "properties", "assistant" or ""
## for neither. A layout kept before the right column loads as it was: the
## assistant open is the assistant's tab, and otherwise the properties show.
func _arrange_columns() -> void:
	var parts: bool = false
	var right: String = ""
	match _columns:
		"wide":
			parts = bool(ShellPrefs.value("parts_open"))
			if bool(ShellPrefs.value("assistant_open")):
				right = "assistant"
			# Under the studio's frame the inspector is a fixed zone, there
			# with a selection or none (studio2), unless View hid it.
			elif _frame != null:
				right = "properties" if bool(ShellPrefs.value("frame_inspector")) else ""
			elif bool(ShellPrefs.value("properties_open")):
				right = "properties"
		"turns":
			var side: String = str(ShellPrefs.value("narrow_side"))
			parts = side == "parts"
			if side in ["assistant", "properties"]:
				right = side
	# With the assistant off, the column that showed it shows the
	# properties, and a window with room for one column the parts.
	if right == "assistant" and not _chat_dock.visible:
		right = "properties" if _columns == "wide" else ""
		parts = parts or _columns == "turns"
	var wanted: Dictionary = {_bin_dock: parts, _chat_dock: right == "assistant"}
	if _props_dock != null:
		wanted[_props_dock] = right == "properties"
	_arranging = true
	# Folded first: a tab opened while the other is out would swap them.
	for open: bool in [false, true]:
		for dock: SideDock in wanted:
			if bool(wanted[dock]) == open:
				dock.set_open(open, false)
	_arranging = false


## Under the studio's frame, what is selected comes into sight as it is
## selected and goes as the selection empties: the properties' column opened
## where both columns fit, and folded with nothing selected, so the model has
## the room (studioshell). The colour grid asked for from the parts browser
## (_colours_for_parts) stays until the next selection. Where the columns take
## turns, opening it would fold the parts on every click, so there it waits
## for its rail. Not while the assistant's tab has the column.
func _inspector_follows(count: int) -> void:
	# The frame's inspector stays where it is (studio2): a click that selects
	# never slides the model.
	if _frame != null or _props_dock == null or _layer != &"full" or _columns != "wide" \
			or _chat_dock.is_open():
		return
	# The ring selects what it opens on, in the frame it is drawn: the column
	# sliding in and its card made in that frame too made the ring 64 ms late
	# on radial_menu's own check, and moved the model's room under the ring.
	# The column follows once the ring is done (_bars_after_ring).
	if radial_up() or _ring_selecting:
		_inspector_after_ring = true
		return
	_props_for_selection = count > 0
	if _props_dock.is_open() != _props_for_selection:
		_props_dock.set_open(_props_for_selection)


## Under the studio's frame, what is selected is the selection card at the
## top of the right column (src/ui/studio/selection_card.gd): its picture,
## name and number, its colour as swatches, its place and turn as fields,
## its step and a note. The properties' panel it replaces stays made, out of
## sight and idle (Inspector.put_away), for the commands that name it; the
## model tree and the colour grid stay under the card, the tree folded.
func _mount_selection_card() -> void:
	_selection_card = SelectionCardScript.new()
	_selection_card.shell = _shell
	_selection_card.thumbnails = _thumbnails
	_selection_card.all_colours = _all_colours_shown
	_selection_card.colours_total = func() -> int: return _bin.colour_total if _bin != null else 0
	_selection_card.paint = pick_colour
	_selection_card.pin_note = _pin_note
	var holder: Control = _side.get_parent()
	# The inspector (studio2): the card, the selection's actions and the
	# model's facts, a fixed zone down the right. The column of sections it
	# replaces (the properties, the colour grid) stays made, out of sight,
	# for the commands that name them and the colours' popover.
	var back: PanelContainer = _frame.make_inspector(_selection_card)
	holder.remove_child(_side)
	back.add_child(_side)
	_side.visible = false
	holder.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_props_dock.content = back
	# Shown as the dock is: SideDock hides its content when it folds, not
	# when it is handed over (app_a11y, rel-m385).
	back.visible = _props_dock.is_open()
	_shell.inspector.put_away = true
	_shell.inspector.visible = false
	# No prose in the panels (12-06): the tree in the left panel's Model tab
	# without its line of how, the colour grid out of sight until All asks.
	_shell.outliner.wordless = true
	if _bin != null:
		_bin.wordless = true
		if _bin.colours != null:
			_bin.colours.visible = false


## Simple's tray, lent to the frame's left panel as its page (studio2).
func lend_simple_tray(tray: Control) -> void:
	if _frame != null and _frame.left != null:
		_frame.left.call("lend", "Simple", tray)


## All in the selection card's colour: every colour in a popover by it.
func _all_colours_shown() -> void:
	if _selection_card != null:
		_open_colours(_selection_card.controls_by_name().get("inspect_all_colours"))


## Paint the selection with the selection's colour in hand already (Edit,
## C, the command search): the one picker opened at the selection, by the
## inspector's Colour row, or a phone's Colour sheet; a colour picked there
## paints it (pick_colour). It opened nothing and said "pick another colour
## in Colour", naming no place (uxaudit6 item 8). True when one opened.
func _paint_picker() -> bool:
	if _phone != null and is_instance_valid(_phone) and _phone.is_visible_in_tree() \
			and _phone.has_method("open_colours"):
		_phone.call("open_colours")
		return true
	var anchor: Control = _selection_card.controls_by_name().get("inspect_all_colours") \
		if _selection_card != null else null
	if anchor == null or not anchor.is_visible_in_tree():
		anchor = _parts_dock.controls_by_name().get("parts_all_colours") if _parts_dock != null else null
	if anchor == null or not anchor.is_visible_in_tree():
		return false
	_open_colours(anchor)
	return true


## All colours: the one colour picker (ColourPicker) in a popover by
## [param anchor] (the inspector's All colours, the palette's), titled as the
## link that opens it, with its ×; as tall as the window has room for, its
## lists scrolling under its search; a colour clicked, or Enter in its
## search, taken by the one rule ([method pick_colour]) and the picker put
## away. It was the hidden bin's grid lent to a popover: 14-unit squares, no
## names, and an "Older colours too" row with no control (uxaudit4 item 1).
func _open_colours(anchor: Control) -> void:
	if anchor == null or not anchor.is_visible_in_tree() or _library == null:
		return
	var picker := ColourPicker.new()
	picker.library = _library
	_dress_picker(picker)
	# No taller than the window has room for with the title row and its face.
	var room: float = get_viewport().get_visible_rect().size.y - BwPopover.EDGE * 2.0 - COLOURS_CHROME
	picker.custom_minimum_size = Vector2(COLOURS_SIZE.x, clampf(room, COLOURS_LEAST, COLOURS_SIZE.y))
	var popover: BwPopover = BwPopover.open_at(anchor, picker, tr("All colours"), true)
	_colour_picker = picker
	picker.picked.connect(func(code: int) -> void:
		pick_colour(code)
		popover.close())
	# The keys in its search, a colour found by typing its name.
	picker.focus_search.call_deferred()


## A picker dressed for what a colour would act on now, as every picker is
## (the inspector's popover, the Parts panel's colours grown in place): the
## part whose colours lead, the colour lit as in use, "Only parts made in it".
func _dress_picker(picker: ColourPicker) -> void:
	# What the part in hand (or the one selected) comes in, first.
	if _swatch_paints():
		# What is selected is what a colour paints: its part's colours lead
		# only where it is all one part (61 of the car's were "Brick 2×4
		# comes in", the part last in hand).
		var facts: SelectionFacts = SelectionFacts.of(_builder, _world, _library)
		picker.part = str(facts.kinds.keys()[0]) if facts.is_whole() and facts.kinds.size() == 1 else ""
	elif _bin != null:
		_bin.about_part(_builder.held_part)
		var info: PartLibrary.PartInfo = _bin.call("_subject")
		picker.part = info.id if info != null else _builder.held_part
	if _bin != null:
		# "Only parts made in it": the browser lists by the bin's box.
		picker.only_made = _bin.get("_only_made")
	picker.chosen = _colour_in_use()


## The picker in sight (All colours), for a check and the keys; null when shut.
var _colour_picker: ColourPicker


## The colour a picker lights as the one in use: the selection's, where it is
## all one colour; none for several; else the colour in hand.
func _colour_in_use() -> int:
	if not _swatch_paints():
		return _builder.held_color
	var facts: SelectionFacts = SelectionFacts.of(_builder, _world, _library)
	if facts.is_whole() and facts.colours.size() == 1:
		return int(facts.colours.keys()[0])
	return -1


## A colour pressed in any picker, palette or swatch row: with parts selected
## it paints them (one undo, Edit's Paint), with none (or a part in hand) it
## is the colour for the next part. One rule everywhere: the desk's palette
## only changed the colour in hand while the phone's sheet painted (61
## selected + Blue = nothing, uxaudit4 item 1).
func pick_colour(code: int) -> void:
	SimpleTray.used_colour(code)
	_on_color_chosen(code)
	_on_swatch_pressed(code)


## The colour popover's size: the search, and the lists (Recent, the part's
## own colours, Solid, Transparent, …) to scroll through, five named swatches
## across; at least, in a short window; and what its title row and face take.
const COLOURS_SIZE := Vector2(360.0, 460.0)
const COLOURS_LEAST := 220.0
const COLOURS_CHROME := 64.0


## The History (HistoryTimeline) hanging from the Undo that is in sight: the
## app bar's, the phone's, or Simple's big one; put away when it is open.
## [param anchor] where a press asked for it (HoldOpens, the bar's chevron).
func toggle_history(anchor: Control = null) -> void:
	if anchor == null or not anchor.is_visible_in_tree():
		anchor = _history_anchor()
	Later.script(&"HistoryTimeline").call("toggle", self, anchor)


func _history_anchor() -> Control:
	var tried: Array = [_bar.undo_button if _bar != null else null]
	if _phone != null and _phone.visible:
		tried.push_front((_phone.get("_tool_buttons") as Dictionary).get("undo"))
	if _simple != null and _simple.visible:
		tried.append(_simple.call("button", "undo"))
	for one: Variant in tried:
		if one is Control and (one as Control).is_visible_in_tree():
			return one
	return _bar


## A note typed in the selection card, pinned to its part as File,
## Comments… pins one: true when it was.
func _pin_note(brick_id: int, text: String) -> bool:
	return _together != null and _together.call("pin_comment", brick_id, text) != null


## On a phone, what is selected in a sheet from the foot of the screen
## (BwDialog.create gives the BwSheet on a phone's width): the selection card
## the desktop shows down the right, its swatches painting, its fields moving
## and turning; Done or a drag down puts it away.
func _inspect_on_phone() -> void:
	if _builder.selection.is_empty():
		return
	var sheet: BwDialog = BwDialog.create(self, tr("This part"), "", tr("Done"))
	var card: ScrollContainer = SelectionCardScript.new()
	card.shell = _shell
	card.thumbnails = _thumbnails
	card.paint = pick_colour
	card.pin_note = _pin_note
	card.custom_minimum_size = Vector2(0, Phone.px(get_viewport(), 360.0))
	sheet.body().add_child(card)
	await sheet.ask(self)


## The parts browser's swatch pressed: the full colour grid, under the
## properties down the right, brought into sight for the colour of the next
## part, whatever is selected.
## Shift+C and the bar's Colour: the colours' search, in the column the colours
## are in. Under the studio's frame they are down the right (studioshell), and
## this opened the parts column on the left and put the keys in a field folded
## out of sight: "blue" typed after the bar's Colour went to the model as its
## keys, B the timeline (ngint, 12-06).
func _find_colour() -> void:
	if _bin == null:
		return
	# Under the frame, every colour in its popover by the inspector's All, where
	# the selection's colour is (studio2): the bar at the selection is gone.
	var at_card: Control = _selection_card.controls_by_name().get("inspect_all_colours") \
		if _selection_card != null else null
	# The picker's own search has the keys (_open_colours).
	if at_card != null and at_card.is_visible_in_tree():
		_open_colours(at_card)
		return
	elif _selection_card != null and parts_dock() != null:
		_colours_for_parts()
		return
	elif _bin.colours != null and _props_dock != null and _props_dock.is_ancestor_of(_bin.colours):
		_colours_for_parts()
	elif _bin_dock != null:
		_bin_dock.set_open(true)
	# Once the column is drawn open: a field not yet in sight takes no focus.
	_bin.focus_colour_find.call_deferred()


## [param from]: the control a person pressed for them (the parts' "All N
## colours"), which the picker hangs from.
func _colours_for_parts(from: Control = null) -> void:
	if _props_dock == null or _bin == null or _bin.colours == null:
		return
	# Under the frame, in a popover by what was pressed: its dots and sets
	# about the part in hand, which the browser took and the bin never saw.
	if _selection_card != null and parts_dock() != null:
		_bin.about_part(_builder.held_part)
		# Where the Parts panel is docked, its colours grow in place into the
		# whole picker (splitpanel): one picker, where the colours already
		# are. Its Model or Steps page showing, Parts is shown first.
		var left: Node = _frame.left if _frame != null else null
		if left != null and (left as Control).is_visible_in_tree() and _phone == null:
			if str(left.call("chosen")) != "Parts":
				left.call("choose", "Parts")
			if bool(parts_dock().call("show_all_colours")):
				return
		# Else (a key, a menu row) by the parts' "All N colours" at the left
		# panel's foot. It guessed by names: the browser's header swatch, which
		# the frame hides, then "InHand", a row since gone, then the whole
		# browser, and the picker was put under the browser's foot, out of the
		# window (allcolours, 12-07).
		var anchor: Control = from
		for other: Control in [parts_dock().controls_by_name().get("parts_all_colours") as Control, parts_dock()]:
			if anchor == null or not anchor.is_visible_in_tree():
				anchor = other
		_open_colours(anchor)
		return
	if not _props_dock.is_open():
		_props_dock.set_open(true)
	if _bin.colours.has_method("set_open") and not bool(_bin.colours.call("is_open")):
		_bin.colours.call("set_open", true)


## The side columns there are: the parts bin's, the properties' (none on a
## phone) and the assistant's.
func _docks() -> Array[SideDock]:
	var out: Array[SideDock] = [_bin_dock, _chat_dock]
	if _props_dock != null:
		out.insert(1, _props_dock)
	return out


## A column about to open, by a person or a command: where there is room
## for one, the other side's folds, so the model keeps its share of the
## window. The right-hand column's two tabs swap by themselves
## (SideDock.share_edge).
func _column_opening(dock: SideDock) -> void:
	if _arranging:
		return
	# The frame's zones stand side by side where both fit (studio2), and
	# take turns where they do not: the left panel folded for the inspector
	# or the assistant comes back when that folds (_column_toggled).
	if _frame != null and _phone == null:
		_fit_frame_sides()
		if _columns == "turns":
			# Folded as the window's arranging, not the person's: [param dock]
			# is not open yet, and _column_toggled read the left panel folded
			# with nothing in its place and brought it straight back.
			_arranging = true
			for other: SideDock in _docks():
				if (other == _bin_dock) != (dock == _bin_dock) and other.is_open():
					if other == _bin_dock:
						_frame_folded_left = true
					other.set_open(false, false)
			_arranging = false
			if dock == _bin_dock:
				_frame_folded_left = false
		return
	# Where both show, the right-hand column opens beside the bin, which
	# gives it the room (_fit_bin), while the model keeps its least beside
	# them and the tools' column; where it would not, the other side's
	# folds, as where they take turns.
	if _columns == "wide" and _room_beside(dock) >= MODEL_LEAST:
		_fit_bin(dock)
		return
	for other: SideDock in _docks():
		if (other == _bin_dock) != (dock == _bin_dock):
			other.set_open(false)
	# Fitted with the other side folded, before this one slides out.
	if _columns == "wide":
		_fit_bin(dock)


## A column opened or folded: kept as the person's layout for a window of
## this kind. A phone's drawers are not kept; they start folded.
func _column_toggled() -> void:
	if _arranging:
		return
	# The bin's room back when the right-hand column folds, and the compact
	# properties under it while theirs are not in sight.
	_fit_bin()
	var props: bool = _props_dock != null and _props_dock.is_open()
	match _columns:
		"wide":
			ShellPrefs.put("parts_open", _bin_dock.is_open())
			if _props_dock != null:
				ShellPrefs.put("frame_inspector" if _frame != null else "properties_open", props)
			# Folded because the assistant is off is not folded by the person.
			if _chat_dock.visible:
				ShellPrefs.put("assistant_open", _chat_dock.is_open())
		"turns":
			# Under the frame the left panel the inspector or the assistant
			# took the place of comes back as that folds: the frame has no
			# rail to bring it back by.
			if _frame != null and _frame_folded_left and not _bin_dock.is_open() \
					and not props and not _chat_dock.is_open():
				_frame_folded_left = false
				_arranging = true
				_bin_dock.set_open(true, false)
				_arranging = false
			ShellPrefs.put("narrow_side", "parts" if _bin_dock.is_open()
				else ("assistant" if _chat_dock.is_open() else ("properties" if props else "")))


## The parts bin out, if it is folded, for a part just put in hand. Not
## on a phone, where it would be a drawer over the model the part is for.
func _bring_out_bin() -> void:
	if _bin_dock == null or _bin_dock.is_open() or _columns == "drawers":
		return
	_bin_dock.set_open(true)


# -- panelfold: every side panel folds to its edge, one pattern (12-07) ----------
#
# The owner, 12-07: every side panel folds away to its side, as the pro CAD
# programs' do. Open, a panel's head has a chevron at its outer corner
# (FoldRail.fold_button); folded, it is a rail at its edge (FoldRail), a zone
# of the frame as the panel was, its tabs' pictures down it. The left panel
# (Parts, Model, Steps), the right column (the inspector, the assistant), a
# tool's panel beside the model (to the left rail, the side it stands on) and
# the timeline (to a bar of its step). Ctrl+[, Ctrl+] and View › Panels; Focus
# the model (Ctrl+\) folds them all and brings them back; Tab moves the keys'
# ring and never folds (uxaudit6 #4). Kept in
# ShellPrefs as the columns always were (parts_open, frame_inspector,
# assistant_open, narrow_side; timeline_folded). Desktop and tablet frames
# only: a phone's panels are sheets.

const FoldRailScript := preload("res://src/ui/studio/fold_rail.gd")

## The rails at the window's edges, under the frame; null elsewhere.
var _left_rail: Control = null
var _right_rail: Control = null
## The right column's tab last open, "inspector" or "assistant": its rail's
## chevron opens it as it was.
var _right_last: String = "inspector"
## The tools' column folded to the left rail while a tool's panel is open.
var _tools_folded: bool = false
## What Focus the model folded, to bring back: {"left", "right", "tools",
## "timeline"}; empty when it folded nothing.
var _focus_kept: Dictionary = {}


## The studio frame's zones in the order Tab walks them (FocusGuard.zones),
## as they are drawn: the app bar, the tool bar, the left rail and panel, the
## tools' column, the model's own controls (the view cube), the right column
## and its rail, the timeline under them.
## The model's room is one of them (FocusGuard.MODEL_STOP): Tab there gives
## the keys back to the model, its ring round the view, and the next Tab goes
## on to the view cube (uxaudit6 #4).
func _keyboard_zones() -> Array:
	return [_shell.bar, _frame.tool_bar, _left_rail, _bin_dock, _tool_column, _over_model, _gizmo,
		_props_dock, _chat_dock, _right_rail, _steps]


## The frame's regions in the order F6 walks them (FocusGuard.regions): the
## app bar, the tool bar, the left panel, the right column, the timeline and
## the model with its view cube, last, so F6 from the model goes to the app
## bar first, as it always did.
func _keyboard_regions() -> Array:
	return [[_shell.bar], [_frame.tool_bar], [_left_rail, _bin_dock, _tool_column],
		[_props_dock, _chat_dock, _right_rail], [_steps], [_over_model, _gizmo]]


## The two rails, at the row's ends: the left one before the left panel, the
## right one after the right column, each shown while its side is folded.
func _make_fold_rails() -> void:
	var row: Control = _bin_dock.get_parent() as Control
	_left_rail = FoldRailScript.new(0)
	_left_rail.set("foot_tip", "Show the left panel ({panel_left})")
	row.add_child(_left_rail)
	row.move_child(_left_rail, 0)
	_right_rail = FoldRailScript.new(1)
	_right_rail.set("foot_tip", "Show the right panel ({panel_right})")
	row.add_child(_right_rail)
	row.move_child(_right_rail, _chat_dock.get_index() + 1)
	_left_rail.connect("chosen", _rail_chosen.bind("left"))
	_right_rail.connect("chosen", _rail_chosen.bind("right"))
	for dock: SideDock in _docks():
		dock.moving.connect(func(_open: bool) -> void: _show_rails())
		dock.toggled.connect(func(open: bool) -> void:
			if open and dock != _bin_dock:
				_right_last = "assistant" if dock == _chat_dock else "inspector"
			_show_rails())
	_frame.left.set("fold", fold_side.bind("left"))
	_frame.inspector.set("fold", fold_side.bind("right"))
	# Each rail's chevron where its panel's head had its fold (stepsbar).
	_left_rail.set("align_to", (_frame.left.call("controls_by_name") as Dictionary).get("fold_left"))
	_right_rail.set("align_to", (_frame.inspector.call("controls_by_name") as Dictionary).get("fold_right"))
	# ?panels=folded (--panels=folded): opened with every side on its rail, as
	# Focus the model leaves it, and kept so (fit_check measures the frame so).
	if _panels_asked() == "folded":
		_frame_folded_left = false
		for dock: SideDock in _docks():
			dock.set_open(false, false)
	_show_rails()


## What the address (?panels=) or the command line (--panels=) asks of the
## side panels: "folded", or "".
func _panels_asked() -> String:
	var asked: String = _argument("--panels")
	if OS.has_feature("web"):
		var said: Variant = JavaScriptBridge.eval(
			"new URLSearchParams(location.search).get('panels') || ''", true)
		asked = str(said) if said != null else ""
	return asked


## Each rail shown while its side is folded (and done sliding), with its
## pictures: the left panel's tabs, and a tool's panel folded while it is
## open; the right column's tabs. Simple has no right column.
func _show_rails() -> void:
	if _left_rail == null:
		return
	var simple: bool = _layer == &"simple"
	var left: Array = [["parts", "brick", tr("Parts")]]
	if not simple:
		left.append(["model", "tree", tr("Model tree")])
		left.append(["steps", "steps", tr("Steps")])
	var tools: Array = _tool_items() if _tools_folded and not simple else []
	if not tools.is_empty():
		left.append("-")
		left.append_array(tools)
	_left_rail.call("set_items", left)
	_left_rail.visible = _bin_dock.settled_shut() or not tools.is_empty()
	var right: Array = [["inspector", "sliders", tr("Inspector")]]
	# A live session's tab, on the rail as in the column (uxfixJ).
	if not simple and _together_made != null and bool(_together_made.get("live")) and _together_docks():
		right.append(["together", "users", tr("Build together")])
	# A tool open in the column, its picture on the rail as its tab (uxfixK).
	if not simple and _tools_lent() and _tool_open():
		for item: Array in _tool_items():
			right.append(["tool", item[1], item[2]])
			break
	if _chat_dock.visible or (simple and ShellPrefs.assistant_shown()):
		right.append(["assistant", "sparkle", tr("Assistant")])
	_right_rail.call("set_items", right)
	_right_rail.visible = not simple and (_props_dock == null or _props_dock.settled_shut()) \
		and (not _chat_dock.visible or _chat_dock.settled_shut())
	# Each side's slide ends at its rail's width, so the model's room never
	# jumps as the rail takes the panel's place (SideDock._slide_zone); none
	# where the rail already stands for something else.
	var wide: float = float(_left_rail.call("width"))
	_bin_dock.rail_room = 0.0 if not tools.is_empty() else wide
	for dock: SideDock in [_props_dock, _chat_dock]:
		if dock != null:
			dock.rail_room = wide


## The tools' panels open in the column beside the model, as rail pictures:
## [name, picture, its title].
func _tool_items() -> Array:
	var out: Array = []
	var known: Array = [[_simulate_made, "simulate", "pulse", "Simulate mechanism"],
		[_pose_made, "pose", "rotate", "Motions"],
		[_flex.panel if _flex != null else null, "flex", "wand", "Hose, cable or chain"],
		[_house.panel if _house != null else null, "house", "home", "Wall and roof"],
		[_hidden_colours_made, "hidden_colours", "paint", "Colour the hidden parts"],
		[_shell.stress.panel if _shell != null else null, "stress", "pulse", "Stress"],
		[_finish_made, "finish", "paint", "Finish surfaces"],
		[_part_pins, "comments", "message", "Comments on parts"],
		[_pins_panel, "pins", "message", "Comments"],
		[_steps.booklet_panel if _steps != null else null, "booklet", "book", "Booklet"]]
	for one: Array in known:
		var panel: Control = one[0] as Control
		if panel != null and panel.visible and _tool_panels.is_ancestor_of(panel):
			out.append([one[1], one[2], tr(str(one[3]))])
	if out.is_empty() and _tool_open():
		out.append(["tools", "sliders", tr("Tools")])
	return out


## A tool's panel beside the model given the side panels' fold at its head's
## outer corner (FoldRail.fold_button): the tools' column stands left of the
## model, so a chevron left, to the left rail, where its picture waits while
## it stays open. Its head is the row its title stands in, the panel's first
## words read down it as drawn; under the frame alone. The first row found
## breadth first was taken for the head before (panelfold): Cable, hose or
## chain's title stands alone above its choices, so its chevron went into the
## row of Add a bend and Straighten, hidden until a hose is laid, and stood
## alone over Done (siteshots2's joints-flex). A title alone in its column is
## given a row of its own.
func _give_fold(panel: Control) -> void:
	if _frame == null or _phone != null:
		return
	var title: Label = _first_words(panel)
	if title == null:
		return
	var head := title.get_parent() as HBoxContainer
	if head == null:
		var column: Node = title.get_parent()
		var at: int = title.get_index()
		head = HBoxContainer.new()
		column.add_child(head)
		column.move_child(head, at)
		title.reparent(head, false)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Hide and the panel's name, as every fold says it (uxaudit6 #9): "to
	# the left rail" was where, which the chevron's way shows.
	var fold: Button = FoldRailScript.fold_button("left", "Hide %s" % (title.text
		if not title.text.is_empty() else "this panel"), fold_side.bind("tools"))
	fold.set_meta(&"tool_fold", true)
	head.add_child(fold)
	head.move_child(fold, 0)
	_dress_tool_head(panel, _tools_lent())


## The first Label under [param at] in the order it is drawn, top down.
static func _first_words(at: Node) -> Label:
	for child: Node in at.get_children():
		if child is Label:
			return child as Label
		var inner: Label = _first_words(child)
		if inner != null:
			return inner
	return null


## Whether a tool's panel is open in the column beside the model, shown or
## folded.
func _tool_open() -> bool:
	for panel: Node in _tool_panels.get_children():
		if panel is Control and (panel as Control).visible and panel.name != &"SheetGrip":
			return true
	return false


## A side folded to its rail: "left", "right", "tools" or "timeline". From its
## head's chevron, Ctrl+[ or Ctrl+], View › Panels and Focus the model.
func fold_side(side: String) -> void:
	match side:
		"left":
			_bin_dock.set_open(false)
		"right":
			for dock: SideDock in [_props_dock, _chat_dock]:
				if dock != null and dock.is_open():
					dock.set_open(false)
		"tools":
			_fold_tools(true)
		"timeline":
			_fold_timeline(true)


## A side brought out from its rail, as it was: the left panel on its tab, the
## right column on the tab last open.
func unfold_side(side: String) -> void:
	match side:
		"left":
			_bin_dock.set_open(true)
		"right":
			if _right_last == "assistant" and _chat_dock.visible:
				_chat_dock.set_open(true)
			elif _props_dock != null:
				_props_dock.set_open(true)
		"tools":
			_fold_tools(false)
		"timeline":
			_fold_timeline(false)


## View › Panels › Reset panel layout under the studio's frame: the left panel
## and the inspector at their first widths, every side open, the tool panel and
## the timeline out of their folds, the left panel on Parts. Where the sides
## take turns (under 1350 across) the left panel is the one shown.
func reset_frame() -> void:
	if _frame == null:
		return
	ShellPrefs.put("parts_width", 0.0)
	ShellPrefs.put("properties_width", 0.0)
	ShellPrefs.put("timeline_folded", false)
	_fit_frame_sides()
	for side: String in ["tools", "timeline"]:
		unfold_side(side)
	if _columns == "wide" and _props_dock != null:
		_props_dock.set_open(true)
	unfold_side("left")
	_frame.left.call("choose", "Parts")


## Ctrl+[ and Ctrl+], View › Panels' Left panel and Right panel.
func toggle_side(side: String) -> void:
	if side_open(side):
		fold_side(side)
	else:
		unfold_side(side)


## Whether [param side] is open, not folded to its rail.
func side_open(side: String) -> bool:
	match side:
		"left":
			return _bin_dock != null and _bin_dock.is_open()
		"right":
			return _right_column_open() != null
		"tools":
			# In the right column it folds with that column.
			return _tool_open() and not _tools_folded and not _tools_lent()
		"timeline":
			return _steps != null and _steps.is_playing_back() and not _steps.is_folded()
	return false


## A picture of a rail pressed: the panel open on that tab; the chevron at
## the rail's foot ([param tab] ""), the panel as it was.
func _rail_chosen(tab: String, side: String) -> void:
	if side == "right":
		match tab:
			"inspector":
				if _props_dock != null:
					_props_dock.set_open(true)
				if _frame != null and _frame.inspector != null:
					_frame.inspector.call("choose", "Inspector")
			"together":
				open_together()
			"tool":
				if _props_dock != null:
					_props_dock.set_open(true)
				if _frame != null and _frame.inspector != null:
					_frame.inspector.call("choose", "Tool")
			"assistant":
				if not _chat_dock.visible:
					set_assistant(true)
				_chat_dock.set_open(true)
			_:
				unfold_side("right")
		return
	match tab:
		"parts", "model", "steps":
			_frame.left.call("choose", tab.capitalize())
			_bin_dock.set_open(true)
		"":
			if _bin_dock.is_open():
				_fold_tools(false)
			else:
				_bin_dock.set_open(true)
				if _tools_folded:
					_fold_tools(false)
		_:
			_fold_tools(false)


## Folded or brought back, the tools' column beside the model: its panels
## stay open (Stress keeps weighing, Simulate its run), only out of sight,
## each a picture on the left rail.
func _fold_tools(fold: bool) -> void:
	if _tool_column == null or fold == _tools_folded:
		return
	if fold and not _tool_open() or _tools_lent():
		return
	_tools_folded = fold
	_tool_column.visible = _tool_open() and not _tools_folded
	_fit_bin()
	_show_rails()


## Every panel folded to its rail, the model in the whole frame; again, every
## one that was open back as it was (View › Panels, Ctrl+\). Figma's
## Ctrl+\ shows and hides its panels so.
func focus_model() -> void:
	if not focused():
		_focus_kept = {"left": side_open("left"), "right": _right_column_open() != null,
			"right_tab": _right_last, "tools": side_open("tools"), "timeline": side_open("timeline")}
		# Folded by the person, nothing comes back by itself (_column_toggled).
		_frame_folded_left = false
		for side: String in ["left", "right", "tools", "timeline"]:
			if side_open(side):
				fold_side(side)
		return
	var kept: Dictionary = _focus_kept
	_focus_kept = {}
	if kept.is_empty():
		kept = {"left": true, "right": _columns == "wide", "right_tab": _right_last}
	_right_last = str(kept.get("right_tab", _right_last))
	# Where the columns take turns one comes back, the left panel first.
	var both: bool = _columns == "wide"
	if bool(kept.get("left", false)):
		unfold_side("left")
	if bool(kept.get("right", false)) and (both or not bool(kept.get("left", false))):
		unfold_side("right")
	if bool(kept.get("tools", false)):
		unfold_side("tools")
	if bool(kept.get("timeline", false)):
		unfold_side("timeline")


## Every side folded: the left panel and the right column, the tools' panels
## and the timeline where they are open.
func focused() -> bool:
	for side: String in ["left", "right", "tools", "timeline"]:
		if side_open(side):
			return false
	return true


## The timeline's zone under the model folded to its bar ("Step 3 of 12") or
## open (StepsBar.set_folded), kept as it was left (_keep_timeline_fold).
func _fold_timeline(fold: bool) -> void:
	if _steps == null or not _steps.is_playing_back():
		return
	_steps.set_folded(fold)


## The timeline folded or open as it was last left, each time it comes up;
## and kept as it is folded or opened (ShellPrefs "timeline_folded").
func _keep_timeline_fold() -> void:
	_steps.folded_changed.connect(func(folded: bool) -> void:
		ShellPrefs.put("timeline_folded", folded))
	_steps.visibility_changed.connect(func() -> void:
		var kept: bool = bool(ShellPrefs.value("timeline_folded"))
		if _steps.visible and kept != _steps.is_folded():
			_steps.set_folded(kept))



## The strip over the model shows while something in it does.
func _show_notices() -> void:
	# Under the studio's frame nothing is laid over the model or above it
	# (studio2): each note the strip would have shown is a line of the bell's
	# list, its words and its first button, and goes from the list as the
	# note goes. The strip stays down.
	if _frame != null and _phone == null:
		_notices.visible = false
		_notes_to_bell()
		return
	var any: bool = _a_notice_shown()
	# A note shown in Simple takes the strip over Simple's model (use_controls
	# left it in the column). Deferred: this runs as a note shows, from its
	# own visibility_changed, and the strip is that note's grandparent.
	if any and _layer == &"simple" and _notices.get_parent() != _simple.get("notices_slot"):
		_notices_over_simple.call_deferred()
	# On a phone the drawer down the left takes the screen beside its rail,
	# and the strip, squeezed beside it, ran off the screen: it waits. So
	# for the assistant's down the right: the month's challenge line kept
	# its least width in the model's column, and at 150% the assistant's
	# drawer opened beside it, two thirds off a 390 phone (app_a11y,
	# nightreds 2026-11-24).
	var drawer: bool = _bin_dock.is_open() or (_chat_dock != null and _chat_dock.is_open())
	# In Simple the drawers are put away with the rest (use_controls).
	if _layer == &"simple":
		drawer = false
	_notices.visible = any and not (_phone != null and not Phone.wide() and drawer)
	if _phone != null and any:
		_for_a_finger(_notices)


## Each note of the strip as a line of the bell's list (Notices): shown, its
## words and its first button's, or every choice a note names as its own
## (bell_acts: both of the storage offer's downloads, the full account's
## Delete old models and See Pro), the bell having kept one button a line
## (reds4, 12-09). Gone, its line gone. Each note kept where it was made, for
## what it does: only its showing moves.
func _notes_to_bell() -> void:
	for note: Node in _notices.get_child(0).get_children():
		var line := note as Control
		if line == null:
			continue
		var key: String = "strip:" + str(line.name)
		# A note that posts its own line (an update, a model kept from an
		# autosave: their picture, words and notes) was listed twice, the
		# second its copy from here (reds5).
		if not line.visible or line.has_meta(&"tells_the_bell"):
			Notices.drop(key)
			continue
		var words: PackedStringArray = []
		var act: Array[Button] = []
		_note_parts(line, words, act)
		var said: String = " ".join(words).strip_edges()
		if said.is_empty():
			continue
		if line.has_method(&"bell_acts"):
			act.assign((line.call(&"bell_acts") as Array).filter(func(choice: Button) -> bool:
				return choice.visible and not choice.text.strip_edges().is_empty()))
		var button: Button = act[0] if not act.is_empty() else null
		var more: Array = []
		for choice: Button in act.slice(1):
			more.append([choice.text, func() -> void: choice.pressed.emit()])
		Notices.post(key, said, button.text if button != null else "",
			(func() -> void: button.pressed.emit()) if button != null else Callable(), "", "", false, false,
			"", Callable(), more)


## [param node]'s words in sight, and its buttons with words, in order.
static func _note_parts(node: Node, words: PackedStringArray, buttons: Array[Button]) -> void:
	for child: Node in node.get_children():
		var control := child as Control
		if control != null and not control.visible:
			continue
		if child is Button:
			if not (child as Button).text.strip_edges().is_empty():
				buttons.append(child)
			continue
		if child is Label and not (child as Label).text.strip_edges().is_empty():
			words.append((child as Label).text.strip_edges())
		elif child is RichTextLabel and not (child as RichTextLabel).get_parsed_text().strip_edges().is_empty():
			words.append((child as RichTextLabel).get_parsed_text().strip_edges())
		_note_parts(child, words, buttons)


func _a_notice_shown() -> bool:
	# The offers that ask (ReloadOffer, SeatOffer, UpdateOffer) are plain
	# nodes there, never a line.
	for note: Node in _notices.get_child(0).get_children():
		if note is Control and (note as Control).visible:
			return true
	return false


func _notices_over_simple() -> void:
	var slot: Variant = _simple.get("notices_slot") if _simple != null else null
	if _layer == &"simple" and slot != null and _notices.get_parent() != slot:
		_notices.reparent(slot as Node, false)


## A desktop panel's words and buttons drawn for a finger, on a phone: its
## text in points rather than the desktop's units, 13 at the least, and
## every button a fingertip tall. The strip over the model (the assistant's
## offer on a first visit, the browser's warning about keeping models) says
## what it says on a phone too. Each control once for each size of a point:
## sized for the points the window had when it first showed, the offer's
## button stayed 26 points tall in its words of 8 once the window's density
## was known (phonechrome). The meta keeps the points and the desktop's size.
func _for_a_finger(node: Node) -> void:
	var per_point: float = Phone.per_point(get_viewport())
	var all: Array[Node] = node.find_children("*", "Control", true, false)
	all.append(node)
	for item: Node in all:
		var control: Control = item as Control
		if control == null:
			continue
		# (get_meta's default may not be null: it errs as though none were given.)
		var was: Variant = control.get_meta("for_a_finger") if control.has_meta("for_a_finger") else null
		if was is Array and is_equal_approx(float(was[0]), per_point):
			continue
		var units: int = int(was[1]) if was is Array else control.get_theme_font_size("font_size")
		control.set_meta("for_a_finger", [per_point, units])
		if control is Label or control is Button or control is LineEdit:
			control.add_theme_font_size_override("font_size", roundi(maxf(units, 13.0) * per_point))
		if control is BaseButton or control is LineEdit:
			# A side its own (wider than a fingertip) kept; one the last
			# size of a point set, set for this one.
			var before: float = Phone.TARGET * float(was[0]) if was is Array else -1.0
			var least: float = Phone.TARGET * per_point
			var own: Vector2 = control.custom_minimum_size
			control.custom_minimum_size = Vector2(
				least if own.x < least or absf(own.x - before) < 0.5 else own.x,
				least if own.y < least or absf(own.y - before) < 0.5 else own.y)
		if was is Array:
			continue
		# A notice's words and its buttons in a row, on a phone: the words
		# over the buttons, which wrap. The browser's warning about keeping
		# models ran "This one for Studio" and "Got it" off the screen.
		if control is HBoxContainer and control.get_child_count() > 1 \
				and control.get_child(0) is Label \
				and (control.get_child(0) as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
			_words_over_buttons.call_deferred(control as HBoxContainer)


## A notice's row laid as its words over its buttons (_for_a_finger): the
## same controls, moved into a column, the buttons into a row that wraps.
func _words_over_buttons(row: HBoxContainer) -> void:
	if not is_instance_valid(row) or row.get_parent() == null:
		return
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", row.get_theme_constant("separation"))
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var buttons := HFlowContainer.new()
	buttons.alignment = FlowContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("h_separation", row.get_theme_constant("separation"))
	buttons.add_theme_constant_override("v_separation", row.get_theme_constant("separation"))
	var holder: Node = row.get_parent()
	holder.add_child(column)
	holder.move_child(column, row.get_index())
	var words: Control = row.get_child(0)
	# As wide as a phone has room for, the buttons wrapping under it; a
	# tablet's as wide as the room its panels leave the model at the least.
	(words as Label).custom_minimum_size.x = Phone.px(get_viewport(), 260.0) if Phone.wide() \
		else get_viewport().get_visible_rect().size.x - Phone.px(get_viewport(), 56.0)
	words.reparent(column, false)
	column.add_child(buttons)
	for child: Node in row.get_children():
		child.reparent(buttons, false)
	holder.remove_child(row)
	row.queue_free()


## Show or hide the parts list. Worked out on opening rather than kept
## up to date: it is a snapshot of a finished model, and recomputing it
## on every brick placed would be work for a panel nobody is looking at.
func _toggle_parts() -> void:
	if _inventory_made != null and _inventory_made.is_showing():
		_inventory_made.hide_list()
		return
	_inventory_held()
	if not _inventory.show_for(_world, _library, _store.scenery, _bar.model_name()):
		_bar.say("Nothing to list yet")


## Make it cheaper… by name (Find a command, Build › My collection; uxaudit8
## #5): the parts list open, and its own Make it cheaper once the lots are
## priced. Without the builder's BrickLink keys nothing is priced, so
## Settings › Shops, where they go, and the bar says why.
func make_cheaper() -> void:
	if not ShopPrices.has_keys():
		_controls.call("open_at", "shops")
		_bar.say("Make it cheaper needs your own BrickLink keys: add them here")
		return
	if _inventory_made == null or not _inventory_made.is_showing():
		_inventory_held()
		if not _inventory.show_for(_world, _library, _store.scenery, _bar.model_name()):
			_bar.say("Nothing to list yet")
			return
	await _inventory.call("cheaper_asked")


## The parts list with its find to type into: Edit, Select by, Part number
## or name.
func _find_parts() -> void:
	_inventory_held()
	if not _inventory.show_finding(_world, _library, _store.scenery, _bar.model_name()):
		_bar.say("Nothing to find yet")


# -- swapfind (APP_UX8 #9): Edit › Find and replace… -----------------------------

## The Find and replace bar (src/ui/find_replace_bar.gd), made the first time
## it opens.
var _find_replace_made: PanelContainer = null


## Edit › Find and replace…: the bar over the top of the model's room, what to
## find taken from the selection; in the layout for a finger, placed and
## sized as its panels are.
func _find_replace() -> void:
	if _find_replace_made == null:
		var bar: PanelContainer = Later.make(&"FindReplaceBar")
		bar.set("app", self)
		bar.set("say", func(line: String) -> void: _bar.say(line))
		_find_replace_made = bar
		_add_to_hud(bar)
		bar.add_to_group(FocusGuard.OVER)
		if _touch != null:
			_touch.place_panel(bar, Vector2(520.0, 480.0))
		else:
			# Seated again whenever the model's room moves or narrows, a
			# column opened beside it as much as the window resized: seated
			# only as the window changed, it stayed where it was when Stress
			# opened beside the bin and lay over Stress's Lift and Close.
			# The room's column too: it moves as a column opens to its left.
			_over_model.item_rect_changed.connect(_seat_find_replace)
			_over_model.get_parent().item_rect_changed.connect(_seat_find_replace)
	if _touch == null:
		_seat_find_replace()
	_find_replace_made.call("open")


## The bar across the middle of the top of the model's room.
func _seat_find_replace() -> void:
	var bar: Control = _find_replace_made
	if bar == null or _touch != null:
		return
	var room: Rect2 = _over_model.get_global_rect()
	var wide: float = clampf(room.size.x - 24.0, 360.0, 560.0)
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.position = Vector2(room.position.x + maxf((room.size.x - wide) * 0.5, 0.0),
		room.position.y + 12.0)
	bar.size = Vector2(wide, 0.0)
# end swapfind


# -- finishpass (APP_UX10 #9): Edit › Finish the surfaces… ------------------------

## The finishing pass's bar (src/ui/finish_bar.gd), made the first time it
## opens.
var _finish_made: PanelContainer = null


## Edit › Finish the surfaces…: the bar over the top of the model's room, as
## Find and replace's is, showing what the surface pass would lay before
## anything changes. In the layout for a finger it is one of the tools'
## panels (Motions', Simulate's): on a phone held upright a sheet under the
## model, the model and its ghost above it, as phonepanels laid them out.
## Placed as a dialog is, it took the whole of a 390 x 844 phone and the
## ghost it shows could not be seen (fpreview M4).
func _finish_surfaces() -> void:
	if _finish_made == null:
		var bar: PanelContainer = Later.make(&"FinishBar")
		bar.set("app", self)
		bar.set("say", func(line: String) -> void: _bar.say(line))
		_finish_made = bar
		if _touch != null:
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_seat_tool_panel(bar)
			bar.add_to_group(FocusGuard.OVER)
		else:
			_add_to_hud(bar)
			bar.add_to_group(FocusGuard.OVER)
			_over_model.item_rect_changed.connect(_seat_finish)
			_over_model.get_parent().item_rect_changed.connect(_seat_finish)
	if _find_replace_made != null and _find_replace_made.visible:
		_find_replace_made.call("close")
	if _touch == null:
		_seat_finish()
	await _finish_made.call("open")


## The bar at the top right of the model's room: its ghosts are drawn on the
## model, which the middle of the room holds.
func _seat_finish() -> void:
	var bar: Control = _finish_made
	if bar == null or _touch != null:
		return
	var room: Rect2 = _over_model.get_global_rect()
	var wide: float = clampf(room.size.x - 24.0, 340.0, 420.0)
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.position = Vector2(maxf(room.end.x - wide - 12.0, room.position.x), room.position.y + 12.0)
	bar.size = Vector2(wide, 0.0)
# end finishpass


## The parts list told what the bin is built from holds, so a part past it
## is marked over there as on the bin's tile: a set's, or the person's own
## bricks (From my bricks, OwnCounts); nothing for the whole library.
func _inventory_held() -> void:
	var from: SetBin = _bin.set_bin() if _bin != null else null
	# By name: the panel is made only when first shown (_make_inventory).
	_inventory.set("held", from.have if from != null else {})
	_inventory.set("held_title", from.title if from != null else "")


## A weak joint View, Stress's panel steps to (StressPanel): the part past
## it selected, and in view with [param around], what holds it, so the joint
## is seen between them.
func _show_weak(ids: Array, around: Array) -> void:
	if _verbs.select_found(ids) == 0:
		_bar.say(Keymap.filled("Hidden or locked — {show_all|shows everything}, {unlock|unlocks it}"))
		return
	var box: AABB = _selection_bounds()
	for id: Variant in around:
		var brick: BrickWorld.Brick = _world.get_brick(int(id))
		var part: Lbm.PartMesh = _library.mesh_for(brick.part_id) if brick != null else null
		if part != null and not _store.scenery.has(int(id)):
			box = box.merge((brick.transform * part.bounds).abs())
	_camera.frame(box, 1.6)


## Find in the parts list has selected (_show_found) since the model was
## last pressed: the next press, if it is a double-click's second, is the
## list's, and so is its release (_eat_release). Not by the time since: a
## frame over a big model held the second click for seconds.
var _found_last: bool = false
var _eat_release: bool = false


## The parts the parts list was asked for, selected and in view
## (InventoryPanel.chosen): where they are in the model. [param what] says
## what they are.
func _show_found(ids: PackedInt64Array, what: String) -> void:
	_found_last = true
	var count: int = _verbs.select_found(Array(ids))
	var left: int = ids.size() - count
	if count == 0:
		_bar.say(Keymap.filled("%s hidden or locked — {show_all|shows everything}, {unlock|unlocks it}") % [
			"It is" if left == 1 else "All %d are" % left])
		return
	_camera.frame(_selection_bounds())
	# One part buried in a building is selected and still out of sight:
	# x-ray is the way to see it.
	_bar.say("Selected %d: %s%s — I sees through to %s" % [count, what,
		"" if left == 0 else " (%d more hidden or locked)" % left,
		"it" if count == 1 else "them"])


## Start or leave the booklet. Editing while playback is on would place
## bricks into a model that is only half on screen, so the build steps
## are worked out once, on entry, from whatever is there.
## [param resume]: opened by the person, on the step they left this model's
## steps at (StepsBar.start); a set's Build it opens at the first.
func _toggle_steps(resume: bool = true) -> void:
	if _playback != null and _playback.is_playing():
		_playback.stop()
	# Pressed again while the steps are still being worked out: never mind.
	if _steps.is_starting():
		_steps.cancel_start()
		return
	if _steps.is_playing_back():
		_steps.stop()
		return
	if _world.brick_count() == 0:
		return
	# Simple shows the whole model, its timeline put away with Full's
	# controls (use_controls): a key opening it there hid steps behind a bar
	# nobody could see.
	if _layer == &"simple":
		return
	await _steps.start(_world, _library, _store.scenery, resume)
	# Opened on a step on the way (the first, or where it was left), framed
	# on it as a step pressed to is: the corner shop's step 1 was a lone 1×1
	# seen from across the room (uxaudit7 #7).
	if _steps.short_of_end():
		_frame_step()


## The tool bar's Booklet (stepsbar): how each step prints, in its panel
## beside the model, with the timeline its tools are for; again, put away.
## On a phone, the timeline's More, where its rows are.
func toggle_booklet() -> void:
	if _steps.booklet_panel == null:
		if not _steps.is_playing_back():
			await _toggle_steps()
		if _steps.is_playing_back():
			_steps.open_more()
		return
	if _steps.booklet_open():
		_steps.close_booklet()
		return
	# The parts' telling views (how each faces the reader in its parts box)
	# worked out on the workers while the timeline opens and the page is made:
	# one after another as the page laid out, they were 900 ms of the corner
	# shop's first page (reds12). By name: the first screen compiles no booklet.
	var parts: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if not parts.has(brick.part_id):
			parts[brick.part_id] = _library.mesh_here(brick.part_id)
	Later.script(&"BookletMaker").call("views_ahead", parts)
	# And the page editor's script compiled on a worker meanwhile, the first
	# time: made after the timeline opens, its making held the main thread
	# 325 ms, its compile among it (Later.make waits for this load).
	Later.script_in_background(&"PageEditor", null)
	# Opened here, the timeline is the Booklet's to shut again as it closes
	# (uxaudit7 #3: closed, it left the corner shop cut at step 16).
	var opening: bool = not _steps.is_playing_back()
	if opening:
		await _toggle_steps()
	if _steps.is_playing_back():
		_steps.show_booklet(true, opening)


func _on_model_changed() -> void:
	if _store != null:
		_store.touch()
	# Steps being worked out are for the model as it was.
	if _steps != null and _steps.is_starting():
		_steps.cancel_start()
		_steps_put_off = true


## Somebody changed the model by hand, so it is theirs now.
##
## Kept apart from _on_model_changed, which also fires for things the
## app did to itself — opening, clearing, the assistant rebuilding. Only
## a deliberate change taking the last part off lets an empty model be
## written over a file with parts in it (ModelStore.emptied).
func _on_model_edited() -> void:
	# What the model's change asked for at the frame's end (_edited_soon) is
	# done now, after it: a Delete went through all of this twice, its parts'
	# removed signals asking again for what it then did itself (perfbulk).
	_edit_coming = false
	# The model changed, by anyone: the first screen has done its work.
	if _studio_start != null:
		_studio_start.call("close", "edited")
	# A first change made: the copy's first acts have done their work (Send it
	# back, offered once that change is kept, stays).
	if _first_acts != null:
		_first_acts.changed(_send_back_wanted())
	# A band or a spring on a part just moved follows it, in the same step.
	if _flex != null:
		_flex.follow_moved()
	# Every other copy of a sub-assembly just edited follows it. Where one
	# cannot, the edit is taken back whole (Assemblies.after_edit): nothing
	# changed, so the model is not marked to be written, nor the floor moved
	# under it. A refused paint had the autosave write the model again
	# (flreview F2).
	if _verbs != null and _verbs.assemblies != null:
		_verbs.assemblies.after_edit()
		if not _verbs.assemblies.refused.is_empty():
			if _store != null:
				_store.unchanged()
			return
	if _store != null:
		_store.adopt()
		_store.touch()
	# A link's copy changed by the person a link reached: told once (loop2).
	if not _copy_changed and _on_copy():
		_copy_changed = true
		Account.tell_act(COPY_CHANGED)
	# A model's own baseplate taken off, or brought back by an undo: the
	# floor's plate goes back under it, or comes away.
	if _floor != null and _floor.is_stale():
		_lay_baseplate()
	elif _floor != null and _floor.follows():
		# Every part's box, read only for a model on no floor: on Orthanc,
		# on its plates, it was 25 to 60 ms of every edit, twice for most.
		_floor.follow(_model_bounds())
	# A step it took the last part off goes with its booklet look, in the
	# same undo (pullkept).
	if _store != null:
		_store.looks_follow_edit()
	# The timeline in the author's steps shows the model as it now is: a
	# part put down in the step showing, an undone step edit. (Worked out,
	# it is the order it was when opened, as it always was: on Orthanc the
	# working out takes five seconds.) Parts in hand are the model's, each in
	# its own step where it stood, so it is never worked out without them
	# (Builder._take_into_hand).
	if _steps != null and _steps.is_playing_back() and _steps.mode() == StepsBar.AUTHORS:
		_steps.refresh()
	# Changed with the timeline put away: it opens on the last step, the model
	# as it now is (StepsBar.edited).
	if _steps != null and not _steps.is_playing_back():
		_steps.edited(_world)
	# A figure put down where the timeline does not show it (its step after
	# the one showing): stepped on to it, and said (figreview2 F6).
	if _steps != null and not _builder.put_unseen.is_empty():
		_show_put_unseen()


## A figure put down in its own step, after the one the timeline shows
## (Builder.put_unseen): the timeline goes to that step, which shows it, and
## the line says where it went. Put down after a step back, it was in no step
## shown, and nothing said so (figreview2 F6).
func _show_put_unseen() -> void:
	var ids: PackedInt64Array = _builder.put_unseen
	_builder.put_unseen = PackedInt64Array()
	var last: Instructions.Step = _last_step_of(ids)
	if last == null:
		return
	_steps.refresh(last.number, last.callout_step if last.callout > 0 else 0, _steps.steps())
	_bar.say("Moved %s to step %d" % [Builder._many(ids.size()), last.number])


## The last step that holds any of [param ids], where some of them are past
## the step the timeline shows; null where it shows them all (or none is in
## a step).
func _last_step_of(ids: PackedInt64Array) -> Instructions.Step:
	if not _steps.is_playing_back() or _builder.shown_only(ids).size() == ids.size():
		return null
	var last: Instructions.Step = null
	for step: Instructions.Step in _steps.steps():
		for brick_id: int in ids:
			if step.brick_ids.has(brick_id):
				last = step
				break
	return last


## [method _on_model_edited] at the end of this frame, once however many
## parts were placed or taken off in it. What it does is for the whole model
## (the floor asks every part whether it is a baseplate): once a part,
## taking all of Orthanc off held the window for a minute (2026-10-13,
## command_probe).
func _edited_soon() -> void:
	if _edit_coming:
		return
	_edit_coming = true
	_edited_now.call_deferred()


var _edit_coming: bool = false


func _edited_now() -> void:
	# Done already this frame, asked for before the frame's end (_settle_edit).
	if not _edit_coming:
		return
	_edit_coming = false
	_on_model_edited()


## The edit [method _edited_soon] put off to the frame's end, done now: a
## Build together session reads the model only as the copies of its
## sub-models leave it (Together.settle_edit).
func _settle_edit() -> void:
	if _edit_coming:
		_edited_now()


## File, Render….
func open_render() -> void:
	_builder.hide_preview()
	_render.open()


## Tools › Render queue… and Render each saved view: Render opened on its
## Queue tab, where the queue's list and the saved views are (uxaudit5 #2).
func open_render_queue() -> void:
	open_render()
	_render.call("show_queue")


## Make, Cable, hose or chain…; Make, Reshape the hose or chain.
func open_flex() -> void:
	if _measure != null:
		_measure.leave()
	_flex.open()


func reshape_flex() -> void:
	var path: String = _flex.selected_item()
	if path.is_empty() or not _flex.reshape(path):
		_bar.say("Select a hose, a tube or a chain first")


func can_reshape_flex() -> bool:
	return _flex != null and not _flex.selected_item().is_empty()


## Tools, Build together…, Share's Invite to build and the app bar's faces:
## at a desk under the studio's frame, the right column's Together tab beside
## the Inspector, the model in sight and in reach (uxfixJ, uxaudit5 item 7:
## it was a dialog over the dimmed model); on a phone, or with no right
## column (Simple), its sheet or dialog as before.
func open_together() -> void:
	_make_together_dialog()
	if _together_docks() and bool(_together_dialog.get("docked")):
		var inspector: Control = _frame.inspector
		inspector.call("lend_together", _together_dialog)
		inspector.call("choose", "Together")
		if _props_dock != null and not _props_dock.is_open():
			_props_dock.set_open(true)
		_show_rails()
	_together_dialog.open()


## This week's quick build as the studio's first screen was told it
## (StudioStart's answer, api/_prompts.js promptNow; asked as the studio
## starts, signed in or out), or {} before it came or when there is none:
## the line the first build's end offers beside Keep building (FirstBuild,
## oneroom, community1's item 4).
func week_now() -> Dictionary:
	var answer: Variant = _studio_start.get("answer") if _studio_start != null else null
	var prompt: Variant = (answer as Dictionary).get("prompt") if answer is Dictionary else null
	return prompt if prompt is Dictionary else {}


## This week's quick build started from the first build's end: a copy of
## its template on the baseplate, as Welcome back's Start opens it.
func start_week(template: String) -> void:
	_start_copy(template)


## This week's quick build whose template is [param template] ({} for none):
## as the studio was told it for the copy (ModelStore.prompt_now, from
## ?op=prompt_of), else as the first screen was (week_now), the template
## named in its Start (/app?copy=<template>).
func _week_of(template: String) -> Dictionary:
	if not SharedModels.is_id(template):
		return {}
	if _store.remixed_from == template and not _store.prompt_now().is_empty():
		return _store.prompt_now()
	var week: Dictionary = week_now()
	var start: String = str(week.get("start", "")) if week.get("start") is String else ""
	return week if start.get_slice("copy=", 1).get_slice("&", 0) == template else {}


## The week's bar's Enter it: Share opened on the copy with it listed in the
## gallery (an entry is a model in the gallery with its maker's name), so
## its one primary, Publish, enters it (SharePanel.list_for_entry; the
## account asked for first where there is none).
func _enter_week() -> void:
	if not _viewing.is_empty() or not _built:
		return
	if not _share_panel.visible:
		_share_panel.open()
	_share_panel.call("list_for_entry")


## The first build's end, Build it with a friend (reds10): a Build together
## session started on the house and its invite link copied, in one press;
## the account asked for in place first where there is none (the session's
## door, TogetherDialog._door), and the session's tab open with the link.
func build_with_friend() -> void:
	if not _viewing.is_empty() or not _built:
		return
	open_together()
	_together_dialog.call("start_and_copy")


## Share's Invite to build: the session's tab (or sheet), a session started
## first when none is live, so its link is there to copy and send.
func _invite_to_build() -> void:
	open_together()
	if not bool(_together.get("live")) and _together_dialog.has_method("_on_start"):
		_together_dialog.call("_on_start")


## Build together's panel, made once, and made the column's tab where it
## docks (_dock_together).
func _make_together_dialog() -> void:
	if _together_dialog == null:
		_together_dialog = Later.make(&"TogetherDialog")
		_together_dialog.together = _together
		add_child(_together_dialog)
		_together_dialog.connect("name_given", _save_together_name)
		_together_dialog.connect("name_declined", _together_name_done)
		_together_dialog.set("ask_name", _together_name_wanted)
		# togetherguest: a name alone lets somebody sent the link in; Sign in
		# instead is the door as before; and once somebody is out, their
		# parts' fate is the owner's.
		_together_dialog.connect("guest_join_asked", _join_as_guest)
		_together_dialog.connect("guest_sign_in_asked", _together_guest_sign_in)
		_together.connect("removed", _together_dialog.offer_take_away)
	if _together_docks():
		# Up in its dialog still (opened in Simple, then Full chosen): it
		# stays that dialog until it is shut, and docks the next time.
		if not bool(_together_dialog.get("docked")) and not bool(_together_dialog.call("is_up")):
			_dock_together()
	elif bool(_together_dialog.get("docked")):
		# No right column now (Simple): its dialog again, waiting here, the
		# column's tab given back; docked again next time there is one.
		_frame.inspector.call("lend_together", null)
		_together_dialog.call("undock")
		_together_dialog.get_parent().remove_child(_together_dialog)
		add_child(_together_dialog)


## Whether Build together opens as the right column's tab: under the frame,
## at a desk, in Full, with the inspector made.
func _together_docks() -> bool:
	return _frame != null and _phone == null and _layer == &"full" and _props_dock != null \
		and _frame.inspector != null and _viewing.is_empty()


## Build together's panel made the column's tab once: its Inspector tab puts
## it away (the session going on), and the tab goes with the session.
func _dock_together() -> void:
	if bool(_together_dialog.get("docked")):
		return
	_together_dialog.call("dock")
	var inspector: Control = _frame.inspector
	_together_dialog.set("close_control", (inspector.get("tabs") as Dictionary).get("Inspector"))
	_together_dialog.set("put_away", _put_together_away)
	if not inspector.is_connected("page_chosen", _together_page_chosen):
		inspector.connect("page_chosen", _together_page_chosen)


## The right column's Inspector tab pressed while Build together's is lent.
func _together_page_chosen(page: String) -> void:
	if page == "Inspector":
		_put_together_away()


## The column back to the Inspector: Build together's tab stays beside it
## while a session is live, and goes once none is.
func _put_together_away() -> void:
	if _frame == null or _frame.inspector == null:
		return
	var inspector: Control = _frame.inspector
	inspector.call("choose", "Inspector")
	if _together_made == null or not bool(_together_made.get("live")):
		inspector.call("lend_together", null)
	_show_rails()


## The session as it is now, wherever it shows: the app bar's faces beside
## Share, and the right column's Together tab kept while it is live.
func _show_together() -> void:
	if _together_made == null:
		return
	var live: bool = bool(_together_made.get("live"))
	_bar.show_builders(_together_made.get("people") as Array, _together_made, live)
	if live:
		_check_together_name()
	# A session joined by its link, at a desk: its tab beside the Inspector
	# from the start, the Inspector still shown.
	if live and _together_dialog == null and _together_docks():
		_make_together_dialog()
	if _frame != null and _frame.inspector != null and _together_dialog != null \
			and bool(_together_dialog.get("docked")):
		var inspector: Control = _frame.inspector
		if live and not bool(inspector.call("together_lent")):
			inspector.call("lend_together", _together_dialog)
			_together_dialog.visible = true
		elif not live and str(inspector.call("chosen")) != "Together":
			inspector.call("lend_together", null)
	_show_rails()


## Somebody who joined a live session with no name of their own (no profile)
## was shown to the others as "Builder 2" (uxaudit7; the lead's call, 12-10):
## asked once, in Build together's panel, "What should the others call
## you?", and what they type saved as their profile's name by
## api/people.js's own save, its rules and all (_save_together_name). Never
## the session's owner, never for one under 13 (no profile is theirs to
## make), never with a name, and once an account on this device: saved or
## "Not now". Nothing of their email
## is shown or used.
var _together_name_wanted: bool = false
## The session (its link) whose name was looked into: once a session, not at
## each of its changes (a pointer moving is one).
var _together_name_for: String = ""


func _check_together_name() -> void:
	if _together_name_wanted or _account == null or not _account.signed_in() or _account.over_13 != true:
		return
	# In as a guest, by the name they typed (togetherguest): theirs already.
	if _together != null and not (_together.get("guest") as Dictionary).is_empty():
		return
	# Never the session's owner (uxaudit10, the third audit to see it): the
	# question is a guest's, in somebody else's build. The owner started it
	# from their own studio, and the others came by the owner's invitation.
	if _together != null and bool(_together.get("owns")):
		return
	var session: String = str(_together_made.get("link"))
	if session == _together_name_for:
		return
	_together_name_for = session
	var asked: Array = ShellPrefs.value("together_name_asked") as Array
	if asked.has(_account.user_id):
		return
	var asked_for: String = _account.user_id
	var named: Variant = await _own_profile_name()
	if named is String and not (named as String).is_empty():
		# A name already: never asked.
		_together_name_done()
		return
	# No word on it, or it changed hands meanwhile: nothing asked this time.
	if named == null or _account.user_id != asked_for or _together_made == null \
			or not bool(_together_made.get("live")):
		return
	_together_name_wanted = true
	if _together_dialog != null:
		_together_dialog.set("ask_name", true)
	# Its tab folded (where the columns take turns): said where it is.
	if _props_dock == null or not _props_dock.is_open():
		_bar.say(tr("Tell the others your name: Build together, on the right."))


## The signed-in account's own profile name as the deployment says it ("" for
## none), or null when it could not be asked.
func _own_profile_name() -> Variant:
	var token: String = await _account.access_token()
	if token.is_empty():
		return null
	var result: Array = await PageFetch.ask(self, Deployment.api_base() + "/api/people?op=feed_count",
		PackedStringArray(["authorization: Bearer " + token]), HTTPClient.METHOD_GET, "", 20.0)
	if int(result[0]) != HTTPRequest.RESULT_SUCCESS or int(result[1]) != 200:
		return null
	var said: Variant = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8())
	if not said is Dictionary:
		return null
	var me: Variant = (said as Dictionary).get("me")
	return str((me as Dictionary).get("name", "")).strip_edges() if me is Dictionary else ""


## Asked once: saved, or "Not now".
func _together_name_done() -> void:
	_together_name_wanted = false
	if _together_dialog != null:
		_together_dialog.set("ask_name", false)
	if _account == null or _account.user_id.is_empty():
		return
	var asked: Array = (ShellPrefs.value("together_name_asked") as Array).duplicate()
	if not asked.has(_account.user_id):
		asked.append(_account.user_id)
		ShellPrefs.put("together_name_asked", asked)


## [param called] saved as the profile's name (Build together's question).
## What the deployment refuses of the name is said under the field.
func _save_together_name(called: String) -> void:
	var saved: Dictionary = await save_profile_name(called)
	if bool(saved.get("ok", false)):
		_together_name_done()
		_bar.say(tr("The others see you as %s.") % str(saved["name"]))
		return
	if _together_dialog != null:
		_together_dialog.call("name_refused", str(saved["why"]))


## [param called] saved as the signed-in account's profile name, for one with
## no profile yet (Build together's question, the village's "The name on
## your plot"): {ok, name} or {ok: false, why}. A profile needs a handle too:
## made from the name itself (letters and digits, a number after it), a
## taken one tried again with another number. [param why] is the
## deployment's own words where it refused the name.
func save_profile_name(called: String) -> Dictionary:
	var token: String = await _account.access_token() if _account != null else ""
	var trouble: String = tr("Could not save just now. Try again in a minute.")
	for attempt: int in 5:
		if token.is_empty():
			break
		var handle: String = _handle_from(called if attempt < 4 else "")
		var result: Array = await PageFetch.ask(self, Deployment.api_base() + "/api/people?op=profile",
			PackedStringArray(["authorization: Bearer " + token, "content-type: application/json"]),
			HTTPClient.METHOD_POST, JSON.stringify({"handle": handle, "name": called}), 20.0)
		var status: int = int(result[1]) if int(result[0]) == HTTPRequest.RESULT_SUCCESS else 0
		var said: Variant = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8()) \
			if status > 0 else null
		var error: String = str((said as Dictionary).get("error", "")) if said is Dictionary else ""
		if status == 200:
			if _account_panel != null:
				_account_panel.ask_feed(true)
			return {"ok": true, "name": str((said as Dictionary).get("name", called)) if said is Dictionary else called}
		# The handle made from it taken (or not to be had): another number.
		if status == 409:
			continue
		if status in [400, 422] and not error.is_empty():
			trouble = error.left(1).to_upper() + error.substr(1) + ("" if error.ends_with(".") else ".")
		break
	return {"ok": false, "why": trouble}


## A handle for [param called]: its letters and digits, a hyphen for the rest,
## at most 18, and a number after them; "builder" and a number for a name with
## too few of either.
static func _handle_from(called: String) -> String:
	var plain: String = ""
	for letter: String in called.to_lower():
		var code: int = letter.unicode_at(0)
		plain += letter if (code >= 97 and code <= 122) or (code >= 48 and code <= 57) else "-"
	while plain.contains("--"):
		plain = plain.replace("--", "-")
	plain = plain.lstrip("-").rstrip("-").left(18).rstrip("-")
	if plain.length() < 3:
		plain = "builder"
	return "%s-%d" % [plain, randi_range(100, 9999)]


## Tools, Comments… and a part's Comment on this part: the comments pinned to
## the model's parts, and a new one on the part selected, a panel of the tools'
## column (uxfixK, uxaudit6 item 7): the right column's Comments tab at a desk,
## the tools' sheet on a phone, the model in reach to select the part it asks
## for. It was a dialog that dimmed the model and held the window while it
## said "Select a part".
func open_pins() -> void:
	if _pins_panel == null:
		_pins_panel = Later.make(&"PinsPanel")
		_pins_panel.together = _together
		_pins_panel.store = _store
		_pins_panel.builder = _builder
		_pins_panel.world = _world
		_pins_panel.camera = _camera
		_pins_panel.visible = false
		_seat_tool_panel(_pins_panel)
	_pins_panel.open()


## A Build together link opened: joined once whatever was here is back and
## somebody is signed in (_on_account_changed asks again then).
## In a Build together session as a guest, and signed in since (reds10): a
## member of it with the account from now on, never joined again, once the
## age question and the beta's welcome are answered (Account.wholly_in), as
## every act asked waits; and, a member already, chat asked again once that
## question is answered (Together.become_member). Their name offered to keep
## when the session asks a builder with no name for one.
func _become_together_member() -> void:
	if _together_made == null or not bool(_together_made.get("live")) or _account == null \
			or not _account.signed_in() or not _account.wholly_in():
		return
	var trouble: String = await _together_made.call("become_member")
	if not trouble.is_empty():
		_bar.say(tr(trouble))


func _maybe_join_together() -> void:
	if not _first_open_done or _account == null or (_together_made != null and _together_made.live):
		return
	if not _account.signed_in():
		# Signed out: the session's tab asks their name, and that is all it
		# takes (togetherguest); Sign in instead puts up the door, which says
		# what the link is for. Not while the session kept here is still
		# being looked at (CHECKING).
		if _account.state == Account.State.SIGNED_OUT:
			_together_guest_ask()
		return
	# In by a code with the age question or the beta's welcome still up: the
	# join waits until they are answered, as every act asked does
	# (Account.wholly_in), and the next change of the account comes back here.
	if not _account.wholly_in():
		return
	# The session this tab was in before a reload or a restart, gone back
	# into by itself: its model is the session's, so nothing is asked.
	var kept: String = TogetherLink.kept_secret() if not _together_tried else ""
	_together_tried = true
	if _together_wanted.is_empty() and kept.is_empty():
		return
	var secret: String = _together_wanted if not _together_wanted.is_empty() else kept
	_together_wanted = ""
	_set_address("")
	var trouble: String = await _together.join(secret, secret == kept)
	# In by their account (signed in while its invitation was up as a
	# guest's, _together_invite_early): the guest's question goes.
	_drop_guest_invite()
	if not trouble.is_empty():
		_bar.say(trouble)
		return
	# Gone back into after a reload: said, not a panel over the model.
	if secret == kept:
		_bar.say("Back in the session: %s" % _store.title)
		return
	# Where the columns take turns (under SIDES_BOTH_FROM: a tablet, a small
	# laptop), the session's tab opened would fold the parts to their rail,
	# and the guest came in with no parts, no search and no colours
	# (uxaudit7 #6). They land on Parts; who is here is the app bar's faces,
	# and the session's tab is on the right rail, a press away.
	if _columns == "turns" and _together_docks():
		_land_joined_on_parts()
		return
	open_together()


## A guest just in, where the columns take turns: Parts open beside the model,
## Build together's tab lent to the right column (on its rail while that is
## folded), and the status line saying where each is.
func _land_joined_on_parts() -> void:
	_make_together_dialog()
	_frame.inspector.call("lend_together", _together_dialog)
	_together_dialog.visible = true
	if _frame.left != null:
		_frame.left.call("choose", "Parts")
	if not _bin_dock.is_open():
		_bin_dock.set_open(true)
	_show_rails()
	_bar.say(tr("You're in: what you put down shows for all. Chat is on the right."))


## The link the door was last put up for ([method _together_door]): once a link.
var _together_door_for: String = ""
## The link the guest's name was last asked for ([method _together_guest_ask]).
var _together_guest_for: String = ""
## The link a guest is joining by, held from the question to the join.
var _together_guest_link: String = ""


## A Build together link opened by somebody signed out (togetherguest,
## beatall #9): the session's tab, where the columns are, or its sheet, asks
## "What should the others call you?" in the field the name question uses,
## over whose build of what; Join the build lets them in with that name and
## no account (_join_as_guest). Sign in instead is the door as it was
## (_together_door). A link that opens nothing (404), a build that ended
## (410) or a link its owner turned off says so on the status line, and the
## studio is theirs to build in alone.
func _together_guest_ask() -> void:
	if _together_wanted.is_empty() or _together_guest_for == _together_wanted:
		return
	var secret: String = _together_wanted
	_together_guest_for = secret
	var told: Dictionary = await TogetherLink.invitation(self, Deployment.api_base(), secret)
	if _account.signed_in() or _together_wanted != secret:
		return
	if int(told["code"]) in [404, 410] or bool(told["off"]):
		_together_wanted = ""
		_set_address("")
		_drop_guest_invite()
		_bar.say(tr("That build has ended.") if int(told["code"]) == 410 else tr("The owner turned this link off.")
			if bool(told["off"]) else tr("That Build together link opens nothing."))
		return
	_make_together_dialog()
	_together_guest_link = secret
	_together_dialog.set("guest_invite", {"secret": secret,
		"words": TogetherLink.guest_words(str(told["by"]), str(told["title"]))})
	open_together()


## A Build together link opened (?together=): its invitation up as the studio
## first shows, in the session's tab or its sheet, the name asked at once
## (uxaudit10: the guest's first seconds were an empty studio, Parts open and
## "Nothing built yet: pick a part", until the account and the invitation
## had answered, and then the panels flipped). Its words are the plain ones
## until the server says whose build of what (_together_guest_ask), and Join
## the build works from the first frame: the join itself says what the link
## no longer opens. Not for somebody signed in already, whom the join takes
## in (_maybe_join_together).
func _together_invite_early() -> void:
	if _together_wanted.is_empty() or not _viewing.is_empty() or _account == null or _account.signed_in():
		return
	_make_together_dialog()
	_together_guest_link = _together_wanted
	_together_dialog.set("guest_invite", {"secret": _together_wanted, "words": TogetherLink.guest_words("", "")})
	open_together()


## The invitation put away, the studio theirs alone: the link opened nothing,
## or they are in by their account.
func _drop_guest_invite() -> void:
	_together_guest_link = ""
	if _together_dialog == null or (_together_dialog.get("guest_invite") as Dictionary).is_empty():
		return
	_together_dialog.set("guest_invite", {})
	if _together != null and bool(_together.get("live")):
		return
	if Phone.on():
		_together_dialog.close()
	else:
		_put_together_away()


## Join the build pressed with [param called] typed: in as a guest, with no
## account. What the server refused of the name (or why it let nobody in) is
## said under the field, to change and try again.
func _join_as_guest(called: String) -> void:
	var secret: String = _together_guest_link
	if secret.is_empty():
		return
	var trouble: String = await _together.join_as_guest(secret, called)
	if not trouble.is_empty():
		_together_dialog.call("name_refused", tr(trouble))
		return
	_together_guest_link = ""
	_together_wanted = ""
	_set_address("")
	_together_dialog.set("guest_invite", {})
	# Where the columns take turns, Parts open beside the model to build
	# with at once, as an account that joins lands (uxaudit7 #6); on a phone
	# the sheet the name was asked in goes, the model and its Parts a tap
	# away; at a desk the session's tab stays beside the model.
	if Phone.on():
		_together_dialog.close()
	elif _columns == "turns" and _together_docks():
		_land_joined_on_parts()
	else:
		open_together()
	_bar.say(tr("You're in as %s. What you put down shows for everyone, named as yours.") % called)


## Sign in instead: the door, which says whose build of what they are
## joining, and joins them once they are in (_maybe_join_together).
func _together_guest_sign_in() -> void:
	if _together_dialog != null:
		_together_dialog.set("guest_invite", {})
	_together_door_for = ""
	_together_door()


## A Build together link opened by somebody signed out (invitepage,
## 2026-12-09): the door (Account.ask, the one every act that needs an
## account goes through, trystudio) says whose build of what they are
## joining, from what the link's own page is told (TogetherLink.invitation),
## "Sign in to join Ann’s build of “Kingfisher Lock”", and what signing in
## then does under it. Once they are in, _on_account_changed joins them
## (_maybe_join_together). A link that opens nothing (404) or a build that
## ended (410) asks nothing: the studio is theirs to build in, and the join
## says why once they are in. Not now leaves them building.
func _together_door() -> void:
	if _gate == null or _together_wanted.is_empty() or _together_door_for == _together_wanted:
		return
	var secret: String = _together_wanted
	_together_door_for = secret
	var told: Dictionary = await TogetherLink.invitation(self, Deployment.api_base(), secret)
	# In meanwhile, or another link asked for since: nothing to say for this one.
	if _account.signed_in() or _together_wanted != secret or int(told["code"]) in [404, 410]:
		return
	_account.ask(TogetherLink.door_words(str(told["by"]), str(told["title"])), TogetherLink.door_reason())


## Export's picture and shop lists (Exports), made the first time something
## asks for them ([member _exports]): Export's menu, a share's picture, a
## parts list for a shop, a browser's Download all.
func _make_exports() -> void:
	var made: Node = Later.make(&"Exports")
	made.world = _world
	made.library = _library
	made.scenery = _store.scenery
	made.say = _bar.say
	made.named = _bar.model_name
	made.store = _store
	_exports_made = made
	add_child(made)
	made.picture.world = _world
	made.picture.camera = _camera
	made.picture.scenery = _store.scenery
	# Typed here: a plain array set on the picture by name is refused.
	var aside: Array[Node3D] = [_builder, _turning, _shell.see_inside.frame, _floor.grid_node(),
		_floor.shadow_node(), _shell.grid, _reference]
	made.picture.aside = aside
	made.picture.shown_again = _verbs.apply_hidden


## Build together's session (Together), made the first time it is needed
## ([member _together]). Its code, 0.1 MB, was compiled before a first
## visit's window was drawn (leaves, 2026-11-05).
func _make_together() -> void:
	var made: Node = Later.make(&"Together")
	made.world = _world
	made.builder = _builder
	made.store = _store
	made.account = _account
	made.bar = _bar
	made.camera = _camera
	made.base_url = Deployment.api_base()
	made.said.connect(func(words: String) -> void: _bar.say(words))
	made.watched_ended.connect(_keep_watched)
	# A session begun or joined over the example car makes it the session's:
	# a guest's parts land past the history and the session forgets the
	# history as it starts and ends, so history_depth() == 0 no longer means
	# nothing was done. Simple over the car (_simple_over_example) cleared it
	# without asking (carreview, 2026-11-28).
	made.changed.connect(func() -> void:
		if made.live:
			_sample_untouched = false)
	# Who is in it, beside Share and in the column's tab (uxfixJ); the faces
	# pressed open the tab.
	made.changed.connect(_show_together)
	_bar.builders_pressed.connect(open_together)
	# An edit the copies of its sub-model have not yet followed, or refused
	# (_edited_soon, at the frame's end), done before the session reads the
	# model: one taken back is never sent at all.
	made.settle_edit = _settle_edit
	# Following someone's view: the model's column framed in their colour.
	made.banner_parent = _over_model
	# Where this person is working, for the others' view: the part under the
	# mouse, a few times a second while in a session.
	# Looked for again only when the mouse, the view or the model moved: a
	# look under the mouse four times a second on a model standing still
	# was the owner's page held to 27 frames a second (the flow, 2026-10-24).
	made.pointer_at = func() -> Variant:
		var mouse: Vector2 = get_viewport().get_mouse_position()
		var looked: Array = [mouse, _camera.global_transform, _world.revision]
		if looked == _pointer_key:
			return _pointer_found
		_pointer_key = looked
		_pointer_found = null
		if _verbs == null or _over_panel_at(mouse):
			return null
		var under: int = _verbs.brick_at(mouse)
		var brick: BrickWorld.Brick = _world.get_brick(under) if under != 0 else null
		_pointer_found = brick.transform.origin if brick != null else null
		return _pointer_found
	# A check's change made as Claude makes one: the same tools, answered here.
	# Claude's connector's: made with the assistant's panel, if not yet.
	made.run_tool = func(name: String, arguments: Dictionary) -> String:
		var answering: Node = _connector.get("rpc")
		var got: Variant = await answering.answer_rpc({"jsonrpc": "2.0", "id": 1,
			"method": "tools/call", "params": {"name": name, "arguments": arguments}}, "",
			Later.script(&"CommandSocket").TOGETHER)
		var said := PackedStringArray()
		for block: Variant in ((got as Dictionary).get("result", {}) as Dictionary).get("content", []):
			if (block as Dictionary).get("type", "") == "text":
				said.append(str((block as Dictionary).get("text", "")))
		return "\n".join(said)
	_together_made = made
	add_child(made)
	_verbs.together = made
	_pins_view.together = made


## Build, Motions….
func open_pose() -> void:
	_builder.hide_preview()
	if _shown(_simulate_made):
		_simulate_made.close()
	if _shown(_hidden_colours_made):
		_hidden_colours_made.close()
	_pose.open()


## Whether the model on the baseplate is one to offer hidden colours for:
## big, and built in sections (HiddenColours.worth_offering).
func _offers_hidden_colours() -> bool:
	return SeenParts.possible() and HiddenColours.worth_offering(_world, _store.scenery)


## Tools, Colour the hidden parts…, grouped [param how] (HiddenColours
## .MODES), or as last chosen.
func open_hidden_colours(how: String = "") -> void:
	_builder.hide_preview()
	if _shown(_pose_made):
		_pose_made.close()
	if _shown(_simulate_made):
		_simulate_made.close()
	await _hidden_colours.open(how)


## Tools, Simulate mechanism…: the Select tool in hand, so a click on an
## axle or a crank drives it rather than putting a part down.
func open_simulate() -> void:
	_builder.hide_preview()
	if _shown(_pose_made):
		_pose_made.close()
	if _shown(_hidden_colours_made):
		_hidden_colours_made.close()
	_verbs.set_mode("select")
	await _simulate.open()


func _open_figures() -> void:
	_builder.hide_preview()
	_figures.open()


## Hold a figure from the builder the way a part is held: the next click
## on a stud stands it there.
func _hold_figure(figure: Minifig) -> void:
	_builder.hold_figure(Later.script(&"FigureTool").parts_of(figure, _library), figure.name)
	var fetching: int = 0
	for part_id: String in figure.part_ids():
		if not _library.is_resident(part_id) and _library.request_mesh(part_id, true):
			fetching += 1
	_bar.say(Keymap.filled("Placing %s — click a stud, {rotate_held|turns it}, Esc stops%s")
		% [figure.name, " (fetching %d parts…)" % fetching if fetching > 0 else ""])
	_refresh_preview()


func _on_part_chosen(part_id: String) -> void:
	# A rubber band, a spring or a shock is laid on what it goes round or
	# between, not put down: Build's flexible part tool takes it.
	if _flex != null and FlexTool.lays_part(part_id):
		if _measure != null:
			_measure.leave()
		_builder.drop_figure()
		_builder.empty_hand()
		_flex.open_with(part_id)
		return
	_builder.drop_figure()
	# A part picked lets go of whatever was carried first, a move back where
	# it was and a copy put away: kept, the next click or drag put the copy
	# down in place of the part picked (w5rev F3a).
	_builder.empty_hand()
	_builder.held_part = part_id
	# A part picked is a part in hand, to put down.
	if _verbs != null:
		_verbs.set_mode("place")
	# On the web most parts are a request away rather than resident. Ask
	# for it as soon as it is picked, so it is usually there by the time
	# the cursor reaches the model.
	if not _library.is_resident(part_id):
		_library.request_mesh(part_id, true)
		# And say so. Until the bytes land there is no ghost and a click
		# does nothing, which reads as the app being broken rather than
		# as the app waiting — and on a slow connection that is several
		# seconds of it.
		_bar.say("Fetching %s…" % _part_said(part_id))
	_refresh_preview()


## A part taken from the keyboard (the bin's or the parts dock's Enter): the
## keys aim what is in hand.
func _on_part_chosen_by_keys() -> void:
	_aim_by_keys = true
	_refresh_preview()


## A part dragged out of the bin or the parts dock: in hand from the start of
## the drag (part_chosen), its ghost after the pointer over the model, and put
## down where it is let go. Let go over a panel, it stays in hand.
func _on_part_drag_moved(at: Vector2) -> void:
	if _over_panel_at(at):
		_builder.hide_preview()
	else:
		_refresh_preview(at)


func _on_part_dropped(let_go: Vector2) -> void:
	var at: Vector2 = _true_point(let_go)
	if _over_panel_at(at) or _store.laying:
		return
	_aim_at(at)
	_builder.place()
	_refresh_preview(at)


## The parts browser (PartsDock), made the first time it is asked for and
## wired to the very handlers the bin's tiles are: a click or a drag from it
## puts down what the bin's would. The studio mounts it in its left dock
## (studioshell) and the phone as its Parts sheet; nothing is mounted here.
func parts_dock() -> Control:
	if _parts_dock != null:
		return _parts_dock
	_parts_dock = Later.make(&"PartsDock")
	_parts_dock.library = _library
	_parts_dock.thumbnails = _thumbnails
	_parts_dock.builder = _builder
	_parts_dock.by_finger = _phone_wanted()
	_parts_dock.part_chosen.connect(_on_part_chosen)
	_parts_dock.chose_by_keyboard.connect(_on_part_chosen_by_keys)
	_parts_dock.color_chosen.connect(_on_color_chosen)
	# A swatch of its palette pressed paints what is selected, as everywhere
	# (pick_colour): it only set the colour in hand (uxaudit4 item 1).
	_parts_dock.swatch_pressed.connect(_on_swatch_pressed)
	# Its colours grown into the whole picker in place (splitpanel): dressed as
	# the inspector's popover is, and the picker in sight for the keys.
	_parts_dock.set(&"dress_picker", _dress_picker)
	_parts_dock.connect(&"picker_shown", func(picker: ColourPicker) -> void: _colour_picker = picker)
	_parts_dock.part_drag_moved.connect(_on_part_drag_moved)
	_parts_dock.part_dropped.connect(_on_part_dropped)
	# A construction from Techniques held whole, as the bin's is.
	_parts_dock.construction_chosen.connect(func(parts: Array, what: String) -> void:
		_verbs.hold(parts, what))
	# A set built from (My collection's Build from, ?parts=, a set's number
	# typed): the bin keeps the set, its counts and its booklet; the browser
	# shows them.
	_parts_dock.set_source = _bin
	# A double-click on a tile swaps the selection for it (Verbs.replace).
	_parts_dock.verbs = _verbs
	# Replace…'s Like this, listed and swapped by the bin's own (Shell._replace).
	_parts_dock.like_parts = func(needles: PackedStringArray) -> Array:
		return _bin.call("_liked", needles) if _bin != null else []
	_parts_dock.like_swap = func(part_id: String) -> void:
		if _bin != null:
			_bin.call("_on_part", part_id)
	return _parts_dock


## A part by the name its tile shows ("Brick 2 × 4"), its number where the
## catalogue has none: the status bar said "3001 ready" when a part came,
## a number a first visitor never typed and does not know (ux12).
func _part_said(part_id: String) -> String:
	var info: PartLibrary.PartInfo = _library.parts.get(part_id) if _library != null else null
	return PartsBin.said_name(info) if info != null else part_id


func _on_part_fetched(part_id: String) -> void:
	# Not there yet is not the same as not there: a model opened on the
	# web before its parts were fetched gets them as they come: where the
	# file has them, which is no edit (ModelStore.as_opened).
	_store.as_opened(func() -> void:
		if _store.place_awaited(part_id) > 0:
			_on_landed())
	# And in the window's other documents (documents step 4), each on its own
	# model: a part one of them waits for comes once, shown or not.
	if _docs.docs.size() > 1:
		for doc: ModelDocument in _docs.docs:
			if doc.store == null or doc.store == _store or doc.store.awaited.is_empty():
				continue
			var waiting: ModelStore = doc.store
			Builder.on(Builder.Intent.new("", doc.ticket()), func() -> void:
				waiting.as_opened(func() -> void: waiting.place_awaited(part_id)))
	if _builder.held_part == part_id:
		_refresh_preview()
		if _in_hand(part_id):
			_bar.say("%s ready to put down" % _part_said(part_id))


## Whether [param part_id], the builder's part, is in the person's hand: Full's
## place mode, or the brick chosen in Simple's tray (SimpleLayer._held reads
## it the same way). The builder keeps a part with nothing in hand, and its
## shape arriving then said "Brick 2 × 4 ready to put down" over Simple's
## empty plate and its offers (simplestart6's picture at 820 x 1180).
func _in_hand(part_id: String) -> bool:
	if _verbs != null and _verbs.mode == "place" and not _builder.is_carrying():
		return true
	return _layer == &"simple" and _simple != null \
		and String(_simple.call("chosen_brick")) == part_id


## Parts on their way put down: as each arrives, or once motions kept as one
## step, which held them back while it was made, are (ModelStore.hold_landings).
func _on_landed() -> void:
	_on_model_changed()
	if _store.awaited.is_empty():
		_bar.say("%d parts" % Inventory.pieces_in(_world, _library, _store.scenery))
		# Framed again on the parts as they are, where nobody has turned the
		# view since the open framed it on where they were coming.
		if _opened_aim.size() == 2 and int(_opened_aim[0]) == _world.generation() \
				and _camera_aim() == _opened_aim[1]:
			_frame_opened()


## The view an open framed: [the world's generation, the camera's aim], or
## [] (_frame_opened).
var _opened_aim: Array = []


## The view framed on a model just opened, the parts still on their way with
## it (_built_bounds), and kept: the parts once all here frame it again while
## the view is as this left it (_on_landed).
func _frame_opened() -> void:
	_camera.frame(_built_bounds())
	_opened_aim = [_world.generation(), _camera_aim()]


## A part that could not be fetched, asked again too (PartLibrary.RETRY_AFTER).
func _on_part_failed(part_id: String, why: String) -> void:
	push_warning("could not fetch %s: %s" % [part_id, why])
	if _bar == null:
		return
	# Said out loud when it is the part someone is holding, because
	# otherwise clicking does nothing and nothing explains why.
	if _builder != null and _builder.held_part == part_id:
		_bar.say("Could not load %s — %s" % [part_id, why])
	# And a model's parts that did not come, once, when nothing else of it is
	# on its way: the model looked whole and was not.
	var lost: int = _store.not_coming(part_id) if _store != null else 0
	if lost > 0:
		# The model's, not the baseplate it stands on.
		var down: int = _world.brick_count() - _store.scenery.size()
		_bar.say("%d %s — %d %s could not be loaded, and %s kept in the file"
			% [down, "part" if down == 1 else "parts", lost, "part" if lost == 1 else "parts",
				"is" if lost == 1 else "are"])


## The bin's row for the model's own sub-assembly [param name] (PartsBin,
## ux14): its first copy selected and another in hand, as Edit, Duplicate's
## clone does, each click putting one down. A copy, so an edit inside one is
## in them all.
func _hold_own_assembly(name: String) -> void:
	var first: String = ""
	var ids: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var path: String = Assemblies.path_of(brick)
		var segments: PackedStringArray = Assemblies.segments(path)
		var upto: String = ""
		for segment: String in segments:
			upto = Assemblies.join(upto, segment)
			if Assemblies.definition(segment) == name:
				break
		if not upto.is_empty() and Assemblies.definition(upto.get_file()) == name:
			if first.is_empty():
				first = upto
			if upto == first:
				ids.append(brick.id)
	if ids.is_empty():
		_bar.say("“%s” is not in this model now" % name)
		return
	# Set, not toggled: select_brick toggles, and a click on a part of a
	# sub-assembly takes all of it, so each of its parts in turn took the
	# copy and let it go again (ux14's after walk: nothing selected).
	_builder.clear_selection()
	for brick_id: int in ids:
		_builder.selection[brick_id] = true
	_builder.selection_changed.emit(_builder.selection.size())
	_verbs.duplicate_selection(true)


func _on_color_chosen(color_code: int) -> void:
	_builder.held_color = color_code
	_refresh_preview()


## A colour clicked in the palette paints what is selected, as Studio's
## and Mecabricks' palettes do. It only changed the colour in hand: a
## person selected a brick, clicked blue, saw it stay red, and had to
## learn C from the status line (brickworks.diy at dd5c10c, 2026-10-12).
## Not with a part in hand or a copy held, where the colour is for what
## goes down next. Edit, Paint the selection, so it is one undo step and
## refused where that is.
func _on_swatch_pressed(color_code: int) -> void:
	if not _swatch_paints():
		return
	# A colour the selection is already: nothing to paint, and said so. Run
	# as Paint it opened All colours over the selection (Paint's own answer,
	# with the colour in hand its colour), a picker the press never asked
	# for, and Red taken in that picker opened it again (beatall's walk,
	# 08_painted_red.png; walkfix).
	if not _builder.paints_any(color_code) and _shell.can("paint"):
		var colour: PartLibrary.BrickColor = _library.color(color_code)
		_bar.say("The selection is %s already" % (PartWords.colour_shown(colour) if colour != null
			else str(color_code)))
		return
	_shell.run("paint")


## Whether a colour clicked in the palette paints the selection, rather
## than being the colour of what goes down next.
func _swatch_paints() -> bool:
	return not _builder.selection.is_empty() and _verbs.mode != "place" \
		and not _builder.is_carrying()


## The palette's note says what a colour clicked would paint: the
## selection, while there is one to paint (PartsBin.show_selection).
func _tell_bin_selection() -> void:
	if _bin == null or _verbs == null:
		return
	# Counted once a change for every panel (SelectionFacts): this walked all
	# of Orthanc's parts on Ctrl-A, and the bin counted them again.
	if _swatch_paints():
		var facts: SelectionFacts = SelectionFacts.of(_builder, _world, _library)
		# A big selection's, once the latest facts are all counted (perfbulk,
		# SelectionFacts.when_whole): the note as it was until then.
		if not facts.is_whole():
			SelectionFacts.when_whole(_tell_bin_selection)
			return
		_bin.show_counts(facts.kinds, facts.colours)
	else:
		_bin.show_counts({}, {})


## Open an LDraw model and place every part of it. Returns how many parts it
## opened with: those down, and those on their way, as a restore counts them
## (ModelStore._restored).
## Open a model through the store, the one way models open: stood on the
## ground, and parts not yet fetched put down as they arrive (_on_part_fetched).
## Its floor and the view on it are the caller's: the start lays them after
## every way it opens, and a person's open is the bar's, whose opened lays the
## floor as the open's own and frames the view. A caller that stops here has
## a model on a floor nobody laid (the docs' windows did, apphunt2).
func _open(path: String) -> int:
	# Whatever this opens takes the car's flag as the world is cleared for it
	# (_build_ui); the car's own opens set it again after (_ready, _maybe_start).
	var placed: int = _store.open(path)
	if not _store.awaited.is_empty():
		_bar.say("%d parts — fetching %d more…%s" % [placed, _store.awaited.size(),
			ModelBar.unshown_words(_store)])
	elif not ModelBar.unshown_words(_store).is_empty():
		_bar.say("Opened %s%s" % [_store.title, ModelBar.unshown_words(_store)])
	# Opened, the parts still coming are its parts too. On the web a saved
	# model none of whose parts the build carries has none down yet: counted
	# 0, the start took it for nothing opened, began a bare Untitled over it
	# (_start_bare: its file and name forgotten, its parts still landing), and
	# 12 s after the last landed KeepByName kept it as a new "My build" in
	# the account (continuecopy, 12-18: a phone's first return, whose first
	# visit was left before the account's look had opened anything).
	return placed + _store.awaited.size() if _store.not_opened.is_empty() else placed


## The site's words for a link that leads nowhere (web/m.html's "There is no
## model at this link", with See the gallery), the app's own now.
const LINK_NOWHERE := "There is no model at this link."


## A model the address named ([param wanted]: the page's ?model=, a copy's
## link, the desktop's --model) that did not open ([param why]): said on the
## error pattern (ModelBar.trouble), the bell's list opened under it once the
## studio shows, never a blank Untitled with no word (uxaudit4 item 4). No
## tab is made or named for it: the window keeps what it had open, or a
## first visit's plain new model, and the notice says it (polish5).
func _link_led_nowhere(wanted: String, why: String = "") -> void:
	var detail: String = tr("The link may be mistyped, or cut short.")
	if not why.is_empty() and why not in ["that is not an LDraw file", "there is no such file"]:
		detail = "%s %s" % [detail, ModelBar.not_opened_words(wanted, why)]
	_bar.trouble("link", tr(LINK_NOWHERE), tr("See the gallery"), func() -> void:
		Outside.open_link(Deployment.api_base() + "/gallery"), detail)
	# Read where it is kept: the bell's list under it, once the page's screen
	# has lifted and the studio is what shows.
	get_tree().create_timer(BELL_AFTER_TROUBLE).timeout.connect(func() -> void:
		if _bar != null and BwDialog.newest() == null and Notices.items().any(
				func(item: Dictionary) -> bool: return str(item["id"]) == "link"):
			# Opened by the start, not the bell's press (BwPopover.came_unasked).
			_bar.open_notices(true))


## How long after the start the bell's list opens on a link's trouble, s.
const BELL_AFTER_TROUBLE := 1.0


## A model the system handed the app to open (TabSession.given_file), read
## as File, Open from a file reads one: a Studio .io or an LDD .lxf
## double-clicked opens as it does from the menu. What it says goes to the
## log too, where a package's check on each system reads it while the app
## runs (tools/release.py smoke): on stderr, which a release build writes
## at once, where a print waits in a buffer until the app quits.
##
## Beside the work the start brought back, in a tab of its own, as a window
## that is up takes a file (_take_handed); over the tab shown only when that
## is nobody's work yet (an empty Untitled, the first visit's car). A tab
## that is that file already (brought back bound to it) is shown, with the
## changes it holds, never a second copy of it. It took the window over: a
## new session, and the work left in the last never offered again
## (desktopwalk2 L1).
func _open_given(path: String) -> int:
	var there: DocView = _view_bound_to(path)
	if there != null:
		show_tab(there)
		await get_tree().process_frame
		var count: int = _world.brick_count() if _docs.active() == there else 0
		_bar.say(tr("“%s” is open in this tab, as you left it") % ModelBar.file_title(path))
		printerr("opened %s: %d parts, the tab that holds it" % [path, count])
		return count
	# The open's intent, taken before any wait, its ticket the tab it goes into
	# (ModelBar.ask_to_replace's way).
	var by: Builder.Intent = Builder.carry()
	WindowLog.step("the given file read")
	var made: Dictionary = ModelFilePicker.read(FileAccess.get_file_as_bytes(path), path.get_file(),
		_store.library)
	var result: Dictionary = {"error": made["error"], "placed": 0}
	if str(made["error"]).is_empty() and DocumentManager.tabs_on() and _docs != null:
		# A tab of its own unless the one shown is nobody's work (null).
		WindowLog.step("the given file waits for the bar")
		await _bar.until_landed()
		var beside: ModelDocument = _document_for_open()
		if beside != null:
			by.ticket = beside.ticket()
	var into: ModelStore = _store
	# Called as the file is, and bound to it: Save writes it (ModelBar.bind_file).
	if str(made["error"]).is_empty():
		WindowLog.step("the given file laid")
		result = await into.open_text_fetched(by, str(made["text"]),
			path.get_file().get_basename(), null, null, ModelBar.file_title(path))
	if not str(result["error"]).is_empty():
		_bar.trouble("open_file", ModelBar.not_opened_words(path, str(result["error"])),
			tr("Open another"), _bar._on_open, "", true)
		printerr("could not open %s: %s" % [path, result["error"]])
		return 0
	_bar.bind_file(into, path)
	# Opened as a person's open is, after the start laid its floor and the
	# store listens: its floor laid as the open's own, framed (Main's opened).
	# Without it the floor laid later was an edit, and the file never changed
	# came back with an unsaved dot.
	_bar.opened.emit(int(result["placed"]))
	var said: String = "opened %d parts" % int(result["placed"]) + ModelBar.left_out_words(result) \
		+ ModelBar.looks_words(_store)
	if not str(made["note"]).is_empty():
		said += " — " + str(made["note"])
	_bar.say(said)
	printerr("opened %s: %s" % [path, said.trim_prefix("opened ")])
	_bar.offer_moved(true, path)
	return int(result["placed"])


## What a page of the site handed the studio for one of its tools
## (TabSession.handed_tool, searchpages 2026-12-17), opened in that tool as a
## person's own pick of the file would: a picture in the mosaic's panel, a 3D
## model in Brickify's, each over a tab of its own unless the tab shown is
## nobody's work (the first visit's car, cleared for it, as an open takes its
## place); a model, opened already (_open_given), with its booklet beside it
## or its parts list over it. What it opened goes to the log, as an open's
## does, and to the page's state (handed), for a check.
func _open_handed(handed: Dictionary) -> void:
	var path: String = str(handed["path"])
	var wanted: String = str(handed["for"])
	_handed_said = {"for": wanted, "file": path.get_file(), "why": ""}
	if wanted in ["mosaic", "brickify"]:
		# The clear's intent, taken before the wait (Builder.carry): in a tab
		# shown meanwhile nothing of it runs.
		var by: Builder.Intent = Builder.carry()
		await _bar.until_landed()
		if _document_for_open() == null and _world.brick_count() > _store.scenery.size():
			Builder.by(by, clear_model)
	match wanted:
		"mosaic":
			_picking_reference = false
			var why: Array = [""]
			var refused := func(text: String) -> void: why[0] = text
			_picker.failed.connect(refused)
			_picker._read_file(path)
			_picker.failed.disconnect(refused)
			_handed_said["why"] = why[0]
		"brickify":
			_handed_said["why"] = await _brickify.take_file(path)
		"steps":
			# On a phone the Booklet is the timeline's More, rows a person
			# opens with a press of their own (toggle_booklet): there the
			# timeline alone, at the first step, the model built step by step.
			if _world.brick_count() == 0 or _steps.booklet_open():
				pass
			elif _steps.booklet_panel != null:
				await toggle_booklet()
			elif not _steps.is_playing_back():
				await _toggle_steps(false)
		"parts":
			if _inventory_made == null or not _inventory_made.is_showing():
				_toggle_parts()
	if str(_handed_said["why"]).is_empty():
		printerr("handed %s for %s" % [path, wanted])
	else:
		_bar.say(str(_handed_said["why"]))
		printerr("could not hand %s to %s: %s" % [path, wanted, _handed_said["why"]])


## What _open_handed was given and why it could not open it ("" when it did).
var _handed_said: Dictionary = {}


## What a handed file opened, as the page's state tells it (handed): the tool,
## the file, and whether its panel shows it now, with what the panel holds.
func _handed_state() -> Dictionary:
	if _handed_said.is_empty():
		return {}
	var shown: Dictionary = {}
	match str(_handed_said["for"]):
		"mosaic":
			var picture: Image = _mosaic_source
			shown = {"open": _mosaic_made != null and _mosaic_made.visible,
				"picture": [picture.get_width(), picture.get_height()] if picture != null else []}
		"brickify":
			shown = {"open": _brickify_made != null and _brickify_made.visible}
		"steps":
			shown = {"open": _steps.booklet_open(), "playing": _steps.is_playing_back()}
		"parts":
			shown = {"open": _inventory_made != null and _inventory_made.is_showing()}
	shown.merge(_handed_said)
	return shown


## A fallback when no sample model is around: a wall that exercises the
## batching, the palette and the lattice all at once.
func _build_demo() -> int:
	return _edit("demo", _build_demo_now)


func _build_demo_now() -> int:
	const BRICK := "3001"          # Brick 2 x 4
	const COURSE_HEIGHT := 24      # one brick
	const STUD := 20
	var palette: PackedInt32Array = PackedInt32Array([4, 14, 2, 1, 26, 25, 15, 0])

	var placed: int = 0
	for course: int in 10:
		# Offset alternate courses by two studs, the way a real wall is laid.
		var offset: int = (course % 2) * STUD * 2
		for column: int in 6:
			# Courses go up. The negated height was left over from thinking
			# in LDraw's axes, where -Y is up, and built the whole wall
			# downward through the baseplate.
			var at := Transform3D(
				Basis.IDENTITY,
				Vector3(column * STUD * 4 + offset, course * COURSE_HEIGHT, 0))
			if _world.add_brick(BRICK, palette[course % palette.size()], at) != 0:
				placed += 1
	return placed


## Build something by driving the placement path rather than the model, so
## the whole chain gets exercised: a ray is cast, the lattice is marched,
## the hit face decides a target, the target is snapped to the stud grid
## and dropped onto whatever is below, the result is collision checked, and
## only then is a brick placed.
##
## A brick that lands half a plate low, or one that is allowed to overlap
## its neighbour, shows up here and nowhere else — placing bricks by
## writing transforms directly would prove nothing about any of it.
func _autobuild(courses: int) -> void:
	var palette: Array[int] = [4, 14, 2, 1, 26, 25, 15, 191]
	const BRICK := "3001"      # Brick 2 x 4: 80 x 40 LDU
	const LONG := 80.0
	const SHORT := 40.0
	# A hollow square, four bricks to a side. The long walls take the full
	# span and the short walls fit between them, which is what stops the
	# corners overlapping; the pair swaps every course, so the courses bond
	# the way a real wall does instead of stacking four separate columns.
	const REACH := 2.0 * LONG          # 160: half the outer span
	var placed: int = 0
	var refused: int = 0

	for course: int in courses:
		_builder.held_color = palette[course % palette.size()]
		var swap: bool = course % 2 == 1

		for side: int in 4:
			var full: bool = (side < 2) != swap
			var offset: float = REACH - SHORT * 0.5    # 140
			for n: int in (4 if full else 3):
				var along: float
				var target: Vector3
				if full:
					along = -1.5 * LONG + n * LONG     # -120 -40 40 120
				else:
					along = -LONG + n * LONG           # -80 0 80

				match side:
					0:
						target = Vector3(along, 0.0, -offset)
						_builder.held_rotation = 0
					1:
						target = Vector3(along, 0.0, offset)
						_builder.held_rotation = 0
					2:
						target = Vector3(-offset, 0.0, along)
						_builder.held_rotation = 1
					_:
						target = Vector3(offset, 0.0, along)
						_builder.held_rotation = 1

				# Aim straight down from well above, the way a cursor would.
				_builder.update_preview(
					target + Vector3(0.0, 2000.0, 0.0), Vector3.DOWN)
				if _builder.place() != 0:
					placed += 1
				else:
					refused += 1

	# Collision has to be shown firing, not merely never asked. Every brick
	# above sat on a clear column, so nothing was refused; put one exactly
	# where another already is and it must be.
	var overlap_refused: bool = false
	var sample: BrickWorld.Brick = null
	for brick: Variant in _world.bricks():
		sample = brick
		break
	if sample != null:
		var cells: Array[Vector3i] = _builder._cells_for(
			_library.mesh_for(sample.part_id), sample.transform)
		overlap_refused = _builder.lattice.collides(cells)

	print("autobuild placed=%d refused=%d cells=%d overlap_detected=%s" % [
		placed, refused, _builder.lattice.occupied_cells(), overlap_refused])


## Fill a cube with bricks to find where the frame time goes.
##
## Deliberately uses a handful of part types rather than one: a single part
## would collapse into one batch and flatter the numbers, whereas a real
## model spreads over dozens.
func _build_stress(target: int) -> int:
	return _edit("stress", _build_stress_now.bind(target))


func _build_stress_now(target: int) -> int:
	var kinds: PackedStringArray = PackedStringArray([
		"3001", "3003", "3004", "3005", "3020", "3024", "3068b", "3062b"])
	var palette: PackedInt32Array = PackedInt32Array([
		4, 14, 2, 1, 26, 25, 15, 0, 70, 72, 191, 308])

	# A roughly cubic arrangement on the real lattice, so the spatial
	# spread matches what a big model actually looks like.
	var side: int = int(ceil(pow(float(target), 1.0 / 3.0)))
	var placed: int = 0
	var n: int = 0
	for y: int in side:
		for z: int in side:
			for x: int in side:
				if placed >= target:
					return placed
				var at := Transform3D(Basis.IDENTITY,
					Vector3(x * 80.0, y * 24.0, z * 40.0))
				if _world.add_brick(
						kinds[n % kinds.size()], palette[(n / 7) % palette.size()], at) != 0:
					placed += 1
				n += 1
	return placed


## Something to build on. A model opened from a file floats in space
## otherwise, and there is nothing for a first brick to rest against.
## Lay more ground if what is built has outgrown it.
##
## Only when it has: re-laying on every change would rebuild the plates
## each time a brick is put down by hand, for nothing.
func _ground_for_the_model(and_frame: bool = false) -> void:
	var box: AABB = _built_bounds()
	if box.size.length_squared() <= 0.0:
		return
	if and_frame:
		_camera.frame(box)
		_aim_for_design = _camera_aim()
	var model: AABB = _model_bounds()
	_floor.follow(model)
	if _floor.covers(model):
		return
	_lay_baseplate()


## Put the model's floor down under it (FloorLayer): the baseplate it
## stands on, the grid floor, or nothing, as its floor says.
##
## At zero, not a plate below it. A part's origin sits at the top of its
## body, and bricks rest with their undersides on the plane that
## GROUND_CELL names — which is zero. Laying the baseplate at -8 put its
## surface a full plate under them, so everything on it floated three
## millimetres clear of the studs it was supposed to be on. Centred on the
## model and tiled to cover it: a set-sized model on one plate ran off the
## edge and hung in the air, which reads as the model being broken.
func _lay_baseplate() -> void:
	if _floor == null:
		return
	_floor.lay(_model_bounds())


## What is built, without the floor, and nothing when nothing is.
func _model_bounds() -> AABB:
	var bounds := AABB()
	var first: bool = true
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var part: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if part == null:
			continue
		var box: AABB = brick.transform * part.bounds
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds


## Change what the model stands on (View, Floor; the properties), as one
## step of the history. Never moves what is built.
func choose_floor(chosen: ModelFloor) -> void:
	if _floor == null or _store.read_only:
		return
	if _floor.choose(chosen):
		_on_model_edited()
		_bar.say("Now on %s." % chosen.words().to_lower())


## The design's baseplate is made part of the model when the design is
## done: while it is being designed, the plate is the floor, and the
## pictures the designer judges by are of the model and not a green square.
## {} or, while it waits, {"by": the intent the floor was chosen as}
## (Builder.Intent), for its step to be theirs as the design ends, and on the
## model it was chosen for alone.
var _plate_after_design: Dictionary = {}


## What a design said it stands on (Assistant.floor_chosen): no floor for a
## vehicle, a baseplate in its ground's colour for a scene, made part of
## the build. Said in the chat, and the person can change it. Its steps are
## whoever's the design is: Assistant._apply keeps them inside Builder.by.
func _on_floor_chosen(choice: Dictionary) -> void:
	var chosen: ModelFloor = _store.model_floor.copy()
	chosen.kind = str(choice.get("kind", ModelFloor.BASEPLATE))
	if chosen.is_plate():
		if int(choice.get("colour", -1)) >= 0:
			chosen.colour = int(choice["colour"])
		# The least plate the model stands on with a stud to spare
		# (ModelFloor.fitted_to), in a colour each of its plates was made in.
		chosen = chosen.fitted_to(_model_bounds())
		chosen.colour = chosen.made_colour(_library)
	var was_own: bool = _floor.has_own_plate()
	var changed: bool = not chosen.same_as(_store.model_floor)
	if changed:
		_floor.choose(chosen)
		_on_model_edited()
	if chosen.is_plate() and bool(choice.get("part", false)) and not was_own:
		changed = changed or _plate_after_design.is_empty()
		if _assistant_made != null and _assistant_made.is_busy():
			# Made part of the model as the design ends, frames on: as the
			# floor's chooser's, read now, never whoever acts then.
			_plate_after_design = {"by": Builder.carry()}
		else:
			floor_part_of_model(true)
	# Once, not at every revision of the design.
	if changed and _chat_made != null:
		_chat_made.note(("It stands on %s, part of the build." % chosen.words().to_lower())
			if chosen.is_plate() and bool(choice.get("part", false))
			else "It stands on %s. View, Floor changes it." % chosen.words().to_lower())


## Make the baseplate part of the model, or the floor again. One step of
## the history either way, and nothing moves.
func floor_part_of_model(part: bool) -> void:
	if _floor == null or _store.read_only:
		return
	var plates: int = _floor.adopt() if part else _floor.release()
	if plates == 0:
		return
	_on_model_edited()
	_bar.say(("The baseplate is part of the model: counted, saved, in step 1."
		if part else "The baseplate is the floor again: not counted, not saved."))


## Counted once. Walking 29,479 entries on every rebuild would be work
## done for a number that cannot change while the app is running.
var _placeable: int = -1


func _placeable_parts() -> int:
	if _placeable >= 0:
		return _placeable
	_placeable = 0
	for id: String in _library.ids():
		var info: PartLibrary.PartInfo = _library.parts[id]
		if not info.is_redirect() and info.reachable:
			_placeable += 1
	return _placeable


## The batches and triangles the world was last drawn with.
var _drawn: Array[int] = [0, 0]


func _on_rebuilt(brick_count: int, batch_count: int, triangle_count: int) -> void:
	_drawn = [batch_count, triangle_count]
	if _counts == null:
		return
	# The count of parts you can place, which is not the size of the
	# catalogue: 1,160 of its entries are redirect stubs forwarding to
	# whatever replaced them. The bin says 28,319 and this said 29,479,
	# and two numbers for the same thing on one screen is how the app
	# looked like it was hiding parts.
	# What a person building wants to know is how many bricks and whether
	# it stands. Batches, triangles, the catalogue and the frame rate are
	# for whoever is working on the renderer, and were the first line
	# every visitor read; they come back with --stats.
	#
	# The model's own bricks, not the baseplate under them. Counted with
	# it, the line over the example car said 62 bricks and 149 g while the
	# toolbar said it opened 61 and the parts list 61 pieces, 48 g; and an
	# empty baseplate was "1 brick · stands up · 101 g".
	var scenery: Dictionary = _store.scenery if _store != null else {}
	var own: int = maxi(brick_count - scenery.size(), 0)
	# And a hose laid along a bend as the one hose the parts list counts,
	# not its thirty rings. Counted once a change, with the model tree's
	# header: it is 15 ms over the 9,429 parts of Orthanc, and the build
	# animation redraws every frame.
	if own > 0 and _library != null:
		own = Inventory.pieces_of_model(_world, _library, scenery)
	if _stats_shown:
		_counts_base = "%s parts · %d batches · %s triangles · %s in the catalogue" % [
			_comma(brick_count), batch_count, _comma(triangle_count),
			_comma(_placeable_parts())]
	elif own == 0:
		_counts_base = Outliner.empty_words(_store != null and _store.model_floor.is_plate())
	else:
		# "Parts", as the site, the parts list and the Model tab count them
		# (uxaudit6 #10: "57 bricks" here beside "498 parts" on the site).
		_counts_base = Language.count(own, "%s part", "%s parts") % _comma(own)
	_weigh()
	# Nothing to stand up, whenever the last check was; and the first
	# brick placed is weighed at once rather than up to a second later.
	if own == 0 and not _stats_shown:
		_stability_text = ""
		_stability_at = 0


## Whether the model stands, for the counts line.
##
## Stability is cheap but not free, and a rebuild can fire several times
## while a model is being dropped in. Once a second is plenty for something
## a person reads — and the last change of a burst is weighed too, from
## _process, rather than left out because it came inside the second. Only
## when the model changed, not when what is drawn of it did: the build
## animation rebuilt every frame and this ran each time, 4.4 s on the
## Falcon Heavy's 4,242 parts.
##
## And on a worker, where there are threads, whatever the model's size: a
## quarter of a second on the desktop for the 4,242-part Falcon, several
## times that in a browser, after every change; and weighed here the
## Ducati a session designed (126 parts) held the window 210 to 230 ms
## after every move, undo and part placed, 42004-1's 248 parts 1.2 to 2.2
## s. The worker reads copies of the world and the lattice, made here in a
## few milliseconds, and the library holds new parts aside meanwhile.
##
## Not while parts lifted off the model are in hand (a drag, a move), unless
## [param asked] (Check stability, View, Weak joints): they go down or back as
## the next change, and the model is weighed as it stands then. Weighed
## without them, a drag of 50 parts on Orthanc set the workers weighing for
## 1.8 s, the window copying for them meanwhile (bigdrag).
func _weigh(asked: bool = false) -> void:
	# The viewer says nothing of whether it stands (its status bar shows
	# only the work), and weighing a big model copied it whole first.
	if not _viewing.is_empty():
		return
	# When the model last changed, for the page's "weigh": how long its
	# answer took.
	if _world != null and _world.revision != _changed_revision:
		_changed_revision = _world.revision
		_changed_at = Time.get_ticks_msec()
	if _world != null and _world.generation() != _stability_generation:
		_stability_generation = _world.generation()
		_stability_text = ""
	# Fix it's offer is of the model it was found for: changed, it goes, and
	# in Simple the weighing after offers what the model needs now.
	if _fix_offer != null:
		_fix_offer.call("follow")
	if _stability == null or _world == null or _counts == null or _weighing \
			or _world.revision == _stability_revision or _world.is_being_laid():
		return
	if not asked and not _world.hand().is_empty():
		return
	var now: int = Time.get_ticks_msec()
	if now - _stability_at <= 900:
		return
	_stability_at = now
	_stability_revision = _world.revision
	var scenery: Dictionary = _store.scenery if _store != null else {}
	var stress: StressView = _shell.stress if _shell != null else null
	if _world.brick_count() <= scenery.size() and not _stats_shown:
		_stability_text = ""
		# Nothing left to list: what was weak went with the parts.
		if stress != null and stress.on:
			stress.show_report(Stability.Report.new())
		_tint_weak(Stability.Report.new())
		return
	# In Simple, Fix it is offered from this weighing, so it weighs each joint
	# without threads too: a slice a frame (Stability.check_stepped).
	var margins: bool = stress != null and stress.on or _layer == &"simple"
	_weighing = true
	var revision: int = _world.revision
	var generation: int = _world.generation()
	var report: Stability.Report = await weigh_joints(margins or not OS.has_feature("nothreads"))
	_weighing = false
	# Of the model before one opened meanwhile, whose own is weighed next:
	# said, it stood beside the other's count.
	if _world.generation() != generation:
		return
	if report != null and report.balance != null:
		# The weighing it replaces let go of on a worker, as its copies are.
		var replaced: Array = [_weighed]
		_weighed = report
		WorkerTasks.let_go(replaced)
		_weighed_revision = revision
	if report == null:
		# For a part the library had to add, or a change while the model
		# was copied: weighed again.
		_stability_revision = -1
		return
	var began: int = Time.get_ticks_usec()
	_stability_text = report.summary()
	if margins and stress != null and stress.on:
		stress.show_report(report)
	_tint_weak(report)
	# Simple offers Fix it by itself, in one quiet line, whenever something
	# is past its working load: no menu there to ask Check stability from.
	if _layer == &"simple" and _world.revision == revision and (_fix_offer != null
			or not report.is_stable()):
		var line: PanelContainer = _fix_offer_now()
		if line != null:
			line.call("look", report)
	_said_revision = revision
	_said_at = Time.get_ticks_msec()
	FrameLaps.add(&"weigh.said", began)


## Fix it for the model as [param report] weighs it (Shell._check_stability):
## the fix of the weakest place past its working load, or of a model tipping
## whole, offered in one line with its ghost; none when it stands.
func offer_fix(report: Stability.Report) -> void:
	var line: PanelContainer = _fix_offer_now()
	if line != null:
		await line.call("look", report)


## Check stability's verdict on a model with nothing to fix, in Fix it's line
## (Shell._check_stability, uxaudit8 #7): [param words] said there with Done,
## [param more] its tooltip. False where there is no line to say it in.
func offer_verdict(words: String, more: String) -> bool:
	var line: PanelContainer = _fix_offer_now()
	if line == null:
		return false
	line.call("show_verdict", words, more)
	return true


## Fix it's line, made the first time a fix is offered (Later: none of its
## code is in the first screen's compile). Where a copy's first acts are: at
## a desk a bar at the head of the model's column, which the studio's frame
## keeps in Simple too; on a phone or a tablet a line of the strip over the
## model. Null before the studio is built.
func _fix_offer_now() -> PanelContainer:
	if _fix_offer != null or not _built or _notices == null:
		return _fix_offer
	_fix_offer = Later.make(&"FixOffer") as PanelContainer
	_fix_offer.name = "FixOffer"
	_fix_offer.set("world", _world)
	_fix_offer.set("builder", _builder)
	_fix_offer.set("library", _library)
	_fix_offer.set("scenery", func() -> Dictionary: return _store.scenery)
	_fix_offer.set("say", _bar.say)
	_fix_offer.set("edited", _on_model_edited)
	_fix_offer.set("clear_marks", func() -> void: _shell.clear_balance())
	_fix_offer.set("make_fixer", func() -> RefCounted:
		var fixer: RefCounted = Later.make(&"Strengthen") as RefCounted
		fixer.world = _world
		fixer.library = _library
		fixer.builder = _builder
		return fixer)
	if _frame != null and _phone == null:
		var head: Control = _notices.get_parent_control()
		# A bar before it is built, so it is built as one.
		_fix_offer.call("as_bar")
		head.add_child(_fix_offer)
		var after: Control = _first_acts if _first_acts != null and _first_acts.get_parent() == head \
			else _notices
		head.move_child(_fix_offer, after.get_index() + 1)
	else:
		_notices.get_child(0).add_child(_fix_offer)
	return _fix_offer


## The weighing of the model as it stands now, or null when the model has
## changed since the last one.
func weighed_if_current() -> Stability.Report:
	return _weighed if _weighed != null and _world != null and _weighed_revision == _world.revision \
		else null


## View, Weak joints: whether it is on in the layer showing. On in Full out
## of the box, off in Simple, each kept on its own (ShellPrefs).
func weak_joints_on() -> bool:
	return bool(ShellPrefs.value("weak_joints_simple" if _layer == &"simple" else "weak_joints"))


## Turn View, Weak joints on or off in the layer showing.
func set_weak_joints(on: bool) -> void:
	ShellPrefs.put("weak_joints_simple" if _layer == &"simple" else "weak_joints", on)
	var weighed: Stability.Report = weighed_if_current()
	_tint_weak(weighed)
	# Turned on with no weighing of the model as it is: one now, on a worker.
	if on and weighed == null:
		_stability_at = 0
		_weigh(true)


## The parts on a joint that is weak right now, tinted a little in the model
## (BrickWorld.set_weak), from the status bar's own weighing after each change
## (_weigh), on a worker: never worked out on a frame of its own. Its margins
## come with every weighing where there are threads; without threads they
## are weighed only for View, Stress, so the tint waits for it there. Nothing
## while View, Stress shows, which draws over it, or with the view off.
func _tint_weak(report: Stability.Report) -> void:
	if _world == null:
		return
	if not weak_joints_on():
		if not _world.weak_ids().is_empty():
			_world.set_weak({})
		return
	var stress: StressView = _shell.stress if _shell != null else null
	if report == null or OS.has_feature("nothreads") and not (stress != null and stress.on):
		return
	_world.set_weak(StressView.tints_of(report, _store.scenery if _store != null else {}))


## The status bar's weighing of the model as it stands now, every margin
## with it: Check stability shows it rather than weigh the same again
## (Shell._check_stability). Waited for when under way, and begun at once
## when not, on a worker; [param meanwhile] is called while it weighs. Null
## when there is none of this revision: on the web the status bar weighs
## without margins unless Stress is on, and is not asked to weigh twice.
func weighed_now(meanwhile: Callable = Callable()) -> Stability.Report:
	for attempt: int in 2:
		# Without threads the status bar's own weighing answers, but not
		# while parts lifted off the model are in hand (_weigh): asked then.
		if not _weighing and _weighed_revision != _world.revision \
				and (not OS.has_feature("nothreads") or not _world.hand().is_empty()):
			_stability_at = 0
			_weigh(true)
		if attempt == 0 and meanwhile.is_valid():
			meanwhile.call()
		while _weighing:
			await get_tree().process_frame
	return _weighed if _weighed_revision == _world.revision else null


## The model weighed as the status bar weighs it (Stability.check), every
## joint's margin with it unless [param margins] is false: what View, Stress
## tints, the verdict the status bar says and a session's weakest_joints
## reads, so the three agree. A joint past its working load is a weak one.
## On a worker where there are threads; on the window's own thread only
## while View, Stress is on, since the joints cost 10% to 150% more than the
## courses and the tipping. Null when the library had to add a part
## meanwhile. The baseplate is the floor, not the model: whether it tips is
## asked of what stands on it, and it is not in the weight.
func weigh_joints(margins: bool = true) -> Stability.Report:
	var scenery: Dictionary = _store.scenery if _store != null else {}
	# The floor's weight read from the model weighed, as it is weighed. Read
	# once it was, from the world and the scenery (kept in one Dictionary,
	# cleared at an open) as they are then, 42082-1's floor, opened meanwhile,
	# was taken from 8202-1's weight: -685 g (corefix, 2026-10-31).
	var floor_grams: float = 0.0
	for id: int in scenery:
		var plate: BrickWorld.Brick = _world.get_brick(id)
		var info: PartLibrary.PartInfo = \
			_library.parts.get(plate.part_id) if plate != null else null
		if info != null:
			floor_grams += Stability.grams(info)
	var report: Stability.Report
	if OS.has_feature("nothreads"):
		# A slice a frame on this thread (Stability.check_stepped), the edit
		# drawn meanwhile: in one frame it held the window after every edit,
		# Orthanc's 10,101 parts 2.3 s (paceweigh). Its own judge, as a
		# worker's is, so Check stability's meanwhile weighs with margins.
		# A change before it is done supersedes it: null, weighed again.
		var judge := Stability.new()
		judge.library = _library
		judge.lattice = _builder.lattice
		judge.floor_ids = scenery
		judge.with_margins = margins
		report = await judge.check_stepped(_world)
	else:
		# The model and its lattice copied a slice a frame, and let go of on
		# a worker after: copied and freed each in one frame, Orthanc's 10,119
		# parts held a frame 97 ms at every change, as GrabDrag's reading did
		# (grabtake). A change while it is copied is weighed next, as a part
		# the library adds meanwhile is.
		var copy := BrickWorld.ReadingCopy.new(_world, _builder.lattice)
		_weigh_copying = true
		while not copy.step(Time.get_ticks_usec() + FramePace.light_us()):
			if copy.dropped:
				_weigh_copying = false
				_weigh_copies_dropped += 1
				return null
			await get_tree().process_frame
		_weigh_copying = false
		# A version of the library (begin_reading), for the judge and the
		# copy it weighs: a part made meanwhile waits for nothing, where it
		# waited for this weigh 639 ms (twofix2 N1).
		var reading: PartLibrary = _library.begin_reading()
		var judge := Stability.new()
		judge.library = reading
		copy.world.library = reading
		judge.with_margins = margins
		judge.floor_ids = scenery.duplicate()
		judge.lattice = copy.lattice
		# The judge (and its lattice) and the copy held only here, so the
		# worker letting go of them is the last to hold them: the lambdas
		# hold this array, not the judge, and outlive the let-go until this
		# coroutine ends.
		var job: Array = [copy.world, judge]
		copy.world = null
		copy.lattice = null
		judge = null
		var weighed: Array = [null]
		var task: int = WorkerTasks.add(func() -> void:
			weighed[0] = (job[1] as Stability).check(job[0] as BrickWorld), false, "weigh the model")
		_library.reading_in(task)
		while not WorkerThreadPool.is_task_completed(task):
			await get_tree().process_frame
		WorkerTasks.collect(task)
		_library.end_reading(task)
		report = weighed[0]
		WorkerTasks.let_go(job)
	if report == null:
		return null
	report.total_grams -= floor_grams
	return report


## Which way a key zooms: 1 in, -1 out, 0 when it is not a zoom key.
static func _zoom_key(key: InputEventKey) -> int:
	if key.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_PAGEUP] \
			or key.unicode == "+".unicode_at(0):
		return 1
	if key.keycode in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_PAGEDOWN] \
			or key.unicode == "-".unicode_at(0):
		return -1
	return 0


## How long the view keys have been held, so a tap is one step and only
## a key kept down goes on moving.
var _held_for: float = 0.0
## A tap is shorter than this; past it, the view moves while held.
const HOLD_AFTER := 0.22


## Keep moving the view while a view key is held: + or - zooming, arrows
## turning, shift and arrows sliding — but never while someone is typing,
## and the arrows only when a selection or the booklet is not using them.
func _steer_from_keys(delta: float) -> void:
	# Nothing held, nothing to steer by: asked key by key, a dozen keys
	# every frame were a fifth of a millisecond of an idle phone's frame
	# at a quarter speed (idleframes).
	if not Input.is_anything_pressed():
		_held_for = 0.0
		return
	# Nor while Tab has put the keys on a control: its arrows are its own.
	if FocusGuard.keys_with_a_control(get_viewport()) or _camera == null or _gated():
		_held_for = 0.0
		return
	var free: bool = _builder.selection.is_empty()
	# Only a key that still does what it always did: one a preset gave to
	# a tool (Mecabricks' W, D) does not slide the view while held.
	var held := func(code: Key) -> bool:
		return Input.is_key_pressed(code) and Keymap.held_as_ever(code)
	var zoom: int = 0
	if held.call(KEY_EQUAL) or held.call(KEY_PLUS) \
			or held.call(KEY_KP_ADD) or (free and held.call(KEY_PAGEUP)):
		zoom += 1
	if held.call(KEY_MINUS) or held.call(KEY_KP_SUBTRACT) \
			or (free and held.call(KEY_PAGEDOWN)):
		zoom -= 1
	var arrows := Vector2.ZERO
	var wasd := Vector2.ZERO
	var modified: bool = Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META) \
		or Input.is_key_pressed(KEY_ALT)
	if free and not _steps.is_playing_back():
		arrows = Vector2(
			float(held.call(KEY_RIGHT)) - float(held.call(KEY_LEFT)),
			float(held.call(KEY_UP)) - float(held.call(KEY_DOWN)))
		if not modified:
			wasd = Vector2(
				float(held.call(KEY_D)) - float(held.call(KEY_A)),
				float(held.call(KEY_W)) - float(held.call(KEY_S)))
	if zoom == 0 and arrows == Vector2.ZERO and wasd == Vector2.ZERO:
		_held_for = 0.0
		return
	_held_for += delta
	if _held_for < HOLD_AFTER:
		return
	var sliding: bool = Input.is_key_pressed(KEY_SHIFT)
	_camera.key_hold(delta, zoom, Vector2.ZERO if sliding else arrows,
		(arrows if sliding else Vector2.ZERO) + wasd)


## Frames whose own work — scripts, coroutines, deferred calls, not drawing —
## took over SLOW_FRAME_MS, as [when in ticks, ms of work, ms waiting for a
## picture to be read back, what the app was doing: the tool Claude called
## and the assistant's last step], the latest SLOW_FRAMES of them. Kept on the web
## only, where the page reads them. Timed by OwnFrames, drawn or not; the
## wait for a picture (ModelShot.gpu_wait_us) is the graphics card's time,
## not this app's, and is said apart.
var _slow_frames: Array = []
var _doing: String = ""
const SLOW_FRAME_MS := 50.0
const SLOW_FRAMES := 200
## And every frame whose own work took over BUSY_FRAME_MS, as [when in
## ticks, ms of work], the latest BUSY_FRAMES: half a frame at sixty, so a
## browser check can hold an act to a sixtieth of a second
## (tools/web/cad_frames.mjs), which the slow frames' 50 ms cannot.
var _busy_frames: Array = []
const BUSY_FRAME_MS := 8.0
const BUSY_FRAMES := 400


func _watch_own_frames() -> void:
	if not OS.has_feature("web"):
		return
	# What the assistant and Claude's calls are doing is told as each is
	# made (_make_assistant, _make_chat).
	var frames := OwnFrames.new()
	add_child(frames)
	frames.timed.connect(func(spent_us: int) -> void:
		var spent: float = spent_us / 1000.0
		# Waited on the GPU by the outline's targets, and the assistant's
		# pictures if it has taken any.
		var waited: float = SelectionOutline.gpu_wait_us / 1000.0
		SelectionOutline.gpu_wait_us = 0
		if Later.loaded(&"ModelShot"):
			var shots: GDScript = Later.script(&"ModelShot")
			waited += shots.gpu_wait_us / 1000.0
			shots.gpu_wait_us = 0
		# What the frame's work was spent on, by name (FrameLaps): a check
		# says which function held a slow frame.
		var laps: Dictionary = FrameLaps.take()
		if spent - waited > BUSY_FRAME_MS:
			_busy_frames.append([Time.get_ticks_msec(), snappedf(spent - waited, 0.1)])
			if _busy_frames.size() > BUSY_FRAMES:
				_busy_frames = _busy_frames.slice(-BUSY_FRAMES)
		if spent > SLOW_FRAME_MS:
			# What the status bar says it is busy with, if anything: the
			# slow frames of a timeline or a booklet say which part of it.
			var doing: String = Working.current().line() if Working.is_busy() else _doing
			_slow_frames.append([Time.get_ticks_msec(),
				roundi(maxf(spent - waited, 0.0)), roundi(waited), doing, laps])
			if _slow_frames.size() > SLOW_FRAMES:
				_slow_frames = _slow_frames.slice(-SLOW_FRAMES))


## Whether nobody can see the model: the browser tab out of view, or the
## window minimised.
##
## Claude designs from claude.ai with the Brickworks tab out of view, and the
## connector keeps the app running there (ClaudeConnector._watch_the_page).
## It went on drawing the model every frame for nobody, and went on to play
## the build animation for nobody, so when the person looked the model was
## still going up (2026-10-11). Out of view now nothing 3D is drawn, and a
## design arrives whole.
var _out_of_view: bool = false


func _watch_view() -> void:
	var away: bool = _page_away() if OS.has_feature("web") else _nobody_looking()
	if away == _out_of_view:
		return
	_out_of_view = away
	get_viewport().disable_3d = away
	FramePace.unwatched = away
	if _verbs != null:
		_verbs.out_of_view = away
	if away and _playback != null and _playback.is_playing():
		_playback.stop()


## Whether the page is out of view, asked of it once and then again only
## when its visibilitychange says it changed: asked every frame, it was a
## script evaluated by the browser in every frame of the app's life.
func _page_away() -> bool:
	if _page_hidden == null:
		_page_hidden = bool(JavaScriptBridge.eval("document.hidden", true))
		if _on_visibility == null:
			_on_visibility = JavaScriptBridge.create_callback(func(_args: Array) -> void:
				_page_hidden = null
				_keep_on_leaving())
			var document: JavaScriptObject = JavaScriptBridge.get_interface("document")
			document.call("addEventListener", "visibilitychange", _on_visibility)
	return bool(_page_hidden)


## The page put out of view (another tab, another app, the phone locked):
## the working model written now, in the page's own event, rather than once
## the change has settled, and into the browser's storage at once. The
## autosave waits 2.5 s of calm, counted in frames, and the engine copies
## user:// to the browser's storage at its next frame: a hidden page draws
## none, and a phone's browser throws a tab away while it is out of view
## (iOS discards one in the background, or takes its drawing back), so an
## edit made in the seconds before the person switched apps was lost
## (phonefeel, 2026-11-30). Called in the visibilitychange event itself,
## where the page still runs.
func _keep_on_leaving() -> void:
	if _store != null and bool(JavaScriptBridge.eval("document.hidden", true)):
		# Every tab's model, not only the one shown (DocumentManager.write_all).
		_docs.write_all()
		_store_in_browser()


## user:// copied to the browser's storage (IndexedDB) now, not at the
## engine's next frame (OS_Web::main_loop_iterate, after a file written was
## closed): the engine's own GodotFS.sync, reached by an eval in the
## engine's scope (JavaScriptBridge.eval's second argument false). The page
## hears when it has landed as for any write (brickworksUnstored).
func _store_in_browser() -> void:
	JavaScriptBridge.eval("(typeof GodotFS !== 'undefined' && GodotFS.is_persistent())"
		+ " ? (GodotFS.sync(), true) : false", false)


## The engine's GodotFS.sync, asked while one runs, drops the ask ("Already
## syncing!"), and what was written meanwhile waits for the next write. So
## that a write now (_store_in_browser) and the engine's own at its next
## frame never drop one another, an ask while one runs runs after it.
## Evaluated in the engine's own scope, once.
const _SYNCS_IN_TURN := """(function () {
	if (typeof GodotFS === 'undefined' || GodotFS.brickworksInTurn) return false;
	const sync = GodotFS.sync;
	let last = (typeof GodotOS !== 'undefined' && GodotOS._fs_sync_promise) || Promise.resolve();
	GodotFS.sync = function () {
		last = GodotFS._syncing ? last.then(function () { return sync(); }) : sync();
		return last;
	};
	GodotFS.brickworksInTurn = true;
	return true;
})()"""


## What this tab's user:// holds at a path, for the page (src/boot/shell.html,
## the storage watch): a write it was told of is waited on until the browser
## stores its bytes, and one the app removed or renamed first (a delete then
## Undo, a Save then a rename, within a second) never lands, so the page said
## "not stored" for the rest of its life (pfrev3 F1). Only the engine's own
## file system knows, so it is asked, from the engine's scope, once.
## window.brickworksFileHeld(path, size): null where no file is there; the
## file's bytes where it is [code]size[/code] long; true where it is
## another length.
const _PAGE_READS_FILES := """(function () {
	if (typeof FS === 'undefined' || typeof GodotFS === 'undefined') return false;
	window.brickworksFileHeld = function (path, size) {
		let stat;
		try {
			stat = FS.stat(String(path));
		} catch (e) {
			if (e && e.errno === GodotFS.ENOENT) return null;
			throw e;
		}
		if (!FS.isFile(stat.mode)) throw new Error('not a file: ' + path);
		return stat.size === size ? FS.readFile(String(path)) : true;
	};
	return true;
})()"""


## What _page_away last heard: null until asked, or once the page said it
## changed.
var _page_hidden: Variant = null
var _on_visibility: JavaScriptObject = null
## window.brickworksKeepNow, held so the page's callable stays alive.
var _keep_now: JavaScriptObject = null
## A mouse (not a finger standing in for one) has moved over the window.
var _mouse_seen: bool = false


static func _nobody_looking() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("document.hidden", true))
	return DisplayServer.get_name() != "headless" \
		and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED


## A file or a link another start of the app handed this window
## (DeskHandoff), in place of a window of its own: the window to the front,
## and a model file opened in a tab of its own as a drop opens one; a library
## set as its link opens one (_maybe_open_library); a shared model's page or
## Open in Brickworks in a tab ([method _open_shared_in_tab]); a page the app
## has nothing for in the browser (AppLink.page_of); the studio's own address
## is this window.
func _take_handed(said: Dictionary) -> void:
	_to_front()
	var file: String = str(said.get("file", ""))
	var by: String = " (its launcher)" if str(said.get("by", "")) == "launcher" else ""
	if not file.is_empty():
		printerr("opened from another start%s: %s" % [by, file])
		if not _bar.open_dropped(PackedStringArray([file])):
			_bar.say(tr("“%s” is not a model Brickworks can open.") % file.get_file())
		return
	var link: String = str(said.get("link", ""))
	printerr("opened from another start%s: %s" % [by, link])
	var page: String = AppLink.page_of(link)
	if not page.is_empty():
		Outside.open_link(page)
		return
	var named: Dictionary = {}
	for argument: String in AppLink.arguments_of(link):
		var pair: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		named[pair[0]] = pair[1] if pair.size() > 1 else ""
	if ModelLibrary.is_id(str(named.get("library", ""))):
		_from_library = str(named["library"])
		_from_library_build = named.has("build")
		await _maybe_open_library()
		return
	var shared: String = str(named.get("copy", named.get("view", "")))
	if SharedModels.is_id(shared):
		var version: String = str(named.get("v", ""))
		await _open_shared_in_tab(shared, version.to_int() if version.is_valid_int() else 0)


## File › Open a link… (the desktop's): a link someone sent, pasted, opened
## as one another start hands this window ([method _take_handed]): a shared
## model in a tab of its own, a library set, or a page the app has nothing
## for in the browser. A brickworks.diy link sent in a chat opens the
## browser on Linux, never this app (uxaudit14 #3): this is the way in. The
## clipboard's link, when it holds one, is in the field already.
func open_link_asked() -> void:
	var asking := NameQuestion.new()
	asking.label = "Link"
	asking.help = tr("A model's link from brickworks.diy, or a brickworks:// one")
	asking.empty_words = tr("Paste the link to open.")
	asking.refuse = func(text: String) -> String: return AppLink.refusal(text)
	var held: String = DisplayServer.clipboard_get().strip_edges() if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) else ""
	var link: String = await asking.ask(self, tr("Open a link"), tr("Paste the link someone sent you."),
		held if AppLink.is_link(held) else "", tr("Open"))
	if link.is_empty():
		return
	await _take_handed({"link": link})


## This window brought to the front, out of the dock if it was minimised.
func _to_front() -> void:
	var window: Window = get_window()
	if window.mode == Window.MODE_MINIMIZED:
		window.mode = Window.MODE_WINDOWED
	window.grab_focus()


## A shared model a link handed this window asks for (its page /m/ID, or the
## viewer's Open in Brickworks, /app?copy=ID): opened in a tab of its own and
## credited to its link as Open in Brickworks' copy is, in a moment, where a
## viewer or a studio of its own took 25 to 30 s to start (desktopwalk 5).
## The person's Save keeps it, as a copy of theirs.
func _open_shared_in_tab(id: String, version: int) -> void:
	var by: Builder.Intent = Builder.carry()
	var job: Working.Job = Working.begin(tr("Fetching the shared model…"))
	var answer: Dictionary = await _shared.fetch(id, version)
	job.end()
	var code: int = int(answer["code"])
	if code != 200 or not answer["body"] is Dictionary:
		if code == 404 or code == 410:
			_link_led_nowhere(id)
		else:
			_bar.trouble("copy_link", "%s %s" % [tr("The shared model could not be copied."),
				SharedModels.trouble(answer, tr("Brickworks did not answer as it should."))],
				tr("Retry"), _open_shared_in_tab.bind(id, version), "", true)
		return
	var shared: Dictionary = answer["body"]
	var name: String = str(shared.get("name", "Shared model"))
	if not await _bar.ask_to_replace("“%s”" % name, by):
		return
	var result: Dictionary = ModelBar.refused_open(await Builder.on_wait(by,
		_bar.open_text_with_progress.bind(str(shared.get("model", "")), name)))
	if not str(result["error"]).is_empty():
		_bar.say("Could not open %s: %s" % [name, result["error"]])
		return
	_store.share_id = ""
	_store.remixed_from = id
	_store.remixed_from_version = maxi(int(shared.get("version", 0)), 0)
	_store.credit = SharedModels.credit_of(shared, id)
	_bar.opened.emit(int(result["placed"]))


## What other tabs (or windows) did to the files this one shares with them,
## about once a second: a model another one saved that this one has open
## is offered as a reload; the parts bin's shelf another one changed is
## read again; a file another one deleted goes here too. On the web the
## page has already copied their writes into this tab's user://
## (src/boot/shell.html); on the desktop every window reads the one folder.
func _watch_other_tabs() -> void:
	# What another start of the app handed this window, taken by its thread
	# (DeskHandoff), at every frame: asking is how that thread knows this
	# loop still runs.
	for handed: Dictionary in DeskHandoff.taken():
		_take_handed(handed)
	var now: int = Time.get_ticks_msec()
	if now - _tabs_looked < 1000:
		return
	# While the view turns, every 3 s: a frame of a phone turning Orthanc is
	# longer than this look's second (main._tell_page).
	if _camera != null and _camera.is_moving() and now - _tabs_looked < 3000:
		return
	_tabs_looked = now
	# A viewer asked to give way by the studio a double-clicked model opened
	# in (DeskHandoff.viewers_leave): it goes, as for its Open in Brickworks.
	if not _viewing.is_empty() and not gave_way and DeskHandoff.asked_to_leave():
		gave_way = true
		printerr("the viewer gives way to the studio a model opened in")
		if viewer_leaves_on_copy:
			get_tree().quit()
			return
	for change: Dictionary in TabSession.changed_elsewhere():
		var path: String = str(change["path"])
		if bool(change["gone"]) and FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		if path == PartShelf.file:
			PartShelf.reread()
	# Named as the file's model, the name it was bound under.
	if _reload_offer != null and not _reload_offer.showing() and _store.saved_elsewhere():
		_reload_offer.offer(_store.own_name())
	# And whether a newer build is live than this tab's (the page asks the
	# site now and then: src/boot/shell.html).
	if _update_offer != null and not _update_offer.showing():
		_update_offer.offer(NewerBuild.live())
	# And whether the browser's copy of the files keeps failing to save after
	# the engine saved it again (StorageKeep.save_failing, startdrops): said
	# in the bell while it stands, with the download, and taken away once a
	# save goes through.
	_say_save_failing(StorageKeep.save_failing())
	# And, once, whether this browser may clear the models (StorageKeep):
	# shown when there are saved models for it to clear. Never to a guest
	# (trystudio): a four-line paragraph and three buttons led their first
	# screen before they had built anything (rel-m418 at 1024). Theirs is the
	# save's one line (_offer_keep), its Download a copy given once the
	# browser has said it will not keep the models. Who is here decides
	# which, so nothing is said before the account has answered: a guest's
	# return, its saved models already there, was taken for an account's in
	# those seconds and given the paragraph and its three buttons over half a
	# phone (uxaudit11 #10).
	if _account != null and not _account.known():
		pass
	elif _guest():
		if not _keep_offer_risk and StorageKeep.at_risk() \
				and Notices.items().any(func(item: Dictionary) -> bool: return str(item["id"]) == "keep_offer"):
			_post_keep_offer()
	elif _storage_offer != null and _store.keeps and not _store.read_only \
			and not _storage_offer.showing() and StorageKeep.at_risk():
		if _phone != null:
			_storage_to_bell()
		else:
			_storage_offer.offer_if_due(ModelStore.any_saved())
	# A window says it still holds its session (TabSession._held).
	if now - _tabs_said_here > 60000:
		_tabs_said_here = now
		TabSession.still_here()
		DeskHandoff.still_here()
		CrashReport.still_here()


## The window closing lets its session go, so the next one to open takes
## it at once rather than once the hold has run out. The working model is
## written first: the autosave waits for a change to settle, and an edit
## made just before closing the app was lost. So is every other tab's, and
## the list of tabs the next start brings back (DocumentManager.write_all):
## writing the shown one alone lost a hidden tab's last edit (editrev5 F2).
func _exit_tree() -> void:
	# Nothing more taken from another start: its thread stops first.
	DeskHandoff.stop()
	if _log != null:
		OS.remove_logger(_log)
	if _store != null and _docs != null:
		_docs.write_all()
	TabSession.release()
	# Quit as it should: no crash to tell next time.
	CrashReport.end()
	# In Updates, Automatic: an update downloaded goes in as the app quits.
	if _updater != null:
		_updater.on_quit()


## Help, Check for updates….
func check_updates() -> void:
	if _update_dialog != null:
		_update_dialog.check()


## Help, Reinstall Brickworks….
func ask_reinstall() -> void:
	if _update_dialog != null:
		_update_dialog.ask_reinstall()


## Help, Restart Brickworks: the model on the baseplate written first, and
## opened again by the window that comes back.
func restart_app() -> void:
	if _updater != null:
		_updater.restart("restart")


func _process(_delta: float) -> void:
	var began: int = Time.get_ticks_usec()
	_process_main(_delta)
	# The ring put away by any way at all (a plain right click let go before
	# it showed closes it with no word): the bars back beside the selection.
	if (_bars_aside or _inspector_after_ring) and not radial_up():
		_bars_aside = false
		_bars_after_ring()
	_main_process_us = Time.get_ticks_usec() - began
	FrameLaps.add(&"main.process", began)


var _main_process_us: int = 0
## The revision the status bar's weighing last said whether it stands for,
## and when (ticks, ms): the page's "weigh".
var _said_revision: int = -1
var _said_at: int = 0
## The model's revision as _weigh last saw it change, and when (ticks, ms).
var _changed_revision: int = -1
var _changed_at: int = 0
## What the last telling of the page took, piece by piece, in ms.
var _told_laps: Dictionary = {}
var _weighed_us: int = 0
## Whether weigh_joints is copying the model a slice a frame now, and how
## many of its copies a change let go of (weighsame_probe reads both).
var _weigh_copying: bool = false
var _weigh_copies_dropped: int = 0


func _process_main(_delta: float) -> void:
	_answering = Wake.take_heard()
	if _budget != null:
		_budget.lighten(_finger_moving())
	var lap: int = Time.get_ticks_usec()
	_render_when_idle()
	FrameLaps.add(&"main.render_when_idle", lap)
	_watch_view()
	_steer_from_keys(_delta)
	# Aimed from the keyboard: the ghost keeps to the middle of the view as
	# the keys slide and turn it.
	if (_aim_by_keys or _aim_plate) and _camera.global_transform != _aimed_from:
		_aimed_from = _camera.global_transform
		_refresh_preview()
	# Held is what the frames saw (PressHold).
	if _press_brick != 0:
		_press_hold.saw()
	if _touch_index != -1:
		_touch_hold.saw()
	lap = Time.get_ticks_usec()
	if not _viewing.is_empty():
		_view_hover()
		_play_frame()
	else:
		_select_hover()
	# The pointer's picture, where there is a pointer: a phone's fingers
	# draw none, and working out what it would be (a line through the model
	# under where the last finger was among it) was half a millisecond of
	# every frame there at a quarter speed (idleframes).
	if _cursors != null and (_mouse_seen or not DisplayServer.is_touchscreen_available()):
		_cursors.show_for(_cursor_state())
	FrameLaps.add(&"main.hover", lap)
	# A box whose ending went somewhere else.
	#
	# Letting go over a button hands the release to that button, which
	# handles it and stops it there — so the guard above never runs and
	# the box is still being drawn with nothing holding it. The camera
	# keeps the same watch over its own drags, after the same bug.
	# Only a box this handler saw begin.
	#
	# Asking the marquee alone was enough to select an entire model on
	# startup: a motion event arriving with a stale left-button mask
	# puts it into drawing without any press ever reaching here, and the
	# watchdog then dutifully finished a box nobody drew. Everything
	# selected, "took 50" in the bar, and one keypress from deleting the
	# lot.
	if _box_began and _marquee != null and _marquee.is_drawing() \
			and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_finish_box(Input.is_key_pressed(KEY_SHIFT))
	# And a dragged part whose release went somewhere this never heard.
	if (_dragging_part or _press_brick != 0 or not _left_nav.is_empty() or _pending_left) \
			and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
			and not DisplayServer.is_touchscreen_available():
		_press_brick = 0
		_pending_left = false
		if not _left_nav.is_empty():
			_left_nav = ""
			_camera.end_drag(MOUSE_BUTTON_LEFT)
		if _dragging_part:
			_drop_dragged(_pointer())
	_follow_unseen_move()
	if _store != null:
		var ticking: int = Time.get_ticks_usec()
		_store.tick()
		FrameLaps.add(&"main.store_tick", ticking)
		_watch_other_tabs()
	# The window's other documents keep their work too, shown or not: one an
	# actor builds in while another is shown is written to its own journal.
	if _docs.docs.size() > 1:
		for doc: ModelDocument in _docs.docs:
			if doc.store != null and doc.store != _store and not doc.restoring:
				doc.store.tick()
		_follow_released()
	# tabs.json, for a camera moved or a model saved or renamed since: looked
	# at every two seconds, written only when it says something new.
	if Time.get_ticks_msec() - _tabs_looked_at >= 2000:
		_tabs_looked_at = Time.get_ticks_msec()
		lap = Time.get_ticks_usec()
		_redot_hidden()
		_keep_tabs()
		FrameLaps.add(&"main.keep_tabs", lap)
	# A tab pressed while the model shown was being opened, shown now it is in
	# (show_tab).
	if _tab_wanted != null and (not _bar.is_opening()
			or Time.get_ticks_msec() - _tab_wanted_at > ModelBar.LANDING_WAIT_MS):
		var wanted: DocView = _tab_wanted
		_tab_wanted = null
		if _docs.views.has(wanted):
			_docs.show_view(wanted)
	# A tab an open made for itself and did not open in, given back.
	_give_back_tab()
	# DocRebind's reading of the window's scripts, done a little a frame
	# before the first switch needs it (warm_rebind).
	if not _rebind_warm.is_empty():
		_warm_rebind_step()
	var weighing: int = Time.get_ticks_usec()
	_weigh()
	_weighed_us = Time.get_ticks_usec() - weighing
	FrameLaps.add(&"main.weigh", weighing)
	var telling: int = Time.get_ticks_usec()
	_tell_page()
	_told_this_frame_us = Time.get_ticks_usec() - telling
	FrameLaps.add(&"main.tell_page", telling)
	if _counts == null:
		return
	# Frame time belongs beside the counts: the whole point of batching is
	# that the counts can grow without it moving.
	# The counts line is rebuilt from its parts rather than patched, so
	# repeated frames cannot accrete suffixes.
	var line: String = _counts_base
	# Simple's empty plate: what to do first is the hint, on the status
	# line's left where a hint is said, not in the facts at its right
	# (studio3); Simple has no tool of its own to give a hint.
	# (Simple's own line gives the status line's left its words there:
	# SimpleLayer._tell_status.)
	var first_words: bool = _counts_base.begins_with("Nothing built yet") and controls_layer() == &"simple"
	if _shell != null and _shell.status != null and controls_layer() != &"simple":
		_shell.status.idle_words = ""
	# An empty model's line said once, where the eye is (uxfixG): the Model
	# tab says it while it shows (Outliner, its ModelEmpty), else this does.
	# It was said three times at once, the tab, here and the inspector.
	# And not while Build your first model's card says what to do first
	# (FirstBuild): one instruction at a time (uxaudit5 item 3).
	var guided: bool = _shell != null and _shell.first_build != null and _shell.first_build.guiding()
	# Nor while Wall or Roof is on: "pick a part, then click the baseplate"
	# is not what either does, and the tool's own hint says what does
	# (uxaudit8 #2).
	var housing: bool = _house != null and _house.active()
	# Nor under a Build together link's invitation (uxaudit10): what comes
	# first there is a name, then the session's model, never a part picked.
	var invited: bool = _together_dialog != null \
		and not (_together_dialog.get("guest_invite") as Dictionary).is_empty()
	# A part in hand over a bare plate: what a click does with it, the part
	# named, as the first part's card says it (FirstPart). "Nothing built yet:
	# pick a part" stood under "A Brick 2×4 is in your hand" (uxaudit9 #7).
	var bare: bool = _counts_base.begins_with("Nothing built yet")
	if bare and not first_words and not guided and not housing and controls_layer() != &"simple" \
			and not _hand_part().is_empty():
		line = Outliner.hand_words(_part_said(_hand_part()), _store != null and _store.model_floor.is_plate(),
			_phone != null or DisplayServer.is_touchscreen_available())
	elif first_words or bare and (_model_tab_shown() or guided or housing or invited):
		line = ""
	if _stats_shown:
		line += " · fps %.0f" % Engine.get_frames_per_second()
		# The edit door's counts (ModelDocument): changes made outside the
		# model's edit, and changes refused for a model no longer open.
		var edits: String = ModelDocument.counts_said()
		if not edits.is_empty():
			line += " · " + edits
	if not _stability_text.is_empty():
		line += " · " + _stability_text
	_counts.text = line
	# No empty pill before the first count.
	_counts.self_modulate.a = 0.0 if line.is_empty() else 1.0


## The left panel's Steps list as a check reads it (StepsList.state), {}
## while it is not shown.
func _steps_list_state() -> Dictionary:
	var left: Control = _frame.get("left") as Control if _frame != null else null
	var list: Variant = left.get("steps_list") if left != null else null
	if list == null or not is_instance_valid(list) or not (list as Control).is_visible_in_tree():
		return {}
	return (list as Control).call("state")


## The part in hand to put down with the Place tool, "" for none (a carry, a
## figure or another tool holds no part to put down).
func _hand_part() -> String:
	if _verbs == null or _verbs.mode != "place" or _builder == null or _builder.is_carrying():
		return ""
	return _builder.held_part


## Whether the model tree is in sight as a tab: the left panel's Model page at
## a desk, the Parts sheet open on Model on a phone (uxfixG). An empty model
## says what to do there and not on the status line as well.
func _model_tab_shown() -> bool:
	var left: Control = _frame.get("left") as Control if _frame != null else null
	if left != null and left.is_visible_in_tree() and str(left.call("chosen")) == "Model":
		return true
	if _phone != null and str(_phone.get("_page")) == "Model":
		var sheet: Variant = _phone.get("_parts")
		return sheet != null and is_instance_valid(sheet) and bool(sheet.call("is_open"))
	return false



## The palette the number keys reach for: a readable spread rather than
## the first twelve codes, which are mostly greys and browns.
const QUICK_COLORS: Array[int] = [4, 14, 2, 1, 26, 25, 15, 0, 70, 191]

## Parts the bracket keys cycle. A starter bin, not the catalogue — the
## catalogue has 24,731 entries and needs a search box, which is next.
const QUICK_PARTS: Array[String] = [
	"3005", "3004", "3622", "3009", "3003", "3001", "3007",
	"3024", "3023", "3020", "3031", "3068b", "3040b", "3298", "4070", "3062b"]

var _part_index: int = 5
var _color_index: int = 0


## How long a finger must stay down to mean "take this one off"
## rather than "put one here", in milliseconds.
const HOLD_MS := 480
const PressHold := preload("res://src/ui/press_hold.gd")


var _touch_index: int = -1
## How long that finger has been held still: what the frames saw
## (PressHold), as a press held for a chain is. On a phone drawing a frame
## a second a tap's down and up come a frame apart, and timed by the clock
## it read as a hold and took a brick off.
var _touch_hold := PressHold.new()

## A left press on a part with the Select tool, not yet a click or a drag:
## the part, where the press was, and whether it copies (Ctrl).
var _press_brick: int = 0
var _press_at: Vector2 = Vector2.ZERO
var _press_copies: bool = false
## The selection a drag from that press replaces, for a second finger to put
## back (_second_finger): null when the part was in it, as the drag carries
## the selection and putting it back selects it again.
var _press_selection: Variant = null
## The selection a grab made of the part it took hold of (_grab_on_joint),
## while it stands as the grab left it: the grab's choice, not the person's.
var _grab_chose: Dictionary = {}
## A part (with its selection) picked up by a drag and following it.
var _dragging_part: bool = false
## A part grabbed by a drag and moved about its joint (GrabDrag).
var _grab_drag: GrabDrag
var _grabbing: bool = false
## How long the press that may become a grab has been held still where it
## began, and how long it must be to take the part by its chain of joints
## (GrabChain), ms. Held is what the frames saw (PressHold): in a browser
## drawing a frame a second, a press and the drag straight after it come a
## frame apart, and timed by the clock they read as a hold (grab_flow on
## m78's preview: the pendulum taken by its chain, never swung); timed from
## the frame that handled the press, that frame's own work did (m81's: the
## flywheel taken by its chain, never spun).
var _press_hold := PressHold.new()
const CHAIN_HOLD_MS := 400
## A left press that is not yet a click or a drag. A drag from it moves the
## view ("turn", "slide", "zoom") or draws a box ("box"); "" for a finger,
## whose drags are the camera's. Nothing is placed or selected until it
## comes up without having moved. Alt: a click takes the part into hand.
## Right: Ctrl-click on a Mac, which is a right click.
var _pending_left: bool = false
var _pending_verb: String = ""
var _pending_alt: bool = false
var _pending_right: bool = false
## A finger's press that moved: the camera turned the view, and the
## release is nobody's click.
var _left_spent: bool = false
## A left drag lent to the view, while it lasts: its verb.
var _left_nav: String = ""
## How far a press may move and still be a click, in interface units.
const DRAG_SLOP := 5.0


## The part under the pointer, for a key that acts on it: none when the
## pointer is over a panel, which a key must not reach through.
func _brick_under_pointer() -> int:
	var at: Vector2 = _pointer()
	if _verbs == null or _over_interface(at):
		return 0
	return _verbs.brick_at(at)


## Where a press, a release or the system says the pointer is, as the move
## that put it there says.
##
## A browser tells Godot a move to the fraction of a CSS pixel (its
## pointermove) and a press or release in whole CSS pixels, cut down
## (mousedown's and mouseup's clientX), and the system's pointer then
## follows the press. A click aims before it puts (a finger has no move
## before it), so it aimed up to a pixel up and left of where the ghost
## had been aimed, and on the edge of a face, or against a side where
## the place steps by 2 LDU, it put the part somewhere else: the plane's
## clip plates went down a stud forward and 2 LDU up from where their
## ghosts stood, and of 35 clicks stepped across a plate's edge 16 put a
## clip plate other than where its ghost showed (2026-10-16,
## tools/web/placing_flow.mjs). A position within that pixel of the last
## move is that move.
func _true_point(at: Vector2) -> Vector2:
	var css: float = _css_pixel()
	var off: Vector2 = _pointer_at - at
	if absf(off.x) <= css + 0.01 and absf(off.y) <= css + 0.01:
		return _pointer_at
	return at


## A CSS pixel in the model's units: the browser's device pixels a CSS
## pixel, through the window's scale. A screen pixel off the web.
func _css_pixel() -> float:
	return maxf(DisplayServer.screen_get_scale(), 1.0) \
		/ maxf(get_viewport().get_final_transform().get_scale().x, 0.01)


## Where the pointer is now: where the app last saw it move or press
## (_input), unless the system's pointer has moved since without the app
## seeing it, over a window of its own (a menu, a dialog).
##
## A ghost aimed with no event of its own (the part's shape arrived, a
## colour or a key) was aimed at the system's pointer, which is not always
## where the app last saw the pointer: with a probe's events it is wherever
## the real pointer was left, so a part whose shape arrived after the move
## onto the model had its ghost put back there, 260 pixels off, while a
## click put the part under the pointer (placing_probe, 2026-10-16); in a
## browser it is the press's whole pixel (_true_point).
func _pointer() -> Vector2:
	# A part taken in hand from the keyboard is aimed at the middle of the
	# view until the mouse moves: the keys slide and turn the view under it,
	# and Return puts it down there.
	if _aim_by_keys:
		return _model_rect().get_center()
	# A finger's first part waits at the plate's middle, where its card points.
	if _aim_plate and _first_part != null:
		var middle: Variant = _first_part.call("aim_point")
		if middle is Vector2:
			return middle
	var system: Vector2 = get_viewport().get_mouse_position()
	if _pointer_at.x > -INF and system.distance_to(_system_at) <= _css_pixel() * 1.5:
		return _pointer_at
	return _true_point(system)


## Set while the part in hand was taken from the keyboard and the mouse has
## not moved since (PartsBin.chose_by_keyboard): [method _pointer] is then the
## middle of the view.
var _aim_by_keys: bool = false
var _aimed_from: Transform3D = Transform3D()
## Set while a phone's first part is in hand and no finger has touched since
## (FirstPart): [method _pointer] is then the plate's middle. A finger raises
## no hover, so the ghost stood where the last touch was, the Welcome's ×,
## half off the plate's edge like a brick put down askew (uxaudit9 #7).
var _aim_plate: bool = false


## A move the app never saw, followed as it would have been.
##
## In a browser the last move off a part's tile onto the model (a jump, as
## Playwright makes, or a quick hand) went to the tile's tooltip as it
## closed, a window of its own, and not to the app: the system's pointer was
## on the model, the app's last sight of it halfway there, and the ghost
## stood where that half-move had aimed it, 500 LDU off behind the bin,
## until the next move, while a click put the part under the pointer
## (2026-10-16, tools/web/placing_flow.mjs). Only once the moves have
## stopped coming (a pointer in motion is ahead of its events), not while a
## button is down, not off the window, and not while a window other than a
## tooltip is up: a menu's or a dialog's moves are theirs. One distance a
## frame otherwise.
func _follow_unseen_move() -> void:
	if not (_pointer_at.x > -INF) or Time.get_ticks_msec() - _pointer_seen_ms < 150:
		return
	var system: Vector2 = get_viewport().get_mouse_position()
	if system.distance_to(_system_at) <= _css_pixel() * 1.5:
		return
	if Input.get_mouse_button_mask() != 0 or not get_viewport().get_visible_rect().has_point(system):
		return
	for sub: Window in get_window().get_embedded_subwindows():
		if sub.visible and not Tooltips.is_tooltip(sub):
			return
	_pointer_at = system
	_system_at = system
	_hover_again()


## A button's event, at the place the move before it says (_true_point).
func _pointed(button: InputEventMouseButton) -> InputEventMouseButton:
	var at: Vector2 = _true_point(button.position)
	if at == button.position:
		return button
	var moved: InputEventMouseButton = button.duplicate()
	moved.global_position = button.global_position + (at - button.position)
	moved.position = at
	return moved


## What a left drag from this press does, by the tool and the keys held:
##
##   a view tool (O, H, Z)     its own: turn, slide or zoom
##   Space held                slide, as a hand tool does everywhere
##   Alt                       turn; Alt-Shift slides, Alt-Ctrl (Cmd) zooms
##   Ctrl (Cmd on a Mac)       a box, which selects what it catches
##   anything else             turn, and with Shift slide (ViewPrefs)
##
## "" for a finger: its drags belong to the camera, which turns the view
## with them already.
func _left_drag_verb(button: InputEventMouseButton) -> String:
	if button.device == InputEvent.DEVICE_ID_EMULATION:
		return ""
	var held: bool = button.meta_pressed if EditVerbs.on_mac() \
		else (button.ctrl_pressed or button.meta_pressed)
	if _verbs != null and _verbs.is_view_tool():
		var own: String = _verbs.view_verb()
		if button.shift_pressed and own != "zoom":
			return "slide" if own == "turn" else "turn"
		return own
	if Input.is_key_pressed(KEY_SPACE):
		return "slide"
	if button.alt_pressed:
		if held:
			return "zoom"
		return "slide" if button.shift_pressed else "turn"
	if held:
		return "box"
	return ViewPrefs.drag_verb(MOUSE_BUTTON_LEFT, button.shift_pressed)


## The left button lent to the view until it comes up.
func _start_left_nav(verb: String, at: Vector2) -> void:
	_pending_left = false
	_left_nav = verb
	_builder.hide_preview()
	_camera.begin_drag(MOUSE_BUTTON_LEFT, at, verb)


## A right click: lets go of what is in hand and goes back to Select, as
## Studio's does. It takes nothing off the model (Delete does, or the Delete
## tool) — the right button is for looking.
func _right_click(at: Vector2 = Vector2(-1, -1)) -> void:
	# Simple has no part menu: a selected part's own buttons are on screen,
	# and the menu here is Full's, hidden (simplereview F2).
	if _layer == &"simple":
		return
	# At rest, on a part: its menu, as Studio and Mecabricks have one. The
	# part is selected first unless it is already in the selection, which
	# the menu then acts on whole: a sub-assembly taken whole has the menu
	# for one (Commands.CONTEXT's "group"). On empty space round the model,
	# the menu for that: paste, select, show, the view. Each made from the
	# command registry, every row its command's.
	if _verbs != null and _shell != null and at.x >= 0.0 and _verbs.mode == "select" \
			and not _builder.is_carrying() and not _builder.is_holding_figure():
		var brick_id: int = _verbs.brick_at(at)
		if brick_id != 0 and not _builder.is_locked(brick_id):
			if not _builder.selection.has(brick_id):
				_builder.select_brick(brick_id, false)
			_builder.hide_preview()
			if _phone != null:
				_phone.open_context(_context_title(brick_id))
			else:
				var whole: bool = _shell.assemblies != null \
					and not _shell.assemblies.selected_assembly().is_empty()
				_shell.open_context(at, "group" if whole else "part")
			return
		if brick_id == 0 and _phone == null:
			_builder.hide_preview()
			_shell.open_context(at, "empty")
			return
	if _verbs != null:
		if _builder.is_carrying():
			_verbs.put_away()
		_builder.drop_figure()
		_verbs.set_mode("select")
	_refresh_preview()


# -- the radial menu: the most used commands at the hand (docs/NEXTGEN.md 3b) --

## The ring (ui/components/bw_radial_menu.tscn) and its rings from the
## commands (src/ui/radial_rings.gd). Held right button over the view, a
## finger's long press, or the menu key (Shift+F10) open it; a plain right
## click is still the menu on a part.
##
## Neither is named here: the design system (ui/) comes in the web's data
## pack, after the first screen's scripts are made (tools/web/pck_split.py),
## and so do the rings (Later). They are made a moment after the studio,
## once the frames have settled, or at the first press that wants them, and
## spoken to by name.
var _radial: CanvasLayer
var _rings: RefCounted
const RADIAL_SCENE := "res://ui/components/bw_radial_menu.tscn"
## How a ring is opened (BwRadialMenu.By).
const RADIAL_MOUSE := 0
const RADIAL_TOUCH := 1
const RADIAL_KEY := 2
## What the ring up is for: "part", "parts" or "empty"; where it opened, and
## whether by the keys (which act on the selection, not on what is under
## the pointer).
var _radial_on: String = ""
var _radial_at := Vector2.ZERO
var _radial_keys: bool = false


## [method _make_radial] once its two scripts are compiled on a worker.
## Compiled here, the ring's scene (34 ms) and RadialRings (43 ms) were one
## frame of 80 ms two seconds into every start, under whatever the person
## had just begun: simplemore's first open of Every brick on a phone (12-08).
## Made by then on a right press, this takes nothing more.
func _make_radial_soon() -> void:
	await _after_pick_warm()
	var rings: GDScript = await Later.script_in_background(&"RadialRings", null)
	var scene: PackedScene = null
	if ResourceLoader.load_threaded_request(RADIAL_SCENE) == OK:
		while ResourceLoader.load_threaded_get_status(RADIAL_SCENE) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		scene = ResourceLoader.load_threaded_get(RADIAL_SCENE) as PackedScene
	if rings != null:
		_make_radial(scene)


## [param scene]: the ring's scene loaded already, else loaded here.
func _make_radial(scene: PackedScene = null) -> void:
	if _radial != null or _shell == null or not is_inside_tree():
		return
	if scene == null:
		scene = load(RADIAL_SCENE) as PackedScene
	if scene == null:
		return
	_rings = Later.make(&"RadialRings") as RefCounted
	_rings.set("shell", _shell)
	_rings.set("more", _radial_more)
	_radial = scene.instantiate() as CanvasLayer
	get_tree().root.add_child(_radial)
	_radial.connect(&"armed", _radial_armed)
	_radial.connect(&"chosen", func(id: String) -> void:
		_rings.call("run", id, _radial_at)
		_bars_after_ring())
	_radial.connect(&"refused", func(id: String) -> void:
		_rings.call("end_preview")
		_rings.call("refuse", id)
		_bars_after_ring())
	_radial.connect(&"hovered", func(id: String) -> void: _rings.call("preview", id))
	_radial.connect(&"cancelled", func() -> void:
		_rings.call("end_preview")
		_bars_after_ring())


## The ring for the probes and the checks (src/dev/radial_menu_probe.gd).
func radial_menu() -> CanvasLayer:
	return _radial


## A part seated by the person's own hand (FeelEvents.SEAT): its picture
## pressed onto its studs and back (BuildFeel), as its snap plays
## (FeelAudio) on the same event. Simple seats what it puts down its own way
## (SimpleLayer._seat).
func _settle_on_seat(event: StringName, detail: Dictionary) -> void:
	if event != FeelEvents.SEAT or _layer == &"simple" or not detail.has("brick"):
		return
	_builder.settle(int(detail["brick"]))


## Whether the ring has the press or is up: the bar at the selection stands
## aside meanwhile. It stood half under the ring, the same acts twice at the
## hand (ngint, 12-06).
func radial_up() -> bool:
	return _radial != null and bool(_radial.call("is_open"))


## Whether the bars were put aside for the ring and not yet brought back.
var _bars_aside: bool = false
## Whether the right-hand column waits for the ring to follow the selection.
var _inspector_after_ring: bool = false
## The ring selecting what it opens on (_radial_ring).
var _ring_selecting: bool = false


## The ring done with: each bar where the selection now is, as it was, and
## the right-hand column with what is selected.
func _bars_after_ring() -> void:
	if _inspector_after_ring and not radial_up():
		_inspector_after_ring = false
		_inspector_follows.call_deferred(_builder.selection.size())


## Whether a ring may open here: on the model, with the Select tool and
## nothing in hand, while nothing is laid. In Simple by the right button and
## the keys only: a finger held on a brick there lifts it to move
## (SimpleLayer), and the brick's own buttons are beside it.
func _radial_may(at: Vector2, by: int) -> bool:
	return _shell != null and _viewing.is_empty() and not _store.laying \
		and (_layer != &"simple" or by != RADIAL_TOUCH) \
		and _verbs != null and _verbs.mode == "select" and not _builder.is_carrying() \
		and not _builder.is_holding_figure() and not _shell.read_only \
		and (by == RADIAL_KEY or not _over_panel_at(at))


## A right button or a finger down on the model: the ring's if held still.
## False when it is not the ring's to watch.
func _radial_press(at: Vector2, by: int, held: int) -> bool:
	if not _radial_may(at, by):
		return false
	_make_radial()
	if _radial == null:
		return false
	_radial_at = at
	_radial_keys = false
	_radial.call("press", at, by, _radial_ring, _radial_hole, held)
	return true


## The menu key or Shift+F10: the ring at the pointer over the model, else at
## the selection's middle, else the view's, up for the keys.
func _radial_by_key(key: int) -> bool:
	if not _radial_may(Vector2.ZERO, RADIAL_KEY):
		return false
	_make_radial()
	if _radial == null or bool(_radial.call("is_open")):
		return false
	var room: Rect2 = get_viewport().get_visible_rect()
	var at: Vector2 = _pointer_at if room.has_point(_pointer_at) and not _over_panel_at(_pointer_at) \
		else Vector2(-1, -1)
	if at.x < 0.0 and not _builder.selection.is_empty():
		var box: AABB = _selection_bounds()
		if not _camera.is_position_behind(box.get_center()):
			at = _camera.unproject_position(box.get_center())
	if at.x < 0.0 or not room.has_point(at):
		at = room.get_center()
	_radial_at = at
	_radial_keys = true
	_radial.call("open_by_key", at, _radial_ring, _radial_hole, key)
	return true


## As the press becomes the ring's: what it is on, selected as a right click
## selects it, and that thing's ring.
func _radial_ring() -> Array:
	_rings.set("simple", _simple if _layer == &"simple" else null)
	var brick_id: int = 0
	if _radial_keys and not _builder.selection.is_empty():
		brick_id = int(_builder.selection.keys()[0])
	else:
		brick_id = _verbs.brick_at(_radial_at)
		if brick_id != 0 and _builder.is_locked(brick_id):
			brick_id = 0
		if brick_id != 0 and not _builder.selection.has(brick_id):
			# Selected as the ring arms, before it counts as up.
			_ring_selecting = true
			_builder.select_brick(brick_id, false)
			_ring_selecting = false
	if brick_id != 0:
		_radial_on = "parts" if _builder.selection.size() > 1 else "part"
		_radial.set("title", _context_title(brick_id))
	else:
		_radial_on = "empty"
		_radial.set("title", tr("The view"))
	_builder.hide_preview()
	# Kept over the model, clear of the toolbar and the panels round it.
	_radial.set("room", _over_model.get_global_rect() if _over_model != null else Rect2())
	return _rings.call("ring", _radial_on)


## The hole: round what the ring is for as it stands on the screen, so the
## ring never covers it (the ring keeps it within its own bounds).
func _radial_hole(at: Vector2) -> float:
	if _radial_on == "empty" or _builder.selection.is_empty():
		return 0.0
	var box: AABB = _selection_bounds()
	var far: float = 0.0
	for corner: int in 8:
		var point: Vector3 = box.get_endpoint(corner)
		if not _camera.is_position_behind(point):
			far = maxf(far, _camera.unproject_position(point).distance_to(at))
	return far


## The press is the ring's: no part follows the finger, nothing is put down
## where it lifts, and the view does not turn with it.
func _radial_armed() -> void:
	# A part taken up since the press: a finger that carried it, on a box too
	# loaded for the ring's own watch to see it move (devicewalk ipadside at
	# load 86, the ring over the part in hand and the walk's taps on it).
	# Handed back: the finger's moves and its lift are the carry's or the
	# grab's (BwRadialMenu.cancel), or the part never followed the finger and
	# was never put down (uxaudit14 #8).
	if _builder.is_carrying() or _dragging_part or _grabbing:
		_radial.call("cancel", true)
		return
	_bars_aside = true
	_press_brick = 0
	_builder.hide_preview()
	if int(_radial.get("by")) == RADIAL_TOUCH:
		_camera.let_go_of_fingers()
		_camera.swallow_next_click()
		if _phone_hold != null:
			_phone_hold.stop()


## More: the whole menu for what the ring was on, where it opened, as a right
## click there opens it (_right_click): a part's, a sub-assembly's taken whole,
## or empty space's (Commands.CONTEXT); a part's sheet on a phone, which has
## no menu on empty space, so every command there (Find a command).
func _radial_more(at: Vector2) -> void:
	if _phone != null:
		if _radial_on == "empty":
			_shell.run("palette")
		else:
			_phone.open_context(str(_radial.get("title")))
	elif _radial_on == "empty":
		_shell.open_context(at, "empty")
	else:
		var whole: bool = _shell.assemblies != null \
			and not _shell.assemblies.selected_assembly().is_empty()
		_shell.open_context(at, "group" if whole else "part")


## The parts' search with the keys in it: "/", and the radial menu's Search
## (Shell's search_parts). Simple's own sheet of every part in Simple.
func search_parts() -> void:
	if _layer == &"simple" and _simple != null and bool(_simple.call("run_key", "search")):
		return
	if _phone != null and _phone.has_method("open_parts"):
		_phone.call("open_parts")
	if _bin:
		# The column opened first, if it was folded away: the search box is in it.
		# A phone's parts are its Parts sheet, its drawer the model tree's.
		if _phone == null:
			_bin_dock.set_open(true)
		parts_finder().call(&"focus_search")


## The parts' search a person sees: the browser's (PartsDock) where the
## studio's frame holds it in the parts column, else the bin's. Under the
## frame the bin's column is made but out of sight under the browser, and
## "/" put the caret in its hidden search: Godot lets a hidden field's focus
## go at the next key, so what was typed next ran as a shortcut instead, "-"
## zooming out (controls_probe, rel-m385), and nothing typed showed anywhere.
func parts_finder() -> Control:
	# In the left column's slot, or under the studio's frame in its left
	# panel's Parts page in that slot (LeftPanel.lend): asked for its own
	# parent alone, the frame's browser was not the finder, and Search the
	# parts (Ctrl+Shift+F) put the keys in the bin out of sight, and the page
	# was told none of the browser's controls (placing, bin: rel-m390).
	if _parts_dock != null and _parts_slot != null and _parts_slot.is_ancestor_of(_parts_dock):
		return _parts_dock
	# A phone's or a tablet's Parts sheet holds the browser too (phoneparts):
	# the bin is kept out of sight in the phone's layout.
	if _parts_dock != null and _phone != null and _phone.is_ancestor_of(_parts_dock):
		return _parts_dock
	return _bin


## What the person holds and where their view is going, as a session's
## call begins (CommandSocket._run): for [method after_session_call].
func hand_and_view() -> Dictionary:
	return {"part": _builder.held_part, "colour": _builder.held_color,
		"figure": not _builder.held_figure.is_empty(), "carrying": _builder.is_carrying(),
		"mode": _verbs.mode if _verbs != null else "", "revision": _world.revision,
		"aim": _camera_aim()}


## A session's call ended: nothing it put in the person's hand stays
## there, and a model it changed is framed, unless the person turned the
## view meanwhile. walk239 (M13, M4): a session's print_part left its print
## in hand ("click puts one down", as a person's own new print is), so the
## first click dropped a stray panel, and after a session built a taco truck
## the view was still framed on the empty baseplate it began on, a corner
## of the truck filling it.
func after_session_call(before: Dictionary) -> void:
	if before.is_empty() or _verbs == null:
		return
	# Only what a session took up itself (Carry.by): parts the person pasted,
	# duplicated or picked up while it worked are theirs to put down. Taken
	# for the call's because they were not in hand as it began, a paste held
	# while a design was checked went with the call's end (tfqrev2 R4).
	var sessions: bool = _builder.is_carrying() and not _builder.carrying.by.is_empty()
	var handed: bool = _builder.held_part != str(before["part"]) \
		or _builder.held_color != int(before["colour"]) or _verbs.mode != str(before["mode"]) \
		or sessions or (not _builder.held_figure.is_empty() and not bool(before["figure"]))
	if handed:
		if sessions:
			_verbs.put_away()
		if not bool(before["figure"]):
			_builder.drop_figure()
		_builder.held_part = str(before["part"])
		_builder.held_color = int(before["colour"])
		_verbs.set_mode(str(before["mode"]))
		if _bin != null and not _builder.held_part.is_empty():
			_bin.show_held(_builder.held_part, _builder.held_color)
		_refresh_preview()
	if _world.revision != int(before["revision"]) and _camera_aim() == before["aim"]:
		_camera.frame(_built_bounds())


## Where the view was going when something was asked in the panel, or when
## the app last framed what it built, and what the model was then: nothing,
## or whole in view. A design from nothing is framed as Open frames a model,
## and a change that takes a model seen whole out of view is framed again,
## each as Frame all frames it (_ground_for_the_model). A person who turned
## the view meanwhile keeps theirs, as after a session's call, and one looking
## closely at part of the model keeps that.
var _aim_for_design: Array = []
var _design_from_nothing: bool = false
var _design_was_whole: bool = false


func _note_design_asked() -> void:
	_aim_for_design = _camera_aim()
	_design_from_nothing = _model_bounds().size.length_squared() <= 0.0
	_design_was_whole = _design_from_nothing or _whole_in_view(_model_bounds())


func _frame_for_design() -> bool:
	if _aim_for_design.is_empty() or _camera_aim() != _aim_for_design:
		return false
	return _design_from_nothing or (_design_was_whole and not _whole_in_view(_model_bounds()))


## Whether every corner of [param box] is drawn inside the part of the window
## the model is seen in, as the view is now.
func _whole_in_view(box: AABB) -> bool:
	var seen: Rect2 = _camera.seen_rect()
	for n: int in 8:
		var corner: Vector3 = box.get_endpoint(n)
		if _camera.is_position_behind(corner) or not seen.has_point(_camera.unproject_position(corner)):
			return false
	return true


## Where the view is going: its turn, tilt, distance and focus.
func _camera_aim() -> Array:
	return [_camera.get("_target_yaw"), _camera.get("_target_pitch"),
		_camera.get("_target_distance"), _camera.get("_target_focus")]


## The example car of a first visit is on the baseplate, untouched, and the
## account signed in keeps models: the one saved last is opened in its
## place, once a start. walk239 (A16) and walk180 (D2): signed in on a new
## browser, a phone or a fresh desktop, a person was shown the example car,
## not their own work. An account with none keeps the car, which is what a
## first visit sees dimmed behind the sign-in screen and what every browser
## flow starts from; a person who had a model on the screen here gets it
## back from this device's own copy before any of this (ModelStore.restore).
func _open_theirs() -> void:
	if _theirs_opened or not (car_untouched() or _still_bare()) or _cloud.newest.is_empty() \
			or not _copying.is_empty() or not _from_library.is_empty() or _store.read_only \
			or _bar.is_opening():
		return
	var path: String = ModelStore.SAVE_DIR + _cloud.newest + ".ldr"
	if not FileAccess.file_exists(path) or _view_holding(path) != null:
		return
	_theirs_opened = true
	var into: ModelDocument = _docs.active().doc
	var placed: int = await _bar.open_with_progress(path)
	if placed >= 0:
		_bringing_theirs = true
		_bar.opened.emit(placed)
		_bringing_theirs = false
		# As it came: what was done to it is counted from here.
		_brought = [into, path, into.builder.history_depth()]
		_bar.say("Opened %s, the model you saved last%s" % [_cloud.newest,
			ModelBar.unshown_words(_store)])


## Whether [method _open_theirs] has opened one this start.
var _theirs_opened: bool = false


# -- a saved model asked for by the address, still on its way (toolsB) ----------

## The saved model ?model= asked for that was not in this browser at start
## (ModelStore.SAVE_DIR's file of an account's model, from /profile's Your
## models), "" for none: opened once CloudModels' look has brought it.
var _saved_coming: String = ""
## How long the start waits for the account to bring it, s, before it says
## the link leads nowhere: a look with a few hundred models takes under a
## minute on a slow line.
const SAVED_COMING_S := 120.0


## Whether [param path] is a saved model's file this browser has not got,
## which the account may bring: on the web, where the account keeps models.
func _saved_comes(path: String) -> bool:
	return OS.has_feature("web") and path.begins_with(ModelStore.SAVE_DIR) and path.ends_with(".ldr") \
		and not FileAccess.file_exists(path) and _account != null and _cloud != null and _cloud.keeps


## A saved model opened by the address: called as it is saved, its file's
## name (an account's model is SAVE_DIR + name + ".ldr", CloudModels), not
## its first line ("0 Boat").
func _name_as_saved(path: String, placed: int) -> void:
	if path.begins_with(ModelStore.SAVE_DIR) and path.ends_with(".ldr"):
		_store.named_as_saved(path, path.get_file().get_basename(), placed)


## The account's look ended: the saved model the address asked for opened,
## on the plain plate the start left for it, as a person's Open opens it; or,
## not among the account's models either, said as a link that leads nowhere.
func _open_saved_coming() -> void:
	if _saved_coming.is_empty():
		return
	var path: String = _saved_coming
	_saved_coming = ""
	if not FileAccess.file_exists(path):
		_link_led_nowhere(path, "there is no such file")
		return
	# Opened in place of the model saved last, which the look would open.
	_theirs_opened = true
	# On the plate the link left, as long as nothing was put on it since or
	# another open is under way; never over work begun meanwhile, which is
	# told where the model is.
	if _builder.history_depth() > 0 or _world.brick_count() > _store.scenery.size() or _bar.is_opening():
		_bar.say(tr("“%s” is here now: File › Open") % path.get_file().get_basename())
		return
	var placed: int = await _bar.open_with_progress(path)
	if placed < 0:
		return
	_name_as_saved(path, placed)
	_bar.opened.emit(placed)


## The saved model the address asked for cannot come: nobody is signed in
## here, or the account keeps no models here, or [param late], it did not
## come in SAVED_COMING_S. Said as a link that leads nowhere.
func _saved_coming_unbrought(late: bool) -> void:
	if _saved_coming.is_empty() or _account == null:
		return
	if not late and (not _account.known() or (_account.signed_in() and _cloud != null and _cloud.keeps)):
		return
	var path: String = _saved_coming
	_saved_coming = ""
	_link_led_nowhere(path, "there is no such file")
## The document [method _open_theirs] opened it in, its file and the steps to
## undo there as it landed; [] for none.
var _brought: Array = []


## The model [method _open_theirs] brought is the one shown, as it came: the
## app's choice, not the person's, so Welcome back's Continue on another model
## opens in its place, not in a tab beside it (uxaudit12 #1: the phone's
## Continue left the orrery the app chose beside the model chosen).
func _brought_untouched() -> bool:
	if _brought.is_empty() or _docs.active().doc != _brought[0] or _store == null \
			or _store.known_path() != str(_brought[1]):
		return false
	# Nothing done since, by its steps (not ModelStore.has_unsaved_work: in a
	# person's browser personstart's Continue on another model still opened
	# beside the newest just brought).
	return _builder.history_depth() == int(_brought[2]) and _builder._redo.is_empty()
## While [method _open_theirs] says its model is open: the first screen's
## Continue is about it, so it stays up (_studio_start_now).
var _bringing_theirs: bool = false


# -- the studio's first screen (studiostart) ------------------------------------------

## Whether the studio opens on its first screen (StudioStart) now: for a
## person in front of the window, signed in or not (the studio is anybody's:
## a stranger's first visit is Welcome and the guided first build, signed
## out, trystudio), who opened the studio itself and not for something (a
## link to copy or view, a file, New tab, a design's flags, the library),
## and has not turned it off. A check about something else asks for the
## quiet start by name (quiet_check, an argument like any other here) and
## starts on the example car; ?start, which once asked a driven browser for
## this one, is a person's plain start.
func _start_wanted() -> bool:
	if _account == null or not _viewing.is_empty() or _store.read_only:
		return false
	if start_for_probe:
		return true
	if not _gate_wanted() or not _copying.is_empty() or not _from_library.is_empty():
		return false
	if TabSession.opened_new() or not TabSession.given_file().is_empty():
		return false
	if str(ShellPrefs.value("studio_start")) == "off":
		return false
	for argument: String in _user_arguments():
		if not (argument.begins_with("--lang") or argument.begins_with("--tests") or argument == "--start"):
			return false
	return true


## Whether the web start waits for the late code (WebPacks.CODE) as it waits
## for the data pack. Not on a person's plain start (/app, ?start, a language
## or a campaign's tag), which shows the Welcome and runs none of it before a
## door is chosen: a stranger's first visit on a slow line waited 2.3 s more
## for it (speed1, 2026-12-11). An address that opens something (a model, a
## set, a file, Build together, the assistant...), a new tab or a file
## given, and a check's quiet start (quiet_check: the example car) wait as
## they always have. Later brings it at once if one of its classes is asked
## for sooner (WebPacks.code_for).
func _start_needs_code() -> bool:
	for argument: String in _user_arguments():
		if not (argument.begins_with("--lang") or argument.begins_with("--tests") or argument.begins_with("--utm_")
				or argument == "--start"):
			return true
	return TabSession.opened_new() or not TabSession.given_file().is_empty()


## The baseplate left bare for the first screen, and still so: nothing put
## on it or opened since.
func _still_bare() -> bool:
	return _start_bare and _builder.history_depth() == 0 \
		and _world.brick_count() <= _store.scenery.size() and _store.title == ModelStore.UNTITLED


## The first screen, once a tab, when it is due: the studio up, nobody's
## sign-in screen over it, and an account with a model (here, or the
## account's once it has said). An account with none gets the example car,
## as a first visit does, and the first visit's welcome over it at every
## size ([method _welcome]). A phone's first visit had the car and nothing
## else: no offer, and New three taps away in More, File (appwalk's
## first-timer, 2026-11-24).
func _maybe_start() -> void:
	# /app?tour: Build your first model begun as the studio opens, once it
	# is up and nobody's sign-in screen is over it: the docs' first-model
	# page links it, and fit_check --guide checks the frame with it running.
	if _has_argument("--tour") and not _tour_begun and _first_open_done and _built and not _gated() \
			and _shell != null and _shell.first_build != null:
		_tour_begun = true
		_shell.first_build.call_deferred("begin")
	if _start_decided or not _first_open_done or not _built or _gated() or not _start_wanted():
		return
	if _builder.history_depth() > 0:
		_start_decided = true
		return
	var saved: Array[ModelStore.Entry] = _store.list_saved()
	if saved.is_empty() and _cloud != null and _cloud.newest.is_empty():
		# Who is here not known yet (a stranger's first start, the deployment
		# still asked), or the account not looked at yet: asked again when
		# it is. Signed out there is no account to look at.
		if not _account.known() and not start_for_probe:
			return
		if _account.signed_in() and _cloud.state.is_empty() and _cloud.keeps and not start_for_probe:
			return
		_start_decided = true
		# A first visit: the welcome at every size (firstbuild4) over a bare
		# baseplate, never the example car, the rule studiostart holds a new
		# device to (the lead, 12-07: the car stood behind a first visit's
		# welcome). The car the start opened behind the sign-in screen,
		# before anybody was signed in (_ready), comes off untouched: it is
		# nobody's.
		if car_untouched():
			clear_model()
			_start_bare = true
			_camera.frame(_built_bounds())
		# Signed in is somebody seen before, if not on this device: Welcome
		# back, by name, with the account's kept and shared models, New and
		# Open. The first visit's card only for nobody signed in: the pool
		# account on a new computer was told to build its first house, and
		# Ctrl+O under that card did nothing (uxaudit7 #8).
		if _account.signed_in():
			_welcome_back(saved, false)
			return
		if _still_bare():
			call_deferred("_welcome")
		return
	_start_decided = true
	_welcome_back(saved, saved.is_empty())


## Welcome back (StudioStart) over the studio: [param saved] in Continue, and
## the account's list while its models come ([param bringing]).
func _welcome_back(saved: Array[ModelStore.Entry], bringing: bool) -> void:
	_studio_start_now().set("left_as", _work_left())
	_studio_start.call("open", saved, bringing)
	if saved.is_empty() and _cloud != null:
		_studio_start.call("set_listed", _cloud.account_list)


## The saved models open in this window's tabs with work their files have not
## got (Welcome back's Continue shows them so: StudioStart.left_as): by the
## file's path, the parts the tab holds as its autosave keeps them, and that
## autosave. A tab brought back and not shown yet, as tabs.json said it.
func _work_left() -> Dictionary:
	var out: Dictionary = {}
	for view: DocView in _docs.views:
		var path: String = ""
		var work: String = ""
		var changed: bool = false
		if not view.pending.is_empty():
			var file: String = str(_as_dict(view.pending.get("said")).get("file", ""))
			path = ModelStore.SAVE_DIR + file if not file.is_empty() else ""
			work = str(view.pending.get("journal", ""))
			changed = view.dirty
		else:
			var store: ModelStore = view.doc.store
			if store == null or not is_instance_valid(store):
				continue
			path = store.known_path()
			work = store.own_autosave()
			changed = store.has_unsaved_work()
		if not changed or not path.begins_with(ModelStore.SAVE_DIR) or not FileAccess.file_exists(work):
			continue
		var kept: ModelStore.Kept = ModelStore.read_kept(work)
		out[path] = {"bricks": ModelStore.count_in(LdrModel.text_of(kept.model)), "work": work}
	return out


## A first visit's welcome (FirstWelcome): one dialog, a sheet on a phone,
## the same family as Welcome back, with three doors, building first: Build
## your first model (FirstBuild, left out once done or skipped), Start from
## a blank plate, Open a file. Simple or Full is chosen at its foot and kept.
## Over the bare baseplate, which stays when it is closed. It was Build your first model's
## line over the model's top on a desktop and a welcome card on a phone
## (firstbuild2), and before that a car with nothing said.
func _welcome() -> void:
	if not _still_bare() or _gated() or not _viewing.is_empty():
		return
	if _welcome_shown != null and is_instance_valid(_welcome_shown):
		return
	var guide: FirstBuild = _shell.first_build if _shell != null else null
	_welcome_shown = Later.make(&"FirstWelcome")
	_welcome_shown.call("open", self, {
		"opened": _bar.opened,
		"guide": (func() -> void: guide.begin()) if guide != null and guide.offerable() else Callable(),
		"blank": func() -> void: _bar.ask_for_new(),
		"open": func() -> void: _bar._on_open(),
		"controls": use_controls,
		"controls_now": controls_layer,
	})
	var dialog: Variant = _welcome_shown.get("dialog")
	if dialog is BwDialog:
		(dialog as BwDialog).answered.connect(_welcome_answered, CONNECT_ONE_SHOT)


## The welcome answered. Put away by its × or Escape, or Start from a blank
## plate: a first part in hand over the bare plate (FirstPart; funnel, 12-10:
## the plate it left had nothing to say what a click does). A model opened
## behind it, Open a file and Build your first model have their own way on.
func _welcome_answered(result: BwDialog.Result) -> void:
	var chosen: String = str(_welcome_shown.get("chosen")) if _welcome_shown != null else ""
	_first_part_asked_ms = Time.get_ticks_msec()
	if chosen == "blank":
		# Its new plate comes first: offered once the bar has begun it.
		_bar.started_new.connect(func() -> void: call_deferred("_offer_first_part"), CONNECT_ONE_SHOT)
	elif chosen.is_empty() and result == BwDialog.Result.DISMISSED:
		call_deferred("_offer_first_part")


## A Brick 2×4 in hand and one card over the plate, while the plate is still
## bare and the welcome was answered a moment ago (a File › New much later
## is somebody who knows the way). Full only: Simple has its own tray.
func _offer_first_part() -> void:
	if _first_part_asked_ms < 0 or Time.get_ticks_msec() - _first_part_asked_ms > 20000:
		return
	_first_part_asked_ms = -1
	if controls_layer() != &"full" or not _viewing.is_empty() or _store.read_only or _shell == null:
		return
	if _shell.first_build != null and _shell.first_build.is_running():
		return
	if _builder.history_depth() > 0 or _world.brick_count() > _store.scenery.size():
		return
	if _first_part == null:
		_first_part = Later.make(&"FirstPart") as Node
		_first_part.set("shell", _shell)
		add_child(_first_part)
	_first_part.call("offer")


## StudioStart, made the first time: over the model, under the sign-in screen.
func _studio_start_now() -> Control:
	if _studio_start != null:
		return _studio_start
	_studio_start = Later.make(&"StudioStart")
	_studio_start.set("shared", _shared)
	_studio_start.set("store", _store)
	_studio_start.set("account", _account)
	_studio_start.set("pictures", _model_library)
	_studio_start.set("library", _library)
	_studio_start.set("open_saved", func(path: String) -> void:
		# Open in a tab already, or being opened there (the newest, which
		# the app brings under this screen: _open_theirs): that tab.
		if _show_open(path):
			return
		# Listed by the account and not here yet (StudioStart.set_listed):
		# opened once the account's look has brought it.
		if not FileAccess.file_exists(path) and _cloud != null:
			_bar.say("Bringing “%s” from your account…" % path.get_file().get_basename())
			await _cloud.looked
			if not FileAccess.file_exists(path):
				_bar.say("“%s” could not be brought from your account: try again in a moment"
					% path.get_file().get_basename())
				return
		# Over work not saved, asked first as File › Open asks; in place of
		# the model the app brought as it came, once its open has landed.
		await _bar.until_landed()
		if _show_open(path):
			return
		if not await _bar.ask_to_replace("“%s”" % path.get_file().get_basename(), null,
				not _brought_untouched()):
			return
		var placed: int = await _bar.open_with_progress(path)
		if placed >= 0:
			_bar.opened.emit(placed)
			_bar.offer_moved(true, path))
	_studio_start.set("copy", _start_copy)
	_studio_start.set("came_wanted", _open_came)
	_studio_start.set("came_listed", _ask_pins_ahead)
	_studio_start.set("begin_new", func() -> void: _bar.ask_for_new())
	# The first house saved here and not in the village (uxaudit14 #2): opened,
	# then put in by the end card's own path (FirstBuild.put_in_village_later).
	_studio_start.set("village_wanted", func(path: String) -> void:
		await (_studio_start.get("open_saved") as Callable).call(path)
		if _shell.first_build != null and _store.is_own_file(path):
			_shell.first_build.put_in_village_later())
	# Open beside New, and the account's own links opened as theirs.
	_studio_start.set("open_file", func() -> void: _bar._on_open())
	_studio_start.set("open_own", _start_copy.bind(true))
	# Over the HUD's panels; the sign-in screen is over it, on a layer of its
	# own (_over_dialogs).
	$HUD.add_child(_studio_start)
	# Welcome back by their name, as Account's face says who it is.
	if _account_panel != null:
		_studio_start.call("show_person", _account_panel.person)
		_account_panel.person_told.connect(func(person: Variant) -> void:
			if _studio_start != null and is_instance_valid(_studio_start):
				_studio_start.call("show_person", person))
	# On a phone or a tablet, its words in points and its targets a
	# fingertip, as every panel over the model (TouchSizing).
	if _touch != null:
		_studio_start.set("text_k", Phone.per_point(get_viewport()) * Phone.LEAST_TEXT / TouchSizing.DESKTOP_LEAST)
		_touch.size_panel(_studio_start)
	_bar.started_new.connect(func() -> void: _studio_start.call("close", "edited"))
	_bar.cleared.connect(func() -> void: _studio_start.call("close", "edited"))
	# Another model opened, by File, Open, a file picked or dropped, or a
	# session's open_model: it is what the person came to, so the screen
	# goes, as the notices over the model go (FirstActs, ReloadOffer). Left
	# up, it covered the model opened behind it, and a phone's welcome
	# still said the example car was there (m338reds). Not for the model
	# the app brings back itself (_open_theirs): Continue is about that one.
	_bar.opened.connect(func(_bricks: int) -> void:
		if not _bringing_theirs:
			_studio_start.call("close", "edited"))
	return _studio_start


func _start_state() -> Dictionary:
	if _studio_start == null:
		return {"made": false, "bare": _still_bare(), "decided": _start_decided, "car": car_untouched()}
	var state: Dictionary = _studio_start.call("page_state")
	state["made"] = true
	state["bare"] = _still_bare()
	state["decided"] = _start_decided
	var filled: int = int(state["filled_ms"])
	state["after_open_ms"] = filled - _first_open_ms if filled >= 0 and _first_open_ms >= 0 else -1
	state["lit"] = _part_pins.lit if _part_pins != null else 0
	# A pinned row pressed: how long until its part was lit, as the app
	# counts it (the page hears of it only at its next telling).
	state["pin_ms"] = _came_lit_ms
	state["pin_phases"] = _came_phases
	# The example car on the baseplate, untouched; and how many models are
	# saved here, by their files' names alone (a device the account's
	# models are being brought to).
	state["car"] = car_untouched()
	var here: int = 0
	if DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR):
		for file_name: String in DirAccess.get_files_at(ModelStore.SAVE_DIR):
			here += 1 if file_name.ends_with(".ldr") else 0
	state["here"] = here
	return state


## A gallery model or this week's template, [param id], opened as a copy of
## the person's own in this tab, as Open in Brickworks makes one (_maybe_copy):
## their work on the baseplate kept first.
func _start_copy(id: String, own: bool = false) -> void:
	if not SharedModels.is_id(id) or not _viewing.is_empty():
		return
	_copying = id
	_copy_own = own
	_copy_from_start = true
	_copy_of = ""
	_copy_started = false
	_maybe_copy()


## The account's own link opened from Welcome back's Shared by you
## (StudioStart.open_own): theirs at its link, which Publish updates
## (_maybe_copy), never a copy credited to itself.
var _copy_own: bool = false


## What came back on a model of theirs, chosen on the first screen: a
## comment opens the model (theirs, as saved here) and one on a part lights
## that part (_light_comment); a photo of a build or a remix is on the
## model's page, in a new tab.
func _open_came(item: Dictionary) -> void:
	# The person's open, of the model open as they pressed (open_with_progress).
	var by: Builder.Intent = Builder.carry()
	_came_pressed_ms = Time.get_ticks_msec()
	_came_lit_ms = -1
	_came_phases = {}
	var link: String = str(item.get("link", ""))
	var address: String = link if link.begins_with("http") else Deployment.api_base() + link
	var id: String = str(item.get("model", ""))
	if str(item.get("kind", "")) != "comment" or not SharedModels.is_id(id):
		Outside.open_link(address)
		return
	var pinned: bool = bool(item.get("pinned", false))
	# Its pins as the first screen asked for them (_ask_pins_ahead).
	var ahead: PinsAsk = _pins_ahead.get(id)
	_pins_ahead.erase(id)
	if _store.share_id != id:
		var path: String = Later.script(&"StudioStart").saved_with(id, _store.list_saved())
		if path.is_empty():
			Outside.open_link(address)
			return
		# Not asked yet: asked now, answered while the model is laid.
		if pinned and ahead == null and _shared != null and _account != null and _account.signed_in() \
				and _viewing.is_empty():
			ahead = _ask_pins(id)
		var placed: int = -1
		# Open in a tab already: that tab, never a second (_show_open).
		var there: DocView = _view_holding(path)
		if there != null:
			await _bar.until_landed()
			show_tab(there)
		elif await _bar.ask_to_replace("“%s”" % path.get_file().get_basename(), by):
			var opened: Variant = await Builder.on_wait(by, _bar.open_with_progress.bind(path))
			placed = opened if opened is int else -1
		if placed < 0 and there == null:
			return
		_came_phases["opened"] = Time.get_ticks_msec() - _came_pressed_ms
		if there == null:
			_bar.opened.emit(placed)
	var who: String = str(item.get("who", "")) if item.get("who") is String else ""
	var lit: bool = pinned and await _light_comment(int(item.get("comment", 0)), ahead)
	# When they were answered, 0 when before the press.
	if ahead != null and ahead.at_ms >= 0:
		_came_phases["pins"] = maxi(0, ahead.at_ms - _came_pressed_ms)
	if lit:
		_came_lit_ms = Time.get_ticks_msec() - _came_pressed_ms
		_came_phases["lit"] = _came_lit_ms
		_bar.say("%s's comment is on this part: “%s”" % [who if not who.is_empty() else "A builder",
			str(item.get("said", ""))])
		return
	_bar.say("%s commented: “%s” — reply on its page" % [who if not who.is_empty() else "A builder",
		str(item.get("said", ""))])


## The part comment [param comment] is pinned to, selected and framed
## (PartPins.show_pin): from the pins asked for already, those asked
## [param ahead] of the open (placed unless the open's own ask was answered
## first, which is newer), or asked for now. False when it is on no part of
## the model as it stands.
func _light_comment(comment: int, ahead: PinsAsk = null) -> bool:
	var one: Dictionary = _pin_of(comment)
	if one.is_empty() and ahead != null and ahead.id == _store.share_id:
		var answer: Dictionary = await ahead.result()
		var body: Variant = answer.get("body")
		one = _pin_of(comment)
		if one.is_empty() and ahead.id == _store.share_id and int(answer.get("code", 0)) == 200 \
				and body is Dictionary:
			_part_pins_now().set_answer(body)
			one = _pin_of(comment)
	if one.is_empty():
		await _look_for_pins()
		one = _pin_of(comment)
	return not one.is_empty() and _part_pins != null and _part_pins.show_pin(one)


func _pin_of(comment: int) -> Dictionary:
	if _part_pins == null or comment <= 0:
		return {}
	for one: Dictionary in _part_pins.pinned():
		if int(one.get("id", 0)) == comment:
			return one
	return {}


## The comments on parts of the model open asked again (_look_for_pins)
## while the studio is in front of somebody: a pin written meanwhile shows
## on its part, with the notice, within [constant PINS_EVERY] and the answer.
## Not while the tab is hidden, nor with no link or nobody signed in.
func _pins_again() -> void:
	if _store.share_id.is_empty() or _account == null or not _account.signed_in() or not _viewing.is_empty():
		return
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("document.hidden === true", true)):
		return
	_look_for_pins(true)


## The end of a drag that carried a part: down where the pointer is, if it
## fits there; refused, back where it came from (or the copy gone) and why
## said, as every place is (Builder.refuse).
func _drop_dragged(at: Vector2) -> void:
	_dragging_part = false
	if not _builder.is_carrying():
		return
	_aim_at(at)
	_builder.place()
	_refresh_preview(at)


## A second finger down: the gesture is the view's (a pinch, a slide, a
## twist), and nothing the first finger began on the model is done. Its
## press on a part ends, so the part is neither carried nor selected; a part
## it had already begun to carry, in the moment before the second came
## down, goes back where it was with the selection as it was, as Esc puts
## it back; and its lifting is no click, which on the ground lets go of the
## selection and with a part in hand puts it down. A twist begun with a
## finger on a small screen's model carried the part off and selected it.
func _second_finger() -> void:
	if _phone_hold != null:
		_phone_hold.stop()
	_pending_left = false
	_left_spent = true
	_press_brick = 0
	if not _grabbing and not _dragging_part:
		return
	if _grabbing:
		_grabbing = false
		_grab_drag.cancel()
	if _dragging_part:
		_dragging_part = false
		_verbs.put_away()
	if _press_selection is Dictionary:
		_builder.selection.clear()
		_builder.selection.merge(_press_selection)
		_builder.selection_changed.emit(_builder.selection.size())


## A part grabbed in the view and moved about its joint (GrabDrag): with
## the Select tool, a drag on a part that hangs on a hinge, a clip, a
## turntable, a pin, an axle, a ball or a round stud. False for a part held
## rigidly, which is carried as before; Ctrl's copy and a locked part too.
func _grab_on_joint(brick_id: int) -> bool:
	if _grab_drag == null or _press_copies or _builder.is_locked(brick_id):
		return false
	# A selection the person made moves as one about what joins it to the
	# rest. Not the one the last grab made (below): the sub-assembly it
	# selected was never chosen to move whole, and a press on another of its
	# parts takes hold of that part, as the first press did. After a worm's
	# crank was turned, a press on its gear carried the whole winch off its
	# studs (42042-1, 1067 LDU) or swung all 718 parts of 8063-1's tractor on
	# its hitch, where a worm holds a gear pressed alone (reds15).
	var selected: Dictionary = _builder.selection if _builder.selection.has(brick_id) \
		and _builder.selection != _grab_chose else {}
	# Held still on it a moment before dragging: by its chain of joints.
	var chained: bool = _press_hold.held_ms() >= CHAIN_HOLD_MS
	if not _grab_drag.press(brick_id, _press_at, selected, chained):
		return false
	_builder.hide_preview()
	# Taken hold of, it is the part being worked on: selected, as a carried
	# part is (EditVerbs.drag_start), and still so once let go. Only now, so
	# what the grab moves is what the press chose. Left unselected, a phone's
	# Turn, Colour and Delete stayed greyed after a drag on the car's
	# headlight, which turns on its one stud where a brick on two is carried
	# (appwalk; phonedrag's "a dragged part ends unselected"). A second finger
	# puts the selection back as it was (_second_finger). Not while Motions
	# records: the drag is a pose it keeps as keys, not a part being worked
	# on, and a door swung on 1484-1 put 152 parts in the selection
	# mid-recording (phonepanels; m338reds).
	var recording: bool = _pose_made != null and bool(_pose_made.call("is_recording"))
	if _grab_drag.is_grabbing() and not recording and not _builder.selection.has(brick_id):
		_builder.select_brick(brick_id, false)
		_grab_chose = _builder.selection.duplicate()
	return true


## The pointer moved with a part taken hold of on its joint: the part
## follows it, or, a one-stud part dragged off itself, is pulled off its stud
## and carried from here, as a part held by two studs is (GrabDrag.pulls_off):
## a 1 x 1 tile dragged three studs only turned where it stood (uxaudit14 #2).
func _grab_moved(moved: InputEventMouseMotion) -> void:
	var pulled: int = _grab_drag.pulls_off(moved.position)
	if pulled == 0:
		_grab_drag.motion(moved.position)
		return
	_grabbing = false
	_dragging_part = _verbs.drag_start(pulled, false, moved.shift_pressed,
		[_camera.ray_origin(_press_at), _camera.ray_normal(_press_at)])
	if _dragging_part:
		_refresh_preview(moved.position)


func _make_grab_drag() -> void:
	_grab_drag = GrabDrag.new()
	_grab_drag.world = _world
	_grab_drag.builder = _builder
	_grab_drag.library = _library
	_grab_drag.camera = _camera
	_grab_drag.scenery = _store.scenery
	_grab_drag.say = _bar.say
	_grab_drag.edited = _on_model_edited
	_grab_drag.assemblies = _shell.assemblies
	add_child(_grab_drag)
	# J on what hangs on a joint only a drag reads (a door in its frame).
	if _verbs != null:
		_verbs.swing_by_joint = _grab_drag.swing_for_key
		_verbs.mode_changed.connect(func(_mode: String) -> void: _outline_swings())
	_grab_drag.joints_read.connect(_outline_swings)
	_grab_drag.joints_read.connect(_read_simulate_ahead)
	if _simulate_made != null:
		_simulate.grabbing = _grab_drag


## Simulate made ready ahead for a model with a gear train, once the drag's
## joints are read for it (simopen): its script compiled on a worker and the
## mechanism read on one (SimulatePanel.read_ahead), so its first open finds
## both done. At the press they held the frame Simulate opened on: the
## orrery's compile 0.6 s and its reading 0.4 s on the desktop, and a
## browser's several times that. Not in a shared model's viewer, which has
## no Simulate, nor without threads.
func _read_simulate_ahead() -> void:
	if _simulate_warming or _grab_drag == null or _grab_drag.read_mechanism() == null \
			or OS.has_feature("nothreads") or not _viewing.is_empty() \
			or (_simulate_made != null and _simulate_made.visible):
		return
	_simulate_warming = true
	var script: GDScript = await Later.script_in_background(&"SimulatePanel", null)
	_simulate_warming = false
	if script != null and (_simulate_made == null or not _simulate_made.visible):
		script.call("read_ahead", _world, _library, _store.scenery)


var _simulate_warming: bool = false


## The joints the Hinge tool swings on and J turns: what hangs on them is
## outlined while it is the tool (Playable's: a minifigure's arms, a hose, a
## wheel on its axle are not what a hinge tool is for).
const SWINGS: Array[String] = ["hinge", "click", "turntable", "pin"]
## What swings, outlined while the Hinge tool is on: made at its first use.
var _swing_outline: SelectionOutline = null
var _swing_lit: Dictionary = {}


## With the Hinge tool, every part that swings on a hinge, a clip, a turntable
## or a pin outlined, by the joints a drag reads (GrabDrag's Bodies, the card's
## Moves): the tool marked nothing, and on a model whose card says its doors
## move the builder clicked part after part to be told no (uxaudit14 #1).
## Gone with the tool.
func _outline_swings() -> void:
	var want: Dictionary = {}
	if _verbs != null and _verbs.mode == "hinge" and _grab_drag != null and _viewing.is_empty():
		var bodies: Bodies = _grab_drag.read_bodies()
		if bodies == null and _world.brick_count() < GrabDrag.WAITED_BELOW:
			_grab_drag.read_now()
			bodies = _grab_drag.read_bodies()
		elif bodies == null:
			# Outlined when the reading comes (joints_read).
			_grab_drag.read_soon()
		if bodies != null:
			want = _swinging_parts(bodies)
	if _verbs != null:
		_verbs.swingable = want.size() if _verbs.mode == "hinge" else -1
	if want == _swing_lit:
		return
	_swing_lit = want
	if _swing_outline == null:
		if want.is_empty():
			return
		_swing_outline = SelectionOutline.new()
		_swing_outline.world = _world
		_swing_outline.library = _library
		_swing_outline.colour = SelectionOutline.HOVER
		_swing_outline.width = SelectionOutline.HOVER_WIDTH
		add_child(_swing_outline)
	_swing_outline.show_selection(want)


## The parts of each body that hangs on one of [constant SWINGS], none of a
## minifigure's: brick id -> true.
func _swinging_parts(bodies: Bodies) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in bodies.parent_link:
		var body: int = int(key)
		var link: Bodies.Link = bodies.parent_link[key]
		if bodies.flexible.has(body) or not link.turns or not SWINGS.has(link.kind):
			continue
		var ids: PackedInt64Array = bodies.members.get(body, PackedInt64Array())
		var figure: bool = false
		for id: int in ids:
			var brick: BrickWorld.Brick = _world.get_brick(id)
			var info: PartLibrary.PartInfo = _library.parts.get(brick.part_id) if brick != null else null
			if info != null and info.name.contains("Minifig"):
				figure = true
				break
		if figure:
			continue
		for id: int in ids:
			if not _store.scenery.has(id):
				out[id] = true
	return out


## What the Hinge tool outlines now: for a probe.
func swing_outlined() -> Dictionary:
	return _swing_lit


func _unhandled_input(event: InputEvent) -> void:
	# A shared model's viewer only looks: none of what follows — placing,
	# picking up, a finger held down to take a part off — is reachable.
	if not _viewing.is_empty():
		_view_input(event)
		return
	# Simple's fingers and pointer are its layer's and the camera's
	# (SimpleLayer): nothing here places, picks or holds by them.
	if _layer == &"simple" and bool(_simple.call("takes", event)):
		# Simple leaves the right button be: held still, the radial menu.
		var right := event as InputEventMouseButton
		if right != null and right.pressed and right.button_index == MOUSE_BUTTON_RIGHT \
				and right.device != InputEvent.DEVICE_ID_EMULATION:
			_radial_press(right.position, RADIAL_MOUSE, MOUSE_BUTTON_RIGHT)
		return
	# A model being laid is not edited until it is all down: the camera
	# turns it meanwhile, by its own input (CadCamera).
	if _store.laying:
		return
	# The ruler, while it is out, has the left button and the pointer.
	if (_measure != null and _measure.takes(event)) or (_flex != null and _flex.takes(event)) \
			or (_house != null and _house.takes(event)):
		_builder.hide_preview()
		_tool_has_the_finger()
		return
	# Touch handles only what a mouse has no gesture for: holding a
	# finger down to take a brick off, which is what a second button
	# would have been. Placing is left to the click that emulation
	# raises from the same tap, because emulation has to stay on — no
	# text field in the app can be focused without it.
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			if _over_panel_at(touch.position):
				return
			# The first finger only. A second is a pinch, which belongs
			# to the camera and must not remove anything.
			if _touch_index == -1:
				_touch_index = touch.index
				_touch_hold.start()
				# Held still, the radial menu's, before a phone's hold opens
				# the part's sheet (More on the ring opens it).
				var ringed: bool = _radial_press(touch.position, RADIAL_TOUCH, touch.index)
				if _phone_hold != null and not ringed:
					_phone_hold_at = touch.position
					_phone_hold.start()
			else:
				_second_finger()
			return

		if touch.index != _touch_index:
			return
		# Cleared wherever the finger comes up, including over a panel.
		#
		# The panel test used to come first and return, so a finger that
		# started on the model and ended on a panel left this set and
		# left its press time behind — and the next tap, measured
		# against a timestamp from minutes ago, read as a hold and took
		# a brick off instead of putting one on. (On a phone _input has
		# cleared it already, and run a hold the frames missed.)
		_touch_index = -1
		# On a phone a finger held still is the part's actions, as it
		# comes (_on_phone_hold): nothing is taken off as it lifts.
		if _phone_hold != null:
			_phone_hold.stop()
			return
		if _over_panel_at(touch.position):
			return
		# The camera saw the same finger and knows whether it travelled.
		# A gesture that moved has already asked for its click to be
		# swallowed, and is not a hold either.
		if not _camera.last_touch_was_a_tap():
			return
		if _touch_hold.held_ms() < HOLD_MS:
			return

		_builder.update_preview(
			_camera.ray_origin(touch.position),
			_camera.ray_normal(touch.position))
		_builder.remove_hovered()
		_builder.hide_preview()
		# The hold raises a click too, and it would put back what was
		# just taken off.
		_camera.swallow_next_click()
		return

	if event is InputEventMouseMotion:
		var moved: InputEventMouseMotion = event
		# A finger that moves is not held still.
		if _phone_hold != null and not _phone_hold.is_stopped() \
				and moved.position.distance_to(_phone_hold_at) > CadCamera.TAP_SLOP:
			_phone_hold.stop()
		# A left drag that began on a part, with the Select tool: past a
		# few pixels it picks the part up (Ctrl: a copy of it), and from
		# then on the part follows the pointer until the button comes up.
		if _press_brick != 0 and not _dragging_part \
				and (moved.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 \
				and moved.position.distance_to(_press_at) > DRAG_SLOP:
			# Move's drag carries the part off whatever joint it is on: the
			# tool is for putting it somewhere else (uxaudit14 #3).
			_grabbing = _verbs.mode != "move" and _grab_on_joint(_press_brick)
			if not _grabbing:
				_dragging_part = _verbs.drag_start(_press_brick, _press_copies,
					moved.shift_pressed, [_camera.ray_origin(_press_at),
					_camera.ray_normal(_press_at)])
			# A finger that has taken a part is not held still, however
			# little it has moved yet: the grab's moves go to it in _input
			# from here, and none comes back to stop the hold. A door swung
			# while Motions recorded opened its actions over the panel at
			# 480 ms, every part of the house selected (phonewalk, 13 taps
			# against the desktop's 4).
			if (_grabbing or _dragging_part) and _phone_hold != null:
				_phone_hold.stop()
			# Nor is it the ring's, armed on the same press: on a loaded tablet
			# its own watch of the finger missed the moves, and the empty view's
			# ring came up over a part being carried (devicewalk ipadside,
			# rel-m385), the next tap landing on it.
			if (_grabbing or _dragging_part) and radial_up():
				_radial.call("cancel", true)
			_press_brick = 0
		if _grabbing:
			_grab_moved(moved)
		if _grabbing:
			return
		if _dragging_part:
			# With what rests on it, or alone while Shift is held (carryrest).
			_verbs.drag_alone(moved.shift_pressed)
			_refresh_preview(moved.position)
			return
		# A left press that moves is a drag, never a placement: past a few
		# pixels it turns or slides the view (the camera follows the
		# pointer from here), or with Ctrl draws a box. Whatever is in hand
		# stays in hand, out of sight until the button comes up.
		if _pending_left and (moved.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 \
				and moved.position.distance_to(_press_at) > DRAG_SLOP:
			_pending_left = false
			match _pending_verb:
				"":
					_left_spent = true
				"box":
					_marquee.begin(_press_at)
					_box_began = true
					_box_view = _camera.view_at(_press_at)
				_:
					_start_left_nav(_pending_verb, _press_at)
		if not _left_nav.is_empty():
			_builder.hide_preview()
			return
		# Drawing a box, which is not aiming the ghost. Shift decides
		# whether what it catches is added to the selection or replaces it.
		if (moved.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and not _box_dropped \
				and _box_began:
			if _marquee.drag_to(moved.position):
				_builder.hide_preview()
				return
		if _over_panel_at(moved.position):
			_builder.hide_preview()
			return
		_refresh_preview(moved.position)
		return

	if not (event is InputEventMouseButton):
		return
	var button: InputEventMouseButton = _pointed(event as InputEventMouseButton)
	# Alt with any button but the left is the system's. (Alt with the left:
	# a click takes the part into hand, a drag turns the view — below.)
	if button.alt_pressed and button.button_index != MOUSE_BUTTON_LEFT:
		return
	# A press that lands on a panel belongs to the panel. A release does
	# not always: if a box is being drawn, that drag started out here
	# and owns its own ending, wherever the pointer has got to by then.
	#
	# Dropping it lost the selection without saying so. Drag a box
	# rightwards and let go over the parts bin — which is where the
	# pointer naturally ends up — and the release never arrived, so
	# nothing was ever selected. The rectangle sat there until the next
	# press cleared it. You drew a box round six bricks and got
	# nothing, with no way to tell that from having missed them.
	#
	# Asked of the event's own position, not of the pointer.
	#
	# This used to ask where the system says the mouse is now, which
	# during a drag is not where the button was let go — and on the web,
	# where the pointer can be locked or a frame behind, is not reliably
	# anywhere in particular. An event should be judged by where it says
	# it happened. The helper that asked the other way is gone rather
	# than merely unused, because it is an easy thing to reach for
	# again.
	var ending_a_box: bool = (button.button_index == MOUSE_BUTTON_LEFT
		and not button.pressed and _marquee.is_drawing())
	# A grab's release is its own wherever the pointer has got to, as a box's.
	var ending_a_grab: bool = _grabbing and button.button_index == MOUSE_BUTTON_LEFT \
		and not button.pressed
	if _over_panel_at(button.position) and not ending_a_box and not ending_a_grab:
		return

	# The right button acts on release, not on press.
	#
	# Right-drag turns the model — which it has to, since a trackpad has
	# no middle button and orbiting is not an advanced feature. Acting
	# on the press would take a brick off at the start of every turn.
	# The camera decides which it was by whether the pointer moved, and
	# says so through swallowing_click.
	if button.button_index == MOUSE_BUTTON_RIGHT:
		if button.pressed:
			# Held still, the radial menu's (_radial_press); its release is
			# then the ring's and never reaches here.
			_radial_press(button.position, RADIAL_MOUSE, MOUSE_BUTTON_RIGHT)
			return
		if _camera.turned_rather_than_clicked():
			return
		_right_click(button.position)
		return

	if button.button_index != MOUSE_BUTTON_LEFT:
		return

	# The second click of a double-click on a row of the parts list, which
	# chose with the first and went from under the pointer: the list's,
	# press and release, not the model's. It went into the sub-model under
	# the pointer, and Find on a set built of them selected nothing
	# (walk256, D10).
	if button.pressed:
		_eat_release = _found_last and button.double_click
		_found_last = false
		if _eat_release:
			return
	elif _eat_release:
		_eat_release = false
		return

	# A left drag lent to the view, let go: nothing is placed, picked or
	# selected by it, and whatever is in hand is still in hand. The Zoom
	# tool's click without a drag is a step in (Shift: out) at the pointer.
	if not _left_nav.is_empty() and not button.pressed:
		_left_nav = ""
		_camera.end_drag(MOUSE_BUTTON_LEFT)
		if _verbs != null and _verbs.mode == "zoom" \
				and button.position.distance_to(_press_at) <= DRAG_SLOP:
			_camera.zoom_by_drag(-40.0 if not button.shift_pressed else 40.0, button.position)
		_refresh_preview(button.position)
		return
	# A part grabbed on its joint, let go: kept where the drag left it.
	if _grabbing and not button.pressed:
		_grabbing = false
		_grab_drag.release()
		_refresh_preview(button.position)
		return
	# A part being dragged, let go of where the drag ends: put down there
	# if it fits, and back where it was if not.
	if _dragging_part and not button.pressed:
		_verbs.drag_alone(button.shift_pressed)
		_drop_dragged(button.position)
		return
	# A click on a part with the Select tool that never became a drag.
	if _press_brick != 0 and not button.pressed:
		_press_brick = 0
		if not _camera.swallowing_click():
			# Chosen by the person now, even where it is what a grab chose.
			_grab_chose = {}
			_verbs.click(button.position, button.shift_pressed or button.ctrl_pressed
				or button.meta_pressed)
		return

	# Every other left press is decided by whether the pointer moves before
	# it comes up. A drag moves the view (or with Ctrl draws a box) and
	# places nothing; a click places, selects, or does what the tool does.
	if button.pressed:
		# A section swinging on a free joint is caught where it is.
		if _grab_drag != null and _grab_drag.is_swinging():
			_grab_drag.catch()
		_box_dropped = false
		_box_began = false
		_left_spent = false
		_press_at = button.position
		var verb: String = _left_drag_verb(button)
		# A view tool, or Space held: the press is the view's at once.
		if not verb.is_empty() and verb != "box" and _verbs != null \
				and (_verbs.is_view_tool() or Input.is_key_pressed(KEY_SPACE)):
			_start_left_nav(verb, button.position)
			return
		# Ctrl-click on a Mac is a right click: a click lets go of what
		# is in hand, a drag turns the view, as the right button's do.
		if EditVerbs.mac_right_click(button):
			_pending_left = true
			_pending_verb = "turn"
			_pending_alt = false
			_pending_right = true
			return
		# With the Select tool a press on a part is the start of a click
		# that selects it or a drag that moves it. (Not while anything is
		# in hand — a carried group or a minifigure — whose click puts it
		# down.) With Move, a press on the selection off its arrows: a drag
		# carries it, as Studio's and Mecabricks' first gesture does; it
		# turned the view, and the same press at 1024 slid an arrow
		# (uxaudit14 #3). A part not selected yet is the first click's.
		if _verbs != null and (_verbs.mode == "select" or _verbs.mode == "move") \
				and not _verbs.shows_ghost() and not button.shift_pressed \
				and not button.double_click and not button.alt_pressed:
			var under: int = _verbs.brick_at(button.position)
			if under != 0 and (_verbs.mode == "select" or _builder.selection.has(under)):
				_press_brick = under
				_press_copies = button.ctrl_pressed or button.meta_pressed
				_press_selection = null if _builder.selection.has(under) \
					else _builder.selection.duplicate()
				_press_hold.start()
				return
		_pending_left = true
		_pending_verb = verb
		_pending_alt = button.alt_pressed
		_pending_right = false
		if button.shift_pressed and button.double_click:
			_aim_at(button.position)
			_builder.select_alike()
		# A double-click with the Select tool edits inside the sub-assembly
		# under the pointer; the click that ends it picks a part inside.
		elif button.double_click and _verbs != null and _verbs.mode == "select" \
				and _verbs.assemblies != null:
			var unit: Variant = _verbs.assemblies.unit_path_of(_verbs.brick_at(button.position))
			if unit != null and not str(unit).is_empty():
				_verbs.assemblies.enter(str(unit))
				_bar.say("Editing %s — Esc when done" % Assemblies.label(str(unit)))
		return

	# A drag is never a placement.
	#
	# This is the gesture everyone tries first, because it is how every
	# other 3D viewport turns the model — and here it once placed a brick
	# wherever the pointer happened to stop, and then drew a box. A drag
	# turns the view now (with Ctrl, draws a box); only a click acts.
	if _marquee.is_drawing():
		_finish_box(button.shift_pressed)
		return
	_marquee.finish()
	_box_began = false
	if _box_dropped:
		# The end of a box Escape already threw away, not a click.
		_box_dropped = false
		return
	if _left_spent:
		# A finger that moved: the camera turned the view with it.
		_left_spent = false
		return
	var was_pending: bool = _pending_left
	_pending_left = false
	if was_pending and _pending_right:
		_right_click(_press_at)
		return
	# Alt and a click takes the part under the pointer into hand, in its
	# colour: Studio's eyedropper.
	if was_pending and _pending_alt:
		if _verbs != null and _verbs.pick_at(button.position):
			_refresh_preview(button.position)
		return

	# A tool other than Build: the click is the tool's (EditVerbs.click).
	if _verbs != null and not _verbs.shows_ghost():
		if _playback != null and _playback.is_playing():
			_playback.stop()
			return
		if not _camera.swallowing_click():
			_verbs.click(button.position, button.shift_pressed)
		return

	if button.shift_pressed:
		_aim_at(button.position)
		_builder.toggle_hovered()
		return

	# Placing goes on the release, not the press.
	#
	# A finger raises an emulated press the instant it lands, so placing
	# on the press dropped a brick before the finger had moved — and
	# then the drag turned the model, leaving the brick wherever the
	# finger first touched. Waiting for the release gives the camera
	# time to see the drag and ask for the click to be thrown away.

	if _playback != null and _playback.is_playing():
		# Reaching for the model ends the animation, and this click is
		# what ended it rather than a placement.
		_playback.stop()
		return
	# A finger that turned the model raises a click on release just as a
	# tap does; without this a drag leaves a brick wherever it ended.
	if _camera.swallowing_click():
		return

	# Aimed before it is placed.
	#
	# A mouse moves before it clicks, so the ghost is already where the
	# pointer is and placing first was harmless. A finger does not: it
	# arrives, and the only position anything knows is wherever the
	# pointer was last left. So every tap placed its brick where the
	# previous tap had been.
	_aim_at(button.position)
	_builder.place()
	_refresh_preview()


## Where a brick lands on the screen, as a rectangle.
##
## Its eight corners projected and bounded, which is close enough for
## deciding whether a box covers it and far cheaper than anything
## exact. A corner behind the camera projects to nonsense, so a brick
## with any corner behind it is left out rather than guessed at.
func _brick_on_screen(brick: BrickWorld.Brick, view: int = CadCamera.MAIN) -> Variant:
	if _store != null and _store.scenery.has(brick.id):
		return null
	# Nor what is hidden: a box drawn over a hidden roof takes what is
	# under it.
	if brick.hidden:
		return null
	var part: Lbm.PartMesh = _library.mesh_for(brick.part_id)
	if part == null:
		return null
	var box: AABB = part.bounds
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for n: int in 8:
		var corner: Vector3 = brick.transform * (box.position + Vector3(
			box.size.x if n & 1 else 0.0,
			box.size.y if n & 2 else 0.0,
			box.size.z if n & 4 else 0.0))
		if _camera.behind(corner, view):
			return null
		var at: Vector2 = _camera.screen_of(corner, view)
		lo = Vector2(minf(lo.x, at.x), minf(lo.y, at.y))
		hi = Vector2(maxf(hi.x, at.x), maxf(hi.y, at.y))
	return Rect2(lo, hi - lo)


## Point the ghost at a place on the screen, whatever the pointer is
## doing. A finger raises no motion to do it for us.
func _aim_at(point: Vector2) -> void:
	_builder.update_preview(
		_camera.ray_origin(point),
		_camera.ray_normal(point))


## Centre a panel, no larger than it wants and no larger than the room
## there is.
##
## The margin is what keeps the way out reachable: a dialog that runs to
## the edges has its close button under the notch, the rounded corner,
## or nothing at all.
func _inset(panel: Control, wants_wide: float, wants_tall: float) -> void:
	if panel == null:
		return
	const MARGIN := 24.0
	# Over the frame: while it shows, Tab and F6 go into it (FocusGuard).
	panel.add_to_group(FocusGuard.OVER)
	# Sized and placed for a finger in the phone's layout and a tablet's.
	if _touch != null:
		_touch.place_panel(panel, Vector2(wants_wide, wants_tall))
		return
	var room: Vector2 = get_viewport().get_visible_rect().size
	var wide: float = minf(wants_wide, room.x - MARGIN * 2.0)
	var tall: float = minf(wants_tall, room.y - MARGIN * 2.0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -wide * 0.5
	panel.offset_right = wide * 0.5
	panel.offset_top = -tall * 0.5
	panel.offset_bottom = tall * 0.5


## One of the round buttons a finger can reach.
func _on_touch_tool(what: String) -> void:
	match what:
		"rotate":
			_builder.rotate_held(1)
			_refresh_preview()
			_bar.say("Turned a quarter")
		"tip":
			_builder.tip_held(1)
			_refresh_preview()
			_bar.say("On its %s" % _builder.held_face)
		"undo":
			# The press, carried past the panel's own undo (Builder.carry): in
			# another model opened meanwhile it undoes nothing, not even that open.
			var by: Builder.Intent = Builder.carry()
			# My collection open: its last Built press, as Ctrl+Z takes it.
			var taken: String = await _verbs.panel_undo.call()
			if not taken.is_empty():
				_bar.say(taken)
			else:
				await Builder.on_wait(by, _touch_undo)
		"redo":
			if _builder.redo():
				_refresh_preview()
				_on_model_edited()
			elif not await _bar.reopen(true):
				_bar.say("Nothing to redo")


## The room the phone's bars take along the top and the foot, kept clear by
## the model's column and the drawers' rails: set again each time the bars
## are laid out in other points to the unit (PhoneShell.laid_out). Set once,
## as it was, a browser's scale set after the layout left the room the
## desktop's 43 points tall under a foot row of 72: the timeline's Booklet
## row lay under the row of tools, and a tap on Lay out the page… was the
## row's (phonepanels, smalls2).
func _phone_bars_room() -> void:
	_bar.custom_minimum_size.y = _phone.top_height()
	_hint_area.custom_minimum_size.y = _phone.foot_height()
	# A phone on its side has its tools in a rail down the right edge: the
	# model, the drawers and the panels keep clear of it as of the row.
	_rail_room.custom_minimum_size.x = _phone.rail_width()
	var rail: float = Phone.px(get_viewport(), Phone.TARGET)
	_bin_dock.set_phone_rail(rail, float(_phone.foot_height()))
	_chat_dock.set_phone_rail(rail, float(_phone.foot_height()))


## The desktop's bars put away for the phone's own (PhoneShell): the menus,
## the toolbar, the key strip and the status line, whose room the phone's
## bars take, and the view cube, whose turns are two fingers there. The
## menus' commands are all in More; the status line shows only while the
## app is busy, as the viewer's does.
func _dress_for_phone() -> void:
	for child: Node in _bar.get_children():
		if child is Control:
			(child as Control).visible = false
	# The phone's own top bar is the header (PhoneShell): the bar keeps no
	# height of its own here (ModelBar._fit_header).
	_bar.custom_minimum_size = Vector2.ZERO
	_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.said.connect(Callable(_phone, &"say"))
	# Every line drawn in a mouse's words said for a finger: the panels'
	# own status lines too, Simulate's "Click an axle or a crank" (smalls2).
	Phone.speak_to_a_finger()
	_shell.status.only_the_work()
	_hint.visible = false
	# Its room kept whatever the key strip's setting: it is the room of the
	# row along the foot here (_phone_bars_room).
	_hint_area.visible = true
	# The busy line over the room the foot's row of tools keeps, not under
	# the row: there its Cancel was where the row took the finger
	# (dialogs_1024, uifix).
	_shell.status.reparent(_hint_area.get_parent(), false)
	_hint_area.get_parent().move_child(_shell.status, _hint_area.get_index())
	_gizmo.visible = false
	# Its face its own copy of its role's, made again as light and dark turn
	# its theme (_dress_tool_column).
	_tool_column.theme_changed.connect(_dress_tool_column)
	_place_tool_column()
	get_viewport().size_changed.connect(_place_tool_column)
	# And as a drawer, the parts or the column itself comes and goes beside
	# the model on a tablet: the room the column would leave the model. On the
	# model's room's own resize, which _model_rect reads: on its column's, a
	# sort before the room's, Colour the hidden parts was placed against the
	# room as it stood before the column came (960 across), stayed beside
	# it, and left the model 322 of a 1024 tablet's 960 (partmaker).
	_over_model.resized.connect(_place_tool_column, CONNECT_DEFERRED)
	_phone_bars_room()
	_phone.laid_out.connect(_phone_bars_room)
	# The timeline's buttons a fingertip each way, as a panel over the model
	# is: they were the desktop's, Lay out the page… 51 x 13 points
	# (phonewalk). On a phone held upright its rows of choices slide
	# sideways (StepsBar._line).
	_touch.size_panel(_steps)
	_camera.phone = true
	_camera.touch_over = _over_panel_at
	# The model tree and the properties, in the drawer down the left, sized
	# for a finger as a dialog is; on a tablet the drawer takes the parts
	# panel's place while it is open (PhoneShell.dock_toggled), and so does
	# the tools' column.
	_touch.size_panel(_stack)
	# Its bars a handle a fingertip tall, in a strip of their own.
	_stack.bar_room = Phone.px(get_viewport(), Phone.TARGET)
	# And the assistant in its drawer down the right, once it is made
	# (_make_chat sizes it then).
	if _chat_made != null:
		_touch.size_panel(_chat_made)
	_chat_dock.toggled.connect(func(_open: bool) -> void:
		_show_notices()
		_fit_drawers())
	_bin_dock.toggled.connect(Callable(_phone, &"dock_toggled"))
	_tool_column.visibility_changed.connect(Callable(_phone, &"dock_toggled"))
	_bin_dock.toggled.connect(func(_open: bool) -> void:
		_show_notices()
		_fit_drawers())
	get_viewport().size_changed.connect(_fit_drawers)
	# And the panels that place themselves, placed as Main's are, and those
	# over the model's own room (Motions, Colour the hidden parts, Stress),
	# Simulate's column and the line saying what the app is busy with.
	_shell.place_dialogs()
	_size_for_a_finger.call_deferred()
	# A finger that came down on a part with the Select tool moves it, as
	# the desktop's left drag does: the view does not turn with it.
	_camera.finger_taken = func() -> bool:
		# A wall drawn by a finger is the Wall tool's, not a turn of the view.
		return _press_brick != 0 or _grabbing or _dragging_part \
			or (_house != null and _house.has_finger())
	_phone_hold = Timer.new()
	_phone_hold.one_shot = true
	_phone_hold.wait_time = HOLD_MS / 1000.0
	_phone_hold.timeout.connect(_on_phone_hold)
	add_child(_phone_hold)
	_hear_touch_times()


## How long the finger [param index] (an InputEventScreenTouch's index) was
## down by the page's own clock, from when the page heard it come down to its
## touchend's time, ms, once it has lifted; -1 outside a browser, for a finger
## not yet lifted, cancelled or never heard (_hear_touch_times). A hold timed
## by frames reads nothing when its press and its lift reach the app in one
## frame: at a load of 100 a browser drew a frame a second, and holds of a
## second brought the part's actions 1 time in 3 (appwalk3 F6). Read as the
## lift is handled (_input, SimpleLayer._release): the page heard the touch
## end before the app's frame did. Each finger its own: one value for the
## page was the last finger lifted's, and a second finger's hold read as the
## first's (w4rev F5). Godot's web index is the touch's identifier, as an
## int32. [member touch_times], when set, answers in place of the page.
func touch_held_ms(index: int) -> int:
	if touch_times.is_valid():
		return int(touch_times.call(index))
	if not _touch_times_heard:
		return -1
	var held: Variant = JavaScriptBridge.eval("window.brickworksTouchHeldMs(%d)" % index, true)
	return int(held) if held != null else -1


## What [method touch_held_ms] answers for a finger's index, in place of the
## page's times: a probe's stand-in for a browser under load.
var touch_times: Callable = Callable()
var _touch_times_heard: bool = false


## How long ago the finger [param index] came down, by the touch's own time,
## ms; -1 for the latest finger of any; -1 back outside a browser or for a
## finger not heard (_hear_touch_times). A press can reach the app a long
## frame after the finger came down, so what was drawn when it came down is
## what the person aimed at (SimpleLayer.routed_press). [member touch_down],
## when set, answers in place of the page.
func touch_down_ago_ms(index: int) -> int:
	if touch_down.is_valid():
		return int(touch_down.call(index))
	if not _touch_times_heard:
		return -1
	var ago: Variant = JavaScriptBridge.eval("window.brickworksTouchDownAgoMs(%d)" % index, true)
	return int(ago) if ago != null else -1


## What [method touch_down_ago_ms] answers, in place of the page's times: a
## probe's stand-in for a finger that came down a long frame ago.
var touch_down: Callable = Callable()


## The page told to keep each touch's down and up times (touch_held_ms), in
## its capture phase, before the canvas's own listeners: once, in a browser.
func _hear_touch_times() -> void:
	if _touch_times_heard or not OS.has_feature("web"):
		return
	_touch_times_heard = true
	JavaScriptBridge.eval("""(function () {
	var down = {};
	// Each lifted finger's time down, by its identifier as the app's index
	// (an int32, as Godot passes it), until that identifier comes down again
	// or ten seconds pass: Android reuses 0, 1, 2; iOS counts on.
	var held = {};
	var options = { capture: true, passive: true };
	window.brickworksTouchHeldMs = function (index) {
		var one = held[index | 0];
		return one ? one.ms : -1;
	};
	// When each finger came down by its own time (the event's), and the
	// latest of them as -1: what the person saw as they pressed is what
	// was drawn by then (touch_down_ago_ms).
	var came = {};
	var cameLast = -1;
	window.brickworksTouchDownAgoMs = function (index) {
		var at = index < 0 ? cameLast : came[index | 0];
		return at === undefined || at < 0 ? -1 : Math.max(0, Math.round(performance.now() - at));
	};
	window.addEventListener("touchstart", function (e) {
		var now = performance.now();
		// A browser whose event time is not the page's clock: when heard.
		var at = e.timeStamp > 0 && e.timeStamp <= now ? e.timeStamp : now;
		for (var key in came) if (now - came[key] > 10000) delete came[key];
		for (var i = 0; i < e.changedTouches.length; i++) came[e.changedTouches[i].identifier | 0] = at;
		cameLast = at;
	}, options);
	// Down from when the page could first hear it, not the finger's own time:
	// a page busy with a frame hears a quick tap's start late and its end at
	// once, and a test's tap waits on the page between the two, so timed from
	// the finger a tap under load read as a hold. Never longer than the
	// finger was down; a hold the page was busy through reads short, as before.
	window.addEventListener("touchstart", function (e) {
		var now = performance.now();
		for (var i = 0; i < e.changedTouches.length; i++) {
			var id = e.changedTouches[i].identifier | 0;
			down[id] = now;
			delete held[id];
		}
	}, options);
	window.addEventListener("touchend", function (e) {
		var now = performance.now();
		for (var key in held) if (now - held[key].at > 10000) delete held[key];
		for (var i = 0; i < e.changedTouches.length; i++) {
			var id = e.changedTouches[i].identifier | 0;
			if (id in down) {
				held[id] = { ms: Math.max(0, Math.round(e.timeStamp - down[id])), at: now };
				delete down[id];
			}
		}
	}, options);
	window.addEventListener("touchcancel", function (e) {
		for (var i = 0; i < e.changedTouches.length; i++) {
			var id = e.changedTouches[i].identifier | 0;
			delete down[id];
			delete held[id];
		}
	}, options);
})();""", true)


## A phone's open drawers' panels fitted to the drawer, as each opens and as
## the window's room changes under it: Settings, Interface size makes the
## window's units fewer, and the assistant's, opened at 85%, ran its key
## field and Connect 140 points off a phone at 150% (app_a11y, uifix). By
## the drawer's width: a panel's own is never less than what it holds.
func _fit_drawers() -> void:
	var gutters: float = 2.0 * Phone.px(get_viewport(), TouchSizing.GUTTER)
	for dock: SideDock in [_bin_dock, _chat_dock]:
		if dock.is_open():
			_touch.fit_panel.call_deferred(dock.content, dock.open_width() - gutters)


## The panels in the tools' column, a sheet under the model on a screen
## held upright (Motions, Colour the hidden parts, Stress, Simulate, the
## hose tool's), and the line saying what the app is busy with, sized for
## a finger: made after the phone's layout is.
func _size_for_a_finger() -> void:
	# And the sign-in screen, which comes back over everything on Sign out:
	# its address field was 199 by 20 points on a phone (fig257).
	# The Wall and Roof tools' too: left out, their sheet held the desk's
	# looks, height and words, a third of a phone's size, the − and + a
	# fingertip wide (uxaudit9 #1).
	for panel: Control in [_pose_made, _hidden_colours_made, _simulate_made, _shell.stress.panel,
			_shell.status, _gate, _house.panel if _house != null else null]:
		if panel != null:
			_touch.size_panel(panel)
	# Its sheet only as tall as it is, again as its words or tool change it.
	if _house != null:
		_house.panel.minimum_size_changed.connect(_size_tool_sheet, CONNECT_DEFERRED)
		_house.panel.visibility_changed.connect(_size_tool_sheet, CONNECT_DEFERRED)
	# The tools' panels kept to the column's room as they fill: Simulate's
	# row of Play, its speed, Worst balance and Go to the stop ran the
	# layout 24 points past a 390-point phone's edge, and its Close with it.
	for panel: Node in _tool_panels.get_children():
		(panel as Control).minimum_size_changed.connect(_fit_tool_panel.bind(panel))
		(panel as Control).visibility_changed.connect(_fit_tool_panel.bind(panel))
	# A panel made later is sized as it is seated (_seat_tool_panel).
	_fingered = true
	# And again as the room round them changes: the notices over the model
	# or a rail wider, the model's least width with them.
	(_bin_dock.get_parent() as Control).minimum_size_changed.connect(func() -> void:
		for panel: Node in _tool_panels.get_children():
			_fit_tool_panel(panel as Control))
	# What the app is busy with is one line, its end cut short where the
	# screen is: "Drawing the steps…" ran 500 points past a tablet's edge.
	# At a word, never inside one.
	for found: Node in _shell.status.find_children("*", "Label", true, false):
		(found as Label).clip_text = true
		(found as Label).text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS


## The tools' column on a touch screen: beside the model where the screen
## is wider than it is tall, as on the desktop; where it is taller, a sheet
## under the model, as a phone's maps and editors keep their panels. Beside
## it on a phone or a tablet held upright, a panel sized for a finger and
## the model's least width ran the layout past the screen's right edge:
## Simulate's took the model off a 390-point phone, and Colour the hidden
## parts' its own buttons off a 768-point tablet. Placed again as the
## screen turns.
##
## And under the model on a tablet on its side while, beside it, the column
## would leave the model less than its least (MODEL_LEAST): with Stress
## beside it and a drawer or the parts out, a 1024 x 768 tablet's model had
## 233 px between them (APP_UX6 timelinefit). Back beside it when the
## drawer goes. Nothing the person opened is put away for the room.
func _place_tool_column() -> void:
	var began: int = Time.get_ticks_usec()
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var under: bool = screen.y > screen.x or Phone.wide() and _tool_crowds_model()
	if under != _tool_sheet:
		_move_tool_column(under)
	_dress_tool_column()
	_size_tool_sheet()
	FrameLaps.add(&"main.tool_column", began)


## The tools' column's face: its role's (the Sheet's under the model,
## FrameLeft's beside it), with no room at its foot under the model and,
## beside it, the room the foot's row of tools takes, so it ends above the
## row as the drawers do (SideDock.set_phone_rail): behind it, the panel's
## last lines were. A copy of its own: the room was written into the role's
## face, which its theme shares (the studio's left panel, every Sheet), and
## each write told every control drawn in that theme that it had changed,
## four times in a turn's frame, whether the room moved or not (reds11).
## Made again only when its role, its theme (light or dark) or its room is
## another: it follows the column's theme_changed (_dress_for_phone).
func _dress_tool_column() -> void:
	var theme: Theme = _tool_column.theme if _tool_column.theme != null else ThemeDB.get_default_theme()
	var role := theme.get_stylebox(&"panel", &"Sheet" if _tool_sheet else &"FrameLeft") as StyleBoxFlat
	if role == null:
		return
	var foot: float = 0.0 if _tool_sheet else float(_phone.foot_height())
	var own: StyleBoxFlat = null
	if _tool_column.has_theme_stylebox_override(&"panel"):
		own = _tool_column.get_theme_stylebox(&"panel") as StyleBoxFlat
	if own != null and own.get_meta(&"tool_face_of", null) == role and is_equal_approx(own.content_margin_bottom, foot):
		return
	own = role.duplicate() as StyleBoxFlat
	own.content_margin_bottom = foot
	own.set_meta(&"tool_face_of", role)
	_tool_column.add_theme_stylebox_override(&"panel", own)


## The tools' column moved [param under] the model or beside it.
func _move_tool_column(under: bool) -> void:
	# Moved once this frame already: where that move leaves the model is
	# seen next frame. Asked again by the room's own resize in the same run
	# of deferred calls, Colour the hidden parts on a 1024 tablet went under
	# the model and back beside it for ever, and the frame never ended
	# (rel-m405's dialogs_1024: the page heard nothing for 300 s after Sign
	# out, then the wasm trapped).
	var frame: int = Engine.get_process_frames()
	if frame == _tool_moved_frame:
		if not get_tree().process_frame.is_connected(_place_tool_column):
			get_tree().process_frame.connect(_place_tool_column, CONNECT_ONE_SHOT)
		return
	_tool_moved_frame = frame
	_tool_sheet = under
	var middle: Control = _over_model.get_parent() as Control
	var beside: Control = _bin_dock.get_parent() as Control
	_tool_column.reparent(middle if under else beside, false)
	if under:
		middle.move_child(_tool_column, _over_model.get_index() + 1)
	else:
		beside.move_child(_tool_column, _bin_dock.get_index() + 1)
	_tool_column.custom_minimum_size = Vector2(0.0 if under else SIMULATE_WIDTH, 0.0)
	_tool_column.size_flags_stretch_ratio = PHONE_SHEET if under else 1.0
	# Under the model it is the app's one sheet, as Parts, More and Comments
	# are (uxfixK, uxaudit6 item 1): the Sheet face, its round top corners
	# and edge, and the grip at its top middle. It was a flat panel.
	_tool_column.theme_type_variation = &"Sheet" if under else &"FrameLeft"
	_tool_grip().visible = under
	_finger_closes()


## Each tool panel's × a fingertip square on a touch screen, as a sheet's own
## close is (PhoneShell.Sheet.done): it was its 12-point picture alone.
func _finger_closes() -> void:
	if not _fingered or _tool_panels == null:
		return
	var tip: float = Phone.px(get_viewport(), Phone.TARGET)
	for panel: Node in _tool_panels.get_children():
		var close: Button = _tool_close_of(panel as Control) if panel is Control else null
		if close != null:
			close.custom_minimum_size = Vector2(tip, tip)


## The grip at the top middle of the tools' sheet (_place_tool_column).
func _tool_grip() -> Control:
	var grip: Control = _tool_panels.get_node_or_null(^"SheetGrip") as Control
	if grip == null:
		var holder := CenterContainer.new()
		holder.name = "SheetGrip"
		holder.custom_minimum_size.y = 12.0
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var line := Panel.new()
		line.custom_minimum_size = Vector2(36, 4)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.theme_type_variation = &"SheetHandle"
		holder.add_child(line)
		_tool_panels.add_child(holder)
		_tool_panels.move_child(holder, 0)
		grip = holder
	return grip


## The tools' sheet under the model no shorter than its panel's least
## (PosePanel.least_tall: Motions with its list three rows tall), the
## model giving up the difference, down to SHEET_MOST of the room the two
## share. Its share alone (PHONE_SHEET) is of what is left under the
## notices over the model: on a 664-point iPhone the moved parts' strip
## and the assistant's bar took 120 points of it, and Motions' list had
## under a row between its header and its foot (smalls7, docs/PHONE.md
## fault 6). Where the share is enough, on every larger phone, it is the
## share, as before.
##
## Only as tall as what it holds where every panel shown in it asks that
## (SHEET_FITS): the Wall and Roof tools' few choices and line of words.
func _size_tool_sheet() -> void:
	if _tool_column == null:
		return
	var least: float = 0.0
	var fits: bool = false
	if _tool_sheet and _tool_column.visible:
		var grip: Control = _tool_panels.get_node_or_null(^"SheetGrip") as Control
		var others: bool = false
		for panel: Node in _tool_panels.get_children():
			if not (panel is Control and (panel as Control).visible) or panel == grip:
				continue
			if panel.has_method(&"least_tall"):
				least = maxf(least, float(panel.call(&"least_tall")))
			if panel.has_meta(SHEET_FITS):
				fits = true
			else:
				others = true
		fits = fits and not others
		var room: float = (_tool_column.size.y + _over_model.size.y) * SHEET_MOST
		if fits:
			# What it holds and its face's margins, measured as laid out, not
			# from its own size: the same either way the column stands.
			var frame: StyleBox = _tool_column.get_theme_stylebox(&"panel")
			least = _tool_panels.get_combined_minimum_size().y \
				+ (frame.get_minimum_size().y if frame != null else 0.0)
		least = minf(least, room)
	var flags: int = Control.SIZE_FILL if fits else Control.SIZE_EXPAND_FILL
	if _tool_column.size_flags_vertical != flags:
		_tool_column.size_flags_vertical = flags
	if not is_equal_approx(_tool_column.custom_minimum_size.y, least):
		_tool_column.custom_minimum_size.y = least


## Whether the tools' column, shown beside the model, leaves it less than
## its least room: as it stands beside it, or, from under it, as it would,
## the column as wide as it would stand there now ([method _tool_column_beside]).
## Reckoned from under at Simulate's 360, Colour the hidden parts, sized for a
## finger and about 640 wide beside the model on a 1024 tablet, crowded it,
## went under, fitted, went back, and so on: the frame never ended and the
## live site's tab crashed (rel-m401, partmaker; rel-m405, signoutfix).
## Reckoned at the width it last stood beside, it was the width of whatever
## panel stood there last, not of the one open now, and before any had, 360.
## From under the count is never kinder than beside, so once beside on it, it
## stays.
func _tool_crowds_model() -> bool:
	if _tool_column == null or not _tool_column.visible:
		return false
	var room: float = _model_rect().size.x
	if _tool_sheet:
		room -= _tool_column_beside()
	return room < MODEL_LEAST


## The room the tools' column takes from the model beside it, as its panels
## stand now: their least, its frame's margins and a scroll bar whether one
## shows or not, never under SIMULATE_WIDTH, and the row's gap before it.
## Never less than it takes there: under the model its panels are fitted to
## the window's width (_fit_tool_panel), never narrower than beside.
func _tool_column_beside() -> float:
	var least: float = _tool_panels.get_combined_minimum_size().x \
		+ _tool_column.get_v_scroll_bar().get_combined_minimum_size().x
	var frame: StyleBox = _tool_column.get_theme_stylebox(&"panel")
	if frame != null:
		least += frame.get_minimum_size().x
	var row: Container = _bin_dock.get_parent() as Container
	return maxf(SIMULATE_WIDTH, least) + float(row.get_theme_constant(&"separation"))


## One of the tools' panels on a touch screen, wider than the column's
## room: its words wrapped and its rows let flow, as a dialog's are. Under
## the model the room is the screen's width; beside it, what the rest of
## the row leaves, the model's share (MODEL_SHARE) and the rails: Colour
## the hidden parts, sized for a finger, ran a 1024-point tablet's layout
## 532 points past its right edge.
func _fit_tool_panel(panel: Control) -> void:
	if not panel.is_visible_in_tree() or panel.has_meta(&"tool_fitting"):
		return
	var room: float = get_viewport().get_visible_rect().size.x
	if not _tool_sheet:
		var row: Control = _tool_column.get_parent() as Control
		room -= row.get_combined_minimum_size().x - _tool_column.get_combined_minimum_size().x
	room -= _tool_column.get_v_scroll_bar().get_combined_minimum_size().x
	var over: float = panel.get_combined_minimum_size().x - room
	if over <= 0.5:
		return
	# Its words and rows held inside its own edges, and narrower again by
	# as much as a fit before still left it too wide.
	var across: float = room - 2.0 * Phone.per_point(get_viewport()) * TouchSizing.GUTTER
	if panel.has_meta(&"tool_fitted"):
		across = minf(across, float(panel.get_meta(&"tool_fitted")) - over)
	across = maxf(across, room * 0.5)
	panel.set_meta(&"tool_fitted", across)
	panel.set_meta(&"tool_fitting", true)
	(func() -> void:
		panel.remove_meta(&"tool_fitting")
		_touch.fit_panel(panel, across)).call_deferred()


## A press a tool took (the ruler, Flex, Wall and Roof) is that tool's, the
## finger with it: held still it is not a phone's hold, the part's actions
## (_on_phone_hold), nor a touch screen's hold that takes a part off. The
## tool keeps the moves that stop those, so a Wall drag on a phone had the
## Select tool put back in hand 480 ms in, and laid nothing.
func _tool_has_the_finger() -> void:
	if _touch_index == -1:
		return
	_touch_index = -1
	if _phone_hold != null:
		_phone_hold.stop()


## A finger held still on the model, on a phone: what a right click does
## there — what is in hand let go, and on a part its actions (_right_click),
## a sheet rather than a menu. The click its lifting raises is not a click.
func _on_phone_hold() -> void:
	if _touch_index == -1 or _camera.fingers() > 1 or _store.laying or _grabbing \
			or _dragging_part:
		return
	# Simple has no timed hold: the sheet it opens is the phone's, put away.
	if _layer == &"simple":
		return
	_press_brick = 0
	if _builder.is_carrying():
		_verbs.put_away()
	_builder.drop_figure()
	if _verbs.mode != "select":
		_verbs.set_mode("select")
	_right_click(_phone_hold_at)
	_camera.swallow_next_click()


## What a part's actions are headed with: its name, or how many are in the
## selection they act on.
func _context_title(brick_id: int) -> String:
	if _builder.selection.size() > 1:
		return "%d parts selected" % _builder.selection.size()
	var brick: BrickWorld.Brick = _world.get_brick(brick_id)
	var info: PartLibrary.PartInfo = _library.parts.get(brick.part_id) if brick != null else null
	return PartWords.shown(info.name, info.id) if info != null else "This part"


## Every target a finger has on screen and every line of text, in points:
## what the phone layout promises (Phone.TARGET, Phone.LEAST_TEXT), read by
## tools/web/phone_flow.mjs. A control scrolled out of its list is left out.
##
## And what is open over the model (dialogs255): Godot's dialogs, which are
## windows of their own drawn in this one, their title bars and close
## buttons, a menu's items and a tree's rows, each said with the dialog it
## is in. With the on-screen keyboard up, a dialog's part under it is off
## the screen (TouchSizing.keyboard).
func _phone_audit(to_window: Transform2D, per_css: float) -> Dictionary:
	var targets: Array = []
	var texts: Array = []
	var screen: Rect2 = get_viewport().get_visible_rect()
	var above: Rect2 = _touch.room() if _touch != null else screen
	# Only the dialog being typed in waits above the keyboard; one behind it
	# is judged against the screen.
	var typed_in: Node = _touch.typing_dialog() if _touch != null else null
	var dialogs: Array = []
	# Where each window is, its body without its frame, for a check that
	# reads its colour off the page.
	var frames: Array = []
	var box_of := func(rect: Rect2) -> Array:
		var on_page: Rect2 = to_window * rect
		return [roundi(on_page.position.x / per_css), roundi(on_page.position.y / per_css),
			roundi(on_page.size.x / per_css), roundi(on_page.size.y / per_css)]
	var points_of := func(size: float) -> float:
		return snappedf(size * to_window.get_scale().y / per_css, 0.1)
	# [node, what it can be seen within (its scrolls and its window), where
	# its window is, the dialog it is in]
	var anywhere := Rect2(-1e6, -1e6, 2e6, 2e6)
	var walk: Array = [[get_tree().root, anywhere, Vector2.ZERO, "", null]]
	while not walk.is_empty():
		var next: Array = walk.pop_back()
		var node: Node = next[0]
		var clip: Rect2 = next[1]
		var shift: Vector2 = next[2]
		var dialog: String = next[3]
		var holder: Node = next[4]
		var window := node as Window
		if window != null and window != get_window():
			if not window.visible or Tooltips.is_tooltip(window):
				continue
			dialog = window.title if not window.title.is_empty() else "%s %s" % [window.get_class(), window.name]
			dialogs.append(dialog)
			holder = window
			shift = Vector2(window.position)
			frames.append({"name": dialog, "box": box_of.call(Rect2(shift, Vector2(window.size)))})
			clip = clip.intersection(Rect2(shift, Vector2(window.size)))
			_audit_window(window, box_of, points_of, dialog,
				above if typed_in == null or typed_in == window else screen, targets, texts)
		elif node is BwDialog and dialog.is_empty():
			# The app's own questions (a BwSheet on a phone) are a layer
			# over the window, not a Window: named by their titles here.
			var asked := node as BwDialog
			if not asked.visible:
				continue
			dialog = asked.title
			dialogs.append(dialog)
			holder = node
			var face := asked.get_node(^"%Panel") as Control
			frames.append({"name": dialog, "box": box_of.call(drawn_rect(face))})
		elif node is CanvasItem and not (node as CanvasItem).visible:
			continue
		elif (node.is_in_group(TouchSizing.GROUP) or node.is_in_group(TouchSizing.SIZED)) \
				and dialog.is_empty():
			dialog = "%s %s" % [_name_of(node as Control), node.name]
			dialogs.append(dialog)
			holder = node
		var control := node as Control
		if control != null:
			var rect: Rect2 = drawn_rect(control)
			rect.position += shift
			if control.clip_contents or control is ScrollContainer:
				clip = clip.intersection(rect)
			var shown: Rect2 = rect.intersection(clip)
			var laid: bool = rect.size.x > 0.5 and rect.size.y > 0.5
			var seen: bool = shown.intersects(screen) and laid
			var box: Array = box_of.call(rect)
			var named: String = "%s %s" % [_name_of(control), str(control.name)]
			# Off the screen: not inside it, and in nothing that scrolls, as the
			# phone's layout is judged, wholly off it too (a phone on its side
			# had the parts sheet's foot all under the screen, and nothing said
			# so); in a dialog, what of it its scrolls show is not all inside
			# the screen, and while the keyboard is up the dialog typed in is
			# judged above it.
			var off: bool = laid and clip == anywhere and not screen.grow(1.0).encloses(rect)
			if not dialog.is_empty():
				var bounds: Rect2 = above if typed_in == null or typed_in == holder else screen
				off = seen and not bounds.grow(1.0).encloses(shown)
			if (seen or off) and TouchSizing.takes(control):
				var target: Dictionary = {"name": named, "box": box, "off": off, "in": dialog}
				# What of it its scrolls show, where they cut it: a list's last row
				# half under its own edge is not under what lies past that edge
				# (devicewalk2 read More like this's cut row as under Simple's
				# colours, seven times on an iPhone SE).
				if seen and not clip.encloses(rect):
					target["seen"] = box_of.call(shown)
				if control is BaseButton and (control as BaseButton).toggle_mode:
					target["on"] = (control as BaseButton).button_pressed
				if control is Button:
					target["text"] = BwToolButton.words_of(control as Button).substr(0, 40)
				# A question's ×, the app's own (BwDialog), or a panel's
				# (BwDialog.close_control, "Close" to a screen reader): its way
				# out, as a window's title-bar close is. Only a question's was
				# told, so Colour the hidden parts had "no way out a finger can
				# press" with its × in plain sight (dlgold). In a question, only
				# its own: an editor it is covered with (BwDialog.cover) has an
				# × that puts that editor away, not the question.
				if control.accessibility_name == "Close" and holder != null \
						and (control.name == &"Close" or not holder is BwDialog):
					target["close"] = true
				targets.append(target)
			if seen and control is Tree:
				_audit_tree(control as Tree, shift, clip, box_of, named, dialog, targets)
			var words: String = ""
			if control is Label:
				words = (control as Label).text
			elif control is Button:
				words = BwToolButton.words_of(control as Button)
			elif control is LineEdit:
				var field: LineEdit = control
				words = field.text if not field.text.is_empty() else field.placeholder_text
			if (seen or off) and not words.strip_edges().is_empty():
				# Drawn through its layer's scale (a question on a phone's
				# browser, BwTheme.surface_scale), as its box is, and through
				# what holds it scaled (the parts browser in a phone's Parts
				# sheet, PhoneShell.BrowserHolder).
				var drawn: float = floating_transform(control).get_scale().y \
					* control.get_global_transform().get_scale().y
				texts.append({"name": named, "text": words.substr(0, 40),
					"px": points_of.call(control.get_theme_font_size("font_size") * drawn),
					"box": box, "off": off, "in": dialog})
		# A dialog's own buttons are its internal children.
		for child: Node in node.get_children(true):
			walk.append([child, clip, shift, dialog, holder])
	# And the model's room between a tablet's panels, where a finger turns it.
	var room: Rect2 = to_window * _phone.model_room(screen)
	# And the field being typed in, where it is: above the keyboard. A
	# sheet's or a panel's as well as a dialog's (devicewalk).
	var typing: Array = []
	var focus: Control = _touch.typed_field() if _touch != null else null
	if focus != null:
		var field: Rect2 = focus.get_global_rect()
		if focus.get_viewport() != get_viewport():
			field.position += Vector2((focus.get_viewport() as Window).position)
		typing = box_of.call(field)
	return {"targets": targets, "texts": texts, "phone": _phone.state(), "dialogs": dialogs,
		"frames": frames,
		"keyboard": _touch.keyboard if _touch != null else 0.0, "typing": typing,
		"room": [roundi(room.position.x / per_css), roundi(room.position.y / per_css),
			roundi(room.size.x / per_css), roundi(room.size.y / per_css)],
		"screen": [roundi((to_window * screen).size.x / per_css), roundi((to_window * screen).size.y / per_css)]}


## A window's own parts in the audit: its title and close button, or a
## menu's items, each a row of the menu as Godot lays them out.
func _audit_window(window: Window, box_of: Callable, points_of: Callable, dialog: String,
		above: Rect2, targets: Array, texts: Array) -> void:
	var at: Vector2 = Vector2(window.position)
	var menu := window as PopupMenu
	if menu != null:
		var font: Font = menu.get_theme_font("font")
		var size: int = menu.get_theme_font_size("font_size")
		var row: float = (font.get_height(size) if font != null else 0.0) \
			+ float(menu.get_theme_constant("v_separation"))
		var panel: StyleBox = menu.get_theme_stylebox("panel")
		var y: float = at.y + (panel.get_margin(SIDE_TOP) if panel != null else 0.0)
		for n: int in menu.item_count:
			if menu.is_item_separator(n):
				y += row if not menu.get_item_text(n).is_empty() else \
					float(menu.get_theme_constant("separator_outline_size")) + row * 0.5
				continue
			var rect := Rect2(at.x, y, float(window.size.x), row)
			y += row
			# Scrolled out of the menu: not on the screen to be missed.
			var shown: Rect2 = rect.intersection(Rect2(at, Vector2(window.size)))
			if shown.size.y < row * 0.5:
				continue
			var off: bool = not above.grow(1.0).encloses(shown)
			targets.append({"name": "%s item %d" % [dialog, n], "box": box_of.call(rect), "off": off, "in": dialog})
			texts.append({"name": "%s item %d" % [dialog, n], "text": menu.get_item_text(n).substr(0, 40),
				"px": points_of.call(size), "box": box_of.call(rect), "off": off, "in": dialog})
		return
	if window.borderless or window is Popup:
		return
	var title: float = float(window.get_theme_constant("title_height"))
	var bar := Rect2(at.x, at.y - title, float(window.size.x), title)
	if not window.title.is_empty():
		var size: int = window.get_theme_font_size("title_font_size")
		texts.append({"name": "%s title" % dialog, "text": window.title.substr(0, 40),
			"px": points_of.call(size if size > 0 else window.get_theme_default_font_size()),
			"box": box_of.call(bar), "off": not above.grow(1.0).encloses(bar), "in": dialog})
	var close: Texture2D = window.get_theme_icon("close")
	if close != null:
		var rect := Rect2(at + Vector2(window.size.x - window.get_theme_constant("close_h_offset"),
			-window.get_theme_constant("close_v_offset")), close.get_size())
		targets.append({"name": "%s close" % dialog, "box": box_of.call(rect),
			"off": not above.grow(1.0).encloses(rect), "in": dialog, "close": true})


## A tree's rows that show, each a target.
func _audit_tree(tree: Tree, shift: Vector2, clip: Rect2, box_of: Callable, named: String,
		dialog: String, targets: Array) -> void:
	var item: TreeItem = tree.get_root()
	if item != null and tree.hide_root:
		item = item.get_next_visible()
	var origin: Vector2 = tree.get_global_rect().position + shift
	var n: int = 0
	while item != null and n < 200:
		var area: Rect2 = tree.get_item_area_rect(item)
		area.position += origin
		if clip.intersects(area):
			targets.append({"name": "%s row %d" % [named, n], "box": box_of.call(area), "off": false,
				"in": dialog})
		item = item.get_next_visible()
		n += 1


## A box around everything selected, or around the parts [param ids], for
## framing it.
func _selection_bounds(ids: Variant = null) -> AABB:
	var box := AABB()
	var first: bool = true
	for brick_id: int in (_builder.selection if ids == null else ids):
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		if brick == null:
			continue
		var part: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if part == null:
			continue
		var here: AABB = (brick.transform * part.bounds).abs()
		box = here if first else box.merge(here)
		first = false
	return _built_bounds() if first else box


## Move the selection one stud in a direction named on the screen
## rather than in the world.
##
## Pressing left should move things left as they look, not along
## whichever world axis happens to be called x. The model can be turned
## to any angle, so "left" is worked out from where the camera is
## standing and snapped to the nearest axis of the lattice.
func _nudge(screen_way: Vector3) -> void:
	var basis: Basis = _camera.global_transform.basis
	var world_way: Vector3 = basis * screen_way
	world_way.y = 0.0
	if world_way.length_squared() < 0.0001:
		return
	# The nearest of the four ground directions.
	var axis: Vector3 = (Vector3(signf(world_way.x), 0.0, 0.0)
		if absf(world_way.x) >= absf(world_way.z)
		else Vector3(0.0, 0.0, signf(world_way.z)))
	_nudge_by(Vector3i(axis * _verbs.across_cells()))


func _nudge_by(cells: Vector3i) -> void:
	var moved: int = _builder.move_selection(cells)
	if moved > 0:
		_on_model_edited()
		# At a step, the sub-assembly whole: said, its later parts too.
		if _builder.riding_later > 0:
			_bar.say("Moved %s — %s" % [EditVerbs._parts(moved), _builder.riding_said()])
	else:
		# A place a section out keeps said, and what is in the way lit, as a
		# turn with no room lights it (EditVerbs.turn_by).
		var why: String = _builder.refused_words()
		_bar.say(why if not why.is_empty() else "No room that way")
		if not why.is_empty() and not _builder.refused_by.is_empty() and _verbs != null:
			_verbs.call("_flash", _builder.refused_by)


## True when the cursor is over a panel rather than the model.
##
## Without this, clicking a part in the bin also drops a brick behind it,
## and moving the mouse across the assistant leaves a ghost following the
## cursor over the text.
## Whether a point is over one of the panels rather than the model.
## The existing test asks where the mouse is, which on a touch screen is
## wherever it was last left — usually nowhere near the finger.
## Is this point over something other than the model?
##
## One list, used by both the touch path and the mouse path. They used
## to have a list each and the mouse one was shorter — it did not know
## about the parts list, so with that open the ghost still followed the
## cursor and a click beside the panel dropped a brick into the model
## behind it. Nor about the axis gizmo, whose square swallows clicks
## wherever it sits.
## Take whatever the box caught and put it away.
##
## One function because two callers need it to do the same thing: the
## release that ends the drag, and the watchdog for when that release
## goes somewhere this handler never sees.
func _finish_box(add: bool) -> void:
	_box_began = false
	if not _marquee.is_drawing():
		_marquee.finish()
		return
	var took: int = _builder.select_in(_marquee.box(),
		_brick_on_screen.bind(_box_view), _marquee.takes_touching(), add)
	_marquee.finish()
	_bar.say("Took %d" % took if took > 0 else "Nothing in there")


## Whether a point is over the interface, by the interface's own
## reckoning as well as by the list below.
##
## The control under the pointer is what the window itself found there:
## every panel, dialog, popup and button, including the ones added after
## the list was written. The list stays for the overlays that claim the
## whole window while they are up. The drag sheet (Cursors) is under the
## pointer during every drag and is not a panel.
func _over_interface(point: Vector2) -> bool:
	var over: Control = get_viewport().gui_get_hovered_control()
	if over != null and (_cursors == null or not _cursors.is_shield(over)):
		return true
	return _over_panel_at(point)


## Whether the interface keeps a wheel, a swipe or a pinch at a point
## (CadCamera.wheel_kept). Beside the model, as for a press: a panel's.
## Over the model's room, only what scrolls keeps it, or a dialog, a drawer
## or an overlay laid over the room: the view cube, the notices and
## Simple's round buttons and lines float there and let it through. The
## cube kept every wheel and pinch (any control under the pointer did), so
## a zoom with the pointer drifted onto it did nothing (zoomfix, 12-09).
func _wheel_kept(point: Vector2) -> bool:
	if not BwDialog.open_now().is_empty():
		return true
	if _over_model == null or not _model_rect().has_point(point):
		return _over_interface(point)
	# What the window found under the pointer, as _over_interface asks: a
	# trackpad sends sixty events a second, and _front_at walks every node,
	# the model's parts among them.
	var front: Control = get_viewport().gui_get_hovered_control()
	if front != null and not (_cursors != null and _cursors.is_shield(front)) and _scrolls(front):
		return true
	return _over_panel_at(point) and not _floats_at(point)


## Whether a point is on something that floats over the model's room and
## does not scroll ([method _wheel_kept]).
func _floats_at(point: Vector2) -> bool:
	if _layer == &"simple":
		var more: Control = _simple.get("_more") as Control
		if more != null and more.is_visible_in_tree() and bool(more.call("covers", point)):
			return false
		return _simple.covers(point)
	var floating: Array[Control] = [_gizmo, _notices]
	# The sub-assembly's banner and See inside's bar, over the room's top.
	if _shell != null:
		floating.append(_shell.banner)
		if _shell.see_inside != null:
			floating.append(_shell.see_inside.bar)
	for float_over: Control in floating:
		if float_over != null and float_over.is_visible_in_tree() \
				and float_over.get_global_rect().has_point(point):
			return true
	return false


## Whether a wheel at [param control] scrolls it or something it is in: a
## list, a text, a slider, or a scrolled box with more than it shows.
static func _scrolls(control: Control) -> bool:
	var at: Node = control
	while at is Control:
		if at is ItemList or at is Tree or at is TextEdit or at is GraphEdit \
				or at is ScrollBar or at is Slider or at is SpinBox:
			return true
		if at is ScrollContainer:
			var box: ScrollContainer = at
			if box.get_v_scroll_bar().visible or box.get_h_scroll_bar().visible:
				return true
		if at is RichTextLabel and (at as RichTextLabel).scroll_active \
				and (at as RichTextLabel).get_v_scroll_bar().visible:
			return true
		if (at as Control).is_set_as_top_level():
			break
		at = at.get_parent()
	return false


func _over_panel_at(point: Vector2) -> bool:
	# In Simple the studio's own panels are put away, open or not: only
	# Simple's layer, with the notices in it, and what is over everything.
	if _layer == &"simple":
		if _simple.covers(point):
			return true
	else:
		for panel: Control in [_bin_dock, _props_dock, _chat_dock, _bar, _gizmo, _notices, _tool_column]:
			if panel != null and panel.visible \
					and panel.get_global_rect().has_point(point):
				return true
		# The parts browser by whether it is drawn: in its column's slot it
		# keeps its own visible as the column folds (the columns taking turns
		# at 1100 x 700 with the assistant out), and a click on the model's
		# left edge, where it had stood, reached nothing (fit_check, ngint).
		if _parts_dock != null and _parts_dock.is_visible_in_tree() \
				and _parts_dock.get_global_rect().has_point(point):
			return true
		if _shell != null and _shell.covers(point):
			return true
		if _phone != null and _phone.covers(point):
			return true
	if _build_mode != null and _build_mode.covers(point):
		return true
	# These cover the model rather than sitting beside it, so anywhere
	# is over them.
	if _inventory_made != null and _inventory_made.is_showing():
		return true
	if _mosaic_made != null and _mosaic_made.visible:
		return true
	if _brickify_made != null and _brickify_made.covers(point):
		return true
	if _figures_made != null and _figures_made.visible:
		return true
	if _elements_made != null and _elements_made.visible:
		return true
	if _render_made != null and _render_made.visible:
		return true
	return false


## Aim the ghost brick.
##
## ``at`` is where the pointer actually is for this event. Without it
## the ghost is aimed wherever the system says the mouse is now, which
## during a drag is not where the event happened, and on the web, with
## the pointer locked or a frame behind, is not reliably anywhere. It
## is the same fault that was fixed for deciding whether a click landed
## on a panel, left in the one place that decides what the click is
## aimed AT.
##
## Callers with no event — after an undo, after a key — pass nothing
## and get the live pointer, which for them is right.
func _refresh_preview(at: Vector2 = Vector2.INF) -> void:
	# No part to place while the ruler is out, or with a tool other than
	# Build in hand.
	if (_measure != null and _measure.active) or (_flex != null and _flex.active):
		_builder.hide_preview()
		return
	if _verbs != null and not _verbs.shows_ghost():
		_builder.hide_preview()
		return
	var mouse: Vector2 = at
	if not (mouse.x < INF):
		mouse = _pointer()
	# A sticker in hand over a tile's top is squared to the screen.
	_builder.view_up = _camera.global_transform.basis.y
	_builder.update_preview(
		_camera.ray_origin(mouse),
		_camera.ray_normal(mouse))


## Aim the ghost where the pointer already is, as a movement there would.
##
## For when what is under a still pointer may have changed: a box let go
## or thrown away, a dialog closed, a panel folded. The ghost was hidden
## for the box, and nothing put it back until the mouse moved — so the
## pointer said there was nothing to click where a click would place.
## Godot replays a motion for the interface (Cursors asks it to), but a
## motion it makes up is marked internal and never reaches any
## _unhandled_input, so this does here what that motion would have.
func _hover_again() -> void:
	if _marquee.is_drawing() or _camera.is_turning() or _camera.is_sliding():
		return
	# Simple aims on its own events alone (SimpleLayer._aim): a finger's
	# ghost stands where the tap put it, and the pointer a finger left is
	# stale. Aimed again here as the lens eased after the switch, it put
	# simple1's one stray part where that pointer was (simplereview2 C).
	if _layer == &"simple":
		return
	var at: Vector2 = _pointer()
	if _over_panel_at(at):
		_builder.hide_preview()
		return
	_refresh_preview(at)


## What the pointer should say over the model, from what is true this
## frame. Cursors.choose decides; this only gathers.
func _cursor_state() -> Cursors.Situation:
	# A shared model's viewer: what a left drag does there (turn, Shift
	# slides; _view_input), and grabbing while it does. Never a tool's
	# state: the Orbit tool's once kept the cursor's sheet over the whole
	# window, and the viewer's buttons stopped answering clicks under it.
	if not _viewing.is_empty():
		var looking := Cursors.Situation.new()
		looking.holding_view = _camera.is_dragging()
		looking.holding_part = _grabbing or _finger_grabbing
		looking.shift = Input.is_key_pressed(KEY_SHIFT)
		looking.left_drag = Cursors.VERBS["slide" if looking.shift else "turn"]
		looking.over_interface = _over_panel_at(_pointer())
		return looking
	var now := Cursors.Situation.new()
	# Where a click is the interface's, the pointer is too (Cursors.show_for).
	now.over_interface = _over_panel_at(_pointer())
	now.holding_view = _camera.is_dragging()
	now.holding_part = _dragging_part
	now.boxing = _marquee != null and _marquee.is_drawing()
	var focused: Control = get_viewport().gui_get_focus_owner()
	var typing: bool = focused is LineEdit or focused is TextEdit
	# Keys typed into a field are words, not the mouse's modifiers.
	now.shift = not typing and Input.is_key_pressed(KEY_SHIFT)
	now.ctrl = not typing and Input.is_key_pressed(
		KEY_META if EditVerbs.on_mac() else KEY_CTRL)
	var moment: String = _camera.moment()
	now.moment = "hand" if moment == "slide" else moment
	now.playing = _playback != null and _playback.is_playing()
	now.left_drag = Cursors.VERBS.get(ViewPrefs.drag_verb(MOUSE_BUTTON_LEFT, now.shift), "orbit")
	# The view's: a view tool on, or a key held that lends it the left
	# button — what _left_drag_verb will do with the next press.
	if _verbs != null and _verbs.is_view_tool():
		var own: String = _verbs.view_verb()
		if own == "zoom":
			now.tool = "zoom_out" if now.shift else "zoom_in"
		elif now.shift:
			now.tool = "hand" if own == "turn" else "orbit"
		else:
			now.tool = Cursors.VERBS[own]
	elif not typing and Input.is_key_pressed(KEY_SPACE):
		now.tool = "hand"
	elif not typing and Input.is_key_pressed(KEY_ALT):
		now.tool = "zoom_in" if now.ctrl else ("hand" if now.shift else "orbit")
	if _verbs != null:
		now.mode = _verbs.mode
		now.in_hand = _verbs.shows_ghost()
	now.aimed = _builder.has_preview()
	now.can_place = _builder.can_place()
	now.loading = _library.is_on_its_way(_builder.held_part)
	# Only where it decides the pointer (Cursors.choose): asked every frame
	# of a turn of the view, a line through the model under the pointer,
	# which a held view or the view's last move puts aside anyway.
	if not now.in_hand and not now.dragging() and now.tool.is_empty() \
			and now.moment.is_empty() and not now.playing and not now.over_interface:
		now.over_part = _brick_under_pointer() != 0
	return now


## Escape, before the interface sees it.
##
## On the web a tooltip on the screen took the first press for itself:
## Help clicked, its tooltip up, and Escape did nothing to the Controls
## sheet until the pointer had moved off the button. Every probe passed,
## because no probe leaves a tooltip up. Taken here, ahead of the
## interface; a menu or a dialog that is open still gets it first, being
## a window of its own.
func _input(event: InputEvent) -> void:
	# Ctrl+Tab and Ctrl+Shift+Tab along the window's tabs, ahead of the
	# interface, which takes Tab with any keys held to move its focus.
	var along := event as InputEventKey
	if along != null and along.pressed and not along.echo and along.keycode == KEY_TAB and along.ctrl_pressed \
			and not along.alt_pressed and DocumentManager.tabs_on() and _shell != null \
			and _viewing.is_empty() and BwDialog.open_now().is_empty():
		get_viewport().set_input_as_handled()
		_shell.run("previous_tab" if along.shift_pressed else "next_tab")
		return
	# A finger's lift on a phone ends its hold here, ahead of the interface,
	# which can keep it from the model: a tap whose click opened a dialog
	# (More, Save) has its lift go to the dialog, and Godot then hands the
	# next lift to the control that tap was on, a hidden button that keeps
	# it. The next tap on a part read as a hold and opened its actions
	# (ux15's walk 3, after a save).
	var lifted: InputEventScreenTouch = event as InputEventScreenTouch
	if lifted != null and not lifted.pressed and lifted.index == _touch_index and _phone_hold != null:
		# Held still past HOLD_MS by the finger's own times, its timer still
		# waiting on frames the page drew too slowly to run it: the hold, as
		# the timer would have had it (touch_held_ms; appwalk3 F6). Here,
		# before the lift ends it: read in _unhandled_input it never ran, the
		# finger already let go of here (w4rev F1).
		if not _phone_hold.is_stopped() and touch_held_ms(lifted.index) >= HOLD_MS:
			_phone_hold.stop()
			_on_phone_hold()
		_touch_index = -1
		_phone_hold.stop()
	# Where the pointer is, for the viewer's hover: every move, over the
	# model or not, so moving onto the bar lets go of the part.
	if event is InputEventMouseMotion and not _viewing.is_empty():
		_view_pointer = (event as InputEventMouseMotion).position
	# A finger held still on a part, in the viewer: Comment on this part.
	if not _viewing.is_empty() and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		_pin_touch(event)
	# A finger on a part that moves, in the viewer: the play's before the
	# camera's (CadCamera turns the view with a finger by itself).
	if not _viewing.is_empty() and (event is InputEventScreenTouch or event is InputEventScreenDrag) \
			and _play_touch(event):
		get_viewport().set_input_as_handled()
		return
	# And where every move left it, to the fraction of a pixel, or a press
	# put it, and where the system said it was then (_true_point, _pointer).
	# The first touch or press: the pointer is where the person put it.
	if _aim_plate and (event is InputEventScreenTouch or event is InputEventScreenDrag \
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed)):
		_aim_plate = false
	if event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative != Vector2.ZERO:
			_aim_by_keys = false
			_aim_plate = false
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			_mouse_seen = true
		_pointer_at = (event as InputEventMouseMotion).position
		_system_at = get_viewport().get_mouse_position()
		_pointer_seen_ms = Time.get_ticks_msec()
		# A part in hand on its joint follows the pointer over the menus and
		# the toolbar too: there the controls took the moves, and 4096's boom,
		# swung up past the top of the view, stopped at 60° for a pointer at 70.
		if _grabbing and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT != 0:
			_grab_moved(event as InputEventMouseMotion)
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventMouseButton:
		_pointer_at = _true_point((event as InputEventMouseButton).position)
		_system_at = get_viewport().get_mouse_position()
		_pointer_seen_ms = Time.get_ticks_msec()
	var key: InputEventKey = event as InputEventKey
	# Shift pressed or let go of with a part dragged: alone, or with what
	# rests on it, at once rather than at the pointer's next move (carryrest).
	if key != null and _dragging_part and key.keycode == KEY_SHIFT and not key.echo:
		_verbs.drag_alone(key.pressed)
		_refresh_preview(_pointer())
		return
	if key == null or key.keycode != KEY_ESCAPE or not key.pressed or key.echo:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return
	# Only for what the ladder below closes; anything else that answers
	# Escape for itself (the account panel) still gets it.
	if not _escape_closes_something():
		return
	_unhandled_key_input(event)
	get_viewport().set_input_as_handled()


func _escape_closes_something() -> bool:
	return _grabbing or (_marquee != null and _marquee.is_drawing()) \
		or (_mosaic_made != null and _mosaic_made.visible) \
		or (_brickify_made != null and _brickify_made.visible) \
		or (_figures_made != null and _figures_made.visible) \
		or _builder.is_holding_figure() or _builder.is_carrying() \
		or (_measure != null and _measure.active) \
		or (_elements_made != null and _elements_made.visible) \
		or not _builder.selection.is_empty() \
		or (_inventory_made != null and _inventory_made.is_showing()) \
		or (_steps != null and _steps.is_playing_back()) \
		or (_build_mode != null and _build_mode.is_open()) \
		or (_verbs != null and _verbs.mode != "select") \
		or (_verbs != null and _verbs.assemblies != null and not _verbs.assemblies.entered.is_empty())


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_pressed():
		return
	# Whoever is pressing keys has stopped watching.
	if _playback != null and _playback.is_playing():
		_playback.stop()
	var key: InputEventKey = event
	# A field with the keys keeps the ones it types with: what prints, with
	# no Ctrl, Alt or Cmd (AltGr, which Windows and a browser send as Ctrl
	# and Alt, still prints), and the keys that move, select and delete in
	# its text, with any. So a single-letter shortcut never fires while
	# someone types a part name or a brief. The rest are the app's, as in
	# every desktop app: F1, F9, Ctrl+S and Alt+X from the bin's search did
	# nothing, and nothing said why (APP_UX7 #4). What the field does with a
	# modified key, Ctrl+A, C, V, X and Z on its text, it took before this.
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		const EDITING: Array[Key] = [KEY_BACKSPACE, KEY_DELETE, KEY_INSERT, KEY_ENTER,
			KEY_KP_ENTER, KEY_TAB, KEY_ESCAPE, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_HOME,
			KEY_END, KEY_PAGEUP, KEY_PAGEDOWN, KEY_MENU, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META,
			KEY_CAPSLOCK]
		var code: Key = key.keycode
		var prints: bool = key.unicode >= 32 or (code > KEY_NONE and code < KEY_SPECIAL) \
			or (code >= KEY_KP_MULTIPLY and code <= KEY_KP_9)
		var held: bool = key.ctrl_pressed or key.alt_pressed or key.meta_pressed
		var alt_gr: bool = key.unicode >= 32 and key.ctrl_pressed and key.alt_pressed
		if code in EDITING or (prints and (not held or alt_gr)):
			return
	# The menu key, or Shift+F10, in the viewer: Comment on this part, on
	# the part in the middle of the model's room (partpins).
	if not _viewing.is_empty() and not key.echo \
			and (key.keycode == KEY_MENU or (key.keycode == KEY_F10 and key.shift_pressed)) \
			and _pin_offer_by_keys():
		return
	# In the studio: the radial menu, for the selection, up for the keys; the
	# menu key again in it is the whole menu (More).
	if _viewing.is_empty() and not key.echo and key.pressed \
			and (key.keycode == KEY_MENU or (key.keycode == KEY_F10 and key.shift_pressed)) \
			and _radial_by_key(key.keycode):
		return
	# The key as the person's keymap has it (Keymap): the key that does
	# what it is bound to, a command no key does out of the box, or nothing,
	# for a key a preset took off what it did. A shared model's viewer has
	# only the keys that look, as they always were.
	if _viewing.is_empty() and _shell != null:
		var meant: Variant = Keymap.read(key, _steps != null and _steps.is_playing_back())
		if meant == null:
			return
		if meant is String:
			if not key.echo and not _store.laying and (_layer != &"simple" or _simple_has(meant)) \
					and not (_layer == &"simple" and bool(_simple.call("run_key", meant))):
				_key_action(meant)
			return
		key = meant
	# A command's key is that command, as from its menu: timed, and said on
	# the status bar first when it is slow (Shell.attend). Echoes are a key
	# held down, never put off.
	var command: String = _shell.command_for_key(key) \
		if _shell != null and _viewing.is_empty() and not key.echo else ""
	# A key that is no command but the keymap's own ("/" searches the parts,
	# _key_pressed) is Simple's by that name when Simple keeps it: "/" opens
	# every part of the row shown (simplemore; it went nowhere before).
	if _layer == &"simple" and command.is_empty() and not key.echo and not _store.laying:
		var native: String = Keymap.native_action(Keymap.accel_of(key))
		if _simple_has(native) and bool(_simple.call("run_key", native)):
			return
	if _layer == &"simple" and not _simple_keeps(key, command):
		return
	# The kept keys that act on parts or frame the view are Simple's own verbs
	# there, on what it acts on and its world (SimpleLayer.run_key).
	if _layer == &"simple" and not _store.laying and bool(_simple.call("run_key", command)):
		return
	# While a model is being laid, only the keys that turn or zoom the view
	# (Shell.WHILE_LAYING): nothing reads it or changes it until it is down.
	if _store.laying and (_shell == null or not _shell.can(command)) and _zoom_key(key) == 0:
		return
	# Their keys run these commands as their menu rows do (ROW_KEYS).
	if command in ROW_KEYS:
		_shell.run(command)
	elif command.is_empty():
		_key_pressed(key)
	elif not _shell.assistant_shown and command in Shell.ASSISTANT_COMMANDS:
		# The assistant off, its keys are no keys: Ctrl+Shift+K flashed
		# "Asking Claude…" on the busy line before the command refused (12-06:
		# AI quiet and opt-in).
		return
	else:
		_shell.attend(command, _key_pressed.bind(key))


## What a key bound by the keymap does where no key did it before: a
## command, run as its menu runs it, a colour key or Studio's Shift-V
## (Shell.run_key), or Studio's Shift and an arrow, a turn of the selection
## by 45° (a part in hand turns a quarter, as R turns it).
func _key_action(action: String) -> void:
	match action:
		"part_left_45", "part_right_45":
			var way: int = -1 if action == "part_left_45" else 1
			if _builder.is_carrying() or _builder.selection.is_empty():
				_builder.rotate_held(way)
				_refresh_preview()
			else:
				_verbs.turn_by(45.0 * way)
		_:
			await _shell.run_key(action)


func _key_pressed(key: InputEventKey) -> void:
	# Zoom from the keys every viewer answers to: + and -, on the main keys
	# or the keypad, and Page Up and Down. A tap is a wheel notch; holding
	# goes on in _steer_from_keys. "+" is shift and = on most keyboards and
	# a key of its own on others, so the character is asked as well.
	var zoom: int = _zoom_key(key)
	# Page Up and Down raise and lower a selection rather than zoom.
	if key.keycode in [KEY_PAGEUP, KEY_PAGEDOWN] and not _builder.selection.is_empty():
		zoom = 0
	if zoom != 0:
		if not key.echo and not key.ctrl_pressed and not key.meta_pressed:
			_camera.key_zoom(zoom)
		return
	# A shared model's viewer: only the keys that look get past here, and
	# never to the editing verbs or the shell's shortcuts.
	if not _viewing.is_empty():
		if not _looking_key(key):
			return
	elif _verbs != null and _verbs.handle_key(key):
		return
	elif _shell != null and _shell.handle_key(key):
		return
	match key.keycode:
		KEY_F:
			# The selection if there is one, everything with shift —
			# which is what "zoom to fit" means in every tool that has
			# both.
			if key.shift_pressed or _builder.selection.is_empty():
				_camera.frame(_built_bounds())
			else:
				_camera.frame(_selection_bounds())
		KEY_HOME:
			# On the timeline, the start of the build; otherwise the model.
			if _steps.is_playing_back():
				_steps.to_start()
			else:
				_camera.frame(_built_bounds())
		KEY_END:
			if _steps.is_playing_back():
				_steps.to_end()
		KEY_SPACE:
			if _steps.is_playing_back() and not key.echo:
				_steps.toggle_play()
		KEY_ENTER, KEY_KP_ENTER:
			# The part in hand put down where its ghost is, as a click there
			# would: the way to build without the mouse, with the part taken
			# from the bin by Tab and Return and aimed by the view's keys.
			if not key.echo and _verbs != null and _verbs.shows_ghost() \
					and _builder.has_preview():
				_aim_at(_pointer())
				_builder.place()
				_refresh_preview()
		KEY_6:
			_camera.set_view("bottom")
		KEY_7:
			_camera.set_view("isometric")
		KEY_1, KEY_KP_1: _camera.set_view("front")
		KEY_2, KEY_KP_2: _camera.set_view("back")
		KEY_3, KEY_KP_3: _camera.set_view("left")
		KEY_4, KEY_KP_4: _camera.set_view("right")
		KEY_5, KEY_KP_5: _camera.set_view("top")
		KEY_KP_6: _camera.set_view("bottom")
		KEY_KP_7: _camera.set_view("isometric")
		KEY_0, KEY_KP_0: default_view()
		KEY_KP_PERIOD:
			# Blender's and Mecabricks' key for the selection, framed.
			_camera.frame(_selection_bounds())
		KEY_QUOTELEFT:
			# Straight-on and back (O is the Orbit tool now). A CAD drawing
			# is read square on; a model on a table is seen in perspective.
			_camera.square_on(not _camera.is_square_on())
			_bar.say("Square on" if _camera.is_square_on() else "In perspective")
		KEY_R:
			_builder.rotate_held(-1 if key.shift_pressed else 1)
			_refresh_preview()
		KEY_T:
			# Tip the selection over, forwards as you look (Shift: back),
			# or the part in hand onto its next face.
			if not _builder.selection.is_empty() and not _builder.is_carrying():
				_verbs.tip_selection(-1 if key.shift_pressed else 1)
			else:
				_builder.tip_held(-1 if key.shift_pressed else 1)
				_refresh_preview()
		KEY_W, KEY_S, KEY_A, KEY_D:
			# Studio's WASD: a selection nudged by the snap across the
			# ground as you look at it, and with nothing selected the view
			# slid. Ctrl with them is Save, Select all and Duplicate.
			if key.ctrl_pressed or key.meta_pressed or key.alt_pressed:
				if key.keycode == KEY_A and (key.ctrl_pressed or key.meta_pressed):
					_verbs.select_by("all")
				if key.keycode == KEY_S and (key.ctrl_pressed or key.meta_pressed) and _bar:
					await _bar._on_save()
				return
			var way: Vector3 = {KEY_W: Vector3.FORWARD, KEY_S: Vector3.BACK,
				KEY_A: Vector3.LEFT, KEY_D: Vector3.RIGHT}[key.keycode]
			if not _builder.selection.is_empty() and not _steps.is_playing_back():
				_nudge(way)
			elif not key.echo:
				_camera.key_slide(Vector2(way.x, -way.z))
		KEY_PAGEUP, KEY_PAGEDOWN:
			# Up and down a plate with a selection; the zoom took them
			# above when there is none.
			if not _builder.selection.is_empty():
				_nudge_by(Vector3i(0, _verbs.up_cells()
					* (1 if key.keycode == KEY_PAGEUP else -1), 0))
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			var step: int = 1 if key.keycode == KEY_BRACKETRIGHT else -1
			_color_index = posmod(_color_index + step, QUICK_COLORS.size())
			_builder.held_color = QUICK_COLORS[_color_index]
			_bin._on_colour(QUICK_COLORS[_color_index])
			_refresh_preview()
		KEY_Q, KEY_E:
			# Ctrl+Q quits, the way it does in every desktop app here. The
			# web page is closed by its tab.
			if key.keycode == KEY_Q and (key.ctrl_pressed or key.meta_pressed):
				if not OS.has_feature("web"):
					get_tree().quit()
				return
			# Shift with them turns the whole model; Q alone takes the last
			# part again (EditVerbs).
			if key.shift_pressed:
				_turn_model(1 if key.keycode == KEY_E else -1)
		KEY_B:
			await _toggle_steps()
		KEY_P:
			_toggle_parts()
		KEY_M:
			_open_figures()
		KEY_I:
			# Ctrl-I, as an import is in most apps: plain I is x-ray
			# (src/ui/shell.gd). A key is a press a browser lets open its
			# file chooser.
			if (key.ctrl_pressed or key.meta_pressed) and _built:
				_brickify.ask()
		KEY_C:
			# Paints the selection, and only the selection, as Ctrl-C copies
			# it: with nothing selected it painted whatever was under the
			# pointer (APP_UX A11). Clicking parts to paint is the Paint tool.
			if not _builder.selection.is_empty():
				var painted: int = _builder.paint_selection(_builder.held_color)
				if painted > 0:
					_on_model_edited()
					_bar.say("Painted %d" % painted)
			elif not key.echo:
				var tool: String = Keymap.listed("mode_paint")
				_bar.say("Select parts to paint them, or click them with Paint (%s)" % tool
					if not tool.is_empty() else "Select parts to paint them, or click them with Paint")
		KEY_DELETE, KEY_BACKSPACE:
			await _delete_selection()
		KEY_G:
			# And take a colour and part back off the model, into hand.
			if _brick_under_pointer() != 0 \
					and _verbs.pick_at(_pointer()):
				_refresh_preview()
			elif _verbs.mode == "place" and _builder.pick_hovered():
				_refresh_preview()
		KEY_X:
			# Lift a brick off to move it. The next click puts it down.
			var lifting: int = _brick_under_pointer()
			if lifting == 0 and _verbs.mode == "place":
				lifting = _builder.hovered_brick()
			# Off the model and into hand, to put down again where a click
			# says; undo puts it back where it was.
			# By the joint the pointer is on, which it then goes on by.
			if lifting != 0 and _builder.lift_brick(lifting, _camera.ray_origin(_pointer()),
					_camera.ray_normal(_pointer())):
				_verbs.set_mode("place")
				_on_model_changed()
				_bar.say("Lifted — click to put it down")
				_refresh_preview()
			elif lifting != 0 and not _builder.refused_lock.is_empty():
				# Its twin in another copy is locked (Builder.lift_hovered).
				_bar.say(_builder.refused_lock)
		KEY_LEFT, KEY_RIGHT:
			# Three claims on these keys, in order. A booklet being read
			# owns them; then a selection being nudged; then whatever
			# has focus, because stealing them unconditionally breaks
			# the search box and the brief.
			if _steps.is_playing_back():
				if key.keycode == KEY_RIGHT:
					_steps.step_forward()
				else:
					_steps.step_back()
			elif not _builder.selection.is_empty():
				_nudge(Vector3.RIGHT if key.keycode == KEY_RIGHT
					else Vector3.LEFT)
			elif not key.echo:
				# Nothing else wants them: they move the view. Turn, or
				# slide with shift; holding goes on in _steer_from_keys.
				var way := Vector2(1 if key.keycode == KEY_RIGHT else -1, 0)
				if key.shift_pressed:
					_camera.key_slide(way)
				else:
					_camera.key_turn(way)
		KEY_UP, KEY_DOWN:
			if not _builder.selection.is_empty():
				# Along the ground with no modifier; up and down with
				# shift, which is the axis you want far less often.
				if key.shift_pressed:
					_nudge_by(Vector3i(0,
						_verbs.up_cells() * (1 if key.keycode == KEY_UP else -1), 0))
				else:
					_nudge(Vector3.FORWARD if key.keycode == KEY_UP
						else Vector3.BACK)
			elif not _steps.is_playing_back() and not key.echo:
				var way := Vector2(0, 1 if key.keycode == KEY_UP else -1)
				if key.shift_pressed:
					_camera.key_slide(way)
				else:
					_camera.key_turn(way)
		KEY_Z:
			# The same undo as Edit's, which says what it took back.
			if key.ctrl_pressed or key.meta_pressed:
				await _verbs.own_undo(key.shift_pressed)
				_refresh_preview()
		KEY_COMMA:
			# Where a preferences panel lives in every app on this
			# machine.
			_controls.open()
		KEY_SLASH:
			search_parts()
		KEY_N:
			# Not on the web, where Ctrl+N is the browser's new window and
			# never reaches the page.
			if (key.ctrl_pressed or key.meta_pressed) and _bar:
				await _bar.ask_for_new()
		KEY_ESCAPE:
			# Leaving playback first. Escape reads as "out of this mode",
			# and quitting the app because someone wanted the whole model
			# back would be a bad surprise.
			#
			# A selection is the innermost of these modes and so goes
			# first. Adding it as a second arm of the same match was the
			# obvious way and silently took the whole ladder over: one
			# match statement runs one arm, so leaving the booklet
			# stopped working and nobody would find out until they
			# tried it.
			# Everything that is up, innermost first, and nothing below
			# it. The bottom rung was quit on the desktop, and it cost
			# work three times: a ladder that did not know about the
			# mosaic dialog closed the whole app from it, and a design
			# run forty-six minutes in ended on one stray press. Escape
			# means "out of this"; leaving the app is Ctrl+Q or the
			# window's close button.
			# A box being drawn is the innermost of all: the button is
			# still down. Thrown away, and the release that ends the
			# drag is not taken for a click.
			# In Simple, its moment first (the tray's choice, a ghost, a
			# move): let go of, and nothing below it (simplereview2 S3).
			if _layer == &"simple" and bool(_simple.call("has_moment")):
				_simple.call("reset", false)
				return
			if _grabbing:
				_grabbing = false
				_grab_drag.cancel()
				return
			if _marquee != null and _marquee.is_drawing():
				_marquee.finish()
				_box_began = false
				_box_dropped = true
				return
			# The panels over the model (Share, Settings and the keys,
			# Account, the Library, My collection) are BwDialogs: Escape is
			# theirs before it is the app's (BwPanel), so none is here.
			if _mosaic_made != null and _mosaic_made.visible:
				_mosaic.visible = false
				return
			if _brickify_made != null and _brickify_made.visible:
				_brickify.close()
				return
			if _figures_made != null and _figures_made.visible:
				_figures.close()
				return
			# A figure lifted off the model goes back where it stood, as a
			# carried selection does (figreview2 F2).
			if _builder.is_holding_figure():
				_bar.say("Put back where it was" if _builder.drop_figure() else "")
				_refresh_preview()
				return
			# So does a part lifted by X, whatever tool is on.
			if _builder.holds_lifted_part():
				_builder.put_hand_back()
				_bar.say("Put back where it was")
				if _verbs != null:
					_verbs.set_mode("select")
				_refresh_preview()
				return
			if _elements_made != null and _elements_made.visible:
				_elements.visible = false
				return
			# The parts list is over the model as these are, and goes with
			# them: below the selection, Escape took the selection the list
			# hides away and left the list up.
			if _inventory_made != null and _inventory_made.is_showing():
				_inventory_made.hide_list()
				return
			# Back to Select with nothing in hand, from placing or any
			# other tool — and on down the ladder in the same press, so
			# one Escape is always enough to be back at rest.
			var resting: bool = _verbs == null or _verbs.mode == "select"
			if not resting:
				_verbs.set_mode("select")
				_refresh_preview()
			if not _builder.selection.is_empty():
				_builder.clear_selection()
				return
			# Out of the sub-assembly being edited, a level at a time — but
			# not on the press that put a tool down: a part put away while
			# working inside one is not being done with it.
			if resting and _verbs != null and _verbs.assemblies != null \
					and not _verbs.assemblies.entered.is_empty():
				_verbs.leave_assembly()
				return
			if _steps.is_playing_back():
				_steps.stop()
				return


## The phone bar's Undo of the model: its newest step, else the open it
## followed (ModelBar.reopen).
func _touch_undo() -> void:
	if _builder.undo():
		_refresh_preview()
		_on_model_edited()
	elif not await _bar.reopen():
		_bar.say("Nothing to undo")


## Delete or Backspace: the selection taken off, said first when it is a
## big one (EditVerbs._say_first), since that is one long frame.
func _delete_selection() -> void:
	# The press, carried past the frame it is said first in (Builder.carry):
	# in another model opened meanwhile it takes nothing off.
	var by: Builder.Intent = Builder.carry()
	var job: Working.Job = await _verbs._say_first(_builder.selection.size(),
		"Taking off %s parts…")
	var removed: Variant = Builder.on(by, _builder.remove_selection)
	var gone: int = removed if removed is int else 0
	if gone > 0:
		_on_model_edited()
		_bar.say("Removed %d" % gone)
	if job != null:
		job.end()


static func _comma(value: int) -> String:
	var text: String = str(value)
	var out: String = ""
	var count: int = 0
	for n: int in range(text.length() - 1, -1, -1):
		out = text[n] + out
		count += 1
		if count % 3 == 0 and n > 0:
			out = "," + out
	return out


# -- Build together: a build party (APP_UX5 buildparty, 2026-11-06) ----------
#
# Several phones build one shared model together (BuildParty, src/net/
# build_party.gd). The viewer's Build together card (ShareView) starts a
# party or joins one by its code; once the first phone deals it out, Build
# it here opens on this phone's share (BuildParty.steps_for: its own steps,
# then the step that joins everyone's), a part at a time. Each page tells
# the party how far along this phone is, and everyone's progress is along
# the top (BuildMode.show_party). Done before the others, a phone waits on
# its last page; once every phone is done, each is shown the joining step.

## The party, made the first time Build together is pressed; a probe sets
## one of its own before the scene enters the tree.
var _party: Node = null
## Build it is on the party's pages, not the model's own; and waiting for
## the others on this phone's last page.
var _party_pages: bool = false
var _party_waiting: bool = false
## A code from the link (?party=CODE), filled in when the card opens.
var _party_code_wanted: String = ""
## The party was dealt when last heard: Build it opens on this phone's
## share the moment it is, with no press (and on joining again).
var _party_was_dealt: bool = false
## The bricks this phone was dealt (id -> true).
var _party_share: Dictionary = {}


func _party_made() -> Node:
	if _party == null:
		_party = Later.make(&"BuildParty")
	if not _party.is_inside_tree():
		add_child(_party)
		_party.call("setup", _viewing)
		_party.connect("changed", _party_changed)
	return _party


func _party_dealt() -> bool:
	return _party != null and bool(_party.get("live")) and int(_party.get("dealt")) > 0


func _party_connect() -> void:
	_share_view.party_wanted.connect(func() -> void:
		_share_view.show_party(_party_made().call("page_state"), _party_code_wanted))
	_share_view.party_start_wanted.connect(func(as_name: String) -> void:
		await _party_made().call("start", as_name)
		_party_changed())
	_share_view.party_join_wanted.connect(func(code: String, as_name: String) -> void:
		_party_was_dealt = false
		await _party_made().call("join", code, as_name)
		_party_changed())
	_share_view.party_deal_wanted.connect(func() -> void:
		await _party_made().call("deal")
		_party_changed())
	_share_view.party_leave_wanted.connect(_party_leave)
	_share_view.party_back_wanted.connect(_party_build)


## The model is up: a link that carried a party's code opens its card.
func _party_on_ready() -> void:
	if not _party_code_wanted.is_empty():
		_share_view.show_party(_party_made().call("page_state"), _party_code_wanted)


func _party_changed() -> void:
	if _party == null or _share_view == null:
		return
	_share_view.party_changed(_party.call("page_state"))
	if _party_dealt() and not _party_was_dealt:
		_party_was_dealt = true
		_share_view.hide_party()
		_party_build()
		return
	if not _party_pages or _build_mode == null or not _build_mode.is_open():
		return
	if _party_waiting and bool(_party.call("all_finished")):
		# The last phone is done: the joining step, on every phone.
		_build_go(_build_pages.last())
		if int(_party.call("seat")) == 1:
			_count_built()
		return
	_party_show(false)


## Build it on this phone's share, where it was: the deal worked out here
## from the model's steps and how many phones it was dealt for.
func _party_build() -> void:
	if not _party_dealt() or _share_view == null or _share_view.state != "ready":
		return
	_share_view.hide_party()
	if _build_mode.is_open():
		if _party_pages:
			return
		_leave_build()
	while _steps.is_starting():
		await get_tree().process_frame
	var made: Array[Instructions.Step] = _steps.steps()
	if made.is_empty() and not await _steps.start(_world, _library, _store.scenery):
		return
	made = _steps.steps()
	var script: GDScript = Later.script(&"BuildParty")
	var shares: Array = script.call("shares_of", made, int(_party.get("dealt")), _store.scenery)
	var seat: int = int(_party.call("seat"))
	var share: Dictionary = shares[seat - 1] if seat >= 1 and seat <= shares.size() else {}
	_party_share = share
	var pages: Array[Instructions.Step] = []
	pages.assign(script.call("steps_for", made, share, _store.scenery))
	if _build_pages != null:
		_build_pages.stop()
	_build_pages = BuildSteps.of(_world, _library, pages, _store.scenery)
	_build_mode.set("pages", _build_pages)
	_build_pages.turned_over.connect(_page_turned_over)
	_turn_pages_over(_build_pages)
	# Its own order: the world lays its parts out again for it.
	_build_key = -1000 - Time.get_ticks_msec()
	_party_pages = true
	_build_mode.call("party_by_part")
	var at: Dictionary = _party.call("mine")
	await _enter_build(int(at.get("page", 0)))
	var part: int = int(at.get("part", 0))
	if _party_pages and _build_mode.is_open() and part != 0 and part != _build_part and not _party_waiting:
		_build_go(_build_page, false, part)


## The party told where this phone is ([param tell]), and everyone's
## progress shown along the top: waiting for the others on this phone's
## last page, or on the step that joins them.
func _party_show(tell: bool) -> void:
	if _party == null or not _party_pages or _build_pages == null or not _build_mode.is_open():
		return
	var joining: int = _build_pages.last()
	var own: int = _build_pages.standing(joining - 1) if joining >= 2 else 0
	var on_join: bool = _build_page >= joining and not _party_waiting
	var finished: bool = _party_waiting or on_join
	if tell:
		var done: int = own if finished \
			else (0 if _build_page == 0 else _build_pages.standing(_build_page, _build_part))
		_party.call("tell", done, own, _build_page, _build_part, finished)
	_build_mode.show_party(_party.call("board"), _party_waiting, on_join)


## Build it closed on the party's pages: the model's own again next time,
## and the card up, to go back or to leave.
func _party_left_build() -> void:
	_party_pages = false
	_party_waiting = false
	_build_mode.end_party()
	if _build_pages != null:
		_build_pages.stop()
	_build_pages = null
	if _party != null and bool(_party.get("live")):
		_share_view.show_party(_party.call("page_state"))


func _party_leave() -> void:
	if _party == null:
		return
	if _build_mode.is_open() and _party_pages:
		_leave_build()
	await _party.call("leave")
	_party_was_dealt = false
	_share_view.show_party(_party.call("page_state"), str(_party.get("code")))
