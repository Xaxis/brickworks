---
panels: ControlsDialog#settings
ai: The window's parts (one top bar with the menus, the model as a tab, Find a command, Undo, Simple | Full, Share and Account at the far right; the tool rail down the model's left; a bar beside the selection; the view tools and ? at the model's foot; the parts down the left; the model tree, properties and colours down the right with the assistant as a tab beside them; the key strip on ?; the status bar of facts), Properties, the keys sheet, your own keys, and every setting. Exact positions and hinge angles are typed in Properties; in_view reads the model's size and weight as the status bar says them.
rules:
  - Settings (,) and the keys sheet (F1, Help › Keys and controls) are two dialogs; the keys sheet keeps the rows that say what is typed into its box.
  - Properties take X, Y and Z to the hundredth of an LDraw unit.
title: Panels, layout and settings
nav: Panels and settings
description: The window's panels, the tool rail and status bar, the properties of a part, and every setting.
---

This page is a map of the window, what Properties holds, and every setting. Settings is **Tools › Settings…** ([[,]]); every key is on the keys sheet, **Help › Keys and controls** ([[F1]]).

## The window {#window}

![The Brickworks window with a part of the red car selected, eight parts outlined and numbered: the top bar, the tool rail, the parts, the selection's bar, the view cube, the tools at the model's foot, Properties and the colours down the right, and the status bar.](/docs/img/panels-window.webp "The window: 1 top bar, 2 tools, 3 parts, 4 the selection's bar, 5 view cube, 6 view tools and ?, 7 Properties and colours, 8 status bar.")

1. **Top bar**: the Brickworks menu at the far left (Find a command, the docs, About), the menus, your model as a tab (a dot while it has changes not saved; × closes it and + starts another, each asking first as **File › New model** does), **Search commands and parts**, Undo and Redo, **Simple | Full**, **Share** and **Account** at the far right. In a narrow window the menus fold into **…**, the last first.
2. **Tools**, at the model's top left, in the groups the toolbar has: Select and Hide; Place, Clone, Connect and Delete; Move, Rotate and Hinge; Paint; and **More**, which opens Mirror, a sub-assembly and Measure, each with its key. Each is named under its picture; in a window under 720 tall, its picture alone. Rest on one for its name and key.
3. **Parts**: the search first, then All, Recent, Favourites and Fits and the kinds of part, in big pictures; drag one into the model, or click it to hold it. The swatch at its top is the colour of the next part; press it for every colour.
2. **Tools**, down the model's left, each named under its picture: Select, Place, Move, Turn, Hinge, Connect, Paint, Clone, Hide, Delete and Measure. Rest on one for its key. Every button is the same command as its menu row and its key, under the same name.
3. **Parts**, the parts alone, with **Make a part…**, **Print…** and **Stickers…** at its top.
4. **The selection's bar**: click a part and a bar stands beside it with Turn, its colour, Copy, Hinge, Delete and **More** (the part's menu). It never covers what is selected, and follows it as the view turns.
5. **View cube** ([The view](/docs/the-view#view-cube)).
6. **View tools**, at the model's foot on the right: Orbit, Pan, Zoom, Fit, Cut away, X-ray and **?**, which shows the key strip: the commonest keys and mouse moves in a row along the model's foot, each until you have used it three times (**View › Panels › Key strip** too). **Steps**, **Instructions**, **Render** and **Parts list** are at its foot on the left.
7. **What is selected**, down the right: the part's picture, name, number and size; its colour, with a row of the colours it was made in (click one to paint it) and **All** for every colour; X, Y and Z, then Turn, Tilt and Roll, to type; its step, with − and + to move it a step earlier or later; and a note: type it and press Enter to pin it to the part. The model tree is folded at its foot. It comes into sight when you select a part and goes when nothing is selected, so the model has the room; its rail opens it any time. On a phone, **Properties** on the bar beside the part opens the same in a sheet. With the assistant on, it has a tab of its own on the same strip, and one shows at a time.
8. **Status bar**: facts only: how many parts, whether it stands and its weight, where a part in hand would go, the size, how many are selected, and the snap and turn step (click them to choose). What the app says after you do something shows for a few seconds in a note over the model's foot; a click that only selects says nothing there (**?** has the keys). In a narrow window the fields give way, the least wanted first.

Drag the inner edge of the parts or of Properties to make it wider or narrower; the width is kept for next time. Rest on a control for its tooltip; it never blocks a click. A long job shows a bar at the foot with **Cancel**. To ask what any control does, use [What's This?](/docs/accessibility#whats-this).

<!-- covers
ui:the studio frame
ui:the model as a tab
ui:the selection's floating bar
ui:the selection card
ui:columns sized by a drag
ui:status bar
ui:one command registry
ui:controls panel and hint
ui:tooltips let clicks through
ui:what the app is busy with
-->

## Size and weight {#size}

The status bar says how many parts the model has, whether it stands, its weight, and its size in studs, plates and centimetres, as "61 bricks · stands up · 52 g · 4.5 × 10.8 studs, 15 plates high · 3.60 × 8.64 × 4.96 cm". The baseplate is left out. Select some parts and it says their size instead. With a part in hand it says where a click would put it: "x 3, z 1 studs · 6 plates up".

<!-- covers
ui:model size and weight
-->

## Docked panels {#panels}

Fold a panel by its header, and drag the bar between two to share the room. A click on a column's strip folds it to the edge; another brings it back. In a window about 1,350 pixels wide or more, both columns show beside the model; narrower, one at a time. **View › Panels** shows or hides each, and [[Tab]] all of them. The layout is remembered.

Panels that open over the model (the keys sheet, Render, the parts list) stack like windows: the last opened is in front, and a click or its key brings one forward.

<!-- covers
ui:docked panels
ui:remembered layout
ui:the panel asked for last in front
-->

## The model tree {#model-tree}

The model tree lists the model's sub-assemblies and sections by name, one inside another. Click one to select it, double-click to edit inside it.

Drag one onto another to put it inside that one, or onto **Model** to bring it back to the top. The row it would go into is outlined as you carry it, and none is where it cannot go (into itself, where it already is, or into what is inside it). Hold it at the tree's top or bottom edge to scroll to a row out of sight. Each drop is one step of **Undo**. A suggested section dragged onto another merges them. On a phone or a tablet, hold the row a moment, then drag it: a finger that moves at once scrolls the tree. A model shared to look at, or one still opening, takes no drop.

<!-- covers
ui:model tree
-->

## Properties {#properties}

Select a part and Properties says what it is: its part, colour, place and what it is joined to. The part is shown the moment you click it, however big the model; on a model of thousands of parts the joined count says "Joined to … other parts" for a second or two while you carry on. Type its **X**, **Y** and **Z** (to the hundredth of an LDraw unit), its **Turn**, **Tilt** and **Roll**, or, on a joint, its **Hinge** angle. With two parts selected across hinges, **Meet** swings them together ([Meet on hinges](/docs/joints-and-mechanisms#meet)). With nothing selected it holds the floor and the model's size and weight.

While Properties is folded, the same fields sit under the parts bin; **More** opens the rest.

<!-- covers
ui:properties panel
ui:properties under the bin
ui:typed place and hinge
-->

## Your own keys {#keys}

**Keys like**, in the keys sheet or Settings, puts on the keys of BrickLink Studio, Mecabricks or LDCad. With Studio's, [[V]] is Select, [[C]] Clone, [[H]] Hinge and [[L]] Hide.

To set one yourself, click a key in the keys sheet and press the new one; [[Esc]] keeps the old, [[Backspace]] leaves none. A key another command has is refused, saying whose it is. [[Esc]], [[Enter]], [[Tab]], [[F1]] and the browser's own keys ([[Ctrl+N]], [[Ctrl+T]], [[Ctrl+W]]) cannot be set. **Back to these keys** drops yours. Signed in, your keys follow you to any browser.

<!-- covers
ui:keys of one's own
-->

## Colours on keys {#colour-keys}

[[Shift+1]] to [[Shift+0]] paint the selection one of ten favourite colours, and [[Ctrl+Shift+1]] to [[Ctrl+Shift+0]] the colours the model uses most. With a part in hand, the key is its colour. To change a favourite, find **Colours** in the keys sheet and click its swatch.

<!-- covers
ui:colour keys
-->

## Settings {#settings}

![Settings: Invert zoom direction, Navigate like Studio, Keys like Brickworks and Graphics, Interface size 100% and Language, Reduce motion, Say when a long job is done and Sound and touch: on…, New models start on, Assistant (AI) with AI: Claude…, and the version and Updates at the foot.](/docs/img/panels-settings.webp "Tools › Settings… (,) in the desktop app; a browser has no Graphics or Updates.")

Settings lists its sections down the left and shows one section's settings beside them; on a phone the list comes first and a section opens over it, with **Settings** at its top to go back. Rest the pointer on a setting to read what it does. **Escape** or the **×** closes it, as every panel over the model closes.

- **General**: **Language** (English, Deutsch, Français or Español; parts and colours keep their names, and a link can choose one: brickworks.diy/app?lang=de), **New models start on** (the floor a new model gets), and **Say when a long job is done** (a design, a Best render, the render queue or a build video that finishes while you are elsewhere says so; a browser asks first whether it may notify you).
- **Navigation**: **Navigate like** Studio, Blender or Mecabricks ([The view](/docs/the-view#presets)), **Keys like** (above), **Invert zoom direction**, and **Keys and controls…**, the keys sheet.
- **Look**: **Interface size**, 85 to 150%, and **Reduce motion** ([Accessibility](/docs/accessibility)). The desktop app adds **Graphics**.
- **Sound and touch**: what building sounds and feels like ([below](#sound)).
- **Assistant**: *Build by hand only*, or *Show the assistant* ([Connect your AI](/docs/connect#assistant-on)). **AI: Claude…** chooses who designs ([Another AI on your own key](/docs/ai#other-ais)).
- **Updates**: the app's version. The desktop app adds **Updates** ([The desktop app](/docs/web-and-desktop#desktop)).

<!-- covers
ui:interface languages
ui:a long job says when it is done
-->

## Sound and touch {#sound}

![Settings: Sound and touch: Sound on, Volume at 30%, then What you hear with six switches on: Parts snapping on, Lifting a part, A spot that is taken, Steps of a turn or a hinge, Undo and redo, Saving and a step done.](/docs/img/panels-sound.webp "Settings › Sound and touch: on…, or Sound and touch… in Find a command. A phone adds Buzz as you build.")

Building is heard, quietly, as a real build is: a part snaps on with a click of its own (a plate higher and quicker than a brick, a tile one smooth click, a Technic pin a rasp and a snick, an axle a longer slide, a hinge a dry double click, a tyre a soft thud; trans and chrome ring brighter, a big part lower than a small one, and no two snaps alike). A part lifted, a spot that is taken, each step of a turn or a hinge, undo and redo, a save and a step done each have theirs. Nothing sounds on menus, on hovering or as you type. Every sound is made by Brickworks as it starts, from no recording.

- **Sound** turns it all on or off, and **Volume** sets how loud: quiet out of the box. The speaker at the right end of the status bar does the same in one click (a right click opens this page), and so does **Tools › Sound**.
- **What you hear**: each kind on or off. Turned on, it plays once so you hear it.
- **What you feel** (on a phone or a tablet): **Buzz as you build**, a light tap as a part seats, two as a spot is taken, a tick for each step of a turn. Off while Reduce motion is on, unless you turn it on here.

In a browser the sound begins after your first click or tap, as browsers ask, and a phone's silent switch keeps it quiet; your music is never stopped.

<!-- covers
ui:sound and touch
-->

## The keys sheet {#keys-sheet}

![The keys sheet with turn typed in its box: only the rows that say turn are left, each with its keys drawn as keys.](/docs/img/panels-keys.webp "Help › Keys and controls (F1), searched for turn.")

**Help › Keys and controls** ([[F1]]) lists every key and mouse move, drawn as keys and pictures of the mouse. Type in its box and only the rows that say it stay: *turn*, *hinge*, *Ctrl*. [[Esc]] closes it. Every key is also on [Keyboard shortcuts](/docs/shortcuts).

## How the app's dialogs look {#dialogs}

Every dialog, chooser and menu has the panels' dark face, every button is edged so it can be seen, and a question's default button is the strong blue one.

<!-- covers
ui:the app's dialogs and menus
ui:buttons seen and read
-->
