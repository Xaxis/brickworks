## Build your first model: a small house of eight parts, built with the person
## in the studio's own places (firstbuild4, docs/STUDIO_LAYOUT.md). A ghost in
## the scene glows where the part goes, as a gizmo is drawn in it, and the one
## next thing to do is said on a card beside that glow ([Callout]), as a
## gizmo's label stands by what it measures: where the eye already is, the
## same card at every size (uxaudit5 item 3: at a desk it was the status
## line's left, 12 px at the window's foot, and on a phone a strip of its own
## over a status line saying something else). The control that does it is
## ringed where it lives (a part's tile in Parts, a colour at the panel's
## foot, Rotate on the tool bar, Undo, the tab's Save; a phone's dock,
## Simple's tray and tools). While it runs the status line says no hint of
## its own: one instruction at a time.
##
## The part in hand is drawn onto the glow from two studs round it
## ([constant PULL]), and a part put down where no glow is is refused
## gently ([method _may_put], [member Builder.may_put]): nothing goes down,
## the hand keeps it, and the card gives one soft shake with the way back.
## A tower of parts put down off the glow piled up on the plate before.
##
## Along the way it teaches what every model needs by doing it: take a part
## from Parts, colour it, put it down, turn one, take one back with Undo,
## and save. Tinkercad's Let's Learn guides a newcomer inside its editor with
## outlines where each shape goes; no LEGO tool guided a first build here.
## The first visit's welcome (FirstWelcome) offers it as its first door,
## Help, Take the tour again.
##
## What it reads is the model and the hand, never the input: a step is done
## when a part of its kind and colour stands where its ghost is, however it
## got there (a click, a tap, a drag out of the tray, a key), and Undo taking
## a part back takes the step back with it. What the hand lacks is the step:
## the part not in hand, Parts' tile of it is ringed; the hand's colour not
## the ghost's, that colour; its turn not the ghost's, the Rotate tool. While
## the pointer is over the ghost the part in hand is drawn onto it
## ([member Builder.magnet]), in the turn the hand has, so a click or a tap
## anywhere on the glowing part puts it there.
##
## Skip on the card ends it in one press and it is never offered again
## ("first_build" in ShellPrefs: "skipped" or "done"). At the end the house is
## the person's own model, saved under [constant MODEL_NAME], in their
## language, by the Save on the card (or kept by that name as the window is
## left or once the guide is, keep_by_name.gd: a keep never turns the card),
## and the card offers Share it beside Keep building: one press
## publishes it by link (Main.share_it) and shows the link with Copy link and
## See its page (firstshare, 12-09: not one of 40 people had shared a model).
##
## firstbuild2 (12-06) built the house and its proofs on the old panels: a
## line in the strip over the model's top, its own Turn and Undo buttons, and
## a frame drawn round controls that no longer exist.
##
## The house is the person's own (yourhouse, docs/APP_UX16.md F2): two last
## steps before Save, its roof's colour chosen from six swatches on the card
## (the four slopes repaint, one Undo), and one part of their own from four,
## a door, a window, a chimney or flowers, each on its own glow. Every first
## house was the guide's eight parts in white and red, so the village was one
## house repeated. At Save the view turns once round it, and the last card,
## its head a title, stays until a choice: it was a small grey line that went
## by itself after 45 s.
##
## The house is the first of a short line of guided builds (nextbuild,
## docs/APP_UX16.md F4: after the house, Keep building dropped a person into
## 28,548 parts with nothing next): each its parts, colours, turns and the
## one thing it teaches ([member build]). The second is a small car
## ([constant CAR]), offered once, on the house's last card and in Welcome
## back ("Next build: a small car"), never as a menu of lessons. It teaches
## three things the house did not: a part found by Search (its seat and its
## windscreen are in no tray), a part put under another (its wheel holders,
## under the plate held where the car will stand), and Play (Play on its
## card drives it a little way and back, its wheels turning on their pins,
## as Motions drives a model: MotionPlayer). Its hand comes turned and
## coloured from its first part (the house taught both), it has no Undo
## lesson, and it ends as the house does, the view turning once round it.
## No village for it: Share it is its end's primary.
class_name FirstBuild
extends Node

## The roof's swatches drawn as the studio's colour rows draw theirs (Main
## preloads it at its start already).
const SelectionCard := preload("res://src/ui/studio/selection_card.gd")

## What the model is called, a number after it where a saved one has it
## already (ModelStore.begin).
const MODEL_NAME := "My first house"
const WHITE := 15
const RED := 4
## The house, a part a step: [part, colour, quarter turns about up, the
## corner nearest the origin in studs across, courses up and studs back].
## A 2 x 4 brick's quarter turns are counted in twos (its half turn is the
## same brick); a slope's row is found from its studs ([method _plan]), and
## its x the place along the ridge. Two bricks side by side, two across them
## (the turn), and a red roof of four 2 x 2 slopes back to back: two as they
## come, two turned round. Every part is in Simple's tray as well as Full's
## Parts (SimpleLayer.GROUPS): a 2 x 4 slope is not, and Simple's house
## stopped at its roof.
const HOUSE: Array = [
	["3001", WHITE, 0, Vector3i(0, 0, 0)],
	["3001", WHITE, 0, Vector3i(0, 0, 2)],
	["3001", WHITE, 1, Vector3i(0, 1, 0)],
	["3001", WHITE, 1, Vector3i(2, 1, 0)],
	["3039", RED, 0, Vector3i(0, 2, 0)],
	["3039", RED, 0, Vector3i(2, 2, 0)],
	["3039", RED, 2, Vector3i(0, 2, 2)],
	["3039", RED, 2, Vector3i(2, 2, 2)],
]
## The roof's slope.
const SLOPE := "3039"
## What each part's step says once the hand is ready, by index, and after
## which part Undo is taught.
const TEACH: Array[String] = ["put", "again", "across", "same", "roof", "roof", "round", "round"]
const UNDO_AFTER := 3
## The two steps after the eight parts, and Save: the roof's colour chosen
## ([constant ROOFS]), then a part of the person's own ([constant OWN]); its
## step index each ([member _at]: a part's index before them, Save's after,
## the end one past Save).
const ROOF_AT := 8
const OWN_AT := 9
const SAVE_AT := 10
## The parts of a finished house: the eight and one of the person's own
## ("Part N of 9", nine marks).
const PARTS := 9
## The roof's six colours, as swatches on its card, red first (the roof as
## the eight parts built it): blue, green, reddish brown, dark bluish grey,
## yellow.
const ROOFS: Array[int] = [RED, 1, 2, 70, 72, 14]
## The parts of the person's own, each with its glow by the house: [its name
## on the card (the counter's too: first_build_own_NAME), part, colour]. The
## door, window and flowers are Simple's Specials (SimpleLayer.GROUPS); the
## chimney a 1 x 2 brick across the ridge. Placed from the side of the house
## the view looks at ([method _plan_own]).
const OWN: Array = [["door", "33cc01", 70], ["window", "60592c01", 1], ["chimney", "3004", 71],
	["flowers", "4728", 14]]

## The guided builds, as [member build] and studio.guide_done's n: the house,
## then the small car.
const BUILD_HOUSE := 1
const BUILD_CAR := 2
## The car's name, as [constant MODEL_NAME] is the house's.
const CAR_NAME := "My first car"
## The small car, a part a step: [part, colour, quarter turns about up (the
## turns that count), where its box's corner nearest the origin stands, in
## LDU from the car's middle on the plate's top]. A 2 x 8 plate across the
## view's depth, held where the car will stand on its tyres (its underside 24
## over the plate, on the 2 LDU lattice; the wheels' pins 5 under that, as
## 4600's pins are, and a tyre's radius is 18, so each tyre stands 1 LDU
## clear); a 2 x 2 plate with wheel pins under each end, its pins across; a
## wheel on each pin, its bore wholly on the pin; then the seat behind and the
## windscreen before it, each on two studs by two, the windscreen 4 wide over
## the tyres' tops between the axles (2 LDU clear of each tyre). Every part
## joined: Tested marks it one piece standing on its four tyres, and Motions
## finds its four wheels turning on their pins (nextbuild's probe). The plate,
## the holders and the wheels are Simple's tray's; the seat and the windscreen
## are found by Search.
const CAR: Array = [
	["3034", RED, [1, 3], Vector3(-20.0, 24.0, -80.0)],
	["4600", 71, [0, 2], Vector3(-34.0, 24.0 - 9.992, 40.0)],
	["4600", 71, [0, 2], Vector3(-34.0, 24.0 - 9.992, -80.0)],
	["4624c01", 15, [1, 3], Vector3(22.0, 1.0, 42.0)],
	["4624c01", 15, [3, 1], Vector3(-38.0, 1.0, 42.0)],
	["4624c01", 15, [1, 3], Vector3(22.0, 1.0, -78.0)],
	["4624c01", 15, [3, 1], Vector3(-38.0, 1.0, -78.0)],
	["4079", 0, [0], Vector3(-20.0, 32.0, -45.0)],
	["3823", 47, [0], Vector3(-40.0, 32.0, 0.0)],
]
## The car's wheel, its rim and tyre one part ([constant CAR]'s four).
const WHEEL := "4624c01"
## What each of the car's parts' steps says once the hand is ready: the plate
## held in the air, the holders under it, the wheels on their pins, the two
## found by name.
const CAR_TEACH: Array[String] = ["air", "under", "under_other", "wheel", "wheel", "wheel", "wheel", "seat",
	"windscreen"]
## The car's parts found by Search, and the word the card says to type for
## each: the seat and the windscreen are in no tray, and Full's browser lists
## a wheel with its tyre only when it is searched for (one of the 18,082
## more), where Simple's Specials hold it ([constant IN_SIMPLE_TRAY]).
const SEARCHED: Dictionary = {"4624c01": "wheel", "4079": "seat", "3823": "windscreen"}
const IN_SIMPLE_TRAY: Array[String] = ["4624c01"]
## The car's step after its nine parts: Play on the card, before Save.
const PLAY_AT := 9
## How far Play drives the car, in studs, and how long each way, seconds:
## out and back, so it stands where it was built.
const DRIVE_STUDS := 6.0
const DRIVE_S := 2.0
## The frames a second it is drawn at and worked out at: Motions' own
## (MotionPlayer.PLAY_FPS, not named here: it loads later).
const DRIVE_FPS := 12
## How long the view's one turn round the house takes at the end, in
## seconds (none under Reduce motion: CadCamera.turn_round).
const TURN_S := 2.0
## LDU: a stud's pitch, a brick's course, a stud's height over its top.
const STUD := 20.0
const COURSE := 24.0
const STUD_TALL := 4.0
## How far round a ghost, in LDU, the pointer draws the hand onto it: two
## studs, so aiming near the glow, on the plate or on the house so far, puts
## the part on it. At 6 LDU only the ghost itself drew the hand, and a click a
## stud off put the brick down there.
const PULL := 2.0 * 20.0
## How long the card says why a place was refused, in ms, before the step's
## own words come back.
const REFUSED_MS := 3500
## How many studs round the house the view keeps as the build starts, where
## the card stands over it (an upright phone): round the parts of the
## person's own too, which stand up to two studs out (3 round the house
## alone before them).
const AROUND := 2.0
## The share of the free width beside the card the house's footprint fills,
## where the card stands beside it (a desk): about a third (yourhouse; a
## quarter left the house small, the lead 12-26), as far as the card stays
## clear of the house and its glows at 1280 x 800 and 1680 x 1050.
const FILL := 0.35
## The car's, by its length: a 2 x 8 plate runs into the view's depth, two
## studs wide, and at the house's share its length was a sliver beside the
## card (nextbuild's probe at 1280).
const CAR_FILL := 0.6
## The points a step's card is taken to be tall, at least, as the house is
## framed under it on an upright phone ([method _card_room]): its head, marks
## and three lines of words.
const CARD_TALL := 150.0
## How far over its place a part still being seated may be, in LDU: Simple
## seats one from SimpleLayer.SEAT_LDU (14) over, named here, not read from
## it, so the first screen does not compile all of Simple.
const SEATING := 15.0
## The ghost's glow: its least and most, and one breath in ms.
const GLOW_LOW := 0.28
const GLOW_HIGH := 0.62
const BREATH_MS := 1400.0
## Share it pressed: how long the card waits for the panel to come up before
## it is back by itself (none came: [method _follow_share]).
const SHARE_WAIT_MS := 3000

## Kept for the probes that set it: nothing is offered by itself now, the
## welcome is the one offer.
static var offered_for_probe: bool = false

## What it tells the counter (guidecount, docs/APP_UX16.md unit 2), each an
## act with a number and a time (web/tally.js GUIDE_ACTS): begun, and by which
## way in (n, [constant BY_WELCOME]...); each part of the house in for the
## first time this run (n: how many are in, ms since begun, so 9 is the Save
## card reached, the part of their own in); done, saved by the person (ms);
## and skipped, End guide pressed (n: the step the card said, 9 the roof, 10
## the part of their own, 11 at Save; ms). Where 17 of the 25 who
## began in 14 days stopped was counted nowhere: only presses were, and the
## steps lived in the device's preference.
const BEGUN := "studio.guide_begun"
const STEP := "studio.guide_step"
const DONE := "studio.guide_done"
const SKIPPED := "studio.guide_skipped"
## The ways in, as begun's n: the welcome's first door, /app?tour, Help › Take
## the tour.
const BY_WELCOME := 1
const BY_LINK := 2
const BY_HELP := 3
## The next build's ways in (nextbuild): the house's last card's Next build,
## and Welcome back's. Done, the car tells guide_done n 2 ([constant
## BUILD_CAR]), the house n 1.
const BY_NEXT := 4
const BY_RETURN := 5

var shell: Shell
## The guided build running, or last run: [constant BUILD_HOUSE] or
## [constant BUILD_CAR]. Each keeps its own end in ShellPrefs ([method
## _pref]): the house "first_build", the car "next_build".
var build: int = BUILD_HOUSE
## The build a begin waiting for its plate is for.
var _build_wanted: int = BUILD_HOUSE
## The car's Play pressed and its drive played out, this run.
var played: bool = false
## Play's drive while it plays: each frame (brick id -> Transform3D, as
## MotionPlayer plays it), out and back; and how far along it is, frames.
var _drive: Array = []
var _drive_at: float = 0.0
## What Play last found, for a check: {wheels (on the drive's path), frames,
## turned (the degrees the wheel that turned least turned, out), turning (how
## many wheels turned), said (MotionPlayer's words)}.
var drive_said: Dictionary = {}

## Where it is: -1 not running, a part's index, [constant ROOF_AT],
## [constant OWN_AT], [constant SAVE_AT] for Save, and SAVE_AT + 1 at the end.
var _at: int = -1
## The roof's colour chosen on its step, -1 before ([constant ROOFS]).
var roof: int = -1
## The parts of the person's own, each [part, colour, Transform3D, AABB,
## turns that count, name] ([constant OWN]'s order), made with the house's
## plan; and the one standing where it goes, -1 none.
var _offers: Array = []
var _own_standing: int = -1
## Each offer's glow, while the card asks which.
var _offer_ghosts: Array[MeshInstance3D] = []
## Undo's lesson: 0 not yet, 1 asked, 2 taken back (put it back), 3 done.
var _undo: int = 0
## Each step's [part, colour, Transform3D, AABB, turns that count]; made
## once the plate is there.
var _targets: Array = []
## Which of the house's parts stand where their ghosts are.
var _standing: Array[bool] = []
## A part on the plate where no ghost is.
var _astray: bool = false
## Begun asked File, New for a baseplate of its own; begun when it is.
var _waiting_for_new: bool = false
## Saved since the Save step began.
var _saved: bool = false
var _tick: int = 0
## When it began and ended, in ticks, for a check: -1 till then.
var began_ms: int = -1
var ended_ms: int = -1
## Share it pressed on the end card and its panel not put away yet: the card
## waits behind it ([method _share_it], uxaudit14 #2).
var sharing: bool = false
var _sharing_at: int = -1
var _share_seen: bool = false
## What the line says now, and the lesson it is ("pick", "colour", "turn",
## "put", "undo", "save", "end"...), for a check.
var lesson: String = ""
## The control ringed now, or null, and the lesson it was found for.
var lit: Control = null
var _lit_for: String = ""

## The document the house is built in (the tab shown as it began): the
## guide is that tab's alone. Another tab shown, its card, ring and glow go,
## the hand there is nobody's guide's, and it waits; back on its tab, it
## carries on where it was ([method _on_tab]). It held every tab: on a new
## one its card said "Part 1 of 8" over an empty plate and every part put
## down was refused (uxaudit7 #2).
var _doc: ModelDocument = null
## Running, with another tab shown than its own.
var _away: bool = false

## The hand's quarter turn as the turn lesson began, -1 out of it: a press
## since says how many more it needs ([method _turns_said]).
var _turn_began: int = -1
## The step whose part in hand is held on its glow while the pointer is off
## the model ([method _hand_on_glow]): its turn lesson's, kept after the press
## that matched it till the pointer comes back onto the model; -1 none.
var _holding_at: int = -1

## Every act told the counter, [name, n, ms] each, for a check: what the page
## was given ([method _tell]).
var told: Array = []
## The way in being begun ([constant BY_WELCOME]...), told once its plate is
## made; 0 for none (Bring it back is no new beginning).
var _begun_by: int = 0
## The parts in a row from the first told as steps this run: kept through
## Skip, so Bring it back carries on from there.
var _steps_told: int = 0

## The part just put down, its box, while the pointer has stayed on it: no
## hand is drawn there ([method _magnet]). The next part in hand stood there
## refused, red and striped, after every part put down, where the person had
## just done right (guidefix, docs/APP_UX16.md F1); by finger it stayed where
## the finger had been, with no pointer to move off it.
var _resting: AABB = AABB()
## The part the hand was last seen holding ([method _hand_came]), and whether,
## by finger, it came into the hand since a finger was last on the model: it
## is then drawn nowhere until one is. Picked from the parts sheet, it was
## aimed where the finger had tapped the sheet's tile, and stood alone on the
## plate in the screen's corner, where a newcomer took it for a part put
## down (yourhouse's walk at 390, steps 1 and 5; housepolish).
var _hand_seen: String = ""
var _finger_waits: bool = false
## The steps the turn and the colour were taught at (their lesson first on
## the card), -1 not yet this run: from the next step on each part comes into
## the hand turned to its glow and in its colour, taught once as Minecraft's
## hints are (guidefix: the hand kept the last brick's turn, the first slope
## asked three presses of Rotate, and by finger each part two sheets). And
## the step the hand was last readied at, so a turn given after is the
## person's own.
var _turn_taught: int = -1
var _colour_taught: int = -1
var _turn_handed: int = -1
var _colour_handed: int = -1

## Places put down off the glow and refused, for a check.
var refusals: int = 0
## When a place was last refused ([method _may_put]), -1 never.
var _refused_ms: int = -1

## The card beside the glow: the step, the words, Skip; at the end Keep
## building and Share it.
var _callout: Callout
var _tag: Label
var _words: Label
var _skip: Button
## After Skip: Bring it back, on the card for [constant BACK_MS] of the
## person's clock ([method _seen]), and how much of it they have seen (ms,
## -1 while it is not offered); what Undo's lesson and the start were at
## Skip, put back with the guide ([method _resume]).
var _back: Button
var _back_seen: int = -1
## Why the last Bring it back went ([method _end_back]): "time" (its
## [constant BACK_MS] ran out on the person's clock), "pressed", "model" (another
## model opened), "tab" (another tab shown), "begun" (Take the tour), "" for
## none yet. A check reads it to tell its own slowness from an offer taken
## away (first_build_flow, reds21).
var _back_ended: String = ""
var _skipped_undo: int = 0
var _skipped_began: int = -1
## How long, ms, the card stays after Skip with Bring it back: a mis-click
## is undone in one press (the lead, 12-11; uxaudit8 #1). A part put down
## meanwhile keeps it (uxaudit9 #10: the click the person was about to make
## put the brick down and took the offer with it).
const BACK_MS := 10000
## Skip asks once ("End the guide?", End guide and Keep going in the card's
## foot), for this long, ms, or until the step moves on: a press on Skip by a
## hand aiming near the card ended the guide in one press, the third time a
## walk's click did (uxaudit9 #10). [member _asking_at] is the step it was
## asked at, -1 while it is not asking; [member _asked_seen] how much of it
## the person has seen, ms on their clock ([method _seen]).
const ASK_MS := 12000
var _asking_at: int = -1
var _asked_seen: int = 0
## Why the last question went: "time" (its [constant ASK_MS] ran out on the
## person's clock), "step" (the step moved on), "going on" (Keep going),
## "ended" (End guide), "" for none yet; for a check, as [member _back_ended].
var _ask_ended: String = ""

## The offers' clock (Skip's question, Bring it back): a person's, not the
## wall's. Each frame the card stands on the screen with one counts, from the
## frame after the one that put it there (the first drawn with it), and a
## frame counts [constant SEEN_FRAME_MS] at most: a busy device's long frame,
## through which no press can land, takes none of the offer. Their time ran
## from the call on the wall's clock, so the first frame of a slow phone (or
## of a check's browser at load 120) could take seconds of it before anyone
## saw it, and End guide was pressed after the question had gone (first_build_flow
## at 1440, personflows 12-12; Bring it back the same, rel-m456 at 1024).
const SEEN_FRAME_MS := 50
## When the last frame was, ticks (-1 none yet), and the process frame an
## offer came in, which counts none of its own time.
var _frame_ms: int = -1
var _offered_frame: int = -1
var _end_guide: Button
var _go_on: Button
var _keep: Button
var _week: Button
## This week's quick build's template the end's line starts ("" for none).
var _week_template: String = ""
var _friend: Button
var _share: Button
## The end's one primary, Put it in the village (village), and, once the
## house is in, See it in the village.
var _village: Button
var _see_village: Button
## The village's work from the end card (village_it): "" before it is
## pressed, "working" while it goes, "in" once the house is placed, "failed".
## And what the card says meanwhile, and the village's answer once it is in:
## {plot, page, founder}.
var village_state: String = ""
var _village_words: String = ""
var village_said: Dictionary = {}
## Once the house is in for an account with no profile name: the card asks
## one thing, the name on the plot (uxaudit13 #3: every new builder's house
## said "by a builder" under a page that promised "with your name on it").
## Saved as the profile's name (Main.save_profile_name), so the plot, the
## founders' wall and the link's card say it; Skip keeps "a builder".
## [member name_asked]: asked now; [member plot_name]: the name on the plot
## ("" none).
var name_asked: bool = false
var plot_name: String = ""
var _name_field: LineEdit
var _name_save: Button
var _name_skip: Button
## Saves [param called] as the profile's name: {ok, name} or {ok: false,
## why}. Main.save_profile_name; a probe gives its own.
var name_saver: Callable = Callable()
## The Save card's own Save, its primary (uxaudit10 #1).
var _save: Button
## The car's Play (its step's primary), and the house's last card's Next
## build (nextbuild).
var _play: Button
var _next: Button
var _ring: Ring
var _ghost: MeshInstance3D
var _glows: Node3D
var _glow: ShaderMaterial
## The roof's swatches, a row on the card's foot, and the own part's chips,
## in its answers' row.
var _roofs: HBoxContainer
var _own_chips: Array[Button] = []
## The own parts' names on their chips, and their tips, in [constant OWN]'s
## order.
const OWN_SAID: Array[String] = ["Door", "Window", "Chimney", "Flowers"]
const OWN_TIPS: Array[String] = ["A door in front of your house", "A window in its side wall",
	"A chimney on its roof", "Flowers by its door"]


## The ring round the control a step names: drawn over the frame, at that
## control alone, taking no click. Never over the model: every control it
## rings lives in a zone of the frame.
class Ring extends Control:
	var rect: Rect2 = Rect2()
	var colour: Color = Color("#f2c230")
	var breath: float = 1.0

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func light(at: Rect2, now: float) -> void:
		if at.is_equal_approx(rect) and is_equal_approx(now, breath):
			return
		rect = at
		breath = now
		queue_redraw()

	func _draw() -> void:
		if not rect.has_area():
			return
		var halo := StyleBoxFlat.new()
		halo.draw_center = false
		halo.border_color = Color(colour, 0.22 * breath)
		halo.set_border_width_all(4)
		halo.set_corner_radius_all(10)
		draw_style_box(halo, rect.grow(3.0))
		var edge := StyleBoxFlat.new()
		edge.bg_color = Color(colour, 0.08)
		edge.border_color = Color(colour, 0.65 + 0.35 * breath)
		edge.set_border_width_all(2)
		edge.set_corner_radius_all(8)
		draw_style_box(edge, rect)


## The step's eight marks under its head, filled as parts go in (guidefix;
## Studio's tutorial: "The green line shows your progression"): one line
## in segments, as thick as the theme's progress bar (BwProgress.THICK),
## the accent for a part in, the theme's strong line for one to come.
## Square ends: a segment this thin rounded draws ragged.
class Marks extends Control:
	## Points between two marks.
	const GAP := 3.0
	var of: int = 8
	var filled: int = 0

	func _init() -> void:
		custom_minimum_size = Vector2(0.0, BwProgress.THICK)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		# Light or dark as the card is now.
		if what == NOTIFICATION_THEME_CHANGED:
			queue_redraw()

	## [param now] of [param total] filled; hidden where [param shown] is not.
	func show_count(now: int, total: int, shown: bool) -> void:
		if visible != shown:
			visible = shown
		if now == filled and total == of:
			return
		filled = now
		of = total
		queue_redraw()

	func _draw() -> void:
		if of <= 0:
			return
		var each: float = (size.x - GAP * float(of - 1)) / float(of)
		var done: Color = BwTokens.colour("accent", BwTheme.dark)
		var to_come: Color = BwTokens.colour("line_strong", BwTheme.dark)
		for n: int in of:
			draw_rect(Rect2(float(n) * (each + GAP), 0.0, each, size.y), done if n < filled else to_come)


## The step said beside the glow: a card on the plate by the ghost, a small
## tail pointing at it, as a gizmo's label stands by what it measures
## (docs/STUDIO_LAYOUT.md: nothing else floats over the model). The theme's
## Popover, drawn by the point (BwTheme.surface_scale_now, as a toast is), so
## it is the same card at a desk and on a phone. To the glow's right where
## there is room (a label's place), else above it (an upright phone), else to
## its left, else under it, always inside the model's room
## (Main._model_rect: clear of the side panels, a phone's sheet, the dock and
## the status line); it keeps its side while that side has room, so turning
## the view does not throw it about. Placed each frame from the glow's box
## on the screen, its own size and the room alone: what it measures never
## depends on where it was put (the layout loops of 12-08).
class Callout extends Control:
	## Its width in points, the words wrapped inside it.
	const WIDE := 300.0
	## Points from the glow's box to the tail's tip, and the tail's length.
	const GAP := 6.0
	const TAIL := 9.0
	## Points it keeps from the model room's edges.
	const EDGE := 10.0
	## The shake when a place is refused: how long, in ms, and how far, in
	## points.
	const SHAKE_MS := 420.0
	const SHAKE := 7.0
	## The sides it tries, in order.
	const SIDES: Array[String] = ["right", "above", "left", "below"]

	var card: PanelContainer
	var head: HBoxContainer
	var tag: Label
	## The end's head in its place ([method FirstBuild._follow]).
	var title: Label
	## Eight marks under the head, filled as parts go in ([Marks]).
	var marks: Marks
	var words: Label
	## The card's foot: a row of the steps' own buttons ([member answers]:
	## Save, Play, Keep going...), and the end's answers in one column under it.
	var foot: VBoxContainer
	var answers: HFlowContainer
	## The side it stands on now ("" before it is placed) and the tail's
	## tip, in its own points.
	var side: String = ""
	var tip: Vector2 = Vector2.ZERO
	## Whether no side held it whole, so it stands clamped in the room.
	var squeezed: bool = false
	var _tail: Control
	var _shaken_ms: int = -1

	func _init() -> void:
		name = "FirstBuildCallout"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		card = PanelContainer.new()
		card.name = "first_build_card"
		card.theme_type_variation = &"Popover"
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(card)
		var column := VBoxContainer.new()
		column.theme_type_variation = &"PopoverColumn"
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(column)
		head = HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(head)
		tag = Label.new()
		tag.name = "first_build_step"
		tag.theme_type_variation = &"SectionHeader"
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag.clip_text = true
		tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		head.add_child(tag)
		# The end's head, a title at the dialog title's size, wrapped: the
		# finish was the steps' small grey line (yourhouse, APP_UX16 F2).
		title = Label.new()
		title.name = "first_build_title"
		title.theme_type_variation = &"DialogTitle"
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.visible = false
		column.add_child(title)
		marks = Marks.new()
		marks.name = "first_build_marks"
		column.add_child(marks)
		words = Label.new()
		words.name = "first_build_words"
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# Read out as it changes, as the status line's own words are.
		words.accessibility_name = "Next step"
		words.accessibility_live = AccessibilityServer.LIVE_POLITE
		column.add_child(words)
		# Under its words: a step's own buttons in a row at the right (Save,
		# Play, Skip's question), and the end's answers one under another,
		# each the card's width, its one primary first (FirstBuild._end_answer;
		# three do not fit the card's 300 across on one line in any language,
		# reds10, and a pair at the right over link rows at the left was two
		# alignments on one card, backpolish).
		foot = VBoxContainer.new()
		foot.name = "first_build_foot"
		# The room between stacked buttons, as every stack of them has it.
		foot.theme_type_variation = &"ButtonStack"
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.visible = false
		column.add_child(foot)
		answers = HFlowContainer.new()
		answers.alignment = FlowContainer.ALIGNMENT_END
		answers.add_theme_constant_override(&"h_separation", BwTokens.SPACE["s2"])
		answers.add_theme_constant_override(&"v_separation", BwTokens.SPACE["s2"])
		answers.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_child(answers)
		# The tail over the card's edge, in the card's own ground, so the two
		# read as one shape.
		_tail = Control.new()
		_tail.name = "tail"
		_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tail.draw.connect(_draw_tail)
		add_child(_tail)

	## How far, in points, the held button (Skip) stands from the glow at
	## least: a click meant for the glow never ends the guide. uxaudit8's
	## walk aimed round the card and its click 20 px left of Skip's word was
	## inside Skip's box (uxaudit8 #1), the misclick a newcomer makes too (the
	## lead, 12-11: never within 80 px of the glow).
	const MIN_AWAY := 80.0

	## The button in the head: Skip, at its end away from the glow ([method
	## place]).
	var held: Button

	## A button in the head: Skip.
	func hold(button: Button) -> void:
		held = button
		head.add_child(button)

	## The card fitted to its words at [param wide] points, and its size.
	func fit(wide: float) -> Vector2:
		var inner: float = wide - card.get_theme_stylebox(&"panel").get_minimum_size().x
		if not is_equal_approx(words.custom_minimum_size.x, inner):
			words.custom_minimum_size.x = inner
		# The words too, as the title below: shaped before their first layout
		# they were a word a line at no width, and the card measured 436 points
		# tall for "Tap Brick 2×4 in Parts." where it is 75 (simplefix).
		if not is_equal_approx(words.size.x, inner):
			words.size.x = inner
			words.update_minimum_size()
		# The end's title wraps at the card's width from the frame it comes:
		# measured before its first layout, at no width, it was a word a
		# line, the card taller than the room, and the card hid itself for
		# that frame (sharer_probe (c): Keep building not there as it came).
		if title.visible and (not is_equal_approx(title.custom_minimum_size.x, inner)
				or not is_equal_approx(title.size.x, inner)):
			title.custom_minimum_size.x = inner
			title.size.x = inner
			title.update_minimum_size()
		# A card not drawn yet: its words measured again at the width they are
		# laid out at now. Shaped before they had one, a long line was a letter
		# a line, 1,468 units tall, and the card hid itself as taller than the
		# room; hidden, nothing drew it to shape them again, so it stayed hidden
		# for good (FirstPart's 92 letters, funnel 12-10; a label reshapes on
		# drawing, and its parents keep the height they measured until told).
		if not is_visible_in_tree():
			words.update_minimum_size()
			title.update_minimum_size()
		var made: Vector2 = Vector2(wide, card.get_combined_minimum_size().y)
		if card.size != made:
			card.size = made
		if size != made:
			size = made
		return made

	## The surfaces' theme (BwToast's): the touch theme on a phone, light or
	## dark as the window is now. Before [method fit] measures the words.
	func dress() -> void:
		var dressed: Theme = BwTheme.surface_theme()
		if theme != dressed:
			theme = dressed

	## One soft shake: a place was refused.
	func shake() -> void:
		_shaken_ms = Time.get_ticks_msec()

	## Placed by [param glow], the glow's box on the screen, inside [param
	## room], both in the HUD's units; hidden where the room cannot hold it.
	## Beside [param house] too, the whole house's box (its glows and the parts
	## put down), its tail at the glow: by the glow alone it stood over the
	## house's other parts, the roof's at 1280 (guidefix, l19_guide_part7).
	func place(glow: Rect2, room: Rect2, house: Rect2 = Rect2()) -> void:
		# The surfaces' theme and size by the point (BwToast's): the touch
		# theme and a phone's points, light or dark as the window is now.
		dress()
		var points: float = maxf(BwTheme.surface_scale_now(), 0.01)
		if scale != Vector2.ONE * points:
			scale = Vector2.ONE * points
		var edge: float = EDGE * points
		var inner: Rect2 = room.grow(-edge)
		var wide: float = minf(WIDE, inner.size.x / points)
		if wide < 120.0 or inner.size.y <= 0.0:
			visible = false
			return
		var made: Vector2 = fit(wide) * points
		if made.y > inner.size.y:
			visible = false
			return
		var gap: float = (GAP + TAIL) * points
		var beside: Rect2 = glow.merge(house) if house.has_area() else glow
		var order: Array[String] = SIDES.duplicate()
		if not side.is_empty():
			order.erase(side)
			order.push_front(side)
		var chosen: String = ""
		for one: String in order:
			if _fits(one, beside, made, inner, gap):
				chosen = one
				break
		# No side holds it whole (a phone's room over a sheet at its half
		# stop): above or under, whichever has more room, clamped in, so it
		# covers as little of the glow as it can.
		squeezed = chosen.is_empty()
		if squeezed:
			beside = glow
			chosen = "above" if glow.position.y - inner.position.y >= inner.end.y - glow.end.y else "below"
		side = chosen
		var at: Vector2
		match chosen:
			"above":
				at = Vector2(beside.get_center().x - made.x * 0.5, beside.position.y - gap - made.y)
			"below":
				at = Vector2(beside.get_center().x - made.x * 0.5, beside.end.y + gap)
			"right":
				at = Vector2(beside.end.x + gap, beside.get_center().y - made.y * 0.5)
			_:
				at = Vector2(beside.position.x - gap - made.x, beside.get_center().y - made.y * 0.5)
		at.x = clampf(at.x, inner.position.x, inner.end.x - made.x)
		at.y = clampf(at.y, inner.position.y, inner.end.y - made.y)
		if held != null and held.visible:
			at = _held_away(glow, at, made, inner, chosen, points)
		if clear_of.has_area() and foot.visible:
			at = _clear_away(beside, at, made, inner, chosen, points)
		# The tail's tip at the glow, along the card's facing edge, clear of
		# its rounded corners: as long as the gap the card keeps (a card held
		# away for Skip's sake points all the way to it).
		var corner: float = 14.0 * points
		var aim: Vector2 = glow.get_center()
		var point: Vector2
		match chosen:
			"above":
				point = Vector2(clampf(aim.x, at.x + corner, at.x + made.x - corner),
					maxf(at.y + made.y + TAIL * points, glow.position.y - GAP * points))
			"below":
				point = Vector2(clampf(aim.x, at.x + corner, at.x + made.x - corner),
					minf(at.y - TAIL * points, glow.end.y + GAP * points))
			"right":
				point = Vector2(minf(at.x - TAIL * points, glow.end.x + GAP * points),
					clampf(aim.y, at.y + corner, at.y + made.y - corner))
			_:
				point = Vector2(maxf(at.x + made.x + TAIL * points, glow.position.x - GAP * points),
					clampf(aim.y, at.y + corner, at.y + made.y - corner))
		var shaken: float = 0.0
		if _shaken_ms >= 0:
			var gone: float = float(Time.get_ticks_msec() - _shaken_ms)
			if gone >= SHAKE_MS or BwTheme.reduce_motion():
				_shaken_ms = -1
			else:
				shaken = sin(gone / 70.0 * TAU) * SHAKE * points * (1.0 - gone / SHAKE_MS)
		at.x += shaken
		point.x += shaken
		var local: Vector2 = (point - at) / points
		if position != at.round():
			position = at.round()
		if not local.is_equal_approx(tip):
			tip = local
			_tail.queue_redraw()
		visible = true

	## Whether the card stands whole on [param one] side of the glow.
	static func _fits(one: String, glow: Rect2, made: Vector2, inner: Rect2, gap: float) -> bool:
		match one:
			"above":
				return glow.position.y - gap - made.y >= inner.position.y
			"below":
				return glow.end.y + gap + made.y <= inner.end.y
			"right":
				return glow.end.x + gap + made.x <= inner.end.x
			_:
				return glow.position.x - gap - made.x >= inner.position.x

	## [param at] stepped back from [param glow] along [param chosen] until the
	## held button stands [constant MIN_AWAY] points from it, inside [param
	## inner]. Above or under the glow the card's own height left Skip 50 to 60
	## points from it. The button keeps the head's end, after the step's words,
	## at every step and size: moved to whichever end was away from the glow,
	## it swapped sides with the step's words from one part to the next on a
	## phone (guidefix, walk4 at 390); only the tail moves.
	func _held_away(glow: Rect2, at: Vector2, made: Vector2, inner: Rect2, chosen: String,
			points: float) -> Vector2:
		var wanted: int = head.get_child_count() - 1
		if held.get_index() != wanted:
			head.move_child(held, wanted)
		# Where the button stands in the card, in the card's own points.
		var within: Vector2 = (get_global_transform().affine_inverse() * held.get_global_transform()).origin
		var need: float = MIN_AWAY * points
		var out: Vector2 = at
		for _round: int in 6:
			var box := Rect2(out + within * points, held.size * points)
			var short: float = need - _apart(box, glow)
			if short <= 0.5:
				break
			var step: Vector2 = {"above": Vector2(0.0, -short), "below": Vector2(0.0, short),
				"right": Vector2(short, 0.0)}.get(chosen, Vector2(-short, 0.0))
			var moved := Vector2(clampf(out.x + step.x, inner.position.x, inner.end.x - made.x),
				clampf(out.y + step.y, inner.position.y, inner.end.y - made.y))
			if moved.is_equal_approx(out):
				break
			out = moved
		# Where no step back keeps it away (a phone's room squeezed by a sheet
		# risen over the model), it stands down: drawn clear and taking no
		# press, its room kept so the card does not change size under the
		# finger. 23 points from the glow on a phone with Parts open
		# (first_build_probe at 390).
		_stand_held(_apart(Rect2(out + within * points, held.size * points), glow) >= need - 0.5)
		return out

	## The box the foot's answers keep clear of, in the HUD's units (empty for
	## none): where the Save card's Save stood as the card turned into the
	## end card. The end card is taller, centred on the house as the Save card
	## was, so an answer came up where Save had been, under the pointer that
	## pressed it: a second press on its way, or one from a pointer left there,
	## pressed Put it in the village unasked (sharer_probe (c); uxaudit12 #10,
	## where Keep building stood there). The card stands where none is.
	var clear_of: Rect2 = Rect2()
	## Points every answer keeps from [member clear_of].
	const CLEAR := 6.0

	## [param at] moved the least so that no answer in the foot comes within
	## [constant CLEAR] points of [member clear_of]: along the side it faces
	## the glow by, else away from the glow, the card whole in [param inner]
	## and over no more of [param glow] than it was. Unmoved where no move
	## clears it (the end's answers still take no press for their first
	## moment: FirstBuild.ANSWERS_SETTLE_MS).
	func _clear_away(glow: Rect2, at: Vector2, made: Vector2, inner: Rect2, chosen: String,
			points: float) -> Vector2:
		var to_card: Transform2D = get_global_transform().affine_inverse()
		var boxes: Array[Rect2] = []
		for one: Node in foot.get_children() + answers.get_children():
			var button := one as Button
			if button != null and button.visible:
				boxes.append(Rect2((to_card * button.get_global_transform()).origin * points, button.size * points))
		var keep: Rect2 = clear_of.grow(CLEAR * points)
		var covered: float = Rect2(at, made).intersection(glow).get_area()
		var along := Vector2(0.0, 1.0) if chosen in ["right", "left"] else Vector2(1.0, 0.0)
		# Away from the glow: the side's own direction.
		var away: Vector2 = {"right": Vector2(1.0, 0.0), "left": Vector2(-1.0, 0.0),
			"above": Vector2(0.0, -1.0)}.get(chosen, Vector2(0.0, 1.0))
		for axis: Vector2 in [along, away]:
			var steps: Array[float] = [0.0]
			for box: Rect2 in boxes:
				steps.append((keep.position - at - box.end).dot(axis))
				steps.append((keep.end - at - box.position).dot(axis))
			steps.sort_custom(func(a: float, b: float) -> bool: return absf(a) < absf(b))
			for step: float in steps:
				if axis == away and step < 0.0:
					continue
				var moved: Vector2 = at + axis * step
				var whole := Rect2(moved, made)
				if not inner.grow(0.5).encloses(whole) or whole.intersection(glow).get_area() > covered + 0.5:
					continue
				var clear: bool = true
				for box: Rect2 in boxes:
					clear = clear and not Rect2(moved + box.position, box.size).intersects(keep)
				if clear:
					return moved
		return at

	## Whether the held button is up now ([method _held_away]).
	var held_up: bool = true

	func _stand_held(up: bool) -> void:
		if held_up == up:
			return
		held_up = up
		held.modulate.a = 1.0 if up else 0.0
		held.mouse_filter = Control.MOUSE_FILTER_STOP if up else Control.MOUSE_FILTER_IGNORE
		held.disabled = not up

	## The held button's box in the HUD, as the card stands now; empty while
	## it is not shown. For a check.
	func held_rect() -> Rect2:
		if held == null or not held.is_visible_in_tree() or not held_up:
			return Rect2()
		var within: Vector2 = (get_global_transform().affine_inverse() * held.get_global_transform()).origin
		return Rect2(position + within * scale.x, held.size * scale.x)

	## How far apart two boxes are, 0 where they touch or overlap.
	static func _apart(a: Rect2, b: Rect2) -> float:
		var dx: float = maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
		var dy: float = maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
		return Vector2(dx, dy).length()

	## Its box in the HUD, for a check.
	func drawn_rect() -> Rect2:
		return Rect2(position, size * scale) if is_visible_in_tree() else Rect2()

	func _draw_tail() -> void:
		var face: StyleBoxFlat = card.get_theme_stylebox(&"panel") as StyleBoxFlat
		if face == null or side.is_empty():
			return
		var half: float = TAIL
		var base_a: Vector2
		var base_b: Vector2
		var into: Vector2
		match side:
			"above":
				base_a = Vector2(tip.x - half, size.y)
				base_b = Vector2(tip.x + half, size.y)
				into = Vector2(0.0, -1.5)
			"below":
				base_a = Vector2(tip.x - half, 0.0)
				base_b = Vector2(tip.x + half, 0.0)
				into = Vector2(0.0, 1.5)
			"right":
				base_a = Vector2(0.0, tip.y - half)
				base_b = Vector2(0.0, tip.y + half)
				into = Vector2(1.5, 0.0)
			_:
				base_a = Vector2(size.x, tip.y - half)
				base_b = Vector2(size.x, tip.y + half)
				into = Vector2(-1.5, 0.0)
		# Over the card's line at its base, so the tail and card are one.
		_tail.draw_colored_polygon(PackedVector2Array([base_a + into, tip, base_b + into]), face.bg_color)
		var line: float = maxf(1.0, float(face.border_width_top))
		_tail.draw_polyline(PackedVector2Array([base_a, tip, base_b]), face.border_color, line, true)


## The ghost's look: the part in its colour, see-through and breathing, drawn
## over what is there so a ghost behind a wall still shows where it goes.
const GLOW_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, depth_test_disabled, cull_back, unshaded;
uniform vec3 tint : source_color = vec3(1.0);
uniform float glow = 0.5;
void fragment() {
	vec3 normal = normalize(NORMAL);
	float lit = clamp(dot(normal, normalize(vec3(-0.35, 0.8, 0.5))), 0.0, 1.0);
	float rim = pow(1.0 - abs(dot(normal, vec3(0.0, 0.0, 1.0))), 2.0);
	ALBEDO = mix(tint * (0.7 + 0.3 * lit), vec3(1.0, 0.86, 0.3), 0.25 + 0.35 * rim);
	ALPHA = glow * (0.75 + 0.25 * rim);
}
"""


func _ready() -> void:
	name = "FirstBuild"
	_callout = Callout.new()
	_callout.visible = false
	_tag = _callout.tag
	_words = _callout.words
	# The end: Keep building, and Share it, which publishes the house by
	# link in the same press (Main.share_it; firstshare, growth1's PLAN § 2:
	# not one of 40 people had shared a model).
	# Build it with a friend (reds10): a Build together session on the house,
	# its invite link copied, in one press (Main.build_with_friend).
	# The end's answers are one column, each the card's width, the one
	# primary first and every other one secondary button (backpolish: the
	# car's card had a pair at the right over two quiet link rows at the
	# left, three looks and two alignments on one card). In the foot in this
	# order: the village (the house's primary), Share it (the car's), Build it
	# with a friend, the next build, this week's, Keep building last.
	_friend = _end_answer("Build it with a friend", "Starts a Build together session and copies its link to send")
	_friend.name = "first_build_friend"
	_friend.visible = true
	_friend.pressed.connect(_build_with_friend)
	_share = _end_answer("Share it", "A link to your house that anyone can open, with no account")
	_share.name = "first_build_share"
	_share.visible = true
	_share.pressed.connect(_share_it)
	_keep = _end_answer("Keep building", "End the first model here: it is yours to build on")
	_keep.name = "first_build_keep"
	_keep.visible = true
	_keep.pressed.connect(func() -> void:
		if _answers_settled():
			stop("done"))
	# Put it in the village (village, community1's COMMUNITY.txt item 1): the
	# house published to the person's account and placed on the next plot of
	# one shared village, beside everyone else's first house (Main.village_it),
	# the account asked for first where there is none, saying what for. The
	# house's one primary, at the head of the column: a newcomer's first build
	# given a place and neighbours. Where the Save card's Save stood stays
	# clear of every answer (Callout.clear_of; sharer_probe (c), the uxaudit12
	# #10 rule).
	_village = _end_answer("Put it in the village", "Your house on the next plot of the Brickworks village, with your name on it")
	_village.name = "first_build_village"
	_village.theme_type_variation = &"PrimaryButton"
	_village.pressed.connect(_put_in_village)
	# Once it is in: the village's page, the house ringed on its plot, over
	# Keep building.
	_see_village = _end_answer("See it in the village", "Opens the village's page with your house ringed on its plot")
	_see_village.name = "first_build_see_village"
	_see_village.theme_type_variation = &"PrimaryButton"
	_see_village.pressed.connect(_see_it)
	# The name on the plot, asked once the house is in for an account with
	# none (naming): the field over the answers, Save name the primary, Skip
	# quiet beside it.
	_name_field = LineEdit.new()
	_name_field.name = "first_build_name"
	_name_field.placeholder_text = "The name on your plot"
	_name_field.tooltip_text = "Shown under your house in the village and on your profile"
	_name_field.max_length = 40
	_name_field.size_flags_horizontal = Control.SIZE_FILL
	_name_field.visible = false
	_name_field.text_submitted.connect(func(_typed: String) -> void: _save_name())
	_callout.foot.add_child(_name_field)
	_callout.foot.move_child(_name_field, _callout.answers.get_index())
	_name_skip = _button("Skip", "Your plot says “a builder”")
	_name_skip.name = "first_build_name_skip"
	_name_skip.pressed.connect(_skip_name)
	_callout.answers.add_child(_name_skip)
	_name_save = _button("Save name", "Puts this name on your plot, and on your profile")
	_name_save.name = "first_build_name_save"
	_name_save.theme_type_variation = &"PrimaryButton"
	_name_save.pressed.connect(_save_name)
	_callout.answers.add_child(_name_save)
	# This week's quick build beside Keep building (oneroom, community1's
	# item 4): "This week: Tiny workshop · Start", a copy of its template, so
	# a first model leads to the week everybody builds. Only when the studio
	# was told a week with a template (Main.week_now).
	_week = _end_answer("This week", "Your own copy of this week's quick build's plate: publish it to enter")
	_week.name = "first_build_week"
	_week.pressed.connect(_start_week)
	# The next guided build, offered once on the house's last card beside Keep
	# building (nextbuild, APP_UX16 F4): the house kept as done, the car begun
	# on a plate of its own in a tab beside it.
	_next = _end_answer("Next build: a small car", "A guided car of nine parts: a part found by Search, wheels under it, and Play")
	_next.name = "first_build_next"
	_next.pressed.connect(_start_next)
	for answer: Button in [_village, _see_village, _share, _friend, _next, _week, _keep]:
		_callout.foot.add_child(answer)
	# The car's Play, its step's one primary: the car driven a little way and
	# back, its wheels turning ([method _play_it]).
	_play = _button("Play", "Drives your car a little way and back, its wheels turning on their pins")
	_play.name = "first_build_play"
	_play.theme_type_variation = &"PrimaryButton"
	_play.pressed.connect(_play_it)
	_callout.answers.add_child(_play)
	# The Save card's one press (uxaudit10 #1): it asked a stranger to find the
	# 10 px dot on the house's tab, 500 px from the card, and 1 of 17 who put
	# a part down in 28 days saved. Save here keeps the house as the person's
	# own Save does, and the card turns into the end card.
	_save = _button("Save", "Keeps your house on this device, under its name")
	_save.name = "first_build_save"
	_save.theme_type_variation = &"PrimaryButton"
	_save.pressed.connect(_save_it)
	_callout.answers.add_child(_save)
	# Skip says what it skips, at the head's end away from the glow and never
	# within Callout.MIN_AWAY of it. It asks once before it ends anything.
	_skip = _button("Skip guide", "End it here. Help, Take the tour brings it back.")
	_skip.name = "first_build_skip"
	_skip.pressed.connect(_ask_skip)
	_callout.hold(_skip)
	# Skip's question: End guide, quiet, and Keep going, the card's primary.
	_end_guide = _button("End guide", "End it here. Help, Take the tour brings it back.")
	_end_guide.name = "first_build_end"
	_end_guide.pressed.connect(_skipped)
	_callout.answers.add_child(_end_guide)
	_go_on = _button("Keep going", "Back to the part the guide is at")
	_go_on.name = "first_build_go_on"
	_go_on.theme_type_variation = &"PrimaryButton"
	_go_on.pressed.connect(func() -> void:
		_asking_at = -1
		_ask_ended = "going on")
	_callout.answers.add_child(_go_on)
	# After Skip, for BACK_MS: the guide again at the step it was at.
	_back = _button("Bring it back", "The guide again, at the part it was at")
	_back.name = "first_build_back"
	_back.theme_type_variation = &"PrimaryButton"
	_back.pressed.connect(_resume)
	_callout.answers.add_child(_back)
	# Choose your roof: its six colours as swatches across the card's foot, a
	# press painting the four slopes (yourhouse). Made bare here, dressed in
	# the library's colours as the step comes (_dress_roofs).
	_roofs = HBoxContainer.new()
	_roofs.name = "first_build_roofs"
	_roofs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roofs.visible = false
	for code: int in ROOFS:
		var swatch := TextureButton.new()
		swatch.name = "first_build_roof_%d" % code
		swatch.toggle_mode = true
		swatch.focus_mode = Control.FOCUS_NONE
		swatch.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		swatch.ignore_texture_size = true
		swatch.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		swatch.texture_filter = SelectionCard.SWATCH_FILTER
		swatch.pressed.connect(_roof_chosen.bind(code))
		_roofs.add_child(swatch)
	_callout.foot.add_child(_roofs)
	_callout.foot.move_child(_roofs, 0)
	# Add something of your own: its four parts, each a chip on the card, a
	# press putting it in hand turned to its glow (yourhouse).
	# In the answers' own row, at its spacing (one flow of the card's buttons).
	for k: int in OWN.size():
		var chip: Button = _button(OWN_SAID[k], OWN_TIPS[k])
		chip.name = "first_build_own_%s" % str(OWN[k][0])
		chip.theme_type_variation = &"Chip"
		chip.toggle_mode = true
		chip.pressed.connect(_own_chosen.bind(k))
		_callout.answers.add_child(chip)
		_own_chips.append(chip)
	shell.app.get_node("HUD").add_child(_callout)
	_ring = Ring.new()
	_ring.name = "FirstBuildRing"
	_ring.visible = false
	shell.app.get_node("HUD").add_child(_ring)
	_glow = ShaderMaterial.new()
	_glow.shader = Shader.new()
	_glow.shader.code = GLOW_SHADER
	_ghost = MeshInstance3D.new()
	_ghost.name = "FirstBuildGhost"
	_ghost.material_override = _glow
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	# The glows' holder, on the builder of the house's tab as the parts are,
	# at the builder's own place: the step's ghost and the offers in it.
	_glows = Node3D.new()
	_glows.name = "FirstBuildGlows"
	_glows.add_child(_ghost)
	shell.builder.add_child(_glows)
	# Each part of the person's own on its glow while the card asks which, as
	# the step's ghost is, each in its own colour.
	for _k: int in OWN.size():
		var offer := MeshInstance3D.new()
		offer.name = "FirstBuildOffer"
		var look := ShaderMaterial.new()
		look.shader = _glow.shader
		offer.material_override = look
		offer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		offer.visible = false
		_glows.add_child(offer)
		_offer_ghosts.append(offer)
	# Another model opened under it (File, Open, a file picked or dropped, a
	# session's open_model): the house is not that model's, and it ends
	# there, kept as skipped, never laid over somebody's model. One opened in
	# a tab of its own leaves the house in its tab, waiting ([method _on_tab]).
	shell.bar.opened.connect(func(_bricks: int) -> void:
		_end_back(false, "model")
		if is_running() and not _away and _shown_doc() == _doc:
			stop("skipped"))
	# Made after the studio's own answer to New (Main: the baseplate laid, the
	# view framed on it), so the guide's plate is there and its framing is
	# the last: begun in a tab beside the house, the car was planned and
	# framed, then framed over as the whole baseplate, a speck in its middle
	# (nextbuild's probe at 1280).
	shell.bar.started_new.connect(func() -> void:
		if _waiting_for_new:
			_waiting_for_new = false
			_room_made.call_deferred())
	# The person's Save (the card's, or Ctrl+S as the card says): never the
	# studio keeping the house by its name at a pause or as the window is left
	# (KeepByName), which turned the card into the end card by itself, its
	# answers moving under a hand on its way to Save (uxaudit11 #8).
	shell.store.saved.connect(func(_name: String) -> void:
		if not shell.store.keeping_by_name:
			_saved = true)
	# The end goes once the person builds on: their house now. Bring it back
	# stays its while whatever is put down: the part a hand put down in the
	# click after a stray Skip took it away (uxaudit9 #10).
	shell.builder.placed.connect(func(_id: int, _part: String) -> void:
		if _at > SAVE_AT:
			stop("done"))
	_answers("")
	set_process(false)


## The ghost's look drawn once at no size where the camera looks (LookWarm):
## a browser links its shader the frame it is first drawn, and that frame
## was the press of the welcome's first door.
func warm(mesh: Mesh, at: Vector3) -> void:
	if is_running() or mesh == null:
		return
	_ghost.mesh = mesh
	_ghost.transform = Transform3D(Basis().scaled(Vector3.ONE * 0.001), at)
	_ghost.visible = true
	await RenderingServer.frame_post_draw
	if not is_running():
		_ghost.visible = false


## The card's quiet buttons.
func _button(words: String, tip: String) -> Button:
	var button := Button.new()
	button.text = words
	button.name = "first_build_" + words.to_lower()
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.theme_type_variation = &"QuietButton"
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.visible = false
	return button


## One of the end's answers: a secondary button the card's width, in the
## foot's one column ([method _answers] makes the primary one).
func _end_answer(words: String, tip: String) -> Button:
	var button: Button = _button(words, tip)
	button.theme_type_variation = &"SecondaryButton"
	button.size_flags_horizontal = Control.SIZE_FILL
	return button


# -- begun, ended ---------------------------------------------------------------------

## Whether the welcome may offer it: never once it was done or skipped, and
## never in a window that only looks.
func offerable() -> bool:
	var kept: String = str(ShellPrefs.value("first_build"))
	return not shell.read_only and kept != "done" and kept != "skipped"


## Whether the next build, the car, may be offered (the house's last card,
## Welcome back): once the house is done, while the car is neither done nor
## skipped, never in a window that only looks. One offer, never a menu.
func next_offerable() -> bool:
	var car: String = str(ShellPrefs.value("next_build"))
	return not shell.read_only and str(ShellPrefs.value("first_build")) == "done" \
		and car != "done" and car != "skipped"


## Where [member build] keeps how it ended ("skipped", "done", "" for
## begun again): the house's and the car's apart, so a car skipped never
## takes the house's offer away, nor the house's end the car's.
func _pref() -> String:
	return "next_build" if build == BUILD_CAR else "first_build"


## Help, Take the tour: the house begun on a plate of its own, in the
## controls in use. Under way already, it carries on.
func start() -> void:
	begin(BY_HELP)


## The next build, the car, from the house's last card ([constant BY_NEXT])
## or Welcome back ([constant BY_RETURN]): begun on a plate of its own, in a
## tab beside the house.
func begin_next(by: int = BY_RETURN) -> void:
	begin(by, BUILD_CAR)


## The welcome's first door ([param by] [constant BY_WELCOME]), /app?tour
## ([constant BY_LINK]) or Help ([constant BY_HELP]), the house; or the
## next build's ([param which] [constant BUILD_CAR]): told as begun once its
## plate is made.
func begin(by: int = BY_WELCOME, which: int = BUILD_HOUSE) -> void:
	_end_back(false, "begun")
	# Its tab closed while it waited there: ended, and begun afresh.
	if is_running() and (_doc == null or not _doc.is_open):
		_withdraw()
	if is_running() or _waiting_for_new:
		return
	_begun_by = by
	_build_wanted = which
	# A plate of its own: the example car of a first visit, untouched, comes
	# off (Main._make_room); somebody's model stays, and File, New asks first
	# when it is not saved as it is.
	if _room_here():
		_room_made()
		return
	_waiting_for_new = true
	shell.bar.ask_for_new()


func stop(how: String = "skipped") -> void:
	_waiting_for_new = false
	if is_running():
		_put_away()
	ShellPrefs.put(_pref(), how)


## Skip pressed: ended in that press, and the status line says so and the
## way back, where the card stood a moment before. uxaudit8's walk put its
## first brick down with a click 20 px left of Skip's word, inside its box:
## the card, ring and glow went with nothing said, and it read as the guide
## vanishing after one brick (uxaudit8 #1). A person who mis-clicks it is
## told the same.
func _skipped() -> void:
	if _asking_at >= 0:
		_ask_ended = "ended"
	_asking_at = -1
	var undo: int = _undo
	var began: int = began_ms
	var was: int = _at
	if was >= 0 and was <= SAVE_AT:
		_tell(SKIPPED, _step_said(), _since())
	stop("skipped")
	if was < 0 or was > SAVE_AT:
		return
	_skipped_undo = undo
	_skipped_began = began
	_offer_back()


## The card after Skip, where it stood, for [constant BACK_MS]: the guide
## ended, and Bring it back, one press to the step it was at. Not the status
## line at the window's foot, where uxaudit5 #3 found nobody read the guide's
## words, nor a phone's, which holds no button: the card is the same at every
## size. It goes at the end of its time, or at another model or tab; a part
## put down meanwhile keeps it (uxaudit9 #10).
func _offer_back() -> void:
	_back_seen = 0
	_offered_frame = Engine.get_process_frames()
	_back_ended = ""
	_tag.text = ""
	# No step and no Skip: the head's empty row goes, the words at the top.
	_callout.head.visible = false
	_callout.marks.visible = false
	_words.text = atr(ENDED)
	_skip.visible = false
	_answers("back")
	set_process(true)
	_place_card(false)
	Wake.all("guide")


## What the card says after Skip, and the status line once the card has gone.
const ENDED := "The guide ended here: Help, Take the tour brings it back."
## Skip's question on the card.
const ASKED := "End the guide? Help, Take the tour brings it back any time."


## Skip pressed: asked once on the card, the guide going on under the
## question (a part put on the glow moves it on, and the question goes).
func _ask_skip() -> void:
	if not is_running():
		return
	_asking_at = _at
	_asked_seen = 0
	_offered_frame = Engine.get_process_frames()
	_follow()


## Whether Skip's question is up: asked at this step, seen for less than its
## while.
func asking() -> bool:
	return _asking_at >= 0 and _asking_at == _at and _asked_seen < ASK_MS


## This frame on the offers' clock ([constant SEEN_FRAME_MS]): the time since
## the last frame, at most a person's frame of it, to each offer whose card
## stands on the screen, none in the frame it came.
func _seen() -> void:
	var now: int = Time.get_ticks_msec()
	var frame: int = clampi(now - _frame_ms, 0, SEEN_FRAME_MS) if _frame_ms >= 0 else 0
	_frame_ms = now
	if Engine.get_process_frames() <= _offered_frame or not _callout.visible:
		return
	if _back_seen >= 0:
		_back_seen += frame
	if _asking_at >= 0:
		_asked_seen += frame


## How long the Save card's Save and the end card's answers take no press after
## they come, in ms: each comes where the hand just pressed (the last part's
## glow, the card's Save), and a second press on its way landed on what came
## (the modals1 rule; uxaudit11 #8: Keep building sat under the pointer that
## pressed Save, its tooltip up).
const ANSWERS_SETTLE_MS := 600
## The foot's mode as last laid out, and when it came.
var _answers_mode: String = "-"
var _answers_at: int = -100000


## Whether the foot's answers have stood [constant ANSWERS_SETTLE_MS]: a press
## on them before is one meant for what stood there, and does nothing. Nor
## does one from the pointer that pressed the Save card's Save, still where
## Save stood ([member _lingering]): the card could not stand clear of it.
func _answers_settled() -> bool:
	return Time.get_ticks_msec() - _answers_at >= ANSWERS_SETTLE_MS \
		and not (_lingering and _callout.clear_of.has_point(_pressed_at))


## Whether the pointer that pressed the Save card's Save has stayed where Save
## stood since (Callout.clear_of), and where it last pressed. Where a phone's
## room held the end card nowhere clear of it, Put it in the village came up
## there, and a second tap on Save, or a press from a pointer left resting,
## put the house in the village unasked (sharer_probe (c)). A move or a press
## anywhere else, and the answers there are the person's to press.
var _lingering: bool = false
var _pressed_at: Vector2 = Vector2.INF


func _input(event: InputEvent) -> void:
	if _finger_waits and _pressed_on_model(event):
		_finger_waits = false
	if not _lingering or not event is InputEventMouse:
		return
	var at: Vector2 = (event as InputEventMouse).position
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_pressed_at = at
	if not _callout.clear_of.has_point(at):
		_lingering = false


## The card's foot: the end's answers ("end"), the Save card's Save ("save"),
## Bring it back ("back"), Skip's question ("ask"), or nothing ("").
func _answers(mode: String) -> void:
	if mode != _answers_mode:
		# The Save card turned into the end card: where its Save stood stays
		# clear of the end's answers while they stand (Callout.clear_of).
		if mode not in ["end", "village"]:
			_callout.clear_of = Rect2()
			_lingering = false
		elif _answers_mode == "save" and _save.visible:
			_callout.clear_of = _save.get_global_rect()
			_lingering = true
		_answers_mode = mode
		_answers_at = Time.get_ticks_msec()
		_hush_tips()
		# The name asked: typed straight in at a desk; a finger taps the field
		# (its keyboard up only when asked for).
		if mode == "name" and not _touch():
			_name_field.grab_focus.call_deferred()
	for button: Button in [_friend, _share]:
		if button.visible != (mode == "end"):
			button.visible = mode == "end"
	# The village is the house's alone; the car's end has Share it for its
	# primary (nextbuild: no second village).
	var house_end: bool = mode == "end" and build == BUILD_HOUSE
	if _village.visible != house_end:
		_village.visible = house_end
	var share_look: StringName = &"SecondaryButton" if build == BUILD_HOUSE else &"PrimaryButton"
	if _share.theme_type_variation != share_look:
		_share.theme_type_variation = share_look
	# The next build, offered once on the house's last card.
	var next_shown: bool = house_end and next_offerable()
	if _next.visible != next_shown:
		_next.visible = next_shown
	if _play.visible != (mode == "play"):
		_play.visible = mode == "play"
		_play.disabled = false
	# The village's own (village_state): Keep building under its words, See
	# it in the village once the house is in.
	if _keep.visible != (mode in ["end", "village"]):
		_keep.visible = mode in ["end", "village"]
	var see: bool = mode == "village" and village_state == "in"
	if _see_village.visible != see:
		_see_village.visible = see
	# The name on the plot, asked (naming): the field, Skip and Save name,
	# Keep building put by meanwhile (the question is one press either way).
	for named_one: Control in [_name_field, _name_skip, _name_save]:
		if named_one.visible != (mode == "name"):
			named_one.visible = mode == "name"
	var week_shown: bool = mode == "end" and _week_known()
	if _week.visible != week_shown:
		_week.visible = week_shown
	if _save.visible != (mode == "save"):
		_save.visible = mode == "save"
	if _back.visible != (mode == "back"):
		_back.visible = mode == "back"
	# The two last steps' own (yourhouse): the roof's swatches, the own
	# part's chips, each lit at what is chosen.
	if _roofs.visible != (mode == "roof"):
		_roofs.visible = mode == "roof"
		if mode == "roof":
			_dress_roofs()
	var held: int = _offered_in_hand() if mode == "own" else -1
	for k: int in _own_chips.size():
		var chip: Button = _own_chips[k]
		if chip.visible != (mode == "own"):
			chip.visible = mode == "own"
		if chip.button_pressed != (k == held):
			chip.set_pressed_no_signal(k == held)
	for button: Button in [_end_guide, _go_on]:
		if button.visible != (mode == "ask"):
			button.visible = mode == "ask"
	# The row over the end's column holds none of the end's answers: shown only
	# with one of its own, so no gap of it stands over the column.
	var row_used: bool = _callout.answers.get_children().any(func(one: Node) -> bool: return (one as Control).visible)
	if _callout.answers.visible != row_used:
		_callout.answers.visible = row_used
	if _callout.foot.visible == mode.is_empty():
		_callout.foot.visible = not mode.is_empty()


## The foot's buttons with no tooltip while they settle ([constant
## ANSWERS_SETTLE_MS]), their words back after: the pointer that pressed what
## stood there rests on one as the card comes, and its tooltip stood over the
## card's corner the moment the end card came (uxaudit12 #10).
func _hush_tips() -> void:
	var foot: Array[Control] = [_friend, _share, _village, _see_village, _keep, _week, _save, _back, _end_guide, _go_on,
		_name_skip, _name_save, _next, _play]
	for one: Node in _roofs.get_children():
		foot.append(one as Control)
	foot.append_array(_own_chips)
	for button: Control in foot:
		if not button.has_meta(&"tip"):
			button.set_meta(&"tip", button.tooltip_text)
		button.tooltip_text = ""
	if not is_inside_tree():
		return
	var at: int = _answers_at
	get_tree().create_timer(ANSWERS_SETTLE_MS / 1000.0).timeout.connect(func() -> void:
		if at != _answers_at:
			return
		for button: Control in foot:
			if is_instance_valid(button):
				button.tooltip_text = str(button.get_meta(&"tip", "")))


## Bring it back put away, and the card with it. [param said]: its time ran
## out, and the status line says the way back for a while after
## (uxaudit9 #10: nothing on screen said the guide had ended, or how to get
## it back). [param why]: what took it ([member _back_ended]).
func _end_back(said: bool = false, why: String = "") -> void:
	if _back_seen < 0:
		return
	_back_seen = -1
	_back_ended = why
	_callout.head.visible = true
	_answers("")
	if not is_running():
		_callout.visible = false
		if said and shell.bar != null:
			shell.bar.say_again(ENDED)


## Bring it back pressed: the guide again on its own model, at the part the
## house is at (read from the model, as every step is), Undo's lesson where
## it was, and no longer kept as skipped.
func _resume() -> void:
	if _back_seen < 0:
		return
	_end_back(false, "pressed")
	if is_running() or _doc == null or not _doc.is_open or _shown_doc() != _doc:
		return
	ShellPrefs.put(_pref(), "")
	_begun_by = 0
	_room_made()
	_undo = _skipped_undo
	if _skipped_began >= 0:
		began_ms = _skipped_began
	_step()
	_follow()


## Save, on the Save card: the person's own Save of the house, under its name
## (numbered where a saved model has it: never a question over the card), and
## the card is the end card at the next look ([method _step]: saved, nothing
## unsaved).
func _save_it() -> void:
	if _at != SAVE_AT or shell.bar == null or not _answers_settled():
		return
	var name: String = ModelStore.free_name(shell.store.title) if not shell.store.has_own_file() \
		else shell.store.title
	if await shell.bar.call("save_named", name):
		_saved = true
		# The first house this device saved, for Welcome back's offer of the
		# village while it is not in it (StudioStart, uxaudit14 #2). Never
		# the car's: it has no village.
		if build == BUILD_HOUSE:
			ShellPrefs.put("first_house", shell.store.known_path())
			ShellPrefs.put("first_house_village", 0)
			MadeHere.tell_page()
		_step()
		_follow()


## The roof's swatches in the library's colours, at the card's size (a
## fingertip's height on touch, the six sharing the card's width at the
## row's own spacing), the one on the roof now ringed, each named by its
## colour.
func _dress_roofs() -> void:
	var library: PartLibrary = shell.builder.library if shell != null and shell.builder != null else null
	if library == null:
		return
	var side: float = 44.0 if _touch() else 30.0
	var dense: float = Icons.density(_callout) * maxf(_callout.scale.x, 1.0)
	var now: int = _roof_now()
	for swatch: Node in _roofs.get_children():
		var button := swatch as TextureButton
		var code: int = int(str(button.name).get_slice("_", 3))
		var colour: PartLibrary.BrickColor = library.color(code)
		if colour == null:
			continue
		button.custom_minimum_size = Vector2(0.0, side)
		button.texture_normal = SelectionCard.swatch_picture(colour, false, dense, side)
		button.texture_hover = SelectionCard.swatch_picture(colour, true, dense, side)
		button.texture_pressed = SelectionCard.swatch_picture(colour, true, dense, side)
		button.set_pressed_no_signal(code == now)
		var said: String = PartWords.colour_shown(colour)
		button.set_meta(&"tip", said)
		button.accessibility_name = said
		if Time.get_ticks_msec() - _answers_at >= ANSWERS_SETTLE_MS:
			button.tooltip_text = said


## The colour the roof's slopes are now: the one they share, else -1.
func _roof_now() -> int:
	var found: int = -1
	for brick: BrickWorld.Brick in shell.world.bricks():
		if brick.part_id != SLOPE or shell.store.scenery.has(brick.id):
			continue
		if found >= 0 and brick.color_code != found:
			return -1
		found = brick.color_code
	return found


## A roof swatch pressed (Choose your roof): the house's four slopes painted
## its colour, as one step one Undo takes back (Builder.paint_bricks), and the
## step done: the part of the person's own is next. Later slopes the house
## asks for (one taken back) come in it.
func _roof_chosen(code: int) -> void:
	if not _roof_step() or not _answers_settled():
		_dress_roofs()
		return
	var slopes := PackedInt64Array()
	for brick: BrickWorld.Brick in shell.world.bricks():
		if brick.part_id == SLOPE and not shell.store.scenery.has(brick.id):
			slopes.append(brick.id)
	shell.builder.paint_bricks(slopes, code)
	roof = code
	for t: Array in _targets:
		if str(t[0]) == SLOPE:
			t[1] = code
	_step()
	_follow()


## A part of the person's own chosen on its chip (Add something of your own):
## it comes into the hand, in its colour and turned to its glow (_ready_hand),
## as a part taken from Parts or Simple's tray does; a phone opens no sheet
## for it. Another chip chosen swaps it.
func _own_chosen(k: int) -> void:
	if not _own_step() or not _answers_settled() or k < 0 or k >= _offers.size():
		_follow()
		return
	var part: String = str(_offers[k][0])
	shell.builder.library.request_mesh(part, true)
	var simple: Node = _simple()
	if simple != null:
		simple.call("hand_part", part)
	else:
		shell.app.call("_on_part_chosen", part)
		shell.builder.held_face = "up"
	# Its colour and turn handed afresh, as a new step's part is.
	_colour_handed = -1
	_turn_handed = -1
	_follow()


## Which offer ([member _offers]) the part in hand is, at the own step; -1 for
## none.
func _offered_in_hand() -> int:
	if not _own_step() or _offers.is_empty():
		return -1
	var held: String = _held()
	for k: int in _offers.size():
		if str(_offers[k][0]) == held:
			return k
	return -1


## The house's roof step, its own part's step, and the car's Play: each only
## in its own build (the car's ninth part is at the house's roof's index).
func _roof_step() -> bool:
	return build == BUILD_HOUSE and _at == ROOF_AT


func _own_step() -> bool:
	return build == BUILD_HOUSE and _at == OWN_AT


func _play_step() -> bool:
	return build == BUILD_CAR and _at == PLAY_AT


## The build's parts as its plan reads them ([constant HOUSE] or [constant
## CAR]), and what each part's step says ([constant TEACH], [constant
## CAR_TEACH]).
func _parts() -> Array:
	return CAR if build == BUILD_CAR else HOUSE


func _teach() -> Array[String]:
	return CAR_TEACH if build == BUILD_CAR else TEACH


## The step's part and its place, as [part, colour, Transform3D, AABB, turns
## that count]: one of the build's parts, or at the own step the offer the
## hand holds; [] for none (the roof, the own step before a choice, Play,
## Save).
func _goal() -> Array:
	if _at >= 0 and _at < _targets.size():
		return _targets[_at]
	var k: int = _offered_in_hand()
	return _offers[k] if k >= 0 else []


## The offers' glows shown, each where it goes in its colour, breathing with
## the step's (the own step before a choice), or put away.
func _show_offers(shown: bool, glow: float = GLOW_LOW) -> void:
	for k: int in _offer_ghosts.size():
		var offer: MeshInstance3D = _offer_ghosts[k]
		var on: bool = shown and k < _offers.size()
		if on:
			var mesh: Lbm.PartMesh = shell.builder.library.mesh_for(str(_offers[k][0]))
			on = mesh != null and not mesh.surfaces.is_empty()
			if on:
				if offer.mesh != mesh.surfaces[0]:
					offer.mesh = mesh.surfaces[0]
				offer.transform = _offers[k][2]
				var look: ShaderMaterial = offer.material_override as ShaderMaterial
				look.set_shader_parameter("tint", shell.builder.library.color(int(_offers[k][1])).shown)
				look.set_shader_parameter("glow", glow)
		if offer.visible != on:
			offer.visible = on


## Share it, at the end: the house shared (Main.share_it: the Share panel,
## the link made in the same press), the panel over the card, which waits,
## its while held, and is back when the panel goes, Put it in the village
## still its first answer. It put the card away as done: a person who shared
## first (the act the home's hero ends on) lost the village, its sign-up, the
## name on the plot and the founding mark, and nothing brought them back
## (uxaudit14 #2). Only Keep building ends it.
func _share_it() -> void:
	if not _answers_settled():
		return
	sharing = true
	_sharing_at = Time.get_ticks_msec()
	_share_seen = false
	_callout.visible = false
	_ring.visible = false
	shell.app.call("share_it")


## Whether the Share panel is up (Main's, made by Share it).
func _share_up() -> bool:
	var panel: Variant = shell.app.get("_share_panel_made") if shell != null and shell.app != null else null
	return panel is Control and is_instance_valid(panel) and (panel as Control).is_visible_in_tree()


## While Share it's panel is up: seen up once, then gone (its Done, ×,
## Escape), the card back with its while from now and its answers settling
## first, so the press that put the panel away lands on none of them. Never
## seen up in SHARE_WAIT_MS (no panel: viewing, not built), the card back.
func _follow_share() -> void:
	if _share_up():
		_share_seen = true
		ended_ms = Time.get_ticks_msec()
		return
	if not _share_seen and Time.get_ticks_msec() - _sharing_at < SHARE_WAIT_MS:
		return
	sharing = false
	ended_ms = Time.get_ticks_msec()
	_answers_at = Time.get_ticks_msec()


## Put it in the village, at the end (village): signed out, Main.village_door
## first, the street with the house on its next free plot over the sign-in
## (villagedoor), the card as it was behind it ("door"); once somebody is in,
## the card says it is putting the house in, only then (it said so behind the
## door, before anything was: APP_UX16 F3), while Main.village_it publishes
## the house and places it, with no second press; then where it is, with See
## it in the village, or why not, with the end's answers again to try once
## more. Not now at the door leaves the end card as it was.
func _put_in_village() -> void:
	if not _answers_settled() or village_state in ["working", "door"] or shell.app == null:
		return
	# The run it was pressed in: an answer for an earlier run is never this one's.
	var run: int = began_ms
	village_state = "door"
	BwSpinner.busy(_village, true)
	_follow()
	var yes: bool = await shell.app.call("village_door")
	if began_ms == run and village_state == "door":
		village_state = "working" if yes else ""
	if not yes:
		BwSpinner.busy(_village, false)
		_follow()
		return
	_place(run)


## The house put in, somebody in ([method _put_in_village], [method
## resume_village]): the card says so while Main.village_it publishes and
## places it, then where it is, or why not.
func _place(run: int) -> void:
	if began_ms == run and is_running():
		village_state = "working"
		_village_words = atr("Putting your house in the village…")
		BwSpinner.busy(_village, true)
		_follow()
	var said: Dictionary = await shell.app.call("village_it")
	BwSpinner.busy(_village, false)
	_mark_in(said)
	# The card put away meanwhile (Keep building, another model): the answer
	# is still the person's, said in the bell and the status line with See it
	# (uxaudit13 #1: it was dropped, and nobody was told "no. N").
	if not is_running() or began_ms != run:
		if began_ms == run:
			village_state = "in" if bool(said.get("ok", false)) else ""
		_tell_away(said)
		return
	# The card's while starts again from the answer: a person who went to
	# their mail for the code was past it before the house was in.
	ended_ms = Time.get_ticks_msec()
	if bool(said.get("ok", false)):
		village_said = said
		village_state = "in"
		plot_name = str(said.get("by", ""))
		# No name on the plot yet: the card asks it, once.
		name_asked = plot_name.is_empty() and name_saver.is_valid()
		_village_words = _in_words()
	elif str(said.get("why", "")).is_empty():
		village_state = ""
	else:
		village_state = "failed"
		_village_words = str(said["why"])
	_follow()


## Where the house is, in the card's words: its plot, whose it is once
## named, and the founding builder's number.
func _in_words() -> String:
	var plot: int = int(village_said.get("plot", 0))
	var founder: int = int(village_said.get("founder", 0))
	var where: String = (atr("Your house is no. %d in the village, by %s.") % [plot, plot_name]) if not plot_name.is_empty() \
		else atr("Your house is no. %d in the village, beside everyone else's first house.") % plot
	return where + ((" " + atr("You are founding builder no. %d.") % founder) if founder > 0 else "") \
		+ ((" " + atr("Whose name goes on its plot?")) if name_asked else "")


## Save name pressed (or Enter in the field): the name typed saved as the
## profile's, and the card says the house is theirs by it; refused, the
## deployment's words why, the field kept to try again.
func _save_name() -> void:
	var typed: String = _name_field.text.strip_edges()
	if not name_asked or not _answers_settled() or _name_save.disabled or not name_saver.is_valid():
		return
	if typed.is_empty():
		_name_field.grab_focus()
		return
	_name_save.disabled = true
	BwSpinner.busy(_name_save, true)
	var run: int = began_ms
	var saved: Dictionary = await name_saver.call(typed)
	BwSpinner.busy(_name_save, false)
	_name_save.disabled = false
	if not is_running() or began_ms != run:
		if bool(saved.get("ok", false)):
			shell.bar.say(tr("Your plot says %s.") % str(saved["name"]))
		return
	ended_ms = Time.get_ticks_msec()
	if bool(saved.get("ok", false)):
		name_asked = false
		plot_name = str(saved.get("name", typed))
		_village_words = _in_words()
	else:
		_village_words = str(saved.get("why", ""))
	_follow()


## Skip on the name's question: the plot keeps "a builder".
func _skip_name() -> void:
	if not name_asked or not _answers_settled():
		return
	name_asked = false
	ended_ms = Time.get_ticks_msec()
	_village_words = _in_words()
	_follow()


## The house in: this device keeps that its first house is (Welcome back
## then offers the village no more).
func _mark_in(said: Dictionary) -> void:
	if bool(said.get("ok", false)) and int(said.get("plot", 0)) > 0:
		ShellPrefs.put("first_house_village", int(said["plot"]))
		# The home's village row says its number in this browser (MadeHere).
		MadeHere.tell_page()


## Welcome back's Put it in (StudioStart, uxaudit14 #2): the first house this
## device saved, not in the village, opened by Main, then put in by the end
## card's own path (Main.village_it: the door where there is no account, the
## house published to it and placed); where it went, or why not, in the bell
## and the status line with See it, as an answer after the card is.
func put_in_village_later() -> void:
	if village_state in ["working", "door"] or shell == null or shell.app == null:
		return
	village_state = "working"
	var said: Dictionary = await shell.app.call("village_it")
	village_state = "in" if bool(said.get("ok", false)) else ""
	_mark_in(said)
	_tell_away(said)


## Back from a sign-in that took the page away (orangecheck, Google or GitHub
## on the web: Account.leaving) with the door up for the village: the house
## this device's guide saved, which Main has opened in the tab shown, given
## its end card again, saying it is putting the house in, and put in with no
## second press, as the card's own press goes on after a code (villagedoor).
## False, nothing changed, where the model shown is not the guide's whole
## house on its plate (its plan finds no plate, or a part is not where the
## guide put it): Main then puts it in by Welcome back's path.
func resume_village() -> bool:
	if is_running() or _waiting_for_new or shell == null or shell.app == null:
		return false
	# The village is the house's: its plan, whatever build ran last (the car).
	build = BUILD_HOUSE
	_targets.clear()
	_standing.clear()
	_offers.clear()
	_own_standing = -1
	# A slope in any roof colour is the roof's ([method _read]).
	roof = RED
	_doc = _shown_doc()
	if _doc == null or not _plan():
		_targets.clear()
		_offers.clear()
		roof = -1
		return false
	_read()
	if _standing.count(true) < HOUSE.size():
		_targets.clear()
		_standing.clear()
		_offers.clear()
		_own_standing = -1
		roof = -1
		return false
	var painted: int = _roof_now()
	roof = painted if painted >= 0 else RED
	_frame_house()
	_at = SAVE_AT + 1
	_saved = true
	_away = false
	_steps_told = PARTS + 1
	began_ms = Time.get_ticks_msec()
	ended_ms = began_ms
	village_state = ""
	village_said = {}
	_village_words = ""
	name_asked = false
	plot_name = ""
	_callout.side = ""
	var docs: DocumentManager = shell.app.get("_docs") as DocumentManager
	if docs != null and not docs.active_changed.is_connected(_on_tab):
		docs.active_changed.connect(_on_tab)
	Wake.all("guide")
	set_process(true)
	_place(began_ms)
	return true


## The village's answer after the card was put away: in the bell, with See
## it, and the status line; or why not, in the status line.
func _tell_away(said: Dictionary) -> void:
	if bool(said.get("ok", false)):
		var plot: int = int(said.get("plot", 0))
		var founder: int = int(said.get("founder", 0))
		var page: String = str(said.get("page", ""))
		if page.is_empty():
			page = Deployment.api_base() + "/village?house=%d" % plot
		var words: String = tr("Your house is no. %d in the village.") % plot
		Notices.post("village_in", words, tr("See it"), _open_page.bind(page),
			tr("You are founding builder no. %d.") % founder if founder > 0 else "", "share")
		shell.bar.say(words + " " + tr("See it from the bell."))
	elif not str(said.get("why", "")).is_empty():
		shell.bar.say(str(said["why"]))


func _open_page(page: String) -> void:
	Outside.open_link(page)


## See it in the village, once the house is in: the village's page, the
## house ringed on its plot (/village?house=N).
func _see_it() -> void:
	if not _answers_settled() or village_said.is_empty():
		return
	Outside.open_link(str(village_said.get("page", Deployment.api_base() + "/village?house=%d" % int(village_said.get("plot", 0)))))

## Whether the studio knows this week's quick build with a template
## (Main.week_now): the end's line then says its name, and keeps its template.
func _week_known() -> bool:
	var week: Variant = shell.app.call("week_now") if shell != null and shell.app != null \
		and shell.app.has_method("week_now") else {}
	var start: String = str((week as Dictionary).get("start", "")) if week is Dictionary else ""
	var template: String = start.get_slice("copy=", 1).get_slice("&", 0) if start.contains("copy=") else ""
	if not SharedModels.is_id(template):
		_week_template = ""
		return false
	_week_template = template
	# Asked at every turn of the card (_answers): its words set only when
	# they change, so the card is never laid out again for nothing.
	var words: String = "This week: %s · Start" % SharedModels.worded(week as Dictionary, "title")
	if _week.text != words:
		_week.text = words
	return true


## This week's quick build, at the end: the card put away as done, and a
## copy of its template opened on the baseplate (Main.start_week).
func _start_week() -> void:
	if not _answers_settled() or _week_template.is_empty():
		return
	var template: String = _week_template
	stop("done")
	shell.app.call("start_week", template)


## Next build, on the house's last card: the house kept as done, and the car
## begun on a plate of its own, in a tab beside the house (File, New's).
func _start_next() -> void:
	if not _answers_settled() or build != BUILD_HOUSE or not next_offerable():
		return
	stop("done")
	begin_next(BY_NEXT)


## Play, on the car's card: the car driven a little way out and back
## ([constant DRIVE_STUDS] each way), its wheels turning as they roll, by
## the drive Motions plays (MotionPlayer: the wheels found on their pins,
## each turned for the way its tyre rolls), drawn a frame at a time
## (BrickWorld.set_drawn) and nothing kept: the car stands where it was built,
## and no step goes into the history. Played out, Save is next.
func _play_it() -> void:
	if not _play_step() or not _answers_settled() or not _drive.is_empty():
		return
	# Main's player, untyped: the first screen does not compile Motions'
	# player, which loads later (tests/test_later.py).
	var player: Object = shell.app.get("_motions") if shell.app != null else null
	if player == null:
		return
	var path: Motions.Path = player.call("drive_path", [["STRAIGHT", DRIVE_STUDS, 0.0]], DRIVE_S)
	var motion := Motions.Motion.new()
	motion.name = "Drive"
	motion.path = path
	var run: Object = player.call("begin", motion)
	player.call("advance", run)
	player.call("finish", run, false)
	var frames: Array = (run.get("frames") as Array).duplicate()
	var back: Array = frames.duplicate()
	back.reverse()
	_drive = frames + back
	_drive_at = 0.0
	_drive_shown = -1
	var turned: Array = _turned_most(frames)
	drive_said = {"wheels": path.wheels.size(), "frames": _drive.size(), "turned": turned[0], "turning": turned[1],
		"said": str((player.get("results") as Dictionary).get("drive", ""))}
	if _drive.is_empty():
		# Nothing to drive (no wheel on the ground): nothing to wait for.
		played = true
		_step()
	_follow()


## How far, in degrees, the wheels of the car turned over the drive, frame to
## frame (a whole round and more is more than 360): the least of any that
## turned, and how many turned, for a check. [least degrees, how many].
func _turned_most(frames: Array) -> Array:
	var turned: Dictionary = {}   ## wheel id -> degrees
	for n: int in range(1, frames.size()):
		var was: Dictionary = frames[n - 1]
		var now: Dictionary = frames[n]
		for key: Variant in now:
			if not was.has(key):
				continue
			var brick: BrickWorld.Brick = shell.world.get_brick(int(key))
			if brick == null or brick.part_id != WHEEL:
				continue
			var a: Quaternion = (was[key] as Transform3D).basis.get_rotation_quaternion()
			var b: Quaternion = (now[key] as Transform3D).basis.get_rotation_quaternion()
			turned[key] = float(turned.get(key, 0.0)) + rad_to_deg(a.angle_to(b))
	var least: float = INF
	for key: Variant in turned:
		least = minf(least, float(turned[key]))
	return [least if not turned.is_empty() else 0.0, turned.size()]


## Play's drive a frame on, at the pace Motions plays (MotionPlayer.PLAY_FPS):
## each frame drawn as it stands, and at its end the car drawn where it was
## built, played, and Save next.
func _drive_on(delta: float) -> void:
	if _drive.is_empty():
		return
	var n: int = int(_drive_at)
	if n >= _drive.size():
		_drive = []
		shell.world.set_drawn({})
		played = true
		_step()
		return
	if n != _drive_shown:
		_drive_shown = n
		shell.world.set_drawn(_drive[n])
	# A slow frame takes the drive no further than a frame: every one is seen.
	_drive_at += minf(delta, 1.0 / float(DRIVE_FPS)) * float(DRIVE_FPS)


var _drive_shown: int = -1


## Build it with a friend, at the end: the card put away as done, a session
## started on the house and its link copied (Main.build_with_friend).
func _build_with_friend() -> void:
	if not _answers_settled():
		return
	stop("done")
	shell.app.call("build_with_friend")


## Kept for Main, which put the old offer away: ends it without a mark.
func _withdraw() -> void:
	_waiting_for_new = false
	if is_running():
		_put_away()


func _put_away() -> void:
	_stop_drive()
	_at = -1
	_away = false
	sharing = false
	lesson = ""
	_callout.visible = false
	_ring.visible = false
	lit = null
	_ghost.visible = false
	_show_offers(false)
	# Off its tab's builder, which a closed tab frees with what it holds.
	if _glows.get_parent() != self:
		_glows.reparent(self, false)
	set_process(false)
	_let_go()
	# The status line's hint back, the bar woken to say it.
	Wake.all("guide")


## Play's drive stopped where it is, the car drawn where it stands.
func _stop_drive() -> void:
	if _drive.is_empty():
		return
	_drive = []
	if shell.world != null:
		shell.world.set_drawn({})


## The hand no longer drawn to the glow nor kept off the plate.
func _let_go() -> void:
	# The tab shown's hand, and its own tab's while another is shown.
	var hands: Array = [shell.builder]
	if _doc != null and _doc.is_open and is_instance_valid(_doc.builder):
		hands.append(_doc.builder)
	for hand: Builder in hands:
		if hand == null:
			continue
		if hand.magnet == _magnet:
			hand.magnet = Callable()
		if hand.may_put == _may_put:
			hand.may_put = Callable()


func is_running() -> bool:
	return _at >= 0


## Running and on its own tab: its card says the one next thing there, so
## the status line, Simple's tray and a phone's bar say no hint of their own.
## On another tab it is waiting, and they say theirs.
func guiding() -> bool:
	return is_running() and not _away


## The document of the tab shown, or null before the window holds one.
func _shown_doc() -> ModelDocument:
	var docs: DocumentManager = shell.app.get("_docs") as DocumentManager if shell.app != null else null
	var view: DocView = docs.active() if docs != null else null
	return view.doc if view != null else null


## The window shows [param view]'s tab: on the house's own, the guide carries
## on where it was, the hand drawn to the glow again; on any other, its card,
## ring and glow go, that tab's hand is nobody's guide's (the window's hooks
## are copied to a new tab's builder: DocRebind.copy_hooks), and it waits.
func _on_tab(view: DocView, _was: DocView) -> void:
	if not is_running():
		return
	var hand: Builder = view.doc.builder if view != null and view.doc != null else null
	_away = view == null or view.doc != _doc
	if not _away:
		if _glows.get_parent() != hand:
			_glows.reparent(hand, false)
		hand.magnet = _magnet
		hand.may_put = _may_put
		set_process(true)
		Wake.all("guide")
		_follow()
		return
	# Play's drive is the car's tab's: drawn there no more.
	if not _drive.is_empty() and _doc != null and is_instance_valid(_doc.world):
		_drive = []
		_doc.world.set_drawn({})
	_callout.visible = false
	_ring.visible = false
	lit = null
	_ghost.visible = false
	_show_offers(false)
	# Kept off any tab's builder while away: one closed frees what it holds.
	if _glows.get_parent() != self:
		_glows.reparent(self, false)
	if hand != null:
		if hand.magnet == _magnet:
			hand.magnet = Callable()
		if hand.may_put == _may_put:
			hand.may_put = Callable()
	set_process(false)
	Wake.all("guide")


## Where it is, for a check: the lesson on the line ("pick", "colour",
## "turn", "put", "again", "undo", "back", "save", "end"...), or "" when it
## is not running.
func step_name() -> String:
	return lesson if _at >= 0 else ""


## Which step it is at: a part's index 0 to 7, [constant ROOF_AT],
## [constant OWN_AT], [constant SAVE_AT], SAVE_AT + 1 at the end, -1 when not
## running.
func step_index() -> int:
	return _at


## Where the ghost of [param at] stands and what it is, for a check:
## {part, colour, at (Transform3D), box (AABB)}; {} before the plate is read.
func target(at: int) -> Dictionary:
	var t: Array = _goal() if _own_step() and at == _at else []
	if t.is_empty() and (at < 0 or at >= _targets.size()):
		return {}
	if t.is_empty():
		t = _targets[at]
	return {"part": t[0], "colour": t[1], "at": t[2], "box": t[3]}


## The parts of the person's own offered, for a check: {name, part, colour,
## at, box} each, in [constant OWN]'s order; and which stands (-1 none).
func offers() -> Array:
	return _offers.map(func(t: Array) -> Dictionary:
		return {"name": t[5], "part": t[0], "colour": t[1], "at": t[2], "box": t[3]})


func own_standing() -> int:
	return _own_standing


## The house's parts that stand where their ghosts are, the person's own
## among them.
func standing() -> int:
	return _standing.count(true) + (1 if _own_standing >= 0 else 0)


## The house's parts as the model holds them now, its baseplate left out:
## [part, colour] each, sorted, for a check that two houses differ.
func parts_now() -> Array:
	var out: Array = []
	for id: int in _model():
		out.append([str(_model()[id][0]), int(_model()[id][1])])
	out.sort()
	return out


## What the card says now, for a check: {step, words, lesson, lit (the ringed
## control's name or ""), card (its box in the window, or an empty Rect2
## while it is not shown), side (where it stands by the glow), squeezed (no
## side held it whole), glow (the glow's box on the screen it points at)}.
func said() -> Dictionary:
	return {"step": _tag.text, "words": _words.text, "lesson": lesson,
		"lit": str(lit.name) if lit != null else "", "card": _callout.drawn_rect(),
		"side": _callout.side, "squeezed": _callout.squeezed, "glow": _glow_box,
		# Skip's box, which stands Callout.MIN_AWAY points from the glow.
		"skip": _callout.held_rect(), "points": _callout.scale.x,
		# The turn lesson's part in hand on the screen (hand_said), {} out of it.
		"hand": hand_said(),
		# The eight marks under the step: how many are filled, of how many; and
		# the house's box the card stands beside.
		"marks": _callout.marks.filled if _callout.marks.visible else -1, "of": _callout.marks.of,
		"house": _house_box}


## Where it is, for a browser check (window.brickworksState.guide; the canvas
## has no card a page can read): {step (1 to 8 a part, 9 the roof, 10 the
## part of their own, 11 Save, 12 the end, 0 not running; the car's 1 to 9 a
## part, 10 Play, 11 Save, 12 the end), build (1 the house, 2 the car), of
## (9, the parts), lesson, words (the card's), away (on another tab),
## kept (ShellPrefs' "first_build", the car's "next_build": "", "skipped" or
## "done"), next (the car may be offered: next_offerable), glow and card
## (each {x, y, w, h} on the page, {} while not drawn)}. A check puts a part
## on the glow's middle, as a person aims at it, never round the card,
## whose Skip ended it in one press (uxaudit8 #1, its walk's own click).
func page_state(to_window: Transform2D, per_css: float) -> Dictionary:
	var on_page: Callable = func(box: Rect2) -> Dictionary:
		if box.size == Vector2.ZERO:
			return {}
		var shown: Rect2 = to_window * box
		return {"x": roundi(shown.get_center().x / per_css), "y": roundi(shown.get_center().y / per_css),
			"w": roundi(shown.size.x / per_css), "h": roundi(shown.size.y / per_css)}
	var drawn: bool = is_running() and not _away
	var backing: bool = _back_seen >= 0 and _callout.visible
	var asked: bool = drawn and asking()
	return {"step": _at + 1 if is_running() else 0, "of": PARTS, "lesson": lesson if is_running() else "",
		"build": build, "next": next_offerable(), "played": played and build == BUILD_CAR,
		"driving": not _drive.is_empty(),
		"words": _words.text if drawn or backing else "", "away": _away, "kept": str(ShellPrefs.value(_pref())),
		"glow": on_page.call(_glow_box) if drawn and _ghost.visible else {},
		# The house made theirs (yourhouse): its roof's colour (-1 not chosen),
		# the part of their own standing ("" none), each offer's glow on the
		# page while the card asks which, and the view's turn at the end, its
		# share done (-1 not turning).
		"roof": roof if is_running() else -1,
		"own": str(_offers[_own_standing][5]) if is_running() and _own_standing >= 0 else "",
		"offers": _offers_on_page(on_page) if drawn and lesson == "own" else {},
		"turning": shell.camera.round_share() if shell.camera != null else -1.0,
		"card": on_page.call(_callout.drawn_rect()) if (drawn or backing) and _callout.visible else {},
		# The whole house's box (guidefix: the card keeps off it), and the
		# step's marks filled ({} and -1 while not drawn).
		"house": on_page.call(_house_box) if drawn else {},
		"marks": _callout.marks.filled if drawn and _callout.marks.is_visible_in_tree() else -1,
		# The house's parts standing where they go, and whether the part in hand
		# is drawn and would be refused where it is (red): a walk's look after a
		# part goes down (guidefix).
		"standing": standing() if is_running() else 0,
		"hand_red": drawn and shell.builder.has_preview() and not shell.builder.can_place(),
		# After Skip: the card's Bring it back is up, for this many ms more on
		# the person's clock (_seen), and why the last one went (_back_ended):
		# a check on a busy box tells its own lateness ("time") from an offer
		# taken.
		"back": backing,
		"back_left": maxi(BACK_MS - _back_seen, 0) if backing else 0,
		"back_ended": _back_ended,
		# Skip pressed: its question is up, the guide going on under it, for
		# this many ms more on the person's clock, and why the last one went
		# (_ask_ended).
		"asking": asked,
		"ask_left": maxi(ASK_MS - _asked_seen, 0) if asked else 0,
		"ask_ended": _ask_ended,
		# Put it in the village: "" before, door (its street and sign-in up,
		# the card as it was), working, in, failed; the name on
		# the plot asked now, and the name it has ("" for "a builder").
		"village": village_state,
		# Share it's panel up over the end card, which waits behind it.
		"sharing": sharing,
		"name_asked": name_asked and village_state == "in",
		"plot_name": plot_name,
		# The turn lesson: the part in hand, {drawn, on_glow, turns_left, box
		# ({x, y, w, h} on the page)}, {} out of it (uxaudit10 #4).
		"hand": _hand_on_page(on_page) if drawn else {}}


## Each offer's glow on the page by its name ({x, y, w, h}), for a check.
func _offers_on_page(on_page: Callable) -> Dictionary:
	var out: Dictionary = {}
	for t: Array in _offers:
		out[str(t[5])] = on_page.call(_on_screen([t[3]]))
	return out


func _hand_on_page(on_page: Callable) -> Dictionary:
	var hand: Dictionary = hand_said()
	if hand.is_empty():
		return {}
	return {"drawn": hand["drawn"], "on_glow": hand["on_glow"], "turns_left": hand["turns_left"],
		"box": on_page.call(hand["box"])}


## Every line it can say, for a check of its words: each lesson with a
## finger's words and a mouse's, and the end.
func cards() -> Array:
	var out: Array = []
	for touch: bool in [true, false]:
		for one: String in ["pick", "colour", "turn", "undo", "back", "astray", "save"] + TEACH:
			out.append([_title_for(0), _say(one, touch, "3001", WHITE)])
		for part: String in ["3001", SLOPE, "33cc01"]:
			out.append([_title_for(0), _say("refused", touch, part, WHITE)])
		# A press of Rotate that does not match yet: how many more.
		for left: int in [1, 2, 3]:
			out.append([_title_for(0), _turn_words(touch, left)])
		# The two last steps (yourhouse): the roof, the part of their own,
		# and each one's glow.
		out.append([atr(ROOF_TITLE), _say("roof_colour", touch, SLOPE, RED)])
		out.append([atr(OWN_TITLE), _say("own", touch, "", 0)])
		for k: int in OWN.size():
			out.append([atr(OWN_TITLE), _say("own_put", touch, str(OWN[k][1]), 0)])
	for k: int in OWN.size():
		out.append([atr(OWN_TITLE), atr(OWN_SAID[k])])
		out.append([atr(OWN_TITLE), atr(OWN_TIPS[k])])
	out.append([_end_title(), _end_words()])
	# Put it in the village's lines (village): going, and in, a founder or not.
	out.append([_end_title(), atr("Putting your house in the village…")])
	# Each sentence on its own, as _in_words says each in the language before
	# joining them: joined here in English, "no. 128" read as a sentence's end
	# and no language could say the line, which languages_probe failed
	# (langsweep).
	for said: String in [atr("Your house is no. %d in the village, beside everyone else's first house.") % 128,
			atr("You are founding builder no. %d.") % 100, atr("Whose name goes on its plot?"),
			atr("Your house is no. %d in the village, by %s.") % [128, "Alexandra Wolkenstein"]]:
		out.append([atr("Your house is in the village"), said])
	# Skip's question, and the line after it.
	out.append([_title_for(0), atr(ASKED)])
	out.append(["", atr(ENDED)])
	# The car's (nextbuild), its lines said as the car says them.
	var was: int = build
	build = BUILD_CAR
	for touch: bool in [true, false]:
		for one: String in CAR_TEACH + ["save"]:
			out.append([_title_for(0), _say(one, touch, "3034", RED)])
		for part: String in SEARCHED:
			out.append([_title_for(7), _say("search", touch, part, 0)])
		out.append([atr(PLAY_TITLE), _say("play", touch, "", 0)])
	out.append([_end_title(), _end_words()])
	for word: String in SEARCHED.values():
		out.append([_title_for(7), atr(word)])
	build = was
	out.append([_end_title(), atr("Next build: a small car")])
	return out


## Its buttons, for a check to press them as a person does, by the names the
## counter keeps (api/_loop.js counts first_build_share as a share).
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	for pair: Array in [["first_build_skip", _skip], ["first_build_keep", _keep], ["first_build_friend", _friend],
			["first_build_share", _share], ["first_build_village", _village], ["first_build_see_village", _see_village],
			["first_build_back", _back], ["first_build_end", _end_guide],
			["first_build_go_on", _go_on], ["first_build_save", _save], ["first_build_week", _week],
			["first_build_next", _next], ["first_build_play", _play],
			["first_build_name", _name_field], ["first_build_name_save", _name_save],
			["first_build_name_skip", _name_skip]]:
		var control: Control = pair[1]
		# Skip stood down where it cannot keep from the glow is not there.
		if control.is_visible_in_tree() and (control != _skip or _callout.held_up):
			out[str(pair[0])] = control
	# The roof's swatches (first_build_roof_N, its colour's code) and the own
	# part's chips (first_build_own_door...).
	for code: int in ROOFS:
		var swatch: Control = _roofs.get_node_or_null(NodePath("first_build_roof_%d" % code)) as Control
		if swatch != null and swatch.is_visible_in_tree():
			out["first_build_roof_%d" % code] = swatch
	for pair: Array in [["first_build_own_door", 0], ["first_build_own_window", 1], ["first_build_own_chimney", 2],
			["first_build_own_flowers", 3]]:
		var chip: Button = _own_chips[int(pair[1])]
		if chip.is_visible_in_tree():
			out[str(pair[0])] = chip
	return out


## Whether the baseplate holds nothing of the person's.
func _room_here() -> bool:
	if bool(shell.app.call("car_untouched")):
		return true
	return _model().is_empty() and shell.store.title == ModelStore.UNTITLED


func _room_made() -> void:
	# The build begun afresh is the one asked for; Bring it back keeps its own.
	if _begun_by > 0:
		build = _build_wanted
	# Named in the person's language, and so on their link (uxaudit11 #7: a
	# German guide built "My first house").
	shell.app.call("_make_room", atr(CAR_NAME if build == BUILD_CAR else MODEL_NAME))
	# The card a step's again before the new build is framed round it: the
	# last build's end (its title and its answers) stayed in it while it was
	# put away, and on an upright phone the room the card takes across the
	# top was measured with them. A taller end card (backpolish's one column)
	# left the car framed below the screen, the view grey.
	_answers("")
	_callout.title.visible = false
	_callout.head.visible = true
	_at = 0
	# Undo is the house's lesson; the car has none.
	_undo = 3 if build == BUILD_CAR else 0
	# The card's Save and Share it say what they keep and share: the car said
	# "your house" in their tips (nextbuild's walk at 1280). Their tips are
	# kept as meta while the answers settle (_hush_tips).
	var car: bool = build == BUILD_CAR
	for pair: Array in [[_save, "Keeps your car on this device, under its name" if car
			else "Keeps your house on this device, under its name"],
			[_share, "A link to your car that anyone can open, with no account" if car
			else "A link to your house that anyone can open, with no account"]]:
		(pair[0] as Button).tooltip_text = str(pair[1])
		(pair[0] as Button).set_meta(&"tip", str(pair[1]))
	_saved = false
	played = false
	_stop_drive()
	drive_said = {}
	# A new house: nothing of an earlier one's village (its answer, if still
	# on its way, is told in the bell: _put_in_village's run).
	village_state = ""
	village_said = {}
	_village_words = ""
	name_asked = false
	plot_name = ""
	_targets.clear()
	_standing.clear()
	_offers.clear()
	_own_standing = -1
	# Bring it back keeps the roof chosen: the slopes on the plate are its.
	if _begun_by > 0:
		roof = -1
	_astray = false
	began_ms = Time.get_ticks_msec()
	ended_ms = -1
	refusals = 0
	_refused_ms = -1
	# Begun afresh (not Bring it back): told, and its steps counted anew.
	if _begun_by > 0:
		_tell(BEGUN, _begun_by, 0)
		_begun_by = 0
		_steps_told = 0
		_turn_taught = -1
		_colour_taught = -1
		_turn_handed = -1
		_colour_handed = -1
	_resting = AABB()
	_hand_seen = ""
	_finger_waits = false
	_callout.side = ""
	# The tab shown now is the house's: its builder holds the glow, so the
	# glow goes and comes with the tab (a tab hidden hides its builder), and
	# the guide follows the window's tabs from here ([method _on_tab]).
	_doc = _shown_doc()
	_away = false
	if _glows.get_parent() != shell.builder:
		_glows.reparent(shell.builder, false)
	var docs: DocumentManager = shell.app.get("_docs") as DocumentManager
	if docs != null and not docs.active_changed.is_connected(_on_tab):
		docs.active_changed.connect(_on_tab)
	shell.builder.magnet = _magnet
	shell.builder.may_put = _may_put
	# The status line's hint put away while the card says the step.
	Wake.all("guide")
	# Parts in sight, where the window shows its left panel or its dock.
	_show_parts()
	set_process(true)
	_read()
	_follow()


# -- the house on the plate ---------------------------------------------------------

## Each step's place, worked out once the plate is there: the house in the
## middle of it, on its studs.
func _plan() -> bool:
	if build == BUILD_CAR:
		return _plan_car()
	var plate: AABB = _plate()
	if plate.size == Vector3.ZERO:
		return false
	var library: PartLibrary = shell.builder.library
	var top: float = plate.end.y - STUD_TALL
	# The house's corner on the plate's stud grid, the house in its middle.
	var across: float = plate.position.x + roundf((plate.size.x * 0.5 - 2.0 * STUD) / STUD) * STUD
	var back: float = plate.position.z + roundf((plate.size.z * 0.5 - 2.0 * STUD) / STUD) * STUD
	# The roof: slopes back to back, the ridge along the house's middle as
	# the slope comes into the hand, so the first row needs no turn and the
	# second is turned round. Which way a slope goes down is read off its
	# studs, along x or z: a square slope's box does not say.
	var high: float = 1.0
	var deep_on_x: bool = false
	for step: Array in HOUSE:
		var part: Lbm.PartMesh = library.mesh_for(str(step[0]))
		if part == null:
			return false
		if str(step[0]) == SLOPE:
			var on_x: float = _high_side(part, true)
			var on_z: float = _high_side(part, false)
			deep_on_x = absf(on_x) > absf(on_z)
			high = on_x if deep_on_x else on_z
	_targets.clear()
	for n: int in HOUSE.size():
		var step: Array = HOUSE[n]
		var id: String = step[0]
		var part: Lbm.PartMesh = library.mesh_for(id)
		var turns: int = int(step[2])
		var cell: Vector3i = step[3]
		var counting: Array = [posmod(turns, 4)]
		if id == SLOPE:
			# Its high side at the ridge, the house's middle: those as they
			# come on the side their high side looks away from, those turned
			# round on the other; along the ridge by the step's x.
			var low_half: int = 0 if (high > 0.0) == (turns == 0) else 2
			if deep_on_x:
				cell = Vector3i(low_half, cell.y, cell.x)
			else:
				cell = Vector3i(cell.x, cell.y, low_half)
		else:
			counting.append(posmod(turns + 2, 4))
		var basis: Basis = BrickLattice.basis_for("up", turns)
		var turned: AABB = Transform3D(basis, Vector3.ZERO) * part.bounds
		var corner := Vector3(across + cell.x * STUD, top + cell.y * COURSE, back + cell.z * STUD)
		var at := Transform3D(basis, corner - turned.position)
		# The roof chosen already (Bring it back): its slopes in that colour.
		var colour: int = roof if id == SLOPE and roof >= 0 else int(step[1])
		_targets.append([id, colour, at, at * part.bounds, counting])
	_plan_own(Vector3(across, top, back), deep_on_x)
	return true


## The car's steps' places ([constant CAR]), the car in the middle of the
## plate on its stud grid, its length across the view's depth. Placed by the
## parts' boxes in the catalogue, as the own parts are, so a part still
## coming over the wire has its glow at once; false until the plate is there.
func _plan_car() -> bool:
	var plate: AABB = _plate()
	if plate.size == Vector3.ZERO:
		return false
	var library: PartLibrary = shell.builder.library
	var top: float = plate.end.y - STUD_TALL
	# The car's middle on a stud line: a 2 x 8 plate's ends on the grid.
	var middle := Vector3(plate.position.x + roundf(plate.size.x * 0.5 / STUD) * STUD, top,
		plate.position.z + roundf(plate.size.z * 0.5 / STUD) * STUD)
	_targets.clear()
	_offers.clear()
	for step: Array in CAR:
		var id: String = str(step[0])
		var info: PartLibrary.PartInfo = library.parts.get(id)
		if info == null:
			return false
		library.request_mesh(id)
		var counting: Array = step[2]
		var basis: Basis = BrickLattice.basis_for("up", int(counting[0]))
		var turned: AABB = Transform3D(basis, Vector3.ZERO) * info.bounds
		var at := Transform3D(basis, middle + (step[3] as Vector3) - turned.position)
		_targets.append([id, int(step[1]), at, at * info.bounds, counting.duplicate()])
	return true


## The parts of the person's own, each where it goes by the house whose
## corner nearest the origin is [param corner] (its four studs by four, as
## [constant HOUSE] builds it), the roof's ridge across x where [param
## ridge_on_z] is false: from the side the view looks at, the door and the
## flowers before the front wall (the side most toward the eye), the door at
## the end by the side wall, the window against the side wall in its middle,
## and the chimney across the ridge at its far end. Placed by the parts'
## boxes in the catalogue, so a part still coming over the wire has its glow
## the moment it lands.
func _plan_own(corner: Vector3, ridge_on_z: bool) -> void:
	_offers.clear()
	var library: PartLibrary = shell.builder.library
	var eye: Vector3 = shell.camera.global_position if shell.camera != null and shell.camera.is_inside_tree() \
		else corner + Vector3(-300.0, 300.0, 400.0)
	var middle: Vector3 = corner + Vector3(2.0 * STUD, 0.0, 2.0 * STUD)
	var look: Vector3 = eye - middle
	# The front: the house's side most toward the eye; the side wall: the one
	# beside it toward the eye. Each as [on x, its sign].
	var front_x: bool = absf(look.x) > absf(look.z)
	var front: float = signf(look.x if front_x else look.z)
	var side: float = signf(look.z if front_x else look.x)
	front = front if front != 0.0 else 1.0
	side = side if side != 0.0 else 1.0
	for k: int in OWN.size():
		var id: String = str(OWN[k][1])
		var info: PartLibrary.PartInfo = library.parts.get(id)
		if info == null:
			continue
		library.request_mesh(id)
		# Its studs: along the wall it stands by, and out from it; where it
		# starts along that wall, and how far out.
		var along: int = 2
		var out: int = 1
		var start: int = 0
		var by_front: bool = true
		var up: int = 0
		var counting: Array = []
		match str(OWN[k][0]):
			"door":
				start = 0 if side < 0.0 else 2
			"flowers":
				out = 2
				start = 2 if side < 0.0 else 0
			"window":
				by_front = false
				start = 1
		var wall_x: bool = front_x if by_front else not front_x
		var facing: float = front if by_front else side
		# Studs on the plate: [x from, x to) and [z from, z to) round the house.
		var outside: Vector2i = Vector2i(4, 4 + out) if facing > 0.0 else Vector2i(-out, 0)
		var lying: Vector2i = Vector2i(start, start + along)
		var cells_x: Vector2i = outside if wall_x else lying
		var cells_z: Vector2i = lying if wall_x else outside
		# The parts' long side along x as they come: turned a quarter to lie
		# along a wall on x's sides.
		var turns: int = 1 if wall_x else 0
		if str(OWN[k][0]) == "chimney":
			# Across the ridge's two rows of studs, at its end away from the eye.
			up = 3
			var far: int = 3 if (look.z < 0.0 if ridge_on_z else look.x < 0.0) else 0
			cells_x = Vector2i(1, 3) if ridge_on_z else Vector2i(far, far + 1)
			cells_z = Vector2i(far, far + 1) if ridge_on_z else Vector2i(1, 3)
			turns = 0 if ridge_on_z else 1
		counting = [0, 1, 2, 3] if str(OWN[k][0]) == "flowers" else [turns, posmod(turns + 2, 4)]
		var basis: Basis = BrickLattice.basis_for("up", turns)
		var turned: AABB = Transform3D(basis, Vector3.ZERO) * info.bounds
		var low := Vector3(corner.x + cells_x.x * STUD, corner.y + up * COURSE, corner.z + cells_z.x * STUD)
		if str(OWN[k][0]) == "flowers":
			# Its hollow foot over one stud, as the real flower goes on: by its
			# box on two studs by two its foot stood between four, sunk in their
			# sides and held by none, and Tested said so (housepolish). Half a
			# stud out from the wall, and along it toward the house's middle.
			var out_way: float = facing * STUD * 0.5
			var along_way: float = (STUD if start == 0 else -STUD) * 0.5
			low += Vector3(out_way, 0.0, along_way) if wall_x else Vector3(along_way, 0.0, out_way)
		var at := Transform3D(basis, low - turned.position)
		_offers.append([id, int(OWN[k][2]), at, at * info.bounds, counting, str(OWN[k][0])])


## Which way a slope's high side is along its depth (x where [param on_x],
## else z), as its top studs against its middle: a slope's studs are along
## its high side.
static func _high_side(part: Lbm.PartMesh, on_x: bool) -> float:
	var top: float = -INF
	for connector: Lbm.Connector in part.connectors:
		if connector.axis.y > 0.9:
			top = maxf(top, connector.position.y)
	var sum: float = 0.0
	var counted: int = 0
	for connector: Lbm.Connector in part.connectors:
		if connector.axis.y > 0.9 and absf(connector.position.y - top) < 0.5:
			sum += connector.position.x if on_x else connector.position.z
			counted += 1
	var middle: Vector3 = part.bounds.get_center()
	return sum / maxf(1.0, counted) - (middle.x if on_x else middle.z)


## The baseplate's box in the world: the model's scenery.
func _plate() -> AABB:
	var library: PartLibrary = shell.builder.library
	for brick: BrickWorld.Brick in shell.world.bricks():
		if shell.store.scenery.has(brick.id):
			var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
			if part != null:
				return brick.transform * part.bounds
	return AABB()


## The model's parts as they are: id -> [part, colour, place], the
## baseplate it stands on left out.
func _model() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in shell.world.bricks():
		if not shell.store.scenery.has(brick.id):
			out[brick.id] = [brick.part_id, brick.color_code, brick.transform]
	return out


## The quarter turn about up of [param basis], 0 to 3, as
## BrickLattice.basis_for makes it; -1 for one tipped.
static func _quarters(basis: Basis) -> int:
	if basis.y.dot(Vector3.UP) < 0.9:
		return -1
	for n: int in 4:
		if BrickLattice.basis_for("up", n).x.dot(basis.x) > 0.9:
			return n
	return -1


## The view on the house as its plan is first made, the card's room kept
## clear of it: beside the card (a desk) its footprint about [constant FILL]
## of the free width; over it (an upright phone) [constant AROUND] studs round
## the footprint: on a phone the whole 48-stud plate left the house a speck at
## its middle (the lead, 12-07, 390_dark_07_turn_2).
func _frame_house() -> void:
	if _targets.is_empty() or shell.camera == null:
		return
	var box: AABB = _targets[0][3]
	for t: Array in _targets:
		box = box.merge(t[3])
	# The parts of their own round it in the view too: the chimney over the
	# ridge, the door and the flowers before the front (yourhouse).
	var whole: AABB = box
	for t: Array in _offers:
		whole = whole.merge(t[3])
	# Framed in the room the card leaves (CadCamera.over: the part of the view
	# a framing keeps clear), so the card stands beside the house and never
	# on it at 1280 or 390 (guidefix: it covered the roof at 1280).
	var camera: CadCamera = shell.camera
	var was: Callable = camera.over
	var kept: Rect2 = _card_room()
	if kept.has_area():
		camera.over = func() -> Array:
			return (was.call() as Array if was.is_valid() else []) + [kept]
	var room: Rect2 = shell.app.call("_model_rect")
	if kept.has_area() and kept.position.x > room.position.x + 1.0:
		# Beside the card (a desk's room): the house's footprint about FILL of
		# the free width, by a square round its middle as wide as the footprint
		# over FILL, less the framing's own margin, from the plate to the roof.
		# Three studs round it left a small house in a field of baseplate at
		# 1280 (the lead, 12-26). One frame for the whole guide: every step's
		# framing is this one.
		var foot: float = maxf(box.size.x, box.size.z)
		var side: float = foot / ((CAR_FILL if build == BUILD_CAR else FILL) * CadCamera.CORNER_FIT)
		var middle: Vector3 = box.get_center()
		camera.frame_corners(AABB(Vector3(middle.x - side * 0.5, whole.position.y, middle.z - side * 0.5),
			Vector3(side, whole.size.y, side)), CadCamera.CORNER_FIT)
	else:
		camera.frame(whole.grow(AROUND * STUD))
	camera.over = was


## The part of the model's room the card is to stand in as the house is
## framed: a strip down its right where the room is wide enough for the house
## beside the card, else across its top (an upright phone). Empty before the
## window has a room.
func _card_room() -> Rect2:
	var room: Rect2 = shell.app.call("_model_rect")
	if not room.has_area():
		return Rect2()
	var points: float = maxf(BwTheme.surface_scale_now(), 0.01)
	var gap: float = (Callout.GAP + Callout.TAIL + Callout.EDGE) * points
	var wide: float = minf(Callout.WIDE * points, room.size.x - 2.0 * Callout.EDGE * points)
	if room.size.x - wide - gap >= room.size.y * 0.6:
		return Rect2(room.end.x - wide - gap, room.position.y, wide + gap, room.size.y)
	# As tall as the card is now, fitted at the width it stands at
	# (Callout.fit), or as a step's card with a few lines is. Read as its own
	# minimum before its first fit, its words were measured at no width, a
	# word a line: 882 of the room's 958 units at 390 in Simple, and the house
	# was framed into the 75 left at the room's foot, below the screen, the
	# view grey and its glow out of reach. It came and went with whether the
	# card had been placed a frame before the house was framed (simplefix).
	_callout.dress()
	var tall: float = maxf(CARD_TALL, _callout.fit(wide / points).y) * points
	return Rect2(room.position, Vector2(room.size.x, tall + gap))


## Which parts of the house stand where their ghosts are, and whether a part
## is on the plate where none is.
func _read() -> void:
	if _targets.is_empty():
		if not _plan():
			return
		_frame_house()
	var model: Dictionary = _model()
	var used: Dictionary = {}
	_standing.resize(_targets.size())
	for n: int in _targets.size():
		_standing[n] = false
		var t: Array = _targets[n]
		for id: int in model:
			if used.has(id):
				continue
			var part: Array = model[id]
			# A slope in any of the roof's colours once one is chosen: one Undo
			# takes the paint back, and the roof is still built.
			var coloured: bool = int(part[1]) == int(t[1]) \
				or (str(t[0]) == SLOPE and roof >= 0 and ROOFS.has(int(part[1])))
			if str(part[0]) != str(t[0]) or not coloured:
				continue
			var at: Transform3D = part[2]
			if at.origin.distance_to((t[2] as Transform3D).origin) > 1.0:
				continue
			if not (t[4] as Array).has(_quarters(at.basis)):
				continue
			_standing[n] = true
			used[id] = true
			break
	# The part of the person's own standing where its glow is, in any colour:
	# it is theirs.
	_own_standing = -1
	for id: int in model:
		if used.has(id) or _own_standing >= 0:
			continue
		for k: int in _offers.size():
			if _stands_as(_offers[k], str(model[id][0]), int(_offers[k][1]), model[id][2]):
				_own_standing = k
				used[id] = true
				break
	# Astray: a part standing where no ghost is. One still coming down onto
	# its studs (Simple seats a part from SEATING LDU over 160 ms) is not.
	_astray = false
	for id: int in model:
		if used.has(id):
			continue
		var at: Vector3 = (model[id][2] as Transform3D).origin
		var seating: bool = (_targets + _offers).any(func(t: Array) -> bool:
			var goes: Vector3 = (t[2] as Transform3D).origin
			return Vector2(at.x - goes.x, at.z - goes.z).length() <= 1.0 and at.y - goes.y > -1.0 \
				and at.y - goes.y <= SEATING)
		if not seating:
			_astray = true
			break


# -- each frame -----------------------------------------------------------------------

func _process(_delta: float) -> void:
	_seen()
	if not is_running():
		# After Skip, the card with Bring it back for its while, on its tab.
		if _back_seen >= 0 and _back_seen < BACK_MS and _shown_doc() == _doc:
			_place_card(false)
			return
		# Its time out on its own tab: the line says the way back after.
		_end_back(_back_seen >= 0 and _shown_doc() == _doc,
			"time" if _back_seen >= BACK_MS else "tab")
		set_process(false)
		return
	_hand_came()
	_drive_on(_delta)
	if sharing:
		_follow_share()
	if _at < SAVE_AT:
		var breath: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / BREATH_MS * TAU)
		_glow.set_shader_parameter("glow", lerpf(GLOW_LOW, GLOW_HIGH, breath))
	elif _at > SAVE_AT and _end_waits():
		# Its answer's time from the answer: ended_ms says when the card last
		# changed. It goes only by a choice (yourhouse: at 45 s by itself, the
		# finish went before most people had read it).
		ended_ms = Time.get_ticks_msec()
	_tick += 1
	if _tick % 4 == 0:
		_step()
	_follow()


## Whether the end card waits on the person or the village, its while held:
## the house on its way in (the sign-in, a code from their mail, the age
## question; uxaudit13 #1: the card went at 45 s, before the house was in),
## or the name on the plot asked.
func _end_waits() -> bool:
	return village_state in ["working", "door"] or name_asked or sharing


## Where the house is now, from the model: the first part not standing where
## it goes, Undo's lesson once the fourth is down, Save when all are, the end
## once saved.
func _step() -> void:
	if _at > SAVE_AT:
		return
	if _at == SAVE_AT:
		if _saved and not shell.store.has_unsaved_work():
			_end()
		return
	# The car's Play, as Save is, reads no part: its nine are in. Played out,
	# Save is next.
	if _play_step():
		if played:
			_at = SAVE_AT
			_refused_ms = -1
			_all_standing()
		return
	_read()
	if _standing.is_empty():
		return
	# The part just put down taken back (Undo's lesson): its place is a glow
	# again, and the hand is drawn there as ever.
	if _resting.has_volume() and not range(_targets.size()).any(func(n: int) -> bool:
			return _standing[n] and _targets[n][3] == _resting) \
			and not (_own_standing >= 0 and _offers[_own_standing][3] == _resting):
		_resting = AABB()
	var first: int = _standing.find(false)
	if first < 0 and build == BUILD_CAR:
		# The car's nine in: Play.
		first = PLAY_AT
	elif first < 0:
		# The eight in: the roof's colour chosen, then the part of their own,
		# then Save.
		first = ROOF_AT if roof < 0 else (OWN_AT if _own_standing < 0 else SAVE_AT)
	# The parts in: a part's step its index, the eight at the roof and the own
	# step, nine at Save; the car's nine at Play.
	_tell_steps(mini(first, _targets.size()) + (1 if first == SAVE_AT and build == BUILD_HOUSE else 0))
	match _undo:
		0:
			if first > UNDO_AFTER:
				_undo = 1
		1:
			if not _standing[UNDO_AFTER]:
				_undo = 2
		2:
			if _standing[UNDO_AFTER]:
				_undo = 3
	if _undo == 1:
		first = UNDO_AFTER + 1
	if first != _at:
		_at = first
		# A refusal is the step's it was made at: the next step says its own.
		_refused_ms = -1
		# The roof's step asks for a swatch, the own step for a chip: the
		# last slope out of the hand. The car's Play: every part where it goes.
		if _roof_step():
			_empty_hand()
		elif _at == SAVE_AT or _play_step():
			_all_standing()


## Every part where it goes: the hand emptied, and Save the step.
func _all_standing() -> void:
	_ghost.visible = false
	_show_offers(false)
	_let_go()
	_empty_hand()
	_saved = false


## Nothing in hand: Simple's tray choice let go of, Full's Select.
func _empty_hand() -> void:
	var simple: Node = _simple()
	if simple != null:
		simple.call("choose", "", -1)
	elif shell.verbs != null:
		shell.verbs.set_mode("select")


func _end() -> void:
	_at = SAVE_AT + 1
	ended_ms = Time.get_ticks_msec()
	ShellPrefs.put(_pref(), "done")
	MadeHere.tell_page()
	# n: the build done, 1 the house, 2 the car (nextbuild).
	_tell(DONE, build, _since())
	# The moment marked: the view turns once round the house (none under
	# Reduce motion, the OS's or Settings'), the card standing still beside
	# it ([method _place_card]).
	if shell.camera != null and not BwTheme.reduce_motion() and not _targets.is_empty():
		var house: AABB = _targets[0][3]
		for t: Array in _targets:
			house = house.merge(t[3])
		shell.camera.turn_round(TURN_S, house.get_center())


## Each part of the house in for the first time this run, told as a step:
## [param parts_in], the parts in a row from the first; one Undo takes back
## is not told again when it is put back.
func _tell_steps(parts_in: int) -> void:
	while _steps_told < parts_in:
		_steps_told += 1
		_tell(STEP, _steps_told, _since())


## One act told the counter (web/tally.js GUIDE_ACTS: a row of its own with
## its n and ms, as often as it is told), kept in [member told] for a check.
func _tell(act: String, n: int, ms: int) -> void:
	told.append([act, n, ms])
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(window.brickworksActs = window.brickworksActs || []).push(%s)"
			% JSON.stringify({"name": act, "n": n, "ms": ms}), true)


## ms since it began, 0 before.
func _since() -> int:
	return maxi(Time.get_ticks_msec() - began_ms, 0) if began_ms >= 0 else 0


## The step the card says, from 1: the part it is at, [constant HOUSE]'s size
## and one more at Save.
func _step_said() -> int:
	# Undo's lesson is about the part it takes back, the fourth: its card said
	# "Part 5 of 8" while the fourth went (guidefix).
	if _undo == 1:
		return UNDO_AFTER + 1
	return mini(_at, SAVE_AT) + 1


## The part in hand now: Simple's tray choice, or Full's.
func _held() -> String:
	var simple: Node = _simple()
	if simple != null:
		return str(simple.call("chosen_brick"))
	if shell.builder.is_carrying():
		return ""
	var verbs: EditVerbs = shell.verbs
	if verbs == null or not verbs.shows_ghost():
		return ""
	return shell.builder.held_part


## The colour the hand puts parts down in: Simple's chosen, or Full's.
func _held_colour() -> int:
	var simple: Node = _simple()
	if simple != null:
		return int(simple.call("chosen_colour"))
	return shell.builder.held_color


func _simple() -> Node:
	if StringName(shell.app.call("controls_layer")) != &"simple":
		return null
	return shell.app.get("_simple")


func _phone() -> Node:
	return shell.app.get("_phone")


## The hand drawn onto the step's ghost while the pointer is over it, in the
## hand's own turn: [member Builder.magnet]. Null leaves the aim as it is.
func _magnet(origin: Vector3, direction: Vector3, part: String, basis: Basis) -> Variant:
	# The pointer still on the part just put down: no hand there (false),
	# unless the step's glow, the part in hand's own, is nearer it than that
	# part (the hand is drawn onto it below). Off it, for good, once the step
	# has moved on from it: by finger the aim after a tap was read once at a
	# pointer elsewhere (the page's, not the tap's), and that let go of it
	# before the step moved, so the next aim at the tap drew the slope red on
	# the slope just put down (guide_walk at 390 by touch).
	# By finger, a part just come into the hand: no hand till a finger is on
	# the model ([method _hand_came]). The glow and the card say where it
	# goes; the finger's tap on the glow draws it there and puts it down.
	if _finger_waits:
		return false
	var t: Array = _goal()
	var just: bool = _resting.has_volume() and not t.is_empty() and t[3] == _resting
	if _resting.has_volume():
		var on_it: Variant = _resting.intersects_ray(origin, direction)
		if on_it != null:
			var glow: Variant = (t[3] as AABB).intersects_ray(origin, direction) \
				if not t.is_empty() and _undo != 1 and not just and part == str(t[0]) else null
			if glow == null or origin.distance_to(glow) >= origin.distance_to(on_it) - 0.5:
				return false
		if not just:
			_resting = AABB()
	# The step not moved on from it yet: no hand at all, never one drawn onto
	# the place just taken, nor at the page's pointer elsewhere (by finger a
	# slope stood on the plate behind the house).
	if just:
		return false
	if t.is_empty() or _undo == 1:
		return null
	if part != str(t[0]):
		return null
	if (t[3] as AABB).grow(PULL).intersects_ray(origin, direction) == null:
		return null
	return Transform3D(basis, (t[2] as Transform3D).origin)


## By finger, a part come into the hand since the last frame (the parts
## sheet, a chip on the card): drawn nowhere till a finger presses on the
## model ([method _input]). Read each frame, before any next press: a tap
## puts its part down as the finger lifts (Main), aimed there then.
func _hand_came() -> void:
	var held: String = _held()
	if held == _hand_seen:
		return
	_hand_seen = held
	# Simple draws no hand while no finger is down already (SimpleLayer), and
	# its tray's drag comes onto the model from a panel.
	_finger_waits = not held.is_empty() and _phone() != null and _simple() == null
	if _finger_waits:
		shell.builder.hide_preview()


## Whether [param event] is a finger, or the press a touch is read as, coming
## down on the model rather than on a panel or a sheet.
func _pressed_on_model(event: InputEvent) -> bool:
	var at: Vector2
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		at = (event as InputEventScreenTouch).position
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		at = (event as InputEventMouseButton).position
	else:
		return false
	return not bool(shell.app.call("_over_panel_at", at))


## Whether [param part] in [param colour] may go down at [param at]
## ([member Builder.may_put]): only where it stands as one of the house's
## parts not yet in place, its kind, colour and turn, while a part's step
## runs. Anywhere else it is refused gently: nothing goes down, the hand keeps
## it, and the card shakes once and says the way back ([constant REFUSED_MS]).
## Once every part stands, and at the end, any place is the person's own.
func _may_put(part: String, colour: int, at: Transform3D) -> bool:
	if _at < 0 or _at >= SAVE_AT or _targets.is_empty() or _play_step():
		return true
	if _undo != 1 and _at < _targets.size():
		for n: int in _targets.size():
			if n < _standing.size() and _standing[n]:
				continue
			if _stands_as(_targets[n], part, colour, at):
				# Going down: no hand drawn over it till the pointer is off it.
				_resting = _targets[n][3]
				return true
	# The part of their own on its glow, in any colour: theirs.
	if _own_step():
		for offer: Array in _offers:
			if _stands_as(offer, part, int(offer[1]), at):
				_resting = offer[3]
				return true
	refusals += 1
	_refused_ms = Time.get_ticks_msec()
	_callout.shake()
	_follow()
	return false


## Whether [param part] in [param colour] at [param at] stands as [param t]
## does: its kind and colour, on its place (or still coming down onto it, as
## Simple seats a part from [constant SEATING] over), in a turn that counts.
static func _stands_as(t: Array, part: String, colour: int, at: Transform3D) -> bool:
	if part != str(t[0]) or colour != int(t[1]):
		return false
	var goes: Vector3 = (t[2] as Transform3D).origin
	var off: Vector3 = at.origin - goes
	if Vector2(off.x, off.z).length() > 1.0 or off.y <= -1.0 or off.y > SEATING:
		return false
	return (t[4] as Array).has(_quarters(at.basis))


## Whether the hand of [param hand] stands on the step's glow, its part, colour
## and turn: Simple offers a part only where it stands on what is under it
## (SimpleLayer._offered), and the car's plate is held in the air for its
## wheels, its holders under it (nextbuild). The glow is where it goes.
func holds_hand(hand: Builder) -> bool:
	if not guiding() or hand == null or not hand.has_preview():
		return false
	var t: Array = _goal()
	return not t.is_empty() and _undo != 1 and _stands_as(t, hand.held_part, hand.held_color, hand.ghost_transform())


## Whether a press at [param at] on the screen is on the step's ghost with its
## part in hand: Simple puts it down at once there (SimpleLayer._release),
## where elsewhere a finger's first tap shows its ghost.
func catches(at: Vector2, part: String) -> bool:
	var t: Array = _goal()
	if t.is_empty() or _undo == 1 or part != str(t[0]):
		return false
	var camera: CadCamera = shell.camera
	return (t[3] as AABB).grow(PULL).intersects_ray(
		camera.ray_origin(at), camera.ray_normal(at)) != null


# -- what it says, and rings ----------------------------------------------------------

## The lesson the line is at, from the house and the hand.
func _lesson() -> String:
	if _at > SAVE_AT:
		return "end"
	if _at == SAVE_AT:
		return "save"
	if _undo == 1:
		return "undo"
	if _play_step():
		return "play"
	if _astray:
		return "astray"
	if _roof_step():
		return "roof_colour"
	# The own step: a chip to choose, then its part (in any colour) on its glow.
	var own: bool = _own_step()
	var t: Array = _goal() if own else (_targets[_at] if _at < _targets.size() else _parts()[mini(_at, _parts().size() - 1)])
	if own and t.is_empty():
		return "own"
	if _held() != str(t[0]):
		# The car's seat and windscreen are in no tray: found by name first.
		return "search" if _search_step(str(t[0])) and not _searched(str(t[0])) else "pick"
	if not own and _held_colour() != int(t[1]):
		return "colour"
	if (own or _at < _targets.size()) and _turned_wrong():
		return "turn"
	# A place just refused, with the hand ready: the way back, for a while.
	if _refused_ms >= 0 and Time.get_ticks_msec() - _refused_ms < REFUSED_MS:
		return "refused"
	if own:
		return "own_put"
	if _undo == 2 and _at == UNDO_AFTER and build == BUILD_HOUSE:
		return "back"
	return _teach()[mini(_at, _teach().size() - 1)]


## Whether [param part] is found by Search in the controls in use: the car's
## searched parts ([constant SEARCHED]) less those Simple's tray holds.
func _search_step(part: String) -> bool:
	return build == BUILD_CAR and SEARCHED.has(part) and not (_simple() != null and part in IN_SIMPLE_TRAY)


## The search a person types a part's name in, where they would: Simple's
## More sheet's while it is open, else the parts browser's (a desk's left
## panel, a phone's Parts sheet); null where none is in sight.
func _search_box() -> LineEdit:
	var named: Dictionary = shell.app.call("_page_controls")
	var box: Variant = named.get("simple_more_search") if _simple() != null else named.get("parts_search")
	if box is LineEdit and is_instance_valid(box) and (box as LineEdit).is_visible_in_tree():
		return box
	return null


## Whether [param part] is found by a search typed in [method _search_box]:
## words typed there and its tile listed (the browser's, or Simple's More's).
func _searched(part: String) -> bool:
	# Asked a few times a second, as the ring is (every control by name is a
	# walk of the window), the answer kept between.
	if _searched_for == part and _tick - _searched_tick < 6 and _searched_tick >= 0:
		return _searched_was
	_searched_for = part
	_searched_tick = _tick
	var box: LineEdit = _search_box()
	_searched_was = box != null and not box.text.strip_edges().is_empty() and _found_tile(part) != null
	return _searched_was


var _searched_for: String = ""
var _searched_tick: int = -1
var _searched_was: bool = false


## The tile of [param part] a search listed: Simple's More sheet's cell, else
## the parts browser's own (PartsDock.show_part, scrolled into sight).
func _found_tile(part: String) -> Control:
	if _simple() != null:
		var cell: Variant = (shell.app.call("_page_controls") as Dictionary).get("simple_more_part_" + part)
		return cell if cell is Control and is_instance_valid(cell) and (cell as Control).is_visible_in_tree() else null
	var finder: Node = shell.app.call("parts_finder")
	if finder != null and finder.has_method("show_part"):
		var shown: Variant = finder.call("show_part", part)
		if shown is Control and (shown as Control).is_visible_in_tree():
			return shown
	return null


func _follow() -> void:
	if _at < 0:
		return
	_ready_hand()
	lesson = _lesson()
	if lesson == "colour" and _colour_taught < 0:
		_colour_taught = _at
	if lesson == "turn" and _turn_taught < 0:
		_turn_taught = _at
	# Share it's panel over the card: the card waits behind it, not drawn.
	if sharing:
		_callout.visible = false
		_ring.visible = false
		lit = null
		return
	_hand_on_glow()
	var ending: bool = lesson == "end"
	var touch: bool = _touch()
	var goal: Array = _goal()
	var plan: Array = _parts()[mini(_at, _parts().size() - 1)]
	var part: String = str(goal[0]) if not goal.is_empty() else str(plan[0])
	var colour: int = int(plan[1])
	var tag: String = (atr("Your house is in the village") if village_state == "in" else _end_title()) if ending \
		else atr("Save") if lesson == "save" else atr(ROOF_TITLE) if lesson == "roof_colour" \
		else atr(PLAY_TITLE) if lesson == "play" \
		else atr(OWN_TITLE) if _own_step() and lesson in ["own", "own_put"] else _title_for(_step_said() - 1)
	# Skip's question, the guide going on under it: gone once the step moves
	# on, Keep going is pressed or its while is out.
	var asked: bool = not ending and asking()
	if not asked:
		if _asking_at >= 0:
			_ask_ended = "time" if _asking_at == _at and _asked_seen >= ASK_MS else "step"
		_asking_at = -1
	# Put it in the village pressed: the card says how it goes, then where the
	# house is, or why not (village_state; failed, the end's answers again).
	var villaging: bool = ending and village_state in ["working", "in"]
	var words: String = (_village_words if ending and village_state not in ["", "door"] else _end_words()) if ending \
		else (atr(ASKED) if asked else _say(lesson, touch, part, colour))
	# The end's head a title in its own place (the steps' head and Skip put
	# by): "Your first house is built" read as the moment it is.
	var titled: bool = ending and _back_seen < 0
	if _tag.text != tag and not titled:
		_tag.text = tag
	if _callout.title.text != tag and titled:
		_callout.title.text = tag
	if _callout.title.visible != titled:
		_callout.title.visible = titled
	if _callout.head.visible == titled and _back_seen < 0:
		_callout.head.visible = not titled
	if _words.text != words:
		_words.text = words
	# Nine marks under the step's words, as many filled as parts stand.
	_callout.marks.show_count(standing(), PARTS, not ending and lesson not in ["save", "play"])
	_answers(("name" if name_asked and village_state == "in" else "village") if villaging
		else "end" if ending else "ask" if asked else "save" if lesson == "save"
		else "play" if lesson == "play"
		else "roof" if lesson == "roof_colour" else "own" if _own_step() else "")
	# Play takes no second press while it drives.
	var driving: bool = not _drive.is_empty()
	if _play.disabled != driving:
		_play.disabled = driving
	if _skip.visible == (ending or asked):
		_skip.visible = not (ending or asked)
	# The ghost of the step, in its colour, where it goes; at the own step
	# before a choice, each offer on its own glow.
	var showing: bool = not goal.is_empty() and _at < SAVE_AT and _undo != 1
	_ghost.visible = showing
	if showing:
		var mesh: Lbm.PartMesh = shell.builder.library.mesh_for(str(goal[0]))
		if mesh != null and not mesh.surfaces.is_empty() and _ghost.mesh != mesh.surfaces[0]:
			_ghost.mesh = mesh.surfaces[0]
		_ghost.visible = mesh != null
		_ghost.transform = goal[2]
		_glow.set_shader_parameter("tint", shell.builder.library.color(int(goal[1])).shown)
	var breathing: Variant = _glow.get_shader_parameter("glow")
	_show_offers(lesson == "own", float(breathing) if breathing != null else GLOW_LOW)
	_place_card(showing)
	# What to ring, looked for a few times a second (every control by name is
	# a walk of the window); where it stands, every frame.
	if _tick % 6 == 0 or lesson != _lit_for:
		_lit_for = lesson
		lit = _target(lesson, part, colour)
	var ringed: bool = is_instance_valid(lit) and lit.is_visible_in_tree()
	_ring.visible = ringed
	if ringed:
		var inverse: Transform2D = _ring.get_global_transform().affine_inverse()
		var breath: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / BREATH_MS * TAU)
		_ring.light((inverse * lit.get_global_rect()).grow(2.0), breath)
	else:
		lit = null


## The glow's box on the screen the card points at, in the HUD's units: the
## step's ghost while it glows, else the house so far (Undo's lesson, Save,
## the end). Empty before the plan is made.
var _glow_box: Rect2 = Rect2()


## The card by the glow, inside the model's room ([Callout]), under a phone's
## sheets in the HUD so one risen over the model covers it as it covers the
## model. Hidden where the glow is behind the camera.
func _place_card(glowing: bool) -> void:
	var camera: Camera3D = shell.camera
	if camera == null or _targets.is_empty() or not camera.is_inside_tree():
		_callout.visible = false
		return
	# The view's one turn round the house at the end: the card stands where
	# the turn began, beside the house as the turn leaves it (it ends where
	# it began), so it never moves under a press. Kept beside the turning
	# house, it slid as the house's box swung, and a press read at one frame
	# landed on Build it with a friend at the next, beside Share it
	# (housepolish).
	var turning: bool = camera is CadCamera and (camera as CadCamera).round_share() >= 0.0
	if turning and _turn_held:
		_callout.place(_glow_box, shell.app.call("_model_rect"), _house_box)
		return
	_turn_held = turning
	var goal: Array = _goal() if glowing else []
	var box: AABB = goal[3] if not goal.is_empty() else AABB()
	if goal.is_empty():
		var parts: Array = []
		# The roof's step points at the roof; the own step, before a choice,
		# at the offers' glows.
		for n: int in _targets.size():
			if n < _standing.size() and _standing[n] and (not _roof_step() or str(_targets[n][0]) == SLOPE):
				parts.append(_targets[n][3])
		if _own_step() and is_running():
			parts = _offers.map(func(t: Array) -> AABB: return t[3])
		if parts.is_empty():
			parts = _targets.map(func(t: Array) -> AABB: return t[3])
		box = parts[0]
		for one: AABB in parts:
			box = box.merge(one)
	var screen := Rect2()
	var any: bool = false
	for corner: int in 8:
		var point: Vector3 = box.get_endpoint(corner)
		if camera.is_position_behind(point):
			continue
		var at: Vector2 = camera.unproject_position(point)
		screen = Rect2(at, Vector2.ZERO) if not any else screen.expand(at)
		any = true
	if not any:
		_callout.visible = false
		return
	# The HUD draws at the window's units, as the model's room is measured.
	_glow_box = screen
	# Every glow the house will have, the offers' too: the card keeps off them.
	_house_box = _on_screen((_targets + _offers).map(func(t: Array) -> AABB: return t[3]))
	var phone: Node = _phone()
	if phone != null and phone.get_parent() == _callout.get_parent() \
			and _callout.get_index() > phone.get_index():
		_callout.get_parent().move_child(_callout, phone.get_index())
	_callout.place(_glow_box, shell.app.call("_model_rect"), _house_box)


## The house's box on the screen, every part's of it (the glows and the parts
## put down), in the HUD's units: what the card stands beside.
var _house_box: Rect2 = Rect2()
## Whether the boxes the card stands by are held for the view's turn round
## the house, from its first frame ([method _place_card]).
var _turn_held: bool = false


## [param boxes] on the screen as one box; empty where none is in front of
## the camera.
func _on_screen(boxes: Array) -> Rect2:
	var camera: Camera3D = shell.camera
	var screen := Rect2()
	var any: bool = false
	for box: AABB in boxes:
		for corner: int in 8:
			var point: Vector3 = box.get_endpoint(corner)
			if camera.is_position_behind(point):
				continue
			var at: Vector2 = camera.unproject_position(point)
			screen = Rect2(at, Vector2.ZERO) if not any else screen.expand(at)
			any = true
	return screen


## A finger's words where the controls are Simple's or a phone's, a mouse's
## in Full on a desktop.
func _touch() -> bool:
	return _phone() != null or (_simple() != null and DisplayServer.is_touchscreen_available())


func _title_for(at: int) -> String:
	return atr("Part %d of %d") % [mini(at, PARTS - 1) + 1, PARTS]


## The two last steps' heads (yourhouse).
const ROOF_TITLE := "Choose your roof"
const OWN_TITLE := "Add something of your own"


## One line for [param said], with a finger's words or a mouse's: [param part]
## and [param colour] the step's. Every control is named as it names itself:
## a command by the registry's word for its button (Commands: its short word,
## as a phone's row, Simple's bar and the tool bar say it), a part as its tile
## says it (PartsBin.said_name), so a button renamed is said renamed (the
## audit's D1: Turn becomes Rotate everywhere).
func _say(said: String, touch: bool, part: String, _colour: int) -> String:
	var phone_full: bool = _phone() != null and _simple() == null
	var white: bool = _colour == WHITE
	var parts: String = _named("panel_parts")
	var piece: String = _part_said(part)
	match said:
		"pick":
			if phone_full:
				return atr("Tap %s, then %s.") % [parts, piece]
			return (atr("Tap %s in %s.") if touch else atr("Click %s in %s.")) % [piece, parts]
		"colour":
			if phone_full:
				var colour: String = _named("panel_colour")
				return (atr("Make it white: tap %s, then white.") if white
					else atr("The roof is red: tap %s, then red.")) % colour
			if touch:
				return atr("Make it white: tap white under the parts.") if white \
					else atr("The roof is red: tap red under the parts.")
			return atr("Make it white: click white under the parts.") if white \
				else atr("The roof is red: click red under the parts.")
		"turn":
			return _turn_words(touch, _turns_said())
		"put":
			return atr("Tap the glowing brick to put yours there.") if touch \
				else atr("Click the glowing brick to put yours there.")
		"again":
			return atr("And one more beside it: tap the glowing brick.") if touch \
				else atr("And one more beside it: click the glowing brick.")
		"across", "same":
			return atr("The next one goes across: tap the glowing brick.") if touch \
				else atr("The next one goes across: click the glowing brick.")
		"roof", "round":
			return atr("Now the roof: tap the glowing slope.") if touch \
				else atr("Now the roof: click the glowing slope.")
		"undo":
			var undo: String = _named("undo")
			var undo_key: String = Keymap.written("undo")
			if touch:
				return atr("%s takes back what you did last: tap %s.") % [undo, undo]
			if undo_key.is_empty():
				return atr("%s takes back what you did last: click %s.") % [undo, undo]
			return atr("%s takes back what you did last: click %s, or press %s.") % [undo, undo, undo_key]
		"back":
			return atr("Gone, and just as easy to put back: tap the glowing brick.") if touch \
				else atr("Gone, and just as easy to put back: click the glowing brick.")
		"astray":
			return (atr("Not quite where the glow is: tap %s to take it back.") if touch
				else atr("Not quite where the glow is: click %s to take it back.")) % _named("undo")
		"refused":
			# A place off the glow, refused (_may_put): the way back.
			if part == SLOPE:
				return atr("Not there: tap the glowing slope.") if touch \
					else atr("Not there: put it on the glowing slope.")
			if part != "3001":
				return atr("Not there: tap its glow.") if touch else atr("Not there: put it on its glow.")
			return atr("Not there: tap the glowing brick.") if touch \
				else atr("Not there: put it on the glowing brick.")
		"roof_colour":
			# Its swatches on the card, a press painting the four slopes.
			return atr("Tap a colour: all four slopes of the roof take it.") if touch \
				else atr("Click a colour: all four slopes of the roof take it.")
		"own":
			# Its chips on the card, each part's glow by the house.
			return atr("A door, a window, a chimney or flowers: tap one, then its glow.") if touch \
				else atr("A door, a window, a chimney or flowers: click one, then its glow.")
		"own_put":
			match part:
				"33cc01":
					return atr("Tap the glowing door to put it there.") if touch \
						else atr("Click the glowing door to put it there.")
				"60592c01":
					return atr("Tap the glowing window to put it there.") if touch \
						else atr("Click the glowing window to put it there.")
				"3004":
					return atr("Tap the glowing chimney to put it there.") if touch \
						else atr("Click the glowing chimney to put it there.")
			return atr("Tap the glowing flowers to put them there.") if touch \
				else atr("Click the glowing flowers to put them there.")
		"save":
			# Its Save is on the card, the card's primary (uxaudit10 #1): the
			# words say what it does, and a desk's key beside it.
			var save_key: String = Keymap.written("save")
			if build == BUILD_CAR:
				if touch or phone_full or save_key.is_empty():
					return atr("It drives. Save keeps your car as yours.")
				return atr("It drives. Save keeps your car as yours (or press %s).") % save_key
			if touch or phone_full or save_key.is_empty():
				return atr("Every part is in. Save keeps your house as yours.")
			return atr("Every part is in. Save keeps your house as yours (or press %s).") % save_key
		# The car's (nextbuild): a part found by name, a plate held in the
		# air for its wheels, a part put under another, Play.
		"search":
			var word: String = atr(str(SEARCHED.get(part, "seat")))
			if _simple() != null:
				return atr("Find it by its name: tap More at a row's end, then type %s.") % word
			if phone_full:
				return atr("Find it by its name: tap %s, then type %s in its search.") % [parts, word]
			return atr("Find it by its name: type %s in the search over %s.") % [word, parts]
		"air":
			return atr("Tap the glow: the plate waits there for its wheels.") if touch \
				else atr("Click the glow: the plate waits there for its wheels.")
		"under":
			return atr("This one goes under the plate: tap the glow under it.") if touch \
				else atr("This one goes under the plate: click the glow under it.")
		"under_other":
			return atr("And one under its other end: tap the glow.") if touch \
				else atr("And one under its other end: click the glow.")
		"wheel":
			return atr("A wheel on each pin: tap the glowing wheel.") if touch \
				else atr("A wheel on each pin: click the glowing wheel.")
		"seat":
			return atr("The seat goes behind: tap its glow.") if touch \
				else atr("The seat goes behind: click its glow.")
		"windscreen":
			return atr("And the windscreen before it: tap its glow.") if touch \
				else atr("And the windscreen before it: click its glow.")
		"play":
			return atr("Tap Play: your car drives a little way and back, its wheels turning.") if touch \
				else atr("Press Play: your car drives a little way and back, its wheels turning.")
	return ""


## The turn lesson's words: [param left] the presses still to come once one
## has turned the hand and it does not match yet, 0 before the first. The
## control rung (_target): a phone's or Simple's Turn, else the tool bar's
## Rotate. The words stayed the same through every press, the third press
## matching with nothing said between (uxaudit10 #4).
func _turn_words(touch: bool, left: int) -> String:
	var simple: bool = _simple() != null
	var button: String = _named("rotate_held") if touch or simple else _named("mode_rotate")
	var key: String = "" if touch or simple else Keymap.written("rotate_held")
	if touch:
		if left == 0:
			return atr("Turn it to match the glow: tap %s.") % button
		return atr("Turn it once more: tap %s.") % button if left == 1 \
			else atr("Turn it %d more times: tap %s.") % [left, button]
	if key.is_empty():
		if left == 0:
			return atr("Turn it to match the glow: click %s.") % button
		return atr("Turn it once more: click %s.") % button if left == 1 \
			else atr("Turn it %d more times: click %s.") % [left, button]
	if left == 0:
		return atr("Turn it to match the glow: click %s, or press %s.") % [button, key]
	return atr("Turn it once more: click %s, or press %s.") % [button, key] if left == 1 \
		else atr("Turn it %d more times: click %s, or press %s.") % [left, button, key]


## The presses of Rotate the hand still needs to stand as its glow, said once
## a press in this lesson has turned it ([member _turn_began]) and it does not
## match yet; 0 before then.
func _turns_said() -> int:
	if _turn_began < 0 or shell.builder.held_rotation == _turn_began:
		return 0
	return turns_left()


## The presses of Rotate (a quarter each, R) that turn the part in hand to
## stand as the step's ghost: 0 when it does, or its turn is not one about up.
func turns_left() -> int:
	var t: Array = _goal()
	if t.is_empty():
		return 0
	var now: int = _quarters(BrickLattice.basis_for(shell.builder.held_face, shell.builder.held_rotation))
	if now < 0:
		return 0
	var least: int = 4
	for counted: Variant in t[4]:
		least = mini(least, posmod(int(counted) - now, 4))
	return least if least < 4 else 0


## The turn lesson: the part in hand drawn on its glow while the pointer is
## off the model (on Rotate, a phone's or Simple's Turn), so each press
## turns it where it is seen; and the glow brought into the view as it
## begins where a turned view had left it out. The hand was drawn under the
## pointer alone: with the pointer on Rotate it was nowhere on screen, and a
## press changed nothing a person could see (uxaudit10 #4). The pointer on the
## model, the hand follows it as ever, drawn onto the glow near it (_magnet).
func _hand_on_glow() -> void:
	# Another tab's hand is nobody's guide's (_on_tab).
	if _away:
		return
	var goal: Array = _goal()
	var turning: bool = lesson == "turn" and not goal.is_empty()
	if not turning:
		_turn_began = -1
		# Turned to match by the last press: kept on its glow, matched, till
		# the pointer comes back onto the model to put it there.
		if _holding_at != _at or (lesson not in _teach() and lesson != "own_put") or goal.is_empty():
			_holding_at = -1
			return
	if shell.camera == null:
		return
	var camera: CadCamera = shell.camera
	var box: AABB = goal[3]
	var room: Rect2 = shell.app.call("_model_rect")
	if turning and _turn_began < 0:
		_turn_began = shell.builder.held_rotation
		_holding_at = _at
		if not _seen_whole(box, room):
			_frame_house()
	var pointer: Vector2 = shell.app.call("_pointer")
	if room.has_point(pointer) and not bool(shell.app.call("_over_panel_at", pointer)):
		if not turning:
			_holding_at = -1
		return
	var builder: Builder = shell.builder
	var goes: Transform3D = goal[2]
	var basis: Basis = BrickLattice.basis_for(builder.held_face, builder.held_rotation)
	var now: Transform3D = builder.ghost_transform()
	if builder.has_preview() and now.origin.distance_to(goes.origin) < 0.5 and now.basis.is_equal_approx(basis):
		return
	if camera.is_position_behind(box.get_center()):
		return
	shell.app.call("_aim_at", camera.unproject_position(box.get_center()))


## Whether every corner of [param box] is in front of the camera and inside
## [param room] on the screen.
func _seen_whole(box: AABB, room: Rect2) -> bool:
	var camera: Camera3D = shell.camera
	for corner: int in 8:
		var point: Vector3 = box.get_endpoint(corner)
		if camera.is_position_behind(point) or not room.has_point(camera.unproject_position(point)):
			return false
	return true


## Where the part in hand is drawn on the screen during the turn lesson, and
## while it is held on its glow after it, for a check: {drawn, on_glow (where
## its ghost stands), box (the screen's units), turns_left}; {} out of it.
func hand_said() -> Dictionary:
	var goal: Array = _goal()
	if (lesson != "turn" and _holding_at != _at) or goal.is_empty() or shell.camera == null:
		return {}
	var builder: Builder = shell.builder
	var drawn: bool = builder.has_preview()
	var now: Transform3D = builder.ghost_transform()
	var screen := Rect2()
	if drawn:
		var mesh: Lbm.PartMesh = builder.library.mesh_for(builder.held_part)
		var box: AABB = now * mesh.bounds if mesh != null else AABB(now.origin, Vector3.ZERO)
		var any: bool = false
		for corner: int in 8:
			var point: Vector3 = box.get_endpoint(corner)
			if shell.camera.is_position_behind(point):
				continue
			var at: Vector2 = shell.camera.unproject_position(point)
			screen = Rect2(at, Vector2.ZERO) if not any else screen.expand(at)
			any = true
	return {"drawn": drawn, "on_glow": drawn and now.origin.distance_to((goal[2] as Transform3D).origin) < 0.5,
		"box": screen, "turns_left": turns_left()}


func _end_title() -> String:
	return atr("Your first car is built") if build == BUILD_CAR else atr("Your first house is built")


func _end_words() -> String:
	if build == BUILD_CAR:
		return atr("Saved as yours. Share it with a link, or keep building.")
	return atr("Saved as yours. Put it in the village beside everyone's first house, share it with a link, or keep building.")


## The car's Play step's head.
const PLAY_TITLE := "Drive it"


## A command's word as its button says it, in the person's language: the
## registry's short word where it has one, else its words, as the tool bar
## labels a tool (CommandsAdapter.label). Its own name where the registry has
## none.
func _named(command: String) -> String:
	var found: Commands.Command = shell.command(command)
	if found == null:
		return command
	return atr(found.bar_label()).trim_suffix(" tool")


## A part's name as its tile says it (PartsBin.said_name), in the person's
## language.
func _part_said(part: String) -> String:
	var info: PartLibrary.PartInfo = shell.builder.library.parts.get(part)
	return PartsBin.said_name(info) if info != null else part


## The control [param said] names, where it lives in the controls in use.
func _target(said: String, part: String, colour: int) -> Control:
	var simple: Node = _simple()
	var phone: Node = _phone()
	# Every control by the name a check presses it by (Main._page_controls):
	# the frame's, the parts browser's, a phone's, Simple's.
	var named: Dictionary = shell.app.call("_page_controls")
	match said:
		"search":
			# Its search, where the person types the part's name: Simple's More
			# (the row's last tile, then its sheet's field), a phone's Parts
			# then its sheet's, a desk's browser's.
			var box: LineEdit = _search_box()
			if box != null:
				return box
			if simple != null:
				# The row's More (its last tile), asked of the layer, not named
				# here: the first screen does not compile all of Simple.
				var more: Variant = simple.get("_more_parts")
				return more if more is Control and is_instance_valid(more) else null
			if phone != null and not named.has("phone_sheet_parts"):
				return named.get("phone_parts")
			return named.get("parts_search")
		"pick":
			# A part a search found: its tile in what the search listed.
			if _search_step(part):
				var found: Control = _found_tile(part)
				if found != null:
					return found
			if simple != null:
				return simple.call("tile_of", part)
			# A phone's Parts: its button, then the part's tile in its sheet.
			if phone != null and not named.has("phone_sheet_parts"):
				return named.get("phone_parts")
			# The parts finder the person sees (Main.parts_finder: the
			# browser in the left panel or a phone's sheet, or the old bin
			# where a phone's sheet still holds it): the part's tile scrolled
			# into sight, else its search.
			var finder: Node = shell.app.call("parts_finder")
			if finder != null and finder.has_method("show_part"):
				var shown: Variant = finder.call("show_part", part)
				if shown is Control:
					return shown
			return named.get("parts_search", named.get("part search"))
		"colour":
			if simple != null:
				return named.get("simple_colour_%d" % colour)
			if phone != null:
				# The colour where a person sees it first, the higher on the
				# sheet: the part in hand's own row (the one colour picker,
				# uxaudit4 item 1) or its swatch in the list, else Colour. Since
				# Common leads the sheet (one Common in every picker), the
				# part's own row stands under it, its white under the dock at
				# 390: ringed there, a tap on it was the dock's Colour, and the
				# house stopped at its first colour (firstshare's phone run).
				var own: Control = named.get("phone_part_colour_%d" % colour)
				var listed: Control = named.get("phone_swatch_%d" % colour)
				var swatch: Control = own
				if listed != null and (own == null
						or listed.get_global_rect().position.y < own.get_global_rect().position.y):
					swatch = listed
				return swatch if swatch != null else named.get("phone_colour")
			return named.get("parts_hand_colour%d" % colour)
		"turn":
			if simple != null:
				return named.get("simple_tool_rotate_held", named.get("simple_turn"))
			if phone != null:
				return named.get("phone_turn")
			return named.get("tool_mode_rotate")
		"undo", "astray":
			if phone != null and simple == null:
				return named.get("phone_undo")
			return named.get("tool_undo", named.get("simple_undo"))
	# Save and the end ring nothing: Save, and Share it, are on the card, its
	# one primary (uxaudit10 #1: the dot on the tab was 500 px away).
	return null


## Whether the part in hand is the step's and turned so it would not stand
## as its ghost does.
func _turned_wrong() -> bool:
	var t: Array = _goal()
	if t.is_empty():
		return false
	# Simple's hand is the builder's too (SimpleLayer._take).
	var basis: Basis = BrickLattice.basis_for(shell.builder.held_face, shell.builder.held_rotation)
	return not (t[4] as Array).has(_quarters(basis))


## The step's part as it comes into the hand, once the turn and the colour
## have each been taught at an earlier step ([member _turn_taught]): turned
## to its glow and in its colour, once a step, so a turn the person gives it
## after is theirs (and the card says how to turn it back).
func _ready_hand() -> void:
	var t: Array = _goal()
	if t.is_empty() or _undo == 1 or _away:
		return
	if _held() != str(t[0]):
		return
	# The colour handed once it was taught; on a phone in Full from the first
	# part, and at the part of their own: Full's colours on a phone are a
	# sheet of their own, so the first part opened two (Parts, then Colour;
	# yourhouse), and the roof's swatches teach choosing a colour there.
	# The car's from its first part: the house taught both (nextbuild).
	var car: bool = build == BUILD_CAR
	var given: bool = car or (_colour_taught >= 0 and _at > _colour_taught) or _own_step() \
		or (_phone() != null and _simple() == null)
	if given and _colour_handed != _at and _held_colour() != int(t[1]):
		_colour_handed = _at
		var simple: Node = _simple()
		if simple != null:
			simple.call("hand_colour", int(t[1]))
		else:
			shell.app.call("_on_color_chosen", int(t[1]))
	if (car or (_turn_taught >= 0 and _at > _turn_taught)) and _turn_handed != _at and _turned_wrong():
		_turn_handed = _at
		var left: int = turns_left()
		if left > 0:
			shell.builder.held_rotation = posmod(shell.builder.held_rotation + left, 4)
			# Drawn turned where it is drawn (Simple aims on its own events).
			if _simple() == null and shell.builder.has_preview():
				shell.app.call("_refresh_preview")


## Parts in sight for the first part: the left panel on its Parts tab where
## it was on another, and out where it was put away for the assistant or the
## inspector (a laptop's window, where the columns take turns: View, Parts,
## as a person would). Its first step rang a tile out of sight behind the
## assistant (columns_probe, redprobes 12-07).
func _show_parts() -> void:
	var frame: Node = shell.app.get("_frame")
	var left: Variant = frame.get("left") if frame != null else null
	if left is Control and (left as Control).has_method("choose"):
		(left as Control).call("choose", "Parts")
	# Full's desk alone: Simple has its own tray, and a phone its Parts sheet.
	var dock: Variant = shell.app.get("_bin_dock") if frame != null else null
	if dock is SideDock and not (dock as SideDock).is_open() and _simple() == null and _phone() == null:
		shell.run("panel_parts")
