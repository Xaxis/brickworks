# Simple, and more of it

Owner, 2026-11-28: "Simple mode is starting to look pretty cool but you should slowly develop subtle
ways to expose all the bricks and features in a very basic brilliant intuitive ui ux format." Simple
is not a kid mode. It is the same studio with fewer, bigger controls, and switching loses nothing.
This page is the plan for opening the rest of the studio inside Simple without Simple ever turning
into Full: a ranked ladder, each rung with the one quiet way it appears, and what Simple never shows.

Round 1 (simplemore, 2026-11-29) built rungs 1 and 2.

## What a newcomer meets today (walked at 390 touch and 1280 mouse)

- A plate, Save and Share top left, Fit top right, Undo and Redo by the thumb.
- The tray: 12 colours, five tabs (Bricks, Plates, Slopes, Tiles, Specials), six parts a tab. Drag
  one onto the plate, or tap it and tap the plate. A placed part tapped shows Turn, Copy, Delete.
- That is all of it. Thirty parts and twelve colours, and nothing says there is more. A person who
  wants a 1 x 6 brick or sand green has to find Full, and Full is a different room.

## How others open depth to a beginner

| App | What shows first | How more appears | What we take |
|---|---|---|---|
| Minecraft, creative | A hotbar of nine | One key opens the whole inventory over the world, in tabs, with a search tab; what you take lands in the hotbar and stays | The tray is the hotbar: More opens everything of that kind over the model, and what you take joins your row |
| Procreate | A canvas and two sliders | The colour disc opens from one dot; its history row keeps what you used; deeper modes are tabs in the same popover; gestures (two-finger tap undo) are never shown, only learned | A colour sheet from one dot, recents first in the row; nothing explained in words |
| Tinkercad | Basic Shapes, a dozen | A library menu at the top of the same panel; search in it; drag out onto the plane | Same panel grows, drag straight out of it |
| LEGO's own builder apps | The step's few parts | A tap on a part shows its bigger picture; nothing else asked | Big pictures, plain names, no numbers unless typed |
| Mecabricks, Studio | The whole library, by category and number | Search by name or number, colour palette panel | Their search words (2x4, a number), never their walls of categories |

The pattern they share: show a little, keep it where the hand already is, let the same surface grow
when reached for, and remember what the person reached for so next time it is already there.

## The ladder

Ranked by how soon a newcomer needs it and how little it asks of them. Each rung has one quiet way
in: a More at the end of a row, a hold on something already there, a line offered once after a
repeated act, or a choice inside a sheet already opened. Never a menu of words, a setting, a mode.

1. **Every part** (built, round 1). Each tray row ends in a quiet More tile. It opens every part of
   that kind over the model, big pictures, most used first, the tray still under it (its tabs change
   the sheet). Type a size, a name or a number. Tap a part to choose it, or drag it straight onto the
   plate (a finger holds still first, as a finger scrolls the sheet). What is taken comes first in
   its row from then on, kept on the device. A part nothing under which takes a stud is shown dimmed,
   and a tap on it says why: Full places it.
2. **Every colour** (built, round 1). The colours end in a More dot. It opens every colour by its
   plain name, solid first. Tap one: in hand, painting what is chosen, first in the row from then on.
3. **More like this** (built, round 2). A hold on a placed part opens its kind's sheet with that part
   lit and its family beside it (the same brick in other lengths and widths, the same slope at other
   angles). A tap swaps the placed part for the one tapped, where it stands, on its studs, in its
   colour: one Undo. Where the new one does not fit there, the sheet says why. Quiet way: a hold on a
   placed part.
4. **Copy what stands on it** (built, round 2). Holding a part lifts it and everything standing on
   it a little, lit; dragging then carries them all and lays them on studs, one Undo, all still
   chosen, so Copy copies the stack. Quiet way: the same hold, then a drag.
5. **A part on its side.** After a part is let go against a side face twice, Turn grows a second
   arrow for that part, "on its side", for parts made to be used so (brackets, headlights). Quiet
   way: a suggestion after a repeated act, once.
6. **Hinges and tilt.** A hinge or a turntable taken from the sheet carries one round handle when
   placed; dragging it tilts in the part's own clicks. Quiet way: a handle on the part itself.
7. **Steps.** Share's sheet holds the model's steps, played back in the order it was built, with
   Back and Next. Quiet way: inside Share, once the model has ten parts.
8. **A picture.** Share's sheet holds a picture of the model on its plate, drawn at the studio's
   best. Quiet way: inside Share.
9. **Brickify.** An empty plate offers "Start from a picture", once, beside the tray. Quiet way:
   only when the plate is empty.
10. **The AI designer.** An empty plate offers "Describe it" beside Start from a picture. Quiet way:
    only when the plate is empty, only with the person's own assistant connected.
11. **Share to the site.** There (Share). Nothing to add but the rungs above inside its sheet.

## What Simple never shows

- A menu of words, a settings page, a mode switch beyond Simple | Full.
- Part numbers and LDraw names, until typed into a search (a tile says "Brick 1 x 6").
- Snap, grid, layers, sub-models, x-ray, stress, the step list, the timeline, keyboard lists.
- A dialog for anything that can be chosen in place; anything the big Undo cannot take back.
- Any change to a part it does not handle: a part on its side from Full, a bent hose, a minifigure
  is left as it is, and a part it cannot stand on studs is shown but refused with its reason.

## Rungs 1 and 2, as built

- `src/ui/simple_more.gd` (SimpleMore): the sheet. Every part's place in its kind is worked out once,
  a light slice a frame, by the parts bin's own score; integer keys sorted by the engine, so no frame
  waits on the script. Tiles are made a page at a time and pictured by the studio's own part
  pictures (PartThumbnails), only the ones in sight.
- `src/ui/simple_tray.gd` (SimpleTray): what was taken, newest first, in its own file in the app's
  settings (30 parts, 12 colours), kept as Full's recent parts are.
- `src/ui/simple_layer.gd`: the More tiles, the rows from SimpleTray, the drag out of the sheet
  onto the plate through the tray's own drop, and the refusal rule (`refuses`).
- Keys: "/" opens every part of the row shown, Shift+C every colour, each with its search in the
  keys' hands; arrows and Space or Enter choose; Escape shuts the sheet and only the sheet.
- Proof: `src/dev/simplemore_probe.gd` (its header says how to run it at 390 and 1280).

## Rungs 3 and 4, as built

- **The hold.** A finger, or the mouse, held still on a placed part for 480 ms (`HOLD_MS`, the
  sheet's own hold) has hold of it. It and what stands on it (Full's own rule, `Carry.riders`:
  the parts held up through it alone) are lit and drawn lifted 6 LDU, and the phone gives a short
  buzz. The line says what comes next: "Let go for more like it · drag to lift the stack" (or "to
  move it" when nothing stands on it). A second finger, or a model opened, puts it all back as it was.
- **Let go there:** the sheet of more like it (`SimpleLayer.open_like`, `SimpleMore.open_like`),
  titled "More like this". The part comes first, lit; then its family, nearest first (a size that
  differs from it in one way before two, then by how far, then most used); then the rest of its
  kind. A family is the part's LDraw name with its size taken out, and a slope's angle, and the
  words for what no one sees from outside ("with Centre Tube"): `SimpleMore.family_key`, made with
  the sheet's order, a slice a frame. So Brick 1 x 2, 1 x 6 and 2 x 4 are one family; Slope 45 2 x 2,
  33 3 x 2 and 65 2 x 2 x 2 another; Slope 45 2 x 2 Inverted a third.
- **A tap swaps** (`SimpleLayer.more_swap`): Full's Replace (`Builder.replace_selection`), which lays
  the new part where Replace does (its foot where the old one's was, its middle on its own studs),
  keeps its colour, and is one Undo; never a bare `swap_bricks`, which asks no room. Asked first,
  with the old part left out as if gone (`_swap_why`), by the room test a part put down has
  (`Builder.room_for`, which refuses what a section out keeps for itself as well) and by Replace's
  own, and refused with the words on the sheet's line where: there is no room (what is in
  the way lit red), it would stand on nothing (a 1 x 2 for a 1 x 4 bridging two posts), it would
  stand off the plate, or a part the old one held would be left in the air (a 1 x 2 for a
  1 x 4 with a brick on its end, or a 1 x 1 clipped under it, or a sticker on its side). That last
  test is `Builder.left_in_the_air`, which Full's Replace asks too: every part joined to the old one
  (over, under, and at a side where either part's studs point, `SelectBy._joined_to`), followed
  through what hangs from it until it reaches the ground, the scenery, a part that stays or the new
  part's own cover; and every sticker lying on the old one, by whether each point behind its film
  still has a part behind it. smrev (round 2's review) found the old test asked only the top. Its
  plate swaps refused "would stand on nothing" were its scene's: an LDraw part's origin is its top,
  so its plates, laid a brick over what was under them, floated 16 LDU in the air; a plate laid at a
  plate's height swaps (simplemore3_probe's plates and family cases). A part the web has not fetched yet is asked for and swapped in when
  it comes, if the sheet still asks for it. Dragged out of this sheet, a part goes down as a new one,
  as from every sheet.
- **A drag from the hold** lifts the stack with Full's own lift (`EditVerbs.drag_start`, the chain
  of what rests on it), so it lays on studs and is one Undo as any move is. Let go, the whole stack
  is chosen, not only the part the finger held (a plain drag still chooses only that one), so Copy,
  a colour, Turn and Delete act on the stack. A part Simple leaves as it is standing on it (on its
  side from Full, in a sub-assembly, locked) is never carried: the hold offers no drag, and a drag
  is refused with "A part on it is one Simple leaves as it is: Full moves them".
- **Words that fit.** Simple's controls are made again when the language changes mid-session
  (`NOTIFICATION_TRANSLATION_CHANGED`): each was sized by its English words, and German's Speichern
  ran under Teilen. Save and Share show their words where both fit before Fit, then Share's picture
  alone, then Save's (the word kept for a pointer and a reader). The tabs take the largest of 14, 13
  and 12 points at which every tab's word fits whole, on one row or on two. The parts row shows as
  many as fit a fingertip each before its More (three to six), the colours as many as fit, and Turn,
  Copy and Delete stand a row above Undo and Redo where one row of them all is wider than the screen
  (150% on a phone). Simple's line never lies over Save, Share and Fit: where the room under Fit is
  short it says only its first part (before its dot), and where even that does not fit a standing
  line steps aside while a line just said (a why, a Copied) lies under Fit for its moment.
- **Smooth rounds** (owner, 11-29: the colour circles looked jagged). Every round Simple draws (the
  colour circles, the round buttons, Save and Share, the line, the tabs and tiles, the sheet's dots
  and buttons) goes through `SimpleLayer.smooth`: its corners cut in as many sides as keep each a
  tenth of a pixel from the round (StyleBoxFlat's 8 a corner showed at 3x), its edge softened over
  a point, 1.5 to 2 pixels (`anti_aliasing_size` is in pixels already: Godot divides it by the
  canvas's scale, and its default of 1 left steps at 400%), and every ring a pixel wider than that
  softening: a ring as thin as its softening reaches its colour on a line alone, and the 22% ring
  round each colour drew as dots. A ring on a face the view shows through is blended into it
  (unblended, Undo's showed a row of darker dots along its inside). A colour light enough to stand
  out from the tray (2:1 contrast or more, as WCAG counts it) has no ring; a dark one has a rim of
  itself made lighter, fading into it (`colour_face`). Rounds stay under half their width, or a
  bordered or see-through one draws a seam down its middle (the colour More had one).
  round each colour drew as dots. A colour light
  enough to stand out from the tray has no ring; a dark one has a rim of itself made lighter,
  fading into it (`colour_face`). Rounds stay under half their width, or a bordered or see-through
  one draws a seam down its middle (the colour More had one).
- **A mouse drag on a part** waits for the slop that lifts the part and never turns the view; only a
  drag on nothing turns it. Its first 4 to 10 points had begun a turn, which went on under the part
  carried.
- Proof: `src/dev/simplemore2_probe.gd` (its header says how to run it at 390 and 1280, and with
  `--lang=`).
