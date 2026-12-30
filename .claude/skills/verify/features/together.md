# Together

Two people build one model at once, live, each in a browser or the desktop
app, joined by a link (docs/TOGETHER.md).

<!-- covers: ui:build together, lib:building together, api:POST /api/together, cli:together probe, cli:together browser flow, cli:together desktop probe, cli:together timing, ui:watching a build live, ui:building now listed, cli:live flow, ui:a Build together link's page, cli:invite flow, ui:Build together asks a nameless builder's name, ui:a guest joins with just a name, ui:a guest signs in mid-session, ui:build it with a friend -->

## Sub-features

- `a guest signs in mid-session` (reds10, 12-10; `api/together.js` `member`,
  `Together.become_member`, `Main._become_together_member`, the door
  `Account.DOORS.chat`): a guest's tab shows **Sign in to chat**
  (`together_chat_sign_in`) under the chat's note; once signed in (and the
  age question and the beta's welcome answered, `Account.wholly_in`) the app
  asks `op=member {s, pass}` with the account's sign-in: the account is put
  in the session (refused for one the owner took out, a forged or another
  session's pass, a pass of a removed guest), the guest's row left, and the
  answer is who is in it and the account's chat words. This side then sends
  from a client of the account's (the guest's parts stay named as the
  guest's), polls as the account, keeps its place, and never joins again:
  the model and the session stay. Chat opens with the account's words ("" at
  13 or over); a member whose words said "one question first" asks
  `op=member {s}` again once the age question is answered. The page reads
  `window.brickworksTogether.guest` "" and `.was_guest` the name. The
  account is named as a join names one (its profile's name, else "Builder
  N"), and with no profile name the name-at-join field offers the guest's
  name, one press to keep as their profile's. Checks:
  `tests/test_together_guest.py` (member: in without joining again, chat
  after the age question, the refusals) and `tools/web/invite_flow.mjs` step
  3m (Kit at 1280: a guest's part, Sign in to chat, the code, in with the
  account in place, a chat line reaching Ann, the guest's part still Kit's).
- `build it with a friend` (reds10, 12-10; `FirstBuild._build_with_friend`,
  `Main.build_with_friend`, `TogetherDialog.start_and_copy`): the first
  build's end card offers **Build it with a friend** (`first_build_friend`)
  beside **Share it** (the card's three answers flow onto two lines inside
  its 300 points); one press puts the card away as done, opens Build
  together, starts a session on the house (the account asked in place
  first, the session's door) and puts its link on the clipboard, said on the
  status line. Counted as a share in the loop (`api/_loop.js`). Checks:
  `first_build_probe` (i): the three answers whole inside the card, the
  press opening the session's tab.

- `a guest joins with just a name` (togetherguest, 12-10, beatall #9;
  `api/together.js` `guest_join`/`GUEST_OPS`, `supabase/togetherguest.sql`,
  `Together.join_as_guest`, `Main._together_guest_ask`/`_join_as_guest`,
  `TogetherDialog.guest_invite`): a link opened signed out asks "What should
  the others call you?" in the session's tab from the frame the page's screen
  lifts on (`Main._together_invite_early`, uxfixZ: it was an empty studio with
  Parts open until the account and the invitation answered; the status line
  says no "Nothing built yet" under it; `src/dev/uxfixz_probe.gd` guest)
  (the name-at-join's field,
  `together_name_field`) with **Join the build** (`together_guest_join`) and
  **Sign in instead** (`together_guest_sign_in`, the door as before). In as a
  guest: a pass for join, send, poll, point, leave and snapshot only
  (`Authorization: Guest <pass>`), changes from a client the server gave
  (`g` + 15 hex, `authorOf`), numbered under the owner. No chat, no pinned
  comment, either way (`CHAT_WORDS.guest`; the SQL refuses them too); the
  name checked as a profile's and never a web address, an email or the
  session's own words; shown only in the session (never its page or its
  watchers). The owner's tab: `(guest)` and each person's part count, the
  first part said on the status line, `window.brickworksTogether.made_by`
  (uid to name); × removes in one press (`together_remove_N`; that device and
  address stay out), then **Take their parts away** (`together_take_away`,
  one undoable step); **Turn the link off/on** (`together_link_switch`,
  `op=link`; the link's page says it is off). Joins without an account: 10 a
  link and 20 an address in 10 minutes, 8 guests in a session at once.
  Checks: `python3 tools/minitest.py tests/test_together_guest.py` (the
  handler against the relay's held tables: a forged pass, a guest's chat and
  comments, past each limit, a removed guest back by device and address, the
  link off, nothing of a guest kept but their name and keyed hashes);
  `tools/web/invite_flow.mjs` step 3g (strangers at 1280 and 390, timed from
  the name asked to the part in Ann's own studio, named as theirs; Robin
  removed, the part taken away, Robin refused back; the link off and on) and
  `tools/web/together_flow.mjs` step 6g, each against a relay holding
  `together_guests` too (`--hold=...,together_guests`) until the lead applies
  the SQL.

- `build together` (`src/ui/together_dialog.gd`, `TogetherDialog`): Tools,
  Build together… (`Shell` command `together`, `Main.open_together`), Share's
  **Invite to build** (`together_invite`, `SharePanel.invite_wanted`,
  `Main._invite_to_build`: starts a session if none is live) and the app
  bar's faces. At a desk under the frame it is never a dialog (uxfixJ,
  uxaudit5 item 7): `Main._together_docks` lends it to the right column as
  the **Together** tab beside the **Inspector** (`InspectorPanel.lend_together`,
  `panel_tab_together`, `panel_tab_inspector`; `TogetherDialog.dock`, the
  chat filling the column), kept there while a session is live
  (`Main._show_together`), the Inspector's tab putting it away (`together_close`
  is that tab while docked); on a phone (and Simple) it is the sheet/dialog as
  before. While a session is live the others' faces stand before Share in
  the app bar (`src/ui/together_faces.gd`, `TogetherFaces`, `ModelBar.builders`,
  `together_faces`): three at most, here first, away dimmed, "+N", each the
  person's letter on their session colour (`Together.colour_of`), the same
  face as their row in the tab; pressed, the tab. Proven by
  `together_presence_probe` (windowed, 1440x900, and PROBE_SIZE=390x844 for the
  phone's sheet; `--pictures=DIR` dark and light). Out of a
  session: a note, **Start a session**, and a field to paste a link with
  **Join** (Enter on an empty field does nothing). In one: the link with
  **Copy link**, each person with "here" or "away" (the owner's view has
  **Remove** beside the others), and **End the session** (owner) or
  **Leave**, and a short chat (`together_chat_field`, `together_chat_send`;
  for an account under 13 or not yet asked its age, a line saying why
  instead). The chat's field keeps the keys after Enter, so the next line is
  typed straight on (`keep_focus_on_enter`; let go, its letters were the
  studio's keys and opened the Minifigure dialog over the model: together_flow
  5d "five more lines … each in the chat", reds7). A browser opened at `/app?together=<secret>` (the shell maps it
  to `--together=`) joins once signed in and the first model is down
  (`Main._maybe_join_together`), then shows the panel. Controls for checks:
  `together_start`, `together_join_field`, `together_join`, `together_copy`,
  `together_end`, `together_remove_N`, `together_close`. The owner's watch controls (buildlive): **Open to watchers**
  at the far end of End's row (`together_watch_open`,
  `Together.open_to_watchers`), and once open **Close to watchers** in its
  place (`together_watch_close`), with a row above of how many watch
  (`op=watch_count` every 20 s while the panel is open) and **Copy watch
  link** (`together_watch_copy`), and each watcher who asked with
  **Give a seat** (`together_seat_N`, `Together.give_seat`); none of it for
  a joiner. A watcher's line is in the chat by its `~by` name. Ending a
  watched session emits `watched_ended`, and `Main._keep_watched` shares
  progress as a version when the model is shared (`together_watch_probe`,
  headless, no server).
- `building together` (`src/net/together.gd`, `Together`): start (uids for
  every part, a snapshot), join (opens the text, matches parts to uids, pins
  each to the owner's exact state and lift), capture (the world's change log
  since the last revision; every part when a builder step changed), send
  (one request in flight, up to 200 changes), poll (long-poll, ~20 s), take
  (numbered changes in order; another's change to a part with one of mine on
  its way waits until mine is numbered; a copy's change seen twice put down
  once), per-person undo/redo (puts a part back only where it is still as
  the step left it). The model's own state as keys of their own
  (`_meta_now`: `~title`, `~floor`, `~hidden`, `~motions`, `~looks`,
  `~unit_steps`, `~broken`, `~lights`, `~sublines:<def>` a key per
  sub-model holding its own lights' and views' lines alone (read at the
  edge by `TogetherWords.sublines`), and `~frame:<path>` a key per copy
  holding where its lights and views stand (`Together.FRAME_KEY`,
  `_frame_words`, read by `TogetherWords.frame`: a place and a turn, a
  path of at most 400 characters), so two people moving two copies at once
  each keep the other's (pcredesign T6); the relay allows them in
  `api/together.js` SUBLINES and FRAME. `Together.undo` puts back `~lights`
  and the `~sublines:` and `~frame:` keys one step moved as one or none,
  and when somebody else changed one since, the whole step is held back,
  its parts too, said as `undid nothing: somebody else changed <what>
  since` (T7)),
  read every 250 ms and on each
  builder step, so a rename or Make on one side and the lines it carries go
  in one op; a change `check_edit` makes as the keys and the mouse do is
  followed as one by hand is (`Together._edited`:
  `ModelStore.looks_follow_edit`), before it is sent;
  a part made in the app sent as `~part:<id>` with its files. One an older
  app named (no tag of its text, so two people's can share it) goes to the
  session as `<id>-<tag>` (`CustomParts.carried_name`, its files and
  pictures renamed, `carried_files`) and each side reads the session's
  names as its own parts (`Together._wire_changes`, `_local_changes`,
  `_local_name`; a joiner's open renames another's by the same tag,
  `ModelStore.renamed`); an older app's own name for another part than
  mine is built under a name of its own (`_add_made`). Up to moulds4 a
  joiner who had another part of that name drew theirs as the joiner's and
  a save wrote the joiner's over it. `made_ids_probe --made-stage=together`
  (both sides, no server). A 400 naming a
  `~` key the relay does not know (an older relay) drops that kind from what
  is unsent and from then on, said once (`_drop_unknown`,
  `TogetherWords.not_carried`; the `~sublines:` and `~frame:` keys one
  kind, said as what stays where it was on the others' side), never a
  retry loop. A 400 saying a value is too long to carry (`checkMeta`
  "long", `metaMost`) drops that key alone, keeps it here, and says so once
  (`_drop_long`, `TogetherWords.too_long`, T9). Another's change that
  undid one of mine within `OVERTAKEN_MS` is said by what it changed
  (`_overtook`, `TogetherWords.overtaken`: a part, N parts, the model's
  lights, a sub-model's lights and views), and only then. Chat as
  `~chat` ops (`messages`, `chat_words`). Pointers: `op=point` four times a
  second while the part under the mouse or the ghost moves
  (`Main`'s `pointer_at`), the others' drawn as a dot and a name at a
  fixed size on the screen (`pointers_shown`); one that leaves the model
  is sent as gone once it has stayed off 250 ms (`OFF_MS`), so crossing a
  gap between parts it does not blink. The server tells each
  `op=point` at once to every poll waiting in the session on the
  session's Realtime channel (`channelOf`, `tell`, `listen` in
  api/together.js), and a poll answers with it; it also reads who is in
  it every 250 ms, and every 100 ms while another's pointer moved in the
  last 2 s if it is not listening yet. A poll listens first and reads who
  is in it once its channel has joined (at most 250 ms after it began),
  once: what was told before is in that read (pollreads; the `begins`
  case barring its reads by how often, a join slower than a read on
  purpose). The changes wait for no channel: read at once and every
  100 ms while it joins, and a change found then answered at once
  (`changed`: made 30 ms into a poll whose channel joins at 240, given
  at its next read of them). A browser's poll asks
  `stream: true` and reads its answer a line at a time (`_ask_page`,
  `_on_page_heard`): who is in it comes as a line
  `{more: true, people, seen, at}` the moment it changes and the poll
  waits on; the desktop's is answered whole (`tests/test_together_poll.py`,
  the channel stood in for; Vercel needs `supportsResponseStreaming`,
  tools/deploy.sh). Going back in: the session kept in
  `TabSession.path("together.txt")`; `Main._maybe_join_together` rejoins
  without asking after a reload or a restart. In a session
  `EditVerbs.press("undo"/"redo")` and `go_back` route here. Leaves the
  session when the model is replaced (Open, New, Clear). On the web it says
  its state to `window.brickworksTogether` (live, owner, link, seq, waiting,
  people, parts, trips, ended, can_undo) and takes
  `window.brickworksTogetherAsk` (edits for `check_edit`, or `{text:true}`
  for the file, its hash and the uids).
- `POST /api/together` (`api/together.js`, `supabase/together.sql`): ops
  `start`, `join`, `send`, `poll`, `end`, `leave`, `remove`, `point`. Chat
  follows comments' rule (13 or over, not barred, words filtered); an
  under-13 reader's copy of a chat op has the words taken out. Numbers come
  from `together_append` under the session row's lock. Names: the profile's
  when `shown_publicly`, else "Builder N"; never an email. A profile made or
  renamed mid-session names its person from then on: saving it renames them
  in the sessions they are in (`api/people.js` saveProfile; a busy session,
  every poll shorter than 5 s, never named them before, together_probe 3d);
  a poll that waits `NAME_MS` (5 s) looks at its person's name again, once;
  and one joining again is named by the profile as it is then (walk256 BT1:
  names were fixed at the first join). The owner's view
  goes in the session's snapshot (`CadCamera.aim`), and whoever joins opens
  on it (`aim_at`), not framed on the parts alone. The panel keeps who is in
  it to 3 rows and the chat to 4 lines, each scrolled, so it does not grow
  and Close does not move (`TogetherDialog._hold_heights`). The chat goes to
  its newest line once that is laid out (`LaidOut.to_end`): a call deferred
  from the line's arrival ran before the layout made room for it, and the
  chat stopped a line short every time (`together_chat_probe`, headless).
- Seeing each other (APP_UX B8): `op=point` carries `{at, sel, view}`
  (the selection by uid, at most 500; `CadCamera.aim`); the server re-reads
  people every 250 ms while a poll waits. Each other person's selection is
  outlined in their colour (`Together._outlines`, a `SelectionOutline`
  each; `selections_shown()`), their colour their place in `people`
  (`colour_of`). **Follow** on a name in the panel (`together_follow_N`,
  `Together.follow`): the view goes where theirs goes until this person
  moves it, presses Stop (`together_stop_following`, in a frame of their
  colour over the model's column) or they leave. While neither view moves
  nothing is drawn: `src/dev/idle_probe.gd` ("following another's view,
  standing still") fails past one frame a second.
- Pointing a part out (pointat, APP_UX8 #17): **Point it out to the
  others** (`Shell` command `together_point`, Alt-W in
  `Keymap.PRESET_KEYS`, on a part's right-click menu only in a session,
  under Comment on it…: `Shell._row_while`, `_shown`) points out the part
  under the pointer from the key (`Main._pointer`, `EditVerbs.brick_at`),
  else the selection; `Together.point_at` (up to `LOOK_PARTS` 50) outlines
  it on every screen in the pointer's colour (a `SelectionOutline` of
  `LOOK_WIDTH` 4) with their name over it (`_look_marker`: "You" or "Your
  Claude" on their own), says "<name> points at <part>. Esc puts it away."
  on the others' bars, for `LOOK_MS` 5 s from when it was pointed out.
  It goes with the pointer, not the numbered changes: `op=point`'s
  `look` {n (unix ms), sel by uid, at, age, claude} (`_pointer_now`,
  sent at once past `POINT_MS` by `_look_due`), kept by the relay with
  `since` (its clock less the age; `lookOf`), given by a poll as each
  person's `look` {n, sel, at, claude, age} while under 5 s (`lookOut`;
  the signature takes its n, and is as it was with none), read at the
  edge by `TogetherWords.look`. Shown here until 5 s after it was pointed
  out less its age when heard (`_show_looks`, `_expire_looks`); a key
  heard is never shown again (`_looks_heard`). Sent before it is drawn
  here (`point_at` draws it the frame after, `_show_looks_next_frame`: a
  browser's fetch goes out only once its frame is over), and drawn by one
  outline per person kept hidden between points (`_look_outlines`, let go
  of after `LOOK_KEPT_MS` 60 s without one or at the session's end): a new
  outline's targets held the frame that drew it 200-600 ms on a preview
  under load. Esc while one is shown
  (`Together._input`, before Main's) puts them away and nothing else: the
  pointer's own taken back from everyone (`take_back_look`, a point
  without it), another's on this screen alone. MCP `point_at` (part= or
  parts=, a "look" tool) is the same as their Claude's ("Ann's Claude").
  The panel's note says how (`TogetherDialog.POINT_WORDS`, its key from
  the keymap). For checks: `looks_shown()` [{who, n, name, colour, parts,
  left}] (also `window.brickworksTogether.looks`), `timing.looked`,
  `look_sent`, `look_shown`, `look_drawn`, `look_gone`.
- Comments pinned to parts (`src/assembly/pinned_comments.gd`
  `PinnedComments`, kept on `ModelStore.pins`; `src/ui/pins_view.gd`
  `PinsView`, the marks over the model's column; `src/ui/pins_panel.gd`
  `PinsPanel`, Tools, Comments…, the `comments` Shell command, also on a
  part's right-click: a panel of the tools' column, so the right column's
  Comments tab at a desk and the tools' sheet on a phone, the model in reach
  to select the part it asks for, posting by Post (uxfixK, uxaudit6 item 7;
  `PROBE_SIZE=1440x900 tools/probe.sh toolslot_probe` its comments part):
  a `0 !BRICKWORKS PIN {json}` line each in the
  file's head; a builder `"pins"` undo step each (`Builder.pins_hook`); in
  a session a `~pin:<id>` key each with its part by uid. Chat's rule in a
  session (422 for an account that may not chat); an account under 13 is
  sent none (`api/together.js` takes them out of its ops and its join; a
  model sent in parts carries its comments in the session's row, never in
  the parts, and the app takes none from the parts). Not drawn when `ModelStore.read_only`
  (a shared link's viewer). Controls: `pins_field`, `pins_pin`,
  `pins_close`, `pins_resolve_N`, `pin_mark_N`, `pin_resolve` (the card's).
  The field keeps the keys after Enter, as the chat's and a step's comments
  box do (`FocusGuard.KEEP_ON_ENTER`, reds7); one-shot fields (Ask the
  builders, the Inspector's note, Share's name) still let go.
- Changes on their way when a page goes: each send a kept-alive fetch
  (`KEPT_ALIVE_SEND`), and kept as queued with the tab's session
  (localStorage `brickworks.together_pending.<TabSession id>` on the web,
  `together_pending.json` in the session's folder on the desktop); sent by
  a kept-alive fetch at `pagehide`, by the desktop's quit
  (`Together._exit_tree`, a blocking send of `GOODBYE_MS` at most), and
  sent again by the next page to take up the session: the tab reloaded, or
  the next tab after it was closed (`_restore_pending`, `timing.restored`).
  A page closed mid-frame never runs `pagehide`; only the kept copy brings
  those (tools/web/together_close.mjs).
- A model over 4 MB (`supabase/together_big.sql`, not applied until the
  lead does): `op=start {stored}`, `op=upload`, `op=snapshot`
  (`Together.parts_above`, 3.5 MB; parts of 2 MB). Without the table a big
  model is refused as before.
- `together probe` (`tools/web/together_probe.mjs`), `together browser flow`
  (`tools/web/together_flow.mjs`), `together desktop probe`
  (`src/dev/together_probe.gd`), and `together_pins_probe` (the real app
  in a window): below.

- `watching a build live` (`web/live.js`, `web/live.html` at
  `/live/<watch>` and `/<lang>/live/<watch>`; `api/together.js` "Watching";
  `supabase/together_watch.sql`): the designer opens their session to
  watchers (`op=watch_open {s}`, owner only, 13 or over; `op=watch_close`;
  `op=end` closes it too and answers `watched`). Its public name `watch` (12
  letters) is not the secret: `op=send`, `poll`, `join` and `seat` never take
  it (`send {w}` 403). A page opens on `op=watching&w=` (the model as it
  stands, its chat, the show's channel and the relay's public key) and hears
  each change on Supabase Realtime (topic `live:<hmac>`, event `show`), each
  message signed by the relay (Ed25519 from HKDF of the secret key): a page
  drops anything unsigned or forged (`window.brickworksLive.dropped`). A gap
  is read back by `op=watch_ops {w, after, viewer}`, which is also the page's
  heartbeat every 20 s (`together_watchers`, the peak). Signed in: a line
  (`watch_say`, 13 or over, not blocked, 8 a minute; `~chat` and `~by` in the
  log, which the studio hears as any line), Ask to build (`watch_ask`, once
  in 2 minutes), and the seat the designer gives (`op=seat {s, who}`: the
  secret sealed AES-GCM in a `~seat` op, read back only by its own asker
  through `watch_seat`). `window.brickworksLive`: `heard[seq] {at, via}`,
  `drawn[seq]`, `bricks`, `channel`, `verified`, `dropped`, `ended`.
- `Build together asks a nameless builder's name` (uxfixP, 12-10, the lead's
  call): an account 13 or over with no profile name, in a live session it
  joined (never one it owns: uxfixZ, uxaudit10, `Together.owns`), is asked
  once in the session's tab, over who is in it,
  "What should the others call you?" (`TogetherDialog.ask_name`, controls
  `together_name_field`, `together_name_save`, `together_name_later`).
  `Main._check_together_name` asks `op=feed_count`'s `me` once a session;
  `Main._save_together_name` posts `/api/people?op=profile` with the name and
  a handle made from it (another number on a 409), so the profile's rules
  apply and saveProfile renames them in the session at once; a refusal is
  said under the field. Saved or Not now, never asked again on the device
  (`ShellPrefs` `together_name_asked`). Never anything of the email. Where
  the columns take turns the status line says where it is. Check:
  `tools/web/invite_flow.mjs` step 3 (a fresh account at 1024 x 768 presses
  `rail_right_together`, types a name, Save): Ann's `op=join` names B as
  typed, "Builder 2" before, and the question goes once answered.
- `a Build together link's page` (invitepage, 2026-12-09; `web/together.html`
  and `web/together-invite.js` at `/together/<secret>` and
  `/<lang>/together/<secret>`): the link `op=start` and `op=join` answer
  (a seat's, `watch_seat`, is still `/app?together=`). The page asks
  `op=invite {s}` (POST, the page's sign-in if it has one): `{title, parts,
  by, you, bricks, meshes, colours, root}`, each brick `[part, colour, 12
  numbers]` with no uid; `by` "" for an owner a visitor may not be shown
  (under 13: the page says "A builder"); 404 made up, 410 ended, 403 for a
  signed-in person the owner removed; `you` "owner" or "in". Join the build
  is `/app?together=<secret>` in the page's language (`appAt`); signed out,
  the studio's way in says `TogetherLink.door_words` ("Sign in to join
  Ann’s build of “…”") with `door_reason` under it (`Main._together_door`,
  the gate's `ask_for`; `window.brickworksAccount.door {title, line}`), and
  `_maybe_join_together` joins once they are in. `window.brickworksInvite`:
  `state` (loading, invited, owner, in, unknown, ended, removed, unread),
  `title`, `by`, `parts`, `drawn`, `shapes`. Acts: `together.invite_open`,
  `together.invite_join` (pushed to `window.brickworksActs`, web/tally.js
  PAGE_ACTS) and the studio's `run together_joined`. The route answers
  no-store, noindex, no-referrer (deploy.sh `invite_headers`): only a
  deployment shows them, which the flow checks there.
- `building now listed` (`web/live-now.js`, `[data-live-now]` in
  `web/index.html` before the feed's head and in the profile's head,
  `api/people.js`): `op=live[&handle=]`, builds open to watchers whose
  designer was heard in the last 90 s, shown in public, not a test account's
  (`&tests=1` the checks' own); `dataset.liveCount`. Hidden when there is none.
  On the home (`data-live-as="posts"`, samecards 2026-12-25) each show is a
  post of the feed leading `#stream` itself (`live-now.js` `post`, `lead`:
  who, the picture marked Live, its title, how many watch, Watch; Building
  now the box's heading over the stream), the stream's posts filling the
  rest of their row (`web/landing.js` `even`), so no card under "What
  builders are making" is another size and no row has a hole
  (`tools/web/feedsize_check.mjs` measures one, two and five); a profile
  keeps its row of small cards (`.live-card`). Each show's `picture` is its
  model's as `/m/` serves it (`pictureOfShow`: `.webp?v=`, else `.png`, else
  null, read from `shared_models` beside the rest, published only); a card or
  post asks only that, and wears the build mark (`.none`) in a box of the
  same size where it is null (leftover1230: it guessed `/m/<model>.webp`, a
  404 for a model shared from the site). `tests/test_live_pictures.py` runs
  the handler; `tools/web/live_pictures_flow.mjs` counts the page's /m/ 404s
  and measures both boxes.

## How to reach it

    set -a; . ./.env; set +a
    tools/export.sh web
    node tools/web/relay_server.mjs 9011 --static=build/web &
    # before supabase/together.sql is applied to the project the server talks to:
    #   ... --hold=together_sessions,together_ops,together_people
    # and before supabase/together_big.sql, for a model over 4 MB:
    #   ... --hold=together_sessions,together_ops,together_people,together_snapshot_parts

Then in a browser at http://127.0.0.1:9011/app (signed in): File, Build
together…, Start a session; open the link in a second browser profile
signed in as someone else.

## How to check it

- Server half, seconds: `node tools/web/together_probe.mjs
  --url=http://127.0.0.1:9011` (or `--url=<preview>` with `BW_BYPASS`).
  Expect `all ok`: 40 concurrent sends numbered 1..40 once each, read back in
  one order by both; p50/p95 of a change reaching the other's poll; made-up
  link 404, never-joined 403, removed 403 (poll, send, join), ended 410.
- Engine, headless, a minute: `godot --headless --path . --script
  src/dev/together_probe.gd -- --api=http://127.0.0.1:9011`. Expect
  `together probe: all passed`: the house byte for byte after join, ~55 of 60
  random edits, the same hash on both, the same part moved by both ending in
  one place, each undo its own and one leaving a part changed since.
  Section 4f: a change held as the copy quits reaches the owner in the
  quit itself (`Build together: 1 change ... sent as the app quit: taken`).
  Section 7 (`--only=drive` alone, about 10 minutes, the relay serving this
  tree's `api/` for its `~moved` key): the racer's drive kept, undone and
  redone by the one who joined and then by the owner, with its 8 rims held
  on their way to the one who joined past the join's wait; after each step
  the model where it went on both (0 parts apart), every redo whole (none
  "left ... changed since"), then the rims let go: 92 parts and 4 of 4 drive
  joints on both, each rim once and 0.00 LDU in its tyre, the same file on
  both. On pre261 (ee8773128) 7 of its checks fail (drvcheck3 T).
  Section 6b (`--only=lock` alone, a few minutes): a Technic hinge's joint
  locked by the owner holds for the one who joined (a drag on it and a move
  of its pin by the keys refused by "Beam's joint"), unlocked by the one who
  joined it turns for the owner, locked by them it is refused for the owner,
  and the same file on both with one `0 !BRICKWORKS LOCK` line (jlfix: up to
  then the room's `~motions` carried no lock, and another's motions arriving
  took every lock off).
- A page closed with a change on its way, about 10 minutes for 30 rounds:
  `node tools/web/together_close.mjs --url=http://127.0.0.1:9011
  --rounds=30 --held --frame=600` (the relay holding the together tables).
  Expect `together_close: none lost`, each round "as it went" or "on the
  next visit". With `--frame=600` most go on the next visit: a page closed
  in a long frame runs no `pagehide`. Before the fix: 29 of 30 lost.
- Whole thing, about 30 minutes, two SwiftShader browsers and a headless
  desktop copy: `node tools/web/together_flow.mjs --url=http://127.0.0.1:9011
  --out=DIR` (`--desktop=no` without the desktop's half). The desktop's
  half runs godot from the checkout, so it needs `tools/fresh_import.sh`
  first: a tree never imported fails at once, one line, exit 2, and a
  godot that ends before it joins fails the flow in its own last words.
  train.sh never names `together` on the web lane (preview_checks.sh
  `ENGINE_CHECKS`): refused named, left out where lean.py adds it. Expect
  `together_flow: all ok`: the edits made and the hash equal in both
  browsers and the desktop; then each kind of the model's own state (name
  typed, floor, printed part, step, booklet look, motion, hidden colours)
  byte-identical after each; Ctrl+Z; latency p50/p95; a reload and an
  offline spell rejoining; the owner's pointer drawn in the other view;
  chat heard by the desktop and refused to the under-13; the guest opening
  on the owner's turned and zoomed view; the owner's profile made
  mid-session naming them in both browsers while the under-13 stays
  "Builder 2"; six chat lines and Close where it was; a real MCP
  `edit_model` from the owner's Claude reaching the other browser. Then
  B8: the pointer over 40 moves to the frame the second page drew its dot
  in, twice (after the 50 edits, and on the rich car): p95 under 1 s, or
  95% under 1 s or on the pages' own time (the move less its trip, within
  the owner's frame before it sent and 3 of the second page's while it
  drew), as the change measure; stages send, reach, frame, Follow and its frame, the owner's selected part outlined
  in their colour off the second page's pixels, the wheel stopping it; a
  comment pinned from File, Comments… and resolved by one click on its
  card, in the owner's and the desktop's files and not the under-13's; the
  shared link's .mpd keeping it and its page not showing it; a reload and a
  closed page with changes on their way, the owner's page reloaded; and
  two more sessions on the car as all that left it, in one request and in
  parts (`parts_above`), each byte for byte without the comment. A
  mismatch writes both files to DIR and prints the first lines that differ.
  On a build without the feature it fails at "File, Build together… opens
  its panel".
- The real app in a window, no server (`Together.check_alone`), at both
  sizes: `tools/probe.sh together_pins_probe` and `PROBE_SIZE=1400x900
  tools/probe.sh together_pins_probe` (add `--shots=DIR`). Expect `together
  pins probe: all checks passed`: the comment's mark in its colour read off
  the window over its part, its card, one click on Resolve, Ctrl+Z, saved
  and opened again on the same part; another's two selected parts outlined
  and their pointer drawn in their colour (pixels, none before; the dot
  gone when they point nowhere, its size kept with the view 2.5 times
  nearer); Follow clicked in the panel, the frame, following a turn, the wheel stopping it,
  Stop.
- A part pointed out (pointat), the real app in a window with no server,
  at both sizes: `tools/probe.sh pointat_probe` and
  `PROBE_SIZE=1400x900 tools/probe.sh pointat_probe` (add `--shots=DIR`).
  Expect `pointat probe: all checks passed`: out of a session Alt-W says
  to start or join one, no right-click row, point_at says so; in one the
  row under Comment on it…, pressed, the part outlined in this person's
  colour off the pixels and sent by uid; Alt-W over another part points
  it instead, by the same outline; Esc takes it back and the selection
  stays, the outline hidden and kept; Ann's outlined in
  her colour with her name off the pixels, said on the bar, there at 4 s
  and gone after 5, 3 s old gone 2 s later, put away by Esc for good, her
  Claude's named; her pointer on the part keeps its dot with its name put
  away until the point goes; point_at in one call as "Your Claude"; 999999
  refused; the session over, the outlines let go of; the panel opened
  before a session and grown by it stays inside
  the window (`TogetherDialog._keep_inside`).
- Two tabs, the bar itself (`tools/web/pointat_flow.mjs`, the preview
  check `pointat`, about 6 minutes, two SwiftShader browsers): `node
  tools/web/pointat_flow.mjs --url=http://127.0.0.1:9011 --out=DIR` (the
  relay serving a web export of this tree; its timed lines fail there, as
  the relay answers a poll whole, never a line at a time) or
  `--url=<preview>` with `BW_BYPASS` (the bar's own). Expect
  `pointat_flow: all ok`: the owner's panel, grown by
  Start, keeps Close in the window and closes; 20 Alt+W over parts, each
  timed to the WebGL fence of the frame that drew it in each tab (the
  page's requestAnimationFrame wrapped, a fence after each frame), by the
  owner's name: drawn in the second within 500 ms at p95, or (this box
  drawing in software under load) 19 of 20 within it or with the rest
  within 500 ms less a frame each side, the rest being what is left after
  the key, the wait for a busy frame to end and the frames that drew it (a
  frame that ran without drawing it counts against the app), or with the
  app's own time within it: the rest less what this box's threads on its
  way waited for a core (`tools/web/core_waits.mjs`, each thread's
  schedstat every 10 ms: the owner's page's main thread to the send, the
  network service's to the second page having it, the second page's from
  the line said; each round prints "N of it waiting for a core, the app's
  own M"; smalls7). Each round
  prints its legs: key, send, up (send to the server having it), fan (to
  the second's poll having it, told or read), say, down, frame, raster
  (the frame drawn to its fence), from the relay's `pointed` stamps on the
  line (api/together.js poll); a "legs, p50/p95" line sums them, and
  `DIR/rounds.json` keeps each round whole. Under load raster holds the
  p95 (600/1380 ms at load 35, 2026-11-15), the relay 116/424.
  `--slow-send=600` holds each point's send 600 ms and must FAIL the
  second-tab line: the bar never passes a real delay;
  the owner's colour off the second tab's pixels; still there at 4.5 s,
  gone by 5.7 s on both; the owner's Esc gone from the second within
  500 ms; the second's Esc there alone; the owner's Claude's `point_at`
  in one MCP call shown as "<owner>'s Claude" within 500 ms of its
  answer. On a build without it, Alt+W shows nothing.
- The relay's half, seconds: `python3 tools/minitest.py
  tests/test_together_poll.py` (the `looked` case of
  `tests/fixtures/together/poll_check.mjs`): a look goes out at once with
  its age, ages out at 5 s, a point without it takes it back, seven
  shapes refused 400, and the signature with none as it always was. And
  (pointfix) the line with it names when the server and the poll had it;
  a point sent beside an older pointer still on its way is the one kept
  (and, smalls7, `mid_read`: told while the poll reads the database, each
  read held 400 ms, its line goes out within 50 ms, not when the read ends;
  base 148-320 ms)
  (`ordered`: the database's guard, `pointer_at.lt.<now>`); a point told
  while a new poll's channel is still joining goes out the moment it has
  joined (`joining`: 77 ms, against 275 before), the stand-in channel
  hearing only once joined, as Realtime does; it is in the poll's one
  first read of who is in it, taken once the channel has joined, so a
  poll reads no more than before pointfix (pollreads: `begins`, read
  counts barred by the gap between two reads, less what the box held the
  fixture for in the 20 ms before the earlier, each log's third field; the
  changes POLL_MS after the last read of them ended, as live reads them,
  and a step that skipped them rests only until then; and
  timed bars less what the busy box held the fixture for, `stalled`; a point's timed from the
  server telling the channel, `relay_ms`, since a send's own sign-in
  check waits on the thread pool a busy box keeps, and `joining`'s
  channel joins 70 ms after that telling, not by the clock). The fixture
  acts on a poll's state (begun, listening, its first line out), never a
  sleep standing for it; it must pass with every sign-in held 0-300 ms:
  `NODE_OPTIONS="--import ./tests/fixtures/together/slow_sign_in.mjs"
  python3 tools/minitest.py tests/test_together_poll.py`.
- The desktop pair probe's B8 part (sections 4c to 4e and 6 of
  `together_probe.gd`, run with the relay holding
  `together_snapshot_parts`): selection outlined in e8590c, pointer p95
  about 350 ms, Follow and its stop, a comment pinned/resolved/two at
  once/opened again, three changes held as a copy goes and sent again, a
  session begun again on the car with a part moved and a step of its own
  (5b, in one request and in parts), a lit Sub renamed Engine on the
  owner's side written with its light and view in Engine on the other, and
  a lit Lamp's last copy deleted on the other side with a Lamp then made
  on the owner's carrying none of it, the two files one (5c, pathcarry),
  and 25,600 parts started in 2 parts and joined byte for byte.
- Where the time of a change goes, stage by stage (`together timing`,
  `tools/web/together_timing.mjs`, a measure, local only): a baseline of
  paints, then each of the seven kinds of change and paints again; a line
  each with the median total and p95 and the stages pickup, send, number,
  reach, apply, shown, and the worst frame, capture and read of the
  model's own state on each side (`Together.timing`). On 2026-10-24 after
  the page's fetch: p50 193 to 701 ms, p95 under 1 s but one round.
- In the preview battery: `together_probe` and `together`
  (tools/release/preview_checks.sh); they need supabase/together.sql applied
  to the project, and the flow's section 8 (a model sent in parts)
  supabase/together_big.sql.

- The link's page, about 6 minutes: `invite flow` (feature map; `--studio=no`
  without a web export, 2 minutes). Expect `all passed`: the link is
  `/together/<secret>`; at 390 and 1280 in both themes the title, the
  inviter by name, the part count and Join the build (inside the phone's
  first screen), the model's shapes drawn, `together.invite_open` said; the
  studio's way in "Sign in to join <name>’s build of “<title>”", signed in by
  the code, in the session with every part; removed (page and API 403),
  under 13 ("A builder"), made up and ended. Pictures `390_dark.png` …
  `1280_light.png`, `3_door.png`, `3_in_the_session.png`, `4_removed.png`,
  `5_under_13.png`, `6_made_up.png`, `6_ended.png`. On a preview it also
  checks the page's no-store, noindex and no-referrer.
- Watching, end to end, about 4 minutes: `live flow` (feature map),
  with `--hold=...,together_watch,together_watchers` until
  `supabase/together_watch.sql` is applied and `--egress` for what the
  relay read from Supabase by op. Expect `live_flow: all N passed`:
  listed within 10 s and on the designer's profile only, 10 pages each
  hearing every part (`via: told`) and drawing it within 1 s at p95, a send
  by the show's name 403, a line carrying a change 403, a forged channel
  message dropped by every page, chat to the other pages and to the
  studio's poll with its `~by`, under-13 chat 422, ask, seat, join and
  build, ended on every page and unlisted; `live_flow.json` holds the
  timings and the bytes per watcher-minute; pictures `watch-*.png`,
  `home-*.png`, `profile-*.png` at 1280 and 390.

## Gotchas

- An account under 13's file in a session is the others' without the
  comment lines, by design: the flow compares it with the owner's less
  those lines (`withoutPins`), and the desktop's with the owner's whole.
- The flow's section 8 (a session begun again on the car) allows the
  owner's and the joiner's files to differ in where a STEP line falls, and
  prints "only where a STEP line falls": the file writer's fault with a
  part in no step of the author's (docs/TOGETHER.md, Not done yet). Byte
  for byte once that is fixed.
- The flow's 5i counts only the held edits that changed the model (a
  paint in the colour a part has, or a move a part above refuses, sends
  nothing). The changes a closed page sends as it goes go in a fetch kept
  alive past it, which Playwright never lists among the page's requests:
  only their arrival at the owner proves them, and the check says what the
  page had ready.
- A view handed to `aim_at` and then changed in place reads as unchanged
  (`Together._followed` keeps the dictionary): a probe gives Follow a copy
  per turn, as each poll's words are new.

- A menu row typed to with a space presses the row the menu is on: the flow
  types "Buildtog", not "Build together".
- `Together.owns`, not `owner`: Node has an `owner` already.
- In a browser the session asks with the page's fetch (`_ask_page`), not
  HTTPRequest: polled once a frame, a state a frame, it held every change
  two or three software-drawn frames (150 ms each) after it had arrived.
- `Together._heal` puts back, every two seconds, what this side shows that
  the numbered changes say otherwise; "together: put back N parts" on the
  console names them.
- The desktop probe signs in by the password grant itself (as
  tools/web/session.mjs does) and needs `BW_BYPASS` in its environment to
  reach a protected preview (`Together.extra_headers`).
- A part placed at y = 0 in a check cannot be moved down or sideways where
  its boxes reach below the ground: checks place their parts 48 LDU up.
- Nothing runs outside a session; the frames gate is unaffected but for the
  web's twice-a-second state line.
- Two copies in one process share a tab: the pair probe sets
  `keeps_place = false`, or each would rejoin the other's session.
- The owner's Claude must be connected before the owner's tab opens (the
  flow mints it first): a tab opened earlier listens only once reloaded.
- `ModelStore._in_file_order` breaks a tie of one part in one place by its
  turn: two copies built in another order wrote turned twins the other way
  round.
