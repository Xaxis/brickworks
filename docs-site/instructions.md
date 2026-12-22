---
tools: edit_steps, booklet_layout
ai: Build steps, the timeline, and the booklet laid out from them as a set's is, saved as PDF or PNG pages. An assistant edits steps with edit_steps and reads the booklet's pages with booklet_layout. How a step is printed, the paper, the cover and pages laid out by hand are on the page about the booklet's layout.
rules:
  - A step's turn is saved as LDraw's 0 ROTSTEP, which LPub, LDCad and Studio read.
  - A model from Studio, LDCad or LeoCAD keeps its author's own steps.
  - A model saved in Brickworks opens again in the steps it was saved in; Plan steps works them out afresh.
title: Instructions and booklets
nav: Instructions and booklets
description: Build steps, the timeline that plays them, and the booklet of building instructions Brickworks lays out from them, saved as a PDF.
---

Build steps are the order a model goes together in. From them Brickworks lays out building instructions as a set's booklet has them, ready to print or save as a PDF. Steps are in **Build › Build steps** and on the timeline ([[B]]); the booklet is **File › Print instructions…** ([[Ctrl+P]]).

## A booklet in three steps {#quick}

1. As you build, press [[E]] each time a step is done: whatever you put down since the last step becomes one.
2. Press **Booklet** on the tool bar. The page each step is on fills the middle of the window: a cover, each step's picture with the parts it adds in a box, sub-assemblies built in callouts beside the step they go on, and the parts list at the back.
3. Press **Print** at the foot of the Booklet's panel ([[Ctrl+P]]), or **Save as PDF**.

A model from Studio, LDCad or LeoCAD already has its author's steps, so you can go straight to step 2.

From the site too, with nothing open yet: drop the model on [Make building instructions from your model](/instructions-maker), and the studio opens it in a tab of its own with its **Booklet** beside it, with no account. With no model to hand, its **See it with an example** lays a real booklet out right there, a small set's, to page through and save as a PDF; on a phone, a model's **Booklet** is under the studio's **More**.

![A page of a building instructions booklet made by Brickworks.](/img/booklet-720.webp "A booklet page: each step's picture and the parts it adds.")

<!-- covers
ui:the booklet
ui:building instructions from your model page
-->

## Follow the steps on the web {#web}

Every shared model and every set in the LDraw library has its steps on a page of its own, in 3D, with nothing to install and no studio to wait for: add `/steps` to its address (`brickworks.diy/m/<id>/steps`, `brickworks.diy/library/<id>/steps`). Each step shows the model as it stands then, the new parts outlined, and beside it the parts the step adds with their pictures and counts.

- **Back** and **Next**, the step bar, the arrow keys, space, Home and End go from step to step; on a phone, swipe across the parts.
- The step is in the address (`?step=12`), so a link opens at it, and the page remembers where you were on this device.
- **Build it in the studio** opens the studio at the step you are on. A shared model's steps are the studio's own, so step 12 there is step 12 here.
- **Print** gives one page a step: the model at that step and the parts it adds.

A set's steps are its author's own, as every LDraw viewer reads them, each sub-assembly built in its own steps before the step that puts it on.

![A set's steps on their own page: the Boutique Hotel at step 12 in 3D, the parts the step adds beside it with their pictures and counts, Build it in the studio and Print under them, and Back, the step bar and Next at the foot.](/docs/img/instructions-steps-page.webp "A model's steps on the web: each step in 3D with the parts it adds.")

<!-- covers
route:a model's or a set's steps on their own page
-->

## Change the steps {#steps}

**Build › Build steps** has every change, and each is one Undo:

| To | Press |
|---|---|
| Close a step: what you put down since becomes one | [[E]] |
| Move the selected parts a step earlier or later | [[Shift+[]], [[Shift+]]] |
| Make a step of the selected parts | [[Shift+N]] |
| Move the selected parts to any step | [[Alt+T]], its number, [[Enter]] |
| Move the step the timeline is on earlier or later | [[Alt+[]], [[Alt+]]] |
| Merge it with the next step | [[Alt+E]] |
| Take the step out, its parts joining the step before | [[Alt+Delete]] |

<!-- covers
ui:build steps
-->

### Any step in one go {#move-to-step}

Under the timeline's slider is a row of the steps, one box a step. A step with a callout, built in several small steps of its own, is one box too: click it to start the step, and while you are in it a short bar for each small step runs along its foot, the one you are on lit, each one to click or drop on. The steps the selected parts are in are marked in yellow: drag that mark onto any other step, however far, and the parts go there. The booklet follows.

With LDCad's keys, [[Page Up]] and [[Page Down]] go to the next and previous step while the timeline is up; with Studio's, [[Ctrl+D]] and [[Ctrl+A]] move the selected parts a step later and earlier, as Studio's step editor does.

<!-- covers
ui:any step in one go
-->

## The timeline {#timeline}

![The timeline under the model: one strip, the steps along it a tick each with the step showing marked and the thumb where the build is, Step 1 of 16 and the bricks so far, and one row under it: Start, Back, Play, Next and End, the speed, the find, then Edit steps and Done.](/docs/img/instructions-timeline.webp "Build › Timeline (B): one strip under the model.")

[[B]] (**Build › Timeline**, or **Steps** on the tool bar) opens the timeline under the model: the build from an empty baseplate to the finished model. It opens at step 1, or, for a model you left partway through, at the step you left it at: the app remembers that on this device and never writes it into the model's file.

It is one strip. Along its top are the steps, a tick where each begins, the step showing marked and the build so far filled in; click a step to go to it, or drag along the strip to build or take it apart a brick at a time. At its end it says where you are, **Step 3 of 12 · 14 of 61 parts**; point at it for the parts the step adds. Under it is one row:

- **Start** and **End** ([[Home]], [[End]]) go to the empty baseplate and the finished model; **Back** and **Next** ([[Left]], [[Right]]) a step at a time. At the last step **Next** and **End** are greyed out, as **Back** and **Start** are at the empty baseplate.
- **Play** ([[Space]]) builds it, and is **Pause** while it plays.
- The speed, **1x**, chooses how fast it plays, and has **Play backwards**, which takes it apart.
- The find, **Find a step by part or colour**: see [Find a step](#find-step).
- **Edit steps** changes the steps: see below. **Done** puts the timeline away.

The chevron at the strip's top right folds it to a thin bar of the step it is on, and the same chevron, in the same place, brings it back. Following someone else's steps, a set's or a shared model's, you get a shorter bar: see [Following the steps](#following).

### Editing the steps {#edit-steps}

![Edit steps on: the strip's right holds New step, Merge with next, Move to step… and Delete step, its … open on Step earlier, Step later, Name the step…, Plan steps and the order, and Done.](/docs/img/instructions-edit-steps.webp "Edit steps: the step edits on the strip, the rest in its ….")

**Edit steps** turns the strip into the step editor until you press **Done**. On its right are the edits you use most, on the step the timeline is on and the parts you have selected:

- **New step** puts the selected parts in a step of their own after the one showing. With nothing selected, the next part you put down starts a new step after the last, as [[E]] does with the timeline open.
- **Merge with next** makes this step and the next one.
- **Move to step…** puts the selected parts in any step, its number typed; or drag the yellow mark under the steps the selected parts are in onto any other step.
- **Delete step** takes the step out; its parts join the step before, and no part is taken off.

The **…** beside them has the rest: **Step earlier** and **Step later**, **Name the step…**, **Plan steps**, which works the steps out again from the model as it is, and the **Order** the timeline plays: **Build order**, the way you would put it together; **As made**, the order the parts were placed in; **History**, every change; or **Author's steps**. Each edit is one Undo, and each is also in **Build › Build steps** and on a step's right-click menu, with its key. Where the strip is narrow the edits show their pictures alone; point at one for its name.

How each step is printed in the booklet is the **Booklet**'s, on the tool bar: see [Booklet layout](/docs/booklet-layout#booklet-by-hand).

<!-- covers
ui:build animation
-->

### Editing at a step {#edit-at-step}

While the timeline shows a step, what you change is what you see, as in Studio and LDCad. A click, a box or a tap takes only parts that are on the model at this step, never one of a later step. A sub-assembly, taken whole by a click, is the parts of it on so far: the line along the top says so, "House selected, 56 of its 149 parts on at this step". A colour, **Delete**, a move, a turn, **Mirror**, **Replace**, **Cut** and **Copy**, and a new sub-assembly then change those parts alone. The parts of later steps stay as they are, and each change is one Undo. A step back lets go of the selected parts it takes off; a step on, or **Done**, puts them back.

**Select all** at a step takes the parts on so far, and says how many in later steps it left out. Press it again to take every step: the timeline goes to its end, the whole model on show, and everything is selected. **Find and replace** leaves out parts of later steps too, and counts them. Go to the timeline's last step, or put it away with **Done**, to change the whole model.

An assistant works the same way. A change it asks for to a part of a later step is refused before anything changes, the parts named, unless it says `all_steps`. It should only say that when you have asked for the whole model.

<!-- covers
ui:edit at a step
-->

### On a phone {#timeline-phone}

![The timeline on a phone, 390 pixels across: the car built to its first step, and along the foot the row of steps, the step's parts as pictures with how many of each, and one row of Back, the step's number, Next (the one blue button), Parts and More.](/docs/img/instructions-timeline-phone.webp "On a phone: one row a thumb works, the rest in More.")

On a phone, held either way, the timeline is one row a thumb can work: **Back**, the step's number, **Next**, **Parts** and **More**, each a fingertip. A tablet keeps the computer's bar.

- **Swipe** along the bar to turn the page: to the left for the next step, to the right for the one before.
- Tap the step's number, **Step 12 of 35**, for every step at once, and tap the one to go to. At the last step **Next** is grey and the number says **Done**.
- **Parts** shows the parts the step adds as pictures, with how many of each beside them. Tap it again to give the model the room.
- **More** has the rest: the slider, **Play**, **Start** and **End**, the order, **Find…**, **Instructions**, **Done**, the step edits and the **Booklet** row.
- Put the steps away to build and open them again, and they come back to the step you left.

On a phone held on its side the five share their line with the row of steps where there is room, and the step's parts show only once you tap **Parts**; where the line is too short, **Parts** is in **More**.

<!-- covers
ui:the steps bar on a phone
-->

### Following the steps {#following}

![Following a set's steps: House with Car built to its fifth step, and under it the row of steps, one box a step, then Back, Step 5 of 11, Next, the parts the step adds as pictures with how many of each, Edit steps and Done.](/docs/img/instructions-follow.webp "Build it on a set: what a builder needs, the author's tools one press away.")

Building someone else's model, a set's **Build it**, a set or a gallery model opened as your own version, or a shared model in the viewer, the timeline is what a builder needs:

- **Back** and **Next** ([[Left]], [[Right]]) a step at a time, with **Step 5 of 11** between them.
- The parts the step adds, as pictures with how many of each. Point at one for its name; a screen reader reads them all.
- The row of steps above, one box a step: click one to go there. Under it, only what the pictures cannot say: the step's name, which small step of a callout you are on ("Car, 3 of 6"), "then put it on", and a part to hold in place.
- **Done** puts the timeline away.

**Edit steps** shows the author's strip with its step edits on ([**Editing the steps**](#edit-steps)); its **Done** brings this bar back. In the viewer, where the steps are not yours to change, **More** shows the strip without them: Start, Play and End, the speed and **Find a step**. Brickworks keeps your choice for the next model you follow; a model of your own opens on the strip at rest. Every key works either way, and an edit made under Edit steps is undone with [[Ctrl+Z]] as any other.

On a phone the bar stays the [row of five](#timeline-phone), the rest in **More**.

<!-- covers
ui:a follower's bar
-->

### The author's steps {#authors-steps}

A model made in Studio, LDCad or LeoCAD keeps its author's own steps: the timeline opens in **Author's steps**, and the booklet follows them. The steps you make with [[E]] are your model's author's steps too.

<!-- covers
ui:the author's steps
-->

### The steps you saved {#saved-steps}

A model you save comes back in the steps it was saved in. As you build, Brickworks works the steps out for you, and Save writes them into the file as LDraw's `0 STEP` lines, which LPub, LDCad and Studio read too. Open the model again and those are its steps: the timeline opens in **Author's steps**, and the booklet you printed or shared is the one you get back. Nothing more is written into the file to say so.

From then on, an edit changes only the steps it touches:

- A part you put down goes in the step of the part it rests on. One on the floor, or held only from the side, goes in a new last step.
- A part you put on one you put down since you opened the model goes in that one's step until the step holds as many parts as Brickworks puts in a step of a model that size (4 under 150 parts, 6 under 500, 8 from then on). The next starts a new step after the last, so ten bricks stacked one at a time are two steps or more, never one that grows each session. A part put on what the file built goes in that part's step however many are there, as a detail goes with the wall it is on.
- A part you move keeps its step, unless everything it now rests on comes later: then it goes in that step. That holds however you move it: dragged, nudged with the arrow keys, typed, turned or by an assistant. Several moved together are followed from the bottom up, each after what it rests on.
- A part you take off leaves its step, and a step left empty is gone.

Change a step yourself (**Earlier**, **Merge with next**, a part moved to another step) and the steps are yours, as an author's are. To have Brickworks work the steps out again from the model as it is, choose **Plan steps** in **Edit steps**' **…** on the timeline: it is one Undo. A step you gave a name, notes or a page of its own keeps them on the step most of its parts go to. Where two such steps' parts come to share one step, only one name and page can stand there: **Plan steps** says how many before it changes anything, and keeps both steps' notes. An assistant asks for the same with edit_steps' plan, and is told the same after. While you hold parts you picked up, the steps wait: put them down, or press Escape, first. A Brickworks file with no steps in it, such as an older autosave, is worked out afresh when it opens.

### A step's name {#step-name}

A step can have a name, as in Studio: **Name…** at the top of the **Booklet**'s panel, **Name the step…** in **Edit steps**' **…**, or **Build › Build steps › Name the step…** ([[Shift+F2]]), names the step the timeline is on, "Build the cockpit". The timeline says it after the step's number, **Build it** under the number, and the booklet beside the number on its page. Clear the words to take it off. A name is up to 80 letters as you see them: an emoji or a letter with its accents counts once, and a letter keeps at most four accents. A name of only characters that show nothing (zero-width spaces, joiners, direction marks) is refused, and the dialog says why. Each is one Undo, and the name is saved with the step in the model's file. A sub-model placed more than once is built in one set of steps, so a name given to one copy's step names that step in every copy, and Brickworks says so. A step that only puts on sub-models built where they stand has no step of its own: its name is said before the name of the first step built in it, "Both wings on · Wing plate". An assistant names a step with edit_steps, a callout's step too.

<!-- covers
ui:a step's name
-->

### Find a step {#find-step}

Looking for the step that puts on the red 1 x 1 plate? Type it into the find on the timeline's row, after the speed: a part's number (**3024**), its name (**plate 1 x 1**, or **1x1 plate**), a colour (**red**) or both (**red 3024**). As you type, it lists every step that places one, with how many where it is more than one ("7 ×2"), and marks those steps along the top of the strip's steps. Click one to go there; [[Enter]] goes to each in turn, and [[Shift+Enter]] back. [[Escape]] clears it, and **Done** takes it away with the timeline.

A part in a sub-model is found in the sub-model's own steps, the step that builds it, with every copy counted: "14 · Support Vehicle - Hose ×48" is step 14, built 48 times. When no step places what you typed, it says so, and where the model has the part in another colour, which: "No step places “blue 3024”: the model has it in 4 other colours". On a phone or a tablet, **Find…** opens it above the keyboard. An assistant finds the same steps with edit_steps' find.

<!-- covers
ui:find a step by what it places
-->

## The booklet {#booklet}

**Print** at the foot of the **Booklet**'s panel (the tool bar's **Booklet**), or **File › Print instructions…** ([[Ctrl+P]]), lays the booklet out from the steps and opens it at once in a tab of its own: the cover first, then each page as it is drawn, so you can read the first steps while the last are drawn. Once it is whole, your browser's print opens over it. Brickworks keeps working meanwhile: it draws the pages in the moments you are not doing something, so a key or a click is answered at once. If your browser blocks the tab, the booklet is drawn inside Brickworks and printed from there. **Save as PDF** beside it saves the same pages as a PDF. In the desktop app both first ask where to save it, a PDF first: name it `.pdf` and the PDF is written there and opens in your PDF reader; choose **Web page** as the type and the booklet opens in your browser, to print or save as a PDF there.

Where a step is seen from a side turned 60° or more from the step before, its number has the turn sign under it, as a set's booklet has; where the model is turned over, to build on its underside, the flip sign: a level line with one ring round it. Both are put in for you, and a sign you do not want is taken off its page in the page editor ([Booklet layout](/docs/booklet-layout)).

The parts list at the back has every part of the model, by colour and then by size, each with how many and the number to order it by: its LEGO® element number, or, for a printed part with none known, BrickLink's number for it ("BL 973pb0538"). Its first page says how many lots and pieces there are, to count a bag of parts against.

A big model's booklet takes a while to draw. Open another model, or change this one, before it is done and it stops: nothing is written, and the status bar says **Instructions stopped: the model changed**. Press it again for the model as it is now.

To change how a step is printed, the paper, the cover or the layout of a page, see [Booklet layout](/docs/booklet-layout).

## Save it as a PDF or pictures {#save}

At the foot of the Booklet's panel, and under its **More**:

- **Print** prints it.
- **Save as PDF** saves it as one PDF, its type in the file, so it reads and prints the same on any computer. Its words are words, so a reader can find and copy a step number or a part's element number.
- **Save pages as PNG** (under **More**) saves a .zip of a picture a page, at 300 dots an inch.
- **Save as a web page** (under **More**) saves it as one long page, or a page a step; **Open in a new tab** shows it in a tab of its own to read on screen.
- **Seller's pack for Rebrickable…** (under **More**) saves one .zip of what selling the instructions on Rebrickable asks for, in one press: the booklet as a PDF, its cover as a picture (a PNG at 150 dots an inch), and the parts list Rebrickable's import reads (`Part,Color,Quantity`). Where there is something to look at before you upload the list, a `_check.txt` beside them names it: a part left off it, a part listed in the nearest colour still made, or a printed part LDraw records no Rebrickable number for, to match by hand when Rebrickable's import asks.

The booklet's own page is 269 x 199 mm on its side, which fits A4 and US Letter turned on their side with a margin to spare, so one PDF prints on both.

The PDF prints Latin, Cyrillic, Greek, Hebrew and Arabic letters as you typed them, and emoji in outline. A letter no font here has (Japanese, on the web) prints as **?**, and the message after the save names those letters; the booklet's page and its PNG pages show them as typed.

<!-- covers
ui:the booklet as a PDF and as PNG pages
ui:the seller's booklet and pack
-->

## On the website {#web}

A shared model's page has its booklet and **Build it**, the step player: see [A model's page](/docs/model-pages#build-it). Its last step posts a photo of what you built on the model's page: [Show your build](/docs/model-pages#show-your-build).
