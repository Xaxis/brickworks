## Simple's controls over the model (bench/results/simplemode-2026-11-24
## /PLAN.md): the layer Main puts in place of the studio's own, the phone's
## or the desktop's, while it is in Simple (Main.use_controls). The header
## stays, with Simple | Full in it (AppHeader.controls_switch); under it the
## model, and along the foot a tray:
##
##   colours   12 solid colours, picked first (a selected brick takes it too)
##   groups    Bricks, Plates, Slopes, Tiles (and round), Specials
##   parts     the group's six, pictured in the colour picked
##
## Over the model's foot the big Undo and Redo at the left, and at the right,
## while a brick is selected, Turn, Copy and Delete; while one is carried, a
## bin in their place. Fit in the top corner, and a line saying what a finger
## does now.
##
## One finger builds and two fingers move the camera (map B, chosen by the
## walks: bench/results/simplep1-2026-11-26/WALKS.md):
##   a drag out of the tray  the brick's ghost on the nearest legal studs, a
##                           lift over the finger; let go to put it there
##   a tap on a tile         that brick chosen: a tap on the model puts one
##   a tap on a brick        selects it
##   a drag on a brick       moves it (and what rests on it), re-snapped where
##                           it is let go, deleted over the bin, put back over
##                           the tray or by a second finger
##   one finger on nothing   nothing moves (once, how the view turns)
##   two fingers             turn and pinch the view; a tap of two undoes,
##                           of three redoes
## A mouse's left button is the finger, and a left drag on nothing turns the
## view, as the mouse has no second finger; the wheel and the right and
## middle buttons are the camera's own.
##
## Every act is the studio's own, so nothing is converted and the full studio
## sees every brick: a brick goes down by Builder.place, as one dragged out of
## the desktop's bin; a brick moves by EditVerbs.drag_start's carry, put down
## by Main._drop_dragged; Turn is Builder.turn_selection_by, Copy
## EditVerbs.duplicate_beside, Delete Builder.remove_selection, a colour
## Builder.paint_selection; Undo and Redo are Shell's.
##
## A part Simple cannot edit (in a sub-assembly or a figure, tilted, or a
## piece of a bendy part: [method left_alone]) is shown and left alone: a
## finger on it takes nothing, and entering Simple says so once.
##
## Simple owns four things while it is up, and reads none of them from Full
## (simple2: simplereview2's S1-S6 were each Full's copy carried in; simple3:
## simplereview3's T1-T4 were the rest of them):
##   what it acts on   [method acts_on], the only thing a colour, Turn, Copy,
##                     Delete or a move asks: the parts chosen in Simple, never
##                     one it leaves alone. Full's selection is set aside on
##                     the way in and comes back in Full if nothing was chosen.
##   where it places   [method _set_full_aside]: the model's top (never the
##                     sub-assembly Full is editing inside), the stud grid, a
##                     quarter turn, the Select tool, a tray part upright.
##                     Full's are set aside on the way in, none written to the
##                     prefs, and put back on the way out.
##   its world         [method world_box]: the plate (an opened model's own
##                     floor and footprint) with the bricks on it. A brick is
##                     offered only over it or on a part ([method _offered]),
##                     and Fit, the first framing and how far the view pulls
##                     back are all taken from it.
##   the moment        [method reset]: what is in hand (the tray's choice, a
##                     ghost, the fingers counted, a gesture half made) let go
##                     of, on entering and leaving, every open and New, and
##                     Escape; framed and told what is left alone where a
##                     model is new to it. A finger's ghost waiting for its
##                     tap is taken down when the model changes under it.
##
## One product at two depths (simpleshell, 12-06; studio2, 12-07): on a
## desktop's width Simple stands in the studio's frame of fixed zones
## (framed): the app bar's Undo, Redo, Save and Share are Simple's
## (ModelBar.set_simple), the tool bar holds Turn, Duplicate, Delete and Fit,
## the left panel its tray, and nothing floats over the model. Every act is a command of the
## registry (Commands.SIMPLE flags Simple's), run through [method
## run_command], so a command has one name and one key in both. Every
## control takes its look from the theme by role (SimpleLook), nothing of
## its own.
class_name SimpleLayer
extends Control

const SimpleLook := preload("res://src/ui/simple_look.gd")
## The parts browser's theme: Simple's kinds in the frame are its chips.
const DockLook := preload("res://src/ui/parts_dock_look.gd")
## In the studio's frame (studio3): the parts as Full's grid, three across,
## the most used of the group's kind, as many as this.
const FRAMED_ACROSS := 3
const FRAMED_PARTS := 30


## The tray's groups, in order, and the six parts of each a newcomer starts
## with, the most built with first: a row with room for fewer than six
## (LEAST_TILES) drops the last, and in order of size those were the 2 x 4
## and the 2 x 2, gone from the tray at 130% and on a phone on its side
## (phonewalk, 2026-12-04). Each row ends in a quiet More that opens every
## part of its kind (SimpleMore); what is taken from it comes first in its
## row after (SimpleTray), and these fill the rest.
const GROUPS: Array = [
	["Bricks", ["3001", "3003", "3004", "3010", "3005", "3622"]],
	["Plates", ["3020", "3022", "3023b", "3710", "3024", "3034"]],
	["Slopes", ["3039", "3040b", "54200", "3298", "3043", "3665a"]],
	["Tiles", ["3069b", "3068b", "3070b", "6141", "3062b", "3941"]],
	["Specials", ["60592c01", "33cc01", "4728", "4600", "4624c01", "3659"]],
]
## The app's Common colours' first twelve, in their order (PartsBin.COMMON):
## black, white, red, yellow, blue, green, light and dark bluish grey,
## reddish brown, tan, orange, bright green. The row ends in a More that
## opens every colour; one taken from it leads the row after (colour_row).
const COLOURS: Array[int] = [0, 15, 4, 14, 1, 2, 71, 72, 70, 19, 25, 10]
## The colour Simple starts in.
const FIRST_COLOUR := 4
## Sizes in points.
const SWATCH := 44.0
## The least a swatch is in the left panel on a desk, where a pointer, not a
## fingertip, presses it.
const SWATCH_LEAST := 30.0
const SWATCH_ROW := 48.0
const TAB := 44.0
const TILE := 64.0
const MARGIN := 8.0
const GAP := 4.0
const BIG := 60.0
const ACT := 56.0
## A tray this wide in points or more has its colours on one row.
const ONE_ROW := 600.0
## A phone on its side: the tray is a column this wide down the right edge,
## under the header, where the right thumb holds the phone (phonesizes).
## Along the foot at 844 x 390 it was 188 points of the 390, and the model
## had 141 under the header.
const SIDE_TRAY := 232.0
## The tabs' words, in points: the largest that lets every tab's word fit
## whole, on one row or two (simplemore2: Pendientes and Especiales were cut
## at 390 in Spanish, every tab at 150%).
const TAB_FONTS: Array[float] = [14.0, 13.0, 12.0]
## The fewest parts a row shows before its More: at 150% on a phone the
## six and the More were wider than the screen.
const LEAST_TILES := 3
## How far a finger goes before its press is a drag, in points.
const SLOP := 10.0
## A part within this of the finger, in points, is the one it takes.
const NEAR := 26.0
## The least a stud is drawn, in points, when the view is pulled back as far
## as it goes over a small model: further, and a newcomer's drops land wrong
## (the lead's look at simplep1's walk: a stud 3-4 points on a far plate).
const LEAST_STUD := 12.0
## A new sketch's plate, in studs each way.
const SKETCH := 16
## The seat: a brick put down comes the last of this many LDU onto its
## studs, in this many ms.
const SEAT_LDU := 14.0
const SEAT_MS := 160.0
## How long a word said stays on the line, in ms.
const SAID_MS := 2600
## How long, at most, why an act was refused stays on the line when no act
## comes after it ([method _say_why]): the next act ends it sooner.
const WHY_MS := 30000

## A finger (or the mouse) held this long still on a placed part has hold
## of it (docs/SIMPLE_MORE.md, rungs 3 and 4): let go, its sheet of more
## like it opens; dragged, it lifts with what stands on it. As long as a
## hold in the sheet of more.
const HOLD_MS := SimpleMore.HOLD_MS
## LDU a held part and what stands on it are drawn lifted, picked up.
const HOLD_LIFT := 6.0

## How far over the finger the ghost is aimed, in points: a fingertip
## hides what is under it, so the brick rides above it. A part taken off the
## model eases into it over the drag's first [constant RAMP] points, so it
## does not jump; a brick out of the tray is over the finger at once (walk
## 2). 56 points by the walks (WALKS.md); 0 aims at the fingertip.
var lift_points: float = 56.0
const RAMP := 40.0

var app: Node

## Where Main's notices strip goes while this is up, under the header.
var notices_slot: VBoxContainer
## Where Main's step bar stands while a set's version is up in Simple, under
## the header and over the notices (Main._steps_in_simple). The model's room
## starts under it, so the top of the model is not hidden behind the bar.
var steps_slot: VBoxContainer

var _k: float = 1.0
var _foot: PanelContainer
var _tray_tall: float = 0.0
## The tray a column down the right edge (SIDE_TRAY), not along the foot.
var _side: bool = false
## The groups' segments, every row's, in order; and each row's BwSegmented.
var _tabs: Array[Button] = []
var _segments: Array[BwSegmented] = []
## The group's parts' row, and its tiles and their pictures.
var _parts_row: Container
var _tiles: Array[Control] = []
var _pictures: Array[ThumbTile] = []
var _swatches: Array[Button] = []
## A swatch's side now, in points: [constant SWATCH], or less in the left
## panel, where every colour of the row and More share its two rows.
var _swatch_side: float = SWATCH
var _undo: Button
var _redo: Button
var _turn: Button
var _copy: Button
var _delete: Button
var _bin: Button
var _fit: Button
var _save: Button
var _share: Button
var _pill: PanelContainer
var _pill_words: Label
## The words, width and room the line was last made for ([method _lay_pill]).
var _pill_made: String = ""
## Whether the line as made fits between Fit and the buttons under it.
var _pill_room: bool = true
## Turn, Copy and Delete stand a row over Undo and Redo, where one row of
## them all is wider than the screen ([method _lay_out]).
var _acts_raised: bool = false

# -- a short window (simpleshort) ---------------------------------------------------
# A phone on its side, at any size of the interface: under the header, Fit,
# Save and Share's row, a set's step bar of strip, parts, words and five, a
# notice of words over buttons and Simple's line took all but a sliver of
# the model's height at 844 x 390 (sharetap2's pictures), and at 150% on 667
# x 375 the tray fell to the foot and took the rest. One rule on a window
# under SHORT_DOWN points tall: Save, Share and Fit stand in the header's
# row, the step bar is one line (StepsBar.SHORT_DOWN), a notice is a line of
# its words that opens to the whole of it, and what lies over the model's
# top stops at its middle; the tray stays down the side, its colours folded
# into one by the tabs where a row of them does not fit.

## A window shorter than this, in points, is a short one.
const SHORT_DOWN := 500.0
## Save, Share and Fit in the header's row ([method _lay_out]).
var _in_header: bool = false
## The colours folded into one swatch of the chosen one beside the tabs,
## which opens them all: a column too short for a row of them ([method _build]).
var _colours_folded: bool = false
## A notice on a short window: its title on a line, a fingertip tall, that
## opens to the whole notice with its buttons ([method _lay_notices]).
var _notice_line: Button
## The meta each notice of Main's strip carries its title in: the few words
## its folded line says of what it is about ("Model kept"), set where the
## notice is made or as what it says changes (RestoreNotice, SeatOffer, ...).
## The first words of its sentence said nothing ("The model you were
## working…", "The m" beside Undo and Redo at 375 x 667 and 150%); its
## title is the same on every phone, either way round, in every language,
## and fits every line the layer lays (noticeline).
const NOTICE_TITLE := &"notice_title"
## The notice opened from its line, until no notice shows.
var _notice_open: bool = false

# -- a phone held upright (uprightfit) ------------------------------------------------
# At 390 x 844 a set's steps up in Simple left the model 22-31% of the height
# between the header and the tray (simpleshort's measure): Save, Share and
# Fit's row (68 points), the bar of strip, parts, words and five (161), a
# notice of words over buttons (120-140) and Simple's line of three lines
# over Undo and Redo; at 130% and 150% the notice ran under the tray and
# Undo lay over Back and Next. One rule on every phone held upright: the
# model keeps at least half of what lies between the header and the tray.
# Over it, from the header down, one stack: the step bar as a line, a
# notice's line, Simple's line in what the model's half leaves; Undo and
# Redo alone at its foot. Where Save, Share and Fit's row on top of that
# would leave the model under half, the row stands over the model's top
# under the stack, as Undo and Redo stand over its foot; where even that
# leaves it under half, the tray's colours give way, two rows to one, then
# to one swatch by the tabs.

## Save, Share and Fit over the model's top, under the step bar and the
## words' line, not a row of their own under the header ([method _lay_out]).
var _row_under: bool = false
## The tray's colours on fewer rows than the width gives them, for the
## model's room on a phone held upright ([method _build]).
var _colours_given: int = 0
## Upright with the colours folded and still too short for the left edge's
## stack ([method _build]): Simple's own line gives way and Undo and Redo
## are a fingertip.
var _tight: bool = false
## Tight, with a notice shown ([method _lay_out]): its line takes the row
## under the step bar (or the header) that Save, Share and Fit stood in, and
## they stand a line lower until it goes. Beside Undo and Redo the line had
## 47 points for its words: "The m" (noticeline).
var _line_first: bool = false
## Tight and shorter still than the bar's line, a notice's line, the row and
## Undo and Redo ([method _build]): the notice's line beside Undo and Redo,
## its title to its last whole word that fits.
var _line_beside: bool = false
## The note the line says, and the label its words are read from.
var _notice_note: Control = null
var _notice_label: Label = null

## A press goes to the control the person saw under the finger. Simple's
## controls move when what is over them comes late: a set's step bar,
## worked out seconds after Simple opens on a loaded phone, came in over
## Save and Share and put them 160 points lower, and a tap on Share as it
## went landed on the bar and opened nothing (3 runs of 14 at 390 in
## WebKit, rel-m372; sharetap). So a press where a control stood until a
## moment before the finger came down, on no control that stood still
## there, is that control's: within [constant MOVED_SEEN_MS] of its new
## place first being drawn, a person's finger was already on its way.
const MOVED_SEEN_MS := 500
## How long a control's last place is kept after its move was drawn.
const MOVED_KEPT_MS := 10000
## The buttons of this layer, its step bar and its notices, by instance id:
## where each was when a frame was last drawn after a laying out
## ([method _note_moves]).
var _placed: Dictionary = {}
## Those that moved or came since, by instance id: {"from": its place
## before (an empty Rect2 for one that came), "shown": ticks of the first
## frame after its new place was drawn, -1 until then}.
var _moved: Dictionary = {}
## The control a press went to for having moved from under the finger,
## while that press's events and their lifts come in: the finger's touch
## (its index, -2 once lifted) and the left click Godot raises from it, or a
## mouse's (held or not); where the control was; the frame and ticks of the
## press.
var _routed: BaseButton = null
var _routed_touch: int = -2
var _routed_click: bool = false
var _routed_fired: bool = false
var _routed_from: Rect2 = Rect2()
var _routed_frame: int = 0
var _routed_at: int = 0
## Simple's Theme at the scale it was built at (SimpleLook.theme).
var _look: Theme
## What Simple left for Full with (left): its choice, its view and the
## model's edits; empty once Simple is back (entered).
var _left_with: Dictionary = {}
## Simple came back to its own view (entered): not framed again.
var _keep_view: bool = false
## The sheet of every part of a kind, or every colour (SimpleMore), and the
## More at the end of the parts row and of the colours.
var _more: SimpleMore
## The empty plate's offers and their runs (rungs 9 and 10): Start from a
## picture, Describe it while the person's own assistant is connected, Stop
## while a design runs, and Describe it's one field across the top.
var _start: SimpleStart
## Whether a run was under way when SimpleStart last changed.
var _start_was_busy: bool = false
var _from_picture: Button
var _describe: Button
var _stop_run: Button
var _ask: PanelContainer
var _ask_field: LineEdit
var _ask_go: Button
var _ask_shut: Button
var _ask_open: bool = false
## Where the offers were last laid, and their top and left edges (INF while
## none shows): the line rises over them where they meet.
var _offers_key: String = ""
var _offers_top: float = INF
var _offers_left: float = INF
var _more_parts: Button
var _more_colours: Button
## What the rows show now: the parts of the group shown, and the colours.
var _row: Array = []
var _row_colours: Array = []
var _group: int = 0
var _colour: int = 4
## The brick a tap on the tray chose: a tap on the model puts one there.
var _chosen: String = ""
## A finger's tap with a brick chosen shows its ghost where it would go and
## waits: a tap on the ghost puts it down, a tap elsewhere shows it there
## instead, a drag from it carries it. A finger hides where it lands, and
## aimed unseen the tapper's bricks went down a stud off 6 times in 9. A
## mouse's ghost follows the pointer, so its click puts one down at once.
var _ghost_shown: bool = false
## LDU round a shown ghost a tap still counts as on it: under half a stud, so
## a tap on the studs beside it shows it there.
const GHOST_SLACK := 8.0
## A finger that came down on the shown ghost, and the point that aimed it
## there (its foot on the screen) as the finger came down.
var _ghost_drag: bool = false
var _ghost_from: Vector2 = Vector2.ZERO
## The tile a press in the tray's gaps went to (_foot_input).
var _foot_tile: Control = null
## Each tile's picture: [part, colour] it was drawn in.
var _drawn_in: Dictionary = {}

# A brick dragged out of the tray (its tile's own input).
var _tray_part: String = ""
var _tray_from: Vector2 = Vector2.ZERO
var _tray_travel: float = 0.0
var _tray_dragging: bool = false

# The finger (or the mouse's left button) on the model.
var _finger: int = -1
var _mouse: bool = false
var _down: Vector2 = Vector2.ZERO
var _at: Vector2 = Vector2.ZERO
var _travel: float = 0.0
var _brick: int = 0
## A part Simple leaves alone that the press came down on.
var _left_one: int = 0
var _moving: bool = false
var _turning_view: bool = false
var _others: int = 0
var _hinted: bool = false
var _touches: Dictionary = {}
## Where each part a finger is moving stood when it was taken.
var _moved_from: Dictionary = {}
## When the finger on the model came down (ms), and the part it has hold
## of once it was held still ([constant HOLD_MS]): 0 for none. What a drag
## from the hold lifts (the part and what stands on it), and what was
## chosen before it, put back if the hold comes to nothing.
var _down_ms: int = 0
var _hold: int = 0
var _hold_stack: Array = []
var _hold_was: Array = []
## The move under way began from a hold: what it carried is chosen after.
var _hold_moving: bool = false
## The hold's lift was refused (a part on it Simple leaves as it is): the
## finger moves nothing until it is lifted. Such a part stands on the part
## held ([member _hold_alone]): no drag is offered.
var _lift_refused: bool = false
var _hold_alone: bool = false
## The placed part the open sheet of more like it swaps, 0 for none.
var _like: int = 0
## A part asked for to swap in that the library is still fetching.
var _swap_waits: String = ""
## The language the controls were made in: made again in another.
var _built_in: String = ""
## How many of a row's parts its tiles show before its More (as many as
## fit a fingertip each, three to six).
var _tile_count: int = 6
## In the frame, whether the parts shown are the group's whole list
## (_framed_parts) or its six while that list is put in order.
var _framed_whole: bool = false
var _rebuild_queued: bool = false

# A seat being drawn: brick id -> where it stands; how far over it it
# begins, LDU. A hold draws what it would lift picked up ([member
# _hold_drawn]) until it is let go of.
var _seating: Dictionary = {}
var _seat_from: int = 0
var _seat_ldu: float = SEAT_LDU
var _hold_drawn: bool = false

var _said: String = ""
var _said_until: int = 0
## Whether the line says why an act was refused ([method _say_why]).
var _why_held: bool = false
## The models told what Simple leaves alone, by their world's generation.
var _told_left: Dictionary = {}
## Simple's offer of Full while it shows ([method _offer_full]).
var _full_offer: BwToast = null
## Full's camera, put back as it was when Simple did not move it (left).
var _camera_was: Dictionary = {}
var _framed_pose: Array = []
## The world's generation Simple last framed (a big model's [signal
## ModelStore.shown] frames it before its open is over, as Full does).
var _framed_gen: int = -1
## The room the last framing fitted the model into ([method _room_now]),
## while the view is still where it put it; [] once the person moved it
## ([method _keep_framed]).
var _framed_room: Array = []
## The room as the frame before saw it: a room changed is framed for once it
## has held a frame, not while a laying out is half done.
var _room_was: Array = []
## The world's drawn shape ([method _shape]) and the world it is of
## ([method _world_now]); a big world's read a slice a frame meanwhile.
var _shape_key: Array = []
var _shape_kept: PackedVector3Array = PackedVector3Array()
var _shape_reading: bool = false
## The last framing was by the world's box, its shape still being read: it
## frames again by the shape once that is in ([method _keep_framed]).
var _framed_by_box: bool = false
## Simple's line of what a finger does next takes this band of the model's
## room, in the layer's units, whatever it says ([method _lay_pill]): as it
## is laid now, and as the window and the bars lay it (the empty plate's
## offers, which the person's first part takes away, aside).
var _band_now: Rect2 = Rect2()
var _band_rest: Rect2 = Rect2()

## Full's selection, set aside on the way in, of the world's generation it
## was made in; brought back on the way out unless something was chosen in
## Simple meanwhile ([member _chose_here]).
var _full_selection: Array = []
var _full_gen: int = -1
var _chose_here: bool = false
## Full's placing context, set aside on the way in ([method _set_full_aside])
## and put back on the way out; empty while Full's is in place.
var _full_context: Dictionary = {}
## What Full shows, set aside likewise ([method _set_view_aside]).
var _full_view: Dictionary = {}
## The model as it was when Simple came up: [generation, revision].
var _full_model: Array = []
## The part Simple's tray last put in hand, upright and unturned; "" when the
## hand is not the tray's ([method _take]).
var _tray_hand: String = ""
## The model as it was when the ghost was last aimed ([method _model_now]).
var _aimed_on: Array = []
## Simple's own changes to the selection, which are not a person's choice to
## hear of (_on_selection).
var _picking: bool = false
var _prune_queued: bool = false
## [method acts_on]'s answer, kept until the model or the selection changes.
var _acts: Array = []
var _acts_key: Array = []
## [method world_box] and [method _ground_rect]'s, likewise.
var _box_kept: AABB = AABB()
var _ground_kept: Rect2 = Rect2()
var _world_key: Array = []
## The brick a finger is moving: what is chosen once it is down (S6).
var _moving_brick: int = 0

## What a check reads of the last drop: where it was aimed, whether it
## went down, and the parts it put down or moved.
var last_drop: Dictionary = {}
## How many of each act there were.
var counts: Dictionary = {"put": 0, "moved": 0, "refused": 0, "cancelled": 0, "tapped": 0, "hints": 0,
	"selected": 0, "turned": 0, "copied": 0, "deleted": 0, "binned": 0, "painted": 0, "left_alone": 0,
	"view_turns": 0, "more_opened": 0, "from_more": 0, "held": 0, "like_opened": 0, "swapped": 0,
	"swap_refused": 0, "stack_lifted": 0, "lift_refused": 0}


## Light or dark changed for everything at once (BwTheme.set_dark): Simple's
## controls made again in the theme of the moment, as a change of language
## makes them.
func retheme() -> void:
	if _foot != null and not _rebuild_queued:
		_rebuild_queued = true
		_rebuild.call_deferred()


func _ready() -> void:
	name = "SimpleLayer"
	add_to_group(BwTheme.FOLLOWS)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	notices_slot = VBoxContainer.new()
	notices_slot.name = "simple_notices"
	notices_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(notices_slot)
	# The notices under the step bar as they come and go; the row of Fit,
	# Save and Share over both, never moved by them (_lay_out).
	notices_slot.resized.connect(_lay_out)
	# And as they go: a slot keeps the size it was given until it is laid
	# again, and the month's challenge put away left it 88 points tall and
	# empty over the plate at 390 x 844 and 130%, where covers() refused every
	# brick let go on the plate's top row, "over a button" (framefit3's drags,
	# pre261 too). The model is framed by what shows, so it lay there.
	notices_slot.minimum_size_changed.connect(_lay_out, CONNECT_DEFERRED)
	notices_slot.child_exiting_tree.connect(_notices_given_back)
	steps_slot = VBoxContainer.new()
	steps_slot.name = "simple_steps"
	steps_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(steps_slot)
	# The bar grows with a step's parts and goes when it is done with: the
	# notices kept under it each time.
	steps_slot.resized.connect(_lay_out)
	steps_slot.minimum_size_changed.connect(_lay_out, CONNECT_DEFERRED)
	# What either holds sorted again (a notice or a bar come, gone or grown):
	# its buttons' places noted, as a laying out notes them. A slot already as
	# tall as what came into it does not resize, so nothing laid out, and a
	# notice that came so was never noted where it stood: a bar come over it
	# then gave a press there to neither (uprightfit2's came case, ipadtap).
	notices_slot.sort_children.connect(_note_moves)
	steps_slot.sort_children.connect(_note_moves)
	var builder: Builder = DocumentManager.active_doc(app).builder
	if builder != null:
		_colour = builder.held_color if colour_row().has(builder.held_color) else FIRST_COLOUR
	# Its runs outlive the controls made again for a size or a language. Made
	# before them: Describe it's field, made with them, holds its draft
	# (simplestart6: made after, the field never joined the window and every
	# Simple opened printed a script error).
	_start = SimpleStart.new()
	_start.name = "simple_start"
	_start.app = app
	_start.layer = self
	add_child(_start)
	_start.changed.connect(_start_changed)
	_build()
	_more = SimpleMore.new()
	_more.layer = self
	_more.library = app.get("_library")
	_more.thumbnails = app.get("_thumbnails")
	add_child(_more)
	_more.build(_k)
	_more.visibility_changed.connect(func() -> void:
		_dress_more()
		# The notice's line goes while the sheet is up, and comes back.
		_lay_notices()
		# Shut, the sheet of more like a part swaps nothing more.
		if not _more.is_open():
			_like = 0
			_swap_waits = "")
	var library: PartLibrary = app.get("_library")
	if library != null:
		library.fetched.connect(_part_came)
	get_viewport().size_changed.connect(_rebuild, CONNECT_DEFERRED)
	# Save, Share and Fit in the header's row on a short window: laid again
	# as Simple | Full or Menu move.
	var phone: Node = app.get("_phone")
	if phone != null and phone.has_signal("header_moved"):
		phone.connect("header_moved", _lay_out, CONNECT_DEFERRED)
	_paint_swatches()
	var camera: CadCamera = app.get("_camera")
	if camera != null:
		camera.tapped_with.connect(_fingers_tapped)
		camera.double_tapped.connect(_double_tapped)
	var bar: ModelBar = app.get("_bar")
	if bar != null:
		bar.said.connect(_hear)
		# A new model begun in Simple is a sketch: on a small plate, framed.
		bar.started_new.connect(func() -> void:
			if _up():
				new_sketch())
		# Every open (the bar's, the store's list, a link, the connector's
		# open_model): the moment let go of, the model framed in Simple's
		# world and what it leaves alone said (S4). Connected after Main's,
		# so Simple's framing is the last.
		bar.opened.connect(func(_bricks: int) -> void:
			if _up():
				reset(_framed_gen != (DocumentManager.active_doc(app).world as BrickWorld).generation())
				_tell_left_alone())
	var store: ModelStore = DocumentManager.active_doc(app).store
	if store != null:
		# A big model on the screen before it is whole: framed then, as Full
		# frames it, and not again when its open is over.
		store.shown.connect(func() -> void:
			if _up():
				reset(true))
	if builder != null:
		builder.selection_changed.connect(_on_selection)
	set_process(true)


## Whether Simple's controls are the ones up (Main.use_controls): false from
## the moment the switch back to Full begins, so what it does on the way out
## is not taken for a choice made in Simple.
func _up() -> bool:
	return is_visible_in_tree() and StringName(app.call("controls_layer")) == &"simple"


## Whether Simple stands in the studio's frame (Main._frame): a desktop's
## width, the frame's top bar and its selection's bar Simple's too.
func _in_frame() -> bool:
	return app != null and app.get("_frame") != null


## Simple in the studio's frame of fixed zones on a desktop's width (studio2,
## docs/STUDIO_LAYOUT.md): its tray is the left panel's page, Turn, Copy,
## Delete and Fit are the tool bar's, Undo, Redo, Save and Share the app
## bar's, the empty plate's offers a line of the bell's list, and nothing of
## it is laid over the model.
func framed() -> bool:
	return _in_frame() and app.get("_phone") == null


## Simple on a touch screen (uxaudit3, item 9): the phone's top bar is
## Simple's, as the app bar is in the frame. Its Undo, Redo, Fit and Share
## and its unsaved dot (Save) run Simple's commands (PhoneShell._run_bar),
## and the phone's status line over the tray says Simple's words
## ([method status_words]). Simple's own Save, Share, Undo, Redo and Fit and
## its line, which floated over the model beside the bar's own yellow Share,
## are made for what reads them and never shown.
func _bar_owns() -> bool:
	return not framed() and app != null and app.get("_phone") != null


## Out of sight while the phone's bar is Simple's ([method _bar_owns]).
var _bar_hold: Control = null


func _into_bar() -> void:
	_bar_hold = Control.new()
	_bar_hold.name = "bar_hold"
	_bar_hold.visible = false
	_bar_hold.position = Vector2(-100000.0, -100000.0)
	_bar_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_hold)
	for floating: Control in [_fit, _save, _share, _undo, _redo, _pill]:
		if floating != null and floating.get_parent() == self:
			floating.reparent(_bar_hold, false)


## What the status line says in Simple (PhoneShell.status_words; the frame's
## status line, _tell_status): what was just said, else what a finger does
## now.
func status_words() -> String:
	return hint()


## Whether something just said is on the status line still: the phone keeps
## laying the line out until it is done (PhoneShell's rest).
func saying() -> bool:
	return Time.get_ticks_msec() < _said_until


## Where the phone's status line stands in Simple, [param tall] high: right
## over the tray along the foot, or along the screen's foot beside the tray
## down the side. The model's room ends over it ([method _model_foot]).
func strip_rect(tall: float) -> Rect2:
	var room: Vector2 = get_viewport().get_visible_rect().size
	var foot: float = room.y if _side else room.y - p(_tray_tall)
	if _strip_gives_way(tall):
		return Rect2(0.0, foot, 0.0, 0.0)
	return Rect2(0.0, foot - tall, _model_right(room), tall)


## The phone's status line's height while the bar is Simple's and it is
## shown, else none.
func _strip_tall() -> float:
	var phone: Node = app.get("_phone") if app != null else null
	if not _bar_owns() or phone == null:
		return 0.0
	var tall: float = float(phone.call("strip_height"))
	return 0.0 if _strip_gives_way(tall) else tall


## Whether the status line gives way, as Simple's own line did on a tight
## window (_tight): where, [param tall] high over the tray, it would leave
## the model under half of its height clear of a set's step bar and a
## notice over its top (simpleshort's rule: 844 x 390 at 150%, the model
## 171 points tall with it and 79 of them clear). Measured without the line
## either way, so its coming and going moves nothing it is measured by.
func _strip_gives_way(tall: float) -> bool:
	var room: Vector2 = get_viewport().get_visible_rect().size
	var foot: float = room.y if _side else room.y - p(_tray_tall)
	var view: float = foot - _header_foot() - tall
	var stack: float = 0.0
	for over: Control in [steps_slot, notices_slot, _notice_line]:
		if over != null and over.is_visible_in_tree() and (over == _notice_line or over.get_child_count() > 0):
			stack += over.size.y
	return view - stack < view * 0.5


## The model's zone in the frame: the room between the panels and the bars.
func _zone() -> Rect2:
	var view: Control = app.get("_over_model") if app != null else null
	return view.get_global_rect() if view != null and view.is_inside_tree() \
		else get_viewport().get_visible_rect()


## The tray's width in the frame, in points: the left panel's.
func _frame_across() -> float:
	var frame: Node = app.get("_frame")
	var left: Control = frame.get("left") as Control if frame != null else null
	var wide: float = left.size.x if left != null and left.size.x > 0.0 else 288.0
	return wide / maxf(_k, 0.001)


## Out of sight in the frame: what would float over the model.
var _frame_hold: Control = null


func _into_frame() -> void:
	_frame_hold = Control.new()
	_frame_hold.name = "frame_hold"
	_frame_hold.visible = false
	_frame_hold.position = Vector2(-100000.0, -100000.0)
	_frame_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame_hold)
	for floating: Control in [_fit, _pill, _from_picture, _describe, _stop_run, _bin]:
		if floating != null and floating.get_parent() == self:
			floating.reparent(_frame_hold, false)
	app.call("lend_simple_tray", _foot)


## The empty plate's offers, a line of the bell's list in the frame.
func _offers_to_bell() -> void:
	if _from_picture == null:
		return
	if _from_picture.visible or _describe.visible:
		# Describe it is the assistant's, and offered only with it on: the
		# line says only what the plate offers (12-06: AI quiet and opt-in).
		Notices.post("simple_start", tr("An empty plate: start from a picture, or describe what to build")
			if _describe.visible else tr("An empty plate: start from a picture"),
			tr("Start from a picture"), start_from_picture)
	else:
		Notices.drop("simple_start")


## [param control] drawn by Simple's theme as [param role].
func _dress(control: Control, role: StringName) -> void:
	control.theme = _look
	control.theme_type_variation = role


## What Simple does for [param command], a command of the registry: the same
## name and key as Full's. Its own acts on what it chose (Turn, Copy, Delete,
## its colours and parts), its Fit of its world, and Undo, Redo, Save and
## Share with the moment let go of first. False for one it leaves to Shell.
func run_command(command: String) -> bool:
	match command:
		"undo", "redo", "save", "share":
			_run(command)
		"rotate_held":
			# The brick in hand first, as R and Full's Turn have it: with a
			# brick still chosen on the tray after one was put down, Turn
			# turned the brick just put down (selected by the tap) and never
			# the next one, so the next could not be turned by a press
			# (firstbuild4's Simple house, part 3).
			if turns_in_hand():
				_turn_hand()
			else:
				turn_selected()
		_:
			return run_key(command)
	return true


## Whether Turn turns the brick in hand: a brick chosen on the tray, Full's
## hand in Simple, or a copy carried. The tool bar's Turn is lit for it too
## (StudioFrame.set_simple).
func turns_in_hand() -> bool:
	var builder: Builder = DocumentManager.active_doc(app).builder
	return builder != null and (builder.is_carrying() or not _held().is_empty())


## The brick in hand turned a quarter, as the registry's Turn turns it.
func _turn_hand() -> void:
	var verbs: EditVerbs = app.get("_verbs")
	if verbs == null:
		return
	await verbs.press("rotate")
	app.call("_refresh_preview")


func p(points: float) -> float:
	return points * _k


func _rebuild() -> void:
	_rebuild_queued = false
	# The tray lent to the frame's left panel goes with the rest.
	if _foot != null and is_instance_valid(_foot) and _foot.get_parent() != self:
		_foot.get_parent().remove_child(_foot)
		_foot.queue_free()
	for child: Node in get_children():
		if child == notices_slot or child == steps_slot or child == _more or child == _start or child == _ask \
:
			continue
		remove_child(child)
		child.queue_free()
	_tabs.clear()
	_segments.clear()
	_tiles.clear()
	_pictures.clear()
	_swatches.clear()
	_drawn_in.clear()
	var was: float = _k
	var language: String = _built_in
	_build()
	_paint_swatches()
	# A part chosen whose tile is no longer in the row shown (another tab,
	# a part dragged out of More onto another tab's row) is let go of: out of
	# sight, it was still put down by a tap meant to pick a brick, "Tap where
	# it goes" with no tile lit (appwalk3: a slope stood on a wall tapped on
	# Bricks).
	if not _chosen.is_empty() and not _row.has(_chosen):
		_unchoose()
	# Describe it's field outlives a change of size, so a phone's keyboard
	# coming up never takes the field it came up for; made again in a new
	# size of the interface or a new language, the hands still in it.
	if _ask != null:
		if was != _k or language != _built_in:
			var focused: bool = _ask_field.has_focus()
			remove_child(_ask)
			_ask.queue_free()
			_ask = null
			_build_ask()
			if focused:
				_ask_field.grab_focus()
		move_child(_ask, -1)
	if _more != null:
		# Over everything Simple draws over the model.
		move_child(_more, -1)
		# Made again in the theme of the moment too: light chosen, the sheet
		# kept the dark theme it was made in (pre261 as well).
		if was != _k or language != _built_in or _more.theme != _look:
			_more.build(_k)
		else:
			_more.lay_out()
		_dress_more()


## Another language chosen mid-session (Language.apply): every control made
## again in its words. Each was sized and placed by its English words at the
## start, and a change of language changes no size: German's Speichern ran
## under Teilen at the top left, and the tabs kept English widths.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _foot != null and not _rebuild_queued \
			and TranslationServer.get_locale() != _built_in:
		_rebuild_queued = true
		_rebuild.call_deferred()


func _build() -> void:
	_k = Phone.per_point(get_viewport())
	_look = SimpleLook.theme(BwTheme.dark, _k, Icons.density(self))
	_built_in = TranslationServer.get_locale()
	var room: Vector2 = get_viewport().get_visible_rect().size
	var across: float = room.x / maxf(_k, 0.001)
	# The colours and their More: one row wide, two on a phone, and as many
	# as fit a fingertip each; the rest are in More's sheet.
	var colour_rows: int = 1 if across >= ONE_ROW else 2
	# A phone on its side: a column down the right edge, where it holds two
	# rows of colours, or one, in the height under the header; along the
	# foot as before where not even one (150% on a small phone).
	_side = false
	_colours_folded = false
	var tab_lay := Vector2.ZERO
	if framed():
		# The left panel's page: its width, two rows of colours.
		_side = true
		across = _frame_across()
		tab_lay = _tab_fit(across - 2.0 * MARGIN)
		colour_rows = 2
	elif Phone.on() and not Phone.wide() and room.x > room.y:
		var down: float = (room.y - _header_foot()) / maxf(_k, 0.001)
		tab_lay = _tab_fit(SIDE_TRAY - 2.0 * MARGIN)
		var rest: float = _tray_rest(ceili(GROUPS.size() / tab_lay.y))
		if rest + SWATCH_ROW <= down:
			_side = true
			across = SIDE_TRAY
			colour_rows = 2 if rest + 2.0 * SWATCH_ROW <= down else 1
		elif rest <= down + 0.5:
			# Not even one row of colours over the tabs and the parts (150% on
			# a phone on its side: 199 points under the header at 844 x 390,
			# 189 at 667 x 375): the colours fold into one swatch of the chosen
			# colour by the tabs, which opens them all, and the tray stays
			# beside the model. Along the foot it took the model's whole height.
			_side = true
			across = SIDE_TRAY
			_colours_folded = true
	# The tray's room inside its margins, in points: at 150% a 390 phone is
	# 260 points across, and the six parts with their More (352), the seven
	# colours of a row (308) and the five tabs were wider than the screen.
	var inner: float = across - 2.0 * MARGIN
	# A phone held upright (uprightfit): the colours on as many rows as leave
	# the model half the height between the header and the tray with a set's
	# step bar's line and a notice's line over it (Save, Share and Fit then
	# stand over its top, _lay_out): two rows, then one, then one swatch of
	# the chosen colour by the tabs, which opens them all. 375 x 667 at 130%
	# and 150% left the model 168 and 100 points under two rows. Decided by
	# the window alone, so a set's bar coming or going never changes the tray.
	# And as many as leave the left edge room for its whole stack: the bar's
	# line, a notice's or Simple's line, Save, Share and Fit's row, and Undo
	# and Redo over the tray. Counted by the half alone, 390 x 844 at 150%
	# kept two rows and its 218 points put Save over Undo (the stack is 230).
	_colours_given = 0
	_tight = false
	_line_beside = false
	if not _side and _upright():
		var down: float = (room.y - _header_foot()) / maxf(_k, 0.001)
		var stack: float = Phone.TARGET + 6.0 / maxf(_k, 0.001) + Phone.TARGET
		var column: float = stack + MARGIN + 48.0 + MARGIN + BIG + MARGIN + 4.0
		var tab_rows_now: int = ceili(GROUPS.size() / _tab_fit(inner).y)
		var view: Callable = func(rows: int) -> float:
			return down - rows * SWATCH_ROW - _tray_rest(tab_rows_now)
		while colour_rows > 0 and (view.call(colour_rows) * 0.5 < stack or view.call(colour_rows) < column):
			colour_rows -= 1
			_colours_given += 1
		if colour_rows == 0:
			_colours_folded = true
			# Folded and still short of the stack (375 x 667 at 150%: 196 of
			# 230): Save, Share and Fit right under the bar, Undo and Redo a
			# fingertip at the foot, and Simple's own line gives way
			# (_lay_out, _lay_pill). The bar and the row are then 104 points
			# of the 196, the model the rest. A notice's line takes the row's
			# place and the row stands under it while it shows (_line_first):
			# the bar and the line are 92 points then, the model's half kept.
			_tight = view.call(0) < column
			# Where even that meets Undo and Redo, the line beside them.
			_line_beside = _tight and view.call(0) < stack + GAP + 48.0 + GAP + Phone.TARGET + GAP
	_row_colours = [] if _colours_folded else colour_row()
	var per_row: int = 1
	_swatch_side = SWATCH
	if _colours_folded:
		colour_rows = 0
	elif framed():
		# The left panel on a desk: every colour of the row and More on its
		# two rows, each swatch its share of the width, as small as a pointer
		# needs and no larger than a fingertip's. Six of 44 a row in its 288
		# left the twelfth, Black, off the row (lostfeat). A panel too narrow
		# even so takes a third row rather than lose a colour.
		per_row = ceili((_row_colours.size() + 1) / float(colour_rows))
		if inner / per_row < SWATCH_LEAST:
			per_row = maxi(2, floori(inner / SWATCH_LEAST))
		_swatch_side = clampf(floorf(inner / per_row), SWATCH_LEAST, SWATCH)
		colour_rows = ceili((_row_colours.size() + 1) / float(per_row))
	else:
		per_row = mini(ceili((_row_colours.size() + 1) / float(colour_rows)), maxi(2, floori(inner / SWATCH)))
		if per_row * colour_rows < _row_colours.size() + 1:
			_row_colours = _row_colours.slice(0, per_row * colour_rows - 1)
		colour_rows = ceili((_row_colours.size() + 1) / float(per_row))
	# The parts: as many as fit before the More, a fingertip each.
	_tile_count = clampi(floori((inner - 48.0) / (Phone.TARGET + GAP)), LEAST_TILES, 6)
	_row = row_parts(_group).slice(0, _tile_count)
	if not _side:
		# Folded, the colours' swatch stands at the tabs' last row's end.
		tab_lay = _tab_fit(inner - (SWATCH + GAP if _colours_folded else 0.0))
	var tab_rows: int = ceili(GROUPS.size() / tab_lay.y)

	# The tray: the sheet's ground (SimpleTray), MARGIN round its rows and
	# GAP over them, and its rows a GAP apart (SimpleColumn).
	_foot = PanelContainer.new()
	_foot.name = "simple_foot"
	_foot.mouse_filter = Control.MOUSE_FILTER_STOP
	_dress(_foot, &"SimpleTraySide" if _side else &"SimpleTray")
	_tray_tall = colour_rows * SWATCH_ROW + _tray_rest(tab_rows)
	var column := VBoxContainer.new()
	column.theme_type_variation = &"SimpleColumn"
	if framed():
		# Lent to the left panel (_into_frame): its container lays it out.
		_foot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	elif _side:
		# Down the right edge from the header to the screen's foot, what it
		# holds at its foot where the thumb rests: the parts lowest.
		_foot.anchor_left = 1.0
		_foot.anchor_right = 1.0
		_foot.anchor_top = 0.0
		_foot.anchor_bottom = 1.0
		_foot.offset_left = -p(SIDE_TRAY)
		_foot.offset_right = 0.0
		_foot.offset_top = _header_foot()
		_foot.offset_bottom = 0.0
		column.alignment = BoxContainer.ALIGNMENT_END
	else:
		_foot.anchor_left = 0.0
		_foot.anchor_right = 1.0
		_foot.anchor_top = 1.0
		_foot.anchor_bottom = 1.0
		_foot.offset_top = -p(_tray_tall)
		_foot.offset_bottom = 0.0
	_foot.gui_input.connect(_foot_input)
	add_child(_foot)
	_foot.add_child(column)

	# Colour first: the parts browser's swatch (SwatchButton) a fingertip
	# each, the colour a dot on it (PartsDock.swatch_icon), the chosen one
	# pressed (_paint_swatches).
	var strip := GridContainer.new()
	strip.columns = per_row
	strip.theme_type_variation = &"SimpleGrid"
	if not _colours_folded:
		column.add_child(strip)
	for code: int in _row_colours:
		var cell := CenterContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.custom_minimum_size.y = p(SWATCH_ROW)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		strip.add_child(cell)
		var swatch := _swatch("simple_colour_%d" % code, _colour_name(code))
		swatch.set_meta("colour", code)
		swatch.pressed.connect(_on_swatch.bind(code))
		cell.add_child(swatch)
		_swatches.append(swatch)
	# Every colour, at the row's end: a swatch, its picture the grid of more.
	var more_cell := CenterContainer.new()
	more_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	more_cell.custom_minimum_size.y = p(SWATCH_ROW)
	more_cell.mouse_filter = Control.MOUSE_FILTER_PASS
	if _colours_folded:
		strip.queue_free()
	else:
		strip.add_child(more_cell)
	_more_colours = _swatch("simple_colour_more", SimpleMore.title_of(SimpleMore.COLOUR_SHEET))
	_more_colours.icon = Icons.icon_for(Toolbar.TOOLS + "grid.svg", p(20), Icons.density(self))
	# Its picture the grid of more, tinted as an icon's is (IconButton): a
	# swatch draws its picture untinted, white, which a light tray lost.
	# Folded, it is a swatch of the chosen colour (_paint_well).
	if not _colours_folded:
		_more_colours.theme_type_variation = &"IconButton"
	_more_colours.pressed.connect(open_more.bind(SimpleMore.COLOUR_SHEET))
	more_cell.add_child(_more_colours)

	# In the studio's frame (studio3): the left panel filled as Full's is,
	# the kinds one row of Full's chips, then the group's parts as Full's
	# 3-across grid of tiles, filling the panel and scrolling.
	_segments.clear()
	if framed():
		_framed_kinds(column)
		var scroll := BwScroll.new()
		scroll.name = "simple_parts_scroll"
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(scroll)
		var grid := GridContainer.new()
		grid.columns = FRAMED_ACROSS
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.theme_type_variation = &"SimpleGrid"
		scroll.add_child(grid)
		_parts_row = grid
		_fill_parts_row()
	# The groups: the design system's segmented choice (BwSegmented), on as
	# many rows as their words need whole, a track a row; the group shown
	# chosen in its row's, none in the other's.
	var tab_column := VBoxContainer.new()
	tab_column.theme_type_variation = &"SimpleColumn"
	if not framed():
		column.add_child(tab_column)
	var per_tabs: int = int(tab_lay.y)
	var tabs: HBoxContainer = null
	for first: int in (range(0, GROUPS.size(), per_tabs) if not framed() else []):
		tabs = HBoxContainer.new()
		tabs.theme_type_variation = &"SimpleRow"
		tab_column.add_child(tabs)
		var words := PackedStringArray()
		var names := PackedStringArray()
		for n: int in range(first, mini(first + per_tabs, GROUPS.size())):
			words.append(str(GROUPS[n][0]))
			names.append("simple_group_%s" % str(GROUPS[n][0]).to_lower())
		var chosen: int = _group - first if _group >= first and _group < first + words.size() else -1
		var segmented: BwSegmented = BwSegmented.make(words, chosen, atr("Kind of part"))
		segmented.names = names
		segmented.theme = _look
		segmented.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(segmented)
		_segments.append(segmented)
		segmented.changed.connect(func(index: int) -> void: _on_group(first + index))
		for tab: Button in segmented.buttons():
			tab.focus_mode = Control.FOCUS_NONE
			tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tab.custom_minimum_size = Vector2(0.0, p(TAB))
			tab.clip_text = true
			tab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			# Its words at the size _tab_fit chose, rounded up as it measures
			# them (SimpleLook scales the role's points so): rounded, 12 were 11.9.
			tab.theme_type_variation = StringName("SimpleSegment%d" % roundi(tab_lay.x))
			_tabs.append(tab)
	# The colours folded: their More at the tabs' last row's end, drawn in the
	# chosen colour (_paint_well), the sheet of every colour a tap away.
	if _colours_folded and tabs != null:
		more_cell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		more_cell.custom_minimum_size = Vector2(p(SWATCH), p(TAB))
		tabs.add_child(more_cell)

	# The group's parts, pictured in the colour chosen.
	if not framed():
		_parts_row = HBoxContainer.new()
		_parts_row.theme_type_variation = &"SimpleRow"
		column.add_child(_parts_row)
		_fill_parts_row()

	# Over the model's foot: Undo and Redo by the thumb at the left, and a
	# selected brick's Turn, Copy and Delete at the right; while one is
	# carried, the bin in their place.
	_undo = _round("undo", "Undo", "undo", _big())
	_redo = _round("redo", "Redo", "redo", _big())
	# Rotate, the act's one name: the tool bar's and the phone's dock's.
	_turn = _round("turn", "Rotate", "rotate", ACT)
	_copy = _round("copy", "Copy", "duplicate", ACT)
	_delete = _round("delete", "Delete", "delete", ACT)
	_bin = _round("bin", "Drop here to delete", "delete", BIG + 12.0, &"SimpleBin")
	_fit = _round("fit", "Fit", "fit", 48.0)
	# Save and Share in the model's top left, across from Fit: Simple's
	# header has no File, no name and no toolbar, so a brick house built in
	# Simple could be neither kept under a name nor shown to anyone without
	# going back to Full (appwalk2, 2026-11-28, at 390, 820 and 1280).
	# Save asks a new model's name as File, Save does; Share is the studio's
	# own panel, over this layer.
	_save = _worded("save", "Save", "save")
	_share = _worded("share", "Share", "share")
	# Each the registry's command, as the top bar's and the selection's bar's
	# buttons are (run_command): one name, one key.
	for pair: Array in [[_save, "save"], [_share, "share"], [_undo, "undo"], [_redo, "redo"],
			[_turn, "rotate_held"], [_copy, "duplicate"], [_delete, "delete"], [_fit, "fit"]]:
		(pair[0] as Button).pressed.connect(run_command.bind(str(pair[1])))
	# Its Undo held is the History, Simple's only way to it: no new control.
	var undo: Button = _undo
	HoldOpens.attach(undo, func() -> void: app.call("toggle_history", undo))
	# Under the studio's frame the top bar's Undo, Redo, Save and Share are
	# Simple's (ModelBar.set_simple), and Turn, Copy and Delete stand by the
	# chosen brick in the selection's bar: made, for what reads them, never
	# shown.
	if _in_frame():
		for twice: Button in [_save, _share, _undo, _redo, _turn, _copy, _delete]:
			twice.visible = false
			twice.set_meta(&"in_frame", true)
	_bin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The empty plate's offers, by the tray where Turn, Copy and Delete stand
	# once something is chosen: shown only while the plate is empty and the
	# hand is, laid out and shown by _process.
	_from_picture = _worded("from_picture", "Start from a picture", "photo")
	_describe = _worded("describe", "Describe it", "comment")
	_stop_run = _worded("stop_run", "Stop", "close")
	_from_picture.pressed.connect(start_from_picture)
	_describe.pressed.connect(open_describe)
	_stop_run.pressed.connect(func() -> void: _start.stop())
	for offer: Button in [_from_picture, _describe, _stop_run]:
		offer.visible = false
	_offers_key = ""
	if _ask == null:
		_build_ask()

	# What a finger does now, over the buttons.
	_pill = PanelContainer.new()
	_pill_made = ""
	_pill.name = "simple_line"
	# The studio's note over the model (Toast): one way the app speaks there.
	_dress(_pill, &"SimpleLine")
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill_words = Label.new()
	_pill_words.theme_type_variation = &"SimpleLineText"
	_pill_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pill_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# As many lines as its words take, the line growing upward: cut at two
	# with an ellipsis, a 390 phone lost the end of Simple's note on what it
	# leaves as it is (Full changes them), in English and more so in de/fr/es.
	_pill_words.max_lines_visible = -1
	_pill_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.add_child(_pill_words)
	add_child(_pill)
	_build_notice_line()
	if _bar_owns():
		_into_bar()
	_lay_out()
	if framed():
		_into_frame()


## The kinds in the frame (studio3): the parts browser's own chips (its Chip
## role, its theme), the group shown lit; a press shows that group's parts.
## They wrap onto a second row where the panel is too narrow, as Full's do,
## never cut at its edge ("Sp…").
func _framed_kinds(column: VBoxContainer) -> void:
	var row := HFlowContainer.new()
	row.name = "simple_kinds"
	row.theme = DockLook.theme(BwTheme.dark)
	column.add_child(row)
	var group := ButtonGroup.new()
	for n: int in GROUPS.size():
		var chip := Button.new()
		chip.name = "simple_group_%s" % str(GROUPS[n][0]).to_lower()
		chip.theme_type_variation = &"Chip"
		chip.text = str(GROUPS[n][0])
		chip.toggle_mode = true
		chip.button_group = group
		chip.focus_mode = Control.FOCUS_ACCESSIBILITY
		chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		chip.set_pressed_no_signal(n == _group)
		chip.pressed.connect(_on_group.bind(n))
		row.add_child(chip)
		_tabs.append(chip)


## The group's parts in the frame: the most used of its kind, as many as
## FRAMED_PARTS, once Simple's sheet of more has put them in order (it
## does at its own pace, _ensure_order); its own six till then.
func _framed_parts() -> Array:
	if _more != null and SimpleMore.ordered():
		_framed_whole = true
		return Array(_more.parts_of(_group)).slice(0, FRAMED_PARTS)
	if _more != null:
		_more.call("_ensure_order")
	_framed_whole = false
	return row_parts(_group)


## A tile's side in the frame: a third of the left panel, as Full's tiles.
func _framed_side() -> float:
	var room: float = _frame_across() * _k - p(MARGIN) * 2.0 - p(GAP) * float(FRAMED_ACROSS - 1)
	return floorf(maxf(room / float(FRAMED_ACROSS), p(TILE)))


## The group's parts in [member _parts_row]: each the parts browser's tile
## (PartsDock's: a CardButton round a ThumbTile, which stands the part's
## sketch in until its picture fades in), big and wordless in Simple, the
## part's name its tooltip and what a reader hears; then the row's More.
## Made again alone when another group is chosen, the tray around it kept.
func _fill_parts_row() -> void:
	for child: Node in _parts_row.get_children():
		_parts_row.remove_child(child)
		child.queue_free()
	_tiles.clear()
	_pictures.clear()
	_drawn_in.clear()
	_row = _framed_parts() if framed() else row_parts(_group).slice(0, _tile_count)
	# In the frame each tile as Full's: a third of the panel, square.
	var side: float = _framed_side() if framed() else p(TILE)
	for n: int in _row.size():
		var part: String = _row[n]
		var tile := Button.new()
		tile.name = "simple_brick_%s" % part
		tile.theme_type_variation = &"CardButton"
		tile.toggle_mode = true
		tile.focus_mode = Control.FOCUS_NONE
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(p(Phone.TARGET), side)
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		tile.accessibility_name = _part_name(part)
		tile.tooltip_text = tile.accessibility_name
		tile.set_meta("part", part)
		# Its presses are Simple's (a tap chooses, a drag carries): taken
		# before the button's own, which would toggle it (_dress_tiles does).
		tile.gui_input.connect(_tile_input.bind(tile, part))
		var picture := ThumbTile.new(part, _colour)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# As tall as it was, and as wide as the tile it is given: a picture
		# 50 points wide held each tile at 58, and six of them with the row's
		# More (48) were 426 points, past a 390-point phone's edge.
		tile.add_child(picture)
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE,
			ceili(p(7.0)))
		ThumbTile.sketch_for(picture, app.get("_thumbnails"))
		_parts_row.add_child(tile)
		_tiles.append(tile)
		_pictures.append(picture)
	# Every part of the kind, at the row's end: narrower than a part, its
	# picture the grid of more and its word under it, a tile as the parts are.
	# Its picture over its word, laid out by itself (BwToolButton, lookrules2).
	var more_parts := BwToolButton.new()
	_more_parts = more_parts
	_more_parts.name = "simple_more_%s" % str(GROUPS[_group][0]).to_lower()
	_more_parts.theme_type_variation = &"CardButton"
	_more_parts.toggle_mode = true
	_more_parts.focus_mode = Control.FOCUS_NONE
	_more_parts.custom_minimum_size = Vector2(p(48), side)
	if framed():
		_more_parts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_more_parts.accessibility_name = SimpleMore.title_of(_group)
	_more_parts.tooltip_text = _more_parts.accessibility_name
	# Drawn in the language shown, as every button's own words are: set as
	# atr's German it stayed Mehr in English.
	more_parts.word = "More"
	more_parts.picture = Icons.icon_for(Toolbar.TOOLS + "grid.svg", p(20), Icons.density(self))
	_more_parts.pressed.connect(func() -> void: open_more(_group))
	_parts_row.add_child(_more_parts)
	_dress_tiles()
	_dress_more()
	_picture_tiles()


## A colour's swatch in the tray, or its More: the parts browser's
## (SwatchButton), a fingertip across, chosen when pressed.
func _swatch(called: String, said: String) -> Button:
	var swatch := Button.new()
	swatch.name = called
	swatch.theme_type_variation = &"SwatchButton"
	swatch.toggle_mode = true
	swatch.custom_minimum_size = Vector2(p(_swatch_side), p(_swatch_side))
	swatch.focus_mode = Control.FOCUS_NONE
	swatch.accessibility_name = said
	swatch.tooltip_text = said
	swatch.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	swatch.expand_icon = false
	return swatch


## The room the kinds' track keeps at each side of its segments, in units
## (none over and under them: each is a fingertip tall, SimpleLook).
func _track_pad() -> float:
	var track: StyleBox = _look.get_stylebox(&"panel", &"SegmentedTrack") if _look != null else null
	return track.get_margin(SIDE_LEFT) if track != null else 0.0


## A notice's line on a short window ([member _notice_line]): the notices'
## own strip, a fingertip tall, the notice's title on one line before Show,
## the whole of it a button that opens the notice. Never a word cut: a title
## too long for the room (only beside Undo and Redo) ends at its last whole
## word that fits, with an ellipsis.
func _build_notice_line() -> void:
	_notice_note = null
	_notice_label = null
	_notice_line = Button.new()
	_notice_line.name = "simple_notice_line"
	_notice_line.focus_mode = Control.FOCUS_NONE
	_notice_line.visible = false
	_notice_line.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_notice_line.clip_text = true
	_notice_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_notice_line.add_theme_font_size_override("font_size", ceili(p(14)))
	# The theme's colours of the moment (a turn rebuilds Simple): the strip's
	# ground, the ink, the accent's edge down its side and Show in the link
	# colour. It was cream words on a dark bar, dark in light (themefaces).
	var ink: Color = BwTokens.colour("ink", BwTheme.dark)
	for item: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		_notice_line.add_theme_color_override(item, ink)
	add_child(_notice_line)
	var opens := Label.new()
	opens.name = "show"
	opens.text = "Show"
	opens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opens.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	opens.add_theme_font_size_override("font_size", ceili(p(14)))
	opens.add_theme_color_override("font_color", BwTokens.colour("focus", BwTheme.dark))
	_notice_line.add_child(opens)
	var opens_across: float = opens.get_combined_minimum_size().x
	opens.anchor_left = 1.0
	opens.anchor_right = 1.0
	opens.anchor_bottom = 1.0
	opens.offset_left = -opens_across - p(12)
	opens.offset_right = -p(12)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var face := StyleBoxFlat.new()
		face.bg_color = BwTokens.colour("panel_hi" if state.contains("pressed") else "panel", BwTheme.dark)
		face.border_color = BwTokens.colour("accent_edge", BwTheme.dark)
		face.border_width_bottom = maxi(1, roundi(p(1)))
		face.border_width_left = maxi(2, roundi(p(3)))
		face.content_margin_left = p(12)
		face.content_margin_right = p(12) + opens_across + p(12)
		_notice_line.add_theme_stylebox_override(state, face)
	# Opened, the notice is laid again: as wide as the window (_lay_out).
	_notice_line.pressed.connect(func() -> void:
		_notice_open = true
		_lay_out())


## How the tabs fit [param inner] points: (their words' size in points, how
## many a row). The largest of [constant TAB_FONTS] at which every tab's word,
## in the language shown, fits whole in its share of one row; or of two rows,
## when no size does. Each tab's share is the same: the row's, less its gaps.
func _tab_fit(inner: float) -> Vector2:
	# The segment's own type (SegmentedInTrack's), in a track that keeps its
	# room round them (BwSegmented).
	var font: Font = _look.get_font("font", "SegmentedInTrack") if _look != null \
		else get_theme_font("font", "Button")
	var count: int = GROUPS.size()
	for rows: int in [1, 2]:
		var per_row: int = ceili(count / float(rows))
		var share: float = (inner - 2.0 * _track_pad() / maxf(_k, 0.001)) / per_row
		for size: float in TAB_FONTS:
			var widest: float = 0.0
			for group: Array in GROUPS:
				widest = maxf(widest, font.get_string_size(atr(str(group[0])), HORIZONTAL_ALIGNMENT_LEFT, -1,
					ceili(p(size))).x / maxf(_k, 0.001))
			# Its face's margins (4 a side) and a point of slack.
			if widest + 10.0 <= share:
				return Vector2(size, per_row)
	return Vector2(TAB_FONTS[-1], ceili(count / 2.0))


## A round button over the model, [param size] points across, its icon
## the toolbar's, its name for the page simple_[param what].
func _round(what: String, said: String, icon: String, size: float, role: StringName = &"SimpleRound") -> Button:
	var button := Button.new()
	button.name = "simple_" + what
	button.accessibility_name = said
	button.tooltip_text = said
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(p(size), p(size))
	button.size = Vector2(p(size), p(size))
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.icon = Icons.icon_for(Toolbar.TOOLS + icon + ".svg", p(size * 0.5), Icons.density(self))
	# The floating bars' family, drawn by the theme (SimpleRound, SimpleBin).
	_dress(button, role)
	add_child(button)
	return button


## A button over the model with its picture and its word, a fingertip tall,
## as round at its ends as Fit is: Save and Share, which a newcomer looks
## for by name. Its name for the page simple_[param what].
func _worded(what: String, said: String, icon: String) -> Button:
	var button: Button = _round(what, said, icon, 48.0, &"SimpleWorded")
	button.text = said
	button.set_meta("word", said)
	button.tooltip_text = ""
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(p(48.0), p(48.0))
	button.size = button.get_combined_minimum_size()
	return button


## The round buttons and the line placed over the model's foot, Fit under
## the header, the notices under the header.
func _lay_out() -> void:
	if _undo == null or _foot == null:
		return
	var room: Vector2 = get_viewport().get_visible_rect().size
	var top: float = _header_foot()
	# Over the model's own room: beside the tray down a phone's side.
	var model_right: float = _model_right(room)
	# Fit, Save and Share first, a row under the header that nothing above it
	# moves; then a set's step bar, then the notices. What comes and goes
	# under the row moves none of it: the step bar, worked out seconds after
	# Simple opens on a loaded phone, once came in over the row and put Save
	# and Share 160 points lower under a finger on its way to Share (sharetap).
	# On a short window the row is the header's: after Simple | Full, where
	# nothing of the header's own stands in Simple (_lay_in_header).
	var short: bool = _short()
	# The phone's bar Simple's (_bar_owns): no row of Simple's own under the
	# header, as where the row is the header's.
	_in_header = _bar_owns() or (short and _lay_in_header())
	# Upright with a set's steps up, where the row first would leave the model
	# under half (uprightfit): the bar under the header, the words' line under
	# it, and the row over the model's top under both.
	var upright: bool = _upright()
	_row_under = not _in_header and upright and _bar_shown() and _row_crowds(room)
	# The bar a line on a phone held upright (StepsBar reads its holder's meta).
	if bool(steps_slot.get_meta(&"one_line", false)) != upright:
		steps_slot.set_meta(&"one_line", upright)
		steps_slot.set_meta(&"across", -1.0)
	# Tight with a notice shown, folded or opened (noticeline): its line in
	# the row under the bar, or under the header, and the row a line lower,
	# Undo and Redo where they were. Opening it moves nothing more.
	_line_first = _tight and not _line_beside and not _in_header and _notice_shown()
	if not _in_header:
		var row_top: float = top + p(12.0)
		if _row_under:
			# Under the bar, a line's room left between them for a notice's line
			# or Simple's. Tight, none (Simple's gives way) but while a notice's
			# line stands there, the row a gap under it.
			var under: float = p(Phone.TARGET) + p(MARGIN)
			if _tight:
				under = p(Phone.TARGET) + p(GAP) if _line_first else p(MARGIN)
			row_top = top + steps_slot.get_combined_minimum_size().y + under
		elif _line_first:
			row_top = top + p(Phone.TARGET) + p(GAP)
		_fit.position = Vector2(model_right - p(12.0) - p(48.0), row_top)
		# Save and Share with their words where both fit before Fit, in the
		# language shown; Share's picture alone where they do not, then Save's too.
		_lay_words(_fit.position.x - p(12.0) - p(MARGIN))
		_save.position = Vector2(p(12.0), _fit.position.y)
		_share.position = Vector2(_save.position.x + _save.size.x + p(MARGIN), _fit.position.y)
	# Describe it's field next, under the row or in it: the bar and the
	# notices come under it too, never over it (_row_foot).
	_lay_ask()
	# Where Undo and Redo stand up the left side (a tablet's, a desktop's, a
	# phone on its side), the bar leaves their column: on a phone on its side
	# the bar of five with its parts came down past the middle, over both.
	var side_column: bool = room.x / maxf(_k, 0.001) >= ONE_ROW
	# None while they are the phone's bar's (_bar_owns).
	var bar_left: float = p(MARGIN + 4.0) + p(BIG) + p(MARGIN) if side_column and not _bar_owns() else 0.0
	var slot_at := Vector2(bar_left, top if _row_under else _row_foot())
	var slot_across: float = model_right - bar_left
	if framed():
		# Across the model's zone's top, under the tool bar. Set once: set
		# twice, each a resize, it laid out again without end.
		var zone: Rect2 = _zone()
		slot_at = zone.position
		slot_across = zone.size.x
	steps_slot.position = slot_at
	steps_slot.size = Vector2(slot_across, 0.0)
	# The bar told its room: the slot grows to the bar's least width, and at
	# 667 x 375 and 150% a bar fitted wider kept it so, More under the tray.
	var across: float = model_right - bar_left
	if not is_equal_approx(float(steps_slot.get_meta("across", -1.0)), across):
		steps_slot.set_meta("across", across)
		for bar: Node in steps_slot.get_children():
			if bar is StepsBar:
				(bar as StepsBar).fit_room.call_deferred()
	# A short window's notices leave Undo and Redo's column too: across it,
	# at 932 x 430 a notice of three lines came down over Redo.
	var notices_left: float = bar_left if short else 0.0
	# A short window's notice the person opened from its line is the window's
	# width, over the tray a moment: beside it, 213 points across at 667 x 375
	# and 150%, its words ran so many lines that Got it fell off the screen.
	var phone: bool = _phone()
	var notices_right: float = room.x - p(MARGIN) if phone and _notice_open else model_right
	_notices_across = notices_right - notices_left
	var notices_top: float = steps_slot.position.y + steps_slot.size.y
	if _line_first and not _row_under:
		# Tight with no bar: under the header, where the row stood.
		notices_top = top
	if _line_beside and not _notice_open:
		# Shorter than tight takes: a notice's line at the model's foot right
		# of Undo and Redo, level with them. Under the bar it pushed Save,
		# Share and Fit down over them. Its width set before the words are
		# fitted to it: fitted to the wider one, the slot grew past the width
		# given, its resize laid out again and that narrowed it, over and
		# over until the stack ran out (simpleshort_probe, 375 x 667).
		notices_left = p(MARGIN + 4.0) + 2.0 * p(_big()) + 2.0 * p(MARGIN)
		_notices_across = model_right - p(MARGIN + 4.0) - notices_left
		notices_top = _model_foot(room) - p(GAP) - p(Phone.TARGET)
	_fit_notices()
	if phone and _notice_open:
		# And all of it in the window: lifted over the bar where it is taller
		# than the room under it (it lays again as it grows: resized).
		notices_top = maxf(0.0, minf(notices_top,
			room.y - p(MARGIN) - notices_slot.get_combined_minimum_size().y))
	notices_slot.position = Vector2(notices_left, notices_top)
	notices_slot.size = Vector2(_notices_across, 0.0)
	_lay_notices()
	var foot: float = _model_foot(room)
	# Tight, a fingertip at the foot, the model's half over them (_tight).
	var y: float = foot - (p(GAP) if _tight else p(MARGIN + 4.0)) - p(_big())
	if side_column:
		# Wide, a tablet's: Undo over Redo up the left side, at the middle of
		# the model's height where a thumb holding it rests (Procreate's side
		# bar). In the corner over a tray the width of the screen, the three
		# newcomers' look along the colours and parts nearer them never
		# reached it at 820 x 1180.
		var middle: float = (top + foot) * 0.5
		_undo.position = Vector2(p(MARGIN + 4.0), middle - p(BIG) - p(MARGIN) * 0.5)
		_redo.position = Vector2(p(MARGIN + 4.0), middle + p(MARGIN) * 0.5)
	else:
		_undo.position = Vector2(p(MARGIN + 4.0), y)
		_redo.position = Vector2(p(MARGIN + 4.0) + p(_big()) + p(MARGIN), y)
	var act_y: float = foot - p(MARGIN + 4.0) - p(ACT) - (p(BIG) - p(ACT)) * 0.5
	# Turn, Copy and Delete a row up where they would meet Redo: at 150% a
	# 390 phone is 260 points across, and the two rows were 336.
	var acts_from: float = model_right - p(MARGIN + 4.0) - 3.0 * p(ACT) - 2.0 * p(MARGIN)
	_acts_raised = room.x / maxf(_k, 0.001) < ONE_ROW and _redo.position.x + p(_big()) + p(MARGIN) > acts_from \
		and not _bar_owns()
	if _acts_raised:
		act_y = y - p(MARGIN) - p(ACT)
	var right: float = model_right - p(MARGIN + 4.0)
	for button: Button in [_delete, _copy, _turn]:
		right -= p(ACT)
		button.position = Vector2(right, act_y)
		right -= p(MARGIN)
	_bin.position = Vector2(model_right - p(MARGIN + 4.0) - p(BIG + 12.0), foot - p(MARGIN + 4.0) - p(BIG + 12.0))
	_lay_offers(true)
	if _more != null and _more.is_open():
		_more.lay_out()
	_note_moves()


## The room the notices have across (_lay_out): the model's, right of Undo
## and Redo's column on a short window.
var _notices_across: float = 0.0
## The room the notices were last fitted to (_fit_notices).
var _notices_fitted: float = -1.0
## A notice's words' own least width, as Main made it, kept on the label.
const OWN_LEAST := &"simple_own_least"


## The notices Main lends this layer fitted to its room. A note's words over
## its buttons are as wide as the window less 56 points
## (Main._words_over_buttons): beside a phone's tray on its side they ran
## under the tray and took the slot with them, Got it off the screen
## (simpleshort's pictures). Each wrapping label is as wide as Main made it or
## the room, whichever is less, as the room changes (an opened notice is the
## window's width: taken in to the room beside the tray and kept so, it ran
## off the window's foot), and Main's own again when the strip goes back.
func _fit_notices() -> void:
	var strip: Control = app.get("_notices") as Control if app != null else null
	if strip == null or strip.get_parent() != notices_slot or _notices_across <= 0.0:
		return
	if is_equal_approx(_notices_fitted, _notices_across) \
			and strip.get_combined_minimum_size().x <= _notices_across + 0.5:
		return
	_notices_fitted = _notices_across
	var inner: float = maxf(p(Phone.TARGET), _notices_across - p(56.0))
	for found: Node in strip.find_children("*", "Label", true, false):
		var label := found as Label
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			continue
		if not label.has_meta(OWN_LEAST):
			label.set_meta(OWN_LEAST, label.custom_minimum_size.x)
		var want: float = minf(float(label.get_meta(OWN_LEAST)), inner)
		if not is_equal_approx(label.custom_minimum_size.x, want):
			label.custom_minimum_size.x = want


## Main's strip taken back (Full): its words as wide as Main made them.
func _notices_given_back(strip: Node) -> void:
	_notices_fitted = -1.0
	for found: Node in strip.find_children("*", "Label", true, false):
		var label := found as Label
		if label.has_meta(OWN_LEAST):
			label.custom_minimum_size.x = float(label.get_meta(OWN_LEAST))
			label.remove_meta(OWN_LEAST)


## Whether Main's strip of notices is lent to this layer and shows.
func _notice_shown() -> bool:
	var strip: Control = app.get("_notices") as Control if app != null else null
	return strip != null and strip.get_parent() == notices_slot and strip.visible


## The notices Main lends this layer on a short window: folded to a line
## of the first shown note's title ([member _notice_line], [constant
## NOTICE_TITLE]) where the notices' slot is, the slot itself put away,
## until the line is pressed; then the notices whole, words over buttons,
## until none shows. As words over buttons a notice took 87 to 120 points
## of the model's 189 to 369 under the header (simpleshort's pictures).
## Elsewhere the slot as it was.
func _lay_notices() -> void:
	if _notice_line == null or notices_slot == null:
		return
	_fit_notices()
	var strip: Control = app.get("_notices") as Control if app != null else null
	var shown: bool = _notice_shown()
	if not shown and _notice_open:
		# Gone: the slot back to the model's width.
		_notice_open = false
		_lay_out.call_deferred()
	# Tight, a notice come or gone takes the row under the bar or gives it back
	# (_line_first): laid out again at once, before a frame shows the line on
	# the row. _lay_out lays the notices with it, its _line_first this one.
	if _tight and not _line_beside and not _in_header and shown != _line_first:
		_lay_out()
		return
	# On every phone, upright too (uprightfit): words over buttons took 120 to
	# 140 points of the 218 to 547 a set's steps left the model at 390 x 844,
	# and at 130% and 150% ran under the tray.
	var fold: bool = shown and _phone() and not _notice_open
	if notices_slot.visible == fold:
		notices_slot.visible = not fold
	# Opened over the tray, drawn over it and first to a finger; else under
	# everything, as it was.
	var over: int = get_child_count() - 1 if _notice_open and _phone() else 0
	if notices_slot.get_index() != over:
		move_child(notices_slot, over)
	var note: Control = null
	# Not while More's sheet is up over it: the sheet hid all of it but its
	# ends, which stood out past the sheet's sides beside its search
	# (phonewalk2: "simple_more_search under simple_notice_line", 2 of 6).
	if fold and not (_more != null and _more.is_open()):
		# The offers that ask (ReloadOffer, SeatOffer, UpdateOffer) are no
		# line in the strip: they are plain nodes there, never shown.
		for child: Node in strip.get_child(0).get_children():
			if child is Control and (child as Control).visible:
				note = child as Control
				break
	if note == null:
		_notice_note = null
		_notice_label = null
		if _notice_line.visible:
			_notice_line.visible = false
		return
	if note != _notice_note or _notice_label == null or not is_instance_valid(_notice_label):
		_notice_note = note
		_notice_label = null
		for found: Node in note.find_children("*", "Label", true, false):
			var label := found as Label
			if label.visible and not label.text.strip_edges().is_empty():
				_notice_label = label
				break
	# Its title; a notice made without one says its words, to the last whole
	# word that fits (the line's overrun), and simpleshort_probe fails on it.
	var said: String = notice_title(note)
	if said.is_empty():
		said = _notice_label.text.replace("\n", " ") if _notice_label != null else ""
	if _notice_line.text != said:
		_notice_line.text = said
		_notice_line.accessibility_name = said
		_notice_line.accessibility_description = atr("Show the whole notice")
	var rect := Rect2(notices_slot.position, Vector2(_notices_across, p(Phone.TARGET)))
	if _notice_line.position != rect.position or _notice_line.size != rect.size:
		_notice_line.position = rect.position
		_notice_line.size = rect.size
	if not _notice_line.visible:
		_notice_line.visible = true


## The title [param note] carries for its folded line ([constant
## NOTICE_TITLE]): its own, or for a holder of several (the row of chips a
## touch screen gathers the challenge's line and the assistant's offer in),
## that of the first of them shown in it. "" for none.
static func notice_title(note: Control) -> String:
	if note == null:
		return ""
	if note.has_meta(NOTICE_TITLE):
		return str(note.get_meta(NOTICE_TITLE))
	for found: Node in note.find_children("*", "Control", true, false):
		if not found.has_meta(NOTICE_TITLE):
			continue
		# Shown inside the note: the strip itself is put away while folded.
		var at: Node = found
		while at != note and at is CanvasItem and (at as CanvasItem).visible:
			at = at.get_parent()
		if at == note:
			return str(found.get_meta(NOTICE_TITLE))
	return ""


## What this laying out moved or brought, against the places last drawn
## ([member _placed]): each button of the layer, its step bar and its
## notices, whose place changed or that came ([member _moved]), for a press
## that lands where it was. Then the places are taken again as the next frame
## is drawn ([method _take_drawn]).
##
## Only a drawn place is one a control stood at. Opening a notice lays the
## layer out twice before a frame is drawn: first with the notice's buttons
## where its strip last sorted them (for the size before, its slot already
## moved), then, its containers sorted at the new width, where they are
## drawn. The first, never seen, was kept as where Report this stood, under
## where Got it is drawn, and a tap on Got it within half a second went to
## Report this (uprightfit2, simpleshort_probe at 390 x 844, 130% and 150%).
func _note_moves() -> void:
	_note_against(_places())
	_take_at_draw()


## Where each shown button of the layer is now: {instance id: its rect}.
func _places() -> Dictionary:
	var now: Dictionary = {}
	for button: BaseButton in _placed_buttons():
		if button.is_visible_in_tree():
			now[button.get_instance_id()] = button.get_global_rect()
	return now


## [param now]'s places against those last drawn: a move noted from the
## drawn place, once until it is drawn; one laid back where it was drawn
## before any frame showed it elsewhere is no move.
func _note_against(now: Dictionary) -> void:
	for id: int in now:
		var rect: Rect2 = now[id]
		var was: Variant = _placed.get(id)
		var pending: Variant = _moved.get(id)
		var unseen: bool = pending != null and int((pending as Dictionary)["shown"]) < 0
		if was != null and (was as Rect2).is_equal_approx(rect):
			if unseen:
				_moved.erase(id)
			continue
		var from: Rect2 = was if was != null else Rect2()
		if unseen and ((pending as Dictionary)["from"] as Rect2).is_equal_approx(from):
			continue
		_moved[id] = {"from": from, "shown": -1, "drawn": _frames_drawn(), "at": Time.get_ticks_msec()}


## Whether the places are to be taken as the next frame is drawn.
var _taking: bool = false


func _take_at_draw() -> void:
	if _taking or not is_inside_tree():
		return
	_taking = true
	_drawing().connect(_take_drawn, CONNECT_ONE_SHOT)


## The places as this frame is drawn, every container sorted: noted against
## the last drawn, then kept as the drawn ones. Taken again at the next frame
## while they still change (a sort that wants another).
func _take_drawn() -> void:
	_taking = false
	if not is_inside_tree():
		return
	var now: Dictionary = _places() if is_visible_in_tree() else {}
	_note_against(now)
	var changed: bool = now != _placed
	_placed = now
	if changed:
		_take_at_draw()


## Emitted as a frame is about to be drawn; headless, where none is, as a
## frame begins (_frames_drawn counts frames gone by there).
static func _drawing() -> Signal:
	if DisplayServer.get_name() == "headless":
		return (Engine.get_main_loop() as SceneTree).process_frame
	return RenderingServer.frame_pre_draw


## Each move's new place first drawn: stamped in the first frame after a
## frame was drawn since the move. Not the frame after the move: a resting
## app goes on with frames it does not draw, and in the misses the step bar
## came in over Share in a frame not drawn until after the tap, 1.5 s on.
func _stamp_moves() -> void:
	var now: int = Time.get_ticks_msec()
	var drawn: int = _frames_drawn()
	for id: int in _moved.keys():
		var move: Dictionary = _moved[id]
		if int(move["shown"]) < 0 and drawn > int(move["drawn"]):
			move["shown"] = now
			var moved: Control = instance_from_id(id) as Control
			if moved != null and (move["from"] as Rect2).has_area():
				Wake.trace("TRACE moved %s from %s to %s" % [moved.name, _rect_said(move["from"]),
					_rect_said(moved.get_global_rect())])
		elif now - int(move["at"]) > MOVED_KEPT_MS and (int(move["shown"]) < 0
				or now - int(move["shown"]) > MOVED_KEPT_MS):
			_moved.erase(id)


## Frames drawn so far; headless, where nothing is drawn, frames gone by.
static func _frames_drawn() -> int:
	return Engine.get_process_frames() if DisplayServer.get_name() == "headless" else Engine.get_frames_drawn()


## The buttons a laying out can move: the round ones over the model, the
## empty plate's offers, and those of the step bar and the notices.
func _placed_buttons() -> Array[BaseButton]:
	var found: Array[BaseButton] = [_undo, _redo, _turn, _copy, _delete, _bin, _fit, _save, _share,
		_from_picture, _describe, _stop_run, _notice_line]
	for slot: Control in [steps_slot, notices_slot]:
		if slot != null:
			for node: Node in slot.find_children("*", "BaseButton", true, false):
				found.append(node as BaseButton)
	return found.filter(func(button: BaseButton) -> bool: return button != null)


## The control a press at [param at], its finger down at [param down_ms]
## (ticks), was aimed at: one that stood there until a moment before, whose
## new place the person had not yet seen for [constant MOVED_SEEN_MS], where
## no control stands that stood still. Null for none: the press goes where
## it lands.
func _aimed_at(at: Vector2, down_ms: int) -> BaseButton:
	var now: int = Time.get_ticks_msec()
	var found: BaseButton = null
	var unseen: Dictionary = {}
	for id: int in _moved.keys():
		var move: Dictionary = _moved[id]
		var shown: int = int(move["shown"])
		if shown >= 0 and now - shown > MOVED_KEPT_MS:
			_moved.erase(id)
			continue
		if shown >= 0 and down_ms >= shown + MOVED_SEEN_MS:
			continue
		unseen[id] = true
		var control: BaseButton = instance_from_id(id) as BaseButton
		if control != null and control.is_visible_in_tree() and (move["from"] as Rect2).has_point(at) \
				and not control.get_global_rect().has_point(at):
			found = control
	if found == null:
		return null
	# Describe it's field is this layer's own, so never drawn over it: a
	# press on it, open, is the field's (opened, the notices under it moved).
	if _ask != null and _ask.is_visible_in_tree() and _ask.get_global_rect().has_point(at):
		return null
	# A control under the finger that stood still, or that came into view
	# there before the finger came down, is what the person saw: the press is
	# its own. A notice opened over where Fit stood a moment before (its row
	# had moved with the step's parts, shown and put away) has Got it drawn
	# there; a tap on Got it went to Fit (uprightfit2, 390 x 844 at 150%).
	# One there whose place was not yet drawn when the finger came down was
	# never seen: the press goes to what stood there (sharetap: a step bar
	# came in over Share in a frame not drawn until after the tap).
	for button: BaseButton in _placed_buttons():
		if not button.is_visible_in_tree() or not button.get_global_rect().has_point(at):
			continue
		var id: int = button.get_instance_id()
		var shown: int = int((_moved[id] as Dictionary)["shown"]) if _moved.has(id) else -1
		if not unseen.has(id) or (shown >= 0 and down_ms >= shown):
			return null
	if _drawn_over(at):
		return null
	return found


## Whether something not of this layer is drawn over it at [param at] and
## takes a pointer there (a panel, a sheet, a dialog of the window's own):
## the press is that one's, as it lands. Read only for a press that would
## go to a control that moved, so seldom.
func _drawn_over(at: Vector2) -> bool:
	var mine: int = _layer_of(self)
	var root: Window = get_tree().root
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node == self or (node is Viewport and node != root):
			continue
		# Main is a Node3D with the HUD under it: a 3D node's own 3D children
		# (the model's thousands of parts) are passed over, not the node.
		if node is Node3D:
			for child: Node in node.get_children():
				if not child is Node3D:
					stack.append(child)
			continue
		if node is CanvasItem and not (node as CanvasItem).visible:
			continue
		var control := node as Control
		if control != null and control.mouse_filter != Control.MOUSE_FILTER_IGNORE \
				and not control.is_ancestor_of(self) and control.get_global_rect().has_point(at):
			var layer: int = _layer_of(control)
			if layer > mine or (layer == mine and control.is_greater_than(self)):
				return true
		stack.append_array(node.get_children())
	return false


static func _layer_of(item: CanvasItem) -> int:
	var canvas: CanvasLayer = item.get_canvas_layer_node()
	return canvas.layer if canvas != null else 0


static func _rect_said(rect: Rect2) -> String:
	return "%d,%d %dx%d" % [roundi(rect.position.x), roundi(rect.position.y), roundi(rect.size.x),
		roundi(rect.size.y)]


## When the finger behind [param event] came down, in ticks: by the page's
## own clock in a browser (Main.touch_down_ago_ms: a press can wait a long
## frame to be heard), else now.
func _finger_down_ms(event: InputEvent) -> int:
	var now: int = Time.get_ticks_msec()
	var index: int = -2
	if event is InputEventScreenTouch:
		index = (event as InputEventScreenTouch).index
	elif event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		index = -1
	if index == -2 or app == null or not app.has_method("touch_down_ago_ms"):
		return now
	var ago: int = int(app.call("touch_down_ago_ms", index))
	return now - ago if ago >= 0 else now


## Whether [param event] is a press, or a part of one, that goes to a
## control moved from under the finger ([method _aimed_at]): the press and
## its twin (a finger's touch and the click Godot raises from it, in the same
## frame) are taken here, and their lifts; the control is pressed at the
## first lift, as a button is, unless the finger was dragged off where the
## control was, or cancelled.
func routed_press(event: InputEvent) -> bool:
	var drag := event as InputEventScreenDrag
	if drag != null:
		return _routed != null and drag.index == _routed_touch
	var click := event as InputEventMouseButton
	var touch := event as InputEventScreenTouch
	if (click == null or click.button_index != MOUSE_BUTTON_LEFT) and touch == null:
		return false
	var now: int = Time.get_ticks_msec()
	# A press whose lift never came (a cancelled touch the page dropped).
	if _routed != null and now - _routed_at > 5000:
		_routed = null
	if _routed != null:
		var ours: bool = (touch != null and touch.index == _routed_touch) or (click != null and _routed_click)
		if event.is_pressed():
			if not ours and Engine.get_process_frames() == _routed_frame:
				if touch != null:
					_routed_touch = touch.index
				else:
					_routed_click = true
				return true
			# Another press altogether: the routed one is let go of unpressed.
			_routed = null
		elif not ours:
			return false
		else:
			var fire: bool = not _routed_fired
			_routed_fired = true
			if touch != null:
				_routed_touch = -2
			else:
				_routed_click = false
			var at: Vector2 = click.position if click != null else touch.position
			var target: BaseButton = _routed
			if _routed_touch == -2 and not _routed_click:
				_routed = null
			# Pressed once, at the first of the twins' lifts.
			if fire and is_instance_valid(target) and target.is_visible_in_tree() and not target.disabled \
					and not (touch != null and touch.canceled) \
					and (_routed_from.grow(p(16.0)).has_point(at) or target.get_global_rect().has_point(at)):
				if target.toggle_mode:
					target.button_pressed = not target.button_pressed
				target.pressed.emit()
			return true
	if _moved.is_empty() or not is_visible_in_tree():
		return false
	if not event.is_pressed():
		return false
	var at: Vector2 = click.position if click != null else touch.position
	var down: int = _finger_down_ms(event)
	var target: BaseButton = _aimed_at(at, down)
	if target == null:
		return false
	var shown: int = int(_moved[target.get_instance_id()]["shown"])
	Wake.trace("TRACE press at %d,%d goes to %s, down %s" % [roundi(at.x), roundi(at.y), target.name,
		"before its new place was drawn" if shown < 0 or down < shown else "%d ms after its new place was drawn" % (down - shown)])
	_routed = target
	_routed_touch = touch.index if touch != null else -2
	_routed_click = click != null
	_routed_fired = false
	_routed_from = _moved[target.get_instance_id()]["from"]
	_routed_frame = Engine.get_process_frames()
	_routed_at = now
	return true


## Save and Share with their words where both fit [param room], Share's
## picture alone where they do not, then Save's too.
func _lay_words(room: float) -> void:
	for shown: int in [2, 1, 0]:
		_worded_words(_save, shown >= 1)
		_worded_words(_share, shown >= 2)
		if _save.size.x + p(MARGIN) + _share.size.x <= room:
			break


## Whether the window is a short one: a phone's, under [constant SHORT_DOWN]
## points tall (on its side, at any size of the interface).
func _short() -> bool:
	return Phone.on() and get_viewport().get_visible_rect().size.y / maxf(_k, 0.001) < SHORT_DOWN


## Whether the window is a phone's (not a tablet's), either way round: a
## notice is a line there, and Simple's line never lies over Undo and Redo.
func _phone() -> bool:
	return Phone.on() and not Phone.wide()


## Whether the window is a phone's held upright (uprightfit).
func _upright() -> bool:
	var room: Vector2 = get_viewport().get_visible_rect().size
	return _phone() and room.y > room.x


## Whether a set's step bar stands in its slot.
func _bar_shown() -> bool:
	return steps_slot != null and steps_slot.get_child_count() > 0 \
		and steps_slot.get_combined_minimum_size().y > 0.0


## The step bar as one line on a phone (StepsBar._lay_one_line): its five a
## fingertip tall in the panel's slim margins, in the window's units.
func _bar_line() -> float:
	return p(Phone.TARGET) + 6.0


## Whether Save, Share and Fit's own row under the header, the step bar's
## line and a notice's line over the model would leave it under half the
## height between the header and the tray: then the row stands over the
## model's top, under the two ([member _row_under]). The bar's line, not its
## height with the step's parts, and a notice's line whether one shows or
## not: so neither the person's Parts nor a notice come and gone moves it.
func _row_crowds(room: Vector2) -> bool:
	var top: float = _header_foot()
	var row: float = p(12.0) + p(48.0) + p(MARGIN)
	return row + _bar_line() + p(Phone.TARGET) > (_model_foot(room) - top) * 0.5


## Whether a stack stands over the model's top on a phone (a step bar or a
## notice's line, or a short window): Simple's line hangs under it, in what
## the model's half leaves, never over the model's foot.
func _stacked() -> bool:
	return _phone() and (_short() or _bar_shown() or (_notice_line != null and _notice_line.visible))


## Save, Share and Fit in the header's row on a short window, centred in its
## height: Fit at the end of the room the header leaves in Simple
## (PhoneShell.header_room), before Menu, where it was at the model's top
## right; Save and Share from the room's start, after Simple | Full. False,
## and nothing moved, where the room does not take even their three pictures.
func _lay_in_header() -> bool:
	var phone: Node = app.get("_phone")
	if phone == null or not phone.has_method("header_room"):
		return false
	var span: Rect2 = phone.call("header_room")
	if span.size.x < 3.0 * p(48.0) + 2.0 * p(MARGIN):
		return false
	span.position -= get_global_rect().position
	var y: float = span.position.y + (span.size.y - p(48.0)) * 0.5
	_fit.position = Vector2(span.end.x - p(48.0), y)
	_lay_words(_fit.position.x - p(MARGIN) - span.position.x)
	_save.position = Vector2(span.position.x, y)
	_share.position = Vector2(_save.position.x + _save.size.x + p(MARGIN), y)
	return true


## [param button] (Save, Share) with its word, or its picture alone and its
## word said only to a reader and a pointer, sized to what it shows.
func _worded_words(button: Button, with_words: bool) -> void:
	var word: String = str(button.get_meta("word", ""))
	button.text = word if with_words else ""
	button.tooltip_text = "" if with_words else word
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if with_words else HORIZONTAL_ALIGNMENT_CENTER
	# Its word's room (SimpleWorded, 12 and 16 a side), or a picture's (4).
	button.theme_type_variation = &"SimpleWorded" if with_words else &"SimpleRound"
	button.size = Vector2.ZERO
	button.size = button.get_combined_minimum_size()


## Where the row of Fit, Save and Share under the header ends, and Describe
## it's field while it is open (under the row, or in it on a phone on its
## side), a margin under it: where a set's step bar starts (_lay_out). A
## notice come while the field is open goes under it, not over its words.
func _row_foot() -> float:
	# The row in the header: the bar right under it.
	var foot: float = _header_foot() - p(MARGIN)
	if not _in_header:
		foot = _fit.position.y + _fit.size.y
		for button: Control in [_save, _share]:
			foot = maxf(foot, button.position.y + button.size.y)
	if _ask_open and _ask != null:
		foot = maxf(foot, _ask.position.y + _ask.size.y)
	return foot + p(MARGIN)


## Where the header ends, in the window's units: the phone's top bar, or the
## studio's own header kept over Simple.
func _header_foot() -> float:
	var phone: Control = app.get("_phone")
	if phone != null:
		return float(phone.call("top_height"))
	if framed():
		return _zone().position.y
	var bar: Control = app.get("_bar")
	if bar != null and bar.is_visible_in_tree():
		return bar.get_global_rect().end.y
	return 0.0


## The tray's height in points, but for its colours' rows: the tabs on
## [param tab_rows] rows, the parts, and the gaps and margins round them.
static func _tray_rest(tab_rows: int) -> float:
	return GAP + GAP + tab_rows * TAB + (tab_rows - 1) * GAP + GAP + TILE + MARGIN + 3.0 * GAP


## Undo and Redo's size in points: a thumb's, or a fingertip's where the
## window is too short for the thumb's ([member _tight]).
func _big() -> float:
	return Phone.TARGET if _tight else BIG


## Where the model's room ends below, in the window's units: over the tray
## along the foot, or the screen's foot beside the tray down the side.
func _model_foot(room: Vector2) -> float:
	if framed():
		return _zone().end.y
	# Over the phone's status line too, which stands over the tray (strip_rect).
	return (room.y if _side else room.y - p(_tray_tall)) - _strip_tall()


## Where the model's room ends on the right, in the window's units.
func _model_right(room: Vector2) -> float:
	if framed():
		return _zone().end.x
	return room.x - p(SIDE_TRAY) if _side else room.x


## The part of the window the model has: under the header, over the tray,
## or beside it on a phone on its side.
func model_room(window: Rect2) -> Rect2:
	# Under a set's step bar while it is up (under the row of Fit, Save and
	# Share); else under the header, the row over the model's top.
	var top: float = _header_foot()
	if steps_slot != null and steps_slot.size.y > 0.0:
		top = steps_slot.position.y + steps_slot.size.y
	if framed():
		var zone: Rect2 = _zone()
		return Rect2(zone.position.x, top, zone.size.x, maxf(zone.end.y - top, 1.0))
	var bottom: float = window.position.y + _model_foot(window.size)
	var right: float = window.position.x + _model_right(window.size)
	return Rect2(window.position.x, top, maxf(right - window.position.x, 1.0), maxf(bottom - top, 1.0))


## Whether a point is on this layer's own controls or the header, for Main
## to leave alone.
func covers(point: Vector2) -> bool:
	if _more != null and _more.covers(point):
		return true
	for control: Control in [_foot, _undo, _redo, _turn, _copy, _delete, _fit, _save, _share, notices_slot,
			steps_slot, _from_picture, _describe, _stop_run, _ask, _notice_line]:
		if control != null and control.is_visible_in_tree() and control.get_global_rect().has_point(point):
			return true
	var phone: Control = app.get("_phone")
	if phone != null:
		return bool(phone.call("covers", point))
	var bar: Control = app.get("_bar")
	return bar != null and bar.is_visible_in_tree() and bar.get_global_rect().has_point(point)


## Whether a brick aimed at [param point] is over the interface, not the
## model: the tray, the header, or a panel over everything. Not the round
## buttons: they float over the model's foot, and a ghost aimed there goes
## down there (simplep1's walk 1: a house's corner behind Undo was refused
## four times).
func _over_ui(point: Vector2) -> bool:
	if _foot != null and _foot.get_global_rect().has_point(point):
		return true
	if _more != null and _more.covers(point):
		return true
	for strip: Control in [_ask, _notice_line]:
		if strip != null and strip.is_visible_in_tree() and strip.get_global_rect().has_point(point):
			return true
	for control: Control in [_undo, _redo, _turn, _copy, _delete, _fit, _bin, _save, _share, _from_picture,
			_describe, _stop_run]:
		if control != null and control.is_visible_in_tree() and control.get_global_rect().has_point(point):
			return false
	return bool(app.call("_over_panel_at", point))


## The tray's height along the foot, in the window's units: none while it
## is down the side.
func foot_height() -> float:
	return 0.0 if _side else p(_tray_tall)


# -- in and out (Main.use_controls) ---------------------------------------------------


## Simple's controls just put in place: the camera's fingers its (one finger
## builds, two move the view), Full's selection set aside, a new sketch on its
## small plate, and the moment begun afresh: framed whole in Simple's world
## and what it leaves alone said once.
func entered() -> void:
	var camera: CadCamera = app.get("_camera")
	var builder: Builder = DocumentManager.active_doc(app).builder
	_camera_was = {"phone": camera.phone, "touch_over": camera.touch_over,
		"finger_taken": camera.finger_taken, "far": camera.max_distance, "pose": _pose(camera)}
	camera.phone = true
	camera.touch_over = Callable(app, &"_over_panel_at")
	camera.finger_taken = finger_taken
	# What Full had selected is never what Simple acts on (S1): set aside, and
	# back in Full as it was unless something is chosen here.
	var world: BrickWorld = DocumentManager.active_doc(app).world
	_full_selection = builder.selection.keys()
	_full_gen = world.generation()
	_full_model = _model_now()
	# Before the selection is cleared: leaving Full's sub-assembly clears it
	# too, and that is no choice made in Simple.
	_set_full_aside()
	_set_view_aside()
	# Back from a look at Full that changed nothing (the same model with no
	# edit since, the brick chosen here still all that is selected): Simple
	# as it was, its choice and its view (simpleshell: Simple to Full and
	# back keeps the model, the selection and the camera). Anything else Full
	# did is Full's, and Simple starts afresh (S1).
	var back: Dictionary = _left_with
	_left_with = {}
	var selected: Array = builder.selection.keys()
	selected.sort()
	var same: bool = not back.is_empty() and back["model"] == _edits_now() and selected == back["chosen"]
	_pick(back["chosen"] if same else [])
	_chose_here = same and not (back["chosen"] as Array).is_empty()
	_keep_view = same
	if same:
		_set_pose(camera, back["pose"])
	_lay_out()
	_sketch()
	reset(false)
	# Framed and its left-alone parts counted after the switch, each read a
	# slice a frame: each reads every part, and the switch is the controls'
	# work alone, whatever the model's size (10030 took it to 18.8 ms at 390
	# under load; read at once, Orthanc's bounds were 31 ms of the frame).
	_settle_in.call_deferred()


func _settle_in() -> void:
	if not _up():
		return
	var camera: CadCamera = app.get("_camera")
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var pose: String = str(_pose(camera))
	var generation: int = world.generation()
	await _know_world_paced()
	# Another model opened meanwhile is framed by its open (bar.opened).
	if not _up() or world.generation() != generation:
		return
	# Not where the view was moved meanwhile, by a finger or Fit, nor where
	# Simple came back to its own view (entered).
	if str(_pose(camera)) == pose and not _keep_view:
		_frame()
	_keep_view = false
	_tell_left_alone()


## Back to Full: the moment let go of, the camera's fingers the studio's
## again, its view as Full left it if Simple's was not moved, and Full's
## selection back where nothing was chosen in Simple.
func left() -> void:
	reset(false)
	# Simple's offer of Full goes with Simple: Full needs no Open in Full.
	if is_instance_valid(_full_offer):
		_full_offer.go()
	_full_offer = null
	var builder: Builder = DocumentManager.active_doc(app).builder
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var simple_pose: Array = _pose(app.get("_camera"))
	var chosen: Array = acts_on().duplicate()
	chosen.sort()
	# Where Full was, the sub-assembly it was editing inside with it, only
	# where nothing was chosen here: a part chosen in Simple is one at the
	# model's top, outside whatever Full was inside.
	var as_it_was: bool = not _chose_here and _full_gen == world.generation()
	var xray: bool = bool(_full_context.get("xray", false))
	_put_full_back(as_it_was)
	if as_it_was:
		# Exactly the parts Full had: select_brick takes a part's whole
		# sub-assembly, and a second part of one toggles them all off.
		var kept := PackedInt64Array()
		for id: Variant in _full_selection:
			if world.get_brick(int(id)) != null:
				kept.append(int(id))
		builder._select_changed(kept)
		# Full's x-ray of the sub-assembly it is inside, which leaving it
		# for Simple ended (SeeInside._on_entered).
		var see: SeeInside = (app.get("_shell") as Shell).see_inside
		if xray and not see.seeing_through:
			see.set_xray(true)
	_put_view_back()
	_full_selection = []
	var camera: CadCamera = app.get("_camera")
	if _camera_was.is_empty():
		return
	camera.phone = bool(_camera_was["phone"])
	camera.touch_over = _camera_was["touch_over"]
	camera.finger_taken = _camera_was["finger_taken"]
	camera.max_distance = float(_camera_was["far"])
	if str(_pose(camera)) == str(_framed_pose):
		_set_pose(camera, _camera_was["pose"])
	_camera_was = {}
	# What Simple comes back to if Full changes nothing (entered): its choice
	# and its view, and the model's edits as they are now.
	_left_with = {"chosen": chosen, "pose": simple_pose, "model": _edits_now()}


## The model as its edits have made it: the same open model, no edit since
## (what is drawn, hidden or cut away aside, BrickWorld._looked_changed).
func _edits_now() -> Array:
	var world: BrickWorld = DocumentManager.active_doc(app).world
	return [world.generation(), world.model_revision]


## Full's placing context set aside and Simple's own put in its place. Each
## of these is Full's setting, which Simple neither shows nor can change, and
## each carried in made Simple's acts land where Simple says they do not
## (simplereview3): a brick from the tray went into the sub-assembly Full was
## editing inside, which Simple then refused to touch and Save wrote into
## every copy of it (T1); Full's Half or Free snap, kept across sessions, put
## every brick between the studs (T4). So, while Simple is up:
##   where a part goes   the model's top: Full's "editing inside" left.
##   the grid            the studs, and a quarter turn.
##   the tool            Select, or Place for a part Full had in hand (kept,
##                       Main.use_controls); the ruler or a bendy part being
##                       laid let go of, as another tool lets go of them.
##   how it is seen      no x-ray of what Full was inside.
## Nothing here is written to the prefs: only the toolbar writes the snap
## (Shell.set_snap), so Full's is the one the next start has.
func _set_full_aside() -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	var shell: Shell = app.get("_shell")
	var assemblies: Assemblies = shell.assemblies
	_full_context = {"entered": assemblies.entered, "snap": verbs.snap, "turn_step": verbs.turn_step,
		"mode": verbs.mode, "xray": shell.see_inside.seeing_through and not assemblies.entered.is_empty(),
		"hand": [builder.held_part, builder.held_color, builder.held_rotation, builder.held_face,
			verbs.mode == "place" and not builder.is_carrying() and not builder.is_holding_figure()]}
	_tray_hand = ""
	if not assemblies.entered.is_empty():
		# Its selection is set aside already (entered): nothing lost by the
		# clear that leaving it makes.
		assemblies.leave_to("")
	if verbs.snap != "stud":
		verbs.set_snap("stud", false)
	if verbs.turn_step != 90.0:
		verbs.turn_step = 90.0
	# A part let go on any face rests on what is under it, never in the air
	# beside it, under it or on its side studs (Builder.stands_only).
	builder.stands_only = true
	# Made Later, as the ruler is (Main._make_measure): not named here.
	var measure: Node = app.get("_measure")
	if measure != null and bool(measure.get("active")):
		measure.call("leave")
	var flex: FlexTool = app.get("_flex")
	if flex != null and flex.active:
		flex.leave()
	if verbs.mode != "select" and verbs.mode != "place":
		verbs.set_mode("select")


## Full's placing context back as [method _set_full_aside] found it, and, with
## [param where_it_was] (the same model, nothing chosen in Simple), the
## sub-assembly it was editing inside, while it still has parts.
func _put_full_back(where_it_was: bool) -> void:
	var context: Dictionary = _full_context
	_full_context = {}
	if context.is_empty():
		return
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	var assemblies: Assemblies = (app.get("_shell") as Shell).assemblies
	builder.stands_only = false
	if verbs.snap != str(context["snap"]):
		verbs.set_snap(str(context["snap"]), false)
	if verbs.turn_step != float(context["turn_step"]):
		verbs.turn_step = float(context["turn_step"])
	if not builder.is_carrying() and not builder.is_holding_figure():
		var hand: Array = context["hand"]
		# The part Full had, back in hand if it was where Simple's tray took
		# its place, with its colour and its turn as they were.
		if builder.held_part != str(hand[0]):
			builder.held_part = str(hand[0])
		if bool(hand[4]) and verbs.mode != "place":
			verbs.set_mode("place")
		builder.held_color = int(hand[1])
		builder.held_rotation = int(hand[2])
		builder.held_face = str(hand[3])
	var mode: String = str(context["mode"])
	if mode != "select" and mode != "place" and verbs.mode != mode and not builder.is_carrying():
		verbs.set_mode(mode)
	var path: String = str(context["entered"])
	if not where_it_was or path.is_empty() or assemblies.entered == path:
		return
	# Changed in Simple (an Undo can take a sub-assembly's making back): only
	# while it still holds a part.
	if _model_now() != _full_model and assemblies.ids_under(path).is_empty():
		return
	assemblies.enter(path)


## What Full shows set aside, so Simple shows the whole model as it is, every
## part drawn where it stands and in a finger's way. Each carried in made
## Simple's acts land where a person cannot see why (simplereview4): a brick
## from the tray put on a part hidden in Full, or cut away, stood on nothing
## to be seen, and Simple has no Show all (F2). So, while Simple is up:
##   hidden parts        shown (Hide, Show only the selection, the model
##                       tree's eyes): Full's hidden again on the way out.
##   the cut and x-ray   lifted (SeeInside.set_aside); the cut the model's
##                       file keeps is kept, so a save writes it.
##   the exploded view   every section drawn where it stands (SectionsUi).
##   Simulate, Motions   their turned parts and poses drawn where they stand,
##                       nothing turning on, a motion playing stopped
##                       (SimulatePanel, PosePanel.set_aside).
##   Stress, Stud        off: each tints every part, so Simple's colours and
##   directions          the bricks put down were not what was drawn.
## Full's timeline step is put away by Main as Simple comes up, and a brick
## put down in Simple goes in that step (Main._place_step, F1). Nothing here
## changes the model, its file or the prefs, and nothing is said: none of it
## is Simple's to name.
func _set_view_aside() -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	var shell: Shell = app.get("_shell")
	var world: BrickWorld = DocumentManager.active_doc(app).world
	_full_view = {"generation": world.generation(), "unseen": builder.lattice.unseen.duplicate()}
	if not builder.lattice.unseen.is_empty():
		builder.lattice.unseen.clear()
		verbs.apply_hidden()
	shell.see_inside.set_aside(true)
	var sections: Node = shell.get("_sections")
	if sections != null:
		sections.call("set_aside", true)
	for panel: Node in _moving_panels():
		panel.call("set_aside", true)
	for which: String in ["stress", "stud_map"]:
		var view: Node = shell.get("_stud_map" if which == "stud_map" else "stress")
		_full_view[which] = view != null and bool(view.get("on"))
		if bool(_full_view[which]):
			_quietly(view, false)


## What Full showed back as [method _set_view_aside] found it: the parts it
## hid that are still there hidden again, the cut on, x-ray and the exploded
## view as they were on the same model, Stress or Stud directions on again.
func _put_view_back() -> void:
	var view: Dictionary = _full_view
	_full_view = {}
	if view.is_empty():
		return
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	var shell: Shell = app.get("_shell")
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var hidden: Dictionary = view["unseen"]
	if not hidden.is_empty() and int(view["generation"]) == world.generation():
		for brick_id: Variant in hidden:
			if world.get_brick(int(brick_id)) != null:
				builder.lattice.unseen[brick_id] = true
		verbs.apply_hidden()
	shell.see_inside.set_aside(false)
	var sections: Node = shell.get("_sections")
	if sections != null:
		sections.call("set_aside", false)
	for panel: Node in _moving_panels():
		panel.call("set_aside", false)
	for which: String in ["stress", "stud_map"]:
		if bool(view.get(which, false)):
			_quietly(shell.stress if which == "stress" else shell.stud_map, true)


## Full's tool panels that draw parts somewhere other than where they stand
## (BrickWorld.set_drawn), made so far: Simulate turning a mechanism, Motions
## drawing a pose or playing one. Their column is put away with the studio's
## while each one's own visible stays true, so each went on drawing in Simple.
func _moving_panels() -> Array[Node]:
	var panels: Array[Node] = []
	for made: String in ["_simulate_made", "_pose_made"]:
		var panel: Node = app.get(made)
		if panel != null:
			panels.append(panel)
	return panels


## [param view] (Stress, Stud directions) turned on or off with nothing said.
static func _quietly(view: Node, on: bool) -> void:
	var said: Callable = view.get("say")
	view.set("say", func(_words: String) -> void: pass)
	view.call("set_on", on)
	view.set("say", said)


## The model as it stands, to tell whether it changed: its generation and
## its revision (every part put, moved, painted or taken off; BrickWorld).
func _model_now() -> Array:
	var world: BrickWorld = DocumentManager.active_doc(app).world
	return [world.generation(), world.revision]


## The moment let go of: the tray's choice and what it put in hand, a ghost
## shown, a tray drag, a move (put back where it was), a turn of the view by
## the mouse, the fingers counted and any gesture half made. Called on
## entering and leaving Simple, on every open and New, and by Escape: one
## place, so no way in leaves any of it behind (S3, S5). Full's own hand (a
## part picked in Full, a lift) is Full's, and is left as it is. With
## [param frame_too], a model new to Simple's view: framed in its world and
## told what it leaves alone.
func reset(frame_too: bool = false) -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	if _moving:
		verbs.put_away()
	if _turning_view:
		(app.get("_camera") as CadCamera).end_drag(MOUSE_BUTTON_LEFT)
	var own_hand: bool = not _chosen.is_empty() or _tray_dragging
	var ghost: bool = _ghost_shown or _ghost_drag
	_let_go_of_hold(true)
	_hold_moving = false
	_moving = false
	_moving_brick = 0
	_turning_view = false
	_finger = -1
	_laying_press = -1
	_mouse = false
	_brick = 0
	_left_one = 0
	_others = 0
	_travel = 0.0
	_hinted = false
	_ghost_drag = false
	_ghost_shown = false
	_tray_part = ""
	_tray_dragging = false
	_tray_travel = 0.0
	_foot_tile = null
	# The fingers down: neither Simple's nor the camera's from here, so a
	# gesture begun under one set of controls is not read under the other.
	_touches.clear()
	var camera: CadCamera = app.get("_camera")
	if camera != null:
		camera.let_go_of_fingers()
	_moved_from.clear()
	if _bin != null:
		_bin.modulate = Color.WHITE
	_chosen = ""
	_tray_hand = ""
	_dress_tiles()
	# A sheet of more shut, and a part riding out of it let go of.
	if _more != null and _more.is_open():
		_more.close()
	# Describe it's field shut, its words kept for the next time.
	if _ask_open:
		close_describe()
	if own_hand:
		_put_hand_away()
	elif ghost and builder != null:
		builder.hide_preview()
	if frame_too and _up():
		_frame()
		_tell_left_alone()


## Whether Simple holds anything of the moment: Escape lets go of it first,
## before Full's ladder (Main).
func has_moment() -> bool:
	return not _chosen.is_empty() or _tray_dragging or _ghost_shown or _ghost_drag or _moving \
		or _turning_view or _hold != 0 or (_more != null and _more.is_open()) or _ask_open


## A model with nothing on it yet and nothing done to it is a new sketch:
## it stands on a 16 x 16 plate, so the first bricks are big in the view.
## The floor is the model's, so Full shows it too; no step of the history,
## as a new model's floor is none (ModelBar.started_new).
func _sketch() -> void:
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var store: ModelStore = DocumentManager.active_doc(app).store
	var builder: Builder = DocumentManager.active_doc(app).builder
	if world == null or store == null or store.read_only or store.laying:
		return
	if world.brick_count() - store.scenery.size() > 0 or builder.history_depth() > 0:
		return
	var floor_now: ModelFloor = store.model_floor
	if floor_now.kind == ModelFloor.BASEPLATE and floor_now.across == SKETCH and floor_now.deep == SKETCH:
		return
	store.model_floor = ModelFloor.make(ModelFloor.BASEPLATE, SKETCH, SKETCH, floor_now.colour)
	app.call("_lay_baseplate")


## Simple's world framed in its room: the plate and the bricks together
## ([method world_box]), by their corners, as a flat plate is far less tall
## than the ball round it (by the ball a new sketch's plate took 43% of a
## 1280 x 800 window's room). Framed on the bricks alone, Fit after one brick
## ran the plate off the screen (S2). The view is then kept from pulling
## back so far a stud is under [constant LEAST_STUD] points, unless the world
## itself needs that much room to be seen whole (S4: 10030-1 opened in
## Simple was seen from inside).
##
## Into the part of that room nothing of the layer lies over ([method
## over_view], CadCamera.over), and again into the room left whenever that
## changes while the view is where this put it ([method _keep_framed]). Framed
## into the whole room, a house's top bricks lay under the month's challenge
## on an iPad (framefit).
##
## By what of the world is drawn ([method _shape]), not by its box: framed
## by the box, a house on its base plate was drawn low and small, a quarter
## of the room empty over it, where the box's top reached out over the plate
## as high as the aerial (framefit2).
func _frame() -> void:
	var camera: CadCamera = app.get("_camera")
	camera.max_distance = float(_camera_was.get("far", 40000.0))
	var box: AABB = world_box()
	if box.size.length_squared() <= 0.0:
		return
	var shape: PackedVector3Array = _shape()
	_framed_by_box = shape.is_empty()
	camera.frame_corners(box, 1.08, shape)
	_set_far(camera.get("_target_distance"))
	_framed_pose = _pose(camera)
	_framed_gen = (DocumentManager.active_doc(app).world as BrickWorld).generation()
	_framed_room = _room_now()
	_room_was = _framed_room


## What Simple lays over the model's room ([method model_room]), each in the
## window's units, for the view to frame the model clear of (Main._model_over,
## CadCamera.over): Save, Share and Fit's row, the notices or a notice's line
## (the month's challenge among them), Describe it's field, Undo and Redo, the
## empty plate's offers and a run's Stop, and Turn, Copy and Delete and the
## bin where they show. And the band this layer's line of what a finger does
## next stands in ([member _band_now]): its words change with every act, its
## place does not, and the model is framed clear of that place (left out,
## the line lay across a house's base plate on an iPad: framefit2). Each as
## the band it takes of the room ([method band_of]). Not a sheet the person
## opened over everything (More's, or a phone's notice opened whole, for
## which the line it folds to is kept).
##
## Of those, only what spans the view (the notices or a notice's line, the
## month's challenge among them, and Describe it's field across the top: the
## header and the tray bound the room itself) takes room the model is framed
## out of (CadCamera.over); what floats over it ([method floats_view]) is kept
## clear of only as far as the model keeps its size (CadCamera.floats).
## Counted as room taken, at 390 x 844 with text at 130% the hint, Start from
## a picture and Undo and Redo stacked up the room left the empty plate a
## band 50 points tall, a third of the width across (framefit3).
func over_view() -> Array[Rect2]:
	return _as_bands(_view_items(), SPANS)


## Of what Simple lays over the model's room ([method over_view]), what
## floats over it, each as the band it takes: Save, Share and Fit, Undo and
## Redo, the line's band, the empty plate's offers and a run's Stop, and Turn,
## Copy, Delete and the bin where they show (CadCamera.floats).
func floats_view() -> Array[Rect2]:
	return _as_bands(_view_items(), FLOATS)


func _view_items() -> Array:
	# Out of sight, nothing (as _bar_items); with the phone's bar Simple's
	# (_bar_owns), its bar items may be none and Turn, Copy and Delete still show.
	if _undo == null or not is_visible_in_tree():
		return []
	var items: Array = _bar_items()
	if _band_now.has_area() and _band_now != _band_rest:
		items.append([Rect2(_band_now.position + get_global_rect().position, _band_now.size), ANYWHERE])
	var pad: float = p(GAP)
	for control: Control in [_from_picture, _describe, _stop_run]:
		if control != null and control.is_visible_in_tree():
			items.append([control.get_global_rect().grow(pad), ANYWHERE])
	if _ask_open and _ask != null and _ask.is_visible_in_tree():
		items.append([_ask.get_global_rect().grow(pad), ALONG_TOP, SPANS])
	# Turn, Copy, Delete and the bin as one, where they show: a part chosen
	# when Fit is pressed. Never kept room for while they are away, which
	# took a phone on its side a fifth of its height (framefit2's measure).
	var acts := Rect2()
	for control: Control in [_turn, _copy, _delete, _bin]:
		if control != null and control.is_visible_in_tree():
			acts = control.get_global_rect() if not acts.has_area() else acts.merge(control.get_global_rect())
	if acts.has_area():
		items.append([acts.grow(pad), IN_CORNER])
	return items


## An item of [method _view_items] that spans the view, or one that floats
## over it (the third of an item, FLOATS where it has none).
const SPANS := 1
const FLOATS := 0


## Where something over the model's room takes its band ([method band_of]).
const ALONG_TOP := 0
const ALONG_FOOT := 1
const AT_SIDE := 2
const IN_CORNER := 3
const ANYWHERE := 4


## Each of [param items] ([Rect2, where]) as the band it takes of the model's
## room ([method band_of]); none for what lies outside the room or inside
## another's band (Turn, Copy and Delete stand in Undo and Redo's row).
func _as_bands(items: Array, kind: int = -1) -> Array[Rect2]:
	var room: Rect2 = model_room(get_viewport().get_visible_rect())
	var bands: Array[Rect2] = []
	for item: Array in items:
		bands.append(band_of(item[0], int(item[1]), room))
	var kinds: Array[int] = []
	for item: Array in items:
		kinds.append(int(item[2]) if item.size() > 2 else FLOATS)
	var out: Array[Rect2] = []
	for n: int in items.size():
		if not bands[n].has_area():
			continue
		# Only those of [param kind] (SPANS, FLOATS), each kept out by the others.
		if kind >= 0 and kinds[n] != kind:
			continue
		# What spans the view only by another that does: inside the band of
		# Save, Share and Fit's row, which floats, the challenge's line was left
		# out of what the model is kept from, and a tower stood under it
		# (framefit3's measure).
		var cut: Rect2 = (items[n][0] as Rect2).intersection(room)
		var inside: bool = false
		for m: int in items.size():
			if m != n and bands[m] != bands[n] and bands[m].encloses(cut) \
					and (kinds[m] == SPANS or kinds[n] == FLOATS):
				inside = true
				break
		if not inside and not out.has(bands[n]):
			out.append(bands[n])
	return out


## [param rect], something over the model's [param room], as the band of the
## room it takes ([param where]): a row along the top (Save, Share and Fit,
## the notices) the room's whole width down to its foot; one along the foot
## (Undo and Redo on a phone, the line) its whole width up from its top; a
## column at a side (Undo and Redo up a tablet's left) the room's whole
## height beside it; in a corner (Turn, Copy, Delete and the bin) whichever
## of the two leaves more room; anywhere else by where it stands: along the
## top or foot quarter, at a side halfway down, or itself in the middle. The
## room left is one rect between them, the stage the model is framed in:
## never a slot between two buttons of a row, where a house was framed up
## between Share and Fit (framefit2's measure).
static func band_of(rect: Rect2, where: int, room: Rect2) -> Rect2:
	var cut: Rect2 = rect.intersection(room)
	if not cut.has_area():
		return Rect2()
	var middle: Vector2 = cut.get_center()
	var top := Rect2(room.position.x, room.position.y, room.size.x, cut.end.y - room.position.y)
	var foot := Rect2(room.position.x, cut.position.y, room.size.x, room.end.y - cut.position.y)
	var side := Rect2(room.position.x, room.position.y, cut.end.x - room.position.x, room.size.y)
	if middle.x > room.get_center().x:
		side = Rect2(cut.position.x, room.position.y, room.end.x - cut.position.x, room.size.y)
	var along: Rect2 = top if middle.y < room.get_center().y else foot
	match where:
		ALONG_TOP:
			return top
		ALONG_FOOT:
			return foot
		AT_SIDE:
			return side
		IN_CORNER:
			return along if along.get_area() <= side.get_area() else side
	var quarter: Vector2 = room.size * 0.25
	if middle.y > room.position.y + quarter.y and middle.y < room.end.y - quarter.y:
		if middle.x < room.position.x + quarter.x or middle.x > room.end.x - quarter.x:
			return side
		return cut
	return along


## Of [method over_view], what comes and goes by itself or with the window:
## the bars and buttons a framing is kept clear of again when they change
## ([method _keep_framed]), each [Rect2, where it takes its band]. Not what
## the person's own act brings or takes away (the empty plate's offers go
## with the first part put down, Describe it's field opens to their tap,
## Stop comes with the run they began, Turn, Copy and Delete with a part
## chosen): the view kept still under that, Fit frames clear of it.
func _bar_items() -> Array:
	var out: Array = []
	if _undo == null or not is_visible_in_tree():
		return out
	var pad: float = p(GAP)
	for control: Control in [_save, _share, _fit]:
		if control != null and control.is_visible_in_tree():
			out.append([control.get_global_rect().grow(pad), ALONG_TOP])
	if _notice_line != null and _notice_line.is_visible_in_tree():
		out.append([_notice_line.get_global_rect().grow(pad), ALONG_TOP, SPANS])
	# Undo over Redo up a side (a tablet's), or side by side along the foot.
	var up_a_side: bool = _redo != null and not is_equal_approx(_undo.position.y, _redo.position.y)
	for control: Control in [_undo, _redo]:
		if control != null and control.is_visible_in_tree():
			out.append([control.get_global_rect().grow(pad), AT_SIDE if up_a_side else ALONG_FOOT])
	var strip: Control = app.get("_notices") as Control if app != null else null
	if _notice_shown() and notices_slot.visible and strip.is_visible_in_tree():
		var rect: Rect2 = strip.get_global_rect()
		if _notice_open and _phone():
			rect = Rect2(rect.position, Vector2(_notices_across, p(Phone.TARGET)))
		out.append([rect.grow(pad), ALONG_TOP, SPANS])
	# The line's band as the window and the bars lay it.
	if _band_rest.has_area():
		out.append([Rect2(_band_rest.position + get_global_rect().position, _band_rest.size), ANYWHERE])
	return out


func _bars_over() -> Array[Rect2]:
	return _as_bands(_bar_items())


## The model's room and the bars over it, in whole units: what a framing
## fitted the model into, as far as it changes by itself.
func _room_now() -> Array:
	var room: Rect2 = model_room(get_viewport().get_visible_rect())
	var now: Array = [Rect2i(room)]
	for rect: Rect2 in _bars_over():
		now.append(Rect2i(rect))
	return now


## The model framed again into the room left when a bar or a button over it
## came, went or moved (a notice, the month's challenge, a set's step bar,
## the window turned), while the view is still where Simple's last framing
## put it: never once the person has turned, slid or zoomed it, which is
## theirs. Not while a finger, a button or a part is held, a ghost waits for
## its tap or a part is lifted: then once they are let go, so nothing moves
## under a gesture. The view glides there as Fit's does.
func _keep_framed() -> void:
	if _framed_room.is_empty() or not _up():
		return
	var camera: CadCamera = app.get("_camera")
	if camera == null or _pose(camera) != _framed_pose:
		_framed_room = []
		return
	var now: Array = _room_now()
	var held: bool = now != _room_was
	_room_was = now
	# A big world framed by its box while its shape was read: by the shape
	# once it is in.
	var shape_in: bool = _framed_by_box and not _shape_kept.is_empty() and _shape_key == _shape_now()
	if held or (now == _framed_room and not shape_in) or _hands_on(camera):
		return
	if (DocumentManager.active_doc(app).world as BrickWorld).generation() != _framed_gen \
			or (DocumentManager.active_doc(app).store as ModelStore).laying:
		return
	_frame()


## Whether a finger, a button or a part is held, or a ghost waits for its
## tap: no framing moves the view under them.
func _hands_on(camera: CadCamera) -> bool:
	return _finger != -1 or _mouse or not _touches.is_empty() or _moving or _tray_dragging \
		or _ghost_drag or _ghost_shown or _turning_view or _hold != 0 or camera._lens_held()


## Simple's world: what the model stands on (the plate, or an opened model's
## own floor: its own baseplate, the plates laid under it, the grid) with
## everything built on it; with no floor, what is built alone.
func world_box() -> AABB:
	_know_world()
	return _box_kept


## Cells each way a world's box is cut into for its drawn shape ([method
## _shape]).
const SHAPE_CELLS := 6
## Worlds of more parts than this have their shape read a slice a frame
## (FramePace): read at once, Orthanc's 10,101 were ~30 ms of a frame.
const SHAPE_AT_ONCE := 1500


## Points round what of Simple's world is drawn, for a framing by them
## (CadCamera.frame_corners): the world's box cut into [constant
## SHAPE_CELLS] cells each way, and in each cell a part of the world reaches
## into, the box of what of the parts (and the floor's plate) lies in it; the
## corners of those boxes, but for cells with a part-filled cell on all six
## sides, which are never the picture's edge. A house on its 32 x 32 base
## plate is its plate, its walls and roof and its aerial, not a box as high as
## the aerial across the whole plate. The floor counts where it is plates
## drawn under the model, not the grid's ground round it, which is drawn as
## the backdrop is (346-2 opened on the grid was framed 3 studs wide of its
## plate each way, low in the room). [] while a big world's is still read
## ([constant SHAPE_AT_ONCE]): it is framed by its box meanwhile.
func _shape() -> PackedVector3Array:
	var key: Array = _shape_now()
	if key.is_empty():
		return PackedVector3Array()
	if key == _shape_key:
		return _shape_kept
	if (DocumentManager.active_doc(app).world as BrickWorld).brick_count() <= SHAPE_AT_ONCE:
		var boxes: Array[AABB] = _floor_box(key)
		for brick: BrickWorld.Brick in (DocumentManager.active_doc(app).world as BrickWorld).bricks():
			var box: AABB = _part_box(brick)
			if box.has_volume():
				boxes.append(box)
		var cells: Dictionary = {}
		var whole: AABB = _whole_of(boxes)
		for box: AABB in boxes:
			_cell_in(cells, box, whole)
		_shape_key = key
		_shape_kept = _shape_of(cells, whole)
		return _shape_kept
	if not _shape_reading:
		_read_shape.call_deferred()
	return PackedVector3Array()


## [method _shape] for a big world, a slice a frame; dropped when Simple is
## left or the world changes meanwhile.
func _read_shape() -> void:
	var key: Array = _shape_now()
	if key.is_empty() or key == _shape_key or _shape_reading:
		return
	_shape_reading = true
	var pace := FramePace.new(FramePace.LIGHT_US, FramePace.LIGHT_SHARE)
	var boxes: Array[AABB] = _floor_box(key)
	for brick: BrickWorld.Brick in (DocumentManager.active_doc(app).world as BrickWorld).bricks():
		if pace.due():
			await pace.next()
			if not _up() or _shape_now() != key:
				_shape_reading = false
				return
		var box: AABB = _part_box(brick)
		if box.has_volume():
			boxes.append(box)
	var whole: AABB = _whole_of(boxes)
	var cells: Dictionary = {}
	for box: AABB in boxes:
		if pace.due():
			await pace.next()
			if not _up() or _shape_now() != key:
				_shape_reading = false
				return
		_cell_in(cells, box, whole)
	_shape_key = key
	_shape_kept = _shape_of(cells, whole)
	_shape_reading = false


## [param brick]'s box in the world, as Main._model_bounds reads it; none
## for scenery or a part with no mesh.
func _part_box(brick: BrickWorld.Brick) -> AABB:
	if (DocumentManager.active_doc(app).store as ModelStore).scenery.has(brick.id):
		return AABB()
	var part: Lbm.PartMesh = (app.get("_library") as PartLibrary).mesh_for(brick.part_id)
	if part == null:
		return AABB()
	return brick.transform * part.bounds


## What [method _shape] is read for: the world as [method _world_now] knows
## it and whether its floor is plates laid under it; [] with no model.
func _shape_now() -> Array:
	var key: Array = _world_now()
	if not key.is_empty():
		key.append((DocumentManager.active_doc(app).store as ModelStore).model_floor.is_plate())
	return key


## The floor's plates as [method _know_world_from] rounds them, for the
## shape [param key] ([method _shape_now]): [] with no floor, or the grid.
static func _floor_box(key: Array) -> Array[AABB]:
	var out: Array[AABB] = []
	var area: AABB = key[4]
	if bool(key[5]) and area.size.x > 0.0 and area.size.z > 0.0:
		out.append(AABB(area.position - Vector3(0.0, BrickLattice.PLATE, 0.0),
			area.size + Vector3(0.0, BrickLattice.PLATE + FloorLayer.STUD_HIGH, 0.0)))
	return out


static func _whole_of(boxes: Array[AABB]) -> AABB:
	var whole := AABB()
	for n: int in boxes.size():
		whole = boxes[n] if n == 0 else whole.merge(boxes[n])
	return whole


## [param box] into [param cells] (a cell's index to the box of what lies in
## it), [param whole] cut into [constant SHAPE_CELLS] each way.
static func _cell_in(cells: Dictionary, box: AABB, whole: AABB) -> void:
	var cell: Vector3 = (whole.size / float(SHAPE_CELLS)).max(Vector3.ONE * 0.001)
	var low: Vector3i = Vector3i(((box.position - whole.position) / cell).floor()).clamp(
		Vector3i.ZERO, Vector3i.ONE * (SHAPE_CELLS - 1))
	var high: Vector3i = (Vector3i(((box.end - whole.position) / cell).ceil()) - Vector3i.ONE).clamp(
		low, Vector3i.ONE * (SHAPE_CELLS - 1))
	for k: int in range(low.z, high.z + 1):
		for j: int in range(low.y, high.y + 1):
			for i: int in range(low.x, high.x + 1):
				var at := AABB(whole.position + Vector3(i, j, k) * cell, cell)
				var inside: AABB = box.intersection(at)
				if not inside.has_volume():
					continue
				var n: int = i + SHAPE_CELLS * (j + SHAPE_CELLS * k)
				cells[n] = (cells[n] as AABB).merge(inside) if cells.has(n) else inside


## The corners of [param cells]' boxes ([method _cell_in]), but for a cell
## with a filled cell on all six sides.
static func _shape_of(cells: Dictionary, whole: AABB) -> PackedVector3Array:
	var out := PackedVector3Array()
	var last: int = SHAPE_CELLS - 1
	for n: int in cells:
		var i: int = n % SHAPE_CELLS
		var j: int = (n / SHAPE_CELLS) % SHAPE_CELLS
		var k: int = n / (SHAPE_CELLS * SHAPE_CELLS)
		if i > 0 and i < last and j > 0 and j < last and k > 0 and k < last \
				and cells.has(n - 1) and cells.has(n + 1) \
				and cells.has(n - SHAPE_CELLS) and cells.has(n + SHAPE_CELLS) \
				and cells.has(n - SHAPE_CELLS * SHAPE_CELLS) and cells.has(n + SHAPE_CELLS * SHAPE_CELLS):
			continue
		var box: AABB = cells[n]
		for corner: int in 8:
			out.append(box.get_endpoint(corner))
	if out.is_empty() and whole.has_volume():
		for corner: int in 8:
			out.append(whole.get_endpoint(corner))
	return out


## Where a part may stand on the ground in Simple's world, seen from above:
## the floor's area, or with no floor the model's own footprint. A part off it is offered
## only where it stands on a part ([method _offered]).
func _ground_rect() -> Rect2:
	_know_world()
	return _ground_kept


func _know_world() -> void:
	var key: Array = _world_now()
	if not key.is_empty() and key != _world_key:
		_know_world_from(key, app.call("_model_bounds"))


## The model as Simple's world is known for: [] with no model.
func _world_now() -> Array:
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var store: ModelStore = DocumentManager.active_doc(app).store
	var floor: FloorLayer = app.get("_floor")
	if world == null or store == null:
		return []
	var area: AABB = floor.area if floor != null and store.model_floor.kind != ModelFloor.NONE else AABB()
	return [world.generation(), world.revision, world.brick_count(), store.scenery.size(), area]


## [method _know_world] with what is built read a slice a frame
## (FramePace), as Main._model_bounds reads it at once: read in the frame of
## the switch, Orthanc's 10,101 parts were 31 ms of it (simple3 T6). False
## when Simple was left or the model changed meanwhile.
func _know_world_paced() -> bool:
	var key: Array = _world_now()
	if key.is_empty() or key == _world_key:
		return not key.is_empty()
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var scenery: Dictionary = (DocumentManager.active_doc(app).store as ModelStore).scenery
	var library: PartLibrary = app.get("_library")
	var pace := FramePace.new(FramePace.LIGHT_US, FramePace.LIGHT_SHARE)
	var built := AABB()
	var first: bool = true
	for brick: BrickWorld.Brick in world.bricks():
		if pace.due():
			await pace.next()
			if not _up() or _world_now() != key:
				return false
		if scenery.has(brick.id):
			continue
		var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
		if part == null:
			continue
		var box: AABB = brick.transform * part.bounds
		built = box if first else built.merge(box)
		first = false
	_know_world_from(key, built)
	return true


func _know_world_from(key: Array, built: AABB) -> void:
	_world_key = key
	var area: AABB = key[4]
	var box := AABB()
	var ground := Rect2()
	if area.size.x > 0.0 and area.size.z > 0.0:
		# The plates' tops are the ground; their studs and their thickness
		# round it, as they are drawn.
		box = AABB(area.position - Vector3(0.0, BrickLattice.PLATE, 0.0),
			area.size + Vector3(0.0, BrickLattice.PLATE + FloorLayer.STUD_HIGH, 0.0))
		ground = Rect2(area.position.x, area.position.z, area.size.x, area.size.z)
	if built.size.length_squared() > 0.0:
		box = built if box.size == Vector3.ZERO else box.merge(built)
		# With no floor, the model's own footprint is its ground; never
		# added to a floor's, or each part put at its edge would widen it.
		if ground.size == Vector2.ZERO:
			ground = Rect2(built.position.x, built.position.z, built.size.x, built.size.z)
	if box.size == Vector3.ZERO:
		box = app.call("_built_bounds")
	_box_kept = box
	_ground_kept = ground


## Whether the ghost, or what a finger carries, stands where Simple offers a
## part: on the plate (in Simple's world, [method _ground_rect]) or on a
## part. Off it, beyond the plate's edge or out at the horizon, the studio's
## own aim had found the endless ground (S2: a tray drag let go over the sky
## put a brick 56 studs off): refused there as over the tray.
func _offered() -> bool:
	var builder: Builder = DocumentManager.active_doc(app).builder
	if builder == null or not builder.has_preview():
		return false
	# On Build your first model's glow: where it goes, held by what the guide
	# builds round it (the car's plate held where it will stand, its wheel
	# holders under it: nextbuild). Refused there, Simple's car stopped at
	# its first part.
	var shell: Shell = app.get("_shell") if app != null else null
	if shell != null and shell.first_build != null and shell.first_build.holds_hand(builder):
		return true
	var middle: Vector2
	if builder.is_carrying():
		# Over the ground's top: only standing on a part (Carry.rests).
		if not builder.carrying.stands_on_ground(builder):
			return builder.carrying.rests(builder)
		var pivot: Vector3 = builder.carrying.pivot()
		middle = Vector2(pivot.x, pivot.z)
	else:
		var box: AABB = _ghost_box()
		if box.size == Vector3.ZERO:
			return false
		# Its foot over the ground's top: only standing on a part, or held on
		# a joint (a wheel on its axle). Whatever face it was aimed at: the
		# builder stands it so in Simple (Builder.stands_only), and this
		# refuses any way it might not (a floating brick is never offered).
		if box.position.y > float(Builder.GROUND_CELL * BrickLattice.CELL) + ON_GROUND:
			return builder.is_on_joint() or _stands(builder)
		middle = Vector2(box.get_center().x, box.get_center().z)
	var ground: Rect2 = _ground_rect()
	return ground.size != Vector2.ZERO and ground.grow(0.5).has_point(middle)


## LDU over the ground's top a foot still stands on it: under a plate's
## height, so a part on a plate never counts.
const ON_GROUND := 4.0


## Whether the part in [param builder]'s hand, where its ghost is, stands on
## what is under it: its cover (the part's own shape, Builder.boxes_for) no
## higher over the highest surface under each of its columns than a stud's
## stop (BrickLattice.rise_onto, as Carry.rests asks of a group). A part put
## beside a side face at its height, hung under an overhang or on side studs
## stands over nothing. By its box, a part that is not one stood on what was
## under the room it has not: an inverted slope's box on a minifig's arm or a
## double slope's ridge under its sloped underside, the part 14 to 18 LDU over
## them (bigghost, 2026-11-28).
func _stands(builder: Builder) -> bool:
	var cover: PackedInt32Array = builder.boxes_for(builder.library.mesh_for(builder.held_part),
		builder.ghost_transform())
	if cover.is_empty():
		return false
	return builder.lattice.rise_onto(cover, Builder.GROUND_CELL) >= -STUD_STOP_CELLS


## Cells a part may stand over the surface under it: a cone's or a dome's
## stud stop lifts what goes on it 4 or 6 LDU (Builder.stud_feet_lift).
const STUD_STOP_CELLS := 3


## How far back the view may go: where a stud is LEAST_STUD points, or the
## model's own framed distance [param framed] and a little more.
func _set_far(framed: float) -> void:
	var camera: CadCamera = app.get("_camera")
	var tall: float = get_viewport().get_visible_rect().size.y
	var lens: float = 2.0 * tan(deg_to_rad(camera.fov) * 0.5)
	var studs: float = BrickLattice.STUD * tall / (lens * LEAST_STUD * _k)
	camera.max_distance = maxf(studs, framed * 1.1)


func fit() -> void:
	_frame()


## A new model in Simple: on the sketch's plate, the moment begun afresh and
## framed (ModelBar.started_new).
func new_sketch() -> void:
	_sketch()
	reset(true)


## The least a stud can be drawn now, in points, as far back as the view may
## go: for a check.
func least_stud_points() -> float:
	var camera: CadCamera = app.get("_camera")
	var tall: float = get_viewport().get_visible_rect().size.y
	var lens: float = 2.0 * tan(deg_to_rad(camera.fov) * 0.5)
	return BrickLattice.STUD * tall / (lens * camera.max_distance * _k)


static func _pose(camera: CadCamera) -> Array:
	return [camera.get("_target_yaw"), camera.get("_target_pitch"), camera.get("_target_distance"),
		camera.get("_target_focus"), camera.get("_target_frame")]


## The view put at [param pose] at once, the target and the camera alike.
static func _set_pose(camera: CadCamera, pose: Array) -> void:
	camera.set("_target_yaw", pose[0])
	camera.set("_target_pitch", pose[1])
	camera.set("_target_distance", pose[2])
	camera.set("_target_focus", pose[3])
	camera.set("_target_frame", pose[4])
	camera.call("_apply", 1.0)


## What Simple leaves alone said once a model, plainly.
func _tell_left_alone() -> void:
	var world: BrickWorld = DocumentManager.active_doc(app).world
	# Not while a big model is still being laid: counted once it is whole
	# (its open's end, ModelBar.opened).
	if world == null or _told_left.has(world.generation()) or (DocumentManager.active_doc(app).store as ModelStore).laying:
		return
	# Counted once a model, none or some: a switch back and forth on a set
	# of thousands counts nothing again.
	var generation: int = world.generation()
	_told_left[generation] = true
	# A slice a frame (FramePace's light slices), from the frame after the
	# switch: counted in it, Orthanc's 10,101 parts were most of an 84 ms
	# frame at the press (T6).
	var pace := FramePace.new(FramePace.LIGHT_US, FramePace.LIGHT_SHARE)
	await pace.next()
	var alone: int = 0
	var parts: int = 0
	var whys: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if pace.due():
			await pace.next()
			if not _up() or world.generation() != generation:
				# Left before it was counted: counted again next time.
				_told_left.erase(generation)
				return
		if world.get_brick(brick.id) == null or (DocumentManager.active_doc(app).store as ModelStore) \
				.scenery.has(brick.id):
			continue
		parts += 1
		var why: String = left_alone(brick.id)
		if not why.is_empty():
			alone += 1
			whys[why] = int(whys.get(why, 0)) + 1
	if alone == 0 or not _up():
		return
	# None of it Simple's to change: why in one line, and Full offered
	# (uxaudit6 item 5).
	if alone == parts:
		_offer_full(alone, whys)
		return
	# One short sentence a person would say, what to do first: a phone's
	# status line is one line (PhoneShell._lay_strip). "Simple leaves 2 parts
	# alone: Full changes them · in sub-assemblies, locked, tilted or bendy"
	# read as a rule, not a word to the builder (uxaudit5). Why each one is
	# left is said when it is tapped (left_alone).
	_say(atr(Language.count(alone, "%d part can only be changed in Full",
		"%d parts can only be changed in Full")) % alone, 6000)


## Why Simple can change none of a model, in one line, by what it leaves its
## every part alone for (left_alone); several reasons, the line naming all.
const WHOLE_WHY: Dictionary = {
	"sub-assembly": "Its %d parts are all in sub-assemblies, which Full edits.",
	"locked": "Its %d parts are all locked, which Full unlocks.",
	"tilted": "Its %d parts are all tilted off the studs' way, which Full moves.",
	"bendy": "Its %d parts are all bendy, which Full shapes.",
	"": "Its %d parts are in sub-assemblies, locked, tilted or bendy, which Full changes.",
}


## Simple can change none of the model (the orrery: its 502 parts all in
## sub-assemblies): why, in one line, with Open in Full, once a model. It said
## "Simple leaves 502 parts alone: Full changes them" on the line for six
## seconds, cut to that on a phone, and every tap on a part was refused after
## it (uxaudit6 item 5).
## Offered (BwToast), never asked: nothing waits on it, as Simple still shows,
## steps, saves and shares such a model. As a question (BwDialog) it came up
## unasked a second or more after the switch and held the window, so the next
## press anywhere only put it away: Share at 1280 opened nothing (sharesimple,
## rel-m456), as Next in the steps did not step (3c840f631).
func _offer_full(alone: int, whys: Dictionary) -> void:
	var why: String = str(whys.keys()[0]) if whys.size() == 1 else ""
	var line: String = "%s. %s" % [atr("Simple can't change this model"),
		atr(str(WHOLE_WHY.get(why, WHOLE_WHY[""]))) % alone]
	_full_offer = BwToast.say(self, line, atr("Open in Full"), _open_full_offered)


## Simple's Open in Full pressed: Full, if Simple is still up.
func _open_full_offered() -> void:
	_full_offer = null
	if _up():
		app.call("use_controls", &"full")


## Why Simple leaves [param brick_id] alone, or "" when it can edit it: one
## locked in Full, a part of a sub-assembly or a figure, one tilted off the
## studs' way or turned off a quarter, or a piece of a bendy part. Locked
## first: every verb under Simple's refuses a locked part, and counted as
## one Simple may act on, a tap on it chose nothing and said nothing (T3).
func left_alone(brick_id: int) -> String:
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var store: ModelStore = DocumentManager.active_doc(app).store
	var builder: Builder = DocumentManager.active_doc(app).builder
	var brick: BrickWorld.Brick = world.get_brick(brick_id) if world != null else null
	if brick == null or store.scenery.has(brick_id):
		return ""
	if builder.is_locked(brick_id):
		return "locked"
	if not brick.unit.is_empty() or not brick.group.is_empty() or builder.takes(brick_id).size() > 1:
		return "sub-assembly"
	if Flex.kind_of_piece(brick.part_id) != "" or Bands.is_piece_id(brick.part_id):
		return "bendy"
	var basis: Basis = brick.transform.basis.orthonormalized()
	if basis.y.dot(Vector3.UP) < 0.999 or (absf(basis.x.x) < 0.999 and absf(basis.x.z) < 0.999):
		return "tilted"
	return ""


# -- the colours and the tray ---------------------------------------------------


func _on_swatch(code: int) -> void:
	_colour = code
	var builder: Builder = DocumentManager.active_doc(app).builder
	if builder != null:
		builder.held_color = code
		# A brick chosen takes it: the recolour, one step to undo.
		var ids: Array = acts_on()
		if not ids.is_empty() and not builder.is_carrying():
			_pick(ids)
			var painted: int = builder.paint_selection(code)
			if painted > 0:
				counts["painted"] += 1
				_edited()
				_say(atr("Painted %s") % _colour_name(code))
	_paint_swatches()
	_dress_tiles()
	if _more != null and _more.is_open():
		if _more.kind == SimpleMore.COLOUR_SHEET:
			_more.close()
		else:
			_more.recolour(code)


func _on_group(n: int) -> void:
	if n == _group:
		return
	_group = n
	# The row of parts made again alone, the tray around it kept, so the
	# kinds' track slides its choice to the one pressed (BwSegmented).
	if _parts_row != null and is_instance_valid(_parts_row) and _segments.size() > 0:
		var first: int = 0
		for segmented: BwSegmented in _segments:
			var count: int = segmented.options.size()
			segmented.selected = n - first if n >= first and n < first + count else -1
			first += count
		_fill_parts_row()
		# A part chosen whose tile is no longer in the row shown is let go of,
		# as a tray made again lets it go (_rebuild).
		if not _chosen.is_empty() and not _row.has(_chosen):
			_unchoose()
		_note_moves.call_deferred()
	else:
		_rebuild()
	# The sheet of more, up, shows the group's parts now.
	if _more != null and _more.is_open() and _more.kind != SimpleMore.COLOUR_SHEET:
		_more.show_kind(n)


func _paint_swatches() -> void:
	for swatch: Button in _swatches:
		var code: int = int(swatch.get_meta("colour"))
		# The colour is the swatch's picture, its dot (PartsDock.swatch_icon);
		# the chosen one pressed, on the accent's edge (SwatchButton). Made
		# once a colour and size (PartsDock keeps them), so asked each time.
		swatch.icon = _colour_dot(code, _swatch_side - 10.0)
		swatch.set_pressed_no_signal(code == _colour)
	_paint_well()


## [param code]'s dot, [param across] points wide: the parts browser's
## swatch (PartsDock.swatch_icon), round, smooth at the window's density.
func _colour_dot(code: int, across: float) -> Texture2D:
	var library: PartLibrary = app.get("_library")
	# On the tray's ground (Sheet's panel): black on the dark tray and white
	# on the light one rimmed, or they were lost in it.
	return PartsDock.swatch_icon(library.color(code) if library != null else null, p(across),
		Icons.density(self), true,
		BwTokens.colour("panel", BwTheme.dark))


## Each part's tile, the chosen one pressed (CardButton's, on the accent's
## edge).
func _dress_tiles() -> void:
	for tile: Control in _tiles:
		(tile as Button).set_pressed_no_signal(str(tile.get_meta("part")) == _chosen)


## A tile's picture asked for in the colour chosen, until it is drawn: the
## tile keeps the picture it had in the colour before until this one fades
## in over it (ThumbTile).
func _picture_tiles() -> void:
	var thumbnails: PartThumbnails = app.get("_thumbnails")
	if thumbnails == null:
		return
	for n: int in _tiles.size():
		var part: String = str(_tiles[n].get_meta("part"))
		if _drawn_in.get(n, []) == [part, _colour]:
			continue
		var tile: ThumbTile = _pictures[n]
		if tile.part_id != part or tile.color_code != _colour:
			tile.show_part(part, _colour, false, true)
			ThumbTile.sketch_for(tile, thumbnails)
		var picture: ImageTexture = thumbnails.request(part, _colour)
		if picture != null:
			tile.show_picture(picture, _drawn_in.has(n))
			_drawn_in[n] = [part, _colour]


## A press, a drag and a let-go on a brick's tile, by a finger (as Godot
## raises a click from it) or a mouse: a drag carries it over the model, a
## tap chooses it for taps on the model.
func _tile_input(event: InputEvent, tile: Control, part: String) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		tile.accept_event()
		return
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		tile.accept_event()
		if button.pressed:
			_tray_part = part
			_tray_from = button.global_position
			_tray_travel = 0.0
			_tray_dragging = false
			return
		if _tray_part != part:
			return
		_tray_part = ""
		if not _tray_dragging:
			_tap_tile(part)
			return
		_tray_dragging = false
		_drop_from_tray(_aimed(button.global_position, p(RAMP)), button.global_position)
		return
	if motion != null and _tray_part == part and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		tile.accept_event()
		_tray_travel = maxf(_tray_travel, motion.global_position.distance_to(_tray_from))
		if not _tray_dragging and _tray_travel > p(SLOP):
			_tray_dragging = true
			if _more != null and _more.is_open():
				_more.close()
			_pick([])
			_take(part)
		if _tray_dragging:
			_aim(_aimed(motion.global_position, p(RAMP)))


## A press in the tray beside every tile, in a gap or its edge: the
## nearest tile's, as a fingertip is wider than the gap (simplep1's walk 1:
## the hurried newcomer's drags began on the tray's edge 5 times in 10).
func _foot_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var touch := event as InputEventScreenTouch
	var pressed_at: Vector2 = Vector2.INF
	if button != null and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		pressed_at = button.global_position
	elif touch != null and touch.pressed:
		pressed_at = _foot.get_global_transform() * touch.position
	if pressed_at.x < INF:
		_foot_tile = tile_at(pressed_at)
	if _foot_tile != null and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		_foot.accept_event()
		return
	if _foot_tile != null and event is InputEventMouse:
		_tile_input(event, _foot_tile, str(_foot_tile.get_meta("part")))
		if button != null and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
			_foot_tile = null


## The tile a press at [param point] is on, or the nearest within the gaps
## and the tray's edge: null for none.
func tile_at(point: Vector2) -> Control:
	var found: Control = null
	var best: float = p(MARGIN + 2.0)
	for tile: Control in _tiles:
		var rect: Rect2 = tile.get_global_rect()
		var off: Vector2 = (rect.get_center() - point).abs() - rect.size * 0.5
		var away: float = maxf(off.x, off.y)
		if away <= best:
			best = away
			found = tile
	return found


func _tap_tile(part: String) -> void:
	counts["tapped"] += 1
	_ghost_shown = false
	if _more != null and _more.is_open():
		_more.close()
	_chosen = "" if _chosen == part else part
	_dress_tiles()
	if not _chosen.is_empty():
		_pick([])
		_take(_chosen)
		var builder: Builder = DocumentManager.active_doc(app).builder
		if builder != null:
			builder.hide_preview()
	else:
		_put_hand_away()


## The tray's choice let go of: Build your first model empties the hand once
## the house stands, for its Save (FirstBuild).
func choose(part: String, _colour_too: int = -1) -> void:
	if part.is_empty():
		_unchoose()


## Whether Build your first model's card asks for the part in hand turned
## (FirstBuild's turn lesson): Rotate shows by the thumb with no brick chosen,
## the one way a finger turns the part in hand (Turn turns it first). On a
## phone the card asked for Rotate where there was none, and the house
## stopped at its third part (guidefix, first_build_probe --simple at 390).
func _guide_asks_turn() -> bool:
	var shell: Shell = app.get("_shell") if app != null else null
	return shell != null and shell.first_build != null and shell.first_build.guiding() \
		and shell.first_build.lesson == "turn"


## Whether Build your first model has its ghost under [param at] with the
## part in hand: a finger's first tap there puts it down.
func _guide_catches(at: Vector2) -> bool:
	var shell: Shell = app.get("_shell") if app != null else null
	if shell == null or shell.first_build == null or not shell.first_build.guiding():
		return false
	return shell.first_build.catches(at, _held())


## [param part] in hand in the colour chosen, as the bin's pick has it, and
## the way the tray shows it: upright, unturned, held by no joint. Full's
## hand kept those of the part it last had (a part laid on its side in Full
## came out of the tray on its side, a part Simple then left alone); a turn
## given in Simple (R) is kept until another part is taken.
func _take(part: String) -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	if builder == null:
		return
	# A tray pick lets go of anything carried first: a copy kept in hand was
	# put down by the next drag in place of the part dragged (w5rev F3a).
	builder.empty_hand()
	builder.held_color = _colour
	if _tray_hand != part or builder.held_part != part \
			or str((app.get("_verbs") as EditVerbs).mode) != "place":
		app.call("_on_part_chosen", part)
		builder.held_face = "up"
		builder.held_rotation = 0
		_tray_hand = part
	builder.held_color = _colour


## Where a finger at [param at] aims the ghost, [param travel] points into
## its drag: over it by [member lift_points], eased in. A mouse's pointer
## hides nothing, and aims where it points.
func _aimed(at: Vector2, travel: float) -> Vector2:
	if _mouse_now():
		return at
	var eased: float = clampf(travel / p(RAMP), 0.0, 1.0)
	return at + Vector2(0.0, -p(lift_points) * eased)


## Whether the pointer at work is a mouse's, not a finger's.
func _mouse_now() -> bool:
	return _mouse or (not _tray_part.is_empty() and _touches.is_empty() and not Phone.on())


## The ghost aimed at [param at]: on the nearest legal studs in Simple's
## world, or out of sight over the interface and off the world (S2).
func _aim(at: Vector2) -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	if builder == null:
		return
	_aimed_on = _model_now()
	if _over_ui(at):
		builder.hide_preview()
		return
	app.call("_refresh_preview", at)
	if builder.has_preview() and not _offered():
		builder.hide_preview()


func _drop_from_tray(at: Vector2, finger: Vector2, from: String = "tray") -> void:
	_acted()
	var builder: Builder = DocumentManager.active_doc(app).builder
	_ghost_shown = false
	last_drop = {"aimed": at, "put": [], "from": from}
	if builder == null:
		return
	if _over_ui(at) or _foot.get_global_rect().has_point(finger) or (DocumentManager.active_doc(app).store as ModelStore).laying \
			or (_start != null and _start.state == "laying"):
		# Let go over the tray: put back, nothing down. Let go anywhere else
		# that puts nothing down says why (appwalk3 F5: a drop that put
		# nothing down said nothing): aimed over a button, or the model still
		# being laid out as it opens.
		counts["cancelled"] += 1
		last_drop["why"] = "over the tray"
		if not _foot.get_global_rect().has_point(finger):
			if (DocumentManager.active_doc(app).store as ModelStore).laying:
				last_drop["why"] = "still opening"
				_say_why(atr("The model is still opening: put it down in a moment"))
			else:
				last_drop["why"] = "over a button"
				_say_why(atr("Put it on the plate or on a brick"))
		_put_hand_away()
		return
	_place_at(at)
	_put_hand_away()


## One of the part in hand put down where [param at] aims, seated, or
## refused and said so: off Simple's world nothing goes down (S2).
func _place_at(at: Vector2) -> void:
	app.call("_aim_at", at)
	_put_down()


## A place refused, whoever asked it: a drop, a move let go, a copy tapped
## down here, a key, a session's open_model (Builder.refuse, through Main).
## The Builder has let go of what was in hand already, the model as it was;
## this says why on Simple's line, in its own words, and counts it.
func refused(outcome: Dictionary) -> void:
	var why: String = str(outcome.get("why", ""))
	if why == Builder.OFF_PLATE or why == Builder.NOWHERE:
		_off_world()
	else:
		counts["refused"] += 1
		last_drop["why"] = "no room"
		_say_why(atr("No room there"))


## A part let go of off Simple's world: nothing put down, said why.
func _off_world() -> void:
	counts["cancelled"] += 1
	last_drop["why"] = "off the plate"
	_say_why(atr("Put it on the plate or on a brick"))


## One of the part in hand put down where its ghost stands, seated, or
## refused and said so; a ghost off Simple's world, whoever aimed it,
## puts nothing down.
func _put_down() -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	# No ghost at all (aimed at nothing to stand on) is off the world too: it
	# said "No room there" over empty space (walk4, appwalk3 F5).
	if not builder.has_preview() or not _offered():
		builder.hide_preview()
		builder.refuse(Builder.OFF_PLATE)
		return
	last_drop["valid"] = builder.can_place()
	last_drop["ghost"] = builder.ghost_transform()
	# Refused where it has no room: the Builder's one outcome, said here by
	# [method refused].
	var id: int = builder.place() if builder.can_place() else builder.refuse(Builder.NO_ROOM)
	if id != 0:
		counts["put"] += 1
		last_drop["put"] = [id]
		_seat([id])


## Nothing in hand once a drop is done, unless a tap chose a brick: the
## ghost goes, and the tool is Select's again, so nothing a finger does
## next puts a part down by itself.
func _put_hand_away() -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	if builder == null or verbs == null:
		return
	builder.hide_preview()
	if _chosen.is_empty() and verbs.mode == "place":
		verbs.set_mode("select")
	elif not _chosen.is_empty():
		_take(_chosen)
		builder.hide_preview()


## The part a tap on the model puts down: the tray's choice, or a part in
## hand to put down that Simple did not choose (kept through the switch from
## Full, or picked by a key), so it has a ghost and goes down as the tray's
## would. Empty when none.
func _held() -> String:
	if not _chosen.is_empty():
		return _chosen
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	if builder == null or verbs == null or builder.is_carrying() or verbs.mode != "place":
		return ""
	return builder.held_part


## Whether a tap's ghost is up, waiting for a tap on it to go down, on the
## model it was aimed on. Aimed before an Undo took the brick it stood on, a
## tap on it put a brick down in the air (T2): the model changed under it,
## it is no ghost to tap, and [method _process] takes it down.
func ghost_waits() -> bool:
	var builder: Builder = DocumentManager.active_doc(app).builder
	return _ghost_shown and builder != null and builder.has_preview() and not _held().is_empty() \
		and _aimed_on == _model_now()


## The ghost's box on the screen; empty while there is none.
func ghost_rect() -> Rect2:
	var box: AABB = _ghost_box()
	if box.size == Vector3.ZERO:
		return Rect2()
	var camera: CadCamera = app.get("_camera")
	var rect := Rect2(camera.unproject_position(box.position), Vector2.ZERO)
	for n: int in 8:
		rect = rect.expand(camera.unproject_position(box.get_endpoint(n)))
	return rect


func _ghost_box() -> AABB:
	var builder: Builder = DocumentManager.active_doc(app).builder
	if builder == null or not builder.has_preview():
		return AABB()
	var part: Lbm.PartMesh = builder.library.mesh_for(builder.held_part)
	return builder.ghost_transform() * part.bounds if part != null else AABB()


## Whether a finger at [param at] is on the shown ghost, with a fingertip's
## slack: its ray through the ghost's box grown by GHOST_SLACK. Not the box's
## rectangle on the screen, which round a brick seen corner on takes in
## studs beside it, where a tap meant to show it there instead.
func _on_ghost(at: Vector2) -> bool:
	if not ghost_waits():
		return false
	var camera: CadCamera = app.get("_camera")
	return _ghost_box().grow(GHOST_SLACK).intersects_ray(camera.ray_origin(at), camera.ray_normal(at)) != null


## The point on the screen that aims the ghost where it stands: the middle
## of its foot, on what it stands on.
func _ghost_foot() -> Vector2:
	var box: AABB = _ghost_box()
	var camera: CadCamera = app.get("_camera")
	return camera.unproject_position(Vector3(box.get_center().x, box.position.y, box.get_center().z))


## The tray's choice let go of, and the tool Select's again.
func _unchoose() -> void:
	if _chosen.is_empty():
		return
	_chosen = ""
	_dress_tiles()
	_put_hand_away()


# -- a selected brick's buttons --------------------------------------------------------


## What every verb of Simple acts on (a colour, Turn, Copy, Delete, a move,
## the keys it keeps): the parts chosen in Simple, by a finger's tap, the
## brick a finger moved, a copy or a paste put down; still on the model, and
## never a part Simple leaves alone. While Simple is up the selection is its
## own: Full's is set aside on the way in (entered), so what Full had chosen
## is never this (S1).
func acts_on() -> Array:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var world: BrickWorld = DocumentManager.active_doc(app).world
	if builder == null or world == null:
		return []
	var key: Array = [world.generation(), world.revision, builder.selection.hash()]
	if key != _acts_key:
		_acts_key = key
		_acts = []
		for id: Variant in builder.selection:
			if world.get_brick(int(id)) != null and left_alone(int(id)).is_empty():
				_acts.append(int(id))
	return _acts.duplicate()


## The selection made [param ids], each a part Simple may act on: what a tap,
## a move and Copy choose, and what every verb narrows it to before it acts.
func _pick(ids: Array) -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	if builder == null:
		return
	_picking = true
	var keep: Dictionary = {}
	for id: Variant in ids:
		if left_alone(int(id)).is_empty():
			keep[int(id)] = true
	if builder.selection.size() != keep.size() or not keep.keys().all(func(id: int) -> bool:
			return builder.selection.has(id)):
		# All at once: one change said, not one a part (a hold on a 40-high
		# stack redrew the outline 40 times in one frame, smrev F3).
		builder.select_bricks(keep.keys())
	_picking = false
	if _up() and not keep.is_empty():
		_chose_here = true


## The selection changed while Simple is up (a key's paste, an undo, a check):
## a choice made in Simple, kept to the parts it may act on. Only a part
## chosen is a choice: a selection emptied by the way (in a 390 window the
## tray's put by finger did) left Full coming back at the model's top, its
## x-ray off, instead of inside the sub-assembly it was editing. A part
## chosen and then deleted still counts, and Full comes back with none.
func _on_selection(count: int) -> void:
	if _picking or not _up():
		return
	if count > 0:
		_chose_here = true
	if not _prune_queued:
		_prune_queued = true
		_prune.call_deferred()


func _prune() -> void:
	_prune_queued = false
	var builder: Builder = DocumentManager.active_doc(app).builder
	if not _up() or builder == null or builder.is_carrying():
		return
	var ids: Array = acts_on()
	if ids.size() != builder.selection.size():
		_pick(ids)


## Turn: the brick chosen a quarter about up, where it stands, or slid a
## stud or so along its turned length where its neighbours leave it no room
## to turn in place (Builder.turn_selection_fitting). Where there is no room
## at all, what is in the way is lit and it stays as it was (the studio's
## turn takes it into hand instead, and a newcomer's next colour then painted
## nothing: appwalk's proposal 2).
func turn_selected() -> int:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	var ids: Array = acts_on()
	if builder == null or ids.is_empty() or builder.is_carrying():
		return 0
	_pick(ids)
	var turned: int = builder.turn_selection_fitting(1)
	if turned == 0:
		verbs.call("_flash", builder.refused_by)
		_say_why(atr("No room to turn it there"))
		return 0
	counts["turned"] += 1
	_edited()
	_say(atr("Turned"))
	return turned


## Copy: a copy put down beside the selection and selected, to be dragged
## where it goes (EditVerbs.duplicate_beside, Edit, Duplicate's); with no room
## beside, a copy in hand, put down by a tap or a drag.
func copy_selected() -> int:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	var ids: Array = acts_on()
	if builder == null or ids.is_empty() or builder.is_carrying():
		return 0
	_pick(ids)
	var copied: int = verbs.duplicate_beside()
	if copied > 0:
		counts["copied"] += 1
		if builder.is_carrying():
			_say(atr("Tap where the copy goes") if fingers() else atr("Click where the copy goes"))
		else:
			var put: Array = builder.selection.keys()
			_pick(put)
			_seat(put)
			_say(atr("A copy beside it: drag it where it goes"))
	return copied


## Delete: what Simple acts on taken off, one step to undo.
func delete_selected() -> int:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var ids: Array = acts_on()
	if builder == null or ids.is_empty() or builder.is_carrying():
		return 0
	_pick(ids)
	var gone: int = builder.remove_selection()
	if gone > 0:
		counts["deleted"] += 1
		_edited()
		_say(atr("Deleted"))
	return gone


## A key Simple keeps (Main.SIMPLE_KEEPS) that acts on parts or frames the
## view, run as Simple's own verb: Delete and Duplicate on what it acts on,
## Fit on its world, as its buttons do. True when it was one of those.
## The radial menu's items run here too (RadialRings): Turn as the Turn
## button turns, and a colour ("colour:4") as its swatch paints.
func run_key(command: String) -> bool:
	if command.begins_with("colour:"):
		_on_swatch(int(command.substr(7)))
		return true
	match command:
		"fit", "fit_model":
			fit()
		"rotate_held":
			# A brick in hand (the tray's, a copy) turns as ever, in hand,
			# whatever is selected (turns_in_hand).
			if acts_on().is_empty() or turns_in_hand():
				return false
			turn_selected()
		"delete":
			delete_selected()
		"duplicate":
			copy_selected()
		# Full's keys for finding a part (/) and a colour (Shift+C) open
		# Simple's sheets of every part and every colour, their search in
		# the keyboard's hands.
		"search":
			open_more(_group)
		"find_colour":
			open_more(SimpleMore.COLOUR_SHEET)
		# Full's keys for a picture or a model brought in as bricks (Ctrl+I)
		# and for asking Claude (Ctrl+Shift+K) are the empty plate's two offers,
		# where they are offered; else why not, and never Full's own.
		"brickify":
			if _from_picture != null and _from_picture.visible:
				start_from_picture()
			else:
				_say_why(atr("Start from a picture is offered on an empty plate"))
		"ask_claude":
			# The assistant off, its key is no key and says nothing of it
			# (12-06: AI quiet and opt-in).
			if not ShellPrefs.assistant_shown():
				pass
			elif _describe != null and _describe.visible:
				open_describe()
			elif _ask_open:
				_ask_field.grab_focus()
			else:
				_say_why(atr("Describe it is offered on an empty plate, with your own assistant connected"))
		_:
			return false
	return true


func _edited() -> void:
	var verbs: EditVerbs = app.get("_verbs")
	if verbs != null and verbs.edited.is_valid():
		verbs.edited.call()


func _run(what: String) -> void:
	reset(false)
	var shell: Shell = app.get("_shell")
	if shell != null:
		shell.run(what)


## Two fingers tapped undo and three redo, as Procreate's do: Shell's, as
## the phone's studio has them. A phone's own shell hears them there.
func _fingers_tapped(fingers: int) -> void:
	if not is_visible_in_tree() or app.get("_phone") != null:
		return
	var shell: Shell = app.get("_shell")
	if shell != null:
		shell.run_key("undo" if fingers == 2 else "redo")


## A finger tapped twice on the brick it selected turns it, as Turn does.
func _double_tapped(at: Vector2) -> void:
	if not is_visible_in_tree():
		return
	var verbs: EditVerbs = app.get("_verbs")
	var brick: int = verbs.brick_at(at)
	# A part in hand: its two taps showed it and put it down, and turn nothing.
	if brick != 0 and acts_on().has(brick) and _held().is_empty():
		turn_selected()


# -- words -----------------------------------------------------------------------------


## Whether the words say tap, a finger's, or click, a mouse's: a phone, or
## a screen that takes touch (as the first build's _touch says it). Simple
## on a desktop told a mouse "Tap the model to put one there" (desktopwalk,
## 12-15).
static func fingers() -> bool:
	return Phone.on() or DisplayServer.is_touchscreen_available()


## What a finger does here, or what was just said ([method _say]): the
## line's words before it keeps to facts ([method line]).
func hint() -> String:
	_first_key = ""
	_said_now = false
	# A hold says what comes next over what the hold's own choosing said
	# ("3 selected"): the finger is still down, waiting to be told.
	if _hold != 0 and not _moving:
		if _hold_alone:
			return _first("Let go for more like it")
		return _first("Let go for more like it · drag to lift the stack") if _hold_stack.size() > 1 \
			else _first("Let go for more like it · drag to move it")
	if Time.get_ticks_msec() < _said_until:
		_said_now = true
		return _said
	# Build your first model's card says the one next thing (FirstBuild): no
	# hint of the line's own under it.
	var guided: Shell = app.get("_shell") if app != null else null
	if guided != null and guided.first_build != null and guided.first_build.guiding():
		return ""
	var builder: Builder = DocumentManager.active_doc(app).builder
	var finger: bool = fingers()
	if _moving:
		return _first("Let go to put it down · over the bin to delete it")
	if _tray_dragging or (_ghost_drag and _travel > p(SLOP)):
		return _first("Let go to put it down")
	if builder != null and builder.is_carrying():
		return _first("Tap where the copy goes" if finger else "Click where the copy goes")
	if ghost_waits():
		return _first("Tap it to put it down · drag it to move it" if finger
			else "Click it to put it down · drag it to move it")
	if not _held().is_empty():
		return _first("Tap where it goes") if finger else _first("Click the model to put one there")
	# A picture being laid or a design at work: how far it has got.
	if _start != null and _start.busy() and not _start.said.is_empty():
		return _start.said
	if not acts_on().is_empty():
		return _first("Drag it to move it · tap a colour to paint it" if finger
			else "Drag it to move it · click a colour to paint it")
	return _first("Drag a brick onto the model · two fingers turn the view") if finger \
		else _first("Drag a brick onto the model · drag the view to turn it")


## The first-use hint [method hint] gave ("" for none), and whether it gave
## the words just said.
var _first_key: String = ""
var _said_now: bool = false
## The first-use hint the line last drew, and whether it may draw it.
var _drawn_key: String = ""
var _drawn_on: bool = false


## [param words], a gesture the line teaches, said in the language shown.
func _first(words: String) -> String:
	_first_key = words
	return atr(words)


## What the line over the model's foot draws: what is under way (a
## picture being laid), and each gesture's hint the first two times it
## comes on this device (ShellPrefs.first_use), then nothing. What was just
## said is a toast (BwToast), not the line: the line taught every gesture
## at every step for good, and said what happened over it.
func line() -> String:
	var words: String = hint()
	if _said_now:
		return ""
	if _first_key != _drawn_key:
		_drawn_key = _first_key
		_drawn_on = _first_key.is_empty() or ShellPrefs.first_use("simple: " + _first_key)
	return words if _drawn_on else ""


## Where a toast stands over Simple (BwToast.keep_clear): over the tray,
## the big buttons over it, and the line while it shows.
func toast_foot() -> float:
	var room: Vector2 = get_viewport().get_visible_rect().size
	var foot: float = _model_foot(room) - p(MARGIN + 4.0) - p(_big()) - p(8.0) \
		- (p(ACT + MARGIN) if _acts_raised else 0.0)
	if _pill != null and _pill.visible:
		foot = minf(foot, _pill.get_global_rect().position.y - p(8.0))
	return foot


## [param words] said: a toast (BwToast) unless [param toast] is off (the
## studio's own words, which the frame or the phone toasts already), kept
## [param ms] as what was just said.
func _say(words: String, ms: int = SAID_MS, toast: bool = true) -> void:
	_said = words
	_said_until = Time.get_ticks_msec() + ms
	_why_held = false
	# In the studio's frame what is said is the status line's (_tell_status),
	# on a touch screen the phone's (status_words): nothing over the model.
	if toast and not words.strip_edges().is_empty() and is_visible_in_tree() and not framed() \
			and not _bar_owns():
		BwToast.say(self, words)


## Why an act was refused, on the line until the next act. A refused move
## puts its brick back and chooses it again, and the selection's line that
## choosing raised (1 selected) stood over Put it on the plate or on a
## brick: a child was not told why the part did not move (sitereds390).
func _say_why(words: String) -> void:
	_say(words, WHY_MS)
	_why_held = true


## The next act begun (a finger or the mouse down, a key): a why said for
## the act before it is done with.
func _acted() -> void:
	if _why_held:
		_why_held = false
		_said_until = 0


## What the studio says (ModelBar.said), on Simple's line while it is up;
## never over a why (the selection's line its refusal's choosing raised).
func _hear(words: String) -> void:
	if not is_visible_in_tree() or words.strip_edges().is_empty():
		return
	if _why_held and Time.get_ticks_msec() < _said_until:
		return
	_say(Phone.touch_words(words) if Phone.on() else words, SAID_MS, false)


func _lay_pill() -> void:
	if _pill == null:
		return
	if framed():
		if _pill.visible:
			_pill.visible = false
		_tell_status()
		return
	# The phone's status line says it (status_words): no band of the model's.
	if _bar_owns():
		_band_now = Rect2()
		_band_rest = Rect2()
		return
	var words: String = line()
	var room: Vector2 = get_viewport().get_visible_rect().size
	var model_right: float = _model_right(room)
	var inner: float = minf(model_right - p(MARGIN * 2.0 + 24.0), p(420.0))
	var foot: float = _model_foot(room) - p(MARGIN + 4.0) - p(_big()) - p(8.0) \
		- (p(ACT + MARGIN) if _acts_raised else 0.0)
	# Never over Save, Share and Fit. With Turn, Copy and Delete a row up
	# (150% on a 390 phone) the line rose over them: German's three lines
	# hid Speichern and Teilen. Where the room between them and the buttons
	# under it is short of the line's band, the line steps aside (the
	# buttons say what they do).
	# Over the empty plate's offers where they meet the line's width.
	var foot_rest: float = foot
	if _offers_top < INF and _offers_left < (model_right + inner) * 0.5 + p(12.0):
		foot = minf(foot, _offers_top - p(8.0))
	# Under the row, and under the step bar and the notices, which come under
	# the row (_lay_out).
	var ceiling: float = maxf(_fit.position.y + _fit.size.y, notices_slot.position.y + notices_slot.size.y) \
		+ p(MARGIN) if _fit != null else 0.0
	# Under Describe it's field while it is open.
	if _ask_open and _ask != null:
		ceiling = maxf(ceiling, _ask.position.y + _ask.size.y + p(MARGIN))
	# A short window: under the step bar and a notice's line, from their left,
	# and no further down than the middle of the model's height, which stays
	# the model's (the note at SHORT_DOWN). Over the model's foot it parted
	# the model's room where it was tallest.
	var left: float = 0.0
	# A phone with a stack over the model's top (a short window, a set's steps
	# or a notice's line held upright too: uprightfit): at 390 x 844 its three
	# lines over the model's foot lay over Undo and Redo from 100% to 150%.
	var hang: bool = _stacked()
	# Upright with Save, Share and Fit under the bar, and no notice: the line
	# in the words' line between them, one line of it (_lay_out).
	var in_slot: bool = false
	if hang:
		left = notices_slot.position.x
		var stack: float = maxf(steps_slot.position.y + steps_slot.size.y,
			notices_slot.position.y + (notices_slot.size.y if notices_slot.visible else 0.0))
		if _notice_line != null and _notice_line.visible:
			stack = maxf(stack, _notice_line.position.y + _notice_line.size.y)
		ceiling = maxf(stack, _row_foot()) + p(MARGIN)
		var top: float = _header_foot()
		foot = top + (_model_foot(room) - top) * 0.5
		inner = minf(model_right - left - p(MARGIN * 2.0 + 24.0), p(420.0))
		if _row_under and not _tight and not (_notice_line != null and _notice_line.visible) \
				and not notices_slot.visible:
			in_slot = true
			ceiling = steps_slot.position.y + steps_slot.size.y
			foot = ceiling + p(Phone.TARGET)
	# Its place is a band of its own, as tall as the words it stands with say
	# (two lines at most), whatever it says: the model is framed clear of the
	# band (over_view), and words taller than it say their first part, then
	# the lines that fit, ended with an ellipsis. Its words change with every
	# act; laid to their height, the line's top rose over the model's foot
	# with a longer one, and left out of the room taken it lay across a
	# house's base plate on an iPad (framefit2).
	var band: float = foot - ceiling if in_slot else _band_tall(inner)
	_pill_room = (ceiling + band <= foot + 0.5) if hang or in_slot else (foot - band >= ceiling - 0.5)
	var header: float = _header_foot()
	var model_foot: float = _model_foot(room)
	if not _pill_room:
		_band_now = Rect2()
		_band_rest = Rect2()
	elif hang or in_slot:
		# From the model's room's top down to the band's foot, the stack over it
		# taken already.
		var bottom: float = (foot if in_slot else ceiling + band)
		_band_now = Rect2(0.0, header, model_right, maxf(bottom - header, 0.0))
		_band_rest = _band_now
	else:
		# From the band's top down to the room's foot: the line, and under it
		# Undo and Redo, or Turn, Copy, Delete and the bin, where they stand.
		_band_now = Rect2(0.0, foot - band, model_right, maxf(model_foot - foot + band, 0.0))
		_band_rest = Rect2(0.0, foot_rest - band, model_right, maxf(model_foot - foot_rest + band, 0.0))
	# What was just said (a why, the note on parts Simple leaves as they are)
	# is read whole for its moment: it rises from the band's foot as far as
	# the bars over it, the band, and so the model's framing, unmoved. Cut to
	# the band, that note lost "Full changes them" in every language, and a
	# why its reason (reds377).
	var said: bool = Time.get_ticks_msec() < _said_until and words == _said and _hold == 0
	var tall: float = maxf(band, foot - ceiling) if said and not in_slot else band
	var made: String = str([words, inner, band, tall])
	if made != _pill_made:
		_pill_made = made
		_pill_words.custom_minimum_size.x = inner
		_pill_words.max_lines_visible = -1
		_pill_words.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		var shown_words: String = words
		if _pill_tall(words, inner) > tall + 0.5 and words.contains(" · "):
			shown_words = words.get_slice(" · ", 0)
		if _pill_tall(shown_words, inner) > tall + 0.5:
			_pill_words.max_lines_visible = maxi(1, _pill_lines(shown_words, inner, tall))
			_pill_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_pill_words.text = shown_words
	var size_now: Vector2 = _pill.get_combined_minimum_size()
	if _pill.size != size_now:
		_pill.size = size_now
	# At the band's foot, or hung from its top, or in the middle of its slot.
	var y: float = ceiling if hang else foot - size_now.y
	if in_slot:
		y = ceiling + maxf(0.0, (foot - ceiling - size_now.y) * 0.5)
	var at := Vector2(left + (model_right - left - size_now.x) * 0.5, y)
	if _pill.position != at:
		_pill.position = at
	# Under a sheet of more, which has its own line, none.
	var shown: bool = not words.is_empty() and _pill_room and not (_more != null
		and _more.covers(_pill.get_global_rect().get_center()))
	if _pill.visible != shown:
		_pill.visible = shown


## In the studio's frame Simple's line is the status line's left (studio3):
## its own short hint ("Drag a brick onto the model · drag the view to turn
## it"), what it just said ("Simple leaves 2 parts as they are…"), or on the
## empty plate what to do first. Its pill floated over the model's foot, and
## the line's left said Full's Select hint, cut off.
func _tell_status() -> void:
	var shell: Shell = app.get("_shell")
	if shell == null or shell.status == null:
		return
	var words: String = hint()
	var counts: String = str(app.get("_counts_base"))
	if counts.begins_with("Nothing built yet") and not _said_now:
		words = counts
	if shell.status.idle_words != words:
		shell.status.idle_words = words


## How tall Simple's line's band is at [param inner] across ([method
## _lay_pill]): as tall as its words at rest (what a finger does next with
## nothing in hand) take, two lines at most; the same whatever it says.
func _band_tall(inner: float) -> float:
	var resting: String = atr("Drag a brick onto the model · two fingers turn the view") if Phone.on() \
		else atr("Drag a brick onto the model · drag the view to turn it")
	var font: Font = _pill_words.get_theme_font("font")
	var size: int = _pill_words.get_theme_font_size("font_size")
	var face: StyleBox = _pill.get_theme_stylebox("panel")
	var two: float = 2.0 * font.get_height(size) + _pill_words.get_theme_constant("line_spacing") \
		+ (face.get_minimum_size().y if face != null else 0.0)
	return minf(_pill_tall(resting, inner), two)


## How many lines of [param words] wrapped at [param inner] the line holds in
## [param room] units, its face's margins and all; 0 for none.
func _pill_lines(words: String, inner: float, room: float) -> int:
	var font: Font = _pill_words.get_theme_font("font")
	var size: int = _pill_words.get_theme_font_size("font_size")
	var face: StyleBox = _pill.get_theme_stylebox("panel")
	var spacing: float = _pill_words.get_theme_constant("line_spacing")
	var line: float = font.get_height(size) + spacing
	var free: float = room - (face.get_minimum_size().y if face != null else 0.0) + spacing
	var most: int = maxi(1, roundi(font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, inner,
		size).y / maxf(font.get_height(size), 1.0)))
	return mini(floori(free / maxf(line, 1.0)), most)


## How tall the line is with [param words] wrapped at [param inner], read
## from its font: the label's own size is the last words' until its panel
## lays it out again, and read so a line of two words measured a word to a
## row and stepped aside at 100% (fr, es on a 390 phone).
func _pill_tall(words: String, inner: float) -> float:
	var font: Font = _pill_words.get_theme_font("font")
	var size: int = _pill_words.get_theme_font_size("font_size")
	var text: Vector2 = font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, inner, size)
	var lines: int = maxi(1, roundi(text.y / maxf(font.get_height(size), 1.0)))
	var face: StyleBox = _pill.get_theme_stylebox("panel")
	return text.y + (lines - 1) * _pill_words.get_theme_constant("line_spacing") \
		+ (face.get_minimum_size().y if face != null else 0.0)


# -- a finger on the model ----------------------------------------------------------


## Whether the camera leaves the one finger down to this layer (CadCamera
## .finger_taken): always, one finger builds.
func finger_taken() -> bool:
	return true


## Whether Main leaves [param event] to this layer and the camera: every
## finger's touch and drag, the clicks Godot raises from them, and the
## mouse's buttons and moves over the model. The camera hears its own still
## (two fingers, the wheel, the right and middle buttons).
func takes(event: InputEvent) -> bool:
	if not is_visible_in_tree():
		return false
	return event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse


func _input(event: InputEvent) -> void:
	# Anything pressed (a finger, a button of the tray or the bar, a key) is
	# the next act.
	if _why_held and event.is_pressed() and not event.is_echo() and (event is InputEventScreenTouch
			or event is InputEventMouseButton or event is InputEventKey):
		_acted()
	if not is_visible_in_tree():
		return
	# A second finger while a brick is carried out of the tray: the view's,
	# and the brick goes back to the tray, as a second finger always puts
	# what the first had back. Counted before a press is routed below, so a
	# second finger on a moved control's old place puts it back too.
	var touch := event as InputEventScreenTouch
	if touch != null and touch.pressed:
		_touches[touch.index] = true
		if _touches.size() >= 2 and _tray_dragging:
			_tray_dragging = false
			_tray_part = ""
			counts["cancelled"] += 1
			last_drop = {"put": [], "from": "tray", "why": "a second finger"}
			_put_hand_away()
	elif touch != null:
		_touches.erase(touch.index)
	# A press where a control stood until a moment ago: that control's.
	if routed_press(event):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	# Nor while a picture's plates go down, a slice a frame: a part put among
	# them would fall between its one step's halves.
	if not is_visible_in_tree():
		return
	if (DocumentManager.active_doc(app).store as ModelStore).laying or (_start != null and _start.state == "laying"):
		_tapped_while_laying(event)
		return
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	if touch != null:
		if touch.pressed:
			if _finger == -1 and not _mouse:
				_press(touch.position, touch.index)
			elif _finger != -1:
				_second_finger()
		elif touch.index == _finger:
			_release(touch.position)
		elif _others > 0:
			_others -= 1
		return
	if drag != null:
		if drag.index == _finger and _others == 0:
			_drag(drag.position)
		return
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	# A finger's clicks are its touches' already.
	if (button != null and button.device == InputEvent.DEVICE_ID_EMULATION) \
			or (motion != null and motion.device == InputEvent.DEVICE_ID_EMULATION):
		return
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed and _finger == -1 and not _mouse:
			if bool(app.call("_over_panel_at", button.position)):
				return
			_mouse = true
			_press(button.position, -2)
		elif not button.pressed and _mouse:
			_release(button.position)
		return
	if motion != null:
		if _mouse:
			_drag(motion.position)
		elif (DocumentManager.active_doc(app).builder as Builder).is_carrying() or not _held().is_empty():
			# A copy in hand, or a brick chosen: its ghost where the mouse is.
			_aim(motion.position)


## The finger (or -2, the mouse) down on the model while it was being laid
## in; -1 when none.
var _laying_press: int = -1


## A tap or a click on the model while it is still being laid in, a part to
## put down in hand: nothing goes down (a part put among its slices would
## fall between its one step's halves), and that is said, as a drop from the
## tray says it. Unsaid, a tap then was the one way a brick in hand did
## nothing at all (ipadtap). A picture's plates going down say so on the
## start's own line.
func _tapped_while_laying(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var button := event as InputEventMouseButton
	var index: int = -1
	var at := Vector2.ZERO
	var pressed: bool = false
	if touch != null:
		index = touch.index
		at = touch.position
		pressed = touch.pressed
	elif button != null and button.button_index == MOUSE_BUTTON_LEFT \
			and button.device != InputEvent.DEVICE_ID_EMULATION:
		index = -2
		at = button.position
		pressed = button.pressed
	else:
		return
	if pressed:
		_laying_press = index if _laying_press == -1 and not _over_ui(at) else _laying_press
		return
	if index != _laying_press:
		return
	_laying_press = -1
	if _held().is_empty() or not (DocumentManager.active_doc(app).store as ModelStore).laying or _over_ui(at):
		return
	counts["cancelled"] += 1
	last_drop = {"aimed": at, "put": [], "from": "tap", "why": "still opening"}
	_say_why(atr("The model is still opening: put it down in a moment"))


func _press(at: Vector2, index: int) -> void:
	_acted()
	if _touches.size() > 1 or bool(app.call("_over_panel_at", at)):
		_mouse = false
		return
	_finger = index
	_down = at
	_at = at
	_travel = 0.0
	_hinted = false
	_others = 0
	_turning_view = false
	_left_one = 0
	_let_go_of_hold(true)
	_hold_moving = false
	_lift_refused = false
	_down_ms = Time.get_ticks_msec()
	_brick = _brick_near(at)
	# Down on the ghost a tap showed: the finger's to carry, not a brick's.
	_ghost_drag = index != -2 and _on_ghost(at)
	if _ghost_drag:
		_ghost_from = _ghost_foot()
		_brick = 0
	var builder: Builder = DocumentManager.active_doc(app).builder
	# A copy in hand rides the finger from where it comes down.
	if builder.is_carrying():
		_brick = 0
		_aim(_aimed(at, p(RAMP)))


## A second finger: the camera's. A part being moved goes back.
func _second_finger() -> void:
	_others += 1
	_brick = 0
	_let_go_of_hold(true)
	if _ghost_drag:
		# The shown ghost carried: put back, as a second finger puts back
		# what the first had.
		_ghost_drag = false
		_ghost_shown = false
		(DocumentManager.active_doc(app).builder as Builder).hide_preview()
		counts["cancelled"] += 1
		last_drop = {"put": [], "from": "tap", "why": "a second finger"}
	if _moving:
		_moving = false
		_hold_moving = false
		var verbs: EditVerbs = app.get("_verbs")
		verbs.put_away()
		counts["cancelled"] += 1
		last_drop = {"put": [], "from": "model", "why": "a second finger"}
		_moved_from.clear()
		_put_hand_away()


func _drag(at: Vector2) -> void:
	_at = at
	_travel = maxf(_travel, at.distance_to(_down))
	var builder: Builder = DocumentManager.active_doc(app).builder
	if _ghost_drag:
		# The ghost moves as the finger does, from where it stood, and comes
		# up over the finger as the drag goes on, as one out of the tray.
		if _travel > p(SLOP):
			_aim(_aimed(_ghost_from + (at - _down), _travel))
		return
	if not _moving and _brick != 0 and _travel > p(SLOP) and not _lift_refused:
		_start_move()
	if _moving:
		_aim(_aimed(at, _travel))
		_bin_lit(at)
		return
	if _lift_refused:
		# Refused, and said why: the finger moves nothing else, the view too.
		return
	if builder.is_carrying():
		_aim(_aimed(at, p(RAMP)))
		return
	if _mouse:
		# A mouse has no second finger: its left drag on nothing turns the
		# view. On a part it waits for the slop that lifts the part: a slow
		# mouse's first 4 to 10 points turned the view as well, and the view
		# went on turning under the part carried (a held stack at 1280).
		if _brick == 0 and not _turning_view and _travel > p(4.0):
			_turning_view = true
			counts["view_turns"] += 1
			(app.get("_camera") as CadCamera).begin_drag(MOUSE_BUTTON_LEFT, _down, "turn")
		return
	# One finger on nothing: nothing moves; once, how the view turns.
	if _brick == 0 and not _hinted and _travel > p(36.0):
		_hinted = true
		counts["hints"] += 1
		_say(atr("Two fingers turn the view"))


## The press's brick lifted to follow the finger, alone of what is chosen
## (a drag acts on the brick the finger moved, S1), with what rests on it
## unless that is a part Simple leaves alone.
func _start_move() -> void:
	var camera: CadCamera = app.get("_camera")
	var verbs: EditVerbs = app.get("_verbs")
	var builder: Builder = DocumentManager.active_doc(app).builder
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var store: ModelStore = DocumentManager.active_doc(app).store
	_unchoose()
	var held: bool = _hold == _brick and _brick != 0
	# Held still first: the part and everything standing on it, as a hand
	# lifts them, one lift (EditVerbs.drag_start's, Full's own), chosen after.
	_let_go_of_hold(false)
	_pick([_brick])
	var found: Dictionary = Carry.riders(world, builder.lattice, builder.selection.keys(), store.scenery,
		builder.takes, builder.locked)
	var alone: bool = false
	for rider: Variant in found["riders"]:
		if not left_alone(int(rider)).is_empty():
			alone = true
	# A sticker on a part's side is no rider (nothing stands on it), and
	# Simple leaves it as it is: lifted without it, it hung over nothing
	# (smrev N1). It stops the lift as such a rider does.
	if held and not alone:
		for film: int in builder.films_on([_brick] + Array(found["riders"]), builder.sticker_films()):
			if not left_alone(film).is_empty():
				alone = true
	if held and alone:
		# A part Simple leaves as it is (on its side from Full, locked, in a
		# sub-assembly) stands on it: lifted, it would come apart from the
		# stack or be moved by Simple. Nothing moves, and why is said.
		counts["lift_refused"] += 1
		last_drop = {"put": [], "from": "hold", "why": "a part on it Simple leaves as it is"}
		_say_why(atr("A part on it is one Simple leaves as it is: Full moves them"))
		_lift_refused = true
		return
	_hold_moving = held
	# What the finger carries, read before the lift: once lifted it is in
	# hand, and the selection no longer names it (a drag into the bin
	# deleted nothing).
	var carried: Array = builder.selection.keys()
	if not alone:
		carried.append_array(found["riders"])
	_moved_from.clear()
	for id: Variant in carried:
		var brick: BrickWorld.Brick = world.get_brick(int(id))
		if brick != null:
			_moved_from[int(id)] = brick.transform
	_moving = verbs.drag_start(_brick, false, alone, [camera.ray_origin(_down), camera.ray_normal(_down)])
	_moving_brick = _brick if _moving else 0
	if not _moving:
		_moved_from.clear()
		_brick = 0
		_hold_moving = false
	elif _hold_moving:
		counts["stack_lifted"] += 1


func _bin_lit(at: Vector2) -> void:
	var over: bool = _bin.get_global_rect().grow(p(8.0)).has_point(at)
	_bin.modulate = Color(1.25, 1.25, 1.25) if over else Color.WHITE


func _release(at: Vector2) -> void:
	var finger: int = _finger
	_finger = -1
	var mouse: bool = _mouse
	_mouse = false
	var was_moving: bool = _moving
	_moving = false
	var others: int = _others
	_others = 0
	var brick: int = _brick
	_brick = 0
	var ghost_drag: bool = _ghost_drag
	_ghost_drag = false
	var camera: CadCamera = app.get("_camera")
	if _turning_view:
		_turning_view = false
		camera.end_drag(MOUSE_BUTTON_LEFT)
		return
	if others > 0:
		return
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	if was_moving:
		_end_move(at)
		return
	var tap: bool = _travel <= p(SLOP)
	if _hold != 0:
		# Held still and let go: its sheet of more like it, the part lit and
		# its family beside it; what it lifted put down again.
		var held: int = _hold
		_let_go_of_hold(false, true)
		if tap:
			open_like(held)
		return
	# Held still past HOLD_MS by the touch's own times, though no frame saw
	# it held: a loaded page handled its press and its lift in one frame, and
	# the hold read as a tap (Main.touch_held_ms, this finger's own; appwalk3
	# F6). Its sheet, as a hold the frames saw opens it; nothing was lifted to
	# put down.
	if tap and brick != 0 and not mouse and not ghost_drag and builder != null \
			and not builder.is_carrying() and _held().is_empty() \
			and int(app.call("touch_held_ms", finger)) >= HOLD_MS:
		open_like(brick)
		return
	if ghost_drag and not tap:
		# The shown ghost carried by the finger: down where it is let go, as
		# one out of the tray.
		_drop_from_tray(_aimed(_ghost_from + (at - _down), _travel), at, "tap")
		return
	# A copy in hand: put down where the finger aims, tapped or dragged.
	# Whatever Full's tool: with Place kept for a part Full had picked, a lift
	# or a paste under way was never put down, the tap taken for a choice of
	# nothing (simplereview4 F3).
	if builder.is_carrying():
		var aim: Vector2 = at if tap else _aimed(at, p(RAMP))
		last_drop = {"aimed": aim, "put": [], "from": "copy"}
		_aim(aim)
		# Let go off Simple's world, over its tray or its buttons, or refused
		# there (no room): the Builder's one outcome, a copy not put and a lift back where it was, the hand
		# empty, why said ([method refused]). Kept in hand, a copy had no way
		# out on a phone and the tray's next drag put it down (w5rev F3).
		if not builder.has_preview():
			builder.refuse(Builder.OFF_PLATE)
			return
		if (builder.place() if builder.can_place() else builder.refuse(Builder.NO_ROOM)) == 0:
			return
		counts["put"] += 1
		_pick(builder.selection.keys())
		last_drop["put"] = builder.selection.keys()
		_seat(builder.selection.keys())
		return
	if not tap:
		return
	# A tap with a brick chosen on the tray, or a part in hand: a mouse's
	# click puts one down where its ghost was; a finger's tap shows the ghost
	# there, and a tap on that ghost puts it down.
	if not _held().is_empty():
		if not _chosen.is_empty():
			_take(_chosen)
		last_drop = {"aimed": at, "put": [], "from": "tap"}
		# On Build your first model's glowing ghost, a finger's first tap
		# puts the part there: the ghost already shows where it goes.
		if mouse or _guide_catches(at):
			_ghost_shown = false
			_place_at(at)
			builder.hide_preview()
		elif _on_ghost(at):
			last_drop["aimed"] = _ghost_foot()
			_put_down()
			if not (last_drop["put"] as Array).is_empty():
				_ghost_shown = false
				builder.hide_preview()
		else:
			var waited: bool = ghost_waits()
			var stood: Transform3D = builder.ghost_transform()
			_aim(at)
			_ghost_shown = builder.has_preview()
			last_drop["shown"] = _ghost_shown
			if waited and ghost_waits() and builder.ghost_transform().is_equal_approx(stood):
				# Aimed where its ghost already stands: the tap is on it, wherever
				# the finger is. A ghost that stands off the finger (risen onto a
				# brick beside the point, a stud out from a face) was never under
				# a second tap there; that tap only showed it where it stood, and
				# no tap at that point ever put it down (ipadtap: an iPad's 2 x 4
				# beside the first brick rose onto it, its box over the finger's
				# line of sight, two taps and nothing).
				last_drop["again"] = true
				_put_down()
				if not (last_drop["put"] as Array).is_empty():
					_ghost_shown = false
					builder.hide_preview()
			elif not _ghost_shown and not _over_ui(at):
				_off_world()
		return
	var under: int = verbs.brick_at(at) if mouse else brick
	if under == 0:
		under = _left_one
	var why: String = left_alone(under) if under != 0 else ""
	if not why.is_empty():
		counts["left_alone"] += 1
		_say_why(atr("That part is locked: Full unlocks it") if why == "locked"
			else atr("Simple leaves that part as it is: Full changes it"))
		_pick([])
		return
	if under != 0:
		_pick([under])
		counts["selected"] += 1
		_colour_of(under)
		return
	_pick([])


## The colour strip showing the colour of [param brick_id], selected.
func _colour_of(brick_id: int) -> void:
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var brick: BrickWorld.Brick = world.get_brick(brick_id)
	if brick != null and _row_colours.has(brick.color_code) and brick.color_code != _colour:
		_colour = brick.color_code
		(DocumentManager.active_doc(app).builder as Builder).held_color = _colour
		_paint_swatches()
		_dress_tiles()


func _end_move(at: Vector2) -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var verbs: EditVerbs = app.get("_verbs")
	_bin.modulate = Color.WHITE
	var aim: Vector2 = _aimed(at, _travel)
	last_drop = {"aimed": aim, "put": [], "from": "model"}
	var ids: Array = _moved_from.keys()
	var finger_brick: int = _moving_brick
	_moving_brick = 0
	var from_hold: bool = _hold_moving
	_hold_moving = false
	# Over the bin: put back and taken off, one step to undo.
	if _bin.get_global_rect().grow(p(8.0)).has_point(at):
		builder.cancel_carry()
		_pick(ids)
		var gone: int = builder.remove_selection()
		counts["binned"] += 1
		last_drop["why"] = "the bin"
		last_drop["gone"] = gone
		_moved_from.clear()
		_edited()
		_say(atr("Deleted"))
		_put_hand_away()
		return
	# Over the tray, or off Simple's world: put back where it was.
	var off: bool = false
	if not (_foot.get_global_rect().has_point(at) or _over_ui(aim)):
		_aim(aim)
		off = not builder.has_preview()
	if off or _foot.get_global_rect().has_point(at) or _over_ui(aim):
		if off:
			# Let go off Simple's world: refused, back where it was, why said
			# (Builder.refuse, [method refused]).
			builder.refuse(Builder.OFF_PLATE)
		else:
			# Over the tray, put back by the person, as Escape does.
			verbs.put_away()
			counts["cancelled"] += 1
			last_drop["why"] = "over the tray"
		_moved_from.clear()
		_put_hand_away()
		_pick([finger_brick])
		return
	# Down where it is let go, or refused there (no room) and back where it
	# was, why said: the Builder's one outcome, Full's drag's too (Main._drop_dragged, [method refused]).
	app.call("_drop_dragged", aim)
	var moved: Array = []
	for id: int in _moved_from:
		var brick: BrickWorld.Brick = world.get_brick(id)
		if brick != null and not brick.transform.is_equal_approx(_moved_from[id]):
			moved.append(id)
	if not builder.is_carrying() and not moved.is_empty():
		counts["moved"] += 1
		last_drop["put"] = moved
		_seat(moved)
	_moved_from.clear()
	_put_hand_away()
	# The brick the finger moved is what is chosen, not what rode on it (S6);
	# lifted from a hold, the stack it carried, for Copy to copy it whole.
	_pick(moved if from_hold and not moved.is_empty() else [finger_brick])


## The part under [param at] Simple can edit, or the nearest within a
## fingertip; a part it leaves alone is kept apart ([member _left_one]).
func _brick_near(at: Vector2) -> int:
	var verbs: EditVerbs = app.get("_verbs")
	var under: int = verbs.brick_at(at)
	if under != 0:
		if left_alone(under).is_empty():
			return under
		_left_one = under
		return 0
	for ring: float in [NEAR * 0.5, NEAR]:
		for turn: int in 8:
			var found: int = verbs.brick_at(at + Vector2.from_angle(TAU * turn / 8.0) * p(ring))
			if found != 0 and left_alone(found).is_empty():
				return found
	return 0


# -- a hold on a placed part (rungs 3 and 4) --------------------------------------------


## Whether the finger (or the mouse) on the model has held still on a part
## long enough to have hold of it: down on a part Simple may act on, no
## copy in hand, no second finger, not yet moved past a tap. Nor with a part
## chosen on the tray: there a tap puts one down (a ghost, a click), and a
## slow one is still that tap, never a sheet that drops the choice.
func _holding_now() -> bool:
	if _hold != 0 or _brick == 0 or _moving or _turning_view or _others > 0 or _lift_refused:
		return false
	if _finger == -1 and not _mouse:
		return false
	var builder: Builder = DocumentManager.active_doc(app).builder
	if builder == null or builder.is_carrying() or _ghost_drag or not _held().is_empty():
		return false
	return _travel <= p(SLOP) and Time.get_ticks_msec() - _down_ms >= HOLD_MS


## The part under the finger held: it and what stands on it (Carry.riders,
## what a hand lifting it lifts: held through it alone) lit, and drawn picked
## up a little, so the person sees what a drag will lift. Let go there, its
## sheet of more like it opens ([method open_like]); dragged, they all lift.
func _take_hold() -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var store: ModelStore = DocumentManager.active_doc(app).store
	if world.get_brick(_brick) == null:
		return
	_hold = _brick
	_hold_was = builder.selection.keys()
	var found: Dictionary = Carry.riders(world, builder.lattice, [_hold], store.scenery, builder.takes,
		builder.locked)
	_hold_stack = [_hold]
	_hold_alone = false
	for rider: Variant in found["riders"]:
		if left_alone(int(rider)).is_empty():
			_hold_stack.append(int(rider))
		else:
			# A part Simple leaves as it is stands on it: a drag lifts
			# nothing ([method _start_move] says why), so none is offered.
			_hold_alone = true
	# A sticker stuck to the stack lifts with it, as what stands on it does;
	# one Simple leaves as it is (on a part's side) refuses the lift as such
	# a rider does. Lifted away without it, the 1 x 4 left 80% of the sticker
	# on its side over nothing (smrev N1).
	for film: int in builder.films_on(_hold_stack, builder.sticker_films()):
		if not left_alone(film).is_empty():
			_hold_alone = true
		elif not _hold_stack.has(film):
			_hold_stack.append(film)
	_pick(_hold_stack)
	counts["held"] += 1
	if world.drawn_ids().is_empty() or not _seating.is_empty():
		_seating.clear()
		var drawn: Dictionary = {}
		for id: int in _hold_stack:
			var at: Transform3D = world.get_brick(id).transform
			drawn[id] = Transform3D(at.basis, at.origin + Vector3.UP * HOLD_LIFT)
		world.set_drawn(drawn)
		_hold_drawn = true
	if Phone.on():
		Input.vibrate_handheld(20)


## The hold ended: with [param put_back], the selection as it was before it
## (a second finger, Escape, a switch); with [param seat], what it drew
## picked up comes down onto its studs, else it is drawn where it stands at
## once (a drag lifting it for real).
func _let_go_of_hold(put_back: bool, seat: bool = false) -> void:
	if _hold == 0:
		return
	var stack: Array = _hold_stack
	var was: Array = _hold_was
	_hold = 0
	_hold_stack = []
	_hold_was = []
	if _hold_drawn:
		var world: BrickWorld = DocumentManager.active_doc(app).world
		if seat:
			_seat(stack, HOLD_LIFT)
		else:
			_hold_drawn = false
			_seating.clear()
			if world != null:
				world.set_drawn({})
	if put_back:
		_pick(was)


## What the hold lifts, for a check: the part and what stands on it.
func hold_stack() -> Array:
	return _hold_stack.duplicate()


# -- the seat ----------------------------------------------------------------------


## The parts just put down drawn coming the last few LDU onto their studs.
## Only their picture moves (BrickWorld.set_drawn): the model has them
## where they stand from the moment they are down.
func _seat(ids: Array, from_ldu: float = SEAT_LDU) -> void:
	var world: BrickWorld = DocumentManager.active_doc(app).world
	if world == null or not world.drawn_ids().is_empty() and _seating.is_empty() and not _hold_drawn:
		return
	_hold_drawn = false
	_seat_ldu = from_ldu
	_seating.clear()
	for id: Variant in ids:
		var brick: BrickWorld.Brick = world.get_brick(int(id))
		if brick != null:
			_seating[int(id)] = brick.transform
	_seat_from = Time.get_ticks_msec()
	counts["seated"] = int(counts.get("seated", 0)) + 1
	_seat_frame()


func _seat_frame() -> void:
	if _seating.is_empty():
		return
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var t: float = (Time.get_ticks_msec() - _seat_from) / SEAT_MS
	if t >= 1.0 or ShellPrefs.reduce_motion():
		_seating.clear()
		world.set_drawn({})
		return
	var above: float = _seat_ldu * pow(1.0 - t, 3.0)
	var drawn: Dictionary = {}
	for id: int in _seating:
		if world.get_brick(id) == null:
			continue
		var at: Transform3D = _seating[id]
		drawn[id] = Transform3D(at.basis, at.origin + Vector3.UP * above)
	world.set_drawn(drawn)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not _moved.is_empty():
		_stamp_moves()
	if _holding_now():
		_take_hold()
	# The frame's grid of parts filled with the group's whole list once it is
	# in order (_framed_parts), its six shown till then; not under a press.
	if not _framed_whole and _parts_row is GridContainer:
		if SimpleMore.ordered() and _chosen.is_empty():
			_fill_parts_row()
		elif _more != null:
			# Put in order at its own pace; asked again until it starts (the
			# sheet of more is made after the tray's first build).
			_more.call("_ensure_order")
	_picture_tiles()
	if not _hold_drawn:
		_seat_frame()
	_start.step()
	_show_offers()
	# A notice comes or goes in Main's strip, put away here on a short
	# window, so nothing it does lays this layer out (_lay_notices).
	if notices_slot.get_child_count() > 0 or _notice_line.visible:
		_lay_notices()
	_lay_pill()
	_keep_framed()
	var shell: Shell = app.get("_shell")
	var builder: Builder = DocumentManager.active_doc(app).builder
	if shell != null and _undo != null:
		_undo.disabled = not shell.can("undo")
		_redo.disabled = not shell.can("redo")
		_save.disabled = not shell.can("save")
		_share.disabled = not shell.can("share")
	var picked: bool = builder != null and not builder.is_carrying() and not acts_on().is_empty()
	var way: Array[Control] = _giving_way()
	var turn_asked: bool = _guide_asks_turn()
	for button: Button in [_turn, _copy, _delete]:
		var shown: bool = (picked or (button == _turn and turn_asked)) and not _moving and not way.has(button) \
			and not button.has_meta(&"in_frame")
		if button.visible != shown:
			button.visible = shown
	for button: Button in [_save, _share, _fit, _undo, _redo]:
		var kept: bool = not way.has(button) and not button.has_meta(&"in_frame")
		if button.visible != kept:
			button.visible = kept
	if _bin.visible != _moving:
		_bin.visible = _moving
	# The selection's bar by the chosen brick while nothing is in hand:
	# shown again as the moment ends, put away as one begins.
	# Nothing is aimed while no finger is: the ghost a stale pointer left goes.
	# A part in hand keeps its own (the switch check's 2 x 4 from the studio's
	# pick had its ghost taken each frame, and nothing could go down).
	if builder != null and not _tray_dragging and not _moving and builder.has_preview() \
			and not builder.is_carrying() and _held().is_empty():
		builder.hide_preview()
	_aim_again(builder)


## A ghost aimed on a model that has changed since (an Undo or Redo by the
## buttons, two fingers or a key, another window's edit, a session's): the
## mouse's aimed again where the pointer is, as a move of it would; a
## finger's, which nothing aims until the next tap, taken down. Its validity
## was the old model's, and the next tap put a brick down by it (T2).
func _aim_again(builder: Builder) -> void:
	if builder == null or not builder.has_preview() or _aimed_on == _model_now():
		return
	if _moving or _tray_dragging or _ghost_drag or _finger != -1 or _mouse:
		return
	if _ghost_shown:
		_ghost_shown = false
		builder.hide_preview()
		_aimed_on = _model_now()
		# Said, or the tap meant for it only showed it again and nothing went
		# down with nothing said (appwalk3 F5, wall 2 at 820).
		_say_why(atr("The model changed under it: tap where it goes again") if fingers()
			else atr("The model changed under it: click where it goes again"))
	elif not Phone.on() and _touches.is_empty() and (builder.is_carrying() or not _held().is_empty()):
		_aim(get_viewport().get_mouse_position())


# -- words -----------------------------------------------------------------------------


func _part_name(part: String) -> String:
	return str(app.call("_part_said", part)) if app != null and app.has_method("_part_said") else part


func _colour_name(code: int) -> String:
	var library: PartLibrary = app.get("_library") if app != null else null
	return library.color(code).name if library != null else str(code)


## What a check reads: the controls by the names it presses them by, while
## the layer is up.
func controls_by_name() -> Dictionary:
	if not is_visible_in_tree():
		return {}
	var out: Dictionary = {"simple_foot": _foot}
	for button: Button in [_undo, _redo, _turn, _copy, _delete, _fit, _bin, _save, _share, _from_picture,
			_describe, _stop_run]:
		if button.is_visible_in_tree():
			out[button.name] = button
	if _ask != null and _ask.is_visible_in_tree():
		for control: Control in [_ask, _ask_field, _ask_go, _ask_shut]:
			out[control.name] = control
	for tab: Button in _tabs:
		out[tab.name] = tab
	for tile: Control in _tiles:
		out[tile.name] = tile
	for swatch: Button in _swatches:
		out[swatch.name] = swatch
	for button: Button in [_more_parts, _more_colours]:
		if button != null:
			out[button.name] = button
	if _more != null:
		out.merge(_more.controls_by_name())
	# Under the frame, Simple's own names press the frame's buttons that do
	# the same (the top bar's, the selection's bar's), so a check that pressed
	# simple_undo presses Undo where it is now.
	if _in_frame() or _bar_owns():
		for what: String in IN_FRAME.keys() + ["fit"]:
			var shown: Button = button(what)
			if shown != null and shown.is_visible_in_tree() and shown.name != "simple_" + what:
				out["simple_" + what] = shown
	return out


## Simple's buttons that are the frame's under it: the top bar's and the
## selection's bar's, by the command each runs.
const IN_FRAME: Dictionary = {"undo": "undo", "redo": "redo", "save": "save", "share": "share",
	"turn": "rotate_held", "copy": "duplicate", "delete": "delete"}


## The tile of [param part], for a check to drag from: its group's tab is
## pressed first if it is not the one showing.
func tile_of(part: String) -> Control:
	for n: int in GROUPS.size():
		if row_parts(n).slice(0, _tile_count).has(part) and n != _group:
			_on_group(n)
	for tile: Control in _tiles:
		if str(tile.get_meta("part")) == part:
			return tile
	return null


## Every part of the tray, in its groups' order.
static func tray_parts() -> Array[String]:
	var out: Array[String] = []
	for group: Array in GROUPS:
		for part: String in group[1]:
			out.append(part)
	return out


func chosen_colour() -> int:
	return _colour


## The colour in hand set from outside the tray, painting nothing: Build your
## first model's later parts come in their colour once it has taught the
## colour (FirstBuild._ready_hand), the row lit at it as a tap there lights it.
func hand_colour(code: int) -> void:
	_colour = code
	var builder: Builder = DocumentManager.active_doc(app).builder
	if builder != null:
		builder.held_color = code
	_paint_swatches()
	_dress_tiles()


## [param part] in hand from outside the tray, as a tap on its tile puts it
## there, and kept off the tray's rows and the recent parts: Build your first
## model's part of the person's own, chosen on its card (FirstBuild,
## yourhouse).
func hand_part(part: String) -> void:
	_ghost_shown = false
	if _more != null and _more.is_open():
		_more.close()
	_chosen = part
	_dress_tiles()
	_pick([])
	_take(part)
	var builder: Builder = DocumentManager.active_doc(app).builder
	if builder != null:
		builder.hide_preview()


func chosen_brick() -> String:
	return _chosen


func shown_group() -> int:
	return _group


## The round button named [param what] ("undo", "turn", "bin"...), for a check.
## Under the studio's frame, Undo, Redo, Save and Share are the top bar's,
## and Turn, Copy and Delete the tool bar's (IN_FRAME).
func button(what: String) -> Button:
	# On a touch screen Undo, Redo, Save (the unsaved dot), Share and Fit are
	# the phone's top bar's (_bar_owns): Redo or Fit where it has room for them.
	if _bar_owns() and what in ["undo", "redo", "save", "share", "fit"]:
		var phone: Node = app.get("_phone")
		var on_bar: Button = (phone.call("controls_by_name") as Dictionary).get("phone_" + what) as Button \
			if phone != null else null
		if on_bar != null and on_bar.is_visible_in_tree():
			return on_bar
	if _in_frame() and IN_FRAME.has(what):
		var command: String = IN_FRAME[what]
		var bar: ModelBar = app.get("_bar")
		var shown: Button = null
		if command in ["undo", "redo", "save", "share"] and bar != null:
			# Save is the tab's unsaved dot in both modes (studio3): none
			# while everything is saved.
			shown = {"undo": bar.undo_button, "redo": bar.redo_button,
				"save": bar.tabs.controls_by_name().get("save") as Button if bar.tabs != null else null,
				"share": bar.share_button}[command]
		else:
			# The tool bar's, in Simple (studio2).
			var frame: Node = app.get("_frame")
			var tools: Node = frame.get("tool_bar") if frame != null else null
			if tools != null:
				shown = (tools.get("_simple_buttons") as Dictionary).get(command)
		if shown != null:
			return shown
	return {"undo": _undo, "redo": _redo, "turn": _turn, "copy": _copy, "delete": _delete,
		"bin": _bin, "fit": _fit, "save": _save, "share": _share, "from_picture": _from_picture,
		"describe": _describe, "stop_run": _stop_run, "describe_go": _ask_go, "describe_shut": _ask_shut}.get(what)


## Describe it's field, for a check.
func describe_field() -> LineEdit:
	return _ask_field


# -- more: every part, every colour (SimpleMore, SimpleTray) --------------------------


## The parts the row of group [param group] shows: the ones taken from its
## sheet first, newest first, then its own six, six in all.
func row_parts(group: int) -> Array:
	var library: PartLibrary = app.get("_library") if app != null else null
	var taken: Array = []
	for part: String in SimpleTray.parts():
		var info: PartLibrary.PartInfo = library.parts.get(part) if library != null else null
		if info != null and SimpleMore.kind_of(info) == group:
			taken.append(part)
	return SimpleTray.row(taken, GROUPS[group][1], (GROUPS[group][1] as Array).size())


## The colours the row shows, twelve: the app's one row (PartsBin.common_row,
## the Common 20's first in their order, as Full's panel and inspector), the
## colour last taken from the sheet first where it is not among them. Simple's
## own order (red, orange, yellow…) and the sheet's colours before it were a
## third set and order beside Full's two (uxaudit6 item 8).
func colour_row() -> Array:
	var library: PartLibrary = app.get("_library") if app != null else null
	var lead: int = -1
	for code: int in SimpleTray.colours():
		if library == null or library.colors.has(code):
			lead = code
			break
	return PartsBin.common_row(lead, COLOURS.size())


## Why Simple will not put [param part] down, or "" when it will: a part
## nothing under which takes a stud (the catalogue's sockets, as
## Lbm.PartMesh.sockets has them: a Technic pin, a minifig torso, a sticker)
## cannot stand upright on studs, and a bendy part is laid in Full's tool.
## Shown in the sheet of more, dimmed, and said why when it is reached for:
## Simple never changes what it does not handle.
func refuses(part: String) -> String:
	var library: PartLibrary = app.get("_library") if app != null else null
	var info: PartLibrary.PartInfo = library.parts.get(part) if library != null else null
	if info == null:
		return ""
	if FlexTool.lays_part(part) or Flex.kind_of_piece(part) != "" or Bands.is_piece_id(part):
		return atr("Bendy parts are laid in Full")
	if info.socket_count <= 0:
		return atr("That part does not sit on studs: Full places it")
	return ""


## The sheet of every part of [param what] (a group), or every colour; shut
## when it is up already. What waited in hand for a tap (a ghost) is let go
## of; the tray's choice stays.
func open_more(what: int) -> void:
	if _more == null:
		return
	if _more.is_open() and _more.kind == what:
		_more.close()
		return
	var builder: Builder = DocumentManager.active_doc(app).builder
	if _ghost_shown and builder != null:
		_ghost_shown = false
		builder.hide_preview()
	if what != SimpleMore.COLOUR_SHEET and what != _group:
		_group = what
		_rebuild()
	counts["more_opened"] += 1
	_more.open(what, _colour)
	_dress_more()


## A part tapped in the sheet: it joins its row, first, and is the tray's
## choice there, lit, as a tap on its tile makes it; the sheet shut.
func more_take(part: String) -> void:
	SimpleTray.used_part(part)
	PartShelf.used(part)
	counts["from_more"] += 1
	_more.close()
	_group = _group_of(part)
	_chosen = part
	_rebuild()
	_ghost_shown = false
	_pick([])
	_take(part)
	var builder: Builder = DocumentManager.active_doc(app).builder
	if builder != null:
		builder.hide_preview()


## A part lifted out of the sheet at [param at]: in hand and riding the
## pointer, as one dragged out of the tray.
func more_carry(part: String, at: Vector2) -> void:
	_tray_part = part
	_tray_from = at
	_tray_travel = p(SLOP) + 1.0
	_tray_dragging = true
	_ghost_shown = false
	_pick([])
	_take(part)
	_aim(_aimed(at, p(RAMP)))


func more_carry_to(at: Vector2) -> void:
	if _tray_dragging:
		_aim(_aimed(at, p(RAMP)))


## The part lifted out of the sheet let go of at [param at]: down where its
## ghost is, as a tray drag's, and then in its row, first; put back over the
## tray or off the plate. The sheet shut either way.
func more_drop(at: Vector2) -> void:
	var part: String = _tray_part
	var dragging: bool = _tray_dragging
	# Aimed while the part is still the tray's in hand: a mouse's aims where
	# it points (_mouse_now).
	var aimed: Vector2 = _aimed(at, p(RAMP))
	_tray_part = ""
	_tray_dragging = false
	_more.close()
	if not dragging or part.is_empty():
		_put_hand_away()
		return
	_drop_from_tray(aimed, at, "more")
	if (last_drop.get("put", []) as Array).is_empty():
		return
	SimpleTray.used_part(part)
	PartShelf.used(part)
	counts["from_more"] += 1
	var group: int = _group_of(part)
	if group != _group or not _row.has(part):
		_group = group
		_rebuild()


## A colour tapped in the sheet: in hand, painting what is chosen as a
## swatch does, and first in the row after.
func more_colour(code: int) -> void:
	SimpleTray.used_colour(code)
	counts["from_more"] += 1
	_more.close()
	_on_swatch(code)
	# Folded, the row is the one swatch, drawn in it already (_paint_well).
	if not _colours_folded and (not _row_colours.has(code) or _row_colours[0] != code):
		_rebuild()


## Rung 3: the sheet of [param brick_id]'s kind with it lit and its family
## beside it (the same brick in other lengths and widths, the same slope at
## other angles: SimpleMore.family_of), each pictured in its colour. A tap
## on one swaps the placed part for it ([method more_swap]). What it is
## swapped for is the placed part's, chosen alone.
func open_like(brick_id: int) -> void:
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var brick: BrickWorld.Brick = world.get_brick(brick_id) if world != null else null
	if brick == null or _more == null or not left_alone(brick_id).is_empty():
		return
	_pick([brick_id])
	_colour_of(brick_id)
	var group: int = _group_of(brick.part_id)
	if group != _group:
		_group = group
		_rebuild()
	_like = brick_id
	_swap_waits = ""
	counts["like_opened"] += 1
	_more.open_like(brick.part_id, brick.color_code)
	_dress_more()


## The open sheet of more like a placed part, for its part selected: what a
## check, a docs picture or a key asks for (a hold is a finger's or the
## mouse's). False with no one part chosen.
func like_selected() -> bool:
	var ids: Array = acts_on()
	if ids.size() != 1:
		return false
	open_like(int(ids[0]))
	return _like != 0


## The placed part the sheet of more like it swaps, 0 for none.
func like_of() -> int:
	return _like if _more != null and _more.is_open() else 0


## A part tapped in the sheet of more like a placed part: the placed part
## swapped for it where it stands, on its studs, in its colour (Builder.
## replace_selection, Full's Replace), one step to undo; it then joins its
## row first, the sheet shut and the new part chosen. Or refused, with why,
## where it does not fit there: no room (what is in the way lit), standing
## on nothing, or leaving what stands on it in the air. Returns why, "" when
## swapped (or nothing to swap: the same part).
func more_swap(part: String) -> String:
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var builder: Builder = DocumentManager.active_doc(app).builder
	var library: PartLibrary = app.get("_library")
	var brick: BrickWorld.Brick = world.get_brick(_like) if _like != 0 else null
	if brick == null or not left_alone(_like).is_empty():
		_more.close()
		return ""
	if part == brick.part_id:
		_more.close()
		_pick([brick.id])
		return ""
	var why: String = refuses(part)
	if why.is_empty() and library.mesh_for(part) == null:
		# On the web most parts are a request away: asked for, and swapped
		# in when it comes if the sheet still asks for it (_part_came).
		library.request_mesh(part, true)
		_swap_waits = part
		return atr("Getting %s…") % _part_name(part)
	_swap_waits = ""
	if why.is_empty():
		why = _swap_why(brick, part)
	if not why.is_empty():
		counts["swap_refused"] += 1
		last_drop = {"put": [], "from": "like", "why": why}
		_say_why(why)
		return why
	_pick([brick.id])
	var done: Vector2i = builder.replace_selection(part)
	if done.x == 0:
		counts["swap_refused"] += 1
		why = atr("No room for %s there") % _part_name(part)
		_say_why(why)
		return why
	counts["swapped"] += 1
	SimpleTray.used_part(part)
	PartShelf.used(part)
	_more.close()
	var put: Array = builder.selection.keys()
	last_drop = {"put": put, "from": "like"}
	_pick(put)
	_edited()
	_seat(put)
	_say(atr("Swapped for %s") % _part_name(part))
	var group: int = _group_of(part)
	if group != _group or not _row.has(part):
		_group = group
		_rebuild()
	return ""


## A part the sheet asked for came: swapped in, as its tap asked.
func _part_came(part: String) -> void:
	if part != _swap_waits or like_of() == 0:
		return
	var why: String = more_swap(part)
	if not why.is_empty() and _more.is_open():
		_more.say(why)


## Why [param part] cannot stand where [param brick] stands, swapped for it
## (where Builder.swap_place lays it: on the studs its own way, its foot
## where the old one's was), or "": no room there, nothing under it to stand
## on (a 1 x 2 for a 1 x 4 bridging two posts), or a part the old one holds
## left held by nothing (a 1 x 2 for a 1 x 4 with a brick on its end, a 1 x 1
## under it or a sticker on its side). Asked with the old part left out, as
## if gone; changes nothing.
func _swap_why(brick: BrickWorld.Brick, part: String) -> String:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	var lattice: BrickLattice = builder.lattice
	var into: Lbm.PartMesh = builder.library.mesh_for(part)
	var at: Transform3D = builder.swap_place(brick, part, into)
	var cover: PackedInt32Array = builder.boxes_for(into, at)
	var named: String = _part_name(part)
	# The room test a part put down has (Builder.room_for), the old part
	# left out: a part in the way and anything room_for keeps for itself
	# (a section out's home) refuse it, as they refuse a drop there. And
	# Replace's own (has_room_swapped), which the swap then asks.
	var room: bool = builder.room_for(part, at, false, false, brick.id)
	var kept_by: int = builder.room_blocker
	room = room or builder._joined_as_before(brick, part, at)
	if not room or not builder.has_room_swapped(brick, part, at, cover):
		var blockers: PackedInt64Array = lattice.blockers_boxes(cover, brick.id)
		if blockers.is_empty() and kept_by != 0:
			blockers.append(kept_by)
		verbs.call("_flash", blockers)
		return atr("No room for %s there") % named
	var box: AABB = at * into.bounds
	if box.position.y <= float(Builder.GROUND_CELL * BrickLattice.CELL) + ON_GROUND:
		var ground: Rect2 = _ground_rect()
		if ground.size == Vector2.ZERO or not ground.grow(0.5).has_point(Vector2(box.get_center().x,
				box.get_center().z)):
			return atr("%s would stand off the plate there") % named
	elif lattice.rise_onto(cover, Builder.GROUND_CELL, 0, 0, {brick.id: true}) < -STUD_STOP_CELLS:
		return atr("%s would stand on nothing there") % named
	# Full's Replace asks the same (Builder.left_in_the_air): a part over it,
	# under it or on its side studs, or a sticker on it, held by nothing.
	var left: PackedInt64Array = builder.left_in_the_air(brick, into, at, cover, builder.sticker_films())
	if not left.is_empty():
		verbs.call("_flash", left)
		return atr("A part held by it would be left in the air")
	return ""


func _group_of(part: String) -> int:
	var library: PartLibrary = app.get("_library")
	var info: PartLibrary.PartInfo = library.parts.get(part) if library != null else null
	return SimpleMore.kind_of(info) if info != null else _group


## The Mores pressed while their sheet is up.
func _dress_more() -> void:
	var open: int = _more.kind if _more != null and _more.is_open() else -1
	if _more_parts != null:
		_more_parts.set_pressed_no_signal(open == _group)
	if _more_colours != null and _colours_folded:
		_paint_well()
	elif _more_colours != null:
		_more_colours.set_pressed_no_signal(open == SimpleMore.COLOUR_SHEET)


## The colours folded ([member _colours_folded]): their More a swatch of the
## chosen colour, pressed as a chosen swatch is, named for a reader with the
## colour it holds.
func _paint_well() -> void:
	if not _colours_folded or _more_colours == null:
		return
	_more_colours.icon = _colour_dot(_colour, _swatch_side - 10.0)
	_more_colours.set_pressed_no_signal(true)
	_more_colours.accessibility_name = "%s: %s" % [atr(SimpleMore.title_of(SimpleMore.COLOUR_SHEET)),
		_colour_name(_colour)]
	_more_colours.tooltip_text = _more_colours.accessibility_name


## The sheet of more, for a check.
func more() -> SimpleMore:
	return _more


# -- the empty plate: Start from a picture, Describe it (SimpleStart) ------------------


## The empty plate's runs, for a check.
func start() -> SimpleStart:
	return _start


## Describe it's field: one line across the top of the model's room, under
## Save, Share and Fit, where a phone's keyboard, which comes up from the
## foot, never reaches; the words, Build it, and a cross to shut it.
func _build_ask() -> void:
	_ask = PanelContainer.new()
	# Not "simple_describe": that is Describe it's button, its sibling, and
	# the second of a name among siblings is renamed (an @-name on the page).
	_ask.name = "simple_describe_panel"
	_ask.mouse_filter = Control.MOUSE_FILTER_STOP
	# The theme's: a card, a field, the one strong act (SimpleAsk, Field,
	# PrimaryButton, IconButton).
	_dress(_ask, &"SimpleAsk")
	var row := HBoxContainer.new()
	row.theme_type_variation = &"SimpleAskRow"
	_ask.add_child(row)
	_ask_field = LineEdit.new()
	_ask_field.name = "simple_describe_words"
	_ask_field.placeholder_text = "A red fire engine, a castle with two towers…"
	_ask_field.accessibility_name = "What to build"
	_ask_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ask_field.custom_minimum_size = Vector2(0.0, p(Phone.TARGET))
	_ask_field.theme_type_variation = &"Field"
	_ask_field.clear_button_enabled = false
	_ask_field.text = _start.draft
	_ask_field.text_changed.connect(func(words: String) -> void: _start.draft = words)
	# Enter alone sends: never on the field being left too, which sent twice.
	_ask_field.text_submitted.connect(func(_words: String) -> void: send_describe())
	row.add_child(_ask_field)
	_ask_go = Button.new()
	_ask_go.name = "simple_describe_go"
	_ask_go.text = "Build it"
	_ask_go.focus_mode = Control.FOCUS_NONE
	_ask_go.custom_minimum_size = Vector2(p(Phone.TARGET), p(Phone.TARGET))
	_ask_go.theme_type_variation = &"PrimaryButton"
	_ask_go.pressed.connect(send_describe)
	row.add_child(_ask_go)
	_ask_shut = Button.new()
	_ask_shut.name = "simple_describe_shut"
	_ask_shut.accessibility_name = "Close"
	_ask_shut.tooltip_text = "Close"
	_ask_shut.theme_type_variation = &"IconButton"
	_ask_shut.focus_mode = Control.FOCUS_NONE
	_ask_shut.custom_minimum_size = Vector2(p(Phone.TARGET), p(Phone.TARGET))
	_ask_shut.icon = Icons.icon_for(Toolbar.TOOLS + "close.svg", p(20), Icons.density(self))
	_ask_shut.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ask_shut.pressed.connect(close_describe)
	row.add_child(_ask_shut)
	_ask.visible = _ask_open
	add_child(_ask)
	# The whole layer: an open field's new size moves the bar and notices.
	_lay_out()


func _lay_ask() -> void:
	if _ask == null or _fit == null:
		return
	var room: Vector2 = get_viewport().get_visible_rect().size
	var model_right: float = _model_right(room)
	# A phone on its side: in Save, Share and Fit's own row, between them,
	# where it fits. Under them its foot was at 47% of the height, where a
	# phone's keyboard on its side reaches, and it covered Undo's top
	# (simplestart6's picture at 844 x 390).
	if _share != null and room.x > room.y and room.y / maxf(_k, 0.001) < 600.0:
		var left: float = _share.position.x + _share.size.x + p(MARGIN)
		var right: float = _fit.position.x - p(MARGIN)
		var across: float = minf(right - left, p(560.0))
		_ask.size = Vector2.ZERO
		if across >= maxf(_ask.get_combined_minimum_size().x, p(300.0)):
			_ask.size = Vector2(across, _ask.get_combined_minimum_size().y)
			_ask.position = Vector2(left + (right - left - across) * 0.5,
				_fit.position.y + (_fit.size.y - _ask.size.y) * 0.5)
			return
	var wide: float = minf(model_right - p(24.0), p(560.0))
	_ask.size = Vector2(wide, 0.0)
	_ask.size = Vector2(wide, _ask.get_combined_minimum_size().y)
	_ask.position = Vector2((model_right - wide) * 0.5, _fit.position.y + _fit.size.y + p(MARGIN))


## Whether nothing is in hand or under way: no part chosen in the tray or
## otherwise in hand to put down (kept from Full, or picked by a key), none
## carried, no hold, no sheet of more open.
func _hand_empty() -> bool:
	return _held().is_empty() and not _tray_dragging and not _ghost_shown and not _ghost_drag \
		and not _moving and _hold == 0 and not (_more != null and _more.is_open())


## A run began or ended (SimpleStart): its offers shown or put aside at
## once, not at the next frame's _process (a window drew one frame of Start
## from a picture beside "Reading the picture…", simplestart6), and laid
## again; begun, its progress takes the line from what was said before it
## (an Undo's words stood over "Reading the picture…" for their moment).
func _start_changed() -> void:
	if _start.busy() and not _start_was_busy:
		_said_until = 0
		_why_held = false
	_start_was_busy = _start.busy()
	_show_offers()
	_lay_offers(true)
	_note_moves()


## Which offers show now: on an empty plate with nothing in hand, Start from
## a picture, and Describe it beside it with the person's own assistant
## connected; while a design runs, its Stop. Gone the moment a part goes
## down, and back whenever the plate is empty again (New, or the last part
## taken off by Undo or Delete); never while the field is open.
func _show_offers() -> void:
	if _from_picture == null or _start == null:
		return
	var offered: bool = _up() and not _start.busy() and not _ask_open and _hand_empty() \
		and _start.plate_empty()
	var way: Array[Control] = _giving_way()
	var picture: bool = offered and not way.has(_from_picture)
	var describe: bool = offered and _start.describe_ready() and not way.has(_describe)
	var stop: bool = _up() and _start.state == "designing" and not way.has(_stop_run)
	var changed: bool = false
	for pair: Array in [[_from_picture, picture], [_describe, describe], [_stop_run, stop]]:
		var button: Button = pair[0]
		if button.visible != bool(pair[1]):
			button.visible = bool(pair[1])
			changed = true
	if changed:
		_lay_offers(true)
		# An offer come or gone moves the others along: noted now, not at the
		# next laying out, so a press at one's old place goes to it (_aimed_at).
		_note_moves()


## What of Simple's own over the model gives way to the sheet of more parts
## while it shows (touchfit, 2026-12-04): on an iPad its search lay under
## Save and Fit and its tiles under Undo and Redo, a tap there either's. Each
## group whose room meets the sheet's goes whole (the row, Undo and Redo,
## Turn, Copy and Delete, the offers), as a sheet covers what is under it;
## back as it shuts, or as a part dragged out of it rides over the model. The
## row in a short window's header is clear of it and stays. Where a hidden one
## stands is where it was laid, so the test holds while it is hidden.
func _giving_way() -> Array[Control]:
	var way: Array[Control] = []
	if _more == null or not _more.is_open() or _more.carrying or _undo == null:
		return way
	var sheet: Rect2 = _more.get_rect()
	for group: Array in [[_save, _share, _fit], [_undo, _redo], [_turn, _copy, _delete],
			[_from_picture, _describe, _stop_run]]:
		var meets: bool = false
		for control: Variant in group:
			if control != null and (control as Control).get_rect().intersects(sheet):
				meets = true
				break
		if meets:
			for control: Variant in group:
				if control != null:
					way.append(control as Control)
	return way


## The offers shown laid at the model's foot by the tray, right-aligned
## where Turn, Copy and Delete stand once a part is chosen: in a row where
## they fit beside Undo and Redo (a phone's, along the foot) or across the
## foot (wide, where Undo and Redo stand up the side), else in a column, the
## first on top, over the Undo row where even one does not fit beside it.
func _lay_offers(force: bool = false) -> void:
	if framed():
		_offers_to_bell()
		return
	if _from_picture == null or _undo == null or _redo == null:
		return
	var shown: Array[Button] = []
	for button: Button in [_from_picture, _describe, _stop_run]:
		if button.visible:
			shown.append(button)
	var room: Vector2 = get_viewport().get_visible_rect().size
	var key: String = str([shown.size(), _from_picture.visible, _describe.visible, _stop_run.visible, room,
		_k, _built_in, _side])
	if key == _offers_key and not force:
		return
	_offers_key = key
	_offers_top = INF
	_offers_left = INF
	if shown.is_empty():
		return
	var model_right: float = _model_right(room)
	var bottom: float = _model_foot(room) - p(MARGIN + 4.0)
	var right: float = model_right - p(MARGIN + 4.0)
	var narrow: bool = room.x / maxf(_k, 0.001) < ONE_ROW
	var from: float = _redo.position.x + _redo.size.x + p(MARGIN) if narrow else p(MARGIN + 4.0)
	var widths: float = p(MARGIN) * (shown.size() - 1)
	var widest: float = 0.0
	for button: Button in shown:
		button.size = Vector2.ZERO
		button.size = button.get_combined_minimum_size()
		widths += button.size.x
		widest = maxf(widest, button.size.x)
	if right - widths >= from:
		var x: float = right
		for n: int in range(shown.size() - 1, -1, -1):
			x -= shown[n].size.x
			shown[n].position = Vector2(x, bottom - shown[n].size.y)
			x -= p(MARGIN)
		_offers_top = bottom - shown[0].size.y
		_offers_left = x + p(MARGIN)
		return
	# A column: beside Undo and Redo where the widest fits there, over them
	# where it does not (150% on a phone, German's longer words).
	if narrow and right - widest < from:
		bottom = _undo.position.y - p(MARGIN)
	var y: float = bottom
	for n: int in range(shown.size() - 1, -1, -1):
		y -= shown[n].size.y
		shown[n].position = Vector2(right - shown[n].size.x, y)
		_offers_left = minf(_offers_left, shown[n].position.x)
		y -= p(MARGIN)
	_offers_top = y + p(MARGIN)


## Start from a picture pressed (or Ctrl+I): the device's own chooser,
## straight from the press.
func start_from_picture() -> void:
	reset(false)
	_start.choose_picture()


## Describe it pressed (or Ctrl+K): its field open across the top, the words
## typed before still in it, the keys' hands in it.
func open_describe() -> void:
	reset(false)
	_ask_open = true
	if _ask != null:
		_ask_field.text = _start.draft
		_ask.visible = true
		# The whole layer: a set's step bar and the notices go under it.
		_lay_out()
		_ask_field.grab_focus()
		_ask_field.caret_column = _ask_field.text.length()
	_show_offers()


## The field shut; its words kept for the next time it opens.
func close_describe() -> void:
	_ask_open = false
	if _ask != null:
		_ask.visible = false
		if _ask_field.has_focus():
			_ask_field.release_focus()
		# The bar and the notices back up under the row.
		_lay_out()
	_show_offers()


## The words sent (Build it, or Enter): the field shut once they went, open
## with why where they did not.
func send_describe() -> void:
	if _ask_field == null:
		return
	var why: String = _start.describe(_ask_field.text)
	if not why.is_empty():
		_say_why(why)
		return
	_ask_field.text = ""
	close_describe()


## A run landed (SimpleStart): what it came to said on the line, and the
## view fitted to what is on the plate now.
func landed(words: String) -> void:
	if not words.is_empty():
		_say(words, 8000)
	if _up() and not _start.plate_empty():
		fit()
	_show_offers()


## A run refused or a picture not read, said as a why.
func start_refused(words: String) -> void:
	if not words.is_empty():
		_say_why(words)
