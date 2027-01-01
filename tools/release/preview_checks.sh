#!/usr/bin/env bash
# preview_checks.sh [--live] ORIGIN WORKTREE TAG [NAME...] : chosen browser checks
# against a preview, PC_AT_ONCE at a time (3); all of them when no names
# are given. Results: $S/TAG.out, one line a check; logs $S/TAG_NAME.log.
# --live when ORIGIN is brickworks.diy: each check is given --live.
# Run from a copy: bash reads a script as it goes, so an edit made while a
# battery ran broke it at line 55 and the timing checks never ran.
if [ -z "${PC_COPY:-}" ]; then
  copy=$(mktemp "${TMPDIR:-/tmp}/preview_checks.XXXXXX.sh"); cp "$0" "$copy"
  RELEASE_HERE=$(cd "$(dirname "$0")" && pwd) PC_COPY=1 exec bash "$copy" "$@"
fi
# --live first: ORIGIN is brickworks.diy itself, said by the caller (ship.sh's
# live checks, live_ab.sh's L side), and every check is given --live; without
# it a flow pointed at the live site refuses (tools/web/live_guard.mjs, exit 2).
LIVE_ARG=""; [ "${1:-}" = --live ] && { LIVE_ARG=--live; shift; }
P="$1"; WT="$2"; TAG="$3"; shift 3
cd "$WT" || exit 1
S=${RELEASE_OUT:-${TMPDIR:-/tmp}/brickworks-release}; mkdir -p "$S"
R=$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")
set -a; . "$R/.env"; set +a
H=~/.claude/claude-core/bin/heavy
export BW_BYPASS="$VERCEL_BYPASS"; B="--bypass=$VERCEL_BYPASS"
# The checks that run the engine from WT (godot --path WT): together's
# desktop half. Only an imported tree can, and a release's web lane never
# imports its tree, so train.sh never names one there: refused when the lead
# names it, left out (and said) when lean.py would add it. A flow that needs
# only a fixed model the engine makes reads it from tests/fixtures/flow_models
# instead (comments died on ENOENT at rel-m331's ship, 2026-11-24).
# Read by train.sh (engine_checks), not here.
# shellcheck disable=SC2034
ENGINE_CHECKS="together"
# The checks every release runs, whatever it changed and whatever the lead
# names (train.sh adds them): a person's start (nullfn, 2026-12-12), which
# no other check makes. Read by train.sh (standard_checks), not here.
# shellcheck disable=SC2034
STANDARD_CHECKS="personstart"
declare -A CMD=(
  [art]="tools/web/art_flow.mjs --url=$P/app $B --out=$S/${TAG}_art_web"
  [io]="tools/web/io_flow.mjs --url=$P/app $B --out=$S/${TAG}_io_web"
  [steps]="tools/web/steps_flow.mjs --url=$P/app $B --out=$S/${TAG}_steps_web"
  # The booklet's pictures, a moved See inside cut and the build animation
  # drawn in a browser, counted brick by brick (webdraw, 2026-11-01).
  [drawn]="tools/web/drawn_flow.mjs --url=$P/app $B --runs=1 --out=$S/${TAG}_drawn_web"
  # A new tab left for claude.ai the moment its window is built is still
  # heard: red on every live build up to rel-m238 (lazystart, 2026-11-01).
  [hidden_start]="tools/web/hidden_start_flow.mjs --url=$P/app --hide=ui"
  [floor]="tools/web/floor_flow.mjs --url=$P/app $B --out=$S/${TAG}_floor_web"
  [outline]="tools/web/outline_check.mjs --url=$P/app $B"
  [knowledge]="tools/web/knowledge_check.mjs --url=$P/app $B"
  [arrival]="tools/web/arrival_check.mjs --url=$P/app"
  [idle]="tools/web/idle_check.mjs --url=$P/app"
  [cursor]="tools/web/cursor_check.mjs --url=$P/app $B"
  # The wheel and the trackpad as each device sends them (a notch of 100,
  # 120, Firefox's lines, a Mac's 4.0002, a fine wheel, two fingers, a
  # pinch) at the model's middle, edges and the cube, Full and Simple: a
  # notch and a pinch zoom, as far as they went, two fingers turn, a
  # panel's list keeps its own (zoomfix, 2026-12-09).
  [wheel]="tools/web/wheel_flow.mjs --url=$P/app $B --sizes=1440x900 --layers=full,simple --out=$S/${TAG}_wheel"
  [share_flow]="tools/web/share_flow.mjs --url=$P/app --out=$S/${TAG}_share_web"
  [versions]="tools/web/versions_flow.mjs --url=$P --out=$S/${TAG}_versions"
  [age]="tools/web/age_flow.mjs --url=$P --out=$S/${TAG}_age"
  # Sign in with orangecheck (2026-10-23), making nobody an orangecheck
  # account: the button and its words in the sign-in dialog at 390 and 1280,
  # light and dark; orangecheck's window opened from the click and closed,
  # a blocked one said in words; the site's pages able to hear the window
  # and /app still isolated; the server refusing nothing, junk and a GET.
  # A finished sign-in is tools/web/oc_live_flow.mjs, on brickworks.diy.
  [oc]="tools/web/oc_flow.mjs --url=$P --out=$S/${TAG}_oc"
  # Signing in where the person is (signinux, 2026-11-14): the header's Sign
  # in opens the dialog in one click at 1280, 430 and 390 (the phone's Menu),
  # Not now leaves the page as it was; the emailed code a box per digit
  # (typed, Backspace, arrows, pasted, filled, a wrong one emptied); signed in
  # on the same page with no reload; a signed-out /profile opens it by
  # itself. A throwaway at a Resend test address, its code minted.
  [signin]="tools/web/signin_flow.mjs --url=$P --out=$S/${TAG}_signin"
  # local only: made_shown_flow.mjs. It runs a local relay against production's functions with throwaway accounts (aiprivate); model_page and gallery carry what a stranger sees.
  # local only: pastereview_flow.mjs. Two tabs of a local web export on a local relay, throwaway accounts (pastereview, appfix).
  # local only: loadbar_flow.mjs. The loading counter on held lines (Chromium's throttling, a video held back) needs a local serve.py --site of a placed build: a preview's own line is the box's, and each of its loads is a browser start on a slow line (loadbar, the owner's #425).
  # local only: loadcount_flow.mjs. The loading page's count on held lines, cold and warm, with threads and without (the no-threads engine through a proxy that takes the page's isolation off), needs a local serve.py --site of a placed build of both engines; loadbar's own reasons hold (loadcount, the owner's 12-25).
  # local only: featured_flow.mjs. The site's bell and /notifications telling a maker their model is featured today, on the stand-in's Sam (state.featured_today): a preview's database has no person's model featured that day to show, and the release's notifications and inbox checks carry the bell itself (featuredtell).
  # local only: io_again_flow.mjs. A hunt for uxaudit14's one "String formatting error" after an .io opened again at 1024, on a local export; cadfixb_probe's headless line holds the same open to no error in every train.
  # local only: remix_flow.mjs. Every call it makes is answered by design_stand_in.mjs on this machine (remixdiff).
  # local only: live_pictures_flow.mjs. Building now's cards ask only for a picture that is there: op=live and the shows' pictures are the flow's own, beside design_stand_in.mjs, as a preview's database has no show open to watchers to list; tests/test_live_pictures.py runs the handler in the suite (leftover1230).
  # local only: lostpage_flow.mjs. It ends the studio's page process as iOS does (CDP Page.crash; WebKit's web process killed by its pid on this machine) and opens /app again in the same profile, its beacons answered in the browser: a local export behind a relay proves it all, and a preview's page is no process of this machine's to kill (lostpage).
  # local only: starttrap_flow.mjs. Its traps are made by the page's own check hook and its reports answered in the browser, so a local export under serve.py proves it all; personstart (STANDARD) carries the stop screen on every preview (trapgap). Its files that do not come (cases 5, 7-11) are refused, cut short or held by the flow's own routes and proxy on this machine, on a placed build so the page has its engine without threads, which a preview cannot (loadsilent).
  # local only: oldtabs_flow.mjs. It releases on disk, twice, under an open tab: a local export placed under two shas and served by serve.py, which it starts again over each; a preview cannot be deployed under a tab (oldtabs).
  # local only: open_first_flow.mjs. A start asked for a model over the person's left work, with every call answered by design_stand_in.mjs on this machine (Sam's Red kart as the left work, a share served through api/share.js); open_first_probe carries the desktop starts in the windowed suite, and personstart, returnvisit and share_flow carry the web start on every preview (openfirst).
  # local only: mail_fail_flow.mjs. The site's pages and the real api/otp.js served by mail_fail_stand_in.mjs on this machine, Resend made to fail, which a preview cannot (mailcause).
  # local only: your_models_flow.mjs. /profile's Your models on a local export served with its site (serve.py --site), every API call and the sign-in design_stand_in.mjs's on this machine (Sam's two account models), and a press opening the studio on one (toolsB).
  # local only: open_file_flow.mjs. A local export served with the site around it (serve.py --site), each file page's real test file dropped and opened in the studio at 1440 and 390, each tool page's picture, 3D model or model opened in its tool (searchpages), and its --pictures retake the pages' own pictures (filepages).
  # local only: makerpages_flow.mjs. A local export served with the site around it (serve.py --site): each tool page's example at 1440 and 390, light and dark, /instructions-maker's booklet laid out on the page and its PDF saved, and a file chosen there followed into the studio to its booklet's PDF (makerpages); a preview's own pages are open_file_flow's and booklet_flow's.
  # local only: stepsload_flow.mjs. Steps and the Booklet pressed while a model's parts still arrive needs them to arrive slowly: a local export behind serve.py --parts --delay, which holds each part back; a preview's parts come as fast as the bucket sends them, and the press may miss the case (stepsload).
  # local only: village_flow.mjs. Every call it makes is answered by design_stand_in.mjs on this machine (useVillage, village): until supabase/village.sql is applied a preview's village is empty; first_build carries the guide's end card there.
  # local only: desktop_link_flow.mjs. The site's own pages served from web/ (serve.py --site web), its browser told it has the desktop app (desktopparity); every other browser's studio links are first_build's and share_flow's.
  # local only: studio_ahead_flow.mjs. Its model page is the stand-in's (design_stand_in.mjs) and its /app a placed page made up to count the engine's files asked (prestart); homefeed carries the home's on previews.
  # local only: tabsfloor_flow.mjs. Two document tabs of a local export, reloaded (uxfixW #3); tools/web/unlisted_run.sh runs it with share_flow --signed-out, whose tables are held in a local relay until supabase/unlisted_links.sql is applied, its console owner a resend.dev throwaway (MASTER_EMAIL).
  # local only: recipient_flow.mjs. A stranger's link made with no account and a recipient's own version shared back: only over a local relay whose links' account is a resend.dev throwaway (tools/web/recipient_run.sh, loop2), as unlisted_run.sh; on a preview both links would be production's links account's; share_flow, model_page and firstminute carry the page and the copy there.
  # local only: latecode_flow.mjs. It holds a local export's line to 2 Mbps with the browser's own throttling so the late code (index.code.bin) is still coming at the Welcome; a preview's CDN answers in its own time (speed1).
  # local only: mail_desk_flow.mjs. Only over a local relay holding announcements and supabase/mail_desk.sql (--hold=announce) with MASTER_EMAIL a resend.dev throwaway: a preview's console is the owner's own (mailer1); announce on previews keeps the Write tab's own checks.
  # local only: weekly_flow.mjs. Only over a local relay holding announcements with supabase/weekly.sql (--hold=announce), MASTER_EMAIL a resend.dev throwaway and the relay's own made-up CRON_SECRET: it runs the Monday cron and presses Send, which a preview shares with live; tests/test_weekly.py holds the same on every merge.
  # local only: cheers_flow.mjs. Only over a local relay whose MASTER_EMAIL is a resend.dev throwaway, which sets its own test challenge: a preview's console is the owner's own (cheers); challenges keeps the blind vote and the rules on previews.
  # local only: challengedoor_flow.mjs. Only over a local relay whose MASTER_EMAIL is a resend.dev throwaway (tools/web/challengedoor_run.sh, which serves the site and the export on one origin), setting its own test month and week: a preview's console is the owner's own; challengehome and homefeed carry the home's month card on previews, share_flow the share result.
  # local only: sweepfast_flow.mjs. A timing of Simulate's stop check on a local web export of the orrery (sweepfast); sweepfast_probe and showcase_turns hold what it finds on every build.
  # local only: simopen_flow.mjs. A timing of opening Simulate on the orrery on a local web export (simopen); simopen_probe holds the readout under 1 s and no frame past 50 ms on every build.
  # local only: simplestart_flow.mjs. Its design is answered in the page by a stand-in for api.anthropic.com with a key typed into the shared test account's browser, and it pictures each step on a local export (simplestart6); simplestart5_probe holds Simple's empty plate at four sizes.
  # local only: buildsound_flow.mjs. Run on a local web export's relay with the run's own account (buildsound): no AudioContext before the first press, the bank played on the page after it, a phone's buzz stood in for; feel_audio_probe holds every sound and setting. It takes --url=<preview>/app and BW_BYPASS, for the lead to make it a check after a first preview run.
  # local only: app_face_flow.mjs. It answers who the test account is and that person's pictures in the page itself (the deployment's me, ?op=avatar), so it proves the web build fetches and draws a face, on a local export (avatar); avatar_probe holds the rest. It takes --url=<preview>/app too.
  # local only: sitecollection_flow.mjs. Run on a local relay against production's database with a throwaway account it deletes (collect1): the gallery's Minifigures, search as typed, I have it and Want on a minifigure and a set, GET /api/collection's answer for collect1_probe, and the profile's Collection tab. It takes --url=<preview> and BW_BYPASS, for the lead to make it a check after the first preview with wanted_figs.sql applied.
  # local only: restorefix_flow.mjs. It crashes the tab's renderer (CDP Page.crash) just after a Save, on a local web export beside pre261's (restorefix).
  # local only: rfrev_flow.mjs. It slows the engine's IndexedDB copy by a hook it puts in the page and crashes the tab's renderer, on a local web export (rfrev).
  # local only: postkit_flow.mjs. Every call it makes is answered by design_stand_in.mjs on this machine (postkit).
  # local only: talk2_flow.mjs. It pages a crowd of 560 threads and a 200-post thread that only the stand-in
  # relay holds (--talk-crowd); talk carries a thread, a reply and the list on previews (talk2).
  # local only: ways_flow.mjs. Google's, GitHub's and orangecheck Connect's answers come from ways_stand_in.mjs in a local relay (--ways-stand-in); oc and signin carry the dialog on a deployment (signin3).
  # local only: set3d_flow.mjs. It turns ten sets of up to 9,092 parts in 3D at two widths and both themes,
  # an hour of SwiftShader under load, and counts storage bytes only through the local relay's preload
  # (store_count.mjs); library_site and model_page hold the inline viewer on previews (set3d).
  # local only: page_tracer_flow.mjs. It path traces Best in SwiftShader, where 32 frames take most of an
  # hour; render_open and product_render carry the Render dialog on previews (photoreal29).
  # local only: bootlook_flow.mjs. It serves a web export (--dir) itself and holds its load to a slow network, so a deployment cannot stand in (bootlook).
  # local only: buildalong_flow.mjs. Its five sets are links serve.py plays (--share), which no deployment holds; share_steps carries Build it on previews (buildalong).
  # local only: phonespeed_flow.mjs. It times two builds side by side at the same moment in SwiftShader (--a, --b: two local relays), which a single deployment cannot be; frames, phone and idle carry the phone's frames on previews (phonespeed).
  # local only: bin_keys_flow.mjs. It times each key's frames in SwiftShader,
  # which on a loaded box times the box, not the app; bin_keys_probe and
  # bin_keys_phone_probe hold the bar in the suite (bintiles, 2026-11-06).
  # local only: oc_live_flow.mjs. It signs in with a new throwaway Bitcoin
  # key through orangecheck's real window, which makes a real orangecheck
  # account each run (the lead purges them), and orangecheck vouches for
  # sessions only on the verified domain: it runs on brickworks.diy after a
  # release, never on a preview.
  # local only: oc_native_flow.mjs. The desktop's Sign in with orangecheck
  # (?op=native, 2026-10-24) on orangecheck's test stack: the app's probe,
  # a real Chromium and a throwaway orangecheck account, against this
  # machine's functions at the test project's development origin. orangecheck
  # offers apps' sign-in to test projects alone, and no deployment has a test
  # key, so it cannot run on a preview.
  # Comments and their replies (docs/SOCIAL.md U8): threads newest first,
  # the step pill into the viewer, the box for a visitor (sending signs in),
  # under 13 and comments off refused; a reply under its comment, its
  # writer told in Notifications, hidden with its comment, gone with it when
  # the site's owner removes it; then the app's step player. Throwaway
  # accounts, deleted after; before supabase/replies.sql, that nobody is
  # offered Reply (it reads which from the answer).
  [comments]="tools/web/comments_flow.mjs --url=$P --out=$S/${TAG}_comments"
  # Comments on a part (partpins, supabase/comment_pins.sql): on five models,
  # 20 right clicks at 1280 and 20 long presses at 390 by touch, each the
  # part the viewer's own pick finds there; three pins through the page's
  # box, their numbered dots and lines turning the view; a new version, the
  # moved part's pin following it and the recoloured one's on version 1;
  # Resolve seen by a visitor within 60 s; a blocked commenter's pins gone.
  # Throwaway accounts, deleted after with their models.
  [partpins]="tools/web/partpins_flow.mjs --url=$P --out=$S/${TAG}_partpins"
  [tested]="tools/web/tested_flow.mjs --url=$P --out=$S/${TAG}_tested"
  [digest]="tools/web/digest_flow.mjs --url=$P --out=$S/${TAG}_digest"
  [builds]="tools/web/builds_flow.mjs --url=$P --out=$S/${TAG}_builds"
  # Show your build (makes): a photo of the real build posted from the step
  # player's last step at 390 and 1280, signed out asked in place and kept
  # through the sign-in; throwaway accounts, deleted after.
  [makes]="tools/web/makes_flow.mjs --url=$P --out=$S/${TAG}_makes"
  [firstminute]="tools/web/firstminute_flow.mjs --url=$P --out=$S/${TAG}_firstminute"
  # A guest's model kept by the account they sign in to (firstacts): a gallery
  # model's copy saved on the device signed out, the account's code typed in
  # the same tab, the copy in the account (its rows rise by one, to it) and in
  # File › Open in a second browser; a throwaway account, deleted after.
  [guestkeep]="tools/web/guestkeep_flow.mjs --url=$P --out=$S/${TAG}_guestkeep"
  [sethub]="tools/web/sethub_flow.mjs --url=$P --out=$S/${TAG}_sethub"
  [studiostart]="tools/web/studiostart_flow.mjs --url=$P --out=$S/${TAG}_studiostart"
  # A return visit (startcut, APP_UX13 returnvisit): Continue's newest tile, a model of parts the build does
  # not carry kept from another device, shows the whole model the first time it shows anything, five
  # visits at 1280 and at 390, and no "Lambda capture ... was freed"; a throwaway account, deleted after.
  [returnvisit]="tools/web/returnvisit_flow.mjs --url=$P --out=$S/${TAG}_returnvisit"
  # Work in progress (buildlog, supabase/wip.sql): Share progress in the app
  # puts the model in a follower's feed and its Talk thread within 60 s, and
  # publishing it as finished ends it. Two throwaway accounts, deleted after.
  [wip]="tools/web/wip_flow.mjs --url=$P --out=$S/${TAG}_wip"
  [follows]="tools/web/follows_flow.mjs --url=$P --out=$S/${TAG}_follows"
  # Following a collection (docs/SOCIAL.md U11, supabase/collection_follows.sql):
  # Follow on its page and its count; a model put in it in the follower's
  # feed, counted on the avatar; the model's page "In 1 collection", linked
  # to a card with its cover; let go; under 13 refused in words; made
  # private, gone. Throwaway accounts, deleted after with their model and
  # collection.
  [list_follows]="tools/web/list_follows_flow.mjs --url=$P --out=$S/${TAG}_list_follows"
  # What a model is based on (docs/SOCIAL.md section 7, item 5,
  # supabase/model_bases.sql): its designer says it in a dialog, a set
  # built from and work elsewhere changed; its page credits each, its
  # structured data and JSON say them, the set's page lists it; a wrong
  # set or link said in words, somebody else refused; taken away, gone.
  # Before the file, nothing offered and a list refused in words.
  # Throwaway accounts, deleted after with their model.
  [based_on]="tools/web/based_on_flow.mjs --url=$P --out=$S/${TAG}_based_on"
  # @mentions in comments (docs/SOCIAL.md section 7, item 6,
  # supabase/comment_mentions.sql): @ in the box offers the people on the
  # page and Enter puts one in; the comment links them; they are told in
  # Notifications at 390 px dark, the designer and a reply's thread not
  # twice. Before the file, a comment names nobody and goes as ever.
  # Throwaway accounts, deleted after with their model.
  [mentions]="tools/web/mentions_flow.mjs --url=$P --out=$S/${TAG}_mentions"
  # Blocking a person (docs/SOCIAL.md section 9, supabase/block.sql): Ada
  # blocks Bob from his profile's menu at 390 px, asked first in one line;
  # the follows end both ways, his shed leaves her gallery search and feed,
  # his comment and its answers leave her tower for everybody but him, his
  # rows leave her notifications and count; he is told nothing and refused
  # in neutral words; nobody's key reads the blocks; Settings › Blocked
  # people unblocks, the follows not back; a comment's row blocks too.
  # Three throwaway accounts, deleted after with their models.
  [block]="tools/web/block_flow.mjs --url=$P --out=$S/${TAG}_block"
  # Talk, the builders' forum (docs/SOCIAL.md section 10, supabase/talk.sql):
  # the boards signed out and never empty, a Show and tell thread with its
  # model and a step, a mention and a reply told, a paste over 4,000 kept
  # and refused, Post pressed twice one reply, search, RSS, a block, a
  # report (three, as no check signs in as the owner) hiding a post, the
  # month's challenge thread, German and a phone. Four throwaway accounts,
  # deleted after with their model. Before talk.sql is applied, only its
  # waiting page: /talk says it is not open, the homepage leaves it out.
  [talk]="tools/web/talk_flow.mjs --url=$P --out=$S/${TAG}_talk"
  # The site's one search in every header (headsearch, docs/APP_UX14.md
  # block 3): the box on every page of site_check's list at 1280, 390 and 360
  # with the header on one line, "/", the phone's magnifier, twenty builders'
  # searches right in the first group on 18 and their rows within 150 ms of a
  # key from the CDN, /search's tabs, recent searches, axe. Signed out: it
  # writes nothing.
  [headsearch]="tools/web/headsearch_flow.mjs --url=$P --out=$S/${TAG}_headsearch"
  # Ask the builders (askhelp, supabase/talk_asks.sql, docs/SOCIAL.md section
  # 12): a model shared with its steps, an ask about step 2 with two parts
  # (and a part not in it, another's model, under 13 refused), the thread
  # signed out at 1280 and 390 with its 3D at step 2 and the asked parts
  # lit, an answer on a part from the 3D's menu, the studio's op=talk_asks
  # with it inside 60 s, a block and a report. Five throwaway accounts,
  # deleted after with their model.
  [askhelp]="tools/web/askhelp_flow.mjs --url=$P --out=$S/${TAG}_askhelp"
  # Simple's Share (sharesimple, docs/APP_UX12.md unit 5): a set's own
  # version in Simple, Simple's Share with 5 controls or fewer before More
  # options, Ask the builders' box empty with the step's question its hint,
  # and a question typed after a press at its left, middle and right held
  # whole: 1280 Chromium by the mouse, 390 WebKit and 820 Chromium by a
  # finger. Nothing published or asked.
  [sharesimple]="tools/web/sharesimple_flow.mjs --url=$P/app $B --out=$S/${TAG}_sharesimple"
  # Ask the builders on a set's page (hubask, supabase/set_asks.sql, docs/
  # SOCIAL.md section 12): two versions of 346-2 published, an ask about a
  # step refused signed out, under 13, past the last step and for another
  # set; asked from the set's page at 1280 with its 3D at that step, the
  # thread signed out at 1280 and 390, both builders told in Notifications,
  # an answer on a part. Throwaway accounts, deleted after with their models.
  [hubask]="tools/web/hubask_flow.mjs --url=$P --out=$S/${TAG}_hubask"
  # The gallery's Builds tab (docs/SOCIAL.md section 7, item 8): /builds
  # lists everybody's photos of real builds newest first, each linking its
  # model's page at the photo and its builder's profile; a photo hidden by
  # the model's owner, one a report waits on and an under-13 builder's left
  # out; 1280 px light signed in, 390 px dark signed out; the empty tab
  # says what a build is. Throwaway accounts, deleted after with their model.
  [gallery_builds]="tools/web/gallery_builds_flow.mjs --url=$P --out=$S/${TAG}_gallery_builds"
  # local only: photo_sizes_flow.mjs. How large each photo of a real build
  # is drawn against the pixels of the picture the browser took, at 390 3x
  # and 1280 2x and 1x, every place a photo is drawn: the checkout's pages
  # with the stand-in's photos, each the size its row says. [gallery_builds]
  # holds the copy on a deployment.
  # More like a designer on a profile (docs/SOCIAL.md section 7, item 9):
  # hidden with nobody close; signed out the closest by shared tags (and
  # parts once supabase/designers_alike.sql is applied) with Follow beside
  # each, never the person or an under-13 account; signed in at 390 px dark,
  # never yourself or whom you follow, and Follow in place. Throwaway
  # accounts, deleted after with their models.
  [alike]="tools/web/alike_flow.mjs --url=$P --out=$S/${TAG}_alike"
  # The gallery's Lists (W12, supabase/collection_directory.sql; Collections
  # until lists2a): /gallery-lists lists a throwaway designer's public list
  # as a card with its cover, name, owner, model count and Follow; her
  # private one never; Follow from the card at 390 px dark; most followed;
  # 390 and 1280 px in both themes; made private, gone; every /collections
  # address (its forms, languages and query) a 301 to Lists, and every link
  # to one crawled from the site and the docs landing there. Throwaway
  # accounts, deleted after.
  [collections]="tools/web/collections_flow.mjs --url=$P --out=$S/${TAG}_collections"
  # Your sets and lists (docs/LISTS.md, supabase/lists.sql): signed out,
  # Own asks to sign in; Own from a set's card (Undo, the server agreeing,
  # My collection holding it), Own and Want on its page, a new list from
  # its panel; a gallery model into the same list; /lists: the order by
  # arrow and its Undo, public (Bob and a visitor see /c/, Share's sheet,
  # its social card) then private (404 to both, out of the directory); the
  # profile's Sets tab once chosen, a theme and a search; a Rebrickable CSV
  # in, the CSV out; at 430 px with touch the panel as a sheet and How
  # many; 1280 and 430 in both themes, nothing sideways. And lists2a: the
  # model page's Save the card's (one panel, op=keep alone); a list shared
  # by its link (supabase/lists_link.sql), opened by Bob and a visitor, no
  # cache and noindex, 404 without its key, absent from her profile, the
  # directory, its search and the sitemap, Stop sharing a 404 on the next
  # request; Add sets' preview counted as the flow reckons it, Cancel
  # writing nothing, into the sets she owns and into a list. Throwaway
  # accounts, deleted after with everything of theirs.
  [lists]="tools/web/lists_flow.mjs --url=$P --out=$S/${TAG}_lists"
  # What you own and lack (ownedparts): three throwaway collections (sets
  # owned more than once, loose parts), each one's gallery page of 24 cards
  # against a count from the raw rows (read only), the line each card
  # draws; What you're missing on three models' Parts tabs against the
  # list less the raw rows, its BrickLink XML and Pick a Brick list read
  # back; You own on a set's page and its attacks (100, -1, x, two tabs,
  # taken out elsewhere, signed out); 1280 and 390 in both themes, no API
  # ask a card. Deleted after with everything of theirs. Both read the raw
  # rows with node's pg where tools/pgwhere.mjs finds it, as the tests do,
  # and say so when it is not there (rel-m525's looked only in /tmp/pg).
  [ownedparts]="tools/web/ownedparts_flow.mjs --url=$P --out=$S/${TAG}_ownedparts"
  # "You have 87%" on every model (canbuild): a throwaway collector of three
  # sets, op=owned and I can build now against a count from the raw rows
  # (read only), the home feed's posts, the gallery's cards and a model's
  # Missing N parts at 1280 and 390 in both themes; signed out, nothing.
  # supabase/canbuild.sql is applied (owned_shares_of, 12-22), so no hold.
  [canbuild]="tools/web/canbuild_flow.mjs --url=$P --out=$S/${TAG}_canbuild"
  # Notifications apart from the feed (docs/SOCIAL.md U7): your avatar in
  # the header with what is new, its menu (Menu at 390 px); a comment, a
  # photo and ten likes on a throwaway designer's model as one group with
  # its picture, the likes one row naming nobody; opened, the count gone;
  # a group read once opened, Mark all read; the feed apart; signed out at
  # both widths; once supabase/achievements.sql is applied, the levels
  # reached as a group of their own, its row opening /profile's
  # Achievements tab, read once opened. Throwaway accounts, deleted after;
  # before and after each file (it reads which from the answers).
  [notifications]="tools/web/notifications_flow.mjs --url=$P --out=$S/${TAG}_notifications"
  # A response reaches the member (commfixA, uxaudit16 #1-#3): a throwaway's
  # first listed model tells its founding number and keeps its yes to "Email
  # me once a day when someone comments, makes their own version or follows
  # me"; a follow and a comment on it are told in /notifications (a group of
  # the day's followers) and in the day's email, a dry run, with its one-press
  # stop where the deployment signs one; Settings has the follow's row.
  # Throwaway accounts, deleted after (supabase/responses_reach.sql).
  [responses]="tools/web/responses_flow.mjs --url=$P --out=$S/${TAG}_responses"
  # A name before the first public act, and Reply where you read
  # (socialloop): a fan with no profile at 1280 and 390 asked for one over
  # the page before a first comment, its words kept in the box; Skip posts
  # as "A builder", the next asks again, a profile made in the ask credits
  # it, the next asks nothing; under 13 never asked; a Talk thread asked
  # first. The designer's Notifications: Reply under the comment (44 px at
  # 390), from the keyboard, Replied with the way to it, Escape, the reply
  # in the comment's thread on the model's page at once; de, fr and es.
  # Throwaway accounts, deleted after.
  [socialloop]="tools/web/socialloop_flow.mjs --url=$P --out=$S/${TAG}_socialloop"
  # What you hear of, and where (inbox): Settings' grid at 390 and 1280 in
  # both themes (33 boxes, each named and 44 px); the account menu's
  # newest five against the list's first five, opening the menu marking
  # nothing seen; once supabase/notification_prefs.sql is applied, a kind off
  # here, two by email kept across a reload, a model muted from its
  # notification and its page and unmuted from Settings, the day's email
  # (dry) saying only what was chosen and nothing of the muted model, Done
  # in one request with a second tab, a reload, Undo and Mark all done.
  # Throwaway accounts, deleted after; before the file, the controls absent.
  [inbox]="tools/web/inbox_flow.mjs --url=$P --out=$S/${TAG}_inbox"
  # The site on a home screen, offline, and this device's notifications
  # (homescreen): two deploys on one address served here, the next load the
  # new one's; installable at 390 and 1280; the offline page with the
  # network cut, in the address's language; /app, /b/ and /e/ never the
  # worker's (a request log); the offer from a second visit, No thanks
  # kept; a first visit waiting on nothing of it; Bob's comment on Ada's
  # model shown on her device within 60 s (knocked as Ada: a preview takes
  # only a check's own account), nothing once off, her device gone at the
  # header's Sign out, Turn off on every device, her sign-in ending and her
  # account deleted; Settings and the offline page at 390, 768 and
  # 1280 in both themes. Throwaway accounts, deleted after.
  [homescreen]="tools/web/homescreen_flow.mjs --url=$P --out=$S/${TAG}_homescreen"
  # A feed you look at (docs/SOCIAL.md U9): /feed signed out and following
  # nobody shows Latest on Brickworks (the newest models as the gallery's
  # cards, every picture drawn) and designers to follow by Top builds; a
  # follow from the suggestions, and the next load is the designer's new
  # model, version and photo of a build as posts, each with its picture,
  # at 390 and 1280, light and dark; latest kept by the CDN, never with
  # tests=1. Throwaway accounts, deleted after with their models.
  [feed]="tools/web/feed_flow.mjs --url=$P --out=$S/${TAG}_feed"
  # First steps (docs/SOCIAL.md U10): a first visit at 390 and 1280 meets a
  # designer to follow; a first sign-in from the feed's dialog answers the
  # age question, makes a profile in First steps (the handle made from the
  # name), chooses a kind, follows the designer and lands on a filled feed;
  # one signed in elsewhere meets them on /profile and reaches a filled feed
  # in four taps. Throwaway accounts, deleted after with their model.
  [first_steps]="tools/web/first_steps_flow.mjs --url=$P --out=$S/${TAG}_first_steps"
  # Top builds, this week's pick and small builds, and the owner's choice of
  # the pick on /admin: API routes only, with the bypass (supabase/discovery.sql).
  [discovery]="tools/web/discovery_flow.mjs --url=$P --out=$S/${TAG}_discovery"
  # A designer's page (what their models earned) and their own numbers, for
  # them alone and never cached: API routes only, with the bypass
  # (supabase/designers.sql).
  [designers]="tools/web/designers_flow.mjs --url=$P --out=$S/${TAG}_designers"
  # A designer's numbers against last month (insights2, i2fix): 50 test
  # models with rows dated by hand (none that moves a real designer's
  # numbers), ?op=designs within 1 s, its 3,900 numbers and days against the
  # rows read back, Insights at 1280, 768 and 390 in both themes and German,
  # no change against days nobody counted, and nobody else's
  # (supabase/designer_period_2.sql; "(before the file)" until it is applied).
  [designer_period]="tools/web/designer_period_flow.mjs --url=$P --out=$S/${TAG}_designer_period"
  # The monthly challenge: set on /admin?tests=1 (a test one, which no
  # visitor sees), entered from a model's page with each broken rule named,
  # voted in its two groups, ended and won, the winners told to a voter in
  # Notifications, and its link's own head: API routes only, with the bypass
  # (supabase/challenges.sql, supabase/challenge_notices.sql).
  [challenges]="tools/web/challenges_flow.mjs --url=$P --out=$S/${TAG}_challenges"
  # local only: prompts_flow.mjs. The weekly quick build needs supabase/challenge_prompts.sql,
  # which no preview has until the lead applies it; before it the flow stops (exit 2). Name it here once it is.
  # The challenge on the home page with its days left and This week's pick,
  # both within the first two screens at 390 and 1280; /challenge moving no
  # more than 0.1 as it loads at 390, 768 and 1280; its own picture
  # (/challenge.png); the test challenge's How it runs panel (challengehonours,
  # supabase/challenge_rounds.sql). Read only, signed out but the panel.
  [challengehome]="tools/web/challengehome_check.mjs --url=$P --out=$S/${TAG}_challengehome --admin"
  # A month's and a week's page drawn before any script (seorender): with
  # scripts off its title the h1, its brief, days, rules, entries and a
  # week's template as links, its Event; with them, the server's head the
  # script's box for box and nothing moving. Read only, signed out.
  [challengedrawn]="tools/web/challenge_drawn_check.mjs --url=$P --out=$S/${TAG}_challengedrawn"
  # The week's pick said truly (never "new this week" for an older model, the
  # home's first post never "this week's pick · <its day>"), and View in 3D
  # drawn on a set's page and the pick's page, in a browser that carries the
  # preview's bypass as a cookie alone, as a person's does (weekpick). Read only.
  [weekpick]="tools/web/weekpick_check.mjs --url=$P --out=$S/${TAG}_weekpick"
  # The home's feed (homefeed): its posts in the HTML as served, Like, a
  # comment and Follow asking a visitor to sign in on the spot, 3D, the
  # studio in a post on the engine without threads; signed in (throwaways,
  # deleted after) the tabs, a like, a comment and a follow made, and a
  # visitor signing in from a like.
  [homefeed]="tools/web/homefeed_check.mjs --url=$P --out=$S/${TAG}_homefeed --signed-in --try-start"
  # Every post of the home's feed one size (samecards): the preview's home
  # with every kind of post (the feed's answers made up, its first posts the
  # deploy's), each post's box, picture, head, title and controls against a
  # build's at 390, 768, 1280, 1440 and 1680, in four languages, light and
  # dark. Read only, signed out; signed in on the stand-in, locally.
  [feedsize]="tools/web/feedsize_check.mjs --url=$P --out=$S/${TAG}_feedsize"
  # Play in a shared model's view: 8808-1's steering turned by its wheel,
  # by the mouse at 1280 px and a finger at 390, and Reset; the drag's own
  # frames held to 36 ms on average on a CPU; and 1484-1 with motions of its
  # own, each played by its button and taken back, Reset, and its page
  # saying what it does; its link with ?motion= opening playing over and
  # over within 2 s, stopped by its button, and an unknown name opening still.
  # Published from a throwaway account, deleted after; API routes only,
  # with the bypass (supabase/play.sql's and motions.sql's card when they
  # are applied).
  [play]="tools/web/play_flow.mjs --url=$P --publish --out=$S/${TAG}_play"
  [booklet]="tools/web/booklet_flow.mjs --url=$P/app --out=$S/${TAG}_booklet_web"
  # A model whose note and page pictures try to break out of the booklet
  # HTML, opened and Instructions pressed: no script runs in the tab, the
  # policy is first, the good picture still shows (booksafe).
  [booklet_safe]="tools/web/booklet_safe_flow.mjs --url=$P/app $B --out=$S/${TAG}_booklet_safe_web"
  # The booklet edited by hand: a set's steps turned, zoomed, paged, merged
  # and undone by the timeline's buttons and keys, a page laid out by the
  # mouse (a picture dragged onto the margin, a parts list's corner, words
  # and a picture added); its booklet and file say so.
  [booklet_edit]="tools/web/booklet_edit_flow.mjs --url=$P/app $B --model=$R/vendor/omr/files/106-1.mpd --out=$S/${TAG}_booklet_edit_web"
  [flex_pose]="tools/web/flex_pose_flow.mjs --url=$P/app $B --out=$S/${TAG}_flex_pose_web"
  [grab]="tools/web/grab_flow.mjs --url=$P/app $B --out=$S/${TAG}_grab_web"
  # The hand in the model on the corner shop (cadfixA, uxaudit14 #2 #3 #7 #8):
  # a 1 x 1 tile dragged is carried and put down square; a part on its joint
  # let go leaves nothing tinted a second after; Move's press on the selected
  # part carries it, the view unturned; a tablet's finger drag carries the part
  # drawn under it and puts it down where it lifts.
  [cadhand]="tools/web/cadhand_flow.mjs --url=$P/app $B --out=$S/${TAG}_cadhand_web"
  # The grab crane opened while every part fetched fails twice first (cut,
  # 503: Playwright's route), all 29 down; a part no pack carries answered
  # 404, asked once and said once in the status bar (PartLibrary.RETRY_AFTER).
  [fetch_retry]="tools/web/fetch_retry_flow.mjs --url=$P/app $B --out=$S/${TAG}_fetch_retry_web"
  # local only: fetchparts_flow.mjs. It times a Technic car's parts coming
  # over the network against the build before, ABBA, two local exports side
  # by side (serve.py --share serves the car's link to each): one preview has
  # no build before to play beside it. Its own check, that no part file goes
  # through the engine's HTTPRequest, is fetch_retry's path too (fetchparts,
  # 2026-11-08).
  [progress]="tools/web/progress_check.mjs --url=$P/app"
  [share_probe]="tools/web/share_probe.mjs --url=$P"
  # What the CDN keeps (pagecache): nothing asked with a session or shared
  # by link only; a model taken down or gone with its account never given
  # from it again, at once and after its five minutes; the like and counts
  # as they are for whoever looks. By name only: it waits those minutes.
  [pagecache]="tools/web/pagecache_probe.mjs --url=$P --out=$S/${TAG}_pagecache"
  [site]="tools/web/site_check.mjs --url=$P"
  # The documentation at /docs (tools/docs_site.py): every page answers with
  # its own title, every link and #fragment on it resolves, light and dark
  # at 390 and 1400 with nothing sideways, search finds "fresh eyes" and
  # "Build together" and goes there, the pages list folds on a phone, and
  # what is on this page follows the reading.
  [docs]="tools/web/docs_flow.mjs --url=$P --out=$S/${TAG}_docs"
  # local only: docs_shots_flow.mjs. It takes the docs' pictures of the
  # site (tools/docs_shots.py), a site put together from the checkout with
  # what each page asks answered from the manifest; a picture it makes is a
  # file the commit carries, and [docs] holds each one shown on a
  # deployment.
  # Every page and dialog, each visible control judged against the design
  # system's tokens (web/site.css, docs/DESIGN_SYSTEM.md); the API answered
  # by its stand-in, so no account is made. Then, from design_flow itself,
  # tools/web/layout_audit.mjs (listkit): every list, signed-in and words
  # page on the one head and list layout, its container, h1 and tabs within
  # a pixel of the feed's at 1280 and 390, signed out and in; a FAIL names
  # the page. Light and dark each a check of its own, side by side: each
  # visit is judged alone, and the one check was a release's longest at 22
  # to 27 minutes (rel-m319, fastship 2026-11-23); the layout audit runs
  # once, in the light one.
  [design]="tools/web/design_flow.mjs --url=$P --themes=light --out=$S/${TAG}_design"
  [design_dark]="tools/web/design_flow.mjs --url=$P --themes=dark --no-layout --out=$S/${TAG}_design_dark"
  # Every page and dialog design visits (tools/web/site_pages.mjs), judged
  # by axe-core (tools/web/axe-core, vendored): no serious or critical
  # finding at 390 and 1280, light and dark, signed out and in; and every
  # control's name in the browser's accessibility tree meaningful, the key
  # pages' controls there by name. The API answered by the stand-in.
  # Light and dark apart, as design's (16 to 22 minutes as one).
  [a11y]="tools/web/a11y_flow.mjs --url=$P --themes=light --out=$S/${TAG}_a11y"
  [a11y_dark]="tools/web/a11y_flow.mjs --url=$P --themes=dark --out=$S/${TAG}_a11y_dark"
  # The journeys by keyboard alone (Tab, Enter, Escape; Space on a
  # checkbox): the gallery to a model, Like, Save, Share, a comment and a
  # reply, Report it's dialog, Follow, the account menu to Notifications
  # and Mark all read, Edit profile's dialog, Settings, Sign in's dialog and
  # Open Brickworks on the desktop app's page; each stop's focus shown, the focus never lost, dialogs
  # keeping it and giving it back. The deployment's pages and scripts, the
  # API and the stand-in's model answered here.
  [keyboard]="tools/web/keyboard_flow.mjs --url=$P --out=$S/${TAG}_keyboard"
  # The site's own ask where confirm() was (web/kit.js ask, dialogkit): on
  # /admin and /settings, an alertdialog named by its question, the focus on
  # Cancel for a danger one, Escape, Cancel and the scrim sending nothing
  # and giving the focus back to the button that asked (in the sheet, over
  # /admin's account sheet), Enter on the answer sending its act once; the
  # German words at /de/settings; never the browser's own dialog. The
  # deployment's pages and scripts, the API answered here.
  [ask]="tools/web/ask_flow.mjs --url=$P --out=$S/${TAG}_ask"
  # The host's desk (hostdesk, docs/ADMIN.md § Firsts): /admin › People ›
  # Firsts with the deployment's pages and scripts, the API the design
  # stand-in's and its owner the stand-in's Sam (never the owner's own, and
  # nothing posted to the deployment): the Overview's line, three firsts
  # oldest waiting first with their clocks, a reply under a comment and in a
  # Talk thread from the one composer, Mark answered and back, the counts
  # gone; 1280 and 390, light and dark.
  [hostdesk]="tools/web/hostdesk_flow.mjs --url=$P --out=$S/${TAG}_hostdesk"
  # The gallery as a person uses it (docs/SOCIAL.md U3): at 390 the first
  # card's picture within 330 px, at 1280 four whole cards; Top, New and
  # Following, Top over this week, a kind and Made; a like from a card;
  # paged by Show more alone (web/pager.js), never by itself; Back to the
  # same card; the empty gallery; and api/share.js before and after
  # supabase/gallery_tabs.sql.
  # The deployment's pages, the API answered by the stand-in's crowd.
  [gallery]="tools/web/gallery_flow.mjs --url=$P --out=$S/${TAG}_gallery"
  # local only: card_check.mjs. It compares the cards the checkout's api/
  # makes with those its web/card.js draws in a browser, both from the same
  # stand-in data; a deployment's cards come from the same file (deploy.sh
  # copies web/card.js into each function), and [design] judges them there.
  # The theme (web/theme.js): System, Light and Dark chosen in the footer,
  # on Menu at 390 and from another tab for /admin and the Claude sign-in,
  # on every kind of page at 390 and 1280: at once, kept across a reload and
  # a new tab, every frame of a load in the chosen theme, the browser bar's
  # colour following. Signed out; theme_account adds the account's memory
  # (a throwaway account, deleted after), once supabase/theme.sql is applied.
  [theme]="tools/web/theme_flow.mjs --url=$P --out=$S/${TAG}_theme"
  [theme_account]="tools/web/theme_flow.mjs --url=$P --account --only=home --widths=1280 --out=$S/${TAG}_theme_account"
  # The landing, download, plans, FAQ, comparison, gallery and library pages
  # in German, French and Spanish (tools/site_lang.py, web/theme.js): a
  # browser asking for each language opens each at 1280 and 390 and lands on
  # its copy (/de, /de/download...), its words the language's but for names
  # (the gallery's and library's lists drawn and counted), every link into
  # the app ?lang=<code>, the footer's Language showing it; choosing English
  # there keeps English though the browser asks for German, and the changelog
  # sends a French browser into a French app, whose loading page speaks it.
  # German and French or Spanish apart, each beside English, which each
  # opens first for what it compares (19 to 25 minutes as one, rel-m319).
  [site_lang]="tools/web/site_lang_flow.mjs --url=$P --app=$P/app --langs=en,de --out=$S/${TAG}_site_lang"
  [site_lang_fr_es]="tools/web/site_lang_flow.mjs --url=$P --app=$P/app --langs=fr,es --out=$S/${TAG}_site_lang_fr_es"
  # A model's page (docs/SOCIAL.md U4), the gallery's first model: the
  # picture, name, designer and action bar on a phone's first screen, the
  # column beside the picture on a laptop as the page scrolls; Like, Save,
  # Share, Comment, I built it and More named with their counts, never 0;
  # Share's link and toast, and the share sheet where there is one; Save the
  # card's, its panel Saved first (lists2a); More's embed code; More by and Similar only
  # with three cards. Signed in, the API answered by the stand-in.
  [model_page]="tools/web/model_page_flow.mjs --url=$P --out=$S/${TAG}_model_page"
  # What a person's browser shows first (personfixC, uxaudit12 #6, #8, #9),
  # launched as a person's (navigator.webdriver false) on a European clock:
  # the counting question at the page's top in a room held from the first
  # frame, covering nothing and moving nothing, its × later for the visit;
  # a model's picture never swapped for the 3D by itself; the home's loop in
  # the computer's light or dark. This tree's web/ and api/ on the design
  # stand-in, so nothing reaches a database (no $P).
  [personfirst]="tools/web/personfirst_flow.mjs --out=$S/${TAG}_personfirst"
  # The embed in 3D (docs/SOCIAL.md section 7, item 4): /m/<id>/embed in a
  # blog's page, the deployment's first model; nothing of the 3D view until
  # View in 3D, then the model in the frame, full screen, the app a tab of
  # its own; on a phone the blog scrolls until the model is taken hold of,
  # and a model past the phone's budget asks first. Signed out, reads only.
  [embed]="tools/web/embed_flow.mjs --url=$P --out=$S/${TAG}_embed"
  # The model turns in its link's preview (unit turntable): a throwaway
  # designer's first visit to its page records its clip (/m/<id>.mp4, or
  # .webm where Chromium cannot record MP4), 4 s or less, at most 1.5 MB,
  # a seamless loop; Discordbot, Slackbot and Twitterbot get og:video and a
  # twitter:card player, and the clip with 200; the embed with ?autoplay=1
  # plays it muted with Pause and Play, at 390, 768 and 1280, light and
  # dark; the clip's refusals; unpublished, its file gone from storage.
  [turntable]="tools/web/turntable_flow.mjs --url=$P --out=$S/${TAG}_turntable"
  # In your room (APP_UX5 #13, arview), the deployment's first model: not
  # offered on a computer; on an Android phone (a WebXR stub), an iPhone (a
  # Quick Look stub) and an iPad offered, nothing of it asked before the
  # tap, then the model shown, its GLB byte for byte web/glb.js's of the
  # store's geometry, under 32 MB; the session asked for, the USDZ handed
  # over; a plan over the size refused before a shape. Signed out, reads only.
  [arview]="tools/web/arview_flow.mjs --url=$P --out=$S/${TAG}_arview"
  # A model's steps on a page of their own (pagesteps): the gallery's first
  # model at /m/<id>/steps, 390 and 1280, light and dark: step 1 in 3D with
  # nothing of the studio fetched; Next, Back, the keys, the bar and a swipe
  # each show the step they say, with the parts the server says it adds;
  # the step kept and in the link; Print a page a step; /de in German.
  [pagesteps]="tools/web/pagesteps_flow.mjs --url=$P --out=$S/${TAG}_pagesteps"
  # The LDraw library on the site (library333): /library at 390 and 1400 px,
  # light and dark, the whole shelf with every card's cover, number and
  # modeller; found by a set's number, 10179, and by a theme's pill; the
  # Millennium Falcon's page from its card, its cover, its modeller credited
  # with LDraw's page and CC BY 2.0, its facts, its parts with our pictures,
  # Share; and Open in Brickworks opening 106-1 in the app. The store's own
  # index and files: no account, no database.
  [library_site]="tools/web/library_site_flow.mjs --url=$P --out=$S/${TAG}_library_site"
  # The gallery one page to browse (browse, 2026-11-02): Top, New, Builds,
  # Lists and Sets each switched in place, no new document, the
  # address and the marked tab its own, the same header, search and grid,
  # and each tab's first cards the API's; Back to the tab and where it was
  # scrolled, Forward again; the search kept from tab to tab; each tab's
  # address reloaded; /library (?theme=Town), /builds, /gallery-lists (and
  # /collections by its 301) and /de/library each 200 with canonical and hreflang on the right tab; the
  # tab row whole at 390 and 1280, en and de.
  [browse]="tools/web/browse_flow.mjs --url=$P --out=$S/${TAG}_browse"
  # The site's one pager (web/pager.js, site357) on the LDraw library and a
  # person's models: the count and numbered links, Show more from the
  # keyboard to the first new card, a press kept while its page is on its
  # way (#81), ?page=3 opened afresh with Show earlier, Back to the same
  # pages and card, and the pager's fit at 390. The live database's lists.
  [paging]="tools/web/paging_flow.mjs --url=$P --out=$S/${TAG}_paging"
  # Every set in the catalogue a page (sets364, api/_sets.js): /library's
  # whole catalogue found by number and filtered (3D, theme and year); a set
  # with no model (10497-1) with its picture drawn from its parts, its parts
  # list with our pictures, its weight and first paint; one with a model
  # (10179-1) and that model's page linking back; Parts you own for a
  # throwaway account with three of its lots, and its wanted list; Open its
  # parts in Brickworks landing in the app's bin; and the sets' sitemaps.
  [sets_flow]="tools/web/sets_flow.mjs --url=$P --out=$S/${TAG}_sets_flow"
  # The download page (dlpage, 2026-12-19), read by ten browsers (Windows,
  # Macs with Apple silicon and Intel, Safari, Linux, Linux on Arm, a
  # Chromebook, an iPhone, an iPad, Android) against the deployment's own
  # /releases.json: each offered system's one button its own file, any other
  # the studio and why, every system's card, no file of a system not
  # offered, every link answering.
  [download]="tools/web/download_check.mjs --url=$P/download"
  # Every page of the site, in its four languages, and every script each
  # loads: no link, button or script offering an installer, the releases
  # repository's files or /releases.json, nothing saying Download to the
  # desktop app's page; and /download in each language saying it is coming
  # soon with Open Brickworks into the app. Reads only.
  [coming_soon]="tools/web/coming_soon_check.mjs --url=$P"
  # Plans, coming soon (web/plans.html, supabase/plan_interest.sql): the page
  # at 390 and 1400, light and dark; its form refusing a bad address, then a
  # Resend test address's entry kept, sent again and changed, not added, and
  # taken off; read in the table with the secret key, and forgotten at the
  # end. No account is made. Fails until plan_interest.sql is applied.
  [plans]="tools/web/plans_flow.mjs --url=$P --out=$S/${TAG}_plans"
  # Paying for Pro (docs/PLANS.md U3): on a deployment with plans off, as
  # every release's is, that none of it answers or shows (no Plan row on
  # /settings, nothing asked of plans, each POST the interest form's). On a
  # unit's preview deployed with tools/deploy.sh --unit --billing-stand-in,
  # the step before Checkout and Checkout, the portal and the webhook. A
  # throwaway account, closed at the end.
  [billing]="tools/web/billing_flow.mjs --url=$P --out=$S/${TAG}_billing"
  # local only: billing_real_test.mjs. It pays for Pro with Stripe's test
  # card on a unit's preview from tools/deploy.sh --unit --billing-test,
  # against Admission's real test mode (docs/PLANS.md 8.1); every release's
  # preview has plans off, so it has nothing to buy there.
  # local only: webhook_replay.mjs. Admission's webhook, signed by its own
  # code, into such a preview, which Admission's deliveries cannot reach.
  # The beta (api/_beta.js, supabase/beta.sql): on a deployment with the
  # beta off, as every release's is, /beta says Coming soon with no way in
  # and no count and the API refuses an application. On a unit's preview
  # from tools/deploy.sh --unit --billing-stand-in --beta-open: signed out,
  # Sign up and join opens the sign-in; a throwaway's hub at 390 and its
  # application sent as the API takes it; the owner's queue shows its
  # signals and approves it, the next spot and its month given in
  # Admission's test mode; the emails kept (delivered where there is a mail
  # key); a decline; two approvals at once at 99 given make one spot 100;
  # deleting the account erases its application. The checks' own pool of
  # spots, never the 100. Throwaway accounts, deleted after.
  [beta]="tools/web/beta_flow.mjs --url=$P --out=$S/${TAG}_beta"
  # The beta's bar and homepage (betahome, web/betabar.js, web/landing.js):
  # with the beta off, as every release's is, no bar on any page and no
  # Open beta on the homepage, and the bar's script not asked for again;
  # open (a unit's --beta-open), signed out, the bar on every page at 390
  # and 1280, hidden for a day by its x, Join opening the hub's way in beside
  # the terms, Report a bug its dialog, the homepage's Sign up and join and
  # /beta's hub. Reads only.
  [betahome]="tools/web/betahome_flow.mjs --url=$P --out=$S/${TAG}_betahome"
  # One name and one yellow button for the studio (onecta, 2026-12-06): on
  # the home, the gallery, Talk, the docs and the German home, at 390 and
  # 1280 in both themes, signed out, no screen shows two yellow buttons,
  # the header's way in says Open the studio in the page's language and no
  # link names the studio another way. A model's page and a profile are the
  # stand-in's alone (local), as is the beta bar's place (previews have
  # the beta off). Reads only.
  [primary]="tools/web/primary_flow.mjs --url=$P --out=$S/${TAG}_primary"
  # local only: betajoin_flow.mjs. Joining the beta as a step of signing
  # up (the welcome, Settings' Beta row, the owner's list) needs
  # supabase/beta_join.sql, which no preview has until the lead applies it,
  # so it runs against tools/web/relay_server.mjs --hold=feedback with the
  # beta open (its head). On a preview, beta (above) checks joining and
  # leaving: refused off, never money open, 503 before the file.
  # Feedback (beta374): the /feedback page, the footer's and the account
  # menu's Send feedback, the dialog on the site at 390 and 1280 (a picture
  # chosen, removed and chosen again) and in the app (Help, Send
  # feedback…), the edge's refusals, the settings page and the beta hub;
  # before supabase/feedback.sql each send is answered "not open here yet",
  # after it each is kept and listed. The inbox is checked only as refused:
  # its own run is local, with a throwaway owner (the flow's head).
  # Throwaway accounts, deleted after.
  [feedback]="tools/web/feedback_flow.mjs --url=$P --out=$S/${TAG}_feedback"
  # Share a model you made (bringyours): /share-model and the gallery's
  # Share yours. Files that are no model refused in words with nothing sent,
  # an LDD file's one tap to the app, four BrickLink Studio files read in
  # the page; a 353-part .mpd at 1280 (60 s) and its Studio .io at 390
  # (120 s) chosen to their own pages with one tap, each with the server's
  # count, the file's steps, version 1 and its three pictures; signed out
  # asked to sign in, under 13 refused, nothing kept. Throwaway accounts,
  # deleted after with what they shared.
  [share_model]="tools/web/share_model_flow.mjs --url=$P --out=$S/${TAG}_share_model"
  # Report a bug (bugreport): window.brickworksReportBug over the page at 390
  # and 1280, the page's picture drawn, a box marked on it and found in the
  # kept picture where it was drawn (within 2 px), Your reports listing each
  # with its number, Escape and Cancel sending nothing; the app's top bar's
  # Report a bug with the beta open (tools/deploy.sh --unit --beta-open), and
  # none with it shut, as every release's preview has it. A throwaway, deleted.
  [bugreport]="tools/web/bugreport_flow.mjs --url=$P --out=$S/${TAG}_bugreport"
  [tabs]="tools/web/tabs_flow.mjs --url=$P/app --out=$S/${TAG}_tabs"
  # A window's own tabs (documents step 5, docedit7): the strip's + twice and
  # × three ways pressed by the pointer (a phone: its sheet's New and ×, by a
  # finger; tabfix), three models opened at
  # 1280, 1024 and 390, the first dragged past the last, a changed one closed
  # by × and Cancel, the middle button and Don't save, Close tab and Save, each
  # answer proven by its file's SHA-256, Reopen closed tab, and a reload that
  # finds the same tabs, order, tab shown and cameras. The pool's account.
  [doctabs]="tools/web/doctabs_flow.mjs --url=$P/app --out=$S/${TAG}_doctabs"
  # Two chats, two tabs: the relay's rules alone, then the app in two tabs.
  [tabpair_probe]="tools/web/tabpair_probe.mjs --url=$P"
  [tabpair]="tools/web/tabpair_flow.mjs --url=$P/app --out=$S/${TAG}_tabpair"
  # Build together (docs/TOGETHER.md): the server's half from three accounts
  # in seconds (numbering, refusals, the time a change takes), then two
  # browsers and the desktop app in one session: joined by the link, 50
  # edits interleaved and byte-identical after, each undo its own, a
  # stranger refused, the owner ending it. Needs supabase/together.sql.
  # And B8: the pointer within 1 s at p95, Follow, the selection in the
  # owner's colour off the page's pixels, a comment pinned and resolved in
  # one click (none of it sent to the person under 13) and kept in a shared
  # link's file, a reload and a closed page with changes on their way, the
  # owner's page reloaded ending nothing; then a session on a model sent in
  # parts, which needs supabase/together_big.sql (refused without it, and
  # said so: "the API's database needs supabase/together_big.sql").
  [together_probe]="tools/web/together_probe.mjs --url=$P"
  [together]="tools/web/together_flow.mjs --url=$P --out=$S/${TAG}_together"
  # A Build together link's own page (invitepage): signed out at 390 and 1280
  # in both themes, whose build of what with Join the build, the model in 3D;
  # its no-store, noindex and no-referrer; Join into the studio's way in
  # naming the inviter and the build, signed in by the code and in the
  # session with every part; removed, under 13, made up and ended said so.
  # And strangers with no account (togetherguest, 3g): at 1280 and 390 a name
  # typed, a part put down by hand and named as theirs in the owner's own
  # studio, timed; one taken out, their part taken away, refused back; the
  # link off and on. With together's: needs supabase/togetherguest.sql.
  [invite]="tools/web/invite_flow.mjs --url=$P --out=$S/${TAG}_invite"
  # local only: guest_attack.mjs. The attacks on joining by name alone (forged passes, a guest's words, past each rate limit, a removed guest back) over a local relay's own wire, where x-forwarded-for can be set per request: a deployment's is Vercel's, so its per-address limit would spend the box's one address for every other check; tests/test_together_guest.py holds the same on every merge.
  # pointat (APP_UX8 #17): a part pointed out by Alt+W in a room of two
  # tabs, drawn in the other within 500 ms (p95 of 20) with the pointer's
  # name, gone after 5 s or on the pointer's Esc, put away by the other's
  # Esc there alone; the owner's Claude pointing in one call.
  [pointat]="tools/web/pointat_flow.mjs --url=$P --out=$S/${TAG}_pointat"
  # A build party (APP_UX5 buildparty): two phones on one shared link and
  # no account, joined by a code in 2 taps each, the car dealt in two (all
  # 61 parts once), a part done on either on the other within 2 s, a phone
  # leaving and joining again in its place, the joining step on both. Its
  # tables are together.sql's.
  [buildparty]="tools/web/buildparty_flow.mjs --url=$P --out=$S/${TAG}_buildparty"
  # local only: typed_flow.mjs. A number typed with a part in hand, in the
  # web build (hand371): it runs against tools/web/serve.py's local build,
  # as its header says, and has no way past a preview's protection yet.
  # src/dev/typed_moves_probe.gd holds the same on desktop.
  # local only: bin_tiles_flow.mjs. The parts bin's tiles drawn and named
  # from their first frame, as the bin opens and after a search, on a slow network: it needs
  # tools/web/serve.py --parts to serve each part late, which a deployment
  # does not (parts.md, previews). bin_names_probe holds the same on desktop.
  # local only: together_timing.mjs. A measure with no verdict: where the
  # time of a change goes, stage by stage, as the model grows richer; the
  # flow above holds the bar (docs/TOGETHER.md).
  # The tab strip's + and × pressed by the pointer where they are drawn
  # (tabfix): + twice from an untouched model, each a new empty tab beside it,
  # shown (Untitled, Untitled 2), the first model kept, every tab's words on
  # one line in the pixels right after; × on the tab shown, another, the last; at
  # 1280 and 1440, and as a returning visitor whose settings file says
  # doc_tabs=false (rel-m396/m397's). The pool's account.
  [newtab]="tools/web/newtab_flow.mjs --url=$P/app --out=$S/${TAG}_newtab"
  # Build your first model as a stranger meets it (uxfixR, uxaudit8 #1): a
  # first visit to /app?start signed out at 1024 light and 1440 dark, the
  # welcome's first door, each part put down on the glow's middle where the
  # app says it is drawn (brickworksState.guide), and within 10 s the card
  # says the next part beside its glow. Every other flow pressed its Skip.
  [first_build]="tools/web/first_build_flow.mjs --url=$P $B --out=$S/${TAG}_first_build"
  # A person's start (nullfn, 2026-12-12): Welcome back comes up and the
  # late code is not waited for (Main._start_wanted, _start_needs_code),
  # signed out and as a returning beta tester with kept models; then an
  # engine trap's screen, its report and Start without reopening your last
  # model. rel-m463 stopped on the owner's loading screen in a start no check
  # made: the app read navigator.webdriver. Since personmode every flow's
  # browser is a person's (tools/web/browser.mjs), and a flow about something
  # else asks for the quiet start by name (launch({ quiet: true }),
  # ?check=quiet). In STANDARD_CHECKS. Its part 4 (restoretrap, 2026-12-23):
  # tabs written by the build before (this preview's /b/<kept[0]>/), one a
  # model with parts of its own, then a site page's Open the studio onto this
  # build: the owner's start trapped there, the late code refused inside the
  # engine's start.
  [personstart]="tools/web/personstart_flow.mjs --url=$P $B --out=$S/${TAG}_personstart"
  # Its signed-out part on brickworks.diy after a ship (ship.sh): no account.
  # --live of its own: it is only ever run there (tools/web/live_guard.mjs).
  [personstart_live]="tools/web/personstart_flow.mjs --url=$P $B --parts=1 --live --out=$S/${TAG}_personstart_live"
  # Copied in one tab, pasted in another: the newest copy in any of the
  # site's tabs, kept in its localStorage (EditVerbs.SHARED_COPY, appwalk).
  [tabpaste]="tools/web/tabpaste_flow.mjs --url=$P/app --out=$S/${TAG}_tabpaste"
  # File > Library…: an LDraw set and a community model each opened in a tab
  # of its own, the first tab untouched; the library and the gallery played
  # from tests/fixtures/library by Playwright's route (src/ui/library_dialog.gd).
  [library]="tools/web/library_flow.mjs --url=$P/app --out=$S/${TAG}_library"
  # A set's ?library= typed into a tab with work not saved asks first; and the
  # Boutique Hotel (3,164 parts) from the deployment's store, timed from its
  # tab's start to a first picture and fully open (walk180 A8).
  [library_tab]="tools/web/library_tab_flow.mjs --url=$P/app $B --out=$S/${TAG}_library_tab"
  # My collection in a real browser: a throwaway account imports a parts
  # export, adds a set, reads what is short and ranks what it can build;
  # the account and its collection are deleted after (tools/web/collection_flow.mjs).
  [collection]="tools/web/collection_flow.mjs --url=$P/app --out=$S/${TAG}_collection"
  # local only: tabwalk_flow.mjs. Real Claude Code sessions on the
  # subscription build in two tabs at once: about 15 minutes and the plan's
  # quota a run, and Claude's answers vary, so a release cannot wait on it.
  # tabpair above holds the same rules with scripted chats. Run it by hand
  # after a change to the relay's tabs or the connector (its header says how).
  # local only: relay_timing.mjs. A measure with no verdict: what a call
  # through the relay costs when the tab answers at once, median and p90
  # (relay338). It runs against a preview too; run it after a change to
  # the relay's queue (its header says how).
  # local only: framefetch_flow.mjs. How long a send waits in the tab before
  # it leaves, Together's, the relay's and a tool's own, with every frame
  # 250 ms longer: it reads the server's time of arrival from a local relay
  # run with --arrivals, which a deployment has not. Run it after a change to
  # how the app sends (PageFetch) or to the checks' routes (page_routes.mjs).
  [people]="tools/web/people_flow.mjs --url=$P --out=$S/${TAG}_people"
  # A person's page (/u/<handle>, docs/SOCIAL.md U5): a throwaway designer
  # lists two models and chooses links, a banner and pins (op=showcase, its
  # refusals whether or not supabase/profile_shows.sql is applied, "not open
  # yet" until it is); her page at 390 and 1280, light and dark, signed out
  # and in: avatar, numbers with no count of none, links ugc nofollow,
  # pins, tabs; what she earned as she lists, is Tested, posts a build and
  # is built ten times (levels once supabase/achievements.sql is applied,
  # which the answer says). The account deleted after, and its row of
  # profile_shows.
  [profile]="tools/web/profile_flow.mjs --url=$P --out=$S/${TAG}_profile"
  # People and lists in search (seo2, docs/SOCIAL.md rank 9): every /u/ and
  # /c/ page the sitemap lists, in four languages, each tab and next page,
  # carries one ProfilePage (a Person, its numbers as the page shows them)
  # or CollectionPage (hasPart, a card each), read against schema.org's own
  # vocabulary; the Person's image answers and robots.txt lets a crawler
  # fetch every address in it. Read-only, about 20 s.
  [seo]="tools/web/seo_check.mjs --url=$P"
  # Your account as your profile (docs/SOCIAL.md U6): a throwaway Ada who
  # set all the old account page could (her name, words, links, banner and
  # pins, a favourite, a collection, her emails, whom she follows shown)
  # finds it on /profile, her page's head and tabs, and in Edit profile; a
  # name changed there shows with no reload and nothing else changes;
  # Saved, Sets and Insights; /settings has every row with her choices;
  # Bea with no profile makes one in two fields; Ada deletes her account
  # from Settings and every row of hers goes. 390 and 1280 px, light and
  # dark, signed in and out; the throwaway accounts deleted after.
  [account_page]="tools/web/account_page_flow.mjs --url=$P --out=$S/${TAG}_account_page"
  # Your own picture as your avatar, and your likes on your profile
  # (docs/SOCIAL.md D11, U5, U6; supabase/avatars.sql): throwaway Ada and
  # Bob. Before the file, every avatar the tile, Edit profile offering no
  # picture, and a picture or Likes "not open yet"; once applied, Ada crops
  # a picture to a circle in Edit profile and it is on her page, her card,
  # her model, her comment, Bob's feed and her header; the refusals; her
  # Likes tab shown and hidden from Settings; the owner takes it out on
  # /admin; she takes another off herself; deleting her account deletes its
  # file. 390 and 1280 px, light and dark; the accounts deleted after.
  [avatar]="tools/web/avatar_flow.mjs --url=$P --out=$S/${TAG}_avatar"
  # A minifig of your own as your avatar (avatarkit, 2026-11-23): throwaway
  # Ada's profile and comment show the minifig made from her handle, and
  # ?op=avatar&handle= the same as a JPEG; Make a minifig opens on it, her
  # picks, Surprise me, a hat hiding the hair colour, Save keeping a PNG
  # with its recipe; her profile, a reload and her comment show it; a
  # picture of her own instead, removed: her handle's minifig again. 1280
  # dark, the maker at 390 light; the account deleted after.
  [minifig]="tools/web/minifig_flow.mjs --url=$P --out=$S/${TAG}_minifig"
  # Hair of your own (sitehair, 2026-11-25): throwaway Ada makes a mould in
  # the studio at /app and her account has it; Bo cannot list, read, wear or
  # reach it; hostile moulds refused in words; she wears it in the site's
  # maker, its text read once and then from the browser's cache; her
  # profile, comment and page show it at 1280 and 390, no view reading a
  # mould and the second from the CDN; both accounts deleted after.
  [sitehair]="tools/web/sitehair_flow.mjs --url=$P --out=$S/${TAG}_sitehair"
  [moderation]="tools/web/moderation_flow.mjs --url=$P --out=$S/${TAG}_moderation"
  # The owner's console (/admin, console1, docs/ADMIN.md): every op it
  # added refused signed out (401) and to anybody else (404); as the owner
  # (MASTER_EMAIL's session minted, never its sign-in), on the checks' own
  # (?tests=1): the Overview; a throwaway's model taken out from In the
  # gallery and its report let go; the account found in People, taken out
  # from its panel and let back in; three applications approved (not with
  # billing test), waitlisted and declined; the beta's switch turned off on
  # this deployment alone (its /beta and API follow, brickworks.diy's as it
  # was) and open again; every act in the audit log; /beta-admin landing
  # on the Beta; each section at 390 and 1280, light and dark. Throwaway
  # accounts, deleted after; the switch and the checks' pool put back.
  [console]="tools/web/console_flow.mjs --url=$P --out=$S/${TAG}_console"
  # The console's part B (console2, docs/ADMIN.md): plans, mail, connector
  # and site refused signed out (401) and to anybody else (404), and
  # Resend's op an unsigned event; playing Resend with this deployment's
  # secret, a code delivered and a beta mail bounced at resend.dev shown in
  # Mail with why, another product's let go; a throwaway's tab and Claude
  # (OAuth) and a conversation's two calls in Connector and its panel, from
  # People too; Site's live release, crons, releases and Supabase health;
  # Plans off where billing is; each at 390 and 1280, light and dark.
  # Read only; the throwaways deleted after.
  [console2]="tools/web/console2_flow.mjs --url=$P --out=$S/${TAG}_console2"
  # The console's part C (console3, docs/ADMIN.md): every op it added
  # refused signed out (401) and to anybody else (404); a throwaway's
  # report in Moderation's one queue; Challenges' previews and a panel;
  # Data's and Switches' rows with no secret's value in them; Find; Run now
  # on the front's choice and its run written down; the notice set on this
  # deployment (never brickworks.diy), seen signed out in English and German
  # and cleared; an export downloaded, a throwaway signed out everywhere and
  # another deleted by its address typed again, found in the audit; each at
  # 390 and 1280, light and dark. Throwaways deleted after.
  [console3]="tools/web/console3_flow.mjs --url=$P --out=$S/${TAG}_console3"
  # The owner's announcements (announce, docs/ANNOUNCE.md), in the checks'
  # pool: only throwaways at resend.dev are reached, nobody is mailed, and
  # each deployment counts its own. Every op refused signed out (401) and to
  # anybody else (404). Before supabase/announce.sql: the section says so and
  # Settings hides news. After it: news chosen in Settings; one written for a
  # throwaway by handle, its preview and reach; Enter twice on Send now sends
  # once; her avatar counts it, her Notifications show it, read and clicked;
  # edited; a scheduled one changed is a draft; over the day's most refused
  # in words; withdrawn; the notice with an end hidden by her everywhere;
  # Write and Sent at 1280, 390 and 430x932, light and dark, every control
  # named. Throwaways deleted after.
  [announce]="tools/web/announce_flow.mjs --url=$P --out=$S/${TAG}_announce"
  # The social desk (socialdesk, docs/SOCIAL_DESK.md), in the checks' pool
  # (?tests=1), whose Reddit is the stand-in: never reddit.com. Every op
  # refused signed out (401) and to anybody else (404). Before
  # supabase/social.sql is applied: the section says so, writes answer 503,
  # and Accounts still says what each network needs and costs. After it:
  # connect through the stand-in's consent (no code left in the address);
  # the inbox's replies, mentions and messages, newest first, filtered, one
  # marked read; a reply sent from it; a post with its community's rules,
  # its draft tagged and nothing sent by keeping it, its words changed
  # behind the open sheet refused, then sent as shown; Schedule and
  # Unschedule; one due a minute later sent by the cron's call (CRON_SECRET);
  # its score in Sent and Details; a visit by its tagged link counted once
  # and the tags gone from the address; Disconnect; a post by hand (Reddit's
  # page offered, never opened); each tab at 390 and 1280, light and dark;
  # no token in any answer, page or storage. The pool emptied after.
  [socialdesk]="tools/web/socialdesk_flow.mjs --url=$P --out=$S/${TAG}_socialdesk"
  # The counter and /admin › Analytics (insights, docs/ANALYTICS.md): the
  # read 401 signed out and 404 to anybody else; nothing sent or started
  # with Do Not Track, GPC, after No or in a driven browser not asking;
  # a tagged visit's beacons with no address, IP or page text; the ask in
  # German at 430x932, Yes and No; off in Settings; the server's own drop
  # of GPC and DNT; the studio's beacon; once supabase/analytics.sql is
  # applied, this run's rows in the read; each tab at 390 and 1280, light
  # and dark. Never on brickworks.diy; the throwaway deleted after.
  [insights]="tools/web/insights_flow.mjs --url=$P --out=$S/${TAG}_insights"
  # Claude in the console (adminclaude, docs/ADMIN_CLAUDE.md), in the checks'
  # pool (?tests=1), whose Anthropic and Reddit are stand-ins: no real key is
  # spent and neither is reached. Every claude op refused signed out (401)
  # and to anybody else (404), in both pools. Before supabase/admin_claude.sql
  # is applied: Settings and the panel say so, a key and a question answer
  # 503, the panel open beside Social at 1280 and over it from its toggle at
  # 390. After it: keys refused with words and the stand-in's kept as
  # sk-ant-…AAAA; models, effort, cap; Enter twice asks once; Suggest a post,
  # a hostile reply at most a draft, Suggest a reply, Improve, Overview; a
  # refusal, a 429 and the cap said; by keyboard and name at 390 and 1280,
  # light and dark; Forget key; the key in no answer, page or log. Run alone:
  # it empties the checks' pool of the desk as socialdesk does.
  [adminclaude]="tools/web/adminclaude_flow.mjs --url=$P --out=$S/${TAG}_adminclaude"
  # /admin › Notifications (ownernotify, docs/OWNER_NOTIFY.md), in the
  # checks' own pool, whose mail goes only to Resend's test inbox; it refuses
  # brickworks.diy. Each op 401 signed out and 404 to anybody else, the
  # cron's op 401 without its secret, a one-click link 404 unsigned. Before
  # supabase/owner_notify.sql the section says so and a change answers 503.
  # After it: each kind off and on, to the digest and back, a threshold kept
  # and a wrong one refused; quiet hours, the digest's time, the time zone
  # and the cap kept; Pause all; Send a test and a kind's test; another
  # address by its code, a wrong code refused, back to the account's own;
  # Check now; Sent and Read it; both tabs at 1280 and 430, light and dark.
  # The pool's settings put back after.
  [ownernotify]="tools/web/ownernotify_flow.mjs --url=$P --out=$S/${TAG}_ownernotify"
  [reload]="tools/web/reload_flow.mjs --url=$P/app $B --out=$S/${TAG}_reload"
  [keep]="tools/web/keep_flow.mjs --url=$P/app $B --out=$S/${TAG}_keep"
  # A guest's one ask to keep their build (keepA, uxaudit15 #1): a blank start,
  # 16 parts with pauses at 1440 and 390 by touch, the ask a 28 px pill in the
  # top bar above the model, still offered 3 s and 6 s on (a phone's "Saved"
  # covered it), pressed to the keep door, put away by its Not now. No account.
  [keep_ask]="tools/web/keep_ask_flow.mjs --url=$P/app $B --out=$S/${TAG}_keep_ask"
  # A signed-in person's models kept with their account (supabase/account_models.sql):
  # saved in one browser and opened from File, Open in a fresh one with the
  # same parts; two saves of one version both kept ("Cloud House 2"), one
  # made offline; renamed and deleted from File, Open in one browser and so
  # in the other, a change made there while it was deleted kept, and Undo
  # (account_models_delete.sql); an account near and at its limit saying
  # so after a save, with Delete old models; saved signed out with nothing
  # sent, and Save on an unnamed model asking its name; then the throwaway
  # accounts deleted, and their rows with them.
  [cloud_library]="tools/web/cloud_library_flow.mjs --url=$P/app $B --out=$S/${TAG}_cloud_library"
  # Signing in as a person does: a first visit's sign-in screen, an emailed
  # code typed (minted, sent nowhere), a reload still signed in, Account
  # saying who, the admin page refused, and Sign out; a throwaway account,
  # deleted as a person deletes it: its model's clip gone from storage, and
  # its list shared by a link gone, the link a 404 (lists2a).
  [account]="tools/web/account_flow.mjs --url=$P/app --out=$S/${TAG}_account"
  [decor]="tools/web/decor_flow.mjs --url=$P/app --out=$S/${TAG}_decor"
  [model_view]="tools/web/model_view_check.mjs --url=$P/app --out=$S/${TAG}_model_view"
  [in_view]="tools/web/in_view_flow.mjs --url=$P/app --out=$S/${TAG}_in_view"
  # ext-apps' basic-host, built: BW_APP_HOST names its examples/basic-host.
  # The host is kept in the main checkout (bench/data, git-ignored); a
  # session's shell that set BW_APP_HOST did not outlive it, and the check
  # ran with no host at all (2026-10-19).
  [app_host]="tools/web/app_host_check.mjs --url=$P/app --host=${BW_APP_HOST:-$R/bench/data/ext-apps-host/basic-host} --out=$S/${TAG}_app_host"
  [focus]="tools/web/focus_check.mjs --url=$P/app $B --out=$S/${TAG}_focus"
  # The app's own menu (brand373): the mark at the menu bar's far left, at
  # 1280 and a phone's width, in its colours; its rows; About from it; and
  # Back to brickworks.diy leaving the app for the site's home page.
  [app_menu]="tools/web/app_menu_flow.mjs --url=$P/app $B --out=$S/${TAG}_app_menu"
  # Every submenu of File, Edit and View under the pointer (menufix): open
  # once rested on, kept open on a straight and a slanted way into it, its
  # third row lit; Open recent with 50 saved models opens one.
  [submenu]="tools/web/submenu_flow.mjs --url=$P/app $B --saves=50 --out=$S/${TAG}_submenu"
  # Find a command by keys alone (appux371 A9): Ctrl+/, "ren", Return opens
  # Render; Render first when opened again; Mirror with nothing selected
  # says why and runs nothing; Escape puts it away.
  [palette]="tools/web/palette_flow.mjs --url=$P/app $B --out=$S/${TAG}_palette"
  # A key of one's own (appux A11): F1, "paint", the Paint tool's key
  # clicked and Shift-B pressed; Shift-B takes the Paint tool, and still
  # does after the page is loaded again.
  [keys]="tools/web/keys_flow.mjs --url=$P/app $B --out=$S/${TAG}_keys"
  # Colours on keys (APP_UX2 keys3): the model selected, Shift-2 paints it
  # favourite 2 in one key and one Ctrl+Z takes it back; Ctrl-Shift-1 the
  # model's most used colour.
  [colour_keys]="tools/web/colour_keys_flow.mjs --url=$P/app $B --out=$S/${TAG}_colour_keys"
  [list_changed]="tools/web/list_changed_check.mjs --url=$P $B"
  [noai]="tools/web/noai_flow.mjs --url=$P/app --relay $B --out=$S/${TAG}_noai"
  # A person's own key on the web (keysafe): pasted, checked against a stub
  # Anthropic, sent nowhere else, kept scrambled in the site's storage,
  # forgotten whole, kept nowhere for a visit; the app's and the site's
  # policies run no script from elsewhere and refuse nothing while it runs.
  [keysafe]="tools/web/key_leak_flow.mjs --url=$P/app --out=$S/${TAG}_keysafe"
  [oauth]="tools/web/oauth_flow.mjs --url=$P/app $B"
  # An app directory's reviewer signing in (/review, docs/directory/
  # claude.md): a throwaway review account's password, another address and
  # a wrong password refused, the session kept where the app and Claude's
  # sign-in read it, Sign out; at 1280 and 390. The account deleted after.
  [review]="tools/web/review_flow.mjs --url=$P --out=$S/${TAG}_review"
  # ChatGPT connecting, stood in for (docs/PROVIDERS.md P1): discovery, its
  # real client document named on the sign-in page and its code refused
  # without its signature; a client holding its own key signs in with a
  # signed assertion, lists the tools in the form OpenAI takes, and calls
  # one into a throwaway account's tab; Claude's list as before. The page
  # at 390 and 1280, light and dark, in a browser. The account deleted after.
  [chatgpt]="tools/web/chatgpt_flow.mjs --url=$P $B --out=$S/${TAG}_chatgpt"
  # local only: signup_check.mjs. It asks the Supabase project, not a
  # deployment, whether anybody can make an account without the code:
  # public sign-up off, confirmation on (account.md). canary below holds
  # the same settings by behaviour on every preview.
  # The daily sign-in canary (api/_canary.js), from here and as the
  # deployment's own run (/api/otp/canary, with CRON_SECRET): a public
  # sign-up refused, an unconfirmed address signing in by no way, a new
  # address signing in by a code api/otp.js made and enrolling no second
  # factor; the run recorded. Throwaway accounts at Resend test addresses,
  # deleted and checked gone.
  [canary]="tools/web/canary_check.mjs --url=$P --route"
  [technic]="tools/web/technic_flow.mjs --url=$P/app $B --out=$S/${TAG}_technic"
  [assembly]="tools/web/assembly_flow.mjs --url=$P/app $B --out=$S/${TAG}_assembly_web"
  [sections]="tools/web/sections_flow.mjs --url=$P/app $B --out=$S/${TAG}_sections_web"
  [placing]="tools/web/placing_flow.mjs --url=$P/app $B --out=$S/${TAG}_placing_web"
  # The Wall and Roof tools by the mouse at 1280 (wallroof): a 16 x 12
  # two-storey house, a door, four windows and a roof in nine actions.
  [house]="tools/web/house_flow.mjs --url=$P/app $B --out=$S/${TAG}_house_web"
  # The parts bin's Techniques and its camera, at 1280 and on a phone at
  # 390: a worked construction held whole, put down and undone, and a photo
  # of a 3001 to Brickognize, live, with Brick 2 x 4 first. Brickognize is
  # a third party, so it is not in ORDER: run when the bin changes.
  [bin]="tools/web/bin_flow.mjs --url=$P/app $B --out=$S/${TAG}_bin_web"
  # Building from a set's parts (docs/APP_UX.md B10): a set's number typed
  # into the bin's search and built from, its inventory from the
  # deployment's /sets/; a part taken and put down, its count dropping by
  # one, and Ctrl-Z giving it back. Run when the bin changes.
  [setbin]="tools/web/setbin_flow.mjs --url=$P/app $B --out=$S/${TAG}_setbin_web"
  # The app's accessibility in a browser (docs/COMPETITIVE.md item 14):
  # Settings, Interface size at 150% and 85% at 1280 and on a phone at 390,
  # every control the page is told of inside the window; and whether a
  # screen reader in the browser hears the app (Godot builds no AccessKit
  # for the web, so no: printed either way). Run when the app's interface
  # changes.
  [app_a11y]="tools/web/app_a11y_flow.mjs --url=$P/app $B --out=$S/${TAG}_app_a11y"
  # The app on a phone, built for a finger: a small house built by touch at
  # 390 x 844 and 430 x 932 (three to the point), every target 44 points or
  # more and no text under 12, the parts sheet swiped, a part's actions by a
  # held finger, two fingers turning the view.
  [phone]="tools/web/phone_flow.mjs --url=$P/app $B --out=$S/${TAG}_phone_web"
  # The app on a tablet, built for a finger: the phone's layout laid out
  # wide, a small house built by touch at 768 x 1024, 1024 x 768 and
  # 1024 x 1366 (two to the point) and each turned round after, every
  # target 44 points or more and no text under 12, the parts panel kept
  # open beside the model.
  [tablet]="tools/web/tablet_flow.mjs --url=$P/app $B --out=$S/${TAG}_tablet_web"
  # The studio on an iPhone and an Android phone, as the browser treats it
  # (phonefeel): nothing the browser takes from the finger (scroll, zoom,
  # callout, select), the keyboard brought to the studio's fields, the page
  # left and come back to with the work kept, turned on its side.
  [phonefeel]="tools/web/phonefeel_flow.mjs --url=$P/app $B --out=$S/${TAG}_phonefeel"
  # The whole studio walked by touch as a person walks it (devicewalk): a
  # set and a blank model, Simple's tray, place, Turn, Undo and a swap held,
  # Full's tap, carry, Turn and parts search, turned on its side, saved,
  # shared unlisted, its page and the gallery, on the smallest iPhone (SE,
  # 375 x 667) and an iPad on its side; each clunk counted with its picture
  # (clunks.json), an act that never came failing it. All five devices by hand.
  [devicewalk]="tools/web/devicewalk_flow.mjs --url=$P/app $B --devices=se,ipadside --bar --out=$S/${TAG}_devicewalk"
  # The phone-feel reviews' attacks (pfrev, pfrev2): work kept when the tab
  # hides, the drawing is lost, storage is full or slow; "kept" said only of
  # what the browser's storage holds.
  [pfrev]="tools/web/pfrev_flow.mjs --url=$P $B --label=${TAG} --out=$S/${TAG}_pfrev"
  [pfrev2]="tools/web/pfrev2_flow.mjs --url=$P $B --label=${TAG} --out=$S/${TAG}_pfrev2"
  # The drawing taken back (WEBGL_lose_context) with an edit not yet in the
  # autosave: the studio opens again by itself once the browser's storage
  # holds it, the same model drawn; a second loss in the tab waits on Reload
  # (reds9: rel-m420 and rel-m424's placing lost theirs to SwiftShader).
  [drawing_back]="tools/web/drawing_back_flow.mjs --url=$P $B --out=$S/${TAG}_drawing_back"
  # What a phone is told before the studio opens (phonetruth, docs/PHONE.md),
  # each in its case and in no other, at 1280 x 800, 390 x 844 (touch, three
  # to the point) and 820 x 1180 (touch): a model past the console's number
  # asks first from its page on the phone alone, its picture's 3D view
  # unasked; the number set in Switches' Phones as the owner is the one the
  # page goes by, put back after (this deployment's, never brickworks.diy's);
  # no WebGL 2 said plainly at once on all three, the engine's files let go;
  # a first visit on the phone on Fast 4G told how long it will take, and a
  # return, the computer and the tablet told nothing.
  [phonewarn]="tools/web/phonewarn_flow.mjs --url=$P/app $B --owner --out=$S/${TAG}_phonewarn_web"
  # local only: phonetruth_flow.mjs. The studio measured as phones run it
  # (phonetruth, docs/PHONE.md): WebKit as an iPhone 13 and 15 and Chromium
  # at a 4x and 6x CPU on Fast 4G beside its phone emulation, a cold visit,
  # a return, memory, frames and the largest model kept, against the live
  # site. A measure with no verdict, and an hour or more a run.
  # local only: phonewalk_flow.mjs. The walk by finger (APP_UX8, phonewalk):
  # every act of the desktop walk at 390 x 844 and 1024 x 768, by touch alone,
  # counted in taps beside the desktop's presses, and what a finger cannot do
  # named with its file. A measure with no verdict: what it cannot do is the
  # finding phonepanels and fingertools work from (--bar is their bar), and
  # its two sizes run past a check's 45 minutes.
  # A finger's drag begun on a text field scrolls the list round it, as one
  # beside the fields does: the assistant's drawer at 844 x 390 and Settings'
  # AI page at 390 x 844 at 150% (three to the point); a tap types in the
  # field, a hold then a drag leaves the list where it was.
  [field_drag]="tools/web/field_drag_flow.mjs --url=$P/app $B --out=$S/${TAG}_field_drag_web"
  # Every dialog More opens, by a finger, at 390 x 844 and 430 x 932 (three
  # to the point) and 768 x 1024 and 1024 x 768 (two): Save as typed above
  # the keyboard, a saved model renamed and deleted, a version opened, Share
  # published by link, a setting changed, Build together started, a 3D model
  # and an LDraw model exported, Find, the booklet's Save as PDF, the model
  # tree and the properties, a library set opened in its own tab, a picture
  # rendered, a minifigure built and stood on the baseplate, the rest opened
  # and closed, and last the test account signed out, each audited as
  # the phone's is (every target 44 points or more, no text under 12, nothing
  # off the screen or under the keyboard). A size a check: the four in one
  # ran past a check's 45 minutes on a loaded box.
  [dialogs]="tools/web/dialogs_flow.mjs --url=$P/app $B --sizes=390x844 --out=$S/${TAG}_dialogs_web"
  [dialogs_430]="tools/web/dialogs_flow.mjs --url=$P/app $B --sizes=430x932 --out=$S/${TAG}_dialogs_430_web"
  [dialogs_768]="tools/web/dialogs_flow.mjs --url=$P/app $B --sizes=768x1024 --out=$S/${TAG}_dialogs_768_web"
  [dialogs_1024]="tools/web/dialogs_flow.mjs --url=$P/app $B --sizes=1024x768 --out=$S/${TAG}_dialogs_1024_web"
  # local only: sitepress_flow.mjs. A press on the site's pages read in the
  # rows the counter's route would keep: it runs that route in its own
  # process over a stand-in database, which a preview's (the live project)
  # is not, and a preview's rows are the owner's read's.
  # local only: launch_flow.mjs. The console's Launch board against a relay
  # holding launch.sql (--hold=launch): it sets the server's own variables and
  # releases.json, which no deployment lets a check do, and writes notes a
  # preview would write into the live project's launch_notes.
  # local only: desktop_same.mjs. It compares a build's desktop at 1280 x 800,
  # by a mouse, with a base build's to the pixel, and a preview has no base
  # build beside it: run it on two local exports.
  [flex_skin]="tools/web/flex_skin_flow.mjs --url=$P/app $B --out=$S/${TAG}_flex_skin_web $R/vendor/omr/files/8202-1.mpd"
  # A set's carried parts drawn from LDraw's own subparts, fetched from the
  # parts bucket as it opens (tools/storage_ldraw.py must have run).
  [carried]="tools/web/carried_flow.mjs --url=$P/app $B --label=preview --out=$S/${TAG}_carried_web $R/vendor/omr/files/21321-1.mpd"
  [brickify]="tools/web/brickify_flow.mjs --url=$P/app --out=$S/${TAG}_brickify_web"
  [brickify_fox]="tools/web/brickify_flow.mjs --url=$P/app --model=tests/fixtures/brickify/fox.obj --studs=24 --least=60 --says=on.a.stand --out=$S/${TAG}_brickify_fox_web"
  # A link given over the connector, brickify url= and print_part
  # picture_url=, from Wikimedia and from sites with no CORS, fetched by the
  # site (api/_link.js); a 14 MB photograph refused in words (urlfetch).
  [link]="tools/web/link_flow.mjs --url=$P/app $B --out=$S/${TAG}_link_web"
  # Every kind of file Brickify reads (PLY, 3MF, VOX, FBX, an OBJ with a
  # picture and no .mtl) through the page's chooser, read as the desktop reads it.
  [mesh_formats]="tools/web/mesh_formats_flow.mjs --url=$P/app --out=$S/${TAG}_mesh_formats_web"
  # What a frame costs the app on a big model (75969-1, 925 parts): each press
  # of the timeline's Next and an orbit's frames held to 200 ms of the app's
  # own work, select all to 400 (cad_frames --gate). steps_flow checks what
  # a step shows, not
  # what it costs: the grab's drag handles, found twice a second, took a step
  # from 75 ms to 6.7 s and every check passed (CADTASK.md, section 6).
  [frames]="tools/web/cad_frames.mjs --url=$P/app $B --gate --arrive=300 --only=orbit,select_all,step --out=$S/${TAG}_frames_web $R/vendor/omr/files/75969-1.mpd"
  # A first visit to /app on broadband (20 Mbps, 40 ms), three cold loads in
  # browsers of their own: each file as sent (its encoding and cache header),
  # the bytes and the time until the parts bin is usable, the network and the
  # main thread apart, held to ceilings (load250: the live m167 sent 30.9 MB
  # and was usable at 28.7 s); and 3039, which comes with the parts fetched
  # after the start (index.parts.bin), taken from the bin as soon as it is
  # usable, in hand with its ghost within 6 s of the click, as a part the
  # build carries is (a part of them asked for early waits for them, 15 s
  # at most): alone, below.
  [load]="tools/web/load_check.mjs --url=$P/app $B --runs=3 --max-bytes=20 --max-interactive=28 --pick=3039 --max-pick=6 --out=$S/${TAG}_load"
  # Render's first open in a fresh browser, every frame timed: alone, below.
  [render_open]="tools/web/render_open_check.mjs --url=$P/app --out=$S/${TAG}_render_open"
  # File, Render…: Quick and Good pictures, a 24-frame turntable, Best
  # cancelled, and a crane's own motion from Animation framed on what moves
  # (docs/MOTIONS.md), each downloaded and decoded; the page's longest wait
  # held to twice the app's own: alone, below.
  [render]="tools/web/render_flow.mjs --url=$P/app $B --out=$S/${TAG}_render_web"
  # A picture lit by a photographed place: the light is not in the pack the
  # start waits for, so it is fetched from the deployment the first time,
  # and the dialog says so (webload, 2026-10-30). /app, not /app/index.html,
  # which a deployment answers 404.
  [light_render]="tools/web/light_render_flow.mjs --url=$P/app $B --out=$S/${TAG}_light_render"
  # Render's Product look under Compatibility: a black wall behind clear
  # glass and a white one behind trans red, drawn on each backdrop, each
  # picture not flat, the red glass red and the black wall dark
  # through the clear (docs/RENDERING.md, section 5b): alone, below.
  [product_render]="tools/web/product_render_flow.mjs --url=$P/app $B --out=$S/${TAG}_product_render_web"
  # Build it from a shared link on a slowed phone: each page turn timed, and
  # the first step's arrival; publishes from a throwaway account, deleted after.
  # A shared link built on a throttled phone: every step and turn timed and
  # said; until the steps are carried with the link (sharesteps, round 2),
  # the first step takes 9-12 s, so the times are said, not held to a bar.
  [share_steps]="tools/web/share_steps_flow.mjs --url=$P --publish --report-only --sizes=300,1000 --out=$S/${TAG}_share_steps"
)
ORDER="art io steps floor outline knowledge arrival idle cursor share_flow booklet booklet_edit flex_pose grab progress share_probe site design a11y keyboard theme model_page gallery download coming_soon frames load"
NAMES="${*:-$ORDER}"
# The checks that write the live database, which every preview and the
# relay share with production: each flow that makes a throwaway account and
# deletes it after (session.mjs's deleteAccount or deleteAccounts, or the
# admin API's users). Each takes a slot of the live database's lock
# (live_db_lib.sh), a release first, LIVE_DB_SLOTS (3) at once across the machine.
live() { grep -qE 'deleteAccounts?\(|auth/v1/admin/users' "${CMD[$1]%% *}" 2>/dev/null; }
. "$RELEASE_HERE/live_db_lib.sh"
# Those that hold all of it, as each reads what any run's accounts change
# (trainspeed, 2026-11-03):
# - discovery: the week's pick is one for the whole site. Its own Tower
#   ties another discovery's at 11 for the pick worked out, and the one it
#   chooses on /admin is every run's pick for as long as it holds.
# - first_steps: a first visit meets the three to five top designers by
#   Top builds over every test model, and its own Ada, with one build, must
#   be among them; a model built beside it (builds, designers, profile,
#   account_page, another first_steps) puts her out of them.
# - challenges: the test side keeps one open challenge and one year of
#   themes; it ends any other open test challenge first, and another's
#   overlapping it is refused.
# - beta, on a deployment with the beta open (a unit's --beta-open, and every
#   release's since the owner opened it on Production, 2026-11-12): one
#   test pool of 100 spots, judged by its absolute numbers. Off (its own
#   switch off, as console leaves it for a minute), it writes nothing another run reads.
# - console: turns this deployment's beta off for a minute, which every
#   beta check beside it would read, and takes a spot of the checks' pool.
# - adminclaude: empties the checks' pool of the social desk, which
#   socialdesk beside it would be reading and writing.
# - socialdesk: the checks' pool holds one stand-in account a network, and
#   a run empties the pool's desk rows before and after, so a run beside it
#   loses its account and sends: a local run's emptying did, twice, on
#   brickworks.diy (cronlive, 2026-11-18).
ALONE_DB=" discovery first_steps challenges console adminclaude socialdesk "
case " $NAMES " in
  *" beta "*)
    curl -s --max-time 20 -H "x-vercel-protection-bypass: $VERCEL_BYPASS" "$P/api/plans?op=beta" \
      | grep -q '"beta":"off"' || ALONE_DB="${ALONE_DB}beta " ;;
esac
alone() { case "$ALONE_DB" in *" $1 "*) return 0 ;; esac; return 1; }
run() {
  local name="$1" solo="${2:-}" t0 how=""
  t0=$(date +%s)
  # A name not in the map ran bare node, which exits 0 at once: technic
  # "passed" in 0 s without running (2026-10-13).
  if [ -z "${CMD[$name]:-}" ]; then echo "$name exit=127 fails=1 0s :: FAIL no such check" >> "$S/$TAG.out"; return; fi
  # Held for the check's run only, and never by what it starts: a browser
  # left behind would hold the database from every other run. Taken inside
  # heavy, once the check has its slot (live_db.sh, which also writes the
  # "left" line): taken before heavy, a check held one of the three while it
  # queued for a CPU, and at load 70 three checks queued 1 h 47 min holding
  # all three, so every other unit's gave way or waited unstarted (2026-11-22).
  local lock=()
  if live "$name"; then
    alone "$name" && how=--alone
    lock=(bash "$RELEASE_HERE/live_db.sh" ${how:+"$how"} "$TAG $name")
  fi
  # The limit is on the check, inside heavy: around heavy it counted the wait
  # for a slot, and at load 50 tabs and keep ran out queued, never run.
  # The dialogs checks use every dialog's main action at their size, about
  # 2,600 s at load 40: dialogs_1024 ran out at 2,700 (fig257, 2026-10-25).
  local limit=2700 own=""
  case "$name" in dialogs*) limit=3600 ;; esac
  # Or the check's own bound, where the caller gives one: PC_BOUNDS, a file
  # of NAME SECONDS lines (nightly.sh: twice what it took when it last
  # passed). At 2,700 s for every check, a check stuck in one of its waits
  # held a slot 40 minutes of the night (makes' 600 s for a viewer that
  # never came, firstminute's 2,378 s; nightly 2026-11-24).
  [ -n "${PC_BOUNDS:-}" ] && own=$(awk -v n="$name" '$1 == n { print $2; exit }' "$PC_BOUNDS" 2>/dev/null)
  [[ "$own" =~ ^[0-9]+$ ]] && limit=$own
  # And what is left of the caller's time (PC_DEADLINE, epoch seconds): a
  # check whose bound would end past it is not begun, and one queued for a
  # slot waits only until it would (heavy's BOX_HEAVY_WAIT), so every check
  # begun ends inside the time. The timing checks, run after the rest, have
  # theirs (PC_SOLO_DEADLINE), so the rest leave them their share.
  local wait_env=() deadline=${PC_DEADLINE:-}
  [ -n "$solo" ] && [ -n "${PC_SOLO_DEADLINE:-}" ] && deadline=$PC_SOLO_DEADLINE
  if [ -n "$deadline" ]; then
    local left=$(( deadline - $(date +%s) - limit / ${PC_DRY:-1} ))
    if [ "$left" -lt 0 ]; then
      echo "$name exit=125 fails=1 0s :: FAIL not run: its bound of ${limit}s ends past the run's time ($(date -d "@$deadline" +%H:%M))" >> "$S/$TAG.out"
      return
    fi
    wait_env=("BOX_HEAVY_WAIT=$(( left < 60 ? 60 : left ))")
  fi
  # A dry run of the scheduling (nightly.sh dry): each check a sleep of its
  # bound over PC_DRY, failing where PC_DRY_FAIL names it, beside the same
  # slots, phases and time, with no browser, no slot and no database.
  if [ -n "${PC_DRY:-}" ]; then
    local fails=0; case " ${PC_DRY_FAIL:-} " in *" $name "*) fails=1 ;; esac
    sleep "$(( limit / PC_DRY ))"
    echo "$name exit=$fails fails=$fails $(( $(date +%s) - t0 ))s :: dry: $(date -d "@$t0" +%T) to $(date +%T), its bound ${limit}s / $PC_DRY${solo:+, alone}" >> "$S/$TAG.out"
    return
  fi
  # Outside a release, each solo check is a run of its own: heavy keeps solo
  # jobs within BOX_HEAVY_SOLO_GAP of each other as one run, and an agent's
  # pass of every check chained theirs into an hour that held every other
  # job of the project, a release's merge and two design benches among them
  # (checkhealth, 2026-10-31). A release's own keep the gap: its timing
  # checks run back to back while the box is calm.
  local gap=""
  [ -n "$solo" ] && [ "${BOX_HEAVY_PRIORITY:-}" != 1 ] && gap="BOX_HEAVY_SOLO_GAP=0"
  env $gap "${wait_env[@]}" "$H" $solo "${lock[@]}" timeout "$limit" node ${CMD[$name]} $LIVE_ARG > "$S/${TAG}_$name.log" 2>&1
  local code=$?
  if [ "$code" = 124 ]; then
    echo "$name exit=124 fails=$(( $(grep -cE '^[[:space:]]*FAIL\b' "$S/${TAG}_$name.log") + 1 )) $(( $(date +%s) - t0 ))s :: FAIL stopped at its bound of ${limit}s: $(grep -vE '^\s*$' "$S/${TAG}_$name.log" | tail -1 | cut -c1-160)" >> "$S/$TAG.out"
    return
  fi
  # heavy --solo says the load it began at, after how long, and beside what.
  local began; began=$(sed -n 's/^heavy: solo //p' "$S/${TAG}_$name.log" | head -1)
  [ -n "$solo" ] && echo "$name began ${began:-with no word from heavy}" >> "$S/${TAG}_calm.log"
  # live_db.sh exits 75 only when the lock stayed busy; heavy gives up with 2.
  if [ "$code" = 75 ] && live "$name"; then
    echo "$name exit=75 fails=1 $(( $(date +%s) - t0 ))s :: FAIL the live database stayed busy (gave way to a release after LIVE_GIVE_WAY, $(( ${LIVE_GIVE_WAY:-0} / 60 )) min, or waited LIVE_WAIT, $(( ${LIVE_WAIT:-3600} / 60 )) min): $(tail -1 "$LIVE_DB.log")" >> "$S/$TAG.out"
    return
  fi
  # said=N: the lines the check printed of its own, heavy's, the live lock's,
  # node's warnings and the storage mirror's aside. A flow that exited 0 having
  # printed none was written "exit=0 fails=0" and passed: the battery had no
  # mark that a check ran (forev2 G6, 12-01). Every one of 6,444 green lines
  # whose log is kept said some (5 more had logs a later run wrote over).
  # said=0 with exit 0 is no pass (preview_lib.sh's line_passed).
  local said last
  said=$(grep -cvE '^[[:space:]]*$|^heavy: |^gpu: |^live_db: |^\(node:[0-9]+\) |^[[:space:]]*\(storage mirror[:,]' "$S/${TAG}_$name.log")
  last=$(grep -vE '^\s*$' "$S/${TAG}_$name.log" | tail -1 | cut -c1-200)
  [ "$code" = 0 ] && [ "$said" = 0 ] && last="proved nothing: it exited 0 having printed nothing of its own${last:+ (its last line: $last)}"
  # A check that did not pass is one FAIL at the least: one that exited
  # non-zero with no FAIL line, proved nothing (said=0), never ran to its
  # end, printed a script error or ran out of disk. "exit=1 fails=0" was
  # read as 0 FAIL by a reader of fails= alone (12-07).
  # Only a check's own FAIL lines count, never its summary: first_build_flow
  # ends a pass with "first_build_flow: 0 FAIL", which a bare grep -c 'FAIL'
  # counted as one, so a passing first_build held rel-m456 and rel-m458 (12-11).
  local fails; fails=$(grep -cE '^[[:space:]]*FAIL\b' "$S/${TAG}_$name.log")
  if [ "$fails" = 0 ] && { [ "$code" != 0 ] || [ "$said" = 0 ] \
      || grep -qE 'NEVER RAN|printed a script error|Errno 28|No space left on device' "$S/${TAG}_$name.log"; }; then
    fails=1
  fi
  echo "$name exit=$code fails=$fails $(( $(date +%s) - t0 ))s said=$said :: $last" | cut -c1-400 >> "$S/$TAG.out"
}
: > "$S/$TAG.out"
# Timing checks run alone: beside a heavy flow, idle's ghost drew 4 or 6
# frames for 7 moves, and 16 every time alone (2026-10-13). grab times the
# page's longest wait in a drag: paired, the four-bar's read 551 ms (m54).
# frames holds the app's own work a frame on 75969-1 (200 ms, select all 400).
# discovery works out the week's pick from every test model built this week:
# paired with designers, whose castle was built three times, it took the
# pick and the small builds shelf (2026-10-19). It alone needs the top
# spots of the gallery's front; a flow that lists a model beside another
# judges its own model's place by what was listed before it
# (tools/web/gallery_order.mjs), as share_flow and share_probe failed to
# when each wanted its model first (m115, m122).
# oc drives orangecheck's real window: beside another browser on a loaded
# box its close stalled in m162's and m164's batteries and never alone, so
# orangecheck asked that popup checks not run side by side (2026-10-24).
# together measures how fast a change crosses between two browsers: with
# placing beside it its plain p95 read 1,123 ms against 516-864 alone
# (2026-10-24). buildparty times a part crossing between two phones the
# same way, on the same relay. console turns this deployment's beta off for
# a minute, and every page here reads that switch: beside it, betahome took
# the beta for off and then found the bar on every page (rel-m294,
# 2026-11-13), so it runs with nothing of this battery beside it.
# console3 sets a notice that floats over every page of the deployment for a
# few minutes, over the controls a check beside it would press; announce
# does too, and turns this deployment's day's most down. pointat times
# a part pointed out crossing between two tabs, as together does.
SOLO=" idle arrival progress cursor render_open render product_render grab share_steps frames play discovery oc together buildparty load console console3 announce pointat "
PAIRED=""; ALONE=""
for n in $NAMES; do case "$SOLO" in *" $n "*) ALONE="$ALONE $n";; *) PAIRED="$PAIRED $n";; esac; done
# PC_AT_ONCE at a time, a slot taking the next check as soon as it is
# free. Three: eight checks on brickworks.diy did 1.8 checks' work at a
# time 2 at once, 2.2 to 2.3 at 3 and 2.7 at 4, where the load reached 41
# on 24 cores and each check took 1.2 times as long; placing, a timing
# check run paired, passed 3 at once at load 33 (2026-10-30). A slot takes
# a live check first, while fewer of this battery's than the lock's
# LIVE_DB_SLOTS are running one, and one that holds the database alone
# (ALONE_DB) only when none is, and none beside it: past that each would
# wait at the lock while a slot sat idle. One at a time, the live checks
# set the phase's length: m146's 31 minutes, m144's 44 (2026-10-19).
at_once=${PC_AT_ONCE:-3}
# A train runs the release's probes beside its ship and names their file
# in SHIP_PROBES (ship.sh). Once it says they failed the release will not
# ship: no check more is begun, and those under way end as they would,
# each deleting the accounts it made.
probes_failed() { [ -n "${SHIP_PROBES:-}" ] && grep -q '^failed' "$SHIP_PROBES" 2>/dev/null; }
not_run() { for n in "$@"; do echo "$n exit=125 fails=1 0s :: FAIL not run: the release's probes failed ($SHIP_PROBES)" >> "$S/$TAG.out"; done; }
wet=(); dry=(); declare -A slot=()
for n in $PAIRED; do if live "$n"; then wet+=("$n"); else dry+=("$n"); fi; done
# The longest first, the live ones and the rest each (trainfast, 2026-12-09):
# rel-m410's dialogs_1024, 1,555 s of its battery's 6,495, was named last,
# began 10.5 minutes in, and the battery ended with it. A check's time is the
# middle of its last five passes here (a battery's, a unit's or an alone
# rerun's line, archived ones too), else of its last five runs, else its
# bound, so one never timed begins first. A caller that orders its own list
# keeps it (PC_KEEP_ORDER=1: nightly.sh puts what was proven longest ago first).
took() {
  local n=$1 ran s
  for ran in "exit=0 " "exit=[0-9]+ "; do
    s=$( { [ ${#hist[@]} -eq 0 ] || grep -hE -m1 "^$n $ran" "${hist[@]}" 2>/dev/null; } | head -5 \
      | awk '{ s = $4; sub(/s$/, "", s); if (s + 0 > 0) print s + 0 }' | sort -n \
      | awk '{ v[NR] = $1 } END { if (NR) print v[int((NR + 1) / 2)] }')
    [ -n "$s" ] && { echo "$s"; return; }
  done
  case "$n" in dialogs*) echo 3600 ;; *) echo 2700 ;; esac
}
longest_first() { local n; for n in "$@"; do echo "$(took "$n") $n"; done | sort -s -k1,1nr; }
if [ -z "${PC_KEEP_ORDER:-}" ]; then
  hist=(); mapfile -t hist < <(ls -t "$S"/*_pv.out "$S"/*_alone_*.out "$S"/archive/*_pv.out "$S"/archive/*_alone_*.out 2>/dev/null | head -600)
  { echo "begun longest first, each at the middle of its last five passes here (s):"
    longest_first "${wet[@]}" | sed 's/^/  live  /'; longest_first "${dry[@]}" | sed 's/^/  /'; } > "$S/${TAG}_order.log"
  mapfile -t wet < <(longest_first "${wet[@]}" | cut -d' ' -f2)
  mapfile -t dry < <(longest_first "${dry[@]}" | cut -d' ' -f2)
fi
while :; do
  if probes_failed; then not_run "${wet[@]}" "${dry[@]}"; wet=(); dry=(); fi
  while [ ${#slot[@]} -lt "$at_once" ]; do
    wets=0; whole=""
    for p in "${!slot[@]}"; do
      live "${slot[$p]}" && wets=$(( wets + 1 ))
      alone "${slot[$p]}" && whole=1
    done
    n=""
    if [ -z "$whole" ]; then
      for i in "${!wet[@]}"; do
        if alone "${wet[$i]}"; then [ "$wets" -eq 0 ] || continue
        else [ "$wets" -lt "$LIVE_DB_SLOTS" ] || continue; fi
        n=${wet[$i]}; unset "wet[$i]"; wet=("${wet[@]}"); break
      done
    fi
    if [ -z "$n" ] && [ ${#dry[@]} -gt 0 ]; then n=${dry[0]}; dry=("${dry[@]:1}"); fi
    [ -n "$n" ] || break
    run "$n" & slot[$!]=$n
  done
  [ ${#slot[@]} -gt 0 ] || break
  ended=""; wait -n -p ended; [ -n "$ended" ] || break
  unset "slot[$ended]"
done
# Timing checks measure the app's own work, which still slows when the box is
# busy: m87's play and m98's grab held at load 20-42 and passed alone at 3-10
# (2026-10-19). Each runs as heavy --solo: it waits until none of the
# project's other jobs holds a slot, bar long ones (a bench run), and none
# queued after the first of them starts until the last ends. Waiting for
# the load to fall instead held m214 ten minutes while four agents' deploys
# and flows kept it at 13-42 (2026-10-30). After BOX_HEAVY_SOLO_WAIT
# (600 s) it runs anyway. The load each began at, and beside what, goes in
# TAG_calm.log, to read beside a timing failure.
# PC_CALM names a file that is there while they run, so a caller's own jobs
# beside the checks (nightly.sh's probes) begin none meanwhile: begun, each
# was a job of the project the timing check waited out, 600 s eight times a
# night (nightly 2026-11-24's _calm.log).
[ -n "${PC_CALM:-}" ] && [ -n "${ALONE// /}" ] && touch "$PC_CALM"
for n in $ALONE; do if probes_failed; then not_run "$n"; else run "$n" --solo; fi; done
[ -n "${PC_CALM:-}" ] && rm -f "$PC_CALM"
echo "done" >> "$S/$TAG.out"
