---
panels: ControlsDialog#settings
ai: The window's six fixed zones (the app bar with the menus, the model as a tab, Find a command, Undo, Redo, Simple | Full, Share, the notices' bell and Account; the tool bar under it with the tools, Snap and Turn, and Steps, Stability, Booklet and Render; the left panel with Parts, Model and Steps; the model with only the view cube over it; the inspector down the right; the status line), Properties, the keys sheet, your own keys, and every setting. Exact positions and hinge angles are typed in the inspector (View, Properties); in_view reads the model's size and weight as the status bar says them.
rules:
  - Settings (,) and the keys sheet (F1, Help › Keys and controls) are two dialogs; the keys sheet keeps the rows that say what is typed into its box.
  - The inspector takes X and Z in studs and Y in plates, Rotation in degrees, and on a joint its Hinge angle in degrees off square.
title: Panels, layout and settings
nav: Panels and settings
description: The window's six zones, the tool bar and status line, the inspector, and every setting.
---

This page is a map of the window, what Properties holds, and every setting. Settings is **Tools › Settings…** ([[Ctrl+,]]); every key is on the keys sheet, **Help › Keys and controls** ([[F1]]).

## The window {#window}

![The Brickworks window with a part of the red car selected, six zones outlined and numbered: the app bar, the tool bar, the left panel with Parts, Model and Steps, the view cube over the model, the inspector down the right, and the status bar.](/docs/img/panels-window.webp "The window: 1 app bar, 2 tool bar, 3 Parts, Model and Steps, 4 view cube, 5 inspector, 6 status bar.")

The window keeps six zones in fixed places, as every CAD program does: nothing floats over the model but the view cube.

1. **App bar**: the Brickworks mark and the menus, your model as a tab (a dot while it has changes not saved; × closes it and + starts another, each asking first as **File › New** does), **Find a command**, Undo and Redo, **Simple | Full**, **Share**, the **bell** and **Account**. The bell lists what the app has to tell you that is not the answer to what you just did (a model opened, the tour, a model kept from last time, an update), each with its one action; it has a yellow dot while one is new. Signed in, it also counts what is new in your feed, with a line in its list that opens the feed: news has this one place, and **Account** shows only your face. In a narrower window the bar gives way a step at a time, so it always stays on one line: under 1200 wide the search says **Search** and the History's chevron goes (hold Undo or Redo, or right-click one, for the History); then the search shows its picture alone, **Simple | Full** becomes one button saying the mode you are in, **Share** shows its picture, and under 900 the menus fold into one **Menu**. A larger Interface size or longer words take the next step sooner.
2. **Tool bar**: one slim row of pictures, in groups with a thin line between them: Select, Place, Wall, Roof, Move, Rotate, Hinge and Connect; Paint, Clone, Hide and Delete; **Snap** and **Turn**, each showing what it is set to (click to choose); and at its right end **Steps**, **Stability**, **Booklet** and **Render**, each with its name beside its picture. Rest the pointer on a tool for its name and key (*Select V*) and what it does. The tool in use is raised, with a yellow line under it. Under 1200 wide **Steps**, **Stability**, **Booklet** and **Render** show their pictures alone. Narrower still, **Snap** and **Turn** show their pictures alone (what each is set to is in its tooltip and on the status line), then **Wall** and **Roof** move into **More** (**⋯**) at the bar's right end, its menu under it, and then the groups after the tools follow them there: first **Steps**, **Stability**, **Booklet** and **Render**, then **Paint**, **Clone**, **Hide** and **Delete**, then **Snap** and **Turn**, each with its choices. Nothing is ever cut off. Every button is the same command as its menu row and its key, under the same name.
3. **Left panel**, with three tabs: **Parts** (the search, the kinds of part, big pictures three across: drag one into the model, or click it to hold it; the part in hand's colours at its foot), **Model** (the [model tree](#model-tree): sub-assemblies and the parts in each, by kind) and **Steps** (a row for each step with its picture as the booklet draws it and its parts with how many of each, the rows in sight drawn first and the rest as you scroll to them, a brick's outline where a picture is still coming: click one to see the model at that step on the timeline; the step the timeline shows is lit, and the list follows it as it plays).
4. **View cube** ([The view](/docs/the-view#view-cube)), the only thing over the model.
5. **Inspector**, down the right, always there. With nothing selected it says how many parts the model has, its size, its weight and whether it stands, and for a model from the LDraw library or the gallery its **Credit**: who made it and its licence, with a link to its page. With a part selected: its picture, name, number and size; its colour, with a row of the colours it was made in (click one to paint it) and **All** for every colour; X, Y and Z, then Turn, Tilt and Roll, to type; its step, with − and + to move it a step earlier or later; a note (type it and press Enter to pin it to the part); then **Clone**, **Hide** and **Delete**, and the model's facts under them. With several selected: how many; their colour, or how many colours they are in (rest on it for their names), and a click on a colour paints them all; their size together; and the same three buttons. Where what is selected hangs from a hinge, its **Hinge** row says the angle and takes a typed one; with two parts selected, **Meet** ([Properties](#properties)).
6. **Status line**: on the left what you just did for a few seconds, else what the tool in use does; on the right how many parts, whether it stands and its weight, where a part in hand would go, and the snap and turn step. In a narrow window the fields give way, the least wanted first.

In **Simple** the frame is the same: the tool bar holds Turn, Clone, Delete and Fit, the left panel holds Simple's colours and parts, and there is no inspector. On a phone the model has the screen between a top bar (your model's name, Undo, Redo, Fit and **Share**) and a row along the foot (Parts, Colour, Move, Rotate, Delete and More); hold a finger on a part for its own sheet.

Drag the inner edge of the left panel or of the inspector to make it wider or narrower; the width is kept for next time. Rest on a control for its tooltip; it never blocks a click. A long job shows a bar at the foot with **Cancel**. To ask what any control does, use [What's This?](/docs/accessibility#whats-this).

<!-- covers
ui:the studio frame
ui:the frame folds in a narrow window
ui:the model as a tab
ui:the tool bar
ui:the left panel
ui:the inspector
ui:the selection card
ui:columns sized by a drag
ui:status bar
ui:one command registry
ui:controls panel and hint
ui:tooltips let clicks through
ui:what the app is busy with
-->

## Size and weight {#size}

The status bar says how many parts the model has, whether it stands, its weight, and its size in studs, plates and centimetres, as "61 parts · stands up · 52 g · 4.5 × 10.8 studs, 15 plates high · 3.60 × 8.64 × 4.96 cm". The baseplate is left out. Select some parts and it says their size instead. With a part in hand it says where a click would put it: "x 3, z 1 studs · 6 plates up".

<!-- covers
ui:model size and weight
-->

## Folding the panels {#panels}

![The window with every side panel folded: a slim rail down the left edge with the pictures of Parts, Model and Steps, a slim rail down the right edge with the inspector's, and the model across the whole width between them.](/docs/img/panels-folded.webp "Focus the model (Ctrl+\): each side panel folded to its rail.")

Every side panel folds to its own edge the same way. The chevron at the outer corner of its head (‹ on the left panel, › on the inspector and the assistant) folds it to a slim **rail**, and the model takes the room at once. The rail shows the panel's tabs as pictures: click one to bring the panel back on that tab, or the chevron at the rail's foot to bring it back as it was.

- **Left panel**: [[Ctrl+[]], or **View › Panels › Left panel**. Its rail shows Parts, Model and Steps.
- **Right panel** (the inspector, or the assistant): [[Ctrl+]]], or **View › Panels › Right panel**.
- **A tool's panel** (Simulate, Motions, Stress, Comments and the rest) is a tab of the right-hand column beside the **Inspector**, its name and **×** on the tab, so the model keeps its room and the parts stay open. It folds with the column: its picture waits on the right rail and the tool keeps working; click the picture to bring it back. The **Inspector** tab shows what is selected while the tool goes on. The Booklet keeps its own column beside the page.
- **The timeline** folds down to a thin bar that says the step it is on ("Step 3 of 12"); click the bar to bring it back.
- **Focus the model**, [[Ctrl+\]], folds every panel at once; press it again and each comes back as it was. [[Tab]] never folds a panel: it moves the keys from control to control ([The keyboard alone](/docs/accessibility#keyboard)).

**View › Panels** ticks the panels that are open. What you fold is remembered for next time. In a window about 1,350 pixels wide or more both side panels show beside the model; narrower, they take turns: opening one folds the other to its rail. Simple's panel folds the same way. On a phone the panels are sheets that rise from the foot, and nothing folds.

In a narrow window the bars fold in a fixed order so nothing leaves the window or covers another control: the tools lose their words, Find a command becomes its picture, Simple | Full becomes one control, Share becomes its picture, the menus gather into one **Menu**, Snap and Turn keep only their pictures, and below about 800 pixels the left panel waits on its rail. The model keeps most of the width at every size.

Inside a panel, fold a section by its header, and drag the bar between two to share the room.

Panels that open over the model (the keys sheet, Render, the parts list) stack like windows: the last opened is in front, and a click or its key brings one forward.

<!-- covers
ui:side panels fold to their edge
ui:docked panels
ui:remembered layout
ui:the panel asked for last in front
-->

## The model tree {#model-tree}

The model tree lists the model's sub-assemblies and sections by name, one inside another, and the model's own loose parts, a row for each kind of part: its picture, its name and how many. How many stands in a column of its own, always whole. A name too long for its row keeps what tells the part apart: "with" goes first, then the words before the size, then the middle ("Brick 1×1 … 1 Side"); rest on the row for its whole name. Double-click a sub-assembly to edit inside it, and its parts are listed the same way. Click a row to select what it stands for. Rows whose parts are selected, here or in the model, are lit: fully when all of them are, fainter when some are. Point at a row for its eye, to hide it, and its lock, to lock it, the model's own row too; a hidden row keeps its eye and a locked row its lock. On a touch screen every row shows both. Rename a sub-assembly in place with [[F2]]. An empty model's tab says how to begin; with the tab closed, the status line says it.

Drag one onto another to put it inside that one, or onto **Model** to bring it back to the top. The row it would go into is outlined as you carry it, and none is where it cannot go (into itself, where it already is, or into what is inside it). Hold it at the tree's top or bottom edge to scroll to a row out of sight. Each drop is one step of **Undo**. A suggested section dragged onto another merges them. On a phone or a tablet, hold the row a moment, then drag it: a finger that moves at once scrolls the tree. A model shared to look at, or one still opening, takes no drop.

<!-- covers
ui:model tree
-->

## Properties {#properties}

Properties are the inspector down the right; **View › Properties** brings it in where the window has it folded. Select a part and it says what it is the moment you click it, however big the model: its picture, name, number, size and colour. Type its **Position**, X and Z in studs and Y in plates, and its **Rotation** about each axis in degrees, or drag on an axis's letter. On a hinge, a pin, an axle or a clip, **Hinge** says how far it stands swung about that joint, in degrees off square: type an angle and Enter, and it swings there, one step to undo, or drag on its θ to swing it by the turn step. With two parts selected, **Meet** beside it swings every hinge between them so they meet ([Meet on hinges](/docs/joints-and-mechanisms#meet)). With nothing selected it holds the model's parts, size, weight and whether it stands, and the credit of a model someone else made (*LDraw model by* its modeller, its licence, and **Its LDraw page**).

The old parts bin had the same fields under it while Properties was folded; the parts browser does not.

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

![Settings open on General: Language, New models start on and Say when a long job is done, with its other parts down the side: Navigation, Look, Sound and touch, Assistant and Updates.](/docs/img/panels-settings.webp "Tools › Settings… (,) in the desktop app, one part at a time; a browser has no Graphics or Updates.")

Settings lists its sections down the left and shows one section's settings beside them; on a phone the list comes first and a section opens over it, with **Settings** at its top to go back. Each setting is one row, its name on the left and its choice or switch on the right; rest the pointer on one to read what it does. **Escape** or the **×** closes it, as every panel over the model closes.

- **General**: **Language** (English, Deutsch, Français or Español; parts and colours keep their names, and a link can choose one: brickworks.diy/app?lang=de), **New models start on** and **Baseplate colour** (the floor a new model gets), and **Say when a long job is done** (a design, a Best render, the render queue or a build video that finishes while you are elsewhere says so; a browser asks first whether it may notify you). From the Linux AppImage or .tar.xz, **Add to apps menu** puts Brickworks in your desktop's apps menu, opening your model files and brickworks links ([Linux](/docs/web-and-desktop)).
- **Navigation**: **Navigate like** Studio, Blender or Mecabricks ([The view](/docs/the-view#presets)), **Keys like** (above), **Invert zoom direction**, and **Keys and controls…**, the keys sheet.
- **Appearance**: **Theme**, **System**, **Light** or **Dark** (System follows your computer as it changes; in a browser it is the same choice as the site's, so choosing on either changes both), **Interface size**, 85 to 150%, and **Reduce motion** ([Accessibility](/docs/accessibility)). The desktop app adds **Graphics**. **View › Theme** and "theme" in **Find a command** choose the same three.
- **Sound and touch**: what building sounds and feels like ([below](#sound)).
- **Assistant**: **Show the assistant**, off until you turn it on: off, you build by hand only ([Connect your AI](/docs/connect#assistant-on)). In a browser it is the same choice as the site's. While it is on, **AI: Claude…** chooses who designs ([Another AI on your own key](/docs/ai#other-ais)).
- **Updates**: the app's **Version**, and **What's new**, the [changelog](/changelog). The desktop app adds **Updates** (Automatic, Ask first or Off, each said in a line under it), **Send crash reports** and **Check for updates** ([The desktop app](/docs/web-and-desktop#desktop)); the web app is always the newest, updated as the page loads.

**Account settings**, at the foot of the list, opens the site's [Settings](/settings): your profile, sign-in, notifications and privacy (in a tab of its own in a browser). The site's Settings links back, and a link can open the app's at a section: brickworks.diy/app?settings=appearance (general, navigation, appearance, sound, assistant or updates).

<!-- covers
ui:interface languages
ui:a long job says when it is done
ui:light and dark theme
-->

## Sound and touch {#sound}

![Settings: Sound and touch: Sound on, Volume at 30%, then What you hear with six switches on: Parts snapping on, Lifting a part, A spot that is taken, Steps of a turn or a hinge, Undo and redo, Saving and a step done.](/docs/img/panels-sound.webp "Settings › Sound and touch: on…, or Sound and touch… in Search commands and parts. A phone adds Buzz as you build.")

Building is heard, quietly, as a real build is: a part snaps on with a click of its own (a plate higher and quicker than a brick, a tile one smooth click, a Technic pin a rasp and a snick, an axle a longer slide, a hinge a dry double click, a tyre a soft thud; trans and chrome ring brighter, a big part lower than a small one, and no two snaps alike). A part lifted, a spot that is taken, each step of a turn or a hinge, undo and redo, a save and a step done each have theirs. Nothing sounds on menus, on hovering or as you type. Every sound is made by Brickworks as it starts, from no recording.

- **Sound** turns it all on or off, and **Volume** sets how loud: quiet out of the box. The speaker at the right end of the status bar does the same in one click (a right click opens this page), and so does **Tools › Sound**.
- **What you hear**: each kind on or off. Turned on, it plays once so you hear it.
- **What you feel** (on a phone or a tablet): **Buzz as you build**, a light tap as a part seats, two as a spot is taken, a tick for each step of a turn. Off while Reduce motion is on, unless you turn it on here.

In a browser the sound begins after your first click or tap, as browsers ask, and a phone's silent switch keeps it quiet; your music is never stopped.

<!-- covers
ui:sound and touch
-->

## The keys sheet {#keys-sheet}

![The keys sheet with turn typed in its box: only the rows that say turn are left, each with its keys and mouse moves drawn, or no key where it has none.](/docs/img/panels-keys.webp "Help › Keys and controls (F1), searched for turn.")

**Help › Keys and controls** ([[F1]]) lists every key and mouse move, drawn as keys and pictures of the mouse. Type in its box and only the rows that say it stay: *turn*, *hinge*, *Ctrl*. [[Esc]] closes it. Every key is also on [Keyboard shortcuts](/docs/shortcuts).

## How the app's dialogs look {#dialogs}

Every dialog, chooser and menu has the panels' dark face, every button is edged so it can be seen, and a question's default button is the strong blue one.

<!-- covers
ui:the app's dialogs and menus
ui:buttons seen and read
-->
