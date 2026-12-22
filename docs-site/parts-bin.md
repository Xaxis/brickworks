---
tools: search_parts, find_parts_like, palettes, edit_palette
ai: Finding parts by words, number, shape or a photo, and the colours they come in. An assistant finds real parts with search_parts, the parts like one (to swap it for) with search_parts like=, or by their look with find_parts_like, never by guessing a part number.
rules:
  - Every part is from the LDraw library; printed parts are found with the word print, stickered ones with sticker.
  - Colours are LDraw colour codes, and a part comes only in colours it was really made in.
  - The person's palettes are theirs, kept for every model: palettes reads them; edit_palette makes one of the open model's parts (bricks=, each in its colour) and sub-assemblies (assembly=, assembly_bricks=) in one call, and place puts a sub-assembly down whole. Ask the person before deleting a palette or taking a sub-assembly out (agreed=true).
title: The parts browser
nav: The parts browser
description: Find any part by name, number, shape or a photo, keep the ones you use, and choose its colour.
---

The parts browser, the **Parts** tab down the left of the studio, is where every part comes from; [[/]] goes straight to its search, opening it if it was put away (**View › Panels › Parts browser** shows or hides it). On a phone it is the **Parts** sheet: see [the parts sheet](/docs/phone#parts).

<!-- covers
ui:parts bin
-->

## Search for a part {#search}

![The parts browser with slope 2 × 2 in its search, how many it found under the chips, and the slopes it found as tiles with their names and numbers.](/docs/img/parts-bin-search.webp "Type what you want: the parts browser finds it by name, number or the words builders use.")

Press [[/]] and type what you want: *2x4 brick*, *slope 45*, *wheel*, *window*, a part number like *3001*, or what is printed on it, with *print*: *control panel print*. Click a part to take it in hand.

- A size alone is a brick: *2x4* lists Brick 2×4 first. A size with a kind lists that kind first: *2x2 tile* is tiles.
- Builders' words work: *SNOT* finds bricks with side studs and brackets, *cheese* the small slopes, *Erling* the headlight brick, *Travis* the brick with studs on four sides, *macaroni* the curved corners, *roof* the plain slopes the LEGO Group calls roof tiles (parts named Roof follow).
- A part's name and number are under its picture. A name too long for its two lines keeps its kind, its size and the words at its end that tell it from the next (*Brick 2×4 … Curved Top*); the whole name is on the tile's tooltip. A count like **+82** on a tile is its prints and other versions, folded under it: the line over the tiles says so (*+110 prints and versions inside*), and the count says it in words when you rest the pointer on it. Press the count, or [[V]], to show them.
- A tile shows the part's shape in its colour, in the same light as its picture, while the picture is still coming.

Every part is from the LDraw library, fetched once and kept.

<!-- covers
lib:part search
lib:mesh fetch
-->

### Find a part from a photo {#photo}

The camera in the search field finds a real part from a photo of it. The photo goes to Brickognize, a service that recognises parts, and the browser says so before the first is sent. Its terms allow personal use only, so photo search is not in Pro's commercial licence.

<!-- covers
ui:find a part from a photo
-->

## Use the chips {#shelves}

![The Parts tab as it opens: the search, the chips under it from All to More…, how many parts it shows, and a grid of part tiles with their names and numbers.](/docs/img/parts-bin-shelves.webp "The parts browser's chips and its parts.")

The chips under the search choose what it shows: **All**, **Recent**, **Favourites**, **Palettes** and **Fits**, then the everyday kinds of part, *Brick*, *Plate*, *Tile* and the rest. **More…** after them opens **Techniques**, **New parts** and every other kind of part with how many it holds: each kind is in one place, on the chips or under **More…**.

- **Recent**: the parts you used last.
- **Favourites**: right-click a part to keep it here.
- **Palettes**: your own named sets of parts and sub-assemblies (below).
- **New parts**: parts first made in the two latest years the catalogue knows, now 2025 and 2026.
- **Techniques**: worked constructions from real sets, a window in a wall, a row of hinged plates, a SNOT wall, each a tile; a click takes one whole into hand.
- **Fits** and **Like this**: what fits the part selected or in hand, and parts like it (below).

Typing narrows what any chip shows.

<!-- covers
ui:recent and favourite parts
ui:techniques in the bin
lib:worked constructions
ui:new parts in the bin
-->

### Keep palettes of your own {#palettes}

![The parts browser with Palettes chosen and the palette Red car open: its name to type over, Add and More on the line under the chips, and the car's parts as tiles, each in its own colour.](/docs/img/parts-bin-palettes.webp "A palette of your own: the car's parts kept in their colours, there in every model.")

A palette is a named set of parts in their colours and whole sub-assemblies, there in every model, as Studio's custom palettes are. **Palettes**, beside **Favourites**, lists yours; **New palette** makes one, its name chosen to type over. Click a palette to open it.

- **Add** keeps the part in hand, the parts selected in the model each in its colour, or the selection as one sub-assembly you name.
- Click a part to take it in hand in its colour, or drag it into the model. Click a sub-assembly to hold it whole; a click in the model puts it down as one assembly of its name.
- **More** takes out the part or sub-assembly you chose last (or press [[Delete]] on it), renames a sub-assembly, or deletes the palette, asked first. Type over the palette's name to rename it; **‹** goes back to every palette.
- **Build › My collection** has **Parts palettes**, **New parts palette** and **Keep the selection in a palette**, which keeps the selected parts in the palette open, or in a new one; [Search commands and parts](/docs/menus#find-a-command) finds each by *palette*.

On a phone they are in the **Parts** sheet, on its chips or under **More…**.

Your Claude can make one, on any screen: ask it to keep the parts of what you built as a palette. It asks before it deletes anything.

<!-- covers
ui:palettes in the parts browser
lib:a session keeps and uses palettes over mcp
-->

## Find what fits, or a part like it {#fits}

Select a part, or take one in hand, and choose **Fits**: the browser lists what fits it, the best first: a beam's pins, a clip's bars, a hinge's other half, then the parts that sit on its studs. Double-click one to put it on the selected part: a pin goes into a beam's hole.

## Like this {#like-this}

**Like this** lists parts of its size and kind first, those real sets use most, then the rest of its size (a 2×4 brick's Plate 2×4 and Tile 2×4), then its kind in other sizes. Click one, or tap it, and every selected part is swapped for it, keeping its place, turn, colour and step. **Edit › Replace…**, or Replace… on a part's right-click menu, opens it for the selection.

## Choose a colour {#colours}

One rule for every colour you press, in the palette, the inspector or **All colours**: with parts selected it paints them, as one step **Undo** takes back; with nothing selected it is the colour for the next part.

![The Parts tab with its colours pulled up over the parts: the colour in use, All colours pressed, the search for a colour, and Brick 2×4's own colours named, each with how many sets it comes in.](/docs/img/parts-bin-colours.webp "Drag the line over the colours up and they become every colour, in the panel.")

The browser's foot names the colour for new parts, over two rows of the twenty colours most built with, black, white, red, yellow and on, always in that order: the inspector's **Colour** row, Simple's colours and the first rows of **All colours** (under **Common**) are the same colours in the same order, and a colour in use that is not among them leads the row. The line over them drags, as the line between any two parts of a panel does: drag it down to one row, further to fold the colours to their name, or up for more rows; double-click it for two rows again, or use its arrow to fold and open them. Drag it higher still and the colours become **All colours** right there, the one colour picker the app has: the **Common** colours first, then the part in hand's own colours, each saying in how many sets it comes in that colour, then the colours you used last under **Recent**, then every colour by kind (**Solid**, **Transparent**, chrome, metallic and pearl, and the rest), each named under its swatch, the one in use ringed. **Older colours too** adds the colours no set has used lately. **All colours** at the foot, or [[Shift+C]], grows them there in one go with the keys in its search; type a name or LDraw number. Click a colour and it is taken, the picker staying; **All colours** again puts the rows back, and so do [[Esc]], a click anywhere outside the colours, and the parts it was opened to paint no longer being selected. The line keeps where you left it for next time (where you drag it, not where **All colours** grows it); with the keys on it, [[Up]] and [[Down]] move it and [[Enter]] folds. The inspector's **All colours** opens the same picker beside it (click a colour and it closes; [[Esc]], its × or a click beside it close it too); the inspector's own line between the selection and the model's facts drags and folds the same way; with several parts selected its **Colour** row says how many colours they are in, their names on its tooltip, and rings none. **Paint the selection** ([[C]]) paints it the colour in hand; when it is that colour already, it opens the same picker beside the selection, and the colour you click there paints it. The **Connect** tool moves a part by its point and leaves the colour and part in hand as they were. Simple's **All colours** and a phone's **Colour** sheet are the same picker. Press [[[]] and [[]]] to step through the colours. A part is drawn in its true colour, transparent and metallic finishes included.
- The part in hand sits at the browser's foot with every colour it comes in, the most used first; click one to build in it.
- Rest the pointer on one of those colours: its tooltip says in how many sets the part comes in it, *3001 comes in it, in 1,011 sets*, or *rare in this colour* in three or fewer, so a piece lost in it is hard to replace. The counts are Rebrickable's set inventories.
- Tick **Only parts made in it** among every colour and the browser lists only the parts real sets have in that colour.

<!-- covers
ui:rare colours in the bin
ui:palette
ui:colour picker
lib:true colour
lib:finishes
-->

## Swap, list and plain parts {#swap}

Double-click any part in the browser to swap what is selected for it, in one undo step. The list button at its top shows a row per part with its number and kind. Printed and stickered versions fold under their part, behind its count.

## Build from a set's parts {#sets}

Type a set's number, *10497-1*, and the line under the search offers to build from it: the browser then lists that set's parts, each in its colour, every tile counting how many are left as you build. **All parts** lets the set go. A set with booklets offers them, and the step followed is on the line, with ‹ and › to turn it. **My collection › Build from** does the same with a set you own, or all your bricks.

## Prints, stickers and made parts {#prints}

**Build › Make › Print on a part…** and **Build › Make › Put a sticker on…** decorate parts, **Build › Make › Sticker sheet** prints the model's stickers to cut out, and **Build › Make › Make a part…** makes one the LEGO Group never made; a part made shows in the browser under its kind. See [Minifigures, prints and made parts](/docs/figures-and-prints).
