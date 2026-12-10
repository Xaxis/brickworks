# Build together

Two people build one model at once, live, each in their own browser or the
desktop app. Started 2026-10-24 (unit together233).

## What a person does

1. The owner of a model opens **File, Build together…** and presses
   **Start a session**. The panel shows a link and **Copy link**.
2. They send the link. In a browser it opens **the link's own page**
   (`/together/<secret>`, invitepage 2026-12-09, below): the model in 3D as
   the session began, its title and part count, who invites (the owner's shown
   name, or "a builder"), and **Join the build**, which opens the studio on
   the session (`/app?together=<secret>`). Signed out, the studio's way in
   says what it is for, "Sign in to join Ann's build of “Kingfisher Lock”",
   and the join goes ahead the moment they are in. In the desktop app they
   paste the link into the same panel and press **Join**. If the model on
   their baseplate has changes not saved, they are asked first, as opening
   any model asks.
3. Each sees the other's parts go down, move, change colour and come off as
   it happens, and everything else the model is: its name, the floor,
   motions, build steps, the booklet's looks, the colours of hidden parts,
   sections broken out, and parts made in the app (a print, a sticker, a
   made part). Each sees who is in the session (here or away, each with a
   swatch of their colour), and where each other person is working: a dot
   with their name in the view, on the part under their pointer or where
   the part in their hand would go, and the parts they have selected
   outlined in their colour. **Undo** and **Redo** are each person's own.
4. **Follow** beside a name in the panel: this view goes where theirs goes,
   framed in their colour with "Following Ann" and **Stop**, until this
   person turns, slides or zooms the view themselves, presses Stop, or the
   other leaves.
5. **A comment pinned to a part**: a part selected, **Edit, Comments…** (or
   the part's right-click, **Comments…**), words, **Pin**. Its mark,
   a numbered dot in the writer's colour, stands over the part and goes
   with it; pressed, a card says who wrote it and when, with **Resolve**,
   one click (Ctrl+Z brings it back). The panel lists every comment with
   **Show** and **Resolve** (resolved ones under **Show resolved**, with
   **Open again**). Comments are kept in the model's file, so a save, an
   open, the autosave and a shared link's file all keep them; in a session
   everyone 13 and over sees them as they are pinned (below).
6. A short chat in the panel, for people 13 and over (below).
7. A reload, a browser restarted, the desktop app started again, or the
   connection lost for a while: the tab goes back into the session by
   itself and catches up, both ways. Changes still on their way when the
   page goes are not lost: sent as it goes (a closed tab, the desktop app
   quit), and kept until the server has them, so whichever page next takes
   up the tab's place sends them if that could not: the tab reloaded, or
   the app opened again after it was closed.
8. The owner presses **End the session**; the model stays theirs and saves
   as it always does. Anyone else presses **Leave**, or is told the owner
   ended it; what was built stays on their baseplate, theirs to keep or not.
   The owner can **Remove** a person: the link no longer lets them in.
   The owner's page closing or reloading ends nothing: the others go on,
   and the owner goes back in as its owner. (Studio's Build Together ends
   for everyone when its host leaves.)

## How it works

- **The session.** `api/together.js` keeps a session per link
  (`supabase/together.sql`): its owner, the model as it began (the file's
  text, the height it stands at, and every part with the id the session
  calls it by), and who has joined. The link's secret is never stored, only
  its SHA-256, as the relay keeps a tab's token.
- **A change** is a part's whole state, by its session id (`uid`): `[part,
  colour, transform, group, unit, step]`, or null for taken off. A person's
  edit is read off the model as it changes (`Together._capture`: the world's
  own change log, or every part when a builder step may have changed what
  the log does not hold, such as a sub-model), so every way of editing is
  carried without touching each tool: the keys, the mouse, Grab, a tool of
  the connector's.
- **One order.** The server numbers every change (`together_append`, under
  the session row's lock, so numbers commit in order and a reader never
  skips one). Each side puts the numbered changes down in that order, and
  keeps its own changes shown until they come back numbered. So when two
  people move one part at once, both see their own move for a moment, then
  both settle on whichever was numbered later; the other is told
  ("Builder 2 changed a part you had just changed; theirs came after yours,
  so it stands"). Once nothing is on its way, the model is the same on every
  side, part for part, and its file byte for byte.
- **Undo per person.** Each side keeps its own steps (one per builder step,
  so a drag or a group edit is one undo). Undo puts a step's parts back only
  where they are still as that step left them; a part someone else changed
  since is theirs now and is left, and the status line says how many.
  Nobody's undo takes back anybody else's part. Steps from before the
  session are forgotten when it starts, and the session's when it ends, for
  the same reason.
- **What the model is besides its parts** goes the same way, a key each with
  its words as the file has them (`Together._meta_now`): `~title`,
  `~floor`, `~hidden` (the colours of hidden parts), `~motions`, `~looks`
  (the booklet's), `~unit_steps` (the steps of sub-assembly copies) and
  `~broken` (sections broken out, their parts named by uid). Each is read
  a few times a second while in a session, and on every builder step, and
  is numbered, undone and overtaken as a part is. A part made in the app (a
  print, a sticker, a part from Make a part…) goes with the first change
  that puts one down, as `~part:<id>` and its LDraw files, so the other
  side can draw it. Hide and Isolate are not carried: they are each
  person's view, as the camera is, and an app-made model's file does not
  keep them. A floor's own plate made part of the model on one side is the
  same plate on the other, not a second one on it.
- **The other side's words are data** (`src/net/together_words.gd`). The
  hidden colours, the looks, the steps, the sections broken out and a made
  part's files go as Godot writes a value, as every build has sent them, so
  old and new copies read each other both ways. Godot's own reader of those
  words makes objects and loads files by name, so none of them is read
  with it: a reader of the plain values they are made of (dictionaries,
  arrays, strings, numbers, vectors, transforms, colours, packed arrays)
  refuses any other name, and each kind is then made precise, field by
  field and in range, what is not of its kind left out with a word in the
  log. A made part is built from its files in memory alone, only the part
  its key names, from files named as a part's are (its id, `.dat`, no
  path); a made part's file never names where anything is read or kept
  (`CustomParts.own_name`). Each part's state, who is in the session and
  where each is working are typed the same way.
- **What slips is put back.** Every two seconds each side compares what it
  shows with what the numbered changes say (`Together._heal`) and puts back
  any part or state that no change of its own on the way explains: a part
  made in the app whose geometry was built after its first part arrived,
  or anything else that slipped. Each one is said on the console and
  counted (`timing.healed`); the desktop's half of the flow reports them.
  The desktop's lag once seen after the hidden parts were coloured (its
  copy matched again at the next check, not within the check's 90 s) did
  not come back in the timed runs, so its cause is not named yet; if it is
  a part or a state that slipped, this puts it back within two seconds and
  names it.
- **Sent twice is put down once.** A send whose answer was lost is sent
  again; every side skips a copy's change it has had already (by its count,
  `cid`), the same everywhere.
- **Joining** opens the session's text as any model opens (so sub-models,
  motions, the floor and the booklet's looks come with it), then matches its
  parts to the session's ids and sets each exactly as the owner's, the
  height too; then every change since is put down in order.
- **Going back in.** A tab keeps the session it is in with its own working
  state (`TabSession.path("together.txt")`). Reloaded, restarted, or opened
  again, it joins again by itself without asking: its model is the
  session's, opened again from the session and every change since. A lost
  connection needs nothing: the waiting request is asked again every second
  until it answers, and what was changed meanwhile is sent then. Ended or
  taken out meanwhile, it is told so and forgets the session.
- **Pointers.** A few times a second, while it moves, each side sends where
  it is working (`op=point`: the ghost of the part in hand, or the part
  under the mouse), kept on its row of `together_people`; a waiting request
  answers as soon as someone's moves, and each side draws the others' as a
  dot and their name in a colour each, over the parts: the same size on
  the screen however near the view is, as a cursor is, so it never hides
  the part it points at. A pointer that leaves the model is said gone once
  it has stayed off it 250 ms (`OFF_MS`): crossing a gap between two parts
  it went out and came back on the others' screens, a frame of their
  drawing each, the second waiting for the first.
- **Selections and views.** The same `op=point` carries the uids of the
  parts this side has selected (at most 500) and its view (`CadCamera.aim`,
  rounded), sent when any of the three changes. The server keeps them on
  the person's row and tells them at once to every request waiting in the
  session, on the session's own channel of the database's Realtime (a
  broadcast; `channelOf` in api/together.js), which answers with them:
  a pointer moved reaches the others in about one network trip. Read back
  from the rows instead, it waited for the next read, every 100 to 250 ms
  and each a trip of its own, half of its time between two pages
  (presence, 2026-10-30: from a send to the other's request, with no
  browser, 285 ms p50 and 499 ms p95 so; 176 and 289 on the channel, the
  send's own round trip 175). The channel's name is the session's id
  signed with the server's secret key, so nobody else can listen or say
  anything there, and a request takes what is said there only for
  somebody in the session and not taken out. The rows are still re-read
  every 250 ms while a request waits, and every 100 ms while somebody
  else's pointer moved in the last 2 s by a request not yet listening, so
  a word lost on the channel is found there. A browser's request is
  answered a line at a time (`stream: true`): a line the moment who is in
  it changes, and the request waits on, ending only with a change, the
  session's end or its 20 s; the desktop's is answered whole. Each side outlines each other
  person's selection with its own silhouette outline (`SelectionOutline`)
  in that person's colour, drawn again when the parts move. A person's
  colour is their place in the session's list of people, the same on every
  side (`Together.colour_of`).
- **Follow** (`Together.follow`) turns this view to the person's view as
  each poll brings it (`CadCamera.aim_at`), and keeps the view it set: the
  first frame the view is not what Follow set, this person moved it, and
  following stops. It stops too when they leave. The frame and the name
  are drawn over the model's column (`banner_parent`).
- **Comments pinned to parts** (`src/assembly/pinned_comments.gd`) are a
  line each in the head of the model's main file, after its motions and
  its floor, which other programs read past:
  `0 !BRICKWORKS PIN {"id","part","colour","at","text","by","tint","when"}`
  with `"resolved":true` once resolved. "at" is where its part stands in
  the file (LDraw's coordinates), as a motion names its joint: the part is
  found again by number, colour and place when the file opens, and the pin
  goes with it as it moves. A pin whose part was taken off stays where the
  part was. In a session each comment is a key of its own, `~pin:<id>`,
  naming its part by uid, so two people pinning at once both keep theirs,
  and moving a pinned part sends nothing of its pin. Pinning and resolving
  are each one undo of the builder's (`"pins"` steps), so Ctrl+Z takes them
  back per person like any edit. The marks are drawn by `PinsView` over
  the model's column; not on a model shared by link opened to look at.
- **Comments and chat's rule.** A comment is words to the others, so in a
  session it follows chat's rule (below): an account that may not chat may
  not pin or resolve one (the server refuses with 422, and the panel says
  why), the words are filtered as a chat line's, and **an account under
  13 is sent no comments**: the server takes their keys out of its ops and
  out of the model it joins on (a model sent in parts carries none in its
  parts: its comments go in the session's row, checked, and are left out
  of the answer to an account under 13). Its file is the others' without the
  comment lines. The owner's own comments in the model a session starts on
  are held to the same rule: any that may not be said stay in the owner's
  model and out of the session's, and the owner is told.
- **Changes on their way when a page goes.** A change is sent the moment
  it is made, in a fetch kept alive past the page (16 KB at most), and
  what was changed while one was on its way goes as its answer comes, not
  at the next frame. Every change waiting to be numbered is also kept, as
  it is queued, with the tab's session (`TabSession`): on the web in the
  site's `localStorage` under the session's id
  (`brickworks.together_pending.<id>`; the tab's `sessionStorage` when the
  site's is full), on the desktop a file of the session's
  (`TabSession.path("together_pending.json")`). As it goes, the page sends
  them itself (`pagehide`, a fetch kept alive, 48 KB at most) and the
  desktop app sends them in its quit (`Together._exit_tree`, 3 s at most).
  The page that takes up the session next, this tab reloaded or the next
  tab opened after it was closed (a tab takes the newest session no open
  tab holds), goes back into the build by itself, takes up the old client
  and counts, waits until it has caught up with what the server had, puts
  down any of its own that arrived meanwhile (sent as the page went) as
  numbered, and sends the rest again ("Sent again: 3 parts you changed just
  before the page went"). Sent twice is put down once, by its count.

  Why all three (`tools/web/together_close.mjs`, unit closesend,
  2026-10-30): a page closed while its thread is in a long frame (the rich
  car drawn in software, 600 ms and more) is torn down without its
  `pagehide` ever running, so a change it held never left. With its sends
  held, so that only the page's going could carry the change, and each
  frame held 600 ms, 29 of 30 closes lost it, and 6 of 30 at this box's
  ordinary frames under load; together_flow lost two that way in one run
  of seven. The tab's copy was in `sessionStorage`, which dies with the
  tab, and the file naming its session reaches the browser's storage up to
  half a minute late, so a closed tab's changes had no second chance. Now:
  30 of 30, one as it went and 29 on the next visit. A change sent as it
  is made was not lost even at 600 ms frames (30 of 30 before and after):
  the send leaves in the frame the change is made.

- **A model too big for one request.** Vercel takes at most 4.5 MB a
  request and as much an answer. A snapshot over 3.5 MB of JSON starts the
  session with none (`op=start {stored: n}`), then the owner sends it in
  parts of 2 MB (`op=upload`), and whoever joins reads them back
  (`op=snapshot`), waiting for a part not yet there. Its comments are not
  in the parts: `op=start` carries them, the server checks them and keeps
  them in the session's row, and whoever joins takes them from there and
  none from the parts. The parts are kept in
  `together_snapshot_parts` (`supabase/together_big.sql`); until that is
  applied a big model is refused as before. Sends are cut at 1.5 MB and
  1,000 parts an op, and a poll's answer at 3 MB, so a big model's first
  change (a select all moved) goes too. Joining matches 25,600 parts to
  their uids by place in 12 s on this box (it was 68 s, a search per part).
- **Chat** is a line of words in the same numbered log (`~chat`), shown in
  the panel and on the status line. Who may: comments' rule
  (`supabase/comments.sql`, `comments_guard`): an account that answered
  the age question 13 or over and was not taken out of the gallery; the
  words a stranger may not be shown are refused (`api/_names.js`), at most
  280 characters. Stricter than comments for under-13s, by choice: a
  comment is public, moderated and can be reported, where a chat is
  private and live with someone met by a link, so an account under 13 can
  neither say anything nor read the others' lines (its copy of each chat op
  comes with the words taken out), and the panel tells it why. Building
  together itself stays theirs, as a link is (`trust.sql`: an account under
  13 shares by link like anyone). Comments pinned to parts follow the same
  rule in a session (above).
- **Claude in a session tab.** A connected Claude's edits change the model
  in that tab like any other, so they reach everyone (proven with a real MCP
  `edit_model` through the deployment's relay). Its `undo` presses the same
  Undo, so it takes back only that side's parts.
- **Nothing runs outside a session**: `Together._process` returns at once
  (on the web it says its state to the page twice a second for checks).

## The transport, and why

Measured before choosing, 2026-10-24:

| Way | What it needs | Result |
|---|---|---|
| The relay's way: each change a row in Postgres, numbered there; each side waits on a request (`op=poll`) that looks for rows after its last every 100 ms and answers as soon as there is one | Nothing new: a Vercel function, the database as the server (`api/_db.js`), and the HTTP the app already uses for the connector, on the web and the desktop alike | Chosen. Measured on a preview (below) |
| Supabase Realtime (Broadcast or Postgres changes) | Each page and the app opening a websocket to Supabase with the publishable key and the person's session, and row security policies for `authenticated` on `realtime.messages` | Ruled out without building it: since `supabase/no_client_access.sql` (2026-10-24) pages reach Supabase only to sign in, and the page's content security policy names nothing else there. It would reopen exactly what that file closed |
| A websocket server | Something that holds a connection open | Vercel functions do not hold websockets; it would be a new host to run |

The cost of the chosen way is the wait: a poll looks every 100 ms, so a
change reaches the other side in about two round trips to Vercel and the
database plus up to 100 ms. Measured on a preview with the project's tables
(2026-10-24):

| What | p50 | p95 |
|---|---|---|
| A send to the other side's waiting poll answering (`together_probe.mjs`, 30 changes, from this box) | 224 ms | 302 ms |
| ...the same, the second part (chat, pointers, the model's own state carried) | 263 ms | 336 ms |
| ...the first version: a send that checked the session first, and polls 150 ms apart | 344 ms | 573 ms |
| An edit asked of one browser to the other browser's frame having it (`together_flow.mjs`, 38 changes, both ways, two SwiftShader pages drawing at once) | 519 ms | 688 ms |
| ...the second part's flow, on a preview while another browser check ran beside it (40 changes) | 695 ms | 1,356 ms |
| ...the same against this box's server, nothing else running (40 changes) | 307 ms | 744 ms |

A browser drawing in software takes a few hundred milliseconds a frame, so
the browser rows are mostly frames on both sides; on a real graphics card
they should come close to the first rows, which is not measured yet.

The pointer, from one person's mouse moving onto a part to the frame the
other's page drew their dot in (this box's server, 2026-10-30): two desktop
copies 248 ms p50, 352 ms p95 (`together_probe.gd`, 20 moves); two
browsers on the car after the 50 edits 314 ms and 627 ms (`together_flow.mjs`,
40 of 40 moves); on the rich car 1,133 ms and 2,000 ms, every one of the 40
within 500 ms and four of the drawing page's frames, which were 617 ms at
the median there.

**Where the time went, and the fix (2026-10-24, `tools/web/together_timing.mjs`).**
Each of the seven kinds of change made in turn on the car, ten paints after
each, every paint timed stage by stage from the app's own clocks. Before:
the send's round trip alone ("number") was 150 to 520 ms against a server
that answers in a few, and the whole change 0.5 to 1.4 s p50 with p95s to
5.6 s, rising and falling with the frames rather than with any one kind
of change: no part of the session re-read, rewrote or re-measured the
model per change (a capture took at most 13 ms, a read of the model's own
state under 5 ms; ops carried only the part changed). The cause was the
browser's HTTPRequest, which the engine polls once a frame and which takes
a frame for each of its states: every request, and above all every
answer of the waiting poll, sat two or three frames after its bytes had
arrived, and a software-drawn frame on this box is about 150 ms. In a
browser the session now asks with the page's own fetch, answered the
moment the answer is in (`Together._ask_page`). After: the send's round
trip 42 to 199 ms, and the whole change p50 193 to 701 ms, p95 under a
second for every kind but one outlier round (the printed part, 1.4 s).

The flow measures again later, once the model has a motion, a printed
part, steps of its own and its hidden parts coloured, and says how many
frames a second each page drew meanwhile. Before it said so, with the car
on a 48 × 48 baseplate, that second measure was 2.8 s p50 on this box;
then 1.3 s once the motions were read as kept rather than by measuring
each joint on the model four times a second (`ModelStore._motion_lines`,
which held the frames of a model with a motion: the session's own doing);
and 4.0 s on the preview with another browser check beside it.

## Who may

- Signed in, everyone: every request carries the person's session
  (`api/_auth.js verify`).
- The link is the invitation. A made-up link is "no such session"; an
  account that never joined is refused (403) for reading and writing; one
  the owner removed is refused from then on, the same link too.
- The owner alone ends a session or removes someone.
- **The link's own page** (invitepage, 2026-12-09): `web/together.html` and
  `web/together-invite.js` at `/together/<secret>` (`tools/deploy.sh`,
  beside `/live/`), told by `api/together.js` `op=invite` (POST `{s}`, no
  sign-in needed) the title and the model the session began with, never
  what was built since (one the owner removed can open the link signed
  out): its part count and its parts as the watch page draws them (part,
  colour and place only: no uid, comment, chat line or made part's files),
  and the owner's name a visitor may be shown, "" for
  one under 13 or taken out of the gallery, which the page says as "a
  builder". Nothing about who else is in it. A link nobody made is 404 and
  an ended session 410, each said on the page in place of Join; with the
  page's sign-in, one the owner removed is 403 ("This link no longer lets
  you in"), the owner is told it is theirs and one already in it gets Back
  to the build. The secret is in the page's address, so the route answers
  `Cache-Control: no-store`, `X-Robots-Tag: noindex, nofollow` and
  `Referrer-Policy: no-referrer` (and the page says noindex and no-referrer
  itself), the analytics script leaves `/together/**` out, and the visit
  counter names it `/other`. The page counts `together.invite_open` and
  `together.invite_join`, the studio `run together_joined` when somebody
  is in a session they do not own (`api/_loop.js`). The studio's way in
  for a signed-out visitor is `Main._together_door`: the sign-in screen's
  purpose, `TogetherLink.door_words`, with `door_reason` under it. The
  studio's own `/app?together=` links keep working; a watcher given a seat
  is still sent straight there.
- **Under 13** (`supabase/trust.sql`): an account under 13 builds together
  like anyone, as it shares a model by link like anyone. Its name is never
  shown: everyone appears by their profile's name only when a visitor may
  be shown it (`shown_publicly`), and otherwise as "Builder 2", never by an
  email. It has no chat, and is sent no comments pinned to parts (above).
- **Guests** (togetherguest, 2026-12-10; `supabase/togetherguest.sql`):
  somebody signed out who opens the link is asked a name in the session's
  tab and joins with it alone (`op=guest_join {s, name, device}`, no
  sign-in). The name passes a profile's rules (`api/_names.js`) and is
  never a web address, an email or the session's own words for somebody
  ("The owner", "Builder 2"); over 40 characters it is refused, never cut.
  The server gives a pass (only its SHA-256 is kept, in `together_guests`)
  and a client of the guest's own, "g" and 15 hex digits, which no account's
  client is: a change is known for a guest's by its client (`authorOf`),
  and it is numbered under the owner, whose model it is, as a build party's
  are (`together_guest_append`). With `Authorization: Guest <pass>` a guest
  may join, send, poll, point, leave and read a big model's parts, and
  nothing else (`GUEST_OPS`): never start, end, remove, turn the link,
  open to watchers or give a seat. No chat and no pinned comment, sent or
  received: refused by the API and again by the SQL function, and taken
  out of every op and of the model they join on, as for an account under
  13. Their name is shown only to the others in the session: never on the
  link's page, never to its watchers (`peopleRows` stays accounts alone;
  `everyoneRows` is the session's own). Nothing else of them is kept but a
  keyed hash of their device's own random name and of their address
  (`keyed`, 16 hex digits, never the address), and it all goes with the
  session. The owner takes a guest out as anybody; from then on a guest
  from that device or address is refused by the same link
  (`together_guest_join` 'barred'). Joins without an account are counted:
  10 by one link and 20 from one address in 10 minutes, and 8 guests in a
  session at once (`GUEST_PER_LINK`, `GUEST_PER_ADDRESS`, `GUESTS_MOST`).
  The owner turns the link off and on (`op=link {s, off}`,
  `together_sessions.link_off`): off, nobody new joins, with an account or
  without, the page says so, and whoever is in builds on. Each side learns
  whose client is whose from the changes, so a part is named as the
  person's who put it down (`Together.made_by`), and the owner's tab counts
  each person's parts; a person taken out leaves their parts, named as
  theirs, until the owner's **Take their parts away** takes them off in one
  step their Undo puts back.

## Against the best named tool

Studio's Build Together co-edits over a LAN or a relay [st-bt], and the
session ends for everyone when its host leaves; LEGO's own takes turns.
Figma is the bar for working on one thing at once: each person's
cursor and selection in their colour, following someone's view by their
avatar (observation mode), and comments pinned to the canvas, resolved by
a click. Here:

- in a browser or the desktop app, joined by a link, nothing to install;
- the same model byte for byte on every side once nothing is on its way,
  and two moves of one part settle the same way everywhere, said to the
  person whose move was overtaken;
- Undo is each person's own and never takes back another's part;
- every way of editing is carried, read off the model as it changes rather
  than from each tool, and everything the model is besides its parts;
- each person's pointer and selection in the others' view, in their
  colour, and Follow on their name, as Figma has them;
- comments pinned to parts, resolved in one click, kept in the model's
  own file and going with their part as it moves;
- a chat and comments with the trust rules a children's audience needs;
- a reload or a dropped connection goes back in and catches up by itself,
  with nothing changed just before it lost; the owner leaving ends nothing;
- a model over 4 MB starts a session (in parts);
- a person's own Claude, connected to their tab, builds for everyone.

[st-bt]: https://studiohelp.bricklink.com/hc/en-us/articles/6477757327767

## Watching: building now (buildlive, 2026-11-23)

The designer opens a session to watchers from the studio: **Open to
watchers**, at the far end of End the session's row in File › Build
together… (`Together.open_to_watchers`,
`op=watch_open {s, model}`). The session gets a second name, `watch`, 12
letters and digits, which is public and is not the secret. Its page is
`/live/<watch>` (`web/live.html`, `web/live.js`). While it is open, and while
the designer's studio is heard from (90 s), it is listed first in the home
page's feed and on their profile (`web/live-now.js`, `op=live`). The page
shows the model in the light 3D viewer (`web/live3d.js`, from
`tools/viewer/live.js`), each part landing as it is put down, beside the
chat. Signed in, a person 13 or over chats there and anyone signed in may
**Ask to build**. The designer sees the ask in the panel with **Give a
seat**, and the watcher's page then offers **Build with them now**, which
opens the session in their studio. Ending the session closes the show; the
app then keeps where it got to as a version in the model's log through
Share progress, when the model is shared (`Main._keep_watched`).

**Why not let watchers poll.** A poll is a function call and database reads
per watcher many times a second. Ten watchers on one build would cost what
ten builders cost, and on 2026-11-12 the organisation went over its Supabase
egress quota. So the relay sends each change once, at the moment it is
numbered: one broadcast on Supabase Realtime (the REST endpoint
`/realtime/v1/api/broadcast`, from the function, with the secret key), on a
public channel named by an HMAC of the watch name. Each page holds a
websocket to Realtime with the publishable key and listens to that one
channel. This is the one thing a page reaches at Supabase beyond signing in.
It is a broadcast channel: no table, no row security, no session. The
security policy names the Realtime origin and nothing else new.

**Why it is signed.** Anybody who has the publishable key may send on a
public channel. So the relay signs every message with Ed25519, a key derived
by HKDF from the secret key, and hands out the public half in
`op=watching`. A page verifies each message with WebCrypto and drops
anything unsigned, forged, or about another show
(`window.brickworksLive.dropped`). A browser without Ed25519 in WebCrypto
reads by number instead (`op=watch_ops`, every 1.5 s).

**What a watcher may do.** A watcher can never change the model. The watch
name opens no editing op: `send {w}` is refused 403, and `poll`, `join` and
`seat` take only the secret. A watcher's line and ask go through
`together_watch_append` (`supabase/together_watch.sql`), which refuses any
key but `~chat`, `~ask`, `~seat`, `~by` and `~key`, and anything once the
show is closed or the session has ended. They come into the session's log
from the client `watching`, and the studio hears them as it hears any line,
by the name in `~by`. A seat's secret is sealed (AES-256-GCM, a key by HKDF)
into the `~seat` op. Only the asker reads it back, through
`op=watch_seat`, which checks it opens this session.

**What a page does.** It opens with `op=watching` (the model as it stands,
the chat, the channel and the key; the CDN keeps it 2 s), then listens.
A gap in the numbers is read back by `op=watch_ops {w, after, viewer}`. The
same call every 20 s is the page's heartbeat, which counts it as a watcher
(`together_watchers`, one row per page, a random id kept in the tab) and
keeps the peak. The parts' geometry comes from the parts bucket, as every
model page's does. A page whose channel is down or reconnecting reads back
every 1.5 s until it is heard again. A message from before what a page has
(anybody may send an old signed one again on the public channel) ends
nothing.

**Measured** (`tools/web/live_flow.mjs`, flow5, 2026-11-23, a local relay of
this tree against the project's tables, load 133). Ten pages watched while
the designer put down 20 parts, and ten watchers' sockets on the same channel
checked each message's signature as a page does:

- A part reaches all ten watchers in p50 356 ms, p95 478 ms (200 of 200),
  from the moment its send is asked. The send's answer takes the same time,
  so a watcher hears a part as soon as the designer's own call returns.
  The ten pages took every part from the channel (0 of 200 read back). Here
  they took it in p95 14 s, but that is the box: ten pages drawing in
  software at load 133. In flow4, CDP's frame times matched the pages' own
  to the millisecond, so a browser's own timing on this box measures the box.
- A build is listed 1.4 s after it is opened (the bar is 10 s).
- Every way a watcher could edit was refused at the relay: `send {w}` 403,
  the watch name as a secret 404, a line carrying a change 403, and join by
  the watch name 404. A message sent with the publishable key was dropped
  by all ten pages.
- Egress per watcher-minute while the designer built (about one part every
  1.5 s): 12.0 KB of Realtime frames. Over a page's whole open time it was
  3.9 KB. Everything the relay read from the database for the run, divided by
  every watcher-minute, came to 9.9 KB. That figure also holds the
  designer's poll, the listings and the pictures, so it is an upper bound.
  Opening a page costs 11.5 KB from the database (`op=watching`, more on a
  bigger model), plus the parts' geometry from the bucket (17 KB here; it is
  CDN-cached, and each shape is fetched once).

  At 22 KB per watcher-minute, the 275 GB quota is about 200,000
  watcher-hours a month. Before the counting moved into the database
  (751876cce), every heartbeat read every watcher's row. That cost grew as
  the square of the audience: 958 KB of `watch_ops` reads in flow1 for ten
  pages.

## Proof

- `tools/web/together_probe.mjs`: the server's half from three accounts
  (and the link's page: what `op=invite` tells anybody, the owner, one
  removed, one under 13's invitation, a made-up link and an ended one).
- `tools/web/invite_flow.mjs`: the link's page signed out at 390 and 1280,
  dark and light (title, inviter, part count, Join, the model in 3D, the
  act counted; on a deployment its no-store, noindex and no-referrer); Join
  the build into the studio's way in, which names the inviter and the
  build; signed in by the code, in the session with every part; then
  removed, under 13, made up and ended.
- `src/dev/together_probe.gd`: two desktop copies in one process (60 edits,
  the same part moved by both, each undo its own, the end); the others'
  selection outlined in their colour, the pointer timed over 20 moves,
  Follow and its stop; a comment pinned, byte for byte on both, resolved
  from the other side, two pinned at once, the file opened again; a copy
  going with three changes on their way and coming back; a session begun
  again on the car (someone else's file, a part moved, one in a step of its
  own) in one request and in parts, byte for byte; 25,600 parts (a
  snapshot over 4 MB) started in parts and joined byte for byte. With
  `--join` the desktop's half of the flow.
- `src/dev/together_pins_probe.gd`: the real app at 1280x720 and 1400x900,
  read off its pixels: a comment pinned from Edit, Comments…, its mark in
  its colour over its part, its card, one click on Resolve, Ctrl+Z, saved
  and opened again on the same part; another person's selection outlined
  and pointer drawn in their colour, the dot gone when they point nowhere
  and its size kept with the view 2.5 times nearer; Follow from the panel, the frame,
  following a turn, stopped by the wheel and by Stop.
- `tools/web/together_flow.mjs`: two browsers and the desktop in one
  session: 50 random edits interleaved, byte-identical after; then each
  kind of the model's own state from either side (the name typed, the
  floor, a printed part made in the app, a build step, a booklet look, a
  motion, the hidden parts coloured), byte-identical in both browsers and
  the desktop after each; Ctrl+Z per person; the time a change takes each
  way; a reload and a lost connection going back in; the owner's pointer
  drawn in the other's view; the chat, and an under-13 refused it; a real
  MCP `edit_model` from the owner's connected Claude reaching the other
  browser; the pointer timed, Follow, the selection outlined in the owner's
  colour (read off the page); a comment pinned and resolved, none of it
  sent to the person under 13, kept in a shared link's file; a reload and
  a closed page with changes on their way, the owner's page reloaded; a
  stranger refused; the owner ending it; a session begun again on the car
  as all that left it, in one request and then in parts. The pointer is
  timed over 40 moves from the mouse moving to the frame the second page
  drew its dot in, twice, on the car after the 50 edits and on the rich
  car, as the change measure is: p95 under 1 s, or 95 of 100 moves under
  1 s or on the pages' own time: the move less its trip (the network and
  the server), within the owner's longest frame before it sent and three
  of the second page's while it drew the dot (this box's software
  drawing: the one frame that draws the dot took 17-47 ms on the plain
  car in eight runs, 300-750 ms in one at load 23-31, which failed a bar
  of 1 s alone, 2026-11-01). Both say the stages, each move that missed,
  and what the check reading the page saw. Red on m165 (no Build together in the File menu).

## Not done yet

- **In a browser drawing in software, a change is as quick as the frames
  let it be.** The flow's extras timed one at a time on the rich car
  (`together_timing.mjs --extras=undo,parts`, 10 paints each, p50 / p95,
  with the stages):

  | After | total | p95 | number (send's round trip) | shown (put down to on the page) |
  |---|---|---|---|---|
  | the seven kinds of change | 182 ms | 661 ms | 50 ms | 44 ms |
  | Ctrl+Z, the pointer left on a part | 842 ms | 1,365 ms | 598 ms | 653 ms |
  | twice the parts (143) | 806 ms | 1,785 ms | 641 ms | 536 ms |

  and earlier rows of the same run, with nothing added, ran from 182 to
  1,204 ms. What moves is "number" and "shown": a fetch answered while the
  page draws a frame is heard when the frame ends, and a change put down
  shows at the next frame, so both are counted in frames of about 150 ms
  each on this loaded box, more while it is busier. Neither the session's
  capture (at most 4 ms) nor its read of the model's state (at most 5 ms)
  grew. Two costs of the session's own were taken out on the way: every
  poll read the person's age (now only a poll with a chat line to give),
  and began with four trips to the database (now two). The desktop copy,
  the connected assistant and an account under 13, the other extras, were
  not timed alone: the script stopped at the desktop's (since fixed).
  On the e2c43adb preview the flow's rich measure was p50 1,907 ms, p95
  3,464 ms, the owner's page drawing 27 frames a second while idle and the
  other's 60. Timed alone (2026-10-24), the connected assistant is not it:
  the owner's page with the assistant open, Claude connected, its
  connector listening and a session live drew 60 frames a second, with the
  pointer on the model too. (The timing tool's "+ assistant" row, 1.5
  frames a second, is a page in its first seconds after the reload that
  turns the assistant on: the same page drew 7.6 a second just after
  loading with nothing else on.) The one thing the owner's page had and
  the other's did not, besides, was the pointer left on the model after
  Ctrl+Z, and the session looked for the part under the mouse four times a
  second whether or not anything had moved. It looks only when the mouse,
  the view or the model moved now (`Main`'s `pointer_at`); the timing
  tool's "+ undo" row went from p50 842 ms, p95 1,365 ms to p50 551 ms,
  p95 910 ms in the next run. On the 91db1843 preview the owner's page
  drew 59.5 frames a second while idle, the other's 60.2: the 27 was that.
  But the rich measure stayed p50 1,873 ms, p95 4,249 ms (owner to guest
  p50 2,194), against p50 383, p95 516 ms before the seven kinds in the
  same run. So in the flow's rich state the time is in the frames that
  follow a change, not in idle ones, and the timing tool's two pages do not
  reach that state (its rich rows: p50 452 to 890 ms).

  **Inside the flow itself**, at both measures, the stages and the longest
  each page's thread went between two frames after the change ("held"),
  beside the same hold after nothing but the view turning (Shift+Q: the
  model drawn again, no change made, nothing sent). With the model
  autosaved over frames while a session is live (`ModelStore.paced_always`;
  an autosave written in one frame held both pages after a change) and the
  pointer looked for only when something moved, this box, 2026-10-24:

  | Measure | p50 | p95 | number | shown | held, receiver | held by a turn of the view alone |
  |---|---|---|---|---|---|---|
  | after the 50 edits | 384 ms | 851 ms | 53 ms | 166 ms | 150 ms | 17 to 133 ms |
  | after the seven kinds (the rich car) | 644 ms | 794 ms | 322 ms | 497 ms | 483 ms | 17 to 617 ms |

  The hold after a change is the hold after a turn of the view: what is
  left is the rich car drawn again in software, about half a second a frame
  on this box, which no change of the session's makes or can take away. The
  run before (the same code, the box busier) was p50 1,789 ms, p95 2,169
  ms; the first rich measures of the day, before any of these fixes, 2.1 to
  2.8 s. On the 745989a6 preview, two browser checks drawing in software at
  once, the rich measure was p50 2,148 ms, p95 3,432 ms, and the pages were
  held 967 and 1,300 ms after a change against 850 to 2,233 ms after a turn
  of the view alone: the drawing again, on the page receiving the change
  above all (its post-change "shown" stage, 1,309 ms, against "reach", 612
  ms, for the network and the server together). So the flow's bars:

  - **the plain measure** (after the 50 edits): p95 under 1 s, strictly;
  - **the rich measure** (after the seven kinds): p95 under 1 s, or 95 of
    every 100 changes on the app's own time, as the probes' bars are
    (`src/dev/probe_time.gd`). Each change is split on the app's own
    clocks: its trip, from the request leaving the sender to the receiver
    reading the answer (the network, the server, and the wait for the
    receiver's frame that reads it, as a page reads a fetch's answer once
    a frame: the plain measure's to judge), and the pages' own share, from
    the ask to the request leaving and from the answer read to the end of
    the frame that draws it. A change is within when it arrived in under
    1 s in all, or its share is within one of the sender's frames (the
    edit picked up and sent) and three of the receiver's (the one that
    reads the answer, the one it is drawn in, one more), each that page's
    longest in that change. A real graphics card draws the rich car in a
    few milliseconds, and the bar comes down with it. Each change that
    missed is said, with its share, its frames and its trip.

    It was a network budget of 500 ms plus each page's median hold after
    a turn of the view, taken after the changes. On one base (fa12fd7d's
    code, 2026-10-31) that passed 6 to 20 of 20: the trip alone was 290
    to 590 ms at the median and to 930 at p95, and the frames of the turns
    were not the frames the changes met (33 ms measured, 383 held). The
    pointer's rich bar had the same 500 ms and now subtracts each move's
    trip too: on the 24 runs kept, every one with the pointer sent at once
    (the hover fix) is 40 of 40, and those without it 26 to 28.
- **The desktop lagged once more**, after the second browser was reloaded
  (e2c43adb preview): both browsers matched, the desktop's file did not at
  that check and did at the next, and it had put nothing back (its count
  stayed 0), so what differed was not a part or a state the session
  tracks. The desktop's half now writes its file as of the change it last
  put down beside its line (`desktop.json.ldr`), and the flow reads it
  again for up to 5 s before calling it apart, then prints the lines that
  differ: a stale read passes, and a real difference is named. On the
  91db1843 preview every check of the desktop passed, the reload's too.
- **A file written from the owner's can put one STEP line elsewhere**
  (found by the flow's section 8, 2026-10-30; not Build together's, and the
  same on a plain start): parts in no step of the author's (ones Claude or
  a check put down in a model with its author's steps) are in a step of
  their own at the end of the owner's file, and in the step before it in
  the joiner's, which is written back from the owner's file it opened
  (`ModelStore._source_asked`, `src/parts/source_file.gd`). The session's
  parts and steps are the same on both sides; only the file differs. The
  flow allows that one difference and says so.
- **A model over 4 MB needs `supabase/together_big.sql` applied**; until
  then it is refused as before. A browser opening one is as slow as the
  page is (25,600 parts join in 12 s on the desktop).
- **Comments have no replies, mentions or report button**, and a shared
  link's page and its viewer do not show them (they are in the file it
  serves, and in a copy opened in the app). An account under 13 opening a
  copy of a shared model in the app sees the comments the file has, as it
  sees the file's other words.
- **Follow follows the view**, not the step or the panel open; Figma's
  spotlight (everyone made to follow one person) is not here.
- **A conflict is told by time**: a change of another's numbered within
  1.5 s of one's own on the same part is said to have overtaken it.
- **Chat has no report button** and no history past the session; a session
  ends a day after it ends (`together_sweep`).
