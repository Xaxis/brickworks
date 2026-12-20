# My collection

What a person owns, kept with their account: what the open model needs that
they do not have, what could stand in, the shortfall as a shopping list, and
which models they could build from what they have. Added 2026-10-12.

<!-- covers: ui:my collection, lib:collection sums, lib:every set ranked, lib:collection kept with the account, lib:a rebrickable account, cli:set inventories, cli:official models' parts lists, cli:part counts probe, cli:model library, cli:model library in storage, api:/api/collection, cli:collection api probe, cli:collection browser flow, cli:apply sql to the live project, ui:loose parts in my collection, lib:a session's loose parts over mcp, cli:mybricks probe, cli:mybricks api test, ui:compare two sets or models, lib:parts compare, cli:comparesets probe, ui:compare with the set, lib:set check, cli:setcheck probe, ui:a set from a photo, ui:a set's missing parts, cli:mysets probe, cli:mysets api test, cli:localbricks probe, cli:keptbuilt probe, cli:keptbuilt api test, ui:where each part is kept, cli:partplaces probe, cli:partplaces api test, cli:ppreview probe, cli:ppreview2 probe -->

## Sub-features

- `my collection` (`src/ui/collection_dialog.gd`, built by `Shell`): Build, My
  collection… / What do I need?… / What can I build?…, and the parts list's
  **What do I need?** button. One panel over the model, three pages (a
  BwDialog through BwPanel since 12-06, a sheet on a phone: its pages chips,
  closed by its × `collection_done` and Escape, which did nothing before;
  the Library, `src/ui/library_dialog.gd`, likewise with `library_done`):
  - **What I own** (uxfixJ, uxaudit5 #6, as Brickset's collection): one field
    `collection_sets` takes a set's number or name; the sets it matches show
    as small cards (`SetMatches`, from SetRanking's index) with **I have it**
    (`collection_match_first`); numbers typed and Enter or `collection_add_sets`
    add those ("10237" is 10237-1). **Bring in from…** (`collection_bring_in`,
    a `MenuRows` popover) holds Rebrickable account… (`collection_rb_open`, a
    BwDialog with the key/token or username/password and Fetch), Rebrickable
    export (.csv)… (`collection_csv`), BrickLink XML (.xml)… (`collection_xml`),
    Photo of a set… (`collection_sets_photo`), Save my sets (.csv)/(.xml)
    (`collection_save_csv`/`_xml`) and Start over… (`collection_clear`, asks
    first); a browser check opens the menu before pressing a row. The sets are
    cards (`set_cards()`, meta "entry"): the set's picture (`/library/set/N.webp`
    through `pictures`, Main's ModelLibrary; a well with its number while none),
    name, number · pieces · year, "N owned" (`Owned`) with + for a copy, Built,
    Missing parts…, Build from it, Remove. A minifigure kept as
    {"set": "fig-NNNNNN", "fig": true} is a figure's card (meta "fig"). The
    loose parts in the one parts table (PartsTable). Every import goes through
    the account; what the server left out is said, with why.
  - **What do I need?**: the model on the baseplate against the collection in
    the one parts table (`src/ui/parts_table.gd`, head `collection_need_head`):
    picture, Count (what it needs), Part, Number, Colour, **Short of**, and
    under a row what could stand in. No web link on a row: **Buy or export**
    (`collection_export`, `src/ui/shop_menu.gd`) writes the shortfall as
    Parts list (.csv), BrickLink wanted list (.xml) (`ShopLists.bricklink_xml`),
    Rebrickable parts list (.csv) or LEGO® Pick a Brick list (.csv), rows
    `collection_export_<shop>`, the words File › Export and the parts list use
    (ShopMenu.WORDS).
  - **What can I build?**, two views. **Real sets** (the default, APP_UX8 #12
    setsbuild, `SetRanking`): every set Rebrickable lists (20,183), ranked by
    how much of each is owned in its colours, then in any colour, then the
    bigger first, counted as What do I need? counts a set
    (`OwnCounts.set_needs` against the pool, another moulding standing in);
    the sets the person owns left out and said so. A heading counts those
    they could build now and those at 90% or more; each row "92%", the set's
    number, name and year, "you have N of M pieces; K short; P% in any
    colour", What do I need? (that set's shortfall on the need page, its
    chooser's last row, with the wanted-list exports) and, for a set with an
    official model, Open (desktop) or See it (web). Find a set (number or a
    word of its name), a size choice (any, 50, 200, 500 pieces or more), 50
    rows then Show 50 more. **Models**: the examples, the person's saved
    models and the 1,575 official LDraw set models (`vendor/omr`), ranked by
    how much of each is owned in its own colour, then in any colour; Open puts
    one on the baseplate and shows its shortfall. An official model opens
    where `vendor/omr` is (a checkout); elsewhere See it links its page at
    library.ldraw.org. `parts_list which="buildable"` answers with both, the
    real sets in a block of their own in the page's order.
- `loose parts in my collection` (`src/ui/collection_dialog.gd`, APP_UX5 #2
  mybricks, 2026-11-06): What I own's Loose parts row adds one lot at a time:
  a part found by the bin's own search (`PartLibrary.search`, the family's
  word first, `PartsBin._named_first`), a colour's name typed with it taken
  as the colour ("red 2x4 brick", "Light Bluish Gray 3020"); from a photo of
  the part (Photo…, the bin's Brickognize and the same notice first, the
  photo's colour taken when Brickognize is sure); Like this (`PartLike`); or
  a part chosen in the bin while the page is open, in the bin's colour. The
  colour list has the colours the part was made in first. How many, Add (Enter
  in the count adds). Each lot is listed under where it came from (Loose
  parts, From Rebrickable (a fetch or an export: one list, the person's), From
  a BrickLink XML, Loose parts brought in before (kept before sources were))
  with its count changed in place (sent 0.6 s after the last change, or at
  once before any other press) and Remove; a lot of a part and colour already
  there adds to it. Written so nothing is lost (mybricks2, 2026-11-06): every
  change is one op made on the server (`CollectionStore.change`), never a
  whole collection sent, one at a time (the panel's, a session's
  edit_collection, a probe's: each waits its turn). An add is a difference
  with a request id (sent again as it was when the network failed, made
  once, and answered as the first try was: an import's counts too); a
  count, a removal, Keep them, Take back and a set's Remove carry the count
  the panel showed, and when that changed meanwhile the server refuses (409)
  with the collection as it is, which the panel shows, saying so. A reply
  is taken only when its rev is at least the one held, so a read answered
  after a later Add never drops the Add. Opening the panel reads the
  account's afresh; offline it shows this device's copy and writes nothing
  from it; a reply for an account no longer signed in is dropped, and a
  change whose answer never came for this account is told "it may have been
  made: reload My collection to see". A lot that stops at 100,000 (an Add,
  Keep them, an import) is said, with how many went over.
- `a session's loose parts over mcp` (`AppTools._edit_collection`):
  `edit_collection {"add": [{part, color, count}], "remove": [...]}` in one
  call, all or nothing; a part by its LDraw number or BrickLink's, a colour by
  its code or name; a sticker or a ~ piece refused. Each lot added is marked
  `by` (who the session is, "Claude"; any printable name, trimmed, 60
  characters at most) and `chat` (the relay's chat id; a session on the
  desktop's MCP port that names none has its connection's, `mcp-<its
  Mcp-Session-Id>` or `line-<n>` on the line protocol), a lot apart from the
  person's own of the same part and colour. remove= takes only this chat's
  lots (one lot named twice sums; a count of 0 or none takes all of it), from
  the count this chat was last shown of each (refused, nothing changed, when
  the person or another device changed it since), and names the person's own
  as theirs. With neither it reads the collection
  back, this chat's lots apart. My collection lists a session's lots first,
  under "Added by Claude", with Keep them (they join the person's own, by
  hand) and Take back what Claude added (exactly those lots out, at the
  counts shown, any number of them). Needs the person signed in.
- `a set from a photo` (`src/ui/collection_dialog.gd`, `src/net/brickognize.gd`,
  APP_UX6 #6 mysets, 2026-11-07): Photo… beside Add sets (said first, once,
  the bin's own notice, ShellPrefs `photo_told`) sends the photo to
  Brickognize's `/predict/sets/` and `/predict/figs/` at once (a JPEG, the
  longest side 1,024 px, top_k_items=3, no colour asked); the top three of
  both together are offered, the kind it is surer of first, each a button
  named for the set as its inventory here names it ("7140-1 X-wing Fighter
  (1999) · 83%"). One press adds the set as typed (`from: sets`), or a
  minifigure (`from: figs`): kept among the sets as `{"set": BrickLink's
  number, "fig": true, "name"}`, listed under Minifigures with its BrickLink
  page and Remove, its parts not counted (no inventory of a BrickLink figure
  is here) and said so. A box, a booklet's cover or a figure is 3 actions
  (4 the first time ever, the notice).
- `a set's missing parts` (`src/collection/collection.gd`, `src/ui/collection_dialog.gd`,
  `api/collection.js` op `missing`, 2026-11-07): each set on What I own has
  Missing parts… ("12 missing…" once marked): its page lists the set's lots
  (name, then colour; find by number, name or colour), each with how many
  are missing, typed in place and sent 0.6 s after the last (or before any
  other press), All missing (to count back in what is found) and None
  missing. Kept on the set entry as `missing: [{part, colour, qty}]` (found =
  the inventory less these), sent from the counts shown: a count changed
  elsewhere meanwhile is refused (409) with the collection as it is. Every
  other change keeps the marks (adds, counts, retyping, a Rebrickable
  replace carries them to the re-added set, an older app's PUT). A replace
  that puts two entries of a set together keeps each part's marks only as
  far as the copies kept hold it (the set's inventory, read from the shards
  by `readShard`, 16 at a time under one 60 s deadline), the rest onto the
  person's other copy of the set, else said (`done.unkept`: lbfix2). A part
  is counted as the app counts it, by `Collection.key_of` (6141 and its old
  4073 are one part, Rubber Black 256 is Black 0), its inventory's rows of
  that key summed as edit_collection's `per_copy` sums them, and written
  under the inventory's own numbers, a row each (lbfix3, lb2check M1); the
  facts are `_part_facts.json` beside every function (`tools/package_api.sh`,
  M2). A set whose inventory could not be read keeps its marks as they were
  (`done.unread`), and a set the replace no longer lists goes with its marks
  (`done.gone`); all three said on the fetch's line
  (`CollectionStore.marks_words`). The pool,
  and so What do I need? and What can I build?, count only what is there.
  Closest to whole lists the sets with parts missing by how many pieces are
  short (the marked less what loose parts make up; another set's parts never
  count), each with What it needs: What do I need? for that set (its own
  chooser: the open model or a set), its missing lots less loose parts, the
  BrickLink and Rebrickable lists named for it. Older apps read a marked set
  as a whole one. Build from it, Build from my bricks and a model's own set
  bin leave out what the person's copies are marked missing
  (`CollectionStore.marks`, kept by the window's store and emptied at a
  sign-out; `SetBin.left_out`), their copies beyond the bin's making up the
  marks first, and the bar says "less the N pieces marked missing"
  (localbricks); a bin open on a set is made again from the same sets and
  records whenever the window's store changes (`PartsBin.follow_marks` on
  `CollectionStore.changed`), so a mark made here, by a session, on another
  device or read after start-up leaves the part out at once.
  edit_collection missing={set, lots: [{part, color, count}]}
  (`AppTools._collection_marks`, redesigned by lbfix after two reviews):
  one count per part per set, every entry of the number together
  (`Collection.marks`, by `Collection.key_of`, so a mark kept as 179 is
  6141's); a write is one `missing` op per entry, the count spread over the
  entries as far as each holds the part, under the inventory's number with
  the part's other numbers there put to 0; every reply says each change
  "was N, now M", and what of now another device or tab made meanwhile;
  none=true is refused while anything is marked ("name the lots to
  unmark"), and sent again with marked= the count of lots it named unmarks
  them all at once (a stale count refused with the count now), and says
  "Nothing to change" when nothing is; every reply lists 60 lots and then
  "and N more lots, M pieces" (`_bounded`, lbfix2); colours and counts are
  checked before anything is looked up (`_lot_given`: whole counts, known
  codes); a number is matched to the set's own rows first, then as the
  library resolves it (`_set_key`: 3048c and 2909c03, which the library
  lacks, are their rows, not BrickLink's 3048b and 74741-f1); with add= or
  remove= it is refused ("send them in separate calls"); a part not in the
  set's inventory or a count past what its copies have is refused, naming
  the number asked; out of reach it says so once ("Brickworks could not be
  reached", `AppTools.OFFLINE`), as add= does. The read back lists each set
  once with its copies and its marks. Signed out it is refused, as all of
  edit_collection is. A tab a newer build has followed still marks at the
  account but leaves the copy on this device alone (`NewerBuild.may_write`).
- `build from a set's parts` (`src/collection/set_bin.gd`, `src/ui/parts_bin.gd`,
  docs/APP_UX.md B10, 2026-10-30): the parts bin as one set's parts, or
  several sets' added up, a tile for each part and colour in its own colour,
  each counting how many are left (`SetBin`). Chosen by a set's number typed
  into the bin's search ("10497-1", "set 10497": the line at the bin's top
  offers it, Build from it; Add its parts while building from one), by Build
  from it on My collection's What I own, and by
  `/app?parts=N` (`Main._maybe_fill_bin`). The counts are never kept: each
  model change (`BrickWorld.revision`, at most every 100 ms while it goes on)
  they are worked out again from the model's bricks (`SetBin.used_in`, its
  baseplate left out), so a part put down, undo, delete and an open all
  count alike. None left: greyed, still placeable, then "N over" on the tile
  and the line, whose count sits by All parts and is never cut short by long
  names. A tile taken takes its colour. A search and the categories pick
  among the set's parts, each category counting the set's kinds and the
  empty ones hidden; All parts on the line goes back. Kept in the
  model's saves and autosave as `0 !BRICKWORKS BIN <numbers>` after the first
  line (never in what is published or exported, as the share line is);
  followed when a model opens, kept by New, let go by Make a part's and
  Print's own categories. The web build fetches the one shard a set is in
  from the deployment's `/sets/` (about 0.2 s for 10497-1's 140 KB).
  The step's parts first (appux2 bin2 follow-up, docs/CADTASK.md section
  11): a set LDraw's repository has a model of follows that model's
  booklet (`SetBooklet`: `LdrModel.flatten`'s steps, each part in the set
  bin's key, a colour the set lacks taken as the set's own colour of the
  part). Its own model (`<number>.mpd`) or its only one by Build from it;
  with two or more, "Follow a booklet:" offers each by name under the
  set's line (`controls_by_name` "booklet <file stem>"), which builds from
  the set and follows that one. The step is worked out from the model like
  the counts (`SetBooklet.first_open`, `left_in`): the first not yet built,
  or one turned to by ‹ and › until it is built; the whole step's parts are
  listed first in its order, marked by an accent line (`in_step` meta), a
  part put in keeping its place, so the grid is listed again only when the
  step turns. The step line under the set's says
  "Balance, step 1 of 5: 24 parts to put in"; Stop lets the booklet go. The
  file is read from `vendor/omr/files` in a checkout, else the model library
  (`ModelLibrary.model_text`), parsed off the frame. Not kept in the model:
  an alternate's booklet is chosen again after the model is opened (its own
  model's is followed again by itself).
- `build from my bricks` (`src/collection/own_counts.gd`, `src/ui/parts_bin.gd`,
  docs/APP_UX8.md #4 and unit 5, ownlimit, 2026-11-14): My collection's What
  I own offers Build from my bricks beside its summary whenever anything is
  owned (`collection_build_mine`); the bin becomes the person's own pool
  (`CollectionStore.on_hand`: sets' parts less those marked missing, and the
  loose lots) as a `SetBin` titled My bricks (`OwnCounts.bin`, `is_mine`), so
  every set bin rule holds: a tile a part and colour counting the pool less
  the model, none left greyed, "N over" on the tile and the line. Kept with
  the model as `0 !BRICKWORKS BIN mine`; made again whenever the window's
  store changes (`follow_marks`, also when a model asking for it opened
  before the collection came); signed out it says "nothing in your
  collection". The last owned of a part put down, or one past what is
  owned, is said on the status bar once (`PartsBin.said`, `_say_last`:
  only more used in the same generation of the world, never an undo, an
  open or a collection change). The parts list marks a row "N over" past
  what the bin holds, a set's or the person's (`InventoryPanel.held`,
  `over_of`). A set kept built is left out (keptbuilt): What I own puts a
  Built mark on each set's first row (`collection_built_<number>`, one
  press, again to take it apart; with two copies "Built 1 of 2", "Built 2
  of 2", then none), sent as op `built` and kept as the set entry's
  `built` (copies built, never past `qty`). `Collection.pool` counts a
  built copy's spares and none of its other parts, so the bin, What can I
  build? (`SetRanking.rank(on_hand)`) and `mine=true` all lose them at once;
  What I own's summary says how many pieces stand built, and the line's
  tooltip says so (`OwnCounts.BUILT_WORDS`). A part shared by a built set
  and a set taken apart counts the taken-apart copy's. Over MCP
  `edit_collection {"built": ["7140-1"]}` marks it in one call
  (`{set, copies}` for a number, 0 to take apart; each said "was N"), and
  its read-back says which are kept built. With My collection open, Ctrl+Z
  (or Edit › Undo, the touch bar's Undo) takes back the last Built press,
  one at a time (`CollectionDialog.undo_built`, reached by
  `EditVerbs.panel_undo` from `Shell`, asked by `EditVerbs.own_undo` alone:
  your Claude's undo, `EditVerbs.press`, takes back the model's change, never
  a Built press, keptbuilt_probe step 14): the same op the other way round,
  `{was: now, built: was}`, so the counts are as before it ("undid: 7140-1
  … taken apart: …"); a press whose marks moved on at another device since
  is refused ("undid nothing: somebody else changed 7140-1 … since") and
  shown as the account has it; with nothing pressed, or another account
  signed in since, Undo is the model's. Op
  `built` takes the `rev` the view was shown at: a set not in the
  collection is a 400 "set N: X is not in your collection: only a set you
  own is kept built", and a 409 "not in your collection any more" only
  when the collection moved on since that rev; a minifigure's number the
  collection holds (sw0001) is refused by built, own and missing as "a
  minifigure in your collection, not a set", never read as set sw0001-1;
  one in a BrickLink figure's shape with no -N, held or not (sw0002,
  cty0001a), as "a minifigure's number, not a set's: a set is named with
  its -N", and a part's file name (3001.dat) as one (s5review);
  a list that is not one is named for what it lists ("sets is a list of
  sets", smalls5). Save sets as CSV
  (`Collection.sets_csv`, Rebrickable's sets list with a Built column) and
  as XML (`sets_xml`, BrickLink's, a built copy's REMARKS `Built`) read
  back the marks through their imports; a replace import of a file with no
  Built column keeps the marks it had, and fewer copies than marked unmark
  the rest and say so. A set is counted once by its number, all its entries
  together (kbfix): copies less those built, the number's missing marks off
  the apart copies' lots, spares of every copy whose entry kept them, in the
  app's `Collection.pool` and the site's `api/_owned.js` `poolOf` alike, so
  where op `built` puts a mark among a number's entries changes nothing; the
  site's pool leaves out the parts marked missing as the app's does. A kept
  `built` counts only as a whole number up to the copies, one rule
  (`Collection.built_count`, `api/_owned.js` `builtCount`, read by poolOf and
  the API's ops). A site pool kept in `collection_pools_kept` says its `rule`
  (`supabase/pool_rule.sql`, `POOL_RULE`), and `freshPool` counts one kept by
  an older rule again; before that file is applied it keeps them as before.
  The Save buttons' tooltips say a file read back adds to what is there, and
  the XML carries no Includes Spares. An older build (rel-m304 and before) reads the set
  and its copies, drops only the mark, and counts it as its tooltip says,
  "built or not". Over MCP, `submit_design` takes `mine=true`:
  after a built design the answer's second paragraph is `OwnCounts.said`,
  every piece theirs or each part over by how many with what could stand
  in (`Collection.plan`, the same sums as parts_list need), from
  `AppTools.held_to_mine` via `CommandSocket._run`; parts_list need and
  edit_collection's read-back end with `AppTools.MINE_SAID`. Proof:
  `tools/probe.sh ownlimit_probe` ends `held to the person's own bricks`.
- `where each part is kept` (partplaces, APP_UX9 #14): What I own's
  **Where it's kept…** (`collection_places`) opens the places page
  (`CollectionDialog.open_places`, `collection_places_*`): every part and
  colour held (`Collection.held_keys`: loose lots and each set's inventory,
  spares too), and every placed one held no more, faint (a place outlives
  its last lot: taken off from its row or a CSV's empty place, never given a
  new one); each row a place field kept on Enter or leaving it, once
  (`_keep_place`: its meta `shown` is set to the place as it is sent; rows
  drawn again give the focus back to the same part's field with what was
  typed, `_refocus_place`, and taking a field out sends nothing); over 40
  characters is said as typed and refused on Enter, never cut (no
  `max_length`); the find (`collection_places_find`, SelectBy's words or a
  place's) and **Put them there** (`put_places_shown`, every held row the
  find keeps in one change, asked first by `_confirm_move` when it would
  move any kept elsewhere and more than one row shows, with Only the N kept
  nowhere; nothing typed takes them off, asked first past one); By
  part / By place (`Collection.place_less`, natural: drawer 2 before drawer
  10, none last); Save places as CSV (`Collection.places_csv`, a place a
  spreadsheet reads as a formula written after a ') and Places CSV…
  (`read_places`, `Collection.read_places_csv`: Part, Colour and Place
  columns, their synonyms and the app's languages' words; a part not held,
  an unknown colour or a part named twice said and left out); Say where each
  is kept in the booklet (ShellPrefs `booklet_places`). A place is one line
  of at most 40 characters (`Collection.place_text`, api `placeText`),
  never cut. Kept per part and colour (`Collection.key_of`) in the row's
  `places` column (`supabase/partplaces.sql`), written only by op `place`
  (each `{part, colour, was, place}`, one already at `place` done whatever
  `was` says, refused as a conflict when `was` is not what is kept or the
  part is not held, a lone surrogate anywhere in a body 400, over
  `MOST_PLACES_BYTES` written out 413 with words; the sets' shards read only when a
  loose lot is not it) and emptied by Start over; a place-only change keeps
  `updated_at`, so the site's pool is not counted again. Before the SQL is
  applied the api reads `select=*` as before and refuses op place (503,
  with words). `CollectionStore.places` (the window's store) feeds the parts
  list (`InventoryPanel`: a place on each row, `parts_sort` By where it's
  kept, ShellPrefs `parts_by_place`, its find takes a place's words) and the
  booklet (`BookletMaker` sets `Booklet.Lot.place`; `Booklet._entry` draws
  "from drawer 3" under the count, class `e pl`, and `cell_width`/`_rows`
  make room only where a row has one, so a booklet with no places is laid
  out as before; the page editor draws the same). Over MCP
  `edit_collection place=[{part, color, place}]` sets them in one change
  (`_collection_places`: each said "was ...", refused with words changing
  nothing for a part not held, over 40 characters, no words, or with
  add=/remove=/built=/missing=; every edit_collection refusal names 10
  reasons and counts the rest, `AppTools._reasons`), and the read-back names each lot's place
  and lists the places. An older build reads the collection without places
  and never writes them (its ops and PUT leave the column); the newer one
  says when the copy on this device lacks them (`Collection.places_read`).
- `collection sums` (`src/collection/collection.gd`, pure): the pool (sets
  expanded through their inventories, plus loose parts), the shortfall, the
  plan of what could stand in, and coverage. One spelling for both sides: a
  part by the number it means today (`PartLibrary.resolve`) and a colour by the
  one a shop files it under (`plain_code`). Before anything is called short,
  another moulding of the same part stands in (3794b for 3794a: a number that
  is digits and one letter). Then, out of what the model does not itself use,
  each spare piece promised once: the same part in another colour, and two
  smaller bricks, plates or tiles in the needed colour that make the same
  footprint (a 1 x 4 from two 1 x 2s, a 2 x 4 from two 1 x 4s).
- `collection kept with the account` (`src/collection/collection_store.gd`):
  the account's copy (`/api/collection`) is the one that counts, and a copy is
  written to `user://collection.json` whenever it arrives, tagged with whose it
  is; with no network the desktop works from that copy and says so. Loaded at
  sign-in by the window's own store (`Shell.collection_store`), so the
  assistant, Bring in a 3D model's box and `parts_list which=need` have it
  without the panel, which is made on first use (Later) and reads the same
  store. With the panel made on first use and fetching then, the first of
  them read nothing (leaves3, 2026-11-06): `collection_arrives_probe`.
- `a rebrickable account` (`src/collection/rebrickable_account.gd`): the app
  calls rebrickable.com itself (its API answers any page; the deploy's content
  security policy names it), `/users/{token}/sets/` and `/users/{token}/parts/`
  a thousand at a time, paced under Rebrickable's one request a second, and
  stops at a 429. The key goes nowhere else and is not kept; what came back is
  sent on as `rebrickable_api` and replaces the sets and loose parts.
  **Not yet run against a real Rebrickable account** (nobody here has one with
  a key): `collection_probe` drives it against
  `tests/fixtures/collection/fake_rebrickable.py`, which answers in the shape
  Rebrickable's API documents.
- `the assistant, from my collection` (`Assistant.owned`, a small hook): a brief
  with "my collection", "parts I own", "what I have" and the like
  (`Collection.wanted_in`) opens with what the person owns — pieces, colours
  most first, the most plentiful parts — and `search_parts` lists what they own
  first, each line saying how many of each colour ("you own 34: Red 30, Black
  4"). A brief that does not ask hears nothing about it.
- `set inventories` (`tools/collection_data.py`): every set's parts in LDraw's
  numbers, from Rebrickable's downloaded tables (never fetched here; the copy
  `tools/fetch_data.sh` keeps is the source, and it fetches at most once a day):
  version 1 of each set's inventory, its minifigures' parts and any set packed
  inside it (`inventory_minifigs`, `inventory_sets`, added to `fetch_data.sh`
  2026-10-12), spares apart. Rebrickable colours through the catalogue's own
  colour join; a Rebrickable part number that is not LDraw's renamed to the
  LDraw part whose own header names it ("Rebrickable 3626apr0001" on
  3626ap01: prints, assemblies such as a torso with its arms and hands, moulds
  numbered apart; an alias gives its target), then through the catalogue's
  part join (7,763 renamed, 146 before 2026-10-19); a figure's hips and legs
  (970c28) and its torso with arms and hands (973c03h01) where LDraw names no
  assembly, as the parts LDraw draws, colours from Rebrickable's names (so the
  Magic Shop is 49 pieces, not Rebrickable's 47); BrickLink colours from colors.json's `bricklink`,
  the numbers the wanted list is written in (where two codes share one, the lower
  wins: BrickLink 77 reads as 148, not 316). 21,173 sets, 256 shards, 26 MB, under
  `assets/generated/sets/`; the shard rule is the same sum in the Python and in
  `SetInventories.shard_of`.
- `every set's parts at once` (`tools/collection_data.py` `write_index`,
  `src/collection/set_ranking.gd`, APP_UX8 #12 setsbuild): `all_sets.bin`
  beside the shards, written with them by every full run (and alone by
  `--index`, which a library update and a refresh run after their catalogue,
  `refresh_catalogue.knowledge`, since it counts through the catalogue's
  moves: LDraw 2026-10/11 left 45 sets counted otherwise until then),
  refused over 2,000,000 bytes (1.93 MB on 2026-11-14). Each part
  and colour with the sets it is in, a set's parts as `OwnCounts.set_needs`
  counts them (no stickers, nothing nobody owns on its own), a pack as its
  own parts and the sets in it, a set whose parts are another's as that one,
  zstd at level 22; Rebrickable's database sets (theme 746) listed apart and
  not ranked; the official models' files and OMR pages from `models.json`
  (kept across a full run, which deletes it). The desktop reads it from its
  files, the web from `/sets/all_sets.bin` (deploy.sh, cached an hour as the
  shards are), only when What can I build? or `parts_list` first asks.
  `SetRanking.rank` counts every set against the pool in one pass over the
  owned families (a third of a second for a few sets' worth, 0.7 s for 54
  sets, natively under load).
- `compare two sets or models` and `parts compare` (APP_UX6 #7, comparesets,
  2026-11-07; `src/ui/compare_view.gd`'s parts sheet, `src/parts/parts_compare.gd`):
  Tools, Compare, Compare two sets or models… (Shell `compare_sets`) opens Compare as the
  system's dialog (uxfixE, 12-09: `CompareView._parts_panel`, a BwPanel holding the parts
  column, centred in the window and 780 x 640 at most, a BwSheet on a phone; its title
  row, × and Escape the dialog's; Swap then Compare, the primary, at its foot's right).
  Placed by hand over the model area it stood under the inspector with its × covered and
  never closed by a click (uxaudit4 #2); `uxfixe_compare_probe` clicks the × where it is
  drawn at 1440 x 900 with Stress open, 1280 x 720, 1024 x 768 and 390 x 844 --touch.
  A and B each a set by its number
  (`SetInventories`, its spares not counted, as Rebrickable's compare leaves
  them out), a saved model or an example (its file, as What can I build? reads
  it) or the model open now (as What do I need? counts it, stickers and made
  parts not counted). Tabs In both, Only in A and Only in B list the lots by part
  and colour with their pictures (the parts list's rows); the matching is
  `Collection.allocate` with B as needs and A as on hand (own part and colour,
  then another moulding, named "(2 as 3794a in A)"), so each side's pieces are
  counted once and the tabs add up to them. Only in B is the list to buy to
  build B from A: its BrickLink, Rebrickable and LEGO® Pick a Brick buttons
  write it through `Exports.stock_list` (the parts list's own writers,
  `ShopLists`, direct colours in their stand-ins) as B_from_A_pickabrick.csv.
  Swap turns it round. What it compared last is chosen again; another model
  opened, New or Clear closes it, as Compare with a save. `parts_list
  which="compare" a= b=` says the same to a session (a and b: a set number,
  "open", or a saved model's or example's name; "set 1234"/"model 1234"), and
  `shop=` writes the list to buy where export_model writes. A set under test in
  a bench run (`DesignMemory.holds`) is compared by neither.
- `compare with the set` and `set check` (APP_UX10 #4, setcheck, 2026-11-19;
  `src/ui/compare_view.gd`'s third mode, `src/parts/set_check.gd`): File,
  Compare, Compare with the set… (Shell `compare_set`) checks the model against a real
  set's own model from the library (the set it was opened from,
  `ModelStore.from_set`, or one typed by number), as the side panel Compare
  with a save uses, wider. Each part taken away, added, swapped (another
  moulding of its number, `Collection.family_of`, or the same kind, size and
  studs, `Collection._shape`: "a near mould"), recoloured, moved (half an LDU
  or a turn is enough) or in another sub-model is a row under the set's own
  step it is in (its author's STEP lines, per sub-model: "step 3 of the Wing,
  which goes on in step 12"), with where it is in the model: its sub-model
  and the line of its file ("the Wing (copy 2), line 412"), a part taken away
  on the line the set has it. A row pressed selects its part and frames it (a
  part taken away, its red ghost); a model that is the set says it matches.
  Drawn as a save's comparison is. Paired by the line each part was read
  from when the model is the set's file opened (`ModelStore.opened_lines`,
  `Brick.origin`), else by place: a set built by hand anywhere is compared
  where it stands (`shifted`). Steps are never a change (an edit tidies a
  section's step numbers). A flexible part LDCad generated (a hose, a rope, a
  spring) is one part, its skin, on both sides (`CustomParts.put_skins`); the
  set comes from `from_set` or the file's main model name ("0 FILE 6399 -
  main.ldr"), and a number typed for one model is not kept for the next. Reads only. Past 256 KB only the
  set's parse is on a worker, as an open's is; its skins, flatten and part
  numbers are read from the library on the frame in slices, the status bar
  saying so, and kept for the next check (`SetCheck.reading_of`). The match
  is on a worker past 1,500 parts and reads only parts and mould keys taken
  on the frame (`SetCheck.moulds_of`), never the library or the model. `compare_with_set` (set=, most=, show=) says the
  same to a session in one call, each change with its #N and the edit_model
  call that puts it back.
- `official models' parts lists` (`src/dev/collection_models.gd`): the 1,575
  `vendor/omr` models counted with the app's own LDraw reader, leaving out
  what nobody can own (a primitive drawn into the model, a sub-model the file
  names and does not carry, a sticker, a hose or chain drawn link by link, a ~
  piece: `Collection.ownable`), then matched to their own set's inventory
  (`Collection.as_its_set`: another mould, the assembly or its parts, an alias,
  another colour the box has left, another part of the same shape), into
  `assets/generated/sets/models.json` (2.1 MB). Owning a set builds its own
  model whole for 624 of 1,234 sets and within 1% for 880; the rest draw a
  few pieces more than the box holds (2 of 246 whole before, 2026-10-19,
  `bench/results/ownedsets-2026-10-19`). Run after `tools/collection_data.py`,
  which rewrites every file in the folder, this one too. Each model's `c` is
  its part count as a builder counts it (`Inventory.count_of_text`): read as
  opening reads it (the parts it carries and its hoses' skins into the library
  first, `CustomParts.take_into`, then flattened), a sticker counted, a hose
  once and a hose's loose ring as itself (`Flex.kind_of_piece`), a ~ bit (a
  motor cable's 2,891 ribbon segments in the Cat D11) and an unknown
  primitive not; it is what the model says when it opens
  (`Inventory.pieces_in`). An assembly LDraw draws as its ~ halves (a shock
  absorber's cylinder and rod) counts none of them. The lots in `p` are only what of its box it uses,
  which left out the 1,679 parts the D11 carries: the card said 2,183, the
  model opened as 6,793 and its box holds 3,853; now 3,868, 3,868 and 3,853.
  `src/dev/part_counts_probe.gd` holds the card, the model opened and its box
  to one count, or the card to saying its box too, on ten sets of every size.
- `part counts probe`: `tools/probe.sh part_counts_probe` (headless, about a
  minute alone). Ten Library sets of every size (the Cat D11, the UCS Falcon,
  two modular buildings, a creator cottage, a castle shop, an ambulance, two
  Technic sets with hoses and stickers, one whose model builds part of its
  set): each read as the card counts it (`Inventory.count_of_text`, before
  the file is opened), then opened, and the two must be one count, and agree
  with the box (`ModelLibrary.box_of`) to a fiftieth or the card say the box
  too. Its table prints drawn, opened, card, box and the card before
  (models.json's lots summed): the D11 6,793 drawn, 3,868, 3,868, 3,853,
  before 2,183.
- `model library` (`tools/library_build.py`, `src/dev/library_covers.gd`): the
  data behind opening any official model from inside the app. Every
  `vendor/omr` model with a cover drawn by the app's own ModelShot (built,
  the three-quarter view, 512 x 384 WebP), staged as the parts store holds it:
  `library/index.json`, `library/omr/<file>.mpd` (LDraw's bytes, licence lines
  kept), `library/covers/<id>.webp`. The index is `{"version": 1, "models":
  [{id, kind, set, name, theme, year, parts, box, file, cover, author, licence,
  page, alternate_of}]}` in that order (the library screen reads it); name,
  set, year, theme, page and parts are models.json's (`c`, the count the model
  opens with), box the set's own inventory summed (`box_of`, 0 for a B-model:
  the card says "N parts · its box B" when they differ by more than a fiftieth,
  `ModelLibrary.parts_words`), author and licence the
  file's own main-model header ("CCAL 2.0" or "CC BY 4.0"); names carry LEGO®
  with its mark. `covers` draws on the GPU lease in drawers of up to 100
  models, each leaving after 20 s when another job waits; 1,575 covers in
  29.7 min, none failed (2026-10-22). 6360-1 is left out: its main model is
  empty, so nothing opens.
- `model library in storage` (`tools/storage_library.py`): the staged
  `library/` into the parts bucket under `library/`, beside `ldraw/parts/`, as
  `application/octet-stream` (the only type the bucket takes); a model or cover
  already there is left, the index sent last over the old one, five minutes'
  cache. 3,151 files, 388 MB (2026-10-22). On 2026-10-26 the index alone went
  up again from `bench/results/library-2026-10-26` (the 10-22 covers linked
  in, models.json rebuilt with each model's `c`), the 3,150 files there
  already left: the D11's card 2,183 to 3,868, 1,032 counts changed, 687
  cards adding their box. Read it back with
  `curl -s <PARTS_URL>library/index.json | sha256sum` against the staged one.
- `/api/collection` (`api/collection.js`, `supabase/collection.sql`,
  `supabase/collection_ops.sql`): GET, POST an op or an import, DELETE.
  Since mybricks2 (2026-11-06) every change is one op made on the row as it
  is kept and written only over the rev it read (a PATCH held to `rev`,
  which a trigger moves on at every write, the older api's too); when
  another write came first it reads again and makes it again, 12 tries. Ops
  (`{"op": ..., "id": ...}`; an id already in `recent`, the last 100, is not
  made again): `lots` (`add` and `remove` as differences, 2,000 lots at
  most, an id required), `set` (`was` → `to`), `keep` and `take_back` (a
  session's lots at the counts shown, any number), `remove_set` (at the
  count shown), `start_over` (at the rev shown). A `set`, `keep`,
  `take_back`, `remove_set` or `start_over` whose count or rev moved on is
  refused 409 with the collection as it is. Each lot and set keeps its
  source (`src`: hand, rebrickable, bricklink_xml; a Rebrickable export and
  a fetch are both `rebrickable`, the person's one list) and a session's
  lots `by` and `chat`; the lot keyed by part, colour, source, by and chat.
  An import in replace mode replaces only its own source's lots and sets
  (and those from before sources were kept, as the live api always did); a
  set typed by hand that a Rebrickable replace lists is kept once, as
  Rebrickable's. An id's reply is kept with it in `recent`, and a repeat is
  answered with it (`again: true`). A session's remove carries `was`, the
  count it was shown. An answer that held a lot at 100,000 says so
  (`done.clamped`, `clamped_lots`). A PUT (the whole collection, as rel-m267
  and desktop 0.17.0 send it to take a set out) is made as `remove_set` when
  it is exactly that: its sets the row's less one set number, its lots
  summed by part and colour the row's; anything else is refused 409 with
  words to update (it carries no read time, so no other difference made
  from it is safe). Colours must be a real colour code. Every import is parsed and
  mapped here (Rebrickable CSV with quoted fields, BrickLink XML, Rebrickable's
  API rows, typed set numbers) and nowhere else. Refuses: no sign-in (401),
  naming any account (`?owner=`, `?user_id=`, a body's `owner`: 403 — there is
  no way to ask for another's), a body over 1 MB or a collection over 5,000
  sets or 20,000 lots (413), a file that is not what it says, with its line
  (400). The table: one row per account, `owner` → `auth.users` on delete
  cascade, `sets` and `parts` as JSON arrays with size checks, row security on
  and, since 2026-10-24 (`supabase/no_client_access.sql`), no policy and no
  grant for any key a page holds: only `/api/collection` reaches it.
  **Applied to the live project 2026-10-12** with `tools/apply_sql.mjs`
  (the pooler, one transaction; the project keeps no Supabase CLI migration
  table, so it is recorded here and in HANDOFF.md, not there): table
  `public.collections`, its four check constraints, policies
  `collections_read_own`, `collections_insert_own`, `collections_update_own`,
  `collections_delete_own`; grants: `authenticated` SELECT, INSERT, UPDATE,
  DELETE; `anon` none. Nothing existing changed. `supabase/collection_ops.sql`
  (sequence `collections_rev`, columns `rev` and `recent`, trigger
  `collections_next_rev`, additive only; tried first with `--dry
  --try=tools/collection_ops_try.sql`) **applied 2026-11-06** the same way.

## How to reach it

```sh
godot --path .     # Build > My collection…  ·  P, then What do I need?
godot --path .     # File > Compare > Compare two sets or models…: 7140 for A, 9493 for B
curl -s -o /dev/null -w '%{http_code}' https://brickworks.diy/api/collection   # 401 signed out
```

## How to check it

```sh
python3 tools/minitest.py tests/test_collection.py        # a set's expansion against the raw tables
godot --headless --path . --script src/dev/collection_probe.gd
tools/probe.sh collection_arrives_probe   # fetched as they sign in, read first thing with no panel made
# two sets or models compared, and the list to buy (1400x900; PROBE_SIZE=1280x720 too)
tools/probe.sh comparesets_probe -- --shots=DIR
# a model checked against its set's own steps: ten sets, nine changes each (headless)
tools/probe.sh setcheck_probe          # SETCHECK_ONLY=7140-1 for one set, =time for the times;
                                       # each set is read and matched 3 more times on workers while
                                       # every frame adds library parts and edits the model
godot --path . --resolution 1400x900 --script src/dev/collection_ui_probe.gd   # needs a display
# the look (uxfixJ): set cards, figure card, Bring in from…, one parts table and one Buy or export
# whose words are File › Export's; pictures dark or --light, --phone at 390x844
tools/probe.sh collection_look_probe --pictures=DIR [--light]
# building from a set's parts: the counts down, undo, delete, over, saved (1280x720; PROBE_SIZE=1400x900 too)
tools/probe.sh setbin_probe -- --shots=DIR
tools/probe.sh setbin_time_probe        # the biggest sets' bins against the whole library's
# ...and in a browser, a local export with build/web/sets linked to assets/generated/sets
node tools/web/setbin_flow.mjs --url=http://127.0.0.1:9271/ --out=shots/setbin_web
# the endpoint against the real database, two throwaway accounts (.env sourced)
node tools/web/relay_server.mjs 8790 &
node tools/web/collection_probe.mjs --url=http://127.0.0.1:8790
BW_BYPASS=$VERCEL_BYPASS node tools/web/collection_probe.mjs --url=https://<a preview>
# in a real browser, against a preview (tools/deploy.sh without --prod)
BW_BYPASS=$VERCEL_BYPASS node tools/web/collection_flow.mjs --url=https://<a preview>/app --out=shots/collection_web
# loose parts (mybricks): the endpoint's lots, then the app by hand and over MCP, on a relay
node tools/web/mybricks_api.mjs --url=http://127.0.0.1:8790
tools/relay_probe.sh mybricks                     # a window, 1280x720 (PROBE_SIZE=1400x900 too)
# a set's missing parts and a set from a photo (mysets): the endpoint's op, then the app, on a relay
node tools/web/mysets_api.mjs --url=http://127.0.0.1:8790
tools/relay_probe.sh mysets -- --shots=DIR        # a window, 1280x720 (PROBE_SIZE=1400x900 too)
# marks left out of Build from, edit_collection missing=, through the sign-in screen (localbricks), on a relay
tools/relay_probe.sh localbricks -- --shots=DIR   # a window, 1280x720 (PROBE_SIZE=1400x900 too)
# a set kept built left out of the counts (keptbuilt): the endpoint's op, then the app by hand and over MCP, on a relay
node tools/web/keptbuilt_api.mjs --url=http://127.0.0.1:8790
tools/relay_probe.sh keptbuilt -- --shots=DIR     # a window, 1280x720
# where each part is kept (partplaces): the endpoint's op, then the window, the parts list, the booklet and MCP, on a relay
node tools/web/partplaces_api.mjs --pure                     # the op on rows made here, no network
node tools/web/partplaces_api.mjs --url=http://127.0.0.1:8790   # supabase/partplaces.sql applied
tools/relay_probe.sh partplaces -- --shots=DIR    # a window, 1280x720
tools/relay_probe.sh ppreview -- --ppout=DIR      # ppreview's attacks R1-R9, kept by ppfix
tools/relay_probe.sh ppreview2 -- --ppout=DIR     # R10 Put them there asks first, R11 30 lots in a step
# rebuilding the data, after tools/fetch_data.sh or a catalogue change
python3 tools/collection_data.py
python3 tools/collection_data.py --bricklink   # only the index's BrickLink colours, after colors.json
godot --headless --path . --script src/dev/collection_models.gd
node tools/apply_sql.mjs --look        # what the live table is (PG_MODULE=…, see the file)
# the model library: covers (GPU, ~30 min), staged, held to the format, looked at
python3 tools/library_build.py covers && python3 tools/library_build.py stage
python3 tools/library_build.py check && python3 tools/library_build.py sheet --count 60
python3 tools/minitest.py tests/test_library.py
python3 -m http.server 8961 --bind 127.0.0.1 --directory bench/results/library-2026-10-26 &
godot --headless --path . --script src/dev/library_open_probe.gd -- --base=http://127.0.0.1:8961/
godot --headless --path . --script src/dev/library_open_probe.gd -- --recount
tools/storage_library.py --check       # what the upload would send; without --check it sends it
```

Proves it when:

- `test_collection` passes: 6020-1, 10237-1 and 3931-1 come out of the shards
  exactly as a straight count of the raw CSVs (their own parts, their
  minifigures' parts, spares apart) says, and BrickLink 5, 86 and 11 read back
  as LDraw 4, 71 and 0 (and 9, 10, 77, 15, 74, 95 as 7, 8, 148, 43, 41, 315); every
  colour the shipped models use and the 30 commonest in the set inventories has a
  BrickLink number; colors.json carries `tools/bricklink_colours.py` exactly.
- `collection_probe` ends `every sum came out as it should`: the example car,
  owned as `collection_flow.mjs` owns it, is 61 pieces with 26 lots short, and
  its BrickLink wanted list carries all 26 (21 before colors.json had BrickLink
  numbers); 6020-1 is the Magic Shop's 47 pieces in 33 lots, a made-up set is named not guessed, two shops,
  Orthanc with spares and loose bricks sum exactly; 4073 compares as 6141 and a
  rubber tyre as black; the hand-made shortfall (12 pieces, 5 owned, 7 short;
  5/12 exact, 9/12 in any colour); 3794b standing in for 3794a, and 3660a,
  3660c and 4287a for the 3660b and 4287c Brickify lays; white 2 x 4s
  for red and blue, two 1 x 2s for a 1 x 4 twice with one left, three spares
  offered three times not four; the wanted list asking for 2 of 3001 and 3 of
  3010; three official models counting the same opened as listed; owning a set
  covering on average over 80% of its own official model (83% measured — the
  rest is the model's author and Rebrickable disagreeing: Light Grey for Light
  Bluish Grey, a hinge's two halves for the pair, a hose link by link); the copy
  on this device read back offline; the Rebrickable stand-in read over two
  pages, a token traded once, a bad key and a wrong password in words; and the
  assistant told what is owned and leading `search_parts` with it.
- `collection_ui_probe` ends `the shortfall, the ranking and the collection on
  screen`: What can I build? opens on every real set, 50 rows in order, the
  set owned left out, the first set short of something's What do I need?
  short exactly what its row says, Find a set by number and by name, 500
  pieces or more, Show 50 more; then Models. Look at
  `shots/collection_need.png`, `collection_build_sets.png`,
  `collection_need_set.png`, `collection_build.png`, `collection_own.png`.
- `setsbuild_probe` (headless) ends `every set ranked as Collection counts it`:
  all_sets.bin under 2 MB; every set put back from it is `OwnCounts.set_needs`
  of its shard record (all 20,183, packs too); against a pool of three sets and
  loose parts in other mouldings every set's owned and any-colour pieces are
  `Collection.coverage`'s, and a sample against 54 sets; ten sets counted by
  hand lot by lot; 7140-1's What do I need? short as its row. `holdout_probe`
  holds the ranking to the bench's held-out sets, and `app_tools_probe` holds
  `parts_list which="buildable"`'s block to the page's first 25.
- `comparesets_probe` (at 1400x900 and PROBE_SIZE=1280x720) ends `all good`:
  7140-1 (285 pieces, 1 spare not counted) against 9493-1 (571, 17 spares) is
  21 in both, 264 only in 7140-1 and 550 only in 9493-1 (21 + 264 = 285,
  21 + 550 = 571), each tab's rows summing to its count, Swap turning it round;
  the car (61 pieces) against 7140-1 is 5 in both and 56 to buy, its Pick a
  Brick file 27 lines summing to the 54 pieces with an element number, the
  one lot without one (2 x 3823 windscreens) named under the buttons; Compare
  with a save after it the side panel at the model's right again; over MCP the
  same counts in 1 call and the same file to the byte; a set under test
  refused in both. Look at `comparesets_both`, `_sets` and `_car`: the sheet
  inside the window, each row's part named.
- `mybricks_api.mjs` ends `every check passed`: an old collection (two sets, a
  CSV, an XML) kept with its sources through twelve lots added, one changed,
  one taken out, a stale count refused 409; a session's twelve apart, its
  remove from a stale count refused; an older app's Remove a set (PUT) taking
  that set out with every mark kept, and from a stale copy refused; taken back
  lot for lot; a Keep held at 100,000 saying so; a Rebrickable replace taking
  its export's lots too and a typed set once; five writes at once all kept;
  one id sent twice made once and answered as the first (an import too);
  malformed changes refused with words; Start over from a stale rev refused.
- the review's repros (`bench/results/mybricks2-2026-11-06/harness/run.sh`):
  R1-R19 against the api before (92043506), mybricks2's first round
  (da2286b8) and after, at 0 and 80 ms a database call, three times each; the
  last line is `0 LOST` after (25 at 92043506, 6 at da2286b8). `harness/review/`
  runs mb2review's own tests (review.mjs, dup.mjs, perf.mjs) on the api after.
- `mybricks_probe` (tools/relay_probe.sh mybricks, with `-- --shots=DIR`) ends
  `all good`: 12 of the car's lots added by hand, each in 3 actions or fewer
  (10 by search, 2 by a photo's answer); What do I need? short by exactly
  their pieces and 12 lots fewer; What can I build? a model made of them at
  100%; each changed and taken out by itself; the same 12 over MCP in 1 call,
  `parts_list which="need"` agreeing in 1; the copy on this device and another
  device's sign-in holding them; Take back leaving the old collection lot for
  lot; Start over asking; then, nothing lost in the window: a count typed then
  Remove pressed at once, a session's count typed then Keep pressed at once, a
  reply for an account signed out dropped, two MCP sessions naming no chat
  kept apart, a session's remove from a count changed elsewhere refused, a
  read answered after a later Add leaving the Add, a session's change and the
  window's made in turn, a change answered for a signed-out account told it
  may have been made; then rel-m267's and desktop 0.17.0's own collection code
  (from git) reading every lot, importing to Rebrickable's lot, and taking a
  set out with every mark kept, refused from a stale copy. Look at the pictures: `mybricks_row`, `_like`,
  `_loose`, `_need`, `_build`, `_claude`, `_taken_back`.
- `mysets_api.mjs` ends `every check passed` (35 checks): 7140-1 typed and 12
  lots marked in one op; refusals (a stale count 409, a set not there, a lot
  twice, a bad colour or part, a count over 100,000, no lots) changing
  nothing; the marks kept through a lot added, a count set, a Keep, a retype,
  a Rebrickable replace (carried), another set's remove_set and an older
  app's PUT; one id sent twice made once; a minifigure kept, a set number
  refused as one, taken out both ways; every mark off and the collection
  back lot for lot; 3931-1 typed and fetched, 1 of 2343/47 marked on each,
  a replace that keeps one copy keeps 1 and says the other (`unkept`), and
  with a BrickLink list's copy kept too, puts it there (lbfix2); 6141/29
  marked as 4073 on one entry and as 6141 on the other counted as one part,
  1 on the kept copy and 1 on the list's, and a fetch without 3931-1 saying
  it went with its marks (`gone`, lbfix3).
- `mysets_probe` (tools/relay_probe.sh mysets, with `-- --shots=DIR`) ends `all
  good`: the notice first, cancelled sending nothing; a box photo's 7140-1
  added in 3 actions, both endpoints asked once each (a JPEG, top 3, no
  colour), the top three offered by score, a stray minifigure passed over;
  12 of 7140-1's lots marked missing on its page: kept on the set, the pool
  12 less, the open 7140-1 model's What do I need? 12 more in exactly those
  lots; What it needs listing exactly those 12; 5 of them added as loose
  parts in the row, leaving exactly the other 7; Closest to whole by how
  much is missing; a minifigure from its photo kept and removed with the
  pool unchanged; a restart; rel-m268's and desktop 0.19.0's collection code
  reading every set and lot and their Remove keeping the marks; the older
  collection lot for lot at the end. Look at `mysets_photo`, `_marked`,
  `_need`, `_need_seven`, `_closest`, `_minifigure`.
- `localbricks_probe` (tools/relay_probe.sh localbricks, with `-- --shots=DIR`)
  ends `all good`, with the sign-in screen up as a person meets it
  (`Main.gate_for_probe`): signed out, nothing held and edit_collection says
  to sign in; signed in through it with a password (the age question
  answered); 7140 and 3931-1 typed; missing= marks 3 of 7140-1's lots in 1
  call, each said "was 0, now 1", the pool 3 less, `CollectionStore.marks`
  handed them, a part not in the inventory and a count past it refused with
  nothing changed, count 0 unmarks, none=true refused with 2 marked and
  both named unmark it whole; Build from it 282 of 285, the bar saying so; a
  restart and another device signed in to the account read the same marks;
  two tabs marking one lot from the same count, one made and one refused
  (409) and shown the account as it is; a tab a newer build has followed
  marks at the account and leaves the copy on this device byte for byte;
  two copies, Build from both 566 of 570 and from one of them 284 of 285;
  signed out the screen back and nothing held; the bar's line in de, fr and
  es. Look at `localbricks_gate`, `_marked`, `_build`, `_two_copies`,
  `_signed_out`.
- `keptbuilt_api.mjs` ends `every check passed`: first with no network, a
  Built column's cells (yes, a count, empty) and a BrickLink REMARKS of
  Built alone read as the mark, a person's note that begins with the word
  ("Built once, box opened") not; then on a throwaway account, an
  older collection (no `built` anywhere) read as it was; op `built` marks
  7140-1, the same id again changes nothing, a stale `was`, a set never
  owned (400, saying so), one gone since the rev shown (409, with the
  collection), copies past those owned and a set named twice each refused
  with words and nothing changed; the mark kept through own, a lot change, a
  set added, a Rebrickable replace import and an older app's PUT; own
  down to fewer copies unmarks the rest; Save's CSV (`Built` column) and
  XML (`<REMARKS>Built</REMARKS>`) read into an empty collection built
  again, a CSV with no Built column carrying the marks on replace, a Built
  cell of "maybe" refused; taken apart, the older collection lot for lot.
  Also with no network: the site's poolOf counts two copies, one built and
  three 3001s missing, 7 kept as one entry or as two with the marks either
  way, 17 of 20 with none built, and a kept built of -1, "2", 1.5, true,
  null, "abc", 2, 5 on 3 copies reads 0, 0, 0, 0, 0, 0, 2, 3.
- `keptbuilt_probe` (tools/relay_probe.sh keptbuilt, with `-- --shots=DIR`)
  ends `all good`: 7140 typed and 12 loose lots added, the pool 341 pieces
  checked by hand part by part against 7140-1's inventory and the lots; the
  row's Built mark pressed once, kept at the account (built 1), and the pool,
  the bin's My bricks tile for tile, What can I build?'s whole ranking and
  `submit_design mine=true` (a part only 7140-1 has, "1 over") all the 12
  lots alone, 56 pieces; the summary "56 pieces to build with, 285 more in
  1 set kept built"; pressed again all back to 341; edit_collection
  `{"built": ["7140-1"]}` in 1 call ("was 0"), refusals changing nothing,
  `{set, copies: 0}` back; a restart and another device read the mark; Save
  sets as CSV and as XML read back into an empty collection built; rel-m304's
  Collection, compiled from git, keeps the set and drops only the mark;
  two copies Built 1 of 2, 2 of 2, none; the new lines in de, fr and es;
  a built copy's spares still counted beside a part marked missing (the
  mark comes off the copies apart alone); missing= with built= refused;
  two copies, one built, three 3001s missing, counted 7 however the marks
  sit over the number's entries; a kept built of "2", true, 1.5, 0.5, -1 and
  null read as none, 2.0 and 2 as 2, 7 as the 3 copies; with My
  collection open, two presses taken back by two Ctrl+Z pressed in the
  window, each at the account, counts and all (56+570, 341, 56 back to
  341 and 626), the model's own history and parts untouched, and one whose
  marks another device moved on since refused, said, as the account has it;
  every line said, the undo's too, in de, fr and es.
  Look at `keptbuilt_marked`, `keptbuilt_bin`, `keptbuilt_two_copies`.
- `tests/test_collection_words.py` (minitest): op built's, own's and
  missing's refusals in words, run under node on api/collection.js.
- the live Brickognize (`bench/results/mysets-2026-11-07/live_photos.py`,
  ten Commons box photos, said, not gated): 7 of the 8 cropped to the box
  found, each first; whole scenes of box, bags and parts 2 of 10.
- `collection_probe.mjs` ends `every check passed` (44 checks): every import in
  LDraw's numbers, the other account refused by the endpoint, and straight at
  the database every session refused, the owner's too, and the anonymous key, the
  three size limits, ten malformed files refused with their line, and both
  accounts and their rows gone at the end.
- `collection_flow.mjs` ends `imported, short, exported, ranked and opened in a
  browser`: What can I build? opens on every real set, all_sets.bin fetched as it
  opens (under 2 MB), its first rows in 2 s (6 past the box's cores), the set
  owned left out, the first set short of something's What do I need? short
  as its row; then Models. Look at `1_need_empty.png` to `5_opened.png`
  (`4_build_sets.png`, `4_need_set.png`).
- `library_build.py check` says `0 problems` and `test_library` passes (the
  checker caught each of eleven ways of breaking a model, and the index built
  from every file holds: an author and a licence for each). Look at
  `bench/results/library-2026-10-22/sheets/`: every cover a built model,
  framed with a margin. `library_open_probe` ends `0 failures`: the index
  fetched from the served store, and three models (46, 654 and 9,163 parts)
  fetched byte for byte as LDraw has them, opened with the app's reader, their
  lots as models.json lists them (46, 635, 8,689) and their part count as the
  card says it, models.json's `c` and the index's `parts` (2026-10-26; it held
  the lots to the index before, which failed 2 of 3 once the index carried the
  builder's count); `--recount` finds every model's lots and count as
  models.json says.

Last proven 2026-10-12 on the preview of `133ed75`
(brickworks-4ox4aq5lj-xaxis-projects.vercel.app): `collection_probe.mjs` 44 of
44 against the deployed function, and `collection_flow.mjs` end to end — the
example car 61 pieces, 19 owned after the import and the typed 6020, 42 short
in 26 lots; the BrickLink list carried 32 pieces in 21 lots and said 5 lots
were left off, because the hand-made colour table had no number for the car's
Light Grey and Trans Very Light Blue. colors.json's `bricklink` (2026-10-12)
closed that: `collection_probe` has the same car and all 26 lots on the list.
A deployment carries the numbers once `colors.json` is rebuilt
(`tools/refresh_catalogue.py --colours`) and the index's BrickLink join with it
(`tools/collection_data.py --bricklink`, which leaves the shards alone).

## Gotchas

- **Godot exits 0 on a parse error**: read the probe for `SCRIPT ERROR`.
- Each page sits in a scroll of its own (`Whole_own`, ...). Where its
  controls leave its list under `LIST_LEAST` (a 390 x 844 phone's What I
  own), the list stops scrolling and the page scrolls whole
  (`page_scrolls_whole("own")`); elsewhere the list scrolls alone. A probe that
  scrolls to a row finds the nearest scroll that still scrolls. The phone
  case is checked by the web's `dialogs` check at 390 (a Label off the
  screen there was this, keptbuilt 11-16).
- New classes here (`Collection`, `CollectionStore`, `SetInventories`,
  `RebrickableAccount`, `CollectionDialog`, `TextFilePicker`) are not known to a
  `--script` run until `godot --headless --path . --import --quit` has scanned
  them: "Identifier not declared" from a probe means that, not a typo.
- The web build fetches `/sets/NNN.json` from its own deployment. A local
  export served by `relay_server.mjs --static` has none, and a typed set then
  adds no parts and says so ("the set inventories did not arrive"); nor
  `/sets/all_sets.bin`, and What can I build?'s real sets say "every set's
  parts did not arrive".
- `assets/generated` is the main checkout's, linked into every worktree:
  `tools/collection_data.py --index` in a worktree rewrites the one file every
  tree and the next deploy read.
- `What can I build?` reads the person's saved models from `user://models/`, so
  a probe on this machine ranks the owner's own saves too ("Yours").
- Minifigures and sets inside sets are expanded; BrickLink minifigures in an
  XML are not (nothing here says what is in one) and are counted as left out.
  A minifigure added from a photo is kept by BrickLink's number for the same
  reason, and counts no parts.
- Building from a set's parts (`set_bin.gd`) still offers a set's whole
  inventory, its missing parts with it: only the pool, What do I need? and
  What can I build? count what is there.

## Your sets and minifigures on the site (collect1, 2026-12-09)

The gallery keeps a collection as Brickset does, one tap a card, and it is
My collection itself: a set or minifigure had on the site is in the app.

<!-- covers: ui:the gallery's minifigures, ui:i have it and want on a card, ui:a minifigure's page, ui:your collection tab, api:/api/share?op=figs, api:/api/people?op=my_collection, cli:sitecollection browser flow -->

- `the gallery's minifigures` (`web/figs.js`, `web/minifigures.html` from
  `tools/browse_pages.py`, `api/_figs.js`, `api/share.js` `figList`): 17,405
  minifigures from `assets/generated/fig_catalog.json` (`tools/set_catalog.py`
  `build_figs`, Rebrickable's `minifigs` table, `tools/fetch_data.sh`), 48 a
  page, searched as `api/_search.js` reads sets, plus a number
  (`fig-000144`, `144`) and `4 parts`. `curl -s
  'http://127.0.0.1:PORT/api/share?op=figs&q=luke&theme=Star%20Wars'`.
  Pictures: `tools/set_pictures.py --figs` (fetch at 4/s, make, upload to
  `figs-cut2/card|page/`, each figure cut from its photo's ground onto one surface), served by `?op=fig_photo` at `/library/fig/N.webp`.
- `i have it and want on a card` (`web/card.js` `haveHtml`, `figCardHtml`,
  `web/keep.js` `fig:` keys, `web/site.css` `.keep.have`): every set card and
  minifigure card's foot row; a minifigure's own is `POST /api/collection
  {op: "own", set: "fig-000123", fig: true, was, qty}` (kept `{set, fig:
  true, name, src: "hand"}`), its want `POST /api/people?op=keep {list:
  "want", items: ["fig:fig-000123"], on}` into `wanted_figs`
  (`supabase/wanted_figs.sql`). `tests/test_figs.py` drives the op, the
  cards and the catalogue. The card says short words of its own, Have and
  Want (`sayIn("card", ...)`: Hab ich/Will ich, J’ai/Je veux,
  Tengo/Quiero), kept at every width (sitefixB): under a 250 px card
  (`@container keep-row`, the card's `.words`) Have is over Want and the
  lists button beside them; `design_flow.mjs` (pages `sets`,
  `minifigures`) fails a card's button with no word or a word cut, and
  `bench/results/sitefixB-2026-12-11/pics.mjs --only=cards` measures it at
  390 and 360 in four languages.
- `a minifigure's page` (`api/_figs.js` `figPage`, `?op=catalog_fig`):
  `/library/fig/fig-000144`, its sets as cards, I have it and I want it.
- `your collection tab` (`web/collection-view.js` `collectionView`, the one view by theme that
  `web/profile.js` `drawSets` and Your lists' I have and I want (`web/lists.js` `loadList`, `OWNING`) both draw,
  `web/profile.html` `[data-panel="sets"]`, `GET /api/people?op=my_collection`
  `api/_mylists.js` `myCollection`): `/profile?tab=sets`.
- `sitecollection browser flow` (`tools/web/sitecollection_flow.mjs`, local
  only in `preview_checks.sh`): on a local relay (`node --env-file=.env
  tools/web/relay_server.mjs PORT`), `heavy node --env-file=.env
  tools/web/sitecollection_flow.mjs --url=http://127.0.0.1:PORT --out=DIR`:
  browse, search as typed, a theme, signed out asks to sign in, a throwaway
  account has a minifigure twice and a set, wants both, GET /api/collection's
  answer written to DIR/collection.json, the Collection tab at 1280 and 390,
  dark and light; the account deleted. 2026-12-09: all passed.
- `collect1 probe` (`src/dev/collect1_probe.gd`, headless): the app's
  `Collection.from_json` reads `tests/fixtures/collect1/collection.json` (the
  flow's captured answer): the minifigure as a figure with its name and count
  2, named in an op by number and source, left out of exports; the set as the
  set.

## What it costs and where to buy it (buyparts, 2026-12-10)

Studio's buying loop with the builder's own BrickLink keys: prices only with
keys, and on the device that asked; the wanted lists for everyone.

<!-- covers: ui:prices with your own keys, ui:settings shops, ui:make it cheaper, lib:shop prices, api:/api/collection?op=shops, cli:shops relay test, cli:shops stand-in, cli:buyparts probe -->

- `settings shops` (`src/ui/shop_settings.gd`, Settings' `shops` section in
  `src/ui/controls_dialog.gd` SECTIONS): four fields (consumer key and secret,
  token value and secret; the secrets masked), Keep the keys (`shops_keep`,
  shape checked, `ShopPrices.KEY_SHAPE`, then the fields cleared), Check them
  (`shops_check`: one price, 3001 in Black), Forget the keys, Currency,
  Prices of (new or used parts), Hide colours with no sales, Forget the prices
  kept here. Without keys only the fields and what keys would do.
- `shop prices` (`src/collection/shop_prices.gd`, `ShopPrices.of(tree)`):
  keys in `KeyStore` (`user://shop-bricklink.key`, the keychain where one
  answers); each call signed here (OAuth 1.0 HMAC-SHA1, `ShopPrices.signed`),
  so the secrets never leave the device; desktop asks BrickLink itself, a
  browser through the relay; ten a second at most (`PER_SECOND`, one relay
  request a second), 5,000 a day counted (`PER_DAY`); each answer kept in
  `user://shop_prices.json` by shop, item, colour, condition and currency with
  its day, fresh for 7 days. `ShopPrices.origin_for_checks` and
  `relay_for_checks` point a probe at the stand-in; nothing in the app sets them.
- `prices with your own keys` (`src/ui/inventory_panel.gd` `_take_prices`,
  `show_costs`, `src/ui/parts_table.gd` Price column, `src/ui/colour_picker.gd`
  `_price_marks`): each row's Price (count × the six-month average, "no
  sales", "not sold"), the row over the list with the model's total
  (`parts_cost`), pressed: each sub-model (its wanted list
  `parts_costs_list_N`) and each step (`Instructions.plan_paced`, the
  author's steps); a part's colours $, $$, $$$ by third of its priced colours.
- `make it cheaper` (`src/collection/cheap_swap.gd`, a `RareSwap`):
  the 20 dearest lots, each its three nearest colours of the same finish and
  a print's plain part priced, the cheapest that saves 10% offered, only a
  close colour picked; `parts_cheaper`, then `parts_cheaper_now`, one undo
  step ("made N lots cheaper, … saving $X").
- the wanted lists, no key (`src/ui/exports.gd` `_to_bricklink`, rows
  `parts_bricklink_add` and `parts_brickowl` of `src/ui/shop_menu.gd`): the
  XML on the clipboard and https://www.bricklink.com/v2/wanted/upload.page
  opened; the same XML as `NAME_brickowl.xml` and Brick Owl's wishlists opened.
- `/api/collection?op=shops` (`api/_shops.js`, routed in `api/collection.js`
  before sign-in): POST {shop: "bricklink", calls: [{path, auth}]}, 1 to 20;
  only the price guide's path, only BrickLink's API host, each header part
  checked, nothing kept or logged, answers trimmed to the guide's summary,
  `Cache-Control: private, no-store`.
- `shops stand-in` (`tools/web/shops_stand_in.mjs`): BrickLink's price guide
  with its own made-up keys (`KEYS`), checking each signature by its own code,
  429 past 10 a second or 5,000 a day, 250 ms ± a third a call; `--relay`
  answers the relay too; `GET /stats`.

```sh
python3 tools/minitest.py tests/test_shops_relay.py     # the relay's secret checks, against the stand-in
tools/probe.sh buyparts_probe --no-pictures              # headless: keys, cold/warm/relay timing, costs, cheaper, lists
tools/probe.sh buyparts_probe --pictures=@out             # in a 1280 x 800 window, the pictures too
PROBE_SIZE=390x844 tools/probe.sh buyparts_probe --phone --pictures=@out
```

Gotchas: the probe starts the stand-in on 15871 itself (node on PATH) and
kills it at the end; a run killed early leaves it, so kill that port's node
before another. The real shop is never asked by any check: a live check with a
real key is the owner's (bench/results/buyparts-2026-12-10/FOLLOWUP.txt).
