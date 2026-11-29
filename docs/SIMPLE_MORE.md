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
3. **More like this.** A hold on a placed part opens its kind's sheet with that part lit and its
   family beside it (the same brick in other lengths). Quiet way: a hold on a placed part.
4. **Copy what stands on it.** Holding a part and dragging lifts it with everything standing on it;
   Copy then copies the stack. Quiet way: the same hold, then a drag.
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
