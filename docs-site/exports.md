---
tools: export_model, parts_list
ai: Every file Brickworks writes but renders: LDraw, Studio, 3D models, a picture, BrickLink, Rebrickable and LEGO® Pick a Brick parts lists, and all models as a .zip. An assistant exports with export_model and lists the parts with parts_list; renders are on the Render page.
rules:
  - A render, a Studio file, a picture and the instructions answer with a job number; follow it with job.
  - On the desktop an export asks where to save; in a browser it downloads.
  - export_model format=pickabrick names the parts with no LEGO® element number in its answer; tell the person, they buy those elsewhere.
  - A BrickLink wanted list takes condition (new, used, any), wanted_list (an ID) and notify; nothing is uploaded, the person uploads the file.
  - export_model format=ldraw submodels=true writes every sub-model as a file of its own in one .zip; submodel= writes just the one, named as the model tree names it.
  - export_model format=pdf writes the booklet as the PDF the Instructions window prints, says whether every letter printed and shows the cover as the PDF prints it; it is a job, like instructions.
  - An STL's or a 3MF's answer says whether each object is a closed solid, as a slicer needs it, and names any part that is not: tell the person what it says, never guess.
  - An export or a render the session makes never writes over a file: one of that name already there is kept, and the new one takes the next free name (pods_2.3mf), which the answer gives.
  - Building together live, sharing a link, importing a file from the person's computer and comments pinned to parts are the person's own (File › Build together…, File › Share…, File › Import, File › Comments…): send them there, never say it cannot be done.
title: Exports
nav: Exports
description: Save the model as a file for another program, a 3D printer or a shop: LDraw, Studio, 3D models, a picture and parts lists.
---

**File › Export** writes the model, or its parts list, as a file for another program, a 3D printer or a shop. In a browser each downloads; in the desktop app each asks where to save it. What your assistant exports goes into your Downloads folder without asking, and never over a file you have: with `pods.3mf` there, the next is `pods_2.3mf`. For a picture worth keeping, a turntable or a video of the build, see [Render](/docs/render).

| Export | What it is for |
|---|---|
| LDraw model (`.ldr`, or `.mpd` with its sub-models) | The open format: LDCad, LeoCAD, Studio and every LDraw tool read it |
| Each sub-model as its own file (`.zip`) | Every sub-model as an LDraw file of its own, to build or share apart |
| BrickLink Studio model (`.io`) | Meant for Studio, with its steps; nobody has opened one in Studio yet to check, so LDraw is the surer way there |
| 3D model (`.glb`, `.gltf`, `.obj`, `.stl`, `.3mf`) | Blender, AR, a 3D printer, one printing in colour |
| Picture of the model (`.png`) | The model alone, 2400 x 1600, with nothing behind it |
| Instructions… | The building instructions, to print or save as a PDF: see [Instructions](/docs/instructions#booklet) |
| BrickLink wanted list (`.xml`) | Buy the parts on BrickLink |
| Rebrickable parts list (`.csv`) | Buy the parts, or check them against your sets on Rebrickable |
| LEGO® Pick a Brick list (`.csv`), [[Alt+L]] | Buy the parts new from LEGO® Pick a Brick, by their element numbers |
| All my models (`.zip`) | Every model saved here, as LDraw files: see [Keep a copy of everything](/docs/saving-and-files#backup) |

<!-- covers
ui:save as a studio model
ui:picture of the model
-->

## Each sub-model on its own {#submodels}

Right-click a sub-model in the model tree, or hold a finger on it, and choose **Export “its name” as its own file…**. It is written as an LDraw file of its own, with its own sub-models and its steps, so it opens alone in any LDraw tool: a ship's wing, a castle's gatehouse. **Export each sub-model (.zip)…**, on any row, or **File › Export › Each sub-model as its own file (.zip)** writes every sub-model so, each once, in one `.zip`.

Each file holds the same lines the whole model's LDraw file has for that sub-model, so nothing in it is moved, renamed or rounded. A sub-model you built inside its model's steps, as the castle's towers are, gets a step for each step of the model it is in. A file is named after its sub-model, kept to what Windows, macOS and Linux all take as a file name.

<!-- covers
ui:each sub-model as its own file
-->

## Buy the parts {#shop-lists}

The parts list ([[P]], or **Build › Parts list**) counts every part by colour, and its **Buy or export** menu writes it for a shop or a spreadsheet: **Parts list (.csv)**, **BrickLink wanted list (.xml)**, **Rebrickable parts list (.csv)** and **LEGO® Pick a Brick list (.csv)**. **File › Export** has the same four by the same names, and What do I need? the same menu for what is short. The BrickLink and Rebrickable lists group the parts by lot, the way shops sell them. With [your collection](/docs/collection) set up, what you own is taken off first. The parts list's menu also has **Add to a BrickLink wanted list**, which copies the list and opens BrickLink's upload page in one press, and **Brick Owl wishlist (.xml)**; with your own BrickLink keys it prices every lot: see [What it costs](/docs/collection#prices).

On the site, a shared model's and a set's **Parts** tab buys them the same way, with no account: **Add to a BrickLink wanted list** first, **Brick Owl wishlist** beside it, and the files under **More lists** (see [A model's page](/docs/model-pages#parts)).

**LEGO® Pick a Brick** ([[Alt+L]]) writes the list LEGO® Pick a Brick uploads: each part's LEGO® element number and how many. Its upload takes 400 lines a file and 999 of an element, so a bigger model comes as several files (in a browser, one .zip of them). A part with no element number known (a few prints, old moulds, parts you made) is left off, and Brickworks names it, to buy elsewhere.

From the site too, with nothing open yet: drop the model on [Get the parts list to buy your model](/parts-list), and the studio opens it in a tab of its own with its parts list over it, with no account.

<!-- covers
ui:parts lists for shops
ui:a parts list to buy page
-->

### What the BrickLink list asks for {#bricklink}

**BrickLink wanted list choices…**, the row after the wanted list in the parts list's **Buy or export**, sets what the wanted list asks of each part, as BrickLink's upload reads it:

- **Condition**: new or used, new only, or used only.
- **Wanted list**: empty for your main list; for another, the number after `wantedMoreID=` in its address on BrickLink.
- **Email me when one is listed for sale.**

**Save the list** writes it so, and the parts list and **File › Export** go on writing it so until you change it. Nothing is uploaded: upload the file on BrickLink under **Wanted › Upload**.

## 3D models {#3d}

![The 3D model dialog: the model as a 3D file at its real size, for Blender or another 3D program, AR or a 3D printer; GLB (.glb) chosen from the list of formats, with a line on what a GLB file holds and opens in; Cancel and Export.](/docs/img/exports-3d.webp "File › Export › 3D model…, with GLB chosen: the list also has glTF, OBJ, STL and 3MF.")

**File › Export › 3D model…** writes the model at its real size, each part with its real shape:

- **GLB** or **glTF**, in its colours, for Blender, three.js and AR viewers. A part shape is kept once however often it is used, so any model fits.
- **OBJ**, with an `.mtl` of its colours.
- **STL**, one mesh in millimetres, for a slicer. Its parts are LDraw's surfaces as they are drawn, which meet without sharing edges, so the status bar says how many are not closed solids: your slicer repairs them as it loads them.
- **3MF**, to print in colour: an object for each colour, so your slicer gives each its own filament. When it asks, load it as one object of several parts. It is in millimetres, standing on the bed. Every part is closed into a solid, and the status bar says each object is one, with nothing for a slicer to repair, or names any part that is not.

A part moulded in two colours goes to both, and a printed pattern is painted on its part for a slicer that reads a triangle's colour. The parts are LDraw's shapes at their exact size, not loosened for a printer, so printed parts may fit real bricks tightly.

<!-- covers
ui:3d model export
-->

## Booklets {#booklets}

The building instructions save as a PDF or as PNG pages: see [Instructions and booklets](/docs/instructions#save).
