---
tools: selection, edit_selection
ai: Selecting parts by click, box, colour, part or connection, and what a selection can do, from its keys and the menu on a part. Asked about a selection, an assistant reads it with selection and changes only it with edit_selection.
rules:
  - edit_selection may change only the selected parts and the room just round them; more room must be asked for (room, why).
  - A change that reaches outside the selection is refused whole.
title: Selecting and editing
nav: Selecting and editing
description: Choose one part, many, or every part like it, and what you can do to a selection from its keys and the menu on a part.
---

What you select is what the next key, tool or command changes. Select by clicking in the model, by **Edit › Select by** or **Select by** on the toolbar, and right-click a part for everything you can do to it.

## Click, add and take away {#click}

Click a part to select it: it is outlined in yellow, and a part under the pointer is outlined faintly (in a browser with no graphics card to draw with, once the pointer stops). [[Shift]]-click or [[Ctrl]]-click adds a part or takes it away. [[Ctrl+A]] selects everything, [[Ctrl+Shift+A]] nothing, and [[Esc]] closes whatever is open, then lets go of the selection.

<!-- covers
ui:selection outline
ui:the hover drawn at the device's pace
ui:selection edits
-->

## Draw a box round them {#box}

[[Ctrl]]-drag starting off any part, on the baseplate or the space round it, to draw a box: every part inside it is selected. ([[Ctrl]]-drag on a part copies it.)

<!-- covers
ui:box select
-->

## Take every part like it {#select-by}

![The red car with every red part outlined as selected after Same colour, the other colours left out.](/docs/img/selecting-same-colour.webp "Edit › Select by › Same colour (Alt+C) takes every part of the selection's colour.")

Select one part, then choose from **Select by** on the toolbar or **Edit › Select by**:

| Choose | Key | What it takes |
|---|---|---|
| Same colour | [[Alt+C]] | every part of its colour |
| Same part | [[Alt+P]] | every part of its shape, in any colour |
| Same part and colour | [[Alt+A]] | both at once; [[Shift]]-double-click does the same |
| Everything connected | [[Alt+J]] | everything held to it, through studs and joints |
| Same sub-model | | the sub-assembly it belongs to |
| Part number or name… | [[Ctrl+F]] | parts found by number, name or colour |
| The opposite | [[Alt+I]] | everything that is not selected |

<!-- covers
ui:select by colour part or connection
-->

## Change a selection by key {#edits}

| Press | What happens |
|---|---|
| [[C]] | Paint it the current colour |
| Arrows, [[W]] [[A]] [[S]] [[D]] | Nudge it; with nothing selected, turn or slide the view |
| [[Page Up]], [[Page Down]] | Raise or lower it |
| [[X]] | Lift it to carry it; a click puts it down |
| [[R]] | Turn it where it stands |
| [[Delete]] | Take it away |
| [[Shift+M]] | Mirror it |
| [[Ctrl+G]] | Make it a sub-assembly |
| [[L]] | Lock it |
| [[Ctrl+H]], [[Shift+H]] | Hide it, or show only it |

Each is explained on [Moving and changing parts](/docs/changing-parts).

## Use the menu on a part {#part-menu}

![The menu that opens on a right-click on a part, with Select by › for what is like it or connected to it, hide it, paint it, copy it and more.](/docs/img/selecting-menu.webp "A right-click on a part opens its menu.")

Right-click a part and its menu has, from the top. Every row says what its menu row says, with its key, so a command is called one thing wherever you meet it:

- **Ask Claude about this…**, with the assistant on ([Designing with AI](/docs/ai)), and **Ask Claude to brace this…** while **View › Stress** shows the part weak; **Comments…**, a comment pinned to the part.
- Under **Select**: **Everything connected**, **Same part**, **Same colour**.
- **Hide** and **Show only the selection**.
- **Copy**, **Clone**, **Delete**.
- **Paint the selection**, its swatch the colour in hand, **Split into smaller parts**, **Merge into bigger parts**, **Replace…** (the parts like it, a click on one swaps it) and **Printed versions…**.
- **Swing on its hinge**, for a part that hangs from one.
- **Move to previous step**, **Move to next step** and **Move to step…**, for the [build steps](/docs/instructions).
- **Make a sub-assembly…** and **Properties**.

Other right-clicks have their own menus:

- **On a sub-assembly** (one click takes all of it): **Edit inside the sub-assembly**, **Rename the sub-assembly…**, **Make this copy unique**, **Ungroup**, then selecting, hiding, copying, painting and moving it between steps as one.
- **On the timeline**: the step showing named (**Name the step…**), ended (**Next step**), split off (**New step**, the selected parts) or moved (**Move to step…**), moved earlier or later, merged or deleted, and its **Instructions…** and **Parts list**. The Steps tab of the left panel opens the same menu on any step's row.
- **On empty space** round the model: **Paste**, **Select all**, **Select nothing**, **Show everything**, **Unlock everything**, **Fit the model**, the usual view, the **Stud grid** and **Search commands and parts**.

Every row and its key: [On a part](/docs/menus#on-a-part).

<!-- covers
ui:right-click menus
-->

## The radial menu {#radial-menu}
<!-- covers
ui:radial menu
scene:ui/components/bw_radial_menu
-->

![The radial menu round a part of the red car: Rotate at the top, Colour, Copy, Connected, Delete lit at the foot with its key under the ring, Hide, Swap and More, and a hole in the middle that keeps the part in sight.](/docs/img/selecting-radial.webp "Hold the right button on a part: its radial menu.")

Hold the right button down on a part, without moving, and its most used commands come up in a ring round the pointer. Move toward one and let go to do it; let go back in the middle, or press [[Esc]], and nothing is done. A plain right-click still opens the whole menu on the part.

Each command always has the same place, so your hand learns it:

- **On a part:** Turn at the top, then round to the right Colour, Copy, Connected (everything joined to it), Delete at the foot, Hide, Swap (or Hinge on a part that hangs from one) and More, the whole menu on the part.
- **On several selected parts:** the same, with Group (make them a sub-assembly) in Swap's place.
- **On empty space:** Last part (the part you placed last, in your hand), View, Paste, Redo, Search the parts, Undo, Steps and More (every command).

An item with an arrow opens a second ring in the same place: rest on it or carry on past it. **Colour** lists the colours the part is made in, the ones you chose here last first, and shows each on the part as you pass it, changing nothing until you let go; **Hide** has Hide, Only this and Show all; **View** has Top, Side, Front, Left and Fit. Let go on Colour, Hide or View at once and it paints with the colour in hand, hides, or fits.

Once you know where a command is, a quick flick toward it chooses it without waiting for the ring. On a phone or a tablet, hold a finger on the part, slide to a command and lift; lift without sliding and the ring stays up to be tapped. From the keyboard, the menu key or [[Shift+F10]] opens it for the selection: the arrows move round it, [[Enter]] chooses, 1 to 8 choose clockwise from the top, and the menu key again opens the whole menu. In [Simple](/docs/simple) the right button opens Simple's own ring: Turn, Colour, Copy and Delete on a part, Undo, Redo, Fit and Search on empty space.

## Swing on a hinge {#swing}

Select what hangs from a hinge, a clip or a turntable and press [[J]] to swing it one way, [[Shift+J]] the other, as far as it has room. Its exact angle is typed in the inspector's **Hinge** ([Properties](/docs/panels-and-settings#properties)); to swing a chain of hinges until two parts meet, see [Meet on hinges](/docs/joints-and-mechanisms#meet).

<!-- covers
ui:swing on a hinge
-->
