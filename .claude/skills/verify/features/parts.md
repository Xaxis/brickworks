# Parts

Finding one of 28,000 parts by the words a builder would type, and getting its
geometry in front of them.

<!-- covers: lib:part search, ui:parts bin, ui:parts browser, cli:partsdock probe, cli:dockfill probe, ui:colour picker, cli:allcolours probe, ui:palette, lib:mesh fetch, cli:fetchparts browser flow, ui:recent and favourite parts, ui:palettes in the parts browser, ui:techniques in the bin, ui:new parts in the bin, cli:binrow probe, ui:rare colours in the bin, cli:rarity probe, ui:find a part from a photo, cli:dialog look probe, cli:picker folder probe, ui:the app's dialogs and menus, ui:where a chooser opens, cli:contrast probe, ui:buttons seen and read, lib:the web's catalogue as columns -->

## Sub-features

- `parts browser` (`src/ui/parts_dock.gd`, `PartsDock`; its theme
  `src/ui/parts_dock_look.gd`; partsdock 2026-12-06): the next studio's left
  dock and the phone's Parts sheet, made by `Main.parts_dock()` and wired to
  the bin's very handlers (`_on_part_chosen`, `_on_part_drag_moved`,
  `_on_part_dropped`, `_on_color_chosen`), so a drag or a click puts down the
  bytes the bin's would. Search first (`PartLibrary.search` through
  `PartsBin._searched`, on a worker where there are threads; Enter takes the
  first, the arrows walk the tiles), a colour named in it ("red 2x4") drawn
  and taken; places All, Recent, Favourites and Fits, never reordered by
  use; the kinds in a strip, the everyday first, More for every one; a
  virtualised grid (a screenful of pooled `PartsDock.Cell`s over 28,000
  parts) or a list; prints and stickered versions folded under their part,
  the count at its corner (`toggle_versions`); every colour from its foot's
  "All N colours" (`colours_wanted(from)`: the colour picker below, a
  phone's Colour sheet). Styled
  by roles alone (Dock, DockHeader, Field, Chip, CardButton, ListRow,
  CountBadge...): themecore's theme once it lands, a stand-in from the same
  tokens until then. Its commands for the registry: `PartsDock.COMMANDS`,
  `run_command` (Search parts, Favourite, Show variants). What the old bin
  had besides (dockfill 2026-12-06): Techniques and New parts under More…
  (`MORE_PLACES`; the constructions as tiles, `_show_techniques`, one held
  whole by a click through `construction_chosen` → `Verbs.hold`); the camera
  in the search field (`_ask_photo`: Brickognize's terms first, "photo
  choose", then `PickImage` → `Brickognize` → `show_guesses`, listed in the
  photo's colour); an element number's colour taken as a colour word's
  (`_without_colour`); the part in hand at the dock's foot (`_show_hand`,
  role DockFoot) with every colour it comes in by `PartLibrary.colour_sets_of`,
  each swatch's tooltip `PartsBin.swatch_tip` ("3001 comes in it, in 1,011
  sets", "rare in this colour"), a press taking it; a made part shown under
  its kind (`show_made`), a person's own kinds (My prints, My stickers,
  Custom) first on the strip once they have any (`PartsDock.LEADING`,
  polish4; check: element_probe "Custom has its own button"); and the colour popover by the swatch about the
  part in hand (`PartsBin.about_part`). Named for checks by the bin's names
  too: "techniques", "technique <name>", "photo search", "photo choose",
  "parts list", "tile picture N", "new parts". `dockfill probe`
  (`src/dev/dockfill_probe.gd`) drives each at 1280 x 860, and at 390 x 844
  with `--phone` mounted as the Parts sheet would be. Building from a set
  shows in the browser too (`set_source`, Main's `_bin`, keeps the set's
  model: `build_from`, its counts, its booklet): a set's number typed is
  offered on the set's line (role DockBanner: "set words", "set count",
  "set build", "all parts back", "booklet <file>", "step back/on/words/
  stop"), the list is the set's parts each in its colour (`_show_set`), a
  tile counting what is left (`set_left`, `PartsBin.count_words`) and taken
  in its colour. A double-click on a tile with parts selected swaps them for
  it (`_double_clicked`: `Verbs.replace`, under Fits `PartFits.put_on`), and
  "Only parts made in it" in the colour popover keeps the list to the colour
  (`_only_made`, `PartsBin._kept_of`). Palettes are the browser's too
  (palettes, 12-22; `palettes in the parts browser` below). Still the bin's
  alone under the studio's frame: the Prints
  toggle (the browser folds prints under their part instead), the sticker
  sheet's button, and a model's own sub-assembly named in the search.
  On a phone or a tablet (phoneparts 2026-12-07) the Parts sheet holds the
  browser too, under a finger (`by_finger`): `PhoneShell._mount_browser` puts
  it in a `BrowserHolder` that draws it by the point (its units times
  `Phone.per_point`, as BwDialog's surfaces are), its header put away (the
  sheet's head says Parts), the places leading the kinds' one strip, the
  palette's swatches only on a tablet's panel; a tile tapped takes the part
  and the sheet goes; its "All N colours" ("parts_all_colours") opens the
  Colour sheet with the part in hand's colours first in the palette's fixed order, each
  saying under it in how many sets ("phone_part_colour_N",
  `PhoneShell._part_colours`). `Main.parts_finder()` is the browser there, so
  "part search", "first part" and the state's `found` are the browser's. The
  old bin is kept out of sight in the phone's layout (the Colour sheet's
  choice, a set built from, Like this's list work through it); Make a part,
  Print on a part and Put a sticker on are More's. Pictured by
  `bench/results/phoneparts-2026-12-07/shots.mjs` from a local export.
- `colour picker` (`Main._open_colours`, `BwPopover.open_at(..., headed)`,
  `PartsBin.fresh_palette`/`_add_part_colours`; allcolours 2026-12-07): every
  desktop way to every colour opens one picker: the parts' "All N colours"
  ("parts_all_colours", hung from it), the inspector's "All colours"
  ("inspect_all_colours"), and the colours' command `find_colour` (Shift+C,
  Help's row, the held right button's ring), from the parts' link when nothing
  is selected. A BwPopover titled Colour with its × holding the bin's colour
  section lent (its fold head left out): "Only parts made in it", the search
  "Name or number" (the keys in it), All N, and a scrolling grid, the part in
  hand's (or the selected part's) own colours first, in one order fixed before
  its counts come (`PartsBin.part_colours`: those its list names, the colours
  in the most sets of all first, then any other a set has it in; phonefix), each
  with "N sets" under it ("PartColours"), then Solid, Transparent and the
  rest; the colour in use lit. A swatch clicked, or Enter in the search,
  takes it (the colour for new parts, or the selection painted) and puts it
  away; Escape, the × and a click beside it too. `BwPopover._place` keeps
  every popover wholly inside the window (under, above, or the roomier side
  pushed in): anchored to the whole parts panel it had been put under the
  window's foot. `allcolours probe` (`src/dev/allcolours_probe.gd`) presses
  each way where it is drawn (the pointer moved there first) at 1440 x 900,
  1280 x 720 and 1024 x 768, dark and light.
  Since uxfixD (12-09) the popover holds the one colour picker,
  `ColourPicker` (`src/ui/colour_picker.gd`), titled All colours: its search
  (`PartsBin.colours_named`, Enter takes the first), the part's own colours
  with their sets ("PartColoursTitle", "PartColours", "PartColoursAlso"),
  Recent (`SimpleTray.colours`, written by every pick), Solid, Transparent and
  the rest (`PartsBin.GROUPS`, current colours, "Older colours too" a switch),
  each swatch a `ColourPicker.Tile` named under its `ColourFace`, the one in
  use ringed (`Main._colour_in_use`); the bin's "Only parts made in it" mirrored
  under the search. The same picker is Simple's All colours (`SimpleMore`
  COLOUR_SHEET, no grip at a desk) and the phone's and tablet's Colour sheet
  (`PhoneShell._fill_colours`, "phone_swatch_N", "phone_part_colour_N").
  Every picker leads with one Common ("CommonTitle", `PartsBin.COMMON`, the
  app's twenty in their order, uxaudit6 item 8), the colour in use before
  them where it is not one (as `PartsBin.common_row` leads), then the part's
  colours, Recent and the kinds; so Blue is in sight as the touch sheet opens
  at 768 x 1024, 1024 x 768, 390 x 844 and 844 x 390. The touch sheet alone
  turns on `ColourPicker.common` (tabpaint, 12-09): Recent one row. (Until
  sideways, 12-09, a local named `common` shadowed that switch and every
  picker listed Common twice; `onecommon probe`, src/dev/onecommon_probe.gd,
  windowed 1440 x 900, holds one Common, Recent whole and the colour in use
  leading.) A colour listed twice is "phone_swatch_N" by
  the copy nearer the top. `tabpaint probe`
  (`src/dev/tabpaint_probe.gd`, windowed, PROBE_SIZE each of the three, dark
  and light) needs Blue whole in sight unscrolled and a finger's tap on it to
  paint, one undo; tools/web/tablet_flow.mjs asserts the same in a browser
  and scrolls to Dark Blue by a finger for the far case: dragged on the Colour
  list until it is whole or the list ends, each drag measured from where the
  list came to rest (`browser.mjs reachByFinger`, phone_flow's reach too). The
  app tells a control only once it stood still, and on a loaded train the
  swatch stayed untold over 5 s after a lift: the old 5 s wait said "never
  whole" while each drag had moved the list exactly as far as the finger
  (rel-m490, rel-m492; tabletfling). The rest is waited for up to 60 s.
  Since splitpanel (12-09) at a desk the parts' All colours and the colours'
  command grow the Parts panel's colours in place instead (below); the
  popover is the inspector's, and the fallback where the panel is too short.
- `colours grow in place` (`PartsDock._fit_hand`, `show_all_colours`,
  `docked_picker`, `colours_split`; BwSplit "parts_colours"; splitpanel
  12-09): the colours under the parts are a split's lower region. Out of the
  box two rows of ten (PALETTE); dragged down, one row (the colour in use,
  then `SimpleTray.colours`); further, folded to their header; up, more rows
  (`ColourPicker.current_codes`), and from `PartsDock.PICKER_FROM` (240) the
  whole ColourPicker in place ("DockedColours", Main's `_colour_picker`,
  dressed by `Main._dress_picker`), a pick taken by the palette's rule and the
  picker kept, lit. All colours ("parts_all_colours", a toggle) grows them to
  the panel's height and back; `Main._colours_for_parts` does the same for
  Shift+C. "split_parts_colours" and "fold_parts_colours" are its handle and
  chevron. `splitpanel probe` (`src/dev/splitpanel_probe.gd`, PROBE_SIZE
  1440x900 and 1180x820) drags, double-clicks, folds, keys, sweeps the
  heights for a loop and reads shell.cfg back.
- `a colour pressed paints the selection` (`Main.pick_colour`,
  `PartsDock.swatch_pressed`, uxfixD 12-09): the left palette's swatches, the
  inspector's row, every picker: with parts selected (Select, nothing in hand)
  they are painted, one Undo; with none it is the colour in hand. The
  inspector's Colour row for several colours says "N colours" and shows those
  colours, none ringed; its All colours is named ("inspect_all_colours") with
  any selection. `uxfixd probe` (`src/dev/uxfixd_probe.gd`, 1440 x 900, and
  PROBE_SIZE=390x844 -- --phone) selects the car's 61 parts, presses Blue,
  Undoes; checks the pickers, tile names and count line, and Simple's phone bar.
  A colour the selection is already paints nothing, makes no undo step and
  opens nothing: the line says "The selection is Red already"
  (`Builder.paints_any`; walkfix 12-10: Red pressed on a red brick ran Paint,
  whose answer for the colour in hand opened All colours over the selection,
  and Red taken there opened it again). Paint (C) itself still opens the
  picker for it. `walkfix probe` (1280 x 800, --only=colour) presses the
  Parts panel's Red, then Blue, then Red in Paint's picker, as the mouse does.
- `part tiles' names` (`PartsDock.short_name`, `count_starts`, uxfixD): a name
  longer than a tile's two lines loses the first words other listed parts
  share ("…Gear 24 Tooth with 3 Axleholes"), never so far that it reads as
  another's end; the whole name in the tooltip and, under a finger, held
  0.5 s in the line over the tiles. The count line says "N parts · M more",
  the rest of it on hover. Checked by `uxfixd probe` ("gear 24", "2x4").
- `a part made while the library is read` (`src/parts/part_library.gd`,
  `PartLibrary.begin_reading`, `bind`, `here`; libread 2026-11-28): every
  worker that reads the library reads a version of it, its own object
  holding the tables as they were when it began; making a part
  (`CustomParts.add`: a print, a sticker, a mould) copies a table a version
  still shares before it writes it, and waits for no reader. Before, it
  waited 825 ms behind the booklet's exact shapes and 639 ms behind a
  weigh (twofix2 N1). The parts table (30,000 entries, 54-110 ms to copy
  on a loaded box) is not copied: a spare made in frames once the start is
  over (`PartLibrary._spare`, 2 ms a frame) takes its place, and is made
  again after (libread2); `parts_copied` counts the adds that found none
  ready. Assistant, Grab, GrabDrag, MotionPlayer, Bodies and Balance read
  `library` through `PartLibrary.here`, the version bound to the worker's
  thread. CustomParts' skin tables are under one lock (`_tables_lock`).
  No version outlives its reader (libfollow 2026-11-29): a drag's joints
  and judge read ahead (`GrabDrag._adopt`) and Simulate's mechanism
  (`SimulatePanel.read_mechanism`) are held with the live library once
  read, where the kept version held the search index it began with and
  every index let go of after it waited behind it (~23 MB each, librev N1).
  The indexes let go of (`_let_go_some`) go in any order, each once nothing
  else holds it; a version that began before the index was made searches
  with the live library's while nothing has been made (`_index_of`).
  The search's index is made on a worker from a version too
  (`_index_ahead`, asframe 2026-12-05), begun once the spare is made again,
  and kept only if no part was made meanwhile; one index is made at a time
  (`_making_lock`, which a search waits on), and the frame takes the
  search's lock only for a moment. Before, the worker held that lock for the
  whole build, and a part made then waited on its frame for it to see the
  stop: 103 to 1,343 ms at load (savereview9's grid45 on rel-m376; the fix
  16.7 and 80.5 ms beside it).

  ```sh
  tools/probe.sh libread_probe -- --lr-set=orthanc   # libread probe: 0 FAIL
  tools/probe.sh savereview9 --sr9-sets=grid45 --sr9-mode=made   # 0 FAIL: each made part's frame under 100 ms
  ```
  For the weigh, the exact shapes, Suggest sections, Simulate, Tested and
  the autosave: the reader still out as a part is made, the add under
  50 ms, no add copying the parts table whole, the reader's answer the same
  digest as alone (Tested's without its "ms"), and at the end every part
  and every part made still in the library. pre261 fails it (the add waits,
  and the readers it stops answer otherwise). Then three control rounds of
  350 parts made with nothing reading (`--lr-rounds=`, `--lr-made=`): the
  indexes waiting to be let go 0 or 1 once idle, memory flat round on round
  (under 8 MB a round), and no version of the library kept anywhere in the
  tree of nodes once its reader ended (each one printed with the node and
  members holding it).

- `the web's catalogue as columns` (`src/parts/part_library.gd`,
  `PartLibrary.columns_of` and `_read_columns`; webstart11): the web build
  reads `assets/web/catalogue.bin`, the pack's catalogue.json as columns
  (one packed array a field, var_to_bytes), not the JSON, whose text and
  tree grew a page's Wasm memory by about 90 MB for good. Every web export
  writes it (`src/dev/write_all_order.gd`) and reads it back field for
  field, or takes it away and the export stops; the web presets leave the
  JSON out. Desktop builds still read the full JSON.

  ```sh
  godot --headless --path . --script src/dev/catalogue_columns_probe.gd   # catalogue_columns: PASS
  ```
  Every field of 29,668 parts the same (lazily kept words through their
  methods), the read's memory height under half the JSON's (desktop: +139
  against +341 MB), no slower (869 against 2019 ms), a catalogue.bin of
  another format refused.

- `part search`: ranked search over the catalogue (`assets/generated/catalogue.json`,
  14 MB). Matches the LDraw title, the category and the number, and is judged on
  whether the *first* few answers are usable rather than on recall. The bin and
  the assistant ask in the library's words (`PartLibrary.in_ldraw_words`): a
  size as people type it, "2x4", "2X4", "2×4", is spelled LDraw's way, "2 x 4",
  and a builder's word ("cheese slope", "jumper") is put in LDraw's; a part's file as
  LDraw spells it, "3001.dat", "parts\3001.dat", "parts/3001.dat", "s\…", "s/…", in any
  case, is its bare number (`PartLibrary.bare_number`, lduinspector: "3001.dat" found
  nothing; `lduinspector_probe`). The bin
  asked in neither: "brick 2x4" found nothing there (brickworks.diy at dd5c10c,
  2026-10-12). `vocab_probe` holds both spellings to the same answer;
  `print_search_probe` asks the bin "brick 2x4", "2x4 brick", "plate 2x8" and
  "cheese slope", and `partsdock_probe --search` the browser 20 builder queries
  (typed key by key only in `bin_keys`, which times them).
  A print is found by what is printed on it: the bin and the assistant match
  one index, `PartLibrary.matched` over `PartInfo.own_words` (number, name,
  category, and "print" or "sticker" for what is on the part,
  `PartLibrary.decor_of`: LDraw names a print a Pattern, a part with its
  stickers on a Sticker Shortcut, and the Sticker category is the stickers)
  and then `keyword_words`, the part's !KEYWORDS ("Porsche", "Speed
  Champions", the sets, BrickLink's number). A part found only through its
  keywords is listed after every part its name found (`_sort_for`,
  `KEYWORDS_ONLY`), so a plain query keeps its answers and their order.
  "printed", "pattern", "decal" and plurals are put in the index's two words
  (`ALSO_KNOWN_AS`). Of 28,426 parts that are not redirects, 9,935 are
  prints, 2,632 have stickers on, 49 both, and 4,265 are stickers. Asked for
  a print, a print does not pay a variant's cost (`VARIANT`, which still
  keeps prints under their plain part otherwise), and the query's words found
  in what is printed (`PartInfo.printed`, the print's words the plain part's
  name has not got) score `PRINTED_HIT`, above a name that begins with the
  word: "flame print" leads with a round tile and a 45 slope with flames
  printed on, not the flame piece in marbled yellow. `_index_prints` gives each print and stickered part its
  plain part (`print_of`, by number: 3623 for 3623pt1, 3068b for 3068bd2j;
  584 have none in the catalogue) and `prints_of` the other way. "porsche
  print" found four stickers whose names say "Porsche Bag Print", and "turbo
  print" nothing; 15068pt2's keywords alone say Porsche (2026-10-13).
  Nothing in the catalogue changed: names, categories and keywords were all
  in it, so the web needs no rebuild. `search_parts` says it on each line
  (", 11 prints"; ", a print of 3623") and once in full ("3623 has 11 prints:
  ...; search_parts \"3623 print\" lists them"); `find_parts_like` ends with
  the prints that show what it was asked for (`Assistant._printed_with`),
  since its families are plain moulds. The figure builder's search
  (`MinifigDialog._matches`) reads the same index. `print_search_probe`
  holds 26 print queries to parts read off the catalogue, 22 plain queries to
  the part they led with before (and, in the bin, the two rows an index of
  names alone gives; in search_parts no print ahead of a plain part), and the
  tool results.
  `search_parts` (and `find_parts_like`'s prints) no longer needs every word:
  `PartLibrary.search` asks `PartSearch` (`src/parts/part_search.gd`), a word
  index made at the first search (about a second, once). A part is ranked by
  how many of the asked words it has, then plain before prints, stickers and
  Duplo, then how many in the builder's own words, then what the words are
  worth (rarer words more), and parts within a tenth of each other in
  `_sort_for`'s order. Words match whole, with plurals ("4" is not in
  "6410654"); a size is the name's first "N x M", either way round, with its
  height if asked; colour words are dropped unless a print is asked; a part
  number asked leads; two words a name runs together are found ("air tank",
  Airtank). A builder's shape words (`SAME_SHAPE`: macaroni, quarter, dome
  bottom, spiky, bowl, half circle) are also read as the catalogue's, and the
  words set inventories name each plain part by are read beside its name
  (`PartInfo.also_called`, from `assets/ldraw/part_names.json`, made by
  `tools/part_names.py` from Rebrickable's parts.csv through the one join in
  `tools/rebrickable.py`; 553 is "Brick Round 2 x 2 Dome Top" there). Asked by
  shape, a print has no more of the words than its plain part. A word no part
  has is said ("No part's name has ..."). The bin still filters to parts with
  every word. `shaping_search_probe` holds 42 builders' queries (the m147
  round's seven failed searches, earlier sessions', and set inventories'
  shape words) to the parts an expert wants in the first five, the round's
  searches that found their part to the same first answer, and the batch's
  time; run it as is and with `-- --parts-only=` BrickNet's list. Base
  (`dec645b3`) met 17 of 42 and none of the seven, at 108 ms a search.
  Then by how much real sets use a part (search242, walk239 A13: "door frame"
  led with 80400a, in 24 sets, over 60596, in 850): among the parts that
  answer as well (every word in the part's own name; else bands of how well),
  a part filed under a word asked first (its category: "wedge" is Wedge 4 x 4
  Curved, not Technic Wedge Belt Wheel), then `PartInfo.commonness`, the sets
  and pieces the set inventories hold it in (`assets/ldraw/part_usage.json`,
  made by `tools/part_usage.py` from `assets/generated/sets/`; run it after
  `tools/collection_data.py`), the catalogue's `in_sets` where that has
  none. A part's number typed leads among those with as many words. A word
  begun matches the words it starts ("doo", as typed), one a letter off a
  word no part has is taken for the word ("tyle", "hindge", "axel"), and two
  run together are both ("doorframe"). Brick, plate and tile are each a
  family and a height: asked of a part of another family, it answers by how
  tall it is (`PartSearch.HEIGHTS`): "wedge brick" is a 3.5-plate Wedge, not
  45677, the curved 4 x 4 x 0.667. A brick, plate or tile "with" something,
  not round, is BrickLink's Modified and Rebrickable's Special: "plate
  modified" is 15573, the jumper. `select_by` asks without these
  (`loose = false`). Keys are sorted as whole numbers over dense arrays, and
  the index is made on a worker once the bin is filled
  (`PartLibrary.prepare_search`), and in the app not before the start's
  model is laid and every part of it is here (`search_ahead_held`, let go
  of by `Main._search_ahead_after_start`, at most 20 s after the window;
  a key typed meanwhile has it made at once): made beside the start's last
  seconds, a worker grew WebKit's Wasm memory 360 to 432 MB (webstart13;
  `searchahead_probe`, headless, in the suite). Held, the index
  `PartLibrary.current` reads is still made on a worker
  (`_current_ahead`): the search index's worker had made it first, and
  held with it, the start's open made it on the page's thread, 0.9 to 2.6 s
  (webstart14). So a first key typed answers in about
  30 ms on a quiet box (54 ms the slowest letter at load 13, twice that at
  38). A key typed before it is made waits for it without holding the
  frame (`PartsBin._search_soon`, `PartLibrary.search_ready` never waits),
  where it held one 1.8 s at load 41. A part made in the app lets it go,
  and it is made again at once, ahead of the next key (`add_custom`), one
  being made stopped, not waited for. Without threads it is made in frames,
  4 ms of each and 12 once a search waits (`PartSearch.made_for`). One let
  go of goes the same way, 4 ms a frame once no search still reads it
  (`PartLibrary.forget_search`, `PartSearch.let_go_for`), where at once it
  held 60-80 ms of a frame; `index_letgo_probe` (headless, in the suite).
  `bin_first_probe` (in a window, about 3 min): the first search typed as
  the index is made and once it is, with threads and standing in for none,
  each frame against the later searches', its tiles the settled list's,
  the index's share of a frame without threads under its budget, and a
  made part's index made again with no search asking, its name found.
  `search_rank_probe` holds 63 queries written before the change
  (names, sizes, numbers, misspellings) to the parts an expert wants in the
  first three, in the bin and in search_parts: base 78% and 81%, now 98%
  both; five more of a family and its kind ("round brick", "plate
  modified"), 3 of 5 before the height and Modified rules, 5 after; and a
  first keystroke said against 50 ms, failing past 150.
  And in the names builders use, BrickLink's and Rebrickable's (names248:
  "liftarm 5" missed 32316, LDraw's Technic Beam 5). Rebrickable's words for
  a part (`also_called`) and its size where LDraw's name gives none or
  another (`PartInfo.also_size`, part_names.json's "sizes": 32316 is a 1 x 5
  there) are its own name, matched as fully as LDraw's, so usage decides
  between the parts either answers. BrickLink's words for LDraw's
  (`PartSearch.SAME_WORD`: liftarm a beam, Modified Special, connector
  joiner, bushing bush, a half bush Bush 1/2, a 3L pin Pin Long) count in
  full too, as do a length and a gear's teeth as builders write them (3L is
  3, 24t and z24 are 24 Tooth). In the bin, which wants every word, the words
  a name puts in brackets and its Modified (`QUALIFIERS`) tell versions apart
  and are not required: "Technic, Gear 24 Tooth (2nd Version - 1 Axle
  Hole)" is 3648b. An element number as a booklet prints it (six to eight
  digits, `PartLibrary.part_of_element`, from elements.json's pairs and its
  "also", every other element of a pair, made by `rebrickable.elements`)
  puts its part first; the bin takes its colour in hand, so its tile is
  drawn and placed in it, and search_parts says "Element 4142135 is 32316 in
  Black (colour 0)". A number LDraw keeps as an obsolete part in one colour
  (4121715, a black 2780) is its element. elements.json is read with the
  index on its worker (`prepare_search`), so the first element number typed
  takes 3 ms, not 155. `search_rank_probe` holds 31 more queries written
  before the change (BrickLink names short and in full, Rebrickable's,
  Technic words, a BrickLink number, four element numbers each in its
  colour): base 39% in the bin and 55% in search_parts, now 100% both
  (top 1, 97%); search242's 68 at 99% top 1 and 100% top 3. elements.json's
  "also" is in the shared data only once `tools/refresh_catalogue.py` has
  run with this `tools/rebrickable.py`; until then 300123 (a blue 2 x 4 only
  "also" has) finds nothing.
  And the words builders type (appux371 A5, 2026-10-30): their own names
  for parts no catalogue uses, `PartSearch.NICKNAMES` (snot: the bricks with
  studs on their sides and the brackets; erling the headlight brick 4070;
  travis 4733; macaroni the 2 x 2 corner rounds; droid arm 30377), whose
  parts come first among those answering as many words (a key bit under
  how many words a part has); `SAME_WORD` click → locking, grill → grille;
  `ALSO_KNOWN_AS` cheese grater → the 18° grille slope (before "cheese" is
  taken for a cheese slope). A size typed alone is the brick of that size
  first (`PartSearch._bare_brick`: "2x4" is 3001, then 3020; "1x1x3" the
  brick with that height). Before: "snot" listed Technic pins (a letter off
  Slot), "erling" and "travis" nothing, "macaroni" a 4 x 4 tile first, "2x4"
  the plate first. `search_rank_probe`'s BUILDER list holds 26 such words,
  every one with a right part in the first three of the bin and
  search_parts (100% both), and four sizes alone with the brick first.
  And a part named as asked is the kind asked for (words6, APP_UX6 14):
  where some plain part's name is the words typed whole, in any order
  (`PartSearch._names_a_part`, `_signature`: "plate 1 x 1" and "1x1 plate"
  name 3024), of the parts whose name's head (`_head_of`, before "with",
  "without", brackets or a comma) says nothing more than was asked, the one
  sets use most comes first (`_meant`, a key bit under the tier) and the rest
  keep their order: 3024, then 6141, Plate 1 x 1 Round, in more sets (lifting
  the whole kind put 6141 22nd, after the petals and clips); "technic pin"
  still 2780, Technic Pin with Friction and Slots, before 3673, Technic Pin.
  Words that name no part whole rank as they did. A tile's
  tooltip, its screen reader's words and its list row say the studs on top
  (`PartsBin.top_studs`, `side_words`, `size_words`): where its name says it
  has studs on its sides its box counted them in, so its name's size is read
  and the sides said: 87087 "1 x 1, a stud on one side, 1 brick", 4733 "1 x
  1, studs on four sides", 30414 "4 x 1, studs on one side" (were 1 x 2, 2 x
  2, 4 x 2); and the height is its body's, less the stud on top: every brick
  read "4 plates" and every plate "2 plates" (`_height_text`).
  And a session hears a part's size in those words (mcpwords, APP_UX7 14):
  search_parts, and its like=, say each part's tile's line
  (`Assistant._describe` calls `PartsBin.size_words`), a brick's plates after
  it, which y counts in: "87087: Brick 1 x 1 with Stud on 1 Side, 1 x 1, a
  stud on one side, 1 brick (3 plates), 1 stud on top and 1 facing sideways",
  where it said its box, "covers 1x2 studs, 3 plates", and a session told the
  person 87087 is 1 x 2.
  `words6_probe` (1400 x 900, PROBE_SIZE=1280x720 too): both words in the
  bin and search_parts, the walk's 30 words each with pre261's first part
  first in both, the tooltips of 87087, 4733, 30414, 3001 and 3024 and
  87087's list row, the same five over MCP in their tooltips' words and
  every part the 30 words and like=4070 list in its tile's (no "covers"),
  and F1's sheet for "cut away" (see `keys sheet`).
- `parts bin`: the panel that shows the results, with a category filter and the
  current colour applied to the thumbnails. It searches through `PartSearch`
  (every word, ranked as search_parts ranks; in German, French or Spanish its
  tiles name parts in the language and its search reads the language's
  words too, `PartsBin.said_name`, `PartWords`: see `interface languages`), and folds each print, sticker
  and assembly of a part that is listed too under that part's tile, behind a
  count in its corner (`PartsBin._fold`, `_fold_badge`; by a finger a
  44-point square in the tile's foot, clear of its picture, which a tap
  takes the part from: walk256 T1): pressed, they follow the tile, pressed
  again they fold; typed with "print" or "sticker" they are
  listed as themselves, which is how the keys reach them (no tile takes the
  keys, and a field gives them back at Tab, `FocusGuard`). One assembly LDraw
  draws whole is put beside its part instead (60593c01, the window with its
  glass, after 60593; `PartLibrary.wholes_of`). `bin_fold_probe` types 3008,
  3001, 3039 and 3069b and opens and folds each; `bin_flow.mjs` does the same
  in a browser at 1280 and 390. A part dragged out of it is in hand
  from the start of the drag, its ghost follows the pointer over the model and
  it is put down where it is let go (`PartsBin._cell_input`, `part_dropped`);
  let go over a panel, it stays in hand. Its tooltip hides while it is carried.
  A drag did nothing and carried the tooltip along (2026-10-12). **Make a part…** in its header
  opens the element maker, and made parts lead the categories as Custom —
  see [elements](elements.md).
  Each tile is named in words under its picture (`PartsBin.tile_name`:
  LDraw's name without its padding or brackets, sizes as 1×2, a Slope Brick a
  Slope), in at most two lines fitted to the tile by `fit_lines` (words whole,
  the last line cut with "…"), with a set's count or a photo's certainty
  after it; the number is on its tooltip and for a screen reader (appux371
  A4: a tile said only "3710"). Names that begin alike tell themselves
  apart (`PartsBin._tell_apart`): a cut name's last line goes on from the
  word where it parts from its nearest neighbour's ("Slope 45 2×2 /
  …Medium H…"), and any two still alike end in their numbers.
  `bin_names_probe` reads every tile in sight at 1280 x 720 (and 1400 x 900
  with PROBE_SIZE), in the bin as it opens and after "slope 45 2x2": its
  part's name, fitted, no two alike.
  Colour in the bin, and the obvious part in one action (appux2 bin2,
  2026-10-30). **Only parts made in it** beside the colour's name (the
  line wraps where it is narrow, the box whole: at 390 it read "Only
  par…") lists
  only the parts set inventories have in that colour (`PartsBin.made_in`:
  the part's `colors` and its mould's, through `PartLibrary.made_as`, the
  years data the swatches use; a part with none known is left out), and a
  colour chosen while it is ticked lists again; the status says "N parts
  made in Sand Green" (Studio's Hide Unavailable Parts in the Selected
  Color). **Prints**, ticked, in the bin's foot: cleared, no printed or
  stickered part is listed or folded (`decor() != 0`). **List** shows a
  row per part (`_make_row`): its picture, name, number, size in studs and
  how many colours it was made in. A double-click on a tile replaces what
  is selected with that part (`EditVerbs.replace`, one undo step; LDCad),
  and on a Fits tile it puts that part on the selection's free connector
  nearest the camera (`PartFits.put_on`: Connect's `JointSnap.choices` and
  `pose` on each end, then studs by `Attach`, the first with room; one
  undo step; Bricksmith's Insert Related); either keeps the selection and
  the tool it was in. A size and a family's word lists that family's parts
  first (`PartsBin._named_first`: "1x4 brick" had two Spring Shooters in
  its first eight). `bin2_probe` at 1280 x 720: Sand Green, every tile in
  sight made in it; Prints hides every printed tile in one click; three
  1 x 2 bricks replaced by a double-click in one undo step; two pins into
  a Technic beam 5 from Fits, each joined; List 20 rows or more; "1x4
  brick" bricks only. The three toggles are kept between sessions
  (`ShellPrefs` `bin_only_made`, `bin_prints`, `bin_list`): `bin2_probe`
  ticks them, starts the app again headless in the same data folder
  (`-- --after-restart`) and reads them back there.
- `fits` (`src/parts/part_fits.gd`, the bin's **Fits** chip after
  Techniques): the parts that fit the selected part, or the one in hand when
  Fits was chosen (a part then taken from its list does not change it): the
  other half by name (a hinge's Top for its Base), a connector made for one
  of its own (`PartFits.TAKES`: a pin for a pin hole, an axle for an axle
  hole, a bar for a clip, a click hinge's fork for its finger, a socket for
  a ball), one that goes in loose (an axle in a pin hole), the parts that sit
  whole on its studs (a 1 x 1 round on a jumper), then what it sits on;
  within each, the most used. From the catalogue alone (connector counts,
  and a clip or a bar by its name, since the catalogue counts rounds, not
  their width), so it answers on the web before any geometry. What is typed
  narrows it ("axle" among a beam's fits), said in its note ("What fits
  Technic Beam 5, with “axle”"); chosen, it starts from no words, and the
  words typed for the rest of the bin come back when it is left
  (`PartsBin._words_for`, as Like this). It does not yet know which of
  the selection's connectors are taken. `fits_probe`: twelve pairs, each
  with a part that fits in the first five, about 140 ms an answer over
  29,668 parts (appux371 B5, 2026-10-30). A double-click on one of its
  tiles puts it on the selection where there is room (`PartFits.put_on`,
  see parts bin above).
- `like this` (`src/parts/part_like.gd`; under the studio's frame and in a
  phone's Parts sheet shown in the parts browser by **Replace…**, the
  browser's place "Like this" listed and swapped by the bin's own
  (`PartsDock.like_parts`, `like_swap`, `like_of`), the bin's **Like this**
  chip after Fits only where the bin shows): the parts like the selected part (the one most selected), or the
  one in hand when it was chosen. `PartLike` reads every offerable part's
  footprint (the size in its name, smaller side first, else Rebrickable's,
  else the catalogue's studs), height and kind (category and the first
  shape word: "slope 45", "round", "beam") once, time-sliced in
  `PartsBin._process` from the first selection (4 ms a frame, 25 ms while
  the chip waits; "Reading the parts' sizes and kinds…"). Tiers: itself;
  its footprint, kind and height, then its footprint and kind, five of
  these at most (`PartLike.CLOSEST`, a row of the bin); the rest of its
  footprint by use alone, nearby kinds among them (brick, plate and tile
  beside each other: 3001's Plate 2 x 4 is 7th, not 36th behind rare
  moulds); its kind in other sizes, the nearest first; its footprint among
  parts with studs. Within each, the most used (`commonness`); every part
  alike ranked, none cut (cut at 300, a printed torso's were its own prints
  alone). Prints and assemblies take
  their plain part's kind and fold under it; a print chosen opens its
  fold. Chosen, it starts from no words: what was typed for All stays out
  of the box, which says "Narrow these parts…", and comes back when All or
  a category is chosen; Fits and Like this each start empty
  (`PartsBin._words_for`). Words typed in it narrow it, said in its note
  ("Parts like Brick 2 x 4, with “curved”"; none: "No part like … has
  “…”"). A click on a tile swaps the
  selection for it, a finger's tap the same (`PartsBin._on_part`,
  `EditVerbs.replace`, one undo, pose, colour, step and sub-model kept; the
  list stays on the part it was asked about; the sheet stays open); a
  double-click still swaps once, its second press finding the swap made.
  It needed a double-click by mouse, which only the shelf's line said
  (fullwalk). **Replace…** (Edit, the part's right-click menu, the tablet's
  part sheet, Alt+R) with nothing in hand opens it for the selection, the
  bin brought out (`Shell._replace`, `PhoneShell.open_parts`), nothing
  swapped until a part is chosen; with a part in hand (the Place tool) it
  swaps for that part at once. Under the frame Replace… puts the left
  panel on its Parts page (`Main._show_parts_page`; so do the parts'
  search and the palettes), and the browser's line says what the parts
  are like as the bin's did ("Parts like Brick 2×4: its size and kind
  first; a click swaps the selection"; `PartsDock._say_status`). The
  browser lists Like this and Fits again when the part they are about
  moves with the selection (`PartsDock._moved`, every 10 frames; Fits'
  parts read again only after `selection_changed` or another part in
  hand: 3,000 selected bricks cost 3.4 ms a read): listed
  only when chosen, a click swapped a newly selected plate for a part
  like the brick before it. A sub-model's part clicked is the
  sub-assembly, whose menu has no Replace…: Alt+R. Over MCP,
  `search_parts like=<part>` gives the same list in groups, and the
  selection's answer says so. `likethis_probe` (by Replace…, the browser
  read, never the hidden bin): ten parts (3001, 3023b, 3068b, 3039, 6141,
  32523, 973pc8, 3069bpc1, 55981, 60592) each with its first five its
  footprint and kind (or every tile of them where the list has fewer than
  five: 55981's three rims, their tyred versions folded inside), 3001's
  first 12 printed with Plate 2 x 4 among them and the line naming Brick
  2×4; a 1 x 2 plate clicked while it shows lists the plate's, and Fits
  then follows a click on the brick; one of three red 2 x 4 bricks
  swapped for a 2 x 4 plate in 3 actions (click, Alt+R, click), in
  place, kept in its step and sub-model, one undo; all three in one
  action and one undo; Replace… on a 2 x 2 brick's right-click menu with
  the Model page shown and the last part held a 2 x 4 tile: the Parts
  page back on Like this for it, nothing swapped, then one click on Plate
  2 x 2 swaps it (3 actions, one undo), and "/" from the Model page
  brings the parts back, their search typed into. `likethis_phone_probe` (390 x
  844) and `likethis_tablet_probe` (1024 x 768) do it with taps: Replace…
  on the part's sheet a fingertip, the parts sheet out on Like this,
  nothing swapped, a tap swapping, the sheet still open after, and a 2 x
  2 brick selected then lists its (likethis, B5, fullwalk).
  `likewords_probe` (1280 x 720, PROBE_SIZE=1400x900 too): "1x4 brick" typed
  and a wall of four put down by clicks, then a 2 x 4 brick on it clicked and
  Like this chosen: the box empty, Plate 2 x 4 in the first 12, the 12 as on
  an empty search, no two the same mould printed or not; "curved" typed:
  every tile curved and like it, the curved slopes 93606 and 61068 among
  them, said; All puts "1x4 brick" and its list back; Fits the same, "plate"
  narrowing it, said (APP_UX4 likewords).
- `previews` (`src/ui/part_thumbnails.gd`, `src/ui/thumb_tile.gd`): each cell is
  a `ThumbTile`. A colour picked points each tile at the new colour
  (`show_part(..., keep)`) and it keeps the picture it had until the new one
  lands, then crossfades: the grid was made again, every tile blank for
  seconds (walk180 A3). Until its picture is drawn it is a placeholder the picture's
  size with a band of light crossing it (`src/ui/shimmer.gdshader`, one shared
  material driven by `TIME`: no script runs per waiting tile; only on a tile
  in sight, `ThumbTile.in_sight`, set by `ThumbTile.Sight`, because a shader
  reading `TIME` anywhere on the window has every frame drawn — see the
  gotcha below), with the part drawn in its place from what the catalogue
  says of it (`PartSketch`, the bin's tiles: its footprint, height, studs,
  a slope's fall, a round part round, a beam's holes, in the colour in hand
  as a ghost; on the web the tiles were grey squares eight seconds in,
  appux371 A4), its name under it; the picture fades in over it (0.2 s). The
  sketch is drawn once, on a canvas item of the tile's own behind its drawing
  and under its material (`ThumbTile._show_sketch`), and the fade only turns
  that item's opacity down; one stud is a mesh stood on every place of the top
  by a `MultiMesh`, its edges made as `canvas_item_add_polyline` makes an
  antialiased line (`PartSketch._line`). Each stud a cylinder in script, drawn
  again on every frame of the fade, a baseplate took 110-213 ms and the page
  "32" lists first over a second, then seconds more (sketchfast); now 0.1 ms a
  sketch and 0.4 a baseplate (`bin_sketch_probe`). A part that cannot be drawn
  (no geometry, a failed fetch) shows a brick outline and "no preview", and is
  tried again after 30 s if it comes back into sight. A picture is the part in
  its own colour on both renderers: the plastic shader's `tint_override` and
  `finish_override` are handed `BrickWorld.shader_colour` (a Vector4), since a
  Color was taken to linear by Forward+ on its way in and again by the shader,
  and the desktop's pictures came out dark (Dark Bluish Grey's top 51 against
  the web's 143; reds6, `tools/probe.sh thumb_light` and `PROBE_COMPAT=1
  tools/probe.sh thumb_light`; the element dialog and the print designer draw
  through the same uniforms). The bin tells
  `PartThumbnails.watch` which tiles are in sight (`ThumbTile.Sight`: the rows on
  screen, then a screenful below, then half above) and only those are drawn or
  fetched, in that order; `PartLibrary.prefer` puts their fetches ahead of ones
  scrolled past, behind only a part somebody clicked. `request()` still draws a
  picture wanted outside a grid, after the tiles in sight.
- `lot pictures` (partpics, 2026-11-24; `api/_lot_pictures.js`,
  `api/share.js lotPicturesOf`, `src/net/lot_pictures.gd`,
  `PartThumbnails.take_sheet`): a shared model's lots, every one drawn once by
  the server into one PNG, `/m/X/v/N/parts.png?f=F` (96 px squares, 16 across,
  the index `{tile, across, of, lots: [[part, colour]...]}` in its
  `brickworks-lots` tEXt chunk; F the first 12 hex of the SHA-1 of the drawing's
  number (`DRAWN`, one more whenever `drawLot` draws otherwise) and the version
  file, so neither a republished version nor a file drawn the old way is ever
  taken). Drawn as the app draws its own (`PartThumbnails`: its framing, and
  its light as measured from its pictures by `src/dev/lot_look_probe.gd`,
  see-through lots solid as the app draws them), in plain JS, as the version
  is published (`afterAnswer`), and kept as `X.lotsN.png` beside the model
  (deleted with the model's files at a take-down). Served with `Cache-Control:
  public, max-age=31536000, s-maxage=31536000, immutable`, so Vercel's edge
  keeps it and the bucket is read once per edge (`x-vercel-cache: HIT` on a
  second fetch); a version with nothing kept yet answers 202 `{drawing: true}`
  (`no-store`) at once and draws it after answering (`drawLotPictures`, once
  per instance), and that visitor's tiles show their part's shape and are
  drawn live. Asked only when someone opens Build it or the steps
  (`LotPictures.offer` as a link opens, `want()` from `BuildMode`, `PartStep`
  and the first step taken in `StepsBar`, its `stepped`): a page that only
  looks at the model never fetches it, though a phone shows the step bar's
  last step with its parts (those few drawn live, as before). The page
  fetches it and reads it on the browser's own threads
  (`window.brickworksLotsAsk`, giving `window.brickworksLots` {bytes, pixels,
  width, height}, `src/boot/shell.html`): beside the model for a link to
  Build it (`&build`), else when the app asks; the app takes the pixels as
  they are, no frame waited on: waiting on frames for the fetch and a read of
  its own, it took the file 5-10 s after asking at load 70. Off the web the
  app fetches it (`PageFetch`) and reads it on a worker. The model page's Parts list
  (`parts.json`'s `lot_pictures`, `web/part-pictures.js`) takes its lots from
  it as the list nears the screen or its tab opens, never in the first
  screen's load; a lot it lacks, or every lot while the file is being drawn,
  the page draws itself in the same look (its shader carries `drawLot`'s
  light, pen, framing and black family). So Build it's step, the studio's step bar, the part-step card
  and the parts list show each lot at once (`peek` finds it), and
  `PartThumbnails` draws live only what the file lacks; a file that comes
  after a page was laid gives its waiting tiles theirs at once
  (`take_sheet_image`), even one being drawn.
  The booklet draws its parts in its own page pictures at print size, so it
  does not take these 96 px squares. Before, step 1 of Survey Ship at 390
  showed counts over empty boxes for 8.5 s (billbuilds). Tiles still waiting
  show their part's shape (`ThumbTile.sketch_for`, PartSketch), never an empty
  box. Check: `node tools/web/lot_pictures_try.mjs MODEL.ldr OUT.png` then
  `godot --headless --path . --script src/dev/lot_pictures_test.gd --
  --sheet=OUT.png` (11 checks: index, every lot to hand at once, each its own
  square, a broken file refused); its look against the app's,
  `PROBE_COMPAT=1 tools/probe.sh lot_look_probe --sheet=OUT.png` (lightness
  and fill per lot, opaque and see-through, within 0.8-1.25 at the median);
  in a browser, `brickworksShare.build`'s
  `lot_pictures` ({url, lots, ms, from: "page, read"|page|asked}),
  `pictures_drawn_here`, `pictures_from_file`, and `pictures_laid` [n, of]:
  n == of means every picture was drawn in the step's own first frame
  (bench/results/partpics-2026-11-24/pair.mjs times it against another
  deployment at the same moment, by WebGL fences). The file's squares
  against the page's own drawing of the same lots: `deltae.mjs --site=URL
  --models=A,B` (the list read twice, the second time with `lot_pictures`
  taken out of `parts.json`; `--drawer=FILE` draws with a worktree's
  `part-pictures.js`), then `deltae.py DIR` (CIELAB dE of each lot's mean
  colour, median and worst).
- `palette`: every colour can be chosen by hand, grouped by kind of plastic
  (solid; transparent; chrome, metallic, pearl; glitter, opal, speckle, glow,
  rubber, fabric), greys first and then round the colour wheel. What sets are
  built in now leads (`PartLibrary.is_current`: the colour's own `years` if the
  colour data carries them, otherwise any part in a set in it since
  `recent_since` — 84 colours); "All 320" adds the rest after a rule. Each
  swatch is drawn as its finish by one face for every colour grid
  (`ColourFace`, src/ui/colour_face.gd: see-through over a fine check at its
  alpha, chrome/metallic/pearl a gradient with a sheen, speckle and glitter
  flecked; the palette's and the phone sheet's `PartsBin.Swatch`, the
  inspector's and the dock's `SelectionCard.swatch_picture`, Simple's dots
  `PartsDock.swatch_icon`); a part's own colours each say their count under
  them (`PartsBin.sets_count`), and those its catalogue lists that no set has
  stand apart under "Also made in" with none, on the desktop and the phone
  alike (polish4, check: allcolours_probe "every colour there says its count",
  phoneparts_probe pictures); its name, finish and status are on hover, and
  the colour in hand is named under the palette, in a note always two lines
  tall (the rest on its tooltip): it grew from one line to two when a part was
  chosen and moved the palette 19 px under the pointer. With parts selected,
  and a click on a colour would paint them, the note describes them instead
  ("Brick 2 x 4 in Red, selected: a colour clicked paints it", and the dots are
  that part's; `PartsBin.show_selection`, `Main._tell_bin_selection`). A dot marks the colours the
  part in hand was really made in; a colour it was never made in is dimmed, but
  only where its list is complete. A swatch clicked with parts selected and
  nothing in hand paints them too, one undo step (`swatch_pressed`,
  `Main._on_swatch_pressed`, Edit, Paint the selection), as Studio's palette
  does: it only changed the colour in hand, and the brick a person had
  selected stayed red (2026-10-12). With a part in hand it is the colour of
  what goes down next. `walkfix_probe --only=colour` clicks one (blue paints a
  red selection), and `allcolours_probe` takes one into hand. The bracket keys and the
  eyedropper go through `_on_colour` without painting, which opens the long
  palette for a colour the short one does not show. A colour by its name or
  number (2026-10-16): the field beside Colour (`Shift-C` puts the keys in
  it; Build and the controls list say so) shows, from every colour there is,
  those that answer (`PartsBin.colours_named`: the number exactly, LDraw's or
  LEGO's name exactly, a name beginning so, every word in a name, numbers
  beginning so; gray is grey; the most used first), the line over them naming
  the first ("Light Grey (7) first of 3"), so a name is typed only until it
  is the one; Enter takes it into hand as a click on its swatch does, the
  field emptied and the keys given back. The old greys (7 Light Grey, 8 Dark Grey), all over older sets,
  are not in the short palette and look like the bluish greys beside them
  under All: the CAD task test put 3 parts of 8 in the wrong colour for want
  of them. Under the frame the field is the colour picker's search, grown in
  the Parts panel by Shift-C; Enter there empties it as it takes the colour
  (`ColourPicker._entered`), and Shift-C chooses what it says: the picker
  stays as a colour is taken, and kept the words, so "dark gray" typed after
  "light grey" read "light greydark gray" and found nothing (reds20).
  `allcolours_probe` types "light grey", "dark gray", "71", "Light Bluish"
  and "light grey" after Shift-C with 3001 in hand and reads the colour in
  hand after each Enter (handbuild_probe's until 12-11, re-homed in reds20);
  `languages_probe` lists the de/fr/es names first and `controls_probe` puts
  the keys in the field with Shift-C. The mosaic keeps its own 44 (`Mosaic.PALETTE`). The palette
  is a section of its own at the foot of the left-hand column
  (`PartsBin.colours`, under the parts bin), as tall as
  what it holds up to 14% of the column and a scroll beyond
  (`_fit_palette`): a fixed 168 cut the last group's title in half, and sized
  by the bin it sat in, the parts grid had room for two rows at 1440 x 900.
  Nothing but the window's height changes it. In a column under 700 units
  the categories take one row: on a phone held sideways the parts list had
  been a sliver with no part in it. Otherwise the category buttons show two
  whole rows and a scroll bar, not the top of a third.
- `mesh fetch`: a part whose mesh is not in the shipped pack is fetched from the
  storage bucket at run time. Several callers can ask for the same part at once,
  and every one of them has to hear that it arrived. Geometry and exact shapes
  (and so the bin's previews) go through one fetch, `PartLibrary._ask`; in a
  browser every part file, geometry and exact shape, is fetched by the page
  itself (`_ask_page`, `PAGE_FETCH`: handed over as its bytes come and taken
  in one copy, where an HTTPRequest took a frame for each of its states: 7
  frames, 1 to 4 s, playweb; geometry too since fetchparts, 2026-11-08),
  `MAX_IN_FLIGHT_PAGE` (48) at once, where the desktop's HTTPRequest opens
  `MAX_IN_FLIGHT` (16). `fetchparts browser flow`
  (`tools/web/fetchparts_flow.mjs`, local only, recipe below) counts the
  engine's fetches of part files (none) and times a Technic car's 47
  fetched shapes against the build before. One asked for before the
  deployment has said where the parts live waits for it as geometry does
  (`_release_waiting`, `_next_exact`). A fault
  that may pass (no answer, 408, 429, 5xx: `may_pass`, `_answered`) is asked again after
  `RETRY_AFTER` (2, 6, 12 s), a 404 or the bucket's 400 is final, and a part
  the web catalogue marks `"exact": false` has its shape kept as none unasked
  (`fetch_retry_probe`'s 3023); a part asked
  for while it waits joins the wait, and a wait holds no place of the six open
  at once. A model's parts still not come once nothing of it is on its way are
  said once in the status bar ("27 bricks — 2 parts could not be loaded, and
  are kept in the file", `ModelStore.not_coming`); they stay awaited, so Save
  writes them where the file had them, the app's own files too, and one that
  arrives later is put down.
- `reading off the frame` (`PartLibrary._read_soon`, `read_ahead`,
  `mesh_here`; `Lbm.parse` without its meshes, `Lbm.make_meshes`;
  `Exact.keep_shape`): a part's geometry and exact shape are read from their
  bytes in GDScript, 1 to 50 ms a part, so what is wanted ahead of the frame
  that shows it is read off that frame: on a worker where there are threads,
  all that waits, the most wanted first, or in frames under `READ_BUDGET_MS`
  where there are none (`read_on_a_worker`); the meshes made and everything
  kept on the main thread, each frame what fits in `KEEP_BUDGET_MS` or
  `KEEP_SHARE` of the frame before's cost besides keeping, whichever is more
  (so keeping never buys itself more keeping), and said as a fetch
  is (`fetched`, `exact_fetched`). Through it: a
  tile's picture (`PartThumbnails._render` asks `request_mesh`, which reads a
  part on disk there and fetches one that is not), a fetch's answer
  (`_on_fetched`, `_on_fetched_exact`: still on its way until read), and the
  part under the pointer or the keys in the bin (`PartsBin._part_button`'s
  `read_ahead`: its geometry and its exact shape, which its first aim reads
  for its hinges on the click's frame). What wants one now still reads it
  there (`mesh_for`, `Exact.shape_for`). The shared model's viewer asks for
  every part's shape only where they are fetched (`Main._ask_shapes`):
  elsewhere the grab reads them on a worker. `watched_frames_probe` (in a
  window, about 3 min): the bin's search for three Technic parts, each taken
  by its tile and aimed, 8808-1 in the viewer, and its shapes landing as
  fetches answer four a frame, on a worker and paced, each frame against the
  same act warm. The editor's library is checked gone with the editor
  before the viewer opens: a library let go of is 270-300 ms of a frame
  (30,000 parts' entries), and the probe's own hold on it once put that in
  the viewer's first frame up. A person's viewer is a run of its own
  (`--view`, a page), and only `Main` makes a `PartLibrary`.
- `availability`: which colours each part was really moulded in, and the years it
  appeared in a set. Joined from Rebrickable's tables by `tools/rebrickable.py`
  at catalogue-build time; read by `PartInfo.colors` / `colors_recent` /
  `never_made_in()`; surfaced on the search line and as `check_design` advice.
- `what each colour is`: `assets/generated/colors.json`, written only by
  `refresh_catalogue.write_colors` (`build_meshes.py` calls the same function).
  Per colour: LDraw's code, name, values and finish; its LDConfig `group`
  ("internal common material" is 16, 24 and sticker film — `BrickColor.is_plastic()`
  says no); LEGO's `lego_ids` and `lego_name` from LDConfig's `// LEGOID`
  comments (185 colours: 71 is LEGO's Medium Stone Grey); `plain_code` for a
  rubber or canvas variant (Rubber Black is Black to Rebrickable and a shop); and,
  for the 210 codes the colour join reaches, `rebrickable_id` (+
  `rebrickable_also` where Rebrickable keeps two entries for one colour),
  `rebrickable_name`, `years`, `sets`, `current` (in a set within two years of
  the newest in the tables: 77 colours) and `matched_by`, the evidence.
  `bricklink`, BrickLink's colour number, for the 197 codes
  `tools/bricklink_colours.py` has one for (`PartLibrary.bricklink_colour`, which
  asks for the plain colour of a rubber one). That table was built once, on
  2026-10-12, from Rebrickable's colours page (the Internet Archive's copy: the
  live page is behind Cloudflare), the SetDB guide, BrickLink's own colour guide
  and LDConfig's LEGO numbers; its docstring says which evidence a pair needs.
  `HELD_BACK` names 12 colours a source pairs that the evidence does not bear
  out. Two of the hand-made table's 61 were wrong and were settled by the owner
  (2026-10-12): 41 Trans Medium Blue is 74, not 15 (Trans-Light Blue, LDraw 43),
  and 179 Pearl Silver has none, since 95 Flat Silver is LDraw 315. Any other
  colour has no number and a guessed one orders the wrong colour. `colour_matches()` is the join; see the gotcha below.
- `how often a part is really used`: `rebrickable.usage()` counts the distinct
  catalogued sets each part appears in and writes `in_sets` onto every part that
  joins. `PartLibrary.staples(n)` gives the most used, `PartsBin._usage_score`
  folds it into search ranking, and `Assistant._what_sets_are_built_from()` puts
  the top thirty in the system prompt.
- `how a kind of set is built`: `rebrickable.kinds()` measures, for every word
  that names 20+ real models, the parts those sets reach for *more often than
  sets in general* and the colours they build in — 267 kinds in 86 KB of the
  catalogue, over models only (see `set norms` below for what is not one). Each
  kind also carries `common`: its 40 most used parts by the share of its sets
  that use them at all, which lift cannot say — lift finds what makes a castle a
  castle, and a 1,895-part castle also has some 260 shapes, mostly ordinary ones.
  Both are counted in **sets, not lots**: counted by lot, a set with the 1 x 2
  plate in four colours used it four times, and the castle's share of 1 x 2
  plates came to 346%. `PartLibrary.kinds_for(brief)` matches a brief's words against it
  and `how_real_sets_build_this`, a tool, is how the assistant asks.
- `set norms`: what a real LEGO set of a given size is made of — lots, shapes,
  colours, how many of one piece is normal, shapes used once or twice, its main
  colour's share, and the share of its pieces as big as a 2 x 4 brick (`big`,
  sized through the one LDraw join by `rebrickable.piece_size`; a median 9-11%
  at every size) — measured over every catalogued model set by
  `rebrickable.set_norms(entries)` and written into the catalogue header.
  `PartLibrary.normal_for(parts)` gives the band; `Assistant._variety()` says
  when a design is well under it; the system prompt carries the whole table.
- `element numbers`: the LEGO element a part in a colour actually is —
  `3001` in red is `300121` — so a parts list is orderable rather than
  descriptive. `rebrickable.elements()` writes `assets/generated/elements.json`
  (0.9 MB, 41,376 pairs over 5,300 parts); `PartLibrary.element_for()` loads it
  lazily; `Inventory.Lot.element` carries it into the CSV and the booklet. The
  CSV also carries `lego_colour` (LEGO's name) and `rebrickable_colour`, last so
  the first eight columns stay where they were.

- `recent and favourite parts` (`src/ui/part_shelf.gd`): *Recent* and
  *Favourites* sit beside *All* in the bin. A part chosen (or picked off the
  model with G) goes to the front of Recent, 24 kept; right-click any part to
  keep it in Favourites, marked with a star. Kept in `user://part_shelf.cfg`,
  never under a probe (`PartShelf.keeps`), which points it at a file of its own.
- `palettes in the parts browser` (`PartsDock` "Palettes", palettes 12-22): under
  the studio's frame the bin below is out of sight, so the browser holds them,
  a place beside Favourites (`PLACES`), on a phone's strip or under More…
  (`_place_twins`). Chosen it lists every palette as a row (`in_rows`: its first
  entry's picture, its name, "12 parts, 1 sub-assembly"), New palette on the
  line under the chips; a palette open is a mode on the accent's ground
  (`DockBanner`): ‹, its name to type over, *Add ▾* and *More ▾* (`_menu_chip`,
  menus dressed by `BwMenu`), the same rows and words as the bin's. Its parts
  are the browser's own tiles keyed part/colour with the entry in `Cell.kept`
  (a click takes the part in its colour, a drag, a double-click and a
  right-click as any tile's); a sub-assembly is a tile with the sub-model mark
  (`_bind_assembly`, its picture `assembly_key`, the bin's), held whole by a
  click (`_take_assembly`, named by `PartsBin.unused_assembly`). The chosen
  entry is lit (`palette_chosen`); Delete or Backspace on a tile takes it out.
  Commands (Build › My collection; Find a command): `palettes`, `new_palette`,
  `palette_keep` (the selected parts into the palette open, or a new one),
  through `Main.palettes` and `PartsDock.palettes_act`. Another window's change
  is read once a second while Palettes shows (`_watch_palettes`).
  `palettes_probe` (1280 x 720 and 1440 x 900 through the frame; `--phone` at
  390 x 844 for the Parts sheet).
- `palettes` (`PartShelf` palettes, the bin's *Palettes*; APP_UX6 palettes):
  Studio's custom palettes. *Palettes* sits after Favourites, its count on it;
  chosen it lists the person's palettes (a row each: a picture of its first
  entry, its name, "12 parts, 1 sub-assembly") under a line with *New
  palette*. New palette makes "Palette" (in the reader's language) and opens
  it with its name chosen in the line's field, so typing names it (Return or
  leaving the field renames). An open palette's line: ‹ back to the list, the
  name, *Add* (the part in hand in its colour; the selected parts each in its
  colour; the selection as one sub-assembly, its name asked, the selection's
  own assembly name first) and *More* (take the one chosen out, a
  sub-assembly asked first; rename a sub-assembly; delete the palette,
  asked). Its parts are tiles keyed part/colour as a set's are: a click takes
  the part in hand in its own colour, a drag puts it on the model, a
  double-click replaces, a right-click keeps it in Favourites (Favourites is
  as it was). A sub-assembly's tile (`_assembly_cell`, the sub-model mark in
  its corner, drawn whole by `PartThumbnails.offer_group`) holds it whole once
  its shapes are here (`construction_chosen`, as a technique), and put down
  it is one assembly of its own name, a number after it where the model has
  that name at any depth (`_unused_assembly`), never another copy of one.
  Opening Palettes starts from no words, as Fits and Like this do. Kept in
  `user://palettes.cfg` (`PartShelf.palettes_file`), apart from the shelf so
  choosing a part never rewrites them; written beside and renamed into place
  on a computer. Two windows or tabs never lose a change: every palette and
  entry has an id, what is taken out is remembered by id (`gone`), every
  change reads the file again and merges (`_load_palettes(true)`,
  `_merged`), and a window that finds its own additions missing (the web's
  late copy of another tab's older write) writes them back; the bin looks at
  the file once a second while Palettes shows (`_watch_palettes`), and
  counts them on the chip whatever shows, so a palette the person's Claude
  makes over MCP (mcppalettes) is counted at once. A tab
  left open on an older build after an update keeps what a later build
  wrote: words it put on a palette or an entry, and entries of kinds it does
  not know (`_later`, never shown, written back whole). A file that cannot be
  read is kept beside it (`palettes.cfg.unreadable`) before a change writes
  over it. A session reads and changes the same palettes through the same
  file (`palettes` and `edit_palette`, `PaletteTool`; see mcp.md).
  `palettes_probe` drives the browser's (above) since 12-22; the bin's is the
  same file and words, shown where the bin is.
- `techniques in the bin` (`src/ai/techniques.gd`, the bin's Techniques):
  *Techniques* sits after Recent, Favourites and Palettes, the assistant's worked
  constructions (`Techniques.all()`, 91 on 2026-10-24) under their
  `Techniques.GROUPS`, one a row with its picture (`PartThumbnails.offer_group`,
  drawn once a colour and cached as a part's is) and its one-line reason
  (`Techniques.reason`, the first sentence of its *why*), titled as words
  ("Door in a wall", `Techniques.title`). What is typed finds them, best
  first (`Techniques.found`): every word in a construction's name, group or
  use, whole, through its plural or as a word's start or end, worth most in
  the name; the groups with the best first, the best first in each. walk256
  TQ1: "door" led with columns and an awning, and "stairs" found nothing;
  `technique_search_probe` asks 18 queries written before the change, each
  needing its construction in the first three rows (12 of 18 on base, 18 of
  18 now). A row chosen is read as a design's words are, by an
  assistant of the bin's own (`Techniques.as_ldraw`, never the one designing),
  into LDraw lines and back (`Carry.from_ldraw`, the path a paste takes), and
  held whole (`EditVerbs.hold`): R turns it, a click puts it down, one undo
  takes it all back. The colour in hand stands in for its main colour
  (`Techniques.main_colour`, the colour most of its parts are in). Typed,
  the rows are the only thing listed: the grid's growth reads the list it
  shows (`PartsBin._display`), let go for rows of the bin's own
  (`PartsBin._empty_for_rows`, Techniques and Palettes); from rel-m267 to
  rel-m276 the last search's parts came in above the rows and the window's
  row stood 2,600 px down (bintech). On a phone the Parts sheet goes with
  the pick, as it does for a part (`PhoneShell._held_whole`); a tablet's
  stays beside the model.
- `new parts in the bin` (`PartsBin.newest`, the bin's *New*; APP_UX7
  binrow): Studio's bin opens on a New parts palette. *New*, after Palettes,
  lists every part the catalogue has first made in its latest two years
  (`NEW_YEARS`): the latest year any part was first made in, read from
  `PartInfo.first_year` (catalogue.json's `years`, Rebrickable's set
  inventories), not the calendar's, so a catalogue made in January still has
  the year before's; 282 on 2026-11-08, 2025 and 2026. The newest year first,
  within a year as All lists them, staples first (`_sort_for`); no fold, every
  part in plain sight. Its tooltip and status line name the two years ("282
  parts first made in 2025 or 2026, the newest first"); words typed narrow it,
  as a shelf's do; building from a set it picks among the set's parts. A
  catalogue with no years (a clone without the Rebrickable tables) has no New
  chip. Every shelf, All, Recent, Favourites, Palettes, New, Techniques, Fits
  and Like this, is in the chips' window unscrolled at any width
  (`_fit_shelves`): the shelves wrap, the window shows every row they take
  (two at least in a column 700 tall, one in a shorter one), and where leaving
  their counts off saves the shelves a row, they say their names alone. The
  room is worked out with two digits kept for each count, so a part chosen or
  kept never moves the parts under the pointer. The categories after them
  scroll. At 1280 x 720 with Stress open the window was one row and Like this
  sat under it (appux7's walk). `binrow_probe` (1400 x 900; the window made
  1280 x 720 and 1024 x 768 in turn; through the sign-in screen, .env; at
  the walk's two sizes binstay too: Stress opened beside the open bin and a
  2 x 4 clicked, the bin where it was),
  `binrow_phone_probe` (390 x 844), `binrow_tablet_probe` (1024 x 768, and
  `PROBE_SIZE=768x1024` upright: the parts panel down the left within 56% of
  the window, as `tablet_flow` asks).
- `rare colours in the bin` (`PartsBin._swatch_tip`, `PartLibrary.sets_in_colour`;
  APP_UX7 rarity): with a part in hand, a colour's swatch tooltip says in how
  many sets the part comes in it, "3001 comes in it, in 1,011 sets", and in
  three sets or fewer (`RARE_IN`, BrickMissing's) "in 2 sets: rare in this
  colour". The counts are Rebrickable's set inventories as the shards hold
  them, a set's own parts and its figures', no spare alone, not what a pack
  has only through a set packed in it, none of theme 746's database sets:
  `tools/collection_data.py` writes them beside the shards as
  `assets/generated/sets/colours_NN.json` (64 files by the part's number; a
  full run, or `--colours` from the shards written). Not in the start: all of
  them are 104 kB brotli. The desktop reads its own; the web fetches a part's
  file from the deployment's `/sets/` (deploy.sh copies them with the shards)
  and the tooltips are said again when it is in (`colour_sets_came`). A count
  of 0 says nothing (silence), and a colour the catalogue's list says the part
  was never made in but a set has gets the dot and its sets (7049b's Black,
  108). `rarity_probe` (1400 x 900, the window made 1280 x 720; through the
  sign-in screen, .env) rests on the swatches as a person does and reads the
  tooltip up; `tests/test_collection.py` counts ten parts in a colour straight
  off Rebrickable's tables (`tools/minitest.py tests/test_collection.py`);
  `tools/web/bin_flow.mjs` step 5 reads Red's sentence in a browser against
  the deployment's own file.
- `find a part from a photo` (`src/net/brickognize.gd`): the camera in the
  bin's search field. The first press says the photo goes to Brickognize, a
  third party that may keep it and train on it (their terms, read 2026-10-24),
  and that nothing is sent until a photo is chosen (`ShellPrefs` `photo_told`,
  once a device); then the picker (`PickImage`, the camera on a phone; on
  the desktop Godot's file dialog, opened where the last picture was
  chosen from, else Pictures: see `where a chooser opens`). The question
  and the chooser are in the app's look (see `the app's dialogs and
  menus`). The
  photo, at most 1024 px, is posted to `api.brickognize.com/predict/parts/`
  from wherever the app runs (CORS `*`, no key; `connect-src` in
  `tools/deploy.sh`); its BrickLink numbers become parts here by
  `PartLibrary.by_shop` (LDraw's "BrickLink 3062" keyword, else the number,
  else the mould under a letter) and show as the bin's results, each with how
  sure Brickognize is. The colour it sees is asked for too
  (`predict_color=true&top_k_colors=1`, `Brickognize.colour`, a BrickLink
  colour number through `PartLibrary.by_bricklink`) and taken in hand, as an
  element number's is, where it is at least `COLOUR_LEAST` sure, and the
  line says "in Black": a black slope's photo came back in the red in hand
  (walk256 S3). `photo_search_stub_probe` answers Black at 0.81 and 0.12 and
  none; `bin_flow.mjs` sends the blue 3039 fixture live and reads the colour
  in hand turn blue. Offline, refused, garbled or empty, the status line says
  so in words.
- `the app's dialogs and menus` (`Look.dialogs`, called first in
  `Main._ready`): every dialog of the engine's (AcceptDialog,
  ConfirmationDialog, FileDialog and the questions a FileDialog asks
  itself: Create Folder, the overwrite question) has the panels' dark face
  (`Look.FACE`), faint edge and round corners for its frame, title bar and
  body, on the desktop and the web; every menu (the menu bar's, a part's,
  every list's) on both, and on the desktop every popup (the colour
  picker's) too. Put in the default theme before the first window is made,
  so it reaches every one; sizes stay the engine's. A menu's rows
  (`Look.menus`): the row under the pointer or the keyboard's focus is
  `Look.ROW_LIT` edged in `Look.ACCENT`, a greyed row's words and every
  key `Look.GREYED`, so every state reads 4.5:1 or better off the window's
  pixels (APP_UX A2: a greyed row with the focus was a blank bar, its words
  the highlight's grey). `keysheet_probe` reads every row of the six menus
  in each state (normal, under the pointer, focused, greyed, greyed and
  focused); it read 1.94:1 at worst before. `tools/web/desktop_same.mjs`
  needs a base build with keysheet's menus from then on.
  walk256 DS1 (2026-10-25) found the photo search's question, Build
  together and the choosers in the engine's grey. `dialog_look_probe`
  opens each as a person does (Render's panel gives the face), then pops
  up every other dialog and menu in the window and reads them all: 134 of
  its checks failed on desk263's build, none after.
- `buttons seen and read` (`Look.buttons`, called first in `Main._ready`
  beside `Look.dialogs`): every button of the engine's (Button,
  OptionButton, MenuButton) and every tab not chosen is edged in
  `Look.OUTLINE` (the tick boxes' outline, #d4d9e2), inside its own box,
  so nothing moves; the engine's fill alone, black at 60% on the dark
  face, was 1.0:1, and "Start a session", Cancel and Join read as words.
  A dialog's default (any AcceptDialog's OK with a choice beside it: a
  question's, a FileDialog's, and a plain dialog's with a button added by
  its OK, as Reference picture's Done, Send feedback's Send and Pattern's
  Put them down, 1.2 to 1.7:1 as their Cancel was until uifix) is
  `DefaultButton`, a type variation of Button in `Look.STRONG` with white
  words, told apart from the rest; a lone OK is not marked; Render's strong button is the same
  blue (its words were 3.4:1). A chosen tab or segment is `Look.CHOSEN`
  (the accent at 65%; at 38% it was 2.0:1). The panels' own faint edges
  (the model bar's, the toolbar's choosers, the library's and
  collection's tabs, the figure builder's cells, the parts rail's line)
  are `Look.OUTLINE` too. On the desktop and the web: the web's main
  window changed with it (the parts tiles, the model bar), so
  `desktop_same.mjs` takes a base build with contrast270 in it from then
  on. `contrast_probe` (extends `dialog_look_probe`, the same windows plus
  the main window and its fifteen main panels) reads every button off the
  pixels: its edge or fill 3:1 on its face on the side it is best told
  on, its words 4.5:1 in their own colour on its fill and drawn 3:1, its
  picture 3:1, a question's default 3:1 from the rest; a flat button, a
  link, a tick box or a toolbar's faceless button is its words or
  picture. 307 of 653 buttons failed on rel-m176, none after
  (2026-10-26). The app has one theme, its dark one.
- `where a chooser opens` (`OpenFrom`, `ShellPrefs` `open_folders`): on
  the desktop every file chooser opens in the folder the last file of its
  kind was chosen from, while it is there; else a picture (the photo
  search's, Print's, LEGO Art's, the page editor's) in Pictures, a model
  (File, Open, From a file) in the folder the last export went to
  (`SaveTo`) or Documents, a 3D model to brickify and a shop's list for My
  collection in Downloads, where a browser saves them; never the install
  folder, where Godot's own dialog starts. The sticker sheet's Save is the
  Save dialog every export has (`StickerSheetDialog.save_sheet`, `SaveTo`).
  `picker_folder_probe` opens each and chooses a file in it.
- `a part asked for by number` lists its own family first: `3023` gives 3023b,
  3023a and the 3023 prints before 30236 or the 30239 spider (`NUMBER` in
  `_match_score`). And only them: digits that number a part here match
  numbers only, never words in a name or keywords (`PartSearch.ranked`,
  `as_words`), so 3648 is the two gears and not the torsos of set 3648
  ("Set 3648" in their keywords), nor 3001 a torso printed with a 3001 brick
  (walk256 S3); digits no part is numbered by are still looked for as words,
  as a BrickLink number in keywords is. `search_probe` `_only_numbered`, 12
  numbers in the bin's search and the assistant's.
- `thumbnails of light parts` are lit less (`PartThumbnails._light_for`), so a
  white part has a top and sides instead of one flat silhouette.

## How to reach it

```sh
godot --path .     # press P, or the Parts list button, then type
```

The bucket behind `mesh fetch` is `PARTS_URL` in `.env`, also announced by
`GET /api/account` as `parts_url`.

## How to check it

Static: the catalogue itself is built by `tools/refresh_catalogue.py` (see
[pipeline](pipeline.md)); nothing static covers the ranking.

Runtime:

```sh
godot --headless --path . --script src/dev/search_probe.gd          # what it returns; names as LDraw writes them (Théoden, 90°)
godot --headless --path . --script src/dev/search_probe.gd -- --catalogue=PATH  # a corrected catalogue, before it is swapped in
tools/probe.sh search_rank_probe   # the search's order
tools/probe.sh partsdock_probe --search        # the parts browser: 30 queries' first results p95 under 50 ms; 20 builder queries' part in the first row; "red 2x4"; 3001's prints fold and open; Favourites; Slope; a pool of tiles, not 28,000
tools/probe.sh dockfill_probe --pictures=DIR   # the old bin's Techniques, photo search, colour sets, element colour and New, in the parts browser (add PROBE_SIZE=390x844 and --phone for the phone's width)
PROBE_SIZE=1280x720 tools/probe.sh partsdock_probe --pictures=DIR --place  # mounted where the parts column is: dark, light, a search, versions, a list; 60 rows scrolled with pictures under 16.7 ms; 3001 dragged and clicked from the dock and from the bin, Save's bytes the same; a tile clicked first in Recent (PartShelf.recent), the Recent chip listing it first (reds19, handbuild's)
PROBE_SIZE=390x844 tools/probe.sh partsdock_probe --pictures=DIR --phone  # as the phone's Parts sheet
godot --path . --resolution 1280x860 --script src/dev/bin_techniques_probe.gd  # Techniques: window in a wall onto a wall, three more; shots/bin_techniques/
tools/probe.sh palettes_probe                  # Palettes in the parts browser under the frame: Castle made by New palette and Add, 12 parts in their colours and Gatepost whole; in the file and in the app started again; another model opens it in 2 presses, a part in hand in its colour, Gatepost put down whole as one assembly, one undo; Favourites unchanged; More's Take out, Delete on a tile, New parts palette renamed and deleted (asked), Keep the selection in a palette; two windows' changes merged; a later build's entries and words kept, a damaged file kept beside it; shots/palettes/ or --pictures=DIR (PROBE_SIZE=1440x900 too; PROBE_SIZE=390x844 -- --phone for the Parts sheet)
godot --headless --path . --script src/dev/technique_search_probe.gd  # 18 queries, each's construction in the first three rows; titles as words
godot --headless --path . --script src/dev/photo_search_stub_probe.gd  # the camera with Brickognize stubbed on 9061: told first, nothing sent, every failure in words
godot --path . --resolution 1280x860 --script src/dev/photo_search_probe.gd -- --keep  # Brickognize live: 5 parts drawn by ModelShot, at least 4 right in the first three
tools/probe.sh dialog_look_probe -- --shots=DIR  # every dialog, chooser and desktop menu in the app's look, read off the window's pixels (108 on 2026-10-26)
tools/probe.sh picker_folder_probe                # every chooser in Pictures, Documents or Downloads first, then where its kind last came from
tools/probe.sh contrast_probe -- --shots=DIR      # every button's edge 3:1, words 4.5:1, a question's default told apart (653 buttons on 2026-10-26); -- --main-only --every lists each
node tools/web/bin_flow.mjs --url=http://127.0.0.1:9063/ --out=DIR   # both in a browser at 1280 and 390 (serve.py on 9063 --parts assets/generated/parts --delay 0; Brickognize live): the window typed, its row first and in sight, held, put down (a tap on a phone, the sheet gone), undone
godot --headless --path . --script src/dev/vocab_probe.gd           # the words a builder types
tools/probe.sh search_rank_probe -- quality   # + 26 words builders type (snot, erling, macaroni, 2x4...) each in the first three; a size alone the brick first; "1x4 brick" and six more, that family on the first eight tiles
tools/probe.sh bin_names_probe                # every tile in sight named in words and fitted, no two alike, its part drawn while it waits; shots/bin_names/
PROBE_SIZE=1400x900 tools/probe.sh bin_names_probe
tools/probe.sh fits_probe                     # Fits: twelve pairs each in the first five; the part in hand; typed words narrow it
tools/probe.sh likethis_probe                 # Like this by Replace…: ten parts each with its footprint and kind in the first five; 3001's Plate 2 x 4 in its first 12; it and Fits follow the selection; a swap in 3 actions, one undo; the Parts page back from Model; shots/likethis/
tools/probe.sh likethis_phone_probe           # the same with taps on a phone, Replace… on the part's sheet a fingertip
tools/probe.sh likethis_tablet_probe          # and on a tablet
tools/probe.sh likewords_probe                # Like this and Fits after a search start from no words, its list as on an empty one; "curved" narrows it, said; All gets its words back; shots/likewords/ (PROBE_SIZE=1400x900 too)
tools/probe.sh words6_probe                   # "plate 1 x 1" and "1x1 plate" list 3024 first and 6141 next in the bin and search_parts; the walk's 30 words keep their first part in both; 87087, 4733, 30414 tooltips say the studs on top and on the sides, and search_parts says each part's size as its tile does; "cut away" on F1's sheet keeps the box, sphere and cylinder; shots/words6/ (PROBE_SIZE=1280x720 too)
tools/probe.sh bin2_probe                     # only parts made in Sand Green; Prints off; List rows; a double-click replaces three bricks, and puts two pins in a beam from Fits; "1x4 brick" bricks first; 8841-1's Balance booklet, each step's parts first; the toggles kept over a restart; shots/bin2/
PROBE_SIZE=1400x900 tools/probe.sh bin2_probe
# the tiles on the web, on a slow network: drawn as the bin opens, and from the first frame of a search typed (local only)
PARTS_URL=http://127.0.0.1:8893/parts/ tools/export.sh web
node tools/web/bin_tiles_flow.mjs --build=build/web --port=8893 --parts=assets/generated/parts --out=shots/bin_tiles
godot --headless --path . --script src/dev/print_search_probe.gd    # a print by what is on it; plain parts unmoved
godot --headless --path . --script src/dev/search_quality_probe.gd  # how much is worth reading
godot --headless --path . --script src/dev/inventory_probe.gd       # parts lists of known models
godot --headless --path . --script src/dev/fetch_probe.gd           # every caller hears it arrived
godot --headless --path . --script src/dev/fetch_retry_probe.gd     # a failing host on 9191 (-- --port=N): asked again, said once, saved and autosaved whole; the deployment asked again where parts live
node tools/web/fetch_retry_flow.mjs --url=http://127.0.0.1:9195/ --out=DIR   # the crane in a browser, its fetches cut then 503; a part 404s and the tab reloads with it still awaited (needs serve.py on 9195)
# every part file through the page's own fetch, none by HTTPRequest: 42022 Rally Racer's link (47 of its 71 shapes fetched)
# at a laptop's size on broadband and a phone's on a phone network, against the build before, ABBA (local only)
node tools/web/play_flow.mjs --write-house=DIR/house.mpd   # playweb's house, the model the frame bar was measured on
tools/web/serve.py build/web 9821 --parts assets/generated/parts --delay 0 --compressed --share F3tchP4rts=vendor/omr/files/42022-1_Rally-Racer.mpd --share H0useFl0w1=DIR/house.mpd
tools/web/serve.py BASE/build/web 9822 --parts assets/generated/parts --delay 0 --compressed --share F3tchP4rts=vendor/omr/files/42022-1_Rally-Racer.mpd --share H0useFl0w1=DIR/house.mpd
node tools/web/fetchparts_flow.mjs --url=http://127.0.0.1:9821 --base=http://127.0.0.1:9822 --house=H0useFl0w1 --rounds=2 --out=DIR   # 0 by the engine; whole; the car and the house each no longer a frame than the base (mean, file in hand to every part here + 3 s); the car's shapes in half the base's time
godot --headless --path . --script src/dev/availability_probe.gd    # what was really made, and silence otherwise
godot --headless --path . --script src/dev/variety_probe.gd        # whether a model reads as a set
godot --headless --path . --script src/dev/usage_probe.gd         # whether search leads with the part sets use
godot --headless --path . --script src/dev/search_rank_probe.gd   # 68 held-out queries and 31 in builders' names (BrickLink, Rebrickable, Technic, element numbers in their colour), bin and search_parts, top 3 at 90% each; a first keystroke under 50 ms
godot --path . --resolution 1280x860 --script src/dev/bin_fold_probe.gd  # prints folded under their part, opened, folded, typed; shots/bin_fold/ (PROBE_SIZE=390x844 too)
godot --headless --path . --script src/dev/kinds_probe.gd         # whether a castle knows it is arches
tools/check.sh --network    # adds remote_probe: geometry over the wire
```

Techniques prove it when `bin_techniques_probe` exits 0: every construction
listed under its group, "window in a wall" typed in the search key by key, its
row first and in sight with no part tile among the rows, clicked where it is
and held whole (17 parts) with the
colour in hand where its red was, R turning it through four quarters, a click
putting it on the wall's top in the wall's line, the model checking as a design
does, and one undo taking all 17 back; then "smooth diagonal", "round tower"
and "corner on a turntable" likewise on the ground. Look at
`shots/bin_techniques/tab.png`: each row's picture is the whole construction.
The photo search proves it when `photo_search_stub_probe` exits 0 and
`photo_search_probe` says at least 4 of 5 (5 of 5 on 2026-10-24: 3001, 3039,
3062b, 3069b, 3700); the live one needs Brickognize up, so it is in
`tools/suite/out.txt`. The photos it draws are kept in `tests/fixtures/photos/`.

Proves it when: each exits 0 with no `FAIL`. `search` prints its answers for a
handful of queries — read them, they are the point. `vocab` is the one that fails
when the index stops answering a plain English word.

For the bin, launch the app, press `P`, type "wedge": the results are parts whose
titles contain it, drawn in the current colour. `print_search_probe` asks
"brick 2x4", "plate 2x8", "2x4 brick" and "cheese slope" and reads what leads
(none types "2X4" in capitals now: handbuild_probe did, until 12-11), and
`partsdock_probe --search` the browser's 20 builder queries; the rest of the
panel is hands-only, so say so rather than claiming it. The palette below
it is covered by `colour_probe` (windowed, in the suite): the short palette has
today's colours and not retired ones, every one of the 320 can be pressed and
held, the eyedropper on a retired colour shows it chosen, and the held part's
colours carry the dot. It leaves `shots/palette.png` — look at it.

The sketches' cost is `bin_sketch_probe` (windowed, about 2 min; headless it
stands in for the web's script, every tile staying its sketch): "32" typed,
whose first page is baseplates, then "3", "6", "brick" and "32" again, each
frame timed with the sketches' share of it (`PartSketch.spent_usec`), none past
the grab's 24 ms, none drawn again as the pictures land and fade in, and each
search said in its parts. `--shots=DIR` keeps `sketches.png`, every kind of
sketch at the bin's size, larger and halfway faded: put it beside another
run's to see the look kept.

Each key typed in the bin's search is `bin_keys_probe` (windowed, about 4
min; `bin_keys_phone_probe` lays it out for a phone, 390 x 844): ten searches
a builder types ("brick 2x4", "slope", "technic beam"...), a key every 180 ms,
each key's longest frame of its own under 33 ms (three times that past the
box's cores), said in its parts. Every key freed 64 tiles and made 64, and
searched, sketched and fitted names on the frame: 28-263 ms a key at 1400 x
900, 114-155 on a phone (bintiles). A key's search is made on a worker where
there are threads (`PartsBin._seek`: `_searched`, `_kept_of`, `_folding`, and
the first page's sketches `_sketched` and names `_named_ahead`, of nothing
of the bin's) and listed in the first frame after it is done; the first of a
run searches a word few parts have on the main thread first
(`WorkerTasks.first_here`). A sketch planned there is drawn as one mesh
(`PartSketch.plan`, `draw_plan`), the same picture as one drawn a step at a
time to within 1 of 255 (8 edge pixels of 263,296 more). The tiles a list
showed are kept and bound to the next list's parts (`_keep_tiles`,
`_tile_for`, `_bind_tile`), a part listed again keeping its tile, and a
tile's +N badge kept with it, hidden while its part folds nothing (made and
freed each key, the badges cost 3-5 ms of "slope"'s frames); tiles that
must come into the window come in the rows in sight first and the rest of
the page a frame on, the grid held as tall meanwhile (`_shown_at_once`,
`_hold_page`, `_show_coming`). Each name is fitted once, as it is told apart
(`_tell_apart`), and told apart again once its tiles are laid out
(`_tell_apart_soon`). `--said=FILE` writes each key's first page tile by
tile and `--shots=DIR` a picture of each search, to put a run before a change
beside one after it. In a browser, `tools/web/bin_keys_flow.mjs` types the
same ten into a local export, each frame timed up to `gl.finish()`, a frame
long in WebGL said with the calls it was long in.

The previews are covered by `placeholder_probe` (windowed, in the suite, also
the minifigure builder's grid and slots):

```sh
xvfb-run -a godot --path . --resolution 1400x900 --script src/dev/placeholder_probe.gd
```

`colour_probe` and `placeholder_probe` both open the parts bin by its rail
first, as a person does. A 1400-wide window is about 1520 units, short of the
1600 that holds both columns beside the model, so the columns take turns and a
first visit shows the assistant with the bin folded. A folded bin has no tile in
sight and draws no previews, which is right; until 2026-10-12 both probes read
it as previews never drawn and no tiles in view (#98).

Proves it when it exits 0: the bin opens from its rail, a fresh grid starts all
placeholders, every tile in
sight becomes its picture with no cell changing size, a grid scrolled to row 40
before anything is drawn draws the rows in sight before the screenful below and
none of the 130-odd far below or scrolled past, two parts with no geometry end
as "no preview", once drawn no tile is processing or shimmering, and a colour
picked by its swatch leaves no tile in sight blank or shimmering before each
is its new colour's picture, in the same tiles. It leaves
`shots/placeholders/desktop_*.png` (loading, loaded, failed) — look at them.

On the web, with the network slowed so the waiting shows (export with
`PARTS_URL` set so every part is reachable; the flow starts
`tools/web/serve.py --parts`, which answers `/api/account` as the deployment
would and serves `/parts/*.lbm` late, and counts what it served):

```sh
PARTS_URL=http://127.0.0.1:8761/parts/ tools/export.sh web
node tools/web/placeholder_flow.mjs --build=build/web --port=8761 \
  --parts=assets/generated/parts --out=shots/placeholders
```

Throttling with Playwright's `page.route` instead saw none of the app's
fetches: a run scrolled 4,680 parts deep and counted nothing. A `context.route`
on `.lbm` does see them today (`fetch_retry_flow.mjs`, 2026-10-20), on a local
export and on the deployment's bucket alike.

It scrolls the bin and the builder's heads and photographs each mid-load and
after (`shots/placeholders/web_*.png`); it fails only on a script error or if
nothing was fetched. Whether the waiting looks right is for a person to see.

## Gotchas

- **A one-pixel line can vanish.** The app is drawn at 0.875 of its design
  size in a 1400-wide window (and the browser's own scale on top), so a hard
  1 px line can fall between two rows of pixels and cover neither: the "no
  preview" brick lost its top edge that way. Draw thin strokes antialiased, or
  as filled rects at least 1.5 wide.

- **A tile clipped out of the bin is still on the window.** Godot culls a
  canvas item only once it is off the window, not when a scrolled parent clips
  it, and the shimmer reads `TIME`, so a waiting tile anywhere on the window
  has every frame drawn. In a 1280 x 860 browser the bin's first row out of
  sight sat under the colours, and the page drew every frame standing still,
  a second of software rasterising each (idle_check: 16 of 16; on the desktop
  at 1280 x 860, idle_probe 62 of 62). Only tiles in sight shimmer now
  (2026-10-11); `placeholder_probe` still finds every tile in sight shimmering
  while it waits.

- **A picture of a part is a frame of the whole window.** The next screenful
  below, drawn ahead so a scroll finds it, is pictures nobody sees, and each
  drew the model again: the first part taken in hand resized the palette and
  a dozen of them kept the castle drawing for 23 s with the pointer still.
  Tiles out of sight are drawn, and handed their pictures, only in a frame
  drawn anyway (`PartThumbnails._next_job`); tiles in sight as before.
  `idle_probe -- --model=res://models/castle.ldr` is the check. And the
  pictures in sight are drawn eight to a frame, each in a stage of its own
  (`PartThumbnails.STAGES`, a viewport, world, camera and holder each): one
  a frame, a screenful took 25 to 45 s to fill in a browser drawing in
  software (2026-10-13). `placeholder_probe` has the 16 tiles in sight drawn
  in 4 frames, before any of the next screenful.

- **A grid rebuilt with the same number of cells is a different grid.** A new
  colour rebuilds every cell in the same places; `ThumbTile.Sight` compares the
  first and last cells by identity, or it would keep watching freed tiles and
  the new ones would shimmer for ever.

- **"Dim what the part was never made in" dims nothing on the parts people
  use.** All forty most used parts have a partial colour list (some of their
  colours have no LDraw counterpart), and a partial list can never say
  "never". So the palette marks positively — a dot on each colour the part is
  known in — and dims only where the list is complete.

- **"Another way" was the whole question.** A search result said a part had
  "N studs on top and M facing another way", which is true of a bracket, a
  headlight brick and anything with a stud underneath — and whether the part
  does the job in hand then cost an `attachment_points` call. It says which
  way now: `87087` is "1 stud on top and 1 facing sideways", `99207` is "2 on
  top and 4 facing sideways". Named in the part's own frame and not the
  world's, because an unplaced part has no world and `rot` decides where it
  ends up, so "+x" would be a claim about something nobody has chosen yet.

- **A name can only say so much about a part.** Ranking built out of plainness,
  qualifiers, prints and sizes cannot tell you that 3062b, "Brick 1 x 1 Round
  with Hollow Stud", is in 4,496 sets while 71075a, named just as plainly, is in
  seventeen. Over 35 ordinary queries: **12 led with the part real sets use most
  and the leader carried 71% of the usage the best match had; 16 and 81% once
  `in_sets` counted.** It fixed "round brick 1 x 1", "hinge" (4625, 190 sets ->
  3937, 2,174), "antenna" (104, 5 -> 3957a, 918) and "jumper" (1745, 367 ->
  87580, 2,941).

  Two disciplines hold it up, both asserted. **It promotes and never demotes**:
  5,988 of 29,479 parts join to an inventory, so a zero is silence. And it is
  **capped under the weakest name tier** (100 against 140), so "plate 4 x 4"
  still leads with the 4x4 in 3,603 sets, not the 2x4 in 7,969. Filling the gap
  with explicit zeros to push down parts no set contains moved 221 parts and
  changed no ranking; it is not here.

  Score a ranking against the same usage number the ranking reads. The first
  diagnostic counted inventory *rows* and reported 3023 in "25,944 sets" and 7891
  in none; the honest figures are 9,285 distinct sets and 1.
- **The one join between the libraries is `rebrickable._matcher`.** Colours and
  usage both need to know which Rebrickable part an LDraw id is, and two copies
  of a join drift apart. Extracting it changed nothing: 6,419 parts with colour
  lists and 40,474 element pairs before and after, **0 answers different** — the
  check that made the refactor safe to keep.

- **Lift, not count, or every kind of set is the same list of plates.** Counted
  plainly a castle and a spaceship are both mostly 1x2 plates — true and useless.
  Dividing by what sets in general do gives a castle the arch door at **26x**,
  arched window panels at 15x, lattice windows at 14x, in tan and pearl gold; a
  spaceship the round brick with fins at 9.5x, 2x2 brackets at 7x, in white and
  grey. `kinds_probe` asserts the thing that could fail: **a castle and a
  spaceship share 0 of twelve parts.**

  Four defects it found, each fixed in the data: LDraw files Duplo train track
  under "Train", so `train` led with two Duplo tracks at 70x; minifig
  accessories took the top four places for `pirate` and buried the hull, so
  categories split what a set is *built from* from what it *carries*; 68 entries
  across 367 kinds had lift <= 1.0, the thinner kinds padding their twelve out
  with ordinary plates; and `REAL_MODEL = 20` parts, or the kinds are keychains,
  backpacks and Adidas shoes. Only parts that join to a placeable LDraw id, which
  is asserted over all of them.

  **A kind of thing is a meaning, and the meaning is not in the inventories.**
  Generic words got through — `large`, `play`, `version` — and it mattered because
  the most specific-looking kind goes first, so "a large castle" led with `large`
  over 88 sets instead of `castle` over 175. Dropping kinds whose parts are not
  distinctive was measured and **refuted**: `play` tops out at 190x and `version`
  at 121x, above castle's 26x, while `farm` is 3.3, `car` 4.2 and `fire` 4.5. So
  `NOT_A_KIND` is a word list, 343 kinds, and the probe asserts both halves.

  **It arrives with the brief, not as a tool to call.** Measured twice on this
  project: a capability a design can get by without is one it never uses — it
  reached for sideways building because a smooth sign face is impossible
  studs-up, and never for a wedge plate across three runs. `opening_for()` puts
  it in the first message; a revision naming no kind gets nothing, asserted. It
  admits ignorance: a lighthouse matches nothing and says so. A prefix match at
  4+ letters makes "spaceship" find `space`, the word real sets use.
- **The prompt now says what a set is made of, not what I think it should be.**
  Every other piece of advice in it about what to reach for was mine: tile a
  roof, curve a bonnet, use a bracket for a sign. `_what_sets_are_built_from()`
  is the catalogue counting instead, and the first thing it says is not advice at
  all — **a LEGO set is mostly plates.** Eight of the ten most used parts are
  plates; the 2x4 brick everyone pictures is number 22. A design reaches for what
  it remembers, and what a model remembers about LEGO is bricks.

- **"Does it read as a set" is measured, not judged.** Banded by size over 8,243
  models: one of 350-800 parts has about 158 part-and-colour lots, 123 shapes, 19
  colours, and at most about 23 of any one piece. `models/station.ldr` is the
  fixture because it provoked this — 535 parts, 45 lots, 30 shapes, **86 of one
  brick**: the right size, the wrong texture, and nothing said so.

  **A multiple of the median read like a tolerance and was not one.** Firing
  below 0.6x the median shapes and above 2x the median repeat fires on **29-34%
  of real LEGO sets**, measured against the same inventories the norms come from.
  A third of real sets told they are repetitive is noise, and this project holds
  advice to the standard that it must not fire on good models. The bands carry
  their tails now — 5th percentile for lots, shapes and colours, 95th for the
  largest lot — which is **9.1% of real models overall, worst band 10.2%**. The
  medians are still what gets *reported*, because "a real set this size has
  about 123 shapes" is the useful sentence; the percentile only decides whether
  to speak.

  **A tail is only as good as the population under it.** The norms were first
  measured over every set, and the thinnest sets of every size are not models:
  mosaics, LEGO Art, DOTS, bulk tubs, education packs, Duplo. Over 1,800 parts
  that put the 5th percentile at **21 shapes** (2,305 tiles in two shapes is a
  "set") and the 95th of one piece at 660, so a 1,828-part castle with 30 shapes
  and 320 of one brick was told nothing at all. `rebrickable.NOT_A_MODEL` leaves
  them out by theme, and `NAMED_NOT_A_MODEL` by name for the ones filed
  elsewhere (Creator bulk tubs, a film character's mosaic). Decided by what the
  product is, never by how varied it is, or the cut would move the threshold it
  sets. Over 1,800 parts it is **134 shapes** now, median 262, and 511 of one.
  The station's 30 shapes moved from the 4.2nd percentile to the 1.1st.

  2nd/98th would be rarer and was rejected on evidence, measured with the
  mosaics in: it missed the fire station on both counts. `variety_probe` asserts both directions, including that a model with a
  real set's median spread is left alone and so is one using 58 of a piece, which
  nine real sets in ten are under and the old rule called repetitive at 48.

  Advice, never a fault. Beware testing it with a control that is itself thin:
  mine had 20 shapes, the check correctly flagged it, and for a moment that
  looked like a false positive.
- **What a design places is a part made now.** `PartLibrary.current` follows
  the redirects and then, for a part LDraw keeps only for old files (an alias
  "=", an obsolete mould, a "~" part: `is_stale`), gives the current part of
  the same mesh, or of its family (`family_of`, the name up to "with") in the
  same box (not a print, whose twin is only its own drawing), agreeing on what
  it is with and without, closest named, then most used: 3660, which walk180's session
  knew from memory, was LDraw's obsolete 3660a nineteen times on a tug's
  parts list; it is 3660c. The designer maps every new placement through it
  (`Assistant._current_parts`, at the end of `_read_model` and `_edit`, and
  says so once a part), `search_parts` and the palette's search leave such a
  part out (`superseded`; the palette's Obsolete category still shows it),
  and find_parts_like and how_real_sets_build_this name the current part; a
  superseded number typed into search_parts brings its twin first
  (`search_probe`), and `print_search_probe`'s names-alone index leaves the
  same parts out as the bin. Built once, about 0.4 s. A
  file opened keeps its numbers. `part_choice_probe -- stale` scans every
  number (758 such parts have a current twin): base 778 placed as a part
  kept for old files, 23 offered by search_parts, 25 shown by the palette; the
  branch 0, 0, 0. A part LDraw draws in one colour only (its "physical
  colour" parts, `PartInfo.fixed_colour`: 303923, "~_Slope Brick 45 2 x 2
  Blue") is the part it draws, in that colour (`current_colour`, from
  `_index_colours`: the part of the same box and triangles that takes any
  colour, current and plain first, named most alike): 3039 in blue, for a
  design (its colour set to that one, and said) and for a file opened
  (`ModelStore._open_into`), which otherwise keeps its numbers.
  `part_choice_probe -- colours`: 206 of the 208 placed so, the two left with
  no part made now drawn as they are; a design's 303923 in red and a file's
  are 3039 in blue; search_parts offers none. Before, none had its colour,
  and 67 were placed as their part in the colour a design gave (241901, a
  white 3 x 6 plate, as 2419 in red).
- **Which moulding a bare part number means is settled by LDraw's redirects, not
  by the alphabet.** `3023a` and `3023b` are both "Plate 1 x 2" and both reduce
  to `3023`, so whichever was indexed first took the number — and every `3023`
  element went to `3023a`, while every model in the repo uses `3023b`. LDraw
  itself answers it: part `3023` is "~Moved to 3023b". Following the redirect
  took element coverage on the pairs real models use from 94% to 97%.

- **The element join is confirmed by LEGO's own numbering, independently.** An
  old-style element number is the design number with a two-digit colour
  appended, so `3001` + red is `300121` and `3024` + black is `302426`. Of the
  3,846 pairs whose element is six digits or fewer, **98.4%** begin with the
  design number — a check the join never consulted. Do not run that test over
  7-digit elements: those are sequential and carry no design number, and
  including them scores 14% and looks like a broken join.

- **The connector table is classified from the primitives' own descriptions,
  not their filenames.** `axlehol8` is "Technic Axle Perimeter" — part of a solid
  axle — and registering it as a hole made every Technic axle report an
  `axle_hole`: part 3705, a plain Axle 4, came out as `{axle: 2, axle_hole: 1}`.
  `axl2hol8` is "Technic Axle Hole Reduced Perimeter" and really is a hole. One
  letter apart, opposite meanings. Nine registered names (`bar`, `bar2`,
  `barhole`, `ball`, `balljnt`, `socket`, `socket2`, `axle2`, `npeghol1`) did not
  exist in the library at all, so BAR, BALL and SOCKET had never been detected
  once. There is still **no bar primitive**: a bar is a plain 3.2 mm cylinder, so
  finding one needs a radius measured, not a filename read — which is why a clip
  has nothing to grip.

  **Measuring the radius was tried and is not enough.** Part 30374, "Bar 4L
  Lightsaber Blade", is a single `4-4cyli` scaled `(4, 80, 4)`, so the obvious
  test is a cylinder whose two perpendicular scales are ~4 LDU with a third at
  least half a stud long. Measured against the 570 parts whose name says bar,
  antenna or rod, that finds 45% of them — and fires on **19.8% of a 400-part
  sample of everything else**: minifig arms, torsos and heads are full of
  radius-4 cylinders. A false bar lets a clip hold thin air, which is the
  direction that costs something, so radius alone cannot ship. What it needs is
  some test that the cylinder is *exposed* with a free end, which is geometry
  work rather than a tree walk.

  **Nor by shape and name.** Of the 313 parts whose name says bar, antenna or
  rod, only **six** are thin rods by their bounding box — 104, 30374, 87994 and
  three others. The rest are a bar with something on the end: a hilt, a flag, a
  tool. So the bar has to be found *inside* the part, which is the same geometry
  problem again.

  **Nor by the shape of its collision boxes.** The boxes are the
  stud-removed cover, so a bar ought to stand out: part 30374 is two of them,
  4x40x2 and 2x40x4, a cross approximating a 4 LDU rod. Testing for a box thin
  in two axes and long in the third finds 63% of bar-named parts and fires on
  **39.3%** of everything else — worse than the radius test, because the greedy
  cover produces thin slivers for any part that is not boxy. Four approaches
  have now been measured and rejected; what would work is a curated list of
  which parts are bars, gated by name, using the rod-shaped box for the
  position. That is semantic knowledge, not geometry.

  **What did work (2026-10-10): the winding, and a pair.** A cylinder's BFC
  winding says which side is plastic, so `connectivity.rounds` records a
  *shaft* (facing out) or a *bore* (facing in, after INVERTNEXT) with its radius
  and length, merged end to end along each axis — a clip's eye is a radius-4
  bore in every clip primitive, a hollow stud's is 4, a pin's barrel is 6 with a
  bore of 4 inside it. A minifig arm's radius-4 cylinder is still a shaft, and
  that is no longer the danger it was, because nothing is forgiven for a shaft
  alone: a joint is a shaft in a *coaxial* bore of another part, the same size
  to 1 LDU, and only the overlap inside that bore is forgiven. A clip on thin
  air has no shaft in it; a clip on a minifig arm is a clip on a 3.2 mm round,
  which it really does grip. Tubes and studs give bores only where they carry
  on a bore of the part itself (3062b is bored right through, 3709b's holes run
  down through the tubes under them), which keeps every plain brick out: 3001,
  3003, 3005, 3020, 3024 and 3068b get nothing. 17,539 of 29,591 parts do, so
  the whole catalogue has to be rebuilt to carry them (`pipeline.md`).

  **And clips cannot be inverted to avoid it.** The tempting shortcut is to skip
  bars and say a clip grips whatever occupies its jaw. Two things stop it: the
  bar part itself has no connectors at all, so there is no pair to confirm; and a
  clip's own position is often inside its own plastic (4085b, Plate 1x1 with Clip
  Vertical), so a gripped bar *overlaps* the clip rather than sitting in free
  space. Forgiving that overlap would need a far looser rule than the pin's —
  which demands collinear axes within 4 LDU — and a loose rule here would hide
  real faults. 213 parts carry a clip and none of them can grip anything yet.

- **Hinges have no connector kind of their own, and need none.** The old
  hinges — 3937/3938, 4213/4214, the ones `models/car.ldr` is built with — are
  drawn from plain cylinders and boxes, so there is nothing to detect by name,
  and that is exactly what the shafts and bores read: a hinge brick's top
  (3830) has a radius-6 pin and its base (3831) a radius-6 eye on the same axis
  through both origins, a hinge plate's (2430 in 2429) 3.9 in 4, and 3938's
  two radius-4 pins sit in 3937's two eyes. 4213/4214, the car roof, are
  fingers on both halves (shafts, no bore), so they make no joint. The
  click-lock family's primitives (`clh1`..`clh15`, `arm1`..`arm3`,
  `4-4crh1/2`) are still unread; 78 parts use them.

- **`npeghol*` is subtracted geometry, not a connector.** "Technic Peg Hole
  Negative" marks where material is *missing*, which is not the same as where a
  pin can go: Technic Beam 2 draws one at its waist, between its two real holes,
  so the beam reported three holes and the middle one took no pin.

- **Unknown is not "never made", and the whole feature turns on that.** The join
  knows 6,427 of the 8,591 plain parts, and 700 of those have a *short* list:
  made in one of 61 Rebrickable colours LDraw has no counterpart for (HO,
  vintage 1949, Clikits, Duplo-only, two-tone Bionicle masks), or known only from
  element numbers with no set inventory behind it. `never_made_in()` refuses to
  answer for an empty list *or* a `colors_partial` one — read `colors` directly
  only if you have handled both.

- **The colour join was the reason the checker was silent.** Matching by name
  then exact RGB left Dark Purple unnamed — Rebrickable's 85, 17,000 parts — so
  **49 of the 50 most used parts were short** and `_never_made` said nothing
  about them. Rebrickable numbered its colours by LDraw's codes, and LDraw has
  since *renamed* some (85 Dark_Purple is Medium_Lilac now: the id stands) and
  *moved* others (Rebrickable's 41 "Trans-Light Blue" is LDraw 43: the name
  wins). `colour_matches()` tells them apart by whether the name belongs to
  another code today, adds LEGO's names from LDConfig (2026's "Blue Violet" is
  LDraw 431, not 89; "Vibrant Yellow" is 368), narrows an RGB shared by several
  codes by finish (Pearl Titanium is 316, not a paint), and assigns one code per
  colour, two kinds of evidence beating one. Now 212 of 273 Rebrickable colours
  join, **1 of the top 50 parts is short** (top 200: 6, was 141), and 41,376
  element pairs survive (40,474). Checked against LDraw's model repository, 276
  real sets drawn in LDraw codes: the join agrees with how they are coloured for
  55 of the 56 colours they pair — the one is Flat Silver, which old models draw
  as 179 and LDConfig now names 315.

  **Measured on those real sets, `_never_made` fires on 1.3% of the lots it can
  judge (606 of 46,881), against 4.0% before** — and every one is false, since a
  real set has every part it is drawn in. What is left is mostly not colour: old
  models' codes (179, 41, 83) and mould variants the part join cannot separate
  (3665a). Still too often for a fault; it stays advice. Matching the leftover
  colours by swatch was tried and measured earlier: nearest-ΔE picks Dark Blue
  Violet for Dark Purple and merges "Pearl Sand Blue" into "Sand Blue". It does
  not work; do not retry it without new data.

- **A check against a colour the part was made in proves nothing.** The first
  version of this probe asserted `not 3001.never_made_in(484)` — but 3001 *was*
  made in Dark Orange, so deleting the `colors_partial` guard altogether still
  passed. It uses Light Violet (20) now, which is genuinely absent from 3001's
  short list. Mutate the guard away and watch that check fail before trusting it.

- **The loose part-number match is name-gated, and was wrong without it.**
  Stripping a mould suffix matched LDraw `6216c` (an electric motor) to
  Rebrickable `6216` (a curved brick), `3240a` to a Duplo door, and LDraw's
  zero-padded sticker `004324b` to part `4324`, a Fabuland rake. It now requires
  the two names to share a four-letter word, which took the disagreement rate
  from 2.5% to 0 across 182 matches.

- **Rebrickable's grant allows one download a day.** `tools/fetch_data.sh --force`
  deliberately will not re-fetch their tables if the local copy is less than a
  day old. That is a licence condition; see `docs/ATTRIBUTION.md`, which also
  carries the required "Catalog data: Rebrickable" credit and where it must show.

- **The catalogue load is the 15–20s start-up.** Every probe pays it.
- `fetch` covers the case that broke: two callers asking for the same part, one of
  them never being told it arrived.
- `fetch_retry` takes about 3 minutes: 20 s the last part's three waits,
  about 45 s the autosave's part (two opens, each autosave's 2.5 s, a reopen
  while 3001 waits 20 s), and about 50 s the deployment's question
  (`Deployment`, /api/account on the probe's host: an ask held past its 20 s
  timeout then asked again, and a 503 every time's three waits). Its
  host is in the probe (a TCPServer polled each frame), so it needs no network;
  it waits for the deployment's answer first, which would otherwise point the
  library back at the real bucket. `fetch_retry_flow` reads the status bar
  every quarter second: what it says clears itself after four.
- The web build cannot read `assets/generated/parts` — it carries a smaller pack
  chosen by `tools/web_pack.py` and fetches the rest. A part that works on the
  desktop can still be missing on the web; `remote_probe` is what checks the path
  the web build uses.
